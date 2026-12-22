-- Alfa - La Jauría: el saludo de la manada (1.2.7). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- Al poco de entrar (ESPERA segundos, una vez por sesión), Lya o un aviso
-- dicen quién de tu hermandad anda conectado y dónde: hasta TOPE nombres con
-- su zona y «y N más». Sin nadie conectado (o sin hermandad), nada. Se apaga
-- con manada.saludo. Solo lee la lista de la hermandad del juego
-- (C_GuildInfo.GuildRoster la pide; GetNumGuildMembers y GetGuildRosterInfo
-- la leen); no envía nada a nadie.
--
--   Sa.Lista() -> { { nombre, zona } }, total   quién anda conectado (sin ti)
--   Sa.Texto() -> texto | nil                   lo que se dice
--   Sa.Decir() -> true si lo dijo

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local Sa = {}
M.Saludo = Sa

local type, pcall, format, concat = type, pcall, string.format, table.concat

local ESPERA = 30
local TOPE = 3
local MAX_FILAS = 1000

local function encendido() return N.Get(ID, "saludo") ~= false end

function Sa.Lista()
	local out, total = {}, 0
	if not U.EnHermandad() or type(GetNumGuildMembers) ~= "function" or type(GetGuildRosterInfo) ~= "function" then return out, 0 end
	local ok, n = pcall(GetNumGuildMembers)
	n = ok and U.Numero(n) or 0
	local yo = U.MiClave()
	for i = 1, math.min(n, MAX_FILAS) do
		-- nombre, rango, n.º de rango, nivel, clase, zona, nota, nota de oficial, conectado, estado, CLASE, ..., en el móvil (14)
		local okI, nombre, _, _, _, _, zona, _, _, conectado, _, _, _, _, movil = pcall(GetGuildRosterInfo, i)
		if okI and U.Leer(conectado) == true and U.Leer(movil) ~= true then
			nombre = U.Texto(nombre)
			if nombre and U.Clave(nombre) ~= yo then
				total = total + 1
				if #out < TOPE then out[#out + 1] = { nombre = U.Mostrar(nombre), zona = U.Texto(zona) } end
			end
		end
	end
	return out, total
end

function Sa.Texto()
	local lista, total = Sa.Lista()
	if total == 0 then return nil end
	local partes = {}
	for i, p in ipairs(lista) do
		partes[i] = p.zona and format(L["%s (%s)"], p.nombre, p.zona) or p.nombre
	end
	local texto = concat(partes, ", ")
	if total > #lista then texto = format(L["%s y %d más"], texto, total - #lista) end
	return format(L["Andan conectados: %s."], texto)
end

-- 1.8.9 (10): con /reload la variable de abajo vuelve a false y el saludo salía otra vez a los 30 s. Ahora también se
-- anota cuándo se dijo (por personaje) y no se repite en SALUDO_HORAS horas: es el mismo rato de juego.
local SALUDO_HORAS = 3
local dicho = false
local function reciente()
	local d = N.DatosPersonaje(ID)
	local t = type(d) == "table" and tonumber(d.saludoEn) or nil
	local ahora = time and time() or 0
	return t ~= nil and ahora >= t and ahora - t < SALUDO_HORAS * 3600
end
function Sa.Decir()
	if dicho or reciente() or not encendido() then return false end
	local texto = Sa.Texto()
	if not texto then return false end
	dicho = true
	local d = N.DatosPersonaje(ID)
	if type(d) == "table" then d.saludoEn = time and time() or nil end
	local o = { titulo = L["La manada te saluda"], texto = texto, icono = "ic-manada", duracion = 12, detalle = true }
	-- 1.9.1 (36): es bueno saberlo y no hay nada que hacer con ello: a la campanita («Avisos»), sin aviso
	if N.AvisoReciente then N.AvisoReciente(o, "callado") end
	return true
end

-- Para el banco.
function Sa.Olvidar()
	dicho = false
	local d = N.DatosPersonaje(ID)
	if type(d) == "table" then d.saludoEn = nil end
end
-- (como un /reload: la variable de este archivo se pierde, lo guardado no)
function Sa.Recargar() dicho = false end

local function pedirLista()
	local GI = C_GuildInfo
	if type(GI) == "table" and type(GI.GuildRoster) == "function" then pcall(GI.GuildRoster)
	elseif type(GuildRoster) == "function" then pcall(GuildRoster) end
end

local function intentar(intento)
	if dicho or reciente() or not encendido() or not U.EnHermandad() then return end
	-- En combate, en un rato (nada se abre en medio de una pelea).
	if (InCombatLockdown and InCombatLockdown()) or (intento == 1 and select(2, Sa.Lista()) == 0) then
		if intento < 3 then
			pedirLista()
			N.Despues(15, function() intentar(intento + 1) end)
		end
		return
	end
	Sa.Decir()
end

N.AlConectar(function()
	N.Despues(ESPERA - 8, pedirLista)
	N.Despues(ESPERA, function() intentar(1) end)
end)
