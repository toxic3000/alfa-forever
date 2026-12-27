-- Prueba de la 1.9.2: la barra de vuelo con paradas y el círculo del cursor.
--
-- Toxic comparó Alfa con un video y pidió dos cosas: que la barra de vuelo diga
-- de dónde sales, cuánto dura todo y dónde van las escalas, y un círculo en el
-- cursor con la recarga global y lo que lanzas. Falla con la 1.9.1 (no hay nada de eso).
PRUEBA_AREA("1.9.2 vuelo y cursor")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MC = NS_OF("Alfa_Comodidades")

local SIN_MOTOR = { MotorTiene = function() return false end }
local NODOS = {
  [901] = { c = 1, wx = 0, wy = 0 }, [902] = { c = 1, wx = 1000, wy = 0 },
  [903] = { c = 1, wx = 2000, wy = 0 }, [904] = { c = 1, wx = 4000, wy = 0 },
}
local NOMBRES = { "Orgrimmar, Durotar", "Encrucijada, Los Baldíos", "Campamento Taurajo, Los Baldíos", "Cima del Trueno, Mulgore" }
local SEG = { ["901>902"] = 40, ["902>903"] = 40, ["903>904"] = 80, ["901>904"] = 160 }

local function volando(fn)
  local e = { aire = false, x = 0, reloj = 1790000000 }
  local VR, V = MC.VueloReloj, MC.Vuelo
  CON(AlfaBase, SIN_MOTOR, function()
  CON(_G, {
    GetTaxiMapID = function() return 1411 end, NumTaxiNodes = function() return 4 end,
    TaxiNodeName = function(i) return NOMBRES[i] end,
    GetNumRoutes = function(i) return i == 4 and 3 or 1 end,
    TaxiGetNodeSlot = function(_, i, origen) return origen and i or i + 1 end,
    C_TaxiMap = { GetAllTaxiNodes = function()
      local t = {}
      for i = 1, 4 do t[i] = { nodeID = 900 + i, slotIndex = i, name = NOMBRES[i], state = i == 1 and 0 or 1 } end
      return t
    end },
    UnitOnTaxi = function() return e.aire end, time = function() return e.reloj end,
  }, function()
  CON(N.Viaje, { Nodo = function(id) return NODOS[id] end, TiempoVuelo = function(a, b) return SEG[a .. ">" .. b], true end }, function()
  CON(N.Cliente, { EnVuelo = function() return e.aire end, PosicionJugador = function() if e.x then return 1, e.x, 0 end end }, function()
    fn(e, VR, V)
    e.aire = false
    VR.Latir()
  end) end) end) end)
end

local function visibles(f)
  local n = 0
  for _, m in ipairs(f.Marcas or {}) do if m:IsShown() then n = n + 1 end end
  return n
end

PASO("la barra dice de dónde sales, el total y las escalas", function()
  volando(function(e, VR, V)
    local f = VR.Armar()
    FIRE_EVENT("TAXIMAP_OPENED")
    V.AlTomar(4)
    VR.AlTomar(4)
    e.aire = true
    VR.Latir()
    REVISA(f:IsShown() and f.Dest:GetText() == "Cima del Trueno", "no sale a dónde vas: " .. tostring(f.Dest:GetText()))
    REVISA(f.Origen and (f.Origen:GetText() or ""):find("Orgrimmar", 1, true), "no dice de dónde sales")
    REVISA(f.Total and (f.Total:GetText() or ""):find("2:40", 1, true), "no dice cuánto dura todo: " .. tostring(f.Total and f.Total:GetText()))
    if not f.Marcas then return end
    REVISA(visibles(f) == 2, "no marca las 2 escalas: " .. visibles(f))
    REVISA(math.abs((f.Marcas[1].alfaDonde or 0) - 0.25) < 0.001 and math.abs((f.Marcas[2].alfaDonde or 0) - 0.5) < 0.001,
      "las escalas no van donde toca según lo que dura cada tramo")
    -- a mitad del segundo tramo: 60 de 160 s
    e.x = 1500
    e.reloj = e.reloj + 50 -- (el reloj va algo atrás: manda tu posición)
    VR.Latir()
    local va = f.Progress.alfaFrac or 0
    REVISA(math.abs(va - 0.375) < 0.01, "la línea no te sigue: " .. tostring(va))
    REVISA(f.Marcas[1].alfaPasada == true and f.Marcas[2].alfaPasada == false, "la escala que pasaste no se distingue de la que falta")
    local _, _, _, x = f.Icono:GetPoint()
    REVISA(math.abs((x or 0) - 0.375 * f.Progress:GetWidth()) <= 1.5, "tu ícono no va donde vas: " .. tostring(x))
    -- una lectura que retrocede no te regresa
    e.x = 1200
    VR.Latir()
    REVISA((f.Progress.alfaFrac or 0) >= va - 0.001, "la línea retrocede")
    -- el globo lista el viaje entero
    local dicho
    CON(N.Kit, { MostrarInfo = function(_, _, t) dicho = t end }, function() VR.Globo(f) end)
    REVISA(dicho and dicho:find("Orgrimmar.*Encrucijada.*Taurajo.*Trueno"), "al pasar el ratón no salen las escalas en orden: " .. tostring(dicho))
    -- apagado el ajuste: sin marcas, y la línea sigue con el reloj
    N.Set("comodidades", "vueloParada", false)
    VR.Latir()
    REVISA(visibles(f) == 0, "con el ajuste apagado siguen las marcas")
    N.Set("comodidades", "vueloParada", true)
  end)
end)

PASO("una ruta que se dobla no salta a la última escala", function()
  local V = MC.Vuelo
  if not V.Linea then REVISA(false, "falta la línea") return end
  volando(function(e)
    -- va al este 3 000 yd y regresa casi por encima: al salir, el último tramo queda más cerca que el primero
    CON(NODOS, { [902] = { c = 1, wx = 1500, wy = 60 }, [903] = { c = 1, wx = 3000, wy = 0 }, [904] = { c = 1, wx = 100, wy = 0 } }, function()
      FIRE_EVENT("TAXIMAP_OPENED")
      V.AlTomar(4)
      e.aire, e.x = true, 400
      V.Actualizar()
      local va, escalas = V.Linea()
      REVISA(va and va < 0.35, "al despegar la línea ya va por " .. tostring(va))
      REVISA(escalas and not escalas[1].pasada, "da por pasada la primera escala")
    end)
  end)
end)

PASO("tras un /reload en el aire, el reloj adelantado no deja la línea al final", function()
  volando(function(e, VR, V)
    local f = VR.Marco()
    FIRE_EVENT("TAXIMAP_OPENED")
    V.AlTomar(4)
    VR.AlTomar(4)
    e.aire, e.x = true, 1000
    local linea = V.Linea
    V.Linea = function() return nil end -- (Vuelo.lua aún no recupera el viaje)
    VR.Latir()
    NOW = NOW + 200
    VR.Latir()
    V.Linea = linea
    VR.Latir()
    REVISA((f.Progress.alfaFrac or 1) < 0.6, "la línea se queda adelantada: " .. tostring(f.Progress.alfaFrac))
  end)
end)

PASO("con la letra grande los renglones no se enciman", function()
  local antes = N.Ajuste("ui.textSize")
  for _, t in ipairs({ 1, 1.4 }) do
    N.PonerAjuste("ui.textSize", t)
    TIEMPO(1)
    volando(function(e, VR, V)
      local f = VR.Marco()
      FIRE_EVENT("TAXIMAP_OPENED")
      V.AlTomar(4)
      VR.AlTomar(4)
      e.aire = true
      VR.Latir()
      REVISA(f.Origen:GetTop() <= f.Icono:GetBottom() + 1, "letra " .. t .. ": «Desde…» toca tu ícono")
      REVISA(f.Dest:GetBottom() >= f.Icono:GetTop() - 1, "letra " .. t .. ": el destino toca tu ícono")
      REVISA(f.Origen:GetBottom() >= f:GetBottom(), "letra " .. t .. ": «Desde…» se sale de la caja")
      local y = f.Time:GetBottom()
      f.Total:SetText("")
      REVISA(math.abs(f.Time:GetBottom() - y) < 0.5, "sin total, el tiempo se mueve de renglón")
    end)
  end
  N.PonerAjuste("ui.textSize", antes)
  TIEMPO(1)
end)

PASO("un vuelo directo no hereda marcas ni avance", function()
  volando(function(e, VR, V)
    local f = VR.Marco()
    if not (f and f.Marcas) then REVISA(false, "falta la barra nueva") return end
    FIRE_EVENT("TAXIMAP_OPENED")
    V.AlTomar(2)
    VR.AlTomar(2)
    e.aire = true
    VR.Latir()
    REVISA(f:IsShown() and visibles(f) == 0, "un vuelo directo lleva marcas: " .. visibles(f))
    REVISA((f.Progress.alfaFrac or 0) < 0.05, "empieza con el avance del vuelo anterior")
  end)
end)

---------------------------------------------------------------------------
-- El cursor
---------------------------------------------------------------------------
local C = MC.Cursor
local function espiar(cd)
  local r = {}
  cd.SetCooldown = function(_, s, d) r.s, r.d, r.puesto = s, d, true end
  cd.SetCooldownFromDurationObject = function(_, o) r.objeto, r.puesto = o, true end
  cd.SetReverse = function(_, v) r.reves = v end
  cd.Clear = function() r.puesto, r.s, r.d, r.objeto = nil, nil, nil, nil end
  return r
end

PASO("el círculo: de fábrica apagado; prendido sigue al cursor y no toma el ratón", function()
  if not C then REVISA(false, "falta Cursor.lua") return end
  REVISA(N.Get("comodidades", "cursor") == false and C.Marco() == nil, "de fábrica no está apagado")
  local cx, cy = 300, 200
  CON(_G, { GetCursorPosition = function() return cx, cy end }, function()
    N.Set("comodidades", "cursor", true)
    local f = C.Marco()
    REVISA(f and f:IsShown(), "prendido no se ve")
    if not f then return end
    local function centro() local _, _, _, x, y = f:GetPoint() return x, y end
    local x1, y1 = centro()
    cx, cy = 500, 260
    TIEMPO(0.2)
    local x2, y2 = centro()
    REVISA(x2 > x1 and y2 > y1, "no sigue al cursor: " .. tostring(x1) .. " -> " .. tostring(x2))
    for _, p in ipairs({ f, f.Global, f.Lanzar }) do REVISA(not p:IsMouseEnabled(), "toma el ratón") end
    local a = f:GetWidth()
    N.Set("comodidades", "cursorTam", 2)
    REVISA(math.abs(f:GetWidth() - 2 * a) < 0.5, "el tamaño no cambia")
    N.Set("comodidades", "cursorTam", 1)
  end)
end)

PASO("los aros: la recarga global y lo que lanzas", function()
  local f = C and C.Marco()
  if not f then REVISA(false, "sin círculo") return end
  local g, l = espiar(f.Global), espiar(f.Lanzar)
  local gcd, cast, canal = { startTime = 0, duration = 0 }, nil, nil
  local function de(t) if t then return "Hechizo", "Hechizo", 1, t[1], t[2] end end
  local sp = setmetatable({ GetSpellCooldown = function(id) return id == 61304 and gcd or { startTime = 0, duration = 0 } end,
    GetSpellCooldownDuration = function() return { objeto = true } end }, { __index = C_Spell })
  CON(_G, { C_Spell = sp, UnitCastingInfo = function() return de(cast) end, UnitChannelInfo = function() return de(canal) end,
    UnitCastingDuration = function() return { objeto = true } end }, function()
    gcd = { startTime = NOW, duration = 1.5 }
    FIRE_EVENT("SPELL_UPDATE_COOLDOWN")
    REVISA(g.d == 1.5 and g.s == NOW, "la recarga global no sale: " .. tostring(g.d))
    gcd = { startTime = NOW, duration = 30 }
    FIRE_EVENT("SPELL_UPDATE_COOLDOWN")
    REVISA(not g.puesto, "una recarga larga sale como la global")
    cast = { NOW * 1000, NOW * 1000 + 2500 }
    FIRE_EVENT("UNIT_SPELLCAST_START", "player", "g", 133)
    REVISA(l.d and math.abs(l.d - 2.5) < 0.01 and l.reves == true, "lo que lanzas no llena su aro: " .. tostring(l.d))
    cast = nil
    FIRE_EVENT("UNIT_SPELLCAST_STOP", "player", "g", 133)
    REVISA(not l.puesto, "al terminar de lanzar el aro se queda")
    canal = { NOW * 1000, NOW * 1000 + 5000 }
    FIRE_EVENT("UNIT_SPELLCAST_CHANNEL_START", "player", "g", 10)
    REVISA(l.puesto and l.reves == false, "lo que canalizas no se vacía")
    canal = nil
    FIRE_EVENT("UNIT_SPELLCAST_CHANNEL_STOP", "player", "g", 10)
    -- tiempos secretos: el objeto del cliente, sin leerlos
    local S1, S2 = {}, {}
    CON(_G, { issecretvalue = function(v) return v == S1 or v == S2 end }, function()
      CON(N.Cliente, { Legible = function(v) if v == S1 or v == S2 then return nil end return v end }, function()
        cast = { S1, S2 }
        gcd = { startTime = S1, duration = S2, isOnGCD = true, isActive = true }
        FIRE_EVENT("UNIT_SPELLCAST_START", "player", "g", 133)
        REVISA(l.objeto and g.objeto, "con tiempos secretos los aros no salen")
      end)
    end)
    cast, gcd = nil, { startTime = 0, duration = 0 }
    N.Set("comodidades", "cursorGlobal", false)
    N.Set("comodidades", "cursorLanzar", false)
    REVISA(not g.puesto and not l.puesto, "apagados, los aros siguen")
    N.Set("comodidades", "cursorGlobal", true)
    N.Set("comodidades", "cursorLanzar", true)
  end)
end)

PASO("cuándo se ve: peleando o en mazmorras; apagado no queda nada", function()
  local f = C and C.Marco()
  if not f then REVISA(false, "sin círculo") return end
  N.Set("comodidades", "cursorCuando", "pelea")
  REVISA(not f:IsShown(), "«Solo peleando» se ve en paz")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(f:IsShown(), "«Solo peleando» no se ve en pelea")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(not f:IsShown(), "al acabar la pelea se queda")
  local dentro = false
  CON(N.Cliente, { EnInstancia = function() return dentro, dentro and "party" or nil end }, function()
    N.Set("comodidades", "cursorCuando", "mazmorra")
    REVISA(not f:IsShown(), "«Solo en mazmorras» se ve afuera")
    dentro = true
    FIRE_EVENT("PLAYER_ENTERING_WORLD")
    REVISA(f:IsShown(), "«Solo en mazmorras» no se ve adentro")
    N.Cliente.EnInstancia = function() return true, "pvp" end
    FIRE_EVENT("PLAYER_ENTERING_WORLD")
    REVISA(not f:IsShown(), "«Solo en mazmorras» se ve en un campo de batalla")
  end)
  N.Set("comodidades", "cursorCuando", "siempre")
  N.Set("comodidades", "cursor", false)
  REVISA(not f:IsShown(), "apagado se sigue viendo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
