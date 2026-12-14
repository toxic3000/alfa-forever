-- Alfa - Mazmorras: el nombre de cada jefe (1.7.8, mapa). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, en las mazmorras de Forever (el Salón de Señores Feudales): la brújula y el mapa decían
-- «Jefe 1, Jefe 2, Jefe 3, Jefe 4». Dentro de las mazmorras el juego da en secreto el nombre del
-- encuentro (ENCOUNTER_START/END), el de las criaturas y su globo; Alfa no lee nada secreto. Así
-- que lo aprende de lo que el juego sí da sin secreto, de lo más seguro a lo menos:
--   1. el cierre de tu copia (GetInstanceLockTimeRemainingEncounter: su lista de jefes con su
--      nombre y si ya cayó): al vencer a UN jefe, fuera de combate, el de esa lista que pasó a
--      vencido es el que acabas de vencer;
--   2. tu blanco, fuera de combate: si es el PNJ de un jefe que aún no tiene nombre;
--   3. al salir de la mazmorra: el nombre de cada jefe cuyo PNJ ya se sabe (AlfaDatos.Nombre: el
--      globo del juego, que afuera no es secreto). Dentro nunca se le pregunta.
-- Lo aprendido entra con D.AprenderJefe (en tu idioma) y solo llena un nombre que falta: lo usan
-- solos la brújula, el mapa de la mazmorra, el esquema y la página.
-- Nada en combate, nada secreto, nada pesado: una lectura por suceso.
--   Nm.Cierre() -> { { nombre | nil, muerto } }, total, conSecreto | nil
--   Nm.Foto()   Nm.AlVencer(enc)   Nm.Procesar() -> nombres aprendidos
--   Nm.DelBlanco() -> true si aprendió   Nm.AlSalir() -> nombres aprendidos (y los pedidos)

local ADDON, M = ...
local N = AlfaNucleo
local D = M.D

local type, ipairs, pairs, pcall, tonumber, rawget = type, ipairs, pairs, pcall, tonumber, rawget
local min = math.min

local Nm = {}
M.Nombres = Nm

local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function numero(v) if secreto(v) then return nil end return tonumber(v) end
-- (primero si es secreto, después todo lo demás: comparar un secreto truena)
local function texto(v)
	if v == nil or secreto(v) or type(v) ~= "string" or v == "" or #v > 60 then return nil end
	return v
end
local function dentro()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and not secreto(si) and si == true
end

---------------------------------------------------------------------------
-- Aprender un nombre (solo si falta)
---------------------------------------------------------------------------
local function jefeDe(key, enc)
	enc = tonumber(enc)
	if not (key and enc) then return nil end
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and j.encuentro == enc then return j end
	end
	return nil
end

-- -> true si lo aprendió
local function aprender(key, enc, nombre)
	nombre = texto(nombre)
	local j = nombre and jefeDe(key, enc)
	if not (j and not j.nombre) then return false end
	local r, _, cambio = D.AprenderJefe(key, j.encuentro, { n = nombre })
	if r and cambio then
		Nm.aprendidos = (Nm.aprendidos or 0) + 1
		return true
	end
	return false
end
Nm.Aprender = aprender

---------------------------------------------------------------------------
-- 1. El cierre de tu copia
---------------------------------------------------------------------------
function Nm.Cierre()
	local f = rawget(_G, "GetInstanceLockTimeRemaining")
	local g = rawget(_G, "GetInstanceLockTimeRemainingEncounter")
	if type(f) ~= "function" or type(g) ~= "function" then return nil end
	local ok, _, _, total = pcall(f)
	total = ok and numero(total) or nil
	if not total or total <= 0 then return nil end
	local out, conSecreto = {}, false
	for i = 1, min(total, 40) do
		local ok2, nombre, _, muerto = pcall(g, i)
		if not ok2 then return nil end
		if secreto(nombre) or secreto(muerto) then conSecreto = true end
		out[i] = { nombre = texto(nombre), muerto = (not secreto(muerto)) and muerto == true }
	end
	return out, total, conSecreto
end

local foto = nil        -- { key, lista } la última lectura del cierre (fuera de una pelea)
local pendientes = {}   -- encuentros vencidos que esperan su nombre

function Nm.Foto()
	local key = dentro() and D.MazmorraActual() or nil
	if not key then foto = nil return nil end
	local l, _, conSecreto = Nm.Cierre()
	-- (revisión 1.7.8: en una pelea el juego puede dar el cierre en secreto; una foto así diría
	-- «nadie ha caído» y, al vencer al siguiente, todos los de antes parecerían nuevos. Se queda
	-- la foto buena de antes.)
	if conSecreto and foto and foto.key == key then return foto end
	foto = l and { key = key, lista = l } or nil
	return foto
end

function Nm.AlVencer(enc)
	enc = numero(enc)
	if not enc then return end
	pendientes[#pendientes + 1] = enc
	N.FueraDeCombate("mazmorras.nombres", Nm.Procesar)
end

-- -> cuántos nombres aprendió
function Nm.Procesar()
	if enCombate() then return 0 end
	local key = dentro() and D.MazmorraActual() or nil
	local pend = pendientes
	pendientes = {}
	if not key then foto = nil return 0 end
	local antes = foto and foto.key == key and foto.lista or nil
	local ahora = Nm.Cierre()
	local n = 0
	-- (solo con UN jefe vencido desde la última foto se sabe quién es quién)
	if ahora and #pend == 1 then
		local nuevos = {}
		for i, x in ipairs(ahora) do
			local era = antes and antes[i] and antes[i].muerto
			if x.muerto and not era then nuevos[#nuevos + 1] = x end
		end
		if #nuevos == 1 and aprender(key, pend[1], nuevos[1].nombre) then n = n + 1 end
	end
	foto = ahora and { key = key, lista = ahora } or nil
	return n
end

---------------------------------------------------------------------------
-- 2. Tu blanco, fuera de combate
---------------------------------------------------------------------------
function Nm.DelBlanco()
	if enCombate() or not dentro() then return false end
	local key = D.MazmorraActual()
	if not key then return false end
	local fg, fn = rawget(_G, "UnitGUID"), rawget(_G, "UnitName")
	if type(fg) ~= "function" or type(fn) ~= "function" then return false end
	local ok, g = pcall(fg, "target")
	if not ok or secreto(g) or type(g) ~= "string" then return false end
	local Pj = M.PinJefe
	local npc = Pj and Pj.NpcDeGuid and Pj.NpcDeGuid(g)
	if not npc then return false end
	local nombre
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and not j.nombre and tonumber(j.npc) == npc and j.encuentro then
			if nombre == nil then
				local ok2, x = pcall(fn, "target")
				nombre = ok2 and texto(x) or false
			end
			if nombre and aprender(key, j.encuentro, nombre) then return true end
		end
	end
	return false
end

---------------------------------------------------------------------------
-- 3. Al salir: los jefes con PNJ sabido y sin nombre (las de Forever)
---------------------------------------------------------------------------
local esperando = {}    -- npc -> { key, enc } (pedidos al juego)
local oyendo = false

function Nm.AlSalir()
	if enCombate() or dentro() then return 0 end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Nombre) ~= "function" then return 0 end
	-- (integración 1.7.8: solo con los datos de Alfa ya cargados; al entrar nunca se cargan ~10 MB
	-- por esto: se aprende en la siguiente pantalla de carga con los datos ya abiertos)
	if type(AD.Listo) == "function" and not AD.Listo() then return 0 end
	if not oyendo and type(AD.AlNombre) == "function" then
		oyendo = true
		AD.AlNombre(function(tipo, id, nombre)
			local e = tipo == "pnj" and esperando[tonumber(id)]
			if not e then return end
			esperando[tonumber(id)] = nil
			if not dentro() then aprender(e.key, e.enc, nombre) end
		end)
	end
	local n = 0
	for mapa in pairs(D.FOREVER or {}) do
		local key = D.ClaveDe(mapa)
		for _, j in ipairs(key and D.Jefes(key) or {}) do
			local npc = tonumber(j.npc)
			if not j.rol and not j.nombre and npc and j.encuentro then
				local ok, nombre = pcall(AD.Nombre, "pnj", npc)
				if ok and aprender(key, j.encuentro, nombre) then
					n = n + 1
				elseif type(AD.PedirNombre) == "function" then
					esperando[npc] = { key = key, enc = j.encuentro }
					pcall(AD.PedirNombre, "pnj", npc)
				end
			end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- Los sucesos
---------------------------------------------------------------------------
N.Evento("ENCOUNTER_END", function(_, enc, _, _, _, exito)
	if numero(exito) == 1 then Nm.AlVencer(enc) end
end)
-- (la foto se toma antes de cada pelea y al entrar: entre una y otra cae a lo más un jefe)
N.Evento("PLAYER_REGEN_DISABLED", function() if dentro() then pcall(Nm.Foto) end end)
-- (revisión 1.7.8: y al acabar una pelea sin jefe, fuera de combate, donde el cierre no es secreto)
N.Evento("PLAYER_REGEN_ENABLED", function() if #pendientes == 0 and dentro() then pcall(Nm.Foto) end end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	foto, pendientes = nil, {}
	N.Una("mazmorras.nombresEntrar", 3, function()
		if enCombate() then return end
		if dentro() then pcall(Nm.Foto) else pcall(Nm.AlSalir) end
	end)
end)
N.Evento("PLAYER_TARGET_CHANGED", function()
	if not enCombate() and dentro() then pcall(Nm.DelBlanco) end
end)
