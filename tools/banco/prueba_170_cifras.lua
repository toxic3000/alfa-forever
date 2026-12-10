-- Prueba de la 1.7.0 (E3): las cifras de la subasta de Forever, medidas al jugar.
--
-- Alfa supone cuatro cifras de Forever que nadie había visto en el juego: la
-- comisión (5 %), que el depósito vuelve al vender, la espera de 15 minutos
-- entre escaneos y sus tablas de desencantar. 0 de 4 estaban confirmadas. Las
-- sondas (Alfa_Comercio/Sondas.lua) solo leen lo que el juego ya enseña y
-- `/alfa comercio cifras` dice si coincide.
--   1. La carta de una venta: la comisión y el depósito devuelto; la misma carta no cuenta dos veces.
--   2. Una comisión distinta se dice «no coincide» con lo medido.
--   3. Los escaneos: los que llegan confirman la espera; uno que no llega pasados 15 min la contradice.
--   4. Desencantar: lo que sale contra la tabla de Alfa.
--   5. /alfa comercio cifras y el punto de /alfa confirmar.
PRUEBA_AREA("1.7.0 cifras de Forever")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local Sd = rawget(Co, "Sondas")
local format = string.format

-- El buzón del juego: cartas con su factura.
local cartas = {}
GetInboxNumItems = function() return #cartas end
GetInboxInvoiceInfo = function(i)
  local c = cartas[i]
  if not c then return nil end
  return c.tipo, c.objeto, "Comprador", c.puja, c.puja, c.deposito, c.comision, 0, 0, 0, c.cantidad or 1
end
GetInboxHeaderInfo = function(i)
  local c = cartas[i]
  if not c then return nil end
  return 0, 0, "Casa de subastas", "Subasta exitosa: " .. c.objeto, c.dinero, 0, 30, false
end
local function abrirBuzon()
  FIRE_EVENT("MAIL_SHOW")
  FIRE_EVENT("MAIL_INBOX_UPDATE")
  RUN_TIMERS(2)
end

PASO("1. la carta de una venta confirma la comisión y el depósito devuelto (una vez)", function()
  if not REVISA(type(Sd) == "table" and type(Sd.Estado) == "function", "no hay sondas de las cifras de Forever") then return end
  Sd.Olvidar()
  local e0 = Sd.Estado()
  REVISA(e0.comision.estado == "sinDatos" and e0.desencantar.estado == "sinDatos", "sin jugar, ya decía algo")
  cartas = {
    { tipo = "seller", objeto = "Tela de seda", puja = 10000, comision = 500, deposito = 300, dinero = 9800, cantidad = 20 },
    { tipo = "seller", objeto = "Marregal", puja = 2000, comision = 100, deposito = 60, dinero = 1960, cantidad = 5 },
    { tipo = "buyer", objeto = "Hierro", puja = 900, comision = 0, deposito = 0, dinero = 0 },
  }
  abrirBuzon()
  local e = Sd.Estado()
  REVISA(e.comision.n == 2 and e.comision.estado == "coincide", format("comisión: %s con %d ventas (debía coincidir con 2)", e.comision.estado, e.comision.n))
  REVISA(e.comision.valor and math.abs(e.comision.valor - 0.05) < 1e-6, "la comisión medida no es 5 %: " .. tostring(e.comision.valor))
  REVISA(e.deposito.n == 2 and e.deposito.estado == "coincide", format("depósito: %s con %d cartas (debía coincidir con 2)", e.deposito.estado, e.deposito.n))
  -- Abrir el buzón otra vez (las cartas siguen ahí): no se cuentan de nuevo.
  abrirBuzon()
  REVISA(Sd.Estado().comision.n == 2, "la misma carta se contó dos veces: " .. Sd.Estado().comision.n)
  FIRE_EVENT("MAIL_CLOSED")
end)

PASO("2. una comisión y un depósito distintos se dicen «no coincide»", function()
  if not Sd then return end
  Sd.Olvidar()
  cartas = {
    { tipo = "seller", objeto = "Cuero ligero", puja = 10000, comision = 1000, deposito = 300, dinero = 9000 },
    { tipo = "seller", objeto = "Cuero medio", puja = 4000, comision = 400, deposito = 100, dinero = 3600 },
  }
  abrirBuzon()
  local e = Sd.Estado()
  REVISA(e.comision.estado == "distinta" and math.abs((e.comision.valor or 0) - 0.10) < 1e-6, format("una comisión de 10 %% dice %s (%s)", e.comision.estado, tostring(e.comision.valor)))
  REVISA(e.deposito.estado == "distinta", "un depósito que no vuelve dice " .. e.deposito.estado)
  FIRE_EVENT("MAIL_CLOSED")
  cartas = {}
  Sd.Olvidar()
end)

PASO("3. los escaneos que llegan confirman la espera; uno que no llega pasados 15 min la contradice", function()
  if not Sd then return end
  local items, n = {}, 0
  C_AuctionHouse = C_AuctionHouse or {}
  C_AuctionHouse.ReplicateItems = function() end
  C_AuctionHouse.GetNumReplicateItems = function() return n end
  C_AuctionHouse.GetReplicateItemInfo = function(i) local it = items[i + 1] if it then return "x", 1, it[2], 1, true, 1, 0, 1, 1, it[3], 0, false, nil, "a", "a", 0, it[1] end end
  local AH = rawget(_G, "AuctionHouseFrame") or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
  AH:Show()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  local ahoraReal = Co.Ahora
  local t = ahoraReal()
  local function escanear(cuantos)
    items = {}
    for k = 1, cuantos do items[k] = { 3000 + k, 1, 500 + k } end
    n = #items
    Co.Ahora = function() return t end
    Co.Reino().pedido = 0
    REVISA(Co.Escanear(), "no pidió el escaneo")
    FIRE_EVENT("REPLICATE_ITEM_LIST_UPDATE")
    for _ = 1, 60 do
      if Co.EstadoEscaneo() == "listo" then break end
      FIRE(Co.motorTareas, "OnUpdate", 0.1)
    end
  end
  escanear(30)
  t = t + 20 * 60
  escanear(30)
  local e = Sd.Estado()
  REVISA(e.escaneo.n == 2 and e.escaneo.estado == "coincide", format("dos escaneos que llegaron: %s con %d", e.escaneo.estado, e.escaneo.n))
  -- Pasados 15 minutos, la subasta no manda nada: contradice la espera.
  t = t + 16 * 60
  escanear(0)
  e = Sd.Estado()
  REVISA(e.escaneo.estado == "distinta" and e.escaneo.valor == 1, format("un escaneo que no llegó a los 16 min dice %s (%s)", e.escaneo.estado, tostring(e.escaneo.valor)))
  Co.Ahora = ahoraReal
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  AH:Hide()
end)

PASO("4. desencantar: lo que sale contra la tabla de Alfa", function()
  if not Sd then return end
  local infoReal = Co.InfoObjeto
  local verde = 15000
  Co.InfoObjeto = function(id) if id == verde then return { nivel = 20, calidad = 2, clase = 4 } end return infoReal(id) end
  local esperados = Co.ResultadosDesencantar({ nivel = 20, calidad = 2, clase = 4 })
  if not REVISA(esperados and esperados[1], "no hay tabla de desencantar para un verde de nivel 20") then Co.InfoObjeto = infoReal return end
  local bolsa = {}
  C_Container = C_Container or {}
  local enlaceReal = C_Container.GetContainerItemLink
  C_Container.GetContainerItemLink = function(b, s) return bolsa[b .. ":" .. s] end
  local botin = {}
  GetNumLootItems = function() return #botin end
  GetLootSlotLink = function(i) local x = botin[i] return x and ("|cffffffff|Hitem:" .. x .. "::::::::20:::::::|h[x]|h|r") end
  local function desencantar(mats)
    bolsa["0:3"] = "|cff1eff00|Hitem:" .. verde .. "::::::::20:::::::|h[Verde]|h|r"
    FIRE_EVENT("ITEM_LOCK_CHANGED", 0, 3)
    Sd.AlEmpezar("UNIT_SPELLCAST_START", "player", "x", Co.HECHIZO_DESENCANTAR)
    Sd.AlLograr("UNIT_SPELLCAST_SUCCEEDED", "player", "x", Co.HECHIZO_DESENCANTAR)
    botin = mats
    FIRE_EVENT("LOOT_OPENED")
    FIRE_EVENT("LOOT_CLOSED")
    botin = {}
  end
  desencantar({ esperados[1][1] })
  desencantar({ esperados[2] and esperados[2][1] or esperados[1][1] })
  local e = Sd.Estado()
  REVISA(e.desencantar.n == 2 and e.desencantar.estado == "coincide", format("dos desencantos como en la tabla: %s con %d", e.desencantar.estado, e.desencantar.n))
  -- Algo que no está en la tabla de un verde de nivel 20 (un fragmento de otro nivel).
  desencantar({ 99999 })
  e = Sd.Estado()
  REVISA(e.desencantar.estado == "distinta" and e.desencantar.ultimo and e.desencantar.ultimo.id == verde,
    format("un material fuera de la tabla dice %s", e.desencantar.estado))
  -- Otro hechizo no cuenta.
  local antes = e.desencantar.n
  bolsa["0:4"] = "|cff1eff00|Hitem:" .. verde .. "::::::::20:::::::|h[Verde]|h|r"
  FIRE_EVENT("ITEM_LOCK_CHANGED", 0, 4)
  Sd.AlEmpezar("UNIT_SPELLCAST_START", "player", "x", 2575)
  Sd.AlLograr("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 2575)
  botin = { 2770 }
  FIRE_EVENT("LOOT_OPENED")
  botin = {}
  REVISA(Sd.Estado().desencantar.n == antes, "minar contó como desencantar")
  Co.InfoObjeto = infoReal
  C_Container.GetContainerItemLink = enlaceReal
end)

PASO("5. /alfa comercio cifras lo dice y está en /alfa confirmar", function()
  if not Sd then return end
  local dicho = {}
  local imprimir = N.Imprimir
  N.Imprimir = function(s, ...) dicho[#dicho + 1] = tostring(s) return imprimir(s, ...) end
  SlashCmdList.ALFA("comercio cifras")
  N.Imprimir = imprimir
  local todo = table.concat(dicho, "\n")
  for _, que in ipairs({ "Comisión", "Depósito", "Espera entre escaneos", "Desencantar" }) do
    REVISA(todo:find(que, 1, true), "/alfa comercio cifras no dice nada de " .. que .. ": " .. todo)
  end
  local hay = false
  for _, p in ipairs(N.PuntosConfirmar()) do if p.id == "comercio.cifras" then hay = true end end
  REVISA(hay, "las cifras no están en /alfa confirmar")
  Sd.Olvidar()
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
