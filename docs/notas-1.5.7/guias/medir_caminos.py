"""Análisis 1.5.7 (guías, idea D): mide con el buscador del juego (motor/Alfa/Viaje/Senderos.lua, el
que sigue la flecha) cada caminata que anotó tramos_pie.py, y la compara con la recta que usa el
planificador. En memoria se sube el tope de nodos (TOPE) para que no salga «lejos»: se mide el
camino de verdad, no lo que el juego alcanza a buscar en un cuadro.

Uso: .venv/Scripts/python -I medir_caminos.py [min_yd] [procesos]
Escribe caminos_pie.json: {"c,x1,y1,x2,y2": [yardas | null, motivo]}
"""
import json
import math
import multiprocessing as mp
import os
import pathlib
import sys
import time

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
AQUI = pathlib.Path(__file__).resolve().parent
PAQ = {0: "Alfa_Senderos_Este", 1: "Alfa_Senderos_Kalimdor"}

_L = None


def _iniciar():
    global _L
    import lupa.lua51 as lua51
    L = lua51.LuaRuntime(unpack_returned_tuples=True)
    L.execute("""
        AlfaBase = { Despues = function(s, f) f() end, Error = function(e) error(e) end }
        AlfaViaje = { _p = { sincrono = true } }
        local P = AlfaViaje._p
        P.medidas = {}
        function P.EnCombate() return false end
        function P.Reloj() return os.clock() * 1000 end
        local reloj = 1000
        function P.Ahora() reloj = reloj + 1000 return reloj end
        AlfaViaje.Camino = function() return nil, "sinDatos" end
    """)
    src = (RAIZ / "motor/Alfa/Viaje/Senderos.lua").read_text(encoding="utf-8")
    assert "local TOPE = 120000" in src
    src = src.replace("local TOPE = 120000", "local TOPE = 3000000")  # (solo aquí, en memoria)
    # (y pedazos grandes: en el modo sincrono cada pedazo se llama a sí mismo; con pedazos de 400
    # nodos una búsqueda de millones se desborda)
    assert "local MS = 3" in src and "local POR_CUADRO = 400" in src
    src = src.replace("local MS = 3", "local MS = 1e9").replace("local POR_CUADRO = 400", "local POR_CUADRO = 200000")
    L.execute(src)
    for mapa, carpeta in PAQ.items():
        for n in sorted(os.listdir(RAIZ / "src" / carpeta)):
            if n.startswith("Mapa") and n.endswith(".lua"):
                L.execute((RAIZ / "src" / carpeta / n).read_text(encoding="utf-8"))
    _L = (L, L.eval("function(m, a, b, c, d) local p, y = AlfaViaje.Sendero(m, a, b, c, d) return p, y end"))


def _uno(k):
    L, f = _L
    c, x1, y1, x2, y2 = k
    try:
        pts, info = f(c, x1, y1, x2, y2)
    except Exception as e:  # noqa: BLE001
        return k, None, "error %r" % e
    if pts is None:
        return k, None, str(info)
    l = [pts[i] for i in range(1, len(pts) + 1)]
    largo = sum(math.hypot(l[i + 2] - l[i], l[i + 3] - l[i + 1]) for i in range(0, len(l) - 2, 2))
    # (de tu punto al primer nodo y del último al destino)
    largo += math.hypot(l[0] - x1, l[1] - y1) + math.hypot(x2 - l[-2], y2 - l[-1])
    return k, largo, "ok"


def main():
    min_yd = float(sys.argv[1]) if len(sys.argv) > 1 else 60
    procs = int(sys.argv[2]) if len(sys.argv) > 2 else 12
    entradas = os.environ.get("CAMINOS_DE", "tramos_pie.json").split(",")
    claves = set()
    for ent in entradas:
      R = json.loads((AQUI / ent).read_text(encoding="utf-8"))
      for r in R.values():
        for p in r.get("piernas") or r.get("_piernas"):
            a, b = p["a"], p["b"]
            if a[0] != b[0] or a[0] not in PAQ:
                continue
            if math.hypot(a[1] - b[1], a[2] - b[2]) < min_yd:
                continue
            claves.add((a[0], round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))
    viejo = {}
    f_out = AQUI / "caminos_pie.json"
    if f_out.exists():
        viejo = json.loads(f_out.read_text(encoding="utf-8"))
    falta = sorted(k for k in claves if ",".join(str(x) for x in k) not in viejo or viejo[",".join(str(x) for x in k)][1] != "ok")
    # las largas primero (las que más tardan), para repartir mejor
    falta.sort(key=lambda k: -math.hypot(k[1] - k[3], k[2] - k[4]))
    print(len(claves), "caminatas distintas;", len(falta), "por medir", flush=True)
    t0 = time.time()
    out = dict(viejo)
    with mp.Pool(procs, initializer=_iniciar) as pool:
        for n, (k, largo, info) in enumerate(pool.imap_unordered(_uno, falta, chunksize=4), 1):
            out[",".join(str(x) for x in k)] = [largo, info]
            if n % 500 == 0:
                print(f"  {n}/{len(falta)}  {time.time() - t0:.0f} s", flush=True)
                f_out.write_text(json.dumps(out), encoding="utf-8")
    f_out.write_text(json.dumps(out), encoding="utf-8")
    print("listo", round(time.time() - t0), "s")


if __name__ == "__main__":
    main()
