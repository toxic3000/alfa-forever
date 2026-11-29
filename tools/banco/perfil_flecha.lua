-- Perfilador de la flecha (1.4.9, paquete E): python -I tools/perfil.py --flecha
--
-- Lo mismo que «CUADROS x300» de perfil.lua (el OnUpdate de todo lo visible,
-- 300 cuadros = 5 s a 60 fps), con la flecha en marcha: el jugador simulado
-- camina hacia el destino a 15 yd/s (un cuarto de yarda por cuadro). Cuatro
-- escenas: caminando derecho, caminando a la torre del zepelín (una ruta con
-- tramos), esperando en el muelle (la tarjeta del viaje) y caminando al
-- maestro de vuelo. Sirve con el código de antes y con el de ahora (solo usa
-- N.Viaje.Destino, que ya estaba en la 1.4.9 base): así se comparan.
local clock = PERFIL_RELOJ
collectgarbage("stop")
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
Alfa.Hidden = function() return false end
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(10)
local intro = rawget(_G, "AlfaIntro")
if intro and intro:IsShown() then intro:Hide() end
local Bv = rawget(_G, "AlfaBienvenida")
if type(Bv) == "table" and Bv.Pendiente then Bv.Pendiente = function() return false end end
local bv = rawget(_G, "AlfaBienvenidaVentana")
if bv and bv.Hide then bv:Hide() end
RUN_TIMERS(5)

local A, N = Alfa, AlfaNucleo
local V = N and N.Viaje or rawget(_G, "AlfaViaje")
local P = V and V._p
local Cl, C, Nav = AlfaBase.Cliente, A.Compat, A.Nav
local Arrow = Nav and Nav.arrow
local POS = { c = 1, wx = 0, wy = 0 }
Cl.PosicionJugador = function() return POS.c, POS.wx, POS.wy end
C.GetPlayerWorldPosition = function() return POS.c, POS.wx, POS.wy end
GetPlayerFacing = function() return 0.3 end
UnitFactionGroup = function() return "Horde", "Horde" end

-- Los vuelos de la Horda conocidos (el motor y Alfa).
do
  local flags = A.CharState().flags
  flags.taxi = {}
  for _, n in ipairs(Nav.GetTravelData().taxi) do if n.faction == 3 or n.faction == 2 then flags.taxi[n.id] = true end end
  if P and P.Red and P.Red() then
    local d = P.Personaje()
    d.conocidos = {}
    for _, n in ipairs(P.Red().lista) do if n.faccion == 3 or n.faccion == 2 then d.conocidos[n.id] = true end end
    P.version = (P.version or 0) + 1
    if P.Olvidar then P.Olvidar() end
  end
end

local ERA = A.MapFrames and A.MapFrames.era or {}
local function aMapa(c, wx, wy)
  local mejor, area
  for mapa, b in pairs(ERA) do
    if b.c == c then
      local y = (wx - b.top) / (b.bottom - b.top) * 100
      local x = (wy - b.left) / (b.right - b.left) * 100
      if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
        local a = math.abs((b.bottom - b.top) * (b.right - b.left))
        if not area or a < area then mejor, area = { mapa, x, y }, a end
      end
    end
  end
  if mejor then return mejor[1], mejor[2], mejor[3] end
end

local function limpiar() for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end for k in pairs(PERFIL_T) do PERFIL_T[k] = nil end for k in pairs(PERFIL_N) do PERFIL_N[k] = nil end end
local function memoria() return collectgarbage("count") end

local RESUMEN = {}
-- { nombre, desde, hasta, se mueve hacia }
local ESCENAS = {
  { "caminando derecho", { 1, -600, -4250 }, { 1, 300, -4700 } },
  { "a la torre del zepelín", { 1, 1677.6, -4315.7 }, { 0, 1642.1, 239.8 }, { 1, 1331, -4649.6 } },
  { "esperando en el muelle", { 1, 1331, -4649.6 }, { 0, 1642.1, 239.8 }, nil },
  { "al maestro de vuelo", { 1, -405.3, -2645.3 }, { 1, -1051.4, -3653.8 }, { 1, -441.8, -2596.1 } },
}
for i, e in ipairs(ESCENAS) do
  local nombre, de, a, hacia = e[1], e[2], e[3], e[4]
  if hacia == nil and i ~= 3 then hacia = a end
  POS.c, POS.wx, POS.wy = de[1], de[2], de[3]
  local mapa, x, y = aMapa(a[1], a[2], a[3])
  local t = V.Destino(mapa, x, y, "Perfil: " .. nombre, "e")
  if Arrow then Arrow:OnTarget(t) Arrow:Refresh() end
  -- Un rato antes, sin medir (la ruta, la red a pie, las tarjetas se arman una vez).
  for _ = 1, 120 do
    NOW = NOW + 1 / 60
    if Arrow and Arrow.frame:IsShown() then FIRE(Arrow.frame, "OnUpdate", 1 / 60) end
  end
  RUN_TIMERS(3)
  limpiar()
  local m0, t0 = memoria(), clock()
  local flecha = 0
  for _ = 1, 300 do
    NOW = NOW + 1 / 60
    if hacia and hacia[1] == POS.c then
      local dx, dy = hacia[2] - POS.wx, hacia[3] - POS.wy
      local d = math.sqrt(dx * dx + dy * dy)
      if d > 1 then POS.wx, POS.wy = POS.wx + dx / d * 0.25, POS.wy + dy / d * 0.25 end
    end
    for _, f in ipairs(ALL_FRAMES()) do
      if f._scripts and f._scripts.OnUpdate and f:IsVisible() then
        if f == Arrow.frame then
          local t1 = clock()
          FIRE(f, "OnUpdate", 1 / 60)
          flecha = flecha + (clock() - t1)
        else
          FIRE(f, "OnUpdate", 1 / 60)
        end
      end
    end
  end
  local dt, kb = clock() - t0, memoria() - m0
  local clave = "flecha" .. i
  RESUMEN[clave .. "_ms"], RESUMEN[clave .. "_flecha_ms"], RESUMEN[clave .. "_kb"] = dt * 1000, flecha * 1000, kb
  local Sg = P and P.S
  if Sg then print(("   (la ruta de Alfa: %s planes, %s preguntas de nuevo, fuente %s)"):format(tostring(Sg.planes), tostring(Sg.rehechos), tostring(V.Fuente and V.Fuente()))) end
  print(("== CUADROS x300 con la flecha %-24s %8.2f ms en total, la flecha %7.2f ms, basura %5.0f KB  (modo %s)"):format(
    nombre, dt * 1000, flecha * 1000, kb, tostring(Arrow and Arrow.GetMode())))
  local l = {}
  for k, v in pairs(PERFIL_T) do l[#l + 1] = { k, v, PERFIL_N[k] } end
  table.sort(l, function(p1, p2) return p1[2] > p2[2] end)
  for j = 1, math.min(5, #l) do print(("      %8.2f ms  x%-4d %s"):format(l[j][2] * 1000, l[j][3] or 0, l[j][1])) end
end
local partes = {}
for k, v in pairs(RESUMEN) do partes[#partes + 1] = k .. "=" .. ("%.2f"):format(v) end
table.sort(partes)
print("RESUMEN " .. table.concat(partes, " "))
print("errors: " .. #ERRORS)
for i = 1, math.min(10, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
