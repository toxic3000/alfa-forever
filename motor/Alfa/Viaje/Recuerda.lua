-- Alfa - Viaje: los lugares donde te atoras siempre (2.0.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Atorado.lua cierra 30 minutos el tramo donde te atoras; al otro día la flecha te volvía a mandar por ahí. Aquí se
-- recuerda, por personaje, cada lugar donde te atoraste, y con dos días distintos ese tramo empieza ya cerrado cuando
-- entras: la flecha lo rodea desde el principio (si no hay otro paso, lo usa: Senderos.lua, CIERRE_YD).
--   * solo lo que cierra el atoro mismo (At.Paso). Lo que se cierra porque caíste ahí, o con «Por aquí no», no se guarda:
--     de una pelea o de un capricho no se aprende que no haya paso;
--   * tope: LUGARES por personaje (se va el que lleva más tiempo sin repetirse) y CELDAS_MAX celdas de cada uno; el que
--     no se repite en VENCE días se olvida, y se vuelve a probar;
--   * «ya puedo pasar» en el mapa (Alfa_Mundo/Cerrados.lua) olvida también lo recordado.
-- AlfaCharDB.alfaViaje.atoros = { "c,x,y,días,día,hora,R:C:R:C…" }: un texto de unos 60 bytes por lugar.
--
--   P.Atorado.Recordar(c, x, y, celdas)   te atoraste aquí y se cerraron esas celdas (R1, C1, R2, C2…)
--   V.AtorosFirmes() -> cuántos lugares llevan dos días o más        V.OlvidarAtoros() -> cuántos se olvidaron
--   P.Atorado.Aplicar() -> celdas cerradas al entrar

local V, B = AlfaViaje, AlfaBase
local P = V._p
local At = P.Atorado

local type, tonumber, floor, concat, remove = type, tonumber, math.floor, table.concat, table.remove

local LUGARES, CELDAS_MAX = 12, 8
local JUNTO = 25          -- yd: es el mismo lugar
local DIAS = 2            -- días distintos para darlo por cierto
local APARTE = 4 * 3600   -- s entre uno y otro (jugar pasada la medianoche no son dos días)
local VENCE = 30 * 86400
local SESION = 7 * 86400  -- s que dura cerrado (toda la sesión)
At.SESION = SESION

local function lista(crea)
	local d = P.Personaje and P.Personaje()
	if type(d) ~= "table" then return nil end
	if type(d.atoros) ~= "table" then
		if not crea then return nil end
		d.atoros = {}
	end
	return d.atoros
end

local function leer(t)
	if type(t) ~= "string" then return nil end
	local c, x, y, n, dia, hora, cs = t:match("^(%d+),(%-?%d+),(%-?%d+),(%d+),(%d+),(%d+),([%d:]+)$")
	if not c then return nil end
	local celdas = {}
	for R, C in cs:gmatch("(%d+):(%d+)") do celdas[#celdas + 1], celdas[#celdas + 2] = tonumber(R), tonumber(C) end
	return { c = tonumber(c), x = tonumber(x), y = tonumber(y), n = tonumber(n), dia = tonumber(dia), hora = tonumber(hora), celdas = celdas }
end

local function escribir(l)
	return concat({ l.c, l.x, l.y, l.n, l.dia, l.hora, concat(l.celdas, ":") }, ",")
end

-- Lo que sirve de la lista (lo dañado y lo viejo se quita)
local function vigentes(crea)
	local g = lista(crea)
	if not g then return nil, {} end
	local ahora, out = time(), {}
	for i = #g, 1, -1 do
		local l = leer(g[i])
		if l and #l.celdas >= 2 and ahora - l.hora < VENCE then table.insert(out, 1, l) else remove(g, i) end
	end
	return g, out
end

local function cerrar(l)
	local Se = P.Senderos
	return Se and Se.Cerrar and Se.Cerrar(l.c, l.celdas, SESION) or 0
end

function At.Recordar(c, x, y, celdas)
	if not (type(c) == "number" and x and y and type(celdas) == "table" and #celdas >= 2) then return end
	local g, ls = vigentes(true)
	if not g then return end
	local ahora, hoy = time(), tonumber(date("%Y%m%d")) or 0
	local i, l
	for k = 1, #ls do
		if ls[k].c == c and (ls[k].x - x) ^ 2 + (ls[k].y - y) ^ 2 < JUNTO * JUNTO then i, l = k, ls[k] break end
	end
	if l then
		if l.dia == hoy or ahora - l.hora < APARTE then return end
		l.n, l.dia, l.hora = l.n + 1, hoy, ahora
		remove(g, i)
	else
		if #g >= LUGARES then remove(g, 1) end
		l = { c = c, x = floor(x + 0.5), y = floor(y + 0.5), n = 1, dia = hoy, hora = ahora }
	end
	-- (lo que se cerró hoy es lo que vale: el camino pudo cambiar)
	l.celdas = {}
	for k = 1, math.min(#celdas, CELDAS_MAX * 2) do l.celdas[k] = celdas[k] end
	g[#g + 1] = escribir(l)
	if l.n >= DIAS then cerrar(l) end
end

function At.Aplicar()
	local n, _, ls = 0, vigentes()
	for k = 1, #ls do if ls[k].n >= DIAS then n = n + cerrar(ls[k]) end end
	return n
end

function V.AtorosFirmes()
	local n, _, ls = 0, vigentes()
	for k = 1, #ls do if ls[k].n >= DIAS then n = n + 1 end end
	return n
end

function V.OlvidarAtoros()
	local g = lista()
	local n = g and #g or 0
	for k = n, 1, -1 do g[k] = nil end
	return n
end

if B.Evento then
	local ya
	B.Evento("PLAYER_ENTERING_WORLD", function()
		if ya then return end
		ya = true
		B.Intentar("flecha.atoros", At.Aplicar)
	end)
end
