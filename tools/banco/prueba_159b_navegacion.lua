-- banco: BANCO_FIEL=1
-- 1.5.9 (navegación): lo que se nota al caminar y al viajar. La flecha no te estrella contra las paredes (un caminante que
-- choca con lo que el mapa a pie no une), el tiempo que dice es el que resulta, no se vuela para ahorrar segundos, el plan
-- no cambia de opinión a medio camino, una pelea no borra el viaje, lo que pusiste a mano se suelta cuando ya llegaste y te
-- vas, y todos pueden preguntar qué toca ahora (V.TramoAhora). Reloj del buscador contado: sin azar.
PRUEBA_AREA("1.5.9b navegación")
local format, floor, sqrt, max, min, abs, pi, atan2 = string.format, math.floor, math.sqrt, math.max, math.min, math.abs, math.pi, math.atan2
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 } })
local cam = CAMINANTE({ c = 0, wx = -9465.6, wy = 16.8, fps = 20, vel = VEL_PIE })
local pelea = false
ENTRAR_FIEL({ asentado = true })
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function() return pelea end
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
cam._linea = function() end
RELOJ_CONTADO(0.01)
V.Cargar()
if P.Anclas then P.Anclas(true) end
local DE_TOXIC = {}
for k, v in pairs(P.Conocidos()) do DE_TOXIC[k] = v end
REVISA(next(DE_TOXIC), "el jugador no tiene vuelos")

local function conocer(todos)
  local k = {}
  if todos then
    for _, nd in ipairs(P.Red().lista) do if (nd.faccion == nil or nd.faccion == 3 or nd.faccion == 1) and not nd.clase then k[nd.id] = true end end
  else
    for id, v in pairs(DE_TOXIC) do k[id] = v end
  end
  AlfaCharDB.alfaViaje.conocidos = k
  P.Olvidar()
end
local function limpio(c, x, y)
  OLVIDAR_CAMINOS()
  NOW = NOW + 70
  P.OlvidarCaminatas()
  P.Olvidar()
  cam:Poner(c, x, y, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(0.5, "quieto")
end
local function firma(tramos, de)
  local l = {}
  for i = de or 1, #(tramos or {}) do
    local t = tramos[i]
    if t.kind ~= "walk" then l[#l + 1] = t.kind .. (t.nodos and (" " .. table.concat(t.nodos, "-")) or tostring(t.transporte or t.portal or "")) end
  end
  return #l == 0 and "a pie" or table.concat(l, ", ")
end

---------------------------------------------------------------------------
-- El cuerpo: choca con lo que el mapa a pie no une y resbala por la pared
---------------------------------------------------------------------------
local cu = {}
local function ya(fn)
  local a = P.sincrono
  P.sincrono = true
  local r = { fn() }
  P.sincrono = a
  return unpack(r)
end
local function capasEn(c, R, C)
  local capas, S = {}, nil
  for q = 1, Se.CapasDe(c, R, C, capas) do S = S or {} S[capas[q]] = true end
  return S
end
local function pasa(c, x, y)
  return ya(function()
    local R, C = Se.Celda(x, y)
    if R == cu.R and C == cu.C then return true, R, C, cu.S end
    if not cu.S then return true, R, C, capasEn(c, R, C) end
    local S2
    -- (1.5.10: y se deja caer por las bajadas del mapa a pie)
    local S1 = {}
    for k in pairs(cu.S) do
      S1[k] = true
      if Se.BajadasDeNodo then
        Se.BajadasDeNodo(c, cu.R, cu.C, k, function(R2, C2, k2)
          if R2 == cu.R and C2 == cu.C then S1[k2] = true
          elseif R2 == R and C2 == C then S2 = S2 or {} S2[k2] = true
          elseif max(abs(R2 - R), abs(C2 - C)) < max(abs(R2 - cu.R), abs(C2 - cu.C)) then
            S2 = S2 or {}
            for q in pairs(capasEn(c, R, C) or {}) do S2[q] = true end
          end
        end)
      end
    end
    for k in pairs(S1) do
      Se.Vecinos(c, cu.R, cu.C, k, function(R2, C2, k2) if R2 == R and C2 == C then S2 = S2 or {} S2[k2] = true end end)
    end
    return S2 ~= nil, R, C, S2
  end)
end
local choque, llegadas = 0, 0
N.Escuchar("NAV_ARRIVED", function() llegadas = llegadas + 1 end)
local function cuerpo(self)
  local f = self.f
  if not (f and f.est == "travel" and f.rumbo) then self:_moviendo(false) return end
  local dn, dw, paso = math.cos(f.rumbo), math.sin(f.rumbo), self.vel / self.fps
  self.mira = f.rumbo % (2 * pi)
  self:_moviendo(true)
  local a, b = { self.x + dn * paso, self.y }, { self.x, self.y + dw * paso }
  if abs(dw) > abs(dn) then a, b = b, a end
  for i, q in ipairs({ { self.x + dn * paso, self.y + dw * paso }, a, b }) do
    local ok, R, C, S = pasa(self.c, q[1], q[2])
    if ok then
      cu.R, cu.C, cu.S = R, C, S
      self:Poner(self.c, q[1], q[2])
      if i > 1 then choque = choque + 1 / self.fps end
      return
    end
  end
  choque = choque + 1 / self.fps
end

-- Caminatas de las guías (de un paso al siguiente): pueblos, ciudades, cuevas, cerros.
local CAMINATAS = {
  { "Ventormenta, del puerto al parque", 0, -9000, 802, -8779, 1093 },
  { "Dun Morogh, al cerro", 0, -5573, 99, -5301, 473 },
  { "Villa Oscura", 0, -10560, -1125, -10581, -1321 },
  { "Dun Morogh, por la sierra", 0, -5332, -234, -5644, -499 },
  { "Bosque Vil, por el cañón", 1, 2896, -1387, 2369, -1187 },
  { "Un'Goro, el campamento", 1, -6252, -1103, -6298, -1183 },
  { "Molino Tarren", 0, 0, -943, -45, -905 },
  { "Marjal Revolcafango", 1, -3149, -2887, -3223, -2972 },
  { "Las Tierras de la Peste", 0, 1166, -1720, 1453, -1280 },
  { "Tuercespina", 0, -11954, 62, -11620, -52 },
}
PASO("la flecha no te estrella: diez caminatas de las guías con paredes de verdad", function()
  N.PonerAjuste("nav.travel", false) -- (solo a pie)
  local llegan, pared, total, errores, malas = 0, 0, 0, {}, {}
  for _, w in ipairs(CAMINATAS) do
    limpio(w[2], w[3], w[4])
    cam:Destino({ c = w[2], wx = w[5], wy = w[6], nombre = "meta" })
    cam:Andar(1, "quieto")
    ya(function() cu.R, cu.C = Se.Celda(cam.x, cam.y) cu.S = capasEn(cam.c, cu.R, cu.C) end)
    choque = 0
    local _, yd, _, seg = V.UltimaMuestra()
    local t0 = NOW
    cam._mover = cuerpo
    -- (al llegar la flecha puede volver a la guía: cuenta el aviso de que llegaste)
    llegadas = 0
    local tope, llego = NOW + (yd or 500) * 1.3 / VEL_PIE + 20, false
    while not llego and NOW < tope do
      cam:Andar(0.5, "flecha", { acercando = true })
      llego = llegadas > 0
    end
    cam._mover = nil
    local t = NOW - t0
    if llego then
      llegan = llegan + 1
      if seg then errores[#errores + 1] = abs(t - seg) / max(20, t) end
    end
    if not llego or choque > 4 then malas[#malas + 1] = w[1] end
    pared, total = pared + choque, total + t
    print(format("MIDE %-38s %s en %3.0f s (dijo %s s, %s yd), contra la pared %.1f s", w[1], llego and "llega" or "NO LLEGA", t, tostring(seg and floor(seg)), tostring(yd and floor(yd)), choque))
  end
  N.PonerAjuste("nav.travel", true)
  REVISA(llegan == #CAMINATAS, format("llega a %d de %d: %s", llegan, #CAMINATAS, table.concat(malas, "; ")))
  REVISA(pared <= total * 0.05, format("%.0f s de %.0f contra la pared", pared, total))
  REVISA(#errores > 0 and PERCENTIL(errores, 0.9) <= 0.2, format("el tiempo que dice se equivoca %.0f %% (p90)", 100 * PERCENTIL(errores, 0.9)))
end)

PASO("no se vuela para ahorrar segundos; para ahorrar minutos, sí", function()
  conocer(true)
  for _, q in ipairs({
    { 0, -4100, -810, -1944, -623, "a pie" },
    { 1, 7570, -2792, 6900, -965, "a pie" },
    { 0, -10731, -1114, -9655, -1852, "vuela" },
    { 0, -8835, 490, -3792, -783, "vuela" },
  }) do
    local tr = V.Ruta({ c = q[1], wx = q[2], wy = q[3] }, { c = q[1], wx = q[4], wy = q[5] }, { piedra = false })
    local f = firma(tr)
    print(format("MIDE (%d,%d)>(%d,%d): %s", q[2], q[3], q[4], q[5], f))
    REVISA(tr and (f == "a pie") == (q[6] == "a pie"), format("de (%d,%d) a (%d,%d): %s", q[2], q[3], q[4], q[5], f))
  end
  conocer(false)
end)

PASO("el plan no cambia de opinión a medio camino", function()
  limpio(0, -9102, 835)
  cam:Destino({ c = 0, wx = -10240, wy = 355, nombre = "meta" })
  cam:Andar(3, "flecha")
  local de = P.S.legs and firma(P.S.legs, P.S.ci)
  local cambios = {}
  cam:Andar(100, "flecha", { alCuadro = function()
    local f = P.S.legs and firma(P.S.legs, P.S.ci)
    if f and f ~= de then cambios[#cambios + 1] = format("%s -> %s", tostring(de), f) de = f end
  end })
  print("MIDE el plan:", de, "cambios", #cambios, cambios[1])
  REVISA(de, "sin plan")
  REVISA(#cambios == 0, "cambió de plan: " .. table.concat(cambios, "; "))
end)

PASO("de lo alto de Teldrassil al continente: por el portal, no derecho al barranco", function()
  limpio(1, 10076, 2261)
  cam:Destino({ c = 1, wx = 6205, wy = -1949, nombre = "meta" })
  cam:Andar(4, "flecha")
  local f = P.S.legs and firma(P.S.legs, P.S.ci) or "sin plan"
  print("MIDE Teldrassil:", f)
  REVISA(f:find("portal") and f:find("fly"), "de Darnassus a Bosque Vil: " .. f)
  REVISA(not f:find("portal%d+, portal"), "entra y sale del mismo portal: " .. f)
end)

PASO("una pelea con un viaje puesto no lo borra", function()
  limpio(0, -8880, 520)
  cam:Destino({ c = 0, wx = -3800, wy = -800, nombre = "meta" })
  cam:Andar(3, "flecha")
  local antes = P.S.legs and firma(P.S.legs, P.S.ci)
  REVISA(antes and antes:find("fly"), "no había viaje: " .. tostring(antes))
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  cam:Andar(1, "quieto")
  FIRE_EVENT("PLAYER_CONTROL_LOST")
  FIRE_EVENT("PLAYER_CONTROL_GAINED") -- (un aturdimiento)
  cam:Andar(2, "quieto")
  REVISA(P.S.legs and firma(P.S.legs, P.S.ci) == antes, "un aturdimiento en la pelea borró el viaje")
  P.version = P.version + 1 -- (una medida del fondo)
  cam:Andar(2, "quieto")
  REVISA(P.S.legs and firma(P.S.legs, P.S.ci) == antes, "una medida a media pelea borró el viaje")
  REVISA(cam.f.est == "travel" and cam.f.yd and cam.f.yd < 600, "en la pelea la flecha va a " .. tostring(cam.f.yd) .. " yd (el maestro de vuelo está a menos)")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  cam:Andar(2, "quieto")
  REVISA(P.S.legs and firma(P.S.legs, P.S.ci) == antes, "tras la pelea el viaje es otro")
end)

PASO("V.TramoAhora: qué toca ahora, para quien lo diga", function()
  REVISA(type(rawget(V, "TramoAhora")) == "function", "no está V.TramoAhora")
  local tr = V.TramoAhora()
  REVISA(tr and tr.kind == "fly" and tr.caminando and type(tr.haz) == "string" and type(tr.toma) == "string", "hacia el maestro de vuelo: " .. tostring(tr and tr.haz))
  print("MIDE tramo:", tr and tr.haz, "|", tr and tr.toma)
  -- hasta el maestro
  cam:Andar(120, "flecha")
  local tr2 = V.TramoAhora()
  print("MIDE tramo:", tr2 and tr2.haz, "|", tr2 and tr2.toma, cam.f.est)
  REVISA(tr2 and tr2.kind == "fly" and tr2.haz, "con el maestro de vuelo: nada")
  REVISA(tr2 and tr and tr2.toma == tr.toma, "el vuelo cambió de nombre")
  -- lo último, a pie: nada que tomar
  limpio(0, -3800, -850)
  cam:Destino({ c = 0, wx = -3700, wy = -800, nombre = "meta" })
  cam:Andar(2, "quieto")
  REVISA(V.TramoAhora() == nil, "a pie no hay nada que tomar")
end)

PASO("llegaste a lo que pusiste a mano y te vas: se suelta solo", function()
  limpio(0, -9465.6, 16.8)
  cam:Destino({ c = 0, wx = -9700, wy = -120, nombre = "al sur" })
  REVISA(cam:Andar(90, "flecha"), "no llegó")
  cam:Andar(1, "quieto")
  local function mio()
    local _, x, y = V.MundoDestino()
    return x and abs(x + 9700) < 2 and abs(y + 120) < 2 or false
  end
  REVISA(mio(), "se soltó al llegar")
  local rumbo = cam.mira
  local fin = NOW + 18
  while NOW < fin do cam:_mover("rumbo", { rumbo = rumbo }) cam:Cuadro() cam:_muestra() end
  REVISA(not mio(), "te fuiste a " .. floor(sqrt((cam.x + 9700) ^ 2 + (cam.y + 120) ^ 2)) .. " yd y te sigue llamando")
end)
PRUEBA_FIN("1.5.9b navegación")
