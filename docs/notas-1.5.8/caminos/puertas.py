"""¿Cuánto pesaría un mapa a pie por capas (HPA*)? Cuenta, sobre los Senderos de hoy, las «puertas» entre pedazos
(tramos seguidos de lados que cruzan el borde de un pedazo, por pareja de pisos; partidos cada 16 celdas) y cuántos
pares puerta-puerta habría que guardar dentro de cada pedazo (las de una misma zona unida). Solo cuenta.
  .venv/Scripts/python -I docs/notas-1.5.8/caminos/puertas.py [0|1]"""
import os
import re
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes  # noqa: E402

TRAMO = 16


def claves(A, mapa):
    out = set()
    for ruta, texto in Arnes.archivos((mapa,)):
        for m in re.finditer(r"\[(\d+)\]=\"", texto):
            out.add(int(m.group(1)))
    return sorted(out)


def main(mapa):
    A = Arnes(mapas=(mapa,), rapido=True)
    L = A.lua
    # Los lados que cruzan del pedazo (pr, pc) al de al lado (E: C+1 / S: R+1) y la zona de cada punta
    cruces = L.eval("""function(m, pr, pc)
      local Se = AlfaViaje._p.Senderos
      local out = {}
      local caps = {}
      for k = 0, 63 do
        for _, lado in ipairs({ { pr * 64 + k, pc * 64 + 63, 'E' }, { pr * 64 + 63, pc * 64 + k, 'S' } }) do
          local R, C, cual = lado[1], lado[2], lado[3]
          for capa = 0, 7 do
            if Se._bandera(m, R, C, capa) then
              Se.Vecinos(m, R, C, capa, function(R2, C2, capa2, d)
                local fuera = (cual == 'E' and C2 > C and math.floor(C2 / 64) ~= pc) or (cual == 'S' and R2 > R and math.floor(R2 / 64) ~= pr)
                if fuera then
                  out[#out + 1] = cual .. ':' .. k .. ':' .. capa .. ':' .. capa2 .. ':' .. tostring(Se.ZonaDe(m, R, C, capa))
                end
              end)
            end
          end
        end
      end
      return table.concat(out, ' ')
    end""")
    ks = claves(A, mapa)
    puertas = defaultdict(list)  # pedazo -> [(zona)]
    total_lados = 0
    for clave in ks:
        pr, pc = clave // 64, clave % 64
        s = cruces(mapa, pr, pc)
        if not s:
            continue
        grupos = defaultdict(list)
        for t in s.split(" "):
            cual, k, capa, capa2, zona = t.split(":")
            grupos[(cual, int(capa), int(capa2), zona)].append(int(k))
            total_lados += 1
        for (cual, capa, capa2, zona), lst in grupos.items():
            lst = sorted(set(lst))
            # tramos seguidos, partidos cada TRAMO celdas
            ini = prev = None
            for k in lst + [None]:
                if k is not None and prev is not None and k == prev + 1 and k - ini < TRAMO:
                    prev = k
                    continue
                if ini is not None:
                    vecino = (pr, pc + 1) if cual == "E" else (pr + 1, pc)
                    puertas[(pr, pc)].append(zona)
                    puertas[vecino].append(zona)
                ini = prev = k
    n_p = len(ks)
    n_puertas = sum(len(v) for v in puertas.values()) // 2
    pares = 0
    maxd = 0
    for ped, zs in puertas.items():
        por = defaultdict(int)
        for z in zs:
            por[z] += 1
        pares += sum(v * (v - 1) // 2 for v in por.values())
        maxd = max(maxd, len(zs))
    print("mapa %d: %d pedazos, %d lados que cruzan bordes, %d puertas (nodos del grafo de arriba), %d pares puerta-puerta"
          " dentro de los pedazos (las de una misma zona), hasta %d puertas en un pedazo; a 2 bytes por par: %.2f MB"
          % (mapa, n_p, total_lados, n_puertas, pares, maxd, pares * 2 / 1e6))


if __name__ == "__main__":
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
