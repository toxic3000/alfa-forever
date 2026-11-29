-- Prueba de la 1.4.8: el núcleo del paquete G (errores, migraciones, datos
-- guardados, combate, idioma, mapas, comandos y Kit).
--
-- R3  el error guarda dónde estabas: la última página de Alfa, si peleabas, la
--     instancia y la tarea del reloj que corría (nunca tu nombre ni tu reino).
-- R6  una migración que falla 3 veces se salta y las demás corren; «Reintentar».
-- R7  N.Forma repara lo guardado con otro tipo.
-- R10 lo que espera a que termine la pelea se reparte en varios cuadros.
-- O11 en inglés, L[...] guarda lo hallado (rawset).
-- C62 N.Duracion con los textos traducidos.
-- C10 /alfa mapas sigue donde iba tras un /reload a medias.
-- U33 Ctrl+clic en «Comandos de Alfa» usa ya los que no piden nada.
-- U8  el asistente del Kit con el teclado (Enter, Alt+←), nunca en combate.
-- U20 toda la fila de un interruptor se clica.  U21 la fila apagada dice por qué.
-- U22 la insignia «Nuevo» y buscar «nuevo».
-- O20 el anuncio revisa cada 0,5 s (la pelea, al momento); el chico sin OnUpdate.
PRUEBA_AREA("1.4.8 g")
BANCO_RELOJ_REAL = true
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local R = N.Reloj

local function tic(seg) NOW = NOW + (seg or 0) R.Tic() end
local function sinErroresDesde(antes) for i = #ERRORS, antes + 1, -1 do table.remove(ERRORS, i) end end
local function pelea(si) InCombatLockdown = function() return si end end

PASO("R3: el error guarda dónde estabas (sin tu nombre)", function()
  N.BorrarErrores()
  local antes = #ERRORS
  local O = N.Ventana
  local vista = O and O.ultimaVista
  if O then O.ultimaVista = "bolsas" end
  local inst = IsInInstance
  IsInInstance = function() return true, "party" end
  pelea(true)
  N.Una("prueba.r3", 0, function() error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: falla a propósito") end)
  tic(0.1)
  pelea(false)
  IsInInstance = inst
  if O then O.ultimaVista = vista end
  sinErroresDesde(antes)
  local l = N.Errores()
  local e = l[#l]
  REVISA(e and type(e.ctx) == "table", "el error no guardó dónde estabas")
  if not (e and e.ctx) then return end
  REVISA(e.ctx.p == "bolsas", "no guardó la página: " .. tostring(e.ctx.p))
  REVISA(e.ctx.c == true, "no guardó que peleabas")
  REVISA(e.ctx.i == "party", "no guardó la instancia: " .. tostring(e.ctx.i))
  REVISA(e.ctx.t == "prueba.r3", "no guardó la tarea: " .. tostring(e.ctx.t))
  local texto = N.ErroresTexto()
  REVISA(texto:find("página bolsas", 1, true) and texto:find("tarea prueba.r3", 1, true), "el texto para copiar no dice dónde estabas")
  REVISA(not texto:find("Lobato", 1, true) and not texto:find("Forever", 1, true), "el texto para copiar lleva tu nombre o tu reino")
  REVISA(N.TareaActual() == nil, "la tarea se quedó como «la que corre»")
  N.BorrarErrores()
end)

PASO("R6: una migración rota se salta a la tercera y las demás corren", function()
  local antes = #ERRORS
  local db = N.BaseAjustes()
  local rota, buena = true, 0
  N.Migracion(900, function() if rota then error("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: migración rota") end end)
  N.Migracion(901, function() buena = buena + 1 end)
  N.CorrerMigraciones()
  N.CorrerMigraciones()
  REVISA(buena == 0, "con la 900 fallando (dos veces), la 901 corrió antes de tiempo")
  REVISA(#N.MigracionesSaltadas() == 0, "se saltó antes de la tercera vez")
  N.CorrerMigraciones()
  REVISA(buena == 1, "a la tercera, la 901 no corrió (la rota detuvo a todas)")
  local s = N.MigracionesSaltadas()
  REVISA(#s == 1 and s[1] == 900, "la 900 no quedó como saltada")
  REVISA(not (db.alfaMigraciones or {})[900], "la 900 se anotó como hecha")
  -- La ventana de errores ofrece «Reintentar».
  local v = N.VerErrores()
  local ui = v and v.Cuerpo
  REVISA(v and v:IsShown(), "no abrió la ventana de errores")
  rota = false
  local corridas, quedan = N.ReintentarMigraciones()
  REVISA(corridas >= 1 and quedan == 0, "«Reintentar» no hizo la 900")
  REVISA((db.alfaMigraciones or {})[900] == true, "la 900 no quedó hecha tras reintentar")
  REVISA(db.alfaMigracionesFallos == nil, "las fallas se quedaron anotadas")
  if v then v:Cerrar() end
  sinErroresDesde(antes)
end)

PASO("R7: N.Forma repara lo guardado con otro tipo", function()
  local plantilla = { veces = 0, nombre = "", prendido = false, lista = {}, opciones = { tam = 1, color = "verde" } }
  local t = { veces = "tres", nombre = 7, prendido = "sí", lista = 5, opciones = { tam = 0 / 0 }, otro = "se queda" }
  local r, n = N.Forma(t, plantilla)
  REVISA(r == t, "N.Forma no devolvió la misma tabla")
  REVISA(t.veces == 0 and t.nombre == "" and t.prendido == false, "los campos de otro tipo no volvieron a la plantilla")
  REVISA(type(t.lista) == "table" and t.lista ~= plantilla.lista, "la lista no se rehízo (o comparte la de la plantilla)")
  REVISA(t.opciones.tam == 1 and t.opciones.color == "verde", "lo de adentro no se reparó")
  REVISA(t.otro == "se queda", "borró lo que la plantilla no nombra")
  REVISA(n == 6, "contó " .. tostring(n) .. " arreglos (eran 6)")
  local r2, n2 = N.Forma("basura", { a = 1 })
  REVISA(type(r2) == "table" and r2.a == 1 and n2 == 2, "una tabla que no era tabla no se rehízo")
  local _, n3 = N.Forma(t, plantilla)
  REVISA(n3 == 0, "lo ya reparado se volvió a tocar")
  -- N.Datos con plantilla.
  AlfaNucleoDB.prueba148 = { cuenta = "x" }
  local d = N.Datos("prueba148", { cuenta = 0 })
  REVISA(d.cuenta == 0, "N.Datos con plantilla no reparó")
  AlfaNucleoDB.prueba148 = nil
end)

PASO("R10: lo que espera a la pelea se reparte en varios cuadros", function()
  -- (primero, lo que otros dejaron esperando en esta escena)
  pelea(false)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(10)
  local orden = {}
  pelea(true)
  for i = 1, 50 do N.FueraDeCombate(function() orden[#orden + 1] = i end) end
  REVISA(N.PendientesDeCombate() == 50, "no quedaron 50 en espera: " .. N.PendientesDeCombate())
  pelea(false)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(#orden > 0 and #orden < 50, "todo corrió en el mismo cuadro (" .. #orden .. ")")
  RUN_TIMERS(10)
  REVISA(#orden == 50, "no terminaron todas: " .. #orden)
  local bien = true
  for i = 1, #orden do if orden[i] ~= i then bien = false end end
  REVISA(bien, "no corrieron en orden")
  -- Si vuelves a pelear a medias, lo que falta espera.
  orden = {}
  pelea(true)
  for i = 1, 30 do N.FueraDeCombate(function() orden[#orden + 1] = i end) end
  pelea(false)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  local n1 = #orden
  pelea(true)
  RUN_TIMERS(5)
  REVISA(#orden == n1, "siguió corriendo en plena pelea")
  pelea(false)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(10)
  REVISA(#orden == 30, "lo que faltaba no corrió al salir otra vez: " .. #orden)
  -- Una clave pedida otra vez fuera de combate quita su copia vieja.
  local cuenta = 0
  pelea(true)
  N.FueraDeCombate("prueba.r10", function() cuenta = cuenta + 10 end)
  pelea(false)
  N.FueraDeCombate("prueba.r10", function() cuenta = cuenta + 1 end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  REVISA(cuenta == 1, "la copia vieja de la clave corrió después de la nueva (" .. cuenta .. ")")
end)

PASO("O11: en inglés L[...] guarda lo hallado", function()
  local esp, ing = N.espanol, N.ingles
  N.espanol, N.ingles = false, true
  local L = N.Textos({ ["Hola manada"] = "Hello pack" })
  N.espanol, N.ingles = esp, ing
  REVISA(L["Hola manada"] == "Hello pack", "no tradujo")
  REVISA(rawget(L, "Hola manada") == "Hello pack", "en inglés no se guardó con rawset (se busca en cada lectura)")
  REVISA(rawget(L, "Lo que falta") == nil and L["Lo que falta"] == "Lo que falta" and rawget(L, "Lo que falta") == nil,
    "lo que falta se guardó (un M.EN de más abajo ya no podría traerlo)")
end)

PASO("C62: N.Duracion con los textos de tu idioma", function()
  local real = K.L
  K.L = setmetatable({ ["%d min"] = "%d Min.", ["%d h"] = "%d Std.", ["%d s"] = "%d Sek.", ["%d h %02d min"] = "%d Std. %02d Min.",
    ["%d min %02d s"] = "%d Min. %02d Sek." }, { __index = real })
  local a, b, c, d, e = N.Duracion(300), N.Duracion(65), N.Duracion(3720), N.Duracion(1500, true), N.Duracion(9)
  K.L = setmetatable({ ["%d min"] = "%s raro %s" }, { __index = real })
  local f = N.Duracion(120)
  K.L = real
  REVISA(a == "5 Min.", "300 s salió «" .. a .. "»")
  REVISA(b == "1 Min. 05 Sek.", "65 s salió «" .. b .. "»")
  REVISA(c == "1 Std. 02 Min.", "3720 s salió «" .. c .. "»")
  REVISA(d == "25 Min.", "1500 s redondo salió «" .. d .. "»")
  REVISA(e == "9 Sek.", "9 s salió «" .. e .. "»")
  REVISA(f == "2 min", "una traducción con otros huecos rompió el texto: «" .. tostring(f) .. "»")
  REVISA(N.Duracion(3600) == "1 h" and N.Duracion(61) == "1 min 01 s", "en español cambió el texto")
end)

PASO("C10: /alfa mapas sigue donde iba tras un /reload a medias", function()
  local Mp = N.Mapas
  local CM = C_Map
  local viejos = { CM.GetMapInfo, CM.GetWorldPosFromMapPos, CM.GetMapInfoAtPosition }
  CM.GetMapInfo = function(id) if id <= 30 then return { mapID = id, mapType = id == 1 and 2 or 3, parentMapID = id == 1 and nil or 1 } end end
  CM.GetWorldPosFromMapPos = function(id, v)
    if id > 30 then return nil end
    local x, y = v:GetXY()
    return 0, { x = 1000 - x * 100 - id, y = 1000 - y * 100 - id, GetXY = function(s) return s.x, s.y end }
  end
  CM.GetMapInfoAtPosition = function() return { mapID = 2, mapType = 3 } end
  local tope, lado = Mp.TOPE, Mp.LADO
  Mp.TOPE, Mp.LADO = 30, 4
  AlfaNucleoDB.mapasMidiendo = nil
  Mp.Medir()
  -- Unos pasos, y el /reload a medias.
  local MS = Mp.MS
  Mp.MS = 0
  tic(0.05)
  tic(0.05)
  Mp.MS = MS
  local guardada = AlfaNucleoDB.mapasMidiendo
  REVISA(type(guardada) == "table" and guardada.fase == 1 and guardada.id > 1, "no quedó anotado lo que iba midiendo")
  local iba = guardada and guardada.id
  Mp.OlvidarSesion()
  REVISA(not Mp.Midiendo(), "siguió midiendo tras el /reload")
  local pct = Mp.AMedias()
  REVISA(pct and pct > 0, "no dice que quedó a medias")
  Mp.Medir()
  local t = AlfaNucleoDB.mapasMidiendo
  REVISA(t and t.id >= (iba or 1) and t.id > 1, "empezó de cero en vez de seguir")
  for _ = 1, 200 do if not Mp.Midiendo() then break end tic(0.05) end
  REVISA(not Mp.Midiendo() and AlfaNucleoDB.mapasMidiendo == nil, "no terminó (o dejó la medición a medias guardada)")
  REVISA(type(AlfaNucleoDB.mapas) == "table" and AlfaNucleoDB.mapas.marcos and AlfaNucleoDB.mapas.marcos[30], "no guardó los mapas medidos")
  -- Con otra versión del juego, la medición vieja no sirve.
  AlfaNucleoDB.mapasMidiendo = { fase = 1, id = 9, marcos = {}, continentes = {}, rejilla = {}, ci = 1, fila = 0, juego = "otra" }
  REVISA(Mp.AMedias() == nil and AlfaNucleoDB.mapasMidiendo == nil, "siguió con una medición de otra versión del juego")
  Mp.TOPE, Mp.LADO = tope, lado
  CM.GetMapInfo, CM.GetWorldPosFromMapPos, CM.GetMapInfoAtPosition = viejos[1], viejos[2], viejos[3]
  AlfaNucleoDB.mapas = nil
end)

PASO("U33: Ctrl+clic usa ya los que no piden nada", function()
  local Co = N.Comandos
  REVISA(Co.SePuedeCorrer("datos") == true, "«/alfa datos» no se puede usar con Ctrl+clic")
  REVISA(Co.SePuedeCorrer("hide") == false and Co.SePuedeCorrer("mentor") == false and Co.SePuedeCorrer("reset") == false,
    "uno que cambia algo tuyo o habla con otros se usaría con Ctrl+clic")
  REVISA(Co.SePuedeCorrer("conseguir") == false and Co.SePuedeCorrer("nota") == false, "uno que pide algo se usaría con Ctrl+clic")
  local v = Co.Abrir("datos")
  local fila
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "alfaNombre") == "datos" and f:IsVisible() then fila = f end
  end
  REVISA(fila ~= nil, "no salió la fila de «/alfa datos»")
  if not fila then return end
  local corrio, escrito = {}, {}
  local run, abrir = N.CorrerComando, rawget(_G, "ChatFrame_OpenChat")
  N.CorrerComando = function(t) corrio[#corrio + 1] = t end
  _G.ChatFrame_OpenChat = function(t) escrito[#escrito + 1] = t return true end
  local ctrl = IsControlKeyDown
  IsControlKeyDown = function() return true end
  FIRE(fila, "OnClick", "LeftButton")
  IsControlKeyDown = ctrl
  REVISA(corrio[1] == "datos" and #escrito == 0, "Ctrl+clic no usó «/alfa datos» al momento")
  FIRE(fila, "OnClick", "LeftButton")
  REVISA(#corrio == 1 and escrito[1] == "/alfa datos ", "el clic normal ya no lo deja escrito en el chat")
  N.CorrerComando, _G.ChatFrame_OpenChat = run, abrir
  if v then v:Cerrar() end
end)

PASO("U8: el asistente con el teclado (y nunca en combate)", function()
  local padre = CreateFrame("Frame", nil, UIParent)
  padre:SetSize(600, 400)
  padre:Show()
  local listo = false
  local a = K.Asistente(padre, { pasos = { { titulo = "Uno" }, { titulo = "Dos" } }, alTerminar = function() listo = true end })
  REVISA(a.Teclado ~= nil, "el asistente no tiene teclado")
  if not a.Teclado then return end
  local propaga = {}
  a.Teclado.SetPropagateKeyboardInput = function(_, v) propaga[#propaga + 1] = v end
  FIRE(a.Teclado, "OnKeyDown", "W")
  REVISA(propaga[#propaga] == true and a:Paso() == 1, "una tecla del juego (W) no siguió al juego")
  FIRE(a.Teclado, "OnKeyDown", "ENTER")
  REVISA(a:Paso() == 2 and propaga[#propaga] == false, "Enter no pasó al paso 2 (o siguió al juego)")
  local alt = IsAltKeyDown
  IsAltKeyDown = function() return true end
  FIRE(a.Teclado, "OnKeyDown", "LEFT")
  IsAltKeyDown = alt
  REVISA(a:Paso() == 1, "Alt+← no volvió al paso 1")
  FIRE(a.Teclado, "OnKeyDown", "ENTER")
  FIRE(a.Teclado, "OnKeyDown", "ENTER")
  REVISA(listo, "Enter en el último paso no terminó")
  a:Ir(1)
  pelea(true)
  local n = #propaga
  FIRE(a.Teclado, "OnKeyDown", "ENTER")
  pelea(false)
  REVISA(a:Paso() == 1 and #propaga == n, "en combate el asistente tomó el Enter")
  padre:Hide()
end)

PASO("U20/U21/U22: filas que se clican, dicen por qué y lo nuevo", function()
  N.Fabrica("prueba148", { padre = false, hija = false, nuevo = false })
  N.NuevoEn(N.VersionBase(), { "prueba148.nuevo" })
  local padre = CreateFrame("Frame", nil, UIParent)
  padre:SetSize(600, 400)
  padre:Show()
  local g = K.GrupoAjustes(padre, { titulo = "Prueba" })
  local fp = g:Fila({ titulo = "Avisos de la manada", control = function(f) return K.Interruptor(f, { clave = "prueba148.padre" }) end })
  local fh = g:Fila({ titulo = "Con sonido", hija = true, activa = function() return N.Ajuste("prueba148.padre") end,
    control = function(f) return K.Interruptor(f, { clave = "prueba148.hija" }) end })
  local fn = g:Fila({ titulo = "Algo nuevo", control = function(f) return K.Interruptor(f, { clave = "prueba148.nuevo" }) end })
  g:Refrescar()
  g:Acomodar(500)
  -- U20: clic en la fila (no en el interruptor) lo prende.
  REVISA(fp:IsMouseEnabled() ~= false, "la fila del interruptor no toma el clic")
  FIRE(fp, "OnMouseUp", "LeftButton")
  REVISA(N.Ajuste("prueba148.padre") == true, "el clic en la fila no prendió el interruptor")
  -- U21: la hija apagada (con el padre apagado) dice por qué.
  N.PonerAjuste("prueba148.padre", false)
  g:Refrescar()
  local porque = K.PorQueFilaApagada(fh)
  REVISA(porque == "Prende «Avisos de la manada» para usarlo.", "la fila apagada no dice qué prender: " .. tostring(porque))
  REVISA(fh.alfaPorqueFila == porque and K.PorQueDe(fh.Control) == porque, "el porqué no llegó a la fila o a su control")
  FIRE(fh, "OnMouseUp", "LeftButton")
  REVISA(N.Ajuste("prueba148.hija") == false, "la fila apagada se prendió con un clic")
  N.PonerAjuste("prueba148.padre", true)
  g:Refrescar()
  REVISA(fh.alfaPorqueFila == nil and K.PorQueDe(fh.Control) == nil, "prendida, siguió diciendo por qué estaba apagada")
  -- U22: la insignia «Nuevo» (y no en las de antes).
  REVISA(fn.Nuevo and fn.Nuevo:IsShown(), "el ajuste nuevo no lleva la insignia «Nuevo»")
  REVISA(not (fp.Nuevo and fp.Nuevo:IsShown()), "uno de antes lleva la insignia «Nuevo»")
  g:Acomodar(500)
  REVISA(K.num(fn.Titulo:GetWidth(), 0) + K.num(fn.Nuevo:GetWidth(), 0) <= 500, "el nombre y la insignia no caben en la fila")
  -- Buscar «nuevo» en la ventana de Alfa da los ajustes de esta versión.
  local ok = N.Pagina({ page = "Prueba 148", key = "prueba148", controls = { { kind = "toggle", key = "prueba148.nuevo", label = "Algo nuevo" } } })
  REVISA(ok, "no se registró la página de prueba")
  local O = N.Ventana
  if O and O.Search then
    local grupos, cuenta = O.Search("nuevo")
    local hallado = false
    for _, gr in ipairs(grupos or {}) do for _, c in ipairs(gr.controls or {}) do if c.key == "prueba148.nuevo" then hallado = true end end end
    REVISA(hallado, "buscar «nuevo» no dio el ajuste nuevo (" .. tostring(cuenta) .. " resultados)")
  end
  padre:Hide()
end)

PASO("O20: el anuncio revisa cada 0,5 s y la pelea al momento", function()
  if N.Entrando then N.Entrando = function() return false end end
  N.PonerAjuste("bienvenida.anuncios", true)
  K.QuitarAnuncio()
  NOW = NOW + 30
  K.Anuncio({ titulo = "Prueba", texto = "Del banco", segundos = 8, estilo = "general" })
  local f = rawget(_G, "AlfaAnuncio")
  REVISA(f and f:IsShown(), "no salió el anuncio de prueba")
  if not (f and f:IsShown()) then return end
  -- (el nombre de la zona del juego, escondido: el anuncio lo revisa)
  local propia = rawget(_G, "ZoneTextFrame") == nil
  local zona = rawget(_G, "ZoneTextFrame") or CreateFrame("Frame", "ZoneTextFrame", UIParent)
  if propia then zona:Hide() end
  local mirados = 0
  local ver = zona.IsShown
  zona.IsShown = function(...) mirados = mirados + 1 return ver(...) end
  for _ = 1, 29 do NOW = NOW + 1 / 60 FIRE(f, "OnUpdate", 1 / 60) end -- casi medio segundo
  zona.IsShown = ver
  if propia then _G.ZoneTextFrame = nil end
  REVISA(mirados == 1, "en medio segundo revisó el juego " .. mirados .. " veces (debía ser una)")
  REVISA((f.alfaRevisiones or 0) >= 1 and (f.alfaRevisiones or 0) <= 2, "no contó sus revisiones de 0,5 s: " .. tostring(f.alfaRevisiones))
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  pelea(true)
  FIRE(f, "OnUpdate", 1 / 60)
  REVISA(f.alfaSaliendo == true, "al empezar la pelea no se fue al momento")
  pelea(false)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  K.QuitarAnuncio()
  -- El chico: con una animación del juego, sin OnUpdate en cada cuadro.
  K.AnuncioChico({ titulo = "Chico" })
  local fc = rawget(_G, "AlfaAnuncioChico")
  REVISA(fc and fc.Animacion ~= nil and not (rawget(fc, "_scripts") or {}).OnUpdate, "el anuncio chico sigue con un OnUpdate")
  if fc then fc:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
