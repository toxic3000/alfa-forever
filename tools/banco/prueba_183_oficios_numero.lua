-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 41): «Mis oficios, con su número».
--
-- Se abrió Mis oficios 14 veces y no se tocó ninguna manera de ganar oro. Arriba ahora hay UNA línea con el número de hoy
-- («Hoy tus oficios te dejarían ~4 de oro») y el botón de la mejor manera. Sale de la cuenta única (AlfaComercio.Valor):
-- lo que ganas fabricando con lo que ya tienes y lo que traes para vender.
--   N1 con algo que vender sale el número y el botón «Ver qué vender»
--   N2 con una receta que deja ganancia y materiales en la bolsa, gana «Fabricar y ganar»
--   N3 sin nada, no sale la línea (nada vacío); y la página la pinta
PRUEBA_AREA("1.8.3 oficios con su número")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local Pu = Co.Puerta
if not REVISA(Pu and type(Pu.Numero) == "function", "no existe Pu.Numero") then return PRUEBA_FIN() end

local reparto = { total = 0, comerciante = { n = 0, valor = 0 }, subasta = { n = 0, valor = 0 }, oficio = { n = 0 } }
Co.AlVender.Reparto = function() return reparto end
local fab = {}
Co.Fabricar = function() return fab end

PASO("N3: sin nada no sale la línea", function()
  REVISA(Pu.Numero() == nil, "dice un número sin nada que ganar")
  REVISA(Pu.TarjetaNumero() == nil, "pinta una tarjeta vacía")
end)

PASO("N1: con algo que vender, el número y su botón", function()
  reparto = { total = 40000, comerciante = { n = 3, valor = 30000 }, subasta = { n = 2, valor = 40000 }, oficio = { n = 0 } }
  local n = Pu.Numero()
  if not REVISA(n, "no da el número") then return end
  REVISA(n.total == 40000 and n.mejor == "vender", "el total o la mejor manera no son lo vendible: " .. tostring(n.total) .. " " .. tostring(n.mejor))
  local d = Pu.TarjetaNumero()
  REVISA(d and d.titulo:find("~", 1, true), "no dice «~»: " .. tostring(d and d.titulo))
  REVISA(d and d.accion and d.accion.texto == Co.L["Ver qué vender"], "el botón no es «Ver qué vender»")
  print("MEDIDA NUMERO " .. d.titulo)
end)

PASO("N2: fabricar con lo que ya tienes gana si deja más", function()
  fab = { { total = 90000 }, { total = 10000 } }
  local n = Pu.Numero()
  REVISA(n and n.mejor == "fabricar" and n.total == 140000, "no suma lo de fabricar: " .. tostring(n and n.total) .. " " .. tostring(n and n.mejor))
  local d = Pu.TarjetaNumero()
  REVISA(d and d.accion.texto == Co.L["Fabricar y ganar"], "el botón no es «Fabricar y ganar»")
end)

PASO("N3b: la página lo pinta arriba", function()
  N.Abrir("oficios")
  RUN_TIMERS(1)
  local Po = Co.PaginaOficios
  REVISA(Po.ui and Po.ui.numero and Po.ui.numero:IsShown(), "la tarjeta del número no se ve en la página")
end)

PRUEBA_FIN("1.8.3 oficios con su número")
