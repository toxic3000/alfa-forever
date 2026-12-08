"""1.5.9 (guías): el mayor número de «Llega a nivel» seguidos sin una entrega de por medio, por ruta, en las
guías de src/ (o en las de una carpeta con --src). Uso: python -I docs/notas-1.5.9/guias/cazas_seguidas.py [--src CARPETA]"""
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[2] / "tools"))
import guias as G  # noqa: E402

if "--src" in sys.argv:
    s = pathlib.Path(sys.argv[sys.argv.index("--src") + 1])
    G.SRC, G.CATALOGO = s, s / "Alfa_Guias"
filas, textos = G.leer_generado()
for p in sorted(g for g in filas if g.endswith("/1")):
    gid, run, mx, lv, cur = p, 0, 0, [], []
    while gid:
        for tok in textos[gid][1].split():
            if tok.startswith("S"):
                run += 1
                cur.append(tok.split("v")[0])
            elif tok.startswith("E"):
                if run > mx:
                    mx, lv = run, cur[:]
                run, cur = 0, []
        gid = filas[gid]["siguiente"]
    if run > mx:
        mx, lv = run, cur[:]
    print(p, mx, lv)
