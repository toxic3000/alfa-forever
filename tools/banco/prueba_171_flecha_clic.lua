-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.7.1: el clic en la flecha va a lo más cercano y lo selecciona.
--
-- Toxic, 11/12: «si ya llegué a la zona donde hay que matar a los monstruos, que te seleccione el bicho o el objeto más
-- cercano; le dabas un clic y se reseteaba». Las metas de la guía no traen una lista de lugares (`spots`), así que el clic
-- en la flecha no hacía nada. Ahora (AlfaGuia.OtroPunto, MotorFlecha.lua) va al más cercano de lo que falta; el segundo
-- clic, al que sigue; y cerca, el botón seguro de encima (Comodidades/BlancoFlecha.lua) lo selecciona.
PRUEBA_AREA("1.7.1 clic en la flecha")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, PRINCESA = 303, 642
T.metas[GUERRA] = { { "Enano Hierro Negro", 3, 15 }, { "Saboteador Hierro Negro", 0, 5 }, { "Tunelador Hierro Negro", 0, 5 }, { "Demoledor Hierro Negro", 5, 5 } }
T.metas[PRINCESA] = { { "Piedra de la princesa", 2, 12, "item" } }
local N = T.Entrar()
local Ru = T.Ru
local G, Rs, V, AD = Ru.Guia, Ru.Rastreador, N.Viaje, AlfaDatos
Rs.Mostrar()
local Cl = N.Cliente
do -- (los nombres los da el juego; aquí, a mano)
  local NOMBRES = { [1051] = "Enano Hierro Negro", [1052] = "Saboteador Hierro Negro", [1053] = "Tunelador Hierro Negro", [1054] = "Demoledor Hierro Negro", [1074] = "Motley Garmason" }
  local de = AD.Nombre
  AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and NOMBRES[id] then return NOMBRES[id] end return de(tipo, id, ...) end
end

local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local function lugares(refs)
  local out = {}
  for _, r in ipairs(refs) do for _, p in ipairs(AD.Mundo(r)) do out[#out + 1] = { c = p.c, x = p.wx, y = p.wy, ref = r } end end
  return out
end
local function dist(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function destino()
  local t = V.DestinoActual()
  if not t then return nil end
  local c, x, y = Cl.MapaAMundo(t.map, t.x, t.y)
  return { c = c, x = x, y = y }
end
-- el más cercano a un punto, a más de `desde` yardas (el que pisas no cuenta)
local function cercano(lista, x, y, desde)
  local m, dm
  for _, p in ipairs(lista) do local d = dist(p, x, y) if d > (desde or 8) and (not dm or d < dm) then m, dm = p, d end end
  return m, dm
end
local function pararEn(c, x, y)
  local m, p = C_Map.GetMapPosFromWorldPos(c, CreateVector2D(x, y))
  T.Ir(m, p.x, p.y)
  TIEMPO(0.5)
end
-- el clic de verdad: el marco que está arriba en el centro de la flecha
local function centro()
  local l, b, w, h = AlfaNavArrow:GetRect()
  local e = AlfaNavArrow:GetEffectiveScale() / UIParent:GetEffectiveScale()
  return (l + w / 2) * e, (b + h * 0.6) * e
end
local function arriba() local x, y = centro() return RATON_ARRIBA(x, y, "clic") end
local function clic(boton)
  boton = boton or "LeftButton"
  local x, y = centro()
  local f = RATON_ARRIBA(x, y, "clic")
  REVISA(f, "la flecha no toma el clic")
  if not f then return nil end
  FIRE(f, "OnMouseDown", boton)
  FIRE(f, "OnMouseUp", boton)
  return f
end
local ENANOS, FALTAN = lugares({ 1051, 1052, 1053, 1054 }), lugares({ 1051, 1052, 1053 })

AlfaRuta.LlevameMision(GUERRA)
RUN_TIMERS(3)
if G.Actual() and G.Actual().id ~= "mis-rutas/mision" then -- (con el código de antes: una guía con esa misión, para probar el clic)
  local Gu = Ru.Guias
  Gu.Instalar(Gu.Def(Gu.IdEspecial("plan"), "Los enanos", { { goals = { { t = "complete", quest = GUERRA } } } }, {}))
  Gu.Abrir(Gu.IdEspecial("plan"))
  if V.Soltar then V.Soltar() end
  RUN_TIMERS(3)
end
local base = FALTAN[1]
local cx, cy = base.x + 35, base.y + 20

PASO("en la zona, un clic va al más cercano de lo que falta", function()
  pararEn(base.c, cx, cy)
  REVISA(G.EsMiDestino(V.DestinoActual()), "la flecha no es de la guía")
  clic() RUN_TIMERS(1)
  local d = destino()
  local m, dm = cercano(FALTAN, cx, cy)
  REVISA(d and dist(m, d.x, d.y) < 10 or dist(d, cx, cy) <= dm + 45, ("fue a uno a %d yd y el más cercano está a %d"):format(dist(d, cx, cy), dm))
end)

PASO("cada clic, al que sigue: ninguno se repite y todos son de los que faltan", function()
  local vistos, lejos = {}, 0
  for k = 1, 5 do
    clic() RUN_TIMERS(1)
    local d = destino()
    local clave = ("%d:%d"):format(d.x, d.y)
    REVISA(not vistos[clave], "el clic " .. k .. " regresó a uno que ya habías saltado")
    vistos[clave] = true
    local m, dm = cercano(FALTAN, d.x, d.y, -1)
    REVISA(dm < 8, "fue a un lugar que no es de lo que falta")
    lejos = math.max(lejos, dist(d, cx, cy))
  end
  REVISA(lejos < 400, ("al quinto clic ya te mandaba a %d yd"):format(lejos))
end)

PASO("lo que elegiste se queda mientras caminas, y al pasar de largo la flecha elige sola", function()
  local d = destino()
  -- a medio camino, con lo que pasa al jugar: el registro, las bolsas, el reloj de moverse
  local mx, my = (cx + d.x) / 2, (cy + d.y) / 2
  pararEn(base.c, mx, my)
  FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("BAG_UPDATE_DELAYED") RUN_TIMERS(5) Ru.GuiaP.AlMoverte() RUN_TIMERS(2)
  local e = destino()
  REVISA(dist(e, d.x, d.y) < 3, "a medio camino la flecha cambió sola de lugar")
  pararEn(base.c, d.x, d.y) Ru.GuiaP.AlMoverte() RUN_TIMERS(1)
  pararEn(base.c, d.x + 90, d.y + 90) Ru.GuiaP.AlMoverte() RUN_TIMERS(2)
  e = destino()
  REVISA(e and dist(e, d.x, d.y) > 3, "pasaste de largo y la flecha sigue atrás")
end)

PASO("un bicho que ya completaste no cuenta", function()
  T.metas[GUERRA][1][2], T.metas[GUERRA][3][2] = 15, 5 -- (solo faltan los saboteadores, 1052/1053)
  T.Diario() RUN_TIMERS(3)
  local quedan = {}
  local m = AD.Mision(GUERRA)
  local k = 0
  for i = 1, #m.objetivos, 3 do k = k + 1 if k == 2 then quedan = lugares({ m.objetivos[i + 1] }) end end
  for _ = 1, 3 do
    clic() RUN_TIMERS(1)
    local d = destino()
    local _, dm = cercano(quedan, d.x, d.y, -1)
    REVISA(dm < 8, "fue a uno que ya no hace falta")
  end
  T.metas[GUERRA][1][2], T.metas[GUERRA][3][2] = 3, 0
  T.Diario() RUN_TIMERS(3)
end)

PASO("y lo selecciona: el más cercano, con su nombre exacto", function()
  pararEn(base.c, cx, cy)
  clic() TIEMPO(1)
  local f = arriba()
  REVISA(f and f:GetName() == "AlfaFlechaBlanco", "encima de la flecha no hay botón que seleccione: " .. tostring(f and f:GetName()))
  if not (f and f:GetName() == "AlfaFlechaBlanco") then return end
  local l, b, w, h = f:GetRect()
  local macro = f:GetAttribute("macrotext1")
  print("PRUEBA: macro: " .. tostring(macro):gsub("\n", " | "))
  REVISA(f:GetAttribute("type1") == "macro" and f:GetAttribute("useOnKeyDown") == false, "el botón no selecciona al soltar")
  -- el primero de la macro es el bicho al que va la flecha
  local d = destino()
  local m = cercano(FALTAN, d.x, d.y, -1)
  local n = AD.Nombre("pnj", m.ref)
  REVISA(macro and macro:match("/targetexact ([^\n]+)") == n, "selecciona a otro: " .. tostring(macro and macro:match("/targetexact ([^\n]+)")) .. " y la flecha va a " .. tostring(n))
  -- al mismo tiempo que el clic mueve la flecha, la macro ya es del nuevo
  local cambio = false
  for _ = 1, 6 do
    clic()
    local dd = destino()
    local mm = cercano(FALTAN, dd.x, dd.y, -1)
    local quien = f:GetAttribute("macrotext1"):match("/targetexact ([^\n]+)")
    REVISA(quien == AD.Nombre("pnj", mm.ref), "el clic movió la flecha a uno y selecciona a otro")
    if quien ~= n then cambio = true end
  end
  print("PRUEBA: ¿cambió de bicho?", cambio)
  REVISA(AlfaNavArrow:IsMouseEnabled(), "la flecha perdió su ratón")
  RATON_LIMPIO("con el botón encima de la flecha")
end)

PASO("el globo lo dice, el clic derecho abre su menú y arrastrarla la mueve sin seleccionar", function()
  local f = arriba()
  local lineas = {}
  local agrega = GameTooltip.AddLine
  GameTooltip.AddLine = function(s, t, ...) lineas[#lineas + 1] = tostring(t) return agrega(s, t, ...) end
  FIRE(f, "OnEnter")
  GameTooltip.AddLine = agrega
  local todo = table.concat(lineas, " | ")
  print("PRUEBA: globo: " .. todo)
  REVISA(todo:find("más cercano", 1, true) and todo:find("selecciona", 1, true), "el globo no dice qué hace el clic: " .. todo)
  FIRE(f, "OnLeave")
  local abrio = false
  CON(N.Kit, { Menu = function() abrio = true end }, function() clic("RightButton") end)
  REVISA(abrio, "el clic derecho ya no abre el menú de la flecha")
  local antes = destino()
  local movio = false
  local mover = AlfaNavArrow.StartMoving
  AlfaNavArrow.StartMoving = function(s) movio = true return mover(s) end
  FIRE(f, "OnMouseDown", "LeftButton") FIRE(f, "OnDragStart", "LeftButton") FIRE(f, "OnDragStop", "LeftButton") FIRE(f, "OnMouseUp", "LeftButton")
  AlfaNavArrow.StartMoving = mover
  REVISA(movio, "arrastrar ya no mueve la flecha")
  local d = destino()
  REVISA(dist(d, antes.x, antes.y) < 3, "arrastrarla también contó como clic")
  N.PonerAjuste("nav.arrowPos", { point = "TOP", relPoint = "TOP", x = -120, y = -170 }) TIEMPO(1.5)
  local l1, b1 = f:GetRect() local l2, b2 = AlfaNavArrow:GetRect()
  print("PRUEBA: botón y flecha", l1, b1, l2, b2, f:IsShown(), AlfaNavArrow:IsMouseEnabled())
  REVISA(math.abs(l1 - l2) < 2 and math.abs(b1 - b2) < 2, "la flecha se movió y el botón se quedó donde estaba")
  RATON_LIMPIO("después de mover la flecha")
end)

PASO("al llegar, la placa lo ofrece y ahí también se selecciona", function()
  local d = destino()
  pararEn(base.c, d.x + 2, d.y) TIEMPO(2)
  local ll = V.Flecha().Llegada()
  print("PRUEBA: placa: " .. tostring(ll and ll.accion) .. " / " .. tostring(ll and ll.siguiente))
  REVISA(ll and ll.siguiente, "al llegar no ofrece ir al más cercano")
  local f = AlfaFlechaBlanco
  REVISA(f and f:IsShown(), "en la placa no se selecciona")
  if f then
    local l1, b1, w1 = f:GetRect() local l2, b2, w2 = AlfaNavLlegada:GetRect()
    REVISA(math.abs(l1 - l2) < 2 and math.abs(b1 - b2) < 2 and math.abs(w1 - w2) < 2, "el botón no está sobre la placa")
    FIRE(f, "OnMouseDown", "LeftButton") FIRE(f, "OnMouseUp", "LeftButton") RUN_TIMERS(1)
    REVISA(dist(destino(), d.x, d.y) > 8, "el clic en la placa no te mandó al que sigue")
  end
  RATON_LIMPIO("con la placa de llegada")
end)

PASO("en combate: el botón se quita a tiempo, el clic mueve la flecha y nada queda bloqueado", function()
  pararEn(base.c, cx, cy) clic() TIEMPO(1)
  REVISA(AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown(), "la escena no tiene el botón puesto")
  local b0 = bloqueos()
  FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true
  REVISA(not (AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown()), "el botón se quedó encima en plena pelea")
  local antes = destino()
  clic() TIEMPO(2)
  REVISA(dist(destino(), antes.x, antes.y) > 3, "en combate el clic no mueve la flecha")
  pararEn(base.c, cx + 60, cy) Ru.GuiaP.AlMoverte() TIEMPO(2)
  REVISA(bloqueos() == b0, "el juego bloquearía a Alfa: " .. tostring((rawget(_G, "BLOQUEOS_BANCO") or {})[b0 + 1]))
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(1.5)
  REVISA(AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown(), "al terminar la pelea no volvió")
end)

PASO("lejos no toca a quién tienes seleccionado, y sin flecha no queda nada encima", function()
  pararEn(base.c, cx + 1500, cy + 900) TIEMPO(1.5)
  REVISA(not (AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown()), "a 1,700 yd el clic te quitaría lo que tienes seleccionado")
  pararEn(base.c, cx, cy) TIEMPO(1.5)
  REVISA(AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown(), "de vuelta en la zona no está")
  N.PonerAjuste("nav.arrow", false) TIEMPO(1)
  REVISA(not (AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown()), "escondiste la flecha y quedó una pared invisible")
  RATON_LIMPIO("con la flecha escondida")
  N.PonerAjuste("nav.arrow", true) TIEMPO(1)
end)

PASO("un objeto del mundo: el clic va al más cercano y no selecciona a nadie", function()
  AlfaRuta.LlevameMision(PRINCESA) RUN_TIMERS(3)
  local t = destino()
  if not t then return end
  pararEn(t.c, t.x + 30, t.y + 15) TIEMPO(1)
  local antes = destino()
  REVISA(V.HayOtroPunto and V.HayOtroPunto(), "no hay otro lugar de la piedra")
  clic() RUN_TIMERS(1)
  local d = destino()
  REVISA(d and (dist(d, antes.x, antes.y) > 3), "el clic no hizo nada con objetos")
  REVISA(not (AlfaFlechaBlanco and AlfaFlechaBlanco:IsShown()) or AlfaFlechaBlanco:GetAttribute("macrotext1") ~= nil, "botón sin nada que seleccionar")
end)

PASO("completa: te manda a entregarla y el clic ya no busca bichos", function()
  AlfaRuta.LlevameMision(GUERRA) RUN_TIMERS(2)
  T.Terminar(GUERRA) RUN_TIMERS(3)
  local d = destino()
  local _, dm = cercano(lugares({ 1074 }), d.x, d.y, -1)
  REVISA(dm < 10, "no te manda con quien la recibe")
  REVISA(not (V.HayOtroPunto and V.HayOtroPunto()), "con la misión lista, el clic todavía busca bichos")
  pararEn(d.c, d.x + 20, d.y) TIEMPO(1.5)
  local f = rawget(_G, "AlfaFlechaBlanco")
  REVISA(f and f:IsShown() and f:GetAttribute("macrotext1"):find("/targetexact " .. AD.Nombre("pnj", 1074), 1, true), "junto a quien la recibe, el clic no lo selecciona")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
