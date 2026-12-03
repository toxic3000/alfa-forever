import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes
A = Arnes(mapas=(0,), rapido=True)
L = A.lua
info = L.eval("""function(m,x,y,adentro)
  local Se = AlfaViaje._p.Senderos
  local R, C = Se.Celda(x, y)
  local out = {}
  for capa = 0, 7 do
    local fl = Se._bandera(m, R, C, capa)
    if fl then
      local z, o = Se._alturaDe(m, R, C, capa)
      out[#out+1] = capa .. ':z=' .. tostring(z) .. (o and ':edif' or '') .. ':zona=' .. tostring(Se.ZonaDe(m, R, C, capa))
    end
  end
  return table.concat(out, '  ')
end""")
def ver(nombre, x1, y1, x2, y2, adentro=False):
    A.olvidar()
    r = A.buscar(0, x1, y1, x2, y2, None, adentro)
    print("==", nombre, "adentro=%s" % adentro)
    print("   salida :", info(0, x1, y1, adentro))
    print("   llegada:", info(0, x2, y2, adentro))
    if "pts" in r:
        cl = A.clases(0, r["celdas"])
        capas = [(q[2], q[4]) for q in cl]
        zs = [q[4] for q in cl if q[4] is not None]
        print("   camino %.0f yd (recta %.0f), otroPiso=%s, capas usadas %s, alturas %s..%s" % (r["yd"], math.hypot(x2-x1, y2-y1), r["otroPiso"], sorted(set(c for c, _ in capas)), min(zs) if zs else None, max(zs) if zs else None))
        print("   primeras celdas:", capas[:6], " últimas:", capas[-4:])
    else:
        print("   sin camino:", r["motivo"], "alInstante=%s" % r["alInstante"])
ver("Puerta de Ventormenta -> cocina (5482)", -8950, 520, -8611, 365)
ver("Mercaderes 60,70 -> cocina (5482)", -8805, 515, -8611, 365)
ver("Casco Antiguo -> cocina (5482)", -8621, 402, -8611, 365)
ver("Elwynn fuera de la puerta -> cocina (5482)", -9050, 440, -8611, 365)
ver("Kharanos -> puerta de Forjaz", -5601, -531, -5017, -839)
ver("puerta de Forjaz -> cocina de Forjaz (5159)", -5017, -839, -4762, -1189)
ver("puerta de Forjaz -> cocina de Forjaz (5159) adentro", -5017, -839, -4762, -1189, True)
ver("Gran Fundición -> cocina de Forjaz (5159)", -4920, -950, -4762, -1189, True)
