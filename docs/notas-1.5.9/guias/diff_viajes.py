"""1.5.9 (guías): ¿qué cambia en una ruta con los vuelos de la 1.5.8? Corre el planificador con src/Alfa_Viajes de
una versión de git y con el de hoy, y compara: misiones que se dejan, nivel al que se entregan, cazas.
Uso: python -I docs/notas-1.5.9/guias/diff_viajes.py <rev> <raza>
"""
import pathlib
import subprocess
import sys
import tempfile
from collections import Counter

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402


def correr(viajes, raza):
    G.VIAJES = viajes
    w = G.Mundo()
    r = G.rutas(w, {raza})[0]
    return w, r


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    rev, raza = sys.argv[1], sys.argv[2]
    d = pathlib.Path(tempfile.mkdtemp(prefix="guias_viajes_"))
    for nombre in ("Nodos.lua", "Vuelos.lua", "Transportes.lua", "Portales.lua"):
        r = subprocess.run(["git", "show", f"{rev}:src/Alfa_Viajes/{nombre}"], cwd=RAIZ, capture_output=True)
        if r.returncode == 0:
            (d / nombre).write_bytes(r.stdout)
    hoy = G.VIAJES
    w0, r0 = correr(d, raza)
    w1, r1 = correr(hoy, raza)
    j0, j1 = r0["jugador"], r1["jugador"]

    def entregas(j):
        return {a["num"]: (a["nivel"], round(a["t"] / 3600, 1)) for a in j.acciones if a["tipo"] == "E"}
    e0, e1 = entregas(j0), entregas(j1)
    solo0 = sorted(set(e0) - set(e1), key=lambda q: e0[q])
    solo1 = sorted(set(e1) - set(e0), key=lambda q: e1[q])
    print(f"antes {len(e0)} misiones, {j0.t / 3600:.1f} h; ahora {len(e1)}, {j1.t / 3600:.1f} h")
    print("solo antes:", len(solo0))
    for q in solo0:
        mi = r0["plan"].misiones[q]
        print(f"  {q} nv{mi.nivel} min{mi.min} zona {mi.zona} xp {mi.xp} entregada al {e0[q][0]} (h {e0[q][1]})")
    print("solo ahora:", len(solo1))
    for q in solo1:
        mi = r1["plan"].misiones[q]
        print(f"  {q} nv{mi.nivel} min{mi.min} zona {mi.zona} xp {mi.xp} entregada al {e1[q][0]} (h {e1[q][1]})")
    # niveles por hora
    def nivel_a(j):
        out = {}
        for a in j.acciones:
            out.setdefault(a["nivel"], round(a["t"] / 3600, 1))
        return out
    n0, n1 = nivel_a(j0), nivel_a(j1)
    print("nivel: hora antes / ahora")
    print(" ".join(f"{L}:{n0.get(L)}/{n1.get(L)}" for L in range(10, 61, 2)))
    zon0 = Counter(r0["plan"].misiones[q].zona for q in e0)
    zon1 = Counter(r1["plan"].misiones[q].zona for q in e1)
    print("zonas (misiones antes -> ahora):", {z: (zon0[z], zon1[z]) for z in sorted(set(zon0) | set(zon1), key=str) if zon0[z] != zon1[z]})


if __name__ == "__main__":
    main()
