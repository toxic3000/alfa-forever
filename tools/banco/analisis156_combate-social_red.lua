-- Análisis 1.5.6 (combate-social): el tráfico de la Red de La Jauría y del grupo.
-- banco: BANCO_PERFIL=1
-- Solo mide (no falla). Un lobo de una hermandad con Alfa:
--   1. lo que manda solo en sus primeros 15 min (de fábrica: sin compartir su ubicación), caminando
--      y haciendo misiones; por tipo y por canal;
--   2. lo mismo compartiendo su ubicación (manada.compartir), con el canal oculto listo;
--   3. lo que le cuesta oír a 39 lobos: una pregunta del censo (¿responde?), 39 respuestas del censo
--      y 5 min de posiciones de 39 lobos por el canal (una cada 10 s cada uno);
--   4. en un grupo de 5 con Alfa: lo que sale por PARTY (prefijo «Alfa») con el registro de misiones
--      cambiando cada 3 s durante 2 min, y si alguna vez pasa de 1 mensaje por segundo.
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 red")
IsInGuild = function() return true end
GetGuildInfo = function(u) if u == "player" then return "La Jauría", "Lobo", 3 end return nil end
GetNumGuildMembers = function() return 40, 40, 40 end
local canalNum = nil
GetChannelName = function(n) if canalNum and type(n) == "string" then return canalNum, n end return 0, nil end
local enGrupo = false
IsInGroup = function() return enGrupo end
GetNumGroupMembers = function() return enGrupo and 5 or 0 end
local NOMBRES = { party1 = "Colmillo", party2 = "Luna", party3 = "Aullido", party4 = "Garra" }
local un0 = UnitName
UnitName = function(u) if enGrupo and NOMBRES[u] then return NOMBRES[u], nil end return un0(u) end
local ue0 = UnitExists
UnitExists = function(u) if enGrupo and NOMBRES[u] then return true end return ue0(u) end
UnitIsConnected = function() return true end
UnitInParty = function(n) if not enGrupo then return false end for _, x in pairs(NOMBRES) do if x == n or (type(n) == "string" and n:find("^" .. x)) then return true end end return false end

-- Lo que sale, con su momento
local salen = {}
local soloOir, soloKb = 0, 0
local real = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(pre, texto, canal, dest)
  salen[#salen + 1] = { t = NOW, pre = pre, texto = texto, canal = canal, dest = dest }
  return 0
end
local function resumen(desde, hasta, titulo)
  local porTipo, n, bytes = {}, 0, 0
  local porSeg, pico = {}, 0
  for _, m in ipairs(salen) do
    if m.t >= desde and m.t <= hasta then
      n = n + 1 bytes = bytes + #m.texto
      local tipo = m.pre .. " " .. (m.texto:match("^(%d%a)") or m.texto:sub(1, 2)) .. " " .. tostring(m.canal)
      porTipo[tipo] = (porTipo[tipo] or 0) + 1
      local s = math.floor(m.t)
      porSeg[s] = (porSeg[s] or 0) + 1
      if porSeg[s] > pico then pico = porSeg[s] end
    end
  end
  local l = {}
  for k, v in pairs(porTipo) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  local min = math.max(1, (hasta - desde) / 60)
  print(("   == %s: %d mensajes (%.1f por minuto, %d bytes), pico %d en un mismo segundo"):format(titulo, n, n / min, bytes, pico))
  for _, x in ipairs(l) do print(("      %-28s %4d"):format(x[1], x[2])) end
end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local MN = NS_OF("Alfa_Manada")
local R = MN.Red
A.RelojFiel()
A.Contar()
local yo = { x = 40, y = 50 }
local Cl = N.Cliente
local mapa = 1411
if MN.U and MN.U.MiPosicion then MN.U.MiPosicion = function() return mapa, yo.x, yo.y end end
local function caminar(t) yo.x = 40 + (t % 600) / 30 yo.y = 50 + math.sin(t / 50) * 3 end
local q = 80000
local function jugar(seg)
  local t0 = A.Ahora()
  A.Seg(seg, function(t)
    local s = t - t0
    caminar(t)
    if s % 90 == 10 then q = q + 1 FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") end
    if s % 30 == 15 then FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end
    if s % 300 == 200 then FIRE_EVENT("ZONE_CHANGED_NEW_AREA") end
    FIRE(R.motor, "OnUpdate", 1)
  end)
end

PASO("1. de fábrica (sin compartir): 15 min", function()
  print(("   manada.compartir=%s censo=%s aprendeCompartir=%s"):format(tostring(N.Get("manada", "compartir")), tostring(N.Get("manada", "censo")), tostring(N.Get("manada", "aprendeCompartir"))))
  local a = NOW
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  jugar(900)
  resumen(a, NOW, "de fábrica, 15 min tras entrar")
end)

PASO("2. compartiendo tu ubicación (canal oculto listo): 15 min", function()
  N.Set("manada", "compartir", true)
  canalNum = 5
  FIRE_EVENT("CHANNEL_UI_UPDATE") FIRE_EVENT("CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "5. x", "", "", 0, 5, "x")
  if MN.Canal and MN.Canal.Entrar then pcall(MN.Canal.Entrar) end
  local a = NOW
  jugar(900)
  print(("   vía de la Red: %s"):format(tostring((R.Via()))))
  resumen(a, NOW, "compartiendo, 15 min")
end)

PASO("3. oír a 39 lobos", function()
  local function llega(texto, quien, canal, dest) FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto .. "|^2|~H", canal, quien, dest) end
  local limpiar = function() for k in pairs(PERFIL_T) do PERFIL_T[k] = nil end for k in pairs(PERFIL_N) do PERFIL_N[k] = nil end for k in pairs(PERFIL_KB) do PERFIL_KB[k] = nil end end
  -- 3a. Alguien entra y pregunta «¿quién anda?»: ¿respondo?
  local a = NOW
  llega("1k|q", "Nuevo-Reino", "GUILD")
  A.Seg(15, function() FIRE(R.motor, "OnUpdate", 1) end)
  local resp = 0
  for _, m in ipairs(salen) do if m.t >= a and m.texto:find("^1k|v") and m.canal == "GUILD" then resp = resp + 1 end end
  print(("   3a. a una pregunta del censo respondo por toda la hermandad (GUILD): %d mensaje(s); con 40 conectados son 39 respuestas por cada lobo que entra"):format(resp))
  -- 3b. 39 respuestas del censo
  limpiar()
  local kb0, c0 = collectgarbage("count"), os.clock()
  for i = 1, 39 do llega(("1k|v|1.5.5|%d|1411"):format(20 + i), "Lobo" .. i .. "-Reino", "GUILD") end
  print(("   3b. 39 respuestas del censo: %.2f ms, %.0f KB"):format((os.clock() - c0) * 1000, collectgarbage("count") - kb0))
  -- 3c. 5 min de posiciones de 39 lobos por el canal (una cada 10 s cada uno: 3,9 por segundo)
  limpiar()
  local n = 0
  soloOir, soloKb = 0, 0
  kb0, c0 = collectgarbage("count"), os.clock()
  local t0 = A.Ahora()
  A.Seg(300, function(t)
    local s = math.floor(t - t0)
    for i = 1, 39 do
      if (s + i) % 10 == 0 then
        n = n + 1
        local m0, r0 = collectgarbage("count"), PERFIL_RELOJ()
        llega(("1P|1411|%.2f|%.2f|%d|WARRIOR"):format(30 + (s % 40), 40 + i / 3, 20 + i), "Lobo" .. i .. "-Reino", "CHANNEL")
        soloOir, soloKb = soloOir + (PERFIL_RELOJ() - r0), soloKb + math.max(0, collectgarbage("count") - m0)
      end
    end
  end)
  local ms = (os.clock() - c0) * 1000
  print(("   3c. solo oírlas (CHAT_MSG_ADDON de la Red): %.2f ms en total, %.4f ms y %.2f KB por mensaje"):format(soloOir * 1000, soloOir * 1000 / math.max(1, n), soloKb / math.max(1, n)))
  print(("   3c. %d posiciones de 39 lobos en 5 min (con todo Alfa corriendo esos 5 min): %.1f ms, %.0f KB"):format(n, ms, collectgarbage("count") - kb0))
  local l = {}
  for k, v in pairs(PERFIL_T) do if k:find("Manada") or k:find("CHAT_MSG_ADDON") then l[#l + 1] = { k, v, PERFIL_N[k] } end end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(8, #l) do print(("      %8.2f ms  x%-5d %6.0f KB  %s"):format(l[i][2] * 1000, l[i][3], PERFIL_KB[l[i][1]] or 0, l[i][1])) end
end)

PASO("4. grupo de 5 con Alfa: lo que sale por PARTY", function()
  enGrupo = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("GROUP_JOINED")
  A.Seg(10, function() FIRE(R.motor, "OnUpdate", 1) end)
  -- los 4 dicen que usan Alfa (saludo del prefijo «Alfa»)
  for _, n in pairs(NOMBRES) do FIRE_EVENT("CHAT_MSG_ADDON", "Alfa", "1Y|1.5.5", "PARTY", n .. "-Reino") end
  A.Seg(10, function() FIRE(R.motor, "OnUpdate", 1) end)
  local a = NOW
  local t0 = A.Ahora()
  local nivelXp = 0
  A.Seg(120, function(t)
    local s = math.floor(t - t0)
    if s % 3 == 0 then FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", "player") end
    if s % 5 == 0 then nivelXp = nivelXp + 1 FIRE_EVENT("PLAYER_XP_UPDATE", "player") end
    FIRE(R.motor, "OnUpdate", 1)
  end, 0.5)
  resumen(a, NOW, "grupo de 5, registro cambiando cada 3 s, 2 min")
end)

print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
