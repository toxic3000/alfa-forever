import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from polestar_arnes import Polestar
P = Polestar()
dirge = (-7168, -3850)
for nombre, (x1, y1) in [("Revolcafango 46,22", (-2803, -3390)), ("Encrucijada", (-441.8, -2596.1)), ("Revolcafango 65.5", (-4364.33, -4413.75))]:
    # forma primero (sin la búsqueda urgente): lo que tarda en dibujarse la forma sola
    PS = P.PS
    PS[b"cola"] = P.lua.table(); PS[b"resC"] = None
    P._coarse(1, x1, y1, *dirge, b"Alliance")
    cuadros = 0
    while PS[b"resC"] is None and cuadros < 2000:
        cuadros += 1
        q = PS[b"cola"]; PS[b"cola"] = P.lua.table()
        for k in range(1, len(q) + 1): q[k]()
    r = PS[b"resC"]
    print(nombre, "forma en", cuadros, "cuadros", "yd", r and r[b"yards"])
    for _ in range(500):
        q = PS[b"cola"]
        if len(q) == 0: break
        PS[b"cola"] = P.lua.table()
        for k in range(1, len(q) + 1): q[k]()
