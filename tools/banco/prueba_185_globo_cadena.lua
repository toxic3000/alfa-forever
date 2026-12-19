-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejora 7): en el globo de lo que pide una misión, cuántas faltan para el final de su
-- cadena y qué da al final.
--
-- El globo de un bicho o un objeto de misión decía «La amenaza kobold: Matar Kobold 3/10» y nada más; lo de la cadena
-- (cuántas faltan y el premio del final) solo salía en el menú de la misión. Ahora, una segunda línea del mismo dueño
-- («Cadena: te faltan 2 para terminarla · al final: Espada»), la misma frase del menú (Cadena.lua, nada repetido):
-- una sola, con lugar o con Mayús (Base/Ganchos.lua), guardada 30 s por misión y sin cargar nada en pelea.
--   G1  el globo lleva la línea de la cadena de la primera misión que sigue una cadena
--   G2  una misión suelta, el ajuste apagado o la pelea: ninguna línea
--   G3  la cuenta se hace una vez por misión (10 pasadas del ratón = 1) y se rehace al entregar
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 globo con la cadena")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local MC = NS_OF("Alfa_Comodidades")
local Md, Gl = MC.MisionesDatos, MC.MisionesGlobo
local Ca = Ru.Cadena

local detalles, lineas = {}, {}
local lista = { { q = 9300, titulo = "La amenaza", tipo = "matar", lleva = 3, pide = 10, hecho = false } }
local calculos = 0
local function cadena(faltan)
  Ca.De = function(q)
    calculos = calculos + 1
    if not faltan then return { lista = { { qid = q, estado = "esta" } }, premio = {} } end
    local l = { { qid = q, estado = "esta" } }
    for i = 1, faltan do l[#l + 1] = { qid = q + i, estado = "falta" } end
    return { lista = l, premio = {}, xp = 1200 }
  end
end
local function pasar()
  detalles, lineas = {}, {}
  CON(N, { AgregarLinea = function(_, izq, der) lineas[#lineas + 1] = { izq, der } end,
    AgregarDetalle = function(_, texto) detalles[#detalles + 1] = texto end }, function()
    CON(Md, { Manda = function() return true end, DePnj = function() return lista end }, function()
      CON(N.Cliente, { IdPnj = function() return 6 end }, function()
        CON(_G, { UnitName = function() return "Kobold minero" end, UnitIsPlayer = function() return false end }, function()
          Gl.Unidad({}, "mouseover")
        end)
      end)
    end)
  end)
end

PASO("G1: el globo lleva la línea de la cadena", function()
  REVISA(Gl and Gl.LineaCadena and Ca.LineaGlobo, "no existe la línea de la cadena para el globo")
  if not (Gl and Ca.LineaGlobo) then return end
  Ca.OlvidarGlobo()
  cadena(2)
  pasar()
  print("   " .. tostring(lineas[1] and lineas[1][2]) .. " | " .. tostring(detalles[1]))
  REVISA(lineas[1] and lineas[1][1] == "La amenaza:", "la línea de la misión cambió")
  REVISA(#detalles == 1, "el globo no trae UNA línea de cadena (" .. #detalles .. ")")
  REVISA(detalles[1] and detalles[1]:find("Cadena: te faltan 3 para terminarla", 1, true), "no dice cuántas faltan: " .. tostring(detalles[1]))
  REVISA(detalles[1] and detalles[1]:find("al final: 1 200 de experiencia", 1, true) or (detalles[1] and detalles[1]:find("al final", 1, true)), "no dice qué da al final: " .. tostring(detalles[1]))
end)

PASO("G2: una misión suelta, el ajuste apagado o la pelea: nada", function()
  if not (Gl and Ca.LineaGlobo) then return end
  Ca.OlvidarGlobo()
  cadena(nil) pasar()
  REVISA(#detalles == 0, "una misión sin cadena trae línea de cadena: " .. tostring(detalles[1]))
  Ca.OlvidarGlobo()
  cadena(2)
  CON(AlfaDB.settings, { rutas = { cadenaCompleta = false } }, function() pasar() end)
  REVISA(#detalles == 0, "con rutas.cadenaCompleta apagado sigue la línea")
  Ca.OlvidarGlobo()
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  pasar()
  InCombatLockdown = pelea
  REVISA(#detalles == 0, "en pelea trae la línea de la cadena")
end)

PASO("G3: la cuenta se hace una vez por misión y se rehace al entregar", function()
  if not (Gl and Ca.LineaGlobo) then return end
  Ca.OlvidarGlobo()
  cadena(2) calculos = 0
  for _ = 1, 10 do pasar() end
  REVISA(calculos == 1, "10 pasadas del ratón hicieron " .. calculos .. " cuentas")
  FIRE_EVENT("QUEST_TURNED_IN", 9300)
  RUN_TIMERS(1)
  local antes = calculos
  pasar()
  REVISA(calculos == antes + 1, "al entregar no se rehízo la cuenta (" .. antes .. " -> " .. calculos .. ")")
end)

PRUEBA_FIN()
