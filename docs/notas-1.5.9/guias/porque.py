"""1.5.9 (guías, punto 1): ¿por qué subió la caza con los datos de la 1.5.8? Separa lo que cambió en src/Alfa_Viajes
(maestros y vuelos nuevos de Forever / el lugar y las yardas de los de siempre) y mide lo sensible que es la ruta:
las yardas de cada vuelo (±1 %) y el lugar de cada maestro (±15 yd) movidos al azar (semillas fijas), con la regla de la 1.5.8 y con la nueva.
Uso: python -I docs/notas-1.5.9/guias/porque.py partes|azar [semillas]"""
import multiprocessing as mp
import pathlib
import random
import re
import statistics as st
import subprocess
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

SOLO = {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}
VIEJA, NUEVA = {"COMPROMISO_AL_CRUZAR": False, "CAZAR_ANTES": 2}, {"COMPROMISO_AL_CRUZAR": True, "CAZAR_ANTES": 3}


def de_git(nombre):
    t = subprocess.run(["git", "show", f"1a045f7:src/Alfa_Viajes/{nombre}"], cwd=RAIZ, capture_output=True).stdout.decode()
    return [(int(m.group(1)), m.group(2).split(";")) for m in re.finditer(r"^(\d+)\t(.*)$", t, re.M)]


def viajes(w, filas_n, filas_v):
    w.nodos = {i: (int(c[0]), float(c[1]), float(c[2]), int(c[3])) for i, c in filas_n}
    w.vuelos = defaultdict(dict)
    for i, c in filas_v:
        v = c[0].split(",")
        for j in range(0, len(v) - 1, 2):
            if v[j] and v[j + 1]:
                w.vuelos[i][int(v[j])] = float(v[j + 1])


def una(args):
    nombre, regla, modo, semilla = args
    for k, v in regla.items():
        setattr(G, k, v)
    w = G.Mundo()
    n57, v57 = de_git("Nodos.lua"), de_git("Vuelos.lua")
    n58, v58 = G.leer_lua_viajes("Nodos.lua"), G.leer_lua_viajes("Vuelos.lua")
    viejos = {i for i, _ in n57}
    if modo == "157":
        viajes(w, n57, v57)
    elif modo == "sin forever":   # la 1.5.8 sin sus maestros nuevos
        viajes(w, [x for x in n58 if x[0] in viejos], v58)
    elif modo == "157+forever":   # la 1.5.7 más los maestros y vuelos nuevos
        d58 = dict(v58)
        viajes(w, n57 + [x for x in n58 if x[0] not in viejos], v57 + [(i, d58[i]) for i in d58 if i not in viejos])
    elif modo == "157+lugares":   # los vuelos de la 1.5.7 con el lugar nuevo de los maestros
        viajes(w, [x for x in n58 if x[0] in viejos], v57)
    elif modo == "157+yardas":    # los maestros de la 1.5.7 con las yardas nuevas
        viajes(w, n57, v58)
    if semilla is not None:
        r = random.Random(semilla)
        for i in sorted(w.vuelos):
            for j in sorted(w.vuelos[i]):
                w.vuelos[i][j] *= 1 + r.uniform(-0.01, 0.01)
        # (y el lugar de cada maestro de vuelo, hasta 15 yd: lo que movió al humano en la 1.5.8)
        w.nodos = {i: (c, x + r.uniform(-15, 15), y + r.uniform(-15, 15), l) for i, (c, x, y, l) in sorted(w.nodos.items())}
    out = {}
    for x in G.rutas(w, SOLO):
        c = G.cifras(x["jugador"])
        out[f"{x['faccion']}/{x['corto']}"] = (c["t"] / 3600, c["caza"], c["cruces"])
    return nombre, out


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if sys.argv[1] == "partes":
        tr = [(m, VIEJA, m, None) for m in ("157", "157+forever", "157+lugares", "157+yardas", "sin forever", "158")]
        with mp.Pool(6) as p:
            for n, o in p.imap(una, tr):
                print(f"{n:12}", " ".join(f"{k} {v[1]:.1f} %" for k, v in o.items()))
        return
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    tr = [(nom, regla, "158", s) for nom, regla in (("vieja", VIEJA), ("nueva", NUEVA)) for s in range(1, n + 1)]
    res = defaultdict(list)
    with mp.Pool(7) as p:
        for nom, o in p.imap_unordered(una, tr):
            res[nom].append(o)
    for nom in ("vieja", "nueva"):
        maxs = [max(v[1] for v in o.values()) for o in res[nom]]
        med = [st.mean(v[0] for v in o.values()) for o in res[nom]]
        print(f"regla {nom}: {n} semillas; caza máxima de las 8 rutas: media {st.mean(maxs):.1f}, peor {max(maxs):.1f}, "
              f"pasa del 40 % en {sum(m > 40 for m in maxs)} de {n}; horas (media de 8) {st.mean(med):.1f} ± {st.stdev(med):.1f}; "
              f"cruces máx {max(v[2] for o in res[nom] for v in o.values())}")
        for k in res[nom][0]:
            h, c = [o[k][0] for o in res[nom]], [o[k][1] for o in res[nom]]
            print(f"   {k:11} horas {min(h):.1f}-{max(h):.1f} (desv. {st.stdev(h):.1f})  caza {min(c):.1f}-{max(c):.1f} %")


if __name__ == "__main__":
    main()
