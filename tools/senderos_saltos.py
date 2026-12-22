"""Las bajadas del mapa a pie: por dónde puedes dejarte caer o saltar (1.5.10).

Alfa 1.5.10 (solo navegación). toxic3000 / La Jauría. GPL-3.0.

Hasta la 1.5.9 todo paso del mapa a pie era de ida y vuelta: lo que no se sube, tampoco se bajaba. En el Puente Thandol,
para llegar al agua de abajo, la flecha daba una vuelta de 734 yd; cualquiera salta. Una bajada va en un solo sentido:

  * al suelo: hasta CAIDA yd (en el juego no hace daño hasta unas 14);
  * al agua: de cualquier altura, si se nada (HONDO yd o más de agua, también alrededor): caer al agua no daña;
  * un brinco: un hueco angosto entre dos pisos a la misma altura.

Se buscan en las columnas de 1,04 yd del juego instalado: el borde de un piso, que nada estorbe (un barandal bajo se
brinca) y que abajo haya un piso que se pueda pisar.

    python -I tools/senderos_saltos.py extraer [0|1|2991] [--solo A,B]   -> fuentes/senderos/<mapa>/saltos/<A>_<B>.pkl
    python -I tools/senderos_saltos.py escoger [0|1|2991]                -> fuentes/senderos/<mapa>/saltos.pkl
    python -I tools/senderos_saltos.py empacar [0|1|2991]                -> src/Alfa_Senderos_*/Saltos<mapa>.lua

`escoger` deja las que de verdad ahorran (AHORRA yd o más que a pie) y una por cada orilla de SEPARA celdas. `empacar` las
pone en cada franja (texto por pedazo: base 36, nodo de arriba + nodo de abajo + clase) y los ATAJOS en el grafo de puertas:
lo que cuesta ir de una puerta a otra de un pedazo cuando hay una bajada en medio (un solo sentido).
"""
import math
import multiprocessing as mp
import os
import pickle
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

import senderos as SD            # noqa: E402
import senderos_suelo as S       # noqa: E402
import senderos_celdas as AC     # noqa: E402

N, CS, ALTO = S.N, S.CS, S.ALTO
BRINCO = 1.3        # yd: lo que se brinca (el salto del juego sube 1,64)
CAIDA = 12.0        # yd: una caída así no hace daño
HONDO = 3.0         # yd de agua para caer de alto
HUECO = 4           # columnas: un hueco que se brinca al mismo nivel
LADERA = 14         # columnas: lo más que se resbala por un risco
BARANDAL = 3        # columnas de barandal o borde que se brincan
VELOCIDAD, GRAVEDAD = 7.0, 19.3  # yd/s al correr; yd/s2
PARED = 2.5         # yd por columna: así de empinado se cae libre (un risco al agua)
CERCA = 7           # pasos (celdas): si a pie se llega en menos, no hace falta saltar


def _libre(tapas, z, H):
    """En una columna: (tapa más alta a H o menos, ¿pasa un personaje encima?)."""
    top, techo = None, 1e9
    for a, b, _ in ((t[0], t[1], t[2]) for t in tapas):
        if b <= H:
            top = b
        elif a < max(H, (top if top is not None else -1e9)) + 0.0 or a < z + ALTO:
            return None, False
        else:
            techo = a
            break
    base = max(z, top) if top is not None else z
    return top, techo - base >= ALTO


def saltos(r):
    """r: los pisos de un pedazo (senderos_suelo + tapar_estorbos + celdas). -> {(nodo, nodo): (caída yd, al agua)}"""
    pisos, por_col, tapas, agua, nodo_de = r["pisos"], r["por_col"], r["tapas"], r["agua"], r["nodo_de"]
    # por qué lados ya se camina
    masc = bytearray(len(pisos))
    DIRS = ((0, 1, 1, 1), (1, 0, N, 2), (0, -1, -1, 4), (-1, 0, -N, 8))
    bit = {1: 1, N: 2, -1: 4, -N: 8}
    for i, j in r["lados"]:
        d = pisos[j][0] - pisos[i][0]
        if d in bit:
            masc[i] |= bit[d]
            masc[j] |= bit[-d]

    def piso_en(col, z, nado=None):
        for j in por_col[col] or ():
            if abs(pisos[j][1] - z) < 0.05 and (nado is None or (pisos[j][3] == S.NADO_T) == nado):
                return j
        return None

    def agua_en(col, z):
        """El piso a nado más alto por debajo de z, sin nada en medio."""
        mejor = None
        for j in por_col[col] or ():
            if pisos[j][3] == S.NADO_T and pisos[j][1] < z and pisos[j][2] > z - 1 and (mejor is None or pisos[j][1] > pisos[mejor][1]):
                mejor = j
        return mejor

    def honda(q, paso, wz, dz):
        """¿Es seguro caer de alto? Agua honda donde caes y por todo lo que avanzas en el aire si saltas corriendo
        (7 yd/s, 19,3 yd/s2), también a los lados: nunca sobre una orilla, una roca o un pilar."""
        n = int(math.ceil(VELOCIDAD * math.sqrt(2 * dz / GRAVEDAD) / CS)) + 2
        lado = N if abs(paso) == 1 else 1
        f0, c0 = divmod(q, N)
        df, dc = (paso // N, 0) if abs(paso) == N else (0, paso)
        for k in range(n):
            if not (3 <= f0 + df * k < N - 3 and 3 <= c0 + dc * k < N - 3):
                return False
            for l in (-2, 0, 2):
                col = q + paso * k + lado * l
                ok = any(pisos[j][3] == S.NADO_T and abs(pisos[j][1] - wz) < 1 for j in por_col[col] or ())
                if not ok:
                    if l and k < 3:
                        continue  # (pegado al puente, a los lados puede haber un pilar: caes hacia afuera)
                    return False
                if any(wz - HONDO < t[1] and t[0] < wz + dz for t in tapas[col] or ()) and not l:
                    return False
        return True

    out = {}
    for i, (col, z, techo, tipo) in enumerate(pisos):
        if tipo == S.NADO_T or masc[i] == 15:
            continue
        f0, c0 = divmod(col, N)
        for df, dc, paso, b in DIRS:
            if masc[i] & b:
                continue
            q = col
            antes = z
            cayendo = False
            pared = True
            for k in range(1, LADERA + 1):
                ff, cc = f0 + df * k, c0 + dc * k
                if not (0 <= ff < N and 0 <= cc < N):
                    break
                q += paso
                ts = tapas[q]
                if not ts:
                    # (sin sólidos: un hueco del terreno; el agua puede estar)
                    break
                if not cayendo:
                    top, pasa = _libre(ts, z, z + BRINCO)
                    if not pasa or top is None:
                        break
                    if top >= z - S.ESCALON:
                        # a tu altura: un barandal que se brinca, o el otro lado de un hueco
                        j = piso_en(q, top)
                        if j is not None and k > 1 and k <= HUECO + 1 and nodo_de[j] != nodo_de[i]:
                            _anotar(out, nodo_de[i], nodo_de[j], 0.0, False)
                            break
                        if k > BARANDAL:
                            break
                        continue
                else:
                    # resbalando: solo hacia abajo
                    top, pasa = _libre(ts, antes, antes + 0.5)
                    if not pasa or top is None:
                        break
                # ¿agua arriba de ese fondo?
                w = agua_en(q, antes if cayendo else z)
                if w is not None and pisos[w][1] > top:
                    wz = pisos[w][1]
                    dz = z - wz
                    if dz <= CAIDA or ((pared or k <= BARANDAL + 2) and honda(q, paso, wz, dz)):
                        _anotar(out, nodo_de[i], nodo_de[w], dz, True)
                        break
                    cayendo = True
                    if k > BARANDAL + 4:
                        break
                    continue
                dz = z - top
                if dz > CAIDA:
                    # muy alto: solo sirve si un poco más adelante hay agua
                    if k > BARANDAL + 4:
                        break
                    if antes - top < PARED:
                        pared = False
                    # (no se baja la mira: se cae desde el borde, más adelante)
                    continue
                j = piso_en(q, top, False)
                if j is not None:
                    if nodo_de[j] != nodo_de[i] and dz > 0.5:
                        _anotar(out, nodo_de[i], nodo_de[j], dz, False)
                    break
                if antes - top < PARED:
                    pared = False
                cayendo = True
                antes = min(antes, top)
    return out


def _anotar(out, a, b, dz, al_agua):
    k = (a, b)
    v = out.get(k)
    if v is None or dz < v[0]:
        out[k] = (round(dz, 1), al_agua)


def podar(sal, r):
    """Fuera las que a pie quedan a menos de CERCA pasos dentro del pedazo."""
    vec = {}
    for i, j in r["lados"]:
        vec.setdefault(i, []).append(j)
        vec.setdefault(j, []).append(i)
    out = {}
    por_a = {}
    for (a, b), v in sal.items():
        por_a.setdefault(a, []).append((b, v))
    for a, lst in por_a.items():
        visto, frente = {a}, [a]
        for _ in range(CERCA):
            sig = []
            for u in frente:
                for w in vec.get(u, ()):
                    if w not in visto:
                        visto.add(w)
                        sig.append(w)
            frente = sig
        for b, v in lst:
            if b not in visto:
                out[(a, b)] = v
    return out


def pedazo(casc, mapa, A, B, ped, cache_obj=None):
    r = S.pisos_de_pedazo(casc, mapa, A, B, ped, cache_obj)
    fino = r.pop("fino")
    fino_z = [None] * (N * N)
    for rr in range(N):
        for cc in range(N):
            c = fino[rr][cc]
            if c is not None:
                fino_z[rr * N + cc] = c[0]
    AC.tapar_estorbos(r, fino_z)
    out = AC.celdas(r)
    s = saltos(r)
    p = podar(s, out)
    return {"A": A, "B": B, "n": len(out["nodos"]), "saltos": p, "antes": len(s)}


_C = _PED = _OBJ = None


def _iniciar(mapa):
    global _C, _PED, _OBJ
    from casc import Casc
    _C = Casc()
    _PED = SD.AT.pedazos(_C, mapa)
    _OBJ = {}


def _uno(t):
    mapa, A, B, ruta = t
    t0 = time.time()
    try:
        d = pedazo(_C, mapa, A, B, _PED, _OBJ)
        with open(os.path.join(SD.SALIDA, str(mapa), "%d_%d.pkl" % (A, B)), "rb") as f:
            n = len(pickle.load(f)["nodos"])
        if n != d["n"]:
            return (A, B, "otros nodos: %d y %d (corre senderos.py extraer)" % (n, d["n"]), 0, 0)
    except Exception as e:  # noqa: BLE001 (se informa y se sigue)
        return (A, B, "error: %r" % e, 0, 0)
    with open(ruta + ".tmp", "wb") as f:
        pickle.dump(d, f, protocol=pickle.HIGHEST_PROTOCOL)
    os.replace(ruta + ".tmp", ruta)
    if len(_OBJ) > 200:
        _OBJ.clear()
    return (A, B, "ok", len(d["saltos"]), time.time() - t0)


def extraer(mapa, solo=None, procesos=14):
    from casc import Casc
    ped = SD.AT.pedazos(Casc(), mapa)
    carpeta = os.path.join(SD.SALIDA, str(mapa), "saltos")
    os.makedirs(carpeta, exist_ok=True)
    tareas = [(mapa, A, B, os.path.join(carpeta, "%d_%d.pkl" % (A, B))) for (A, B) in sorted(ped) if not solo or (A, B) in solo]
    t0, n, total = time.time(), 0, 0
    with mp.Pool(min(procesos, len(tareas)), initializer=_iniciar, initargs=(mapa,)) as pool:
        for A, B, estado, cuantos, seg in pool.imap_unordered(_uno, tareas, chunksize=1):
            n += 1
            total += cuantos
            if estado != "ok":
                print("  ", A, B, estado, flush=True)
            if n % 100 == 0 or n == len(tareas):
                print("  mapa %d: %d/%d, %d bajadas, %.0f s" % (mapa, n, len(tareas), total, time.time() - t0), flush=True)


# ---------------------------------------------------------------------------
# Escoger: las que ahorran
# ---------------------------------------------------------------------------
AHORRA = 60.0       # yd: lo que ahorra una bajada contra el camino a pie, ya con lo que pesa (COSTO)
SEPARA = 4          # celdas: una cada 33 yd de la misma orilla
MARGEN = 24         # celdas alrededor del pedazo donde se busca el camino a pie
SUELO_C, AGUA_C, ALTO_C = 0, 1, 2
COSTO = {SUELO_C: 60.0, AGUA_C: 50.0, ALTO_C: 60.0, 3: 60.0}  # yd: lo que pesa bajar (Senderos.lua, Se.COSTO_SALTO)


def clase(dz, al_agua):
    return (ALTO_C if dz > CAIDA else AGUA_C) if al_agua else SUELO_C


def escoger(mapa):
    """-> [(id de arriba, id de abajo, clase)] con los ids del juego ((R * 4096 + C) * 8 + capa)."""
    import numpy as np
    from scipy.sparse import csr_matrix
    from scipy.sparse.csgraph import dijkstra
    import senderos_medir as SM
    t0 = time.time()
    red, capa, por_celda = SM.paquete(mapa)
    nodos = red["nodos"]
    base, total = {}, 0
    cuantos = {}
    for nd in nodos:
        cuantos[(nd[0], nd[1])] = cuantos.get((nd[0], nd[1]), 0) + 1
    for k in sorted(cuantos, key=lambda k: (k[1], k[0])):
        base[k] = total
        total += cuantos[k]
    n = len(nodos)
    R = np.array([nd[1] * 64 + nd[2] for nd in nodos], dtype=np.int32)
    C = np.array([nd[0] * 64 + nd[3] for nd in nodos], dtype=np.int32)
    g = SM.grafo(red, capa, False)
    por_pedazo = {}
    for i in capa:
        por_pedazo.setdefault((nodos[i][0], nodos[i][1]), []).append(i)
    idd = lambda i: (int(R[i]) * 4096 + int(C[i])) * 8 + capa[i]
    out = []
    crudas = utiles = 0
    for (A, B), b0 in sorted(base.items()):
        ruta = os.path.join(SD.SALIDA, str(mapa), "saltos", "%d_%d.pkl" % (A, B))
        if not os.path.exists(ruta):
            continue
        with open(ruta, "rb") as f:
            d = pickle.load(f)
        if d["n"] != cuantos[(A, B)]:
            raise SystemExit("pedazo %d,%d: la red es de otra extracción" % (A, B))
        cand = [(b0 + a, b0 + b, v) for (a, b), v in d["saltos"].items() if b0 + a in capa and b0 + b in capa]
        crudas += len(cand)
        if not cand:
            continue
        sub = []
        for dB in (-1, 0, 1):
            for dA in (-1, 0, 1):
                for i in por_pedazo.get((A + dA, B + dB), ()):
                    if B * 64 - MARGEN <= R[i] < B * 64 + 64 + MARGEN and A * 64 - MARGEN <= C[i] < A * 64 + 64 + MARGEN:
                        sub.append(i)
        sub = np.array(sub)
        pos = {int(v): k for k, v in enumerate(sub)}
        gs = g[sub][:, sub]
        fuentes = sorted({c[0] for c in cand})
        fila = {a: k for k, a in enumerate(fuentes)}
        lim = AHORRA + COSTO[ALTO_C] + 60
        dist = dijkstra(gs, indices=[pos[a] for a in fuentes], limit=lim)
        buenas = []
        for a, b, (dz, ag) in cand:
            k = clase(dz, ag)
            if dist[fila[a], pos[b]] - COSTO[k] >= AHORRA:
                buenas.append((dz, a, b, k))
        utiles += len(buenas)
        # una por orilla: la de menos caída primero
        buenas.sort(key=lambda t: (t[3], t[0], t[1], t[2]))
        dejadas = []
        for dz, a, b, k in buenas:
            za, zb = nodos[a][4], nodos[b][4]
            rep = False
            for a2, b2 in dejadas:
                if (max(abs(R[a] - R[a2]), abs(C[a] - C[a2])) <= SEPARA and abs(za - nodos[a2][4]) <= 10
                        and max(abs(R[b] - R[b2]), abs(C[b] - C[b2])) <= SEPARA and abs(zb - nodos[b2][4]) <= 10
                        and red["comp"][a] == red["comp"][a2] and red["comp"][b] == red["comp"][b2]
                        and (a == a2 or dist[fila[a], pos[a2]] <= 70)):
                    rep = True
                    break
            if not rep:
                dejadas.append((a, b))
                out.append((idd(a), idd(b), k, a, b, dz))
    with open(os.path.join(SD.SALIDA, str(mapa), "saltos.pkl"), "wb") as f:
        pickle.dump(out, f, protocol=pickle.HIGHEST_PROTOCOL)
    cl = [sum(1 for o in out if o[2] == k) for k in range(3)]
    print("mapa %d: %d bajadas, %d ahorran, quedan %d (suelo %d, agua %d, de alto al agua %d), %.0f s" % (
        mapa, crudas, utiles, len(out), cl[0], cl[1], cl[2], time.time() - t0), flush=True)
    return out


# ---------------------------------------------------------------------------
# Empacar: las bajadas en cada franja, los atajos en el grafo de puertas
# ---------------------------------------------------------------------------
B36 = "0123456789abcdefghijklmnopqrstuvwxyz"
ATAJO_YD, ATAJO_VECES = 120.0, 0.6   # un atajo entre dos puertas vale si ahorra esto


def b36(n):
    s = ""
    while True:
        n, r = divmod(n, 36)
        s = B36[r] + s
        if not n:
            return s


def _clave(i):
    R, C = (i >> 3) // 4096, (i >> 3) % 4096
    return (R // 64) * 64 + C // 64


def _local(i):
    R, C = (i >> 3) // 4096, (i >> 3) % 4096
    return ((R % 64) * 64 + C % 64) * 8 + (i & 7)


def _cambiar_toc(carpeta, quitar, agregar):
    """Los archivos de un .toc: fuera los que empiezan con `quitar`, y `agregar` al final."""
    toc = os.path.join(carpeta, os.path.basename(carpeta) + ".toc")
    with open(toc, encoding="utf-8") as f:
        lineas = [l for l in f.read().split("\n") if not l.startswith(quitar)]
    while lineas and not lineas[-1]:
        lineas.pop()
    with open(toc, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lineas + agregar) + "\n")


def _escribir_lua(ruta, funcion, mapa, que, textos):
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Alfa - Senderos: %s (mapa %d). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego\n"
                "-- instalado. No se edita a mano. GPL-3.0.\n" % (que, mapa))
        f.write("local S = AlfaSenderos if not (S and S.%s) then return end\nS.%s(%d, {\n" % (funcion, funcion, mapa))
        f.writelines('[%d]="%s",\n' % (cl, textos[cl]) for cl in sorted(textos))
        f.write("})\n")


def atajos_de(fino, grafo_textos, por_clave):
    """{clave: "de:a.costo,a.costo ..."}: de puerta a puerta de un pedazo con bajadas en medio, si ahorra."""
    import numpy as np
    from scipy.sparse import csr_matrix
    from scipy.sparse.csgraph import dijkstra
    import senderos_puertas as SP
    out, n_at = {}, 0
    for clave, sal in sorted(por_clave.items()):
        t = grafo_textos.get(clave)
        g = SP.leer_grafo(t, clave) if t else None
        puertas = [i for ids in g["grupos"] for i in ids] if g else []
        if len(puertas) < 2:
            continue
        B, A = clave // 64, clave % 64
        idx, costo = {}, []
        for R in range(B * 64, B * 64 + 64):
            for C in range(A * 64, A * 64 + 64):
                for k in fino.capas(R, C):
                    idx[(R * 4096 + C) * 8 + k] = len(costo)
                    costo.append(fino.costo(R, C, k))
        fi, co, va = [], [], []
        for i, a in idx.items():
            R, C, k = (i >> 3) // 4096, (i >> 3) % 4096, i & 7
            for R2, C2, k2, d in fino.vecinos(R, C, k):
                b = idx.get((R2 * 4096 + C2) * 8 + k2)
                if b is not None:
                    paso = SD.CEL * (math.sqrt(2) if d in (2, 3, 6, 7) else 1)
                    fi.append(a), co.append(b), va.append(paso * (costo[a] + costo[b]) * 0.5)
        # (una bajada al lado de un paso que ya existe: dijkstra se queda con la suma; no pasa: ahorran AHORRA yd)
        for a, b, k in sal:
            if a in idx and b in idx:
                fi.append(idx[a]), co.append(idx[b]), va.append(COSTO[k])
        m = csr_matrix((va, (fi, co)), shape=(len(costo), len(costo)))
        dist = dijkstra(m, indices=[idx[p] for p in puertas])
        n = len(puertas)
        d = dist[:, [idx[p] for p in puertas]]
        viejo = np.full((n, n), 1e9)
        for a, pa in enumerate(puertas):
            for b, pb in enumerate(puertas):
                viejo[a, b] = 0 if a == b else g["costos"].get((pa, pb), 1e9)
        atajo = np.isfinite(d) & (viejo - np.where(np.isfinite(d), d, 1e9) >= ATAJO_YD) & (d < viejo * ATAJO_VECES)
        vale = np.where(atajo, d, viejo)
        # (sobra el que sale de otro atajo y un paso normal entre puertas: del más largo al más corto)
        quedan = {}
        for a, b in sorted(zip(*np.nonzero(atajo)), key=lambda q: -d[q]):
            suma = vale[a, :] + vale[:, b]
            suma[a] = suma[b] = 1e9
            otro = suma.min()
            if otro <= d[a, b] * 1.1 + 8:
                vale[a, b] = otro
            else:
                quedan.setdefault(a, []).append(b)
        trozos = [b36(_local(puertas[a])) + ":" + ",".join("%s.%s" % (b36(_local(puertas[b])), b36(int(round(d[a, b])))) for b in sorted(l))
                  for a, l in sorted(quedan.items())]
        if trozos:
            out[clave] = " ".join(trozos)
            n_at += sum(map(len, quedan.values()))
    return out, n_at


def empacar(mapa):
    import json
    import re
    import senderos_leer as SL
    import senderos_pendiente as PE
    ruta = os.path.join(SD.SALIDA, str(mapa), "saltos.pkl")
    if not os.path.exists(ruta):
        print("   (sin bajadas del mapa %d: corre tools/senderos_saltos.py extraer y escoger)" % mapa, flush=True)
        return
    t0 = time.time()
    with open(ruta, "rb") as f:
        sal = pickle.load(f)
    # 1.9.1: y los pasos buceando (tools/senderos_buceo.py), de ida y de vuelta
    import senderos_buceo as BU
    sal = [tuple(t[:3]) for t in sal] + BU.de(mapa)
    fino = SL.Fino.de_archivos(mapa, pendiente=PE.MULT)
    por_clave, zonas = {}, set()
    for a, b, k, *_ in sal:
        za, zb = (fino.zona((i >> 3) // 4096, (i >> 3) % 4096, i & 7) for i in (a, b))
        if za is None or zb is None:
            raise SystemExit("mapa %d: una bajada cae en un nodo que no está empacado (¿otra extracción?)" % mapa)
        if za != zb:
            zonas.add((za, zb))
        assert _clave(a) == _clave(b)
        por_clave.setdefault(_clave(a), []).append((a, b, k))
    textos = {cl: " ".join(b36(_local(a) * 131072 + _local(b) * 4 + k) for a, b, k in sorted(l)) for cl, l in por_clave.items()}
    total = 0
    for k, carpeta in SD.carpetas_partes(mapa):
        _, _, desde, hasta = next(p for p in SD.indice_partes()[mapa] if p[0] == k)
        mios = {cl: t for cl, t in textos.items() if desde <= cl // 64 <= hasta}
        nombre = "Saltos%d_%d.lua" % (mapa, k)
        _cambiar_toc(carpeta, "Saltos", [nombre] if mios else [])
        for n in os.listdir(carpeta):
            if n.startswith("Saltos"):
                os.remove(os.path.join(carpeta, n))
        if mios:
            _escribir_lua(os.path.join(carpeta, nombre), "AgregarSaltos", mapa, "las bajadas del mapa a pie", mios)
            total += os.path.getsize(os.path.join(carpeta, nombre))
    pq = SD.PAQUETES[mapa][0] + "_Puertas"
    carpeta = os.path.join(SD.RAIZ, "src", pq)
    with open(os.path.join(carpeta, "Puertas%d.lua" % mapa), encoding="utf-8") as f:
        gt = {int(m.group(1)): m.group(2) for m in re.finditer(r'\[(\d+)\]="([^"]*)"', f.read())}
    at, n_at = atajos_de(fino, gt, por_clave)
    nombre = "Atajos%d.lua" % mapa
    _cambiar_toc(carpeta, "Atajos", [nombre] if at else [])
    if at:
        _escribir_lua(os.path.join(carpeta, nombre), "AgregarAtajos", mapa, "los atajos del grafo de puertas (con bajadas)", at)
    ruta_z = os.path.join(AQUI, "senderos_bajadas.json")
    tabla = {}
    if os.path.exists(ruta_z):
        with open(ruta_z, encoding="utf-8") as f:
            tabla = json.load(f)
    tabla[str(mapa)] = sorted(map(list, zonas))
    with open(ruta_z, "w", encoding="utf-8", newline="\n") as f:
        json.dump(tabla, f)
        f.write("\n")
    SD.escribir_indice()
    print("mapa %d: %d bajadas en %d pedazos (%.0f KB), %d atajos en %d pedazos, %d pares de zonas, %.0f s" % (
        mapa, len(sal), len(textos), total / 1e3, n_at, len(at), len(zonas), time.time() - t0), flush=True)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if args and args[0] == "escoger":
        for m in [int(a) for a in args[1:]] or [0, 1, 2991]:
            escoger(m)
    elif args and args[0] == "empacar":
        for m in [int(a) for a in args[1:]] or [0, 1, 2991]:
            empacar(m)
    elif not args or args[0] != "extraer":
        print(__doc__)
    else:
        solo = None
        if "--solo" in sys.argv:
            i = sys.argv.index("--solo")
            solo = {tuple(map(int, sys.argv[i + 1].split(",")))}
            args = [a for a in args if a != sys.argv[i + 1]]
        for m in [int(a) for a in args[1:]] or [0, 1, 2991]:
            extraer(m, solo)
