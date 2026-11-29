-- Prueba de la 1.5.0, oleada 3 (B6): tu grupo con Alfa sin el motor
-- (src/Alfa_Manada/Grupo.lua, GrupoPanel.lua, GrupoBotin.lua).
--   El mismo idioma que el Alfa de la 1.4 (1H/1Y/1/1S/1R/1Q/2U) y el paso de la guía propia (3E)
--   Saludo, foto, cambios y lo que llega («Ana 2/8»), su nivel y su paso
--   El panel del grupo (AlfaPartyPanel) y el botín que le falta a alguien (AlfaLootNeeds)
--   Mientras el motor traiga su Party, él manda: AlfaGrupo pasa lo suyo
PRUEBA_AREA("1.5.0 o3b grupo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local MN = NS_OF("Alfa_Manada")
local G = MN.GrupoAlfa

local salidos = {}
local function salio(patron)
  for _, s in ipairs(salidos) do if s[1]:match(patron) and s[2] == "PARTY" then return s[1] end end
  return nil
end

-- Un grupo de dos (Ana y tú), sin el motor.
local function enGrupo(fn, extra)
  local nombres = { party1 = "Ana", player = "Toxic" }
  local un = UnitName
  local campos = {
    IsInGroup = function() return true end, IsInRaid = function() return false end,
    GetNumSubgroupMembers = function() return 1 end,
    UnitName = function(u) if nombres[u] then return nombres[u] end return un(u) end,
    UnitIsConnected = function() return true end,
    UnitIsUnit = function(a, b) return a == b or (nombres[b] and nombres[b] == a) or false end,
    UnitSex = function(u) return u == "party1" and 3 or 2 end,
    Ambiguate = function(s) return s end,
  }
  for k, v in pairs(extra or {}) do campos[k] = v end
  CON(B, { MotorTiene = function() return false end }, function()
    CON(C_ChatInfo, { SendAddonMessage = function(_, t, c) salidos[#salidos + 1] = { t, c } return true end }, function()
      CON(_G, campos, fn)
    end)
  end)
end

local function llega(texto) FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", texto, "PARTY", "Ana") end

PASO("AlfaGrupo y N.Mando existen sin el motor", function()
  REVISA(type(AlfaGrupo) == "table" and AlfaGrupo.Miembros and AlfaGrupo.Progreso and AlfaGrupo.Lista and AlfaGrupo.Necesitan,
    "falta AlfaGrupo (src/Alfa_Manada/Grupo.lua)")
  REVISA(G and G.Codificar and G.Decodificar and G.Aplicar, "falta el núcleo del grupo (M.GrupoAlfa)")
  REVISA(rawget(B, "MotorTiene") == nil or not B.MotorTiene("Rares"), "sin Polestar el puente no se carga: MotorTiene falta o dice que no")
end)

PASO("habla el mismo idioma que el Alfa de la 1.4", function()
  local l = { { q = 33, cuentas = { { 5, 8 }, { 0, 1 } } }, { q = 60, cuentas = false }, { q = 7, cuentas = {} } }
  local m = G.Codificar(l, true, false)
  REVISA(m[1] == "1S|33:5/8,0/1;60:-;7:", "foto mal escrita: " .. tostring(m[1]))
  local P = rawget(Alfa or {}, "Party")
  if P and P.Encode then
    local viejo = P.Encode({ { q = 33, counts = { { 5, 8 }, { 0, 1 } } }, { q = 60, counts = false }, { q = 7, counts = {} } }, true, false)
    REVISA(viejo[1] == m[1], "no coincide con el del motor: " .. tostring(viejo[1]))
  end
  local foto, e, pide = G.Decodificar("1R|33:2/8")
  REVISA(foto == true and pide == true and e[1].q == 33 and e[1].cuentas[1][1] == 2, "no lee un 1R")
  REVISA(G.Decodificar("1Q|") ~= nil and select(3, G.Decodificar("1Q|")) == true, "no lee un 1Q")
  REVISA(G.Decodificar("1|33:1000/8") == nil, "aceptó una cuenta de más")
  local u = G.LeerQuien(G.Quien({ nivel = 12, xp = 40, clase = 1, raza = 2, version = "1.5.0" }))
  REVISA(u and u.nivel == 12 and u.xp == 40 and u.clase == 1 and u.version == "1.5.0", "2U no va y viene")
  local p = G.LeerPaso(G.Paso(3, "a/humano/01"))
  REVISA(p and p.i == 3 and p.guia == "a/humano/01", "3E no va y viene")
  REVISA(G.MasNueva("1.5.0", "1.4.9") and not G.MasNueva("1.4.9", "1.5.0"), "MasNueva compara mal")
end)

PASO("saluda, contesta con su foto y aprende lo de Ana", function()
  local registro = { [60] = { { numFulfilled = 1, numRequired = 3, finished = false } } }
  local QL = {
    GetNumQuestLogEntries = function() return 1, 1 end,
    GetInfo = function(i) if i == 1 then return { questID = 60 } end end,
    GetQuestObjectives = function(q) return registro[q] or {} end,
  }
  local guia = GUIA_FALSA({ id = "a/humano/01", titulo = "Elwynn", vivo = 2, indice = 2,
    pasos = { { texto = "Uno" }, { texto = "Habla con Marshal" } } })
  enGrupo(function()
    G.Olvidar()
    salidos = {}
    G.Aplicar()
    RUN_TIMERS(10)
    REVISA(salio("^1H|"), "no saludó al grupo (1H)")
    REVISA(not salio("^1S|"), "mandó su foto antes de que alguien contestara")
    salidos = {}
    llega("1R|33:2/8")
    RUN_TIMERS(10)
    REVISA(salio("^1S|60:1/3$"), "no contestó con su foto: " .. tostring(salidos[1] and salidos[1][1]))
    REVISA(salio("^2U|"), "no dijo su nivel (2U)")
    REVISA(salio("^3E|2|a/humano/01$"), "no dijo su paso de la guía propia (3E)")
    local pr = AlfaGrupo.Progreso(33)
    REVISA(#pr == 1 and pr[1].nombre == "Ana" and pr[1].cuentas[1][2] == 8, "Progreso(33) no da a Ana 2/8")
    REVISA(AlfaGrupo.Hablo("Ana") and AlfaGrupo.TodosConAlfa(), "no sabe que Ana usa Alfa")
    -- Sus cambios y su nivel
    llega("1|33:5/8")
    llega("2U|14|55|1|2|1.5.0")
    llega("3E|2|a/humano/01")
    llega("2P|abc|guia-del-motor") -- de la guía del motor: se ignora
    RUN_TIMERS(5)
    local m = AlfaGrupo.Miembros()[1]
    REVISA(m and m.quests[33][1][1] == 5 and m.unit and m.unit.nivel == 14, "no aplicó sus cambios ni su nivel")
    local fila = AlfaGrupo.Lista()[1]
    REVISA(fila and fila.nivel == 14 and fila.xp == 55 and fila.paso == "Habla con Marshal", "la fila de Ana no trae nivel, exp. y paso: " .. tostring(fila and fila.paso))
    -- Tu registro cambia: solo el cambio
    salidos = {}
    registro[60] = { { numFulfilled = 2, numRequired = 3, finished = false } }
    FIRE_EVENT("QUEST_LOG_UPDATE")
    RUN_TIMERS(5)
    REVISA(salio("^1|60:2/3$"), "no mandó el cambio de su registro")
    -- El panel del grupo
    local Gp = MN.GrupoPanel
    N.PonerAjuste("party.panel", true)
    Gp.Pintar()
    local F = rawget(_G, "AlfaPartyPanel")
    REVISA(F and F:IsShown(), "el panel del grupo no salió")
    local t = Gp.Filas(AlfaGrupo.Lista())[1]
    REVISA(t and t.nombre:find("Ana") and t.nivel:find("14") and t.paso == "Habla con Marshal", "el panel no pinta la fila de Ana")
    -- Cerrarlo: party.panel en falso
    if F and F.X then F.X:Click() end
    REVISA(N.Ajuste("party.panel") == false and not F:IsShown(), "cerrar el panel no lo dejó cerrado")
    N.PonerAjuste("party.panel", nil)
  end, { C_QuestLog = setmetatable(QL, { __index = C_QuestLog }), AlfaGuia = guia })
end)

PASO("el botín que le falta a Ana y a ti no", function()
  local D = AlfaDatos
  enGrupo(function()
    CON(D, {
      Listo = function() return true end,
      PideObjeto = function(i) return i == 1234 and { 33 } or {} end,
      Mision = function(q) if q == 33 then return { objetivos = { 2, 1234, 8 } } end end,
    }, function()
      CON(N.Cliente, { EnMision = function() return false end }, function()
        local l = AlfaGrupo.Necesitan(1234)
        REVISA(#l == 1 and l[1].nombre == "Ana" and l[1].falta == 3, "no ve que a Ana le faltan 3 (5/8)")
        REVISA(l[1] and AlfaGrupo.TextoNecesita(l[1]):find("3"), "el texto no dice cuántas")
        local Gb = MN.GrupoBotin
        local lineas = Gb.LineasDe("|cffffffff|Hitem:1234::::|h[Costillas]|h|r")
        REVISA(#lineas == 1 and lineas[1]:find("Costillas") and lineas[1]:find("Ana"), "la línea del botín no sale")
      end)
      CON(N.Cliente, { EnMision = function(q) return q == 33 end, ObjetivosMision = function() return { { numFulfilled = 1, numRequired = 8 } } end }, function()
        REVISA(#AlfaGrupo.Necesitan(1234) == 0, "dijo que Ana lo necesita aunque a ti también te falta")
      end)
    end)
  end)
end)

PASO("salir del grupo olvida todo", function()
  enGrupo(function()
    FIRE_EVENT("GROUP_LEFT")
  end, { IsInGroup = function() return false end })
  REVISA(#AlfaGrupo.Miembros() == 0 or G.Motor(), "no olvidó al grupo al salir")
end)

PASO("mientras el motor traiga su Party, él manda", function()
  local P = { Members = function() return { { name = "Beto", quests = { [9] = { { 1, 2 } } } } } end, IsLive = function() return true end, Roster = function() return {} end, Line = function() return nil end, StepLine = function() return nil end }
  CON(B, { MotorTiene = function(p) return p == "Party" end }, function()
    CON(Alfa, { Party = P }, function()
      REVISA(AlfaGrupo.Miembros()[1].name == "Beto", "no pasa lo que sabe el motor")
      REVISA(AlfaGrupo.Progreso(9)[1].nombre == "Beto", "Progreso no lee lo del motor")
      salidos = {}
      FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "1H|1.4.9", "PARTY", "Ana")
      RUN_TIMERS(10)
      REVISA(#salidos == 0, "contestó aunque el motor manda")
    end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
