"""Arma los datos propios de Alfa (misiones, PNJ, objetos del mundo y objetos) desde
las bases libres de servidores, y los compara con lo que hoy trae Polestar.

Fase 2 de docs/PLAN-SIN-POLESTAR.md (1.4.6). Antes: `python -I tools/fuentes.py`.

Uso:
  python -I tools/datos.py               arma fuentes/datos/ y escribe la comparación
  python -I tools/datos.py --sin-comparar  solo arma
  python -I tools/datos.py --mapas         1.5.8: solo compara tools/mapas.json con el juego instalado (UiMapAssignment)
  python -I tools/datos.py --bandos        1.8.1: solo escribe de quién es cada zona (y sus pueblos neutrales) en
                                           src/Alfa_Nucleo/DatosPropios.lua, del juego instalado

Sale:
  fuentes/datos/alfa_datos.json   todo junto (para herramientas)
  src/Alfa_Datos/                el paquete que viaja con Alfa (se carga al pedirlo; AlfaDatos en el juego)
  docs/notas-1.4.6/datos.md       la comparación contra Polestar (se sube)

Regla (docs/LEGAL.md): de las bases se toman solo números, lugares y relaciones.
Nunca textos de Blizzard (títulos, descripciones, nombres): el juego los da.
La comparación lee los nombres de Polestar solo para que el informe se entienda.

Fuente principal VMaNGOS (con su `patch`: se toma la fila más nueva hasta la 1.12,
patch 10); lo que no tenga, de CMaNGOS.

1.4.7:
  - R15: los puntos de id 0 de CMaNGOS (creature_spawn_entry / gameobject_spawn_entry)
    van a cada id que el servidor puede poner ahí; `revisar(d)` no deja escribir el
    paquete con ids <= 0, lugares vacíos o % fuera de 0-100 (y cuenta los objetivos,
    quién da/recibe y fuentes que apuntan a ids que no existen).
  - C15/C16: las fuentes de cada objeto cuentan los grupos de botín (los de 0 % se
    reparten lo que queda) y las referencias que se tiran `maxcount` veces: 1-(1-p)^n.
  - Si existe tools/aprendido.json (lo escribe tools/aprende.py con lo que
    Alfa aprendió en Forever; formato en docs/notas-1.4.7/b.md), se suma: las bases
    mandan y lo aprendido llena lo que ellas no tienen.

1.4.8:
  - C17: «antes» como lo lee el servidor: NextQuestId < 0 = la siguiente se toma con esta
    en el diario («activa_antes»); ExclusiveGroup > 0 con NextQuestId = basta una del
    grupo («antes_una», campo 16, grupos con «/»); < 0 = todas («antes»).
  - R16: pnj_info (rango, niveles, banderas, qué entrena, segundos para volver).
  - R17: objetos_info (reactivos, munición, comida, agua y lo que se vende: clase,
    subclase, tipo, precios, cuántos por compra, pila) y vende (cada comerciante con su
    maxcount).
  - C5: D.Agregar("esquema", ESQUEMA) al principio del paquete.
  - C18: «VMaNGOS contra CMaNGOS» en la nota (comparar_bases, antes de juntarlas).

1.4.9:
  - R19/C19: pnj_fiesta y obj_fiesta: los PNJ y objetos del mundo que solo salen en una
    fiesta del año (game_event_creature/gameobject con un evento que tiene número de
    fiesta del juego, `holiday`). Solo el número de la fiesta (nunca su descripción).
  - C20: grupos() parte en dos (y así hasta que quepan) los grupos de radio mayor que
    2·RADIO; el histograma de radios sale en el resumen y en la nota.
  - R73: el resumen (cuántos registros de cada tipo, grupos y tamaño del paquete) se
    guarda en tools/datos_resumen.json y se compara con el de la corrida anterior:
    avisa caídas de más del 2 % y crecimientos de más del 20 %.
  - ESQUEMA 3 (por los dos tipos nuevos).

1.5.0 (oleada 2 de guías): «antes» y «antes_una» como el servidor: de las previas
  (PrevQuestId y las que apuntan aquí con NextQuestId) basta UNA, salvo las de un
  ExclusiveGroup < 0 (todas las de su grupo). Mismo formato (el ESQUEMA no cambia).

1.5.0 (paquete 3: Enciclopedia, Mazmorras y Builds sin el motor; ESQUEMA 4):
  - misiones: recompensas, a elegir, dinero, reputación, xp y hechizo (campos 17-22);
    pnj_info: el lado de cada PNJ por su plantilla de facción (campo 8, lado_de).
  - C22: fuera de los continentes cada grupo de lugares lleva su altura (5.º número).
  - Mazmorras.lua: mazmorras (tipo, niveles, jugadores, entradas por areatrigger, jefes de
    los encuentros en orden, misiones por zona y por objetivos dentro), pesca (R31: lo que
    se pesca en cada área y el nivel que pide), pools (C21: «uno de estos») y obj_info
    (cofre, hierba, mineral, banco de peces, de misión, buzón).
  - Alfa_Datos_Objetos (paquete aparte, a pedido; ESQUEMA_OBJETOS 1): catálogo de todos los
    objetos (clase, calidad, ranura, niveles, quién lo usa, grupo, estadísticas con los bonos
    de equipar), fuentes de todos (quién lo suelta, cofres, comerciantes, misiones,
    contenedores, recetas, pesca, botín del mundo) y recetas (objeto, oficio, rangos, reactivos).
1.5.0, oleada 3 (ESQUEMA_OBJETOS 2): las guías de oficio de Alfa sin las de Polestar.
  - recetas: campos 9-12 (la enseña un instructor, lo que cobra, la sabes al aprender el oficio, su recarga).
  - oficios (nuevo): por línea de oficio, los instructores de cada rango (el hechizo de rango
    es el de efecto 118 con su paso; npc_trainer y npc_trainer_template enseñan con un hechizo
    de efecto 36) y el objeto que enseña un rango (los libros).
1.5.2 (Subir Desuello): pnj_info suma el tipo de criatura (campo 9) y si se puede desollar
  (campo 10: botín de desuello en la plantilla). Solo números.
1.5.4: campo 10 = 2 para una bestia de Forever aprendida que nadie ha desollado («por
  confirmar»; AlfaDatos.DesollablesPorConfirmar). Solo 1 es desollable.
1.5.5 (H2, campos al final: ningún ESQUEMA cambia):
  - recetas, campo 13: la habilidad que pide el instructor para enseñarla (reqskillvalue de
    npc_trainer / npc_trainer_template; AlfaDatos.Receta(h).aprende).
  - fuentes, campos 10-12: cuántos deja cada objeto del mundo, PNJ y contenedor cada vez que
    sale (mincount/maxcount de su fila de botín) y, en las vetas y los bancos de peces, cuántas
    veces se saquean (data4-data5 / data2-data3). Solo lo que no da 1.
  - lo que vende cada comerciante en Forever (aprendido.json «vende», de tools/aprende.py) se
    suma a «vende» y a las fuentes de cada objeto.
1.5.7 (equipo 1, «mazmorras a fondo»; contrato en docs/notas-1.5.7/datos.md; ningún ESQUEMA cambia):
  - H4/H6 «encuentros_juego» (Mazmorras.lua): los encuentros de jefe del juego instalado
    (DungeonEncounter con tools/casc.py; sin el juego, fuentes/datos/encuentros_juego.json) con su
    jefe de las bases (mismo número, misma «marca» en otra dificultad o por orden) y las 4 de Forever
    con su lista; los pares con PNJ entran a «encuentros».
  - H2 «planos» (Mazmorras.lua): partes, niveles de altura, jefes y entradas por dentro de cada
    mazmorra, en yardas de la instancia (como UnitPosition).
  - H5: la entrada aprendida de una mazmorra de Forever (aprendido.json, [uiMapID, x, y]) entra en
    su línea si las bases no traen ninguna.
  - Contenido.lua: bestias domables y sus habilidades (C1), maestros de armas (C2), bolsas (C3),
    especializaciones (C4), reputación por muerte (C5) y misiones de fiesta (C8); misiones con
    «repetible» (campo 23), catálogo con casillas y hechizo que pide (25-26), recetas con la
    especialización que piden (14).
1.7.2 (14 a 16): Metas.lua (tools/metas.py): dónde se hace, o cómo se consigue, lo que pide una misión y
  ninguna otra tabla decía. Tipos nuevos «metas» y «maneras» (AD.TIPOS); ningún ESQUEMA cambia.
"""
from __future__ import annotations

import json
import math
import pathlib
import re
import sqlite3
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "fuentes"
SALIDA = FUENTES / "datos"
NOTAS = RAIZ / "docs" / "notas-1.4.6" / "datos.md"
POLESTAR = RAIZ / "upstream" / "polestar-0.3.7.2"
PATCH = 10  # 1.12 en VMaNGOS
BUILD = 5875  # 1.12.1 (las filas de VMaNGOS con build_min/build_max)
# 1.4.8 (C5): la versión del formato del paquete (D.Agregar("esquema", N)). Súbela
# cuando cambie lo que lee Alfa_Nucleo/DatosPropios.lua (y su AD.ESQUEMA con ella).
#   1: 1.4.6-1.4.7 (sin línea de esquema)
#   2: 1.4.8: misiones con «antes_una» (campo 16) y «activa_antes» de NextQuestId < 0;
#      pnj_info, objetos_info y vende
#   3: 1.4.9: pnj_fiesta y obj_fiesta (R19)
#   4: 1.5.0: misiones con recompensas, a elegir, dinero, reputación, xp y hechizo
#      (campos 17-22); pnj_info con su lado (campo 8); alturas fuera de los continentes
#      (C22); mazmorras, pesca (R31), pools (C21) y obj_info (Mazmorras.lua)
#   5: 1.5.0 (paridad): cada lugar de un continente lleva su zona («mapa,x,y,radio,,zona»)
#   (1.5.2: pnj_info suma al final el tipo de criatura y si se desuella, campos 9-10;
#    un lector viejo no los mira: el ESQUEMA sigue en 5)
ESQUEMA = 5
# 1.5.0: el formato de Alfa_Datos_Objetos (catálogo, fuentes de todos los objetos y
# recetas): lo lee AlfaDatos (AD.ESQUEMA_OBJETOS). Súbelo cuando cambie.
ESQUEMA_OBJETOS = 2
RADIO = 60.0  # yardas: puntos más cerca que esto van en el mismo grupo

# Tipos de objetivo (igual orden que usa hoy el motor, para cambiar sin dolor en la fase 3)
MATAR, OBJETO, USAR = 1, 2, 3


def abrir(base: str) -> sqlite3.Connection | None:
    p = FUENTES / base / "mundo.sqlite"
    if not p.exists():
        return None
    c = sqlite3.connect(f"file:{p.as_posix()}?mode=ro", uri=True)
    c.row_factory = sqlite3.Row
    return c


def columnas(c, tabla):
    return {r[1].lower(): r[1] for r in c.execute(f"pragma table_info({tabla})")}


def filas(c, tabla, donde=""):
    """Filas de una tabla, con las columnas en minúscula; en VMaNGOS, solo lo de la 1.12."""
    cols = columnas(c, tabla)
    cond = []
    if "patch_min" in cols:
        cond.append(f"patch_min <= {PATCH} and patch_max >= {PATCH}")
    if donde:
        cond.append(donde)
    sql = f"select * from {tabla}" + (" where " + " and ".join(cond) if cond else "")
    for r in c.execute(sql):
        yield {k.lower(): r[k] for k in r.keys()}


def plantillas(c, tabla, clave="entry"):
    """Una fila por id; con `patch`, la más nueva hasta la 1.12."""
    cols = columnas(c, tabla)
    out = {}
    for r in filas(c, tabla, f"patch <= {PATCH}" if "patch" in cols else ""):
        i = r[clave]
        if i not in out or r.get("patch", 0) >= out[i].get("patch", 0):
            out[i] = r
    return out


# ---------------------------------------------------------------------------
# Armar desde una base
# ---------------------------------------------------------------------------

def lado_de(fila) -> int:
    """1.5.0 (pnj_info, campo 8): de qué lado es un PNJ por su plantilla de facción
    (faction_template de VMaNGOS): 1 Alianza (hostil solo a la Horda), 2 Horda (hostil
    solo a la Alianza), 0 los dos o ninguno (neutral, monstruos)."""
    if not fila:
        return 0
    h = int(fila.get("hostile_mask") or 0)
    if h & 4 and not h & 2:
        return 1
    if h & 2 and not h & 4:
        return 2
    return 0


def tipo_criatura(fila) -> int:
    """1.5.2 (pnj_info, campo 9): el tipo de criatura de la plantilla (número del juego:
    1 bestia, 2 dragonante, 3 demonio, 4 elemental, 5 gigante, 6 no-muerto, 7 humanoide,
    8 alimaña, 9 mecánico, 10 sin especificar). VMaNGOS «type», CMaNGOS «CreatureType»."""
    v = fila.get("type") if fila.get("type") is not None else fila.get("creaturetype")
    return int(v or 0)


def desollable(fila) -> bool:
    """1.5.2 (pnj_info, campo 10): si se puede desollar: su plantilla trae botín de
    desuello (VMaNGOS «skinning_loot_id», CMaNGOS «SkinningLootId»). En el clásico eso
    basta: casi todas son bestias, y también dragonantes, huargos, demonios..."""
    v = fila.get("skinning_loot_id") if fila.get("skinning_loot_id") is not None else fila.get("skinninglootid")
    return bool(v and int(v) > 0)


def plantillas_faccion(c) -> dict:
    """1.5.0: id de plantilla de facción -> su fila (VMaNGOS; CMaNGOS no la trae)."""
    if not c or "faction_template" not in {x[0] for x in c.execute("select name from sqlite_master")}:
        return {}
    out = {}
    for r in filas(c, "faction_template"):
        i = r["id"]
        if i not in out or (r.get("build") or 0) >= (out[i].get("build") or 0):
            out[i] = r
    return out


def armar(c, jefes=None, ft=None) -> dict:
    d = {"misiones": {}, "pnj": defaultdict(list), "objetos_mundo": defaultdict(list), "objetos": {},
         "z": defaultdict(dict)}  # 1.5.0 (C22): ref (PNJ > 0, objeto < 0) -> {(mapa, x, y): altura} fuera de los continentes
    qt = plantillas(c, "quest_template")
    ct = plantillas(c, "creature_template")
    gt = plantillas(c, "gameobject_template")
    it = plantillas(c, "item_template")

    inicio, fin = defaultdict(set), defaultdict(set)
    for r in filas(c, "creature_questrelation"):
        inicio[r["quest"]].add(r["id"])
    for r in filas(c, "creature_involvedrelation"):
        fin[r["quest"]].add(r["id"])
    for r in filas(c, "gameobject_questrelation"):
        inicio[r["quest"]].add(-r["id"])
    for r in filas(c, "gameobject_involvedrelation"):
        fin[r["quest"]].add(-r["id"])
    con_objeto = defaultdict(set)
    for i, r in it.items():
        if r.get("start_quest") or r.get("startquest"):
            con_objeto[r.get("start_quest") or r.get("startquest")].add(i)

    # 1.5.0 (oleada 2 de guías): las previas como las lee el servidor (mangos,
    # SatisfyQuestPreviousQuest). Las previas de una misión son su PrevQuestId y cada
    # misión cuyo NextQuestId apunta a ella; basta UNA entregada, salvo que esa vaya en
    # un ExclusiveGroup < 0: entonces hacen falta TODAS las de su grupo.
    #   - una sola previa posible -> «antes» = [esa] (obligatoria)
    #   - varias (cualquiera basta) -> «antes_una» = [[todas ellas]]
    #   - solo un grupo de «todas» -> «antes» = el grupo entero
    #   - mezcla (una de estas, o todo ese grupo): no cabe en el formato; se guarda la
    #     forma de «una de» (más estricta que el servidor, nunca más suelta)
    #   PrevQuestId < 0 o NextQuestId < 0: solo mientras la otra está en tu diario
    #   («activa_antes»).
    apuntan = defaultdict(set)    # misión -> las que la abren con NextQuestId > 0
    activa_sig = defaultdict(set)  # misión -> las que deben estar en el diario
    por_grupo = defaultdict(set)   # ExclusiveGroup -> sus misiones
    for q, r in qt.items():
        n = r.get("nextquestid") or 0
        g = r.get("exclusivegroup") or 0
        if g:
            por_grupo[g].add(q)
        if n > 0:
            apuntan[n].add(q)
        elif n < 0:
            activa_sig[-n].add(q)

    def previas(q, r):
        """-> (antes, antes_una) como el servidor."""
        una, todas = set(), {}
        candidatas = set(apuntan.get(q, ()))
        p = r.get("prevquestid") or 0
        if p > 0:
            candidatas.add(p)
        for x in candidatas:
            g = (qt.get(x) or {}).get("exclusivegroup") or 0
            if g < 0:
                todas[g] = por_grupo[g] - {q}
            else:
                una.add(x)
        if una:
            return ([], [sorted(una)]) if len(una) > 1 else (sorted(una), [])
        if todas:
            g = min(todas)
            return sorted(todas[g]), []
        return [], []

    for q, r in qt.items():
        obj = []
        for k in range(1, 5):
            a, n = r.get(f"reqcreatureorgoid{k}") or 0, r.get(f"reqcreatureorgocount{k}") or 0
            if a > 0:
                obj += [MATAR, a, n]
            elif a < 0:
                obj += [USAR, -a, n]
        for k in range(1, 5):
            a, n = r.get(f"reqitemid{k}") or 0, r.get(f"reqitemcount{k}") or 0
            if a > 0:
                obj += [OBJETO, a, n]
        pre, grupos_una = previas(q, r)
        p = r.get("prevquestid") or 0
        activa = ({-p} if p < 0 else set()) | activa_sig.get(q, set())
        d["misiones"][q] = {
            "nivel": r.get("questlevel") or 0,
            "min": r.get("minlevel") or 0,
            "razas": r.get("requiredraces") or 0,
            "clases": r.get("requiredclasses") or 0,
            "inicio": sorted(inicio.get(q, ())),
            "fin": sorted(fin.get(q, ())),
            "con_objeto": sorted(con_objeto.get(q, ())),
            "antes": pre,
            "antes_una": grupos_una,
            "activa_antes": sorted(activa),
            "exclusiva": r.get("exclusivegroup") or 0,
            "objetivos": obj,
            "area": r.get("zoneorsort") or 0,
            "oficio": [r.get("requiredskill") or 0, r.get("requiredskillvalue") or 0] if r.get("requiredskill") else [],
            "limite": r.get("limittime") or 0,
            "entrega_obj": [r["srcitemid"]] if r.get("srcitemid") else [],
            # 1.5.0: lo que da al entregarla (solo números: objeto y cuántos, dinero,
            # reputación por facción, experiencia de la base y el hechizo que enseña).
            "recompensas": [x for k in range(1, 5) if (r.get(f"rewitemid{k}") or 0) > 0
                            for x in (r[f"rewitemid{k}"], max(1, r.get(f"rewitemcount{k}") or 1))],
            "elegir": [x for k in range(1, 7) if (r.get(f"rewchoiceitemid{k}") or 0) > 0
                       for x in (r[f"rewchoiceitemid{k}"], max(1, r.get(f"rewchoiceitemcount{k}") or 1))],
            "dinero": max(0, int(r.get("reworreqmoney") or 0)),
            "rep": [x for k in range(1, 6) if (r.get(f"rewrepfaction{k}") or 0) > 0 and (r.get(f"rewrepvalue{k}") or 0)
                    for x in (r[f"rewrepfaction{k}"], int(r[f"rewrepvalue{k}"]))],
            "xp": max(0, int(r.get("rewxp") or 0)),
            "hechizo": int(r.get("rewspellcast") or r.get("rewspell") or 0),
            # 1.5.7 (C5, campo 23): se puede entregar otra vez (SpecialFlags & 1)
            "repetible": 1 if int(r.get("specialflags") or 0) & 1 else 0,
        }

    # 1.4.7 (R15): en CMaNGOS un punto con id 0 lo llena el servidor con uno de
    # varios (creature_spawn_entry / gameobject_spawn_entry: guid -> entry); el
    # punto va a cada uno de ellos. Nunca un id <= 0.
    hay = {x[0] for x in c.execute("select name from sqlite_master")}

    def por_guid(tabla):
        out = defaultdict(list)
        if tabla in hay:
            for r in filas(c, tabla):
                out[r["guid"]].append(r["entry"])
        return out

    pnj_guid, obj_guid = por_guid("creature_spawn_entry"), por_guid("gameobject_spawn_entry")
    # 1.4.9 (R19/C19): de qué fiesta es cada punto (guid -> fiestas). Solo los
    # eventos con número de fiesta del juego (`holiday` > 0) y que hacen APARECER
    # el punto (evento > 0; < 0 lo quita durante el evento).
    fiesta_de = fiestas(c, hay)
    ev_pnj, ev_obj = eventos_de(c, hay, "game_event_creature", fiesta_de), eventos_de(c, hay, "game_event_gameobject", fiesta_de)
    puntos_pnj, de_fiesta_pnj = defaultdict(int), defaultdict(lambda: [0, set()])
    reaparece = defaultdict(list)  # 1.4.8 (R16): segundos para volver, por punto
    for r in filas(c, "creature"):
        ids = [r.get(k) or 0 for k in ("id", "id2", "id3", "id4", "id5")]
        if not any(i > 0 for i in ids):
            ids = pnj_guid.get(r["guid"], [])
        fs = ev_pnj.get(r["guid"])
        for i in ids:
            if i > 0:
                d["pnj"][i].append((r["map"], round(r["position_x"], 1), round(r["position_y"], 1)))
                # 1.5.0 (C22) dentro de las instancias; 1.5.8 (destinos) también en los continentes: la
                # altura dice si el lugar está en un piso (Ventormenta, Entrañas, Forjaz) y su zona
                if r.get("position_z") is not None:
                    d["z"][i][(r["map"], round(r["position_x"], 1), round(r["position_y"], 1))] = round(r["position_z"])
                puntos_pnj[i] += 1
                if fs:
                    de_fiesta_pnj[i][0] += 1
                    de_fiesta_pnj[i][1] |= fs
                t = r.get("spawntimesecsmin") or r.get("spawntimesecs") or 0
                if t and t > 0:
                    reaparece[i].append(int(t))
    # Un PNJ es «de fiesta» si TODOS sus puntos salen solo en fiestas.
    d["pnj_fiesta"] = {i: sorted(f) for i, (n, f) in de_fiesta_pnj.items() if n == puntos_pnj[i] and f}

    # 1.4.8 (R16): de cada PNJ con lugar, lo que dice su plantilla (solo números):
    # rango (0 normal, 1 élite, 2 raro élite, 3 jefe, 4 raro), niveles, banderas
    # (npcflag: 2 misiones, 4 vende, 8 vuelos, 16 entrena, 128 posada, 256 banco,
    # 4096 subasta, 8192 establos, 16384 repara), qué entrena (tipo: 0 clase,
    # 1 monturas, 2 oficios, 3 mascotas; y la clase) y cuánto tarda en volver
    # (la mediana de sus puntos).
    d["pnj_info"] = {}
    for e in d["pnj"]:
        r = ct.get(e)
        if not r:
            continue
        flags = r.get("npc_flags") if r.get("npc_flags") is not None else (r.get("npcflags") or 0)
        nmin = r.get("level_min") if r.get("level_min") is not None else (r.get("minlevel") or 0)
        nmax = r.get("level_max") if r.get("level_max") is not None else (r.get("maxlevel") or 0)
        ttipo = tclase = None
        if (flags or 0) & 16:
            ttipo = r.get("trainer_type") if r.get("trainer_type") is not None else r.get("trainertype")
            tclase = r.get("trainer_class") if r.get("trainer_class") is not None else r.get("trainerclass")
        ts = sorted(reaparece.get(e, ()))
        d["pnj_info"][e] = (int(r.get("rank") or 0), int(nmin or 0), int(nmax or 0), int(flags or 0),
                            ttipo, tclase or None, ts[len(ts) // 2] if ts else 0,
                            lado_de((ft or {}).get(r.get("faction") or 0)),
                            tipo_criatura(r), 1 if desollable(r) else 0)
    puntos_obj, de_fiesta_obj = defaultdict(int), defaultdict(lambda: [0, set()])
    for r in filas(c, "gameobject"):
        i = r.get("id") or 0
        fs = ev_obj.get(r["guid"])
        for e in ([i] if i > 0 else obj_guid.get(r["guid"], [])):
            if e > 0:
                d["objetos_mundo"][e].append((r["map"], round(r["position_x"], 1), round(r["position_y"], 1)))
                if r.get("position_z") is not None:  # 1.5.0 (C22); 1.5.8: también en los continentes
                    d["z"][-e][(r["map"], round(r["position_x"], 1), round(r["position_y"], 1))] = round(r["position_z"])
                puntos_obj[e] += 1
                if fs:
                    de_fiesta_obj[e][0] += 1
                    de_fiesta_obj[e][1] |= fs
    d["obj_fiesta"] = {i: sorted(f) for i, (n, f) in de_fiesta_obj.items() if n == puntos_obj[i] and f}

    # Botín: directo y por referencias (un nivel), con su % ; el negativo es «de misión».
    ref = defaultdict(list)
    for r in filas(c, "reference_loot_template"):
        ref[r["entry"]].append(r)

    def botin(tabla):
        # 1.4.7 (C15, C16): con los grupos (los de 0 % se reparten lo que queda) y
        # las referencias que se tiran varias veces (maxcount).
        por_lid = defaultdict(list)
        for r in filas(c, tabla):
            por_lid[r["entry"]].append(r)
        out = {}  # loot id -> [(item, %)]
        for lid, rs in por_lid.items():
            out[lid] = [(i, round(abs(p), 2)) for i, p in probabilidades_botin(rs, ref).items()]
        return out

    cl = botin("creature_loot_template")
    gl = botin("gameobject_loot_template")
    fuentes_pnj, fuentes_obj, vende = defaultdict(dict), defaultdict(dict), defaultdict(set)
    for e, r in ct.items():
        lid = r.get("loot_id") or r.get("lootid") or 0
        for item, ch in cl.get(lid, ()):
            fuentes_pnj[item][e] = max(ch, fuentes_pnj[item].get(e, 0))
    for e, r in gt.items():
        lid = r.get("data1") or 0
        if r.get("type") in (3, 25) and lid:  # cofre / banco de pesca
            for item, ch in gl.get(lid, ()):
                fuentes_obj[item][e] = max(ch, fuentes_obj[item].get(e, 0))
    # 1.4.8 (R17): lo que vende cada comerciante, con su `maxcount` (0 = sin
    # límite; si no, cuántos tiene antes de agotarse).
    tienda = defaultdict(dict)  # npc -> item -> maxcount
    for r in filas(c, "npc_vendor"):
        vende[r["item"]].add(r["entry"])
        tienda[r["entry"]][r["item"]] = int(r.get("maxcount") or 0)
    if "npc_vendor_template" in {x[0] for x in c.execute("select name from sqlite_master")}:
        por_plantilla = defaultdict(dict)
        for r in filas(c, "npc_vendor_template"):
            por_plantilla[r["entry"]][r["item"]] = int(r.get("maxcount") or 0)
        for e, r in ct.items():
            v = r.get("vendor_id") or r.get("vendortemplateid") or 0
            for item, mc in por_plantilla.get(v, {}).items():
                vende[item].add(e)
                tienda[e].setdefault(item, mc)
    d["vende"] = {e: sorted(t.items()) for e, t in tienda.items() if e in ct and t}

    # 1.4.8 (R17): los objetos de todos los días: reactivos (clase 5), munición
    # (6), comida y agua (consumibles con categoría de hechizo 11 / 59) y todo lo
    # que vende un comerciante: clase, subclase, tipo, precio de compra (por
    # `buy_count`), de venta y cuántos caben en una pila. Solo números.
    vendidos = {i for t in tienda.values() for i in t}
    d["objetos_info"] = {}
    for i, r in it.items():
        clase = r.get("class") or 0
        cats = {r.get(f"spellcategory_{k}") or 0 for k in range(1, 6)}
        tipo = 0
        if clase == 5:
            tipo = 1
        elif clase == 6:
            tipo = 2
        elif clase == 0 and 11 in cats:
            tipo = 3
        elif clase == 0 and 59 in cats:
            tipo = 4
        if not tipo and i not in vendidos:
            continue
        compra = r.get("buy_price") if r.get("buy_price") is not None else (r.get("buyprice") or 0)
        venta = r.get("sell_price") if r.get("sell_price") is not None else (r.get("sellprice") or 0)
        cuenta = r.get("buy_count") if r.get("buy_count") is not None else (r.get("buycount") or 1)
        pila = r.get("stackable") or 1
        d["objetos_info"][i] = (int(clase), int(r.get("subclass") or 0), int(tipo), max(0, int(compra or 0)),
                                max(0, int(venta or 0)), max(1, int(cuenta or 1)), max(1, int(pila or 1)))
    for i in set(fuentes_pnj) | set(fuentes_obj) | set(vende):
        if i not in it:
            continue
        d["objetos"][i] = {
            "pnj": sorted(fuentes_pnj[i].items(), key=lambda x: -x[1]),
            "obj": sorted(fuentes_obj[i].items(), key=lambda x: -x[1]),
            "vende": sorted(vende[i]),
        }
    d["pnj"] = dict(d["pnj"])
    d["objetos_mundo"] = dict(d["objetos_mundo"])

    # 1.4.6 (mapa): el botín de cada jefe (clic en su pin del mapa de la mazmorra).
    # Jefes: rango 3 (jefe de banda) o los que cierran un encuentro de mazmorra
    # (instance_encounters de CMaNGOS: encuentro -> PNJ, el mismo número de
    # ENCOUNTER_START en el juego). Solo números: el nombre lo da el juego.
    enc = {}
    if "instance_encounters" in {x[0] for x in c.execute("select name from sqlite_master")}:
        for r in filas(c, "instance_encounters"):
            if (r.get("credittype") or 0) == 0 and (r.get("creditentry") or 0) > 0:
                enc[r["entry"]] = r["creditentry"]
    d["encuentros"] = enc
    jefes = set(jefes or ()) | set(enc.values()) | {e for e, r in ct.items() if (r.get("rank") or 0) == 3}
    por_lid = defaultdict(list)
    for r in filas(c, "creature_loot_template"):
        por_lid[r["entry"]].append(r)
    d["botin"] = {}
    for e in sorted(jefes):
        r = ct.get(e)
        lid = r and (r.get("loot_id") or r.get("lootid") or 0)
        if not lid or lid not in por_lid:
            continue
        lista = botin_de(por_lid[lid], ref, it)
        if lista:
            d["botin"][e] = lista
    return d


# ---------------------------------------------------------------------------
# 1.5.0: lo que pedían a las bases del motor la Enciclopedia, Mazmorras y
# Builds (paquete 3 de la 1.5.0). Solo números, como todo lo demás:
#   mazmorras   cada mapa de instancia: tipo, niveles, jugadores, entradas (los
#               areatrigger que llevan a ella, en el mundo), jefes (encuentro, PNJ
#               que lo cierra, orden) y sus misiones (por zona y por objetivos dentro)
#   pesca       (R31) lo que se pesca en cada zona o área (fishing_loot_template) y
#               el nivel de Pesca que pide (skill_fishing_base_level)
#   pools       (C21) los PNJ y objetos del mundo que salen «uno de estos» (pool_*)
#   obj_info    de cada objeto del mundo con lugar: tipo y clase (cofre, hierba,
#               mineral, banco de peces, de misión, buzón)
#   catalogo    (Alfa_Datos_Objetos) cada objeto del juego: clase, subclase, calidad,
#               ranura, niveles, quién lo puede usar, oficio y reputación que pide, su
#               grupo (montura, mascota, receta, tabardo), el hechizo que enseña o
#               invoca, la misión que empieza, si es único, sus estadísticas
#   fuentes     (Alfa_Datos_Objetos) de dónde sale CADA objeto: quién lo suelta (los
#               15 más probables), cofres, comerciantes, misiones que lo dan (y a
#               elegir), dentro de qué contenedor, qué receta lo fabrica, dónde se pesca,
#               y si es botín del mundo (lo sueltan más de 40 a menos del 1 %)
#   recetas     (Alfa_Datos_Objetos) cada hechizo de oficio que fabrica algo (o encanta: objeto 0): objeto,
#               cuántos, oficio, rango, reactivos y el objeto que lo enseña
# ---------------------------------------------------------------------------
CONTINENTES = {0, 1}
OFICIOS = {164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393, 129}
MENAS = {2770, 2771, 2772, 2775, 2776, 3858, 7911, 10620, 11370}  # lo que da una veta al minarla
FUENTES_TOPE = 15        # PNJ por objeto en «fuentes»
MUNDO_PNJ, MUNDO_PCT = 40, 1.0  # más de 40 que lo sueltan a menos del 1 %: botín del mundo

# Estadísticas: el número de Alfa (lo lee Alfa_Nucleo/DatosPropios.lua, AD.STAT).
# stat_type de item_template -> código; las de los hechizos de equipar (aura -> código).
STAT_TIPO = {0: 1, 1: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7}  # maná, salud, agilidad, fuerza, intelecto, espíritu, aguante
STAT_AURA = {13: 8, 135: 9, 99: 10, 124: 11, 52: 12, 54: 13, 71: 14, 55: 15, 49: 16, 47: 17, 51: 18,
             158: 19, 85: 20, 161: 21}
#   8 poder con hechizos, 9 sanación, 10 poder de ataque, 11 a distancia, 12 crítico, 13 golpe,
#   14 crítico con hechizos, 15 golpe con hechizos, 16 esquivar, 17 parar, 18 bloquear,
#   19 valor de bloqueo, 20 maná cada 5 s, 21 salud cada 5 s, 22 defensa (aura 30, habilidad 95)


def _c(r, *nombres, d=0):
    """El primer campo que exista (las dos bases nombran distinto)."""
    for n in nombres:
        v = r.get(n)
        if v is not None:
            return v
    return d


def instructores(bases, hay, efectos_de: dict, ct: dict, cat: dict) -> tuple[dict, dict]:
    """1.5.0, oleada 3 (las guías de oficio de Alfa): quién enseña cada receta y cada
    rango de oficio.
    Los instructores no enseñan la receta: lanzan un hechizo «aprender» (efecto 36)
    cuyo disparo es la receta o el rango. npc_trainer va por PNJ y
    npc_trainer_template por plantilla (creature_template.trainer_id en VMaNGOS,
    TrainerTemplateId en CMaNGOS). VMaNGOS manda; CMaNGOS solo suma lo que falta.
    El hechizo de cada rango (Aprendiz ... Artesano) es el de efecto 118 (habilidad)
    con su paso (1-4) y su oficio; el libro de un rango, el objeto que lo enseña.
    efectos_de: hechizo -> [(efecto, aura, base + 1, misc, disparo, objeto), ...].
    -> ensenan { hechizo: { pnj: (costo, habilidad, nivel) } },
       oficios { línea: (pnj de Aprendiz, de Oficial, de Experto, de Artesano (texto «a,b»),
                 libro 1, libro 2, libro 3, libro 4) }"""
    ensena_hechizo, rango_de = {}, {}
    for sid, efs in efectos_de.items():
        for e, _, base, misc, t, _ in efs:
            if e == 36 and t > 0 and sid not in ensena_hechizo:
                ensena_hechizo[sid] = t
            if e == 118 and misc in OFICIOS and 1 <= base <= 4:
                rango_de[sid] = (misc, base)
    por_plantilla = defaultdict(set)
    for i, r in ct.items():
        t = int(_c(r, "trainer_id", "trainertemplateid") or 0)
        if t > 0:
            por_plantilla[t].add(i)
    ensenan = {}
    for c in bases:
        de_base = defaultdict(dict)
        for tabla in ("npc_trainer", "npc_trainer_template"):
            if tabla not in hay[c]:
                continue
            for r in filas(c, tabla):
                bmin, bmax = r.get("build_min"), r.get("build_max")
                if (bmin and int(bmin) > BUILD) or (bmax and int(bmax) < BUILD):
                    continue
                sp = int(r["spell"] or 0)
                sp = ensena_hechizo.get(sp, sp)
                quien = [r["entry"]] if tabla == "npc_trainer" else sorted(por_plantilla.get(r["entry"], ()))
                for pnj in quien:
                    if pnj in ct:
                        de_base[sp].setdefault(pnj, (int(r.get("spellcost") or 0), int(r.get("reqskillvalue") or 0),
                                                     int(r.get("reqlevel") or 0)))
        for sp, t in de_base.items():
            if sp not in ensenan:
                ensenan[sp] = t
    rangos = defaultdict(lambda: [[], [], [], [], 0, 0, 0, 0])
    for sid, (sk, n) in rango_de.items():
        rangos[sk][n - 1] = sorted(set(rangos[sk][n - 1]) | set(ensenan.get(sid, {})))
    for i in sorted(cat):
        rr = cat[i]
        if rr[13] in rango_de:
            sk, n = rango_de[rr[13]]
            if not rangos[sk][3 + n]:
                rangos[sk][3 + n] = i
    oficios = {sk: tuple(",".join(map(str, x)) if isinstance(x, list) else x for x in v) for sk, v in rangos.items()}
    return ensenan, oficios


def armar_extra(v, cm, d) -> dict:
    """1.5.0: los tipos nuevos (arriba). v manda; cm llena lo que falte."""
    bases = [c for c in (v, cm) if c]
    hay = {c: {x[0] for x in c.execute("select name from sqlite_master")} for c in bases}
    it = {}
    for c in reversed(bases):  # (VMaNGOS al final: pisa a CMaNGOS)
        it.update(plantillas(c, "item_template"))
    st = {}
    for c in reversed(bases):
        if "spell_template" in hay[c]:
            clave = "entry" if "entry" in columnas(c, "spell_template") else "id"
            for r in filas(c, "spell_template"):
                i = r[clave]
                if i not in st or (r.get("build") or 0) >= (st[i].get("build") or 0):
                    st[i] = r
    ct = {}
    for c in reversed(bases):
        ct.update(plantillas(c, "creature_template"))
    gt = {}
    for c in reversed(bases):
        gt.update(plantillas(c, "gameobject_template"))
    out = {}

    # --- catálogo de objetos --------------------------------------------------
    def efectos(sid):
        s = st.get(sid)
        if not s:
            return []
        return [(int(_c(s, f"effect{k}")), int(_c(s, f"effectapplyauraname{k}")), int(_c(s, f"effectbasepoints{k}")) + 1,
                 int(_c(s, f"effectmiscvalue{k}")), int(_c(s, f"effecttriggerspell{k}")), int(_c(s, f"effectitemtype{k}")))
                for k in (1, 2, 3)]

    def es_montura(sid):
        return any(a == 78 for _, a, *_ in efectos(sid))

    def es_mascota(sid):
        return any(e == 97 for e, *_ in efectos(sid))

    cat = {}
    for i, r in it.items():
        if i <= 0:
            continue
        clase, sub = int(_c(r, "class")), int(_c(r, "subclass"))
        inv = int(_c(r, "inventory_type", "inventorytype"))
        s1, s2 = int(_c(r, "spellid_1")), int(_c(r, "spellid_2"))
        grupo, hechizo = 0, 0
        if clase == 9:
            grupo = 3
            # lo que enseña: el hechizo «aprender» (efecto 36) dice cuál; o el segundo, tras 483
            hechizo = next((t for e, _, _, _, t, _ in efectos(s1) if e == 36 and t > 0), 0) if s1 else 0
            if not hechizo and s1 in (483, 55884) and s2:
                hechizo = s2
        elif inv == 19:
            grupo = 4
        if s1 and es_montura(s1):
            grupo, hechizo = 1, s1
        elif s1 and es_mascota(s1):
            grupo, hechizo = 2, s1
        elif s1 in (483, 55884) and s2 and es_montura(s2):
            grupo, hechizo = 1, s2
        stats = {}
        if inv > 0:
            for k in range(1, 11):
                t, val = _c(r, f"stat_type{k}"), _c(r, f"stat_value{k}")
                if val and t in STAT_TIPO:
                    stats[STAT_TIPO[t]] = stats.get(STAT_TIPO[t], 0) + int(val)
            for k in range(1, 6):
                sid, gatillo = int(_c(r, f"spellid_{k}")), int(_c(r, f"spelltrigger_{k}"))
                if sid and gatillo == 1:  # al equipar
                    for e, aura, base, misc, _, _ in efectos(sid):
                        if e != 6:
                            continue
                        if aura in STAT_AURA:
                            stats[STAT_AURA[aura]] = stats.get(STAT_AURA[aura], 0) + base
                        elif aura == 30 and misc == 95:
                            stats[22] = stats.get(22, 0) + base
        cat[i] = (clase, sub, int(_c(r, "quality")), inv, int(_c(r, "required_level", "requiredlevel")),
                  int(_c(r, "item_level", "itemlevel")), int(_c(r, "allowable_class", "allowableclass")),
                  int(_c(r, "allowable_race", "allowablerace")), int(_c(r, "required_skill", "requiredskill")),
                  int(_c(r, "required_skill_rank", "requiredskillrank")),
                  int(_c(r, "required_reputation_faction", "requiredreputationfaction")),
                  int(_c(r, "required_reputation_rank", "requiredreputationrank")), grupo, hechizo,
                  int(_c(r, "start_quest", "startquest")), int(_c(r, "bonding")),
                  1 if int(_c(r, "max_count", "maxcount")) == 1 else 0,
                  ",".join(f"{k}:{val}" for k, val in sorted(stats.items()) if val),
                  int(_c(r, "armor")), int(_c(r, "dmg_min1")), int(_c(r, "dmg_max1")), int(_c(r, "delay")),
                  int(_c(r, "sell_price", "sellprice")), int(_c(r, "buy_price", "buyprice")),
                  # 1.5.7 (C3, C4; campos 25-26, al final): casillas de un contenedor y el hechizo que pide
                  # (los planos de una especialización: Armero, Maestro hachero...)
                  int(_c(r, "container_slots", "containerslots")), int(_c(r, "required_spell", "requiredspell")))
    out["catalogo"] = cat

    # --- recetas (hechizos de oficio que fabrican algo) ------------------------
    sla = {}
    al_aprender = set()  # 1.5.0 (oficios): las que sabes al aprender el oficio
    if v and "skill_line_ability" in hay[v]:
        for r in filas(v, "skill_line_ability"):
            if r["skill_id"] in OFICIOS:
                sla[r["spell_id"]] = (r["skill_id"], int(r.get("req_skill_value") or 0), int(r.get("min_value") or 0),
                                      int(r.get("max_value") or 0))
                if int(r.get("learn_on_get_skill") or 0) > 0:
                    al_aprender.add(r["spell_id"])
    ensena = {}  # hechizo -> objeto que lo enseña
    for i, rr in cat.items():
        if rr[12] == 3 and rr[13]:
            ensena.setdefault(rr[13], i)
    # --- 1.5.0 (oficios): quién enseña cada receta y cada rango de oficio -------
    ensenan, out["oficios"] = instructores(bases, hay, {sid: efectos(sid) for sid in st}, ct, cat)

    recetas = {}
    for sid, (sk, rango, amarillo, gris) in sla.items():
        s = st.get(sid)
        if not s:
            continue
        hecho = next(((e, item, base) for e, _, base, _, _, item in efectos(sid) if e == 24 and item > 0), None)
        if not hecho and any(e == 53 for e, *_ in efectos(sid)):
            # 1.5.0, oleada 3: los encantamientos (efecto 53) no fabrican un objeto
            # pero suben el oficio: van con objeto 0 (la guía de Encantamiento los usa).
            hecho = (53, 0, 1)
        if not hecho:
            continue
        reactivos = []
        for k in range(1, 9):
            ri, rn = int(_c(s, f"reagent{k}")), int(_c(s, f"reagentcount{k}"))
            if ri > 0 and rn > 0:
                reactivos += [ri, rn]
        recetas[sid] = (hecho[1], max(1, hecho[2]), sk, rango, amarillo, gris, ",".join(map(str, reactivos)), ensena.get(sid, 0),
                        # 1.5.0 (oficios): la enseña un instructor, lo que cobra, la sabes al aprender el oficio
                        1 if sid in ensenan else 0, min((x[0] for x in ensenan.get(sid, {}).values()), default=0),
                        1 if sid in al_aprender else 0,
                        # y su recarga en segundos (la tela lunar, las transmutaciones: no sirven para subir)
                        max(int(_c(s, "recoverytime") or 0), int(_c(s, "categoryrecoverytime") or 0)) // 1000,
                        # 1.5.5 (H2, campo 13): la habilidad que pide el instructor para enseñarla
                        # (reqskillvalue de npc_trainer; la más baja si varios la enseñan; 0: no la enseña
                        # un instructor o no pide nada). Campo al final: ESQUEMA_OBJETOS no cambia.
                        min((x[1] for x in ensenan.get(sid, {}).values() if x[1] > 0), default=0),
                        # 1.5.7 (C4, campo 14): la especialización que pide aprenderla (el hechizo que pide el
                        # plano o patrón que la enseña: Armero 9788, Maestro hachero 17041...). 0: ninguna.
                        int(_c(it.get(ensena.get(sid, 0)) or {}, "required_spell", "requiredspell")))
    out["recetas"] = recetas

    # --- botín de los contenedores y de la pesca -------------------------------
    ref = defaultdict(list)
    for c in bases:
        for r in filas(c, "reference_loot_template"):
            ref[r["entry"]].append(r)
        break  # (las referencias de la base que manda)

    # 1.5.5 (H2): cuántos deja cada fila que sale (mincount..maxcount), por tabla y botín.
    cuantos_t = {}

    def tabla(nombre):
        por = defaultdict(list)
        for c in bases:
            if nombre in hay[c]:
                for r in filas(c, nombre):
                    por[r["entry"]].append(r)
                break
        cq = cuantos_t.setdefault(nombre, {})
        out = {}
        for e, rs in por.items():
            q = {}
            out[e] = probabilidades_botin(rs, ref, q)
            cq[e] = q
        return out

    dentro = tabla("item_loot_template")
    pesca_t = tabla("fishing_loot_template")
    nivel_pesca = {}
    for c in bases:
        if "skill_fishing_base_level" in hay[c]:
            for r in filas(c, "skill_fishing_base_level"):
                nivel_pesca[r["entry"]] = int(r["skill"])
            break
    # 1.5.5 (PL3): la Pesca que pide un área es la suya o, si no tiene (0), la de su zona
    # (así lo decide el servidor: primero el área, luego la zona); y cada área lleva su zona
    # (area_template.zone_id: el área de la zona que la contiene; la zona misma, 0) para que
    # el juego le ponga nombre y mapa. -> {área: (nivel, [(objeto, %), ...], zona)}
    zona_de = {}
    for c in bases:
        if "area_template" in hay[c]:
            for r in filas(c, "area_template"):
                z = int(r.get("zone_id") or 0)
                zona_de[int(r["entry"])] = z if z > 0 else 0
            break
    def nivel_de(a):
        n = nivel_pesca.get(a, 0)
        if not n and zona_de.get(a):
            n = nivel_pesca.get(zona_de[a], 0)
        return n
    out["pesca"] = {a: (nivel_de(a), sorted(((i, round(abs(p), 1)) for i, p in t.items() if i in it and abs(p) >= 0.1),
                                            key=lambda x: (-x[1], x[0]))[:30], zona_de.get(a, 0))
                    for a, t in pesca_t.items() if a > 0 and t}

    # --- fuentes de cada objeto ------------------------------------------------
    rec = defaultdict(lambda: {"pnj": {}, "obj": {}, "vende": set(), "mision": set(), "elegir": set(), "dentro": {},
                               "fabrica": set(), "pesca": {}, "pnjc": {}, "objc": {}, "dentroc": {}})
    for item, r in d.get("objetos", {}).items():
        pass  # (las de misión ya vienen enteras en «objetos»: aquí se arman todas otra vez)
    # quién lo suelta: el botín de cada plantilla de PNJ (con su % mejor)
    cl = tabla("creature_loot_template")
    gl = tabla("gameobject_loot_template")
    clc = cuantos_t.get("creature_loot_template", {})
    glc = cuantos_t.get("gameobject_loot_template", {})

    def aperturas(r) -> tuple:
        """1.5.5 (H2): cuántas veces se saquea un nodo antes de irse. Una veta (cofre, tipo 3)
        con data4 < data5 se mina de data4 a data5 veces (así lo hace el servidor: las vetas
        clásicas, 2 a 4); un banco de peces (tipo 25), de data2 a data3 lances. Lo demás, 1."""
        a, b = (int(r.get("data4") or 0), int(r.get("data5") or 0)) if r.get("type") == 3 else \
            (int(r.get("data2") or 0), int(r.get("data3") or 0))
        if r.get("type") == 3 and not (0 < a < b):
            return 1, 1
        if a <= 0 or b < a:
            return 1, 1
        return a, b
    for e, r in ct.items():
        lid = r.get("loot_id") or r.get("lootid") or 0
        for item, p in cl.get(lid, {}).items():
            p = abs(p)
            if p > rec[item]["pnj"].get(e, 0):
                rec[item]["pnj"][e] = p
                rec[item]["pnjc"][e] = clc.get(lid, {}).get(item, (1, 1))
    for e, r in gt.items():
        lid = r.get("data1") or 0
        if r.get("type") in (3, 25) and lid:
            for item, p in gl.get(lid, {}).items():
                p = abs(p)
                if p > rec[item]["obj"].get(e, 0):
                    rec[item]["obj"][e] = p
                    rec[item]["objc"][e] = glc.get(lid, {}).get(item, (1, 1)) + aperturas(r)
    for e, t in d.get("vende", {}).items():
        for item, _ in t:
            rec[item]["vende"].add(e)
    for q, m in d.get("misiones", {}).items():
        rr = m.get("recompensas", [])
        for k in range(0, len(rr), 2):
            rec[rr[k]]["mision"].add(q)
        ee = m.get("elegir", [])
        for k in range(0, len(ee), 2):
            rec[ee[k]]["elegir"].add(q)
    dc = cuantos_t.get("item_loot_template", {})
    for caja, t in dentro.items():
        for item, p in t.items():
            p = abs(p)
            if p > rec[item]["dentro"].get(caja, 0):
                rec[item]["dentro"][caja] = p
                rec[item]["dentroc"][caja] = dc.get(caja, {}).get(item, (1, 1))
    for sid, r in recetas.items():
        if r[0] > 0:  # (un encantamiento no fabrica ningún objeto)
            rec[r[0]]["fabrica"].add(sid)
    for a, (_, l, _) in out["pesca"].items():
        for item, p in l:
            rec[item]["pesca"][a] = p
    fuentes = {}
    for item, f in rec.items():
        if item not in it:
            continue
        pnj = sorted(f["pnj"].items(), key=lambda x: (-x[1], x[0]))
        mundo = ""
        if len(pnj) > MUNDO_PNJ and pnj[0][1] < MUNDO_PCT:
            niveles = [lv for e, _ in pnj for lv in ((ct[e].get("level_min") or ct[e].get("minlevel") or 0),
                                                      (ct[e].get("level_max") or ct[e].get("maxlevel") or 0)) if e in ct and lv]
            mundo = f"{min(niveles)},{max(niveles)}" if niveles else "1,60"
            pnj = []
        # 1.5.5 (NAV1/PL6): los comerciantes van TODOS (antes, los 15 de id más bajo: el agua
        # tiene 192 y el más cercano a Casco Antiguo quedaba fuera; ~28 KB más en el paquete) y
        # las áreas de pesca también (la más cercana con tu Pesca puede no estar entre las 15 de
        # más %). Los que lo sueltan, cofres y contenedores siguen con tope: los 15 más probables.
        pnj_l = [(e, round(p, 2)) for e, p in pnj[:FUENTES_TOPE]]
        obj_l = sorted(((e, round(p, 2)) for e, p in f["obj"].items()), key=lambda x: (-x[1], x[0]))[:FUENTES_TOPE]
        den_l = sorted(((e, round(p, 2)) for e, p in f["dentro"].items()), key=lambda x: (-x[1], x[0]))[:FUENTES_TOPE]
        # 1.5.5 (H2, campos 10-12, al final: un lector viejo no los mira): cuántos deja cada fuente de
        # las de arriba cada vez que sale, solo las que no dan 1 (lo de siempre). Objetos del mundo:
        # id,mín,máx,aperturas mín,aperturas máx (una veta se mina de 2 a 4 veces); PNJ y contenedores:
        # id,mín,máx.
        objc = [(e,) + f["objc"].get(e, (1, 1, 1, 1)) for e, _ in obj_l]
        pnjc = [(e,) + f["pnjc"].get(e, (1, 1)) for e, _ in pnj_l]
        denc = [(e,) + f["dentroc"].get(e, (1, 1)) for e, _ in den_l]
        fuentes[item] = (
            ",".join(f"{e},{p:g}" for e, p in pnj_l),
            ",".join(f"{e},{p:g}" for e, p in obj_l),
            ",".join(map(str, sorted(f["vende"]))),
            ",".join(map(str, sorted(f["mision"]))), ",".join(map(str, sorted(f["elegir"]))),
            ",".join(f"{e},{p:g}" for e, p in den_l),
            ",".join(map(str, sorted(f["fabrica"]))),
            ",".join(f"{a},{p:g}" for a, p in sorted(f["pesca"].items(), key=lambda x: (-x[1], x[0]))),
            mundo,
            ",".join(",".join(map(str, x)) for x in objc if x[1:] != (1, 1, 1, 1)),
            ",".join(",".join(map(str, x)) for x in pnjc if x[1:] != (1, 1)),
            ",".join(",".join(map(str, x)) for x in denc if x[1:] != (1, 1)))
    out["fuentes"] = {i: t for i, t in fuentes.items() if any(t)}

    # --- objetos del mundo: tipo y clase ---------------------------------------
    obj_info = {}
    for e in d.get("objetos_mundo", {}):
        r = gt.get(e)
        if not r:
            continue
        tipo = int(r.get("type") or 0)
        lid = r.get("data1") or 0
        clase = 0
        botin = gl.get(lid, {}) if tipo == 3 and lid else {}
        if tipo == 25:
            clase = 4
        elif tipo == 2:
            clase = 5
        elif tipo == 19:
            clase = 6
        elif tipo == 3:
            if any(i in MENAS for i in botin):
                clase = 3
            elif any(int(_c(it.get(i, {}), "bag_family", "bagfamily")) == 6 for i in botin):
                clase = 2
            elif botin:
                clase = 1
        if clase:
            obj_info[e] = (tipo, clase)
    out["obj_info"] = obj_info

    # --- pools: «uno de estos» --------------------------------------------------
    pools = {}
    if v and "pool_template" in hay[v]:
        tope = {r["entry"]: int(r.get("max_limit") or 0) for r in filas(v, "pool_template")}
        madre = {r["pool_id"]: r["mother_pool"] for r in filas(v, "pool_pool")} if "pool_pool" in hay[v] else {}
        ent_pnj, ent_obj = defaultdict(set), defaultdict(set)
        guid_pnj = {r["guid"]: r.get("id") or 0 for r in filas(v, "creature")}
        guid_obj = {r["guid"]: r.get("id") or 0 for r in filas(v, "gameobject")}
        miembros = defaultdict(set)
        for tabla_, guids, signo in (("pool_creature", guid_pnj, 1), ("pool_gameobject", guid_obj, -1)):
            for r in filas(v, tabla_):
                e = guids.get(r["guid"]) or 0
                if e > 0:
                    p = r["pool_entry"]
                    p = madre.get(p, p)  # (los grupos de vetas: el pool madre junta varios)
                    miembros[p].add(signo * e)
        for p, refs in miembros.items():
            if len(refs) >= 2:
                pools[p] = (max(1, tope.get(p, 1) or 1), sorted(refs))
    out["pools"] = pools

    # --- mazmorras ------------------------------------------------------------
    maz = {}
    if v and "map_template" in hay[v]:
        mapas = plantillas(v, "map_template")
        it_cm = {r["map"]: r for r in filas(cm, "instance_template")} if cm and "instance_template" in hay[cm] else {}
        trig = {r["id"]: r for r in filas(v, "areatrigger_template")} if "areatrigger_template" in hay[v] else {}
        entradas = defaultdict(list)
        for r in filas(v, "areatrigger_teleport"):
            t = trig.get(r["id"])
            if t and t["map_id"] in CONTINENTES and r["target_map"] not in CONTINENTES:
                entradas[r["target_map"]].append((t["map_id"], round(t["x"]), round(t["y"]), round(t["z"]), int(r.get("required_level") or 0)))
        jefes = defaultdict(list)
        if cm and "instance_dungeon_encounters" in hay[cm]:
            cierra = {r["entry"]: r["creditEntry"] for r in cm.execute(
                "select entry, creditEntry from instance_encounters where creditType = 0 and creditEntry > 0")}
            for r in cm.execute("select Id, MapId, EncounterIndex from instance_dungeon_encounters where Difficulty = 0"):
                jefes[r[1]].append((int(r[2]), int(r[0]), int(cierra.get(r[0], 0))))
        areas = defaultdict(set)
        if "area_template" in hay[v]:
            for r in filas(v, "area_template"):
                if r["map_id"] not in CONTINENTES:
                    areas[r["map_id"]].add(r["entry"])
        # misiones de cada instancia: su zona es un área de la instancia, o lo que
        # piden matar/juntar solo está ahí dentro (o lo sueltan PNJ de ahí dentro)
        solo_en = {}
        for e, pts in d.get("pnj", {}).items():
            ms = {p[0] for p in pts}
            if len(ms) == 1:
                solo_en[e] = next(iter(ms))
        misiones = defaultdict(set)
        for q, m in d.get("misiones", {}).items():
            for mp, ars in areas.items():
                if m.get("area") in ars:
                    misiones[mp].add(q)
            ob = m.get("objetivos", [])
            for k in range(0, len(ob) - 2, 3):
                t, i = ob[k], ob[k + 1]
                if t == MATAR and solo_en.get(i) not in (None, 0, 1):
                    misiones[solo_en[i]].add(q)
                elif t == OBJETO:
                    f = rec.get(i)
                    dentro_de = {solo_en.get(e) for e in (f["pnj"] if f else {}) if f["pnj"][e] > 0}
                    dentro_de.discard(None)
                    if len(dentro_de) == 1 and not dentro_de & CONTINENTES:
                        misiones[next(iter(dentro_de))].add(q)
        for mp, r in mapas.items():
            tipo = int(r.get("map_type") or 0)
            if tipo not in (1, 2) or mp in CONTINENTES:
                continue
            ic = it_cm.get(mp, {})
            lmin, lmax = int(ic.get("levelMin") or ic.get("levelmin") or 0), int(ic.get("levelMax") or ic.get("levelmax") or 0)
            maz[mp] = (tipo, lmin, lmax, int(r.get("player_limit") or 0),
                       "|".join(",".join(map(str, e)) for e in sorted(set(entradas.get(mp, ())))),
                       ",".join(f"{o}:{enc}:{npc}" for o, enc, npc in sorted(jefes.get(mp, ()))),
                       ",".join(map(str, sorted(misiones.get(mp, ())))),
                       ",".join(map(str, sorted(areas.get(mp, ())))))
    out["mazmorras"] = maz
    # 1.5.7 (H2): dónde apareces al entrar a cada mazmorra (el destino de areatrigger_teleport desde un
    # continente o desde otra instancia: Alanegra se entra desde la Cumbre), para el plano (planos()).
    dentro_de = defaultdict(set)
    for c in bases:
        if "areatrigger_teleport" not in hay[c]:
            continue
        trig_c = {r["id"]: r for r in filas(v, "areatrigger_template")} if v and "areatrigger_template" in hay[v] else {}
        for r in filas(c, "areatrigger_teleport"):
            t = trig_c.get(r["id"])
            mp = r["target_map"]
            if (t is None or t["map_id"] != mp) and mp not in CONTINENTES:
                dentro_de[mp].add((round(r["target_position_x"]), round(r["target_position_y"]), round(r["target_position_z"])))
        break  # (la base que manda; CMaNGOS no trae areatrigger_template)
    out["entradas_dentro"] = {mp: sorted(s) for mp, s in dentro_de.items()}
    # --- 1.5.7: el contenido nuevo (domar, armas, bolsas, especializaciones, reputación, fiestas)
    out.update(contenido(v, cm, bases, hay, it, st, ct, d, ensenan, recetas, efectos))
    return out


def fiestas(c, hay) -> dict:
    """1.4.9 (R19): evento de la base -> número de fiesta del juego (`holiday` > 0)."""
    if "game_event" not in hay:
        return {}
    return {r["entry"]: int(r["holiday"]) for r in filas(c, "game_event") if (r.get("holiday") or 0) > 0}


def eventos_de(c, hay, tabla, fiesta_de) -> dict:
    """1.4.9 (R19): guid -> {fiestas} de los puntos que solo APARECEN en una fiesta
    (evento > 0 con número de fiesta). Un evento sin fiesta (la pesca de los domingos,
    los cambios de guardia...) no cuenta."""
    out = defaultdict(set)
    if tabla not in hay:
        return out
    for r in filas(c, tabla):
        ev = r.get("event") or 0
        if ev > 0 and ev in fiesta_de:
            out[r["guid"]].add(fiesta_de[ev])
    return out


BOTIN_MIN = 1.0   # % : lo de menos (lo que sueltan todos, «de todo el mundo») no va
BOTIN_TOPE = 40   # objetos por jefe, de más probable a menos


def _probabilidades(filas_):
    """[(fila, %)] de un pedazo de tabla de botín: en un grupo (groupid > 0) los de
    probabilidad 0 se reparten por igual lo que dejan los demás (así lo hace el servidor)."""
    out, grupos_ = [], defaultdict(list)
    for r in filas_:
        g = r.get("groupid") or 0
        if g:
            grupos_[g].append(r)
        else:
            out.append((r, abs(r["chanceorquestchance"] or 0)))
    for g, rs in grupos_.items():
        fijo = sum(abs(r["chanceorquestchance"] or 0) for r in rs)
        ceros = [r for r in rs if not (r["chanceorquestchance"] or 0)]
        parte = max(0.0, 100 - fijo) / len(ceros) if ceros else 0
        for r in rs:
            ch = abs(r["chanceorquestchance"] or 0)
            out.append((r, ch if ch else parte))
    return out


def veces(p: float, n) -> float:
    """1.4.7 (C16): % de que salga al menos una vez en n tiradas de p %: 1-(1-p)^n."""
    n = max(1, int(n or 1))
    p = min(100.0, max(0.0, p)) / 100
    return 100 * (1 - (1 - p) ** n)


def _cuantos(r) -> tuple:
    """1.5.5 (H2): cuántos deja una fila de botín cada vez que sale (mincount..maxcount, 1 como poco)."""
    a = max(1, int(r.get("mincountorref") or 1))
    return a, max(a, int(r.get("maxcount") or a))


def probabilidades_botin(filas_, ref, cuantos: dict | None = None) -> dict:
    """{objeto: %} de un pedazo de tabla de botín: directo y por referencias (un nivel).
    Con los grupos (_probabilidades) y, en una referencia, su `maxcount` = cuántas veces
    se tira la tabla referida (el servidor tira la fila una vez y luego la referencia
    maxcount veces). El % negativo = de misión (solo en lo directo). El mejor por objeto.
    1.5.5 (H2): con `cuantos` (un dict), anota ahí {objeto: (mín, máx)}: cuántos deja la fila
    que dio ese mejor % cada vez que sale (en una referencia, los de su fila referida)."""
    mejor = {}
    for r, ch in _probabilidades(filas_):
        mc = r["mincountorref"] or 0
        if mc < 0:
            for s, sch in _probabilidades([x for x in ref.get(-mc, ()) if (x["mincountorref"] or 0) >= 0]):
                p = veces(sch, r.get("maxcount")) * (ch or 100) / 100
                i = s["item"]
                if p > abs(mejor.get(i, 0)):
                    mejor[i] = p
                    if cuantos is not None:
                        cuantos[i] = _cuantos(s)
        else:
            i = r["item"]
            p = -ch if (r["chanceorquestchance"] or 0) < 0 else ch
            if abs(p) >= abs(mejor.get(i, 0)):
                mejor[i] = p
                if cuantos is not None:
                    cuantos[i] = _cuantos(r)
    return mejor


def botin_de(filas_, ref, it):
    """[(objeto, %)] de un jefe: directo y por referencias (un nivel). El % negativo = de misión."""
    mejor = {i: p for i, p in probabilidades_botin(filas_, ref).items() if i in it}
    lista = [(i, round(p, 1)) for i, p in mejor.items() if p < 0 or p >= BOTIN_MIN]
    lista.sort(key=lambda x: (-abs(x[1]), x[0]))
    return lista[:BOTIN_TOPE]


def plantillas_ids(*bases) -> dict:
    """Los ids que existen en las bases: {"pnj": set, "obj": set, "objeto": set}."""
    out = {"pnj": set(), "obj": set(), "objeto": set()}
    for c in bases:
        if not c:
            continue
        for tipo, tabla in (("pnj", "creature_template"), ("obj", "gameobject_template"), ("objeto", "item_template")):
            out[tipo] |= {r[0] for r in c.execute(f"select entry from {tabla}")}
    return out


def revisar(d: dict, ids: dict | None = None) -> tuple[list, list]:
    """1.4.7 (R15): lo que no debe salir en el paquete. -> (errores, avisos).
    Errores (el paquete no se escribe): ids <= 0, un PNJ u objeto del mundo sin lugar,
    un % de botín fuera de 0-100. Avisos (se cuentan en la nota): objetivos, quién da
    o recibe y fuentes que apuntan a ids que no existen en las bases."""
    errores, avisos = [], []
    for clave in ("misiones", "pnj", "objetos_mundo", "objetos", "botin", "pnj_info", "vende", "objetos_info",
                  "pnj_fiesta", "obj_fiesta"):
        malos = [i for i in d.get(clave, {}) if not isinstance(i, int) or i <= 0]
        if malos:
            errores.append(f"{clave}: {len(malos)} ids <= 0 (ej. {malos[:3]})")
    for clave in ("pnj", "objetos_mundo"):
        vacios = [i for i, v in d.get(clave, {}).items() if not v]
        if vacios:
            errores.append(f"{clave}: {len(vacios)} sin lugar (ej. {vacios[:3]})")
    fuera = []
    for i, r in d.get("objetos", {}).items():
        for e, p in list(r.get("pnj", ())) + list(r.get("obj", ())):
            if not (0 <= p <= 100):
                fuera.append((i, e, p))
    for e, lista in d.get("botin", {}).items():
        fuera += [(e, i, p) for i, p in lista if abs(p) > 100]
    if fuera:
        errores.append(f"{len(fuera)} % de botín fuera de 0-100 (ej. {fuera[:3]})")
    # 1.4.8 (R16/R17): niveles y precios con sentido; lo que se vende, ids > 0.
    malos = [i for i, v in d.get("pnj_info", {}).items() if not (0 <= v[0] <= 4 and 0 <= v[1] <= v[2] <= 255 and v[6] >= 0)]
    if malos:
        errores.append(f"pnj_info: {len(malos)} con rango, niveles o tiempo sin sentido (ej. {malos[:3]})")
    malos = [i for i, v in d.get("objetos_info", {}).items() if v[3] < 0 or v[4] < 0 or v[5] < 1 or v[6] < 1]
    if malos:
        errores.append(f"objetos_info: {len(malos)} con precios o pilas sin sentido (ej. {malos[:3]})")
    malos = [e for e, t in d.get("vende", {}).items() if any(i <= 0 or n < 0 for i, n in t)]
    if malos:
        errores.append(f"vende: {len(malos)} comerciantes con objetos <= 0 (ej. {malos[:3]})")
    # 1.4.9 (R19): una fiesta es un número del juego (> 0) y el PNJ u objeto existe.
    for clave, base in (("pnj_fiesta", "pnj"), ("obj_fiesta", "objetos_mundo")):
        malos = [i for i, f in d.get(clave, {}).items() if not f or any((not isinstance(x, int)) or x <= 0 for x in f) or not d.get(base, {}).get(i)]
        if malos:
            errores.append(f"{clave}: {len(malos)} sin fiesta o sin lugar (ej. {malos[:3]})")
    for q, m in d.get("misiones", {}).items():
        for g in m.get("antes_una", ()):
            if len(g) < 2:
                errores.append(f"misiones: {q} tiene un grupo «una de» con menos de dos")
                break
    if ids:
        sin = defaultdict(int)
        for q, m in d.get("misiones", {}).items():
            ob = m.get("objetivos", [])
            for k in range(0, len(ob) - 2, 3):
                t, i = ob[k], ob[k + 1]
                if (t == MATAR and i not in ids["pnj"]) or (t == USAR and i not in ids["obj"]) or (t == OBJETO and i not in ids["objeto"]):
                    sin["objetivos"] += 1
            for i in list(m.get("inicio", ())) + list(m.get("fin", ())):
                if (i > 0 and i not in ids["pnj"]) or (i < 0 and -i not in ids["obj"]):
                    sin["quién da o recibe"] += 1
        for i, r in d.get("objetos", {}).items():
            sin["fuentes"] += sum(1 for e, _ in r.get("pnj", ()) if e not in ids["pnj"])
            sin["fuentes"] += sum(1 for e, _ in r.get("obj", ()) if e not in ids["obj"])
        avisos += [f"{k}: {n} apuntan a ids que no existen en las bases" for k, n in sin.items() if n]
    return errores, avisos


# ---------------------------------------------------------------------------
# Lo que Alfa aprendió en Forever (1.4.7): tools/aprendido.json (1.7.2: en git; antes, fuentes/datos/aprendido.json)
# ---------------------------------------------------------------------------
APRENDIDO = RAIZ / "tools" / "aprendido.json"
NIVEL_ANTES = 5
PNJ_FOREVER = 200000  # (los números de PNJ propios de Forever; como Alfa_Nucleo/Aprende.lua)
RAZAS_BANDO = {1: 1 + 4 + 8 + 64, 2: 2 + 16 + 32 + 128}  # (toda la facción, como las máscaras de las bases)
CAMPOS_MISION = {"nivel": 0, "min": 0, "razas": 0, "clases": 0, "inicio": [], "fin": [], "con_objeto": [], "antes": [],
                 "activa_antes": [], "exclusiva": 0, "objetivos": [], "area": 0, "oficio": [], "limite": 0, "entrega_obj": [],
                 "antes_una": []}


def _entero(v):
    try:
        i = int(v)
    except (TypeError, ValueError):
        return None
    return i


def _puntos(v) -> list:
    """[[c, x, y], ...] -> [(c, x, y)] con números; lo que no sirve se salta."""
    out = []
    for p in v if isinstance(v, list) else ():
        if isinstance(p, (list, tuple)) and len(p) >= 3:
            c = _entero(p[0])
            try:
                x, y = round(float(p[1]), 1), round(float(p[2]), 1)
            except (TypeError, ValueError):
                continue
            if c is not None and c >= 0 and math.isfinite(x) and math.isfinite(y):
                out.append((c, x, y))
    return out


def llamados(d: dict, a: dict) -> set:
    """1.7.2 (25): los PNJ aprendidos que las bases conocen y no ponen en ningún lado: los llama alguien (el esbirro de
    un brujo, el gusano de un objeto, los de un evento). Donde los viste no es donde viven. Se queda el que sirve para
    algo: lo pide o lo da una misión, soltó botín, vende o enseña."""
    conocidos = set()
    for base, col in (("vmangos", "entry"), ("cmangos", "Entry")):
        c = abrir(base)
        if c:
            conocidos |= {int(x[0]) for x in c.execute(f"select distinct {col} from creature_template")}
    sirve = {e for e in map(_entero, list(a.get("botin") or {}) + list(a.get("roles") or {}) + list(a.get("vende") or {})) if e}
    for m in d["misiones"].values():
        ob = m.get("objetivos") or []
        sirve.update(ob[k + 1] for k in range(0, len(ob) - 2, 3) if ob[k] == 1)
        sirve.update(m.get("inicio") or ())
        sirve.update(m.get("fin") or ())
    return {i for i in map(_entero, a.get("pnj") or {}) if i in conocidos and not d["pnj"].get(i) and i not in sirve}


def sumar_aprendido(d: dict, ruta: pathlib.Path = APRENDIDO) -> dict:
    """Suma lo aprendido (lo escribe tools/aprende.py desde el WTF; formato en
    docs/notas-1.4.7/b.md) a lo de las bases. Las bases mandan: lo aprendido entra
    donde ellas no tienen nada (misión, PNJ, objeto o campo vacío) y, en PNJ y
    objetos del mundo, los lugares a más de RADIO de todos los conocidos (Forever
    movió o agregó). 1.5.5: un PNJ de un solo lugar en las bases que en Forever está
    en otro se queda solo con el de Forever (el juego gana). -> cuántos de cada cosa entraron."""
    cuenta = defaultdict(int)
    if not ruta.exists():
        return dict(cuenta)
    try:
        a = json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        print(f"AVISO: {ruta.name} no se pudo leer ({e}); sigo sin lo aprendido")
        return dict(cuenta)
    if not isinstance(a, dict):
        return dict(cuenta)
    for qs, m in (a.get("misiones") or {}).items():
        q = _entero(qs)
        if not q or q <= 0 or not isinstance(m, dict):
            continue
        nueva = q not in d["misiones"]
        # 1.7.2 (25): una que las bases no traen entra cuando se sabe quién la da y quién la recibe; a medias no le
        # sirve a nadie (y el juego de cada quien la sigue aprendiendo).
        if nueva and not (m.get("inicio") and m.get("fin")):
            cuenta["misiones a medias (no entran)"] += 1
            continue
        base = d["misiones"].setdefault(q, {k: (list(v) if isinstance(v, list) else v) for k, v in CAMPOS_MISION.items()})
        for k, vacio in CAMPOS_MISION.items():
            # tools/aprende.py escribe los nombres de AlfaDatos en el juego (conObjeto, entregaObj...)
            if k == "antes_una":  # (grupos «una de»: solo de las bases)
                continue
            v = m.get(k)
            if v is None and "_" in k:
                partes = k.split("_")
                v = m.get(partes[0] + "".join(p.capitalize() for p in partes[1:]))
            if v is None or base.get(k):
                continue
            if isinstance(vacio, list):
                v = [i for i in (_entero(x) for x in (v if isinstance(v, list) else [])) if i is not None]
            else:
                v = _entero(v) or 0
            if v:
                base[k] = v
                cuenta["campos de misión"] += not nueva
        # 1.7.2 (25): de qué facción es una misión que las bases no traen (tools/aprende.py «bando»)
        if nueva and not base.get("razas") and _entero(m.get("bando")) in RAZAS_BANDO:
            base["razas"] = RAZAS_BANDO[_entero(m.get("bando"))]
            cuenta["misiones nuevas con su facción"] += 1
        # 1.7.2 (26): y desde qué nivel (el juego no lo dice: lo normal en las clásicas; Ap.ANTES_DE_NIVEL)
        if nueva and not base.get("min") and base.get("nivel"):
            base["min"] = max(1, base["nivel"] - NIVEL_ANTES)
        # 1.8.1 (punto 9): lo que da (fijo y a elegir) y las bases no dicen: el juego lo enseñó en la ventana de la misión
        # o te lo puso en las bolsas al entregarla (aprende.py «recompensas» y «elegir»: [objeto, ...]). Entra después de
        # lo de las bases, como [objeto, 1, ...]: de ahí salen las fuentes de cada objeto (armar_extra).
        for k in ("recompensas", "elegir"):
            v = [i for i in (_entero(x) for x in (m.get(k) if isinstance(m.get(k), list) else [])) if i and i > 0]
            if not v:
                continue
            ya = base.setdefault(k, [])
            tiene = set(ya[0::2])
            for i in v:
                if i not in tiene:
                    ya += [i, 1]
                    tiene.add(i)
                    cuenta["recompensas aprendidas"] += 1
        # 1.5.6 (pedido del equipo 5, F1): dónde se cumple cada objetivo de una misión aprendida
        # («zonas»: { "<k>": [[c, x, y], ...] }, "0" = donde el mapa del juego pone los objetivos;
        # formato del equipo 6 en docs/notas-1.5.6/forever.md). Solo va a alfa_datos.json (tools/guias.py
        # lo lee: lugar_aprendido); el paquete del juego no lo lleva.
        z = m.get("zonas")
        if isinstance(z, dict) and z and not base.get("zonas"):
            base["zonas"] = {str(k): [list(p)[:3] for p in v if isinstance(p, (list, tuple)) and len(p) >= 3]
                             for k, v in z.items() if isinstance(v, list)}
            cuenta["misiones con zonas"] += 1
        cuenta["misiones nuevas"] += nueva
    de_paso = llamados(d, a)
    for clave in ("pnj", "objetos_mundo"):
        for s, v in (a.get(clave) or {}).items():
            i = _entero(s)
            pts = _puntos(v)
            if not i or i <= 0 or not pts:
                continue
            if clave == "pnj" and i in de_paso:
                cuenta["pnj de paso, sin lugar"] += 1
                continue
            ya = d[clave].setdefault(i, [])
            if not ya:
                cuenta[f"{clave} nuevos"] += 1
            # 1.5.5 (lo del juego gana): un PNJ que las bases ponen en UN solo lugar y en Forever
            # está en otro (a más de RADIO): Forever lo movió; su lugar de las bases se va.
            elif clave == "pnj" and len(ya) == 1 and all(m != ya[0][0] or math.hypot(x - ya[0][1], y - ya[0][2]) > RADIO
                                                         for m, x, y in pts):
                ya.clear()
                cuenta["pnj movidos en Forever"] += 1
            for m, x, y in pts:
                if not any(m == m2 and math.hypot(x - x2, y - y2) <= RADIO for m2, x2, y2 in ya):
                    ya.append((m, x, y))
                    cuenta[f"lugares de {clave}"] += 1
    # 1.5.3 (Subir Desuello): las criaturas de Forever que se aprendieron en el juego
    # (tipo, niveles, rango y si se desuellan) van a pnj_info donde las bases no
    # tienen nada (campos 1-3 y 9-10; lo demás vacío). Un aprendido.json viejo no trae «criaturas».
    # 1.5.4 (desollables de verdad): campo 10 = 1 solo si alguien la desolló en el juego
    # (tú o dos lobos: aprende.py «desollable»: 1); una bestia vista y sin desollar va con
    # 2 («por confirmar»: Subir Desuello la cuenta con menos peso; un lector de antes solo
    # mira el 1, así que el ESQUEMA no cambia); lo demás, 0. Si las bases ya traen la
    # criatura sin botín de desuello y en Forever sí se desolló, pasa a 1 (es lo que el
    # juego dijo; nada más de lo aprendido pisa a las bases).
    info = d.setdefault("pnj_info", {})
    for s, c in (a.get("criaturas") or {}).items():
        i = _entero(s)
        if not i or i <= 0 or not isinstance(c, dict) or i in de_paso:
            continue
        if i in info:
            v = info[i]
            if _entero(c.get("desollable")) == 1 and len(v) >= 10 and v[9] != 1:
                info[i] = tuple(v[:9]) + (1,) + tuple(v[10:])
                cuenta["desollables confirmadas en el juego"] += 1
            continue
        tipo = _entero(c.get("tipo"))
        nivel = c.get("nivel") if isinstance(c.get("nivel"), list) else []
        n1 = _entero(nivel[0]) if len(nivel) > 0 else None
        n2 = _entero(nivel[1]) if len(nivel) > 1 else n1
        rango = _entero(c.get("rango")) or 0
        if not (n1 and n2 and 1 <= n1 <= n2 <= 255) or not 0 <= rango <= 4:
            continue
        tipo = tipo if tipo and 1 <= tipo <= 15 else None
        # 1.5.5: «desollable»: 0 (nadie la pudo desollar y a alguien el juego le dijo que no
        # se deja) -> 0, aunque sea bestia: sale de la caza.
        d_ = _entero(c.get("desollable"))
        desuella = 1 if d_ == 1 else (0 if d_ == 0 else (2 if tipo == 1 else 0))
        info[i] = (rango, n1, n2, 0, None, None, 0, None, tipo, desuella)
        cuenta["criaturas"] += 1
        if desuella == 2:
            cuenta["bestias por confirmar"] += 1
        elif d_ == 0 and tipo == 1:
            cuenta["bestias que no se desuellan"] += 1
    for s, r in (a.get("objetos") or {}).items():
        i = _entero(s)
        if not i or i <= 0 or not isinstance(r, dict):
            continue
        base = d["objetos"].setdefault(i, {"pnj": [], "obj": [], "vende": []})
        for k in ("pnj", "obj"):
            tiene = {e for e, _ in base[k]}
            for par in r.get(k) or ():
                if isinstance(par, (list, tuple)) and len(par) >= 2:
                    e = _entero(par[0])
                    try:
                        p = float(par[1])
                    except (TypeError, ValueError):
                        continue
                    if e and e > 0 and e not in tiene and 0 <= p <= 100:
                        base[k].append((e, round(p, 2)))
                        tiene.add(e)
                        cuenta["fuentes de objetos"] += 1
        for e in (_entero(x) for x in (r.get("vende") or ())):
            if e and e > 0 and e not in base["vende"]:
                base["vende"] = sorted(set(base["vende"]) | {e})
                cuenta["comerciantes"] += 1
    # 1.5.5 (H2): lo que vende cada comerciante en Forever (Alfa_Nucleo/Aprende.lua lo anota al abrir
    # su ventana: solo los ids de los objetos, sin precios ni existencias; tools/aprende.py lo junta
    # en «vende»: { "<pnj>": [objeto, ...] }). Se suma a lo de las bases (nunca quita): entra en
    # «vende» (por comerciante, maxcount 0 = no se sabe) y en «objetos» (los de misión), y armar_extra
    # lo lleva a las fuentes de cada objeto (AlfaDatos.FuentesDe(item).vende, AD.VendedoresDe).
    tienda = d.setdefault("vende", {})
    for s, l in (a.get("vende") or {}).items():
        e = _entero(s)
        if not e or e <= 0 or not isinstance(l, list):
            continue
        ya = {i for i, _ in tienda.get(e, ())}
        nuevos = [i for i in (_entero(x) for x in l) if i and i > 0 and i not in ya]
        if not nuevos:
            continue
        if e not in tienda:
            cuenta["comerciantes de Forever"] += 1
        tienda[e] = sorted(list(tienda.get(e, ())) + [(i, 0) for i in set(nuevos)])
        cuenta["objetos que venden en Forever"] += len(set(nuevos))
        for i in set(nuevos):
            o = d["objetos"].get(i)
            if o is not None and e not in o["vende"]:
                o["vende"] = sorted(set(o["vende"]) | {e})
    return dict(cuenta)


def sumar_mazmorras_aprendidas(d: dict, extra: dict, ruta: pathlib.Path = APRENDIDO) -> dict:
    """1.5.6 (pedido del equipo 6, F4): los jefes de las mazmorras de Forever que Alfa aprendió al
    jugarlas (tools/aprende.py: «mazmorras», «encuentros» y «botin»; formato en
    docs/notas-1.5.6/forever.md). Las bases mandan: entran solo donde ellas no traen nada.
      * mazmorras[mapa].jefes -> el campo de jefes de su línea (orden:encuentro:PNJ, el orden desde 0
        como el de las bases); una mazmorra que las bases no conocen (las de Forever: 2959, 2998,
        2999, 3065) entra con sus niveles (los de sus jefes), 5 jugadores y sin entradas;
      * encuentros -> d["encuentros"] (AlfaDatos.JefeDeEncuentro);
      * botin -> d["botin"] de esos jefes (% = veces que salió / veces que se abrió), si las bases no
        traen botín de ese PNJ.
    Sin el archivo o sin esas claves (un aprendido.json viejo), no hace nada. -> cuántos entraron."""
    cuenta = defaultdict(int)
    if not ruta.exists():
        return dict(cuenta)
    try:
        a = json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return dict(cuenta)
    if not isinstance(a, dict):
        return dict(cuenta)
    maz = extra.setdefault("mazmorras", {})
    jefes_aprendidos = set()
    for s, m in (a.get("mazmorras") or {}).items():
        mapa = _entero(s)
        if not mapa or mapa <= 0 or mapa in CONTINENTES or not isinstance(m, dict):
            continue
        js = []
        for j in m.get("jefes") or ():
            if not isinstance(j, dict):
                continue
            npc, enc, orden = _entero(j.get("npc")), _entero(j.get("encuentro")) or 0, _entero(j.get("orden"))
            if npc and npc > 0:
                niv = j.get("nivel") if isinstance(j.get("nivel"), list) else []
                js.append((orden if orden is not None else len(js) + 1, max(0, enc), npc,
                           [x for x in (_entero(n) for n in niv) if x and 0 < x < 256]))
        if not js:
            continue
        js.sort(key=lambda x: (x[0], x[2]))
        base = min(o for o, _, _, _ in js)
        texto = ",".join(f"{o - base}:{enc}:{npc}" for o, enc, npc, _ in js)
        jefes_aprendidos |= {npc for _, _, npc, _ in js}
        if mapa in maz:
            v = list(maz[mapa])
            if not v[5]:
                v[5] = texto
                maz[mapa] = tuple(v)
                cuenta["mazmorras con jefes aprendidos"] += 1
        else:
            niveles = [n for _, _, _, ns in js for n in ns]
            maz[mapa] = (1, min(niveles) if niveles else 0, max(niveles) if niveles else 0, 5, "", texto, "", "")
            cuenta["mazmorras de Forever"] += 1
        cuenta["jefes aprendidos"] += len(js)
    enc = d.setdefault("encuentros", {})
    for s, npc in (a.get("encuentros") or {}).items():
        e, n = _entero(s), _entero(npc)
        if e and e > 0 and n and n > 0 and e not in enc:
            enc[e] = n
            jefes_aprendidos.add(n)
            cuenta["encuentros"] += 1
    botin = d.setdefault("botin", {})
    for s, b in (a.get("botin") or {}).items():
        npc = _entero(s)
        if not npc or npc not in jefes_aprendidos or botin.get(npc) or not isinstance(b, dict):
            continue
        veces = _entero(b.get("veces")) or 0
        if veces <= 0:
            continue
        lista_ = []
        for si, n in (b.get("objetos") or {}).items():
            i, k = _entero(si), _entero(n)
            if i and i > 0 and k and k > 0:
                lista_.append((i, round(min(100.0, k * 100.0 / veces), 1)))
        lista_.sort(key=lambda x: (-x[1], x[0]))
        if lista_:
            botin[npc] = lista_[:BOTIN_TOPE]
            cuenta["botín de jefes aprendidos"] += 1
    return dict(cuenta)


def sumar_entradas_aprendidas(extra: dict, fr: dict, ruta: pathlib.Path = APRENDIDO) -> int:
    """1.5.7 (H5, con el equipo 3): la entrada de una mazmorra que Alfa aprendió en Forever
    (aprendido.json «mazmorras»[mapa].entrada = [uiMapID, x, y], x e y de 0 a 100; tools/aprende.py)
    pasa al mundo con el marco de ese mapa (tools/mapas.json) y entra en la línea de su mazmorra,
    solo si las bases no traen ninguna (las de Forever). -> cuántas entraron."""
    if not ruta.exists():
        return 0
    try:
        a = json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return 0
    maz, n = extra.setdefault("mazmorras", {}), 0
    for s, m in ((a.get("mazmorras") or {}) if isinstance(a, dict) else {}).items():
        mapa = _entero(s)
        e = m.get("entrada") if isinstance(m, dict) else None
        if not mapa or mapa in CONTINENTES or not (isinstance(e, list) and len(e) >= 3):
            continue
        ui, x, y = _entero(e[0]), e[1], e[2]
        f = fr.get(ui) if ui else None
        try:
            x, y = float(x) / 100, float(y) / 100
        except (TypeError, ValueError):
            continue
        if not f or not (0 <= x <= 1 and 0 <= y <= 1) or int(f["c"]) not in CONTINENTES:
            continue
        wx = f["top"] - y * (f["top"] - f["bottom"])
        wy = f["left"] - x * (f["left"] - f["right"])
        v = list(maz.get(mapa) or (1, 0, 0, 5, "", "", "", ""))
        if v[4]:
            continue
        v[4] = f"{int(f['c'])},{round(wx)},{round(wy)},0,0"
        maz[mapa] = tuple(v)
        n += 1
    return n


def comparar_bases(v: dict, c: dict) -> str:
    """1.4.8 (C18): VMaNGOS contra CMaNGOS, antes de juntarlas. Dice cuánto se
    parecen (para saber de quién fiarse) y da ejemplos de lo que difiere."""
    L = ["## VMaNGOS contra CMaNGOS\n",
         "Antes de juntarlas: lo que trae cada base y cuánto coinciden. Manda VMaNGOS (con su `patch` de la 1.12);"
         " de CMaNGOS solo entra lo que VMaNGOS no tiene.\n",
         "| Datos | VMaNGOS | CMaNGOS | En las dos | Solo VMaNGOS | Solo CMaNGOS |", "|---|---|---|---|---|---|"]
    for k in ("misiones", "pnj", "objetos_mundo", "objetos", "botin", "pnj_info", "vende", "objetos_info"):
        a, b = set(v.get(k, {})), set(c.get(k, {}))
        L.append(f"| {k} | {len(a)} | {len(b)} | {len(a & b)} | {len(a - b)} | {len(b - a)} |")
    L.append("")
    ambas = sorted(set(v["misiones"]) & set(c["misiones"]))

    def pct(x, n):
        return f"{100 * x / n:.1f} %" if n else "—"
    campos = (("nivel", "nivel"), ("nivel mínimo", "min"), ("razas", "razas"), ("quién la da", "inicio"),
              ("quién la recibe", "fin"), ("objetivos", "objetivos"), ("antes", "antes"), ("una de", "antes_una"),
              ("en el diario", "activa_antes"))
    L.append("| Dato de misión | Igual | Distinto |")
    L.append("|---|---|---|")
    ejemplos = {}
    for nombre, k in campos:
        dif = [q for q in ambas if v["misiones"][q].get(k) != c["misiones"][q].get(k)]
        L.append(f"| {nombre} | {len(ambas) - len(dif)} ({pct(len(ambas) - len(dif), len(ambas))}) | {len(dif)} |")
        if dif:
            ejemplos[nombre] = [(q, v["misiones"][q].get(k), c["misiones"][q].get(k)) for q in dif[:5]]
    L.append("")
    for nombre, ej in ejemplos.items():
        if nombre in ("quién la da", "objetivos", "antes"):
            L.append(f"Ejemplos de «{nombre}» distinto (misión: VMaNGOS → CMaNGOS):")
            L += [f"- {q}: {a} → {b}" for q, a, b in ej]
            L.append("")
    # Lugares de los PNJ que están en las dos: ¿a cuántas yardas queda el grupo
    # de la otra base? (el mismo mapa del mundo)
    dist = []
    for i in sorted(set(v["pnj"]) & set(c["pnj"]))[:4000]:
        gv, gc = grupos(v["pnj"][i]), grupos(c["pnj"][i])
        for m, x, y, _, _ in gv:
            ds = [math.hypot(x - x2, y - y2) for m2, x2, y2, _, _ in gc if m2 == m]
            if ds:
                dist.append(min(ds))
    if dist:
        dist.sort()
        L.append(f"Lugares de PNJ (hasta 4000 en las dos): de cada grupo de VMaNGOS al de CMaNGOS más cercano, mediana "
                 f"{dist[len(dist) // 2]:.0f} yd, 90 % por debajo de {dist[int(len(dist) * 0.9)]:.0f} yd ({len(dist)} grupos).\n")
    return "\n".join(L)


def juntar(a: dict, b: dict) -> tuple[dict, dict]:
    """VMaNGOS primero; de CMaNGOS solo lo que falte. Devuelve también cuántos vinieron de cada una."""
    cuenta = {}
    # 1.4.9 (R19): la fiesta de un PNJ u objeto viene de la base de la que salieron
    # sus lugares (VMaNGOS los tiene permanentes: CMaNGOS no lo hace «de fiesta»).
    de_a = {"pnj_fiesta": set(a.get("pnj", ())), "obj_fiesta": set(a.get("objetos_mundo", ()))}
    for k in a:
        if k not in b:
            cuenta[k] = (len(a[k]), 0)
            continue
        solo_b = {i: v for i, v in b[k].items() if i not in a[k] and i not in de_a.get(k, ())}
        cuenta[k] = (len(a[k]), len(solo_b))
        a[k].update(solo_b)
    return a, cuenta


# ---------------------------------------------------------------------------
# Del mundo al mapa
# ---------------------------------------------------------------------------

REJILLA: dict = {}  # uiMapID del continente -> (lado, filas): la zona en cada punto, medida en el juego
CONTINENTE, ZONA, MAZMORRA = 2, 3, 4


def marcos() -> dict:
    """uiMapID -> marco del mapa (coordenadas del mundo), de tools/mapas.json: lo que Alfa midió
    en el juego con /alfa mapas (tools/mapas.py), con la rejilla de la zona en cada punto de
    cada continente. 1.5.0 (oleada 3): sin respaldo de Polestar; sin el archivo, no se arma nada."""
    propio = RAIZ / "tools" / "mapas.json"
    if not propio.exists():
        raise SystemExit("Falta tools/mapas.json (los marcos de los mapas): en el juego, /alfa mapas; "
                         "luego .venv/Scripts/python -I tools/mapas.py")
    m = json.loads(propio.read_text(encoding="utf-8"))
    lado = int(m.get("lado") or 400)
    REJILLA.clear()
    for k, filas in (m.get("rejilla") or {}).items():
        REJILLA[int(k)] = (lado, filas)
    return {int(k): v for k, v in m["marcos"].items()}


def dentro(f: dict, x: float, y: float):
    """(%x, %y) de un punto del mundo en el marco f, de 0 a 1, o None si cae fuera."""
    ancho, alto = f["left"] - f["right"], f["top"] - f["bottom"]
    if ancho <= 0 or alto <= 0:
        return None
    px, py = (f["left"] - y) / ancho, (f["top"] - x) / alto
    return (px, py) if 0 <= px <= 1 and 0 <= py <= 1 else None


def zona_en(filas, lado, px, py) -> int:
    """Lo mismo que N.Mapas.ZonaEn (Alfa_Nucleo/Mapas.lua): la zona de la rejilla en ese punto."""
    j = min(lado - 1, int(py * lado))
    if j >= len(filas) or not isinstance(filas[j], str):
        return 0
    i, cuenta = min(lado - 1, int(px * lado)), 0
    for parte in filas[j].split(","):
        z, v = parte.split("*")
        cuenta += int(v)
        if i < cuenta:
            return int(z)
    return 0


# ---------------------------------------------------------------------------
# 1.5.8 (destinos): el terreno del juego en cada lugar (tools/casc.py, el juego instalado)
# ---------------------------------------------------------------------------
# La zona de un lugar era la de la rejilla de /alfa mapas (C_Map.GetMapInfoAtPosition del mapa del
# continente: 400 x 400 casillas, 60-90 yd cada una, y los marcos rectangulares de cada zona): un 3,6 %
# de los lugares salía en otra zona (docs/notas-1.5.8/analisis-coordenadas.md, C4: el Campamento
# Rebelde de Tuercespina «en Bosque del Ocaso», Cima del Trueno «en Mulgore»). La del juego es la del
# área del trozo de terreno (MCNK, 33 yd) donde está el lugar, subiendo por AreaTable hasta un área con
# mapa (UiMapAssignment.AreaID). Forjaz y Entrañas son edificios (WMO): su terreno dice Dun Morogh y
# Tirisfal; un lugar en su marco que no está sobre el terreno (su z) es de la capital.
# La altura (el 5.º número del lugar): en un continente, la de los lugares que no están sobre el
# terreno (un piso de un edificio, un puente, bajo tierra): sin ella, el buscador de caminos no sabe en
# qué piso está el destino (Ventormenta, Entrañas, Forjaz: analisis-caminos.md, C5). Solo números.
CAPITALES = (1453, 1454, 1455, 1456, 1457, 1458)  # uiMapID: Ventormenta, Orgrimmar, Forjaz, Cima del Trueno, Darnassus, Entrañas
FUERA_TERRENO = 6.0  # yd: más lejos que esto del terreno, el lugar está en un piso (edificio, puente, bajo tierra)
RADIO_ALTURA = 15    # yd: en un continente solo llevan altura los grupos de un lugar (o casi): un PNJ, un buzón
UIMAP_ASIGNACION = 1957219  # FileDataID de UiMapAssignment en el cliente 1.60.1 (casc.tabla_completa lo confirma por su hash)
TERRENO = None  # Terreno() cuando main() puede leer el juego; sin él, la rejilla como antes


class Terreno:
    """El área (AreaTable) y la altura del terreno en un punto de un continente, y el mapa (uiMapID) de un
    área. Lee del juego instalado solo los trozos MCNK de los pedazos que hacen falta (su área, su altura
    y sus huecos). en(mapa, x, y) -> (área, altura | None si es un hueco) | None; mapa_de(área) -> uiMapID | None."""

    def __init__(self, c=None):
        sys.path.insert(0, str(RAIZ / "tools"))
        import casc
        import senderos_terreno as AT
        self.AT = AT
        self.c = c or casc.Casc()
        self.ped, self.adt = {}, {}
        area = self.c.tabla_por_nombre("AreaTable")  # [nombre, nombre, continente, padre, ...]
        self.padre = {int(k): int(f[3] or 0) for k, f in area.items()}
        casc.TABLAS.setdefault("UiMapAssignment", UIMAP_ASIGNACION)
        self.asignacion = casc.tabla_completa(self.c, "UiMapAssignment")
        por = defaultdict(set)
        for f in self.asignacion.values():  # [UiMin, UiMax, Region, id, UiMapID, orden, mapa, área, ...]
            ui, ar = int(f[4]), int(f[7])
            if ar and ui != 947:
                por[ar].add(ui)
        self.de_area = {a: min(s) for a, s in por.items()}  # (Isla Zephras: 2521 y 2665 tienen la misma: la primera)

    def mapa_de(self, area):
        """El mapa del área o de la primera que la contiene (AreaTable.padre) que tenga uno."""
        a, vueltas = area, 0
        while a and vueltas < 10:
            if a in self.de_area:
                return self.de_area[a]
            a, vueltas = self.padre.get(a, 0), vueltas + 1
        return None

    def _pedazo(self, mapa, A, B):
        k = (mapa, A, B)
        if k in self.adt:
            return self.adt[k]
        if mapa not in self.ped:
            self.ped[mapa] = self.AT.pedazos(self.c, mapa)
        f = self.ped[mapa].get((A, B))
        out = None
        if f:
            import struct
            d = self.c.leer_id(f[0])
            out = {}
            for tag, p, n in self.AT.trozos(d):
                if tag != b"MCNK":
                    continue
                flags, ix, iy = struct.unpack_from("<III", d, p)
                area = struct.unpack_from("<I", d, p + 0x34)[0]
                z0 = struct.unpack_from("<f", d, p + 0x70)[0]
                if flags & 0x10000:
                    huecos = ("fino", struct.unpack_from("<Q", d, p + 0x14)[0])
                else:
                    huecos = ("grueso", struct.unpack_from("<H", d, p + 0x3C)[0])
                alto = None
                for stag, sp, sn in self.AT.trozos(d, p + 128, p + n):
                    if stag == b"MCVT":
                        alto = struct.unpack_from("<145f", d, sp)
                        break
                out[(iy, ix)] = (area, z0, alto, huecos)
        self.adt[k] = out
        return out

    def en(self, mapa, x, y):
        AT = self.AT
        A, B = int(math.floor(32 - y / AT.T)), int(math.floor(32 - x / AT.T))
        t = self._pedazo(mapa, A, B)
        if not t:
            return None
        X0, Y0 = AT.esquina(A, B)
        rr = min(15, max(0, int((X0 - x) // AT.CH)))
        cc = min(15, max(0, int((Y0 - y) // AT.CH)))
        trozo = t.get((rr, cc))
        if not trozo:
            return None
        area, z0, alto, (clase, h) = trozo
        U = AT.CH / 8.0
        fr = min(7.999, max(0.0, (X0 - x) / U - rr * 8))  # al sur, en cuadros del trozo
        fc = min(7.999, max(0.0, (Y0 - y) / U - cc * 8))  # al este
        r0, c0 = int(fr), int(fc)
        hueco = (h >> (r0 * 8 + c0)) & 1 if clase == "fino" else (h >> ((r0 // 2) * 4 + c0 // 2)) & 1
        if hueco or not alto:
            return area, None
        # (cada fila de MCVT: 9 vértices de afuera y 8 centros; el cuadro, cuatro triángulos con su centro)
        za, zb = alto[r0 * 17 + c0], alto[r0 * 17 + c0 + 1]
        zc, zd = alto[(r0 + 1) * 17 + c0], alto[(r0 + 1) * 17 + c0 + 1]
        zm = alto[r0 * 17 + 9 + c0]
        return area, z0 + altura_cuadro(za, zb, zc, zd, zm, fr - r0, fc - c0)


def altura_cuadro(za, zb, zc, zd, zm, u, v):
    """La altura en (u al sur, v al este, de 0 a 1) de un cuadro del terreno: cuatro triángulos que
    se juntan en su centro (zm); a, b al norte (oeste, este) y c, d al sur."""
    if u <= v and u <= 1 - v:
        (x1, y1, z1), (x2, y2, z2) = (0.0, 0.0, za), (0.0, 1.0, zb)
    elif u >= v and u >= 1 - v:
        (x1, y1, z1), (x2, y2, z2) = (1.0, 0.0, zc), (1.0, 1.0, zd)
    elif v < u:
        (x1, y1, z1), (x2, y2, z2) = (0.0, 0.0, za), (1.0, 0.0, zc)
    else:
        (x1, y1, z1), (x2, y2, z2) = (0.0, 1.0, zb), (1.0, 1.0, zd)
    x3, y3 = 0.5, 0.5
    det = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
    if det == 0:
        return zm
    l1 = ((y2 - y3) * (u - x3) + (x3 - x2) * (v - y3)) / det
    l2 = ((y3 - y1) * (u - x3) + (x1 - x3) * (v - y3)) / det
    return l1 * z1 + l2 * z2 + (1 - l1 - l2) * zm


def fuera_del_terreno(mapa, x, y, z, ter=None):
    """True si el lugar (con su altura z) no está sobre el terreno: un piso, un puente, bajo tierra o un
    hueco del terreno. None si no se sabe (sin juego, sin altura o fuera de los pedazos)."""
    ter = ter or TERRENO
    if not ter or z is None or mapa not in CONTINENTES:
        return None
    t = ter.en(mapa, x, y)
    if not t:
        return None
    return t[1] is None or abs(z - t[1]) > FUERA_TERRENO or varios_pisos(mapa, x, y)


_FINO = {}


def varios_pisos(mapa, x, y):
    """1.5.10: ¿hay varios pisos ahí en el mapa a pie (algo bajo un puente, en una casa de dos pisos)? Entonces el lugar
    lleva su altura aunque esté sobre el terreno: sin ella, la flecha puede acabar en el piso que no es."""
    if mapa not in _FINO:
        sys.path.insert(0, str(RAIZ / "tools"))
        import senderos
        import senderos_leer
        rutas = senderos.archivos_lua(mapa) if mapa in senderos.PAQUETES else []
        _FINO[mapa] = (senderos, senderos_leer.Fino.de_archivos(mapa, rutas)) if rutas else None
    if not _FINO[mapa]:
        return False
    sd, fino = _FINO[mapa]
    R, C = int(math.floor(2048 - x / sd.CEL)), int(math.floor(2048 - y / sd.CEL))
    for dr in (-1, 0, 1):
        for dc in (-1, 0, 1):
            zs = [fino.info(R + dr, C + dc, k)[0] for k in fino.capas(R + dr, C + dc)]
            zs = [v for v in zs if v is not None]
            if len(zs) > 1 and max(zs) - min(zs) > FUERA_TERRENO:
                return True
    return False


def marcos_del_juego(ter) -> dict:
    """1.5.8: el marco de cada mapa (uiMapID -> {c, top, left, bottom, right}) como lo trae el cliente
    (UiMapAssignment: la región del mundo y la parte del mapa que cubre, extendida a 0-1)."""
    import struct

    def fl(u):
        return struct.unpack("<f", struct.pack("<I", int(u) & 0xFFFFFFFF))[0]
    out = {}
    for f in ter.asignacion.values():
        ui = int(f[4])
        umin, umax, reg = [fl(v) for v in f[0]], [fl(v) for v in f[1]], [fl(v) for v in f[2]]
        if ui == 947 or umax[0] == umin[0] or umax[1] == umin[1]:
            continue
        x0, y0, _z0, x1, y1, _z1 = reg  # norte mín, oeste mín, ..., norte máx, oeste máx
        wy_u, wx_v = (y0 - y1) / (umax[0] - umin[0]), (x0 - x1) / (umax[1] - umin[1])
        left, top = y1 - umin[0] * wy_u, x1 - umin[1] * wx_v
        out[ui] = {"c": int(f[6]), "top": top, "left": left, "bottom": top + wx_v, "right": left + wy_u}
    return out


def revisar_marcos(fr: dict, ter, tope: float = 1.0) -> list:
    """1.5.8: tools/mapas.json (lo que midió /alfa mapas) contra el cliente (UiMapAssignment). -> avisos:
    un mapa que se movió más de `tope` yd, uno del juego que no está medido y uno medido que el juego ya no
    trae. Así una actualización de Forever que mueva un mapa se ve sin entrar al juego."""
    juego = marcos_del_juego(ter)
    avisos = []
    for ui in sorted(juego):
        g, m = juego[ui], fr.get(ui)
        if not m:
            avisos.append(f"el mapa {ui} (continente {g['c']}) está en el juego y no en tools/mapas.json: /alfa mapas")
            continue
        d = max(abs(float(m[k]) - g[k]) for k in ("top", "left", "bottom", "right"))
        if int(m["c"]) != g["c"] or d > tope:
            avisos.append(f"el mapa {ui} se movió {d:.1f} yd respecto de tools/mapas.json: /alfa mapas")
    for ui in sorted(fr):
        if ui not in juego and fr[ui].get("tipo", ZONA) >= ZONA:
            avisos.append(f"el mapa {ui} de tools/mapas.json ya no está en el juego")
    return avisos


def zona_terreno(fr: dict, mapa: int, x: float, y: float, z=None, ter=None):
    """La zona (uiMapID) que el juego le da a un lugar de un continente: la del área de su trozo de
    terreno; en el marco de una capital que es edificio (Forjaz, Entrañas), la capital si el lugar no
    está sobre el terreno. -> uiMapID | None (sin juego o sin área con mapa)."""
    ter = ter or TERRENO
    if not ter or mapa not in CONTINENTES:
        return None
    t = ter.en(mapa, x, y)
    if not t:
        return None
    ui = ter.mapa_de(t[0])
    if ui not in CAPITALES and z is not None and (t[1] is None or abs(z - t[1]) > FUERA_TERRENO):
        for cap in CAPITALES:
            f = fr.get(cap)
            if f and int(f["c"]) == mapa and dentro(f, x, y):
                return cap
    return ui


def a_mapa(fr: dict, mapa: int, x: float, y: float, z=None):
    """El mapa de un punto del mundo: (uiMapID, %x, %y) o None.
    1.5.8 (destinos): con el juego instalado, la zona de su terreno (zona_terreno; z, la altura del
    lugar, decide las capitales que son edificio). Si no, con la rejilla medida, la zona que dice el
    juego en ese punto; si no, el mapa más chico que lo contiene (zonas y mazmorras; nunca un pedazo
    más chico)."""
    zt = zona_terreno(fr, mapa, x, y, z)
    if zt:
        f = fr.get(zt)
        q = f and int(f["c"]) == mapa and dentro(f, x, y)
        if q:
            return zt, round(q[0] * 100, 1), round(q[1] * 100, 1)
    for cont, (lado, filas) in REJILLA.items():
        f = fr.get(cont)
        if not f or int(f["c"]) != mapa:
            continue
        p = dentro(f, x, y)
        if not p:
            continue
        z = zona_en(filas, lado, *p)
        fz = fr.get(z)
        q = fz and dentro(fz, x, y)
        if q:
            return z, round(q[0] * 100, 1), round(q[1] * 100, 1)
    mejor = None
    for ui, f in fr.items():
        if int(f["c"]) != mapa or f.get("tipo", ZONA) not in (ZONA, MAZMORRA):
            continue
        p = dentro(f, x, y)
        if p:
            area = (f["left"] - f["right"]) * (f["top"] - f["bottom"])
            if mejor is None or area < mejor[0]:
                mejor = (area, ui, round(p[0] * 100, 1), round(p[1] * 100, 1))
    return mejor and mejor[1:]


def _centro(pts):
    n = len(pts)
    cx, cy = sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n
    return cx, cy, max(math.hypot(px - cx, py - cy) for px, py in pts)


def _partir(m, pts, hondo=0):
    """1.4.9 (C20): un grupo de radio mayor que 2·RADIO se parte en dos (dos semillas: el
    punto más lejos del centro y el más lejos de ese; 8 vueltas de «al más cercano») y
    cada mitad igual, hasta que quepan. Siempre el mismo resultado (sin azar)."""
    cx, cy, r = _centro(pts)
    if r <= 2 * RADIO or len(pts) < 2 or hondo > 12:
        return [(m, round(cx, 1), round(cy, 1), round(r), len(pts))]
    a = max(pts, key=lambda p: math.hypot(p[0] - cx, p[1] - cy))
    b = max(pts, key=lambda p: math.hypot(p[0] - a[0], p[1] - a[1]))
    ca, cb = a, b
    lado_a, lado_b = pts, []
    for _ in range(8):
        lado_a = [p for p in pts if math.hypot(p[0] - ca[0], p[1] - ca[1]) <= math.hypot(p[0] - cb[0], p[1] - cb[1])]
        lado_b = [p for p in pts if math.hypot(p[0] - ca[0], p[1] - ca[1]) > math.hypot(p[0] - cb[0], p[1] - cb[1])]
        if not lado_a or not lado_b:
            break
        ca, cb = _centro(lado_a)[:2], _centro(lado_b)[:2]
    if not lado_a or not lado_b:
        return [(m, round(cx, 1), round(cy, 1), round(r), len(pts))]
    return _partir(m, lado_a, hondo + 1) + _partir(m, lado_b, hondo + 1)


DESNIVEL, DESNIVEL_YD = 25, 150  # yd (1.6.2): lugares de lo mismo a esta altura y distancia: sobre el terreno llevan su altura
ALTURA_GRUPO = 15  # yd (1.6.2): dos puntos fuera del terreno a más altura que esto son otro piso, otro lugar


def grupos(puntos, piso=None, con_piso=False):
    """Junta puntos cercanos (yardas del mundo): [(mapa, x, y, radio, n)].
    1.4.9 (C20): los de radio mayor que 2·RADIO (una cadena de puntos que fue
    arrastrando el centro) se parten (_partir).
    1.6.2: con `piso(m, x, y)` -> altura si el punto no está sobre el terreno (una mina, una cueva, un
    piso), si no None: un punto solo se junta con un grupo del mismo piso (los dos sobre el terreno, o
    los dos fuera a ALTURA_GRUPO yd o menos). Antes la veta de la mina y la del cerro de encima, a 20 yd,
    eran un solo lugar con una sola altura, y la flecha llevaba a una de las dos al piso que no era.
    1.6.2 (Valle de Pruebas): con `con_piso`, cada grupo lleva un 6.º valor: la altura de su piso (la del
    primer punto) o None si es del terreno."""
    out = []
    for m, x, y in puntos:
        z = piso(m, x, y) if piso else None
        for g in out:
            if g[0] == m and math.hypot(g[1] / g[4] - x, g[2] / g[4] - y) <= RADIO and (
                    (z is None) == (g[6] is None) and (z is None or abs(z - g[6]) <= ALTURA_GRUPO)):
                g[1] += x; g[2] += y; g[4] += 1; g[5].append((x, y))
                break
        else:
            out.append([m, x, y, 0, 1, [(x, y)], z])
    res = []
    for m, sx, sy, _, n, pts, zg in out:
        res += [t + (zg,) for t in _partir(m, pts)] if con_piso else _partir(m, pts)
    return res


HISTO = (30, 60, 120, 240)  # yardas: los cortes del histograma de radios (C20)


def histograma_radios(d) -> dict:
    """1.4.9 (C20): {"pnj": [n <= 30, <= 60, <= 120, <= 240, más], "objetos_mundo": [...]}."""
    out = {}
    for clave in ("pnj", "objetos_mundo"):
        cubetas = [0] * (len(HISTO) + 1)
        for pts in d.get(clave, {}).values():
            for g in grupos(pts):
                r = g[3]
                k = next((j for j, corte in enumerate(HISTO) if r <= corte), len(HISTO))
                cubetas[k] += 1
        out[clave] = cubetas
    return out


def texto_histograma(h: dict) -> str:
    cab = ["≤ %d yd" % c for c in HISTO] + ["más de %d yd" % HISTO[-1]]
    filas_ = ["| Grupos | " + " | ".join(cab) + " |", "|---|" + "---:|" * len(cab)]
    for clave, cub in h.items():
        filas_.append(f"| {clave} | " + " | ".join(str(x) for x in cub) + " |")
    return "\n".join(filas_)


# ---------------------------------------------------------------------------
# 1.4.9 (R73): el resumen, comparable entre corridas
# ---------------------------------------------------------------------------
RESUMEN = RAIZ / "tools" / "datos_resumen.json"
CAIDA, CRECE = 0.02, 0.20


def resumen_de(d, tam, histo) -> dict:
    cuentas = {k: len(v) for k, v in d.items() if isinstance(v, dict)}
    cuentas["lugares pnj"] = sum(sum(1 for _ in grupos(p)) for p in d.get("pnj", {}).values())
    cuentas["lugares objetos_mundo"] = sum(sum(1 for _ in grupos(p)) for p in d.get("objetos_mundo", {}).values())
    return {"esquema": ESQUEMA, "cuentas": dict(sorted(cuentas.items())), "paquete": dict(sorted(tam.items())),
            "radios": histo}


def comparar_resumen(viejo: dict | None, nuevo: dict) -> list:
    """-> avisos: cada cuenta (y cada archivo del paquete) que cayó más del 2 % o creció
    más del 20 % frente a la corrida anterior; lo que aparece o desaparece."""
    if not viejo:
        return []
    avisos = []
    for seccion in ("cuentas", "paquete"):
        a, b = viejo.get(seccion) or {}, nuevo.get(seccion) or {}
        for k in sorted(set(a) | set(b)):
            x, y = a.get(k), b.get(k)
            if x is None:
                avisos.append(f"{seccion} {k}: nuevo ({y})")
            elif y is None:
                avisos.append(f"{seccion} {k}: ya no está (antes {x})")
            elif x > 0 and y < x * (1 - CAIDA):
                avisos.append(f"{seccion} {k}: CAYÓ {100 * (x - y) / x:.1f} % ({x} -> {y})")
            elif x > 0 and y > x * (1 + CRECE):
                avisos.append(f"{seccion} {k}: CRECIÓ {100 * (y - x) / x:.1f} % ({x} -> {y})")
    return avisos


def guardar_resumen(nuevo: dict, ruta: pathlib.Path = RESUMEN) -> list:
    viejo = None
    if ruta.exists():
        try:
            viejo = json.loads(ruta.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            viejo = None
    avisos = comparar_resumen(viejo, nuevo)
    ruta.write_bytes((json.dumps(nuevo, ensure_ascii=False, indent=1, sort_keys=True) + "\n").encode("utf-8"))
    return avisos


def en_mapa(fr, puntos):
    """Grupos pasados a mapas: {uiMapID: [(%x, %y, radio_yd)]}; fuera de mapa, por número de mapa del mundo."""
    out = defaultdict(list)
    for m, x, y, r, n in grupos(puntos):
        p = a_mapa(fr, m, x, y)
        if p:
            out[p[0]].append((p[1], p[2], r))
        else:
            out[f"m{m}"].append((x, y, r))
    return dict(out)


# ---------------------------------------------------------------------------
# El paquete de Alfa (formato propio; lo leerá Alfa_Datos en la fase 3)
# ---------------------------------------------------------------------------

def lista(v):
    return ",".join(str(x) for x in v)


PAQUETE = RAIZ / "src" / "Alfa_Datos"
TOC = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Datos
## Notes: Los datos propios de Alfa: misiones, PNJ, objetos del mundo, de dónde sale cada objeto de misión y el botín de los jefes.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa_Nucleo
## LoadOnDemand: 1
## Category: Alfa

Misiones.lua
Pnj.lua
ObjetosMundo.lua
Objetos.lua
Botin.lua
Mazmorras.lua
Contenido.lua
Metas.lua
Historia.lua
Indices.lua
"""
LEEME = """# Alfa_Datos

Los datos propios de Alfa (1.4.6, fase 3 de docs/PLAN-SIN-POLESTAR.md). Los arma
`python -I tools/datos.py` desde dos bases libres de servidores; no se editan a mano.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números, lugares y relaciones (ids, coordenadas del mundo, quién da y recibe
cada misión, qué suelta qué, qué suelta cada jefe y qué encuentro cierra, qué vende
cada comerciante y a qué precio, el rango y los niveles de cada PNJ). Ningún
texto de Blizzard: los nombres los da el juego.
Historia.lua (1.5.6) sale del juego instalado, no de las bases: las líneas de historia
de Forever y las zonas de sus misiones (solo ids y coordenadas; tools/casc.py).
En Mazmorras.lua (1.5.7), «encuentros_juego» y los jefes de las mazmorras de Forever
también salen del juego instalado (DungeonEncounter: solo números de encuentro, mapa y
orden); «planos» y Contenido.lua (domar, armas, bolsas, especializaciones, reputación,
fiestas) salen de las bases. Metas.lua (1.7.2, tools/metas.py) también: dónde se hace, o cómo
se consigue, lo que pide una misión y los demás archivos no dicen.
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
"""


def piso_de(zs):
    """1.6.2: para grupos(): la altura de un punto de un continente si no está sobre el terreno, si no None."""
    if not zs:
        return None

    def piso(m, x, y):
        z = zs.get((m, x, y)) if m in CONTINENTES else None
        return z if z is not None and fuera_del_terreno(m, x, y, z) else None
    return piso


def lugares(puntos, zs=None, fr=None):
    """Grupos en coordenadas del mundo: «mapa,x,y,radio|...» (el juego los pasa a cada mapa).
    1.5.0 (C22): fuera de los continentes, «mapa,x,y,radio,altura»: la altura del punto más
    cercano al centro del grupo (para escoger el piso de una mazmorra).
    1.5.0 (ESQUEMA 5, paridad): en un continente, «mapa,x,y,radio,,zona»: la zona que lo
    contiene (solo cuando cambia respecto del lugar anterior de la misma línea; 0 = sin zona) (a_mapa: la que dijo el juego en esa casilla de la rejilla de /alfa mapas, si su
    marco lo contiene; si no, el mapa más chico que lo contiene). Con ella, AlfaDatos.EnMapa
    pasa el lugar al mapa de esa zona sin preguntarle al juego en cada punto.
    1.5.8 (destinos, con el juego instalado: TERRENO): la zona es la de su terreno (a_mapa con la
    altura) y un lugar de un continente que no está sobre el terreno lleva su altura:
    «mapa,x,y,radio,altura[,zona]» (el mismo 5.º número que en las instancias; ESQUEMA 5 igual)."""
    out = []
    ultima = None  # la zona va solo cuando cambia (la mayoría de los PNJ viven en una sola)
    gs = []
    for m, x, y, r, n, zg in grupos(puntos, piso_de(zs), con_piso=True):
        z = None
        if zs:
            # (1.6.2: de un grupo de un piso, la altura de sus puntos; no la de otro piso más cerca del centro)
            cerca = [(math.hypot(px - x, py - y), pz) for (pm, px, py), pz in zs.items()
                     if pm == m and (zg is None or abs(pz - zg) <= ALTURA_GRUPO)]
            if cerca:
                z = min(cerca)[1]
        # 1.5.8 (destinos): en un continente, la altura solo si el lugar es de un punto y no está sobre
        # el terreno (con el juego instalado; si no, como antes: nunca)
        # 1.6.2 (Valle de Pruebas): o si todo el grupo es de un piso fuera del terreno (grupos() ya no junta
        # pisos): los escórpidos sobre la guarida, en un grupo de 25 yd, no traían altura y la flecha
        # llevaba al piso de la guarida, debajo de ellos.
        if m not in CONTINENTES:
            alt = z
        elif zg is not None:
            alt = z
        else:
            alt = z if r <= RADIO_ALTURA and fuera_del_terreno(m, x, y, z) else None
        gs.append([m, x, y, r, z, alt])
    # 1.6.2 (Valle de Pruebas): un lugar sobre el terreno lleva su altura si otro lugar de lo mismo a DESNIVEL_YD
    # o menos está a más de DESNIVEL de altura (una meseta y su llano): así la guía cobra la subida al escoger
    # dónde ir (MotorPasos.lua, subida). En todos, +157 KB; así, solo donde cambia la elección.
    for g in gs:
        m, x, y, z = g[0], g[1], g[2], g[4]
        if g[5] is None and z is not None and m in CONTINENTES and any(
                h is not g and h[0] == m and h[4] is not None and abs(h[4] - z) > DESNIVEL
                and math.hypot(h[1] - x, h[2] - y) <= DESNIVEL_YD for h in gs):
            g[5] = round(z)
    for m, x, y, r, z, alt in gs:
        texto = f"{m},{round(x)},{round(y)},{r}" + (f",{alt}" if alt is not None else "")
        if fr and m in CONTINENTES:
            dm = a_mapa(fr, m, x, y, z)
            zona = dm[0] if dm else 0  # (0: sin zona; el juego decide)
            if zona != ultima:
                texto += f",{zona}" if alt is not None else f",,{zona}"
                ultima = zona
        out.append(texto)
    return "|".join(out)


def escribir(ruta: pathlib.Path, texto: str) -> None:
    ruta.write_bytes(texto.encode("utf-8"))  # siempre LF, como el resto de src/


# ---------------------------------------------------------------------------
# 1.5.6 (R1, R2, idea A): los índices al revés, hechos aquí y no en el juego.
# Antes los armaba Alfa en el juego: el primer pedido (entregar la primera misión,
# el primer comerciante) congelaba ~0,12 s y dejaba 22 MB de basura
# (DatosPropios.lua, indices()), y abrir la Enciclopedia armaba los suyos en ~3 s
# (tareas «registros» y «misiones»: 74 MB y 30 MB). Ahora viajan en el paquete
# («alreves», «roles» y «alreves_obj») y en el juego solo se leen.
# ---------------------------------------------------------------------------
# alreves (Alfa_Datos): por id, sus campos (cada uno es «qid,qid,...» en orden de id):
#   1 las que da el PNJ id         2 las que recibe el PNJ id
#   3 las que da el objeto del mundo id   4 las que recibe el objeto del mundo id
#   5 las que siguen a la misión id (la piden antes)   6 las del grupo excluyente id
#   7 las que piden juntar el objeto id   8 las que piden matar al PNJ id
#   9 las que empieza el objeto id (con_objeto)
#  10 las de la zona id (uiMapID, donde se toman; en orden de nivel y de id)
#  11 (1.8.1, punto 17) las que también se toman en la zona id, de otro PNJ u objeto que las da (o de otro lugar del
#     mismo): su zona del campo 10 es otra. AD.MisionesDeZona(mapa, true) junta las dos (el minimapa: la misión
#     con varios que la dan sale en todas sus zonas); sin el true, solo la 10, como antes.
ALREVES_CAMPOS = 11


def zona_de_mision(d, r, fr, zs=None):
    """La zona (uiMapID) donde se toma una misión, como la calcula la Enciclopedia en el
    juego (Alfa_Enciclopedia/Datos.lua, zonaDe): el primer lugar del primer PNJ u objeto
    que la da (si no tiene, el que la recibe). Solo cuando ese lugar es de un continente
    y el paquete sabe su zona (la que pone lugares(): 1.5.8, la de su terreno; con zs, las alturas
    de cada ref, la misma que el paquete en las capitales que son edificio); si no,
    None y el juego la calcula (AlfaDatos.MisionesSinZona)."""
    for refs in (r["inicio"], r["fin"]):
        for ref in refs:
            pts = d["pnj"].get(ref) if ref > 0 else d["objetos_mundo"].get(-ref)
            if not pts:
                continue
            m, x, y, _r, _n = grupos(pts, piso_de((zs or {}).get(ref)))[0]  # (1.6.2: como lugares())
            if fr and m in CONTINENTES:
                zi = (zs or {}).get(ref)
                cerca = [(math.hypot(px - x, py - y), pz) for (pm, px, py), pz in (zi or {}).items() if pm == m]
                dm = a_mapa(fr, m, x, y, min(cerca)[1] if cerca else None)
                return dm[0] if dm and dm[0] else None
            return None
    return None


def zonas_de_mision(d, r, fr, zs=None) -> set:
    """1.8.1 (punto 17): todas las zonas (uiMapID) donde se toma una misión: cada lugar de cada PNJ u objeto que la
    da, en un continente, con la zona que le pondría lugares() (a_mapa con la altura más cercana de su piso)."""
    out = set()
    if not fr:
        return out
    for ref in r["inicio"]:
        pts = d["pnj"].get(ref) if ref > 0 else d["objetos_mundo"].get(-ref)
        if not pts:
            continue
        zi = (zs or {}).get(ref)
        for m, x, y, _r, _n in grupos(pts, piso_de(zi)):
            if m not in CONTINENTES:
                continue
            cerca = [(math.hypot(px - x, py - y), pz) for (pm, px, py), pz in (zi or {}).items() if pm == m]
            dm = a_mapa(fr, m, x, y, min(cerca)[1] if cerca else None)
            if dm and dm[0]:
                out.add(dm[0])
    return out


def alreves_misiones(d, fr, vende_ids, zs=None) -> tuple[list, list]:
    """1.5.6 (R1): lo mismo que armaba DatosPropios.lua (indices(): deMision y deObjeto),
    en el mismo orden (misiones de menor a mayor id). -> (líneas de «alreves», de «roles»).
    roles: 1 los PNJ que dan misiones, 2 los que las reciben (AlfaDatos.ConRol), 3 los
    comerciantes de objetos de misión (ConRol("vende")), 4 las misiones sin zona sabida."""
    t = defaultdict(lambda: [[] for _ in range(ALREVES_CAMPOS)])
    sin_zona = []

    def poner(i, k, q):
        if isinstance(i, int) and i > 0:
            t[i][k].append(q)
    for q in sorted(d["misiones"]):
        r = d["misiones"][q]
        for ref in r["inicio"]:
            poner(ref, 0, q) if ref > 0 else poner(-ref, 2, q)
        for ref in r["fin"]:
            poner(ref, 1, q) if ref > 0 else poner(-ref, 3, q)
        for a in r["antes"]:
            poner(abs(a), 4, q)
        for g in r.get("antes_una", ()):
            for a in g:
                poner(a, 4, q)
        if r["exclusiva"] and r["exclusiva"] > 0:
            poner(r["exclusiva"], 5, q)
        ob = r["objetivos"]
        for k in range(0, len(ob) - 1, 3):
            if not ob[k + 1]:  # 1.7.2: una de Forever de la que no se sabe qué pide
                continue
            if ob[k] == MATAR:
                poner(ob[k + 1], 7, q)
            elif ob[k] == OBJETO:
                poner(ob[k + 1], 6, q)
        for it in r["con_objeto"]:
            poner(it, 8, q)
        z = zona_de_mision(d, r, fr, zs)
        if z:
            poner(z, 9, q)
            for otra in sorted(zonas_de_mision(d, r, fr, zs) - {z}):
                poner(otra, 10, q)
        else:
            sin_zona.append(q)

    def nivel(q):
        n = d["misiones"][q]["nivel"]
        return n if n and n > 0 else 0
    for f in t.values():
        for k in (9, 10):
            if f[k]:
                f[k].sort(key=lambda q: (nivel(q), q))
    lineas = [f"{i}\t" + ";".join(lista(x) for x in t[i]).rstrip(";") for i in sorted(t)]
    da = sorted({ref for r in d["misiones"].values() for ref in r["inicio"] if ref > 0})
    recibe = sorted({ref for r in d["misiones"].values() for ref in r["fin"] if ref > 0})
    roles = [f"1\t{lista(da)}", f"2\t{lista(recibe)}", f"3\t{lista(sorted(vende_ids))}", f"4\t{lista(sin_zona)}"]
    return lineas, roles


# ---------------------------------------------------------------------------
# 1.5.6 (F2): las líneas de historia de Forever y las zonas de sus misiones, del juego instalado
# (tools/casc.py, solo leer): QuestLineXQuest (qué misiones van en cada línea y en qué orden),
# QuestPOIBlob (cada zona: la misión, su objetivo, el mapa) y QuestPOIPoint (los puntos de cada
# zona, en yardas del mundo). Solo ids y coordenadas: ningún texto del juego. Las bases de los
# servidores no las traen (son de Forever). Se guardan en fuentes/datos/historia_forever.json para
# volver a armar el paquete sin el juego.
# ---------------------------------------------------------------------------
HISTORIA = SALIDA / "historia_forever.json"
# El «objetivo» de cada zona: el índice del objetivo (0, 1, ...) o uno de estos dos (comprobado en las
# 3 líneas: la entrega de cada misión es el mismo lugar donde empieza la siguiente).
POI_INICIO, POI_ENTREGA = 32, -1


def historia_forever() -> dict:
    """-> {"lineas": {línea: [misión, ...] en orden}, "zonas": {misión: [[objetivo, uiMapID, continente,
    [[x, y], ...]], ...]}} del juego instalado (o, sin él, de la última vez)."""
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import casc
        c = casc.Casc()
        lxq = casc.tabla_completa(c, "QuestLineXQuest")
        blobs = casc.tabla_completa(c, "QuestPOIBlob")
        puntos = casc.tabla_completa(c, "QuestPOIPoint")
    except Exception as e:  # noqa: BLE001 (sin el juego instalado: lo de la última vez)
        if HISTORIA.exists():
            print(f"AVISO: no pude leer el juego ({e}); las líneas de historia salen de {HISTORIA.name}")
            return json.loads(HISTORIA.read_text(encoding="utf-8"))
        print(f"AVISO: no pude leer el juego ({e}) y no hay {HISTORIA.name}: sin líneas de historia")
        return {"lineas": {}, "zonas": {}}
    # QuestLineXQuest: [línea, misión, orden, ...]; QuestPOIBlob: [id, continente, uiMapID, ?, puntos,
    # misión, objetivo, objetivo de la misión, ...]; QuestPOIPoint: [id, x, y, z, ..., su zona (relación)]
    lineas = defaultdict(list)
    for k in sorted(lxq):
        f = lxq[k]
        lineas[int(f[0])].append((int(f[2]), int(f[1])))
    pts = defaultdict(list)
    for k in sorted(puntos):
        f = puntos[k]
        if f[-1] is not None:
            pts[int(f[-1])].append([int(f[1]), int(f[2])])
    zonas = defaultdict(list)
    for k in sorted(blobs):
        f = blobs[k]
        obj = f[6] - (1 << 32) if f[6] >= 1 << 31 else f[6]
        if pts.get(k):
            zonas[int(f[5])].append([int(obj), int(f[2]), int(f[1]), pts[k]])
    out = {"lineas": {str(l): [q for _, q in sorted(v)] for l, v in sorted(lineas.items())},
           "zonas": {str(q): v for q, v in sorted(zonas.items())}}
    HISTORIA.parent.mkdir(parents=True, exist_ok=True)
    HISTORIA.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    return out


def lineas_historia(h: dict) -> tuple[list, list]:
    """-> (líneas de «historia»: línea<TAB>misión,misión,... en orden; de «poi»: misión<TAB>
    objetivo,uiMapID,continente,x,y[,x,y...]|... (objetivo: 32 dónde empieza, -1 dónde se entrega,
    0, 1... cada objetivo; x, y en yardas del mundo, redondeadas))"""
    hi = [f"{l}\t{lista(q)}" for l, q in sorted(((int(k), v) for k, v in h.get("lineas", {}).items()))]
    po = []
    for q, zs in sorted(((int(k), v) for k, v in h.get("zonas", {}).items())):
        partes = [f"{o},{m},{c}," + lista(x for p in ps for x in (round(p[0]), round(p[1]))) for o, m, c, ps in zs]
        po.append(f"{q}\t" + "|".join(partes))
    return hi, po


# ---------------------------------------------------------------------------
# 1.5.7 (equipo 1, «mazmorras a fondo»; contrato en docs/notas-1.5.7/datos.md)
#   - encuentros_juego (H4, H6): los encuentros de jefe del juego instalado (DungeonEncounter, con
#     tools/casc.py) emparejados con los jefes de las bases; las 4 mazmorras de Forever con su lista.
#   - planos (H2): el plano esquemático de cada mazmorra (partes, niveles de altura, jefes y entradas
#     en yardas de la instancia).
#   - el contenido nuevo (C1-C5, C8): bestias domables y sus habilidades, maestros de armas, bolsas,
#     especializaciones de oficio, reputación por muerte y misiones de fiesta.
# Solo ids, números y lugares: ningún texto (los nombres los da el juego).
# ---------------------------------------------------------------------------
ENCUENTROS_JUEGO = SALIDA / "encuentros_juego.json"
FOREVER_MAZMORRAS = (2959, 2998, 2999, 3065)  # Dalaran, Sitio de Excavación, Ruinas de Lordaeron, Salón de los Señores Feudales
DIFICULTAD_NORMAL = {0, 1}  # (las demás del cliente son de otras temporadas: 198, 201, 215...)
COMO = {"id": 1, "par": 2, "orden": 3, "juego": 4, "solo": 5}


def encuentros_del_juego() -> dict:
    """1.5.7 (H4, H6): los encuentros de jefe del juego instalado (DungeonEncounter). De cada fila solo
    números: su mapa, dificultad, orden (OrderIndex), su bit en la copia de la instancia y «marca» (el
    número que el juego repite en el mismo jefe en cada dificultad: une los juegos de encuentros de una
    mazmorra). Sin el juego, lo de la última vez (fuentes/datos/encuentros_juego.json).
    -> {id: (mapa, dificultad, orden, bit, marca)}"""
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import casc
        c = casc.Casc()
        t = casc.tabla_completa(c, "DungeonEncounter")
        out = {}
        for rid, f in t.items():
            # [nombre (texto: no se lee), id, mapa, dificultad, orden, marca, bit, banderas, ..., mapa (relación)]
            if int(f[1]) != rid or (f[-1] is not None and int(f[-1]) != int(f[2])):
                raise ValueError("DungeonEncounter cambió de forma (fila %s)" % rid)
            mapa = int(f[2])
            if rid > 0 and mapa > 0:
                out[int(rid)] = (mapa, int(f[3]), int(f[4]), int(f[6] or 0) & 0x7FFF, int(f[5] or 0))
        if not out:
            raise ValueError("DungeonEncounter vacía")
    except Exception as e:  # noqa: BLE001 (sin el juego instalado: lo de la última vez)
        if ENCUENTROS_JUEGO.exists():
            print(f"AVISO: no pude leer el juego ({e}); los encuentros salen de {ENCUENTROS_JUEGO.name}")
            return {int(k): tuple(v) for k, v in json.loads(ENCUENTROS_JUEGO.read_text(encoding="utf-8")).items()}
        print(f"AVISO: no pude leer el juego ({e}) y no hay {ENCUENTROS_JUEGO.name}: sin encuentros del juego")
        return {}
    ENCUENTROS_JUEGO.parent.mkdir(parents=True, exist_ok=True)
    ENCUENTROS_JUEGO.write_text(json.dumps({str(k): list(v) for k, v in sorted(out.items())}, separators=(",", ":")),
                                encoding="utf-8")
    return out


def jefes_de(texto) -> list:
    """El campo de jefes de una línea de «mazmorras» («orden:encuentro:PNJ,...») -> [(orden, enc, npc)] en orden."""
    out = []
    for x in (texto or "").split(","):
        p = x.split(":")
        if len(p) == 3 and all(s.lstrip("-").isdigit() for s in p):
            out.append((int(p[0]), int(p[1]), int(p[2])))
    return sorted(out)


def emparejar_encuentros(extra: dict, d: dict, juego: dict) -> tuple[dict, dict]:
    """1.5.7 (H4, H6): cada encuentro del juego con su jefe de las bases.
      * «id»: el mismo número en el juego y en las bases;
      * «par»: otro número del juego con la misma «marca» (el mismo jefe en otra dificultad);
      * «orden»: lo que queda de la dificultad normal, por su orden, solo si hay tantos como jefes libres
        (antes se apartan los que el juego agregó al final: su bit es el mayor y su número va suelto,
        como 3676 en las Minas: esos van «solo» del juego, al final y sin contar);
      * «juego»: las 4 de Forever (las bases no las traen): n = su lugar en el orden del juego (el PNJ, si
        ya se aprendió y está en su línea de «mazmorras»). Su línea de «mazmorras» NO se toca: lo
        aprendido sigue como en la 1.5.6 y la lista del juego se lee con AlfaDatos.JefesMazmorra.
    Lo que no se puede emparejar con seguridad queda con n = 0 (Alfa_Mazmorras lo aprende al jugar).
    Los pares con PNJ entran también a d["encuentros"] (AlfaDatos.JefeDeEncuentro).
    -> ({id: (mapa, n, npc, encuentro de las bases, como, dificultad, solo)}, cuenta)"""
    maz = extra["mazmorras"]
    por_mapa = defaultdict(dict)
    for gid, r in juego.items():
        por_mapa[r[0]][gid] = r
    ej, cuenta = {}, defaultdict(int)
    for mp in FOREVER_MAZMORRAS:
        filas_ = sorted((r[2], gid) for gid, r in por_mapa.get(mp, {}).items() if r[1] in DIFICULTAD_NORMAL)
        if not filas_:
            continue
        ya = {enc: npc for _, enc, npc in jefes_de((maz.get(mp) or ("",) * 8)[5]) if enc > 0 and npc > 0}
        for k, (_, gid) in enumerate(filas_):
            ej[gid] = (mp, k + 1, ya.get(gid, 0), gid, COMO["juego"], juego[gid][1], 0)
        cuenta["jefes de Forever (del juego)"] += len(filas_)
    for mp in sorted(maz):
        if mp in FOREVER_MAZMORRAS or mp not in por_mapa:
            continue
        filas_ = por_mapa[mp]
        js = jefes_de(maz[mp][5])
        n_de = {enc: k + 1 for k, (_, enc, _) in enumerate(js)}
        par = {gid: (n_de[gid], "id") for gid in filas_ if gid in n_de}

        def propagar():
            hubo = True
            while hubo:
                hubo = False
                por_marca = {}
                for gid, (n, como) in sorted(par.items()):
                    m = filas_[gid][4]
                    if m:
                        por_marca.setdefault(m, (n, "par" if como == "id" else como))
                for gid, r in sorted(filas_.items()):
                    if gid not in par and r[4] and r[4] in por_marca:
                        par[gid] = por_marca[r[4]]
                        hubo = True
        propagar()
        libres = [k + 1 for k in range(len(js)) if k + 1 not in {n for n, _ in par.values()}]
        normales = [g for g, r in filas_.items() if g not in par and r[1] in DIFICULTAD_NORMAL]
        todos_n = [g for g, r in filas_.items() if r[1] in DIFICULTAD_NORMAL]
        solo = []
        while normales and len(normales) > len(libres):
            g = max(normales, key=lambda x: (filas_[x][3], x))
            otros = [x for x in todos_n if x != g]
            if any(filas_[x][3] >= filas_[g][3] for x in otros) or any(abs(x - g) <= 1 for x in otros):
                break
            normales.remove(g)
            todos_n.remove(g)
            solo.append(g)
        if libres and len(normales) == len(libres):
            for n, g in zip(libres, sorted(normales, key=lambda x: (filas_[x][2], x))):
                par[g] = (n, "orden")
        for k, g in enumerate(sorted(solo, key=lambda x: (filas_[x][2], x))):
            par[g] = (len(js) + k + 1, "solo")
        propagar()
        for gid, r in sorted(filas_.items()):
            n, como = par.get(gid, (0, None))
            npc = js[n - 1][2] if 0 < n <= len(js) else 0
            enc = js[n - 1][1] if 0 < n <= len(js) else 0
            ej[gid] = (mp, n, npc, enc, COMO.get(como, 0), r[1], 1 if como == "solo" else 0)
            cuenta[f"encuentros del juego por {como or 'emparejar'}"] += 1
            if npc > 0 and gid not in d.setdefault("encuentros", {}):
                d["encuentros"][gid] = npc
    return ej, dict(cuenta)


PLANO_ALA = 90.0   # yardas: criaturas y objetos a menos de esto (en el suelo y en altura) son la misma parte
PLANO_UNIR = 400.0  # yardas: una parte sin entrada se une a la más cercana si está a menos (la guarida de
                    # Sapphiron en Naxxramas, a ~1 200 yd y por teletransporte, queda aparte)
PLANO_PISO = 15.0  # yardas de altura: un salto mayor entre jefes (o la entrada) puede ser otro nivel...
PLANO_ENCIMA = 40.0  # ...pero solo si algo de un nivel queda encima de algo del otro (a menos de esto en el suelo)
PLANO_MARGEN = 0.08
PLANO_CELDA = 10.0  # (los puntos se juntan en celdas de 10 yd antes de agrupar: mismas partes, menos trabajo)


def _cerca(a: list, b: list) -> float:
    """La menor distancia en el suelo entre dos grupos de puntos (con muestras de hasta 400 de cada uno)."""
    a = a[::max(1, len(a) // 400)]
    b = b[::max(1, len(b) // 400)]
    return min((math.hypot(p[0] - q[0], p[1] - q[1]) for p in a for q in b), default=math.inf)


def _niveles(fijos: list) -> list:
    """Los niveles de altura de una parte: se corta donde la altura salta más de PLANO_PISO y luego se
    vuelven a juntar dos niveles seguidos si nada de uno queda encima de algo del otro (así una mazmorra
    que solo baja, como Gnomeregan, es un solo nivel, y las Minas tienen el barco encima de la caleta).
    -> [(z, zmin, zmax)] de arriba abajo."""
    if not fijos:
        return []
    ps = sorted(fijos, key=lambda p: p[2])
    grupos_, g = [], [ps[0]]
    for p in ps[1:]:
        if p[2] - g[-1][2] > PLANO_PISO:
            grupos_.append(g)
            g = [p]
        else:
            g.append(p)
    grupos_.append(g)
    hubo = True
    while hubo and len(grupos_) > 1:
        hubo = False
        for k in range(len(grupos_) - 1):
            if _cerca(grupos_[k], grupos_[k + 1]) > PLANO_ENCIMA:
                grupos_[k:k + 2] = [grupos_[k] + grupos_[k + 1]]
                hubo = True
                break
    return [(round(sum(p[2] for p in g) / len(g)), round(min(p[2] for p in g)), round(max(p[2] for p in g)))
            for g in reversed(grupos_)]


def _partes(pts: list, umbral: float) -> list:
    """Agrupa puntos (x, y, z) que se tocan a menos de `umbral` (en el suelo y en altura), en cadena.
    -> la etiqueta de cada punto (la misma en la misma parte)."""
    padre = list(range(len(pts)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    celdas = defaultdict(list)
    for i, p in enumerate(pts):
        celdas[(int(p[0] // umbral), int(p[1] // umbral))].append(i)
    for (cx, cy), l in celdas.items():
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for j in celdas.get((cx + dx, cy + dy), ()):
                    for i in l:
                        if i < j and abs(pts[i][2] - pts[j][2]) <= umbral \
                                and math.hypot(pts[i][0] - pts[j][0], pts[i][1] - pts[j][1]) <= umbral:
                            a, b = raiz(i), raiz(j)
                            if a != b:
                                padre[a] = b
    return [raiz(i) for i in range(len(pts))]


def _corte(v: list, q: float):
    v = sorted(v)
    return v[min(len(v) - 1, max(0, int(round(q * (len(v) - 1)))))]


def planos(extra: dict, d: dict, zs: dict) -> tuple[dict, dict]:
    """1.5.7 (H2): el plano esquemático de cada mazmorra. Las partes («alas») salen de por dónde hay
    criaturas y objetos (a menos de PLANO_ALA entre sí): el Monasterio Escarlata da 4 y La Masacre 3. Cada
    jefe va en el lugar de su PNJ en la instancia (si tiene varios, el más central) y cada entrada en el
    destino de su areatrigger_teleport. La caja de cada parte cubre sus criaturas (del 2 al 98 %), sus
    jefes y entradas, con margen; los niveles se cortan donde la altura salta más de PLANO_PISO.
    -> ({mapa: (alas, jefes, entradas)}, cuenta) con alas = [(norte, sur, oeste, este, [(z, zmin, zmax)]
    de arriba abajo)], jefes = [(n, ala, wx, wy, z)], entradas = [(ala, wx, wy, z)] (ala desde 1)."""
    maz, ent = extra["mazmorras"], extra.get("entradas_dentro", {})
    celdas = defaultdict(set)
    for clave, signo in (("pnj", 1), ("objetos_mundo", -1)):
        for i, pts in d.get(clave, {}).items():
            zi = zs.get(signo * i, {})
            for p in pts:
                if p[0] in maz and p in zi:
                    celdas[p[0]].add((round(p[1] / PLANO_CELDA), round(p[2] / PLANO_CELDA), round(zi[p] / PLANO_CELDA)))
    out, cuenta = {}, defaultdict(int)
    for mp in sorted(maz):
        js = jefes_de(maz[mp][5])
        lugar = {}
        for k, (_, _, npc) in enumerate(js):
            zi = zs.get(npc, {}) if npc > 0 else {}
            pts = [(p[1], p[2], zi[p]) for p in d.get("pnj", {}).get(npc, ()) if npc > 0 and p[0] == mp and p in zi]
            if pts:
                lugar[k + 1] = min(pts, key=lambda a: (sum(math.hypot(a[0] - b[0], a[1] - b[1]) for b in pts), a))
        es = [tuple(e) for e in ent.get(mp, ())]
        if not lugar and not es:
            continue
        suelo = [(x * PLANO_CELDA, y * PLANO_CELDA, z * PLANO_CELDA) for x, y, z in sorted(celdas.get(mp, ()))]
        orden_j = sorted(lugar)
        pts = suelo + [lugar[n] for n in orden_j] + es
        et = _partes(pts, PLANO_ALA)
        i_j = {n: len(suelo) + k for k, n in enumerate(orden_j)}
        i_e = [len(suelo) + len(orden_j) + k for k in range(len(es))]
        de = defaultdict(list)
        for i, p in enumerate(pts):
            de[et[i]].append(p)

        def unir(a, b):  # la parte a pasa a ser la b
            for i in range(len(et)):
                if et[i] == a:
                    et[i] = b
            de[b] += de.pop(a)
        # las partes con jefes (o, sin jefes con lugar, la de la primera entrada)
        con_jefe = {et[i_j[n]] for n in orden_j} or {et[i_e[0]]}
        # una entrada que cae en una parte sin jefes (el pasillo de entrada de la Sima Ígnea) va con la más cercana
        for i in i_e:
            if et[i] not in con_jefe:
                unir(et[i], min(con_jefe, key=lambda b: _cerca(de[et[i]], de[b])))
        # una parte con jefes y sin entrada se une a la más cercana si está a menos de PLANO_UNIR
        con_entrada = {et[i] for i in i_e}
        hubo = True
        while hubo and len(con_jefe) > 1:
            hubo = False
            for a in sorted(con_jefe - con_entrada):
                otros = [b for b in con_jefe if b != a]
                dist, b = min((_cerca(de[a], de[b]), b) for b in otros)
                if dist <= PLANO_UNIR:
                    unir(a, b)
                    con_jefe.discard(a)
                    hubo = True
                    break
        et_j = {n: et[i_j[n]] for n in orden_j}
        alas = []
        for n in orden_j:
            if et_j[n] not in alas:
                alas.append(et_j[n])
        for i in i_e:
            if et[i] not in alas:
                alas.append(et[i])
        ala_e = [alas.index(et[i]) + 1 for i in i_e]
        texto_alas = []
        for a, et_a in enumerate(alas, start=1):
            de_suelo = [p for i, p in enumerate(suelo) if et[i] == et_a]
            fijos = [lugar[n] for n in orden_j if et_j[n] == et_a] + [es[k] for k in range(len(es)) if ala_e[k] == a]
            xs, ys = [p[0] for p in fijos], [p[1] for p in fijos]
            if len(de_suelo) >= 20:
                xs += [_corte([p[0] for p in de_suelo], 0.02), _corte([p[0] for p in de_suelo], 0.98)]
                ys += [_corte([p[1] for p in de_suelo], 0.02), _corte([p[1] for p in de_suelo], 0.98)]
            else:
                xs += [p[0] for p in de_suelo]
                ys += [p[1] for p in de_suelo]
            norte, sur, oeste, este = max(xs), min(xs), max(ys), min(ys)
            for lo, hi in ((0, 1), (2, 3)):
                c = [norte, sur, oeste, este]
                lado = c[lo] - c[hi]
                if lado < 60:
                    medio = (c[lo] + c[hi]) / 2
                    c[lo], c[hi] = medio + 30, medio - 30
                    norte, sur, oeste, este = c
            mx, my = max(15.0, (norte - sur) * PLANO_MARGEN), max(15.0, (oeste - este) * PLANO_MARGEN)
            pisos = _niveles(fijos)
            texto_alas.append((round(norte + mx), round(sur - mx), round(oeste + my), round(este - my), pisos))
            cuenta["niveles"] += len(pisos)
        jefes_txt = [(n, alas.index(et_j[n]) + 1, round(lugar[n][0]), round(lugar[n][1]), round(lugar[n][2])) for n in orden_j]
        ent_txt = [(ala_e[k], es[k][0], es[k][1], es[k][2]) for k in range(len(es))]
        out[mp] = (texto_alas, jefes_txt, ent_txt)
        cuenta["planos"] += 1
        cuenta["jefes con lugar"] += len(orden_j)
        cuenta["jefes"] += len(js)
        if len(alas) > 1:
            cuenta["mazmorras con varias partes"] += 1
    return out, dict(cuenta)


def texto_plano(v) -> str:
    """planos: «norte,sur,oeste,este,z:zmin:zmax/...|...;n,ala,wx,wy,z|...;ala,wx,wy,z|...»."""
    alas, jefes, ents = v
    a = "|".join(f"{n},{s},{o},{e}," + "/".join(f"{z}:{z0}:{z1}" for z, z0, z1 in p) for n, s, o, e, p in alas)
    return ";".join((a, "|".join(lista(j) for j in jefes), "|".join(lista(x) for x in ents))).rstrip(";")


ARMAS = {43, 44, 45, 46, 54, 55, 136, 160, 172, 173, 176, 226, 229, 473}  # líneas de habilidad de las armas


def contenido(v, cm, bases, hay, it, st, ct, d, ensenan, recetas, efectos) -> dict:
    """1.5.7: los datos del contenido nuevo (docs/notas-1.5.7/datos.md). Solo de PNJ con lugar.
      bestias             (C1) bestia domable -> (familia, [hechizos que se aprenden domándola])
      habilidades_mascota (C1) hechizo -> (grupo: el rango 1, rango)
      armas               (C2) maestro de armas -> [(línea, hechizo del arma, el que da el maestro, costo, nivel, clases)]
      bolsas              (C3) bolsa común -> (casillas, calidad, nivel, comerciantes, recetas, misiones, a elegir)
      especialidades      (C4) hechizo de especialización -> (oficio, rango, misiones, recetas, objetos)
      rep_muerte          (C5) PNJ -> [(facción, valor, hasta qué rango, bando 0/1/2)]
      mision_fiesta       (C8) misión -> [fiestas]"""
    out = {}
    pnj = d.get("pnj", {})
    # --- C1: las bestias domables (CMaNGOS: CreatureTypeFlags & 1) y lo que saben (VMaNGOS: pet_spell_data)
    domable, en_cm = {}, set()
    if cm:
        for r in cm.execute("select Entry, CreatureTypeFlags, Family from creature_template"):
            en_cm.add(r[0])
            if (r[1] or 0) & 1:
                domable[r[0]] = int(r[2] or 0)
    psd = {}
    if v and "pet_spell_data" in hay.get(v, ()):
        for r in filas(v, "pet_spell_data"):
            b = int(r.get("build") or 0)
            if b <= BUILD and (r["entry"] not in psd or b >= psd[r["entry"]][0]):
                psd[r["entry"]] = (b, [int(r[f"spell_id{k}"]) for k in range(1, 5) if r.get(f"spell_id{k}")])
    bestias = {}
    for e, r in ct.items():
        if e not in pnj:
            continue
        lista_id = int(r.get("pet_spell_list_id") or 0)
        sabe = psd.get(lista_id, (0, []))[1] if lista_id else []
        fam = int(r.get("pet_family") or r.get("family") or 0)
        if e in domable:
            fam = fam or domable[e]
        elif e in en_cm or not (fam and sabe and int(r.get("type") or 0) == 1):
            continue
        if fam:
            bestias[e] = (fam, sorted(set(sabe)))
    out["bestias"] = bestias
    sup, linea_de = {}, {}
    if v and "skill_line_ability" in hay.get(v, ()):
        for r in filas(v, "skill_line_ability"):
            s = r["spell_id"]
            linea_de.setdefault(s, r["skill_id"])
            if r.get("superseded_by_spell"):
                sup[s] = r["superseded_by_spell"]
    antes = {b: a for a, b in sup.items()}
    hab = {}
    for _, (_, sabe) in bestias.items():
        for s in sabe:
            g, n, vistos = s, 1, set()
            while g in antes and g not in vistos and n < 20:
                vistos.add(g)
                g, n = antes[g], n + 1
            hab[s] = (g, n)
    out["habilidades_mascota"] = hab
    # --- C2: los maestros de armas (quién enseña cada arma, lo que cobra y a qué clases)
    clases_de = {}
    if v and "skill_line_ability" in hay.get(v, ()):
        for r in filas(v, "skill_line_ability"):
            if r["skill_id"] in ARMAS:
                clases_de.setdefault(r["spell_id"], (r["skill_id"], int(r.get("class_mask") or 0)))
    da = {}  # hechizo del arma -> el que lanza el maestro (efecto 36)
    for sid in sorted(st):
        for e, _, _, _, t, _ in efectos(sid):
            if e == 36 and t in clases_de and t in ensenan:
                da.setdefault(t, sid)
    armas = defaultdict(list)
    for s, (linea_, clases_) in sorted(clases_de.items()):
        for npc, (costo, _, nivel) in sorted(ensenan.get(s, {}).items()):
            if npc in pnj:
                armas[npc].append((linea_, s, da.get(s, s), costo, nivel, clases_))
    out["armas"] = dict(armas)
    # --- C3: las bolsas comunes y de dónde salen
    vende_de = defaultdict(set)
    for npc, t in d.get("vende", {}).items():
        if npc in pnj:
            for i, _ in t:
                vende_de[i].add(npc)
    da_mision, a_elegir = defaultdict(set), defaultdict(set)
    for q, m in d.get("misiones", {}).items():
        rr, ee = m.get("recompensas", []), m.get("elegir", [])
        for k in range(0, len(rr), 2):
            da_mision[rr[k]].add(q)
        for k in range(0, len(ee), 2):
            a_elegir[ee[k]].add(q)
    fabrica = defaultdict(set)
    for sid, rr in recetas.items():
        if rr[0] > 0:
            fabrica[rr[0]].add(sid)
    bolsas = {}
    for i, r in it.items():
        casillas = int(_c(r, "container_slots", "containerslots"))
        if i > 0 and int(_c(r, "class")) == 1 and int(_c(r, "subclass")) == 0 and casillas > 0:
            bolsas[i] = (casillas, int(_c(r, "quality")), int(_c(r, "required_level", "requiredlevel")),
                         sorted(vende_de.get(i, ())), sorted(fabrica.get(i, ())), sorted(da_mision.get(i, ())),
                         sorted(a_elegir.get(i, ())))
    out["bolsas"] = bolsas
    # --- C4: las especializaciones de oficio (el hechizo que piden sus planos y patrones)
    pide = defaultdict(set)
    for i, r in it.items():
        s = int(_c(r, "required_spell", "requiredspell"))
        if i > 0 and s > 0:
            pide[s].add(i)
    especialidades = {}
    for s in sorted(pide):
        oficio = linea_de.get(s)
        if oficio not in OFICIOS or any(e in (24, 53) for e, *_ in efectos(s)):
            continue
        qs = sorted(q for q, m in d.get("misiones", {}).items() if m.get("hechizo") and (
            m["hechizo"] == s or any(e == 36 and t == s for e, _, _, _, t, _ in efectos(m["hechizo"]))))
        rango = min((d["misiones"][q]["oficio"][1] for q in qs if len(d["misiones"][q].get("oficio") or ()) >= 2
                     and d["misiones"][q]["oficio"][1] > 0), default=0)
        especialidades[s] = (oficio, rango, qs, sorted(h for h, rr in recetas.items() if len(rr) > 13 and rr[13] == s),
                             sorted(pide[s]))
    out["especialidades"] = especialidades
    # --- C5: la reputación que da matar a cada PNJ (VMaNGOS manda; CMaNGOS suma lo que falte)
    rep = {}
    for c in bases:
        if "creature_onkill_reputation" not in hay.get(c, ()):
            continue
        for e, r in plantillas(c, "creature_onkill_reputation", clave="creature_id").items():
            if e in rep or e not in pnj:
                continue
            equipo = int(r.get("teamdependent") or 0)
            l = []
            for k, bando in ((1, 1), (2, 2)):
                f, val = int(r.get(f"rewonkillrepfaction{k}") or 0), int(r.get(f"rewonkillrepvalue{k}") or 0)
                if f > 0 and val:
                    l.append((f, val, int(r.get(f"maxstanding{k}") or 0), bando if equipo else 0))
            if l:
                rep[e] = l
    out["rep_muerte"] = rep
    # --- C8: las misiones de cada fiesta (game_event_quest con un evento que tiene número de fiesta)
    # (VMaNGOS manda; CMaNGOS suma las misiones que VMaNGOS no pone en ninguna fiesta: el Festival de
    # Invierno y el Solsticio de Verano solo vienen en CMaNGOS)
    fiesta_q = {}
    for c in bases:
        if "game_event_quest" not in hay.get(c, ()):
            continue
        fiesta_de = fiestas(c, hay[c])
        cols = columnas(c, "game_event_quest")
        sql = "select quest, event from game_event_quest" + (f" where patch_min <= {PATCH}" if "patch_min" in cols else "")
        de_esta = defaultdict(set)
        for q, ev in c.execute(sql):
            if ev and ev in fiesta_de and q in d.get("misiones", {}):
                de_esta[q].add(fiesta_de[ev])
        for q, f in de_esta.items():
            fiesta_q.setdefault(q, f)
    out["mision_fiesta"] = {q: sorted(f) for q, f in fiesta_q.items()}
    return out


# alreves_obj (Alfa_Datos_Objetos), por id (lo que armaba la tarea «registros» de la
# Enciclopedia: Catalogo.lua pasoRegistros e Indices.lua I.ObjetoFuentes):
#   1 lo que suelta el PNJ id (objeto,%,...)   2 lo que da el objeto del mundo id (objeto,%,...)
#   3 lo que hay dentro del objeto id (objeto,%,...)   4 el objeto que enseña la receta (hechizo) id
# (lo que vende cada comerciante ya viaja en «vende» de Alfa_Datos: AlfaDatos.Vende).
# listas_obj: 1 las monturas del catálogo, 2 las mascotas (los catálogos de la Enciclopedia).
def alreves_objetos(extra, objetos) -> tuple[list, list]:
    t = defaultdict(lambda: [[] for _ in range(4)])
    monturas, mascotas = [], []

    def pares_(s):
        v = [x for x in (s or "").split(",") if x]
        return list(zip(v[::2], v[1::2]))
    for i in sorted(extra["catalogo"]):
        if not (isinstance(i, int) and i > 0):
            continue
        v = extra["catalogo"][i]
        grupo, hechizo = v[12], v[13]
        if grupo == 1:
            monturas.append(i)
        elif grupo == 2:
            mascotas.append(i)
        f = extra["fuentes"].get(i)
        if f:
            suelta, da, dentro = pares_(f[0]), pares_(f[1]), pares_(f[5])
        elif i in objetos:  # (como el juego: sin «fuentes», lo de los objetos de misión)
            o = objetos[i]
            suelta = [(str(a), str(p)) for a, p in o["pnj"]]
            da = [(str(a), str(p)) for a, p in o["obj"]]
            dentro = []
        else:
            suelta = da = dentro = []
        for a, p in suelta:
            if int(a) > 0:
                t[int(a)][0] += [str(i), p]
        for a, p in da:
            if int(a) > 0:
                t[int(a)][1] += [str(i), p]
        for a, p in dentro:
            if int(a) > 0:
                t[int(a)][2] += [str(i), p]
        if grupo == 3 and hechizo and hechizo > 0:
            t[hechizo][3] = [str(i)]  # (como en el juego: si dos la enseñan, la de mayor id)
    lineas = [f"{i}\t" + ";".join(",".join(x) for x in t[i]).rstrip(";") for i in sorted(t)]
    return lineas, [f"1\t{lista(monturas)}", f"2\t{lista(mascotas)}"]


def escribir_paquete(d, fr=None, zs=None, extra=None, historia=None, metas=None):
    dest = PAQUETE
    dest.mkdir(parents=True, exist_ok=True)
    cab = ("-- Alfa - Datos: armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS\n"
           "-- Classic-DB (GPL-3.0); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el juego.\n"
           "-- Una línea por registro: id<TAB>campos separados por «;», listas por «,».\n"
           "local D = AlfaDatos if not (D and D.Agregar) then return end\n")
    # misiones: nivel;min;razas;clases;inicio;fin;con_objeto;antes;activa_antes;exclusiva;objetivos;area;oficio;limite;entrega_obj;antes_una
    # (inicio/fin: PNJ > 0, objeto del mundo < 0; objetivos de 3 en 3: tipo (1 matar, 2 juntar, 3 usar), id, cuántos;
    #  antes_una, 1.4.8: grupos «basta una de estas» separados por «/»)
    m = []
    for q in sorted(d["misiones"]):
        r = d["misiones"][q]
        m.append(f"{q}\t" + ";".join(str(x) for x in (
            r["nivel"], r["min"], r["razas"] or "", r["clases"] or "", lista(r["inicio"]), lista(r["fin"]),
            lista(r["con_objeto"]), lista(r["antes"]), lista(r["activa_antes"]), r["exclusiva"] or "",
            lista(r["objetivos"]), r["area"] or "", lista(r["oficio"]), r["limite"] or "", lista(r["entrega_obj"]),
            "/".join(lista(g) for g in r.get("antes_una", ())),
            # 1.5.0: recompensas (objeto,cuántos,...);a elegir;dinero;reputación (facción,valor,...);xp;hechizo
            lista(r.get("recompensas", ())), lista(r.get("elegir", ())), r.get("dinero") or "",
            lista(r.get("rep", ())), r.get("xp") or "", r.get("hechizo") or "",
            # 1.5.7 (C5): repetible (campo 23)
            1 if r.get("repetible") else "")).rstrip(";"))
    # 1.4.8 (C5): la versión del formato va primero; Alfa_Nucleo/DatosPropios.lua
    # (AD.ESQUEMA) no usa un paquete de otro formato.
    escribir(dest / "Misiones.lua", cab + f'D.Agregar("esquema", "{ESQUEMA}")\n'
             + 'D.Agregar("misiones", [[\n' + "\n".join(m) + "\n]])\n")
    # pnj / objetos del mundo: «mapa,x,y,radio|...» en yardas del mundo
    for clave, archivo in (("pnj", "Pnj.lua"), ("objetos_mundo", "ObjetosMundo.lua")):
        signo = 1 if clave == "pnj" else -1
        out = [f"{i}\t" + lugares(d[clave][i], (zs or {}).get(signo * i), fr) for i in sorted(d[clave]) if i > 0 and d[clave][i]]  # R15
        texto = cab + f'D.Agregar("{clave}", [[\n' + "\n".join(out) + "\n]])\n"
        if clave == "pnj":
            # 1.4.8 (R16) pnj_info: rango;nivel mín;nivel máx;banderas;tipo de entrenador;clase que entrena;segundos para volver
            # (1.5.0: ;lado. 1.5.2: ;tipo de criatura;desollable (1; 1.5.4: 2 = por confirmar). Campos al final: el ESQUEMA no cambia)
            info = d.get("pnj_info", {})
            filas_ = []
            for i in sorted(info):
                if i > 0 and d["pnj"].get(i):
                    v = info[i]
                    filas_.append(f"{i}\t" + ";".join("" if x is None or (x == 0 and k not in (4,)) else str(x)
                                                       for k, x in enumerate(v)).rstrip(";"))
            texto += 'D.Agregar("pnj_info", [[\n' + "\n".join(filas_) + "\n]])\n"
        # 1.4.9 (R19): las fiestas (número de fiesta del juego, varias con «,»)
        tipo_f = "pnj_fiesta" if clave == "pnj" else "obj_fiesta"
        fi = d.get(tipo_f, {})
        texto += f'D.Agregar("{tipo_f}", [[\n' + "\n".join(f"{i}\t" + lista(fi[i]) for i in sorted(fi) if i > 0 and d[clave].get(i)) + "\n]])\n"
        escribir(dest / archivo, texto)
    # objetos: pnj (id,%,...);obj (id,%,...);vende (id,...) — solo los que piden o entregan las misiones
    de_mision = set()
    for r in d["misiones"].values():
        ob = r["objetivos"]
        de_mision |= {ob[k + 1] for k in range(0, len(ob), 3) if ob[k] == OBJETO}
        de_mision |= set(r["con_objeto"]) | set(r["entrega_obj"])
    o = []
    for i in sorted(i for i in d["objetos"] if i in de_mision):
        r = d["objetos"][i]
        o.append(f"{i}\t" + ";".join((lista(x for p in r["pnj"] for x in p), lista(x for p in r["obj"] for x in p), lista(r["vende"]))))
    # 1.4.8 (R17) objetos_info: clase;subclase;tipo (1 reactivo, 2 munición, 3 comida, 4 agua; solo números);compra;venta;cuántos por compra;pila
    #             vende (por comerciante): objeto,maxcount,objeto,maxcount... (maxcount 0 = sin límite)
    oi = []
    for i in sorted(d.get("objetos_info", {})):
        v = d["objetos_info"][i]
        oi.append(f"{i}\t" + ";".join(str(x) if x not in (0, "", None) or k in (0,) else "" for k, x in enumerate(v)).rstrip(";"))
    ve = [f"{e}\t" + lista(x for par in d["vende"][e] for x in par) for e in sorted(d.get("vende", {}))]
    escribir(dest / "Objetos.lua", cab + 'D.Agregar("objetos", [[\n' + "\n".join(o) + "\n]])\n"
             + 'D.Agregar("objetos_info", [[\n' + "\n".join(oi) + "\n]])\n"
             + 'D.Agregar("vende", [[\n' + "\n".join(ve) + "\n]])\n")
    # botín de los jefes: objeto,%,objeto,%... (el % negativo = objeto de misión);
    # encuentros: el número del encuentro (ENCOUNTER_START) -> el PNJ que lo cierra.
    b = [f"{e}\t" + lista(f"{x:g}" if isinstance(x, float) else x for par in d["botin"][e] for x in par) for e in sorted(d.get("botin", {}))]
    en = [f"{k}\t{v}" for k, v in sorted(d.get("encuentros", {}).items())]
    escribir(dest / "Botin.lua", cab + 'D.Agregar("botin", [[\n' + "\n".join(b) + "\n]])\n"
             + 'D.Agregar("encuentros", [[\n' + "\n".join(en) + "\n]])\n")
    if extra is not None:
        escribir_extra(dest, cab, extra, d)
    if metas is not None:  # 1.7.2: misión*10 + objetivo -> lugares; objeto -> código;quién,... (tools/metas.py)
        escribir(dest / "Metas.lua", cab + 'D.Agregar("metas", [[\n' + "\n".join(metas[0]) + "\n]])\n"
                 + 'D.Agregar("maneras", [[\n' + "\n".join(metas[1]) + "\n]])\n")
    # 1.5.6 (R1, idea A): los índices al revés, hechos (al final del .toc: cubren todo lo de arriba)
    vende_ids = {v for i in d["objetos"] if i in de_mision for v in d["objetos"][i]["vende"]}
    al, ro = alreves_misiones(d, fr, vende_ids, zs)
    escribir(dest / "Indices.lua", cab + 'D.Agregar("alreves", [[\n' + "\n".join(al) + "\n]])\n"
             + 'D.Agregar("roles", [[\n' + "\n".join(ro) + "\n]])\n")
    # 1.5.6 (F2): las líneas de historia de Forever (del juego instalado: historia_forever)
    hi, po = lineas_historia(historia or {})
    escribir(dest / "Historia.lua", cab.replace("desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS\n-- Classic-DB (GPL-3.0); ver LEEME.md.",
                                                "del juego instalado (tools/casc.py: QuestLineXQuest,\n-- QuestPOIBlob, QuestPOIPoint); solo ids y coordenadas.")
             + 'D.Agregar("historia", [[\n' + "\n".join(hi) + "\n]])\n"
             + 'D.Agregar("poi", [[\n' + "\n".join(po) + "\n]])\n")
    escribir(dest / "Alfa_Datos.toc", TOC)
    escribir(dest / "LEEME.md", LEEME)
    for base, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                  ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = FUENTES / base / archivo
        if origen.exists():
            (dest / nombre).write_bytes(origen.read_bytes())
    return {p.name: p.stat().st_size for p in dest.glob("*.lua")}


PAQUETE_OBJETOS = RAIZ / "src" / "Alfa_Datos_Objetos"
TOC_OBJETOS = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Datos de objetos
## Notes: El catálogo de objetos de Alfa: de dónde sale cada uno, sus recetas y sus estadísticas. Se carga al abrir la Enciclopedia o buscar equipo.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa_Nucleo
## LoadOnDemand: 1
## Category: Alfa

Catalogo.lua
Fuentes.lua
Indices.lua
"""
LEEME_OBJETOS = """# Alfa_Datos_Objetos

El catálogo de objetos de Alfa (1.5.0): cada objeto del juego con su clase, calidad,
ranura, niveles, quién lo puede usar y sus estadísticas; de dónde sale cada uno (quién lo
suelta, cofres, comerciantes, misiones, contenedores, recetas, pesca) y cada receta de
oficio con sus reactivos. Lo arma `python -I tools/datos.py` junto con Alfa_Datos, desde
las mismas dos bases libres; no se edita a mano. Va aparte porque solo lo piden la
Enciclopedia y la búsqueda de equipo de Builds: así quien no los abre no lo carga.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números (ids, clases, niveles, porcentajes, precios). Ningún texto de Blizzard: los
nombres los da el juego. World of Warcraft es marca de Blizzard Entertainment; ni Alfa
ni estas bases están afiliadas a Blizzard.
"""


def _lineas(t: dict, como) -> str:
    return "\n".join(f"{i}\t" + como(t[i]) for i in sorted(t) if isinstance(i, int) and i > 0)


def _campos(v) -> str:
    return ";".join("" if x in (0, "", None) else str(x) for x in v).rstrip(";")


def escribir_extra(dest, cab, extra, d=None):
    """1.5.0: Mazmorras.lua (en Alfa_Datos) y el paquete Alfa_Datos_Objetos."""
    # mazmorras: tipo (1 mazmorra, 2 banda);nivel mín;nivel máx;jugadores;entradas
    #   (mapa,x,y,z,nivel que pide|...: los areatrigger que llevan adentro, en el mundo);
    #   jefes (orden:encuentro:PNJ que lo cierra,...);misiones;áreas de la instancia
    # pesca (R31): área -> nivel de Pesca;objeto,%,objeto,%...;zona (1.5.5: el nivel ya es el de su
    #   zona si el área no trae; zona = el área de la zona que la contiene, vacío si es la zona misma)
    # pools (C21): pool -> cuántos a la vez;ref,ref,... (PNJ > 0, objeto del mundo < 0)
    # obj_info: objeto del mundo -> tipo del juego;clase (1 cofre, 2 hierba, 3 mineral,
    #   4 banco de peces, 5 de misión, 6 buzón)
    texto = cab
    texto += 'D.Agregar("mazmorras", [[\n' + _lineas(extra["mazmorras"], _campos) + "\n]])\n"
    texto += 'D.Agregar("pesca", [[\n' + _lineas(extra["pesca"], lambda v: (f"{v[0] or ''};" + lista(x for par in v[1] for x in (par[0], f"{par[1]:g}"))
                                                                          + (f";{v[2]}" if len(v) > 2 and v[2] else ""))) + "\n]])\n"
    texto += 'D.Agregar("pools", [[\n' + _lineas(extra["pools"], lambda v: f"{v[0]};" + lista(v[1])) + "\n]])\n"
    texto += 'D.Agregar("obj_info", [[\n' + _lineas(extra["obj_info"], _campos) + "\n]])\n"
    # 1.5.7 (H2) planos: mapa -> partes;jefes;entradas (texto_plano; yardas de la instancia, como UnitPosition)
    # 1.5.7 (H4, H6) encuentros_juego: número del juego -> mapa;n (su jefe en la lista: 0 = sin saber);PNJ;
    #   encuentro de las bases;cómo (1 id, 2 par, 3 orden, 4 juego, 5 solo del juego);dificultad;solo del juego (1)
    texto += 'D.Agregar("planos", [[\n' + _lineas(extra.get("planos", {}), texto_plano) + "\n]])\n"
    texto += 'D.Agregar("encuentros_juego", [[\n' + _lineas(extra.get("encuentros_juego", {}),
                                                             lambda v: ";".join(str(x) for x in v)) + "\n]])\n"
    escribir(dest / "Mazmorras.lua", texto)
    # 1.5.7: el contenido nuevo (Contenido.lua, en Alfa_Datos; formato en docs/notas-1.5.7/datos.md)
    def bolsa(v):
        return ";".join((str(v[0]), str(v[1]), str(v[2] or ""), lista(v[3]), lista(v[4]), lista(v[5]), lista(v[6]))).rstrip(";")
    texto = cab
    texto += 'D.Agregar("bestias", [[\n' + _lineas(extra.get("bestias", {}), lambda v: f"{v[0]};{lista(v[1])}".rstrip(";")) + "\n]])\n"
    texto += 'D.Agregar("habilidades_mascota", [[\n' + _lineas(extra.get("habilidades_mascota", {}), lambda v: f"{v[0]};{v[1]}") + "\n]])\n"
    texto += 'D.Agregar("armas", [[\n' + _lineas(extra.get("armas", {}), lambda v: "|".join(lista(x) for x in v)) + "\n]])\n"
    texto += 'D.Agregar("bolsas", [[\n' + _lineas(extra.get("bolsas", {}), bolsa) + "\n]])\n"
    texto += 'D.Agregar("especialidades", [[\n' + _lineas(extra.get("especialidades", {}), lambda v: ";".join(
        (str(v[0]), str(v[1] or ""), lista(v[2]), lista(v[3]), lista(v[4]))).rstrip(";")) + "\n]])\n"
    texto += 'D.Agregar("rep_muerte", [[\n' + _lineas(extra.get("rep_muerte", {}), lambda v: "|".join(lista(x) for x in v)) + "\n]])\n"
    texto += 'D.Agregar("mision_fiesta", [[\n' + _lineas(extra.get("mision_fiesta", {}), lista) + "\n]])\n"
    # 1.5.9 caza: continente;x;y;zona (uiMapID);nivel mín;nivel máx;cobre por hora;lado (1 Alianza, 2 Horda);tipo;PNJ,PNJ
    texto += 'D.Agregar("caza", [[\n' + _lineas(extra.get("caza", {}), lambda v: ";".join(
        [str(x) if x or k < 3 else "" for k, x in enumerate(v[:9])] + [lista(v[9])])) + "\n]])\n"
    escribir(dest / "Contenido.lua", texto)
    # Alfa_Datos_Objetos
    o = PAQUETE_OBJETOS
    o.mkdir(parents=True, exist_ok=True)
    cab_o = cab.replace("-- Alfa - Datos:", "-- Alfa - Datos de objetos:")
    # catalogo: clase;subclase;calidad;ranura;nivel;nivel de objeto;clases;razas;oficio;rango;
    #   facción de reputación;rango de reputación;grupo (1 montura, 2 mascota, 3 receta, 4 tabardo);
    #   hechizo (lo que enseña o invoca);misión que empieza;ligado (1 al recoger, 2 al equipar...);
    #   único;estadísticas (código:valor,...: AD.STAT);armadura;daño mín;daño máx;velocidad (ms);venta;compra
    # (clases o razas -1 = todas: van vacías)
    def cat(v):
        v = list(v)
        for k in (6, 7):
            if v[k] in (-1, 0) or v[k] >= 32767:
                v[k] = ""
        return _campos(v) if v[0] else "0;" + _campos(v[1:])
    escribir(o / "Catalogo.lua", cab_o + f'D.Agregar("esquema_objetos", "{ESQUEMA_OBJETOS}")\n'
             + 'D.Agregar("catalogo", [[\n' + _lineas(extra["catalogo"], cat) + "\n]])\n")
    # fuentes: PNJ (id,%,...);objetos del mundo (id,%,...);comerciantes;misiones que lo dan;
    #   a elegir;dentro de (objeto,%,...);recetas (hechizo,...);pesca (área,%,...);botín del mundo (nivel mín,máx);
    #   1.5.5 (H2): cuántos deja cada objeto del mundo (id,mín,máx,aperturas mín,aperturas máx,...);
    #   cada PNJ (id,mín,máx,...);cada contenedor (id,mín,máx,...) (solo los que no dan 1)
    # recetas: objeto;cuántos;oficio;rango para aprender;amarillo;gris;reactivos (objeto,n,...);objeto que la enseña;
    #   la enseña un instructor (1);lo que cobra (cobre);la sabes al aprender el oficio (1);recarga (s);
    #   1.5.5 (H2): la habilidad que pide el instructor para enseñarla (reqskillvalue)
    # oficios (1.5.0): línea de oficio -> instructores de Aprendiz;de Oficial;de Experto;de Artesano
    #   (PNJ,...);el objeto que enseña cada rango (los libros de Cocina, Primeros auxilios, Pesca)
    escribir(o / "Fuentes.lua", cab_o + 'D.Agregar("fuentes", [[\n' + _lineas(extra["fuentes"], lambda v: ";".join(v).rstrip(";")) + "\n]])\n"
             + 'D.Agregar("recetas", [[\n' + _lineas(extra["recetas"], _campos) + "\n]])\n"
             + 'D.Agregar("oficios", [[\n' + _lineas(extra["oficios"], _campos) + "\n]])\n")
    # 1.5.6 (R2, idea A): lo que armaba la tarea «registros» de la Enciclopedia, hecho
    al, li = alreves_objetos(extra, (d or {}).get("objetos", {}))
    escribir(o / "Indices.lua", cab_o + 'D.Agregar("alreves_obj", [[\n' + "\n".join(al) + "\n]])\n"
             + 'D.Agregar("listas_obj", [[\n' + "\n".join(li) + "\n]])\n")
    escribir(o / "Alfa_Datos_Objetos.toc", TOC_OBJETOS)
    escribir(o / "LEEME.md", LEEME_OBJETOS)
    for base, archivo, nombre in (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
                                  ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md")):
        origen = FUENTES / base / archivo
        if origen.exists():
            (o / nombre).write_bytes(origen.read_bytes())


# ---------------------------------------------------------------------------
# Comparar con Polestar
# ---------------------------------------------------------------------------

def leer_polestar(tipo):
    out = {}
    p = POLESTAR / "Polestar_QuestDB" / f"{tipo}.lua"
    for linea in p.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^(\d+)\t(.*)$", linea)
        if not m:
            continue
        campos = []
        for f in m.group(2).split(";"):
            if f.startswith("'"):
                campos.append(re.sub(r"%([0-9A-F]{2})", lambda x: chr(int(x.group(1), 16)), f[1:]))
            elif f.startswith("{"):
                campos.append([float(x) if "." in x else int(x) for x in f[1:].split(",") if x])
            elif f == "":
                campos.append(None)
            else:
                campos.append(float(f) if "." in f else int(f))
        out[int(m.group(1))] = campos + [None] * max(0, 24 - len(campos))
    return out


def como_lista(v):
    if v is None:
        return []
    return v if isinstance(v, list) else [v]


def objetivos_polestar(v):
    """(tipo, id) de matar y juntar; Polestar va de 3 en 3 y deja fuera el último número si es 1."""
    v = como_lista(v)
    return sorted({(v[i], v[i + 1]) for i in range(0, len(v) - 1, 3) if v[i] in (MATAR, OBJETO)})


def objetivos_nuestros(n):
    """Lo mismo de los nuestros, sin el objeto que da la misión y se entrega (Polestar lo guarda aparte)."""
    ob, aparte = n["objetivos"], set(n["con_objeto"]) | set(n["entrega_obj"])
    return sorted({(ob[i], ob[i + 1]) for i in range(0, len(ob), 3)
                   if ob[i] in (MATAR, OBJETO) and not (ob[i] == OBJETO and ob[i + 1] in aparte)})


def comparar(d, fr):
    pq, pn, po, pi = (leer_polestar(t) for t in ("Quests", "Npcs", "Objects", "Items"))
    L = []
    def pct(a, b):
        return f"{100 * a / b:.1f} %" if b else "—"

    # Misiones
    nuestras = d["misiones"]
    ambas = [q for q in pq if q in nuestras]
    solo_p = [q for q in pq if q not in nuestras]
    campos = {"nivel": 0, "nivel mínimo": 0, "razas": 0, "quién la da": 0, "quién la recibe": 0, "objetivos": 0, "antes": 0}
    dif = defaultdict(list)
    for q in ambas:
        p, n = pq[q], nuestras[q]
        pares = {
            "nivel": (p[1] or 0, n["nivel"]),
            "nivel mínimo": (p[2] or 0, n["min"]),
            "razas": (p[3] or 0, n["razas"] if n["razas"] not in (0, 255) else (p[3] or 0)),
            "quién la da": (sorted(como_lista(p[6])), n["inicio"]),
            "quién la recibe": (sorted(como_lista(p[7])), n["fin"]),
            "objetivos": (objetivos_polestar(p[11]), objetivos_nuestros(n)),
            "antes": (sorted(set(como_lista(p[9])) | set(como_lista(p[16] if len(p) > 16 else None))), n["antes"]),
        }
        for k, (a, b) in pares.items():
            if a == b:
                campos[k] += 1
            else:
                dif[k].append((q, p[0], a, b))
    L.append("## Misiones\n")
    L.append(f"- Polestar: {len(pq)} · nuestras: {len(nuestras)} · en las dos: {len(ambas)} · solo en Polestar: {len(solo_p)} · solo nuestras: {len(set(nuestras) - set(pq))}\n")
    L.append("| Dato | Igual | Distinto |\n|---|---|---|")
    for k, v in campos.items():
        L.append(f"| {k} | {v} ({pct(v, len(ambas))}) | {len(dif[k])} |")
    L.append("")
    L.append("Razas: donde el servidor dice «cualquiera» (0) y Polestar pone la facción del que la da, cuenta como igual; la facción se sacará del PNJ en la fase 3.\n")
    altos = [q for q in solo_p if q >= 30000]
    L.append(f"Solo en Polestar: {len(altos)} con id ≥ 30000 (contenido propio de WoW Forever) y {len(solo_p) - len(altos)} de antes.\n")
    for k in ("quién la da", "objetivos", "antes"):
        if dif[k]:
            L.append(f"Ejemplos de «{k}» distinto (id, misión, Polestar → nuestra):")
            for q, t, a, b in dif[k][:8]:
                L.append(f"- {q} {t}: {a} → {b}")
            L.append("")

    # PNJ y objetos del mundo
    for nombre, pdat, clave in (("PNJ", pn, "pnj"), ("Objetos del mundo", po, "objetos_mundo")):
        nuestros = d[clave]
        ambas = [i for i in pdat if i in nuestros]
        mismos_mapas, distancias, sin_lugar = 0, [], 0
        for i in ambas:
            p = pdat[i]
            pmapas = {}
            k = 1
            while k + 2 < len(p) and p[k] is not None:
                ui, n = p[k], p[k + 2] or 0
                pmapas[ui] = [(p[k + 3 + 3 * j], p[k + 4 + 3 * j]) for j in range(n) if k + 4 + 3 * j < len(p)]
                k += 3 + 3 * n
            if not pmapas:
                sin_lugar += 1
                continue
            em = en_mapa(fr, nuestros[i])
            if set(pmapas) <= set(em):
                mismos_mapas += 1
            for ui, pts in pmapas.items():
                f = fr.get(ui)
                if not f or ui not in em:
                    continue
                ancho, alto = f["left"] - f["right"], f["top"] - f["bottom"]
                for x, y in pts:
                    if x is None or y is None:
                        continue
                    dd = min(math.hypot((x - a) / 100 * ancho, (y - b) / 100 * alto) for a, b, _ in em[ui])
                    distancias.append(dd)
        distancias.sort()
        con_lugar = len(ambas) - sin_lugar
        L.append(f"## {nombre}\n")
        L.append(f"- Polestar: {len(pdat)} · en las dos: {len(ambas)} · solo en Polestar: {len(pdat) - len(ambas)} (de ellos con id ≥ 200000: {sum(1 for i in pdat if i not in nuestros and i >= 200000)})")
        L.append(f"- Con lugar en Polestar: {con_lugar}; los mismos mapas (o más): {mismos_mapas} ({pct(mismos_mapas, con_lugar)})")
        if distancias:
            med = distancias[len(distancias) // 2]
            p90 = distancias[int(len(distancias) * 0.9)]
            L.append(f"- Distancia de cada punto de Polestar al grupo nuestro más cercano: mediana {med:.0f} yd, 90 % por debajo de {p90:.0f} yd ({len(distancias)} puntos)\n")

    # Objetos (de dónde salen)
    nuestros = d["objetos"]
    ambas = [i for i in pi if i in nuestros]
    igual_pnj = 0
    cubre = 0
    for i in ambas:
        p = pi[i]
        n = p[1] or 0
        ppnj = {p[2 + 2 * j] for j in range(n) if 2 + 2 * j < len(p)}
        npnj = {e for e, _ in nuestros[i]["pnj"]}
        if ppnj == npnj:
            igual_pnj += 1
        if ppnj <= npnj:
            cubre += 1
    L.append("## Objetos (botín y comerciantes)\n")
    L.append(f"- Polestar: {len(pi)} · en las dos: {len(ambas)} · solo en Polestar: {len(pi) - len(ambas)}")
    L.append(f"- Los mismos PNJ que lo sueltan: {igual_pnj} ({pct(igual_pnj, len(ambas))}); los nuestros incluyen todos los de Polestar: {cubre} ({pct(cubre, len(ambas))})\n")
    return "\n".join(L)


# ---------------------------------------------------------------------------
# 1.5.9 («Hacer oro»): los mejores lugares de caza de cada zona
# ---------------------------------------------------------------------------
# Un lugar = un radio de 90 yardas con 8 enemigos o más que se pueden cazar solo: rango normal (ningún élite,
# raro ni jefe cerca), enemigos de todos (nada de guardias ni pueblos), en tierra. Cuánto deja cada enemigo =
# sus monedas (la media) + lo que suelta, a precio de COMERCIANTE (lo único seguro; nada de misión), con su
# probabilidad. Por hora = enemigos por hora (uno cada 45 s: buscarlo, pelear, saquear y descansar; nunca más de
# los que vuelven a salir) por lo que dejan. Solo números; el juego pone los nombres. Es un cálculo, no una promesa.
CAZA_RADIO = 90.0      # yd
CAZA_MIN = 8           # enemigos en el lugar
CAZA_SEGUNDOS = 45.0   # por enemigo
CAZA_PELIGRO = 110.0   # yd: un élite o la gente de un bando más cerca que esto
CAZA_SEPARA = 150.0    # yd entre dos lugares de la misma zona
CAZA_POR_TRAMO = 2     # lugares por zona y por tramo de 3 niveles
CAZA_ANCHO = 6         # niveles entre el más bajo y el más alto del lugar


def oro_por_muerte(r, filas_, ref, precio) -> float:
    """Cobre esperado al matar uno: la media de sus monedas y lo que suelta a precio de comerciante."""
    a = r.get("gold_min") or 0
    total = (a + max(a, r.get("gold_max") or 0)) / 2

    def deja(s):
        n1, n2 = _cuantos(s)
        return precio.get(s["item"], 0) * (n1 + n2) / 2

    for f, ch in _probabilidades([x for x in filas_ if (x["chanceorquestchance"] or 0) >= 0]):
        mc = f["mincountorref"] or 0
        if mc < 0:
            dentro_ = sum(sch / 100 * deja(s) for s, sch in _probabilidades(ref.get(-mc, ()))
                          if (s["mincountorref"] or 0) >= 0 and (s["chanceorquestchance"] or 0) >= 0)
            total += (ch or 100) / 100 * max(1, f.get("maxcount") or 1) * dentro_
        else:
            total += ch / 100 * deja(f)
    return total


def lugares_de_caza(c, ft, fr) -> tuple[dict, dict]:
    """-> ({n: (continente, x, y, zona, nivel mín, nivel máx, cobre por hora, lado, tipo, [PNJ...])}, cuentas).
    lado: 1 solo la Alianza (hay gente suya cerca), 2 solo la Horda, 0 los dos; tipo: el de la mayoría."""
    ct, it = plantillas(c, "creature_template"), plantillas(c, "item_template")
    precio = {i: (r.get("sell_price") or 0) for i, r in it.items() if r.get("class") != 12}
    ref, bot = defaultdict(list), defaultdict(list)
    for r in filas(c, "reference_loot_template"):
        ref[r["entry"]].append(r)
    for r in filas(c, "creature_loot_template"):
        bot[r["entry"]].append(r)
    aparte = {r["guid"] for r in filas(c, "game_event_creature")} | {r["guid"] for r in filas(c, "pool_creature")}
    multi = defaultdict(list)
    if "creature_spawn_entry" in {x[0] for x in c.execute("select name from sqlite_master")}:
        for r in filas(c, "creature_spawn_entry"):
            multi[r["guid"]].append(r["entry"])

    def clase(r):
        """«caza» (se puede cazar), «peligro» (élite hostil), 1 | 2 (gente de la Alianza | Horda), None."""
        f = ft.get(r.get("faction") or 0)
        if not f:
            return None
        lado = lado_de(f)
        if lado:
            return lado
        nuestra, amiga, hostil = (int(f.get(k) or 0) for k in ("our_mask", "friendly_mask", "hostile_mask"))
        if (nuestra | amiga) & 7 or (r.get("npc_flags") or 0) != 0 or (r.get("civilian") or 0):
            return None
        if hostil & 6 and hostil & 6 != 6 and not hostil & 1:
            return None
        if (r.get("rank") or 0) in (1, 2, 3):
            return "peligro" if hostil & 7 else None
        if (r.get("rank") or 0) != 0 or (r.get("type") or 0) not in (1, 2, 3, 4, 5, 6, 7, 9):
            return None
        # (un humanoide que no ataca a nadie es gente de alguna parte: se deja en paz)
        if r.get("type") == 7 and not hostil & 1:
            return None
        if (r.get("inhabit_type") or 3) & 1 == 0 or (r.get("flags_extra") or 0) & 0x80 or (r.get("loot_id") or 0) <= 0:
            return None
        return "caza"

    info = {e: clase(r) for e, r in ct.items()}
    oro = {e: oro_por_muerte(r, bot.get(r.get("loot_id") or 0, ()), ref, precio) for e, r in ct.items() if info[e] == "caza"}
    L = CAZA_RADIO
    celdas = defaultdict(list)  # (mapa, celda, celda) -> [(x, y, z, entrada, clase, segundos para volver)]
    for r in filas(c, "creature"):
        if r["map"] not in CONTINENTES or r["guid"] in aparte:
            continue
        ids = [r.get(k) or 0 for k in ("id", "id2", "id3", "id4", "id5")]
        e = next((i for i in ids if i > 0), 0) or next(iter(multi.get(r["guid"], ())), 0)
        k = info.get(e)
        if k is None:
            continue
        s1, s2 = r.get("spawntimesecsmin") or 300, r.get("spawntimesecsmax") or 300
        celdas[(r["map"], int(r["position_x"] // L), int(r["position_y"] // L))].append(
            (r["position_x"], r["position_y"], r["position_z"], e, k, max(60.0, (s1 + s2) / 2)))

    def cerca(m, x, y, radio):
        n = int(radio // L) + 1
        cx, cy = int(x // L), int(y // L)
        for i in range(cx - n, cx + n + 1):
            for j in range(cy - n, cy + n + 1):
                for p in celdas.get((m, i, j), ()):
                    if (p[0] - x) ** 2 + (p[1] - y) ** 2 <= radio * radio:
                        yield p

    cand, cuentas = [], defaultdict(int)
    for (m, _i, _j), ps in sorted(celdas.items()):
        for p in sorted(ps):
            if p[4] != "caza":
                continue
            x, y, z = p[0], p[1], p[2]
            grupo = [q for q in cerca(m, x, y, CAZA_RADIO) if q[4] == "caza" and abs(q[2] - z) <= 35]
            if len(grupo) < CAZA_MIN:
                continue
            nmin = min(ct[q[3]].get("level_min") or 0 for q in grupo)
            nmax = max(ct[q[3]].get("level_max") or 0 for q in grupo)
            if nmax - nmin > CAZA_ANCHO or nmin < 1:
                cuentas["niveles muy distintos"] += 1
                continue
            alrededor = {q[4] for q in cerca(m, x, y, CAZA_PELIGRO) if abs(q[2] - z) <= 60}
            if "peligro" in alrededor or (1 in alrededor and 2 in alrededor):
                cuentas["con un élite o los dos bandos cerca"] += 1
                continue
            lado = 1 if 1 in alrededor else (2 if 2 in alrededor else 0)
            vuelven = sum(3600 / q[5] for q in grupo)
            porhora = min(3600 / CAZA_SEGUNDOS, vuelven) * sum(oro[q[3]] for q in grupo) / len(grupo)
            cand.append((porhora, m, round(x), round(y), round(z), nmin, nmax, lado, grupo))
    cand.sort(key=lambda t: (-t[0], t[1], t[2], t[3]))
    por, salen = defaultdict(list), []
    for porhora, m, x, y, z, nmin, nmax, lado, grupo in cand:
        dm = a_mapa(fr, m, x, y, z)
        zona = dm[0] if dm else 0
        if not zona or zona in CAPITALES:
            continue
        tramo = (zona, (nmin + nmax) // 6)
        if len(por[tramo]) >= CAZA_POR_TRAMO or any(
                m == o[0] and math.hypot(x - o[1], y - o[2]) < CAZA_SEPARA for k, v in por.items() if k[0] == zona for o in v):
            continue
        por[tramo].append((m, x, y))
        cuantos = defaultdict(int)
        for q in grupo:
            cuantos[q[3]] += 1
        ids = sorted(cuantos, key=lambda e: (-cuantos[e], e))[:2]
        tipo = ct[ids[0]].get("type") or 0
        salen.append((m, x, y, zona, nmin, nmax, int(round(porhora, -2)), lado, tipo, ids))
    salen.sort(key=lambda t: (t[3], t[4], t[5], -t[6], t[1]))
    cuentas["lugares"] = len(salen)
    cuentas["zonas"] = len({t[3] for t in salen})
    return {n + 1: t for n, t in enumerate(salen)}, dict(cuentas)


# ---------------------------------------------------------------------------
# 1.8.1 (punto 13): de quién es cada zona, del juego instalado
# ---------------------------------------------------------------------------
# AreaTable (tools/casc.py) dice el bando de cada zona: FactionGroupMask 2 = Alianza, 4 = Horda, 0 = de los dos; y la
# bandera 0x800 de sus Flags, santuario (nadie pelea ahí: la Isla Zephras). Las zonas son las áreas de arriba (padre 0)
# con un mapa (UiMapAssignment) de tipo zona (UiMap tipo 3). Los pueblos neutrales (Bahía del Botín, Gadgetzan,
# Trinquete, Vista Eterna...) no se distinguen en AreaTable de los de un bando: son los lugares donde para un grifo de
# los dos bandos (src/Alfa_Viajes/Nodos.lua, los «N» que viajes.py sacó de TaxiNodes del juego), con el área del
# terreno de ese punto (Terreno.en). Va a un bloque de src/Alfa_Nucleo/DatosPropios.lua (siempre cargado, sin abrir el
# paquete): AD.BandoZona (el contrato de antes), AD.DuenoZona y AD.PueblosNeutrales. Solo números.
BANDOS_LUA = RAIZ / "src" / "Alfa_Nucleo" / "DatosPropios.lua"
BANDOS_INICIO = "-- (tools/datos.py --bandos: desde aquí; no se edita a mano)"
BANDOS_FIN = "-- (tools/datos.py --bandos: hasta aquí)"
BANDOS_NODOS = RAIZ / "src" / "Alfa_Viajes" / "Nodos.lua"
UIMAP_TIPO_ZONA = 3
SANTUARIO = 0x800


def bandos_de_zonas(terreno=None):
    """-> (dueño { uiMapID: "A" | "H" | "D" | "S" }, área de cada zona { área: uiMapID },
    pueblos { área: (uiMapID, c, x, y) })"""
    sys.path.insert(0, str(RAIZ / "tools"))
    import casc
    t = terreno or Terreno()
    area = casc.tabla_completa(t.c, "AreaTable")  # [nombre, nombre, continente, padre, ..., 14 grupo, ..., 22 flags]
    ui = casc.tabla_completa(t.c, "UiMap")        # [.., id, padre, sistema, ..., 5 tipo]
    dueno, de_area = {}, {}
    for a, f in sorted(area.items()):
        if int(f[3] or 0) != 0 or a not in t.de_area:
            continue
        mapa = t.de_area[a]
        fila = ui.get(mapa)
        if not fila or int(fila[5] or 0) != UIMAP_TIPO_ZONA:
            continue
        grupo, flags = int(f[14] or 0), int((f[22] or (0, 0))[0] or 0)
        d = "A" if grupo == 2 else "H" if grupo == 4 else "S" if flags & SANTUARIO else "D"
        if mapa in dueno and dueno[mapa] != d:
            print(f"BANDOS: el mapa {mapa} tiene dos áreas de arriba con distinto dueño; queda {dueno[mapa]}")
            continue
        dueno[mapa], de_area[a] = d, mapa
    pueblos = {}
    texto = BANDOS_NODOS.read_text(encoding="utf-8") if BANDOS_NODOS.exists() else ""
    for linea in texto.splitlines():
        if "\t" not in linea:
            continue
        _, resto = linea.split("\t", 1)
        c = resto.split(";")
        if len(c) < 6 or c[5] != "N":
            continue
        try:
            m, x, y = int(c[0]), float(c[1]), float(c[2])
        except ValueError:
            continue
        r = t.en(m, x, y)
        if not r or not r[0]:
            continue
        a = r[0]
        zona = t.mapa_de(a)
        if zona is None or a in pueblos:
            continue
        # (un pueblo es un área de dentro: si el punto cae en el área de la zona entera, no hay pueblo que nombrar)
        if a in de_area:
            continue
        pueblos[a] = (zona, m, int(round(x)), int(round(y)))
    return dueno, de_area, pueblos


def escribir_bandos(dueno: dict, de_area: dict, pueblos: dict) -> bool:
    """Reescribe el bloque de DatosPropios.lua. -> cambió"""
    b = BANDOS_LUA.read_bytes()
    nl = "\r\n" if b"\r\n" in b else "\n"
    s = b.decode("utf-8")
    i, j = s.find(BANDOS_INICIO), s.find(BANDOS_FIN)
    if i < 0 or j < i:
        raise SystemExit(f"BANDOS: no encuentro el bloque en {BANDOS_LUA.name}")
    filas = [BANDOS_INICIO,
             "-- uiMapID = \"A\" (Alianza) | \"H\" (Horda) | \"D\" (disputada: de los dos) | \"S\" (santuario), de AreaTable"]
    def tabla(nombre, pares, por_linea):
        filas.append(f"local {nombre} = {{")
        for k in range(0, len(pares), por_linea):
            filas.append("\t" + " ".join(pares[k:k + por_linea]))
        filas.append("}")
    tabla("DUENO_ZONA", [f"[{m}] = \"{d}\"," for m, d in sorted(dueno.items())], 8)
    filas.append("-- el área de cada zona (AreaTable, la de arriba) -> su uiMapID: AD.BandoZona(área) como antes")
    tabla("AREA_ZONA", [f"[{a}] = {m}," for a, m in sorted(de_area.items())], 8)
    filas.append("-- los pueblos neutrales: área = { uiMapID de su zona, mapa del servidor, x, y } (yardas del mundo, donde para el grifo)")
    tabla("PUEBLOS", [f"[{a}] = {{ {z}, {m}, {x}, {y} }}," for a, (z, m, x, y) in sorted(pueblos.items())], 3)
    nuevo = s[:i] + nl.join(filas) + nl + s[j:]
    if nuevo == s:
        return False
    BANDOS_LUA.write_bytes(nuevo.encode("utf-8"))
    return True


def main_bandos() -> int:
    dueno, de_area, pueblos = bandos_de_zonas()
    cuenta = defaultdict(int)
    for d in dueno.values():
        cuenta[d] += 1
    cambio = escribir_bandos(dueno, de_area, pueblos)
    print(f"BANDOS: {len(dueno)} zonas (Alianza {cuenta['A']}, Horda {cuenta['H']}, disputadas {cuenta['D']}, "
          f"santuario {cuenta['S']}), {len(pueblos)} pueblos neutrales; "
          + ("DatosPropios.lua al día" if cambio else "sin cambios"))
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if "--bandos" in sys.argv:  # 1.8.1 (punto 13)
        return main_bandos()
    if "--mapas" in sys.argv:  # 1.5.8: solo tools/mapas.json contra el juego instalado
        avisos = revisar_marcos(marcos(), Terreno())
        for a in avisos:
            print("MAPAS:", a)
        print("MAPAS: tools/mapas.json coincide con el juego" if not avisos else f"MAPAS: {len(avisos)} diferencias")
        return 1 if avisos else 0
    v, cm = abrir("vmangos"), abrir("cmangos")
    bases = ""
    if not v and not cm:
        print("Faltan las bases: corre antes  python -I tools/fuentes.py")
        return 1
    # Los jefes de encuentro (de CMaNGOS) sirven para las dos bases.
    jefes = set()
    if cm and "instance_encounters" in {x[0] for x in cm.execute("select name from sqlite_master")}:
        jefes = {r["creditEntry"] for r in cm.execute("select creditEntry from instance_encounters where creditType = 0 and creditEntry > 0")}
    print("Armando desde VMaNGOS...")
    ft = plantillas_faccion(v)  # 1.5.0: el lado de cada PNJ (CMaNGOS no trae faction_template)
    d = armar(v, jefes, ft) if v else None
    if cm:
        print("Armando desde CMaNGOS...")
        dc = armar(cm, jefes, ft)
        bases = comparar_bases(d, dc) if d and "--sin-comparar" not in sys.argv else ""  # C18 (antes de juntar)
        d, cuenta = juntar(d, dc) if d else (dc, {k: (0, len(dc[k])) for k in dc})
        # 1.7.2 (16): a quién da o recibe una misión le falta a VMaNGOS en unas cuantas (2986, 7462, 7704): de CMaNGOS
        completas = [(q, k) for q, r in d["misiones"].items() for k in ("inicio", "fin")
                     if not r[k] and (dc["misiones"].get(q) or {}).get(k)]
        for q, k in completas:
            d["misiones"][q][k] = list(dc["misiones"][q][k])
        if completas:
            print("Quién la da o la recibe, solo en CMaNGOS:", ", ".join(f"{q} {k}" for q, k in completas))
    else:
        cuenta = {k: (len(d[k]), 0) for k in d}
    zs = d.pop("z", {})  # 1.5.0 (C22): las alturas no van al json (claves de tupla)
    cuenta.pop("z", None)
    aprendido = sumar_aprendido(d)
    print("Armando lo de la 1.5.0 (mazmorras, pesca, pools, catálogo de objetos)...")
    extra = armar_extra(v, cm, d)
    # 1.5.6 (equipo 6, F4): los jefes de las mazmorras de Forever que se aprendieron
    aprendido = {**(aprendido or {}), **sumar_mazmorras_aprendidas(d, extra)}
    if aprendido:
        print("Lo aprendido en Forever:", ", ".join(f"{k} {v}" for k, v in sorted(aprendido.items())))
    # 1.5.7 (H4, H6, H2): los encuentros del juego instalado, las 4 de Forever y el plano de cada mazmorra
    juego = encuentros_del_juego()
    extra["encuentros_juego"], c_ej = emparejar_encuentros(extra, d, juego)
    extra["planos"], c_pl = planos(extra, d, zs)
    print("Mazmorras (1.5.7):", ", ".join(f"{k} {n}" for k, n in sorted({**c_ej, **c_pl}.items())))
    print("Contenido (1.5.7):", ", ".join(f"{k} {len(extra.get(k, {}))}" for k in (
        "bestias", "habilidades_mascota", "armas", "bolsas", "especialidades", "rep_muerte", "mision_fiesta")))
    errores, avisos = revisar(d, plantillas_ids(v, cm))
    for a in avisos:
        print("AVISO:", a)
    if errores:
        for e in errores:
            print("ERROR:", e)
        print("DATOS: no se escribe el paquete (arregla lo de arriba)")
        return 1
    fr = marcos()
    # 1.5.8 (destinos): la zona y la altura de cada lugar, del terreno del juego instalado
    global TERRENO
    try:
        TERRENO = Terreno()
    except Exception as e:  # noqa: BLE001 (sin el juego: la rejilla de /alfa mapas, como antes)
        TERRENO = None
        print(f"AVISO: sin el juego instalado ({e}): la zona de cada lugar sale de la rejilla y no van alturas")
    if TERRENO:
        for a in revisar_marcos(fr, TERRENO):
            print("AVISO MAPAS:", a)
    n_ent = sumar_entradas_aprendidas(extra, fr)  # 1.5.7 (H5)
    if n_ent:
        print("Entradas de mazmorras aprendidas en Forever:", n_ent)
    if v:  # 1.5.9: los lugares de caza de "Hacer oro" (solo VMaNGOS trae las plantillas de facción)
        extra["caza"], c_caza = lugares_de_caza(v, ft, fr)
        print("Hacer oro (1.5.9):", ", ".join(f"{k} {n}" for k, n in sorted(c_caza.items())))
    SALIDA.mkdir(parents=True, exist_ok=True)
    (SALIDA / "alfa_datos.json").write_text(json.dumps(d, ensure_ascii=False, separators=(",", ":"), default=list), encoding="utf-8")
    historia = historia_forever()  # 1.5.6 (F2)
    print("Forever, del juego: %d líneas de historia, %d misiones con zonas" % (len(historia.get("lineas", {})), len(historia.get("zonas", {}))))
    sys.path.insert(0, str(RAIZ / "tools"))
    import metas as sin_lugar  # 1.7.2 (14 a 16)
    metas = sin_lugar.armar(d, extra, [v, cm], plantillas, lugares, zs, fr)
    print("Sin lugar (1.7.2):", ", ".join(f"{k} {len(x)}" for k, x in sorted(metas[2].items(), key=lambda x: -len(x[1]))))
    tam = escribir_paquete(d, fr, zs, extra, historia, metas)
    resumen = ["| Datos | De VMaNGOS | Añadidos de CMaNGOS |", "|---|---|---|"]
    for k, (a, b) in cuenta.items():
        resumen.append(f"| {k} | {a} | {b} |")
    print("\n".join(resumen))
    print("Paquete:", ", ".join(f"{k} {v // 1024} KB" for k, v in sorted(tam.items())))
    histo = histograma_radios(d)  # 1.4.9 (C20)
    print(texto_histograma(histo))
    for a in guardar_resumen(resumen_de(d, tam, histo)):  # 1.4.9 (R73)
        print("AVISO RESUMEN:", a)
    if "--sin-comparar" in sys.argv:
        return 0
    if not POLESTAR.exists():
        print("Sin upstream/ de Polestar: no hay con qué comparar.")
        return 0
    print("Comparando con Polestar...")
    texto = comparar(d, fr)
    NOTAS.parent.mkdir(parents=True, exist_ok=True)
    origen = ("tools/mapas.json (medidos por Alfa en el juego" + (", con la zona de cada punto)" if REJILLA else ")")) if (RAIZ / "tools" / "mapas.json").exists() else "el archivo de mapas de Polestar (provisional, hasta medirlos con /alfa mapas)"
    cuerpo = ("# Datos propios contra Polestar (1.4.6)\n\n"
              "Lo escribe `python -I tools/datos.py`; no se edita a mano.\n\n"
              "## De dónde salió cada cosa\n\n" + "\n".join(resumen) + "\n\n"
              "Paquete (`src/Alfa_Datos/`, viaja con Alfa y se carga al pedirlo): "
              + ", ".join(f"{k} {v // 1024} KB" for k, v in sorted(tam.items())) + ".\n\n"
              f"Del mundo al mapa con {origen}.\n\n"
              "## Radios de los grupos (1.4.9, C20)\n\n" + texto_histograma(histo) + "\n\n"
              + (bases + "\n" if bases else "") + texto + "\n")
    NOTAS.write_bytes(cuerpo.encode("utf-8"))
    print(texto)
    print(f"Escrito {NOTAS.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
