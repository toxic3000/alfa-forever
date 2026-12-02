import sys, pathlib
from collections import Counter
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G
w = G.Mundo()
p = G.Plan(w, 1, "Human", "A")
motivos = Counter(); xp = Counter(); ej = {}
for q in sorted(w.q):
    if p._armar(q) != "objeto sin fuente":
        continue
    m = w.q[q]
    lst = m.get("objetivos") or []
    for i in range(0, len(lst) - 2, 3):
        t, ref = lst[i], lst[i + 1]
        if t != 2: continue
        f = w.obj.get(ref) or {}
        pnj = f.get("pnj", [])
        if p._fuentes(ref, p._armar.__self__.inicio[0] if False else None, 1):
            continue
        if any(w.rango(n) != 0 for n, pct in pnj) and not any(w.rango(n) == 0 and pct >= 5 for n, pct in pnj):
            k = "solo de élites/raros"
        elif any(w.rango(n) == 0 and pct < 5 for n, pct in pnj) and not any(pct >= 5 for n, pct in pnj):
            k = "de normales pero < 5 %"
        elif pnj and not any(w.puntos(n) for n, _ in pnj):
            k = "quien lo suelta no tiene lugar (mazmorra o sin datos)"
        elif f.get("vende") and not any(p._de_mi_lado(v) for v in f.get("vende")):
            k = "solo lo vende el otro bando"
        elif not pnj and not f.get("obj") and not f.get("vende"):
            k = "ninguna fuente en las bases"
        else:
            k = "otro (otro continente, objetos del mundo sin lugar)"
        motivos[k] += 1; xp[k] += int(m.get("xp") or 0)
        ej.setdefault(k, []).append((q, m.get("nivel"), ref))
        break
for k, v in motivos.most_common():
    print(f"{v:4d} misiones, {xp[k]:7d} xp: {k}   ej. {ej[k][:5]}")
