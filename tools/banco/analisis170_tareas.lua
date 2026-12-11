-- banco: BANCO_FIEL=1
-- Análisis (1.7.0): los pedazos largos del trabajo de fondo de Rutas (en el juego de Toxic, 21,8 ms el peor; meta: 8 ms).
-- Por cada tarea: el tramo más largo entre dos ceder() y dónde empezó, y lo que tarda lo que se hace al terminar.
-- Solo mide (no es de tools/prueba.py). Con ALFA_CASO=largo, un registro de 18 misiones; con
-- ALFA_CASO=lejos, cinco zonas lejanas por ofrecer.
PRUEBA_AREA("1.7.0 tareas")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H, G = Ru.Tareas, AlfaRuta.Hacer, Ru.Guia
local format = string.format
local ms = debugprofilestop
local tramos, fines, caso = {}, {}, "?"
LARGOS, CARGAS = {}, ""
do -- los paquetes que se cargan en medio (en el banco cuesta leerlos; en el juego, menos)
  local load = C_AddOns.LoadAddOn
  C_AddOns.LoadAddOn = function(nombre, ...)
    local t = ms()
    local a, b = load(nombre, ...)
    if ms() - t > 1 then CARGAS = CARGAS .. format("[carga %s %.0f ms]", tostring(nombre), ms() - t) end
    return a, b
  end
end
local function anota(t, k, v, donde)
  local p = t[k]
  if not p then p = { 0, 0, "" } t[k] = p end
  p[2] = p[2] + 1
  if v > p[1] then p[1], p[3] = v, donde or "" end
end
local function donde(n)
  local l = {}
  for s in debug.traceback("", n or 3):gmatch("[^\n]+") do
    local f = s:match("([%w_]+%.lua:%d+)")
    if f and not s:find("banco") and not s:find("Tareas.lua") then l[#l + 1] = f end
    if #l >= 4 then break end
  end
  return table.concat(l, " < ")
end
do
  local lanzar, cede0 = Ta.Lanzar, Ta.Ceder
  local ult, desde, tarea = nil, "", "?"
  local function cede()
    local a = ms()
    if ult then
      anota(tramos, caso .. " | " .. tarea, a - ult, desde .. "  ->  " .. donde(4))
      if a - ult > 8 then LARGOS[#LARGOS + 1] = format("%6.1f ms  %s | %s  %s  ->  %s  %s", a - ult, caso, tarea, desde, donde(4), CARGAS) end
    end
    cede0()
    desde = donde(4)
    CARGAS = ""
    ult = ms()
  end
  Ta.Ceder = cede
  -- (esperar a que se midan los caminos no es trabajo: el cuadro queda libre)
  local esperar = Ta.Esperar
  Ta.Esperar = function(...)
    local a = ms()
    if ult then anota(tramos, caso .. " | " .. tarea, a - ult, desde .. "  ->  (espera)") end
    local r = esperar(...)
    desde, CARGAS, ult = "(tras esperar)", "", ms()
    return r
  end
  Ta.Lanzar = function(clave, fn, fin, avanza)
    return lanzar(clave, function()
      tarea, ult, desde = clave, ms(), "(empieza)"
      local r = fn(cede)
      anota(tramos, caso .. " | " .. clave, ms() - ult, desde .. "  ->  (acaba)")
      ult = nil
      return r
    end, fin and function(...)
      local a = ms()
      fin(...)
      anota(fines, caso .. " | " .. clave, ms() - a)
    end, avanza)
  end
end
-- Que llamada de adentro tarda: la peor de cada una
PEOR = {}
local function espia(t, k, nombre)
  local f = t and t[k]
  if type(f) ~= "function" then return end
  t[k] = function(...)
    local a = ms()
    local r = { f(...) }
    local d = ms() - a
    local p = PEOR[nombre] or { 0, 0, 0 }
    PEOR[nombre] = p
    p[2], p[3] = p[2] + 1, p[3] + d
    if d > p[1] then p[1] = d p[4] = caso .. " (" .. tostring(Ta.Corriendo and "") .. ")" end
    if d > 8 then CARGAS = CARGAS .. format("[%s %.0f ms]", nombre, d) end
    return unpack(r, 1, 12)
  end
end
do
  local V = N.Viaje
  for _, k in ipairs({ "CostoCaminar", "Estimar", "MedirCaminatas", "Caminata", "Segundos", "SegundosEntre", "PedirCamino", "Plan", "Ruta", "Planear" }) do espia(V, k, "V." .. k) end
  for _, k in ipairs({ "Disponible", "FinDe", "Objetivo", "XPPara", "PasosMision", "Puntos", "Viaje", "Oro", "Esfuerzo" }) do espia(Ru.Indice, k, "I." .. k) end
  for _, k in ipairs({ "Mision", "Pnj", "ObjetoMundo", "Objeto", "ConRol", "Cerca", "FinDe", "MazmorraDeMision" }) do espia(Ru.BD, k, "BD." .. k) end
  for _, k in ipairs({ "Mision", "Mundo", "Fuentes", "FuentesDe", "FuentesTodas", "MejorFuente", "Botin", "Instructores", "Siguientes", "ObjetivosDeObjeto", "QuienSuelta", "SueltaConLoVisto", "Elegible", "VendedoresDe", "PrepararIndices", "EnMapa", "Lugares", "AMapa" }) do espia(AlfaDatos, k, "AD." .. k) end
  espia(Ru.Guia, "Entrenar", "G.Entrenar")
end
local function quieto()
  for _ = 1, 40 do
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

local function lista(t, nombre)
  local l = {}
  for k, p in pairs(t) do l[#l + 1] = { k, p[1], p[2], p[3] } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(16, #l) do print(format("%s %6.1f ms x%d  %s  %s", nombre, l[i][2], l[i][3], l[i][1], l[i][4] or "")) end
end
for i = 1, math.min(60, #LARGOS) do print("LARGO " .. LARGOS[i]) end
print("LARGOS (> 8 ms): " .. #LARGOS)
for k, p in pairs(PEOR) do print(format("LLAMADA %-18s peor %6.1f ms, %5d veces, %7.1f ms en total  %s", k, p[1], p[2], p[3], p[4] or "")) end
lista(tramos, "TRAMO")
lista(fines, "AL ACABAR")
print("MAX", N.Tarea.Medidas().max, N.Tarea.Medidas().quien)
PRUEBA_FIN()
