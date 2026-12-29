-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (punto 8): sin saltitos en la Enciclopedia.
--
-- En la partida de Toxic el trozo de fondo más largo fue de 19,2 ms y salió como «Base.lua:169», sin decir de qué
-- tarea: era lo que corre al terminar una (pintar la lista, rehacer la ficha), que no se medía e iba encima del último
-- paso. Aquí, con un reloj de mentira (cada cosa cuesta lo que la prueba dice; no depende de la PC):
--   1. el final de una tarea se mide y dice su nombre, y no va encima de un paso que ya gastó lo suyo,
--   2. si son varios los que esperaban, se reparten,
--   3. repasar los nombres que ya se saben tiene tope por cuadro (el de la ficha que abrías pasaba de 30 ms en una PC lenta),
--   4. la ficha de una zona (su botín, sus misiones, sus servicios) se arma por partes al llegar cada cosa.
-- Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 enciclopedia, finales")
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (sin la pila, N.Respiro no para)
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local E = NS_OF("Alfa_Enciclopedia")
local N = AlfaNucleo
local gasto = 0
debugprofilestop = function() return gasto end
local cuadro, largo, peor = 0, 0, 0
local function unCuadro()
  local a = gasto
  cuadro = cuadro + 1
  CUADRO_JUEGO(1 / 60)
  largo = gasto - a
  if largo > peor then peor = largo end
end
local causas = {}
local causa = N.Medidas.Causa
N.Medidas.Causa = function(que, ms) causas[#causas + 1] = { tostring(que), ms } return causa(que, ms) end
local function dijo(txt) for _, c in ipairs(causas) do if c[1]:find(txt, 1, true) then return c[2] end end end

PASO("el final va en su propio cuadro, medido y con su nombre", function()
  local pasoEn, finEn
  N.Tarea.Reiniciar()
  E.Tarea("prueba200:una", function() pasoEn = cuadro gasto = gasto + 4 return true end,
    function() finEn = cuadro gasto = gasto + 20 end)
  for _ = 1, 10 do unCuadro() end
  if not REVISA(finEn, "el final no corrió") then return end
  REVISA(finEn > pasoEn, "el final corrió encima del último paso, en el mismo cuadro")
  REVISA((dijo("prueba200:una (fin)") or 0) >= 20, "un final de 20 ms no dice de qué tarea es")
  REVISA(N.Tarea.Medidas().peor >= 20, "un final de 20 ms no cuenta como trabajo de fondo: " .. N.Tarea.Medidas().peor)
  REVISA(not E.Corriendo("prueba200:una"), "la tarea sigue corriendo")
  E.Tarea("prueba200:ligera", function() pasoEn = cuadro return true end, function() finEn = cuadro gasto = gasto + 20 end)
  for _ = 1, 10 do unCuadro() end
  REVISA(finEn == pasoEn and (dijo("prueba200:ligera (fin)") or 0) >= 20, "el de una tarea ligera va en su cuadro, pero sin nombre")
end)

PASO("los que esperaban se reparten, en orden", function()
  local orden, en = {}, {}
  local function espera(k) return function() orden[#orden + 1] = k en[k] = cuadro gasto = gasto + 5 end end
  E.Tarea("prueba200:varios", function() return true end, espera(1))
  E.Tarea("prueba200:varios", nil, espera(2))
  E.Tarea("prueba200:varios", nil, function()
    espera(3)()
    if E.Luego then E.Luego(espera(4)) else espera(4)() end
  end)
  peor = 0
  for _ = 1, 12 do unCuadro() end
  REVISA(table.concat(orden, " ") == "1 2 3 4", "corrieron: " .. table.concat(orden, " "))
  REVISA(en[1] and en[4] and en[1] < en[2] and en[2] < en[3] and en[3] < en[4], "dos de 5 ms cayeron en el mismo cuadro")
  REVISA(peor <= 8, "el cuadro más largo fue de " .. peor .. " ms")
end)

PASO("un final que falla no detiene la cola", function()
  local bien, si = false, nil
  E.Tarea("prueba200:mala", function() return true end, function(ok) si = ok end)
  E.Tarea("prueba200:otra", function() return true end, function() bien = true end)
  for _ = 1, 12 do unCuadro() end
  REVISA(bien and si == true, "la cola se quedó parada")
end)

PASO("la ficha de una zona se arma por partes", function()
  E.V.Abrir({ kind = "zone", id = 1429 })
  -- (cada renglón cuesta 1 ms: pedir su nombre)
  local nombre, n = E.Nombre, 0
  E.Nombre = function(...) gasto = gasto + 1 n = n + 1 return nombre(...) end
  peor = 0
  local listo
  local donde
  for _ = 1, 1500 do
    local antes = peor
    unCuadro()
    if peor > antes then donde = cuadro end
    local f = E.V.est.ficha
    listo = f and f.kind == "zone" and E.Indices.Listo("misiones") and E.Indices.ServiciosListos() and E.BotinZona.Listo(1429)
      and not (f.nota or ""):find("Preparando", 1, true)
    if listo then break end
  end
  for _ = 1, 40 do unCuadro() end
  E.Nombre = nombre
  local f = E.V.est.ficha
  local filas, tiene = 0, {}
  for _, s in ipairs(f and f.secciones or {}) do filas = filas + #s.filas tiene[s.clave] = #s.filas end
  print(("MEDIDA zona: %d renglones en %d secciones, %d nombres; el cuadro más largo, %d ms (cada nombre 1 ms)"):format(filas, #(f and f.secciones or {}), n, peor))
  if not REVISA(listo, "la ficha de la zona no se completó") then return end
  REVISA(filas > 60 and tiene.misiones and tiene.enemigos and tiene.caeAqui, "a la ficha le faltan partes")
  -- (la lista de al lado pinta hasta 26 renglones de una y la ficha suma su parte del cuadro; entera tiene más de 200)
  REVISA(peor <= 45, "un cuadro armó " .. peor .. " renglones de la ficha")
end)

PASO("repasar los nombres que ya están no se lleva un cuadro entero", function()
  -- (cada fila que se mira cuesta 0,01 ms; todas llegaron por otro lado: el juego ya las sabía)
  E.V.Abrir({ kind = "objeto", id = 159 })
  for _ = 1, 3000 do unCuadro() if E.Cat.Listo("objeto") and next(E.tareas) == nil then break end end
  local c = E.Cat.Col("objeto")
  if not REVISA(c and c.n > 5000, "no se armó el catálogo") then return end
  for i = 1, c.n do c.nom[i] = "" end
  E.Nombres.Empezar("objeto")
  for i = 1, c.n do c.nom[i] = "Pieza " .. i end
  local kind, miradas = E.Cat.Kind, 0
  E.Cat.Kind = function(...) gasto = gasto + 0.01 miradas = miradas + 1 return kind(...) end
  peor = 0
  for _ = 1, 900 do unCuadro() if miradas >= c.n then break end end
  for _ = 1, 60 do unCuadro() end
  E.Cat.Kind = kind
  print(("MEDIDA nombres: %d filas miradas de %d; el cuadro más largo, %.1f ms"):format(miradas, c.n, peor))
  REVISA(miradas >= c.n, "no terminó de repasarlas: " .. miradas .. " de " .. c.n)
  REVISA(peor <= 12, ("un cuadro se llevó %.1f ms en filas que ya tenían nombre"):format(peor))
end)

PASO("pedir los orígenes dos veces mientras se arma el catálogo", function()
  local si, no = 0, 0
  E.Cat.Soltar(true)
  local function fn(ok) if ok then si = si + 1 else no = no + 1 end end
  E.Origen.Preparar(fn)
  E.Origen.Preparar(fn)
  for _ = 1, 4000 do unCuadro() if si + no >= 2 then break end end
  REVISA(si == 2, si .. " de los dos que esperaban recibieron los orígenes (" .. no .. " con fallo)")
end)

PASO("el ratón sigue siendo del jugador", function() E.V.Cerrar() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
