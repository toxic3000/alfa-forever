-- Prueba de la 1.9.1 (arreglos): fallas sueltas que halló la revisión por huecos.
--   Lya: «/alfa lya dia» sale en su globo como «semana». Marcadores: el que espera salir de la instancia se reintenta y no se
--   va al grupo siguiente. Recolección: el instructor pedido en pelea. Mazmorras: «Lo que me sirve» mientras carga.
--   Paisaje: elegir otro valor después de «Deshacer» en combate. Bolsas: «1 libre».
PRUEBA_AREA("1.9.1 arreglos sueltos")
do local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close() end
JUGADOR({ clase = "WARRIOR", nivel = 20, bando = "Alianza" })
-- Paisaje: las variables del juego.
local cv, FABRICA = {}, { farclip = "1000", shadowMode = "1", volumeFog = "1", volumeFogLevel = "1", groundEffectDensity = "48", waterDetail = "1" }
for k, v in pairs(FABRICA) do cv[k] = v end
C_CVar = C_CVar or {}
local get0, set0, def0, info0 = C_CVar.GetCVar, C_CVar.SetCVar, C_CVar.GetCVarDefault, C_CVar.GetCVarInfo
C_CVar.GetCVar = function(k) if cv[k] then return cv[k] end return get0 and get0(k) end
C_CVar.GetCVarDefault = function(k) if FABRICA[k] then return FABRICA[k] end return def0 and def0(k) end
C_CVar.GetCVarInfo = function(k) if cv[k] then return cv[k], FABRICA[k], false, false, false, false, false end return info0 and info0(k) end
C_CVar.SetCVar = function(k, v) if cv[k] then cv[k] = tostring(v) return true end return set0 and set0(k, v) end
GetCVar = C_CVar.GetCVar
-- Los objetos: hasta que «listo», el juego solo sabe si son equipo.
local listo = false
C_Item.GetItemInfo = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  if not (id and listo) then return nil end
  local malla = id % 2 == 0
  return "Pieza " .. id, "|cff1eff00|Hitem:" .. id .. "|h[Pieza " .. id .. "]|h|r", 2, 20, 15, "Armadura", "x", 1, "INVTYPE_CHEST", 134400, 100, 4, malla and 3 or 1
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(id) return tonumber(id) or 1, "Armadura", "x", "INVTYPE_CHEST", 134400, 4, 3 end
C_Item.GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 5 } end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local dicho = {}
local imprimir = N.Imprimir
N.Imprimir = function(t, ...) dicho[#dicho + 1] = tostring(t) return imprimir(t, ...) end
local function dijo(t) local n = 0 for _, x in ipairs(dicho) do if x:find(t, 1, true) then n = n + 1 end end return n end

PASO("Lya: «dia» sale en su globo con los ajustes de fábrica, y recién hablado", function()
  local Ly = NS_OF("Alfa_Lya")
  local Ce, UI = Ly.Cerebro, Ly.UI
  Ce.EmpezoSesion(-1e6)
  REVISA(Ce.Activa(), "Lya no está activa")
  for _, modo in ipairs({ "importantes", "llamada", "muchos" }) do
    N.Set("lya", "frecuencia", modo)
    for _, espera in ipairs({ 1200, 5 }) do
      UI.Callar() TIEMPO(espera)
      dicho = {}
      local antes = Ce.historial[1]
      SlashCmdList.ALFA("lya dia") TIEMPO_CORTO(0.5)
      REVISA(Ce.historial[1] ~= antes and dijo("Hoy") == 0, ("«%s» tras %d s: se fue al chat"):format(modo, espera))
    end
  end
  UI.Callar()
end)

local Mk = NS_OF("Alfa_Mundo").Marcadores
local grupo, dentro, resp, env = true, true, {}, 0
local m = Mk.Crear({ mapa = 1411, x = 50, y = 50, nombre = "Cueva" })
local function conGrupo(fn)
  local errores = {}
  CON(_G, { IsInGroup = function() return grupo end, IsInRaid = function() return false end }, function()
  CON(UIErrorsFrame, { AddMessage = function(_, t) errores[#errores + 1] = tostring(t) end }, function()
  CON(N.Cliente, { EnInstancia = function() return dentro end }, function()
  CON(C_ChatInfo, { SendAddonMessage = function(_, t) if not tostring(t):find("Cueva", 1, true) then return 0 end env = env + 1 return table.remove(resp, 1) or 0 end }, function() fn(errores) end)
  end) end) end)
end
PASO("marcador en espera: si el juego frena al salir, segundo intento; si tampoco, lo dice", function()
  conGrupo(function(errores)
    dentro, env, resp, dicho = true, 0, { 3 }, {}
    Mk.Compartir(m.id)
    REVISA(env == 0 and dijo("al salir de la instancia") == 1, "dentro no quedó en espera")
    dentro = false
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA") TIEMPO(5)
    REVISA(env == 2 and dijo("Compartiste Cueva") == 1, ("freno una vez: %d envíos, %d avisos"):format(env, dijo("Compartiste Cueva")))
    dentro, env, resp, dicho = true, 0, { 3, 3 }, {}
    Mk.Compartir(m.id)
    dentro = false
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA") TIEMPO(5)
    local avisos = 0
    for _, l in ipairs({ errores, dicho }) do for _, t in ipairs(l) do if t:find("no dejó compartir", 1, true) then avisos = avisos + 1 end end end
    REVISA(env == 2 and avisos >= 1 and dijo("Compartiste Cueva") == 0, ("freno dos veces: %d envíos, %d avisos"):format(env, avisos))
  end)
end)
PASO("marcador en espera: sin grupo se olvida; no se va al grupo siguiente", function()
  conGrupo(function()
    grupo, dentro, env, resp = true, true, 0, {}
    Mk.Compartir(m.id)
    grupo = false FIRE_EVENT("GROUP_ROSTER_UPDATE")
    dentro = false FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) TIEMPO(3)
    grupo = true FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("ZONE_CHANGED_NEW_AREA") TIEMPO(3)
    REVISA(env == 0, "el grupo nuevo recibió un marcador que era para otro")
    -- Con el mismo grupo sí sale.
    dentro = true Mk.Compartir(m.id) FIRE_EVENT("GROUP_ROSTER_UPDATE")
    dentro = false FIRE_EVENT("ZONE_CHANGED_NEW_AREA") TIEMPO(3)
    REVISA(env == 1, "con el mismo grupo ya no sale: " .. env)
  end)
end)

PASO("instructor en pelea: lo dice y te lleva al terminar", function()
  AlfaDatos.Cargar()
  local Re = NS_OF("Alfa_Recoleccion")
  local R, Cl = Re.R, N.Cliente
  local function meta() local d = N.Viaje.DestinoActual() return d and d.label or "" end
  CON(Cl, { Jugador = function() return { level = 5, faction = "Horde" } end, PosicionJugador = function() return Cl.MapaAMundo(1454, 50, 70) end }, function()
  CON(R, { PosicionJugador = function() return 1454, .5, .7, Cl.MapaAMundo(1454, 50, 70) end, LeerOficio = function() return nil end, Habilidad = function() return nil end,
    HabilidadesListas = function() return true end, EnInstancia = function() return false end }, function()
    N.Set(R.ID, "rutaTipo", "auto")
    local d = Re.Pagina.Tarjeta()
    for _, c in ipairs({ { d.accion.alClic, "Minería" }, { d.secundaria.alClic, "Herboristería" }, { Re.IrInstructorDesuello, "Desuello" } }) do
      dicho = {}
      SERIE.Combate(true)
      c[1]()
      REVISA(dijo("Te llevo en cuanto termine la pelea.") == 1 and dijo("guardia") == 0, c[2] .. " en pelea: " .. tostring(dicho[1]))
      REVISA(not meta():find(c[2], 1, true), c[2] .. ": puso la flecha en pelea")
      SERIE.Combate(false) TIEMPO(2)
      REVISA(meta():find(c[2], 1, true), c[2] .. ": al terminar no te lleva: " .. meta())
    end
  end) end)
end)

local Mz = NS_OF("Alfa_Mazmorras")
local V, D = Mz.V, Mz.D
local function botin()
  local n, textos = 0, ""
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() then
      if rawget(f, "alfaDatos") and rawget(f, "Chance") and rawget(f, "Marca") then n = n + 1 end
      if rawget(f, "alfaVacio") then textos = textos .. "|" .. tostring(f.Titulo:GetText()) end
    end
  end
  return n, textos
end
PASO("botín: mientras carga no dice que nada te sirve; al llegar, enseña lo tuyo", function()
  N.Set(D.ID, "historia", false) N.Set(D.ID, "meSirve", true)
  V.AbrirMazmorra("deadmines", "botin") TIEMPO(2)
  local n, t = botin()
  REVISA(n == 0 and t:find("Cargando", 1, true) and not t:find("Nada de esto", 1, true), "sin datos: " .. n .. " " .. t)
  listo = true
  for _, jf in ipairs(D.Jefes("deadmines")) do for _, o in ipairs((D.BotinDe("deadmines", jf))) do FIRE_EVENT("GET_ITEM_INFO_RECEIVED", o.id, true) end end
  TIEMPO(2)
  n, t = botin()
  REVISA(n > 0 and not t:find("Cargando", 1, true), "con datos: " .. n .. " " .. t)
end)
PASO("botín: si el juego nunca contesta, «Cargando…» no se queda", function()
  listo = false
  -- otra mazmorra: lo de la primera ya está guardado
  V.AbrirMazmorra("gnomeregan", "botin") TIEMPO(2)
  local _, t = botin()
  REVISA(t:find("Cargando", 1, true), "sin datos: " .. t)
  TIEMPO(15)
  _, t = botin()
  REVISA(t:find("Nada de esto", 1, true) and not t:find("Cargando", 1, true), "a los 15 s: " .. t)
  listo = true
end)

PASO("paisaje: lo que eliges después de «Deshacer» en combate queda elegido", function()
  local M = NS_OF("Alfa_Vista")
  REVISA(M.AplicarPreset("ultra"), "no aplicó el preajuste") TIEMPO(1)
  SERIE.Combate(true)
  M.Deshacer()
  M.Pedir("shadowMode", 2)
  SERIE.Combate(false) TIEMPO(1)
  REVISA(cv.shadowMode == "2" and M.Elegida("shadowMode"), "quedó en " .. cv.shadowMode .. " y elegida " .. tostring(M.Elegida("shadowMode")))
  -- «Por defecto» después de Deshacer: ya no es elegida.
  M.AplicarPreset("ultra") TIEMPO(1)
  SERIE.Combate(true)
  M.Deshacer()
  M.Restablecer("shadowMode")
  SERIE.Combate(false) TIEMPO(1)
  REVISA(cv.shadowMode == "1" and not M.Elegida("shadowMode"), "Por defecto: quedó en " .. cv.shadowMode .. " y elegida " .. tostring(M.Elegida("shadowMode")))
  -- Deshacer solo, como siempre.
  M.AplicarPreset("ultra") TIEMPO(1)
  SERIE.Combate(true) M.Deshacer() SERIE.Combate(false) TIEMPO(1)
  REVISA(cv.shadowMode == "1" and not M.Elegida("shadowMode"), "Deshacer solo dejó elegida la del preajuste")
end)

PASO("paisaje: «Deshacer» y otro preajuste en el mismo combate no deja elegido lo del primero", function()
  local M = NS_OF("Alfa_Vista")
  M.AplicarPreset("ultra") TIEMPO(1)
  SERIE.Combate(true) M.Deshacer() M.AplicarPreset("ultra") SERIE.Combate(false) TIEMPO(1)
  M.Deshacer() TIEMPO(1)
  REVISA(cv.shadowMode == "1" and not M.Elegida("shadowMode"), "quedó en " .. cv.shadowMode .. " y elegida " .. tostring(M.Elegida("shadowMode")))
end)

PASO("bolsas llenas en compacto: «1 libre», y con más, «N libres»", function()
  local cont = { n = 16 }
  for s = 1, 15 do cont[s] = { itemID = 4864 + s, stackCount = 1, quality = s < 4 and 0 or 1, hyperlink = "|cffffffff|Hitem:" .. (4864 + s) .. "|h[Garra rota]|h|r", isLocked = false, iconFileID = 134400 } end
  local CC = C_Container
  CON(C_Item, { GetItemInfo = function(x)
    local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
    if id then return "Garra rota", "|cffffffff|Hitem:" .. id .. "|h[Garra rota]|h|r", id < 4868 and 0 or 1, 5, 1, "Tipo", "Sub", 5, "", 134400, 5, 15, 0 end
  end }, function()
  CON(CC, {
    GetContainerNumSlots = function(b) return b == 0 and cont.n or 0 end,
    GetContainerNumFreeSlots = function(b) local n = 0 if b == 0 then for s = 1, cont.n do if not cont[s] then n = n + 1 end end end return n, 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and cont[s] or nil end,
    GetContainerItemLink = function(b, s) return b == 0 and cont[s] and cont[s].hyperlink or nil end,
    GetContainerItemID = function(b, s) return b == 0 and cont[s] and cont[s].itemID or nil end,
    GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
    GetContainerItemCooldown = function() return 0, 0, 0 end,
  }, function()
    local B = NS_OF("Alfa_Bolsas")
    local function titulo()
      FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") TIEMPO(2)
      return tostring(B.Ventana.Ventana("bolsas").Consejo.Titulo:GetText())
    end
    B.Ventana.MostrarBolsas(true) TIEMPO(2)
    local t = titulo()
    REVISA(t:find("1 libre ", 1, true) and not t:find("1 libres", 1, true), "con una: " .. t)
    cont[15] = nil
    t = titulo()
    REVISA(t:find("2 libres", 1, true), "con dos: " .. t)
  end) end)
end)
PRUEBA_FIN()
