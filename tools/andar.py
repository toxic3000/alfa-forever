"""Las caminatas de verdad entre los lugares de la red de viaje (Alfa 1.5.8, planificador).

Uso (desde la raíz, después de `python -I tools/viajes.py`):
  python -I tools/andar.py            mide y escribe src/Alfa_Viajes/Andar.lua (y lo agrega a su .toc)
  python -I tools/andar.py --ver      mide y cuenta, sin escribir
  python -I tools/andar.py --mapa 1   solo un continente (para probar; no escribe)
  python -I tools/andar.py --puertas  (1.7.2) solo lo de cada lugar a las puertas de su pedazo (un minuto)
  python -I tools/andar.py --revisar  Andar.lua al día con los lugares de Alfa_Viajes (sin medir; lo corre prueba.py)

Hasta la 1.5.7 el plan del viaje (motor/Alfa/Viaje/Ruta.lua) contaba toda caminata como la recta x1,25:
de Theramore a Gadgetzan «10 min a pie» mientras la flecha caminaba otra cosa, y un vuelo o un barco que
convenía nunca salía. Aquí se mide, fuera del juego, lo que de verdad se camina por el mapa a pie de Alfa
(Senderos: fuentes/senderos/<mapa>/red.pkl, armado del terreno del juego instalado con tools/senderos.py)
entre los lugares de la red de viaje del mismo continente: maestros de vuelo, muelles, portales, posadas y
los destinos de los hechizos de viaje (src/Alfa_Viajes, tal como los lee el juego). Un Dijkstra por las
celdas del mapa a pie con el mismo costo que el buscador del juego (Senderos.lua: suelo 1, agua baja 1,3,
a nado 3); de cada camino se guardan sus yardas, las de nado contadas como a pie (x NADO: se nada más
lento). Solo parejas a MAX_RECTA yardas en recta o menos (más lejos el plan usa el rodeo de las parejas
cercanas o la recta).

Sale Andar.lua (lo lee motor/Alfa/Viaje/Datos.lua: red.anclas y red.andar):
  anclas  id<TAB>continente,x,y      (el lugar, con los mismos números que su archivo de Alfa_Viajes)
  andar   id<TAB>otro,yardas,...     (de ida y vuelta: cada pareja una vez, otro > id)
  puertas id<TAB>continente,x,y;a,b,...   (1.7.2) lo que cuesta ir de cada maestro de vuelo, muelle y portal a
          cada puerta de su pedazo del mapa a pie (Alfa_Senderos_*_Puertas, en su orden; vacío: no se llega sin
          salir del pedazo). El juego mide el resto hasta tu destino (V.MedirCaminatas) sin leer el mapa fino de
          cada lugar; antes contaba la recta a la puerta, aunque hubiera una sierra en medio, y mandaba a
          volar a Flama Cresta para caminar 4078 yd que decía que eran 1499.

Solo números y derivados del terreno (como los Senderos); nada de otros addons ni de webs. Necesita numpy y
scipy (el python del sistema los trae; el .venv no). Cuando cambie el mapa a pie (tools/senderos*.py) o su
costo (Senderos.lua: COSTO), se vuelve a correr (y python -I tools/legal.py --huellas).
"""
from __future__ import annotations

import math
import pathlib
import pickle
import re
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
PAQUETE = RAIZ / "src" / "Alfa_Viajes"
SENDEROS = RAIZ / "fuentes" / "senderos"
CONTINENTES = (0, 1)

MAX_RECTA = 9000.0   # yardas en recta: parejas más lejanas no se miden
LIMITE = 3.0         # el Dijkstra no pasa de MAX_RECTA x LIMITE de costo
NADO = 1.48          # a nado se va a ~4,7 yd/s contra 7 a pie: sus yardas cuentan así
COSTO_NADO, COSTO_BAJA = 3.0, 1.3   # lo mismo que motor/Alfa/Viaje/Senderos.lua (COSTO: a nado, agua baja)
PEGAR = 45.0         # yardas: un lugar se pega a la celda del mapa a pie más cercana a esta distancia
PEGAR_Z = 12.0       # yardas de alto: con su altura, la celda de ese piso
MIN_COMP = 200       # lo mismo que tools/senderos_empacar.py (las partes más chicas no viajan)

CABECERA = ("-- Alfa - Viajes: armado por tools/andar.py (1.5.8) con el mapa a pie de Alfa (Senderos, del terreno\n"
            "-- del juego instalado; su pendiente y lo que no se pisa usan VMaNGOS y CMaNGOS) entre los lugares de esta\n"
            "-- red de viaje; ver LEEME.md. No se edita a mano. Solo números.\n"
            "-- anclas: id<TAB>continente,x,y | andar: id<TAB>otro,yardas,... (lo que se camina; de ida y vuelta)\n"
            "local V = AlfaViaje if not (V and V.Agregar) then return end\n")


def bloque(tipo, filas):
    return f'V.Agregar("{tipo}", [[\n' + "\n".join(filas) + "\n]])\n"


# ---------------------------------------------------------------------------
# Los lugares (de los archivos de Alfa_Viajes, como el juego los lee)
# ---------------------------------------------------------------------------
P3 = r"(-?\d+),(-?[\d.]+),(-?[\d.]+)"


def lugares():
    """-> [(c, xs, ys, z | None, qué)]: los lugares de la red, sin repetir (por su texto)."""
    out, vistos = [], set()

    def poner(c, xs, ys, z, que):
        k = (int(c), xs, ys)
        if k in vistos:
            return
        vistos.add(k)
        out.append((int(c), xs, ys, z, que))

    def lineas(nombre):
        p = PAQUETE / nombre
        if not p.exists():
            raise SystemExit(f"Falta {p}: corre antes python -I tools/viajes.py")
        for linea in p.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^(\d+)\t(.*)$", linea)
            if m:
                yield m.group(1), m.group(2)

    for i, s in lineas("Nodos.lua"):
        f = s.split(";")
        poner(f[0], f[1], f[2], None, "n" + i)
    for i, s in lineas("Transportes.lua"):
        f = s.split(";")
        for k, lado in ((3, 8), (4, 9)):
            m = re.match("^" + P3 + "$", f[k])
            if m:
                z = float(f[lado]) if len(f) > lado and f[lado] else None
                poner(m.group(1), m.group(2), m.group(3), z, "t" + i)
    for i, s in lineas("Portales.lua"):
        for parte in s.split(";")[:2]:
            m = re.match("^" + P3 + "$", parte)
            if m:
                poner(m.group(1), m.group(2), m.group(3), None, "p" + i)
    for i, s in lineas("Posadas.lua"):
        m = re.match("^" + P3 + "$", s)
        if m:
            poner(m.group(1), m.group(2), m.group(3), None, "h" + i)
    for i, s in lineas("Hechizos.lua"):
        m = re.match("^" + P3, s)
        if m:
            poner(m.group(1), m.group(2), m.group(3), None, "s" + i)
    return out


def alturas_de_vuelo():
    """La altura de cada maestro de vuelo (TaxiNodes del juego instalado), para pegarlo a su piso (Cima del
    Trueno, Entrañas...). -> {id: z} (vacío sin el juego)"""
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import viajes
        nodos, _ = viajes.vuelos_del_juego()
        return {i: n["z"] for i, n in nodos.items()}
    except Exception as e:  # noqa: BLE001 (sin el juego, se pega sin altura)
        print(f"  (sin las alturas del juego: {e})")
        return {}


# ---------------------------------------------------------------------------
# El mapa a pie
# ---------------------------------------------------------------------------
def medir(mapa, anclas, ver=print):
    """Lo que se camina entre cada pareja de `anclas` (del mapa) a MAX_RECTA o menos.
    -> {(i, j): yardas} con i < j (índices de anclas)"""
    import numpy as np
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    sys.path.insert(0, str(RAIZ / "tools"))
    import senderos_terreno as AT
    t0 = time.time()
    with open(SENDEROS / str(mapa) / "red.pkl", "rb") as f:
        r = pickle.load(f)
    nodos, lados, comp, tam = r["nodos"], r["lados"], r["comp"], r["tam"]
    n = len(nodos)
    A = np.fromiter((q[0] for q in nodos), dtype=np.int32, count=n)
    B = np.fromiter((q[1] for q in nodos), dtype=np.int32, count=n)
    R = np.fromiter((q[2] for q in nodos), dtype=np.int32, count=n)
    C = np.fromiter((q[3] for q in nodos), dtype=np.int32, count=n)
    Z = np.fromiter((q[4] for q in nodos), dtype=np.float64, count=n)
    nado = np.fromiter((bool(q[5]) for q in nodos), dtype=bool, count=n)
    baja = np.fromiter((bool(q[6]) for q in nodos), dtype=bool, count=n)
    grande = np.fromiter((tam[comp[i]] >= MIN_COMP for i in range(n)), dtype=bool, count=n)
    cel = AT.T / 64.0
    X = (32 - B) * AT.T - (R + 0.5) * cel
    Y = (32 - A) * AT.T - (C + 0.5) * cel
    costo = np.where(nado, COSTO_NADO, np.where(baja, COSTO_BAJA, 1.0))
    # 1.5.8: el mismo costo que el mapa a pie empacado (tools/senderos.py empacar, equipo 1), si sus herramientas
    # están: los caminos pintados del juego (0,8), la pendiente sostenida de cada nodo (AlfaSenderos.PENDIENTE) y
    # lo que no se pisa (zonas escondidas y cierres a mano) fuera. Sin ellas, el costo de antes (suelo, agua).
    fuera = np.zeros(n, dtype=bool)
    try:
        import senderos as SD
        import senderos_empacar as E
        import senderos_leer as SL
        ruta_c = SENDEROS / str(mapa) / "caminos_celdas.pkl"
        caminos = None
        if ruta_c.exists():
            with open(ruta_c, "rb") as f:
                caminos = pickle.load(f)
            camino = np.zeros(n, dtype=bool)
            for k, q in enumerate(nodos):
                fr = caminos.get((q[0], q[1]))
                if fr is not None and not q[5] and fr[q[2] * 64 + q[3]] >= E.CAMINO_MIN:
                    camino[k] = True
            costo = np.where(camino, SL.COSTO[3], costo)
        try:
            import senderos_pendiente as PE
            pend, _ = PE.clases(r, caminos, camino_min=E.CAMINO_MIN)
            mult = np.asarray([PE.MULT.get(k, 1.0) for k in range(max(PE.MULT) + 1)])
            costo = costo * mult[np.asarray(pend, dtype=np.int64)]
            ver(f"  mapa {mapa}: pendiente por nodo {[int((np.asarray(pend) == k).sum()) for k in range(4)]}")
        except (ImportError, AttributeError, KeyError, TypeError, ValueError) as e:
            ver(f"  mapa {mapa}: sin la pendiente del mapa a pie ({e})")
        try:
            import senderos_escondidas as ES
            fz, _ = ES.zonas_escondidas(r, ES.anclas(mapa), avisar=lambda t: None)
            quitar = {i for i, rr in enumerate(comp) if rr in fz} | SD.cierres(mapa, r)
            if quitar:
                fuera[np.fromiter(quitar, dtype=np.int64, count=len(quitar))] = True
            ver(f"  mapa {mapa}: {len(quitar)} nodos que no se pisan (zonas escondidas y cierres)")
        except (ImportError, AttributeError, KeyError, TypeError, ValueError) as e:
            ver(f"  mapa {mapa}: sin las zonas escondidas del mapa a pie ({e})")
    except ImportError as e:
        ver(f"  mapa {mapa}: sin las herramientas del mapa a pie ({e}): el costo de antes")
    grande = grande & ~fuera
    L = np.asarray(lados, dtype=np.int64)
    u, v = L[:, 0], L[:, 1]
    # red.pkl une cada celda con sus 4 vecinas; el buscador del juego también camina en diagonal
    # (Senderos.lua: DIAG). Sin las diagonales los caminos salen hasta 1,4 veces más largos: un cuadro
    # abierto (sus cuatro lados unidos) suma sus dos diagonales.
    gx, gy = B * 64 + R, A * 64 + C
    dx_, dy_ = gx[v] - gx[u], gy[v] - gy[u]
    abajo = np.full(n, -1, dtype=np.int64)
    derecha = np.full(n, -1, dtype=np.int64)
    for (p, q, dd) in ((u, v, dx_), (v, u, -dx_)):
        m = dd == 1
        abajo[p[m]] = q[m]
    for (p, q, dd) in ((u, v, dy_), (v, u, -dy_)):
        m = dd == 1
        derecha[p[m]] = q[m]
    base = np.nonzero((abajo >= 0) & (derecha >= 0))[0]
    d1 = derecha[base]
    a1 = abajo[base]
    w1 = abajo[d1]
    w2 = derecha[a1]
    cuadro = (w1 >= 0) & (w1 == w2)
    du = np.concatenate([base[cuadro], d1[cuadro]])
    dv = np.concatenate([w1[cuadro], a1[cuadro]])
    u, v = np.concatenate([u, du]), np.concatenate([v, dv])
    if fuera.any():
        quedan = ~fuera[u] & ~fuera[v]
        u, v = u[quedan], v[quedan]
    largo = np.hypot(X[u] - X[v], Y[u] - Y[v])
    peso = largo * (costo[u] + costo[v]) * 0.5
    peso = np.maximum(peso, 1e-3)
    g = coo_matrix((np.concatenate([peso, peso]), (np.concatenate([u, v]), np.concatenate([v, u]))), shape=(n, n)).tocsr()
    ver(f"  mapa {mapa}: {n} celdas, {len(lados)} pasos y {int(cuadro.sum()) * 2} en diagonal (cargado en {time.time() - t0:.0f} s)")
    # Cada lugar, a su celda (la más cercana de una parte grande; con altura, la de su piso).
    pegado = []
    for (x, y, z) in anclas:
        d = np.hypot(X - x, Y - y)
        cerca = np.nonzero((d <= PEGAR) & grande)[0]
        if len(cerca) == 0:
            pegado.append(-1)
            continue
        if z is not None:
            mismos = cerca[np.abs(Z[cerca] - z) <= PEGAR_Z]
            if len(mismos):
                cerca = mismos
        pegado.append(int(cerca[np.argmin(d[cerca])]))
    sueltos = sum(1 for p in pegado if p < 0)
    if sueltos:
        ver(f"  mapa {mapa}: {sueltos} lugares sin celda del mapa a pie a {PEGAR:g} yd (no se miden)")
    out = {}
    pts = [(x, y) for (x, y, _) in anclas]
    for i, si in enumerate(pegado):
        if si < 0:
            continue
        destinos = [j for j, sj in enumerate(pegado) if j != i and sj >= 0
                    and math.dist(pts[i], pts[j]) <= MAX_RECTA and (min(i, j), max(i, j)) not in out]
        if not destinos:
            continue
        dist, prev = dijkstra(g, directed=False, indices=si, return_predecessors=True, limit=MAX_RECTA * LIMITE)
        for j in destinos:
            sj = pegado[j]
            if not np.isfinite(dist[sj]):
                continue
            # las yardas del camino (no su costo): de la celda de llegada hacia atrás
            yd, k = 0.0, sj
            while k != si and k >= 0:
                p = prev[k]
                if p < 0:
                    break
                tramo = math.hypot(X[k] - X[p], Y[k] - Y[p])
                yd += tramo * (NADO if (nado[k] and nado[p]) else 1.0)
                k = p
            if k != si:
                continue
            # (más lo que hay del lugar a su celda, en recta)
            yd += math.hypot(X[si] - pts[i][0], Y[si] - pts[i][1]) + math.hypot(X[sj] - pts[j][0], Y[sj] - pts[j][1])
            out[(min(i, j), max(i, j))] = max(yd, math.dist(pts[i], pts[j]))
    ver(f"  mapa {mapa}: {len(out)} caminatas medidas en {time.time() - t0:.0f} s")
    return out


PUERTAS_DE = "ntp"    # maestros de vuelo, transportes y portales: los que el plan manda medir (Ruta.lua, pedirMedidas)
PUERTAS_PASO = 2     # yardas-costo por unidad (basta: son para comparar planes)


def puertas_de_lugares(ids, todos):
    """1.7.2: {id: "a,b,..."}: de cada lugar a cada puerta de su pedazo, con los textos empacados (lo que lee el juego)."""
    sys.path.insert(0, str(RAIZ / "tools"))
    import senderos_leer as SL
    import senderos_pendiente as PE
    import senderos_puertas as SP
    out = {}
    for mapa in CONTINENTES:
        fino = SL.Fino.de_archivos(mapa, pendiente=PE.MULT)
        textos = SP.textos_puertas(mapa)
        for k, (c, xs, ys, z) in ids.items():
            if c != mapa or todos[k - 1][4][0] not in PUERTAS_DE:
                continue
            x, y = float(xs), float(ys)
            R0, C0 = SL.celda(x, y)
            # su celda, o la más cercana: de la zona grande si la hay; con altura, la de su piso
            cerca = []
            for dr in range(-5, 6):
                for dc in range(-5, 6):
                    for capa in fino.capas(R0 + dr, C0 + dc):
                        cx, cy = SL.centro(R0 + dr, C0 + dc)
                        alto = fino.info(R0 + dr, C0 + dc, capa)[0] if z is not None else None
                        cerca.append((alto is not None and abs(alto - z) > PEGAR_Z, fino.zona(R0 + dr, C0 + dc, capa) != 1,
                                      math.hypot(cx - x, cy - y), SP._id(R0 + dr, C0 + dc, capa)))
            if not cerca:
                continue
            _, _, d, nodo = min(cerca)
            R, C, _capa = SP._de_id(nodo)
            clave = SP._clave(R, C)
            if clave != SP._clave(R0, C0) or clave not in textos:
                continue   # (su pedazo no tiene puertas, o el lugar cae justo en la orilla del de al lado: la recta de siempre)
            g = SP.leer_grafo(textos[clave], clave)
            orden = [i for l in g["grupos"] for i in l]
            hay = SP._dijkstra_pedazo(fino, {nodo: d}, clave, set(orden))
            if hay:
                out[k] = ",".join(str(round(hay[i] / PUERTAS_PASO)) if i in hay else "" for i in orden)
    return out


def bloque_puertas(ids, todos):
    t0 = time.time()
    p = puertas_de_lugares(ids, todos)
    filas = [f"{k}\t{ids[k][0]},{ids[k][1]},{ids[k][2]};{p[k]}" for k in sorted(p)]
    print(f"puertas: {len(p)} lugares, {sum(map(len, filas)) / 1024:.1f} KB, {time.time() - t0:.0f} s")
    return bloque("puertas", filas)


def huella():
    """La huella del mapa a pie empacado (la de tools/guias.py: cada pedazo de src/Alfa_Senderos_*), para saber si
    cambió desde que se midieron las caminatas. -> texto | None"""
    try:
        sys.path.insert(0, str(RAIZ / "tools"))
        import guias
        textos = [p.read_text(encoding="utf-8") for p in sorted((RAIZ / "src").glob("Alfa_Senderos_*/*.lua"))]
        return guias.huella_senderos(textos) if textos else None
    except Exception:  # noqa: BLE001 (sin la huella, sin aviso)
        return None


def aviso():
    """¿Cambió el mapa a pie desde que se midió Andar.lua? (solo un aviso, como el de las guías) -> texto | None"""
    p = PAQUETE / "Andar.lua"
    if not p.exists():
        return None
    m = re.search(r"^-- senderos: (\w+)$", p.read_text(encoding="utf-8"), re.M)
    h = huella()
    if h and (not m or m.group(1) != h):
        return "el mapa a pie (Senderos) cambió desde que se midió Andar.lua: corre python -I tools/andar.py"
    return None


def revisar():
    """El guardián (lo corre tools/prueba.py con viajes.py --revisar): Andar.lua al día con los lugares de
    Alfa_Viajes (si viajes.py movió o agregó un lugar después, sus caminatas no se encuentran). Sin medir
    nada. -> lista de problemas"""
    p = PAQUETE / "Andar.lua"
    if not p.exists():
        return ["falta src/Alfa_Viajes/Andar.lua: python -I tools/andar.py"]
    texto = p.read_text(encoding="utf-8")
    m = re.search(r'V\.Agregar\("anclas", \[\[\n(.*?)\n\]\]\)', texto, re.S)
    hay = set()
    for linea in (m.group(1).splitlines() if m else ()):
        q = re.match(r"^\d+\t" + P3 + "$", linea)
        if q:
            hay.add((int(q.group(1)), q.group(2), q.group(3)))
    quieren = {(c, xs, ys) for (c, xs, ys, _, _) in lugares() if c in CONTINENTES}
    faltan, sobran = quieren - hay, hay - quieren
    out = []
    if faltan or sobran:
        out.append(f"Andar.lua no está al día con Alfa_Viajes ({len(faltan)} lugares sin medir, {len(sobran)} que ya no "
                   "están): python -I tools/andar.py")
    toc = (PAQUETE / "Alfa_Viajes.toc").read_text(encoding="utf-8")
    if 'V.Agregar("puertas"' not in texto:
        out.append("Andar.lua no trae lo de cada lugar a sus puertas: python -I tools/andar.py --puertas")
    if "Andar.lua" not in toc:
        out.append("Alfa_Viajes.toc no carga Andar.lua: python -I tools/andar.py")
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--revisar" in sys.argv:
        problemas = revisar()
        for m in problemas:
            print("ANDAR", m)
        if aviso():
            print("ANDAR: aviso:", aviso())
        print(f"ANDAR: {len(problemas)} problemas")
        return 1 if problemas else 0
    solo = None
    if "--mapa" in sys.argv:
        solo = int(sys.argv[sys.argv.index("--mapa") + 1])
    escribir = "--ver" not in sys.argv and solo is None
    todos = [l for l in lugares() if l[0] in CONTINENTES]
    zs = alturas_de_vuelo()
    filas_anclas, filas_andar = [], {}
    ids = {}
    for k, (c, xs, ys, z, que) in enumerate(todos, 1):
        ids[k] = (c, xs, ys, z if z is not None else (zs.get(int(que[1:])) if que.startswith("n") else None))
        filas_anclas.append(f"{k}\t{c},{xs},{ys}")
    if "--puertas" in sys.argv:
        p = PAQUETE / "Andar.lua"
        texto = re.sub(r'V\.Agregar\("puertas", \[\[\n.*?\n\]\]\)\n', "", p.read_text(encoding="utf-8"), flags=re.S)
        p.write_bytes((texto + bloque_puertas(ids, todos)).encode("utf-8"))
        print(f"Andar.lua: {p.stat().st_size / 1024:.1f} KB")
        return 0
    for mapa in CONTINENTES:
        if solo is not None and mapa != solo:
            continue
        if not (SENDEROS / str(mapa) / "red.pkl").exists():
            print(f"  (sin fuentes/senderos/{mapa}/red.pkl: corre tools/senderos.py; ese continente sin medir)")
            continue
        claves = [k for k in ids if ids[k][0] == mapa]
        anclas = [(float(ids[k][1]), float(ids[k][2]), ids[k][3]) for k in claves]
        medidas = medir(mapa, anclas)
        for (a, b), yd in medidas.items():
            i, j = claves[a], claves[b]
            filas_andar.setdefault(min(i, j), []).append((max(i, j), round(yd)))
    rodeos = []
    for i, l in filas_andar.items():
        for j, yd in l:
            r = math.dist((float(ids[i][1]), float(ids[i][2])), (float(ids[j][1]), float(ids[j][2])))
            if r >= 400:
                rodeos.append(yd / r)
    if "--detalle" in sys.argv:
        quien = {k: todos[k - 1][4] for k in ids}
        filas = []
        for i, l in filas_andar.items():
            for j, yd in l:
                r = math.dist((float(ids[i][1]), float(ids[i][2])), (float(ids[j][1]), float(ids[j][2])))
                filas.append((yd / max(r, 1), quien[i], quien[j], round(r), yd))
        filas.sort()
        for f in filas[-25:]:
            print(f"  rodeo {f[0]:.2f}  {f[1]:>8} > {f[2]:<8} recta {f[3]:5d}  camina {f[4]:5d}")
        for a, b in (("n32", "n39"), ("n32", "n80"), ("n25", "n80"), ("n22", "n25"), ("n2", "n5"), ("n5", "n3276")):
            for f in filas:
                if {f[1], f[2]} == {a, b}:
                    print(f"  {a} > {b}: recta {f[3]}  camina {f[4]}  ({f[0]:.2f})")
    rodeos.sort()
    if rodeos:
        print(f"lugares: {len(ids)}, caminatas: {sum(len(l) for l in filas_andar.values())}; rodeo (yardas / recta): "
              f"mediana {rodeos[len(rodeos) // 2]:.2f}, p90 {rodeos[9 * len(rodeos) // 10]:.2f}, máx {rodeos[-1]:.2f}")
    andar = [f"{i}\t" + ",".join(f"{j},{yd}" for j, yd in sorted(l)) for i, l in sorted(filas_andar.items())]
    h = huella()
    texto = (CABECERA + (f"-- senderos: {h}\n" if h else "") + bloque("anclas", filas_anclas) + bloque("andar", andar)
             + (bloque_puertas(ids, todos) if escribir else ""))
    print(f"Andar.lua: {len(texto.encode('utf-8')) / 1024:.1f} KB")
    if escribir:
        (PAQUETE / "Andar.lua").write_bytes(texto.encode("utf-8"))
        toc = PAQUETE / "Alfa_Viajes.toc"
        t = toc.read_bytes().decode("utf-8")
        if "Andar.lua" not in t:
            toc.write_bytes((t.rstrip("\n") + "\nAndar.lua\n").encode("utf-8"))
        print("escrito src/Alfa_Viajes/Andar.lua")
    return 0


if __name__ == "__main__":
    sys.exit(main())
