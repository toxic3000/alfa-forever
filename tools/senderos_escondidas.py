"""Las zonas del mapa a pie que no se pisan en el juego (1.5.8): el suelo escondido bajo las ciudades y lo demás.

Alfa 1.5.8 (navegación de raíz). toxic3000 / La Jauría. GPL-3.0.

Bajo las calles de Ventormenta el terreno sigue ahí (z≈59, la ciudad va encima, a 92-100): es una zona unida aparte,
cerrada por las murallas, que nadie pisa. Sin tu altura, la flecha escogía ese suelo y el camino atravesaba casas y
canales en línea casi recta. Lo mismo arriba de Forjaz (la montaña sobre la ciudad) y en otros lugares.

Una zona unida «se pisa» si en ella hay algo del juego: un PNJ u objeto (VMaNGOS y CMaNGOS: solo sus coordenadas), la
punta de un elevador (Alfa_Viajes/Elevadores.lua). Una zona sin nada de eso que además está encima o debajo de una que
sí se pisa (comparten celdas: es otro piso del mismo lugar) es un suelo escondido: no va en el paquete, así nunca es
salida, llegada ni paso. Una zona sin nada pero apartada (una isla, una meseta) se queda: no estorba y puede ser algo
propio de Forever que las bases no traen.

    python -I tools/senderos_escondidas.py [0|1|2991]     dice qué zonas saldrían y dónde
"""
import math
import os
import sqlite3
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)

M = 64
CEL = 1600.0 / 3.0 / 64.0
PISO = 8.0            # yd: así de cerca en altura es el mismo piso
ENCIMADA = 0.5        # de sus nodos en celdas con un piso de una zona que sí se pisa: «otro piso del mismo lugar»
BASES = ("vmangos", "cmangos")


# Lo que no cuenta: PNJ invisibles que el juego usa por dentro («World Trigger», generadores de sucesos: van en
# cualquier lado, también bajo el suelo) y objetos de adorno. Solo números de las bases (banderas y tipos).
INVISIBLE_VM = 0x80            # VMaNGOS creature_template.flags_extra: invisible / disparador
NO_SE_ESCOGE_CM = 0x02000000   # CMaNGOS creature_template.UnitFlags: no se puede seleccionar (disparadores)
OBJETOS = (0, 1, 2, 3, 10, 19, 22, 23, 25)  # puertas, botones, misiones, cofres, cosas que se usan, buzón, piedras, pesca


def anclas(mapa):
    """Lo que hay en el juego en un mapa: [(x, y, z)] (PNJ y objetos de las dos bases, puntas de elevadores)."""
    out = set()
    consultas = {
        "vmangos": ("select c.position_x, c.position_y, c.position_z from creature c join creature_template t on t.entry = c.id"
                    " where c.map = ? and (t.flags_extra & %d) = 0" % INVISIBLE_VM),
        "cmangos": ("select c.position_x, c.position_y, c.position_z from creature c join creature_template t on t.Entry = c.id"
                    " where c.map = ? and (t.UnitFlags & %d) = 0" % NO_SE_ESCOGE_CM),
    }
    objetos = ("select c.position_x, c.position_y, c.position_z from gameobject c join gameobject_template t on t.entry = c.id"
               " where c.map = ? and t.type in (%s)" % ",".join(str(t) for t in OBJETOS))
    for b in BASES:
        ruta = os.path.join(RAIZ, "fuentes", b, "mundo.sqlite")
        if not os.path.exists(ruta):
            continue
        con = sqlite3.connect(ruta)
        for q in (consultas[b], objetos):
            try:
                for x, y, z in con.execute(q, (mapa,)):
                    out.add((round(x, 1), round(y, 1), round(z, 1)))
            except sqlite3.Error as e:
                raise SystemExit("senderos_escondidas: %s (%s)" % (e, b))
        con.close()
    import senderos as SD
    for (_c, x, y, abajo, arriba) in SD.elevadores(mapa):
        out.add((x, y, abajo))
        out.add((x, y, arriba))
    return sorted(out)


def _celda(x, y):
    return int(math.floor(2048 - x / CEL)), int(math.floor(2048 - y / CEL))


def zonas_escondidas(red, puntos, min_comp=200, avisar=None):
    """-> (set de raíces de zona que no van, informe [(raíz, nodos, anclas, encimada, x, y, z)])"""
    nodos, comp, tam = red["nodos"], red["comp"], red["tam"]
    por_celda = {}
    for i, nd in enumerate(nodos):
        if tam[comp[i]] >= min_comp:
            por_celda.setdefault((nd[1] * M + nd[2], nd[0] * M + nd[3]), []).append(i)
    cuenta = {}
    for x, y, z in puntos:
        R0, C0 = _celda(x, y)
        mejor, md = None, None
        for dr in (-1, 0, 1):
            for dc in (-1, 0, 1):
                for i in por_celda.get((R0 + dr, C0 + dc), ()):
                    dz = abs(nodos[i][4] - z)
                    if dz > PISO:
                        continue
                    v = dz + 0.5 * CEL * max(abs(dr), abs(dc))
                    if md is None or v < md:
                        mejor, md = i, v
        if mejor is not None:
            r = comp[mejor]
            cuenta[r] = cuenta.get(r, 0) + 1
    vivas = set(cuenta)
    encima = {}
    suma = {}
    for (R, C), lst in por_celda.items():
        if len(lst) < 2:
            continue
        hay = any(comp[i] in vivas for i in lst)
        for i in lst:
            r = comp[i]
            if r in vivas:
                continue
            if hay:
                encima[r] = encima.get(r, 0) + 1
    for i, nd in enumerate(nodos):
        r = comp[i]
        if tam[r] >= min_comp and r not in vivas:
            s = suma.get(r)
            if s is None:
                s = [0.0, 0.0, 0.0, 0]
                suma[r] = s
            x = (2048 - (nd[1] * M + nd[2]) - 0.5) * CEL
            y = (2048 - (nd[0] * M + nd[3]) - 0.5) * CEL
            s[0] += x
            s[1] += y
            s[2] += nd[4]
            s[3] += 1
    fuera = set()
    informe = []
    for r, s in suma.items():
        n = s[3]
        f = encima.get(r, 0) / float(n)
        informe.append((r, n, 0, f, s[0] / n, s[1] / n, s[2] / n))
        if f >= ENCIMADA:
            fuera.add(r)
    informe.sort(key=lambda t: -t[1])
    if avisar:
        avisar("   zonas: %d se pisan (con algo del juego), %d sin nada; de ellas %d escondidas (encima o debajo de otra)"
               % (len(vivas), len(suma), len(fuera)))
    return fuera, informe


def main():
    import pickle
    for mapa in [int(a) for a in sys.argv[1:]] or [0, 1]:
        with open(os.path.join(RAIZ, "fuentes", "senderos", str(mapa), "red.pkl"), "rb") as f:
            red = pickle.load(f)
        pts = anclas(mapa)
        print("mapa %d: %d puntos del juego" % (mapa, len(pts)))
        fuera, inf = zonas_escondidas(red, pts, avisar=print)
        nodos_fuera = sum(t[1] for t in inf if t[0] in fuera)
        print("   nodos que no van: %d" % nodos_fuera)
        for (r, n, _, f, x, y, z) in inf[:40]:
            print("   %s zona %8d: %6d nodos, encimada %3.0f %%, centro (%.0f, %.0f, z %.0f)" % (
                "FUERA" if r in fuera else "queda", r, n, 100 * f, x, y, z))


if __name__ == "__main__":
    main()
