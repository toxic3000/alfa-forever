"""Prueba de navegación y funcionalidad de Alfa en el banco, con un tope de memoria.

Uso (desde la raíz, después de tools/build.py):
  python -I tools/prueba.py

Corre tools/banco/prueba.lua con todos los módulos: la bienvenida completa,
todas las páginas en los 3 estilos, el mapa (zoom, arrastre, bordes, capas,
tamaño), las ventanas de cada módulo, Lya, combate y eventos. Después corre las
escenas de la galería para el detector de textos cortados.

1.7.9: con candado. Avisa a los 15 minutos, se corta sola a los 30 o con 3 escenas atoradas, y dice en qué
línea se quedaron (código 3; ALFA_PRUEBA_TOPE_MIN=n cambia el tope). Se comprueba con tools/prueba_candado.py.

Termina con código 1 si hay algún error de Lua o algún texto CORTADO. El banco
corre en otro proceso que se corta si pasa de 3 GB o de 5 minutos (un marco de
Blizzard que el banco no simula puede comerse la memoria).

1.4.3 (mejora 95): las escenas corren en paralelo (varios procesos del banco a
la vez; ALFA_PRUEBA_HILOS=n elige cuántos, 1 = una por una como antes). Lo que
se imprime sale en el mismo orden y con el mismo formato que antes.
prueba_ajustes.lua sigue con sus 3 fases en orden (en un mismo trabajo), igual que
los casos de prueba_137c_bugs.lua y las corridas de prueba_140_revision.lua.

1.7.2 (punto 49): también a la vez lo que antes iba en fila: lo que mide tiempos, los
guardianes de Python (g_<nombre>, cada uno en su proceso) y la serie 1.5.0. Lo que falla
solo por tiempo se repite solo al final (más abajo, «con la PC ocupada»). Un guardián
suelto: python -I tools/prueba.py --guardian <nombre>.
"""
import ctypes
import json
import ctypes.wintypes as wt
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import threading
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
from sitio import media_maquina, sitio  # noqa: E402
media_maquina()
SITE = sitio(RAIZ)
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
TOPE_MB, TOPE_S = 3000, 300
# 1.5.6 (C1): prueba_botones clica ahora 1 200 botones (antes 810, sin Talentos, Bolsas,
# Bienvenida ni Mazmorras) y prueba otra vez cada mudo como lo usa el jugador: con 8 escenas
# a la vez no cabía en los 5 minutos de siempre.
TOPES_S = {"prueba_botones.lua": 600, "prueba_190_dia_largo.lua": 600, "prueba_186_ciudades.lua": 600}  # 1.9.0: la corrida larga (4 días + otros 2 tras un /reload)
# 1.7.9 (el candado, pedido de Toxic): el tope era por escena y nunca por el total. El 16/12 una función que se llamaba a
# sí misma dejó 45 entradas al juego dando vueltas 5 minutos cada una, y dos veces: 7 horas sin decir nada. Ahora:
#   * una escena que se corta dice en qué línea iba (ATASCO, tools/banco/run.py) y no se vuelve a correr si iba atorada;
#   * con ATORADAS_MAX atoradas, o a los TOPE_TOTAL_MIN minutos, la prueba entera se corta, dice dónde y sale con 3;
#   * a los AVISO_MIN minutos avisa qué sigue corriendo.
# ALFA_PRUEBA_TOPE_MIN=n cambia el tope total (0 no lo quita: vuelve al de fábrica).
AVISO_MIN, TOPE_TOTAL_MIN, ATORADAS_MAX, ATASCO_ANTES_S = 15, 30, 3, 15
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")


def orden_juego(modulos: str = MODULOS) -> str:
    """Los módulos en el orden en que los carga el juego (1.7.3): alfabético, y antes de cada uno lo que su .toc pide
    (Dependencies y OptionalDeps). Importa para saber de quién es un «EVENTO #n» de /alfa rendimiento: con el orden de la
    lista de arriba, el «PLAYER_REGEN_DISABLED #37» de las bolsas parecía de los puntos del minimapa."""
    quiero, hechos, out = set(modulos.split(",")), set(), []

    def pide(d: str) -> list:
        try:
            t = (DIST / d / (d + ".toc")).read_text("utf-8")
        except OSError:
            return []
        return [x.strip() for k in ("Dependencies", "OptionalDeps")
                for m in re.findall(r"^## %s:(.*)$" % k, t, re.M) for x in m.split(",") if x.strip()]

    def carga(d: str) -> None:
        if d in hechos or d not in quiero:
            return
        hechos.add(d)
        for x in pide(d):
            carga(x)
        out.append(d)

    for d in sorted(quiero, key=str.lower):
        carga(d)
    return ",".join(out)


MODULOS_JUEGO = orden_juego()
if os.environ.get("BANCO_ORDEN_JUEGO") not in (None, "", "0"):
    MODULOS = MODULOS_JUEGO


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
    # 1.7.7 (B-7): «-- banco: BANCO_CUENTA_COPIA=cuenta_actual» entra con esa cuenta de tools/banco/cuentas/ como
    # variables guardadas, en una copia (el banco escribe lo guardado al final y la cuenta no se toca).
    copia = None
    if entorno.get("BANCO_CUENTA_COPIA") and not entorno.get("BANCO_GUARDADAS"):
        import shutil
        origen = RAIZ / "tools" / "banco" / "cuentas" / (entorno["BANCO_CUENTA_COPIA"] + ".lua")
        if origen.exists():
            copia = pathlib.Path(tempfile.mkdtemp(prefix="alfa_cuenta_"))
            shutil.copyfile(origen, copia / origen.name)
            entorno["BANCO_GUARDADAS"] = str(copia / origen.name)
    # 1.9.0 (textos): «-- banco: BANCO_LENGUA=deDE» corre la escena con Alfa en esa lengua, como tools/lenguas.py (el paquete de la
    # lengua, Alfa_Idioma y AlfaIdiomaDB.idioma): así una escena de textos falla con el código de antes sin pasar por el
    # recorrido de las 10 lenguas. Lo que se pase a correr() (BANCO_GUARDADAS, módulos) manda sobre esto.
    lengua = entorno.get("BANCO_LENGUA")
    if lengua and not entorno.get("BANCO_GUARDADAS") and modulos is None:
        import lenguas
        copia = pathlib.Path(tempfile.mkdtemp(prefix="alfa_lengua_"))
        (copia / "guardadas.lua").write_text('AlfaIdiomaDB = { ["idioma"] = "%s" }\n' % lengua, encoding="utf-8")
        entorno["BANCO_GUARDADAS"] = str(copia / "guardadas.lua")
        entorno.setdefault("BANCO_FORMATO_POSICIONAL", "1")
        modulos = lenguas.modulos_de(lengua)
    try:
        return _correr(escena, entorno, modulos, dist)
    finally:
        if copia:
            import shutil
            shutil.rmtree(copia, ignore_errors=True)


class Candado:
    """Lo que corre ahora y lo que se atoró; `vigilar` corta la prueba entera (solo desde main)."""

    def __init__(self):
        self.vivas, self.atoradas, self.llave, self.grupo = {}, [], threading.Lock(), None

    def entra(self, p, escena):
        with self.llave:
            self.vivas[p.pid] = (escena, time.time())

    def sale(self, p, escena, cortado, salida):
        with self.llave:
            self.vivas.pop(p.pid, None)
            if cortado:
                self.atoradas.append((escena, cortado, next((l for l in salida if l.startswith("ATASCO:")), "")))

    def estado(self) -> list:
        with self.llave:
            vivas, atoradas = list(self.vivas.values()), list(self.atoradas)
        ahora = time.time()
        return ([f"   sigue: {e}, {ahora - t:.0f} s" for e, t in sorted(vivas, key=lambda x: x[1])]
                + [f"   atorada: {e} ({c})" + (f"\n      {a[:600]}" if a else "") for e, c, a in atoradas])

    def por_que(self, pasado_s: float, tope_s: float) -> str:
        """-> por qué hay que cortar ya, o "" si puede seguir."""
        if len(self.atoradas) >= ATORADAS_MAX:
            return f"{len(self.atoradas)} escenas se atoraron (tope {ATORADAS_MAX}): algo se queda dando vueltas"
        if pasado_s > tope_s:
            return f"pasó el tope de {tope_s / 60:.0f} minutos para toda la prueba"
        return ""

    def vigilar(self, inicio: float, cortar):
        tope_s = tope_total_min() * 60
        avisado = False
        while True:
            time.sleep(2)
            pasado = time.time() - inicio
            razon = self.por_que(pasado, tope_s)
            if razon:
                print("\n".join([f"CANDADO: prueba cortada a los {pasado / 60:.0f} min: {razon}"] + self.estado()
                                + ["RESULTADO: con problemas (cortada por el candado)"]), flush=True)
                cortar()
                return
            if not avisado and pasado > min(AVISO_MIN * 60, tope_s / 2):
                avisado = True
                print("\n".join([f"CANDADO: lleva {pasado / 60:.0f} min (lo normal son de 5 a 8); se corta a los "
                                 f"{tope_s / 60:.0f}"] + self.estado()), flush=True)


CANDADO = Candado()


def tope_total_min() -> float:
    try:
        return float(os.environ.get("ALFA_PRUEBA_TOPE_MIN") or 0) or TOPE_TOTAL_MIN
    except ValueError:
        return TOPE_TOTAL_MIN


def _correr(escena: str, entorno: dict, modulos, dist):
    codigo = ("import sys, runpy; sys.path.insert(0, %r); sys.argv = ['run.py', %r, %r, %r]; "
              "runpy.run_path(%r, run_name='__main__')" % (str(SITE), str(dist), modulos or MODULOS, escena, str(RAIZ / "tools" / "banco" / "run.py")))
    tope_s = TOPES_S.get(escena, TOPE_S)
    p = subprocess.Popen([sys.executable, "-u", "-c", codigo], cwd=RAIZ, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, env={"BANCO_ATASCO_S": str(max(1, tope_s - ATASCO_ANTES_S)), **os.environ,
                                                        "PYTHONUNBUFFERED": "1", "PYTHONIOENCODING": "utf-8", **(entorno or {})})
    CANDADO.entra(p, escena)
    inicio, salida = time.time(), []
    hilo = threading.Thread(target=lambda: salida.extend(p.stdout.read().decode("utf-8", "replace").splitlines()))
    hilo.start()
    cortado = None
    while p.poll() is None:
        try:
            p.wait(0.25)  # (1.7.2: en cuanto termina, sin esperar el cuarto de segundo)
            break
        except subprocess.TimeoutExpired:
            pass
        mb = memoria_mb(p)
        if mb > TOPE_MB or time.time() - inicio > tope_s:
            p.kill()
            p.wait()
            cortado = f"cortado {'por memoria ' if mb > TOPE_MB else ''}a los {time.time() - inicio:.0f} s con {mb} MB"
            break
    hilo.join(10)
    CANDADO.sale(p, escena, cortado, salida)
    # 1.9.1: si el banco se cayó en Python (lupa que falta, una escena que no existe), no corrió: nunca cuenta como buena.
    if not cortado and any(l.startswith("Traceback (most recent call last)") for l in salida):
        cortado = "el banco no corrió: " + next((l for l in reversed(salida) if l.strip()), "sin motivo")
    return salida, cortado


TOPE_CARGA_MS, TOPE_ARMADAS = 120, 8
# 1.4.8 (O4): el globo de un objeto 5 s (25 veces sus ganchos); hoy ~45 ms en el banco.
TOPE_GLOBO_MS = 150


def tope_entrada(entorno: dict | None = None) -> tuple:
    """-> (True si la entrada pasa del tope, sus líneas) (tools/perfil.py)."""
    lineas = []
    r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "perfil.py")], cwd=RAIZ, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", env={**os.environ, "ALFA_DIST": str(DIST), "PYTHONIOENCODING": "utf-8",
                                                                          **(entorno or {})})
    m = re.search(r"== CARGA de archivos: ([\d.]+) ms", r.stdout)
    g = re.search(r"GU\S{1,3}AS al entrar: \d+ registradas, (\d+) diferidas", r.stdout)
    # 1.5.0: sin el motor de guías de Polestar no hay «guías armadas» que contar (0).
    if not m:
        return True, ["PERFIL: no se pudo medir la entrada"]
    carga, armadas = float(m.group(1)), int(g.group(1)) if g else 0
    lineas.append(f"PERFIL: lectura al entrar {carga:.0f} ms (tope {TOPE_CARGA_MS}), {armadas} guías armadas (tope {TOPE_ARMADAS})")
    # 1.4.8 (O3/O4): la mazmorra y la banda se informan; el globo de objeto tiene tope.
    malo = carga > TOPE_CARGA_MS or armadas > TOPE_ARMADAS
    for nombre in ("MAZMORRA 60 s", "BANDA 40"):
        x = re.search(r"== " + nombre + r"[^:]*: ([\d.]+) ms, basura (\d+) KB", r.stdout)
        if x:
            lineas.append(f"PERFIL: {nombre.lower()} {float(x.group(1)):.0f} ms, basura {x.group(2)} KB")
    gl = re.search(r"== GLOBO DE OBJETO 5 s[^:]*: ([\d.]+) ms", r.stdout)
    if not gl:
        return True, lineas + ["PERFIL: no se pudo medir el globo de objeto"]
    globo = float(gl.group(1))
    lineas.append(f"PERFIL: globo de objeto 5 s {globo:.0f} ms (tope {TOPE_GLOBO_MS})")
    return malo or globo > TOPE_GLOBO_MS, lineas


def _escena(escena: str) -> tuple:
    """Una escena de la lista, con sus corridas especiales. -> (salida, cortado)."""
    salida, cortado = _escena_sola(escena)
    # 1.7.8 (guardianes, ficha 10): las de tools/mazmorra_fiel.json, otra vez con la mazmorra fiel.
    if escena in MAZMORRA_FIEL["escenas"]:
        s, c = correr(escena, {"BANCO_MAZMORRA_FIEL": "1"})
        salida += ["-- " + escena + " con BANCO_MAZMORRA_FIEL=1"] + mazmorra_fiel_lineas(escena, s, c)
        if escena not in MAZMORRA_FIEL["aceptadas"]:
            cortado = cortado or c
    return salida, cortado


def _cargar_mazmorra_fiel() -> dict:
    try:
        d = json.loads((RAIZ / "tools" / "mazmorra_fiel.json").read_text(encoding="utf-8"))
        return {"escenas": list(d.get("escenas") or []), "aceptadas": dict(d.get("aceptadas") or {})}
    except (OSError, ValueError):
        return {"escenas": [], "aceptadas": {}}


MAZMORRA_FIEL = _cargar_mazmorra_fiel()


def mazmorra_fiel_lineas(escena: str, salida: list, cortado) -> list:
    """Una aceptada (tools/mazmorra_fiel.json) que falla sale como AVISO; si ya pasa, se dice para quitarla."""
    razon = MAZMORRA_FIEL["aceptadas"].get(escena)
    if razon is None:
        return salida
    malas = malas_de(salida, cortado)
    if not malas:
        return salida + [f"AVISO MAZMORRA FIEL: {escena} ya pasa con la mazmorra fiel: quítala de «aceptadas» en tools/mazmorra_fiel.json"]
    fuera = set(malas)
    return ([l for l in salida if l not in fuera and not l.startswith("FALLA EN") and not l.startswith("errors:")]
            + [f"AVISO MAZMORRA FIEL: {_limpia(m)} (aceptada en tools/mazmorra_fiel.json)" for m in malas[:3]] + ["errors: 0"])


# 1.9.1 (49): las 40 partidas al azar con la flecha, las mismas en 5 trozos (en fila pasaban de los 300 s de tope con la PC ocupada)
PARTIDAS = {"prueba_182_azar_flecha.lua": [{"BANCO_AZAR": x} for x in ("1-8", "9-16", "17-24", "25-32", "33-40")],
            "prueba_186_destinos_azar.lua": [{"BANCO_CONTINENTE": x, "BANCO_MITAD": m} for x in "01" for m in "12"]}
PARTES_CUENTAS = 4  # 1.9.1 (49): las cuentas viejas, en 4 trozos que corren a la vez (en fila eran unos 20 minutos)


class Junta:
    """Varios trozos de una escena como si fuera una: .result() -> (todas las salidas, el primer corte)."""

    def __init__(self, futuros):
        self.futuros = futuros

    def result(self):
        partes = [f.result() for f in self.futuros]
        return [l for s, _ in partes for l in s], next((c for _, c in partes if c), None)


def _escena_sola(escena: str, parte: tuple | None = None) -> tuple:
    """`parte` = (k, n), k desde 0: solo las cuentas k, k + n, k + 2n... (prueba_149_cuentas.lua). Sin ella, todas."""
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
    if escena == "prueba_189_ajustes_todos.lua":
        # 1.8.9 (batería): todos los ajustes de todas las páginas, de ida y vuelta: fase 1 los cambia, fase 2 los lee tras
        # «recargar» (mismas variables guardadas) y prueba «Restablecer todos».
        carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_ajustes189_"))
        archivo = carpeta / "alfa_banco_guardadas.lua"
        salida, cortado = [], None
        try:
            for fase in ("1", "2"):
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
            # 1.8.9: y las de cada versión que no se guardó nunca (tools/cuentas_versiones.py: cuenta_actual con las
            # migraciones de después sin hacer), que también entran, migran y juegan un rato.
            try:
                import cuentas_versiones
                armadas = cuentas_versiones.armar(carpeta / "armadas")
            except Exception as e:  # noqa: BLE001
                armadas = []
                salida.append(f"ERROR cuentas por versión: {e}")
            todas = cuentas + armadas
            for c in (todas[parte[0]::parte[1]] if parte else todas):
                archivo = carpeta / c.name
                if c.parent != carpeta / "armadas":
                    shutil.copyfile(c, archivo)
                else:
                    archivo = c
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
        # 1.7.8 (guardianes, ficha 6): y con el guardián de AVISO REPETIDO (tools/banco/comun.lua).
        g = {"BANCO_REVISA_GUARDADO": "1", "BANCO_AVISOS_REPETIDOS": "1"}
        salida, cortado = correr(escena, g)
        s, c = correr(escena, {"BANCO_SECRETOS": "azar", **g})
        # 1.5.6 (C4): y con peleas que empiezan y terminan al azar (BANCO_PELEA=azar,
        # api.lua): ni un error de Lua ni un bloqueo; lo demás sale como AVISO.
        p, cp = correr(escena, {"BANCO_PELEA": "azar", **g})
        return (salida + ["-- prueba_140_dia.lua con BANCO_SECRETOS=azar"] + s
                + ["-- prueba_140_dia.lua con BANCO_PELEA=azar"] + p), cortado or c or cp
    if escena == "prueba_178_dia_mazmorra.lua":
        # 1.7.8 (guardianes, ficha 5): el rato en la mazmorra, también con los secretos y las peleas al azar.
        salida, cortado = correr(escena)
        s, c = correr(escena, {"BANCO_SECRETOS": "azar"})
        p, cp = correr(escena, {"BANCO_PELEA": "azar"})
        return (salida + ["-- prueba_178_dia_mazmorra.lua con BANCO_SECRETOS=azar"] + s
                + ["-- prueba_178_dia_mazmorra.lua con BANCO_PELEA=azar"] + p), cortado or c or cp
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


# Las que más tardan van primero, para que no queden solas al final (segundos de procesador medidos en la 1.7.2:
# 176, 101, 98, 93, 86, 69, 56, 43, 38, 38, 30, 28, 26...).
LARGAS = ("prueba_botones.lua", "prueba_137c_bugs.lua", "prueba_140_dia.lua", "prueba_letras.lua", "prueba_150_jugador.lua",
          "prueba_141_raton.lua", "prueba_143_lya.lua", "prueba_170_dia.lua", "prueba_172_enciclopedia_nombres.lua",
          "prueba_139_calidad.lua", "prueba_170_ruta_mixta.lua", "prueba_170_azar.lua", "prueba_159_menu_ventana.lua",
          "prueba_171_uso.lua", "prueba_170_recuadro.lua", "prueba_172_plano.lua", "prueba_158_ciudades.lua", "prueba_149_cuentas.lua",
          "prueba_182_azar_flecha.lua", "prueba_186_destinos_azar.lua", "prueba_190_dia_largo.lua", "prueba_191_cuatro_horas.lua", "prueba_191_ruido.lua")
# De la 1.5.0 a la 1.7.1 las escenas que miden milisegundos (SOLAS) corrían una por una antes que las demás: con 8 a
# la vez el reloj del banco, que era el de la pared, les cobraba los tirones de las otras (entrar al juego dio de 794 a
# 1 130 ms; sola, de 508 a 607). 1.7.2: con el reloj de trabajo dan lo mismo acompañadas. Los topes nunca cambiaron.


# ---------------------------------------------------------------------------
# Los guardianes: lo que revisa Python, cada uno en su proceso (guardian()). g_<nombre>() -> ¿falló?
# ---------------------------------------------------------------------------
def g_visual() -> bool:
    malo = False
    # 1.3.9: la prueba visual (tools/regresion.py): lo que cambió desde la
    # referencia sale como AVISO VISUAL (no falla); una página que no abre o un
    # error de Lua, sí.
    import regresion
    errores_visual, _ = regresion.revisar()
    malo = bool(errores_visual) or malo
    return malo


def g_orillas() -> bool:
    malo = False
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
    return malo


def g_texturas() -> bool:
    malo = False
    # 1.4.0: cada textura nombrada con un texto fijo existe en el build
    # (tools/texturas.py; un ícono que no existe sale verde o vacío en el juego).
    import texturas
    texturas.DIST = DIST
    faltan = texturas.revisar()
    for m in faltan:
        print("TEXTURA FALTA", m)
    print(f"TEXTURAS: {len(faltan)} nombres de textura que no existen")
    malo = bool(faltan) or malo
    return malo


def g_globales() -> bool:
    malo = False
    # 1.4.0: globales por accidente (tools/globales.py, lee el bytecode con lupa).
    sys.path.insert(0, str(SITE))
    import globales
    globales.DIST = DIST
    sueltos = globales.revisar()
    for m in sueltos:
        print("GLOBAL", m)
    print(f"GLOBALES: {len(sueltos)} globales por accidente")
    malo = bool(sueltos) or malo
    return malo


def g_latidos() -> bool:
    malo = False
    # 1.5.1: cada latido en bucle (SetLooping) de src/ arranca con K.Latir o con la
    # guarda de «Menos movimiento» (tools/latidos.py).
    import latidos
    sin_calma = latidos._autoprueba() + latidos.revisar()
    for m in sin_calma:
        print("LATIDO", m)
    print(f"LATIDOS: {len(sin_calma)} bucles de animación sin «Menos movimiento»")
    malo = bool(sin_calma) or malo
    return malo


def g_idiomas() -> bool:
    malo = False
    # 1.5.4: lo traducido en textos/<loc>/*.json llega al juego (src/Alfa_Nucleo/Idiomas/<loc>.lua
    # al día; de la 1.5.1 a la 1.5.3 nadie corrió «textos.py generar» y salía en español).
    import textos
    atrasados = textos.al_dia()
    for m in atrasados:
        print("IDIOMA ATRASADO", m)
    print(f"IDIOMAS AL DÍA: {len(atrasados)} idiomas atrasados")
    malo = bool(atrasados) or malo
    return malo


def g_legal() -> bool:
    malo = False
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
    return malo


def g_planos_juego() -> bool:
    # 1.7.8 (mapa): el plano real de las mazmorras de Forever (tools/planos_juego.py): sus datos de
    # acuerdo con sus máscaras y con la lista de mazmorras.
    import planos_juego
    pr = planos_juego.revisar()
    for m in pr:
        print("PLANOS DEL JUEGO", m)
    print(f"PLANOS DEL JUEGO: {len(pr)} problemas")
    return bool(pr)


def g_cartel() -> bool:
    malo = False
    # 1.7.0 (A1): los carteles de docs/anuncios: textos que caben, contraste y archivos (tools/cartel.py).
    import cartel
    faltan_cartel = cartel.revisar_todo(dist=DIST)
    print("\n".join([f"CARTEL {m}" for m in faltan_cartel] + [f"CARTEL: {len(faltan_cartel)} problemas"]))
    malo = bool(faltan_cartel) or malo
    return malo


def g_datos() -> bool:
    malo = False
    # 1.4.8 (C68): el paquete de datos real (Alfa_Datos del build): tipos,
    # formato, líneas en orden y sin textos (tools/integridad.py).
    import integridad
    problemas_datos, cuentas_datos = integridad.revisar(DIST)
    for m in problemas_datos:
        print("DATOS", m)
    print(f"DATOS: {len(problemas_datos)} problemas en el paquete de datos ({sum(cuentas_datos.values())} registros)")
    malo = bool(problemas_datos) or malo
    return malo


def g_botin() -> bool:
    malo = False
    # 1.7.0 (D2): el botín de cada criatura (Alfa_Datos_Botin del build): formato, % entre 0 y 100, cuántas
    # criaturas, .toc, licencias, el formato que lee DatosBotin.lua y, con las bases en disco, al día.
    import botin
    malo = botin.revisar(DIST / "Alfa_Datos_Botin") != 0 or malo
    return malo


def g_objetos() -> bool:
    malo = False
    # 1.7.2 (28 y 29): las dos listas de la Enciclopedia (objetos de prueba y otras formas de conseguir), al día
    # con los datos (tools/objetos_prueba.py). Sin las bases en disco (otra PC), no se revisa.
    if all((RAIZ / "fuentes" / b / "mundo.sqlite").is_file() for b in ("vmangos", "cmangos")):
        r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "objetos_prueba.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print((r.stdout.strip().splitlines() or [r.stderr.strip()[-300:] or "OBJETOS DE PRUEBA: sin salida"])[-1])
        malo = r.returncode != 0 or malo
    return malo


def g_valor() -> bool:
    malo = False
    # 1.7.0 (E1): lo que vale un objeto se cuenta en un solo lugar (Alfa_Comercio/Valor.lua); quien lea el
    # precio de la subasta por su cuenta necesita su razón en tools/valor.json.
    import valor
    problemas_valor, _, _ = valor.revisar()
    malo = bool(problemas_valor) or malo
    return malo


def g_datos_py() -> bool:
    malo = False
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
        # 1.8.9: ¿hay una migración nueva sin su cuenta de versión?
        import cuentas_versiones
        problemas_versiones = cuentas_versiones.revisar()
        for m in problemas_versiones:
            print("CUENTAS-VERSIONES", m)
        print(f"CUENTAS-VERSIONES: {len(problemas_versiones)} problemas con las cuentas de cada versión")
        malo = bool(problemas_versiones) or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("DATOS.PY: no se pudo revisar:", e)
        malo = True
    return malo


def g_mapas() -> bool:
    malo = False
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
    return malo


def g_claves() -> bool:
    malo = False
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
    return malo


def g_guias() -> bool:
    malo = False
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
    return malo


def g_viajes() -> bool:
    malo = False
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
    return malo


def g_pisos() -> bool:
    malo = False
    # 1.7.2 (18 a 20): los lugares a donde la altura engaña (tools/senderos_pisos.py): cada renglón, con un piso ahí en el
    # mapa a pie empacado. Necesita el python del .venv (lupa); sin él, pasa.
    venv = RAIZ / ".venv" / "Scripts" / "python.exe"
    if venv.exists():
        r = subprocess.run([str(venv), "-I", "-X", "utf8", str(RAIZ / "tools" / "senderos_pisos.py"), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print("\n".join(r.stdout.strip().splitlines()[-6:]) or f"LLEGADAS: {r.stderr.strip()[-300:] or 'sin salida'}")
        malo = r.returncode != 0 or malo
    return malo


def g_cliente() -> bool:
    malo = False
    # 1.7.2 (31 y 32): las piezas del mapa que revela «Reveladas», iguales a las del juego instalado (falla si no), y
    # si el juego cambió desde la última revisión (solo avisa: qué tabla y qué herramienta correr). Sin el juego, pasan.
    for guion, falla in (("revelar.py", True), ("cliente.py", False)):
        r = subprocess.run([sys.executable, "-I", "-X", "utf8", str(RAIZ / "tools" / guion), "--revisar"], cwd=RAIZ,
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        print("\n".join(r.stdout.strip().splitlines()[-6:]) or f"{guion}: {r.stderr.strip()[-300:] or 'sin salida'}")
        malo = (falla and r.returncode != 0) or malo
    return malo


def g_talentos() -> bool:
    malo = False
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
    return malo


def g_restringidas() -> bool:
    malo = False
    # 1.4.3 (98): funciones restringidas del juego (HasRestrictions) fuera de la
    # lista revisada (tools/restringidas.py, tools/restringidas.json).
    import restringidas
    sin_revisar = restringidas.revisar()
    for m in sin_revisar:
        print("RESTRINGIDA", m)
    print(f"RESTRINGIDAS: {len(sin_revisar)} usos sin revisar")
    malo = bool(sin_revisar) or malo
    return malo


def g_tonos() -> bool:
    # 1.7.7 (frente G): la tabla de tonos de Curación cumple sus reglas (tools/tonos.py --revisar: dos de la
    # misma clase no se ven iguales, el nombre se lee, nada sale rojo sólido...). Falla si una regla se rompe.
    r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "tonos.py"), "--revisar"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    salida = (r.stdout or "").strip() or (r.stderr or "").strip()
    for linea in salida.splitlines()[-6:]:
        print(linea)
    return r.returncode != 0


def g_memoria() -> bool:
    malo = False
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
    return malo


def g_secretos() -> bool:
    malo = False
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
    return malo


def g_trampas() -> bool:
    malo = False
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
        # 1.7.8 (guardianes, ficha 8): temporizadores, pcall y errores a mano fuera de su casa; la cuenta solo baja.
        lineas, mal_sueltos = trampas_lua.sueltos_para_prueba()
        for l in lineas:
            print(l)
        malo = mal_sueltos or malo
    except Exception as e:  # noqa: BLE001 (una herramienta rota no debe tumbar la prueba sin decirlo)
        print("TRAMPAS: no se pudo revisar:", e)
        malo = True
    return malo


def g_red() -> bool:
    malo = False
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
    return malo


def g_notas() -> bool:
    malo = False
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
    return malo


def g_mapa() -> bool:
    malo = False
    # 1.4.1: el mapa del código al día y cada archivo con su cabecera (tools/mapa.py).
    import mapa
    texto_mapa, sin_cabecera = mapa.armar()
    for m in sin_cabecera:
        print("SIN CABECERA", m)
    atrasado = not mapa.SALIDA.exists() or mapa.SALIDA.read_text(encoding="utf-8") != texto_mapa
    print(f"MAPA: {len(sin_cabecera)} archivos sin cabecera{', docs/MAPA.md atrasado (python -I tools/mapa.py)' if atrasado else ''}")
    malo = bool(sin_cabecera) or atrasado or malo
    return malo


def g_polestar() -> bool:
    malo = False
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
    return malo


def g_parecido() -> bool:
    malo = False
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
    return malo


def g_texturas_propias() -> bool:
    malo = False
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
    return malo


def g_bordes() -> bool:
    malo = False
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
    return malo


def g_leer_juego() -> bool:
    # 1.7.2 (48): el lector de lo que guardó el juego (tools/leer_juego.py) con archivos buenos, vacíos, cortados y de
    # otra versión, sin nombres de nadie (tools/prueba_leer_juego.py).
    import prueba_leer_juego
    fallas, casos = prueba_leer_juego.correr()
    for m in fallas:
        print("LEER_JUEGO.PY", m)
    print(f"LEER_JUEGO.PY: {len(fallas)} fallas en {casos} casos de tools/leer_juego.py")
    return bool(fallas)


def g_avisos() -> bool:
    # 1.7.8 (guardianes, ficha 7): un K.Aviso que sale por el botín o las bolsas (BAG_UPDATE, CHAT_MSG_LOOT, ...) dice
    # su suceso o hasta cuándo sirve (suceso=, sirve=, N.Suceso, N.SirveSi); los de antes, con su razón en
    # tools/avisos.json. El 14/12 «se puede abrir» no paraba mientras Toxic mataba y saqueaba.
    import avisos
    lineas, malo = avisos.lineas_para_prueba()
    for l in lineas:
        print(l)
    return malo


def g_tablero() -> bool:
    # 1.8.3 (mejora 50): el tablero de pruebas (tools/cobertura.py): escenas por módulo y errores por versión, en
    # docs/notas-<versión>/tablero.md. Solo informa: nunca falla.
    import cobertura
    for l in cobertura.lineas_para_prueba():
        print(l)
    return False


def g_errores_banco() -> bool:
    # 1.7.8 (guardianes, ficha 9): cada Archivo.lua:línea de un error del juego de verdad (lo guardado en tu WTF, con
    # esta versión o la anterior) tiene su escena con «-- juego: <lugar>» (tools/errores_banco.py). Sin juego, no falla.
    import errores_banco
    lineas, malo = errores_banco.lineas_para_prueba()
    for l in lineas:
        print(l)
    return malo


def g_prisa() -> bool:
    # 1.7.2 (49): con trabajo de más metido a propósito en una copia de Alfa, el tope de tiempo falla y falla otra vez al
    # repetirla (tools/prueba_prisa.py; aquí, el primer caso): repetir lo que falla por tiempo no esconde a un Alfa lento.
    import prueba_prisa
    fallas, _ = prueba_prisa.revisar(prueba_prisa.CASOS[:1], limpias=False)
    for m in fallas:
        print("PRISA", m)
    print(f"PRISA: {len(fallas)} lentitudes a propósito que pasaron sin que nadie lo notara")
    return bool(fallas)


# En el orden en que salen; los largos arrancan con las escenas largas.
GUARDIANES = ("visual", "orillas", "texturas", "globales", "latidos", "idiomas", "legal", "planos_juego", "cartel", "datos", "botin", "objetos", "valor",
              "datos_py", "leer_juego", "mapas", "claves", "guias", "viajes", "pisos", "cliente", "talentos", "restringidas", "tonos", "memoria",
              "secretos", "trampas", "red", "notas", "mapa", "polestar", "parecido", "texturas_propias", "bordes", "prisa",
              "avisos", "errores_banco", "tablero")
GUARDIANES_LARGOS = ("visual", "parecido", "trampas", "globales", "cartel", "botin", "objetos", "polestar")


# ---------------------------------------------------------------------------
# 1.7.2 (punto 49): con la PC ocupada
#
# Antes, lo que mide tiempos corría en fila y solo (13 escenas, 100 s) para que las demás no le robaran el
# procesador, y aun así fallaba con un juego abierto. Ahora el reloj del banco cuenta lo que trabaja su hilo, no lo
# que espera su turno (tools/banco/run.py, reloj_de_trabajo): esas escenas corren con las demás y con los MISMOS
# topes. Queda lo que el reloj no puede quitar (dos programas en el mismo núcleo se estorban en la memoria): si una
# escena falla SOLO por tiempo, se repite al final, sola, hasta dos veces, y esa es la que vale. Si Alfa de verdad se
# volvió lento, falla también sola (tools/prueba_prisa.py lo comprueba metiéndole una espera a propósito).
# ---------------------------------------------------------------------------
TIEMPO_RE = re.compile(r"\d[\d.,]*\s*(?:ms|s|seg|segundos)\b|\btard[aóo]|cortado a los", re.I)
VUELTAS_SOLA = 2


def malas_de(salida: list, cortado) -> list:
    """Por qué falló una escena (lista vacía: salió bien)."""
    malas = [l for l in salida if l.startswith("ERROR") or l.startswith("lupa.lua51.LuaError")]
    if not malas:
        malas = [l for l in salida if l.startswith("FALLA EN")]
    if cortado:
        malas.append(str(cortado))
    elif not malas and not (any(l.startswith("PRUEBA:") for l in salida) and any(l.startswith("errors:") for l in salida)):
        malas.append("ESCENA SIN FIN")
    return malas


def atorada(salida: list, cortado) -> bool:
    """¿Se cortó dando vueltas (1.7.9)? Esa no se repite: sola tardaría otra vez todo el tope."""
    return bool(cortado) and any(l.startswith("ATASCO:") for l in salida)


def por_tiempo(malas: list) -> bool:
    """¿Todo lo que falló es un tiempo? (Lo demás no se repite: falla a la primera.)"""
    return bool(malas) and all(TIEMPO_RE.search(m) and "SIN FIN" not in m and "por memoria" not in m for m in malas)


def _limpia(m: str) -> str:
    return re.sub(r"^ERROR( x\d+)? ?", "", m)[:220]


def decir_escena(escena: str, salida: list, cortado) -> bool:
    """Imprime lo de una escena como siempre. -> True si falló."""
    malo = False
    if escena != "prueba.lua":
        print("--", escena)
    for l in salida:
        if l.startswith(("FALLA EN", "   ", "AVISO", "PRUEBA:", "errores al entrar", "ERROR", "CASO ", "ATASCO:")):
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
    return malo


def sola(nombre: str, antes: list, correr_otra) -> tuple:
    """La repetición: nada más nuestro corriendo. correr_otra() -> (resultado, malas). -> (resultado, ¿falló?)"""
    for vuelta in range(1, VUELTAS_SOLA + 1):
        resultado, malas = correr_otra()
        if not malas:
            print(f"REPETIDA SOLA: {nombre}: bien a la {vuelta}.ª (con las demás corriendo: {_limpia(antes[0])})")
            return resultado, False
        if not por_tiempo(malas):
            break
    print(f"REPETIDA SOLA: {nombre}: también falla sola; no es la PC, es Alfa: {_limpia(malas[0])}")
    return resultado, True


def _ocupada() -> tuple:
    """(libre, total) del procesador de toda la PC, en segundos."""
    if os.name != "nt":
        return 0.0, 0.0
    a, b, c = wt.FILETIME(), wt.FILETIME(), wt.FILETIME()
    ctypes.windll.kernel32.GetSystemTimes(ctypes.byref(a), ctypes.byref(b), ctypes.byref(c))
    libre, nucleo, usuario = (((x.dwHighDateTime << 32) + x.dwLowDateTime) / 1e7 for x in (a, b, c))
    return libre, nucleo + usuario


class _Cuentas(ctypes.Structure):
    _fields_ = [("usuario", ctypes.c_longlong), ("nucleo", ctypes.c_longlong), ("u2", ctypes.c_longlong), ("n2", ctypes.c_longlong),
                ("fallos", wt.DWORD), ("procesos", wt.DWORD), ("vivos", wt.DWORD), ("cortados", wt.DWORD)]


def _cuenta_nuestra():
    """-> fn() -> segundos de procesador de esta prueba y todos los procesos que abre (un «job» de Windows)."""
    if os.name != "nt":
        return lambda: 0.0
    k = ctypes.WinDLL("kernel32")
    k.CreateJobObjectW.restype = k.GetCurrentProcess.restype = wt.HANDLE
    k.AssignProcessToJobObject.argtypes = [wt.HANDLE, wt.HANDLE]
    k.TerminateJobObject.argtypes = [wt.HANDLE, wt.UINT]
    k.QueryInformationJobObject.argtypes = [wt.HANDLE, ctypes.c_int, ctypes.c_void_p, wt.DWORD, ctypes.c_void_p]
    grupo = k.CreateJobObjectW(None, None)
    if not (grupo and k.AssignProcessToJobObject(grupo, k.GetCurrentProcess())):
        return lambda: 0.0

    # (1.7.9: con el candado se van de un golpe esta prueba y todo lo que abrió; nada queda vivo detrás)
    CANDADO.grupo = lambda: k.TerminateJobObject(grupo, 3)

    def cuanto():
        c = _Cuentas()
        k.QueryInformationJobObject(grupo, 1, ctypes.byref(c), ctypes.sizeof(c), None)
        return (c.usuario + c.nucleo) / 1e7
    return cuanto


def guardian(nombre: str) -> tuple:
    """Un guardián (g_<nombre>) en su propio proceso: a la vez que las escenas. -> (lo que dijo, ¿falló?)"""
    p = subprocess.Popen([sys.executable, "-I", "-X", "utf8", str(pathlib.Path(__file__).resolve()), "--guardian", nombre], cwd=RAIZ,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, env={**os.environ, "ALFA_DIST": str(DIST), "PYTHONIOENCODING": "utf-8"})
    dijo, errores = p.communicate()
    texto = dijo.decode("utf-8", "replace").replace("\r\n", "\n")
    if p.returncode not in (0, 1) or (p.returncode == 1 and b"Traceback" in errores):
        texto += f"GUARDIÁN {nombre}: se cayó: " + " | ".join(errores.decode("utf-8", "replace").strip().splitlines()[-3:]) + "\n"
    return texto, p.returncode != 0


def _entrada() -> tuple:
    """tope_entrada() con su texto. -> (texto, ¿falló?)"""
    malo, lineas = tope_entrada()
    return "".join(l + "\n" for l in lineas), malo


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if len(sys.argv) > 2 and sys.argv[1] == "--guardian":
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        sys.path.append(str(SITE))  # (lupa)
        return 1 if globals()["g_" + sys.argv[2]]() else 0
    if not (DIST / "Alfa").is_dir():
        print(f"Falta {DIST}: corre tools/build.py")
        return 1
    # (lenguas, serie150 y casos137c importan «prueba»: que sea este mismo módulo, no otra copia)
    sys.modules["prueba"] = sys.modules[__name__]
    from concurrent.futures import ThreadPoolExecutor
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    inicio, ocupada, trabajado = time.time(), _ocupada(), _cuenta_nuestra()
    malo = False
    salen = 0

    def cortar():
        sys.stdout.flush()
        if CANDADO.grupo:
            CANDADO.grupo()
        os._exit(3)
    threading.Thread(target=CANDADO.vigilar, args=(inicio, cortar), daemon=True).start()

    # prueba.lua y las pruebas de cada área (tools/banco/prueba_*.lua).
    escenas = ["prueba.lua"] + sorted(x.name for x in (RAIZ / "tools" / "banco").glob("prueba_*.lua"))
    galerias = ("galeria.lua", "galeria110.lua")
    import lenguas
    import serie150
    # 1.5.0: la serie de punta a punta (tools/serie150.py). 1.5.8 (integración): con el orden de carga del juego
    # (Alfa_Idioma antes que Alfa), que destapó el inglés colado en 7 idiomas (escenario 8; arreglado en
    # motor/Alfa/Interfaz/Textos.lua, B.T lee el paquete de tu idioma): así no vuelve.
    serie150.MODULOS = MODULOS_JUEGO
    serie = serie150.trabajos(sys.modules[__name__], DIST)
    trabajos_lenguas = lenguas.trabajos()
    orden = sorted(escenas, key=lambda e: (e not in LARGAS, LARGAS.index(e) if e in LARGAS else 0))
    con_tiempo = []  # (nombre, por qué, cómo repetirla)
    # 1.7.2 (49): todo en una sola fila de trabajos, lo más largo primero: las escenas, los guardianes (antes, uno tras
    # otro al final: 5 minutos con la PC ocupada), las lenguas y la serie 1.5.0 (antes, al final y con su propia fila).
    with ThreadPoolExecutor(max_workers=hilos()) as pool:
        def lanzar(e):
            if e == "prueba_149_cuentas.lua":
                return Junta([pool.submit(_escena_sola, e, (k, PARTES_CUENTAS)) for k in range(PARTES_CUENTAS)])
            if e in PARTIDAS:
                return Junta([pool.submit(correr, e, x) for x in PARTIDAS[e]])
            return pool.submit(_escena, e)
        futuro_escena = {e: lanzar(e) for e in orden if e in LARGAS}
        futuro_guardian = {n: pool.submit(guardian, n) for n in GUARDIANES_LARGOS}
        futuro_serie = {n: [(fn, pool.submit(fn)) for fn in fns] for n, (_, fns) in serie.items()}
        futuro_escena.update({e: pool.submit(_escena, e) for e in orden if e not in LARGAS})
        futuro_galeria = {g: pool.submit(correr, g) for g in galerias}
        futuro_lengua = [(clave, pool.submit(fn)) for clave, fn in trabajos_lenguas]
        futuro_entrada = pool.submit(_entrada)
        futuro_guardian.update({n: pool.submit(guardian, n) for n in GUARDIANES if n not in GUARDIANES_LARGOS})

        for escena in escenas:
            salida, cortado = futuro_escena[escena].result()
            malas = malas_de(salida, cortado)
            if por_tiempo(malas) and not atorada(salida, cortado):
                print("--", escena)
                print(f"   se pasó de tiempo con las demás corriendo: se repite sola al final ({_limpia(malas[0])})")
                con_tiempo.append((escena, malas))
                continue
            malo = decir_escena(escena, salida, cortado) or malo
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
        texto_entrada, entrada_mala = futuro_entrada.result()
        print(texto_entrada, end="")
        resultados_lenguas = {clave: f.result() for clave, f in futuro_lengua}
        # 1.4.3 (97): las escenas visuales clave en las 10 lenguas (tools/lenguas.py):
        # un error de Lua falla; desde la 1.5.0 también un texto CORTADO o que SALE
        # de su caja en cualquier lengua (estricto).
        texto_lenguas, lenguas_malas = lenguas.informe(resultados_lenguas, estricto=True)
        for l in texto_lenguas:
            print(l)
        malo = lenguas_malas or malo
        for n in GUARDIANES:
            texto, falla = futuro_guardian[n].result()
            print(texto, end="")
            malo = falla or malo
        resultados_serie = {n: [(fn, f.result()) for fn, f in l] for n, l in futuro_serie.items()}
    # Lo que falló solo por tiempo, otra vez y sin nada nuestro al lado.
    for escena, malas in con_tiempo:
        (salida, cortado), falla = sola(escena, malas, lambda: (lambda r: (r, malas_de(*r)))(_escena(escena)))
        if falla:
            decir_escena(escena, salida, cortado)
            malo = True
    if entrada_mala:
        antes = [l for l in texto_entrada.splitlines() if "tope" in l] or ["PERFIL: la lectura al entrar, en ms"]

        def otra_entrada():
            texto, falla = _entrada()
            return texto, ([texto.strip().replace("\n", "; ") or "0 ms"] if falla else [])
        texto, falla = sola("la lectura al entrar", antes, otra_entrada)
        print(texto, end="")
        malo = falla or malo
    for n, l in resultados_serie.items():
        for i, (fn, corridas) in enumerate(l):
            malas = [m for c in corridas for m in c.fallas if not m.startswith("FALLA EN") or len(c.fallas) == 1]
            if por_tiempo(malas):
                def otra_serie():
                    r = fn()
                    return r, [m for c in r for m in c.fallas if not m.startswith("FALLA EN") or len(c.fallas) == 1]
                l[i] = (fn, sola(f"serie 1.5.0, escenario {n}", malas, otra_serie)[0])
    malo = serie150.informe(serie, {n: [c for _, cs in l for c in cs] for n, l in resultados_serie.items()}) or malo
    libre, total = (b - a for a, b in zip(ocupada, _ocupada()))
    otros = max(0.0, total - libre - trabajado()) / total * 100 if total else 0
    print(f"TIEMPO: {time.time() - inicio:.0f} s con {hilos()} a la vez ({trabajado():.0f} s de trabajo; otros programas usaban "
          f"{otros:.0f} % del procesador)")
    print("RESULTADO:", "con problemas" if malo else "todo bien")
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
