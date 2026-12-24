-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
PRUEBA_AREA("zz planfin")
InCombatLockdown = function() return false end
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[642] = true
T.Poner({ 1275, 303 })
local N = T.Entrar()
local M = T.Ru
local G, Pl = M.Guia, M.Planes
local function est(que)
  local t = {}
  for _, x in ipairs((G.Pestanas())) do t[#t+1] = x.id .. (x.activa and "*" or "") .. " " .. x.hechos .. "/" .. x.total end
  local a = Pl.Activo()
  local e = {}
  for _, it in ipairs(M.EnCurso.Lista()) do e[#e+1] = it.tipo .. ":" .. tostring(it.nombre) .. (it.activa and "*" or "") end
  print("ZZ " .. que .. " | tabs " .. table.concat(t, ", ") .. " | plan " .. tostring(a and a.nombre) .. " " .. (a and table.concat({Pl.Avance(a)}, "/") or "") .. " | planes " .. #Pl.Lista() .. " | terminada " .. tostring(M.GuiaTerminada()) .. " | vuelta " .. tostring(M.Personaje().vuelta) .. " | lista " .. table.concat(e, "; "))
end
local function luego() RUN_TIMERS(3) T.Correr() RUN_TIMERS(3) end
local function toma(q) T.log[q] = false FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") luego() end
local function entrega(q) T.log[q], T.hechas[q] = nil, true FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0) FIRE_EVENT("QUEST_LOG_UPDATE") luego() end
local function cerrarTodo() for _ = 1, #G.Pestanas() do G.CerrarPestana(1, true) end M.Personaje().vuelta = nil luego() end
PASO("A sin guia antes, sin plan (690)", function()
  cerrarTodo() est("A0")
  M.Previas.Plan(690) luego() est("A1 armada")
  toma(690) est("A2 tomada")
  entrega(690) est("A3 entregada")
  RUN_TIMERS(30) est("A4 30 s despues")
  local it = M.EnCurso.Lista()[1]
  if it then local f, c = M.Rechazos.Familia(it) print("ZZ familia " .. tostring(f) .. ":" .. tostring(c)) end
end)
PASO("B con guia antes y con plan (651-653)", function()
  cerrarTodo()
  G.Abrir("a/humano/4") luego() est("B0")
  M.Previas.Plan(653) luego() est("B1 armada")
  for _, q in ipairs({ 651, 652, 653 }) do toma(q) entrega(q) est("B2 entregada " .. q) end
  RUN_TIMERS(30) est("B3")
end)
PASO("C seguida encima, IsOnQuest tarda", function()
  cerrarTodo() if Pl.Activo() then Pl.Dejar() end
  toma(207)
  AlfaRuta.LlevameMision(207) luego() est("C1")
  FIRE_EVENT("QUEST_REMOVED", 207) FIRE_EVENT("QUEST_TURNED_IN", 207, 100, 0)
  RUN_TIMERS(0.3)
  T.log[207], T.hechas[207] = nil, true FIRE_EVENT("QUEST_LOG_UPDATE") luego()
  print("ZZ seguida " .. tostring(M.Seguida.Actual())) est("C2")
end)
PRUEBA_FIN()
