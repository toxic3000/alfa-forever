-- banco: BANCO_FUENTES=1
-- Prueba de la 1.7.8 (mejora 22): los módulos esperan con N.Despues y avisan errores con N.Error.
--
-- El error de la mazmorra (DatosPropios.lua:3646) salió como ventana roja porque corría en un
-- C_Timer.After suelto: sin anotar, sin medir y sin freno. En los módulos había 29 temporizadores
-- sueltos (Enciclopedia, Bienvenida, Bolsas, Curación, Mazmorras) y 108 `geterrorhandler()(err)` a
-- mano: cada error, otra ventana roja. N.Despues corre protegido y medido (Base/Tiempos.lua) y
-- N.Error anota y avisa una vez cada 30 s (Base/Base.lua).
--   1. el código de los módulos: ningún C_Timer suelto y como mucho TOPE_MANEJADOR llamadas a mano
--      (las que ya traen su propio freno: «avisoPin», «W.avisado», «avisoColocar»);
--   2. un oyente de las bolsas que truena 10 veces seguidas: la ventana roja del juego sale 1 vez.
PRUEBA_AREA("1.7.8 temporizadores y errores (módulos)")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local TOPE_MANEJADOR = 4

local function modulo(p)
  if p:find("^Alfa_Nucleo/") or p:find("^Alfa/") then return false end
  return p:find("^Alfa_") ~= nil
end

PASO("ningún temporizador suelto ni manejador a mano en los módulos", function()
  if not REVISA(type(FUENTES_CARGADAS) == "table", "el banco no guardó el código (falta «-- banco: BANCO_FUENTES=1»)") then return end
  local sueltos, mano = {}, {}
  for p, texto in pairs(FUENTES_CARGADAS) do
    if modulo(p) then
      local n = 0
      for crudo in (texto .. "\n"):gmatch("([^\n]*)\n") do
        n = n + 1
        local l = crudo:gsub("%-%-.*$", "")
        if l:find("C_Timer%.After%s*%(") or l:find("C_Timer%.NewTimer%s*%(") or l:find("C_Timer%.NewTicker%s*%(") then
          sueltos[#sueltos + 1] = p .. ":" .. n
        end
        if l:find("geterrorhandler%s*%(%s*%)%s*%(") or l:find("pcall%s*%(%s*geterrorhandler%s*%(%s*%)") then
          mano[#mano + 1] = p .. ":" .. n
        end
      end
    end
  end
  table.sort(sueltos) table.sort(mano)
  print(("PRUEBA: %d temporizadores sueltos, %d manejadores a mano en los módulos"):format(#sueltos, #mano))
  for _, s in ipairs(sueltos) do print("SUELTO " .. s) end
  for _, s in ipairs(mano) do print("A MANO " .. s) end
  REVISA(#sueltos == 0, #sueltos .. " C_Timer sueltos en los módulos (usa N.Despues): " .. table.concat(sueltos, ", "))
  REVISA(#mano <= TOPE_MANEJADOR, #mano .. " geterrorhandler()(err) a mano en los módulos (tope " .. TOPE_MANEJADOR .. "; usa N.Error)")
end)

PASO("un oyente que truena 10 veces da una sola ventana roja", function()
  local B = NS_OF("Alfa_Bolsas")
  if not REVISA(type(B) == "table" and type(B.Escuchar) == "function" and type(B.Avisar) == "function", "no existen las señales de las bolsas") then return end
  local veces = 0
  B.Escuchar("prueba178", function() veces = veces + 1 error("prueba 1.7.8: un oyente roto") end)
  local ventanas = 0
  local original = geterrorhandler
  geterrorhandler = function()
    local h = original()
    return function(...) ventanas = ventanas + 1 return h(...) end
  end
  for _ = 1, 10 do B.Avisar("prueba178") end
  geterrorhandler = original
  for i = #ERRORS, 1, -1 do if tostring(ERRORS[i]):find("prueba 1.7.8", 1, true) then table.remove(ERRORS, i) end end
  REVISA(veces == 10, "el oyente debía correr las 10 veces (un error no lo quita), corrió " .. veces)
  REVISA(ventanas == 1, "el mismo error dio " .. ventanas .. " ventanas rojas (una basta: N.Error las frena 30 s)")
  print("PRUEBA: ventanas rojas por 10 errores iguales: " .. ventanas)
end)

PASO("un temporizador de un módulo que truena no corta lo demás", function()
  local B = NS_OF("Alfa_Bolsas")
  if not (type(B) == "table" and type(B.Luego) == "function") then return end
  local despues = false
  B.Luego(0, function() error("prueba 1.7.8: temporizador roto") end)
  B.Luego(0, function() despues = true end)
  TIEMPO(1)
  for i = #ERRORS, 1, -1 do if tostring(ERRORS[i]):find("prueba 1.7.8", 1, true) then table.remove(ERRORS, i) end end
  REVISA(despues, "el temporizador de después no corrió")
end)

-- (revisión: Tareas.lua pasó a N.Error sin «local N»: en el juego, N es nil y el error de una tarea
-- de Rutas tronaba otra vez al avisarlo, sin llegar nunca a la ventana ni a /alfa errores)
PASO("una tarea de Rutas que truena llega a la ventana roja", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Ta = Ru and Ru.Tareas
  if not REVISA(type(Ta) == "table" and type(Ta.Lanzar) == "function", "no existe Rutas.Tareas") then return end
  local ventanas, otros = 0, {}
  local original = geterrorhandler
  geterrorhandler = function()
    local h = original()
    return function(e, ...)
      if tostring(e):find("prueba 1.7.8: tarea rota", 1, true) then ventanas = ventanas + 1 else otros[#otros + 1] = tostring(e) end
      return h(e, ...)
    end
  end
  local fin = false
  Ta.Lanzar("prueba178:rota", function() error("prueba 1.7.8: tarea rota") end, function() fin = true end)
  CUADROS_JUEGO(1)
  TIEMPO(1)
  geterrorhandler = original
  -- (el error de prueba es a propósito: sale de la cuenta antes de que el paso termine)
  for i = #ERRORS, 1, -1 do if tostring(ERRORS[i]):find("prueba 1.7.8: tarea rota", 1, true) then table.remove(ERRORS, i) end end
  REVISA(ventanas == 1, "el error de la tarea llegó " .. ventanas .. " veces a la ventana roja (debía ser 1)"
    .. (otros[1] and ("; salió otro: " .. otros[1]) or ""))
  REVISA(fin, "la tarea rota no llamó a su alTerminar")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

-- (los errores de prueba de arriba son a propósito)
for i = #ERRORS, 1, -1 do if tostring(ERRORS[i]):find("prueba 1.7.8", 1, true) then table.remove(ERRORS, i) end end
PRUEBA_FIN()
