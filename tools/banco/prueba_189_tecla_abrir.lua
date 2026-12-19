-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.9 (mejora 1): una tecla para abrir Alfa, ofrecida una sola vez.
--
-- En 7 días de juego Alfa se abrió 21 veces y las 21 fue desde el minimapa: ninguna tecla para «Abrir la ventana de
-- Alfa» (ALFA_OPTIONS). Ahora, a la 5.ª vez que la abres sin tecla, sale UN aviso con una tecla libre («Usar esa» la
-- pone, «Otra» abre Tus atajos esperándola). Una vez por cuenta, nunca en la pelea, nunca si ya tienes tecla.
-- KPI: aperturas con tecla ofrecida 0 -> 1 (la quinta); avisos repetidos 0.
PRUEBA_AREA("1.8.9 tecla para abrir Alfa")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local K = N.Kit
local Co, Bv = NS_OF("Alfa_Comodidades"), NS_OF("Alfa_Bienvenida")
local Tc = Bv and Bv.Teclas

local teclas = { F = "JUMP" }
GetBindingKey = function(a) for k, v in pairs(teclas) do if v == a then return k end end return nil end
GetBindingAction = function(k) return teclas[k] or "" end
SetBinding = function(k, a) teclas[k] = a return true end
SaveBindings = function() end
BINDING_NAME_JUMP = "Saltar"

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" and o.id == "bienvenida.teclaAbrir" then avisos[#avisos + 1] = o end
  return avisoAntes(o)
end
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function abrirAlfa() N.Emitir("SHOW_OPTIONS") RUN_TIMERS(1) TIEMPO(3) RUN_TIMERS(1) end
local function aperturas(n)
  local d = N.Datos("nucleo")
  d.uso = type(d.uso) == "table" and d.uso or {}
  d.uso.aperturas = n
end
local function accion(o, texto)
  for _, a in ipairs(o and o.acciones or {}) do if a.texto == texto then return a end end
  return nil
end

PASO("1. Con pocas aperturas no se ofrece nada", function()
  REVISA(Tc and Tc.OfertaAbrir, "no existe Teclas.OfertaAbrir")
  aperturas(2)
  abrirAlfa()
  REVISA(#avisos == 0, "ofreció la tecla a la 2.ª vez (" .. #avisos .. " avisos)")
end)

PASO("2. En la pelea, tampoco", function()
  aperturas(5)
  candado = true
  abrirAlfa()
  REVISA(#avisos == 0, "ofreció la tecla en plena pelea")
  candado = false
end)

PASO("3. A la 5.ª vez sin tecla: un aviso con una tecla libre y dos salidas", function()
  abrirAlfa()
  REVISA(#avisos == 1, "a la 5.ª vez sin tecla no salió el aviso (" .. #avisos .. ")")
  local o = avisos[1]
  REVISA(accion(o, "Usar esa") and accion(o, "Otra"), "el aviso no trae «Usar esa» y «Otra»")
  for _, x in ipairs({ o and o.titulo, o and o.texto }) do REVISA(N.Letras == nil or N.Letras(x) <= 200, "un texto pasa de 200 letras") end
  REVISA(o.texto:find("SHIFT") == nil and o.texto:find("Mayús", 1, true) ~= nil or o.texto:find("Shift", 1, true) ~= nil
    or o.texto:find("Mayús", 1, true) ~= nil, "el texto no dice qué tecla ofrece: " .. tostring(o.texto))
end)

PASO("4. «Usar esa» la pone; una sola vez por cuenta", function()
  local a = accion(avisos[1], "Usar esa")
  if not a then return REVISA(false, "falta «Usar esa»") end
  a.alClic() RUN_TIMERS(1)
  local k = GetBindingKey("ALFA_OPTIONS")
  REVISA(k ~= nil and k ~= "", "«Usar esa» no puso la tecla a ALFA_OPTIONS")
  abrirAlfa() abrirAlfa()
  REVISA(#avisos == 1, "el aviso volvió a salir (" .. #avisos .. " veces)")
end)

PASO("5. «Otra» abre Tus atajos esperando la tecla", function()
  local a = accion(avisos[1], "Otra")
  if not (a and Tc) then return REVISA(false, "falta «Otra»") end
  a.alClic() RUN_TIMERS(1)
  REVISA(Tc.Visible(), "«Otra» no abrió Tus atajos")
  local at = Tc.Atajo and Tc.Atajo("ALFA_OPTIONS")
  REVISA(at and at.alfaEsperando, "la fila de «Abrir la ventana de Alfa» no quedó esperando la tecla")
  rawget(_G, "AlfaTeclas"):Hide()
end)

PASO("6. Quien ya tiene tecla nunca la recibe", function()
  N.Datos("bienvenida").teclaAbrirOfrecida = nil
  teclas.F = nil teclas["SHIFT-E"] = "ALFA_OPTIONS"
  abrirAlfa()
  REVISA(#avisos == 1, "le ofreció tecla a quien ya tenía una")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
