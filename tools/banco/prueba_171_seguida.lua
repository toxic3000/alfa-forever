-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.1: la misión que eliges es la que sigue el recuadro (src/Alfa_Rutas/Seguida.lua).
--
-- Toxic, 11/12, jugando con un compañero: «cuando seleccionaba esa misión en Alfa, del lado de misiones, para ir a hacerla,
-- solo se cambiaba la flecha, no se cambiaba el recuadro. Que el recuadro se refresque con la misión que vaya a estar
-- siguiendo, en el momento» y «los matas, se cambia la misión y te dice: ahora entrégala, y listo».
-- Antes LlevameMision solo movía la flecha (N.Viaje.Destino) a un punto fijo: la guía, y con ella el recuadro, seguían igual.
PRUEBA_AREA("1.7.1 seguida")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, CABEZAS, PRINCESA, HIERBAS = 303, 691, 642, 204 -- (Humedales, Alterac, Arathi, Tuercespina)
T.metas[GUERRA] = { { "Enano Hierro Negro", 3, 15 }, { "Saboteador Hierro Negro", 0, 5 }, { "Tunelador Hierro Negro", 0, 5 }, { "Demoledor Hierro Negro", 5, 5 } }
T.metas[HIERBAS] = { { "Hierba de la selva", 2, 7, "item" }, { "Tallo verde", 0, 1, "item" } }
T.metas[PRINCESA] = { { "Piedra de la princesa", 2, 12, "item" } }
T.metas[CABEZAS] = { { "Cabeza de ogro", 1, 10, "item" }, { "Cabeza de mago ogro", 0, 4, "item" }, { "Garra de Bolg", 0, 1, "item" } }
local N = T.Entrar()
local Ru = T.Ru
local G, Rs, M = Ru.Guia, Ru.Rastreador, Ru
local V, AD = N.Viaje, AlfaDatos
Rs.Mostrar()
dofile("tools/banco/recuadro170.lua")
local C = R170C
local pintar, dice, lineas, sano = C.pintar, C.dice, C.lineas, C.sano
local MIA = "mis-rutas/mision"

local function id() local a = G.Actual() return a and a.id end
local function cab() -- lo que dice la cabecera del recuadro
  local out = {}
  for _, x in ipairs(T.Textos(Rs.Piezas().cab)) do out[#out + 1] = x.t end
  return table.concat(out, " | ")
end
local function elegir(q) local ok, por = AlfaRuta.LlevameMision(q) RUN_TIMERS(3) pintar() return ok, por end
local function luego() RUN_TIMERS(3) T.Correr() pintar() end
-- ¿La flecha va a uno de los lugares de esos PNJ (o de ese objeto del mundo, con -id)? -> sí, cuál
local function flechaA(refs)
  local t = V.DestinoActual()
  if not t then return false, "sin flecha" end
  local c, wx, wy = N.Cliente.MapaAMundo(t.map, t.x, t.y)
  for _, r in ipairs(refs) do
    for _, p in ipairs(AD.Mundo(r)) do
      if p.c == c and math.abs(p.wx - wx) < 8 and math.abs(p.wy - wy) < 8 then return true, r end
    end
  end
  return false, tostring(t.label)
end
local function pestanas() local out = {} for i, p in ipairs((G.Pestanas())) do out[i] = p.id end return table.concat(out, " ") end
local ENANOS = { 1051, 1053, 1052 } -- (los demoledores, 1054, ya están)

if (tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1) == 2 then
  -------------------------------------------------------------------------
  PASO("después de /reload sigues en la misma misión, y al entregarla vuelves a tu guía", function()
    RUN_TIMERS(8) T.Correr() pintar()
    local antes = AlfaCharDB.prueba171
    REVISA(id() == MIA, "tras /reload el recuadro ya no sigue la misión: " .. tostring(id()))
    REVISA(dice("Malas hierbas"), "tras /reload el recuadro no dice la misión: " .. lineas())
    REVISA(G.EsMiDestino(V.DestinoActual()), "tras /reload la flecha no va a la misión")
    T.Terminar(HIERBAS) luego()
    REVISA(dice("Entrega") and flechaA({ 733 }), "tras /reload, lista, no te manda a entregarla: " .. lineas())
    T.Entregar(HIERBAS) luego()
    REVISA(antes and id() == antes, "al entregarla no volvió a la guía de antes: " .. tostring(id()) .. " y era " .. tostring(antes))
  end)
  PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
  PRUEBA_FIN()
  return
end

T.Correr() pintar()
local guia = id()
local nombreGuia = guia and G.Titulo(guia)

---------------------------------------------------------------------------
PASO("eliges una misión en Misiones: el recuadro pasa a ser esa misión", function()
  REVISA(guia ~= nil, "la escena no trae guía")
  REVISA(not dice("Los enanos oscuros"), "la escena ya la tenía en el recuadro")
  -- por donde lo hace el jugador: su renglón en Misiones
  local r
  for _, m in ipairs(Ru.Hacer.Misiones().faltan) do if m.qid == GUERRA then r = m end end
  REVISA(r, "no está en «Por terminar»")
  if r then r.ir() RUN_TIMERS(3) pintar() end
  print("PRUEBA: cabecera: " .. cab())
  print("PRUEBA: recuadro: " .. lineas())
  REVISA(dice("Los enanos oscuros"), "el recuadro no cambió a la misión: " .. lineas())
  REVISA(dice("3/15") and dice("0/5"), "no dice lo que pide con su cuenta")
  REVISA(not cab():find(nombreGuia, 1, true) or dice("Los enanos oscuros"), "la cabecera sigue siendo la de tu guía: " .. cab())
  REVISA(flechaA(ENANOS), "la flecha no va a lo que pide: " .. tostring(select(2, flechaA(ENANOS))))
  REVISA(dice("Luego"), "no dice que luego se entrega")
  sano("una misión elegida")
end)

---------------------------------------------------------------------------
PASO("la terminas: «ahora entrégala», y la flecha va con quien la recibe", function()
  T.Terminar(GUERRA) luego()
  print("PRUEBA: recuadro: " .. lineas())
  REVISA(dice("Entrega"), "no dice que la entregues: " .. lineas())
  REVISA(flechaA({ 1074 }), "la flecha no va con quien la recibe: " .. tostring(select(2, flechaA({ 1074 }))))
  sano("por entregar")
end)

---------------------------------------------------------------------------
PASO("la entregas: el recuadro y la flecha vuelven a tu guía, sin nada de sobra", function()
  T.Entregar(GUERRA) luego()
  REVISA(id() == guia, "no volvió a tu guía: " .. tostring(id()))
  REVISA(not pestanas():find(MIA, 1, true), "la misión entregada sigue abierta en Planes: " .. pestanas())
  -- (1.9.3: una guía de nivel se ve por su tramo corto: «Arathi · 34-36», no «30-40»)
  local tr = Ru.Tramos and Ru.Tramos.Ahora(Ru.Guia.Actual())
  REVISA(cab():find(tr and tr.nombre or nombreGuia:sub(1, 12), 1, true), "la cabecera no es la de tu guía: " .. cab())
  local t = V.DestinoActual()
  REVISA(t == nil or G.EsMiDestino(t), "la flecha no volvió a la guía")
  sano("de vuelta en la guía")
end)

---------------------------------------------------------------------------
PASO("eliges otra encima: cambia a esa, y la guía de antes no se pierde", function()
  elegir(CABEZAS)
  REVISA(dice("Cabezas de ogro"), "no cambió a la primera: " .. lineas())
  elegir(PRINCESA)
  REVISA(dice("La princesa atrapada") and not dice("Cabezas de ogro"), "no cambió a la segunda: " .. lineas())
  local n = 0
  for _, p in ipairs((G.Pestanas())) do if p.id == MIA then n = n + 1 end end
  REVISA(n == 1, "quedaron " .. n .. " misiones abiertas")
  T.Abandonar(PRINCESA) luego()
  REVISA(id() == guia, "al abandonarla no volvió a tu guía: " .. tostring(id()))
  T.Tomar(PRINCESA)
end)

---------------------------------------------------------------------------
PASO("dejas de seguirla: la misión se queda en tu registro y vuelves a tu guía", function()
  elegir(CABEZAS)
  local Se = Ru.Seguida
  REVISA(Se and Se.Actual() == CABEZAS, "no se sabe qué misión sigues")
  if not Se then return end
  Rs.Encima(true) pintar()
  local b = Rs.Piezas().dejar
  REVISA(b and b:IsVisible(), "el recuadro no trae cómo dejar de seguirla")
  sano("con el ratón encima")
  if b then b:Click() end
  luego() Rs.Encima(false) pintar()
  REVISA(id() == guia and Se.Actual() == nil, "no volvió a tu guía")
  REVISA(T.log[CABEZAS] ~= nil, "salió de tu registro")
end)

---------------------------------------------------------------------------
PASO("abres otra guía: la misión elegida no se queda de sobra en Planes", function()
  elegir(CABEZAS)
  for i, p in ipairs((G.Pestanas())) do if p.id == guia then G.ElegirPestana(i) end end
  luego()
  REVISA(id() == guia and not pestanas():find(MIA, 1, true), "sigue abierta: " .. pestanas())
  REVISA(not (Ru.Seguida and Ru.Seguida.Actual()), "Alfa cree que aún la sigues")
end)

---------------------------------------------------------------------------
PASO("con «Tu ruta» en marcha: haces la que elegiste y regresas a tu ruta donde iba", function()
  local H = Ru.Hacer
  for _, o in ipairs(H.Opciones()) do H.Elegir(o.clave, o.clave == "entregar") end
  T.Correr()
  REVISA(H.Empezar(), "no pudo armar tu ruta")
  luego()
  REVISA(H.Ruta() ~= nil, "la ruta no quedó en marcha")
  elegir(PRINCESA)
  REVISA(dice("La princesa atrapada"), "el recuadro no cambió: " .. lineas())
  T.Terminar(PRINCESA) luego()
  REVISA(dice("Entrega"), "no dice que la entregues: " .. lineas())
  T.Entregar(PRINCESA) luego()
  REVISA(H.Ruta() ~= nil and id() == "mis-rutas/hacer", "no volvió a tu ruta: " .. tostring(id()))
  -- y al acabar la ruta, a tu guía (no a la misión que ya entregaste)
  elegir(CABEZAS)
  H.Empezar() luego()
  H.Terminar(true) luego()
  REVISA(id() == guia, "al acabar la ruta no volvió a tu guía: " .. tostring(id()))
end)

---------------------------------------------------------------------------
PASO("con todas tus guías ocupadas, elegir una misión no quita ninguna", function()
  local abiertas = 0
  for _, f in ipairs(G.Lista()) do
    if #G.Pestanas() >= G.MAX_PESTANAS then break end
    if f.id ~= guia and not f.id:find("mis-rutas", 1, true) then G.AbrirPestana(f.id, false) end
  end
  abiertas = #G.Pestanas()
  REVISA(abiertas == G.MAX_PESTANAS, "la escena no llenó las pestañas: " .. abiertas)
  local antes = pestanas()
  elegir(CABEZAS)
  REVISA(dice("Cabezas de ogro"), "no la abrió: " .. lineas())
  local n, maxi = Ru.EnCurso.Cuantas()
  REVISA(n <= maxi, "la cuenta de Planes dice " .. n .. " de " .. maxi)
  if Ru.Seguida then Ru.Seguida.Dejar() end
  luego()
  REVISA(pestanas() == antes, "quitó una guía tuya: " .. pestanas() .. " y eran " .. antes)
end)

---------------------------------------------------------------------------
PASO("sin ninguna guía: al entregarla, el recuadro queda vacío y sin error", function()
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  luego()
  elegir(CABEZAS)
  REVISA(dice("Cabezas de ogro"), "sin guía no la sigue: " .. lineas())
  T.Terminar(CABEZAS) luego()
  T.Entregar(CABEZAS) luego()
  REVISA(G.Actual() == nil, "quedó algo abierto: " .. tostring(id()))
  REVISA(V.DestinoActual() == nil, "la flecha se quedó en una misión entregada")
end)

---------------------------------------------------------------------------
PASO("en combate también cambia, sin tocar nada prohibido", function()
  G.Abrir(guia) luego()
  FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true
  local b0 = #(rawget(_G, "BLOQUEOS_BANCO") or {})
  elegir(HIERBAS)
  REVISA(dice("Malas hierbas"), "en combate el recuadro no cambió: " .. lineas())
  REVISA(#(rawget(_G, "BLOQUEOS_BANCO") or {}) == b0, "el juego bloquearía a Alfa: " .. tostring((rawget(_G, "BLOQUEOS_BANCO") or {})[b0 + 1]))
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED")
  luego()
  REVISA(dice("Malas hierbas") and G.EsMiDestino(V.DestinoActual()), "al terminar la pelea no la sigue")
end)

AlfaCharDB.prueba171 = guia -- (la vuelta 2: la misma misión, después de /reload)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
