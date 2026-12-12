"""Arma la red de viaje propia de Alfa (1.4.9, «navegación propia») desde las bases libres de servidores.

Uso (desde la raíz; antes `python -I tools/fuentes.py`):
  python -I tools/viajes.py            arma src/Alfa_Viajes/ y dice cuánto pesa
  python -I tools/viajes.py --ver      solo cuenta (no escribe)
  python -I tools/viajes.py --sin-juego   sin leer el juego instalado (sin los transportes ni los vuelos de Forever)
  (1.5.8: después, python -I tools/andar.py: las caminatas medidas entre los lugares de la red, Andar.lua)
  python -I tools/viajes.py --revisar  1.5.8: el guardián (lo corre tools/prueba.py): compara el paquete con el juego
                                       instalado (TaxiNodes, TaxiPath) sin escribir nada; falla si falta un maestro de
                                       vuelo o un vuelo que el juego sí tiene, o si un maestro de vuelo está lejos de
                                       donde el juego lo pone. Sin el juego instalado no hay con qué comparar: pasa.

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
  - El juego instalado (1.5.3, tools/casc.py: TaxiPath y TaxiPathNode): los transportes de Forever,
    solo números (las paradas y su camino): las naves de la Isla Zephras (1.5.3) y los barcos nuevos
    entre los continentes (1.5.4: Ventormenta-Auberdine, la ronda Menethil-Costasur-Auberdine y
    Tanaris-el puerto del este).
  - El juego instalado (1.5.8, TaxiNodes, TaxiPath y TaxiPathNode): los maestros de vuelo y los vuelos tal como
    los trae Forever. El lugar de cada maestro de vuelo es el del juego; los que solo tiene Forever (los que se
    descubren: bit de personaje y montura) entran con su facción (la montura de cada lado); cada vuelo entre
    dos maestros de vuelo, con las yardas de su camino (TaxiPathNode). Antes se saltaban: donde el juego
    volaba (Villa del Lago al puerto del este, Vista Eterna al monte Hyjal...), Alfa caminaba.
Lo que el juego dice en vivo (vuelos que conoces, tiempos medidos, salidas de barco,
lo que solo tiene Forever) lo aprende Alfa al jugar (motor/Alfa/Viaje/Aprende.lua).
"""
from __future__ import annotations

import math
import pathlib
import pickle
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
# 1.7.2 (23): lo dice el juego instalado (TransportAnimation de ese carro): la vuelta completa dura 143,3 s y hay dos trenes,
# uno por vía, que salen a la vez de cada lado: de cada andén sale uno cada media vuelta, y el viaje son 58,6 s. Antes iban
# 120 s entre trenes y 82 de viaje, a ojo: Alfa decía 2 min 22 s de puerta a puerta y son unos 2 min.
TRANVIA_PERIODO, TRANVIA_VIAJE = 71667, 58.6   # ms entre trenes en un mismo andén; s de andén a andén (sin el juego)
TRANVIA_ANDAR = 68 / 7 + 71 / 7  # s: de la puerta (x 69) a la vía (x 4,5) y de la vía a la salida (x 76), a pie
TRANVIA_CARGA = 10               # s: las dos pantallas de carga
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
# 1.5.4: las otras naves de Forever, también entre los continentes (docs/notas-1.5.4/naves.md). Los barcos de la
# época clásica no se cuelan: en el cliente sus caminos llevan los nodos falsos del transporte (TaxiPath de/a, p. ej.
# 295 = 50 > 51) y aquí solo entran los caminos sin nodos (de/a en 0), que son los nuevos de Forever.
#   11167  Menethil > Costasur > Auberdine > Menethil: una ronda de tres paradas, siempre en ese sentido (el orden de
#          TaxiPathNode). Reemplaza al barco clásico de Menethil a Auberdine (176310, camino 295): para en los mismos
#          dos lugares, con la misma vuelta de Auberdine a Menethil punto por punto, y sus paradas traen los avisos de
#          llegada de Forever (10303, 10304, 105951) que el 295 no tiene; dos barcos no atracan en el mismo punto.
#   11616  Ventormenta (el puerto) <> Auberdine (otro muelle que el de Rut'theran): nuevo, convive.
#   11391  Tanaris (Puerto Bonvapor) <> el puerto del este de los Reinos (zona 2548, con maestro de vuelo de las dos
#          facciones, TaxiNodes 3274 y 3275): nuevo, de los dos.
# Facción: el cliente no la dice; los puertos de la Alianza (Menethil, Costasur, Auberdine, Ventormenta) van como
# los barcos clásicos de ahí (1); lo demás, de los dos (3).
FACCION_JUEGO = {11167: 1, 11616: 1}
# 1.5.5: el que Forever reemplazó no se borra: viaja OCULTO (campo 13 = la ronda que lo reemplaza) y
# Alfa lo vuelve a usar si un jugador cruza directo de una parada a otra sin la de en medio y en menos
# tiempo que la ronda (motor/Alfa/Viaje/Aprende.lua, «directo»); con --sin-juego vuelve tal cual.
REEMPLAZA = {11167: (176310,)}
MUELLE_IGUAL = 40.0  # yardas: una parada así de cerca de un muelle conocido usa ese muelle (en tierra)

# 1.5.5: dónde se aborda de verdad. Las paradas de TaxiPathNode son el punto donde se queda la nave: en el
# agua (barcos) o en lo alto (naves de la isla: z 107 y 188, el suelo a ~35 y ~96). Del mapa a pie de
# Alfa (fuentes/senderos/<mapa>/red.pkl, armado del terreno del juego instalado: tools/senderos.py) sale
# el punto donde se sube: para una nave, el piso de la torre a su altura (±PISO_AIRE) más cercano; para
# un barco, el suelo seco más cercano (el muelle). Va con su altura (z): la flecha camina a ese piso.
ABORDAR_AIRE, ABORDAR_AGUA = 45.0, 60.0  # yardas alrededor de la parada
PISO_AIRE = 12.0                         # yardas de alto: el piso de la torre es el de la nave
MIN_COMP = 200                           # lo mismo que tools/senderos_empacar.py (lo más chico no viaja)
# 1.5.5: el nombre de cada parada sin haberla pisado: el área del juego (AreaTable, su número) del suelo
# seco junto a donde se aborda (los trozos del terreno, MCNK). En el juego, C_Map.GetAreaInfo(área) da el
# nombre en tu idioma; aquí solo viaja el número.
AREA_RADIOS = (150.0, 300.0)

# 1.5.8: los maestros de vuelo y los vuelos de Forever, del juego instalado. Un maestro de vuelo del juego a
# COPIA_YD yardas o menos de otro que ya está es una copia con otro número (3206, 3207 y 3208: Torio,
# Costasur y Trinquete), no otro lugar. --revisar falla si un maestro de vuelo del paquete está a más de
# LEJOS_YD yardas de donde lo pone el juego.
COPIA_YD = 50.0
LEJOS_YD = 20.0
# 1.5.8: los pueblos neutrales (Gadgetzan, Bahía del Botín, Vista Eterna, el Claro de la Luna, el Bastión Cenarion,
# la Capilla de la Esperanza de la Luz, el Puerto de Torio, el puerto del este...): un maestro de vuelo de una facción
# con otro de la otra (o de las dos) a NEUTRAL_YD yardas o menos en el mismo mapa, y los de las dos (Trinquete, el
# Refugio de Marshal). Va marcado «N» en Nodos.lua: la flecha no avisa «Pueblo enemigo» ni los Senderos lo rodean.
# (Los pueblos de bandos distintos más cercanos entre sí, Nethergarde y Rocal, Costasur y Molino Tarren, a más de 600 yd.)
NEUTRAL_YD = 400.0


def neutrales(taxis):
    """-> set de ids de maestros de vuelo de pueblos neutrales (arriba)."""
    out = set()
    for i, n in taxis.items():
        if n["f"] == 3:
            out.add(i)
            continue
        for j, o in taxis.items():
            if j != i and o["c"] == n["c"] and o["f"] != n["f"] and (o["f"] == 3 or o["f"] == 3 - n["f"]) \
                    and math.hypot(o["x"] - n["x"], o["y"] - n["y"]) <= NEUTRAL_YD:
                out.add(i)
                break
    return out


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
    nodos = {r["id"]: (r["map_id"], r["x"], r["y"], r["name"], r["z"]) for r in c.execute("select * from ai_playerbot_travelnode")}
    tramos = [dict(r) for r in c.execute("select * from ai_playerbot_travelnode_link")]
    return nodos, tramos


def taxi_de(nodo, taxis, radio=80.0):
    m, x, y, *_ = nodo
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
        """El muelle de una parada: el nodo de tierra unido a ella. -> (mapa, x, y), z"""
        for t in tramos:
            if t["node_id"] == parada and t["type"] == 3 and t["object"] == 0:
                m, x, y, _, z = nodos[t["to_node_id"]]
                return (m, x, y), z
        m, x, y, _, z = nodos[parada]
        return (m, x, y), z

    out = []
    for entrada, (tipo, fac, pnj) in sorted(TRANSPORTES.items()):
        per = periodos.get(entrada)
        if not per:
            continue
        if pnj:
            ends = []
            for npc in pnj:
                r = v.execute("select map, position_x, position_y, position_z from creature where id = ? and patch_min <= ? "
                              "order by patch_min desc", (npc, PATCH)).fetchone()
                if r:
                    # 1.5.5: con su altura (el maestro de zepelín está en lo alto de la torre)
                    ends.append(((r["map"], r["position_x"], r["position_y"]), r["position_z"]))
        else:
            ends = [muelle(p) for p in muelles[entrada]]
        if len(ends) != 2:
            raise SystemExit(f"transporte {entrada}: {len(ends)} muelles (se esperaban 2)")
        out.append({"id": entrada, "tipo": tipo, "periodo": per, "f": fac, "a": ends[0][0], "b": ends[1][0],
                    "za": ends[0][1], "zb": ends[1][1]})
    # El tranvía (dos portales que se juntan).
    a, b = (plantillas.get(i) for i in TRANVIA_ENTRADAS)
    if a and b:
        periodo, viaje = tranvia_del_juego()
        # (1.7.2: con la altura de cada puerta, como los muelles: llegando a Ventormenta por fuera, la flecha iba al techo)
        za, zb = (v.execute("select z from areatrigger_template where id = ? and build <= ? order by build desc", (i, BUILD)).fetchone()["z"]
                  for i in TRANVIA_ENTRADAS)
        out.append({"id": TRANVIA_ID, "tipo": 3, "periodo": periodo, "f": 1, "a": a, "b": b,
                    "viaje": round(viaje + TRANVIA_ANDAR + TRANVIA_CARGA), "za": za, "zb": zb})
    return out


def tranvia_del_juego():
    """1.7.2: -> (ms entre trenes en un andén, s de andén a andén) de TransportAnimation del juego instalado; sin él
    (o con --sin-juego), lo mismo ya leído."""
    if "--sin-juego" in sys.argv:
        return TRANVIA_PERIODO, TRANVIA_VIAJE
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import casc
        filas = sorted((r[2], casc.flotante(r[0][1])) for r in casc.tabla_completa(casc.Casc(), "TransportAnimation").values()
                       if r[-1] == TRANVIA_ID)
        vuelta = filas[-1][0]
        lejos = max(abs(y) for _, y in filas)
        llega = min(t for t, y in filas if abs(abs(y) - lejos) < 1)
        sale = max(t for t, y in filas if abs(y) < 1 and t < llega)
        if not (60000 < vuelta < 300000 and 20000 < llega - sale < vuelta / 2):
            raise ValueError(f"vuelta {vuelta}, viaje {llega - sale}")
        return round(vuelta / 2), (llega - sale) / 1000
    except Exception as e:  # noqa: BLE001 (sin el juego, lo ya leído)
        print(f"  (sin el tranvía del juego: {e})")
        return TRANVIA_PERIODO, TRANVIA_VIAJE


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
los nombres los da el juego. Los barcos y naves nuevos de WoW Forever (la Isla Zephras,
Ventormenta-Auberdine, Menethil-Costasur-Auberdine, Tanaris-el puerto del este) y, desde la
1.5.8, los maestros de vuelo y los vuelos (dónde está cada maestro de vuelo, los de Forever y
las yardas de cada vuelo) salen del juego instalado (TaxiNodes, TaxiPath y TaxiPathNode, con
tools/casc.py); desde la 1.7.2, también cada cuánto sale el tranvía de Forjaz y lo que tarda
(TransportAnimation). Lo demás que el juego no trae en sus datos (horarios, lo que dura cada vuelo)
lo aprende Alfa al jugar. Andar.lua (1.5.8, `python -I tools/andar.py`) es lo que se camina
entre los lugares de esta red, medido en el mapa a pie de Alfa (del terreno del juego instalado).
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
            m, x, y, *_ = nodos[n]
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
    """Los transportes de Forever del juego instalado: cada camino de TaxiPath sin maestro de vuelo ni nodo
    de transporte (de/a en 0) con dos o más paradas (bandera 2) en TaxiPathNode. Su id en la red es el del
    camino (el objeto del transporte no viaja al cliente).
      1.5.3: los que van a un mapa fuera de los continentes (la Isla Zephras).
      1.5.4: también los nuevos entre continentes, y las rondas de tres o más paradas: cada parada con la
             siguiente es un par (id = camino * 10 + n, n desde 1) con su viaje de ida (a la siguiente) y el
             de vuelta (dando la vuelta entera: la nave va siempre en el mismo sentido) y `ronda` = camino.
    -> [{ id, tipo, periodo, f, a, b, viaje[, vuelta, ronda] }]"""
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
            continue  # un vuelo de un maestro a otro, o un barco clásico (sus nodos falsos): ya vienen de VMaNGOS
        ns.sort()
        mapas = {n[1] for n in ns}
        paradas = [i for i, n in enumerate(ns) if n[3] & 2]
        if not paradas:
            continue  # un camino con guion (sin paradas): no es un transporte que se tome
        if len(paradas) < 2 or len({(ns[i][1], round(ns[i][2][0]), round(ns[i][2][1])) for i in paradas}) < len(paradas):
            print(f"  (transporte del juego {camino}: {len(paradas)} paradas en {sorted(mapas)}; no se usa)")
            continue
        largo = len(ns)

        def tramo(i, j):
            """Segundos de la parada i a la j por el camino (arranca y frena una vez por tramo; un salto o un
            cambio de mapa no se recorre)."""
            yardas, k = 0.0, i
            while k != j:
                a, b = ns[k], ns[(k + 1) % largo]
                if a[1] == b[1] and not a[3] & 1:
                    yardas += math.dist(a[2], b[2])
                k = (k + 1) % largo
            return yardas / VEL_JUEGO + VEL_JUEGO / ACEL_JUEGO

        def lugar(i):
            return (ns[i][1], ns[i][2][0], ns[i][2][1])

        alto = max(n[2][2] for n in ns) - min(n[2][2] for n in ns)
        tipo = 2 if alto > VUELA_JUEGO else 1
        fac = FACCION_JUEGO.get(camino, 3)
        if len(paradas) == 2:
            p, q = paradas
            if ns[p][1] not in CONTINENTES:
                p, q = q, p  # el lado «a», el del continente
            ida, vuelta = tramo(p, q), tramo(q, p)
            periodo = (ida + vuelta + ns[p][4] + ns[q][4]) * AJUSTE_JUEGO
            out.append({"id": camino, "tipo": tipo, "periodo": round(periodo * 1000), "f": fac,
                        "a": lugar(p), "b": lugar(q), "viaje": round((ida + vuelta) / 2 * AJUSTE_JUEGO),
                        "za": ns[p][2][2], "zb": ns[q][2][2], "delJuego": True})
            continue
        # Una ronda: de cada parada a la siguiente; la vuelta (de b a a) es el resto de la ronda, con las
        # paradas de en medio (sus segundos atracada).
        n = len(paradas)
        tramos = [tramo(paradas[k], paradas[(k + 1) % n]) for k in range(n)]
        quieta = [ns[i][4] for i in paradas]
        periodo = (sum(tramos) + sum(quieta)) * AJUSTE_JUEGO
        for k in range(n):
            sig = (k + 1) % n
            ida = tramos[k]
            vuelta = sum(tramos) - ida + sum(quieta) - quieta[k] - quieta[sig]
            out.append({"id": camino * 10 + k + 1, "tipo": tipo, "periodo": round(periodo * 1000), "f": fac,
                        "a": lugar(paradas[k]), "b": lugar(paradas[sig]), "viaje": round(ida * AJUSTE_JUEGO),
                        "vuelta": round(vuelta * AJUSTE_JUEGO), "ronda": camino,
                        "za": ns[paradas[k]][2][2], "zb": ns[paradas[sig]][2][2], "delJuego": True})
    return out


def juntar_del_juego(tr, juego):
    """1.5.4: los transportes del juego sobre los de VMaNGOS: una parada a MUELLE_IGUAL yardas de un muelle
    conocido usa ese muelle (el punto en tierra de CMaNGOS, no el barco en el agua).
    1.5.5: el que Forever reemplazó (REEMPLAZA) no se va: queda oculto (`oculto` = la ronda que lo
    reemplaza) hasta que Alfa vea que sigue corriendo. La parada que toma un muelle conocido toma su altura
    (`enTierra`: ya no hace falta buscarle dónde se aborda)."""
    muelles = [(e, t[z]) for t in tr if t["tipo"] in (1, 2) for e, z in ((t["a"], "za"), (t["b"], "zb"))]

    def en_tierra(p, z):
        cerca = [m for m in muelles if m[0][0] == p[0] and math.hypot(m[0][1] - p[1], m[0][2] - p[2]) <= MUELLE_IGUAL]
        if not cerca:
            return p, z, False
        m = min(cerca, key=lambda m: math.hypot(m[0][1] - p[1], m[0][2] - p[2]))
        return m[0], m[1], True

    ocultar = {}
    for t in juego:
        for viejo in REEMPLAZA.get(t.get("ronda") or t["id"], ()):
            ocultar[viejo] = t.get("ronda") or t["id"]
        t["a"], t["za"], ta = en_tierra(t["a"], t.get("za"))
        t["b"], t["zb"], tb = en_tierra(t["b"], t.get("zb"))
        t["enTierra"] = (ta, tb)
    for t in tr:
        if t["id"] in ocultar:
            t["oculto"] = ocultar[t["id"]]
    return tr + juego


# ---------------------------------------------------------------------------
# 1.5.5: dónde se aborda (el mapa a pie de Alfa) y el área de cada parada (el terreno del juego)
# ---------------------------------------------------------------------------
_SENDEROS = {}


def _senderos(mapa):
    """Los nodos del mapa a pie de un mapa, por pedazo (A, B), solo los de partes grandes (las que viajan).
    -> (nodos, {(A, B): [índices]}) | None si no está armado (fuentes/senderos/<mapa>/red.pkl)."""
    if mapa in _SENDEROS:
        return _SENDEROS[mapa]
    ruta = FUENTES / "senderos" / str(mapa) / "red.pkl"
    out = None
    if ruta.exists():
        with open(ruta, "rb") as f:
            r = pickle.load(f)
        nodos, comp, tam = r["nodos"], r["comp"], r["tam"]
        por = defaultdict(list)
        for i, n in enumerate(nodos):
            if tam[comp[i]] >= MIN_COMP:
                por[(n[0], n[1])].append(i)
        out = (nodos, por)
    _SENDEROS[mapa] = out
    return out


def abordaje(p, z, aire):
    """Dónde se sube a un transporte que para en p (mapa, x, y) a la altura z. aire: una nave (el piso de la
    torre a su altura); si no, un barco (el suelo seco más cercano). -> ((mapa, x, y), z) | None"""
    sys.path.insert(0, str(RAIZ / "tools"))
    import senderos as SD
    red = _senderos(p[0])
    if not red:
        return None
    nodos, por = red
    A, B, _, _ = SD.celda_de(p[1], p[2])
    radio = ABORDAR_AIRE if aire else ABORDAR_AGUA
    mejor = None
    for dA in (-1, 0, 1):
        for dB in (-1, 0, 1):
            for i in por.get((A + dA, B + dB), ()):
                n = nodos[i]
                nz = n[4]
                if not isinstance(nz, (int, float)):
                    continue
                if aire:
                    if z is None or abs(nz - z) > PISO_AIRE:
                        continue
                elif n[5]:
                    continue  # (agua: se nada)
                cx, cy = SD.centro(n)
                d = math.hypot(cx - p[1], cy - p[2])
                if d <= radio and (mejor is None or d < mejor[0]):
                    mejor = (d, cx, cy, nz)
    if not mejor:
        return None
    return (p[0], mejor[1], mejor[2]), mejor[3]


class Areas:
    """El área del juego (AreaTable) de un lugar, por los trozos del terreno (MCNK, tools/senderos_terreno.py)."""

    def __init__(self):
        sys.path.insert(0, str(RAIZ / "tools"))
        from casc import Casc
        import senderos_terreno as AT
        self.AT = AT
        self.c = Casc()
        self.tabla = self.c.tabla_por_nombre("AreaTable")  # [nombre, nombre, continente, padre, ...]
        self.ped, self.raices = {}, {}

    def _raiz(self, mapa, A, B):
        k = (mapa, A, B)
        if k not in self.raices:
            if mapa not in self.ped:
                self.ped[mapa] = self.AT.pedazos(self.c, mapa)
            f = self.ped[mapa].get((A, B))
            self.raices[k] = self.AT.leer_raiz(self.c.leer_id(f[0])) if f else None
        return self.raices[k]

    def trozo(self, mapa, x, y):
        """-> (área, parte seca 0-1) del trozo de terreno en (x, y) | None"""
        AT = self.AT
        A, B = int(math.floor(32 - y / AT.T)), int(math.floor(32 - x / AT.T))
        r = self._raiz(mapa, A, B)
        if not r:
            return None
        X0, Y0 = AT.esquina(A, B)
        rr = min(15, max(0, int((X0 - x) // AT.CH)))
        cc = min(15, max(0, int((Y0 - y) // AT.CH)))
        seco = 0
        for qr in range(8):
            for qc in range(8):
                ag = r["agua"][rr * 8 + qr][cc * 8 + qc]
                if ag is None or r["centro"][rr * 8 + qr][cc * 8 + qc] > ag[0]:
                    seco += 1
        return r["area"][rr][cc], seco / 64.0

    def padre(self, a):
        f = self.tabla.get(a)
        return f[3] if f else None

    def de(self, p):
        """El área que el juego le da a un lugar: la del trozo seco donde está si es un lugar con nombre
        propio (tiene padre); si no (agua, o la zona entera), la más común entre los trozos secos de
        alrededor (primero los lugares con padre). -> número | None"""
        mapa, x, y = p
        aqui = self.trozo(mapa, x, y)
        if aqui and aqui[1] > 0.5 and self.padre(aqui[0]):
            return aqui[0]
        paso = self.AT.CH
        for radio in AREA_RADIOS:
            cuenta = defaultdict(int)
            k = int(radio // paso)
            for i in range(-k, k + 1):
                for j in range(-k, k + 1):
                    if math.hypot(i * paso, j * paso) > radio:
                        continue
                    t = self.trozo(mapa, x + i * paso, y + j * paso)
                    if t and t[1] > 0.5 and t[0] in self.tabla:
                        cuenta[t[0]] += 1
            if cuenta:
                con_padre = {a: n for a, n in cuenta.items() if self.padre(a)}
                elegir = con_padre or cuenta
                return max(sorted(elegir), key=lambda a: elegir[a])
        return aqui[0] if aqui and aqui[0] in self.tabla else None


def abordar_y_nombrar(tr):
    """1.5.5: de cada parada nueva de un transporte del juego (no un muelle conocido): dónde se aborda
    (abordaje) y su área (su nombre en el juego). Las paradas de siempre no llevan área: el suelo junto a
    los muelles de Auberdine lleva en el terreno las áreas de la costa de al lado (no la del pueblo), y su
    nombre ya lo aprende Alfa en el muelle (GetSubZoneText)."""
    try:
        areas = Areas()
    except (OSError, KeyError) as e:
        print(f"  (sin las áreas del juego: {e})")
        areas = None
    sin = []
    for t in tr:
        if t["tipo"] not in (1, 2):
            continue
        for lado, zl in (("a", "za"), ("b", "zb")):
            k = 0 if lado == "a" else 1
            if t.get("delJuego") and not t.get("enTierra", (False, False))[k]:
                ab = abordaje(t[lado], t.get(zl), t["tipo"] == 2)
                if ab:
                    t[lado], t[zl] = ab[0], ab[1]
                else:
                    sin.append(f"{t['id']}{lado}")
                if areas:
                    t["area" + lado.upper()] = areas.de(t[lado])
    if sin:
        print("  (sin dónde abordar en el mapa a pie, se queda la parada: " + ", ".join(sin) + ")")


# ---------------------------------------------------------------------------
# 1.5.8: los maestros de vuelo y los vuelos del juego instalado
# ---------------------------------------------------------------------------
def vuelos_del_juego():
    """Los maestros de vuelo y los vuelos tal como los trae el juego instalado (tools/casc.py), solo números.
    -> (nodos, vuelos)
      nodos  {id: {c, x, y, z, f, bit}} de TaxiNodes: continente, lugar, facción por las monturas (MountCreatureID:
             la de la Horda primero; 1 Alianza, 2 Horda, 3 las dos, 0 ninguna) y el bit de personaje (> 0: se descubre)
      vuelos {a: {b: yardas}} de cada camino de TaxiPath entre dos maestros de vuelo: el largo de su camino en
             TaxiPathNode, en 3D (lo mismo que las yardas de CMaNGOS: mediana 1,000 en los 270 vuelos de siempre)"""
    sys.path.insert(0, str(RAIZ / "tools"))
    import casc
    c = casc.Casc()
    tn = casc.tabla_completa(c, "TaxiNodes")   # nombre, lugar[3], ..., id, continente, condición, bit, banderas, ..., monturas
    tp = c.tabla_por_nombre("TaxiPath")         # id, de, a, costo
    tpn = c.tabla_por_nombre("TaxiPathNode")    # lugar[3], id, camino, orden, mapa, banderas, segundos, ...
    nodos = {}
    for i, f in tn.items():
        x, y, z = (casc.flotante(v) for v in f[1])
        monturas = f[14] if isinstance(f[14], tuple) and len(f[14]) == 2 else (0, 0)
        fac = (1 if monturas[1] else 0) | (2 if monturas[0] else 0)
        nodos[int(i)] = {"c": int(f[5]), "x": x, "y": y, "z": z, "f": fac, "bit": int(f[7] or 0)}
    por = defaultdict(list)
    for r in tpn.values():
        por[r[2]].append((r[3], r[4], tuple(casc.flotante(v) for v in r[0]), r[5]))
    vu = defaultdict(dict)
    for camino, fila in sorted(tp.items()):
        de, a = fila[1], fila[2]
        if not de or not a or de == a or de not in nodos or a not in nodos:
            continue
        ns = sorted(por.get(camino, ()))
        # (un salto, bandera 1, o un cambio de mapa no se vuela: no cuenta)
        y = sum(math.dist(p[2], q[2]) for p, q in zip(ns, ns[1:]) if p[1] == q[1] and not p[3] & 1)
        if y > 0:
            vu[de][a] = round(y)
    return nodos, vu


def es_copia(n, otros):
    """¿Hay otro maestro de vuelo (de `otros`: {id: {c, x, y}}) a COPIA_YD yardas o menos de n?"""
    return any(t["c"] == n["c"] and math.hypot(t["x"] - n["x"], t["y"] - n["y"]) <= COPIA_YD for t in otros.values())


def de_forever(juego, taxis):
    """Los maestros de vuelo que el juego trae y las bases no: los que se descubren (bit de personaje y alguna
    montura), sin las copias. -> {id: {c, x, y, f}}"""
    out = {}
    for i, n in sorted(juego.items()):
        if i in taxis or n["bit"] <= 0 or not n["f"]:
            continue
        if es_copia(n, taxis) or es_copia(n, out):
            continue
        out[i] = {"c": n["c"], "x": n["x"], "y": n["y"], "f": n["f"]}
    return out


def leer_paquete():
    """Lo que trae src/Alfa_Viajes (Nodos.lua y Vuelos.lua). -> ({id: {c, x, y, f}}, {a: {b: yardas}})"""
    import re
    nodos, vuelos_ = {}, {}
    for linea in (PAQUETE / "Nodos.lua").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^(\d+)\t(-?\d+);(-?[\d.]+);(-?[\d.]+);(\d+)", linea)
        if m:
            nodos[int(m.group(1))] = {"c": int(m.group(2)), "x": float(m.group(3)), "y": float(m.group(4)), "f": int(m.group(5)),
                                      "neutral": linea.split(";")[-1] == "N"}
    for linea in (PAQUETE / "Vuelos.lua").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^(\d+)\t([\d,]+)$", linea)
        if m:
            v = [int(x) for x in m.group(2).split(",")]
            vuelos_[int(m.group(1))] = {v[k]: v[k + 1] for k in range(0, len(v) - 1, 2)}
    return nodos, vuelos_


def revisar():
    """El guardián (1.5.8, lo corre tools/prueba.py): el paquete contra el juego instalado, sin escribir nada.
    -> lista de problemas (vacía: bien). Sin el juego instalado no hay con qué comparar: vacía, y lo dice."""
    try:
        juego_n, juego_v = vuelos_del_juego()
    except (OSError, KeyError, ValueError, ImportError, PermissionError) as e:
        print(f"  (viajes: sin el juego instalado no hay con qué comparar: {e})")
        return []
    nodos, vu = leer_paquete()
    problemas = []
    for i, n in sorted(juego_n.items()):
        if i in nodos or n["bit"] <= 0 or not n["f"] or es_copia(n, nodos):
            continue
        problemas.append(f"el juego tiene el maestro de vuelo {i} (mapa {n['c']}, {n['x']:.0f}, {n['y']:.0f}) y "
                         "Alfa_Viajes no: python -I tools/viajes.py")
    for i, n in sorted(nodos.items()):
        g = juego_n.get(i)
        if not g:
            continue
        d = math.hypot(g["x"] - n["x"], g["y"] - n["y"]) if g["c"] == n["c"] else float("inf")
        if d > LEJOS_YD:
            problemas.append(f"el maestro de vuelo {i} está a {d:.0f} yd de donde lo pone el juego: python -I tools/viajes.py")
    for i in sorted(neutrales(nodos)):
        if not nodos[i]["neutral"]:
            problemas.append(f"el maestro de vuelo {i} es de un pueblo neutral y Nodos.lua no lo marca (N): python -I tools/viajes.py")
    for a, bs in sorted(juego_v.items()):
        for b in sorted(bs):
            if a in nodos and b in nodos and b not in vu.get(a, {}):
                problemas.append(f"el juego vuela de {a} a {b} y Alfa_Viajes no (donde el juego vuela, Alfa caminaría): "
                                 "python -I tools/viajes.py")
    return problemas


def armar():
    v, c = abrir("vmangos"), abrir("cmangos")
    taxis = nodos_de_vuelo(v)
    nodos, tramos = red_cmangos(c)
    vu = vuelos(taxis, nodos, tramos)
    plant = plantillas_de(v)
    usados = set(vu) | {b for a in vu for b in vu[a]}
    # 1.5.8: los maestros de vuelo y los vuelos del juego instalado (antes se saltaban: viajes.py solo leía del
    # juego los transportes sin maestro de vuelo, y donde Forever vuela Alfa caminaba).
    if "--sin-juego" not in sys.argv:
        try:
            juego_n, juego_v = vuelos_del_juego()
        except (OSError, KeyError, ValueError) as e:
            raise SystemExit(f"No pude leer el juego instalado ({e}): tools/casc.py (ALFA_JUEGO_RAIZ). "
                             "Sin él, --sin-juego (sin los vuelos ni los transportes de Forever).")
        for i, t in taxis.items():
            g = juego_n.get(i)
            if g and g["c"] == t["c"]:
                t["x"], t["y"] = g["x"], g["y"]  # (el lugar del juego: Ventormenta estaba a 13,6 yd)
        nuevos = de_forever(juego_n, taxis)
        taxis.update(nuevos)
        # (solo entre maestros de vuelo de verdad: los de los vuelos de siempre y los que se descubren; los
        # nodos falsos de los barcos y los caminos con guion, como 50 > 51 o 36 > 24, no son vuelos)
        maestros = usados | {i for i, n in juego_n.items() if n["bit"] > 0 and n["f"] and i in taxis}
        for a, bs in juego_v.items():
            for b, y in bs.items():
                if a in maestros and b in maestros:
                    vu[a][b] = y
        usados = set(vu) | {b for a in vu for b in vu[a]} | set(nuevos)
        print(f"  del juego: {len(nuevos)} maestros de vuelo de Forever ({', '.join(map(str, sorted(nuevos)))}), "
              f"{sum(len(x) for x in juego_v.values())} vuelos")
    tr = transportes(v, nodos, tramos, plant)
    if "--sin-juego" not in sys.argv:
        try:
            tr = juntar_del_juego(tr, transportes_del_juego())
        except (OSError, SystemExit, KeyError) as e:
            raise SystemExit(f"No pude leer el juego instalado ({e}): tools/casc.py (ALFA_JUEGO_RAIZ). "
                             "Sin él, --sin-juego (y la Isla Zephras se queda sin transportes).")
        abordar_y_nombrar(tr)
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
    # id<TAB>continente;x;y;facción[;clase[;N]]  (1.5.8: «N», de un pueblo neutral: neutrales())
    neu = neutrales(d["taxis"])
    for i, t in d["taxis"].items():
        campos = [str(t["c"]), r1(t["x"]), r1(t["y"]), str(t["f"])]
        if i in SOLO_CLASE or i in neu:
            campos.append(SOLO_CLASE.get(i, ""))
        if i in neu:
            campos.append("N")
        nod.append(f"{i}\t" + ";".join(campos))
    out["Nodos.lua"] = CABECERA + f'V.Agregar("esquema", "{ESQUEMA}")\n' + bloque("nodos", nod)
    vu = [f"{a}\t" + ",".join(f"{b},{y}" for b, y in sorted(d["vuelos"][a].items())) for a in sorted(d["vuelos"])]
    out["Vuelos.lua"] = CABECERA + bloque("vuelos", vu)
    # tipo;periodo;faccion;a;b[;viaje[;vuelta;ronda[;za;zb;areaA;areaB;oculto]]] (1.5.4: vuelta = segundos de b
    # a a, si no es el viaje; ronda = el camino de una nave de tres o más paradas, cuyos pares comparten
    # salidas. 1.5.5, opcionales al final: la altura donde se aborda en cada lado, el área del juego de cada
    # parada (su nombre lo da el juego) y, si Forever lo reemplazó, la ronda que lo reemplaza: viaja oculto
    # hasta que Alfa lo vea correr). Lo que falta va vacío; lo vacío del final no se escribe.
    tr = []
    for t in d["transportes"]:
        def z(v):
            return r1(v) if isinstance(v, (int, float)) else ""
        campos = [str(t["tipo"]), str(t["periodo"]), str(t["f"]), p3(t["a"]), p3(t["b"]),
                  str(t.get("viaje") or ""), str(t.get("vuelta") or "") if t.get("ronda") else "", str(t.get("ronda") or ""),
                  z(t.get("za")), z(t.get("zb")), str(t.get("areaA") or ""), str(t.get("areaB") or ""),
                  str(t.get("oculto") or "")]
        while campos and campos[-1] == "":
            campos.pop()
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
    # (1.5.8: las caminatas medidas, tools/andar.py, si ya se armaron; después de esto se vuelve a correr)
    toc = TOC + ("Andar.lua\n" if (PAQUETE / "Andar.lua").exists() else "")
    (PAQUETE / "Alfa_Viajes.toc").write_bytes(toc.encode("utf-8"))
    (PAQUETE / "LEEME.md").write_bytes(LEEME.encode("utf-8"))
    for base, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                  ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = FUENTES / base / archivo
        if origen.exists():
            (PAQUETE / nombre).write_bytes(origen.read_bytes())


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--revisar" in sys.argv:
        problemas = revisar()
        for m in problemas:
            print("VIAJES", m)
        print(f"VIAJES: {len(problemas)} maestros de vuelo o vuelos de Forever que Alfa_Viajes no tiene al día")
        return 1 if problemas else 0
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
