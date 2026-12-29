-- Alfa - Mundo: «Aquí cerca hay un vuelo que no conoces» (toxic3000 /
-- La Jauría). GPL-3.0. 1.4.0 (diario, 99)
--
-- Pasar junto a un maestro de vuelo sin hablarle es la queja de siempre:
-- luego toca volver a pie. La capa «Vuelos que te faltan» (Descubrir.lua) los
-- marca en el mapa, pero hay que abrirlo. Ahora, cuando pasas a menos de
-- CERCA yardas de uno que no conoces, un aviso chico: «A 120 yd hay un maestro
-- de vuelo que no conoces: Puesto del Cruce», con «Llévame» (la flecha).
-- Una vez por vuelo y sesión; nunca en combate, en instancias, en un vuelo
-- ni muerto. Una cuenta cada CADA segundos con los datos de Descubrir.lua
-- (unas decenas de vuelos a lo mucho). Ajuste mundo.vueloCerca (sí).
--
--   Vc.Cercano() -> { nodo, x, y, zona, yardas, nombre } | nil
--   Vc.Revisar() -> aviso | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, ipairs, pcall, tonumber, format, sqrt, floor = type, ipairs, pcall, tonumber, string.format, math.sqrt, math.floor

local Vc = {}
M.VueloCerca = Vc

local CERCA = 250 -- yd
local CADA = 5    -- s
Vc.CERCA = CERCA

local function encendido() return N.Get("mundo", "vueloCerca") ~= false end
local function num(v) return N.LeerNumero(v) end -- 1.4.3: nunca tonumber(N.Leer(v)): con un secreto daba tonumber(nil)

local function ocupado()
	if InCombatLockdown and InCombatLockdown() then return true end
	if N.SiJuego(rawget(_G, "UnitOnTaxi"), "player") then return true end
	if N.SiJuego(rawget(_G, "UnitIsDeadOrGhost"), "player") then return true end
	if N.SiJuego(rawget(_G, "IsInInstance")) then return true end
	return false
end

-- 1.4.9: el nombre del juego (N.Viaje.Nodo, Descubrir.lua), corto: «Ventormenta» de «Ventormenta, Elwynn».
local function nombreVuelo(nodo)
	local Ds = M.Descubrir
	local n = Ds and Ds.NombreVuelo and type(nodo) == "table" and Ds.NombreVuelo(nodo) or L["Maestro de vuelo"]
	return n:match("^([^,]+),") or n:match("^(.-)\239\188\140") or n
end

-- 1.7.9 (integración, memoria): los vuelos de tu zona por aprender se arman una vez por zona y minuto,
-- no cada CADA s (cada vuelta pasaba cada vuelo del continente a coordenadas de mapa: ~3 MB apartados
-- al entrar en el banco). Al aprender uno, el aviso ya lo dio (avisados): no hace falta más al día.
local VIGENCIA = 60 -- s
local guardados = { zona = nil, t = -1e9, lista = nil }
local function vuelosDe(Ds, zona)
	local ahora = GetTime and GetTime() or 0
	if guardados.zona ~= zona or not guardados.lista or ahora - guardados.t > VIGENCIA then
		guardados.zona, guardados.t, guardados.lista = zona, ahora, Ds.Vuelos(zona)
	end
	return guardados.lista
end

function Vc.Cercano()
	local Ds, C = M.Descubrir, N.Cliente
	if not (Ds and Ds.Vuelos and Ds.Zona and C and type(C.PosicionJugador) == "function") then return nil end
	local zona = Ds.Zona()
	if not zona then return nil end
	local ok, c, wx, wy = pcall(M.MiMundo) -- (1.5.6, R8: una vez por cuadro)
	c, wx, wy = ok and num(c), ok and num(wx), ok and num(wy)
	if not (c and wx and wy) then return nil end
	local mejor
	for _, e in ipairs(vuelosDe(Ds, zona)) do
		local n = e.nodo
		if type(n) == "table" and n.c == c and type(n.wx) == "number" and type(n.wy) == "number" then
			local dx, dy = n.wx - wx, n.wy - wy
			local d = sqrt(dx * dx + dy * dy)
			if not mejor or d < mejor.yardas then
				mejor = { nodo = n, x = e.x, y = e.y, zona = zona, yardas = d }
			end
		end
	end
	if mejor then mejor.nombre = nombreVuelo(mejor.nodo) end
	return mejor
end

local avisados = {} -- id del vuelo -> true

function Vc.Revisar()
	if not encendido() or ocupado() or not (K and K.Aviso) then return nil end
	local e = Vc.Cercano()
	if not e or e.yardas > CERCA then return nil end
	local id = e.nodo.id or e.nombre
	if avisados[id] then return nil end
	avisados[id] = true
	local yd = floor(e.yardas / 10 + 0.5) * 10
	local acciones
	local Mk = M.Marcadores
	if Mk and Mk.SeguirPunto then
		acciones = { { texto = L["Llévame"], alClic = function() Mk.SeguirPunto(e.zona, e.x, e.y, e.nombre) end } }
	end
	-- 2.0.0: el primero dice para qué sirve (Alfa_Nucleo/Lecciones.lua)
	local leccion = N.Leccion and N.Leccion("vuelo") or nil
	local tope
	if leccion then tope = false end -- (es una vez: sale aunque estés en Tranquilo)
	return K.Aviso({
		id = "mundo.vueloCerca", titulo = L["Un vuelo que no conoces"],
		texto = leccion and format(L["A %d yd está %s. Háblale una vez y lo aprendes: entre los maestros de vuelo que conozcas viajas volando por unas monedas, sin caminar."], yd, e.nombre)
			or format(L["A %d yd está %s. Háblale al maestro de vuelo para aprender el vuelo: luego te ahorra el camino."], yd, e.nombre),
		icono = "ic-flecha", tono = "acento", duracion = 12, prioridad = "util", caduca = 60, acciones = acciones,
		lyaVozNo = leccion, tope = tope,
	})
end

-- Para el banco.
function Vc.Olvidar() avisados = {} guardados.lista = nil end
-- (en el maestro de vuelo se aprende uno: la lista se rehace en la vuelta siguiente)
N.Evento("TAXIMAP_OPENED", function() guardados.lista = nil end)

N.AlConectar(function()
	N.Cada("mundo.vueloCerca", CADA, function() if encendido() then Vc.Revisar() end end)
end)
