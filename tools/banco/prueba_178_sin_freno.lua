-- Prueba de la 1.7.8: ningún aviso se salta el freno sin decir hasta cuándo sirve.
-- 1.8.3 (48): esta escena arma a propósito avisos importantes sin botón («Siempre que se repite», «Tabla que se repite») para ver el freno.
-- banco: BANCO_NUNCA=aviso
--
-- El freno de repeticiones (N.Repeticion, N.YaSeVio) no mira un aviso con botón seguro, de prioridad 1
-- o importante = "siempre". Así el de «por abrir» de Toxic no paraba de salir en la mazmorra. Ahora
-- K.Aviso le pone a ese aviso un freno propio: el mismo no sale dos veces en K.SIN_FRENO_VENTANA s,
-- salvo que traiga suceso, sirve o repetir = true (un «Te atacan» de verdad).
PRUEBA_AREA("1.7.8 sin freno")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

local salieron = {}
N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" then salieron[tostring(o.titulo)] = (salieron[tostring(o.titulo)] or 0) + 1 end end)

PASO("urgente, 5 veces en 30 s: sale una", function()
  for _ = 1, 5 do
    K.Aviso({ titulo = "Urgente que se repite", texto = "Lo mismo otra vez.", lya = false, prioridad = 1 })
    TIEMPO(6)
  end
  local n = salieron["Urgente que se repite"] or 0
  print("PRUEBA: el mismo aviso urgente salió " .. n .. " veces en 30 s")
  REVISA(n == 1, "el mismo aviso urgente salió " .. n .. " veces en 30 s (debía ser 1)")
end)

PASO("«siempre», 5 veces en 30 s: sale una", function()
  for _ = 1, 5 do
    K.Aviso({ titulo = "Siempre que se repite", texto = "Lo mismo otra vez.", lya = false, importante = "siempre" })
    TIEMPO(6)
  end
  REVISA((salieron["Siempre que se repite"] or 0) == 1, "el mismo aviso «siempre» salió " .. tostring(salieron["Siempre que se repite"]) .. " veces")
end)

PASO("con repetir = true sigue saliendo", function()
  for _ = 1, 3 do
    K.Aviso({ titulo = "Te atacan", texto = "Cuidado.", lya = false, prioridad = 1, repetir = true })
    TIEMPO(6)
  end
  REVISA((salieron["Te atacan"] or 0) == 3, "«Te atacan» con repetir = true salió " .. tostring(salieron["Te atacan"]) .. " de 3")
end)

-- (revisión) quien guarda su tabla de opciones y la vuelve a mandar también tiene freno: el freno no
-- se marca en la tabla (antes `o.alfaSinFreno` dejaba pasar la segunda vez).
PASO("la misma tabla dos veces: la segunda se frena", function()
  local o = { titulo = "Tabla que se repite", texto = "La misma tabla.", lya = false, prioridad = 1 }
  K.Aviso(o)
  TIEMPO(6)
  K.Aviso(o)
  TIEMPO(6)
  REVISA((salieron["Tabla que se repite"] or 0) == 1, "la misma tabla salió " .. tostring(salieron["Tabla que se repite"]) .. " veces (debía ser 1)")
end)

PASO("pasado el minuto vuelve a salir", function()
  TIEMPO(65)
  K.Aviso({ titulo = "Urgente que se repite", texto = "Lo mismo otra vez.", lya = false, prioridad = 1 })
  REVISA((salieron["Urgente que se repite"] or 0) == 2, "pasado el minuto, el aviso urgente no volvió a salir")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
