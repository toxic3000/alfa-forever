"""1.5.9 (guías, D2): la pasada de mejora contra un control. «vueltas» = guias.mejorar tal cual; «azar» = lo mismo
(las mismas reglas para aceptar y a lo más las mismas corridas por ruta) pero aplazando viajes cualesquiera, no los que
vuelven a un pueblo. Si el azar gana lo mismo, lo que ayuda es rejugar muchas veces, no juntar vueltas.
Uso: python -I docs/notas-1.5.9/guias/d2_control.py [--guardar ARCHIVO]  (guarda lo de «vueltas», para contar159.py)"""
import json
import multiprocessing as mp
import pathlib
import random
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

RUTAS = [("A", c) for c in ("humano", "enano", "elfo", "celeste")] + [("H", c) for c in ("orco", "tauren", "nomuerto", "celeste")]


def azar(semilla):
    """Candidatos al azar: viajes de 60 s o más a algo, estén o no en un pueblo ya dejado; el mismo plazo típico."""
    def cands(j):
        pasos, out = G.pasos_de(j), []
        for i in range(1, len(pasos)):
            p, L, t, viaje, obj = pasos[i]
            if viaje >= G.D2_VIAJE_S and obj and obj[0] in ("A", "E", "H"):
                r = random.Random(f"{semilla}/{obj}")   # (fijo por cosa: no cambia al rejugar)
                if r.random() < 0.3:
                    out.append({"obj": obj, "nivel": L, "otra": L + r.choice((0, 0, 0, 1)), "t": t, "sale": pasos[i - 1][2], "viaje": viaje})
        return out
    return cands


def una(args):
    fac, corto, modo, tope = args
    w = G.Mundo()
    rid, raza, _, _, ini = next(x for x in G.lista_razas() if x[2] == fac and x[3] == corto)
    if modo != "vueltas":
        G.candidatos_d2 = azar(modo)
    _, dif, info = G.mejorar(G.Plan(w, rid, raza, fac, ini), presupuesto=tope)
    return fac, corto, modo, dif, info


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    with mp.Pool(8, maxtasksperchild=1) as pool:
        base = pool.map(una, [(f, c, "vueltas", None) for f, c in RUTAS], chunksize=1)
        todo = list(base)
        tr = [(f, c, f"azar{s}", next(b[4]["corridas"] for b in base if b[:2] == (f, c))) for s in (1, 2) for f, c in RUTAS]
        todo += pool.map(una, tr, chunksize=1)
    for modo in ("vueltas", "azar1", "azar2"):
        l = [x for x in todo if x[2] == modo]
        for f, c, _, dif, i in l:
            a, b = i["antes"], i["despues"]
            print(f"{modo:8} {f}/{c:9} {a['t'] / 3600:.1f} -> {b['t'] / 3600:.1f} h; vueltas {a['vueltas']} -> {b['vueltas']} ({a['vueltas_s'] / 3600:.1f} -> "
                  f"{b['vueltas_s'] / 3600:.1f} h); caza {a['caza']:.1f} -> {b['caza']:.1f}; cruces {a['cruces']} -> {b['cruces']}; {i['aceptados']} de {i['corridas']}")
        n = len(l)
        m = lambda k, q: sum(x[4][q][k] for x in l) / n  # noqa: E731
        print(f"{modo:8} MEDIA {m('t', 'antes') / 3600:.1f} -> {m('t', 'despues') / 3600:.1f} h; vueltas {m('vueltas', 'antes'):.0f} -> {m('vueltas', 'despues'):.0f}; "
              f"corridas {sum(x[4]['corridas'] for x in l) / n:.0f}")
    if "--guardar" in sys.argv:
        pathlib.Path(sys.argv[sys.argv.index("--guardar") + 1]).write_bytes(json.dumps(
            {f"{f}/{c}": [[list(k), list(v)] for k, v in sorted(d.items())] for f, c, _, d, _ in base}).encode("utf-8"))


if __name__ == "__main__":
    main()
