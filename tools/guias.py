"""Las guías de subir de nivel de Alfa (1-60, una cadena por raza), generadas desde
los datos propios (1.5.0, oleada 2: «guías propias»).

Uso:
  python -I tools/guias.py              genera src/Alfa_Guias (el catálogo) y los
                                        paquetes src/Alfa_Guias_<Facción>_<tramo>
  python -I tools/guias.py --revisar    revisa lo generado sin volver a generarlo
                                        (previas, niveles, máscaras, tamaños, caza, cruces y,
                                        1.5.7, rodeos grandes); lo usa tools/prueba.py
  python -I tools/guias.py --informe    genera y escribe el informe por raza
  python -I tools/guias.py --recta      (1.5.7) el informe sin los caminos de verdad, como la
                                        1.5.6, para comparar (no escribe nada)

Antes: `python -I tools/fuentes.py` y `python -I tools/datos.py` (fuentes/datos/alfa_datos.json).
1.5.7 (D1): con tools/guias_caminos.json (`.venv/Scripts/python -I tools/guias_caminos.py`, con
Senderos) el planificador elige y cuenta con el camino de verdad y con los barcos, zepelines y
el tranvía del mismo continente; sin él, la recta (las mismas guías de la 1.5.6).
Después: `python -I tools/legal.py --huellas` (los paquetes cambian) y `python -I tools/build.py`.

Lo que Alfa aprende de Forever (tools/aprende.py -> fuentes/datos/aprendido.json) entra solo:
datos.py lo suma a alfa_datos.json y este planificador lo usa como cualquier misión (las de
Forever, id >= 30000, salen así; 1.5.6: aunque Forever no diga a quién matar, con la zona
aprendida de su objetivo, `lugares_obj`). La Isla Zephras (mapa 2991, donde empieza el
Skyborne) ya está en CONTINENTES: lo aprendido de ella entra; mientras estés en la isla, la
guía no te saca de ahí (Alfa_Rutas/MotorPasos.lua, «isla»).

De dónde sale todo (docs/LEGAL.md, regla 3): solo números, lugares y relaciones de
VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0), ya con crédito en
Alfa_Datos: quién da y recibe cada misión, sus niveles, previas, grupos excluyentes,
máscaras de raza y clase, objetivos, dónde sale cada PNJ y objeto, la experiencia de
cada misión y de cada nivel, dónde empieza cada raza, los vuelos y los barcos de
Alfa_Viajes. Ningún texto de Blizzard (los nombres los da el juego al mostrar el
paso) y nada de las guías de Polestar ni de otro addon o sitio: el orden lo decide
el planificador de abajo, propio de Alfa.

Cómo se arma la ruta (un planificador que juega la ruta en su cabeza):
  - Cada raza empieza donde la pone el juego (playercreateinfo) con nivel 1.
  - Misión aceptable: de tu facción (máscara de raza, o el lado de quien la da y quien
    la recibe), sin clase (las de clase van aparte, opcionales y cercanas), ni de grupo,
    élite, mazmorra, banda, JcJ, repetible, con tiempo, de oficio, de fiesta ni la que
    solo se toma con otra activa; quien la da, la recibe y todos sus objetivos en el
    mismo continente y con lugar en la base; los PNJ que pide matar, normales (rango 0);
    sus previas como el servidor (datos.py: «antes» todas y de cada grupo «una de»,
    una); su nivel mínimo ya alcanzado y su nivel, a lo más 2 arriba del
    tuyo (1 antes del 10) y no gris (experiencia al 80 % o más).
  - Con eso, el vecino más cercano: de lo que hay a mano (entregar lo listo, hacer
    los objetivos de lo que llevas, aceptar lo que se puede en la zona) va primero lo
    que queda más cerca en tiempo de viaje (entregar pesa 0,7; aceptar lejos con el
    registro lleno de cosas cercanas pesa más). Al llegar a un punto se hace todo lo
    de ahí: lo que se entrega y lo que se acepta a 30 yd, los objetivos a 150 yd.
  - Si no queda nada a mano (a 4 min de viaje), el siguiente pueblo. Primero el
    continente, por tramo de nivel: te quedas en el tuyo mientras tenga qué hacer y
    cruzas tras BANDA niveles si lo de allá vale CRUCE_VALE veces lo de aquí; si aquí se
    acaba antes, lo de aquí un poco más arriba y lo que quedó atrás, luego cazar hasta
    CAZAR_ANTES niveles (salvo que allá haya VALE_CRUZAR niveles de experiencia). Luego,
    en ese continente, el grupo de misiones con más experiencia por tiempo (viaje +
    trabajo). Al llegar a un pueblo nuevo con posada y varias misiones, tu hogar.
  - Viajes: a pie (7 yd/s; 11,2 desde el 40 con montura), en grifo por los vuelos
    que ya aprendiste (al pasar cerca de un maestro de vuelo de tu lado, «habla con
    él»), en barco o zepelín de tu lado al cambiar de continente, y la piedra de
    hogar (cada hora de juego) si te regresa al pueblo donde vas.
  - Experiencia: la de cada misión con el castigo por diferencia de nivel, más la
    de los PNJ que pide matar y los que matas para soltar un objeto; todo al 90 %
    (margen). Si no queda ninguna misión para tu nivel, «Llega a nivel N» (cazar).
  - Se corta en guías de unos 10 niveles (en el primer cambio de zona tras el 10,
    20, 30, 40, 50) y van al paquete de su tramo (1 = 1-20, 2 = 20-40, 3 = 40-60).
Todo ordenado por número: la misma entrada da siempre la misma salida.
"""
from __future__ import annotations

import hashlib
import json
import math
import pathlib
import re
import shutil
import sqlite3
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import datos  # noqa: E402  (abrir / plantillas / filas de las bases)

DATOS = RAIZ / "fuentes" / "datos" / "alfa_datos.json"
SRC = RAIZ / "src"
VIAJES = SRC / "Alfa_Viajes"
CATALOGO = SRC / "Alfa_Guias"
RESUMEN = RAIZ / "tools" / "guias_resumen.json"
# 1.5.7 (D1): las caminatas de verdad entre los puntos de paso del plan, medidas con Senderos (el
# mapa a pie de la flecha) por tools/guias_caminos.py. Sin este archivo, la recta (las guías de la 1.5.6).
CAMINOS = RAIZ / "tools" / "guias_caminos.json"
ESQUEMA = 1

# (id de raza, clientFileString, facción, nombre corto del id). bit = 2^(id-1).
RAZAS = [
    (1, "Human", "A", "humano"), (3, "Dwarf", "A", "enano"), (7, "Gnome", "A", "gnomo"),
    (4, "NightElf", "A", "elfo"), (2, "Orc", "H", "orco"), (8, "Troll", "H", "trol"),
    (6, "Tauren", "H", "tauren"), (5, "Scourge", "H", "nomuerto"),
]
# Skyborne (raza de WoW Forever): no está en las bases. Su zona de inicio (mapa 2521)
# es de Forever; mientras Alfa no la aprenda, su ruta empieza en un pueblo de su
# facción y usa las misiones sin máscara o con la de toda su facción (el motor, Disponible
# y AD.Elegible dan esas por buenas para una raza que no es de las 8 clásicas: su número
# no está en las máscaras de las bases). Ver docs/notas-1.5.0/guias2.md.
SKYBORNE = [
    (None, "Skyborne", "A", "celeste", (0, -9465.6, 16.8)),     # Villadorada (Elwynn), la posada
    (None, "Skyborne", "H", "celeste", (1, -2366.7, -346.0)),   # Poblado Pezuña de Sangre (Mulgore), la posada
]
ALIANZA, HORDA = 77, 178  # máscaras de raza de cada facción (sin Skyborne)
FACCION_NOMBRE = {"A": "Alianza", "H": "Horda"}
LADO = {"A": 1, "H": 2}

# Zonas (AreaTable, el «ZoneOrSort» de las misiones) -> uiMapID del juego. Constantes
# del cliente; los valles de inicio van a su zona.
AREA_MAPA = {
    1: 1426, 132: 1426, 3: 1418, 4: 1419, 8: 1435, 10: 1431, 11: 1437, 12: 1429, 9: 1429, 28: 1422,
    33: 1434, 36: 1416, 38: 1432, 40: 1436, 41: 1430, 44: 1433, 45: 1417, 46: 1428, 47: 1425,
    51: 1427, 85: 1420, 154: 1420, 130: 1421, 139: 1423, 267: 1424, 1497: 1458, 1519: 1453, 1537: 1455,
    14: 1411, 363: 1411, 15: 1445, 16: 1447, 17: 1413, 141: 1438, 188: 1438, 148: 1439, 215: 1412,
    220: 1412, 331: 1440, 357: 1444, 361: 1448, 400: 1441, 405: 1443, 406: 1442, 440: 1446, 490: 1449,
    493: 1450, 618: 1452, 1377: 1451, 1637: 1454, 1638: 1456, 1657: 1457,
}
# 1.5.6 (F3): y la Isla Zephras (2991), donde empieza el Skyborne (sus misiones salen de lo aprendido)
CONTINENTES = (0, 1, 2991)

# Lo que no entra en una ruta para ir solo (Type de quest_template).
TIPOS_FUERA = {1, 21, 41, 62, 81, 82, 83, 85}  # (1 «de grupo» entra si no pide nada de élite)
REPETIBLE, EVENTO = 1, 2  # SpecialFlags

MAX_REGISTRO = 18          # (el juego deja 20: dos de holgura)
MARGEN = 0.9               # la experiencia que el planificador cree que ganas
A_PIE, MONTADO, GRIFO = 7.0, 11.2, 30.0  # yd/s
LOCAL_S = 240              # «a mano»: hasta 4 min de viaje (en recta, sin tools/guias_caminos.json)
# 1.5.7 (D1, la variante prudente): con los caminos de verdad, «a mano» es la misma distancia de
# antes (240 s en recta x 1,41 de camino); con 240 s de camino la Alianza dejaba las Tierras de la
# Peste para cazar en Silithus y la caza pasaba del 40 % (docs/notas-1.5.7/analisis-guias.md, H4)
LOCAL_S_CAMINOS = 340
TOPE_RODEOS = 12           # caminatas por ruta con camino >= 2 veces la recta y 3+ min de más (--revisar)
TOPE_SIN_PASO = 0.05       # puntos de la ruta sin punto de paso de los caminos (--revisar)
CRUCE_S = 1800             # lo que pesa cambiar de continente al elegir (no al contar el tiempo)
CRUCE_VALE = 1.5           # cuánto más debe valer lo del otro continente (todo su tramo)
ARRIBA = 3                 # desde el 20: misiones hasta 3 niveles arriba (naranjas)
GRIS_MIN = 0.6             # y hasta las que dan el 60 % de su experiencia (7 niveles abajo)
ESTIRAR = 1                # niveles de más (antes de cruzar o cazar)
CAZAR_ANTES = 2            # niveles que se cazan antes de cruzar dentro del tramo
GRIS_ESTIRADO = 0.4        # y las que quedaron atrás hasta el 40 % de su experiencia
VALE_CRUZAR = 1.5          # niveles de experiencia que hacen cruzar antes de tiempo
BANDA = 12                 # niveles mínimos entre dos cruces (salvo que aquí no quede nada)
REGION_YD = 1500           # lo que sigue alrededor de un pueblo
JUNTOS_YD, OBJETIVO_YD = 30, 150
PIEDRA_S = 3600
POR_MUERTE_S, POR_CHARLA_S = 25, 10
CORTES = (10, 20, 30, 40, 50)
TRAMO = lambda n: 1 if n < 20 else (2 if n < 40 else 3)  # noqa: E731
ARCHIVO_TOPE = 60 * 1024   # bytes por archivo de un paquete
PAQUETE_TOPE = 200 * 1024
CATALOGO_TOPE = 8 * 1024
GRIND_TOPE = 0.35          # parte de la experiencia que puede salir de cazar (prueba_150_jugador)
TOPE_CAZA_PLAN = 0.40      # lo mismo con la cuenta del planificador (al 90 %: --revisar)
TOPE_CRUCES = 14           # cambios de continente por ruta (barcos y zepelines; los dos lados)
# 1.5.6 (G3): la primera hora en la tierra de tu raza
INICIO_YD = 2500           # hasta el nivel 10, nada a más de esto de donde empieza tu raza
INICIO_HASTA = 10
LOTE_N, LOTE_YD, LOTE_PESO = 3, 400, 2.5  # ir lejos solo si allá hay 3 cosas (o el registro va lleno)
# 1.5.6 (G6): criaturas de más nivel que el tuyo
PELIGRO = 3                # una misión cuyas criaturas pasan de tu nivel + esto espera a que subas
PELIGRO_COSTO = 0.15       # y cada nivel de diferencia (arriba del tuyo) cuesta 15 % más por criatura
# 1.5.6 (G5): dónde cazar cuando no queda misión para tu nivel
CAZA_CELDA = 200           # yd: la rejilla de criaturas
CAZA_YD = (3000, 6000, 15000)  # se busca primero cerca, luego más lejos (y en el continente, si no hay)
CAZA_MIN = 8               # criaturas de tu nivel en el grupo, al menos
CIUDADES = {1453, 1454, 1455, 1456, 1457, 1458}  # (las capitales no dan nombre a una guía)


# ---------------------------------------------------------------------------
# Datos
# ---------------------------------------------------------------------------
def leer_lua_viajes(nombre: str) -> list:
    """Las líneas de un archivo de Alfa_Viajes: [(id, [campos])]."""
    p = VIAJES / nombre
    if not p.exists():
        return []
    t = p.read_text(encoding="utf-8")
    out = []
    for bloque in re.findall(r"\[\[(.*?)\]\]", t, re.S):
        for linea in bloque.splitlines():
            if "\t" in linea:
                i, resto = linea.split("\t", 1)
                if i.strip().lstrip("-").isdigit():
                    out.append((int(i), resto.split(";")))
    return out


class Mundo:
    def __init__(self, caminos=True):
        if not DATOS.exists():
            raise SystemExit("falta fuentes/datos/alfa_datos.json: corre tools/fuentes.py y tools/datos.py")
        d = json.loads(DATOS.read_text(encoding="utf-8"))
        self.q = {int(k): v for k, v in d["misiones"].items()}
        self.pnj = {int(k): [tuple(p) for p in v] for k, v in d["pnj"].items()}
        self.om = {int(k): [tuple(p) for p in v] for k, v in d["objetos_mundo"].items()}
        self.info = {int(k): v for k, v in d["pnj_info"].items()}
        self.obj = {int(k): v for k, v in d["objetos"].items()}
        self.fiesta = {int(k) for k in d.get("pnj_fiesta", {})} | {-int(k) for k in d.get("obj_fiesta", {})}
        # objetos que da una misión (al aceptarla o de premio): los pide otra de la cadena
        self.dado = {i for m in self.q.values() for i in list(m.get("entrega_obj") or []) + list((m.get("recompensas") or [])[::2])}
        self.extra = {}
        self.disparadores = defaultdict(list)
        self.xp_nivel = {}
        self.inicio = {}
        # 1.5.6 (G1): lo que solo existe durante un suceso del calendario (la Invasión de la
        # Plaga, los regalos del Festival de Invierno, el esfuerzo de guerra de AQ...): los PNJ y
        # objetos del mundo (>0 / <0) que solo APARECEN en uno, y las misiones que el suceso
        # trae (game_event_quest). datos.py solo marca «de fiesta» los que tienen número de
        # fiesta (holiday > 0); estos no: se miran aquí, en las bases.
        self.suceso, self.q_suceso = set(), set()
        self._sql()
        self._sucesos()
        self.nodos = {}
        for i, c in leer_lua_viajes("Nodos.lua"):
            self.nodos[i] = (int(c[0]), float(c[1]), float(c[2]), int(c[3]))
        self.vuelos = defaultdict(dict)
        for i, c in leer_lua_viajes("Vuelos.lua"):
            v = c[0].split(",")
            for j in range(0, len(v) - 1, 2):
                if v[j] and v[j + 1]:
                    self.vuelos[i][int(v[j])] = float(v[j + 1])
        self.transportes = []
        for i, c in leer_lua_viajes("Transportes.lua"):
            # 1.5.5: un barco que Forever reemplazó viaja oculto (13.º campo = la ronda que lo
            # reemplaza) hasta que alguien lo ve correr: las guías no cuentan con él.
            if len(c) >= 13 and str(c[12]).strip():
                continue
            if len(c) >= 5 and int(c[0]) in (1, 2):
                a = [float(x) for x in c[3].split(",")]
                b = [float(x) for x in c[4].split(",")]
                self.transportes.append((i, int(c[2]), int(c[1]), (int(a[0]), a[1], a[2]), (int(b[0]), b[1], b[2])))
        # 1.5.7 (D1): las caminatas de verdad (None: la recta, como hasta la 1.5.6)
        self.caminos = Caminos.cargar(CAMINOS) if caminos else None
        self._etiquetas()

    def _sql(self):
        for base in ("cmangos", "vmangos"):  # VMaNGOS manda: va al final y pisa
            c = datos.abrir(base)
            if not c:
                continue
            for q, r in datos.plantillas(c, "quest_template").items():
                self.extra[q] = (int(r.get("type") or 0), int(r.get("specialflags") or 0),
                                 int(r.get("suggestedplayers") or 0), int(r.get("questflags") or 0))
            hay = {x[0] for x in c.execute("select name from sqlite_master")}
            if "areatrigger_involvedrelation" in hay and "areatrigger_template" in hay:
                pos = {}
                for r in datos.filas(c, "areatrigger_template"):
                    pos[r["id"]] = (int(r["map_id"]), round(r["x"], 1), round(r["y"], 1), max(5, int(r.get("radius") or 5)))
                d = defaultdict(list)
                for r in datos.filas(c, "areatrigger_involvedrelation"):
                    p = pos.get(r["id"])
                    if p:
                        d[r["quest"]].append(p)
                if d:
                    self.disparadores = d
            if "player_xp_for_level" in hay:
                for r in datos.filas(c, "player_xp_for_level"):
                    self.xp_nivel[int(r["lvl"])] = int(r["xp_for_next_level"])
            if "playercreateinfo" in hay:
                for r in datos.filas(c, "playercreateinfo"):
                    self.inicio.setdefault(int(r["race"]), (int(r["map"]), round(r["position_x"], 1), round(r["position_y"], 1)))
            c.close()
        if not self.xp_nivel:
            raise SystemExit("las bases no traen player_xp_for_level")

    def _sucesos(self):
        """1.5.6 (G1): los PNJ y objetos del mundo que solo aparecen durante un suceso que no
        está casi siempre prendido, y las misiones de un suceso. Un suceso «casi siempre»
        (la noche, el día: prendido la mitad del tiempo o más, sin fiesta ni apagado) no
        cuenta. VMaNGOS manda (sus sucesos fuera de la 1.12, como el esfuerzo de guerra de
        AQ de la 1.9, no existen: también cuentan); lo que VMaNGOS no tenga, de CMaNGOS."""
        ya = set()
        for base in ("vmangos", "cmangos"):
            c = datos.abrir(base)
            if not c:
                continue
            hay = {x[0] for x in c.execute("select name from sqlite_master")}
            if "game_event" not in hay:
                c.close()
                continue
            cols = datos.columnas(c, "game_event")
            raros = set()
            for r in c.execute("select * from game_event"):
                r = {k.lower(): r[k] for k in r.keys()}
                occ, largo = int(r.get("occurence") or 0), int(r.get("length") or 0)
                casi_siempre = occ > 0 and largo / occ >= 0.5 and occ < 5 * 525600
                if (int(r.get("holiday") or 0) > 0 or int(r.get("disabled") or 0) or int(r.get("hardcoded") or 0)
                        or not casi_siempre):
                    raros.add(int(r["entry"]))
                elif "patch_max" in cols and not (int(r.get("patch_min") or 0) <= datos.PATCH <= int(r.get("patch_max") or 10)):
                    raros.add(int(r["entry"]))
            for tabla, signo, spawn in (("game_event_creature", 1, "creature"), ("game_event_gameobject", -1, "gameobject")):
                if tabla not in hay or spawn not in hay:
                    continue
                en_suceso = {r["guid"] for r in c.execute(f"select guid, event from {tabla}") if (r["event"] or 0) in raros}
                scols = datos.columnas(c, spawn)
                ids = [k for k in ("id", "id2", "id3", "id4", "id5") if k in scols]
                total, de_suceso = defaultdict(int), defaultdict(int)
                for r in datos.filas(c, spawn):
                    for k in ids:
                        e = r.get(k) or 0
                        if e > 0:
                            total[e] += 1
                            if r["guid"] in en_suceso:
                                de_suceso[e] += 1
                for e, n in total.items():
                    ref = signo * e
                    if ref in ya:
                        continue
                    ya.add(ref)
                    if de_suceso.get(e) == n:
                        self.suceso.add(ref)
            if "game_event_quest" in hay:
                for r in c.execute("select quest, event from game_event_quest"):
                    if (r["event"] or 0) > 0:
                        self.q_suceso.add(int(r["quest"]))
            c.close()

    # -- lugares -----------------------------------------------------------
    def puntos(self, ref) -> list:
        """Los puntos de un PNJ (>0) u objeto del mundo (<0) en los continentes."""
        l = self.pnj.get(ref, []) if ref > 0 else self.om.get(-ref, [])
        return sorted({p for p in l if p[0] in CONTINENTES})

    def lado(self, npc) -> int:
        i = self.info.get(npc)
        return int(i[7] or 0) if i and len(i) > 7 else 0

    def rango(self, npc) -> int:
        i = self.info.get(npc)
        return int(i[0] or 0) if i else 0

    def nivel_pnj(self, npc) -> float:
        i = self.info.get(npc)
        return (int(i[1] or 1) + int(i[2] or 1)) / 2 if i else 1

    def banderas(self, npc) -> int:
        i = self.info.get(npc)
        return int(i[3] or 0) if i else 0

    # -- dónde cazar (1.5.6, G5) -----------------------------------------------
    def _rejilla_caza(self):
        """Las criaturas normales que se cazan (rango 0, sin banderas de servicio, de ningún
        lado, no alimañas ni de un suceso) por celdas de CAZA_CELDA yd."""
        if getattr(self, "_caza", None) is not None:
            return self._caza
        rej = defaultdict(list)
        for npc, pts in self.pnj.items():
            i = self.info.get(npc)
            if not i or int(i[0] or 0) != 0 or int(i[3] or 0) != 0 or npc in self.suceso:
                continue
            if len(i) > 7 and int(i[7] or 0) != 0:
                continue
            if len(i) > 8 and int(i[8] or 0) == 8:
                continue
            lo, hi = int(i[1] or 0), int(i[2] or 0)
            if lo < 1:
                continue
            for c, x, y in pts:
                if c in CONTINENTES:
                    rej[(c, int(x // CAZA_CELDA), int(y // CAZA_CELDA))].append((x, y, lo, hi))
        self._caza = rej
        return rej

    def lugar_caza(self, pos, L):
        """-> (c, x, y, radio, (nivel bajo, nivel alto)) del grupo más denso de criaturas de tu
        nivel (de L-1 a L+2) cerca de pos, o None."""
        rej = self._rejilla_caza()
        c, x0, y0 = pos
        gx0, gy0 = int(x0 // CAZA_CELDA), int(y0 // CAZA_CELDA)
        for alcance in CAZA_YD:
            r = alcance // CAZA_CELDA + 1
            mejor = None
            for i in range(gx0 - r, gx0 + r + 1):
                for j in range(gy0 - r, gy0 + r + 1):
                    if not rej.get((c, i, j)):
                        continue
                    pts = [p for a in (-1, 0, 1) for b in (-1, 0, 1) for p in rej.get((c, i + a, j + b), ())
                           if p[2] <= L + 2 and p[3] >= L - 1]
                    if len(pts) < CAZA_MIN:
                        continue
                    cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
                    d = math.hypot(cx - x0, cy - y0)
                    if d > alcance:
                        continue
                    s = len(pts) / (1 + d / 1000)
                    if mejor is None or s > mejor[0] + 1e-9:
                        rad = sorted(math.hypot(p[0] - cx, p[1] - cy) for p in pts)[len(pts) // 2]
                        mejor = (s, (c, round(cx, 1), round(cy, 1), int(max(40, min(250, rad))),
                                     (min(p[2] for p in pts), max(p[3] for p in pts))))
            if mejor:
                return mejor[1]
        return None

    # -- zonas: el mapa de un punto, por las misiones de los PNJ de alrededor --
    def _etiquetas(self):
        """Cada PNJ que da o recibe misiones vota por la zona de esas misiones
        (ZoneOrSort); un punto es de la zona con más votos cerca."""
        votos = defaultdict(lambda: defaultdict(int))  # (c, x, y) -> mapa -> votos
        for q, m in sorted(self.q.items()):
            mapa = AREA_MAPA.get(m.get("area") or 0)
            if not mapa:
                continue
            for ref in sorted(set(list(m.get("inicio") or []) + list(m.get("fin") or []))):
                for p in self.puntos(ref):
                    votos[p][mapa] += 1
        self.rejilla = defaultdict(list)
        for (c, x, y), v in sorted(votos.items()):
            self.rejilla[(c, int(x // 250), int(y // 250))].append((x, y, dict(v)))
        self._zonas = {}

    def zona(self, p) -> int | None:
        if p in self._zonas:
            return self._zonas[p]
        c, x, y = p
        gx, gy = int(x // 250), int(y // 250)
        cuenta = defaultdict(float)
        for r in range(0, 5):
            for i in range(gx - r, gx + r + 1):
                for j in range(gy - r, gy + r + 1):
                    if max(abs(i - gx), abs(j - gy)) != r:
                        continue
                    for px, py, v in self.rejilla.get((c, i, j), ()):
                        d = math.hypot(px - x, py - y)
                        if d <= 400:
                            for mapa, n in v.items():
                                cuenta[mapa] += n / (1 + d / 100)
            if sum(cuenta.values()) >= 4 and r >= 1:
                break
        z = max(sorted(cuenta), key=lambda k: cuenta[k]) if cuenta else None
        self._zonas[p] = z
        return z


def dist(a, b) -> float:
    if a[0] != b[0]:
        return 1e9
    return math.hypot(a[1] - b[1], a[2] - b[2])


def cerca_de(pts, ref):
    return min(pts, key=lambda p: (dist(p, ref), p))


def centro(pts, ref, radio=200):
    """El grupo de puntos más cercano a ref: su centro (redondeado)."""
    p0 = cerca_de(pts, ref)
    junto = [p for p in pts if dist(p, p0) <= radio]
    return (p0[0], round(sum(p[1] for p in junto) / len(junto), 1), round(sum(p[2] for p in junto) / len(junto), 1))


# ---------------------------------------------------------------------------
# 1.5.7 (D1): caminar de verdad. Hasta la 1.5.6 cada viaje se medía en recta y la flecha
# camina 1,41-1,47 veces eso (montañas, riscos, islas): las guías decían 148-154 h de 1 a 60
# y eran 161-171 h, y mandaban de Menethil a las afueras de Forjaz «por encima» de la montaña.
# ---------------------------------------------------------------------------
class Caminos:
    """Los segundos a pie de verdad entre dos puntos de un continente, de la red de puntos de
    paso que midió tools/guias_caminos.py con Senderos (el mapa a pie de la flecha), más los
    barcos, zepelines y el tranvía que van y vienen en el MISMO continente y los portales de
    afuera (Darnassus): la flecha los toma (motor/Alfa/Viaje/Ruta.lua), así que el plan también.
    Python puro: el punto de paso más cercano a cada punto (a PEGAR yd o menos) y Dijkstra por
    la red desde el de salida (guardado). Caminando, nunca menos que la recta."""
    PEGAR = 500          # yd: lo más lejos que puede estar un punto de su punto de paso
    CERCA = 250          # yd: más cerca, la recta x FACTOR_CERCA
    FACTOR_CERCA = 1.05
    FACTOR_SIN = 1.45    # sin punto de paso o sin camino: la recta x esto (la media medida en la 1.5.7)
    AJUSTE = 0.94        # la red sale ~6 % más larga que Senderos (la suma de sus tramos no es recta)
    ESPERA = 0.5         # (como la flecha: esperar la nave es medio período...)
    VIAJE = 0.33         # (...y el viaje, un tercio, si nadie lo midió)
    PORTAL = 5           # s: la pantalla de carga

    def __init__(self, datos, transportes=(), portales=()):
        self.hubs = {int(c): [tuple(h) for h in v] for c, v in datos["hubs"].items()}
        self.vec = {c: [[] for _ in hs] for c, hs in self.hubs.items()}
        for c, lados in datos["lados"].items():
            v = self.vec.get(int(c))
            for i, j, yd in lados if v is not None else ():
                v[i].append((j, yd))
                v[j].append((i, yd))
        self.vec = {c: [sorted(x) for x in v] for c, v in self.vec.items()}
        self.rej = defaultdict(list)
        for c, hs in self.hubs.items():
            for i, (x, y) in enumerate(hs):
                self.rej[(c, int(x // self.PEGAR), int(y // self.PEGAR))].append(i)
        self._hub = {}
        self._dij = {}
        # saltos: (c, i) -> [(j, segundos, lados, yardas a pie hasta y desde los muelles)]
        self.saltos = defaultdict(list)
        for c, a, b, s_ab, s_ba, lados in transportes:
            self._saltar(c, a, b, s_ab, lados)
            if s_ba is not None:
                self._saltar(c, b, a, s_ba, lados)
        for c, a, b, s in portales:
            self._saltar(c, a, b, s, (1, 2))
        self.consultas = self.busquedas = 0

    def _saltar(self, c, a, b, seg, lados):
        ha, hb = self.hub((c, a[0], a[1])), self.hub((c, b[0], b[1]))
        if ha and hb and ha[1] != hb[1]:
            self.saltos[(c, ha[1])].append((hb[1], seg, tuple(lados), ha[0] + hb[0]))

    @classmethod
    def cargar(cls, archivo):
        """-> Caminos | None (sin el archivo: la recta)."""
        archivo = pathlib.Path(archivo)
        if not archivo.exists():
            return None
        d = json.loads(archivo.read_text(encoding="utf-8"))
        transportes, portales = [], []
        hay = {int(c) for c in d["hubs"]}
        for _i, c in leer_lua_viajes("Transportes.lua"):
            # tipo;periodo;faccion;a;b[;viaje[;vuelta;ronda[;za;zb;areaA;areaB;oculto]]] (tools/viajes.py)
            if len(c) < 5 or int(c[0]) not in (1, 2, 3):
                continue
            if len(c) >= 13 and str(c[12]).strip():
                continue  # (oculto: Forever lo reemplazó; las guías no cuentan con él)
            a = [float(x) for x in c[3].split(",")]
            b = [float(x) for x in c[4].split(",")]
            if int(a[0]) != int(b[0]) or int(a[0]) not in hay:
                continue  # (los que cambian de continente son un paso «B»: Jugador._barco)
            periodo = int(c[1]) / 1000
            viaje = float(c[5]) if len(c) > 5 and c[5] else None
            vuelta = float(c[6]) if len(c) > 7 and c[6] and c[7] else None
            ida = periodo * cls.ESPERA + (viaje or periodo * cls.VIAJE)
            regreso = periodo * cls.ESPERA + (vuelta or viaje or periodo * cls.VIAJE)
            lados = (1, 2) if int(c[2]) == 3 else (int(c[2]),)
            transportes.append((int(a[0]), (a[1], a[2]), (b[1], b[2]), ida, regreso, lados))
        for _i, c in leer_lua_viajes("Portales.lua"):
            a = [float(x) for x in c[0].split(",")]
            b = [float(x) for x in c[1].split(",")]
            if int(a[0]) == int(b[0]) and int(a[0]) in hay:
                portales.append((int(a[0]), (a[1], a[2]), (b[1], b[2]), cls.PORTAL))
        return cls(d, transportes, portales)

    def hub(self, p):
        """-> (yardas, índice) del punto de paso más cercano a p (a PEGAR yd o menos) | None."""
        if p in self._hub:
            return self._hub[p]
        c, x, y = p[0], p[1], p[2]
        gx, gy = int(x // self.PEGAR), int(y // self.PEGAR)
        mejor = None
        for a in (gx - 1, gx, gx + 1):
            for b in (gy - 1, gy, gy + 1):
                for i in self.rej.get((c, a, b), ()):
                    hx, hy = self.hubs[c][i]
                    d = math.hypot(hx - x, hy - y)
                    if d <= self.PEGAR and (mejor is None or (d, i) < mejor):
                        mejor = (d, i)
        self._hub[p] = mejor
        return mejor

    def _dijkstra(self, c, i, vel, lado):
        """Segundos desde el punto de paso i a cada otro (y si el mejor camino toma una nave)."""
        k = (c, i, vel, lado)
        if k in self._dij:
            return self._dij[k]
        import heapq
        self.busquedas += 1
        v = self.vec.get(c) or []
        por_s = self.AJUSTE / vel
        g = {i: (0.0, False)}
        cola = [(0.0, i)]
        while cola:
            d, u = heapq.heappop(cola)
            if d > g[u][0]:
                continue
            nave = g[u][1]
            for w, yd in v[u]:
                nd = d + yd * por_s
                if w not in g or nd < g[w][0]:
                    g[w] = (nd, nave)
                    heapq.heappush(cola, (nd, w))
            for w, seg, lados, yd in self.saltos.get((c, u), ()):
                if lado not in lados:
                    continue
                nd = d + seg + yd * por_s
                if w not in g or nd < g[w][0]:
                    g[w] = (nd, True)
                    heapq.heappush(cola, (nd, w))
        self._dij[k] = g
        return g

    def segundos(self, a, b, vel, lado):
        """Segundos a pie de verdad de a a b (mismo continente) a vel yd/s, con las naves del
        continente que toma tu facción (lado 1/2) | None si son de otro continente."""
        self.consultas += 1
        if a[0] != b[0]:
            return None
        d = math.hypot(a[1] - b[1], a[2] - b[2])
        if d <= self.CERCA:
            return d * self.FACTOR_CERCA / vel
        if a[0] not in self.hubs:
            return d * self.FACTOR_SIN / vel
        ha, hb = self.hub(a), self.hub(b)
        if not ha or not hb:
            return d * self.FACTOR_SIN / vel
        if ha[1] == hb[1]:
            return d * self.FACTOR_CERCA / vel
        r = self._dijkstra(a[0], ha[1], vel, lado).get(hb[1])
        if r is None:
            return d * self.FACTOR_SIN / vel
        s = r[0] + (ha[0] + hb[0]) * self.AJUSTE / vel
        # (caminando, nunca menos que la recta; en barco o tranvía, sí)
        return s if r[1] else max(d / vel, s)


# ---------------------------------------------------------------------------
# Experiencia (fórmulas clásicas; la tabla de niveles es de las bases)
# ---------------------------------------------------------------------------
def factor_mision(L, nivel) -> float:
    d = L - (nivel or L)
    if d <= 5:
        return 1.0
    return {6: 0.8, 7: 0.6, 8: 0.4, 9: 0.2}.get(d, 0.1)


def gris(L) -> int:
    if L <= 5:
        return 0
    if L <= 39:
        return L - L // 10 - 5
    if L <= 59:
        return L - L // 5 - 1
    return L - 9


def diferencia_cero(L) -> int:
    for tope, zd in ((7, 5), (9, 6), (11, 7), (15, 8), (19, 9), (29, 11), (39, 12), (44, 13), (49, 14), (54, 15), (59, 16)):
        if L <= tope:
            return zd
    return 17


def xp_muerte(L, M) -> float:
    M = round(M)
    if M >= L:
        return (L * 5 + 45) * (1 + 0.05 * min(M - L, 4))
    if M <= gris(L):
        return 0.0
    return (L * 5 + 45) * (1 - (L - M) / diferencia_cero(L))


# ---------------------------------------------------------------------------
# Qué misiones sirven y dónde está cada cosa
# ---------------------------------------------------------------------------
class Mision:
    __slots__ = ("sin_flecha", "id", "m", "nivel", "min", "dador", "pdador", "receptor", "preceptor", "objetivos", "partes",
                 "muertes", "xp", "evento", "zona", "zonas_obj", "nivel_obj")


FOREVER_Q = 30000  # las misiones propias de Forever (no están en las bases: las aprende Alfa en el juego)


def lugar_aprendido(m, k):
    """1.5.6 (F1): el lugar aprendido del objetivo k de una misión (la marca del juego):
    misiones[q].zonas = { "<k>": [[c, x, y], ...] } (tools/aprende.py; "0" vale para todos) o
    misiones[q].lugares_obj = [[c, x, y, r], ...] (uno por objetivo; uno solo vale para todos).
    -> (c, x, y, r) | None"""
    z = m.get("zonas")
    if isinstance(z, dict) and z:
        # (tools/aprende.py, equipo forever: «zonas» = { "<k>": [[c, x, y], ...] }; "0" = la zona
        # donde el mapa del juego pone sus objetivos, vale para todos): el centro de esos puntos
        pts = z.get(str(k)) or z.get(k) or z.get("0") or z.get(0)
        pts = [p for p in pts or () if isinstance(p, (list, tuple)) and len(p) >= 3]
        if pts:
            c0 = int(pts[0][0])
            pts = [p for p in pts if int(p[0]) == c0]
            cx, cy = sum(float(p[1]) for p in pts) / len(pts), sum(float(p[2]) for p in pts) / len(pts)
            r = max(math.hypot(float(p[1]) - cx, float(p[2]) - cy) for p in pts)
            return (c0, round(cx, 1), round(cy, 1), int(max(60, min(150, r + 30)))) if c0 in CONTINENTES else None
    v = m.get("lugares_obj")
    if isinstance(v, dict):
        v = v.get(str(k)) or v.get(k)
        v = [v] if v else None
    if not isinstance(v, list) or not v:
        return None
    p = v[k - 1] if len(v) >= k else v[0]
    if not (isinstance(p, (list, tuple)) and len(p) >= 3):
        return None
    try:
        c, x, y = int(p[0]), round(float(p[1]), 1), round(float(p[2]), 1)
        r = int(p[3]) if len(p) > 3 and p[3] else 60
    except (TypeError, ValueError):
        return None
    if c not in CONTINENTES:
        return None
    return (c, x, y, max(15, min(150, r)))


class Plan:
    """Lo que un personaje (raza, facción) puede hacer, con sus lugares."""

    def __init__(self, mundo: Mundo, raza_id, raza, faccion, inicio=None):
        self.w = mundo
        self.raza_id, self.raza, self.faccion = raza_id, raza, faccion
        self.bit = 2 ** (raza_id - 1) if raza_id else None
        self.inicio = inicio or mundo.inicio[raza_id]
        self.lado = LADO[faccion]
        self.misiones = {}
        self.fuera = defaultdict(int)
        self.clase = {}  # misiones de clase cercanas (opcionales)
        for q in sorted(mundo.q):
            r = self._armar(q)
            if isinstance(r, Mision):
                if r.m.get("clases"):
                    self.clase[q] = r
                else:
                    self.misiones[q] = r
            else:
                self.fuera[r] += 1
        # 1.5.6 (G1): fuera las que no dan experiencia y no abren otra de la ruta (las entregas
        # del esfuerzo de guerra de AQ, «trae 20 barras…»): se repite hasta que no quede ninguna
        while True:
            abre = set()
            for mi in list(self.misiones.values()) + list(self.clase.values()):
                m = mi.m
                for a in list(m.get("antes") or ()) + [b for g in m.get("antes_una") or () for b in g] + list(m.get("activa_antes") or ()):
                    abre.add(abs(a))
            # (las de Forever aprendidas no traen su experiencia: se quedan)
            sin = [q for q, mi in self.misiones.items() if mi.xp <= 0 and q not in abre and q < FOREVER_Q]
            if not sin:
                break
            for q in sin:
                del self.misiones[q]
                self.fuera["sin experiencia y no abre otra"] += 1
        # exclusivas (ExclusiveGroup > 0): hecha una, fuera las otras
        self.grupo = defaultdict(list)
        for q, mi in self.misiones.items():
            g = mi.m.get("exclusiva") or 0
            if g > 0:
                self.grupo[g].append(q)

    def _fuentes(self, item, c, n=1):
        """De dónde sale un objeto en el continente c (None: cualquiera): (puntos, (nivel, muertes) | None)."""
        w = self.w
        f = w.obj.get(item) or {}
        ok = lambda p: p[0] == c if c is not None else True  # noqa: E731
        caen = [(npc, pct) for npc, pct in f.get("pnj", []) if w.rango(npc) == 0 and pct >= 5 and npc not in w.suceso
                and any(ok(p) for p in w.puntos(npc))]
        objs = [go for go, pct in f.get("obj", []) if -go not in w.suceso and any(ok(p) for p in w.puntos(-go))]
        vende = [v for v in f.get("vende", []) if v not in w.suceso and self._de_mi_lado(v) and any(ok(p) for p in w.puntos(v))]
        if caen:
            mejor = max(pct for _, pct in caen)
            usados = [npc for npc, pct in caen if pct >= mejor * 0.5]
            pts = [p for npc in usados for p in w.puntos(npc) if ok(p)]
            nv = sum(w.nivel_pnj(npc) for npc in usados) / len(usados)
            return sorted(set(pts)), (nv, min(5 * n, math.ceil(n / (mejor / 100))))
        if objs:
            return sorted({p for go in objs for p in w.puntos(-go) if ok(p)}), None
        if vende:
            return sorted({p for v in vende for p in w.puntos(v) if ok(p)}), None
        return None

    def _forever_sin_lugar(self, mi, m, k, c) -> bool:
        """1.5.6 (F1): un objetivo de una misión de Forever (aprendida en el juego) del que
        no se sabe a quién matar ni de dónde sale lo que pide: con el lugar de su objetivo
        aprendido (la marca del juego: misiones[q].lugares_obj = [[c, x, y, r], ...], uno por
        objetivo en su orden, yardas del mundo; uno solo vale para todos), la flecha va ahí;
        sin él, «Completa…» sin lugar propio (en el juego, la marca de tu registro). -> True"""
        lug = lugar_aprendido(m, k)
        if lug and lug[0] == c:
            mi.objetivos.append((k, [lug[:3]]))
            mi.zonas_obj[k] = lug
        else:
            mi.sin_flecha = True
        return True

    def _dado_en_cadena(self, q, item) -> bool:
        """¿El objeto lo da (al aceptarla o de premio) una misión de la cadena de q (sus previas,
        hasta el principio) o una que se lleva a la vez? 1.5.6 (G7): si lo da otra cadena, esta
        misión no tiene cómo hacerse."""
        w = self.w
        cadena, pila = set(), [q]
        while pila:
            x = pila.pop()
            mx = w.q.get(x) or {}
            for a in list(mx.get("antes") or ()) + [b for g in mx.get("antes_una") or () for b in g] + list(mx.get("activa_antes") or ()):
                a = abs(a)
                if a not in cadena:
                    cadena.add(a)
                    pila.append(a)
        for x in cadena:
            mx = w.q.get(x) or {}
            if item in (mx.get("entrega_obj") or ()) or item in (mx.get("recompensas") or [])[::2]:
                return True
        return False

    def _de_mi_lado(self, ref) -> bool:
        if ref < 0:
            return True
        lado = self.w.lado(ref)
        return lado in (0, self.lado)

    def _armar(self, q):
        w, m = self.w, self.w.q[q]
        razas = m.get("razas") or 0
        if self.bit is None:
            # Skyborne: las de toda su facción (como las lee el motor para una raza nueva)
            fm = ALIANZA if self.faccion == "A" else HORDA
            if razas and razas & fm != fm:
                return "raza (Skyborne: solo las de toda su facción)"
        elif razas and not razas & self.bit:
            return "raza"
        tipo, especial, jugadores, _ = w.extra.get(q, (0, 0, 0, 0))
        # «de grupo» (Type 1) entra si todo lo que pide es de PNJ normales y objetos con
        # fuente normal (lo revisan los objetivos de abajo) y no es un suceso o escolta
        de_grupo = tipo == 1
        if (tipo in TIPOS_FUERA and not de_grupo) or jugadores > 1:
            return "de grupo, mazmorra, banda o JcJ"
        if de_grupo and not (m.get("objetivos") or []):
            return "de grupo, mazmorra, banda o JcJ"
        if especial & REPETIBLE:
            return "repetible"
        if m.get("limite") or m.get("oficio"):
            return "con tiempo o de oficio"
        if q in w.q_suceso:
            return "de un suceso del calendario"
        if not m.get("fin") or not (m.get("inicio") or m.get("con_objeto")):
            return "sin quien la dé o la reciba"
        nivel = m.get("nivel") or 0
        if nivel <= 0 or nivel > 60:
            return "nivel"
        mi = Mision()
        mi.id, mi.m, mi.nivel, mi.min = q, m, nivel, max(1, m.get("min") or 1)
        mi.sin_flecha = False
        mi.zonas_obj = {}
        dadores = [(ref, p) for ref in m.get("inicio") or () if ref not in w.fiesta and ref not in w.suceso
                   and self._de_mi_lado(ref) for p in w.puntos(ref)]
        if not dadores and m.get("inicio") and all(ref in w.suceso for ref in m["inicio"]):
            return "de un suceso del calendario"
        if not dadores and not m.get("inicio"):
            # la empieza un objeto que suelta un PNJ (o sale de un cofre): «dador» 0 = el objeto
            pts = self._fuentes(m["con_objeto"][0], None)
            if pts:
                dadores = [(0, p) for p in pts[0]]
        if not dadores:
            return "quien la da no es de tu lado o no tiene lugar"
        if not razas and all(ref > 0 and w.lado(ref) == 0 for ref, _ in dadores):
            # sin máscara ni lado: de los dos (Bahía del Botín...); vale
            pass
        mi.dador, mi.pdador = min(dadores, key=lambda r: (dist(r[1], self.inicio) if r[1][0] == self.inicio[0] else 1e8, r))
        c = mi.pdador[0]
        receptores = [(ref, p) for ref in m["fin"] if ref not in w.fiesta and ref not in w.suceso
                      and self._de_mi_lado(ref) for p in w.puntos(ref)]
        if not receptores:
            if all(ref in w.suceso for ref in m["fin"]):
                return "de un suceso del calendario"
            return "se entrega con otro lado o sin lugar"
        # objetivos
        lst = m.get("objetivos") or []
        mi.objetivos, mi.muertes = [], []
        entrega = set(m.get("entrega_obj") or [])
        k = 0
        for i in range(0, len(lst) - 2, 3):
            t, ref, n = lst[i], lst[i + 1], max(1, lst[i + 2] or 1)
            k += 1
            if t == 1:
                if ref in w.suceso:
                    return "de un suceso del calendario"
                if ref <= 0 or not w.puntos(ref):
                    # 1.5.6 (F1): una misión de Forever aprendida en el juego: Forever no dice
                    # a quién hay que matar (id 0). Con la zona de su objetivo aprendida (la marca
                    # del juego), ahí va la flecha; sin ella, «Completa…» sin lugar propio: en el
                    # juego la flecha sale de la marca de tu registro (P.DelJuego).
                    if q >= FOREVER_Q and self._forever_sin_lugar(mi, m, k, c):
                        continue
                    return "objetivo sin lugar"
                if w.rango(ref) != 0:
                    return "élite o raro"
                pts = [p for p in w.puntos(ref) if p[0] == c]
                if not pts:
                    return "objetivo sin lugar"
                mi.objetivos.append((k, pts))
                mi.muertes.append((k, w.nivel_pnj(ref), n))
            elif t == 2:
                if ref in entrega:
                    continue
                r = self._fuentes(ref, c, n) if ref > 0 else None
                if not r:
                    if q >= FOREVER_Q and self._forever_sin_lugar(mi, m, k, c):
                        continue
                    if ref in w.dado and self._dado_en_cadena(q, ref):
                        continue  # (lo da otra misión de la cadena: no tiene lugar propio)
                    if not (w.obj.get(ref) or {}).get("pnj") and not (w.obj.get(ref) or {}).get("obj") and not (w.obj.get(ref) or {}).get("vende"):
                        # (sale de un hechizo o de un guion: usar un objeto en algún lugar; la
                        # flecha no sabe dónde, la misión lo dice) -> sin lugar propio, a propósito
                        mi.sin_flecha = True
                        continue
                    # 1.5.6 (G7): antes un objeto que da otra misión (de otra cadena) dejaba la
                    # misión sin «hacer»: la guía pedía entregarla sin decir cómo (1126, 1261, 3506)
                    return "objeto sin fuente"
                pts, muertes = r
                if muertes:
                    mi.muertes.append((k, muertes[0], muertes[1]))
                mi.objetivos.append((k, pts))
            elif t == 3:
                if -ref in w.suceso:
                    return "de un suceso del calendario"
                pts = [p for p in w.puntos(-ref) if p[0] == c] if ref > 0 else []
                if not pts:
                    if q >= FOREVER_Q and self._forever_sin_lugar(mi, m, k, c):
                        continue
                    return "objeto del mundo sin lugar"
                mi.objetivos.append((k, pts))
        mi.evento = None
        if not mi.objetivos and especial & EVENTO:
            disp = [p for p in w.disparadores.get(q, []) if p[0] == c]
            if disp:
                p = cerca_de([(x[0], x[1], x[2]) for x in disp], mi.pdador)
                r = next(x[3] for x in disp if (x[0], x[1], x[2]) == p)
                mi.evento = (p[0], p[1], p[2], min(40, r))
                mi.objetivos.append((1, [p]))
            else:
                # (una escolta o una charla: empieza con quien la da; la flecha va ahí)
                mi.evento = (mi.pdador[0], mi.pdador[1], mi.pdador[2], 30)
                mi.objetivos.append((1, [mi.pdador]))
        # un punto por objetivo: el grupo más cercano a quien la da
        mi.partes = [(k, centro(pts, mi.pdador)) for k, pts in mi.objetivos]
        if any(dist(p, mi.pdador) > 6000 for _, p in mi.partes):
            return "objetivos muy lejos"
        base = mi.partes[-1][1] if mi.partes else mi.pdador
        mi.receptor, mi.preceptor = min(receptores, key=lambda r: (dist(r[1], base), r))
        mi.xp = int(m.get("xp") or 0)
        mi.zona = w.zona(mi.pdador)
        return mi


# ---------------------------------------------------------------------------
# El planificador
# ---------------------------------------------------------------------------
class Jugador:
    def __init__(self, plan: Plan):
        self.p = plan
        self.w = plan.w
        self.L, self.X = 1, 0.0
        self.pos = plan.inicio
        self.t = 0.0
        self.hechas, self.registro = set(), {}  # q -> partes que faltan
        self.excluidas = set()
        self.nodos = set()
        self.hogar = None  # (npc, punto)
        self.piedra_t = -1e9
        # nivel hasta el que no se cambia de continente; 1.5.6 (G3): también el primer cruce
        # espera BANDA niveles (antes 0: el enano cruzaba a Teldrassil al nivel 5)
        self.compromiso = 1 + BANDA
        self._lote = (None, ())
        self.estirar = False  # en el tramo, lo de este continente hasta ESTIRAR niveles más arriba
        self.cazado = 0      # niveles cazados desde el último cruce (para no cruzar)
        self.acciones = []
        self.xp_mision = self.xp_muertes = self.xp_caza = 0.0
        self.viaje_yd = 0.0
        # 1.5.7 (D1): con los caminos de verdad (tools/guias_caminos.json) se elige y se cuenta
        # con ellos; «a mano» pasa a segundos de camino de verdad
        self.cam = plan.w.caminos
        self.local_s = LOCAL_S_CAMINOS if self.cam else LOCAL_S
        self.viaje_s = 0.0
        self.piernas = []  # (a, b, yd/s): cada caminata (para el informe: los rodeos)

    # -- tiempo de viaje --------------------------------------------------
    def a_pie(self):
        return MONTADO if self.L >= 40 else A_PIE

    def pie_s(self, a, b) -> float:
        """Segundos a pie de a a b (mismo continente). 1.5.7 (D1): por donde se camina de verdad
        (y en el barco, zepelín o tranvía del continente, si tu facción lo toma y sale antes); sin
        tools/guias_caminos.json, la recta como hasta la 1.5.6."""
        v = self.a_pie()
        if self.cam:
            s = self.cam.segundos(a, b, v, self.p.lado)
            if s is not None:
                return s
        return dist(a, b) / v

    def _vuelo(self, a, b):
        """Tiempo por grifo entre puntos del mismo continente con los nodos que conoces."""
        if not self.nodos:
            return None
        propios = [n for n in self.nodos if self.w.nodos[n][0] == a[0]]
        if len(propios) < 2:
            return None
        cerca_a = sorted(propios, key=lambda n: dist(self.w.nodos[n][:3], a))[:3]
        cerca_b = sorted(propios, key=lambda n: dist(self.w.nodos[n][:3], b))[:3]
        mejor = None
        for na in cerca_a:
            costos = self._dijkstra(na)
            for nb in cerca_b:
                if nb == na or nb not in costos:
                    continue
                if self.cam:
                    t = self.pie_s(a, self.w.nodos[na][:3]) + self.pie_s(self.w.nodos[nb][:3], b) + costos[nb] / GRIFO + 30
                else:
                    t = (dist(self.w.nodos[na][:3], a) + dist(self.w.nodos[nb][:3], b)) / self.a_pie() + costos[nb] / GRIFO + 30
                if mejor is None or t < mejor[0]:
                    mejor = (t, na, nb)
        return mejor

    def _dijkstra(self, n0):
        import heapq
        hecho, cola = {}, [(0.0, n0)]
        while cola:
            c, n = heapq.heappop(cola)
            if n in hecho:
                continue
            hecho[n] = c
            for m, yd in sorted(self.w.vuelos.get(n, {}).items()):
                if m in self.nodos and m not in hecho:
                    heapq.heappush(cola, (c + yd, m))
        return hecho

    def _barco(self, a, b):
        mejor = None
        for t, lado, _tipo, x, y in self.w.transportes:
            if lado not in (3, self.p.lado):
                continue
            for e1, e2 in ((x, y), (y, x)):
                if e1[0] == a[0] and e2[0] == b[0] and e1[0] != e2[0]:
                    if self.cam:
                        tt = self.pie_s(a, e1) + 240 + self.pie_s(e2, b)
                    else:
                        tt = dist(a, e1) / self.a_pie() + 240 + dist(e2, b) / self.a_pie()
                    if mejor is None or tt < mejor[0]:
                        mejor = (tt, t, e2, e1)
        return mejor

    def _cosas_cerca(self, b) -> int:
        """Cuántas cosas por hacer (entregar, objetivos, aceptar) hay a LOTE_YD de b; la lista se
        arma una vez por estado del jugador (no por cada punto que se mira)."""
        clave = (len(self.acciones), len(self.registro), self.L, self.estirar)
        if self._lote[0] != clave:
            self._lote = (clave, [p for _, _, _, p in self.tareas() + self.aceptables()])
        return sum(1 for p in self._lote[1] if p[0] == b[0] and dist(p, b) <= LOTE_YD)

    def costo(self, a, b) -> float:
        """El tiempo para ELEGIR a dónde ir (no para contarlo). 1.5.6 (G3, «lote»): ir lejos (más
        de LOCAL_S) por menos de LOTE_N cosas pesa LOTE_PESO veces, salvo con el registro casi
        lleno; así no se cruza el mapa por una misión."""
        t = self.tiempo(a, b)
        if t > self.local_s and len(self.registro) < MAX_REGISTRO - 2 and self._cosas_cerca(b) < LOTE_N:
            t *= LOTE_PESO
        return t

    def tiempo(self, a, b) -> float:
        if a[0] == b[0]:
            t = self.pie_s(a, b)
            v = self._vuelo(a, b) if t > 150 else None
            return min(t, v[0]) if v else t
        bb = self._barco(a, b)
        # (cambiar de continente cuesta más que el barco: lo que dejas a medias y el
        # regreso; así no va y viene)
        return bb[0] + CRUCE_S if bb else 1e7

    def ir(self, b, para_paso=True):
        """Viaja a b y anota los pasos de viaje que hagan falta (barco, grifo, piedra)."""
        a = self.pos
        if a == b:
            return
        t0 = self.t
        if self.hogar and self.t - self.piedra_t >= PIEDRA_S and dist(self.hogar[1], b) < 400:
            directo = self.tiempo(a, b)
            if directo > 300:
                self.accion("P", 0)
                self.piedra_t = self.t
                self.t += 15
                a = self.pos = self.hogar[1]
        if a[0] != b[0]:
            bb = self._barco(a, b)
            if bb:
                self.viaje_yd += dist(a, bb[3])
                self.piernas.append((a, bb[3], self.a_pie()))
                self.accion("B", bb[1], lugar=bb[2], por=getattr(self, "_por", None))
                self.t += bb[0] - self.pie_s(bb[2], b)
                a = self.pos = bb[2]
                self.aprender_cerca()
        t = self.pie_s(a, b)
        v = self._vuelo(a, b) if t > 150 else None
        if v and v[0] < t * 0.8:
            self.viaje_yd += dist(a, self.w.nodos[v[1]][:3])
            self.piernas.append((a, self.w.nodos[v[1]][:3], self.a_pie()))
            self.accion("V", v[2])
            self.t += v[0] - self.pie_s(self.w.nodos[v[2]][:3], b)
            a = self.pos = self.w.nodos[v[2]][:3]
            t = self.pie_s(a, b)
        self.viaje_yd += dist(a, b)
        self.piernas.append((a, b, self.a_pie()))
        self.t += t
        self.viaje_s += self.t - t0
        self.pos = b
        self.aprender_cerca()

    def aprender_cerca(self):
        for n, (c, x, y, lado) in sorted(self.w.nodos.items()):
            if n in self.nodos or lado not in (3, self.p.lado) or c != self.pos[0]:
                continue
            if dist((c, x, y), self.pos) <= 300:
                fm = None
                for npc in sorted(self.w.pnj):
                    if self.w.banderas(npc) & 8 and self._lado_ok(npc):
                        for p in self.w.puntos(npc):
                            if dist(p, (c, x, y)) <= 40:
                                fm = (npc, p)
                                break
                    if fm:
                        break
                if fm:
                    self.accion("I", 0, lugar=fm[1], ref=fm[0])
                    self.viaje_yd += dist(self.pos, fm[1])
                    self.pos = fm[1]
                self.nodos.add(n)

    def _lado_ok(self, npc):
        return self.w.lado(npc) in (0, self.p.lado)

    # -- experiencia --------------------------------------------------------
    def ganar(self, xp, de="mision"):
        xp *= MARGEN
        if de == "mision":
            self.xp_mision += xp
        elif de == "muertes":
            self.xp_muertes += xp
        else:
            self.xp_caza += xp
        self.X += xp
        while self.L < 60 and self.X >= self.w.xp_nivel[self.L]:
            self.X -= self.w.xp_nivel[self.L]
            self.L += 1
            self.subio()

    def subio(self):
        if self.L % 2 == 0 and self.L >= 4 and self._entrenadores_cerca() >= 3:
            self.accion("T", 0, opcional=True)

    def _entrenadores_cerca(self):
        if not hasattr(self.p, "_entrenadores"):
            l = []
            for npc in sorted(self.w.pnj):
                i = self.w.info.get(npc)
                if i and int(i[3] or 0) & 16 and i[4] == 0 and self._lado_ok(npc):
                    l += self.w.puntos(npc)
            self.p._entrenadores = l
        return sum(1 for p in self.p._entrenadores if dist(p, self.pos) <= 400)

    # -- misiones -----------------------------------------------------------
    def disponible(self, mi: Mision) -> bool:
        q = mi.id
        if q in self.hechas or q in self.registro or q in self.excluidas:
            return False
        if mi.min > self.L:
            return False
        arriba = 1 if self.L < 10 else (2 if self.L < 20 else ARRIBA)
        gris_min = GRIS_MIN
        if self.L < INICIO_HASTA and dist(mi.pdador, self.p.inicio) > INICIO_YD:
            # 1.5.6 (G3): la primera hora en la tierra de tu raza (el orco no camina a Mulgore al 4)
            return False
        if self.estirar and self.L >= INICIO_HASTA and mi.pdador[0] == self.pos[0]:
            # (en el tramo y sin nada más aquí: un poco más arriba y lo que quedó atrás)
            arriba += ESTIRAR
            gris_min = GRIS_ESTIRADO
        if mi.nivel > self.L + arriba or factor_mision(self.L, mi.nivel) < gris_min:
            return False
        if mi.muertes and max(nv for _, nv, _ in mi.muertes) > self.L + PELIGRO:
            # 1.5.6 (G6): lo que hay que matar es de 4+ niveles arriba: espera a que subas
            return False
        m = mi.m
        for a in m.get("antes") or ():
            if a not in self.hechas:
                return False
        for g in m.get("antes_una") or ():
            if not any(a in self.hechas for a in g):
                return False
        activa = m.get("activa_antes") or ()
        if activa and not any(a in self.registro for a in activa):
            return False
        return True

    def lista(self, q) -> bool:
        return q in self.registro and not self.registro[q]

    def accion(self, tipo, num, **k):
        k.update(tipo=tipo, num=num, nivel=self.L, pos=k.get("lugar") or self.pos, t=self.t)
        self.acciones.append(k)

    def llegar(self):
        """Al llegar a un punto: lo que se entrega y se acepta ahí (y lo que se abre)."""
        while True:
            hizo = False
            for q in sorted(self.registro):
                mi = self.p.misiones[q]
                if self.lista(q) and dist(mi.preceptor, self.pos) <= JUNTOS_YD:
                    self.entregar(mi)
                    hizo = True
            if len(self.registro) < MAX_REGISTRO:
                for q, mi in sorted(self.p.misiones.items()):
                    if dist(mi.pdador, self.pos) <= JUNTOS_YD and self.disponible(mi):
                        self.aceptar(mi)
                        hizo = True
                        if len(self.registro) >= MAX_REGISTRO:
                            break
            if not hizo:
                return

    def aceptar(self, mi):
        self.registro[mi.id] = {k for k, _ in mi.partes}
        self.t += POR_CHARLA_S
        self.accion("A", mi.id, ref=mi.dador, lugar=mi.pdador)
        if mi.sin_flecha:
            # (lo que pide sale de usar algo donde la misión dice: «Completa…» opcional, sin flecha)
            self.accion("H", 0, hechos=[(mi.id, None)], opcional=True)
        g = mi.m.get("exclusiva") or 0
        if g > 0:
            for otra in self.p.grupo[g]:
                if otra != mi.id:
                    self.excluidas.add(otra)
        if not mi.partes:
            pass

    def entregar(self, mi):
        del self.registro[mi.id]
        self.hechas.add(mi.id)
        self.t += POR_CHARLA_S
        self.accion("E", mi.id, ref=mi.receptor, lugar=mi.preceptor)
        self.ganar(mi.xp * factor_mision(self.L, mi.nivel))

    def hacer_aqui(self):
        """Los objetivos a 150 yd de aquí, de todo lo que llevas."""
        hechos = []
        for q in sorted(self.registro):
            mi = self.p.misiones[q]
            faltan = self.registro[q]
            if not faltan:
                continue
            aqui = {k for k, p in mi.partes if k in faltan and dist(p, self.pos) <= OBJETIVO_YD}
            if not aqui:
                continue
            todas = aqui == faltan and len(faltan) == len(mi.partes)
            faltan -= aqui
            hechos.append((q, None if todas else sorted(aqui)))
            # la experiencia de matar lo que pide (o lo que suelta lo que pide)
            for k, nv, n in mi.muertes:
                if k in aqui:
                    self.ganar(n * xp_muerte(self.L, nv), "muertes")
                    self.t += n * POR_MUERTE_S * (1 + PELIGRO_COSTO * max(0.0, nv - self.L))
        if hechos:
            self.accion("H", 0, hechos=hechos)
        return bool(hechos)

    def tareas(self):
        out = []
        for q in sorted(self.registro):
            mi = self.p.misiones[q]
            if not self.registro[q]:
                out.append((0.7, "E", q, mi.preceptor))
            else:
                for k, p in mi.partes:
                    if k in self.registro[q]:
                        out.append((1.0, "H", q, p))
        return out

    def aceptables(self, radio_s=None):
        out = []
        if len(self.registro) >= MAX_REGISTRO:
            return out
        for q, mi in self.p.misiones.items():
            if mi.pdador[0] == self.pos[0] and self.disponible(mi):
                out.append((1.0, "A", q, mi.pdador))
        return out

    def valor(self, mi) -> float:
        xp = mi.xp * factor_mision(self.L, mi.nivel) + sum(n * xp_muerte(self.L, nv) for _, nv, n in mi.muertes)
        return xp

    def pueblo(self):
        """El siguiente grupo de misiones. Primero el continente (por tramo de nivel: te
        quedas en el tuyo mientras tenga qué hacer, y cruzas solo si el otro vale
        CRUCE_VALE veces más y ya pasaron BANDA niveles desde el último cruce); luego, en
        ese continente, el pueblo con más experiencia por tiempo."""
        disp = [mi for q, mi in sorted(self.p.misiones.items()) if self.disponible(mi)]
        if not disp:
            return None
        pendientes = [(self.p.misiones[q], p) for _, _, q, p in self.tareas()]
        total = defaultdict(float)
        for mi in disp:
            total[mi.pdador[0]] += self.valor(mi)
        for mi, p in pendientes:
            total[p[0]] += 0.5 * mi.xp
        aqui = self.pos[0]
        otros = sorted((v, c) for c, v in total.items() if c != aqui)
        cont = aqui
        if not any(mi.pdador[0] == aqui for mi in disp) and self.L < self.compromiso and not self.estirar:
            # (acabas de llegar: antes de volver a cruzar, lo de aquí un poco más arriba)
            self.estirar = True
            return self.pueblo()
        if not any(mi.pdador[0] == aqui for mi in disp):
            # (acabas de llegar: mejor cazar un nivel aquí que volver a cruzar... salvo que
            # allá haya de verdad qué hacer: VALE_CRUZAR niveles de experiencia)
            allá = otros[-1][0] if otros else 0
            if (self.L < self.compromiso and self.cazado < CAZAR_ANTES
                    and allá < VALE_CRUZAR * self.w.xp_nivel[self.L]):
                return "cazar"
            cont = otros[-1][1] if otros else aqui
        elif otros and self.L >= self.compromiso and otros[-1][0] > CRUCE_VALE * total[aqui]:
            cont = otros[-1][1]
        mejor = None
        for mi in disp:
            if mi.pdador[0] != cont:
                continue
            juntas = [o for o in disp if dist(o.pdador, mi.pdador) <= 400]
            region = [o for o in disp if 400 < dist(o.pdador, mi.pdador) <= REGION_YD]
            # lo del pueblo, la mitad de lo de la región (lo que sigue después) y lo que
            # llevas en el registro y se hace por ahí
            valor = (sum(self.valor(o) for o in juntas) + 0.5 * sum(self.valor(o) for o in region)
                     + 0.5 * sum(o.xp for o, p in pendientes if dist(p, mi.pdador) <= REGION_YD))
            costo = self.costo(self.pos, mi.pdador) + 90 * len(juntas) + 45 * len(region) + 300
            s = valor / costo
            if mejor is None or s > mejor[0] + 1e-9:
                mejor = (s, mi)
        if mejor and mejor[1].pdador[0] != aqui:
            self.compromiso = self.L + BANDA
            self.cazado = 0
            self.estirar = False
        return mejor[1] if mejor else None

    def cazar(self):
        """Nada para tu nivel: a cazar hasta el siguiente. 1.5.6 (G5): en el grupo de criaturas
        normales de tu nivel más denso cerca de donde estás (el paso lleva su lugar y la flecha
        va ahí); sin uno cerca, como antes (sin lugar)."""
        objetivo = self.L + 1
        lugar = self.w.lugar_caza(self.pos, self.L)
        if lugar:
            self.ir(lugar[:3])
        falta = self.w.xp_nivel[self.L] - self.X
        por = xp_muerte(self.L, self.L) * MARGEN
        dur = falta / max(1, por) * 30
        self.t += dur
        if lugar:
            self.accion("S", objetivo, lugar=lugar[:3], radio=lugar[3], niveles=lugar[4], dur=dur)
        else:
            self.accion("S", objetivo, dur=dur)
        self.ganar(falta / MARGEN + 1, "caza")

    def jugar(self):
        self.accion("Z", 0)
        self.llegar()
        vueltas = 0
        while self.L < 60 and vueltas < 20000:
            vueltas += 1
            ts = self.tareas() + self.aceptables()
            cercanas = []
            for peso, tipo, q, p in ts:
                tt = self.costo(self.pos, p)
                if tt <= self.local_s or tipo != "A":
                    cercanas.append((tt * peso, tipo != "E", q, tipo, p, tt))
            locales = [c for c in cercanas if c[5] <= self.local_s]
            # lo que llevas y queda en este continente (lo de otro se entrega al ir allá)
            aca = [c for c in cercanas if c[4][0] == self.pos[0]]
            self._por = "local"
            if locales:
                _, _, q, tipo, p, _ = min(locales)
            elif aca and len(self.registro) >= MAX_REGISTRO // 2:
                _, _, q, tipo, p, _ = min(aca)
            else:
                mi = self.pueblo()
                self._por = "pueblo"
                if mi is None and self._cazar_antes_de_volver():
                    mi = "cazar"
                if mi == "cazar":
                    self.cazado += 1
                    self.cazar()
                    continue
                if mi is None:
                    self._por = "nada"
                    if cercanas:
                        _, _, q, tipo, p, _ = min(cercanas)
                    else:
                        self.cazar()
                        continue
                else:
                    # ¿lo que llevas queda de camino? si no, al pueblo nuevo
                    if aca and min(aca)[5] <= self.costo(self.pos, mi.pdador) + 120:
                        _, _, q, tipo, p, _ = min(aca)
                    else:
                        self.ir(mi.pdador)
                        self.fijar_hogar()
                        self.llegar()
                        self.hacer_aqui()
                        continue
            self.ir(p)
            self.llegar()
            if not self.hacer_aqui() and tipo == "H":
                # (el punto de la parte quedó a más de 150 yd del grupo: se hace igual)
                mi = self.p.misiones[q]
                k = next(k for k, pp in mi.partes if pp == p and k in self.registro[q])
                self.registro[q].discard(k)
                self.accion("H", 0, hechos=[(q, [k] if len(mi.partes) > 1 else None)])
            self.llegar()
        return self

    def _cazar_antes_de_volver(self) -> bool:
        """1.5.7 (D1): no queda nada que aceptar para tu nivel en ningún lado y todo lo que llevas
        se hace o se entrega en el otro continente: antes de volver a cruzar por eso, caza aquí
        (hasta CAZAR_ANTES niveles, como al llegar), que al subir se abre lo de aquí. Con los
        caminos de verdad el elfo cruzaba 13 veces (4 de ida y vuelta por una entrega; tope del
        jugador de prueba_150_jugador: 14 con la piedra); así, 9. Sin caminos, como la 1.5.6."""
        if not self.cam or self.cazado >= CAZAR_ANTES:
            return False
        ts = self.tareas()
        return bool(ts) and all(p[0] != self.pos[0] for _, _, _, p in ts)

    def fijar_hogar(self):
        """En un pueblo nuevo con posada y varias misiones: tu hogar."""
        if self.hogar and dist(self.hogar[1], self.pos) < 600:
            return
        disp = [mi for mi in self.p.misiones.values() if self.disponible(mi) and dist(mi.pdador, self.pos) <= 400]
        if len(disp) < 4:
            return
        mejor = None
        for npc in sorted(self.w.pnj):
            if self.w.banderas(npc) & 128 and self._lado_ok(npc):
                for p in self.w.puntos(npc):
                    d = dist(p, self.pos)
                    if d <= 300 and (mejor is None or d < mejor[0]):
                        mejor = (d, npc, p)
        if mejor:
            self.ir(mejor[2])
            self.accion("P", 1, ref=mejor[1], lugar=mejor[2])
            self.hogar = (mejor[1], mejor[2])


# ---------------------------------------------------------------------------
# Las misiones de clase (opcionales, cerca de donde pasa la ruta)
# ---------------------------------------------------------------------------
def con_clase(j: Jugador) -> list:
    """Mete, opcionales, las misiones de clase que empiezan, se hacen y se entregan
    a 400 yd de un punto por donde pasa la ruta, a su nivel. -> acciones."""
    plan, acc = j.p, j.acciones
    puestas, hechas_antes = set(), set()
    out = []
    for a in acc:
        out.append(a)
        if a["tipo"] == "E":
            hechas_antes.add(a["num"])
        if a["tipo"] not in ("A", "E"):
            continue
        L = a["nivel"]
        for q, mi in sorted(plan.clase.items()):
            if q in puestas or not (mi.min <= L <= mi.nivel + 2):
                continue
            if dist(mi.pdador, a["pos"]) > 60:
                continue
            if any(dist(p, mi.pdador) > 400 for _, p in mi.partes) or dist(mi.preceptor, mi.pdador) > 400:
                continue
            m = mi.m
            if any(x not in hechas_antes and x not in puestas for x in m.get("antes") or ()):
                continue
            if any(not any(x in hechas_antes or x in puestas for x in g) for g in m.get("antes_una") or ()):
                continue
            puestas.add(q)
            k = m["clases"]
            ta = a.get("t", 0)
            out.append(dict(tipo="A", num=q, ref=mi.dador, lugar=mi.pdador, nivel=L, pos=mi.pdador, clases=k, opcional=True, t=ta))
            if mi.partes:
                out.append(dict(tipo="H", num=0, hechos=[(q, None)], nivel=L, pos=mi.partes[0][1], clases=k, opcional=True, t=ta))
            out.append(dict(tipo="E", num=q, ref=mi.receptor, lugar=mi.preceptor, nivel=L, pos=mi.preceptor, clases=k, opcional=True, t=ta))
    return out


# ---------------------------------------------------------------------------
# A texto (docs/notas-1.5.0/formato-guias.md)
# ---------------------------------------------------------------------------
def lugar_txt(p, r=None):
    s = f"={p[0]},{round(p[1])},{round(p[2])}"
    return s + (f",{r}" if r else "")


def mods(a, plan):
    s = ""
    if a.get("clases"):
        s += f"k{a['clases']}"
    if a.get("opcional"):
        s += "?"
    return s


def tokens(a, plan: Plan) -> list:
    t = a["tipo"]
    if t == "A":
        mi = plan.misiones.get(a["num"]) or plan.clase.get(a["num"])
        r = (mi.m.get("razas") or 0) if mi else 0
        rr = f"r{r}" if r and r not in (ALIANZA, HORDA, 255) else ""
        quien = f"@{a['ref']}" if a.get("ref") else ""  # (0: la empieza un objeto; el motor lo busca)
        return [f"A{a['num']}{quien}{rr}{mods(a, plan)}"]
    if t == "E":
        return [f"E{a['num']}@{a['ref']}{mods(a, plan)}"]
    if t == "H":
        out = []
        for q, partes in a["hechos"]:
            mi = plan.misiones.get(q) or plan.clase.get(q)
            s = f"H{q}"
            if partes:
                s += "." + ",".join(str(k) for k in partes)
            if mi and mi.evento:
                s += lugar_txt(mi.evento[:3], mi.evento[3])
            elif mi and mi.zonas_obj:
                # 1.5.6 (F1): la zona aprendida del objetivo de una misión de Forever
                ks = list(partes) if partes else sorted(mi.zonas_obj)
                z = mi.zonas_obj.get(ks[0])
                if z and len({mi.zonas_obj.get(x) for x in ks}) == 1:
                    s += lugar_txt(z[:3], z[3])
            out.append(s + mods(a, plan))
        return out
    if t == "I":
        return [f"I{lugar_txt(a['lugar'], 10)}@{a['ref']}"]
    if t == "V":
        return [f"V{a['num']}"]
    if t == "B":
        return [f"B{a['num']}{lugar_txt(a['lugar'])}"]
    if t == "P":
        return [f"P1@{a['ref']}"] if a["num"] == 1 else ["P0"]
    if t == "T":
        return ["T0?"]
    if t == "S":
        # 1.5.6 (G5): «v» = los niveles de las criaturas de ahí; «=» = dónde cazar
        if a.get("lugar"):
            lo, hi = a["niveles"]
            return [f"S{a['num']}v{lo},{hi}{lugar_txt(a['lugar'], a['radio'])}"]
        return [f"S{a['num']}"]
    return []


def lineas(acciones, plan: Plan, w: Mundo) -> list:
    """[(zona, nivel, línea, t, caza)] juntando lo del mismo lugar en una línea. 1.5.6 (G4): t =
    el segundo del plan en que termina el paso; caza = los segundos de cazar que trae."""
    out = []
    grupo, gpos, gtipo = [], None, None
    def cerrar():
        nonlocal grupo
        if grupo:
            out.append((grupo[0][0], grupo[0][1], " ".join(tok for g in grupo for tok in g[2]),
                        max(g[5] for g in grupo), sum(g[6] for g in grupo)))
        grupo = []
    for a in acciones:
        if a["tipo"] == "Z":
            continue
        toks = tokens(a, plan)
        if not toks:
            continue
        clase = "AE" if a["tipo"] in ("A", "E") else a["tipo"]
        z = w.zona(a["pos"]) if a["pos"] and a["pos"][0] in CONTINENTES else None
        junto = (grupo and clase == gtipo and clase in ("AE", "H") and gpos and dist(gpos, a["pos"]) <= (JUNTOS_YD if clase == "AE" else OBJETIVO_YD)
                 and len(grupo) < 6 and not (a["tipo"] == "A" and gtipo == "AE" and any(g[3] == "A" and g[4] == a["num"] for g in grupo)))
        if not junto:
            cerrar()
            gpos, gtipo = a["pos"], clase
        grupo.append((z, a["nivel"], toks, a["tipo"], a["num"], a.get("t") or 0.0, a.get("dur") or 0.0))
    cerrar()
    return out


def partir(filas, raza_corto, fac) -> list:
    """Guías de ~10 niveles: corta en el primer cambio de zona tras cada corte."""
    guias, actual, cortes = [], [], list(CORTES)
    zona_ant = None
    t_ant = 0.0
    for z, nivel, l, t_fin, caza in filas:
        if cortes and nivel >= cortes[0] and actual and (z != zona_ant or nivel >= cortes[0] + 2):
            guias.append(actual)
            actual = []
            while cortes and nivel >= cortes[0]:
                cortes.pop(0)
            zona_ant = None
        if z != zona_ant and z:
            actual.append(("Z", z, nivel))
            zona_ant = z
        # 1.5.6 (G4): los segundos que el plan le da a este paso (viaje incluido) y de caza
        actual.append(("paso", nivel, l, max(0.0, t_fin - t_ant), caza))
        t_ant = max(t_ant, t_fin)
    if actual:
        guias.append(actual)
    out = []
    for n, g in enumerate(guias, 1):
        pasos = [x for x in g if x[0] == "paso"]
        if not pasos:
            continue
        desde, hasta = pasos[0][1], pasos[-1][1]
        zonas = defaultdict(int)
        zc = None
        for x in g:
            if x[0] == "Z":
                zc = x[1]
            else:
                zonas[zc] += 1
        zona = max(sorted(k for k in zonas if k), key=lambda k: zonas[k], default=None)
        # 1.5.6 (G3): el nombre es la zona del primer tercio (sin capitales): la guía del enano
        # ya no se titula por lo que hace al final («Teldrassil · 1-10»)
        tercio, zc, n_pasos = defaultdict(int), None, 0
        for x in g:
            if x[0] == "Z":
                zc = x[1]
            else:
                n_pasos += 1
                if n_pasos <= max(1, len(pasos) // 3) and zc and zc not in CIUDADES:
                    tercio[zc] += 1
        if tercio:
            zona = max(sorted(tercio), key=lambda k: tercio[k])
        segundos = [round(x[3]) for x in pasos]
        texto = []
        for x in g:
            if x[0] == "Z":
                texto.append(f"Z{x[1]} {x[2]}")
            else:
                texto.append(x[2])
        out.append({"id": f"{fac.lower()}/{raza_corto}/{n}", "desde": desde, "hasta": max(desde + 1, hasta if hasta < 60 else 60),
                    "zona": zona, "texto": "\n".join(texto), "pasos": len(pasos), "segundos": segundos,
                    "minutos": round(sum(segundos) / 60), "caza": round(sum(x[4] for x in pasos) / 60)})
    for i, g in enumerate(out):
        g["siguiente"] = out[i + 1]["id"] if i + 1 < len(out) else None
        g["tramo"] = TRAMO(g["desde"])
    if out:
        out[-1]["hasta"] = 60
    return out


# ---------------------------------------------------------------------------
# Generar
# ---------------------------------------------------------------------------
def rutas(w: Mundo, solo=None) -> list:
    """-> [{raza, faccion, corto, jugador, plan, guias}]"""
    out = []
    lista = [(rid, r, f, c, None) for rid, r, f, c in RAZAS] + list(SKYBORNE)
    for rid, raza, fac, corto, inicio in lista:
        if solo and corto not in solo:
            continue
        plan = Plan(w, rid, raza, fac, inicio)
        j = Jugador(plan).jugar()
        acc = con_clase(j)
        filas = lineas(acc, plan, w)
        out.append({"raza": raza, "faccion": fac, "corto": corto, "jugador": j, "plan": plan,
                    "guias": partir(filas, corto, fac)})
    return out


CABECERA = ("-- Alfa - Guías: {que}.\n"
            "-- Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior, y\n"
            "-- CMaNGOS Classic-DB, GPL-3.0; ver LEEME.md). No se edita a mano. Solo números (formato:\n"
            "-- docs/notas-1.5.0/formato-guias.md); los nombres los da el juego.\n")
LEEME = """# {nombre}

Las guías de subir de nivel de Alfa (1.5.0). Las arma `python -I tools/guias.py`
desde los datos propios de Alfa (src/Alfa_Datos y src/Alfa_Viajes), que salen de dos
bases libres de servidores; no se editan a mano.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números (misiones, PNJ, objetos, lugares en yardas del mundo): ningún texto de
Blizzard (los nombres los da el juego) y nada de las guías de otro addon: el orden lo
decide el planificador de Alfa.
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
"""
TOC_PASOS = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Guías ({faccion} {desde}-{hasta})
## Notes: Los pasos de las guías de subir de nivel de Alfa para la {faccion}, niveles {desde} a {hasta}. Se cargan al abrir una.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## X-Alfa-Guias: {esquema}
## Dependencies: Alfa_Rutas
## LoadOnDemand: 1
## Category: Alfa

{archivos}
"""
TOC_CATALOGO = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Guías
## Notes: El catálogo de las guías de subir de nivel de Alfa (sus pasos van en paquetes que se cargan al abrir una).
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## X-Alfa-Guias: {esquema}
## Dependencies: Alfa_Rutas
## Category: Alfa

Catalogo.lua
"""
TRAMOS = {1: (1, 20), 2: (20, 40), 3: (40, 60)}


def lua_str(s):
    return "nil" if s is None else '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


def razas_de(r):
    return r


def escribir(ruta: pathlib.Path, texto: str):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_bytes(texto.replace("\r\n", "\n").encode("utf-8"))


def paquete(fac, tramo):
    return f"Alfa_Guias_{FACCION_NOMBRE[fac]}_{tramo}"


def escribir_todo(rs) -> dict:
    """Escribe el catálogo y los paquetes; -> {paquete: bytes}."""
    # quitar lo generado antes (paquetes de guías)
    for viejo in sorted(SRC.glob("Alfa_Guias_*")):
        if viejo.is_dir():
            shutil.rmtree(viejo)
    # dos razas con la misma cadena entera (enano y gnomo, orco y trol): una sola, para las dos
    unidas, vistas = [], {}
    for r in rs:
        k = (r["faccion"], tuple(g["texto"] for g in r["guias"]))
        if k in vistas:
            vistas[k]["raza"] += "," + r["raza"]
            continue
        r = dict(r)
        vistas[k] = r
        unidas.append(r)
    filas = []
    por_paquete = defaultdict(list)
    for r in unidas:
        for g in r["guias"]:
            paq = paquete(r["faccion"], g["tramo"])
            filas.append((g["id"], paq, r["faccion"], r["raza"], g["desde"], g["hasta"], g["zona"], g["siguiente"],
                          g.get("minutos") or 0, g.get("caza") or 0))
            por_paquete[paq].append((r, g))
    tam = {}
    for paq in sorted(por_paquete):
        carpeta = SRC / paq
        archivos, actual, n = [], [], 1
        def volcar():
            nonlocal actual, n
            if actual:
                nombre = f"Pasos{n}.lua"
                fac_, tr_ = paq.split("_")[2], TRAMOS[int(paq.split("_")[3])]
                que = f"los pasos de las guías de subir de nivel ({fac_}, {tr_[0]}-{tr_[1]}), parte {n}"
                escribir(carpeta / nombre, CABECERA.format(que=que) + "local G = AlfaGuia if not (G and G.Registrar) then return end\n" + "".join(actual))
                archivos.append(nombre)
                actual, n = [], n + 1
        for r, g in por_paquete[paq]:
            # 1.5.6 (G4): los segundos que el plan le da a cada paso (en orden, uno por línea de paso),
            # para el «≈ X h» de lo que falta (Hora.lua); y los minutos de toda la guía y de caza
            seg = ",".join(str(int(s)) for s in g.get("segundos") or ())
            bloque = (f'G.Registrar({{ id = {lua_str(g["id"])}, esquema = {ESQUEMA}, faccion = "{r["faccion"]}", razas = {lua_str(r["raza"])}, '
                      f'niveles = {{ {g["desde"]}, {g["hasta"]} }}, zona = {g["zona"] or "nil"}, categoria = "nivel", '
                      f'siguiente = {lua_str(g["siguiente"])}, minutos = {g.get("minutos") or 0}, caza = {g.get("caza") or 0}, '
                      f'segundos = "{seg}", pasos = [[\n{g["texto"]}\n]] }})\n')
            if actual and sum(len(x.encode()) for x in actual) + len(bloque.encode()) > ARCHIVO_TOPE - 600:
                volcar()
            actual.append(bloque)
        volcar()
        fac = paq.split("_")[2]
        tr = int(paq.split("_")[3])
        escribir(carpeta / f"{paq}.toc", TOC_PASOS.format(faccion=fac, desde=TRAMOS[tr][0], hasta=TRAMOS[tr][1], esquema=ESQUEMA,
                                                         archivos="\n".join(archivos)))
        escribir(carpeta / "LEEME.md", LEEME.format(nombre=paq))
        for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
            shutil.copyfile(SRC / "Alfa_Datos" / lic, carpeta / lic)
        tam[paq] = sum(f.stat().st_size for f in carpeta.glob("Pasos*.lua"))
    # el catálogo (siempre cargado)
    cuerpo = []
    for gid, paq, fac, raza, desde, hasta, zona, sig, minutos, caza in filas:
        cuerpo.append(f'\t{{ {lua_str(gid)}, "{paq}", "{fac}", "{raza}", nil, {desde}, {hasta}, {zona or "nil"}, "nivel", {lua_str(sig)}, {minutos}, {caza} }},\n')
    texto = (CABECERA.format(que="el catálogo de las guías de subir de nivel (se lee al entrar; los pasos van a pedido)") + "-- El catálogo: una fila por guía (id, paquete, facción, razas, clases, desde, hasta, zona, categoría, siguiente,\n"
             "-- minutos que planea el generador para toda la guía y cuántos de ellos son de caza; 1.5.6).\n"
             "local G = AlfaGuia if not (G and G.Catalogo) then return end\n"
             f"G.Catalogo({ESQUEMA}, {{\n" + "".join(cuerpo) + "})\n")
    escribir(CATALOGO / "Catalogo.lua", texto)
    escribir(CATALOGO / "Alfa_Guias.toc", TOC_CATALOGO.format(esquema=ESQUEMA))
    escribir(CATALOGO / "LEEME.md", LEEME.format(nombre="Alfa_Guias"))
    for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
        shutil.copyfile(SRC / "Alfa_Datos" / lic, CATALOGO / lic)
    tam["Alfa_Guias"] = (CATALOGO / "Catalogo.lua").stat().st_size
    return tam


RODEO_VECES, RODEO_S, RODEO_MIN_YD = 2.0, 180, 60


def rodeo(cam: Caminos | None, a, b, vel, lado):
    """1.5.7 (D1): una caminata de a a b con los caminos de verdad -> (yardas de verdad | None,
    ¿rodeo grande?): el camino es 2 veces la recta o más y cuesta 3 min de más o más (las
    montañas, riscos e islas que la recta no ve)."""
    if not cam or a[0] != b[0]:
        return None, False
    d = dist(a, b)
    s = cam.segundos(a, b, vel, lado)
    if s is None:
        return None, False
    y = s * vel
    return y, d >= RODEO_MIN_YD and y >= RODEO_VECES * d and (y - d) / vel >= RODEO_S


def informe(rs) -> dict:
    out = {}
    for r in rs:
        j = r["jugador"]
        total = j.xp_mision + j.xp_muertes + j.xp_caza
        k = f"{r['faccion']}/{r['corto']}"
        out[k] = {
            "nivel": j.L, "misiones": len(j.hechas), "guias": len(r["guias"]), "pasos": sum(g["pasos"] for g in r["guias"]),
            "xp_mision": round(j.xp_mision), "xp_muertes": round(j.xp_muertes), "xp_caza": round(j.xp_caza),
            "caza_pct": round(100 * j.xp_caza / total, 1) if total else 0, "viaje_km": round(j.viaje_yd * 0.9144 / 1000, 1),
            "horas": round(j.t / 3600, 1), "subir": sum(1 for a in j.acciones if a["tipo"] == "S"),
            "barcos": sum(1 for a in j.acciones if a["tipo"] == "B"), "vuelos": sum(1 for a in j.acciones if a["tipo"] == "V"),
        }
        if j.cam:
            # 1.5.7 (D1): el viaje (h), los km a pie de verdad y las caminatas con rodeo grande
            ys = [rodeo(j.cam, a, b, v, j.p.lado) for a, b, v in j.piernas]
            out[k].update({"viaje_h": round(j.viaje_s / 3600, 1), "pie_km": round(sum(y or 0 for y, _ in ys) * 0.9144 / 1000, 1),
                           "rodeos": sum(1 for _, r_ in ys if r_)})
    return out


# ---------------------------------------------------------------------------
# --revisar: lo generado, sin generar (previas, niveles, máscaras, tamaños)
# ---------------------------------------------------------------------------
def leer_generado():
    cat = (CATALOGO / "Catalogo.lua")
    if not cat.exists():
        return None, {}
    filas = {}
    for m in re.finditer(r'\{ "([^"]+)", "([^"]+)", "([AH])", "([^"]+)", nil, (\d+), (\d+), (\w+), "nivel", (nil|"[^"]*")(?:, (\d+), (\d+))? \}',
                         cat.read_text(encoding="utf-8")):
        filas[m.group(1)] = {"paquete": m.group(2), "faccion": m.group(3), "raza": m.group(4), "desde": int(m.group(5)),
                             "hasta": int(m.group(6)), "siguiente": None if m.group(8) == "nil" else m.group(8).strip('"'),
                             "minutos": int(m.group(9)) if m.group(9) else None}
    textos = {}
    for f in sorted(SRC.glob("Alfa_Guias_*/Pasos*.lua")):
        for m in re.finditer(r'G\.Registrar\(\{ id = "([^"]+)"(.*?)pasos = \[\[\n(.*?)\n\]\] \}\)', f.read_text(encoding="utf-8"), re.S):
            s = re.search(r'segundos = "([\d,]*)"', m.group(2))
            textos[m.group(1)] = (f.parent.name, m.group(3), [int(x) for x in s.group(1).split(",") if x] if s else None)
    return filas, textos


OBJ = re.compile(r"^([AHEIVBPTCS])(-?\d*)(.*)$")


def revisar(w: Mundo | None = None) -> list:
    problemas = []
    filas, textos = leer_generado()
    if filas is None:
        return ["falta src/Alfa_Guias/Catalogo.lua: corre python -I tools/guias.py"]
    cat = CATALOGO / "Catalogo.lua"
    if cat.stat().st_size > CATALOGO_TOPE:
        problemas.append(f"el catálogo pesa {cat.stat().st_size} bytes (tope {CATALOGO_TOPE})")
    for gid, f in sorted(filas.items()):
        if gid not in textos:
            problemas.append(f"{gid}: está en el catálogo pero no en ningún paquete")
        elif textos[gid][0] != f["paquete"]:
            problemas.append(f"{gid}: el catálogo dice {f['paquete']} y está en {textos[gid][0]}")
        if f["siguiente"] and f["siguiente"] not in filas:
            problemas.append(f"{gid}: su siguiente {f['siguiente']} no existe")
    for gid in sorted(set(textos) - set(filas)):
        problemas.append(f"{gid}: está en un paquete pero no en el catálogo")
    for carpeta in sorted(SRC.glob("Alfa_Guias_*")):
        total = 0
        for a in sorted(carpeta.glob("Pasos*.lua")):
            s = a.stat().st_size
            total += s
            if s > ARCHIVO_TOPE:
                problemas.append(f"{carpeta.name}/{a.name} pesa {s} bytes (tope {ARCHIVO_TOPE})")
        if total > PAQUETE_TOPE:
            problemas.append(f"{carpeta.name} pesa {total} bytes (tope {PAQUETE_TOPE})")
        toc = carpeta / f"{carpeta.name}.toc"
        if not toc.exists() or "## LoadOnDemand: 1" not in toc.read_text(encoding="utf-8"):
            problemas.append(f"{carpeta.name}: sin .toc a pedido")
        for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
            if not (carpeta / lic).exists():
                problemas.append(f"{carpeta.name}: falta {lic}")
    if w is None and not DATOS.exists():
        # (sin fuentes/ —una copia nueva del repositorio—: solo lo de arriba)
        print("GUIAS: sin fuentes/datos/alfa_datos.json no se revisan previas ni niveles")
        return problemas
    w = w or Mundo()
    abre = defaultdict(set)  # misión -> las que abre (la tienen de previa)
    for q, m in w.q.items():
        for a in list(m.get("antes") or ()) + [b for g in m.get("antes_una") or () for b in g] + list(m.get("activa_antes") or ()):
            abre[abs(a)].add(q)
    # cada cadena (la primera guía de cada raza y facción, siguiendo «siguiente»)
    primeras = [gid for gid, f in filas.items() if f["desde"] <= 1 or gid not in {x["siguiente"] for x in filas.values()}]
    razas = {r: (rid, fac) for rid, r, fac, _ in RAZAS}
    planes = {}
    for rid, r, fac, _ in RAZAS:
        planes[r, fac] = Plan(w, rid, r, fac)
    for _, r, fac, _, ini in SKYBORNE:
        planes[r, fac] = Plan(w, None, r, fac, ini)
    cam = w.caminos
    if not cam:
        # (1.5.7: viaja con el repositorio; sin él las guías saldrían en recta y aquí no se verían sus rodeos)
        problemas.append("falta tools/guias_caminos.json (los caminos de verdad): corre .venv/Scripts/python -I tools/guias_caminos.py")
    for inicio in sorted(primeras):
        f = filas[inicio]
        raza1 = f["raza"].split(",")[0]
        rid = razas.get(raza1, (None, f["faccion"]))[0]
        bit = 2 ** (rid - 1) if rid else None
        hechas, registro, nivel, X = set(), set(), 1, 0.0
        caza, cruces = 0.0, 0
        # 1.5.7 (D1): por dónde camina la guía (lo que dice cada paso, en orden) y cuántas de esas
        # caminatas son un rodeo grande con el camino de verdad
        plan, lado = planes[raza1, f["faccion"]], LADO[f["faccion"]]
        andar = {"pos": plan.inicio, "hogar": None, "rodeos": 0, "puntos": 0, "sin_paso": 0}

        def caminar(b, andar=andar, plan=plan, lado=lado):
            if not b:
                return
            a, b = andar["pos"], (int(b[0]), float(b[1]), float(b[2]))
            if cam and a[0] == b[0] and dist(a, b) >= RODEO_MIN_YD:
                andar["puntos"] += 1
                if b[0] in cam.hubs and not cam.hub(b):
                    andar["sin_paso"] += 1
                if rodeo(cam, a, b, MONTADO if nivel >= 40 else A_PIE, lado)[1]:
                    andar["rodeos"] += 1
            andar["pos"] = b
        en_cadena, gid = set(), inicio
        while gid and gid not in en_cadena:
            en_cadena.add(gid)
            gid = filas[gid]["siguiente"]
        en_cadena = {int(x) for g in en_cadena for x in re.findall(r"(?:^|\s)A(\d+)", textos.get(g, ("", "", None))[1])}
        gid, vistos = inicio, set()
        while gid and gid not in vistos:
            vistos.add(gid)
            texto = textos.get(gid, ("", "", None))[1]
            seg = textos.get(gid, ("", "", None))[2]
            n_pasos = sum(1 for x in texto.splitlines() if x.strip() and not x.startswith("Z") and not x.startswith("--"))
            # 1.5.6 (G4): un número de segundos por paso
            if seg is None:
                problemas.append(f"{gid}: sin los segundos del plan (segundos = \"...\")")
            elif len(seg) != n_pasos:
                problemas.append(f"{gid}: trae {len(seg)} segundos y {n_pasos} pasos")
            for n, linea in enumerate(texto.splitlines(), 1):
                if linea.startswith("Z") or linea.startswith("--") or not linea.strip():
                    continue
                for tok in linea.split():
                    m = OBJ.match(tok)
                    if not m:
                        problemas.append(f"{gid}:{n}: objetivo que el motor no entiende: {tok}")
                        continue
                    letra, num, resto = m.group(1), m.group(2), m.group(3)
                    opcional = "?" in resto
                    k = re.search(r"k(\d+)", resto)
                    if not opcional:
                        andar_paso(w, plan, andar, caminar, letra, num, resto)
                    if letra in "AHE":
                        q = int(num)
                        mq = w.q.get(q)
                        if not mq:
                            if q < 30000:
                                problemas.append(f"{gid}:{n}: la misión {q} no está en los datos")
                            continue
                        if k and not opcional:
                            problemas.append(f"{gid}:{n}: misión de clase {q} sin «?»")
                        if k:
                            continue  # las de clase: opcionales, no cuentan
                        if letra == "A":
                            # 1.5.6 (G1): nada de sucesos del calendario ni de lo que no da experiencia
                            if q in w.q_suceso or (mq.get("inicio") and all(x in w.suceso or x in w.fiesta for x in mq["inicio"])):
                                problemas.append(f"{gid}:{n}: {q} es de un suceso del calendario (no siempre está)")
                            if (mq.get("xp") or 0) <= 0 and q < FOREVER_Q and not abre.get(q, set()) & en_cadena:
                                problemas.append(f"{gid}:{n}: {q} no da experiencia ni abre otra de la ruta")
                            if bit and mq["razas"] and not mq["razas"] & bit:
                                problemas.append(f"{gid}:{n}: {q} no es para {f['raza']} (máscara {mq['razas']})")
                            fm = ALIANZA if f["faccion"] == "A" else HORDA
                            if bit is None and mq["razas"] and mq["razas"] & fm != fm:
                                problemas.append(f"{gid}:{n}: {q} no es de toda la facción y es una guía de Skyborne")
                            if mq["clases"]:
                                problemas.append(f"{gid}:{n}: {q} es de clase y no lleva «k»")
                            for a in mq.get("antes") or ():
                                if a not in hechas:
                                    problemas.append(f"{gid}:{n}: {q} se acepta antes de entregar {a}")
                            for g in mq.get("antes_una") or ():
                                if not any(a in hechas for a in g):
                                    problemas.append(f"{gid}:{n}: {q} pide una de {g} y ninguna está entregada")
                            # (con 3 % de holgura: la cuenta de aquí redondea distinto que la del planificador)
                            casi = (mq.get("min") or 1) == nivel + 1 and X >= 0.97 * w.xp_nivel[nivel]
                            if (mq.get("min") or 1) > nivel and not casi:
                                problemas.append(f"{gid}:{n}: {q} pide nivel {mq['min']} y la guía va en {nivel}")
                            if q in hechas or q in registro:
                                problemas.append(f"{gid}:{n}: {q} se acepta dos veces")
                            registro.add(q)
                            if len(registro) > 20:
                                problemas.append(f"{gid}:{n}: más de 20 misiones en el registro")
                        elif letra == "H":
                            if q not in registro:
                                problemas.append(f"{gid}:{n}: se hace {q} sin aceptarla")
                            mi = planes[raza1, f["faccion"]].misiones.get(q)
                            pm = re.match(r"\.([\d,]+)", resto)
                            partes = {int(x) for x in pm.group(1).split(",")} if pm else None
                            for kk, nv, cuantas in (mi.muertes if mi else ()):
                                if partes is None or kk in partes:
                                    X += cuantas * xp_muerte(nivel, nv) * MARGEN
                        else:
                            if q not in registro:
                                problemas.append(f"{gid}:{n}: se entrega {q} sin aceptarla")
                            registro.discard(q)
                            hechas.add(q)
                            X += (mq.get("xp") or 0) * factor_mision(nivel, mq.get("nivel")) * MARGEN
                    elif letra == "S":
                        objetivo = int(num)
                        while nivel < objetivo:
                            caza += max(0.0, w.xp_nivel[nivel] - X)
                            X = 0
                            nivel += 1
                    elif letra == "B":
                        cruces += 1
                    while nivel < 60 and X >= w.xp_nivel[nivel]:
                        X -= w.xp_nivel[nivel]
                        nivel += 1
            gid = filas[gid]["siguiente"]
        if nivel < 60 - 1:
            problemas.append(f"{inicio}: la cadena termina en nivel {nivel}")
        # topes por ruta (con la cuenta del planificador, al 90 %: prueba_150_jugador mide
        # el jugador con toda su experiencia y tiene sus propios topes)
        total = sum(w.xp_nivel[k] for k in range(1, 60))
        if cruces > TOPE_CRUCES:
            problemas.append(f"{inicio}: la ruta cruza de continente {cruces} veces (tope {TOPE_CRUCES})")
        if caza > TOPE_CAZA_PLAN * total:
            problemas.append(f"{inicio}: {100 * caza / total:.0f} % de la experiencia sale de cazar (tope {100 * TOPE_CAZA_PLAN:.0f} %)")
        # 1.5.7 (D1): la guía no te hace rodear montañas, riscos ni islas por un paso «que está ahí»
        if cam and andar["rodeos"] > TOPE_RODEOS:
            problemas.append(f"{inicio}: {andar['rodeos']} caminatas con un rodeo grande (el camino de verdad, 2 veces la "
                             f"recta o más y 3+ min de más; tope {TOPE_RODEOS} por ruta)")
        if cam and andar["puntos"] and andar["sin_paso"] > TOPE_SIN_PASO * andar["puntos"]:
            problemas.append(f"CAMINOS {inicio}: {andar['sin_paso']} de {andar['puntos']} lugares de la ruta sin punto de paso "
                             f"(tope {100 * TOPE_SIN_PASO:.0f} %): corre .venv/Scripts/python -I tools/guias_caminos.py y vuelve a generar")
    if cam:
        viejo = caminos_viejos()
        if viejo:
            print("GUIAS: aviso:", viejo)
    return problemas


LUGAR_TOK = re.compile(r"=(-?\d+),(-?[\d.]+),(-?[\d.]+)")


def andar_paso(w: Mundo, plan: Plan, andar: dict, caminar, letra, num, resto):
    """1.5.7 (D1, --revisar): a dónde lleva un objetivo de una línea de guía, como lo eligió el
    planificador: aceptar = quien la da, entregar = quien la recibe, hacer = la parte más cercana
    (o el lugar que trae el paso), cazar / aprender un vuelo = su lugar; el grifo, el barco y la
    piedra te llevan sin caminar (al barco sí se camina: a su muelle)."""
    lug = LUGAR_TOK.search(resto)
    lugar = (int(lug.group(1)), float(lug.group(2)), float(lug.group(3))) if lug else None
    if letra in "AE":
        mi = plan.misiones.get(int(num)) or plan.clase.get(int(num))
        if mi:
            caminar(mi.pdador if letra == "A" else mi.preceptor)
    elif letra == "H":
        mi = plan.misiones.get(int(num))
        if lugar or not mi:
            caminar(lugar)
            return
        pm = re.match(r"\.([\d,]+)", resto)
        partes = {int(x) for x in pm.group(1).split(",")} if pm else None
        cands = [p for kk, p in mi.partes if partes is None or kk in partes]
        if cands:
            caminar(min(cands, key=lambda p: (dist(p, andar["pos"]), p)))
    elif letra in "IS":
        caminar(lugar)
    elif letra == "V":
        nd = w.nodos.get(int(num)) if num else None
        if nd:
            andar["pos"] = nd[:3]
    elif letra == "B":
        for t in w.transportes:
            if num and t[0] == int(num):
                caminar(next((e for e in (t[3], t[4]) if e[0] == andar["pos"][0]), None))
                break
        if lugar:
            andar["pos"] = lugar
    elif letra == "P":
        if num == "1":
            npc = re.search(r"@(\d+)", resto)
            pts = w.puntos(int(npc.group(1))) if npc else []
            if pts:
                h = min(pts, key=lambda p: (dist(p, andar["pos"]), p))
                caminar(h)
                andar["hogar"] = andar["pos"]
        elif andar["hogar"]:
            andar["pos"] = andar["hogar"]


def huella_senderos(textos) -> str:
    """La huella del terreno de Senderos: cada pedazo de cada mapa (`[clave]="..."` de los archivos
    de los paquetes src/Alfa_Senderos_*), sin importar en cuántos paquetes o franjas vaya."""
    pedazos = []
    for t in textos:
        m = re.search(r"\.Agregar\((\d+),", t)
        if m:
            mapa = int(m.group(1))
            pedazos += [(mapa, int(k), v) for k, v in re.findall(r'^\[(\d+)\]="([^"]*)"', t, re.M)]
    h = hashlib.sha256()
    for mapa, k, v in sorted(pedazos):
        h.update(f"{mapa}:{k}:{v}\n".encode("utf-8"))
    return h.hexdigest()[:16]


def caminos_viejos() -> str | None:
    """¿Cambió el terreno de Senderos desde que se midieron los caminos? (solo un aviso)."""
    try:
        d = json.loads(CAMINOS.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    textos = [p.read_text(encoding="utf-8") for p in sorted((RAIZ / "src").glob("Alfa_Senderos_*/*.lua"))]
    if textos and huella_senderos(textos) != d.get("senderos"):
        return ("el terreno de Senderos cambió desde que se midió tools/guias_caminos.json: corre "
                ".venv/Scripts/python -I tools/guias_caminos.py y vuelve a generar las guías")
    return None


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--revisar" in sys.argv:
        ps = revisar()
        for p in ps[:60]:
            print("GUIAS", p)
        if len(ps) > 60:
            print(f"GUIAS ... y {len(ps) - 60} más")
        print(f"GUIAS: {len(ps)} problemas en las guías generadas")
        return 1 if ps else 0
    solo = None
    for a in sys.argv[1:]:
        if a.startswith("--solo="):
            solo = set(a.split("=", 1)[1].split(","))
    # 1.5.7 (D1): --recta = sin los caminos de verdad (como la 1.5.6), para comparar; no escribe
    recta = "--recta" in sys.argv
    w = Mundo(caminos=not recta)
    print("caminos:", f"{CAMINOS.relative_to(RAIZ)}, «a mano» = {LOCAL_S_CAMINOS} s de camino" if w.caminos else f"la recta, «a mano» = {LOCAL_S} s")
    rs = rutas(w, solo)
    inf = informe(rs)
    for k, v in inf.items():
        print(k, v)
    if recta and not solo:
        print("huella:", hashlib.sha256("".join(g["texto"] for r in rs for g in r["guias"]).encode()).hexdigest()[:16])
    if solo or recta:
        return 0
    tam = escribir_todo(rs)
    for k, v in sorted(tam.items()):
        print(f"{k}: {v / 1024:.1f} KB")
    resumen = {"razas": inf, "paquetes": tam,
               "huella": hashlib.sha256("".join(g["texto"] for r in rs for g in r["guias"]).encode()).hexdigest()[:16]}
    RESUMEN.write_bytes((json.dumps(resumen, ensure_ascii=False, indent=1, sort_keys=True) + "\n").encode("utf-8"))
    ps = revisar(w)
    for p in ps[:40]:
        print("GUIAS", p)
    print(f"GUIAS: {len(ps)} problemas en las guías generadas")
    return 0


if __name__ == "__main__":
    sys.exit(main())
