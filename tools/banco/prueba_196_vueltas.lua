-- Prueba de la 1.9.6 (3): el registro de las vueltas y lo que te deja cada una.
--
-- En lo guardado de Toxic hay vueltas partidas (dos el mismo día en el Salón, las dos con 0 jefes) y ninguna dice qué ganó. Se juega
-- como él: entrar, vencer, caer y volver, salir, desconectarse, y ver la página.
--   V1  caer y volver, y salir un momento: la misma vuelta, con su caída
--   V2  al salir a medias la vuelta ya se ve en su página («Sigue abierta»), no media hora después
--   V3  desconectarse 20 min: sigue la misma, y esos 20 min no son tiempo de la vuelta
--   V4  desconectarse 50 min y volver a la MISMA copia: una sola vuelta, con todo; a otra copia: dos
--   V5  lo que dejó: experiencia (enemigos y misiones aparte), dinero, y lo recogido aparte y estimado
--   V6  la tarjeta del final y la página lo dicen, por vuelta y por hora, con cuántas vueltas; sin ninguna, «Falta medir»
--   V7  una misión de ahí entregada después, afuera, va aparte y a su vuelta
--   V9  un jefe cuyo número no traen los datos cuenta por su nombre: lo que lista la vuelta y lo que cuenta, igual
--   V10 en el Monasterio, volver sin que se sepa aún en qué parte estás no parte la vuelta de esa parte
--   V8  no se miente: una vuelta sin jefes, una de antes o una de cuando eras menor no cambian lo que rinde; y hay tope
--   V11 lo que ganaste sin saberse la parte no pasa a otra parte por la que entras después
--   V12 en la misma copia, ir de una parte a otra y volver: cada una sigue su vuelta
--   V13 una vuelta completa de menos de 10 min ya es una medida; una a medias así de corta, no
dofile("tools/banco/vueltas196.lua")
PRUEBA_AREA("1.9.6 vueltas")
local V = V196
V.Listo()
local M, N, KEY = V.M, V.N, V.KEY
local Vu, Rs = M.Vuelta, M.ResumenVuelta
local Rinde = function(...) local f = AlfaMazmorras.Rinde return f and f(...) end
local function historia() return Vu.Historial(KEY) end
local function v() return Vu.Actual() or {} end
local function dice(t, x) return tostring(t):find(x, 1, true) ~= nil end
-- (lo recogido: un objeto que el comerciante paga a 25 de cobre)
local PRECIO = {}
AlfaComercio.Valor = function(id) return { neto = PRECIO[id] or 0, conocido = true } end

PASO("V6: sin vueltas medidas no hay cifras", function()
  REVISA(Rinde(KEY) == nil, "sin vueltas inventó lo que rinde")
  REVISA(dice(V.Pagina(), "Falta medir"), "la página no dice que falta medir")
end)

PASO("V1: caer y volver, la misma vuelta", function()
  V.Entrar()
  V.Pelea(60, 500, 300)
  V.Vencer(1)
  V.muerto = true FIRE_EVENT("PLAYER_DEAD") V.A.Seg(20)
  V.Salir() V.muerto = false V.A.Seg(180)
  V.Entrar()
  V.Vencer(2)
  REVISA(Vu.Cuenta(KEY) == 2 and v().muertes == 1 and #historia() == 0, ("tras caer y volver: %d jefes, %s caídas, %d vueltas cerradas"):format(Vu.Cuenta(KEY), tostring(v().muertes), #historia()))
end)

PASO("V2: a medias, ya se ve en su página", function()
  V.Salir()
  local t = V.Pagina()
  REVISA(dice(t, "Sigue abierta") and dice(t, "2 de " .. #V.jefes .. " jefes"), "la vuelta que acabas de dejar no está en la página: " .. t:sub(1, 600))
  V.Entrar()
end)

PASO("V3: desconectarte 20 min no la corta ni cuenta como tiempo", function()
  local antes = Vu.Tiempo()
  V.Desconectar(1200)
  REVISA(Vu.Cuenta(KEY) == 2 and #historia() == 0, "20 min sin conexión cortaron la vuelta")
  REVISA(Vu.Tiempo() - antes < 60, ("los 20 min sin conexión contaron: %d s más"):format(Vu.Tiempo() - antes))
  -- (y si el juego te dejó afuera al volver, igual)
  V.Desconectar(600, true)
  V.Entrar()
  REVISA(Vu.Tiempo() - antes < 120, ("volver por la puerta los contó: %d s más"):format(Vu.Tiempo() - antes))
end)

PASO("V4: 50 min después, en la misma copia, sigue siendo una", function()
  local antes = Vu.Tiempo()
  V.Desconectar(3000)
  REVISA(Vu.Cuenta(KEY) == 2 and #historia() == 0, ("volviste a tu misma copia y quedó partida: %d jefes, %d vueltas cerradas"):format(Vu.Cuenta(KEY), #historia()))
  REVISA(v().muertes == 1 and Vu.Tiempo() - antes < 60, "se perdió su caída o contó el rato sin conexión")
  -- otra copia sí es otra
  V.zona = 2
  V.Desconectar(3000)
  REVISA(Vu.Cuenta(KEY) == 0 and #historia() == 1 and historia()[1].vencidos == 2, "en otra copia no empezó otra vuelta")
  V.Salir()
  V.A.Seg(1900)
end)

local U
PASO("V5: lo que dejó la vuelta", function()
  V.Olvidar()
  V.zona = 3
  PRECIO[2589] = 25
  local dentro, despues = V.misiones[1], V.misiones[2]
  V.log = { [dentro] = false, [despues] = false }
  FIRE_EVENT("QUEST_LOG_UPDATE")
  V.xp, V.oro = V.xp + 700, V.oro + 900 -- (lo de afuera, antes de entrar, no es de la vuelta)
  FIRE_EVENT("PLAYER_XP_UPDATE", "player") FIRE_EVENT("PLAYER_MONEY") V.A.Seg(2)
  V.Entrar()
  for _ = 1, 10 do V.Pelea(60, 400, 100) end
  V.Botin(2589, 4)
  V.Botin(2589)
  V.log[dentro] = true
  V.Entregar(dentro, 1500, 200)
  -- venderle a un comerciante adentro no es ganar otra vez
  FIRE_EVENT("MERCHANT_SHOW") V.oro = V.oro + 5000 FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("MERCHANT_CLOSED") V.A.Seg(4)
  -- ni lo que te da otro jugador
  FIRE_EVENT("TRADE_SHOW") FIRE_EVENT("TRADE_ACCEPT_UPDATE", 1, 1) V.oro = V.oro + 50000 FIRE_EVENT("PLAYER_MONEY") FIRE_EVENT("TRADE_CLOSED") V.A.Seg(4)
  for i = 1, #V.jefes do V.Vencer(i, 1000) end
  -- (lo del último jefe llega con la vuelta ya cerrada)
  V.Monedas(700)
  V.Botin(2589, 2)
  V.A.Seg(5)
  U = historia()[1] or {}
  local jefes = #V.jefes * 1000
  REVISA(U.motivo == "completa", "la vuelta no quedó completa: " .. tostring(U.motivo))
  REVISA(U.xp == 4000 + 1500 + jefes and U.xm == 1500, ("experiencia %s (misiones %s); debía ser %d y 1500"):format(tostring(U.xp), tostring(U.xm), 5500 + jefes))
  REVISA(U.oro == 1000 + 200 + 700, "dinero " .. tostring(U.oro) .. ", debía ser 1900")
  REVISA(U.valor == 7 * 25, "lo recogido " .. tostring(U.valor) .. ", debía ser 175")
end)

PASO("V6: la tarjeta del final y la página", function()
  local m = Rs.Marco()
  local t = m and m:IsShown() and table.concat(V.S.Textos(m), " | ") or ""
  REVISA(dice(t, "Ganaste " .. N.Numero(U.xp) .. " XP") and dice(t, "1,500 de misiones"), "la tarjeta no dice la experiencia: " .. t)
  REVISA(dice(t, "lo recogido vale unos") and dice(t, "Esta vez,"), "la tarjeta no dice el dinero, lo recogido o el ritmo de esta vez: " .. t)
  local r = Rinde(KEY)
  REVISA(r and r.n == 1 and r.completas == 1 and r.xpHora == math.floor(U.xp / U.seg * 3600 + 0.5) and r.xpVuelta == U.xp
    and r.enemigosHora + r.misionesHora == r.xpHora, "lo que rinde no sale de tu vuelta")
  if not r then return end
  t = V.Pagina()
  REVISA(dice(t, N.Numero(r.xpHora) .. " XP") and dice(t, "Medido en 1 vuelta") and not dice(t, "Falta medir"), "la página no lo dice por hora y con cuántas: " .. t:sub(1, 900))
  REVISA(dice(t, N.Numero(U.xp) .. " XP"), "«Tus vueltas» no dice lo que dejó")
end)

PASO("V7: la misión de ahí que entregas después", function()
  local q = V.misiones[2]
  local xp = U.xp
  V.Salir()
  V.log[q] = true
  V.Entregar(q, 900, 50)
  REVISA(U.xe == 900 and U.oe == 50 and U.xp == xp, ("la entrega de afuera: %s XP aparte y %s adentro"):format(tostring(U.xe), tostring(U.xp)))
  V.Entregar(999999, 800, 50)
  REVISA(U.xe == 900, "una misión ajena contó como de la mazmorra")
  local r = Rinde(KEY)
  REVISA(r and r.entregasVuelta == 900 and r.xpVuelta == xp, "lo entregado no va aparte")
end)

PASO("V8: no se miente, y hay tope", function()
  local antes = Rinde(KEY)
  if not REVISA(antes, "no hay lo que rinde") then return end
  local hs = historia()
  hs[#hs + 1] = { t = 1, inicio = 1, seg = 2219, motivo = "aMedias", vencidos = 0, total = 7, xp = 50, xm = 0, oro = 0, valor = 0, nivel = 20 }
  hs[#hs + 1] = { t = 1, inicio = 2, seg = 2000, motivo = "completa", vencidos = 7, total = 7 }
  local r = Rinde(KEY)
  REVISA(r.n == 1 and r.xpHora == antes.xpHora, "contó una vuelta sin jefes o una sin medir")
  V.nivel = 30
  r = Rinde(KEY)
  REVISA(r.xpHora == nil and r.oroHora == antes.oroHora, "la experiencia de hace 10 niveles se da por la de hoy")
  V.nivel = 20
  for i = 1, 9 do Rs.Guardar(KEY, { seg = 900 + i, motivo = "aMedias", vuelta = { inicio = 100 + i, vencidos = 1, xp = 1, oro = 1, valor = 1 } }) end
  REVISA(#historia() == Rs.ULTIMAS, "se guardan " .. #historia() .. " vueltas: sin tope")
end)

PASO("V9: el jefe que lista y el que cuenta, el mismo", function()
  V.Olvidar()
  V.zona = 9
  V.Entrar()
  local j = V.jefes[2]
  j.nombre = j.nombre or "Kresh"
  V.npc = 1
  FIRE_EVENT("ENCOUNTER_START", 987654, j.nombre, 1, 5)
  V.Pelea(30, 100)
  FIRE_EVENT("ENCOUNTER_END", 987654, j.nombre, 1, 5, 1) FIRE_EVENT("BOSS_KILL", 987654, j.nombre)
  V.A.Seg(3)
  REVISA(Vu.Cuenta(KEY) == 1 and #(v().jefes or {}) == 1, ("lista %d y cuenta %d"):format(#(v().jefes or {}), Vu.Cuenta(KEY)))
  V.Salir()
  V.A.Seg(1900)
end)

PASO("V10: el Monasterio, por la puerta que sea", function()
  V.Olvidar()
  local Pt = M.Partes
  if not REVISA(Pt, "no hay partes") then return end
  local LIB = "scarlet-monastery-library"
  V.mapa, V.zona = 189, 20
  V.Entrar()
  Pt.Confirmar(LIB, "puerta") V.A.Seg(1) V.Mirar()
  V.Pelea(200, 700)
  local j for _, x in ipairs(V.D.Jefes(LIB)) do if tonumber(x.npc) == 3974 then j = x end end
  Vu.Vencer(LIB, j)
  V.Salir()
  V.A.Seg(120)
  V.Entrar() -- (sin saberse por dónde: el juego dice «Monasterio Escarlata» y ya)
  V.Pelea(20, 100)
  Pt.Confirmar(LIB, "lugar") V.A.Seg(1) V.Mirar()
  REVISA(v().key == LIB and Vu.Cuenta(LIB) == 1 and #Vu.Historial(LIB) == 0 and v().xp == 800,
    ("quedó partida: %s, %d jefes, %d cerradas, %s XP"):format(tostring(v().key), Vu.Cuenta(LIB), #Vu.Historial(LIB), tostring(v().xp)))
  V.Salir()
end)

PASO("V11: lo de antes no es de la parte que sigue", function()
  V.Olvidar()
  local Pt = M.Partes
  if not REVISA(Pt, "no hay partes") then return end
  local SM, CAT = "scarlet-monastery", "scarlet-monastery-cathedral"
  V.mapa, V.zona = 189, 31
  V.Entrar()
  V.Pelea(600, 5000)
  REVISA(v().key == SM and v().xp == 5000, "sin saberse la parte debía ser la entera: " .. tostring(v().key))
  V.Salir()
  V.A.Seg(60)
  V.Entrar()
  Pt.Confirmar(CAT, "puerta") V.A.Seg(1) V.Mirar()
  V.Pelea(20, 100)
  REVISA(v().key == CAT and v().xp == 100 and Vu.Tiempo() < 120, ("la Catedral empieza con %s XP y %s s (%s)"):format(tostring(v().xp), tostring(Vu.Tiempo()), tostring(v().key)))
  local h = Vu.Historial(SM)
  REVISA(#h == 1 and h[1].xp == 5000, "lo que ganaste antes se perdió: " .. #h)
  V.Salir()
  -- (en la misma visita sí: entraste sin saberse y tu lugar lo dijo después)
  V.Olvidar()
  V.zona = 32
  V.Entrar()
  V.Pelea(60, 700)
  Pt.Confirmar(CAT, "lugar") V.A.Seg(1)
  REVISA(v().key == CAT and v().xp == 700, "en la misma visita perdió lo que llevaba: " .. tostring(v().key) .. " " .. tostring(v().xp))
  V.Salir()
end)

PASO("V12: de una parte a otra y de vuelta", function()
  V.Olvidar()
  local Pt = M.Partes
  if not Pt then return end
  local LIB, CAT = "scarlet-monastery-library", "scarlet-monastery-cathedral"
  V.mapa, V.zona = 189, 40
  local function ir(key, npc, xp)
    V.Entrar()
    Pt.Confirmar(key, "puerta") V.A.Seg(1) V.Mirar()
    V.Pelea(60, xp)
    if npc then for _, x in ipairs(V.D.Jefes(key)) do if tonumber(x.npc) == npc then Vu.Vencer(key, x) end end end
  end
  ir(LIB, 3974, 100) V.Salir()
  ir(CAT, 4542, 200) V.Salir()
  ir(LIB, nil, 50)
  REVISA(Vu.Cuenta(LIB) == 1 and v().xp == 150 and #Vu.Historial(LIB) == 0, ("la Biblioteca quedó partida: %d jefes, %s XP, %d cerradas"):format(Vu.Cuenta(LIB), tostring(v().xp), #Vu.Historial(LIB)))
  V.Salir()
  ir(CAT, nil, 25)
  REVISA(Vu.Cuenta(CAT) == 1 and v().xp == 225 and #Vu.Historial(CAT) == 0, ("la Catedral quedó partida: %d jefes, %s XP, %d cerradas"):format(Vu.Cuenta(CAT), tostring(v().xp), #Vu.Historial(CAT)))
  V.Salir()
  -- (lo guardado tiene tope)
  for i = 1, 12 do
    N.DatosPersonaje("mazmorras").vuelta = { key = "prueba-" .. i, inicio = V.D.Ahora() - 300, visto = V.D.Ahora() - 300 + i, h = "x" .. i, vencidos = {}, jefes = {}, caidas = {} }
    Vu.Cerrar("prueba-" .. i, "aMedias")
  end
  local n = 0
  for _ in pairs(N.DatosPersonaje("mazmorras").vueltaAntes or {}) do n = n + 1 end
  REVISA(n > 0 and n <= 5, "guarda " .. n .. " vueltas a medias enteras")
end)

PASO("V13: una completa corta ya mide", function()
  V.Olvidar()
  V.mapa = 189
  local ARM = "scarlet-monastery-armory"
  Rs.Guardar(ARM, { seg = 540, motivo = "aMedias", vuelta = { inicio = 5, vencidos = 1, xp = 9000, xm = 0, oro = 100, valor = 0, nivel = V.nivel } })
  REVISA(Rinde(ARM) == nil, "una a medias de 9 min se dio por medida")
  V.Olvidar()
  Rs.Guardar(ARM, { seg = 540, motivo = "completa", vuelta = { inicio = 6, vencidos = 1, xp = 9000, xm = 0, oro = 100, valor = 0, nivel = V.nivel } })
  local r = Rinde(ARM)
  REVISA(r and r.xpHora == 60000 and r.completas == 1, "acabaste una vuelta de 9 min y no cuenta: " .. tostring(r and r.xpHora))
  REVISA(M.Rendir.Tarjeta(ARM).valor ~= "Falta medir", "la tarjeta dice que falta medir")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()