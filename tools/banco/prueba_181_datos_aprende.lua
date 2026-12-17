-- Prueba de la 1.8.1 (equipo de datos, punto 9): Alfa aprende lo que da cada misión de Forever.
--
-- Toxic, 17/12: el saco de dormir (211527) sale de una misión de Forever que no está en ninguna base. Alfa lo aprende
-- del juego (Alfa_Nucleo/Aprende.lua): la ventana de la misión enseña lo fijo y lo de elegir (QUEST_DETAIL y
-- QUEST_COMPLETE), y al entregarla, lo que el juego te pone en las bolsas («Recibes objeto», no «Recibes botín»). Solo
-- lo que las bases no dicen. Desde ahí lo saben AlfaDatos.FuentesDe, AlfaRuta.CadenaDeObjeto y la Enciclopedia (que lo
-- busca con el nombre del juego), y la manada lo comparte (Red g, tipo w: vale con dos lobos). Si nadie lo ha visto, la
-- ficha dice «Aún no sé de dónde sale» con lo que sí sabe (lo que hace, del juego).
PRUEBA_AREA("1.8.1 datos: lo que da cada misión")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ap = N.Aprende
local AD = AlfaDatos
local MN = NS_OF("Alfa_Manada")
local R, Ma = MN and MN.Red, MN and MN.Aprende
local E = NS_OF("Alfa_Enciclopedia")
AD.Cargar()
Ap.Olvidar()

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end
local function guid(tipo, id) return tipo .. "-0-1-2-3-" .. id .. "-00AA" end
rawset(_G, "LOOT_ITEM_PUSHED_SELF", "Recibes objeto: %s.")
rawset(_G, "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "Recibes objeto: %sx%d.")
rawset(_G, "LOOT_ITEM_SELF", "Recibes botín: %s.")

local SACO, ROCA, OTRO, NADIE = 211527, 211528, 211529, 211530
-- El juego conoce los objetos de Forever (sus datos de siempre: tipo y nombre); las bases no.
local info0, nombre0 = C_Item.GetItemInfoInstant, C_Item.GetItemNameByID
C_Item.GetItemInfoInstant = function(id)
  if tonumber(id) and tonumber(id) >= 211527 and tonumber(id) <= 211540 then return id, "Varios", "Otro", "", 134400, 15, 4 end
  return info0(id)
end
C_Item.GetItemNameByID = function(id)
  if tonumber(id) == SACO then return "Saco de dormir" end
  if tonumber(id) and tonumber(id) > 211527 and tonumber(id) <= 211540 then return "Cosa " .. id end
  return nombre0(id)
end
local function enlace(id, nombre) return "|cnIQ1:|Hitem:" .. id .. "::::::::20:1491|h[" .. (nombre or "Algo") .. "]|h|r" end
local QID, NPC = nil, nil
local FIJOS, ELEGIR = {}, {}
local ventana = {
  GetQuestID = function() return QID end,
  UnitGUID = function(u) if u == "npc" then return NPC end return "Player-1-00000001" end,
  UnitName = function() return "Intendente" end,
  UnitIsPlayer = function() return false end,
  InCombatLockdown = function() return false end,
  IsInInstance = function() return false end,
  GetNumQuestRewards = function() return #FIJOS end,
  GetNumQuestChoices = function() return #ELEGIR end,
  GetQuestItemLink = function(tipo, i)
    local id = (tipo == "reward" and FIJOS or ELEGIR)[i]
    if type(id) == "table" then return id.secreto end
    return id and enlace(id) or nil
  end,
  GetRewardXP = function() return 0 end,
  GetRewardMoney = function() return 0 end,
}
local function enLaVentana(fn) con(_G, ventana, fn) end

PASO("QUEST_DETAIL de una misión de Forever: lo fijo y lo de elegir", function()
  REVISA(Ap.AprenderRecompensas ~= nil, "Alfa no aprende lo que da una misión (Ap.AprenderRecompensas)")
  enLaVentana(function()
    QID, NPC, FIJOS, ELEGIR = 990101, guid("Creature", 210101), { SACO }, { 880101, 880102 }
    FIRE_EVENT("QUEST_DETAIL")
  end)
  local m = Ap.Datos().m[990101]
  REVISA(m and m.rw and m.rw[1] == SACO, "no aprendió lo fijo: " .. tostring(m and m.rw and m.rw[1]))
  REVISA(m and m.ch and m.ch[1] == 880101 and m.ch[2] == 880102, "no aprendió lo de elegir")
  local r = Ap.RecompensasDe and Ap.RecompensasDe(SACO) or {}
  REVISA(r.mision and r.mision[1] == 990101, "Ap.RecompensasDe no la da")
  local f = AD.FuentesDe(SACO)
  REVISA(f and f.mision and f.mision[1] == 990101 and f.aprendidas and f.aprendidas[990101], "AlfaDatos.FuentesDe no da la misión aprendida")
  local q = AD.Mision(990101)
  REVISA(q and q.recompensas and q.recompensas[1] and q.recompensas[1].id == SACO, "AlfaDatos.Mision no da lo aprendido que da")
  REVISA(q and q.elegir and #q.elegir == 2, "AlfaDatos.Mision no da lo de elegir")
end)

PASO("una misión que las bases ya saben: no se guarda nada de más", function()
  enLaVentana(function()
    QID, NPC, FIJOS, ELEGIR = 697, guid("Creature", 2789), {}, { 4975, 15104 }
    FIRE_EVENT("QUEST_DETAIL")
  end)
  local m = Ap.Datos().m[697]
  REVISA(not (m and (m.rw or m.ch)), "guardó lo que las bases ya dicen")
end)

PASO("al entregarla: lo que el juego te pone en las bolsas (y nada más)", function()
  enLaVentana(function()
    QID, NPC, FIJOS, ELEGIR = 990102, guid("Creature", 210102), {}, {}
    FIRE_EVENT("QUEST_COMPLETE")
    FIRE_EVENT("QUEST_TURNED_IN", 990102, 0, 0)
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: " .. enlace(OTRO) .. ".")      -- (lo que cae de una criatura, no)
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes objeto: " .. enlace(ROCA, "Roca") .. ".")
  end)
  local m = Ap.Datos().m[990102]
  REVISA(m and m.rw and m.rw[1] == ROCA and #m.rw == 1, "no aprendió lo que te dio al entregarla: " .. table.concat(m and m.rw or {}, ","))
  -- después de la espera, u otra misión de por medio, ya no es de ella
  enLaVentana(function()
    QID = 990103
    FIRE_EVENT("QUEST_TURNED_IN", 990103, 0, 0)
    TIEMPO(Ap.REGALO_SEGUNDOS + 1)
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes objeto: " .. enlace(OTRO) .. ".")
    QID = 990104
    FIRE_EVENT("QUEST_TURNED_IN", 990104, 0, 0)
    QID = 990105
    FIRE_EVENT("QUEST_DETAIL")
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes objeto: " .. enlace(OTRO) .. ".")
  end)
  for _, q in ipairs({ 990103, 990104, 990105 }) do
    local x = Ap.Datos().m[q]
    REVISA(not (x and x.rw), "se lo dio a la " .. q .. " (pasó la espera u otra misión de por medio)")
  end
end)

PASO("un enlace secreto no se lee (ni truena)", function()
  enLaVentana(function()
    QID, NPC, FIJOS, ELEGIR = 990106, guid("Creature", 210106), { { secreto = SECRETO(enlace(OTRO)) } }, {}
    FIRE_EVENT("QUEST_DETAIL")
    FIRE_EVENT("QUEST_TURNED_IN", 990106, 0, 0)
    FIRE_EVENT("CHAT_MSG_LOOT", SECRETO("Recibes objeto: " .. enlace(OTRO) .. "."))
  end)
  local m = Ap.Datos().m[990106]
  REVISA(not (m and m.rw), "leyó un secreto")
end)

PASO("la cadena del saco y la Enciclopedia lo saben", function()
  local Ru = rawget(_G, "AlfaRuta")
  local c = Ru and Ru.CadenaDeObjeto and Ru.CadenaDeObjeto(SACO)
  REVISA(c and c.estado == "listo" and c.mejor and c.mejor.mision == 990101 and c.mejor.aprendido, "la cadena no sabe que la 990101 lo da")
  local rec = E.Base.Item(SACO)
  local hay = false
  for _, s in ipairs(rec and rec.sources or {}) do if s.type == "quest" and s.quest == 990101 then hay = true end end
  REVISA(hay, "la ficha del saco no dice que sale de la misión")
  local vistos = {}
  local c2 = { filaDe = {}, f = nil }
  E.Cat.PonerVistos(c2, function(id) vistos[id] = true return #c2 + 1 end)
  REVISA(vistos[SACO] and vistos[ROCA], "lo aprendido no entra a la búsqueda de la Enciclopedia")
end)

PASO("si nadie lo ha visto: «Aún no sé de dónde sale», con lo que hace", function()
  local f
  con(C_Item, { GetItemSpell = function(id) if id == NADIE then return "Descanso reforzado", 1229451 end end }, function()
    f = E.F.Construir("item", NADIE)
  end)
  local dice = false
  for _, i in ipairs(f and f.insignias or {}) do if i[1] == "Aún no sé de dónde sale" then dice = true end end
  REVISA(f and dice, "la ficha de algo de Forever sin fuente no sale o no lo dice")
  REVISA(f and f.datos and f.datos.filas[1][2] == "Descanso reforzado", "no dice lo que hace")
end)

---------------------------------------------------------------------------
-- La manada (Red g, tipo w)
---------------------------------------------------------------------------
local function llega(texto, quien) FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto, "GUILD", quien, "", "", 0, "") end
R.Escuchar()
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local function msg(cuerpo) return cuerpo .. "|^2|~" .. F end

PASO("Red w: el mensaje, dos lobos y la basura", function()
  REVISA(Ma.Mensaje("w", 990101, { rw = { SACO }, ch = { 880101, 880102 } }) == "1g|w|990101|1|211527|880101|880102",
    "el mensaje: " .. tostring(Ma.Mensaje("w", 990101, { rw = { SACO }, ch = { 880101, 880102 } })))
  con(_G, { IsInGuild = function() return true end }, function()
    llega(msg("1g|w|990120|1|211531"), "Ana-Reino")
    REVISA(not Ap.Datos().m[990120], "un solo lobo bastó")
    llega(msg("1g|w|990120|1|211531"), "Beto-Reino")
    local m = Ap.Datos().m[990120]
    REVISA(m and m.rw and m.rw[1] == 211531 and m.f == 2, "dos lobos no bastaron")
    local malos = Ma.diag.malos
    for _, t in ipairs({ "1g|w|990121|2|211531", "1g|w|990121|1|abc", "1g|w|990121|x|1", "1g|w|990121|0" }) do llega(msg(t), "Ceci-Reino") end
    REVISA(Ma.diag.malos == malos + 4, "la basura no se contó como mala: " .. (Ma.diag.malos - malos))
  end)
end)

PASO("Red w: lo tuyo sale a la hermandad", function()
  local salidos = {}
  con(_G, { IsInGuild = function() return true end }, function()
    con(C_ChatInfo, { SendAddonMessage = function(_, t, c) salidos[#salidos + 1] = { t = t, c = c } end }, function()
      enLaVentana(function()
        QID, NPC, FIJOS, ELEGIR = 990130, guid("Creature", 210130), { 211532 }, {}
        FIRE_EVENT("QUEST_DETAIL")
      end)
      for _ = 1, 40 do Ma.Salir() for _ = 1, 10 do FIRE(R.motor, "OnUpdate", 0.2) end end
    end)
  end)
  local salio = false
  for _, s in ipairs(salidos) do if s.t:find("^1g|w|990130|1|211532") then salio = s.c == "GUILD" end end
  REVISA(salio, "lo que da la misión no salió a la hermandad")
end)

PRUEBA_FIN()
