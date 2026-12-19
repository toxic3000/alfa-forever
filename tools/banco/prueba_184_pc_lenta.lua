-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- 1.8.4 (momentos, a): «PC lenta». Todo cuesta el doble (tools/banco/lento.lua: reloj x2 con el costo de cada marco, textura,
-- texto y llamada al juego) y se recorre una sesión: entrar, abrir bolsas, pelear, subir de nivel, el banco, el comerciante,
-- una pantalla de carga. Ningún cuadro puede pasar del tope de su momento. El tope general es 25 ms x el factor de la PC;
-- lo que hoy lo pasa se anota con su razón y su número (el que se mide más un margen) para bajarlo después.
--   BANCO_LENTO=3 prueba una PC aún más lenta.
PRUEBA_AREA("1.8.4 una sesión en una PC lenta")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
local F = LENTO.factor / 2 -- los topes de abajo son para x2
local function tope(ms) return ms * F end
LENTO.Reiniciar()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options

local function momento(nombre, tp, fn)
  PASO(nombre, function()
    LENTO.Reiniciar() LENTO.Etiquetar(nombre)
    fn()
    CUADROS_JUEGO(3, 60)
    LENTO.Revisar(nombre, 0, tope(tp))
  end)
end

-- (entrar: lo que carga la sesión entera y la primera vez de los datos; hoy 95 ms)
PASO("entrar", function()
  local peor, q = LENTO.Peor(0)
  print(string.format("entrar: %.0f ms (%s)", peor, q))
  REVISA(peor <= tope(110), string.format("entrar: un cuadro costó %.0f ms (tope %d): %s", peor, tope(110), q))
end)
momento("abrir Alfa y mirar Hoy", 50, function() Alfa.Fire("SHOW_OPTIONS", "inicio") end)
momento("cambiar a Talentos y a Planes", 60, function() O.Select("builds", nil, true) CUADROS_JUEGO(1, 60) O.Select("planes", nil, true) end)
momento("bolsas casi llenas (primer cambio)", 60, function() FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED") end)
momento("bolsas casi llenas (siguientes)", 50, function() BOLSAS184.Bolsas[1][2] = nil FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED") end)
momento("empezar y acabar una pelea", 40, function()
  FIRE_EVENT("PLAYER_REGEN_DISABLED") CUADROS_JUEGO(1, 60) FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)
momento("subir de nivel", 40, function() FIRE_EVENT("PLAYER_LEVEL_UP", (UnitLevel() or 1) + 1) end)
momento("una pantalla de carga", 40, function() PANTALLA_DE_CARGA(0, -3809, -829) end)
momento("hablar con un comerciante", 60, function() FIRE_EVENT("MERCHANT_SHOW") CUADROS_JUEGO(2, 60) FIRE_EVENT("MERCHANT_CLOSED") end)

PASO("la batería ve un tirón de verdad (si no, no sirve)", function()
  LENTO.Reiniciar() LENTO.Etiquetar("tirón a propósito")
  LENTO.EnCuadro("tirón", function() local t = os.clock() while os.clock() - t < 0.08 do end end)
  CUADROS_JUEGO(1, 60)
  local ok = LENTO.Pasa(0, tope(40))
  REVISA(not ok, "con 80 ms gastados a propósito, la batería no vio nada")
end)
PRUEBA_FIN()
