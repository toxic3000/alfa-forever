-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 7): objetos de misiones ya entregadas que siguen en las bolsas.
--
-- Hasta la 1.8.4 un objeto «de misión» tenía candado automático para siempre y la sugerencia de qué vender nunca lo
-- nombraba: la Cola de jabalí de una misión entregada hace días ocupaba su casilla de por vida. Ahora, si todas las
-- misiones que piden ese objeto ya las entregaste (y ninguna está en tu registro), el candado de «misión» se quita
-- y la sugerencia lo ofrece (a vender si el comerciante lo compra, a tirar si no). Una misión que aún llevas, o que se
-- repite, lo sigue protegiendo.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 objetos de misiones entregadas")
local T = R170
T.Poner({})
local COLA, MISION, PLUMA = 8001, 7777, 8002
T.bolsa[1] = { id = COLA, nombre = "Cola de jabalí", mision = false }
T.bolsa[2] = { id = PLUMA, nombre = "Pluma rara", mision = false }
local N = T.Entrar()
local B = NS_OF("Alfa_Bolsas")
local AD = AlfaDatos
local OBJ = { [COLA] = { "Cola de jabalí", 5 }, [PLUMA] = { "Pluma rara", 0 } }
C_Item.GetItemInfo = function(x)
  local id = tonumber(tostring(x):match("item:(%d+)") or x)
  local o = OBJ[id]
  if not o then return nil end
  return o[1], "|cffffffff|Hitem:" .. id .. "::::::::23:::::|h[" .. o[1] .. "]|h|r", 1, 20, 1, "Misión", "Misión", 1, "", 134400, o[2], 12, 0
end
AD.IndicesListos = function() return true end
AD.PideObjeto = function(id) if id == COLA then return { MISION } end if id == PLUMA then return { MISION, 7778 } end return {} end
local function estado() N.Cliente.Entregadas[MISION] = nil FIRE_EVENT("QUEST_TURNED_IN", 12345) return B.Sugerencias.Estado() end
local function esta(lista, id) for _, g in ipairs(lista or {}) do if g.id == id then return g end end end

PASO("con la misión sin entregar, el objeto sigue protegido", function()
  local e = estado()
  REVISA(not esta(e.vender, COLA) and not esta(e.tirar, COLA), "ofreció una que aún no entregaste")
  REVISA(B.Candado.Auto(COLA, { mision = true }) == "mision", "perdió su candado de misión sin haber entregado")
end)

PASO("entregada: ya no tiene candado y se ofrece a vender", function()
  T.hechas[MISION] = true
  local e = estado()
  local g = esta(e.vender, COLA)
  REVISA(g ~= nil, "la Cola de jabalí de una misión entregada no se ofrece")
  REVISA(g and g.valor == 5, "no dice cuánto vale: " .. tostring(g and g.valor))
  REVISA(B.Candado.Auto(COLA, { mision = true }) == nil, "sigue con su candado de misión")
end)

PASO("si falta otra misión que lo pide (o la llevas), sigue protegido", function()
  -- la Pluma la piden dos: la 7778 no se ha entregado
  local e = estado()
  REVISA(not esta(e.vender, PLUMA) and not esta(e.tirar, PLUMA), "ofreció una que otra misión aún pide")
  REVISA(B.Candado.Auto(PLUMA, { mision = true }) == "mision", "perdió el candado con otra misión sin entregar")
  -- volverla a tomar (se repite) lo protege otra vez
  T.Tomar(MISION) RUN_TIMERS(2)
  e = estado()
  REVISA(not esta(e.vender, COLA), "la volviste a tomar y se sigue ofreciendo")
  REVISA(B.Candado.Auto(COLA, { mision = true }) == "mision", "volvió a tomarla y no tiene candado")
  T.Abandonar(MISION) RUN_TIMERS(2)
end)

PASO("sin valor para el comerciante, solo sirve tirarla", function()
  OBJ[COLA][2] = 0
  T.hechas[MISION] = true
  local e = estado()
  REVISA(esta(e.tirar, COLA) ~= nil, "una sin precio no sale para tirar")
end)

PASO("en pelea nada sobra (los datos no se tocan)", function()
  OBJ[COLA][2] = 5
  local viejo = InCombatLockdown
  InCombatLockdown = function() return true end
  B.Sugerencias.Invalidar()
  N.Cliente.Entregadas[MISION] = nil
  -- (la respuesta se guarda hasta que cambie tu registro: en pelea, sin pregunta nueva)
  FIRE_EVENT("QUEST_REMOVED", 12345)
  REVISA(B.SobraDeMisiones(COLA) == false, "en pelea dijo que sobra")
  InCombatLockdown = viejo
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
