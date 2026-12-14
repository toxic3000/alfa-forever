-- Prueba de la 1.7.8 (mejora 29): los lectores de globos de los módulos, con el globo en secreto.
--
-- Dentro de una mazmorra de Forever el juego da en secreto las líneas del globo (C_TooltipInfo:
-- leftText, rightText). El error real salió de un lector así (DatosPropios.lua:3646). En el banco
-- C_TooltipInfo no existía (api.lua: nil), así que estos lectores nunca corrieron:
--   Bolsas/BolsaNueva.lua (GetBagItem: «N casillas»), Combate/MarcaMision.lua (GetUnit: objetivos de
--   misión), Pesca/Equipo.lua (GetBagItem, GetInventoryItem, GetHyperlink: el bono de pesca) y
--   Bolsas/Abrir.lua (GetBagItem: «se puede abrir»; su arreglo es del aviso de abrir).
-- Con un globo normal leen lo suyo; con uno secreto se apagan solos: sin error, sin aviso y con un
-- resultado neutro (nil / «no se sabe» / bono 0).
PRUEBA_AREA("1.7.8 globos en secreto (módulos)")
PRUEBA_ENTRAR()
local K = AlfaNucleo.Kit

local secreto = false
local function t(s) if secreto then return SECRETO(s) end return s end
local function globo(lineas)
  local out = { type = 0, lines = {} }
  for i, l in ipairs(lineas) do
    out.lines[i] = { type = l.type or 0, leftText = t(l[1]), rightText = l[2] and t(l[2]) or nil, completed = l.completed,
      leftColor = { r = 1, g = 1, b = 1 } }
  end
  return out
end
local T = rawget(_G, "C_TooltipInfo")
local creado = false
if type(T) ~= "table" then T = {} rawset(_G, "C_TooltipInfo", T) creado = true end
local viejo = { GetBagItem = T.GetBagItem, GetUnit = T.GetUnit, GetInventoryItem = T.GetInventoryItem, GetHyperlink = T.GetHyperlink }
T.GetBagItem = function() return globo({ { "Bolsa de seda" }, { format and string.format(rawget(_G, "CONTAINER_SLOTS") or "%d Slot %s", 16, "Bolsa") }, { "Pesca +5" }, { "Clic derecho para abrir" } }) end
T.GetInventoryItem = function() return globo({ { "Caña de pescar" }, { "Pesca +25" } }) end
T.GetHyperlink = function() return globo({ { "Señuelo brillante" }, { "Uso: Pesca +75 durante 10 min." } }) end
T.GetUnit = function() return globo({ { "Lobo gris", type = 2 }, { "Pieles de lobo", type = 17 }, { "Pieles de lobo: 2/8", type = 8 } }) end

local avisos = 0
local aviso0 = K.Aviso
K.Aviso = function(o) avisos = avisos + 1 return aviso0(o) end

local function correr(nombre, fn, ...)
  local ok, r = pcall(fn, ...)
  REVISA(ok, nombre .. " truena: " .. tostring(r))
  REVISA(not issecretvalue(r), nombre .. " devolvió un secreto")
  return r
end

PASO("los lectores, con un globo normal y uno secreto", function()
  local Bo, Co, Pe = NS_OF("Alfa_Bolsas"), NS_OF("Alfa_Combate"), NS_OF("Alfa_Pesca")
  local Bn = Bo and Bo.BolsaNueva
  local MM = Co and Co.MarcaMision
  local Eq = Pe and Pe.Eq
  for _, s in ipairs({ false, true }) do
    secreto = s
    local que = s and "(secreto) " or "(normal) "
    if Bn and Bn.CasillasDe then
      local n = correr(que .. "BolsaNueva.CasillasDe", Bn.CasillasDe, 0, 1)
      if s then REVISA(n == nil, "con el globo en secreto BolsaNueva.CasillasDe debía ser nil, no " .. tostring(n)) end
    end
    if MM and MM.Falta then
      -- (sin «completed»: el objetivo se lee del texto «2/8»; en secreto no se sabe)
      local r = correr(que .. "MarcaMision.Falta", MM.Falta, "target")
      if s then REVISA(r ~= true, "con el globo en secreto MarcaMision no debía marcar «te falta»")
      else print("PRUEBA: MarcaMision con globo normal: " .. tostring(r)) end
    end
    if Eq and Eq.InfoEnlace then
      local e = correr(que .. "Pesca.InfoEnlace", Eq.InfoEnlace, (s and "|Hitem:6532::::|h[s]|h" or "|Hitem:6532::::|h[n]|h"))
      if type(e) == "table" then
        REVISA(not issecretvalue(e.bono), "el bono de pesca salió secreto")
        if s then REVISA((e.bono or 0) == 0, "con el globo en secreto el bono de pesca debía ser 0, no " .. tostring(e.bono)) end
        if not s then print("PRUEBA: bono de pesca con globo normal: " .. tostring(e.bono)) end
      end
    end
  end
  -- (las bolsas y lo que se puede abrir, con todo en secreto: un saqueo y un cambio de bolsas)
  secreto = true
  local antes = avisos
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  FIRE_EVENT("UNIT_INVENTORY_CHANGED", "player")
  TIEMPO(2)
  REVISA(avisos == antes, (avisos - antes) .. " avisos salieron leyendo globos en secreto")
  secreto = false
end)

K.Aviso = aviso0
for k, f in pairs(viejo) do T[k] = f end
if creado then rawset(_G, "C_TooltipInfo", nil) end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
