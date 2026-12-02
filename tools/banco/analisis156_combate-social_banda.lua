-- Análisis 1.5.6 (combate-social): los marcos de Curación al pasar de grupo a banda de 40, y una
-- pelea de banda con la vida y las auras de los 40 llegando en secreto (como en una instancia).
-- banco: BANCO_PERFIL=1
-- Solo mide (no falla):
--   1. lo que cuesta pasar de grupo de 5 a banda de 40 (GROUP_ROSTER_UPDATE): ms, veces que se
--      rehacen los marcos (M.Disponer) y SetAttribute;
--   2. 30 s de pelea de banda: cada segundo UNIT_HEALTH y UNIT_AURA de los 40, con la vida secreta;
--      ms y basura de Curación y de Combate por segundo.
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 banda")
local tipo, n = "none", 0
local CL = { "WARRIOR", "PRIEST", "MAGE", "ROGUE", "HUNTER", "DRUID", "WARLOCK", "PALADIN" }
local function idx(u) return type(u) == "string" and (tonumber(u:match("^raid(%d+)$")) or tonumber(u:match("^party(%d)$"))) end
IsInGroup = function() return tipo ~= "none" end
IsInRaid = function() return tipo == "raid" end
GetNumGroupMembers = function() return n end
local ue0, un0, uc0 = UnitExists, UnitName, UnitClass
UnitExists = function(u)
  local i = idx(u)
  if i then return (tipo == "raid" and u:find("^raid") and i <= n) or (tipo == "party" and u:find("^party") and i < n) end
  return ue0(u)
end
UnitName = function(u) local i = idx(u) if i and UnitExists(u) then return "Lobo" .. i, nil end return un0(u) end
UnitClass = function(u) local i = idx(u) if i and UnitExists(u) then local c = CL[(i % #CL) + 1] return c, c, 1 end return uc0(u) end
UnitGUID = function(u) local i = idx(u) if i then return "Player-1-000000" .. string.format("%02d", i) end if u == "player" then return "Player-1-00000099" end return nil end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitGroupRolesAssigned = function(u) local i = idx(u) if i == 1 then return "TANK" end if i and i % 5 == 0 then return "HEALER" end return "DAMAGER" end
UnitInRange = function() return true, true end
GetRaidRosterInfo = function(i) if i > n then return nil end local c = CL[(i % #CL) + 1] return "Lobo" .. i, 0, math.floor((i - 1) / 5) + 1, 60, c, c, "Zona", true, false, "NONE" end
local secreta = false
UnitHealth = function() if secreta then return SECRETO(3000) end return 3000 end
UnitHealthMax = function() if secreta then return SECRETO(5000) end return 5000 end
UnitHealthPercent = function() if secreta then return SECRETO(0.6) end return 0.6 end
UnitClass = UnitClass

local sets = 0
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Cu = NS_OF("Alfa_Curacion")
A.RelojFiel()
print(("   Curación: marcos de Alfa=%s"):format(tostring(N.Get("curacion", "marcos") or N.Get("curacion", "activo"))))
local disp = 0
if Cu.Disponer then local d0 = Cu.Disponer Cu.Disponer = function(...) disp = disp + 1 return d0(...) end end
local mt = getmetatable(CreateFrame("Frame"))
local i0 = mt.__index
mt.__index = function(t, k)
  local v = i0(t, k)
  if k == "SetAttribute" and type(v) == "function" then return function(self, ...) sets = sets + 1 return v(self, ...) end end
  return v
end

PASO("1. de grupo de 5 a banda de 40", function()
  tipo, n = "party", 5
  FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("GROUP_JOINED")
  A.Seg(3)
  disp, sets = 0, 0
  local kb0, c0 = collectgarbage("count"), PERFIL_RELOJ()
  tipo, n = "raid", 40
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  local ms = (PERFIL_RELOJ() - c0) * 1000
  A.Seg(2)
  print(("   GROUP_ROSTER_UPDATE (grupo -> banda de 40): %.1f ms en el mismo cuadro, %.0f KB; los marcos se rehicieron %d veces; %d SetAttribute"):format(ms, collectgarbage("count") - kb0, disp, sets))
  local l = {}
  for k, v in pairs(PERFIL_T) do l[#l + 1] = { k, v, PERFIL_N[k] } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(6, #l) do print(("      %8.2f ms  x%-4d %6.0f KB  %s"):format(l[i][2] * 1000, l[i][3], PERFIL_KB[l[i][1]] or 0, l[i][1])) end
end)

PASO("2. 30 s de pelea de banda con la vida en secreto", function()
  for k in pairs(PERFIL_T) do PERFIL_T[k] = nil end for k in pairs(PERFIL_N) do PERFIL_N[k] = nil end for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end
  IsInInstance = function() return true, "raid" end
  secreta = true
  S.Combate(true)
  A.MedirTareas()
  A.Olvidar()
  local kb0, c0 = collectgarbage("count"), PERFIL_RELOJ()
  A.Seg(30, function(t)
    for i = 1, 40 do FIRE_EVENT("UNIT_HEALTH", "raid" .. i) FIRE_EVENT("UNIT_AURA", "raid" .. i, { isFullUpdate = false }) end
  end, 0.1)
  local ms, kb = (PERFIL_RELOJ() - c0) * 1000, collectgarbage("count") - kb0
  S.Combate(false)
  secreta = false
  print(("   30 s de banda (todo Alfa, 10 cuadros por segundo): %.1f ms (%.2f ms/s), %.0f KB de basura (%.0f KB/s)"):format(ms, ms / 30, kb, kb / 30))
  local porMod, kbMod = {}, {}
  for k, v in pairs(PERFIL_T) do
    local m = k:match("(Alfa[%w_]*)[\\/]") or "?"
    porMod[m] = (porMod[m] or 0) + v
    kbMod[m] = (kbMod[m] or 0) + (PERFIL_KB[k] or 0)
  end
  local l = {}
  for m, v in pairs(porMod) do l[#l + 1] = { m, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(8, #l) do print(("      %-18s %8.2f ms  %7.0f KB"):format(l[i][1], l[i][2] * 1000, kbMod[l[i][1]] or 0)) end
  local t = {}
  for k, v in pairs(PERFIL_T) do t[#t + 1] = { k, v, PERFIL_N[k] } end
  table.sort(t, function(a, b) return (PERFIL_KB[a[1]] or 0) > (PERFIL_KB[b[1]] or 0) end)
  print("   lo que más basura deja:")
  for i = 1, math.min(6, #t) do print(("      %6.0f KB  %8.2f ms  x%-5d %s"):format(PERFIL_KB[t[i][1]] or 0, t[i][2] * 1000, t[i][3], t[i][1])) end
  A.ImprimirTiempos("tareas del reloj de Alfa en la pelea", 30)
end)

print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
