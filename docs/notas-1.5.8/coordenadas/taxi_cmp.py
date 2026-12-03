import sys, json, pathlib, math, re, struct
RAIZ = pathlib.Path(__file__).resolve().parents[3]
AQUI = pathlib.Path(__file__).parent
sys.path.insert(0, str(AQUI))
from juego import taxi_nodes
t = taxi_nodes()
def fl(u): return struct.unpack("<f", struct.pack("<I", int(u)))[0]
nodos = {}
for l in (RAIZ / "src/Alfa_Viajes/Nodos.lua").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^(\d+)\t(\d+);([-\d.]+);([-\d.]+);(\w*)", l)
    if m:
        nodos[int(m.group(1))] = (int(m.group(2)), float(m.group(3)), float(m.group(4)), m.group(5))
juego = {}
for k, f in t.items():
    pos = f[1]
    x, y, z = (fl(v) for v in pos)
    juego[int(k)] = (int(f[5]), x, y, z, (int(f[6]), int(f[7]), int(f[8])), f[14])
out = []
solo_juego = []
for k in sorted(juego):
    c, x, y, z, flags, monturas = juego[k]
    if k in nodos:
        a = nodos[k]
        d = math.hypot(a[1] - x, a[2] - y) if a[0] == c else float("inf")
        out.append((d, k, c, round(x,1), round(y,1), a))
    else:
        solo_juego.append((k, c, round(x,1), round(y,1), round(z,1), flags, monturas))
out.sort(reverse=True)
print("== Diferencia nodo Alfa vs TaxiNodes del juego (yardas), los 15 mayores:")
for d, k, c, x, y, a in out[:15]:
    print(f"  {k:5d} c{c} juego ({x},{y})  alfa ({a[1]},{a[2]})  d={d:.1f}")
import statistics
ds = [o[0] for o in out if o[0] != float("inf")]
print("comparados", len(out), "mediana", round(statistics.median(ds),2), "max", round(max(ds),1), ">10yd:", sum(1 for d in ds if d > 10))
print("== Solo en el juego (no están en Nodos.lua):", len(solo_juego))
for s in solo_juego: print("  ", s)
print("== Solo en Alfa:", [k for k in nodos if k not in juego])
