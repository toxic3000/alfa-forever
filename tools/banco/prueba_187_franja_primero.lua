-- Prueba de la 1.8.7 (bolsas, mejora 2): la franja de «bolsas llenas» de tu ventana de bolsas dice lo primero que
-- soltar y lo que te dan por ello, sin abrir nada (antes solo decía «Quedan 2 casillas libres»).
--   1. con 2 casillas libres, la franja compacta trae «Primero: <objeto> · <precio>» y no se corta;
--   2. el mismo objeto que nombra el aviso (AlfaBolsas.LoPrimero: nada repetido);
--   3. en una ventana angosta, si no cabe entero se queda con lo de siempre (nunca texto cortado).
-- Falla con la 1.8.6 (la franja no dice «Primero»).
PRUEBA_AREA("1.8.7 franja primero")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 2 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local V = Bo.Ventana
local win

PASO("1. la franja compacta dice lo primero y su precio", function()
  TIEMPO(40)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(3)
  V.MostrarBolsas(true)
  TIEMPO(4)
  win = V.Ventana("bolsas")
  local c = win and win.Consejo
  REVISA(c and c:IsShown(), "con 2 casillas libres no sale la franja")
  if not c then return end
  local t = c.Titulo:GetText() or ""
  print("BOLSAS franja: " .. t)
  REVISA(t:find("2", 1, true), "la franja no dice cuántas casillas quedan: " .. t)
  REVISA(t:find("Primero", 1, true), "la franja no dice lo primero que soltar: " .. t)
  local g = AlfaBolsas.LoPrimero()
  REVISA(g and t:find(g.nombre, 1, true), "la franja nombra otra cosa que el aviso: " .. t .. " / " .. tostring(g and g.nombre))
  REVISA(g and t:find(N.Dinero(g.valor or 0, true), 1, true), "la franja no trae el precio")
  REVISA(c.Titulo:GetStringWidth() <= c:GetWidth(), "la franja se sale de su caja")
end)

PASO("2. si no cabe entero, queda lo de siempre", function()
  N.Set("bolsas", "columnas", 4)
  N.Set("bolsas", "tamIcono", 26)
  V.MostrarBolsas(false)
  TIEMPO(1)
  V.MostrarBolsas(true)
  TIEMPO(4)
  win = V.Ventana("bolsas")
  local c = win.Consejo
  local t = c.Titulo:GetText() or ""
  REVISA(c:IsShown() and t ~= "", "la franja no salió")
  -- (con 4 columnas de 26 la ventana es angosta: entero o solo «Quedan N», pero jamás un «Primero» cortado)
  if t:find("Primero", 1, true) then
    REVISA(c.Titulo:GetStringWidth() <= c:GetWidth() - 10, "el «Primero» se corta o se sale: " .. t)
  else
    REVISA(t:find("casillas", 1, true) or t:find("casilla", 1, true), "sin «Primero» tampoco dice las casillas: " .. t)
  end
  print("BOLSAS franja angosta: " .. t)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
