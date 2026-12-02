import sys, pathlib
from collections import Counter
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G
w = G.Mundo()
for rid, raza, fac, corto in [(1, "Human", "A", "humano"), (2, "Orc", "H", "orco")]:
    p = G.Plan(w, rid, raza, fac)
    print(f"== {corto}: {len(p.misiones)} misiones entran (+{len(p.clase)} de clase); fuera:")
    for k, v in sorted(p.fuera.items(), key=lambda x: -x[1]):
        print(f"   {v:5d}  {k}")
    # de las que quedan fuera por grupo/élite: niveles y xp (de tu facción)
    xp = Counter(); n = Counter()
    for q in sorted(w.q):
        r = p._armar(q)
        if isinstance(r, str) and r in ("élite o raro", "de grupo, mazmorra, banda o JcJ", "objeto sin fuente", "objetivo sin lugar", "objetivos muy lejos"):
            m = w.q[q]
            lv = m.get("nivel") or 0
            if 1 <= lv <= 60:
                b = min(5, (lv - 1) // 10)
                xp[(r, b)] += int(m.get("xp") or 0); n[(r, b)] += 1
    for (r, b), v in sorted(n.items()):
        print(f"   {r} nivel {b*10+1}-{b*10+10}: {v} misiones, {xp[(r, b)]} xp")
