-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): lo que se ve en un viaje de tres tramos (a pie, grifo, a pie) y en uno con barco.
PRUEBA_AREA("1.5.9b ver")
local format, sqrt = string.format, math.sqrt
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -9465.6, wy = 16.8, fps = 30, vel = 7 })
local taxi = false
ENTRAR_FIEL({ asentado = true })
UnitOnTaxi = function() return taxi end
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
N.Escuchar("NAV_ARRIVED", function() print("   [NAV_ARRIVED]", NOW) end)
RELOJ_CONTADO(0.01)
local Arrow = V.Flecha()
print("Arrow", Arrow)
local function textos(f, l)
  l = l or {}
  for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:IsShown() and r:GetText() and r:GetText() ~= "" and r:GetAlpha() > 0 then l[#l + 1] = r:GetText():gsub("\n", " / ") end end
  return l
end
local function foto(nota)
  local S = P.S
  local leg = S.legs and S.legs[S.ci]
  local t = Arrow and Arrow.Tarjeta and Arrow.Tarjeta()
  local ll = Arrow and Arrow.Llegada and Arrow.Llegada()
  local est, yd, med, seg = V.UltimaMuestra()
  local fc = V.CaminoFlecha()
  local d1, d2, d3 = AlfaRuta and AlfaRuta.Distancia and AlfaRuta.Distancia()
  local marco = _G.AlfaNavArrow or _G.AlfaFlecha
  print(format("%6.1f %-28s tramo %s/%s %s | modo %s | flecha: %s", NOW, nota, tostring(S.ci), tostring(S.legs and #S.legs), tostring(leg and leg.kind), tostring(Arrow and Arrow.GetMode and Arrow.GetMode()), marco and table.concat(textos(marco), " || ") or "?"))
  if t then print("        tarjeta:", t.cerrada and "cerrada" or "", t.estado, t.titulo, "|", t.sobre, "|", t.cuenta, "|", t.nota, "|", t.ruta) end
  if ll then print("        llegada:", ll.sobre, "|", ll.accion, "|", ll.avance, "|", ll.nota, "seVa", ll.seVa) end
  print("        muestra:", est, yd and format("%.0f", yd), med, seg and (type(seg) == "number" and format("%.0f s", seg) or tostring(seg)), "| línea:", fc and fc.fuente, fc and fc.estado, fc and fc.yardas and format("%.0f", fc.yardas), "| rastreador:", d1, d2, d3)
end
local rato = function(seg, modo, op) cam.f = cam.f or {} local fin = NOW + seg while NOW < fin - 1e-6 do if modo == "quieto" then cam:_moviendo(false) else cam:_mover(modo, op or {}) end cam:Cuadro() cam.cuadros = cam.cuadros + 1 if cam.cuadros % 3 == 0 then cam:_muestra(op) end end end
for k, v in pairs(_G) do if type(k) == "string" and k:find("^AlfaNav") then print("global", k) end end

print("== UNO: a pie corto")
OLVIDAR_CAMINOS()
cam:Poner(0, -9465.6, 16.8, true)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
rato(1, "quieto")
cam:Destino({ c = 0, wx = -9465.6 + 120, wy = 16.8 + 60, nombre = "Prueba corta" })
rato(20, "flecha") foto("por llegar")
for i = 1, 4 do rato(1, "flecha") foto("llegando " .. i) end
for i = 1, 4 do rato(3, "quieto") foto("parado al llegar " .. i * 3) end
rato(8, "hacia", { wx = -9465.6, wy = 16.8 }) foto("me voy 8 s")
V.Borrar() rato(1, "quieto")
print("== DOS: con grifo, de Ventormenta a Villa del Lago")
cam:Poner(0, -8835, 490 , true)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
rato(1, "quieto")
cam:Destino({ c = 0, wx = -9216, wy = -2216, nombre = "Alguacil" })
rato(5, "quieto")
for i, l in ipairs(P.S.legs or {}) do print("   leg", i, l.kind, l.seconds, l.label, l.to and l.to.name, l.yardas) end
foto("plan")
local k = 0
while k < 30 and not (P.S.legs and P.S.legs[P.S.ci] and P.S.legs[P.S.ci].kind == "fly") do k = k + 1 rato(5, "flecha") if k % 4 == 0 then foto("camina " .. k * 5) end end
foto("con el maestro") rato(4, "quieto") foto("con el maestro 4 s")
if TAXI_A then TAXI_A() end
taxi = true FIRE_EVENT("PLAYER_CONTROL_LOST")
cam.vel = 32
rato(10, "hacia", { wx = -9435, wy = -2234 }) foto("volando")
rato(90, "hacia", { wx = -9435, wy = -2234 }) foto("volando 90")
cam:_moviendo(false)
FIRE_EVENT("PLAYER_CONTROL_GAINED") taxi = false cam.vel = 7
rato(0.2, "quieto") foto("aterriza 0.2")
rato(2, "quieto") foto("aterriza 2")
k = 0
while k < 30 and V.Flecha().GetMode() == "travel" do k = k + 1 rato(4, "flecha") if k % 3 == 0 then foto("camina " .. k * 4) end end
for i = 1, 5 do foto("llegó") rato(3, "quieto") end
PRUEBA_FIN("1.5.9b ver")
