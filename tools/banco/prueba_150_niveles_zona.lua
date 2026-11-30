-- Prueba de la 1.5.0 (paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md): el rango de
-- niveles de cada zona ya viene calculado (src/Alfa_Mundo/NivelesDatos.lua, de
-- tools/niveles.py). Antes, la primera vez que algo pedía niveles (Hoy, Rutas, el mapa,
-- al subir de nivel), Niveles.lua le preguntaba al juego la zona de cada lugar de cada
-- criatura: ~27 000 C_Map.GetMapPosFromWorldPos y otras tantas de vuelta.
--   1. Con la tabla, el rango de una zona sale de ella («alfa»), sin una sola pregunta
--      de mapa, aunque AlfaDatos esté cargado y se pidan todas las zonas.
--   2. Una zona que las bases no traen (las de Forever) sigue con el rango del juego.
--   4. Los Baldíos y el Bosque del Ocaso con su rango de siempre (tercera ronda).
--   3. Pedir el cálculo (Nv.Calcular, lo que hacen Hoy y /alfa niveles) no trabaja: ya está.
PRUEBA_AREA("1.5.0 niveles de zona")
PRUEBA_ENTRAR()
local Mu = NS_OF("Alfa_Mundo")
local Nv = Mu.Niveles
local CM = C_Map

-- Cuenta las preguntas de mapa del juego que hacen los niveles (Niveles.lua) mientras
-- corre fn (las de otros módulos que se mueven a la vez no cuentan).
local function deNiveles()
  return debug.traceback("", 2):find("Niveles.lua", 1, true) ~= nil
end
local function contar(fn)
  local n = 0
  local a, b = CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos
  CM.GetMapPosFromWorldPos = function(...) if deNiveles() then n = n + 1 end if a then return a(...) end end
  CM.GetWorldPosFromMapPos = function(...) if deNiveles() then n = n + 1 end if b then return b(...) end end
  local ok, e = pcall(fn)
  CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos = a, b
  if not ok then error(e, 0) end
  return n
end

PASO("con la tabla, el rango sale de ella sin preguntarle nada al juego", function()
  REVISA(type(Mu.NIVELES_ZONA) == "table", "falta NivelesDatos.lua (python -I tools/niveles.py)")
  if AlfaDatos and AlfaDatos.Cargar then AlfaDatos.Cargar() end
  Nv.Olvidar()
  local lo, hi, de
  local n = contar(function()
    lo, hi, de = Nv.De(1429)
    for _, z in ipairs({ 1411, 1412, 1413, 1426, 1436, 1437, 1446 }) do Nv.De(z) end
    RUN_TIMERS(5)
  end)
  REVISA(de == "alfa" and lo == 1, ("Elwynn no salió de la tabla de Alfa: %s-%s (%s)"):format(tostring(lo), tostring(hi), tostring(de)))
  REVISA(n == 0, n .. " preguntas de mapa al juego para los niveles (deben ser 0: ya vienen calculados)")
  local ga = Mu.Geo.Niveles(1429)
  REVISA(ga == lo, "el mapa de Alfa (Geo.Niveles) no usa la tabla")
  local za = AlfaMundo.NivelesZona(1429)
  REVISA(za == lo, "AlfaMundo.NivelesZona no usa la tabla")
end)

PASO("Los Baldíos y el Bosque del Ocaso con su rango de siempre", function()
  -- (la tabla de la segunda ronda decía Los Baldíos 3-23: los bichitos de nivel 1 y los de
  -- un solo lugar entraban; el juego dice 10-25. Tuercespina subía el Bosque del Ocaso a 37.)
  local lo, hi = Nv.De(1413)
  REVISA(lo and lo >= 7 and lo <= 13 and hi >= 22 and hi <= 28, ("Los Baldíos salen %s-%s (el juego dice 10-25)"):format(tostring(lo), tostring(hi)))
  local lo2, hi2 = Nv.De(1431)
  REVISA(lo2 and hi2 and hi2 <= 33, ("el Bosque del Ocaso sale %s-%s (el juego dice 18-30)"):format(tostring(lo2), tostring(hi2)))
  REVISA(Nv.De(1453) == nil or select(3, Nv.De(1453)) ~= "alfa", "una capital (Ventormenta) trae rango de caza de la tabla")
end)

PASO("una zona de Forever sigue con el rango del juego", function()
  local viejo = CM.GetMapLevels
  CM.GetMapLevels = function(z) if z == 99001 then return 25, 30 end return nil end
  local lo, hi, de = Nv.De(99001)
  CM.GetMapLevels = viejo
  REVISA(lo == 25 and hi == 30 and de == "juego", ("la zona sin datos no tomó el rango del juego: %s-%s (%s)"):format(tostring(lo), tostring(hi), tostring(de)))
end)

PASO("pedir el cálculo no trabaja: ya está", function()
  local llamado = false
  local n = contar(function()
    local ya = Nv.Calcular(function() llamado = true end)
    REVISA(ya == true, "Nv.Calcular dice que todavía no está")
    RUN_TIMERS(5)
  end)
  REVISA(llamado, "Nv.Calcular no avisó que ya estaba")
  REVISA(n == 0 and Nv.Listo(), "Nv.Calcular hizo " .. n .. " preguntas de mapa")
end)
PRUEBA_FIN()
