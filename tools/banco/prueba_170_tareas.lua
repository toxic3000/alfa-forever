-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (frente R): armar una ruta nunca traba el juego.
--
-- Las rutas y los planes se piensan de fondo, en pedacitos: cada tanto la tarea suelta el cuadro (ceder). Medido con
-- reloj (analisis170_tareas.lua), «Misiones cerca» juntaba 26 ms seguidos y un plan, 15: un objeto que sueltan cien
-- criaturas se estudiaba de un tirón. Los milisegundos cambian con cada PC; aquí se cuenta lo que se lee entre un
-- respiro y otro (fichas de criaturas, objetos y misiones, y los lugares que se comparan).
PRUEBA_AREA("1.7.0 tareas")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local Ta, H, BD = Ru.Tareas, AlfaRuta.Hacer, Ru.BD

local TOPE = 300 -- lecturas seguidas, lo más (hoy, 109; antes, 2222 en «Misiones cerca» y 1736 en un plan)
local van, peor, caso = 0, {}, "?"
local function respira()
  if van > (peor[caso] or 0) then peor[caso] = van end
  van = 0
end
do
  for _, k in ipairs({ "Mision", "Pnj", "ObjetoMundo", "Objeto" }) do
    local f = BD[k]
    BD[k] = function(...) van = van + 1 return f(...) end
  end
  local cerca = BD.Cerca
  BD.Cerca = function(l, ...) van = van + (type(l) == "table" and #l or 1) return cerca(l, ...) end
  local lanzar, cede0 = Ta.Lanzar, Ta.Ceder
  local function cede() respira() return cede0() end
  Ta.Lanzar = function(clave, fn, fin, avanza)
    return lanzar(clave, function()
      van = 0
      local r = fn(cede)
      respira()
      return r
    end, fin, avanza)
  end
end

local function hacer(nombre, fn)
  caso, van = nombre, 0
  fn()
  T.Correr()
  REVISA(peor[nombre] ~= nil, nombre .. ": no corrió ninguna tarea de fondo")
end

T.Poner(T.REGISTRO)
T.Ir(1417, 0.506, 0.450) T.Diario()
local listos = {}
PASO("cada ruta y cada plan sueltan el cuadro a menudo", function()
  hacer("Tu ruta: entregar", function() H.Elegir("entregar", true) H.Empezar() end)
  hacer("Tu ruta: se ajusta al tomar una", function() T.Tomar(663, false) end)
  hacer("Tu ruta: todo", function() for _, k in ipairs({ "entregar", "cerca", "oro" }) do H.Elegir(k, true) end H.Empezar() end)
  H.Terminar(true)
  hacer("Terminar mis misiones", function() Ru.Cerrar.Armar({ filtro = "todas" }, function(d) listos.cerrar = d end) end)
  hacer("Circuito de la zona", function() Ru.Circuito.Armar(function(d) listos.circuito = d end) end)
  hacer("Misiones cerca", function() Ru.Recoger.Armar(function(d) listos.recoger = d end) end)
  hacer("Un plan: subir", function()
    local r = Ru.NuevaRuta("Subir", { { rama = "xp", cantidad = 5 }, { rama = "xp", cantidad = 5 }, { rama = "oro", cantidad = 3 } })
    Ru.Plan.Armar(r, function(plan)
      listos.plan = plan
      if plan then Ru.Plan.Compilar(r, plan, function(d) listos.guia = d end) end
    end)
  end)
  for _, k in ipairs({ "cerrar", "circuito", "recoger", "plan", "guia" }) do REVISA(listos[k], "no se armó: " .. k) end
  local nombres = {}
  for k in pairs(peor) do nombres[#nombres + 1] = k end
  table.sort(nombres, function(a, b) return peor[a] > peor[b] end)
  for _, k in ipairs(nombres) do
    print(("KPI tareas: %-34s %4d lecturas seguidas, lo más"):format(k, peor[k]))
    REVISA(peor[k] <= TOPE, ("%s: %d lecturas sin soltar el cuadro (tope %d)"):format(k, peor[k], TOPE))
  end
end)
PRUEBA_FIN()
