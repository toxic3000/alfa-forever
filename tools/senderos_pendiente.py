"""La pendiente sostenida de cada nodo del mapa a pie (1.5.8), para que la flecha no mande por laderas que no se suben.

Alfa 1.5.8 (navegación de raíz). toxic3000 / La Jauría. GPL-3.0.

El mapa a pie deja pisar todo triángulo del terreno de hasta 50° (tools/senderos_suelo.py, PEND_MAX). Una ladera
entera de 45-49° queda «caminable» en los datos, pero en el juego (y para los bots de CMaNGOS, que caminan el mundo de
verdad) no se sube: la flecha mandaba del Marjal Revolcafango a Tanaris por la cresta de la sierra.

Por nodo: el plano que mejor pasa por su altura y la de sus vecinos unidos (hasta 8: unas 25 yd alrededor) da la
pendiente sostenida (no la de un triángulo suelto). Solo cuenta en el terreno: los pisos de edificios u objetos
(rampas, escaleras), el agua y las celdas de camino pintado del juego no se tocan. Cerca de por donde caminan los bots
de CMaNGOS (Alfa_Viajes/Caminos.lua) tampoco: ahí se sabe que se pasa.

Clases (el multiplicador del costo va en AlfaSenderos.PENDIENTE, lo escribe senderos.py empacar):
    0 normal · 1 empinada · 2 muy empinada · 3 casi cerrada (solo si no hay otra)
"""
import math
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = 64
CEL = 1600.0 / 3.0 / 64.0

# Los cortes (grados de la pendiente sostenida) y lo que cuesta cada clase. Decisión 1.5.8: ver
# docs/notas-1.5.8/senderos.md, «Pendiente: la decisión». Para cambiarla tras probar en el juego: estos números y
# `python -I tools/senderos.py empacar`.
# Medido (docs/notas-1.5.8/senderos.md): en Kalimdor el 99 % del terreno queda bajo 39° sostenidos; las celdas por donde
# caminan los bots, 99 % bajo 37° y 99,9 % bajo 42°.
CORTES = (35.0, 40.0, 44.0)               # desde estos grados: clase 1 (suave), 2 (empinada), 3 (muy empinada)
MULT = {0: 1.0, 1: 1.3, 2: 2.5, 3: 10.0}  # multiplicador del costo del nodo por clase
CERCA_BOTS = 3                            # celdas (25 yd) alrededor de los caminos de los bots: sin castigo


def gradientes(nodos, lados):
    """La pendiente sostenida (tangente) de cada nodo: plano por mínimos cuadrados con sus vecinos unidos.
    nodos: [(A, B, r, c, z, ...)]; lados: [(i, j)]. -> lista de tangentes (None sin vecinos)."""
    n = len(nodos)
    sxx = [0.0] * n
    syy = [0.0] * n
    sxy = [0.0] * n
    sxz = [0.0] * n
    syz = [0.0] * n
    cuenta = [0] * n
    RC = [(nd[1] * M + nd[2], nd[0] * M + nd[3]) for nd in nodos]
    for i, j in lados:
        Ri, Ci = RC[i]
        Rj, Cj = RC[j]
        dr, dc = Rj - Ri, Cj - Ci
        if max(abs(dr), abs(dc)) != 1:
            continue  # (un elevador o algo raro: no es terreno seguido)
        dz = nodos[j][4] - nodos[i][4]
        x, y = dr * CEL, dc * CEL
        for k, sx, sy, sz in ((i, x, y, dz), (j, -x, -y, -dz)):
            sxx[k] += sx * sx
            syy[k] += sy * sy
            sxy[k] += sx * sy
            sxz[k] += sx * sz
            syz[k] += sy * sz
            cuenta[k] += 1
    out = [None] * n
    for k in range(n):
        if cuenta[k] < 2:
            continue
        det = sxx[k] * syy[k] - sxy[k] * sxy[k]
        if det < 1e-6:
            # vecinos en una sola línea: la pendiente a lo largo de ella
            l2 = sxx[k] + syy[k]
            if l2 <= 0:
                continue
            out[k] = abs(sxz[k] + syz[k]) / l2 if (sxx[k] and syy[k]) else (abs(sxz[k]) / sxx[k] if sxx[k] else abs(syz[k]) / syy[k])
            continue
        a = (sxz[k] * syy[k] - syz[k] * sxy[k]) / det
        b = (syz[k] * sxx[k] - sxz[k] * sxy[k]) / det
        out[k] = math.sqrt(a * a + b * b)
    return out


def sostenida(tg, lados, nodos):
    """La pendiente sostenida: el promedio de la del nodo y la de sus vecinos unidos de al lado (unas 25 yd). Un
    borde de risco junto a un camino (una celda empinada entre planas) baja; una ladera entera se queda."""
    n = len(tg)
    suma = [t if t is not None else 0.0 for t in tg]
    cuenta = [1 if t is not None else 0 for t in tg]
    for i, j in lados:
        ni, nj = nodos[i], nodos[j]
        if max(abs(ni[1] * M + ni[2] - nj[1] * M - nj[2]), abs(ni[0] * M + ni[3] - nj[0] * M - nj[3])) != 1:
            continue
        if tg[j] is not None and tg[i] is not None:
            suma[i] += tg[j]
            cuenta[i] += 1
            suma[j] += tg[i]
            cuenta[j] += 1
    return [suma[k] / cuenta[k] if cuenta[k] and tg[k] is not None else None for k in range(n)]


def caminos_bots(mapa):
    """Las líneas de los caminos de los bots de CMaNGOS en un mapa: [[(x, y), ...], ...] (Alfa_Viajes/Caminos.lua)."""
    ruta = os.path.join(RAIZ, "src", "Alfa_Viajes", "Caminos.lua")
    if not os.path.exists(ruta):
        return []
    with open(ruta, encoding="utf-8") as f:
        t = f.read()
    bloques = dict(re.findall(r'V\.Agregar\("(\w+)", \[\[\n(.*?)\]\]\)', t, re.S))
    pts = {}
    for l in bloques.get("puntos", "").splitlines():
        i, r = l.split("\t")
        c, x, y = r.split(",")
        pts[int(i)] = (int(c), float(x), float(y))
    vueltas = {}
    for l in bloques.get("vueltas", "").splitlines():
        ab, r = l.split("\t")
        a, b = map(int, ab.split(">"))
        v = list(map(float, re.findall(r"-?\d+(?:\.\d+)?", r)))
        vueltas[(a, b)] = [(v[k], v[k + 1]) for k in range(0, len(v) - 1, 2)]
    out = []
    vistos = set()
    for l in bloques.get("lados", "").splitlines():
        i, r = l.split("\t")
        f = r.split(",")
        for k in range(0, len(f), 2):
            a, b = int(i), int(f[k])
            if (min(a, b), max(a, b)) in vistos or a not in pts or b not in pts or pts[a][0] != mapa:
                continue
            vistos.add((min(a, b), max(a, b)))
            medio = vueltas.get((a, b))
            if medio is None and (b, a) in vueltas:
                medio = list(reversed(vueltas[(b, a)]))
            out.append([pts[a][1:]] + (medio or []) + [pts[b][1:]])
    return out


def celdas_bots(mapa, radio=CERCA_BOTS):
    """Las celdas globales (R, C) a `radio` celdas o menos de un camino de los bots."""
    base = set()
    for linea in caminos_bots(mapa):
        for (x1, y1), (x2, y2) in zip(linea, linea[1:]):
            l = math.hypot(x2 - x1, y2 - y1)
            n = max(1, int(l / 3.0))
            for t in range(n + 1):
                x, y = x1 + (x2 - x1) * t / n, y1 + (y2 - y1) * t / n
                base.add((int(math.floor(2048 - x / CEL)), int(math.floor(2048 - y / CEL))))
    out = set()
    for R, C in base:
        for dr in range(-radio, radio + 1):
            for dc in range(-radio, radio + 1):
                out.add((R + dr, C + dc))
    return out


def clase_de(grados):
    k = 0
    for corte in CORTES:
        if grados >= corte:
            k += 1
    return k


def clases(red, caminos=None, mapa=None, camino_min=100):
    """La clase de pendiente de cada nodo de la red (lista). caminos: {(A, B): bytes} de lo pintado (senderos_caminos)."""
    nodos = red["nodos"]
    tg = sostenida(gradientes(nodos, red["lados"]), red["lados"], nodos)
    cerca = celdas_bots(red["mapa"] if mapa is None else mapa)
    caminos = caminos or {}
    out = [0] * len(nodos)
    for k, nd in enumerate(nodos):
        t = tg[k]
        if t is None:
            continue
        A, B, r, c, z, nado, baja, abierta, nf, objeto = nd[:10]
        if nado or objeto:
            continue
        g = math.degrees(math.atan(t))
        cl = clase_de(g)
        if not cl:
            continue
        R, C = B * M + r, A * M + c
        if (R, C) in cerca:
            continue
        fr = caminos.get((A, B))
        if fr is not None and fr[r * M + c] >= camino_min:
            continue
        out[k] = cl
    return out, tg
