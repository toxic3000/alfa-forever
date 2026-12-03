-- Análisis 1.5.7 (contenido y pendientes): ECO-B9, «bolsas casi llenas».
-- Con las MISMAS bolsas, ¿qué dice cada voz? El aviso de Bolsas (vender) y el
-- botón de Comodidades (tirar) eligen «lo que menos vale» cada uno a su manera.
-- Solo mide: no falla.
--   ALFA_DIST=dist157-contenido BANCO_FIEL=1 python -I tools/escena.py analisis157_contenido_bolsas_criterio.lua
PRUEBA_AREA("análisis 1.5.7 bolsas: dos criterios")
-- id -> nombre, calidad, precio de venta (cobre por unidad), sin valor
local OBJ = {
  [3001] = { "Colmillo astillado", 0, 0, true },   -- gris SIN valor de venta (el juego dice hasNoValue)
  [3002] = { "Garra rota", 0, 4, false },          -- gris, 5 en la pila: 20 c
  [3003] = { "Hueso viejo", 0, 12, false },        -- gris, 1: 12 c
  [3004] = { "Lino", 1, 10, false },               -- blanco (material)
  [3005] = { "Daga oxidada", 0, 30, false },       -- gris en DOS casillas (1 + 1): 60 c en total, 30 por casilla
}
local function enlace(id) return "|cff9d9d9d|Hitem:" .. id .. "::::::::|h[" .. OBJ[id][1] .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x) local o = id and OBJ[id] if not o then return nil end
  return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", 20, "", 134400, o[3], 15, 0
end
GetItemInfo = C_Item.GetItemInfo
local TAM = { [0] = 16 }
local B = { [0] = {} }
local function poner(libres)
  B[0] = {}
  local fijos = { { 3001, 1 }, { 3002, 5 }, { 3003, 1 }, { 3005, 1 }, { 3005, 1 } }
  for s, f in ipairs(fijos) do
    local o = OBJ[f[1]]
    B[0][s] = { itemID = f[1], stackCount = f[2], quality = o[2], hyperlink = enlace(f[1]), hasNoValue = o[4] }
  end
  for s = #fijos + 1, 16 - libres do B[0][s] = { itemID = 3004, stackCount = 20, quality = 1, hyperlink = enlace(3004) } end
end
poner(2)
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = B[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = B[b] local i = t and t[s] return i and i.itemID end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false, questID = nil, isActive = false } end
C_Container.GetContainerNumFreeSlots = function(b)
  local t = B[b] if not t then return 0, 0 end
  local n = 0 for s = 1, TAM[b] or 0 do if not t[s] then n = n + 1 end end return n, 0
end
C_Container.CalculateTotalNumberOfFreeBagSlots = function() return C_Container.GetContainerNumFreeSlots(0) end
CalculateTotalNumberOfFreeBagSlots = C_Container.CalculateTotalNumberOfFreeBagSlots

PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o and ((o.titulo or o.id or "?") .. " — " .. tostring(o.texto)) or "?" return avisoReal(o) end
local Bo = NS_OF("Alfa_Bolsas")
local Co = NS_OF("Alfa_Comodidades")

PASO("las mismas bolsas, dos voces", function()
  poner(2)
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(3)
  local S = Bo.Sugerencias
  S.Invalidar()
  local est = S.Estado()
  local v = est.vender[1]
  print(("BOLSAS (aviso, «vender»): umbral aviso %s · casi %s · primero: %s (%s c) · lista: %d cosas"):format(
    tostring(Bo.Numero and Bo.Numero("avisoLibres", 0, 20)), tostring(S.CASI), v and v.nombre or "nada", v and tostring(v.valor) or "-", #est.vender))
  for i, g in ipairs(est.vender) do print(("   %d. %s ×%d · %s c · %d casillas"):format(i, g.nombre, g.cantidad, tostring(g.valor), g.casillas)) end
  local EB = Co.EspacioBolsas
  EB.Repasar()
  local j = EB.MasBarato()
  print(("COMODIDADES (botón, «tirar»): umbral %s · elige: %s ×%s (%s c)"):format(tostring(EB.Umbral()),
    j and OBJ[j.id] and OBJ[j.id][1] or "nada", j and tostring(j.cuantos) or "-", j and tostring(j.valor) or "-"))
  local boton = rawget(_G, "AlfaBagButton")
  print("botón a la vista: " .. tostring(boton and boton:IsShown() or false))
  print(("avisos en pantalla: %d"):format(#avisos))
  for _, a in ipairs(avisos) do print("   " .. a) end
  local ajustes = { "bolsas.avisoLleno", "bolsas.avisoLibres", "bolsas.avisoCasiLleno", "qol.bagSpace", "qol.bagsLow" }
  local partes = {}
  for _, k in ipairs(ajustes) do partes[#partes + 1] = k .. "=" .. tostring(N.Ajuste(k)) end
  print("ajustes que deciden: " .. #ajustes .. " · " .. table.concat(partes, " "))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
