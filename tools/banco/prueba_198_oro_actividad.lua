-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8 (5): tu oro por hora con lo que recoges, por actividad y marcado como estimado.
--
-- «Su hora» solo contaba monedas: minar parecía no dejar nada, y la vuelta de oro se ofrecía de más porque comparaba un lugar
-- con todo su botín contra tus monedas solas. Aquí se juega una tarde: misiones, caza, vetas, pesca y una mazmorra.
--   A1  las cinco actividades tienen su oro por hora, con lo recogido y las monedas (antes, 0 de 5)
--   A2  un precio de la subasta de poca confianza no cuenta: vale lo del comerciante
--   A3  lo que después vendes no se cuenta dos veces
--   A4  con poco tiempo medido no se dice nada: ni en el plan ni en «Para ti»
--   A5  el plan de la montura dice en una línea lo que más te deja, y sus horas no suman tus ventas otra vez
--   A6  la vuelta de oro compara lo mismo a los dos lados
--   A7  «Para ti» ordena y dice con esa cifra, y nunca compara una con botín contra otra sin él
--   A8  se guardan 14 días, y lo guardado antes de la 1.9.8 se queda como está
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.8 oro por actividad")
local N = R170.Entrar()
local Ru, Co = R170.Ru, NS_OF("Alfa_Comercio")
local Sh, Pl, Vo, Pt = N.SuHora, Ru.Planes, Ru.VueltaOro, Ru.ParaTi
if not REVISA(Sh.OroEstimado and Sh.Botin, "«Su hora» no cuenta lo que recoges") then PRUEBA_FIN() return end
local fmt = string.format
LOOT_ITEM_SELF = "Recibes botín: %s."
LOOT_ITEM_SELF_MULTIPLE = "Recibes botín: %sx%d."

-- Precios: la mena (3 días vistos), el pez (2), el colmillo (uno solo: poca confianza). Lo demás, al comerciante.
local MENA, PEZ, COLMILLO, TELA = 990001, 990002, 990003, 990004
local CLASE = { [MENA] = 7, [PEZ] = 7, [COLMILLO] = 15, [TELA] = 7 }
local SUB = { [MENA] = 7, [PEZ] = 8, [COLMILLO] = 0, [TELA] = 5 }
local BRUTO, DIAS = { [MENA] = 2000, [PEZ] = 1000, [COLMILLO] = 50000 }, { [MENA] = 3, [PEZ] = 2, [COLMILLO] = 1 }
local info, precio, vistos = Co.InfoObjeto, Co.PrecioSubasta, Co.DiasVistos
Co.InfoObjeto = function(id) if CLASE[id] then return { venta = 100, clase = CLASE[id], subclase = SUB[id], calidad = 1, ligado = 0 } end return info(id) end
Co.PrecioSubasta = function(id) if CLASE[id] then if BRUTO[id] then return BRUTO[id], Co.Ahora() - 3600, 20, "prueba" end return nil end return precio(id) end
Co.DiasVistos = function(id, ...) if DIAS[id] then return DIAS[id] end return vistos(id, ...) end
local NETO = Co.Valor(MENA).neto

local pos = { x = 1000, mapa = 1417 }
local dentro, pesca, fuente = false, false, nil
local mp, mpm = N.MiPosicion, N.MiPosicionMundo
N.MiPosicion = function() return pos.mapa, 50, 50 end
N.MiPosicionMundo = function() return 0, pos.x, 2000 end
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
GetInstanceInfo = function() if dentro then return "Minas", "party", 1, "Normal", 5, 0, false, 36 end return "Azeroth", "none", 0, "", 0, 0, false, 0 end
IsFishingLoot = function() return pesca end
GetLootSourceInfo = function() return fuente, 1 end
GetNumLootItems = function() return fuente and 1 or 0 end
GetLootSlotLink = function() return nil end
local relojito, extra = GetTime, 0
GetTime = function() return relojito() + extra end
local function ratos(n, fn)
  for i = 1, n do extra = extra + Sh.CADA pos.x = pos.x + 10 if fn then fn(i) end Sh.Tic() end
end
local function recibe(id, n)
  local link = "|cffffffff|Hitem:" .. id .. "::|h[x]|h|r"
  FIRE_EVENT("CHAT_MSG_LOOT", n > 1 and LOOT_ITEM_SELF_MULTIPLE:format(link, n) or LOOT_ITEM_SELF:format(link))
end
local function abre(guid, id, n)
  fuente = guid FIRE_EVENT("LOOT_READY", true) fuente = nil FIRE_EVENT("LOOT_OPENED", true) FIRE_EVENT("LOOT_CLOSED")
  recibe(id, n)
end
local function pantalla() extra = extra + 100 FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) end
local function pelea() FIRE_EVENT("PLAYER_REGEN_DISABLED") extra = extra + 5 FIRE_EVENT("PLAYER_REGEN_ENABLED") end
local OBJ, BICHO = "GameObject-0-1-1-1-1731-000ABC", "Creature-0-1-1-1-1-1"
local function hacer(que, n)
  extra = extra + 100
  if que == "mazmorra" then dentro = true pantalla() else Sh.Tic() end
  ratos(n, function(i)
    if que == "misiones" and i % 4 == 1 then FIRE_EVENT("QUEST_ACCEPTED", 1) N.Emitir("ALFA_ORO", 1000, "mision", 0)
    elseif que == "caza" and i % 4 == 1 then pelea() abre(BICHO, TELA, 2) N.Emitir("ALFA_ORO", 300, "botin", 0)
    elseif que == "juntar" and i % 4 == 1 then
      if i % 8 == 1 then pelea() extra = extra + 1 end -- (un bicho junto a la veta, y luego la veta)
      abre(OBJ, MENA, 3)
    elseif que == "pescar" and i % 2 == 1 then pesca = true abre(OBJ, PEZ, 1) pesca = false
    elseif que == "mazmorra" then if i % 4 == 1 then pelea() recibe(TELA, 1) N.Emitir("ALFA_ORO", 900, "botin", 0) end end
  end)
  if que == "mazmorra" then dentro = false pantalla() end
end
local function limpio() Sh.Olvidar() extra = extra + 5000 Sh.Tic() end

limpio()
local CINCO = { "misiones", "caza", "juntar", "pescar", "mazmorra" }
PASO("A1: las cinco actividades, con lo que recoges", function()
  for _, a in ipairs(CINCO) do hacer(a, 130) end
  local con = 0
  for _, a in ipairs(CINCO) do
    local r = Sh.OroEstimado(a)
    if r and r.medido and r.porHora > 0 then con = con + 1 end
    print(fmt("MEDIDA %s: %d s, %d de monedas, %d de botín, %d por hora (solo monedas: %d)", a, r and r.seg or 0, r and r.monedas or 0,
      r and r.botin or 0, r and r.porHora or 0, r and r.monedas / r.seg * 3600 or 0))
  end
  print(fmt("KPI actividades con su oro por hora completo: %d de 5", con))
  REVISA(con == 5, "solo " .. con .. " de 5 actividades tienen su oro")
  local j = Sh.OroEstimado("juntar")
  REVISA(j and j.botin == 33 * 3 * NETO, "33 vetas de 3 menas valen " .. 33 * 3 * NETO .. " y se contó " .. tostring(j and j.botin))
  REVISA(Sh.OroEstimado("misiones").botin == 0, "las misiones se quedaron con botín de otra cosa")
  REVISA(Sh.MejorOro() == "juntar", "lo que más deja salió " .. tostring(Sh.MejorOro()))
  local t, s = Sh.OroEstimado(), 0
  for _, k in ipairs(Sh.ORO_CLAVES) do local r = Sh.OroEstimado(k) s = s + (r and r.seg or 0) end
  REVISA(t.seg == s and t.seg == Sh.RitmoTotal().seg, "el tiempo no es el mismo que el de «Su hora»: " .. t.seg .. " y " .. Sh.RitmoTotal().seg)
end)

PASO("A2: un precio visto una sola vez no cuenta", function()
  REVISA(Co.Valor(COLMILLO).neto > 40000 and Co.ValorSeguro(COLMILLO) == 100, "el valor seguro del colmillo: " .. tostring(Co.ValorSeguro(COLMILLO)))
  local antes = Sh.OroEstimado("caza").botin
  hacer("caza", 1)
  local b = Sh.OroEstimado("caza").botin
  pelea() abre(BICHO, COLMILLO, 1) ratos(1)
  REVISA(Sh.OroEstimado("caza").botin - b == 100, "sumó " .. (Sh.OroEstimado("caza").botin - b) .. " por algo sin precio confiable")
  REVISA(b - antes == 200, "la tela: " .. (b - antes))
end)

PASO("A3: lo que vendes después ya estaba contado", function()
  hacer("caza", 1)
  local a, m = Sh.OroEstimado(), Sh.RitmoTotal().cobre
  N.Emitir("ALFA_ORO", 50000, "comerciante", 0)
  N.Emitir("ALFA_ORO", 70000, "subasta", 0, "subasta")
  ratos(1)
  local b = Sh.OroEstimado()
  REVISA(Sh.RitmoTotal().cobre == m + 50000, "la cuenta de siempre dejó de ver la venta")
  REVISA(a.monedas + a.botin == b.monedas + b.botin, "la venta se contó otra vez: " .. (b.monedas + b.botin - a.monedas - a.botin))
end)

local function plan() return Pl.TextoListo40(Pl.Listo40(), 2) end
local function sinColor(t) return (tostring(t):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local dinero = 200000
GetMoney = function() return dinero end
PASO("A5: el plan de la montura dice lo que más te deja", function()
  local r = Pl.Listo40()
  local t = sinColor(plan())
  print("PLAN: " .. t)
  REVISA(r.estimado and r.estimado.actividad == "juntar", "no sabe qué te deja más")
  REVISA(t:find("Lo que más te deja: juntar minerales o hierbas, unos ", 1, true) and t:find("(estimado)", 1, true), "no lo dice, o no dice que es estimado")
  REVISA(select(2, t:gsub("Lo que más", "")) <= 2, "lo dice dos veces")
  -- tus ventas de la semana no se suman a una cifra que ya trae lo que vendes
  local semana = AlfaComercio.Semana
  AlfaComercio.Semana = function() return { vendido = 5000000 } end
  local r2 = Pl.Listo40()
  AlfaComercio.Semana = semana
  local mejor = math.max(r2.ritmo, r2.estimado.oroHora)
  REVISA(math.abs(r2.horasPlan - math.max(0, r2.falta - r2.venta - (r2.banco and r2.banco.bajo or 0)) / mejor) < 0.01, "las horas suman tus ventas dos veces")
  dinero = 99999999
  REVISA(not plan():find("Lo que más te deja", 1, true), "con el oro completo sigue diciéndolo")
  dinero = 200000
end)

PASO("A6: la vuelta de oro compara lo mismo a los dos lados", function()
  local H = Ru.Hacer
  local oro, alDia, enInst = H.Oro, H.MiradaAlDia, IsInInstance
  IsInInstance = function() return false, "none" end
  H.MiradaAlDia = function() return true end
  local lugar = { segundos = 60, map = 1417, x = 0.5, y = 0.45 }
  local ph = 0
  H.Oro = function() return { titulo = "Ogros", porHora = ph, cifra = Ru.Oro.Cifra(ph), lugar = lugar } end
  local mio, monedas = Sh.OroEstimado().porHora, Sh.OroEstimado().monedas / Sh.OroEstimado().seg * 3600
  ph = math.floor(mio * 1.5)
  print(fmt("MEDIDA sacas %d por hora (%d en monedas); un lugar de %d", mio, monedas, ph))
  REVISA(ph > monedas * 2 and not Vo.Cerca(), "ofrece un lugar que no llega al doble de lo que sacas")
  ph = math.floor(mio * 2.2)
  local o, m = Vo.Cerca()
  REVISA(o and math.abs(m - mio) < 1, "no ofrece uno del doble: " .. tostring(m))
  lugar.seguro = math.floor(mio)
  REVISA(not Vo.Cerca(), "ofrece un lugar cuyo doble sale de un precio sin confianza")
  lugar.seguro = nil
  local d = N.DatosPersonaje("suhora")
  local g = d.oro
  d.oro = nil
  local _, por = Vo.Cerca()
  REVISA(por == "medir", "sin lo tuyo medido compara igual: " .. tostring(por))
  d.oro = g
  H.Oro, H.MiradaAlDia, IsInInstance = oro, alDia, enInst
end)

PASO("A6b: la cuenta de un lugar trae su cifra segura", function()
  local suelta, listo = AlfaDatos.SueltaDe, AlfaDatos.BotinListo
  AlfaDatos.BotinListo = function() return true end
  AlfaDatos.SueltaDe = function() return { objetos = { { id = COLMILLO, pct = 10, min = 1, max = 1 }, { id = MENA, pct = 10, min = 1, max = 1 } } } end
  local ph, _, _, _, seguro = Ru.Oro.Valor({ base = 1000, pnj = { 1 } }, 38)
  AlfaDatos.SueltaDe, AlfaDatos.BotinListo = suelta, listo
  REVISA(ph > seguro and seguro == math.floor(1000 + 80 * 0.1 * (NETO - 100) + 0.5), "la cifra segura salió " .. tostring(seguro) .. " de " .. tostring(ph))
end)

PASO("A7: «Para ti» con esa cifra", function()
  Pt.Pedir() R170.Correr(function() return Pt.Estado() == "listo" end)
  local l = Pt.Lista("oro") or {}
  local con, maz, caza = 0, nil, nil
  for i, f in ipairs(l) do
    if f.suHora and f.suHora.oroEst then con = con + 1 end
    if f.tipo == "mazmorra" and not maz then maz = i elseif f.tipo == "oro" then caza = i end
  end
  print(fmt("MEDIDA «Mazmorras y oro»: %d de %d con su oro estimado", con, #l))
  REVISA(#l > 0 and con == #l, "hay renglones sin tu oro: " .. con .. " de " .. #l)
  local f = maz and l[maz]
  if REVISA(f, "sin mazmorra que probar") then
    local mo, ca = Sh.OroEstimado("mazmorra").porHora, Sh.OroEstimado("caza").porHora
    REVISA(not caza or (mo > ca) == (maz < caza), "no va primero la que más deja")
    N.Emitir("SHOW_OPTIONS", "parati") R170.Correr()
    Ru.ParaTiUI.filtros.alCambiar("oro") RUN_TIMERS(2)
    local fila = Ru.ParaTiUI.lista.filas[maz]
    local globo = fila and fila.Ir and (fila.Ir.alfaInfoTexto or fila.Ir.alfaInfo) or ""
    if type(globo) == "table" then globo = globo.texto or globo[2] or "" end
    print("GLOBO: " .. sinColor(globo):gsub("\n", " / "))
    REVISA(tostring(globo):find("contando lo que recoges (estimado)", 1, true), "el globo no dice tu oro en mazmorras")
  end
  -- la caza sin medir: ninguna se compara con botín
  local d = N.DatosPersonaje("suhora")
  for _, dia in pairs(d.oro) do dia.caza = nil end
  for _, x in ipairs(Pt.Lista("oro") or {}) do if x.tipo == "oro" then REVISA(x.suHora and not x.suHora.oroEst and x.suHora.oroHora, "la caza sin medir trae cifra") end end
end)

PASO("A4: con poco tiempo medido, nada", function()
  limpio()
  hacer("juntar", 40)
  local r = Sh.OroEstimado("juntar")
  REVISA(r and not r.medido and r.falta > 0, "con 10 min ya lo da por medido")
  REVISA(Sh.MejorOro() == nil and not plan():find("Lo que más te deja", 1, true), "con 10 min ya dice qué te deja más")
  hacer("juntar", 100)
  REVISA(Sh.OroEstimado("juntar").medido and Sh.MejorOro() == nil, "con una sola actividad medida dice que es la que más deja")
end)

PASO("A8: lo guardado es chico y lo de antes no se toca", function()
  Sh.Olvidar()
  local d = N.DatosPersonaje("suhora")
  d.v, d.dias, d.zonas = 1, { ["20261220"] = { misiones = { s = 7200, x = 100, c = 50000 } } }, {}
  REVISA(Sh.OroEstimado() == nil and Sh.Ritmo("misiones").cobre == 50000, "lo de antes de la 1.9.8 salió como estimado")
  local fecha, dia = date, 0
  date = function(f, ...) if f == "%Y%m%d" and select("#", ...) == 0 then return tostring(20261201 + dia) end return fecha(f, ...) end
  Sh.Tic()
  for i = 1, 20 do dia = i hacer("caza", 2) end
  date = fecha
  local n = 0
  for _ in pairs(N.DatosPersonaje("suhora").oro) do n = n + 1 end
  REVISA(n == Sh.DIAS, "guarda " .. n .. " días")
  REVISA_GUARDADO("oro por actividad")
end)
Sh.Olvidar()
N.MiPosicion, N.MiPosicionMundo, GetTime = mp, mpm, relojito
Co.InfoObjeto, Co.PrecioSubasta, Co.DiasVistos = info, precio, vistos
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
