-- Alfa - La Jauría: nadie se queda atrás (1.4.3). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- En un grupo (de 5, no en banda) un aviso suave cuando un compañero:
--   * cayó lejos de ti (muerto a más de LEJOS_MUERTO yardas): «Ana cayó lejos»
--     con «Llévame» (la flecha a donde cayó, si el juego da su posición);
--   * se quedó atrás: lleva ATRAS_SEG segundos a más de LEJOS_ATRAS yardas,
--     conectado y en tu mismo continente: «Beto se quedó atrás» con «Llévame».
-- Una vez por persona cada OTRA_VEZ segundos. Nunca en combate, en una banda ni
-- dentro de una instancia (ahí el juego no da posiciones). Solo lee tu grupo
-- (UnitIsDeadOrGhost, UnitIsConnected y la posición del grupo en el mapa del
-- juego); nada se envía. Ajuste manada.rezagados (1.5.9: de fábrica, no: avisaba
-- cada 5 minutos de amigos que nunca iban contigo, hasta en otra zona).
--
--   Rz.Revisar() -> avisos dados ; Rz.Estado(unidad) -> { nombre, dist, muerto } | nil

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local Rz = {}
M.Rezagados = Rz

local type, pcall, format, ipairs, pairs = type, pcall, string.format, ipairs, pairs

Rz.LEJOS_MUERTO = 100
Rz.LEJOS_ATRAS = 200
Rz.ATRAS_SEG = 30
Rz.OTRA_VEZ = 300

N.Fabrica(ID, { rezagados = false })
local function activo() return N.Get(ID, "rezagados") == true end

local lejosDesde = {} -- clave -> GetTime: desde cuándo está lejos
local avisado = {}    -- clave .. tipo -> GetTime

local function nombreDe(u)
	local ok, n, r = pcall(UnitName, u)
	if not ok then return nil end
	n, r = U.Leer(n), U.Leer(r)
	if type(n) ~= "string" or n == "" then return nil end
	if type(r) == "string" and r ~= "" then n = n .. "-" .. r end
	return n
end

function Rz.Estado(u)
	if not N.SiJuego(rawget(_G, "UnitExists"), u) then return nil end
	local nombre = nombreDe(u)
	if not nombre then return nil end
	local map, x, y = U.PosUnidad(u)
	local dist = map and U.Distancia(map, x, y) or nil
	return { nombre = nombre, dist = dist, map = map, x = x, y = y,
		muerto = N.SiJuego(rawget(_G, "UnitIsDeadOrGhost"), u),
		conectado = N.SiJuego(rawget(_G, "UnitIsConnected"), u) }
end

local function llevar(e)
	if not (e and e.map and e.x and e.y) then return nil end
	return { texto = L["Llévame"], alClic = function()
		local Nav = N.Viaje
		if Nav and Nav.Destino then pcall(Nav.Destino, e.map, e.x, e.y, U.Mostrar(e.nombre)) end
	end }
end

local function avisar(e, tipo, ahora)
	local c = U.Clave(e.nombre)
	if not c then return false end
	local llave = c .. ":" .. tipo
	if avisado[llave] and ahora - avisado[llave] < Rz.OTRA_VEZ then return false end
	avisado[llave] = ahora
	local nombre = U.Mostrar(e.nombre)
	local lejos = U.TextoDistancia(e.dist) or ""
	U.Aviso({
		titulo = tipo == "muerto" and format(L["%s cayó lejos"], nombre) or format(L["%s se quedó atrás"], nombre),
		texto = tipo == "muerto" and format(L["Está a %s de ti. ¿Vas por él o lo esperas?"], lejos)
			or format(L["Va a %s de ti. ¿Lo esperas?"], lejos),
		icono = "ic-manada", duracion = 12, prioridad = 4, detalle = true,
		accion = llevar(e),
	})
	return true
end

function Rz.Revisar()
	if not activo() then return 0 end
	if not N.SiJuego(rawget(_G, "IsInGroup")) or N.SiJuego(rawget(_G, "IsInRaid")) then wipe(lejosDesde) return 0 end
	if N.SiJuego(rawget(_G, "InCombatLockdown")) or U.EnInstancia() then return 0 end
	if not U.MiPosicion() then return 0 end
	local ahora, n = U.Ahora(), 0
	local vistos = {}
	for i = 1, 4 do
		local e = Rz.Estado("party" .. i)
		if e and e.conectado and e.dist then
			local c = U.Clave(e.nombre)
			vistos[c] = true
			if e.muerto then
				lejosDesde[c] = nil
				if e.dist > Rz.LEJOS_MUERTO and avisar(e, "muerto", ahora) then n = n + 1 end
			elseif e.dist > Rz.LEJOS_ATRAS then
				lejosDesde[c] = lejosDesde[c] or ahora
				if ahora - lejosDesde[c] >= Rz.ATRAS_SEG and avisar(e, "atras", ahora) then n = n + 1 end
			else
				lejosDesde[c] = nil
			end
		end
	end
	for c in pairs(lejosDesde) do if not vistos[c] then lejosDesde[c] = nil end end
	U.Podar(avisado, Rz.OTRA_VEZ, ahora)
	return n
end

function Rz.Olvidar() wipe(lejosDesde) wipe(avisado) end

-- Cada 10 s, en la vuelta de La Jauría (que ya no corre en banda ni en combate grande).
N.AlConectar(function() M.Cada("manada.rezagados", 10, function() Rz.Revisar() end) end)
