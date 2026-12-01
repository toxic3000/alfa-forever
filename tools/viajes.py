"""Arma la red de viaje propia de Alfa (1.4.9, «navegación propia») desde las bases libres de servidores.

Uso (desde la raíz; antes `python -I tools/fuentes.py`):
  python -I tools/viajes.py            arma src/Alfa_Viajes/ y dice cuánto pesa
  python -I tools/viajes.py --ver      solo cuenta (no escribe)
  python -I tools/viajes.py --sin-juego   sin leer el juego instalado (sin los transportes de Forever)

Sale src/Alfa_Viajes/ (se carga al pedirlo, como Alfa_Datos; lo lee motor/Alfa/Viaje/Datos.lua):
  Nodos.lua        maestros de vuelo: id del juego, continente, yardas del mundo, facción (y la clase si es de una sola)
  Vuelos.lua       vuelos directos: de qué nodo a cuál y cuántas yardas se vuelan
  Transportes.lua  barcos, zepelines y el tranvía: período (ms), facción, los dos muelles
  Portales.lua     entradas y salidas que te llevan a otro lugar (mazmorras, Darnassus, el tranvía)
  Posadas.lua      dónde está cada posada (lo que el juego marca para descansar)
  Hechizos.lua     a dónde llevan los hechizos de viaje de clase (y su reactivo)
  Caminos.lua      la red a pie (puntos y tramos con sus yardas) y, donde el camino se tuerce,
                   sus vueltas simplificadas (Douglas-Peucker, ±TOLERANCIA yardas)

Regla (docs/LEGAL.md): de las bases se toman solo números, lugares y relaciones; nunca
textos de Blizzard (los nombres los da el juego). Ningún dato de otros addons ni de webs.

De dónde sale cada cosa:
  - VMaNGOS (GPL-2.0 o posterior): taxi_nodes (lugar y facción), transports (períodos),
    areatrigger_teleport + areatrigger_template (portales), spell_target_position y
    spell_template (hechizos de viaje), creature (los maestros de zepelines),
    areatrigger_tavern (las posadas).
  - CMaNGOS Classic-DB (GPL-3.0): ai_playerbot_travelnode + _link + _path (la red a pie,
    los vuelos directos con sus yardas y los muelles de los barcos).
  - El juego instalado (1.5.3, tools/casc.py: TaxiPath y TaxiPathNode): los transportes de Forever a
    un mapa nuevo (las naves de la Isla Zephras), solo números (las paradas y su camino).
Lo que el juego dice en vivo (vuelos que conoces, tiempos medidos, salidas de barco,
lo que solo tiene Forever) lo aprende Alfa al jugar (motor/Alfa/Viaje/Aprende.lua).
"""
from __future__ import annotations

import math
import pathlib
import sqlite3
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "fuentes"
PAQUETE = RAIZ / "src" / "Alfa_Viajes"
# La versión del formato (V.Agregar("esquema", N)); súbela cuando cambie lo que lee
# motor/Alfa/Viaje/Datos.lua (y su D.ESQUEMA con ella).
ESQUEMA = 1
BUILD = 5875          # 1.12.1: la fila más nueva hasta aquí
PATCH = 10            # 1.12 en VMaNGOS
TOLERANCIA = 6.0      # yardas: lo que una vuelta simplificada se puede apartar del camino de verdad
CONTINENTES = (0, 1)  # la red a pie solo afuera (en una mazmorra se camina derecho)
TRANVIA = 369         # el mapa del tranvía

# Los vuelos de CMaNGOS: extra_cost = yardas voladas / 3600 (revisado contra los tiempos del juego:
# la mediana sale 2.0000 al compararlo a 30 yd/s; ver docs/notas-1.4.9/base.md).
YARDAS_POR_COSTO = 3600.0
# Los maestros de vuelo de Claroscuro (Nighthaven) solo llevan druidas.
SOLO_CLASE = {62: "D", 63: "D"}
# Cada transporte: tipo (1 barco, 2 zepelín, 3 tranvía) y quién lo usa (1 Alianza, 2 Horda, 3 todos).
# Los zepelines no tienen muelle en la red de CMaNGOS: sus extremos son sus maestros de zepelín
# (los PNJ de la torre; posiciones de VMaNGOS).
TRANSPORTES = {
    20808: (1, 3, None),                 # Trinquete y Bahía del Botín
    176231: (1, 1, None),                # Menethil y Theramore
    176244: (1, 1, None),                # Teldrassil y Auberdine
    176310: (1, 1, None),                # Menethil y Auberdine
    177233: (1, 1, None),                # Costa Olvidada y Bastión Plumaluna
    164871: (2, 2, (9564, 9566)),        # Orgrimmar y Entrañas
    175080: (2, 2, (12136, 3149)),       # Orgrimmar y Grom'gol
    176495: (2, 2, (3150, 12137)),       # Entrañas y Grom'gol
}
# El tranvía: sus dos entradas (portales al mapa 369) se juntan en un solo transporte
# Ventormenta - Forjaz; viaje = el de un carro en la red de CMaNGOS + dos pantallas de carga.
# Portales de afuera a afuera que un jugador sí usa (el de Darnassus y Rut'theran). Los demás de la
# base son de prueba (1103/1104: Bahía del Botín <-> Forjaz) o caídas (942-944, Las Mil Agujas):
# con ellos la flecha armaba rutas sin sentido (1.5.0, prueba_150_rutas_sanas).
PORTALES_AFUERA = (527, 542)
TRANVIA_ENTRADAS = (2173, 2175)  # areatrigger: Ventormenta y Forjaz (entradas al mapa 369)
TRANVIA_ID = 176080              # un carro del tranvía (para nombrarlo)
TRANVIA_PERIODO = 120000         # ms entre carros en un mismo andén (se aprende al jugar)
# Hechizos de viaje de clase (la piedra de hogar no: va a la posada).
HECHIZOS = (3561, 3562, 3563, 3565, 3566, 3567, 18960)

# 1.5.3: lo que solo tiene Forever y el juego instalado sí dice (tools/casc.py, DBFilesClient/TaxiPath y
# TaxiPathNode): los transportes que van a un mapa de fuera de los continentes (la Isla Zephras, 2991).
# Un transporte del juego es un camino de TaxiPath sin maestro de vuelo de salida ni de llegada, con sus
# puntos en TaxiPathNode (mapa, lugar, banderas: 1 salto, 2 parada; y los segundos de cada parada).
# Su velocidad no viaja al cliente: la de todos los barcos y zepelines de VMaNGOS (gameobject_template
# data1 = 30 yd/s, data2 = 1 yd/s² de aceleración); con ella el período de los seis de la época clásica
# sale entre 3 y 6 % largo contra el de VMaNGOS (las curvas del camino se recortan): AJUSTE_JUEGO lo
# corrige (la mediana). Lo que Alfa mide al viajar (Aprende.lua) manda después.
VEL_JUEGO, ACEL_JUEGO, AJUSTE_JUEGO = 30.0, 1.0, 0.955
VUELA_JUEGO = 20.0  # yardas de alto que sube y baja un camino: va por el aire (zepelín). Los barcos de la época
                    # clásica van a 0-2 yd del agua; los zepelines, entre 49 y 328 yd; las naves de la isla, ~690


def abrir(base: str) -> sqlite3.Connection:
    p = FUENTES / base / "mundo.sqlite"
    if not p.exists():
        raise SystemExit(f"Falta {p}: corre python -I tools/fuentes.py")
    c = sqlite3.connect(f"file:{p.as_posix()}?mode=ro", uri=True)
    c.row_factory = sqlite3.Row
    return c


def r1(v: float) -> str:
    """Una coordenada a una décima (como Polestar no: como el juego la redondea a la vista)."""
    s = f"{round(v, 1):.1f}"
    return s[:-2] if s.endswith(".0") else s


def dist(a, b) -> float:
    return math.hypot(a[0] - b[0], a[1] - b[1])


def dp(puntos, tol):
    """Douglas-Peucker (2D) iterativo: los índices que se quedan."""
    n = len(puntos)
    if n < 3:
        return list(range(n))
    quedan = {0, n - 1}
    pila = [(0, n - 1)]
    while pila:
        i, j = pila.pop()
        ax, ay = puntos[i]
        bx, by = puntos[j]
        dx, dy = bx - ax, by - ay
        largo = math.hypot(dx, dy)
        peor, k = -1.0, None
        for m in range(i + 1, j):
            px, py = puntos[m]
            if largo == 0:
                d = math.hypot(px - ax, py - ay)
            else:
                d = abs(dy * px - dx * py + bx * ay - by * ax) / largo
            if d > peor:
                peor, k = d, m
        if k is not None and peor > tol:
            quedan.add(k)
            pila.append((i, k))
            pila.append((k, j))
    return sorted(quedan)


# ---------------------------------------------------------------------------
# Lectura
# ---------------------------------------------------------------------------

def nodos_de_vuelo(v):
    out = {}
    for r in v.execute("select * from taxi_nodes where build <= ? order by build", (BUILD,)):
        fac = (1 if r["mount_creature_id2"] else 0) | (2 if r["mount_creature_id1"] else 0)
        out[r["id"]] = {"c": r["map_id"], "x": r["x"], "y": r["y"], "f": fac or 3}
    return out


def red_cmangos(c):
    nodos = {r["id"]: (r["map_id"], r["x"], r["y"], r["name"]) for r in c.execute("select * from ai_playerbot_travelnode")}
    tramos = [dict(r) for r in c.execute("select * from ai_playerbot_travelnode_link")]
    return nodos, tramos


def taxi_de(nodo, taxis, radio=80.0):
    m, x, y, _ = nodo
    mejor = None
    for i, t in taxis.items():
        if t["c"] == m:
            d = math.hypot(x - t["x"], y - t["y"])
            if d < radio and (mejor is None or d < mejor[0]):
                mejor = (d, i)
    return mejor and mejor[1]


def vuelos(taxis, nodos, tramos):
    out = defaultdict(dict)
    for t in tramos:
        if t["type"] != 4:
            continue
        a, b = taxi_de(nodos[t["node_id"]], taxis), taxi_de(nodos[t["to_node_id"]], taxis)
        if a is None or b is None or a == b:
            continue
        out[a][b] = round(t["extra_cost"] * YARDAS_POR_COSTO)
    return out


def transportes(v, nodos, tramos, plantillas):
    periodos = {}
    for r in v.execute("select entry, build, period from transports order by build"):
        if r["build"] <= BUILD:
            periodos[r["entry"]] = r["period"]
    # Los muelles de los barcos: el nodo «...dock» junto a cada parada del barco.
    muelles = defaultdict(list)
    for t in tramos:
        if t["type"] == 3 and t["object"] in TRANSPORTES and TRANSPORTES[t["object"]][0] == 1:
            for lado in (t["node_id"], t["to_node_id"]):
                if lado not in muelles[t["object"]]:
                    muelles[t["object"]].append(lado)

    def muelle(parada):
        """El muelle de una parada: el nodo de tierra unido a ella."""
        for t in tramos:
            if t["node_id"] == parada and t["type"] == 3 and t["object"] == 0:
                m, x, y, _ = nodos[t["to_node_id"]]
                return (m, x, y)
        m, x, y, _ = nodos[parada]
        return (m, x, y)

    out = []
    for entrada, (tipo, fac, pnj) in sorted(TRANSPORTES.items()):
        per = periodos.get(entrada)
        if not per:
            continue
        if pnj:
            ends = []
            for npc in pnj:
                r = v.execute("select map, position_x, position_y from creature where id = ? and patch_min <= ? order by patch_min desc",
                              (npc, PATCH)).fetchone()
                if r:
                    ends.append((r["map"], r["position_x"], r["position_y"]))
        else:
            ends = [muelle(p) for p in muelles[entrada]]
        if len(ends) != 2:
            raise SystemExit(f"transporte {entrada}: {len(ends)} muelles (se esperaban 2)")
        out.append({"id": entrada, "tipo": tipo, "periodo": per, "f": fac, "a": ends[0], "b": ends[1]})
    # El tranvía (dos portales que se juntan).
    a, b = (plantillas.get(i) for i in TRANVIA_ENTRADAS)
    viaje = max((t["extra_cost"] for t in tramos if t["type"] == 3 and t["object"] == TRANVIA_ID), default=72)
    if a and b:
        out.append({"id": TRANVIA_ID, "tipo": 3, "periodo": TRANVIA_PERIODO, "f": 1, "a": a, "b": b,
                    "viaje": round(viaje + 10)})
    return out


def plantillas_de(v):
    out = {}
    for r in v.execute("select id, build, map_id, x, y from areatrigger_template where build <= ? order by build", (BUILD,)):
        out[r["id"]] = (r["map_id"], r["x"], r["y"])
    return out


def portales(v, plantillas):
    filas = {}
    for r in v.execute("select * from areatrigger_teleport where patch <= ? order by patch", (PATCH,)):
        filas[r["id"]] = r
    out = []
    for i in sorted(filas):
        r = filas[i]
        if i in TRANVIA_ENTRADAS or i not in plantillas:
            continue
        de = plantillas[i]
        if r["target_map"] == TRANVIA and de[0] in CONTINENTES:
            continue  # las otras puertas del tranvía van con el tranvía
        a_ = (r["target_map"], r["target_position_x"], r["target_position_y"])
        if de[0] == a_[0] and dist(de[1:], a_[1:]) < 30:
            continue  # se queda en el mismo lugar
        if de[0] in CONTINENTES and a_[0] in CONTINENTES and i not in PORTALES_AFUERA:
            continue  # 1.5.0 (prueba_150_rutas_sanas): de afuera a afuera solo los de verdad (no los de prueba de la base)
        out.append({"id": i, "a": de, "b": a_, "nivel": r["required_level"] or 0})
    return out


def posadas(v, plantillas):
    out = []
    for r in v.execute("select distinct id from areatrigger_tavern where patch_min <= ?", (PATCH,)):
        p = plantillas.get(r["id"])
        if p and p[0] in CONTINENTES:
            out.append({"id": r["id"], "p": p})
    return sorted(out, key=lambda x: x["id"])


def hechizos(v, c):
    out = []
    for s in HECHIZOS:
        r = c.execute("select target_map, target_position_x, target_position_y from spell_target_position where id = ?", (s,)).fetchone()
        if not r:
            r = v.execute("select target_map, target_position_x, target_position_y from spell_target_position where id = ?", (s,)).fetchone()
        rg = v.execute("select reagent1 from spell_template where entry = ? order by build desc", (s,)).fetchone()
        if r:
            out.append({"id": s, "p": (r[0], r[1], r[2]), "reactivo": (rg[0] if rg else 0) or 0})
    return out


def caminos(c, nodos, tramos):
    """La red a pie (solo continentes): puntos, tramos con yardas y vueltas simplificadas."""
    usados = set()
    lados = {}
    for t in tramos:
        if t["type"] != 1:
            continue
        a, b = t["node_id"], t["to_node_id"]
        if nodos[a][0] not in CONTINENTES or nodos[b][0] != nodos[a][0]:
            continue
        k = (min(a, b), max(a, b))
        d = t["distance"]
        if k not in lados or d < lados[k]:
            lados[k] = d
        usados.update(k)
    # Vueltas: el camino de CMaNGOS de cada tramo, simplificado.
    vueltas = {}
    puntos = 0
    guardados = 0
    filas = defaultdict(list)
    for r in c.execute("select node_id, to_node_id, nr, x, y from ai_playerbot_travelnode_path order by node_id, to_node_id, nr"):
        filas[(r[0], r[1])].append((r[3], r[4]))
    for (a, b) in lados:
        pts = filas.get((a, b))
        sentido = 1
        if not pts:
            pts, sentido = filas.get((b, a)), -1
        if not pts or len(pts) < 3:
            continue
        if sentido < 0:
            pts = list(reversed(pts))
        puntos += len(pts)
        quedan = dp(pts, TOLERANCIA)
        medio = [pts[i] for i in quedan[1:-1]]
        if medio:
            vueltas[(a, b)] = medio
            guardados += len(medio)
    ids = sorted(usados)
    return {"nodos": {i: nodos[i][:3] for i in ids}, "lados": lados, "vueltas": vueltas,
            "puntos": puntos, "guardados": guardados}


# ---------------------------------------------------------------------------
# El paquete
# ---------------------------------------------------------------------------

TOC = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Viajes
## Notes: La red de viaje propia de Alfa: vuelos, barcos, zepelines, el tranvía, portales, posadas y caminos a pie.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa
## LoadOnDemand: 1
## Category: Alfa

Nodos.lua
Vuelos.lua
Transportes.lua
Portales.lua
Posadas.lua
Hechizos.lua
Elevadores.lua
Caminos.lua
"""
LEEME = """# Alfa_Viajes

La red de viaje propia de Alfa (1.4.9, «navegación propia»). La arma
`python -I tools/viajes.py` desde dos bases libres de servidores; no se edita a mano.
La lee `motor/Alfa/Viaje/Datos.lua` (AlfaViaje) la primera vez que algo pide una ruta.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números, lugares y relaciones (ids, coordenadas del mundo en yardas, qué vuelo sale
de dónde, cada cuánto pasa un barco, a dónde lleva un portal). Ningún texto de Blizzard:
los nombres los da el juego. Las naves de la Isla Zephras (lo nuevo de WoW Forever) salen
del juego instalado (sus paradas, de TaxiPathNode, con tools/casc.py). Lo demás que solo
tiene Forever (barcos y vuelos nuevos) lo aprende Alfa al jugar.
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
"""
CABECERA = ("-- Alfa - Viajes: armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS\n"
            "-- Classic-DB (GPL-3.0); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el juego.\n"
            "-- Una línea por registro: id<TAB>campos separados por «;», listas por «,». Yardas del mundo.\n"
            "local V = AlfaViaje if not (V and V.Agregar) then return end\n")


def p3(p):
    return f"{p[0]},{r1(p[1])},{r1(p[2])}"


def bloque(tipo, filas):
    return f'V.Agregar("{tipo}", [[\n' + "\n".join(filas) + "\n]])\n"


def elevadores(v, c, nodos, tramos):
    """1.5.0: los elevadores (Cima del Trueno, Entrañas, el Gran Elevador...): los tramos de CMaNGOS «en transporte»
    cuyo objeto es un elevador (gameobject_template tipo 11 de VMaNGOS, sin el tranvía ni los barcos), en los
    continentes. Uno por objeto y lugar: dónde está (x, y), sus dos pisos (z) y lo que tarda (el extra_cost más largo).
    La flecha los usa para apuntar al elevador y decir arriba o abajo cuando tu destino está en otro piso."""
    tipo11 = {r[0] for r in v.execute("select entry from gameobject_template where type = 11")}
    altura = {r[0]: r[1] for r in c.execute("select id, z from ai_playerbot_travelnode")}
    grupos = defaultdict(lambda: {"xs": [], "ys": [], "zs": [], "seg": 0.0, "c": None})
    for t in tramos:
        o = t["object"]
        if t["type"] != 3 or o not in tipo11 or o in TRANSPORTES or o == TRANVIA_ID or 176080 <= o <= 176086:
            continue
        for n in (t["node_id"], t["to_node_id"]):
            m, x, y, _ = nodos[n]
            z = altura.get(n)
            if z is None:
                continue
            if m not in CONTINENTES:
                continue
            g = grupos[(o, m, round(x / 5), round(y / 5))]
            g["c"] = m
            g["xs"].append(float(x))
            g["ys"].append(float(y))
            g["zs"].append(float(z))
            g["seg"] = max(g["seg"], float(t["extra_cost"] or 0))
    out = []
    for (o, m, _, _), g in sorted(grupos.items()):
        zmin, zmax = min(g["zs"]), max(g["zs"])
        if zmax - zmin < 15:
            continue  # las puertas de abajo de Entrañas: no son otro piso
        x, y = sum(g["xs"]) / len(g["xs"]), sum(g["ys"]) / len(g["ys"])
        out.append({"id": len(out) + 1, "objeto": o, "c": m, "x": x, "y": y, "abajo": zmin, "arriba": zmax,
                    "seg": max(5, round(g["seg"]))})
    return out


def transportes_del_juego():
    """1.5.3: los transportes de Forever a un mapa fuera de los continentes (la Isla Zephras), del juego
    instalado: cada camino de TaxiPath sin maestro de vuelo (un transporte) con puntos en dos mapas, uno
    de ellos nuevo, y una parada (bandera 2) en cada mapa. Su id en la red es el del camino (TaxiPath:
    el objeto del transporte no viaja al cliente). -> [{ id, tipo, periodo, f, a, b, viaje }]"""
    sys.path.insert(0, str(RAIZ / "tools"))
    from casc import Casc, flotante
    c = Casc()
    caminos = c.tabla_por_nombre("TaxiPath")      # id, de, a, costo
    puntos = c.tabla_por_nombre("TaxiPathNode")   # lugar[3], id, camino, orden, mapa, banderas, segundos, ...
    por = defaultdict(list)
    for r in puntos.values():
        por[r[2]].append((r[3], r[4], tuple(flotante(v) for v in r[0]), r[5], r[6]))
    out = []
    for camino, ns in sorted(por.items()):
        fila = caminos.get(camino)
        if fila and (fila[1] or fila[2]):
            continue  # un vuelo de un maestro a otro
        ns.sort()
        mapas = {n[1] for n in ns}
        if len(mapas) < 2 or mapas <= set(CONTINENTES):
            continue  # (los de entre continentes de la época clásica ya vienen de VMaNGOS)
        paradas = [i for i, n in enumerate(ns) if n[3] & 2]
        if len(paradas) != 2 or ns[paradas[0]][1] == ns[paradas[1]][1]:
            print(f"  (transporte del juego {camino}: {len(paradas)} paradas en {sorted(mapas)}; no se usa)")
            continue
        largo = len(ns)

        def tramo(i, j):
            """Segundos de la parada i a la j por el camino (arranca y frena una vez; un salto o un
            cambio de mapa no se recorre)."""
            yardas, k = 0.0, i
            while k != j:
                a, b = ns[k], ns[(k + 1) % largo]
                if a[1] == b[1] and not a[3] & 1:
                    yardas += math.dist(a[2], b[2])
                k = (k + 1) % largo
            return yardas / VEL_JUEGO + VEL_JUEGO / ACEL_JUEGO

        p, q = paradas
        if ns[p][1] not in CONTINENTES:
            p, q = q, p  # el lado «a», el del continente
        ida, vuelta = tramo(p, q), tramo(q, p)
        periodo = (ida + vuelta + ns[p][4] + ns[q][4]) * AJUSTE_JUEGO
        alto = max(n[2][2] for n in ns) - min(n[2][2] for n in ns)
        out.append({"id": camino, "tipo": 2 if alto > VUELA_JUEGO else 1, "periodo": round(periodo * 1000), "f": 3,
                    "a": (ns[p][1], ns[p][2][0], ns[p][2][1]), "b": (ns[q][1], ns[q][2][0], ns[q][2][1]),
                    "viaje": round((ida + vuelta) / 2 * AJUSTE_JUEGO)})
    return out


def armar():
    v, c = abrir("vmangos"), abrir("cmangos")
    taxis = nodos_de_vuelo(v)
    nodos, tramos = red_cmangos(c)
    vu = vuelos(taxis, nodos, tramos)
    plant = plantillas_de(v)
    usados = set(vu) | {b for a in vu for b in vu[a]}
    tr = transportes(v, nodos, tramos, plant)
    if "--sin-juego" not in sys.argv:
        try:
            tr += transportes_del_juego()
        except (OSError, SystemExit, KeyError) as e:
            raise SystemExit(f"No pude leer el juego instalado ({e}): tools/casc.py (ALFA_JUEGO_RAIZ). "
                             "Sin él, --sin-juego (y la Isla Zephras se queda sin transportes).")
    po = portales(v, plant)
    pos = posadas(v, plant)
    he = hechizos(v, c)
    ca = caminos(c, nodos, tramos)
    el = elevadores(v, c, nodos, tramos)
    return {"taxis": {i: taxis[i] for i in sorted(usados)}, "vuelos": vu, "transportes": tr, "portales": po,
            "posadas": pos, "hechizos": he, "caminos": ca, "elevadores": el}


def textos(d):
    out = {}
    nod = []
    for i, t in d["taxis"].items():
        campos = [str(t["c"]), r1(t["x"]), r1(t["y"]), str(t["f"])]
        if i in SOLO_CLASE:
            campos.append(SOLO_CLASE[i])
        nod.append(f"{i}\t" + ";".join(campos))
    out["Nodos.lua"] = CABECERA + f'V.Agregar("esquema", "{ESQUEMA}")\n' + bloque("nodos", nod)
    vu = [f"{a}\t" + ",".join(f"{b},{y}" for b, y in sorted(d["vuelos"][a].items())) for a in sorted(d["vuelos"])]
    out["Vuelos.lua"] = CABECERA + bloque("vuelos", vu)
    # tipo;periodo;faccion;a;b[;viaje]
    tr = []
    for t in d["transportes"]:
        campos = [str(t["tipo"]), str(t["periodo"]), str(t["f"]), p3(t["a"]), p3(t["b"])]
        if t.get("viaje"):
            campos.append(str(t["viaje"]))
        tr.append(f"{t['id']}\t" + ";".join(campos))
    out["Transportes.lua"] = CABECERA + bloque("transportes", tr)
    po = [f"{p['id']}\t{p3(p['a'])};{p3(p['b'])};{p['nivel']}" for p in d["portales"]]
    out["Portales.lua"] = CABECERA + bloque("portales", po)
    ps = [f"{p['id']}\t{p3(p['p'])}" for p in d["posadas"]]
    out["Posadas.lua"] = CABECERA + bloque("posadas", ps)
    he = [f"{h['id']}\t{p3(h['p'])};{h['reactivo']}" for h in d["hechizos"]]
    out["Hechizos.lua"] = CABECERA + bloque("hechizos", he)
    # id<TAB>c,x,y;z de abajo;z de arriba;segundos;objeto
    el = [f"{e['id']}\t{e['c']},{r1(e['x'])},{r1(e['y'])};{r1(e['abajo'])};{r1(e['arriba'])};{e['seg']};{e['objeto']}"
          for e in d["elevadores"]]
    out["Elevadores.lua"] = CABECERA + bloque("elevadores", el)
    ca = d["caminos"]
    pn = [f"{i}\t{p3(p)}" for i, p in ca["nodos"].items()]
    por = defaultdict(list)
    for (a, b), y in sorted(ca["lados"].items()):
        por[a].append(f"{b},{round(y)}")
    la = [f"{a}\t" + ",".join(v) for a, v in sorted(por.items())]
    vt = [f"{a}>{b}\t" + ",".join(f"{round(x)},{round(y)}" for x, y in pts) for (a, b), pts in sorted(ca["vueltas"].items())]
    out["Caminos.lua"] = (CABECERA + "-- puntos: id<TAB>continente,x,y | lados: id<TAB>otro,yardas,... (de ida y vuelta)\n"
                          "-- vueltas: a>b<TAB>x,y,... (los puntos del medio de a hacia b, simplificados)\n"
                          + bloque("puntos", pn) + bloque("lados", la) + bloque("vueltas", vt))
    return out


def escribir_paquete(t):
    PAQUETE.mkdir(parents=True, exist_ok=True)
    for nombre, texto in t.items():
        (PAQUETE / nombre).write_bytes(texto.encode("utf-8"))  # siempre LF, como el resto de src/
    (PAQUETE / "Alfa_Viajes.toc").write_bytes(TOC.encode("utf-8"))
    (PAQUETE / "LEEME.md").write_bytes(LEEME.encode("utf-8"))
    for base, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                  ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = FUENTES / base / archivo
        if origen.exists():
            (PAQUETE / nombre).write_bytes(origen.read_bytes())


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    d = armar()
    t = textos(d)
    ca = d["caminos"]
    print(f"nodos de vuelo: {len(d['taxis'])}, vuelos directos: {sum(len(x) for x in d['vuelos'].values())}")
    print(f"transportes: {len(d['transportes'])}, portales: {len(d['portales'])}, posadas: {len(d['posadas'])}, hechizos: {len(d['hechizos'])},"
          f" elevadores: {len(d['elevadores'])}")

    print(f"a pie: {len(ca['nodos'])} puntos, {len(ca['lados'])} tramos; vueltas: {ca['guardados']} de {ca['puntos']} puntos"
          f" (±{TOLERANCIA:g} yd), en {len(ca['vueltas'])} tramos")
    total = 0
    for nombre, texto in t.items():
        kb = len(texto.encode("utf-8")) / 1024
        total += kb
        print(f"  {nombre}: {kb:.1f} KB")
    print(f"PAQUETE: {total:.1f} KB")
    if "--ver" not in sys.argv:
        escribir_paquete(t)
        print(f"escrito {PAQUETE.relative_to(RAIZ).as_posix()}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
