-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (errores, mejora 8): «Entregar lo listo» no cierra la ventana antes de saber si hay ruta.
--
-- Rutas/Pagina.lua cerraba la ventana en cuanto la tarea de armar la ruta empezaba; si la ruta no se armaba, la
-- explicación llegaba sola después y Toxic volvía a tocar el botón (3 veces). Ahora la ventana se cierra cuando la
-- ruta ya quedó puesta; mientras, el botón dice «Armando tu ruta…» y otro clic no hace nada.
PRUEBA_AREA("1.7.9 errores: entregar lo listo espera la ruta")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
T.Correr()

-- El botón de la página con ese texto (visible, el texto suyo y no de un hijo), y su clic.
local function textosDe(f, out)
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsVisible() then local t = r:GetText() if type(t) == "string" then out[#out + 1] = t end end
  end
  return out
end
local function boton(texto)
  for _, f in ipairs(ALL_FRAMES()) do
    local s = rawget(f, "_scripts")
    if s and s.OnClick and f:IsVisible() then
      for _, t in ipairs(textosDe(f, {})) do if t == texto then return f end end
    end
  end
end
local function clic(f) local s = f._scripts if s.OnClick then FIRE(f, "OnClick", "LeftButton") else FIRE(f, "OnMouseUp", "LeftButton") end end
local function abierta() local v = N.Ventana and N.Ventana.frame return v and v:IsShown() and true or false end

local H = AlfaRuta.Hacer
local llamadas, alListo, empezo = 0, nil, 0
local entregarReal, empezarReal = H.Entregar, Ru.Empezar
H.Entregar = function(cb) llamadas = llamadas + 1 alListo = cb return true end -- (la ruta tarda en armarse)
Ru.Empezar = function(...) empezo = empezo + 1 return empezarReal(...) end

PASO("tocas «Entregar lo listo»: la ventana sigue abierta mientras se arma", function()
  N.Abrir("rutas") TIEMPO(1)
  if not REVISA(abierta(), "la prueba no ve la ventana de Alfa") then return end
  local b = boton("Entregar lo listo")
  if not REVISA(b, "no encuentro «Entregar lo listo» en Mis misiones") then return end
  clic(b) TIEMPO(1)
  REVISA(llamadas == 1, "el clic no pidió la ruta")
  REVISA(empezo == 0 and abierta(), "la ventana se cerró antes de que la ruta quedara armada")
  REVISA(boton("Armando tu ruta…"), "el botón no dice que la está armando")
  -- otro clic mientras se arma: nada
  local b2 = boton("Armando tu ruta…") or b
  clic(b2) TIEMPO(1)
  REVISA(llamadas == 1, "otro clic mientras se armaba pidió la ruta otra vez")
end)

PASO("si la ruta no se arma, la ventana se queda y el botón vuelve", function()
  if not alListo then return end
  alListo(false, "No pude armar tu ruta. Prueba otra vez.") TIEMPO(1)
  REVISA(empezo == 0 and abierta(), "sin ruta, la ventana se cerró")
  REVISA(boton("Entregar lo listo"), "sin ruta, el botón no vuelve a decir «Entregar lo listo»")
end)

PASO("con la ruta armada, ahora sí se cierra", function()
  local b = boton("Entregar lo listo")
  if not REVISA(b, "no está el botón") then return end
  clic(b) TIEMPO(1)
  REVISA(llamadas == 2, "el segundo intento no pidió la ruta")
  if alListo then alListo(true) end
  TIEMPO(1)
  REVISA(empezo == 1, "con la ruta armada no empezó (la ventana no se cerró)")
end)

-- Revisión: con peligro en el camino, Hacer.lua avisa primero «espera» (alListo(false, nil, true): sale «Ojo antes
-- de salir», aún no hay ruta) y luego alListo(true) si eliges «Ir de todos modos», si el aviso se cierra solo o si
-- «Buscar otra» la arma. Antes el primer aviso soltaba el pedido y el segundo se tiraba: la ventana no se cerraba.
for _, caso in ipairs({ "Ir de todos modos", "Buscar otra" }) do
  PASO("con «Ojo antes de salir» y «" .. caso .. "», la ventana se cierra al quedar la ruta", function()
    N.Abrir("rutas") TIEMPO(1)
    local b = boton("Entregar lo listo")
    if not REVISA(b, "no está el botón") then return end
    local antes, pedidas = empezo, llamadas
    clic(b) TIEMPO(1)
    REVISA(llamadas == pedidas + 1, "el clic no pidió la ruta")
    if not alListo then return end
    alListo(false, nil, true) TIEMPO(1) -- (sale el aviso de peligro)
    REVISA(empezo == antes and abierta(), "con el aviso de peligro la ventana se cerró sin ruta")
    REVISA(boton("Entregar lo listo"), "con el aviso de peligro el botón no vuelve a «Entregar lo listo»")
    alListo(true) TIEMPO(1) -- (eliges, o el aviso se cierra solo: la ruta queda puesta)
    REVISA(empezo == antes + 1, "con la ruta puesta tras el aviso de peligro, la ventana no se cerró (" .. caso .. ")")
  end)
end

PASO("con el aviso de peligro, otro clic manda el nuevo pedido", function()
  N.Abrir("rutas") TIEMPO(1)
  local b = boton("Entregar lo listo")
  if not REVISA(b, "no está el botón") then return end
  local antes = empezo
  clic(b) TIEMPO(1)
  local viejo = alListo
  viejo(false, nil, true) TIEMPO(1)
  b = boton("Entregar lo listo")
  if not REVISA(b, "no está el botón tras el aviso") then return end
  clic(b) TIEMPO(1)
  REVISA(alListo ~= viejo, "el segundo clic no pidió la ruta otra vez")
  viejo(true) TIEMPO(1) -- (el pedido viejo ya no manda)
  REVISA(empezo == antes, "un pedido viejo cerró la ventana")
  alListo(true) TIEMPO(1)
  REVISA(empezo == antes + 1, "el pedido nuevo no cerró la ventana")
end)

H.Entregar, Ru.Empezar = entregarReal, empezarReal
N.CerrarVentana()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
