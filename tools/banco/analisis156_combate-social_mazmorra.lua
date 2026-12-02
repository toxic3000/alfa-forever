-- Análisis 1.5.6 (combate-social): una vuelta entera a las Minas de la Muerte en grupo de 5.
-- banco: BANCO_PERFIL=1
-- Solo mide (no falla). Lo que el jugador ve y oye al entrar, en cada jefe, al caer el grupo
-- una vez, al terminar y al salir; y lo que cuesta cada momento (ENCOUNTER_END, entrar).
-- Con el reloj fiel, los Momentos y la entrada en silencio como en el juego, Lya a la vista
-- con lo de fábrica de una cuenta nueva («Lo importante»).
BANCO_MOMENTOS = true
BANCO_ENTRADA = true
local date0 = date
date = function(fmt, ...) if fmt == "%H" then return "16" end return date0(fmt, ...) end
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 mazmorra")

-- El grupo
local NOMBRES = { player = "Lobato", party1 = "Colmillo", party2 = "Luna", party3 = "Aullido", party4 = "Garra" }
local CL = { player = "WARRIOR", party1 = "PRIEST", party2 = "MAGE", party3 = "ROGUE", party4 = "HUNTER" }
local ROL = { player = "TANK", party1 = "HEALER", party2 = "DAMAGER", party3 = "DAMAGER", party4 = "DAMAGER" }
local adentro, grupo = false, false
local un0, uc0, ue0 = UnitName, UnitClass, UnitExists
UnitName = function(u) if grupo and NOMBRES[u] then return NOMBRES[u], nil end return un0(u) end
UnitClass = function(u) local c = CL[u] if c and (grupo or u == "player") then return c, c, 1 end return uc0(u) end
UnitExists = function(u) if grupo and NOMBRES[u] then return true end if u == "target" or u == "boss1" then return adentro end return ue0(u) end
UnitGroupRolesAssigned = function(u) return ROL[u] or "NONE" end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitLevel = function() return 20 end
UnitGUID = function(u)
  if u == "player" then return "Player-1-00000001" end
  if NOMBRES[u] then return "Player-1-0000000" .. u:sub(-1) end
  if u == "boss1" or u == "target" then return "Creature-0-1-36-1-" .. tostring(BOSS_NPC or 644) .. "-0000000001" end
  return nil
end
UnitHealth = function() return 4000 end
UnitHealthMax = function() return 5000 end
IsInGroup = function() return grupo end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grupo and 5 or 0 end
UnitInParty = function(u) return grupo and NOMBRES[u] ~= nil end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Kalimdor", "none", 0, "", 0, 0, false, 1, 0
end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz.D
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
A.RelojFiel()
A.Contar()
local AL = rawget(_G, "AlfaLya")
if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
if os.getenv("AN_LYA") then N.Set("lya", "frecuencia", os.getenv("AN_LYA")) end
A.Seg(120) -- pasa la entrada en silencio
local key = D.Clave(36)
local jefes = key and D.Jefes(key) or {}
print(("   mazmorra %s, %d jefes; Lya frecuencia=%s visible=%s"):format(tostring(key), #jefes, tostring(N.Get("lya", "frecuencia")), tostring(NS_OF("Alfa_Lya").UI.Visible())))

local function perfilTop(titulo, n, filtro)
  local l = {}
  for k, t in pairs(PERFIL_T) do if (not filtro or k:find(filtro)) then l[#l + 1] = { k, t, PERFIL_N[k] } end end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(("   -- %s"):format(titulo))
  for i = 1, math.min(n, #l) do print(("      %8.2f ms  x%-4d %6.0f KB  %s"):format(l[i][2] * 1000, l[i][3], PERFIL_KB[l[i][1]] or 0, l[i][1])) end
end
local function limpiarPerfil() for k in pairs(PERFIL_T) do PERFIL_T[k] = nil end for k in pairs(PERFIL_N) do PERFIL_N[k] = nil end for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end end

local fases = {}
local function fase(nombre, fn)
  local a = A.Ahora()
  fn()
  fases[#fases + 1] = { nombre, a, A.Ahora() }
end
local function pelea(seg, enc)
  S.Combate(true)
  A.Seg(seg, function(t)
    FIRE_EVENT("UNIT_HEALTH", "target") FIRE_EVENT("UNIT_HEALTH", "party" .. (math.floor(t) % 4 + 1)) FIRE_EVENT("UNIT_AURA", "player")
  end)
  S.Combate(false)
end

PASO("entrar a la mazmorra en grupo", function()
  grupo = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("GROUP_JOINED")
  A.Seg(30)
  fase("entrar", function()
    adentro = true
    limpiarPerfil()
    local c0 = os.clock()
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
    print(("   al entrar (eventos): %.1f ms"):format((os.clock() - c0) * 1000))
    perfilTop("lo que más costó al entrar (oyentes)", 8, "^oyente")
    A.Seg(90)
  end)
end)

PASO("los jefes (uno con una caída del grupo)", function()
  for i, j in ipairs(jefes) do
    BOSS_NPC = tonumber(j.npc) or 644
    fase("jefe " .. i .. " " .. tostring(j.nombre), function()
      pelea(20) -- los bichos de antes
      A.Seg(30)
      local enc = tonumber(j.encuentro) or (900 + i)
      if i == 2 then
        FIRE_EVENT("ENCOUNTER_START", enc, j.nombre or "Jefe", 1, 5)
        pelea(30)
        FIRE_EVENT("ENCOUNTER_END", enc, j.nombre or "Jefe", 1, 5, 0)
        A.Seg(60)
      end
      FIRE_EVENT("ENCOUNTER_START", enc, j.nombre or "Jefe", 1, 5)
      pelea(45)
      limpiarPerfil()
      local c0 = os.clock()
      FIRE_EVENT("ENCOUNTER_END", enc, j.nombre or "Jefe", 1, 5, 1)
      FIRE_EVENT("BOSS_KILL", enc, j.nombre or "Jefe")
      A.Seg(1)
      print(("   jefe %d (%s, encuentro %s): ENCOUNTER_END + 1 s: %.1f ms"):format(i, tostring(j.nombre), tostring(enc), (os.clock() - c0) * 1000))
      perfilTop("lo que más costó al vencerlo", 4)
      FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cff1eff00|Hitem:5191::::::::20:::::::::|h[Cabeza de Grisu]|h|r.", "", "", "", "Lobato")
      A.Seg(90)
    end)
  end
end)

PASO("un jefe que los datos no traen (como los de Forever)", function()
  fase("jefe nuevo de Forever", function()
    BOSS_NPC = 240001
    FIRE_EVENT("ENCOUNTER_START", 99901, "Jefe de Forever", 1, 5)
    pelea(30)
    limpiarPerfil()
    local c0 = os.clock()
    FIRE_EVENT("ENCOUNTER_END", 99901, "Jefe de Forever", 1, 5, 1)
    A.Seg(1)
    print(("   jefe nuevo (encuentro 99901): ENCOUNTER_END + 1 s: %.1f ms"):format((os.clock() - c0) * 1000))
    perfilTop("lo que más costó al vencerlo", 4)
    A.Seg(30)
  end)
end)

PASO("salir de la mazmorra", function()
  fase("salir", function()
    adentro = false
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA") FIRE_EVENT("ZONE_CHANGED")
    A.Seg(120)
  end)
end)

for _, fz in ipairs(fases) do A.Reporte(fz[1], fz[2], fz[3], true) end
A.Reporte("TODA LA VUELTA", fases[1] and fases[1][2] or 0, A.Ahora(), false)
print(("   chat de Alfa en tu ventana: %d líneas; mensajes a otros: %d"):format(#S.chat, #S.enviados))
for i = 1, math.min(12, #S.enviados) do print("      " .. S.enviados[i]:sub(1, 150)) end
print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
