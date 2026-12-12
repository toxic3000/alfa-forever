"""¿A dónde manda Alfa de verdad? Los destinos de todo el mundo, uno por uno (1.5.10).

Alfa 1.5.10 (solo navegación). toxic3000 / La Jauría. GPL-3.0.

Toxic, en el Puente Thandol: la carta de Sully Balloo está en el agua, bajo el puente, y la flecha daba una vuelta de
734 yd. Aquí se busca esa misma clase de falla en todo el mundo: cada lugar de cada PNJ y objeto que Alfa usa como
destino (misiones, servicios), con su altura de verdad (VMaNGOS y CMaNGOS: solo coordenadas):

  1. PISO: ¿el nodo al que llega el buscador del juego (Senderos.lua, tal cual, en lupa) está a la altura del destino?
     Un destino en el agua llega a la superficie: eso está bien.
  2. RODEO: desde los puntos que se pisan a 40-160 yd alrededor (todos los pisos), ¿cuánto se camina? Un rodeo es más
     de 3 veces la recta y más de 150 yd de más.

    .venv/Scripts/python -I tools/senderos_medir.py llegadas [0|1]     -> fuentes/senderos/<mapa>/llegadas.json
         (1.7.2: --sin-tabla, sin motor/Alfa/Viaje/LlegadasPie.lua: lo que pide tools/senderos_pisos.py)
    python -I tools/senderos_medir.py pisos [0|1]                      (1.7.2: cuántos llegan al piso equivocado, y por qué)
    python -I tools/senderos_medir.py rodeos [0|1] [--sin-saltos]      -> fuentes/senderos/<mapa>/rodeos.json
"""
import json
import math
import os
import pickle
import re
import sqlite3
import sys
from collections import Counter

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)

import senderos as SD  # noqa: E402

PISO = 8.0       # yd: más lejos que esto en altura, es otro piso
AGUA = 60.0      # yd: algo en el fondo del agua: se llega nadando por arriba
RADIOS = (40, 80, 160)
VECES, DE_MAS = 3.0, 150.0


def refs_de_interes(con, vm):
    """Los PNJ (> 0) y objetos (< 0) que dan, reciben o piden las misiones, y los de servicio."""
    out = {}
    for t, s, k in (("creature_questrelation", 1, "da"), ("creature_involvedrelation", 1, "recibe"),
                    ("gameobject_questrelation", -1, "da"), ("gameobject_involvedrelation", -1, "recibe")):
        for (i,) in con.execute("select distinct id from %s" % t):
            out.setdefault(s * i, k)
    for n in range(1, 5):
        for (i,) in con.execute("select distinct ReqCreatureOrGOId%d from quest_template" % n):
            if i:
                out.setdefault(i, "pide")
    for (i,) in con.execute("select entry from gameobject_template where type in (3, 10)"):
        out.setdefault(-i, "objeto")
    col, cid = ("npc_flags", "entry") if vm else ("NpcFlags", "Entry")
    for (i,) in con.execute("select %s from creature_template where (%s & %d) != 0" % (cid, col, 0xFFFF & ~3)):
        out.setdefault(i, "servicio")
    return out


def apariciones(mapa, refs):
    out = {}
    for b in ("vmangos", "cmangos"):
        ruta = os.path.join(RAIZ, "fuentes", b, "mundo.sqlite")
        if not os.path.exists(ruta):
            continue
        con = sqlite3.connect(ruta)
        for t, s in (("creature", 1), ("gameobject", -1)):
            for i, x, y, z in con.execute("select id, position_x, position_y, position_z from %s where map = ?" % t, (mapa,)):
                if s * i in refs:
                    out.setdefault(s * i, []).append((x, y, z))
        con.close()
    return out


def lugares_alfa(mapa, refs):
    """Los lugares tal como los trae Alfa: [(ref, x, y, radio, altura | None)]."""
    out = []
    for archivo, s in (("Pnj.lua", 1), ("ObjetosMundo.lua", -1)):
        with open(os.path.join(RAIZ, "src", "Alfa_Datos", archivo), encoding="utf-8") as f:
            for l in f:
                m = re.match(r"^(\d+)\t(\d+,-?\d+.*)$", l.rstrip("\n"))
                if not m or s * int(m.group(1)) not in refs:
                    continue
                for g in m.group(2).split("|"):
                    p = g.split(",")
                    if len(p) >= 4 and p[0] == str(mapa):
                        out.append((s * int(m.group(1)), float(p[1]), float(p[2]), float(p[3] or 0),
                                    float(p[4]) if len(p) > 4 and p[4] else None))
    return out


def llegadas(mapa, con_tabla=True):
    con = sqlite3.connect(os.path.join(RAIZ, "fuentes", "vmangos", "mundo.sqlite"))
    refs = refs_de_interes(con, True)
    ap = apariciones(mapa, refs)
    L = SD.Lua((mapa,))
    cerc = L.lua.eval("""function(m, x, y, z)
        local Se = AlfaViaje._p.Senderos
        local t = {}
        local fin, clase
        if Se.Llegada then fin, clase = Se.Llegada(m, x, y, z) else fin = Se.Cercanos(m, x, y, 6, z) end
        for _, n in ipairs(fin) do
            t[#t + 1] = n[1] .. "," .. n[2] .. "," .. n[3] .. "," .. (Se.ZonaDe(m, n[1], n[2], n[3]) or 0)
        end
        return table.concat(t, ";"), clase
    end""")
    if not con_tabla:
        L.lua.execute("AlfaSenderos.LLEGADAS = nil")
    out = []
    for ref, x, y, r, alt in lugares_alfa(mapa, refs):
        # (la altura de verdad: la de su aparición más cercana a ese lugar)
        mejor = min(ap.get(ref, ()), key=lambda p: (p[0] - x) ** 2 + (p[1] - y) ** 2, default=None)
        if not mejor or math.hypot(mejor[0] - x, mejor[1] - y) > r + 4 or r > 15:
            continue
        texto, clase = cerc(mapa, x, y, alt)
        nodos = [tuple(map(int, t.split(","))) for t in texto.split(";") if t]
        out.append({"ref": ref, "que": refs[ref], "x": x, "y": y, "z": round(mejor[2], 1), "alt": alt, "nodos": nodos})
        if clase:
            out[-1]["tabla"] = clase
    with open(os.path.join(SD.SALIDA, str(mapa), "llegadas.json"), "w", encoding="utf-8") as f:
        json.dump(out, f)
    print("mapa %d: %d destinos" % (mapa, len(out)))


def paquete(mapa):
    """La red tal como se empaca: (red, capa {i: capa}, por_celda {(R, C): [i...]})."""
    import senderos_empacar as E
    import senderos_escondidas as ES
    with open(os.path.join(SD.SALIDA, str(mapa), "red.pkl"), "rb") as f:
        red = pickle.load(f)
    fz, _ = ES.zonas_escondidas(red, ES.anclas(mapa))
    fuera = {i for i, r in enumerate(red["comp"]) if r in fz} | SD.cierres(mapa, red)
    quedan = getattr(E, "islas_que_van", None)
    capa, por_celda = E.capas_de(red, fuera=fuera, **({"islas": quedan(red)} if quedan else {}))
    return red, capa, por_celda


def clase(mp, d):
    """1.7.2: ¿a dónde llega este destino? (mp: senderos_pisos.Mapa) -> (clase, yardas de altura de más):
    bien (su piso) · agua (la superficie justo encima: te zambulles, a lo hondo que esté) · tabla (la orilla o el portal de
    LlegadasPie.lua) · mal (hay piso a su altura a 2 celdas y llega a otro) · sin suelo (nada a su altura a 1 celda) ·
    suelto (su piso es una isla) · sin nodo."""
    n, comp = mp.n, mp.comp
    mios = [mp.empacados[(R, C)][k] for (R, C, k, _z) in d["nodos"] if k < len(mp.empacados.get((R, C), ()))]
    if not mios:
        return "sin nodo", 0
    cerca = [i for i in mios if comp[i] == mp.grande] or mios
    dz = min(abs(n[i][4] - d["z"]) for i in cerca)
    if dz <= PISO:
        return "bien", dz
    if d.get("tabla") in ("c", "t"):
        return "tabla", dz
    if any(n[i][5] and -2 <= n[i][4] - d["z"] for i in cerca):
        return "agua", dz
    if mp.de_la_grande(mp.a_su_altura(d["x"], d["y"], d["z"], 2)):
        return "mal", dz
    return ("suelto" if mp.a_su_altura(d["x"], d["y"], d["z"], 1, tabla=mp.todos) else "sin suelo"), dz


def pisos(mapa):
    import senderos_pisos as SP
    mp = SP.Mapa(mapa)
    with open(os.path.join(SD.SALIDA, str(mapa), "llegadas.json"), encoding="utf-8") as f:
        dest = json.load(f)
    cuenta, hondo, quedan = Counter(), 0, []
    for d in dest:
        c, dz = clase(mp, d)
        cuenta[c] += 1
        if c == "agua" and dz > AGUA:
            hondo += 1
        elif c in ("mal", "sin suelo", "suelto", "sin nodo"):
            quedan.append((c, d["ref"], round(d["x"]), round(d["y"]), d["z"], d["alt"], round(dz, 1)))
        if c != "sin nodo" and not any(z == 1 for *_n, z in d["nodos"]):
            cuenta["(de esos, en otra zona: sin camino a pie)"] += 1
    print("mapa %d: %d destinos | %s | agua a más de %d yd: %d" % (
        mapa, len(dest), ", ".join("%s %d" % t for t in sorted(cuenta.items())), AGUA, hondo), flush=True)
    if "--lista" in sys.argv:
        for q in sorted(quedan):
            print("   ", *q)
    return cuenta


def grafo(red, capa, saltos=None):
    import numpy as np
    from scipy.sparse import csr_matrix
    nodos = red["nodos"]
    n = len(nodos)
    A = np.array([(nd[0] * 64 + nd[3], nd[1] * 64 + nd[2]) for nd in nodos], dtype=np.int32)
    cos = np.array([3.0 if nd[5] else 1.0 for nd in nodos], dtype=np.float32)
    va = np.zeros(n, dtype=bool)
    va[list(capa)] = True
    l = np.array(red["lados"], dtype=np.int64)
    l = l[va[l[:, 0]] & va[l[:, 1]]]
    d = np.hypot(*(A[l[:, 0]] - A[l[:, 1]]).T) * SD.CEL
    # (yardas, con el nado un poco más caro: se nada a 2/3)
    w = d * (1 + 0.25 * (cos[l[:, 0]] + cos[l[:, 1]] - 2))
    i, j = np.concatenate([l[:, 0], l[:, 1]]), np.concatenate([l[:, 1], l[:, 0]])
    w = np.concatenate([w, w])
    if saltos:
        s = np.array([(a, b) for _, _, _, a, b, _ in saltos], dtype=np.int64)
        i, j = np.concatenate([i, s[:, 0]]), np.concatenate([j, s[:, 1]])
        w = np.concatenate([w, np.maximum(np.hypot(*(A[s[:, 0]] - A[s[:, 1]]).T) * SD.CEL, SD.CEL) + 10])
    # (al revés: de la llegada hacia atrás)
    return csr_matrix((w, (j, i)), shape=(n, n))




def rodeos(mapa, saltos=True):
    import numpy as np
    from scipy.sparse.csgraph import dijkstra
    with open(os.path.join(SD.SALIDA, str(mapa), "llegadas.json"), encoding="utf-8") as f:
        dest = json.load(f)
    red, capa, por_celda = paquete(mapa)
    nodos, comp, tam = red["nodos"], red["comp"], red["tam"]
    principal = max(tam, key=lambda k: tam[k])
    lista, ruta_s = None, os.path.join(SD.SALIDA, str(mapa), "saltos.pkl")
    if saltos and os.path.exists(ruta_s):
        with open(ruta_s, "rb") as f:
            lista = pickle.load(f)
    g = grafo(red, capa, lista)
    n = len(nodos)
    R = np.array([nd[1] * 64 + nd[2] for nd in nodos], dtype=np.int32)
    C = np.array([nd[0] * 64 + nd[3] for nd in nodos], dtype=np.int32)
    va = np.zeros(n, dtype=bool)
    va[list(capa)] = True
    # nodos por bloques de 16 celdas, para sacar el subgrafo de alrededor
    bloque = {}
    for i in np.nonzero(va)[0]:
        bloque.setdefault((R[i] >> 4, C[i] >> 4), []).append(int(i))
    ALC = 64  # celdas: 533 yd alrededor
    fallas, total, vistas = [], 0, Counter()
    hechos = {}
    for d in dest:
        total += 1
        mios = []
        for (Rn, Cn, k, zona) in d["nodos"]:
            lst = por_celda.get((Rn, Cn), ())
            if k < len(lst):
                mios.append(lst[k])
        d["n"] = mios
        if not mios:
            vistas["sin nodo"] += 1
            fallas.append(dict(d, falla="sinNodo"))
            continue
        # 1. el piso
        cerca = [i for i in mios if comp[i] == principal] or mios
        dz = min(abs(nodos[i][4] - d["z"]) for i in cerca)
        agua = any(nodos[i][5] and -2 <= nodos[i][4] - d["z"] <= AGUA for i in cerca)
        mal = max(abs(nodos[i][4] - d["z"]) for i in cerca) if not agua else 0
        if dz > PISO and not agua:
            vistas["piso"] += 1
            fallas.append(dict(d, falla="piso", dz=round(dz, 1)))
        elif len(cerca) > 1 and any(abs(nodos[i][4] - d["z"]) > PISO and not (nodos[i][5] and nodos[i][4] > d["z"]) for i in cerca):
            vistas["piso dudoso"] += 1
            fallas.append(dict(d, falla="pisoDudoso"))
        if not any(comp[i] == principal for i in mios):
            vistas["otra zona"] += 1
        # 2. el rodeo
        bueno = min(cerca, key=lambda i: abs(nodos[i][4] - d["z"]))
        if bueno in hechos:
            if hechos[bueno]:
                fallas.append(dict(d, **hechos[bueno]))
                vistas["rodeo"] += 1
            continue
        r0, c0 = int(R[bueno]), int(C[bueno])
        sub = []
        for br in range((r0 - ALC) >> 4, ((r0 + ALC) >> 4) + 1):
            for bc in range((c0 - ALC) >> 4, ((c0 + ALC) >> 4) + 1):
                sub.extend(bloque.get((br, bc), ()))
        sub = np.array(sub)
        pos = {int(v): k for k, v in enumerate(sub)}
        dist = dijkstra(g[sub][:, sub], indices=pos[bueno], limit=1500)
        dr, dc = R[sub] - r0, C[sub] - c0
        recto = np.hypot(dr, dc) * SD.CEL
        peor = None
        malos = cuenta = 0
        for rad in RADIOS:
            sel = np.nonzero((recto > rad - 10) & (recto <= rad + 10))[0]
            for k in sel:
                i = int(sub[k])
                if comp[i] != principal:
                    continue
                cuenta += 1
                yd = float(min(dist[k], 1500.0))
                if yd > VECES * recto[k] and yd - recto[k] > DE_MAS:
                    malos += 1
                    if not peor or yd > peor[0]:
                        peor = (yd, float(recto[k]), i)
        hechos[bueno] = None
        if malos and malos >= 0.15 * max(1, cuenta):
            cx, cy = SD.centro(nodos[peor[2]])
            h = {"falla": "rodeo", "parte": round(malos / cuenta, 2), "yd": round(peor[0]), "recto": round(peor[1]),
                 "desde": [round(cx), round(cy), round(nodos[peor[2]][4])]}
            hechos[bueno] = h
            vistas["rodeo"] += 1
            fallas.append(dict(d, **h))
    for f in fallas:
        f.pop("nodos", None)
    with open(os.path.join(SD.SALIDA, str(mapa), "rodeos%s.json" % ("" if saltos else "_sin")), "w", encoding="utf-8") as f:
        json.dump({"total": total, "cuenta": vistas, "fallas": fallas}, f)
    print("mapa %d: %d destinos, %s" % (mapa, total, dict(vistas)))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    mapas = [int(a) for a in sys.argv[2:] if a.isdigit()] or [0, 1]
    for m in mapas:
        if cmd == "llegadas":
            llegadas(m, "--sin-tabla" not in sys.argv)
        elif cmd == "pisos":
            pisos(m)
        elif cmd == "rodeos":
            rodeos(m, "--sin-saltos" not in sys.argv)
        else:
            print(__doc__)
            break
