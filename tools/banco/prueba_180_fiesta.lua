-- Prueba de la 1.8.0 (plan, punto 18): la pregunta del adorno de temporada espera con un personaje nuevo.
--
-- Con un personaje de nivel 5 o menos, la pregunta de la fiesta espera a que pasen sus primeros 10 minutos (ahí ya
-- caben los 3 mensajes de la meta de la 1.7.2). Con uno de más nivel sale como siempre, a los 20 s de entrar.
-- Dentro de una mazmorra no pregunta: espera a que salgas (se vio entrando al juego dentro de una, con tu grupo).
-- La escena entera, en prueba_180_fiesta_primeros.lua.
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 1 })
PRUEBA_AREA("1.8.0 la fiesta espera con alguien nuevo")
PRUEBA_ENTRAR()
local K = AlfaNucleo.Kit

PASO("1. Nivel 1: la pregunta espera más de 10 minutos", function()
  REVISA(type(K.EsperaTemporada) == "function", "no hay K.EsperaTemporada")
  if not K.EsperaTemporada then return end
  REVISA(K.EsperaTemporada() > 600, "con nivel 1 la pregunta de la fiesta sale a los " .. tostring(K.EsperaTemporada()) .. " s (dentro de sus primeros 10 minutos)")
end)

PASO("2. Nivel 30: sale como siempre, a los 20 s", function()
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 30 })
  if not K.EsperaTemporada then return end
  REVISA(K.EsperaTemporada() == 20, "con nivel 30 la pregunta debía salir a los 20 s y sale a los " .. tostring(K.EsperaTemporada()))
end)

PASO("3. La pregunta, una sola vez por fiesta y año", function()
  K.fechaPrueba = { 12, 16 }
  local d = AlfaNucleo.Datos("kit")
  d.temporadaElegida, d.temporadaPreguntada = nil, nil
  local avisos = 0
  local real = K.Aviso
  K.Aviso = function(o, ...) if o and tostring(o.titulo):find("Fiesta de Invierno", 1, true) then avisos = avisos + 1 end return real(o, ...) end
  K.PreguntarTemporada()
  K.PreguntarTemporada()
  K.Aviso = real
  K.fechaPrueba = nil
  REVISA(avisos == 1, "la pregunta de la fiesta salió " .. avisos .. " veces (debía ser 1)")
end)

PASO("4. Dentro de una mazmorra no pregunta; al salir, sí", function()
  REVISA(type(K.ProgramarTemporada) == "function", "no hay K.ProgramarTemporada")
  if not K.ProgramarTemporada then return end
  local N = AlfaNucleo
  K.fechaPrueba = { 12, 16 }
  local d = N.Datos("kit")
  d.temporadaElegida, d.temporadaPreguntada = nil, nil
  local avisos = 0
  local real, realII = K.Aviso, IsInInstance
  K.Aviso = function(o, ...) if o and tostring(o.titulo):find("Fiesta de Invierno", 1, true) then avisos = avisos + 1 end return real(o, ...) end
  IsInInstance = function() return true, "party" end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  REVISA(N.EnInstancia() == true, "el reloj no supo que entraste a la mazmorra")
  K.ProgramarTemporada()
  TIEMPO(90)
  REVISA(avisos == 0, "dentro de la mazmorra preguntó por el adorno de la fiesta")
  IsInInstance = function() return false, "none" end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(5)
  REVISA(avisos == 1, "al salir de la mazmorra la pregunta salió " .. avisos .. " veces (debía ser 1)")
  K.Aviso, IsInInstance = real, realII
  K.fechaPrueba = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
