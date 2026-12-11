-- 1.7.0 (frente G): el mundo de las pruebas de «Cazan contigo» y del rastreador en manada.
-- Elwynn (humano, nivel 12), un registro con tres misiones, la Red de Alfa capturada y unos
-- lobos simulados que contestan por ella. Lo usan prueba_170_buscador, _rastreador_manada,
-- _grupo_rastreador, _lider y _rastreador_pct (dofile desde la escena, tras PRUEBA_ENTRAR).
--   M170.conRed(fn)            corre fn con la Red capturada (M170.salidos) y los avisos (M170.avisos)
--   M170.llega(texto, quien, canal)   llega un mensaje de Alfa (de tu facción salvo texto con |~)
--   M170.salio(patron, canal) -> mensaje | nil      M170.vaciar()   (la cola de la Red)
--   M170.AVISO(titulo) -> aviso | nil
M170 = { salidos = {}, avisos = {}, dichos = {}, susurros = {}, invitados = {}, bloqueadas = {} }
local T = M170
local N = AlfaNucleo
local K = N.Kit
local MN = NS_OF("Alfa_Manada")
T.MN = MN

function CLIC(b, boton) if b then b:Click(boton or "LeftButton") end end

local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
-- Dos mapas: Elwynn (1429) y los Páramos de Poniente (1436), a un lado.
local MARCOS = { [1429] = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 },
  [1436] = { c = 0, top = -9400, left = 3016.667, bottom = -11733.333, right = -483.333 } }
local CM = C_Map
CM.GetWorldPosFromMapPos = function(ui, pos)
  local f = MARCOS[ui]
  if not f then return nil end
  local x, y = XY(pos)
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
CM.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = XY(pos)
  local f = MARCOS[1429]
  if c ~= 0 then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
CM.GetBestMapForUnit = function() return 1429 end
CM.GetPlayerMapPosition = function() return V2(0.42, 0.65) end
local infoVieja = CM.GetMapInfo
CM.GetMapInfo = function(id)
  if id == 1429 then return { mapID = 1429, name = "Bosque de Elwynn", mapType = 3, parentMapID = 1415 } end
  if id == 1436 then return { mapID = 1436, name = "Páramos de Poniente", mapType = 3, parentMapID = 1415 } end
  return infoVieja(id)
end
UnitRace = function() return "Humano", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function(u) return u == "player" and 12 or 12 end

-- El registro: 101 (matar y juntar), 102 (juntar) y 103 (hablar con alguien).
T.log = {
  [101] = { titulo = "Colmillos del Risco", objs = { { "Raptor del Risco muerto: 4/10", "monster", 4, 10 }, { "Colmillo: 1/5", "item", 1, 5 } } },
  [102] = { titulo = "Piel de jabalí", objs = { { "Piel: 0/8", "item", 0, 8 } } },
  [103] = { titulo = "Carta para Marshal", objs = {} },
}
local QL = C_QuestLog
local function ids() local l = {} for q in pairs(T.log) do l[#l + 1] = q end table.sort(l) return l end
QL.IsOnQuest = function(q) return T.log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return T.log[q] ~= nil and T.log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  local out = {}
  for i, o in ipairs(T.log[q] and T.log[q].objs or {}) do
    out[i] = { text = o[1], type = o[2], finished = o[3] >= o[4], numFulfilled = o[3], numRequired = o[4] }
  end
  return out
end
QL.GetNumQuestLogEntries = function() return #ids(), #ids() end
QL.GetInfo = function(i) local q = ids()[i] return q and { questID = q, title = T.log[q].titulo, isHeader = false, level = 12 } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ids()) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return T.log[q] and T.log[q].titulo or nil end
function T.Diario()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if N.RevisarDiario then N.RevisarDiario() end
  RUN_TIMERS(3)
  if MN.Juntos and MN.Juntos.AlDiario then MN.Juntos.AlDiario() end
end

-- La Red: todo lo que sale se anota; lo que llega trae la marca de tu facción.
local sufijo = (N.ConFaccion and N.ConFaccion("x") or "x"):match("^x(.*)$") or ""
T.sufijo = sufijo
T.otra = sufijo:find("H", 1, true) and "|~A" or "|~H"
local envio = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(pre, texto, canal, destino)
  if pre == "AlfaManada" then
    T.salidos[#T.salidos + 1] = { (texto:gsub("|~[HA]$", ""):gsub("|%^%d+$", "")), canal, destino }
    return
  end
  return envio(pre, texto, canal, destino)
end
MN.Red.Via = function() return "hermandad" end
function T.vaciar() for _ = 1, 80 do FIRE(MN.Red.motor, "OnUpdate", 0.2) end end
function T.llega(texto, quien, canal)
  if not texto:find("|~", 1, true) then texto = texto .. sufijo end
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto, canal or "GUILD", quien)
end
function T.salio(patron, canal)
  for _, m in ipairs(T.salidos) do if m[1]:find(patron) and (not canal or m[2] == canal) then return m end end
  return nil
end
function T.cuantos(patron)
  local n = 0
  for _, m in ipairs(T.salidos) do if m[1]:find(patron) then n = n + 1 end end
  return n
end
-- Los avisos de Alfa, el chat propio, los susurros (abrir /w) y las invitaciones.
K.Aviso = function(o) T.avisos[#T.avisos + 1] = o return true end
function T.AVISO(titulo)
  for i = #T.avisos, 1, -1 do if tostring(T.avisos[i].titulo):find(titulo, 1, true) then return T.avisos[i] end end
  return nil
end
local decir = MN.U.Decir
MN.U.Decir = function(t) T.dichos[#T.dichos + 1] = tostring(t) return decir(t) end
MN.U.Susurrar = function(a, t) T.susurros[#T.susurros + 1] = { a, t } end
C_PartyInfo = C_PartyInfo or {}
C_PartyInfo.InviteUnit = function(n) T.invitados[#T.invitados + 1] = n end
-- Lo restringido, si alguien de Alfa lo llama, se anota como lo haría el juego (y la prueba falla).
for _, f in ipairs({ "DoReadyCheck", "PromoteToLeader", "UninviteUnit", "ConfirmReadyCheck" }) do
  _G[f] = function() T.bloqueadas[#T.bloqueadas + 1] = f NOTE("ADDON_ACTION_BLOCKED", "Alfa llamó a " .. f) end
end

function T.Compartir(si)
  N.PonerAjuste("manada.compartir", si ~= false)
  N.PonerAjuste("manada.cazarJuntos", si ~= false)
  MN.Red.Escuchar()
end
-- Un lobo que se deja ver en el mapa (1P): la posición en 0-1 de su mapa.
function T.lobo(nombre, x, y, nivel, clase, map)
  T.llega(("1P|%d|%.2f|%.2f|%d|%s"):format(map or 1429, x * 100, y * 100, nivel or 12, clase or "MAGE"), nombre)
end

-- Una guía de prueba en Elwynn con dos misiones de verdad: la 33 (juntar carne de lobo) y la 7
-- (matar kobolds), las dos en tu registro. El rastreador queda a la vista.
function T.Guia()
  local G = rawget(_G, "AlfaGuia")
  while G.Pestanas and #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
  if AlfaDatos and AlfaDatos.Cargar then AlfaDatos.Cargar() end
  T.log[33] = { titulo = "Lobos al otro lado de la frontera", objs = { { "Carne de lobo dura: 3/8", "item", 3, 8 } } }
  T.log[7] = { titulo = "Kobolds en el campamento", objs = { { "Alimaña kobold: 4/10", "monster", 4, 10 } } }
  G.Catalogo(1, { { "prueba170/g", nil, "A", "Human", nil, 1, 12, 1429, "prueba" } })
  G.Registrar({ id = "prueba170/g", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 12 }, zona = 1429, categoria = "prueba",
    pasos = "H33\nH7\nE33@196\nE7@197\n" })
  G.Abrir("prueba170/g")
  T.Diario()
  local Rs = NS_OF("Alfa_Rutas").Rastreador
  Rs.Mostrar()
  Rs.Pintar()
  RUN_TIMERS(3)
  return G, Rs
end
-- Todos los textos a la vista de una fila del rastreador.
function T.TextoFila(f)
  local t = {}
  for _, k in ipairs({ "Texto", "Cuenta", "Pide", "Sub" }) do if f[k] and f[k]:IsShown() then t[#t + 1] = f[k]:GetText() or "" end end
  return table.concat(t, " | ")
end

-- Un grupo de tres: tú, Ana (party1) y Leo (party2), con Alfa los dos. `o.lider`: llevas tú el grupo.
function T.enGrupo(o, fn)
  o = o or {}
  local nombres = { party1 = "Ana", party2 = "Leo", player = "Toxic" }
  local un, ue = UnitName, UnitExists
  T.enGrupoAhora = true
  local campos = {
    IsInGroup = function() return T.enGrupoAhora end, IsInRaid = function() return o.banda == true end,
    GetNumSubgroupMembers = function() return T.enGrupoAhora and 2 or 0 end,
    GetNumGroupMembers = function() return T.enGrupoAhora and 3 or 0 end,
    UnitName = function(u) if nombres[u] then return nombres[u] end return un(u) end,
    UnitFullName = function(u) if nombres[u] then return nombres[u], nil end return un(u), nil end,
    UnitExists = function(u) return nombres[u] ~= nil or (ue and ue(u)) end,
    UnitIsConnected = function() return true end,
    UnitIsUnit = function(a, b) return a == b end,
    UnitClass = function(u) if u == "party1" then return "Picara", "ROGUE" end if u == "party2" then return "Mago", "MAGE" end return "Guerrero", "WARRIOR" end,
    UnitIsGroupLeader = function(u) return (u == "player") == (o.lider == true) end,
    Ambiguate = function(s) return s end,
  }
  CON(AlfaBase, { MotorTiene = function() return false end }, function()
    CON(_G, campos, function()
      local Gr = MN.GrupoAlfa
      Gr.Olvidar() Gr.Aplicar()
      RUN_TIMERS(5)
      fn(Gr)
    end)
  end)
  T.enGrupoAhora = false
  MN.GrupoAlfa.Olvidar()
end
-- Lo que publica el grupo de Alfa (prefijo «Alfa», por PARTY).
function T.grupoDice(texto, quien) FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", texto, "PARTY", quien) RUN_TIMERS(5) end
-- El clic de un botón del Kit con seguro, como lo hace el juego: el ratón encima y el clic en lo
-- que quede encima (el botón seguro del juego o, si no cubrió, el de Alfa). -> macro | nil
function T.clicSeguro(b)
  FIRE(b, "OnEnter")
  local s = rawget(_G, "AlfaKitSeguro")
  if s and s.dueno == b and s:IsShown() then
    local m = s:GetAttribute("type") == "macro" and s:GetAttribute("macrotext") or nil
    FIRE(s, "OnLeave")
    return m
  end
  CLIC(b)
  FIRE(b, "OnLeave")
  return nil
end
