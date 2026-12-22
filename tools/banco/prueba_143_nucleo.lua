-- Prueba de la 1.4.3: el núcleo (lo nuevo con red, la voz, el semáforo, la memoria y la banda de 40).
--
-- Toxic: «no puedo comprar casillas del banco, se encimaban las pestañas;
-- tuve que quitar el addon». Del Kit se revisa aquí que nada (avisos,
-- anuncios, ventanas, «Acomodar», la guardia del ratón) escriba en los marcos
-- del juego (StaticPopup1..4, BankFrame, AuctionHouseFrame, MerchantFrame):
-- ni moverlos, ni esconderlos, ni prenderles el ratón, ni guardarles campos
-- (un campo de Alfa en un marco del juego lo contamina y el juego bloquea su
-- compra: C_Bank.PurchaseBankTab es una función restringida).
-- Y las mejoras del núcleo: 1, 8, 9, 14, 15, 20, 23, 24, 25, 28, 29, 81, 83, 85, 86, 99, 100.
PRUEBA_AREA("1.4.3 nucleo")

-- Los cuadros del juego, antes de entrar (el Kit se engancha a ellos al armar sus avisos).
local DEL_JUEGO = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "BankFrame", "AuctionHouseFrame", "MerchantFrame", "MailFrame" }
local ESCRIBE = { "SetPoint", "ClearAllPoints", "SetAllPoints", "SetParent", "SetScale", "SetAlpha", "EnableMouse", "SetMouseClickEnabled",
  "SetMouseMotionEnabled", "EnableMouseWheel", "SetFrameStrata", "SetFrameLevel", "Hide", "Show", "SetShown", "SetSize", "SetWidth",
  "SetHeight", "SetScript", "SetAttribute", "RegisterEvent", "UnregisterEvent", "UnregisterAllEvents", "SetMovable", "StartMoving", "SetClampedToScreen" }
local escrituras = {}
local marcos = {}
for _, n in ipairs(DEL_JUEGO) do
  local f = CreateFrame("Frame", n, UIParent)
  f:SetSize(320, 110)
  f:SetPoint("TOP", UIParent, "TOP", 0, -135)
  f:Hide()
  marcos[n] = f
end
local espiando = false
local function espiar()
  for n, f in pairs(marcos) do
    for _, m in ipairs(ESCRIBE) do
      local orig = f[m]
      f[m] = function(self, ...)
        if espiando then
          -- Solo lo que pide un archivo de Alfa (la prueba, que hace de juego, es drive.lua).
          local i = debug.getinfo(2, "Sl")
          local src = i and i.short_src or ""
          if src:find("Alfa", 1, true) then escrituras[#escrituras + 1] = n .. ":" .. m .. " <- " .. src .. ":" .. tostring(i.currentline) end
        end
        return orig(self, ...)
      end
    end
  end
end
local function claves(f)
  local t = {}
  for k in pairs(f) do if type(k) == "string" and not k:find("^_") then t[k] = true end end
  return t
end
espiar()
local antes = {}
for n, f in pairs(marcos) do antes[n] = claves(f) end
-- Lo que es del área de Núcleo (Kit, Bienvenida, Comodidades, Vista, la ventana de Alfa).
local function delNucleo(src)
  return src:find("Alfa_Nucleo", 1, true) or src:find("Alfa_Bienvenida", 1, true) or src:find("Alfa_Comodidades", 1, true)
    or src:find("Alfa_Vista", 1, true) or src:find("Alfa" .. string.char(92) .. "UI" .. string.char(92), 1, true) or src:find("Alfa/UI/", 1, true)
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bienvenida")

local function avisoCon(texto)
  for _, a in ipairs(K.Avisos()) do
    if a.alfaVivo and a:IsShown() then
      for _, campo in ipairs({ "Boton", "Boton2" }) do
        local b = a[campo]
        if b and b:IsShown() and b.Texto and b.Texto:GetText() == texto then return a, b end
      end
    end
  end
end
local function limpiarAvisos()
  for _, a in ipairs(K.Avisos()) do if a.alfaVivo then a:Cerrar() end end
end

PASO("Nada del Kit escribe en los marcos del juego (el banco, la subasta, los cuadros de «¿Seguro?»)", function()
  espiando = true
  local pop = marcos.StaticPopup1
  pop:Show()
  K.Aviso({ titulo = "Prueba: compra una casilla del banco", texto = "Un aviso mientras el juego pregunta.", duracion = 30, lya = false, importante = "siempre" })
  TIEMPO_CORTO(0.5)
  if K.Anuncio then pcall(K.Anuncio, { titulo = "Orgrimmar", texto = "La capital de la Horda", segundos = 2 }) end
  TIEMPO(3)
  marcos.BankFrame:Show()
  FIRE_EVENT("BANKFRAME_OPENED")
  TIEMPO(1)
  if K.RevisarRaton then K.RevisarRaton() end
  local Ac = rawget(_G, "AlfaAcomodar")
  if Ac and Ac.Abrir then pcall(Ac.Abrir) TIEMPO_CORTO(0.3) pcall(Ac.Cerrar) end
  A.RunCommand("raton arreglar")
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
  pop:Hide()
  marcos.BankFrame:Hide()
  FIRE_EVENT("BANKFRAME_CLOSED")
  TIEMPO(2)
  espiando = false
  local mias, otras = {}, {}
  for _, e in ipairs(escrituras) do if delNucleo(e) then mias[#mias + 1] = e else otras[#otras + 1] = e end end
  REVISA(#mias == 0, "el Kit escribió en marcos del juego: " .. table.concat(mias, " | ", 1, math.min(8, #mias)))
  -- (lo de otros módulos se dice, para su agente: Bolsas esconde el banco del juego a propósito)
  if #otras > 0 then print("NOTA otros módulos escriben en marcos del juego: " .. table.concat(otras, " | ", 1, math.min(8, #otras))) end
  for n, f in pairs(marcos) do
    local nuevas = {}
    for k in pairs(claves(f)) do if not antes[n][k] then nuevas[#nuevas + 1] = k end end
    REVISA(#nuevas == 0, n .. " tiene campos nuevos de Alfa (lo contamina): " .. table.concat(nuevas, ", "))
    -- Engancharse está bien solo a OnShow/OnHide (no le prende el ratón ni cambia lo que hace).
    for script in pairs(f._hooks or {}) do
      REVISA(script == "OnShow" or script == "OnHide", n .. " tiene un gancho de Alfa en " .. script)
    end
    REVISA(not f:IsMouseEnabled(), n .. " quedó tomando el ratón")
  end
  limpiarAvisos()
end)

PASO("1. Cada módulo registra lo que hay que confirmar en el juego (N.Confirmar)", function()
  REVISA(type(N.Confirmar) == "function" and type(N.PuntosConfirmar) == "function", "falta N.Confirmar")
  local n = N.Confirmar("prueba", { { id = "uno", titulo = "Algo nuevo", texto = "1. Haz esto.\nFunciona si: pasa aquello." }, { titulo = "sin id" } }, "9.9.9")
  REVISA(n == 1, "un punto sin id debía saltarse: " .. tostring(n))
  local ids = {}
  for _, p in ipairs(N.PuntosConfirmar()) do ids[p.id] = p end
  REVISA(ids["prueba.uno"] and ids["prueba.uno"].version == "9.9.9", "no quedó el punto de la prueba con su versión")
  REVISA(ids["nucleo.seguro"] ~= nil, "el núcleo no registró «/alfa seguro» para confirmar")
  REVISA(#N.PuntosConfirmar("9.9.9") == 1, "filtrar por versión no funciona")
end)

PASO("99. Cada ajuste dice en qué versión llegó", function()
  REVISA(N.LlegoEn("nav.viajeCompacto") == "1.4.0", "la tarjeta de viaje compacta llegó en la 1.4.0: " .. tostring(N.LlegoEn("nav.viajeCompacto")))
  REVISA(N.LlegoEn("ui.shown") == nil, "un ajuste de siempre no debe decir versión")
  REVISA(N.TextoLlegada("nav.viajeCompacto") == "Llegó en la 1.4.0.", tostring(N.TextoLlegada("nav.viajeCompacto")))
  -- En una fila del Kit, al final de su descripción.
  local g = K.GrupoAjustes(UIParent, { titulo = "Prueba" })
  local fila = g:Fila({ titulo = "Tarjeta compacta", texto = "Barcos en dos renglones.",
    control = function(f) return K.Interruptor(f, { clave = "nav.viajeCompacto" }) end })
  local t = fila.Texto:GetText() or ""
  REVISA(t:find("Llegó en la 1.4.0", 1, true) ~= nil, "la fila no dice en qué versión llegó: " .. t)
  -- Y en las filas de Ajustes del motor (su descripción).
  local O = A.UI and A.UI.Options
  REVISA(O and O.EtiquetaDe and O.EtiquetaDe("nav.viajeCompacto") ~= nil, "Ajustes no sabe el nombre de un ajuste")
end)

PASO("8. /alfa seguro apaga lo nuevo de la última versión y lo devuelve", function()
  local v = N.VersionBase()
  A.RegisterDefaults("nucleo", { pruebaNuevo = true, pruebaNuevo2 = true, pruebaApagado = false })
  N.NuevoEn(v, { "nucleo.pruebaNuevo", "nucleo.pruebaNuevo2", "nucleo.pruebaApagado" })
  local lista = N.LoNuevo(v)
  local en = {}
  for _, r in ipairs(lista) do en[r] = true end
  REVISA(en["nucleo.pruebaNuevo"] and en["nucleo.pruebaApagado"], "LoNuevo no trae lo de esta versión")
  A.RunCommand("seguro")
  REVISA(A.Get("nucleo.pruebaNuevo") == false and A.Get("nucleo.pruebaNuevo2") == false, "el modo seguro no apagó lo nuevo")
  REVISA(A.Get("nucleo.pruebaApagado") == false, "lo que ya estaba apagado sigue apagado")
  REVISA(N.EnModoSeguro(), "no quedó anotado el modo seguro")
  -- Lo que prendiste a mano mientras tanto se queda como lo dejaste.
  A.Set("nucleo.pruebaNuevo2", true)
  A.RunCommand("seguro")
  REVISA(A.Get("nucleo.pruebaNuevo") == true, "al apagar el modo seguro no volvió lo nuevo")
  REVISA(A.Get("nucleo.pruebaNuevo2") == true, "lo que prendiste a mano cambió")
  REVISA(not N.EnModoSeguro(), "el modo seguro sigue anotado")
  -- En combate espera a que acabe.
  local antesC = InCombatLockdown
  InCombatLockdown = function() return true end
  A.RunCommand("seguro")
  REVISA(A.Get("nucleo.pruebaNuevo") == true, "en combate no debe cambiar nada")
  InCombatLockdown = antesC
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(A.Get("nucleo.pruebaNuevo") == false, "al salir de combate no se hizo lo pedido")
  A.RunCommand("seguro")
  REVISA(A.Get("nucleo.pruebaNuevo") == true, "no se devolvió")
  limpiarAvisos()
end)

PASO("23 y 25. «Solo lo básico» de un clic, con Deshacer durante 10 s", function()
  A.Set("bienvenida.modo", "completo")
  local cambios = N.CambiosBasico()
  REVISA(#cambios > 3, "Solo lo básico no tiene qué callar: " .. #cambios)
  local n = N.SoloLoBasico()
  REVISA(n == #cambios, "cambió " .. tostring(n) .. " de " .. #cambios)
  REVISA(A.Get("bienvenida.modo") == "sencillo", "no quedó en Alfa sencillo")
  REVISA(A.Get("bienvenida.anuncios") == false, "los anuncios siguen")
  TIEMPO_CORTO(0.3)
  local a, b = avisoCon("Deshacer")
  REVISA(a ~= nil, "no salió el aviso con «Deshacer»")
  if b then FIRE(b, "OnClick", "LeftButton") end
  REVISA(A.Get("bienvenida.modo") == "completo", "«Deshacer» no regresó tu modo")
  REVISA(A.Get("bienvenida.anuncios") == true, "«Deshacer» no regresó los anuncios")
  -- Pasados los 10 s ya no se deshace.
  N.SoloLoBasico()
  RATON_ADELANTAR(11, nil, true)
  REVISA(not N.PuedeDeshacer(), "pasados 10 s todavía se podía deshacer")
  REVISA(A.Get("bienvenida.modo") == "sencillo", "se deshizo solo")
  A.Set("bienvenida.modo", "completo")
  A.Set("bienvenida.anuncios", nil)
  REVISA(#N.CambiosBasico() > 0 and N.SoloLoBasico() > 0, "la segunda vez no hizo nada")
  for _, c in ipairs(N.CambiosBasico()) do end
  N.Deshacer()
  limpiarAvisos()
end)

PASO("24. La primera vez de cada módulo, el aviso trae «¿Qué es esto?»", function()
  BANCO_QUEES = true
  local abrio
  local Lya = rawget(_G, "AlfaLya")
  REVISA(type(Lya) == "table" and type(Lya.Guia) == "function", "sin la ayuda de Lya")
  local guia = Lya.Guia
  Lya.Guia = function(_, pagina) abrio = pagina return true end
  K.Aviso({ titulo = "Tu caña está lista", texto = "Un aviso de Pesca.", firma = "pesca", duracion = 30, lya = false })
  TIEMPO_CORTO(0.3)
  local a, b = avisoCon("¿Qué es esto?")
  REVISA(a ~= nil, "el primer aviso de Pesca no trae «¿Qué es esto?»")
  if b then FIRE(b, "OnClick", "LeftButton") end
  REVISA(abrio == "pesca", "«¿Qué es esto?» no abrió la ayuda de Lya en Pesca: " .. tostring(abrio))
  limpiarAvisos()
  K.Aviso({ titulo = "Otra vez Pesca", texto = "El segundo aviso.", firma = "pesca", duracion = 30, lya = false })
  TIEMPO_CORTO(0.3)
  REVISA(avisoCon("¿Qué es esto?") == nil, "el segundo aviso de Pesca no debe traerlo")
  limpiarAvisos()
  -- Uno que ya trae dos botones no lleva un tercero.
  K.Aviso({ titulo = "De la manada", firma = "manada", duracion = 30, lya = false,
    acciones = { { texto = "Uno", alClic = function() end }, { texto = "Dos", alClic = function() end } } })
  TIEMPO_CORTO(0.3)
  REVISA(avisoCon("¿Qué es esto?") == nil, "un aviso con dos botones no lleva un tercero")
  limpiarAvisos()
  Lya.Guia = guia
  BANCO_QUEES = nil
end)

PASO("83. Lo importante, en voz alta (opcional)", function()
  local dichas = {}
  C_VoiceChat = C_VoiceChat or {}
  local antesV = C_VoiceChat.SpeakText
  C_VoiceChat.SpeakText = function(id, texto) dichas[#dichas + 1] = texto end
  C_VoiceChat.GetTtsVoices = C_VoiceChat.GetTtsVoices or function() return { { voiceID = 3, name = "Voz" } } end
  K.Aviso({ titulo = "Tus bolsas están llenas", texto = "|cffff0000Vende|r algo.", importante = true, duracion = 10, lya = false, pedido = true })
  REVISA(#dichas == 0, "apagada de fábrica, no debe hablar")
  A.Set("nucleo.voz", true)
  limpiarAvisos()
  RATON_ADELANTAR(5, nil, true)
  K.Aviso({ titulo = "Tus bolsas están llenas", texto = "|cffff0000Vende|r algo.", importante = true, duracion = 10, lya = false, pedido = true })
  REVISA(#dichas == 1 and dichas[1] == "Tus bolsas están llenas. Vende algo.", "no leyó el aviso importante (o con códigos): " .. tostring(dichas[1]))
  limpiarAvisos()
  RATON_ADELANTAR(5, nil, true)
  K.Aviso({ titulo = "Tus bolsas están llenas", texto = "|cffff0000Vende|r algo.", importante = true, duracion = 10, lya = false, pedido = true })
  REVISA(#dichas == 1, "la misma frase no se repite en un minuto")
  K.Aviso({ titulo = "Algo de detalle", texto = "Sin importancia.", duracion = 10, lya = false, pedido = true, prioridad = 4 })
  REVISA(#dichas == 1, "lo que no es importante no se lee")
  REVISA(N.Hablar("Prueba", { forzar = true }) and dichas[#dichas] == "Prueba", "«Probar la voz» no habló")
  A.Set("nucleo.voz", nil)
  C_VoiceChat.SpeakText = antesV
  limpiarAvisos()
end)

PASO("81. Cada ventana con su tamaño (Ctrl + rueda en su cabecera)", function()
  local v = K.Ventana({ nombre = "AlfaPruebaEscala", titulo = "Prueba", ancho = 400, alto = 300 })
  v:Abrir()
  local cx, cy = v:GetCenter()
  local ctrl = IsControlKeyDown
  FIRE(v.Cabecera, "OnMouseWheel", 1)
  REVISA(math.abs((v:GetScale() or 1) - 1) < 0.001, "sin Ctrl la rueda no cambia el tamaño")
  IsControlKeyDown = function() return true end
  FIRE(v.Cabecera, "OnMouseWheel", 1)
  FIRE(v.Cabecera, "OnMouseWheel", 1)
  REVISA(math.abs((v:GetScale() or 1) - 1.1) < 0.001, "Ctrl + rueda no la agrandó: " .. tostring(v:GetScale()))
  local nx, ny = v:GetCenter()
  REVISA(math.abs(nx - cx) < 2 and math.abs(ny - cy) < 2, "al cambiar el tamaño la ventana se movió")
  v:Cerrar()
  v:SetScale(1)
  v:Abrir()
  REVISA(math.abs((v:GetScale() or 1) - 1.1) < 0.001, "no recordó su tamaño al abrirla otra vez")
  FIRE(v.Cabecera, "OnMouseUp", "RightButton")
  REVISA(math.abs((v:GetScale() or 1) - 1) < 0.001, "Ctrl + clic derecho no la regresó a 100 %")
  for _ = 1, 30 do FIRE(v.Cabecera, "OnMouseWheel", -1) end
  REVISA((v:GetScale() or 1) >= 0.7 - 0.001, "se achicó de más")
  IsControlKeyDown = ctrl
  K.EscalasDeFabrica()
  REVISA(math.abs((v:GetScale() or 1) - 1) < 0.001, "«Todas a 100 %» no la regresó")
  v:Cerrar()
end)

PASO("85 y 86. Una tecla por ventana, y la búsqueda encuentra comandos y teclas", function()
  REVISA(type(rawget(_G, "BINDING_NAME_ALFA_FICHA")) == "string" and type(rawget(_G, "BINDING_NAME_ALFA_SEGURO")) == "string", "faltan los nombres de las teclas nuevas")
  local corrio = N.Atajo("comandos")
  REVISA(corrio, "la tecla de los comandos no abrió nada")
  local cv = N.Comandos.Ventana and N.Comandos.Ventana()
  REVISA(cv and cv:IsShown(), "la tecla no abrió los comandos")
  if cv then cv:Cerrar() end
  REVISA(N.Atajo("noexiste") == false, "una tecla de un comando que no existe no hace nada")
  local O = A.UI.Options
  local gb, gnb = GetBinding, GetNumBindings
  GetNumBindings = function() return 2 end
  GetBinding = function(i) if i == 1 then return "ALFA_SEGURO", "Alfa", "CTRL-S" end return "JUMP", "Movimiento", "SPACE" end
  local grupos = O.BuscarTodo("seguro")
  local hayCmd, hayTecla
  for _, g in ipairs(grupos) do
    for _, r in ipairs(g.filas) do
      if r.kind == "comando" and r.id == "seguro" then hayCmd = true end
      if r.kind == "tecla" and r.id == "ALFA_SEGURO" then hayTecla = true end
    end
  end
  REVISA(hayCmd, "la búsqueda no encontró /alfa seguro")
  REVISA(hayTecla, "la búsqueda no encontró la tecla del modo seguro")
  REVISA(#O.BuscarTodo("se") == 0, "con menos de 3 letras no se busca")
  GetBinding, GetNumBindings = gb, gnb
end)

PASO("9. El reporte lleva la versión y los ajustes cambiados de fábrica", function()
  A.Set("nav.arrow", false)
  A.Set("ui.pos", { point = "TOP", x = 10, y = 20 })
  local l = N.InformeTecnico()
  local todo = table.concat(l, "\n")
  REVISA(todo:find("Ajustes cambiados de fábrica", 1, true) ~= nil, "el informe no dice qué ajustes cambiaste")
  REVISA(todo:find("nav.arrow=no", 1, true) ~= nil, "no sale nav.arrow=no: " .. todo)
  REVISA(not todo:find("ui.pos", 1, true), "los lugares de las ventanas no van en el reporte")
  A.Set("nav.arrow", nil)
  A.Set("ui.pos", nil)
  local R = B.Reporte
  if R and R.Texto then
    local ok, t = pcall(R.Texto, "error", "algo pasó")
    REVISA(not ok or type(t) ~= "string" or t:find(tostring(A.version or N.version), 1, true), "el reporte no lleva la versión")
  end
end)

PASO("29. Perfiles de La Jauría con un código corto", function()
  local Pf = B.Perfiles
  REVISA(Pf.Codigo("jauría-banda") == "BANDA" and Pf.Codigo("JAURIA BANDA") == "BANDA" and Pf.Codigo("banda") == "BANDA", "no reconoce el código")
  REVISA(Pf.Codigo("os.exit()") == nil and Pf.Codigo("JAURIA-NADA") == nil, "aceptó un código que no existe")
  A.Set("combate.medidorModo", "apagado")
  local ok, n, _, como = Pf.Importar("  JAURIA-BANDA \n")
  REVISA(ok and como == "codigo" and n > 0, "importar el código no funcionó")
  REVISA(A.Get("combate.medidorModo") == "auto" and A.Get("lya.avisos") == false, "el perfil de banda no quedó puesto")
  REVISA(N.PuedeDeshacer(), "el perfil no se puede deshacer")
  N.Deshacer()
  REVISA(A.Get("combate.medidorModo") == "apagado", "«Deshacer» no regresó el medidor")
  A.Set("combate.medidorModo", nil)
  A.RunCommand("perfil")
  A.RunCommand("perfil jauria-caza")
  REVISA(A.Get("behavior.autoAccept") == true, "/alfa perfil jauria-caza no lo puso")
  N.Deshacer()
  limpiarAvisos()
end)

PASO("14. «Cómo va Alfa»: semáforo por módulo y «Apagar»", function()
  local Rd = B.Rendimiento
  REVISA(Rd.Semaforo(1000, 0.1) == "exito" and Rd.Semaforo(5000, nil) == "aviso" and Rd.Semaforo(20000, nil) == "peligro"
    and Rd.Semaforo(100, 2) == "peligro" and Rd.Semaforo(99999, nil, true) == "neutro", "los colores del semáforo no son los esperados")
  A.RunCommand("rendimiento")
  local v, ui = Rd.Ventana()
  REVISA(v and v:IsShown(), "/alfa rendimiento no abrió «Cómo va Alfa»")
  local lista = Rd.Medir()
  local porNombre = {}
  for _, d in ipairs(lista) do porNombre[d.nombre] = d end
  REVISA(porNombre.Alfa_Pesca and porNombre.Alfa_Pesca.apagable, "Pesca debía poder apagarse")
  REVISA(porNombre.Alfa_Nucleo and not porNombre.Alfa_Nucleo.apagable, "el Núcleo no se apaga desde aquí")
  -- 1.5.0: sin el motor las guías son las de Alfa (Alfa_Guias, tools/guias.py); con él, Alfa_Guides.
  local guias = CON_MOTOR() and porNombre.Alfa_Guides or porNombre.Alfa_Guias
  REVISA(guias and guias.datos, "las guías son datos")
  local apagado, recargo
  local dis, rl = C_AddOns.DisableAddOn, ReloadUI
  C_AddOns.DisableAddOn = function(n) apagado = n end
  ReloadUI = function() recargo = true end
  Rd.Apagar("Alfa_Pesca")
  REVISA(K.DialogoAbierto(), "«Apagar» no preguntó primero")
  REVISA(apagado == nil, "apagó sin preguntar")
  local d = rawget(_G, "AlfaKitVelo")
  for _, f in ipairs({ d and d:GetChildren() }) do if f.Aceptar then FIRE(f.Aceptar, "OnClick", "LeftButton") end end
  REVISA(apagado == "Alfa_Pesca" and recargo, "aceptar no apagó Pesca ni recargó: " .. tostring(apagado))
  REVISA(Rd.Apagar("Alfa_Nucleo") == false, "el Núcleo no se debe poder apagar")
  C_AddOns.DisableAddOn, ReloadUI = dis, rl
  if K.CerrarDialogo then K.CerrarDialogo() end
  v:Cerrar()
  limpiarAvisos()
end)

PASO("28. Otro addon hace lo mismo: Alfa ofrece apagar su parte (una vez)", function()
  local D = B.Diagnostico
  local cargado = C_AddOns.IsAddOnLoaded
  C_AddOns.IsAddOnLoaded = function(n) if n == "Bagnon" then return true end return cargado(n) end
  A.Set("bolsas.reemplazar", true)
  local n = D.Ofrecer()
  REVISA(n == 1, "no ofreció nada con otro addon de bolsas")
  TIEMPO_CORTO(0.3)
  local a, b = avisoCon("Apagar la de Alfa")
  REVISA(a ~= nil, "no salió el aviso con «Apagar la de Alfa»")
  if b then FIRE(b, "OnClick", "LeftButton") end
  REVISA(A.Get("bolsas.reemplazar") == false, "no se apagó la parte de Alfa")
  REVISA(D.Ofrecer() == 0, "lo volvió a ofrecer")
  C_AddOns.IsAddOnLoaded = cargado
  A.Set("bolsas.reemplazar", nil)
  A.Set("bolsas.banco", nil)
  limpiarAvisos()
end)

PASO("100. Antes de mudar tus ajustes hay respaldo, y «Volver como estaban» de un clic", function()
  A.Set("nav.arrow", false)
  N.Migracion(9901, function(db) db.settings.nav = db.settings.nav or {} db.settings.nav.arrow = true end)
  local corridas = N.CorrerMigraciones()
  REVISA(corridas >= 1, "no corrió la migración")
  REVISA(A.Get("nav.arrow") == true, "la migración no cambió nada")
  TIEMPO_CORTO(0.3)
  local a, b = avisoCon("Volver como estaban")
  REVISA(a ~= nil, "no salió «Volver como estaban» después de la migración")
  if b then FIRE(b, "OnClick", "LeftButton") end
  REVISA(K.DialogoAbierto(), "«Volver» no pregunta antes")
  local d = rawget(_G, "AlfaKitVelo")
  for _, f in ipairs({ d and d:GetChildren() }) do if f.Aceptar then FIRE(f.Aceptar, "OnClick", "LeftButton") end end
  REVISA(A.Get("nav.arrow") == false, "no volvieron tus ajustes de antes de la migración")
  A.Set("nav.arrow", nil)
  limpiarAvisos()
end)

-- 15. La memoria que guarda cada módulo (lo que cuelga de su espacio), con su techo.
-- Se mide recorriendo sus tablas, textos y funciones (sin lo compartido: el
-- motor, el Núcleo y el Kit, ni los demás módulos). No son los KB del juego,
-- pero suben y bajan con ellos: un módulo que de pronto guarda el doble falla aquí.
local TECHOS = { -- «KB» del banco (lo que cuelga de su espacio), medidos al cerrar la 1.4.3, con holgura (x1.6)
  -- (1.7.2: Alfa_Mundo pasa de 600 a 680. Ya iba en 594 y la lista de piezas del mapa suma 25; a cambio, lo aprendido,
  -- de 10 a 33 KB, ya no se guarda en tu archivo)
  -- (1.7.3: Alfa_Bolsas pasa de 600 a 2000. Se mide con la ventana y sus casillas creadas, como después de la primera pelea:
  -- 1 615 KB, y la 1.7.2 igual medida da 1 569. Antes daba ~130 porque aquí nunca hay pelea; ahora se crean al entrar)
  -- (1.8.3: Alfa_Rutas pasa de 2000 a 2100. Pasó a 2001 con «Listo para el 40», el aviso de juntar en el camino y el menú de la flecha)
  Alfa_Nucleo = 3600, Alfa_Bienvenida = 7000, Alfa_Inicio = 400, Alfa_Rutas = 2100, Alfa_Lya = 900, Alfa_Manada = 400,
  Alfa_Pesca = 500, Alfa_Bolsas = 2000, Alfa_Builds = 700, Alfa_Combate = 2100, Alfa_Comercio = 600, Alfa_Comodidades = 3900,
  Alfa_Curacion = 700, Alfa_Enciclopedia = 400, Alfa_Mazmorras = 500, Alfa_Mundo = 680, Alfa_Recoleccion = 1100, Alfa_Vista = 300,
}
BANCO_MEMORIA = {}
PASO("15. Ningún módulo pasa su techo de memoria", function()
  local compartido = { [_G] = true, [Alfa] = true, [AlfaNucleo] = true, [AlfaNucleo.Kit] = true, [UIParent] = true }
  -- 1.5.0 (oleada 3, D): sin Polestar, lo que antes era «el motor» (compartido) es la base de
  -- Alfa (AlfaBase), su navegación (AlfaViaje, con la red de Alfa_Viajes) y los datos a pedido
  -- (AlfaDatos, con Alfa_Datos*): ningún módulo los guarda; el que los nombra no los paga.
  for _, n in ipairs({ "WorldFrame", "AlfaCapa", "AlfaDB", "AlfaNucleoDB", "AlfaCharDB", "AlfaNucleoCharDB", "Minimap", "DEFAULT_CHAT_FRAME",
      "AlfaBase", "AlfaViaje", "AlfaDatos" }) do
    local x = rawget(_G, n)
    if type(x) == "table" then compartido[x] = true end
  end
  if K.Raiz then compartido[K.Raiz()] = true end
  -- (y lo que entregan los paquetes de datos: las tablas locales donde AlfaDatos y AlfaViaje
  -- guardan su texto e índices; son los datos a pedido, no el estado de un módulo)
  local ALMACENES = { crudo = true, lineas = true, nLineas = true, anillos = true, ids = true, derivados = true, obj = true, red = true }
  for _, api in ipairs({ rawget(_G, "AlfaDatos"), rawget(_G, "AlfaViaje") }) do
    if type(api) == "table" then
      for _, f in pairs(api) do
        if type(f) == "function" then
          for i = 1, 60 do
            local nom, v = debug.getupvalue(f, i)
            if not nom then break end
            if ALMACENES[nom] and type(v) == "table" then compartido[v] = true end
          end
        end
      end
    end
  end
  compartido[string] = true
  compartido[table] = true
  compartido[math] = true
  for n in pairs(TECHOS) do compartido[NS_OF(n)] = true end
  compartido[NS_OF("Alfa")] = true
  -- 1.7.3: la ventana de las bolsas y sus casillas se crean unos segundos después de entrar (en la 1.7.2, al seleccionar al
  -- primer enemigo o en la primera pelea, que aquí no hay). Se mide en las dos como después de la primera pelea: todas creadas.
  local Vb = NS_OF("Alfa_Bolsas") and NS_OF("Alfa_Bolsas").Ventana
  if Vb and Vb.Preparar then Vb.Preparar(200) end
  local function medir(raiz, carpeta, comun)
    local visto = comun
    if not visto then
      visto = {}
      for k in pairs(compartido) do visto[k] = true end
      visto[raiz] = nil
    end
    local total, pila = 0, { raiz }
    while #pila > 0 do
      local x = table.remove(pila)
      if not visto[x] then
        visto[x] = true
        local t = type(x)
        if t == "string" then total = total + 25 + #x
        elseif t == "table" then
          total = total + 56
          -- 1.5.0: una tabla débil (__mode «k» o «v», como las del Kit que anotan
          -- cada marco pintado) no retiene lo que apunta: cuenta su lugar, no lo ajeno.
          local mt = debug.getmetatable(x)
          local modo = type(mt) == "table" and rawget(mt, "__mode") or nil
          local debilK = type(modo) == "string" and modo:find("k", 1, true) ~= nil
          local debilV = type(modo) == "string" and modo:find("v", 1, true) ~= nil
          for k, v in pairs(x) do
            total = total + 40
            -- (el padre de un marco no es del módulo: sus hijos sí)
            if k ~= "_parent" then
              if not debilK and (type(k) == "table" or type(k) == "string" or type(k) == "function") then pila[#pila + 1] = k end
              if not debilV and (type(v) == "table" or type(v) == "string" or type(v) == "function") then pila[#pila + 1] = v end
            end
          end

        elseif t == "function" then
          total = total + 40
          -- Solo las funciones de sus propios archivos (las del juego simulado,
          -- del motor o de otro módulo no son suyas).
          local info = debug.getinfo(x, "S")
          local suya = info and type(info.short_src) == "string" and info.short_src:find(carpeta, 1, true) == 1
          for i = 1, suya and 60 or 0 do
            local nom, v = debug.getupvalue(x, i)
            if not nom then break end
            if type(v) == "table" or type(v) == "string" or type(v) == "function" then pila[#pila + 1] = v end
          end
        end
      end
    end
    return total / 1024
  end
  local linea = {}
  for n, techo in pairs(TECHOS) do
    if LOADED[n] then
      local kb = medir(NS_OF(n), n .. string.char(92))
      BANCO_MEMORIA[n] = kb
      linea[#linea + 1] = ("%s=%.0f"):format(n:gsub("^Alfa_", ""), kb)
      REVISA(kb <= techo, ("%s guarda %.0f KB (su techo: %d KB)"):format(n, kb, techo))
    end
  end
  table.sort(linea)
  print("MEMORIA KB: " .. table.concat(linea, " "))
  -- (BANCO_MEMORIA_DESGLOSE=Alfa_Nucleo: lo que pesa cada cosa que cuelga de su espacio,
  -- cada una medida aparte; sirve para saber qué creció)
  local des = os and os.getenv and os.getenv("BANCO_MEMORIA_DESGLOSE")
  if des and LOADED[des] then
    -- (cada cosa paga lo que nadie antes nombró: en orden de nombre, suman el total)
    local ns, filas, claves = NS_OF(des), {}, {}
    local comun = {}
    for k in pairs(compartido) do comun[k] = true end
    comun[ns] = true
    for k in pairs(ns) do claves[#claves + 1] = k end
    table.sort(claves, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(claves) do
      local v = ns[k]
      if type(v) == "table" and not comun[v] then
        comun[v] = true
        for k2, v2 in pairs(v) do
          if type(v2) == "table" or type(v2) == "function" or type(v2) == "string" then
            filas[#filas + 1] = { tostring(k) .. "." .. tostring(k2), medir(v2, des .. string.char(92), comun) }
          end
        end
      elseif type(v) == "function" and not comun[v] then
        -- una función de sus archivos: lo que guardan sus valores de afuera, cosa por cosa
        comun[v] = true
        local info = debug.getinfo(v, "S")
        local suya = info and type(info.short_src) == "string" and info.short_src:find(des .. string.char(92), 1, true) == 1
        for i = 1, suya and 60 or 0 do
          local nom, u = debug.getupvalue(v, i)
          if not nom then break end
          if type(u) == "table" and not comun[u] then
            comun[u] = true
            for k2, v2 in pairs(u) do
              filas[#filas + 1] = { tostring(k) .. ":" .. nom .. "." .. tostring(k2), medir(v2, des .. string.char(92), comun) }
            end
          elseif type(u) == "function" or type(u) == "string" or type(u) == "table" then
            filas[#filas + 1] = { tostring(k) .. ":" .. nom, medir(u, des .. string.char(92), comun) }
          end
        end
      elseif type(v) == "string" then
        filas[#filas + 1] = { tostring(k), medir(v, des .. string.char(92), comun) }
      end
    end
    table.sort(filas, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(40, #filas) do print(("DESGLOSE %s %-36s %7.0f KB"):format(des, filas[i][1], filas[i][2])) end
  end
end)

-- 20. Una banda de 40 con todo prendido: cuánto tarda Alfa por cuadro.
PASO("20. En una banda de 40, Alfa no pasa su tope de ms por cuadro", function()
  local TOPE_MEDIO, TOPE_PEOR = 3, 8 -- ms del banco por cuadro (el peor: el promedio del peor grupo de 5 cuadros)
  local CLASES = { "WARRIOR", "PRIEST", "MAGE", "DRUID", "ROGUE", "HUNTER", "WARLOCK", "SHAMAN", "PALADIN" }
  local orig = {}
  for _, k in ipairs({ "IsInRaid", "IsInGroup", "GetNumGroupMembers", "UnitExists", "UnitName", "UnitClass", "UnitHealth", "UnitHealthMax",
    "UnitPower", "UnitPowerMax", "UnitIsConnected", "UnitInRange", "UnitIsDeadOrGhost", "UnitGroupRolesAssigned", "InCombatLockdown",
    "UnitAffectingCombat", "GetRaidRosterInfo", "UnitGUID", "UnitIsUnit", "UnitLevel" }) do orig[k] = rawget(_G, k) end
  local function idx(u) return type(u) == "string" and tonumber(u:match("^raid(%d+)$")) end
  local vida = {}
  IsInRaid = function() return true end
  IsInGroup = function() return true end
  GetNumGroupMembers = function() return 40 end
  UnitExists = function(u) local i = idx(u) if i then return i <= 40 end return orig.UnitExists(u) end
  UnitName = function(u) local i = idx(u) if i then return "Lobo" .. i, nil end return orig.UnitName(u) end
  UnitClass = function(u) local i = idx(u) if i then local c = CLASES[(i % #CLASES) + 1] return c, c, 1 end return orig.UnitClass(u) end
  UnitHealth = function(u) local i = idx(u) if i then return vida[i] or 100 end return 100 end
  UnitHealthMax = function() return 100 end
  UnitPower = function() return 50 end
  UnitPowerMax = function() return 100 end
  UnitIsConnected = function() return true end
  UnitInRange = function() return true, true end
  UnitIsDeadOrGhost = function() return false end
  UnitGroupRolesAssigned = function(u) local i = idx(u) if i and i <= 2 then return "TANK" elseif i and i <= 10 then return "HEALER" end return "DAMAGER" end
  UnitGUID = function(u) local i = idx(u) if i then return "Player-1-" .. string.format("%04d", i) end return orig.UnitGUID(u) end
  UnitIsUnit = function(a, b) return a == b end
  UnitLevel = function() return 60 end
  GetRaidRosterInfo = function(i) if i > 40 then return nil end local c = CLASES[(i % #CLASES) + 1] return "Lobo" .. i, 0, math.ceil(i / 5), 60, c, c, "Molten Core", true, false, nil, false end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  RUN_TIMERS(5)
  local pelea = true
  InCombatLockdown = function() return pelea end
  UnitAffectingCombat = function() return pelea end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local tiempos = {}
  -- (os.clock mide de a milisegundo: se toman grupos de 5 cuadros)
  local t0 = os.clock()
  for c = 1, 60 do
    if c % 5 == 1 then t0 = os.clock() end
    for i = 1, 40 do
      vida[i] = 40 + ((i * 7 + c * 13) % 60)
      FIRE_EVENT("UNIT_HEALTH", "raid" .. i)
      if (i + c) % 3 == 0 then FIRE_EVENT("UNIT_AURA", "raid" .. i, { isFullUpdate = false }) end
      if (i + c) % 4 == 0 then FIRE_EVENT("UNIT_POWER_UPDATE", "raid" .. i, "MANA") end
    end
    RATON_ADELANTAR(1 / 60, nil, true)
    if c % 5 == 0 then tiempos[#tiempos + 1] = (os.clock() - t0) * 1000 / 5 end
  end
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  table.sort(tiempos)
  local suma = 0
  for _, t in ipairs(tiempos) do suma = suma + t end
  local medio, peor = suma / #tiempos, tiempos[#tiempos]
  print(("BANDA 40: %.2f ms por cuadro de media, %.2f ms el peor grupo (60 cuadros)"):format(medio, peor))
  REVISA(medio <= TOPE_MEDIO, ("en banda Alfa tarda %.2f ms por cuadro de media (tope %d)"):format(medio, TOPE_MEDIO))
  REVISA(peor <= TOPE_PEOR, ("en banda el peor cuadro tardó %.2f ms (tope %d)"):format(peor, TOPE_PEOR))
  for k, v in pairs(orig) do _G[k] = v end
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  RUN_TIMERS(3)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
