-- Prueba de la 1.5.6: Alfa más limpia (equipo 7, «limpieza»).
--
-- Lo que vio el análisis de la 1.5.5 (docs/notas-1.5.6/analisis-economia-mundo.md y
-- analisis-errores.md) y se revisa aquí, con lo que haría el jugador:
--   ECO-A1  el primer comerciante de la sesión congelaba el juego (~200 ms): para cada
--           objeto de las bolsas se preguntaba «¿está protegido?» antes de ver si era gris,
--           y eso armaba de un jalón el índice de los datos (miles de misiones).
--   L1/N10  cuatro formas de vender grises con tres frases; al vender salían dos líneas
--           («Vendí…», «Reparé…») y la venta sola no ofrecía «Recomprar».
--   L2      dos «Reponer» prendidos; «¿Reponemos lo de siempre?» salía en CADA visita
--           aunque nunca lo contestaras.
--   B3      al prender el modo pesca salían tres ventanas a la vez.
--   B11     15 líneas de los globos (qol.quest*, lookup.*, gear.*) sin ninguna página.
--   B2      tu personaje dos veces (uno sin reino) y el globo sumando de más; «-?» en las
--           recetas de Comercio.
--   L7      datos muertos del motor de antes (144 nombres de otros jugadores en
--           update.probed, ~26 KB de cuenta y ~45 KB por personaje): fuera, con respaldo.
--   L6      la página Comodidades medía 4 888 px (unas 7 pantallas) y 12 pestañas.
--   L3/L4   Pesca y Comercio con sus guías viejas en vez de las de Rutas.
-- La migración 11 corre sobre una COPIA de una cuenta vieja (tools/banco/cuentas, solo se lee).
PRUEBA_AREA("1.5.6 limpieza")
local clock = os.clock

---------------------------------------------------------------------------
-- Antes de entrar: la cuenta vieja (copia), el personaje dos veces y el reino vacío
---------------------------------------------------------------------------
local CUENTA = "tools/banco/cuentas/cuenta_migracion5.lua"
local vieja = {}
do
  local f = io.open(CUENTA, "rb")
  if f then
    local src = f:read("*a")
    f:close()
    local chunk = loadstring(src, "@cuenta_vieja.lua")
    if chunk then
      setfenv(chunk, vieja)
      pcall(chunk)
    end
  end
end
local function copia(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copia(x) end
  return out
end
local MUERTAS_CUENTA = { "update", "names", "gearScales", "transit" }
local MUERTAS_PJ = { "stepKeys", "shapes", "ownShapes", "shapeVersions", "closedTabs", "gone", "guideEnds" }
local VIVAS_PJ = { "skippedQuests", "pinnedQuests", "manual", "qol" }
AlfaDB = type(AlfaDB) == "table" and AlfaDB or {}
AlfaCharDB = type(AlfaCharDB) == "table" and AlfaCharDB or {}
local vDB, vPJ = type(vieja.AlfaDB) == "table" and vieja.AlfaDB or {}, type(vieja.AlfaCharDB) == "table" and vieja.AlfaCharDB or {}
for _, k in ipairs(MUERTAS_CUENTA) do if vDB[k] ~= nil then AlfaDB[k] = copia(vDB[k]) end end
AlfaDB.update = AlfaDB.update or {}
AlfaDB.update.probed = AlfaDB.update.probed or { ["Otro-Reino"] = 1796000000 }
for _, k in ipairs(MUERTAS_PJ) do AlfaCharDB[k] = copia(vPJ[k]) or { [1] = "x" } end
AlfaCharDB.skippedQuests = AlfaCharDB.skippedQuests or { [783] = true }
AlfaCharDB.pinnedQuests = AlfaCharDB.pinnedQuests or { [33] = true }
AlfaCharDB.manual = AlfaCharDB.manual or { prueba = true }
local probedAntes = 0
for _ in pairs(AlfaDB.update.probed) do probedAntes = probedAntes + 1 end

-- B2: Forever da el reino vacío; el mismo guerrero guardado dos veces.
GetRealmName = function() return "" end
GetNormalizedRealmName = function() return "" end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
if AlfaNucleo.ReinoOlvidar then AlfaNucleo.ReinoOlvidar() end
do
  local raiz = AlfaNucleo.Datos("bolsas")
  raiz.personajes = {
    ["Lobato-ReinodeForever"] = { nombre = "Lobato", reino = "Reino de Forever", clase = "WARRIOR", faccion = "Alliance", nivel = 35, visto = 1796183598, v = 10,
      bolsas = { [0] = { n = 16, [1] = { i = 2589, c = 7, q = 1 } } } },
    ["Lobato-"] = { nombre = "Lobato", reino = "", clase = "WARRIOR", faccion = "Alliance", nivel = 32, visto = 1795459893, v = 5,
      bolsas = { [0] = { n = 16, [1] = { i = 2589, c = 5, q = 1 } } } },
  }
  local co = AlfaNucleo.Datos("comercio")
  co.recetas = { ["Lobato-?"] = { r = { [2393] = { n = "Receta" } }, profs = { Cocina = 50 }, s = 1795459893 } }
end

---------------------------------------------------------------------------
-- El juego simulado: bolsas, comerciante y su «Recompra»
---------------------------------------------------------------------------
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
  return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", o[3], "", 134400, o[4], o[2] == 0 and 15 or 0, 0
end
GetItemInfo = C_Item.GetItemInfo
local BOL = {}
local function llenar()
  BOL[0] = {
    [1] = { itemID = 4865, stackCount = 1, quality = 0, hyperlink = enlace(4865) },
    [2] = { itemID = 7073, stackCount = 4, quality = 0, hyperlink = enlace(7073) },
    [3] = { itemID = 3300, stackCount = 1, quality = 0, hyperlink = enlace(3300) },
    [4] = { itemID = 9301, stackCount = 1, quality = 2, hyperlink = enlace(9301) },
    [5] = { itemID = 159, stackCount = 3, quality = 1, hyperlink = enlace(159) },
  }
end
llenar()
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = BOL[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = BOL[b] local i = t and t[s] return i and i.itemID end
local recompra = {}
C_Container.UseContainerItem = function(b, s)
  local t = BOL[b]
  local i = t and t[s]
  if i then
    table.insert(recompra, { id = i.itemID, n = i.stackCount, precio = (OBJ[i.itemID] and OBJ[i.itemID][4] or 1) * i.stackCount })
    t[s] = nil
    FIRE_EVENT("BAG_UPDATE", b)
  end
end
local recomprados = 0
GetNumBuybackItems = function() return #recompra end
GetBuybackItemLink = function(i) local x = recompra[i] return x and enlace(x.id) end
GetBuybackItemInfo = function(i) local x = recompra[i] return x and OBJ[x.id][1], 134400, x.precio, x.n end
BuybackItem = function(i) if table.remove(recompra, i) then recomprados = recomprados + 1 end end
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
MF:Hide()
local VENDE = { { id = 159, nombre = "Agua refrescante", precio = 25 }, { id = 2320, nombre = "Hilo grueso", precio = 10 } }
GetMerchantNumItems = function() return #VENDE end
GetMerchantItemID = function(i) return VENDE[i] and VENDE[i].id end
GetMerchantItemInfo = function(i) local v = VENDE[i] return v.nombre, 134400, v.precio, 1, -1, true, true, false end
GetMerchantItemMaxStack = function() return 20 end
GetMerchantItemLink = function(i) return enlace(VENDE[i].id) end
local comprados = {}
BuyMerchantItem = function(i, n) comprados[#comprados + 1] = { i = i, n = n } end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cm = NS_OF("Alfa_Comodidades")
local Co = NS_OF("Alfa_Comercio")
local B = NS_OF("Alfa_Bolsas")

local avisos, lineas = {}, {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local impReal = N.Imprimir
N.Imprimir = function(...)
  local t = {}
  for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
  lineas[#lineas + 1] = table.concat(t, " ")
  return impReal(...)
end
local function limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local function abrir() MF:Show() FIRE_EVENT("MERCHANT_SHOW") end
local function cerrar() MF:Hide() FIRE_EVENT("MERCHANT_CLOSED") TIEMPO(1) end

---------------------------------------------------------------------------
PASO("ECO-A1: el primer comerciante no congela el juego", function()
  local AD = rawget(_G, "AlfaDatos")
  local misiones = 0
  local orig = AD and AD.Mision
  if orig then AD.Mision = function(...) misiones = misiones + 1 return orig(...) end end
  avisos, lineas = {}, {}
  collectgarbage("collect")
  local t0, m0 = clock(), collectgarbage("count")
  abrir()
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  print(("MEDIDA primer comerciante: %.1f ms y %.0f KB al abrir, %d misiones leídas de los datos"):format(ms, kb, misiones))
  REVISA(misiones < 300, "al abrir el primer comerciante se leyeron " .. misiones .. " misiones de los datos de golpe (el tirón de ~200 ms)")
  REVISA(not (AD and AD.IndicesListos and AD.IndicesListos()), "el índice de los datos se armó de un jalón al abrir el comerciante")
  if orig then AD.Mision = orig end
end)

PASO("L1/N10: vender y reparar dejan UNA línea, con «Ver lo que vendí»", function()
  TIEMPO(4)
  local mias = {}
  for _, l in ipairs(lineas) do
    local s = limpio(l)
    if s:find("Vend", 1, true) or s:find("Repar", 1, true) then mias[#mias + 1] = s end
  end
  for _, l in ipairs(mias) do print("   chat: " .. l:sub(1, 200)) end
  print("MEDIDA líneas en el chat al vender y reparar: " .. #mias)
  REVISA(#mias == 1, "al vender y reparar salieron " .. #mias .. " líneas en el chat (debía ser una)")
  local enlaceVenta = mias[1] and mias[1]:match("|H(addon:alfavendido:%d+)|h")
  REVISA(enlaceVenta ~= nil, "la venta sola no trae «Ver lo que vendí» (para recomprar)")
  REVISA(reparado == 1, "no reparó")
  -- El clic en el enlace: lo vendido, con «Recomprar».
  local C = rawget(_G, "AlfaComodidades")
  REVISA(C and C.Vender and C.Recomprar, "falta la venta única (AlfaComodidades.Vender / Recomprar)")
  if enlaceVenta and Cm.Mercader and Cm.Mercader.AlEnlace then
    REVISA(Cm.Mercader.AlEnlace(enlaceVenta), "el enlace del chat no abrió lo vendido")
  end
  if C and C.Recomprar and C.UltimaVenta then
    local n = C.Recomprar(C.UltimaVenta())
    print("MEDIDA recomprados con un clic: " .. tostring(n))
    REVISA((n or 0) >= 1 and recomprados >= 1, "«Recomprar» no recompró lo de la venta sola")
  end
end)

PASO("L1: Comercio y Bolsas venden con la MISMA venta", function()
  local C = rawget(_G, "AlfaComodidades")
  local llamadas = 0
  local real = C and C.Vender
  if real then C.Vender = function(...) llamadas = llamadas + 1 return real(...) end end
  -- Bolsas «Vender la chatarra»
  llenar()
  lineas = {}
  local S = B.Sugerencias
  if S and S.VenderChatarra then S.VenderChatarra() end
  TIEMPO(3)
  local deBolsas = llamadas
  -- Comercio «Vender los grises»
  llenar()
  if Co.Grises and Co.Grises.Hacer then Co.Grises.Hacer(false) end
  TIEMPO(3)
  if real then C.Vender = real end
  print("MEDIDA ventas por la función única: Bolsas " .. deBolsas .. ", Comercio " .. (llamadas - deBolsas))
  REVISA(deBolsas == 1, "Bolsas no vendió con la venta única")
  REVISA(llamadas - deBolsas == 1, "Comercio no vendió con la venta única")
  local vend = 0
  for _, l in ipairs(lineas) do if limpio(l):find("Vend", 1, true) then vend = vend + 1 end end
  REVISA(vend == 2, "cada venta debía dejar una sola línea (salieron " .. vend .. " por dos ventas)")
  cerrar()
end)

PASO("L2: un solo Reponer, y la pregunta no se repite si no contestas", function()
  if Co.Reponer and Co.Reponer.Poner then Co.Reponer.Poner(159, 20) end
  local Cp = Cm.Compras
  if Cp and Cp.PonerCantidadObjeto then Cp.PonerCantidadObjeto(159, 20) end
  avisos = {}
  for _ = 1, 3 do
    llenar()
    abrir()
    TIEMPO(3)
    cerrar()
  end
  local preguntas = 0
  for _, o in ipairs(avisos) do if o.id == "comercio.reponer" then preguntas = preguntas + 1 end end
  print("MEDIDA «¿Reponemos lo de siempre?» en 3 visitas sin contestar: " .. preguntas)
  REVISA(preguntas <= 1, "«¿Reponemos lo de siempre?» salió " .. preguntas .. " veces sin que lo contestaras")
  -- Una sola lista: lo de Comodidades es la de Comercio.
  local enComercio = Co.Reponer and Co.Reponer.Cantidad and Co.Reponer.Cantidad(159)
  REVISA(enComercio == 20, "Comodidades y Comercio siguen con dos listas para reponer")
  -- Una sola salida: el botón, con el agua una vez.
  llenar()
  abrir()
  TIEMPO(1)
  local plan = Cp and Cp.PlanTodo and Cp.PlanTodo() or {}
  local agua = 0
  for _, e in ipairs(plan) do if e.id == 159 then agua = agua + 1 end end
  REVISA(agua == 1, "el botón «Reponer» no trae el agua una sola vez (" .. agua .. ")")
  comprados = {}
  if Cp and Cp.Reponer then Cp.Reponer() end
  REVISA(#comprados >= 1, "el botón «Reponer» no compró nada")
  cerrar()
end)

PASO("B2: un solo personaje y el globo sin sumar de más", function()
  local D = B.Datos
  local l = D.Lista and D.Lista() or {}
  print("MEDIDA «Tus personajes»: " .. #l .. " registros")
  REVISA(#l == 1, "el mismo personaje sale " .. #l .. " veces en «Tus personajes»")
  local co = N.Datos("comercio")
  local conPregunta = 0
  for k in pairs(type(co.recetas) == "table" and co.recetas or {}) do if tostring(k):sub(-2) == "-?" then conPregunta = conPregunta + 1 end end
  REVISA(conPregunta == 0, "las recetas siguen guardadas con el reino «?» (" .. conPregunta .. ")")
end)

PASO("L7: la migración 11 quita lo muerto, con respaldo antes", function()
  local db = N.BaseAjustes()
  local quedan = {}
  for _, k in ipairs(MUERTAS_CUENTA) do if db[k] ~= nil then quedan[#quedan + 1] = k end end
  for _, k in ipairs(MUERTAS_PJ) do if AlfaCharDB[k] ~= nil then quedan[#quedan + 1] = k end end
  REVISA(#quedan == 0, "siguen datos que nadie lee: " .. table.concat(quedan, ", "))
  for _, k in ipairs(VIVAS_PJ) do REVISA(AlfaCharDB[k] ~= nil, "la limpieza se llevó «" .. k .. "», que sí se usa") end
  REVISA(type(db.settings) == "table", "la limpieza tocó los ajustes")
  local r = type(AlfaRespaldosDB) == "table" and AlfaRespaldosDB.limpieza
  REVISA(type(r) == "table" and type(r.cuenta) == "table" and type(r.cuenta.update) == "table", "no hubo respaldo antes de limpiar")
  local guardados = 0
  for _ in pairs(r and r.cuenta and r.cuenta.update and r.cuenta.update.probed or {}) do guardados = guardados + 1 end
  REVISA(guardados == probedAntes, "el respaldo no trae todo lo que se quitó")
  REVISA(r and (tonumber(r.hasta) or 0) > (tonumber(r.t) or 0), "el respaldo no tiene fecha para irse solo")
  -- Otra vez: nada que hacer.
  REVISA((N.CorrerMigraciones() or 0) == 0, "la migración volvió a correr")
  -- Y se puede volver.
  local Li = Cm.Limpieza
  if Li and Li.Volver then
    REVISA(Li.Volver() > 0 and db.update ~= nil and AlfaCharDB.stepKeys ~= nil, "«/alfa limpieza volver» no regresó lo limpiado")
    db.update, AlfaCharDB.stepKeys = nil, nil
  end
  print("MEDIDA nombres de otros jugadores en update.probed: " .. probedAntes .. " -> " .. tostring(db.update and 1 or 0))
end)

PASO("B11: los globos se pueden apagar desde una página", function()
  local O = N.Ventana
  Alfa.Fire("SHOW_OPTIONS", "comodidades")
  RUN_TIMERS(2)
  local sin = {}
  for _, k in ipairs({ "qol.questDB", "qol.questTooltips", "qol.questLevels", "qol.questSellWarning", "qol.questTimerAlerts",
      "lookup.tooltip", "lookup.mounts", "gear.enabled", "gear.tooltip", "gear.bagArrows", "gear.pickTooltip", "gear.rewards",
      "gear.useBags", "gear.minUpgrade", "gear.hideForPawn" }) do
    if not (O and O.ControlDe and O.ControlDe(k)) then sin[#sin + 1] = k end
  end
  print("MEDIDA líneas de los globos sin página: " .. #sin)
  REVISA(#sin == 0, "sin página: " .. table.concat(sin, ", "))
end)

PASO("L6: la página Comodidades se puede recorrer", function()
  local O = N.Ventana
  Alfa.Fire("SHOW_OPTIONS", "comodidades")
  RUN_TIMERS(3)
  local alto = 0
  for _, v in ipairs(O.Views and O.Views("comodidades") or {}) do alto = math.max(alto, v.GetHeight and v:GetHeight() or 0) end
  local e = O.Estructura and O.Estructura("comodidades")
  local pestanas = e and #e.tabs or 0
  print(("MEDIDA página Comodidades: %.0f px de alto, %d pestañas"):format(alto, pestanas))
  REVISA(alto > 0 and alto < 1600, ("la vista de Comodidades mide %.0f px (unas %d pantallas)"):format(alto, math.ceil(alto / 700)))
  REVISA(pestanas <= 8, "Comodidades sigue con " .. pestanas .. " pestañas")
end)

---------------------------------------------------------------------------
-- La pesca: una sola ventana al prender el modo (mocks de prueba_138_pesca.lua)
---------------------------------------------------------------------------
PASO("B3: prender el modo pesca abre una sola ventana", function()
  local P = NS_OF("Alfa_Pesca")
  local CANA, CEBO = 6256, 6530
  OBJ[CANA] = { "Caña de pescar", 1, 1, 1 }
  OBJ[CEBO] = { "Lombrices", 1, 20, 1 }
  Enum.ItemClass = Enum.ItemClass or { Weapon = 2, Armor = 4, Consumable = 0 }
  Enum.ItemWeaponSubclass = Enum.ItemWeaponSubclass or { Fishingpole = 20 }
  local INFO = { [CANA] = { "INVTYPE_2HWEAPON", 2, 20 }, [CEBO] = { "", 0, 8 } }
  C_Item.GetItemInfoInstant = function(x)
    local id = idDe(x)
    local i = id and INFO[id]
    if not i then return nil end
    return id, "", "", i[1], 134400, i[2], i[3]
  end
  C_Item.GetItemNameByID = function(id) return OBJ[id] and OBJ[id][1] end
  GetInventoryItemLink = function(_, r) return r == 16 and enlace(CANA) or nil end
  GetInventoryItemID = function(_, r) return r == 16 and CANA or nil end
  BOL[0] = { [1] = { itemID = CEBO, stackCount = 12, quality = 1, hyperlink = enlace(CEBO) } }
  C_Item.GetItemCount = function(id) return id == CEBO and 12 or 0 end
  C_TooltipInfo = C_TooltipInfo or {}
  C_TooltipInfo.GetBagItem = function() return { lines = {} } end
  C_TooltipInfo.GetInventoryItem = function() return { lines = {} } end
  P.Habilidad = function() return 120, 150 end
  if P.Eq and P.Eq.Marcar then P.Eq.Marcar() end
  P.AbrirModo()
  TIEMPO(5)
  local function visible(nombre) local v = rawget(_G, nombre) return v ~= nil and v.IsShown and v:IsShown() end
  local ventanas = {}
  if visible("AlfaPescaPrevia") then ventanas[#ventanas + 1] = "Antes de pescar" end
  if P.Metas and P.Metas.Visible and P.Metas.Visible() then ventanas[#ventanas + 1] = "metas" end
  local br = P.Barra and P.Barra.Barra and P.Barra.Barra()
  if br and br:IsShown() then ventanas[#ventanas + 1] = "barra" end
  print("MEDIDA al prender el modo pesca se ven: " .. #ventanas .. " (" .. table.concat(ventanas, ", ") .. ")")
  REVISA(#ventanas == 1, "al prender el modo pesca salieron " .. #ventanas .. " ventanas: " .. table.concat(ventanas, ", "))
  -- «A pescar»: se va la previa y queda la barra.
  if P.Previa and P.Previa.Cerrar then P.Previa.Cerrar() end
  TIEMPO(1)
  br = P.Barra and P.Barra.Barra and P.Barra.Barra()
  REVISA(br and br:IsShown(), "al cerrar «Antes de pescar» no quedó la barra de pesca")
  if P.CerrarModo then P.CerrarModo() end
  TIEMPO(2)
  -- Otra vez en la misma sesión: sin «Antes de pescar».
  P.AbrirModo()
  TIEMPO(3)
  REVISA(not visible("AlfaPescaPrevia"), "«Antes de pescar» salió otra vez en la misma sesión sin cambiar de caña ni de cebos")
  if P.CerrarModo then P.CerrarModo() end
  TIEMPO(2)
end)

PASO("L3: la pesca usa la guía «Pesca 1-300» y los datos de Alfa", function()
  local P = NS_OF("Alfa_Pesca")
  REVISA(P.TRAMOS == nil, "siguen los tramos fijos de pesca (M.TRAMOS)")
  local AR = rawget(_G, "AlfaRuta")
  local pidio = 0
  local real = AR and AR.SiguientePasoOficio
  if real then AR.SiguientePasoOficio = function(l, ...) if l == 356 then pidio = pidio + 1 end return real(l, ...) end end
  -- (un pescador con su caña, Pesca 120 de 150: lo que sigue es subir)
  local canaReal, habReal = P.Eq.CanaPuesta, P.Habilidad
  P.Eq.CanaPuesta = function() return true, 6256 end
  P.Habilidad = function() return 120, 150 end
  if P.V and P.V.Abrir then P.V.Abrir("guia") end
  TIEMPO(2)
  P.Eq.CanaPuesta, P.Habilidad = canaReal, habReal
  if real then AR.SiguientePasoOficio = real end
  local Da = P.DatosAlfa
  print(("MEDIDA catálogo de pesca: %d cosas (antes 106 fijas), %d recetas, %d bancos, %d misiones"):format(#P.CATALOGO, #P.RECETAS,
    (function() local n = 0 for _ in pairs(P.BANCOS) do n = n + 1 end return n end)(), #P.MISIONES))
  REVISA(Da and Da.Listo(), "el catálogo de pesca no salió de los datos de Alfa")
  REVISA(#P.CATALOGO >= 130, "el catálogo de pesca trae " .. #P.CATALOGO .. " cosas (los datos de Alfa conocen 138)")
  REVISA(#P.RECETAS > 0, "no hay recetas de pescado de los datos de Alfa")
  REVISA(pidio > 0, "la pestaña Guía de Pesca no usa la guía «Pesca 1-300» de Rutas")
  if P.V and P.V.Cerrar then P.V.Cerrar() end
  local vp = rawget(_G, "AlfaPescaVentana")
  if vp and vp.Hide then vp:Hide() end
end)

PASO("L4: una sola guía de oficio (Comercio abre la de Rutas)", function()
  local AR = rawget(_G, "AlfaRuta")
  local abiertas = {}
  local real = AR and AR.GuiaOficio
  if real then AR.GuiaOficio = function(l) abiertas[#abiertas + 1] = l return true end end
  REVISA(Co.AbrirOficio ~= nil, "Comercio no tiene cómo abrir la guía de Rutas")
  if Co.AbrirOficio then Co.AbrirOficio(186) end
  REVISA(abiertas[1] == 186, "el oficio de Comercio no abrió la guía de Rutas")
  if real then AR.GuiaOficio = real end
  local VO = Co.VentanaOficios
  if VO and VO.Abrir then
    VO.Abrir(186)
    TIEMPO(1)
    local ui = VO.UI and VO.UI()
    REVISA(ui and ui.pasos and not ui.pasos:IsShown(), "la ventana de oficios sigue con sus tramos de 1 a 300 (otra guía distinta)")
    local w = VO.Ventana and VO.Ventana()
    if w and w.Hide then w:Hide() end
  end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
