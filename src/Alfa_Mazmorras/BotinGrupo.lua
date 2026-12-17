-- Alfa - Mazmorras: el lector del chat de botín (1.3.7; 1.8.0: todas las líneas de una tirada).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Lee los mensajes del botín que el juego ya pone en tu chat (CHAT_MSG_LOOT), armados con los textos del
-- propio cliente: LOOT_ROLL_NEED/GREED/DISENCHANT («X eligió...»), LOOT_ROLL_PASSED («X pasó»),
-- LOOT_ROLL_ROLLED_* («Tiro por necesidad - 87 para [obj] por X»), LOOT_ROLL_WON y los *_NO_SPAM_*
-- («X ganó [obj] (Codicia - 41)»), LOOT_ROLL_ALL_PASSED, LOOT_ROLL_STARTED y LOOT_ITEM («X recibe botín»).
-- Nada se anuncia ni se manda a nadie. Un texto secreto no se lee.
--
-- 1.8.0 (H, leído del juego instalado: GlobalStrings de Forever): casi todos esos textos empiezan con
-- «|HlootHistory:%d|h[Botín]|h: ». Ese número de más corría los huecos: «Tiro por necesidad - %d para %s
-- por %s» ponía el número del historial donde iba la tirada y la tirada donde iba el objeto, y ninguna
-- línea de tirada se leía (solo «X recibe botín»). Ahora cada forma dice sus huecos sin ese número y, si el
-- texto del cliente trae uno más, el primero es el del historial (r.hist).
--
-- La cuenta de cada objeto, con todos los que tiraron, vive en Tiradas.lua (M.Tiradas). Esto queda como
-- el lector y como la puerta vieja (M.Historial) para quien la usaba:
--   Hb.Leer(texto) -> { tipo, eleccion, quien, yo, link, tirada, hist } | nil
--     tipo = "empieza" | "elige" | "tira" | "gana" | "todos" | "recibo" | "recibe"
--     eleccion = "necesidad" | "secundaria" | "transfig" | "codicia" | "desencantar" | "paso" | nil
--   Hb.Lista(n) -> { { t, k, id, link, quien, tirada, tipo }, ... } (el ganador de cada tirada, lo más nuevo primero)
--   Hb.Borrar() ; Hb.Linea(e) -> «Ana · Necesidad 87» ; Hb.Calidad(link)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, tonumber, tostring, rawget = type, ipairs, tonumber, tostring, rawget
local match, lower = string.match, string.lower

local Hb = {}
M.Historial = Hb

-- La calidad por el color del enlace (sin preguntarle al servidor).
-- 1.5.7 (P3): también la de Forever («|cnIQ2:»: la calidad va en su nombre), con el lector
-- único de enlaces (N.CalidadDeEnlace, Alfa_Nucleo/Enlaces.lua).
local CALIDAD = { ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5, e6cc80 = 6 }
local function calidad(link)
	if N.Texto(link) == nil then return nil end
	if N.CalidadDeEnlace then return N.CalidadDeEnlace(link) end
	local iq = match(link, "|cnIQ(%d+):")
	if iq then return tonumber(iq) end
	local hex = match(link, "|c%x%x(%x%x%x%x%x%x)")
	return hex and CALIDAD[lower(hex)] or nil
end
Hb.Calidad = calidad

-- Las formas del juego: { global, tipo, elección, huecos (en el orden en que el juego los pasa, sin el
-- número del historial), yo = es tuya }. El orden importa: lo más largo primero (MULTIPLE antes que el
-- suelto) y «empieza» al final (su hueco se traga todo lo que va después del prefijo).
local FORMAS = {
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED_OFF_SPEC", "gana", "secundaria", { "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", "gana", "necesidad", { "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", "gana", "codicia", { "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_DE", "gana", "desencantar", { "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_TRANSMOG", "gana", "transfig", { "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_WON_NO_SPAM_NEED_OFF_SPEC", "gana", "secundaria", { "quien", "tirada", "link" } },
	{ "LOOT_ROLL_WON_NO_SPAM_NEED", "gana", "necesidad", { "quien", "tirada", "link" } },
	{ "LOOT_ROLL_WON_NO_SPAM_GREED", "gana", "codicia", { "quien", "tirada", "link" } },
	{ "LOOT_ROLL_WON_NO_SPAM_DE", "gana", "desencantar", { "quien", "tirada", "link" } },
	{ "LOOT_ROLL_WON_NO_SPAM_TRANSMOGRIFICATION", "gana", "transfig", { "quien", "tirada", "link" } },
	{ "LOOT_ROLL_ROLLED_NEED_ROLE_BONUS", "tira", "necesidad", { "tirada", "link", "quien" } },
	{ "LOOT_ROLL_ROLLED_NEED", "tira", "necesidad", { "tirada", "link", "quien" } },
	{ "LOOT_ROLL_ROLLED_GREED", "tira", "codicia", { "tirada", "link", "quien" } },
	{ "LOOT_ROLL_ROLLED_DE", "tira", "desencantar", { "tirada", "link", "quien" } },
	{ "LOOT_ROLL_ROLLED_TRANSMOG", "tira", "transfig", { "tirada", "link", "quien" } },
	-- «Has tirado Necesidad - 34 por: [obj]» (perdiste)
	{ "LOOT_ROLL_LOST_ROLL", "tira", nil, { "nombreTipo", "tirada", "link" }, yo = true },
	{ "LOOT_ROLL_NEED_SELF", "elige", "necesidad", { "link" }, yo = true },
	{ "LOOT_ROLL_GREED_SELF", "elige", "codicia", { "link" }, yo = true },
	{ "LOOT_ROLL_DISENCHANT_SELF", "elige", "desencantar", { "link" }, yo = true },
	{ "LOOT_ROLL_PASSED_SELF_AUTO", "elige", "paso", { "link" }, yo = true },
	{ "LOOT_ROLL_PASSED_SELF", "elige", "paso", { "link" }, yo = true },
	-- («Everyone passed on: %s» antes que «%s passed on: %s»: si no, «Everyone» sería alguien)
	{ "LOOT_ROLL_ALL_PASSED", "todos", nil, { "link" } },
	{ "LOOT_ROLL_PASSED_AUTO_FEMALE", "elige", "paso", { "quien", "link" } },
	{ "LOOT_ROLL_PASSED_AUTO", "elige", "paso", { "quien", "link" } },
	{ "LOOT_ROLL_NEED", "elige", "necesidad", { "quien", "link" } },
	{ "LOOT_ROLL_GREED", "elige", "codicia", { "quien", "link" } },
	{ "LOOT_ROLL_DISENCHANT", "elige", "desencantar", { "quien", "link" } },
	{ "LOOT_ROLL_PASSED", "elige", "paso", { "quien", "link" } },
	-- "You won: %s" / "%s won: %s" (los tuyos primero: en inglés «You won: X» entraba con quien = "You")
	{ "LOOT_ROLL_YOU_WON", "gana", nil, { "link" }, yo = true },
	{ "LOOT_ROLL_WON", "gana", nil, { "quien", "link" } },
	-- "You receive loot: %s." / "%s receives loot: %s." (maestro despojador, libre para todos)
	{ "LOOT_ITEM_SELF_MULTIPLE", "recibo", nil, { "link", "n" }, yo = true },
	{ "LOOT_ITEM_SELF", "recibo", nil, { "link" }, yo = true },
	{ "LOOT_ITEM_MULTIPLE", "recibe", nil, { "quien", "link", "n" } },
	{ "LOOT_ITEM", "recibe", nil, { "quien", "link" } },
	{ "LOOT_ROLL_STARTED", "empieza", nil, { "link" } },
}
Hb.FORMAS = FORMAS

-- Los textos del juego, como patrones con el orden de sus huecos. Un texto con un hueco de más empieza con
-- el número del historial; uno con otra cuenta (el cliente trae alguno roto) no se usa.
local formas
local function armar()
	formas = {}
	for _, f in ipairs(FORMAS) do
		local fmt = N.Texto(rawget(_G, f[1]))
		local p, orden = D.PatronOrden(fmt)
		if p then
			local campos = f[4]
			if #orden == #campos + 1 then
				local c = { "hist" }
				for i = 1, #campos do c[i + 1] = campos[i] end
				campos = c
			end
			if #orden == #campos then
				formas[#formas + 1] = { p = p, orden = orden, tipo = f[2], eleccion = f[3], campos = campos, yo = f.yo, global = f[1] }
			end
		end
	end
end
-- (lo vuelve a armar: el banco cambia los textos del juego a media escena)
function Hb.Rearmar() formas = nil end

-- Un texto del chat -> { tipo, eleccion, quien, yo, link, tirada, hist, id, calidad } | nil
function Hb.Leer(texto)
	if N.Texto(texto) == nil then return nil end
	if not formas or #formas == 0 then armar() end
	for _, f in ipairs(formas) do
		local c = { match(texto, f.p) }
		if c[1] then
			local r = { tipo = f.tipo, eleccion = f.eleccion, yo = f.yo or nil }
			for i, v in ipairs(c) do
				local campo = f.campos[f.orden[i] or i]
				if campo then r[campo] = v end
			end
			r.tirada = r.tirada and tonumber(r.tirada) or nil
			r.hist = r.hist and tonumber(r.hist) or nil
			-- (el enlace limpio: «[obj]x2.» o un color alrededor no cuentan)
			local link, id, q = N.Enlace(r.link)
			-- «empieza» solo si lo que sigue al prefijo es el enlace y nada más
			if link and (f.tipo ~= "empieza" or link == r.link) then
				r.link, r.id, r.calidad = link, id, q
				if type(r.quien) == "string" then r.quien = r.quien:gsub("^%s+", ""):gsub("%s+$", "") end
				-- («You» o «Tú» en lugar de un nombre: eres tú)
				local tu = N.Texto(rawget(_G, "YOU"))
				if r.quien and (r.quien == tu or r.quien == "You") then r.quien, r.yo = nil, true end
				return r
			end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- La puerta vieja (1.3.7-1.7.9): el ganador de cada tirada, sacado de M.Tiradas.
---------------------------------------------------------------------------
local VIEJO = { n = "necesidad", s = "necesidad", c = "codicia", d = "desencantar", t = "codicia" }

function Hb.Lista(n)
	local Ti = M.Tiradas
	local out = {}
	if not Ti then return out end
	for _, e in ipairs(Ti.Lista(n)) do
		if e.g then
			out[#out + 1] = { t = e.t, k = e.k, id = e.id, link = e.link, quien = e.g, tirada = e.gx, tipo = VIEJO[e.ge or ""] }
		end
	end
	return out
end

function Hb.Borrar()
	if M.Tiradas then M.Tiradas.Borrar() end
end

local TIPO = { necesidad = "Necesidad", codicia = "Codicia", desencantar = "Desencantar" }
-- «Ana · Necesidad 87»
function Hb.Linea(e)
	local partes = { e.quien or "?" }
	if e.tirada then
		partes[#partes + 1] = (TIPO[e.tipo] and L[TIPO[e.tipo]] or L["Tirada"]) .. " " .. tostring(e.tirada)
	elseif e.tipo == nil then
		partes[#partes + 1] = L["sin tirada"]
	end
	return table.concat(partes, " \194\183 ")
end
