"""El mapa a pie de Alfa: por dónde se camina en los dos continentes.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Se arma desde el juego instalado (terreno, agua, edificios y objetos con los
que choca tu personaje; tools/casc.py, senderos_terreno.py, senderos_modelos.py,
senderos_suelo.py, senderos_celdas.py). Nada viene de otros addons ni de sitios web.

    python -I tools/senderos.py extraer [0|1] [--rehacer]   cada pedazo -> fuentes/senderos/<mapa>/<A>_<B>.pkl
    python -I tools/senderos.py unir [0|1]                   la red de todo el continente -> fuentes/senderos/<mapa>/red.pkl
    python -I tools/senderos.py ruta MAPA X1 Y1 X2 Y2 [png]  un camino de prueba (y su dibujo sobre el minimapa)
    python -I tools/senderos.py empacar [0|1]            -> src/Alfa_Senderos_Este, src/Alfa_Senderos_Kalimdor
    python -I tools/senderos.py lua MAPA X1 Y1 X2 Y2 [png]   el mismo camino con el buscador del juego (Senderos.lua)

Usa el Python del proyecto (.venv: Pillow) para los dibujos.
"""
import heapq
import math
import multiprocessing as mp
import os
import pickle
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)
SALIDA = os.path.join(RAIZ, "fuentes", "senderos")

import senderos_terreno as AT  # noqa: E402

_C = None
_PED = None
_OBJ = None


def _iniciar(mapa):
    global _C, _PED, _OBJ
    from casc import Casc
    _C = Casc()
    _PED = AT.pedazos(_C, mapa)
    _OBJ = {}


def _uno(args):
    mapa, A, B, ruta = args
    import senderos_celdas as AC
    t0 = time.time()
    try:
        r = AC.pedazo(_C, mapa, A, B, _PED, _OBJ)
    except Exception as e:  # noqa: BLE001 (se informa y se sigue con los demás)
        return (A, B, "error: %r" % e, 0)
    tmp = ruta + ".tmp"
    with open(tmp, "wb") as f:
        pickle.dump(r, f, protocol=pickle.HIGHEST_PROTOCOL)
    os.replace(tmp, ruta)
    if len(_OBJ) > 200:
        _OBJ.clear()
    return (A, B, "ok", time.time() - t0)


def extraer(mapa, rehacer=False, procesos=12):
    from casc import Casc
    c = Casc()
    ped = AT.pedazos(c, mapa)
    carpeta = os.path.join(SALIDA, str(mapa))
    os.makedirs(carpeta, exist_ok=True)
    tareas = []
    for (A, B) in sorted(ped, key=lambda k: (k[1], k[0])):
        ruta = os.path.join(carpeta, "%d_%d.pkl" % (A, B))
        if rehacer or not os.path.exists(ruta):
            tareas.append((mapa, A, B, ruta))
    print("mapa", mapa, "pedazos", len(ped), "por hacer", len(tareas), flush=True)
    if not tareas:
        return
    t0 = time.time()
    hechos = 0
    errores = []
    with mp.Pool(procesos, initializer=_iniciar, initargs=(mapa,)) as pool:
        for A, B, estado, seg in pool.imap_unordered(_uno, tareas, chunksize=1):
            hechos += 1
            if estado != "ok":
                errores.append((A, B, estado))
                print("  ", A, B, estado, flush=True)
            if hechos % 50 == 0 or hechos == len(tareas):
                print("  %d/%d  %.0f s" % (hechos, len(tareas), time.time() - t0), flush=True)
    print("listo:", hechos, "pedazos,", len(errores), "con error", flush=True)


# ---------------------------------------------------------------------------
# La red de todo el continente
# ---------------------------------------------------------------------------
M = 64          # celdas por lado de un pedazo
CEL = AT.T / M  # 8,333 yd


def _unidos_borde(p, q):
    import senderos_suelo as S
    z1, t1, k1, _ = p
    z2, t2, k2, _ = q
    return S.unidos((0, z1, t1, k1), (0, z2, t2, k2))


def unir(mapa):
    """Junta los pedazos: nodos con id global, lados (dentro y entre pedazos), componentes."""
    carpeta = os.path.join(SALIDA, str(mapa))
    pedz = {}
    for nombre in os.listdir(carpeta):
        if nombre.endswith(".pkl") and "_" in nombre and nombre[0].isdigit():
            A, B = map(int, nombre[:-4].split("_"))
            with open(os.path.join(carpeta, nombre), "rb") as f:
                pedz[(A, B)] = pickle.load(f)
    base = {}
    total = 0
    for k in sorted(pedz, key=lambda k: (k[1], k[0])):
        base[k] = total
        total += len(pedz[k]["nodos"])
    print("pedazos", len(pedz), "nodos", total, flush=True)
    lados = set()
    for k, p in pedz.items():
        b = base[k]
        for i, j in p["lados"]:
            lados.add((b + i, b + j))
    # entre pedazos: E con O del de al lado (A+1), S con N del de abajo (B+1)
    cruces = 0
    for (A, B), p in pedz.items():
        for lado, otro, ol in (("E", (A + 1, B), "O"), ("S", (A, B + 1), "N")):
            q = pedz.get(otro)
            if not q:
                continue
            for fila, mios in p["borde"][lado].items():
                suyos = q["borde"][ol].get(fila)
                if not suyos:
                    continue
                for a in mios:
                    for b in suyos:
                        if _unidos_borde(a, b):
                            i, j = base[(A, B)] + a[3], base[otro] + b[3]
                            lados.add((min(i, j), max(i, j)))
                            cruces += 1
    print("lados", len(lados), "cruces de borde", cruces, flush=True)
    # Los elevadores (Cima del Trueno, Entrañas, Poste del Viento Libre, el Gran Elevador...)
    # se mueven: no están en el terreno. Su piso de abajo y el de arriba se unen aquí.
    nodos_ = []
    for k in sorted(pedz, key=lambda k: (k[1], k[0])):
        A, B = k
        for n in pedz[k]["nodos"]:
            r, c = divmod(n["celda"], M)
            nodos_.append((A, B, r, c, n["z"]))
    por_celda = {}
    for i, n in enumerate(nodos_):
        por_celda.setdefault(n[:4], []).append(i)
    unidos_elev = 0
    for (c, x, y, abajo, arriba) in elevadores(mapa):
        mejor = None
        A, B, r0, c0 = celda_de(x, y)
        cerca = []
        for dr in range(-3, 4):
            for dc in range(-3, 4):
                AA, BB, rr, cc = _mover(A, B, r0 + dr, c0 + dc)
                for i in por_celda.get((AA, BB, rr, cc), ()):
                    cx, cy = centro(nodos_[i])
                    cerca.append((i, BB * M + rr, AA * M + cc, math.hypot(cx - x, cy - y), nodos_[i][4]))
        bajos = [t for t in cerca if abs(t[4] - abajo) <= 6]
        altos = [t for t in cerca if abs(t[4] - arriba) <= 6]
        for b in bajos:
            for t in altos:
                if max(abs(b[1] - t[1]), abs(b[2] - t[2])) == 1:
                    d = b[3] + t[3]
                    if mejor is None or d < mejor[0]:
                        mejor = (d, b[0], t[0])
        if mejor:
            lados.add((min(mejor[1], mejor[2]), max(mejor[1], mejor[2])))
            unidos_elev += 1
        else:
            print("   elevador sin pisos en", round(x), round(y), "bajos", len(bajos), "altos", len(altos), flush=True)
    print("elevadores unidos", unidos_elev, flush=True)
    # componentes
    padre = list(range(total))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    for i, j in lados:
        a, b = raiz(i), raiz(j)
        if a != b:
            padre[a] = b
    tam = {}
    for i in range(total):
        r = raiz(i)
        tam[r] = tam.get(r, 0) + 1
    comp = [raiz(i) for i in range(total)]
    grandes = sorted(tam.values(), reverse=True)[:8]
    print("componentes", len(tam), "mayores", grandes, flush=True)
    nodos = []
    for k in sorted(pedz, key=lambda k: (k[1], k[0])):
        A, B = k
        for n in pedz[k]["nodos"]:
            r, c = divmod(n["celda"], M)
            nodos.append((A, B, r, c, n["z"], n["nado"], n["baja"], n["abierta"], n["n"], n["objeto"]))
    red = {"mapa": mapa, "nodos": nodos, "lados": sorted(lados), "comp": comp, "tam": tam}
    with open(os.path.join(carpeta, "red.pkl"), "wb") as f:
        pickle.dump(red, f, protocol=pickle.HIGHEST_PROTOCOL)
    return red


def _mover(A, B, r, c):
    """Una celda fuera de su pedazo -> la del pedazo vecino."""
    while r < 0:
        r += M
        B -= 1
    while r >= M:
        r -= M
        B += 1
    while c < 0:
        c += M
        A -= 1
    while c >= M:
        c -= M
        A += 1
    return A, B, r, c


def elevadores(mapa):
    """Los elevadores de Alfa_Viajes (Elevadores.lua) en este mapa: (c, x, y, abajo, arriba)."""
    out = []
    ruta = os.path.join(RAIZ, "src", "Alfa_Viajes", "Elevadores.lua")
    if not os.path.exists(ruta):
        return out
    for l in open(ruta, encoding="utf-8"):
        partes = l.rstrip("\n").split("\t")
        if len(partes) != 2 or not partes[0].isdigit():
            continue
        f = partes[1].split(";")
        c, x, y = f[0].split(",")
        if int(c) == mapa:
            out.append((int(c), float(x), float(y), float(f[1]), float(f[2])))
    return out


def centro(nodo):
    """(x, y) del mundo del centro de la celda de un nodo."""
    A, B, r, c = nodo[0], nodo[1], nodo[2], nodo[3]
    X0, Y0 = AT.esquina(A, B)
    return X0 - (r + 0.5) * CEL, Y0 - (c + 0.5) * CEL


def celda_de(x, y):
    """(A, B, r, c) de un punto del mundo."""
    A = int(math.floor(32 - y / AT.T))
    B = int(math.floor(32 - x / AT.T))
    X0, Y0 = AT.esquina(A, B)
    return A, B, int((X0 - x) // CEL), int((Y0 - y) // CEL)


class Red:
    def __init__(self, mapa):
        with open(os.path.join(SALIDA, str(mapa), "red.pkl"), "rb") as f:
            r = pickle.load(f)
        self.nodos = r["nodos"]
        self.comp = r["comp"]
        self.tam = r["tam"]
        self.vec = [[] for _ in self.nodos]
        for i, j in r["lados"]:
            self.vec[i].append(j)
            self.vec[j].append(i)
        self.por_celda = {}
        for i, n in enumerate(self.nodos):
            self.por_celda.setdefault(n[:4], []).append(i)

    def costo(self, i):
        n = self.nodos[i]
        return 2.5 if n[5] else (1.3 if n[6] else 1.0)

    def cerca(self, x, y, radio=40.0):
        """Los nodos de la red grande más cerca de un punto (por celdas, en anillos)."""
        A, B, r, c = celda_de(x, y)
        mejores = []
        paso = int(radio // CEL) + 1
        for d in range(paso + 1):
            for dr in range(-d, d + 1):
                for dc in range(-d, d + 1):
                    if max(abs(dr), abs(dc)) != d:
                        continue
                    rr, cc, AA, BB = r + dr, c + dc, A, B
                    while rr < 0:
                        rr += M
                        BB -= 1
                    while rr >= M:
                        rr -= M
                        BB += 1
                    while cc < 0:
                        cc += M
                        AA -= 1
                    while cc >= M:
                        cc -= M
                        AA += 1
                    for i in self.por_celda.get((AA, BB, rr, cc), ()):
                        if self.tam[self.comp[i]] >= 200:
                            cx, cy = centro(self.nodos[i])
                            mejores.append((math.hypot(cx - x, cy - y), i))
            if mejores:
                return [i for _, i in sorted(mejores)[:6]]
        return []

    def camino(self, x1, y1, x2, y2):
        ini = self.cerca(x1, y1)
        fin = set(self.cerca(x2, y2))
        if not ini or not fin:
            return None, 0
        tx, ty = x2, y2
        g = {}
        de = {}
        abiertos = []
        for i in ini:
            cx, cy = centro(self.nodos[i])
            g[i] = math.hypot(cx - x1, cy - y1)
            heapq.heappush(abiertos, (g[i] + math.hypot(cx - tx, cy - ty), i))
        vistos = 0
        hallado = None
        while abiertos:
            f, u = heapq.heappop(abiertos)
            if f > g[u] + math.hypot(*(a - b for a, b in zip(centro(self.nodos[u]), (tx, ty)))) + 1e-6:
                continue
            vistos += 1
            if u in fin:
                hallado = u
                break
            ux, uy = centro(self.nodos[u])
            for v in self.vec[u]:
                vx, vy = centro(self.nodos[v])
                nc = g[u] + math.hypot(vx - ux, vy - uy) * (self.costo(u) + self.costo(v)) / 2
                if nc < g.get(v, 1e18):
                    g[v] = nc
                    de[v] = u
                    heapq.heappush(abiertos, (nc + math.hypot(vx - tx, vy - ty), v))
        if hallado is None:
            return None, vistos
        cadena = [hallado]
        while cadena[-1] in de:
            cadena.append(de[cadena[-1]])
        cadena.reverse()
        return cadena, vistos


def dibujar(mapa, puntos, out, margen=120):
    """El camino sobre el minimapa del juego (para revisar a ojo)."""
    import io
    from PIL import Image, ImageDraw
    from casc import Casc
    c = Casc()
    ped = AT.pedazos(c, mapa)
    xs = [p[0] for p in puntos]
    ys = [p[1] for p in puntos]
    x0, x1 = max(xs) + margen, min(xs) - margen
    y0, y1 = max(ys) + margen, min(ys) - margen
    A0, A1 = int(32 - y0 / AT.T), int(32 - y1 / AT.T)
    B0, B1 = int(32 - x0 / AT.T), int(32 - x1 / AT.T)
    PX = 512
    img = Image.new("RGB", ((A1 - A0 + 1) * PX, (B1 - B0 + 1) * PX))
    for B in range(B0, B1 + 1):
        for A in range(A0, A1 + 1):
            f = ped.get((A, B))
            if f and f[7]:
                try:
                    t = Image.open(io.BytesIO(c.leer_id(f[7]))).convert("RGB").resize((PX, PX))
                    img.paste(t, ((A - A0) * PX, (B - B0) * PX))
                except Exception:  # noqa: BLE001
                    pass
    X0, Y0 = AT.esquina(A0, B0)
    a_px = lambda x, y: ((Y0 - y) / AT.T * PX, (X0 - x) / AT.T * PX)
    dr = ImageDraw.Draw(img)
    pts = [a_px(x, y) for x, y in puntos]
    dr.line(pts, fill=(255, 40, 40), width=4)
    dr.ellipse([pts[0][0] - 8, pts[0][1] - 8, pts[0][0] + 8, pts[0][1] + 8], fill=(40, 255, 40))
    dr.ellipse([pts[-1][0] - 8, pts[-1][1] - 8, pts[-1][0] + 8, pts[-1][1] + 8], fill=(255, 255, 40))
    bx0, by0 = a_px(x0, y0)
    bx1, by1 = a_px(x1, y1)
    img = img.crop((int(max(0, bx0)), int(max(0, by0)), int(bx1), int(by1)))
    img.save(out)


# Un paquete por continente: el juego carga solo el de donde estás (Senderos.lua, Se.ADDONS).
PAQUETES = {0: ("Alfa_Senderos_Este", "los Reinos del Este"), 1: ("Alfa_Senderos_Kalimdor", "Kalimdor"),
            # 1.5.2: Isla Zephras (Skyborne) es un mapa aparte (2991): su propio paquete, chico
            2991: ("Alfa_Senderos_Zephras", "la Isla Zephras")}

TOC = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Senderos ({nombre})
## Notes: El mapa a pie de Alfa en {nombre}: por dónde se camina, hecho con el terreno del juego.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa
## LoadOnDemand: 1
## Category: Alfa

"""

LEEME = """# {paquete}

El mapa a pie de Alfa (1.5.0) en {nombre}: por dónde se camina. Lo arma
`python -I tools/senderos.py extraer|unir|empacar` desde el **terreno del juego instalado**
(alturas, huecos, agua y lava, y la forma con la que chocan edificios y objetos); no se edita
a mano. Nada viene de otros addons ni de sitios web: son números (qué celdas de 8,33 yd se
pisan y con cuáles se unen). Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,
GPL-2.0 o posterior). La lee `motor/Alfa/Viaje/Senderos.lua`.

World of Warcraft es marca de Blizzard Entertainment; Alfa no está afiliado a Blizzard.
"""


def empacar_paquete(mapas):
    import shutil
    import senderos_empacar as E
    vieja = os.path.join(RAIZ, "src", "Alfa_Senderos")
    if os.path.isdir(vieja):
        shutil.rmtree(vieja)  # (el paquete de los dos continentes juntos, antes de partirlo)
    for mapa in mapas:
        paquete, nombre = PAQUETES[mapa]
        carpeta = os.path.join(RAIZ, "src", paquete)
        os.makedirs(carpeta, exist_ok=True)
        for n in os.listdir(carpeta):
            if n.startswith("Mapa") and n.endswith(".lua"):
                os.remove(os.path.join(carpeta, n))
        with open(os.path.join(SALIDA, str(mapa), "red.pkl"), "rb") as f:
            red = pickle.load(f)
        ruta_c = os.path.join(SALIDA, str(mapa), "caminos_celdas.pkl")
        caminos = None
        if os.path.exists(ruta_c):
            with open(ruta_c, "rb") as f:
                caminos = pickle.load(f)
        else:
            print("   (sin caminos: corre python -I tools/senderos_caminos.py %d)" % mapa, flush=True)
        salida, stats = E.empacar(red, caminos=caminos)
        archivos = E.escribir(mapa, salida, carpeta)
        with open(os.path.join(carpeta, paquete + ".toc"), "w", encoding="utf-8", newline="\n") as f:
            f.write(TOC.format(nombre=nombre) + "\n".join(archivos) + "\n")
        with open(os.path.join(carpeta, "LEEME.md"), "w", encoding="utf-8", newline="\n") as f:
            leeme = LEEME.format(paquete=paquete, nombre=nombre)
            if not elevadores(mapa):  # (1.5.2: sin elevadores, nada de VMaNGOS: Isla Zephras)
                leeme = leeme.replace(" Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,\r\nGPL-2.0 o posterior).", "")
                leeme = leeme.replace(" Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,\nGPL-2.0 o posterior).", "")
            f.write(leeme)
        total = sum(os.path.getsize(os.path.join(carpeta, n)) for n in archivos)
        print("%s: %d archivos, %.1f MB | %s" % (paquete, len(archivos), total / 1e6, stats), flush=True)


class Lua:
    """El buscador del juego (motor/Alfa/Viaje/Senderos.lua) en Lua 5.1, con lo justo alrededor."""

    def __init__(self, mapas=(0, 1)):
        import lupa.lua51 as lua51
        self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute("""
            AlfaBase = { Despues = function(s, f) f() end, Error = function(e) error(e) end }
            AlfaViaje = { _p = { sincrono = true } }
            local P = AlfaViaje._p
            P.medidas = {}
            function P.EnCombate() return false end
            function P.Reloj() return os.clock() * 1000 end
            function P.Ahora() return os.clock() end
            AlfaViaje.Camino = function() return nil, "sinDatos" end
        """)
        with open(os.path.join(RAIZ, "motor", "Alfa", "Viaje", "Senderos.lua"), encoding="utf-8") as f:
            self.lua.execute(f.read())
        for mapa in mapas:
            carpeta = os.path.join(RAIZ, "src", PAQUETES[mapa][0])
            for n in sorted(os.listdir(carpeta)):
                if n.startswith("Mapa") and n.endswith(".lua"):
                    with open(os.path.join(carpeta, n), encoding="utf-8") as f:
                        self.lua.execute(f.read())

    def camino(self, mapa, x1, y1, x2, y2, z2=None):
        r = self.lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")(mapa, x1, y1, x2, y2, z2)
        pts, info = r
        if pts is None:
            return None, info
        l = [pts[k] for k in range(1, len(pts) + 1)]
        return [(l[k], l[k + 1]) for k in range(0, len(l), 2)], info


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        return
    cmd = args[0]
    if cmd == "extraer":
        mapas = [int(a) for a in args[1:]] or [0, 1]
        for m in mapas:
            extraer(m, rehacer="--rehacer" in sys.argv)
    elif cmd == "unir":
        for m in [int(a) for a in args[1:]] or [0, 1]:
            unir(m)
    elif cmd == "ruta":
        mapa = int(args[1])
        x1, y1, x2, y2 = map(float, args[2:6])
        red = Red(mapa)
        t0 = time.time()
        cad, vistos = red.camino(x1, y1, x2, y2)
        if not cad:
            print("sin camino; vistos", vistos)
            return
        pts = [(x1, y1)] + [centro(red.nodos[i]) for i in cad] + [(x2, y2)]
        largo = sum(math.hypot(pts[k + 1][0] - pts[k][0], pts[k + 1][1] - pts[k][1]) for k in range(len(pts) - 1))
        print("camino: %d nodos, %.0f yd (recto %.0f), vistos %d, %.2f s" % (
            len(cad), largo, math.hypot(x2 - x1, y2 - y1), vistos, time.time() - t0))
        if len(args) > 6:
            dibujar(mapa, pts, args[6])
    elif cmd == "empacar":
        empacar_paquete([int(a) for a in args[1:]] or [0, 1])
    elif cmd == "lua":
        mapa = int(args[1])
        x1, y1, x2, y2 = map(float, args[2:6])
        z2 = next((float(a.split("=", 1)[1]) for a in sys.argv if a.startswith("--z=")), None)
        L = Lua((mapa,))
        t0 = time.time()
        pts, info = L.camino(mapa, x1, y1, x2, y2, z2)
        med = L.lua.eval("AlfaViaje.SenderosMedidas()")
        if not pts:
            print("sin camino:", info, "| nodos", med["nodos"])
            return
        print("camino: %d puntos, %.0f yd (recto %.0f), nodos %d, %.2f s" % (
            len(pts), info, math.hypot(x2 - x1, y2 - y1), med["nodos"], time.time() - t0))
        if len(args) > 6:
            dibujar(mapa, pts, args[6])
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
