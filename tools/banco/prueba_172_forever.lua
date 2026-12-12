-- Prueba de la 1.7.2 (puntos 25, 26 y 27): lo que Alfa aprende de Forever, sin basura y a la vista.
--
--   25: los tótems, las mascotas y el corcho de pescar se anotaban como si vivieran ahí; y una misión aprendida no
--       sabía de qué facción era (se le ofrecía a las dos).
--   26: una misión aprendida no salía en la lista de misiones (AD.Ids, AD.Cada): ni en el color del mapa ni en «Tu
--       ruta»; lo que un personaje ofrece al hablarle no se aprendía si no la abrías; y dos misiones del mismo
--       personaje quedaban como cadena aunque no lo fueran.
--   27: los enemigos de una zona no contaban a las criaturas de Forever que aún no abres.
PRUEBA_AREA("1.7.2 datos de Forever")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ap, AD = N.Aprende, AlfaDatos
REVISA(Ap and Ap.AlOferta and Ap.IdsMisiones, "no aprende lo que ofrecen al hablar ni da la lista de aprendidas")
Ap.Olvidar()
AD.Cargar()

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end
local function guid(tipo, id, extra) return tipo .. "-0-1-2-3-" .. id .. "-" .. (extra or "00AA") end
local GUID, NOMBRE, QID, BANDO, CT, AJENA, PELEA = nil, nil, nil, "Alliance", 7, false, false
local LUGAR = { c = 0, x = -10553, y = -1159 } -- Villa Oscura
local mundo = {
  GetQuestID = function() return QID end,
  UnitGUID = function(u) if u == "npc" or u == "target" or u == "mouseover" then return GUID end return "Player-1-00000001" end,
  UnitName = function() return NOMBRE end,
  UnitIsPlayer = function() return false end,
  UnitPlayerControlled = function() return AJENA end,
  UnitCanAttack = function() return PELEA end,
  UnitCreatureType = function() return "x", CT end,
  UnitLevel = function(u) return u == "player" and 24 or 23 end,
  UnitFactionGroup = function() return BANDO, BANDO end,
  UnitRace = function() return BANDO == "Alliance" and "Human" or "Orc", BANDO == "Alliance" and "Human" or "Orc", BANDO == "Alliance" and 1 or 2 end,
  CheckInteractDistance = function() return true end,
  InCombatLockdown = function() return false end,
  UnitAffectingCombat = function() return false end,
  IsInInstance = function() return false end,
}
local mapa = {
  GetBestMapForUnit = function() return 1431 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  -- (solo lo que está junto a Villa Oscura es del Bosque del Ocaso; lo demás, de otra zona)
  GetMapPosFromWorldPos = function(c, v)
    local x, y = v.x, v.y
    if not x and v.GetXY then x, y = v:GetXY() end
    local cerca = c == LUGAR.c and x and math.abs(x - LUGAR.x) < 60 and math.abs(y - LUGAR.y) < 60
    return cerca and 1431 or 1429, { x = 0.7, y = 0.45, GetXY = function() return 0.7, 0.45 end }
  end,
  GetWorldPosFromMapPos = function() return LUGAR.c, { x = LUGAR.x, y = LUGAR.y, GetXY = function(v) return v.x, v.y end } end,
}
local function enElMundo(fn) con(_G, mundo, function() con(C_Map, mapa, fn) end) end
local function ver(id, nombre, ct, ajena, pelea)
  GUID, NOMBRE, CT, AJENA, PELEA = guid("Creature", id, "V" .. id), nombre, ct or 7, ajena or false, pelea or false
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
end
local function charla(npc, disponibles, activas)
  GUID, NOMBRE, AJENA = guid("Creature", npc), "Alguien", false
  con(C_GossipInfo, { GetAvailableQuests = function() return disponibles or {} end, GetActiveQuests = function() return activas or {} end },
    function() FIRE_EVENT("GOSSIP_SHOW") end)
end
local function tiene(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end

PASO("25: tótems, mascotas y esbirros no se anotan; una criatura de verdad, sí", function()
  enElMundo(function()
    ver(264901, "Tótem de Forever", 11)
    ver(264902, "Perrito", 12)
    ver(264903, "Halcón de alguien", 1, true)
    ver(264904, "Bandido de Forever", 7, false, true)
  end)
  local p = Ap.Datos().p
  REVISA(not p[264901], "anotó un tótem")
  REVISA(not p[264902], "anotó una mascota de compañía")
  REVISA(not p[264903], "anotó al compañero de un cazador")
  REVISA(p[264904] and p[264904][1], "no anotó a la criatura de verdad")
end)

PASO("25: el corcho de pescar no es de ningún lugar, y lo que ya estaba mal se quita al entrar", function()
  enElMundo(function()
    con(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "item:6289" end,
      GetLootSourceInfo = function() return guid("GameObject", 35591, "C1"), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
  end)
  local d = Ap.Datos()
  REVISA(not d.o[35591] and not d.b[-35591], "el corcho quedó como un objeto del mundo")
  d.p[7366] = { ct = 11, f = 1, { 0, 1, 2 } }
  d.p[9936] = { ct = 12, f = 1, { 0, 1, 2 } }
  d.p[9937] = { ct = 12, f = 1, ro = "v", { 0, 1, 2 } }
  d.o[35591], d.b[-35591] = { { 0, 1, 2 } }, { k = 24, [6289] = 9 }
  Ap.Podar()
  REVISA(not d.p[7366] and not d.p[9936] and not d.o[35591] and not d.b[-35591], "lo mal anotado sigue ahí")
  REVISA(d.p[9937] and d.p[264904], "quitó algo que sí era")
end)

PASO("26: lo que un personaje ofrece al hablarle se aprende sin tomarla", function()
  enElMundo(function()
    charla(268, { { questID = 99101, questLevel = 23, title = "x" }, { questID = 99102, questLevel = 24, repeatable = true, title = "x" } },
      { { questID = 99103, isComplete = true, title = "x" }, { questID = 99104, isComplete = false, title = "x" } })
  end)
  local m = Ap.Datos().m
  REVISA(m[99101] and m[99101].d == 268 and m[99101].n == 23, "no aprendió quién la da y su nivel")
  REVISA(m[99101] and m[99101].fa == 1, "no anotó que es de la Alianza: " .. tostring(m[99101] and m[99101].fa))
  REVISA(m[99103] and m[99103].r == 268 and not m[99103].d, "no aprendió quién recibe la que llevas lista")
  REVISA(not m[99104], "aprendió algo de una misión sin terminar (la recibe otro, quizá)")
end)

PASO("26: el saludo con varias misiones (sin charla) también", function()
  enElMundo(function()
    GUID = guid("Creature", 268)
    con(_G, { GetNumAvailableQuests = function() return 1 end, GetAvailableLevel = function() return 22 end,
      GetAvailableQuestInfo = function() return false, 0, false, false, 99105 end }, function() FIRE_EVENT("QUEST_GREETING") end)
  end)
  REVISA(Ap.Datos().m[99105] and Ap.Datos().m[99105].d == 268 and Ap.Datos().m[99105].n == 22, "no aprendió la del saludo")
end)

PASO("26: la lista de misiones trae las aprendidas con lugar, en orden y sin repetirse", function()
  local ids = AD.Ids("misiones")
  REVISA(tiene(ids, 99101), "AlfaDatos.Ids no trae la aprendida")
  REVISA(not tiene(ids, 99102), "trae una que se repite (saldría siempre)")
  REVISA(not tiene(ids, 99103), "trae una que no se sabe quién la da")
  local veces, orden = 0, true
  for i = 1, #ids do if ids[i] == 99101 then veces = veces + 1 end if i > 1 and ids[i] <= ids[i - 1] then orden = false end end
  REVISA(veces == 1 and orden, "repetida o sin orden")
  REVISA(AD.Ids("misiones") == ids, "rehace la lista en cada pregunta")
  local vista, antes = 0, 0
  AD.Cada("misiones", function(q) if q == 99101 then vista = vista + 1 end end)
  REVISA(vista == 1, "AlfaDatos.Cada la da " .. vista .. " veces")
  AD.Cada("misiones", function() antes = antes + 1 return antes == 3 end)
  REVISA(antes == 3, "AlfaDatos.Cada no se detiene cuando se le pide: " .. antes)
  local otra = Ap.IdsMisiones()
  enElMundo(function() charla(268, { { questID = 99106, questLevel = 25, title = "x" } }) end)
  REVISA(Ap.IdsMisiones() ~= otra and tiene(AD.Ids("misiones"), 99106), "una recién aprendida no entra")
end)

PASO("25: a la otra facción no se le ofrece; ni a quien le falta nivel", function()
  local hecha = function() return false end
  REVISA(not AD.Elegible(99101, { nivel = 10, raza = 1, clase = 1, hecha = hecha }), "una de nivel 23 se le ofrece a uno de nivel 10")
  REVISA(AD.Elegible(99101, { nivel = 24, raza = 1, clase = 1, hecha = hecha }), "a un humano no se le ofrece")
  REVISA(not AD.Elegible(99101, { nivel = 24, raza = 2, clase = 1, hecha = hecha }), "se le ofrece a un orco")
  enElMundo(function() BANDO = "Horde" charla(268, { { questID = 99101, questLevel = 23, title = "x" } }) BANDO = "Alliance" end)
  REVISA(Ap.Datos().m[99101].fa == 3 and AD.Elegible(99101, { nivel = 24, raza = 2, clase = 1, hecha = hecha }), "vista por los dos bandos y no es de los dos")
end)

PASO("26: la que eliges de una lista no es «la que sigue»; una de nivel más bajo, tampoco", function()
  enElMundo(function()
    GUID, QID = guid("Creature", 268), 99101
    FIRE_EVENT("QUEST_TURNED_IN", 99101, 10, 10)
    charla(268, { { questID = 99107, questLevel = 30, title = "x" } })
    QID = 99107
    FIRE_EVENT("QUEST_DETAIL")
  end)
  REVISA(Ap.Datos().m[99107] and not Ap.Datos().m[99107].a, "quedó como cadena una elegida de la lista")
  Ap.Datos().m[99108] = { f = 1, d = 268, n = 23, a = 99109 }
  Ap.Datos().m[99109] = { f = 1, d = 268, n = 30 }
  Ap.OlvidarIndices()
  REVISA(#AD.Mision(99108).antes == 0 and not tiene(AD.Siguientes(99109), 99108), "una de nivel 23 «va después» de una de 30")
end)

PASO("26: la aprendida sale en el mapa de misiones por color", function()
  local MM = NS_OF("Alfa_Mundo")
  local Mc = MM and MM.MisionesColor
  REVISA(Mc and Mc.Indexar, "no está el mapa de misiones por color")
  local salio
  enElMundo(function()
    local listo
    Mc.Indexar(function() listo = true end, true)
    for _ = 1, 400 do if listo then break end TIEMPO(0.1) end
    REVISA(listo, "el mapa por color no terminó de armarse")
    for _, e in ipairs(Mc.Lista(1431, 24) or {}) do if e.q == 99105 then salio = true end end -- (la 99101 ya la entregaste arriba)
  end)
  REVISA(salio, "la misión de Forever no sale en el mapa")
  local nueva
  enElMundo(function()
    charla(268, { { questID = 99110, questLevel = 25, title = "x" } })
    for _, e in ipairs(Mc.Lista(1431, 24) or {}) do if e.q == 99110 then nueva = (nueva or 0) + 1 end end
  end)
  REVISA(nueva == 1, "la que te acaban de ofrecer no entra al mapa sin /reload: " .. tostring(nueva))
end)

PASO("25: una de Forever que vino en el paquete sin decir qué pide se sigue aprendiendo", function()
  AD.Agregar("misiones", "99200\t23;18;77;;268;268;;;;;1,0,7")
  if AD.OlvidarIndices then AD.OlvidarIndices() end
  Ap.OlvidarIndices()
  REVISA(AD.Mision(99200) and AD.Mision(99200).nivel == 23, "el banco no la agregó al paquete")
  REVISA(not Ap.MisionEnLasBases(99200), "da por sabida una misión que no dice qué pide")
  REVISA(Ap.MisionEnLasBases(96139), "una completa del paquete no cuenta como sabida")
  REVISA(#AD.ObjetivosDePnj(0) == 0, "el índice tiene un enemigo número 0")
  Ap.Datos().m[99200] = { f = 1, d = 268, r = 268, n = 23, ob = { 1, 264904, 7 } }
  Ap.OlvidarIndices()
  REVISA(AD.Mision(99200).objetivos[2] == 264904, "no usa lo que ya sabes de lo que pide")
  local veces = 0
  for _, q in ipairs(AD.Ids("misiones")) do if q == 99200 then veces = veces + 1 end end
  REVISA(veces == 1, "sale " .. veces .. " veces en la lista")
end)

PASO("27: los enemigos de la zona traen a los de Forever, aunque aún no los abras", function()
  AD.CargarBotin()
  local l
  enElMundo(function() l = AD.EnemigosDeZona(1431) end)
  local hay
  for _, e in ipairs(l or {}) do if e.id == 264904 then hay = e end end
  REVISA(hay and hay.visto, "el bandido de Forever no está entre los enemigos de la zona")
  enElMundo(function() ver(264905, "Vecina amable", 7, false, false) l = AD.EnemigosDeZona(1431) end)
  for _, e in ipairs(l or {}) do REVISA(e.id ~= 264905, "una vecina que no se pelea sale como enemiga") end
end)

PRUEBA_FIN()
