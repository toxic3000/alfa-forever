-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (L1): pensar una ruta sin pedazos largos.
--
-- En el juego de Toxic (1.7.0) el pedazo de fondo más largo midió 33,3 / 21,8 / 14,9 / 20,2 ms, siempre de
-- Alfa_Rutas/Tareas.lua. Salía de tres cosas: (1) el último tramo de pensar (hasta 5 ms) y el alTerminar (limpiar la
-- guía de antes, abrir la nueva, pintarla) corrían en el mismo cuadro; (2) ese alTerminar, de un jalón; (3) la lista de
-- instructores, la primera vez, sin un respiro. Y lo medido decía solo «Tareas.lua:96», la misma línea para todas.
--
-- Aquí el reloj fino avanza cuando la prueba dice (gastar), así que no depende de la PC; los milisegundos de verdad van
-- aparte, impresos (para verlos finos: BANCO_PERFIL=1), y se revisan con holgura.
PRUEBA_AREA("1.7.1 fondo de rutas")
dofile("tools/banco/ruta170.lua")
local T = R170
local mas = 0 -- (los ms que la prueba dice haber gastado)
local parado = nil -- (con el reloj parado, solo cuentan esos)
debugprofilestop = function() return (parado or PERFIL_RELOJ() * 1000) + mas end
local function gastar(ms) mas = mas + ms end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H, G = Ru.Tareas, AlfaRuta.Hacer, Ru.Guia
local Tr = N.Tarea
local format = string.format
local CUADRO = 1 / 60
local function cuadros(n) for _ = 1, n do CUADRO_JUEGO(CUADRO) end end
local function quieto(seg) for _ = 1, 40 do CUADROS_JUEGO(0.5, 60) if not Ta.Alguna() then CUADROS_JUEGO(seg or 1, 60) if not Ta.Alguna() then return end end end end
quieto(3)

PASO("el final de una tarea va en su propio cuadro, no pegado al último tramo", function()
  parado = PERFIL_RELOJ() * 1000
  Tr.Reiniciar()
  local acabo, entrego, dijo, seguia
  Ta.Lanzar("prueba:dos", function() gastar(4) acabo = GetTime() seguia = function() return Ta.Corriendo("prueba:dos") end return "listo" end,
    function(r) gastar(4) entrego, dijo = GetTime(), r end)
  CUADRO_JUEGO(CUADRO)
  REVISA(acabo ~= nil, "la tarea no corrió en el primer cuadro")
  REVISA(entrego == nil, "el alTerminar corrió en el mismo cuadro que el último tramo")
  REVISA(entrego ~= nil or (seguia and seguia()), "acabó de pensar y su alTerminar no ha corrido, pero ya no dice «corriendo»: otra la lanzaría de nuevo")
  cuadros(3)
  parado = nil
  REVISA(dijo == "listo", "el alTerminar no recibió lo que pensó la tarea: " .. tostring(dijo))
  REVISA(entrego and entrego > acabo, "el alTerminar no fue en un cuadro después")
  REVISA(not Ta.Corriendo("prueba:dos") and not Ta.Alguna(), "la tarea no se quitó al entregar")
  local m = Tr.Medidas()
  REVISA(m.max < 8, format("el cuadro más cargado midió %.1f ms (4 de pensar y 4 de terminar, en dos cuadros: menos de 8)", m.max))
end)

PASO("lo pesado de un final se reparte con Tareas.Luego, y desde un clic corre ya", function()
  if not Ta.Luego then REVISA(false, "falta Tareas.Luego (1.7.1)") return end
  local orden = {}
  Ta.Lanzar("prueba:luego", function() return 1 end, function()
    orden[#orden + 1] = { "fin", GetTime() }
    Ta.Luego(function()
      orden[#orden + 1] = { "uno", GetTime() }
      Ta.Luego(function() orden[#orden + 1] = { "dos", GetTime() } end)
    end)
  end)
  cuadros(8)
  REVISA(#orden == 3 and orden[1][1] == "fin" and orden[2][1] == "uno" and orden[3][1] == "dos", "los trozos no salieron los tres en orden: " .. #orden)
  REVISA(#orden == 3 and orden[2][2] > orden[1][2] and orden[3][2] > orden[2][2], "dos trozos cayeron en el mismo cuadro")
  REVISA(not Ta.Alguna(), "quedó algo pendiente")
  local ya = false
  Ta.Luego(function() ya = true end)
  REVISA(ya, "fuera de un alTerminar (un clic) no corrió de una vez")
end)

PASO("una tarea que reemplaza a otra ya pensada no se come su resultado", function()
  local dijo = {}
  Ta.Lanzar("prueba:rel", function() return "a" end, function(r) dijo[#dijo + 1] = r end)
  CUADRO_JUEGO(CUADRO)
  Ta.Lanzar("prueba:rel", function() return "b" end, function(r) dijo[#dijo + 1] = r end)
  cuadros(6)
  REVISA(table.concat(dijo, ",") == "a,b", "se entregó «" .. table.concat(dijo, ",") .. "» y no «a,b»")
  -- una que se canceló antes de entregar ya no avisa
  local tarde = false
  Ta.Lanzar("prueba:no", function() return 1 end, function() tarde = true end)
  Ta.Cancelar("prueba:no")
  cuadros(4)
  REVISA(not tarde, "una tarea cancelada avisó igual")
  -- un error en el final se reporta y no deja nada atorado
  local visto
  local antes = geterrorhandler
  geterrorhandler = function() return function(e) visto = tostring(e) end end
  Ta.Lanzar("prueba:falla", function() return 1 end, function() error("a propósito") end)
  cuadros(4)
  geterrorhandler = antes
  REVISA(visto and visto:find("a propósito", 1, true), "el error del alTerminar no se reportó")
  REVISA(not Ta.Alguna(), "el error dejó una tarea atorada")
end)

PASO("las medidas dicen qué tarea fue, no solo la línea de Tareas.lua", function()
  parado = PERFIL_RELOJ() * 1000
  Tr.Reiniciar()
  Ta.Lanzar("prueba:larga", function() gastar(21) return 1 end, function() gastar(25) end)
  CUADRO_JUEGO(CUADRO)
  local q = Tr.Medidas().quien
  REVISA(type(q) == "string" and q:find("«prueba:larga»", 1, true) ~= nil, "el pedazo largo no dice la clave de la tarea: " .. tostring(q))
  cuadros(3)
  q = Tr.Medidas().quien
  REVISA(type(q) == "string" and q:find("«prueba:larga» al terminar", 1, true) ~= nil, "no distingue el final de la tarea: " .. tostring(q))
  parado = nil
  Tr.Reiniciar()
end)

PASO("«Tu ruta»: limpiar la guía de antes y abrir la nueva, cada uno en su cuadro", function()
  T.Poner(T.REGISTRO)
  T.Ir(1417, 0.506, 0.450) T.Diario()

  local limpia, abre, piensa
  local olvidar, abrir, lanzar = Ru.Guias.Olvidar, Ru.Guias.Abrir, Ta.Lanzar
  Ru.Guias.Olvidar = function(...) limpia = limpia or GetTime() return olvidar(...) end
  Ru.Guias.Abrir = function(...) abre = abre or GetTime() return abrir(...) end
  Ta.Lanzar = function(clave, fn, ...)
    return lanzar(clave, clave == "hacer:armar" and function(...) local r = fn(...) piensa = GetTime() return r end or fn, ...)
  end
  for _, k in ipairs({ "cerca", "oro", "mandados" }) do H.Elegir(k, false) end
  H.Elegir("entregar", true)
  H.Empezar()
  T.Cuadros(function() return abre ~= nil end, 15, 60)
  Ru.Guias.Olvidar, Ru.Guias.Abrir, Ta.Lanzar = olvidar, abrir, lanzar
  REVISA(piensa and limpia and abre, "la ruta no llegó a abrirse")
  if piensa and limpia and abre then
    REVISA(limpia > piensa, "se limpió la guía de antes en el mismo cuadro en que se acabó de pensar")
    REVISA(abre > limpia, "la guía se limpió y se abrió en el mismo cuadro")
  end
  quieto()
  local i, v = G.PasoVivo()
  REVISA(H.Ruta() ~= nil and i ~= nil and v ~= nil, "«Tu ruta» no quedó abierta con un paso vivo")
end)

PASO("dentro de un pedazo de fondo, el camino de la flecha espera al cuadro que sigue", function()
  if not Tr.Dentro then REVISA(false, "falta N.Tarea.Dentro (1.7.1)") return end
  REVISA(not Tr.Dentro(), "dice que corre un pedazo y no corre ninguno")
  local dentro
  local t0 = Tr.Abrir()
  dentro = Tr.Dentro()
  Tr.Cerrar(t0)
  REVISA(dentro and not Tr.Dentro(), "no distingue si corre un pedazo")
end)

PASO("la lista de instructores, la primera vez, con respiros y completa", function()
  local AD = AlfaDatos
  if not AD.PrepararInstructores then REVISA(false, "falta AD.PrepararInstructores (1.7.1)") return end
  local como = table.concat(AD.Instructores(0, nil), ",")
  AD.OlvidarDerivados()
  local n = 0
  AD.PrepararInstructores(function() n = n + 1 end)
  REVISA(n >= 30, format("leyó las ~7 900 criaturas con %d respiros (30 o más)", n))
  REVISA(#como > 100 and table.concat(AD.Instructores(0, nil), ",") == como, "con respiros no salió la misma lista")
  -- si a medias se olvidan los datos, lo leído a medias no se queda como bueno
  AD.OlvidarDerivados()
  local k = 0
  AD.PrepararInstructores(function() k = k + 1 if k == 3 then AD.OlvidarDerivados() end end)
  REVISA(table.concat(AD.Instructores(0, nil), ",") == como, "tras olvidar los datos a medias, la lista salió mal")
  -- y la tarea que mira qué hay para hacer se la pide así
  local D, con = AD.PrepararInstructores, 0
  AD.PrepararInstructores = function(ceder) if type(ceder) == "function" then con = con + 1 end return D(ceder) end
  G.Entrenar(function() end)
  AD.PrepararInstructores = D
  REVISA(con <= 1, "se pidió más de una vez")
end)

PASO("de principio a fin: cuánto tarda y el pedazo más largo", function()
  H.Terminar(true)
  quieto()
  AlfaDatos.OlvidarDerivados()
  collectgarbage()
  collectgarbage("stop")
  Tr.Reiniciar()
  local abrir, abre = Ru.Guias.Abrir, nil
  Ru.Guias.Abrir = function(...) abre = true return abrir(...) end
  for _, k in ipairs({ "cerca", "oro", "mandados" }) do H.Elegir(k, true) end -- (todo de una, sin nada ya leído: lo peor)
  H.Elegir("entregar", true)
  quieto(0.5)
  local mirar = Tr.Medidas().max
  Tr.Reiniciar()
  H.Empezar()
  local seg = T.Cuadros(function() return abre end, 15, 60)
  Ru.Guias.Abrir = abrir
  cuadros(10)
  collectgarbage("restart")
  local m = Tr.Medidas()
  print(format("KPI ruta (todo marcado y sin nada leído): salió en %.2f s; pedazos de más de 8 ms: %s; el cuadro más cargado (la suma de sus pedazos), %.1f ms al mirar y %.1f ms al armar%s", seg,
    m.peor > 0 and format("sí, uno de %.1f ms", m.peor) or "ninguno", mirar, m.max,
    m.quien and (" · " .. m.quien) or ""))
  REVISA(abre, "la ruta no salió")
  -- (con holgura: prueba.py corre ocho a la vez; lo fino, en analisis171_tiempo.lua)
  REVISA(seg < 10, format("la ruta tardó %.2f s en salir", seg))
  REVISA(m.max < 60, format("un cuadro de fondo de %.0f ms al armar la ruta", m.max))
end)

PRUEBA_FIN()
