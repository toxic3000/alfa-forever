-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (carril jugador, 5): la flecha recuerda dónde te atoras siempre.
--
-- Lo cerrado al atorarte duraba 30 min: al otro día la flecha te mandaba otra vez por la misma cerca. Aquí el jugador camina
-- hacia la flecha y no avanza, dos días distintos; al tercero entra y ese tramo ya está cerrado.
--   * una vez, o dos el mismo día (o a la medianoche), no basta; dos días distintos, sí
--   * morir ahí y «Por aquí no» no se guardan
--   * 12 lugares como mucho, en pocos bytes; lo viejo y lo dañado se va
--   * en el mapa lo dice y «ya puedo pasar» lo olvida
-- Falla con la 1.9.9 (no guarda nada).
PRUEBA_AREA("2.0.0 atoros")
local format = string.format
JUGADOR_TOXIC()
local INICIO = { c = 0, wx = -9000, wy = -100 }
local META = { c = 0, wx = -9100, wy = -60, nombre = "La meta" }
local cam = CAMINANTE({ c = INICIO.c, wx = INICIO.wx, wy = INICIO.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Se, At = P.Senderos, P.Atorado
RELOJ_CONTADO(0.01)

-- Los días del jugador (time y date, juntos)
local DIA0, dia, hora = 1767268800, 0, 0
local time0, date0 = time, date
time = function(t) if t then return time0(t) end return DIA0 + dia * 86400 + hora * 3600 end
date = function(f, t) return date0("!" .. (f or "%c"):gsub("^!", ""), t or time()) end

local function guardados() local g = P.Personaje().atoros return type(g) == "table" and g or {} end
local function empezar()
  OLVIDAR_CAMINOS()
  Se.OlvidarCierres()
  cam:Poner(INICIO.c, INICIO.wx, INICIO.wy, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(1, "quieto")
  cam:Destino(META)
  cam:Andar(3, "quieto")
end
local function atorado(seg)
  empezar()
  cam:Andar(1.5, "flecha")
  local bx, by = cam.x, cam.y
  cam:Andar(seg, "flecha", { alCuadro = function(c) c:Poner(c.c, bx, by) end })
end
-- Otra sesión: lo cerrado de antes ya no está
local function entrar()
  Se.OlvidarCierres()
  if At.Aplicar then At.Aplicar() end
  return Se.Cierres(0)
end

PASO("un día no basta, ni dos veces el mismo día", function()
  P.Personaje().atoros = nil
  atorado(10)
  REVISA(#guardados() == 1, "se atoró y guardó " .. #guardados() .. " lugares")
  hora = 6
  atorado(10)
  REVISA(entrar() == 0, "dos veces el mismo día ya lo cerró para siempre")
  -- pasada la medianoche, media hora después, sigue siendo la misma noche
  P.Personaje().atoros = nil
  hora = 23.8 atorado(10)
  dia, hora = 1, 0.2 atorado(10)
  REVISA(entrar() == 0, "jugar pasada la medianoche contó como dos días")
end)

PASO("dos días distintos: al tercero ese tramo empieza cerrado y la flecha rodea", function()
  P.Personaje().atoros = nil
  dia, hora = 2, 12 atorado(10)
  dia = 3 atorado(10)
  dia = 4
  local n = entrar()
  print(format("MIDE [atoros] celdas cerradas al entrar: %d; guardado: %s", n, tostring(guardados()[1])))
  REVISA(n >= 1, "al tercer día no cerró nada")
  REVISA(V.AtorosFirmes and V.AtorosFirmes() == 1, "no dice que hay un lugar firme")
  -- (cuatro horas después sigue cerrado: no son los 30 minutos)
  local t0 = GetTime
  GetTime = function() return t0() + 4 * 3600 end
  local m = Se.Cierres(0)
  GetTime = t0
  REVISA(m == n, "a las 4 h se abrió")
end)

PASO("en el mapa lo dice, y «ya puedo pasar» lo olvida", function()
  local Ce = NS_OF("Alfa_Mundo").Cerrados
  entrar()
  Ce.Olvidar() Ce.Actualizar()
  local p = (Ce.Capa() or {})[1]
  if not REVISA(p, "no hay punto en el mapa") then return end
  local l = {}
  p.tooltip({ SetText = function(_, s) l[#l + 1] = s end, AddLine = function(_, s) l[#l + 1] = s end })
  l = table.concat(l, " | ")
  REVISA(l:find("dos días distintos", 1, true) and not l:find("%d min más"), "el globo dice: " .. l)
  p.onClick("LeftButton")
  REVISA(Se.Cierres(0) == 0 and entrar() == 0, "«ya puedo pasar» no lo olvidó")
end)

PASO("morir y «Por aquí no» no se guardan", function()
  P.Personaje().atoros = nil
  empezar()
  cam:Andar(3, "flecha")
  FIRE_EVENT("PLAYER_DEAD")
  cam:Andar(1, "quieto")
  REVISA(Se.Cierres(0) > 0 and #guardados() == 0, "morir guardó el lugar")
  empezar()
  REVISA(V.PorAquiNo() and #guardados() == 0, "«Por aquí no» guardó el lugar")
end)

PASO("con tope, pocos bytes, y lo viejo o dañado se va", function()
  if not REVISA(At.Recordar, "no hay At.Recordar") then return end
  P.Personaje().atoros = { "x", 7, "0,1,2" }
  for k = 1, 40 do At.Recordar(0, k * 100, 5, { 1000, k, 1001, k, 1002, k }) end
  local g, bytes = guardados(), 0
  for i = 1, #g do bytes = bytes + #g[i] end
  print(format("MIDE [atoros] tras 40 lugares: %d guardados, %d bytes", #g, bytes))
  REVISA(#g == 12 and bytes < 900, format("%d guardados, %d bytes", #g, bytes))
  dia = dia + 31
  At.Recordar(0, 1, 1, { 1, 1 })
  REVISA(#guardados() == 1, "lo de hace un mes sigue: " .. #guardados())
end)

time, date = time0, date0
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 atoros")
