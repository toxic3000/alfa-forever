-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): ¿el plan cambia de opinión a medio camino? Sigue la flecha hasta el primer tramo que no
-- es a pie (o 240 s) y cuenta los cambios del plan. NAV_BANDO NAV_LISTA NAV_CUANTAS NAV_TOXIC=1
PRUEBA_AREA("1.5.9b estable")
local format, floor, max, min, sqrt = string.format, math.floor, math.max, math.min, math.sqrt
local BANDO = os.getenv("NAV_BANDO") or "Alianza"
local CUANTAS = tonumber(os.getenv("NAV_CUANTAS") or "25")
local TOXIC = os.getenv("NAV_TOXIC") == "1"
if TOXIC then JUGADOR_TOXIC() BANDO = "Alianza" else JUGADOR({ bando = BANDO, nivel = 35, vuelos = {} }) end
local todas = assert(loadfile(os.getenv("NAV_LISTA")))()
local cam = CAMINANTE({ c = todas[1][4], wx = todas[1][5], wy = todas[1][6], fps = 15, vel = tonumber(os.getenv("NAV_VEL") or "7") })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
cam._linea = function() end
if os.getenv("NAV_RELOJ") then RELOJ_CONTADO(tonumber(os.getenv("NAV_RELOJ"))) end
V.Cargar()
if P.Anclas then P.Anclas(true) end
local red = P.Red()
local fac = BANDO == "Alianza" and 1 or 2
if not TOXIC then
  local k = {}
  for _, nd in ipairs(red.lista) do if (nd.faccion == nil or nd.faccion == 3 or nd.faccion == fac) and not nd.clase then k[nd.id] = true end end
  AlfaCharDB.alfaViaje.conocidos = k
  P.Olvidar()
end
local function firma(S)
  local l = {}
  for i = S.ci or 1, #S.legs do local t = S.legs[i] if t.kind ~= "walk" then l[#l + 1] = t.kind .. (t.nodos and (":" .. table.concat(t.nodos, "-")) or tostring(t.transporte or t.portal or "")) end end
  return #l == 0 and "a pie" or table.concat(l, ">")
end
local paso = max(1, floor(#todas / CUANTAS))
local tot, cambios, llegan = 0, 0, 0
for q = 1, CUANTAS do
  local w = todas[min(#todas, (q - 1) * paso + 1 + tonumber(os.getenv("NAV_DESDE") or "0"))]
  OLVIDAR_CAMINOS()
  NOW = NOW + 70
  for k = #P.Medidas_, 1, -1 do P.Medidas_[k] = nil end
  P.Olvidar()
  cam:Poner(w[4], w[5], w[6], true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(0.5, "quieto")
  cam:Destino({ c = w[11], wx = w[7], wy = w[8], z = w[9] or nil, nombre = "meta" })
  local ant, hist, t0 = nil, {}, NOW
  local yaS = 0
  cam:Andar(tonumber(os.getenv("NAV_SEG") or "240"), "flecha", { alCuadro = function()
    if P.S.legs then
      local f = firma(P.S)
      if f ~= ant then ant = f hist[#hist + 1] = format("%.0fs (%d yd) %s", NOW - t0, sqrt((cam.x - w[5]) ^ 2 + (cam.y - w[6]) ^ 2), f) end
    end
  end })
  tot = tot + 1
  if cam.f and cam.f.est == "instruction" then llegan = llegan + 1 end
  if #hist > 1 then
    local tarde = 0
    cambios = cambios + 1
    print(format("CAMBIA V%d %s %d c%d (%d,%d)>c%d (%d,%d) recta %d: %s", q, w[1], w[2], w[4], w[5], w[6], w[11], w[7], w[8], w[10], table.concat(hist, "  ->  ")))
  end
end
print(format("TOTAL %s%s: %d viajes, %d cambian de plan; %d llegaron al tramo", BANDO, TOXIC and " (Toxic)" or "", tot, cambios, llegan))
PRUEBA_FIN("1.5.9b estable")
