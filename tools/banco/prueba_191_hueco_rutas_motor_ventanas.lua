-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos de cobertura): ventanas de Rutas que ninguna escena abría.
--   * «Ver las historias» (la tarjeta de Hoy): cada historia con su avance, y «Llévame» pone la flecha en la que sigue
--   * «La fiesta de hoy»: las misiones de la fiesta a tu nivel, y «Guíame» pone la flecha
--   * abandonar las marcadas: pregunta, y solo salen del registro las que marcaste
PRUEBA_AREA("1.9.1 huecos: ventanas de Rutas")
dofile("tools/banco/ruta170.lua")
local T = R170
local QL = C_QuestLog
-- el juego: abandona la elegida
local elegida
QL.SetSelectedQuest = function(q) elegida = q end
QL.SetAbandonQuest = function() end
QL.CanAbandonQuest = function() return true end
QL.AbandonQuest = function() T.log[elegida] = nil FIRE_EVENT("QUEST_REMOVED", elegida) FIRE_EVENT("QUEST_LOG_UPDATE") end
local N = T.Entrar()
local K, Ru = N.Kit, T.Ru
T.Correr()

local avisos, dialogo = {}, nil
local avisoReal, dialogoReal = K.Aviso, K.Dialogo
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
K.Dialogo = function(o) dialogo = o return dialogoReal(o) end
local function dentro(f, raiz) while f do if f == raiz then return true end f = f:GetParent() end return false end
local function botones(texto, raiz)
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and type(t) == "table" and t.GetText and t:GetText() == texto and f:IsVisible() and dentro(f, raiz) then
      out[#out + 1] = f
    end
  end
  return out
end
local function clic(b, que)
  if not REVISA(b, "no está a la vista «" .. que .. "»") then return false end
  FIRE(b, "OnClick", "LeftButton")
  T.Correr()
  return true
end
local function destino() return N.Viaje.DestinoActual() end

PASO("«Ver las historias»: cada una con su avance; «Llévame» va a la que sigue", function()
  local linea
  for _, l in ipairs(AlfaDatos.LineasHistoria()) do if #l.misiones >= 3 then linea = l break end end
  if not REVISA(linea, "no hay historias en los datos (el caso no vale)") then return end
  local a, b = linea.misiones[1], linea.misiones[2]
  T.TITULOS[b] = "La segunda del cuento"
  T.hechas[a] = true
  Ru.Historias.Olvidar()
  N.Viaje.Soltar()
  local hoy = AlfaRuta.HistoriaTarjeta()
  if not REVISA(hoy and hoy.titulo and hoy.secundaria, "Hoy no enseña la historia que llevas") then return end
  hoy.secundaria.alClic()
  T.Correr()
  local v = rawget(_G, "AlfaHistoriasForever")
  if not REVISA(v and v:IsShown(), "«Ver las historias» no abrió su ventana") then return end
  REVISA(T.Dice(v, "1 de " .. #linea.misiones), "la historia no dice 1 de " .. #linea.misiones)
  REVISA(T.Dice(v, "La segunda del cuento"), "no dice cuál sigue")
  clic(botones("Llévame", v)[1], "Llévame")
  local d = destino()
  print("PRUEBA: historia " .. tostring(linea.id) .. " -> " .. tostring(d and d.label))
  REVISA(d and tostring(d.label):find("La segunda del cuento", 1, true), "«Llévame» no puso la flecha en la que sigue: " .. tostring(d and d.label))
  -- terminada: lo dice y ya no ofrece llevarte
  for _, q in ipairs(linea.misiones) do T.hechas[q] = true end
  Ru.Historias.Abrir()
  REVISA(T.Dice(v, "¡Terminada!"), "la historia completa no dice «¡Terminada!»")
  REVISA(#botones("Llévame", v) == 0, "una historia terminada ofrece «Llévame»")
  v:Cerrar()
end)

PASO("la fiesta de hoy: sus misiones a tu nivel y «Guíame»", function()
  Ru.Fiesta.Hoy = function() return { { id = 141, nombre = "Festival de Invierno" } } end
  local r
  Ru.Fiesta.Olvidar()
  N.Viaje.Soltar()
  local hoy = Ru.Fiesta.Tarjeta()
  if not REVISA(hoy and hoy.titulo == "Festival de Invierno", "Hoy no enseña la fiesta") then return end
  hoy.secundaria.alClic()
  T.Correr()
  local v = rawget(_G, "AlfaFiestaHoy")
  if not REVISA(v and v:IsShown(), "no abrió la ventana de la fiesta") then return end
  r = Ru.Fiesta.DeHoy()
  if not REVISA(r and #r.misiones > 0, "la fiesta no trae misiones (el caso no vale)") then return end
  REVISA(T.Dice(v, "Festival de Invierno"), "la ventana no dice qué fiesta es")
  local con = 0
  for _, x in ipairs(r.misiones) do
    REVISA(T.Dice(v, x.titulo), "falta la misión " .. x.titulo)
    if x.lugar or x.enRegistro then con = con + 1 end
  end
  print("PRUEBA: fiesta: " .. #r.misiones .. " misiones, " .. #r.comerciantes .. " comerciantes, con lugar " .. con)
  local g = botones("Guíame", v)
  REVISA(#g == con + #r.comerciantes, "«Guíame» sale " .. #g .. " veces y hay " .. con + #r.comerciantes .. " con lugar")
  if clic(g[1], "Guíame") then REVISA(destino(), "«Guíame» no puso la flecha") end
  -- sin fiesta, lo dice
  Ru.Fiesta.Hoy = function() return {} end
  Ru.Fiesta.Abrir()
  REVISA(T.Dice(v, "Hoy no hay fiesta"), "sin fiesta la ventana no lo dice")
  REVISA(#botones("Guíame", v) == 0, "sin fiesta sigue ofreciendo «Guíame»")
  v:Cerrar()
end)

PASO("abandonar las marcadas: pregunta, y solo salen esas", function()
  local Cr = Ru.Cerrar
  Cr.Revisar(function() end)
  T.Correr()
  Cr.MarcarAbandonar(204, true)
  Cr.MarcarAbandonar(303, true)
  dialogo = nil
  REVISA(Cr.AbandonarMarcadas(), "no preguntó nada")
  if not REVISA(dialogo, "abandonó sin preguntar") then return end
  REVISA(dialogo.titulo == "¿Abandonar 2 misiones?", "pregunta mal: " .. tostring(dialogo.titulo))
  REVISA(dialogo.texto:find("Malas hierbas", 1, true) and dialogo.texto:find("Los enanos oscuros", 1, true), "no dice cuáles")
  REVISA(T.log[204] ~= nil and T.log[303] ~= nil, "las soltó antes de que aceptaras")
  local antes = #T.Vivas()
  dialogo.alAceptar()
  T.Correr()
  REVISA(T.log[204] == nil and T.log[303] == nil and #T.Vivas() == antes - 2, "no soltó justo las dos marcadas: quedan " .. #T.Vivas() .. " de " .. antes)
  local dijo
  for _, a in ipairs(avisos) do if a.titulo == "Abandonaste 2 misiones" then dijo = true end end
  REVISA(dijo, "no dijo que abandonaste 2 misiones")
  REVISA(not Ru.Personaje().marcas[204], "la marca de abandonar se quedó guardada")
end)
PRUEBA_FIN()
