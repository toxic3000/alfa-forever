-- Prueba de la 1.7.2 (42): las dudas de /alfa confirmar se contestan solas mientras juegas normal.
--
-- Con lo que guardó el juego de Toxic el 11/12 quedaban nueve pendientes: varias pedían cosas que nadie hace jugando
-- (escanear la subasta dos veces en media hora, buscar grupos en la ventana del juego, abrir «Lo que cae donde estoy»,
-- contar a ojo las líneas del cuadro). Aquí, una noche normal: cuadros con el ratón, una vez con Mayús, botín de
-- enemigos, tu registro de misiones y media hora de juego, sin abrir la lista.
--   1. tras esa noche quedan cuatro como mucho, y ninguna te pide contar ni provocar nada
--   2. lo que se marcó dice con qué dato; nada se marcó sin verlo
--   3. si las cosas van mal, dice que no: tres líneas de Alfa, líneas repetidas, criaturas que no están en su zona
--   4. una sola misión que sí deja armar grupo no se da por contestada
--   5. el tranvía sin la flecha: esperar y salir lo marca; cruzar a pie no dice nada; el andén corrido, que no
--   6. el escaneo que falla con los 15 minutos cumplidos sí sale, aunque ya no se pida
--   7. lo que solo se ve a media sesión se marca sin abrir la lista, y en combate no se mira nada
PRUEBA_AREA("1.7.2 confirmar")
local grupo = {}
C_LFGList = { IsPremadeGroupFinderEnabled = function() return true end, CanCreateQuestGroup = function(q) return grupo[q] == true end,
  GetSearchResults = function() return 0, {} end, GetSearchResultInfo = function() return nil end }
IsInGuild = function() return false end
UnitFactionGroup = function() return "Alliance", "Alianza" end
PRUEBA_ENTRAR()
local N, B, AD = AlfaNucleo, AlfaBase, AlfaDatos
local Co, Ma, En, Ru = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Manada"), NS_OF("Alfa_Enciclopedia"), NS_OF("Alfa_Rutas")
local Cf, Sd = Ru.Confirmar, Co.Sondas
local format = string.format
N.Cliente.RangoOficio = (function(real) return function(l) if l == 333 then return nil end return real(l) end end)(N.Cliente.RangoOficio)
AD.Cargar() AD.CargarBotin()
TIEMPO(3)

-- Lo que guardó su juego: la comisión vista, los tirones medidos, dos escaneos a 21 y 27 h, ninguna búsqueda de grupos.
local function comoEstaba()
  Sd.Olvidar()
  for i = 1, 20 do Sd.Factura(10000, 120, 500, 9620, "carta" .. i) end
  Sd.Escaneo(true, 78439) Sd.Escaneo(true, 98900)
  N.Datos("manada").gruposJuego, N.Datos("mazmorras").sonda, N.Datos("mazmorras").contraste = nil, nil, nil
  N.Datos("confirmar").pv = { ["comercio.comision"] = { e = "si", t = 1, v = "1.7.1", d = "Comisión de 5.0 % en 20 ventas (Alfa usa 5.0 %)." },
    ["ligera.fondo"] = { e = "no", t = 1, v = "1.7.1", d = "El trabajo de fondo más largo tardó 16.5 ms (hacer:mirar)." } }
  N.Datos("confirmar").cuadro, N.Datos("enciclopedia").zonaVista = nil, nil
end
local function punto(id) for _, p in ipairs(N.PuntosPorProbar()) do if p.id == id then return p end end end
local function estado(id) local p = punto(id) return p and p.estado end
local function pendientes()
  local l, piden = {}, 0
  for _, p in ipairs(N.PuntosPorProbar()) do
    if not p.estado and p.aplica then l[#l + 1] = p.id if not p.solo then piden = piden + 1 end end
  end
  return l, piden
end

---------------------------------------------------------------------------
-- El cuadro del juego, con sus renglones a la vista.
---------------------------------------------------------------------------
local tip, filas = GameTooltip, {}
local function limpio(t) return t == nil and nil or tostring(t) end
tip.GetName = function() return "GameTooltip" end
tip.AddLine = function(_, t) filas[#filas + 1] = limpio(t) end
tip.AddDoubleLine = function(_, a) filas[#filas + 1] = limpio(a) end
tip.NumLines = function() return #filas end
tip.ClearLines = function(self) filas = {} FIRE(self, "OnTooltipCleared") end
local mayus, combate, enSecreto = false, false, false
for i = 1, 30 do _G["GameTooltipTextLeft" .. i] = { GetText = function() return enSecreto and filas[i] and SECRETO(filas[i]) or filas[i] end } end
IsShiftKeyDown = function() return mayus end
local pelea0 = InCombatLockdown
InCombatLockdown = function() return combate or pelea0() end
TooltipUtil = false
tip.GetItem = function() return nil, "|Hitem:2589::::::::35:::::::|h[Paño de lino]|h" end
tip.GetUnit = function() return "Alguien", "mouseover" end
local ug, nGuid = UnitGUID, 0
UnitGUID = function(u) if u == "mouseover" then return "Creature-0-1-0-0-113-" .. format("%010d", nGuid) end return ug(u) end
local CUATRO = function(globo, dueno) for i = 1, 4 do N.AgregarLinea(globo, dueno .. " línea " .. i) end end
B.LineasObjeto("prueba172", function(globo) CUATRO(globo, "objeto") end)
B.LineasUnidad("prueba172", function(globo) CUATRO(globo, "criatura") end)
local function cuadro(tipo, op)
  op = op or {}
  nGuid = nGuid + 1
  tip:SetOwner(UIParent, "ANCHOR_NONE") tip:Show()
  tip:ClearLines()
  for k = 1, 3 do tip:AddLine("juego " .. k) end
  mayus = op.mayus or false
  if tipo == "objeto" then B.AlGloboObjeto(tip, { id = 2589 }) else B.AlGloboUnidad(tip, {}) end
  if op.despues then op.despues() end
  TIEMPO(0.1)
  mayus = false
  tip:Hide()
end

-- Los enemigos que las bases ponen en una zona, y los de otra.
local ZONA, OTRA = 1437, 1440
En.BotinZona.Aqui = function() return ZONA end
local function deZona(ref)
  local l, ya = {}, {}
  if ref ~= ZONA then for _, e in ipairs(AD.EnemigosDeZona(ZONA)) do ya[e.id] = true end end
  for _, e in ipairs(AD.EnemigosDeZona(ref)) do if not e.visto and not ya[e.id] then l[#l + 1] = e.id end end
  return l
end
local botin
GetLootSourceInfo = function() return botin, 1 end
local function abrirBotin(npc)
  botin = format("Creature-0-1-0-0-%d-%010d", npc, npc)
  FIRE_EVENT("LOOT_OPENED") FIRE_EVENT("LOOT_CLOSED")
  TIEMPO(3)
end
local misiones = {}
Ma.Juntos.Mias = function() return misiones end

PASO("1. una noche normal: de nueve pendientes, cuatro como mucho", function()
  comoEstaba()
  local l, piden = pendientes()
  print(format("  KPI 42: antes de jugar, %d pendientes (%d piden hacer algo): %s", #l, piden, table.concat(l, ", ")))
  for q = 1, 12 do misiones[2000 + q] = true end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(70)
  for i = 1, 14 do cuadro("objeto", { mayus = i == 9 }) end
  for _ = 1, 10 do cuadro("unidad") end
  for i, npc in ipairs(deZona(ZONA)) do if i <= 9 then abrirBotin(npc) end end
  abrirBotin(deZona(OTRA)[1]) -- (uno que andaba de paso)
  for q = 1, 8 do misiones[2000 + q], misiones[2100 + q] = nil, true end -- (entregas unas y tomas otras)
  for _ = 1, 25 do FIRE_EVENT("LOOT_CLOSED") TIEMPO(60) end
  l, piden = pendientes()
  print(format("  KPI 42: tras la noche, %d pendientes (%d piden hacer algo): %s", #l, piden, table.concat(l, ", ")))
  REVISA(#l <= 4, "quedan " .. #l .. " pendientes")
  REVISA(piden <= 1, "todavía pide hacer " .. piden .. " cosas")
end)

PASO("2. lo marcado dice con qué dato", function()
  for id, dato in pairs({ ["ruido.cuadro"] = "20 cuadros", ["enciclopedia.zona"] = "de 8 criaturas", ["manada.gruposJuego"] = "ninguna de" }) do
    local p = punto(id)
    print(format("  %s: %s, %s", id, tostring(p and p.estado), tostring(p and p.detalle)))
    REVISA(p and p.estado, id .. " sigue sin saberse")
    REVISA(p and (p.detalle or ""):find(dato, 1, true), id .. " no dice con qué dato")
  end
  REVISA(estado("ruido.cuadro") == "si" and estado("enciclopedia.zona") == "si" and estado("manada.gruposJuego") == "no", "una se marcó al revés")
  for _, id in ipairs({ "mazmorras.coincide", "mazmorras.plano", "rutas.tranvia", "ruido.vueltaOro" }) do
    REVISA(punto(id) and estado(id) == nil, id .. " se marcó (o se escondió) sin haberla visto")
  end
  cuadro("objeto")
  REVISA(B.AlPintarGlobo == nil, "ya se sabe lo del cuadro y lo sigue mirando")
  REVISA(N.Datos("confirmar").cuadro == nil and N.Datos("enciclopedia").zonaVista == nil, "deja guardadas cuentas que ya no usa")
end)

if not REVISA(type(N.FaltaProbar) == "function", "nada las marca solas") then PRUEBA_FIN() return end

PASO("3. si va mal, dice que no", function()
  -- (la sonda del cuadro se prende al cargar si falta: aquí, otra vez)
  local function otra(fn)
    comoEstaba()
    Cf.MirarCuadros()
    fn()
    TIEMPO(5)
    N.RevisarPorProbar()
    return punto("ruido.cuadro")
  end
  local p = otra(function() for _ = 1, 3 do cuadro("objeto", { despues = function() tip:AddLine(filas[4]) end }) end end)
  REVISA(p.estado == "no" and (p.detalle or ""):find("2 de 2", 1, true), "líneas repetidas a la vista, y dice: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  local tope = B.TOPE_GLOBO
  p = otra(function()
    B.LineasObjeto("suelta172", function(globo) for i = 1, 3 do globo:AddLine("suelta " .. i) end end)
    for _ = 1, 3 do cuadro("objeto") end
    B.LineasObjeto("suelta172", nil)
  end)
  REVISA(p.estado == "no", "con tres líneas de Alfa a la vista dice: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  B.TOPE_GLOBO = tope
  p = otra(function() for _ = 1, 25 do cuadro("objeto") end end)
  REVISA(p.estado == nil and (p.detalle or ""):find("falta uno con Mayús", 1, true), "sin Mayús y sin criaturas ya lo dio por visto: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  p = otra(function()
    enSecreto = true
    for _ = 1, 5 do cuadro("objeto") end
    enSecreto = false
    combate = true
    for _ = 1, 5 do cuadro("objeto") end
    combate = false
  end)
  REVISA(p.estado == nil and p.detalle == nil, "contó cuadros en combate o con textos secretos: " .. tostring(p.detalle))
  -- Las criaturas que abres no están en la lista de su zona.
  comoEstaba()
  for i, npc in ipairs(deZona(OTRA)) do if i <= 8 then abrirBotin(npc) end end
  p = punto("enciclopedia.zona")
  REVISA(p.estado == "no" and (p.detalle or ""):find("0 de 8", 1, true), "ninguna está en su zona y dice: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
end)

PASO("4. una misión que sí deja armar grupo: no se da por contestada", function()
  comoEstaba()
  misiones = {}
  for q = 1, 14 do misiones[3000 + q] = true end
  N.RevisarPorProbar()
  REVISA(estado("manada.gruposJuego") == nil, "con 14 misiones ya lo dio por contestado")
  grupo[3015] = true
  misiones = { [3015] = true, [3016] = true, [3017] = true }
  N.RevisarPorProbar()
  REVISA(estado("manada.gruposJuego") == nil, "una deja armar grupo y dijo que ninguna")
  N.Datos("manada").gruposJuego.puedeCrear["3015"], grupo = nil, {}
  N.RevisarPorProbar()
  REVISA(estado("manada.gruposJuego") == "no", "16 misiones y ninguna deja: no lo dijo")
  misiones = {}
  for q = 1, 90 do misiones[4000 + q] = true end
  N.RevisarPorProbar()
  local n = 0
  for _ in pairs(N.Datos("manada").gruposJuego.puedeCrear) do n = n + 1 end
  REVISA(n <= 40, "guarda " .. n .. " respuestas")
end)

PASO("5. el tranvía, sin la flecha", function()
  local Cl = N.Cliente
  local real = Cl.PosicionJugador
  local yo = { 0, -4835, -1325 }
  Cl.PosicionJugador = function() return yo[1], yo[2], yo[3] end
  local function entra(wy)
    comoEstaba()
    yo = { 369, 60, wy }
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    TIEMPO(4)
  end
  local function sale() yo = { 0, -8400, 560 } TIEMPO(3) REVISA(not N.HayTarea("confirmar.tranvia"), "saliste del túnel y lo sigue mirando") end
  local function va(seg, v) for _ = 1, seg do yo[3] = yo[3] + v TIEMPO_CORTO(1) N.Reloj.Tic() end end
  entra(10)
  va(40, 0)
  REVISA(estado("rutas.tranvia") == nil, "parado en el andén ya se marcó")
  va(20, 35)
  local p = punto("rutas.tranvia")
  REVISA(p.estado == "si" and (p.detalle or ""):find("%d+ s en el andén"), "esperaste y salió, y no se marcó: " .. tostring(p.estado) .. " " .. tostring(p.detalle))
  sale()
  entra(2490) -- (desde Ventormenta, al revés)
  va(30, 1) va(20, -35)
  REVISA(estado("rutas.tranvia") == "si", "desde Ventormenta no se marcó")
  sale()
  entra(10)
  va(200, 7)
  REVISA(estado("rutas.tranvia") == nil, "cruzaste el túnel a pie y lo contó como tranvía: " .. tostring((punto("rutas.tranvia") or {}).detalle))
  sale()
  entra(420)
  va(15, 0)
  REVISA(estado("rutas.tranvia") == "no", "parado en un andén que no está donde Alfa cree, y no lo dice")
  sale()
  Cl.PosicionJugador = real
end)

PASO("6. el escaneo: ya no se pide, pero si falla sale", function()
  comoEstaba()
  N.RevisarPorProbar()
  REVISA(punto("comercio.escaneo") == nil, "sigue pidiendo escanear dos veces en media hora")
  REVISA(punto("mazmorras.lugar") == nil and punto("mazmorras.coincide") ~= nil, "pregunta dos veces lo mismo de la mazmorra, o ninguna")
  Sd.Escaneo(false, 1200)
  N.RevisarPorProbar()
  REVISA(estado("comercio.escaneo") == "no", "un escaneo falló a los 20 min y no se dice")
  local g = Cf.DeVersion()
  local visto = false
  for _, p in ipairs(g.vistas) do if p.id == "comercio.escaneo" then visto = true end end
  REVISA(visto, "no sale en lo ya visto")
end)

PASO("7. lo de media sesión se marca sin abrir la lista; en combate no se pregunta", function()
  comoEstaba()
  local ya, veces, enPelea = false, 0, 0
  BANCO_RELOJ_REAL = true -- (aquí importa cada cuándo: las tareas, a su hora)
  local function juega(min) for _ = 1, min * 12 do FIRE_EVENT("LOOT_CLOSED") TIEMPO_CORTO(5) N.Reloj.Tic() end end
  N.PorProbar({ id = "x.media", titulo = "A media sesión", paso = "Juega.", solo = true,
    hecho = function() veces = veces + 1 if combate then enPelea = enPelea + 1 end if ya then return "si", "la vi" end end })
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  juega(2)
  REVISA(veces >= 1, "al minuto de entrar no preguntó")
  ya = true
  juega(11)
  REVISA(estado("x.media") == "si", "pasaron once minutos y no se marcó")
  REVISA(veces <= 4, "preguntó " .. veces .. " veces en doce minutos")
  N.Datos("confirmar").pv["x.media"], ya, veces = nil, true, 0
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  juega(12)
  REVISA(enPelea == 0 and estado("x.media") == nil, "preguntó en plena pelea")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(5)
  BANCO_RELOJ_REAL = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
