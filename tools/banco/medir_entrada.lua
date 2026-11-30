-- Medir la entrada (1.5.0, carga contra la 1.4.6): quién asigna memoria y quién carga paquetes
-- a pedido al entrar. Correr con BANCO_PERFIL=1 (y BANCO_FIEL=1, como tools/paridad.py --carga):
--   BANCO_PERFIL=1 BANCO_FIEL=1 python -I tools/escena.py medir_entrada.lua
-- Imprime lo que más memoria asignó (manejadores de eventos, relojes y oyentes), los paquetes que
-- se cargaron a pedido con quién los pidió, y el total de la entrada (como paridad_carga.lua).
local clock = os.clock
if os.getenv("MEDIR_SIN_GUIA") == "1" then BANCO_ELEGIR_GUIA = false end
local function hastaQuieto() for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end end
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local N = AlfaNucleo
collectgarbage("collect")
collectgarbage("stop")
local m0, t0 = collectgarbage("count"), clock()
FIRE_EVENT("PLAYER_LOGIN")
local B = rawget(_G, "AlfaBienvenida")
N.Datos("bienvenida").respondio = B and B.VERSION or 99
N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
if B then B.Pendiente = function() return false end end
if N.Entrando then N.Entrando = function() return false end end
hastaQuieto()
local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
collectgarbage("restart")
print(string.format("ENTRAR %.0f ms, %.0f KB asignados", ms, kb))
local l = {}
for k, v in pairs(PERFIL_KB or {}) do l[#l + 1] = { k, v, (PERFIL_T or {})[k] or 0, (PERFIL_N or {})[k] or 0 } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for i = 1, math.min(25, #l) do print(string.format("KB %8.0f  %6.0f ms  x%-5d %s", l[i][2], l[i][3] * 1000, l[i][4], l[i][1])) end
for _, p in ipairs(rawget(_G, "PERFIL_PIDIO") or {}) do
  print(string.format("PIDIO %s %.0f ms", tostring(p[1]), (p[2] or 0) * 1000))
  local tb = tostring(p[3] or "")
  local n = 0
  for linea in tb:gmatch("[^\n]+") do
    if linea:find("Alfa", 1, true) and not linea:find("api.lua", 1, true) then
      print("     " .. linea:gsub("^%s+", ""))
      n = n + 1
      if n >= 6 then break end
    end
  end
end
-- MEDIR_ABRIR=planes (o enciclopedia): además, lo que cuesta abrirla la primera vez
local abrir = os.getenv("MEDIR_ABRIR")
if abrir and abrir ~= "" then
  for k in pairs(PERFIL_KB or {}) do PERFIL_KB[k] = nil end
  PERFIL_PIDIO = {}
  collectgarbage("collect")
  collectgarbage("stop")
  local a0, c0 = collectgarbage("count"), clock()
  if abrir == "enciclopedia" then SlashCmdList.ALFA("enciclopedia") else Alfa.Fire("SHOW_OPTIONS", abrir) end
  hastaQuieto()
  local ms2, kb2 = (clock() - c0) * 1000, collectgarbage("count") - a0
  collectgarbage("restart")
  print(string.format("ABRIR %s %.0f ms, %.0f KB asignados", abrir, ms2, kb2))
  local l2 = {}
  for k, v in pairs(PERFIL_KB or {}) do l2[#l2 + 1] = { k, v, (PERFIL_T or {})[k] or 0, (PERFIL_N or {})[k] or 0 } end
  table.sort(l2, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(15, #l2) do print(string.format("KB2 %8.0f %6.0f ms x%-5d %s", l2[i][2], l2[i][3] * 1000, l2[i][4], l2[i][1])) end
  for _, p in ipairs(PERFIL_PIDIO or {}) do print("PIDIO2 " .. tostring(p[1])) end
end
print("errors: " .. #ERRORS)
