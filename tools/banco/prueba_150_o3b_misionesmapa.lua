-- Prueba de la 1.5.0 (oleada 3, B7): tus misiones en el mapa y el minimapa, sin el motor.
--
-- Sin Polestar, las capas de misiones (objetivos, entregas y disponibles) y sus
-- 11 ajustes (qol.availableQuests ... qol.guideDim) se habían ido. Ahora las hace
-- Alfa_Mundo/MisionesMapa.lua con los datos de Alfa y tu registro. Se revisa:
-- los valores de fábrica de siempre, que nada salga apagado, los grupos de
-- puntos (mancha y marca, solo marcas, solo manchas), lo ya hecho no sale, la
-- entrega de lo terminado, las disponibles con la ventana de nivel y las
-- grises, el paso de la guía (resaltar y atenuar), el tamaño y que en combate
-- no se arme nada.
PRUEBA_AREA("1.5.0 misiones en el mapa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local MM = Mu and Mu.MisionesMapa
local Pn = N.Pines

PASO("existe la capa propia", function()
  REVISA(type(MM) == "table" and type(MM.Armar) == "function", "falta Alfa_Mundo/MisionesMapa.lua")
end)
if type(MM) ~= "table" then PRUEBA_FIN() return end

local FABRICA = {
  availableQuests = true, turnInMarkers = false, -- (1.7.9, mejora 40: prendida, como «Misiones por color») mapObjectives = false, minimapObjectives = false,
  lowLevelQuests = false, questLevelWindow = 5, objectiveSpots = "groups", objectiveAreaAlpha = 0.6,
  questMarkerSize = 1, guideHighlight = true, guideDim = false,
}
PASO("los 11 ajustes de siempre, con sus valores", function()
  for k, v in pairs(FABRICA) do
    REVISA(N.AjusteDeFabrica("qol." .. k) == v, "qol." .. k .. " de fábrica: " .. tostring(N.AjusteDeFabrica("qol." .. k)))
  end
end)

-- Un registro y unos datos de mentira. Durotar (1411): un cuadro de 2000 yd en el
-- continente 1 (x 0-100 -> wy, y 0-100 -> wx, 20 yd por punto).
local Cl = N.Cliente
local AD = AlfaDatos
local function pt(x, y, mapa) mapa = mapa or 1411 return { map = mapa, x = x, y = y, c = 1, wx = (50 - y) * 20, wy = (50 - x) * 20 } end
local LUGARES = {
  [6] = { pt(40, 40), pt(41, 40), pt(40, 41), pt(41, 41), pt(40.5, 40.5), pt(80, 20), pt(10, 90) }, -- kobolds: 5 juntos y 2 sueltos
  [7] = { pt(60, 60) },          -- quien recibe la 61
  [500] = { pt(30, 70) },        -- quien da misiones
  [501] = { pt(50, 50, 1412) },  -- quien da misiones en otra zona
}
local MISIONES = {
  [60] = { nivel = 8, objetivos = { 1, 6, 10 } },
  [61] = { nivel = 9, objetivos = { 1, 6, 4 }, fin = 7 },
  [62] = { nivel = 9, objetivos = { 1, 6, 4 } },
  [70] = { nivel = 10, min = 8, inicio = { 500 } },   -- sirve
  [71] = { nivel = 30, min = 25, inicio = { 500 } },  -- muy alta
  [72] = { nivel = 3, min = 1, inicio = { 500 } },    -- gris para nivel 10
  [73] = { nivel = 12, min = 10, inicio = { 501 } },  -- en la otra zona
}
local diario = {
  { q = 60, obj = { { text = "Kobold muerto: 3/10", type = "monster", finished = false, numFulfilled = 3, numRequired = 10 } } },
  { q = 61, lista = true, obj = { { text = "Kobold muerto: 4/4", type = "monster", finished = true, numFulfilled = 4, numRequired = 4 } } },
  { q = 62, obj = { { text = "Kobold muerto: 4/4", type = "monster", finished = true, numFulfilled = 4, numRequired = 4 } } },
}
local function de(q) for _, m in ipairs(diario) do if m.q == q then return m end end end
local CL = {
  MisionesDelDiario = function() local o = {} for _, m in ipairs(diario) do o[#o + 1] = m.q end return o end,
  ObjetivosMision = function(q) local m = de(q) return m and m.obj end,
  ListaParaEntregar = function(q) local m = de(q) return m and m.lista or false end,
  EnMision = function(q) return de(q) ~= nil end,
  MisionHecha = function() return false end,
  TituloMision = function(q) return "Misión " .. q end,
  ZonaUnidad = function() return 1411 end,
  PosicionJugador = function() return 1, 0, 0 end,
  Faccion = function() return "Horde" end,
  MapaAMundo = function(mapa, x, y) if mapa == 1411 then return 1, (50 - y) * 20, (50 - x) * 20 end return nil end,
}
local DATOS = {
  Listo = function() return true end,
  Cargar = function() return true end,
  Mision = function(q) return MISIONES[q] end,
  Lugares = function(ref) return LUGARES[ref] or {} end,
  Mundo = function(ref) local o = {} for _, p in ipairs(LUGARES[ref] or {}) do o[#o + 1] = { c = p.c, wx = p.wx, wy = p.wy } end return o end,
  Fuentes = function() return nil end,
  ConRol = function(rol) return rol == "da" and { 500, 501 } or {} end,
  DaMisiones = function(ref) if ref == 500 then return { 70, 71, 72 } elseif ref == 501 then return { 73 } end return {} end,
  PrepararIndices = function() return true end,
  Elegible = function(q) return MISIONES[q] ~= nil end,
  NivelGris = function(n) return n - 6 end,
  Lado = function() return nil end,
  Nombre = function(tipo, id) return tipo .. id end,
  -- 1.7.9 (40): las disponibles salen del índice de MisionesColor (recorre las misiones)
  Cada = function(tipo, fn) if tipo == "misiones" then for _, q in ipairs({ 60, 61, 62, 70, 71, 72, 73 }) do fn(q) end end end,
}
local Mc2 = NS_OF("Alfa_Mundo").MisionesColor

local AJ = {}
local function poner(t) for k, v in pairs(t) do N.PonerAjuste("qol." .. k, v) AJ[k] = true end end
local function capa(nombre) return (Pn.Lista and Pn.Lista(nombre)) or {} end
local function cuenta(l, fn) local n = 0 for _, p in ipairs(l) do if fn(p) then n = n + 1 end end return n end
local function esMancha(p) return type(p.icon) == "string" and p.icon:find("glow") ~= nil end
local function esMarca(p) return not esMancha(p) end

local function conJuego(fn)
  CON(Cl, CL, function()
    CON(AD, DATOS, function()
      CON(_G, { UnitLevel = function() return 10 end, InCombatLockdown = function() return false end }, function()
        MM._Olvidar()
        MM._Listo(true)
        if Mc2 then Mc2.Olvidar() end
        fn()
        if Mc2 then Mc2.Olvidar() end
      end)
    end)
  end)
end

PASO("todo apagado: ninguna capa", function()
  conJuego(function()
    poner({ availableQuests = false }) -- (1.7.9: de fábrica prendida)
    MM.Armar()
    REVISA(#capa("quests.objectives") == 0 and #capa("quests.turnin") == 0 and #capa("quests.available") == 0,
      "con todo apagado salen marcas de misiones")
  end)
end)

PASO("objetivos en grupos: una mancha con su marca y los sueltos aparte", function()
  conJuego(function()
    poner({ mapObjectives = true })
    MM.Armar()
    local l = capa("quests.objectives")
    REVISA(cuenta(l, esMancha) == 1, "manchas: " .. cuenta(l, esMancha) .. " (se esperaba 1)")
    REVISA(cuenta(l, esMarca) == 3, "marcas: " .. cuenta(l, esMarca) .. " (1 del grupo y 2 sueltas)")
    local m = l[1]
    REVISA(esMancha(m) and m.color and math.abs(m.color[4] - 0.35 * 0.6) < 0.01, "la mancha no lleva qol.objectiveAreaAlpha")
    -- la 61 ya está lista y la 62 tiene su objetivo hecho: no traen objetivos
    REVISA(MM.Estado().objetivos == 3, "objetivos armados: " .. MM.Estado().objetivos .. " (lo ya hecho sale)")
  end)
end)

PASO("solo marcas y solo manchas", function()
  conJuego(function()
    poner({ mapObjectives = true, objectiveSpots = "icons" })
    MM.Armar()
    local l = capa("quests.objectives")
    REVISA(cuenta(l, esMancha) == 0 and cuenta(l, esMarca) == 7, "«icons»: " .. cuenta(l, esMarca) .. " marcas, " .. cuenta(l, esMancha) .. " manchas")
    poner({ objectiveSpots = "areas" })
    MM.Armar()
    l = capa("quests.objectives")
    REVISA(cuenta(l, esMarca) == 0 and cuenta(l, esMancha) == 3, "«areas»: " .. cuenta(l, esMarca) .. " marcas, " .. cuenta(l, esMancha) .. " manchas")
    poner({ objectiveSpots = "groups" })
  end)
end)

PASO("la entrega de lo terminado, con su globo", function()
  conJuego(function()
    poner({ turnInMarkers = true })
    MM.Armar()
    local l = capa("quests.turnin")
    REVISA(#l == 1 and l[1].icon == "map:quest-turnin", "entregas: " .. #l)
    if l[1] then
      local lineas = {}
      local tip = { SetText = function(_, t) lineas[#lineas + 1] = t end, AddLine = function(_, t) lineas[#lineas + 1] = t end }
      l[1].tooltip(tip)
      REVISA(table.concat(lineas, "|"):find("Misión 61", 1, true) ~= nil, "el globo no nombra la misión a entregar")
    end
  end)
end)

PASO("disponibles: ventana de nivel y grises", function()
  conJuego(function()
    poner({ availableQuests = true })
    MM.Armar()
    RUN_TIMERS(5) -- (el índice de MisionesColor se arma por partes)
    MM.Armar()
    local l = capa("quests.available")
    REVISA(#l == 1 and l[1].icon == "map:quest-available", "disponibles en tu zona: " .. #l)
    local d = l[1] and table.concat((function() local t = {} l[1].tooltip({ SetText = function() end, AddLine = function(_, x) t[#t + 1] = x end }) return t end)(), "|") or ""
    REVISA(d:find("Misión 70", 1, true) and not d:find("Misión 71", 1, true) and not d:find("Misión 72", 1, true),
      "la lista no respeta la ventana de nivel o las grises: " .. d)
    poner({ lowLevelQuests = true })
    MM.Armar()
    l = capa("quests.available")
    d = l[1] and table.concat((function() local t = {} l[1].tooltip({ SetText = function() end, AddLine = function(_, x) t[#t + 1] = x end }) return t end)(), "|") or ""
    REVISA(d:find("Misión 72", 1, true) ~= nil, "con qol.lowLevelQuests no salen las grises")
    poner({ questLevelWindow = 25 })
    MM.Armar()
    l = capa("quests.available")
    d = l[1] and table.concat((function() local t = {} l[1].tooltip({ SetText = function() end, AddLine = function(_, x) t[#t + 1] = x end }) return t end)(), "|") or ""
    REVISA(d:find("Misión 71", 1, true) ~= nil, "una ventana de 25 niveles no deja ver la de nivel 30")
    REVISA(MM.Estado().disponibles[1412] == nil, "buscó disponibles de una zona que no es la tuya ni la que miras")
  end)
end)

PASO("el paso de la guía: resaltar y atenuar; el tamaño", function()
  conJuego(function()
    poner({ mapObjectives = true, objectiveSpots = "icons", questMarkerSize = 1, guideHighlight = true, guideDim = false })
    diario[3] = { q = 63, obj = { { text = "Kobold muerto: 0/2", type = "monster", finished = false, numFulfilled = 0, numRequired = 2 } } }
    MISIONES[63] = { nivel = 9, objetivos = { 1, 6, 2 } }
    CON(N.Guia, { PasoVivo = function() return 1, { objetivos = { { mision = 60 } } } end }, function()
      MM.Armar()
      local l = capa("quests.objectives")
      local foco = cuenta(l, function(p) return p.state == "focus" and p.ring ~= nil end)
      REVISA(foco == 7, "marcas resaltadas de la misión del paso: " .. foco)
      REVISA(cuenta(l, function(p) return p.state == "dim" end) == 0, "sin qol.guideDim, se atenúa")
      poner({ guideDim = true })
      l = capa("quests.objectives")
      REVISA(cuenta(l, function(p) return p.state == "dim" and p.color[4] < 1 end) == 7, "con qol.guideDim, lo de otras misiones no se atenúa")
      poner({ guideHighlight = false })
      l = capa("quests.objectives")
      REVISA(cuenta(l, function(p) return p.state ~= nil end) == 0, "sin qol.guideHighlight sigue el resalte")
      poner({ questMarkerSize = 1.5 })
      l = capa("quests.objectives")
      REVISA(l[1] and math.abs(l[1].size - 24) < 0.01, "qol.questMarkerSize no cambia el tamaño: " .. tostring(l[1] and l[1].size))
    end)
    diario[3] = { q = 62, obj = { { text = "Kobold muerto: 4/4", type = "monster", finished = true, numFulfilled = 4, numRequired = 4 } } }
  end)
end)

PASO("en combate no se arma nada", function()
  conJuego(function()
    poner({ mapObjectives = true, questMarkerSize = 1, guideDim = false, guideHighlight = true })
    MM._Olvidar()
    CON(_G, { InCombatLockdown = function() return true end }, function()
      MM.Armar()
      REVISA(MM.Estado().objetivos == 0, "se armó en combate")
    end)
  end)
end)

for k in pairs(AJ) do N.PonerAjuste("qol." .. k, FABRICA[k]) end
MM._Olvidar()
PRUEBA_FIN()
