"""Paridad con la 1.4.6: lo mismo en el banco de la 1.4.6 y en el de ahora (1.5.0).

Uso (desde la raíz):
  python -I tools/paridad.py                  arma las dos, corre, compara y escribe la tabla
  python -I tools/paridad.py --sin-build      usa los armados que ya están en dist-paridad/
  python -I tools/paridad.py --dist dist      la versión de ahora desde otra carpeta de build
  python -I tools/paridad.py --rendimiento    solo el tiempo de abrir cada página (5 vueltas intercaladas, tras calentar)
  python -I tools/paridad.py --sin-fotos      sin las capturas lado a lado

La 1.4.6 es la que los jugadores tienen y saben que funciona. Se saca de git (v1.4.6) a
dist-paridad/146/arbol, se arma con SUS herramientas (tools/build.py de esa versión, con
upstream/) y se corre con SU banco; la de ahora se arma en dist-paridad/150. Los dos bancos
cargan el mismo juego fiel (tools/banco/fiel.lua con BANCO_FIEL=1: pantalla de 768, mapas
medidos, objetos que llegan tarde, letras de verdad, lo protegido en pelea), así la
diferencia es de Alfa y no del banco.

Escena: tools/banco/paridad.lua (entrar, cada página y sus botones, cada comando de
/alfa, cada tipo de aviso, la flecha, el mapa, otras ventanas y la pelea). Por acción dice:
  igual | mejor | peor | roto | nuevo | quitado
con la evidencia (errores, bloqueos, si abrió, textos, ventanas, flecha, pines, tiempo,
basura). «roto» y «peor» fallan salvo que estén firmados con su razón en
tools/banco/referencia/paridad_aceptada.json ({"id de la acción": "por qué está bien"}).

Escribe docs/notas-1.5.0/paridad-146.md (la tabla), dist-paridad/paridad.json (todo) y las
capturas lado a lado tools/banco/shot-paridad-<captura>.png (izquierda 1.4.6, derecha 1.5.0).
Termina con 1 si queda algún «roto» o «peor» sin firmar.
"""
from __future__ import annotations

import json
import os
import pathlib
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
from sitio import media_maquina, sitio  # noqa: E402
media_maquina()
SITE = sitio(RAIZ)
BANCO = RAIZ / "tools" / "banco"
BASE = RAIZ / "dist-paridad"
REF = "v1.4.6"
ACEPTADA = BANCO / "referencia" / "paridad_aceptada.json"
TABLA = RAIZ / "docs" / "notas-1.5.0" / "paridad-146.md"
SALIDA = BASE / "paridad.json"
TOPE_S = 900
# El rendimiento: más de 25 % más lento que la 1.4.6 (y al menos MS_MIN ms más, para que el
# ruido del reloj en tiempos chicos no cuente) es «peor».
LENTO, MS_MIN = 1.25, 3.0
PARTES = ["paginas@1/4", "paginas@2/4", "paginas@3/4", "paginas@4/4", "comandos", "avisos,flecha,mapa,ventanas,pelea"]

MODULOS_146 = ("Alfa,Alfa_esMX,Alfa_Idioma,Alfa_Nucleo,Alfa_Guides,Alfa_Guides_Horde,Alfa_Guides_Orc,Alfa_Codex,Alfa_ItemDB,"
               "Alfa_QuestDB,Alfa_Nav,Alfa_Nav_Kalimdor,Alfa_Inicio,Alfa_Rutas,Alfa_Enciclopedia,Alfa_Builds,Alfa_Bolsas,"
               "Alfa_Manada,Alfa_Mazmorras,Alfa_Mundo,Alfa_Comodidades,Alfa_Comercio,Alfa_Recoleccion,Alfa_Pesca,"
               "Alfa_Combate,Alfa_Curacion,Alfa_Bienvenida,Alfa_Lya,Alfa_Vista")


def argumento(nombre: str) -> str | None:
    if nombre in sys.argv:
        i = sys.argv.index(nombre)
        return sys.argv[i + 1] if i + 1 < len(sys.argv) else ""
    return None


# ---------------------------------------------------------------------------
# Las dos versiones
# ---------------------------------------------------------------------------
def enlazar(origen: pathlib.Path, enlace: pathlib.Path) -> None:
    if enlace.exists() or os.path.lexists(enlace):
        return
    if os.name == "nt":
        subprocess.run(["cmd", "/c", "mklink", "/J", str(enlace), str(origen)], capture_output=True, check=True)
    else:
        enlace.symlink_to(origen, target_is_directory=True)


PARCHE_RUN = '''    # (tools/paridad.py) el juego fiel de ahora, también en el banco de la 1.4.6
    _fiel = pathlib.Path(%r)
    if os.environ.get("BANCO_FIEL") not in (None, "", "0"):
        sys.path.insert(0, str(_fiel))
        import fiel_datos
        fiel_datos.datos_fieles(lua, lua.globals(), DIST)
    named((_fiel / "fiel.lua").read_text(encoding="utf-8"), "fiel.lua")
'''


def preparar_146(forzar: bool = False) -> pathlib.Path | None:
    """-> la carpeta del build de la 1.4.6 (dist-paridad/146/dist), armada con sus herramientas."""
    carpeta = BASE / "146"
    arbol, dist = carpeta / "arbol", carpeta / "dist"
    sello = carpeta / "sello.txt"
    commit = subprocess.run(["git", "rev-parse", REF + "^{commit}"], cwd=RAIZ, capture_output=True, text=True).stdout.strip()
    if not forzar and dist.joinpath("Alfa").is_dir() and sello.exists() and sello.read_text(encoding="utf-8").strip() == commit:
        parchar_run_146(arbol)
        return dist
    print(f"PARIDAD: armando la 1.4.6 ({REF} {commit[:7]}) con sus herramientas en {carpeta} ...", flush=True)
    if arbol.exists():
        enlace = arbol / "upstream"
        if os.path.lexists(enlace):
            try:
                os.rmdir(enlace)
            except OSError:
                subprocess.run(["cmd", "/c", "rmdir", str(enlace)], capture_output=True)
        shutil.rmtree(arbol, ignore_errors=True)
    arbol.mkdir(parents=True, exist_ok=True)
    datos = subprocess.run(["git", "archive", "--format=tar", REF], cwd=RAIZ, capture_output=True, check=True).stdout
    import io
    import tarfile
    with tarfile.open(fileobj=io.BytesIO(datos)) as t:
        if hasattr(tarfile, "data_filter"):
            t.extractall(arbol, filter="data")
        else:
            t.extractall(arbol)
    if not (RAIZ / "upstream").is_dir():
        print("PARIDAD: falta upstream/ (Polestar), la 1.4.6 se armaba con él")
        return None
    enlazar(RAIZ / "upstream", arbol / "upstream")
    shutil.rmtree(dist, ignore_errors=True)
    r = subprocess.run([sys.executable, "-I", str(arbol / "tools" / "build.py")], cwd=arbol, capture_output=True, text=True,
                       encoding="utf-8", errors="replace", env={**os.environ, "ALFA_DIST": str(dist), "PYTHONIOENCODING": "utf-8"})
    if r.returncode != 0 or not (dist / "Alfa").is_dir():
        print(((r.stdout or "") + (r.stderr or ""))[-2000:])
        print("PARIDAD: no se pudo armar la 1.4.6")
        return None
    sello.write_text(commit, encoding="utf-8")
    parchar_run_146(arbol)
    return dist


def parchar_run_146(arbol: pathlib.Path) -> None:
    run = arbol / "tools" / "banco" / "run.py"
    s = run.read_bytes().decode("utf-8")
    if "(tools/paridad.py)" in s:
        return
    ancla = '    named((HERE / "comun.lua").read_text(encoding="utf-8"), "comun.lua")'
    i = s.index(ancla)
    j = s.index("\n", i) + 1
    s = s[:j] + PARCHE_RUN % str(BANCO) + s[j:]
    run.write_bytes(s.encode("utf-8"))


def preparar_150(sin_build: bool, otra: str | None) -> pathlib.Path | None:
    if otra:
        d = pathlib.Path(otra)
        return d if d.is_absolute() else RAIZ / d
    dist = BASE / "150"
    if sin_build and (dist / "Alfa").is_dir():
        return dist
    print("PARIDAD: armando la versión de ahora en dist-paridad/150 ...", flush=True)
    r = subprocess.run([sys.executable, "-I", str(RAIZ / "tools" / "build.py")], cwd=RAIZ, capture_output=True, text=True,
                       encoding="utf-8", errors="replace", env={**os.environ, "ALFA_DIST": str(dist), "PYTHONIOENCODING": "utf-8"})
    if r.returncode != 0:
        print(((r.stdout or "") + (r.stderr or ""))[-2000:])
        return None
    return dist


def modulos_150() -> str:
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    return prueba.MODULOS


# ---------------------------------------------------------------------------
# Correr la escena en un banco
# ---------------------------------------------------------------------------
def correr(banco: pathlib.Path, dist: pathlib.Path, modulos: str, entorno: dict, escena: str = "paridad.lua") -> tuple[list, str | None]:
    escena = str(BANCO / escena)
    codigo = ("import sys, runpy; sys.path.insert(0, %r); sys.argv = ['run.py', %r, %r, %r]; "
              "runpy.run_path(%r, run_name='__main__')" % (str(SITE), str(dist), modulos, escena, str(banco / "run.py")))
    p = subprocess.Popen([sys.executable, "-u", "-c", codigo], cwd=RAIZ, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                         env={**os.environ, "PYTHONUNBUFFERED": "1", "PYTHONIOENCODING": "utf-8", "BANCO_FIEL": "1", **entorno})
    salida: list = []
    hilo = threading.Thread(target=lambda: salida.extend(p.stdout.read().decode("utf-8", "replace").splitlines()))
    hilo.start()
    inicio, cortado = time.time(), None
    while p.poll() is None:
        time.sleep(0.25)
        if time.time() - inicio > TOPE_S:
            p.kill()
            p.wait()
            cortado = f"cortado a los {time.time() - inicio:.0f} s"
            break
    hilo.join(10)
    return salida, cortado


def leer(salida: list) -> tuple[dict, dict]:
    acciones, meta = {}, {"errores_lua": [], "cortes": [], "pngs": []}
    for l in salida:
        if l.startswith("PARIDAD\t"):
            try:
                a = json.loads(l.split("\t", 1)[1])
            except ValueError:
                continue
            if a["id"] == "entrar" and "entrar" in acciones:
                continue
            acciones[a["id"]] = a
        elif l.startswith("PARIDAD_VERSION\t"):
            meta["version"] = l.split("\t", 1)[1]
        elif l.startswith(("PARIDAD_PAGINAS\t", "PARIDAD_COMANDOS\t")):
            k, v = l.split("\t", 1)
            meta[k.lower()] = json.loads(v)
        elif l.startswith("PARIDAD_SIN_BOTON\t"):
            meta.setdefault("sin_boton", []).append(l.split("\t", 1)[1])
        elif l.startswith("CORTADO "):
            meta["cortes"].append(l)
        elif l.startswith("PNG "):
            meta["pngs"].append(l[4:].strip())
        elif l.startswith("lupa.lua51.LuaError") or l.startswith("Traceback"):
            meta["errores_lua"].append(l)
    return acciones, meta


def correr_version(nombre: str, banco: pathlib.Path, dist: pathlib.Path, modulos: str, fotos: bool, pool) -> dict:
    capturas = BASE / nombre / "capturas"
    shutil.rmtree(capturas, ignore_errors=True)
    capturas.mkdir(parents=True, exist_ok=True)
    futuros = []
    for parte in PARTES:
        solo, _, grupo = parte.partition("@")
        ent = {"BANCO_PARIDAD_SOLO": solo, "BANCO_CAPTURAS": str(capturas), "BANCO_PARIDAD_GRUPO": grupo or "1/1"}
        if fotos:
            ent["BANCO_PARIDAD_FOTOS"] = "1"
        futuros.append((parte, pool.submit(correr, banco, dist, modulos, ent)))
    acciones, meta = {}, {"cortes": [], "errores_lua": [], "pngs": [], "cortadas": [], "sin_fin": []}
    for parte, f in futuros:
        salida, cortado = f.result()
        a, m = leer(salida)
        acciones.update(a)
        for k in ("cortes", "errores_lua", "pngs", "sin_boton"):
            meta.setdefault(k, [])
            meta[k] += m.get(k, [])
        for k in ("version", "paridad_paginas", "paridad_comandos"):
            if k in m:
                meta[k] = m[k]
        if cortado:
            meta["cortadas"].append(f"{parte}: {cortado}")
        if not any(l.startswith("PARIDAD_FIN") for l in salida):
            meta["sin_fin"].append(parte)
            meta.setdefault("colas", {})[parte] = salida[-15:]
    return {"acciones": acciones, "meta": meta, "capturas": str(capturas)}


# ---------------------------------------------------------------------------
# Comparar
# ---------------------------------------------------------------------------
def efecto(a: dict) -> bool:
    """¿El clic hizo algo que se note? Una ventana nueva, una línea en el chat, un aviso,
    un ajuste que cambió o los textos de la ventana que cambiaron."""
    return bool(a.get("nuevas") or a.get("chat") or a.get("avisos") or a.get("ajustes") or a.get("cambioTexto"))


def comparar(v146: dict, v150: dict, aceptada: dict) -> list:
    """-> filas {id, tipo, veredicto, razones, firmada}."""
    a1, a2 = v146["acciones"], v150["acciones"]
    filas = []
    ids = list(a1) + [i for i in a2 if i not in a1]
    for i in ids:
        x, y = a1.get(i), a2.get(i)
        tipo = (x or y)["tipo"]
        razones, veredicto = [], "igual"

        def peor(m):
            nonlocal veredicto
            razones.append(m)
            if veredicto != "roto":
                veredicto = "peor"

        def roto(m):
            nonlocal veredicto
            razones.append(m)
            veredicto = "roto"

        if x is None:
            veredicto = "nuevo"
            if y.get("errores"):
                roto("error de Lua: " + y["errores"][0][:200])
            if y.get("bloqueos"):
                roto("bloqueado en pelea: " + y["bloqueos"][0][:160])
        elif y is None:
            if tipo == "pagina" or tipo == "pagina2":
                roto("la página ya no existe en la 1.5.0")
            elif tipo == "comando":
                if efecto(x):
                    lo = (x.get("nuevas") or []) + (x.get("chat") or [])[:1] + (x.get("avisos") or [])[:1]
                    roto("el comando ya no existe en la 1.5.0 (la 1.4.6: " + "; ".join(str(s)[:90] for s in lo[:2]) + ")")
                else:
                    veredicto = "quitado"
                    razones.append("el comando ya no existe (en la 1.4.6 no hacía nada que se viera en el banco)")
            elif tipo == "boton":
                pagina = i.split(":")[1]
                if ("pagina:" + pagina) in a2:
                    veredicto = "quitado"
                    razones.append("ese botón ya no está en la página (otro nombre o se quitó)")
                else:
                    veredicto = "quitado"
                    razones.append("su página no está")
            else:
                roto("la acción no corrió en la 1.5.0")
        else:
            e1, e2 = x.get("errores") or [], y.get("errores") or []
            if len(e2) > len(e1):
                roto("error de Lua: " + e2[len(e1)][:220])
            elif e1 and not e2:
                razones.append("la 1.4.6 daba un error de Lua aquí; la 1.5.0 no")
                veredicto = "mejor"
            b1, b2 = x.get("bloqueos") or [], y.get("bloqueos") or []
            if len(b2) > len(b1):
                roto(f"{len(b2)} acciones bloqueadas en pelea: {b2[0][:160]}")
            elif b1 and not b2:
                razones.append(f"la 1.4.6 tenía {len(b1)} bloqueos en pelea")
                veredicto = "mejor" if veredicto == "igual" else veredicto
            if x.get("abrio") and not y.get("abrio"):
                roto("no abrió (la 1.4.6 sí)")
            if tipo in ("boton", "comando") and efecto(x) and not efecto(y) and not (y.get("textos") and y.get("textos") != x.get("textos")):
                lo = (x.get("nuevas") or []) + (x.get("chat") or [])[:1] + (x.get("avisos") or [])[:1]
                if x.get("ajustes"):
                    lo.append(f"cambiaba {x['ajustes']} ajustes")
                if x.get("cambioTexto"):
                    lo.append("cambiaba lo que se ve")
                peor("no hace nada que se vea (la 1.4.6: " + "; ".join(str(s)[:80] for s in lo[:2]) + ")")
            if tipo == "comando":
                malo = [c for c in (y.get("chat") or []) if re.search(r"desconocido|Unknown command|no existe|no conozco|Quisiste decir", c, re.I)]
                bueno = [c for c in (x.get("chat") or []) if not re.search(r"desconocido|Unknown command|no existe|no conozco|Quisiste decir", c, re.I)]
                if malo and bueno:
                    roto("la 1.5.0 no lo reconoce: " + malo[0][:120])
            f1, f2 = len(x.get("fuera") or []), len(y.get("fuera") or [])
            if f2 > f1:
                peor("se sale de la pantalla: " + (y.get("fuera") or [""])[0][:160])
            c1, c2 = x.get("cortados") or 0, y.get("cortados") or 0
            if c2 > c1 + 1:
                peor(f"{c2} textos cortados (la 1.4.6: {c1}): " + ", ".join((y.get("cortadosEj") or [])[:3]))
            t1, t2 = x.get("textos") or [], y.get("textos") or []
            if t1 and len(t2) < 0.5 * len(t1) and x.get("abrio"):
                peor(f"muestra mucho menos ({len(t2)} textos contra {len(t1)})")
            if tipo == "flecha":
                fl1, fl2 = x.get("flecha"), y.get("flecha")
                if fl1 and not fl2:
                    roto("la flecha no sale (la 1.4.6: " + " / ".join(fl1.get("textos") or [])[:120] + ")")
                elif fl1 and fl2 and fl1.get("yd") and fl2.get("yd") and fl2["yd"] > 2 * fl1["yd"] and fl2["yd"] - fl1["yd"] > 150:
                    peor(f"la flecha manda más lejos: {fl2['yd']:.0f} yd contra {fl1['yd']:.0f} yd")
            if tipo == "entrar":
                fl1, fl2 = x.get("flecha"), y.get("flecha")
                if fl1 and not fl2:
                    peor("al entrar no hay flecha ni guía (la 1.4.6: " + " / ".join(fl1.get("textos") or [])[:120] + ")")
            if tipo == "mapa":
                # (los «pines» son las texturas chicas del mapa: solo como dato, el arte de cada
                # versión es otro; lo que se ve lo dicen las capturas)
                p1, p2 = x.get("pines") or 0, y.get("pines") or 0
                if p1 >= 10 and p2 < 0.5 * p1:
                    razones.append(f"texturas chicas en el mapa: {p2} contra {p1} (mirar la captura)")
                s1, s2 = x.get("estirado") or 0, y.get("estirado") or 0
                if s2 > s1:
                    peor(f"arte de mapa estirado y borroso: {s2} piezas (hasta {y.get('estiradoPeor', 0):.1f} veces)")
            ms1, ms2 = x.get("ms") or 0, y.get("ms") or 0
            # (en el barrido corren varias a la vez: aquí solo lo que es mucho más lento; el 25 % lo
            # mide --rendimiento, una por una)
            # (con varios bancos a la vez el reloj miente: solo lo que es 3 veces más lento y 250 ms más)
            if tipo in ("pagina", "ventana", "mapa", "aviso", "pelea") and ms2 > 3 * ms1 and ms2 - ms1 > 250:
                peor(f"mucho más lenta: {ms2:.0f} ms contra {ms1:.0f} ms")
            kb1, kb2 = x.get("kb") or 0, y.get("kb") or 0
            if tipo in ("pagina", "ventana", "mapa") and kb2 > 2 * max(kb1, 1) and kb2 - kb1 > 1024:
                peor(f"más basura: {kb2:.0f} KB contra {kb1:.0f} KB")
            if veredicto == "igual":
                tt1, tt2 = set(t1), set(t2)
                if tt1 and len(tt1 & tt2) < 0.5 * len(tt1):
                    veredicto = "cambió"
                    razones.append(f"otros textos ({len(tt1 & tt2)} de {len(tt1)} iguales)")
        firmada = aceptada.get(i)
        filas.append({"id": i, "tipo": tipo, "veredicto": veredicto, "razones": razones, "firmada": firmada,
                      "e146": x and {k: x.get(k) for k in ("ms", "kb", "abrio")}, "e150": y and {k: y.get(k) for k in ("ms", "kb", "abrio")}})
    # Los botones de cada página, en resumen (sus nombres cambian de una versión a otra:
    # uno por uno solo se comparan los que se llaman igual).
    paginas = sorted({i.split(":")[1] for i in list(a1) + list(a2) if i.startswith("boton:")})
    for pg in paginas:
        def cuenta(acc):
            bs = [v for k, v in acc.items() if k.startswith("boton:" + pg + ":")]
            return len(bs), sum(1 for v in bs if efecto(v) or v.get("nuevas")), sum(1 for v in bs if v.get("errores"))
        n1, e1, r1 = cuenta(a1)
        n2, e2, r2 = cuenta(a2)
        sin1 = len([1 for k in v146["meta"].get("sin_boton", []) if k.startswith(pg + "\t")])
        sin2 = len([1 for k in v150["meta"].get("sin_boton", []) if k.startswith(pg + "\t")])
        razones, veredicto = [f"1.4.6: {e1} de {n1} con efecto; 1.5.0: {e2} de {n2}"], "igual"
        if r2 > r1:
            veredicto = "roto"
            razones.append(f"{r2} botones con error de Lua")
        elif e1 >= 3 and e2 < 0.6 * e1:
            veredicto = "peor"
            razones.append("muchos menos botones que hacen algo")
        elif e2 > e1:
            veredicto = "mejor"
        if sin1 or sin2:
            razones.append(f"no se pudieron volver a encontrar: {sin1} / {sin2}")
        i = "botones:" + pg
        filas.append({"id": i, "tipo": "botones", "veredicto": veredicto, "razones": razones, "firmada": aceptada.get(i),
                      "e146": None, "e150": None})
    return filas


def rendimiento(dist146: pathlib.Path, dist150: pathlib.Path, vueltas: int = 5) -> list:
    """-> [(pagina, ms146, ms150, peor)] con la mediana de `vueltas` corridas, una por una.
    Las dos en el MISMO banco (el de ahora): el de la 1.4.6 es más liviano (sin el detector de
    pelea de mock.lua ni sus envoltorios) y con él la de ahora salía hasta un 30 % «más lenta»
    sin serlo (Comercio: 41 contra 54 ms en bancos distintos; 39 contra 44 en el mismo).
    1.5.0 (ruido): con 3 corridas, cada vez salía «más lenta» una página distinta (bolsas, pesca,
    combate, pantallas...). Ahora: una vuelta de calentamiento de cada una que no cuenta y luego
    `vueltas` (5) intercaladas, 1.4.6, 1.5.0, 1.4.6...; la mediana de cada página."""
    medidas = {"146": {}, "150": {}}
    m150 = modulos_150()
    for vuelta in range(vueltas + 1):
        for nombre, banco, dist, mods in (("146", BANCO, dist146, MODULOS_146), ("150", BANCO, dist150, m150)):
            salida, _ = correr(banco, dist, mods, {"BANCO_PARIDAD_SOLO": "paginas", "BANCO_PARIDAD_BOTONES": "0"})
            if vuelta == 0:
                continue  # (el calentamiento)
            a, _ = leer(salida)
            for i, x in a.items():
                if x["tipo"] == "pagina":
                    medidas[nombre].setdefault(i.split(":", 1)[1], []).append(x["ms"])
    out = []
    for p in sorted(set(medidas["146"]) | set(medidas["150"])):
        a = statistics.median(medidas["146"][p]) if medidas["146"].get(p) else None
        b = statistics.median(medidas["150"][p]) if medidas["150"].get(p) else None
        malo = a is not None and b is not None and b > LENTO * a and b - a > MS_MIN
        out.append((p, a, b, malo))
    return out


def carga(dist146: pathlib.Path, dist150: pathlib.Path, vueltas: int = 3) -> dict:
    """Entrar y abrir por primera vez (tools/banco/paridad_carga.lua), las dos en el mismo banco,
    `vueltas` veces alternadas: la mediana de cada número. -> {"146": {...}, "150": {...}}"""
    m150 = modulos_150()
    crudo = {"146": [], "150": []}
    for _ in range(vueltas):
        for nombre, dist, mods in (("146", dist146, MODULOS_146), ("150", dist150, m150)):
            salida, _ = correr(BANCO, dist, mods, {}, "paridad_carga.lua")
            for l in salida:
                if l.startswith("CARGA	"):
                    crudo[nombre].append(json.loads(l.split("	", 1)[1]))
    out = {}
    for nombre, lista in crudo.items():
        if not lista:
            continue
        med = {}
        for parte in lista[0]:
            med[parte] = {}
            for k, v in lista[0][parte].items():
                if isinstance(v, (int, float)):
                    med[parte][k] = statistics.median([x[parte][k] for x in lista if isinstance(x.get(parte, {}).get(k), (int, float))])
        aperturas = [k for k in med if k not in ("archivos", "entrar")]
        med["total"] = {"ms": med["entrar"]["ms"] + sum(med[k]["ms"] for k in aperturas),
                        "kbAsignados": med["entrar"]["kbAsignados"] + sum(med[k]["kbAsignados"] for k in aperturas),
                        "kbVivos": max(med[k]["kbVivos"] for k in ["entrar"] + aperturas)}
        out[nombre] = med
    (BASE / "carga.json").write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    return out


# ---------------------------------------------------------------------------
# Capturas lado a lado
# ---------------------------------------------------------------------------
def lado_a_lado(cap146: pathlib.Path, cap150: pathlib.Path) -> list:
    from PIL import Image, ImageDraw
    hechas = []
    for viejo in BANCO.glob("shot-paridad-*.png"):  # (las de una corrida anterior no se quedan)
        viejo.unlink()
    for viejo in sorted(cap146.glob("shot-paridad-*.png")):
        nuevo = cap150 / viejo.name
        if not nuevo.exists():
            continue
        a, b = Image.open(viejo).convert("RGB"), Image.open(nuevo).convert("RGB")
        h = max(a.height, b.height) + 28
        img = Image.new("RGB", (a.width + b.width + 12, h), (18, 18, 22))
        img.paste(a, (0, 28))
        img.paste(b, (a.width + 12, 28))
        d = ImageDraw.Draw(img)
        d.text((6, 6), "1.4.6", fill=(220, 200, 120))
        d.text((a.width + 18, 6), "1.5.0", fill=(120, 220, 160))
        destino = BANCO / viejo.name
        img.save(destino)
        hechas.append(destino)
    # las que solo tiene una de las dos
    for nuevo in sorted(cap150.glob("shot-paridad-*.png")):
        if not (cap146 / nuevo.name).exists():
            shutil.copyfile(nuevo, BANCO / nuevo.name.replace("shot-paridad-", "shot-paridad-solo150-"))
    return hechas


# ---------------------------------------------------------------------------
# La tabla
# ---------------------------------------------------------------------------
def escribir_tabla(filas: list, v146: dict, v150: dict, perf: list | None) -> str:
    cuenta = {}
    for f in filas:
        cuenta[f["veredicto"]] = cuenta.get(f["veredicto"], 0) + 1
    sin_firma = [f for f in filas if f["veredicto"] in ("roto", "peor") and not f["firmada"]]
    l = ["# Paridad 1.5.0 contra 1.4.6", "",
         "Generado por `python -I tools/paridad.py` (no editar a mano: se reescribe). Las dos versiones corren",
         "la misma escena (`tools/banco/paridad.lua`) en su propio banco, con el mismo juego fiel",
         "(`tools/banco/fiel.lua`, `BANCO_FIEL=1`: pantalla de 768, mapas medidos, objetos que llegan tarde,",
         "letras de verdad, lo protegido en pelea). Ver `docs/notas-1.5.0/banco-vs-juego.md`.", "",
         f"- 1.4.6: {v146['meta'].get('version', '?')} · 1.5.0: {v150['meta'].get('version', '?')}",
         f"- Acciones: {len(filas)} · " + " · ".join(f"{k}: {v}" for k, v in sorted(cuenta.items())),
         f"- **Rotas o peores sin firmar: {len(sin_firma)}** (se firman en `tools/banco/referencia/paridad_aceptada.json`)", ""]
    for nombre, v in (("1.4.6", v146), ("1.5.0", v150)):
        m = v["meta"]
        if m.get("cortadas") or m.get("sin_fin") or m.get("errores_lua"):
            l.append(f"- Banco {nombre}: cortadas {m.get('cortadas')}, sin fin {m.get('sin_fin')}, errores {m.get('errores_lua')[:3]}")
    if perf:
        l += ["", "## Abrir cada página (mediana de 3 corridas, ms del banco)", "", "| página | 1.4.6 | 1.5.0 | |", "|---|---:|---:|---|"]
        for p, a, b, malo in perf:
            l.append(f"| {p} | {'' if a is None else f'{a:.1f}'} | {'' if b is None else f'{b:.1f}'} | {'**más de 25 % más lenta**' if malo else ''} |")
    orden = {"roto": 0, "peor": 1, "quitado": 2, "cambió": 3, "nuevo": 4, "mejor": 5, "igual": 6}
    l += ["", "## Acciones", "", "| acción | veredicto | evidencia | firmada |", "|---|---|---|---|"]
    for f in sorted(filas, key=lambda f: (orden.get(f["veredicto"], 9), f["id"])):
        # cada botón suelto solo si algo está mal (el resumen por página va en «botones:<página>»)
        if f["tipo"] == "boton" and f["veredicto"] in ("igual", "nuevo", "quitado", "cambió", "mejor"):
            continue
        ev = "; ".join(f["razones"]) or ""
        if not ev and f["e146"] and f["e150"]:
            ev = f"{(f['e146'].get('ms') or 0):.0f} → {(f['e150'].get('ms') or 0):.0f} ms"
        ev = ev.replace("|", "/").replace("\n", " ")[:300]
        l.append(f"| `{f['id']}` | {f['veredicto']} | {ev} | {f['firmada'] or ''} |")
    texto = "\n".join(l) + "\n"
    TABLA.write_bytes(texto.encode("utf-8"))
    return texto


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    sin_build = "--sin-build" in sys.argv
    otra = argumento("--dist")
    fotos = "--sin-fotos" not in sys.argv
    BASE.mkdir(exist_ok=True)
    inicio = time.time()
    dist146 = preparar_146()
    dist150 = preparar_150(sin_build, otra)
    if not dist146 or not dist150:
        print("PARIDAD: no se pudo armar alguna de las dos versiones")
        return 1
    if "--carga" in sys.argv:
        c = carga(dist146, dist150)
        for parte in ("archivos", "entrar", "enciclopedia", "planes", "total"):
            x, y = c.get("146", {}).get(parte, {}), c.get("150", {}).get(parte, {})
            print(f"CARGA {parte}: " + " · ".join(f"{k} {x.get(k, 0):.0f} → {y.get(k, 0):.0f}" for k in sorted(set(x) | set(y))))
        t1, t2 = c.get("146", {}).get("total", {}), c.get("150", {}).get("total", {})
        peor = [k for k in ("ms", "kbAsignados", "kbVivos") if t2.get(k, 0) > t1.get(k, 0)]
        print("CARGA: la 1.5.0 " + ("cuesta lo mismo o menos que la 1.4.6 en todo" if not peor else "cuesta más en: " + ", ".join(peor)))
        return 0
    if "--rendimiento" in sys.argv:
        perf = rendimiento(dist146, dist150)
        for p, a, b, malo in perf:
            print(f"RENDIMIENTO {p}: 1.4.6 {a} ms, 1.5.0 {b} ms{' MÁS LENTA' if malo else ''}")
        lentas = [p for p in perf if p[3]]
        print(f"RENDIMIENTO: {len(lentas)} páginas más de 25 % más lentas que la 1.4.6")
        (BASE / "rendimiento.json").write_text(json.dumps(perf, ensure_ascii=False), encoding="utf-8")
        return 1 if lentas else 0
    banco146 = BASE / "146" / "arbol" / "tools" / "banco"
    with ThreadPoolExecutor(max_workers=9) as pool:
        f146 = pool.submit(correr_version, "146", banco146, dist146, MODULOS_146, fotos, pool)
        v150 = correr_version("150", BANCO, dist150, modulos_150(), fotos, pool)
        v146 = f146.result()
    aceptada = {}
    if ACEPTADA.exists():
        aceptada = json.loads(ACEPTADA.read_text(encoding="utf-8"))
    filas = comparar(v146, v150, aceptada)
    perf = None
    if (BASE / "rendimiento.json").exists():
        perf = [tuple(x) for x in json.loads((BASE / "rendimiento.json").read_text(encoding="utf-8"))]
    escribir_tabla(filas, v146, v150, perf)
    SALIDA.write_text(json.dumps({"146": v146, "150": v150, "filas": filas}, ensure_ascii=False), encoding="utf-8")
    if fotos:
        hechas = lado_a_lado(pathlib.Path(v146["capturas"]), pathlib.Path(v150["capturas"]))
        print(f"PARIDAD: {len(hechas)} capturas lado a lado en tools/banco/shot-paridad-*.png")
    cuenta = {}
    for f in filas:
        cuenta[f["veredicto"]] = cuenta.get(f["veredicto"], 0) + 1
    sin_firma = [f for f in filas if f["veredicto"] in ("roto", "peor") and not f["firmada"]]
    for v, n in (("1.4.6", v146), ("1.5.0", v150)):
        m = n["meta"]
        if m.get("cortadas") or m.get("sin_fin"):
            print(f"PARIDAD BANCO {v}: cortadas {m.get('cortadas')} sin fin {m.get('sin_fin')}")
            for parte, cola in (m.get("colas") or {}).items():
                for c in cola[-6:]:
                    print(f"   [{v} {parte}] {c[:200]}")
    for f in sin_firma:
        print(f"PARIDAD {f['veredicto'].upper()}: {f['id']}: {'; '.join(f['razones'])[:300]}")
    print("PARIDAD: " + ", ".join(f"{k} {v}" for k, v in sorted(cuenta.items())) + f" ({time.time() - inicio:.0f} s)")
    print(f"PARIDAD 1.4.6: {len(sin_firma)} rotas o peores sin firmar (tabla en docs/notas-1.5.0/paridad-146.md)")
    malo = bool(sin_firma) or any(n["meta"].get("sin_fin") for n in (v146, v150))
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
