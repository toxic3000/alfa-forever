-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8 (7): la tanda dice su oro, y lo usa solo para desempatar si juntas para la montura.
--
--   T1  la tanda dice lo que pagan sus misiones, sumado de los datos, y se lee donde ya entras (Mis misiones y «Para ti»)
--   T2  una misión sin su dinero en los datos no se inventa: «por lo menos»
--   T3  la recompensa que no usarías va aparte, a precio de comerciante; la que te sirve no se vende
--   T4  con el plan de la montura y oro por juntar, entre parecidas gana la que paga más; sin el plan, o con el oro completo,
--       la tanda es la de siempre
--   T5  nunca a cambio de subir más lento de lo que es un empate, ni adelanta las de la zona de al lado
--   T6  en «Para ti» el texto no se corta con todas las frases: el riesgo primero, y del oro solo lo que pagan
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.8 tanda con oro")
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local Pt, Td, To, Pl = Ru.ParaTi, Ru.Tanda, Ru.TandaOro, Ru.Planes
if not REVISA(To and Pt.Sirve, "la tanda no sabe lo que paga") then PRUEBA_FIN() return end
local fmt = string.format
local function sinColor(t) return (tostring(t):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
Pt.Pedir() T.Cuadros(function() return Pt.Estado() == "listo" end, 120, 30)
local function armar(op)
  local res
  Ru.Tareas.Lanzar("prueba198", function(ceder) return Td.Armar(ceder, op) end, function(r) res = r or { porque = "error" } end)
  local s = T.Cuadros(function() return res ~= nil end, 200, 30)
  return res or {}, s
end
local function ids(res) local l = {} for _, pm in ipairs(res.partes or {}) do l[#l + 1] = pm.q.id end table.sort(l) return table.concat(l, ",") end
local function porHora(res) return res.xp / res.seg * 3600 end

local siempre, tardo
PASO("T1: lo que pagan sus misiones, dicho", function()
  siempre, tardo = armar()
  if not REVISA(siempre.pasos and siempre.pagan, "no hay tanda, o no trae su oro: " .. tostring(siempre.porque)) then return end
  local suma, sin = 0, 0
  for _, pm in ipairs(siempre.partes) do
    local q = AlfaDatos.Mision(pm.q.id)
    if q and (q.dinero or 0) > 0 then suma = suma + q.dinero else sin = sin + 1 end
  end
  print(fmt("MEDIDA %d misiones, %d XP, pagan %d (%d sin dato), sobran %d", siempre.n, siempre.xp, siempre.pagan.paga, siempre.pagan.faltan, siempre.pagan.vende))
  REVISA(suma > 0 and siempre.pagan.paga == suma and siempre.pagan.faltan == sin, "los datos dicen " .. suma .. " y la tanda " .. siempre.pagan.paga)
  Td.Pedir() T.Cuadros(function() return Td.Hecha() ~= nil end, 120, 30)
  local e = Td.Estado()
  print("TANDA: " .. sinColor(e and e.texto))
  REVISA(e and e.estado == "lista" and e.oro and e.oro:find("Pagan", 1, true), "la tanda no dice lo que paga")
  REVISA(not (e.oro or ""):find("para tu montura", 1, true), "sin el plan de la montura dice que escogió por el oro")
  N.Emitir("SHOW_OPTIONS", "parati") T.Correr() RUN_TIMERS(2)
  REVISA(T.Dice(Ru.ParaTiUI.tanda, "Pagan"), "«Para ti» no lo enseña")
end)

PASO("T2: sin el dato no se inventa", function()
  local mision = Ru.BD.Mision
  local con, sin = { id = 1, money = 5000 }, { id = 2, xp = 3000, level = 37 }
  Ru.BD.Mision = function(id) return id == 1 and con or id == 2 and sin or mision(id) end
  local o = To.De({ { q = con }, { q = sin } })
  REVISA(o.paga == 5000 and o.faltan == 1, "sumó " .. o.paga)
  REVISA(sinColor(To.Texto(o)):find("Pagan por lo menos", 1, true), "no dice «por lo menos»: " .. sinColor(To.Texto(o)))
  REVISA(To.Texto(To.De({ { q = sin } })) == nil, "sin ningún dato dijo una cifra")
  Ru.BD.Mision = mision
end)

PASO("T3: la recompensa que no usarías, aparte", function()
  local mision, sirve, venta = Ru.BD.Mision, Pt.Sirve, Ru.Indice.Venta
  local q = { id = 1, money = 5000, rewards = { 11, 14 }, choices = { 12, 13 } }
  Ru.BD.Mision = function(id) return id == 1 and q or mision(id) end
  Ru.Indice.Venta = function(id) return ({ [11] = 700, [12] = 900, [13] = 1200, [14] = 5000 })[id] or 0 end
  local s = { [11] = false, [12] = false, [13] = false } -- (la 14 es una poción: no se juzga)
  Pt.Sirve = function(id) return s[id] end
  local o = To.De({ { q = q } })
  REVISA(o.paga == 5000 and o.vende == 700 + 1200, "por lo que no usa: " .. o.vende .. " (son 1900)")
  local t = sinColor(To.Texto(o))
  print("TEXTO: " .. t)
  REVISA(t:find("Pagan unos", 1, true) and t:find("con el comerciante", 1, true), "no lo dice aparte")
  s[12] = true
  REVISA(To.De({ { q = q } }).vende == 700, "vende la recompensa que tomaría")
  Ru.BD.Mision, Pt.Sirve, Ru.Indice.Venta = mision, sirve, venta
  -- de verdad: una pieza que mejora lo que traes sirve; una que el catálogo no conoce no se juzga
  local con
  for _, c in ipairs(Pt.Candidatos()) do if c.premio and not c.premio.casillas and not c.gris then con = c.premio.id break end end
  if REVISA(con, "ninguna candidata trae una mejora") then REVISA(Pt.Sirve(con) == true, "una mejora sale como que no sirve") end
  REVISA(Pt.Sirve(99999999) == nil, "juzgó algo que no conoce")
end)

local dinero = 100000
GetMoney = function() return dinero end
PASO("T4: desempata solo con el plan de la montura y oro por juntar", function()
  -- (las candidatas pagan muy distinto y rinden parejo: en Arathi, con los datos de verdad, ninguna empata y la tanda no
  --  cambia; lo que da y tarda cada una no se toca)
  local paga, peso, cuantas = To.Paga, Pt.Peso, Td.CUANTAS.equilibrado
  Pt.Peso, Td.CUANTAS.equilibrado = function() return 500 end, 6
  To.Paga = function(q) if q and q.id then return q.id % 2 == 0 and 9000 or 100 end return paga(q) end
  REVISA(not To.Junta(), "sin plan cree que juntas para la montura")
  local base = armar()
  local pl = Pl.Nuevo("Listo para el 40", { { tipo = "oro", cobre = 9000000 } }, "montura")
  Ru.Personaje().planActivo = pl.id
  REVISA(Pl.Activo() == pl and To.Junta(), "con el plan activo y oro por juntar no lo sabe")
  local con, s = armar()
  print(fmt("MEDIDA sin plan: paga %d en %d min, %d XP/h; con plan: paga %d en %d min, %d XP/h (%.1f s de armar, antes %.1f)",
    base.pagan.paga, base.seg / 60, porHora(base), con.pagan.paga, con.seg / 60, porHora(con), s, tardo or 0))
  REVISA(con.pagan.paga / con.seg > base.pagan.paga / base.seg, "con el plan de la montura no escogió las que pagan más")
  REVISA(con.pagan.elegida and To.Texto(con.pagan):find("para tu montura", 1, true), "no dice por qué las escogió")
  REVISA(porHora(con) >= porHora(base) * (1 - To.EMPATE), "por el oro bajó de " .. porHora(base) .. " a " .. porHora(con) .. " XP/h")
  for _, r in ipairs({ 60, 120 }) do
    Ru.Personaje().planActivo = nil
    local a = armar({ rato = r })
    Ru.Personaje().planActivo = pl.id
    local b = armar({ rato = r })
    print(fmt("MEDIDA %d min: %d -> %d de oro, %d -> %d XP", r, a.pagan and a.pagan.paga or 0, b.pagan and b.pagan.paga or 0, a.xp or 0, b.xp or 0))
    REVISA(not b.pagan.elegida or b.pagan.paga > a.pagan.paga, r .. " min: escogió otra que no paga más")
    REVISA(b.seg <= r * 60 and b.xp >= a.xp * (1 - To.EMPATE), r .. " min: se pasa del rato o da menos experiencia")
  end
  dinero = 99999999
  REVISA(not To.Junta(), "con el oro completo sigue juntando")
  REVISA(ids(armar()) == ids(base), "con el oro completo cambió la tanda")
  dinero = 100000
  Ru.Personaje().planActivo = nil
  REVISA(ids(armar()) == ids(base), "sin el plan cambió la tanda")
  To.Paga, Pt.Peso, Td.CUANTAS.equilibrado = paga, peso, cuantas
end)

PASO("T6: en «Para ti» nada se corta, y el riesgo va antes que el oro", function()
  Td.Pedir() T.Cuadros(function() return Td.Hecha() ~= nil end, 120, 30)
  local res = Td.Hecha()
  if not REVISA(res and res.pagan, "no hay tanda") then return end
  local pagan, riesgos = res.pagan, res.riesgos
  res.pagan = { paga = 28700, sabidas = 5, faltan = 2, vende = 12300, elegida = true }
  res.riesgos = { elite = 0, alto = 2, caidas = 1, disputada = true }
  N.Emitir("SHOW_OPTIONS", "parati") T.Correr() RUN_TIMERS(2)
  N.RehacerPagina(Ru.ParaTiUI.vista) RUN_TIMERS(2)
  local fs = Ru.ParaTiUI.tanda.Texto
  local t = sinColor(fs:GetText())
  print("TARJETA (" .. fs:GetWidth() .. "): " .. t)
  REVISA(not fs:IsTruncated(), "el texto de la tarjeta sale cortado")
  local a, b = t:find("Te arriesgas a", 1, true), t:find("Pagan por lo menos", 1, true)
  REVISA(a and b and a < b, "el oro va antes que el riesgo")
  local e = Td.Estado()
  REVISA(e.oro and e.oro:find("con el comerciante", 1, true) and e.oro:find("para tu montura", 1, true), "el detalle ya no lo dice todo")
  res.pagan, res.riesgos = pagan, riesgos
end)

PASO("T5: solo empates", function()
  local function x(id, peso, money, malo) return { c = { qid = id, seg = 0, esf = 600, e = { id = id, money = money } }, peso = peso, malo = malo or false } end
  local function orden(l) local o = {} for i, a in ipairs(l) do o[i] = a.c.qid end return table.concat(o, " ") end
  local l = { x(1, 100, 10), x(2, 95, 900), x(3, 80, 5000), x(4, 79, 6000), x(5, 78, 9000, true) }
  REVISA(To.Desempatar(l) == true and orden(l) == "2 1 4 3 5", "quedó " .. orden(l) .. " (son 2 1 4 3 5)")
  l = { x(1, 100, 10), x(2, 90, 9000) }
  REVISA(To.Desempatar(l) == false and orden(l) == "1 2", "adelantó una que da 10 % menos")
  local propia, vecina = x(1, 100, nil), x(2, 97, 9000)
  vecina.vecina = true
  REVISA(To.Desempatar({ propia, vecina }) == false, "una de la zona de al lado pasó delante de las de la tuya")
  local v2 = x(3, 96, 20000)
  v2.vecina = true
  l = { propia, vecina, v2 }
  REVISA(To.Desempatar(l) == true and orden(l) == "1 3 2", "las de al lado no se desempatan entre ellas: " .. orden(l))
  local function t(xp, seg, paga) return { pasos = {}, xp = xp, seg = seg, tanda = {}, pagan = { paga = paga } } end
  local a = t(10000, 3600, 100)
  local b, c, d = t(9500, 3600, 900), t(9000, 3600, 9000), t(10000, 3600, 90)
  REVISA(To.Elegir(a, b) == b and To.Elegir(a, c) == a and To.Elegir(a, d) == a, "cambió experiencia por oro, o al revés")
  REVISA(To.Elegir(a, { porque = "nada" }) == a, "se quedó sin tanda")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
