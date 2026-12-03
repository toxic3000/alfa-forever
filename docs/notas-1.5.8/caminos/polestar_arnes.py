"""La 1.4.6 (Polestar_Nav, el buscador de entonces) en Lua 5.1 (lupa), solo para MEDIR: cuánto tarda en
tener camino con su propio presupuesto (3 ms por cuadro, Path.budget) y cuánto mide. Lee los archivos de
upstream/polestar-0.3.7.2 (los mismos que viajaban en Alfa_Nav de la 1.4.6, sin parches) sin copiar nada al
proyecto: es una medición, no una dependencia.
"""
import base64
import os
import time
import zlib

from arnes import RAIZ

UP = os.path.join(RAIZ, "upstream", "polestar-0.3.7.2")
PARTES = {0: "Polestar_Nav_EK", 1: "Polestar_Nav_Kalimdor"}


def _leer(ruta):
    with open(ruta, "rb") as f:
        return f.read()


class Polestar:
    def __init__(self, mapas=(0, 1)):
        import lupa.lua51 as lua51
        self.lua = L = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
        g = L.globals()
        L.execute(b"""
            PS = { cola = {}, ahora = 1000 }
            function debugprofilestop() return os.clock() * 1000 end
            function GetTime() return PS.ahora end
            function InCombatLockdown() return false end
            C_Timer = { After = function(s, f) local q = PS.cola q[#q + 1] = f end }
            Enum = { CompressionMethod = { Zlib = 1, Deflate = 2 } }
            function wipe(t) for k in pairs(t) do t[k] = nil end return t end
        """)

        def dec64(s):
            try:
                return base64.b64decode(s)
            except Exception:
                return None

        def desc(s, metodo=None):
            try:
                return zlib.decompress(s)
            except Exception:
                try:
                    return zlib.decompress(s, -15)
                except Exception:
                    return None
        g[b"PY_DEC64"], g[b"PY_DESC"] = dec64, desc
        L.execute(b"C_EncodingUtil = { DecodeBase64 = function(s) return PY_DEC64(s) end, DecompressString = function(s, m) return PY_DESC(s, m) end }")
        self.ns = L.table()
        self._cargar_parte = {}

        def cargar(nombre):
            if isinstance(nombre, bytes):
                nombre = nombre.decode()
            carpeta = os.path.join(UP, nombre)
            toc = [l.strip() for l in open(os.path.join(carpeta, nombre + ".toc"), encoding="utf-8")
                   if l.strip() and not l.startswith("#")]
            for f in toc:
                self._correr(os.path.join(carpeta, f.replace("\\", os.sep)), nombre)
            return True
        g[b"PY_CARGAR"] = cargar
        L.execute(b"C_AddOns = { LoadAddOn = function(n) return PY_CARGAR(n) end }")
        # Polestar_Nav: su .toc (Nav\Nav.xml = los datos y los pasos estrechos), el buscador y API.lua
        nav = os.path.join(UP, "Polestar_Nav")
        for f in ("Nav/Nav0.lua", "Nav/Nav1.lua", "Nav/Nav2991.lua", "Nav/Nav2991_1.lua", "Nav/Nav2991_2.lua",
                  "Nav/Chokepoints.lua", "Routing/Costs.lua", "Routing/PathGrid.lua", "Routing/Path.lua",
                  "Routing/PathJobs.lua", "API.lua"):
            self._correr(os.path.join(nav, f), "Polestar_Nav")
        self.Path = L.eval(b"Polestar_NavEngine")
        # (la siguiente cosa del cuadro: la cola de C_Timer.After(0); el banco la corre cuadro a cuadro)
        self._find = L.eval(b"""function(m, x1, y1, x2, y2, prof)
            PS.res = nil
            PS.job = Polestar_NavEngine.Find(m, { x = x1, y = y1 }, { x = x2, y = y2 }, function(pts, cost, job)
                PS.res = { pts = pts, cost = cost, yards = job and job.yards, exp = job and job.expansions }
            end, { profile = prof })
            PS.job.urgent = true
            return PS.job
        end""")
        self._coarse = L.eval(b"""function(m, x1, y1, x2, y2, prof)
            PS.resC = nil
            local j = Polestar_NavEngine.FindCoarse(m, { x = x1, y = y1 }, { x = x2, y = y2 }, function(pts, cost, job)
                PS.resC = { pts = pts, cost = cost, yards = job and job.yards }
            end, { profile = prof })
            return j
        end""")
        self._sync = L.eval(b"""function(m, x1, y1, x2, y2, prof)
            local pts, cost, exp, job = Polestar_NavEngine.FindSync(m, { x = x1, y = y1 }, { x = x2, y = y2 }, { profile = prof })
            return pts, cost, exp, job and job.yards
        end""")
        self.PS = L.eval(b"PS")

    def _correr(self, ruta, addon):
        src = _leer(ruta)
        f = self.lua.eval(b"function(s, n) local f, e = loadstring(s, n) if not f then error(e) end return f end")(src, ruta.encode())
        f(addon.encode(), self.ns)

    def sync(self, c, x1, y1, x2, y2, prof=b"Alliance"):
        t0 = time.perf_counter()
        pts, cost, exp, yards = self._sync(c, x1, y1, x2, y2, prof)
        ms = (time.perf_counter() - t0) * 1000
        if pts is None:
            return {"motivo": cost, "ms": ms, "exp": exp}
        return {"yd": yards, "ms": ms, "exp": exp, "n": len(pts)}

    def cuadros(self, c, x1, y1, x2, y2, fps=60, prof=b"Alliance", max_s=120, coarse=True):
        """El buscador por cuadros (su presupuesto: Path.budget ms por cuadro). -> segundos hasta el camino,
        hasta la forma (FindCoarse, lo que dibujaba mientras), cuadros, ms de CPU"""
        PS = self.PS
        PS[b"cola"] = self.lua.table()
        ahora = 1000.0
        if coarse:
            self._coarse(c, x1, y1, x2, y2, prof)
        self._find(c, x1, y1, x2, y2, prof)
        cuadros, cpu, t_forma, t_camino = 0, 0.0, None, None
        while ahora - 1000 < max_s:
            cuadros += 1
            ahora += 1.0 / fps
            PS[b"ahora"] = ahora
            q = PS[b"cola"]
            PS[b"cola"] = self.lua.table()
            fs = [q[k] for k in range(1, len(q) + 1)]
            t0 = time.perf_counter()
            for f in fs:
                f()
            cpu += (time.perf_counter() - t0) * 1000
            if t_forma is None and PS[b"resC"] is not None:
                t_forma = ahora - 1000
            if PS[b"res"] is not None:
                t_camino = ahora - 1000
                break
            if not fs and len(PS[b"cola"]) == 0:
                break
        r = PS[b"res"]
        out = {"seg": t_camino, "forma": t_forma, "cuadros": cuadros, "cpu": cpu}
        if r is not None:
            out["yd"] = r[b"yards"]
            if r[b"pts"] is None:
                out["motivo"] = r[b"cost"]
        return out
