import json, os
from collections import defaultdict
AQUI = os.path.dirname(os.path.abspath(__file__))
d = json.load(open(os.path.join(AQUI, "tiempos.json"), encoding="utf-8"))
def pct(l, p):
    l = sorted(l)
    return l[min(len(l) - 1, int(p * (len(l) - 1) + 0.5))] if l else float("nan")
g = defaultdict(list)
for f in d:
    clase = "caso" if not f["par"][:4].isdigit() else f["par"].split(" ")[0]
    g[(f["v"], f.get("otros", 0.0), clase)].append(f)
    g[(f["v"], f.get("otros", 0.0), "todos")].append(f)
print("%-6s %-5s %-10s %4s | seg hasta camino: med  p90  máx | sin terminar | lo que sigue: senderos/corredor/red | peor cuadro ms med/máx" % ("ver", "otros", "clase", "n"))
for k in sorted(g):
    l = g[k]
    seg = [f["seg"] for f in l if f.get("seg") is not None]
    nst = sum(1 for f in l if f.get("seg") is None)
    if k[0] == "1.4.6":
        fu = "polestar %d / sin %d" % (sum(1 for f in l if f.get("yd")), sum(1 for f in l if not f.get("yd")))
    else:
        fu = "%d/%d/%d" % (sum(1 for f in l if f.get("fuente") == "senderos" and not f.get("corredor")),
                           sum(1 for f in l if f.get("fuente") == "senderos" and f.get("corredor")),
                           sum(1 for f in l if f.get("fuente") == "red"))
    peor = [f.get("peor") or 0 for f in l if f.get("peor") is not None]
    print("%-6s %-5s %-10s %4d | %16.1f %4.1f %5.1f | %3d | %s | %s" % (k[0], k[1], k[2], len(l), pct(seg, .5), pct(seg, .9), max(seg) if seg else -1, nst, fu,
          ("%.1f/%.1f" % (pct(peor, .5), max(peor))) if peor else "-"))
print()
casos = sorted(set(f["par"] for f in d if not f["par"][:4].isdigit()))
for c in casos:
    fila = []
    for v, o in (("1.5.7", 0.0), ("1.5.7", 7.0), ("1.5.6", 0.0), ("1.4.6", 0.0)):
        l = [f for f in d if f["par"] == c and f["v"] == v and f.get("otros", 0.0) == o]
        if l:
            f = l[0]
            fila.append("%s%s: %s s %s %s" % (v, "+7ms" if o else "", "%.1f" % f["seg"] if f.get("seg") is not None else "nunca",
                        ("%.0f yd" % f["yd"]) if f.get("yd") else "", ("(" + ("corredor" if f.get("corredor") else (f.get("fuente") or f.get("motivo") or "")) + ")") if v != "1.4.6" else ""))
    print(c, " | ".join(fila))
