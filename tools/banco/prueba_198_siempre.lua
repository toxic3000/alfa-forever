-- Prueba de la 1.9.8 (9): lo que compras siempre, al buen precio.
--
-- El aviso de ofertas solo miraba tu lista de compras: la poción que compras cada semana salía barata y no decía nada.
--   S1 con 3 compras y 5 días de precios, al buscarla barata: «a 34 c/u; sueles pagar 42», en el aviso que ya existe
--   S2 cara y buscada por ti, lo dice; por un escaneo, no; ni barata ni cara, tampoco
--   S3 con 2 compras, con la misma compra anotada dos veces o con 4 días de precios, no dice nada
--   S5 con ese objeto puesto en la pestaña de vender no dice «espera» ni «barato»: lo estás vendiendo, no comprando
--   S4 una vez por visita, y tu lista de compras sigue saliendo como antes
PRUEBA_AREA("1.9.8 lo de siempre")
dofile("tools/banco/subasta198.lua")
JUGADOR({ bando = "Horda", raza = "Orc", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local ID, DIA = 1710, 86400
local dichos = {}
do local av = N.Kit.Aviso N.Kit.Aviso = function(o, ...) if o.id == "comercio.buscados" then dichos[#dichos + 1] = o end return av(o, ...) end end
local function preparar(compras, dias)
  local l, t = Co.Movimientos and Co.Movimientos() or N.DatosPersonaje("comercio").semana or {}, Co.Ahora()
  N.DatosPersonaje("comercio").semana = l
  for i = #l, 1, -1 do l[i] = nil end
  for _, c in ipairs(compras) do l[#l + 1] = { t = t - c[1], k = "c", n = "Poción de sanación superior", id = ID, q = c[2], c = c[3] } end
  local r = Co.Reino()
  r.p[ID], r.h[ID] = nil, nil
  for d = dias, 1, -1 do Co.Anotar(ID, 4200, 50, 1, t - d * DIA) end
end
local function visita(precio, fuente)
  dichos = {}
  S198.Abrir()
  Co.Anotar(ID, precio, 40, fuente)
  TIEMPO(4)
end
local TRES = { { 9 * DIA, 20, 84000 }, { 5 * DIA, 10, 42000 }, { 2 * DIA, 10, 42000 } }

PASO("S1: barata hoy", function()
  preparar(TRES, 5)
  visita(3400, 2)
  if not REVISA(#dichos == 1, "la compras siempre, está barata y no dice nada (" .. #dichos .. " avisos)") then S198.Cerrar() return end
  print("PRUEBA: «" .. dichos[1].titulo .. "» " .. dichos[1].texto)
  REVISA(dichos[1].texto:find("Poción de sanación superior a " .. Co.Dinero(3400) .. " c/u; sueles pagar " .. Co.Dinero(4200), 1, true), "no compara con lo que sueles pagar")
  Co.Anotar(ID, 3300, 40, 2)
  TIEMPO(4)
  REVISA(#dichos == 1, "en la misma visita lo repite")
  S198.Cerrar()
end)

PASO("S2: cara, solo si la buscaste", function()
  preparar(TRES, 5)
  visita(5200, 2)
  REVISA(#dichos == 1 and dichos[1].texto:find("está hoy a " .. Co.Dinero(5200), 1, true), "está cara y no lo dice")
  S198.Cerrar()
  preparar(TRES, 5)
  visita(5200, 1)
  REVISA(#dichos == 0, "un escaneo avisa de lo caro")
  S198.Cerrar()
  preparar(TRES, 5)
  visita(4000, 2)
  REVISA(#dichos == 0, "con el precio de costumbre también avisa")
  S198.Cerrar()
end)

PASO("S3: sin compras o días de sobra, callada", function()
  preparar({ TRES[1], TRES[2] }, 5)
  visita(3400, 2)
  REVISA(#dichos == 0, "con dos compras ya dice «sueles pagar»")
  S198.Cerrar()
  preparar({ TRES[1], TRES[2], { 5 * DIA - 1, 10, 42000 } }, 5)
  visita(3400, 2)
  REVISA(#dichos == 0, "la misma compra anotada dos veces cuenta como dos")
  S198.Cerrar()
  preparar(TRES, 4)
  visita(3400, 2)
  REVISA(#dichos == 0, "con cuatro días de precios ya compara")
  S198.Cerrar()
end)

PASO("S4: tu lista sigue igual", function()
  preparar({}, 5)
  local mats = Co.Lista.Materiales
  Co.Lista.Materiales = function() return { { id = ID, faltan = 12 } } end
  N.Emitir("ALFA_COMERCIO_LISTA")
  visita(3000, 2)
  REVISA(#dichos == 1 and dichos[1].texto:find("te faltan 12", 1, true), "lo de tu lista ya no avisa")
  Co.Lista.Materiales = mats
  N.Emitir("ALFA_COMERCIO_LISTA")
  S198.Cerrar()
end)

PASO("S5: si lo estás vendiendo, no opina de comprarlo", function()
  for _, precio in ipairs({ 5200, 3400 }) do
    preparar(TRES, 5)
    dichos = {}
    S198.Abrir()
    S198.Poner(ID)
    Co.Anotar(ID, precio, 40, 2)
    TIEMPO(4)
    REVISA(#dichos == 0, "vas a venderlo a " .. precio .. " y te dice «" .. tostring(dichos[1] and dichos[1].titulo) .. "»")
    S198.Poner(nil)
    Co.Anotar(ID, precio, 40, 2)
    TIEMPO(4)
    REVISA(#dichos == 1, "al quitarlo de la pestaña ya no avisa en esa visita (" .. #dichos .. ")")
    S198.Cerrar()
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
