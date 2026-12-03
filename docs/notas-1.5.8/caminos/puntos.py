"""Los lugares reales a donde la flecha manda (datos propios de Alfa): maestros de vuelo, muelles, posadas,
entradas de mazmorra, instructores, comerciantes, posaderos, banqueros y los puntos de paso de las guías
(tools/guias_caminos.json: quién da y recibe cada misión, sus objetivos y los lugares de caza)."""
import json
import os
import re

from arnes import RAIZ

MARCOS = json.load(open(os.path.join(RAIZ, "tools", "mapas.json"), encoding="utf-8"))["marcos"]


def bloque(ruta, nombre):
    t = open(os.path.join(RAIZ, ruta), encoding="utf-8").read()
    m = re.search(r'Agregar\("%s", \[\[\n(.*?)\]\]\)' % nombre, t, re.S)
    return m.group(1).splitlines() if m else []


def zona(c, x, y):
    """La zona (uiMap de tipo 3) más chica cuyo marco tiene el punto | None"""
    mejor, area = None, 1e18
    for ui, m in MARCOS.items():
        if m["c"] != c or m.get("tipo") != 3:
            continue
        if m["bottom"] <= x <= m["top"] and m["right"] <= y <= m["left"]:
            a = (m["top"] - m["bottom"]) * (m["left"] - m["right"])
            if a < area:
                mejor, area = int(ui), a
    return mejor


def puntos():
    out = []  # (tipo, id, c, x, y, z|None)
    for l in bloque("src/Alfa_Viajes/Nodos.lua", "nodos"):
        i, r = l.split("\t")
        f = r.split(";")
        out.append(("vuelo", int(i), int(f[0]), float(f[1]), float(f[2]), None))
    for l in bloque("src/Alfa_Viajes/Transportes.lua", "transportes"):
        i, r = l.split("\t")
        f = r.split(";")
        for k in (3, 4):
            c, x, y = f[k].split(",")[:3]
            out.append(("muelle", int(i), int(c), float(x), float(y), None))
    for l in bloque("src/Alfa_Viajes/Posadas.lua", "posadas"):
        i, r = l.split("\t")
        c, x, y = r.split(",")[:3]
        out.append(("posada", int(i), int(c), float(x), float(y), None))
    for l in bloque("src/Alfa_Datos/Mazmorras.lua", "mazmorras"):
        i, r = l.split("\t")
        f = r.split(";")
        if len(f) > 4 and f[4]:
            e = f[4].split(",")
            if len(e) >= 3:
                z = float(e[3]) if len(e) > 3 and e[3] else None
                out.append(("mazmorra", int(i), int(e[0]), float(e[1]), float(e[2]), z))
    banderas = {}
    for l in bloque("src/Alfa_Datos/Pnj.lua", "pnj_info"):
        i, r = l.split("\t")
        f = r.split(";")
        try:
            banderas[int(i)] = int(f[3]) if len(f) > 3 and f[3] else 0
        except ValueError:
            pass
    for l in bloque("src/Alfa_Datos/Pnj.lua", "pnj"):
        i, r = l.split("\t")
        i = int(i)
        fl = banderas.get(i, 0)
        tipo = ("instructor" if fl & 16 else "comerciante" if fl & 4 else "posadero" if fl & 128 else
                "banquero" if fl & 256 else None)
        if not tipo:
            continue
        lugares = r.split("|")
        if len(lugares) > 3:
            continue
        f = lugares[0].split(",")
        try:
            c, x, y = int(f[0]), float(f[1]), float(f[2])
        except (ValueError, IndexError):
            continue
        if c in (0, 1):
            out.append((tipo, i, c, x, y, None))
    gc = json.load(open(os.path.join(RAIZ, "tools", "guias_caminos.json"), encoding="utf-8"))
    for c, l in gc["hubs"].items():
        for k, (x, y) in enumerate(l):
            out.append(("guia", k, int(c), x, y, None))
    return [p for p in out if p[2] in (0, 1)]
