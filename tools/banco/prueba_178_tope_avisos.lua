-- Prueba de la 1.7.8: tope de avisos por minuto.
--
-- Había tope de pila (K.AvisosLlenos) y de repetición por clave (N.Repeticion), pero diez avisos
-- distintos en un minuto salían todos. Ahora los útiles que no pediste (prioridad 3 o más): como
-- mucho N.AVISOS_POR_MINUTO (4) en 60 s; los demás quedan en la campanita (origen «tope»). Lo urgente
-- y lo que pides no cuentan.
BANCO_MOMENTOS = true
PRUEBA_AREA("1.7.8 tope de avisos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

local salieron = {}
N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" then salieron[#salieron + 1] = tostring(o.titulo) end end)
local function correr(n) for _ = 1, n do RUN_TIMERS(1) end end
local function cuenta(prefijo)
  local n = 0
  for _, t in ipairs(salieron) do if t:find(prefijo, 1, true) == 1 then n = n + 1 end end
  return n
end

PASO("doce avisos distintos en un minuto: cuatro a la vista", function()
  correr(10)
  if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
  for i = 1, 12 do
    K.Aviso({ titulo = "Distinto " .. string.rep("x", i), texto = "Cosa número " .. string.rep("y", i), lya = false, duracion = 3 })
    correr(4)
  end
  local n = cuenta("Distinto ")
  print(("PRUEBA: 12 avisos útiles en 48 s, %d a la vista"):format(n))
  REVISA(n == (N.AVISOS_POR_MINUTO or 0), "salieron " .. n .. " de 12 (debían ser " .. tostring(N.AVISOS_POR_MINUTO) .. ")")
  local enCampanita = 0
  local d = N.DatosPersonaje("momentos")
  for _, e in ipairs(type(d.recientes) == "table" and d.recientes or {}) do
    if e.origen == "tope" and tostring(e.titulo):find("^Distinto ") then enCampanita = enCampanita + 1 end
  end
  REVISA(enCampanita == 12 - n, "en la campanita quedaron " .. enCampanita .. " (debían ser " .. (12 - n) .. ")")
end)

PASO("lo urgente y lo pedido no cuentan", function()
  local a = K.Aviso({ titulo = "Urgente con tope", texto = "Ya.", lya = false, prioridad = 1 })
  local b = K.Aviso({ titulo = "Pedido con tope", texto = "Lo pediste.", lya = false, pedido = true })
  correr(3)
  REVISA(cuenta("Urgente con tope") == 1, "lo urgente se calló por el tope")
  REVISA(cuenta("Pedido con tope") == 1, "lo pedido se calló por el tope")
end)

-- (revisión) lo que «Tranquilo» ya calla (un detalle va directo a la campanita) no gasta lugar del
-- minuto: antes cuatro detalles callados tapaban el siguiente aviso útil.
PASO("lo que «Tranquilo» calla no gasta el tope", function()
  correr(65)
  if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
  local antes = N.Ajuste("nucleo.tope")
  N.PonerAjuste("nucleo.tope", 10) -- (Tranquilo: lo de fábrica desde la migración 14)
  REVISA(N.Tranquilo and N.Tranquilo(), "no se pudo prender «Tranquilo»")
  if N.TopeOlvidar then N.TopeOlvidar() end
  for i = 1, 5 do
    K.Aviso({ titulo = "Detalle callado " .. string.rep("d", i), texto = "Poca cosa " .. string.rep("e", i), lya = false, prioridad = 4, menor = true })
    correr(2)
  end
  if N.TopeOlvidar then N.TopeOlvidar() end
  K.Aviso({ titulo = "Útil tras los detalles", texto = "Esto sí sirve.", lya = false })
  correr(3)
  print(("PRUEBA: con Tranquilo, %d detalles a la vista y el útil %d"):format(cuenta("Detalle callado "), cuenta("Útil tras los detalles")))
  N.PonerAjuste("nucleo.tope", antes)
  REVISA(cuenta("Detalle callado ") == 0, "«Tranquilo» no calló los detalles (la escena no prueba lo que dice)")
  REVISA(cuenta("Útil tras los detalles") == 1, "los detalles que calló «Tranquilo» gastaron el tope: el útil no salió")
end)

PASO("pasado el minuto, vuelve a salir", function()
  correr(65)
  K.Aviso({ titulo = "Después del minuto", texto = "Otra cosa.", lya = false })
  correr(3)
  REVISA(cuenta("Después del minuto") == 1, "pasado el minuto, el aviso no salió")
end)

BANCO_MOMENTOS = nil
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
