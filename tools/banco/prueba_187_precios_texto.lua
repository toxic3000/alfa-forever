-- Prueba de la 1.8.7 (C1): lo guardado de precios en texto compacto.
--
-- El autor guardaba ~171 KB de precios en miles de entradas de tabla. Ahora cada reino guarda r.p, r.h y r.b como
-- un solo texto al salir y los abre al primer uso. Aquí: 4 000 precios con su historia (el tope no cambia):
--   1. Al cerrar, cada mapa pasa a un texto y lo guardado pesa al menos un cuarto menos.
--   2. Al abrir, todo vuelve idéntico (precio, historia y las 10 más baratas).
--   3. Lo que no cabe en el formato (un precio en la forma vieja de tabla) se queda como estaba y se lee igual.
--   4. Abrir 4 000 + 4 000 + 300 entradas no tarda más de 25 ms.
PRUEBA_AREA("1.8.7 precios en texto")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")

-- Lo que pesa lo guardado, escrito como lo escribe el juego (SavedVariables: tabuladores, corchetes, comillas y coma).
local function pesa(v, prof)
  prof = prof or 0
  local t = type(v)
  if t == "string" then return #string.format("%q", v) end
  if t == "number" then return #tostring(v) end
  if t ~= "table" then return 5 end
  local n = 3
  for k, x in pairs(v) do
    n = n + prof + 1 + (type(k) == "number" and #tostring(k) + 2 or #k + 4) + 3 + pesa(x, prof + 1) + 2
  end
  return n
end
local function cuenta(t) local n = 0 for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end return n end

local d = Co.Datos()
local reinosAntes = d.reinos
local clave = Co.ClaveReino()
local p, h, b = {}, {}, {}
for i = 1, 4000 do
  local id = 20000 + i
  p[id] = Co.EscribirPrecio(500 + i, 20800, 3, 1, 5, 480)
  h[id] = (i % 4 == 0) and ("20790:" .. (500 + i) .. ",+3:" .. (510 + i) .. ",+4:" .. (520 + i)) or nil
  if i <= 300 then b[id] = "500:2,510:5,520:9" end
end
d.reinos = { [clave] = { p = p, h = h, b = b } }
local antes, copia = pesa(d.reinos), {}
for id, v in pairs(p) do copia[id] = v end

PASO("al salir, cada mapa es un texto y pesa menos", function()
  local n = Co.CerrarDatos()
  local r = d.reinos[clave]
  REVISA(n == 3, "se cerraron los tres mapas del reino (fueron " .. tostring(n) .. ")")
  REVISA(type(r.ps2) == "string" and r.p == nil, "los precios quedaron en un texto")
  REVISA(type(r.hs2) == "string" and type(r.bs2) == "string", "la historia y las más baratas también")
  local despues = pesa(d.reinos)
  REVISA(despues <= antes * 0.75, string.format("lo guardado bajó de %d a %d bytes (se pedía un cuarto menos)", antes, despues))
  print(string.format("KPI precios: %d bytes -> %d (%.0f %%); entradas de tabla %d -> %d", antes, despues, 100 * despues / antes, 5300, 3))
end)

PASO("al abrir, todo vuelve igual y rápido", function()
  local t0 = os.clock()
  local n = Co.AbrirDatos()
  local ms = (os.clock() - t0) * 1000
  local r = d.reinos[clave]
  REVISA(n == 5300, "volvieron las entradas (" .. tostring(n) .. ")")
  REVISA(r.ps == nil and type(r.p) == "table", "ya no hay texto: son tablas otra vez")
  local mal = 0
  for id, v in pairs(copia) do if r.p[id] ~= v then mal = mal + 1 end end
  REVISA(mal == 0 and cuenta(r.p) == 4000, "los 4 000 precios son los mismos (" .. mal .. " distintos)")
  REVISA(r.h[20004] == "20790:504,+3:514,+4:524" and cuenta(r.h) == 1000, "la historia es la misma")
  REVISA(r.b[20001] == "500:2,510:5,520:9", "las más baratas son las mismas")
  local precio = Co.LeerPrecio(r.p[20010])
  REVISA(precio == 510, "el precio se lee como siempre (" .. tostring(precio) .. ")")
  REVISA(ms < 25, string.format("abrir tardó %.1f ms (tope 25)", ms))
end)

PASO("lo que no cabe en el formato se queda como estaba", function()
  local r = d.reinos[clave]
  r.p[20001] = { 777, 20800, 2, 1 }   -- la forma vieja, de tabla
  Co.CerrarDatos()
  REVISA(type(r.p) == "table" and r.ps == nil, "los precios con uno viejo no se tocan")
  REVISA(type(r.hs) == "string", "lo demás sí se cerró")
  Co.AbrirDatos()
  local a = Co.LeerPrecio(d.reinos[clave].p[20001])
  REVISA(a == 777, "el precio viejo se lee igual (" .. tostring(a) .. ")")
end)

PASO("Datos() abre solo y no pierde nada", function()
  Co.CerrarDatos()
  local r = Co.Reino() -- (se abre solo)
  REVISA(Co.LeerPrecio(r.p[20003]) == 503, "M.Reino() ve los precios abiertos")
  d.reinos = reinosAntes
  Co.AbrirDatos()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
