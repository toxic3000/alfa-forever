-- Prueba de la 1.9.1 (mejoras 16 y 17): medir la memoria no puede ser el tirón.
--
-- Lo guardado del 21/12 (1.9.0): PLAYER_ENTERING_WORLD de 59 ms y «recoger basura» (Medidas.lua:687) de 44. La causa anotada en los
-- dos era «contar la memoria»: 41 y 44 ms de UpdateAddOnMemoryUsage, que el juego no deja partir. Aquí contar cuesta 41 ms (un
-- reloj de mentira) y se juega como él: entrar, dos pantallas de carga y otra entrada con la misma versión.
PRUEBA_AREA("1.9.1 medir sin tirón")
local N = AlfaNucleo
local Me = N.Medidas
local gasto = 0
debugprofilestop = function() return gasto end
local cuentas = 0
UpdateAddOnMemoryUsage = function() cuentas = cuentas + 1 gasto = gasto + 41 end
local peso = { Alfa = 8000, Alfa_Nucleo = 12000, Alfa_Rutas = 5000 }
GetAddOnMemoryUsage = function(n) return peso[n] or 100 end
local function sesion() local l = Me.Entradas() return l[#l] end
local function evento(...) local g = gasto FIRE_EVENT("PLAYER_ENTERING_WORLD", ...) return gasto - g end

ENTRAR_FIEL()
PASO("la primera entrada de una versión: se cuenta una vez, fuera del evento", function()
  local e = sesion()
  REVISA(cuentas == 1, "al entrar contó la memoria " .. cuentas .. " veces")
  REVISA(e.mem and e.memA and e.memA.Nucleo == 12000, "la entrada no guardó su memoria")
end)

PASO("16: las pantallas de carga siguientes: el evento no pasa de 25 ms", function()
  local n0, peorEv, peorCuadro = cuentas, 0, 0
  for vuelta = 1, 2 do
    CUADROS_JUEGO(310, 2) -- (más de 5 min entre una y otra: antes, cada una contaba)
    peorEv = math.max(peorEv, evento(false, false))
    -- 17: y tampoco lo que deja para los cuadros de después (recoger la basura y contar al acabar)
    for _ = 1, 3000 do local g = gasto CUADRO_JUEGO(1 / 60) peorCuadro = math.max(peorCuadro, gasto - g) end
  end
  print(("MEDIDA 16: el evento, %d ms; 17: el cuadro más largo de después, %d ms; cuentas: %d"):format(peorEv, peorCuadro, cuentas - n0))
  REVISA(peorEv <= 25, ("PLAYER_ENTERING_WORLD gastó %d ms contando la memoria (tope 25)"):format(peorEv))
  REVISA(peorCuadro <= 10, ("tras la pantalla de carga un cuadro gastó %d ms contando la memoria (tope 10)"):format(peorCuadro))
end)

PASO("al salir se cuenta como siempre: se sabe lo que creció", function()
  peso.Alfa_Nucleo = 16000
  Me.Salir()
  local e = sesion()
  REVISA(e.memFin and e.memFinA.Nucleo == 16000, "al salir no contó la memoria")
  REVISA(#Me.SerieL(e) >= 2, "las pantallas de carga no anotaron ni el total barato")
end)

PASO("otra entrada con la misma versión: ninguna cuenta y la misma base", function()
  peso.Alfa_Nucleo = 12000
  local n0 = cuentas
  Me.Entrar()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  CUADROS_JUEGO(2, 60)
  local e = sesion()
  REVISA(cuentas == n0, "volvió a contar la memoria al entrar (" .. (cuentas - n0) .. " veces)")
  REVISA(e.mem and e.memA and e.memA.Nucleo == 12000, "la entrada se quedó sin su memoria")
  REVISA(#Me.Serie(e) == 1, "la serie no empieza en la entrada: " .. #Me.Serie(e))
  peso.Alfa_Nucleo = 17000
  Me.Salir()
  local texto = table.concat(Me.Texto(1), "\n")
  REVISA(texto:find("11.7", 1, true) and texto:find("16.6", 1, true), "/alfa rendimiento ya no dice qué creció: " .. texto)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
