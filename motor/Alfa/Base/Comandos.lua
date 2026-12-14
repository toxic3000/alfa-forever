-- Alfa - Base: el comando /alfa y sus subcomandos (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Comando(nombre, fn, ayuda, callado)   /alfa <nombre> <resto> -> fn(resto)
--       callado: un comando que solo escribe o cambia algo; cualquier otro,
--       escrito con Alfa oculto, primero lo muestra (pides ver algo).
--   N.CorrerComando(texto, caja)            como si lo escribieras tras /alfa (1.7.7: caja = la del chat
--                                           donde se escribió; la respuesta sale en esa pestaña)
--   N.ListaDeComandos() -> { { nombre, ayuda }, ... }   en el orden en que se registraron
--   B.AntesDeComando(fn)                    fn(nombre, resto, texto) antes de cada
--       comando (nombre en minúsculas, "" con /alfa solo). Devuelve true: lo
--       atendió fn y no sigue; una función: se llama cuando el comando termina.
--       El último registrado corre primero (como quien envuelve a los demás).
--
-- /alfa solo: TOGGLE_FRAME. /alfa help: la lista. /rl recarga la interfaz.
-- Con la interfaz de mando (C_InputInterfaceStyle) no se registra ninguno: el
-- cuadro de chat llama al comando y luego se cierra con su contaminación, y las
-- acciones del mando quedan bloqueadas. Entonces Alfa se abre por su botón y sus teclas.

local B = AlfaBase
local llamar = B.LlamarProtegido
local type, pcall, ipairs = type, pcall, ipairs

-- La interfaz de mando (Opciones > Mando > Interfaz de mando). Se lee una vez,
-- al cargar: el juego recarga la interfaz al cambiarla. C_InputInterfaceStyle
-- manda: la variable InputDeviceInterfaceStyle puede seguir en «mando» con
-- teclado y ratón, así que solo se lee sin esa función.
function B.LeerMando()
	local E = Enum and Enum.InputDeviceInterfaceType
	if not (E and E.Gamepad) then return false end
	local S = C_InputInterfaceStyle
	if S and S.GetCurrentStyle then return S.GetCurrentStyle() == E.Gamepad end
	local leer = (C_CVar and C_CVar.GetCVar) or GetCVar
	return leer and tonumber(leer("InputDeviceInterfaceStyle")) == E.Gamepad or false
end
local mando = B.LeerMando()
function B.ConMando() return mando end

local comandos, orden = {}, {}
local antes = {}

function B.Comando(nombre, fn, ayuda, callado)
	nombre = nombre:lower()
	if not comandos[nombre] then orden[#orden + 1] = nombre end
	comandos[nombre] = { fn = fn, ayuda = ayuda, callado = callado and true or nil }
end

function B.ListaDeComandos()
	local out = {}
	for i = 1, #orden do
		local c = comandos[orden[i]]
		out[i] = { nombre = orden[i], ayuda = c.ayuda or "" }
	end
	return out
end

function B.ExisteComando(nombre)
	return type(nombre) == "string" and comandos[nombre:lower()] ~= nil
end

function B.AntesDeComando(fn)
	if type(fn) == "function" then antes[#antes + 1] = fn end
end

local function texto(clave) return (B.Traducir and B.Traducir(clave)) or clave end

local function ayuda()
	B.Escribir(texto("Commands"))
	for i = 1, #orden do
		local nombre = orden[i]
		B.LineaChat(("  /alfa %s  |cff8a8f98%s|r"):format(nombre, comandos[nombre].ayuda or ""))
	end
end

local function despachar(nombre, resto)
	if nombre == "" then
		B.Emitir("TOGGLE_FRAME")
		return
	end
	if nombre == "help" then
		ayuda()
		return
	end
	local c = comandos[nombre]
	if not c then
		B.Escribir(texto("Unknown command '%s'."):format(nombre))
		ayuda()
		return
	end
	-- (sin preguntar antes: mostrar lo que ya se ve no hace nada, y así manda el
	-- estado de verdad aunque alguien tape N.Oculto, como el banco)
	if not c.callado then B.Ocultar(false) end
	llamar(c.fn, resto)
end

local function correrComando(msg)
	local nombre, resto = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	nombre = (nombre or ""):lower()
	resto = resto or ""
	local luego = {}
	local atendido = false
	for i = #antes, 1, -1 do
		local ok, r = pcall(antes[i], nombre, resto, msg)
		if not ok then
			B.Error(r)
		elseif r == true then
			atendido = true
			break
		elseif type(r) == "function" then
			luego[#luego + 1] = r
		end
	end
	if not atendido then
		local ok, err = pcall(despachar, nombre, resto)
		if not ok then B.Error(err) end
	end
	for i = #luego, 1, -1 do llamar(luego[i]) end
end
-- 1.7.1 (L2): un comando que tarda también se dice en B.AlLento (Alfa_Nucleo/Medidas.lua): un tirón con su causa.
-- 1.7.7 (mejora 10): el juego pasa la caja donde se escribió (ChatFrameEditBox.lua:271): lo que el comando
-- escribe sale en esa pestaña (B.ConRespuestaEn, Varios.lua). Sin caja (un botón, una macro), en General.
local function enSuVentana(msg, caja)
	local cf = type(caja) == "table" and rawget(caja, "chatFrame") or nil
	if cf and B.ConRespuestaEn then return B.ConRespuestaEn(cf, correrComando, msg) end
	return correrComando(msg)
end
function B.CorrerComando(msg, caja)
	local lento, reloj = B.AlLento, debugprofilestop
	if not lento or type(reloj) ~= "function" then return enSuVentana(msg, caja) end
	local t0 = reloj()
	enSuVentana(msg, caja)
	local d = reloj() - t0
	if d >= B.LENTO then llamar(lento, "/alfa " .. ((msg or ""):match("^%s*(%S*)") or ""), nil, d) end
end

-- La barra de comandos del chat (no con la interfaz de mando). conMando: para
-- el banco (nil: lo que se leyó al cargar). -> true si la puso
function B.PonerBarra(conMando)
	if conMando == nil then conMando = mando end
	if conMando then return false end
	SLASH_ALFA1 = "/alfa"
	SlashCmdList.ALFA = B.CorrerComando
	if not SLASH_ALFA_RL1 then
		SLASH_ALFA_RL1 = "/rl"
		SlashCmdList.ALFA_RL = function()
			if C_UI and C_UI.Reload then
				C_UI.Reload()
			elseif ReloadUI then
				ReloadUI()
			end
		end
	end
	return true
end
B.PonerBarra()

B.Publicar("Comando", "CorrerComando", "ListaDeComandos")
