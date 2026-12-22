"""1.9.1: los pasos a nado por debajo del agua, del terreno del juego instalado.

El mapa a pie solo conoce el agua por arriba: una cueva a la que se entra buceando (la del Templo Sumergido) quedaba suelta y
sus misiones salían «sin camino a pie». Aquí se busca, columna por columna, si hay agua de verdad (con techo y todo) entre un
piso de la tierra grande y otro de una zona suelta, y se guarda el buceo más corto de cada zona. Solo cuenta lo que está
mojado de lado a lado y mide BUCEO yardas o menos. Si no lo hay, no se inventa.

    py tools/senderos_buceo.py donde 0          los pedazos con destinos en zonas sueltas
    py tools/senderos_buceo.py buscar 0 39_51   lo que hay en esos pedazos -> tools/senderos_buceos.json
Después: tools/senderos_saltos.py empacar 0 (van con las bajadas, clase 3, de ida y de vuelta).
ALFA_SENDEROS: la carpeta de la extracción, si no es fuentes/senderos.
"""
import collections
import heapq
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import senderos as SD              # noqa: E402
import senderos_celdas as AC       # noqa: E402
import senderos_medir as SM        # noqa: E402
import senderos_suelo as S         # noqa: E402

N, CS, ALTO = S.N, S.CS, S.ALTO
RUTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "senderos_buceos.json")
BUCEO = 60.0        # yd bajo el agua: unos 13 s nadando; el aire dura 60
TRAMO = 90.0        # yd: de la orilla a un piso de la zona, con lo que se camina adentro
CLASE = 3
# Cerradas de verdad en el juego por algo que el terreno no dice: hay agua abierta por encima, pero no se entra
# (docs/notas-1.5.8/senderos.md §5): Dalaran tras su cúpula y lo de atrás de la Muralla de Cringris.
CERRADAS = {(0, 31, 31): "Dalaran", (0, 29, 33): "la Muralla de Cringris"}
POR = N // 64       # columnas por celda


class Paso(tuple):
    """Un paso del montículo: se ordena solo por sus yardas (un lugar es un número o un par: no se comparan)."""
    def __lt__(self, o):
        return self[0] < o[0]


class Mapa:
    def __init__(self, mapa):
        self.mapa = mapa
        self.red, self.capa, self.celdas = SM.paquete(mapa)
        self.n, self.comp, tam = self.red["nodos"], self.red["comp"], self.red["tam"]
        self.grande = max(tam, key=lambda k: tam[k])

    def nodo(self, A, B, col, z):
        """El nodo empacado de una columna a esa altura -> índice | None"""
        r, c = divmod(col, N)
        l = [(abs(self.n[i][4] - z), i) for i in self.celdas.get((B * 64 + r // POR, A * 64 + c // POR), ())]
        # (la celda guarda una altura para sus 8 x 8 columnas: en rampa se separa un poco)
        return min(l)[1] if l and min(l)[0] <= 3.0 else None


def donde(mapa):
    m = Mapa(mapa)
    with open(os.path.join(SD.SALIDA, str(mapa), "llegadas.json"), encoding="utf-8") as f:
        dest = json.load(f)
    out = collections.defaultdict(list)
    for d in dest:
        mios = [m.celdas[(R, C)][k] for (R, C, k, _z) in d["nodos"] if k < len(m.celdas.get((R, C), ()))]
        if mios and not any(m.comp[i] == m.grande for i in mios):
            i = mios[0]
            out[(m.n[i][0], m.n[i][1], m.comp[i])].append(d)
    for (A, B, z), l in sorted(out.items(), key=lambda t: -len(t[1])):
        print("  %d_%d zona %d (%d nodos): %d destinos, p. ej. %.0f, %.0f, %.0f" % (
            A, B, z, m.red["tam"][z], len(l), l[0]["x"], l[0]["y"], l[0]["z"]))
    return out


def buscar_pedazo(m, casc, ped, A, B):
    """{zona: (yd, nodo de la tierra grande, nodo de la zona)}: el buceo más corto a cada zona suelta de este pedazo."""
    r = S.pisos_de_pedazo(casc, m.mapa, A, B, ped, {})
    pisos, tapas, agua = r["pisos"], r["tapas"], r["agua"]

    def huecos(col):  # los espacios libres bajo el agua: [(fondo, techo mojado)]
        w = agua.get(col)
        if not w:
            return ()
        ts, out = tapas[col] or (), []
        for i, t in enumerate(ts):
            techo = min(ts[i + 1][0] if i + 1 < len(ts) else 1e9, w[0])
            if techo - t[1] > 0.2:
                out.append((t[1], techo, i))
        return out
    H = [huecos(c) for c in range(N * N)]
    # (columna, hueco) -> pisos que están ahí (parado o en la superficie), y los pasos a pie entre pisos
    en, donde_, vec = collections.defaultdict(list), {}, collections.defaultdict(list)
    for q, p in enumerate(pisos):
        for k, (a, b, _i) in enumerate(H[p[0]]):
            if a - 0.3 <= p[1] <= b + 0.3:
                en[(p[0], k)].append(q)
                donde_[q] = (p[0], k)
    for q, w in list(r["lados"]) + list(r["diagonales"]):
        vec[q].append(w)
        vec[w].append(q)
    nodo = {}

    def nodo_de(q):
        if q not in nodo:
            nodo[q] = m.nodo(A, B, pisos[q][0], pisos[q][1])
        return nodo[q]
    # Dijkstra con dos clases de lugar: un piso (número) o el agua de una columna (columna, hueco)
    vis, cola, out = {}, [], {}
    for s, l in en.items():
        for q in l:
            i = nodo_de(q)
            if i is not None and m.comp[i] == m.grande:
                vis[s] = 0.0
                cola.append(Paso((0.0, s, i, 0.0, pisos[q][1])))
                break
    heapq.heapify(cola)
    hecho = set()
    while cola:
        yd, s, de_, mojado, z = heapq.heappop(cola)
        if (isinstance(s, tuple), s) in hecho:
            continue
        hecho.add((isinstance(s, tuple), s))
        sig = []
        if isinstance(s, tuple):
            col, k = s
            a, b, _i = H[col][k]
            for q in en.get(s, ()):
                sig.append((abs(pisos[q][1] - z), q, pisos[q][1]))
            f, c = divmod(col, N)
            for df, dc in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                if 0 <= f + df < N and 0 <= c + dc < N:
                    c2 = (f + df) * N + c + dc
                    for k2, (a2, b2, _j) in enumerate(H[c2]):
                        # (cabes: un cuerpo de alto entre los dos fondos y los dos techos, todo mojado)
                        if min(b, b2) - max(a, a2) >= ALTO:
                            z2 = min(max(z, a2), b2)
                            sig.append((CS + abs(z2 - z), (c2, k2), z2))
        else:
            i = nodo_de(s)
            if i is not None and m.comp[i] == m.grande and yd > 0 and pisos[s][3] != S.NADO_T:
                continue  # (ya se llega a pie)
            if i is not None and m.comp[i] != m.grande and m.red["tam"][m.comp[i]] >= 50 and m.comp[i] not in out:
                out[m.comp[i]] = (yd, de_, i, mojado)
            if s in donde_:
                sig.append((0.0, donde_[s], z))
            for q in vec[s]:
                sig.append((CS, q, pisos[q][1]))
        for d, t, z2 in sig:
            m2 = mojado + (d if isinstance(s, tuple) or isinstance(t, tuple) else 0)
            if yd + d <= TRAMO and m2 <= BUCEO and yd + d < vis.get(t, 1e9):
                vis[t] = yd + d
                heapq.heappush(cola, Paso((yd + d, t, de_, m2, z2)))
    return out


def buscar(mapa, pedazos):
    from casc import Casc
    casc = Casc()
    ped = SD.AT.pedazos(casc, mapa)
    m = Mapa(mapa)
    tabla = {}
    if os.path.exists(RUTA):
        with open(RUTA, encoding="utf-8") as f:
            tabla = json.load(f)
    filas = {tuple(t[:2]): t for t in tabla.get(str(mapa), ())}
    for A, B in pedazos:
        if (mapa, A, B) in CERRADAS:
            print("pedazo %d_%d: cerrado (%s)" % (A, B, CERRADAS[(mapa, A, B)]))
            continue
        out = buscar_pedazo(m, casc, ped, A, B)
        print("pedazo %d_%d: %d zonas a nado" % (A, B, len(out)), flush=True)
        for z, (yd, a, b, moj) in sorted(out.items()):
            na, nb = m.n[a], m.n[b]
            ida = lambda q, i: ((q[1] * 64 + q[2]) * 4096 + q[0] * 64 + q[3]) * 8 + m.capa[i]
            mismo = na[:2] == nb[:2]
            print("  zona %d (%d nodos): %.1f yd (%.0f bajo el agua), de %s z %.0f a %s z %.0f%s" % (
                z, m.red["tam"][z], yd, moj, "%.0f,%.0f" % SD.centro(na), na[4], "%.0f,%.0f" % SD.centro(nb), nb[4],
                "" if mismo else " (otro pedazo: no se guarda)"), flush=True)
            if mismo:
                filas[(ida(na, a), ida(nb, b))] = [ida(na, a), ida(nb, b), round(yd, 1)]
    tabla[str(mapa)] = [filas[k] for k in sorted(filas)]
    with open(RUTA, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tabla, f)
        f.write("\n")


def de(mapa):
    """Los buceos guardados, de ida y de vuelta: [(id, id, clase)] (los lee senderos_saltos.py empacar)."""
    if not os.path.exists(RUTA):
        return []
    with open(RUTA, encoding="utf-8") as f:
        t = json.load(f).get(str(mapa), ())
    return [q for a, b, _yd in t for q in ((a, b, CLASE), (b, a, CLASE))]


if __name__ == "__main__":
    if sys.argv[1:2] == ["donde"]:
        donde(int(sys.argv[2]))
    elif sys.argv[1:2] == ["buscar"] and len(sys.argv) > 3:
        buscar(int(sys.argv[2]), [tuple(map(int, a.split("_"))) for a in sys.argv[3:]])
    else:
        print(__doc__)
