"""Arnés de análisis 1.5.8 (área caminos): el buscador de la flecha (motor/Alfa/Viaje/Senderos.lua) en
Lua 5.1 (lupa), con lo justo alrededor para que se porte como en el juego:

  * la red de antes (los bots de CMaNGOS, Alfa_Viajes/Caminos.lua) como V.Camino de Datos.lua: es lo que
    usa Senderos para el corredor y lo que sigue la flecha cuando Senderos falla;
  * modo síncrono (todo de una vez: calidad) o por cuadros (B.Despues(0) = el cuadro que sigue, el reloj
    de verdad para el presupuesto y N.Tarea con lo que ya gastaron otros: tiempos);
  * un gancho al final del archivo (no se toca el original) que guarda las celdas de cada búsqueda.

Solo análisis: no escribe nada del proyecto. Uso: from arnes import Arnes.
"""
from __future__ import annotations

import heapq
import math
import os
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))

GANCHO = r"""
-- ===== arnés 1.5.8 (caminos): solo para medir =====
do
	local t0 = terminar
	terminar = function(b, celdas, motivo, vistos)
		if celdas then
			local c = {}
			for i = 1, #celdas do c[i] = celdas[i] end
			b._celdas = c
		end
		b._vistos = vistos
		return t0(b, celdas, motivo, vistos)
	end
	Se._bandera = bandera
	Se._deId = deId
	Se._busqueda = function() return busqueda end
	Se._cercanos = cercanos
	Se._alturaDe = alturaDe
	-- (olvidar lo buscado y lo leído, sin soltar lo cargado: igual en la 1.5.6 y la 1.5.7)
	Se._olvidarTodo = function()
		busqueda, fallos, hechas = nil, {}, {}
		abiertos, nAbiertos, uso, ultimoId, ultimoP = {}, 0, {}, nil, nil
	end
end
"""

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
}
AlfaViaje = { _p = { sincrono = true } }
local P = AlfaViaje._p
P.medidas = {}
function P.EnCombate() return ARNES.combate end
function P.Reloj() return os.clock() * 1000 end
function P.Ahora() return ARNES.ahora end
function P.Mundo() return ARNES.c, ARNES.x, ARNES.y end
function P.Yardas(c1, x1, y1, c2, x2, y2) return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end
function IsIndoors() return ARNES.adentro end
-- (Forever no da tu altura: V.Altura es nil)
AlfaViaje.Camino = function(c, x1, y1, x2, y2, out) return ARNES_RED(c, x1, y1, x2, y2) end
-- N.Tarea: el cuadro de todo Alfa (8 ms), con lo que ya gastaron otros en este cuadro (ARNES.otros)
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
	function T.Gastado() alDia() return gastado end
	ARNES.Tarea = T
end
"""


def git_show(rev, ruta):
    return subprocess.run(["git", "show", "%s:%s" % (rev, ruta)], cwd=RAIZ, capture_output=True, check=True).stdout.decode("utf-8")


def git_ls(rev, carpeta):
    out = subprocess.run(["git", "ls-tree", "-r", "--name-only", rev, carpeta], cwd=RAIZ, capture_output=True, check=True)
    return out.stdout.decode("utf-8").split()


# ---------------------------------------------------------------------------
# La red de antes (bots de CMaNGOS), como motor/Alfa/Viaje/Datos.lua V.Camino
# ---------------------------------------------------------------------------
class Red:
    DIRECTO = 120

    def __init__(self, texto=None):
        if texto is None:
            texto = open(os.path.join(RAIZ, "src", "Alfa_Viajes", "Caminos.lua"), encoding="utf-8").read()
        bloques = dict(re.findall(r'V\.Agregar\("(\w+)", \[\[\n(.*?)\]\]\)', texto, re.S))
        self.pts = {}
        self.porC = {}
        for l in bloques["puntos"].splitlines():
            i, r = l.split("\t")
            c, x, y = r.split(",")[:3]
            i = int(i)
            self.pts[i] = (int(c), float(x), float(y))
            self.porC.setdefault(int(c), []).append(i)
        self.lados = {}
        for l in bloques["lados"].splitlines():
            a, r = l.split("\t")
            f = r.split(",")
            a = int(a)
            for k in range(0, len(f) - 1, 2):
                b, y = int(f[k]), float(f[k + 1])
                self.lados.setdefault(a, {})[b] = y
                self.lados.setdefault(b, {})[a] = y
        self.vueltas = {}
        for l in bloques.get("vueltas", "").splitlines():
            ab, r = l.split("\t")
            a, b = map(int, ab.split(">"))
            v = list(map(float, re.findall(r"-?\d+(?:\.\d+)?", r)))
            self.vueltas[(a, b)] = [(v[k], v[k + 1]) for k in range(0, len(v) - 1, 2)]

    def cerca(self, c, x, y):
        best, bd = None, 1e18
        for i in self.porC.get(c, []):
            _, px, py = self.pts[i]
            d = (px - x) ** 2 + (py - y) ** 2
            if d < bd:
                best, bd = i, d
        return best, math.sqrt(bd)

    def camino(self, c, x1, y1, x2, y2):
        """-> lista plana x,y,... y yardas (como Datos.lua: de ti en recta al punto de la red más cercano)"""
        recto = math.hypot(x2 - x1, y2 - y1)
        if recto <= self.DIRECTO:
            return [x1, y1, x2, y2], recto
        a, da = self.cerca(c, x1, y1)
        b, db = self.cerca(c, x2, y2)
        if a is None or b is None:
            return [x1, y1, x2, y2], recto
        dist = {a: 0.0}
        de = {}
        h = [(0.0, a)]
        hecho = set()
        while h:
            d, u = heapq.heappop(h)
            if u in hecho:
                continue
            if u == b:
                break
            hecho.add(u)
            for v, y in self.lados.get(u, {}).items():
                nd = d + y
                if nd < dist.get(v, 1e18):
                    dist[v] = nd
                    de[v] = u
                    heapq.heappush(h, (nd, v))
        if b not in dist:
            return [x1, y1, x2, y2], recto
        cad = [b]
        while cad[-1] != a:
            cad.append(de[cad[-1]])
        cad.reverse()
        out = [x1, y1]
        for k, i in enumerate(cad):
            out += [self.pts[i][1], self.pts[i][2]]
            if k + 1 < len(cad):
                j = cad[k + 1]
                v = self.vueltas.get((i, j))
                if v is None and (j, i) in self.vueltas:
                    v = list(reversed(self.vueltas[(j, i)]))
                for px, py in v or []:
                    out += [px, py]
        out += [x2, y2]
        return out, da + dist[b] + db


def largo(pl):
    return sum(math.hypot(pl[k + 2] - pl[k], pl[k + 3] - pl[k + 1]) for k in range(0, len(pl) - 3, 2))


# ---------------------------------------------------------------------------
# El buscador
# ---------------------------------------------------------------------------
class Arnes:
    def __init__(self, mapas=(0, 1), rev=None, red=True, gancho=True, senderos_texto=None, partes_texto=None,
                 archivos=None, rapido=False):
        import lupa.lua51 as lua51
        self.lua = L = lua51.LuaRuntime(unpack_returned_tuples=True)
        self.red = Red(git_show(rev, "src/Alfa_Viajes/Caminos.lua") if rev else None) if red else None
        L.execute(PRELUDIO)
        g = L.globals()

        def red_lua(c, x1, y1, x2, y2):
            if not self.red:
                return None, "sinDatos"
            pts, yd = self.red.camino(int(c), x1, y1, x2, y2)
            return L.table(*pts), yd
        g.ARNES_RED = red_lua
        if red:
            L.execute("AlfaViaje._p.caminos = true")
        # el índice de franjas y el buscador
        if partes_texto is None:
            if rev:
                try:
                    partes_texto = git_show(rev, "motor/Alfa/Viaje/SenderosPartes.lua")
                except subprocess.CalledProcessError:
                    partes_texto = ""
            else:
                partes_texto = open(os.path.join(RAIZ, "motor", "Alfa", "Viaje", "SenderosPartes.lua"), encoding="utf-8").read()
        if partes_texto:
            L.execute(partes_texto)
        if senderos_texto is None:
            senderos_texto = git_show(rev, "motor/Alfa/Viaje/Senderos.lua") if rev else open(
                os.path.join(RAIZ, "motor", "Alfa", "Viaje", "Senderos.lua"), encoding="utf-8").read()
        if rapido:
            # (síncrono: los pedazos de 3 ms solo reparten el trabajo en cuadros; sin cuadros, cada pedazo es una
            # llamada más honda y una búsqueda larga desborda la pila. El camino que sale es el mismo.)
            senderos_texto = re.sub(r"local MS = \d+", "local MS = 1e9", senderos_texto, count=1)
            senderos_texto = re.sub(r"local POR_CUADRO = \d+", "local POR_CUADRO = 1e9", senderos_texto, count=1)
            assert "local MS = 1e9" in senderos_texto and "local POR_CUADRO = 1e9" in senderos_texto
        if gancho:
            senderos_texto = senderos_texto + "\n" + GANCHO
        L.execute(senderos_texto)
        # los paquetes
        if archivos is None:
            archivos = self.archivos(mapas, rev)
        for nombre, texto in archivos:
            L.execute(texto)
        self.Se = L.eval("AlfaViaje._p.Senderos")
        self.V = L.eval("AlfaViaje")
        self.A = L.eval("ARNES")
        self._sendero = L.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
        self._camino = L.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Camino(m, a, b, c, d, nil, z) return p, y, AlfaViaje.FuenteCamino() end")

    @staticmethod
    def archivos(mapas, rev=None):
        PAQ = {0: "Alfa_Senderos_Este", 1: "Alfa_Senderos_Kalimdor", 2991: "Alfa_Senderos_Zephras"}
        out = []
        if rev:
            for m in mapas:
                for ruta in git_ls(rev, "src"):
                    base = ruta.split("/")[1]
                    if (base == PAQ[m] or base.startswith(PAQ[m] + "_")) and re.search(r"/Mapa[^/]*\.lua$", ruta):
                        out.append((ruta, git_show(rev, ruta)))
        else:
            sys.path.insert(0, os.path.join(RAIZ, "tools"))
            import senderos as SD
            for m in mapas:
                for ruta in SD.archivos_lua(m):
                    out.append((ruta, open(ruta, encoding="utf-8").read()))
        return out

    # -- modo síncrono --------------------------------------------------------
    def sincrono(self, si=True):
        self.lua.execute("AlfaViaje._p.sincrono = %s; ARNES.sincrono = %s" % ("true" if si else "false", "true" if si else "false"))

    def olvidar(self):
        self.lua.execute("AlfaViaje._p.Senderos._olvidarTodo()")

    def buscar(self, c, x1, y1, x2, y2, z2=None, adentro=False):
        """Una búsqueda de Senderos de punta a punta (síncrona). -> dict"""
        self.A.adentro = adentro
        self.A.c, self.A.x, self.A.y = c, x1, y1
        self.A.ahora = self.A.ahora + 1000  # (nada de lo de antes vale: memoria de fallos y hechas)
        med = self.V.SenderosMedidas()
        n0, ms0 = med.nodos, med.ms
        import time
        t0 = time.perf_counter()
        pts, info = self._sendero(c, x1, y1, x2, y2, z2)
        dt = (time.perf_counter() - t0) * 1000
        b = self.Se._busqueda()
        r = {"ms": dt, "vistos": b and b._vistos, "corredor": bool(b and b.corredor), "otroPiso": bool(b and b.otroPiso),
             "alInstante": bool(b and b.alInstante)}
        if pts is None:
            r["motivo"] = info
            return r
        l = [pts[k] for k in range(1, len(pts) + 1)]
        r["pts"] = l
        r["yd"] = info
        celdas = b._celdas if b else None
        if celdas:
            r["celdas"] = [celdas[k] for k in range(1, len(celdas) + 1)]
        return r

    def clases(self, c, celdas):
        """Por cada celda del camino: (R, C, capa, clase de costo 0 suelo 1 agua baja 2 a nado 3 camino, altura|None)"""
        out = []
        for idc in celdas:
            R, C, capa = self.Se._deId(idc)
            fl = self.Se._bandera(c, R, C, capa) or 0
            z = self.Se._alturaDe(c, R, C, capa)
            out.append((R, C, capa, (int(fl) // 4) % 4, z if not isinstance(z, tuple) else z[0]))
        return out

    def centro(self, R, C):
        T = 1600 / 3
        CEL = T / 64
        return (2048 - R - 0.5) * CEL, (2048 - C - 0.5) * CEL
