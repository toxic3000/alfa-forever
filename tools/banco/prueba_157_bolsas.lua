-- Prueba de la 1.5.7 (equipo 6, bolsas y comodidades): los pendientes que se notan.
--
-- Lo que se nota hoy (docs/notas-1.5.7/analisis-contenido.md):
--   P1. Con las bolsas casi llenas hay dos voces que no coinciden: el aviso de
--       Bolsas dice «vende el Hueso viejo» y el botón de Comodidades ofrece tirar
--       el Colmillo astillado; con 4, con 2 y con 0 casillas salen cosas
--       distintas, con 5 ajustes y 3 umbrales.
--   P2. «XP por hora» da tres números a la vez (la barra, /alfa xp y Hoy), y
--       «Empezar la sesión de cero» no se ve.
--   P3. Apagar «Ofrecerme piezas mejores» no apaga «Ponte esto».
--   P6. Los gestos (Alt+clic compra una pila, Mayús al hablar no vende, el
--       candado) nadie los enseña en el momento.
--   P7. Pesca declara 7 controles dos veces (el buscador encuentra el que no
--       tiene ayuda).
--   P8. El minimapa de Alfa cambia sin preguntar: el asistente no lo enseña.
--   C3. «Tu siguiente bolsa» y C2. «Tus armas» (contenido nuevo).
-- Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.5.7 bolsas")

---------------------------------------------------------------------------
-- El juego simulado: tus bolsas (una de 16), sus precios y un comerciante
---------------------------------------------------------------------------
-- id -> nombre, calidad, precio de venta c/u, sin valor, montón
local OBJ = {
  [3001] = { "Colmillo astillado", 0, 0, true, 1 },   -- gris que el comerciante NO compra
  [3002] = { "Garra rota", 0, 4, false, 20 },         -- gris, 5 en la pila: 20 c
  [3003] = { "Hueso viejo", 0, 12, false, 20 },       -- gris, 1: 12 c
  [3004] = { "Lino", 1, 10, false, 20 },              -- blanco (material)
  [3005] = { "Daga oxidada", 0, 30, false, 1 },       -- gris en dos casillas
  [159] = { "Agua refrescante", 1, 1, false, 20 },
}
local function enlace(id) return "|cff9d9d9d|Hitem:" .. id .. "::::::::|h[" .. (OBJ[id] and OBJ[id][1] or "x") .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x) local o = id and OBJ[id] if not o then return nil end
  return o[1], enlace(id), o[2], 10, 1, "Tipo", "Subtipo", o[5], "", 134400, o[3], 15, 0
end
GetItemInfo = C_Item.GetItemInfo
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
poner(8)
local EN_MANO
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
C_Container.GetContainerItemLink = function(b, s) local t = B[b] local i = t and t[s] return i and i.hyperlink end
C_Container.GetContainerItemID = function(b, s) local t = B[b] local i = t and t[s] return i and i.itemID end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false, questID = nil, isActive = false } end
C_Container.GetContainerNumFreeSlots = function(b)
  local t = B[b] if not t then return 0, 0 end
  local n = 0 for s = 1, 16 do if not t[s] then n = n + 1 end end return n, 0
end
C_Container.PickupContainerItem = function(b, s) local t = B[b] EN_MANO = t and t[s] and t[s].itemID or nil end
CursorHasItem = function() return EN_MANO ~= nil end
GetCursorInfo = function() return EN_MANO and "item" or nil end
ClearCursor = function() EN_MANO = nil end
C_Container.UseContainerItem = function(b, s)
  local t = B[b]
  if t and t[s] then t[s] = nil FIRE_EVENT("BAG_UPDATE", b) end
end
GetMoney = function() return 500000 end
CanMerchantRepair = function() return false end
local MF = rawget(_G, "MerchantFrame") or CreateFrame("Frame", "MerchantFrame", UIParent)
MF.selectedTab = 1
MF:Hide()
local VENDE = { { id = 159, nombre = "Agua refrescante", precio = 25 } }
GetMerchantNumItems = function() return #VENDE end
GetMerchantItemID = function(i) return VENDE[i] and VENDE[i].id end
GetMerchantItemInfo = function(i) local v = VENDE[i] return v.nombre, 134400, v.precio, 1, -1, true, true, false end
GetMerchantItemMaxStack = function() return 20 end
GetMerchantItemLink = function(i) return enlace(VENDE[i].id) end
for k = 1, 2 do
  local b = rawget(_G, "MerchantItem" .. k .. "ItemButton") or CreateFrame("Button", "MerchantItem" .. k .. "ItemButton", MF)
  b:SetID(k)
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Bo = NS_OF("Alfa_Bolsas")
local Co = NS_OF("Alfa_Comodidades")
local In = NS_OF("Alfa_Inicio")
local Bv = NS_OF("Alfa_Bienvenida")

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
local function limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")) end
local function deBolsas()
  local n, ultimo = 0, nil
  for _, a in ipairs(avisos) do if a.id == "bolsasLlenas" then n, ultimo = n + 1, a end end
  return n, ultimo
end
local function cambian(libres)
  poner(libres)
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(3)
end
-- Un globo de mentira: con dueño y sus líneas.
local function globo(dueno)
  local g = { lineas = {} }
  function g:GetOwner() return dueno end
  function g:AddLine(t) self.lineas[#self.lineas + 1] = tostring(t) end
  function g:AddDoubleLine(a, b) self.lineas[#self.lineas + 1] = tostring(a) .. " " .. tostring(b) end
  function g:Tiene(trozo) for _, l in ipairs(self.lineas) do if l:find(trozo, 1, true) then return true end end return false end
  return g
end

---------------------------------------------------------------------------
PASO("P1: con las mismas bolsas, el aviso y el botón nombran lo mismo", function()
  -- Ya pasó la entrada (las bolsas que ya venían llenas no se avisan al entrar).
  NOW = NOW + 40
  RUN_TIMERS(2)
  rawset(N, "dichosSesion", {})
  cambian(8)
  avisos = {}
  cambian(2)
  local n, a = deBolsas()
  print("MEDIDA avisos de bolsas al bajar de 8 a 2 libres: " .. n)
  REVISA(n == 1, "al bajar a 2 casillas libres salieron " .. n .. " avisos de bolsas (debía ser uno)")
  local AB = rawget(_G, "AlfaBolsas")
  REVISA(AB and type(AB.LoPrimero) == "function", "falta AlfaBolsas.LoPrimero (el único criterio)")
  local g, que = nil, nil
  if AB and AB.LoPrimero then g, que = AB.LoPrimero() end
  REVISA(g and g.id == 3001 and que == "tirar", "lo primero no es lo que el comerciante no compra (Colmillo astillado): " ..
    tostring(g and g.nombre) .. " / " .. tostring(que))
  local EB = Co.EspacioBolsas
  EB.Repasar()
  local j = EB.MasBarato()
  print(("MEDIDA aviso: %s · botón: %s"):format(tostring(g and g.nombre), tostring(j and OBJ[j.id] and OBJ[j.id][1])))
  REVISA(j and g and j.id == g.id, "el botón para hacer lugar no tira lo mismo que nombra el aviso")
  REVISA(a and limpio(a.texto):find("Colmillo astillado", 1, true), "el aviso no nombra lo primero que puedes soltar: " .. tostring(a and a.texto))
  REVISA(a and a.accion and a.accion.texto == "Hacer lugar", "la acción del aviso no es «Hacer lugar»: " .. tostring(a and a.accion and a.accion.texto))
  REVISA(a and a.acciones and a.acciones[1] and a.acciones[1].texto == "Llévame al comerciante", "el aviso no ofrece «Llévame al comerciante»")
  REVISA(EB.Umbral() == 4 and AB and AB.Umbral and AB.Umbral() == 4, "el botón y el aviso no usan el mismo umbral: " .. tostring(EB.Umbral()))
  local boton = rawget(_G, "AlfaBagButton")
  REVISA(boton and boton:IsShown(), "con 2 libres no sale el botón para hacer lugar")
  -- «Hacer lugar» del aviso: lo pone en tu cursor (tirarlo es del juego).
  EN_MANO = nil
  if a and a.accion and a.accion.alClic then a.accion.alClic() end
  REVISA(EN_MANO == 3001, "«Hacer lugar» no dejó en tu cursor lo que nombra el aviso: " .. tostring(EN_MANO))
  EN_MANO = nil
  -- Hoy (sin hablar: el aviso es de Bolsas) nombra lo mismo.
  local R = In.Rec
  local hoy = R and R.LoQueMenosVale and R.LoQueMenosVale()
  REVISA(hoy and hoy:find("Colmillo astillado", 1, true), "Hoy nombra otra cosa: " .. tostring(hoy))
  -- Con 1 libre no hay una segunda voz; con 0, una vez más.
  cambian(1)
  REVISA(deBolsas() == 1, "con 1 libre salió otro aviso de bolsas (una segunda voz)")
  cambian(0)
  local n0, a0 = deBolsas()
  REVISA(n0 == 2 and a0 and a0.titulo == "Tus bolsas están llenas", "al llegar a 0 no avisó una vez «Tus bolsas están llenas»")
  cambian(0)
  REVISA(deBolsas() == 2, "con 0 libres avisó dos veces")
end)

PASO("P1: de 5 ajustes a 3 (y con el comerciante, «Vender»)", function()
  for _, r in ipairs({ "bolsas.avisoCasiLleno", "qol.bagsLow", "bolsas.ponteEsto" }) do
    REVISA(N.AjusteDeFabrica(r) == nil, r .. " sigue de fábrica (debía irse)")
  end
  for _, r in ipairs({ "bolsas.avisoLleno", "bolsas.avisoLibres", "qol.bagSpace" }) do
    REVISA(N.AjusteDeFabrica(r) ~= nil, r .. " ya no está")
  end
  -- La página de Bolsas da los 3 al buscador; «qol.bagSpace» es su fila hija.
  local spec = N.ModuloPorId("bolsas")
  local hay = {}
  for _, c in ipairs(spec and spec.controles or {}) do if c.key then hay[c.key] = c end end
  REVISA(hay["qol.bagSpace"] and hay["qol.bagSpace"].child, "el botón para hacer lugar no es la fila hija del aviso en Bolsas")
  REVISA(not hay["bolsas.avisoCasiLleno"], "Bolsas sigue con «Avisar cuando estén casi llenas»")
  -- Con el comerciante abierto, la acción vende (sin la venta sola, que ya lo vendería).
  local S = Bo.Sugerencias
  N.PonerAjuste("qol.sellJunk", false)
  cambian(2)
  MF:Show()
  FIRE_EVENT("MERCHANT_SHOW")
  RUN_TIMERS(1)
  local acc = S.Acciones()
  REVISA(acc and tostring(acc.texto):find("^Vender %(%d+%)"), "con el comerciante la acción no es «Vender (N)»: " .. tostring(acc and acc.texto))
  MF:Hide()
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(3)
  N.PonerAjuste("qol.sellJunk", nil)
  -- Apagado, nada.
  avisos = {}
  rawset(N, "dichosSesion", {})
  N.PonerAjuste("bolsas.avisoLleno", false)
  cambian(8)
  cambian(1)
  REVISA(deBolsas() == 0, "con el aviso apagado salió el aviso de bolsas")
  local EB = Co.EspacioBolsas
  EB.Repasar()
  local boton = rawget(_G, "AlfaBagButton")
  REVISA(not (boton and boton:IsShown()), "con el aviso apagado sigue el botón para hacer lugar")
  N.PonerAjuste("bolsas.avisoLleno", nil)
  cambian(8)
end)

PASO("P1/P3: la migración 12 respeta lo que cada quien cambió", function()
  REVISA(AlfaDB.alfaMigraciones and AlfaDB.alfaMigraciones[12], "la migración 12 no corrió al entrar")
  local mig = Bv.Migracion12
  REVISA(type(mig) == "function", "falta la migración 12 (Alfa_Bienvenida/Pasos.lua)")
  if type(mig) ~= "function" then return end
  -- Una cuenta vieja (copia): cambió el umbral del botón, apagó «Ponte esto» de Bolsas y el aviso de 2.
  local db = { settings = { qol = { bagsLow = 6, sellJunk = false }, bolsas = { ponteEsto = false, avisoCasiLleno = false, columnas = 12 } } }
  mig(db)
  local s = db.settings
  REVISA(s.bolsas.avisoLibres == 6, "quien cambió el umbral del botón no lo conservó: " .. tostring(s.bolsas.avisoLibres))
  REVISA(s.qol.wearOffer == false, "quien apagó «Ponte esto» en Bolsas lo tiene prendido")
  REVISA(s.qol.bagsLow == nil and s.bolsas.avisoCasiLleno == nil and s.bolsas.ponteEsto == nil, "quedaron guardados los ajustes que se fueron")
  REVISA(s.qol.sellJunk == false and s.bolsas.columnas == 12, "la migración tocó otros ajustes")
  -- Quien ya tenía su umbral del aviso lo conserva.
  local db2 = { settings = { qol = { bagsLow = 6 }, bolsas = { avisoLibres = 3 } } }
  mig(db2)
  REVISA(db2.settings.bolsas.avisoLibres == 3, "se pisó el umbral del aviso que ya habías elegido")
  -- Quien nunca tocó nada sigue igual.
  local db3 = { settings = {} }
  mig(db3)
  REVISA(next(db3.settings) == nil, "una cuenta sin cambios quedó con ajustes nuevos")
  -- Y la de hoy (la que entró) no perdió nada.
  REVISA(N.Ajuste("bolsas.avisoLibres") == 4, "el umbral de fábrica cambió")
end)

---------------------------------------------------------------------------
PASO("P2: la barra, /alfa xp, Hoy y Rutas dicen la misma XP por hora", function()
  local X = N.Experiencia
  REVISA(X and X.Ritmo and X.Reiniciar, "falta N.Experiencia (la única cuenta)") if not (X and X.Ritmo) then return end
  local xp, enVuelo = 1000, false
  CON(_G, { UnitXP = function() return xp end, UnitXPMax = function() return 400000 end, UnitLevel = function() return 20 end,
    GetXPExhaustion = function() return 0 end, UnitOnTaxi = function() return enVuelo end, GetMaxPlayerLevel = function() return 60 end }, function()
    X.Reiniciar()
    local function jugar(min, porMin, vuelo)
      enVuelo = vuelo
      for _ = 1, min * 2 do
        NOW = NOW + 30
        if porMin > 0 then xp = xp + porMin / 2 FIRE_EVENT("PLAYER_XP_UPDATE", "player") end
        RUN_TIMERS(1)
      end
    end
    jugar(20, 300, false)
    jugar(10, 0, true)
    enVuelo = false
    local barra = Co.Info and Co.Info.XPHora and Co.Info.XPHora()
    local d = Co.Experiencia and Co.Experiencia.Datos and Co.Experiencia.Datos()
    local e = In.Sesion and In.Sesion.Estado and In.Sesion.Estado()
    local Rn = NS_OF("Alfa_Rutas").Nivel
    local rutas = Rn and Rn.XPPorHora and Rn.XPPorHora()
    local f = function(v) return v and tostring(math.floor(v + 0.5)) or "—" end
    print(("MEDIDA XP/h tras 20 min cazando y 10 en grifo: barra %s · /alfa xp %s · Hoy %s · Rutas %s"):format(
      f(barra), f(d and d.rate), f(e and e.ritmo), f(rutas)))
    local vals = { barra, d and d.rate, e and e.ritmo, rutas }
    local lo, hi = math.huge, -math.huge
    for _, v in ipairs(vals) do
      REVISA(type(v) == "number", "un lugar de Alfa no dice la XP por hora")
      if type(v) == "number" then lo, hi = math.min(lo, v), math.max(hi, v) end
    end
    REVISA(hi - lo <= 2, ("dicen números distintos: de %d a %d XP/h"):format(lo, hi))
    REVISA(lo > 16000 and hi < 19500, "volar te bajó el ritmo (cazando a 18 000 XP/h): " .. tostring(lo))
    -- «Empezar la sesión de cero» (Comodidades > Pantalla > Experiencia) se ve.
    local boton
    for _, sec in ipairs(Co.Opciones.Secciones()) do
      for _, c in ipairs(sec[4]) do if c.kind == "button" and c.label == "Empezar la sesión de cero" then boton = c end end
    end
    REVISA(boton and boton.onClick, "no está «Empezar la sesión de cero»")
    lineas = {}
    if boton then boton.onClick() end
    local dijo = false
    for _, l in ipairs(lineas) do if l:find("empieza de cero", 1, true) then dijo = true end end
    REVISA(dijo, "«Empezar la sesión de cero» no dice nada")
    REVISA(X.Sesion().xp == 0, "la cuenta única no empezó de cero")
    jugar(3, 300, false)
    local b2, d2, e2 = Co.Info.XPHora(), Co.Experiencia.Datos(), In.Sesion.Estado()
    print(("MEDIDA 3 min después de reiniciar: barra %s · /alfa xp %s · Hoy %s"):format(f(b2), f(d2 and d2.rate), f(e2 and e2.ritmo)))
    REVISA(b2 and d2 and e2 and math.abs(b2 - d2.rate) <= 2 and math.abs(b2 - (e2.ritmo or 0)) <= 2, "tras reiniciar no dicen lo mismo")
  end)
end)

PASO("P2: con el nivel y la XP en secreto (combate, mazmorras), la cuenta no truena", function()
  local X = N.Experiencia
  if not (X and X.Ritmo) then return end
  local antes = #ERRORS
  SECRETOS_PRENDER({ "UnitLevel", "UnitXP", "UnitXPMax", "UnitIsAFK", "UnitOnTaxi" })
  for _ = 1, 6 do
    NOW = NOW + 30
    FIRE_EVENT("PLAYER_XP_UPDATE", "player")
    RUN_TIMERS(1)
    pcall(X.Ritmo)
  end
  local ok, err = pcall(function() return Co.Info.XPHora(), In.Sesion.Estado(), Co.Experiencia.Datos() end)
  SECRETOS_APAGAR()
  REVISA(ok, "leer la XP por hora con secretos tronó: " .. tostring(err))
  REVISA(#ERRORS == antes, "la cuenta de experiencia tronó con un valor secreto")
end)

---------------------------------------------------------------------------
PASO("P3: «Ponte esto» con un solo interruptor que sí apaga", function()
  local E0 = N.Equipo
  N.Equipo = {
    Activo = function() return true end, EsMejora = function() return true, nil, 12 end,
    Comparar = function() return { ranura = 5 } end, Flecha = function() return true end,
  }
  local orig = C_Item.GetItemInfoInstant
  C_Item.GetItemInfoInstant = function(x) return idDe(x), "Armadura", "Cuero", "INVTYPE_CHEST", 134400, 4, 2 end
  local function llega(id, s)
    B[0][s] = { itemID = id, stackCount = 1, quality = 2, hyperlink = "|cff1eff00|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" }
    FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(3)
  end
  local function ponte() local n = 0 for _, a in ipairs(avisos) do if a.titulo == "Ponte esto" then n = n + 1 end end return n end
  poner(8)
  FIRE_EVENT("BAG_UPDATE_DELAYED") RUN_TIMERS(3)
  avisos = {}
  N.PonerAjuste("qol.wearOffer", false)
  RUN_TIMERS(1)
  llega(7002, 12)
  REVISA(ponte() == 0, "apagaste «Ofrecerme piezas mejores» y siguió saliendo «Ponte esto»")
  -- Sin el módulo Comodidades (el respaldo de Bolsas): respeta «Esta no».
  N.PonerAjuste("qol.wearOffer", nil)
  AlfaCharDB.qol = AlfaCharDB.qol or {}
  AlfaCharDB.qol.wearDeclined = AlfaCharDB.qol.wearDeclined or {}
  AlfaCharDB.qol.wearDeclined[7003] = true
  CON(_G, { AlfaComodidades = { Marca = function() return nil end, LoProtege = function() return false end } }, function()
    N.Emitir("SETTING_CHANGED", "qol.wearOffer", true)
    RUN_TIMERS(1)
    avisos = {}
    llega(7003, 13)
    REVISA(ponte() == 0, "una pieza a la que dijiste «Esta no» se volvió a ofrecer")
  end)
  -- Un solo interruptor en las dos páginas.
  local spec = N.ModuloPorId("bolsas")
  local tiene = false
  for _, c in ipairs(spec and spec.controles or {}) do if c.key == "qol.wearOffer" then tiene = true end end
  REVISA(tiene, "Bolsas no usa el mismo interruptor que Comodidades (qol.wearOffer)")
  N.Equipo = E0
  C_Item.GetItemInfoInstant = orig
  poner(8)
  FIRE_EVENT("BAG_UPDATE_DELAYED") RUN_TIMERS(3)
end)

---------------------------------------------------------------------------
PASO("P6: las pistas de los gestos, pocas veces y sin estorbar", function()
  REVISA(type(N.Pista) == "function" and type(N.PistaAprendida) == "function", "falta N.Pista") if not N.Pista then return end
  REVISA(N.Pista("prueba.gesto", 2, "a") and N.Pista("prueba.gesto", 2, "a"), "la pista no sale en su ocasión")
  REVISA(N.Pista("prueba.gesto", 2, "b") and not N.Pista("prueba.gesto", 2, "c"), "la pista sale más veces de las que debe")
  N.PistaAprendida("prueba.gesto")
  REVISA(not N.Pista("prueba.gesto", 2, "d"), "un gesto aprendido sigue con pista")
  -- El candado: en el globo de un objeto de tus bolsas.
  local Cd = Bo.Candado
  local dueno = { GetBagID = function() return 0 end }
  local g = globo(dueno)
  REVISA(Cd and Cd.Pista and Cd.Pista(g) and g:Tiene("Alt+clic derecho: candado"), "el globo de tus bolsas no enseña el candado")
  local gBanco = globo({ GetBagID = function() return -1 end })
  REVISA(not (Cd and Cd.Pista and Cd.Pista(gBanco)), "la pista del candado sale fuera de tus bolsas")
  -- Alt+clic en el comerciante: en el globo de lo que vende.
  MF:Show()
  FIRE_EVENT("MERCHANT_SHOW")
  RUN_TIMERS(1)
  local Pi = NS_OF("Alfa_Comercio").Pila
  local gm = globo(rawget(_G, "MerchantItem1ItemButton"))
  REVISA(Pi and Pi.Pista and Pi.Pista(gm) and gm:Tiene("Alt+clic: una pila"), "el globo del comerciante no enseña Alt+clic")
  -- Mayús al hablar: en la línea de «Vendí…» de la venta sola.
  TIEMPO(4)
  local venta
  for _, l in ipairs(lineas) do if limpio(l):find("Vendí", 1, true) then venta = limpio(l) end end
  print("MEDIDA línea de la venta: " .. tostring(venta))
  REVISA(venta and venta:find("Mayús al hablar", 1, true), "la línea de «Vendí…» no enseña Mayús")
  MF:Hide()
  FIRE_EVENT("MERCHANT_CLOSED")
  RUN_TIMERS(2)
  poner(8)
end)

PASO("P7: Pesca sin controles dobles", function()
  local spec = N.ModuloPorId("pesca")
  local veces = {}
  for _, c in ipairs(spec and spec.controles or {}) do if c.key then veces[c.key] = (veces[c.key] or 0) + 1 end end
  local dobles = {}
  for k, n in pairs(veces) do if n > 1 then dobles[#dobles + 1] = k end end
  table.sort(dobles)
  print("MEDIDA controles dobles en Pesca: " .. #dobles)
  REVISA(#dobles == 0, "Pesca declara dos veces: " .. table.concat(dobles, ", "))
  for _, c in ipairs(spec and spec.controles or {}) do
    if c.key == "pesca.barraVertical" then REVISA(c.child, "«Barra vertical» no es hija de la barra") end
    if c.key == "pesca.barra" then REVISA(tostring(c.search):find("barra", 1, true), "«barra» ya no encuentra la barra de pesca") end
  end
end)

PASO("P8: el minimapa de Alfa se pregunta en la configuración", function()
  local fila
  for _, p in ipairs(Bv.PantallasDeAjustes and Bv.PantallasDeAjustes() or {}) do
    for _, gr in ipairs(p.grupos) do for _, f in ipairs(gr.filas) do if f.clave == "comodidades.minimapa" then fila = f end end end
  end
  REVISA(fila, "el asistente no pregunta por el minimapa de Alfa")
  local extra = false
  for _, x in ipairs(Bv.EXTRAS or {}) do if x[1] == "minimapa" then extra = true end end
  REVISA(extra, "el minimapa no sale entre tus extras")
  REVISA(N.AjusteDeFabrica("comodidades.minimapa") == true, "cambió el valor de fábrica del minimapa")
end)

---------------------------------------------------------------------------
-- Contenido nuevo, con datos de banco con la forma del contrato del equipo 1
-- (docs/notas-1.5.7/datos.md, «Contenido nuevo»).
---------------------------------------------------------------------------
local destinos = {}
local VIAJE = { Destino = function(map, x, y, nombre) destinos[#destinos + 1] = { map, x, y, nombre } return true end }
local BOLSAS = { [5001] = 6, [5002] = 8, [5003] = 10, [5004] = 12 }
local AD_BANCO = {
  Listo = function() return true end, ObjetosListos = function() return true end,
  Bolsas = function() return { 5001, 5002, 5003, 5004 } end,
  Bolsa = function(id)
    local c = BOLSAS[id] if not c then return nil end
    return { id = id, casillas = c, calidad = 1, nivel = 0, vende = (id == 5002 or id == 5003) and { 9001 } or {},
      recetas = id == 5004 and { 7001 } or {}, misiones = {}, elegir = {} }
  end,
  Objeto = function(id) return { id = id, compra = ({ [5002] = 2500, [5003] = 7500 })[id] or 0, casillas = BOLSAS[id] } end,
  Receta = function(h) return h == 7001 and { hechizo = 7001, objeto = 5004, oficio = 197, rango = 150 } or nil end,
  MasCercano = function(l) return { ref = l[1], map = 1429, x = 0.42, y = 0.65, zona = 12 } end,
  Nombre = function(tipo, id)
    if tipo == "pnj" then return ({ [9001] = "Mercader de prueba", [9100] = "Maestra de armas de prueba" })[id] end
    if tipo == "area" then return "Bosque de Elwynn" end
  end,
  MaestrosDeArmas = function()
    return { { npc = 9100, armas = {
      { linea = 136, hechizo = 227, ensena = 1000, costo = 1000, nivel = 1, clases = 1 + 16 + 128 },
      { linea = 54, hechizo = 198, ensena = 1001, costo = 1000, nivel = 1, clases = 1 + 2 },
      { linea = 228, hechizo = 5009, ensena = 1002, costo = 1000, nivel = 1, clases = 16 + 128 },
    } } }
  end,
  QuienEnsenaArma = function(linea) return { { npc = 9100, costo = 1000, nivel = 1, ensena = 1000, hechizo = 227 } } end,
}
local TAMANOS = { [0] = 16, 6, 6, 8, 10 }

PASO("C3: tu siguiente bolsa, con los números de tus bolsas y de los datos", function()
  local Sg = Bo.Siguiente
  REVISA(Sg and Sg.Calcular, "falta «Tu siguiente bolsa» (Bolsas/Siguiente.lua)") if not (Sg and Sg.Calcular) then return end
  CON(C_Container, { GetContainerNumSlots = function(b) return TAMANOS[b] or 0 end }, function()
  CON(AlfaDatos, AD_BANCO, function()
  CON(N.Viaje, VIAJE, function()
    Sg.Olvidar()
    local r = Sg.Calcular(false)
    REVISA(r and r.chica == 6, "no ve que tu bolsa más chica es de 6: " .. tostring(r and r.chica))
    REVISA(r and r.mejor and r.mejor.item == 5002 and r.mejor.como == "comprar" and r.mejor.costo == 2500,
      "la que la mejora por menos no es la de 8 casillas del comerciante: " .. tostring(r and r.mejor and r.mejor.item))
    local t = r and Sg.Texto(r) or ""
    print("MEDIDA tu siguiente bolsa: " .. t)
    REVISA(t:find("16, 6, 6, 8 y 10", 1, true) and t:find("Mercader de prueba", 1, true), "el texto no dice tus bolsas ni quién la vende: " .. t)
    local llevar, lista = Sg.Botones(r and r.mejor)
    REVISA(llevar and llevar.texto == "Llévame" and lista and lista.texto == "Agregar a mi lista", "no ofrece «Llévame» y «Agregar a mi lista»")
    destinos = {}
    if llevar then llevar.alClic() end
    REVISA(#destinos == 1 and destinos[1][1] == 1429, "«Llévame» no puso la flecha al comerciante")
    -- Se llenan seguido: el aviso ofrece crecer.
    local d = N.DatosPersonaje("bolsas")
    d.llenas = { time() - 3600 }
    rawset(N, "dichosSesion", {})
    NOW = NOW + 700
    cambian(8)
    avisos = {}
    cambian(2)
    local _, a = deBolsas()
    -- (1.9.8: crecer va primero; antes era el segundo botón)
    REVISA(a and a.accion and a.accion.texto == "Tu siguiente bolsa" and a.acciones and a.acciones[1] and a.acciones[1].texto ~= "Tu siguiente bolsa",
      "con las bolsas llenas por 2.ª vez en la semana, el aviso no ofrece «Tu siguiente bolsa»")
    REVISA(a and tostring(a.texto):find("Se llenan seguido", 1, true), "el aviso no dice que se llenan seguido")
    cambian(8)
  end)
  end)
  end)
end)

PASO("C2: tus armas, la que va baja y quién te enseña la que falta", function()
  local Ar = rawget(_G, "AlfaArmas")
  REVISA(Ar and Ar.Tuyas and Ar.Baja, "falta «Tus armas» (Inicio/Armas.lua)") if not (Ar and Ar.Tuyas) then return end
  local mano = 6000
  local SKILL = {
    { isHeader = true, skillName = "Habilidades de armas" },
    { skillID = 54, rank = 45, maxRank = 150, skillName = "Mazas" },
    { skillID = 43, rank = 140, maxRank = 150, skillName = "Espadas" },
    { skillID = 186, rank = 50, maxRank = 75, skillName = "Minería" },
  }
  local SUB = { [6000] = 4, [6001] = 7 }
  CON(_G, {
    C_SkillInfo = { GetNumSkillLines = function() return #SKILL end, GetSkillLineInfo = function(i) return SKILL[i] end,
      GetSkillLineInfoByID = function(id) return ({ [136] = { skillName = "Bastones" } })[id] end },
    GetInventoryItemID = function(u, s) if s == 16 then return mano end end,
    UnitClass = function() return "Guerrero", "WARRIOR", 1 end,
  }, function()
  CON(C_Item, { GetItemInfoInstant = function(x) local id = idDe(x) return id, "Arma", "x", "INVTYPE_WEAPON", 134400, SUB[id] and 2 or 4, SUB[id] or 0 end }, function()
  CON(AlfaDatos, AD_BANCO, function()
  CON(N.Viaje, VIAJE, function()
    local tuyas = Ar.Tuyas()
    REVISA(#tuyas == 2 and tuyas[1].linea == 54, "tus armas no salen con la de la mano primero (y sin los oficios)")
    local b = Ar.Baja()
    REVISA(b and b.linea == 54, "no ve que tus mazas van bajas (45/150)")
    local tb = b and Ar.TextoBaja(b) or ""
    REVISA(tb:find("Mazas 45/150", 1, true), "no dice «Mazas 45/150»: " .. tb)
    local Fi = In.Ficha
    local dF = Fi and Fi.Datos()
    local sigue = dF and Fi.LoQueSigue(dF) or {}
    local hay = false
    for _, s in ipairs(sigue) do if tostring(s.texto):find("Mazas 45/150", 1, true) then hay = true end end
    REVISA(hay, "tu ficha no dice en «Lo que sigue» que tus mazas van bajas")
    -- La que falta (bastones: para guerrero; las varitas no) y quién te la enseña.
    local faltan = Ar.TeFaltan(false)
    REVISA(#faltan == 1 and faltan[1].linea == 136, "las armas que te faltan no son las de tu clase: " .. #faltan)
    local m = Ar.QuienEnsena(136, false)
    local tm = m and Ar.TextoMaestro(m, 136) or ""
    print("MEDIDA tus armas: " .. tb .. " · " .. tm)
    REVISA(tm:find("Bastones", 1, true) and tm:find("Maestra de armas de prueba", 1, true), "no dice quién te enseña bastones: " .. tm)
    destinos = {}
    Ar.Llevar(136)
    REVISA(#destinos == 1, "«Llévame» no puso la flecha al maestro de armas")
    -- Al cambiar a las mazas, un aviso tranquilo (uno por arma al día).
    mano = 6001
    FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16) RUN_TIMERS(2)
    avisos = {}
    mano = 6000
    FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16) RUN_TIMERS(2)
    mano = 6001
    FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16) RUN_TIMERS(2)
    mano = 6000
    FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16) RUN_TIMERS(2)
    local n = 0
    for _, a in ipairs(avisos) do if a.titulo == "Tus armas" then n = n + 1 end end
    REVISA(n == 1, "al cambiar a las mazas salieron " .. n .. " avisos de «Tus armas» (debía ser uno)")
    -- Tu ficha se pinta con la sección (y nada se sale de su caja: prueba_letras).
    if Fi and Fi.Abrir then
      Fi.Abrir("yo")
      TIEMPO(1)
      local v = Fi.Ventana()
      REVISA(v and v:IsShown(), "la ficha no abrió")
      if v then v:Hide() end
    end
  end)
  end)
  end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
