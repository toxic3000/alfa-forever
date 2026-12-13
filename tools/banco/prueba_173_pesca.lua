-- banco: BANCO_FIEL=1
-- 1.7.3 (1): ponerte la caña de pescar sin tirón. En el juego de Toxic, 41 y 60 ms al equiparla: el modo pesca armaba en ese
-- cuadro lo que se pesca en cada agua, los bancos de peces y las recetas (38 ms y 7,8 MB). Ahora se arma por partes.
--   El reloj de la prueba no es el de la máquina: cada dato leído cuesta siempre lo mismo.
PRUEBA_AREA("1.7.3 pesca")
local TOPE_MS = 10
local fmt = string.format
local gasto = 0
debugprofilestop = function() return gasto end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
JUGADOR_TOXIC()
local CANA = 6256
Enum.ItemClass = Enum.ItemClass or {} Enum.ItemClass.Weapon = 2
Enum.ItemWeaponSubclass = Enum.ItemWeaponSubclass or {} Enum.ItemWeaponSubclass.Fishingpole = 20
local puesto = {}
local antesL, antesI = GetInventoryItemLink, GetInventoryItemID
GetInventoryItemLink = function(u, r) if puesto[r] then return "|cffffffff|Hitem:" .. puesto[r] .. "::::::::|h[Objeto]|h|r" end return antesL(u, r) end
GetInventoryItemID = function(u, r) if puesto[r] then return puesto[r] end return antesI(u, r) end
local gi = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  if id == CANA then return id, "Arma", "Caña", "INVTYPE_2HWEAPON", 132931, 2, 20 end
  return gi(x)
end
local pelea = false
InCombatLockdown = function() return pelea end
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 30)
local N = AlfaNucleo
local M = NS_OF("Alfa_Pesca")
local Da, AD = M.DatosAlfa, AlfaDatos
REVISA(not Da.Listo(), "la prueba no mide nada: lo de pesca ya estaba armado al entrar")
AD.Cargar() -- (el paquete de datos ya estaba: en el juego carga bajo la pantalla de carga)
for _, k in ipairs({ "Campos", "Pesca", "LoQueDa", "Receta", "ObjetoMundoInfo", "FuentesDe" }) do
  local f = AD[k]
  if type(f) == "function" then AD[k] = function(...) gasto = gasto + 0.02 return f(...) end end
end
local function cuadro() local a = gasto CUADRO_JUEGO(1 / 30) return gasto - a end
local function ponerte(id) puesto[16] = id local a = gasto FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, id == nil) return gasto - a end
-- Todo lo armado, en un texto (en orden: si algo falta, sobra o sale dos veces, cambia).
local function huella()
  local function t(v, hondo)
    if type(v) ~= "table" then return tostring(v) end
    if hondo > 5 then return "..." end
    local ks, l = {}, {}
    for k in pairs(v) do ks[#ks + 1] = k end
    table.sort(ks, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(ks) do l[#l + 1] = tostring(k) .. "=" .. t(v[k], hondo + 1) end
    return "{" .. table.concat(l, ",") .. "}"
  end
  return t({ M.CLASE, M.CATALOGO, M.BANCOS, M.BANCOS_DE, M.RECETAS, M.RECETAS_DE, M.MISIONES }, 0)
end
-- (como recién entrado)
local function olvidar()
  for _, f in ipairs({ Da.Armar, Da.Listo }) do
    for i = 1, 60 do
      local n = debug.getupvalue(f, i)
      if not n then break end
      if n == "listo" then debug.setupvalue(f, i, false) end
    end
  end
  for _, t in ipairs({ M.CLASE, M.CATALOGO, M.BANCOS, M.BANCOS_DE, M.RECETAS, M.RECETAS_DE }) do for k in pairs(t) do t[k] = nil end end
end

local porPartes
PASO("ponerte la caña no cuesta nada en ese cuadro, y lo de después cabe en los que siguen", function()
  local ms = ponerte(CANA)
  REVISA(M.E.modo, "la caña puesta no abrió el modo pesca (la prueba no mide nada)")
  REVISA(ms < 2, fmt("al ponerte la caña se gastan %.0f ms en ese cuadro", ms))
  local peor, n = 0, 0
  while not Da.Listo() and n < 150 do n = n + 1 peor = math.max(peor, cuadro()) end
  REVISA(Da.Listo(), "a los 5 segundos lo de pesca sigue sin armarse")
  for _ = 1, 10 do peor = math.max(peor, cuadro()) end
  REVISA(peor <= TOPE_MS, fmt("el cuadro más largo después de ponértela gasta %.0f ms", peor))
  REVISA(gasto > 20, fmt("la prueba casi no mide trabajo (%.0f ms en total)", gasto))
  REVISA(#M.CATALOGO > 30 and next(M.BANCOS) and #M.RECETAS > 5, "lo de pesca quedó a medias")
  porPartes = huella()
end)

PASO("queda igual que armado de una vez", function()
  olvidar()
  REVISA(not Da.Listo(), "la prueba no pudo empezar de nuevo")
  REVISA(Da.Armar() == true, "armarlo de una vez no funciona")
  REVISA(huella() == porPartes, "por partes y de una vez no dan lo mismo")
end)

PASO("quien abre Pesca a medio armar lo tiene completo ya", function()
  olvidar()
  Da.ArmarLuego()
  local n = 0
  local a = gasto
  while gasto - a < 1 and n < 60 do n = n + 1 cuadro() end
  REVISA(not Da.Listo(), "se armó de un jalón (la prueba no mide nada)")
  REVISA(Da.Armar() == true, "pedirlo a medias no lo termina")
  REVISA(huella() == porPartes, "terminarlo a medias no da lo mismo")
  for _ = 1, 30 do cuadro() end
  REVISA(huella() == porPartes, "lo que quedaba en el fondo volvió a tocarlo")
end)

PASO("en plena pelea espera", function()
  olvidar()
  pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED")
  Da.ArmarLuego()
  local a = gasto
  for _ = 1, 60 do cuadro() end
  REVISA(not Da.Listo() and gasto - a < 1, "se arma en plena pelea")
  pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED")
  for _ = 1, 150 do cuadro() end
  REVISA(Da.Listo() and huella() == porPartes, "al acabar la pelea no se arma")
end)

PRUEBA_FIN("1.7.3 pesca")
