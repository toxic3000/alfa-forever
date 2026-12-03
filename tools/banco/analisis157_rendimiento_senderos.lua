-- Análisis 1.5.7 (rendimiento, idea C): Senderos partido en sus archivos.
-- (sin BANCO_FIEL: con el reloj de verdad el A* del banco no termina las búsquedas largas en 3000 vueltas)
-- banco: BANCO_PERFIL=1
--
-- 1. Lo que cuesta cargar cada continente entero (un LoadAddOn: lo de hoy) y cada uno de sus archivos
--    por separado (leer + compilar + correr): ms en un cuadro, KB asignados y KB vivos.
-- 2. Qué archivos (franjas de filas de pedazos) toca cada búsqueda típica: viajes entre pueblos con vuelo
--    (Alfa_Viajes/Nodos.lua) y caminatas cortas de misiones (600 yd alrededor de un pueblo).
--    Si casi todo cabe en 1-2 archivos, partir el paquete deja de cargar 5 MB de una vez.
local reloj = PERFIL_RELOJ or os.clock
local format, sqrt, cos, sin = string.format, math.sqrt, math.cos, math.sin
local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") end

-- Los archivos de un paquete, sin cargarlo (el formato de PY_ADDON_FILES, api.lua BANCO_CARGAR).
local function archivosDe(n)
  local datos = PY_ADDON_FILES(n)
  local out, pos = {}, 1
  local function pedazo()
    local dos = datos:find(":", pos, true)
    local largo = tonumber(datos:sub(pos, dos - 1))
    local s = datos:sub(dos + 1, dos + largo)
    pos = dos + largo + 1
    return s
  end
  pedazo() -- (los metadatos)
  while pos <= #datos do
    local ruta = pedazo()
    out[#out + 1] = { ruta = ruta, src = pedazo() }
  end
  return out
end

-- Quién sirve cada pedazo: AlfaSenderos.Agregar recibe la tabla de cada archivo; se le pasa un
-- espía vacío con __index que anota (mapa, archivo, clave) y contesta con la de verdad.
local ARCHIVO = {}        -- [mapa] = cuántos archivos van
local TOCADOS = {}        -- [mapa][archivo] = { [clave] = true }
local FILAS = {}          -- [mapa][archivo] = { min, max } de las filas (clave // 64)
local espiar = true
do
  local S = AlfaSenderos
  local agregar0 = S.Agregar
  S.Agregar = function(mapa, t)
    if not espiar then return agregar0(mapa, t) end
    ARCHIVO[mapa] = (ARCHIVO[mapa] or 0) + 1
    local k = ARCHIVO[mapa]
    TOCADOS[mapa] = TOCADOS[mapa] or {}
    TOCADOS[mapa][k] = {}
    FILAS[mapa] = FILAS[mapa] or {}
    local lo, hi = math.huge, -math.huge
    for clave in pairs(t) do
      local fila = math.floor(clave / 64)
      if fila < lo then lo = fila end
      if fila > hi then hi = fila end
    end
    FILAS[mapa][k] = { lo, hi }
    local tocados = TOCADOS[mapa][k]
    return agregar0(mapa, setmetatable({}, { __index = function(_, clave)
      local v = t[clave]
      if v then tocados[clave] = true end
      return v
    end }))
  end
end

-- (los paquetes los carga la escena, archivo por archivo: que el LoadAddOn de Senderos no haga nada)
for _, n in ipairs({ "Alfa_Senderos_Kalimdor", "Alfa_Senderos_Este", "Alfa_Senderos_Zephras" }) do LOADED[n] = true end
PRUEBA_ENTRAR()
NOW = NOW + 120 -- (pasada la entrada: las búsquedas ya no tienen el tope de nodos de los primeros 30 s)
local V = AlfaNucleo.Viaje
local VP = V._p

-- 1. Cargar: cada archivo aparte (así quedan cargados para las búsquedas)
print("== CARGAR por archivo (leer + compilar + correr; en el juego, un cuadro)")
for _, n in ipairs({ "Alfa_Senderos_Kalimdor", "Alfa_Senderos_Este", "Alfa_Senderos_Zephras" }) do
  local tms, tkb, tviv = 0, 0, 0
  local ns = NS_OF(n)
  for _, a in ipairs(archivosDe(n)) do
    local antes = vivos()
    collectgarbage("stop")
    local m0, t0 = collectgarbage("count"), reloj()
    LOAD_FILE(a.ruta, a.src, n, ns)
    local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
    collectgarbage("restart")
    local viv = vivos() - antes
    tms, tkb, tviv = tms + ms, tkb + kb, tviv + viv
    print(format("   ARCHIVO %-32s %6.1f ms  %6.0f KB fuente  %7.0f KB asignados  %6.0f KB vivos", a.ruta, ms, #a.src / 1024, kb, viv))
  end
  LOADED[n] = true
  print(format("   PAQUETE %-32s %6.1f ms  %7.0f KB asignados  %6.0f KB vivos (hoy: todo en un cuadro)", n, tms, tkb, tviv))
end
for mapa, fs in pairs(FILAS) do
  for k, f in ipairs(fs) do print(format("   FRANJA mapa %d archivo %d: filas de pedazos %d a %d", mapa, k, f[1], f[2])) end
end

-- 2. Búsquedas típicas
local function sendero(c, x1, y1, x2, y2)
  local pts, info
  local t0 = reloj()
  for _ = 1, 600 do
    pts, info = V.Sendero(c, x1, y1, x2, y2)
    if pts or info ~= "buscando" then break end
    RUN_TIMERS(1)
  end
  return pts, info, (reloj() - t0) * 1000
end
local function limpiarTocados() for _, porA in pairs(TOCADOS) do for _, t in pairs(porA) do for k in pairs(t) do t[k] = nil end end end end
local function cuales(c)
  local l, n = {}, 0
  for k, t in ipairs(TOCADOS[c] or {}) do
    local x = 0
    for _ in pairs(t) do x = x + 1 end
    if x > 0 then l[#l + 1] = k .. ":" .. x n = n + 1 end
  end
  return n, table.concat(l, " ")
end
-- nodos de vuelo (Alfa_Viajes/Nodos.lua): c, x, y
local NODOS = {
  orgrimmar = { 1, 1677.6, -4315.7 }, encrucijada = { 1, -441.8, -2596.1 }, cimaTrueno = { 1, -1197.2, 29.7 },
  mojache = { 1, -4419.9, 199.3 }, astranaar = { 1, 2827.3, -289.2 }, splintertree = { 1, 2302.4, -2524.6 },
  auberdine = { 1, 6341.4, 557.7 }, gadgetzan = { 1, -7048.9, -3780.4 }, vientoLibre = { 1, -5407.7, -2414.3 },
  brackenwall = { 1, -3147.4, -2842.2 }, trinquete = { 1, -956.0, -3754.0 },
  ventormenta = { 0, -8840.6, 489.7 }, centinela = { 0, -10628.9, 1036.7 }, forjaz = { 0, -4821.8, -1155.4 },
  menethil = { 0, -3792.3, -783.3 }, entranas = { 0, 1568.6, 268 }, sepulcro = { 0, 478.9, 1536.6 },
  villaOscura = { 0, -10515.5, -1261.7 }, lagoSombrio = { 0, -9429.1, -2231.4 }, costaSur = { 0, -711.5, -515.5 },
  thelsamar = { 0, -5421.9, -2930 },
}
local VIAJES = {
  { "orgrimmar", "encrucijada" }, { "encrucijada", "cimaTrueno" }, { "cimaTrueno", "mojache" },
  { "astranaar", "splintertree" }, { "gadgetzan", "vientoLibre" }, { "encrucijada", "brackenwall" },
  { "encrucijada", "trinquete" },
  { "ventormenta", "centinela" }, { "forjaz", "menethil" }, { "entranas", "sepulcro" },
  { "villaOscura", "lagoSombrio" }, { "forjaz", "thelsamar" },
}
print("== BÚSQUEDAS entre pueblos (archivo:pedazos leídos de ese archivo)")
local resumen = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
local total = 0
for _, v in ipairs(VIAJES) do
  local a, b = NODOS[v[1]], NODOS[v[2]]
  if VP.Olvidar then VP.Olvidar() end
  limpiarTocados()
  local pts, info, ms = sendero(a[1], a[2], a[3], b[2], b[3])
  local n, l = cuales(a[1])
  resumen[n] = (resumen[n] or 0) + 1
  total = total + 1
  print(format("   VIAJE %-12s -> %-12s %5.0f yd recta: %-10s %6.0f ms de banco · archivos %d (%s)", v[1], v[2],
    sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2), pts and format("%.0f yd", info) or tostring(info), ms, n, l))
end
print("== CAMINATAS de misión (600 yd desde cada pueblo, 4 rumbos)")
for nombre, a in pairs(NODOS) do
  for r = 0, 3 do
    local ang = r * math.pi / 2 + 0.4
    local x2, y2 = a[2] + 600 * cos(ang), a[3] + 600 * sin(ang)
    if VP.Olvidar then VP.Olvidar() end
    limpiarTocados()
    local pts, info = sendero(a[1], a[2], a[3], x2, y2)
    local n = cuales(a[1])
    resumen[n] = (resumen[n] or 0) + 1
    total = total + 1
  end
end
print(format("RESUMEN de %d búsquedas: tocan 0 archivos %d · 1 archivo %d · 2 archivos %d · 3 o más %d", total,
  resumen[0] or 0, resumen[1] or 0, resumen[2] or 0, (resumen[3] or 0) + (resumen[4] or 0)))
local med = V.SenderosMedidas and V.SenderosMedidas() or {}
print(format("SENDEROS: %d buscadas, %d halladas, peor pedazo %.1f ms", med.buscadas or 0, med.halladas or 0, (med.peorPedazo or 0) * 1000))
print("errors: " .. #ERRORS)
for i = 1, math.min(5, #ERRORS) do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end
