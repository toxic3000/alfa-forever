"""1.5.9 (guías, punto 1): variantes de la regla «cazar o cruzar», todas con las mismas cifras (plan con caminos
de verdad, SIN D2). Uso: python -I docs/notas-1.5.9/guias/barrido.py [procesos]
Imprime TODAS las variantes probadas (también las que salen mal)."""
import multiprocessing as mp
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[2] / "tools"))
import guias as G  # noqa: E402

C = "COMPROMISO_AL_CRUZAR"
# (1.ª vuelta, 07/12: 14 variantes; resultados en docs/notas-1.5.9/guias.md. 2.ª: alrededor de la mejor)
VARIANTES = [{C: True, "CAZAR_ANTES": 2}, {C: True, "CAZAR_ANTES": 3}, {C: True, "CAZAR_ANTES": 4}, {C: True, "CAZAR_ANTES": 5},
             {C: True, "CAZAR_ANTES": 3, "VALE_CRUZAR": 1.25}, {C: True, "CAZAR_ANTES": 3, "VALE_CRUZAR": 2.0},
             {C: True, "CAZAR_ANTES": 3, "BANDA": 14}]
SOLO = {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}


def una(v):
    for k, x in v.items():
        setattr(G, k, x)
    w = G.Mundo()
    out = []
    for r in G.rutas(w, SOLO):
        j = r["jugador"]
        c = G.cifras(j)
        rod = sum(1 for a, b, vel in j.piernas if G.rodeo(j.cam, a, b, vel, j.p.lado)[1])
        out.append((f"{r['faccion']}/{r['corto']}", c["t"] / 3600, c["caza"], c["cruces"], c["primer"], rod, c["vueltas"]))
    return v, out


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    with mp.Pool(int(sys.argv[1]) if len(sys.argv) > 1 else 7, maxtasksperchild=1) as pool:
        for v, o in pool.imap(una, VARIANTES, chunksize=1):
            n = len(o)
            print(f"{str(v or 'como la 1.5.8'):58} {sum(x[1] for x in o) / n:6.1f} h (Alianza {sum(x[1] for x in o if x[0][0] == 'A') / 4:.1f}, "
                  f"Horda {sum(x[1] for x in o if x[0][0] == 'H') / 4:.1f}) caza máx {max(x[2] for x in o):.1f} "
                  f"cruces {sum(x[3] for x in o) / n:.1f} (máx {max(x[3] for x in o)}) primer {min(x[4] for x in o)} "
                  f"rodeos máx {max(x[5] for x in o)} vueltas {sum(x[6] for x in o) / n:.0f}", flush=True)
