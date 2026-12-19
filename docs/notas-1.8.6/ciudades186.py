"""1.8.6 (flecha, batería): los PNJ de servicio de Orgrimmar, Cima del Trueno y Darnassus (más Ventormenta, Forjaz y
Entrañas ya están en la 1.5.8) con su altura de verdad, para tools/banco/prueba_186_ciudades.lua.

Salen de VMaNGOS (fuentes/vmangos/mundo.sqlite, tablas creature y creature_template: instructores, comerciantes,
banqueros, posaderos y maestros de vuelo dentro de la caja de cada ciudad). Solo ids y coordenadas (docs/LEGAL.md).
Uso (desde la raíz del repo principal, donde está fuentes/): python -I docs/notas-1.8.6/ciudades186.py
"""
import pathlib
import sqlite3
import sys

AQUI = pathlib.Path(__file__).resolve()
RAIZ = AQUI.parents[2]
VM = RAIZ / "fuentes" / "vmangos" / "mundo.sqlite"
if not VM.exists():
    VM = pathlib.Path("C:/Users/FER15/Proyectos/Alfa Forever/fuentes/vmangos/mundo.sqlite")
SALIDA = RAIZ / "tools" / "banco" / "referencia" / "ciudades186.lua"
# ciudad: (mapa, x0, x1, y0, y1)
CAJAS = {
    "Orgrimmar": (1, 1400, 1960, -4600, -4050),
    "Cima del Trueno": (1, -1330, -1000, -450, 50),
    "Darnassus": (1, 9770, 10150, 2200, 2700),
}
TIPOS = ((16, "instructor"), (128, "posadero"), (256, "banquero"), (8, "volador"), (4096, "subastador"), (4, "comerciante"))
db = sqlite3.connect(str(VM))
out = []
for ciudad, (mapa, x0, x1, y0, y1) in CAJAS.items():
    vistos = set()
    for pnj, x, y, z, flags in db.execute(
        """select c.id, c.position_x, c.position_y, c.position_z, t.npc_flags from creature c
           join creature_template t on t.entry = c.id and t.patch = (select max(patch) from creature_template where entry = c.id)
           where c.map = ? and c.position_x between ? and ? and c.position_y between ? and ?
           group by c.id, round(c.position_x), round(c.position_y)""", (mapa, x0, x1, y0, y1)):
        tipo = next((n for b, n in TIPOS if flags & b), None)
        if not tipo or pnj in vistos:
            continue
        vistos.add(pnj)
        out.append((ciudad, pnj, tipo, x, y, z))
out.sort()
# Desde afuera: un bicho de la zona de al lado, el que queda más cerca de la caja (a pie, siempre pisable)
fuera = {}
for ciudad, (mapa, x0, x1, y0, y1) in CAJAS.items():
    mejor = None
    for x, y, z in db.execute("select position_x, position_y, position_z from creature where map = ? and position_x between ? and ? and position_y between ? and ?",
                              (mapa, x0 - 400, x1 + 400, y0 - 400, y1 + 400)):
        dx = max(x0 - x, 0, x - x1)
        dy = max(y0 - y, 0, y - y1)
        d = (dx * dx + dy * dy) ** 0.5
        if d >= 60 and (mejor is None or d < mejor[0]):
            mejor = (d, x, y, z)
    fuera[ciudad] = mejor
l = ["-- 1.8.6 (flecha, batería): PNJ de servicio de Orgrimmar, Cima del Trueno y Darnassus con su altura (VMaNGOS).",
     "-- Solo ids y coordenadas. Lo arma docs/notas-1.8.6/ciudades186.py; lo lee tools/banco/prueba_186_ciudades.lua.",
     "-- { ciudad, pnj, tipo, x, y, z }; y, aparte, desde afuera: [ciudad] = { x, y, z }", "return {"]
for c, p, t, x, y, z in out:
    l.append('  { "%s", %d, "%s", %.1f, %.1f, %.1f },' % (c, p, t, x, y, z))
l.append("}, {")
for c, m in fuera.items():
    l.append('  ["%s"] = { %.1f, %.1f, %.1f },' % (c, m[1], m[2], m[3]))
l.append("}")
SALIDA.write_bytes(("\n".join(l) + "\n").encode("utf-8"))
from collections import Counter
print(SALIDA, Counter(o[0] for o in out))
