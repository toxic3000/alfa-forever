-- Prueba de la 1.5.0 (oleada 3, B1): el olfato de raros de Alfa, sin el motor.
--
-- Sin Polestar en el armado, nadie veía los raros: ni la tarjeta, ni el botón
-- de raros, ni Lya ni La Jauría se enteraban. Ahora Alfa_Nucleo/Raros.lua los
-- ve por su cuenta (viñetas, placas, objetivo y ratón) con los mismos ajustes
-- y mensajes; mientras el motor siga cargado, calla. Se revisa: que no salga
-- doble con el motor, el aviso de un raro en el objetivo y su historial, la
-- espera de la pelea, el tesoro de una viñeta con su lugar, lo ignorado, el
-- fundador una vez al día, un nombre secreto, la copia de lo del motor
-- (migración 7, nunca borra) y los pines de raros y tesoros.
PRUEBA_AREA("1.5.0 raros propios")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local R = rawget(_G, "AlfaRaros")

PASO("existe el olfato propio", function()
  REVISA(type(R) == "table" and type(R.Avistar) == "function", "falta AlfaRaros (Alfa_Nucleo/Raros.lua)")
end)
if type(R) ~= "table" then PRUEBA_FIN() return end

-- Lo que el juego deja ver, simulado: una unidad en el objetivo y viñetas.
local unidad = {}
local function ver(u) return unidad[u] end
local JUEGO = {
  UnitExists = function(u) if u == "player" then return true end return ver(u) ~= nil end,
  UnitGUID = function(u) if u == "player" then return "Player-1-0001" end local x = ver(u) return x and x.guid end,
  UnitName = function(u) if u == "player" then return "Lobato", nil end local x = ver(u) return x and x.name, nil end,
  UnitIsDead = function(u) local x = ver(u) return x and x.dead or false end,
  UnitIsPlayer = function(u) if u == "player" then return true end local x = ver(u) return x and x.jugador or false end,
  UnitPlayerControlled = function(u) local x = ver(u) return x and x.jugador or false end,
  UnitClassification = function(u) local x = ver(u) return x and x.clase or "normal" end,
  UnitLevel = function(u) local x = ver(u) return x and x.nivel or 23 end,
  UnitFactionGroup = function(u) local x = ver(u) return (x and x.faccion) or "Horde", "Horda" end,
  UnitIsUnit = function(a, b) return a == b end,
}
local vinetas = {}
local VIN = {
  GetVignettes = function() local t = {} for g in pairs(vinetas) do t[#t + 1] = g end return t end,
  GetVignetteInfo = function(g) return vinetas[g] end,
  GetVignettePosition = function(g, mapa)
    local v = vinetas[g]
    if v and mapa == 1411 then return { x = 0.42, y = 0.55 } end
    return nil
  end,
}

local avisos, cerca = {}, 0
N.Escuchar("RARE_SPOTTED", function(a) avisos[#avisos + 1] = a end)
N.Escuchar("RARE_NEARBY", function() cerca = cerca + 1 end)

-- El motor del banco también olfatea con los mismos eventos: aquí se le calla.
local Rm = A and A.Rares
local CALLA = {}
if type(Rm) == "table" then
  CALLA = { Sighting = function() return "skip", "prueba" end, FounderSighting = function() return "skip", "prueba" end }
end
local function sinMotor(fn)
  local B = AlfaBase
  CON(B, { MotorTiene = function(p) return p ~= "Rares" and p ~= nil and rawget(A or {}, p) ~= nil end }, function()
    CON(Rm or {}, CALLA, function()
      CON(_G, JUEGO, function()
        CON(_G, { C_VignetteInfo = VIN }, fn)
      end)
    end)
  end)
end

PASO("con el motor cargado, Alfa calla (nada sale doble)", function()
  -- puente 1.5.0: sin Polestar no hay Puente.lua; «el motor sigue» se simula.
  CON(AlfaBase, { MotorTiene = function(p) return p == "Rares" end }, function()
  REVISA(R.Activo() == false, "con el módulo de raros del motor, AlfaRaros.Activo() debía dar false")
  local antes = #avisos
  CON(_G, JUEGO, function()
    unidad.target = { guid = "Creature-0-1-0-1-61-00001", name = "Thuros Dedoságil", clase = "rare", nivel = 10 }
    local acc, mot = R.Avistar({ source = "target", kind = "rare", id = 61, name = "Thuros Dedoságil", classification = "rare" })
    REVISA(acc == "skip" and mot == "motor", "con el motor, Alfa también avisó (" .. tostring(acc) .. ")")
  end)
  REVISA(#avisos == antes, "salió un aviso doble")
  end)
end)

PASO("un raro en tu objetivo: aviso, historial y «cerca»", function()
  sinMotor(function()
    REVISA(R.Activo() == true, "sin el motor, AlfaRaros debía estar activo")
    R.Conectar()
    local oidos = R.Oidos()
    REVISA(oidos.vin1 and oidos.pelea, "faltan los oídos de las viñetas y del fin de la pelea")
    unidad.target = { guid = "Creature-0-1-0-1-61-00001", name = "Thuros Dedoságil", clase = "rare", nivel = 10 }
    local antes = #avisos
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    TIEMPO(0.1)
    REVISA(#avisos == antes + 1, "al seleccionar un raro no salió el aviso (" .. (#avisos - antes) .. ")")
    local a = avisos[#avisos] or {}
    REVISA(a.kind == "rare" and a.name == "Thuros Dedoságil" and a.inSight and a.source == "target",
      "el aviso no dice el raro a la vista: " .. tostring(a.kind) .. " " .. tostring(a.name))
    local h = R.Historial()
    local e = h["rare:61"]
    REVISA(e and e.n == 1 and e.alerted and e.level == 10, "el historial no anotó al raro")
    local d = AlfaNucleoDB and AlfaNucleoDB.raros
    REVISA(d and d.historial and d.historial.Forever and d.historial.Forever["rare:61"] == e,
      "el historial propio no vive en AlfaNucleoDB.raros.historial[reino]")
    local l = R.Cerca()
    REVISA(l[1] == "Thuros Dedoságil", "el botón de raros no lo tendría cerca")
    REVISA(cerca > 0, "no se avisó RARE_NEARBY")
  end)
end)

PASO("el mismo raro otra vez: se anota, no se vuelve a avisar (10 min)", function()
  sinMotor(function()
    local antes = #avisos
    local acc, mot = R.Avistar({ source = "target", kind = "rare", id = 61, name = "Thuros Dedoságil", classification = "rare" })
    REVISA(acc == "record" and mot == "cooldown", "el segundo avistamiento dio " .. tostring(acc) .. "/" .. tostring(mot))
    REVISA(#avisos == antes, "se avisó dos veces")
    REVISA(R.Historial()["rare:61"].n == 2, "no contó la segunda vez")
  end)
end)

PASO("en una pelea espera y avisa al terminar", function()
  sinMotor(function()
    local antes = #avisos
    CON(_G, { InCombatLockdown = function() return true end }, function()
      local acc = R.Avistar({ source = "nameplate", kind = "rare", id = 62, name = "Gruff", classification = "rareelite" })
      REVISA(acc == "hold", "en combate debía esperar, dio " .. tostring(acc))
    end)
    REVISA(#avisos == antes, "avisó en plena pelea")
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    REVISA(#avisos == antes + 1 and avisos[#avisos].name == "Gruff" and avisos[#avisos].elite,
      "al terminar la pelea no salió el aviso que esperaba")
  end)
end)

PASO("un tesoro de una viñeta: con su lugar y a cuánto está", function()
  sinMotor(function()
    vinetas["V-1"] = { objectGUID = "GameObject-0-1-0-1-2843-0001", name = "Cofre viejo", onMinimap = true, isDead = false }
    local antes = #avisos
    CON(_G, { C_Map = setmetatable({ GetBestMapForUnit = function() return 1411 end }, { __index = C_Map }) }, function()
      R.Vineta("V-1")
    end)
    local a = avisos[#avisos]
    REVISA(#avisos == antes + 1 and a.kind == "treasure" and a.id == 2843, "la viñeta del tesoro no avisó")
    REVISA(a and a.map == 1411 and math.abs((a.x or 0) - 42) < 0.01 and math.abs((a.y or 0) - 55) < 0.01,
      "el tesoro no lleva su lugar exacto: " .. tostring(a and a.map) .. " " .. tostring(a and a.x))
    REVISA(R.Historial()["treasure:2843"] ~= nil, "el tesoro no quedó en el historial")
    vinetas["V-1"] = nil
  end)
end)

PASO("lo ignorado no avisa", function()
  sinMotor(function()
    R.Ignorar("rare:63", true)
    local acc, mot = R.Avistar({ source = "target", kind = "rare", id = 63, name = "Otro", classification = "rare" })
    REVISA(acc == "skip" and mot == "ignored", "un raro ignorado dio " .. tostring(acc))
    R.Ignorar("rare:63", false)
    REVISA(not R.Ignorado("rare:63"), "no se quitó de lo ignorado")
  end)
end)

PASO("un nombre secreto no truena y el raro se anota por su número", function()
  sinMotor(function()
    unidad.mouseover = { guid = "Creature-0-1-0-1-64-00009", name = SECRETO("Escondido"), clase = "rare", nivel = 12 }
    local ok, e = pcall(R.Unidad, "mouseover", "mouseover")
    REVISA(ok, "un nombre secreto tronó: " .. tostring(e))
    local h = R.Historial()["rare:64"]
    REVISA(h ~= nil and h.name == nil, "el raro de nombre secreto no se anotó por su número")
    unidad.mouseover = nil
  end)
end)

PASO("el fundador cerca: un aviso, luego no otra vez ese día", function()
  sinMotor(function()
    local antes = #avisos
    unidad.target = { guid = "Player-1-0099", name = "Toxic Darunia", jugador = true, faccion = "Alliance" }
    R.Unidad("target", "target")
    local a = avisos[#avisos]
    REVISA(#avisos == antes + 1 and a.kind == "founder" and a.enemy == true, "no avisó del fundador")
    REVISA(type(N.Datos("raros").fundadorEn) == "number", "no guardó cuándo avisó del fundador")
    TIEMPO(5)
    R.Unidad("target", "target")
    REVISA(#avisos == antes + 1, "avisó del fundador dos veces")
    unidad.target = nil
  end)
end)

PASO("migración 7: copia lo del motor sin borrarlo ni pisar lo nuevo", function()
  AlfaDB.rares = AlfaDB.rares or {}
  AlfaDB.rares.history = AlfaDB.rares.history or {}
  AlfaDB.rares.history.Forever = AlfaDB.rares.history.Forever or {}
  local viejo = AlfaDB.rares.history.Forever
  viejo["rare:500"] = { kind = "rare", id = 500, name = "Viejo del motor", t = 10, n = 3 }
  viejo["rare:61"] = { kind = "rare", id = 61, name = "Más viejo", t = 1, n = 1 }
  AlfaDB.rares.history.OtroReino = { ["rare:7"] = { kind = "rare", id = 7, t = 5 } }
  AlfaDB.rares.founderAt = 4102444800
  AlfaCharDB = AlfaCharDB or {}
  AlfaCharDB.flightTimes = { ["12>4"] = 95, ["orgrimmar>la encrucijada"] = 140 }
  AlfaCharDB.flightNow = { from = 12, to = 4, started = 1700000000 }
  local nuevoAntes = N.Datos("raros").historial.Forever["rare:61"]
  local raros, vuelos = R.TraerDelMotor(AlfaDB)
  local h = N.Datos("raros").historial
  REVISA(h.Forever["rare:500"] and h.Forever["rare:500"].name == "Viejo del motor", "no se copió un raro del motor")
  REVISA(h.Forever["rare:500"] ~= viejo["rare:500"], "se copió la misma tabla (debía ser una copia)")
  REVISA(h.Forever["rare:61"] == nuevoAntes, "lo de Alfa, más nuevo, quedó pisado por lo viejo del motor")
  REVISA(h.OtroReino and h.OtroReino["rare:7"], "no se copió el historial de otro reino")
  REVISA(N.Datos("raros").fundadorEn == 4102444800, "no se copió cuándo se vio al fundador")
  REVISA(viejo["rare:500"] and AlfaDB.rares.founderAt == 4102444800, "se borró lo del motor (solo se copia)")
  local v = N.DatosPersonaje("vuelos")
  REVISA(v.tiempos and v.tiempos["12>4"] == 95 and v.tiempos["orgrimmar>la encrucijada"] == 140,
    "no se copiaron los tiempos de vuelo a AlfaNucleoCharDB.vuelos.tiempos")
  REVISA(v.ahora and v.ahora.from == 12 and v.ahora ~= AlfaCharDB.flightNow, "no se copió el vuelo en curso")
  REVISA(AlfaCharDB.flightTimes["12>4"] == 95, "se borraron los tiempos de vuelo del motor")
  v.tiempos["12>4"] = 90
  R.TraerDelMotor(AlfaDB)
  REVISA(v.tiempos["12>4"] == 90, "una segunda copia pisó un tiempo que Alfa ya había medido")
  REVISA(raros >= 2 and vuelos == 2, "la cuenta de lo copiado no cuadra: " .. tostring(raros) .. "/" .. tostring(vuelos))
end)

PASO("La Jauría y la Enciclopedia leen el historial propio", function()
  sinMotor(function()
    local U = NS_OF("Alfa_Manada").U
    if U and U.HistorialRaros then
      local h = U.HistorialRaros()
      REVISA(h and h["rare:500"], "La Jauría no lee el historial de Alfa")
    end
  end)
end)

PASO("pines de raros y tesoros (sin el motor)", function()
  local RP = NS_OF("Alfa_Mundo").RarosPines
  REVISA(RP and RP.Pines, "falta Alfa_Mundo/RarosPines.lua")
  if not RP then return end
  local h = { ["treasure:9"] = { kind = "treasure", id = 9, name = "Cofre", map = 1411, x = 30, y = 40, t = 0 },
    ["rare:61"] = { kind = "rare", id = 61, name = "Visto", map = 1411, t = 0 } }
  local raros = { { id = 70, name = "Del dato", level = 8, puntos = { { x = 10, y = 10 }, { x = 10.5, y = 10.4 }, { x = 60, y = 60 } } } }
  local tes = RP.Pines("treasure", 1411, { historial = h, ahora = 100 })
  REVISA(#tes == 1 and tes[1].x == 30 and tes[1].icon == "map:treasure", "el tesoro visto no sale en el mapa")
  local rr = RP.Pines("rare", 1411, { raros = raros, historial = h, ahora = 100 })
  REVISA(#rr == 2, "los puntos juntos de un raro debían ir en un pin (" .. #rr .. ")")
  local gris = RP.Pines("rare", 1411, { raros = raros, historial = h, ahora = 100, gris = 9 })
  REVISA(#gris == 0, "«ocultar los grises» no quitó un raro gris")
  sinMotor(function()
    N.PonerAjuste("rares.worldTreasures", true)
    CON(NS_OF("Alfa_Mundo").Descubrir or {}, { Zona = function() return 1411 end }, function() RP.Refrescar() end)
    REVISA(N.Pines.Lista("rares.treasure") ~= nil, "con el ajuste prendido no se puso la capa de tesoros")
    N.PonerAjuste("rares.worldTreasures", false)
    CON(NS_OF("Alfa_Mundo").Descubrir or {}, { Zona = function() return 1411 end }, function() RP.Refrescar() end)
    REVISA(N.Pines.Lista("rares.treasure") == nil, "al apagarlo la capa de tesoros siguió")
  end)
end)

PASO("la tarjeta pide su sonido a Alfa", function()
  local Tj = AlfaBase.Tarjeta
  REVISA(Tj and type(Tj.PedirSonido) == "function", "la tarjeta de raros no tiene PedirSonido")
end)

PASO("puente 1.5.0: sin ns.Rares las pruebas viejas tienen la tarjeta y el fundador de Alfa", function()
  CON(NS_OF("Alfa"), { Rares = CON_NADA }, function()
    local Rr = RAROS_MOTOR()
    REVISA(Rr.Toast and Rr.Toast.Show == AlfaBase.Tarjeta.Mostrar, "sin el motor no hay tarjeta de raros para las pruebas viejas")
    REVISA(Rr.FOUNDER == "Toxic Darunia" and Rr.IsFounder("Toxic Darunia-Reino"), "sin el motor no se reconoce al fundador")
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
