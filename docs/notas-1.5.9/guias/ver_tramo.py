"""1.5.9 (guías): la ruta de una raza entre dos niveles, acción por acción, con el pueblo (600 yd), el viaje
exacto que llevó a cada acción y quién la eligió. Marca con «<<» las vueltas a un pueblo ya dejado.
Uso: python -I docs/notas-1.5.9/guias/ver_tramo.py <raza> <desde> <hasta> [--set NOMBRE=VALOR ...]
"""
import math
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
sys.path.insert(0, str(AQUI))
import guias as G  # noqa: E402
from exp159 import pueblos_de, tramo, LEJOS_YD  # noqa: E402


def instrumentar():
    _accion, _ir = G.Jugador.accion, G.Jugador.ir

    def accion(self, tipo, num, **k):
        k.setdefault("por", getattr(self, "_por", None))
        k["viaje"] = getattr(self, "_viaje_acum", 0.0)
        self._viaje_acum = 0.0
        return _accion(self, tipo, num, **k)

    def ir(self, b, para_paso=True):
        t0 = self.t
        r = _ir(self, b, para_paso)
        self._viaje_acum = getattr(self, "_viaje_acum", 0.0) + (self.t - t0)
        return r
    G.Jugador.accion, G.Jugador.ir = accion, ir


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    raza, desde, hasta = args[0], int(args[1]), int(args[2])
    i = 3
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        i += 1
    instrumentar()
    w = G.Mundo()
    r = G.rutas(w, {raza})[0]
    j = r["jugador"]
    acc = [a for a in j.acciones if a.get("pos")]
    idx, centros = pueblos_de(acc)
    visto, lejos, actual = {}, {}, None
    for n, a in enumerate(acc):
        h = idx[n]
        p = a["pos"]
        for x in list(lejos):
            if not lejos[x]:
                c = centros[x]
                if p[0] != c[0] or math.hypot(p[1] - c[1], p[2] - c[2]) > LEJOS_YD:
                    lejos[x] = True
        marca = ""
        if a["tipo"] in "AEHS" and h != actual:
            b = tramo(a["nivel"])
            if actual is not None:
                visto[actual] = b
                lejos.setdefault(actual, False)
            if h in visto and visto[h] == b and lejos.get(h):
                marca = "<<"
            lejos.pop(h, None)
            actual = h
        if desde <= a["nivel"] <= hasta:
            extra = ""
            if a["tipo"] == "H":
                extra = str(a.get("hechos"))
            z = w.zona(p) if p[0] in G.CONTINENTES else None
            print(f"L{a['nivel']:>2} t{a['t'] / 3600:6.2f} P{h:<4} z{z} {a['tipo']}{a['num']:<6} viaje {a.get('viaje', 0) / 60:5.1f} min "
                  f"por={a.get('por')} ({round(p[1])},{round(p[2])}) {extra} {marca}")


if __name__ == "__main__":
    main()
