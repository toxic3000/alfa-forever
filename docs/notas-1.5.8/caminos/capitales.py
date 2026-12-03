"""Pisos en las capitales (1.5.8, área caminos): a cada instructor, comerciante, banquero y posadero de cada capital,
desde afuera (un pueblo vecino) y desde adentro (con «adentro» como lo daría IsIndoors: Forjaz y Entrañas, bajo
techo; Ventormenta, Orgrimmar, Cima del Trueno y Darnassus, al aire libre). Forever no da tu altura y los PNJ de los
datos no traen la suya en los continentes: el buscador escoge los pisos solo con «adentro».
  ¿sin camino?  ¿el camino va por el suelo escondido bajo la ciudad?  ¿llega a otro piso que el del PNJ?
Escribe capitales.json y un resumen."""
import json
import math
import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes  # noqa: E402
import puntos as PU  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
CAPITALES = {
    # uiMap: nombre, continente, afuera, adentro, IsIndoors adentro, altura típica de sus PNJ (None: varía)
    1453: ("Ventormenta", 0, (-9050, 440), (-8805, 515), False),
    1455: ("Forjaz", 0, (-5601, -531), (-4920, -950), True),
    1458: ("Entrañas", 0, (2250, 280), (1600, 240), True),
    1454: ("Orgrimmar", 1, (340, -4685), (1630, -4420), False),
    1456: ("Cima del Trueno", 1, (-2365, -347), (-1250, 70), False),
    1457: ("Darnassus", 1, (9800, 980), (9950, 2300), False),
}


def main():
    pts = [p for p in PU.puntos() if p[0] in ("instructor", "comerciante", "banquero", "posadero")]
    A = {0: Arnes(mapas=(0,), rapido=True), 1: Arnes(mapas=(1,), rapido=True)}
    info = {c: A[c].lua.eval("""function(m, R, C)
      local Se = AlfaViaje._p.Senderos
      local out = {}
      for capa = 0, 7 do
        if Se._bandera(m, R, C, capa) then
          local z, o = Se._alturaDe(m, R, C, capa)
          out[#out + 1] = { capa = capa, z = z, edif = o and true or false, zona = Se.ZonaDe(m, R, C, capa) }
        end
      end
      return out
    end""") for c in (0, 1)}
    filas = []
    for ui, (nombre, c, afuera, adentro, techo) in CAPITALES.items():
        aqui = [p for p in pts if p[2] == c and PU.zona(c, p[3], p[4]) == ui]
        for p in aqui:
            for desde, (x1, y1), ad in (("afuera", afuera, False), ("adentro", adentro, techo)):
                Ar = A[c]
                Ar.olvidar()
                r = Ar.buscar(c, x1, y1, p[3], p[4], None, ad)
                f = {"ciudad": nombre, "desde": desde, "pnj": p[1], "tipo": p[0], "x": p[3], "y": p[4],
                     "recto": math.hypot(p[3] - x1, p[4] - y1), "otroPiso": r["otroPiso"]}
                if "pts" not in r:
                    f["motivo"] = r["motivo"]
                else:
                    f["yd"] = r["yd"]
                    cl = Ar.clases(c, r["celdas"])
                    # celdas del camino con un piso de edificio más de 15 yd arriba: por debajo de la ciudad
                    bajo = 0
                    for (R, C, capa, _, z) in cl:
                        if z is None:
                            continue
                        pisos = info[c](c, R, C)
                        for k in range(1, len(pisos) + 1):
                            q = pisos[k]
                            if q.capa != capa and q.edif and q.z is not None and q.z > z + 15:
                                bajo += 1
                                break
                    f["bajo"] = bajo
                    f["celdas"] = len(cl)
                    f["nado"] = sum(1 for q in cl if q[3] == 2)
                    fin = cl[-1]
                    f["zFin"] = fin[4]
                    pisos = info[c](c, fin[0], fin[1])
                    f["pisosFin"] = [(pisos[k].capa, pisos[k].z, pisos[k].edif) for k in range(1, len(pisos) + 1)]
                filas.append(f)
    json.dump(filas, open(os.path.join(AQUI, "capitales.json"), "w", encoding="utf-8"), ensure_ascii=False)
    for ui, (nombre, *_r) in CAPITALES.items():
        for desde in ("afuera", "adentro"):
            l = [f for f in filas if f["ciudad"] == nombre and f["desde"] == desde]
            if not l:
                continue
            sin = sum(1 for f in l if "yd" not in f)
            bajo = sum(1 for f in l if f.get("bajo", 0) >= 3)
            varios = sum(1 for f in l if "yd" in f and len(f["pisosFin"]) > 1)
            arriba = sum(1 for f in l if "yd" in f and f["zFin"] is not None and nombre == "Entrañas" and f["zFin"] > 0)
            nado = sum(1 for f in l if f.get("nado", 0) > 0)
            ratio = sorted(f["yd"] / max(1, f["recto"]) for f in l if "yd" in f)
            print("%-16s %-7s PNJ %3d | sin camino %3d (%2.0f%%) | por debajo de la ciudad %3d | llega a celda de varios pisos %3d"
                  " | Entrañas: termina en la superficie %3d | a nado %3d | largo/recta med %.2f p90 %.2f" % (
                      nombre, desde, len(l), sin, 100 * sin / len(l), bajo, varios, arriba, nado,
                      ratio[len(ratio) // 2] if ratio else 0, ratio[int(len(ratio) * .9)] if ratio else 0))


if __name__ == "__main__":
    main()
