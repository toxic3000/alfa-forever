"""Arnés del buscador 1.5.8 (equipo 2): el buscador nuevo (motor/Alfa/Viaje/Senderos.lua, Puertas.lua, Piso.lua,
Buscador.lua) en Lua 5.1 (lupa), con lo justo alrededor para que se porte como en el juego:

  * los paquetes del mapa a pie de src/ (todas sus franjas, como tools/senderos.py) y, si se pide, un grafo de puertas
    armado con Pu.Armar (en Lua, las reglas de Puertas.lua) y guardado en un caché (fuera de git);
  * modo síncrono (todo de una vez: calidad) o por cuadros (B.Despues(0) = el cuadro que sigue, el reloj de verdad
    para el presupuesto y N.Tarea con lo que ya gastaron otros: tiempos);
  * la red de antes (los bots) como V.Camino de Datos.lua (de caminos/arnes.py).

Solo mide: no escribe nada del proyecto. Uso: from arnes_b import Arnes
"""
from __future__ import annotations

import math
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
sys.path.insert(0, os.path.join(AQUI, "..", "caminos"))
from arnes import Red  # noqa: E402

CACHE = os.environ.get("BUSCADOR_CACHE") or os.path.join(os.environ.get("TEMP", "/tmp"), "alfa_buscador_grafo")

PRELUDIO = r"""
ARNES = { ahora = 1000, combate = false, adentro = false, cola = {}, otros = 0, c = nil, x = nil, y = nil }
AlfaBase = {
	Despues = function(s, f)
		if ARNES.sincrono then f() return end
		local q = ARNES.cola
		q[#q + 1] = f
	end,
	Error = function(e) error(e) end,
	Intentar = function(n, f, ...) return pcall(f, ...) end,
	LlamarProtegido = function(f, ...) return pcall(f, ...) end,
	Emitir = function() end,
}
AlfaViaje = { _p = { sincrono = true } }
local P = AlfaViaje._p
P.medidas = {}
function P.EnCombate() return ARNES.combate end
function P.Reloj() return PY_RELOJ() * 1000 end
function P.Ahora() return ARNES.ahora end
function P.Mundo() return ARNES.c, ARNES.x, ARNES.y end
function P.Yardas(c1, x1, y1, c2, x2, y2) return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end
function P.Faccion() return 0 end
function IsIndoors() return ARNES.adentro end
AlfaViaje.Camino = function(c, x1, y1, x2, y2, out) return ARNES_RED(c, x1, y1, x2, y2) end
do
	local T = { TOPE = 8 }
	local cuadro, gastado = nil, 0
	local function alDia()
		if cuadro ~= ARNES.ahora then cuadro, gastado = ARNES.ahora, ARNES.otros end
	end
	function T.Abrir() alDia() return P.Reloj() end
	function T.Cerrar(t0) alDia() gastado = gastado + (P.Reloj() - t0) end
	function T.Queda() alDia() return math.max(0, T.TOPE - gastado) end
	function T.Limite(propio, minimo)
		local q = T.Queda()
		if propio and q > propio then q = propio end
		if minimo and q < minimo then q = minimo end
		return q
	end
	ARNES.Tarea = T
end
"""


def leer(ruta):
    with open(ruta, "rb") as f:
        return f.read().decode("utf-8")


class Arnes:
    def __init__(self, mapas=(0, 1), grafo=False, red=True):
        import lupa.lua51 as lua51
        self.lua = L = lua51.LuaRuntime(unpack_returned_tuples=True)
        self.red = Red() if red else None
        g = L.globals()
        g.PY_RELOJ = time.perf_counter
        L.execute(PRELUDIO)

        def red_lua(c, x1, y1, x2, y2):
            if not self.red:
                return None, "sinDatos"
            pts, yd = self.red.camino(int(c), x1, y1, x2, y2)
            return L.table(*pts), yd
        g.ARNES_RED = red_lua
        viaje = os.path.join(RAIZ, "motor", "Alfa", "Viaje")
        cargar = L.eval("function(s, n) local f, e = loadstring(s, '@' .. n) if not f then error(e) end return f() end")
        for n in ("SenderosPartes.lua", "Senderos.lua", "Puertas.lua", "Piso.lua", "Buscador.lua"):
            cargar(leer(os.path.join(viaje, n)), n)
        # (BUSCADOR_SENDEROS: una carpeta con los Mapa<m>_<k>.lua de una versión fija, p. ej. los de HEAD, mientras
        # tools/senderos.py vuelve a armar los de src/)
        fijos = os.environ.get("BUSCADOR_SENDEROS")
        if fijos:
            for m in mapas:
                for n in sorted(os.listdir(fijos)):
                    if n.startswith("Mapa%d_" % m) and n.endswith(".lua"):
                        L.execute(leer(os.path.join(fijos, n)))
        else:
            sys.path.insert(0, os.path.join(RAIZ, "tools"))
            import senderos as SD
            for m in mapas:
                for ruta in SD.archivos_lua(m):
                    L.execute(leer(ruta))
        self.mapas = mapas
        self.Se = L.eval("AlfaViaje._p.Senderos")
        self.Pu = L.eval("AlfaViaje._p.Puertas")
        self.Bu = L.eval("AlfaViaje._p.Buscador")
        self.V = L.eval("AlfaViaje")
        self.A = L.eval("ARNES")
        if grafo:
            for m in mapas:
                self.cargar_grafo(m)

    # -- el grafo de puertas ---------------------------------------------------
    def claves(self, m):
        return list(self.lua.eval("""function(m)
            local out = {}
            local S = AlfaSenderos
            for clave = 0, 4095 do
                if AlfaViaje._p.Senderos.TextoDe(m, clave) then out[#out + 1] = clave end
            end
            return out
        end""")(m).values())

    def armar_grafo(self, m, claves=None, progreso=True):
        """Arma con Pu.Armar las puertas de todos los pedazos del mapa y las guarda en el caché. -> ruta"""
        os.makedirs(CACHE, exist_ok=True)
        ruta = os.path.join(CACHE, "Puertas%d.lua" % m)
        texto = self.lua.eval("""function(m, clave)
            local Pu = AlfaViaje._p.Puertas
            local g = Pu.Armar(m, clave)
            if not g then return nil end
            return Pu.Texto(g, m, clave), g.n
        end""")
        ks = claves or self.claves(m)
        t0 = time.time()
        out = ["AlfaSenderos.AgregarPuertas(%d, {" % m]
        puertas = 0
        for i, k in enumerate(ks):
            s, n = texto(m, k)
            if s is not None:
                out.append('[%d]="%s",' % (k, s))
                puertas += n or 0
            if progreso and i % 50 == 0:
                print("  mapa %d: %d/%d pedazos, %d puertas, %.0f s" % (m, i, len(ks), puertas, time.time() - t0), flush=True)
            self.lua.execute("AlfaViaje._p.Senderos.SoltarPedazos({})")
        out.append("}, 1)")
        with open(ruta, "wb") as f:
            f.write("\n".join(out).encode("utf-8"))
        print("mapa %d: %d pedazos, %d puertas, %.0f s, %s" % (m, len(ks), puertas, time.time() - t0, ruta))
        return ruta

    def cargar_grafo(self, m):
        # (BUSCADOR_GRAFO=src: el paquete del equipo 1, src/Alfa_Senderos_<X>_Puertas/Puertas<m>.lua)
        if os.environ.get("BUSCADOR_GRAFO") == "src":
            nombre = {0: "Este", 1: "Kalimdor", 2991: "Zephras"}[m]
            ruta = os.path.join(RAIZ, "src", "Alfa_Senderos_%s_Puertas" % nombre, "Puertas%d.lua" % m)
            self.lua.execute(leer(ruta))
            return True
        ruta = os.path.join(CACHE, "Puertas%d.lua" % m)
        if not os.path.exists(ruta):
            return False
        self.lua.execute(leer(ruta))
        return True

    # -- búsquedas ----------------------------------------------------------------
    def sincrono(self, si=True):
        self.lua.execute("AlfaViaje._p.sincrono = %s; ARNES.sincrono = %s" % (("true",) * 2 if si else ("false",) * 2))

    def olvidar(self):
        self.lua.execute("AlfaViaje._p.Senderos.Olvidar(true)")

    def buscar(self, c, x1, y1, x2, y2, z2=None, adentro=False):
        """Una búsqueda de punta a punta (síncrona). -> dict"""
        self.sincrono(True)
        self.A.adentro = adentro
        self.A.c, self.A.x, self.A.y = c, x1, y1
        self.A.ahora = self.A.ahora + 1000
        self.olvidar()
        med = self.V.SenderosMedidas()
        n0 = med.nodos
        t0 = time.perf_counter()
        r = self.lua.eval("""function(c, x1, y1, x2, y2, z2)
            return AlfaViaje.PedirCamino(c, x1, y1, x2, y2, { z2 = z2 })
        end""")(c, x1, y1, x2, y2, z2)
        dt = (time.perf_counter() - t0) * 1000
        res = {"ms": dt, "nodos": med.nodos - n0, "estado": r.estado, "motivo": r.motivo, "fuente": r.fuente,
               "porNivel": med.porNivel, "planas": med.planas}
        if r.pts:
            res["pts"] = [r.pts[k] for k in range(1, len(r.pts) + 1)]
            res["yd"] = r.yardas
        return res

    def simular(self, c, x1, y1, x2, y2, fps=60, otros=0.0, vel=0.0, max_s=60, z2=None, preguntar=0.1):
        """La búsqueda cuadro a cuadro: el jugador camina en recta hacia la meta a `vel` yd/s y pregunta cada
        `preguntar` s (como la flecha). -> dict con t de la forma, t del camino, peor cuadro, versiones."""
        L = self.lua
        self.sincrono(False)
        self.olvidar()
        L.execute("AlfaNucleo = { Tarea = ARNES.Tarea }")
        self.A.otros = otros
        self.A.c, self.A.x, self.A.y = c, x1, y1
        self.A.ahora = self.A.ahora + 1000
        self.A.cola = L.table()
        pedir = L.eval("""function(c, x1, y1, x2, y2, z2)
            local r = AlfaViaje.PedirCamino(c, x1, y1, x2, y2, { z2 = z2 })
            return r
        end""")
        correr = L.eval("""function()
            local q = ARNES.cola
            ARNES.cola = {}
            for i = 1, #q do q[i]() end
            return #ARNES.cola
        end""")
        dt = 1.0 / fps
        t = 0.0
        px, py = x1, y1
        dx, dy = x2 - x1, y2 - y1
        d = math.hypot(dx, dy) or 1
        ux, uy = dx / d, dy / d
        res = {"forma": None, "listo": None, "fallo": None, "peor": 0.0, "versiones": 0, "cuadros": 0, "cpu": 0.0}
        r = None
        prox = 0.0
        med = self.V.SenderosMedidas()
        b0 = med.buscadas
        while t < max_s:
            self.A.ahora = self.A.ahora + dt
            t += dt
            px += ux * vel * dt
            py += uy * vel * dt
            self.A.x, self.A.y = px, py
            c0 = time.perf_counter()
            if t >= prox:
                prox = t + preguntar
                r = pedir(c, px, py, x2, y2, z2)
            n = correr()
            cpu = (time.perf_counter() - c0) * 1000
            res["peor"] = max(res["peor"], cpu)
            if n or cpu > 0.5:
                res.setdefault("ms", []).append(cpu)
            res["cpu"] += cpu
            res["cuadros"] += 1
            if r is not None:
                if r.estado == "forma" and res["forma"] is None:
                    res["forma"] = t
                if r.estado == "listo" and res["listo"] is None:
                    res["listo"] = t
                    res["yd"] = r.yardas
                if r.estado == "fallo" and res["fallo"] is None:
                    res["fallo"] = t
                    res["motivo"] = r.motivo
                res["versiones"] = r.version
            if res["listo"] is not None and n == 0:
                break
        res["buscadas"] = med.buscadas - b0
        res["tiradas"] = med.tiradas
        return res
