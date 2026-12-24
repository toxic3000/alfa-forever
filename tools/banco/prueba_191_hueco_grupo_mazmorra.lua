-- Prueba de la 1.9.1 (huecos): la ficha de una mazmorra por sus pestañas, con clics.
--   Botín: un objeto por celda con su nombre, su % y su marca (ya lo tienes, mejora); «Lo que me sirve» y «Todo»; lo poco probable.
--   Misiones: las hechas se abren y se cierran con su enlace. Consejos: su botón abre los ajustes. Requisitos: «Guíame».
PRUEBA_AREA("1.9.1 hueco: ficha de la mazmorra")
JUGADOR({ clase = "WARRIOR", nivel = 20, bando = "Alianza" })
-- El juego ya trae cada objeto: los pares, un peto de malla (lo de un guerrero antes del 40); los nones, uno de tela.
C_Item.GetItemInfo = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  if not id then return nil end
  local malla = id % 2 == 0
  return "Pieza " .. id, "|cff1eff00|Hitem:" .. id .. "|h[Pieza " .. id .. "]|h|r", 2, 20, 15, "Armadura", malla and "Malla" or "Tela", 1,
    "INVTYPE_CHEST", 134400, 100, 4, malla and 3 or 1
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 5 } end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local V, D = Mz.V, Mz.D
local KEY = "deadmines"
N.Set(D.ID, "historia", false)
N.Set(D.ID, "meSirve", false)

local function texto(f) return f and f.Texto and f.Texto.GetText and f.Texto:GetText() end
local function boton(que)
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.GetScript and f:GetScript("OnClick") then
      local t = texto(f)
      if type(t) == "string" and t:find(que, 1, true) then return f end
    end
  end
end
local function clic(que)
  local b = boton(que)
  REVISA(b, "no se ve el botón «" .. que .. "»")
  if b then b:Click() TIEMPO(2) end
  return b
end
local function celdas()
  local l = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "alfaDatos") and rawget(f, "Chance") and rawget(f, "Marca") and f:IsVisible() then l[#l + 1] = f end
  end
  return l
end
local function abrir(p) V.AbrirMazmorra(KEY, p) TIEMPO(3) end

PASO("Botín: cada objeto en su celda, con su nombre y su probabilidad", function()
  abrir("botin")
  local esperados = 0
  for _, jf in ipairs(D.Jefes(KEY)) do esperados = esperados + #(D.BotinDe(KEY, jf)) end
  local l = celdas()
  print("KPI celdas: " .. #l .. " de " .. esperados)
  REVISA(esperados > 5 and #l == esperados, "se ven " .. #l .. " objetos de " .. esperados)
  for _, c in ipairs(l) do
    local o = c.alfaDatos
    REVISA(c.Nombre:GetText() == o.nombre and o.nombre ~= "?", "la celda de " .. o.id .. " no dice su nombre")
    local p = c.Chance:GetText() or ""
    if type(o.chance) == "number" then
      REVISA(p == (o.chance < 1 and "<1 %" or string.format("%d %%", math.floor(o.chance + 0.5))), "el % de " .. o.id .. ": " .. p)
    end
    REVISA(c.Nombre:GetWidth() > 0 and c.Icono:GetRight() <= c.Nombre:GetLeft() and c.Nombre:GetRight() <= c:GetRight(), "el nombre de " .. o.id .. " se encima o se sale")
  end
end)

PASO("Botín: «Lo que me sirve» deja solo lo de tu clase y «Todo» lo devuelve", function()
  local antes = #celdas()
  clic("Lo que me sirve")
  local l = celdas()
  print("KPI sirve a un guerrero: " .. #l .. " de " .. antes)
  REVISA(#l > 0 and #l < antes, "el filtro no quitó nada: " .. #l .. " de " .. antes)
  for _, c in ipairs(l) do REVISA(c.alfaDatos.id % 2 == 0, "quedó tela para un guerrero: " .. tostring(c.alfaDatos.nombre)) end
  clic("Todo")
  REVISA(#celdas() == antes, "«Todo» no los devolvió")
end)

PASO("Botín: lo que ya tienes lleva su marca; lo demás no la hereda", function()
  local id = celdas()[1].alfaDatos.id
  CON(D, { Obtenido = function(e) return e.id == id end, Mejora = function() return false end }, function()
    V.Refrescar() TIEMPO(2)
    for _, c in ipairs(celdas()) do
      REVISA(c.Marca:IsShown() == (c.alfaDatos.id == id), "marca equivocada en " .. tostring(c.alfaDatos.nombre))
    end
  end)
  CON(D, { Obtenido = function() return false end, Mejora = function(x) if x == id then return false, nil, 24 end return false end }, function()
    V.Refrescar() TIEMPO(2)
    local o = celdas()[1].alfaDatos
    REVISA(o.marca == "luego" and o.marcaTexto == "Desde nivel 24", "no dice desde qué nivel será mejora: " .. tostring(o.marcaTexto))
  end)
end)

PASO("Botín: «Poco probable» abre y «Ocultar» cierra", function()
  V.Refrescar() TIEMPO(2)
  local antes = #celdas()
  local b = boton("Poco probable (")
  print("KPI poco probable: " .. tostring(texto(b)))
  if not REVISA(b, "no sale lo poco probable") then return end
  local n = tonumber(texto(b):match("%((%d+)%)"))
  b:Click() TIEMPO(2)
  REVISA(#celdas() == antes + n, "abrió " .. (#celdas() - antes) .. " y decía " .. n)
  clic("Ocultar lo poco probable")
  REVISA(#celdas() == antes, "no se cerró")
end)

PASO("Misiones: la hecha va en «Hechas», cerrada, y «Ver» la abre", function()
  local P = Mz.P or Mz.Plan
  local e = P.Estado(KEY)
  print("KPI misiones: " .. #e.lista)
  local hecha = e.lista[1].q
  local base = C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == hecha.id or base(q) end
  FIRE_EVENT("QUEST_TURNED_IN", hecha.id, 0, 0)
  TIEMPO(2)
  abrir("misiones")
  local function seVe(t)
    for _, f in ipairs(ALL_FRAMES()) do
      if f:IsVisible() and rawget(f, "Titulo") and f.Titulo.GetText and f.Titulo:GetText() == t then return true end
    end
    return false
  end
  local otra
  for _, f in ipairs(P.Estado(KEY).lista) do if f.grupo ~= "hechas" then otra = otra or f.q.title end end
  REVISA(otra and seVe(otra), "no se ve la que falta: " .. tostring(otra))
  REVISA(not seVe(hecha.title), "la hecha sale sin pedirla")
  clic("Ver")
  REVISA(seVe(hecha.title), "«Ver» no abrió las hechas: " .. tostring(hecha.title))
  clic("Ocultar")
  REVISA(not seVe(hecha.title), "«Ocultar» no las cerró")
  C_QuestLog.IsQuestFlaggedCompleted = base
end)

PASO("Consejos: su botón abre los ajustes de Mazmorras", function()
  abrir("consejos")
  REVISA(V.estado.pestana == "consejos", "no abrió Consejos: " .. tostring(V.estado.pestana))
  local pidio
  local emitir = N.Emitir
  CON(N, { Emitir = function(ev, a, ...) if ev == "SHOW_OPTIONS" then pidio = a end return emitir(ev, a, ...) end }, function()
    clic("Ajustar los avisos")
  end)
  REVISA(pidio == "dungeons", "«Ajustar los avisos» no abrió los ajustes: " .. tostring(pidio))
end)

PASO("Requisitos: «Guíame» lleva a la misión de tu facción; en pelea espera; con el objeto, ya lo tienes", function()
  KEY = "onyxias-lair"
  abrir("resumen")
  local guio, pelea, tengo = nil, false, false
  local R = rawget(_G, "AlfaRuta") or {}
  local cuenta = C_Item.GetItemCount
  CON(R, { Desbloquear = function(q) guio = q return true end }, function()
    CON(_G, { AlfaRuta = R, InCombatLockdown = function() return pelea end }, function()
      clic("Guíame")
      REVISA(guio == 6502, "guió a otra misión: " .. tostring(guio))
      guio = nil
      abrir("resumen")
      pelea = true
      clic("Guíame")
      REVISA(guio == nil, "quiso armar la guía en plena pelea")
      pelea = false
      FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(2)
      REVISA(guio == 6502, "al terminar la pelea no la armó")
      C_Item.GetItemCount = function(id, ...) if id == 16309 then return 1 end return cuenta(id, ...) end
      abrir("resumen") V.Refrescar() TIEMPO(2)
      REVISA(not boton("Guíame"), "con el amuleto en la bolsa todavía ofrece guiarte")
      C_Item.GetItemCount = cuenta
    end)
  end)
end)
PRUEBA_FIN()
