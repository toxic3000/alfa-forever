-- Prueba de la 1.7.2 (tanda 2, punto 17): la guía te recuerda entrenar también después del 20.
--
-- Antes: los pasos de entrenar de las guías (34 del 1 al 20 y 3 del 20 al 60) son opcionales, y una guía que va contigo
-- nunca los hacía el paso de ahora: en el juego no salía ninguno. Ahora hay uno por cada dos niveles en que la ruta pasa
-- junto a un instructor (tools/guias.py), y te toca (AlDia.lua) cuando el de TU clase te queda de paso.
--
--   1. El jugador de prueba_150_jugador.lua sube del 1 al 60 con su guía (un guerrero humano): la guía lo
--      manda a entrenar en casi todos los pares de niveles en que pasa junto a su instructor, y nunca dos veces en el mismo.
--   2. Si lo omites o sigues de largo, no insiste. Lejos, en una pelea o si te desvía, no sale.
--   3. Una sola voz: «La guía te lleva a entrenar en N pasos» no promete un paso opcional.
-- Falla con HEAD: 0 de los pares después del 20.
local leer = os.getenv
local fin, pide = PRUEBA_FIN, { BANCO_RAZAS = "Human", BANCO_CLASE = "1" }
os.getenv = function(k) return pide[k] or leer(k) end
JUGADOR_INFORME = {}
PRUEBA_FIN = function() end
dofile("tools/banco/prueba_150_jugador.lua")
os.getenv, PRUEBA_FIN = leer, fin
PRUEBA_AREA("1.7.2 entrenar")

PASO("del 20 al 60 la guía te manda a entrenar cada dos niveles, cuando pasas junto a tu instructor", function()
  local x = JUGADOR_INFORME[1]
  if not REVISA(x ~= nil, "no hubo jugador") then return end
  local e = x.entrena
  REVISA(e.junto60 >= 8, "la ruta pasa junto a su instructor en " .. e.junto60 .. " pares después del 20: no prueba nada")
  REVISA(e.fue60 >= e.junto60 * 0.75, ("pasa junto a su instructor en %d pares de niveles después del 20 y la guía lo mandó en %d"):format(e.junto60, e.fue60))
  REVISA(e.fue20 >= e.junto20 * 0.75, ("antes del 20: junto en %d y lo mandó en %d"):format(e.junto20, e.fue20))
  REVISA(e.doble == 0, "lo mandó dos veces en el mismo par de niveles: " .. e.doble)
end)

-- Un guerrero humano de 24 con su guía, parado donde se le pida.
local N = AlfaNucleo
local G, P, Ad, AD, Cl = AlfaGuia, AlfaGuia._p, NS_OF("Alfa_Rutas").AlDia, AlfaDatos, N.Cliente
local yo = { c = 0, wx = 0, wy = 0 }
local pelea = false
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
InCombatLockdown = function() return pelea end
UnitRace = function() return "Human", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alliance" end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
local nivel = 24
UnitLevel = function() return nivel end
local function de(i) local paso = G.Actual().pasos[i] return paso and paso.objetivos[1] and paso.objetivos[1].tipo end
local function ahora() P.Pedir(true) local i = P.Vivo() return i, i and de(i) end
local function empezar(lv)
  AlfaCharDB = {}
  nivel = lv
  P.Olvidar() P.OlvidarParaTi() P.OlvidarCompletas() P.OlvidarEntrenadores()
  G.Abrir("a/humano/3")
end
-- un instructor de guerrero de la Alianza en la ciudad de Ventormenta
local maestro
for _, npc in ipairs(AD.Instructores(0, 1)) do
  local i = AD.Info(npc)
  for _, p in ipairs(i.lado ~= "H" and AD.Mundo(npc) or {}) do
    if p.c == 0 and p.wx < -8600 and p.wx > -9000 and p.wy > 250 and p.wy < 900 then maestro = p end
  end
end

PASO("junto a tu instructor, con hechizos que te faltan: el paso de ahora es entrenar, y al salir de su ventana ya no", function()
  if not REVISA(maestro ~= nil, "no hay instructor de guerrero en Ventormenta") then return end
  empezar(24)
  yo.c, yo.wx, yo.wy = 0, -10500, 1000 -- (Páramos de Poniente: ninguno cerca)
  local _, t = ahora()
  REVISA(t ~= "entrenar", "a mil yardas de su instructor lo manda a entrenar")
  yo.wx, yo.wy = maestro.wx + 40, maestro.wy
  local i
  i, t = ahora()
  REVISA(t == "entrenar", "junto a su instructor, el paso de ahora es " .. tostring(t))
  local v = i and G.Vista(i)
  REVISA(v and v.objetivos[1].mundo, "el paso de entrenar no dice a dónde ir")
  REVISA(N.YaDicho and N.YaDicho("entrenador:24"), "la guía te lleva y Lya te lo puede volver a decir")
  local sig = Ad.Proximos(2)
  REVISA(#sig > 0 and de(sig[1]) ~= "entrenar", "mientras vas a entrenar, no dice lo que sigue")
  IsTradeskillTrainer = function() return false end
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED")
  _, t = ahora()
  REVISA(t ~= "entrenar", "ya entrenó y lo vuelve a mandar")
  nivel = 25
  FIRE_EVENT("PLAYER_LEVEL_UP", 25)
  _, t = ahora()
  REVISA(t ~= "entrenar", "en el 25 no hay hechizos nuevos: no es par")
end)

PASO("si lo omites, o sigues de largo, no insiste hasta los dos niveles siguientes", function()
  empezar(28)
  yo.c, yo.wx, yo.wy = 0, maestro.wx + 40, maestro.wy
  local i, t = ahora()
  if not REVISA(t == "entrenar", "no prueba nada: " .. tostring(t)) then return end
  G.Omitir(i)
  _, t = ahora()
  REVISA(t ~= "entrenar", "lo omitiste y te ofrece otro paso de entrenar")
  empezar(30)
  _, t = ahora()
  REVISA(t == "entrenar", "al 30 ya toca otra vez: " .. tostring(t))
  yo.wx, yo.wy = -10500, 1000
  ahora()
  yo.wx, yo.wy = maestro.wx + 40, maestro.wy
  _, t = ahora()
  REVISA(t ~= "entrenar", "seguiste de largo y al volver a pasar insiste")
end)

PASO("en una pelea no cambia tu paso", function()
  empezar(26)
  yo.c, yo.wx, yo.wy = 0, -10500, 1000
  ahora()
  pelea = true
  yo.wx, yo.wy = maestro.wx + 40, maestro.wy
  local _, t = ahora()
  REVISA(t ~= "entrenar", "en combate lo manda a entrenar")
  pelea = false
end)

PASO("una sola voz: lo opcional no se promete («La guía te lleva a entrenar en N pasos»)", function()
  local R = NS_OF("Alfa_Inicio").Rec
  if not REVISA(R and R.PasosAEntrenar, "no está Recordatorios") then return end
  empezar(22)
  yo.c, yo.wx, yo.wy = 0, -10500, 1000
  ahora()
  -- (uno opcional justo después del paso de ahora)
  local va, vista = N.Guia.PasoVivo, N.VistaPaso
  N.Guia.PasoVivo = function() return 5 end
  N.VistaPaso = function(k) return { tipo = k == 7 and "entrenar" or "hacer", estado = k == 7 and "opcional" or "pendiente" } end
  local n = R.PasosAEntrenar()
  N.Guia.PasoVivo, N.VistaPaso = va, vista
  REVISA(n == nil, "promete entrenar en " .. tostring(n) .. " pasos con un paso opcional")
end)
PRUEBA_FIN()
