-- Alfa - Rutas: los retos del Legado en tu camino (1.5.7, C6). toxic3000 / La Jauría. GPL-3.0.
--
-- El Legado de Forever da puntos a toda la cuenta con sus retos (los logros de
-- Forever). La Enciclopedia ya los explica (Alfa_Enciclopedia/Legado.lua, «Lo
-- siguiente para ti»), pero nada los juntaba con lo que haces. Ahora, en Hoy
-- («Para ti ahora»), el reto que tienes más a la mano:
--   «Reto del Legado: Mazmorras de 15 a 25 · te faltan 2 de 5 · el más cercano:
--    Edwin VanCleef (Minas de la Muerte)», con «Guíame».
-- Y cuando avanzas ese reto, Lya te lo dice en una línea.
--
-- Todo se lee del juego y solo se lee (pcall, sin escribir nada): los retos con
-- GetCategoryList / GetCategoryNumAchievements / GetAchievementInfo y cada parte
-- con GetAchievementCriteriaInfo(reto, i) -> texto, tipo, hecho, cantidad,
-- requerido, _, _, id. Del tipo y del id sale el lugar, con los datos de Alfa:
--   0  vencer a una criatura (id = PNJ): sus lugares (AlfaDatos.Lugares);
--   27 terminar una misión (id = misión): la llevas («Llévame») o quién la da;
--   8  otro reto (id = reto): se cuenta lo que le falta a ese reto;
--   lo demás (nivel, oficio, explorar, reputación): solo el nombre y la cuenta.
-- Qué tipos usa Forever en sus retos no se puede ver en el banco: un punto en
-- /alfa confirmar lo revisa en el juego.
--
--   Le.Retos() -> { { id, nombre, hecho, partes = n, hechas } } (sin hacer, del juego)
--   Le.Partes(id) -> { { nombre, tipo, hecho, cantidad, requerido, id } } | nil
--   Le.EnCamino() -> { id, nombre, hechas, total, faltan, parte = { nombre, tipo, id, map, x, y, zona, qid } | nil } | nil
--   Le.Tarjeta() -> tarjeta de Hoy | nil      Le.Guiar(e) -> ok
-- Contrato: AlfaRuta.LegadoEnCamino(), AlfaRuta.LegadoTarjeta(), AlfaRuta.LegadoPartes(id).

local ADDON, M = ...
local L, N = M.L, M.N

local type, ipairs, pairs, tonumber, tostring, pcall, rawget, select, format = type, ipairs, pairs, tonumber, tostring, pcall, rawget, select, string.format
local min, max = math.min, math.max

local Le = {}
M.Legado = Le

Le.CACHE = 60
Le.TIPO = { criatura = 0, nivel = 5, oficio = 7, reto = 8, mision = 27, explorar = 43, reputacion = 46 }
Le.MAX_RETOS = 200      -- (por si el juego diera de más)
Le.MAX_PARTES = 40

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function AD()
	local D = rawget(_G, "AlfaDatos")
	return type(D) == "table" and D or nil
end

-- Una función del juego, solo si existe; nil si falla o si algo sale secreto.
local function devolver(ok, ...)
	if not ok then return nil end
	for i = 1, select("#", ...) do if secreto((select(i, ...))) then return nil end end
	return ...
end
local function juego(nombre, ...)
	local fn = rawget(_G, nombre)
	if type(fn) ~= "function" then return nil end
	return devolver(pcall(fn, ...))
end

---------------------------------------------------------------------------
-- Leer los retos y sus partes (solo lectura)
---------------------------------------------------------------------------
function Le.Partes(id)
	id = tonumber(id)
	if not id then return nil end
	local n = tonumber(juego("GetAchievementNumCriteria", id)) or 0
	if n <= 0 then return nil end
	local out = {}
	for i = 1, min(n, Le.MAX_PARTES) do
		local nombre, tipo, hecho, cant, req, _, _, asset = juego("GetAchievementCriteriaInfo", id, i)
		out[#out + 1] = { nombre = type(nombre) == "string" and nombre ~= "" and nombre or nil, tipo = tonumber(tipo),
			hecho = hecho and true or false, cantidad = tonumber(cant) or 0, requerido = tonumber(req) or 0, id = tonumber(asset) }
	end
	return out
end

-- Los retos sin hacer: { { id, nombre, partes, hechas } }
local function leerRetos()
	local cats = juego("GetCategoryList")
	if type(cats) ~= "table" then return {} end
	local out, vistos = {}, {}
	for _, cat in ipairs(cats) do
		local total = tonumber(juego("GetCategoryNumAchievements", cat)) or 0
		for k = 1, min(total, Le.MAX_RETOS) do
			local id, nombre, _, hecho = juego("GetAchievementInfo", cat, k)
			id = tonumber(id)
			if id and not vistos[id] and not hecho then
				vistos[id] = true
				out[#out + 1] = { id = id, nombre = type(nombre) == "string" and nombre or nil }
				if #out >= Le.MAX_RETOS then return out end
			end
		end
	end
	return out
end

function Le.Retos() return leerRetos() end

---------------------------------------------------------------------------
-- Dónde queda cada parte
---------------------------------------------------------------------------
local function aqui() return M.Aqui and M.Aqui() or nil end

local function lugarDe(ref, desde)
	local D = AD()
	if not (D and D.Lugares and ref) then return nil end
	local ok, ls = pcall(D.Lugares, ref)
	if not (ok and type(ls) == "table") then return nil end
	local mejor, mc
	for _, p in ipairs(ls) do
		if type(p) == "table" and p.map and p.x and p.y then
			local c = desde and M.LineaRecta and M.LineaRecta(desde, p) or 0
			c = tonumber(c) or M.LEJOS or 3600
			if not mc or c < mc then mejor, mc = p, c end
		end
	end
	return mejor, mc
end

-- El lugar de una parte: { map, x, y, zona, qid } y lo que se tarda | nil
local function lugarParte(p, desde)
	local D = AD()
	if p.tipo == Le.TIPO.criatura and p.id then
		local l, c = lugarDe(p.id, desde)
		if l then return { map = l.map, x = l.x, y = l.y, zona = M.Zona(l.map) }, c end
		-- Un jefe dentro de una mazmorra: la flecha va a su entrada (AD.EntradaMazmorra).
		local mundo = D and D.Mundo and select(2, pcall(D.Mundo, p.id))
		local inst = type(mundo) == "table" and type(mundo[1]) == "table" and tonumber(mundo[1].c) or nil
		local e = inst and D.EntradaMazmorra and select(2, pcall(D.EntradaMazmorra, inst))
		if type(e) == "table" and e.map and e.x and e.y then
			local nombre = D.Nombre and select(2, pcall(D.Nombre, "instancia", inst))
			local cc = desde and M.LineaRecta and tonumber(M.LineaRecta(desde, e)) or M.LEJOS or 3600
			return { map = e.map, x = e.x, y = e.y, zona = type(nombre) == "string" and nombre or M.Zona(e.map) }, cc
		end
	elseif p.tipo == Le.TIPO.mision and p.id then
		local C = N.Cliente
		if C and C.EnMision and C.EnMision(p.id) then return { qid = p.id }, 0 end
		local m = D and D.Mision and select(2, pcall(D.Mision, p.id))
		local quien = type(m) == "table" and type(m.inicio) == "table" and m.inicio[1]
		if quien then
			local l, c = lugarDe(quien, desde)
			if l then return { map = l.map, x = l.x, y = l.y, zona = M.Zona(l.map), qid = p.id }, c end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- El reto en tu camino
---------------------------------------------------------------------------
local cache = { t = -1e9 }
function Le.Olvidar() cache = { t = -1e9 } end

local function armar()
	local desde = aqui()
	local mejor
	for _, r in ipairs(leerRetos()) do
		local partes = Le.Partes(r.id)
		if partes and #partes > 1 then
			local hechas = 0
			for _, p in ipairs(partes) do if p.hecho then hechas = hechas + 1 end end
			local total = #partes
			if hechas < total then
				local cerca, cc
				for _, p in ipairs(partes) do
					if not p.hecho then
						local l, c = lugarParte(p, desde)
						if l and (not cc or c < cc) then cerca, cc = { nombre = p.nombre, tipo = p.tipo, id = p.id }, c
							for k, x in pairs(l) do cerca[k] = x end
						end
					end
				end
				-- Lo que está más a la mano primero; luego lo que ya va más avanzado.
				local peso = (hechas / total) + (cerca and (2 + max(0, 1 - (cc or 0) / 1800)) or 0)
				if not mejor or peso > mejor.peso then
					mejor = { peso = peso, id = r.id, nombre = r.nombre, hechas = hechas, total = total, faltan = total - hechas, parte = cerca }
				end
			end
		end
	end
	-- Sin nada a la mano, solo un reto que ya va por la mitad (lo demás estorba).
	if mejor and not mejor.parte and mejor.hechas / mejor.total < 0.5 then return nil end
	return mejor
end

function Le.EnCamino()
	local t = GetTime and GetTime() or 0
	if cache.listo and t - cache.t < Le.CACHE then return cache.r end
	if enCombate() and cache.listo then return cache.r end
	local ok, r = pcall(armar)
	cache.t, cache.listo, cache.r = t, true, ok and r or nil
	return cache.r
end

function Le.Guiar(e)
	e = e or Le.EnCamino()
	local p = e and e.parte
	if not p then return false, "sinLugar" end
	if enCombate() then
		M.TrasPelea(L["Reto del Legado"], "legado", function() Le.Guiar(e) end, "llevo")
		return false, "combat"
	end
	if p.qid and not p.map and AlfaRuta and AlfaRuta.LlevameMision then return AlfaRuta.LlevameMision(p.qid) end
	local Ir = M.IrMision
	local t = Ir and Ir.Viajar and p.map and Ir.Viajar({ map = p.map, x = p.x, y = p.y }, p.nombre or e.nombre, L["Reto del Legado"])
	if not t then return false, "flecha" end
	M.Empezar()
	M.Aviso(L["Reto del Legado"], format(L["Vamos por %s, para «%s». Sigue la flecha."], p.nombre or L["lo que te falta"], e.nombre or L["tu reto"]), { icono = "ic-flecha" })
	return true
end

function Le.Tarjeta()
	-- (sin los datos de Alfa todavía: se piden un momento después, Historias.lua)
	if enCombate() or (M.DatosParaHoy and not M.DatosParaHoy()) then return nil end
	local e = Le.EnCamino()
	if not e then return nil end
	local partes = { format(L["llevas %d de %d"], e.hechas, e.total) }
	local p = e.parte
	if p and p.nombre then
		partes[#partes + 1] = p.zona and format(L["el más cercano: %s (%s)"], p.nombre, p.zona) or format(L["el más cercano: %s"], p.nombre)
	end
	local t = {
		clave = "legado", icono = "ic-nivel", tono = "oro", sobre = L["Reto del Legado"],
		titulo = e.nombre or L["Un reto del Legado"], texto = table.concat(partes, "  \194\183  "),
		ayuda = L["Los retos del Legado dan puntos a toda tu cuenta. Este es el que tienes más a la mano."],
		descartarClave = "hoy.legado." .. tostring(e.id),
	}
	if p then t.accion = { texto = L["Guíame"], icono = "ic-seguir", alClic = function() Le.Guiar(e) end } end
	return t
end

---------------------------------------------------------------------------
-- Lya: el reto de Hoy avanzó (una línea, una vez por parte)
---------------------------------------------------------------------------
local visto = {} -- id del reto -> partes hechas (lo último que se vio)
local function revisarAvance()
	local e = cache.r
	if not (e and e.id) or enCombate() then return end
	local partes = Le.Partes(e.id)
	if not partes then return end
	local hechas = 0
	for _, p in ipairs(partes) do if p.hecho then hechas = hechas + 1 end end
	local antes = visto[e.id]
	visto[e.id] = hechas
	if not antes or hechas <= antes then return end
	Le.Olvidar()
	if hechas >= #partes then return end -- (el reto cumplido lo festeja el juego)
	local Ly = rawget(_G, "AlfaLya")
	if type(Ly) == "table" and type(Ly.Decir) == "function" then
		pcall(Ly.Decir, format(L["¡Uno menos para «%s»! Llevas %d de %d de ese reto del Legado."], e.nombre or L["tu reto"], hechas, #partes),
			{ id = "legado." .. e.id .. "." .. hechas })
	end
end

local pronto = false
local function alCambiar()
	if pronto then return end
	pronto = true
	N.Despues(2, function()
		pronto = false
		N.Intentar("rutas.legado", revisarAvance)
	end)
end
-- (lo primero que se ve es la línea de partida: no se festeja lo que ya tenías)
-- Solo con lo ya armado (lo que viste en Hoy): CRITERIA_UPDATE llega con cada
-- criatura que matas y aquí no se recorre nada de nuevo.
local function anotarBase()
	local e = cache.r
	if e and e.id and visto[e.id] == nil then visto[e.id] = e.hechas end
end
N.Evento("CRITERIA_UPDATE", function()
	if not cache.r then return end -- (nada armado: nada que contar)
	anotarBase()
	alCambiar()
end)
N.Evento("ACHIEVEMENT_EARNED", function() Le.Olvidar() end)
N.Escuchar("ALFA_DATOS_LISTOS", function() Le.Olvidar() end)

---------------------------------------------------------------------------
-- Lo que solo se ve en el juego
---------------------------------------------------------------------------
if N.Confirmar then
	N.Confirmar("rutas", {
		{ id = "legadoCamino", area = L["Reto del Legado"], titulo = L["Los retos del Legado en tu camino"],
			texto = L["1. Con un personaje de nivel 15 o más, abre «Cómo voy».\n2. Mira «Para ti ahora».\nFunciona si: sale «Reto del Legado» con lo que te falta (por ejemplo, los jefes de las mazmorras de tu nivel) y «Guíame» pone la flecha en el más cercano. Si no sale nada, escribe /dump GetAchievementCriteriaInfo(id, 1) con el id de un reto y cuéntanos qué tipo dice."],
			abrir = function() if N.Abrir then N.Abrir("inicio") end end },
	})
end

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.LegadoEnCamino = function() return Le.EnCamino() end
AlfaRuta.LegadoTarjeta = function() return Le.Tarjeta() end
AlfaRuta.LegadoPartes = function(id) return Le.Partes(id) end
AlfaRuta.LegadoGuiar = function() return Le.Guiar() end
