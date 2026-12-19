-- Batería de la 1.8.8: un grupo de 5 donde dos usan Alfa y dos no (src/Alfa_Manada/Grupo.lua, GrupoPanel.lua).
--   * los mensajes que llegan y los que no: solo por PARTY, solo cuando alguien contestó, sin mandarle nada «a» quien no usa Alfa
--   * basura, un desconocido que no es de tu grupo, mensajes repetidos y 20 cambios de grupo seguidos: sin un error ni un aviso de más
--   * quien no usa Alfa se dice una vez («Sin Alfa: Caro, Dani») y deja de decirse cuando contesta o se va
--   * 15 minutos sin tocar nada: 0 mensajes del grupo (la Red de La Jauría lleva sus mensajes de presencia aparte)
--   * M12: AlfaGrupo.SinAlfa()
PRUEBA_AREA("1.8.8 grupo de 5 con y sin Alfa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local MN = NS_OF("Alfa_Manada")
local G = MN.GrupoAlfa

local salidos, prints, chat = {}, 0, 0
local function salio(patron) local n = 0 for _, s in ipairs(salidos) do if s[1]:match(patron) then n = n + 1 end end return n end
local function aCanalesQueNo()
  local n = 0
  for _, s in ipairs(salidos) do if s[2] ~= "PARTY" then n = n + 1 end end
  return n
end
local imprimir = N.Imprimir
N.Imprimir = function(...) prints = prints + 1 return imprimir(...) end
SendChatMessage = function() chat = chat + 1 end

local miembros = { "Ana", "Beto", "Caro", "Dani" }
local function nombres()
  local t = { player = "Toxic" }
  for i, n in ipairs(miembros) do t["party" .. i] = n end
  return t
end
local function enGrupo(fn)
  local nm = nombres()
  local un = UnitName
  local campos = {
    IsInGroup = function() return #miembros > 0 end, IsInRaid = function() return false end,
    GetNumSubgroupMembers = function() return #miembros end, GetNumGroupMembers = function() return #miembros + 1 end,
    UnitName = function(u) if nm[u] then return nm[u] end return un(u) end,
    UnitIsConnected = function() return true end,
    UnitIsUnit = function(a, b) return a == b or (nm[b] and nm[b] == a) or false end,
    UnitSex = function(u) return u == "player" and 2 or 3 end,
    Ambiguate = function(s) return s end,
  }
  CON(B, { MotorTiene = function() return false end }, function()
    CON(C_ChatInfo, { SendAddonMessage = function(pre, t, c) if pre == "Alfa" then salidos[#salidos + 1] = { t, c } end return true end }, function()
      CON(_G, campos, fn)
    end)
  end)
end
local function llega(texto, quien) FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", texto, "PARTY", quien or "Ana") end

local registro = { [60] = { { numFulfilled = 1, numRequired = 3, finished = false } } }
local QL = setmetatable({
  GetNumQuestLogEntries = function() return 1, 1 end,
  GetInfo = function(i) if i == 1 then return { questID = 60 } end end,
  GetQuestObjectives = function(q) return registro[q] or {} end,
}, { __index = C_QuestLog })

PASO("entras al grupo de 5: un saludo, y nada más hasta que alguien conteste", function()
  enGrupo(function()
    CON(_G, { C_QuestLog = QL }, function()
      G.Olvidar()
      salidos, prints = {}, 0
      G.Aplicar()
      RUN_TIMERS(10)
      REVISA(salio("^1H|") == 1, "debía haber un saludo y hubo " .. salio("^1H|"))
      REVISA(salio("^1S|") == 0, "mandó su foto antes de que alguien contestara")
      REVISA(aCanalesQueNo() == 0, "mandó algo por otro canal que PARTY")
      REVISA(#G.SinAlfa() == 0, "dijo «sin Alfa» en cuanto llegaron (antes de poder contestar)")
    end)
  end)
end)

PASO("contestan Ana y Beto: cada uno recibe lo suyo una vez; Caro y Dani, sin Alfa", function()
  enGrupo(function()
    CON(_G, { C_QuestLog = QL }, function()
      salidos = {}
      llega("1Y|1.8.8", "Ana")
      llega("1R|33:2/8", "Beto")
      RUN_TIMERS(10)
      REVISA(salio("^1S|") <= 2, "mandó la foto " .. salio("^1S|") .. " veces (a lo más una por quien pidió)")
      REVISA(AlfaGrupo.Hablo("Ana") and AlfaGrupo.Hablo("Beto"), "no sabe que Ana y Beto usan Alfa")
      REVISA(not AlfaGrupo.Hablo("Caro") and not AlfaGrupo.Hablo("Dani"), "cree que Caro y Dani usan Alfa")
      REVISA(not AlfaGrupo.TodosConAlfa(), "dice que todos usan Alfa")
      REVISA(aCanalesQueNo() == 0, "mandó algo por otro canal que PARTY")
      local l = AlfaGrupo.Lista()
      REVISA(#l == 2, "la lista debía tener 2 filas y tiene " .. #l)
      RUN_TIMERS(G.ESPERA_SIN_ALFA + 2)
      local sin = G.SinAlfa()
      REVISA(#sin == 2 and sin[1] == "Caro" and sin[2] == "Dani", "SinAlfa debía decir Caro y Dani: " .. table.concat(sin, ","))
      print("MEDIDA GRUPO5: sin Alfa = " .. table.concat(sin, ", ") .. "; filas con Alfa = " .. #l)
    end)
  end)
end)

PASO("el panel dice «Sin Alfa: Caro, Dani» una vez, en una línea que cabe", function()
  enGrupo(function()
    N.PonerAjuste("party.panel", true)
    MN.GrupoPanel.Pintar()
    RUN_TIMERS(3)
    local F = rawget(_G, "AlfaPartyPanel")
    REVISA(F and F:IsShown(), "el panel no salió")
    REVISA(F and F.Pie and F.Pie:IsShown() and F.Pie:GetText() == "Sin Alfa: Caro, Dani", "el pie del panel dice: " .. tostring(F and F.Pie and F.Pie:GetText()))
    if F and F.Pie then
      local r, p = { F.Pie:GetRect() }, { F:GetRect() }
      REVISA(r[2] >= p[2] - 0.5 and r[1] + r[3] <= p[1] + p[3] + 0.5, "el pie se sale del panel")
      REVISA(F.Pie:GetStringWidth() <= F.Pie:GetWidth() + 1, "el pie no cabe en su ancho")
    end
    N.PonerAjuste("party.panel", nil)
  end)
end)

PASO("basura, un desconocido y mensajes repetidos: ni un error ni un aviso de más", function()
  enGrupo(function()
    CON(_G, { C_QuestLog = QL }, function()
      salidos, prints = {}, 0
      for _ = 1, 10 do llega("1|33:3/8", "Ana") end
      llega("1S|zzz|||", "Beto")
      llega("", "Ana")
      llega("9Z|nada", "Ana")
      llega("2U|99999999|-5|x|y|<script>", "Beto")
      llega("1|33:1/8", "Zed") -- Zed no es de tu grupo
      for _ = 1, 20 do FIRE_EVENT("GROUP_ROSTER_UPDATE") end
      RUN_TIMERS(10)
      REVISA(prints <= 1, "salieron " .. prints .. " avisos en el chat")
      REVISA(#AlfaGrupo.Progreso(33) <= 2, "aceptó a alguien que no es de tu grupo")
      REVISA(salio("^1H|") <= 1, "saludó " .. salio("^1H|") .. " veces por mover la lista")
      REVISA(aCanalesQueNo() == 0 and chat == 0, "salió algo al chat o por otro canal")
    end)
  end)
end)

PASO("Caro contesta y Dani se va: ya no se dicen sin Alfa", function()
  enGrupo(function()
    CON(_G, { C_QuestLog = QL }, function()
      llega("1Y|1.8.7", "Caro")
      RUN_TIMERS(5)
      REVISA(AlfaGrupo.Hablo("Caro"), "no oyó a Caro")
      REVISA(#G.SinAlfa() == 1 and G.SinAlfa()[1] == "Dani", "SinAlfa debía decir solo Dani")
      miembros = { "Ana", "Beto", "Caro" }
      FIRE_EVENT("GROUP_ROSTER_UPDATE")
      RUN_TIMERS(5)
      REVISA(#G.SinAlfa() == 0, "Dani se fue y sigue en SinAlfa")
      miembros = { "Ana", "Beto", "Caro", "Eli" }
      salidos = {}
      FIRE_EVENT("GROUP_ROSTER_UPDATE")
      RUN_TIMERS(10)
      REVISA(salio("^1H|") == 1, "Eli llegó y no hubo un solo saludo (" .. salio("^1H|") .. ")")
    end)
  end)
end)

PASO("15 minutos sin tocar nada: 0 mensajes", function()
  enGrupo(function()
    CON(_G, { C_QuestLog = QL }, function()
      salidos = {}
      for _ = 1, 15 do TIEMPO(60) end
      local que = {} for i, s in ipairs(salidos) do que[i] = s[1]:sub(1, 12) end REVISA(#salidos == 0, "salieron " .. #salidos .. " mensajes sin que nada cambiara: " .. table.concat(que, " ; "))
    end)
  end)
  miembros = {}
end)

N.Imprimir = imprimir
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
