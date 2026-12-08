#!/usr/bin/env python3
"""Las forjas y los yunques de los pueblos (1.5.9): src/Alfa_Rutas/ForjasDatos.lua.

Uso:  python -I tools/forjas.py            (pide antes tools/fuentes.py y tools/datos.py)

De VMaNGOS (fuentes/vmangos/mundo.sqlite): los objetos del mundo de tipo 8 (los que pide un
oficio) con foco 3 (forja) o 1 (yunque) de los dos continentes. Solo se quedan los que tienen a
CERCA yardas a alguien que vende, entrena o cuida la posada (los de las minas y los campamentos
enemigos, no); el lado es el de esa gente (nada: de los dos). Solo numeros: los nombres de las
zonas los da el juego.
"""
import re
import sqlite3
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CERCA = 60.0
SERVICIO = {"vende", "entrena", "repara", "posada", "vuelos", "banco"}


def lineas(texto, tipo):
    for bloque in re.findall(r'D\.Agregar\("%s", \[\[\n(.*?)\]\]' % tipo, texto, re.S):
        for l in bloque.splitlines():
            if "\t" in l:
                i, resto = l.split("\t", 1)
                yield int(i), resto


def banderas():
    s = (RAIZ / "src/Alfa_Nucleo/DatosPropios.lua").read_text(encoding="utf-8")
    m = re.search(r"local BANDERAS = \{(.*?)\}", s, re.S)
    return {k: int(v, 0) for k, v in re.findall(r"(\w+) = (0x[0-9a-fA-F]+|\d+)", m.group(1))}


def main():
    b = banderas()
    mascara = sum(v for k, v in b.items() if k in SERVICIO)
    texto = "".join(p.read_text(encoding="utf-8") for p in sorted((RAIZ / "src/Alfa_Datos").glob("*.lua")))
    lado = {}
    for i, r in lineas(texto, "pnj_info"):
        c = r.split(";")
        if int(c[3] or 0) & mascara:
            lado[i] = c[7] if len(c) > 7 else ""
    gente = []
    for i, r in lineas(texto, "pnj"):
        if i in lado:
            for p in r.split("|"):
                x = p.split(";")[0].split(",")
                try:
                    gente.append((int(x[0]), float(x[1]), float(x[2]), lado[i]))
                except (ValueError, IndexError):
                    pass
    db = sqlite3.connect(RAIZ / "fuentes/vmangos/mundo.sqlite")
    out = {}
    for nombre, foco in (("forja", 3), ("yunque", 1)):
        filas = db.execute(
            "select g.map, g.position_x, g.position_y from gameobject g join (select entry, max(patch) p from "
            "gameobject_template group by entry) t on t.entry = g.id join gameobject_template gt on gt.entry = t.entry "
            "and gt.patch = t.p where gt.type = 8 and gt.data0 = ? and g.map in (0, 1) order by g.map, g.position_x", (foco,)).fetchall()
        l = []
        for c, x, y in filas:
            cerca = [s for (cc, gx, gy, s) in gente if cc == c and (gx - x) ** 2 + (gy - y) ** 2 <= CERCA ** 2]
            if not cerca:
                continue
            s = "0" if any(v not in ("1", "2") for v in cerca) and not ("1" in cerca) ^ ("2" in cerca) else (
                "1" if "1" in cerca and "2" not in cerca else "2" if "2" in cerca and "1" not in cerca else "0")
            # una por pueblo (a 40 yd de otra del mismo lado no hace falta)
            if any(cc == c and (gx - x) ** 2 + (gy - y) ** 2 <= 1600 and ss == s for cc, gx, gy, ss in l):
                continue
            l.append((c, round(x), round(y), s))
        out[nombre] = l
    partes = ["-- Alfa - Rutas: las forjas y los yunques de los pueblos. Lo arma tools/forjas.py (VMaNGOS, GPL-2.0 o",
              "-- posterior); no se edita a mano. Solo numeros: continente, x, y del mundo y lado (1 Alianza, 2 Horda, 0 los dos).",
              "local _, M = ...", "M.FORJAS = {"]
    for nombre, l in out.items():
        partes.append('\t%s = "%s",' % (nombre, " ".join("%d,%d,%d,%s" % x for x in l)))
    partes.append("}")
    destino = RAIZ / "src/Alfa_Rutas/ForjasDatos.lua"
    destino.write_bytes(("\n".join(partes) + "\n").encode("utf-8"))
    print({k: len(v) for k, v in out.items()}, destino.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
