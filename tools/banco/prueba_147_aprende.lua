-- Prueba de la 1.4.7: Alfa aprende Forever (paquete E).
--
-- Lo que Alfa aprende mientras juegas (Alfa_Nucleo/Aprende.lua): quién da y
-- recibe una misión, su nivel, objetivos, experiencia y dinero, la cadena, el
-- botín y los PNJ de Forever; nada con valores secretos, en combate ni dentro
-- de una instancia. AlfaDatos lo da cuando sus bases no lo tienen (fuente =
-- "aprendido"). Y la manada (Alfa_Manada/Aprende.lua, tipo g de la Red): lo
-- de otro lobo vale cuando lo dicen dos distintos; lo tuyo manda; la otra
-- facción no cuenta; frenos por remitente; apagado, nada.
PRUEBA_AREA("1.4.7 aprende")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Ap = N.Aprende
local AD = AlfaDatos
local MN = NS_OF("Alfa_Manada")
local R = MN and MN.Red
local Ma = MN and MN.Aprende

REVISA(Ap and Ap.DeLaManada, "no existe Alfa aprende (N.Aprende)")
REVISA(AD and AD.DeLoAprendido, "AlfaDatos no tiene el gancho de lo aprendido")
REVISA(Ma and Ma.AlMensaje, "La Jauría no comparte lo aprendido (Alfa_Manada/Aprende.lua)")
if not (Ap and AD and Ma) then PRUEBA_FIN() return end
Ap.Olvidar()

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end
-- Como el juego: Tipo-0-servidor-instancia-zona-id-aparición.
local function guid(tipo, id, extra) return tipo .. "-0-1-2-3-" .. id .. "-" .. (extra or "00AA") end

-- Un PNJ delante, en un lugar del mundo (c = 1, x = 1000, y = -500).
local NPC, NOMBRE = nil, nil
local QID = nil
local LUGAR = { c = 1, x = 1000, y = -500 }
local mundo = {
  GetQuestID = function() return QID end,
  UnitGUID = function(u) if u == "npc" or u == "target" or u == "mouseover" then return NPC end return "Player-1-00000001" end,
  UnitName = function(u) return NOMBRE end,
  UnitIsPlayer = function() return false end,
  CheckInteractDistance = function() return true end,
  InCombatLockdown = function() return false end,
  UnitAffectingCombat = function() return false end,
  IsInInstance = function() return false end,
}
local mapa = {
  GetBestMapForUnit = function() return 1411 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  GetWorldPosFromMapPos = function() return LUGAR.c, { x = LUGAR.x, y = LUGAR.y, GetXY = function(v) return v.x, v.y end } end,
  GetMapPosFromWorldPos = function(c, v) return 1411, { x = 0.25, y = 0.75, GetXY = function() return 0.25, 0.75 end } end,
}
local function enElMundo(fn) con(_G, mundo, function() con(C_Map, mapa, fn) end) end

PASO("QUEST_DETAIL: quién da la misión, dónde está y cómo se llama", function()
  enElMundo(function()
    NPC, NOMBRE, QID = guid("Creature", 210001), "Vigía de Forever", 990001
    FIRE_EVENT("QUEST_DETAIL")
  end)
  local m = Ap.Datos().m[990001]
  REVISA(m and m.d == 210001, "no aprendió quién da la misión: " .. tostring(m and m.d))
  local p = Ap.Datos().p[210001]
  REVISA(p and p[1] and p[1][1] == 1 and p[1][2] == 1000 and p[1][3] == -500, "no aprendió dónde está el PNJ")
  REVISA(p and p.n == "Vigía de Forever", "no aprendió su nombre")
  local r = AD.Mision(990001)
  REVISA(r and r.fuente == "aprendido" and r.inicio[1] == 210001, "AlfaDatos.Mision no da lo aprendido")
  local pnj = AD.Pnj(210001)
  REVISA(pnj and pnj.fuente == "aprendido" and pnj.da[1] == 990001, "AlfaDatos.Pnj no da lo aprendido")
  REVISA(AD.Nombre("pnj", 210001) == "Vigía de Forever", "AlfaDatos.Nombre no da el nombre aprendido")
  REVISA(#AD.Mundo(210001) == 1, "AlfaDatos.Mundo no da el lugar aprendido")
end)

PASO("QUEST_ACCEPTED y QUEST_PROGRESS: nivel y objetivos (con el objeto que pide)", function()
  enElMundo(function()
    con(C_QuestLog, {
      GetLogIndexForQuestID = function(q) return q == 990001 and 3 or nil end,
      GetInfo = function(i) return i == 3 and { level = 12 } or nil end,
      GetQuestObjectives = function() return { { type = "monster", numRequired = 8 }, { type = "item", numRequired = 5 } } end,
    }, function()
      FIRE_EVENT("QUEST_ACCEPTED", 990001)
    end)
    QID = 990001
    con(_G, {
      GetNumQuestItems = function() return 1 end,
      GetQuestItemLink = function() return "|cffffffff|Hitem:880001::::|h[Colmillo]|h|r" end,
      GetQuestItemInfo = function() return "Colmillo", 1, 5 end,
    }, function() FIRE_EVENT("QUEST_PROGRESS") end)
  end)
  local m = Ap.Datos().m[990001]
  REVISA(m and m.n == 12, "no aprendió el nivel: " .. tostring(m and m.n))
  local ob = m and m.ob or {}
  REVISA(ob[1] == 1 and ob[3] == 8 and ob[4] == 2 and ob[5] == 880001 and ob[6] == 5,
    "los objetivos no quedaron (matar 8, juntar 5 del 880001): " .. table.concat(ob, ","))
  local de = AD.ObjetivosDeObjeto(880001)
  REVISA(de[1] == 990001, "AlfaDatos.ObjetivosDeObjeto no sabe que la misión pide ese objeto")
end)

PASO("Entregar: quién la recibe, experiencia, dinero y la cadena", function()
  enElMundo(function()
    NPC, NOMBRE, QID = guid("Creature", 210002), "Capitana", 990001
    con(_G, { GetRewardXP = function() return 850 end, GetRewardMoney = function() return 1200 end }, function()
      FIRE_EVENT("QUEST_COMPLETE")
      FIRE_EVENT("QUEST_TURNED_IN", 990001, 850, 1200)
    end)
    -- El mismo PNJ ofrece la siguiente enseguida.
    QID = 990002
    FIRE_EVENT("QUEST_DETAIL")
  end)
  local m = Ap.Datos().m[990001]
  REVISA(m and m.r == 210002 and m.x == 850 and m.o == 1200, "no aprendió quién la recibe, la experiencia o el dinero")
  local b = Ap.Datos().m[990002]
  REVISA(b and b.a == 990001, "no aprendió que 990002 va después de 990001")
  REVISA(AD.Siguientes(990001)[1] == 990002, "AlfaDatos.Siguientes no da la cadena aprendida")
  local rec = AD.ConRol("recibe")
  local hay = false
  for _, id in ipairs(rec) do if id == 210002 then hay = true end end
  REVISA(hay, "AlfaDatos.ConRol(\"recibe\") no tiene al PNJ aprendido")
end)

PASO("Secretos, combate e instancia: no se aprende nada (ni truena)", function()
  local antes = Ap.Cuantos().misiones
  enElMundo(function()
    -- (directo a Alfa aprende: el motor viejo no espera secretos fuera de instancias)
    NPC, NOMBRE, QID = SECRETO(guid("Creature", 210003)), SECRETO("Oculto"), SECRETO(990003)
    Ap.AlDetalle()
    Ap.AlAceptar(nil, SECRETO(990003))
    Ap.AlCompletar()
    Ap.AlEntregar(nil, SECRETO(990003), SECRETO(10), SECRETO(10))
    Ap.AlVerUnidad("target")
    NPC, NOMBRE, QID = guid("Creature", 210004), "En combate", 990004
    con(_G, { InCombatLockdown = function() return true end }, function() FIRE_EVENT("QUEST_DETAIL") end)
    NPC, NOMBRE, QID = guid("Creature", 210005), "En la mazmorra", 990005
    con(_G, { IsInInstance = function() return true, "party" end }, function()
      FIRE_EVENT("QUEST_DETAIL")
      con(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "item:770009" end,
        GetLootSourceInfo = function() return guid("Creature", 210005), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
    end)
    -- Un lugar secreto: la misión sí, el lugar no.
    NPC, NOMBRE, QID = guid("Creature", 210006), "Sin lugar", 990006
    con(C_Map, { GetPlayerMapPosition = function() return { GetXY = function() return SECRETO(0.5), SECRETO(0.5) end } end }, function()
      FIRE_EVENT("QUEST_DETAIL")
    end)
  end)
  local d = Ap.Datos()
  REVISA(not d.m[990003] and not d.p[210003], "aprendió de un valor secreto")
  REVISA(not d.m[990004], "aprendió en combate")
  REVISA(not d.m[990005], "aprendió dentro de una instancia")
  -- 1.7.0 (D3): el botín sí se cuenta dentro de una mazmorra (lo que sueltan sus bichos, «visto por ti»),
  -- pero el lugar no (las coordenadas de dentro son de la instancia).
  REVISA(d.b[210005] and d.b[210005].k == 1 and d.b[210005][770009] == 1, "no contó el botín dentro de la mazmorra (1.7.0)")
  REVISA(not (d.p[210005] and d.p[210005][1]), "guardó un lugar de dentro de una instancia")
  REVISA(d.m[990006] and d.m[990006].d == 210006, "con el lugar secreto no aprendió la misión")
  REVISA(not (d.p[210006] and d.p[210006][1]), "guardó un lugar secreto")
  REVISA(Ap.Cuantos().misiones == antes + 1, "las cuentas no cuadran: " .. Ap.Cuantos().misiones .. " vs " .. (antes + 1))
end)

PASO("LOOT_OPENED: de quién es el botín; un cuerpo cuenta una vez", function()
  enElMundo(function()
    local slots = { "item:770001", "item:770002" }
    local fuentes = { { guid("Creature", 210007, "C1"), 1 }, { guid("GameObject", 660001, "O1"), 1 } }
    con(_G, {
      GetNumLootItems = function() return 2 end,
      GetLootSlotLink = function(i) return slots[i] end,
      GetLootSourceInfo = function(i) return fuentes[i][1], fuentes[i][2] end,
    }, function()
      FIRE_EVENT("LOOT_OPENED")
      FIRE_EVENT("LOOT_OPENED") -- el mismo cuerpo otra vez
    end)
  end)
  local d = Ap.Datos()
  REVISA(d.b[210007] and d.b[210007].k == 1 and d.b[210007][770001] == 1, "el botín del PNJ no quedó (o contó dos veces)")
  REVISA(d.b[-660001] and d.b[-660001][770002] == 1, "el botín del objeto del mundo no quedó")
  REVISA(d.o[660001] and d.o[660001][1], "no aprendió dónde está el objeto del mundo")
  local f = AD.Fuentes(770001)
  REVISA(f and f.fuente == "aprendido" and f.pnj[1] and f.pnj[1].id == 210007 and f.pnj[1].pct == 100, "AlfaDatos.Fuentes no da el botín aprendido")
  local bt = AD.Botin(210007)
  REVISA(bt and bt[1] and bt[1].id == 770001, "AlfaDatos.Botin no da el botín aprendido")
  REVISA(AD.ObjetoMundo(660001) and AD.ObjetoMundo(660001).fuente == "aprendido", "AlfaDatos.ObjetoMundo no da lo aprendido")
end)

PASO("El blanco y los papeles: PNJ de Forever sí, los de las bases no", function()
  enElMundo(function()
    NPC, NOMBRE = guid("Creature", 220001), "Herrera de Forever"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    NPC, NOMBRE = guid("Creature", 300), "Uno de siempre"
    FIRE_EVENT("PLAYER_TARGET_CHANGED")
    NPC, NOMBRE = guid("Creature", 210008), "Tendera"
    FIRE_EVENT("MERCHANT_SHOW")
  end)
  local d = Ap.Datos()
  REVISA(d.p[220001] and d.p[220001].n == "Herrera de Forever" and d.p[220001][1], "no aprendió al PNJ de Forever en el blanco")
  REVISA(not d.p[300], "anotó un PNJ que ya está en las bases")
  REVISA(Ap.Roles(210008).vende, "no aprendió que vende")
  local hay = false
  for _, id in ipairs(AD.ConRol("vende")) do if id == 210008 then hay = true end end
  REVISA(hay, "AlfaDatos.ConRol(\"vende\") no tiene a la tendera aprendida")
end)

---------------------------------------------------------------------------
-- La manada
---------------------------------------------------------------------------
local function llega(texto, quien, canal)
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto, canal or "GUILD", quien, "", "", 0, "")
end
R.Escuchar()
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local OTRA = F == "H" and "A" or "H"
local function msg(cuerpo, faccion) return cuerpo .. "|^2|~" .. (faccion or F) end

PASO("Red: lo de un lobo espera a otro; dos lobos distintos sí", function()
  con(_G, { IsInGuild = function() return true end }, function()
    llega(msg("1g|p|230001|1|100|200"), "Ana-Reino")
    REVISA(not Ap.Datos().p[230001], "un solo lobo bastó para aprender un lugar")
    llega(msg("1g|p|230001|1|102|199"), "Ana-Reino")
    REVISA(not Ap.Datos().p[230001], "el mismo lobo dos veces contó como dos")
    llega(msg("1g|p|230001|1|101|201", OTRA), "Caro-Reino")
    REVISA(not Ap.Datos().p[230001], "contó lo de la otra facción")
    llega(msg("1g|p|230001|1|99|200"), "Beto-Reino")
    local p = Ap.Datos().p[230001]
    REVISA(p and p[1] and p[1][1] == 1 and p.f == 2, "dos lobos distintos no bastaron para aprender el lugar")
    -- Una misión: dos lobos dicen quién la da.
    llega(msg("1g|m|990010|210009||||||"), "Ana-Reino")
    llega(msg("1g|m|990010|210009||||||"), "Beto-Reino")
    local m = Ap.Datos().m[990010]
    REVISA(m and m.d == 210009 and m.f == 2, "dos lobos no bastaron para aprender quién da la misión")
    -- Lo tuyo manda: dos lobos que dicen otra cosa no lo cambian.
    llega(msg("1g|m|990001|999||||||"), "Ana-Reino")
    llega(msg("1g|m|990001|999||||||"), "Beto-Reino")
    REVISA(Ap.Datos().m[990001].d == 210001, "la manada cambió lo que viste tú")
    REVISA(MN.Aprende.diag.malos == 0, "contó como malos mensajes buenos")
  end)
  -- Nada de nombres de jugadores en lo guardado.
  local function buscar(t, prof)
    if prof > 6 then return false end
    for k, v in pairs(t) do
      if (type(k) == "string" and (k:find("Ana") or k:find("Beto"))) or (type(v) == "string" and (v:find("Ana") or v:find("Beto"))) then return true end
      if type(v) == "table" and buscar(v, prof + 1) then return true end
    end
    return false
  end
  REVISA(not buscar(Ap.Datos(), 0), "lo aprendido guarda el nombre de un jugador")
end)

PASO("Red: basura, frenos y apagado", function()
  con(_G, { IsInGuild = function() return true end }, function()
    local malos = Ma.diag.malos
    for _, t in ipairs({ "1g|p|nan|1|1|1", "1g|p|5|1|inf|1", "1g|m|1e9|1", "1g|x|1|2|3", "1g|p|1|0x10|1|1", "1g|m|990011|1|2|500|||" }) do
      llega(msg(t), "Dani-Reino")
    end
    REVISA(Ma.diag.malos == malos + 6, "la basura no se contó como mala: " .. (Ma.diag.malos - malos))
    REVISA(not Ap.Datos().m[990011], "aprendió de un mensaje malo")
    local frenados = Ma.diag.frenados
    for i = 1, Ma.POR_MINUTO + 5 do llega(msg("1g|p|" .. (240000 + i) .. "|1|1|1"), "Eli-Reino") end
    REVISA(Ma.diag.frenados > frenados, "un lobo que manda de más no se frenó")
    N.Set("manada", "aprendeCompartir", false)
    local recibidos = Ma.diag.recibidos
    llega(msg("1g|p|250001|1|1|1"), "Fer-Reino")
    REVISA(Ma.diag.recibidos == recibidos, "apagado, siguió oyendo")
    N.Set("manada", "aprendeCompartir", true)
  end)
end)

PASO("Red: lo tuyo sale a la hermandad (los lugares, unos minutos después)", function()
  local salidos = {}
  con(_G, { IsInGuild = function() return true end }, function()
    con(C_ChatInfo, { SendAddonMessage = function(_, t, c) salidos[#salidos + 1] = { t = t, c = c } end }, function()
      enElMundo(function()
        NPC, NOMBRE, QID = guid("Creature", 210020), "Exploradora", 990020
        FIRE_EVENT("QUEST_DETAIL")
      end)
      for _ = 1, 40 do Ma.Salir() for _ = 1, 10 do FIRE(R.motor, "OnUpdate", 0.2) end end
      local mision, lugar
      for _, s in ipairs(salidos) do
        if s.t:find("^1g|m|990020|210020") then mision = s end
        if s.t:find("^1g|p|210020|") then lugar = s end
      end
      REVISA(mision and mision.c == "GUILD" and mision.t:find("|^2|~" .. F, 1, true), "la misión aprendida no salió a la hermandad con sus marcas")
      REVISA(not lugar, "el lugar salió enseguida (dice dónde estás ahora)")
      NOW = NOW + Ma.ESPERA_LUGAR + 1
      for _ = 1, 40 do Ma.Salir() for _ = 1, 10 do FIRE(R.motor, "OnUpdate", 0.2) end end
      for _, s in ipairs(salidos) do if s.t:find("^1g|p|210020|") then lugar = s end end
      REVISA(lugar, "el lugar no salió después de la espera")
      for _, s in ipairs(salidos) do
        REVISA(not s.t:find("Exploradora", 1, true), "salió el nombre del PNJ (cada quien lo ve en su idioma)")
      end
    end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
