"""El mapa a pie de Alfa: por dónde se camina en los dos continentes.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Se arma desde el juego instalado (terreno, agua, edificios y objetos con los
que choca tu personaje; tools/casc.py, senderos_terreno.py, senderos_modelos.py,
senderos_suelo.py, senderos_celdas.py). Nada viene de otros addons ni de sitios web.

    python -I tools/senderos.py extraer [0|1] [--rehacer]   cada pedazo -> fuentes/senderos/<mapa>/<A>_<B>.pkl
    python -I tools/senderos.py unir [0|1]                   la red de todo el continente -> fuentes/senderos/<mapa>/red.pkl
    python -I tools/senderos.py ruta MAPA X1 Y1 X2 Y2 [png]  un camino de prueba (y su dibujo sobre el minimapa)
    python -I tools/senderos.py empacar [0|1|2991]       -> src/Alfa_Senderos_Este(_2..), _Kalimdor(_2..), _Zephras
                                                            y el indice motor/Alfa/Viaje/SenderosPartes.lua (1.5.7)
    python -I tools/senderos.py lua MAPA X1 Y1 X2 Y2 [png]   el mismo camino con el buscador del juego (Senderos.lua)

1.5.8 (navegación de raíz): `extraer` guarda de cada piso si es de adentro y su área del juego; `empacar` deja fuera las
zonas que no se pisan (tools/senderos_escondidas.py) y los cierres (tools/senderos_cierres.json), pone la pendiente de
cada nodo (tools/senderos_pendiente.py) y arma el grafo de puertas de cada continente (tools/senderos_puertas.py, en
src/<paquete>_Puertas). Formato: docs/notas-1.5.8/senderos.md, «Contrato».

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
            # (1.5.8: + de adentro y el área del juego de cada nodo, índices 10 y 11)
            nodos.append((A, B, r, c, n["z"], n["nado"], n["baja"], n["abierta"], n["n"], n["objeto"],
                          n.get("interior", False), n.get("area", 0)))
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


def nombre_parte(paquete, k):
    """1.5.7 (H1): el paquete de la franja k de un mapa (la primera conserva el nombre de antes: así no
    queda una carpeta huérfana al actualizar)."""
    return paquete if k == 1 else "%s_%d" % (paquete, k)


def carpetas_partes(mapa):
    """1.5.7: las carpetas de src/ con las franjas de un mapa, en orden: [(k, ruta), ...]."""
    import re
    paquete = PAQUETES[mapa][0]
    out = []
    src = os.path.join(RAIZ, "src")
    for n in os.listdir(src):
        m = re.match(r"^%s(?:_(\d+))?$" % re.escape(paquete), n)
        if m and os.path.isdir(os.path.join(src, n)):
            out.append((int(m.group(1) or 1), os.path.join(src, n)))
    return sorted(out)


def archivos_lua(mapa):
    """1.5.7: todos los archivos del mapa a pie de un mapa (sus franjas: src/<paquete>, <paquete>_2...),
    en orden. Quien cargue Senderos.lua en lupa (tools/) debe ejecutarlos TODOS: el buscador en modo
    síncrono sin LoadAddOn falla en voz alta si le falta una franja."""
    out = []
    for _, carpeta in carpetas_partes(mapa):
        for n in sorted(os.listdir(carpeta)):
            if n.startswith("Mapa") and n.endswith(".lua"):
                out.append(os.path.join(carpeta, n))
    return out


def archivos_saltos(mapa):
    """1.5.10: las bajadas de un mapa (tools/senderos_saltos.py), una por franja."""
    return [os.path.join(c, n) for _, c in carpetas_partes(mapa) for n in sorted(os.listdir(c)) if n.startswith("Saltos")]


INDICE = os.path.join(RAIZ, "motor", "Alfa", "Viaje", "SenderosPartes.lua")
INDICE_CABECERA = """-- Alfa - Viaje: las franjas del mapa a pie (1.5.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo escribe tools/senderos.py empacar (no se edita a mano). Cada continente va en franjas de filas
-- de pedazos (533 yd de alto), una por paquete a pedido: Senderos.lua carga primero la de donde estás
-- y las demás solo cuando una búsqueda llega a ellas (antes, el continente entero en un cuadro).
--   AlfaSenderos.PARTES[mapa] = { { paquete, fila desde, fila hasta }, ... }   (fila = clave // 64)
-- 1.5.8: el grafo de puertas de cada continente (buscar por niveles, un paquete a pedido), el formato de los
-- pedazos (6: con atributos) y los costos con los que se calculó el grafo: el buscador los lee de aquí
-- (costo de un nodo = COSTO[clase de suelo] * PENDIENTE[clase de pendiente]). Formato: docs/notas-1.5.8/senderos.md.
AlfaSenderos = AlfaSenderos or {}
AlfaSenderos.PARTES = {
"""


def _num(v):
    return ("%.4f" % v).rstrip("0").rstrip(".") if v != int(v) else "%d" % v


def puertas_indice():
    """{mapa: paquete} de los paquetes del grafo de puertas que hay en src/."""
    out = {}
    for mapa in sorted(PAQUETES):
        pq = PAQUETES[mapa][0] + "_Puertas"
        if os.path.exists(os.path.join(RAIZ, "src", pq, pq + ".toc")):
            out[mapa] = pq
    return out


def indice_partes():
    """Las franjas de cada mapa según los .toc de src/ (X-Filas): {mapa: [(k, paquete, desde, hasta)]}."""
    import re
    out = {}
    for mapa in sorted(PAQUETES):
        partes = []
        for k, carpeta in carpetas_partes(mapa):
            toc = os.path.join(carpeta, os.path.basename(carpeta) + ".toc")
            if not os.path.exists(toc):
                continue
            with open(toc, encoding="utf-8") as f:
                texto = f.read()
            m = re.search(r"^## X-Filas: (\d+)-(\d+)\s*$", texto, re.M)
            if not m:
                raise SystemExit("%s sin «## X-Filas»: corre python -I tools/senderos.py empacar %d" % (toc, mapa))
            partes.append((k, os.path.basename(carpeta), int(m.group(1)), int(m.group(2))))
        if partes:
            out[mapa] = partes
    return out


def texto_indice():
    import senderos_empacar as E
    import senderos_leer as SL
    import senderos_pendiente as PE
    filas = []
    for mapa, partes in indice_partes().items():
        filas.append("\t[%d] = { %s },\n" % (mapa, ", ".join('{ "%s", %d, %d }' % (p, a, b) for _, p, a, b in partes)))
    texto = INDICE_CABECERA + "".join(filas) + "}\n"
    # (1.5.8; en una línea cada tabla: tools/empaquetar.py lee las franjas de arriba por su forma)
    pu = puertas_indice()
    if pu:
        texto += "AlfaSenderos.PUERTAS = { %s }\n" % ", ".join('[%d] = "%s"' % (m, p) for m, p in pu.items())
    texto += "AlfaSenderos.FORMATO = %d\n" % E.FORMATO
    texto += "AlfaSenderos.COSTO = { %s }\n" % ", ".join("[%d] = %s" % (k, _num(v)) for k, v in sorted(SL.COSTO.items()))
    texto += "AlfaSenderos.PENDIENTE = { %s }\n" % ", ".join("[%d] = %s" % (k, _num(v)) for k, v in sorted(PE.MULT.items()))
    # 1.5.10: las zonas a las que solo se llega dejándose caer (tools/senderos_saltos.py empacar)
    ruta = os.path.join(AQUI, "senderos_bajadas.json")
    if os.path.exists(ruta):
        import json
        with open(ruta, encoding="utf-8") as f:
            baj = {int(k): v for k, v in json.load(f).items() if v}
        if baj:
            texto += "AlfaSenderos.BAJADAS = { %s }\n" % ", ".join(
                "[%d] = { %s }" % (m, ", ".join("{ %d, %d }" % tuple(p) for p in v)) for m, v in sorted(baj.items()))
    return texto


def escribir_indice():
    """El índice de las franjas (motor/Alfa/Viaje/SenderosPartes.lua), de los .toc de src/."""
    with open(INDICE, "w", encoding="utf-8", newline="\n") as f:
        f.write(texto_indice())


def empacar_paquete(mapas):
    import shutil
    import senderos_empacar as E
    vieja = os.path.join(RAIZ, "src", "Alfa_Senderos")
    if os.path.isdir(vieja):
        shutil.rmtree(vieja)  # (el paquete de los dos continentes juntos, antes de partirlo)
    for mapa in mapas:
        paquete, nombre = PAQUETES[mapa]
        base = os.path.join(RAIZ, "src", paquete)
        os.makedirs(base, exist_ok=True)
        # (1.5.7: la licencia de los elevadores viaja con cada franja: se toma de la carpeta de siempre)
        licencia = os.path.join(base, "LICENSE-VMaNGOS.txt")
        if os.path.exists(licencia):
            with open(licencia, "rb") as f:
                licencia = f.read()
        else:
            licencia = None
        with open(os.path.join(SALIDA, str(mapa), "red.pkl"), "rb") as f:
            red = pickle.load(f)
        ruta_c = os.path.join(SALIDA, str(mapa), "caminos_celdas.pkl")
        caminos = None
        if os.path.exists(ruta_c):
            with open(ruta_c, "rb") as f:
                caminos = pickle.load(f)
        else:
            print("   (sin caminos: corre python -I tools/senderos_caminos.py %d)" % mapa, flush=True)
        # 1.5.8: lo que no se pisa no va (zonas escondidas y cierres); la pendiente de cada nodo
        import senderos_escondidas as ES
        import senderos_pendiente as PE
        fz, _inf = ES.zonas_escondidas(red, ES.anclas(mapa), avisar=lambda t: print(t, flush=True))
        fuera = {i for i, r in enumerate(red["comp"]) if r in fz}
        cerrados = cierres(mapa, red)
        print("   fuera: %d nodos de zonas escondidas, %d de cierres" % (len(fuera), len(cerrados - fuera)), flush=True)
        fuera |= cerrados
        pend, _ = PE.clases(red, caminos, camino_min=E.CAMINO_MIN)
        print("   pendiente: %s nodos por clase" % [sum(1 for i, v in enumerate(pend) if v == k and i not in fuera) for k in range(4)],
              flush=True)
        salida, stats = E.empacar(red, caminos=caminos, fuera=fuera, pend=pend)
        partes = E.partir(salida)
        # (1.5.7: las franjas de antes se rehacen enteras; las de más se quitan. 1.5.8: recién ahora, ya calculadas:
        # mientras se calculaban, quien corría el banco seguía teniendo las de antes)
        for k, carpeta in carpetas_partes(mapa):
            if k > 1:
                shutil.rmtree(carpeta)
        for n in os.listdir(base):
            if n.startswith("Mapa") and n.endswith(".lua"):
                os.remove(os.path.join(base, n))
        hay_elevadores = bool(elevadores(mapa))
        for k, (desde, hasta, claves) in enumerate(partes, 1):
            pq = nombre_parte(paquete, k)
            carpeta = os.path.join(RAIZ, "src", pq)
            os.makedirs(carpeta, exist_ok=True)
            archivos = E.escribir(mapa, salida, carpeta, claves=claves, parte=k, partes=len(partes))
            donde = nombre if len(partes) == 1 else "%s, parte %d de %d" % (nombre, k, len(partes))
            toc = TOC.format(nombre=donde).replace(
                "## Category: Alfa\n", "## Category: Alfa\n## X-Mapa: %d\n## X-Parte: %d\n## X-Filas: %d-%d\n" % (mapa, k, desde, hasta))
            with open(os.path.join(carpeta, pq + ".toc"), "w", encoding="utf-8", newline="\n") as f:
                f.write(toc + "\n".join(archivos) + "\n")
            with open(os.path.join(carpeta, "LEEME.md"), "w", encoding="utf-8", newline="\n") as f:
                leeme = LEEME.format(paquete=pq, nombre=donde)
                if not hay_elevadores:  # (1.5.2: sin elevadores, nada de VMaNGOS: Isla Zephras)
                    leeme = leeme.replace(" Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,\r\nGPL-2.0 o posterior).", "")
                    leeme = leeme.replace(" Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,\nGPL-2.0 o posterior).", "")
                if hay_elevadores:
                    leeme = leeme.replace(
                        "La lee `motor/Alfa/Viaje/Senderos.lua`.",
                        "La lee `motor/Alfa/Viaje/Senderos.lua`.\n\n1.5.8: lo que no se pisa en el juego (el suelo escondido bajo"
                        " las ciudades, cuartos cerrados) no va: se\nreconoce porque ahí no hay PNJ ni objetos de VMaNGOS (GPL-2.0 o"
                        " posterior) ni de CMaNGOS\n(GPL-3.0): solo sus posiciones, para decidir; no viaja ninguna. Cada nodo lleva su pendiente"
                        " sostenida, salvo cerca de los caminos de\nlos bots de CMaNGOS (Alfa_Viajes), si es de adentro y su"
                        " área del juego (números).")
                if len(partes) > 1:
                    leeme = leeme.replace(
                        "La lee `motor/Alfa/Viaje/Senderos.lua`.",
                        "La lee `motor/Alfa/Viaje/Senderos.lua`.\n\n1.5.7: el mapa va en %d franjas de filas, una por paquete;"
                        " esta trae las filas %d a %d y el juego la\ncarga solo cuando hace falta (índice: "
                        "`motor/Alfa/Viaje/SenderosPartes.lua`)." % (len(partes), desde, hasta))
                f.write(leeme)
            if hay_elevadores and licencia and k > 1:
                with open(os.path.join(carpeta, "LICENSE-VMaNGOS.txt"), "wb") as f:
                    f.write(licencia)
            # 1.5.8: qué zonas no van y dónde no cuenta la pendiente salen de posiciones de VMaNGOS y CMaNGOS
            # (PNJ, objetos y los caminos de los bots): la licencia de CMaNGOS viaja con cada franja de los continentes
            _licencia_cmangos(carpeta, hay_elevadores)
            total = sum(os.path.getsize(os.path.join(carpeta, n)) for n in archivos)
            print("%s: filas %d-%d, %d pedazos, %.2f MB" % (pq, desde, hasta, len(claves), total / 1e6), flush=True)
        print("%s: %d franjas | %s" % (paquete, len(partes), stats), flush=True)
        # 1.5.8: el grafo de puertas (HPA*), de los pedazos tal como los lee el juego, en su paquete
        empacar_puertas(mapa, salida, licencia if hay_elevadores else None)
    escribir_indice()
    # 1.5.10: las bajadas (dejarse caer, saltar al agua) encima de lo recién empacado
    import senderos_saltos as SS
    for mapa in mapas:
        if os.path.exists(os.path.join(SALIDA, str(mapa), "saltos.pkl")):
            SS.escoger(mapa)
            SS.empacar(mapa)
    print("índice: %s" % os.path.relpath(INDICE, RAIZ), flush=True)

CIERRES = os.path.join(AQUI, "senderos_cierres.json")


def cierres(mapa, red):
    """1.5.8: los nodos que se cierran a mano (tools/senderos_cierres.json: un paso que el juego no deja, confirmado
    en el juego). -> set de índices de la red."""
    import json
    if not os.path.exists(CIERRES):
        return set()
    with open(CIERRES, encoding="utf-8") as f:
        lista = [c for c in json.load(f).get("cierres", ()) if c.get("activo", True) and c.get("mapa") == mapa]
    out = set()
    for c in lista:
        x, y, r = float(c["x"]), float(c["y"]), float(c["radio"])
        zmin, zmax = c.get("zmin", -1e9), c.get("zmax", 1e9)
        for i, n in enumerate(red["nodos"]):
            cx, cy = centro(n)
            if (cx - x) ** 2 + (cy - y) ** 2 <= r * r and zmin <= n[4] <= zmax:
                out.add(i)
    return out


TOC_PUERTAS = """## Interface: 16001
## Title: |cff8be04eAlfa|r - Senderos ({nombre}, puertas)
## Notes: El grafo de puertas del mapa a pie de Alfa en {nombre}: la forma de una ruta larga al instante.
## Author: toxic3000 - La Jauria
## Version: dev
## X-License: GPL-3.0-only
## Dependencies: Alfa
## LoadOnDemand: 1
## Category: Alfa
## X-Mapa: {mapa}
## X-Puertas: {version}

Puertas{mapa}.lua
"""

LEEME_PUERTAS = """# {paquete}

El grafo de «puertas» del mapa a pie de Alfa (1.5.8) en {nombre}: los pasos entre pedazos del mapa
(533 yd) y lo que cuesta ir de uno a otro sin salir de cada pedazo. Con él, la flecha y el mapa tienen la
forma de una ruta larga al instante y el camino fino se completa pedazo por pedazo (buscar por niveles:
HPA*, Botea, Müller y Schaeffer, 2004; escrito para Alfa desde su descripción). Lo arma
`python -I tools/senderos.py empacar` desde los pedazos del mapa a pie (tools/senderos_puertas.py); no se
edita a mano. Son números. {elevadores}La lee el buscador de `motor/Alfa/Viaje/`.

World of Warcraft es marca de Blizzard Entertainment; Alfa no está afiliado a Blizzard.
"""


def _licencia_cmangos(carpeta, si):
    """1.5.8: LICENSE-CMaNGOS.md (la de Alfa_Viajes) en un paquete del mapa a pie de los continentes."""
    ruta = os.path.join(carpeta, "LICENSE-CMaNGOS.md")
    origen = os.path.join(RAIZ, "src", "Alfa_Viajes", "LICENSE-CMaNGOS.md")
    if si and os.path.exists(origen):
        with open(origen, "rb") as f:
            datos = f.read()
        with open(ruta, "wb") as f:
            f.write(datos)
    elif not si and os.path.exists(ruta):
        os.remove(ruta)


def empacar_puertas(mapa, salida, licencia=None):
    """El paquete del grafo de puertas de un mapa (src/<paquete>_Puertas): .toc, Puertas<m>.lua, LEEME y licencia."""
    import senderos_pendiente as PE
    import senderos_puertas as SP
    paquete, nombre = PAQUETES[mapa]
    pq = paquete + "_Puertas"
    textos = {B * 64 + A: t for (A, B), t in salida.items()}
    grafo, st, _ = SP.armar(mapa, textos, PE.MULT, avisar=lambda t: print(t, flush=True))
    SP.comprobar(mapa, textos, grafo, PE.MULT)
    carpeta = os.path.join(RAIZ, "src", pq)
    os.makedirs(carpeta, exist_ok=True)
    for n in os.listdir(carpeta):
        if n.startswith("Puertas") and n.endswith(".lua"):
            os.remove(os.path.join(carpeta, n))
    with open(os.path.join(carpeta, "Puertas%d.lua" % mapa), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Alfa - Senderos: el grafo de puertas del mapa a pie (mapa %d). Lo arma tools/senderos.py empacar\n"
                "-- (tools/senderos_puertas.py) desde los pedazos del mapa a pie. No se edita a mano. Formato:\n"
                "-- docs/notas-1.5.8/senderos.md («Contrato», punto 4). GPL-3.0.\n" % mapa)
        f.write("local S = AlfaSenderos if not (S and S.AgregarPuertas) then return end\n")
        f.write("S.AgregarPuertas(%d, {\n" % mapa)
        f.writelines('[%d]="%s",\n' % (cl, grafo[cl]) for cl in sorted(grafo))
        f.write("}, %d)\n" % SP.VERSION)
    with open(os.path.join(carpeta, pq + ".toc"), "w", encoding="utf-8", newline="\n") as f:
        f.write(TOC_PUERTAS.format(nombre=nombre, mapa=mapa, version=SP.VERSION))
    elev = ("Los elevadores van como pasos del mapa a pie, unidos con la lista de Alfa_Viajes (VMaNGOS, GPL-2.0 o\n"
            "posterior); los costos llevan la pendiente (sin contar cerca de los caminos de los bots de CMaNGOS,\n"
            "GPL-3.0) y no pasan por lo que no se pisa (decidido con posiciones de VMaNGOS y CMaNGOS). " if licencia else "")
    with open(os.path.join(carpeta, "LEEME.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(LEEME_PUERTAS.format(paquete=pq, nombre=nombre, elevadores=elev))
    _licencia_cmangos(carpeta, bool(licencia))
    ruta_lic = os.path.join(carpeta, "LICENSE-VMaNGOS.txt")
    if licencia:
        with open(ruta_lic, "wb") as f:
            f.write(licencia)
    elif os.path.exists(ruta_lic):
        os.remove(ruta_lic)
    tam = os.path.getsize(os.path.join(carpeta, "Puertas%d.lua" % mapa))
    print("%s: %d puertas, %d pares, %d pedazos, %.2f MB" % (pq, st["puertas"], st["pares"], st["pedazos"], tam / 1e6), flush=True)


class Lua:
    """El buscador del juego (motor/Alfa/Viaje/Senderos.lua) en Lua 5.1, con lo justo alrededor."""

    def __init__(self, mapas=(0, 1)):
        import lupa.lua51 as lua51
        self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute("""
            AlfaBase = { Despues = function(s, f) f() end, Error = function(e) error(e) end,
                Intentar = function(n, f, ...) return pcall(f, ...) end, LlamarProtegido = function(f, ...) return pcall(f, ...) end,
                Emitir = function() end }
            AlfaViaje = { _p = { sincrono = true } }
            local P = AlfaViaje._p
            P.medidas = {}
            function P.EnCombate() return false end
            function P.Reloj() return os.clock() * 1000 end
            function P.Ahora() return os.clock() end
            function P.Mundo() return nil end
            function P.Yardas(c1, x1, y1, c2, x2, y2) return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end
            function P.Faccion() return 0 end
            function IsIndoors() return false end
            AlfaViaje.Camino = function() return nil, "sinDatos" end
        """)
        # (1.5.7: el índice de las franjas, como en el juego; y el buscador. 1.5.8, integración: el buscador por
        # niveles son cuatro archivos, en el orden de Viaje.xml; V.Sendero está en Buscador.lua)
        if os.path.exists(INDICE):
            with open(INDICE, encoding="utf-8") as f:
                self.lua.execute(f.read())
        cargar = self.lua.eval("function(s, n) local f, e = loadstring(s, '@' .. n) if not f then error(e) end return f() end")
        # (1.7.2: LlegadasPie.lua, a qué piso se llega cuando la altura sola engaña)
        for n in ("LlegadasPie.lua", "Senderos.lua", "Puertas.lua", "Piso.lua", "Buscador.lua"):
            ruta = os.path.join(RAIZ, "motor", "Alfa", "Viaje", n)
            if os.path.exists(ruta):
                with open(ruta, encoding="utf-8") as f:
                    cargar(f.read(), n)
        # (1.5.7: todas las franjas de cada mapa, src/<paquete> y src/<paquete>_2...; 1.5.8: y su grafo de puertas)
        for mapa in mapas:
            for ruta in archivos_lua(mapa) + archivos_saltos(mapa):
                with open(ruta, encoding="utf-8") as f:
                    self.lua.execute(f.read())
            for carpeta in sorted(os.listdir(os.path.join(RAIZ, "src"))):
                if not carpeta.endswith("_Puertas"):
                    continue
                for n in ("Puertas%d.lua", "Atajos%d.lua"):
                    ruta = os.path.join(RAIZ, "src", carpeta, n % mapa)
                    if os.path.exists(ruta):
                        with open(ruta, encoding="utf-8") as f:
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
        empacar_paquete([int(a) for a in args[1:]] or sorted(PAQUETES))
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
