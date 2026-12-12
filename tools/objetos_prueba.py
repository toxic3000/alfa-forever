"""Alfa 1.7.2 (tanda 3, puntos 28 y 29): qué objetos del catálogo son de prueba y qué se sabe de los que no
tienen fuente en «fuentes».

  python -I tools/objetos_prueba.py             arma los dos archivos desde fuentes/<base>/mundo.sqlite
  python -I tools/objetos_prueba.py --revisar   no escribe: falla si alguno no está al día o si la lista
                                                esconde algo que alguien suelta, vende, da, fabrica o pesca
  python -I tools/objetos_prueba.py --lista     los nombres de lo que se esconde, con su motivo (para leerlos)
  python -I tools/objetos_prueba.py --dudosos   lo que suena a prueba y se queda, y lo que no sabemos de dónde sale

Escribe:
  src/Alfa_Enciclopedia/ObjetosPrueba.lua   la lista de ids que la Enciclopedia no enseña (solo ids, en tramos)
  src/Alfa_Enciclopedia/OtrasFormas.lua     para lo que no tiene fuente en «fuentes»: cómo se consigue según las
                                            bases (al aceptar una misión, al desencantar, al desollar...)

Los nombres en inglés (item_template de VMaNGOS y CMaNGOS) se leen AQUÍ, fuera del juego, solo para decidir:
al juego viajan números, nunca nombres ni textos.

LA REGLA. Un objeto es de prueba si su nombre es de desarrollador (PATRONES, o A_MANO con su razón) y NADIE lo da.
Lo que alguien suelta, vende, da como recompensa, fabrica, pesca o guarda dentro de otro objeto es real aunque
suene a prueba («High Test Eternium Fishing Line», «Field Testing Kit», «99-Year-Old Port»). «Alguien» es alguien
que existe: un comerciante sin ningún lugar en el mundo («TEST Resist Gear») o una misión sin quien la dé
(«<UNUSED>...») no cuentan; eso es justo lo que les pasa a los objetos de prueba. Y en el juego, lo que Alfa vio
salir o vender gana siempre a esta lista (Alfa_Enciclopedia/Catalogo.lua).
"""

from __future__ import annotations

import argparse
import re
import sqlite3
import sys
from collections import defaultdict
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "fuentes"
DESTINO = RAIZ / "src" / "Alfa_Enciclopedia"
PATCH = 10  # VMaNGOS: lo de la 1.12 (igual que tools/datos.py)

# ---------------------------------------------------------------------------
# Cómo se llaman los objetos internos (motivo -> patrón sobre el nombre en inglés)
# ---------------------------------------------------------------------------
PATRONES = [
    ("lo que empuña o lleva un PNJ", r"^(old)?monster\s*-"),
    ("de prueba", r"\btest\b|^testboots\b|jefftest|\bof critical testing\b|^qatest"),
    ("encantamiento del equipo de pruebas", r"^(zzold - )?qaench"),
    ("descartado", r"\bdep[rt][ei]c|\bdep$|\[dep\]"),
    ("una versión vieja", r"(?-i:^OLD[A-Z])|^\(old\)|\(old\d?\)|(?-i:\bOLD$)|^old stormwind seasoning|^zzold"),
    ("sin usar", r"^unused\b|\bunused$|\(unused\)|\[unused\]"),
    ("un lugar apartado para otro objeto", r"\[ph\]"),
    ("interno (DND, NYI, DEBUG)", r"\(dnd\)|\(nyi\)|\bdebug\b"),
    ("letras al azar", r"^z{5,}|^ggggfg$|^gfdgdf$|^xdds$|^dsds$"),
    ("equipo de plantilla para medir", r"^(63|90) (epic|green) (warrior|rogue|frost)\b"),
    ("una muestra de arte", r"\b(leather|cloth) [a-d]0\d\b|^pvp (plate|cloth) \w+ (alliance|horde)$"),
    ("un hueco del campo de batalla", r"^pvp - (horde|alliance)\b"),
    ("equipo interno", r"^internal (warrior|\w+) equipment kit"),
    ("papel de carta del juego", r"\bstationery$"),
    ("desgaste de prueba", r"^durability (chestpiece|bracers|boots|cloak|hat|gloves|leggings|shoulderpads|belt|sword|staff|shield|bow)$"),
    ("de los reinos de torneo", r"^permanent (lung juice|ground scorpok|cerebral cortex|gizzard gum|r\.o\.i\.d|sheen of|spirit of|swiftness of)"),
]

# Internos sin una palabra que lo diga: leídos uno por uno (id -> por qué).
A_MANO = {
    17: "espada de los maestros de juego (Martin Fury)", 2248: "copia de Martin Fury", 192: "otra de Martin Fury",
    3359: "otra de Martin Fury",
    6174: "espada de prueba de un diseñador (Twain)", 7170: "espada de prueba de un diseñador (Twain)",
    4728: "hombrera de prueba de un diseñador (Twain)",
    1977: "bolsa de 20 huecos interna", 2586: "ropa de maestro de juego", 11508: "ropa de maestro de juego",
    12064: "ropa de maestro de juego", 23162: "bolsa interna llena de equipo de resistencias",
    3278: "espada para probar un efecto", 4559: "objeto de misión de un diseñador (CHU)", 4574: "dice «destrúyeme»",
    5014: "papel de regalo de prueba (PT)", 5015: "regalo envuelto de prueba (PT)",
    5126: "marca interna de un disfraz", 5127: "marca interna de un disfraz", 5129: "marca interna de un disfraz",
    5130: "marca interna de un disfraz", 5132: "marca interna de un disfraz",
    6698: "piedra con el apellido de un desarrollador", 6707: "piedra con el apellido de un desarrollador",
    6708: "piedra con el apellido de un desarrollador", 6711: "piedra con el apellido de un desarrollador",
    6724: "piedra con el apellido de un desarrollador", 6728: "piedra con el apellido de un desarrollador",
    6899: "orbe numerado para probar ranuras", 7007: "bolsa de botín de un desarrollador (Backus)",
    11199: "escudo numerado de ingeniero, sin terminar", 11200: "escudo numerado de ingeniero, sin terminar",
    11201: "escudo numerado de ingeniero, sin terminar",
    12729: "broma interna", 12904: "sombrero de un desarrollador (Shawn)", 12947: "anillo de un desarrollador (Alex)",
    13330: "bolsa de un desarrollador (Derek)", 13516: "broma interna sobre una capa de Onyxia",
    13842: "marca de estación del año para la pesca", 13843: "marca de estación del año para la pesca",
    13844: "marca de estación del año para la pesca", 13845: "marca de estación del año para la pesca",
    13846: "marca de estación del año para la pesca", 13847: "marca de estación del año para la pesca",
    13848: "marca de estación del año para la pesca", 13849: "marca de estación del año para la pesca",
    17347: "rastreador interno (MURP)", 21193: "bolsa de un desarrollador (D'Sak)", 21194: "bolsa de un desarrollador (D'Sak)",
    21195: "bolsa de un desarrollador (D'Sak)", 21313: "bolsa de un desarrollador (D'Sak)",
    21797: "espada de un desarrollador (Indalamar)", 21798: "espada de un desarrollador (Indalamar)",
    21799: "espada de un desarrollador (Indalamar)", 21832: "sombrero de un desarrollador (Mercer)",
    23034: "hombreras apartadas de Naxxramas (PH)",
    3522: "muestra de arte (cuero de elfo de la noche)", 3526: "muestra de arte (cuero de elfo de la noche)",
    3527: "muestra de arte (cuero de elfo de la noche)", 3529: "muestra de arte (cuero de elfo de la noche)",
}

# Suenan a prueba y son de verdad (id -> por qué). Los que tienen fuente no hacen falta aquí: la regla ya los deja.
EXCEPCIONES = {
    8527: "«Sealed Field Testing Kit»: te lo dan al aceptar una misión de los goblins; se prueba en el campo, no en el estudio",
    11132: "«Unused Scraping Vial»: el frasco sin usar que te dan en Un'Goro para raspar la colmena",
    16785: "«Rexxar's Testament»: el testamento de Rexxar, te lo da él",
}


# ---------------------------------------------------------------------------
# Las bases (sin importar tools/datos.py: con -I no se ve)
# ---------------------------------------------------------------------------
def abrir(base: str) -> sqlite3.Connection | None:
    p = FUENTES / base / "mundo.sqlite"
    if not p.exists():
        return None
    c = sqlite3.connect(f"file:{p.as_posix()}?mode=ro", uri=True)
    c.row_factory = sqlite3.Row
    return c


def tablas(c) -> set:
    return {r[0].lower() for r in c.execute("select name from sqlite_master where type='table'")}


def filas(c, tabla: str):
    cols = {r[1].lower() for r in c.execute(f"pragma table_info({tabla})")}
    if not cols:
        return
    donde = f" where patch_min <= {PATCH} and patch_max >= {PATCH}" if "patch_min" in cols else ""
    for r in c.execute(f"select * from {tabla}{donde}"):
        yield {k.lower(): r[k] for k in r.keys()}


def plantillas(c, tabla: str, clave: str = "entry") -> dict:
    """Una fila por id; con `patch`, la más nueva hasta la 1.12."""
    out = {}
    for r in filas(c, tabla):
        if r.get("patch", 0) > PATCH:
            continue
        i = r[clave]
        if i not in out or r.get("patch", 0) >= out[i].get("patch", 0):
            out[i] = r
    return out


def paquete(archivo: str, tipo: str) -> dict:
    """Las líneas de un tipo de un archivo de datos de Alfa (id -> campos)."""
    texto = (RAIZ / archivo).read_text(encoding="utf-8")
    out = {}
    for m in re.finditer(r'D\.Agregar\("%s", \[\[\n(.*?)\n\]\]' % tipo, texto, re.S):
        for linea in m.group(1).split("\n"):
            k, _, v = linea.partition("\t")
            if k.lstrip("-").isdigit():
                out[int(k)] = v
    return out


class Mundo:
    """Lo que hace falta de las dos bases y del paquete de Alfa."""

    def __init__(self):
        self.bases = [(n, c) for n in ("vmangos", "cmangos") if (c := abrir(n))]
        if not self.bases:
            raise SystemExit("Faltan fuentes/vmangos y fuentes/cmangos: python -I tools/fuentes.py")
        self.catalogo = paquete("src/Alfa_Datos_Objetos/Catalogo.lua", "catalogo")
        self.fuentes = paquete("src/Alfa_Datos_Objetos/Fuentes.lua", "fuentes")
        self.misiones = paquete("src/Alfa_Datos/Misiones.lua", "misiones")
        self.pnj = paquete("src/Alfa_Datos/Pnj.lua", "pnj")
        self.mundo = paquete("src/Alfa_Datos/ObjetosMundo.lua", "objetos_mundo")
        if len(self.catalogo) < 15000 or len(self.fuentes) < 10000 or len(self.misiones) < 3000 or len(self.pnj) < 5000:
            raise SystemExit("No leí bien los datos de Alfa (src/Alfa_Datos*): ¿cambió su formato?")
        self.nombre, self.objeto = {}, {}
        for _, c in reversed(self.bases):  # (manda VMaNGOS)
            for i, r in plantillas(c, "item_template").items():
                self.nombre[i], self.objeto[i] = r["name"] or "", r
        self._quien_da_misiones()
        self._otras()

    def _quien_da_misiones(self):
        """Misiones que alguien da: un PNJ o un objeto del mundo con lugar, o un objeto que la empieza."""
        dan = set()
        for _, c in self.bases:
            for t, vivos in (("creature_questrelation", self.pnj), ("gameobject_questrelation", self.mundo)):
                for r in filas(c, t):
                    if r["id"] in vivos:
                        dan.add(r["quest"])
        for i, r in self.objeto.items():
            q = r.get("start_quest") or r.get("startquest") or 0
            if q:
                dan.add(q)
        titulos = {}
        for _, c in reversed(self.bases):
            for q, r in plantillas(c, "quest_template").items():
                titulos[q] = r.get("title") or ""
        self.titulo = titulos
        self.dan = {q for q in self.misiones if q in dan and not re.search(r"(?i)<unused>|<nyi>|<txt>|<test>|\btest\b", titulos.get(q, ""))}

    def _otras(self):
        """Otras formas de conseguir un objeto que «fuentes» no trae. forma -> objeto -> {quién: peso}"""
        F = self.otras = {k: defaultdict(dict) for k in "mdprivhucfsg"}
        hechizos = {}
        for base, c in reversed(self.bases):
            hay = tablas(c)
            ref = defaultdict(list)
            for r in filas(c, "reference_loot_template"):
                ref[r["entry"]].append(r)

            def botin(tabla):
                """entry -> objeto -> % (las referencias, seguidas; nunca más de 5 niveles)."""
                out = defaultdict(dict)

                def meter(e, r, factor, hondo):
                    n, ch = r["mincountorref"], abs(r["chanceorquestchance"] or 0)
                    if n < 0:
                        if hondo < 5:
                            for x in ref.get(-n, ()):
                                meter(e, x, factor * (ch or 100) / 100, hondo + 1)
                        return
                    out[e][r["item"]] = max(out[e].get(r["item"], 0), (ch or 1) * factor)
                for r in filas(c, tabla):
                    meter(r["entry"], r, 1, 0)
                return out

            ct = plantillas(c, "creature_template")

            def de_pnj(tabla, columnas, forma):
                t = botin(tabla)
                for e, r in ct.items():
                    if e not in self.pnj:
                        continue
                    lid = next((r[k] for k in columnas if r.get(k)), 0)
                    for item, p in t.get(lid, {}).items():
                        F[forma][item][e] = max(p, F[forma][item].get(e, 0))
            de_pnj("pickpocketing_loot_template", ("pickpocket_loot_id", "pickpocketlootid"), "r")
            de_pnj("skinning_loot_template", ("skinning_loot_id", "skinninglootid"), "p")
            de_pnj("creature_loot_template", ("loot_id", "lootid"), "s")
            gt = plantillas(c, "gameobject_template")
            t = botin("gameobject_loot_template")
            for e, r in gt.items():
                if r.get("type") in (3, 25) and e in self.mundo:
                    for item, p in t.get(r.get("data1") or 0, {}).items():
                        F["g"][item][e] = max(p, F["g"][item].get(e, 0))
            for a, t in botin("fishing_loot_template").items():
                for item, p in t.items():
                    if p < 100:  # (al 100 %: puntos de una misión, no la pesca de la zona)
                        F["f"][item][a] = max(p, F["f"][item].get(a, 0))
            for t in botin("disenchant_loot_template").values():
                for item, p in t.items():
                    F["d"][item][0] = 1
            # comerciantes de una plantilla (los de rango, con condición)
            por = defaultdict(set)
            if "npc_vendor_template" in hay:
                for r in filas(c, "npc_vendor_template"):
                    por[r["entry"]].add(r["item"])
            for e, r in ct.items():
                if e in self.pnj:
                    for item in por.get(r.get("vendor_id") or r.get("vendortemplateid") or 0, ()):
                        F["v"][item][e] = 1
            for r in filas(c, "npc_vendor"):
                if r["entry"] in self.pnj:
                    F["v"][r["item"]][r["entry"]] = 1
            # misiones: lo que te dan al aceptarla y lo que llega por correo
            correo = botin("mail_loot_template")
            for q, r in plantillas(c, "quest_template").items():
                if q not in self.dan:
                    continue
                if r.get("srcitemid"):
                    F["m"][r["srcitemid"]][q] = 1
                for item in correo.get(r.get("rewmailtemplateid") or 0, {}):
                    F["c"][item][q] = 1
            if "playercreateinfo_item" in hay:
                for r in filas(c, "playercreateinfo_item"):
                    F["i"][r["itemid"]][0] = 1
            cs = {r[1].lower(): r[1] for r in c.execute("pragma table_info(spell_template)")}
            fam = cs.get("spellfamilyname")
            nom = cs.get("name") or cs.get("spellname")
            clave = cs.get("entry") or cs.get("id")
            pide = ",".join([clave, nom] + ([fam] if fam else ["0"]) + [cs[f"effect{k}"] for k in (1, 2, 3)]
                            + [cs[f"effectitemtype{k}"] for k in (1, 2, 3)])
            for r in c.execute(f"select {pide} from spell_template"):
                hechizos[r[0]] = tuple(r)
        # los de una clase (agua, pan, gemas, piedras) y los que salen al usar otro objeto
        usa = defaultdict(set)
        for i, r in self.objeto.items():
            for k in range(1, 6):
                if (r.get(f"spellid_{k}") or 0) > 0:
                    usa[r[f"spellid_{k}"]].add(i)
        CLASE = {3: 8, 5: 9}  # familia de hechizos -> clase del juego (mago, brujo)
        for s, h in hechizos.items():
            for k in range(3):
                if h[3 + k] in (24, 34, 59, 157) and h[6 + k]:
                    item = h[6 + k]
                    if h[2] in CLASE and h[3 + k] == 24 and not (h[1] or "").startswith("zzOLD") and s not in usa:
                        F["h"][item][CLASE[h[2]]] = 1
                    for o in usa.get(s, ()):
                        if o != item:
                            F["u"][item][o] = 1

    # -- decidir --------------------------------------------------------------
    def motivo(self, i: int) -> str | None:
        if i in EXCEPCIONES:
            return None
        n = self.nombre.get(i, "")
        for m, p in PATRONES:
            if re.search(p, n, re.I):  # («(?-i:...)»: ahí sí cuentan las mayúsculas)
                return m
        return A_MANO.get(i)

    def alguien_lo_da(self, i: int, hondo: int = 0) -> list:
        """Quién lo da de verdad (un PNJ con lugar, una misión que alguien da, una receta que se aprende...)."""
        campos = (self.fuentes.get(i, "") + ";" * 12).split(";")
        num = [[int(float(x)) for x in c.split(",") if x] for c in campos[:9]]
        out = []
        out += [f"lo suelta {x}" for x in num[0][::2] if x in self.pnj]
        out += [f"sale de {x}" for x in num[1][::2] if x in self.mundo]
        out += [f"lo vende {x}" for x in num[2] if x in self.pnj]
        out += [f"lo da la misión {q}" for q in num[3] + num[4] if q in self.dan]
        if hondo < 3:
            out += [f"dentro de {x}" for x in num[5][::2] if not self.motivo(x) and self.alguien_lo_da(x, hondo + 1)]
        out += [f"se pesca en {a}" for a in num[7][::2]]
        if num[8]:
            out.append("botín del mundo")
        for s in num[6]:
            ens = [x for x in self.ensena.get(s, ()) if self.alguien_lo_da(x, hondo + 1)] if hondo < 3 else []
            if s in self.con_instructor or ens:
                out.append(f"se fabrica ({s})")
        return out

    def preparar_recetas(self):
        self.con_instructor, self.ensena = set(), defaultdict(set)
        for _, c in self.bases:
            hay = tablas(c)
            for t in ("npc_trainer", "npc_trainer_template"):
                if t in hay:
                    self.con_instructor |= {r["spell"] for r in filas(c, t)}
            # (el instructor enseña un hechizo que enseña la receta, y el objeto receta también)
            cs = {r[1].lower(): r[1] for r in c.execute("pragma table_info(spell_template)")}
            clave = cs.get("entry") or cs.get("id")
            apr = defaultdict(set)
            for r in c.execute(f"select {clave}," + ",".join(f"{cs[f'effect{k}']},{cs[f'effecttriggerspell{k}']}" for k in (1, 2, 3))
                               + " from spell_template"):
                for k in (1, 3, 5):
                    if r[k] == 36 and r[k + 1]:
                        apr[r[0]].add(r[k + 1])
            for s in list(self.con_instructor):
                self.con_instructor |= apr.get(s, set())
            for i, r in self.objeto.items():
                for k in range(1, 6):
                    for x in apr.get(r.get(f"spellid_{k}") or 0, ()):
                        self.ensena[x].add(i)


def decidir(m: Mundo) -> tuple[dict, dict]:
    """-> { id: motivo } de los de prueba, { id: (motivo, quién) } de los que suenan a prueba y son reales."""
    m.preparar_recetas()
    prueba, reales = {}, {}
    for i in sorted(m.catalogo):
        mo = m.motivo(i)
        if not mo:
            if i in EXCEPCIONES:
                reales[i] = ("excepción", [EXCEPCIONES[i]])
            continue
        quien = m.alguien_lo_da(i) if i in m.fuentes else []
        if quien:
            reales[i] = (mo, quien)
        else:
            prueba[i] = mo
    return prueba, reales


# Cuántos «quién» viajan de cada forma, y de cuánto es el nombre del campo.
FORMAS = {
    "m": ("te lo dan al aceptar una misión (ids de misión)", 3),
    "c": ("llega por correo después de una misión (ids de misión)", 3),
    "u": ("sale al usar otro objeto (ids de objeto)", 3),
    "h": ("lo hace una clase con su magia (número de clase)", 2),
    "i": ("lo trae puesto o en la bolsa un personaje nuevo", 0),
    "d": ("sale al desencantar equipo", 0),
    "p": ("sale al desollar (ids de PNJ)", 4),
    "r": ("se roba del bolsillo (ids de PNJ)", 4),
    "v": ("lo vende un comerciante que pide algo, como un rango (ids de PNJ)", 2),
    "s": ("lo suelta alguien, rara vez (ids de PNJ)", 4),
    "g": ("sale de algo del mundo, rara vez (ids de objeto del mundo)", 2),
    "f": ("se pesca, rara vez (ids de área)", 4),
}
ORDEN = "mcuhidprvsgf"
MUCHOS = 25  # (si lo da más gente que esta, no se nombra a nadie: es cosa de todos)


def otras_formas(m: Mundo, prueba: dict) -> dict:
    """{ forma: { objeto: [quién...] } } de lo que no tiene fuente; desencantar y desollar, de todos."""
    out = {k: {} for k in ORDEN}
    for k in ORDEN:
        tope = FORMAS[k][1]
        for i, quien in m.otras[k].items():
            if i not in m.catalogo or i in prueba:
                continue
            if i in m.fuentes and k not in "dp":
                continue
            if k in "u":
                # el que lo hace sale de algún lado, y no es uno de prueba
                quien = {x: p for x, p in quien.items() if x in m.catalogo and x not in prueba}
            if not quien:
                continue
            l = sorted(quien, key=lambda x: (-quien[x], x))
            out[k][i] = [] if (tope == 0 or len(l) > MUCHOS) else [x for x in l if x][:tope]
    # Lo que una esencia grande hace con una chica (y al revés) no es de dónde sale: se desencanta.
    for i in list(out["u"]):
        if i in out["d"]:
            del out["u"][i]
    # «Sale al usar otro objeto» solo si ese otro se consigue de alguna forma (dos que se convierten uno en
    # el otro y que nadie da no llevan a ningún lado).
    sabe = set(m.fuentes) | {i for k in ORDEN if k != "u" for i in out[k]}
    crece = True
    while crece:
        crece = False
        for i in out["u"]:
            if i not in sabe and any(x in sabe for x in m.otras["u"][i]):
                sabe.add(i)
                crece = True
    for i in list(out["u"]):
        quien = [x for x in sorted(m.otras["u"][i]) if x in sabe and x in m.catalogo and x not in prueba and x != i]
        if not quien:
            del out["u"][i]
        else:
            quien.sort(key=lambda x: (x not in m.fuentes, x))
            out["u"][i] = quien[:FORMAS["u"][1]]
    return out


# ---------------------------------------------------------------------------
# Escribir
# ---------------------------------------------------------------------------
CABEZA = """-- Alfa - Enciclopedia: {titulo}
-- toxic3000 / La Jauría. GPL-3.0. Armado por tools/objetos_prueba.py desde las bases de VMaNGOS (GPL-2.0 o
-- posterior) y CMaNGOS Classic-DB (GPL-3.0): solo números, ningún nombre ni texto del juego. No se edita a mano.
"""


def en_tramos(ids: list) -> str:
    """Ids ordenados -> «salto» o «salto+cuántos más seguidos», separados por espacios."""
    out, antes, k = [], 0, 0
    while k < len(ids):
        n = 0
        while k + n + 1 < len(ids) and ids[k + n + 1] == ids[k] + n + 1:
            n += 1
        out.append(f"{ids[k] - antes}" + (f"+{n}" if n else ""))
        antes = ids[k] + n
        k += n + 1
    return " ".join(out)


def de_tramos(texto: str) -> list:
    out, antes = [], 0
    for t in texto.split():
        a, _, n = t.partition("+")
        for x in range(antes + int(a), antes + int(a) + int(n or 0) + 1):
            out.append(x)
        antes = out[-1]
    return out


def partir(texto: str, ancho: int = 118) -> str:
    """En renglones, sin partir ningún dato."""
    out, r = [], ""
    for p in texto.split(" "):
        if len(r) + len(p) + 1 > ancho:
            out.append(r)
            r = p
        else:
            r = f"{r} {p}" if r else p
    return "\n".join(out + [r])


def texto_prueba(prueba: dict) -> str:
    ids = sorted(prueba)
    return (CABEZA.format(titulo="los objetos de prueba que el juego trae dentro y nadie da (1.7.2, punto 28)")
            + f"""-- {len(ids)} ids, en tramos: cada dato es lo que hay que sumarle al anterior y, tras el «+», cuántos más seguidos.
-- Los lee M.DePrueba (Sabido.lua). Qué es cada uno y por qué: python -I tools/objetos_prueba.py --lista
local _, M = ...
M.OBJETOS_PRUEBA = [[
{partir(en_tramos(ids))}
]]
""")


def texto_otras(otras: dict) -> str:
    t = [CABEZA.format(titulo="de dónde sale lo que «fuentes» no dice (1.7.2, punto 29)"),
         "-- Cada dato: objeto, y tras los dos puntos, quién. Los lee M.OtrasFormas (Sabido.lua). Las letras:\n"]
    for k in ORDEN:
        t.append(f"--   {k}  {FORMAS[k][0]}\n")
    t.append("local _, M = ...\nM.OTRAS_FORMAS = {\n")
    for k in ORDEN:
        d = " ".join(f"{i}" + (":" + ",".join(map(str, q)) if q else "") for i, q in sorted(otras[k].items()))
        t.append(f"\t{k} = [[\n{partir(d)}\n]],\n")
    t.append("}\n")
    return "".join(t)


def escribir(p: Path, texto: str) -> bool:
    datos = texto.encode("utf-8")
    if p.exists() and p.read_bytes().replace(b"\r\n", b"\n") == datos:
        return False
    p.write_bytes(datos)
    return True


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--revisar", action="store_true")
    ap.add_argument("--lista", action="store_true")
    ap.add_argument("--dudosos", action="store_true")
    a = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    m = Mundo()
    prueba, reales = decidir(m)
    otras = otras_formas(m, prueba)
    sin = [i for i in m.catalogo if i not in m.fuentes and i not in prueba]
    algo = {i for k in ORDEN for i in otras[k]}
    if a.lista:
        for i, mo in prueba.items():
            print(f"{i}\t{m.nombre.get(i, '?')}\t{mo}")
        return 0
    if a.dudosos:
        print("== Suenan a prueba y se quedan ==")
        for i, (mo, q) in sorted(reales.items()):
            print(f"{i}\t{m.nombre.get(i, '?')}\t{mo}\t{'; '.join(q[:2])}")
        print("== No sabemos de dónde salen ==")
        for i in sin:
            if i not in algo:
                print(f"{i}\t{m.nombre.get(i, '?')}")
        return 0
    print(f"Catálogo: {len(m.catalogo)} objetos; con fuente: {len(m.fuentes)}.")
    print(f"De prueba: {len(prueba)} (de ellos, {sum(i in m.fuentes for i in prueba)} con una fuente que nadie da).")
    print(f"Suenan a prueba y son reales: {len(reales)}.")
    print(f"Reales sin fuente: {len(sin)}; con otra forma conocida: {len([i for i in sin if i in algo])}; "
          f"que de verdad no sabemos: {len([i for i in sin if i not in algo])}.")
    print("Otras formas: " + ", ".join(f"{k} {len(otras[k])}" for k in ORDEN))
    salidas = {DESTINO / "ObjetosPrueba.lua": texto_prueba(prueba), DESTINO / "OtrasFormas.lua": texto_otras(otras)}
    assert de_tramos(en_tramos(sorted(prueba))) == sorted(prueba)
    if a.revisar:
        mal = 0
        for p, t in salidas.items():
            if not p.exists() or p.read_bytes().replace(b"\r\n", b"\n") != t.encode("utf-8"):
                print(f"FALLA: {p.name} no está al día: python -I tools/objetos_prueba.py")
                mal += 1
        for i in prueba:
            if m.alguien_lo_da(i):
                print(f"FALLA: {i} está escondido y alguien lo da")
                mal += 1
        for i in list(A_MANO) + list(EXCEPCIONES):
            if i not in m.catalogo:
                print(f"FALLA: {i} está en la lista a mano y no en el catálogo")
                mal += 1
        print("OBJETOS DE PRUEBA: " + ("al día" if not mal else f"{mal} por arreglar"))
        return 1 if mal else 0
    for p, t in salidas.items():
        print(f"{'escrito' if escribir(p, t) else 'sin cambios'}: {p.name} ({len(t.encode('utf-8')) / 1024:.1f} KB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
