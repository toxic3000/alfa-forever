-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (3): en un viaje largo, lo que queda de camino se ofrece con sus minutos y entra en su lugar.
--
-- El guerrero de Arathi cruza la zona de oeste a este (mas de 5 minutos a pie) y pasa junto al Refugio de la Zaga, donde
-- se entregan dos de las que trae. Antes: pasaba de largo y volvia despues.
--   C1 en tu guia: la linea ofrece las que quedan de camino, con los minutos que suman y lo que dan
--   C2 los minutos son la ruta con ellas menos la ruta sin ellas, y ninguna alarga mas de 2 minutos el camino
--   C3 con el clic se arma la ruta corta, con las entregas antes del destino, y al acabar la flecha vuelve a tu guia
--   C4 en un viaje corto, volando, a una marca tuya o en la pelea no se ofrece
--   C5 con la X no se vuelve a ofrecer
--   C6 en «Tu ruta» entra a esa misma ruta y no la cierra
--   C7 si sigues una mision, queda dentro de la ruta y lo de camino va antes
--   C8 nunca lo que tu guia ya hace en estos pasos, ni dos ofertas a la vez
--   C9 lo que se toma de paso es de tu nivel, y se entrega sin regresar
--   C10 lo que queda junto al destino no se ofrece: ya alla cuesta menos
--   C11 cerrada con la X, o con el tope lleno, ni se piensa; la que esta a la vista si se sigue poniendo al dia
PRUEBA_AREA("1.9.5 de camino")
dofile("tools/banco/ruta170.lua")
R170.Poner({})
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
N.Viaje._p.sincrono = true
dofile("tools/banco/recuadro170.lua")
local H, G, Dc, Ln, I = Ru.Hacer, Ru.Guia, Ru.DeCamino, Ru.Lineas, Ru.Indice
if not REVISA(Dc, "nadie mira lo que queda de camino") then return PRUEBA_FIN("1.9.5 de camino") end
AlfaBolsas.Venta = function() return 0, 0 end
local OESTE, ESTE = { 0.22, 0.31 }, { 86, 34 }
-- Las que se entregan en Arathi, de la Alianza: se buscan dos de verdad que queden de camino.
local aqui = { map = 1417, x = OESTE[1] * 100, y = OESTE[2] * 100 }
local meta = { map = 1417, x = ESTE[1], y = ESTE[2] }
local cerca, lejos = {}, nil
for _, q in ipairs(AlfaDatos.MisionesDeZona(1417)) do
  local d = Ru.BD.Mision(q)
  local pm = d and I.PasosMision(d, aqui)
  local m = AlfaDatos.Mision(q)
  if pm and pm.fin.map == 1417 and m.nivel and m.nivel >= 30 and m.nivel <= 40 and not pm.grupo and not pm.dentro then
    local x = I.Viaje(aqui, pm.fin) + I.Viaje(pm.fin, meta) - I.Viaje(aqui, meta)
    if x < 60 and #cerca < 2 and (not m.bando or m.bando ~= "H") then cerca[#cerca + 1] = q elseif x > 200 and not lejos then lejos = q end
  end
end
print("  de camino: " .. table.concat(cerca, ", ") .. "; lejos: " .. tostring(lejos))
if not REVISA(#cerca == 2, "la prueba no hallo dos entregas de camino") then return PRUEBA_FIN("1.9.5 de camino") end
for i, q in ipairs(cerca) do T.TITULOS[q] = T.TITULOS[q] or "De paso " .. i end

local GUIA = "mis-rutas/viaje"
local function guia(x, y)
  local a = Ru.Guias.Def(GUIA, "Mi viaje", { { title = "Al otro lado", objetivos = { { tipo = "nota", texto = "Cruza la zona", mapa = 1417, x = x or ESTE[1], y = y or ESTE[2] } } } })
  Ru.Guias.Instalar(a)
  REVISA(Ru.Guias.Abrir(GUIA), "no abrio la guia")
end
local function piensa()
  Dc.Olvidar()
  Ln.OlvidarCerradas() -- (cada paso empieza limpio: tras la X, ni se piensa por un rato; eso lo mira C11)
  if Ru.GuiaP.Flecha then Ru.GuiaP.Flecha() end
  RUN_TIMERS(3) T.Correr()
  Dc.Mirar()
  T.Correr()
  return Dc.Oferta()
end
local function linea(cx) Ln.OlvidarCerradas() return Ln.Elegir(cx or {}) end
local function lista() local l = {} for i, s in ipairs((H._.laMia() or {}).pasos or {}) do l[i] = tostring(s.objetivos[1].tipo) .. ":" .. tostring(s.objetivos[1].mision or s.objetivos[1].mandado or "") end return table.concat(l, " ") end

T.Poner({ { cerca[1], true }, { cerca[2], true } })
FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
T.Ir(1417, OESTE[1], OESTE[2])
guia()

local o
PASO("C1: en tu guia, la linea lo ofrece", function()
  o = piensa()
  if not REVISA(o and #o.qids >= 2, "no ofrece las dos entregas de camino: " .. tostring(o and #o.qids)) then return end
  local d = linea()
  if not REVISA(d and d.titulo:find("De camino: ", 1, true), "no gana la linea: " .. tostring(d and d.titulo)) then return end
  print("  " .. d.titulo)
  REVISA(d.titulo:find("+%d+ min") and d.titulo:find("XP", 1, true), "no dice minutos o experiencia: " .. d.titulo)
  REVISA(d.uno[1] == "Sumarlas", "el boton: " .. tostring(d.uno[1]))
  R170C.pintar()
  REVISA(R170C.dice("De camino"), "no se ve en el recuadro: " .. R170C.lineas())
  R170C.sano("lo de camino")
end)

PASO("C2: los minutos son de verdad", function()
  if not o then return end
  local desde = Ru.Aqui()
  local function mide(partes)
    local l = {}
    for i, pm in ipairs(partes) do l[i] = pm end
    l[#l + 1] = { q = { id = -9 }, objetivos = {}, listo = true, fin = meta, segundos = 0, paso = H._.pasoNota("", "", meta, nil, "x") }
    local paradas = Ru.Plan.Paradas(l, 60)
    for i = 1, #paradas - 1 do paradas[#paradas].deps[i] = i end
    local _, _, calc = Ru.Cerrar.EnOrden(l, desde, function() end, { paradas = paradas })
    return calc
  end
  local sin, con = mide({}), mide(o.partes)
  for i, q in ipairs(o.qids) do
    local solo = mide({ o.partes[i] })
    REVISA(solo.segundos - sin.segundos <= Dc.SUMA + 5, q .. " sola suma " .. math.floor(solo.segundos - sin.segundos) .. " s")
  end
  REVISA(sin.camino >= Dc.LARGO, "la prueba queria un viaje de 5 minutos: " .. sin.camino)
  REVISA(math.abs((con.segundos - sin.segundos) - o.seg) <= 20, "dice +" .. math.floor(o.seg) .. " s y son +" .. math.floor(con.segundos - sin.segundos))
  REVISA(con.camino - sin.camino <= Dc.RODEO * #o.qids, "el rodeo es de mas: " .. (con.camino - sin.camino))
  print(("  el viaje, %d s; con ellas, %d s"):format(sin.segundos, con.segundos))
end)

local function denuevo()
  for _, q in ipairs(cerca) do T.hechas[q] = nil end
  T.Poner({ { cerca[1], true }, { cerca[2], true } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  if H._.ruta() then H.Terminar(true) end
  T.Ir(1417, OESTE[1], OESTE[2])
  guia()
end

PASO("C4: corto, volando, en pelea o a una marca tuya, no", function()
  denuevo()
  REVISA(piensa(), "otra vez en el oeste, deberia ofrecer")
  local vuelo = N.Cliente.EnVuelo
  N.Cliente.EnVuelo = function() return true end
  REVISA(piensa() == nil, "volando lo ofrece")
  N.Cliente.EnVuelo = vuelo
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(piensa() == nil, "en la pelea se puso a pensar")
  InCombatLockdown = ic
  local V = N.Viaje
  V.Destino(1417, ESTE[1], ESTE[2], "Mi marca") RUN_TIMERS(2)
  Dc.Olvidar() Dc.Mirar() T.Correr()
  REVISA(Dc.Oferta() == nil, "la flecha va a tu marca y ofrecio otra cosa")
  V.Soltar() RUN_TIMERS(2)
  T.Ir(1417, 0.60, 0.40)
  REVISA(piensa() == nil, "a menos de 5 minutos lo ofrece")
  T.Ir(1417, OESTE[1], OESTE[2])
end)

PASO("C5: con la X no vuelve", function()
  if not REVISA(piensa(), "sin oferta") then return end
  local d = linea()
  if not (d and REVISA(d.titulo:find("De camino", 1, true), "otra linea")) then return end
  d.cerrar()
  Dc.Mirar() RUN_TIMERS(70) Dc.Mirar() T.Correr()
  local r = Dc.Pensar(function() end, Dc.Tramo())
  REVISA(r and not (r.oferta and (r.oferta.qids[1] == cerca[1] or r.oferta.qids[1] == cerca[2])), "dijiste que no y la piensa otra vez")
end)

PASO("C11: no se piensa lo que no va a salir", function()
  denuevo()
  local cuantas, pensar = 0, Dc.Pensar
  Dc.Pensar = function(...) cuantas = cuantas + 1 return pensar(...) end
  piensa()
  if not REVISA(cuantas == 1 and Dc.Oferta(), "la prueba necesita una oferta: " .. cuantas) then Dc.Pensar = pensar return end
  local d = linea()
  -- con el tope lleno, la que ya se ve se sigue mirando (lo que ya pasaste deja de ofrecerse)
  local regla
  for _, r in ipairs(Ln.REGLA) do if r[1] == "camino" then regla = r end end
  local era = regla[3]
  regla[3] = 1
  T.Ir(1417, OESTE[1] + 0.06, OESTE[2])
  TIEMPO(70) Dc.Mirar() T.Correr()
  REVISA(cuantas >= 2, "la oferta a la vista ya no se pone al dia")
  regla[3] = era
  -- cerrada con la X, no
  Ln.Callar("camino", d.clave)
  REVISA(not Ln.Puede("camino"), "la X no la callo")
  cuantas = 0
  Dc.Olvidar()
  if Ru.GuiaP.Flecha then Ru.GuiaP.Flecha() end
  RUN_TIMERS(3) T.Correr() Dc.Mirar() T.Correr()
  REVISA(cuantas == 0, "la cerraste y la piensa igual " .. cuantas .. " veces")
  Ln.OlvidarCerradas()
  Dc.Pensar = pensar
end)

PASO("C8: lo que tu guia ya hace, no", function()
  local a = Ru.Guias.Def(GUIA, "Mi viaje", { { title = "Al otro lado", objetivos = { { tipo = "nota", texto = "Cruza la zona", mapa = 1417, x = ESTE[1], y = ESTE[2] } } },
    { title = "Entrega", goals = { { t = "turnin", quest = cerca[1], map = 1417, x = 50, y = 50 } } } })
  Ru.Guias.Instalar(a) Ru.Guias.Abrir(GUIA)
  local r = piensa()
  for _, q in ipairs(r and r.qids or {}) do REVISA(q ~= cerca[1], "la ofrece y tu guia la entrega en el paso que sigue") end
  REVISA(r and #r.qids >= 1, "dejo de ofrecer la otra")
end)

PASO("C6: en «Tu ruta» entra a esa ruta", function()
  denuevo()
  local p = H._.pasoNota("Al otro lado", "Cruza", meta, nil, "prueba")
  p.mid = -900
  H._.instalarLuego({ pasos = { p }, misiones = {}, fuera = {}, aparte = {}, claves = {}, destinos = H._.destinosDe({ p }), seg = 400 }, function() end)
  RUN_TIMERS(3) T.Correr()
  local r = piensa()
  if not REVISA(r and #r.qids >= 2, "en tu ruta no las ofrece") then return end
  local d = linea({ ruta = true })
  REVISA(d and d.titulo:find("De camino", 1, true), "en tu ruta no gana la linea: " .. tostring(d and d.titulo))
  Dc.Sumar(r)
  RUN_TIMERS(3) T.Correr() RUN_TIMERS(3)
  print("  " .. lista())
  local l = lista()
  REVISA(l:find("prueba", 1, true), "se perdio lo que ya iba: " .. l)
  for _, q in ipairs(cerca) do
    local x = l:find("entregar:" .. q, 1, true)
    if REVISA(x, q .. " no entro: " .. l) then REVISA(x < l:find("prueba", 1, true), q .. " quedo despues del destino: " .. l) end
  end
  REVISA(piensa() == nil or #Dc.Oferta().qids == 0 or not H._.ruta().misiones[Dc.Oferta().qids[1]], "ofrece lo que ya va")
  H.Terminar(true)
end)

PASO("C7: siguiendo una mision", function()
  denuevo()
  local seguida = lejos
  if not REVISA(seguida, "la prueba necesita otra mision") then return end
  T.Tomar(seguida, true)
  local ok = Ru.Seguida.Seguir(seguida, { map = 1417, x = ESTE[1], y = ESTE[2] })
  REVISA(ok, "no la siguio")
  RUN_TIMERS(3)
  local tr = Dc.Tramo
  Dc.Tramo = function() return { meta = meta, clave = "x" } end
  local r = piensa()
  Dc.Tramo = tr
  if not REVISA(r and r.seguida == seguida, "siguiendo una mision no las ofrece") then return end
  local d = linea({ mision = true })
  REVISA(d and d.titulo:find("De camino", 1, true), "siguiendo una mision no gana la linea: " .. tostring(d and d.titulo))
  Dc.Sumar(r)
  RUN_TIMERS(3) T.Correr()
  print("  " .. lista())
  REVISA(H._.ruta() and H._.ruta().misiones[seguida] and H._.ruta().misiones[r.qids[1]], "la que seguias no quedo en la ruta")
  REVISA(H._.ruta() and H._.ruta().antes == GUIA, "al acabar no volveria a tu guia")
  H.Terminar(true)
end)

PASO("C3: el clic la arma y al acabar vuelve tu guia", function()
  denuevo()
  o = piensa()
  local d = linea()
  if not REVISA(o and d and d.uno, "sin oferta") then return end
  d.uno[2]()
  RUN_TIMERS(3) T.Correr()
  if not REVISA(H._.laMia(), "el clic no armo la ruta") then return end
  print("  " .. lista())
  REVISA(not lista():find("deCamino", 1, true), "la parada del destino se colo a la ruta")
  for _, q in ipairs(cerca) do REVISA(lista():find("entregar:" .. q, 1, true) or H._.ruta().misiones[q], "falta " .. q) end
  REVISA(Dc.Oferta() == nil, "ya van y las sigue ofreciendo")
  for _, q in ipairs(o.qids) do T.Entregar(q) RUN_TIMERS(3) end
  RUN_TIMERS(3)
  REVISA(not H._.ruta(), "entregaste todo y la ruta sigue")
  REVISA(G.Actual() and G.Actual().id == GUIA, "la flecha no volvio a tu guia: " .. tostring(G.Actual() and G.Actual().id))
end)

PASO("C9: lo que se toma de paso", function()
  T.Poner({})
  T.nivel = 34
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  -- Desolace: de la Punta de Nijel al sur, de verdad hay una que se toma y se entrega de camino
  T.Ir(1443, 0.66, 0.10)
  Dc.Olvidar()
  local n = 0
  for _, m in ipairs({ { 50, 78 }, { 36, 70 }, { 30, 62 }, { 66, 80 } }) do
    local r = Dc.Pensar(function() end, { meta = { map = 1443, x = m[1], y = m[2] }, clave = "x" })
    local of = r and r.oferta
    for i, q in ipairs(of and of.qids or {}) do
      n = n + 1
      local d = AlfaDatos.Mision(q)
      print("  por tomar de paso: " .. q .. ", nivel " .. d.nivel .. ", +" .. math.floor(of.seg) .. " s")
      REVISA(d.nivel <= T.nivel + 2, q .. " es nivel " .. d.nivel)
      REVISA(not of.partes[i].grupo, q .. " es de grupo")
      REVISA(of.pasos[1] and of.seg <= Dc.SUMA * #of.qids, "suma de mas: " .. of.seg)
    end
  end
  REVISA(n > 0, "no hallo ninguna por tomar de camino")
end)

PASO("C10: lo que queda junto al destino no se ofrece", function()
  local pm = I.PasosMision(Ru.BD.Mision(cerca[1]), aqui)
  T.nivel = 36
  T.hechas[cerca[1]] = nil
  T.Poner({ { cerca[1], true } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  T.Ir(1417, 0.86, 0.34)
  Dc.Olvidar()
  local r = Dc.Pensar(function() end, { meta = { map = 1417, x = pm.fin.x + 0.5, y = pm.fin.y }, clave = "x" })
  for _, q in ipairs(r and r.oferta and r.oferta.qids or {}) do REVISA(q ~= cerca[1], "se entrega en el destino y la ofrece como rodeo") end
end)

PRUEBA_FIN("1.9.5 de camino")
