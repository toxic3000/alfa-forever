-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2: la flecha que se pierde.
--
-- Lo que dijo Toxic (19/12/2026, con la 1.8.1): «De repente pones una misión y se va, se pierde. Y aunque le des al
-- logo del mapa para que aparezca, no aparece. Tuve que desactivar y activar el addon para que se refrescara.»
-- Su partida guardada: seguía «Un mago vino a verme» (93464, de Forever: los datos de Alfa no la traen), lista para
-- entregar en Desolace mientras él cazaba en los Reinos del Este, y la guía de la misión elegida no tenía lugar.
--
-- La causa: el lugar de una misión de Forever lo da el juego (Ligero.lua, Lg.DelJuego). Desde aquí solo se mira el
-- mapa donde estás; las marcas de las demás zonas solo con «todo» (lo que pide un clic: «Tu ruta», «Entregar lo
-- listo»). La flecha usaba lo que esa búsqueda dejó guardado 30 s; al vencer, al cambiar de zona o con cualquier
-- aviso de marcas del juego se volvía a preguntar solo aquí, no salía nada, la flecha se soltaba (MotorFlecha.lua) y
-- ya nada la traía de vuelta: desde aquí esa marca no se ve nunca. Y elegirla sin esa búsqueda antes (desde
-- Misiones) la seguía sin lugar: la flecha se iba al momento.
-- Aquí también se prueban los otros caminos que podían esconderla: abandonar, entregar, otra misión, pantalla de
-- carga, montar, pelear, ocultar Alfa, morir y revivir, y el botón de la flecha del menú de Alfa.
PRUEBA_AREA("1.8.2 la flecha perdida")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, CABEZAS, PRINCESA, HIERBAS = 303, 691, 642, 204
local MAGO, OTRA = 93464, 93470 -- (de Forever: id 30000 o más, sin ficha en los datos de Alfa)
T.metas[GUERRA] = { { "Enano Hierro Negro", 3, 15 }, { "Saboteador Hierro Negro", 0, 5 }, { "Tunelador Hierro Negro", 0, 5 }, { "Demoledor Hierro Negro", 5, 5 } }
T.metas[HIERBAS] = { { "Hierba de la selva", 2, 7, "item" }, { "Tallo verde", 0, 1, "item" } }
T.metas[PRINCESA] = { { "Piedra de la princesa", 2, 12, "item" } }
T.metas[CABEZAS] = { { "Cabeza de ogro", 1, 10, "item" }, { "Cabeza de mago ogro", 0, 4, "item" }, { "Garra de Bolg", 0, 1, "item" } }
T.TITULOS[MAGO] = "Un mago vino a verme"
T.TITULOS[OTRA] = "Lo que pide el viento"
local N = T.Entrar()
local Ru = T.Ru
local V = N.Viaje

-- Lo que el juego marca en sus mapas: las dos de Forever, en Kalimdor (Desolace y Los Baldíos).
local QL = C_QuestLog
local MARCAS = { [1443] = { { questID = MAGO, x = 0.55, y = 0.30 } }, [1413] = { { questID = OTRA, x = 0.0136, y = 0.292 } } }
QL.GetQuestsOnMap = function(m) return MARCAS[m] end
QL.GetNextWaypoint = nil

local function luego() RUN_TIMERS(3) T.Correr() end
local function seguir(q) local ok, por = AlfaRuta.LlevameMision(q) luego() return ok, por end
-- La flecha como la ve el jugador: a la vista y con un destino.
local function seVe() RATON_ADELANTAR(1) local f = rawget(_G, "AlfaNavArrow") return f ~= nil and f:IsShown() and V.DestinoActual() ~= nil end
local function va(titulo)
  local t = V.DestinoActual()
  return seVe() and t ~= nil and tostring(t.label or ""):find(titulo, 1, true) ~= nil
end
local function aDonde() local t = V.DestinoActual() return t and tostring(t.label) or "ningún lado" end

---------------------------------------------------------------------------
PASO("los caminos de siempre no pierden la flecha", function()
  REVISA(seVe(), "al entrar no hay flecha")
  seguir(GUERRA)
  REVISA(va("Los enanos oscuros"), "al elegir una misión la flecha no va a ella: " .. aDonde())
  seguir(CABEZAS)
  REVISA(va("Cabezas de ogro"), "al elegir otra la flecha no cambió: " .. aDonde())
  T.Abandonar(CABEZAS) luego()
  REVISA(seVe(), "al abandonar la que seguías la flecha se fue")
  seguir(PRINCESA)
  T.Terminar(PRINCESA) luego()
  REVISA(va("La princesa"), "al terminarla la flecha no lleva a entregarla: " .. aDonde())
  T.Entregar(PRINCESA) luego()
  REVISA(seVe(), "al entregar la que seguías la flecha se fue")
  seguir(HIERBAS)
  PANTALLA_DE_CARGA() luego()
  REVISA(va("Malas hierbas"), "tras una pantalla de carga la flecha se fue: " .. aDonde())
  local montado = IsMounted
  IsMounted = function() return true end
  FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") luego()
  REVISA(va("Malas hierbas"), "al montar la flecha se fue")
  IsMounted = montado
  FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") luego()
  candado = true FIRE_EVENT("PLAYER_REGEN_DISABLED") luego()
  REVISA(va("Malas hierbas"), "en la pelea la flecha se fue")
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") luego()
  REVISA(va("Malas hierbas"), "al acabar la pelea la flecha no volvió")
  N.Ocultar(true) RUN_TIMERS(1)
  N.Ocultar(false) luego()
  REVISA(va("Malas hierbas"), "al volver a mostrar Alfa la flecha no volvió")
  FIEL_MORIR() RUN_TIMERS(3) FIEL_LIBERAR() RUN_TIMERS(5)
  REVISA(seVe(), "de fantasma no hay flecha a tu cuerpo")
  FIEL_VOLVER_AL_CUERPO() luego()
  REVISA(va("Malas hierbas"), "al revivir la flecha no volvió a la misión: " .. aDonde())
  FIEL_MORIR() RUN_TIMERS(3) FIEL_LIBERAR() RUN_TIMERS(5) FIEL_ANGEL() luego()
  REVISA(va("Malas hierbas"), "al revivir con el ángel la flecha no volvió a la misión: " .. aDonde())
end)

---------------------------------------------------------------------------
-- Lo de Toxic: la elige con «Tu ruta» abierta (que ya buscó en todos los mapas dónde se entrega) y sigue jugando.
PASO("una de Forever lista para entregar en otro continente: la flecha no se pierde", function()
  T.Tomar(MAGO, true) luego()
  Ru.Vuelta.Listas() -- (lo que «Tu ruta» y «Entregar lo listo» preguntan: las marcas de todos los mapas)
  local ok, por = seguir(MAGO)
  REVISA(ok, "no se pudo elegir: " .. tostring(por))
  REVISA(va("Un mago vino a verme"), "al elegirla la flecha no va a entregarla: " .. aDonde())
  FIEL_POSICION_MAPA(1417, 0.52, 0.47) RUN_TIMERS(35) luego()
  REVISA(va("Un mago vino a verme"), "pasó medio minuto, caminaste un poco y la flecha se perdió: " .. aDonde())
  FIRE_EVENT("QUEST_POI_UPDATE") FIEL_POSICION_MAPA(1417, 0.55, 0.50) luego()
  REVISA(va("Un mago vino a verme"), "el juego avisó de sus marcas y la flecha se perdió: " .. aDonde())
  local q0 = Ru.Ligero.consultasJuego
  T.Ir(1424, 0.50, 0.50) luego()
  -- (buscarla en los mapas de las demás zonas cuesta una pregunta por mapa, guardada 30 s: nunca más que los mapas)
  local n = Ru.Ligero.consultasJuego - q0
  REVISA(n <= 80, "al cruzar de zona Alfa le preguntó al juego " .. n .. " veces")
  REVISA(va("Un mago vino a verme"), "al cruzar a otra zona la flecha se perdió: " .. aDonde())
  -- (1.8.2: el juego avisa de sus marcas a cada rato, también en pelea: después de hallarla, se mira primero donde
  -- estaba, no todas las zonas otra vez)
  for i = 1, 3 do
    local q1 = Ru.Ligero.consultasJuego
    FIRE_EVENT("QUEST_POI_UPDATE") luego()
    local m = Ru.Ligero.consultasJuego - q1
    REVISA(m <= 6, "con el aviso de marcas número " .. i .. " Alfa le preguntó al juego " .. m .. " veces")
    REVISA(va("Un mago vino a verme"), "con el aviso de marcas número " .. i .. " la flecha se perdió: " .. aDonde())
  end
  -- El botón «Mostrar u ocultar la flecha» del menú de Alfa (dos veces): vuelve a verse.
  N.PonerAjuste("nav.arrow", false) RUN_TIMERS(1)
  N.PonerAjuste("nav.arrow", true) luego()
  REVISA(va("Un mago vino a verme"), "con el botón de la flecha del menú de Alfa no vuelve: " .. aDonde())
end)

---------------------------------------------------------------------------
PASO("una de Forever elegida desde Misiones, sin nada buscado antes", function()
  seguir(GUERRA)
  T.Tomar(OTRA, true) luego()
  Ru.Ligero.OlvidarJuego()
  local ok, por = seguir(OTRA)
  REVISA(ok, "al elegirla dice que no sabe dónde se entrega, y el juego la marca en Los Baldíos: " .. tostring(por))
  REVISA(va("Lo que pide el viento"), "al elegirla la flecha se fue: " .. aDonde())
  FIEL_POSICION_MAPA(1424, 0.53, 0.47) RUN_TIMERS(35) luego()
  REVISA(va("Lo que pide el viento"), "medio minuto después la flecha se perdió: " .. aDonde())
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
