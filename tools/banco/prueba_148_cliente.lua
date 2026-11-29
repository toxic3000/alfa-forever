-- Prueba de la 1.4.8: lo que Alfa le pregunta al juego (N.Cliente, motor/Alfa/Base/Cliente.lua).
--
-- Alfa deja la «compatibilidad con el cliente» del motor (Compat) y pregunta
-- por su cuenta. Para el jugador nada cambia: cada pregunta da lo mismo que
-- antes (aquí se compara con el motor con las mismas respuestas del juego),
-- un valor secreto del juego (combate, mazmorras) cuenta como «no sé» y nunca
-- truena, y un objeto que el juego todavía no tiene se pide una vez y avisa
-- cuando llega (GET_ITEM_INFO_RECEIVED o ITEM_DATA_LOAD_RESULT, el primero).
PRUEBA_AREA("1.4.8 cliente")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Cl = N.Cliente
local Cp = A.Compat

-- Cambia globales del juego (o campos de una tabla) mientras corre fn, y los devuelve.
local function con(cambios, fn)
  local antes = {}
  for i, c in ipairs(cambios) do
    local t, k, v = c[1], c[2], c[3]
    antes[i] = { t, k, rawget(t, k) }
    rawset(t, k, v)
  end
  local ok, e = pcall(fn)
  for i = #antes, 1, -1 do rawset(antes[i][1], antes[i][2], antes[i][3]) end
  if not ok then error(e, 0) end
end

local function igual(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do if not igual(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

local NOMBRES = { "MisionesDelDiario", "ListaParaEntregar", "EnMision", "MisionHecha", "MisionFallida", "Trivial",
  "NivelMision", "TituloMision", "ObjetivosMision", "EtiquetaObjetivo", "TopeDiario", "PedirMision",
  "Jugador", "Faccion", "RangoOficio", "NombreOficio", "ConoceHechizo", "HechizoDelJugador", "Reputacion", "Hogar",
  "Dinero", "EnCombate", "MapaAMundo", "MundoAMapa", "PosicionJugador", "PosicionEnMapa", "PosicionUnidad",
  "ZonaUnidad", "Continente", "NombreMapa", "NombreMapaJuego", "NombreArea", "Orientacion", "PuedeAbrirMapa",
  "AbrirMapa", "EnInstancia", "MapaInstancia", "EnVuelo", "PedirObjeto", "NombreObjeto", "CalidadObjeto",
  "CuantosObjetos", "EnlaceObjeto", "IconoObjeto", "ObjetoUsable", "IconoHechizo", "EnlaceHechizo",
  "RecargaHechizo", "PedirHechizo", "NombreCompleto", "IdPnj", "SoyYo", "RemitenteEs", "NombreRemitente", "Ahora",
  "Secreto", "Legible", "HayAddon", "Mayus", "Soporta" }

PASO("N.Cliente existe con toda su API", function()
  REVISA(type(Cl) == "table", "no hay N.Cliente (motor/Alfa/Base/Cliente.lua)")
  if type(Cl) ~= "table" then return end
  for _, n in ipairs(NOMBRES) do REVISA(type(Cl[n]) == "function", "falta N.Cliente." .. n) end
  REVISA(type(Cl.OFICIOS) == "table" and Cl.OFICIOS.mining == 186, "falta N.Cliente.OFICIOS")
  REVISA(type(N.ObjetoListo) == "function", "falta N.ObjetoListo (C65)")
  REVISA(rawget(_G, "AlfaBase") and AlfaBase.Cliente == Cl, "N.Cliente no es AlfaBase.Cliente")
end)
if type(Cl) ~= "table" then PRUEBA_FIN() return end

---------------------------------------------------------------------------
-- Misiones: el diario de prueba tiene un encabezado, la 10 (en curso, con un
-- objetivo de matar y uno de suceso), la 12 oculta y la 11 (lista para entregar).
---------------------------------------------------------------------------
local QL = C_QuestLog
local DIARIO = { { isHeader = true, title = "Durotar" }, { questID = 10 }, { questID = 12, isHidden = true }, { questID = 11 } }
local diario = {
  { QL, "GetNumQuestLogEntries", function() return #DIARIO, 3 end },
  { QL, "GetInfo", function(i) return DIARIO[i] end },
  { QL, "IsOnQuest", function(q) return q == 10 or q == 11 or q == 12 end },
  { QL, "IsQuestFlaggedCompleted", function(q) return q == 5 end },
  { QL, "ReadyForTurnIn", function(q) return q == 11 end },
  { QL, "IsComplete", function() return false end },
  { QL, "IsFailed", function(q) return q == 12 end },
  { QL, "GetTitleForQuestID", function(q) return q == 10 and "Lobos hambrientos" or (q == 11 and "" or nil) end },
  { QL, "GetQuestDifficultyLevel", function(q) return q == 10 and 7 or 0 end },
  { QL, "GetTrivialRange", function() return nil end },
  { QL, "GetMaxNumQuestsCanAccept", function() return nil end },
  { QL, "GetQuestObjectives", function(q)
    if q ~= 10 then return {} end
    return { { text = "Lobo muerto: 3/10", type = "monster", finished = false, numFulfilled = 3, numRequired = 10 },
      { text = "Habla con el jefe", type = "event", finished = true, numFulfilled = 0, numRequired = 0 } }
  end },
}

PASO("misiones: lo mismo que el motor", function()
  con(diario, function()
    REVISA(igual(Cl.MisionesDelDiario(), { 10, 11 }), "MisionesDelDiario no dio 10, 11 (sin encabezados ni ocultas)")
    REVISA(igual(Cl.MisionesDelDiario(), Cp.GetLogQuests()), "MisionesDelDiario no da lo mismo que el motor")
    for _, q in ipairs({ 5, 10, 11, 12, 99 }) do
      REVISA(Cl.EnMision(q) == Cp.IsOnQuest(q), "EnMision(" .. q .. ") no es como el motor")
      REVISA(Cl.MisionHecha(q) == Cp.IsQuestCompleted(q), "MisionHecha(" .. q .. ") no es como el motor")
      REVISA(Cl.ListaParaEntregar(q) == Cp.IsQuestReadyForTurnIn(q), "ListaParaEntregar(" .. q .. ") no es como el motor")
      REVISA(Cl.MisionFallida(q) == Cp.IsQuestFailed(q), "MisionFallida(" .. q .. ") no es como el motor")
      REVISA(Cl.TituloMision(q) == Cp.GetQuestTitle(q), "TituloMision(" .. q .. ") no es como el motor")
      REVISA(Cl.NivelMision(q) == Cp.GetQuestLevel(q), "NivelMision(" .. q .. ") no es como el motor")
      REVISA(igual(Cl.ObjetivosMision(q), Cp.GetQuestObjectives(q)), "ObjetivosMision(" .. q .. ") no es como el motor")
    end
    local o = Cl.ObjetivosMision(10)
    REVISA(o and o[2].numRequired == 1 and o[2].numFulfilled == 1, "un objetivo de suceso hecho (0/0) no salió 1/1")
    REVISA(Cl.TopeDiario() == 40 and Cl.TopeDiario() == Cp.GetLogCap(), "TopeDiario sin respuesta del juego no es 40")
    for _, par in ipairs({ { 3, 1 }, { 20, 30 }, { 25, 30 }, { 45, 60 }, { 58, 60 } }) do
      REVISA(Cl.Trivial(par[1], par[2]) == Cp.IsQuestTrivial(par[1], par[2]),
        ("Trivial(%d, %d) no es como el motor"):format(par[1], par[2]))
    end
  end)
  con({ { QL, "GetTrivialRange", function() return 4 end } }, function()
    REVISA(Cl.Trivial(20, 25) == true and Cl.Trivial(21, 25) == false, "Trivial no usa el rango del juego")
  end)
  for _, t in ipairs({ "Lobo muerto: 3/10", "3/10 Lobo muerto", " slain: 0/8", ": 0/1", "Tela de lino: 2/6",
      "Kobold slain: 1/4", "Loup tué |4personnage tué:personnages tués; : 1/4", "Sin cuentas" }) do
    REVISA(Cl.EtiquetaObjetivo(t) == Cp.ObjectiveLabel(t), "EtiquetaObjetivo(«" .. t .. "») no es como el motor: «"
      .. tostring(Cl.EtiquetaObjetivo(t)) .. "» / «" .. tostring(Cp.ObjectiveLabel(t)) .. "»")
  end
end)

PASO("misiones: un secreto cuenta como «no» y no truena", function()
  con({
    { QL, "IsOnQuest", function() return SECRETO(true) end },
    { QL, "IsQuestFlaggedCompleted", function() return SECRETO(true) end },
    { QL, "GetQuestDifficultyLevel", function() return SECRETO(12) end },
    { QL, "GetTitleForQuestID", function() return SECRETO("Secreta") end },
    { QL, "GetNumQuestLogEntries", function() return SECRETO(3) end },
  }, function()
    REVISA(Cl.EnMision(10) == false and Cl.ListaParaEntregar(10) == false, "una respuesta secreta contó como «en la misión»")
    REVISA(Cl.MisionHecha(10) == false, "una respuesta secreta contó como «hecha»")
    REVISA(Cl.NivelMision(10) == nil and Cl.TituloMision(10) == nil, "un nivel o título secreto salió como si se leyera")
    REVISA(igual(Cl.MisionesDelDiario(), {}), "un diario secreto no dio una lista vacía")
  end)
end)

---------------------------------------------------------------------------
-- El jugador
---------------------------------------------------------------------------
PASO("jugador: ficha, oficios, hechizos, reputación, hogar y dinero", function()
  REVISA(igual(Cl.Jugador(), Cp.GetPlayerInfo()), "Jugador no da la misma ficha que el motor")
  local j = Cl.Jugador()
  REVISA(type(j.level) == "number" and j.faction ~= nil and j.name == "Lobato", "la ficha del jugador está incompleta")
  REVISA(Cl.Faccion() == Cp.GetPlayerFaction(), "Faccion no es como el motor")
  con({ { _G, "UnitLevel", function() return SECRETO(30) end }, { _G, "UnitXP", function() return SECRETO(5) end } }, function()
    local s = Cl.Jugador()
    REVISA(s.level == 1 and s.xp == 0, "un nivel secreto no quedó en 1 (ni la experiencia en 0)")
  end)
  local S = {
    GetSkillLineInfoByID = function(id) if id == 186 then return { name = "Minería", rank = 75, maxRank = 150 } end
      return { name = "Algo", rank = 0, maxRank = 0 } end,
  }
  con({ { _G, "C_SkillInfo", S } }, function()
    local r, t = Cl.RangoOficio(186)
    REVISA(r == 75 and t == 150, "RangoOficio(186) no dio 75/150")
    local r2, t2 = Cl.RangoOficio("Mining")
    REVISA(r2 == 75 and t2 == 150, "RangoOficio por nombre («Mining») no dio 75/150")
    REVISA(Cl.RangoOficio(171) == nil, "un oficio sin aprender no dio nil")
    local a, b = Cp.GetSkillRank(186)
    REVISA(a == r and b == t, "RangoOficio no es como el motor")
    REVISA(Cl.NombreOficio(186) == "Minería" and Cl.NombreOficio(186) == Cp.GetSkillLineName(186), "NombreOficio no es como el motor")
  end)
  con({ { _G, "IsPlayerSpell", function(id) return id == 100 end }, { _G, "C_SpellBook", { IsSpellKnown = function(id) return id == 200 end } } }, function()
    REVISA(Cl.HechizoDelJugador(100) == true and Cl.HechizoDelJugador(101) == false, "HechizoDelJugador no lee IsPlayerSpell")
    REVISA(Cl.ConoceHechizo(200) == true and Cl.ConoceHechizo(100) == false, "ConoceHechizo no lee el libro de hechizos")
    REVISA(Cl.ConoceHechizo(200) == Cp.IsSpellKnown(200) and Cl.HechizoDelJugador(100) == Cp.IsPlayerSpell(100), "hechizos: no es como el motor")
  end)
  con({ { _G, "C_Reputation", { GetFactionDataByID = function(id)
    if id == 76 then return { reaction = 5, currentStanding = 1200, currentReactionThreshold = 0, nextReactionThreshold = 6000, name = "Orgrimmar" } end
  end } } }, function()
    local n, v, mi, ma, nom = Cl.Reputacion(76)
    REVISA(n == 5 and v == 1200 and mi == 0 and ma == 6000 and nom == "Orgrimmar", "Reputacion(76) no dio lo del juego")
    REVISA(Cl.Reputacion(1) == nil, "una facción sin datos no dio nil")
  end)
  con({ { _G, "GetBindLocation", function() return "" end } }, function() REVISA(Cl.Hogar() == nil, "un hogar vacío no dio nil") end)
  con({ { _G, "GetBindLocation", function() return "Orgrimmar" end } }, function() REVISA(Cl.Hogar() == "Orgrimmar", "Hogar no dio el lugar") end)
  REVISA(Cl.Dinero() == 123456 and Cl.Dinero() == Cp.GetMoney(), "Dinero no es como el motor")
  con({ { _G, "GetMoney", function() return SECRETO(5) end } }, function() REVISA(Cl.Dinero() == 0, "un dinero secreto no dio 0") end)
end)

---------------------------------------------------------------------------
-- Mapa y posiciones
---------------------------------------------------------------------------
PASO("mapa: posiciones, conversiones y nombres", function()
  local M = C_Map
  local m, x, y = Cl.PosicionEnMapa()
  REVISA(m == 1411 and x == 50 and y == 50, "PosicionEnMapa no dio Durotar 50, 50")
  local m2, x2, y2 = Cp.GetPlayerMapPosition()
  REVISA(m == m2 and x == x2 and y == y2, "PosicionEnMapa no es como el motor")
  con({ { M, "GetWorldPosFromMapPos", function(mapa, v) return 1, { x = 1000 - v.y * 2000, y = 500 - v.x * 1000 } end },
        { M, "GetMapPosFromWorldPos", function() return nil end } }, function()
    local c, wx, wy = Cl.MapaAMundo(1411, 25, 75)
    REVISA(c == 1 and wx == -500 and wy == 250, ("MapaAMundo dio %s %s %s"):format(tostring(c), tostring(wx), tostring(wy)))
    local c2, wx2, wy2 = Cp.MapToWorld(1411, 25, 75)
    REVISA(c == c2 and wx == wx2 and wy == wy2, "MapaAMundo no es como el motor")
    local pc, pwx, pwy = Cl.PosicionJugador()
    REVISA(pc == 1 and pwx == 0 and pwy == 0, "PosicionJugador no es la del mapa llevada al mundo")
    -- Sin la respuesta del juego, con las esquinas del mapa.
    local mx, my = Cl.MundoAMapa(1, -500, 250, 1411)
    REVISA(mx and math.abs(mx - 25) < 0.01 and math.abs(my - 75) < 0.01, "MundoAMapa por las esquinas no volvió a 25, 75")
    local cx, cy = Cp.WorldToMap(1, -500, 250, 1411)
    REVISA(cx and math.abs(cx - mx) < 0.001 and math.abs(cy - my) < 0.001, "MundoAMapa no es como el motor")
    REVISA(Cl.MundoAMapa(2, -500, 250, 1411) == nil, "otro continente no dio nil")
  end)
  -- Los marcos de la época clásica (el puente los lee del motor).
  -- 1.5.0: sin el puente del motor, los pone quien tiene los datos en Cl.MARCOS_ERA (lo propio).
  Cl.MARCOS_ERA[99148] = { c = 1, top = 100, bottom = 0, left = 50, right = -50 }
  local c, wx, wy = Cl.MapaAMundo(99148, 50, 50, "e")
  REVISA(c == 1 and wx == 50 and wy == 0, "MapaAMundo con marco «e» no usó los marcos de la época clásica")
  Cl.MARCOS_ERA[99148] = nil
  -- Zona: desde un mapa chico sube a su zona.
  BANCO_MAPA[99149] = { padre = 1411, tipo = 5, r = { 0.1, 0.2, 0.1, 0.2 } }
  con({ { M, "GetBestMapForUnit", function() return 99149 end } }, function()
    REVISA(Cl.ZonaUnidad("player") == 1411 and Cp.GetUnitZone("player") == 1411, "ZonaUnidad no subió del mapa chico a Durotar")
  end)
  BANCO_MAPA[99149] = nil
  REVISA(Cl.Continente(1411) == 1414, "Continente(Durotar) no es Kalimdor")
  REVISA(Cl.NombreMapaJuego(1411) == "Durotar" and Cl.NombreMapa(1411) == Cp.MapName(1411), "NombreMapa no es como el motor")
  con({ { M, "GetMapInfo", function() return nil end } }, function()
    REVISA(Cl.NombreMapaJuego(1411) == nil, "NombreMapaJuego sin respuesta del juego no dio nil")
    REVISA(Cl.NombreMapa(1411) == Cp.MapName(1411), "NombreMapa sin el juego no usa el mismo respaldo que el motor")
  end)
  con({ { M, "GetAreaInfo", function(id) return id == 14 and "Durotar" or "" end } }, function()
    REVISA(Cl.NombreArea(14) == "Durotar" and Cl.NombreArea(15) == nil, "NombreArea no lee el área")
  end)
  con({ { _G, "GetPlayerFacing", function() return 1.5 end } }, function() REVISA(Cl.Orientacion() == 1.5, "Orientacion no lee el juego") end)
  con({ { _G, "GetPlayerFacing", function() return SECRETO(1.5) end } }, function() REVISA(Cl.Orientacion() == nil, "una orientación secreta no dio nil") end)
  -- Instancias y vuelo
  REVISA(Cl.EnInstancia() == false and Cl.MapaInstancia() == nil, "afuera, EnInstancia no dijo que no")
  con({ { _G, "IsInInstance", function() return true, "party" end }, { _G, "GetInstanceInfo", function() return "Sima", "party", 1, "", 5, 0, false, 389 end } }, function()
    local dentro, tipo = Cl.EnInstancia()
    REVISA(dentro == true and tipo == "party", "EnInstancia no dio «party»")
    REVISA(Cl.MapaInstancia() == 389 and Cp.GetInstanceMapID() == 389, "MapaInstancia no dio el 8.º valor")
  end)
  con({ { _G, "IsInInstance", function() return SECRETO(true), SECRETO("party") end } }, function()
    REVISA(Cl.EnInstancia() == false, "una instancia secreta no contó como afuera")
  end)
  con({ { _G, "UnitOnTaxi", function() return SECRETO(true) end } }, function() REVISA(Cl.EnVuelo() == false, "un vuelo secreto no contó como «no»") end)
  con({ { _G, "UnitOnTaxi", function() return true end } }, function() REVISA(Cl.EnVuelo() == true, "EnVuelo no lee el juego") end)
  -- Abrir el mapa: con el abridor del juego, nunca en combate.
  local abierto
  con({ { M, "OpenWorldMap", function(id) abierto = id end } }, function()
    REVISA(Cl.PuedeAbrirMapa() == true, "PuedeAbrirMapa dijo que no sin mando")
    REVISA(Cl.AbrirMapa(1411) == true and abierto == 1411, "AbrirMapa no usó C_Map.OpenWorldMap")
    abierto = nil
    con({ { _G, "InCombatLockdown", function() return true end } }, function()
      REVISA(Cl.AbrirMapa(1411) == false and abierto == nil, "AbrirMapa abrió el mapa en combate")
    end)
  end)
end)

---------------------------------------------------------------------------
-- Objetos y hechizos
---------------------------------------------------------------------------
PASO("un objeto que no ha llegado: se pide y avisa una vez", function()
  local I = C_Item
  local pedidos, enCache = {}, {}
  con({ { I, "IsItemDataCachedByID", function(id) return enCache[id] == true end },
        { I, "RequestLoadItemDataByID", function(id) pedidos[#pedidos + 1] = id end } }, function()
    local llegadas = {}
    REVISA(Cl.PedirObjeto(14801, function(id, bien) llegadas[#llegadas + 1] = { id, bien } end) == false,
      "PedirObjeto de uno que no está dijo que ya estaba")
    REVISA(N.ObjetoListo(14801, function(id) llegadas[#llegadas + 1] = { id, "segundo" } end) == false, "N.ObjetoListo no espera igual")
    REVISA(#pedidos == 2 and pedidos[1] == 14801, "no se le pidió el objeto al servidor")
    REVISA(#llegadas == 0, "avisó antes de que llegara")
    FIRE_EVENT("GET_ITEM_INFO_RECEIVED", 99999, true)
    REVISA(#llegadas == 0, "avisó con la llegada de otro objeto")
    FIRE_EVENT("ITEM_DATA_LOAD_RESULT", 14801, true)
    REVISA(#llegadas == 2 and llegadas[1][1] == 14801 and llegadas[1][2] == true and llegadas[2][2] == "segundo",
      "al llegar no avisó a los dos que esperaban")
    FIRE_EVENT("GET_ITEM_INFO_RECEIVED", 14801, true)
    REVISA(#llegadas == 2, "avisó dos veces el mismo objeto (los dos eventos)")
    REVISA(Cl.Esperando(14801) == 0, "se quedó esperando después de llegar")
    -- Uno que ya está: al momento.
    enCache[2589] = true
    local ya = false
    REVISA(Cl.PedirObjeto(2589, function() ya = true end) == true and ya, "uno que ya estaba no avisó al momento")
    REVISA(Cl.PedirObjeto(2589) == Cp.RequestItem(2589), "PedirObjeto sin fn no es como el motor")
    -- Llegó mal (el servidor no lo tiene).
    local mal
    Cl.PedirObjeto(55555, function(_, bien) mal = bien end)
    FIRE_EVENT("GET_ITEM_INFO_RECEIVED", 55555, false)
    REVISA(mal == false, "un objeto que no llegó no dijo «false»")
  end)
end)

PASO("objetos y hechizos: nombres, calidad, cuántos, íconos, enlaces y recargas", function()
  local I = C_Item
  con({ { I, "GetItemNameByID", function(id) return id == 2589 and "Tela de lino" or nil end },
        { I, "GetItemInfo", function(id) if id == 2589 then return "Tela de lino", "|cffffffff|Hitem:2589|h[Tela de lino]|h|r", 1 end end },
        { I, "GetItemCount", function(id, banco) return banco and 12 or 7 end } }, function()
    REVISA(Cl.NombreObjeto(2589) == "Tela de lino" and Cl.NombreObjeto(2589) == Cp.GetItemName(2589), "NombreObjeto no es como el motor")
    REVISA(Cl.NombreObjeto(1) == nil, "un objeto sin nombre no dio nil")
    REVISA(Cl.EnlaceObjeto(2589) == Cp.ItemLink(2589) and Cl.EnlaceObjeto(2589):find("Hitem:2589", 1, true), "EnlaceObjeto no es como el motor")
    REVISA(Cl.CuantosObjetos(2589) == 7 and Cl.CuantosObjetos(2589, true) == 12, "CuantosObjetos no cuenta el banco aparte")
    REVISA(Cl.CalidadObjeto(2589) == Cp.GetItemQuality(2589), "CalidadObjeto no es como el motor")
    REVISA(Cl.IconoObjeto(2589) == Cp.ItemIcon(2589), "IconoObjeto no es como el motor")
  end)
  con({ { I, "GetItemNameByID", function() return SECRETO("Secreto") end }, { I, "GetItemCount", function() return SECRETO(3) end } }, function()
    REVISA(Cl.NombreObjeto(2589) == nil and Cl.CuantosObjetos(2589) == 0, "un nombre o una cuenta secreta salió como si se leyera")
  end)
  con({ { C_Spell, "GetSpellCooldown", function(id) if id == 1 then return { startTime = 100, duration = 30 } end
      return { startTime = SECRETO(5), duration = SECRETO(10) } end },
      { C_Spell, "GetSpellTexture", function(id) return id == 1 and 135000 or nil end },
      { C_Spell, "GetSpellLink", function(id) return id == 1 and "|Hspell:1|h[Uno]|h" or nil end } }, function()
    local i, d = Cl.RecargaHechizo(1)
    REVISA(i == 100 and d == 30, "RecargaHechizo no dio la del juego")
    local i2, d2 = Cl.RecargaHechizo(2)
    REVISA(i2 == 0 and d2 == 0, "una recarga secreta no dio 0, 0")
    REVISA(Cl.IconoHechizo(1) == 135000 and Cl.IconoHechizo(1) == Cp.SpellIcon(1), "IconoHechizo no es como el motor")
    REVISA(Cl.EnlaceHechizo(1) == Cp.SpellLink(1) and Cl.EnlaceHechizo(2) == nil, "EnlaceHechizo no es como el motor")
  end)
end)

---------------------------------------------------------------------------
-- Unidades y mensajes (los apellidos de Forever)
---------------------------------------------------------------------------
PASO("unidades: nombre completo, remitentes, PNJ y la hora del servidor", function()
  local function nombre(u) if u == "player" then return "Ana", "Pérez" end if u == "party1" then return "Beto", "Ruiz" end return nil end
  con({ { _G, "UnitName", nombre }, { _G, "UnitNameUnmodified", nombre },
        { _G, "Ambiguate", function(s) return s end }, { _G, "UnitIsUnit", function(a, b) return a == "Ana Pérez" and b == "player" end } }, function()
    local n, primero = Cl.NombreCompleto("player")
    REVISA(n == "Ana Pérez" and primero == "Ana", "NombreCompleto no juntó nombre y apellido: " .. tostring(n))
    local n2, p2 = Cp.UnitFullName("player")
    REVISA(n == n2 and primero == p2, "NombreCompleto no es como el motor")
    REVISA(Cl.NombreRemitente("Ana Pérez-Reino") == "Ana Pérez", "NombreRemitente no quitó el reino")
    REVISA(Cl.NombreRemitente("Ana Pérez-Reino") == Cp.SenderName("Ana Pérez-Reino"), "NombreRemitente no es como el motor")
    REVISA(Cl.SoyYo("Ana Pérez") == true and Cl.SoyYo("Beto Ruiz") == false, "SoyYo no te reconoce")
    REVISA(Cl.SoyYo("Ana Pérez") == Cp.SenderIsMe("Ana Pérez"), "SoyYo no es como el motor")
  end)
  con({ { _G, "UnitName", function() return SECRETO("Ana"), nil end } }, function()
    REVISA(Cl.NombreCompleto("target") == false, "un nombre secreto no dio false")
  end)
  REVISA(Cl.IdPnj("Creature-0-4372-0-17-6-0000123456") == 6, "IdPnj no leyó el GUID")
  REVISA(Cl.IdPnj("Player-1-0001") == nil, "un jugador dio un id de PNJ")
  con({ { _G, "UnitGUID", function(u) return u == "target" and "Creature-0-1-0-1-448-0000000001" or "Player-1-0001" end } }, function()
    REVISA(Cl.IdPnj("target") == 448 and Cl.IdPnj("target") == Cp.GetNpcID("target"), "IdPnj(unidad) no es como el motor")
  end)
  con({ { _G, "UnitGUID", function() return SECRETO("Creature-0-1-0-1-448-0000000001") end } }, function()
    REVISA(Cl.IdPnj("target") == nil, "un GUID secreto dio un id")
  end)
  REVISA(Cl.Ahora() == GetServerTime() and Cl.Ahora() == Cp.Now(), "Ahora no es la hora del servidor")
end)

PASO("varios: secretos, addons, Mayús y lo que el cliente sabe", function()
  REVISA(Cl.Secreto(SECRETO(1)) == true and Cl.Secreto(1) == false and Cl.Secreto(nil) == false, "Secreto no reconoce un secreto")
  REVISA(Cl.Legible(SECRETO(5)) == nil and Cl.Legible(5) == 5, "Legible dejó pasar un secreto")
  REVISA(Cl.HayAddon("Alfa") == Cp.AddOnPresent("Alfa") and Cl.HayAddon("NoExiste148") == false, "HayAddon no es como el motor")
  REVISA(Cl.Mayus() == false, "Mayus dijo que sí sin Mayús")
  con({ { _G, "IsShiftKeyDown", function() return true end } }, function() REVISA(Cl.Mayus() == true, "Mayus no lee la tecla") end)
  for _, f in ipairs({ "skill", "spell", "faction", "explore", "achievement", "otra" }) do
    REVISA(Cl.Soporta(f) == Cp.Supports(f), "Soporta(" .. f .. ") no es como el motor")
  end
end)

PASO("sin el juego (cliente viejo): nada truena", function()
  local quitar = {}
  for _, n in ipairs({ "C_QuestLog", "C_Map", "C_Item", "C_Spell", "C_SkillInfo", "C_Reputation", "GetMoney", "UnitOnTaxi",
      "IsInInstance", "GetPlayerFacing", "GetBindLocation", "C_AddOns", "UnitFactionGroup", "IsPlayerSpell" }) do
    quitar[#quitar + 1] = { _G, n, false }
  end
  con(quitar, function()
    local ok, e = pcall(function()
      Cl.MisionesDelDiario() Cl.EnMision(1) Cl.ListaParaEntregar(1) Cl.ObjetivosMision(1) Cl.TopeDiario() Cl.Trivial(1, 10)
      Cl.Jugador() Cl.RangoOficio(186) Cl.Reputacion(1) Cl.Dinero() Cl.Hogar() Cl.PosicionEnMapa() Cl.MapaAMundo(1, 1, 1)
      Cl.ZonaUnidad("player") Cl.NombreMapa(1) Cl.EnInstancia() Cl.EnVuelo() Cl.PedirObjeto(1, function() end) Cl.NombreObjeto(1)
      Cl.CuantosObjetos(1) Cl.RecargaHechizo(1) Cl.HayAddon("x") Cl.AbrirMapa(1)
    end)
    REVISA(ok, "sin las funciones del juego, N.Cliente tronó: " .. tostring(e))
    REVISA(Cl.TopeDiario() == 40 and Cl.Dinero() == 0 and Cl.EnMision(1) == false, "sin el juego no dio sus respuestas de «no sé»")
  end)
end)

PRUEBA_FIN()
