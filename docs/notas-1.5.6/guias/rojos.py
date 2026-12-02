import sys, pathlib
from collections import Counter
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G
w = G.Mundo()
for corto in ["humano", "orco"]:
    r = G.rutas(w, {corto})[0]
    plan, j = r["plan"], r["jugador"]
    c = Counter(); tot = Counter(); ej = []
    for a in j.acciones:
        if a["tipo"] != "H" or a.get("opcional"):
            continue
        L = a["nivel"]
        for q, partes in a["hechos"]:
            mi = plan.misiones.get(q)
            if not mi: continue
            for k, nv, n in mi.muertes:
                if partes and k not in partes: continue
                b = min(5, (L - 1) // 10)
                tot[b] += 1
                if nv >= L + 4:
                    c[b] += 1
                    if len(ej) < 8: ej.append((q, L, round(nv, 1)))
    print(corto, "objetivos de matar con criaturas 4+ niveles arriba de ti:", sum(c.values()), "de", sum(tot.values()),
          [f"{c[b]}/{tot[b]}" for b in range(6)], "ej (misión, tu nivel, nivel criatura):", ej)
