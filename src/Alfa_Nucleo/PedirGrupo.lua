-- Alfa - Núcleo: «Pedir grupo» en un clic (1.8.2, mejora 10). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 18/12: el juego no deja armar grupo para sus misiones (/alfa confirmar: NO en 16 de 16) y nadie de su
-- hermandad tiene Alfa, así que el buscador de la manada no encontraba a nadie. El canal para pedir grupo ya existe en
-- el juego: Alfa solo te deja escrito el mensaje en TU caja del chat, con el enlace de la misión, y tú eliges el
-- canal y lo mandas con Intro. Nunca se manda nada solo (regla 3 de docs/REGLAS-BLIZZARD.md). ChatFrameUtil.OpenChat
-- no es protegido (N.AbrirChat, motor/Alfa/Base/Varios.lua): responde a tu clic también en pelea.
--
-- Es el ÚNICO texto de «Busco grupo» de Alfa: lo usan «Para ti», Mis misiones (Mayús+clic en una de grupo), el
-- registro de misiones (Contrato.lua), Mazmorras («Todavía vas solo») y La Jauría (Buscador.TextoChat, el recuadro).
--
--   N.PedirGrupo.Texto(o) -> texto | nil
--       o = { qid, zona? }                «Busco grupo para [enlace de la misión] en [zona] (nivel 37). ¡Susúrrame!»
--         | { mazmorra = nombre, zona? }  «Busco grupo para [mazmorra] en [zona] (nivel 37). ¡Susúrrame!»
--       zona = su nombre, o un uiMapID (se lee del juego); de una misión sin zona, la de tu registro
--       (AlfaRuta.ZonaMision). Sin zona: «Busco grupo para [x] (nivel 37). ¡Susúrrame!». Nunca más de
--       N.PedirGrupo.TOPE letras (el chat corta en 255): primero se va la zona.
--   N.PedirGrupo.Escribir(o) -> true si quedó en tu caja del chat (nunca lo manda)
--   N.PedirGrupo.Zona(mapa) -> el nombre de una zona (uiMapID) | nil
-- Lo guardado: N.Datos("pedirgrupo") = { n = cuántas veces quedó escrito } (lo lee /alfa confirmar).

local _, N = ...

local type, tonumber, pcall, rawget = type, tonumber, pcall, rawget
local format = string.format

local Pg = {}
N.PedirGrupo = Pg
Pg.TOPE = 255

local function L() return (N.Kit and N.Kit.L) or (N.Textos and N.Textos(N.EN)) or {} end

local function enlaceMision(q)
	local Cg = rawget(_G, "AlfaBase") and AlfaBase.ChatGrupo
	if Cg and Cg.Enlace then
		local ok, l = pcall(Cg.Enlace, q)
		if ok and N.Texto(l) then return l end
	end
	local t, bien = N.TituloMision(q)
	if bien and N.Texto(t) then return "\194\171" .. t .. "\194\187" end
	return nil
end

function Pg.Zona(mapa)
	mapa = N.LeerNumero(mapa)
	if not (mapa and C_Map and C_Map.GetMapInfo) then return nil end
	local ok, info = pcall(C_Map.GetMapInfo, mapa)
	if not ok or type(info) ~= "table" then return nil end
	return N.Texto(info.name)
end

-- 1.8.8 (grupo, M7): el papel que le falta a tu grupo (de 2 a 4 personas; en banda o con 5 no se pide nada).
-- Primero lo que dice el juego (UnitGroupRolesAssigned: TANK, HEALER, DAMAGER); quien no tiene papel puesto cuenta por
-- su clase: quien puede tanquear (guerrero, paladín, druida) o sanar (sacerdote, paladín, druida, chamán).
-- -> "tanque" | "sanador" | nil. Una sola cuenta: Mazmorras la usa para ofrecer «Pedir un tanque».
local PUEDE = {
	tanque = { WARRIOR = true, PALADIN = true, DRUID = true },
	sanador = { PRIEST = true, PALADIN = true, DRUID = true, SHAMAN = true },
}
local ROL = { tanque = "TANK", sanador = "HEALER" }
local function papelMio()
	local Mz = rawget(_G, "AlfaMazmorras")
	return type(Mz) == "table" and type(Mz.PapelGrupo) == "function" and Mz.PapelGrupo() or nil
end
local PAPEL = { tanque = "TANK", cura = "HEALER", dano = "DAMAGER" }
function Pg.Falta()
	local grupo, banda = rawget(_G, "IsInGroup"), rawget(_G, "IsInRaid")
	if not (grupo and N.Si(grupo())) or (banda and N.Si(banda())) then return nil end
	local n = N.LeerNumero(rawget(_G, "GetNumSubgroupMembers") and GetNumSubgroupMembers(), 0) or 0
	if n < 1 or n >= 4 then return nil end
	local hay = { tanque = false, sanador = false }
	for i = 0, n do
		local u = i == 0 and "player" or ("party" .. i)
		local rol
		local f = rawget(_G, "UnitGroupRolesAssigned")
		if f then
			local ok, r = pcall(f, u)
			r = ok and N.Texto(r) or nil
			if r and r ~= "NONE" then rol = r end
		end
		if not rol and i == 0 then rol = PAPEL[papelMio() or ""] end -- (1.9.6: de qué vas tú, ya elegido)
		local clase
		if not rol then
			local ok, _, c = pcall(UnitClass, u)
			clase = ok and N.Texto(c) or nil
		end
		for papel in pairs(hay) do
			if rol then
				if rol == ROL[papel] then hay[papel] = true end
			elseif clase and PUEDE[papel][clase] then
				hay[papel] = true
			end
		end
	end
	if not hay.tanque then return "tanque" end
	if not hay.sanador then return "sanador" end
	return nil
end

function Pg.Texto(o)
	if type(o) ~= "table" then return nil end
	if o.falta and N.Texto(o.mazmorra) then
		-- «Nos falta un tanque para [mazmorra] en [zona]. ¡Susúrrame!» (el papel que le falta a tu grupo)
		local T = L()
		local rol = o.falta == "sanador" and T["un sanador"] or T["un tanque"]
		local zona = o.zona
		if type(zona) == "number" then zona = Pg.Zona(zona) end
		zona = N.Texto(zona)
		if zona then
			local s = format(T["Nos falta %s para %s en %s. ¡Susúrrame!"], rol, o.mazmorra, zona)
			if #s <= Pg.TOPE then return s end
		end
		return format(T["Nos falta %s para %s. ¡Susúrrame!"], rol, o.mazmorra)
	end
	local que
	if o.qid then que = enlaceMision(tonumber(o.qid))
	elseif N.Texto(o.mazmorra) then que = o.mazmorra end
	if not que then return nil end
	local zona = o.zona
	if zona == nil and o.qid then
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.ZonaMision) == "function" then
			local ok, z = pcall(R.ZonaMision, tonumber(o.qid))
			zona = ok and z or nil
		end
	end
	if type(zona) == "number" then zona = Pg.Zona(zona) end
	zona = N.Texto(zona)
	local T = L()
	-- 1.9.6 (8): para una mazmorra, de qué vas (Mazmorras/Papel.lua: lo mismo que dice su renglón; si no se sabe, nada)
	local papel = not o.qid and (o.papel or papelMio()) or nil
	if papel then
		local de = papel == "tanque" and T["voy de tanque"] or papel == "cura" and T["voy a curar"] or T["voy de daño"]
		local nv = N.LeerNumero(UnitLevel and UnitLevel("player"), 0) or 0
		if zona then
			local s = format(T["Busco grupo para %s en %s: %s (nivel %d). ¡Susúrrame!"], que, zona, de, nv)
			if #s <= Pg.TOPE then return s end
		end
		return format(T["Busco grupo para %s: %s (nivel %d). ¡Susúrrame!"], que, de, nv)
	end
	-- (tu nivel y «¡Susúrrame!», como desde la 1.7.7: quien lo lee sabe si le sirves y cómo contestarte)
	local n = N.LeerNumero(UnitLevel and UnitLevel("player"), 0) or 0
	if zona then
		local s = n > 0 and format(T["Busco grupo para %s en %s (nivel %d). ¡Susúrrame!"], que, zona, n)
			or format(T["Busco grupo para %s en %s. ¡Susúrrame!"], que, zona)
		if #s <= Pg.TOPE then return s end
	end
	if n > 0 then return format(T["Busco grupo para %s (nivel %d). ¡Susúrrame!"], que, n) end
	return format(T["Busco grupo para %s. ¡Susúrrame!"], que)
end

function Pg.Escribir(o)
	local s = Pg.Texto(o)
	if not s or not N.AbrirChat then return false end
	local ok = N.AbrirChat(s) and true or false
	if ok then
		local d = N.Datos("pedirgrupo")
		d.n = (tonumber(d.n) or 0) + 1
	end
	return ok
end

-- Lo único que solo se ve en el juego: que el mensaje quede en tu caja del chat, con su enlace.
if N.AlConectar then
	N.AlConectar(function()
		if not N.PorProbar then return end
		local T = L()
		N.PorProbar({ id = "nucleo.pedirGrupo", modulo = "nucleo", orden = 80, callado = true,
			titulo = T["«Pedir grupo» escribe en tu chat"],
			paso = T["En una misión de grupo, toca «Pedir grupo»: el mensaje queda en tu caja del chat y tú lo mandas con Intro."],
			hecho = function()
				local n = tonumber(N.Datos("pedirgrupo").n) or 0
				if n == 0 then return nil end
				return "si", format(T["Quedó en tu chat %d veces."], n)
			end })
	end)
end
