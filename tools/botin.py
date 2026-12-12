"""Alfa 1.7.0 (D1, D2): el botín de toda criatura, en su propio paquete a pedido (Alfa_Datos_Botin).

Uso (desde la raíz):
  python -I tools/botin.py              arma src/Alfa_Datos_Botin desde fuentes/<base>/mundo.sqlite
                                        (python -I tools/fuentes.py las baja; no van en git)
  python -I tools/botin.py --revisar    revisa el paquete armado (lo corre tools/prueba.py): formato, %
                                        entre 0 y 100, ids en orden, cuántas criaturas, .toc y licencias; con
                                        las bases en disco, además, que esté al día con este armador

Antes (hasta la 1.6.x) Alfa tenía el botín completo solo de 253 jefes (Alfa_Datos/Botin.lua) y, para las
demás criaturas, una lista al revés hecha desde «quién suelta cada objeto» con tope de 15 por objeto
(AD.LoQueSuelta, incompleta a propósito). Las bases libres traen 4 164 criaturas con su tabla.

Lo que va, por criatura (una línea «id<TAB>campos», campos por «;», listas por «,»; ids en orden):
  1 objetos     id,%,...  de 1 % para arriba, los de misión (% negativo) y los raros propios (verdes o
                mejores que sueltan POCOS o menos, desde RARO %); de más probable a menos; hasta TOPE
  2 cuántos     id,mín,máx,...  solo los que dejan más de uno
  3 del mundo   calidad,%,nivel mín,nivel máx,...  lo que sueltan casi todas las criaturas de su nivel
                (referencias de más de GRANDE objetos u objetos que sueltan más de POCOS), sumado por calidad
                («un verde al azar de nivel 20-25»); el % es la suma (cuántos por cada 100 muertes)
  4 oro         mín,máx (cobre)
  5 desuello    id,%,...  (desde MIN_PIEL %)
  6 robo        id,%,...  (desde MIN_ROBO %)
Los % son los de las bases (servidores hechos por la comunidad, no de Blizzard): en el juego se dicen
«aprox.» y al lado va lo que viste tú (Alfa_Nucleo/Aprende.lua).

1.7.0 (M4, M9), dos archivos más en el mismo paquete:
  Grupos.lua  (tipo «grupos»)  los grupos de enemigos de cada mazmorra con plano (las mismas yardas de la
              instancia que los jefes de «planos», como UnitPosition dentro): una línea por mapa,
              «wx,wy,z,npc,n,npc,n|...» (sin los jefes, las alimañas ni los PNJ amigos o con servicio)
  Quien.lua   (tipo «quien»)   quién suelta cada objeto que sueltan más de DT.FUENTES_TOPE criaturas (lo que
              Alfa_Datos corta en 15): «npc,%,...» de más probable a menos, hasta TOPE_QUIEN

1.7.1 (E2), un archivo más:
  Zonas.lua   (tipos «zona_pnj» y «mazmorra_pnj»)  los enemigos de cada zona (uiMapID) y de cada mazmorra
              (número de mapa): «npc,n,npc,n,...» (n = en cuántos puntos aparece ahí), de más a menos. La zona
              de cada punto es la del lugar más cercano de esa criatura en Alfa_Datos/Pnj.lua (la del terreno
              del juego). Sin lo que solo sale en una fiesta, sin alimañas y sin gente de un bando.

1.7.2 (27): las criaturas propias de Forever (ninguna base las trae) entran con lo aprendido en el juego
(tools/aprendido.json «botin»), desde MIN_VISTO cuerpos: con menos, el % no dice nada. Salen en «suelta» y, si se
sabe dónde viven, en su zona de Zonas.lua.

y src/Alfa_Mazmorras/JefesInvocados.lua (M5): dónde aparecen los jefes que no están puestos desde el
principio (los invoca un guion de la visita, o salen de otro PNJ u objeto): por eso «planos» no los trae.
El lugar sale de los guiones de las bases (*_scripts con la orden 10, invocar) o del PNJ u objeto de
DONDE_OTRO; solo si cae dentro del recuadro del plano de su mazmorra.

Las cuentas son las de tools/datos.py (grupos, referencias que se tiran `maxcount` veces, el mejor % por
objeto), más referencias dentro de referencias (hasta HONDO). Solo números: los nombres los da el juego.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import datos as DT  # noqa: E402

PAQUETE = DT.RAIZ / "src" / "Alfa_Datos_Botin"
ARCHIVO = "Botin.lua"
ESQUEMA_BOTIN = 1   # súbelo cuando cambie lo que lee Alfa_Nucleo/DatosBotin.lua (y su BOT.ESQUEMA)
MIN_PCT = 1.0       # lo que se lista: de 1 % para arriba (o de misión)
RARO_PCT = 0.05     # y los raros propios desde 0,05 %
MIN_VISTO = 10      # (1.7.2) cuerpos abiertos en el juego para que una criatura de Forever entre (AD.BOTIN_SEGURO)
POCOS = 40          # un objeto que sueltan POCOS criaturas o menos no es «de todo el mundo»
GRANDE = 20         # una referencia de más de GRANDE objetos es botín «de todo el mundo»
TOPE = 40           # objetos listados por criatura
TOPE_ROBO = 20
MIN_PIEL = 0.5
MIN_ROBO = 1.0
MIN_MUNDO = 0.1     # una calidad del mundo que suma menos que esto no va
HONDO = 3           # referencias dentro de referencias
MINIMO = 4000       # criaturas: menos que esto es un paquete roto (las bases traen 4 164 con tabla)
TOPE_QUIEN = 100    # (M9) criaturas por objeto en «quien»: las de más %; con más, elegir el más cercano cuesta
GRUPO_YD = 14.0     # (M4) enemigos a menos de esto (en el suelo) y
GRUPO_Z = 8.0       #      a menos de esto de altura son un mismo grupo
MIN_QUIEN_MAPAS = 20  # mazmorras con grupos: menos que esto es un paquete roto
ARCHIVO_GRUPOS = "Grupos.lua"
ARCHIVO_QUIEN = "Quien.lua"
ARCHIVO_ZONAS = "Zonas.lua"
MIN_ZONAS = 40      # (E2) zonas con enemigos: menos que esto es un paquete roto
MIN_ZONA_PARES = 2500
ARCHIVO_INVOCADOS = DT.RAIZ / "src" / "Alfa_Mazmorras" / "JefesInvocados.lua"
# (M5) Jefes que salen de otro PNJ o de un objeto de la mazmorra -> ("npc" | "go", [ids]). El lugar, de las bases.
DONDE_OTRO = {
    643: ("npc", [642]),            # Sneed sale de su trituradora
    7361: ("npc", [7998]),          # Grubbis llega donde Emi pone las cargas
    7355: ("go", [148917]),         # Tuten'kah, al tocar el gong
    8443: ("go", [148418, 148419, 148420, 148421]),  # el Avatar, en medio de las llamas eternas
    10268: ("npc", [10220]),        # Gizrul, al caer Halycon
    10264: ("go", [175245]),        # Solakar, en la Llama del Padre
    9537: ("go", [164911]),         # Hurley, por sus barriles
    10813: ("npc", [10812]),        # Balnazzar es el Gran Cruzado
    11583: ("npc", [10162]),        # Nefarian, donde Victor
    12018: ("go", [179703]),        # Mayordomo, junto a su cofre
    15517: ("npc", [15957]),        # Ouro, de su montón de tierra
    15989: ("go", [181356]),        # Sapphiron, de sus huesos
}
DONDE_OTRO_ENC = {(533, 692): ("npc", [16062])}  # los Cuatro Jinetes (el encuentro no trae PNJ)
MARGEN_PLANO = 150.0  # yardas: un lugar más lejos que esto del recuadro del plano no es de esa mazmorra
LICENCIAS = (("vmangos", "LICENSE", "LICENSE-VMaNGOS.txt"), ("cmangos", "LICENSE.md", "LICENSE-CMaNGOS.md"),
             ("cmangos", "COPYRIGHT.md", "COPYRIGHT-CMaNGOS.md"))

TOC = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Botín
## Notes: Lo que suelta cada criatura, con su probabilidad, su oro, su piel y lo que se le puede robar. Se carga al pedirlo, nunca en combate.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa_Nucleo
## LoadOnDemand: 1
## Category: Alfa

Botin.lua
Grupos.lua
Quien.lua
Zonas.lua
"""
LEEME = """# Alfa_Datos_Botin

El botín de cada criatura (1.7.0): todo lo que suelta con su probabilidad, cuántos deja, lo que
cae de todo el mundo (sumado por calidad), su oro, su piel y lo que se le puede robar. Lo arma
`python -I tools/botin.py` desde las dos bases libres de abajo; no se edita a mano. Va aparte
porque solo lo piden la ficha de una criatura, su cuadro y «Hacer oro»: quien no los usa no lo carga.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números (ids, porcentajes, cantidades, niveles, cobre). Ningún texto de Blizzard: los nombres
los da el juego. Los porcentajes vienen de servidores hechos por la comunidad, no de Blizzard: Alfa
los enseña como aproximados. World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas
bases están afiliadas a Blizzard.
"""
CABECERA = ("-- Alfa - Botín de cada criatura: armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y\n"
            "-- CMaNGOS Classic-DB (GPL-3.0); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el juego.\n"
            "-- Una línea por criatura: id<TAB>objetos;cuántos;del mundo;oro;desuello;robo (ver tools/botin.py).\n"
            "local D = AlfaDatos if not (D and D.Agregar) then return end\n")


def tablas(c, tabla) -> dict:
    t = defaultdict(list)
    for r in DT.filas(c, tabla):
        t[r["entry"]].append(r)
    return t


def recorrer(filas_, ref, factor=1.0, n=1, hondo=0, grande=False, cuenta=None, arriba=True):
    """(objeto, % por muerte, fila, de misión, de una referencia grande) de un pedazo de tabla.
    Como tools/datos.py (probabilidades_botin): los grupos (_probabilidades), una referencia se tira
    `maxcount` veces (1-(1-p)^n) y su fila vale `chance or 100`. De misión, solo lo directo de arriba.
    `cuenta`, si viene: {"hondas": referencias que se quedaron sin abrir por HONDO}."""
    for r, ch in DT._probabilidades(filas_):
        m = r.get("mincountorref") or 0
        if m < 0:
            sub = ref.get(-m)
            if not sub:
                continue
            if hondo >= HONDO:
                if cuenta is not None:
                    cuenta["hondas"] = cuenta.get("hondas", 0) + 1
                continue
            p_fila = DT.veces(ch or 100, n) if n > 1 else (ch or 100)
            yield from recorrer(sub, ref, factor * p_fila / 100, r.get("maxcount") or 1, hondo + 1,
                                grande or len(sub) > GRANDE, cuenta, False)
        else:
            p = DT.veces(ch, n) if n > 1 else ch
            quest = arriba and (r.get("chanceorquestchance") or 0) < 0
            yield r["item"], factor * p, r, quest, grande


def grupos_pasados(filas_) -> int:
    """Grupos cuyos % fijos suman más de 100 (un error de la base: se cuentan en la nota)."""
    g = defaultdict(float)
    for r in filas_:
        if r.get("groupid"):
            g[r["groupid"]] += abs(r.get("chanceorquestchance") or 0)
    return sum(1 for v in g.values() if v > 100.0001)


def nivel_de(it, item) -> int:
    r = it.get(item) or {}
    n = int(DT._c(r, "required_level", "requiredlevel") or 0)
    return n if n > 0 else int(DT._c(r, "item_level", "itemlevel") or 0)


def calidad_de(it, item) -> int:
    return int(DT._c(it.get(item) or {}, "quality") or 0)


def armar_base(c) -> tuple[dict, dict]:
    """{npc: registro} de una base y sus cuentas."""
    ct = DT.plantillas(c, "creature_template")
    it = DT.plantillas(c, "item_template")
    loot, ref = tablas(c, "creature_loot_template"), tablas(c, "reference_loot_template")
    piel, robo = tablas(c, "skinning_loot_template"), tablas(c, "pickpocketing_loot_template")
    cuenta = {"grupos_pasados": sum(grupos_pasados(rs) for rs in loot.values())}
    # Cuántas tablas sueltan cada objeto directo (para «de todo el mundo»).
    sueltan = defaultdict(int)
    for rs in loot.values():
        for i in {r["item"] for r in rs if (r.get("mincountorref") or 0) >= 0}:
            sueltan[i] += 1
    out = {}
    for e, r in ct.items():
        lid = int(DT._c(r, "loot_id", "lootid") or 0)
        sid = int(DT._c(r, "skinning_loot_id", "skinninglootid") or 0)
        pid = int(DT._c(r, "pickpocket_loot_id", "pickpocketlootid") or 0)
        oro = (int(DT._c(r, "gold_min", "minlootgold") or 0), int(DT._c(r, "gold_max", "maxlootgold") or 0))
        reg = {"objetos": [], "cuantos": [], "mundo": [], "oro": oro if oro[1] > 0 else None, "piel": [], "robo": []}
        if lid in loot:
            mejor = {}
            for item, p, fila, quest, grande in recorrer(loot[lid], ref, cuenta=cuenta):
                if p <= 0:
                    continue
                v = mejor.get(item)
                if not v or p > v[0]:
                    mejor[item] = (p, quest, fila, grande)
            mundo = {}
            for item, (p, quest, fila, grande) in mejor.items():
                q = calidad_de(it, item)
                comun = grande or sueltan.get(item, 0) > POCOS
                if quest or p >= MIN_PCT or (not comun and q >= 2 and p >= RARO_PCT):
                    reg["objetos"].append((item, -p if quest else p))
                    a, b = DT._cuantos(fila) if not grande else (1, 1)
                    if b > 1:
                        reg["cuantos"].append((item, a, b))
                elif comun:
                    w = mundo.setdefault(q, [0.0, None, None])
                    w[0] += p
                    n = nivel_de(it, item)
                    if n > 0:
                        w[1] = n if w[1] is None else min(w[1], n)
                        w[2] = n if w[2] is None else max(w[2], n)
            reg["objetos"].sort(key=lambda x: (-abs(x[1]), x[0]))  # (como botin_de de tools/datos.py)
            reg["objetos"] = reg["objetos"][:TOPE]
            listados = {i for i, _ in reg["objetos"]}
            reg["cuantos"] = sorted(x for x in reg["cuantos"] if x[0] in listados)
            reg["mundo"] = [(q, min(100.0, w[0]), w[1] or 0, w[2] or 0) for q, w in sorted(mundo.items()) if w[0] >= MIN_MUNDO]
        if sid in piel:
            m = {}
            for item, p, _f, _q, _g in recorrer(piel[sid], ref):
                m[item] = max(p, m.get(item, 0))
            reg["piel"] = sorted(((i, p) for i, p in m.items() if p >= MIN_PIEL), key=lambda x: (-x[1], x[0]))
        if pid in robo:
            m = {}
            for item, p, _f, _q, _g in recorrer(robo[pid], ref):
                m[item] = max(p, m.get(item, 0))
            reg["robo"] = sorted(((i, p) for i, p in m.items() if p >= MIN_ROBO), key=lambda x: (-x[1], x[0]))[:TOPE_ROBO]
        if reg["objetos"] or reg["mundo"] or reg["oro"] or reg["piel"] or reg["robo"]:
            out[e] = reg
    return out, cuenta


def pct(p: float) -> str:
    a = abs(p)
    a = round(a, 2) if a < 1 else round(a, 1)
    if a == 0:
        a = 0.01
    s = f"{a:g}"
    return "-" + s if p < 0 else s


def linea(e: int, reg: dict) -> str:
    def lst(xs):
        return ",".join(str(x) for x in xs)
    campos = [
        lst(v for i, p in reg["objetos"] for v in (i, pct(p))),
        lst(v for t in reg["cuantos"] for v in t),
        lst(v for q, p, a, b in reg["mundo"] for v in (q, pct(p), a, b)),
        lst(reg["oro"]) if reg["oro"] else "",
        lst(v for i, p in reg["piel"] for v in (i, pct(p))),
        lst(v for i, p in reg["robo"] for v in (i, pct(p))),
    ]
    return f"{e}\t" + ";".join(campos).rstrip(";")


def texto_paquete(d: dict) -> str:
    cuerpo = "\n".join(linea(e, d[e]) for e in sorted(d) if isinstance(e, int) and e > 0)
    return (CABECERA + f'D.Agregar("esquema_botin", "{ESQUEMA_BOTIN}")\n'
            + 'D.Agregar("suelta", [[\n' + cuerpo + "\n]])\n")


CABECERA_EXTRA = ("-- Alfa - Botín de cada criatura (1.7.0): armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior)\n"
                  "-- y CMaNGOS Classic-DB (GPL-3.0); ver LEEME.md. No se edita a mano. Solo números.\n"
                  "local D = AlfaDatos if not (D and D.Agregar) then return end\n")


def _bloque(texto: str, tipo: str) -> list[str]:
    m = re.search(r'D\.Agregar\("' + tipo + r'", \[\[\n(.*?)\n\]\]\)', texto, re.S)
    return m.group(1).split("\n") if m else []


def mazmorras_con_plano() -> tuple[list, dict]:
    """(mapas con plano, {mapa: {npc de sus jefes}}) de src/Alfa_Datos/Mazmorras.lua (lo arma tools/datos.py)."""
    f = DT.RAIZ / "src" / "Alfa_Datos" / "Mazmorras.lua"
    if not f.exists():
        return [], {}
    texto = f.read_bytes().decode("utf-8")
    mapas = sorted(int(l.split("\t")[0]) for l in _bloque(texto, "planos") if l.split("\t")[0].isdigit())
    jefes = defaultdict(set)
    for l in _bloque(texto, "mazmorras"):
        mp, _, resto = l.partition("\t")
        c = resto.split(";")
        if not mp.isdigit() or len(c) < 6:
            continue
        for j in c[5].split(","):
            x = j.split(":")
            if len(x) == 3 and x[2].isdigit():
                jefes[int(mp)].add(int(x[2]))
    return mapas, jefes


def facciones(c) -> dict:
    """Las plantillas de bando de esta base o, si no las trae (CMaNGOS), las de VMaNGOS: sin ellas un guardia de
    Ventormenta parece enemigo. Son los mismos números en las dos."""
    ft = DT.plantillas_faccion(c)
    if not ft:
        v = DT.abrir("vmangos")
        ft = DT.plantillas_faccion(v) if v else {}
    return ft


def es_enemigo(r: dict, ft: dict) -> bool:
    """Un PNJ que se pelea: sin servicios, no alimaña, no de un bando ni amigo de los jugadores; los neutrales
    (amarillos) solo si dejan algo."""
    if not r or int(r.get("npc_flags") or r.get("npcflags") or r.get("npcflag") or 0) != 0:
        return False
    if DT.tipo_criatura(r) == 8:
        return False
    f = ft.get(int(r.get("faction") or r.get("factionalliance") or 0)) or {}
    nuestro, amigo, hostil = int(f.get("our_mask") or 0), int(f.get("friendly_mask") or 0), int(f.get("hostile_mask") or 0)
    if amigo & 7 or nuestro & 6:
        return False
    if hostil & 1 or nuestro & 8:
        return True
    return bool(int(DT._c(r, "loot_id", "lootid") or 0) or int(DT._c(r, "gold_max", "maxlootgold") or 0))


def grupos_de(c, mapas: list, jefes: dict) -> dict:
    """{mapa: [(wx, wy, z, [(npc, n), ...]), ...]}: los enemigos de cada mazmorra, juntados en grupos."""
    ct = DT.plantillas(c, "creature_template")
    ft = facciones(c)
    por = defaultdict(list)
    quiero = set(mapas)
    for r in DT.filas(c, "creature"):
        mp = int(r.get("map") or 0)
        if mp not in quiero:
            continue
        e = int(r.get("id") or 0)
        if e <= 0 or e in jefes.get(mp, ()) or not es_enemigo(ct.get(e), ft):
            continue
        por[mp].append((float(r["position_x"]), float(r["position_y"]), float(r["position_z"]), e))
    out = {}
    for mp in sorted(por):
        pts = sorted(por[mp])
        padre = list(range(len(pts)))

        def raiz(i):
            while padre[i] != i:
                padre[i] = padre[padre[i]]
                i = padre[i]
            return i
        celdas = defaultdict(list)
        for i, p in enumerate(pts):
            celdas[(int(p[0] // GRUPO_YD), int(p[1] // GRUPO_YD))].append(i)
        for (cx, cy), l in celdas.items():
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    for j in celdas.get((cx + dx, cy + dy), ()):
                        for i in l:
                            if i < j and abs(pts[i][2] - pts[j][2]) <= GRUPO_Z and \
                                    (pts[i][0] - pts[j][0]) ** 2 + (pts[i][1] - pts[j][1]) ** 2 <= GRUPO_YD ** 2:
                                a, b = raiz(i), raiz(j)
                                if a != b:
                                    padre[max(a, b)] = min(a, b)
        g = defaultdict(list)
        for i, p in enumerate(pts):
            g[raiz(i)].append(p)
        lista = []
        for ps in g.values():
            n = defaultdict(int)
            for p in ps:
                n[p[3]] += 1
            lista.append((round(sum(p[0] for p in ps) / len(ps)), round(sum(p[1] for p in ps) / len(ps)),
                          round(sum(p[2] for p in ps) / len(ps)), sorted(n.items(), key=lambda x: (-x[1], x[0]))))
        out[mp] = sorted(lista, key=lambda x: (-x[0], -x[1], x[2]))
    return out


def texto_grupos(gr: dict) -> str:
    cuerpo = "\n".join(f"{mp}\t" + "|".join(f"{x},{y},{z}," + ",".join(f"{e},{n}" for e, n in ms) for x, y, z, ms in gr[mp])
                       for mp in sorted(gr))
    return CABECERA_EXTRA + 'D.Agregar("grupos", [[\n' + cuerpo + "\n]])\n"


def zonas_de_lugares() -> dict:
    """{npc: [(mapa, x, y, zona)]} de src/Alfa_Datos/Pnj.lua (tools/datos.py): la zona es el 6.º número de un
    lugar y la heredan los que siguen en la línea (0 = sin zona), como la lee AD.Mundo."""
    f = DT.RAIZ / "src" / "Alfa_Datos" / "Pnj.lua"
    out = {}
    for l in (_bloque(f.read_bytes().decode("utf-8"), "pnj") if f.exists() else []):
        e, _, resto = l.partition("\t")
        if not e.isdigit():
            continue
        zona, lista = 0, []
        for g in resto.split(";")[0].split("|"):
            x = g.split(",")
            if len(x) < 4 or not x[0].isdigit():
                continue
            if len(x) >= 6 and x[5] != "":
                zona = int(x[5])
            mp = int(x[0])
            lista.append((mp, float(x[1]), float(x[2]), zona if mp in DT.CONTINENTES else 0))
        if lista:
            out[int(e)] = lista
    return out


def enemigos_por_zona() -> tuple[dict, dict]:
    """(E2) ({uiMapID: {npc: n}}, {mapa de instancia: {npc: n}}): cuántos puntos tiene cada enemigo en cada zona.
    De VMaNGOS y, para quien VMaNGOS no pone en ningún lado, de CMaNGOS."""
    lugares = zonas_de_lugares()
    mapas = set()
    jefes = defaultdict(set)
    f = DT.RAIZ / "src" / "Alfa_Datos" / "Mazmorras.lua"
    for l in (_bloque(f.read_bytes().decode("utf-8"), "mazmorras") if f.exists() else []):
        mp, _, resto = l.partition("\t")
        if not mp.isdigit():
            continue
        mapas.add(int(mp))
        c = resto.split(";")
        for j in (c[5].split(",") if len(c) > 5 else ()):
            x = j.split(":")
            if len(x) == 3 and x[2].isdigit():
                jefes[int(mp)].add(int(x[2]))
    zona, maz, puestos = defaultdict(lambda: defaultdict(int)), defaultdict(lambda: defaultdict(int)), set()
    for base in ("vmangos", "cmangos"):
        c = DT.abrir(base)
        if not c:
            continue
        ct, ft = DT.plantillas(c, "creature_template"), facciones(c)
        tablas_ = {x[0] for x in c.execute("select name from sqlite_master")}
        fiesta = {r["guid"] for r in DT.filas(c, "game_event_creature")} if "game_event_creature" in tablas_ else set()
        multi = defaultdict(list)
        if "creature_spawn_entry" in tablas_:
            for r in DT.filas(c, "creature_spawn_entry"):
                multi[r["guid"]].append(int(r["entry"]))
        aqui = set()
        for r in DT.filas(c, "creature"):
            if r["guid"] in fiesta:
                continue
            ids = [int(r.get(k) or 0) for k in ("id", "id2", "id3", "id4", "id5")]
            ids = [i for i in ids if i > 0] or multi.get(r["guid"], [])
            mp, x, y = int(r.get("map") or 0), float(r["position_x"]), float(r["position_y"])
            for e in set(ids):
                if e in puestos:
                    continue
                aqui.add(e)  # (la primera base que lo pone decide: enemigo o no)
                if not (es_enemigo(ct.get(e), ft) or e in jefes.get(mp, ())):
                    continue
                if mp in DT.CONTINENTES:
                    cerca = [l for l in lugares.get(e, ()) if l[0] == mp]
                    if cerca:
                        z = min(cerca, key=lambda l: ((l[1] - x) ** 2 + (l[2] - y) ** 2, l[3]))[3]
                        if z:
                            zona[z][e] += 1
                elif mp in mapas:
                    maz[mp][e] += 1
        puestos |= aqui
    # (los jefes que no están puestos desde el principio también son de su mazmorra)
    for mp, js in jefes.items():
        for e in js:
            if e > 0 and not maz[mp].get(e):  # (0: un jefe de Forever sin su número de PNJ)
                maz[mp][e] = 1
    for e in de_forever(puestos):  # 1.7.2 (27)
        for l in lugares.get(e, ()):
            if l[3]:
                zona[l[3]][e] += 1
    return zona, {mp: t for mp, t in maz.items() if t}


def texto_zonas(zona: dict, maz: dict) -> str:
    def bloque(tipo, t):
        cuerpo = "\n".join(f"{k}\t" + ",".join(f"{e},{n}" for e, n in sorted(t[k].items(), key=lambda x: (-x[1], x[0])))
                           for k in sorted(t))
        return f'D.Agregar("{tipo}", [[\n' + cuerpo + "\n]])\n"
    return CABECERA_EXTRA + bloque("zona_pnj", zona) + bloque("mazmorra_pnj", maz)


def quien_suelta(d: dict) -> dict:
    """{objeto: [(npc, %), ...]} de los objetos que sueltan más de DT.FUENTES_TOPE criaturas (con su %
    de este paquete), las de más % primero, hasta TOPE_QUIEN."""
    q = defaultdict(list)
    for e, reg in d.items():
        for i, p in reg["objetos"]:
            q[i].append((e, abs(p)))
    return {i: sorted(l, key=lambda x: (-x[1], x[0]))[:TOPE_QUIEN] for i, l in q.items() if len(l) > DT.FUENTES_TOPE}


def texto_quien(q: dict) -> str:
    cuerpo = "\n".join(f"{i}\t" + ",".join(f"{e},{pct(p)}" for e, p in q[i]) for i in sorted(q))
    return CABECERA_EXTRA + 'D.Agregar("quien", [[\n' + cuerpo + "\n]])\n"


def _puestos(c, tabla: str, ids: list, mapa: int) -> list:
    cols = DT.columnas(c, tabla)
    k = "id" if "id" in cols else "entry"
    return [(float(r["position_x"]), float(r["position_y"]), float(r["position_z"]))
            for r in DT.filas(c, tabla, f"map = {int(mapa)}") if int(r.get(k) or 0) in ids]


def jefes_invocados() -> list:
    """(M5) [(mapa, npc | 0, encuentro, wx, wy, z, de dónde)] de los jefes sin lugar en «planos»."""
    f = DT.RAIZ / "src" / "Alfa_Datos" / "Mazmorras.lua"
    if not f.exists():
        return []
    texto = f.read_bytes().decode("utf-8")
    cajas, con = {}, defaultdict(set)
    for l in _bloque(texto, "planos"):
        mp, _, resto = l.partition("\t")
        c = resto.split(";")
        for g in c[0].split("|"):
            x = g.split(",")
            cajas.setdefault(int(mp), []).append(tuple(float(v) for v in x[:4]))
        for g in (c[1] if len(c) > 1 else "").split("|"):
            if g:
                con[int(mp)].add(int(g.split(",")[0]))
    faltan = []
    for l in _bloque(texto, "mazmorras"):
        mp, _, resto = l.partition("\t")
        c = resto.split(";")
        if not mp.isdigit() or int(mp) not in cajas or len(c) < 6:
            continue
        for k, j in enumerate(c[5].split(","), 1):
            x = j.split(":")
            if len(x) >= 2 and x[0].isdigit() and k not in con[int(mp)]:  # (en «planos», su lugar en esta lista)
                faltan.append((int(mp), int(x[2]) if len(x) > 2 and x[2].isdigit() else 0, int(x[1] or 0)))

    def dentro(mp, p):
        return any(su - MARGEN_PLANO <= p[0] <= no + MARGEN_PLANO and es - MARGEN_PLANO <= p[1] <= oe + MARGEN_PLANO
                   for no, su, oe, es in cajas[mp])

    out = []
    for mp, npc, enc in sorted(faltan):
        hallado = None
        for base in ("vmangos", "cmangos"):
            c = DT.abrir(base)
            if not c or hallado:
                continue
            if npc:
                for tabla in sorted(x[0] for x in c.execute("select name from sqlite_master where type='table'")):
                    if "script" not in tabla:
                        continue
                    cols = DT.columnas(c, tabla)
                    if not {"command", "datalong", "x", "y", "z"} <= set(cols):
                        continue
                    for r in DT.filas(c, tabla, f"command = 10 and datalong = {npc}"):
                        q = (float(r["x"] or 0), float(r["y"] or 0), float(r["z"] or 0))
                        if (q[0] or q[1]) and dentro(mp, q):
                            hallado = (*q, f"{base}: {tabla}")
                            break
                    if hallado:
                        break
            otro = DONDE_OTRO.get(npc) or DONDE_OTRO_ENC.get((mp, enc))
            if not hallado and otro:
                l = [q for q in _puestos(c, "creature" if otro[0] == "npc" else "gameobject", otro[1], mp) if dentro(mp, q)]
                if l:
                    n = len(l)
                    hallado = (sum(q[0] for q in l) / n, sum(q[1] for q in l) / n, sum(q[2] for q in l) / n,
                               f"{base}: {'PNJ' if otro[0] == 'npc' else 'objeto'} {otro[1][0]}")
        if hallado:
            out.append((mp, npc, enc, *hallado))
    return out


def texto_invocados(lista: list) -> str:
    l = ["-- Alfa - Mazmorras: los jefes que no están puestos desde el principio (1.7.0, M5; toxic3000 / La Jauría).",
         "-- Armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0): no se edita",
         "-- a mano. Solo números: dónde los invoca un guion de la visita o el PNJ u objeto del que salen (yardas de",
         "-- la instancia, como UnitPosition dentro). GPL-3.0.",
         "--   M.JEFES_INVOCADOS[mapa] = { { npc | 0, encuentro, wx, wy, z }, ... }",
         "local _, M = ...", "", "M.JEFES_INVOCADOS = {"]
    por = defaultdict(list)
    for mp, npc, enc, x, y, z, de in lista:
        por[mp].append((npc, enc, x, y, z, de))
    for mp in sorted(por):
        l.append(f"\t[{mp}] = {{")
        for npc, enc, x, y, z, de in por[mp]:
            l.append(f"\t\t{{ {npc}, {enc}, {x:.0f}, {y:.0f}, {z:.0f} }}, -- {de}")
        l.append("\t},")
    l += ["}", ""]
    return "\n".join(l)


def armar_extra(d: dict) -> tuple[str, str, dict]:
    """(texto de Grupos.lua, texto de Quien.lua, cuentas)."""
    mapas, jefes = mazmorras_con_plano()
    gr = {}
    for base in ("vmangos", "cmangos"):
        c = DT.abrir(base)
        if not c or not mapas:
            continue
        for mp, l in grupos_de(c, [m for m in mapas if m not in gr], jefes).items():
            gr[mp] = l
    q = quien_suelta(d)
    return texto_grupos(gr), texto_quien(q), {"mapas": len(gr), "grupos": sum(len(x) for x in gr.values()),
                                              "enemigos": sum(n for x in gr.values() for g in x for _, n in g[3]),
                                              "quien": len(q), "quien_pares": sum(len(x) for x in q.values())}


def de_forever(ya=(), ruta: pathlib.Path | None = None) -> dict:
    """(1.7.2, 27) {npc: registro} de las criaturas que solo conoce el juego, con lo que soltaron de verdad."""
    ruta = ruta or DT.APRENDIDO
    a = json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}
    out = {}
    for s, b in (a.get("botin") or {}).items():
        e, k = int(s), int(b.get("veces") or 0)
        if e < DT.PNJ_FOREVER or e in ya or k < MIN_VISTO:
            continue
        ob = [(int(i), min(100.0, 100.0 * n / k)) for i, n in (b.get("objetos") or {}).items()]
        ob = sorted((x for x in ob if x[1] >= MIN_PCT), key=lambda x: (-x[1], x[0]))[:TOPE]
        if ob:
            out[e] = {"objetos": ob, "cuantos": [], "mundo": [], "oro": None, "piel": [], "robo": []}
    return out


def armar() -> tuple[dict, dict] | None:
    v, cm = DT.abrir("vmangos"), DT.abrir("cmangos")
    if not v and not cm:
        return None
    d, cuenta = {}, {}
    if v:
        d, cv = armar_base(v)
        cuenta = {"vmangos": len(d), **{k + "_v": n for k, n in cv.items()}}
    if cm:
        dc, cc = armar_base(cm)
        nuevos = {e: r for e, r in dc.items() if e not in d}
        d.update(nuevos)
        cuenta.update({"cmangos": len(nuevos), **{k + "_c": n for k, n in cc.items()}})
        cuenta["_dc"] = dc
    fv = de_forever(d)
    d.update(fv)
    cuenta["forever"] = len(fv)
    return d, cuenta


def concordancia(d: dict, dc: dict) -> tuple[int, int]:
    """(pares parecidos, pares comparados): objetos de 1 % o más en las dos bases, con a lo más 25 % de
    diferencia relativa entre sus %."""
    bien = total = 0
    for e, r in d.items():
        o = dc.get(e)
        if not o:
            continue
        b = {i: abs(p) for i, p in o["objetos"]}
        for i, p in r["objetos"]:
            p = abs(p)
            if p >= 1 and b.get(i, 0) >= 1:
                total += 1
                if abs(p - b[i]) <= 0.25 * max(p, b[i]):
                    bien += 1
    return bien, total


def escribir() -> int:
    r = armar()
    if r is None:
        print("Faltan las bases: corre antes  python -I tools/fuentes.py")
        return 1
    d, cuenta = r
    dc = cuenta.pop("_dc", {})
    PAQUETE.mkdir(parents=True, exist_ok=True)
    DT.escribir(PAQUETE / ARCHIVO, texto_paquete(d))
    tg, tq, ce = armar_extra(d)
    DT.escribir(PAQUETE / ARCHIVO_GRUPOS, tg)
    DT.escribir(PAQUETE / ARCHIVO_QUIEN, tq)
    zn, mz = enemigos_por_zona()
    DT.escribir(PAQUETE / ARCHIVO_ZONAS, texto_zonas(zn, mz))
    print(f"BOTIN: enemigos de {len(zn)} zonas ({sum(len(t) for t in zn.values())} pares) y {len(mz)} mazmorras y bandas "
          f"({sum(len(t) for t in mz.values())} pares); {(PAQUETE / ARCHIVO_ZONAS).stat().st_size // 1024} KB")
    inv = jefes_invocados()
    DT.escribir(ARCHIVO_INVOCADOS, texto_invocados(inv))
    print(f"BOTIN: {len(inv)} jefes que no están desde el principio, con su lugar (Alfa_Mazmorras/{ARCHIVO_INVOCADOS.name})")
    DT.escribir(PAQUETE / "Alfa_Datos_Botin.toc", TOC)
    DT.escribir(PAQUETE / "LEEME.md", LEEME)
    for base, archivo, nombre in LICENCIAS:
        origen = DT.FUENTES / base / archivo
        if origen.exists():
            (PAQUETE / nombre).write_bytes(origen.read_bytes())
    tam = (PAQUETE / ARCHIVO).stat().st_size
    n_obj = sum(len(x["objetos"]) for x in d.values())
    print(f"BOTIN: {len(d)} criaturas ({cuenta.get('vmangos', 0)} de VMaNGOS, {cuenta.get('cmangos', 0)} de CMaNGOS, {cuenta['forever']} de Forever), "
          f"{n_obj} objetos listados, {sum(1 for x in d.values() if x['oro'])} con oro, "
          f"{sum(1 for x in d.values() if x['piel'])} con piel, {sum(1 for x in d.values() if x['robo'])} con robo; "
          f"{tam // 1024} KB")
    print("BOTIN: grupos que pasan de 100 % en la base (error de la base, se usan como vienen):",
          cuenta.get("grupos_pasados_v", 0), "VMaNGOS,", cuenta.get("grupos_pasados_c", 0), "CMaNGOS;",
          "referencias sin abrir por hondas:", cuenta.get("hondas_v", 0) + cuenta.get("hondas_c", 0))
    print(f"BOTIN: grupos de enemigos en {ce['mapas']} mazmorras ({ce['grupos']} grupos, {ce['enemigos']} enemigos, "
          f"{(PAQUETE / ARCHIVO_GRUPOS).stat().st_size // 1024} KB); quién suelta {ce['quien']} objetos de más de "
          f"{DT.FUENTES_TOPE} criaturas ({ce['quien_pares']} pares, {(PAQUETE / ARCHIVO_QUIEN).stat().st_size // 1024} KB)")
    if dc:
        b, t = concordancia(d, dc)
        print(f"BOTIN: VMaNGOS y CMaNGOS coinciden (±25 %) en {b} de {t} objetos de 1 % o más"
              + (f" ({100 * b / t:.0f} %)" if t else ""))
    return 0


# ---------------------------------------------------------------------------
# --revisar (D2): lo corre tools/prueba.py
# ---------------------------------------------------------------------------
LINEA = re.compile(r"^(\d+)\t(.*)$")


def _numeros(s: str) -> list | None:
    if s == "":
        return []
    try:
        return [float(x) for x in s.split(",")]
    except ValueError:
        return None


def revisar_texto(texto: str) -> tuple[list, int]:
    """(problemas, criaturas) del texto de Botin.lua."""
    problemas = []
    m = re.search(r'D\.Agregar\("esquema_botin", "(\d+)"\)', texto)
    if not m:
        problemas.append("Botin.lua sin su línea de esquema")
    elif int(m.group(1)) != ESQUEMA_BOTIN:
        problemas.append(f"Botin.lua dice esquema {m.group(1)}; tools/botin.py arma el {ESQUEMA_BOTIN}")
    b = re.search(r'D\.Agregar\("suelta", \[\[\n(.*?)\n\]\]\)', texto, re.S)
    if not b:
        return problemas + ['Botin.lua sin su bloque «suelta»'], 0
    antes, n, malas = 0, 0, []
    for k, l in enumerate(b.group(1).split("\n"), 1):
        mm = LINEA.match(l)
        if not mm:
            malas.append(f"línea {k}: forma rara")
            continue
        e = int(mm.group(1))
        if e <= antes:
            malas.append(f"línea {k}: id {e} fuera de orden")
        antes = e
        n += 1
        c = (mm.group(2).split(";") + [""] * 6)[:6]
        if len(mm.group(2).split(";")) > 6:
            malas.append(f"{e}: más de 6 campos")
        v = [_numeros(x) for x in c]
        if any(x is None for x in v):
            malas.append(f"{e}: un número que no es número")
            continue
        obj, cua, mun, oro, piel, rob = v
        for nombre, xs, paso in (("objetos", obj, 2), ("cuántos", cua, 3), ("del mundo", mun, 4), ("desuello", piel, 2),
                                 ("robo", rob, 2)):
            if len(xs) % paso:
                malas.append(f"{e}: {nombre} incompleto")
        for nombre, xs in (("objetos", obj), ("desuello", piel), ("robo", rob)):
            for i in range(0, len(xs) - 1, 2):
                if xs[i] <= 0 or xs[i] != int(xs[i]):
                    malas.append(f"{e}: {nombre} con un id raro ({xs[i]:g})")
                if not 0 < abs(xs[i + 1]) <= 100:
                    malas.append(f"{e}: {nombre} con {xs[i + 1]:g} % (fuera de 0-100)")
                if nombre != "objetos" and xs[i + 1] < 0:
                    malas.append(f"{e}: {nombre} con un % de misión")
        for i in range(0, len(cua) - 2, 3):
            if not 1 <= cua[i + 1] <= cua[i + 2] <= 255:
                malas.append(f"{e}: cuántos {cua[i + 1]:g}-{cua[i + 2]:g} del {cua[i]:g}")
        for i in range(0, len(mun) - 3, 4):
            q, p, a, z = mun[i:i + 4]
            if not (0 <= q <= 6 and 0 < p <= 100 and 0 <= a <= z <= 70):
                malas.append(f"{e}: del mundo raro ({q:g},{p:g},{a:g},{z:g})")
        if oro and not (len(oro) == 2 and 0 <= oro[0] <= oro[1]):
            malas.append(f"{e}: oro raro ({c[3]})")
        if not (obj or mun or oro or piel or rob):
            malas.append(f"{e}: línea vacía")
    if malas:
        problemas.append(f"Botin.lua: {len(malas)} líneas mal (" + "; ".join(malas[:5]) + (" …" if len(malas) > 5 else "") + ")")
    if n < MINIMO:
        problemas.append(f"Botin.lua con {n} criaturas (mínimo {MINIMO})")
    return problemas, n


def revisar_extra(carpeta: pathlib.Path) -> list:
    """(M4, M9) Grupos.lua y Quien.lua: forma, números, ids en orden, % de 0 a 100 y el tope."""
    problemas = []
    for nombre, tipo in ((ARCHIVO_GRUPOS, "grupos"), (ARCHIVO_QUIEN, "quien")):
        f = carpeta / nombre
        if not f.exists():
            problemas.append(f"falta {nombre}")
            continue
        lineas = _bloque(f.read_bytes().decode("utf-8"), tipo)
        if not lineas:
            problemas.append(f"{nombre} sin su bloque «{tipo}»")
            continue
        antes, malas = 0, []
        for k, l in enumerate(lineas, 1):
            mm = LINEA.match(l)
            if not mm:
                malas.append(f"línea {k}: forma rara")
                continue
            e = int(mm.group(1))
            if e <= antes:
                malas.append(f"línea {k}: id {e} fuera de orden")
            antes = e
            if tipo == "quien":
                xs = _numeros(mm.group(2))
                if xs is None or len(xs) % 2 or len(xs) // 2 <= DT.FUENTES_TOPE or len(xs) // 2 > TOPE_QUIEN:
                    malas.append(f"{e}: lista rara")
                    continue
                for i in range(0, len(xs), 2):
                    if xs[i] <= 0 or xs[i] != int(xs[i]) or not 0 < xs[i + 1] <= 100:
                        malas.append(f"{e}: par raro ({xs[i]:g},{xs[i + 1]:g})")
                        break
            else:
                for g in mm.group(2).split("|"):
                    xs = _numeros(g)
                    if xs is None or len(xs) < 5 or (len(xs) - 3) % 2:
                        malas.append(f"{e}: grupo raro ({g[:30]})")
                        break
                    if any(xs[i] <= 0 or xs[i] != int(xs[i]) or not 1 <= xs[i + 1] <= 400 for i in range(3, len(xs), 2)):
                        malas.append(f"{e}: enemigo raro en ({g[:30]})")
                        break
        if malas:
            problemas.append(f"{nombre}: {len(malas)} líneas mal (" + "; ".join(malas[:5]) + ")")
        if tipo == "grupos" and len(lineas) < MIN_QUIEN_MAPAS:
            problemas.append(f"{nombre} con {len(lineas)} mazmorras (mínimo {MIN_QUIEN_MAPAS})")
    # (E2) Zonas.lua: pares npc,n con sentido, sin repetidos y las zonas que debe haber
    f = carpeta / ARCHIVO_ZONAS
    if not f.exists():
        problemas.append(f"falta {ARCHIVO_ZONAS}")
    else:
        texto = f.read_bytes().decode("utf-8")
        for tipo, minimo in (("zona_pnj", MIN_ZONAS), ("mazmorra_pnj", MIN_QUIEN_MAPAS)):
            lineas, pares_, antes, malas = _bloque(texto, tipo), 0, 0, []
            for k, l in enumerate(lineas, 1):
                mm = LINEA.match(l)
                xs = _numeros(mm.group(2)) if mm else None
                if not mm or int(mm.group(1)) <= antes or not xs or len(xs) % 2 or any(x <= 0 or x != int(x) for x in xs) \
                        or len(set(xs[::2])) != len(xs) // 2:
                    malas.append(f"línea {k}")
                    continue
                antes, pares_ = int(mm.group(1)), pares_ + len(xs) // 2
            if malas:
                problemas.append(f"{ARCHIVO_ZONAS}, {tipo}: {len(malas)} líneas mal ({', '.join(malas[:5])})")
            if len(lineas) < minimo or (tipo == "zona_pnj" and pares_ < MIN_ZONA_PARES):
                problemas.append(f"{ARCHIVO_ZONAS}, {tipo}: solo {len(lineas)} con {pares_} enemigos")
    toc = carpeta / "Alfa_Datos_Botin.toc"
    if toc.exists():
        tt = toc.read_text(encoding="utf-8")
        for nombre in (ARCHIVO_GRUPOS, ARCHIVO_QUIEN, ARCHIVO_ZONAS):
            if nombre not in tt:
                problemas.append(f"el .toc no trae {nombre}")
    return problemas


def revisar(carpeta: pathlib.Path = PAQUETE) -> int:
    problemas = []
    toc = carpeta / "Alfa_Datos_Botin.toc"
    if not toc.exists():
        print(f"BOTIN: falta {toc.relative_to(DT.RAIZ) if toc.is_relative_to(DT.RAIZ) else toc}")
        return 1
    t = toc.read_text(encoding="utf-8")
    for need in ("## LoadOnDemand: 1", "## Dependencies: Alfa_Nucleo", "## Interface: 16001", ARCHIVO):
        if need not in t:
            problemas.append(f"el .toc no trae «{need}»")
    for _b, _a, nombre in LICENCIAS:
        if not (carpeta / nombre).exists():
            problemas.append(f"falta la licencia {nombre}")
    if not (carpeta / "LEEME.md").exists():
        problemas.append("falta LEEME.md")
    lector = DT.RAIZ / "src" / "Alfa_Nucleo" / "DatosBotin.lua"
    m = re.search(r"AD\.ESQUEMA_BOTIN\s*=\s*(\d+)", lector.read_text(encoding="utf-8")) if lector.exists() else None
    if not m or int(m.group(1)) != ESQUEMA_BOTIN:
        problemas.append(f"Alfa_Nucleo/DatosBotin.lua lee el formato {m and m.group(1)}; tools/botin.py arma el {ESQUEMA_BOTIN}")
    archivo = carpeta / ARCHIVO
    n = 0
    if not archivo.exists():
        problemas.append(f"falta {ARCHIVO}")
    else:
        texto = archivo.read_bytes().decode("utf-8")
        p, n = revisar_texto(texto)
        problemas += p
        # Con las bases en disco: ¿está al día con este armador? (otro armado da otro texto)
        if DT.abrir("vmangos") or DT.abrir("cmangos"):
            r = armar()
            if r is not None:
                d, cuenta = r
                cuenta.pop("_dc", None)
                if texto_paquete(d) != texto:
                    problemas.append("Botin.lua no está al día: corre  python -I tools/botin.py")
                tg, tq, _ce = armar_extra(d)
                for nombre, esperado in ((ARCHIVO_GRUPOS, tg), (ARCHIVO_QUIEN, tq)):
                    f = carpeta / nombre
                    if f.exists() and f.read_bytes().decode("utf-8") != esperado:
                        problemas.append(f"{nombre} no está al día: corre  python -I tools/botin.py")
                f = carpeta / ARCHIVO_ZONAS
                if f.exists() and f.read_bytes().decode("utf-8") != texto_zonas(*enemigos_por_zona()):
                    problemas.append(f"{ARCHIVO_ZONAS} no está al día: corre  python -I tools/botin.py")
                f = ARCHIVO_INVOCADOS
                if not f.exists() or f.read_bytes().decode("utf-8") != texto_invocados(jefes_invocados()):
                    problemas.append(f"{f.name} no está al día: corre  python -I tools/botin.py")
    problemas += revisar_extra(carpeta)
    if problemas:
        for x in problemas:
            print("BOTIN:", x)
        print(f"BOTIN: {len(problemas)} problemas")
        return 1
    print(f"BOTIN: bien ({n} criaturas)")
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if "--revisar" in sys.argv:
        return revisar()
    return escribir()


if __name__ == "__main__":
    sys.exit(main())
