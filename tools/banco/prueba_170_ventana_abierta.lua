-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0: la ventana que abres mientras Alfa piensa tu ruta no se cierra al empezarla.
--
-- Salió en la batería, con la computadora cargada: tocas «Empezar», abres la ficha de una criatura, y al acabar de
-- pensar (un segundo después) Alfa cerraba «las ventanas que tapan», también la que acababas de abrir. Las que ya
-- estaban abiertas al tocar sí se cierran: es lo que deja ver el camino.
PRUEBA_AREA("1.7.0 ventana abierta")
dofile("tools/banco/ruta170.lua")
R170.Poner({ { 691, true }, 642, 681, 663 })
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local H, E = AlfaRuta.Hacer, AlfaEnciclopedia
AlfaDatos.Cargar()
E.Abrir("pnj", 113) TIEMPO(1) E.Cerrar() -- (ya cargada, como a media tarde)

local function empezar()
  H.Terminar(true) H.Olvidar()
  T.Ir(1417, 0.506, 0.450) T.Diario()
  H.Elegir("entregar", true) H.Elegir("cerca", true)
  H.Empezar()
end

PASO("la que abres mientras piensa se queda", function()
  empezar()
  if not REVISA(Ru.Tareas.Alguna(), "la prueba necesita que siga pensando") then return end
  NOW = NOW + 0.5
  E.Abrir("pnj", 113)
  T.Correr() TIEMPO(1)
  REVISA(H.Ruta(), "la ruta no empezó")
  REVISA(E.Visible(), "abriste la Enciclopedia mientras pensaba y te la cerró")
end)

PASO("la que ya estaba abierta al tocar se cierra", function()
  E.Abrir("pnj", 113) TIEMPO(1)
  empezar()
  NOW = NOW + 0.5
  T.Correr() TIEMPO(1)
  REVISA(H.Ruta(), "la ruta no empezó")
  REVISA(not E.Visible(), "la ventana de antes sigue tapando el camino")
end)

PASO("la ventana de Alfa, igual: la de antes se cierra, la que abres mientras piensa se queda", function()
  local function abierta() local v = N.Ventana and N.Ventana.frame return v and v:IsShown() and true or false end
  N.Abrir("rutas") TIEMPO(1)
  if not REVISA(abierta(), "la prueba no ve la ventana de Alfa") then return end
  empezar()
  NOW = NOW + 0.5
  T.Correr() TIEMPO(1)
  REVISA(not abierta(), "la ventana de Alfa sigue tapando el camino")
  empezar()
  NOW = NOW + 0.5
  N.Abrir("rutas")
  T.Correr() TIEMPO(1)
  REVISA(H.Ruta() and abierta(), "abriste Alfa mientras pensaba y te la cerro")
  N.CerrarVentana()
end)

PASO("sin nada que pensar (un «Llévame»), se cierran todas", function()
  E.Abrir("pnj", 113)
  Ru.Empezar() TIEMPO(1)
  REVISA(not E.Visible(), "«Llévame» no cerró la ventana")
end)
PRUEBA_FIN()
