-- banco: BANCO_FIEL=1
-- Análisis de la 1.5.9 (equipo de memoria): una sesión larga como la de Toxic, midiendo la
-- memoria viva de Alfa por addon y por dueño (tools/banco/huella_memoria.lua).
--
-- El recorrido (a caballo, 30 cuadros por segundo, sin vuelos: todo es caminar y buscar):
--   Pantanos (5 destinos) -> Arathi -> Loch Modan -> piedra a Menethil -> barco a Theramore ->
--   Marjal (3 destinos) -> Tanaris (Gadgetzan) -> Zul'Farrak (mazmorra, 4 min) -> afuera con el
--   mapa de Alfa abierto -> 6 minutos quieto.
--   MEMORIA_DETALLE=n   cuántas etiquetas enseña en cada huella (de fábrica 25)
--   MEMORIA_HASTA=n     termina tras el tramo n (para medir solo una parte)
PRUEBA_AREA("1.5.9 memoria, la sesión larga")
local f = io.open("tools/banco/huella_memoria.lua", "rb") assert(loadstring(f:read("*a"), "@huella_memoria.lua"))() f:close()
local HM = HUELLA_MEMORIA
local format = string.format
local DETALLE = tonumber(os.getenv("MEMORIA_DETALLE") or "") or 25
local HASTA = tonumber(os.getenv("MEMORIA_HASTA") or "") or 99

JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, vuelos = {},
  oficios = { [185] = { 225, 225 }, [356] = { 225, 225 } }, piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
local MENETHIL = { c = 0, wx = -3827.93, wy = -831.90, nombre = "Posada de Menethil" }
local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local cam = CAMINANTE({ c = MENETHIL.c, wx = MENETHIL.wx, wy = MENETHIL.wy, fps = 30, vel = VEL_MONTADO })
local reloj0 = os.clock()
ENTRAR_FIEL({ asentado = true })
local T0 = NOW
local function minuto() return (NOW - T0) / 60 end

-- El mapa de la mazmorra (como prueba_157_mazmorras)
local adentro = false
local ii0, gi0 = IsInInstance, GetInstanceInfo
IsInInstance = function() if adentro then return true, "party" end return ii0() end
GetInstanceInfo = function()
  if adentro then return "Zul'Farrak", "party", 1, "Normal", 5, 0, false, 209, 5 end
  return gi0()
end

local huellas = {}
local base5
-- Lo que cuenta la navegación (pedazos leídos, puertas leídas, olvidos, soltados)
local function contadores()
  local V = AlfaNucleo.Viaje
  local P = V and V._p
  local m = V and V.SenderosMedidas and V.SenderosMedidas() or {}
  local pu = P and P.Puertas and P.Puertas.medidas or {}
  return { pedazos = m.pedazos or 0, olvidos = m.olvidos or 0, soltados = m.soltados or 0, buscadas = m.buscadas or 0,
    puertas = pu.leidos or 0, puertasOlvidos = pu.olvidos or 0, nodos = m.nodos or 0, rehechas = m.rehechas or 0,
    medir = m.medirPedazos or 0, medirAntes = m.medirAntes or 0, medirVistas = m.medirVistas or 0, fondo = m.nodosFondo or 0 }
end
local cont0 = contadores()
local function huella(nombre, n)
  local c = contadores()
  print(format("MEMO [%s] navegación: %d búsquedas (%d rehechas), %d nodos, %d pedazos leídos (%d olvidos de mitad, %d soltados), %d puertas leídas (%d olvidos); plan: %d medidas (%d acabaron antes, %d puertas vistas, %d nodos de fondo)",
    nombre, c.buscadas - cont0.buscadas, c.rehechas - cont0.rehechas, c.nodos - cont0.nodos, c.pedazos - cont0.pedazos,
    c.olvidos - cont0.olvidos, c.soltados - cont0.soltados, c.puertas - cont0.puertas, c.puertasOlvidos - cont0.puertasOlvidos,
    c.medir - cont0.medir, c.medirAntes - cont0.medirAntes, c.medirVistas - cont0.medirVistas, c.fondo - cont0.fondo))
  cont0 = c
  local h = HM.Tomar()
  h.nombre, h.min = nombre, minuto()
  huellas[#huellas + 1] = h
  HM.Imprimir(h, format("MEMO [%5.1f min %s]", h.min, nombre), n or 0)
  local prev = huellas[#huellas - 1]
  if prev then
    for _, x in ipairs(HM.Crecio(prev, h, 8)) do
      print(format("MEMO    creció %+7.0f KB (%6.0f -> %6.0f)  %s", x[4] / 1024, x[2] / 1024, x[3] / 1024, x[1]))
    end
  end
  return h
end

local cadaMin = {}
local ultimoMin = -1
local function porMinuto()
  local m = math.floor(minuto())
  if m > ultimoMin then
    ultimoMin = m
    if os.getenv("MEMORIA_BASURA") then return end -- (con el recolector parado no se recolecta)
    collectgarbage("collect") collectgarbage("collect")
    cadaMin[#cadaMin + 1] = format("%d:%.1f", m, collectgarbage("count") / 1024)
  end
end

local function ir(meta, seg, modo)
  cam:Destino(meta)
  local llego = cam:Andar(seg or 300, modo or "flecha", { alCuadro = function() if cam.cuadros % 300 == 0 then porMinuto() end end })
  local m = cam:Informe(meta.nombre or "?")
  cam:Medir()
  return llego, m
end
local function quieto(seg, fps)
  fps = fps or 10
  local n = math.floor(seg * fps)
  for i = 1, n do
    CUADRO_JUEGO(1 / fps)
    if i % (fps * 20) == 0 then porMinuto() end
  end
end
local function mapaW(mapa, x, y, nombre) return { mapa = mapa, x = x, y = y, nombre = nombre } end

-- (lo que asignan los marcos del banco —SetPoint, colores, puntas de línea— no se le cobra a Alfa: HM.Asignaciones lo
-- marca «[banco] marcos»; en el juego es memoria de C)
huella("entrar", DETALLE)
-- MEMORIA_BASURA=1: lo que ASIGNA cada manejador en cada tramo (la basura: en el juego cuenta en la
-- memoria del addon hasta que el recolector pasa), con el recolector parado durante el tramo.
local BASURA = os.getenv("MEMORIA_BASURA") == "1"
local MUESTREO = os.getenv("MEMORIA_BASURA") == "2"
local function limpiarPerfil()
  for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N, PERFIL_EV }) do for k in pairs(t) do t[k] = nil end end
end
local tramo = 0
local function T(nombre, fn)
  tramo = tramo + 1
  if tramo > HASTA then return end
  local r0 = os.clock()
  local m0, t0 = 0, NOW
  if MUESTREO then
    -- MEMORIA_BASURA=2: quién asigna, función por función (gancho cada 200 instrucciones)
    HM.DE_ALFA = true
    local por, total = HM.Asignaciones(fn, 200)
    local min = math.max(1 / 60, (NOW - t0) / 60)
    local alfa = 0
    for k, v in pairs(por) do if not k:find("^%[banco%]") then alfa = alfa + v end end
    print(format("MEMO ASIGNA tramo %d (%s): %.0f KB en %.1f min (%.0f KB/min); lo que pidió Alfa (sin el banco): %.0f KB/min",
      tramo, nombre, total, min, total / min, alfa / min))
    local n = 0
    for _, x in ipairs(HM.Ordenar(por, true)) do
      if not x[1]:find("^%[banco%]") then
        n = n + 1
        if n > 16 then break end
        print(format("MEMO ASIGNA   archivo %8.0f KB  %6.0f KB/min  %s", x[2], x[2] / min, x[1]))
      end
    end
    n = 0
    for _, x in ipairs(HM.Ordenar(por)) do
      if not x[1]:find("^%[banco%]") then
        n = n + 1
        if n > 26 then break end
        print(format("MEMO ASIGNA   función %8.0f KB  %6.0f KB/min  %s", x[2], x[2] / min, x[1]))
      end
    end
    print(format("MEMO tramo %d (%s): %.0f s reales, minuto %.1f del juego", tramo, nombre, os.clock() - r0, minuto()))
    huella(nombre, DETALLE)
    return
  end
  if BASURA then
    limpiarPerfil()
    PERFIL_ON = true
    collectgarbage("collect")
    collectgarbage("stop")
    m0 = collectgarbage("count")
  end
  fn()
  if BASURA then
    local asignado = collectgarbage("count") - m0
    PERFIL_ON = false
    local l, suma = {}, 0
    for k, v in pairs(PERFIL_KB) do l[#l + 1] = { k, v } suma = suma + v end
    table.sort(l, function(a, b) return a[2] > b[2] end)
    local min = math.max(1 / 60, (NOW - t0) / 60)
    print(format("MEMO BASURA tramo %d (%s): %.0f KB asignados en %.1f min (%.0f KB/min); en manejadores de marcos y relojes %.0f KB (%.0f KB/min)",
      tramo, nombre, asignado, min, asignado / min, suma, suma / min))
    for i = 1, math.min(14, #l) do
      print(format("MEMO BASURA   %8.0f KB  %6.0f KB/min  x%-6d %s", l[i][2], l[i][2] / min, PERFIL_N[l[i][1]] or 0, l[i][1]))
    end
    collectgarbage("restart")
  end
  print(format("MEMO tramo %d (%s): %.0f s reales, minuto %.1f del juego", tramo, nombre, os.clock() - r0, minuto()))
  huella(nombre, DETALLE)
end

T("Pantanos", function()
  for _, p in ipairs({ { 31, 48 }, { 47, 46 }, { 60, 26 }, { 44, 26 }, { 12, 56 } }) do
    ir(mapaW(1437, p[1], p[2], format("Pantanos %d,%d", p[1], p[2])), 240)
  end
end)
T("Arathi y Loch Modan", function()
  ir(mapaW(1417, 45.8, 46.1, "Refugio de la Zaga"), 360)
  ir(mapaW(1432, 35, 47, "Thelsamar"), 420)
end)
T("piedra y barco", function()
  PANTALLA_DE_CARGA(MENETHIL.c, MENETHIL.wx, MENETHIL.wy)
  quieto(20)
  PANTALLA_DE_CARGA(THERAMORE.c, THERAMORE.wx, THERAMORE.wy)
  quieto(10)
  for _, p in ipairs({ { 55, 26 }, { 45, 23 }, { 36, 31 } }) do
    ir(mapaW(1445, p[1], p[2], format("Marjal %d,%d", p[1], p[2])), 240)
  end
end)
T("Tanaris", function()
  ir(mapaW(1446, 51, 28, "Gadgetzan"), 480)
  ir(mapaW(1446, 39, 21, "Zul'Farrak, afuera"), 240)
end)
T("Zul'Farrak", function()
  adentro = true
  PANTALLA_DE_CARGA(209, 1213, 841)
  for k = 1, 8 do
    cam:Andar(30, "rumbo", { rumbo = k * 0.8 })
    porMinuto()
  end
  adentro = false
  local c, x, y = A_MUNDO(1446, 39, 21)
  PANTALLA_DE_CARGA(c or 1, x or -6800, y or -2900)
  quieto(10)
end)
T("con el mapa abierto", function()
  pcall(SlashCmdList.ALFA, "mapa")
  ir(mapaW(1446, 52, 45, "Tanaris sur"), 200)
  ir(mapaW(1446, 51, 28, "Gadgetzan otra vez"), 200)
  local Mu = NS_OF("Alfa_Mundo")
  if AlfaMundo and AlfaMundo.Cerrar then pcall(AlfaMundo.Cerrar) elseif Mu and Mu.V and Mu.V.Cerrar then pcall(Mu.V.Cerrar) end
end)
T("6 min quieto", function()
  if AlfaNucleo.Viaje.Soltar then pcall(AlfaNucleo.Viaje.Soltar) end
  quieto(360, 5)
end)

print("MEMO por minuto (min:MB vivos): " .. table.concat(cadaMin, " "))
-- lo que más creció de la primera huella (asentada) a la última
if #huellas >= 2 then
  local a, b = huellas[2], huellas[#huellas]
  print(format("MEMO de «%s» (%.1f min) a «%s» (%.1f min): de Alfa %.1f -> %.1f MB", a.nombre, a.min, b.nombre, b.min,
    HM.DeAlfa(a) / 1048576, HM.DeAlfa(b) / 1048576))
  for _, x in ipairs(HM.Crecio(a, b, 30)) do
    print(format("MEMO  total creció %+7.0f KB (%6.0f -> %6.0f)  %s", x[4] / 1024, x[2] / 1024, x[3] / 1024, x[1]))
  end
  for _, x in ipairs(HM.Crecio(huellas[1], b, 12, "addon")) do
    print(format("MEMO  addon creció %+7.0f KB (%6.0f -> %6.0f)  %s", x[4] / 1024, x[2] / 1024, x[3] / 1024, x[1]))
  end
end
print(format("MEMO todo: %.0f s reales", os.clock() - reloj0))
PRUEBA_FIN()
