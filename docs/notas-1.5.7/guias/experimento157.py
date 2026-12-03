"""Experimentos 1.5.7 (guías, idea D) sobre el planificador de tools/guias.py, EN MEMORIA (no escribe
nada en src/ ni en tools/). Todas las variantes se CUENTAN igual: la caminata con el costo de verdad
(oraculo.py: la red de puntos de paso medida con Senderos), para comparar horas de verdad.

Uso: python -I experimento157.py <variante>[+<variante>...] [razas]
  recta    elegir en recta (lo de hoy)                       real     elegir con el costo de verdad
  region   antes de dejar la región, lo que queda en ella    entrega  no volver por una sola entrega
  cerca2   «a mano» = 4 min de verdad (no de recta)
Escribe exp_<variante>.json con las cifras por raza y tramo (y las caminatas, para medirlas con Senderos).
"""
import json
import math
import pathlib
import sys
import time
from collections import defaultdict

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ / "tools"))
sys.path.insert(0, str(AQUI))
import guias as G  # noqa: E402
from oraculo import Oraculo  # noqa: E402

dist = G.dist
variante = sys.argv[1] if len(sys.argv) > 1 else "recta"
vs = set(variante.split("+"))
solo = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}
ELEGIR_REAL = "real" in vs


def _extra(lado):
    """Barcos, zepelines y el tranvía que van y vienen en el MISMO continente (el planificador de hoy
    solo usa los que cambian de continente): su tiempo como yardas a pie (240 s; el tranvía 120 s)."""
    out = []
    for i, c in G.leer_lua_viajes("Transportes.lua"):
        if len(c) >= 13 and str(c[12]).strip():
            continue
        if len(c) < 5 or int(c[0]) not in (1, 2, 3) or int(c[2]) not in (3, lado):
            continue
        a = [float(x) for x in c[3].split(",")]
        b = [float(x) for x in c[4].split(",")]
        if int(a[0]) == int(b[0]) and int(a[0]) in (0, 1):
            out.append((int(a[0]), (a[1], a[2]), (b[1], b[2]), (120 if int(c[0]) == 3 else 240) * G.A_PIE))
    return out


O = {"A": Oraculo(extra=_extra(1) if "tr" in vs else ()), "H": Oraculo(extra=_extra(2) if "tr" in vs else ())}
_FAC = ["A"]


def pie(a, b):
    """Yardas a pie de verdad (aprox.)."""
    y = O[_FAC[0]].yardas(a, b)
    return dist(a, b) if y is None else y


def pie_elegir(a, b):
    return pie(a, b) if ELEGIR_REAL else dist(a, b)


def _vuelo(self, a, b, f=None):
    f = f or pie_elegir
    if not self.nodos:
        return None
    propios = [n for n in self.nodos if self.w.nodos[n][0] == a[0]]
    if len(propios) < 2:
        return None
    cerca_a = sorted(propios, key=lambda n: dist(self.w.nodos[n][:3], a))[:3]
    cerca_b = sorted(propios, key=lambda n: dist(self.w.nodos[n][:3], b))[:3]
    mejor = None
    for na in cerca_a:
        costos = self._dijkstra(na)
        for nb in cerca_b:
            if nb == na or nb not in costos:
                continue
            t = (f(a, self.w.nodos[na][:3]) + f(self.w.nodos[nb][:3], b)) / self.a_pie() + costos[nb] / G.GRIFO + 30
            if mejor is None or t < mejor[0]:
                mejor = (t, na, nb)
    return mejor


def _barco(self, a, b, f=None):
    f = f or pie_elegir
    mejor = None
    for t, lado, _tipo, x, y in self.w.transportes:
        if lado not in (3, self.p.lado):
            continue
        for e1, e2 in ((x, y), (y, x)):
            if e1[0] == a[0] and e2[0] == b[0] and e1[0] != e2[0]:
                tt = f(a, e1) / self.a_pie() + 240 + f(e2, b) / self.a_pie()
                if mejor is None or tt < mejor[0]:
                    mejor = (tt, t, e2, e1)
    return mejor


def tiempo(self, a, b):
    if a[0] == b[0]:
        t = pie_elegir(a, b) / self.a_pie()
        v = self._vuelo(a, b) if t > 150 else None
        return min(t, v[0]) if v else t
    bb = self._barco(a, b)
    return bb[0] + G.CRUCE_S if bb else 1e7


def ir(self, b, para_paso=True):
    """G.Jugador.ir con la caminata contada de verdad (y elegida como diga la variante)."""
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
            e1 = bb[3]
            self.viaje_yd += pie(a, e1)
            piernas.append(dict(L=self.L, a=list(a), b=list(e1), v=self.a_pie()))
            self.accion("B", bb[1], lugar=bb[2], por=getattr(self, "_por", None))
            self.t += pie(a, e1) / self.a_pie() + 240
            a = self.pos = bb[2]
            tipo_viaje = "barco"
            self.aprender_cerca()
    t_el = pie_elegir(a, b) / self.a_pie()
    v = self._vuelo(a, b) if t_el > 150 else None
    if v and v[0] < t_el * 0.8:
        n1, n2 = self.w.nodos[v[1]][:3], self.w.nodos[v[2]][:3]
        self.viaje_yd += pie(a, n1)
        piernas.append(dict(L=self.L, a=list(a), b=list(n1), v=self.a_pie()))
        self.accion("V", v[2])
        costos = self._dijkstra(v[1])
        self.t += pie(a, n1) / self.a_pie() + costos[v[2]] / G.GRIFO + 30
        a = self.pos = n2
        if tipo_viaje == "pie":
            tipo_viaje = "grifo"
    y = pie(a, b)
    self.viaje_yd += y
    piernas.append(dict(L=self.L, a=list(a), b=list(b), v=self.a_pie()))
    self.t += y / self.a_pie()
    self.pos = b
    self.__dict__.setdefault("_viajes", []).append(dict(L=self.L, t0=t_ini, dt=self.t - t_ini, tipo=tipo_viaje,
                                                        de=list(piernas[-1]["a"]), a=list(b), i_acc=len(self.acciones)))
    self.aprender_cerca()


G.Jugador._vuelo = _vuelo
G.Jugador._barco = _barco
G.Jugador.tiempo = tiempo
G.Jugador.ir = ir

_cazar = G.Jugador.cazar


def cazar(self):
    t0 = self.t
    n0 = len(self.__dict__.get("_viajes", []))
    _cazar(self)
    dv = sum(x["dt"] for x in self.__dict__.get("_viajes", [])[n0:])
    self.__dict__.setdefault("_caza", []).append((self.L, self.t - t0 - dv))


G.Jugador.cazar = cazar

# ---------------------------------------------------------------------------
# Variantes de «pueblo» (agrupar y no ir y volver)
# ---------------------------------------------------------------------------
if "acepta" in vs:
    # no aceptar al pasar una misión cuyo trabajo (objetivos y entrega) queda lejos de donde la dan
    # (más de ACEPTA_S de camino de verdad), salvo con el registro casi vacío: se toma cuando la ruta
    # ande por allá (así no se vuelve después a entregarla). (Solo para elegir.)
    ACEPTA_S = 600
    _disp0 = G.Jugador.disponible

    def disponible_acepta(self, mi):
        if not _disp0(self, mi):
            return False
        if len(self.registro) >= 5:
            lejos = max([pie_elegir(mi.pdador, p) for _, p in mi.partes] + [pie_elegir(mi.pdador, mi.preceptor)])
            if lejos / self.a_pie() > ACEPTA_S:
                return False
        return True
    G.Jugador.disponible = disponible_acepta

if "region" in vs:
    # el pueblo nuevo cuenta también lo que dejas atrás: lo que llevas y se hace a REGION_YD de donde
    # estás pesa en contra de irte lejos (cada tarea pendiente aquí suma 120 s al costo de irte)
    _costo1 = G.Jugador.costo

    def costo_region(self, a, b):
        t = _costo1(self, a, b)
        if a == self.pos and t > G.LOCAL_S:
            n = sum(1 for _, _, _, p in self.tareas() if p[0] == a[0] and dist(p, a) <= G.REGION_YD and dist(p, b) > G.REGION_YD)
            t += 120 * n
        return t
    G.Jugador.costo = costo_region

if "cerca2" in vs:
    G.LOCAL_S = 300
for x in vs:
    if x.startswith("L") and x[1:].isdigit():
        G.LOCAL_S = int(x[1:])  # «a mano» en segundos de camino de verdad
    if x.startswith("lote") and x[4:].replace(".", "").isdigit():
        G.LOTE_PESO = float(x[4:])
    if x.startswith("reg") and x[3:].isdigit():
        G.REGION_YD = int(x[3:])

_rutas_jugar = G.Jugador.jugar


def jugar(self):
    _FAC[0] = self.p.faccion
    return _rutas_jugar(self)


G.Jugador.jugar = jugar
t0 = time.time()
w = G.Mundo()
rs = G.rutas(w, solo)
BANDAS = ["1-10", "11-20", "21-30", "31-40", "41-50", "51-60"]
out = {}
for r in rs:
    j = r["jugador"]
    clave = f"{r['faccion']}/{r['corto']}"
    acc = j.acciones
    por_t = defaultdict(float)
    for i in range(1, len(acc)):
        por_t[min(5, (acc[i - 1]["nivel"] - 1) // 10)] += acc[i]["t"] - acc[i - 1]["t"]
    por_t[min(5, (acc[-1]["nivel"] - 1) // 10)] += j.t - acc[-1]["t"]
    via = defaultdict(float)
    for v in j.__dict__.get("_viajes", []):
        via[min(5, (v["L"] - 1) // 10)] += v["dt"]
    caza = sum(dt for _, dt in j.__dict__.get("_caza", []))
    cruces = sum(1 for a in acc if a["tipo"] == "B")
    primer = next((a["nivel"] for a in acc if a["tipo"] == "B"), None)
    total_xp = j.xp_mision + j.xp_muertes + j.xp_caza
    t10 = next((a["t"] for a in acc if a["nivel"] >= 10), 0) / 3600
    t20 = next((a["t"] for a in acc if a["nivel"] >= 20), 0) / 3600
    out[clave] = dict(horas=round(j.t / 3600, 2), viaje=round(sum(via.values()) / 3600, 2), caza=round(caza / 3600, 2),
                      por_tramo=[round(por_t[b] / 3600, 2) for b in range(6)], viaje_tramo=[round(via[b] / 3600, 2) for b in range(6)],
                      cruces=cruces, primer_cruce=primer, misiones=len(j.hechas), pasos=sum(g["pasos"] for g in r["guias"]),
                      caza_pct=round(100 * j.xp_caza / total_xp, 1), km=round(j.viaje_yd * 0.9144 / 1000), t10=round(t10, 2), t20=round(t20, 2),
                      guias=len(r["guias"]))
    out[clave]["_piernas"] = j.__dict__.get("_piernas", [])
    out[clave]["_acciones"] = [{"tipo": a["tipo"], "num": a["num"], "nivel": a["nivel"], "t": round(a.get("t", 0), 1),
                                "pos": list(a["pos"]) if a.get("pos") else None, "opcional": bool(a.get("opcional"))} for a in acc]
    out[clave]["_viajes"] = j.__dict__.get("_viajes", [])
(AQUI / f"exp_{variante}.json").write_text(json.dumps(out), encoding="utf-8")
print(f"variante {variante}  ({time.time() - t0:.0f} s; oráculo: {O['A'].consultas + O['H'].consultas} consultas, {O['A'].dijkstras + O['H'].dijkstras} búsquedas)")
print("raza | horas | viaje h (%) | caza h | cruces | 1er cruce | misiones | pasos | caza % xp | km | nivel 10 / 20 (h)")
for k, v in out.items():
    print(f"{k} | {v['horas']:.1f} | {v['viaje']:.1f} ({100 * v['viaje'] / v['horas']:.0f} %) | {v['caza']:.1f} | {v['cruces']} | {v['primer_cruce']} | "
          f"{v['misiones']} | {v['pasos']} | {v['caza_pct']} | {v['km']} | {v['t10']} / {v['t20']}")
n = len(out)
print(f"MEDIA | {sum(v['horas'] for v in out.values()) / n:.1f} | {sum(v['viaje'] for v in out.values()) / n:.1f} | "
      f"{sum(v['caza'] for v in out.values()) / n:.1f} | {sum(v['cruces'] for v in out.values()) / n:.1f}")
print("por tramo (media): " + ", ".join(f"{BANDAS[b]} {sum(v['por_tramo'][b] for v in out.values()) / n:.1f} h "
                                       f"(viaje {sum(v['viaje_tramo'][b] for v in out.values()) / n:.1f})" for b in range(6)))

if "--revisar" in sys.argv or "rev" in vs:
    # (las guías de la variante, escritas en una carpeta aparte del scratchpad, y la revisión de
    # tools/guias.py --revisar sobre ellas: previas, niveles, máscaras, cruces y caza)
    import shutil
    SCR = pathlib.Path(r"C:\Users\FER15\AppData\Local\Temp\claude\882376f76ddbefa6\cb8d4d73-efd6-446a-a4ae-71db19f304be\scratchpad") / "guias157" / variante / "src"
    if SCR.exists():
        shutil.rmtree(SCR)
    (SCR / "Alfa_Datos").mkdir(parents=True)
    for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
        shutil.copyfile(RAIZ / "src" / "Alfa_Datos" / lic, SCR / "Alfa_Datos" / lic)
    G.SRC, G.CATALOGO = SCR, SCR / "Alfa_Guias"
    if solo == {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}:
        rs = G.rutas(w)  # (todas: gnomo y trol también, como el generador)
    tam = G.escribir_todo(rs)
    ps = G.revisar(w)
    print("REVISAR:", len(ps), "problemas;", "; ".join(ps[:8]))
    print("tamaños:", {k: round(v / 1024, 1) for k, v in sorted(tam.items())})
