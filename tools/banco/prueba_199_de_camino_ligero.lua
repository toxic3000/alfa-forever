-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (rendimiento): mirar «De camino» no busca caminos de más.
--
-- Desde la 1.9.5, cada viaje medía los caminos entre todas las candidatas antes de saber si el viaje era largo: 41 de los 45
-- millones de instrucciones que la prueba del azar gastaba de más contra la 1.9.4. Aquí se cuenta lo que se le pide al
-- buscador, que no cambia con la PC.
PRUEBA_AREA("1.9.9 de camino ligero")
dofile("tools/banco/ruta170.lua")
R170.Poner({})
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local V = N.Viaje
V._p.sincrono = true
local Dc, Cr = Ru.DeCamino, Ru.Cerrar
AlfaBolsas.Venta = function() return 0, 0 end
local cuenta, medir = 0, Cr.MedirParadas
Cr.MedirParadas = function(paradas, ...) cuenta = cuenta + #paradas return medir(paradas, ...) end
local ceder = function() end
local function piensa(x, y)
  cuenta = 0
  local r
  Ru.Tareas.Lanzar("prueba", function(c) return Dc.Pensar(c, { clave = "x", meta = { map = 1417, x = x, y = y } }) end, function(v) r = v end)
  T.Correr()
  return r
end
local dos = {}
for _, q in ipairs(AlfaDatos.MisionesDeZona(1417)) do
  local d = Ru.BD.Mision(q)
  local aqui = { map = 1417, x = 22, y = 31 }
  local pm = d and Ru.Indice.PasosMision(d, aqui)
  if pm and pm.fin.map == 1417 and not pm.grupo and not pm.dentro and #dos < 2 then
    local I = Ru.Indice
    if I.Viaje(aqui, pm.fin) + I.Viaje(pm.fin, { map = 1417, x = 86, y = 34 }) - I.Viaje(aqui, { map = 1417, x = 86, y = 34 }) < 60 then dos[#dos + 1] = q end
  end
end
T.Poner({ { dos[1], true }, { dos[2], true } })
FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
T.Ir(1417, 0.22, 0.31)

PASO("en un viaje corto solo se mide ese viaje", function()
  local r = piensa(42, 32) -- (con entregas de camino, pero a menos de cinco minutos)
  print("MEDIDA paradas medidas en un viaje corto: " .. cuenta)
  REVISA(r and not r.oferta, "un viaje corto trae oferta")
  REVISA(cuenta <= 2, "midió " .. cuenta .. " paradas para un viaje corto")
end)
PASO("en uno largo con entregas de camino se siguen ofreciendo", function()
  local r = piensa(86, 34)
  print("MEDIDA paradas medidas en un viaje largo: " .. cuenta)
  REVISA(r and r.oferta and #r.oferta.qids >= 2, "ya no ofrece lo que queda de camino")
end)
PASO("la suma de tu ritmo reciente es la misma", function()
  local Sh = N.SuHora
  Sh.Olvidar() Sh.Tic()
  local x, d, a, b = 1000, 0, N.MiPosicion, N.MiPosicionMundo
  N.MiPosicion = function() return 1417, 50, 50 end
  N.MiPosicionMundo = function() return 0, x, 2000 end
  for i = 1, 400 do
    NOW = NOW + Sh.CADA x = x + 20
    N.Emitir("ALFA_XP", i, 0)
    Sh.Tic()
  end
  local r = Sh.Reciente()
  -- los últimos Sh.RECIENTE segundos: los ratos 400, 399, ...
  local n = Sh.RECIENTE / Sh.CADA
  for i = 401 - n, 400 do d = d + i end
  REVISA(r and math.abs(r.xp - d) < 1 and r.seg == Sh.RECIENTE, ("suma %s XP en %s s y eran %d"):format(tostring(r and r.xp), tostring(r and r.seg), d))
  N.MiPosicion, N.MiPosicionMundo = a, b
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
