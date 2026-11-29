"""Arma la base de nodos propia de Recolección (1.4.7; 1.5.0: sola, sin la de GatherLite) desde VMaNGOS y CMaNGOS.

Uso (desde la raíz; antes: python -I tools/fuentes.py):
  python -I tools/nodos.py                         arma los dos archivos y la nota
  python -I tools/nodos.py --vieja <Base.lua> --catalogo-viejo <Catalogo.lua>
                                                   además mide cuánto de una base vieja cubre la nueva

Sale:
  src/Alfa_Recoleccion/BaseIndice.lua        lo chico, que carga al entrar: qué id es qué recurso, su
                                             nivel, el objeto que da, cuántos puntos hay por zona, lo
                                             que se espera ver vivo (C56) y lo que un nodo común trae
                                             de un raro (la plata en el estaño)
  src/Alfa_Recoleccion_Nodos/BaseAlfa.lua    los puntos (paquete a pedido, O60: se carga la primera
                                             vez que el mapa, el minimapa o una ruta los piden)
  docs/notas-1.5.0/nodos.md                  qué trae y, con --vieja, la cobertura

De dónde sale cada cosa:
  - La lista de recursos (RECURSOS, abajo) la escribió Alfa a mano, con lo que se sabe
    del juego: el id del objeto de cada filón, hierba, cofre o banco de peces y el
    nivel de oficio que pide. Nada de un sitio web ni de otro addon.
  - Los lugares: `gameobject` de las dos bases; los puntos de id 0 (que el servidor llena
    con uno de varios recursos) por `gameobject_spawn_entry` y, en CMaNGOS, por sus grupos
    (`spawn_group` de objetos, `spawn_group_spawn`, `spawn_group_entry`). VMaNGOS
    (GPL-2.0 o posterior; lo de la 1.12) primero; de CMaNGOS Classic-DB (GPL-3.0) solo
    los puntos que no estén ya a menos de JUNTAR yardas. Ningún punto repetido (O61).
  - Lo probable (C56): `pool_gameobject`, `pool_template` y `pool_pool` de VMaNGOS y los
    grupos de CMaNGOS dicen con qué probabilidad un punto es ESE recurso cuando está vivo
    (un punto de estaño puede salir plata). Por zona, la suma de esas probabilidades.
  - El objeto de cada recurso: el que más sale de su botín (`gameobject_loot_template`).
  - Las variantes de un recurso (el mismo filón con otro id) se encuentran en
    `gameobject_template`: mismo tipo (3 = recurso o cofre, 25 = banco de peces), la
    misma cerradura (data0) y el mismo botín (data1). Los cofres no se expanden (la
    cerradura de cofre la comparten barriles y cajas).
  - Del mundo al mapa con las mismas cuentas de tools/datos.py (`marcos`, `a_mapa`).

Regla (docs/LEGAL.md): solo números (ids, lugares y probabilidades). Ningún nombre ni texto
de Blizzard (los nombres los escribe el catálogo de Alfa y los da el juego).
"""
from __future__ import annotations

import math
import pathlib
import re
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import datos  # noqa: E402  (las bases, los marcos y del mundo al mapa)

INDICE = RAIZ / "src" / "Alfa_Recoleccion" / "BaseIndice.lua"
PAQUETE = RAIZ / "src" / "Alfa_Recoleccion_Nodos"
SALIDA = PAQUETE / "BaseAlfa.lua"
NOTAS = RAIZ / "docs" / "notas-1.5.0" / "nodos.md"
JUNTAR = 5.0       # yardas: dos puntos más cerca que esto (del mismo recurso) son uno
CUBRE = 40.0       # yardas: un punto viejo está cubierto si hay uno nuevo del mismo recurso así de cerca

# ---------------------------------------------------------------------------
# La lista de Alfa: (clave, tipo, nivel de oficio, ids del juego). La clave es la
# de Alfa_Recoleccion/Catalogo.lua (ahí están los nombres); las variantes de cada
# id (mismo tipo, cerradura y botín) se le suman solas.
# ---------------------------------------------------------------------------
MIN, HIE, TES, PES = "mineria", "hierbas", "tesoros", "pesca"
RECURSOS = [
    # Minería
    ("copper_vein", MIN, 1, [1731, 2055, 3763]),
    ("tin_vein", MIN, 65, [1732, 2054, 3764]),
    ("incendicite_mineral_vein", MIN, 65, [1610]),
    ("silver_vein", MIN, 75, [1733, 73940]),
    ("lesser_bloodstone_deposit", MIN, 75, [2653]),
    ("iron_deposit", MIN, 125, [1735]),
    ("indurium_mineral_vein", MIN, 150, [19903]),
    ("gold_vein", MIN, 155, [1734, 73941]),
    ("mithril_deposit", MIN, 175, [2040, 123310]),
    ("truesilver_deposit", MIN, 230, [2047, 123309]),
    ("dark_iron_deposit", MIN, 230, [165658]),
    ("small_thorium_vein", MIN, 245, [324, 123848]),
    ("hakkari_thorium_vein", MIN, 250, [180215]),
    ("rich_thorium_vein", MIN, 275, [175404, 177388]),
    ("small_obsidian_chunk", MIN, 305, [181068]),
    ("large_obsidian_chunk", MIN, 305, [181069]),
    # Hierbas
    ("peacebloom", HIE, 1, [1618]),
    ("silverleaf", HIE, 1, [1617]),
    ("earthroot", HIE, 15, [1619]),
    ("mageroyal", HIE, 50, [1620]),
    ("briarthorn", HIE, 70, [1621]),
    ("stranglekelp", HIE, 85, [2045]),
    ("bruiseweed", HIE, 100, [1622]),
    ("wild_steelbloom", HIE, 115, [1623]),
    ("grave_moss", HIE, 120, [1628]),
    ("kingsblood", HIE, 125, [1624]),
    ("liferoot", HIE, 150, [2041]),
    ("fadeleaf", HIE, 160, [2042]),
    ("goldthorn", HIE, 170, [2046]),
    ("khadgars_whisker", HIE, 185, [2043]),
    ("wintersbite", HIE, 195, [2044]),
    ("firebloom", HIE, 205, [2866]),
    ("purple_lotus", HIE, 210, [142140]),
    ("arthas_tears", HIE, 220, [142141]),
    ("sungrass", HIE, 230, [142142]),
    ("blindweed", HIE, 235, [142143]),
    ("ghost_mushroom", HIE, 245, [142144]),
    ("gromsblood", HIE, 250, [142145]),
    ("golden_sansam", HIE, 260, [176583]),
    ("dreamfoil", HIE, 270, [176584]),
    ("mountain_silversage", HIE, 280, [176586]),
    ("plaguebloom", HIE, 285, [176587]),
    ("icecap", HIE, 290, [176588]),
    ("black_lotus", HIE, 300, [176589]),
    # Tesoros (sin nivel de oficio: los abre cualquiera o con Abrir cerraduras)
    ("battered_chest", TES, 0, [2843, 2849, 106318, 106319]),
    ("solid_chest", TES, 0, [2850, 4149, 153453, 153454]),
    ("large_battered_chest", TES, 0, [75293]),
    ("large_solid_chest", TES, 0, [74448, 75298, 75299, 75300, 153464]),
    ("large_mithril_bound_chest", TES, 0, [131978]),
    ("alliance_strongbox", TES, 0, [3714]),
    ("battered_footlocker", TES, 0, [179486, 179488, 179490]),
    ("waterlogged_footlocker", TES, 0, [179487, 179489, 179491]),
    ("dented_footlocker", TES, 0, [179492, 179494, 179496]),
    ("mossy_footlocker", TES, 0, [179493, 179495, 179497]),
    ("scarlet_footlocker", TES, 0, [179498]),
    ("giant_clam", TES, 0, [2744]),
    ("ungoro_dirt_pile", TES, 0, [157936]),
    # Bancos de peces
    ("fish_pool_debris", PES, 1, [180655]),
    ("fish_pool_sagefish", PES, 1, [180656]),
    ("fish_pool_wreckage", PES, 1, [180685, 180751, 180901]),
    ("fish_pool_oily_blackmouth", PES, 1, [180750, 180682, 180900]),
]
TIPOS_JUEGO = {MIN: 3, HIE: 3, TES: 3, PES: 25}
# Los raros que salen en el lugar de un nodo común (Llevar.lua, Ll.EN_LUGAR): la
# probabilidad sale de los grupos de las bases (C56).
EN_LUGAR = {"silver_vein": ("tin_vein", "copper_vein"), "gold_vein": ("iron_deposit",),
            "truesilver_deposit": ("mithril_deposit",)}


# ---------------------------------------------------------------------------
# Leer las bases
# ---------------------------------------------------------------------------

def tablas(c) -> set:
    return {x[0] for x in c.execute("select name from sqlite_master where type = 'table'")}


def variantes(gt: dict) -> tuple[dict, list]:
    """id del juego -> clave; con las variantes (mismo tipo, cerradura y botín). Y avisos."""
    por_firma = defaultdict(list)
    por_nombre = defaultdict(list)  # (tipo, nombre de la plantilla): solo para hallar variantes; no se guarda
    for e, r in gt.items():
        if r.get("type") in (3, 25):
            por_firma[(r["type"], r.get("data0") or 0, r.get("data1") or 0)].append(e)
            if r.get("name"):
                por_nombre[(r["type"], r["name"])].append(e)
    clave_de, avisos = {}, []
    for clave, tipo, _, ids in RECURSOS:
        for i in ids:
            r = gt.get(i)
            if not r:
                avisos.append(f"{i} ({clave}) no está en la base")
                continue
            if r.get("type") != TIPOS_JUEGO[tipo]:
                avisos.append(f"{i} ({clave}) es de tipo {r.get('type')}, no {TIPOS_JUEGO[tipo]}")
                continue
            clave_de.setdefault(i, clave)
            if tipo == TES:
                continue
            for e in por_firma[(r["type"], r.get("data0") or 0, r.get("data1") or 0)]:
                clave_de.setdefault(e, clave)
            # 1.5.0: la misma plantilla con otro botín (la flor de plaga de Frondavil, otra veta
            # del mismo filón): mismo tipo y el mismo nombre en la base.
            for e in por_nombre.get((r["type"], r.get("name")), ()):
                clave_de.setdefault(e, clave)
    return clave_de, avisos


def reparto(miembros: list, tope: int) -> dict:
    """Una lista [(clave, chance)] de un grupo «uno de estos» -> {clave: probabilidad de estar vivo}.
    Chance 0 = se reparte lo que dejan los que dicen su chance; con un tope de N vivos a la vez,
    cada uno vale N veces más (hasta 1)."""
    if not miembros:
        return {}
    fijos = sum(ch for _, ch in miembros if ch > 0)
    ceros = [k for k, ch in miembros if ch <= 0]
    resto = max(0.0, 100.0 - fijos) / len(ceros) if ceros else 0.0
    out = {}
    for k, ch in miembros:
        p = (ch if ch > 0 else resto) / 100.0
        out[k] = min(1.0, p * tope) if (tope or 0) > 0 else (min(1.0, p) if fijos > 0 else 1.0)
    return out


def probabilidades_vmangos(c) -> dict:
    """guid -> probabilidad de que ese punto esté vivo (pool_gameobject, pool_template, pool_pool)."""
    if "pool_gameobject" not in tablas(c):
        return {}
    topes = {r["entry"]: r["max_limit"] or 0 for r in datos.filas(c, "pool_template")}
    madre = {}
    for r in datos.filas(c, "pool_pool"):
        madre[r["pool_id"]] = (r["mother_pool"], r["chance"] or 0.0)
    por_pool = defaultdict(list)
    for r in datos.filas(c, "pool_gameobject"):
        por_pool[r["pool_entry"]].append((r["guid"], r["chance"] or 0.0))
    hijas = defaultdict(list)
    for hija, (m, ch) in madre.items():
        hijas[m].append((hija, ch))

    def de_madre(pool, vistos=()):
        if pool not in madre or pool in vistos:
            return 1.0
        m, _ = madre[pool]
        p = reparto(hijas[m], topes.get(m, 0)).get(pool, 1.0)
        return p * de_madre(m, vistos + (pool,))

    out = {}
    for pool, miembros in por_pool.items():
        pm = de_madre(pool)
        for g, p in reparto(miembros, topes.get(pool, 0)).items():
            out[g] = p * pm
    return out


def grupos_cmangos(c) -> tuple[dict, dict]:
    """De los grupos de objetos de CMaNGOS: guid -> [(entry, prob)] para los puntos de id 0, y
    guid -> probabilidad de estar vivo."""
    if "spawn_group" not in tablas(c):
        return {}, {}
    grupos = {r["id"]: r for r in datos.filas(c, "spawn_group") if r["type"] == 1}
    entradas = defaultdict(list)
    for r in datos.filas(c, "spawn_group_entry"):
        if r["id"] in grupos:
            entradas[r["id"]].append((r["entry"], r["chance"] or 0.0))
    puntos = defaultdict(list)
    for r in datos.filas(c, "spawn_group_spawn"):
        if r["id"] in grupos:
            puntos[r["id"]].append(r["guid"])
    entry_de, vivo = {}, {}
    for gid, guids in puntos.items():
        e = entradas.get(gid, [])
        reparte = reparto(e, 1) if e else {}
        tope = grupos[gid]["maxcount"] or 0
        pv = min(1.0, tope / len(guids)) if tope > 0 and guids else 1.0
        for g in guids:
            if reparte:
                entry_de[g] = list(reparte.items())
            vivo[g] = pv
    return entry_de, vivo


def lugares(c, ids: set) -> tuple[dict, dict]:
    """id -> [(mapa, x, y, prob)] de una base. Y cuentas para la nota."""
    out = defaultdict(list)
    t = tablas(c)
    prob = probabilidades_vmangos(c)
    grupo_entry, grupo_vivo = grupos_cmangos(c)
    por_guid = defaultdict(list)
    if "gameobject_spawn_entry" in t:
        for r in datos.filas(c, "gameobject_spawn_entry"):
            por_guid[r["guid"]].append(r["entry"])
    cuenta = {"agrupados": 0, "spawn_entry": 0, "grupos": 0}
    for r in datos.filas(c, "gameobject"):
        i = r.get("id") or 0
        g = r["guid"]
        if i > 0:
            cuales = [(i, 1.0)]
        elif por_guid.get(g):
            lista = por_guid[g]
            cuales = [(e, 1.0 / len(lista)) for e in lista]
        else:
            cuales = grupo_entry.get(g, [])
        cuales = [(e, p) for e, p in cuales if e in ids]
        if not cuales:
            continue
        if i <= 0:
            cuenta["spawn_entry" if por_guid.get(g) else "grupos"] += 1
        vivo = prob.get(g, grupo_vivo.get(g, 1.0))
        if g in prob or g in grupo_vivo:
            cuenta["agrupados"] += 1
        for e, p in cuales:
            out[e].append((r["map"], float(r["position_x"]), float(r["position_y"]), round(p * vivo, 3)))
    return out, cuenta


def sin_repetidos(puntos: dict, clave_de: dict, previos: dict | None = None) -> tuple[dict, int]:
    """Junta los puntos del mismo recurso a menos de JUNTAR yardas (dentro de una base y entre las
    dos; la probabilidad que queda es la mayor). -> id -> [(mapa, x, y, p)], cuántos entraron."""
    previos = previos or {}
    rej = {}
    out = defaultdict(list)
    for e, pts in previos.items():
        for p in pts:
            out[e].append(list(p))
            rej.setdefault((clave_de[e], p[0], int(p[1] // JUNTAR), int(p[2] // JUNTAR)), []).append(out[e][-1])
    nuevos = 0
    for e, pts in puntos.items():
        k0 = clave_de[e]
        for m, x, y, pr in pts:
            cx, cy = int(x // JUNTAR), int(y // JUNTAR)
            igual = None
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    for q in rej.get((k0, m, cx + dx, cy + dy), ()):
                        if math.hypot(x - q[1], y - q[2]) < JUNTAR:
                            igual = q
                            break
                    if igual:
                        break
                if igual:
                    break
            if igual:
                igual[3] = max(igual[3], pr)
                continue
            p = [m, x, y, pr]
            out[e].append(p)
            rej.setdefault((k0, m, cx, cy), []).append(p)
            nuevos += 1
    return {e: [tuple(p) for p in v] for e, v in out.items()}, nuevos


def objetos(c, gt: dict, clave_de: dict) -> dict:
    """clave -> el objeto que más sale de su botín (para el ícono y «Llévame a Mena de cobre»)."""
    if "gameobject_loot_template" not in tablas(c):
        return {}
    botin = defaultdict(list)
    for r in datos.filas(c, "gameobject_loot_template"):
        if (r.get("mincountorref") or 0) > 0 and r["item"] > 0:
            botin[r["entry"]].append((r["chanceorquestchance"] or 0.0, r["item"]))
    # Solo el id principal de cada recurso (las variantes de una mazmorra traen otro botín), y
    # nada para los cofres (dan de todo: su ícono es el cofre de Alfa).
    por_clave = defaultdict(lambda: defaultdict(float))
    for clave, tipo, _, ids in RECURSOS:
        if tipo == TES:
            continue
        r = gt.get(ids[0])
        for ch, item in botin.get(r and r.get("data1") or -1, []):
            por_clave[clave][item] += ch if ch > 0 else 50.0
    out = {clave: max(v.items(), key=lambda x: (x[1], -x[0]))[0] for clave, v in por_clave.items() if v}
    out.update(OBJETO_A_MANO)
    return out


# Donde el botín de la base va por referencias (no dice la hierba directo), la escribió Alfa.
OBJETO_A_MANO = {"purple_lotus": 8831, "sungrass": 8838, "blindweed": 8839, "golden_sansam": 13464,
                 "dreamfoil": 13463, "mountain_silversage": 13465}


def al_mapa(fr: dict, puntos: dict) -> tuple[dict, dict, int]:
    """id -> {uiMapID: [x, y, ...]} de 0 a 1 (3 decimales, sin repetidos); id -> {uiMapID: suma
    de probabilidades}; cuántos quedaron fuera."""
    out, prob, fuera = {}, {}, 0
    for e, pts in puntos.items():
        por_mapa = defaultdict(list)
        suma = defaultdict(float)
        vistos = set()
        for m, x, y, pr in pts:
            p = datos.a_mapa(fr, m, x, y)
            if not p:
                fuera += 1
                continue
            ui, px, py = p
            k = (ui, round(px / 100, 3), round(py / 100, 3))
            if k in vistos:
                continue
            vistos.add(k)
            por_mapa[ui] += [k[1], k[2]]
            suma[ui] += pr
        if por_mapa:
            out[e] = dict(por_mapa)
            prob[e] = dict(suma)
    return out, prob, fuera


def en_lugar(puntos: dict, clave_de: dict) -> dict:
    """raro -> {común: probabilidad de que un punto del común sea el raro} (C56): en los puntos donde
    están los dos (los grupos «uno de estos» los ponen en el mismo lugar), la probabilidad del raro
    sobre la del común más la suya."""
    por_lugar = defaultdict(lambda: defaultdict(float))
    for e, pts in puntos.items():
        k = clave_de[e]
        for m, x, y, p in pts:
            por_lugar[(m, round(x / JUNTAR), round(y / JUNTAR))][k] = max(por_lugar[(m, round(x / JUNTAR), round(y / JUNTAR))][k], p)
    out = {}
    for raro, comunes in EN_LUGAR.items():
        for comun in comunes:
            num = den = 0.0
            for lugar in por_lugar.values():
                if comun in lugar:
                    pc, pr = lugar[comun], lugar.get(raro, 0.0)
                    num += pr
                    den += pc + pr
            if den > 0:
                out.setdefault(raro, {})[comun] = round(num / den, 3)
    return out


# Oficios de recolección: su línea de habilidad (lo que pide aprender del instructor el rango siguiente).
OFICIO_DE_HABILIDAD = {186: MIN, 182: HIE, 356: PES}
BANCO = 256  # npc_flags: banquero


def servicios(v) -> dict:
    """Los bancos y los instructores de los tres oficios (1.5.0: «Llévame al banco», «el instructor
    más cercano» sin el motor). -> {"banco" | tipo: [(continente, x, y, lado)]}; lado 1 Alianza,
    2 Horda, 3 los dos (de faction_template: no es hostil a ese lado)."""
    if not v:
        return {}
    ft = {r["id"]: r for r in datos.filas(v, "faction_template")}
    ct = datos.plantillas(v, "creature_template")
    oficio = defaultdict(set)
    for r in datos.filas(v, "npc_trainer"):
        o = OFICIO_DE_HABILIDAD.get(r.get("reqskill") or 0)
        if o:
            oficio[r["entry"]].add(o)

    def lado(faccion):
        f = ft.get(faccion)
        if not f:
            return 3
        hostil = (f.get("hostile_mask") or 0)
        a = not (hostil & 2)
        h = not (hostil & 4)
        return (1 if a else 0) + (2 if h else 0)

    out = defaultdict(list)
    for r in datos.filas(v, "creature"):
        t = ct.get(r.get("id"))
        if not t:
            continue
        que = set(oficio.get(t["entry"], ()))
        if (t.get("npc_flags") or 0) & BANCO:
            que.add("banco")
        if not que:
            continue
        ld = lado(t.get("faction") or 0)
        if ld == 0:
            continue
        p = (r["map"], round(float(r["position_x"])), round(float(r["position_y"])), ld)
        for q in que:
            if p not in out[q]:
                out[q].append(p)
    return {k: sorted(v_) for k, v_ in out.items()}


# ---------------------------------------------------------------------------
# Escribir
# ---------------------------------------------------------------------------

def num(v: float) -> str:
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return s if s not in ("-0", "") else "0"


ENCABEZADO = [
    "-- Armada por tools/nodos.py; no se edita a mano. Los lugares salen de dos bases",
    "-- libres de servidores: VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB",
    "-- (GPL-3.0); sus licencias van al lado (LICENSE-VMaNGOS.txt, LICENSE-CMaNGOS.md,",
    "-- COPYRIGHT-CMaNGOS.md). La lista de recursos (qué id es qué filón, hierba,",
    "-- cofre o banco y su nivel) la escribió Alfa. Solo números: los nombres los da",
    "-- el juego y el catálogo de Alfa (Catalogo.lua).",
]


def escribir(base: dict, prob: dict, clave_de: dict, items: dict, lugar: dict, serv: dict) -> int:
    # Lo chico (carga al entrar).
    L = ["-- Alfa - Recolección: el índice de la base de nodos propia (1.5.0).", "--"] + ENCABEZADO + [
        "--",
        "--   M.RECURSO_ALFA[id] = clave del catálogo        M.NIVEL_ALFA[clave] = nivel de oficio",
        "--   M.OBJETO_ALFA[clave] = el objeto que más da     M.ZONAS_ALFA[id][uiMapID] = puntos",
        "--   M.ESPERADO_ALFA[clave][uiMapID] = cuántos se esperan vivos (C56: la suma de la",
        "--       probabilidad de cada punto; sin grupos, cada punto vale 1)",
        "--   M.EN_LUGAR_ALFA[raro][común] = probabilidad de que un punto del común sea el raro",
        "--   M.SERVICIOS_ALFA[banco | mineria | hierbas | pesca] = \"c,x,y,lado;...\" (bancos e",
        "--       instructores; yardas del mundo; lado 1 Alianza, 2 Horda, 3 los dos)",
        "-- Los puntos van aparte, en Alfa_Recoleccion_Nodos (a pedido).",
        "local _, M = ...",
        "M.RECURSO_ALFA = {"]
    # Los ids con puntos y los de la lista de Alfa (para reconocerlos aunque la base no traiga dónde).
    ids = set(base) | {i for _, _, _, lista in RECURSOS for i in lista if i in clave_de}
    for e in sorted(ids):
        L.append(f'\t[{e}] = "{clave_de[e]}",')
    L.append("}")
    L.append("M.NIVEL_ALFA = {")
    for clave, _, nivel, _ in RECURSOS:
        L.append(f"\t{clave} = {nivel},")
    L.append("}")
    L.append("M.OBJETO_ALFA = {")
    for clave in sorted(items):
        L.append(f"\t{clave} = {items[clave]},")
    L.append("}")
    L.append("M.ZONAS_ALFA = {")
    for e in sorted(base):
        L.append(f"\t[{e}] = {{ " + ", ".join(f"[{ui}] = {len(base[e][ui]) // 2}" for ui in sorted(base[e])) + " },")
    L.append("}")
    esperado = defaultdict(lambda: defaultdict(float))
    for e, por in prob.items():
        for ui, s in por.items():
            esperado[clave_de[e]][ui] += s
    L.append("M.ESPERADO_ALFA = {")
    for clave in sorted(esperado):
        L.append(f"\t{clave} = {{ " + ", ".join(f"[{ui}] = {num(round(s, 1))}" for ui, s in sorted(esperado[clave].items())) + " },")
    L.append("}")
    L.append("M.EN_LUGAR_ALFA = {")
    for raro in sorted(lugar):
        L.append(f"\t{raro} = {{ " + ", ".join(f"{k} = {num(p)}" for k, p in sorted(lugar[raro].items())) + " },")
    L.append("}")
    L.append("M.SERVICIOS_ALFA = {")
    for k in sorted(serv):
        L.append(f'\t{k} = "' + ";".join(f"{c},{x},{y},{ld}" for c, x, y, ld in serv[k]) + '",')
    L.append("}")
    INDICE.write_bytes(("\n".join(L) + "\n").encode("utf-8"))

    # Los puntos (a pedido).
    PAQUETE.mkdir(parents=True, exist_ok=True)
    L = ["-- Alfa - Recolección: los puntos de la base de nodos propia (1.4.7; 1.5.0 a pedido).", "--"] + ENCABEZADO + [
        "--",
        "--   [id][uiMapID] = \"x,y,x,y,...\" (de 0 a 1 en el mapa de la zona)",
        "-- Se carga la primera vez que hace falta (Alfa_Recoleccion/Nodos.lua, R.CargarBase).",
        "local R = AlfaRecoleccion and AlfaRecoleccion._PonerBase",
        "if type(R) ~= \"function\" then return end",
        "R({"]
    total = 0
    for e in sorted(base):
        L.append(f"\t[{e}] = {{")
        for ui in sorted(base[e]):
            v = base[e][ui]
            total += len(v) // 2
            L.append(f'\t\t[{ui}] = "' + ",".join(num(x) for x in v) + '",')
        L.append("\t},")
    L.append("})")
    SALIDA.write_bytes(("\n".join(L) + "\n").encode("utf-8"))
    toc = ("## Interface: 16001\n"
           "## Title: |cff8be04eAlfa|r - Recolección (nodos)\n"
           "## Notes: Los lugares de los nodos de Recolección (se cargan cuando hacen falta).\n"
           "## Author: toxic3000 - La Jauria\n"
           "## Version: dev\n"
           "## X-License: GPL-3.0-only\n"
           "## Dependencies: Alfa_Recoleccion\n"
           "## LoadOnDemand: 1\n"
           "## Category: Alfa\n\n"
           "BaseAlfa.lua\n")
    (PAQUETE / "Alfa_Recoleccion_Nodos.toc").write_bytes(toc.encode("utf-8"))
    leeme = ("# Alfa_Recoleccion_Nodos\n\n"
             "Los lugares de la base de nodos propia de Alfa - Recolección (1.5.0: a pedido). Los arma\n"
             "`python -I tools/nodos.py` desde dos bases libres de servidores; no se edita a mano.\n"
             "Alfa_Recoleccion la carga la primera vez que el mapa, el minimapa o una ruta la piden\n"
             "(nunca en combate).\n\n"
             "- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt\n"
             "- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md\n\n"
             "Solo números (ids y lugares). Ningún texto de Blizzard ni datos de otros addons o de webs.\n"
             "World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están afiliadas a Blizzard.\n")
    (PAQUETE / "LEEME.md").write_bytes(leeme.encode("utf-8"))
    # Las licencias de las dos bases viajan al lado (como en Alfa_Datos), en los dos paquetes.
    for base_, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                   ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = datos.FUENTES / base_ / archivo
        if origen.exists():
            for destino in (INDICE.parent, PAQUETE):
                (destino / nombre).write_bytes(origen.read_bytes())
    return total


# ---------------------------------------------------------------------------
# Comparar con una base vieja (la de GatherLite, que se fue en la 1.5.0)
# ---------------------------------------------------------------------------

def leer_vieja(ruta: pathlib.Path) -> dict:
    """id -> {uiMapID: [x, y, ...]} de una base en formato Lua, sin compactar."""
    out, cur = {}, None
    texto = ruta.read_text(encoding="utf-8")
    for m in re.finditer(r"^    \[(\d+)\] = \{|^        \[(\d+)\] = \{([^}]*)\}", texto, re.M):
        if m.group(1):
            cur = out.setdefault(int(m.group(1)), {})
        elif cur is not None:
            cur[int(m.group(2))] = [float(x) for x in re.findall(r"-?[0-9.]+", m.group(3))]
    return out


def catalogo_viejo(ruta: pathlib.Path) -> dict:
    """id -> (clave, tipo) de un catálogo viejo con R("tipo", "clave", { ids })."""
    out = {}
    for m in re.finditer(r'R\("(\w+)", "(\w+)", \{([^}]*)\}', ruta.read_text(encoding="utf-8")):
        for i in re.findall(r"\d+", m.group(3)):
            out.setdefault(int(i), (m.group(2), m.group(1)))
    return out


def comparar(vieja: dict, cat: dict, nueva: dict, clave_de: dict, fr: dict, mundo: dict) -> tuple[str, float]:
    """Cobertura de una base vieja: el mismo recurso a <= CUBRE yd en el mundo (mismo continente)."""
    tipo_de = {clave: tipo for clave, tipo, _, _ in RECURSOS}
    rej = defaultdict(list)
    for e, pts in mundo.items():
        for m, x, y, _ in pts:
            rej[(clave_de[e], m, int(x // CUBRE), int(y // CUBRE))].append((x, y))

    def cerca(clave, c, x, y):
        cx, cy = int(x // CUBRE), int(y // CUBRE)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for a, b in rej.get((clave, c, cx + dx, cy + dy), ()):
                    if math.hypot(x - a, y - b) <= CUBRE:
                        return True
        return False

    por_tipo = defaultdict(lambda: [0, 0])
    por_zona = defaultdict(lambda: [0, 0])
    total = cubiertos = sin_marco = sin_clave = medibles = 0
    solo_forever = 0
    for e, por in vieja.items():
        c = cat.get(e)
        if not c:
            sin_clave += sum(len(v) // 2 for v in por.values())
            continue
        clave = c[0]
        tipo_de.setdefault(clave, c[1])
        nuestro = clave in {k for k, *_ in RECURSOS}
        for ui, v in por.items():
            f = fr.get(ui)
            ancho = (f["left"] - f["right"]) if f else 0
            alto = (f["top"] - f["bottom"]) if f else 0
            for x, y in zip(v[0::2], v[1::2]):
                total += 1
                ok = False
                if not nuestro:
                    solo_forever += 1
                elif f and ancho > 0 and alto > 0:
                    medibles += 1
                    ok = cerca(clave, int(f["c"]), f["top"] - y * alto, f["left"] - x * ancho)
                else:
                    sin_marco += 1
                cubiertos += ok
                por_tipo[tipo_de.get(clave, "?")][0] += 1
                por_tipo[tipo_de.get(clave, "?")][1] += ok
                por_zona[ui][0] += 1
                por_zona[ui][1] += ok
    pct = 100 * cubiertos / total if total else 0.0
    pct_m = 100 * cubiertos / medibles if medibles else 0.0
    L = [f"- Puntos de la base vieja: {total} (más {sin_clave} de ids que su catálogo no conoce).",
         f"- Cubiertos por la nueva (el mismo recurso a <= {CUBRE:.0f} yd en el mundo): **{cubiertos} ({pct:.1f} %)**.",
         f"- Sin contar lo que no se puede medir ({sin_marco} en zonas sin marco conocido) ni los recursos que solo "
         f"tiene Forever ({solo_forever}: no están en las bases; Alfa los aprende al recolectarlos): "
         f"**{cubiertos} de {medibles} ({pct_m:.1f} %)**.",
         "", "| Tipo | Puntos viejos | Cubiertos |", "|---|---:|---:|"]
    for t, (a, b) in sorted(por_tipo.items()):
        L.append(f"| {t} | {a} | {b} ({100 * b / a:.1f} %) |" if a else f"| {t} | 0 | — |")
    L += ["", "Zonas (uiMapID) de menos a más cubiertas:", "", "| Zona | Puntos viejos | Cubiertos |", "|---|---:|---:|"]
    for ui, (a, b) in sorted(por_zona.items(), key=lambda x: (x[1][1] / max(1, x[1][0]), x[0])):
        L.append(f"| {ui} | {a} | {b} ({100 * b / a:.1f} %) |")
    return "\n".join(L), pct_m


# ---------------------------------------------------------------------------

def argumento(nombre: str) -> pathlib.Path | None:
    if nombre in sys.argv:
        i = sys.argv.index(nombre)
        if i + 1 < len(sys.argv):
            return pathlib.Path(sys.argv[i + 1])
    return None


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    v, cm = datos.abrir("vmangos"), datos.abrir("cmangos")
    if not v and not cm:
        print("Faltan las bases: corre antes  python -I tools/fuentes.py")
        return 1
    clave_de, avisos, resumen, items = {}, [], [], {}
    puntos = {}
    for nombre, c in (("VMaNGOS", v), ("CMaNGOS", cm)):
        if not c:
            continue
        gt = datos.plantillas(c, "gameobject_template")
        cd, av = variantes(gt)
        avisos += [f"{nombre}: {a}" for a in av]
        for e, k in cd.items():
            clave_de.setdefault(e, k)
        for k, it in objetos(c, gt, cd).items():
            items.setdefault(k, it)
        pts, cuenta = lugares(c, set(cd))
        n = sum(len(p) for p in pts.values())
        puntos, extra = sin_repetidos(pts, clave_de, puntos)
        resumen.append(f"| {nombre} | {len(cd)} | {n} | {extra} | {cuenta['agrupados']} | {cuenta['spawn_entry']} | {cuenta['grupos']} |")
    fr = datos.marcos()
    base, prob, fuera = al_mapa(fr, puntos)
    lugar = en_lugar(puntos, clave_de)
    serv = servicios(v)
    total = escribir(base, prob, clave_de, items, lugar, serv)
    print(f"NODOS: {len(base)} ids, {total} puntos -> {SALIDA.relative_to(RAIZ).as_posix()} ({SALIDA.stat().st_size // 1024} KB), "
          f"índice {INDICE.stat().st_size // 1024} KB; fuera de mapa {fuera}")
    for a in avisos:
        print("AVISO:", a)
    origen = "tools/mapas.json (medidos por Alfa)" if (RAIZ / "tools" / "mapas.json").exists() else \
        "los marcos de mapa que trae tools/datos.py (provisional, hasta medirlos con /alfa mapas)"
    cuerpo = ("# Nodos propios de Recolección (1.5.0)\n\n"
              "Lo escribe `python -I tools/nodos.py`; no se edita a mano.\n\n"
              f"Base: `src/Alfa_Recoleccion_Nodos/BaseAlfa.lua` (a pedido) con su índice "
              f"`src/Alfa_Recoleccion/BaseIndice.lua`: {len(base)} ids, {total} puntos, {len(RECURSOS)} recursos en "
              f"la lista de Alfa. Del mundo al mapa con {origen}; {fuera} puntos quedaron fuera de todo mapa "
              "conocido (mazmorras o zonas sin marco).\n\n"
              "| Base | Ids (con variantes) | Puntos | Añadidos | En grupo «uno de estos» | De id 0 (spawn_entry) | De id 0 (grupos) |\n"
              "|---|---:|---:|---:|---:|---:|---:|\n" + "\n".join(resumen) + "\n\n"
              "Lo que un nodo común trae de un raro (C56): " +
              ", ".join(f"{r} en {k} {p * 100:.0f} %" for r, d in sorted(lugar.items()) for k, p in sorted(d.items())) + ".\n")
    vieja, cat_v = argumento("--vieja"), argumento("--catalogo-viejo")
    if vieja and cat_v and vieja.exists() and cat_v.exists():
        texto, pct = comparar(leer_vieja(vieja), catalogo_viejo(cat_v), base, clave_de, fr, puntos)
        cuerpo += "\n## Cobertura de la base vieja (GatherLite, hasta la 1.4.9)\n\n" + texto + "\n"
        print(f"COBERTURA: {pct:.1f} % de lo medible")
    if avisos:
        cuerpo += "\nAvisos de la lista:\n\n" + "\n".join(f"- {a}" for a in avisos) + "\n"
    NOTAS.parent.mkdir(parents=True, exist_ok=True)
    NOTAS.write_bytes(cuerpo.encode("utf-8"))
    print("->", NOTAS.relative_to(RAIZ).as_posix())
    return 0


if __name__ == "__main__":
    sys.exit(main())
