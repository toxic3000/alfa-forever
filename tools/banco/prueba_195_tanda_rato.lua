-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (5): «¿Cuánto tiempo tienes?». La tanda cabe en tu rato, y el plan de Inicio la usa.
--
-- Hasta la 1.9.4 la tanda duraba lo que durara (dos horas o más), y el plan de Inicio llevaba otra cuenta de tus misiones.
--   T1  con 30 min, 1 h y 2 h, la tanda entera (viaje incluido) cabe, y lo último es entregar (o la posada)
--   T2  más tiempo, más experiencia; sin límite, la de siempre
--   T3  si no cabe ni una, lo dice y no arma una que se pase
--   T4  la posada: a 4 minutos o menos entra al final; a más, no; y se marca sola al descansar
--   T5  Mis misiones: un botón con tu rato, que lo recuerda, y la línea dice la tanda de ese rato
--   T6  Inicio: «1 h» arma la misma tanda de una hora, sin otra cuenta, y «Empezar» la empieza
--   T7  al acabarla, un solo aviso dice lo que sigue del plan, y el plan avanza
--   T8  «Una hora de caza» es la tanda de una hora
--   T10 con la meta de dos niveles casi cumplida, el rato que elegiste se llena igual
--   T11 con algo listo para entregar sigue el botón del rato y la tanda, debajo de «Entregar lo listo»
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.5 tanda con rato")
local N = R170.Entrar()
local T, K = R170, N.Kit
local Ru, In = T.Ru, NS_OF("Alfa_Inicio")
local Pt, Td, H, Cb = Ru.ParaTi, Ru.Tanda, Ru.Hacer, Ru.CercaBuscar
if not REVISA(Td.PonerRato and AlfaRuta.Tanda, "la tanda no sabe cuánto tiempo tienes") then PRUEBA_FIN() return end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
local buscar, posadaEn = Cb.Find, nil
Cb.Find = function(tipo, linea, desde, ceder)
  if tipo ~= "innkeeper" then return buscar(tipo, linea, desde, ceder) end
  if not posadaEn then return nil, "none" end
  return { kind = "npc", id = 1, name = "Tabernera Prueba", map = desde.map, x = desde.x, y = desde.y }, posadaEn
end
local function listo() return Pt.Estado() == "listo" end
Pt.Pedir() T.Cuadros(listo, 120, 30)
local function armar(op)
  local res
  Ru.Tareas.Lanzar("prueba195", function(ceder) return Td.Armar(ceder, op) end, function(r) res = r or { porque = "error" } end)
  T.Cuadros(function() return res ~= nil end, 200, 30)
  return res or {}
end
local function ultima(res)
  local s = res.pasos[#res.pasos]
  local m = (s.goals or s.objetivos)[1]
  return m.t or m.tipo, m
end

local xps = {}
PASO("T1: cabe en tu rato y acaba entregando", function()
  for _, r in ipairs({ 30, 60, 120 }) do
    local res = armar({ rato = r })
    if REVISA(res.pasos, r .. " min: no hay tanda: " .. tostring(res.porque)) then
      print(string.format("MEDIDA %d min: %d misiones, %d min, %d XP", r, res.n, res.seg / 60, res.xp))
      REVISA(res.seg <= r * 60, r .. " min: dura " .. math.floor(res.seg / 60))
      REVISA(ultima(res) == "turnin", r .. " min: lo último es " .. tostring(ultima(res)))
      REVISA(res.tanda.rato == r, "la ruta no guarda el rato")
      local entregas, n = {}, 0
      for _, s in ipairs(res.pasos) do for _, g in ipairs(s.goals or {}) do if g.t == "turnin" and not entregas[g.quest] then entregas[g.quest] = true n = n + 1 end end end
      REVISA(n == res.n, r .. " min: " .. res.n .. " misiones y " .. n .. " entregas")
      local llevas = 0
      for _ in pairs(res.misiones) do llevas = llevas + 1 end
      REVISA(llevas == res.n, "la lista de misiones trae las que se quitaron: " .. llevas .. " y " .. res.n)
      xps[r] = res.xp
    end
  end
end)

PASO("T2: más tiempo, más experiencia", function()
  local libre = armar(nil)
  print(string.format("MEDIDA sin límite: %d misiones, %d min, %d XP", libre.n or 0, (libre.seg or 0) / 60, libre.xp or 0))
  REVISA(libre.pasos and libre.tanda.rato == nil, "sin límite no arma la de siempre")
  REVISA((xps[30] or 0) <= (xps[60] or 0) and (xps[60] or 0) <= (xps[120] or 0), "con más tiempo da menos: " .. tostring(xps[30]) .. ", " .. tostring(xps[60]) .. ", " .. tostring(xps[120]))
end)

PASO("T3: si no cabe ni una, lo dice", function()
  local res = armar({ rato = 1 })
  REVISA(not res.pasos and tostring(res.porque):find("no alcanzo", 1, true), "con 1 min: " .. tostring(res.pasos and res.seg or res.porque))
end)

PASO("T4: la posada, solo si queda a 4 minutos o menos", function()
  posadaEn = 241
  local lejos = armar({ rato = 60 })
  REVISA(lejos.pasos and ultima(lejos) == "turnin" and not lejos.tanda.posada, "a más de 4 minutos te manda a la posada")
  posadaEn = 60
  local cerca = armar({ rato = 60 })
  local tipo, m = ultima(cerca)
  REVISA(tipo == "nota" and tostring(m.texto):find("Tabernera Prueba", 1, true) and cerca.tanda.posada, "con una a un minuto no acaba en ella: " .. tostring(tipo))
  REVISA(cerca.seg <= 3600, "con la posada se pasa del rato")
  REVISA(ultima(armar({ rato = 60, sigue = true })) == "turnin", "si después sigue algo del plan, no hace falta la posada")
end)

PASO("T10: la meta casi cumplida no corta tu rato", function()
  local meta = Td.Meta
  local libre
  Td.Meta = function() local m = meta() if m then m.falta = 8000 end return m end
  for _, r in ipairs({ 60, 120 }) do
    local res = armar({ rato = r })
    print(string.format("MEDIDA %d min con 8,000 XP por juntar: %d misiones, %d min, %d XP", r, res.n or 0, (res.seg or 0) / 60, res.xp or 0))
    REVISA((res.xp or 0) >= (xps[r] or 0) * 0.95, r .. " min: da " .. tostring(res.xp) .. " y con la meta lejos daba " .. tostring(xps[r]))
    REVISA((res.seg or 0) <= r * 60, r .. " min: se pasa")
  end
  libre = armar(nil)
  REVISA(libre.pasos and libre.xp < (xps[120] or 0), "sin límite ya no se detiene en tu meta: " .. tostring(libre.xp))
  Td.Meta = meta
end)

local ui
local function linea() return ui.linea:IsShown() and tostring(ui.linea.Texto:GetText()) or "" end
PASO("T5: Mis misiones recuerda tu rato", function()
  posadaEn = nil
  T.Poner({ { 691, false }, { 642, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  Pt.Pedir() T.Cuadros(listo, 120, 30)
  N.Emitir("SHOW_OPTIONS", "rutas")
  T.Cuadros(function() ui = Ru.PaginaUI return ui and ui.linea and ui.linea.Rato and ui.linea:IsShown() and ui.linea.Rato:IsShown() end, 10, 30)
  local b = ui.linea.Rato
  if not REVISA(b and b:IsShown(), "no hay con qué decir cuánto tiempo tienes") then return end
  local op
  local menu = K.Menu
  K.Menu = function(d, o, v, fn) op = { o = o, v = v, fn = fn } return true end
  b:Click("LeftButton")
  K.Menu = menu
  if not REVISA(op and #op.o == 4 and op.v == 0, "el botón no abre los ratos") then return end
  op.fn(30)
  T.Cuadros(function() return Td.Hecha() ~= nil and linea():find("XP", 1, true) end, 120, 30)
  print("   " .. linea() .. " [" .. tostring(b.Texto:GetText()) .. "]")
  REVISA(Td.Rato() == 30 and tostring(b.Texto:GetText()) == "30 min", "no recuerda el rato: " .. tostring(b.Texto:GetText()))
  REVISA(Td.Hecha() and Td.Hecha().pasos and Td.Hecha().seg <= 1800, "la línea no trae la de 30 min")
  REVISA(ui.linea.Texto:GetRight() <= b:GetLeft() + 1 and b:GetRight() <= ui.linea.Boton:GetLeft() + 1, "los botones se enciman")
  op.fn(0)
  REVISA(Td.Rato() == nil, "«Sin límite» no lo quita")
end)

PASO("T11: con algo listo, también", function()
  T.Poner({ { 691, true }, { 642, false }, { 651, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  Pt.Pedir() T.Cuadros(listo, 120, 30)
  N.Emitir("SHOW_OPTIONS", "rutas")
  T.Cuadros(function() return ui.barra:IsShown() and ui.linea:IsShown() and Td.Hecha() ~= nil and linea():find("XP", 1, true) end, 60, 30)
  T.Cuadros(nil, 2, 30)
  print("   " .. linea() .. " [" .. tostring(ui.linea.Boton.Texto:GetText()) .. "]")
  REVISA(ui.barra:IsShown(), "con una lista ya no ofrece entregarla")
  REVISA(ui.linea:IsShown() and ui.linea.Rato:IsShown(), "con una lista para entregar no hay dónde decir cuánto tiempo tienes")
  REVISA(ui.linea.Boton:IsShown() and tostring(ui.linea.Boton.Texto:GetText()) == "Empezar la tanda", "ni cómo empezar la tanda")
  REVISA(not linea():find("Ninguna misión lista", 1, true), "dice que no hay ninguna lista y sí hay")
  REVISA((ui.linea:GetTop() or 0) <= (ui.barra:GetBottom() or 0) + 1, "la línea tapa la tarjeta de entregar")
end)

local TM = In.Tiempo
local rec, mz = TM.Recoleccion, TM.Mazmorra
PASO("T6: el plan de Inicio es la misma tanda", function()
  local o = N.Ventana and N.Ventana.Marco and N.Ventana.Marco()
  if o then o:Hide() end -- (Mis misiones, a la vista, pide la suya)
  T.Ir(1417, 0.506, 0.450)
  TM.Recoleccion = function() return nil end
  TM.Mazmorra = function() return nil end
  T.Poner({ { 691, false }, { 642, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  local armo, arm = 0, Td.Armar
  Td.Armar = function(...) armo = armo + 1 return arm(...) end
  local plan = TM.Armar(60)
  REVISA(armo == 0, "armar el plan piensa la tanda en el clic")
  Td.Armar = arm
  REVISA(#plan.pasos == 1 and plan.pasos[1].tipo == "tanda" and plan.pasos[1].min == 60, "el plan de 1 h no es la tanda: " .. tostring(plan.pasos[1] and plan.pasos[1].tipo) .. " " .. #plan.pasos)
  Pt.Pedir() T.Cuadros(listo, 120, 30)
  TM.Pensar(plan)
  T.Cuadros(function() return Td.Hecha(60) ~= nil end, 120, 30)
  local _, txt = TM.Textos(plan.pasos[1])
  print("   Inicio: " .. tostring(txt))
  REVISA(Td.Hecha(60) and txt == Td.Estado(60).corto, "Inicio y la tanda no dicen lo mismo: " .. tostring(txt))
  REVISA(TM.Empezar(plan), "no empezó")
  T.Cuadros(function() return H._.ruta() ~= nil end, 60, 30)
  local r = H._.ruta()
  REVISA(r and r.tanda and r.tanda.rato == 60, "«Empezar» de Inicio no abrió la tanda de una hora")
  REVISA(TM.Actual() ~= nil, "el plan no quedó en marcha")
end)

PASO("T7: al acabarla, un solo aviso con lo que sigue", function()
  local h = TM.Actual()
  if not REVISA(h and h.pasos[h.i].tipo == "tanda", "sin plan que seguir") then return end
  h.pasos[#h.pasos + 1] = { tipo = "recoger", min = 10 }
  avisos = {}
  H.Terminar(false, true)
  RUN_TIMERS(3)
  REVISA(#avisos == 1, "salieron " .. #avisos .. " avisos")
  REVISA(avisos[1] and tostring(avisos[1].texto):find("Sigue en tu plan: Recoge misiones nuevas", 1, true), "no dice lo que sigue: " .. tostring(avisos[1] and avisos[1].texto))
  REVISA(TM.Actual() and TM.Actual().i == 2, "el plan no avanzó")
  TM.Dejar()
end)

PASO("T8: «Una hora de caza» es la tanda de una hora", function()
  T.Cuadros(nil, 2, 30)
  REVISA(AlfaRuta.UnaHora() == "tanda", "arma otra cosa")
  T.Cuadros(function() return H._.ruta() ~= nil end, 120, 30)
  REVISA(H._.ruta() and H._.ruta().tanda and H._.ruta().tanda.rato == 60, "no abrió la de una hora")
  -- y con la posada en la ruta, descansar ahí la termina
  H.Terminar(true)
end)

PASO("T9: descansar en la posada marca la última parada", function()
  posadaEn = 30
  Td.Olvidar()
  Pt.Pedir() T.Cuadros(listo, 120, 30)
  Td.Empezar(30)
  T.Cuadros(function() return H._.ruta() ~= nil end, 120, 30)
  local r, a = H._.ruta(), H._.laMia()
  if not REVISA(r and r.tanda.posada and a, "la de 30 min no acaba en la posada") then return end
  local dormir = IsResting
  IsResting = function() return true end
  FIRE_EVENT("PLAYER_UPDATE_RESTING") RUN_TIMERS(2)
  REVISA(H._.ruta() ~= nil, "pasar por una posada a media tanda la dio por acabada")
  for i = 1, #a.pasos - 1 do for j in ipairs(a.pasos[i].objetivos) do Ru.Guia.MarcarMeta(i, j, true) end end
  RUN_TIMERS(2)
  FIRE_EVENT("PLAYER_UPDATE_RESTING") RUN_TIMERS(4)
  REVISA(H._.ruta() == nil, "llegaste a descansar y la tanda sigue abierta")
  IsResting = dormir
  H.Terminar(true)
end)
TM.Recoleccion, TM.Mazmorra, K.Aviso, Cb.Find = rec, mz, av, buscar
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
