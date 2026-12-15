-- Prueba de la 1.7.9 (equipo ia): cuando un jefe te gana yendo solo (73) y el consuelo de Lya tras
-- varias caídas (74).
--
-- 73: Toxic (guerrero 37, solo) cayó 24 veces el 13/12. El aviso decía siempre «Respiren, esperen a que
--     todos tengan maná» en plural. Yendo solo, ahora habla en singular y, desde la segunda caída ante el
--     mismo jefe, dice su nivel y el tuyo: «Es nivel 42 de élite y eres 37: vuelve en 3-4 niveles».
--     Sin nivel conocido, solo el singular.
-- 74: tras 3 caídas Lya ofrecía «Pedir ayuda a la manada» aunque nadie más use Alfa. Con la regla de la
--     tarjeta de élite (AlfaManada.HayQuienCerca): sin nadie, «¿Qué me tumbó?» (si ya hay una caída).
PRUEBA_AREA("1.7.9 ia caidas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local Ly = NS_OF("Alfa_Lya")
local D, Iv = Mz.D, Mz.Intentos

local avisos = {}
local kAviso = K.Aviso
K.Aviso = function(o) if type(o) == "table" then avisos[#avisos + 1] = o end return kAviso(o) end
local function ultimo(id)
  for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end
  return nil
end

local grupo = false
local orig = { IsInGroup = IsInGroup, GetNumGroupMembers = GetNumGroupMembers, UnitLevel = UnitLevel, IsInInstance = IsInInstance }
IsInGroup = function() return grupo end
GetNumGroupMembers = function() return grupo and 5 or 0 end
UnitLevel = function(u) if u == "player" then return 37 end return orig.UnitLevel(u) end
IsInInstance = function() return true, "party" end

local jefe = { id = "644", nombre = "Rhahk'Zor", encuentro = 1051, npc = 644, nivel = 42,
  consejos = { { "Salgan del fuego que deja en el suelo.", "Get out of the fire.", rol = "dano" } } }
local actual, jefes = D.MazmorraActual, D.Jefes
D.MazmorraActual = function() return "deadmines" end
D.Jefes = function(k) if k == "deadmines" then return { jefe } end return {} end
local AD = rawget(_G, "AlfaDatos")
local adListo, adInfo = AD and AD.Listo, AD and AD.Info
if AD then
  AD.Listo = function() return true end
  AD.Info = function(npc) if npc == 644 then return { id = 644, rango = 1, nivelMin = 42, nivelMax = 42 } end return adInfo and adInfo(npc) end
end

local function caer()
  FIRE_EVENT("ENCOUNTER_END", 1051, "Rhahk'Zor", 1, 5, 0)
  RUN_TIMERS(2)
  return ultimo("mazmorras.intentos")
end

PASO("73: yendo solo, en singular", function()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  NOW = NOW + 15 -- (pasó el instante de entrar)
  avisos = {}
  local a = caer()
  if not REVISA(a, "no avisó que caíste ante el jefe") then return end
  print("PRUEBA: " .. tostring(a.titulo) .. " | " .. tostring(a.texto))
  REVISA(a.titulo:find("Caíste", 1, true), "yendo solo el título va en plural: " .. a.titulo)
  REVISA(not a.texto:find("Respiren", 1, true) and a.texto:find("Respira,", 1, true), "yendo solo habla en plural: " .. a.texto)
  REVISA(not a.texto:find("nivel 42", 1, true), "a la primera caída ya dice el nivel (es desde la segunda)")
end)

PASO("73: a la segunda caída, su nivel y el tuyo", function()
  local a = caer()
  if not REVISA(a, "no avisó la segunda caída") then return end
  print("PRUEBA: " .. tostring(a.texto))
  REVISA(a.texto:find("Es nivel 42 de élite y eres 37: vuelve en 3-4 niveles.", 1, true), "no dice el nivel del jefe y el tuyo: " .. a.texto)
end)

PASO("73: sin nivel conocido, solo el singular", function()
  jefe.nivel = nil
  local a = caer()
  REVISA(a and not a.texto:find("nivel", 1, true) and a.texto:find("Respira,", 1, true), "sin nivel conocido dijo otra cosa: " .. tostring(a and a.texto))
  jefe.nivel = 42
end)

PASO("73: en grupo, como siempre", function()
  grupo = true
  local a = caer()
  REVISA(a and a.titulo:find("Cayeron", 1, true) and a.texto:find("Respiren", 1, true) and not a.texto:find("nivel 42", 1, true),
    "en grupo cambió el aviso: " .. tostring(a and a.titulo) .. " | " .. tostring(a and a.texto))
  grupo = false
end)

D.MazmorraActual, D.Jefes = actual, jefes
if AD then AD.Listo, AD.Info = adListo, adInfo end
IsInInstance = orig.IsInInstance

-- 74 -------------------------------------------------------------------------------------------------
local Mo, Ce = Ly.Momentos, Ly.Cerebro
local function consuelo()
  local dd, visto = Ce.DecirDe, nil
  Ce.DecirDe = function(que, c) if que == "consuelo" then visto = c end return true end
  local ok, e = pcall(Mo.Consolar)
  Ce.DecirDe = dd
  if not ok then error(e) end
  local t = {}
  for _, a in ipairs(visto and visto.acciones or {}) do t[a.texto] = a.fn end
  return t, visto
end

PASO("74: sin nadie con Alfa, «¿Qué me tumbó?» en vez de pedir a la manada", function()
  N.Set("manada", "compartir", true)
  local Red = NS_OF("Alfa_Manada").Red
  if Red and Red.OlvidarCerca then Red.OlvidarCerca() end
  N.DatosPersonaje("combate").ultimaCaida = { final = { nombre = "Golpe", quien = "Rhahk'Zor" }, zona = "Las Minas", cuando = time() - 30 }
  local b, c = consuelo()
  REVISA(c, "Lya no consoló")
  REVISA(not b["Pedir ayuda a la manada"], "sin nadie que te oiga, ofrece «Pedir ayuda a la manada» (lleva a nada)")
  REVISA(b["¿Qué me tumbó?"], "sin manada no ofrece «¿Qué me tumbó?»")
  local n = #avisos
  if b["¿Qué me tumbó?"] then b["¿Qué me tumbó?"]() RUN_TIMERS(2) end
  REVISA(ultimo("combate.caida") and #avisos > n, "«¿Qué me tumbó?» no enseñó tu última caída")
end)

-- Revisión: la caída guardada es de ayer y hoy caíste 3 veces sin pelea (altura, ahogado: no se guarda
-- caída nueva). «¿Qué me tumbó?» enseñaría la de ayer como si fuera la de ahora: no se ofrece.
PASO("74: con una caída de ayer, no ofrece «¿Qué me tumbó?»", function()
  local Red = NS_OF("Alfa_Manada").Red
  if Red and Red.OlvidarCerca then Red.OlvidarCerca() end
  N.DatosPersonaje("combate").ultimaCaida = { final = { nombre = "Golpe", quien = "Rhahk'Zor" }, zona = "Las Minas", cuando = time() - 86400 }
  local b, c = consuelo()
  REVISA(c, "Lya no consoló")
  REVISA(not b["¿Qué me tumbó?"], "ofrece «¿Qué me tumbó?» con la caída de ayer (enseñaría lo de ayer como si fuera de ahora)")
  -- Una caída vieja sin hora guardada, tampoco.
  N.DatosPersonaje("combate").ultimaCaida = { final = { nombre = "Golpe", quien = "Rhahk'Zor" }, zona = "Las Minas" }
  b = consuelo()
  REVISA(not b["¿Qué me tumbó?"], "ofrece «¿Qué me tumbó?» con una caída sin hora")
  N.DatosPersonaje("combate").ultimaCaida = { final = { nombre = "Golpe", quien = "Rhahk'Zor" }, zona = "Las Minas", cuando = time() - 30 }
end)

PASO("74: si un lobo te oye, vuelve la manada", function()
  local Red = NS_OF("Alfa_Manada").Red
  local map = N.Cliente.PosicionEnMapa and select(1, N.Cliente.PosicionEnMapa())
  if Red and Red.OirLobo then Red.OirLobo(map or 1429) end
  local b = consuelo()
  REVISA(b["Pedir ayuda a la manada"], "con un lobo cerca ya no ofrece pedir ayuda a la manada (mapa " .. tostring(map) .. ")")
  if Red and Red.OlvidarCerca then Red.OlvidarCerca() end
end)

for k, v in pairs(orig) do _G[k] = v end
K.Aviso = kAviso

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
