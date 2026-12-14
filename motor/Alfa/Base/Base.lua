-- Alfa - Base: la base propia de Alfa (1.4.7), sin Polestar. toxic3000 / La Jauría. GPL-3.0.
--
-- AlfaBase (B) junta lo que todo Alfa comparte: llamadas protegidas, eventos
-- del juego, mensajes, ajustes, carga y entrada, comandos de /alfa, tiempos,
-- páginas de la ventana, líneas en los globos y lo demás (Varios.lua). Carga
-- antes que el motor (Base\Base.xml va en Alfa.toc antes de Core\Core.xml);
-- (hasta la 1.4.9 el motor de Polestar corría encima con un puente; desde la 1.5.0 no hay motor): un
-- solo bus de mensajes, un solo registro de ajustes, un solo /alfa.
--
-- Los módulos la usan por AlfaNucleo (N): Nucleo.lua copia en N cada nombre de
-- B.API (N.Evento = B.Evento, ...). Lo que empieza con «B.» y no está en
-- B.API es del puente o del banco (ganchos internos, no para los módulos).
--
--   N.Protegido(fn) -> fn envuelta: su error se anota y se avisa (nil -> nil)
--   N.LlamarProtegido(fn, ...)       corre fn; un error no corta a quien llama
--   B.Error(err)                     anota y avisa un error (el mismo, máx. 1 vez cada 30 s)

local ADDON = ...

local B = {}
AlfaBase = B

B.nombre = ADDON
B.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"
-- Cuánto tarda Alfa en cargar y entrar (/alfa rendimiento), en ms: start (su
-- primer archivo), last (el último addon de Alfa cargado antes de entrar),
-- login (lo que corre al entrar). Ciclo.lua llena last y login.
B.medidas = { start = debugprofilestop and debugprofilestop() or nil }

-- Los nombres que Nucleo.lua copia en AlfaNucleo. Cada archivo agrega los suyos.
B.API = {}
function B.Publicar(...)
	for i = 1, select("#", ...) do B.API[#B.API + 1] = (select(i, ...)) end
end

local pcall, tostring, type = pcall, tostring, type

---------------------------------------------------------------------------
-- Errores: cada uno se anota (los anotadores: el informe de la sesión del
-- motor mientras viva, y lo que agregue el puente) y se pasa al manejador del
-- juego (la ventana de errores, o el addon de errores que haya) sin inundarlo: el mismo mensaje, una
-- vez cada REPETIR segundos. Lo que no se pasa se anota igual en «/alfa
-- errores» (AlfaNucleo.AnotarError), para que la cuenta salga bien.
---------------------------------------------------------------------------
local REPETIR = 30
local avisadoEn = {}
local anotadores = {}

-- fn(err) para cada error que pase por B.Error (el puente: ns.NoteError).
function B.AlAnotar(fn)
	if type(fn) == "function" then anotadores[#anotadores + 1] = fn end
end

-- Solo anota (sin pasarlo al manejador del juego): lo que no es un error de
-- Alfa sino algo que el juego no dejó hacer y conviene saber en un informe.
function B.AnotarSinAvisar(err)
	for i = 1, #anotadores do pcall(anotadores[i], err) end
end

function B.Error(err)
	B.AnotarSinAvisar(err)
	local linea = tostring(err):match("^[^\n]*") or ""
	local ahora = GetTime and GetTime() or 0
	local antes = avisadoEn[linea]
	if antes and ahora - antes < REPETIR then
		local Nu = rawget(_G, "AlfaNucleo")
		if type(Nu) == "table" and type(Nu.AnotarError) == "function" then pcall(Nu.AnotarError, err) end -- trampa: ok (es quien anota)
		return
	end
	avisadoEn[linea] = ahora
	local manejador = geterrorhandler and geterrorhandler()
	if manejador then pcall(manejador, err) end
end

-- Corre fn con sus argumentos; si falla, el error se anota y se avisa, y quien
-- llamó sigue (un oyente con error no deja sin su turno a los demás).
local function llamar(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then B.Error(err) end
end
B.LlamarProtegido = llamar

-- fn envuelta en llamar(): para un OnUpdate o un temporizador, que el juego
-- correría sin protección. nil sigue siendo nil.
function B.Protegido(fn)
	if fn == nil then return nil end
	return function(...) llamar(fn, ...) end
end

-- 1.5.6 (C2, caja negra): un pcall que no se traga la falla. Corre fn con sus
-- argumentos y devuelve lo mismo que pcall (ok, ...); si falla, la anota en
-- silencio (sin aviso, sin ventana y sin pasarla al juego: puede ser en plena
-- pelea) en «/alfa errores», bajo «Fallas en silencio», con su clave, la
-- primera línea, la versión, dónde estabas y cuántas veces
-- (AlfaNucleo.AnotarSilencio, Alfa_Nucleo/Errores.lua). Para las piezas de Alfa
-- que se llamaban con un pcall suelto; lo que envuelve una función del juego
-- que puede no existir sigue con pcall.
local function intentado(clave, ok, ...)
	if not ok then
		local Nu = rawget(_G, "AlfaNucleo")
		local anotar = type(Nu) == "table" and rawget(Nu, "AnotarSilencio")
		if type(anotar) == "function" then pcall(anotar, clave, (...)) end
	end
	return ok, ...
end
function B.Intentar(clave, fn, ...)
	if fn == nil then return false end
	return intentado(clave, pcall(fn, ...))
end

-- 1.7.8 (11): un texto que se puede leer, o nil. El secreto se pregunta PRIMERO y luego el tipo y
-- el vacío: comparar un secreto (s ~= "") truena en el juego (DatosPropios.lua:3646, 14/12).
-- Antes de copiar un `local function legible(v)` en un archivo, usa este (N.Texto).
function B.Texto(v)
	if issecretvalue and issecretvalue(v) then return nil end
	if type(v) ~= "string" or v == "" then return nil end
	return v
end

-- 1.7.8 (13): N.Error(err) = B.Error: anota el error y lo pasa a la ventana del juego una vez cada
-- REPETIR segundos. Para lo que antes iba a mano con `geterrorhandler()(err)` (sin anotar y sin freno).
B.Publicar("Protegido", "LlamarProtegido", "Intentar", "Texto", "Error")
