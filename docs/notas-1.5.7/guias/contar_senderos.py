"""Recuenta las horas de cada variante con Senderos (no con el oráculo): cada caminata vale lo que mide
Senderos (caminos_pie.json) o, si con un barco/zepelín/tranvía del mismo continente sale menos (la flecha
del juego los usa), eso. Así la ganancia no sale de un error del oráculo que el planificador aprovechó.
Uso: python -I contar_senderos.py recta real+tr+L340 real+tr
"""
import json
import math
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
from oraculo import Oraculo  # noqa: E402
import comparar as C  # noqa: E402  (OS: los oráculos con transportes, por facción)

CM = json.loads((AQUI / "caminos_pie.json").read_text(encoding="utf-8"))
SIN = Oraculo()


def clave(a, b):
    return ",".join(str(x) for x in (a[0], round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))


print("variante | horas (oráculo) | horas (Senderos) | caminata Senderos h | sin medir")
for v in sys.argv[1:]:
    D = json.loads((AQUI / f"exp_{v}.json").read_text(encoding="utf-8"))
    tot_o = tot_s = cam = 0.0
    sin_medir = 0
    filas = []
    for k, r in D.items():
        Otr = C.OS[k[0]]
        Ov = Otr if "tr" in v.split("+") else SIN
        horas = r["horas"] * 3600
        delta = 0.0
        c = 0.0
        for p in r["_piernas"]:
            a, b = p["a"], p["b"]
            if a[0] != b[0]:
                continue
            d = math.hypot(a[1] - b[1], a[2] - b[2])
            contado = Ov.yardas(tuple(a), tuple(b)) or d
            if d < 60:
                ev = contado
            else:
                s = CM.get(clave(a, b))
                y_tr = Otr.yardas(tuple(a), tuple(b)) or d
                if s is None:
                    sin_medir += 1
                    ev = contado
                elif s[0] is None:
                    ev = y_tr  # (sin camino a pie: con el transporte o lo que diga el oráculo)
                else:
                    ev = min(max(d, s[0]), y_tr if y_tr < 0.8 * s[0] else 1e18)
            delta += (ev - contado) / p["v"]
            c += ev / p["v"]
        filas.append((k, r["horas"], (horas + delta) / 3600))
        tot_o += horas
        tot_s += horas + delta
        cam += c
    n = len(D)
    print(f"{v} | {tot_o / n / 3600:.1f} | {tot_s / n / 3600:.1f} | {cam / n / 3600:.1f} | {sin_medir}")
    print("    " + ", ".join(f"{k} {o:.1f}->{s:.1f}" for k, o, s in filas))
