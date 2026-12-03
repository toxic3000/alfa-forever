"""Análisis 1.5.6 (guías): corre el planificador de tools/guias.py (sin escribir nada) con
instrumentos y mide por raza y tramo: zonas, idas y vueltas, cruces, tiempo, caza, nivel.
Solo lee; guarda su resultado en rutas_anotadas.json junto a este archivo."""
import json
import math
import pathlib
import sys
import time
from collections import defaultdict

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

AQUI = pathlib.Path(__file__).resolve().parent

# instrumentos: el tiempo de cada acción y lo que se fue en cada cosa
_accion = G.Jugador.accion


def accion(self, tipo, num, **k):
    _accion(self, tipo, num, **k)
    a = self.acciones[-1]
    a["t"] = self.t
    a["x"] = self.X


G.Jugador.accion = accion

_ir = G.Jugador.ir


def ir(self, b, para_paso=True):
    t0, y0 = self.t, self.viaje_yd
    _ir(self, b, para_paso)
    self._viaje_t = getattr(self, "_viaje_t", 0.0) + (self.t - t0)
    self._viajes = getattr(self, "_viajes", [])
    self._viajes.append((self.L, self.t - t0, self.viaje_yd - y0, self.pos))


G.Jugador.ir = ir

_cazar = G.Jugador.cazar


def cazar(self):
    t0 = self.t
    _cazar(self)
    self._caza_t = getattr(self, "_caza_t", []) + [(self.L, self.t - t0)]


G.Jugador.cazar = cazar

t0 = time.time()
w = G.Mundo()
print("mundo", round(time.time() - t0, 1), "s", flush=True)
solo = set(sys.argv[1].split(",")) if len(sys.argv) > 1 else None
rs = G.rutas(w, solo)
print("rutas", round(time.time() - t0, 1), "s", flush=True)

out = {}
for r in rs:
    j = r["jugador"]
    clave = f"{r['faccion']}/{r['corto']}"
    acc = []
    for a in j.acciones:
        p = a.get("pos")
        z = w.zona(p) if p and p[0] in G.CONTINENTES else None
        e = {"tipo": a["tipo"], "num": a["num"], "nivel": a["nivel"], "t": round(a.get("t", 0), 1),
             "pos": list(p) if p else None, "zona": z, "opcional": bool(a.get("opcional"))}
        if a["tipo"] == "H":
            e["hechos"] = [[q, ps] for q, ps in a.get("hechos", [])]
        if a["tipo"] in ("A", "E"):
            mi = r["plan"].misiones.get(a["num"]) or r["plan"].clase.get(a["num"])
            if mi:
                e["qnivel"] = mi.nivel
                e["qmin"] = mi.min
                e["sin_flecha"] = mi.sin_flecha
                e["tipo_q"] = w.extra.get(a["num"], (0, 0, 0, 0))[0]
        acc.append(e)
    out[clave] = {
        "acciones": acc,
        "viajes": [[L, round(dt, 1), round(yd, 1), list(p)] for L, dt, yd, p in getattr(j, "_viajes", [])],
        "caza": getattr(j, "_caza_t", []),
        "t": j.t, "L": j.L,
        "guias": [{k: g[k] for k in ("id", "desde", "hasta", "zona", "pasos", "tramo")} for g in r["guias"]],
        "textos": {g["id"]: g["texto"] for g in r["guias"]},
    }
(AQUI / "rutas_anotadas.json").write_text(json.dumps(out), encoding="utf-8")
print("listo", round(time.time() - t0, 1), "s")
