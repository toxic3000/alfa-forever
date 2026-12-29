-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (28, 29, 32, 33 y 34): avance, oro y equipo.
--   R  28: 20 min activos a menos del 60 % de tu promedio → una línea en el recuadro con algo que rinde más (con el
--      recuadro cerrado, un aviso al día); a tu paso normal, nada; en la pelea, nada; la X la calla
--   S  29: «Tu sesión» dice cómo vas contra tu promedio de otros días (sin sumar una línea)
--   M  32: el renglón de la montura dice cuánto oro hoy; la meta sale de lo que falta y de los días que te quedan
--   O  33: cerca de donde rinde el doble que tú, la vuelta de oro se ofrece una vez al día
--   E  34: en una pieza que no te sirve, el globo dice qué misión te da la mejora de esa ranura
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 avance y oro")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru
local Pt, Ln, Vo = Ru.ParaTi, Ru.Lineas, Ru.VueltaOro
local Sh = N.SuHora
local In = NS_OF("Alfa_Inicio")
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
local function de(id) for _, o in ipairs(avisos) do if o.id == id then return o end end end
local function linea(clave) while true do local d = Ln.Siguiente() if not d then return nil end if d.clave == clave then return d end Ln.Quitar(d.clave) end end
local ALaVista = Ln.ALaVista
local hoyD = tostring(date("%Y%m%d"))
local function limpiar()
  avisos = {}
  Ln.Olvidar()
  if Pt.OlvidarRitmo then Pt.OlvidarRitmo() end
  local d = Ru.Personaje()
  d.propuestaDia, d.oroOfrecido = nil, nil
end
local function medido(xpHora, oroHora) -- 3 h de misiones en días pasados
  Sh.Olvidar()
  local d = N.DatosPersonaje("suhora")
  d.v, d.dias, d.zonas = 1, { ["20261201"] = { misiones = { s = 10800, x = xpHora * 3, c = oroHora * 3 } } }, {}
  -- (1.9.8: la vuelta de oro compara con lo que sacas contando lo que recoges, que se guarda aparte: aquí, puras monedas)
  d.oro = { ["20261201"] = { misiones = { s = 10800, m = oroHora * 3, b = 0 } } }
end
local posible = Sh.Reciente ~= nil
-- (el reloj adelanta sin correr los cuadros: con los de verdad, 40 min tardan 5 en el banco)
local relojito, extra = GetTime, 0
GetTime = function() return relojito() + extra end
-- 21 min activos con `xp` ganada por minuto
local function jugar(xpMin)
  for i = 1, 84 do
    Sh.Senal("misiones")
    extra = extra + 15
    if i % 4 == 0 and xpMin > 0 then N.Emitir("ALFA_XP", xpMin) end
    Sh.Tic()
  end
end

PASO("R1. a la mitad de tu ritmo: una línea con algo mejor y su botón", function()
  Pt.Pedir() R170.Correr(function() return Pt.Estado() == "listo" end)
  REVISA(#(Pt.Lista("nivel") or {}) > 0, "no hay nada de tu nivel en «Para ti»")
  limpiar() medido(4650, 1300)
  Ln.ALaVista = function() return true end
  jugar(35)
  if posible then
    local r = Sh.Reciente()
    REVISA(r and r.xpHora > 1500 and r.xpHora < 2700, "la medida de los últimos 20 min: " .. tostring(r and r.xpHora))
    Pt.Pedir() R170.Correr(function() return Pt.Estado() == "listo" end)
    -- (1.9.5: ofrece la tanda completa, que se arma en el fondo: sale en el rato siguiente)
    R170.Cuadros(function() Pt.RevisarRitmo() return Ln.Hay("ritmo") end, 120, 1)
  end
  local d = linea("ritmo")
  REVISA(d, "a la mitad de tu ritmo no propone nada")
  if d then
    print("KPI 28 propuesta: " .. d.titulo .. " | " .. d.texto)
    REVISA(d.uno and type(d.uno[2]) == "function", "sin botón")
    REVISA(#avisos == 0 or not de("rutas.ritmo"), "además salió un aviso")
    if d.cerrar then d.cerrar() end
    Pt.RevisarRitmo()
    REVISA(not Ln.Hay("ritmo"), "tras la X volvió enseguida")
  end
end)

PASO("R2. recuadro cerrado: un aviso, y no otro ese día", function()
  limpiar()
  Ln.ALaVista = function() return false end
  if posible then Pt.RevisarRitmo() Pt.OlvidarRitmo() Pt.RevisarRitmo() end
  local n = 0
  for _, o in ipairs(avisos) do if o.id == "rutas.ritmo" then n = n + 1 end end
  REVISA(n == 1, "salieron " .. n .. " avisos (esperaba 1)")
end)

PASO("R3. a tu paso, en la pelea o a nivel máximo: nada", function()
  if not posible then return end
  limpiar()
  local ic, gm = InCombatLockdown, GetMaxPlayerLevel
  InCombatLockdown = function() return true end
  REVISA(Pt.RitmoBajo() == nil, "propone en plena pelea")
  InCombatLockdown = ic
  GetMaxPlayerLevel = function() return 38 end
  REVISA(Pt.RitmoBajo() == nil, "propone a nivel máximo")
  GetMaxPlayerLevel = gm
  medido(4650, 1300)
  jugar(80)
  REVISA(Pt.RitmoBajo() == nil, "a 4 800 XP/h dice que vas lento")
end)

PASO("S. «Tu sesión» contra tu promedio", function()
  local Ca = In.Camino
  local dias = Ca.Dias
  Ca.Dias = function(n) return { { hoy = true, xp = 3000, seg = 3600 }, { xp = 4657 * 5, seg = 3600 * 5 }, { xp = 4657 * 3, seg = 3600 * 3 } } end
  local e = { maximo = false, ritmo = 3341, prom = 3341, activo = 3400, dur = 3600, inicio = time() - 3600, xp = 3155, ganado = 1300, gastado = 0, misiones = 4 }
  local t = In.Pagina and In.Pagina.TarjetaSesion and In.Pagina.TarjetaSesion(e)
  REVISA(t, "no hay tarjeta de la sesión")
  if t then
    print("KPI 29: " .. t.texto:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    REVISA(t.texto:find("-28 %", 1, true), "no dice que vas 28 % abajo: " .. t.texto)
    REVISA(t.ayuda:find("4,657", 1, true) or t.ayuda:find("4657", 1, true) or t.ayuda:find("4 657", 1, true), "la ayuda no dice tu promedio: " .. t.ayuda)
    e.activo = 300
    REVISA(not In.Pagina.TarjetaSesion(e).texto:find("%%"), "con 5 min de sesión ya compara")
  end
  Ca.Dias = dias
end)

PASO("M. la montura: cuánto oro hoy", function()
  local Mo, Ca = In.Montura, In.Camino
  local gm, ux, uxm, eq, dias, od = GetMoney, UnitXP, UnitXPMax, Mo.Equitacion, Ca.Dias, In.Sesion.OroDeHoy
  GetMoney = function() return 380000 end -- 38 de oro
  UnitXP, UnitXPMax = function() return 0 end, function() return 80800 end
  Mo.Equitacion = function() return 0 end
  Ca.Dias = function() return { { xp = 4600 * 6, seg = 3600 * 6 }, { xp = 4600 * 6, seg = 3600 * 6 } } end
  In.Sesion.OroDeHoy = function() return 30000, 30000 end
  local r = Mo.Renglon()
  REVISA(r, "no hay renglón de la montura en el 38")
  if r then
    local t = tostring(r.texto):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    print("KPI 32: " .. t .. " | " .. tostring(r.ayuda):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / "))
    REVISA(t:find("hoy, 3 de 9", 1, true), "no dice la meta de hoy: " .. t)
    -- 166 500 XP a 4 600/h son 36 h; a 6 h por día, 7 días; faltan 62 + 3 de hoy = 65 entre 7 = 9
    local h = Mo.Hoy and Mo.Hoy()
    REVISA(h and h.dias == 7 and math.floor(h.meta / 10000) == 9, "la cuenta: " .. tostring(h and h.dias) .. " días, " .. tostring(h and h.meta))
    In.Sesion.OroDeHoy = function() return 100000, 100000 end
    REVISA(tostring(Mo.Renglon().texto):find("ya juntaste", 1, true), "con la meta hecha no lo dice")
  end
  GetMoney, UnitXP, UnitXPMax, Mo.Equitacion, Ca.Dias, In.Sesion.OroDeHoy = gm, ux, uxm, eq, dias, od
end)

PASO("O. la vuelta de oro, donde rinde y una vez al día", function()
  local H = Ru.Hacer
  local oro, rato, alDia = H.Oro, H.Rato, H.MiradaAlDia
  H.MiradaAlDia = function() return true end -- (lo mirado, de aquí y de ahora)
  local lugar = { segundos = 90, map = 1417, x = 0.5, y = 0.45 }
  local ph = 90000
  local pedidos = 0
  H.Oro = function() return { titulo = "Ogros Puño Roca", porHora = ph, cifra = Ru.Oro.Cifra(ph), lugar = lugar } end
  H.Rato = function(m) pedidos = pedidos + m return true end
  Sh.Olvidar() medido(4650, 1300)
  limpiar()
  Ln.ALaVista = function() return true end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(75)
  local d = linea("oro")
  REVISA(d, "junto a donde rinde 9 de oro por hora no ofrece nada")
  if d then
    print("KPI 33: " .. d.titulo .. " | " .. d.texto:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    d.uno[2]()
    REVISA(pedidos == 30, "el botón no arma la vuelta de 30 min")
    Ln.Olvidar()
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA") TIEMPO(75)
    REVISA(not Ln.Hay("oro"), "el mismo día lo ofreció dos veces")
    limpiar()
    lugar.segundos = 900
    REVISA(not Vo.Ofrecer(), "lo ofrece a 15 min")
    lugar.segundos, ph = 90, 2000
    REVISA(not Vo.Ofrecer(), "lo ofrece aunque deje casi lo mismo que sacas")
    -- con el recuadro cerrado comparte el aviso del día con la 28
    ph = 90000
    Ln.ALaVista = function() return false end
    REVISA(Vo.Ofrecer() == true and #avisos == 1, "con el recuadro cerrado no salió su aviso")
    Pt.OlvidarRitmo()
    REVISA(Pt.UnaAlDia("x", "y", "z") == false, "el mismo día salieron dos propuestas")
  end
  H.Oro, H.Rato, H.MiradaAlDia = oro, rato, alDia
end)

PASO("E. la pieza que no te sirve: dónde está la que sí", function()
  local Mj = NS_OF("Alfa_Comodidades").Mejoras
  local E = N.Equipo
  local co, inf = E.Comparar, E.Info
  local objetos = {}
  for _, c in ipairs((Pt.Candidatos()) or {}) do if c.premio and c.premio.id and not c.premio.casillas then objetos[#objetos + 1] = c end end
  REVISA(#objetos > 0, "ninguna misión a tu alcance da una mejora")
  local inv = objetos[1] and objetos[1].premio.inv or 5
  E.Comparar = function(l) if tostring(l):find("item:99999", 1, true) then return { usable = true, delta = -5, pct = -10, ranura = 5 } end return co(l) end
  E.Info = function(l) if tostring(l):find("item:99999", 1, true) then return { inv = inv } end return inf(l) end
  local t = Mj.DondeMejora and Mj.DondeMejora("item:99999")
  print("KPI 34: " .. tostring(t) .. " (" .. #objetos .. " misiones con mejora en la lista)")
  REVISA(type(t) == "string" and t:find("«", 1, true), "no dice dónde está la mejora")
  E.Comparar = function(l) if tostring(l):find("item:99999", 1, true) then return { usable = true, delta = 5, pct = 10, ranura = 5 } end return co(l) end
  REVISA(not (Mj.DondeMejora and Mj.DondeMejora("item:99999")), "en una que sí te sirve también lo dice")
  E.Comparar, E.Info = co, inf
end)

K.Aviso = av
Ln.ALaVista = ALaVista
Ln.Olvidar()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
