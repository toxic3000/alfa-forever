-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 18): juntar en el camino.
--
-- Toxic gana menos de 1 de oro por hora en la mayoría de los días de misiones. Con un oficio de recolección, los puntos que
-- quedan a 1 minuto o menos de su camino salen como una parada opcional en el recuadro («+1 min: Hierro»); un clic la suma.
--   J1 sin oficio de recolección no sale nada
--   J2 con Minería y un destino que pasa junto a un punto: «+N min» (N de 1 a 1), con su nombre
--   J3 lejos de la recta (más de un minuto de camino de más) no se ofrece
--   J4 un clic la suma (la flecha va al punto) y al llegar vuelve sola a tu guía; «No» la calla
--   J5 el recuadro la dice (Rs.AvisoJuntar)
-- Con el código de antes no existe EnElCamino: falla.
PRUEBA_AREA("1.8.3 juntar en el camino")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "ROGUE", nivel = 35, oficios = {} })
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
local Rc = NS_OF("Alfa_Recoleccion")
local R, Ll = Rc.R, Rc.Llevar
local Ec = Rc.EnElCamino
local format = string.format

if not REVISA(Ec and type(Ec.Oferta) == "function", "no existe EnElCamino (juntar en el camino)") then return PRUEBA_FIN() end

local function estoy(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end
estoy(1437, 0.10, 0.58)

local function conMineria(si)
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "ROGUE", nivel = 35, oficios = si and { [186] = { 225, 225 } } or {} })
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(2)
  C_SkillInfo.GetNumSkillLines = function() return si and 6 or 0 end
  R.LeerHabilidades()
end
local function iguales(a) return a end

PASO("J1: sin oficio de recolección no sale nada", function()
  conMineria(false)
  N.Viaje.Destino(1437, 55, 40, "Prueba")
  Ec.Olvidar()
  REVISA(Ec.Oferta() == nil, "sin Minería ni Herboristería salió una parada")
end)

-- Un punto de Minería conocido en Los Humedales: el más cercano a ti.
local function unPunto()
  R.CargarBase(true)
  local claves = {}
  for _, x in ipairs(Ec.LoQueJuntas()) do claves[#claves + 1] = x.clave end
  local mapa, _, _, c, wx, wy = R.PosicionJugador()
  local d, nx, ny = Ll.Cercano(claves, mapa, c, wx, wy)
  return mapa, c, wx, wy, d, nx, ny, claves
end

PASO("J2: un destino que pasa junto a un punto: «+N min: nombre»", function()
  conMineria(true)
  Ec.Olvidar()
  local mapa, c, wx, wy, d, nx, ny = unPunto()
  if not REVISA(d and nx, "el banco no trae puntos de Minería cerca de Menethil") then return end
  local b = R.Limites(mapa)
  local _, px, py = R.AlMundo(b, nx, ny)
  -- el destino queda al otro lado del punto, en la misma línea
  local dx, dy = px + (px - wx), py + (py - wy)
  -- (de mundo a mapa: Ll usa 0-1; la flecha, 0-100)
  local lx, ly = (dy - b.left) / (b.right - b.left), (dx - b.top) / (b.bottom - b.top)
  lx, ly = (dy - b.left) / (b.right - b.left), (dx - b.top) / (b.bottom - b.top)
  N.Viaje.Destino(mapa, lx * 100, ly * 100, "Prueba")
  RUN_TIMERS(2)
  local o = Ec.Oferta()
  if not REVISA(o, format("no ofrece nada con un punto a %d yardas pasando de camino", d)) then return end
  print(format("MEDIDA EN_EL_CAMINO %s a %d s (%s)", tostring(o.nombre), o.seg, o.texto))
  REVISA(o.seg <= Ec.MAX, "ofrece algo que suma " .. o.seg .. " s")
  REVISA(o.texto:find("^%+%d+ min: "), "el texto no es «+N min: nombre»: " .. tostring(o.texto))
  REVISA(#o.texto <= 200, "pasa de 200 letras")
end)

PASO("J3: lo que suma más de un minuto no se ofrece", function()
  Ec.Olvidar()
  local mapa, c, wx, wy = unPunto()
  -- una recta cuya mitad está muy lejos de todo punto: se simula con un tope bajo
  local antes = Ec.MAX
  Ec.MAX = -1
  local o = Ec.Oferta()
  Ec.MAX = antes
  REVISA(o == nil, "con tope -1 sigue ofreciendo")
end)

PASO("J4: un clic la suma, al llegar vuelve a tu guía, «No» la calla", function()
  Ec.Olvidar()
  local o = Ec.Oferta()
  if not REVISA(o, "no hay oferta para sumar") then return end
  local antes = N.Viaje.DestinoActual()
  REVISA(Ec.Sumar(o), "Sumar no puso la flecha")
  local t = N.Viaje.DestinoActual()
  REVISA(t and t.label == o.nombre, "la flecha no va al punto: " .. tostring(t and t.label))
  REVISA(Ec.Activa() ~= nil, "no recuerda la parada sumada")
  -- llegas
  local p = o.punto
  local c = R.Limites(p.mapa).c
  N.MiPosicionMundo = function() return c, p.wx, p.wy end
  Ec.Revisar()
  REVISA(Ec.Activa() == nil, "llegaste y sigue la parada")
  REVISA(N.Viaje.DestinoActual() ~= t, "la flecha no volvió a tu guía")
  -- «No»
  Ec.Olvidar()
  local o2 = Ec.Oferta()
  if o2 then
    o2.alNo()
    REVISA(Ec.Oferta() == nil, "tras «No» vuelve a ofrecer lo mismo")
  end
end)

PASO("J5: el recuadro la dice", function()
  Ec.Olvidar()
  local Ru = NS_OF("Alfa_Rutas")
  local Rs = Ru.Rastreador and (Ru.Rastreador.Rs or Ru.Rastreador) or nil
  REVISA(type(Rs) == "table" and type(Rs.AvisoJuntar) == "function", "el recuadro no sabe de «juntar en el camino»")
  if type(Rs) == "table" and type(Rs.AvisoJuntar) == "function" then
    local d = Rs.AvisoJuntar()
    if d then print("  recuadro: " .. tostring(d.titulo)) end
  end
end)

PRUEBA_FIN("1.8.3 juntar en el camino")
