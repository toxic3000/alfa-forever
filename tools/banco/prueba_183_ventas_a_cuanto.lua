-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 42): «Lo que vendió, a cuánto».
--
-- Se vendieron 20 cosas en la subasta y no se comparaban con lo que valían. Ahora cada venta guarda lo que Alfa decía que
-- valía (la cuenta única, neta de la comisión) y «Tu semana» dice «3 ventas por debajo: ~1 de oro menos» (siempre con «~»,
-- nunca «perdiste»).
--   A1 cada venta con precio queda comparada (KPI: comparadas = ventas)
--   A2 las que salieron por debajo se cuentan y la línea dice cuánto
--   A3 sin ventas por debajo no se dice nada
PRUEBA_AREA("1.8.3 ventas a cuánto")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
if not REVISA(type(Co.LineaDebajo) == "function", "no existe M.LineaDebajo") then return PRUEBA_FIN() end

-- lo que Alfa dice que vale cada objeto (neto)
local VALE = { [2589] = 10000, [2592] = 20000, [4306] = 5000 }
Co.ValorNeto = function(id) return { neto = VALE[id] or 0, conocido = true } end

PASO("A3: sin ventas por debajo, nada", function()
  Co.AnotarMovimiento("v", "Tela de lino", 1, 10000, 2589) -- igual a lo que valía
  local s = Co.Semana(7)
  REVISA(s.comparadas == 1 and s.debajo == 0, "una venta igual salió por debajo: " .. tostring(s.debajo))
  REVISA(Co.LineaDebajo(s) == nil, "dijo algo sin ventas por debajo")
end)

PASO("A1 y A2: todas comparadas y las de por debajo, contadas", function()
  Co.AnotarMovimiento("v", "Tela de lana", 1, 15000, 2592) -- 5000 menos
  Co.AnotarMovimiento("v", "Tela de seda", 2, 7000, 4306) -- valía 10000: 3000 menos
  Co.AnotarMovimiento("v", "Tela rara", 1, 30000, 2592) -- por encima: no cuenta
  Co.AnotarMovimiento("c", "Algo", 1, 100, 2589) -- una compra no se compara
  local s = Co.Semana(7)
  print(string.format("MEDIDA VENTAS comparadas %d de %d, por debajo %d (~%d)", s.comparadas, s.ventas, s.debajo, s.menos))
  REVISA(s.comparadas == s.ventas, "no todas las ventas quedan comparadas: " .. s.comparadas .. " de " .. s.ventas)
  REVISA(s.debajo == 2 and s.menos == 8000, "por debajo " .. tostring(s.debajo) .. " por " .. tostring(s.menos))
  local t = Co.LineaDebajo(s)
  print("  " .. tostring(t))
  REVISA(t and t:find("2", 1, true) and t:find("~", 1, true), "la línea no dice 2 ventas y «~»: " .. tostring(t))
  REVISA(t and not t:lower():find("perd", 1, true), "dice «perdiste»")
end)

PRUEBA_FIN("1.8.3 ventas a cuánto")
