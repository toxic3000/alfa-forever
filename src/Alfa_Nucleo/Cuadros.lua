-- Alfa - Núcleo: el modo ligero solo (2.0.0). toxic3000. GPL-3.0.
--
-- El «Modo ligero» (Reloj.lua, N.Ligero: la mitad de trabajo por cuadro, lo de fondo a la mitad de velocidad, sin
-- animaciones grandes) había que saber que existe y prenderlo. En «Automático» entra solo cuando el juego va lento
-- varios minutos seguidos y sale solo cuando se recupera. Nunca sube el trabajo por encima de lo de siempre.
--
-- El mismo renglón de Ajustes tiene tres valores, sin mudar nada de lo que ya elegiste:
--   «siempre»  nucleo.ligero = true (lo que ya era prenderlo: se respeta)
--   «auto»     nucleo.ligero = false y nucleo.ligeroAuto = true (de fábrica)
--   «nunca»    los dos en false
--
-- Lento = menos de LENTO cuadros por segundo. No cuenta si es el límite que tú pusiste (maxFPS o targetFPS: 20 fijos no
-- es una PC lenta), ni el del juego en segundo plano (maxFPSBk), ni bajo una pantalla de carga, ni al entrar. Si
-- GetFramerate no existe o da un secreto, no hace nada.
--
--   N.LigeroModo() -> "siempre" | "auto" | "nunca"      N.PonerLigeroModo(modo)
--   N.CuadrosLentos() -> bool          (en automático) ¿el juego va lento desde hace varios minutos?
--   N.Cuadros                          sus números y su estado (para /alfa rendimiento y el banco)

local _, N = ...
local C = { CADA = 5, MUESTRAS = 36, PARTE = 0.8, LENTO = 25, BIEN = 29, ENTRAR = 60, veces = 0 }
N.Cuadros = C
local type, format, floor = type, string.format, math.floor

N.Fabrica("nucleo", { ligeroAuto = true })

function N.LigeroModo()
	if N.Ajuste("nucleo.ligero") then return "siempre" end
	return N.Ajuste("nucleo.ligeroAuto") and "auto" or "nunca"
end
function N.PonerLigeroModo(modo)
	N.PonerAjuste("nucleo.ligeroAuto", modo ~= "nunca")
	N.PonerAjuste("nucleo.ligero", modo == "siempre")
end

local lento = false
local desde = nil               -- cuándo empezó a mirar (los primeros ENTRAR segundos no cuentan)
local n, lentas, bien = 0, 0, 0 -- las muestras de la ventana y cuántas son de cada clase
local anillo, i = {}, 0

function N.CuadrosLentos() return lento end

local function vaciar()
	n, lentas, bien, i = 0, 0, 0, 0
end
function C.Reiniciar()
	vaciar()
	desde = GetTime and GetTime() or 0
	if lento then lento = false N.OlvidarLigero() end
end

local function cvar(nombre)
	local f = (type(C_CVar) == "table" and C_CVar.GetCVar) or rawget(_G, "GetCVar")
	if type(f) ~= "function" then return nil end
	local ok, v = N.Intentar("nucleo.cuadros", f, nombre)
	return ok and N.LeerNumero(v) or nil
end
-- ¿fps es, más o menos, ese límite, y está puesto?
local function esLimite(fps, usar, cuanto)
	local tope = cvar(usar) == 1 and cvar(cuanto) or nil
	return tope ~= nil and tope > 0 and fps >= tope * 0.92 and fps <= tope * 1.08
end

-- Una muestra: "lento", "bien", "medio" o nil (no cuenta)
function C.Clase(fps)
	if fps >= C.BIEN then return "bien" end
	if esLimite(fps, "useMaxFPS", "maxFPS") or esLimite(fps, "useTargetFPS", "targetFPS") then return "bien" end
	if esLimite(fps, "useMaxFPSBk", "maxFPSBk") then return nil end -- (estás en otra ventana)
	return fps < C.LENTO and "lento" or "medio"
end

local function mirar()
	if N.LigeroModo() ~= "auto" then
		if lento or n > 0 then C.Reiniciar() end
		return
	end
	if type(GetFramerate) ~= "function" then return end
	local ahora = GetTime and GetTime() or 0
	desde = desde or ahora
	if ahora - desde < C.ENTRAR or (N.Cargando and N.Cargando()) or (N.EnCinematica and N.EnCinematica()) then return end
	local ok, fps = N.Intentar("nucleo.cuadros", GetFramerate)
	fps = ok and N.LeerNumero(fps) or nil
	if not fps or fps <= 0 then return end
	local clase = C.Clase(fps)
	if not clase then return end
	C.fps = fps
	i = i % C.MUESTRAS + 1
	if n == C.MUESTRAS then
		local sale = anillo[i]
		if sale == "lento" then lentas = lentas - 1 elseif sale == "bien" then bien = bien - 1 end
	else
		n = n + 1
	end
	anillo[i] = clase
	if clase == "lento" then lentas = lentas + 1 elseif clase == "bien" then bien = bien + 1 end
	if n < C.MUESTRAS then return end
	local cambia
	if lento then cambia = bien >= n * C.PARTE else cambia = lentas >= n * C.PARTE end
	if cambia then
		lento = not lento
		if lento then C.veces = C.veces + 1 end
		vaciar() -- (el siguiente cambio pide otra vez varios minutos: no va y viene)
		N.OlvidarLigero()
	end
end
C.Mirar = mirar
N.Cada("nucleo.cuadros", C.CADA, mirar)

-- En /alfa rendimiento: cómo está ahora
if N.Medidas and N.Medidas.AgregarLineas then
	local B = N.Base
	local function T(s) return type(B) == "table" and type(B.T) == "function" and B.T(s) or s end
	N.Medidas.AgregarLineas(function()
		if N.LigeroModo() ~= "auto" or not C.fps then return nil end
		if lento then return { format(T("Modo ligero: entró solo, tu juego va a unos %d cuadros por segundo."), floor(C.fps + 0.5)) } end
		if C.veces > 0 then return { T("Modo ligero: entró solo un rato y ya salió, tu juego se recuperó.") } end
		return { format(T("Modo ligero: en automático, sin hacer falta (unos %d cuadros por segundo)."), floor(C.fps + 0.5)) }
	end)
end
