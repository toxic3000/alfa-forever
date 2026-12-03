"""1.5.8, área «anterior»: el buscador de la 1.4.6 (Polestar_Nav, en upstream/, solo para medir en local)
contra Senderos de hoy, en los mismos tramos. Solo mide: no copia nada a Alfa ni escribe fuera de esta carpeta.

Uso (con el .venv por lupa):
  .venv/Scripts/python -I "docs/notas-1.5.8/anterior/comparar.py" [--solo-polestar|--solo-senderos]

Polestar: Path.FindSync (HPA* sobre pedazos ADT + rejilla de 4,17 yd + alisado por vista), con perfil Alianza,
estilo «balanced». Senderos: AlfaViaje.Sendero en modo síncrono (como tools/senderos.py lua).
Imprime por tramo: yardas del camino, puntos, expansiones/nodos y ms de CPU en Lua 5.1 (lupa: el mismo intérprete
que el juego, sin JIT). Los ms sirven para comparar entre los dos, no son los del juego.
"""
import math
import os
import pathlib
import sys
import time
import zlib

RAIZ = pathlib.Path(__file__).resolve().parents[3]
UP = RAIZ / "upstream" / "polestar-0.3.7.2"

# (nombre, mapa, (x, y, z) salida, (x, y, z) llegada): PNJ de VMaNGOS (creature), x norte, y oeste
TRAMOS = [
    ("SW posada -> instructor de cocina (Casco Antiguo)", 0, (-8867.79, 673.67, 97.99), (-8610.90, 364.64, 99.71)),
    ("SW puerta (Marcus Jonathan) -> cocina", 0, (-8953.95, 521.02, 96.54), (-8610.90, 364.64, 99.71)),
    ("SW grifos -> posada de Villadorada", 0, (-8835.76, 490.08, 109.70), (-9462.66, 16.19, 57.05)),
    ("Villadorada -> Villanorte (McBride)", 0, (-9462.66, 16.19, 57.05), (-8902.59, -162.61, 82.02)),
    ("Villadorada -> Colina del Centinela", 0, (-9462.66, 16.19, 57.05), (-10508.80, 1045.23, 60.70)),
    ("Villadorada -> Villa Oscura (posada)", 0, (-9462.66, 16.19, 57.05), (-10516.00, -1161.21, 28.12)),
    ("Villadorada -> Lakeshire (posada)", 0, (-9462.66, 16.19, 57.05), (-9223.98, -2157.12, 64.02)),
    ("Forjaz posada -> Thelsamar posada", 0, (-4840.67, -857.09, 502.00), (-5377.91, -2973.91, 323.25)),
    ("Thelsamar -> Menethil posada", 0, (-5377.91, -2973.91, 323.25), (-3827.93, -831.90, 10.09)),
    ("Entrañas (posadero) -> ruinas de arriba (elevador)", 0, (1399.98, 377.06, -65.94), (1600.0, 220.0, 55.0)),
]


def leer(p):
    return pathlib.Path(p).read_bytes()


class Polestar:
    def __init__(self, mapas=(0,)):
        import lupa.lua51 as lua51
        self.lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
        g = self.lua.globals()

        def descomprimir(s, _metodo=None):
            try:
                return zlib.decompress(bytes(s))
            except Exception:
                return None

        self.lua.execute(b"""
            C_EncodingUtil = {}
            Enum = { CompressionMethod = { Zlib = 1 } }
            debugprofilestop = function() return os.clock() * 1000 end
        """)
        g._py_unzip = descomprimir
        # (funciones de Lua: API.lua pide type(...) == "function"; los mapas de formato 5 traen zlib crudo)
        self.lua.execute(b"""
            C_EncodingUtil.DecompressString = function(s, m) return _py_unzip(s, m) end
            C_EncodingUtil.DecodeBase64 = function(s) return nil end
        """)
        ns = self.lua.eval(b"{}")
        self.ns = ns

        def correr(ruta):
            src = leer(ruta)
            f = self.lua.eval(b"function(src, name) return assert(loadstring(src, name)) end")(src, str(ruta.name).encode())
            f(b"Polestar_Nav", ns)

        nav = UP / "Polestar_Nav"
        for n in ("Nav0.lua", "Nav1.lua", "Nav2991.lua", "Nav2991_1.lua", "Nav2991_2.lua", "Chokepoints.lua"):
            correr(nav / "Nav" / n)
        partes = {0: "Polestar_Nav_EK", 1: "Polestar_Nav_Kalimdor"}
        for m in mapas:
            if m in partes:
                d = UP / partes[m]
                for n in sorted(os.listdir(d), key=lambda s: (len(s), s)):
                    if n.endswith(".lua"):
                        correr(d / n)
        for n in ("Costs.lua", "PathGrid.lua", "Path.lua", "PathJobs.lua"):
            correr(nav / "Routing" / n)
        correr(nav / "API.lua")
        self.find = self.lua.eval(b"""function(m, x1, y1, z1, x2, y2, z2, prof)
            local P = Polestar_NavEngine
            local t0 = os.clock()
            local pts, cost, exp, job = P.FindSync(m, { x = x1, y = y1, z = z1 }, { x = x2, y = y2, z = z2 },
                { waterWalking = false, profile = prof, style = "balanced" })
            local ms = (os.clock() - t0) * 1000
            if type(pts) ~= "table" then return nil, tostring(cost), exp, ms end
            local flat = {}
            for i, p in ipairs(pts) do flat[#flat + 1] = p.x flat[#flat + 1] = p.y end
            return flat, cost, exp, ms, job and job.yards
        end""")

    def camino(self, m, a, b, prof=b"Alliance", con_z=True):
        z1 = a[2] if con_z else None
        z2 = b[2] if con_z else None
        r = self.find(m, a[0], a[1], z1, b[0], b[1], z2, prof)
        flat, cost, exp, ms = r[0], r[1], r[2], r[3]
        if flat is None:
            return None, cost, exp, ms
        l = [flat[k] for k in range(1, len(flat) + 1)]
        pts = [(l[k], l[k + 1]) for k in range(0, len(l), 2)]
        return pts, cost, exp, ms


class Senderos:
    def __init__(self, mapas=(0,)):
        sys.path.insert(0, str(RAIZ / "tools"))
        import senderos  # noqa: E402
        self.L = senderos.Lua(mapas)

    def camino(self, m, a, b, con_z=True):
        lua = self.L.lua
        lua.execute("AlfaViaje._p.Senderos.Olvidar(true)")
        antes = lua.eval("AlfaViaje.SenderosMedidas()")["nodos"]
        t0 = time.process_time()
        r = lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")(
            m, a[0], a[1], b[0], b[1], b[2] if con_z else None)
        ms = (time.process_time() - t0) * 1000
        pts, info = r
        nodos = lua.eval("AlfaViaje.SenderosMedidas()")["nodos"] - antes
        if pts is None:
            return None, info, nodos, ms
        l = [pts[k] for k in range(1, len(pts) + 1)]
        return [(l[k], l[k + 1]) for k in range(0, len(l), 2)], info, nodos, ms


def largo(pts):
    return sum(math.hypot(pts[k + 1][0] - pts[k][0], pts[k + 1][1] - pts[k][1]) for k in range(len(pts) - 1))


def main():
    solo = sys.argv[1] if len(sys.argv) > 1 else ""
    ps = None if solo == "--solo-senderos" else Polestar()
    se = None if solo == "--solo-polestar" else Senderos()
    print("tramo | recta | POLESTAR yd/puntos/expansiones/ms | SENDEROS yd/puntos/nodos/ms")
    for nombre, m, a, b in TRAMOS:
        recta = math.hypot(b[0] - a[0], b[1] - a[1])
        fila = ["%s | %.0f" % (nombre, recta)]
        if ps:
            pts, info, exp, ms = ps.camino(m, a, b)
            plano = ""
            if not pts:  # (como Nav/Walk.lua: un camino con alturas que no sale se pide otra vez sin ellas)
                pts, info, exp2, ms2 = ps.camino(m, a, b, con_z=False)
                exp, ms, plano = exp + exp2, ms + ms2, " sin alturas"
            if pts:
                # en caliente (lo decodificado se queda, como en el juego) y una re-pregunta desde 40 yd de lado
                _, _, expc, msc = ps.camino(m, a, b)
                k = min(3, len(pts) - 1)
                dx, dy = pts[k][0] - pts[0][0], pts[k][1] - pts[0][1]
                L = math.hypot(dx, dy) or 1
                lado = (pts[k][0] - 40 * dy / L, pts[k][1] + 40 * dx / L, None)
                p3, _, expr, msr = ps.camino(m, lado, b, con_z=False)
                fila.append("P %.0f yd (%.2fx) %d pts%s | frio %d exp %.0f ms | caliente %d exp %.0f ms | re-pregunta %s exp %.0f ms" % (
                    largo(pts), largo(pts) / recta, len(pts), plano, exp, ms, expc, msc, expr, msr))
            else:
                fila.append("P sin camino (%s) %s exp %.0f ms" % (info, exp, ms))
        if se:
            pts, info, nodos, ms = se.camino(m, a, b)
            if pts:
                fila.append("S %.0f yd (%.2fx) %d pts %d nodos %.0f ms" % (largo(pts), largo(pts) / recta, len(pts), nodos, ms))
            else:
                fila.append("S sin camino (%s) %d nodos %.0f ms" % (info, nodos, ms))
        print(" | ".join(fila), flush=True)


if __name__ == "__main__":
    main()
