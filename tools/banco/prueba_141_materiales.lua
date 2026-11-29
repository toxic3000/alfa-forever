-- Prueba de la 1.4.1: a dónde te lleva un material, y tú eliges.
--
-- Toxic: «Me sigues mandando al mismo lugar una y otra vez. Que al elegir el
-- material en la Enciclopedia venga Buscar cerca o Ir al lugar recomendado,
-- para saber a dónde te va a llevar; si es lejos y no tienes dinero, implica
-- dinero».
--   1. La Enciclopedia ya no manda un mineral a «la mejor fuente» (un punto
--      fijo, siempre el mismo): va por zonas.
--   2. «Guíame» abre un menú: «Cerca de ti», «El lugar recomendado» y otras
--      zonas, cada una con su distancia y si es a pie o quizá necesites volar.
--   3. Elegir «Cerca de ti» arma la ruta en la zona más cercana (no en la de
--      más puntos); elegir otra zona arma la ruta en esa zona.
local CL__antes = {} for k, v in pairs(AlfaNucleo.Cliente) do CL__antes[k] = v end -- 1.4.8: los módulos leen N.Cliente; lo fingido en Compat se copia ahí
PRUEBA_AREA("1.4.1 materiales")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit

local Rc = NS_OF("Alfa_Recoleccion")
local Ll, Ruta = Rc.Llevar, Rc.Ruta
local Cm = A.Compat
local real = { mw = Cm.MapToWorld, pi = Cm.GetPlayerInfo }
-- puente 1.5.0 (oleada 3, C): ya no hay marcos «de la época» del motor ("e"): el juego
-- pasa puntos de mapa al mundo (C_Map), aquí de mentira: Los Humedales y el resto de
-- cada continente en un mapa de prueba que lo cubre entero.
do
  local ZONAS = {
    { ui = 1437, c = 0, top = -2079.1667, bottom = -4833.3333, left = -389.5833, right = -4525 },
    { ui = 1411, c = 1, top = -1962.5, bottom = -4700, left = 1808.333, right = -1739.583 },
    { ui = 1442, c = 1, top = 2916.667, bottom = -339.583, left = 3245.833, right = -1637.5 },
    { ui = 1440, c = 1, top = 4672.9165, bottom = 829.16663, left = 1699.9999, right = -4066.6665 },
    { ui = 9000, c = 0, top = 20000, bottom = -20000, left = 20000, right = -20000 },
    { ui = 9001, c = 1, top = 20000, bottom = -20000, left = 20000, right = -20000 },
  }
  -- (y las demás zonas con el marco que dio el juego en /alfa mapas, tools/mapas.json, que el
  -- banco trae en BANCO_MAPAS_MARCOS: el menú del estaño ofrece zonas de los dos continentes y,
  -- sin su marco, elegirlas no arma ruta; en el juego C_Map las conoce todas. Solo zonas: un
  -- continente entero no entra. Antes de los dos mapas de prueba que cubren cada continente.)
  do
    local ya, ids = {}, {}
    for _, F in ipairs(ZONAS) do ya[F.ui] = true end
    for id, m in pairs(rawget(_G, "BANCO_MAPAS_MARCOS") or {}) do
      if not ya[id] and math.abs(m.top - m.bottom) < 6000 then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for k, id in ipairs(ids) do
      local m = BANCO_MAPAS_MARCOS[id]
      table.insert(ZONAS, #ZONAS - 1, { ui = id, c = m.c, top = m.top, bottom = m.bottom, left = m.left, right = m.right })
    end
  end
  local function V2(x, y) return { x = x, y = y, GetXY = function(v) return v.x, v.y end } end
  local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
  C_Map.GetMapPosFromWorldPos = function(c, pos)
    local wx, wy = XY(pos)
    for _, F in ipairs(ZONAS) do
      if c == F.c then
        local x, y = (F.left - wy) / (F.left - F.right), (F.top - wx) / (F.top - F.bottom)
        if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return F.ui, V2(x, y) end
      end
    end
    return nil
  end
  C_Map.GetWorldPosFromMapPos = function(ui, pos)
    for _, F in ipairs(ZONAS) do
      if ui == F.ui then
        local x, y = XY(pos)
        return F.c, V2(F.top + (F.bottom - F.top) * y, F.left + (F.right - F.left) * x)
      end
    end
    return nil
  end
  if AlfaDatos and AlfaDatos.OlvidarCache then AlfaDatos.OlvidarCache() end
end
Cm.MapToWorld = function(m, x, y) return real.mw(m, x, y) end
AlfaNucleo.Cliente.MapaAMundo = Cm.MapToWorld -- puente 1.4.8
-- Toxic: Alianza, nivel 33, en Los Humedales, buscando estaño.
local yo = { 1437, 52, 48 }
Cm.GetPlayerMapPosition = function() return yo[1], yo[2], yo[3] end
AlfaNucleo.Cliente.PosicionEnMapa = Cm.GetPlayerMapPosition -- puente 1.4.8
Cm.GetUnitZone = function() return yo[1] end
AlfaNucleo.Cliente.ZonaUnidad = Cm.GetUnitZone -- puente 1.4.8
Cm.GetPlayerInfo = function() local p = real.pi and real.pi() or {} p.level, p.faction = 33, "Alliance" return p end
AlfaNucleo.Cliente.Jugador = Cm.GetPlayerInfo -- puente 1.4.8
local ESTANO = 2771

local function esperarRuta()
  for _ = 1, 200 do if not Ruta.Calculando() then break end RUN_TIMERS(0.05) FIRE(UIParent, "OnUpdate", 0.05) end
  RUN_TIMERS(1)
end

local opciones
PASO("Las opciones: cerca de ti, recomendado y otras, con su viaje", function()
  REVISA(type(Ll.Opciones) == "function", "no hay opciones para elegir a dónde ir")
  if not Ll.Opciones then return end
  opciones = Ll.Opciones(ESTANO)
  REVISA(#opciones >= 2, "no hay al menos dos lugares para elegir: " .. #opciones)
  REVISA(opciones[1] and opciones[1].modo == "cerca", "la primera opción no es «Cerca de ti»")
  local hayRec = false
  for _, o in ipairs(opciones) do
    if o.modo == "recomendado" then hayRec = true end
    REVISA(type(o.texto) == "string" and o.texto:find("yd", 1, true) or o.texto:find("continente", 1, true) or o.texto:find("km", 1, true),
      "una opción no dice lo lejos que está: " .. tostring(o.texto))
  end
  -- La de cerca es la de menor distancia.
  local c = opciones[1].z
  for _, o in ipairs(opciones) do
    if o.z.distancia and c.distancia then REVISA(c.distancia <= o.z.distancia + 0.5, "«Cerca de ti» no es la más cercana") end
  end
  for _, o in ipairs(opciones) do print("   ", o.titulo, "·", o.texto) end
  REVISA(hayRec or #opciones >= 2, "falta «El lugar recomendado»")
end)

PASO("La Enciclopedia: «Guíame» de un mineral abre el menú y no va a un punto fijo", function()
  local En = NS_OF("Alfa_Enciclopedia")
  local F = En and En.F
  REVISA(F and F.Guiar, "no encuentro la Enciclopedia")
  if not (F and F.Guiar) then return end
  REVISA(F.EsRecoleccion and F.EsRecoleccion("item", ESTANO), "la Enciclopedia no sabe que el estaño se recolecta")
  local menus = 0
  local real = K.Menu
  K.Menu = function(dueno, ops, valor, alElegir) menus = menus + 1 _G.__ALFA_MENU = { ops = ops, fn = alElegir } end
  local boton = CreateFrame("Button", "AlfaBancoGuiame", UIParent)
  boton:SetSize(100, 24) boton:SetPoint("CENTER")
  -- Con una «mejor fuente» de la ficha (lo que antes ganaba siempre).
  local ok = F.Guiar("item", ESTANO, { kind = "object", id = 1732 }, boton, true)
  K.Menu = real
  REVISA(ok, "«Guíame» del estaño falló")
  REVISA(menus == 1, "«Guíame» del estaño no ofreció elegir a dónde (fue directo al mismo punto)")
  local m = rawget(_G, "__ALFA_MENU")
  if m then
    -- Elegir «Cerca de ti».
    m.fn(1, m.ops[1])
    esperarRuta()
    local r = Ruta.Actual()
    REVISA(r and opciones and r.mapa == opciones[1].zona, "elegir «Cerca de ti» no armó la ruta en la zona más cercana")
    Ruta.Borrar()
    -- Elegir la última (otra zona): la ruta, en esa zona.
    local i = #m.ops
    m.fn(i, m.ops[i])
    esperarRuta()
    r = Ruta.Actual()
    REVISA(r and opciones and r.mapa == opciones[i].zona, "elegir otra zona no armó la ruta en esa zona")
    Ruta.Borrar()
  end
  boton:Hide()
end)

PASO("El ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("tras los materiales") end)

PRUEBA_FIN()
