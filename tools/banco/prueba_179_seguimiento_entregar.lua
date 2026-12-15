-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejoras 30, 31 y 37): lo que sigue al entregar, y elegir misión sin abrir la ventana.
--
-- 30. Al entregar la que seguías, sin historia que siga, Alfa volvía a tu guía y tú abrías Mis misiones (76 veces) para
--     elegir otra. Ahora sugiere la más cercana («La más cercana: X (a 2 min)» con «Seguirla»): una línea del recuadro
--     si está abierto; si no, un aviso corto. Nada se toma solo, nunca en la pelea.
-- 31. «Tus misiones ›» en el clic derecho de la flecha y en el menú del recuadro: las 5 más cerca (las listas primero,
--     la que sigues marcada) y «Ver todas». Nada en la pelea.
-- 37. «La historia sigue» se tomó 0 veces en 4 días: solo era una línea del recuadro por 120 s. Con el recuadro cerrado
--     va en un aviso que se va al tomarla; dura hasta que cambias de zona o 10 min. Se cuentan ofrecidas y tomadas.
PRUEBA_AREA("1.7.9 lo que sigue al entregar")
local candado = false
local lock = InCombatLockdown
InCombatLockdown = function() return candado or (lock and lock()) or false end
dofile("tools/banco/ruta170.lua")
local T = R170
AlfaDB = { settings = { ui = { shown = false } } } -- el recuadro cerrado, como lo juega Toxic
local N = T.Entrar()
local K = N.Kit
local Ru = T.Ru
local Rs, Se, Fl = Ru.Rastreador, Ru.Seguida, Ru.Flecha

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  local r = avisoAntes(o)
  if type(o) == "table" then avisos[#avisos + 1] = { o = o, r = r } end
  return r
end
local function avisoCon(prefijo)
  for i = #avisos, 1, -1 do
    local o = avisos[i].o
    if type(o.titulo) == "string" and o.titulo:sub(1, #prefijo) == prefijo then return o, avisos[i].r end
  end
  return nil
end
local function accion(o, texto)
  for _, a in ipairs(o and (o.acciones or (o.accion and { o.accion })) or {}) do if a.texto == texto then return a end end
  return nil
end
local function usado(clave)
  local p = N.Uso and N.Uso.Pagina and N.Uso.Pagina("recuadro")
  local b = p and p.b and p.b[clave]
  return b and b.n or 0
end
local function cerrado() return N.Ajuste("ui.shown") == false and not Rs.Visible() end
local function entregar(q, siguientes)
  CON(Ru.Cadenas, { Siguientes = function(x) if x == q then return siguientes or {} end return {} end }, function()
    T.Terminar(q) RUN_TIMERS(2)
    T.Entregar(q) RUN_TIMERS(3)
  end)
end

---------------------------------------------------------------------------
PASO("30. Entregas la que seguías, sin historia: te sugiere la más cercana (recuadro cerrado: un aviso)", function()
  AlfaRuta.LlevameMision(204) RUN_TIMERS(3)
  REVISA(Se.Actual() == 204, "la escena no pudo seguir la misión")
  local antes = #avisos
  entregar(204)
  local c = Se.Cercana and Se.Cercana()
  REVISA(c ~= nil, "al entregarla no sugirió la más cercana")
  if not c then return end
  REVISA(c.qid ~= 204 and T.log[c.qid] ~= nil, "sugirió una que no está en tu registro: " .. tostring(c.qid))
  local o = avisoCon("La más cercana")
  REVISA(o ~= nil and #avisos > antes, "con el recuadro cerrado no salió el aviso de la más cercana")
  REVISA(o and tostring(o.titulo):find("min", 1, true), "el aviso no dice a cuánto queda: " .. tostring(o and o.titulo))
  REVISA(N.Letras == nil or N.Letras(o and o.titulo or "") <= 200, "el texto pasa de 200 letras")
  REVISA(Se.Actual() == nil, "Alfa tomó la misión sola (solo se sugiere)")
  REVISA(usado("cercanaOfrecida") >= 1, "no se contó como ofrecida")
  local a = accion(o, "Seguirla")
  REVISA(a, "el aviso no trae «Seguirla»")
  if a then a.alClic() RUN_TIMERS(3) end
  REVISA(Se.Actual() == c.qid, "«Seguirla» no la siguió: " .. tostring(Se.Actual()))
  REVISA(cerrado(), "«Seguirla» abrió el recuadro que cerraste")
  REVISA(usado("cercanaTomada") >= 1, "no se contó como tomada")
end)

PASO("30. Con el recuadro abierto, es una línea del recuadro; en la pelea no se ofrece", function()
  local q = Se.Actual()
  Rs.Mostrar() RUN_TIMERS(2)
  entregar(q)
  Rs.Pintar() RUN_TIMERS(1)
  REVISA(Se.Cercana() ~= nil and T.Dice(T.Recuadro(), "La más cercana"), "el recuadro no dice cuál queda más cerca")
  -- en la pelea: nada
  local c = Se.Cercana()
  AlfaRuta.LlevameMision(c.qid) RUN_TIMERS(3)
  candado = true
  entregar(c.qid)
  REVISA(Se.Cercana() == nil, "en plena pelea sugirió la más cercana")
  candado = false
  RUN_TIMERS(2)
  Rs.Ocultar() RUN_TIMERS(2)
end)

---------------------------------------------------------------------------
PASO("37. La historia sigue, con el recuadro cerrado: un aviso que dura más de 2 min y se va al tomarla", function()
  T.Tomar(204) RUN_TIMERS(2)
  T.log[187] = nil T.hechas[187] = nil
  AlfaRuta.LlevameMision(204) RUN_TIMERS(3)
  REVISA(Se.Actual() == 204, "la escena no pudo seguir la misión")
  local ofrecidas = usado("cadenaOfrecida")
  entregar(204, { 187 })
  local o, r = avisoCon("La historia sigue")
  REVISA(o ~= nil, "con el recuadro cerrado, la historia que sigue no se dijo en ningún lado")
  REVISA(usado("cadenaOfrecida") == ofrecidas + 1, "no se contó como ofrecida")
  TIEMPO(200)
  REVISA(Se.Cadena and Se.Cadena() ~= nil, "a los 200 s ya no se ofrecía (debe durar hasta cambiar de zona o 10 min)")
  T.Tomar(187) RUN_TIMERS(3)
  REVISA(Se.Actual() == 187, "la tomaste y la flecha no la sigue")
  REVISA(usado("cadenaTomada") >= 1, "no se contó como tomada")
  REVISA(not (type(r) == "table" and r.IsShown and r:IsShown() and r.turno == (o and o.turno)), "tomada, el aviso sigue a la vista")
  REVISA(Se.Cadena() == nil and cerrado(), "tomada, sigue ofrecida o se abrió el recuadro")
end)

PASO("37. Cambiar de zona la suelta", function()
  T.Tomar(204) RUN_TIMERS(2)
  T.log[187] = nil T.hechas[187] = nil
  Se.Dejar() RUN_TIMERS(2)
  AlfaRuta.LlevameMision(204) RUN_TIMERS(3)
  entregar(204, { 187 })
  REVISA(Se.Cadena() ~= nil, "no se ofreció")
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(1)
  REVISA(Se.Cadena() == nil, "cambiaste de zona y la historia se sigue ofreciendo")
end)

---------------------------------------------------------------------------
local function opcion(ops, prefijo)
  for _, o in ipairs(ops or {}) do
    if type(o.texto) == "string" and o.texto:sub(1, #prefijo) == prefijo then return o end
  end
  return nil
end
PASO("31. «Tus misiones ›» en la flecha: las 5 más cerca, la que sigues marcada y «Ver todas»", function()
  T.Tomar(204) RUN_TIMERS(2)
  AlfaRuta.LlevameMision(303) RUN_TIMERS(3)
  local tm = opcion(Fl.Opciones(), "Tus misiones")
  REVISA(tm ~= nil, "el menú de la flecha no trae «Tus misiones ›»")
  if not tm then return end
  local sub, elegir
  CON(K, { Menu = function(_, o, _, f) sub, elegir = o, f end }, function() tm.valor() end)
  REVISA(sub ~= nil, "«Tus misiones ›» no abrió su lista")
  local n, marcada, todas = 0, false, false
  for _, o in ipairs(sub or {}) do
    if o.texto == "Ver todas" then todas = true
    elseif not o.separador then
      n = n + 1
      if o.icono == "ic-huella" and tostring(o.texto):find("enanos oscuros", 1, true) then marcada = true end
    end
  end
  print("PRUEBA: tus misiones: " .. n)
  REVISA(n >= 2 and n <= 5, "la lista no trae entre 2 y 5 misiones: " .. n)
  REVISA(marcada, "la que sigues no sale marcada")
  REVISA(todas, "falta «Ver todas»")
  -- elegir otra la sigue, sin abrir el recuadro
  local otra
  for _, o in ipairs(sub or {}) do if not o.separador and o.icono ~= "ic-huella" and o.texto ~= "Ver todas" then otra = o break end end
  if otra then elegir(otra.valor) RUN_TIMERS(3) end
  REVISA(otra and Se.Actual() ~= 303 and cerrado(), "elegir otra de la lista no la siguió (o abrió el recuadro)")
  REVISA(usado("misionMenu") >= 1, "no se contó la elección desde el menú")
end)

PASO("31. También en el menú del recuadro; en la pelea, en ninguno", function()
  Rs.Mostrar() RUN_TIMERS(2)
  local ops
  CON(K, { Menu = function(_, o) ops = o end }, function() Rs.Piezas().cab.Menu:Click() end)
  REVISA(opcion(ops, "Tus misiones"), "el menú del recuadro no trae «Tus misiones ›»")
  candado = true
  REVISA(opcion(Fl.Opciones(), "Tus misiones") == nil, "en plena pelea la flecha ofrece elegir misión")
  candado = false
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
