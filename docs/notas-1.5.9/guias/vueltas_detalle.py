"""1.5.9 (guías): de qué están hechas las vueltas a un pueblo ya dejado. Para cada vuelta: qué la eligió
(«local» = a mano, «aca» = lo que llevas en este continente, «pueblo» = el siguiente pueblo, «nada»), qué se
hace al llegar (cuántas A/E/H), cuánto viaje, y si al pueblo se vuelve OTRA vez más tarde en el mismo tramo
(entonces lo de esta vuelta podía esperar).
Uso: python -I docs/notas-1.5.9/guias/vueltas_detalle.py [raza] [--set NOMBRE=VALOR ...] [--lista]
"""
import math
import pathlib
import sys
from collections import Counter, defaultdict

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
sys.path.insert(0, str(AQUI))
import guias as G  # noqa: E402
from exp159 import pueblos_de, tramo, LEJOS_YD  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    raza = args[0] if args and not args[0].startswith("--") else "humano"
    i = 0
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        i += 1
    _accion = G.Jugador.accion

    def accion(self, tipo, num, **k):
        k.setdefault("por", getattr(self, "_por", None))
        return _accion(self, tipo, num, **k)
    G.Jugador.accion = accion
    w = G.Mundo()
    r = G.rutas(w, {raza})[0]
    j = r["jugador"]
    acc = [a for a in j.acciones if a["tipo"] in ("A", "E", "H", "S") and a.get("pos")]
    idx, centros = pueblos_de(acc)
    # visitas: tramos seguidos de acciones en el mismo pueblo
    visitas = []
    for n, a in enumerate(acc):
        h = idx[n]
        if visitas and visitas[-1]["h"] == h:
            visitas[-1]["acc"].append(a)
        else:
            visitas.append({"h": h, "acc": [a], "t0": a["t"] - (a.get("dur") or 0.0), "ant_t": acc[n - 1]["t"] if n else 0.0})
    visto, lejos = {}, {}
    vueltas = []
    for k, v in enumerate(visitas):
        a0 = v["acc"][0]
        p = a0["pos"]
        for x in list(lejos):
            if not lejos[x]:
                c = centros[x]
                if p[0] != c[0] or math.hypot(p[1] - c[1], p[2] - c[2]) > LEJOS_YD:
                    lejos[x] = True
        b = tramo(a0["nivel"])
        if k:
            prev = visitas[k - 1]["h"]
            visto[prev] = b
            lejos.setdefault(prev, False)
        h = v["h"]
        if h in visto and visto[h] == b and lejos.get(h):
            # ¿se vuelve otra vez más tarde en el mismo tramo?
            otra = any(visitas[m]["h"] == h and tramo(visitas[m]["acc"][0]["nivel"]) == b for m in range(k + 1, len(visitas)))
            tipos = Counter(a["tipo"] for a in v["acc"])
            vueltas.append({"k": k, "h": h, "por": a0.get("por"), "tipos": dict(tipos), "viaje": v["t0"] - v["ant_t"],
                            "otra": otra, "nivel": a0["nivel"], "n": len(v["acc"]), "primero": a0["tipo"]})
        lejos.pop(h, None)
    tot = sum(x["viaje"] for x in vueltas)
    print(f"{raza}: {len(visitas)} visitas, {len(vueltas)} vueltas, {tot / 3600:.1f} h de viaje en ellas")
    por = Counter(x["por"] for x in vueltas)
    print("  por qué se eligió:", dict(por))
    print("  viaje por motivo (h):", {k: round(sum(x["viaje"] for x in vueltas if x["por"] == k) / 3600, 1) for k in por})
    print("  lo primero que hace:", dict(Counter(x["primero"] for x in vueltas)))
    solo1 = [x for x in vueltas if x["n"] == 1]
    print(f"  vueltas para UNA sola cosa: {len(solo1)} ({sum(x['viaje'] for x in solo1) / 3600:.1f} h) {dict(Counter(x['primero'] for x in solo1))}")
    otra = [x for x in vueltas if x["otra"]]
    print(f"  y luego se vuelve OTRA vez en el tramo: {len(otra)} ({sum(x['viaje'] for x in otra) / 3600:.1f} h)")
    s1o = [x for x in solo1 if x["otra"]]
    print(f"  una sola cosa y se vuelve otra vez: {len(s1o)} ({sum(x['viaje'] for x in s1o) / 3600:.1f} h)")
    largos = sorted(vueltas, key=lambda x: -x["viaje"])[:15]
    print("  las más largas:")
    for x in largos:
        print(f"    L{x['nivel']} {x['viaje'] / 60:.0f} min por={x['por']} {x['tipos']} otra={x['otra']}")
    if "--lista" in args:
        for x in vueltas:
            print("   ", x)


if __name__ == "__main__":
    main()
