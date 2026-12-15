-- Alfa - Núcleo: eventos más baratos (1.3.5). toxic3000 / La Jauría. GPL-3.0.
--
--   N.DeUnidad(evento, unidades, fn)  fn(evento, ...) solo para esas unidades
--                                     ("player", "pet", ...; hasta 2, como el
--                                     juego). En grupo o en banda, UNIT_AURA o
--                                     UNIT_SPELLCAST_* llegan cientos de veces
--                                     por segundo de los demás: así el juego ni
--                                     siquiera llama a Alfa por ellos.
--   N.Juntar(fn) -> g                 g(...) cuantas veces quieras en un cuadro:
--                                     fn corre una sola vez, en el siguiente
--                                     (con los argumentos de la última llamada).
--                                     Para eventos que llegan en ráfaga (al
--                                     cambiar de zona salen 2 o 3 juntos).
--   N.PorPrefijo(prefijo, fn)         fn("CHAT_MSG_ADDON", prefijo, texto, canal, ...)
--                                     solo para los mensajes de ese prefijo. Un
--                                     solo marco escucha los mensajes de TODOS
--                                     los addons del juego y reparte los de Alfa.

local _, N = ...

local pcall, type, select, unpack = pcall, type, select, unpack


function N.DeUnidad(evento, unidades, fn)
	if type(unidades) == "string" then unidades = { unidades } end
	local f = CreateFrame("Frame")
	local ok = f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, evento, unidades[1], unidades[2])
	if not ok then
		-- Un evento que este cliente no conoce: nada que escuchar.
		if not pcall(f.RegisterEvent, f, evento) then return nil end
	end
	-- (1.7.9, 25: medido con el nombre de su evento, como los de N.Evento)
	N.Script(f, "OnEvent", function(_, ev, ...)
		N.Correr(fn, ev, ...) -- 1.4.7 (R2): con la pila del error
	end, evento .. " (unidad)")
	return f
end

function N.Juntar(fn)
	local pendiente, args, n = false, {}, 0
	local function correr()
		pendiente = false
		N.Correr(fn, unpack(args, 1, n))
	end
	return function(...)
		n = select("#", ...)
		for i = 1, n do args[i] = select(i, ...) end
		if pendiente then return end
		pendiente = true
		N.Despues(0, correr)
	end
end

local porPrefijo, marcoPrefijos = {}, nil
function N.PorPrefijo(prefijo, fn)
	local lista = porPrefijo[prefijo]
	if not lista then
		lista = {}
		porPrefijo[prefijo] = lista
	end
	for i = 1, #lista do if lista[i] == fn then return end end
	lista[#lista + 1] = fn
	if marcoPrefijos then return end
	marcoPrefijos = CreateFrame("Frame")
	marcoPrefijos:RegisterEvent("CHAT_MSG_ADDON")
	N.Script(marcoPrefijos, "OnEvent", function(_, ev, pre, texto, ...)
		if issecretvalue and issecretvalue(pre) then return end
		local l = porPrefijo[pre]
		if not l then return end
		-- 1.3.8 (Faccion.lua): lo de la otra facción no llega a nadie, y la
		-- marca de facción se quita antes de repartir.
		if N.FiltroFaccion then
			local sigue, limpio = N.FiltroFaccion(texto, ...)
			if not sigue then return end
			texto = limpio
		end
		for i = 1, #l do
			N.Correr(l[i], ev, pre, texto, ...)
		end
	end)
end

---------------------------------------------------------------------------
-- 1.5.0 (O66): eventos pesados solo mientras sirven. Los de unidad (UNIT_*)
-- llegan cientos de veces en grupo o banda; un módulo dormido (su ajuste
-- apagado, sin grupo, fuera de lo que le toca) no debe ni recibirlos.
--   N.Pesado(clave, evento, unidades, fn, activo) -> marco
--       unidades: nil (todas), "player" o { "party1", "party2" } (hasta 2, como el juego)
--       activo(): true mientras debe escuchar; se vuelve a mirar al cambiar un
--       ajuste, el grupo, la zona o al entrar (y con N.RevisarPesados()).
--   N.PesadoOyendo(clave) -> bool   (para el banco)
---------------------------------------------------------------------------
do
	local pesados = {}
	local function revisar(p)
		local ok, on = pcall(p.activo)
		on = ok and on and true or false
		if on == p.oyendo then return end
		if on then
			local bien = false
			if p.unidades and p.marco.RegisterUnitEvent then
				bien = pcall(p.marco.RegisterUnitEvent, p.marco, p.evento, p.unidades[1], p.unidades[2])
			end
			if not bien then bien = pcall(p.marco.RegisterEvent, p.marco, p.evento) end
			p.oyendo = bien and true or false
		else
			pcall(p.marco.UnregisterEvent, p.marco, p.evento)
			p.oyendo = false
		end
	end
	function N.RevisarPesados()
		for _, p in pairs(pesados) do revisar(p) end
	end
	local revisarPronto = N.Juntar(N.RevisarPesados)
	local oyendo = false
	function N.Pesado(clave, evento, unidades, fn, activo)
		assert(type(clave) == "string" and type(evento) == "string" and type(fn) == "function", "Pesado: clave, evento y función")
		if type(unidades) == "string" then unidades = { unidades } end
		local p = pesados[clave]
		if not p then
			p = { marco = CreateFrame("Frame"), oyendo = false }
			pesados[clave] = p
		elseif p.oyendo then
			pcall(p.marco.UnregisterEvent, p.marco, p.evento)
			p.oyendo = false
		end
		p.evento, p.unidades, p.activo = evento, unidades, type(activo) == "function" and activo or function() return true end
		N.Script(p.marco, "OnEvent", function(_, ev, ...) N.Correr(fn, ev, ...) end, evento .. " (" .. clave .. ")")
		revisar(p)
		if not oyendo then
			oyendo = true
			if N.Escuchar then N.Escuchar("SETTING_CHANGED", revisarPronto) end
			if N.Evento then
				for _, ev in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do N.Evento(ev, revisarPronto) end
			end
		end
		return p.marco
	end
	function N.PesadoOyendo(clave)
		local p = pesados[clave]
		return p ~= nil and p.oyendo == true
	end
end
