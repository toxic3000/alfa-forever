"""Las caminatas de verdad para el planificador de las guías (1.5.7, idea D1).

Hasta la 1.5.6 tools/guias.py medía cada viaje en línea recta: de 1 a 60 las guías decían
148-154 h y caminando lo que hace caminar la flecha eran 161-171 h (montañas, riscos, islas;
docs/notas-1.5.7/analisis-guias.md). Esto mide una vez, con el buscador de la flecha
(motor/Alfa/Viaje/Senderos.lua sobre los paquetes src/Alfa_Senderos_*, el mapa a pie de Alfa
hecho del terreno del juego), las caminatas entre los «puntos de paso» del planificador y
deja tools/guias_caminos.json, que guias.py lee con Python puro (clase Caminos, Dijkstra).

  1. Los puntos: quién da y recibe cada misión, sus objetivos, los maestros de vuelo, los
     muelles, los portales y los lugares de caza de las rutas (corre el planificador en recta),
     de todas las razas; juntos en puntos de paso de RADIO yd. (1.5.7: con las rutas nuevas, el
     0,01 % de los lugares queda sin punto de paso; guias.py --revisar avisa si pasa del 5 %.)
  2. Las uniones: cada punto de paso con sus 4 más cercanos y el más cercano de cada octante
     (hasta MAX_YD en recta; si tiene menos de 3, sus 3 más cercanos aunque estén más lejos).
  3. Cada unión se mide con Senderos (en memoria, sin el tope de nodos del juego). Lo que
     Senderos no une, no se une.

Uso (necesita lupa: el .venv):
  .venv/Scripts/python -I tools/guias_caminos.py [--procesos N] [--rev REV] [--sin-caza]
    --rev REV     Senderos.lua y los paquetes de Senderos de esa versión de git (de fábrica: la
                  carpeta de trabajo). Sirve mientras alguien rehace los paquetes de Senderos.
    --sin-caza    sin correr el planificador (sin los lugares de caza): más rápido.
Después: python -I tools/guias.py (regenera las guías con los caminos nuevos).
Vuelve a correrlo cuando cambien los paquetes de Senderos o muchos puntos de las misiones
(python -I tools/guias.py --revisar avisa si más del 5 % de los puntos no tiene punto de paso).

Solo números y nada de webs ni de otros addons: los puntos salen de los datos propios de Alfa
(src/Alfa_Datos, src/Alfa_Viajes) y los caminos del mapa a pie de Alfa (docs/LEGAL.md).
"""
from __future__ import annotations

import json
import math
import multiprocessing as mp
import pathlib
import re
import subprocess
import sys
import time

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "tools" / "guias_caminos.json"
SENDEROS = "motor/Alfa/Viaje/Senderos.lua"
PARTES = "motor/Alfa/Viaje/SenderosPartes.lua"  # (1.5.7: las franjas de cada continente)
# 1.5.8 (integración): el buscador por niveles (docs/notas-1.5.8/buscador.md) son cuatro archivos, en el orden de
# Viaje.xml; con P.sincrono busca de una vez y sin tope de nodos (no hay topes que subir).
BUSCADOR = ("motor/Alfa/Viaje/Senderos.lua", "motor/Alfa/Viaje/Puertas.lua", "motor/Alfa/Viaje/Piso.lua",
            "motor/Alfa/Viaje/Buscador.lua")
PAQUETES = {0: "Alfa_Senderos_Este", 1: "Alfa_Senderos_Kalimdor", 2991: "Alfa_Senderos_Zephras"}  # (los continentes con mapa a pie)
VERSION = 1
RADIO = 150       # yd: un punto de paso
MAX_YD = 3000     # yd en recta: las uniones de un punto
CERCANOS = 4      # los más cercanos de cada punto (y el más cercano de cada octante)
MIN_VECINOS = 3   # si tiene menos, sus 3 más cercanos aunque estén más lejos
REJILLA = 500


# ---------------------------------------------------------------------------
# 1. Los puntos
# ---------------------------------------------------------------------------
def puntos(con_caza=True) -> list:
    sys.path.insert(0, str(RAIZ / "tools"))
    import guias as G
    # (en recta, como si no hubiera caminos: así los puntos no dependen del archivo de antes y
    # volver a correr esto da lo mismo con los mismos datos)
    w = G.Mundo(caminos=False)
    pts = set()
    lista = [(rid, r, f, c, None) for rid, r, f, c in G.RAZAS] + list(G.SKYBORNE)
    for rid, raza, fac, _corto, ini in lista:
        plan = G.Plan(w, rid, raza, fac, ini)
        pts.add(tuple(plan.inicio))
        for mi in list(plan.misiones.values()) + list(plan.clase.values()):
            pts.add(tuple(mi.pdador))
            pts.add(tuple(mi.preceptor))
            for _, p in mi.partes:
                pts.add(tuple(p))
            if mi.evento:
                pts.add(tuple(mi.evento[:3]))
            for z in (mi.zonas_obj or {}).values():
                pts.add(tuple(z[:3]))
    for _n, (c, x, y, _lado) in w.nodos.items():
        pts.add((c, x, y))
    # los muelles de todos los transportes (también el tranvía y los del mismo continente) y los portales
    for _i, cm in G.leer_lua_viajes("Transportes.lua"):
        for k in (3, 4):
            if len(cm) > k and cm[k]:
                a = [float(v) for v in cm[k].split(",")]
                pts.add((int(a[0]), a[1], a[2]))
    for _i, cm in G.leer_lua_viajes("Portales.lua"):
        for k in (0, 1):
            a = [float(v) for v in cm[k].split(",")]
            pts.add((int(a[0]), a[1], a[2]))
    if con_caza:
        # los lugares de caza de las rutas de hoy (el planificador los elige al jugar)
        t0 = time.time()
        for r in G.rutas(w):
            for a in r["jugador"].acciones:
                if a["tipo"] == "S" and a.get("lugar"):
                    pts.add(tuple(a["lugar"][:3]))
        print(f"  (rutas para los lugares de caza: {time.time() - t0:.0f} s)", flush=True)
    return sorted((int(p[0]), float(p[1]), float(p[2])) for p in pts if int(p[0]) in PAQUETES)


def juntar(pts) -> dict:
    """Puntos de paso: el primer punto de cada grupo (en orden) y los que caen a RADIO yd de él."""
    hubs = {}
    for c in sorted({p[0] for p in pts}):
        hs, celdas = [], {}
        for _, x, y in (p for p in pts if p[0] == c):
            k = (int(x // RADIO), int(y // RADIO))
            hallado = None
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    for h in celdas.get((k[0] + i, k[1] + j), ()):
                        if math.hypot(hs[h][0] - x, hs[h][1] - y) <= RADIO:
                            hallado = h
                            break
                    if hallado is not None:
                        break
                if hallado is not None:
                    break
            if hallado is None:
                hs.append((round(x, 1), round(y, 1)))
                celdas.setdefault(k, []).append(len(hs) - 1)
        hubs[c] = hs
    return hubs


def pares(hubs) -> list:
    """Las uniones a medir: [(c, i, j)] con i < j."""
    out = set()
    for c, hs in hubs.items():
        rej = {}
        for i, (x, y) in enumerate(hs):
            rej.setdefault((int(x // REJILLA), int(y // REJILLA)), []).append(i)
        r = MAX_YD // REJILLA + 1
        for i, (x, y) in enumerate(hs):
            gx, gy = int(x // REJILLA), int(y // REJILLA)
            cand = []
            for a in range(gx - r, gx + r + 1):
                for b in range(gy - r, gy + r + 1):
                    for j in rej.get((a, b), ()):
                        if j != i:
                            d = math.hypot(hs[j][0] - x, hs[j][1] - y)
                            if d <= MAX_YD:
                                cand.append((d, j))
            cand.sort()
            elegidos = cand[:CERCANOS]
            vistos = set()
            for d, j in cand:
                o = int(((math.atan2(hs[j][1] - y, hs[j][0] - x) + math.pi) / (2 * math.pi)) * 8) % 8
                if o not in vistos:
                    vistos.add(o)
                    elegidos.append((d, j))
            if len(elegidos) < MIN_VECINOS:
                todos = sorted((math.hypot(hs[j][0] - x, hs[j][1] - y), j) for j in range(len(hs)) if j != i)
                elegidos = todos[:MIN_VECINOS]
            for _d, j in elegidos:
                out.add((c, min(i, j), max(i, j)))
    return sorted(out)


# ---------------------------------------------------------------------------
# 2. Senderos (lupa), en procesos
# ---------------------------------------------------------------------------
def _leer(ruta: str, rev: str | None) -> str:
    if rev:
        return subprocess.run(["git", "show", f"{rev}:{ruta}"], cwd=RAIZ, capture_output=True, check=True).stdout.decode("utf-8")
    return (RAIZ / ruta).read_text(encoding="utf-8")


def _archivos(rev: str | None) -> list:
    """Las rutas de los .lua de todos los paquetes de Senderos (src/Alfa_Senderos_*: uno por
    continente o, desde la 1.5.7, uno por franja)."""
    if rev:
        r = subprocess.run(["git", "ls-tree", "-r", "--name-only", rev, "src/"], cwd=RAIZ, capture_output=True, check=True)
        nombres = r.stdout.decode("utf-8").split("\n")
    else:
        nombres = [p.relative_to(RAIZ).as_posix() for p in (RAIZ / "src").glob("Alfa_Senderos_*/*.lua")]
    return sorted(n for n in nombres if re.match(r"^src/Alfa_Senderos_[^/]+/[^/]+\.lua$", n))


def fuentes(rev: str | None):
    """-> ([el buscador: sus .lua, en orden], [textos: índice de franjas y datos], huella del terreno).
    1.5.8: el buscador por niveles (Senderos.lua, Puertas.lua, Piso.lua, Buscador.lua) con P.sincrono busca
    entero, sin tope de nodos. Hasta la 1.5.7 (--rev de antes), Senderos.lua solo, con sus topes subidos en
    memoria: se mide el camino de verdad, no lo que el juego alcanza a buscar en un cuadro."""
    sys.path.insert(0, str(RAIZ / "tools"))
    import guias as G
    try:
        srcs = [_leer(r, rev) for r in BUSCADOR]
    except (OSError, subprocess.CalledProcessError):
        src = _leer(SENDEROS, rev)
        for nombre, valor in (("TOPE", "3000000"), ("MS", "1e9"), ("POR_CUADRO", "200000")):
            src, n = re.subn(rf"^local {nombre} = [\d.e]+", f"local {nombre} = {valor}", src, count=1, flags=re.M)
            if n != 1:
                raise SystemExit(f"Senderos.lua ya no trae «local {nombre} = ...»: revisa guias_caminos.py")
        srcs = [src]
    datos = [_leer(r, rev) for r in _archivos(rev)]
    if not datos:
        raise SystemExit("no hay paquetes de Senderos (src/Alfa_Senderos_*): corre tools/senderos.py")
    huella = G.huella_senderos(datos)
    try:  # (1.5.7: el índice de las franjas, si lo hay; se cargan todas; 1.5.8: antes del buscador, como en Viaje.xml)
        srcs = [_leer(PARTES, rev)] + srcs
    except (OSError, subprocess.CalledProcessError):
        pass
    return srcs, datos, huella


_L = None


def _iniciar(srcs, datos):
    global _L
    import lupa.lua51 as lua51
    L = lua51.LuaRuntime(unpack_returned_tuples=True)
    L.execute("""
        AlfaBase = { Despues = function(s, f) f() end, Error = function(e) error(e) end,
            Intentar = function(n, f, ...) return pcall(f, ...) end, LlamarProtegido = function(f, ...) return pcall(f, ...) end,
            Emitir = function() end }
        AlfaViaje = { _p = { sincrono = true } }
        local P = AlfaViaje._p
        P.medidas = {}
        function P.EnCombate() return false end
        function P.Reloj() return os.clock() * 1000 end
        local reloj = 1000
        function P.Ahora() reloj = reloj + 1000 return reloj end  -- (así nunca reusa un fallo ni un camino)
        function P.Mundo() return nil end
        function P.Yardas(c1, x1, y1, c2, x2, y2) return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) end
        function P.Faccion() return 0 end
        function IsIndoors() return false end
        AlfaViaje.Camino = function() return nil, "sinDatos" end
    """)
    # (cada archivo en su trozo, como el juego: juntos pasarían el tope de locales de Lua)
    cargar = L.eval("function(s, n) local f, e = loadstring(s, '@' .. n) if not f then error(e) end return f() end")
    for k, src in enumerate(srcs):
        cargar(src, "buscador%d" % k)
    for t in datos:
        L.execute(t)
    # (1.5.8: una búsqueda por destino; lo buscado antes se suelta para que cada unión se mida desde su punta)
    _L = (L, L.eval("""function(m, a, b, c, d)
        local V = AlfaViaje
        if V.OlvidarCaminos then V.OlvidarCaminos() end
        local p, y = V.Sendero(m, a, b, c, d)
        return p, y
    end"""))


def _uno(k):
    _, f = _L
    c, x1, y1, x2, y2 = k
    try:
        pts, info = f(c, x1, y1, x2, y2)
    except Exception as e:  # noqa: BLE001 (una búsqueda rota no tumba las demás: queda sin unir)
        return k, None, "error %r" % e
    if pts is None:
        return k, None, str(info)
    l = [pts[i] for i in range(1, len(pts) + 1)]
    largo = sum(math.hypot(l[i + 2] - l[i], l[i + 3] - l[i + 1]) for i in range(0, len(l) - 2, 2))
    # (de tu punto al primer nodo y del último al destino)
    largo += math.hypot(l[0] - x1, l[1] - y1) + math.hypot(x2 - l[-2], y2 - l[-1])
    return k, largo, "ok"


def medir(hubs, ps, procesos, rev):
    srcs, datos, huella = fuentes(rev)
    claves = [(c, hubs[c][i][0], hubs[c][i][1], hubs[c][j][0], hubs[c][j][1]) for c, i, j in ps]
    orden = sorted(range(len(claves)), key=lambda n: -math.hypot(claves[n][1] - claves[n][3], claves[n][2] - claves[n][4]))
    t0 = time.time()
    res = {}
    with mp.Pool(procesos, initializer=_iniciar, initargs=(srcs, datos)) as pool:
        for n, (k, largo, info) in enumerate(pool.imap_unordered(_uno, [claves[i] for i in orden], chunksize=4), 1):
            res[k] = (largo, info)
            if n % 1000 == 0:
                print(f"  {n}/{len(claves)}  {time.time() - t0:.0f} s", flush=True)
    return [res[k] for k in claves], huella, time.time() - t0


# ---------------------------------------------------------------------------
def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    procesos = 10
    rev = None
    if "--procesos" in args:
        procesos = int(args[args.index("--procesos") + 1])
    if "--rev" in args:
        rev = args[args.index("--rev") + 1]
    try:
        import lupa  # noqa: F401
    except ImportError:
        print("falta lupa: corre esto con .venv/Scripts/python -I tools/guias_caminos.py")
        return 1
    t0 = time.time()
    pts = puntos(con_caza="--sin-caza" not in args)
    hubs = juntar(pts)
    ps = pares(hubs)
    print(f"{len(pts)} puntos -> {sum(len(v) for v in hubs.values())} puntos de paso "
          f"({', '.join(f'{c}: {len(v)}' for c, v in hubs.items())}); {len(ps)} uniones por medir", flush=True)
    medidas, huella, seg = medir(hubs, ps, procesos, rev)
    lados = {c: [] for c in hubs}
    sin = {c: 0 for c in hubs}
    motivos = {}
    for (c, i, j), (largo, info) in zip(ps, medidas):
        if largo is None:
            sin[c] += 1
            motivos[info] = motivos.get(info, 0) + 1
            continue
        lados[c].append([i, j, round(largo, 1)])
    out = {"version": VERSION, "radio": RADIO, "senderos": huella, "rev": rev or "",
           "hubs": {str(c): [[x, y] for x, y in v] for c, v in hubs.items()},
           "lados": {str(c): v for c, v in lados.items()},
           "sin": {str(c): n for c, n in sin.items()}}
    texto = json.dumps(out, separators=(",", ":"), sort_keys=True) + "\n"
    SALIDA.write_bytes(texto.encode("utf-8"))
    print(f"listo en {time.time() - t0:.0f} s (Senderos {seg:.0f} s, {procesos} procesos): "
          f"{sum(len(v) for v in lados.values())} uniones, {sum(sin.values())} sin camino {motivos or ''}; "
          f"{SALIDA.relative_to(RAIZ)} pesa {len(texto.encode()) / 1024:.0f} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
