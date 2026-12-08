"""La zona (uiMapID) de cada trozo de terreno, para el planificador de las guías (1.5.9).

Hasta la 1.5.8 tools/guias.py le ponía a un punto la zona por la que «votaban» las misiones de los PNJ
de alrededor: salían secciones «Forjaz» en Trabalomas y en Alterac. La zona del juego es la del área de
su trozo de terreno (33 yd), la misma que usa tools/datos.py desde la 1.5.8; Forjaz y Entrañas son
edificios y su terreno dice Dun Morogh y Tirisfal: ahí manda dónde están los PNJ que no están
sobre el terreno. Se lee una vez del juego instalado (tools/casc.py) y queda en
tools/guias_zonas.json (solo números), que guias.py lee sin el juego.

Uso (con el juego instalado): python -I tools/guias_zonas.py
Vuelve a correrlo si Forever cambia el terreno o agrega una zona.
"""
from __future__ import annotations

import json
import math
import pathlib
import struct
import sys
from collections import defaultdict

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
SALIDA = RAIZ / "tools" / "guias_zonas.json"
LADO = 1600.0 / 3.0 / 16.0  # yd por trozo
PEDAZOS = {2652: 1443, 2665: 2521}  # (Forever) un mapa dentro de otra zona -> la zona
MITAD = 512                 # trozos del centro del mapa a su orilla (32 pedazos x 16)


def celda(x, y):
    """(fila, columna) del trozo de un punto del mundo (x al norte, y al oeste)."""
    return int(math.floor(MITAD - x / LADO)), int(math.floor(MITAD - y / LADO))


def leer() -> dict:
    """{(mapa, fila, columna): uiMapID} de tools/guias_zonas.json."""
    out = {}
    for mapa, filas in json.loads(SALIDA.read_text(encoding="utf-8"))["mapas"].items():
        for fila, s in filas.items():
            ini, partes = s.split(":")
            j = int(ini)
            for p in partes.split(","):
                z, n = p.split("*")
                if z != "0":
                    for k in range(j, j + int(n)):
                        out[int(mapa), int(fila), k] = int(z)
                j += int(n)
    return out


def leer_areas(ter, mapa):
    """{(fila, columna): área} de todos los trozos de un mapa."""
    AT, out = ter.AT, {}
    for (A, B), f in sorted(AT.pedazos(ter.c, mapa).items()):
        d = ter.c.leer_id(f[0])
        for tag, p, _n in AT.trozos(d):
            if tag == b"MCNK":
                _flags, ix, iy = struct.unpack_from("<III", d, p)
                out[(B * 16 + iy, A * 16 + ix)] = struct.unpack_from("<I", d, p + 0x34)[0]
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    import datos
    ter = datos.Terreno()
    fr = datos.marcos()
    out = {"version": 1, "mapas": {}}
    for mapa in (0, 1, 2991):
        areas = leer_areas(ter, mapa)
        # (solo zonas de verdad: un pedazo que Forever separó dentro de una, como el 2652 de Desolace, es su zona)
        zonas = {k: PEDAZOS.get(z, z) for k, a in areas.items() if a for z in (ter.mapa_de(a) or 0,)}
        # las capitales que son edificio: los trozos con gente que no está sobre el terreno
        dentro, fuera = defaultdict(lambda: defaultdict(int)), defaultdict(int)
        for base in ("vmangos", "cmangos"):
            c = datos.abrir(base)
            if not c:
                continue
            for r in c.execute("select map, position_x x, position_y y, position_z z from creature where map = ?", (mapa,)):
                x, y, z = float(r["x"]), float(r["y"]), float(r["z"])
                for cap in datos.CAPITALES:
                    f = fr.get(cap)
                    if f and int(f["c"]) == mapa and datos.dentro(f, x, y):
                        if datos.zona_terreno(fr, mapa, x, y, z, ter) == cap:
                            dentro[celda(x, y)][cap] += 1
                        else:
                            fuera[celda(x, y)] += 1
            c.close()
        for k, v in dentro.items():
            cap = max(sorted(v), key=lambda i: v[i])
            if v[cap] > fuera[k]:
                zonas[k] = cap
        filas = {}
        for fila in sorted({k[0] for k in zonas}):
            cols = {k[1]: z for k, z in zonas.items() if k[0] == fila and z}
            if not cols:
                continue
            partes, ini = [], min(cols)
            ult = cols[ini]
            n, j = 0, ini
            for j in range(ini, max(cols) + 1):
                z = cols.get(j, 0)
                if z == ult:
                    n += 1
                else:
                    partes.append(f"{ult}*{n}")
                    ult, n = z, 1
            partes.append(f"{ult}*{n}")
            filas[fila] = f"{ini}:" + ",".join(partes)
        out["mapas"][mapa] = filas
        cuenta = defaultdict(int)
        for z in zonas.values():
            cuenta[z] += 1
        print(f"mapa {mapa}: {len(zonas)} trozos, {len(cuenta)} zonas")
    SALIDA.write_bytes((json.dumps(out, ensure_ascii=False, separators=(",", ":"), sort_keys=True).replace('","', '",\n"') + "\n").encode("utf-8"))
    print(f"{SALIDA.relative_to(RAIZ)}: {SALIDA.stat().st_size / 1024:.0f} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
