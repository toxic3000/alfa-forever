-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (revisión de la mejora 30): una misión que el motor no ubica pero los datos de Alfa sí.
--
-- Ir.Cercanas ofrece también misiones sin lugar en Ir.Punto (el lugar sale de los datos de Alfa: quien la recibe o
-- los PNJ que pide). «Seguirla» (aviso de «La más cercana») y «Tus misiones ›» volvían a preguntar a Ir.Punto, que
-- decía «sinLugar»: salía «No sé dónde se hace esa misión: el juego no lo dice.» y no la seguía.
PRUEBA_AREA("1.7.9 seguir lo que solo saben los datos de Alfa")
dofile("tools/banco/ruta170.lua")
local T = R170
AlfaDB = { settings = { ui = { shown = false } } } -- el recuadro cerrado, como lo juega Toxic
local N = T.Entrar()
local K = N.Kit
local Ru = T.Ru
local Ir, Se, Fl = Ru.IrMision, Ru.Seguida, Ru.Flecha

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  local r = avisoAntes(o)
  if type(o) == "table" then avisos[#avisos + 1] = o end
  return r
end
local function dijoNoSe(desde)
  for i = desde + 1, #avisos do
    local o = avisos[i]
    for _, s in ipairs({ o.titulo or "", o.texto or "" }) do
      if type(s) == "string" and s:find("No sé dónde", 1, true) then return s end
    end
  end
  return nil
end

-- Sin lugar en el motor: la que tenga lugar con los datos de Alfa (y otra para seguir primero)
local puntoReal = Ir.Punto
local sinLugar = {}
local function apagar(q) sinLugar[q] = true end
Ir.Punto = function(q, ...)
  if sinLugar[tonumber(q)] then return nil, "sinLugar" end
  return puntoReal(q, ...)
end

local q
PASO("la escena: una misión de tu registro que el motor no ubica pero los datos de Alfa sí", function()
  REVISA(type(Ir.Respaldo) == "function", "no hay lugar de respaldo para seguir (Ir.Respaldo)")
  for _, x in ipairs(T.Vivas()) do
    if x ~= 204 and Ir.Respaldo and Ir.Respaldo(x) then q = x break end
  end
  REVISA(q ~= nil, "ninguna misión del registro tiene lugar en los datos de Alfa")
  print("PRUEBA: misión sin lugar en el motor: " .. tostring(q))
  if q then apagar(q) end
  local p, que = Ir.Punto(q)
  REVISA(p == nil and que == "sinLugar", "la escena no pudo quitarle el lugar")
end)

PASO("«Tus misiones ›» la ofrece y elegirla la sigue (antes: «No sé dónde se hace esa misión»)", function()
  if not q then return end
  local esta
  for _, x in ipairs(Ir.Cercanas({ tope = 20 })) do
    if x.qid == q then esta = x end
  end
  REVISA(esta ~= nil, "las cercanas no la ofrecen")
  REVISA(esta and esta.p and esta.p.map and esta.p.x and esta.p.y, "su lugar no está en un mapa (la flecha no sabría adónde)")
  local antes = #avisos
  local ok = AlfaRuta.LlevameMision(q) RUN_TIMERS(3)
  REVISA(ok == true, "llevarte a ella dijo que no")
  REVISA(Se.Actual() == q, "no la sigue: " .. tostring(Se.Actual()))
  local s = dijoNoSe(antes)
  REVISA(s == nil, "dijo: " .. tostring(s))
  -- desde el menú de la flecha
  Se.Dejar() RUN_TIMERS(2)
  local op
  for _, o in ipairs(Fl.MisionesOpciones()) do
    if type(o.texto) == "string" and o.texto:find(Ru.TituloMision(q), 1, true) then op = o end
  end
  REVISA(op ~= nil, "«Tus misiones ›» no la trae")
  antes = #avisos
  if op then op.valor() RUN_TIMERS(3) end
  REVISA(Se.Actual() == q, "elegirla en «Tus misiones ›» no la siguió: " .. tostring(Se.Actual()))
  REVISA(dijoNoSe(antes) == nil, "elegirla en «Tus misiones ›» dijo que no sabe dónde")
  Se.Dejar() RUN_TIMERS(2)
end)

PASO("«Seguirla» tras entregar la que seguías, cuando la más cercana solo la saben los datos de Alfa", function()
  if not q then return end
  AlfaRuta.LlevameMision(204) RUN_TIMERS(3)
  REVISA(Se.Actual() == 204, "la escena no pudo seguir la misión 204")
  -- todas las demás sin lugar en el motor: la más cercana sale de los datos de Alfa
  for _, x in ipairs(T.Vivas()) do apagar(x) end
  CON(Ru.Cadenas, { Siguientes = function() return {} end }, function()
    T.Terminar(204) RUN_TIMERS(2)
    T.Entregar(204) RUN_TIMERS(3)
  end)
  local c = Se.Cercana and Se.Cercana()
  REVISA(c ~= nil, "al entregarla no sugirió la más cercana")
  if not c then return end
  local p = Ir.Punto(c.qid)
  REVISA(p == nil, "la sugerida sí tenía lugar en el motor (la escena no prueba el respaldo)")
  local antes = #avisos
  local ok = Se.SeguirCercana() RUN_TIMERS(3)
  REVISA(ok == true and Se.Actual() == c.qid, "«Seguirla» no la siguió: " .. tostring(Se.Actual()))
  REVISA(dijoNoSe(antes) == nil, "«Seguirla» dijo que no sabe dónde se hace")
end)

PASO("en la pelea no se usa el respaldo (Ir.Punto dice que esperes)", function()
  REVISA(Ir.ConRespaldo and not Ir.ConRespaldo("combat") and not Ir.ConRespaldo("noEsta") and not Ir.ConRespaldo("dentro"),
    "el respaldo se usa en la pelea, sin la misión o dentro de una mazmorra")
end)

Ir.Punto = puntoReal
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
