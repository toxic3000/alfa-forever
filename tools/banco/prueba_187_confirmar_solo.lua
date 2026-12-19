-- Prueba de la 1.8.7 (C8, C9): lo que sale al desencantar y la vuelta de oro se confirman solos al usarse.
--
-- El autor nunca vio estas dos en /alfa confirmar (no lo abrió): se marcaban solo al abrir esa lista. Ahora, cuando
-- el desencanto número 3 llega, o cuando cierras una vuelta de oro que sirve para medir, Alfa mira y marca sin que
-- nadie abra nada (fuera de combate, con un respiro).
PRUEBA_AREA("1.8.7 confirmar solo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local Sd = Co.Sondas
local R = NS_OF("Alfa_Rutas")
local H, Vo = R.Hacer, R.VueltaOro

PASO("desencantar tres cosas marca «Lo que sale al desencantar»", function()
  N.Probado("comercio.desencantar", nil)
  REVISA(N.FaltaProbar("comercio.desencantar"), "ya venía marcado")
  local infoReal = Co.InfoObjeto
  local verde = 15000
  Co.InfoObjeto = function(id) if id == verde then return { nivel = 20, calidad = 2, clase = 4 } end return infoReal(id) end
  local esperados = Co.ResultadosDesencantar({ nivel = 20, calidad = 2, clase = 4 })
  REVISA(esperados and esperados[1], "no hay tabla de desencantar para un verde de nivel 20")
  for i = 1, 3 do Sd.Desencanto(verde, { esperados[1][1] }) end
  REVISA(N.FaltaProbar("comercio.desencantar"), "se marcó en el mismo instante (debe esperar un respiro, fuera de combate)")
  TIEMPO(3)
  REVISA(not N.FaltaProbar("comercio.desencantar"), "tres desencantos y sigue sin marcarse en /alfa confirmar")
  Co.InfoObjeto = infoReal
  print("KPI confirmar solo: «desencantar» sin marcar -> marcada sola tras 3 usos")
end)

PASO("cerrar una vuelta de oro que sirve marca «La vuelta de oro»", function()
  N.Probado("ruido.vueltaOro", nil)
  REVISA(N.FaltaProbar("ruido.vueltaOro"), "ya venía marcado")
  local l = H.VueltasOro()
  local ahora = time()
  local v = { i = ahora - 1500, f = ahora, m = 30, hecha = true }
  l[#l + 1] = v
  Vo.Cerrar({ ganado = 9500, gastado = 0, vendido = 9500, ritmo = 24000, calculo = 24000, crudo = 24000, quieto = 0, ida = 0, cierre = 0 }, v)
  REVISA(v.compara, "la vuelta de la prueba no sirve para medir")
  TIEMPO(3)
  REVISA(not N.FaltaProbar("ruido.vueltaOro"), "una vuelta de oro cerrada y sigue sin marcarse en /alfa confirmar")
  print("KPI confirmar solo: «vuelta de oro» sin marcar -> marcada sola al cerrar una")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
