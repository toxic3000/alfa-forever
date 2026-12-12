#!/usr/bin/env python3
"""Alfa 1.7.2 (puntos 14 a 16): dónde se hace, o cómo se consigue, lo que pide una misión y los datos no decían.

Lo llama tools/datos.py (que es quien escribe el paquete); solo no hace nada. De cada objetivo de las misiones
clásicas que no tiene ningún lugar (ni su PNJ u objeto del mundo aparece en el mapa, ni sale de alguien o algo que
aparezca, ni te lo dan al tomarla) busca, en este orden:

  1. sus partes: viene dentro de otro objeto, o sale al juntar o usar otros, y esos sí tienen lugar (la muñeca de
     Pamela, en tres pedazos);
  2. la zona que marca el juego para ese objetivo: quest_poi y quest_poi_points de CMaNGOS Classic-DB (GPL-3.0). Cada
     vértice es un punto real (docs/notas-1.7.2/tanda-2-datos.md: de 4 583 vértices de matar que ya sabíamos, 98 % a
     150 yd o menos de una criatura de las que pide). Esa tabla es de una versión posterior del juego, así que solo
     vale si la misma misión se entrega donde dicen nuestros datos (ENTREGA_YD), y lo que se vio mal a mano está en
     POI_NO;
  3. el foco: sale al usar en un lugar lo que te dan al tomarla (llenar un frasco en un pozo): el hechizo pide un
     foco (requiresSpellFocus) y hay objetos del mundo que lo son (tipo 8) con lugar;
  4. si no hay lugar, la manera: se fabrica, la da otra misión, sale en un campo de batalla, se desencanta, se
     desuella, sale al usar otro objeto, la hace una clase, la suelta alguien que no tiene lugar fijo...

Solo números y lugares: los textos de las bases no se leen.

  metas     misión*10 + objetivo (1, 2, 3...) -> «mapa,x,y,radio[,altura][,zona]|...» (como «pnj»); en un campo de
            batalla o una mazmorra, solo su mapa (30, 489, 529, 230...), que no es de ningún continente
  maneras   objeto -> código;quién,quién,... (FORMAS)
"""
from __future__ import annotations

import math
import re
from collections import defaultdict

MATAR, OBJETO, USAR = 1, 2, 3
CONTINENTES = (0, 1)
ENTREGA_YD = 150.0  # la zona de la entrega, contra quien la recibe según nuestros datos
TOPE_LUGARES = 8    # por objetivo
TOPE_QUIEN = 3      # por manera

# codigo: (los lee Alfa_Rutas/SinLugar.lua)
FABRICA, OTRA_MISION, BATALLA, DESENCANTA, DESUELLA, USA, SUELTA, ROBA, CLASE, DENTRO, VENDE, PESCA = range(1, 13)
FORMAS = {FABRICA: "se fabrica (línea de oficio, rango)", OTRA_MISION: "la da otra misión (misiones)",
          BATALLA: "en un campo de batalla (mapa)", DESENCANTA: "al desencantar", DESUELLA: "al desollar (PNJ)",
          USA: "al usar otro objeto (objetos)", SUELTA: "la suelta alguien sin lugar fijo (PNJ)",
          ROBA: "se roba del bolsillo (PNJ)", CLASE: "la hace una clase con su magia (clase)",
          DENTRO: "dentro de otro objeto (objetos)", VENDE: "la vende alguien sin lugar fijo (PNJ)",
          PESCA: "se pesca (áreas)"}

# Los campos de batalla: la zona de la misión -> su mapa. Y las insignias de honor de cada uno, que da el servidor al
# terminar la partida (ninguna tabla lo dice).
ZONA_BATALLA = {2597: 30, 3277: 489, 3358: 529}
INSIGNIA = {20560: 30, 20558: 489, 20559: 529}

# Los que solo aparecen al llamarlos, dentro de una mazmorra, y ninguna tabla dice en cuál: PNJ -> mapa.
LLAMADOS = {
    9537: 230, 9541: 230, 16059: 230,  # Hurley y su gente (la taberna de las Profundidades), Theldren (su arena)
    10339: 229,                        # Gyth, la montura de Rend (la Cumbre)
    11120: 329, 11121: 329,            # los herreros de Stratholme
    14516: 289,                        # el atracador oscuro (Scholomance)
}

# Misiones que se hacen adentro del Valle de Alterac y la tabla marca afuera.
DEL_VALLE = {7122, 7124, 7161, 7162}

# (misión, objeto u PNJ): la zona de la tabla que no sirve, vista a mano una por una.
POI_NO = {
    (4293, 12234): "marca la mesa de Entrañas (el último paso), no las babosas de Frondavil",
    (4294, 12236): "marca la mesa de Entrañas (el último paso), no los mocos de Un'Goro",
    (9165, 16254): "un punto de la Arboleda Pestilente sin nadie de la misión cerca",
}
# Se entregan lejos de donde dice la tabla y aun así la zona del objetivo está bien (hay algo con su nombre al lado).
POI_SI = {
    (8507, 20810): "el capitán Yunquenegro, a 11 yd",
    (6127, 15843): "la poza del Pico Despiadado, a 2 yd",
}


def _filas(c, sql):
    try:
        return list(c.execute(sql))
    except Exception:  # noqa: BLE001 (una base sin esa tabla)
        return []


def _dentro_o_a(p, poli) -> float:
    """Yardas del punto al polígono (0: dentro)."""
    if len(poli) == 1:
        return math.hypot(p[0] - poli[0][0], p[1] - poli[0][1])
    x, y = p
    dentro, d, n = False, 1e9, len(poli)
    for i in range(n):
        (x1, y1), (x2, y2) = poli[i], poli[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            dentro = not dentro
        largo = (x2 - x1) ** 2 + (y2 - y1) ** 2
        t = 0 if largo == 0 else max(0, min(1, ((x - x1) * (x2 - x1) + (y - y1) * (y2 - y1)) / largo))
        d = min(d, math.hypot(x - (x1 + t * (x2 - x1)), y - (y1 + t * (y2 - y1))))
    return 0 if dentro else d


class Metas:
    def __init__(self, d: dict, extra: dict, bases: list, plantillas):
        self.d, self.extra, self.bases = d, extra, [c for c in bases if c]
        self.plantillas = plantillas
        self.pnj, self.mundo = d["pnj"], d["objetos_mundo"]
        self._zonas()
        self._hechizos()
        self._botines()
        self._fuentes()

    # -- lo que traen las bases -------------------------------------------------
    def _zonas(self):
        """quest_poi: misión -> [(objetivo de la tabla, mapa, [(x, y)...])]."""
        self.poi = defaultdict(list)
        for c in self.bases:
            pts = defaultdict(list)
            for q, i, x, y in _filas(c, "select questId, poiId, x, y from quest_poi_points"):
                pts[(q, i)].append((x, y))
            for q, i, k, m in _filas(c, "select questId, poiId, objIndex, mapId from quest_poi"):
                if pts[(q, i)]:
                    self.poi[q].append((k, m, pts[(q, i)]))
        self.pide = {}  # misión -> {(tipo, id): objetivo de la tabla}
        for c in self.bases:
            for q, r in self.plantillas(c, "quest_template").items():
                t = {}
                for k in range(1, 5):
                    a = r.get(f"reqcreatureorgoid{k}") or 0
                    if a:
                        t[(MATAR if a > 0 else USAR, abs(a))] = k - 1
                    a = r.get(f"reqitemid{k}") or 0
                    if a:
                        t[(OBJETO, a)] = k + 3
                self.pide.setdefault(q, t)

    def _hechizos(self):
        """Lo que sale al usar otro objeto, con el foco que pide, y lo que hace una clase."""
        self.usa = defaultdict(set)    # objeto -> {objeto que se usa}
        self.foco = defaultdict(set)   # objeto -> {foco}
        self.clase = {}                # objeto -> clase
        self.lugar_foco = defaultdict(set)  # foco -> {objeto del mundo}
        hechizos, de = {}, defaultdict(set)
        for c in self.bases:
            for e, r in self.plantillas(c, "gameobject_template").items():
                if r.get("type") == 8 and (r.get("data0") or 0) > 0 and self.mundo.get(e):
                    self.lugar_foco[r["data0"]].add(e)
            for i, r in self.plantillas(c, "item_template").items():
                for k in range(1, 6):
                    if (r.get(f"spellid_{k}") or 0) > 0:
                        de[r[f"spellid_{k}"]].add(i)
            cs = {x[1].lower(): x[1] for x in c.execute("pragma table_info(spell_template)")}
            clave = cs.get("entry") or cs.get("id")
            cols = [clave, cs["requiresspellfocus"], cs.get("spellfamilyname") or "0"]
            cols += [cs[f"effect{k}"] for k in (1, 2, 3)] + [cs[f"effectitemtype{k}"] for k in (1, 2, 3)]
            cols += [cs[f"effecttriggerspell{k}"] for k in (1, 2, 3)]
            for r in _filas(c, f"select {','.join(cols)} from spell_template"):
                hechizos.setdefault(r[0], tuple(r))
        CLASES = {3: 8, 5: 9}  # familia de hechizos -> clase (mago, brujo)

        def crea(s, hondo=0):
            h = hechizos.get(s)
            if not h:
                return
            for k in range(3):
                if h[3 + k] in (24, 34, 59, 157) and h[6 + k]:
                    yield h[6 + k], h[1]
                if hondo < 2 and h[9 + k]:
                    for item, f in crea(h[9 + k], hondo + 1):
                        yield item, f or h[1]
        for s, quienes in de.items():
            for item, f in crea(s):
                for o in quienes:
                    if o != item:
                        self.usa[item].add(o)
                        if f:
                            self.foco[item].add(f)
        for s, h in hechizos.items():
            if h[2] in CLASES and s not in de:
                for k in range(3):
                    if h[3 + k] in (6, 24, 34) and h[6 + k]:  # (6: el aura que deja el fragmento de alma)
                        self.clase.setdefault(h[6 + k], CLASES[h[2]])

    def _botines(self):
        self.desencanta, self.desuella, self.roba = set(), defaultdict(set), defaultdict(set)
        for c in self.bases:
            for t, dest, campos in (("skinning_loot_template", self.desuella, ("skinning_loot_id", "skinninglootid")),
                                    ("pickpocketing_loot_template", self.roba, ("pickpocket_loot_id", "pickpocketlootid"))):
                por = defaultdict(set)
                for e, item in _filas(c, f"select entry, item from {t} where mincountOrRef > 0"):
                    por[item].add(e)
                quien = defaultdict(set)
                for e, r in self.plantillas(c, "creature_template").items():
                    lid = next((r[k] for k in campos if r.get(k)), 0)
                    if lid and self.pnj.get(e):
                        quien[lid].add(e)
                for item, entradas in por.items():
                    for e in entradas:
                        dest[item] |= quien[e]
            self.desencanta |= {x[0] for x in _filas(c, "select item from disenchant_loot_template where mincountOrRef > 0")}

    def _fuentes(self):
        self.f = self.extra["fuentes"]
        self.receta = {}  # objeto -> (línea de oficio, rango)
        for h, r in self.extra["recetas"].items():
            if isinstance(h, int) and r[0] and r[2]:
                v = (int(r[2]), int(r[3] or 0))
                if r[0] not in self.receta or v[1] < self.receta[r[0]][1]:
                    self.receta[int(r[0])] = v
        self.dentro_de = {}  # PNJ -> su mazmorra (los jefes de los encuentros, aunque nadie los ponga en el mapa)
        for mp, v in self.extra["mazmorras"].items():
            for x in str(v[5] or "").split(","):
                if x.count(":") == 2 and int(x.split(":")[2]) > 0:
                    self.dentro_de[int(x.split(":")[2])] = mp
        self.dentro_de.update(LLAMADOS)
        self.salen = set()  # lo que de verdad se consigue: lo que tiene fuente o te lo dan al tomar una misión
        for i, v in self.f.items():
            if any(str(x) for x in v):
                self.salen.add(i)
        for r in self.d["misiones"].values():
            self.salen |= set(r["entrega_obj"])
        # (las misiones de mazmorra ya se mandan a su entrada: Alfa_Rutas/Indice.lua)
        self.de_mazmorra = {int(q) for v in self.extra["mazmorras"].values() for q in str(v[6] or "").split(",") if q}

    def lista(self, item, k) -> list:
        """Los números de un campo de «fuentes» (sin los %)."""
        v = self.f.get(item)
        s = v[k] if v and len(v) > k else ""
        return [int(float(x)) for x in str(s or "").split(",") if x]

    # -- decidir ----------------------------------------------------------------
    def con_lugar(self, tipo, i) -> bool:
        """¿Alfa ya sabe dónde? (AlfaDatos.Lugares de quien lo da, lo suelta o lo vende)"""
        if tipo == MATAR:
            return bool(self.pnj.get(i))
        if tipo == USAR:
            return bool(self.mundo.get(i))
        o = self.d["objetos"].get(i) or {"pnj": (), "obj": (), "vende": ()}
        return any(self.pnj.get(e) for e, _ in o["pnj"]) or any(self.mundo.get(e) for e, _ in o["obj"]) or any(
            self.pnj.get(e) for e in o["vende"])

    def partes(self, item, dado) -> tuple:
        """Lo que se abre, se junta o se usa para sacar este objeto: (dentro de, al usar), sin lo que te dan."""
        return ([x for x in dict.fromkeys(self.lista(item, 5)[::2]) if x not in dado],
                [x for x in sorted(self.usa.get(item, ())) if x not in dado and x in self.salen])

    def puntos_partes(self, item, dado) -> list:
        """Los lugares de sus partes, si todas las tienen y no son de medio mundo."""
        dentro, usa = self.partes(item, dado)
        out = []
        for x in dentro or usa:
            quien = [p for e in self.lista(x, 0)[::2] for p in self.pnj.get(e, ())]
            quien += [p for e in self.lista(x, 1)[::2] for p in self.mundo.get(e, ())]
            if len(self.lista(x, 0)) // 2 > 5 or not quien or any(p[0] not in CONTINENTES for p in quien):
                return []
            out += [tuple(p[:3]) for p in quien]
        return out

    def de_mapa_aparte(self, q, tipo, i):
        """La mazmorra donde está, si nadie lo pone en el mapa (un jefe al que se llama): lo dice la lista de jefes
        del juego o la zona del objetivo."""
        quien = [i] if tipo == MATAR else [e for e, _ in (self.d["objetos"].get(i) or {"pnj": ()})["pnj"]] if tipo == OBJETO else []
        ms = {self.dentro_de.get(e) for e in quien}
        if len(ms) == 1 and None not in ms:
            return next(iter(ms))
        k = self.pide.get(q, {}).get((tipo, i))
        ms = {m for kk, m, _ in self.poi.get(q, ()) if kk == k}
        if len(ms) == 1 and (m := next(iter(ms))) in self.extra["mazmorras"] and (tipo != OBJETO or quien):
            return m
        return None

    def de_batalla(self, q, tipo, i):
        area = self.d["misiones"][q].get("area")
        if q in DEL_VALLE:
            return 30
        if tipo == OBJETO:
            if i in INSIGNIA:
                return INSIGNIA[i]
            # (una de un campo de batalla cuyo objeto nadie suelta, vende ni fabrica: se gana adentro)
            if area in ZONA_BATALLA and not any(str(x) for x in (self.f.get(i) or ())):
                return ZONA_BATALLA[area]
            return None
        for k, m, _ in self.poi.get(q, ()):
            if k == self.pide.get(q, {}).get((tipo, i)) and m in ZONA_BATALLA.values():
                return m
        return ZONA_BATALLA.get(area)

    def zona_buena(self, q) -> bool:
        """¿La tabla entrega esta misión donde dicen nuestros datos?"""
        fin = [p for e in self.d["misiones"][q]["fin"] for p in (self.pnj.get(e, ()) if e > 0 else self.mundo.get(-e, ()))]
        d = min((_dentro_o_a((p[1], p[2]), pol) for p in fin for k, m, pol in self.poi[q] if k == -1 and m == p[0]), default=None)
        return d is not None and d <= ENTREGA_YD

    def puntos_poi(self, q, tipo, i) -> list:
        k = self.pide.get(q, {}).get((tipo, i))
        zonas = [(m, pol) for kk, m, pol in self.poi.get(q, ()) if kk == k and m in CONTINENTES]
        if not zonas or (q, i) in POI_NO or not (self.zona_buena(q) or (q, i) in POI_SI):
            return []
        return [(m, x, y) for m, pol in zonas for x, y in pol]

    def puntos_foco(self, item) -> list:
        return [tuple(p[:3]) for f in sorted(self.foco.get(item, ())) for e in sorted(self.lugar_foco.get(f, ()))
                for p in self.mundo[e] if p[0] in CONTINENTES]

    def se_da(self, q) -> bool:
        r = self.d["misiones"].get(q) or {}
        return bool(r.get("inicio") or r.get("con_objeto"))

    def manera(self, item):
        """(código, [quién...]) | None"""
        m = [q for q in dict.fromkeys(self.lista(item, 3) + self.lista(item, 4)) if self.se_da(q)]
        if item in self.receta:
            return FABRICA, list(self.receta[item])
        if m:
            return OTRA_MISION, sorted(m)
        if item in self.desencanta:
            return DESENCANTA, []
        if self.desuella.get(item):
            return DESUELLA, sorted(self.desuella[item])
        if self.clase.get(item):
            return CLASE, [self.clase[item]]
        usa = [x for x in sorted(self.usa.get(item, ())) if x in self.salen]
        if usa:
            return USA, usa
        if self.lista(item, 5)[::2]:
            return DENTRO, self.lista(item, 5)[::2]
        if self.roba.get(item):
            return ROBA, sorted(self.roba[item])
        o = self.d["objetos"].get(item) or {"pnj": (), "obj": (), "vende": ()}
        if o["pnj"]:
            return SUELTA, [e for e, _ in o["pnj"]]
        if o["vende"]:
            return VENDE, list(o["vende"])
        if self.lista(item, 7)[::2]:
            return PESCA, self.lista(item, 7)[::2]
        return None

    def armar(self) -> tuple[dict, dict, dict]:
        """-> metas {clave: [(mapa, x, y)...]}, maneras {objeto: (código, quién)}, cuentas {qué: [(misión, tipo, id)]}"""
        metas, maneras, cuenta = {}, {}, defaultdict(list)
        for q, r in sorted(self.d["misiones"].items()):
            if q >= 30000 or q in self.de_mazmorra or not r["fin"]:
                continue
            ob, dado = r["objetivos"], set(r["entrega_obj"]) | set(r["con_objeto"])
            for n in range(0, len(ob) - 1, 3):
                tipo, i = ob[n], ob[n + 1]
                if not i or (tipo == OBJETO and i in dado) or self.con_lugar(tipo, i):
                    continue
                clave, caso = q * 10 + n // 3 + 1, (q, tipo, i)
                bg = self.de_batalla(q, tipo, i)
                foco = self.puntos_foco(i) if tipo == OBJETO else []
                if bg:
                    metas[clave] = [(bg, 0, 0)]
                    cuenta["campo de batalla"].append(caso)
                    continue
                # (lo que se fabrica se consigue así, aunque la tabla marque algo)
                fabrica = tipo == OBJETO and i in self.receta
                partes = self.puntos_partes(i, dado) if tipo == OBJETO and not fabrica else []
                pts = [] if fabrica else self.puntos_poi(*caso)
                if partes or pts or (foco and not fabrica):
                    metas[clave] = partes or pts or foco
                    cuenta["sus partes" if partes else "zona del juego" if pts else "foco"].append(caso)
                    continue
                aparte = None if fabrica else self.de_mapa_aparte(*caso)
                if aparte:
                    metas[clave] = [(aparte, 0, 0)]
                    cuenta["en una mazmorra"].append(caso)
                    continue
                m = self.manera(i) if tipo == OBJETO else None
                if m:
                    maneras[i] = m
                    cuenta[FORMAS[m[0]]].append(caso)
                else:
                    cuenta["no se sabe"].append(caso)
        return metas, maneras, cuenta


def armar(d, extra, bases, plantillas, lugares, zs=None, fr=None):
    """-> (líneas de «metas», líneas de «maneras», cuentas). lugares: el de tools/datos.py."""
    t = Metas(d, extra, bases, plantillas)
    metas, maneras, cuenta = t.armar()
    # la altura, la de algo de nuestros datos a 15 yd (un sótano, una ciudad bajo tierra)
    rejilla = defaultdict(list)
    for zi in (zs or {}).values():
        for (m, x, y), z in zi.items():
            if m in CONTINENTES:
                rejilla[(m, int(x // 15), int(y // 15))].append((x, y, z))

    def altura(m, x, y):
        mejor = None
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                for px, py, pz in rejilla.get((m, int(x // 15) + i, int(y // 15) + j), ()):
                    dd = math.hypot(px - x, py - y)
                    if dd <= 15 and (mejor is None or dd < mejor[0]):
                        mejor = (dd, pz)
        return mejor[1] if mejor else None

    out = []
    for clave in sorted(metas):
        pts = metas[clave]
        if pts[0][0] not in CONTINENTES:
            out.append(f"{clave}\t{pts[0][0]},0,0,0")
            continue
        pts = [(m, round(x), round(y)) for m, x, y in pts]
        z = {p: a for p in pts if (a := altura(*p)) is not None}
        partes = lugares(pts, z, fr).split("|")
        if len(partes) > TOPE_LUGARES:  # (repartidos, y la zona va solo cuando cambia: se arma otra vez con los que quedan)
            paso = len(partes) / TOPE_LUGARES
            quedan = [partes[int(k * paso)].split(",") for k in range(TOPE_LUGARES)]
            pts = [(int(p[0]), int(p[1]), int(p[2])) for p in quedan]
            z = {p: a for p in pts if (a := altura(*p)) is not None}
            partes = lugares(pts, z, fr).split("|")
        out.append(f"{clave}\t" + "|".join(partes))
    man = [f"{i}\t{c};" + ",".join(str(x) for x in quien[:TOPE_QUIEN]) for i, (c, quien) in sorted(maneras.items())]
    return out, [re.sub(r";$", "", x) for x in man], cuenta
