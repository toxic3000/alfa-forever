"""1.5.9 (guías): la traza de las decisiones de continente y de caza del planificador para una raza.
Uso: python -I docs/notas-1.5.9/guias/traza.py <raza> [--set NOMBRE=VALOR ...] [--desde N]
"""
import pathlib
import sys
from collections import defaultdict

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    raza = sys.argv[1]
    desde = 1
    args = sys.argv[2:]
    i = 0
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        elif args[i] == "--desde":
            desde = int(args[i + 1])
            i += 1
        i += 1
    _pueblo = G.Jugador.pueblo
    _cazar = G.Jugador.cazar
    _ir = G.Jugador.ir

    def pueblo(self):
        disp = [mi for q, mi in sorted(self.p.misiones.items()) if self.disponible(mi)]
        total = defaultdict(float)
        for mi in disp:
            total[mi.pdador[0]] += self.valor(mi)
        pend = defaultdict(float)
        for _, _, q, p in self.tareas():
            pend[p[0]] += 0.5 * self.p.misiones[q].xp
        r = _pueblo(self)
        if self.L >= desde:
            que = r if isinstance(r, str) or r is None else f"q{r.id}@{r.pdador[0]} ({G.dist(self.pos, r.pdador):.0f} yd)"
            print(f"  L{self.L} t{self.t / 3600:.1f}h en {self.pos[0]} reg{len(self.registro)} comp{self.compromiso} caz{self.cazado} "
                  f"est{int(self.estirar)} disp {dict((c, round(v)) for c, v in total.items())} pend {dict((c, round(v)) for c, v in pend.items())} "
                  f"xpL {self.w.xp_nivel[self.L]} -> {que}")
        return r

    def cazar(self):
        if self.L >= desde:
            print(f"  ** caza L{self.L} en {self.pos}")
        return _cazar(self)

    def ir(self, b, para_paso=True):
        a = self.pos
        r = _ir(self, b, para_paso)
        if a[0] != b[0] and self.L >= desde:
            print(f"  >> cruza {a[0]} -> {b[0]} al L{self.L}")
        return r
    G.Jugador.pueblo = pueblo
    G.Jugador.cazar = cazar
    G.Jugador.ir = ir
    w = G.Mundo()
    r = G.rutas(w, {raza})[0]
    j = r["jugador"]
    print(f"{raza}: {j.t / 3600:.1f} h, caza {100 * j.xp_caza / (j.xp_mision + j.xp_muertes + j.xp_caza):.1f} %, misiones {len(j.hechas)}")


if __name__ == "__main__":
    main()
