-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L1): los pedazos de fondo como los mide el juego (N.Tarea.Abrir → Cerrar: lo que corre la tarea en un
-- cuadro y, si acaba, su alTerminar). En el juego de Toxic el más largo fue 33,3 / 21,8 / 14,9 / 20,2 ms, siempre de
-- Alfa_Rutas/Tareas.lua; meta < 8 ms. Solo mide (no es de tools/prueba.py). Para medir fino: BANCO_PERFIL=1 (el reloj
-- del banco con perf_counter). ALFA_CASO=largo | lejos como analisis170_tareas.lua.
PRUEBA_AREA("1.7.1 fondo")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H, G = Ru.Tareas, AlfaRuta.Hacer, Ru.Guia
local format = string.format
local ms = debugprofilestop
local caso = "?"
local piezas, fines, dentro = {}, {}, {}
LARGOS, CUADROS_LARGOS = {}, {}

local function anota(t, k, v, extra)
  local p = t[k]
  if not p then p = { 0, 0, 0, "" } t[k] = p end
  p[2], p[3] = p[2] + 1, p[3] + v
  if v > p[1] then p[1], p[4] = v, extra or "" end
end
local function deLaPila()
  for s in debug.traceback("", 3):gmatch("[^\n]+") do
    local f = s:match("(Alfa[%w_]*/[%w_]+%.lua:%d+)")
    if f and not f:find("Reloj.lua", 1, true) then return f end
  end
  return "?"
end

-- Lo que corre dentro del alTerminar (y de los pedazos): las llamadas que más tardan.
local enFin = nil
local function espia(t, k, nombre)
  local f = t and t[k]
  if type(f) ~= "function" then return end
  local function cerrar(a, ...)
    local d = ms() - a
    local clave, fin = nil, nil
    if Ta.Actual then clave, fin = Ta.Actual() end
    if clave then anota(dentro, nombre .. ((enFin or fin) and " [al terminar]" or ""), d, caso .. " | " .. tostring(clave)) end
    return ...
  end
  t[k] = function(...) return cerrar(ms(), f(...)) end
end
do
  local Tr = N.Tarea
  local abrir, cerrar = Tr.Abrir, Tr.Cerrar
  local pila = {}
  Tr.Abrir = function(...)
    local t0 = abrir(...)
    pila[#pila + 1] = ms()
    return t0
  end
  Tr.Cerrar = function(t0, nombre, ...)
    local a = table.remove(pila)
    local d = a and (ms() - a) or 0
    local clave = Ta.Actual and Ta.Actual() or nil
    local quien = clave and ("rutas " .. clave) or nombre or deLaPila()
    anota(piezas, caso .. " | " .. quien, d)
    -- (lo de todos en el mismo cuadro: lo que el juego guarda como «tarea»)
    local c = GetTime()
    if CUADRO_YA ~= c then CUADRO_YA, CUADRO_MS, CUADRO_DE = c, 0, "" end
    if #pila == 0 then CUADRO_MS, CUADRO_DE = CUADRO_MS + d, CUADRO_DE .. format(" + %.1f %s", d, quien:gsub("Alfa_Rutas/Tareas.lua ", "")) end
    if CUADRO_MS > 7 then CUADROS_LARGOS[c] = { CUADRO_MS, caso .. ":" .. CUADRO_DE } end
    if d > 8 then LARGOS[#LARGOS + 1] = format("%6.1f ms  %s | %s", d, caso, quien) end
    return cerrar(t0, nombre, ...)
  end
  local lanzar = Ta.Lanzar
  Ta.Lanzar = function(clave, fn, fin, avanza)
    return lanzar(clave, fn, fin and function(...)
      local a = ms()
      enFin = clave
      fin(...)
      enFin = nil
      anota(fines, caso .. " | " .. clave, ms() - a)
    end, avanza)
  end
  for _, k in ipairs({ "Instalar", "Abrir", "Def", "Olvidar" }) do espia(Ru.Guias, k, "Guias." .. k) end
  espia(Ru.Vuelta, "Repintar", "Vt.Repintar")
  espia(Ru, "Empezar", "M.Empezar")
  do -- (cada mensaje con su nombre)
    local emitir = N.Emitir
    local function cerrarE(nombre, a, ...)
      local d = ms() - a
      local clave, fin = nil, nil
      if Ta.Actual then clave, fin = Ta.Actual() end
      if clave then anota(dentro, "N.Emitir " .. nombre .. ((enFin or fin) and " [al terminar]" or ""), d, caso .. " | " .. tostring(clave)) end
      return ...
    end
    N.Emitir = function(msg, ...) return cerrarE(tostring(msg), ms(), emitir(msg, ...)) end
  end
  if Ru.GuiaP then espia(Ru.GuiaP, "Flecha", "GuiaP.Flecha") end
  local AG = rawget(_G, "AlfaGuia")
  if AG then for _, k in ipairs({ "Abrir", "Reiniciar", "ElegirPestana", "Registrar", "Cargar" }) do espia(AG, k, "AlfaGuia." .. k) end end
  espia(AlfaDatos, "Instructores", "AD.Instructores")
  espia(G, "Entrenar", "G.Entrenar")
  for _, k in ipairs({ "EnOrden", "MedirParadas", "RevisarUna", "Revisar" }) do espia(Ru.Cerrar, k, "Cr." .. k) end
  for _, k in ipairs({ "Ordenar", "Meter", "Segundos" }) do espia(Ru.Optimo, k, "Op." .. k) end
  espia(Ru.Plan, "Paradas", "P.Paradas")
  espia(Ru.BD, "ConRol", "BD.ConRol")
  local V = N.Viaje
  for _, k in ipairs({ "PedirCamino", "MedirCaminatas", "Segundos", "SegundosEntre" }) do espia(V, k, "V." .. k) end
end

local function quieto()
  for _ = 1, 60 do
    CUADROS_JUEGO(0.5, 60)
    if not Ta.Alguna() then CUADROS_JUEGO(2.5, 60) if not Ta.Alguna() then return end end
  end
end
local function hacer(nombre, fn) caso = nombre collectgarbage() collectgarbage("stop") fn() quieto() collectgarbage("restart") end

if os.getenv("ALFA_CASO") == "lejos" then
  T.Poner({ { 322, true }, { 1275, true }, { 204, true }, { 1199, true }, { 1274, true }, { 691, true }, { 642, true }, 681, 663 })
elseif os.getenv("ALFA_CASO") == "largo" then
  T.Poner({ { 322, true }, 1275, 204, 1199, 303, { 657, true }, { 691, true }, { 642, true }, { 651, true }, 681, 663, 665, 647, 684, 685, 8155, 8260, 8261 })
else
  T.Poner(T.REGISTRO)
end
T.Ir(1417, 0.506, 0.450) T.Diario()
hacer("entrar", function() end)
hacer("entregar", function() H.Elegir("entregar", true) H.Empezar() end)
hacer("tomar", function() T.Tomar(663, false) end)
hacer("terminarla", function() T.Terminar(663) end)
hacer("entregar una", function() local _, v = G.PasoVivo() local q = v and v.objetivos[v.actual].mision if q then T.Entregar(q) end end)
hacer("parar", function() H.Terminar(true) end)
hacer("todo", function() for _, k in ipairs({ "entregar", "cerca" }) do H.Elegir(k, true) end for _, k in ipairs({ "oro", "mandados" }) do H.Elegir(k, false) end H.Empezar() end)
hacer("todo: omitir", function() G.Omitir(G.PasoVivo()) end)
hacer("otra zona", function() T.Ir(1431, 0.5, 0.5) end)
hacer("de vuelta", function() T.Ir(1417, 0.506, 0.450) end)
hacer("parar otra vez", function() H.Terminar(true) end)
hacer("oro", function() for _, k in ipairs({ "entregar", "cerca", "mandados" }) do H.Elegir(k, false) end H.Elegir("oro", true) H.Empezar() end)
hacer("parar el oro", function() H.Terminar(true) end)
hacer("cerrar mis misiones", function() Ru.Cerrar.Armar({ filtro = "todas" }, function() end) end)
hacer("circuito", function() Ru.Circuito.Armar(function() end) end)
hacer("recoger", function() Ru.Recoger.Armar(function() end) end)
hacer("plan: subir rapido", function()
  local r = Ru.NuevaRuta("Subir", { { rama = "xp", cantidad = 5 }, { rama = "xp", cantidad = 5 }, { rama = "oro", cantidad = 3 }, { rama = "clase", cantidad = 3 } })
  Ru.Plan.Armar(r, function(plan)
    if not plan then print("PLAN: no se armo") return end
    Ru.Plan.Compilar(r, plan, function(def) print("PLAN: " .. (def and (#(def.steps or def.pasos or {}) .. " pasos") or "sin guia")) end)
    Ru.Plan.Alternativas(r, r.tramos[1].uid, function(l) print("ALTERNATIVAS: " .. #(l or {})) end)
  end)
end)
hacer("desbloquear", function() Ru.Recoger.Desbloquear(681, function(ok) print("DESBLOQUEAR: " .. tostring(ok)) end) end)
hacer("ciudad", function() Ru.Ciudades.Servicios(1453, function(l) print("CIUDAD: " .. #(l or {})) end) end)
hacer("reputacion", function() Ru.Planes.ConIndiceRep(function() print("REPUTACION lista") end) end)
hacer("un rato de oro", function() H.Rato(30) end)
hacer("abrir la portada", function() SlashCmdList.ALFA("") end)

local function lista(t, nombre, n)
  local l = {}
  for k, p in pairs(t) do l[#l + 1] = { k, p[1], p[2], p[3], p[4] } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(n or 24, #l) do print(format("%s %6.1f ms x%-5d (%7.1f ms en total)  %s  %s", nombre, l[i][2], l[i][3], l[i][4], l[i][1], l[i][5] or "")) end
end
for i = 1, math.min(60, #LARGOS) do print("LARGO " .. LARGOS[i]) end
print("LARGOS (> 8 ms): " .. #LARGOS)
do
  local l = {}
  for _, x in pairs(CUADROS_LARGOS) do l[#l + 1] = x end
  table.sort(l, function(a, b) return a[1] > b[1] end)
  print("CUADROS de más de 7 ms: " .. #l)
  for i = 1, math.min(14, #l) do print(format("CUADRO %5.1f ms  %s", l[i][1], l[i][2])) end
end
lista(piezas, "PEDAZO", 30)
lista(fines, "AL ACABAR")
lista(dentro, "DENTRO", 40)
local m = N.Tarea.Medidas()
print(format("MAX %.1f  PEOR %.1f  QUIEN %s", m.max, m.peor, tostring(m.quien)))
PRUEBA_FIN()
