-- Análisis 1.5.6 (rendimiento): la página Manada abierta. Cada 2 s (N.Ticker "manada.pagina") se
-- arma su firma y, si cambió, la página entera se rehace (N.RehacerPagina). Aquí: cuánto cuesta
-- rehacerla una vez, cuánto la firma sola, y cuántas veces se rehizo en 60 s de juego a tiempo real
-- (BANCO_RELOJ_REAL: el reloj de Alfa a su paso) con la manada quieta.
-- banco: BANCO_FIEL=1
local clock = os.clock
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local N = AlfaNucleo
local rehechas = 0
do
  local r0 = N.RehacerPagina
  N.RehacerPagina = function(...) rehechas = rehechas + 1 return r0(...) end
end
Alfa.Fire("SHOW_OPTIONS", "manada")
RUN_TIMERS(3)
local P = NS_OF("Alfa_Manada").Pagina or {}
local view = P.view
print("vista de Manada: " .. tostring(view ~= nil))
-- Rehacer una vez (lo que pasa cada vez que la firma cambia).
local veces, t0 = 5, clock()
collectgarbage("collect") collectgarbage("stop")
local m0 = collectgarbage("count")
for _ = 1, veces do N.RehacerPagina(view) end
local ms, kb = (clock() - t0) * 1000 / veces, (collectgarbage("count") - m0) / veces
collectgarbage("restart")
print(string.format("REHACER la página Manada: %.1f ms y %.0f KB cada vez", ms, kb))
-- 60 s a tiempo real (20 cuadros por segundo; el reloj de Alfa a su paso).
rehechas = 0
BANCO_RELOJ_REAL = true
local R = N.Reloj
collectgarbage("collect") collectgarbage("stop")
m0, t0 = collectgarbage("count"), clock()
for s = 1, 60 do
  for _ = 1, 20 do
    NOW = NOW + 0.05
    if R and R.marco then FIRE(R.marco, "OnUpdate", 0.05) end
  end
end
local ms60, kb60 = (clock() - t0) * 1000, collectgarbage("count") - m0
collectgarbage("restart")
BANCO_RELOJ_REAL = nil
print(string.format("60 s con Manada abierta (reloj de Alfa a su paso): se rehízo %d veces; el reloj de Alfa gastó %.0f ms y dejó %.0f KB", rehechas, ms60, kb60))
local T = N.Tareas and N.Tareas() or {}
for i = 1, math.min(8, #T) do print(string.format("   tarea %-22s %4d veces %7.1f ms", T[i].clave, T[i].veces or 0, T[i].ms or 0)) end
print("errors: " .. #ERRORS)
