"""La serie de pruebas de la 1.5.0: Alfa entera, de punta a punta, sin Polestar.

Uso (desde la raíz):
  python -I tools/serie150.py                 arma Alfa en dist15-serie/ y corre la serie
  python -I tools/serie150.py --sin-build     sin armar (usa lo que ya está en la carpeta)
  python -I tools/serie150.py --dist dist     contra otra carpeta de build (implica --sin-build)
  python -I tools/serie150.py --solo 3,8      solo esos escenarios
  python -I tools/serie150.py --detalle       con las fallas de cada uno

Toxic pidió «una serie de pruebas nuevas que sí sean competentes» antes de instalar la
1.5.0: no piezas sueltas, sino lo que vive el jugador. Cada escenario es una escena grande
del banco (tools/banco/serie150_*.lua, con sus ayudantes en serie150_comun.lua) y revisa
lo que se ve o queda guardado (textos a la vista, marcos, a dónde va la flecha, ajustes):

  1  cuenta vieja (1.4.x, con lo del motor) a la 1.5.0, dos entradas (como un /reload)
  2  un personaje nuevo, sus primeros 15 minutos (un humano y un orco)
  3  un día de viaje a otro continente (Horda y Alianza; /reload a medio viaje; con TomTom)
  4  la pelea empieza a media acción (páginas, guía, datos, Escritorio, talentos, bolsas)
  5  secretos por todos lados en una mazmorra (BANCO_SECRETOS=azar, semilla fija)
  6  las carpetas del motor que quedaron en AddOns (y la limpieza de tools/instalar.py)
  7  solo, sin hermandad ni grupo: nada sale de Alfa
  8  los 10 idiomas (sin inglés colado, sin textos cortados, sin errores)
  9  el presupuesto de rendimiento (lectura al entrar, lo que carga, evaluar, días de juego)

Imprime una línea por escenario y al final «SERIE 1.5.0: N escenarios, M fallas»
(M = escenarios con alguna falla). Termina con 1 si hay fallas. tools/prueba.py reparte
sus corridas entre las demás escenas (1.7.2: trabajos() e informe()).
"""
from __future__ import annotations

import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DIST_SERIE = RAIZ / "dist15-serie"
LENGUAS = ["esMX", "esES", "enUS", "deDE", "frFR", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"]
TOPE_LECTURA_MS = 120
MODULOS = None  # (1.7.2: los que pida quien la corre; tools/prueba.py, con el orden de carga del juego)
MALAS = ("ERROR", "FALLA EN", "lupa.lua51.LuaError", "CORTADO", "SALE ")


def argumento(nombre: str) -> str | None:
    if nombre in sys.argv:
        i = sys.argv.index(nombre)
        return sys.argv[i + 1] if i + 1 < len(sys.argv) else ""
    return None


def armar(dist: pathlib.Path) -> bool:
    r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "build.py")], cwd=RAIZ, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", env={**os.environ, "ALFA_DIST": str(dist)})
    if r.returncode != 0:
        print("BUILD FALLÓ:", ((r.stdout or "") + (r.stderr or "")).strip().splitlines()[-5:])
        return False
    return True


class Corrida:
    """Una corrida de una escena: sus líneas y si salió bien."""

    def __init__(self, nombre: str, salida: list, cortado: str | None):
        self.nombre, self.salida, self.cortado = nombre, salida, cortado
        self.fallas = [l for l in salida if l.startswith(MALAS)]
        if cortado:
            self.fallas.append(f"CORTADA: {cortado}")
        if not cortado and not (any(l.startswith("PRUEBA:") for l in salida) and any(l.startswith("errors:") for l in salida)):
            self.fallas.append("ESCENA SIN FIN (no llegó a PRUEBA_FIN)")

    @property
    def bien(self) -> bool:
        return not self.fallas


def correr(prueba, escena: str, nombre: str, entorno: dict | None = None, modulos: str | None = None) -> Corrida:
    salida, cortado = prueba.correr(escena, entorno or {}, modulos or MODULOS)
    return Corrida(nombre, salida, cortado)


def con_guardadas(prueba, escena: str, nombre: str, fases: list, inicial: pathlib.Path | None = None, entorno: dict | None = None) -> list:
    """Varias corridas con las mismas variables guardadas (como salir y volver a entrar)."""
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_serie150_"))
    archivo = carpeta / "guardadas.lua"
    if inicial:
        shutil.copyfile(inicial, archivo)
    out = []
    try:
        for fase in fases:
            out.append(correr(prueba, escena, f"{nombre}, fase {fase}", {**(entorno or {}), "BANCO_GUARDADAS": str(archivo), "BANCO_FASE": fase}))
    finally:
        shutil.rmtree(carpeta, ignore_errors=True)
    return out


def idioma(prueba, loc: str) -> Corrida:
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix=f"alfa_serie150_{loc}_"))
    try:
        g = carpeta / "guardadas.lua"
        g.write_text('AlfaIdiomaDB = { ["idioma"] = "%s" }\n' % loc, encoding="utf-8")
        return correr(prueba, "serie150_idiomas.lua", loc, {"BANCO_GUARDADAS": str(g), "BANCO_CAPTURAS": str(carpeta / "capturas"),
                                                           "BANCO_FORMATO_POSICIONAL": "1"})
    finally:
        shutil.rmtree(carpeta, ignore_errors=True)


def instalador(dist: pathlib.Path) -> Corrida:
    """Escenario 6, segunda parte: la limpieza de tools/instalar.py (quitar_viejas), en
    carpetas de mentira: solo las viejas de Alfa, respaldadas antes de borrarlas."""
    salida = []

    def falla(m):
        salida.append("ERROR instalar.py: " + m)

    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_serie150_instalar_"))
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        try:
            import instalar
        except Exception as e:  # noqa: BLE001
            falla(f"no se pudo importar: {e}")
            return Corrida("instalar.py", salida + ["PRUEBA: instalar", "errors: 1"], None)
        if not hasattr(instalar, "quitar_viejas"):
            falla("no tiene quitar_viejas()")
            return Corrida("instalar.py", salida + ["PRUEBA: instalar", "errors: 1"], None)
        d, a = carpeta / "dist", carpeta / "AddOns"

        def toc(c: pathlib.Path, autor: str):
            c.mkdir(parents=True)
            (c / f"{c.name}.toc").write_text(f"## Interface: 16001\n## Title: {c.name}\n## Author: {autor}\n", encoding="utf-8")
            (c / "algo.lua").write_text("-- " + c.name + "\n", encoding="utf-8")

        for n in ("Alfa", "Alfa_Nucleo", "Alfa_Guias"):
            toc(d / n, "toxic3000 - La Jauria")
            toc(a / n, "toxic3000 - La Jauria")
        viejas = ["Alfa_Codex", "Alfa_Guides_Horde", "Alfa_Nav", "Alfa_esMX"]
        for n in viejas:
            toc(a / n, "Alfa")
        toc(a / "Alfa_Codex_Extra", "Otro Autor")
        toc(a / "OtroAddon", "Alguien")
        zipv = carpeta / "respaldos" / "AddOns-viejas.zip"
        vistas = instalar.quitar_viejas(d, a, zipv, aplicar=False)
        if sorted(v.name for v in vistas) != sorted(viejas):
            falla("encontró %s (esperaba %s)" % (sorted(v.name for v in vistas), sorted(viejas)))
        if zipv.exists() or not all((a / n).is_dir() for n in viejas):
            falla("sin --aplicar tocó algo")
        instalar.quitar_viejas(d, a, zipv, aplicar=True)
        quedan = sorted(p.name for p in a.iterdir())
        if any((a / n).exists() for n in viejas):
            falla("no borró las viejas: quedan " + ", ".join(quedan))
        for n in ("Alfa", "Alfa_Nucleo", "Alfa_Guias", "Alfa_Codex_Extra", "OtroAddon"):
            if not (a / n).is_dir():
                falla("borró " + n + ", que no es vieja de Alfa")
        if not zipv.exists():
            falla("no dejó el respaldo")
        else:
            with zipfile.ZipFile(zipv) as z:
                nombres = {pathlib.PurePosixPath(x.replace("\\", "/")).parts[0] for x in z.namelist()}
            if nombres != set(viejas):
                falla("el respaldo trae %s (esperaba %s)" % (sorted(nombres), sorted(viejas)))
        bien = not any(l.startswith("ERROR") for l in salida)
        salida += ["INSTALAR: %s" % ("bien" if bien else "con fallas"), "PRUEBA: instalar", "errors: %d" % (0 if bien else 1)]
    finally:
        shutil.rmtree(carpeta, ignore_errors=True)
    return Corrida("instalar.py", salida, None)


def lectura_al_entrar(prueba) -> Corrida:
    """Escenario 9: la lectura de archivos al entrar (tools/perfil.py, como prueba.py)."""
    _, lineas = prueba.tope_entrada({"BANCO_ORDEN_JUEGO": "1"} if MODULOS else None)
    m = re.search(r"lectura al entrar (\d+) ms", "\n".join(lineas))
    salida = [l for l in lineas if l.startswith("PERFIL")]
    if not m:
        salida.append("ERROR no se pudo medir la lectura al entrar")
    elif int(m.group(1)) > TOPE_LECTURA_MS:
        salida.append(f"ERROR la lectura al entrar tarda {m.group(1)} ms (tope {TOPE_LECTURA_MS})")
    return Corrida("lectura al entrar", salida + ["PRUEBA: lectura", "errors: 0"], None)


def trabajos(prueba, dist: pathlib.Path, pedidos=range(1, 10)) -> dict:
    """-> { n = (nombre, [ fn() -> [Corrida] ]) }: cada fn se puede correr a la vez que las demás (1.7.2)."""
    cuenta = RAIZ / "tools" / "banco" / "cuentas" / "cuenta_migracion5.lua"

    def una(escena, nombre, entorno=None):
        return lambda: [correr(prueba, escena, nombre, entorno)]

    def viaje(nombre, lado):
        return lambda: con_guardadas(prueba, "serie150_viaje.lua", nombre, ["1", "2"], entorno={"BANCO_LADO": lado})

    todos = {
        1: ("cuenta vieja a la 1.5.0", [lambda: con_guardadas(prueba, "serie150_cuenta.lua", "cuenta 1.4.x", ["1", "2"], cuenta)]),
        2: ("primeros 15 minutos", [una("serie150_primeros.lua", r, {"BANCO_RAZA": r}) for r in ("Human", "Orc")]),
        3: ("un día de viaje", [viaje("Horda", "Horde"), viaje("Alianza", "Alliance")]
            + [una("serie150_viaje.lua", "con TomTom, " + l, {"BANCO_LADO": l, "BANCO_TOMTOM": "1"}) for l in ("Horde", "Alliance")]),
        4: ("la pelea a media acción", [una("serie150_pelea.lua", "pelea")]),
        5: ("secretos en una mazmorra", [una("serie150_secretos.lua", "semilla 150", {"BANCO_SECRETOS": "azar", "BANCO_SEMILLA": "150"})]),
        6: ("carpetas viejas", [lambda: con_guardadas(prueba, "serie150_viejas.lua", "en el juego", ["1", "2"]), lambda: [instalador(dist)]]),
        7: ("solo, sin hermandad ni grupo", [una("serie150_solo.lua", "solo")]),
        8: ("los 10 idiomas", [(lambda loc: lambda: [idioma(prueba, loc)])(loc) for loc in LENGUAS]),
        9: ("presupuesto de rendimiento", [lambda: [lectura_al_entrar(prueba)], una("serie150_rendimiento.lua", "rendimiento")]),
    }
    return {n: t for n, t in todos.items() if n in pedidos}


def informe(lista: dict, resultados: dict, detalle: bool = False) -> bool:
    """Una línea por escenario y la suma. resultados = { n = [Corrida] } -> True si algo falló."""
    malos = 0
    for n in sorted(resultados):
        corridas = resultados[n]
        fallidas = [c for c in corridas if not c.bien]
        malos += 1 if fallidas else 0
        estado = "bien" if not fallidas else "FALLA en " + ", ".join(c.nombre for c in fallidas)
        print(f"ESCENARIO {n}: {lista[n][0]} ({len(corridas)} corridas): {estado}")
        for c in fallidas:
            for l in c.fallas[:8 if detalle else 3]:
                print(f"   [{c.nombre}] {l[:300]}")
    print(f"SERIE 1.5.0: {len(resultados)} escenarios, {malos} fallas")
    return malos > 0


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    otra = argumento("--dist")
    dist = (RAIZ / otra) if otra and not pathlib.Path(otra).is_absolute() else (pathlib.Path(otra) if otra else DIST_SERIE)
    detalle = "--detalle" in sys.argv
    solo = argumento("--solo")
    pedidos = {int(x) for x in solo.split(",") if x.strip().isdigit()} if solo else set(range(1, 10))
    inicio = time.time()
    if not otra and "--sin-build" not in sys.argv:
        if not armar(dist):
            print("SERIE 1.5.0: 0 escenarios, 1 fallas (no se pudo armar Alfa)")
            return 1
    if not (dist / "Alfa").is_dir():
        print(f"Falta {dist}: corre tools/build.py o quita --sin-build")
        return 1
    os.environ["ALFA_DIST"] = str(dist)
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba  # (lee ALFA_DIST al importarse)
    prueba.DIST = dist

    from concurrent.futures import ThreadPoolExecutor
    lista = trabajos(prueba, dist, pedidos)
    resultados = {n: [] for n in lista}
    with ThreadPoolExecutor(max_workers=prueba.hilos()) as pool:
        futuros = [(n, pool.submit(fn)) for n, (_, fns) in lista.items() for fn in fns]
        for n, f in futuros:
            try:
                resultados[n] += f.result()
            except Exception as e:  # noqa: BLE001 (una corrida rota cuenta como falla, no tumba la serie)
                resultados[n].append(Corrida("serie150.py", [f"ERROR la corrida tronó: {e}"], None))
    malo = informe(lista, resultados, detalle)
    print(f"TIEMPO SERIE: {time.time() - inicio:.0f} s")
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
