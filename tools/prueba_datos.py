"""Pruebas de tools/datos.py con bases de juguete en memoria (1.4.9, mejora C69).

Uso (desde la raíz):
  python -I tools/prueba_datos.py      corre los casos; código 1 si alguno falla

tools/datos.py arma los datos propios de Alfa desde VMaNGOS y CMaNGOS (SQLite de
cientos de MB que no se suben). Estos casos arman, en memoria (sqlite3
":memory:"), bases chiquitas con solo las tablas y columnas que lee datos.py, y
revisan cada regla que ya nos mordió o que es fácil de romper sin darse cuenta:
quién da y recibe (PNJ y objetos del mundo), los puntos de id 0 de CMaNGOS (R15),
los grupos de botín y las referencias (C15, C16), «basta una de estas» y
«mientras esté en tu diario» (C17), las fiestas (R19), los grupos de radio grande
(C20), el resumen que se compara entre corridas (R73), juntar las dos bases y
escribir el paquete (en una carpeta temporal: nunca toca src/Alfa_Datos).
tools/prueba.py lo corre (línea DATOS.PY).
"""
from __future__ import annotations

import math
import pathlib
import shutil
import sqlite3
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import datos  # noqa: E402

TABLAS = {
    "quest_template": "entry, QuestLevel, MinLevel, RequiredRaces, RequiredClasses, ReqCreatureOrGOId1, ReqCreatureOrGOCount1, "
                      "ReqItemId1, ReqItemCount1, PrevQuestId, NextQuestId, ExclusiveGroup, ZoneOrSort, LimitTime, SrcItemId",
    "creature_template": "entry, rank, npc_flags, level_min, level_max, loot_id",
    "gameobject_template": "entry, type, data1",
    "item_template": "entry, class, subclass, buy_price, sell_price, buy_count, stackable, start_quest",
    "creature_questrelation": "id, quest", "creature_involvedrelation": "id, quest",
    "gameobject_questrelation": "id, quest", "gameobject_involvedrelation": "id, quest",
    "creature": "guid, id, map, position_x, position_y, spawntimesecsmin",
    "gameobject": "guid, id, map, position_x, position_y",
    "creature_spawn_entry": "guid, entry",
    "reference_loot_template": "entry, item, ChanceOrQuestChance, groupid, mincountOrRef, maxcount",
    "creature_loot_template": "entry, item, ChanceOrQuestChance, groupid, mincountOrRef, maxcount",
    "gameobject_loot_template": "entry, item, ChanceOrQuestChance, groupid, mincountOrRef, maxcount",
    "npc_vendor": "entry, item, maxcount",
    "game_event": "entry, holiday",
    "game_event_creature": "guid, event", "game_event_gameobject": "guid, event",
}


def base(filas: dict) -> sqlite3.Connection:
    c = sqlite3.connect(":memory:")
    c.row_factory = sqlite3.Row
    for t, cols in TABLAS.items():
        c.execute(f"create table {t} ({cols})")
        n = len(cols.split(","))
        for f in filas.get(t, ()):
            f = tuple(f) + (None,) * (n - len(f))
            c.execute(f"insert into {t} values ({','.join('?' * n)})", f)
    return c


def juguete() -> dict:
    """La base de juguete «VMaNGOS»."""
    return {
        "quest_template": [
            # entry, nivel, min, razas, clases, matar id, cuántos, objeto, cuántos, prev, next, grupo, zona, límite, src
            (1, 5, 3, 0, 0, 100, 4, 0, 0, 0, 0, 0, 12),
            (2, 6, 4, 0, 0, 0, 0, 900, 8, 1, 0, 0, 12),
            (3, 7, 5), (4, 7, 5),                      # C17: 3 y 4 van en el grupo 7 y abren la 5
            (5, 8, 6),
            (6, 8, 6, 0, 0, 0, 0, 0, 0, 0, -7),       # C17: la 7 solo con la 6 en el diario
            (7, 9, 6),
        ],
        "creature_template": [(100, 0, 0, 1, 2, 0), (101, 3, 2, 20, 20, 5000), (102, 0, 4, 10, 10, 0),
                              (103, 0, 0, 5, 5, 0), (104, 0, 0, 5, 5, 0), (105, 0, 0, 5, 5, 0)],
        "gameobject_template": [(200, 2, 0), (201, 3, 6000)],
        "item_template": [(900, 12, 0, 0, 5, 1, 20, 0), (901, 0, 0, 100, 25, 5, 20, 0), (902, 4, 0, 0, 50, 1, 1, 0),
                          (903, 0, 0, 0, 1, 1, 1, 0)],
        "creature_questrelation": [(101, 1), (101, 2)],
        "creature_involvedrelation": [(102, 1)],
        "gameobject_questrelation": [(200, 3)],
        "gameobject_involvedrelation": [(200, 2)],
        "creature": [
            (1, 100, 0, 10.0, 10.0, 300), (2, 100, 0, 15.0, 12.0, 300), (3, 101, 0, 500.0, 500.0, 600),
            (4, 0, 0, 900.0, 900.0, 60),                     # R15: id 0 -> creature_spawn_entry
            (5, 103, 0, 50.0, 50.0), (6, 103, 0, 60.0, 50.0),  # R19: los dos puntos solo en la fiesta 141
            (7, 104, 0, 70.0, 70.0), (8, 104, 0, 2000.0, 70.0),  # R19: uno de fiesta y uno de siempre: no
            (9, 105, 0, 80.0, 80.0),                          # R19: un evento sin número de fiesta: no
            (10, 102, 0, 3000.0, 3000.0),
        ],
        "creature_spawn_entry": [(4, 100), (4, 102)],
        "gameobject": [(1, 200, 0, 300.0, 300.0), (2, 201, 1, -50.0, -50.0)],
        "game_event": [(1, 141), (2, 0), (3, 324)],
        "game_event_creature": [(5, 1), (6, 1), (7, 1), (9, 2)],
        "game_event_gameobject": [(2, 3)],
        "creature_loot_template": [
            (5000, 902, 50, 1, 1, 1), (5000, 903, 0, 1, 1, 1), (5000, 901, 0, 1, 1, 1),   # C15: grupo con 0 %
            (5000, 0, 100, 0, -77, 3),                                                    # C16: referencia x3
            (5000, 900, -80, 0, 1, 1),                                                    # de misión
        ],
        "reference_loot_template": [(77, 903, 50, 0, 1, 1)],
        "gameobject_loot_template": [(6000, 900, 40, 0, 1, 1)],
        "npc_vendor": [(102, 901, 0), (102, 900, 5)],
    }


def correr() -> tuple[list, int]:
    fallas, casos = [], 0

    def caso(nombre, cond, detalle=""):
        nonlocal casos
        casos += 1
        if not cond:
            fallas.append(f"{nombre}{': ' + str(detalle) if detalle else ''}")

    v = datos.armar(base(juguete()))
    m = v["misiones"]
    caso("quién da (PNJ)", m[1]["inicio"] == [101], m[1]["inicio"])
    caso("quién recibe (PNJ)", m[1]["fin"] == [102], m[1]["fin"])
    caso("quién da (objeto del mundo, negativo)", m[3]["inicio"] == [-200], m[3]["inicio"])
    caso("quién recibe (objeto del mundo)", m[2]["fin"] == [-200], m[2]["fin"])
    caso("objetivos matar/juntar", m[1]["objetivos"] == [datos.MATAR, 100, 4] and m[2]["objetivos"] == [datos.OBJETO, 900, 8],
         (m[1]["objetivos"], m[2]["objetivos"]))
    caso("antes (prev)", m[2]["antes"] == [1], m[2]["antes"])
    # C17: armar «una de»: 3 y 4 con NextQuestId 5 y ExclusiveGroup 7
    q = base(juguete())
    q.execute("update quest_template set NextQuestId = 5, ExclusiveGroup = 7 where entry in (3, 4)")
    v2 = datos.armar(q)
    caso("C17: basta una del grupo", v2["misiones"][5]["antes_una"] == [[3, 4]], v2["misiones"][5]["antes_una"])
    caso("C17: mientras esté en tu diario", m[7]["activa_antes"] == [6], m[7]["activa_antes"])
    # 1.5.0 (guías): las previas como el servidor (basta una; un ExclusiveGroup < 0 las pide todas)
    def con(sql):
        x = base(juguete())
        for linea in sql:
            x.execute(linea)
        return datos.armar(x)["misiones"]
    v3 = con(["update quest_template set NextQuestId = 5 where entry in (3, 4)"])
    caso("previas: dos que apuntan sin grupo -> basta una", v3[5]["antes"] == [] and v3[5]["antes_una"] == [[3, 4]],
         (v3[5]["antes"], v3[5]["antes_una"]))
    v3 = con(["update quest_template set NextQuestId = 5, ExclusiveGroup = -7 where entry in (3, 4)"])
    caso("previas: grupo < 0 -> todas", v3[5]["antes"] == [3, 4] and v3[5]["antes_una"] == [], (v3[5]["antes"], v3[5]["antes_una"]))
    v3 = con(["update quest_template set NextQuestId = 5 where entry = 3", "update quest_template set PrevQuestId = 1 where entry = 5"])
    caso("previas: PrevQuestId y una que apunta -> basta una", v3[5]["antes_una"] == [[1, 3]] and v3[5]["antes"] == [],
         (v3[5]["antes"], v3[5]["antes_una"]))
    v3 = con(["update quest_template set NextQuestId = 5 where entry = 3"])
    caso("previas: una sola que apunta -> obligatoria", v3[5]["antes"] == [3] and v3[5]["antes_una"] == [], (v3[5]["antes"], v3[5]["antes_una"]))
    v3 = con(["update quest_template set PrevQuestId = -6 where entry = 7", "update quest_template set NextQuestId = 0 where entry = 6"])
    caso("previas: PrevQuestId < 0 -> en el diario", v3[7]["activa_antes"] == [6] and v3[7]["antes"] == [], (v3[7]["activa_antes"], v3[7]["antes"]))
    v3 = con(["update quest_template set PrevQuestId = 3 where entry = 5", "update quest_template set ExclusiveGroup = -7 where entry in (3, 4)"])
    caso("previas: PrevQuestId en un grupo < 0 -> todo el grupo", v3[5]["antes"] == [3, 4], (v3[5]["antes"], v3[5]["antes_una"]))
    # R15
    caso("R15: el punto de id 0 va a cada id posible", any(p[1] == 900.0 for p in v["pnj"].get(102, ())) and
         sum(1 for p in v["pnj"][100] if p[1] == 900.0) == 1, (v["pnj"].get(100), v["pnj"].get(102)))
    caso("R15: nunca un id <= 0", all(i > 0 for i in v["pnj"]) and all(i > 0 for i in v["objetos_mundo"]))
    # C15/C16
    f = dict(v["objetos"][903]["pnj"]) if 903 in v["objetos"] else {}
    fuentes902 = dict(v["objetos"].get(902, {}).get("pnj", ()))
    caso("C15: el grupo con 0 % se reparte lo que queda", abs(fuentes902.get(101, 0) - 50) < 0.01 and
         abs(dict(v["objetos"].get(901, {}).get("pnj", ())).get(101, 0) - 25) < 0.01, (fuentes902, v["objetos"].get(901)))
    caso("C16: la referencia que se tira 3 veces (1-(1-p)^3)", abs(f.get(101, 0) - 87.5) < 0.01, f)
    caso("botín de jefe con objeto de misión negativo", any(i == 900 and p < 0 for i, p in v["botin"].get(101, ())), v["botin"].get(101))
    caso("vende con su maxcount", v["vende"].get(102) == [(900, 5), (901, 0)], v["vende"].get(102))
    # R19
    caso("R19: PNJ solo de fiesta, con su número", v["pnj_fiesta"].get(103) == [141], v["pnj_fiesta"])
    caso("R19: uno con un punto de siempre no es de fiesta", 104 not in v["pnj_fiesta"])
    caso("R19: un evento sin número de fiesta no cuenta", 105 not in v["pnj_fiesta"])
    caso("R19: objeto del mundo de fiesta", v["obj_fiesta"].get(201) == [324], v["obj_fiesta"])
    caso("R19: sin fiesta, nada", 100 not in v["pnj_fiesta"] and 200 not in v["obj_fiesta"])
    # revisar
    e, _ = datos.revisar(v)
    caso("revisar: la base de juguete está limpia", not e, e)
    mal = {k: (dict(x) if isinstance(x, dict) else x) for k, x in v.items()}
    mal["pnj_fiesta"] = dict(v["pnj_fiesta"])
    mal["pnj_fiesta"][9999] = [141]
    e, _ = datos.revisar(mal)
    caso("revisar: una fiesta de un PNJ sin lugar es error", any("pnj_fiesta" in x for x in e), e)
    # juntar: la fiesta de CMaNGOS solo para lo que VMaNGOS no tiene
    otra = juguete()
    otra["creature"] = list(otra["creature"]) + [(20, 100, 0, 10.0, 10.0), (21, 106, 0, 40.0, 40.0)]
    otra["creature_template"] = list(otra["creature_template"]) + [(106, 0, 0, 5, 5, 0)]
    otra["game_event_creature"] = [(1, 1), (2, 1), (4, 1), (20, 1), (21, 1)]
    c = datos.armar(base(otra))
    caso("juntar: la otra base hace «de fiesta» al 100", c["pnj_fiesta"].get(100) == [141], c["pnj_fiesta"])
    j, cuenta = datos.juntar(datos.armar(base(juguete())), c)
    caso("juntar: VMaNGOS lo tiene siempre: no es de fiesta", 100 not in j["pnj_fiesta"], j["pnj_fiesta"])
    caso("juntar: lo que solo trae la otra base, con su fiesta", j["pnj_fiesta"].get(106) == [141] and 106 in j["pnj"], j["pnj_fiesta"])
    caso("juntar: cuenta lo de cada base", cuenta["pnj"][1] == 1, cuenta.get("pnj"))
    # C20
    lejos = [(0, float(x), 0.0) for x in range(0, 60, 6)] + [(0, 600.0 + x, 0.0) for x in range(0, 60, 6)]
    partes = datos._partir(0, [(x, y) for _, x, y in lejos])
    caso("C20: dos montones lejanos se parten en dos", len(partes) == 2 and all(p[3] <= 2 * datos.RADIO for p in partes), partes)
    s, pts = 12345, []
    for _ in range(600):
        s = (s * 1103515245 + 12345) % 2147483648
        x = (s % 4000) / 2.0
        s = (s * 1103515245 + 12345) % 2147483648
        pts.append((0, x, (s % 4000) / 2.0))
    g = datos.grupos(pts)
    caso("C20: ningún grupo pasa de 2·RADIO", all(r <= 2 * datos.RADIO for _, _, _, r, _ in g), max(r for _, _, _, r, _ in g))
    caso("C20: ningún punto se pierde", sum(n for *_, n in g) == len(pts), sum(n for *_, n in g))
    caso("C20: siempre lo mismo", datos.grupos(pts) == g)
    h = datos.histograma_radios(v)
    caso("C20: histograma por tipo", set(h) == {"pnj", "objetos_mundo"} and len(h["pnj"]) == len(datos.HISTO) + 1, h)
    # R73
    viejo = {"cuentas": {"pnj": 1000, "misiones": 100, "botin": 10}, "paquete": {"Pnj.lua": 1000}}
    nuevo = {"cuentas": {"pnj": 970, "misiones": 125, "botin": 10, "vende": 3}, "paquete": {"Pnj.lua": 1005}}
    av = datos.comparar_resumen(viejo, nuevo)
    caso("R73: avisa una caída de más del 2 %", any("pnj" in a and "CAYÓ" in a for a in av), av)
    caso("R73: avisa un crecimiento de más del 20 %", any("misiones" in a and "CRECIÓ" in a for a in av), av)
    caso("R73: lo nuevo se dice", any("vende" in a and "nuevo" in a for a in av), av)
    caso("R73: lo que casi no cambia, no", not any("botin" in a or "Pnj.lua" in a for a in av), av)
    caso("R73: sin corrida anterior, nada", datos.comparar_resumen(None, nuevo) == [])
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="alfa_datospy_"))
    try:
        ruta = tmp / "resumen.json"
        datos.guardar_resumen(viejo, ruta)
        av2 = datos.guardar_resumen(nuevo, ruta)
        caso("R73: guardar compara con el de antes", any("CAYÓ" in a for a in av2), av2)
        # El paquete, en una carpeta temporal
        antes = datos.PAQUETE
        datos.PAQUETE = tmp / "Alfa_Datos"
        try:
            datos.escribir_paquete(v)
        finally:
            datos.PAQUETE = antes
        pnj = (tmp / "Alfa_Datos" / "Pnj.lua").read_text(encoding="utf-8")
        om = (tmp / "Alfa_Datos" / "ObjetosMundo.lua").read_text(encoding="utf-8")
        mi = (tmp / "Alfa_Datos" / "Misiones.lua").read_text(encoding="utf-8")
        caso("paquete: la versión del formato", f'D.Agregar("esquema", "{datos.ESQUEMA}")' in mi)
        caso("paquete: las fiestas de PNJ", 'D.Agregar("pnj_fiesta", [[\n103\t141\n]])' in pnj, pnj[-200:])
        caso("paquete: las fiestas de objetos", 'D.Agregar("obj_fiesta", [[\n201\t324\n]])' in om, om[-200:])
        caso("paquete: sin letras en los datos de fiesta", all(not any(ch.isalpha() for ch in l.split("\t", 1)[-1])
                                                              for l in pnj.split('D.Agregar("pnj_fiesta"')[1].splitlines()[1:-1]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    caso("RADIO sin cambiar", math.isclose(datos.RADIO, 60.0))
    # 1.5.0 (paquete 3)
    caso("1.5.0: el lado de un PNJ hostil solo a la Horda es la Alianza", datos.lado_de({"hostile_mask": 4}) == 1)
    caso("1.5.0: hostil solo a la Alianza, la Horda", datos.lado_de({"hostile_mask": 10}) == 2)
    caso("1.5.0: hostil a los dos (o a nadie), ninguno", datos.lado_de({"hostile_mask": 6}) == 0 and datos.lado_de({"hostile_mask": 0}) == 0
         and datos.lado_de(None) == 0)
    caso("1.5.0: _c toma el primer nombre que exista", datos._c({"b": 3}, "a", "b") == 3 and datos._c({}, "a", d=7) == 7)
    # C22: fuera de los continentes cada grupo lleva su altura; en un continente, no.
    zs = {(36, 10.0, 10.0): 55, (36, 12.0, 11.0): 57}
    caso("C22: la altura del punto más cercano al centro", datos.lugares([(36, 10.0, 10.0), (36, 12.0, 11.0)], zs).count(",") == 4,
         datos.lugares([(36, 10.0, 10.0), (36, 12.0, 11.0)], zs))
    caso("C22: en un continente no hay altura", datos.lugares([(0, 10.0, 10.0)], {(0, 10.0, 10.0): 5}).count(",") == 3)
    # 1.5.0 (ESQUEMA 5, paridad): la zona de cada lugar de un continente, solo cuando cambia
    # (de la rejilla de tools/mapas.json); fuera de los continentes, nunca.
    if (pathlib.Path(datos.__file__).resolve().parent / "mapas.json").exists():
        fr = datos.marcos()
        t = datos.lugares([(0, -8773.0, -151.0), (0, -9233.0, 267.0), (0, -10364.0, 244.0)], None, fr)
        caso("1.5.0 zona: cada lugar con su zona, solo cuando cambia",
             t == "0,-8773,-151,0,,1429|0,-9233,267,0|0,-10364,244,0,,1431", t)
        caso("1.5.0 zona: fuera de los continentes no lleva zona",
             datos.lugares([(36, 10.0, 10.0)], {(36, 10.0, 10.0): 5}, fr) == "36,10,10,0,5")
        mar = datos.lugares([(0, -8773.0, -151.0), (0, 7000.0, 15000.0)], None, fr)
        caso("1.5.0 zona: un lugar sin zona después de uno con zona la corta (0)", mar.endswith(",,0"), mar)
    # 1.5.0, oleada 3: quién enseña cada receta y cada rango de oficio (datos.instructores)
    v2 = sqlite3.connect(":memory:")
    v2.row_factory = sqlite3.Row
    v2.execute("create table npc_trainer (entry, spell, spellcost, reqskill, reqskillvalue, reqlevel, build_min, build_max)")
    v2.execute("create table npc_trainer_template (entry, spell, spellcost, reqskill, reqskillvalue, reqlevel, build_min, build_max)")
    # 500 enseña el rango Aprendiz de Herrería (hechizo 9001 -> 2018) y una receta (9002 -> 2663, 50 de cobre);
    # 501 por plantilla 7 enseña el Oficial (9003 -> 3100); 502 solo en un parche viejo (build 4000).
    v2.executemany("insert into npc_trainer values (?,?,?,?,?,?,?,?)",
                   [(500, 9001, 10, 0, 0, 5, 0, 5875), (500, 9002, 50, 164, 30, 0, 0, 5875), (502, 9001, 10, 0, 0, 5, 0, 4000)])
    v2.execute("insert into npc_trainer_template values (7, 9003, 500, 164, 50, 10, 0, 5875)")
    cm2 = sqlite3.connect(":memory:")
    cm2.row_factory = sqlite3.Row
    cm2.execute("create table npc_trainer (entry, spell, spellcost, reqskill, reqskillvalue, reqlevel)")
    # CMaNGOS dice otro costo de la receta (VMaNGOS manda) y suma un PNJ para un rango nuevo (Experto)
    cm2.executemany("insert into npc_trainer values (?,?,?,?,?,?)", [(500, 9002, 99, 164, 30, 0), (503, 9004, 1000, 164, 125, 20)])
    hay2 = {v2: {"npc_trainer", "npc_trainer_template"}, cm2: {"npc_trainer"}}
    efs = {9001: [(36, 0, 1, 0, 2018, 0)], 9002: [(36, 0, 1, 0, 2663, 0)], 9003: [(36, 0, 1, 0, 3100, 0)],
           9004: [(36, 0, 1, 0, 3538, 0)],
           2018: [(118, 0, 1, 164, 0, 0)], 3100: [(118, 0, 2, 164, 0, 0)], 3538: [(118, 0, 3, 164, 0, 0)],
           18260: [(118, 0, 4, 185, 0, 0)], 2663: [(24, 0, 1, 0, 0, 2853)]}
    ct2 = {500: {"entry": 500}, 501: {"entry": 501, "trainer_id": 7}, 502: {"entry": 502}, 503: {"entry": 503}}
    cat2 = {16073: (9, 5, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 18260)}
    ens, ofi = datos.instructores([v2, cm2], hay2, efs, ct2, cat2)
    caso("1.5.0 o3: la receta la enseña quien lanza su hechizo «aprender» (efecto 36)", 500 in ens.get(2663, {}), ens.get(2663))
    caso("1.5.0 o3: VMaNGOS manda en lo que cobra", ens.get(2663, {}).get(500, (0,))[0] == 50, ens.get(2663))
    caso("1.5.0 o3: el rango por su efecto 118 y su paso", ofi.get(164, ("",))[0] == "500", ofi.get(164))
    caso("1.5.0 o3: una fila de un parche viejo no cuenta", "502" not in str(ofi.get(164, ("",))[0]), ofi.get(164))
    caso("1.5.0 o3: por plantilla (creature_template.trainer_id)", ofi.get(164, ("", ""))[1] == "501", ofi.get(164))
    caso("1.5.0 o3: CMaNGOS llena el rango que VMaNGOS no trae", ofi.get(164, ("", "", ""))[2] == "503", ofi.get(164))
    caso("1.5.0 o3: el libro que enseña un rango", ofi.get(185, (0,) * 8)[7] == 16073, ofi.get(185))
    experiencia(caso)
    niveles(caso)
    recompensas_aprendidas(caso)
    bandos(caso)
    return fallas, casos


def recompensas_aprendidas(caso):
    """1.8.1 (punto 9): lo que da una misión, aprendido en el juego (tools/aprende.py «recompensas» y «elegir»), entra a
    la misión (como [objeto, 1, ...]) solo donde las bases no lo dicen: de ahí salen las fuentes del objeto."""
    import json
    vacia = {k: (list(v) if isinstance(v, list) else v) for k, v in datos.CAMPOS_MISION.items()}
    d = {"misiones": {697: dict(vacia, recompensas=[4975, 1], elegir=[])}, "pnj": {}, "objetos_mundo": {}}
    a = {"misiones": {"990101": {"inicio": [268], "fin": [268], "nivel": 30, "recompensas": [211527, 211528],
                                 "elegir": [880101, 880102]},
                      "697": {"recompensas": [4975, 999999, -3, "x"]},
                      "990102": {"recompensas": [211529]}}}  # (a medias: sin quién la recibe, no entra)
    with tempfile.TemporaryDirectory() as t:
        ruta = pathlib.Path(t) / "aprendido.json"
        ruta.write_text(json.dumps(a), encoding="utf-8")
        cuenta = datos.sumar_aprendido(d, ruta)
    q = d["misiones"].get(990101) or {}
    caso("1.8.1 (9): la de Forever entra con lo que da", q.get("recompensas") == [211527, 1, 211528, 1], q.get("recompensas"))
    caso("1.8.1 (9): y con lo que se elige", q.get("elegir") == [880101, 1, 880102, 1], q.get("elegir"))
    caso("1.8.1 (9): la de las bases solo suma lo que no tenía (sin basura)",
         d["misiones"][697]["recompensas"] == [4975, 1, 999999, 1], d["misiones"][697]["recompensas"])
    caso("1.8.1 (9): una a medias no entra", 990102 not in d["misiones"])
    caso("1.8.1 (9): se cuentan", cuenta.get("recompensas aprendidas") == 5, dict(cuenta))


def bandos(caso):
    """1.8.1 (punto 13): el bloque de DatosPropios.lua que escribe `datos.py --bandos` (con un archivo de juguete)."""
    antes = datos.BANDOS_LUA
    with tempfile.TemporaryDirectory() as t:
        ruta = pathlib.Path(t) / "DatosPropios.lua"
        ruta.write_bytes(("a\r\n" + datos.BANDOS_INICIO + "\r\nviejo\r\n" + datos.BANDOS_FIN + "\r\nb\r\n").encode("utf-8"))
        datos.BANDOS_LUA = ruta
        try:
            cambio = datos.escribir_bandos({1429: "A", 1417: "D", 2521: "S"}, {12: 1429, 45: 1417},
                                           {35: (1434, 0, -14444, 510)})
            otra = datos.escribir_bandos({1429: "A", 1417: "D", 2521: "S"}, {12: 1429, 45: 1417},
                                         {35: (1434, 0, -14444, 510)})
            texto = ruta.read_bytes().decode("utf-8")
        finally:
            datos.BANDOS_LUA = antes
    caso("1.8.1 (13): escribe el bloque", cambio and "viejo" not in texto and '[1417] = "D",' in texto
         and "[45] = 1417," in texto and "[35] = { 1434, 0, -14444, 510 }," in texto, texto)
    caso("1.8.1 (13): lo de afuera del bloque no se toca (ni sus finales de línea)",
         texto.startswith("a\r\n" + datos.BANDOS_INICIO) and texto.endswith(datos.BANDOS_FIN + "\r\nb\r\n")
         and "\n" not in texto.replace("\r\n", ""), repr(texto[-60:]))
    caso("1.8.1 (13): la segunda vez, sin cambios", not otra)


# Los rangos de nivel de siempre de cada zona clásica, como los dice el mapa del juego (solo
# para revisar tools/niveles.py: no van en el paquete).
RANGOS_CLASICOS = {
    1411: (1, 10), 1412: (1, 10), 1413: (10, 25), 1416: (30, 40), 1417: (30, 40), 1418: (35, 45), 1419: (45, 55),
    1420: (1, 10), 1421: (10, 20), 1422: (51, 58), 1423: (53, 60), 1424: (20, 30), 1425: (40, 50), 1426: (1, 10),
    1427: (43, 50), 1428: (50, 58), 1429: (1, 10), 1430: (55, 60), 1431: (18, 30), 1432: (10, 20), 1433: (15, 25),
    1434: (30, 45), 1435: (35, 45), 1436: (10, 20), 1437: (20, 30), 1438: (1, 10), 1439: (10, 20), 1440: (18, 30),
    1441: (25, 35), 1442: (15, 27), 1443: (30, 40), 1444: (40, 50), 1445: (35, 45), 1446: (40, 50), 1447: (45, 55),
    1448: (48, 55), 1449: (48, 55), 1451: (55, 60), 1452: (55, 60),
}


def niveles(caso):
    """1.5.0 (paridad): el rango de niveles de cada zona sale de tools/niveles.py, no del
    juego. La regla es la de Niveles.lua (Nv.DeLista, la misma del banco) y la tabla del
    paquete (src/Alfa_Mundo/NivelesDatos.lua) está al día con los datos y los mapas."""
    import re
    import niveles as nv
    # La regla: 100 de 20 a 29 y 30 bichitos de nivel 1 -> 20-28 (como prueba_149_b_mundo).
    lista = [(n, 10) for n in range(20, 30)] + [(1, 30)]
    caso("1.5.0 niveles: del 10 % al 90 %, sin bichitos", nv.de_lista(lista) == (20, 28), nv.de_lista(lista))
    caso("1.5.0 niveles: con 3 lugares no inventa un rango", nv.de_lista([(10, 3)]) is None, nv.de_lista([(10, 3)]))
    # Las constantes, las mismas que en el juego.
    raiz = pathlib.Path(__file__).resolve().parent.parent
    lua = (raiz / "src" / "Alfa_Mundo" / "Niveles.lua").read_text(encoding="utf-8")
    m1, m2 = re.search(r"local MINIMO = (\d+)", lua), re.search(r"local BICHITOS = (\d+)", lua)
    caso("1.5.0 niveles: MINIMO y BICHITOS iguales en Niveles.lua y niveles.py",
         m1 and m2 and int(m1.group(1)) == nv.MINIMO and int(m2.group(1)) == nv.BICHITOS, (m1 and m1.group(1), m2 and m2.group(1)))
    # La tabla del paquete, al día (si están los datos y los mapas).
    if nv.PNJ.exists() and nv.MAPAS.exists() and nv.SALIDA.exists():
        import contextlib
        import io
        guardado = nv.SALIDA.read_bytes()
        tmp = pathlib.Path(tempfile.mkdtemp()) / "NivelesDatos.lua"
        viejo, nv.SALIDA = nv.SALIDA, tmp
        try:
            with contextlib.redirect_stdout(io.StringIO()):
                nv.main()
            caso("1.5.0 niveles: NivelesDatos.lua al día (python -I tools/niveles.py)", tmp.read_bytes() == guardado)
            t = tmp.read_text(encoding="utf-8")
            elwynn = re.search(r"\[1429\] = \{ (\d+), (\d+) \}", t)
            caso("1.5.0 niveles: el Bosque de Elwynn empieza en nivel 1", elwynn and elwynn.group(1) == "1", elwynn and elwynn.group(0))
            # Contra los rangos de siempre del mapa del juego (solo para revisar: no viajan).
            # Ninguna zona a más de 3 niveles (la 1.5.0 de antes daba Los Baldíos 3-23).
            hechos = {int(z): (int(a), int(b)) for z, a, b in re.findall(r"\[(\d+)\] = \{ (\d+), (\d+) \}", t)}
            lejos = [f"{z}: {hechos.get(z)} y no {r}" for z, r in sorted(RANGOS_CLASICOS.items())
                     if not hechos.get(z) or abs(hechos[z][0] - r[0]) > 3 or abs(hechos[z][1] - r[1]) > 3]
            caso("1.5.0 niveles: cada zona a 3 niveles o menos de su rango de siempre", not lejos, lejos)
            caso("1.5.0 niveles: las capitales no llevan rango", not any(z in hechos for z in nv.CIUDADES), sorted(set(hechos) & nv.CIUDADES))
        finally:
            nv.SALIDA = viejo
            shutil.rmtree(tmp.parent, ignore_errors=True)


def experiencia(caso):
    """1.5.0 (oleada 3, C): una sola regla de experiencia. La de Rutas en el juego
    (src/Alfa_Rutas/Datos.lua: M.XP) es la misma de tools/guias.py (factor_mision,
    diferencia_cero) y su tabla de niveles es la de las bases (player_xp_for_level)."""
    import re
    import guias
    raiz = pathlib.Path(__file__).resolve().parent.parent
    lua = (raiz / "src" / "Alfa_Rutas" / "Datos.lua").read_text(encoding="utf-8")

    def tabla(nombre):
        m = re.search(r"XP\." + nombre + r" = \{(.*?)\n\}", lua, re.S) or re.search(r"XP\." + nombre + r" = \{(.*?)\}\n", lua, re.S)
        return m.group(1) if m else ""
    nivel = [int(x) for x in re.findall(r"\d+", tabla("NIVEL"))]
    cero = [tuple(map(int, p)) for p in re.findall(r"\{\s*(\d+),\s*(\d+)\s*\}", tabla("CERO"))]
    parte = {int(k): float(v) for k, v in re.findall(r"\[(\d+)\]\s*=\s*([\d.]+)", tabla("PARTE"))}
    caso("1.5.0 o3: M.XP.CERO = diferencia_cero de guias.py",
         len(cero) > 5 and all(guias.diferencia_cero(L) == next((z for t, z in cero if L <= t), 17) for L in range(1, 61)), cero)
    caso("1.5.0 o3: M.XP.PARTE = factor_mision de guias.py",
         all(abs(guias.factor_mision(30, 30 - d) - (1.0 if d <= 5 else parte.get(d, 0.1))) < 1e-9 for d in range(-3, 15)), parte)
    base = raiz / "fuentes" / "vmangos" / "mundo.sqlite"
    if base.is_file():
        c = sqlite3.connect(str(base))
        xs = [r[0] for r in c.execute("select xp_for_next_level from player_xp_for_level where lvl <= 60 order by lvl")]
        caso("1.5.0 o3: M.XP.NIVEL = player_xp_for_level de las bases", xs == nivel, (len(xs), len(nivel)))
    else:
        caso("1.5.0 o3: M.XP.NIVEL tiene los 60 niveles", len(nivel) == 60, len(nivel))


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    fallas, casos = correr()
    for f in fallas:
        print("FALLA", f)
    print(f"DATOS.PY: {len(fallas)} fallas en {casos} casos")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())
