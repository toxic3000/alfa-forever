-- banco: BANCO_FIEL=1
-- Capturas de la 1.5.9 (equipo menu): la ventana de verdad, página por página (shot-159-menu-final-*.png).
--   BANCO_159_VER=inicio,rutas,oficios,buscar,menu,dia,...   solo esas ; BANCO_159_LETRA=1 letra grande ;
--   BANCO_159_CONTRASTE=1 alto contraste ; BANCO_159_URGE=1 lo urgente ; BANCO_159_ALTO=600 la ventana bajita ; BANCO_159_SUF=-x sufijo
local function ENV(n) local v = os and os.getenv and os.getenv(n) return v ~= nil and v ~= "" and v or nil end
PRUEBA_AREA("galeria 159 menu")
JUGADOR_TOXIC()
-- Un registro de misiones (tres listas), como el de la tarde del 05/12, en Menethil.
local LOG = { { 187, "La ofrenda de los tigres", true }, { 6612, "Carta para el cocinero", true }, { 79363, "Encargo de la posada", true },
  { 1199, "Veinticinco colmillos" }, { 1275, "Los restos del naufragio" }, { 303, "Los hijos del hierro" }, { 204, "Piratas en la costa" } }
local porId = {}
for i, q in ipairs(LOG) do porId[q[1]] = i end
local QL = C_QuestLog
local function listo(q) local i = porId[q] return i ~= nil and LOG[i][3] == true end
QL.IsOnQuest = function(q) return porId[q] ~= nil end
QL.ReadyForTurnIn = listo
QL.IsComplete = listo
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) if not porId[q] then return {} end return { { text = "Colmillos: " .. (listo(q) and "8/8" or "3/8"), type = "item", finished = listo(q), numFulfilled = listo(q) and 8 or 3, numRequired = 8 } } end
QL.GetNumQuestLogEntries = function() return #LOG, #LOG end
QL.GetLogIndexForQuestID = function(q) return porId[q] end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return porId[q] and LOG[porId[q]][2] or nil end
QL.GetQuestDifficultyLevel = function() return 35 end
if ENV("BANCO_159_MANUAL") then
  FIEL_NOMBRES = { [1686] = "Bigote erizado", [1687] = "Garra retráctil", [12202] = "Carne de tigre" }
  local titulo = QL.GetTitleForQuestID
  local MUESTRA = { "Cazadores en la espesura", "Provisiones para el campamento", "El rastro de la pantera", "Una carta para el puerto", "Los troles del río" }
  QL.GetTitleForQuestID = function(q) return titulo(q) or (tonumber(q) and MUESTRA[q % #MUESTRA + 1]) or nil end
end
QL.GetInfo = function(i) local q = LOG[i] return q and { questID = q[1], title = q[2], isHeader = false, isHidden = false, level = 35 } or nil end
QL.GetNextWaypoint = nil
if ENV("BANCO_159_SINLOG") then for q in pairs(porId) do porId[q] = nil end for i = #LOG, 1, -1 do LOG[i] = nil end end
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1434, 0.38, 0.12) -- Vega de Tuercespina
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
FIRE_EVENT("QUEST_LOG_UPDATE")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local marcoTareas
local function pensar()
  local Ru = NS_OF("Alfa_Rutas")
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marcoTareas then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marcoTareas = f break end
      end
    end
    if marcoTareas then FIRE(marcoTareas, "OnUpdate", 0.016) end
  end
  RUN_TIMERS(3)
end
SNAPSHOTS = {}
BANCO_LETRA = tonumber(ENV("BANCO_159_FACTOR") or 0.64)
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
UnitName = function() return "Toxic" end
GetRealZoneText = function() return "Vega de Tuercespina" end
-- BANCO_159_MANUAL=1: para el manual en PDF y CurseForge (Lobato, mazmorras y misiones con nombre; shot-159-manual-*.png).
local MANUAL = ENV("BANCO_159_MANUAL")
if MANUAL then
  UnitName = function(u) if u == "player" then return "Lobato" end return nil end
  local MAZ = { [189] = "Monasterio Escarlata", [90] = "Gnomeregan", [47] = "Horado Rajacieno", [129] = "Zahúrda Rajacieno", [36] = "Las Minas de la Muerte",
    [43] = "Cuevas de los Lamentos", [48] = "Cavernas de Brazanegra", [34] = "Las Mazmorras", [33] = "Castillo de Colmillo Oscuro", [389] = "Sima Ígnea", [70] = "Uldaman" }
  GetRealZoneText = function(id) return id and MAZ[id] or "Vega de Tuercespina" end
end
local Ini = NS_OF("Alfa_Inicio")
if Ini.Ficha then Ini.Ficha.Conocida = function() return true end end
local ver = ENV("BANCO_159_VER")
local function quiere(x) return not ver or (("," .. ver .. ","):find("," .. x .. ",", 1, true) ~= nil) end
local SUF = ENV("BANCO_159_SUF") or ""
if ENV("BANCO_159_LETRA") then N.PonerAjuste("nucleo.letraGrande", true) end
if ENV("BANCO_159_CONTRASTE") then N.PonerAjuste("nucleo.altoContraste", true) end
-- BANCO_159_URGE=1: el equipo gastado y las bolsas llenas (lo urgente de la portada).
if ENV("BANCO_159_URGE") then
  local st = NS_OF("Alfa_Inicio").Rec.Estado
  NS_OF("Alfa_Inicio").Rec.Estado = function()
    local e = st()
    e.equipo.pct, e.equipo.slot, e.equipo.gastadas = 8, 5, 3
    e.bolsas.libres, e.bolsas.total = 0, 16
    return e
  end
end

-- El motor de «¿Qué quieres hacer?» es del equipo hacer: si todavía no está, uno de muestra (solo para la captura).
if not rawget(AlfaRuta, "Hacer") then
  local el = { entregar = true, oro = true }
  AlfaRuta.Hacer = {
    Opciones = function()
      return {
        { clave = "entregar", icono = "ic-exito", tono = "exito", titulo = "Entregar lo listo", texto = "3 misiones, 2 zonas", puede = true },
        { clave = "cerca", icono = "ic-misiones", titulo = "Misiones cerca", texto = "10 de tu nivel aquí", puede = true },
        { clave = "oro", icono = "ic-oro", tono = "aviso", titulo = "Hacer oro", texto = "Panteras, a 8 min", puede = true },
        { clave = "mandados", icono = "ic-comercio", titulo = "Mandados", texto = "Vender y reparar", puede = false, porque = "Tu equipo y tus bolsas están bien" },
      }
    end,
    Elegida = function(c) return el[c] end,
    Elegir = function(c, si) el[c] = si or nil end,
    Resumen = function()
      if not next(el) then return nil end
      return { estado = "lista", titulo = "4 paradas, unos 40 min", texto = "Sales de aquí.", peligro = "Ojo: pasas junto a enemigos de nivel 41." }
    end,
    Empezar = function() return true end,
    Oro = function() return { titulo = "panteras y raptores", texto = "A 8 min de aquí, de tu nivel. Cálculo: unas 4 de oro por hora.", ir = function() end } end,
    Listas = function() return 3, 2, 15 end,
    Entregar = function() return true end,
  }
end

local function foto(nombre, marco)
  local entries, l, b, w, h = DUMP(marco)
  SNAPSHOTS[(MANUAL and "159-manual-" or "159-menu-final-") .. nombre .. SUF] = { entries = entries, l = l, b = b, w = w, h = h }
end
for _, clave in ipairs({ "inicio", "rutas", "planes", "mazmorras", "oficios", "recoleccion", "pesca", "comercio", "builds", "combate", "bolsas", "dia", "manada", "lya", "mundo", "bienvenida" }) do
  if quiere(clave) then
    N.Emitir("SHOW_OPTIONS", clave)
    if ENV("BANCO_159_ALTO") then N.Ventana.frame:SetHeight(tonumber(ENV("BANCO_159_ALTO"))) end
    RUN_TIMERS(3)
    if clave == "inicio" and not ENV("BANCO_159_LIMPIO") then AlfaRuta.Hacer.Elegir("entregar", true) AlfaRuta.Hacer.Elegir("oro", true) end
    if clave == "inicio" or clave == "rutas" or clave == "oficios" then pensar() end
    foto(clave, N.Ventana.frame)
  end
end
if quiere("buscar") then
  local O = N.Ventana
  N.Emitir("SHOW_OPTIONS", "inicio")
  for _, q in ipairs({ "entregar", "cocina", "candado", "oro", "mapa", "vender", "guia", "subir cocina", "quitar candado", "farmear" }) do
    O.SetQuery(q)
    RUN_TIMERS(3)
    local l = {}
    for _, c in ipairs(O.results and O.results.acciones or {}) do l[#l + 1] = type(c.label) == "function" and c.label() or c.label end
    print("BUSCAR " .. q .. ": " .. table.concat(l, " | ") .. "  (" .. tostring(O.results and O.results.count) .. " ajustes)")
    if q == "entregar" or q == "cocina" or q == "oro" then foto("buscar-" .. q:gsub(" ", "-"), O.frame) end
  end
  O.SetQuery("")
end
if quiere("rastreador") and MANUAL then
  N.Ventana.Cerrar()
  NS_OF("Alfa_Rutas").Rastreador.Mostrar()
  RUN_TIMERS(3)
  if _G.AlfaRastreador then foto("rastreador", _G.AlfaRastreador) end
end
if quiere("menu") then
  local O = N.Ventana
  O.Cerrar()
  local ancla = CreateFrame("Button", nil, UIParent)
  ancla:SetSize(32, 32)
  ancla:SetPoint("CENTER", UIParent, "CENTER", 300, 200)
  O.MenuAlfa(ancla)
  RUN_TIMERS(2)
  for _, x in ipairs(O.MenuItems()) do print("MENU " .. tostring(x.text)) end
  local m = K.PiezaMenu and K.PiezaMenu() or rawget(_G, "AlfaMenu") or rawget(_G, "AlfaKitMenu")
  if m then foto("menu", m) end
end
PRUEBA_FIN()
