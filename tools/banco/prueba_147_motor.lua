-- Prueba de la 1.4.7: los archivos de Alfa dentro del motor (paquete F).
--
--   O24  el aviso de barcos (Nav/Alerts.lua) y la tarjeta de raros
--        (Rares/Toast.lua) mueven su línea y su huella solo cuando cambia el
--        píxel: antes, en cada cuadro, aunque se vieran igual.
--   C49  la flecha (Nav/Arrow.lua): la velocidad con que te acercas queda
--        entre -40 y 40 yd/s y empieza de nuevo tras un salto (la piedra, un
--        portal, al bajar del grifo, una pantalla de carga): antes un salto
--        daba un estimado absurdo («2 s» o «3 h»).
--   U27  el menú de Alfa trae «30 min de calma» y, con la calma puesta,
--        «Quitar la calma».
-- Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.4.7 motor")
PRUEBA_ENTRAR()
local ns = NS_OF("Alfa")
local N = AlfaNucleo

-- Las tarjetas de antes (no el anuncio animado), para medir su línea.
Alfa.Set("bienvenida.anuncios", false)

-- Cuántas veces se mueve la huella de `f` en `n` cuadros de `dt` segundos.
local function movidas(f, n, dt)
  local paw = f.Paw
  local cuenta = 0
  local orig = paw.SetPoint
  paw.SetPoint = function(self, ...) cuenta = cuenta + 1 return orig(self, ...) end
  for _ = 1, n do
    NOW = (NOW or 0) + dt
    FIRE(f, "OnUpdate", dt)
  end
  paw.SetPoint = nil
  if rawget(paw, "SetPoint") then rawset(paw, "SetPoint", nil) end
  return cuenta
end

PASO("O24: el aviso del barco no se repinta si no cambia el píxel", function()
  local Al = ns.Nav and ns.Nav.alerts
  REVISA(Al and Al.ShowNotice, "no está el aviso de barcos")
  if not (Al and Al.ShowNotice) then return end
  Al.ShowNotice("Barco a Menethil", "Sale pronto", 60)
  local f = Al.banner
  REVISA(f and f:IsShown(), "el aviso no salió")
  if not (f and f.Paw) then return end
  -- 100 cuadros de 0,2 ms: en 60 s de cuenta, la línea no llega a moverse un píxel.
  local n = movidas(f, 100, 0.0002)
  REVISA(n <= 2, "la huella del aviso se movió " .. n .. " veces en 100 cuadros sin cambiar de píxel")
  -- Y sigue bajando cuando el tiempo de veras pasa.
  local m = movidas(f, 20, 1)
  REVISA(m >= 10, "la huella del aviso ya no avanza con el tiempo (" .. m .. " en 20 s)")
  f:Hide()
end)

PASO("O24: la tarjeta de raros tampoco", function()
  local Tt = ns.Rares and ns.Rares.Toast
  REVISA(Tt and Tt.Show, "no está la tarjeta de raros")
  if not (Tt and Tt.Show) then return end
  Tt.Show({ kind = "rare", id = 61, name = "Thuros Dedosligeros", level = 29, zone = "Bosque de Elwynn",
    map = 1429, x = 0.5, y = 0.5, yards = 85 })
  local f = rawget(_G, "AlfaRareToast")
  REVISA(f and f:IsShown(), "la tarjeta no salió")
  if not (f and f.Paw) then return end
  local n = movidas(f, 100, 0.0002)
  REVISA(n <= 2, "la huella de la tarjeta se movió " .. n .. " veces en 100 cuadros sin cambiar de píxel")
  local m = movidas(f, 10, 1)
  REVISA(m >= 5, "la huella de la tarjeta ya no avanza con el tiempo (" .. m .. " en 10 s)")
  if Tt.Hide then Tt.Hide() end
end)

PASO("C49: la velocidad de cierre, acotada y desde cero tras un salto", function()
  local Arrow = ns.Nav and ns.Nav.arrow
  local nueva = Arrow and Arrow.NuevaVelocidad
  REVISA(type(nueva) == "function", "la flecha no acota su velocidad de cierre (Arrow.NuevaVelocidad)")
  if type(nueva) ~= "function" then return end
  -- Caminas 4 s a 7 yd/s hacia la meta.
  local v, dist = 0, 1000
  for _ = 1, 80 do
    v = nueva(v, dist, dist - 0.35, 0.05)
    dist = dist - 0.35
  end
  REVISA(v > 5 and v < 8, "a pie (7 yd/s) la velocidad de cierre sale " .. v)
  -- La piedra: de golpe 900 yd más cerca.
  local w, salto = nueva(v, dist, 40, 0.05)
  REVISA(salto == true and w == 0, "tras la piedra la velocidad no empieza de nuevo (" .. tostring(w) .. ")")
  -- Un portal que te deja más lejos.
  local w2, salto2 = nueva(v, 40, 3000, 0.05)
  REVISA(salto2 == true and w2 == 0, "tras un portal la velocidad no empieza de nuevo (" .. tostring(w2) .. ")")
  -- Una pantalla de carga: un paso de 20 s no cuenta.
  local w3, salto3 = nueva(v, 1000, 900, 20)
  REVISA(salto3 == true and w3 == 0, "tras una pantalla de carga la velocidad no empieza de nuevo")
  -- Muestras ruidosas (100 yd/s, sin llegar a ser salto): nunca más de 40.
  local r = 0
  for _ = 1, 60 do r = nueva(r, 500, 495, 0.05) end
  REVISA(r <= 40 + 1e-9, "la velocidad de cierre pasa de 40 yd/s: " .. r)
  local s = 0
  for _ = 1, 60 do s = nueva(s, 495, 500, 0.05) end
  REVISA(s >= -40 - 1e-9, "la velocidad de alejarse pasa de -40 yd/s: " .. s)
  -- Sin muestra anterior no cambia nada (la primera de una meta).
  REVISA(nueva(3, nil, 100, 0.05) == 3, "sin distancia anterior cambió la velocidad")
  -- Al entrar al mundo (pantalla de carga) o al bajar del grifo: desde cero.
  if Arrow.VelocidadCierre then
    FIRE_EVENT("PLAYER_CONTROL_GAINED")
    local c, ultima = Arrow.VelocidadCierre()
    REVISA(c == 0 and ultima == nil, "al bajar del grifo la velocidad de cierre no empezó de nuevo")
  else
    REVISA(false, "falta Arrow.VelocidadCierre (para el banco)")
  end
end)

-- Busca en el menú de Alfa una fila por su texto.
local function enMenu(texto)
  local O = ns.UI and ns.UI.Options
  if not (O and O.MenuItems) then return nil end
  for _, it in ipairs(O.MenuItems(UIParent)) do
    if type(it) == "table" and it.text == texto then return it end
  end
end

PASO("U27: la calma desde el menú de Alfa", function()
  REVISA(type(N.Calma) == "function" and type(N.EnCalma) == "function", "no está la calma del núcleo")
  if type(N.Calma) ~= "function" then return end
  N.Calma("no")
  REVISA(not N.EnCalma(), "la calma ya estaba puesta")
  local poner = enMenu("30 min de calma")
  REVISA(poner and poner.onClick, "el menú de Alfa no trae «30 min de calma»")
  REVISA(not enMenu("Quitar la calma"), "sin calma, el menú ya ofrece «Quitar la calma»")
  if not (poner and poner.onClick) then return end
  poner.onClick()
  local en, modo = N.EnCalma()
  REVISA(en and modo == "tiempo", "«30 min de calma» no puso la calma (" .. tostring(modo) .. ")")
  local falta = (N.CalmaHasta and N.CalmaHasta() or 0) - ((GetServerTime and GetServerTime()) or time())
  REVISA(falta > 25 * 60 and falta <= 30 * 60 + 1, "la calma no es de 30 min (faltan " .. falta .. " s)")
  local quitar = enMenu("Quitar la calma")
  REVISA(quitar and quitar.onClick, "con la calma puesta el menú no trae «Quitar la calma»")
  REVISA(not enMenu("30 min de calma"), "con la calma puesta el menú sigue ofreciendo «30 min de calma»")
  if quitar and quitar.onClick then quitar.onClick() end
  REVISA(not N.EnCalma(), "«Quitar la calma» no la quitó")
  REVISA(enMenu("30 min de calma") ~= nil, "tras quitarla, el menú no vuelve a ofrecer «30 min de calma»")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
