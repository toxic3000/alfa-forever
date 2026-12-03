"""Lee QuestPOIBlob/QuestPOIPoint del juego instalado (solo leer) y cuenta misiones con zona. No guarda nada."""
import sys, json, pathlib, collections
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import casc
c = casc.Casc()
blobs = casc.tabla_completa(c, "QuestPOIBlob")
puntos = casc.tabla_completa(c, "QuestPOIPoint")
pts = collections.defaultdict(list)
for k, f in puntos.items():
    if f[-1] is not None:
        pts[int(f[-1])].append([int(f[1]), int(f[2])])
zonas = collections.defaultdict(list)
for k, f in blobs.items():
    obj = f[6] - (1 << 32) if f[6] >= 1 << 31 else f[6]
    if pts.get(k):
        zonas[int(f[5])].append([int(obj), int(f[2]), int(f[1]), pts[k]])
print("blobs", len(blobs), "puntos", len(puntos), "misiones con zona", len(zonas))
qs = sorted(zonas)
print("min", qs[:5], "max", qs[-5:])
print("misiones < 30000:", sum(1 for q in qs if q < 30000))
