"""1.5.8 «anterior»: una caminata larga, cuadro por cuadro, como en el juego (Senderos.lua de hoy, sin tocarlo).

Lo que hace el juego y el banco síncrono no: la búsqueda corre en pedazos (B.Despues(0) = el cuadro que sigue; tope de
MS ms y POR_CUADRO nodos por cuadro, medidos con el reloj de CPU de verdad), y mientras tanto el jugador CAMINA (la
flecha apunta derecho porque aún no hay camino) y la flecha vuelve a preguntar cada RECAMINO = 2 s desde donde está
(Seguir.lua porCamino: V.Camino -> V.Sendero). Si te alejaste más de CERCA_SALIDA = 8 celdas (66 yd) de donde empezó la
búsqueda, la pregunta ya no es «la misma» (parecida) y se empieza OTRA: la de antes queda «dejada».

En la 1.4.6 (Nav/Walk.lua) una búsqueda en vuelo nunca se reemplazaba por moverte (`token == nil` en la condición de
volver a preguntar): llegaba y Follow.Catch te ponía en tu lugar sobre ella.

Uso: .venv/Scripts/python -I docs/notas-1.5.8/anterior/reinicio.py
"""
import math, pathlib, sys, time
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos

CASOS = [
    ("Thelsamar -> Menethil", (-5377.91, -2973.91), (-3827.93, -831.90, 10.09)),
    ("Forjaz -> Thelsamar", (-4840.67, -857.09), (-5377.91, -2973.91, 323.25)),
    ("Villadorada -> Villa Oscura", (-9462.66, 16.19), (-10516.0, -1161.21, 28.12)),
    ("Villadorada -> Colina del Centinela", (-9462.66, 16.19), (-10508.8, 1045.23, 60.70)),
]


def simular(nombre, a, b, vel, fps, tope_s=40.0):
    L = senderos.Lua((0,))
    lua = L.lua
    # cuadros de verdad: B.Despues guarda para el cuadro que sigue; el tiempo de juego lo lleva la simulación
    lua.execute("""
        local P = AlfaViaje._p
        P.sincrono = false
        COLA, AHORA = {}, 0
        AlfaBase.Despues = function(s, f) COLA[#COLA + 1] = f end
        function P.Ahora() return AHORA end
        function P.Reloj() return os.clock() * 1000 end
        function correrCuadro()
            local c = COLA COLA = {}
            for i = 1, #c do c[i]() end
        end
    """)
    preguntar = lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
    cuadro = lua.eval("correrCuadro")
    g = lua.globals()
    px, py = a
    dx, dy = b[0] - a[0], b[1] - a[1]
    d0 = math.hypot(dx, dy)
    ux, uy = dx / d0, dy / d0
    t, ult, llego, n_preg = 0.0, -99.0, None, 0
    dt = 1.0 / fps
    hechas = 0
    while t < tope_s:
        g.AHORA = t
        # (como alTerminar de Senderos.lua: al terminar una búsqueda la flecha pregunta sin esperar sus 2 s)
        h = lua.eval("AlfaViaje.SenderosMedidas()")["halladas"]
        if h != hechas:
            hechas, ult = h, -99.0
        if t - ult >= 2.0:  # RECAMINO
            ult = t
            n_preg += 1
            pts, info = preguntar(0, px, py, b[0], b[1], b[2])
            if pts is not None:
                llego = t
                break
        cuadro()
        px, py = px + ux * vel * dt, py + uy * vel * dt
        t += dt
    med = lua.eval("AlfaViaje.SenderosMedidas()")
    return llego, med["buscadas"], med["halladas"], med["nodos"], n_preg


for nombre, a, b in CASOS:
    for vel in (0.0, 7.0, 11.2):
        for fps in (60, 30):
            t0 = time.time()
            llego, buscadas, halladas, nodos, n = simular(nombre, a, b, vel, fps)
            print("%s | %.1f yd/s | %d fps | camino a los %s | búsquedas empezadas %d, terminadas con camino %d, nodos %d | preguntas %d | (%.0f s reales)" % (
                nombre, vel, fps, ("%.1f s" % llego) if llego is not None else "NUNCA (40 s)", buscadas, halladas, nodos, n, time.time() - t0), flush=True)
