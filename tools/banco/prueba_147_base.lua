-- Prueba de la 1.4.7: la base propia de Alfa (motor/Alfa/Base, AlfaBase).
--
-- Alfa deja de colgarse del núcleo de Polestar: eventos, mensajes, ajustes,
-- comandos y tiempos son de Alfa, y el motor corre encima (Base/Puente.lua).
-- Lo que no puede cambiar para el jugador: un evento no se reparte dos veces,
-- un error de un módulo no deja sin su turno a los demás, el motor y Alfa
-- oyen los mismos mensajes y guardan en el mismo lugar, lo igual a fábrica no
-- se guarda, «Deshacer» sigue andando, /alfa con Alfa oculto se comporta igual
-- y con la interfaz de mando no se registra /alfa. Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.4.7 base")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = rawget(_G, "AlfaBase")

-- Corre fn con el manejador de errores del juego cambiado por uno que solo
-- cuenta (los errores a propósito no son fallas del banco). -> los errores
local function sinManejador(fn)
  local antes = geterrorhandler
  local vistos = {}
  geterrorhandler = function() return function(e) vistos[#vistos + 1] = tostring(e) end end
  local ok, e = pcall(fn)
  geterrorhandler = antes
  if not ok then error(e, 0) end
  return vistos
end

PASO("la base existe y N tiene su API", function()
  REVISA(type(B) == "table", "no hay AlfaBase: la base propia no cargó")
  if type(B) ~= "table" then return end
  for _, nombre in ipairs(B.API) do
    REVISA(N[nombre] ~= nil and N[nombre] == B[nombre], "N." .. nombre .. " no es AlfaBase." .. nombre)
  end
  for _, nombre in ipairs({ "Evento", "QuitarEvento", "Escuchar", "Soltar", "Emitir", "Ajuste", "PonerAjuste",
      "Fabrica", "AjusteDeFabrica", "RestablecerAjustes", "BaseAjustes", "CuentaNueva", "PersonajeNuevo",
      "AlCargar", "AlConectar", "Conectado", "Comando", "CorrerComando", "Despues", "Temporizador", "Pagina",
      "LineasObjeto", "LineasUnidad", "LineasObjetoMundo", "ClicObjeto", "AgregarLinea", "Escribir", "Sonido",
      "Comillas", "NombreReputacion", "NombreCalidad", "Oculto", "Ocultar", "OcultoConFlecha", "Protegido",
      "LlamarProtegido" }) do
    REVISA(type(N[nombre]) == "function", "falta N." .. nombre)
  end
  REVISA(type(N.DISCORD) == "string" and N.DISCORD:find("discord.gg", 1, true), "falta N.DISCORD")
  -- El motor corre encima de la base: los mismos nombres.
  REVISA(A.On == B.Escuchar and A.Fire == B.Emitir and A.Get == B.Ajuste and A.Set == B.PonerAjuste,
    "el motor no usa el bus o los ajustes de la base (Puente.lua)")
  REVISA(A.RegisterEvent == B.Evento and A.OnLogin == B.AlConectar and A.RegisterCommand == B.Comando,
    "el motor no usa los eventos, la entrada o los comandos de la base")
  REVISA(A.RegisterOptions == B.Pagina, "las páginas del motor no van al registro de la base")
  REVISA(A.Hooks and A.Hooks.ItemLines == B.LineasObjeto, "los ganchos de los globos del motor no son los de la base")
  REVISA(N.Conectado() == true and A.IsLoggedIn() == true, "después de entrar, N.Conectado() no dice que sí")
end)

PASO("un evento: sin repetir, y el que no existe da false", function()
  local veces = 0
  local function f() veces = veces + 1 end
  REVISA(N.Evento("PLAYER_TARGET_CHANGED", f) == true, "N.Evento no aceptó un evento que existe")
  REVISA(N.Evento("PLAYER_TARGET_CHANGED", f) == true, "registrar dos veces la misma función no dijo true")
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(veces == 1, "la misma función registrada dos veces corrió " .. veces .. " veces")
  REVISA(N.QuitarEvento("PLAYER_TARGET_CHANGED", f) == true, "N.QuitarEvento no la encontró")
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(veces == 1, "una función quitada siguió oyendo el evento")
  BANCO_EVENTOS_DESCONOCIDOS = { ALFA_EVENTO_QUE_NO_EXISTE = true }
  local ok, r = pcall(N.Evento, "ALFA_EVENTO_QUE_NO_EXISTE", f)
  BANCO_EVENTOS_DESCONOCIDOS = nil
  REVISA(ok and r == false, "un evento que el cliente no conoce debía dar false (dio " .. tostring(r) .. ")")
  -- Y el del motor, igual (es el mismo).
  BANCO_EVENTOS_DESCONOCIDOS = { ALFA_EVENTO_QUE_NO_EXISTE = true }
  local ok2, r2 = pcall(A.RegisterEvent, "ALFA_EVENTO_QUE_NO_EXISTE", f)
  BANCO_EVENTOS_DESCONOCIDOS = nil
  REVISA(ok2 and r2 == false, "ns.RegisterEvent de un evento desconocido debía dar false")
end)

PASO("un error en un oyente no corta a los demás (eventos y mensajes)", function()
  local despues = 0
  local function malo() error("error a propósito de prueba_147") end
  local function bueno() despues = despues + 1 end
  N.Evento("PLAYER_FOCUS_CHANGED", malo)
  N.Evento("PLAYER_FOCUS_CHANGED", bueno)
  local errores = sinManejador(function() FIRE_EVENT("PLAYER_FOCUS_CHANGED") end)
  REVISA(despues == 1, "el oyente que va después de uno con error no corrió")
  REVISA(#errores == 1 and errores[1]:find("a propósito", 1, true), "el error no llegó al manejador del juego una vez")
  N.QuitarEvento("PLAYER_FOCUS_CHANGED", malo)
  N.QuitarEvento("PLAYER_FOCUS_CHANGED", bueno)
  -- El mismo error otra vez enseguida: se anota, pero no se repite en el manejador.
  local h1 = N.Escuchar("ALFA_PRUEBA_147", malo)
  local h2 = N.Escuchar("ALFA_PRUEBA_147", bueno)
  local otra = sinManejador(function() N.Emitir("ALFA_PRUEBA_147") end)
  REVISA(despues == 2, "un mensaje no llegó al oyente que va después de uno con error")
  REVISA(#otra == 0, "el mismo error en menos de 30 s volvió a salir en el manejador (" .. #otra .. ")")
  N.Soltar(h1) N.Soltar(h2)
  -- N.Protegido y N.LlamarProtegido
  local corrio = false
  local e2 = sinManejador(function()
    N.Protegido(function() error("otro error a propósito de prueba_147") end)()
    N.LlamarProtegido(function(x) corrio = x end, true)
  end)
  REVISA(#e2 == 1, "N.Protegido no pasó su error al manejador")
  REVISA(corrio == true, "N.LlamarProtegido no corrió con sus argumentos")
  REVISA(N.Protegido(nil) == nil, "N.Protegido(nil) debía dar nil")
end)

PASO("quitar un oyente mientras se reparte", function()
  local orden = {}
  local fa, fb, fc
  fb = function() orden[#orden + 1] = "b" end
  fc = function() orden[#orden + 1] = "c" end
  fa = function() orden[#orden + 1] = "a"; N.QuitarEvento("PLAYER_TARGET_CHANGED", fb); N.QuitarEvento("PLAYER_TARGET_CHANGED", fa) end
  N.Evento("PLAYER_TARGET_CHANGED", fa)
  N.Evento("PLAYER_TARGET_CHANGED", fb)
  N.Evento("PLAYER_TARGET_CHANGED", fc)
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(table.concat(orden, ",") == "a,c", "quitar durante el reparto: salió " .. table.concat(orden, ",") .. " (debía ser a,c)")
  orden = {}
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(table.concat(orden, ",") == "c", "después del reparto siguen los quitados: " .. table.concat(orden, ","))
  N.QuitarEvento("PLAYER_TARGET_CHANGED", fc)
  -- Lo mismo con mensajes.
  local visto = {}
  local hb
  local ha = N.Escuchar("ALFA_PRUEBA_147B", function() visto[#visto + 1] = "a"; N.Soltar(hb) end)
  hb = N.Escuchar("ALFA_PRUEBA_147B", function() visto[#visto + 1] = "b" end)
  local hc = N.Escuchar("ALFA_PRUEBA_147B", function() visto[#visto + 1] = "c" end)
  N.Emitir("ALFA_PRUEBA_147B")
  REVISA(table.concat(visto, ",") == "a,c", "soltar durante un mensaje: salió " .. table.concat(visto, ","))
  REVISA(B.CuantosEnMensaje("ALFA_PRUEBA_147B") == 2, "el soltado no se limpió al terminar el reparto")
  N.Soltar(ha) N.Soltar(hc)
end)

PASO("un mensaje de N llega al motor y uno del motor llega a N", function()
  local delMotor, deN = nil, nil
  local h1 = A.On("ALFA_PRUEBA_147C", function(x) delMotor = x end)
  local h2 = N.Escuchar("ALFA_PRUEBA_147C", function(x) deN = x end)
  N.Emitir("ALFA_PRUEBA_147C", 1)
  REVISA(delMotor == 1 and deN == 1, "N.Emitir no llegó a ns.On (o a N.Escuchar)")
  A.Fire("ALFA_PRUEBA_147C", 2)
  REVISA(delMotor == 2 and deN == 2, "ns.Fire no llegó a N.Escuchar (o a ns.On)")
  A.Off(h1) N.Soltar(h2)
  N.Emitir("ALFA_PRUEBA_147C", 3)
  REVISA(delMotor == 2 and deN == 2, "soltar (ns.Off / N.Soltar) no dejó de escuchar")
end)

PASO("lo igual a fábrica no se guarda, y es el mismo registro que el del motor", function()
  N.Fabrica("prueba147", { a = 5, t = { 1, 2 } })
  local cambios = {}
  local h = N.Escuchar("SETTING_CHANGED", function(ruta, v) if ruta == "prueba147.a" then cambios[#cambios + 1] = v end end)
  REVISA(N.Ajuste("prueba147.a") == 5 and A.Get("prueba147.a") == 5, "el valor de fábrica no se lee igual por N y por el motor")
  REVISA(N.AjusteDeFabrica("prueba147.a") == 5 and A.GetDefault("prueba147.a") == 5, "N.AjusteDeFabrica no da el de fábrica")
  N.PonerAjuste("prueba147.a", 6)
  local s = N.BaseAjustes().settings
  REVISA(s.prueba147 and s.prueba147.a == 6, "un valor distinto al de fábrica no se guardó")
  REVISA(A.Get("prueba147.a") == 6, "el motor no ve lo que guardó N")
  A.Set("prueba147.a", 5)
  REVISA(not (s.prueba147 and s.prueba147.a ~= nil), "un valor igual al de fábrica se guardó (debe borrarse)")
  REVISA(cambios[1] == 6 and cambios[2] == 5, "SETTING_CHANGED no avisó la ruta y el valor de ahora")
  N.PonerAjuste("prueba147.a", 9)
  N.RestablecerAjustes("prueba147")
  REVISA(N.Ajuste("prueba147.a") == 5, "N.RestablecerAjustes(sección) no volvió a fábrica")
  REVISA(N.BaseAjustes() == AlfaDB and A.DB() == AlfaDB, "N.BaseAjustes / ns.DB no son AlfaDB")
  REVISA(type(N.CuentaNueva()) == "boolean" and N.CuentaNueva() == A.IsNewAccount(), "N.CuentaNueva y ns.IsNewAccount no dicen lo mismo")
  N.Soltar(h)
end)

PASO("un cambio hecho con la ventana abierta se puede deshacer", function()
  local O = A.UI and A.UI.Options
  REVISA(O and O.Deshacer, "no hay ventana de Alfa")
  if not (O and O.Deshacer) then return end
  A.Fire("SHOW_OPTIONS", "bienvenida") RUN_TIMERS(1)
  local f = O.frame or rawget(_G, "AlfaOptions")
  REVISA(f and f:IsShown(), "la ventana de Alfa no se abrió")
  O.OlvidarDeshacer()
  local pj = N.PidioJugador
  N.PidioJugador = function() return true end
  -- Por la base (N.PonerAjuste), no solo por ns.Set: también cuenta.
  N.PonerAjuste("prueba147.a", 7)
  N.PidioJugador = pj
  RUN_TIMERS(1)
  REVISA(O.PuedeDeshacer(), "un cambio que pidió el jugador con la ventana abierta no quedó para deshacer")
  REVISA(O.Deshacer() == 1, "Deshacer no devolvió el ajuste")
  REVISA(N.Ajuste("prueba147.a") == 5, "Deshacer no lo dejó como estaba (" .. tostring(N.Ajuste("prueba147.a")) .. ")")
  REVISA(not O.PuedeDeshacer(), "deshacer volvió a anotar su propio cambio")
  -- Restablecer todo (ns.ResetSettings sin sección) sigue siendo el de la ventana.
  REVISA(A.ResetSettings == B.RestablecerAjustes, "ns.ResetSettings no es el de la base")
  if f then f:Hide() end
end)

PASO("un comando callado no muestra a Alfa oculto; uno normal sí", function()
  local oculto = true
  local hidden, setHidden = A.Hidden, A.SetHidden
  A.Hidden = function() return oculto end
  A.SetHidden = function(v) oculto = v and true or false end
  local corrio = {}
  N.Comando("prueba147callado", function(resto) corrio.callado = resto end, "prueba", true)
  N.Comando("Prueba147Normal", function(resto) corrio.normal = resto end, "prueba")
  local ok, e = pcall(function()
    REVISA(N.Oculto() == true, "N.Oculto() no lee lo oculto del motor")
    N.CorrerComando("prueba147callado hola")
    REVISA(corrio.callado == "hola", "el comando callado no corrió con su resto")
    REVISA(oculto == true, "un comando callado mostró a Alfa oculto")
    N.CorrerComando("  PRUEBA147NORMAL   uno dos  ")
    REVISA(corrio.normal == "uno dos", "el comando (con mayúsculas y espacios) no corrió con su resto: " .. tostring(corrio.normal))
    REVISA(oculto == false, "un comando normal con Alfa oculto no lo mostró")
  end)
  A.Hidden, A.SetHidden = hidden, setHidden
  if not ok then error(e, 0) end
  -- La lista de /alfa comandos sale de la base.
  local esta = false
  for _, c in ipairs(N.ListaDeComandos()) do if c.nombre == "prueba147normal" then esta = true end end
  REVISA(esta, "N.ListaDeComandos no tiene un comando registrado")
  REVISA(N.Comandos.Existe("prueba147callado"), "/alfa comandos no ve un comando registrado con N.Comando")
  -- /alfa solo abre o cierra la ventana (el gancho de Options.lua).
  local abrio = false
  local h = N.Escuchar("TOGGLE_OPTIONS", function() abrio = true end)
  N.CorrerComando("")
  N.Soltar(h)
  REVISA(abrio, "/alfa solo no abrió la ventana")
  local O = A.UI and A.UI.Options
  local f = O and O.frame
  if f and f.Hide then f:Hide() end
  -- Un comando que no existe: lo dice Alfa (Comandos.lua), sin correr nada.
  N.Comandos.ultimo = nil
  N.CorrerComando("prueba147noexiste")
  REVISA(type(N.Comandos.ultimo) == "string" and N.Comandos.ultimo:find("prueba147noexiste", 1, true),
    "un comando desconocido no dijo «No conozco…»")
end)

PASO("con la interfaz de mando no se registra /alfa", function()
  REVISA(SlashCmdList.ALFA == B.CorrerComando and SLASH_ALFA1 == "/alfa", "/alfa no es el de la base")
  local enum = rawget(_G, "Enum")
  local estilo = rawget(_G, "C_InputInterfaceStyle")
  local tipo = type(enum) == "table" and rawget(enum, "InputDeviceInterfaceType")
  if type(enum) ~= "table" then Enum = {} end
  rawset(Enum, "InputDeviceInterfaceType", { KeyboardAndMouse = 0, Gamepad = 1 })
  C_InputInterfaceStyle = { GetCurrentStyle = function() return 1 end }
  local slash, lista = SLASH_ALFA1, SlashCmdList.ALFA
  SLASH_ALFA1, SlashCmdList.ALFA = nil, nil
  local mando = B.LeerMando()
  local puso = B.PonerBarra(mando)
  REVISA(mando == true, "la base no reconoce la interfaz de mando")
  -- (rawget: en el banco un global que no existe da un comodín)
  REVISA(puso == false and rawget(_G, "SLASH_ALFA1") == nil and rawget(SlashCmdList, "ALFA") == nil,
    "con la interfaz de mando se registró /alfa")
  -- Teclado y ratón: sí.
  C_InputInterfaceStyle = { GetCurrentStyle = function() return 0 end }
  REVISA(B.LeerMando() == false, "con teclado y ratón la base cree que hay mando")
  rawset(Enum, "InputDeviceInterfaceType", tipo or nil)
  if type(enum) ~= "table" then Enum = enum end
  C_InputInterfaceStyle = estilo
  SLASH_ALFA1, SlashCmdList.ALFA = slash, lista
  REVISA(B.PonerBarra(false) == true and SlashCmdList.ALFA == B.CorrerComando, "no se pudo volver a poner /alfa")
end)

PASO("carga, entrada, tiempos y páginas", function()
  local ya = false
  N.AlCargar(function() ya = true end)
  REVISA(ya, "N.AlCargar después de cargar no corrió al momento")
  ya = false
  N.AlConectar(function() ya = true end)
  REVISA(ya, "N.AlConectar después de entrar no corrió al momento")
  local t = 0
  N.Despues(1, function() t = t + 1 end)
  local tm = N.Temporizador(1, function() t = t + 10 end)
  local tc = N.Temporizador(1, function() t = t + 100 end)
  tc:Cancel()
  RUN_TIMERS(2)
  REVISA(t == 11, "N.Despues / N.Temporizador no corrieron como debían (" .. t .. ")")
  local ok, err = N.Pagina({})
  REVISA(ok == false and err == "RegisterOptions: page must be a string", "N.Pagina no revisó la página: " .. tostring(err))
  local ok2, err2 = N.Pagina({ page = "Prueba 147", controls = { { kind = "toggle" } } })
  REVISA(ok2 == false and tostring(err2):find("needs a settings key", 1, true), "N.Pagina dejó pasar un control sin clave")
  REVISA(A.UI.Options and A.Widgets.OptionsRegistry == B.Paginas(), "la ventana no lee el registro de páginas de la base")
end)

PASO("los ganchos de los globos: un dueño, en orden, con su error aparte", function()
  local orden = {}
  REVISA(N.LineasObjeto("prueba147a", function() orden[#orden + 1] = "a" end), "N.LineasObjeto no registró")
  N.LineasObjeto("prueba147b", function() error("error a propósito en un globo") end)
  N.LineasObjeto("prueba147c", function(tt) orden[#orden + 1] = "c"; N.AgregarLinea(tt, "Prueba 147") end)
  N.LineasObjeto("prueba147a", function() orden[#orden + 1] = "a2" end) -- otra vez: se cambia en su lugar
  local tt = GameTooltip
  local errores = {}
  if tt and tt.ClearLines then tt:ClearLines() end
  errores = sinManejador(function() B.AlGloboObjeto(tt, { id = 6948 }) end)
  REVISA(table.concat(orden, ",") == "a2,c", "los globos no corrieron en orden de registro: " .. table.concat(orden, ","))
  REVISA(#errores == 1, "el error de un dueño no se avisó una vez")
  N.LineasObjeto("prueba147a", nil) N.LineasObjeto("prueba147b", nil) N.LineasObjeto("prueba147c", nil)
  local clic
  N.ClicObjeto("prueba147", function(enlace, id) clic = id end)
  B.AlClicObjeto("|cffffffff|Hitem:6948::::::::1:::::::|h[Piedra]|h|r")
  REVISA(clic == 6948, "N.ClicObjeto no recibió el clic con su id")
  N.ClicObjeto("prueba147", nil)
  REVISA(N.Comillas("Mi misión") ~= "Mi misión" and N.Comillas("«ya»") == "«ya»", "N.Comillas no puso (o repitió) las comillas")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
