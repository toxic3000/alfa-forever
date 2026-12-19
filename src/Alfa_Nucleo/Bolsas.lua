-- Alfa - Núcleo: una sola lectura de tus bolsas (1.8.4, extra 1). toxic3000 / La Jauría. GPL-3.0.
--
-- Tras cada cambio de tus bolsas (BAG_UPDATE_DELAYED), Candado, Abrir, Comodidades/Empieza y el puntaje del equipo
-- (Builds/Puntaje.lua) recorrían todas las casillas cada uno por su cuenta (24,7 ms sumados en el modelo). Ahora la
-- pregunta al juego se hace una vez por casilla y por cambio; los cuatro leen lo mismo.
--
--   N.BolsaCasillas(bolsa)        -> cuántas casillas tiene la bolsa (0 si no hay)
--   N.BolsaInfo(bolsa, casilla)   -> la tabla de C_Container.GetContainerItemInfo | nil (NO se modifica: es de todos)
--   N.BolsaEnlace(bolsa, casilla) -> su enlace (info.hyperlink) | nil
--   N.BolsasRevision()            -> número que sube cada vez que algo cambió (para quien guarda cuentas propias)
--   N.BolsasOlvidar()             -> suelta lo guardado ya (el juego avisa solo; esto es para el banco de pruebas)
--   N.BolsasLecturas()            -> cuántas veces se le preguntó de verdad al juego (para medir)
--
-- Lo guardado se suelta en cuanto el juego avisa de un cambio (bolsas, bloqueo de un objeto, banco, entrar al mundo) y,
-- por si algún aviso no llega, a los 5 s.

local N = AlfaNucleo
local pcall, type, rawget, GetTime = pcall, type, rawget, GetTime

local rev, lecturas = 0, 0
local casillas, infos, desde = {}, {}, 0

local function soltar()
	rev = rev + 1
	casillas, infos, desde = {}, {}, 0
end

local function fresco()
	-- (el banco de pruebas cambia las bolsas sin avisar: ahí no se guarda nada; en el juego nunca existe esta marca)
	if rawget(_G, "BANCO_SIN_GUARDAR") == true then desde = 0 soltar() return end
	local t = GetTime and GetTime() or 0
	if t - desde > 5 or t < desde then
		if desde ~= 0 then soltar() end
		desde = t
	end
end

-- Lo guardado ya no sirve (para quien cambió las bolsas sin que el juego lo avise: las escenas del banco).
function N.BolsasOlvidar() soltar() end
function N.BolsasRevision() fresco() return rev end
function N.BolsasLecturas() return lecturas end

function N.BolsaCasillas(bolsa)
	fresco()
	local n = casillas[bolsa]
	if n == nil then
		local C = rawget(_G, "C_Container")
		local f = type(C) == "table" and C.GetContainerNumSlots
		local ok, v
		if type(f) == "function" then ok, v = pcall(f, bolsa) end
		lecturas = lecturas + 1
		n = ok and N.LeerNumero and N.LeerNumero(v) or (ok and type(v) == "number" and v) or 0
		casillas[bolsa] = n
	end
	return n
end

function N.BolsaInfo(bolsa, casilla)
	fresco()
	local b = infos[bolsa]
	if not b then b = {} infos[bolsa] = b end
	local i = b[casilla]
	if i == nil then
		local C = rawget(_G, "C_Container")
		local f = type(C) == "table" and C.GetContainerItemInfo
		if type(f) == "function" then
			local ok, v = pcall(f, bolsa, casilla)
			i = ok and type(v) == "table" and v or false
		else
			i = false
		end
		lecturas = lecturas + 1
		b[casilla] = i
	end
	return i or nil
end

function N.BolsaEnlace(bolsa, casilla)
	local i = N.BolsaInfo(bolsa, casilla)
	local l = i and i.hyperlink
	return l
end

if N.Evento then
	for _, ev in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "ITEM_LOCKED", "ITEM_UNLOCKED",
		"PLAYER_ENTERING_WORLD", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED",
		"BAG_NEW_ITEMS_UPDATED", "BAG_CONTAINER_UPDATE" }) do
		N.Evento(ev, soltar)
	end
end
