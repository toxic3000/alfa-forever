-- Prueba de la 1.7.0 (E2): un solo contador del oro.
--
-- La revisión del 10/12 encontró cuatro cuentas del oro, cada una con su
-- GetMoney y su regla: tus bolsas ponían el oro del buzón aparte, pero Hoy y
-- el día de Lya lo contaban como ganado, y el oro por hora llevaba su propia
-- cuenta del botín. Tomar del buzón el oro que mandó tu otro personaje te
-- hacía «ganar» en Hoy y no en tus bolsas. Ahora un solo contador (N.Oro)
-- dice cuánto cambió y de dónde; los demás suman con la misma regla.
--   1. Un rato de juego: botín, buzón, comerciante y una misión. Bolsas, Hoy,
--      el día de Lya y el oro por hora cuentan lo mismo.
--   2. Solo hay un oído del dinero: ningún módulo mira PLAYER_MONEY para
--      contar por su cuenta (lo revisa tools/valor.py).
PRUEBA_AREA("1.7.0 oro de la sesión")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

local Bo = NS_OF("Alfa_Bolsas")
local In = NS_OF("Alfa_Inicio")
local Ly = NS_OF("Alfa_Lya")
local Co = NS_OF("Alfa_Comercio")
local format = string.format

local dinero = 100000
local antesGM = GetMoney
GetMoney = function() return dinero end
local function cambia(n)
  dinero = dinero + n
  FIRE_EVENT("PLAYER_MONEY")
end

-- Lo que dice cada pantalla ahora.
local function foto()
  local b = Bo.Sesion.Datos()
  local e = In.Sesion.Estado()
  local oh = Co.OroHora.Datos()
  return {
    bolsas = { ganado = b.ganado, gastado = b.gastado, correo = b.correo },
    hoy = { ganado = e.ganado, gastado = e.gastado, correo = e.correo or 0 },
    lya = { ganado = tonumber(Ly.Dia.Hoy().oro) or 0 },
    oroHora = { botin = oh and oh.total or 0 },
  }
end

PASO("1. botín, buzón, comerciante y una misión: todas las pantallas cuentan lo mismo", function()
  if N.Oro and N.Oro.Leer then N.Oro.Leer() end
  FIRE_EVENT("PLAYER_MONEY") -- (todos ven el dinero de partida)
  TIEMPO(65) -- (el oro por hora necesita un minuto de juego)
  local a = foto()
  -- Un cuerpo: 30 de plata.
  FIRE_EVENT("LOOT_OPENED")
  cambia(3000)
  FIRE_EVENT("LOOT_CLOSED")
  TIEMPO(5)
  -- El buzón: 5 de oro de tu otro personaje (y 20 de plata que llegan al cerrarlo).
  FIRE_EVENT("MAIL_SHOW")
  cambia(50000)
  FIRE_EVENT("MAIL_CLOSED")
  cambia(2000)
  TIEMPO(5)
  -- El comerciante: vendes por 7 de plata y compras por 2.
  FIRE_EVENT("MERCHANT_SHOW")
  cambia(700)
  cambia(-200)
  FIRE_EVENT("MERCHANT_CLOSED")
  TIEMPO(5)
  -- Una misión: 15 de plata.
  FIRE_EVENT("QUEST_TURNED_IN", 99001, 500, 1500)
  cambia(1500)
  TIEMPO(5)
  local b = foto()
  local function d(p, c) return (b[p][c] or 0) - (a[p][c] or 0) end
  -- Ganado: 3000 + 700 + 1500 = 5200; del buzón: 52000; gastado: 200.
  for _, p in ipairs({ "bolsas", "hoy" }) do
    REVISA(d(p, "ganado") == 5200, format("%s dice que ganaste %d (son 5200: el buzón va aparte)", p, d(p, "ganado")))
    REVISA(d(p, "correo") == 52000, format("%s dice que del buzón salieron %d (son 52000)", p, d(p, "correo")))
    REVISA(d(p, "gastado") == 200, format("%s dice que gastaste %d (son 200)", p, d(p, "gastado")))
  end
  REVISA(d("lya", "ganado") == 5200, format("Lya dice que hoy ganaste %d (son 5200: el buzón no es ganado)", d("lya", "ganado")))
  -- El oro por hora: lo de los cuerpos y la misión (ni ventas, ni compras, ni buzón).
  REVISA(d("oroHora", "botin") == 4500, format("el oro por hora contó %d (son 4500: el cuerpo y la misión)", d("oroHora", "botin")))
end)

PASO("2. un solo oído del dinero: nadie más cuenta PLAYER_MONEY por su cuenta", function()
  REVISA(N.Oro and N.Oro.Que and N.Oro.Origen, "no existe N.Oro (el único contador del oro)")
  if not (N.Oro and N.Oro.Que) then return end
  REVISA(N.Oro.Que(100, "correo") == "correo" and N.Oro.Que(100, "botin") == "ganado" and N.Oro.Que(-5, "correo") == "gastado",
    "la regla del oro no es la de siempre (buzón aparte, lo que sube ganado, lo que baja gastado)")
end)

PASO("el ratón sigue siendo del jugador", function()
  GetMoney = antesGM
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
