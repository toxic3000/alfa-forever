-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (E10): «Hacer oro» con los precios de TU reino.
--
-- Hasta la 1.6.2 la cifra de cada lugar de caza era la de los datos: todo vendido al comerciante.
-- Un lugar cuyas criaturas sueltan algo que en tu subasta vale mucho salía igual que otro, y
-- todos los jugadores de un nivel iban al mismo lugar. Aquí, con precios de prueba:
--   1. Lo que vale en tu subasta lo que sueltan sus criaturas (todo su botín, D1) sube la cifra,
--      y se dicen las 3 cosas que más dejan.
--   2. Sin precios de la subasta, la cifra es la de los datos (nada inventado).
--   3. La piel cuenta si desuellas y te alcanza la habilidad; si no, no.
--   4. Entre los 3 mejores (los que dejan al menos el 80 % del mejor) se reparte: cada quien el
--      suyo del día; si el segundo deja mucho menos, todos al mejor.
--   5. Nunca élites, tierra del otro bando ni una zona que te queda alta, para los dos bandos.
--   6. El KPI: el cálculo contra lo que mide tu oro por hora (±30 % es «dentro»).
PRUEBA_AREA("1.7.0 hacer oro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
local Ru = NS_OF("Alfa_Rutas")
local CoM = NS_OF("Alfa_Comercio")
local O = Ru.Oro
local format = string.format
if not REVISA(O and type(O.Valor) == "function", "Hacer oro no cuenta con los precios de tu reino (no hay Oro.Valor)") then return PRUEBA_FIN() end
REVISA(AD.CargarBotin(), "no cargó el botín de las criaturas (Alfa_Datos_Botin)")

-- El juego conoce todo lo que sueltan: 50 de cobre al comerciante cada cosa.
local VENTA = 50
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  local nombre = "Botín " .. id
  return nombre, "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. nombre .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, VENTA, 7, 0, 0
end
local antesCI, antesGI = C_Item.GetItemInfo, rawget(_G, "GetItemInfo")
C_Item.GetItemInfo, GetItemInfo = info, info
local Cl = N.Cliente
local antesNombre = Cl.NombreObjeto
Cl.NombreObjeto = function(id) return (info(id)) end

local r = CoM.Reino()
local function precio(id, cobre)
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 20, 1) end
end

local function estoy(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end

estoy(1437, 0.10, 0.58)
local o = O.Mejor()
if not REVISA(o and o.base and o.pnj and #o.pnj > 0, "en Menethil no encontró dónde cazar") then return PRUEBA_FIN() end
local s1 = AD.SueltaDe(o.pnj[1])
if not REVISA(s1 and #s1.objetos > 0, "el botín de " .. tostring(o.pnj[1]) .. " no está en los datos") then return PRUEBA_FIN() end
-- Lo que más suelta su primera criatura (y no es de misión): en tu subasta vale 80 de plata.
local caro
for _, x in ipairs(s1.objetos) do if not x.mision then caro = x break end end

PASO("con los precios de tu reino sube la cifra y dice qué deja más", function()
  precio(caro.id, nil)
  local base = O.Valor(o, 35)
  REVISA(base == o.base, format("sin precios de la subasta la cifra debía ser la de los datos (%d), dice %d", o.base, base))
  precio(caro.id, 8000)
  local ph, top, _, conPrecios = O.Valor(o, 35)
  local neto = AlfaComercio.ValorNeto(caro.id)
  local espera = o.base + 80 / #o.pnj * caro.pct / 100 * ((caro.min + caro.max) / 2) * (neto - VENTA)
  print(format("PRUEBA: %s: datos %d, con tu subasta %d (espera %d); lo que más deja: %s", O.Nombre(o), o.base, ph, math.floor(espera), tostring(top[1] and top[1].id)))
  REVISA(math.abs(ph - espera) <= 2, format("la cifra con tus precios es %d y debía ser %d", ph, math.floor(espera + 0.5)))
  REVISA(conPrecios == true, "no dice que usó los precios de tu reino")
  REVISA(top[1] and top[1].id == caro.id and top[1].donde == "subasta", "lo que más deja no es " .. caro.id .. " (a la subasta)")
  REVISA(#top <= 3, "dice más de 3 cosas: " .. #top)
  local texto = O.TextoTop({ top = top })
  print("PRUEBA: «" .. tostring(texto) .. "»")
  REVISA(texto and texto:find("Botín " .. caro.id, 1, true), "el texto no nombra lo que más deja: " .. tostring(texto))
  -- (y «Hacer oro» elige con esa cifra: el mismo lugar, con más)
  local o2 = O.Mejor()
  REVISA(o2 and o2.porHora >= o2.base, "Mejor() no trae la cifra con tus precios")
  precio(caro.id, nil)
end)

PASO("la piel cuenta si desuellas y te alcanza", function()
  local lugar, nivel
  for _, e in ipairs(O.Lista()) do
    for _, id in ipairs(e.pnj) do
      local i, s = AD.Info(id), AD.SueltaDe(id)
      if i and i.desollable and s and #s.desuello > 0 and e.hasta <= 30 then lugar, nivel = e, e.hasta break end
    end
    if lugar then break end
  end
  if not REVISA(lugar, "no hay ningún lugar con criaturas desollables") then return end
  local sinPiel = { select(3, O.Valor({ base = lugar.porHora, pnj = lugar.pnj, hasta = lugar.hasta }, nivel)) }
  REVISA(sinPiel[1] == nil, "sin Desuello cuenta la piel: " .. tostring(sinPiel[1]))
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "ROGUE", nivel = nivel, oficios = { [393] = { 300, 300 } } })
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(1)
  local ph, _, piel = O.Valor({ base = lugar.porHora, pnj = lugar.pnj, hasta = lugar.hasta }, nivel)
  print(format("PRUEBA: piel en %s: %s por hora (todo: %d)", tostring(Ru.Zona(lugar.zona)), tostring(piel), ph))
  REVISA(piel and piel > 0 and ph >= lugar.porHora + piel, "con Desuello 300 no cuenta la piel")
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "ROGUE", nivel = nivel, oficios = { [393] = { 1, 75 } } })
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(1)
  local _, _, piel1 = O.Valor({ base = lugar.porHora, pnj = lugar.pnj, hasta = lugar.hasta }, nivel)
  if nivel >= 20 then REVISA(piel1 == nil, "con Desuello 1 cuenta la piel de nivel " .. nivel) end
  JUGADOR_TOXIC()
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(1)
end)

PASO("se reparte entre los 3 mejores", function()
  local l = { { v = 100 }, { v = 90 }, { v = 85 }, { v = 50 } }
  local vistos = {}
  for s = 0, 5 do
    local x, k = O.Repartir(l, s)
    vistos[x] = true
    REVISA(k == 3, "con tres parecidos debía repartir entre 3, reparte entre " .. tostring(k))
  end
  local n = 0
  for _ in pairs(vistos) do n = n + 1 end
  REVISA(n == 3, "con semillas distintas solo salen " .. n .. " de 3")
  for s = 0, 5 do
    local x, k = O.Repartir({ { v = 100 }, { v = 70 }, { v = 60 } }, s)
    REVISA(k == 1 and x.v == 100, "si el segundo deja mucho menos, todos debían ir al mejor")
  end
  -- Seis jugadores en Menethil, a su nivel: no todos al mismo lugar.
  local lugares = {}
  for _, nombre in ipairs({ "Ana", "Beto", "Ciro", "Dana", "Eloy", "Fer" }) do
    CON(_G, { UnitName = function(u) if u == "player" then return nombre end return "Otro" end }, function()
      local x = O.Mejor()
      if x then lugares[math.floor(x.wx) .. ":" .. math.floor(x.wy)] = true end
    end)
  end
  local k = 0
  for _ in pairs(lugares) do k = k + 1 end
  print("PRUEBA: seis jugadores en Menethil van a " .. k .. " lugares distintos")
  REVISA(k >= 2, "seis jugadores van todos al mismo lugar")
end)

PASO("nunca élites, tierra del otro bando ni una zona alta", function()
  local CASOS = {
    { "Humano 12", { bando = "Alianza", raza = "Humano", clase = "ROGUE" }, "A", 12, { 1436, 0.56, 0.47 } },
    { "Enano 45", { bando = "Alianza", raza = "Enano", clase = "HUNTER" }, "A", 45, { 1446, 0.51, 0.28 } },
    { "Orco 25", { bando = "Horda", raza = "Orco", clase = "WARLOCK" }, "H", 25, { 1442, 0.46, 0.60 } },
    { "Tauren 50", { bando = "Horda", raza = "Tauren", clase = "WARRIOR" }, "H", 50, { 1444, 0.75, 0.44 } },
    { "Renegado 60", { bando = "Horda", raza = "No-muerto", clase = "MAGE" }, "H", 60, { 1423, 0.80, 0.58 } },
  }
  for _, c in ipairs(CASOS) do
    local j = {}
    for k, v in pairs(c[2]) do j[k] = v end
    j.nivel = c[4]
    JUGADOR(j)
    if Ru.Indice.Olvidar then Ru.Indice.Olvidar() end
    FIRE_EVENT("PLAYER_LEVEL_UP", c[4])
    estoy(c[5][1], c[5][2], c[5][3])
    local x = O.Mejor()
    if REVISA(x, c[1] .. ": no encontró dónde") then
      for _, id in ipairs(x.pnj) do
        local i = AD.Info(id)
        REVISA(not i or (i.rango or 0) == 0, c[1] .. ": manda a una élite (" .. id .. ")")
        REVISA(not AD.Alto(id, c[4]), c[1] .. ": manda a enemigos altos (" .. id .. ")")
      end
      local dueno = AD.BandoZona(x.zona)
      REVISA(not dueno or dueno == c[3], c[1] .. ": manda a tierra del otro bando")
      REVISA(not AlfaRuta.Riesgo({ { mapa = x.map, x = x.x, y = x.y, npc = x.pnj[1] } }, { nivel = c[4] }), c[1] .. ": el lugar tiene peligro")
      print(format("PRUEBA: %s: %s (%d-%d), %s", c[1], tostring(Ru.Zona(x.map)), x.desde, x.hasta, O.Cifra(x.porHora)))
    end
  end
  JUGADOR_TOXIC()
  FIRE_EVENT("PLAYER_LEVEL_UP", 35)
end)

PASO("el KPI: el cálculo contra lo que mide tu oro por hora", function()
  local c = O.Comparar({ porHora = 50000 }, { porHora = 40000 })
  REVISA(c and c.dentro == true and math.abs(c.diferencia + 0.2) < 1e-6, "-20 % debía quedar dentro")
  c = O.Comparar({ porHora = 50000 }, { porHora = 30000 })
  REVISA(c and c.dentro == false, "-40 % debía quedar fuera")
  REVISA(O.Comparar({ porHora = 50000 }, nil) == nil, "sin medida no hay comparación")
end)

C_Item.GetItemInfo, GetItemInfo = antesCI, antesGI
Cl.NombreObjeto = antesNombre
PRUEBA_FIN()
