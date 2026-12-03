import json, os, statistics as st
from collections import Counter, defaultdict
AQUI = os.path.dirname(os.path.abspath(__file__))
d = json.load(open(os.path.join(AQUI, "calidad.json"), encoding="utf-8"))
d = [f for f in d if f["bin"] != "caso"]
def pct(l, p):
    l = sorted(l)
    return l[min(len(l) - 1, int(p * (len(l) - 1) + 0.5))] if l else float("nan")
def flecha(f):  # lo que camina la flecha en el juego
    return f["yd"] if "yd" in f else f["red"]
def mejor(f):
    c = [f.get("sinTope"), f.get("yd") if "yd" in f and not f["corredor"] else None]
    if f.get("redPts", 0) > 2: c.append(f["red"])
    c = [x for x in c if x]
    return min(c) if c else None
print("== Todo (sin casos):", len(d))
print("en el juego la flecha sigue:", Counter(("senderos" if "yd" in f and not f["corredor"] else "corredor" if "yd" in f else "red(" + f["motivo"] + ")") for f in d))
# exceso contra lo mejor conocido
ex = []
for f in d:
    m = mejor(f)
    if m: ex.append((flecha(f) / m, f))
print("exceso contra lo mejor conocido (min de senderos sin tope y la red de bots): med %.2f p90 %.2f; >1.3x %d (%.0f%%); >2x %d (%.0f%%)" % (
    pct([e for e, _ in ex], .5), pct([e for e, _ in ex], .9), sum(1 for e, _ in ex if e > 1.3), 100 * sum(1 for e, _ in ex if e > 1.3) / len(ex),
    sum(1 for e, _ in ex if e > 2), 100 * sum(1 for e, _ in ex if e > 2) / len(ex)))
for tipo in ("senderos", "corredor", "red"):
    l = [(e, f) for e, f in ex if (tipo == "senderos" and "yd" in f and not f["corredor"]) or (tipo == "corredor" and "yd" in f and f["corredor"]) or (tipo == "red" and "yd" not in f)]
    if l:
        print("   %-9s n=%3d exceso med %.2f p90 %.2f >1.3x %d >2x %d" % (tipo, len(l), pct([e for e, _ in l], .5), pct([e for e, _ in l], .9), sum(1 for e, _ in l if e > 1.3), sum(1 for e, _ in l if e > 2)))
# corredor contra sin tope
cs = [(f["yd"] / f["sinTope"], f) for f in d if "yd" in f and f["corredor"] and f.get("sinTope")]
print("corredor / sin tope: n=%d med %.2f p90 %.2f max %.2f; >1.3x %d" % (len(cs), pct([e for e, _ in cs], .5), pct([e for e, _ in cs], .9), max(e for e, _ in cs), sum(1 for e, _ in cs if e > 1.3)))
rl = [(f["red"] / f["sinTope"], f) for f in d if "yd" not in f and f.get("sinTope")]
print("red (por lejos) / sin tope: n=%d med %.2f p90 %.2f max %.2f" % (len(rl), pct([e for e, _ in rl], .5), pct([e for e, _ in rl], .9), max(e for e, _ in rl) if rl else 0))
st_ = [f for f in d if "yd" not in f and f["motivo"] == "lejos"]
print("lejos: %d; sin tope halla camino en %d; sin tope nodos med %s max %s" % (len(st_), sum(1 for f in st_ if f.get("sinTope")), pct([f.get("sinTopeVistos", 0) for f in st_], .5), max(f.get("sinTopeVistos", 0) for f in st_)))
sc = [f for f in d if "yd" not in f and f["motivo"] == "sinCamino"]
print("sinCamino: %d; de ellos la red de bots tiene camino de verdad (más de 2 puntos): %d" % (len(sc), sum(1 for f in sc if f["redPts"] > 2)))
for f in sc:
    print("   sinCamino %s:%s (%.0f,%.0f) z%s -> %s:%s (%.0f,%.0f) z%s recta %.0f red %.0f (%d puntos)" % (f["o"][0], f["o"][1], f["o"][2], f["o"][3], f["zo"], f["d"][0], f["d"][1], f["d"][2], f["d"][3], f["zd"], f["recto"], f["red"], f["redPts"]))
# agua
nad = [f for f in d if f.get("nado", 0) > 0]
print("caminos con tramos a nado: %d de %d con camino (%.0f%%); celdas a nado med %s p90 %s max %s (~%.0f yd por celda)" % (
    len(nad), sum(1 for f in d if "yd" in f), 100 * len(nad) / sum(1 for f in d if "yd" in f), pct([f["nado"] for f in nad], .5), pct([f["nado"] for f in nad], .9), max(f["nado"] for f in nad), 8.33))
big = sorted(nad, key=lambda f: -f["nado"])[:8]
for f in big:
    print("   nado %d celdas: %s (%.0f,%.0f) z%s -> %s (%.0f,%.0f) z%s, %.0f yd (recta %.0f, red %.0f)" % (f["nado"], f["o"][0], f["o"][2], f["o"][3], f["zo"], f["d"][0], f["d"][2], f["d"][3], f["zd"], f["yd"], f["recto"], f["red"]))
# los peores ejemplos de exceso
print("== peores excesos")
for e, f in sorted(ex, key=lambda t: -t[0])[:25]:
    print("   %.2fx %s c%d %s:%s (%.0f,%.0f) z%s -> %s:%s (%.0f,%.0f) z%s | recta %.0f flecha %.0f (%s) sinTope %s red %.0f" % (
        e, f["bin"], f["c"], f["o"][0], f["o"][1], f["o"][2], f["o"][3], f["zo"], f["d"][0], f["d"][1], f["d"][2], f["d"][3], f["zd"],
        f["recto"], flecha(f), "corredor" if f.get("corredor") and "yd" in f else ("senderos" if "yd" in f else "red:" + f["motivo"]), f.get("sinTope"), f["red"]))
# senderos directo > 2x recta: ¿legítimos? (comparado con bots)
s2 = [f for f in d if "yd" in f and not f["corredor"] and f["yd"] > 2 * f["recto"]]
print("== senderos directo > 2x la recta: %d; de ellos la red de bots es >1.3x más corta: %d" % (len(s2), sum(1 for f in s2 if f["redPts"] > 2 and f["red"] * 1.3 < f["yd"])))
for f in sorted(s2, key=lambda f: -(f["yd"] / f["red"]))[:12]:
    print("   %s (%.0f,%.0f) z%s -> %s (%.0f,%.0f) z%s: recta %.0f senderos %.0f red %.0f (%d pts) nado %s" % (f["o"][0], f["o"][2], f["o"][3], f["zo"], f["d"][0], f["d"][2], f["d"][3], f["zd"], f["recto"], f["yd"], f["red"], f["redPts"], f.get("nado")))
