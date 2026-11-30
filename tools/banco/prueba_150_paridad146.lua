-- Prueba de la 1.5.0 (paridad con la 1.4.6, tools/paridad.py y docs/notas-1.5.0/paridad-146.md):
--   1. Al entrar sin guía, Alfa elige la tuya (como la 1.4.6 con «Elegir una guía por mí»): un orco
--      de nivel 23 en Durotar entraba sin guía ni flecha y Hoy decía «Tu guía —». Ahora AlfaGuia abre
--      la que te sugiere (G.Sugerencias) y la flecha va a su primer paso con la ruta desde donde
--      estás. Apagado (behavior.autoSelectGuide = false), nada.
--   2. Para cada facción, raza y nivel (1, 10, 23, 35, 50, 60 y los Celestes): la guía elegida es
--      de tu facción y tu raza, y tu nivel cae en sus niveles.
--   3. La flecha dice el nombre del PNJ («Tabernero Grosk»), no lo que es («Posadero»); mientras el
--      juego trae el nombre va lo que es, y al llegar la flecha se cambia sola.
--   3b. Lo mismo con «Llévame al banco» de Recolección (el banquero de ese lugar, de los datos de Alfa).
-- Falla con HEAD: al entrar no hay guía (G.ElegirPorTi no existe) y la etiqueta se queda en «Posadero».
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
PRUEBA_AREA("1.5.0 paridad 1.4.6")

-- Los nombres de los PNJ llegan tarde, como en el juego: el globo de un PNJ que el juego no
-- conoce viene vacío hasta que el servidor contesta (aquí: hasta `nombresListos`).
local nombresListos = false
local preguntados = {}
C_TooltipInfo = {
  GetHyperlink = function(link)
    local id = tonumber(tostring(link):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
    if not id then return nil end
    preguntados[id] = true
    if not nombresListos then return { lines = {} } end
    return { lines = { { leftText = "Tabernero " .. id } } }
  end,
}

local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local V = N.Viaje
local AD = rawget(_G, "AlfaDatos")
local format = string.format

-- La entrada, a mano (como PRUEBA_ENTRAR, pero mirando el cuadro de la entrada y una pelea):
-- un orco de nivel 23 en Durotar (el banco), sin nada guardado. Nada pesado al entrar: ni
-- la guía ni los datos de Alfa en el cuadro de la entrada, y nada en plena pelea.
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
local enElCuadro = { datos = AD and AD.Listo and AD.Listo(), guia = G and G.Actual() ~= nil }
S.Combate(true)
RUN_TIMERS(10)
local enPelea = { datos = AD and AD.Listo and AD.Listo(), guia = G and G.Actual() ~= nil }
S.Combate(false)
RUN_TIMERS(5)
do
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intro:Hide() end
  local B = rawget(_G, "AlfaBienvenida")
  if type(B) == "table" and B.Pendiente then B.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
end

PASO("1. al entrar sin guía, Alfa elige la tuya y la flecha va a su primer paso", function()
  REVISA(not enElCuadro.datos and not enElCuadro.guia, "en el cuadro de la entrada ya se abrió la guía o se cargaron los datos de Alfa")
  REVISA(not enPelea.datos and not enPelea.guia, "en plena pelea se abrió la guía o se cargaron los datos de Alfa")
  local a = G and G.Actual()
  REVISA(a ~= nil, "un orco de nivel 23 entró sin guía (la 1.4.6 elegía una)")
  local fi = a and G.Ficha(a.id)
  REVISA(fi and fi.faccion == "H" and fi.desde <= 23 and 23 < fi.hasta,
    format("la guía elegida no es para un orco de nivel 23: %s (%s-%s)", tostring(a and a.id), tostring(fi and fi.desde), tostring(fi and fi.hasta)))
  TIEMPO(2) RUN_TIMERS(3)
  local t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "al entrar no hay flecha al paso de la guía")
  local r = V.Ruta()
  REVISA(r and #r >= 1 and (r[1].segundos or 0) + (r[1].resto or 0) > 0, "la flecha no tiene ruta desde donde estás")
  local _, _, label = AlfaRuta.Distancia()
  REVISA(t and label == t.label, "el rastreador no dice la meta de la flecha")
  local ti = a and G.Titulo(a.id)
  REVISA(type(ti) == "string" and ti ~= "" and ti ~= "—", "la guía no tiene título para Hoy: " .. tostring(ti))
end)

PASO("1b. apagado («Elegir una guía por mí»), no elige nada", function()
  REVISA(type(G.ElegirPorTi) == "function", "falta G.ElegirPorTi")
  if not G.ElegirPorTi then return end
  while #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
  RUN_TIMERS(3) TIEMPO(1)
  local t0 = V.DestinoActual()
  REVISA(not (t0 and G.EsMiDestino(t0)), "al cerrar la última guía su flecha se quedó: " .. tostring(t0 and t0.label))
  N.PonerAjuste("behavior.autoSelectGuide", false)
  local id, por = G.ElegirPorTi()
  REVISA(id == nil and por == "apagado" and G.Actual() == nil, "con el ajuste apagado eligió una guía: " .. tostring(id))
  N.PonerAjuste("behavior.autoSelectGuide", true)
  local id2 = G.ElegirPorTi()
  REVISA(id2 ~= nil and G.Actual() ~= nil, "con el ajuste prendido no eligió nada")
  local id3, por3 = G.ElegirPorTi()
  REVISA(id3 == nil and por3 == "abierta", "con una guía abierta eligió otra")
end)

PASO("2. cada facción, raza y nivel: la guía de tu facción, tu raza y tu nivel", function()
  if not G.ElegirPorTi then return end
  local viejo = { UnitRace, UnitFactionGroup, UnitLevel }
  local CASOS = {
    { "Orc", "Horde", "H" }, { "Troll", "Horde", "H" }, { "Tauren", "Horde", "H" }, { "Scourge", "Horde", "H" },
    { "Human", "Alliance", "A" }, { "Dwarf", "Alliance", "A" }, { "Gnome", "Alliance", "A" }, { "NightElf", "Alliance", "A" },
    { "Skyborne", "Horde", "H" }, { "Skyborne", "Alliance", "A" },
  }
  local malas = {}
  for _, c in ipairs(CASOS) do
    for _, nivel in ipairs({ 1, 10, 23, 35, 50, 60 }) do
      UnitRace = function() return c[1], c[1], 1 end
      UnitFactionGroup = function() return c[2], c[2] end
      UnitLevel = function() return nivel end
      while #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
      local id = G.ElegirPorTi()
      local fi = id and G.Ficha(id)
      local bien = fi and fi.faccion == c[3] and (not fi.razas or fi.razas[c[1]])
        and fi.desde <= nivel and (nivel < fi.hasta or (nivel == 60 and fi.hasta == 60))
      if not bien then
        malas[#malas + 1] = format("%s %s %d: %s (%s-%s)", c[1], c[2], nivel, tostring(id), tostring(fi and fi.desde), tostring(fi and fi.hasta))
      end
    end
  end
  UnitRace, UnitFactionGroup, UnitLevel = viejo[1], viejo[2], viejo[3]
  while #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
  G.ElegirPorTi()
  for k = 1, math.min(#malas, 12) do print("  " .. malas[k]) end
  REVISA(#malas == 0, #malas .. " personajes sin la guía que les toca (arriba)")
end)

PASO("3. la flecha dice el nombre del PNJ; mientras llega, lo que es", function()
  nombresListos = false
  SlashCmdList.ALFA("cerca posada")
  TIEMPO(1)
  local t = V.DestinoActual()
  REVISA(t and t.npc, "«/alfa cerca posada» no puso la flecha a un posadero (con su PNJ)")
  local antes = t and t.label
  REVISA(antes == "Posadero", "mientras llega el nombre, la flecha no dice «Posadero»: " .. tostring(antes))
  REVISA(t and preguntados[t.npc], "no se le preguntó al juego por el nombre del PNJ")
  -- (el servidor tarda: la cola de AlfaDatos ya se rindió; la flecha vuelve a mirar)
  nombresListos = true
  for _ = 1, 8 do TIEMPO(1) end
  t = V.DestinoActual()
  local esperado = t and t.npc and ("Tabernero " .. t.npc)
  REVISA(t and t.label == esperado, format("al llegar el nombre la flecha sigue diciendo %s (esperado %s)", tostring(t and t.label), tostring(esperado)))
  local flecha = rawget(_G, "AlfaNavArrow")
  REVISA(flecha and S.Hay(S.Textos(flecha), esperado or "?"), "la flecha a la vista no dice el nombre: " .. table.concat(flecha and S.Textos(flecha) or {}, " | "))
  local v = V.ViajeActual and V.ViajeActual()
  REVISA(not v or v.name == esperado, "el viaje sigue con el nombre de antes: " .. tostring(v and v.name))
  -- ya sabido: el nombre va desde el principio
  V.Soltar()
  SlashCmdList.ALFA("cerca posada")
  TIEMPO(1)
  t = V.DestinoActual()
  REVISA(t and t.label == ("Tabernero " .. tostring(t.npc)), "con el nombre ya sabido la flecha no lo dijo de una vez: " .. tostring(t and t.label))
  V.Soltar()
end)

PASO("3b. «Llévame al banco» de Recolección también dice el nombre del banquero", function()
  local Ll = NS_OF("Alfa_Recoleccion") and NS_OF("Alfa_Recoleccion").Llevar
  REVISA(Ll and Ll.IrServicio, "falta Recolección (Llevar.IrServicio)")
  if not (Ll and Ll.IrServicio) then return end
  local ok, por = Ll.IrServicio("banco", "Banco")
  REVISA(ok, "no puso la flecha al banco: " .. tostring(por))
  local t = V.DestinoActual()
  REVISA(t and t.npc, "la flecha al banco no sabe qué banquero es")
  for _ = 1, 4 do TIEMPO(1) end
  t = V.DestinoActual()
  REVISA(t and t.npc and t.label == ("Tabernero " .. t.npc), "la flecha al banco no dice el nombre del banquero: " .. tostring(t and t.label))
  V.Soltar()
end)

PRUEBA_FIN()
