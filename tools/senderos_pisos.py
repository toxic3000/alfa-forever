"""A qué piso llega la flecha cuando la altura sola engaña (1.7.2): la tabla de llegadas.

toxic3000 / La Jauría. GPL-3.0.

El buscador escoge la llegada por la altura y lo cerca que esté (Senderos.lua, Se.Cercanos). En unos 300 lugares de 27 000
eso da otro piso: el PNJ está en una repisa, en un puente roto, en el fondo de un lago o en un cuarto sin más puerta
que un portal. Aquí se decide una sola vez, con la red entera a la vista, a dónde se llega A PIE:

  p  un piso a su altura que sí se camina, a 3 celdas (25 yd) o menos (MacKreel: el puente de donde se brinca)
  c  la orilla desde donde te dejas caer a su repisa (las bajadas de tools/senderos_saltos.py)
  a  la superficie del agua justo encima: de ahí te zambulles
  t  el portal del propio juego que te deja con él (VMaNGOS: areatrigger_teleport y runas con spell_target_position)

Lo que no tenga nada de eso se queda como estaba y se dice: aquí no se inventa ningún paso.
No depende de cómo se empaquen los pisos: guarda la celda y la altura, y el juego busca el piso.

    .venv/Scripts/python -I tools/senderos_medir.py llegadas 0 1 --sin-tabla     (a dónde llega sin la tabla)
    python -I tools/senderos_pisos.py armar [0 1]      -> motor/Alfa/Viaje/LlegadasPie.lua
    .venv/Scripts/python -I tools/senderos_medir.py llegadas 0 1                 (ya con ella)
    python -I tools/senderos_medir.py pisos 0 1                                  (la cuenta)
    .venv/Scripts/python -I tools/senderos_pisos.py --revisar   (cada renglón sigue cayendo en un piso de la red)
"""
import collections
import json
import math
import os
import pickle
import re
import sqlite3
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
if AQUI not in sys.path:
    sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)
import senderos as SD  # noqa: E402
import senderos_medir as SM  # noqa: E402

SALIDA = os.path.join(RAIZ, "motor", "Alfa", "Viaje", "LlegadasPie.lua")
CERCA = 3          # celdas: un piso a su altura, hasta aquí
CAIDA_YD = 80.0    # yd: de la orilla a él, ya en su repisa
BUILD = 5875       # 1.12.1 en VMaNGOS


def celda(x, y):
    return int(math.floor(2048 - x / SD.CEL)), int(math.floor(2048 - y / SD.CEL))


def portales(mapa):
    """Los portales del juego dentro de un mismo mapa: [(x, y, z, tx, ty, tz)]."""
    v = sqlite3.connect(os.path.join(RAIZ, "fuentes", "vmangos", "mundo.sqlite"))
    out, sitio = {}, {}
    for i, m, x, y, z in v.execute("select id, map_id, x, y, z from areatrigger_template where build <= ? order by build", (BUILD,)):
        sitio[i] = (m, x, y, z)
    for i, tm, tx, ty, tz in v.execute("select id, target_map, target_position_x, target_position_y, target_position_z "
                                       "from areatrigger_teleport order by patch"):
        if tm == mapa and i in sitio and sitio[i][0] == mapa:
            out["a%d" % i] = sitio[i][1:] + (tx, ty, tz)
    # runas y portales que pisas o tocas: tipo 6 (data3), 10 (data10)
    cae = {r[0]: r[2:] for r in v.execute("select id, target_map, target_position_x, target_position_y, target_position_z "
                                          "from spell_target_position") if r[1] == mapa}
    for e, t, d3, d10 in v.execute("select entry, type, data3, data10 from gameobject_template where type in (6, 10)"):
        h = d3 if t == 6 else d10
        if h in cae:
            for k, (x, y, z) in enumerate(v.execute("select position_x, position_y, position_z from gameobject where id = ? "
                                                    "and map = ?", (e, mapa))):
                out["o%d.%d" % (e, k)] = (x, y, z) + cae[h]
    v.close()
    return [out[k] for k in sorted(out)]


class Mapa:
    def __init__(self, mapa):
        self.mapa = mapa
        self.red, self.capa, self.empacados = SM.paquete(mapa)
        self.n, self.comp, tam = self.red["nodos"], self.red["comp"], self.red["tam"]
        self.grande = max(tam, key=lambda k: tam[k])
        self.todos, self.base = {}, {}
        for i, q in enumerate(self.n):
            self.base.setdefault((q[0], q[1]), i)
            self.todos.setdefault((q[1] * 64 + q[2], q[0] * 64 + q[3]), []).append(i)

    def a_su_altura(self, x, y, z, radio, dz=SM.PISO, tabla=None):
        """[(celdas, yardas con la altura contada doble, índice)] de lo que está a su altura."""
        R, C = celda(x, y)
        out = []
        for a in range(-radio, radio + 1):
            for b in range(-radio, radio + 1):
                for i in (tabla or self.empacados).get((R + a, C + b), ()):
                    e = abs(self.n[i][4] - z)
                    if e <= dz:
                        cx, cy = SD.centro(self.n[i])
                        out.append((max(abs(a), abs(b)), math.hypot(cx - x, cy - y) + 2 * e, i))
        return out

    def de_la_grande(self, l):
        return [t for t in l if self.comp[t[2]] == self.grande]

    def islas(self, x, y, z):
        """Las zonas que no van en la red grande, a su altura y en su celda o al lado."""
        return {self.comp[i] for _d, _s, i in self.a_su_altura(x, y, z, 1, tabla=self.todos) if self.comp[i] != self.grande}

    def orillas(self, quiere):
        """{zona: [(de, a)]}: por dónde te dejas caer de la red grande a cada zona de `quiere`."""
        out = collections.defaultdict(list)
        carpeta = os.path.join(SD.SALIDA, str(self.mapa), "saltos")
        for f in sorted(os.listdir(carpeta)):
            b0 = self.base.get(tuple(map(int, f[:-4].split("_"))))
            if b0 is None:
                continue
            with open(os.path.join(carpeta, f), "rb") as fh:
                d = pickle.load(fh)
            for a, b in d["saltos"]:
                a, b = b0 + a, b0 + b
                if a in self.capa and self.comp[a] == self.grande and self.comp[b] in quiere:
                    out[self.comp[b]].append((a, b))
        return out


def falla(mp, d):
    """¿La llegada de este destino (sin tabla) es a otro piso? Lo mismo que cuenta senderos_medir.py pisos."""
    return SM.clase(mp, d)[0] not in ("bien", "agua")


def armar(mapas):
    texto = {}
    for mapa in mapas:
        mp = Mapa(mapa)
        with open(os.path.join(SD.SALIDA, str(mapa), "llegadas.json"), encoding="utf-8") as f:
            dest = json.load(f)
        if any(d.get("tabla") for d in dest):
            raise SystemExit("mapa %d: primero las llegadas sin la tabla (senderos_medir.py llegadas %d --sin-tabla)" % (mapa, mapa))
        malos = [d for d in dest if falla(mp, d)]
        islas = {id(d): mp.islas(d["x"], d["y"], d["z"]) for d in malos}
        caidas = mp.orillas(set().union(*islas.values()) if malos else set())
        puertas = collections.defaultdict(list)
        for x, y, z, tx, ty, tz in portales(mapa):
            sube = mp.de_la_grande(mp.a_su_altura(x, y, z, 2))
            for _d, _s, i in mp.a_su_altura(tx, ty, tz, 1, tabla=mp.todos):
                if sube and mp.comp[i] != mp.grande:
                    puertas[mp.comp[i]].append((min(sube, key=lambda t: t[1])[2], i))
        filas, cuenta = {}, collections.Counter()
        for d in malos:
            x, y, z = d["x"], d["y"], d["z"]
            lejos = lambda i: math.hypot(SD.centro(mp.n[i])[0] - x, SD.centro(mp.n[i])[1] - y)
            def por(lista):  # la entrada que te deja más cerca de él
                l = [(lejos(b), a) for k in islas[id(d)] for a, b in lista.get(k, ())]
                return min(l) if l else None
            cerca = mp.de_la_grande(mp.a_su_altura(x, y, z, CERCA))
            pegado = [t for t in cerca if t[0] <= 2]
            encima = [(a, mp.n[i][4], i) for a, _s, i in mp.a_su_altura(x, y, z, 1, dz=1e9)
                      if mp.n[i][5] and mp.n[i][4] >= z - 2 and mp.comp[i] == mp.grande]
            cae, puerta = por(caidas), por(puertas)
            if pegado:
                v = "p", min(pegado, key=lambda t: t[1])[2]
            elif puerta:
                v = "t", puerta[1]
            elif cae and cae[0] <= CAIDA_YD:
                v = "c", cae[1]
            elif encima:
                v = "a", min(encima)[2]
            elif cerca:
                v = "p", min(cerca, key=lambda t: t[1])[2]
            else:
                cuenta["sin arreglo"] += 1
                continue
            cuenta[v[0]] += 1
            R, C = celda(x, y)
            filas.setdefault((R, C, None if d["alt"] is None else int(round(d["alt"]))), []).append((v[0], v[1], z))
        # en la misma celda y con lo mismo que sabe Alfa puede haber otro destino que hoy llega bien: ahí no se toca
        for d in dest:
            k = celda(d["x"], d["y"]) + (None if d["alt"] is None else int(round(d["alt"])),)
            if k in filas and not falla(mp, d) and abs(mp.n[filas[k][0][1]][4] - d["z"]) > SM.PISO:
                cuenta["con otro destino bueno en su celda"] += len(filas.pop(k))
        lineas = []
        for k in sorted(filas, key=lambda k: (k[0], k[1], k[2] is None, k[2] or 0)):
            l = filas[k]
            if max(t[2] for t in l) - min(t[2] for t in l) > SM.PISO:
                cuenta["dos pisos con la misma clave"] += len(l)
                continue
            clase, i, _z = l[0]
            nd = mp.n[i]
            lineas.append("%d,%d,%s,%d,%d,%d,%s" % (k[0], k[1], "" if k[2] is None else k[2], nd[1] * 64 + nd[2],
                                                   nd[0] * 64 + nd[3], round(nd[4]), clase))
        texto[mapa] = lineas
        print("mapa %d: %d destinos a otro piso -> %d renglones %s" % (mapa, len(malos), len(lineas), dict(cuenta)), flush=True)
    with open(SALIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("""-- Alfa - Viaje: a qué piso se llega cuando la altura sola engaña (1.7.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo escribe tools/senderos_pisos.py armar (no se edita a mano). Cada renglón: la celda del destino (fila, columna), la
-- altura que Alfa sabe de él (vacía: ninguna), la celda y la altura del piso al que se llega a pie, y por qué:
-- p un piso a su altura · c la orilla desde donde te dejas caer · a la superficie donde te zambulles · t el portal del
-- juego que te deja con él. La lee Se.Llegada (Senderos.lua). De tools/senderos.py (el terreno del juego instalado) y,
-- los portales, de VMaNGOS (GPL-2.0 o posterior): solo posiciones.
AlfaSenderos = AlfaSenderos or {}
AlfaSenderos.LLEGADAS = {
""")
        for mapa in sorted(texto):
            f.write("\t[%d] = \"%s\",\n" % (mapa, ";".join(texto[mapa])))
        f.write("}\n")
    print("%s: %.1f KB" % (os.path.relpath(SALIDA, RAIZ), os.path.getsize(SALIDA) / 1e3))


def leer():
    with open(SALIDA, encoding="utf-8") as f:
        return {int(m): [r.split(",") for r in t.split(";") if r] for m, t in re.findall(r'\[(\d+)\] = "([^"]*)"', f.read())}


def revisar():
    """Cada renglón, con el paquete de ahora: ¿sigue habiendo un piso de la red grande ahí?"""
    tabla = leer()
    L = SD.Lua(tuple(sorted(tabla)))
    ver = L.lua.eval("""function(m, x, y, z)
        local Se = AlfaViaje._p.Senderos
        local n, clase = Se.Llegada(m, x, y, z)
        n = n and n[1]
        if not n then return nil end
        return clase, Se.ZonaDe(m, n[1], n[2], n[3]), Se.AlturaDe(m, n[1], n[2], n[3])
    end""")
    mal = 0
    for mapa, filas in tabla.items():
        for R, C, alt, R2, C2, z2, clase in filas:
            x, y = (2048 - int(R) - 0.5) * SD.CEL, (2048 - int(C) - 0.5) * SD.CEL
            r = ver(mapa, x, y, int(alt) if alt else None)
            if not r or r[0] != clase or r[1] != 1 or (r[2] is not None and abs(r[2] - int(z2)) > 4):
                mal += 1
                print("mapa %d: %s,%s,%s ya no cae en su piso (%s): %s" % (mapa, R, C, alt, z2, r))
    n = sum(map(len, tabla.values()))
    print("LLEGADAS: %d renglones, %d mal%s" % (n, mal, "" if not mal else " -> vuelve a armar la tabla (tools/senderos_pisos.py)"))
    return 1 if mal else 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["armar"]:
        armar([int(a) for a in sys.argv[2:]] or [0, 1])
    elif "--revisar" in sys.argv:
        sys.exit(revisar())
    else:
        print(__doc__)
