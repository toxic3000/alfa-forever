-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejoras 27, 28 y 32): el recuadro que cerraste y la cuenta bajo la flecha.
--
-- 27. Toxic cerró el recuadro con la × 8 veces y lo abrió a mano 1: cada misión que elegía (18 clics) se lo volvía a
--     abrir. Ahora, si lo cerraste tú, elegir una misión (su renglón, «La misión más cerca») solo cambia la flecha; la
--     primera vez, una línea: «Sigo con la flecha», con cómo volver a verlo.
-- 28. Con el recuadro cerrado (y la lista del juego escondida) no veía «7/10» en ningún lado: el renglón de cuenta de la
--     flecha (el de las misiones con tiempo) dice lo que falta de su meta, o «Lista: entrégala».
-- 32. Pasar el ratón por el recuadro lo repintaba entero al entrar y otra vez al salir, solo para mostrar el pie.
PRUEBA_AREA("1.7.9 el recuadro cerrado y la cuenta bajo la flecha")
dofile("tools/banco/ruta170.lua")
local T = R170
T.metas[303] = { { "Enano Hierro Negro", 3, 15 }, { "Demoledor Hierro Negro", 5, 5 } }
AlfaDB = { settings = { ui = { shown = false } } } -- entra con el recuadro cerrado, como Toxic
local N = T.Entrar()
local K = N.Kit
local Ru = T.Ru
local Rs, Se = Ru.Rastreador, Ru.Seguida
local V = N.Viaje
local Ar = V.Flecha()

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" then avisos[#avisos + 1] = o end
  return avisoAntes(o)
end
local function avisosCon(prefijo)
  local n, ultimo = 0, nil
  for _, o in ipairs(avisos) do
    if type(o.titulo) == "string" and o.titulo:sub(1, #prefijo) == prefijo then n, ultimo = n + 1, o end
  end
  return n, ultimo
end
local function cerrado() return N.Ajuste("ui.shown") == false and not Rs.Visible() end
local function cuenta() Ar.SyncTimer() return Ar.TextoCuenta and Ar.TextoCuenta() or nil end
local function limpio(s) return tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "") end

---------------------------------------------------------------------------
PASO("27. Con el recuadro cerrado por ti, elegir una misión solo cambia la flecha", function()
  REVISA(cerrado(), "la escena no empieza con el recuadro cerrado")
  local ok = AlfaRuta.LlevameMision(303) RUN_TIMERS(3)
  REVISA(ok and Se.Actual() == 303, "no se pudo seguir la misión: " .. tostring(Se.Actual()))
  REVISA(cerrado(), "elegir una misión te volvió a abrir el recuadro que cerraste")
  REVISA(V.DestinoActual() ~= nil, "la flecha no va a la misión")
  local n, o = avisosCon("Sigo con la flecha")
  REVISA(n == 1, "la primera vez no dijo «Sigo con la flecha» (" .. n .. ")")
  local tiene = false
  for _, a in ipairs(o and o.acciones or (o and o.accion and { o.accion }) or {}) do if a.texto == "Abrir el recuadro" then tiene = true end end
  REVISA(tiene, "la línea no trae cómo volver a verlo")
  REVISA(N.Letras == nil or (N.Letras(o and o.texto or "") <= 200), "el texto pasa de 200 letras")
end)

PASO("27. Otra vez (y con «La misión más cerca»): sigue cerrado y la línea no se repite", function()
  AlfaRuta.LlevameMision(691) RUN_TIMERS(3)
  REVISA(Se.Actual() == 691 and cerrado(), "la segunda misión elegida abrió el recuadro")
  AlfaRuta.MisionMasCerca() RUN_TIMERS(3)
  REVISA(cerrado(), "«La misión más cerca» abrió el recuadro")
  REVISA((avisosCon("Sigo con la flecha")) == 1, "«Sigo con la flecha» salió más de una vez")
end)

---------------------------------------------------------------------------
PASO("28. Recuadro cerrado: bajo la flecha, lo que falta de la meta", function()
  AlfaRuta.LlevameMision(303) RUN_TIMERS(3)
  local t = limpio(cuenta())
  print("PRUEBA: cuenta bajo la flecha: " .. t)
  REVISA(t:find("3/15", 1, true), "bajo la flecha no dice cuánto llevas (3/15): «" .. t .. "»")
  REVISA(t:find("Enano", 1, true), "la cuenta no dice de qué es: «" .. t .. "»")
  T.Terminar(303) RUN_TIMERS(3)
  t = limpio(cuenta())
  REVISA(t == "Lista: entrégala", "lista para entregar, la flecha no lo dice: «" .. t .. "»")
end)

PASO("28. Con el recuadro abierto, ese renglón calla (el recuadro ya lo dice)", function()
  Rs.Mostrar() RUN_TIMERS(3)
  REVISA(cuenta() == nil, "con el recuadro abierto la flecha repite la cuenta: " .. tostring(cuenta()))
  Rs.Ocultar() RUN_TIMERS(2)
  REVISA(cuenta() ~= nil, "al cerrarlo, la cuenta no vuelve")
  Rs.Mostrar() RUN_TIMERS(3)
end)

---------------------------------------------------------------------------
PASO("32. Pasar el ratón por el recuadro no lo repinta entero", function()
  Se.Dejar() RUN_TIMERS(3)
  REVISA(Rs.Visible(), "la escena no tiene el recuadro a la vista")
  REVISA(N.Ajuste("ui.compact") == true, "la escena no está en la vista compacta")
  Rs.Pintar() RUN_TIMERS(2)
  local enteras = 0
  local pintarAntes = Rs.Pintar
  CON(Rs, { Pintar = function(...) enteras = enteras + 1 return pintarAntes(...) end }, function()
    Rs.Encima(true) RUN_TIMERS(1)
    local pie = Rs.Piezas().detalle:IsShown()
    local alto = T.Recuadro():GetHeight()
    Rs.Encima(false) RUN_TIMERS(1)
    REVISA(pie, "con el ratón encima no salió el pie (Ver detalle)")
    REVISA(not Rs.Piezas().detalle:IsShown(), "al irse el ratón el pie sigue")
    REVISA(enteras == 0, "el ratón repintó el recuadro entero " .. enteras .. " veces (debían ser 0)")
    -- Lo que dejó el ratón es lo mismo que una pintada entera con el ratón encima.
    Rs.Encima(true) RUN_TIMERS(1)
    local altoCola = T.Recuadro():GetHeight()
    pintarAntes()
    REVISA(math.abs(T.Recuadro():GetHeight() - altoCola) < 0.5 and math.abs(altoCola - alto) < 0.5,
      "con el ratón encima, la pintada parcial y la entera no miden lo mismo: " .. altoCola .. " / " .. T.Recuadro():GetHeight())
    Rs.Encima(false) RUN_TIMERS(1)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
