-- Prueba de la 1.7.9 (equipo ia): «Tu ruta» calcula con tu ritmo, no con 25 s fijos (75).
--
-- Cada cosa que pide una misión valía 25 s fijos (Cerrar.lua TRABAJO_OBJETIVO, Rinde.lua ENEMIGO). Alfa ya
-- mide tu ritmo (Hora.Factor: lo que tardas de verdad ÷ lo planeado), pero solo lo usaban las guías.
-- Ahora el trabajo de cada parada (no el camino) va por tu ritmo, entre 0,5 y 3, y solo con 5 medidas o más;
-- y lo que da cazar (Rinde.DeCaza) con el mismo reloj.
PRUEBA_AREA("1.7.9 ia ruta")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Cr, Ho, Ri = Ru.Cerrar, Ru.Hora, Ru.Rinde

-- Una parada de «haz lo que pide»: 4 enemigos de una misión.
local parada = { tipo = "O", pm = { q = { id = 0 }, objetivos = { { count = 4 } }, hacer = {} } }
local function trabajo()
  if Cr.OlvidarRitmo then Cr.OlvidarRitmo() end
  return Cr.Trabajo and Cr.Trabajo(parada) or nil
end
local function caza()
  if Cr.OlvidarRitmo then Cr.OlvidarRitmo() end
  return Ri.DeCaza()
end
local function medir(n, real, plan) for _ = 1, n do Ho.Muestra(real, plan) end end

PASO("con pocas medidas, como siempre", function()
  Ru.Personaje().ritmo = nil
  medir(3, 120, 60)
  local t = trabajo()
  REVISA(t == 160, "con 3 medidas la parada no vale lo de siempre (60 + 4 × 25 = 160 s): " .. tostring(t))
end)

local base
PASO("lento: el trabajo de la parada va a tu ritmo", function()
  Ru.Personaje().ritmo = nil
  base = caza()
  medir(6, 120, 60) -- tardas el doble de lo planeado
  REVISA(select(1, Ho.Factor()) == 2, "el factor no es 2: " .. tostring(Ho.Factor()))
  local t = trabajo()
  REVISA(t == 320, "tardas el doble y la parada sigue valiendo 25 s por cosa: " .. tostring(t) .. " s (esperaba 320)")
  local c = caza()
  REVISA(base and c and math.abs(c - base / 2) < 1, "cazar no va con el mismo reloj: " .. tostring(c) .. " por hora (antes " .. tostring(base) .. ")")
end)

PASO("muy rápido: no baja de la mitad", function()
  Ru.Personaje().ritmo = nil
  medir(6, 10, 60)
  local t = trabajo()
  REVISA(t == 80, "el ritmo rápido bajó la parada de la mitad (80 s): " .. tostring(t))
end)

PASO("muy lento: no sube de tres veces", function()
  Ru.Personaje().ritmo = nil
  medir(6, 600, 60)
  local t = trabajo()
  REVISA(t == 480, "el ritmo lento subió la parada de tres veces (480 s): " .. tostring(t))
  Ru.Personaje().ritmo = nil
  if Cr.OlvidarRitmo then Cr.OlvidarRitmo() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
