-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (8): si vas lento, la línea que ya existía ofrece la tanda completa; y mira la que va en marcha.
--
-- Hasta la 1.9.4 ofrecía una sola misión, y con una tanda en marcha no miraba nada.
--   V1  vas lento en tu guía: la línea ofrece la tanda (misiones, zona y minutos), sin prometer experiencia
--   V2  «Empezar» la abre
--   V3  una tanda que va bien, o con menos de 20 minutos, no dice nada
--   V4  a menos de la mitad tras 20 minutos: lo dice con lo medido y su causa si se sabe, una vez
--   V5  «Otra tanda» la cambia por una en otra zona; si no hay, la de ahora sigue
--   V6  con el recuadro cerrado, el aviso único del día; en la pelea, nada
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.5 ritmo y tanda")
local N = R170.Entrar()
local T, K = R170, N.Kit
local Ru, Sh = T.Ru, N.SuHora
local Pt, Td, H, Ln, Pr = Ru.ParaTi, Ru.Tanda, Ru.Hacer, Ru.Lineas, Ru.Prometido
if not REVISA(Td.Lenta and Td.Otra, "la tanda en marcha no se mira") then PRUEBA_FIN() return end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
local visto = Ln.ALaVista
local vista = true
Ln.ALaVista = function() return vista end
local function listo() return Pt.Estado() == "listo" end
local gt, extra = GetTime, 0
GetTime = function() return gt() + extra end
local function linea()
  if Ln.OlvidarCerradas then Ln.OlvidarCerradas() end
  local d
  while true do d = Ln.Siguiente() if not d or d.titulo:find("XP/h", 1, true) or d.titulo:find("tu tanda va", 1, true) then return d end Ln.Quitar(d.clave) end
end
local function limpio()
  avisos = {}
  Ln.Olvidar() Pt.OlvidarRitmo()
  if Ln.OlvidarCerradas then Ln.OlvidarCerradas() end
end

PASO("V1: vas lento, y ofrece la tanda completa", function()
  limpio()
  local ritmo = Pt.RitmoBajo
  Pt.RitmoBajo = function() return 2100, 4650 end
  Pt.Pedir() T.Cuadros(listo, 120, 30)
  T.Cuadros(function() Pt.RevisarRitmo() return Ln.Hay("ritmo") end, 120, 1)
  Pt.RitmoBajo = ritmo
  local d = linea()
  if not REVISA(d, "no propone nada") then return end
  print("   " .. d.titulo .. " | " .. d.texto .. " [" .. d.uno[1] .. "]")
  REVISA(d.texto:find("tanda", 1, true) and d.texto:find("misiones", 1, true), "ofrece una misión suelta: " .. d.texto)
  REVISA(not d.texto:find("XP", 1, true), "promete experiencia: " .. d.texto)
  REVISA(#avisos == 0, "además salió un aviso")
  if REVISA(d.uno[1] == "Empezar", "el botón dice " .. tostring(d.uno[1])) then d.uno[2]() end
end)

PASO("V2: «Empezar» la abre, y la línea se va", function()
  T.Cuadros(function() return H._.ruta() ~= nil end, 120, 30)
  REVISA(H._.ruta() and H._.ruta().tanda, "no abrió la tanda")
  REVISA(linea() == nil, "la línea sigue")
end)

PASO("V3: con menos de 20 minutos, o si va bien, nada", function()
  limpio()
  extra = extra + 900
  REVISA(Td.Lenta() == nil and not Pt.RevisarRitmo(), "a los 15 minutos ya dice que va lenta")
  local a = H._.laMia()
  local seg = Ru.Guia.Segundos(a.id)
  if not REVISA(seg, "la tanda no trae los segundos de cada parada") then return end
  -- (en la parada 1 a los 21 min, como si se hubieran calculado 15 para ella)
  extra = extra + 360
  local era = seg[1]
  seg[1] = 900
  REVISA(Td.Lenta() == nil, "va a más de la mitad y dice que va lenta")
  seg[1] = era
  local va = Pr.Va()
  print(string.format("   real %d s, calculado %d s", va.s, va.hecho))
end)

PASO("V4: a menos de la mitad, lo dice con lo medido", function()
  limpio()
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(not Pt.RevisarRitmo(), "lo dice en plena pelea")
  InCombatLockdown = ic
  REVISA(Pt.RevisarRitmo(), "la tanda va a menos de la mitad y no dice nada")
  local d = linea()
  if not REVISA(d, "sin línea") then return end
  print("   " .. d.titulo .. " | " .. d.texto .. " [" .. d.uno[1] .. "]")
  REVISA(d.titulo:find("21 min", 1, true), "no dice lo que llevas: " .. d.titulo)
  REVISA(not d.texto:find("Caíste", 1, true) and not d.texto:find("viajes", 1, true), "inventa la causa: " .. d.texto)
  REVISA(not Pt.RevisarRitmo(), "lo dice dos veces")
  -- con dos caídas, esa es la causa
  FIRE_EVENT("PLAYER_DEAD") extra = extra + 30 FIRE_EVENT("PLAYER_DEAD")
  limpio()
  Pt.RevisarRitmo()
  d = linea()
  REVISA(d and d.texto:find("Caíste 2 veces", 1, true), "caíste dos veces y no lo dice: " .. tostring(d and d.texto))
  H._.ruta().prometido.c = 0
  -- más de la mitad medida en viajes
  local viaje = Sh.Viaje
  Sh.Viaje = function() return { seg = (H._.ruta().prometido.v or 0) + 1000 } end
  REVISA(tostring((Td.Lenta() or {}).porque):find("viajes", 1, true), "no dice que se fue en viajes")
  Sh.Viaje = viaje
end)

PASO("V5: «Otra tanda» la cambia; si no hay, sigue la de ahora", function()
  limpio()
  local armar, pedido = Td.Armar, nil
  local antes = H._.ruta()
  Td.Armar = function(ceder, op) pedido = op return { porque = "nada" } end
  Pt.RevisarRitmo()
  local d = linea()
  if not REVISA(d, "sin línea") then Td.Armar = armar return end
  d.uno[2]()
  T.Cuadros(function() return pedido ~= nil and not Td.Esperando() end, 120, 30)
  REVISA(H._.ruta() == antes, "sin otra que darte, te quitó la que llevabas")
  REVISA(pedido and pedido.fuera == 1417, "no busca en otra zona: " .. tostring(pedido and pedido.fuera))
  REVISA(#avisos == 1 and tostring(avisos[1].texto):find("sigue con la que llevas", 1, true), "no dice qué pasó: " .. tostring(avisos[1] and avisos[1].texto))
  -- una con el rato de 60: la otra cabe en lo que queda
  antes.tanda.rato = 60
  local lenta = Td.Lenta()
  REVISA(lenta and lenta.queda and lenta.queda < 40, "no cuenta lo que ya usaste de tu rato")
  Td.Armar = function(ceder, op) pedido = op op.fuera = nil return armar(ceder, op) end
  Td.Otra()
  T.Cuadros(function() return H._.ruta() ~= nil and H._.ruta() ~= antes end, 200, 30)
  Td.Armar = armar
  local r = H._.ruta()
  REVISA(r and r ~= antes and r.tanda, "no abrió la otra")
  REVISA(r and r.tanda.rato and r.tanda.rato <= 39, "la otra se pasa de tu rato: " .. tostring(r and r.tanda.rato))
  REVISA(Td.Lenta() == nil, "la nueva empieza y ya va lenta")
  antes.tanda.rato = nil
end)

PASO("V6: con el recuadro cerrado, un aviso y ya", function()
  limpio()
  vista = false
  Ru.Personaje().propuestaDia = nil
  H._.ruta().tanda.rato = nil
  extra = extra + 3600
  Pt.RevisarRitmo() Pt.OlvidarRitmo() Pt.RevisarRitmo()
  local n = 0
  for _, o in ipairs(avisos) do if o.id == "rutas.ritmo" then n = n + 1 end end
  REVISA(n == 1, "salieron " .. n .. " avisos (esperaba 1)")
  H.Terminar(true)
end)
GetTime, K.Aviso, Ln.ALaVista = gt, av, visto
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
