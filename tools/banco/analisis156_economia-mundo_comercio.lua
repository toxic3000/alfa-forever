-- Análisis 1.5.6 (economía y mundo): qué pasa al hablar con un comerciante.
-- Solo mide: cuánto tarda, cuántos avisos y líneas de chat salen, y qué se vende/repara solo.
--   ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_comercio.lua
PRUEBA_AREA("análisis 1.5.6 comerciante")
local clock = os.clock

-- Bolsas: 3 grises, un verde, agua y una receta de oficio.
local OBJ = {
  [4865] = { "Garra rota", 0, 1, 5 }, [7073] = { "Colmillo roto", 0, 5, 6 }, [3300] = { "Diente romo", 0, 1, 12 },
  [9301] = { "Espada del oso", 2, 1, 120 }, [159] = { "Agua refrescante", 1, 20, 1 }, [2589] = { "Paño de lino", 1, 20, 2 },
}
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (OBJ[id] and OBJ[id][1] or "x") .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x)
  local o = id and OBJ[id]
  if not o then return "Objeto " .. tostring(id), enlace(id or 1), 1, 5, 1, "x", "y", 20, "", 134400, 1, 7 end
  return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", o[3], "", 134400, o[4], 7, 0
end
GetItemInfo = C_Item.GetItemInfo
local BOL = { [0] = {
  [1] = { itemID = 4865, stackCount = 1, quality = 0, hyperlink = enlace(4865) },
  [2] = { itemID = 7073, stackCount = 4, quality = 0, hyperlink = enlace(7073) },
  [3] = { itemID = 3300, stackCount = 1, quality = 0, hyperlink = enlace(3300) },
  [4] = { itemID = 9301, stackCount = 1, quality = 2, hyperlink = enlace(9301) },
  [5] = { itemID = 159, stackCount = 3, quality = 1, hyperlink = enlace(159) },
} }
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = BOL[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.itemID end
local vendidos = 0
C_Container.UseContainerItem = function(b, s)
  local t = BOL[b]
  if t and t[s] then vendidos = vendidos + 1 t[s] = nil FIRE_EVENT("BAG_UPDATE", b) end
end
local reparado = 0
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return reparado == 0 and 4500 or 0, reparado == 0 end
RepairAllItems = function() reparado = reparado + 1 end
CanGuildBankRepair = function() return false end
GetMoney = function() return 500000 end

local MF = rawget(_G, "MerchantFrame") or CreateFrame("Frame", "MerchantFrame", UIParent)
MF.selectedTab = 1
MF:SetSize(336, 447)
MF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
local VENDE = { { id = 159, nombre = "Agua refrescante", precio = 25 }, { id = 2320, nombre = "Hilo grueso", precio = 10 } }
GetMerchantNumItems = function() return #VENDE end
GetMerchantItemID = function(i) return VENDE[i] and VENDE[i].id end
GetMerchantItemInfo = function(i) local v = VENDE[i] return v.nombre, 134400, v.precio, 1, -1, true, true, false end
GetMerchantItemMaxStack = function() return 20 end
GetMerchantItemLink = function(i) return enlace(VENDE[i].id) end

PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local avisos, lineas = {}, {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = (o and (o.titulo or o.texto or o.id)) or "?" return avisoReal(o) end
local impReal = N.Imprimir
N.Imprimir = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end lineas[#lineas + 1] = table.concat(t, " ") end

-- Lo de siempre que el jugador ya tenía: agua «siempre a la mano».
local Co = NS_OF("Alfa_Comercio")
if Co.Reponer and Co.Reponer.Poner then Co.Reponer.Poner(159, 20) end

local function top(n)
  if not PERFIL_KB then return end
  local l = {}
  for k, v in pairs(PERFIL_T or {}) do l[#l + 1] = { k, v, (PERFIL_KB or {})[k] or 0, (PERFIL_N or {})[k] or 0 } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n, #l) do print(("     %7.1f ms  %6.0f KB  x%-4d %s"):format(l[i][2] * 1000, l[i][3], l[i][4], l[i][1])) end
end
local function limpiarPerfil()
  for _, t in ipairs({ PERFIL_KB or {}, PERFIL_T or {}, PERFIL_N or {} }) do for k in pairs(t) do t[k] = nil end end
end
do
  local Cm = NS_OF("Alfa_Comodidades")
  local Me = Cm and Cm.Mercader
  if Me and Me.AlAbrir then
    local orig = Me.AlAbrir
    Me.AlAbrir = function(...)
      local t0, m0 = clock(), collectgarbage("count")
      local r = orig(...)
      print(("   Mercader.AlAbrir: %.1f ms, %.0f KB"):format((clock() - t0) * 1000, collectgarbage("count") - m0))
      return r
    end
  end
  local AD = rawget(_G, "AlfaDatos")
  if AD and AD.Mision then
    local o = AD.Mision
    local n, t = 0, 0
    local quien = {}
    AD.Mision = function(...)
      local t0 = clock() local r = o(...) n = n + 1 t = t + clock() - t0
      if TRAZAR_MISION then
        local tb = debug.traceback("", 2)
        local k = {}
        for l in tb:gmatch("[^\n]+") do if l:find("Alfa", 1, true) and not l:find("DatosPropios", 1, true) then k[#k + 1] = l:gsub("^%s+", ""):gsub(": in function.*", "") if #k >= 3 then break end end end
        local c = table.concat(k, " < ")
        quien[c] = (quien[c] or 0) + 1
      end
      return r
    end
    MISION_QUIEN = function() for c, v in pairs(quien) do print(("     x%-5d %s"):format(v, c)) end quien = {} end
    MISION_CUENTA = function() local a, b = n, t n, t = 0, 0 return a, b end
  end
  print("Alfa_Datos cargado antes del comerciante: " .. tostring(AD and AD.Cargado and AD.Cargado()))
end
PASO("hablar con un comerciante", function()
  if MISION_CUENTA then MISION_CUENTA() end
  TRAZAR_MISION = true
  PERFIL_PIDIO = {}
  limpiarPerfil()
  collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), clock()
  MF:Show()
  FIRE_EVENT("MERCHANT_SHOW")
  local t1 = clock()
  TIEMPO(4)
  local t2 = clock()
  print(("MERCHANT_SHOW: %.1f ms al abrir, %.1f ms en los 4 s siguientes, %.0f KB"):format((t1 - t0) * 1000, (t2 - t1) * 1000, collectgarbage("count") - m0))
  top(6)
  if MISION_CUENTA then local a, b = MISION_CUENTA() print(("   AlfaDatos.Mision: %d llamadas, %.1f ms"):format(a, b * 1000)) end
  TRAZAR_MISION = false
  if MISION_QUIEN then MISION_QUIEN() end
  local Cl = AlfaNucleo.Cliente
  print("   misiones en el diario del banco: " .. #(Cl.MisionesDelDiario()))
  for _, p in ipairs(rawget(_G, "PERFIL_PIDIO") or {}) do print(("   cargó a pedido: %s %.0f ms"):format(tostring(p[1]), (p[2] or 0) * 1000)) end
  print("vendidos solos: " .. vendidos .. " · reparaciones solas: " .. reparado)
  print("avisos: " .. #avisos)
  for _, a in ipairs(avisos) do print("   aviso: " .. tostring(a):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 140)) end
  print("líneas de chat: " .. #lineas)
  for _, l in ipairs(lineas) do print("   chat: " .. tostring(l):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 160)) end
  MF:Hide()
  FIRE_EVENT("MERCHANT_CLOSED")
  TIEMPO(2)
end)

PASO("segunda visita, sin nada que vender", function()
  avisos, lineas = {}, {}
  MF:Show()
  FIRE_EVENT("MERCHANT_SHOW")
  TIEMPO(4)
  print("2.a visita · avisos: " .. #avisos .. " · líneas: " .. #lineas)
  for _, a in ipairs(avisos) do print("   aviso: " .. tostring(a):sub(1, 140)) end
  for _, l in ipairs(lineas) do print("   chat: " .. tostring(l):sub(1, 160)) end
  MF:Hide()
  FIRE_EVENT("MERCHANT_CLOSED")
  TIEMPO(2)
end)

PASO("las dos formas de reponer a la vez (Comodidades «Reponer» y Comercio «Siempre a la mano»)", function()
  local Cm = NS_OF("Alfa_Comodidades")
  local Co2 = Cm and Cm.Compras
  if Co2 and Co2.PonerCantidadObjeto then Co2.PonerCantidadObjeto(159, 20) end
  avisos, lineas = {}, {}
  MF:Show()
  FIRE_EVENT("MERCHANT_SHOW")
  TIEMPO(4)
  local visibles = {}
  for _, f in ipairs({ UIParent:GetChildren() }) do
    if f:IsVisible() and f.GetObjectType and f:GetObjectType() == "Button" and f.Etiqueta and f.Etiqueta.GetText then
      local t = f.Etiqueta:GetText()
      if t and t ~= "" then visibles[#visibles + 1] = t end
    end
  end
  local plan = Co2 and Co2.PlanReponer and Co2.PlanReponer() or {}
  print("   Comodidades.PlanReponer: " .. #plan .. " compras · objetos a mano: " .. tostring(Co2 and Co2.CantidadObjeto and Co2.CantidadObjeto(159)))
  print("3.a visita · avisos: " .. #avisos .. " [" .. table.concat(avisos, " | ") .. "] · botones de Alfa sobre UIParent: " .. table.concat(visibles, " | "))
  MF:Hide()
  FIRE_EVENT("MERCHANT_CLOSED")
  TIEMPO(2)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
