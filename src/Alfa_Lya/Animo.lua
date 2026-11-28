-- Alfa - Lya: su ánimo, a la vista (1.4.3, 76). toxic3000 / La Jauría. GPL-3.0.
--
--   Lya tiene días como todos. Su ánimo sale de tu día de juego (nada se
--   inventa) y se ve sin palabras de más:
--     * contenta: subiste de nivel, cumpliste un reto o un logro de Alfa (por
--       media hora): entre globos se busca la cola, brinca y corre;
--     * preocupada: caíste dos veces o más en un cuarto de hora: se sienta
--       cerquita y se queda atenta;
--     * cansada: de noche real (de las 23 a las 5, tu reloj) o con tres horas
--       seguidas de juego: se sienta, se estira y bosteza;
--     * tranquila: lo de siempre.
--   Se ve en sus poses entre globos (Lya.lua, UI.Pose), en su cuadro al pasar
--   el ratón («Hoy está contenta: subiste de nivel») y en su página.
--   Ajuste lya.animo (de fábrica, sí). Apagado, Lya está siempre tranquila.
--
--   An.Estado() -> { clave, nombre, porque, icono, tono }   An.Pose() -> pose | nil
--   An.Alegrar(motivo)   An.Linea() -> «Hoy está …» | nil   An.Olvidar() (banco)

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local L = M.L
local ID = M.ID

local type, tonumber, random, format = type, tonumber, math.random, string.format

local An = {}
M.Animo = An

A.RegisterDefaults(ID, { animo = true })

local CONTENTA = 1800     -- s que dura la alegría
local CAIDAS, CAIDAS_EN = 2, 900
local SESION_LARGA = 3 * 3600

local function ahora() return GetTime and GetTime() or 0 end
local function hora() return tonumber(date and date("%H")) or 12 end
local function encendido() return N.Get(ID, "animo") ~= false end

local alegre = nil   -- { t, motivo }
local caidas = {}    -- GetTime de cada caída
local inicio = ahora()

local POR = {
	nivel = "subiste de nivel",
	reto = "cumpliste un reto",
	logro = "ganaste un logro de Alfa",
	salchicha = "le diste una salchicha",
}

local ESTADOS = {
	contenta = { nombre = "contenta", icono = "ic-exito", tono = "exito",
		poses = { "cola", "cola", "correr", "saltar" } },
	preocupada = { nombre = "preocupada", icono = "ic-aviso", tono = "aviso",
		poses = { "sentada", "atenta", "sentada" } },
	cansada = { nombre = "cansada", icono = "ic-reloj", tono = "neutro",
		poses = { "sentada", "estirarse", "sentada", "dormir" } },
	tranquila = { nombre = "tranquila", icono = "ic-lobo", tono = "acento" },
}
An.ESTADOS = ESTADOS

function An.Alegrar(motivo)
	alegre = { t = ahora(), motivo = POR[motivo] and motivo or "nivel" }
end

local function recientes()
	local t = ahora()
	for i = #caidas, 1, -1 do if t - caidas[i] > CAIDAS_EN then table.remove(caidas, i) end end
	return #caidas
end

function An.Estado()
	local e
	if not encendido() then
		e = { clave = "tranquila" }
	elseif recientes() >= CAIDAS then
		e = { clave = "preocupada", porque = "caíste varias veces" }
	elseif alegre and ahora() - alegre.t < CONTENTA then
		e = { clave = "contenta", porque = POR[alegre.motivo] }
	else
		local h = hora()
		local noche = (h >= 23 or h < 5) and N.Get(ID, "horaReal") ~= false
		if noche then
			e = { clave = "cansada", porque = "ya es muy noche" }
		elseif ahora() - inicio >= SESION_LARGA then
			e = { clave = "cansada", porque = "llevas mucho rato jugando" }
		else
			e = { clave = "tranquila" }
		end
	end
	local x = ESTADOS[e.clave]
	e.nombre, e.icono, e.tono = L[x.nombre], x.icono, x.tono
	e.porque = e.porque and L[e.porque] or nil
	return e
end

-- La pose entre globos según su ánimo (nil: la de siempre).
function An.Pose()
	if not encendido() then return nil end
	local e = An.Estado()
	local x = ESTADOS[e.clave]
	if not x.poses then return nil end
	-- No siempre: que se le note, sin dejar de ser ella.
	if random() < 0.35 then return nil end
	return x.poses[random(#x.poses)]
end

-- «Hoy está contenta: subiste de nivel.» (nil si está tranquila)
function An.Linea()
	if not encendido() then return nil end
	local e = An.Estado()
	if e.clave == "tranquila" then return nil end
	if e.porque then return format(L["Hoy está %s: %s."], e.nombre, e.porque) end
	return format(L["Hoy está %s."], e.nombre)
end

function An.Olvidar(desde)
	alegre = nil
	caidas = {}
	inicio = desde or ahora()
end

A.RegisterEvent("PLAYER_DEAD", function() caidas[#caidas + 1] = ahora() end)
