-- Prueba de la 1.5.0 (paquete 1, guías): lo que Rutas sabe de una misión, sin el motor.
--
--   R23  Disponible.lua decide con los datos de Alfa (AlfaDatos.Mision): sin la base
--        de misiones ni el Codex del motor, sigue diciendo qué falta (previas, nivel,
--        otra facción, otra clase).
--   R24  Cadenas.lua: lo que abre una misión sale de AlfaDatos.Siguientes, y la entrega
--        dice «Esta misión abre …».
--   C31  Ligero: un punto de mapa pasa al mundo solo por el juego (C_Map), nunca por los
--        marcos de zona del motor (coordenadas «de la época», marco "e").
-- Falla con HEAD: sin el motor, Disponible y Cadenas no sabían nada («desconocida», vacío).
PRUEBA_AREA("1.5.0 rutas datos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local AD = rawget(_G, "AlfaDatos")

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

-- Un humano guerrero de nivel 1 en Villanorte, sin la base de misiones ni el Codex del motor.
local nivel, raza, clase = 1, 1, 1
local hechas = {}
local function jugar(fn)
  con(_G, { UnitRace = function() return "Humano", "Human", raza end, UnitClass = function() return "Guerrero", "WARRIOR", clase end,
    UnitLevel = function() return nivel end, UnitFactionGroup = function() return raza == 2 and "Horde" or "Alliance" end }, function()
    con(C_QuestLog, { IsQuestFlaggedCompleted = function(q) return hechas[q] == true end, IsOnQuest = function() return false end }, function()
      con(A, { QuestDB = false, Codex = false, Lookup = false }, function()
        if Ru.Disp.Olvidar then Ru.Disp.Olvidar() end
        if Ru.Cadenas.Olvidar then Ru.Cadenas.Olvidar() end
        fn()
      end)
    end)
  end)
end

PASO("los datos de Alfa están", function()
  REVISA(AD and AD.Cargar and AD.Cargar() and AD.Mision(33) ~= nil, "no cargó Alfa_Datos")
end)

PASO("R23: Disponible sin el motor: previas, nivel, facción y clase", function()
  jugar(function()
    local D = Ru.Disp
    local ok, motivo, info = D.Estado(783)
    REVISA(ok == true, "783 (nivel 1, sin previas) no se puede tomar: " .. tostring(motivo))
    ok, motivo, info = D.Estado(33)
    REVISA(not ok and motivo == "previas" and info.faltan and info.faltan[1] == 5261,
      "33 no pide antes 5261: " .. tostring(motivo) .. " " .. tostring(info and info.faltan and info.faltan[1]))
    hechas[5261] = true
    ok, motivo, info = D.Estado(33)
    REVISA(not ok and motivo == "nivel" and info.nivel == 1 or ok, "33 con 5261 hecha: " .. tostring(motivo))
    ok, motivo, info = D.Estado(18)
    hechas[783] = true
    ok, motivo, info = D.Estado(18)
    REVISA(not ok and motivo == "nivel" and info.nivel == 2, "18 a nivel 1 no dice «Disponible a nivel 2»: " .. tostring(motivo) .. " " .. tostring(info and info.nivel))
    REVISA(D.Texto(motivo, info) == "Disponible a nivel 2", "el texto no dice el nivel: " .. tostring(D.Texto(motivo, info)))
    nivel = 2
    REVISA(D.Estado(18) == true, "a nivel 2, 18 no se puede tomar")
    local r = D.Resolver(33)
    REVISA(r.ok and r.cadena[#r.cadena] == 33, "Resolver(33) no arma la cadena")
    -- La 2 es solo de la Horda (razas 178 en Alfa_Datos): para un humano, «otra facción».
    nivel = 30
    ok, motivo = D.Estado(2)
    REVISA(not ok and motivo == "faccion", "una misión de la Horda para un humano no dice «otra facción»: " .. tostring(motivo))
    REVISA(D.Imposible(motivo), "otra facción no es «imposible»")
    nivel = 2
    -- Una de clase: 3101 es solo de guerreros (Alfa_Datos); un mago no.
    local m = AD.Mision(3101)
    if m and m.clases and m.clases > 0 then
      clase = 8
      ok, motivo = D.Estado(3101)
      REVISA(not ok and motivo == "clase", "una misión de guerrero para un mago no dice «clase»: " .. tostring(motivo))
      clase = 1
    end
  end)
  hechas, nivel = {}, 1
end)

PASO("R24: lo que abre una misión, de los datos de Alfa", function()
  jugar(function()
    local Ch = Ru.Cadenas
    local s = Ch.Siguientes(783)
    local en = {}
    for _, q in ipairs(s) do en[q] = true end
    REVISA(en[7] and en[5261] and en[18], "783 no abre 7, 5261 y 18 (AlfaDatos.Siguientes): " .. table.concat(s, ","))
    local t = Ch.Abre(783)
    REVISA(type(t) == "string" and t:find("Esta misión abre", 1, true), "la entrega no dice «Esta misión abre…»: " .. tostring(t))
    REVISA(Ch.Abre(2158) == nil or type(Ch.Abre(2158)) == "string", "Abre de una sin cadena tronó")
  end)
end)

PASO("C31: un punto de mapa al mundo solo por el juego", function()
  local Lg = Ru.Ligero
  REVISA(Lg and type(Lg.Mundo) == "function", "Ligero no tiene su paso al mundo (Lg.Mundo)")
  if not (Lg and Lg.Mundo) then return end
  local Cl = N.Cliente
  -- Los marcos de zona del motor dirían otra cosa: no se usan.
  con(Cl, { MapaAMundo = function() return 9, 1, 1 end }, function()
    con(C_Map, { GetWorldPosFromMapPos = function(ui, v) if ui == 1429 then return 0, { x = -9000, y = -100, GetXY = function() return -9000, -100 end } end end }, function()
      local c, wx, wy = Lg.Mundo(1429, 50, 50)
      REVISA(c == 0 and wx == -9000 and wy == -100, "no pasó por C_Map: " .. tostring(c) .. " " .. tostring(wx))
      REVISA(Lg.Mundo(1429, 50, 50, "e") == nil, "un punto «de la época» se convirtió con los marcos del motor")
      REVISA(Lg.Mundo(9999, 50, 50) == nil, "un mapa que el juego no conoce dio un punto")
    end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
