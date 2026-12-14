-- banco: BANCO_COMPARA_SECRETOS=1
-- juego: Alfa_Nucleo/DatosPropios.lua:3646
-- Prueba de la 1.7.8 (guardianes, ficha 2): el banco truena al comparar un secreto con un texto.
--
-- El error del juego (14/12, guerrero 37 solo, en una mazmorra de Forever):
--   «DatosPropios.lua:3646: attempt to compare local 's' (a secret string value, while execution tainted
--   by 'Alfa_Nucleo')», pila 3646 <- 3659 (globo del PNJ) <- 3675 (delJuego) <- 3745 (la cola de nombres).
-- Por qué pasó el banco: el secreto del banco es un userdata con __eq y Lua 5.1 solo llama __eq si los
-- dos lados son del mismo tipo, así que `secreto ~= ""` daba true sin tronar. Con
-- BANCO_COMPARA_SECRETOS=1, run.py cambia esas comparaciones del código de Alfa por __CMP (api.lua),
-- que truena como el juego. Con el código de la 1.7.7 esta escena falla en DatosPropios.lua:3646.
PRUEBA_AREA("1.7.8 compara secretos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = rawget(_G, "AlfaDatos")

PASO("el banco compara como el juego", function()
  REVISA(os.getenv("BANCO_COMPARA_SECRETOS") == "1", "la escena no corre con BANCO_COMPARA_SECRETOS=1")
  REVISA(type(rawget(_G, "__CMP")) == "function", "no hay __CMP en api.lua")
  -- __CMP: un secreto contra un texto truena; contra nil, no (el juego no compara tipos distintos con nil)
  local ok = pcall(__CMP, SECRETO("Lobo"), "", "~=")
  REVISA(not ok, "__CMP no truena con un secreto contra un texto")
  REVISA(pcall(__CMP, SECRETO("Lobo"), nil, "=="), "__CMP truena con un secreto contra nil")
  REVISA(__CMP("a", "a", "==") == true and __CMP("a", "b", "~=") == true and __CMP(1, 2, "==") == false, "__CMP compara mal lo normal")
end)

PASO("el nombre de un PNJ con su globo en secreto (como pnjDelGlobo, 3646)", function()
  GLOBOS_PRENDER({ secretos = true })
  GLOBOS_BANCO["pnj:999801"] = { { leftText = "Señor feudal", type = 2 } }
  local ok, v = pcall(AD.Nombre, "pnj", 999801)
  REVISA(ok, "pedir el nombre de un PNJ con su globo en secreto truena: " .. tostring(v))
  REVISA(ok and v == nil, "con el globo en secreto da un nombre: " .. tostring(v))
  GLOBOS_SECRETOS = false
end)

PASO("la cola de nombres dentro de una mazmorra de Forever (3745, la pila del juego)", function()
  local m = MAZMORRA_SECRETA({ nombre = "El Salón de Señores Feudales", enemigo = "Señor feudal" })
  local antes = #ERRORS
  for id = 999811, 999818 do AD.PedirNombre("pnj", id) end
  TIEMPO(3)
  REVISA(#ERRORS == antes, "la cola de nombres de PNJ truena dentro de la mazmorra")
  REVISA(#m.lineas > 0, "la cola de nombres no le pidió su globo al juego (la escena no prueba nada)")
  m.Salir()
  GLOBOS_APAGAR()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
