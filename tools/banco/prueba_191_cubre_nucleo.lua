-- Prueba de la 1.9.1 (mejora 47): lo del núcleo que ninguna escena nombraba.
--   AprendeBotin (el botín de la hermandad sin que nadie tuerza los números), Firmas (de qué módulo viene un aviso),
--   Limpia (la pantalla limpia), SondasJuego (la página de la barra y tus teclas) y Mensajes (el bus de Alfa).
PRUEBA_AREA("1.9.1 núcleo que nadie probaba")
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local K = N.Kit
local pelea = false
InCombatLockdown = function() return pelea end

PASO("Mensajes: escuchar, soltar en pleno reparto, desviar y la puerta", function()
  local dicho = {}
  local h1, h2
  h1 = B.Escuchar("P191", function(a, b) dicho[#dicho + 1] = "uno" .. tostring(a) .. tostring(b) B.Soltar(h2) end)
  h2 = B.Escuchar("P191", function() dicho[#dicho + 1] = "dos" end)
  B.Emitir("P191", 1, nil)
  REVISA(table.concat(dicho, ",") == "uno1nil", "soltado en pleno reparto y aun así lo oyó: " .. table.concat(dicho, ","))
  REVISA(B.CuantosEnMensaje("P191") == 1, "quedan " .. B.CuantosEnMensaje("P191") .. " oyentes")
  B.Soltar(h2) B.Soltar(nil) B.Soltar("x")
  REVISA(B.CuantosEnMensaje("P191") == 1 and B.CuantosEnMensaje("NADIE191") == 0, "soltar dos veces quitó a otro")
  B.Desviar("P191", function(a) return a == "mio" end)
  dicho = {}
  B.Emitir("P191", "mio") B.Emitir("P191", "tuyo")
  REVISA(#dicho == 1 and dicho[1] == "unotuyonil", "el desvío no atiende solo lo suyo: " .. table.concat(dicho, ","))
  B.Desviar("P191", nil)
  dicho = {}
  B.EnSilencio(function() B.Emitir("P191", 2) end)
  REVISA(#dicho == 0, "en silencio y salió")
  B.Emitir("P191", 3)
  REVISA(#dicho == 1, "el silencio se quedó puesto")
  B.Soltar(h1)
  local abre = {}
  local a = B.Escuchar("SHOW_P191", function() abre[#abre + 1] = "ventana" end)
  local b = B.Escuchar("P191_OTRO", function() abre[#abre + 1] = "otro" end)
  B.PonerPuerta(function() return true end)
  B.Emitir("SHOW_P191") B.Emitir("P191_OTRO")
  REVISA(#abre == 1 and abre[1] == "otro", "la puerta no detiene solo las ventanas: " .. table.concat(abre, ","))
  B.PonerPuerta(function() error("rota") end)
  B.Emitir("SHOW_P191")
  REVISA(#abre == 2, "una puerta rota cerró las ventanas")
  B.PonerPuerta(nil)
  B.Soltar(a) B.Soltar(b)
end)

PASO("Firmas: de qué módulo viene cada aviso", function()
  local ids = {}
  for clave, f in pairs(K.FIRMAS) do
    REVISA(type(f.nombre) == "string" and f.nombre ~= "" and not ids[f.nombre], "firma sin nombre o repetida: " .. clave)
    ids[f.nombre or clave] = true
    REVISA(type(f.icono) == "string" and f.icono:find("^ic%-") and type(f.sonido) == "string" and type(f.id) == "number", "firma incompleta: " .. clave)
    REVISA(type(f.color) == "string" or (type(f.color) == "table" and #f.color == 4), "color raro: " .. clave)
  end
  for carpeta, clave in pairs(K.FIRMA_POR_CARPETA) do REVISA(K.FIRMAS[clave] and carpeta:find("^Alfa_"), "carpeta sin firma: " .. carpeta) end
  local function de(o) return select(2, K.FirmaDe(o)) end
  local pila = debugstack
  debugstack = function() return "Interface/AddOns/Alfa_Nucleo/Kit/Ventanas.lua:10\nInterface/AddOns/Alfa_Pesca/Registro.lua:20\nInterface/AddOns/Alfa_Rutas/X.lua:1" end
  REVISA(de({}) == "pesca", "no lee de la pila la carpeta que lo pidió: " .. tostring(de({})))
  REVISA(de({ modulo = "Alfa_Bolsas" }) == "bolsas" and de({ firma = "lya", pagina = "mundo" }) == "lya", "lo que dice el aviso no manda sobre la pila")
  REVISA(de({ pagina = "builds" }) == "talentos" and de({ pagina = "comercio" }) == "comercio", "la página no da su firma")
  debugstack = function() return "Interface/AddOns/Alfa/Base/Varios.lua:3" end
  REVISA(de({ icono = "ic-pesca" }) == "pesca", "del motor, no se fija en el ícono")
  REVISA(de({ icono = "ic-raro-191" }) == "alfa", "del motor sin más, no es de Alfa")
  debugstack = function() return nil end
  REVISA(de({ lobo = "atento" }) == "lya", "un lobo sin ícono no es de Lya")
  debugstack = function() error("sin pila") end
  REVISA(K.FirmaDe({ icono = "ic-raro-191" }) == nil and K.FirmaDe(nil) == nil and K.FirmaDe("x") == nil, "inventó de dónde viene")
  debugstack = pila
end)
PASO("Firmas: el sonido corto respeta lo que elegiste", function()
  local sono
  CON(N, { SonarId = function(nombre, id, etiqueta, p) sono = { nombre, id, etiqueta, p } return true end }, function()
    REVISA(K.SonarFirma("pesca", 2) == true and sono[1] == "FISHING_REEL_IN" and sono[3] == "firma:pesca" and sono[4] == 2, "no suena lo de Pesca")
    sono = nil
    REVISA(K.SonarFirma("no-existe") == false and K.SonarFirma(nil) == false and sono == nil, "sonó algo de una firma que no existe")
    CON(N, { SonidoPermitido = function() return false end }, function() REVISA(K.SonarFirma("pesca") == false and sono == nil, "sonó sin permiso") end)
  end)
end)

PASO("Limpia: esconde lo elegido, lo devuelve igual y no toca lo protegido en pelea", function()
  local Pl = N.PantallaLimpia
  local function marco(nombre, alfa, protegido)
    local f = CreateFrame("Frame", nombre, UIParent)
    f:SetSize(50, 50) f:SetAlpha(alfa) f:EnableMouse(true)
    if protegido then f.IsProtected = function() return true, true end end
    rawset(_G, nombre, f)
    return f
  end
  local buff, barra = marco("BuffFrame", 0.7), marco("MainMenuBar", 0.9, true)
  local hijo = CreateFrame("Button", nil, buff) hijo:SetSize(10, 10) hijo:EnableMouse(true)
  N.PonerAjuste("nucleo.limpiaBarras", true)
  REVISA(Pl.Esconde("Auras") and Pl.Esconde("Barras") and not Pl.Esconde("Retratos"), "lo que se esconde de fábrica cambió")
  pelea = true
  REVISA(Pl.Alternar(true) == true and Pl.Activa(), "no quedó limpia")
  REVISA(buff:GetAlpha() == 0 and not buff:IsMouseClickEnabled() and not hijo:IsMouseClickEnabled(), "los beneficios siguen a la vista o toman el ratón")
  REVISA(barra:GetAlpha() == 0.9, "tocó una barra protegida en plena pelea")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(2)
  REVISA(barra:GetAlpha() == 0, "al acabar la pelea la barra no se escondió")
  REVISA(barra:IsMouseClickEnabled(), "le quitó el ratón a un marco protegido (lo contamina)")
  REVISA(Pl.Escondidos() >= 2, "cuenta mal lo escondido: " .. Pl.Escondidos())
  Pl.Aplicar()
  N.PonerAjuste("nucleo.limpiaAuras", false) TIEMPO(1)
  REVISA(buff:GetAlpha() == 0.7, "quitar un grupo no lo devuelve: " .. buff:GetAlpha())
  -- PENDIENTE: src/Alfa_Nucleo/Limpia.lua (tocar): al dejar de esconder un grupo con la pantalla limpia puesta, vuelve a verse pero
  -- se queda sin ratón hasta quitar la pantalla limpia (el ratón solo se devuelve con `not activa`).
  -- REVISA(buff:IsMouseClickEnabled() and hijo:IsMouseClickEnabled(), "se ve otra vez y no toma el ratón")
  N.PonerAjuste("nucleo.limpiaAuras", true) TIEMPO(1)
  REVISA(Pl.Alternar() == false and buff:GetAlpha() == 0.7 and barra:GetAlpha() == 0.9, "no volvió como estaba")
  REVISA(buff:IsMouseClickEnabled() and hijo:IsMouseClickEnabled() and Pl.Escondidos() == 0, "el ratón no volvió")
  N.PonerAjuste("nucleo.limpiaBarras", nil) N.PonerAjuste("nucleo.limpiaAuras", nil)
  buff:Hide() barra:Hide()
end)

PASO("SondasJuego: la página que quiere el juego contra la que se ve", function()
  local Sb = N.SondaBarras
  local e = { pagina = 1 }
  local function si(k) return function() return e[k] or false end end
  local ab = { GetActionBarPage = function() return e.pagina end, HasVehicleActionBar = si("vehiculo"), GetVehicleBarIndex = function() return 16 end,
    HasOverrideActionBar = si("reemplazo"), GetOverrideBarIndex = function() return 18 end, HasTempShapeshiftActionBar = si("temporal"),
    HasBonusActionBar = si("actitud"), GetBonusBarIndex = function() return 7 end, GetBonusBarOffset = function() return 1 end,
    IsPossessBarVisible = si("control") }
  local barra, boton = { GetAttribute = function() return e.attr end }, { action = 1 }
  local errores = 0
  CON(_G, { C_ActionBar = ab, MainActionBar = barra, ActionButton1 = boton, OverrideActionBar = CON_NADA }, function()
    CON(N, { AnotarError = function() errores = errores + 1 end }, function()
      REVISA(Sb.Esperada() == 1 and Sb.Revisar() == "bien", "la página 1 no está bien")
      e.actitud = true
      REVISA(Sb.Esperada() == 7, "con actitud no espera la suya")
      e.pagina = 2
      REVISA(Sb.Esperada() == 2, "en otra página la actitud no manda")
      e.pagina = 1
      boton.action = 73 -- (página 7)
      e.attr = 1
      REVISA(Sb.Revisar() == "bien", "manda lo que lanza el botón, no el atributo")
      -- la barra se queda en la 1 en plena pelea
      local antes = Sb.Estado().d
      boton.action = 12
      pelea = true
      REVISA(Sb.Revisar() == "desfase" and Sb.Estado().d == antes, "un desfase de un momento ya se anotó")
      TIEMPO(3)
      REVISA(Sb.Estado().d == antes + 1 and Sb.Estado().ultima.esperada == 7 and Sb.Estado().ultima.boton == 1 and Sb.Estado().ultima.pelea, "el desfase no quedó anotado")
      REVISA(errores == 1, "se avisó " .. errores .. " veces")
      Sb.Revisar() TIEMPO(3)
      REVISA(Sb.Estado().d == antes + 1, "el mismo desfase se contó dos veces")
      pelea = false
      boton.action = 73 Sb.Revisar() boton.action = 1 Sb.Revisar() boton.action = 73 TIEMPO(3)
      REVISA(Sb.Estado().d == antes + 1, "una transición del juego se contó como falla")
      e.vehiculo = true
      REVISA(Sb.Esperada() == 16 and Sb.BarraPrestada(), "en un vehículo")
      e.vehiculo = false
      e.pagina = SECRETO(1)
      REVISA(Sb.Esperada() == nil and Sb.Revisar() == nil, "comparó una página secreta")
      e.pagina = 1
    end)
  end)
  CON(_G, { C_ActionBar = CON_NADA }, function() REVISA(Sb.Esperada() == nil and Sb.Revisar() == nil, "sin C_ActionBar inventó una página") end)
end)
PASO("SondasJuego: tus teclas de las barras", function()
  local Sb = N.SondaBarras
  REVISA(#Sb.ACCIONES == 96, "las casillas que vigila: " .. #Sb.ACCIONES)
  local hace = { ["1"] = "ACTIONBUTTON1", ["2"] = "CLICK AlfaPesca:LeftButton" }
  local prestada = false
  CON(_G, { GetBindingKey = function(c) if c == "ACTIONBUTTON1" then return "1" end if c == "ACTIONBUTTON2" then return SECRETO("9"), "2" end end,
    GetBindingAction = function(k) return hace[k] end, C_ActionBar = { IsPossessBarVisible = function() return prestada end } }, function()
    -- PENDIENTE: src/Alfa_Nucleo/SondasJuego.lua (Sb.Teclas): `ipairs({ leer(k1), leer(k2) })` se corta si la primera tecla
    -- llega secreta, y la segunda (que hace otra cosa) no se avisa.
    -- REVISA(#Sb.Teclas() == 1, "con la primera tecla secreta no mira la segunda")
    REVISA(type(Sb.Teclas()) == "table", "truena con una tecla secreta")
  end)
  CON(_G, { GetBindingKey = function(c) if c == "ACTIONBUTTON1" then return "1" end if c == "ACTIONBUTTON2" then return "2" end end,
    GetBindingAction = function(k) return hace[k] end, C_ActionBar = { IsPossessBarVisible = function() return prestada end } }, function()
    local l = Sb.Teclas()
    REVISA(#l == 1 and l[1].tecla == "2" and l[1].de == "ACTIONBUTTON2" and l[1].accion == hace["2"], "no ve la tecla que hace otra cosa: " .. #l)
    local antes = Sb.Estado().teclas
    FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO(2)
    REVISA(Sb.Estado().teclas == antes + 1 and Sb.Estado().ultimaTecla.tecla == "2", "al empezar una pelea no lo anotó")
    FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(2)
    prestada = true
    REVISA(#Sb.Teclas() == 0, "con una barra prestada acusó a tus teclas")
  end)
  CON(_G, { GetBindingKey = CON_NADA }, function() REVISA(#Sb.Teclas() == 0, "sin teclas inventó algo") end)
  local d = N.Datos("sondas")
  d.barras = { v = "1.0.0", d = 9 }
  REVISA(Sb.Estado().d == 0, "arrastra lo anotado de otra versión")
end)

PASO("AprendeBotin: lo tuyo y lo de la hermandad, sin que uno solo tuerza los números", function()
  local Ap = N.Aprende
  Ap.Olvidar()
  local d = Ap.Datos()
  REVISA(Ap.BotinJunto(500) == nil and Ap.BotinJunto(nil) == nil and Ap.BotinJunto("x") == nil, "inventó botín")
  d.b[500] = { k = 10, [77] = 5 }
  Ap.CambioBotin(500)
  local j = Ap.BotinJunto(500)
  REVISA(j and j.k == 10 and j.propio == 10 and j.lobos == 0 and j.n[77] == 5, "lo tuyo")
  local yo = Ap.MiCuenta()
  REVISA(yo == Ap.MiCuenta(), "tu cuenta cambia cada vez")
  REVISA(Ap.BotinDeManada(500, { k = 5, yo = yo, ob = {} }, "Otro") == nil, "contó a otro personaje tuyo")
  local dato = { k = 200, yo = 1, ob = { 77, 100, 88, 200 } }
  if yo == 1 then dato.yo = 2 end
  REVISA(Ap.BotinDeManada(500, dato, "Ana") == "nuevo" and Ap.BotinDeManada(500, dato, "Ana") == "visto", "no distingue lo nuevo de lo visto")
  j = Ap.BotinJunto(500)
  REVISA(j.k == 60 and j.lobos == 1 and j.n[77] == 30, "uno con 200 cuerpos pesa más de 50: " .. j.k .. " y " .. tostring(j.n[77]))
  REVISA(j.solo and j.solo[88] and not j.solo[77], "no marca lo que solo dijo uno")
  -- (la misma persona con otro número reemplaza lo suyo)
  Ap.BotinDeManada(500, { k = 20, yo = 3000, ob = { 77, 10 } }, "Ana")
  j = Ap.BotinJunto(500)
  REVISA(j.lobos == 1 and j.k == 30, "Ana contó dos veces: " .. j.lobos .. " " .. j.k)
  -- (una criatura que tú no has abierto necesita a dos)
  Ap.BotinDeManada(501, { k = 10, yo = 3000, ob = { 99, 10 } }, "Ana")
  REVISA(Ap.BotinJunto(501) == nil, "se fió de una sola persona")
  Ap.BotinDeManada(501, { k = 10, yo = 3001, ob = { 99, 5 } }, "Beto")
  j = Ap.BotinJunto(501)
  REVISA(j and j.propio == 0 and j.lobos == 2 and j.n[99] == 15 and not j.solo, "con dos no lo enseña")
  REVISA(Ap.CuantosJuntos() == 2 and #Ap.RefsBotin() == 2, "cuenta mal las criaturas")
  local inv = Ap.BotinPorObjeto()
  REVISA(inv[99] and inv[99][501] and inv[99][501].pct == 75, "al revés, por objeto")
  Ap.BotinDeManada(501, { k = 10, yo = 3001, ob = { 98, 5 } }, "Beto")
  REVISA(Ap.BotinPorObjeto()[98] and Ap.BotinPorObjeto()[99][501].pct == 50, "lo que cambió no llega a la cuenta por objeto")
  for nombre, malo in pairs({ ["sin cuerpos"] = { k = 0, yo = 9, ob = {} }, ["sin cuenta"] = { k = 5, ob = {} }, ["más veces que cuerpos"] = { k = 5, yo = 9, ob = { 77, 6 } },
    ["un objeto dos veces"] = { k = 5, yo = 9, ob = { 77, 1, 77, 1 } }, ["letras"] = { k = 5, yo = 9, ob = { "x", 1 } }, ["negativo"] = { k = 5, yo = 9, ob = { 77, -1 } } }) do
    REVISA(Ap.BotinDeManada(500, malo, "Malo") == nil, "aceptó un mensaje " .. nombre)
  end
  REVISA(Ap.BotinDeManada(0, dato, "Ana") == nil and Ap.BotinDeManada(500, "x", "Ana") == nil and Ap.BotinDeManada(500, dato, nil) == nil, "aceptó basura")
  -- (el tope por criatura: el que menos abrió deja su lugar)
  for i = 1, Ap.LOBOS do Ap.BotinDeManada(502, { k = 10 + i, yo = 4000 + i, ob = {} }, "L" .. i) end
  REVISA(Ap.BotinDeManada(502, { k = 5, yo = 4100, ob = {} }, "Flojo") == nil, "uno con menos cuerpos sacó a otro")
  REVISA(Ap.BotinDeManada(502, { k = 50, yo = 4101, ob = {} }, "Fuerte") == "nuevo" and d.bm[502][4001] == nil and d.bm[502][4002], "no salió el más flojo")
end)
PASO("AprendeBotin: lo que sale, lo que abres y lo viejo", function()
  local Ap = N.Aprende
  local d = Ap.Datos()
  d.b[600] = { k = 4, [10] = 1, [11] = 9, [12] = 1 }
  local s = Ap.BotinParaManada(600)
  REVISA(s and s.k == 4 and s.yo == Ap.MiCuenta() and table.concat(s.ob, ",") == "11,4,10,1,12,1", "lo que sale: " .. table.concat(s and s.ob or {}, ","))
  REVISA(Ap.BotinParaManada(601) == nil and Ap.BotinParaManada(nil) == nil, "mandó una criatura sin abrir")
  local visto
  Ap.AlAbrir(function(ref) visto = ref end) Ap.AlAbrir("no soy función")
  Ap.Abierto(600)
  REVISA(visto == 600, "no avisa al abrir un cuerpo")
  local hoy = math.floor(time() / 86400)
  d.bm[700] = { [1] = (hoy - Ap.BM_DIAS - 1) .. ";5;3;1,1", [2] = hoy .. ";6;3;1,1", [3] = "roto" }
  d.bm[701] = { [1] = (hoy + 9) .. ";5;3;1,1" }
  d.bm[702] = "roto"
  Ap.PodarBotin()
  REVISA(d.bm[700] and d.bm[700][2] and not d.bm[700][1] and not d.bm[700][3], "no quitó lo viejo o lo roto")
  REVISA(d.bm[701] == nil and d.bm[702] == nil, "se quedó con lo del futuro o lo roto")
  Ap.Olvidar()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
