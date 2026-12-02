-- Análisis 1.5.6 (combate-social): un guerrero en grupo pelea 60 s contra 5 enemigos.
-- Solo mide (no falla). Con el reloj fiel a 20 cuadros por segundo:
--   1. lo que cuesta la ayuda de rotación por segundo de pelea (P.Calcular, R.Actualizar), y su basura;
--   2. cuántas veces salta y suena el aviso de reacción (Revancha usable tras cada esquiva, cada 6 s);
--   3. cuántas veces salta y suena el aviso para cortar si tu corte está en recarga todo el rato
--      (el enemigo lanza algo cada 8 s);
--   4. los marcos de Combate en el centro de la pantalla que se enciman (modo «mover»);
--   5. lo que toma el ratón en plena pelea.
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.6 pelea")

-- El guerrero: conoce todo lo de sus tres ramas (nivel 40, como en Forever a media subida).
local SABE, NOMBRE, POR_NOMBRE = {}, {}, {}
local usable = {}
local cdActiva = {}
local function sabe(id) SABE[id] = true NOMBRE[id] = NOMBRE[id] or ("Hechizo" .. id) POR_NOMBRE[NOMBRE[id]] = id end
IsPlayerSpell = function(id) return SABE[id] == true end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return SABE[id] == true end
C_Spell.GetSpellName = function(id) return NOMBRE[id] end
C_Spell.GetSpellInfo = function(x)
  local id = type(x) == "number" and x or POR_NOMBRE[x]
  return id and { spellID = id, name = NOMBRE[id], iconID = 130000 + id } or nil
end
C_Spell.GetSpellTexture = function(id) return 130000 + (tonumber(id) or 0) end
C_Spell.IsSpellUsable = function(id) if usable[id] == nil then return SABE[id] == true, false end return usable[id], false end
C_Spell.IsSpellInRange = function() return true end
C_Spell.GetSpellCooldown = function(id)
  if cdActiva[id] then return { startTime = NOW - 1, duration = 30, isEnabled = true, isActive = true, modRate = 1, isOnGCD = false } end
  return { startTime = 0, duration = 0, isEnabled = true, isActive = false, modRate = 1, isOnGCD = false }
end
C_Spell.GetSpellCooldownDuration = function() return nil end
C_SpellActivationOverlay = C_SpellActivationOverlay or {}
C_SpellActivationOverlay.IsSpellOverlayed = function() return false end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataBySpellName = function() return nil end
UnitLevel = function() return 40 end
UnitPowerType = function() return 1, "RAGE" end
UnitPower = function() return 45 end
UnitPowerMax = function() return 100 end
local enGrupo = true
IsInGroup = function() return enGrupo end
GetNumGroupMembers = function() return 5 end
local CL = { player = "WARRIOR", party1 = "PRIEST", party2 = "MAGE", party3 = "ROGUE", party4 = "HUNTER" }
UnitClass = function(u) local c = CL[u] or "WARRIOR" return c, c, 1 end
local ue = UnitExists
local placas = {}
for i = 1, 5 do placas[i] = { namePlateUnitToken = "nameplate" .. i } end
UnitExists = function(u) if u == "target" or CL[u] or (type(u) == "string" and u:find("^nameplate")) then return true end return ue(u) end
UnitCanAttack = function(_, u) return u == "target" or (type(u) == "string" and u:find("^nameplate") ~= nil) end
UnitIsDeadOrGhost = function() return false end
UnitHealth = function(u) if u == "target" then return 4000 end return 5000 end
UnitHealthMax = function() return 5000 end
UnitGUID = function(u) if u == "target" then return "Creature-0-1-1-1-3100-0000000001" end return "Player-1-0000000" .. (u == "player" and "1" or "2") end
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlates = function() return placas end
local cast = nil
UnitCastingInfo = function(u)
  if u ~= "target" or not cast then return nil end
  return "Descarga de sombras", "", 136197, cast * 1000, (cast + 2) * 1000, false, "Cast-1", false, 686
end
UnitChannelInfo = function() return nil end
UnitDetailedThreatSituation = function() return true, 3, 100, 100, 1000 end
UnitThreatSituation = function() return 3 end
GetShapeshiftFormID = function() return 18 end -- actitud defensiva

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Cb = NS_OF("Alfa_Combate")
for _, rama in ipairs(Cb.PRIORIDADES.WARRIOR) do for _, e in ipairs(rama.lista) do sabe(e.id) end end
for _, d in ipairs(Cb.ReaccionesDeClase and Cb.ReaccionesDeClase() or {}) do for _, id in ipairs(d.ids) do sabe(id) end end
sabe(6552) sabe(72) sabe(6572) sabe(7384)
FIRE_EVENT("SPELLS_CHANGED") FIRE_EVENT("LEARNED_SPELL_IN_TAB")
FIRE_EVENT("GROUP_ROSTER_UPDATE")
A.RelojFiel()
A.Contar()
A.Seg(5)
print(("   rotación=%s rama=%s lista=%d"):format(tostring(Cb.Opt("rotacion")), tostring(Cb.Prioridad.Rama and Cb.Prioridad.Rama()), #(Cb.Prioridad.Lista() or {})))

A.Medir(Cb.Prioridad, "Calcular", "Prioridad.Calcular")
A.Medir(Cb.Prioridad, "Enemigos", "Prioridad.Enemigos")
if Cb.Rotacion then A.Medir(Cb.Rotacion, "Actualizar", "Rotacion.Actualizar") end
if Cb.Reacciones then A.Medir(Cb.Reacciones, "Mostrar", "Reacciones.Mostrar") end
local nombreSonar = Cb.Sonar and "Sonar"
local sonados = {}
if Cb.Sonar then local s0 = Cb.Sonar Cb.Sonar = function(k, ...) sonados[#sonados + 1] = tostring(k) return s0(k, ...) end end
local nSonido = {}
local ns0 = N.Sonido
N.Sonido = function(id, ...) if S.DeAlfa() then nSonido[#nSonido + 1] = { t = A.Ahora(), id = id, de = A.Quien() } end return ns0(id, ...) end

local pelea = {}
PASO("60 s de pelea en grupo: rotación, reacciones y cortes", function()
  cdActiva[6552], cdActiva[6554], cdActiva[72], cdActiva[1671], cdActiva[1672] = true, true, true, true, true -- tus cortes, en recarga todo el rato
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  S.Combate(true)
  A.MedirTareas()
  A.Olvidar()
  local kb0, c0 = collectgarbage("count"), os.clock()
  local t0 = A.Ahora()
  local nSon0 = #nSonido
  local ultimoSeg = -1
  A.Seg(60, function(t)
    local s = math.floor(t - t0)
    if s == ultimoSeg then return end
    ultimoSeg = s
    -- Revancha: usable 5 s tras cada esquiva (una cada 6 s)
    local r = (s % 6) < 5
    if usable[6572] ~= r then
      for _, id in ipairs({ 6572, 6574, 7379, 11600, 11601, 25288 }) do usable[id] = r end
      FIRE_EVENT("SPELL_UPDATE_USABLE")
    end
    -- El enemigo lanza algo que se puede cortar cada 8 s (2 s de lanzamiento)
    if s % 8 == 0 then cast = NOW FIRE_EVENT("UNIT_SPELLCAST_START", "target", "Cast-1", 686)
    elseif s % 8 == 2 and cast then cast = nil FIRE_EVENT("UNIT_SPELLCAST_STOP", "target", "Cast-1", 686) end
    FIRE_EVENT("UNIT_HEALTH", "target") FIRE_EVENT("UNIT_POWER_UPDATE", "player", "RAGE") FIRE_EVENT("UNIT_AURA", "player")
    FIRE_EVENT("SPELL_UPDATE_COOLDOWN") FIRE_EVENT("ACTIONBAR_UPDATE_COOLDOWN")
  end, 0.05)
  local seg = 60
  pelea.ms, pelea.kb = (os.clock() - c0) * 1000, collectgarbage("count") - kb0
  A.ImprimirTiempos("60 s de pelea (20 cuadros por segundo; todo Alfa: " .. ("%.1f ms, %.0f KB de basura"):format(pelea.ms, pelea.kb) .. ")", seg)
  local porDe = {}
  for i = nSon0 + 1, #nSonido do local k = nSonido[i].de:gsub(":%d+$", "") porDe[k] = (porDe[k] or 0) + 1 end
  local l = {}
  for k, v in pairs(porDe) do l[#l + 1] = k .. " x" .. v end
  print(("   sonidos de Alfa en 60 s de pelea: %d (%s); M.Sonar: %s"):format(#nSonido - nSon0, table.concat(l, ", "), table.concat(sonados, ",")))
  A.Reporte("60 s de pelea", t0, A.Ahora(), true)
  S.Combate(false)
  A.Seg(5)
end)

PASO("marcos de Combate que se enciman en el centro (modo mover)", function()
  local AC = rawget(_G, "AlfaCombate")
  local antes = {}
  for _, fr in ipairs(ALL_FRAMES()) do if fr:IsVisible() then antes[fr] = true end end
  if AC and AC.Mover then AC.Mover() end
  A.Seg(1)
  local marcos = {}
  -- solo los de Combate: los que salen al activar el modo mover (los de primer nivel bajo UIParent)
  for _, fr in ipairs(ALL_FRAMES()) do
    if rawget(fr, "_kind") ~= "FontString" and rawget(fr, "_kind") ~= "Texture" and fr:IsVisible() and not antes[fr] and rawget(fr, "_parent") == UIParent then
      local l, b, w, h = fr:GetRect()
      local nombre = fr:GetName()
      if not nombre then
        for _, hijo in ipairs(ALL_FRAMES()) do
          if rawget(hijo, "_parent") == fr and rawget(hijo, "_kind") == "FontString" and (rawget(hijo, "_text") or "") ~= "" then nombre = "«" .. S.Limpio(rawget(hijo, "_text")):sub(1, 30) .. "»" break end
        end
      end
      if l and w and w > 8 and h > 8 then marcos[#marcos + 1] = { fr = fr, l = l, b = b, w = w, h = h, n = nombre or "?" } end
    end
  end
  for _, m in ipairs(marcos) do print(("      marco de Combate %s: %.0fx%.0f en %.0f,%.0f (centro x=%.0f)"):format(m.n, m.w, m.h, m.l, m.b, m.l + m.w / 2)) end
  local enc = {}
  for i = 1, #marcos do
    for j = i + 1, #marcos do
      local a, c = marcos[i], marcos[j]
      local ox = math.min(a.l + a.w, c.l + c.w) - math.max(a.l, c.l)
      local oy = math.min(a.b + a.h, c.b + c.h) - math.max(a.b, c.b)
      if ox > 4 and oy > 4 then enc[#enc + 1] = ("%s (%.0fx%.0f en %.0f,%.0f) con %s (%.0fx%.0f en %.0f,%.0f): %.0fx%.0f"):format(a.n, a.w, a.h, a.l, a.b, c.n, c.w, c.h, c.l, c.b, ox, oy) end
    end
  end
  print(("   %d marcos a la vista bajo UIParent en modo mover; %d pares encimados:"):format(#marcos, #enc))
  for i = 1, math.min(25, #enc) do print("      " .. enc[i]) end
  if AC and AC.Mover then AC.Mover() end
  A.Seg(1)
end)

PASO("lo que toma el ratón en plena pelea", function()
  S.Combate(true)
  cast = NOW FIRE_EVENT("UNIT_SPELLCAST_START", "target", "Cast-1", 686)
  for _, id in ipairs({ 6572 }) do usable[id] = false end FIRE_EVENT("SPELL_UPDATE_USABLE") A.Seg(1, nil, 0.05)
  usable[6572] = true FIRE_EVENT("SPELL_UPDATE_USABLE") A.Seg(1, nil, 0.05)
  local r = RATON_RESUMEN and RATON_RESUMEN() or nil
  print("   lo que toma el ratón (RATON_RESUMEN, visibles que toman clic o rueda):")
  for l in tostring(r or "(sin barrido)"):gmatch("[^\n]+") do print("      " .. l) end
  S.Combate(false)
end)

print(("   errores de Lua: %d, bloqueos: %d"):format(#ERRORS, #S.bloqueos))
PRUEBA_FIN()
