"""Compara variantes de experimento157.py (exp_<variante>.json), todas contadas con el camino de verdad.
Uso: python -I comparar.py recta real+tr+L340 real+tr ...
Por variante (media de las 8 rutas): horas, viaje, caza (h y % de la experiencia, el máximo), km a pie,
caminatas con rodeo grande (camino >= 2 veces la recta y 3+ min de más), viajes largos (>= 2000 yd de
camino o grifo/barco/piedra) para 2 cosas o menos, vueltas a un pueblo ya dejado (y su viaje), cruces.
"""
import json
import math
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
from oraculo import Oraculo  # noqa: E402
import idas  # noqa: E402

RAIZ = AQUI.parent.parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402


def _extra(lado):
    out = []
    for i, c in G.leer_lua_viajes("Transportes.lua"):
        if len(c) >= 13 and str(c[12]).strip():
            continue
        if len(c) < 5 or int(c[0]) not in (1, 2, 3) or int(c[2]) not in (3, lado):
            continue
        a = [float(x) for x in c[3].split(",")]
        b = [float(x) for x in c[4].split(",")]
        if int(a[0]) == int(b[0]) and int(a[0]) in (0, 1):
            out.append((int(a[0]), (a[1], a[2]), (b[1], b[2]), (120 if int(c[0]) == 3 else 240) * G.A_PIE))
    return out


OS = {"A": Oraculo(extra=_extra(1)), "H": Oraculo(extra=_extra(2))}


def metricas(k, r):
    O = OS[k[0]]
    rodeos = 0
    rodeo_s = 0.0
    km = 0.0
    for p in r["_piernas"]:
        a, b = p["a"], p["b"]
        if a[0] != b[0]:
            continue
        d = math.hypot(a[1] - b[1], a[2] - b[2])
        y = O.yardas(tuple(a), tuple(b)) or d
        km += y * 0.9144 / 1000
        if d >= 60 and y >= 2 * d and (y - d) / p["v"] >= 180:
            rodeos += 1
            rodeo_s += (y - d) / p["v"]
    acc = r["_acciones"]
    # viajes largos para casi nada (jornadas: los largos seguidos, sin nada entre ellos, cuentan uno)
    viajes = r["_viajes"]
    marcas = []
    for v in viajes:
        largo = v["tipo"] != "pie" or (v["de"][0] == v["a"][0] and (O.yardas(tuple(v["de"]), tuple(v["a"])) or 0) >= 2000)
        if largo:
            marcas.append(v["i_acc"])
    largos = pocos = 0
    k0 = 0
    while k0 < len(marcas):
        ini = marcas[k0]
        k1 = k0 + 1
        # (los largos que siguen sin cosas entre ellos son la misma jornada)
        while k1 < len(marcas) and not any(a["tipo"] in ("A", "E", "H") and not a["opcional"] for a in acc[marcas[k1 - 1]:marcas[k1]]):
            k1 += 1
        fin = marcas[k1] if k1 < len(marcas) else len(acc)
        cosas = sum(1 for a in acc[ini:fin] if a["tipo"] in ("A", "E", "H") and not a["opcional"])
        largos += 1
        if cosas <= 2:
            pocos += 1
        k0 = k1
    # vueltas
    idas.R = {k: {"acciones": acc, "viajes": viajes}}
    por, seg, nl, sl = idas.vueltas(imprimir=False)[k]
    vueltas = sum(sum(por[b].values()) for b in range(6))
    vueltas_s = sum(sum(seg[b].values()) for b in range(6))
    return dict(km=km, rodeos=rodeos, rodeo_h=rodeo_s / 3600, largos=largos, pocos=pocos, vueltas=vueltas, vueltas_h=vueltas_s / 3600)


if __name__ == "__main__":
    print("variante | horas | viaje h | caza h | caza % (máx) | km a pie | rodeos grandes (n, h) | viajes largos / para <= 2 | vueltas (n, h) | cruces | misiones")
    for v in sys.argv[1:]:
        D = json.loads((AQUI / f"exp_{v}.json").read_text(encoding="utf-8"))
        n = len(D)
        m = {k: metricas(k, r) for k, r in D.items()}
        med = lambda f: sum(f(k) for k in D) / n  # noqa: E731
        print(f"{v} | {med(lambda k: D[k]['horas']):.1f} | {med(lambda k: D[k]['viaje']):.1f} | {med(lambda k: D[k]['caza']):.1f} | "
              f"{med(lambda k: D[k]['caza_pct']):.1f} ({max(D[k]['caza_pct'] for k in D):.1f}) | {med(lambda k: m[k]['km']):.0f} | "
              f"{med(lambda k: m[k]['rodeos']):.0f}, {med(lambda k: m[k]['rodeo_h']):.1f} | {med(lambda k: m[k]['largos']):.0f} / {med(lambda k: m[k]['pocos']):.0f} | "
              f"{med(lambda k: m[k]['vueltas']):.0f}, {med(lambda k: m[k]['vueltas_h']):.1f} | {med(lambda k: D[k]['cruces']):.1f} | {med(lambda k: D[k]['misiones']):.0f}")
