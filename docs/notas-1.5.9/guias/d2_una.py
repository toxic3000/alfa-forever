"""1.5.9 (guías, D2): la pasada de mejora (guias.mejorar) en una raza, con su traza.
Uso: python -I docs/notas-1.5.9/guias/d2_una.py <raza> [presupuesto] [--set NOMBRE=VALOR ...] [--callado]
"""
import pathlib
import sys
import time

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    raza = args[0]
    pres = int(args[1]) if len(args) > 1 and args[1].isdigit() else None
    i = 0
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        i += 1
    w = G.Mundo()
    lista = [(rid, r, f, c, None) for rid, r, f, c in G.RAZAS] + list(G.SKYBORNE)
    for rid, r, f, c, ini in lista:
        if c == raza:
            plan = G.Plan(w, rid, r, f, ini)
            break
    t0 = time.time()
    j, dif, info = G.mejorar(plan, presupuesto=pres, traza=None if "--callado" in args else print)
    a, d = info["antes"], info["despues"]
    print(f"{raza}: {a['t'] / 3600:.2f} h -> {d['t'] / 3600:.2f} h; caza {a['caza']:.1f} -> {d['caza']:.1f}; cruces {a['cruces']} -> {d['cruces']}; "
          f"vueltas {a['vueltas']} ({a['vueltas_s'] / 3600:.1f} h) -> {d['vueltas']} ({d['vueltas_s'] / 3600:.1f} h); "
          f"{info['aceptados']} de {info['corridas']} corridas ({time.time() - t0:.0f} s)")


if __name__ == "__main__":
    main()
