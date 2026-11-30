-- Medición (no es prueba): lo que cuesta abrir cada página de Alfa, en frío (la
-- primera vez) y en caliente (la segunda), en ms y KB de basura. Sirve con
-- builds viejos (1.4.9) para comparar: solo usa A.Fire("SHOW_OPTIONS", id).
--   python -I tools/escena.py medir_paginas.lua   (ALFA_DIST=<otro build>)
local reloj = os.clock
math.randomseed(139)
BANCO_LETRA = 0.64
FIRE_EVENT("PLAYER_LOGIN")
do
  local N, B = AlfaNucleo, AlfaBienvenida
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
end
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(10)
if AlfaBienvenida then AlfaBienvenida.Pendiente = function() return false end end
local N, A = AlfaNucleo, Alfa
if N.Entrando then N.Entrando = function() return false end end
if AlfaLya and AlfaLya.Callar then pcall(AlfaLya.Callar, true) end

local function medir(fn)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  local ok, e = pcall(fn)
  local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  if not ok then print("ERROR medir", e) end
  return ms, kb
end
-- La ventana misma (la primera vez que se abre Alfa), con una página ligera.
do
  local ms, kb = medir(function() A.Fire("SHOW_OPTIONS", os.getenv("MEDIR_PRIMERA") or "planes") end)
  print(string.format("VENTANA primera vez (planes) %7.1f ms %8.0f KB", ms, kb))
  RUN_TIMERS(3)
end
local ids = {}
for _, spec in ipairs(N.modulos or {}) do ids[#ids + 1] = spec.id end
table.sort(ids)
local REPS = tonumber(os.getenv and os.getenv("MEDIR_REPS") or "") or 3
for _, id in ipairs(ids) do
  local antes = {} for n in pairs(LOADED) do antes[n] = true end
  local fms, fkb = medir(function() A.Fire("SHOW_OPTIONS", id) end)
  for n in pairs(LOADED) do if not antes[n] then print("CARGO", id, n) end end
  RUN_TIMERS(3)
  -- en caliente: ir a otra y volver, el mejor de REPS (el banco comparte la máquina)
  local cms, ckb = math.huge, 0
  for _ = 1, REPS do
    A.Fire("SHOW_OPTIONS", "inicio")
    RUN_TIMERS(1)
    local a, b = medir(function() A.Fire("SHOW_OPTIONS", id) end)
    if a < cms then cms, ckb = a, b end
    RUN_TIMERS(1)
  end
  print(string.format("PAGINA %-14s frio %7.1f ms %8.0f KB | caliente %7.1f ms %8.0f KB", id, fms, fkb, cms, ckb))
end
