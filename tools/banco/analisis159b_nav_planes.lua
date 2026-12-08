-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): el plan de viaje contra sus alternativas, con lo que de verdad se camina (Senderos).
-- NAV_BANDO NAV_LISTA NAV_CUANTAS=40 NAV_TOXIC=1 (sus 16 vuelos). Solo mide.
PRUEBA_AREA("1.5.9b planes")
local format, floor, sqrt, max, min, abs = string.format, math.floor, math.sqrt, math.max, math.min, math.abs
local BANDO = os.getenv("NAV_BANDO") or "Alianza"
local CUANTAS = tonumber(os.getenv("NAV_CUANTAS") or "40")
local TOXIC = os.getenv("NAV_TOXIC") == "1"
if TOXIC then JUGADOR_TOXIC() BANDO = "Alianza"
else JUGADOR({ bando = BANDO, nivel = 35, vuelos = {}, piedra = os.getenv("NAV_PIEDRA") and { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } or nil }) end
local todas = assert(loadfile(os.getenv("NAV_LISTA")))()
local cam = CAMINANTE({ c = todas[1][4], wx = todas[1][5], wy = todas[1][6], fps = 20 })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
cam._linea = function() end
V.Cargar()
if P.Anclas then P.Anclas(true) end
local red = P.Red()
-- los vuelos que conoces: todos los de tu bando en tierra (o los de Toxic)
local fac = BANDO == "Alianza" and 1 or 2
local nc = 0
if not TOXIC then
  local k = {}
  for _, nd in ipairs(red.lista) do
    if (nd.faccion == nil or nd.faccion == 3 or nd.faccion == fac) and not nd.clase then k[nd.id] = true nc = nc + 1 end
  end
  if os.getenv("NAV_POCOS") then local q = {} local i = 0 for id in pairs(k) do i = i + 1 if id % 2 == 0 then q[id] = true end end k = q end
  AlfaCharDB.alfaViaje.conocidos = k
  P.Olvidar()
end
local evita = {}
P.Evitar = function() return next(evita) and evita or nil end
local function con(fn) local a = P.sincrono P.sincrono = true local r = { fn() } P.sincrono = a return unpack(r) end
local cachePie = {}
local SINPIE__ = 0
local ESTADOS__ = ""
local function aPie(c, x1, y1, x2, y2, z)
  local k = format("%d:%.0f:%.0f:%.0f:%.0f", c, x1, y1, x2, y2)
  if cachePie[k] == nil then
    local rec = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if rec < 15 then cachePie[k] = rec
    else
      local pts, mot = CAMINO_BUENO({ c = c, wx = x1, wy = y1 }, { c = c, wx = x2, wy = y2, z = z })
      if not pts then print("SIN CAMINO", mot, c, x1, y1, x2, y2, z) SINPIE__ = SINPIE__ + 1 end
      cachePie[k] = pts and LARGO(pts) or rec * 3
    end
  end
  return cachePie[k]
end
local VEL = 7
local function real(tr)
  local s, det = 0, {}
  for _, t in ipairs(tr) do
    if t.kind == "walk" then
      local yd = aPie(t.desde.c, t.desde.wx, t.desde.wy, t.hasta.wx, t.hasta.wy, t.hasta.z)
      s = s + yd / VEL
      det[#det + 1] = format("pie %d>%d yd(%s)", t.yardas or -1, yd, tostring(t.medida))
    else
      s = s + (t.segundos or 0)
      det[#det + 1] = format("%s %ds%s", t.tipo, t.segundos or -1, t.nodos and (":" .. table.concat(t.nodos, "-") .. (t.medido and "m" or "")) or "")
    end
  end
  return s, table.concat(det, " | ")
end
local function dicho(tr) local s = 0 for _, t in ipairs(tr) do s = s + (t.segundos or 0) end return s end
local paso = max(1, floor(#todas / CUANTAS))
local tot = { n = 0, peor = 0, pocos = 0, camb = 0 }
local errs = {}
for q = 1, CUANTAS do
  local w = todas[min(#todas, (q - 1) * paso + 1)]
  local c, x1, y1, x2, y2, z, c2 = w[4], w[5], w[6], w[7], w[8], w[9], w[11]
  if z == false then z = nil end
  OLVIDAR_CAMINOS()
  NOW = NOW + 70
  P.Medidas_ = P.Medidas_
  for k = #P.Medidas_, 1, -1 do P.Medidas_[k] = nil end
  P.Olvidar()
  evita = {}
  cam:Poner(c, x1, y1, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(0.5, "quieto")
  cam:Destino({ c = c2, wx = x2, wy = y2, z = z, nombre = "meta" })
  cam:Andar(0.3, "quieto")
  local L0 = P.S.legs
  cam:Andar(5, "quieto")
  local L = P.S.legs
  local fcE = V.CaminoFlecha()
  ESTADOS__ = ESTADOS__ .. (fcE and (fcE.fuente or "?"):sub(1, 2) or "no") .. " "
  OLVIDAR_CAMINOS()
  if P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
  local antes = L0 and select(2, real(L0)) or "nada"
  tot.n = tot.n + 1
  if not L then print("SIN PLAN", w[1], w[2], P.S.motivo)
  else
    local s, det = real(L)
    local firma = function(tr) local l = {} for _, t in ipairs(tr) do l[#l + 1] = t.kind == "walk" and "w" or t.kind .. (t.nodos and table.concat(t.nodos, "-") or tostring(t.transporte or t.portal or "")) end return table.concat(l, ">") end
    if L0 and firma(L0) ~= firma(L) then tot.camb = tot.camb + 1 end
    errs[#errs + 1] = abs(dicho(L) - s) / max(30, s)
    -- alternativas: sin lo primero que toma, sin lo segundo...; y solo a pie
    local alt, mejorAlt = {}, nil
    local function probar(nombre, ev, op)
      evita = ev
      P.evitarVersion = (P.evitarVersion or 0) + 1
      P.Olvidar()
      local tr = V.Ruta(nil, { c = c2, wx = x2, wy = y2 }, op or { real = true })
      evita = {}
      if tr then
        local sa, da = real(tr)
        if firma(tr) ~= firma(L) then
          alt[#alt + 1] = { nombre, sa, da }
          if not mejorAlt or sa < mejorAlt[2] then mejorAlt = alt[#alt] end
        end
        return sa
      end
    end
    local ev = {}
    for _, t in ipairs(L) do
      if t.nodos then probar("sin " .. t.nodos[1], { ["n" .. t.nodos[1]] = true }) probar("sin " .. t.nodos[#t.nodos], { ["n" .. t.nodos[#t.nodos]] = true })
      elseif t.transporte then probar("sin t" .. t.transporte, { ["t" .. tostring(t.transporte)] = true })
      elseif t.tipo == "piedra" then probar("sin piedra", { piedra = true }) end
    end
    local sPie = c == c2 and probar("a pie", {}, { soloAPie = true, real = true })
    local usa = false
    for _, t in ipairs(L) do if t.kind ~= "walk" then usa = true end end
    local ahorra = usa and sPie and (sPie - s) or nil
    local mal = mejorAlt and mejorAlt[2] < s - 20
    if mal then tot.peor = tot.peor + 1 end
    if ahorra and ahorra < 60 then tot.pocos = tot.pocos + 1 end
    print(format("%s%s V%d %s %d c%d>%d recta %d: dice %d s, de verdad %d s :: %s%s%s%s", mal and "PEOR " or "", (ahorra and ahorra < 60) and "POCO " or "", q, w[1], w[2], c, c2, w[10],
      dicho(L), s, det, ahorra and format(" [ahorra %d s a pie %d]", ahorra, sPie) or "", mal and format("  <<< mejor «%s» %d s: %s", mejorAlt[1], mejorAlt[2], mejorAlt[3]) or "",
      (L0 and firma(L0) ~= firma(L)) and " (antes: " .. antes .. ")" or ""))
  end
end
print("sin camino a pie:", SINPIE__, ESTADOS__)
print(format("TOTAL %s%s: %d viajes; %d con una alternativa mejor (20 s); %d toman un vuelo por menos de 60 s; %d cambian en los primeros 5 s; error de lo dicho p50 %.0f%% p90 %.0f%%",
  BANDO, TOXIC and " (Toxic)" or "", tot.n, tot.peor, tot.pocos, tot.camb, 100 * PERCENTIL(errs, 0.5), 100 * PERCENTIL(errs, 0.9)))
PRUEBA_FIN("1.5.9b planes")
