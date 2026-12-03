-- Análisis 1.5.7 (seguimiento): con el progreso real de Toxic (WTF del 01/12/2026, solo números:
-- ids de jefes vencidos y vueltas hechas; ningún nombre de jugador), ¿qué dice el seguimiento
-- al ENTRAR a una copia nueva (recién reiniciada) de cada mazmorra que ya pisó?
-- Solo mide (no falla).
local f = io.open("tools/banco/analisis156_combate-social_comun.lua", "rb") assert(loadstring(f:read("*a"), "@an156_comun.lua"))() f:close()
local S, A = SERIE, AN
PRUEBA_AREA("analisis 1.5.7 seguimiento (datos reales)")

local adentro, MAPA, NOMBRE = false, 48, "?"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return NOMBRE, "party", 1, "Normal", 5, 0, false, MAPA, 5 end
  return "Kalimdor", "none", 0, "", 0, 0, false, 1, 0
end
UnitLevel = function() return 39 end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz.D
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

-- El progreso de Toxic-Darunia (AlfaNucleoCharDB.mazmorras: jefes, hechas) y lo que su cuenta
-- sabía de cuántos jefes tiene cada una (AlfaNucleoDB.mazmorras.entradas[*].jefes).
local p = N.DatosPersonaje("mazmorras")
p.jefes = {
  ["blackfathom-deeps"] = { ["4830"] = { por = "jefe", t = 1795494699 }, ["6243"] = { por = "jefe", t = 1795493433 }, ["4887"] = { por = "jefe", t = 1795492201 },
    ["4831"] = { por = "jefe", t = 1795492578 }, ["4832"] = { por = "jefe", t = 1795494985 }, ["4829"] = { por = "jefe", t = 1795496021 } },
  ["excavation-site-wetlands"] = { ["260322"] = { por = "jefe", t = 1795583234 }, ["260325"] = { por = "jefe", t = 1795585017 } },
  ["wailing-caverns"] = { ["3653"] = { por = "jefe", t = 1796008176 } },
  ["the-hall-of-thanes"] = { ["261306"] = { por = "mision", t = 1794860383 }, ["261319"] = { por = "jefe", t = 1795327184 },
    ["e3495"] = { por = "jefe", t = 1795326108 }, ["261311"] = { por = "jefe", t = 1795326802 } },
}
p.hechas = {
  ["the-hall-of-thanes"] = { desde = 1795327184, t = 1795327184, por = "jefe", veces = 1 },
  ["blackfathom-deeps"] = { desde = 1795496021, t = 1795496021, por = "jefe", veces = 1 },
}
local cu = N.Datos("mazmorras")
cu.entradas = cu.entradas or {}
for k, n in pairs({ ["excavation-site-wetlands"] = 4, ["the-hall-of-thanes"] = 4 }) do
  cu.entradas[k] = cu.entradas[k] or {}
  cu.entradas[k].jefes = n
  cu.entradas[k].mapa = D.MapaDe(k)
end

local function txt(fs) return fs and fs.GetText and S.Limpio(fs:GetText() or "") or "" end
for _, x in ipairs({ { 48, "Cavernas de Brazanegra" }, { 43, "Cuevas de los Lamentos" }, { 2998, "Sitio de Excavación" }, { 3065, "Salón de los Señores Feudales" } }) do
  PASO("entrar a una copia nueva de " .. x[2], function()
    MAPA, NOMBRE = x[1], x[2]
    adentro = true
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(8)
    local key = D.MazmorraActual()
    local v, total = D.Cuenta(key)
    local dn = rawget(_G, "AlfaMazmorras").Dentro()
    pcall(Mz.Brujula.Pintar)
    local pl = Mz.Brujula.Placa and Mz.Brujula.Placa()
    local j = Mz.V.SiguienteJefe(key)
    print(("   %s (%s): Alfa cree «%d de %d vencidos» en una copia recién reiniciada"):format(x[2], tostring(key), v, total))
    print(("      brújula: «%s» / «%s»"):format(pl and txt(pl.Titulo) or "", pl and txt(pl.Texto) or ""))
    print(("      Hoy: %s"):format(dn and dn.jefe and ("Siguiente jefe: " .. tostring(dn.jefe.nombre) .. " (" .. ((dn.jefe.vencidos or 0) + 1) .. " de " .. tostring(dn.jefe.total) .. ")") or "«Ya venciste a todos sus jefes»"))
    print(("      siguiente jefe según Alfa: %s (el primero de verdad es el 1)"):format(j and ("el n.º " .. tostring(j.indice or "?") .. " (" .. tostring(j.id) .. ")") or "ninguno"))
    adentro = false
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    RUN_TIMERS(5)
  end)
end
print(("   errores de Lua: %d"):format(#ERRORS))
PRUEBA_FIN()
