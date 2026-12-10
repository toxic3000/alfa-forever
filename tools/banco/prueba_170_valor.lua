-- Prueba de la 1.7.0 (E1): lo que vale un objeto, una sola cuenta.
--
-- La revisión del 10/12 encontró cuatro maneras de decir cuánto vale una cosa:
-- el cuadro del objeto contaba la subasta aunque el precio fuera de hace un
-- mes; el oro por hora, solo si era de estos días; la pesca y la recolección,
-- la subasta entera (sin la comisión). El mismo objeto salía con dos cifras en
-- dos pantallas. Aquí, un objeto y seis pantallas: una sola cifra.
--   1. Un precio de hoy: todas dicen lo mismo (la subasta sin la comisión).
--   2. Por poquito más en la subasta, al comerciante (el margen del 10 %).
--   3. Un precio de hace 10 días sigue contando, pero se dice viejo y la confianza baja.
--   4. Un precio de hace 20 días ya no manda a subastar: todas dicen el comerciante.
--   5. Lo que dice qué tan seguro es: días vistos de 14 y cuántas hay a la venta.
--   6. Lo de una misión no vale nada y lo ligado no va a la subasta.
PRUEBA_AREA("1.7.0 valor")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

local Co = NS_OF("Alfa_Comercio")
local Rc = NS_OF("Alfa_Recoleccion")
local Pe = NS_OF("Alfa_Pesca")
local Bo = NS_OF("Alfa_Bolsas")
local DIA = 86400
local format = string.format

-- El juego sabe de estos objetos: precio del comerciante (11.º valor) y clase (12.º).
local OBJ = {
  [4306] = { "Tela de seda", 150, 7 },   -- tela: 150 al comerciante
  [785] = { "Marregal", 20, 7 },         -- hierba: 20 al comerciante
  [2770] = { "Mena de cobre", 5, 7 },    -- mena: 5 al comerciante
  [5000] = { "Cosa de misión", 0, 12 },  -- de misión
  [7000] = { "Espada ligada", 300, 2 },  -- equipo
}
local function idDe(x)
  if type(x) == "number" then return x end
  return tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
end
local function info(x)
  local id = idDe(x)
  local o = id and OBJ[id]
  if not o then return nil end
  local link = "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r"
  return o[1], link, 1, 20, 1, "Varios", "Varios", 20, "", 134400, o[2], o[3], 0, id == 7000 and 1 or 0
end
local antesCI, antesGI = C_Item.GetItemInfo, rawget(_G, "GetItemInfo")
C_Item.GetItemInfo = info
GetItemInfo = info

local r = Co.Reino()
local function precio(id, cobre, hace, cantidad)
  r.p[id], r.h[id] = nil, nil
  Co.Anotar(id, cobre, cantidad or 30, 1, Co.Ahora() - (hace or 0) * DIA)
end

-- Las seis pantallas, cada una con su propia pregunta de «cuánto vale uno».
local function pantallas(id)
  local link = select(2, info(id))
  local out = {}
  out["Valor"] = AlfaComercio.ValorNeto and AlfaComercio.ValorNeto(id) or "(no existe)"
  out["ValorVenta (planes, recetas)"] = (AlfaComercio.ValorVenta(id))
  local c = Co.Consejo(id)
  out["cuadro del objeto"] = c and c.valor
  out["oro por hora"] = Co.OroHora.Valor(id)
  local venta, subasta = Pe.ValorDe(id)
  out["pesca"] = subasta or venta
  out["recolección"] = Rc.R.ValorObjeto(id)
  -- Las bolsas: lo que vale lo que recoges (su sesión cuenta el botín).
  local Se = Bo.Sesion
  local antes = Se.Datos().valor
  local plantilla = rawget(_G, "LOOT_ITEM_SELF")
  if type(plantilla) ~= "string" then plantilla = "Recibes botín: %s." end
  Se.AlBotin(format(plantilla, link), UnitGUID("player"))
  out["bolsas (botín)"] = Se.Datos().valor - antes
  local Cs = NS_OF("Alfa_Rutas").Conseguir
  out["planes (Conseguir)"] = Cs and Cs.ValorDe and (Cs.ValorDe(id)) or "(no existe)"
  return out
end

local function todasIguales(id, esperado, que)
  local p = pantallas(id)
  for nombre, v in pairs(p) do
    REVISA(v == esperado, format("%s: «%s» dice %s y debía decir %s", que, nombre, tostring(v), tostring(esperado)))
  end
end

PASO("1. un precio de hoy: todas las pantallas dicen lo mismo (la subasta sin la comisión)", function()
  REVISA(type(AlfaComercio.Valor) == "function", "no existe AlfaComercio.Valor (la cuenta única)")
  precio(4306, 1000, 0)
  todasIguales(4306, 950, "tela con precio de hoy")
  if type(AlfaComercio.Valor) ~= "function" then return end
  local v = AlfaComercio.Valor(4306)
  REVISA(v.neto == 950 and v.donde == "subasta", format("la tela vale %s en %s (debía ser 950 en la subasta)", tostring(v.neto), tostring(v.donde)))
end)

PASO("2. por poquito más en la subasta, al comerciante (el margen del 10 %)", function()
  precio(785, 22, 0) -- 22 - 5 % = 20: igual que el comerciante
  todasIguales(785, 20, "hierba casi al precio del comerciante")
  if type(AlfaComercio.Valor) ~= "function" then return end
  local v = AlfaComercio.Valor(785)
  REVISA(v.donde == "comerciante" and v.neto == 20, format("la hierba: %s en %s (debía ser 20 con el comerciante)", tostring(v.neto), tostring(v.donde)))
end)

PASO("3. un precio de hace 10 días cuenta, pero se dice viejo y la confianza baja", function()
  precio(4306, 1000, 10)
  todasIguales(4306, 950, "tela con precio de hace 10 días")
  if type(AlfaComercio.Valor) ~= "function" then return end
  local v = AlfaComercio.Valor(4306)
  REVISA(v.subasta and v.subasta.viejo == true, "un precio de hace 10 días no sale como viejo")
  REVISA(v.confianza == "baja", "la confianza de un precio viejo no es baja: " .. tostring(v.confianza))
  REVISA(v.dias and math.floor(v.dias + 0.5) == 10, "no dice de hace cuántos días es: " .. tostring(v.dias))
end)

PASO("4. un precio de hace 20 días ya no manda a subastar: todas dicen el comerciante", function()
  precio(4306, 1000, 20)
  todasIguales(4306, 150, "tela con precio de hace 20 días")
  if type(AlfaComercio.Valor) ~= "function" then return end
  local v = AlfaComercio.Valor(4306)
  REVISA(v.donde == "comerciante" and v.neto == 150, format("con un precio de hace 20 días la tela vale %s en %s (debía ser 150 con el comerciante)", tostring(v.neto), tostring(v.donde)))
  REVISA(v.subasta and v.subasta.cuenta == false, "el precio de hace 20 días sigue contando")
  local c = Co.Consejo(4306)
  REVISA(c and c.mejor == "vender", "el cuadro todavía manda a subastar con un precio de hace 20 días: " .. tostring(c and c.mejor))
  REVISA(c and c.subasta and c.subasta.bruto == 1000, "el cuadro ya no enseña el precio viejo (debe decirlo, con su fecha)")
end)

PASO("5. qué tan seguro: días vistos de los últimos 14 y cuántas hay a la venta", function()
  if type(AlfaComercio.Valor) ~= "function" then return end
  r.p[2770], r.h[2770] = nil, nil
  for _, hace in ipairs({ 20, 6, 4, 2, 0 }) do Co.Anotar(2770, 100, 40, 1, Co.Ahora() - hace * DIA) end
  local v = AlfaComercio.Valor(2770)
  REVISA(v.seguro.dias == 4, "días con precio de los últimos 14: " .. tostring(v.seguro.dias) .. " (son 4)")
  REVISA(v.seguro.aLaVenta == 40, "cuántas hay a la venta: " .. tostring(v.seguro.aLaVenta) .. " (son 40)")
  REVISA(v.confianza == "alta", "con 4 días vistos y precio de hoy la confianza no es alta: " .. tostring(v.confianza))
  REVISA(v.neto == 95 and v.donde == "subasta", "la mena: " .. tostring(v.neto))
end)

PASO("6. lo de una misión no vale nada y lo ligado no va a la subasta", function()
  if type(AlfaComercio.Valor) ~= "function" then return end
  precio(5000, 5000, 0)
  local m = AlfaComercio.Valor(5000)
  REVISA(m.neto == 0 and m.donde == nil, "lo de una misión vale " .. tostring(m.neto))
  precio(7000, 9000, 0)
  local e = AlfaComercio.Valor(7000)
  REVISA(e.neto == 300 and e.donde == "comerciante", "lo ligado se manda a la subasta: " .. tostring(e.donde))
  local suelto = AlfaComercio.Valor(7000, { ligado = false })
  REVISA(suelto.donde == "subasta", "sin ligar, la espada debía ir a la subasta")
end)

PASO("el ratón sigue siendo del jugador", function()
  C_Item.GetItemInfo, GetItemInfo = antesCI, antesGI
  for _, id in ipairs({ 4306, 785, 2770, 5000, 7000 }) do r.p[id], r.h[id] = nil, nil end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
