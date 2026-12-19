-- Alfa - Viaje: /alfa viaje (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dice la ruta propia de Alfa hasta el destino de la flecha, tramo por tramo, y
-- cuánto costó calcularla (para revisar en el juego que dice lo mismo que la
-- flecha y que no pesa).

local V, B = AlfaViaje, AlfaBase
local P = V._p
local T = function(s) return P.T(s) end

local format, floor, ipairs = string.format, math.floor, ipairs

local function duracion(s)
	local N = rawget(_G, "AlfaNucleo")
	if type(N) == "table" and type(N.Duracion) == "function" then return N.Duracion(s) end
	s = floor((s or 0) + 0.5)
	if s < 60 then return s .. " s" end
	return format("%d min %d s", floor(s / 60), s % 60)
end

local MOTIVOS = {
	sinDatos = "faltan los datos de viaje de Alfa", combate = "en combate", punto = "no sé dónde estás",
	sinRuta = "no hay forma de llegar",
}

local QUE = {
	barco = "En barco", zepelin = "En zepelín", tranvia = "En tranvía", portal = "Por el portal",
	piedra = "Con la piedra de hogar", hechizo = "Con tu hechizo de viaje", aprendido = "Por donde ya viajaste",
}

-- 1.5.8 (planificador): de dónde salen las yardas de una caminata del plan (Ruta.lua, t.medida).
local MEDIDA = {
	medido = "lo que camina la flecha", flecha = "lo que camina la flecha", rapido = "medido en el mapa a pie",
	tabla = "medido en el mapa a pie", recta = "en línea recta, estimado", sinCamino = "no se une a pie",
}

function P.Describir(t)
	if t.tipo == "pie" and MEDIDA[t.medida] then
		return format(T("A pie, %s (%s)"), V.Distancia(t.yardas or 0), T(MEDIDA[t.medida]))
	end
	if t.tipo == "pie" then return format(T("A pie, %s"), V.Distancia(t.yardas or 0)) end
	if t.tipo == "vuelo" then return format(T("En vuelo, %d escalas"), t.nodos and (#t.nodos - 1) or 1) end
	return T(QUE[t.tipo] or "En barco")
end

B.Comando("viaje", function()
	if not V.DestinoActual() then
		B.Escribir(T("No hay destino en la flecha."))
		return
	end
	local tramos, motivo = V.Ruta()
	if not tramos then
		B.Escribir(format(T("Sin ruta: %s."), T(MOTIVOS[motivo] or tostring(motivo))))
		return
	end
	B.Escribir(format(T("Ruta de Alfa: %s en total (calculada en %.1f ms)."), duracion(P.Total(tramos)), P.medidas.ruta or 0))
	for i, t in ipairs(tramos) do
		B.Escribir(format("  %d. %s (%s)", i, P.Describir(t), duracion(t.segundos)))
	end
	-- 1.5.5 (NAV3): por dónde camina la flecha ahora (el mapa a pie o, si no halló paso, los de antes)
	local fuente = V.CaminoDeLaFlecha and V.CaminoDeLaFlecha() or nil
	if fuente == "senderos" then
		B.Escribir(T("Camino a pie: por el mapa a pie de Alfa."))
	elseif fuente == "red" then
		B.Escribir(T("Camino a pie: por los caminos generales (el mapa a pie no halló paso desde aquí; lo vuelve a intentar al moverte)."))
	else
		B.Escribir(T("Camino a pie: derecho, mientras se calcula."))
	end
	P.EscribirSinCamino()
	P.EscribirVuelos()
end, T("La ruta de Alfa hasta el destino de la flecha y lo que costó calcularla"))

-- 1.8.6 (flecha, 10): los lugares sin camino a pie de esta sesión (los mismos que guardan las medidas y enseña tools/leer_juego.py):
-- lo que se manda en un reporte («no hay camino a tal lugar») ya lleva de dónde a dónde y por qué.
function P.EscribirSinCamino()
	local l = V.SinCaminoLista and V.SinCaminoLista() or {}
	if #l == 0 then return end
	local u = l[#l]
	B.Escribir(format(T("Sin camino a pie en esta sesión: %d lugares; el último, de (%d, %d) a (%d, %d), por «%s»."),
		#l, u.x, u.y, u.tx, u.ty, tostring(u.motivo)))
end

-- 1.5.8 (planificador): tus vuelos anotados y la sonda del aterrizaje (Aprende.lua), para revisar
-- en el juego que Alfa sí aprende cada vuelo (en la 1.5.7 nunca aprendió ninguno).
function P.EscribirVuelos()
	local d = P.Cuenta and P.Cuenta()
	local n = 0
	for _ in pairs(d and d.vuelos or {}) do n = n + 1 end
	local s = P.Sonda and P.Sonda() or {}
	B.Escribir(format(T("Vuelos medidos: %d. Al bajar del grifo (%d veces), el juego aún decía «en vuelo» %d veces (a los 2 s: %d)."),
		n, tonumber(s.aterrizajes) or 0, tonumber(s.alEvento) or 0, tonumber(s.dos) or 0))
end

-- Lo que Toxic revisa en el juego (/alfa confirmar): el Núcleo carga después del motor.
B.AlConectar(function()
	local N = rawget(_G, "AlfaNucleo")
	if not (type(N) == "table" and type(N.Confirmar) == "function") then return end
	B.Intentar("viaje.confirmar", N.Confirmar, "rutas", { -- (1.7.8: la falla se anota)
		{ id = "vuelosAnotados", area = T("Viajes"), titulo = T("Alfa anota tus vuelos"),
			texto = T("1. Vuela de un maestro de vuelo a otro.\n2. Al bajar, escribe /alfa viaje.\nFunciona si: «Vuelos medidos» sube en uno y el cronómetro de vuelo dice ese tiempo la próxima vez.") },
		{ id = "caminataDeVerdad", area = T("Viajes"), titulo = T("La ruta cuenta lo que de verdad caminas"),
			texto = T("En Theramore, pon la flecha en Gadgetzan y escribe /alfa viaje.\nFunciona si: el tramo a pie dice el mismo tiempo que la flecha y al llegar no avisa «Pueblo enemigo».") },
	})
end)

---------------------------------------------------------------------------
-- 1.5.0: /alfa way y /alfa arrow, propios (los del motor se iban con él).
--   /alfa way 45.5 30.2 [nombre]   la flecha a ese punto de tu mapa (sin nada, la quita)
--   /alfa arrow [show|hide|reset]  la flecha: mostrar, ocultar o a su lugar (sin nada, alterna)
-- Las dos coordenadas con punto («45.5 30.2») o las dos con coma decimal
-- («45,5 30,2»); si no, la coma separa x de y («45,30»). Una sola con coma
-- decimal no se adivina (podría ser «45,30 50»): se pide de nuevo.
---------------------------------------------------------------------------
local function leerPunto(s)
	local x, y, resto = s:match("^%s*(%d+[,%.]?%d*)%s+(%d+[,%.]?%d*)(.*)$")
	if x and (resto == "" or resto:match("^%s")) then
		if (x:find("%d,%d") ~= nil) ~= (y:find("%d,%d") ~= nil) then return nil end
		x, y = x:gsub(",", "."), y:gsub(",", ".")
	else
		x, y, resto = s:match("^%s*([%d%.]+)[%s,]+([%d%.]+)(.*)$")
	end
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or x > 100 or y > 100 then return nil end
	return x, y, resto and resto:match("^%s*(.-)%s*$") or ""
end
P.LeerPunto2 = leerPunto

-- 1.5.0 (oleada 3, B): el mapa por su nombre («Elwynn Forest», «bosque de elwynn»):
-- los nombres del juego, sin mayúsculas ni acentos. Se arma una vez, la primera
-- vez que alguien escribe una zona (nunca al entrar).
local porNombre
local function llano(s)
	s = s:lower()
	local cambios = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
		["à"] = "a", ["è"] = "e", ["ç"] = "c", ["â"] = "a", ["ê"] = "e", ["ô"] = "o", ["'"] = "" }
	for de, a in pairs(cambios) do s = s:gsub(de, a) end
	return (s:gsub("%s+", " "):match("^%s*(.-)%s*$"))
end
P.Llano = llano

function P.MapaPorNombre(nombre)
	local M = rawget(_G, "C_Map")
	if not (M and M.GetMapInfo) then return nil end
	if not porNombre then
		porNombre = {}
		-- (zonas y ciudades primero: un continente o una mazmorra con el mismo nombre pierde)
		local PESO = { [3] = 3, [4] = 2, [5] = 1, [2] = 1 }
		local peso = {}
		for id = 1, 2500 do
			local ok, info = pcall(M.GetMapInfo, id)
			local n = ok and type(info) == "table" and info.name
			if type(n) == "string" and n ~= "" then
				local k = llano(n)
				local w = PESO[info.mapType] or 0
				if not porNombre[k] or w > (peso[k] or 0) then porNombre[k], peso[k] = id, w end
			end
		end
	end
	nombre = llano(nombre or "")
	if nombre == "" then return nil end
	local exacto = porNombre[nombre]
	if exacto then return exacto end
	-- Un pedazo del nombre («elwynn»): el más corto que lo tenga.
	local mejor, largo
	for k, id in pairs(porNombre) do
		if k:find(nombre, 1, true) and (not largo or #k < largo) then mejor, largo = id, #k end
	end
	return mejor
end

-- «/way [zona] x y [texto]» -> mapa | nil (tu mapa), x, y, texto | nil, motivo
function P.LeerWay(texto)
	texto = texto or ""
	local zona, resto = nil, texto
	if not texto:match("^%s*[%d%.]") then
		-- La zona va antes del primer número suelto.
		local antes, desde = texto:match("^%s*(.-)%s+([%d%.].*)$")
		if not antes or antes == "" then return nil, "uso" end
		zona, resto = antes:gsub("^#", ""), desde
	end
	local x, y, nombre = leerPunto(resto)
	if not x then return nil, "uso" end
	local mapa
	if zona then
		mapa = tonumber(zona) or P.MapaPorNombre(zona)
		if not mapa then return nil, "zona", zona end
	end
	return mapa or false, x, y, nombre ~= "" and nombre or nil
end

local function way(texto)
	texto = texto or ""
	local orden = texto:lower():match("^%s*(%S*)%s*$")
	if texto:match("^%s*$") then
		-- (sin nada: quita la flecha, como siempre, y dice cómo se usa)
		V.Borrar()
		B.Escribir(T("Uso: /way [zona] <x> <y> [texto]  ·  /way reset"))
		return
	end
	if orden == "reset" or orden == "clear" or orden == "borrar" then V.Borrar() return end
	local mapa, x, y, nombre = P.LeerWay(texto)
	if mapa == nil then
		if x == "zona" then
			B.Escribir(format(T("No encontré la zona «%s»."), tostring(y)))
		else
			B.Escribir(T("Uso: /way [zona] <x> <y> [texto]  ·  /way reset"))
		end
		return
	end
	if not mapa then
		local Cl = P.Cl()
		mapa = Cl and Cl.PosicionEnMapa and Cl.PosicionEnMapa()
		if not mapa then B.Escribir(T("Aquí el juego no da tu posición (en mazmorras y en algunos mapas).")) return end
	end
	V.Destino(mapa, x, y, nombre)
end
P.Way = way

B.Comando("way", way, T("Pon la flecha en x y de tu mapa (sin nada, la quita)"), true)

-- /way propio, solo si ningún otro addon cargado ya lo tiene (TomTom y los demás
-- mandan: nunca se pelea por él). Se mira al entrar, cuando todos ya cargaron.
function P.WayDeOtro()
	for k, v in pairs(_G) do
		if type(k) == "string" and type(v) == "string" and k:sub(1, 6) == "SLASH_" and v:lower() == "/way"
			and k ~= "SLASH_ALFAWAY1" then
			return k
		end
	end
	return nil
end

function P.RegistrarWay()
	if rawget(_G, "SLASH_ALFAWAY1") or P.WayDeOtro() then return false end
	local lista = rawget(_G, "SlashCmdList")
	if type(lista) ~= "table" then return false end
	_G.SLASH_ALFAWAY1 = "/way"
	lista.ALFAWAY = way
	return true
end
B.AlConectar(function() P.RegistrarWay() end)

B.Comando("arrow", function(texto)
	local que = (texto or ""):lower():match("^%s*(%S*)") or ""
	-- (1.5.0: un comando siempre contesta; antes callaba y no se sabía si hizo algo)
	if que == "reset" then
		if V.RestablecerFlecha then V.RestablecerFlecha() end
		B.Escribir(T("La flecha vuelve a su lugar."))
		return
	elseif que == "show" or que == "hide" then
		B.PonerAjuste("nav.arrow", que == "show")
	else
		B.PonerAjuste("nav.arrow", not B.Ajuste("nav.arrow"))
	end
	B.Escribir(B.Ajuste("nav.arrow") ~= false and T("La flecha se ve.") or T("La flecha queda oculta. Vuelve con /alfa arrow."))
end, T("La flecha: mostrar, ocultar o devolverla a su lugar"), true)
