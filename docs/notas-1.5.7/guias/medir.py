"""Mide las rutas anotadas (rutas_anotadas.json de analisis_rutas.py) por raza y tramo de nivel."""
import json
import math
import pathlib
import re
import sys
from collections import defaultdict, Counter

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
R = json.loads((AQUI / "rutas_anotadas.json").read_text(encoding="utf-8")) if (AQUI / "rutas_anotadas.json").exists() else {}

# niveles de zona del paquete (NivelesDatos.lua)
NIV = {}
for m in re.finditer(r"\[(\d+)\] = \{ (\d+), (\d+) \}", (RAIZ / "src/Alfa_Mundo/NivelesDatos.lua").read_text(encoding="utf-8")):
    NIV[int(m.group(1))] = (int(m.group(2)), int(m.group(3)))
CIUDADES = {1453, 1455, 1457, 1454, 1456, 1458}
NOMBRE = {1426: "Dun Morogh", 1429: "Elwynn", 1436: "Páramos de Poniente", 1433: "Montañas Crestagrana", 1431: "Bosque del Ocaso",
          1432: "Loch Modan", 1437: "Los Humedales", 1438: "Teldrassil", 1439: "Costa Oscura", 1440: "Vallefresno",
          1411: "Durotar", 1412: "Mulgore", 1413: "Los Baldíos", 1420: "Tirisfal", 1421: "Bosque de Argénteos",
          1442: "Sierra Espolón", 1441: "Las Mil Agujas", 1434: "Tuercespina", 1446: "Tanaris", 1422: "Tierras de la Peste O.",
          1423: "Tierras de la Peste E.", 1453: "Ventormenta", 1455: "Forjaz", 1457: "Darnassus", 1454: "Orgrimmar",
          1456: "Cima del Trueno", 1458: "Entrañas", 1424: "Laderas de Trabalomas", 1416: "Montañas de Alterac",
          1417: "Tierras Altas de Arathi", 1418: "Tierras Inhóspitas", 1419: "Las Tierras Devastadas",
          1425: "Tierras del Interior", 1427: "La Garganta de Fuego", 1428: "Estepas Ardientes", 1430: "Paso de la Muerte",
          1435: "Pantano de las Penas", 1443: "Desolace", 1444: "Feralas", 1445: "Marjal Revolcafango", 1447: "Azshara",
          1448: "Frondavil", 1449: "Cráter de Un'Goro", 1450: "Claro de la Luna", 1451: "Silithus", 1452: "Cuna del Invierno",
          1413.5: ""}


def tramo(L):
    return min(5, (L - 1) // 10)  # 0: 1-10, 1: 11-20 ... 5: 51-60


BANDAS = ["1-10", "11-20", "21-30", "31-40", "41-50", "51-60"]


def d(a, b):
    if not a or not b or a[0] != b[0]:
        return None
    return math.hypot(a[1] - b[1], a[2] - b[2])


def analizar(clave, r):
    acc = r["acciones"]
    por = defaultdict(lambda: defaultdict(float))
    # tiempo por tramo: la diferencia de t entre acciones, al tramo del nivel de la acción anterior
    for i in range(1, len(acc)):
        a0, a1 = acc[i - 1], acc[i]
        por[tramo(a0["nivel"])]["t"] += a1["t"] - a0["t"]
    for L, dt, yd, p in r["viajes"]:
        b = por[tramo(L)]
        b["viaje_t"] += dt
        b["viaje_yd"] += yd
    for L, dt in r["caza"]:
        por[tramo(L)]["caza_t"] += dt
    # zonas: secuencia de zonas (sin ciudades) y regresos
    seq = []
    for a in acc:
        if a["tipo"] in ("A", "E", "H") and a.get("zona") and not a.get("opcional"):
            z = a["zona"]
            if not seq or seq[-1][0] != z:
                seq.append((z, a["nivel"], a["t"]))
    zonas_t = defaultdict(lambda: Counter())
    for k, (z, L, t) in enumerate(seq):
        zonas_t[tramo(L)][z] += 1
    # regresos: volver a una zona (no ciudad) que dejaste antes, dentro del mismo tramo
    regresos = defaultdict(int)
    pingpong = defaultdict(int)
    for k in range(len(seq)):
        z, L, t = seq[k]
        if z in CIUDADES:
            continue
        previas = [s[0] for s in seq[:k] if tramo(s[1]) == tramo(L)]
        if z in previas:
            regresos[tramo(L)] += 1
        if k >= 2 and seq[k - 2][0] == z and (seq[k][2] - seq[k - 2][2]) < 1800:
            pingpong[tramo(L)] += 1
    # cruces de continente por tramo y cuántas misiones se hicieron entre cruces
    cruces = defaultdict(int)
    tramos_cont = []
    cont, n_q, L0 = None, 0, 1
    for a in acc:
        if a["tipo"] == "B":
            cruces[tramo(a["nivel"])] += 1
            tramos_cont.append((L0, a["nivel"], n_q, cont))
            n_q, L0 = 0, a["nivel"]
        if a["tipo"] == "E":
            n_q += 1
        if a.get("pos"):
            cont = a["pos"][0]
    tramos_cont.append((L0, 60, n_q, cont))
    # nivel de la zona vs el tuyo al hacer cosas ahí (A/E/H)
    rojo = defaultdict(int)
    gris = defaultdict(int)
    total = defaultdict(int)
    for a in acc:
        if a["tipo"] in ("A", "E", "H") and a.get("zona") in NIV and a["zona"] not in CIUDADES and not a.get("opcional"):
            lo, hi = NIV[a["zona"]]
            L = a["nivel"]
            total[tramo(L)] += 1
            if L < lo - 2:
                rojo[tramo(L)] += 1
            elif L > hi + 4:
                gris[tramo(L)] += 1
    # misiones al aceptar: color por nivel
    colores = defaultdict(Counter)
    for a in acc:
        if a["tipo"] == "A" and "qnivel" in a and not a.get("opcional"):
            dif = a["qnivel"] - a["nivel"]
            col = "rojo" if dif >= 5 else "naranja" if dif >= 3 else "amarillo" if dif >= -2 else "verde" if a["qnivel"] > gris_nivel(a["nivel"]) else "gris"
            colores[tramo(a["nivel"])][col] += 1
    # caza: pasos S por tramo
    subir = Counter(tramo(a["nivel"]) for a in acc if a["tipo"] == "S")
    piedras = Counter(tramo(a["nivel"]) for a in acc if a["tipo"] == "P" and a["num"] == 0)
    vuelos = Counter(tramo(a["nivel"]) for a in acc if a["tipo"] == "V")
    sin_flecha = Counter(tramo(a["nivel"]) for a in acc if a["tipo"] == "A" and a.get("sin_flecha"))
    de_grupo = Counter(tramo(a["nivel"]) for a in acc if a["tipo"] == "A" and a.get("tipo_q") == 1)
    nivel_en = {}
    for a in acc:
        nivel_en.setdefault(tramo(a["nivel"]), a["t"])
    return dict(por=por, zonas=zonas_t, regresos=regresos, pingpong=pingpong, cruces=cruces, tramos_cont=tramos_cont,
                rojo=rojo, gris=gris, total=total, colores=colores, subir=subir, piedras=piedras, vuelos=vuelos,
                sin_flecha=sin_flecha, de_grupo=de_grupo, seq=seq)


def gris_nivel(L):
    if L <= 5:
        return 0
    if L <= 39:
        return L - L // 10 - 5
    if L <= 59:
        return L - L // 5 - 1
    return L - 9


if __name__ == "__main__":
    modo = sys.argv[1] if len(sys.argv) > 1 else "tabla"
    razas = sys.argv[2].split(",") if len(sys.argv) > 2 else sorted(R)
    for clave in razas:
        r = R[clave]
        x = analizar(clave, r)
        if modo == "tabla":
            print(f"\n### {clave}  (total {r['t'] / 3600:.1f} h planificadas)")
            print("tramo | horas | viaje h (%) | caza h | km a pie | zonas | regresos | ping-pong<30min | cruces | rojo/gris/total pasos | S | piedras | vuelos | grupo | sin flecha | colores al aceptar")
            for b in range(6):
                p = x["por"][b]
                zs = x["zonas"][b]
                print(f"{BANDAS[b]} | {p['t'] / 3600:.1f} | {p['viaje_t'] / 3600:.1f} ({100 * p['viaje_t'] / max(1, p['t']):.0f} %) | {p['caza_t'] / 3600:.1f} | "
                      f"{p['viaje_yd'] * 0.9144 / 1000:.0f} | {len(zs)} ({sum(zs.values())} entradas) | {x['regresos'][b]} | {x['pingpong'][b]} | {x['cruces'][b]} | "
                      f"{x['rojo'][b]}/{x['gris'][b]}/{x['total'][b]} | {x['subir'][b]} | {x['piedras'][b]} | {x['vuelos'][b]} | {x['de_grupo'][b]} | {x['sin_flecha'][b]} | "
                      f"{dict(x['colores'][b])}")
        elif modo == "zonas":
            print(f"\n### {clave}")
            print(" -> ".join(f"{NOMBRE.get(z, z)}({L})" for z, L, t in x["seq"]))
        elif modo == "cruces":
            print(f"\n### {clave}: tramos por continente (desde, hasta, misiones entregadas, continente)")
            for t in x["tramos_cont"]:
                print("  ", t)
