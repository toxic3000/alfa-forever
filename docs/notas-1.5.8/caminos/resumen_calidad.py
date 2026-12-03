import json, os, sys, statistics as st
from collections import Counter, defaultdict
AQUI = os.path.dirname(os.path.abspath(__file__))
d = json.load(open(os.path.join(AQUI, "calidad.json"), encoding="utf-8"))
def pct(l, p):
    l = sorted(l)
    if not l: return float("nan")
    return l[min(len(l) - 1, int(p * (len(l) - 1) + 0.5))]
def clase(f):
    if "yd" in f:
        return "corredor" if f["corredor"] else "senderos"
    return "red:" + f["motivo"]
print("pares:", len(d))
for c in (0, 1, None):
    for b in ("100-400", "400-1000", "1000-2000", "2000-3500", "3500-6000", "caso", None):
        l = [f for f in d if (c is None or f["c"] == c) and (b is None or f["bin"] == b)]
        if not l: continue
        cl = Counter(clase(f) for f in l)
        # lo que sigue la flecha: Senderos si halló; si no, la red
        flecha = [(f["yd"] if "yd" in f else f["red"]) / f["recto"] for f in l]
        sen = [f["yd"] / f["recto"] for f in l if "yd" in f and not f["corredor"]]
        red = [f["red"] / f["recto"] for f in l]
        mejor = [min(f.get("sinTope", f.get("yd", 1e9)), f.get("yd", 1e9)) / f["recto"] for f in l if "yd" in f or "sinTope" in f]
        malo = sum(1 for x in flecha if x > 2)
        malo15 = sum(1 for x in flecha if x > 1.5)
        nado = sum(1 for f in l if f.get("nado", 0) > 0)
        print("c=%s bin=%-9s n=%3d | %s | flecha med %.2f p90 %.2f >1.5x %d >2x %d | senderos-directo med %.2f p90 %.2f | red med %.2f p90 %.2f | nado %d | ms med %.0f p90 %.0f max %.0f | vistos med %s p90 %s" % (
            c, b, len(l), dict(cl), pct(flecha, .5), pct(flecha, .9), malo15, malo, pct(sen, .5), pct(sen, .9), pct(red, .5), pct(red, .9), nado,
            pct([f["ms"] for f in l], .5), pct([f["ms"] for f in l], .9), max(f["ms"] for f in l),
            pct([f["vistos"] or 0 for f in l], .5), pct([f["vistos"] or 0 for f in l], .9)))
