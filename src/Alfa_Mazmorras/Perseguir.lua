-- Alfa - Mazmorras: perseguir una pieza de un jefe (1.9.9). toxic3000 / La Jauría. GPL-3.0.
--
-- En la pestaña Botín, un clic en una pieza que te mejora la pone en tus Planes: su propio plan, con el jefe que la suelta, su
-- probabilidad aproximada (la de los datos de Alfa; lo que solo se ha visto caer no lleva número) y tus intentos. Es la meta de objeto
-- de siempre (Alfa_Rutas/Planes.lua) con el jefe puesto; el plan que sigues no cambia.
--
-- Un intento = una vuelta en que cayó ese jefe contigo dentro (ALFA_MAZMORRA_VUELTA «jefe», Vuelta.lua: una vez por vuelta).
-- Se cumple al tenerla, o al ponerte algo que ya la iguala o la supera (se mira al cambiar tu equipo, fuera de combate y con los
-- talentos con que la elegiste: probarte otra rama no la cierra). La tarjeta de la tirada dice «¡Es la que buscas!».
--
-- Guarda, por personaje: N.DatosPersonaje("mazmorras").persigue[item] = { key, jid, desde, n, t, rama, mejor }
--
--   Pg.Busco(item) -> plan, meta | nil           la persigues y todavía no la tienes
--   Pg.Celda(c, e, key, jefe)                     le pone a su celda del botín lo que hace el clic
--   Pg.Empezar(item, key, jefe, pct) -> plan      jefe = uno de D.Jefes(key)
--   Pg.De(item) -> { n, mejor, ... } | nil       (AlfaMazmorras.Persigue)
--   Pg.Ir(key) -> true, ¿ya estás dentro? | false (AlfaMazmorras.IrPorPieza)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local ID = D.ID

local type, pairs, ipairs, tostring, tonumber, rawget = type, pairs, ipairs, tostring, tonumber, rawget
local format = string.format

local Pg = {}
M.Perseguir = Pg
Pg.TOPE = 20 -- piezas recordadas por personaje

local function planes(clave, ...)
	local P = rawget(_G, "AlfaPlanes")
	if type(P) ~= "table" then return nil end
	return D.Llamar(P[clave], ...)
end
local function guardado()
	local d = N.DatosPersonaje(ID)
	if type(d.persigue) ~= "table" then d.persigue = {} end
	return d.persigue
end
local function ahora() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function rama()
	local E = D.Equipo()
	local r = E and E.Rama and D.Llamar(E.Rama)
	return type(r) == "string" and r or ""
end

function Pg.De(item)
	local e = guardado()[tonumber(item) or 0]
	return type(e) == "table" and e or nil
end

function Pg.Busco(item)
	item = tonumber(item)
	if not item or not Pg.De(item) then return nil end
	return planes("Perseguido", item)
end

function Pg.Empezar(item, key, jefe, pct)
	item = tonumber(item)
	if not (item and type(key) == "string" and type(jefe) == "table" and jefe.id ~= nil) then return nil end
	local C = N.Cliente
	local nombre = C and D.Llamar(C.NombreObjeto, item) or nil
	local pl, nuevo = planes("Perseguir", { item = item, nombre = nombre,
		jefe = { key = key, jid = jefe.id, npc = jefe.npc, nombre = jefe.nombre, donde = D.Nombre(key), pct = pct } })
	if not pl then return nil end
	local g = guardado()
	if not g[item] or g[item].mejor then
		local n, viejo = 0, nil
		for k, e in pairs(g) do
			n = n + 1
			if not viejo or (tonumber(e.desde) or 0) < (tonumber(g[viejo].desde) or 0) then viejo = k end
		end
		if n >= Pg.TOPE and viejo then g[viejo] = nil end
		g[item] = { key = key, jid = tostring(jefe.id), desde = ahora(), n = 0, rama = rama() }
	end
	return pl, nuevo
end

---------------------------------------------------------------------------
-- La celda del botín: tu clic
---------------------------------------------------------------------------
function Pg.Celda(c, e, key, jefe)
	if type(rawget(_G, "AlfaPlanes")) ~= "table" or type(AlfaPlanes.Perseguir) ~= "function" then return end
	local pl = Pg.Busco(e.id)
	if pl then
		c.marca, c.marcaTexto = "busca", nil
		c.ayuda = L["La buscas: clic para ver su plan."]
		c.alClic = function() planes("Abrir", pl.id) end
		return
	end
	c.ayuda = L["Clic: la pongo en tus Planes y cuento tus intentos."]
	c.alClic = function()
		local nuevo = Pg.Empezar(e.id, key, jefe, e.chance)
		if not nuevo then return end
		N.Kit.Aviso({ pedido = true, titulo = L["La buscas desde ahora"], icono = "ic-seguir", tono = "acento",
			texto = format(L["%s está en tus Planes: cada vez que caiga su jefe cuenta un intento."], c.nombre or L["Objeto"]),
			accion = { texto = L["Ver su plan"], alClic = function() planes("Abrir", nuevo.id) end } })
		if M.V and M.V.RefrescarPronto then M.V.RefrescarPronto(0.1) end
	end
end

---------------------------------------------------------------------------
-- Los intentos y el final
---------------------------------------------------------------------------
N.Escuchar("ALFA_MAZMORRA_VUELTA", function(que, key, jid)
	if que ~= "jefe" or jid == nil then return end
	local cambio = false
	for item, e in pairs(guardado()) do
		if type(e) == "table" and e.key == key and e.jid == tostring(jid) and Pg.Busco(item) then
			e.n, e.t = (tonumber(e.n) or 0) + 1, ahora()
			cambio = true
		end
	end
	if cambio then
		planes("RevisarPiezas")
		if M.V and M.V.RefrescarPronto then M.V.RefrescarPronto(0.5) end
	end
end)

-- ¿Lo que llevas puesto ya la iguala o la supera? Solo con un sí claro: sin datos de la pieza o de lo puesto, no.
local function superada(item, e)
	if e.rama ~= rama() then return false end
	local E = D.Equipo()
	if not (E and E.QueMejora) or (E.Activo and not D.Llamar(E.Activo)) then return false end
	local C = N.Cliente
	local r = D.Llamar(E.QueMejora, C and D.Llamar(C.EnlaceObjeto, item) or item)
	return type(r) == "table" and r.usable and not r.incompleto and not r.puesto and type(r.delta) == "number" and r.delta <= 0 or false
end

function Pg.Revisar(equipo)
	local busca = false
	for item, e in pairs(guardado()) do
		if type(e) == "table" and not e.mejor and Pg.Busco(item) then
			busca = true
			if equipo and superada(item, e) then e.mejor = true end
		end
	end
	if busca then planes("RevisarPiezas") end
end

local function luego(clave, seg, equipo)
	if next(guardado()) == nil then return end
	N.UnaSiNo("mazmorras.perseguir." .. clave, seg, function() Pg.Revisar(equipo) end, { fueraDeCombate = true })
end
N.Evento("PLAYER_EQUIPMENT_CHANGED", function() luego("equipo", 2, true) end)
N.Evento("BAG_UPDATE_DELAYED", function() luego("bolsas", 1) end)

function Pg.Ir(key)
	if type(key) ~= "string" then return false end
	if D.MazmorraActual() == key then
		if M.V then M.V.AbrirMazmorra(key, "botin") end
		return true, true
	end
	return D.GuiarEntrada(key) and true or false
end

AlfaMazmorras = type(rawget(_G, "AlfaMazmorras")) == "table" and rawget(_G, "AlfaMazmorras") or {}
AlfaMazmorras.Persigue = Pg.De
AlfaMazmorras.IrPorPieza = Pg.Ir
