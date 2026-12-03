"""Análisis 1.5.7 (guías, idea D): corre el planificador de tools/guias.py (sin escribir nada en src/)
y anota CADA caminata que cuenta (a pie: hasta el muelle, hasta el grifo, desde donde te deja, y
la directa), con su nivel, su recta y los segundos que le da el plan. También anota cada acción con
su segundo, para medir idas y vueltas. Guarda tramos_pie.json junto a este archivo.

Uso: python -I tramos_pie.py [razas]   (por omisión las 8 rutas distintas: enano=gnomo y orco=trol)
"""
import json
import pathlib
import sys
import time

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

AQUI = pathlib.Path(__file__).resolve().parent
dist = G.dist


def ir(self, b, para_paso=True):
    """Copia de G.Jugador.ir (1.5.6) con anotaciones: cada caminata (a, b, recta, segundos)."""
    a = self.pos
    if a == b:
        return
    piernas = self.__dict__.setdefault("_piernas", [])
    t_ini = self.t
    tipo_viaje = "pie"
    if self.hogar and self.t - self.piedra_t >= G.PIEDRA_S and dist(self.hogar[1], b) < 400:
        directo = self.tiempo(a, b)
        if directo > 300:
            self.accion("P", 0)
            self.piedra_t = self.t
            self.t += 15
            a = self.pos = self.hogar[1]
            tipo_viaje = "piedra"
    if a[0] != b[0]:
        bb = self._barco(a, b)
        if bb:
            e1 = next(e for e in (x for t in self.w.transportes if t[0] == bb[1] for x in (t[3], t[4])) if e[0] == a[0])
            self.viaje_yd += dist(a, e1)
            piernas.append(dict(L=self.L, a=list(a), b=list(e1), v=self.a_pie(), que="al barco"))
            self.accion("B", bb[1], lugar=bb[2], por=getattr(self, "_por", None))
            self.t += bb[0] - dist(bb[2], b) / self.a_pie()
            a = self.pos = bb[2]
            tipo_viaje = "barco"
            self.aprender_cerca()
    t = dist(a, b) / self.a_pie()
    v = self._vuelo(a, b) if t > 150 else None
    if v and v[0] < t * 0.8:
        n1 = self.w.nodos[v[1]][:3]
        self.viaje_yd += dist(a, n1)
        piernas.append(dict(L=self.L, a=list(a), b=list(n1), v=self.a_pie(), que="al grifo"))
        self.accion("V", v[2])
        self.t += v[0] - dist(self.w.nodos[v[2]][:3], b) / self.a_pie()
        a = self.pos = self.w.nodos[v[2]][:3]
        t = dist(a, b) / self.a_pie()
        if tipo_viaje == "pie":
            tipo_viaje = "grifo"
    self.viaje_yd += dist(a, b)
    piernas.append(dict(L=self.L, a=list(a), b=list(b), v=self.a_pie(), que="directa" if tipo_viaje == "pie" else "del " + tipo_viaje))
    self.t += t
    self.pos = b
    self.__dict__.setdefault("_viajes", []).append(dict(L=self.L, t0=t_ini, dt=self.t - t_ini, tipo=tipo_viaje,
                                                        de=list(piernas[-1]["a"]), a=list(b), i_acc=len(self.acciones)))
    self.aprender_cerca()


G.Jugador.ir = ir

_cazar = G.Jugador.cazar


def cazar(self):
    t0 = self.t
    n0 = len(self.__dict__.get("_viajes", []))
    _cazar(self)
    v = self.__dict__.get("_viajes", [])
    dv = sum(x["dt"] for x in v[n0:])
    self.__dict__.setdefault("_caza", []).append((self.L, self.t - t0 - dv))


G.Jugador.cazar = cazar

if __name__ == "__main__":
    t0 = time.time()
    w = G.Mundo()
    solo = set(sys.argv[1].split(",")) if len(sys.argv) > 1 else {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}
    rs = G.rutas(w, solo)
    out = {}
    for r in rs:
        j = r["jugador"]
        clave = f"{r['faccion']}/{r['corto']}"
        acc = []
        for a in j.acciones:
            p = a.get("pos")
            e = {"tipo": a["tipo"], "num": a["num"], "nivel": a["nivel"], "t": round(a.get("t", 0), 1),
                 "pos": list(p) if p else None, "opcional": bool(a.get("opcional"))}
            if a["tipo"] == "H":
                e["n"] = len(a.get("hechos") or [])
            if p and p[0] in (0, 1):
                e["zona"] = w.zona(p)
            acc.append(e)
        out[clave] = {"t": j.t, "piernas": j.__dict__.get("_piernas", []), "viajes": j.__dict__.get("_viajes", []),
                      "caza": j.__dict__.get("_caza", []), "acciones": acc,
                      "guias": [{k: g[k] for k in ("id", "desde", "hasta", "zona", "pasos", "minutos", "caza")} for g in r["guias"]]}
        print(clave, round(j.t / 3600, 1), "h", len(out[clave]["piernas"]), "caminatas", flush=True)
    (AQUI / "tramos_pie.json").write_text(json.dumps(out), encoding="utf-8")
    print("listo", round(time.time() - t0, 1), "s")
