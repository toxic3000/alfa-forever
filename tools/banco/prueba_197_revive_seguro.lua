-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.7 (7): desde la segunda caída seguida en el mismo lugar, la flecha del espíritu ofrece un punto para revivir
-- lejos de los enemigos conocidos y de donde caíste. Con el código de antes la flecha siempre iba al cuerpo: falla.
--   R1  a la primera, a tu cuerpo como siempre
--   R2  a la segunda, el punto: dentro del alcance, lejos de los enemigos, y se puede pisar; la tarjeta lo dice
--   R3  si al llegar el juego no deja revivir, la flecha vuelve al cuerpo; al revivir se suelta
--   R4  si fue otro jugador, o las caídas no son seguidas, o en otro lugar: a tu cuerpo
--   R5  el alcance se aprende del juego; sin sus eventos se queda en lo prudente
--   R6  en muchos lugares: nunca un punto malo, y no se arma nada pesado en un cuadro
PRUEBA_AREA("1.9.7 revive seguro")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38, vuelos = {},
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
FIEL_POSICION(0, -11600, -300) -- (Vega de Tuercespina)
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local C = NS_OF("Alfa_Comodidades")
local Ft, Rv = C.Fantasma, C.ReviveAqui
local Ra = NS_OF("Alfa_Mundo").Rastro
local V, AD = N.Viaje, AlfaDatos
if not REVISA(Rv and Rv.Punto, "no hay punto seguro para revivir") then PRUEBA_FIN() return end
local reloj = time()
time = function(t) if t then return os.time(t) end return reloj end
AD.Cargar()
-- Lugares de enemigos de tu nivel en Tuercespina
local sitios = {}
AD.Recorrer("pnj", function(id)
  local lo, hi, ban, lado, tipo = AD.Campos("pnj_info", id, 2, 3, 4, 8, 9)
  if hi and hi >= 32 and hi <= 45 and (ban or 0) == 0 and lado ~= 1 and tipo ~= 8 then
    for _, p in ipairs(AD.Mundo(id)) do
      if p.c == 0 and p.wx < -11400 and p.wx > -14000 and p.wy < 700 and p.wy > -700 then sitios[#sitios + 1] = p end
    end
  end
end)
table.sort(sitios, function(a, b) if a.wx ~= b.wx then return a.wx < b.wx end return a.wy < b.wy end)
print("   lugares de enemigos: " .. #sitios)
local function dist(a, b, x, y) return math.sqrt((a - x) ^ 2 + (b - y) ^ 2) end
local function enemigoCerca(x, y)
  local d = 1e9
  for _, p in ipairs(sitios) do d = math.min(d, dist(p.wx, p.wy, x, y)) end
  return d
end
local function esperar(seg) for _ = 1, math.ceil(seg / 0.25) do TIEMPO(0.25) end end
-- Llegas caminando, caes y sales como espíritu a 200 yd.
local aX, aY
local cuerpo
C_DeathInfo.GetCorpseMapPosition = function(mapa) -- (el juego lo da en el mapa que se le pida)
  if not (cuerpo and UnitIsDeadOrGhost("player")) then return nil end
  local ok, _, p = pcall(C_Map.GetMapPosFromWorldPos, 0, CreateVector2D(cuerpo[1], cuerpo[2]), mapa)
  return ok and p or nil
end
local function caer(x, y, quieto)
  cuerpo = { x, y }
  if not quieto then for k = 4, 1, -1 do FIEL_POSICION(0, x + 26 * k, y) TIEMPO(5) end end
  FIEL_POSICION(0, x, y)
  TIEMPO(0.5)
  FIEL_MORIR()
  esperar(3)
end
local function salir(x, y)
  FIEL_POSICION(0, x + 180, y + 40)
  FIEL_LIBERAR()
  esperar(14)
end
local function volver(x, y) FIEL_POSICION(0, x, y) TIEMPO(1) FIEL_VOLVER_AL_CUERPO() TIEMPO(1) end
local function olvidar() Ra.Olvidar() N.DatosPersonaje("mundo").caidasSemana = nil Ra.PodarSemana() Rv.Olvidar() end
-- A dónde apunta la flecha
local function flecha()
  local d = V.DestinoActual and V.DestinoActual()
  if not d then return nil end
  local _, wx, wy = N.Cliente.MapaAMundo(d.map, d.x, d.y)
  return tostring(d.label), wx, wy
end

-- (a tu cuerpo: la de Comodidades o la de Lya)
local function alCuerpo() local t, x, y = flecha() return tostring(t):find("cuerpo", 1, true) ~= nil and x and dist(x, y, cuerpo[1], cuerpo[2]) < 8 end

local s
PASO("R1 y R2: a la primera, a tu cuerpo; a la segunda, un punto libre", function()
  for i = 1, #sitios, 37 do
    local p = sitios[i]
    olvidar()
    caer(p.wx, p.wy)
    salir(p.wx, p.wy)
    REVISA(Rv.Punto() == nil, "a la primera caída ya ofrece un punto")
    local t1, fx, fy = flecha()
    REVISA(alCuerpo(), "a la primera la flecha dice: " .. tostring(t1))
    volver(p.wx, p.wy)
    reloj = reloj + 180
    caer(p.wx + 5, p.wy + 3, true)
    local nota = Ft.AlCaer()
    salir(p.wx, p.wy)
    local q = Rv.Punto()
    if q then
      s = { x = p.wx + 5, y = p.wy + 3 }
      local t2, gx, gy = flecha()
      print(("   punto a %d yd del cuerpo, enemigo conocido más cercano a %d yd (del cuerpo, %d); «%s»; tarjeta: %s"):format(q.yd, enemigoCerca(q.x, q.y), enemigoCerca(s.x, s.y), tostring(t2), tostring(nota and nota.nota)))
      REVISA(q.yd <= Rv.Alcance() + 1, "el punto queda fuera del alcance: " .. q.yd)
      REVISA(enemigoCerca(q.x, q.y) >= Rv.LEJOS - 1, "el punto queda junto a un enemigo conocido")
      REVISA(t2 == "Revive aquí: suele estar libre", "la flecha dice: " .. tostring(t2))
      REVISA(gx and dist(gx, gy, q.x, q.y) < 6, "la flecha no va al punto")
      local nd = Ft.Consejo()
      REVISA(nd and nd.note:find("suele estar libre", 1, true) and nd.note:find("come", 1, true), "no lo dice ni recuerda comer: " .. tostring(nd and nd.note))
      break
    end
    if not q then local l = Rv.listo or {} print(("   sin punto en %d,%d: %s enemigos, %s pasos tuyos, fin %s"):format(p.wx, p.wy, l.enemigos and #l.enemigos / 2, l.caminado and #l.caminado / 2, tostring(l.fin))) end
    volver(p.wx, p.wy)
  end
  REVISA(s ~= nil, "en ningún lugar encontró un punto")
end)
if not s then PRUEBA_FIN() return end

PASO("R3: llegas y no se puede: la flecha vuelve a tu cuerpo; al revivir se suelta", function()
  local q = Rv.Punto()
  FIEL_POSICION(0, q.x, q.y)
  esperar(8)
  REVISA(Rv.Punto() == nil, "insiste en un punto donde el juego no deja revivir")
  REVISA(alCuerpo(), "la flecha dice: " .. tostring(flecha()))
  volver(s.x, s.y)
  REVISA(not (V.Retenido and V.Retenido()), "al revivir la flecha sigue ahí")
  -- y si el juego sí deja, se queda
  reloj = reloj + 180
  caer(s.x, s.y, true)
  salir(s.x, s.y)
  q = Rv.Punto()
  if not REVISA(q, "a la tercera no hay punto") then return end
  FIEL_POSICION(0, q.x, q.y)
  FIRE_EVENT("CORPSE_IN_RANGE")
  esperar(8)
  REVISA(Rv.Punto() ~= nil and flecha() == "Revive aquí: suele estar libre", "se rindió aunque el juego sí deja revivir")
  volver(q.x, q.y)
end)

PASO("R4: otro jugador, caídas separadas o en otro lugar: a tu cuerpo", function()
  olvidar()
  caer(s.x, s.y, true) volver(s.x, s.y)
  reloj = reloj + 180
  caer(s.x, s.y, true)
  local l = Ra.CaidasSemana()
  l[#l][5] = true
  salir(s.x, s.y)
  REVISA(Rv.Punto() == nil and alCuerpo(), "ofrece el punto contra otro jugador")
  volver(s.x, s.y)
  olvidar()
  caer(s.x, s.y, true) volver(s.x, s.y)
  reloj = reloj + 3000
  caer(s.x, s.y, true) salir(s.x, s.y)
  REVISA(Rv.Punto() == nil, "50 min después no son seguidas")
  volver(s.x, s.y)
  olvidar()
  caer(s.x, s.y, true) volver(s.x, s.y)
  reloj = reloj + 180
  caer(s.x + 200, s.y, true) salir(s.x + 200, s.y)
  REVISA(Rv.Punto() == nil, "a 200 yd no es el mismo lugar")
  volver(s.x + 200, s.y)
end)

PASO("R5: hasta dónde se puede revivir se aprende del juego", function()
  local d = N.DatosPersonaje("comodidades")
  d.revive = nil
  REVISA(Rv.Alcance() == 25, "sin saberlo usa " .. Rv.Alcance())
  olvidar()
  caer(s.x, s.y, true) salir(s.x, s.y)
  FIEL_POSICION(0, s.x + 38, s.y) TIEMPO(0.5)
  FIRE_EVENT("CORPSE_IN_RANGE")
  REVISA(Rv.Alcance() == 34, "a 38 yd aprendió " .. Rv.Alcance())
  FIEL_POSICION(0, s.x + 41, s.y) TIEMPO(0.5)
  FIRE_EVENT("CORPSE_OUT_OF_RANGE")
  REVISA(Rv.Alcance() == 34, "con uno más lejano se alargó: " .. Rv.Alcance())
  volver(s.x, s.y)
  REVISA(Rv.Alcance() == 34, "revivir lo cambió: " .. Rv.Alcance())
  d.revive = nil
end)

PASO("R6: en muchos lugares, ningún punto malo", function()
  local con, sin, malos, peor = 0, 0, 0, 0
  for i = 5, #sitios, math.max(1, math.floor(#sitios / 25)) do
    local p = sitios[i]
    olvidar()
    caer(p.wx, p.wy) volver(p.wx, p.wy)
    reloj = reloj + 120
    caer(p.wx, p.wy, true) salir(p.wx, p.wy)
    local q = Rv.Punto()
    if q then
      con = con + 1
      if q.yd > Rv.Alcance() + 1 or enemigoCerca(q.x, q.y) < Rv.LEJOS - 1 then malos = malos + 1 end
    else sin = sin + 1 end
    volver(p.wx, p.wy)
  end
  print(("   con punto: %d, sin (a tu cuerpo): %d, malos: %d"):format(con, sin, malos))
  REVISA(malos == 0, malos .. " puntos malos")
  REVISA(con >= 3, "casi nunca encuentra: " .. con)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
