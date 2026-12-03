"""Análisis 1.5.7 (guías, idea D): ¿en qué se va el viaje? Sobre tramos_pie.json (y caminos_pie.json si
está, para el camino de verdad):
  - por raza y tramo: horas del plan, viaje del plan, caminata en recta y con Senderos;
  - cada viaje se clasifica por lo que hace al llegar y por si VUELVE a un pueblo (600 yd) que ya
    dejaste (estando a más de 1500 yd) en el mismo tramo, y por qué vuelve: a entregar (E), a hacer
    (H) o a aceptar (A: una que se abrió después, por nivel o por previa);
  - viajes largos (>= 2000 yd o en grifo/barco/piedra) para 2 cosas o menos.
Uso: python -I idas.py [tabla|vueltas|peores]
"""
import json
import math
import pathlib
import sys
from collections import defaultdict, Counter

AQUI = pathlib.Path(__file__).resolve().parent
R = json.loads((AQUI / "tramos_pie.json").read_text(encoding="utf-8"))
CM = {}
if (AQUI / "caminos_pie.json").exists():
    CM = json.loads((AQUI / "caminos_pie.json").read_text(encoding="utf-8"))
BANDAS = ["1-10", "11-20", "21-30", "31-40", "41-50", "51-60"]
PUEBLO_YD, LEJOS_YD = 600, 1500


def tramo(L):
    return min(5, (L - 1) // 10)


def recta(a, b):
    return math.hypot(a[1] - b[1], a[2] - b[2]) if a[0] == b[0] else None


def real(p):
    """Yardas de verdad de una caminata (Senderos) o None si no se midió / no hay camino."""
    a, b = p["a"], p["b"]
    k = ",".join(str(x) for x in (a[0], round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))
    v = CM.get(k)
    if v is None:
        return None
    return v[0]


def caminatas(clave):
    """-> por tramo: [recta yd, real yd (Senderos; recta si no se midió), segundos recta, segundos real, sin camino]"""
    out = defaultdict(lambda: [0.0, 0.0, 0.0, 0.0, 0, 0])
    for p in R[clave]["piernas"]:
        d = recta(p["a"], p["b"])
        if d is None:
            continue
        b = tramo(p["L"])
        rr = real(p) if d >= 60 else d
        if rr is None:
            k = ",".join(str(x) for x in (p["a"][0], round(p["a"][1], 1), round(p["a"][2], 1), round(p["b"][1], 1), round(p["b"][2], 1)))
            if k in CM:
                out[b][4] += 1  # (sin camino para Senderos)
            rr = d
        rr = max(rr, d)
        out[b][0] += d
        out[b][1] += rr
        out[b][2] += d / p["v"]
        out[b][3] += rr / p["v"]
        out[b][5] += 1
    return out


def tabla():
    tot = defaultdict(float)
    print("raza | tramo | horas plan | viaje plan h (%) | caminata recta h | caminata real h | real/recta | +h | sin camino")
    for clave in sorted(R):
        r = R[clave]
        acc = r["acciones"]
        por_t = defaultdict(float)
        for i in range(1, len(acc)):
            por_t[tramo(acc[i - 1]["nivel"])] += acc[i]["t"] - acc[i - 1]["t"]
        por_t[tramo(acc[-1]["nivel"])] += r["t"] - acc[-1]["t"]
        via = defaultdict(float)
        for v in r["viajes"]:
            via[tramo(v["L"])] += v["dt"]
        cam = caminatas(clave)
        T = [0.0] * 6
        for b in range(6):
            c = cam[b]
            extra = c[3] - c[2]
            print(f"{clave} | {BANDAS[b]} | {por_t[b] / 3600:.1f} | {via[b] / 3600:.1f} ({100 * via[b] / max(1, por_t[b]):.0f} %) | "
                  f"{c[2] / 3600:.1f} | {c[3] / 3600:.1f} | {c[1] / max(1, c[0]):.2f} | +{extra / 3600:.1f} | {c[4]}")
            T[0] += por_t[b]
            T[1] += via[b]
            T[2] += c[2]
            T[3] += c[3]
            T[4] += c[0]
            T[5] += c[1]
            tot[(b, "t")] += por_t[b]
            tot[(b, "via")] += via[b]
            tot[(b, "c2")] += c[2]
            tot[(b, "c3")] += c[3]
        print(f"{clave} | TOTAL | {T[0] / 3600:.1f} | {T[1] / 3600:.1f} ({100 * T[1] / T[0]:.0f} %) | {T[2] / 3600:.1f} | {T[3] / 3600:.1f} | "
              f"{T[5] / max(1, T[4]):.2f} | +{(T[3] - T[2]) / 3600:.1f} | real total {(T[0] + T[3] - T[2]) / 3600:.1f} h, viaje real {100 * (T[1] + T[3] - T[2]) / (T[0] + T[3] - T[2]):.0f} %")
    n = len(R)
    print("\nMEDIA de las rutas por tramo: horas | viaje % | caminata recta h | real h | +h")
    for b in range(6):
        print(f"{BANDAS[b]} | {tot[(b, 't')] / n / 3600:.1f} | {100 * tot[(b, 'via')] / tot[(b, 't')]:.0f} % | {tot[(b, 'c2')] / n / 3600:.1f} | "
              f"{tot[(b, 'c3')] / n / 3600:.1f} | +{(tot[(b, 'c3')] - tot[(b, 'c2')]) / n / 3600:.2f}")


def pueblos_de(acc):
    """Agrupa los lugares de las acciones en pueblos (PUEBLO_YD): -> índice de pueblo por acción."""
    centros = []
    idx = []
    for a in acc:
        p = a.get("pos")
        if not p:
            idx.append(None)
            continue
        h = None
        for k, c in enumerate(centros):
            if c[0] == p[0] and math.hypot(c[1] - p[1], c[2] - p[2]) <= PUEBLO_YD:
                h = k
                break
        if h is None:
            centros.append(p)
            h = len(centros) - 1
        idx.append(h)
    return idx, centros


def vueltas(imprimir=True):
    """Cada llegada a un pueblo ya dejado (en el mismo tramo, habiendo estado a más de LEJOS_YD):
    por qué vuelve y cuánto viaje cuesta esa vuelta."""
    res = {}
    for clave in sorted(R):
        r = R[clave]
        acc = r["acciones"]
        idx, centros = pueblos_de(acc)
        # el viaje que llega a cada acción
        llega = {}
        for v in r["viajes"]:
            llega.setdefault(v["i_acc"], []).append(v)
        visto = {}       # pueblo -> tramo en que se dejó
        actual, lejos = None, False
        por = defaultdict(lambda: Counter())
        seg = defaultdict(lambda: Counter())
        n_llegadas = Counter()
        seg_llegadas = Counter()
        pendiente = 0.0
        for i, a in enumerate(acc):
            pendiente += sum(v["dt"] for v in llega.get(i, ()))
            h = idx[i]
            if h is None or a["tipo"] not in ("A", "E", "H", "S"):
                continue
            dt, pendiente = pendiente, 0.0
            if h != actual:
                b = tramo(a["nivel"])
                n_llegadas[b] += 1
                seg_llegadas[b] += dt
                if actual is not None:
                    visto[actual] = b
                if h in visto and visto[h] == b and lejos:
                    # ¿por qué vuelve? lo primero que hace en el pueblo
                    por[b][a["tipo"]] += 1
                    seg[b][a["tipo"]] += dt
                actual = h
                lejos = False
            p = a["pos"]
            c = centros[h]
            if p[0] != c[0] or math.hypot(p[1] - c[1], p[2] - c[2]) > LEJOS_YD:
                lejos = True
            for v in llega.get(i, ()):
                if v["de"][0] != c[0] or math.hypot(v["de"][1] - c[1], v["de"][2] - c[2]) > LEJOS_YD:
                    lejos = True
        res[clave] = (por, seg, n_llegadas, seg_llegadas)
        if imprimir:
            tot_v = sum(sum(seg[b].values()) for b in range(6))
            tot_l = sum(seg_llegadas.values())
            print(f"\n### {clave}: vueltas a un pueblo ya dejado (mismo tramo): {sum(sum(por[b].values()) for b in range(6))} de "
                  f"{sum(n_llegadas.values())} llegadas; su viaje {tot_v / 3600:.1f} h de {tot_l / 3600:.1f} h de viaje a pueblos")
            for b in range(6):
                print(f"  {BANDAS[b]}: {sum(por[b].values())} de {n_llegadas[b]} llegadas ({dict(por[b])}); "
                      f"viaje {sum(seg[b].values()) / 3600:.1f} h de {seg_llegadas[b] / 3600:.1f} h ({ {k: round(v / 3600, 1) for k, v in seg[b].items()} })")
    return res


def peores(n=25):
    """Las caminatas que más tiempo pierden contra la recta (Senderos)."""
    l = []
    for clave in sorted(R):
        for p in R[clave]["piernas"]:
            d = recta(p["a"], p["b"])
            if d is None or d < 60:
                continue
            rr = real(p)
            if rr is None:
                continue
            l.append(((rr - d) / p["v"], rr / d, d, rr, clave, p))
    l.sort(key=lambda x: -x[0])
    vistos = set()
    k = 0
    for extra, f, d, rr, clave, p in l:
        llave = (tuple(p["a"]), tuple(p["b"]))
        if llave in vistos:
            continue
        vistos.add(llave)
        print(f"+{extra / 60:.1f} min  {f:.2f}x  recta {d:.0f} yd, camino {rr:.0f} yd  {clave} nivel {p['L']} {p['que']}: {p['a']} -> {p['b']}")
        k += 1
        if k >= n:
            break
    # reparto: cuánto del exceso viene de caminatas con factor alto
    todo = [(x[0], x[1]) for x in l]
    tot = sum(e for e, _ in todo)
    for lim in (1.1, 1.3, 1.5, 2.0, 3.0):
        s = sum(e for e, f in todo if f >= lim)
        print(f"caminatas con camino >= {lim}x la recta: {sum(1 for _, f in todo if f >= lim)} de {len(todo)}; {100 * s / tot:.0f} % del tiempo de más")
    fs = sorted(f for _, f in todo)
    print(f"camino/recta: mediana {fs[len(fs) // 2]:.2f}, p75 {fs[int(len(fs) * .75)]:.2f}, p90 {fs[int(len(fs) * .9)]:.2f}, p99 {fs[int(len(fs) * .99)]:.2f}")


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "tabla"
    {"tabla": tabla, "vueltas": vueltas, "peores": peores}[modo]()
