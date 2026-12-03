"""Instructores de clase (pnj_info: entrena tipo 0) por lado: ¿cuántos son del otro bando y qué tan cerca
quedan de los pueblos del bando contrario? (MotorPasos.lua deEntrenador no mira el lado)."""
import sys, math, pathlib, collections
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from paquete import bloques, lugares
B = bloques()
pnj, info = B["pnj"], B["pnj_info"]
CLASES = {1: "guerrero", 2: "paladín", 3: "cazador", 4: "pícaro", 5: "sacerdote", 7: "chamán", 8: "mago", 9: "brujo", 11: "druida"}
por = collections.defaultdict(lambda: collections.Counter())
lista = collections.defaultdict(list)
for i, t in info.items():
    f = t.split(";")
    if len(f) < 8 or f[4] != "0" or not f[5]:
        continue
    clase, lado = int(f[5]), int(f[7] or 0)
    por[clase][lado] += 1
    for l in lugares(pnj.get(i, "")):
        lista[clase].append((int(i), lado, l))
for clase, cnt in sorted(por.items()):
    print(f"{CLASES.get(clase, clase):10s} Alianza {cnt[1]:2d}  Horda {cnt[2]:2d}  los dos {cnt[0]:2d}")
# Para un guerrero de la Alianza: los lugares donde el más cercano en recta es de la Horda (muestra:
# cada instructor de la Alianza y de la Horda; desde cada maestro de vuelo de la Alianza)
import re
nodos = []
for l in (pathlib.Path(__file__).resolve().parents[3] / "src/Alfa_Viajes/Nodos.lua").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^(\d+)\t(\d+);([-\d.]+);([-\d.]+);(\d)", l)
    if m and m.group(5) in ("1", "3"):
        nodos.append((int(m.group(1)), int(m.group(2)), float(m.group(3)), float(m.group(4))))
for clase in (1, 8, 5):
    malos = []
    for nid, c, x, y in nodos:
        cand = [(math.hypot(l[1] - x, l[2] - y), i, lado) for i, lado, l in lista[clase] if l[0] == c]
        if cand:
            d, i, lado = min(cand)
            if lado == 2:
                malos.append((nid, i, round(d)))
    print(f"{CLASES[clase]}: maestros de vuelo de la Alianza donde el instructor más cercano (en recta) es de la Horda: {malos}")
