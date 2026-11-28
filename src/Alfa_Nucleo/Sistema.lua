-- Alfa - Núcleo: los mensajes del sistema, un solo oído para todo Alfa (1.4.3).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- «Ana se ha conectado», «No hay ningún jugador llamado...», «Has descubierto
-- Durotar»... Cada módulo de Alfa que quería leer las líneas del sistema
-- (CHAT_MSG_SYSTEM) registraba su propio escuchador. Ahora hay uno: un solo
-- marco escucha el evento y reparte la línea a quien se apuntó, cada uno en su
-- pcall (el error de uno no corta a los demás; se anota en /alfa errores).
-- Una línea secreta no se reparte: nadie la puede leer.
--
--   N.AlSistema(clave, fn)      fn(msg, ...) por cada línea del sistema (los demás
--                               argumentos del evento detrás). Otra con la misma
--                               clave reemplaza a la anterior.
--   N.QuitarSistema(clave)
--   N.SistemaOyentes() -> { clave, ... }   (para /alfa rendimiento y el banco)
--
-- Y el molde de un texto del juego (1.4.3, plan 2): los mensajes del sistema
-- salen de un texto global del juego con huecos (%s, %1$s...). Si el texto no
-- existe en Forever, o cambió y ya no trae ningún hueco, no hay molde: quien lo
-- use deja la línea del juego tal cual, y eso se anota una vez en /alfa errores.
--   N.MoldeSistema(global, archivo, abierto) -> patrón | nil
--       global: el nombre del texto ("ERR_FRIEND_ONLINE_SS"); archivo: quién lo
--       pide ("Alfa_Comodidades/Conexiones.lua", para la anotación); abierto:
--       sin "$" al final (la línea puede seguir).
--
-- Y la calma social (1.4.3, plan 16): lo social de Alfa (quién se conecta,
-- avisarme cuando se conecte, la Red de La Jauría) no corre en una banda ni en
-- un combate grande (en combate con tu grupo o dentro de una instancia).
--   N.SocialEnPausa() -> true, motivo ("banda" | "combate") | false

local ADDON, N = ...

local type, pcall, pairs, ipairs, tostring, sort = type, pcall, pairs, ipairs, tostring, table.sort
local gsub, find = string.gsub, string.find

local oyentes, orden = {}, {}
local marco

local function avisar(err)
	if geterrorhandler then pcall(geterrorhandler(), err) end
end

local function secreto(v) return issecretvalue ~= nil and issecretvalue(v) or false end

local function repartir(_, _, msg, ...)
	if msg == nil or secreto(msg) then return end
	for i = 1, #orden do
		local fn = oyentes[orden[i]]
		if fn then
			local ok, err = pcall(fn, msg, ...)
			if not ok then avisar(err) end
		end
	end
end
N.RepartirSistema = function(msg, ...) return repartir(nil, nil, msg, ...) end -- (para el banco)

function N.AlSistema(clave, fn)
	if type(clave) ~= "string" or type(fn) ~= "function" then return false end
	if not oyentes[clave] then orden[#orden + 1] = clave end
	oyentes[clave] = fn
	if not marco then
		marco = CreateFrame("Frame")
		marco:RegisterEvent("CHAT_MSG_SYSTEM")
		marco:SetScript("OnEvent", repartir)
	end
	return true
end

function N.QuitarSistema(clave)
	if not oyentes[clave] then return false end
	oyentes[clave] = nil
	for i = #orden, 1, -1 do if orden[i] == clave then table.remove(orden, i) end end
	return true
end

function N.SistemaOyentes()
	local out = {}
	for i = 1, #orden do out[i] = orden[i] end
	return out
end

---------------------------------------------------------------------------
-- El molde de un texto del juego
---------------------------------------------------------------------------

local moldes = {}   -- global -> { de = texto, p = patrón | false }
local anotados = {} -- global..texto -> true: lo raro se anota una sola vez

local function anotar(global, archivo, porque)
	local llave = global .. "|" .. tostring(porque)
	if anotados[llave] then return end
	anotados[llave] = true
	if N.AnotarError then
		pcall(N.AnotarError, "Interface/AddOns/" .. tostring(archivo or "Alfa_Nucleo/Sistema.lua")
			.. ": " .. global .. " " .. porque .. "; se deja la línea del juego tal cual.")
	end
end

function N.MoldeSistema(global, archivo, abierto)
	if type(global) ~= "string" then return nil end
	local base = rawget(_G, global)
	if secreto(base) then return nil end
	local llave = global .. (abierto and "+" or "")
	local m = moldes[llave]
	if m and m.de == base then return m.p or nil end
	local p = false
	if type(base) ~= "string" or base == "" then
		anotar(global, archivo, "no existe en este cliente")
	elseif not (find(base, "%%s") or find(base, "%%%d%$s")) then
		anotar(global, archivo, "cambió y ya no trae el nombre («" .. base:sub(1, 60) .. "»)")
	else
		p = gsub(base, "([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
		p = gsub(p, "%%%%%d%%%$s", "(.-)")
		p = gsub(p, "%%%%s", "(.-)")
		p = "^" .. p .. (abierto and "" or "$")
		-- Un molde que el motor de patrones no acepta no sirve.
		if not pcall(find, "", p) then
			anotar(global, archivo, "trae un molde que no se puede leer")
			p = false
		end
	end
	moldes[llave] = { de = base, p = p }
	return p or nil
end

function N.OlvidarMoldes() moldes = {} anotados = {} end -- (para el banco)

---------------------------------------------------------------------------
-- La calma social
---------------------------------------------------------------------------

local function si(fn, ...)
	if type(fn) ~= "function" then return false end
	local ok, v = pcall(fn, ...)
	if not ok or secreto(v) then return false end
	return v and true or false
end

function N.SocialEnPausa()
	if si(rawget(_G, "IsInRaid")) then return true, "banda" end
	if si(rawget(_G, "InCombatLockdown")) and (si(rawget(_G, "IsInGroup")) or si(rawget(_G, "IsInInstance"))) then
		return true, "combate"
	end
	return false
end
