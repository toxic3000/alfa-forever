"""Prueba de navegación y funcionalidad de Alfa en el banco, con un tope de memoria.

Uso (desde la raíz, después de tools/build.py):
  python -I tools/prueba.py

Corre tools/banco/prueba.lua con todos los módulos: la bienvenida completa,
todas las páginas en los 3 estilos, el mapa (zoom, arrastre, bordes, capas,
tamaño), las ventanas de cada módulo, Lya, combate y eventos. Después corre las
escenas de la galería para el detector de textos cortados.

Termina con código 1 si hay algún error de Lua o algún texto CORTADO. El banco
corre en otro proceso que se corta si pasa de 3 GB o de 5 minutos (un marco de
Blizzard que el banco no simula puede comerse la memoria).

1.4.3 (mejora 95): las escenas corren en paralelo (varios procesos del banco a
la vez; ALFA_PRUEBA_HILOS=n elige cuántos, 1 = una por una como antes). Lo que
se imprime sale en el mismo orden y con el mismo formato que antes; lo que
mide tiempos (tools/perfil.py) corre solo, antes que lo demás. prueba_ajustes.lua
sigue con sus 3 fases en orden (en un mismo trabajo), igual que los casos de
prueba_137c_bugs.lua y las corridas de prueba_140_revision.lua.
"""
import contextlib
import ctypes
import ctypes.wintypes as wt
import io
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import threading
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SITE = RAIZ / ".venv" / "Lib" / "site-packages"
# Lo que el juego carga al entrar (lo demás, a pedido). 1.5.0: sin los paquetes del
# motor de Polestar; el catálogo de las guías de Alfa (Alfa_Guias) sí carga al entrar.
MODULOS = ",".join([
    "Alfa", "Alfa_Idioma", "Alfa_Nucleo", "Alfa_Inicio", "Alfa_Rutas",
    "Alfa_Enciclopedia", "Alfa_Builds", "Alfa_Bolsas", "Alfa_Manada", "Alfa_Mazmorras", "Alfa_Mundo",
    "Alfa_Comodidades", "Alfa_Comercio", "Alfa_Recoleccion", "Alfa_Pesca", "Alfa_Combate", "Alfa_Curacion",
    "Alfa_Bienvenida", "Alfa_Lya", "Alfa_Vista", "Alfa_Guias"])
# 1.5.8 (banco, analisis-guardado.md C): en el juego Alfa_Idioma carga ANTES que Alfa (el .toc de Alfa lo
# lleva en OptionalDeps). BANCO_ORDEN_JUEGO=1 carga en ese orden. Con él, en alemán (y los otros 6 idiomas
# que no son español ni inglés) «Tu guía», «Acerca de», «Lo que cambiaste»... salían en inglés (serie150
# escenario 8): motor/Alfa/UI/Options.lua traduce con AlfaBase.T al cargar, antes de que exista el núcleo, y B.T
# daba el inglés. Integración 1.5.8: B.T lee el paquete de tu idioma (motor/Alfa/Interfaz/Textos.lua) y la serie
# 1.5.0 corre con este orden (abajo, en main). Las demás escenas siguen con el orden de siempre.
if os.environ.get("BANCO_ORDEN_JUEGO") not in (None, "", "0"):
    MODULOS = MODULOS.replace("Alfa,Alfa_Idioma,", "Alfa_Idioma,Alfa,", 1)
TOPE_MB, TOPE_S = 3000, 300
# 1.5.6 (C1): prueba_botones clica ahora 1 200 botones (antes 810, sin Talentos, Bolsas,
# Bienvenida ni Mazmorras) y prueba otra vez cada mudo como lo usa el jugador: con 8 escenas
# a la vez no cabía en los 5 minutos de siempre.
TOPES_S = {"prueba_botones.lua": 600}
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")


def hilos() -> int:
    """Cuántos procesos del banco a la vez (ALFA_PRUEBA_HILOS; de fábrica, la mitad de los núcleos, hasta 8)."""
    try:
        n = int(os.environ.get("ALFA_PRUEBA_HILOS", "0"))
    except ValueError:
        n = 0
    return max(1, n or min(8, max(1, (os.cpu_count() or 2) // 2)))


class PMC(ctypes.Structure):
    _fields_ = [("cb", wt.DWORD), ("PageFaultCount", wt.DWORD), ("PeakWorkingSetSize", ctypes.c_size_t),
                ("WorkingSetSize", ctypes.c_size_t), ("QuotaPeakPagedPoolUsage", ctypes.c_size_t),
                ("QuotaPagedPoolUsage", ctypes.c_size_t), ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t),
                ("QuotaNonPagedPoolUsage", ctypes.c_size_t), ("PagefileUsage", ctypes.c_size_t),
                ("PeakPagefileUsage", ctypes.c_size_t)]


def memoria_mb(p) -> int:
    if os.name != "nt":
        return 0
    c = PMC()
    c.cb = ctypes.sizeof(c)
    if ctypes.windll.psapi.GetProcessMemoryInfo(int(p._handle), ctypes.byref(c), c.cb):
        return max(c.WorkingSetSize, c.PagefileUsage) // (1024 * 1024)
    return 0


def entorno_de(escena: str) -> dict:
    """1.5.0 (C73): lo que una escena pide del banco en su cabecera, con líneas
    «-- banco: NOMBRE=valor» entre sus 20 primeras (BANCO_RECARGA=2: dos vueltas
    con un /reload en medio). Lo que se le pasa a correr() manda sobre esto."""
    ruta = RAIZ / "tools" / "banco" / escena
    out = {}
    try:
        lineas = ruta.read_text(encoding="utf-8", errors="replace").splitlines()[:20]
    except OSError:
        return out
    for l in lineas:
        m = re.match(r"^--\s*banco:\s*([A-Z_][A-Z0-9_]*)=(\S+)\s*$", l)
        if m:
            out[m.group(1)] = m.group(2)
    return out


def correr(escena: str, entorno: dict | None = None, modulos: str | None = None, dist=None):
    """-> (líneas de salida, None o por qué se cortó). `dist` (1.4.3) corre contra
    otra carpeta sin tocar DIST (así se puede usar desde varios hilos a la vez)."""
    dist = pathlib.Path(dist) if dist else DIST
    entorno = {**entorno_de(escena), **(entorno or {})}
    codigo = ("import sys, runpy; sys.path.insert(0, %r); sys.argv = ['run.py', %r, %r, %r]; "
              "runpy.run_path(%r, run_name='__main__')" % (str(SITE), str(dist), modulos or MODULOS, escena, str(RAIZ / "tools" / "banco" / "run.py")))
    p = subprocess.Popen([sys.executable, "-u", "-c", codigo], cwd=RAIZ, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, env={**os.environ, "PYTHONUNBUFFERED": "1", "PYTHONIOENCODING": "utf-8", **(entorno or {})})
    inicio, salida = time.time(), []
    hilo = threading.Thread(target=lambda: salida.extend(p.stdout.read().decode("utf-8", "replace").splitlines()))
    hilo.start()
    cortado = None
    while p.poll() is None:
        time.sleep(0.25)
        mb = memoria_mb(p)
        if mb > TOPE_MB or time.time() - inicio > TOPES_S.get(escena, TOPE_S):
            p.kill()
            p.wait()
            cortado = f"cortado a los {time.time() - inicio:.0f} s con {mb} MB"
            break
    hilo.join(10)
    return salida, cortado


TOPE_CARGA_MS, TOPE_ARMADAS = 120, 8
# 1.4.8 (O4): el globo de un objeto 5 s (25 veces sus ganchos); hoy ~45 ms en el banco.
TOPE_GLOBO_MS = 150


def tope_entrada() -> bool:
    """-> True si la entrada pasa del tope (tools/perfil.py)."""
    import re
    r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "perfil.py")], cwd=RAIZ, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", env={**os.environ, "ALFA_DIST": str(DIST), "PYTHONIOENCODING": "utf-8"})
    m = re.search(r"== CARGA de archivos: ([\d.]+) ms", r.stdout)
    g = re.search(r"GU\S{1,3}AS al entrar: \d+ registradas, (\d+) diferidas", r.stdout)
    # 1.5.0: sin el motor de guías de Polestar no hay «guías armadas» que contar (0).
    if not m:
        print("PERFIL: no se pudo medir la entrada")
        return True
    carga, armadas = float(m.group(1)), int(g.group(1)) if g else 0
    print(f"PERFIL: lectura al entrar {carga:.0f} ms (tope {TOPE_CARGA_MS}), {armadas} guías armadas (tope {TOPE_ARMADAS})")
    # 1.4.8 (O3/O4): la mazmorra y la banda se informan; el globo de objeto tiene tope.
    malo = carga > TOPE_CARGA_MS or armadas > TOPE_ARMADAS
    for nombre in ("MAZMORRA 60 s", "BANDA 40"):
        x = re.search(r"== " + nombre + r"[^:]*: ([\d.]+) ms, basura (\d+) KB", r.stdout)
        if x:
            print(f"PERFIL: {nombre.lower()} {float(x.group(1)):.0f} ms, basura {x.group(2)} KB")
    gl = re.search(r"== GLOBO DE OBJETO 5 s[^:]*: ([\d.]+) ms", r.stdout)
    if not gl:
        print("PERFIL: no se pudo medir el globo de objeto")
        return True
    globo = float(gl.group(1))
    print(f"PERFIL: globo de objeto 5 s {globo:.0f} ms (tope {TOPE_GLOBO_MS})")
    return malo or globo > TOPE_GLOBO_MS


def _escena(escena: str) -> tuple:
    """Una escena de la lista, con sus corridas especiales. -> (salida, cortado)."""
    if escena == "prueba_ajustes.lua":
        # Dos corridas con las mismas variables guardadas: como un /reload (1.1.9).
        # 1.4.3: el archivo es de esta corrida (otra prueba a la vez no lo pisa).
        carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_ajustes_"))
        archivo = carpeta / "alfa_banco_guardadas.lua"
        salida, cortado = [], None
        try:
            for fase in ("0", "1", "2"):
                s, c = correr(escena, {"BANCO_GUARDADAS": str(archivo), "BANCO_FASE": fase})
                salida += s
                cortado = cortado or c
        finally:
            import shutil
            shutil.rmtree(carpeta, ignore_errors=True)
        return salida, cortado
    if escena == "prueba_149_cuentas.lua":
        # 1.4.9 (R75): cada cuenta vieja de verdad (tools/banco/cuentas, sin
        # nombres: tools/fixture_wtf.py) como variables guardadas, dos veces:
        # al actualizar y como tras un /reload.
        import shutil
        cuentas = sorted((RAIZ / "tools" / "banco" / "cuentas").glob("*.lua"))
        if not cuentas:
            return correr(escena)
        carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_cuentas_"))
        salida, cortado = [], None
        try:
            for c in cuentas:
                archivo = carpeta / c.name
                shutil.copyfile(c, archivo)
                for fase in ("1", "2"):
                    s, x = correr(escena, {"BANCO_GUARDADAS": str(archivo), "BANCO_FASE": fase, "BANCO_CUENTA": c.stem,
                                           "BANCO_REVISA_GUARDADO": "1"})  # 1.5.8: y el guardián de lo guardado
                    salida += s
                    cortado = cortado or x
        finally:
            shutil.rmtree(carpeta, ignore_errors=True)
        return salida, cortado
    if escena == "prueba_140_revision.lua":
        # 1.4.0 (revisión): sola, y luego tres corridas con las mismas
        # variables guardadas: con el paquete de pasos, sin él y de vuelta.
        carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_revision140_"))
        archivo = carpeta / "alfa_banco_revision140.lua"
        try:
            salida, cortado = correr(escena)
            for fase in ("a", "b", "c"):
                s, c = correr(escena, {"BANCO_GUARDADAS": str(archivo), "BANCO_FASE": fase})
                salida += s
                cortado = cortado or c
        finally:
            import shutil
            shutil.rmtree(carpeta, ignore_errors=True)
        return salida, cortado
    if escena == "prueba_140_dia.lua":
        # 1.5.0 (C74): el día de juego otra vez, con los secretos al azar (cada
        # respuesta del juego sale secreta o no: BANCO_SECRETOS=azar, semilla fija).
        # 1.5.8 (banco, analisis-guardado.md B): las tres con el guardián de lo guardado al final
        # (BANCO_REVISA_GUARDADO: nada que el juego no pueda guardar, ni con todo en secreto).
        g = {"BANCO_REVISA_GUARDADO": "1"}
        salida, cortado = correr(escena, g)
        s, c = correr(escena, {"BANCO_SECRETOS": "azar", **g})
        # 1.5.6 (C4): y con peleas que empiezan y terminan al azar (BANCO_PELEA=azar,
        # api.lua): ni un error de Lua ni un bloqueo; lo demás sale como AVISO.
        p, cp = correr(escena, {"BANCO_PELEA": "azar", **g})
        return (salida + ["-- prueba_140_dia.lua con BANCO_SECRETOS=azar"] + s
                + ["-- prueba_140_dia.lua con BANCO_PELEA=azar"] + p), cortado or c or cp
    if escena == "prueba_147_fabrica.lua":
        # 1.4.7: los valores de fábrica contra tools/banco/referencia/fabrica.json
        # (tools/fabrica.py): una ruta que falta o que cambió falla.
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import fabrica
        salida, cortado = correr(escena)
        salida = [l for l in salida if not l.startswith(fabrica.MARCA)] + fabrica.lineas_para_prueba(salida, True)
        return salida, cortado
    if escena == "prueba_botones.lua":
        # 1.4.8 (U70/U71): botones sin nombre y vacíos sin salida contra los
        # aceptados (tools/botones.json): solo uno nuevo falla.
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import botones
        salida, cortado = correr(escena)
        return salida + botones.lineas_para_prueba(salida), cortado
    if escena == "prueba_137c_bugs.lua":
        # 1.3.7: cada caso entra al juego en otra situación (tools/casos137c.py).
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import casos137c
        return casos137c.correr_casos(correr, MODULOS)
    return correr(escena)


# Las que más tardan van primero, para que no queden solas al final.
LARGAS = ("prueba_149_cuentas.lua", "prueba_137c_bugs.lua", "prueba.lua", "prueba_140_revision.lua", "prueba_ajustes.lua", "prueba_botones.lua",
          "prueba_letras.lua", "prueba_140_dia.lua", "prueba_150_jugador.lua")  # (1.5.0: el jugador 1-60, ~1 min)
# 1.5.0: las escenas que miden milisegundos (lo peor de una frase de Lya, de una
# ruta, de evaluar los pasos) corren solas, antes de las demás, como el tope de la
# entrada: con 8 a la vez, el reloj del banco (tiempo real) se llevaba los tirones
# de las otras y fallaban sin que Alfa fuera más lenta. Los topes son los mismos.
# 1.5.6 (integración): también la carga al entrar (ms y KB de entrar): con 8 a la vez dio
# 794-1 130 ms y hasta 56 826 KB (topes 734 ms, 56 360 KB) en 2 de 5 corridas de la integración
# (y en las de los equipos 1 y 8); sola, 508-607 ms y 54 000 KB siempre. Los topes no cambian.
# 1.5.6 (cierre): también prueba_156_datos (ningún paso de los índices pasa de 16 ms en un cuadro):
# con 8 a la vez dio un paso de 31 ms una vez; sola, 0 errores en 3 de 3. El tope no cambia.
# 1.5.7 (navegación): también prueba_157_navegacion (lo que cuesta cargar una franja del mapa a pie y
# los cuadros con la flecha, Rutas y Comercio a la vez se miden en ms).
# 1.5.8 (banco): las pruebas de aceptación de la navegación que caminan cuadro a cuadro con el reloj fiel y
# miden en cuántos segundos llega el camino de la flecha (con 8 a la vez, el presupuesto de 3 ms por cuadro
# rinde menos y los segundos suben sin que Alfa sea más lenta). prueba_158_ciudades no mide tiempos.
SOLAS = ("prueba_140_control.lua", "prueba_149_viaje.lua", "prueba_150_motor_guias.lua", "prueba_150_carga_entrada.lua",
         "prueba_156_datos.lua", "prueba_157_navegacion.lua",
         "prueba_158_caso_toxic.lua", "prueba_158_montado.lua", "prueba_158_desvio.lua", "prueba_158_cima.lua",
         "prueba_158_barco.lua",
         # 1.5.8 (integración): las del buscador (ms del peor cuadro de la búsqueda: con 8 a la vez dio 34 ms) y del
         # seguidor (corrige en 2 s: depende de cuándo llega el camino rehecho, con el reloj de verdad)
         "prueba_158_buscador.lua", "prueba_158_seguidor.lua")


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if not (DIST / "Alfa").is_dir():
        print(f"Falta {DIST}: corre tools/build.py")
        return 1
    from concurrent.futures import ThreadPoolExecutor
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    inicio = time.time()
    malo = False
    salen = 0
    # El tope de la entrada mide tiempos: corre solo, antes de lo demás (su
    # línea sale en su lugar de siempre, más abajo).
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        entrada_mala = tope_entrada()
    texto_entrada = buf.getvalue()
    solas = {e: _escena(e) for e in SOLAS if (RAIZ / "tools" / "banco" / e).is_file()}

    # prueba.lua y las pruebas de cada área (tools/banco/prueba_*.lua).
    escenas = ["prueba.lua"] + sorted(x.name for x in (RAIZ / "tools" / "banco").glob("prueba_*.lua"))
    galerias = ("galeria.lua", "galeria110.lua")
    import lenguas
    trabajos_lenguas = lenguas.trabajos()
    orden = sorted(escenas, key=lambda e: (e not in LARGAS, LARGAS.index(e) if e in LARGAS else 0))
    with ThreadPoolExecutor(max_workers=hilos()) as pool:
        futuro_escena = {e: pool.submit(_escena, e) for e in orden if e not in solas}
        futuro_galeria = {g: pool.submit(correr, g) for g in galerias}
        futuro_lengua = [(clave, pool.submit(fn)) for clave, fn in trabajos_lenguas]

        for escena in escenas:
            salida, cortado = solas[escena] if escena in solas else futuro_escena[escena].result()
            if escena != "prueba.lua":
                print("--", escena)
            for l in salida:
                if l.startswith(("FALLA EN", "   ", "AVISO", "PRUEBA:", "errores al entrar", "ERROR", "CASO ")):
                    print(l)
            if cortado:
                print("PRUEBA CORTADA:", escena, cortado)
                malo = True
            # 1.4.0 (revisión): una escena que ni corre (un error de sintaxis en la
            # prueba) también falla; antes solo salía su traza y daba «todo bien».
            rota = [l for l in salida if l.startswith("lupa.lua51.LuaError")]
            for l in rota:
                print("ESCENA ROTA:", escena, l)
            if rota:
                malo = True
            # 1.4.7 (R68): toda escena termina con «PRUEBA: ...» (PRUEBA_FIN de
            # comun.lua) y «errors: n» (run.py). Sin ellas la escena se cortó a
            # medias (un return, una corrutina que no volvió) y lo de después
            # nunca se probó, aunque no salga ningún error.
            if not cortado and not rota and not (any(l.startswith("PRUEBA:") for l in salida)
                                                 and any(l.startswith("errors:") for l in salida)):
                print("ESCENA SIN FIN:", escena, "(no llegó a PRUEBA_FIN() o run.py no terminó)")
                malo = True
            if any(l.startswith("ERROR") or l.startswith("FALLA EN") for l in salida):
                malo = True
        for escena in galerias:
            salida, cortado = futuro_galeria[escena].result()
            for l in salida:
                if l.startswith("CORTADO"):
                    print(l)
                    malo = True
                if l.startswith("SALE"):
                    print(l)
                    salen += 1
            if cortado:
                print("GALERÍA CORTADA:", escena, cortado)
                malo = True
        if salen:
            print(f"{salen} textos se salen de su caja (revisar: alineación)")
            malo = True
        # El tope de la entrada (tools/perfil.py): lectura de archivos y guías armadas.
        print(texto_entrada, end="")
        malo = entrada_mala or malo
        resultados_lenguas = {clave: f.result() for clave, f in futuro_lengua}
    # 1.3.9: la prueba visual (tools/regresion.py): lo que cambió desde la
    # referencia sale como AVISO VISUAL (no falla); una página que no abre o un
    # error de Lua, sí.
    import regresion
    errores_visual, _ = regresion.revisar()
    malo = bool(errores_visual) or malo
    # 1.4.3 (97): las escenas visuales clave en las 10 lenguas (tools/lenguas.py):
    # un error de Lua falla; desde la 1.5.0 también un texto CORTADO o que SALE
    # de su caja en cualquier lengua (estricto).
    texto_lenguas, lenguas_malas = lenguas.informe(resultados_lenguas, estricto=True)
    for l in texto_lenguas:
        print(l)
    malo = lenguas_malas or malo
    # Orillas limpias en los iconos (tools/sangrado.py, 1.1.8): casi ningún
    # pixel transparente negro junto a uno visible (los que quedan son sombras).
    import sangrado
    from PIL import Image
    sucias = 0
    for sub in ("Map", "Nav", "UI"):
        for tga in sorted((DIST / "Alfa" / "Media" / sub).glob("*.tga")):
            with Image.open(tga) as img:
                sucias += sangrado.orillas_sucias(img)
    print(f"ORILLAS: {sucias} pixeles de orilla sucia en los iconos")
    if sucias > 40:
        print("ORILLAS SUCIAS: corre tools/build.py (tools/sangrado.py)")
        malo = True
    # 1.4.0: cada textura nombrada con un texto fijo existe en el build
    # (tools/texturas.py; un ícono que no existe sale verde o vacío en el juego).
    import texturas
    texturas.DIST = DIST
    faltan = texturas.revisar()
    for m in faltan:
        print("TEXTURA FALTA", m)
    print(f"TEXTURAS: {len(faltan)} nombres de textura que no existen")
    malo = bool(faltan) or malo
    # 1.4.0: globales por accidente (tools/globales.py, lee el bytecode con lupa).
    sys.path.insert(0, str(SITE))
    import globales
    globales.DIST = DIST
    sueltos = globales.revisar()
    for m in sueltos:
        print("GLOBAL", m)
    print(f"GLOBALES: {len(sueltos)} globales por accidente")
    malo = bool(sueltos) or malo
    # 1.5.1: cada latido en bucle (SetLooping) de src/ arranca con K.Latir o con la
    # guarda de «Menos movimiento» (tools/latidos.py).
    import latidos
    sin_calma = latidos._autoprueba() + latidos.revisar()
    for m in sin_calma:
        print("LATIDO", m)
    print(f"LATIDOS: {len(sin_calma)} bucles de animación sin «Menos movimiento»")
    malo = bool(sin_calma) or malo
    # 1.5.4: lo traducido en textos/<loc>/*.json llega al juego (src/Alfa_Nucleo/Idiomas/<loc>.lua
    # al día; de la 1.5.1 a la 1.5.3 nadie corrió «textos.py generar» y salía en español).
    import textos
    atrasados = textos.al_dia()
    for m in atrasados:
        print("IDIOMA ATRASADO", m)
    print(f"IDIOMAS AL DÍA: {len(atrasados)} idiomas atrasados")
    malo = bool(atrasados) or malo
    # 1.4.2: cada aviso de licencia y cada crédito, en el paquete (tools/legal.py, docs/LEGAL.md).
    # 1.4.3: también nombres de otros addons y sitios de datos, huellas de lo de
    # terceros, CREDITOS.md y LICENSE-DATA.txt.
    import legal
    legal.DIST = DIST
    faltan_legal = legal.revisar()
    for m in faltan_legal:
        print("LEGAL", m)
    print(f"LEGAL: {len(faltan_legal)} avisos o créditos que faltan")
    malo = bool(faltan_legal) or malo
    # 1.7.0 (A1): los carteles de docs/anuncios: textos que caben, contraste y archivos (tools/cartel.py).
    import cartel
    faltan_cartel = cartel.revisar_todo(dist=DIST)
    print("\n".join([f"CARTEL {m}" for m in faltan_cartel] + [f"CARTEL: {len(faltan_cartel)} problemas"]))
    malo = bool(faltan_cartel) or malo
    # 1.4.8 (C68): el paquete de datos real (Alfa_Datos del build): tipos,
    # formato, líneas en orden y sin textos (tools/integridad.py).
    import integridad
    problemas_datos, cuentas_datos = integridad.revisar(DIST)
    for m in problemas_datos:
        print("DATOS", m)
    print(f"DATOS: {len(problemas_datos)} problemas en el paquete de datos ({sum(cuentas_datos.values())} registros)")
    malo = bool(problemas_datos) or malo
    # 1.7.0 (D2): el botín de cada criatura (Alfa_Datos_Botin del build): formato, % entre 0 y 100, cuántas
    # criaturas, .toc, licencias, el formato que lee DatosBotin.lua y, con las bases en disco, al día.
    import botin
    malo = botin.revisar(DIST / "Alfa_Datos_Botin") != 0 or malo
    # 1.7.2 (28 y 29): las dos listas de la Enciclopedia (objetos de prueba y otras formas de conseguir), al día
    # con los datos (tools/objetos_prueba.py). Sin las bases en disco (otra PC), no se revisa.
    if all((RAIZ / "fuentes" / b / "mundo.sqlite").is_file() for b in ("vmangos", "cmangos")):
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "objetos_prueba.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print((r.stdout.strip().splitlines() or [r.stderr.strip()[-300:] or "OBJETOS DE PRUEBA: sin salida"])[-1])
        malo = r.returncode != 0 or malo
    # 1.7.0 (E1): lo que vale un objeto se cuenta en un solo lugar (Alfa_Comercio/Valor.lua); quien lea el
    # precio de la subasta por su cuenta necesita su razón en tools/valor.json.
    import valor
    problemas_valor, _, _ = valor.revisar()
    malo = bool(problemas_valor) or malo
    # 1.4.9 (C69): tools/datos.py contra bases de juguete en memoria
    # (tools/prueba_datos.py) y (R75) las cuentas viejas del banco sin nombres.
    try:
        import prueba_datos
        fallas_datos, casos_datos = prueba_datos.correr()
        for m in fallas_datos:
            print("DATOS.PY", m)
        print(f"DATOS.PY: {len(fallas_datos)} fallas en {casos_datos} casos de tools/datos.py")
        malo = bool(fallas_datos) or malo
        import fixture_wtf
        problemas_cuentas = fixture_wtf.revisar()
        for m in problemas_cuentas:
            print("CUENTAS", m)
        print(f"CUENTAS: {len(problemas_cuentas)} cuentas del banco con datos de alguien")
        malo = bool(problemas_cuentas) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("DATOS.PY: no se pudo revisar:", e)
        malo = True
    # 1.5.8 (equipo 5, destinos): tools/mapas.json contra el juego instalado (tools/datos.py --mapas:
    # UiMapAssignment del cliente). Una actualización de Forever que mueva un mapa se ve sin entrar al
    # juego. Sin el juego instalado (otra PC), solo avisa.
    juego = pathlib.Path(os.environ.get("ALFA_JUEGO_RAIZ", r"C:\Program Files (x86)\World of Warcraft"))
    if not (juego / "Data").is_dir():
        print(f"MAPAS: no está el juego instalado ({juego}): tools/mapas.json no se revisó (aviso, no falla)")
    else:
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "datos.py"), "--mapas"], cwd=RAIZ, capture_output=True,
                           text=True, encoding="utf-8", errors="replace", env={**os.environ, "PYTHONIOENCODING": "utf-8"})
        lineas_m = [l for l in (r.stdout or "").splitlines() if l.startswith("MAPAS:")]
        for l in lineas_m[:-1][:40]:
            print(l)
        if lineas_m:
            print(lineas_m[-1])
        else:
            print("MAPAS: no se pudo revisar:", ((r.stderr or r.stdout or "").strip().splitlines() or ["(sin salida)"])[-1])
        malo = r.returncode != 0 or not lineas_m or malo
    # 1.4.8 (R71/R72): claves de ajustes, del reloj y migraciones (tools/claves.py) y
    # eventos y funciones del juego que existen en referencia/ (tools/juego.py).
    # Lo que ya estaba (sus .json) no falla; uno nuevo sí.
    for herramienta, etiqueta in (("claves", "CLAVES"), ("juego", "JUEGO"),
                                  ("ajustes_vivos", "AJUSTES VIVOS"), ("mensajes", "MENSAJES")):
        try:
            mod = __import__(herramienta)
            nuevas_h, viejas_h = mod.nuevas()
            for m in nuevas_h:
                print(etiqueta, m)
            print(f"{etiqueta}: {len(nuevas_h)} nuevas ({viejas_h} de antes, en tools/{herramienta}.json)")
            malo = bool(nuevas_h) or malo
        except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
            print(f"{etiqueta}: no se pudo revisar:", e)
            malo = True
    # 1.5.0 (oleada 2): las guías de subir de nivel generadas (tools/guias.py --revisar):
    # previas, niveles, máscaras de raza y clase, catálogo y tamaños, sin generarlas.
    try:
        import guias
        problemas_guias = guias.revisar()
        for m in problemas_guias[:40]:
            print("GUIAS", m)
        print(f"GUIAS: {len(problemas_guias)} problemas en las guías generadas")
        malo = bool(problemas_guias) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("GUIAS: no se pudo revisar:", e)
        malo = True
    # 1.5.8 (planificador): los maestros de vuelo y los vuelos de Forever, al día con el juego instalado
    # (tools/viajes.py --revisar: en la 1.5.7 faltaban 7 maestros de vuelo y 22 vuelos y donde el juego
    # vuela Alfa caminaba; sin el juego instalado, pasa) y las caminatas medidas (tools/andar.py --revisar).
    try:
        import viajes
        import andar
        problemas_viajes = viajes.revisar() + andar.revisar()
        for m in problemas_viajes:
            print("VIAJES", m)
        if andar.aviso():
            print("VIAJES: aviso:", andar.aviso())
        print(f"VIAJES: {len(problemas_viajes)} maestros de vuelo, vuelos o caminatas de Alfa_Viajes que no están al día")
        malo = bool(problemas_viajes) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("VIAJES: no se pudo revisar:", e)
        malo = True
    # 1.7.2 (18 a 20): los lugares a donde la altura engaña (tools/senderos_pisos.py): cada renglón, con un piso ahí en el
    # mapa a pie empacado. Necesita el python del .venv (lupa); sin él, pasa.
    venv = RAIZ / ".venv" / "Scripts" / "python.exe"
    if venv.exists():
        r = subprocess.run([str(venv), "-I", "-X", "utf8", str(RAIZ / "tools" / "senderos_pisos.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print("\n".join(r.stdout.strip().splitlines()[-6:]) or f"LLEGADAS: {r.stderr.strip()[-300:] or 'sin salida'}")
        malo = r.returncode != 0 or malo
    # 1.7.2 (31 y 32): las piezas del mapa que revela «Reveladas», iguales a las del juego instalado (falla si no), y
    # si el juego cambió desde la última revisión (solo avisa: qué tabla y qué herramienta correr). Sin el juego, pasan.
    for guion, falla in (("revelar.py", True), ("cliente.py", False)):
        r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(RAIZ / "tools" / guion), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print("\n".join(r.stdout.strip().splitlines()[-6:]) or f"{guion}: {r.stderr.strip()[-300:] or 'sin salida'}")
        malo = (falla and r.returncode != 0) or malo
    # 1.5.0 (oleada 3, F): el orden de talentos de los builds es de Alfa
    # (tools/talentos.py --revisar): filas, flechas, rangos y 51 puntos al 60,
    # y Builds/<Clase>.lua al día con el generador.
    try:
        import talentos
        problemas_talentos = talentos.revisar()
        for m in problemas_talentos[:40]:
            print("TALENTOS", m)
        print(f"TALENTOS: {len(talentos.BUILDS)} builds, {len(problemas_talentos)} problemas")
        malo = bool(problemas_talentos) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("TALENTOS: no se pudo revisar:", e)
        malo = True
    # 1.4.3 (98): funciones restringidas del juego (HasRestrictions) fuera de la
    # lista revisada (tools/restringidas.py, tools/restringidas.json).
    import restringidas
    sin_revisar = restringidas.revisar()
    for m in sin_revisar:
        print("RESTRINGIDA", m)
    print(f"RESTRINGIDAS: {len(sin_revisar)} usos sin revisar")
    malo = bool(sin_revisar) or malo
    # 1.4.3: el techo de memoria por módulo, si el Núcleo dejó tools/memoria.py
    # con revisar() -> lista de módulos que pasan su techo.
    if (RAIZ / "tools" / "memoria.py").exists():
        try:
            import memoria
            if hasattr(memoria, "DIST"):
                memoria.DIST = DIST
            if hasattr(memoria, "revisar"):
                pasan = memoria.revisar() or []
                for m in pasan:
                    print("MEMORIA", m)
                print(f"MEMORIA: {len(pasan)} módulos pasan su techo")
                malo = bool(pasan) or malo
        except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
            print("MEMORIA: no se pudo medir:", e)
            malo = True
    # 1.4.2: la trampa del secreto: «N.Leer(x) or x» devuelve el secreto (el «or»)
    # cuando x lo es; así se coló un error en mazmorras. Se busca en todo el código.
    import re
    # 1.4.3: solo cuenta si tras el «or» vuelve el mismo valor (x, tonumber(x) o
    # tonumber(N.Leer(x)), que con un secreto da tonumber(nil)); «or nil», «or 0»
    # u «or N.LeerNumero(y)» son sanos.
    trampa = re.compile(r"N\.Leer(?:Numero)?\s*\(\s*([\w.]+)\s*(?:,[^()]*)?\)\s+or\s+(?:tonumber\(\s*)?(?:N\.Leer\(\s*)?\1(?![\w.])")
    trampas = []
    for base in ("src", "motor"):
        for ruta in sorted((RAIZ / base).rglob("*.lua")):
            for n, linea in enumerate(ruta.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                if trampa.search(linea) and not linea.lstrip().startswith("--"):
                    trampas.append(f"{ruta.relative_to(RAIZ).as_posix()}:{n}")
    for x in trampas:
        print("TRAMPA DEL SECRETO", x)
    print(f"SECRETOS: {len(trampas)} lecturas que devolverían el secreto")
    malo = bool(trampas) or malo
    # 1.4.7 (R69): las otras trampas que ya mordieron (tools/trampas.py):
    # «local a, b = X and f()», tonumber(N.Leer(...)), ShowUIPanel en src/ y
    # pairs() en un bucle que cede. Las que ya estaban (tools/trampas.json) no
    # fallan; una nueva, sí.
    try:
        import trampas as trampas_lua
        nuevas_trampas, viejas_trampas = trampas_lua.nuevas()
        for m in nuevas_trampas:
            print("TRAMPA", m)
        print(f"TRAMPAS: {len(nuevas_trampas)} nuevas ({viejas_trampas} de antes, en tools/trampas.json)")
        malo = bool(nuevas_trampas) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("TRAMPAS: no se pudo revisar:", e)
        malo = True
    # 1.4.7 (R66): los tipos de la Red de La Jauría (tools/red.py): una letra
    # que escuchan dos archivos se pisa; docs/RED.md al día.
    try:
        import red
        repetidas, red_atrasada = red.revisar()
        for m in repetidas:
            print("RED REPETIDA", m)
        print(f"RED: {len(repetidas)} letras repetidas{', docs/RED.md atrasado (python -I tools/red.py)' if red_atrasada else ''}")
        malo = bool(repetidas) or red_atrasada or malo
    except Exception as e:  # noqa: BLE001
        print("RED: no se pudo revisar:", e)
        malo = True
    # 1.5.6 (EXP-H1, pedido del equipo 3): la versión de tools/alfa.json trae sus notas
    # (M.NOTAS de src/Alfa_Bienvenida/Novedades.lua, con su inglés): tools/notas_version.py.
    if (RAIZ / "tools" / "notas_version.py").exists():
        r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(RAIZ / "tools" / "notas_version.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace",
                           env={**os.environ, "PYTHONIOENCODING": "utf-8"})
        lineas_notas = [l for l in r.stdout.splitlines() if l.strip()]
        for l in lineas_notas:
            if l.startswith(("NOTAS FALTA", "NOTAS AVISO")):
                print(l)
        if r.returncode != 0:
            print("NOTAS DE VERSIÓN: faltan (python -I tools/notas_version.py)")
            malo = True
        else:
            final = next((l for l in reversed(lineas_notas) if l.startswith("NOTAS AL D")), "")
            print("NOTAS DE VERSIÓN: " + (final.split(":", 1)[1].strip() if ":" in final else "al día"))
    # 1.4.1: el mapa del código al día y cada archivo con su cabecera (tools/mapa.py).
    import mapa
    texto_mapa, sin_cabecera = mapa.armar()
    for m in sin_cabecera:
        print("SIN CABECERA", m)
    atrasado = not mapa.SALIDA.exists() or mapa.SALIDA.read_text(encoding="utf-8") != texto_mapa
    print(f"MAPA: {len(sin_cabecera)} archivos sin cabecera{', docs/MAPA.md atrasado (python -I tools/mapa.py)' if atrasado else ''}")
    malo = bool(sin_cabecera) or atrasado or malo
    # 1.4.5 (fase 1 de docs/PLAN-SIN-POLESTAR.md): cuánto usa Alfa todavía de
    # Polestar (tools/sin_polestar.py).
    # 1.4.7: trinquete. Ninguna parte puede subir frente a tools/sin_polestar.json
    # (lo acepta `python -I tools/sin_polestar.py --aceptar`) ni pasar del tope de
    # tools/alfa.json -> sin_polestar (si lo hay).
    try:
        import sin_polestar
        n_polestar, desglose = sin_polestar.contar()
        print(f"POLESTAR: {n_polestar} usos ({desglose}; detalle: python -I tools/sin_polestar.py)")
        # 1.5.0: Alfa ya no usa Polestar: un solo uso que vuelva es falla.
        if n_polestar > 0:
            print("POLESTAR VOLVIÓ: Alfa no puede usar nada del motor de Polestar (python -I tools/sin_polestar.py)")
            malo = True
        suben, bajan = sin_polestar.trinquete()
        for m in suben:
            print("POLESTAR SUBE", m)
        for m in bajan:
            print("POLESTAR BAJA", m)
        if bajan and not suben:
            print("POLESTAR: bajó; acéptalo con python -I tools/sin_polestar.py --aceptar")
        malo = bool(suben) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("POLESTAR: no se pudo contar:", e)
        malo = True
    # 1.5.0 (oleada 3, A): nada del build se parece de más a Polestar
    # (tools/parecido.py --revisar): ningún archivo que viaja con un tramo de 8
    # líneas seguidas iguales a uno de upstream/ (sin upstream/, no hay con qué
    # comparar y pasa).
    if (RAIZ / "tools" / "parecido.py").exists():
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "parecido.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace",
                           env={**os.environ, "ALFA_DIST": str(DIST), "PYTHONIOENCODING": "utf-8"})
        lineas_p = ((r.stdout or "") + (r.stderr or "")).strip().splitlines()
        for l in lineas_p[:-1]:
            print(l)
        print(lineas_p[-1] if lineas_p else "PARECIDO: (sin salida)")
        malo = r.returncode != 0 or malo
    # 1.5.0 (oleada 3, E): las texturas propias de Alfa (tools/texturas_alfa.py): cada
    # una está y la hizo el generador (ninguna viene de Polestar).
    if (RAIZ / "tools" / "texturas_alfa.py").exists():
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "texturas_alfa.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        ultima = ((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-1:] or ["(sin salida)"]
        print(f"TEXTURAS PROPIAS: {'bien' if r.returncode == 0 else 'con problemas'}: {ultima[0]}")
        if r.returncode != 0:
            for l in ((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-20:]:
                print("TEXTURAS PROPIAS FALLA", l)
            malo = True
    # 1.5.8 (integración, equipo 6): la costa del mapa (CostaDatos.lua, TerrenoDatos.lua y las máscaras de acuerdo).
    if (RAIZ / "tools" / "bordes.py").is_file():
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "bordes.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        ultima = ((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-1:] or ["(sin salida)"]
        print(f"BORDES: {'bien' if r.returncode == 0 else 'con problemas'}: {ultima[0]}")
        if r.returncode != 0:
            for l in ((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-20:]:
                print("BORDES FALLA", l)
            malo = True
    # 1.5.0: la serie de punta a punta (tools/serie150.py). 1.5.8 (integración): con el orden de carga del juego
    # (BANCO_ORDEN_JUEGO=1: Alfa_Idioma antes que Alfa), que destapó el inglés colado en 7 idiomas (escenario 8;
    # arreglado en motor/Alfa/Interfaz/Textos.lua, B.T lee el paquete de tu idioma): así no vuelve.
    malo = (sys.stdout.flush() or subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "serie150.py"), "--dist", str(DIST)], cwd=RAIZ,
                                                 env={**os.environ, "BANCO_ORDEN_JUEGO": "1"}).returncode != 0) or malo
    print(f"TIEMPO: {time.time() - inicio:.0f} s con {hilos()} a la vez")
    print("RESULTADO:", "con problemas" if malo else "todo bien")
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
