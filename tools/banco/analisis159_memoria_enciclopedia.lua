-- banco: BANCO_FIEL=1
-- Análisis de la 1.5.9 (memoria): la Enciclopedia como la usa Toxic (05/12 15:24: 18 min, Enciclopedia 24 MB, Núcleo
-- 35,7 MB, 252 cuadros de más de 10 ms, un trozo de N.Tarea de 57 ms). Cuánto pesa y qué cuadro se pasa.
-- Con la cuenta de verdad: BANCO_GUARDADAS=<copia> (ver docs/notas-1.5.9/memoria.md).
PRUEBA_AREA("1.5.9 memoria, la Enciclopedia")
local f = io.open("tools/banco/huella_memoria.lua", "rb") assert(loadstring(f:read("*a"), "@huella_memoria.lua"))() f:close()
local HM = HUELLA_MEMORIA
local format = string.format
local N_DET = tonumber(os.getenv("MEMORIA_DETALLE") or "") or 14

-- Los nombres como en el juego: el de un objeto llega un rato después de pedirlo; de los PNJ, el globo.
local sabe, pedidos = {}, {}
C_Item = C_Item or {}
C_Item.IsItemDataCachedByID = function(id) return sabe[id] == true end
C_Item.GetItemNameByID = function(id) return sabe[id] and ("Objeto de prueba " .. id) or nil end
C_Item.GetItemInfo = function(id) if sabe[id] then return "Objeto de prueba " .. id, "|cff1eff00|Hitem:" .. id .. "|h[x]|h|r", 2, 10, 5, "Arma", "Espada", 1, "INVTYPE_WEAPON", 134400, 100, 2, 7 end return nil end
C_Item.RequestLoadItemDataByID = function(id) pedidos[#pedidos + 1] = { "ITEM_DATA_LOAD_RESULT", id } end
C_QuestLog.GetTitleForQuestID = function(id) return sabe[-id] and ("Misión de prueba " .. id) or nil end
C_QuestLog.RequestLoadQuestByID = function(id) pedidos[#pedidos + 1] = { "QUEST_DATA_LOAD_RESULT", id } end
C_TooltipInfo = C_TooltipInfo or {}
local pnj = {}
C_TooltipInfo.GetHyperlink = function(h)
  local id = type(h) == "string" and tonumber(h:match("Creature%-0%-0%-0%-0%-(%d+)"))
  if id then
    if pnj[id] then return { lines = { { leftText = "Criatura de prueba " .. id } } } end
    pnj[id] = true
  end
  return { lines = {} }
end
for i = 1, 25000 do if i % 3 == 0 then sabe[i] = true end if i % 2 == 0 then sabe[-i] = true end end
local function llegan()
  local l = pedidos
  pedidos = {}
  for _, p in ipairs(l) do
    if p[1]:find("^ITEM") then sabe[p[2]] = true else sabe[-p[2]] = true end
    FIRE_EVENT(p[1], p[2], true)
  end
end

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -3827.93, wy = -831.90, fps = 30, vel = VEL_MONTADO })
-- Cada trozo de N.Tarea, con quién lo abrió, y lo más largo de cada manejador (marco, reloj, evento)
local trozos, peores = {}, {}
local reloj = os.clock
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local Ta = N.Tarea
local abrir, cerrar = Ta.Abrir, Ta.Cerrar
local pila = {}
Ta.Abrir = function()
  local i = debug.getinfo(2, "S")
  pila[#pila + 1] = { i.source:gsub("^@", "") .. ":" .. i.linedefined, reloj() }
  return abrir()
end
Ta.Cerrar = function(t)
  local p = table.remove(pila)
  if p then
    local ms = (reloj() - p[2]) * 1000
    local x = trozos[p[1]]
    if not x then x = { n = 0, max = 0, ms = 0, m10 = 0 } trozos[p[1]] = x end
    x.n, x.ms = x.n + 1, x.ms + ms
    if ms > x.max then x.max = ms end
    if ms > 10 then x.m10 = x.m10 + 1 end
  end
  return cerrar(t)
end
PERFIL_ON = true
local sumar = PERFIL_SUMAR
PERFIL_SUMAR = function(clave, dt, m0)
  local x = peores[clave]
  if not x then x = { n = 0, max = 0, m5 = 0, m10 = 0 } peores[clave] = x end
  local ms = dt * 1000
  x.n = x.n + 1
  if ms > x.max then x.max = ms end
  if ms > 4 then x.m5 = x.m5 + 1 end
  if ms > 8 then x.m10 = x.m10 + 1 end
  return sumar(clave, dt, m0)
end
local function informe(nombre)
  local l = {}
  for k, x in pairs(trozos) do l[#l + 1] = { k, x } end
  table.sort(l, function(a, b) return a[2].max > b[2].max end)
  for i = 1, math.min(5, #l) do print(format("ENCI [%s] trozo   máx %6.1f ms  x%-5d (%d de más de 10)  %s", nombre, l[i][2].max, l[i][2].n, l[i][2].m10, l[i][1])) end
  l = {}
  for k, x in pairs(peores) do if not k:find("api.lua") then l[#l + 1] = { k, x } end end
  table.sort(l, function(a, b) return a[2].max > b[2].max end)
  for i = 1, math.min(8, #l) do print(format("ENCI [%s] manejador máx %6.1f ms  x%-5d (%d > 4, %d > 8)  %s", nombre, l[i][2].max, l[i][2].n, l[i][2].m5, l[i][2].m10, l[i][1])) end
  for k in pairs(trozos) do trozos[k] = nil end
  for k in pairs(peores) do peores[k] = nil end
end
local function pasar(seg, fps)
  fps = fps or 30
  for i = 1, seg * fps do
    CUADRO_JUEGO(1 / fps)
    if i % 10 == 0 then llegan() end
  end
end
local previa
local function huella(nombre)
  local h = HM.Tomar()
  HM.Imprimir(h, "ENCI [" .. nombre .. "]", 0)
  local l = {}
  for e, b in pairs(h.etiqueta) do local a = HM.AddonDeEtiqueta(e) if a == "Alfa_Nucleo" or a == "Alfa_Enciclopedia" then l[#l + 1] = { e, b } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(N_DET, #l) do print(format("ENCI [%s]   %8.0f KB (%+7.0f)  %s", nombre, l[i][2] / 1024, previa and (l[i][2] - (previa.etiqueta[l[i][1]] or 0)) / 1024 or 0, l[i][1])) end
  previa = h
  informe(nombre)
end
pasar(40)
huella("entrar")
SlashCmdList.ALFA("enciclopedia")
pasar(60)
huella("abierta 1 min")
local E = NS_OF("Alfa_Enciclopedia")
for _, t in ipairs({ "espada", "hogger", "poción", "oso", "capa", "llave" }) do
  for _, tipo in ipairs({ "objeto", "pnj", "mision" }) do
    local ok, e = pcall(E.V.SetTipo, tipo) if not ok then print("ENCI error " .. tostring(e)) end
    pasar(1)
  end
end
huella("buscando")
local ids = AlfaDatos.Ids("catalogo")
for k = 1, 60 do E.V.Abrir({ kind = "item", id = ids[(k * 283) % #ids + 1] }) pasar(1) end
huella("60 fichas de objetos")
local pn = AlfaDatos.Ids("pnj_info")
for k = 1, 60 do E.V.Abrir({ kind = "npc", id = pn[(k * 97) % #pn + 1] }) pasar(1) end
huella("60 fichas de PNJ")
local ms = AlfaDatos.Ids("misiones")
for k = 1, 40 do E.V.Abrir({ kind = "quest", id = ms[(k * 53) % #ms + 1] }) pasar(1) end
huella("40 misiones")
pasar(300, 10)
huella("5 min abierta")
-- la basura con la ventana abierta y los nombres llegando (2 min)
PERFIL_ON = false
HM.DE_ALFA = true
local por, total = HM.Asignaciones(function() pasar(120, 10) end, 200)
local alfa = 0
for k, v in pairs(por) do if not k:find("^%[banco%]") then alfa = alfa + v end end
print(format("ENCI basura con la ventana abierta: %.0f KB por minuto", alfa / 2))
for i, x in ipairs(HM.Ordenar(por)) do if i <= 14 and not x[1]:find("^%[banco%]") then print(format("ENCI   basura %6.0f KB/min  %s", x[2] / 2, x[1])) end end
-- lo que pesa cada columna del catálogo de objetos
do
  local c = E.Cat.Col("objeto")
  local visto = {}
  local function tam(x) if type(x) == "string" then if visto[x] then return 0 end visto[x] = true return 25 + #x end
    if type(x) ~= "table" or visto[x] then return 0 end visto[x] = true local s, n = 56, 0 for k, v in pairs(x) do n = n + 1 s = s + (type(k) == "string" and tam(k) or 0) + tam(v) end return s + 16 * n end
  for k, v in pairs(c or {}) do local s = tam(v) if s > 20000 then print(format("ENCI   columna %-12s %6.0f KB", tostring(k), s / 1024)) end end
end
PERFIL_ON = true
E.V.Cerrar()
pasar(400, 5)
huella("cerrada 6,5 min")
PRUEBA_FIN()
