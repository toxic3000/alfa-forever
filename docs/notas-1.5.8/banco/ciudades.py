"""1.5.8 (equipo 7, banco): los PNJ de servicio de Ventormenta, Forjaz y Entrañas con su altura de verdad,
para tools/banco/prueba_158_ciudades.lua.

La lista (instructores, comerciantes, banqueros y posaderos de cada capital) es la del análisis de caminos
(docs/notas-1.5.8/caminos/capitales.json); la altura de cada uno sale de VMaNGOS (fuentes/vmangos/mundo.sqlite,
tabla creature: el lugar del mapa 0 más cercano al de los datos de Alfa). Solo ids y coordenadas (docs/LEGAL.md).

Uso (desde la raíz): python -I docs/notas-1.5.8/banco/ciudades.py  -> tools/banco/referencia/ciudades158.lua
"""
import json
import math
import pathlib
import sqlite3

RAIZ = pathlib.Path(__file__).resolve().parents[3]
CAPITALES = RAIZ / "docs" / "notas-1.5.8" / "caminos" / "capitales.json"
VMANGOS = RAIZ / "fuentes" / "vmangos" / "mundo.sqlite"
SALIDA = RAIZ / "tools" / "banco" / "referencia" / "ciudades158.lua"
CIUDADES = ("Ventormenta", "Forjaz", "Entrañas")


def main():
    filas = json.loads(CAPITALES.read_bytes().decode("utf-8"))
    db = sqlite3.connect(str(VMANGOS))
    vistos, out = set(), []
    for f in filas:
        if f["ciudad"] not in CIUDADES or f["desde"] != "afuera":
            continue
        clave = (f["ciudad"], f["pnj"], round(f["x"]), round(f["y"]))
        if clave in vistos:
            continue
        vistos.add(clave)
        mejor = None
        for x, y, z in db.execute("select position_x, position_y, position_z from creature where id = ? and map = 0", (f["pnj"],)):
            d = math.hypot(x - f["x"], y - f["y"])
            if mejor is None or d < mejor[0]:
                mejor = (d, z)
        if mejor is None or mejor[0] > 30:
            continue
        out.append((f["ciudad"], f["pnj"], f["tipo"], f["x"], f["y"], mejor[1]))
    out.sort()
    lineas = [
        "-- 1.5.8 (equipo 7, banco): PNJ de servicio de Ventormenta, Forjaz y Entrañas con su altura de verdad",
        "-- (VMaNGOS, tabla creature; la lista es la del análisis de caminos). Solo ids y coordenadas.",
        "-- Lo arma docs/notas-1.5.8/banco/ciudades.py; lo lee tools/banco/prueba_158_ciudades.lua.",
        "-- { ciudad, pnj, tipo, x, y, z }",
        "return {",
    ]
    for c, p, t, x, y, z in out:
        lineas.append('  { "%s", %d, "%s", %.1f, %.1f, %.1f },' % (c, p, t, x, y, z))
    lineas.append("}")
    SALIDA.write_bytes(("\n".join(lineas) + "\n").encode("utf-8"))
    from collections import Counter
    print(SALIDA, Counter(o[0] for o in out))


if __name__ == "__main__":
    main()
