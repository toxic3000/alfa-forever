"""1.5.9 (guías): los vuelos que usa cada ruta y cuántos son de los maestros de vuelo nuevos de la 1.5.8 (los que no
estaban en src/Alfa_Viajes/Nodos.lua de la 1.5.7). Uso: python -I .../vuelos_nuevos.py [carpeta src de las guías]"""
import pathlib
import re
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

antes = subprocess.run(["git", "show", "1a045f7:src/Alfa_Viajes/Nodos.lua"], cwd=RAIZ, capture_output=True).stdout.decode()
antes = {int(x) for x in re.findall(r"^(\d+)\t", antes, re.M)}
hoy = {i: c for i, c in G.leer_lua_viajes("Nodos.lua")}
print("nodos nuevos:", {i: hoy[i] for i in sorted(set(hoy) - antes)})
if len(sys.argv) > 1:
    s = pathlib.Path(sys.argv[1])
    G.SRC, G.CATALOGO = s, s / "Alfa_Guias"
filas, textos = G.leer_generado()
for p in sorted(g for g in filas if g.endswith("/1")):
    gid, v, aprende = p, [], 0
    while gid:
        toks = textos[gid][1].split()
        v += [int(m.group(1)) for t in toks if (m := re.match(r"V(\d+)$", t))]
        for t in toks:
            m = re.match(r"I=(\d+),(-?\d+),(-?\d+)", t)
            if m:
                lug = tuple(int(x) for x in m.groups())
                aprende += any(G.dist(lug, (int(hoy[i][0]), float(hoy[i][1]), float(hoy[i][2]))) < 60 for i in set(hoy) - antes)
        gid = filas[gid]["siguiente"]
    print(p, len(v), "vuelos;", sum(1 for x in v if x not in antes), "a un maestro nuevo; aprende", aprende, "nuevos")
