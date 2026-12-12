-- Prueba de la 1.7.2 (35): el plano y tu lugar en la mazmorra se comprueban solos en el juego.
--
--   Antes: la sonda (H7) solo decía si el juego da tu lugar, no si ese lugar es el del plano. Ahora, al entrar por la puerta
--   y al empezar y acabar la pelea con cada jefe, se guarda tu lugar; fuera de combate se compara con el del plano y
--   /alfa confirmar dice cuántos coinciden y a cuántas yardas (Alfa_Mazmorras/Contraste.lua).
--   1. En los planos de Alfa, si el juego te pone donde está un jefe, tu flecha sale en su piso y junto a él.
--   2. Coincide: se marca «sí» solo, con números y sin nada en pantalla.
--   3. El juego no lo da, o lo da secreto: queda anotado cuántas veces.
--   4. Las coordenadas vienen cambiadas: se marca «no» y dice cómo.
--   5. Te invocan adentro: lejos de la puerta no es un error.
--   6. En combate solo se lee tu lugar: nada se compara ni se carga.
PRUEBA_AREA("1.7.2 lugar en la mazmorra")
local adentro, instancia = false, 36
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Mazmorra", "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N, K, AD = AlfaNucleo, AlfaNucleo.Kit, AlfaDatos
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Ct = Mz.D, Mz.MapaDentro, Mz.Contraste
AD.Cargar()
C_Map.GetBestMapForUnit = (function(f) return function(u) if adentro then return nil end return f(u) end end)(C_Map.GetBestMapForUnit)
N.Set(D.ID, "historia", false)

local pos, secreto = nil, false -- { wx, wy, z, inst }
local UP0 = UnitPosition
UnitPosition = function(u)
  if not adentro then return UP0 and UP0(u) end
  if u ~= "player" or not pos then return nil end
  if secreto then return SECRETO(pos[1]), SECRETO(pos[2]), SECRETO(pos[3]), SECRETO(pos[4]) end
  return pos[1], pos[2], pos[3], pos[4] or instancia
end
local avisos = 0
for _, f in ipairs({ "Aviso", "Anuncio" }) do
  local f0 = K[f]
  K[f] = function(...) avisos = avisos + 1 return f0(...) end
end

local function esperar(seg) for _ = 1, math.floor(seg / 0.1) do TIEMPO(0.1) end end
local function entrar(mapa, x, y, z)
  instancia, adentro = mapa, true
  pos = x and { x, y, z, mapa } or nil
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  esperar(10)
end
local function salir()
  adentro, pos, secreto = false, nil, false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  esperar(3)
end
local function pelear(j, x, y, z)
  pos = x and { x, y, z, instancia } or pos
  FIRE_EVENT("ENCOUNTER_START", j.encuentro, "Jefe", 1, 5)
  FIRE_EVENT("ENCOUNTER_END", j.encuentro, "Jefe", 1, 5, 1)
  esperar(7)
end
local function olvidar() N.Datos("mazmorras").contraste = nil N.Probado("mazmorras.coincide", nil) end
local function punto()
  for _, p in ipairs(N.PuntosPorProbar()) do if p.id == "mazmorras.coincide" then return p end end
  return {}
end
local PLANOS = { 389, 43, 36, 33, 48, 34, 90, 47, 189, 129, 70, 209, 349, 109, 230, 229, 429, 289, 329 }

PASO("Donde está un jefe, tu flecha sale junto a él y en su piso", function()
  REVISA(type(Md.VistaDe) == "function", "no se puede preguntar la vista de un punto (Md.VistaDe)")
  if not Md.VistaDe then return end
  local vistos, otro, lejos, peor = 0, 0, 0, 0
  for _, mapa in ipairs(PLANOS) do
    local key = AD.ClaveMazmorra(mapa)
    local plano, pp = AD.PlanoMazmorra(mapa), Md.PlanoPropio(key)
    for _, j in ipairs(pp and D.Jefes(key) or {}) do
      local q = pp.jefes[j.id]
      local d
      for _, p in ipairs(plano.jefes) do if p.wx and p.npc and p.npc == tonumber(j.npc) then d = p end end
      if q and d then
        vistos = vistos + 1
        local i = Md.VistaDe(pp, d.wx, d.wy, d.z)
        if i ~= q.vista then otro = otro + 1 print("  otro piso:", key, j.npc, i, q.vista) end
        -- (los encimados se apartan un poco para leerse: como mucho, su tope)
        local v = pp.vistas[q.vista]
        local x, y = Md.APlano(v.caja, d.wx, d.wy)
        local dx, dy = (x - q.x) * v.caja.ancho, (y - q.y) * v.caja.alto
        local r = math.sqrt(dx * dx + dy * dy) / math.max(v.caja.ancho, v.caja.alto)
        peor = math.max(peor, r)
        if r > 0.12 then lejos = lejos + 1 print("  lejos:", key, j.npc, r) end
      end
    end
  end
  print(("lugar: %d jefes, %d en otro piso, %d lejos de su calavera (el peor, %.1f %% del plano)"):format(vistos, otro, lejos, peor * 100))
  REVISA(vistos >= 120, "solo se revisaron " .. vistos .. " jefes")
  REVISA(otro == 0, otro .. " jefes: tu flecha saldría en otro piso")
  REVISA(lejos == 0, lejos .. " jefes: tu flecha saldría lejos de su calavera")
end)

local function lugares(mapa)
  local p = AD.PlanoMazmorra(mapa)
  local l = {}
  for _, j in ipairs(p.jefes) do if j.wx and j.encuentro then l[#l + 1] = j end end
  return p.entradas[1], l
end

PASO("Coincide: se marca solo, con números y sin nada en pantalla", function()
  REVISA(Ct, "no existe Alfa_Mazmorras/Contraste.lua")
  if not Ct then return end
  REVISA(punto().id, "/alfa confirmar no trae «El plano y tu lugar coinciden»")
  REVISA(punto().solo, "el punto cuenta entre los cinco que hay que probar a mano")
  olvidar()
  REVISA(punto().estado == nil, "sale visto sin entrar a una mazmorra")
  local e, l = lugares(36)
  avisos = 0
  entrar(36, e.wx + 5, e.wy - 6, e.z)
  local solos = avisos
  REVISA(punto().estado == "si", "entraste por la puerta y no se marcó (" .. tostring(punto().detalle) .. ")")
  for i = 1, 3 do pelear(l[i], l[i].wx + 10 * i, l[i].wy - 5, l[i].z) end
  REVISA(avisos == solos or avisos - solos <= 3, "la comprobación saca avisos")
  local p = punto()
  REVISA(p.estado == "si" and tostring(p.detalle):find("4 de 4", 1, true), "con 4 lugares bien dice: " .. tostring(p.detalle))
  REVISA(tostring(p.detalle):find("yardas", 1, true), "no da los números")
  local r = Ct.Resumen()
  REVISA(r.piso == 0 and r.peor >= 30 and r.peor <= 33, "la cuenta no cuadra: piso " .. r.piso .. ", peor " .. r.peor)
  -- Recargar adentro no dice nada de la puerta.
  local antes = N.Datos("mazmorras").contraste.deadmines.l.e.t
  pos = { l[2].wx, l[2].wy, l[2].z, 36 }
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  esperar(8)
  REVISA(Ct.Resumen().mal == 0, "recargar adentro cuenta como si hubieras entrado por la puerta")
  salir()
end)

PASO("El juego no lo da, o lo da secreto", function()
  if not Ct then return end
  olvidar()
  local e, l = lugares(43)
  entrar(43)
  REVISA(punto().estado == "no", "sin tu lugar no queda anotado")
  REVISA(tostring(punto().detalle):find("sin dato: 1, secreto: 0", 1, true), "no dice que no hubo dato: " .. tostring(punto().detalle))
  secreto = true
  pelear(l[1], l[1].wx, l[1].wy, l[1].z)
  REVISA(tostring(punto().detalle):find("sin dato: 1, secreto: 2", 1, true), "no cuenta los secretos: " .. tostring(punto().detalle))
  secreto = false
  pos = { 100, 100, 0, 1 }
  pelear(l[2])
  REVISA(tostring(punto().detalle):find("de otro mapa: 2", 1, true), "no cuenta los de otro mapa: " .. tostring(punto().detalle))
  -- Y si un día sí lo da, se corrige solo.
  pelear(l[3], l[3].wx, l[3].wy, l[3].z)
  REVISA(punto().estado == "si", "al darlo el juego no se corrigió (" .. tostring(punto().detalle) .. ")")
  salir()
end)

PASO("Las coordenadas cambiadas se notan", function()
  if not Ct then return end
  olvidar()
  local e, l = lugares(33)
  entrar(33, e.wy, e.wx, e.z)
  for i = 1, 2 do pelear(l[i], l[i].wy, l[i].wx, l[i].z) end
  local p = punto()
  REVISA(p.estado == "no", "norte y oeste cambiados y dice que coincide: " .. tostring(p.detalle))
  REVISA(tostring(p.detalle):find("norte y el oeste", 1, true), "no dice qué anda mal: " .. tostring(p.detalle))
  salir()
end)

PASO("Te invocan adentro: no es un error", function()
  if not Ct then return end
  olvidar()
  local e, l = lugares(36)
  entrar(36, l[#l].wx, l[#l].wy, l[#l].z)
  REVISA(punto().estado ~= "no", "aparecer lejos de la puerta cuenta como error: " .. tostring(punto().detalle))
  pelear(l[1], l[1].wx, l[1].wy, l[1].z)
  REVISA(punto().estado == "si", "el jefe bien y no se marcó: " .. tostring(punto().detalle))
  salir()
end)

PASO("En combate solo se lee tu lugar", function()
  if not Ct then return end
  olvidar()
  local e, l = lugares(36)
  entrar(36, e.wx, e.wy, e.z)
  local pl, veces = AD.PlanoMazmorra, 0
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  AD.PlanoMazmorra = function(...) veces = veces + 1 return pl(...) end
  local t0 = os.clock()
  for _ = 1, 2000 do Ct.Medir("jefe", l[1].encuentro) end
  local ms = (os.clock() - t0) * 1000 / 2000
  REVISA(veces == 0, "compara con el plano en plena pelea")
  REVISA(ms < 0.2, ("leer tu lugar tarda %.3f ms"):format(ms))
  AD.PlanoMazmorra, InCombatLockdown = pl, ic
  -- Lo guardado no crece sin fin.
  local g = N.Datos("mazmorras").contraste
  for i = 1, 60 do g["falsa" .. i] = { t = i, l = {} } end
  for k in pairs(g) do if k == "deadmines" then g[k] = nil end end
  Ct.Medir("entrada")
  REVISA(g.deadmines ~= nil and g.falsa1 == nil, "lo guardado no se recorta")
  -- Muchas juntas sin comparar (los datos no estaban cargados): de dos en dos, y al final todas.
  g = {}
  for i, mapa in ipairs(PLANOS) do
    local _, jefes = lugares(mapa)
    if jefes[1] then g[AD.ClaveMazmorra(mapa)] = { t = i, l = { ["i" .. jefes[1].encuentro] = { x = jefes[1].wx, y = jefes[1].wy, z = jefes[1].z } } } end
  end
  N.Datos("mazmorras").contraste = g
  local n = 0
  for _ in pairs(g) do n = n + 1 end
  REVISA(Ct.Resumen().n == 2, "se comparan todas las mazmorras de un jalón")
  esperar(20)
  local r = Ct.Resumen()
  REVISA(r.n == n and r.bien == n, ("se quedaron %d de %d sin comparar"):format(n - r.n, n))
  salir()
  olvidar()
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()
