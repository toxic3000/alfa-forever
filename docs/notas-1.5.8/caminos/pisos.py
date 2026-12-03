"""Pisos en ciudades: el destino sin altura (los PNJ de los datos no la traen en los continentes) y la salida
sin tu altura (Forever no la da): ¿a qué piso llega el camino? Y lo que cuesta leer un pedazo del mapa."""
import sys, os, math, time, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes
A = Arnes(mapas=(0, 1), rapido=True)
casos = [
    ("Rémol (Brill) -> Eunice Burch, cocina de Entrañas (4552)", 0, 2250, 280, 1590, 277, None, -60),
    ("Rémol (Brill) -> PNJ 4576 de Entrañas", 0, 2250, 280, 1682, 194, None, -60),
    ("Villa de Kharanos -> Daryl, cocina de Forjaz (5159)", 0, -5601, -531, -4762, -1189, None, 500),
    ("Puerta de Ventormenta -> Stephen Ryback, cocina (5482)", 0, -8950, 520, -8611, 365, None, None),
    ("Cima del Trueno abajo (elevador) -> Aska, cocina (3026)", 1, -1400, 200, -1220, -13, None, None),
]
for nombre, c, x1, y1, x2, y2, z2, zreal in casos:
    A.olvidar()
    r = A.buscar(c, x1, y1, x2, y2, z2)
    if "pts" not in r:
        print(nombre, "sin camino:", r["motivo"]); continue
    cl = A.clases(c, r["celdas"])
    fin = cl[-1]
    # todos los pisos de la celda de llegada
    R, C = fin[0], fin[1]
    pisos = []
    n = A.lua.eval("function(m,R,C) local out={} local Se=AlfaViaje._p.Senderos for capa=0,7 do local z,o = Se._alturaDe(m,R,C,capa) local fl = Se._bandera(m,R,C,capa) if fl then out[#out+1]=capa..':'..tostring(z)..(o and 'E' or '') end end return table.concat(out,' ') end")(c, R, C)
    print("%s: %.0f yd (recta %.0f), llega a capa %d altura %s; pisos de esa celda: %s; altura real del PNJ ~%s" % (
        nombre, r["yd"], math.hypot(x2-x1, y2-y1), fin[2], fin[4], n, zreal))
# lo que cuesta leer un pedazo (de una vez, sin caché): 200 pedazos al azar de cada continente
for c, (x0, x1, y0, y1) in ((0, (-11000, 2000, -4000, 1500)), (1, (-8000, 9000, -5000, 2500))):
    rnd = random.Random(1)
    A.olvidar()
    f = A.lua.eval("function(m,x,y) return AlfaViaje._p.Senderos._cercanos(m,x,y,0) end")
    ts = []
    for _ in range(200):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        A.lua.execute("AlfaViaje._p.Senderos._olvidarTodo()")
        t0 = time.perf_counter(); f(c, x, y); ts.append((time.perf_counter() - t0) * 1000)
    ts.sort()
    print("mapa %d: leer un pedazo: mediana %.2f ms, p90 %.2f ms, máx %.2f ms" % (c, ts[100], ts[180], ts[-1]))
