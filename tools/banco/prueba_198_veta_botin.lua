-- Prueba de la 1.9.8 (10): el historial de minería deja de perder lo que sacas.
--
-- En lo guardado de Toxic, 7 de 12 sesiones con vetas no traían ni un mineral. «Botín rápido» (así viene) recoge en
-- LOOT_READY, y el historial leía la ventana en LOOT_OPENED, cuando ya estaba vacía. Ahora lo recogido sale del mensaje
-- del botín (la lectura de OroHora.lua, ALFA_BOTIN) y la ventana queda de respaldo.
--   V1  una veta con Botín rápido: lo que sacaste queda en el historial y en la sesión
--   V2  sin Botín rápido (tomas a mano y el mensaje llega después): se cuenta una vez, no dos
--   V3  la ventana a medias (la piedra ya se fue, la mena no): cada cosa una vez
--   V4  sin mensaje del botín: vale la ventana, como antes
--   V5  lo que suelta una criatura justo después no es de la veta
--   V6  la hierba, igual; y dos golpes a la misma veta suman los dos
--   V7  una veta de nombre desconocido también se reconoce con Botín rápido
--   V8  desollar: ni pasa por este historial ni ensucia el de la veta
PRUEBA_AREA("1.9.8 lo que saca la veta")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Re = NS_OF("Alfa_Recoleccion")
local R = Re.R
LOOT_ITEM_SELF = "Recibes botín: %s."
LOOT_ITEM_SELF_MULTIPLE = "Recibes botín: %sx%d."
R.EnInstancia = function() return false end
R.PosicionJugador = function() return 1411, 0.4, 0.5 end
R.Dormido = function() return false end
R.Avisar("sueno")

-- La ventana del botín y el servidor: LootSlot pide la ranura; el servidor la vacía y manda el mensaje un momento después.
local botin, pedidas = {}, {}
GetNumLootItems = function() return #botin end
GetLootSourceInfo = function(i) if botin[i] then return botin[i].guid, 1 end end
GetLootSlotLink = function(i) return botin[i] and "|cffffffff|Hitem:" .. botin[i].id .. "::|h[x]|h|r" or nil end
GetLootSlotInfo = function(i) if botin[i] then return 1, "x", botin[i].n end end
LootSlot = function(i) if botin[i] then pedidas[#pedidas + 1] = botin[i] end end
local function mensaje(o)
  local link = "|cffffffff|Hitem:" .. o.id .. "::|h[x]|h|r"
  FIRE_EVENT("CHAT_MSG_LOOT", o.n > 1 and LOOT_ITEM_SELF_MULTIPLE:format(link, o.n) or LOOT_ITEM_SELF:format(link))
end
local function pasa(s) NOW = NOW + s end
local function objeto(oid) return "GameObject-0-1-1-1-" .. oid .. "-000ABC" end
local casts = 0
local function lanza(nombre, hechizo)
  casts = casts + 1
  FIRE_EVENT("UNIT_SPELLCAST_SENT", "player", nombre, "Cast-198-" .. casts, hechizo)
  pasa(1.5)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-198-" .. casts, hechizo)
end
local function llena(guid, lista)
  botin = {}
  for _, o in ipairs(lista) do botin[#botin + 1] = { guid = guid, id = o[1], n = o[2] } end
end
-- abrir con «Botín rápido»: el juego avisa LOOT_READY, se piden todas y para LOOT_OPENED ya no queda nada
local function rapido(guid, lista)
  llena(guid, lista)
  pedidas = {}
  pasa(0.4)
  FIRE_EVENT("LOOT_READY", true)
  REVISA(#pedidas == #lista, "Botín rápido no pidió las ranuras: " .. #pedidas)
  botin = {}
  FIRE_EVENT("LOOT_OPENED", true)
  FIRE_EVENT("LOOT_CLOSED")
  pasa(0.1)
  for _, o in ipairs(pedidas) do mensaje(o) end
end
local function grupo(tipo) for g, gr in ipairs(Re.GRUPOS) do if gr.tipo == tipo and not gr.mapa and gr.es and gr.ids and gr.ids[1] then return g, gr end end end
local _, veta = grupo("mineria")
local _, planta = grupo("hierbas")
local MENA, PIEDRA, HOJA = 2770, 2835, 765
local function hay(id) return tonumber(R.Personaje().objetos[id]) or 0, tonumber(R.Sesion().objetos[id]) or 0 end
local function mide(id, fn) local a, b = hay(id) fn() local c, d = hay(id) return c - a, d - b end

PASO("V1: con Botín rápido, lo que sacas queda en tu historial", function()
  REVISA(N.Ajuste("qol.fastLoot") ~= false, "Botín rápido no viene prendido")
  local nodos = tonumber(R.Personaje().total) or 0
  local piedra0 = hay(PIEDRA)
  local n, s = mide(MENA, function() lanza(veta.es, 2575) rapido(objeto(veta.ids[1]), { { MENA, 3 }, { PIEDRA, 1 } }) end)
  print(("MEDIDA veta con Botín rápido: %d de 3 menas en el historial, %d en la sesión"):format(n, s))
  REVISA(n == 3 and s == 3, "sacaste 3 menas y el historial dice " .. n)
  REVISA(hay(PIEDRA) - piedra0 == 1, "la piedra no quedó")
  REVISA((tonumber(R.Personaje().total) or 0) == nodos + 1, "la veta no contó una vez")
end)
pasa(20)

PASO("V1b: si la ventana ya venía vacía hasta en el primer aviso, basta el mensaje", function()
  local n = mide(MENA, function()
    lanza(veta.es, 2575)
    botin = {}
    FIRE_EVENT("LOOT_READY", true) FIRE_EVENT("LOOT_OPENED", true) FIRE_EVENT("LOOT_CLOSED")
    pasa(0.3)
    mensaje({ id = MENA, n = 3 })
  end)
  REVISA(n == 3, "sacaste 3 y el historial dice " .. n)
end)
pasa(20)

PASO("V1c: /alfa confirmar lo marca solo", function()
  local p
  for _, x in ipairs(N.PuntosPorProbar()) do if x.id == "recoleccion.saca" then p = x end end
  REVISA(p and p.estado == "si" and p.solo, "no quedó marcado: " .. tostring(p and p.estado))
end)

PASO("V2: tomando a mano, una vez y no dos", function()
  local n = mide(MENA, function()
    lanza(veta.es, 2575)
    llena(objeto(veta.ids[1]), { { MENA, 4 } })
    FIRE_EVENT("LOOT_READY", false)
    FIRE_EVENT("LOOT_OPENED", false)
    pasa(12) -- (la dejas abierta un rato)
    botin = {}
    mensaje({ id = MENA, n = 4 })
    FIRE_EVENT("LOOT_CLOSED")
  end)
  REVISA(n == 4, "sacaste 4 y el historial dice " .. n)
end)
pasa(20)

PASO("V3: la ventana a medias", function()
  local piedra0 = hay(PIEDRA)
  local n = mide(MENA, function()
    lanza(veta.es, 2575)
    llena(objeto(veta.ids[1]), { { PIEDRA, 2 }, { MENA, 3 } })
    pasa(0.4)
    table.remove(botin, 1)
    mensaje({ id = PIEDRA, n = 2 })
    FIRE_EVENT("LOOT_OPENED", true)
    botin = {}
    mensaje({ id = MENA, n = 2 }) mensaje({ id = MENA, n = 1 }) -- (en dos montones)
    FIRE_EVENT("LOOT_CLOSED")
  end)
  REVISA(n == 3 and hay(PIEDRA) - piedra0 == 2, ("esperaba 3 menas y 2 piedras: %d y %d"):format(n, hay(PIEDRA) - piedra0))
end)
pasa(20)

PASO("V4: sin mensaje del botín, vale la ventana", function()
  local n = mide(MENA, function()
    lanza(veta.es, 2575)
    llena(objeto(veta.ids[1]), { { MENA, 2 } })
    FIRE_EVENT("LOOT_OPENED", false)
    FIRE_EVENT("LOOT_CLOSED")
    botin = {}
  end)
  REVISA(n == 2, "la ventana decía 2 y el historial dice " .. n)
end)
pasa(20)

PASO("V5: lo que suelta una criatura después no es de la veta", function()
  local n, mal = 0, 0
  n = mide(MENA, function() lanza(veta.es, 2575) rapido(objeto(veta.ids[1]), { { MENA, 1 } }) end)
  mal = mide(2589, function() pasa(0.5) rapido("Creature-0-1-1-1-1234-000ABC", { { 2589, 2 } }) end)
  REVISA(n == 1, "la veta: " .. n)
  REVISA(mal == 0, "la tela de una criatura contó como sacada de la veta: " .. mal)
  pasa(30)
  mal = mide(2589, function() mensaje({ id = 2589, n = 1 }) end)
  REVISA(mal == 0, "un botín cualquiera, medio minuto después, contó")
end)
pasa(20)

PASO("V6: la hierba, igual; y dos golpes suman los dos", function()
  local n = mide(HOJA, function() lanza(planta.es, 2366) rapido(objeto(planta.ids[1]), { { HOJA, 2 } }) end)
  REVISA(n == 2, "juntaste 2 hierbas y el historial dice " .. n)
  pasa(20)
  n = mide(MENA, function()
    lanza(veta.es, 2575) rapido(objeto(veta.ids[1]), { { MENA, 2 } })
    lanza(veta.es, 2575) rapido(objeto(veta.ids[1]), { { MENA, 2 } })
  end)
  REVISA(n == 4, "dos golpes de 2 menas: " .. n)
end)
pasa(20)

PASO("V7: una veta de nombre desconocido se reconoce con Botín rápido", function()
  REVISA(R.GrupoPorNombre("mineria", "Veta rara 198") == nil, "ya la conocía")
  local nodos = tonumber(R.Personaje().total) or 0
  local n = mide(MENA, function() lanza("Veta rara 198", 2575) rapido(objeto(veta.ids[1]), { { MENA, 3 } }) end)
  REVISA(R.GrupoPorNombre("mineria", "Veta rara 198") ~= nil, "no aprendió su nombre")
  REVISA(n == 3 and (tonumber(R.Personaje().total) or 0) == nodos + 1, "no contó la veta o lo que dio: " .. n)
end)
pasa(20)

PASO("V8: desollar no pasa por este historial", function()
  local antes = R.Personaje().total
  local n = mide(2318, function() lanza("Jabalí", 8613) rapido("Creature-0-1-1-1-1234-000ABD", { { 2318, 2 } }) end)
  REVISA(n == 0 and R.Personaje().total == antes, "la piel se anotó como sacada de un nodo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
