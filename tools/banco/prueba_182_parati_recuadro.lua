-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 6): «Para ti» donde ya miras.
--
-- «Para ti» no se abrió ni una vez en 7 días; Mis misiones se abrió 88 veces. Ahora, cuando la guía no tiene un
-- paso cerca (no hay paso vivo, ya terminó o el viaje pasa de 10 min), la UNA línea de sugerencia del recuadro
-- dice la mejor opción de «Para ti» con su «Ir» (el mismo de la pestaña), y Mis misiones lleva arriba las tres
-- primeras. Es la misma lista (Pt.Lista): ninguna cuenta nueva. Con el código de antes no hay nada de eso: falla.
--   P1  sin paso cerca, el recuadro dice «Para ti: <la mejor> · niveles · minutos» con «Ir»
--   P2  la línea sale de la misma lista que la pestaña (la primera de «Subir de nivel»), y «Ir» es el de la pestaña
--   P3  con la guía cerca (o en pelea) no sale; una sola sugerencia, nunca dos; la X la calla
--   P4  Mis misiones lleva arriba las tres primeras de la misma lista, con «Ver todo»
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 para ti en el recuadro")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt = Ru.ParaTi
local Rs = Ru.Rastreador
local K = N.Kit

local function listo() return Pt and Pt.Estado() == "listo" end
-- Tu guía tiene un paso vivo; el viaje a él lo dice la flecha (ComoLaFlecha: yardas, segundos).
local cf = Rs.ComoLaFlecha
local viaje = 60
Rs.ComoLaFlecha = function() return 100, viaje end

-- (1.8.2, al integrar: el recuadro NO arma «Para ti» al entrar: carga el botín, los objetos y los consejos de mazmorra y
-- subía la entrada de 56 a 113 MB. Espera Rs.PARATI_ESPERA s; aquí, que ya pasaron)
PASO("P0: al entrar, el recuadro no arma «Para ti» todavía", function()
  Pt.Olvidar()
  Rs._paraTiDesde, Rs._paraTiPedida = nil, -1e9
  local pidio = Pt.Pedir
  local n = 0
  Pt.Pedir = function(...) n = n + 1 return pidio(...) end
  Rs.AvisoParaTi({}, nil)
  REVISA(n == 0, "al entrar el recuadro armó «Para ti» (" .. n .. ")")
  Pt.Pedir = pidio
  Pt.Olvidar()
end)
Rs.PARATI_ESPERA = 0

PASO("P1: sin paso cerca, el recuadro dice lo mejor de «Para ti», con «Ir»", function()
  REVISA(type(Pt.Mejores) == "function" and type(Rs.AvisoParaTi) == "function", "no existe Pt.Mejores / Rs.AvisoParaTi")
  if type(Rs.AvisoParaTi) ~= "function" then return end
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  -- con el paso a 1 min la guía va bien: nada que sugerir
  local cerca = Rs.AvisoDeAhora()
  REVISA(not (cerca and tostring(cerca.titulo):find("^Para ti: ")), "estorba con el paso a 1 min: " .. tostring(cerca and cerca.titulo))
  viaje = 1200 -- el paso está a 20 min
  REVISA(listo(), "la cuenta de «Para ti» no terminó: " .. tostring(Pt.Estado()))
  local d = Rs.AvisoDeAhora()
  if not REVISA(d and d.titulo, "el recuadro no trae sugerencia sin paso cerca") then return end
  print("   " .. tostring(d.titulo))
  REVISA(tostring(d.titulo):find("^Para ti: "), "no empieza con «Para ti: »: " .. tostring(d.titulo))
  REVISA(d.uno and d.uno[1] == "Ir" and type(d.uno[2]) == "function", "no trae su «Ir»")
  REVISA(not d.texto and not d.ahora, "no es una línea (lleva texto o va arriba como pregunta)")
  REVISA(type(d.cerrar) == "function", "no se puede cerrar con la X")
end)

PASO("P2: es la misma lista de la pestaña, y «Ir» es el mismo", function()
  if type(Pt.Mejores) ~= "function" then return REVISA(false, "falta Pt.Mejores") end
  local mejor = Pt.Mejores(1)[1]
  local primera = (Pt.Lista("nivel") or {})[1]
  REVISA(mejor and primera and mejor.clave == primera.clave, "la mejor no es la primera de «Subir de nivel»")
  local d = Rs.AvisoDeAhora()
  REVISA(d and tostring(d.titulo):find(Pt.Titulo(mejor), 1, true), "la línea no dice la misma que la pestaña: " .. tostring(d and d.titulo))
  -- «Ir» cambia el seguimiento igual que el de la pestaña (Pt.Ir)
  local fue, ir = nil, Pt.Ir
  Pt.Ir = function(f) fue = f return true end
  d.uno[2]()
  Pt.Ir = ir
  REVISA(fue and fue.clave == mejor.clave, "«Ir» del recuadro no va a la misma que dice la línea")
  -- la cuenta es la misma: nada se recalculó para el recuadro
  local m = Pt.Medidas()
  REVISA(m.calculos <= 2, "se calculó «Para ti» de más: " .. tostring(m.calculos))
end)

PASO("P3: con la guía cerca o en pelea, no estorba; una sola sugerencia; la X la calla", function()
  -- ¿sin paso cerca? (la tabla de verdad)
  local gt = Ru.GuiaTerminada
  Rs.ComoLaFlecha = function() return "x", 60 end
  Ru.GuiaTerminada = function() return false end
  REVISA(Rs.SinPasoCerca({}, 1) == false, "con el paso a 1 min dice que no hay paso cerca")
  Rs.ComoLaFlecha = function() return "x", 900 end
  REVISA(Rs.SinPasoCerca({}, 1) == true, "con el paso a 15 min dice que sí hay uno cerca")
  Rs.ComoLaFlecha = function() return "x", 60 end
  Ru.GuiaTerminada = function() return true end
  REVISA(Rs.SinPasoCerca({}, 1) == true, "con la guía terminada dice que sí hay paso cerca")
  REVISA(Rs.SinPasoCerca(nil, nil) == true, "sin paso vivo dice que sí hay paso cerca")
  Rs.ComoLaFlecha, Ru.GuiaTerminada = function() return 100, viaje end, gt
  -- en pelea: nada
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(Rs.AvisoParaTi(nil, nil) == nil, "sale en pelea")
  InCombatLockdown = pelea
  -- la X la calla en la sesión (y la siguiente queda libre)
  local d = Rs.AvisoDeAhora()
  if REVISA(d and d.cerrar, "no hay sugerencia que cerrar") then
    d.cerrar()
    local otra = Rs.AvisoDeAhora()
    REVISA(not (otra and tostring(otra.titulo):find("^Para ti: ") and otra.titulo == d.titulo), "después de la X sale la misma")
  end
  if Rs.OlvidarCerradas then Rs.OlvidarCerradas() end
end)

PASO("P4: Mis misiones lleva arriba las tres primeras de la misma lista", function()
  N.Emitir("SHOW_OPTIONS", Ru.ID or "misiones")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  local ui = Ru.PaginaUI
  if not REVISA(ui and ui.paraTi and ui.secParaTi, "Mis misiones no trae la sección «Para ti»") then return end
  local mejores = Pt.Mejores(3)
  local n = 0
  for i = 1, #mejores do
    local t = ui.paraTi.pool[i]
    if REVISA(t and t:IsShown(), "falta el renglón " .. i) then
      n = n + 1
      REVISA(tostring(t.Titulo:GetText()) == Pt.Titulo(mejores[i]), "el renglón " .. i .. " no es el " .. i .. " de la lista: " .. tostring(t.Titulo:GetText()))
    end
  end
  REVISA(n >= 1 and #mejores <= 3, "no hay renglones de «Para ti» o hay más de tres")
  REVISA(ui.secParaTi:IsShown(), "la sección no se ve")
  -- «Ir» de ahí es el de la pestaña
  local fue, ir = nil, Pt.Ir
  Pt.Ir = function(f) fue = f return true end
  local t = ui.paraTi.pool[1]
  if t then FIRE(t, "OnClick", "LeftButton") end
  Pt.Ir = ir
  REVISA(fue and fue.clave == mejores[1].clave, "el clic no va a la primera de «Para ti»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
