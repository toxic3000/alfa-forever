-- Análisis de la 1.7.9 (mejora 21): qué tarea de la cola de la Enciclopedia hace los pasos largos (reloj de la máquina).
-- En el juego: 74 ms en Alfa_Enciclopedia/Base.lua:157 al tocar «Buscar en la Enciclopedia» en un jefe, sin saber cuál.
-- Aquí: abrir un jefe (pnj), un objeto, la lista de pnj y de objetos y el botín de una zona, y los pasos de más de
-- M.PASO_LARGO ms por tarea (M.pasosLargos, Base.lua).
local reloj = PERFIL_RELOJ or os.clock
debugprofilestop = function() return reloj() * 1000 end
PRUEBA_ENTRAR()
local E = NS_OF("Alfa_Enciclopedia")
E.PASO_LARGO = tonumber(os.getenv and os.getenv("BANCO_PASO") or "") or 2
local function correr() for _ = 1, 400 do RUN_TIMERS(1) end end
for _, q in ipairs({ { "pnj", 11520 }, { "pnj", 7800 }, { "objeto", 2589 }, { "pnj" }, { "objeto" }, { "raro" }, { "mision" } }) do
  AlfaEnciclopedia.Abrir(q[1], q[2])
  correr()
end
if AlfaEnciclopedia.BotinZona then AlfaEnciclopedia.BotinZona(1429) correr() end
local l = {}
for k, ms in pairs(E.pasosLargos) do l[#l + 1] = { k, ms } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for _, x in ipairs(l) do print(("PASO %-40s %6.1f ms"):format(x[1], x[2])) end
PRUEBA_FIN()
