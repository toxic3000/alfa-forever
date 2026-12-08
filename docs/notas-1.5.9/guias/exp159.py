"""Experimentos 1.5.9 (equipo 3, guías) sobre el planificador de tools/guias.py, EN MEMORIA: no escribe en
src/ ni en tools/ (las guías de prueba van a una carpeta temporal y ahí corre guias.revisar).

Uso (desde la raíz): python -I docs/notas-1.5.9/guias/exp159.py [opciones]
  --razas=humano,enano,...   solo esas (de fábrica: las 8 distintas)
  --viajes=REV               src/Alfa_Viajes de esa versión de git (p. ej. 1a045f7 = la 1.5.7)
  --set NOMBRE=VALOR         cambia una constante de guias.py (varias veces)
  --revisar                  escribe las guías en una carpeta temporal y corre guias.revisar
  --caza                     cada «Llega a nivel» (S): nivel, minutos y por qué
  --vueltas                  las vueltas a un pueblo ya dejado, por tramo
  --json=ARCHIVO             las cifras por raza a un JSON
"""
from __future__ import annotations

import json
import math
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time
from collections import Counter, defaultdict

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

PUEBLO_YD, LEJOS_YD = 600, 1500
TODAS = ["humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"]


def tramo(L):
    return min(5, (L - 1) // 10)


def pueblos_de(acc):
    centros, idx = [], []
    for a in acc:
        p = a.get("pos")
        if not p:
            idx.append(None)
            continue
        h = None
        for k, c in enumerate(centros):
            if c[0] == p[0] and math.hypot(c[1] - p[1], c[2] - p[2]) <= PUEBLO_YD:
                h = k
                break
        if h is None:
            centros.append(p)
            h = len(centros) - 1
        idx.append(h)
    return idx, centros


def vueltas(acc):
    """Las llegadas a un pueblo (600 yd) que ya dejaste en el mismo tramo de 10 niveles, habiendo estado a
    más de 1500 yd (como idas.py de la 1.5.7). -> (n, segundos de viaje de esas vueltas, por tramo, por tipo)"""
    idx, centros = pueblos_de(acc)
    visto, actual = {}, None
    lejos = {}  # pueblo dejado -> ¿ya estuviste a más de LEJOS_YD de él?
    n, seg = 0, 0.0
    por_tramo, por_tipo = Counter(), Counter()
    t_ant = 0.0
    for i, a in enumerate(acc):
        h = idx[i]
        t = a.get("t") or 0.0
        if h is None or a["tipo"] not in ("A", "E", "H", "S"):
            continue
        # (el paso S trae su tiempo al terminar de cazar: el viaje es lo de antes)
        dt, t_ant = t - (a.get("dur") or 0.0) - t_ant, t
        p = a["pos"]
        for k in list(lejos):
            if not lejos[k]:
                c = centros[k]
                if p[0] != c[0] or math.hypot(p[1] - c[1], p[2] - c[2]) > LEJOS_YD:
                    lejos[k] = True
        if h != actual:
            b = tramo(a["nivel"])
            if actual is not None:
                visto[actual] = b
                lejos.setdefault(actual, False)
            if h in visto and visto[h] == b and lejos.get(h):
                n += 1
                seg += max(0.0, dt)
                por_tramo[b] += 1
                por_tipo[a["tipo"]] += 1
            lejos.pop(h, None)
            actual = h
    return n, seg, por_tramo, por_tipo


def parchar_viajes(rev):
    d = pathlib.Path(tempfile.mkdtemp(prefix="guias_viajes_"))
    for nombre in ("Nodos.lua", "Vuelos.lua", "Transportes.lua", "Portales.lua"):
        r = subprocess.run(["git", "show", f"{rev}:src/Alfa_Viajes/{nombre}"], cwd=RAIZ, capture_output=True)
        if r.returncode == 0:
            (d / nombre).write_bytes(r.stdout)
    G.VIAJES = d
    return d


def cazas(j):
    out = []
    for a in j.acciones:
        if a["tipo"] == "S":
            out.append((a["nivel"], round((a.get("dur") or 0) / 60), a.get("por_caza", "?"), a.get("lugar")))
    return out


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    razas = TODAS
    for a in args:
        if a.startswith("--razas="):
            razas = a.split("=", 1)[1].split(",")
        if a.startswith("--viajes="):
            parchar_viajes(a.split("=", 1)[1])
    i = 0
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else (type(getattr(G, k))(v) if not isinstance(getattr(G, k), tuple) else eval(v)))
            i += 1
        i += 1
    # (quién pidió cada caza: se anota en la acción S)
    _cazar = G.Jugador.cazar
    _pueblo = G.Jugador.pueblo

    def pueblo(self):
        r = _pueblo(self)
        self._ult_pueblo = "cruzar" if r == "cazar" else ("nada" if r is None else "pueblo")
        return r

    def cazar(self):
        n0 = len(self.acciones)
        _cazar(self)
        por = getattr(self, "_ult_pueblo", "?")
        if por == "nada" and self._por == "pueblo":
            por = "antes de volver"
        elif self._por == "nada":
            por = "sin nada"
        for a in self.acciones[n0:]:
            if a["tipo"] == "S":
                a["por_caza"] = por
    G.Jugador.cazar = cazar
    G.Jugador.pueblo = pueblo
    t0 = time.time()
    d2 = None
    if "--d2" in args:
        d2 = G.pasada_d2(set(razas))
        print(f"(D2: {time.time() - t0:.0f} s)")
        for (f, c), (dif, info) in sorted(d2.items()):
            a, d = info["antes"], info["despues"]
            print(f"  D2 {f}/{c}: {a['t'] / 3600:.2f} -> {d['t'] / 3600:.2f} h, vueltas {a['vueltas']} -> {d['vueltas']}, "
                  f"{info['aceptados']} de {info['corridas']}")
        if any(a.startswith("--guardar-d2=") for a in args):
            ruta = next(a for a in args if a.startswith("--guardar-d2=")).split("=", 1)[1]
            pathlib.Path(ruta).write_bytes(json.dumps({f"{f}/{c}": [[list(k), list(v)] for k, v in sorted(dif.items())]
                                                       for (f, c), (dif, _i) in d2.items()}).encode("utf-8"))
    for a in args:
        if a.startswith("--cargar-d2="):
            dd = json.loads(pathlib.Path(a.split("=", 1)[1]).read_bytes())
            d2 = {tuple(k.split("/")): ({tuple(x[0]): tuple(x[1]) for x in v}, None) for k, v in dd.items()}
    w = G.Mundo()
    rs = G.rutas(w, set(razas), d2)
    inf = G.informe(rs)
    salida = {}
    for r in rs:
        j = r["jugador"]
        k = f"{r['faccion']}/{r['corto']}"
        v = inf[k]
        n, seg, por_tramo, por_tipo = vueltas(j.acciones)
        v.update(vueltas=n, vueltas_h=round(seg / 3600, 1))
        salida[k] = v
        print(f"{k}: {v['horas']} h, viaje {v.get('viaje_h')} h, caza {v['caza_pct']} %, misiones {v['misiones']}, "
              f"cruces {v['barcos']}, vuelos {v['vuelos']}, rodeos {v.get('rodeos')}, vueltas {n} ({seg / 3600:.1f} h) "
              f"{dict(sorted(por_tramo.items()))} {dict(por_tipo)}")
        if "--caza" in args:
            for c in cazas(j):
                print("   S", c)
    import hashlib
    print("huella:", hashlib.sha256("".join(g["texto"] for r in rs for g in r["guias"]).encode()).hexdigest()[:16])
    print(f"({time.time() - t0:.0f} s)")
    if "--revisar" in args:
        tmp = pathlib.Path(tempfile.mkdtemp(prefix="guias_rev_"))
        (tmp / "Alfa_Datos").mkdir()
        for lic in ("LICENSE-VMaNGOS.txt", "LICENSE-CMaNGOS.md", "COPYRIGHT-CMaNGOS.md"):
            shutil.copyfile(G.SRC / "Alfa_Datos" / lic, tmp / "Alfa_Datos" / lic)
        G.SRC, G.CATALOGO = tmp, tmp / "Alfa_Guias"
        G.escribir_todo(rs)
        ps = G.revisar(w)
        for p in ps[:40]:
            print("GUIAS", p)
        print(f"GUIAS: {len(ps)} problemas")
        shutil.rmtree(tmp, ignore_errors=True)
    for a in args:
        if a.startswith("--json="):
            pathlib.Path(a.split("=", 1)[1]).write_bytes(json.dumps(salida, ensure_ascii=False, indent=1).encode("utf-8"))


if __name__ == "__main__":
    main()
