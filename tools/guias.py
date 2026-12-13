"""Las guías de subir de nivel de Alfa (1-60, una cadena por raza), generadas desde
los datos propios (1.5.0, oleada 2: «guías propias»).

Uso:
  python -I tools/guias.py              genera src/Alfa_Guias (el catálogo) y los
                                        paquetes src/Alfa_Guias_<Facción>_<tramo>
  python -I tools/guias.py --revisar    revisa lo generado sin volver a generarlo
                                        (previas, niveles, máscaras, tamaños, caza, cruces, rodeos
                                        y, 1.5.9, estancias en zona); lo usa tools/prueba.py
  python -I tools/guias.py --pensar [--solo=humano,orco]   (1.5.9) piensa de nuevo las rutas y se queda
                                        la mejor de cada raza (tools/guias_rutas.json). Tarda: más de una hora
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

Cómo se arma la ruta (1.5.9: por estancias, como un jugador con experiencia: llegas a una zona,
tomas lo del pueblo, haces los objetivos juntos, entregas, y la acabas antes de irte):
  - Cada raza empieza donde la pone el juego (playercreateinfo) con nivel 1.
  - Misión aceptable (Plan): de tu facción (máscara de raza, o el lado de quien la da y quien la
    recibe), sin clase (las de clase van aparte, opcionales y cercanas), ni de grupo, élite, mazmorra,
    banda, JcJ, repetible, de oficio, de fiesta, de nivel 60, que pida reputación u oro o donar telas,
    con menos de 5 min de tiempo, en un pueblo del otro bando o (hasta el 28) en su tierra; con lugar en
    la base para quien la da, quien la recibe y sus objetivos; sus previas como el servidor; a lo más
    ARRIBA niveles arriba del tuyo y no gris.
  - Jugador juega una ruta en la cabeza: viajes a pie (7 yd/s; 11,2 desde el 40) por donde se camina de
    verdad, en grifo por los vuelos que ya aprendiste, en barco y con la piedra; la experiencia de cada
    misión (con su castigo por nivel) y de lo que pide matar, al 90 %; y «Llega a nivel N» (cazar) si
    no alcanza.
  - planear: de todas las maneras de encadenar estancias enteras en zonas (Jugador.estancia), la de
    menos costo (costo_de): horas, más lo que a nadie le gusta: cazar, cambiar de zona, hacerlo por tres
    pasos, volver a una zona de la que te acabas de ir y cruzar el mar. Un buscador por haz: por cada
    tercio de nivel quedan las ANCHO mejores rutas a medias.
  - Pulidor: la mejora mientras baje su costo: mete misiones donde ya pasas, deja una entrega para
    cuando vuelvas, quita la que no vale su viaje, acorta el circuito y junta estancias. Cada cambio se
    juega entero.
  - Se corta en guías de unos 10 niveles (en el primer cambio de zona tras el 10, 20, 30, 40, 50) y van
    al paquete de su tramo (1 = 1-20, 2 = 20-40, 3 = 40-60).
Pensar las rutas tarda más de una hora (por raza, HACES maneras de empezar, en casi todos los núcleos):
quedan en tools/guias_rutas.json, y generar solo las juega. Vuelve a pensarlas si cambian mucho los datos
(lo que ya no se pueda de una ruta guardada se quita solo).
Todo ordenado por número: la misma entrada da siempre la misma salida.
"""
from __future__ import annotations

import contextlib
import hashlib
import heapq
import json
import math
import multiprocessing
import os
import pathlib
import random
import re
import shutil
import sqlite3
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import datos  # noqa: E402  (abrir / plantillas / filas de las bases)
import guias_zonas  # noqa: E402  (la zona de cada trozo de terreno)

DATOS = RAIZ / "fuentes" / "datos" / "alfa_datos.json"
SRC = RAIZ / "src"
VIAJES = SRC / "Alfa_Viajes"
CATALOGO = SRC / "Alfa_Guias"
RESUMEN = RAIZ / "tools" / "guias_resumen.json"
# 1.5.7 (D1): las caminatas de verdad entre los puntos de paso del plan, medidas con Senderos (el
# mapa a pie de la flecha) por tools/guias_caminos.py. Sin este archivo, la recta (las guías de la 1.5.6).
CAMINOS = RAIZ / "tools" / "guias_caminos.json"
RUTAS = RAIZ / "tools" / "guias_rutas.json"  # 1.5.9: las rutas ya pensadas (va en git)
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
LISTA = [x + (None,) for x in RAZAS] + SKYBORNE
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
TOPE_RODEOS = 12           # caminatas por ruta con camino >= 2 veces la recta y 3+ min de más (--revisar)
TOPE_SIN_PASO = 0.05       # puntos de la ruta sin punto de paso de los caminos (--revisar)
ARRIBA = 3                 # desde el 20: misiones hasta 3 niveles arriba (naranjas)
GRIS_MIN = 0.6             # y hasta las que dan el 60 % de su experiencia (7 niveles abajo)
# 1.5.9: las estancias en zona (planear)
BARCO_S = 240              # esperar el barco o el zepelín y el viaje
VUELO_DESDE_S, VUELO_S, VUELO_YD = 150, 30, 300  # el grifo: desde qué caminata se mira, subir y bajar, y a qué distancia hablas con el maestro
PIEDRA_AHORRA = 300        # s que debe ahorrar la piedra para usarla
LEJOS_S, JUNTO_YD = 150, 300  # en una estancia, lo que queda a más de esto debe valer su viaje (con lo que hay a JUNTO_YD)
VALE_VIAJE = 0.3           # (contra lo que darías cazando ese rato)
ZONA_VALE = 0.03           # una zona con menos de esto de tu nivel no cuenta como estancia
HOGAR_N = 6                # misiones por tomar en la zona para poner ahí tu hogar
CRUZAR_DESDE = 13          # el primer barco, no antes (1.5.6, G3)
CHICA = 3                  # una estancia de 3 paradas o menos es «chica»
# lo que no le gusta a un jugador, en segundos: cazar (por segundo cazado), cambiar de zona, hacerlo por 3 pasos, cruzar el mar
PESA_CAZA, PESA_ESTANCIA, PESA_CHICA, PESA_CRUCE = 0.8, 300, 600, 900
PESA_VUELTA, RECIENTES, PESA_GRIS = 600, 6, 1500  # volver a una de las últimas 6 zonas, y tomar una misión ya gris
PASO_CUBO, ANCHO, POR_ZONA, RAMAS = 4, 32, 5, 10  # el buscador: cubos por nivel, rutas por cubo, por zona, y zonas que prueba cada una
CREDITO_LISTA, CREDITO_LLEVA = 0.4, 0.1  # lo que cuenta (de su experiencia) una misión lista para entregar, y una que llevas
# la pulida (Pulidor)
CAZA_META, CAZA_PASA = 0.39, 6e6  # cuánto se caza a lo más, y lo que cuesta pasarse (s por el 100 %)
CRUCES_META, ESTANCIAS_META, CHICAS_META, META_PASA = 14, 146, 27, 40000  # y los cruces, estancias y estancias chicas, a lo más (s cada una de más)
METER_N, METER_TOPE = 24, 9000     # meter una misión: los huecos que se miran, y lo que puede costar (s)
CADENA_N, CADENA_PIERDE = 10, 20000  # misiones de una cadena que se meten juntas, y lo que puede perder su principio si lo que sigue lo paga (s)
ORDEN_N, JUNTAR_N = 40, 12  # hasta cuántos nodos se mueve una parada, y hasta cuántas estancias se mira para juntar dos
ESTANCIAS_N, MARCA_N, PULIR_VUELTAS = 8, 48, 4
AZAR_N, AZAR_PEOR = 300, 900  # pedazos al azar por vuelta, y cuánto peor se acepta quedar a ratos (s)
# las maneras de empezar una ruta (constantes del buscador: se queda la mejor), y las fases de la pulida: primero
# meter todo lo que cabe, y luego juntar estancias poco a poco (de golpe, quita misiones que sí cabían)
# (1.7.5, «Menos mar»: con el cruce al doble, las rutas de enano, orco y no muerto cruzaban 1 a 3 veces menos pero
# tardaban 0,2 a 1,3 h más: los cruces de hoy se pagan solos. Se quedó como estaba; docs/notas-1.7.5/rutas.md)
HACES = (dict(PESA_VUELTA=0, PESA_CAZA=3, PESA_CRUCE=10000, CAZAR_SI=0.5),
         dict(PESA_VUELTA=0, PESA_CAZA=3, PESA_CRUCE=10000, CAZAR_SI=0.5, RAMAS=14, POR_ZONA=4),
         dict(PESA_VUELTA=0, PESA_CAZA=3, PESA_CRUCE=18000, CAZAR_SI=0.5, GRIS_MIN=0.8),
         dict(PESA_VUELTA=0, PESA_CAZA=3, PESA_CRUCE=14000, CAZAR_SI=0.5, GRIS_MIN=0.8, ANCHO=48, POR_ZONA=6))
_JUNTAR = dict(PESA_ESTANCIA=900, PESA_CHICA=1200, PESA_VUELTA=1200, PESA_CRUCE=7000, AZAR_PEOR=10000)
FASES = (dict(PESA_ESTANCIA=150, PESA_CHICA=300, PESA_VUELTA=150, PESA_CRUCE=5000, CAZA_META=0.36, ESTANCIAS_META=200,
              CHICAS_META=80, PULIR_VUELTAS=3),
         dict(_JUNTAR, META_PASA=2000, CAZA_META=0.375, CAZA_PASA=1.2e7, PULIR_VUELTAS=3),
         dict(_JUNTAR, META_PASA=8000, CAZA_META=0.38, CAZA_PASA=1.2e7, PULIR_VUELTAS=3),
         dict(_JUNTAR, CAZA_META=0.39, CAZA_PASA=2e7, PULIR_VUELTAS=3))
CAZAR_SI = 1.0             # solo se caza si lo que hay en este continente no llega a tantos niveles
RONDAS = 4                 # veces que se vuelve a mirar un cubo (lo que no llegó al siguiente)
CAZAR_SEGUIDOS = 3         # niveles cazados seguidos, a lo más (si hay otra cosa)
JUNTOS_YD, OBJETIVO_YD = 30, 150
ENTRENA_YD = 300           # 1.7.2: a qué distancia un instructor queda de paso (la misma de Alfa_Rutas/AlDia.lua)
PIEDRA_S = 3600
POR_MUERTE_S, POR_CHARLA_S = 25, 10
CAZA_S = 30                # segundos por criatura al cazar
CORTES = (10, 20, 30, 40, 50)
TRAMO = lambda n: 1 if n < 20 else (2 if n < 40 else 3)  # noqa: E731
ARCHIVO_TOPE = 60 * 1024   # bytes por archivo de un paquete
PAQUETE_TOPE = 200 * 1024
CATALOGO_TOPE = 8 * 1024
GRIND_TOPE = 0.35          # parte de la experiencia que puede salir de cazar (prueba_150_jugador)
TOPE_CAZA_PLAN = 0.40      # lo mismo con la cuenta del planificador (al 90 %: --revisar)
TOPE_ESTANCIAS, TOPE_CHICAS = 149, 29  # 1.5.9: estancias en zona de 1 a 60, y las de CHICA pasos o menos (--revisar)
TOPE_CRUCES = 14           # cambios de continente por ruta (barco, zepelín o piedra; los dos lados: como prueba_150_jugador)
# 1.5.6 (G3): la primera hora en la tierra de tu raza
INICIO_YD = 2500           # hasta el nivel 10, nada a más de esto de donde empieza tu raza
INICIO_HASTA = 10
# 1.5.6 (G6): criaturas de más nivel que el tuyo
PELIGRO = 3                # una misión cuyas criaturas pasan de tu nivel + esto espera a que subas
PELIGRO_COSTO = 0.15       # y cada nivel de diferencia (arriba del tuyo) cuesta 15 % más por criatura
# 1.5.6 (G5): dónde cazar cuando no queda misión para tu nivel
CAZA_CELDA = 200           # yd: la rejilla de criaturas
CAZA_YD = (3000, 6000, 15000)  # se busca primero cerca, luego más lejos (y en el continente, si no hay)
CAZA_MIN = 8               # criaturas de tu nivel en el grupo, al menos
# 1.5.9: la tierra de cada bando (lado -> las zonas del otro): hasta este nivel, nada ahí
ENEMIGA_HASTA = 28
ENEMIGAS = {1: {1411, 1412, 1413, 1420, 1421, 1454, 1456, 1458}, 2: {1426, 1429, 1432, 1436, 1438, 1439, 1453, 1455, 1457}}
LEJOS_DESDE = 35           # desde este nivel, una misión puede pedir algo lejos o del otro lado del mar
CAMPOS = {2597, 3277, 3358}  # (Alterac, Garganta Grito de Guerra, Arathi)
TELAS = {2592, 4306, 4338, 14047}  # lana, seda, paño mágico y tela rúnica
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
        self.q_pide = {}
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
        self._cargar_zonas()

    def _sql(self):
        for base in ("cmangos", "vmangos"):  # VMaNGOS manda: va al final y pisa
            c = datos.abrir(base)
            if not c:
                continue
            for q, r in datos.plantillas(c, "quest_template").items():
                # 1.5.9: las que piden reputación (el bastón de Alterac, el manto del Alba…) o cobran más de un oro
                self.q_pide[q] = bool(r.get("requiredminrepfaction") or r.get("repobjectivefaction")) or (r.get("reworreqmoney") or 0) < -10000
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

    def pueblo_de(self, p, lado) -> bool:
        """¿p está en un pueblo de ese lado? (2+ PNJ suyos que venden o dan misiones a 100 yd, y ninguno del otro; los maestros de vuelo de los dos van juntos)"""
        if not hasattr(self, "_rej_lado"):
            self._rej_lado = defaultdict(list)
            for npc in self.pnj:
                l = self.lado(npc)
                if l and self.banderas(npc) & (2 | 4 | 128) and not self.banderas(npc) & 8:
                    for q in self.puntos(npc):
                        self._rej_lado[(q[0], int(q[1] // 100), int(q[2] // 100))].append((l, q))
        c, gx, gy = p[0], int(p[1] // 100), int(p[2] // 100)
        n = [l for a in (gx - 1, gx, gx + 1) for b in (gy - 1, gy, gy + 1) for l, q in self._rej_lado.get((c, a, b), ()) if dist(p, q) <= 100]
        return n.count(lado) >= 2 and n.count(lado) == len(n)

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

    def _grupos_caza(self, c, L):
        """Los grupos de criaturas de tu nivel (de L-1 a L+2) de un continente:
        [(cuántas, zona, (c, x, y, radio, (nivel bajo, nivel alto)))]."""
        if not hasattr(self, "_grupos"):
            self._grupos = {}
        if (c, L) in self._grupos:
            return self._grupos[c, L]
        rej = self._rejilla_caza()
        out = []
        for (cc, i, j) in sorted(rej):
            if cc != c:
                continue
            pts = [p for a in (-1, 0, 1) for b in (-1, 0, 1) for p in rej.get((c, i + a, j + b), ())
                   if p[2] <= L + 2 and p[3] >= L - 1]
            if len(pts) < CAZA_MIN:
                continue
            cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
            rad = sorted(math.hypot(p[0] - cx, p[1] - cy) for p in pts)[len(pts) // 2]
            lug = (c, round(cx, 1), round(cy, 1), int(max(40, min(250, rad))), (min(p[2] for p in pts), max(p[3] for p in pts)))
            out.append((len(pts), self.zona(lug[:3]), lug))
        self._grupos[c, L] = out
        return out

    def lugar_caza(self, pos, L, zona=None, hostil=()):
        """-> (c, x, y, radio, (nivel bajo, nivel alto)) del grupo más denso de criaturas de tu nivel (de
        L-1 a L+2) cerca de pos, o None. 1.5.9: primero en la zona donde estás (nunca en las de `hostil`)."""
        x0, y0 = pos[1], pos[2]
        grupos = [g for g in self._grupos_caza(pos[0], L) if g[1] not in hostil]
        for alcance, solo in [(a, z) for z in ((zona, None) if zona else (None,)) for a in CAZA_YD]:
            mejor = None
            for n, z, lug in grupos:
                if solo and z != solo:
                    continue
                d = math.hypot(lug[1] - x0, lug[2] - y0)
                if d > alcance:
                    continue
                s = n / (1 + d / 1000)
                if mejor is None or s > mejor[0] + 1e-9:
                    mejor = (s, lug)
            if mejor:
                return mejor[1]
        return None

    # -- zonas: el mapa (uiMapID) de un punto, el de su trozo de terreno -------------
    def _cargar_zonas(self):
        """1.5.9: la zona de verdad de cada lugar (tools/guias_zonas.json, del terreno del juego). Hasta la 1.5.8
        «votaban» las misiones de los PNJ de alrededor y salían secciones «Forjaz» en Trabalomas."""
        self.trozos = guias_zonas.leer()
        self._zonas = {}

    def zona(self, p) -> int | None:
        if p in self._zonas:
            return self._zonas[p]
        f, k = guias_zonas.celda(p[1], p[2])
        z = None
        for r in range(0, 16):  # (en el mar o en una orilla sin zona: la más cercana, a 500 yd)
            vs = [(i * i + j * j, z0) for i in range(-r, r + 1) for j in range(-r, r + 1) if max(abs(i), abs(j)) == r
                  for z0 in (self.trozos.get((p[0], f + i, k + j)),) if z0]
            if vs:
                z = min(vs)[1]
                break
        self._zonas[p] = z
        return z


def dist(a, b) -> float:
    if a[0] != b[0]:
        return 1e9
    return math.hypot(a[1] - b[1], a[2] - b[2])


def cerca_de(pts, ref):
    """El punto más cercano (de otro continente, el que tenga más alrededor)."""
    if all(p[0] != ref[0] for p in pts):
        return min(pts, key=lambda p: (-sum(1 for o in pts if dist(o, p) <= 300), p))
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
def arriba(L) -> int:
    """Cuántos niveles arriba del tuyo puede ser una misión."""
    return 1 if L < 10 else 2 if L < 20 else ARRIBA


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


def al_dia(L, nivel) -> bool:
    """¿Una misión de ese nivel todavía vale a nivel L? (ni gris ni casi)"""
    return nivel > gris(L) and factor_mision(L, nivel) >= GRIS_MIN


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
                 "muertes", "xp", "evento", "zona", "zonas_obj", "nivel_obj", "zd", "zr", "zp", "punto", "todas", "caza", "nv_max",
                 "antes", "antes_una", "activa", "lejos_inicio", "desde")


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
        self._preparar()

    def _preparar(self):
        """1.5.9: lo que el planificador mira miles de veces, ya calculado: la zona de cada cosa, las misiones de
        cada zona, los maestros de vuelo, las posadas y los entrenadores de tu lado."""
        w = self.w
        self.viajes, self._lugar_caza = Viajes(self), {}
        self.por_zona, self.rej_dador, self.continente = defaultdict(list), defaultdict(list), {}
        for q, mi in self.misiones.items():
            m = mi.m
            mi.zd, mi.zr = w.zona(mi.pdador), w.zona(mi.preceptor)
            mi.punto = dict(mi.partes)
            mi.zp = {k: w.zona(p) for k, p in mi.partes}
            mi.todas = frozenset(mi.punto)
            mi.caza = defaultdict(list)
            for k, nv, n in mi.muertes:
                mi.caza[k].append((nv, n))
            mi.caza = dict(mi.caza)
            mi.nv_max = max((nv for _, nv, _ in mi.muertes), default=0)
            mi.antes, mi.antes_una = tuple(m.get("antes") or ()), tuple(tuple(g) for g in m.get("antes_una") or ())
            mi.activa = tuple(m.get("activa_antes") or ())
            mi.lejos_inicio = dist(mi.pdador, self.inicio) > INICIO_YD
            # (desde qué nivel se puede: su mínimo, y que ni ella ni lo que hay que matar te quede muy arriba)
            mi.desde = next((L for L in range(mi.min, 61) if mi.nivel <= L + arriba(L) and mi.nv_max <= L + PELIGRO), 60)
            self.por_zona[mi.zd].append(mi)
            for z, p in [(mi.zd, mi.pdador), (mi.zr, mi.preceptor)] + [(mi.zp[k], p) for k, p in mi.partes]:
                self.continente.setdefault(z, p[0])
            self.rej_dador[(mi.pdador[0], int(mi.pdador[1] // 64), int(mi.pdador[2] // 64))].append(mi)
        self.posadas, self.entrenadores, vuelan = defaultdict(list), [], []
        for npc in sorted(w.pnj):
            b = w.banderas(npc)
            if not b or w.lado(npc) not in (0, self.lado):
                continue
            if b & 8:
                vuelan += [(npc, p) for p in w.puntos(npc)]
            if b & 128:
                for p in w.puntos(npc):
                    self.posadas[w.zona(p)].append((npc, p))
            i = w.info.get(npc)
            if b & 16 and i and i[4] == 0:
                self.entrenadores += w.puntos(npc)
        self.maestros = defaultdict(list)  # celda de 500 yd -> los vuelos de tu lado de alrededor
        for n, (c, x, y, lado) in sorted(w.nodos.items()):
            if lado not in (3, self.lado):
                continue
            fm = next(((npc, p) for npc, p in vuelan if dist(p, (c, x, y)) <= 40), (None, None))
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    self.maestros[(c, int(x // 500) + a, int(y // 500) + b)].append((n, (c, x, y), fm[0], fm[1]))

    def lugar_caza(self, pos, L, zona=None):
        """Dónde cazar (nunca en tierra del otro bando)."""
        k = (pos, L, zona)
        if k not in self._lugar_caza:
            self._lugar_caza[k] = self.w.lugar_caza(pos, L, zona, ENEMIGAS[self.lado])
        return self._lugar_caza[k]

    def dadores_cerca(self, p) -> list:
        """Las misiones cuyo dador está a JUNTOS_YD de p, por número."""
        c, gx, gy = p[0], int(p[1] // 64), int(p[2] // 64)
        out = [mi for a in (gx - 1, gx, gx + 1) for b in (gy - 1, gy, gy + 1)
               for mi in self.rej_dador.get((c, a, b), ()) if dist(mi.pdador, p) <= JUNTOS_YD]
        out.sort(key=lambda mi: mi.id)
        return out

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
        # (1.5.9: con tiempo, si dan 5 minutos o más: abren cadenas largas)
        if m.get("oficio") or (m.get("limite") and (m["limite"] < 300 or m.get("clases"))):
            return "con tiempo o de oficio"
        if q in w.q_suceso:
            return "de un suceso del calendario"
        # 1.5.9: lo que una ruta para subir no puede pedir
        if w.q_pide.get(q):
            return "pide reputación o cuesta oro"
        if (m.get("min") or 0) >= 60 or m.get("area") in CAMPOS:
            return "de nivel 60 o de un campo de batalla"
        if any(t == 2 and ref in TELAS and n >= 60 for t, ref, n in zip(*[iter(m.get("objetivos") or ())] * 3)):
            return "donación de telas"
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
        if all(r > 0 and w.pueblo_de(p, 3 - self.lado) for r, p in dadores) or all(w.pueblo_de(p, 3 - self.lado) for _, p in receptores):
            return "en un pueblo del otro bando"
        # objetivos
        lst = m.get("objetivos") or []
        mi.objetivos, mi.muertes = [], []
        entrega = set(m.get("entrega_obj") or [])
        k = 0
        lejos = nivel >= LEJOS_DESDE  # (1.5.9: desde aquí, también lo que está lejos o del otro lado del mar)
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
                pts = [p for p in w.puntos(ref) if p[0] == c] or (w.puntos(ref) if lejos else None)
                if not pts:
                    return "objetivo sin lugar"
                mi.objetivos.append((k, pts))
                mi.muertes.append((k, w.nivel_pnj(ref), n))
            elif t == 2:
                if ref in entrega:
                    continue
                r = (self._fuentes(ref, c, n) or (self._fuentes(ref, None, n) if lejos else None)) if ref > 0 else None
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
                pts = ([p for p in w.puntos(-ref) if p[0] == c] or (w.puntos(-ref) if lejos else None)) if ref > 0 else []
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
        if not lejos and any(dist(p, mi.pdador) > 6000 for _, p in mi.partes):
            return "objetivos muy lejos"
        base = mi.partes[-1][1] if mi.partes else mi.pdador
        mi.receptor, mi.preceptor = min(receptores, key=lambda r: (dist(r[1], base), r))
        mi.xp = int(m.get("xp") or 0)
        mi.zona = w.zona(mi.pdador)
        # 1.5.9: de nivel bajo, nada en tierra del otro bando (Trinquete para un humano de 19, por ejemplo)
        if nivel < ENEMIGA_HASTA and any(w.zona(p) in ENEMIGAS[self.lado] for p in [mi.pdador, mi.preceptor] + [p for _, p in mi.partes]):
            return "en tierra del otro bando"
        return mi


# ---------------------------------------------------------------------------
# El planificador (1.5.9: por estancias en zona)
# ---------------------------------------------------------------------------
class Viajes:
    """Cuánto se tarda de un punto a otro y cómo (a pie, en grifo, en barco), con memoria: el
    planificador prueba miles de rutas y pregunta lo mismo muchas veces. `nodos` = los vuelos que
    sabes (frozenset)."""

    def __init__(self, plan: Plan):
        self.w, self.lado, self.cam = plan.w, plan.lado, plan.w.caminos
        self._pie, self._tierra, self._cerca, self._dij, self._entre = {}, {}, {}, {}, {}
        self.muelles = [(t, e1, e2) for t, lado, _tipo, x, y in self.w.transportes if lado in (3, self.lado)
                        for e1, e2 in ((x, y), (y, x)) if e1[0] != e2[0]]

    def pie(self, a, b, v) -> float:
        """Segundos a pie (1.5.7: por donde se camina de verdad, y en el barco, zepelín o tranvía del
        mismo continente; sin tools/guias_caminos.json, la recta)."""
        k = (a, b, v)
        s = self._pie.get(k)
        if s is None:
            s = self.cam.segundos(a, b, v, self.lado) if self.cam else None
            if s is None:
                s = dist(a, b) / v
            self._pie[k] = s
        return s

    def _vecinos(self, p, nodos, v):
        """Los 3 vuelos que sabes más cerca de p -> [(segundos a pie, nodo)]."""
        k = (p, nodos, v)
        r = self._cerca.get(k)
        if r is None:
            ns = sorted((dist(self.w.nodos[n][:3], p), n) for n in nodos if self.w.nodos[n][0] == p[0])[:3]
            r = self._cerca[k] = [(self.pie(p, self.w.nodos[n][:3], v), n) for _, n in ns]
        return r

    def _vuelos(self, n0, nodos):
        k = (n0, nodos)
        hecho = self._dij.get(k)
        if hecho is None:
            hecho, cola = {}, [(0.0, n0)]
            while cola:
                c, n = heapq.heappop(cola)
                if n in hecho:
                    continue
                hecho[n] = c
                for m, yd in self.w.vuelos.get(n, {}).items():
                    if m in nodos and m not in hecho:
                        heapq.heappush(cola, (c + yd, m))
            self._dij[k] = hecho
        return hecho

    def tierra(self, a, b, v, nodos):
        """-> (segundos, nodo de salida | None, nodo de llegada | None) en el mismo continente."""
        k = (a, b, v, nodos)
        r = self._tierra.get(k)
        if r is not None:
            return r
        t = self.pie(a, b, v)
        r = (t, None, None)
        if t > VUELO_DESDE_S:
            mejor = None
            for sa, na in self._vecinos(a, nodos, v):
                costos = self._vuelos(na, nodos)
                for sb, nb in self._vecinos(b, nodos, v):
                    if nb != na and nb in costos:
                        s = sa + sb + costos[nb] / GRIFO + VUELO_S
                        if mejor is None or (s, na, nb) < mejor:
                            mejor = (s, na, nb)
            if mejor and mejor[0] < t * 0.8:
                r = mejor
        self._tierra[k] = r
        return r

    def entre(self, a, b, v, nodos):
        """-> (segundos, (transporte, muelle de aquí, muelle de allá) | None) de a a b, crucen o no."""
        if a[0] == b[0]:
            return self.tierra(a, b, v, nodos)[0], None
        k = (a, b, v, nodos)
        r = self._entre.get(k)
        if r is None:
            mejor = None
            for t, e1, e2 in self.muelles:
                if e1[0] == a[0] and e2[0] == b[0]:
                    s = self.tierra(a, e1, v, nodos)[0] + BARCO_S + self.tierra(e2, b, v, nodos)[0]
                    if mejor is None or s < mejor[0]:
                        mejor = (s, (t, e1, e2))
            r = self._entre[k] = mejor or (1e7, None)
        return r


class Jugador:
    """Un personaje que juega la ruta en la cabeza del planificador: dónde está, qué nivel tiene, qué lleva y
    qué hizo. La ruta es su lista de nodos (`ruta`), en orden:
      ("A", misión)  ("H", misión, parte)  ("E", misión)  ("S", nivel, lugar de caza)  ("P", posadero, lugar)
    Los vuelos, barcos, piedras, maestros de vuelo y entrenadores salen solos al viajar. Con grabar = True
    deja además `acciones` (los pasos de la guía)."""

    def __init__(self, plan: Plan, grabar=False):
        self.p, self.w, self.v = plan, plan.w, plan.viajes
        self.cam = plan.w.caminos
        self.grabar = grabar
        self.L, self.X = 1, 0.0
        self.pos = plan.inicio
        self.t = 0.0
        self.hechas, self.registro = set(), {}  # q -> frozenset de partes que faltan
        self.excluidas = set()
        self.nodos = frozenset()
        self.hogar = None  # (npc, punto)
        self.piedra_t = -1e9
        self.xp_mision = self.xp_muertes = self.xp_caza = 0.0
        self.t_caza = self.viaje_s = self.viaje_yd = 0.0
        self.cruces = 0
        self.ruta = []
        # la estancia de ahora: zona, cuántas paradas lleva y dónde fue la última; y las que van
        self.z, self.paradas, self.parada = None, 0, None
        self.pasos = 0               # los pasos de viaje (grifo, barco, piedra, maestro de vuelo) antes de la siguiente parada
        self.estancias = self.chicas = self.vueltas = 0
        self.grises = 0              # misiones tomadas ya grises
        self.recientes = ()          # las últimas zonas (sin contar ciudades)
        self.saltadas = frozenset()  # (lo que no valió el viaje en la estancia de ahora)
        self.cazadas = 0             # niveles cazados seguidos
        self.acciones, self.piernas = [], []
        self.entrenado = 0           # (1.7.2) el nivel par del último paso de entrenar

    def copia(self):
        c = object.__new__(Jugador)
        d = c.__dict__
        d.update(self.__dict__)
        d["hechas"], d["registro"], d["excluidas"] = set(self.hechas), dict(self.registro), set(self.excluidas)
        d["ruta"] = list(self.ruta)
        return c

    # -- viajar -------------------------------------------------------------
    def vel(self):
        return MONTADO if self.L >= 40 else A_PIE

    def tiempo(self, b) -> float:
        a = self.pos
        if a == b:
            return 0.0
        return self.v.entre(a, b, self.vel(), self.nodos)[0]

    def _mover(self, b):
        """Camina o vuela a b (mismo continente)."""
        a = self.pos
        if a == b:
            return
        s, na, nb = self.v.tierra(a, b, self.vel(), self.nodos)
        self.t += s
        self.viaje_s += s
        if nb is not None:
            self.pasos += 1
        if self.grabar:
            if nb is not None:
                pa, pb = self.w.nodos[na][:3], self.w.nodos[nb][:3]
                self.piernas += [(a, pa, self.vel()), (pb, b, self.vel())]
                self.viaje_yd += dist(a, pa) + dist(pb, b)
                self.accion("V", nb, viaje=True)
            else:
                self.piernas.append((a, b, self.vel()))
                self.viaje_yd += dist(a, b)
        self.pos = b

    def ir(self, b):
        """Viaja a b: la piedra si ahorra PIEDRA_AHORRA s o más, el barco si está en el otro continente,
        y el grifo si conviene; al llegar, el maestro de vuelo si hay uno que no conoces."""
        if self.pos == b:
            return
        v = self.vel()
        s, barco = self.v.entre(self.pos, b, v, self.nodos)
        if self.hogar and s > PIEDRA_AHORRA and self.t - self.piedra_t >= PIEDRA_S:
            h = self.hogar[1]
            sh, bh = self.v.entre(h, b, v, self.nodos)
            if sh + 15 + PIEDRA_AHORRA <= s:
                if self.grabar:
                    self.accion("P", 0, viaje=True)
                if h[0] != self.pos[0]:
                    self.cruces += 1
                self.piedra_t = self.t
                self.pasos += 1
                self.t += 15
                self.viaje_s += 15
                self.pos, barco = h, bh
        if barco:
            t, e1, e2 = barco
            self._mover(e1)
            self.t += BARCO_S
            self.viaje_s += BARCO_S
            self.pasos += 1
            self.cruces += 1
            self.pos = e2
            if self.grabar:
                self.accion("B", t, lugar=e2, viaje=True)
            self._aprender()
        self._mover(b)
        self._aprender()
        self._entrenar()

    def _aprender(self):
        """El maestro de vuelo a VUELO_YD de aquí que todavía no conoces: hablas con él."""
        for n, p, npc, pf in self.p.maestros.get((self.pos[0], int(self.pos[1] // 500), int(self.pos[2] // 500)), ()):
            if n not in self.nodos and dist(p, self.pos) <= VUELO_YD:
                self.nodos = self.nodos | {n}
                if npc:
                    s = self.v.pie(self.pos, pf, self.vel())
                    self.t += s + POR_CHARLA_S
                    self.viaje_s += s
                    self.pos = pf
                    self._parar(pf, self.w.zona(pf), "I")
                    if self.grabar:
                        self.accion("I", 0, lugar=pf, ref=npc)

    # -- experiencia ----------------------------------------------------------
    def ganar(self, xp, de):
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
            self._entrenar()

    def _entrenar(self):
        """1.7.2 (17): un paso de entrenar por cada dos niveles, la primera vez que la ruta pasa junto a un instructor de
        clase (antes, solo si subías de nivel con tres alrededor: 34 pasos del 1 al 20 y 3 del 20 al 60). Opcional y sin
        moverte: en el juego (AlDia.lua) solo se ofrece si el de TU clase te queda de paso."""
        par = self.L - self.L % 2
        if self.grabar and par >= 4 and par > self.entrenado and any(dist(p, self.pos) <= ENTRENA_YD for p in self.p.entrenadores):
            self.entrenado = par
            self.accion("T", 0, opcional=True)

    def accion(self, tipo, num, **k):
        k.update(tipo=tipo, num=num, nivel=self.L, pos=k.get("lugar") or self.pos, t=self.t)
        self.acciones.append(k)

    # -- qué se puede -----------------------------------------------------------
    def por_nivel(self, mi: Mision) -> bool:
        """¿Está a tu nivel? (su mínimo, ni muy arriba ni gris, y lo que hay que matar no te pasa de PELIGRO)"""
        L = self.L
        return L >= mi.desde and al_dia(L, mi.nivel)

    def previas(self, mi: Mision) -> bool:
        h = self.hechas
        for a in mi.antes:
            if a not in h:
                return False
        for g in mi.antes_una:
            if not any(a in h for a in g):
                return False
        return not mi.activa or any(a in self.registro for a in mi.activa)

    def disponible(self, mi: Mision) -> bool:
        q = mi.id
        if q in self.hechas or q in self.registro or q in self.excluidas or not self.por_nivel(mi):
            return False
        if self.L < INICIO_HASTA and mi.lejos_inicio:
            return False  # 1.5.6 (G3): la primera hora en la tierra de tu raza
        return self.previas(mi)

    # -- hacer --------------------------------------------------------------------
    def _parar(self, p, zona, que):
        """Cuenta la parada (para saber cuántos pasos dura cada estancia en una zona)."""
        if zona != self.z:
            if self.z is not None:
                self.estancias += 1
                if self.paradas <= CHICA:
                    self.chicas += 1
            self.z, self.paradas, self.parada = zona, 0, None
            self.saltadas = frozenset()
            # (volver a una zona de la que te acabas de ir: el ir y venir que nadie quiere)
            if zona not in CIUDADES:
                if zona in self.recientes:
                    self.vueltas += 1
                self.recientes = (self.recientes + (zona,))[-RECIENTES:]
        self.paradas += self.pasos
        self.pasos = 0
        if self.parada != (p, que):
            self.paradas += 1
            self.parada = (p, que)

    def aceptar(self, mi):
        if dist(mi.pdador, self.pos) > JUNTOS_YD:
            self.ir(mi.pdador)
        self._parar(self.pos, mi.zd, "AE")
        if mi.nivel <= gris(self.L):
            self.grises += 1
        self.registro[mi.id] = mi.todas
        self.t += POR_CHARLA_S
        self.ruta.append(("A", mi.id))
        g = mi.m.get("exclusiva") or 0
        if g > 0:
            for otra in self.p.grupo[g]:
                if otra != mi.id:
                    self.excluidas.add(otra)
        if self.grabar:
            self.accion("A", mi.id, ref=mi.dador, lugar=mi.pdador, z=mi.zd)
            if mi.sin_flecha:
                # (lo que pide sale de usar algo donde la misión dice: «Completa…» opcional, sin flecha)
                self.accion("H", 0, hechos=[(mi.id, None)], opcional=True, z=mi.zd)

    def entregar(self, mi):
        if dist(mi.preceptor, self.pos) > JUNTOS_YD:
            self.ir(mi.preceptor)
        self._parar(self.pos, mi.zr, "AE")
        del self.registro[mi.id]
        self.hechas.add(mi.id)
        self.t += POR_CHARLA_S
        self.cazadas = 0
        self.ruta.append(("E", mi.id))
        if self.grabar:
            self.accion("E", mi.id, ref=mi.receptor, lugar=mi.preceptor, z=mi.zr)
        self.ganar(mi.xp * factor_mision(self.L, mi.nivel), "mision")

    def hacer(self, mi, k):
        p = mi.punto[k]
        if dist(p, self.pos) > OBJETIVO_YD:
            self.ir(p)
        self._parar(self.pos, mi.zp[k], "H")
        faltan = self.registro[mi.id]
        self.registro[mi.id] = faltan - {k}
        self.ruta.append(("H", mi.id, k))
        if self.grabar:
            # (lo que se hace en la misma parada es un solo paso)
            u = self.acciones[-1] if self.acciones else None
            if u and u["tipo"] == "H" and not u.get("opcional") and u["pos"] == self.pos:
                u["juntos"].append((mi.id, k))
            else:
                self.accion("H", 0, juntos=[(mi.id, k)], z=mi.zp[k])
        for nv, n in mi.caza.get(k, ()):
            # la experiencia de matar lo que pide (o lo que suelta lo que pide)
            L = self.L
            self.t += n * POR_MUERTE_S * (1 + PELIGRO_COSTO * max(0.0, nv - L))
            self.ganar(n * xp_muerte(L, nv), "muertes")
        if self.grabar:
            self.acciones[-1 if self.acciones[-1]["tipo"] == "H" else -2]["t"] = self.t

    def cazar(self, objetivo, lugar=None):
        """Caza hasta el nivel objetivo, en `lugar` (c, x, y, radio, (nivel bajo, alto)); sin él, donde estás."""
        if self.L >= objetivo:
            return
        if lugar:
            self.ir(lugar[:3])
            self._parar(self.pos, self.w.zona(lugar[:3]), objetivo)
        self.ruta.append(("S", objetivo, lugar))
        while self.L < objetivo:
            falta = self.w.xp_nivel[self.L] - self.X
            dur = falta / (xp_muerte(self.L, self.L) * MARGEN) * CAZA_S
            self.t += dur
            self.t_caza += dur
            self.cazadas += 1
            if self.grabar:
                if lugar:
                    self.accion("S", self.L + 1, lugar=lugar[:3], radio=lugar[3], niveles=lugar[4], dur=dur)
                else:
                    self.accion("S", self.L + 1, dur=dur)
            self.ganar(falta / MARGEN + 1, "caza")

    def fijar_hogar(self, npc, p):
        if dist(p, self.pos) > JUNTOS_YD:
            self.ir(p)
        self._parar(self.pos, self.w.zona(p), "P")
        self.t += POR_CHARLA_S
        self.hogar = (npc, p)
        self.ruta.append(("P", npc, p))
        if self.grabar:
            self.accion("P", 1, ref=npc, lugar=p)

    def nodo(self, nd):
        """Hace un nodo de una ruta ya pensada."""
        t = nd[0]
        if t == "A":
            self.aceptar(self.p.misiones[nd[1]])
        elif t == "H":
            self.hacer(self.p.misiones[nd[1]], nd[2])
        elif t == "E":
            self.entregar(self.p.misiones[nd[1]])
        elif t == "S":
            self.cazar(nd[1], nd[2])
        else:
            self.fijar_hogar(nd[1], nd[2])

    # -- una estancia: todo lo que hay que hacer en una zona --------------------------
    def tareas(self, z) -> list:
        """Lo que se puede hacer en la zona z -> [(peso, tipo, misión, parte, lugar)]."""
        out, p = [], self.p
        for q, faltan in self.registro.items():
            mi = p.misiones[q]
            if not faltan:
                if mi.zr == z:
                    out.append((0.7, "E", q, 0, mi.preceptor))
            else:
                for k in faltan:
                    if mi.zp[k] == z:
                        out.append((1.0, "H", q, k, mi.punto[k]))
        if len(self.registro) < MAX_REGISTRO:
            # (un mandado a otra zona, solo si queda lugar de sobra)
            mandados = len(self.registro) < MAX_REGISTRO - 5
            for mi in p.por_zona.get(z, ()):
                if (mandados or mi.partes or mi.zr == z) and self.disponible(mi):
                    out.append((1.0, "A", mi.id, 0, mi.pdador))
        return out

    def valor(self, mi) -> float:
        L = self.L
        return mi.xp * factor_mision(L, mi.nivel) + sum(n * xp_muerte(L, nv) for l in mi.caza.values() for nv, n in l)

    def vale_tarea(self, tipo, q, k) -> float:
        """La experiencia que se le apunta a una tarea."""
        mi, L = self.p.misiones[q], self.L
        if tipo == "E":
            return mi.xp * factor_mision(L, mi.nivel)
        if tipo == "H":
            return (sum(n * xp_muerte(L, nv) for nv, n in mi.caza.get(k, ()))
                    + 0.7 * mi.xp * factor_mision(L, mi.nivel) / max(1, len(self.registro.get(q) or (1,))))
        return 0.6 * self.valor(mi)

    def ritmo(self) -> float:
        """La experiencia por segundo de cazar a tu nivel (la vara de lo que vale un viaje)."""
        return xp_muerte(self.L, self.L) * MARGEN / CAZA_S

    def _hogar_aqui(self, z):
        """En un pueblo con posada y varias misiones, tu hogar."""
        if self.hogar and dist(self.hogar[1], self.pos) < 1500:
            return
        n = sum(1 for mi in self.p.por_zona.get(z, ()) if self.disponible(mi))
        if n < HOGAR_N:
            return
        mejor = None
        for npc, p in self.p.posadas.get(z, ()):
            d = dist(p, self.pos)
            if d <= 300 and (mejor is None or d < mejor[0]):
                mejor = (d, npc, p)
        if mejor:
            self.fijar_hogar(mejor[1], mejor[2])

    def estancia(self, z) -> int:
        """Se queda en la zona z hasta acabar lo que vale la pena ahí -> cuántas paradas hizo."""
        n, saltadas = 0, set()
        while self.L < 60 and n < 400:
            ts = [x for x in self.tareas(z) if x[1:4] not in saltadas]
            if not ts:
                break
            mejor = None
            for peso, tipo, q, k, p in ts:
                s = self.tiempo(p)
                c = (s * peso, tipo != "E", q, k, tipo, p, s)
                if mejor is None or c < mejor:
                    mejor = c
            _, _, q, k, tipo, p, s = mejor
            if n and s > LEJOS_S:
                # lo más cercano ya queda lejos: ¿vale el viaje lo que hay por allá?
                junto = [x for x in ts if dist(x[4], p) <= JUNTO_YD]
                vale = sum(self.vale_tarea(x[1], x[2], x[3]) for x in junto)
                if vale < VALE_VIAJE * self.ritmo() * (1.5 * s + 45 * len(junto)):
                    saltadas.update(x[1:4] for x in junto)
                    continue
            self._tarea(tipo, q, k)
            if n == 0:
                self._hogar_aqui(z)
            self._de_paso()
            n += 1
        self.saltadas = frozenset(saltadas)
        return n

    def _tarea(self, tipo, q, k):
        mi = self.p.misiones[q]
        if tipo == "A":
            self.aceptar(mi)
        elif tipo == "E":
            self.entregar(mi)
        else:
            self.hacer(mi, k)

    def _de_paso(self):
        """Donde estás: lo que se entrega y se acepta (a JUNTOS_YD) y los objetivos (a OBJETIVO_YD)."""
        otra = True
        while otra:
            otra = False
            for q in sorted(self.registro):
                mi = self.p.misiones[q]
                faltan = self.registro[q]
                if not faltan:
                    if dist(mi.preceptor, self.pos) <= JUNTOS_YD:
                        self.entregar(mi)
                        otra = True
                else:
                    for k in sorted(faltan):
                        if dist(mi.punto[k], self.pos) <= OBJETIVO_YD:
                            self.hacer(mi, k)
                            otra = True
            for mi in self.p.dadores_cerca(self.pos):
                if len(self.registro) >= MAX_REGISTRO:
                    break
                if (mi.partes or mi.zr == mi.zd or len(self.registro) < MAX_REGISTRO - 5) and self.disponible(mi):
                    self.aceptar(mi)
                    otra = True

    def soltar(self, z):
        """Con el registro lleno, deja lo que ya no vale (gris) y, si hace falta, lo que menos da de otras zonas
        (se puede volver a tomar)."""
        sobra = len(self.registro) - (MAX_REGISTRO - 5)
        if sobra <= 0:
            return
        cand = []
        for q, faltan in self.registro.items():
            mi = self.p.misiones[q]
            if z not in ({mi.zr} if not faltan else {mi.zp[k] for k in faltan}):
                f = factor_mision(self.L, mi.nivel)
                cand.append((f >= GRIS_MIN, mi.xp * f * (2.0 if mi.partes and not faltan else 1.0), q))
        for bueno, _xp, q in sorted(cand)[:sobra]:
            if not bueno or len(self.registro) > MAX_REGISTRO - 3:
                del self.registro[q]

    # -- a dónde seguir -----------------------------------------------------------
    def zonas(self) -> list:
        """Las zonas a las que vale la pena ir -> [(valor por segundo, zona)], las mejores primero."""
        vale, trabajo, cerca = defaultdict(float), defaultdict(float), {}
        L = self.L

        def suma(z, xp, s, p):
            if z is None:
                return
            vale[z] += xp
            trabajo[z] += s
            d = self.tiempo(p)
            if z not in cerca or d < cerca[z]:
                cerca[z] = d
        for q, faltan in self.registro.items():
            mi = self.p.misiones[q]
            if not faltan:
                if ("E", q, 0) not in self.saltadas or mi.zr != self.z:
                    suma(mi.zr, self.vale_tarea("E", q, 0), 30, mi.preceptor)
            else:
                for k in faltan:
                    if ("H", q, k) not in self.saltadas or mi.zp[k] != self.z:
                        suma(mi.zp[k], self.vale_tarea("H", q, k), 60 + POR_MUERTE_S * sum(n for _, n in mi.caza.get(k, ())), mi.punto[k])
        for z, l in self.p.por_zona.items():
            for mi in l:
                if self.disponible(mi) and (("A", mi.id, 0) not in self.saltadas or z != self.z):
                    suma(z, 0.8 * self.valor(mi), 120 + POR_MUERTE_S * sum(n for x in mi.caza.values() for _, n in x), mi.pdador)
        out = []
        for z in vale:
            if z == self.z:
                continue
            s = cerca[z] + trabajo[z] + 60
            if cerca[z] > 1e6 or vale[z] < ZONA_VALE * self.w.xp_nivel[L]:
                continue
            if L < CRUZAR_DESDE and self.p.continente.get(z) != self.pos[0]:
                continue
            out.append((vale[z] / s, z))
        out.sort(key=lambda x: (-x[0], x[1]))
        # (cuántos niveles dan las zonas de este continente que valen la pena)
        self.hay = sum(vale[z] for _, z in out if self.p.continente.get(z) == self.pos[0]) / self.w.xp_nivel[L]
        return out


# -- el buscador: de todas las maneras de encadenar estancias, la mejor -----------------------------
def total_xp(w, L, X):
    if not hasattr(w, "_xp_total"):
        w._xp_total = {1: 0.0}
        for k in range(1, 60):
            w._xp_total[k + 1] = w._xp_total[k] + w.xp_nivel[k]
    return w._xp_total[L] + X


def costo_de(e: Jugador) -> float:
    """Lo que cuesta una ruta: su tiempo, y lo que no le gusta a un jugador, en segundos."""
    return (e.t + PESA_CAZA * e.t_caza + PESA_ESTANCIA * e.estancias + PESA_CHICA * e.chicas
            + PESA_VUELTA * e.vueltas + PESA_CRUCE * e.cruces + PESA_GRIS * e.grises)


def planear(plan: Plan, ver=None) -> Jugador:
    """Encadena estancias en zonas, del 1 al 60. Por cubos de avance (PASO_CUBO por nivel): de cada
    cubo quedan las ANCHO mejores rutas a medias (a lo más POR_ZONA en la misma zona) y cada una
    sigue por sus RAMAS mejores zonas, o cazando un nivel donde está."""
    w = plan.w
    e = Jugador(plan)
    e._de_paso()
    if e.z is None:
        e.z = w.zona(e.pos)
    e.estancia(e.z)
    cubos = defaultdict(list)
    sec = 0

    def meter(e):
        nonlocal sec
        credito = 0.0
        for q, faltan in e.registro.items():
            mi = plan.misiones[q]
            if al_dia(e.L, mi.nivel):
                credito += (CREDITO_LISTA if not faltan else CREDITO_LLEVA) * mi.xp
        av = e.L + (e.X + credito) / w.xp_nivel[min(59, e.L)]
        b = 60 * PASO_CUBO if e.L >= 60 else min(60 * PASO_CUBO - 1, int(av * PASO_CUBO))
        # (dentro del cubo, el que lleva más experiencia vale lo que tardaría en cazarla)
        Lb = max(1, min(59, b // PASO_CUBO))
        ritmo = xp_muerte(Lb, Lb) * MARGEN / CAZA_S / (1 + PESA_CAZA)
        j = costo_de(e)
        if e.L < 60:
            j -= (total_xp(w, e.L, e.X) + credito - total_xp(w, Lb, 0.0)) / ritmo
        sec += 1
        cubos[b].append((j, sec, e))

    meter(e)
    for b in range(0, 60 * PASO_CUBO):
        firmas, por_z, abiertas = set(), defaultdict(int), 0
        for _ronda in range(RONDAS):
            lista = sorted(cubos.pop(b, ()), key=lambda x: (x[0], x[1]))
            elegidos = []
            for _j, _s, e in lista:
                f = (e.z, e.L, round(e.X), len(e.hechas))
                if f in firmas or por_z[e.z] >= POR_ZONA or abiertas >= ANCHO:
                    continue
                firmas.add(f)
                por_z[e.z] += 1
                abiertas += 1
                elegidos.append(e)
            if not elegidos:
                break
            for e in elegidos:
                zs = e.zonas()
                for _v, z in zs[:RAMAS]:
                    n = e.copia()
                    n.soltar(z)
                    if n.estancia(z):
                        meter(n)
                if (e.cazadas < CAZAR_SEGUIDOS and e.hay < CAZAR_SI) or not zs:
                    n = e.copia()
                    n.cazar(n.L + 1, plan.lugar_caza(n.pos, n.L, n.z))
                    # (al subir, lo que se abrió en la misma zona)
                    if n.L < 60 and n.z is not None:
                        n.estancia(n.z)
                    meter(n)
            if ver and _ronda == 0 and b % (5 * PASO_CUBO) == 0:
                e = elegidos[0]
                ver(f"  nivel {e.L}: {e.t / 3600:.1f} h, {e.estancias} estancias ({e.chicas} chicas), {len(lista)} rutas")
        cubos.pop(b, None)
    return min(cubos[60 * PASO_CUBO], key=lambda x: (x[0], x[1]))[2]


def limpiar(ruta) -> list:
    """Sin las misiones que se tomaron y no se entregan (y lo que se hizo de ellas); de una que se soltó y se
    volvió a tomar, solo la última vez."""
    entregadas = {nd[1] for nd in ruta if nd[0] == "E"}
    ultima = {nd[1]: i for i, nd in enumerate(ruta) if nd[0] == "A"}
    return [nd for i, nd in enumerate(ruta) if nd[0] not in ("A", "H") or (nd[1] in entregadas and i >= ultima[nd[1]])]


def depurar(ruta) -> list:
    """Dos pedazos de ruta pegados: lo que se toma, se hace o se entrega dos veces, solo la primera."""
    tomadas, hechas, entregadas, out = set(), set(), set(), []
    for nd in ruta:
        q = nd[1] if nd[0] in "AHE" else None
        if nd[0] == "A":
            if q in tomadas:
                continue
            tomadas.add(q)
        elif nd[0] == "H":
            if nd[1:] in hechas:
                continue
            hechas.add(nd[1:])
        elif nd[0] == "E":
            if q in entregadas:
                continue
            entregadas.add(q)
        out.append(nd)
    return limpiar(out)


# -- la pulida: la ruta ya pensada, mejorada poco a poco --------------------------------------------
class Pulidor:
    """Toma una ruta (nodos de Jugador) y la mejora mientras baje su costo: mete misiones que quedaron fuera donde
    la ruta ya pasa, cambia de lugar las que estorban (una entrega espera a que vuelvas a pasar), quita las que no
    valen su viaje, acomoda el orden de las paradas y junta estancias en la misma zona. Cada cambio se juega
    entero (evaluar): solo se queda si la ruta de verdad sale mejor."""

    def __init__(self, plan: Plan, ruta, ver=None):
        self.p, self.w, self.ver = plan, plan.w, ver
        self.pie = plan.viajes.pie
        # quién depende de quién (una misión -> las que la piden antes)
        self.abre = defaultdict(set)
        for q, mi in plan.misiones.items():
            for a in mi.antes:
                self.abre[a].add(q)
            for g in mi.antes_una:
                for a in g:
                    self.abre[a].add(q)
            for a in mi.activa:
                self.abre[a].add(q)
        self.n_eval, self.ruta, self.marcas = 0, [], []
        self.azar = random.Random(plan.raza + plan.faccion)
        self.poner(limpiar(ruta))

    # -- evaluar --------------------------------------------------------------
    def _seguir(self, j, nd) -> bool:
        """Un nodo más; False si no se puede (previas, registro lleno, muy pronto para cruzar...)."""
        t = nd[0]
        if t == "A":
            mi = self.p.misiones[nd[1]]
            if mi.id in j.hechas or mi.id in j.registro or mi.id in j.excluidas or len(j.registro) >= MAX_REGISTRO:
                return False
            if j.L < mi.desde:
                subir(j, mi.desde)
            if (j.L < INICIO_HASTA and mi.lejos_inicio) or not j.previas(mi):
                return False
        elif t == "H":
            f = j.registro.get(nd[1])
            if f is None or nd[2] not in f:
                return False
        elif t == "E":
            if j.registro.get(nd[1], True):
                return False
        c = j.cruces
        j.nodo(nd)
        return j.cruces == c or j.L >= CRUZAR_DESDE

    def evaluar(self, ruta, det=False):
        """Juega la ruta -> Jugador | None si no se puede. Lo que no cambió de la ruta de ahora no se vuelve a jugar."""
        self.n_eval += 1
        k = 0
        for x, y in zip(ruta, self.ruta):
            if x is not y and x != y:
                break
            k += 1
        i = min(k // MARCA_N, len(self.marcas) - 1)
        if i >= 0:
            j = self.marcas[i].copia()
            i *= MARCA_N
        else:
            j, i = Jugador(self.p), 0
        P, LV, Z = (self.j.P[:i], self.j.LV[:i], self.j.Z[:i]) if det and i else ([], [], [])
        n = i
        for nd in ruta[i:] if i else ruta:
            if j.L >= 60:
                break
            if not self._seguir(j, nd):
                return None
            n += 1
            if det:
                P.append(j.pos)
                LV.append(j.L)
                Z.append(j.z)
        j.hasta = n
        subir(j, 60)
        if det:
            j.P, j.LV, j.Z = P, LV, Z
        return j

    def costo(self, j) -> float:
        if j is None:
            return 1e12
        c = costo_de(j)
        total = j.xp_mision + j.xp_muertes + j.xp_caza
        c += (CAZA_PASA * max(0.0, j.xp_caza / total - CAZA_META) + META_PASA * max(0, j.cruces - CRUCES_META)
              + META_PASA * max(0, j.estancias - ESTANCIAS_META) + META_PASA * max(0, j.chicas - CHICAS_META))
        return c

    def poner(self, ruta):
        j = self.evaluar(ruta, det=True)
        if j is None:
            raise SystemExit("guias: la ruta de partida no se puede jugar")
        n = limpiar(ruta[:j.hasta])
        if len(n) != j.hasta:
            ruta = n
            j = self.evaluar(ruta, det=True)
            n = n[:j.hasta]
        self.ruta, self.j, self.c = n, j, self.costo(j)
        self.lug = [self.lugar(nd) for nd in n]
        self.hechas = {nd[1] for nd in n if nd[0] == "E"}
        # (cada MARCA_N nodos, el jugador como iba: evaluar empieza ahí)
        self.marcas, x = [], Jugador(self.p)
        for i, nd in enumerate(n):
            if i % MARCA_N == 0:
                x.ruta = []
                self.marcas.append(x.copia())
            self._seguir(x, nd)

    def probar(self, ruta, gana=5.0) -> bool:
        """¿Sale mejor? Entonces se queda."""
        j = self.evaluar(ruta)
        if self.costo(j) < self.c - gana:
            self.poner(ruta)
            return True
        return False

    # -- lugares -------------------------------------------------------------------
    def lugar(self, nd):
        t = nd[0]
        if t == "A":
            return self.p.misiones[nd[1]].pdador
        if t == "E":
            return self.p.misiones[nd[1]].preceptor
        if t == "H":
            return self.p.misiones[nd[1]].punto[nd[2]]
        if t == "S":
            return nd[2][:3] if nd[2] else None
        return nd[2]

    def zona_de(self, nd):
        t = nd[0]
        if t in "AEH":
            mi = self.p.misiones[nd[1]]
            return mi.zd if t == "A" else mi.zr if t == "E" else mi.zp[nd[2]]
        p = self.lugar(nd)
        return self.w.zona(p) if p else None

    # -- meter una misión -------------------------------------------------------------
    def _metidas(self, q, ruta, j, lug, n=3):
        """Las mejores maneras de meter la misión q en la ruta (que no la trae) -> [ruta nueva]."""
        mi = self.p.misiones[q]
        N = len(ruta)
        pos_e, pos_a = {}, {}
        for i, nd in enumerate(ruta):
            if nd[0] == "E":
                pos_e[nd[1]] = i
            elif nd[0] == "A":
                pos_a[nd[1]] = i
        # el hueco g va antes del nodo g (0..N): desde dónde y hasta dónde puede ir
        lo, hi = 0, N
        for a in mi.antes:
            if a not in pos_e:
                return []
            lo = max(lo, pos_e[a] + 1)
        for g in mi.antes_una:
            l = [pos_e[a] for a in g if a in pos_e]
            if not l:
                return []
            lo = max(lo, min(l) + 1)
        hiA = N
        if mi.activa:
            l = [(pos_a[a], pos_e.get(a, N)) for a in mi.activa if a in pos_a]
            if not l:
                return []
            lo, hiA = max(lo, l[0][0] + 1), l[0][1]
        for d in self.abre.get(q, ()):
            if d in pos_a:
                otra = any(a != q and a in pos_e and pos_e[a] < pos_a[d] for g in self.p.misiones[d].antes_una if q in g for a in g)
                if not otra:
                    hi = min(hi, pos_a[d])
        LV, Z, P = j.LV, j.Z, j.P
        while lo < N and lo < hi and (LV[lo - 1] if lo else 1) < mi.desde:
            lo += 1
        fin = lo
        while fin < hi and al_dia(LV[fin] if fin < N else 60, mi.nivel):
            fin += 1
        hi = min(hi, fin)
        if lo > hi:
            return []

        def costos(p, z, yd, hasta):
            """[(costo, hueco)] de pasar por p: lo que se alarga el camino (los METER_N huecos con menos rodeo en recta)."""
            out, lejos = [], []
            for g in range(lo, hasta + 1):
                a = P[g - 1] if g else self.p.inicio
                if a[0] != p[0]:
                    continue
                da = dist(a, p)
                if da <= yd:
                    out.append((0.0, g))
                    continue
                b = lug[g] if g < N else None
                lejos.append((da if b is None or b[0] != p[0] else da + dist(p, b) - dist(a, b), g, a, b))
            lejos.sort(key=lambda x: (x[0], x[1]))
            for _r, g, a, b in lejos[:METER_N]:
                v = MONTADO if (LV[g - 1] if g else 1) >= 40 else A_PIE
                c = self.pie(a, p, v)
                if b is not None and b[0] == p[0]:
                    c += self.pie(p, b, v) - self.pie(a, b, v)
                if z not in (Z[g - 1] if g else z, Z[g] if g < N else z):
                    c += 2 * PESA_ESTANCIA + PESA_CHICA
                out.append((c, g))
            out.sort()
            return out
        cA = costos(mi.pdador, mi.zd, JUNTOS_YD, min(hi, hiA))[:10]
        cE = costos(mi.preceptor, mi.zr, JUNTOS_YD, hi)[:14]
        if not cA or not cE:
            return []
        cH = {k: costos(pt, mi.zp[k], OBJETIVO_YD, hi) for k, pt in mi.partes}
        combos = []
        for ca, ga in cA:
            for ce, ge in cE:
                if ge < ga:
                    continue
                tot, lug_h = ca + ce, []
                for k, l in cH.items():
                    m = next(((c, g) for c, g in l if ga <= g <= ge), None)
                    if m is None:
                        # (en el mismo hueco: ida y vuelta desde quien la da)
                        m = (2 * self.pie(mi.pdador, mi.punto[k], A_PIE), ge)
                    tot += m[0]
                    lug_h.append((m[1], k))
                combos.append((tot, ga, ge, tuple(lug_h)))
        combos.sort()
        out, vistas = [], set()
        for tot, ga, ge, hs in combos:
            if (ga, ge) in vistas or tot > METER_TOPE:
                continue
            vistas.add((ga, ge))
            pone = defaultdict(list)
            pone[ga].append(("A", q))
            for g, k in sorted(hs):
                pone[g].append(("H", q, k))
            pone[ge].append(("E", q))
            nueva = []
            for g in range(N + 1):
                nueva += pone.get(g, ())
                if g < N:
                    nueva.append(ruta[g])
            out.append(nueva)
            if len(out) >= n:
                break
        return out

    def faltantes(self, q, visto=()) -> list | None:
        """Lo que falta hacer antes de q (y q al final), en orden; None si no se puede."""
        mi = self.p.misiones.get(q)
        if mi is None or q in visto or len(visto) > 12:
            return None
        out, visto = [], visto + (q,)

        def una(g):
            if any(a in self.hechas or a in out for a in g):
                return True
            l = [x for x in (self.faltantes(a, visto) for a in g) if x is not None]
            if not l:
                return False
            out.extend(a for a in min(l, key=lambda x: (len(x), x)) if a not in out)
            return True
        for g in [(a,) for a in mi.antes] + list(mi.antes_una) + ([mi.activa] if mi.activa else []):
            if not una(g):
                return None
        return out + [q]

    def meter(self, q) -> bool:
        """Mete la misión q (con lo que le falta antes), y lo que abre, si al final conviene."""
        lista = self.faltantes(q)
        if not lista or len(lista) > CADENA_N:
            return False
        ruta, j, lug, c, pone = self.ruta, self.j, self.lug, self.c, set()

        def una(x):
            nonlocal ruta, j, lug, c
            mejor = None
            for r in self._metidas(x, ruta, j, lug):
                jr = self.evaluar(r, det=True)
                if jr is not None and jr.hasta == len(r) and (mejor is None or self.costo(jr) < mejor[0]):
                    mejor = (self.costo(jr), r, jr)
            return mejor
        for x in lista:
            m = una(x)
            if m is None or m[0] > self.c + CADENA_PIERDE:
                return False
            c, ruta, j = m
            lug = [self.lugar(nd) for nd in ruta]
            pone.add(x)
        # lo que abre
        while c >= self.c - 5 and len(pone) < CADENA_N:
            sig = {d for x in pone for d in self.abre.get(x, ()) if d in self.p.misiones and d not in pone and d not in self.hechas
                   and all(a in self.hechas or a in pone for a in self.p.misiones[d].antes)}
            op = [(m, d) for d in sorted(sig) for m in (una(d),) if m is not None]
            if not op:
                return False
            m, d = min(op, key=lambda x: (x[0][0], x[1]))
            if m[0] > self.c + CADENA_PIERDE:
                return False
            c, ruta, j = m
            lug = [self.lugar(nd) for nd in ruta]
            pone.add(d)
        if c < self.c - 5:
            self.poner(ruta)
            return True
        return False

    def pase_meter(self) -> int:
        n = 0
        for q, mi in sorted(self.p.misiones.items(), key=lambda x: (x[1].nivel, x[0])):
            if q not in self.hechas and mi.desde < 60:
                n += self.meter(q)
        return n

    # -- cambiar de lugar y quitar ---------------------------------------------------------
    def sin(self, q):
        return [nd for nd in self.ruta if nd[0] not in "AHE" or nd[1] != q]

    def con_ella(self, q) -> set:
        """q y lo que no se puede hacer sin ella (de lo que trae la ruta)."""
        fuera = {q}
        while True:
            mas = set()
            for d in self.hechas - fuera:
                mi = self.p.misiones[d]
                if any(a in fuera for a in mi.antes) or any(all(a in fuera or a not in self.hechas for a in g) for g in mi.antes_una) \
                        or (mi.activa and all(a in fuera or a not in self.hechas for a in mi.activa)):
                    mas.add(d)
            if not mas:
                return fuera
            fuera |= mas

    def pase_mover(self) -> int:
        n = 0
        for q in sorted(self.hechas):
            if q not in self.hechas:
                continue
            # ponerla en otro lado, o quitarla (con lo que depende de ella): lo que más convenga
            r0, fuera, mejor = self.sin(q), self.con_ella(q), None
            ops = [r for r in self._metidas(q, r0, self._jugar_sin(q), [self.lugar(nd) for nd in r0], 3) if r != self.ruta]
            if len(fuera) <= 6:
                ops.append([nd for nd in self.ruta if nd[0] not in "AHE" or nd[1] not in fuera])
            for r in ops:
                c = self.costo(self.evaluar(r))
                if c < self.c - 5 and (mejor is None or c < mejor[0]):
                    mejor = (c, r)
            if mejor:
                self.poner(mejor[1])
                n += 1
        return n

    def _jugar_sin(self, q):
        """Los datos de la ruta sin q (para saber por dónde pasa): los de la ruta de ahora sin sus nodos."""
        j = object.__new__(Jugador)
        keep = [i for i, nd in enumerate(self.ruta) if nd[0] not in "AHE" or nd[1] != q]
        j.P = [self.j.P[i] for i in keep]
        j.LV = [self.j.LV[i] for i in keep]
        j.Z = [self.j.Z[i] for i in keep]
        return j

    def pase_cazas(self) -> int:
        n = 0
        for i in range(len(self.ruta) - 1, -1, -1):
            if i < len(self.ruta) and self.ruta[i][0] in "SP":
                n += self.probar(self.ruta[:i] + self.ruta[i + 1:], 0.0)
        return n

    # -- el orden de las paradas ---------------------------------------------------------------
    def antes_que(self, x, y) -> bool:
        """¿El nodo x tiene que ir antes que y?"""
        if x[0] in "SP" or y[0] in "SP":
            return False
        if x[1] == y[1]:
            return x[0] == "A" or y[0] == "E"
        if x[0] == "E" and y[0] == "A":
            mi = self.p.misiones[y[1]]
            return x[1] in mi.antes or any(x[1] in g for g in mi.antes_una)
        if x[0] == "A" and y[0] == "A":
            return x[1] in self.p.misiones[y[1]].activa
        if x[0] == "A" and y[0] == "E":
            return y[1] in self.p.misiones[x[1]].activa
        return False

    def pase_orden(self) -> int:
        """Or-opt y 2-opt: mueve tramos cortos, o les da la vuelta, si el camino sale más corto."""
        n = 0
        for largo in (1, 2, 3, 5, 8):
            i = 0
            while i + largo <= len(self.ruta):
                if self._mover_tramo(i, largo):
                    n += 1
                else:
                    i += 1
        i = 0
        while i < len(self.ruta) - 2:
            if self._voltear(i):
                n += 1
            else:
                i += 1
        return n

    def _t(self, a, b, v):
        if a is None or b is None or a[0] != b[0]:
            return 0.0 if a is None or b is None else 1e5
        if dist(a, b) > 6000:
            return dist(a, b) / v
        return self.pie(a, b, v)

    def _mover_tramo(self, i, largo) -> bool:
        ruta, lug = self.ruta, self.lug
        N = len(ruta)
        k = i + largo
        v = MONTADO if self.j.LV[i] >= 40 else A_PIE
        antes = lug[i - 1] if i else self.p.inicio
        seg = ruta[i:k]
        a, b = lug[i], lug[k - 1]
        if a is None or b is None or antes is None:
            return False
        sig = lug[k] if k < N else None
        quita = self._t(antes, a, v) + self._t(b, sig, v) - self._t(antes, sig, v)
        if quita < 10:
            return False
        ops = []
        # hacia adelante
        for m in range(k, min(N, k + ORDEN_N)):
            if any(self.antes_que(x, ruta[m]) for x in seg):
                break
            s = lug[m + 1] if m + 1 < N else None
            pone = self._t(lug[m], a, v) + self._t(b, s, v) - self._t(lug[m], s, v)
            if pone < quita - 10:
                ops.append((pone - quita, m, 1))
        # hacia atrás
        for m in range(i - 1, max(-1, i - 1 - ORDEN_N), -1):
            if any(self.antes_que(ruta[m], x) for x in seg):
                break
            pr = lug[m - 1] if m else self.p.inicio
            pone = self._t(pr, a, v) + self._t(b, lug[m], v) - self._t(pr, lug[m], v)
            if pone < quita - 10:
                ops.append((pone - quita, m, 0))
        ops.sort()
        for _d, m, ade in ops[:2]:
            r = ruta[:i] + ruta[k:m + 1] + seg + ruta[m + 1:] if ade else ruta[:m] + seg + ruta[m:i] + ruta[k:]
            if self.probar(r):
                return True
        return False

    def _voltear(self, i) -> bool:
        ruta, lug = self.ruta, self.lug
        N = len(ruta)
        antes = lug[i - 1] if i else self.p.inicio
        v = MONTADO if self.j.LV[i] >= 40 else A_PIE
        ops = []
        for k in range(i + 1, min(N, i + ORDEN_N // 2)):
            if any(self.antes_que(ruta[x], ruta[k]) for x in range(i, k)):
                break
            sig = lug[k + 1] if k + 1 < N else None
            d = self._t(antes, lug[k], v) + self._t(lug[i], sig, v) - self._t(antes, lug[i], v) - self._t(lug[k], sig, v)
            if d < -10:
                ops.append((d, k))
        ops.sort()
        for _d, k in ops[:2]:
            if self.probar(ruta[:i] + ruta[i:k + 1][::-1] + ruta[k + 1:]):
                return True
        return False

    # -- juntar estancias ---------------------------------------------------------------------
    def bloques(self) -> list:
        """[(zona, desde, hasta)] de la ruta: los nodos seguidos en la misma zona."""
        out = []
        for i, nd in enumerate(self.ruta):
            z = self.zona_de(nd) if nd[0] != "P" else None
            if z is None:
                if out:
                    out[-1][2] = i + 1
                else:
                    out.append([z, i, i + 1])
            elif out and (out[-1][0] == z or out[-1][0] is None):
                out[-1][0] = z
                out[-1][2] = i + 1
            else:
                out.append([z, i, i + 1])
        return out

    def pase_juntar(self) -> int:
        """Una estancia chica (o cualquiera) se pega a otra de la misma zona, antes o después."""
        n, i = 0, 0
        bl = self.bloques()
        while i < len(bl):
            z, a, b = bl[i]
            hecho = False
            for k in range(i + 1, min(len(bl), i + JUNTAR_N)):
                if bl[k][0] != z:
                    continue
                _z, c, d = bl[k]
                R = self.ruta
                for r in (R[:a] + R[b:c] + R[a:b] + R[c:],            # la de ahora, para después
                          R[:b] + R[c:d] + R[b:c] + R[d:]):           # la otra, para ahora
                    if self.probar(r):
                        hecho = True
                        break
                if not hecho:
                    # o solo lo que se deja: las entregas y lo suelto de este bloque, con el de después
                    hecho = self._pasar(a, b, c) or self._traer(b, c, d)
                break
            if hecho:
                n += 1
                bl = self.bloques()
                i = max(0, i - 1)
            else:
                i += 1
        return n

    def _pasar(self, a, b, c) -> bool:
        """Del bloque a..b, lo que nadie necesita antes de c se pasa a c."""
        R = self.ruta
        mueve, queda = [], []
        resto = R[b:c]
        for nd in reversed(R[a:b]):
            if nd[0] in "SP" or any(self.antes_que(nd, x) for x in resto) or any(self.antes_que(nd, x) for x in queda):
                queda.insert(0, nd)
            else:
                mueve.insert(0, nd)
        if not mueve or not queda and len(mueve) == b - a:
            return False
        return self.probar(R[:a] + queda + resto + mueve + R[c:])

    def _traer(self, b, c, d) -> bool:
        """Del bloque c..d, lo que se puede hacer ya se trae a b."""
        R = self.ruta
        trae, queda = [], []
        medio = R[b:c]
        for nd in R[c:d]:
            if nd[0] in "SP" or any(self.antes_que(x, nd) for x in medio) or any(self.antes_que(x, nd) for x in queda):
                queda.append(nd)
            else:
                trae.append(nd)
        if not trae or not queda:
            return False
        return self.probar(R[:b] + trae + medio + queda + R[d:])

    # -- otra estancia ------------------------------------------------------------------------------
    def pase_estancias(self) -> int:
        """En cada cambio de zona: ¿y si te quedas a hacer lo que falta aquí, o pasas antes por una zona que tiene
        misiones que la ruta no hace?"""
        n, i = 0, 0
        while True:
            bl = self.bloques()
            if i >= len(bl):
                return n
            fin = bl[i][2]
            e = Jugador(self.p)
            for nd in self.ruta[:fin]:
                if nd[0] == "A":
                    subir(e, self.p.misiones[nd[1]].desde)
                e.nodo(nd)
            if e.L >= 60:
                return n
            falta = defaultdict(float)
            for z, l in self.p.por_zona.items():
                for mi in l:
                    if mi.id not in self.hechas and e.disponible(mi):
                        falta[z] += e.valor(mi)
            zs = sorted((z for z in falta if falta[z] >= ZONA_VALE * self.w.xp_nivel[e.L]
                         and (e.L >= CRUZAR_DESDE or self.p.continente.get(z) == e.pos[0])),
                        key=lambda z: (-falta[z], z))[:ESTANCIAS_N]
            if e.z in falta and e.z not in zs:
                zs.append(e.z)
            hecho = False
            for z in zs:
                x = e.copia()
                x.estancia(z)
                if self.probar(depurar(x.ruta + self.ruta[fin:])):
                    hecho = True
                    n += 1
                    break
            if not hecho:
                i += 1

    # -- deshacer un pedazo y volverlo a armar --------------------------------------------------------
    def recolocar(self, qs, tope=16, mas=(), techo=None) -> bool:
        """Quita las misiones qs (y lo que depende de ellas) y las vuelve a meter, una por una, donde mejor quedan; y
        prueba `mas` (que la ruta no hace). Se queda si sale mejor (o si no pasa de `techo`)."""
        fuera = set()
        for q in qs:
            fuera |= self.con_ella(q)
        if not fuera or len(fuera) > tope:
            return False
        ruta = [nd for nd in self.ruta if nd[0] not in "AHE" or nd[1] not in fuera]
        j = self.evaluar(ruta, det=True)
        if j is None or j.hasta < len(ruta):
            return False
        c, lug = self.costo(j), [self.lugar(nd) for nd in ruta]
        orden = {nd[1]: i for i, nd in enumerate(self.ruta) if nd[0] == "A"}
        for q in sorted(fuera, key=lambda q: orden[q]) + list(mas):
            mejor = None
            for r in self._metidas(q, ruta, j, lug):
                jr = self.evaluar(r, det=True)
                if jr is not None and jr.hasta == len(r) and (mejor is None or self.costo(jr) < mejor[0]):
                    mejor = (self.costo(jr), r, jr)
            abre = any(d in fuera for d in self.abre.get(q, ()))
            if mejor and (mejor[0] < c or abre):
                c, ruta, j = mejor
                lug = [self.lugar(nd) for nd in ruta]
        if c < (self.c - 5 if techo is None else techo):
            self.poner(limpiar(ruta))
            return True
        return False

    def pase_recolocar(self) -> int:
        """Las estancias chicas."""
        n = 0
        for _ in range(2):
            i = 0
            while True:
                bl = self.bloques()
                if i >= len(bl):
                    break
                _z, a, b = bl[i]
                qs = {nd[1] for nd in self.ruta[a:b] if nd[0] in "AHE"}
                if len(qs) <= 8 and self.recolocar(qs):
                    n += 1
                else:
                    i += 1
        return n

    def pase_azar(self) -> int:
        """Pedazos al azar: misiones del mismo rumbo, o seguidas en la ruta, y alguna de ahí que no se hace. Al
        principio se acepta quedar un poco peor (AZAR_PEOR), para poder salir de un mal acomodo; al final gana lo mejor."""
        n, M, azar, mejor = 0, self.p.misiones, self.azar, (self.c, self.ruta)
        for k in range(AZAR_N):
            q0 = azar.choice(sorted(self.hechas))
            m0 = M[q0]

            def lejos(q):
                return min(dist(M[q].pdador, m0.pdador), dist(M[q].preceptor, m0.preceptor), dist(M[q].pdador, m0.preceptor)), q
            if azar.random() < 0.5:
                qs = sorted(self.hechas, key=lejos)[:azar.randint(2, 9)]
            else:
                i = next(i for i, nd in enumerate(self.ruta) if nd == ("A", q0))
                qs = {nd[1] for nd in self.ruta[i:i + azar.randint(4, 20)] if nd[0] in "AHE"}
            mas = [q for q in sorted((q for q in M if q not in self.hechas and lejos(q)[0] < 1500), key=lejos)
                   if (self.faltantes(q) or [0, 0])[0] == q][:3]
            techo = min(self.c - 5 if k >= 0.8 * AZAR_N else 1e12, mejor[0] + AZAR_PEOR * (1 - k / AZAR_N))
            if self.recolocar(qs, mas=mas, techo=techo):
                n += 1
                if self.c < mejor[0]:
                    mejor = (self.c, self.ruta)
        if self.c > mejor[0]:
            self.poner(mejor[1])
        return n

    # -- todo ------------------------------------------------------------------------------------
    def pulir(self, vueltas=None):
        for v in range(vueltas or PULIR_VUELTAS):
            c0 = self.c
            hizo = {}
            for nombre in ("estancias", "meter", "mover", "orden", "juntar", "recolocar", "azar", "cazas"):
                hizo[nombre] = getattr(self, "pase_" + nombre)()
                if self.ver:
                    j = self.j
                    tot = j.xp_mision + j.xp_muertes + j.xp_caza
                    self.ver(f"  pulir {v + 1} {nombre}: {hizo[nombre]} cambios; {j.t / 3600:.1f} h, viaje {j.viaje_s / 3600:.1f}, "
                             f"{len(self.hechas)} misiones, caza {100 * j.xp_caza / tot:.1f} %, {j.estancias} estancias "
                             f"({j.chicas} chicas), {j.cruces} cruces, costo {self.c / 3600:.2f}, {self.n_eval} pruebas")
            if c0 - self.c < 300:
                break
        return self.ruta


def subir(j: Jugador, hasta):
    """Caza hasta un nivel, cerca de donde estás."""
    while j.L < hasta:
        j.cazar(j.L + 1, j.p.lugar_caza(j.pos, j.L, j.z))


def rehacer(plan: Plan, ruta, grabar=False) -> Jugador:
    """Juega una ruta ya pensada. Si al aceptar una misión te falta nivel, caza ahí cerca hasta tenerlo; al
    final, hasta el 60."""
    j = Jugador(plan, grabar)
    for nd in ruta:
        if j.L >= 60:
            break
        if nd[0] == "A":
            subir(j, plan.misiones[nd[1]].desde)
        j.nodo(nd)
    subir(j, 60)
    if grabar:
        for a in j.acciones:
            # las partes de cada misión que se hacen en la misma parada: todas (None) o cuáles
            if a.get("juntos"):
                por_q = {}
                for q, k in a["juntos"]:
                    por_q.setdefault(q, []).append(k)
                a["hechos"] = [(q, None if set(ks) == plan.misiones[q].todas else sorted(ks)) for q, ks in por_q.items()]
    return j


@contextlib.contextmanager
def con(**k):
    """Con estas constantes."""
    g = globals()
    antes = {x: g[x] for x in k}
    g.update(k)
    try:
        yield
    finally:
        g.update(antes)


def jugar(plan: Plan, haz, ver=None):
    """Una ruta entera, pensada con las constantes de un haz y pulida -> (costo, ruta)."""
    with con(**haz):
        ruta = planear(plan, ver).ruta
    for fase in FASES:
        with con(**fase):
            p = Pulidor(plan, ruta, ver)
            ruta = p.pulir()
            c = p.c
    return c, ruta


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
    luego = []  # (1.7.2: un paso de entrenar nunca parte en dos lo que se hace junto: va detrás)
    def cerrar():
        nonlocal grupo
        if grupo:
            out.append((grupo[0][0], grupo[0][1], " ".join(tok for g in grupo for tok in g[2]),
                        max(g[5] for g in grupo), sum(g[6] for g in grupo)))
        grupo = []
        out.extend(luego)
        luego.clear()
    # 1.5.9: la zona de cada paso; lo que es solo viaje (vuelo, barco, piedra) va en la zona a la que te lleva
    sig = None
    for a in reversed(acciones):
        if a.get("viaje"):
            a["zona"] = sig
        else:
            a["zona"] = sig = a.get("z") or (w.zona(a["pos"]) if a["pos"] and a["pos"][0] in CONTINENTES else sig)
    for a in acciones:
        toks = tokens(a, plan)
        if not toks:
            continue
        clase = "AE" if a["tipo"] in ("A", "E") else a["tipo"]
        z = a["zona"]
        if clase == "T" and grupo:
            luego.append((z, a["nivel"], toks[0], a.get("t") or 0.0, 0.0))
            continue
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
    zona_ant = nivel_ant = None
    t_ant = 0.0
    for z, nivel, l, t_fin, caza in filas:
        if cortes and nivel >= cortes[0] and actual and (z != zona_ant or nivel >= cortes[0] + 2):
            guias.append(actual)
            actual = []
            while cortes and nivel >= cortes[0]:
                cortes.pop(0)
            zona_ant = None
        # (en una estancia larga, otra línea con la misma zona cada vez que subes: el motor sabe para qué nivel es cada paso)
        if z and (z != zona_ant or nivel != nivel_ant):
            actual.append(("Z", z, nivel))
            zona_ant, nivel_ant = z, nivel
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
def de_fondo():
    """Con menos prioridad: la PC se sigue pudiendo usar."""
    if sys.platform == "win32":
        import ctypes
        k = ctypes.windll.kernel32
        k.GetCurrentProcess.restype = ctypes.c_void_p
        k.SetPriorityClass(ctypes.c_void_p(k.GetCurrentProcess()), 0x4000)
    elif hasattr(os, "nice"):
        os.nice(10)


def una_ruta(tarea):
    """(un proceso) -> (número de la lista, costo, ruta)"""
    i, caminos, haz = tarea
    w = una_ruta.mundo = getattr(una_ruta, "mundo", None) or Mundo(caminos=caminos)
    rid, raza, fac, _corto, inicio = LISTA[i]
    c, ruta = jugar(Plan(w, rid, raza, fac, inicio), haz)
    return i, c, ruta


def guardadas(w: Mundo) -> dict:
    """Las rutas ya pensadas (tools/guias_rutas.json), sin lo que los datos de hoy ya no dejen -> {número de la lista: ruta}"""
    if not RUTAS.exists():
        return {}
    def tupla(x):
        return tuple(tupla(y) for y in x) if isinstance(x, list) else x
    todas, out = json.loads(RUTAS.read_text(encoding="utf-8")), {}
    for i, (rid, raza, fac, corto, inicio) in enumerate(LISTA):
        ruta = [tupla(nd) for nd in todas.get(f"{fac}/{corto}") or ()]
        M = Plan(w, rid, raza, fac, inicio).misiones if ruta else {}
        while ruta:
            hechas = {nd[1] for nd in ruta if nd[0] == "E"}
            mal = {q for q in hechas if q not in M or any(a not in hechas for a in M[q].antes)
                   or any(not any(a in hechas for a in g) for g in M[q].antes_una)
                   or {nd[2] for nd in ruta if nd[0] == "H" and nd[1] == q} != set(M[q].todas)}
            if not mal:
                out[i] = ruta
                break
            print(f"  {fac}/{corto}: fuera de la ruta {sorted(mal)}")
            ruta = [nd for nd in ruta if nd[0] not in "AHE" or nd[1] not in mal]
    return out


def guardar(rs: dict):
    """{número de la lista: ruta} -> tools/guias_rutas.json, una raza por línea"""
    RUTAS.write_bytes(("{\n" + ",\n".join(f'"{LISTA[i][2]}/{LISTA[i][3]}": ' + json.dumps(rs[i], separators=(",", ":"))
                                          for i in sorted(rs)) + "\n}\n").encode("utf-8"))


def rutas(w: Mundo, solo=None, pensar=False) -> list:
    """-> [{raza, faccion, corto, jugador, plan, guias}]. Con pensar, las piensa de nuevo (tarda) y se queda la mejor."""
    cuales = [i for i, x in enumerate(LISTA) if not solo or x[3] in solo]
    ya = guardadas(w)
    mejor = {}
    for i, ruta in ya.items():
        with con(**FASES[-1]):
            mejor[i] = (Pulidor(Plan(w, *[LISTA[i][k] for k in (0, 1, 2, 4)]), ruta).c, ruta)
    faltan = [i for i in cuales if pensar or i not in mejor]
    if faltan:
        with multiprocessing.Pool(max(1, min(len(faltan) * len(HACES), multiprocessing.cpu_count() - 3)), de_fondo) as pool:
            for i, c, ruta in pool.imap_unordered(una_ruta, [(i, bool(w.caminos), haz) for haz in HACES for i in faltan]):
                print(f"  {LISTA[i][2]}/{LISTA[i][3]}: costo {c / 3600:.1f}" + (f" (la de antes, {mejor[i][0] / 3600:.1f})" if i in mejor else ""), flush=True)
                if i not in mejor or (c, repr(ruta)) < (mejor[i][0], repr(mejor[i][1])):
                    mejor[i] = (c, ruta)
        guardar({i: r for i, (_c, r) in mejor.items()})
    out = []
    for i in cuales:
        rid, raza, fac, corto, inicio = LISTA[i]
        plan = Plan(w, rid, raza, fac, inicio)
        j = rehacer(plan, mejor[i][1], grabar=True)
        out.append({"raza": raza, "faccion": fac, "corto": corto, "jugador": j, "plan": plan,
                    "guias": partir(lineas(con_clase(j), plan, w), corto, fac)})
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
            "cruces": j.cruces,
        }
        est = estancias([g["texto"] for g in r["guias"]])
        out[k].update({"estancias": len(est), "chicas": sum(1 for e in est if e[2] <= CHICA)})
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


def estancias(textos) -> list:
    """1.5.9: las estancias en zona de una cadena de guías (los pasos seguidos bajo la misma «Z») -> [[zona, nivel, pasos]]"""
    out = []
    for linea in "\n".join(textos).splitlines():
        if linea.startswith("Z"):
            z, _, n = linea[1:].partition(" ")
            if not out or out[-1][0] != int(z):
                out.append([int(z), int(n or 0), 0])
        elif linea.strip() and not linea.startswith("--") and out:
            out[-1][2] += 1
    return out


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
    # 1.7.5: lo que contó el plan al armarlas (guias_resumen.json): la guía escrita debe cruzar igual
    plan_cruces = {k: v.get("cruces") for k, v in (json.loads(RESUMEN.read_text(encoding="utf-8")).get("razas") or {}).items()} \
        if RESUMEN.exists() else {}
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
        # 1.7.5: los cruces se cuentan como prueba_150_jugador (`ir`): cada cambio de continente del recorrido
        # (el barco, la piedra o lo que sea), no solo los pasos de barco (hasta la 1.7.4: el no muerto, 10 aquí y 15 allá)
        cont = plan.inicio[0]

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
                        c = andar["pos"][0]
                        if c in CONTINENTES and c != cont:
                            cruces, cont = cruces + 1, c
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
                            if q not in plan.misiones:
                                problemas.append(f"{gid}:{n}: {q} no es para una ruta ({plan._armar(q) if not isinstance(plan._armar(q), Mision) else 'sin experiencia'})")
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
        pc = plan_cruces.get(f"{inicio.split('/')[0].upper()}/{inicio.split('/')[1]}")
        if pc is None:
            problemas.append(f"{inicio}: el resumen no dice cuántas veces cruza el plan: corre python -I tools/guias.py")
        elif pc != cruces:
            problemas.append(f"{inicio}: la guía cruza de continente {cruces} veces y el plan contaba {pc}")
        if caza > TOPE_CAZA_PLAN * total:
            problemas.append(f"{inicio}: {100 * caza / total:.0f} % de la experiencia sale de cazar (tope {100 * TOPE_CAZA_PLAN:.0f} %)")
        # 1.5.7 (D1): la guía no te hace rodear montañas, riscos ni islas por un paso «que está ahí»
        # 1.5.9: la guía no te trae de zona en zona (hasta la 1.5.8, unas 350 estancias de 1 a 60, 200 de ellas por 3 pasos o menos)
        est, gid = [], inicio
        while gid and gid in textos and len(est) < 20:
            est.append(textos[gid][1])
            gid = filas[gid]["siguiente"]
        est = estancias(est)
        chicas = sum(1 for e in est if e[2] <= CHICA)
        if len(est) > TOPE_ESTANCIAS:
            problemas.append(f"{inicio}: {len(est)} estancias en zona de 1 a 60 (tope {TOPE_ESTANCIAS})")
        if chicas > TOPE_CHICAS:
            problemas.append(f"{inicio}: {chicas} estancias de {CHICA} pasos o menos (tope {TOPE_CHICAS})")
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
    print("caminos:", CAMINOS.relative_to(RAIZ) if w.caminos else "la recta")
    rs = rutas(w, solo, "--pensar" in sys.argv)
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
