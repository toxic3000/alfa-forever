-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.7.0 (R6): los botones que flotaban, dentro del recuadro de la guía.
--
-- Toxic, 10/12: «todo eso integrarlo en el mismo recuadro, para que no esté flotando todo por todos lados».
-- El de apuntar, el objeto del paso, el que empieza una misión, la piedra y el raro van en la fila «Ahora». Son
-- botones seguros: en la pelea el juego no deja moverlos ni a ellos ni a nada de lo que cuelguen, así que aquí
-- se prueba lo que el jugador vería (dentro, sin tapar un texto, en orden) y lo que el juego bloquearía
-- (BLOQUEOS_BANCO), con la escala de verdad (BANCO_ESCALA), pegado al borde, con dos pantallas y peleando.
PRUEBA_AREA("1.7.0 acciones")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 }
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comodidades")
local G, P, Rs, Bt, AD = Ru.Guia, Ru.GuiaP, Ru.Rastreador, Co.Botones, AlfaDatos
local L = Ru.L
local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local B0 = bloqueos()

---------------------------------------------------------------------------
-- Un paso con criaturas junto a ti y, después, alguien con quien hablar
---------------------------------------------------------------------------
local c0, x0, y0 = N.MiPosicionMundo()
local PNJ = { [990011] = { c0, x0 + 60, y0 }, [990001] = { c0, x0 - 900, y0 } } -- los ogros, a 60 yd; quien la recibe, a 900
local MIS = { [990001] = { nivel = 36, min = 30, xp = 3000, inicio = { 990001 }, fin = { 990001 }, objetivos = { 1, 990011, 8 } } }
local NOMBRE = { [990011] = "Ogro Peñasco Quemado", [990001] = "Capitán Nials" }
local real = { Mision = AD.Mision, Mundo = AD.Mundo, Info = AD.Info, Nombre = AD.Nombre }
AD.Mision = function(q, ...) return MIS[q] or real.Mision(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0 } } end return real.Mundo(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 35, 35 } } end return real.Info(r, ...) end
AD.Nombre = function(tipo, id, ...) if tipo == "pnj" and NOMBRE[id] then return NOMBRE[id] end return real.Nombre(tipo, id, ...) end
T.TITULOS[990001] = "Los ogros del peñasco"
T.metas[990001] = { { "Ogro Peñasco Quemado", 3, 8, "monster" } }
G.Registrar({ id = "zz/acc/1", esquema = 1, niveles = { 30, 40 }, zona = 1417, titulo = "Guía de prueba",
  pasos = "Z1417 36\nV16\nH990001\nE990001@990001\n" })
T.Tomar(990001, false)
G.Abrir("zz/acc/1")
P.OlvidarCompletas() P.Pedir(true)
Rs.Mostrar()

local F = T.Recuadro()
local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
local function boton(n) local b = rawget(_G, n) return b and b:IsShown() and b or nil end
local function vista(compacta) -- (la amplia pide los dos ajustes: Rastreador.lua, compacto())
  N.PonerAjuste("rutas.seguimientoCompleto", not compacta)
  N.PonerAjuste("ui.compact", compacta)
  RUN_TIMERS(1) pintar()
  REVISA(Rs.Compacto() == compacta, "la escena no cambió de vista")
end
local function vistos()
  local out = {}
  for _, n in ipairs(T.BOTONES) do if boton(n) then out[#out + 1] = n end end
  return out
end
local function caja(f) local l, b, w, h = RECT_PANTALLA(f) return l, b, l + w, b + h end
local function dentro(f, g, aire)
  local l, b, r, t = caja(f)
  local L_, B_, R_, T_ = caja(g)
  aire = aire or 0.6
  return l >= L_ - aire and b >= B_ - aire and r <= R_ + aire and t <= T_ + aire
end
local function seTocan(f, g)
  local l, b, r, t = caja(f)
  local L_, B_, R_, T_ = caja(g)
  return math.min(r, R_) - math.max(l, L_) > 0.6 and math.min(t, T_) - math.max(b, B_) > 0.6
end
-- Los botones a la vista: dentro del recuadro, sin encimarse entre ellos ni tapar un texto o un botón suyo
local function revisar(donde)
  local bien, l = true, vistos()
  for i, n in ipairs(l) do
    local b = _G[n]
    if not dentro(b, F) then bien = false NOTE("acciones", donde .. ": " .. n .. " se sale del recuadro") end
    for j = i + 1, #l do if seTocan(b, _G[l[j]]) then bien = false NOTE("acciones", donde .. ": " .. n .. " se encima con " .. l[j]) end end
    for _, x in ipairs(T.Textos(F)) do
      if seTocan(b, x.fs) then bien = false NOTE("acciones", donde .. ": " .. n .. " tapa «" .. x.t .. "»") end
    end
    local p = Rs.Piezas()
    if p.pasoMenu:IsVisible() and seTocan(b, p.pasoMenu) then bien = false NOTE("acciones", donde .. ": " .. n .. " tapa el menú del paso") end
    -- y a la altura de lo que dice la fila
    local baja = (select(4, caja(b)) - select(4, caja(p.ahora))) / ESCALA_EFECTIVA(F)
    if not (p.ahora:IsVisible() and baja >= 0 and baja <= 6) then
      bien = false NOTE("acciones", donde .. ": " .. n .. " no va a la altura de su fila (" .. tostring(baja) .. ")")
    end
  end
  return bien
end

PASO("todos a la vez, dentro y en orden", function()
  Bt.FuenteRaros("prueba", function() return { "Mazmorrero Grimm" } end)
  T.conPiedra = true
  local cuantos, ruta = N.Cliente.CuantosObjetos, N.Viaje.Tramos
  N.Cliente.CuantosObjetos = function(id) if id == 6948 then return 1 end return cuantos(id) end
  N.Viaje.Tramos = function() return { { kind = "hearth" } }, 1 end
  pintar()
  local l = vistos()
  REVISA(#l == 4, "no se ven los cuatro: " .. table.concat(l, ", "))
  REVISA(Bt.Dentro() and #(Rs.Botones() or {}) == 4, "no están en el recuadro")
  revisar("los cuatro")
  local x = {}
  for _, n in ipairs({ "AlfaTargetButton", "AlfaQuestItemButton", "AlfaHearthButton", "AlfaRareButton" }) do x[#x + 1] = (select(3, caja(_G[n]))) end
  REVISA(x[1] > x[2] and x[2] > x[3] and x[3] > x[4], "no van de derecha a izquierda en su orden")
  REVISA(_G.AlfaTargetButton:GetParent() == UIParent, "cuelga del recuadro: lo volvería protegido en la pelea")
  REVISA(not _G.AlfaTargetButton.Etiqueta:IsShown(), "dentro, la etiqueta suelta sigue saliendo a su lado")
  T.Foto("acciones-todos")
  N.Cliente.CuantosObjetos, N.Viaje.Tramos = cuantos, ruta
  Bt.FuenteRaros("prueba", nil)
  pintar()
  REVISA(#vistos() == 2, "se quedaron de más: " .. table.concat(vistos(), ", "))
  revisar("los dos")
end)

PASO("la fila dice qué hace cada uno, y nada brinca al pasar el ratón", function()
  local p = Rs.Piezas()
  local function dice() return p.accion:GetText() end
  REVISA(tostring(dice()):find("Empieza una misión", 1, true), "lo que no esperabas no va primero: " .. tostring(dice()))
  local alto = F:GetHeight()
  local b = _G.AlfaTargetButton
  FIRE(b, "OnEnter")
  REVISA(dice() == "Apuntar a Ogro Peñasco Quemado", "con el ratón en el de apuntar dice: " .. tostring(dice()))
  REVISA(F:GetHeight() == alto, "el recuadro cambió de alto al pasar el ratón")
  FIRE(b, "OnLeave")
  REVISA(tostring(dice()):find("Empieza una misión", 1, true), "al quitarlo no vuelve a lo de antes: " .. tostring(dice()))
  -- un nombre largo en dos renglones: el alto es el del más largo, y pasar de un botón a otro no lo cambia
  local nombre = N.Cliente.NombreObjeto
  N.Cliente.NombreObjeto = function(id, ...) if id == 4056 then return "Nota incinerada del explorador que se perdió en la cantera" end return nombre(id, ...) end
  pintar()
  local a1 = F:GetHeight()
  REVISA(a1 > alto, "el nombre largo no baja a otro renglón")
  revisar("con un nombre largo")
  FIRE(b, "OnEnter") Rs.Pintar()
  REVISA(F:GetHeight() == a1, "con el ratón en el de apuntar el recuadro brincó de " .. a1 .. " a " .. F:GetHeight())
  FIRE(b, "OnLeave")
  N.Cliente.NombreObjeto = nombre
  pintar()
  -- y dentro, arrastrarlo no lo saca
  local l = caja(b)
  FIRE(b, "OnDragStart", "LeftButton") FIRE(b, "OnDragStop")
  pintar()
  REVISA(caja(b) == l, "arrastrar un botón acoplado lo movió")
end)

PASO("el de apuntar, solo donde sirve", function()
  REVISA(boton("AlfaTargetButton"), "junto a los ogros no sale")
  T.Ir(1453, 0.5, 0.7) -- Ventormenta
  TIEMPO(3) pintar()
  REVISA(not boton("AlfaTargetButton"), "al otro lado del mapa sigue ahí, estorbando")
  REVISA(tostring(_G.AlfaTargetButton:GetAttribute("macrotext")):find("Ogro Peñasco", 1, true), "su tecla dejó de apuntar")
  T.Ir(1417, 0.506, 0.450)
  TIEMPO(3) pintar()
  REVISA(boton("AlfaTargetButton"), "de vuelta con los ogros no vuelve")
end)

PASO("en cada ancho, cada escala y las dos vistas", function()
  local n = 0
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    for _, ancho in ipairs({ 300, 344, 440 }) do
      for _, escala in ipairs({ 0.7, 1, 1.5 }) do
        N.PonerAjuste("rutas.rastreadorAncho", ancho)
        N.PonerAjuste("rutas.rastreadorEscala", escala)
        RUN_TIMERS(1) pintar()
        for _, encima in ipairs({ false, true }) do
          Rs.Encima(encima) pintar()
          if revisar(("ancho %d, escala %s, %s%s"):format(ancho, escala, compacta and "compacta" or "amplia", encima and ", con el ratón" or "")) then n = n + 1 end
        end
        Rs.Encima(false)
      end
    end
  end
  print("PRUEBA: " .. n .. " de 36 combinaciones bien")
  REVISA(n == 36, "no en todas quedan en su sitio")
  N.PonerAjuste("rutas.rastreadorAncho", nil) N.PonerAjuste("rutas.rastreadorEscala", nil)
  vista(true)
end)

PASO("plegada, y sin guía", function()
  Rs.Plegar(true) pintar()
  REVISA(Rs.Botones() and revisar("plegada"), "plegada, los botones no van dentro")
  Rs.Plegar(false) pintar()
  local id = G.Actual().id
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  pintar()
  REVISA(boton("AlfaQuestItemButton") and Rs.Botones(), "sin guía, lo que empieza una misión no va en el recuadro")
  REVISA(Rs.Piezas().ahora:GetText():find("A LA MANO", 1, true), "sin guía la fila dice: " .. tostring(Rs.Piezas().ahora:GetText()))
  revisar("sin guía")
  G.Abrir(id) P.Pedir(true) pintar()
end)

---------------------------------------------------------------------------
-- La pelea: nada se toca, y nada se aparta
---------------------------------------------------------------------------
local candado = false
local lockdown = InCombatLockdown
InCombatLockdown = function() return candado or lockdown() end
local function pelear() FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true end
local function calmar() candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) end

PASO("en la pelea el juego no bloquea nada y los botones siguen en su fila", function()
  local b = _G.AlfaTargetButton
  local l0, b0 = caja(b)
  local t0 = select(4, caja(F))
  pelear()
  -- avanza la cuenta, se llenan las bolsas, pasas el ratón, cambias de zona…
  for i = 4, 7 do
    T.metas[990001][1][2] = i
    T.Diario()
    Rs.Encima(i % 2 == 0) pintar()
    REVISA(revisar("en la pelea, " .. i .. "/8"), "se descompuso en la pelea")
  end
  Rs.Encima(false)
  -- …cambias a la vista amplia (sus huellas van arriba de la fila)…
  CON(Ru.Foco, { Activo = function() return false end }, function() -- (el modo foco de Lya la deja compacta al pelear)
    vista(false)
    REVISA(revisar("en la pelea, al pasar a la vista amplia"), "la fila se movió y los botones no pueden")
    vista(true)
  end)
  -- …la guía cambia de nombre por uno de dos renglones…
  local largo = "Las Tierras Altas de Arathi, el peñasco de los ogros y lo que queda por hacer"
  -- (1.9.3: en una guía de nivel el nombre sale de su tramo corto: aquí, sin él, el de la guía)
  local Tr = Ru.Tramos or {}
  local ahora = Tr.Ahora
  Tr.Ahora = function() return nil end
  CON(G, { Titulo = function() return largo end }, function()
    pintar()
    REVISA(Rs.Piezas().cab.Titulo:GetText() == largo, "la escena no cambió el nombre")
    REVISA(revisar("en la pelea, con un nombre de dos renglones"), "la cabecera empujó la fila")
    -- (y al revés: empieza con dos renglones y en la pelea se queda en uno)
    calmar() pintar()
    revisar("con un nombre de dos renglones")
    l0, b0 = caja(b)
    t0 = select(4, caja(F))
    pelear()
  end)
  Tr.Ahora = ahora
  pintar()
  REVISA(revisar("en la pelea, de dos renglones a uno"), "la fila se subió y los botones no pueden")
  -- …la acabas y el paso cambia: lo siguiente es ir a entregarla, a 900 yd
  T.Terminar(990001) P.Pedir(true) pintar()
  revisar("en la pelea, con el paso ya cambiado")
  local l1, b1 = caja(b)
  REVISA(l0 == l1 and b0 == b1, "el botón se movió en plena pelea")
  REVISA(math.abs(select(4, caja(F)) - t0) < 0.6, "el recuadro se movió en plena pelea")
  -- y arrastrar el recuadro no los deja atrás: espera
  FIRE(Rs.Piezas().cab, "OnDragStart", "LeftButton")
  REVISA(Rs.Piezas().cab:GetScript("OnUpdate") == nil, "se pudo arrastrar en la pelea y los botones se quedan atrás")
  REVISA(bloqueos() == B0, "el juego bloquearía algo: " .. tostring((rawget(_G, "BLOQUEOS_BANCO") or {})[B0 + 1]))
  calmar() pintar()
  REVISA(not boton("AlfaTargetButton"), "al acabar sigue apuntando a los ogros, o a quien está a 900 yd")
  revisar("después de la pelea")
  REVISA(bloqueos() == B0, "al salir de la pelea el juego bloquearía algo")
  T.log[990001] = false T.metas[990001][1][2] = 3 T.Diario() P.Pedir(true) pintar()
end)

PASO("pegado al borde de abajo: en la pelea no se sube solo", function()
  -- (como el juego: un marco que no puede salirse de la pantalla se sube al crecer)
  local sujeto = true
  local sc, sh, cl = F.SetClampedToScreen, F.SetHeight, F.ClearAllPoints
  local base -- su ancla de verdad, mientras la pantalla lo tiene subido
  F.SetClampedToScreen = function(self, si) sujeto = si and true or false return sc(self, si) end
  F.ClearAllPoints = function(self) base = nil return cl(self) end
  F.SetHeight = function(self, h)
    sh(self, h)
    local p = self._points[1]
    if base then p[5] = base end
    if sujeto then
      base = base or p[5]
      local abajo = select(2, RECT_PANTALLA(self))
      if abajo < 0 then p[5] = p[5] - abajo end
    end
  end
  Ru.Rastreador.Mostrar()
  N.Datos("rutas").rastreador = { 500, 150 }
  F:ClearAllPoints() F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 500, 150)
  pintar()
  REVISA(select(2, caja(F)) >= -0.6, "se sale por abajo")
  revisar("pegado abajo")
  Rs.Encima(true) Rs.Pintar() -- (al momento: sin esperar al latido de cada segundo)
  revisar("pegado abajo, con el ratón (crece y se sube)")
  Rs.Encima(false) pintar()
  local b = _G.AlfaTargetButton
  local _, b0 = caja(b)
  pelear()
  Rs.Encima(true) pintar() -- crece: sin clavarlo, se subía y los botones se quedaban abajo
  revisar("pegado abajo, en la pelea")
  REVISA(select(2, caja(b)) == b0, "el botón se movió")
  Rs.Encima(false)
  calmar() pintar()
  REVISA(sujeto, "después de la pelea puede salirse de la pantalla")
  revisar("pegado abajo, después de la pelea")
  F.SetClampedToScreen, F.SetHeight, F.ClearAllPoints = nil, nil, nil
  N.Datos("rutas").rastreador = nil
  F:ClearAllPoints() F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -72, -220)
  pintar()
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
end)

PASO("mover el recuadro los lleva", function()
  local cab = Rs.Piezas().cab
  FIRE(cab, "OnDragStart", "LeftButton")
  REVISA(cab:GetScript("OnUpdate") ~= nil, "al arrastrar no los sigue")
  F:ClearAllPoints() F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700)
  FIRE(cab, "OnUpdate", 0.016)
  REVISA(revisar("mientras lo arrastras"), "los botones se quedan atrás al arrastrar")
  FIRE(cab, "OnDragStop")
  REVISA(cab:GetScript("OnUpdate") == nil, "al soltar sigue midiendo en cada cuadro")
  local g = N.Datos("rutas").rastreador
  REVISA(type(g) == "table" and g[1] == 300 and g[2] == 700, "no guardó su lugar: " .. tostring(g and g[1]) .. ", " .. tostring(g and g[2]))
  -- si la pelea empieza con el recuadro en la mano, se suelta ahí
  FIRE(cab, "OnDragStart", "LeftButton")
  pelear()
  REVISA(cab:GetScript("OnUpdate") == nil, "la pelea empezó y el recuadro sigue en la mano")
  calmar() pintar()
  revisar("soltado por la pelea")
end)

PASO("con dos pantallas (la del juego no empieza en el cero)", function()
  local puntos = UIParent._points
  UIParent._points = {}
  UIParent:SetPoint("TOPLEFT", nil, "TOPLEFT", 960, 0)
  UIParent:SetPoint("BOTTOMRIGHT", nil, "BOTTOMRIGHT", 0, 120)
  F:ClearAllPoints() F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -72, -220)
  pintar()
  REVISA(revisar("con dos pantallas"), "los botones se van a la otra pantalla")
  -- guarda su lugar contando desde su pantalla: al volver a entrar sale donde lo dejaste
  local l0, _, _, t0 = caja(F)
  FIRE(Rs.Piezas().cab, "OnDragStart", "LeftButton") FIRE(Rs.Piezas().cab, "OnDragStop")
  pelear() calmar() pintar() -- (al acabar la pelea vuelve a su lugar guardado)
  local l1, _, _, t1 = caja(F)
  REVISA(math.abs(l1 - l0) <= 1 and math.abs(t1 - t0) <= 1, ("salió corrido: %d, %d"):format(l1 - l0, t1 - t0))
  revisar("con dos pantallas, en su lugar guardado")
  UIParent._points = puntos
  N.Datos("rutas").rastreador = nil
  F:ClearAllPoints() F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -72, -220)
  pintar()
end)

-- 1.7.7 (R, B-1): antes este paso exigía el error. Toxic, 13/12: «si cierro el recuadro, el ítem ese de las misiones
-- se sigue quedando ahí». Cerrado el recuadro, los botones se guardan con él: nada suelto en la pantalla, y su tecla
-- sigue sirviendo (no se les borra lo que hacen). Quien los quiera sueltos apaga «Dentro del recuadro de tu guía».
PASO("sin el recuadro se guardan (su tecla sigue), y al volver entran", function()
  local b = _G.AlfaTargetButton
  Rs.Ocultar() RUN_TIMERS(2)
  REVISA(not F:IsShown() and not Bt.Dentro(), "cerrado el recuadro siguen dentro")
  REVISA(not b:IsShown(), "cerrado el recuadro, el de apuntar se queda suelto en la pantalla")
  REVISA(not _G.AlfaQuestItemButton:IsShown(), "cerrado el recuadro, el objeto que empieza una misión se queda suelto en la pantalla")
  REVISA(b:GetAttribute("type") == "macro" and tostring(b:GetAttribute("macrotext")):find("Ogro Peñasco", 1, true),
    "guardado, se le borró lo que hace: su tecla ya no apuntaría")
  REVISA(_G.AlfaQuestItemButton:GetAttribute("item") == "item:4056", "guardado, el del objeto perdió su objeto: su tecla ya no lo usaría")
  Rs.Mostrar() RUN_TIMERS(2) pintar()
  REVISA(Bt.Dentro() and b:IsShown() and revisar("de vuelta"), "al volver a abrirlo no entran")
  -- el ajuste: apagado, sueltos como siempre (con el recuadro abierto y cerrado)
  N.PonerAjuste("qol.buttonDock", false) RUN_TIMERS(2) pintar()
  REVISA(not Bt.Dentro() and Rs.Botones() == nil and b.Etiqueta:IsShown(), "con el ajuste apagado siguen dentro")
  Rs.Ocultar() RUN_TIMERS(2)
  REVISA(b:IsShown() and b:GetWidth() == 36 and b.Etiqueta:IsShown() and b.Etiqueta:GetText() == "Ogro Peñasco Quemado",
    "con el ajuste apagado y el recuadro cerrado, sueltos no son los de siempre")
  Rs.Mostrar() RUN_TIMERS(2) pintar()
  N.PonerAjuste("qol.buttonDock", true) RUN_TIMERS(2) pintar()
  REVISA(Bt.Dentro() and revisar("prendido otra vez"), "con el ajuste prendido no entran")
  -- «Ocultar en combate»: el recuadro se va y los botones se quedan donde los usas
  N.PonerAjuste("ui.combat", "hide")
  local l = caja(b)
  pelear() RUN_TIMERS(1)
  REVISA(not F:IsShown(), "en la pelea el recuadro no se oculta")
  REVISA(b:IsShown() and caja(b) == l, "en la pelea el botón se fue")
  calmar() pintar()
  REVISA(F:IsShown() and revisar("tras ocultarse en la pelea"), "al acabar no vuelven a su sitio")
  N.PonerAjuste("ui.combat", nil)
  REVISA(bloqueos() == B0, "el juego bloquearía algo: " .. tostring((rawget(_G, "BLOQUEOS_BANCO") or {})[B0 + 1]))
end)

PASO("quieto, no se vuelven a poner", function()
  pintar()
  local n, sp = 0, _G.AlfaTargetButton.SetPoint
  _G.AlfaTargetButton.SetPoint = function(self, ...) n = n + 1 return sp(self, ...) end
  for _ = 1, 20 do Rs.Pintar() RUN_TIMERS(1) end
  _G.AlfaTargetButton.SetPoint = nil
  REVISA(n == 0, "en 20 pintadas iguales se volvió a poner " .. n .. " veces")
end)

AD.Mision, AD.Mundo, AD.Info, AD.Nombre = real.Mision, real.Mundo, real.Info, real.Nombre
PRUEBA_FIN()
