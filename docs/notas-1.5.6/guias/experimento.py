"""Experimentos sobre el planificador de tools/guias.py (en memoria; no escribe nada en el proyecto).
Uso: python -I experimento.py <variante> [razas]
Variantes: base | banda1 | local120 | zona | cruce1 | todo"""
import json
import math
import pathlib
import sys
from collections import Counter, defaultdict

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

CIUDADES = {1453, 1455, 1457, 1454, 1456, 1458}
variante = sys.argv[1] if len(sys.argv) > 1 else "base"
solo = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None

# instrumentos
_accion = G.Jugador.accion


def accion(self, tipo, num, **k):
    _accion(self, tipo, num, **k)
    self.acciones[-1]["t"] = self.t


G.Jugador.accion = accion
_ir = G.Jugador.ir


def ir(self, b, para_paso=True):
    t0 = self.t
    _ir(self, b, para_paso)
    self._viaje_t = getattr(self, "_viaje_t", defaultdict(float))
    self._viaje_t[min(5, (self.L - 1) // 10)] += self.t - t0


G.Jugador.ir = ir
_cazar = G.Jugador.cazar


def cazar(self):
    t0 = self.t
    _cazar(self)
    self._caza_t = getattr(self, "_caza_t", 0.0) + (self.t - t0)


G.Jugador.cazar = cazar

vs = set(variante.split("+"))
if "banda1" in vs or "todo" in vs:
    # el primer cruce también espera BANDA niveles (hoy compromiso = 0 al empezar)
    _init = G.Jugador.__init__

    def init(self, plan):
        _init(self, plan)
        self.compromiso = 1 + G.BANDA

    G.Jugador.__init__ = init
if "local120" in vs or "todo" in vs:
    G.LOCAL_S = 120
if "local180" in vs:
    G.LOCAL_S = 180
if "zona" in vs or "todo" in vs:
    # salir de la zona de ahora cuesta: lo de otra zona pesa 1,6 (lo de la misma, 1)
    _jugar = G.Jugador.jugar

    def tiempo_zona(self, a, b, _t=G.Jugador.tiempo):
        t = _t(self, a, b)
        if a[0] == b[0] and getattr(self, "_zona_peso", False):
            za, zb = self.w.zona(a), self.w.zona(b)
            if za and zb and za != zb and za not in CIUDADES and zb not in CIUDADES:
                t = t * 1.6 + 30
        return t

    G.Jugador.tiempo = tiempo_zona
    _init2 = G.Jugador.__init__

    def init2(self, plan):
        _init2(self, plan)
        self._zona_peso = True

    G.Jugador.__init__ = init2
if "cruce1" in vs or "todo" in vs:
    # no cruzar por menos de 3 niveles... ya existe VALE_CRUZAR; aquí: tras cruzar, si allá
    # hay menos de 5 misiones disponibles, no cruzar (se caza)
    _pueblo = G.Jugador.pueblo

    def pueblo(self):
        r = _pueblo(self)
        if r not in (None, "cazar") and r.pdador[0] != self.pos[0]:
            allá = [mi for mi in self.p.misiones.values() if mi.pdador[0] == r.pdador[0] and self.disponible(mi)]
            if len(allá) < 5 and self.L < 60:
                return "cazar"
        return r

    G.Jugador.pueblo = pueblo


if "lote" in vs:
    # lejos (> LOCAL_S) solo si allá hay 3 cosas o más a 400 yd (o el registro va lleno)
    _jugar_orig = G.Jugador.jugar
    def _cuantas(self, p):
        n = 0
        for _, tipo, q, pp in self.tareas() + self.aceptables():
            if pp[0] == p[0] and G.dist(pp, p) <= 400:
                n += 1
        return n
    G.Jugador._cuantas = _cuantas
    _pueblo0 = G.Jugador.pueblo
    _tiempo0 = G.Jugador.tiempo
    def tiempo_lote(self, a, b, _t=_tiempo0):
        t = _t(self, a, b)
        if getattr(self, "_lote", False) and t > G.LOCAL_S and len(self.registro) < G.MAX_REGISTRO - 2:
            if self._cuantas(b) < 3:
                t = t * 2.5
        return t
    G.Jugador.tiempo = tiempo_lote
    _init3 = G.Jugador.__init__
    def init3(self, plan):
        _init3(self, plan)
        self._lote = True
    G.Jugador.__init__ = init3
if "arriba2" in vs:
    G.ARRIBA = 2
if "bandainicio" in vs:
    # nada de cruzar antes del 20 si no es para seguir con lo de tu tramo: hasta el 20, cazar antes que cruzar
    _pueblo1 = G.Jugador.pueblo
    def pueblo2(self):
        r = _pueblo1(self)
        if r not in (None, "cazar") and r.pdador[0] != self.pos[0] and self.L < 18:
            # estira: lo de aquí hasta 3 niveles arriba antes de cruzar
            antes = G.ARRIBA
            self.estirar = True
            disp = [mi for mi in self.p.misiones.values() if mi.pdador[0] == self.pos[0] and mi.min <= self.L + 1
                    and mi.nivel <= self.L + 3 and mi.id not in self.hechas and mi.id not in self.registro and mi.id not in self.excluidas]
            if disp:
                return "cazar"
        return r
    G.Jugador.pueblo = pueblo2

if "inicio10" in vs:
    # hasta el 10: nada a más de 2500 yd de donde empieza tu raza (o cazar)
    _disp0 = G.Jugador.disponible
    def disp10(self, mi):
        if not _disp0(self, mi):
            return False
        if self.L < 10 and G.dist(mi.pdador, self.p.inicio) > 2500:
            return False
        return True
    G.Jugador.disponible = disp10

w = G.Mundo()
rs = G.rutas(w, solo)
fil = []
for r in rs:
    j = r["jugador"]
    acc = j.acciones
    seq = []
    for a in acc:
        if a["tipo"] in ("A", "E", "H") and not a.get("opcional") and a.get("pos") and a["pos"][0] in G.CONTINENTES:
            z = w.zona(a["pos"])
            if z and (not seq or seq[-1][0] != z):
                seq.append((z, a["nivel"]))
    reg = 0
    for k, (z, L) in enumerate(seq):
        if z in CIUDADES:
            continue
        if z in [s[0] for s in seq[:k] if (s[1] - 1) // 10 == (L - 1) // 10]:
            reg += 1
    cruces = sum(1 for a in acc if a["tipo"] == "B")
    primer = next((a["nivel"] for a in acc if a["tipo"] == "B"), None)
    total = j.xp_mision + j.xp_muertes + j.xp_caza
    t10 = next((a["t"] for a in acc if a["nivel"] >= 10), 0) / 3600
    t20 = next((a["t"] for a in acc if a["nivel"] >= 20), 0) / 3600
    vt = getattr(j, "_viaje_t", {})
    fil.append((f"{r['faccion']}/{r['corto']}", round(j.t / 3600, 1), round(sum(vt.values()) / 3600, 1),
                round(sum(vt.get(b, 0) for b in (0, 1, 2, 3)) / 3600, 1), round(j.viaje_yd * 0.9144 / 1000), cruces, primer,
                reg, round(100 * j.xp_caza / total, 1), round(getattr(j, "_caza_t", 0) / 3600, 1), len(j.hechas),
                sum(g["pasos"] for g in r["guias"]), round(t10, 2), round(t20, 1)))
print(f"variante {variante}")
print("raza | horas | viaje h | viaje 1-40 h | km a pie | cruces | 1er cruce (nivel) | regresos a zona | caza % xp | caza h | misiones | pasos")
for f in fil:
    print(" | ".join(str(x) for x in f))
n = len(fil)
print("MEDIA | " + " | ".join(f"{sum(f[i] for f in fil) / n:.1f}" for i in (1, 2, 3, 4, 5)) + " | - | " +
      " | ".join(f"{sum(f[i] for f in fil) / n:.1f}" for i in (7, 8, 9, 10, 11)))
