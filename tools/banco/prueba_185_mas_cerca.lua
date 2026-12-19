-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 1 y 4): «La misión más cerca».
--
-- 1) Antes buscaba solo en el mapa donde estás: una misión de Forever (id 30000 o más, sin ficha en los datos de
--    Alfa) lista para entregar en otro continente nunca se ofrecía y la tecla decía «No sé dónde se hacen tus
--    misiones». Ahora, como «Llévame» (1.8.2), un clic también busca en los mapas de las demás zonas.
-- 2) La misión con tiempo a la que le quedan menos de 10 minutos va primero, aunque otra quede más cerca.
PRUEBA_AREA("1.8.5 la misión más cerca")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local GUERRA, CABEZAS = 303, 691
local MAGO = 93464 -- (de Forever: id 30000 o más, sin ficha en los datos de Alfa)
T.Poner({})
T.TITULOS[MAGO] = "Un mago vino a verme"
local N = T.Entrar()
local Ru = T.Ru
local V = N.Viaje
local QL = C_QuestLog
-- Lo que el juego marca en sus mapas: la de Forever, en Desolace (Kalimdor); tú estás en Arathi.
local MARCAS = { [1443] = { { questID = MAGO, x = 0.55, y = 0.30 } } }
QL.GetQuestsOnMap = function(m) return MARCAS[m] end
QL.GetNextWaypoint = nil
local function luego() RUN_TIMERS(3) T.Correr() end
local function aDonde() local t = V.DestinoActual() return t and tostring(t.label) or "ningún lado" end

PASO("una de Forever lista en otro continente se ofrece", function()
  T.Tomar(MAGO, true) luego()
  Ru.Ligero.OlvidarJuego()
  local ok, que = AlfaRuta.MisionMasCerca()
  luego()
  REVISA(ok == true, "«La misión más cerca» no ofreció la de Forever que está lejos: " .. tostring(que))
  REVISA(que == MAGO, "ofreció otra: " .. tostring(que))
  local seg = Ru.Seguida and Ru.Seguida.Actual and Ru.Seguida.Actual()
  REVISA(seg == MAGO, "no pasó a ser la que sigues: " .. tostring(seg))
end)

PASO("el menú «Tus misiones ›» también ofrece la de Forever que está lejos", function()
  T.Tomar(MAGO, true) luego()
  Ru.Ligero.OlvidarJuego()
  local l = Ru.IrMision.Cercanas({ tope = 5 })
  local hay = false
  for _, e in ipairs(l) do if e.qid == MAGO then hay = true end end
  REVISA(hay, "el menú de la flecha no ofrece la de Forever que está en otro continente (" .. #l .. " ofrecidas)")
  -- lo que se pide a cada rato y solo de este lado no la busca allá
  local l2 = Ru.IrMision.Cercanas({ mismoContinente = true, porDistancia = true, tope = 5 })
  for _, e in ipairs(l2) do REVISA(e.qid ~= MAGO, "una de otro continente se coló en «solo de este lado»") end
  T.Abandonar(MAGO) luego()
end)

PASO("sin lugar para ninguna, dice cuántas son", function()
  T.Tomar(7011) T.Tomar(7012) luego()
  Ru.Ligero.OlvidarJuego()
  QL.GetQuestsOnMap = function() return nil end
  local textos = {}
  local K = N.Kit
  local real = K.Aviso
  K.Aviso = function(o) textos[#textos + 1] = tostring(o.texto) return real(o) end
  AlfaRuta.MisionMasCerca() luego()
  K.Aviso = real
  local dijo = false
  for _, t in ipairs(textos) do if t:find("2 de tus misiones", 1, true) then dijo = true end end
  REVISA(dijo, "no dijo cuántas misiones se quedaron sin lugar: " .. table.concat(textos, " | "))
  T.Abandonar(7011) T.Abandonar(7012) luego()
  QL.GetQuestsOnMap = function(m) return MARCAS[m] end
end)

PASO("la que corre contra el reloj va primero", function()
  T.Abandonar(MAGO) luego()
  Ru.Ligero.OlvidarJuego()
  T.Tomar(GUERRA) T.Tomar(CABEZAS) luego()
  -- sin reloj: gana la que cuesta menos llegar (la que sea); con reloj en la otra, gana la otra
  local ok1, q1 = AlfaRuta.MisionMasCerca()
  luego()
  REVISA(ok1 and (q1 == GUERRA or q1 == CABEZAS), "sin reloj no ofreció ninguna: " .. tostring(q1))
  local otra = q1 == GUERRA and CABEZAS or GUERRA
  local C = AlfaComodidades
  C.MisionConPrisa = function() return otra end
  C.TiempoMision = function(q) return q == otra and 240 or nil end
  local ok2, q2 = AlfaRuta.MisionMasCerca()
  luego()
  REVISA(ok2 and q2 == otra, "con 4 minutos de reloj en " .. otra .. " ofreció " .. tostring(q2))
  -- (con mucho tiempo por delante ya no manda)
  C.TiempoMision = function(q) return q == otra and 3000 or nil end
  local _, q3 = AlfaRuta.MisionMasCerca()
  luego()
  REVISA(q3 == q1, "con 50 minutos por delante el reloj no debía mandar: " .. tostring(q3))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
