-- Alfa - Rutas: «Por terminar» de Mis misiones, por zona, por continente o todas juntas (toxic3000 / La Jauría).
-- GPL-3.0.
--
-- 1.7.8 (pedido de Toxic: «separar misiones por mapa o zona o ambas»). Antes «Por terminar» era una lista plana.
-- Ahora se agrupan (ajuste rutas.agrupar, de fábrica «zona»):
--   zona        una cabecera por zona con su cuenta; las de mazmorra juntas por mazmorra;
--   continente  una cabecera por continente (las de mazmorra, en el de su entrada);
--   todas       la lista de siempre;
--   rinde       (1.9.5) todas juntas, la que más experiencia da por el tiempo que toma primero (el orden lo pone Pagina.lua).
-- Orden: el grupo donde estás primero, luego los más cercanos (los segundos que midió «¿Qué quieres hacer?»,
-- Hacer.lua) y, sin medida, los de tu continente; «Otras misiones» (sin zona sabida) al final.
-- La zona sale de lo que ya existe: el encabezado de tu registro (lo que el juego te enseña) y, de los datos de Alfa,
-- el área de la misión (AlfaDatos.Mision(q).area: mazmorra con AD.MazmorraDeArea, mapa con AD.MapaDeArea). Nada
-- pesado: lo de cada misión se guarda la primera vez (solo con los datos ya cargados: nunca los carga), y entre una
-- misión y otra la página respira (N.Respiro).
--   Zm.Modo() -> "zona" | "continente" | "todas" | "rinde"     Zm.PonerModo(v)
--   Zm.Agrupar(lista, modo) -> { { clave, nombre, misiones, aqui, mazmorra, todas }, ... }
--   Zm.Plegado(clave) / Zm.Plegar(clave, si)          (cada grupo se pliega; se recuerda mientras juegas)
--   Zm.Olvidar()                                       (para el banco: vuelve a leer cada misión)
-- 1.7.9 (59): dentro de una mazmorra que se sabe y con misiones de ahí, los grupos de otras zonas empiezan
-- escondidos (g.fuera) y la página los cuenta en una sola línea («y N misiones de otras zonas»); solo esa visita: al
-- salir, como estaban. Sin saber la mazmorra (o sin misiones de ahí), nada se esconde.
--   Zm.VerOtras()        (el clic en esa línea: lo de otras zonas, a la vista hasta salir)
--   Zm.Visita() -> { mz, verOtras } | nil

local ADDON, M = ...
local L, N = M.L, M.N

local Zm = {}
M.MisionesZonas = Zm

local type, pcall, ipairs, tonumber, select, sort, huge = type, pcall, ipairs, tonumber, select, table.sort, math.huge
local format = string.format

local MODOS = { zona = true, continente = true, todas = true, rinde = true }
Zm.FABRICA = "zona"

function Zm.Modo()
	local v = N.Ajuste(M.ID .. ".agrupar")
	if type(v) == "string" and MODOS[v] then return v end
	return Zm.FABRICA
end

function Zm.PonerModo(v)
	if not MODOS[v] then v = Zm.FABRICA end
	N.PonerAjuste(M.ID .. ".agrupar", v)
end

-- (cada grupo se pliega; mientras juegas, no entre sesiones: menos cosas guardadas)
local plegados = {}
function Zm.Plegado(clave) return plegados[clave] == true end
function Zm.Plegar(clave, si) plegados[clave] = si and true or nil end

-- (1.7.9, 59: la visita a la mazmorra donde estás)
local visita
function Zm.Visita() return visita end
function Zm.VerOtras() if visita then visita.verOtras = true end end
-- (revisión: cada pantalla de carga termina la visita, aunque Mis misiones esté cerrada al salir; antes solo se
-- olvidaba al repintar la página afuera, y otra vuelta a la misma mazmorra seguía con lo de otras zonas a la vista)
N.Evento("PLAYER_ENTERING_WORLD", function() visita = nil end)

local function AD()
	local a = rawget(_G, "AlfaDatos")
	return type(a) == "table" and a or nil
end

local function texto(v)
	v = N.Leer(v)
	if type(v) == "string" and v ~= "" then return v end
	return nil
end

-- El encabezado de tu registro de cada misión (lo que el juego te enseña: la zona o la mazmorra). qid -> nombre.
-- Un valor secreto (en una mazmorra el juego puede darlos) no se compara ni se guarda.
local function encabezados()
	local out = {}
	local q = rawget(_G, "C_QuestLog")
	if not (type(q) == "table" and q.GetNumQuestLogEntries and q.GetInfo) then return out end
	local ok, n = pcall(q.GetNumQuestLogEntries)
	n = ok and N.LeerNumero(n) or 0
	local cab
	for i = 1, n do
		local ok2, info = pcall(q.GetInfo, i)
		if ok2 and type(info) == "table" then
			if N.Si(info.isHeader) then
				cab = texto(info.title)
			else
				local id = N.LeerNumero(info.questID)
				if id and id > 0 and cab then out[id] = cab end
			end
		end
	end
	return out
end

-- Lo de cada misión (no cambia mientras la llevas): { cab, nombre, mapa, mz, area }.
local cache = {}
function Zm.Olvidar() cache = {} end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return a end
	return nil
end

local function deMision(qid, cab)
	local c = cache[qid]
	if c and c.cab == cab then return c end
	local ad = AD()
	local listo = ad and llamar(ad.Listo) == true
	local area, mz, mapa
	if listo then
		local m = llamar(ad.Mision, qid)
		area = type(m) == "table" and tonumber(m.area) or nil
		if area and area > 0 then
			mz = tonumber(llamar(ad.MazmorraDeArea, area))
			if mz then
				local e = llamar(ad.EntradaMazmorra, mz)
				mapa = type(e) == "table" and tonumber(e.map) or nil
			else
				mapa = tonumber(llamar(ad.MapaDeArea, area))
			end
		else
			area = nil
		end
	end
	local Cl = N.Cliente
	local deArea = area and Cl and texto(llamar(Cl.NombreArea, area)) or nil
	local nombre
	if mz then
		nombre = deArea or cab -- (la mazmorra con su nombre: el encabezado puede ser la ciudad)
	else
		nombre = cab or (mapa and M.Zona(mapa)) or deArea
	end
	c = { cab = cab, nombre = nombre, mapa = mapa, mz = mz, area = area }
	-- (sin los datos cargados no se guarda: cuando carguen, se sabe más)
	if listo or not ad then cache[qid] = c end
	return c
end
Zm.DeMision = deMision
-- 1.8.2 (10): el nombre de la zona de una misión (para «Pedir grupo»): la del encabezado de tu registro o la de sus
-- datos (la mazmorra, si es de una). -> nombre | nil
function Zm.ZonaDe(qid)
	qid = tonumber(qid)
	if not qid then return nil end
	return deMision(qid, encabezados()[qid]).nombre
end

-- Dónde estás: { zona = uiMapID, c = continente, nombre, texto (el del juego), mz = instancia }.
local function octavo(ok, ...)
	if not ok then return nil end
	return N.LeerNumero((select(8, ...)))
end
local function dondeEstoy()
	local Cl = N.Cliente
	local yo = {}
	local dentro = rawget(_G, "IsInInstance")
	if type(dentro) == "function" then
		local ok, si = pcall(dentro)
		if ok and N.Si(si) then
			local gi = rawget(_G, "GetInstanceInfo")
			if type(gi) == "function" then yo.mz = octavo(pcall(gi)) end
		end
	end
	yo.zona = Cl and tonumber(llamar(Cl.ZonaUnidad, "player")) or nil
	yo.nombre = yo.zona and M.Zona(yo.zona) or nil
	yo.texto = texto(llamar(rawget(_G, "GetRealZoneText")))
	local mapa = yo.zona
	if not mapa and yo.mz then
		local e = AD() and llamar(AD().EntradaMazmorra, yo.mz)
		mapa = type(e) == "table" and tonumber(e.map) or nil
	end
	yo.c = mapa and Cl and tonumber(llamar(Cl.Continente, mapa)) or nil
	return yo
end
Zm.DondeEstoy = dondeEstoy

local function continente(mapa)
	local Cl = N.Cliente
	return mapa and Cl and tonumber(llamar(Cl.Continente, mapa)) or nil
end

local OTRAS = "otras"
local function lejos() return M.Indice and tonumber(M.Indice.LEJOS) or huge end

-- lista: { { qid, seg, ... } } (la de Pagina.lua). -> grupos en su orden.
function Zm.Agrupar(lista, modo)
	modo = MODOS[modo] and modo or Zm.Modo()
	lista = lista or {}
	if modo == "todas" or modo == "rinde" or #lista == 0 then
		return { { clave = "todas", misiones = lista, todas = true } }
	end
	local cabs = encabezados()
	local yo = dondeEstoy()
	local grupos, porClave = {}, {}
	for _, m in ipairs(lista) do
		N.Respiro()
		local d = deMision(m.qid, cabs[m.qid])
		-- (revisión: una de Forever sin datos de Alfa cuyo encabezado es la zona donde estás: su mapa es el tuyo,
		-- así «Por continente» no la manda a «Otras misiones»)
		local dMapa = d.mapa
		if not dMapa and not d.mz and d.cab and yo.zona and (d.cab == yo.nombre or d.cab == yo.texto) then dMapa = yo.zona end
		local clave, nombre, mapa
		if modo == "continente" then
			local c = continente(dMapa)
			if c then clave, nombre, mapa = "c:" .. c, M.Zona(c) or L["Otras misiones"], c end
		elseif d.mz then
			clave, nombre, mapa = "mz:" .. d.mz, d.nombre and format(L["%s (mazmorra)"], d.nombre) or L["Una mazmorra"], d.mapa
		elseif d.nombre then
			clave, nombre, mapa = "z:" .. d.nombre, d.nombre, dMapa
		end
		if not clave then clave, nombre = OTRAS, L["Otras misiones"] end
		local g = porClave[clave]
		if not g then
			g = { clave = clave, nombre = nombre, mapa = mapa, mz = modo == "zona" and d.mz or nil, mazmorra = modo == "zona" and d.mz ~= nil,
				misiones = {}, seg = huge, otras = clave == OTRAS }
			porClave[clave] = g
			grupos[#grupos + 1] = g
		end
		g.misiones[#g.misiones + 1] = m
		local s = tonumber(m.seg) -- (I.LEJOS = no se pudo medir: cuenta como sin medida)
		if s and s < lejos() and s < g.seg then g.seg = s end
		if not g.mapa and mapa then g.mapa = mapa end
		if modo == "zona" and not g.cab and d.cab then g.cab = d.cab end
	end
	for _, g in ipairs(grupos) do
		if g.otras then
			g.aqui = false
		elseif modo == "continente" then
			g.aqui = yo.c ~= nil and g.mapa == yo.c
		elseif g.mz then
			g.aqui = yo.mz ~= nil and g.mz == yo.mz
		else
			g.aqui = not yo.mz and ((yo.zona ~= nil and g.mapa == yo.zona)
				or (yo.nombre ~= nil and (g.nombre == yo.nombre or g.cab == yo.nombre))
				or (yo.texto ~= nil and (g.nombre == yo.texto or g.cab == yo.texto))) or false
		end
		g.tuContinente = yo.c ~= nil and (modo == "continente" and g.mapa == yo.c or continente(g.mapa) == yo.c) or false
	end
	-- 1.7.9 (59): dentro de la mazmorra (sabida y con misiones de ahí), lo de otras zonas, escondido esta visita
	local mzAqui
	if modo == "zona" and yo.mz then
		for _, g in ipairs(grupos) do if g.aqui and g.mz == yo.mz then mzAqui = yo.mz end end
	end
	if not mzAqui then
		if not yo.mz then visita = nil end
	elseif not (visita and visita.mz == mzAqui) then
		visita = { mz = mzAqui }
	end
	if mzAqui and visita and not visita.verOtras then
		for _, g in ipairs(grupos) do if not g.aqui then g.fuera = true end end
	end
	sort(grupos, function(a, b)
		if a.aqui ~= b.aqui then return a.aqui end
		if a.otras ~= b.otras then return b.otras end
		if a.seg ~= b.seg then return a.seg < b.seg end
		if a.tuContinente ~= b.tuContinente then return a.tuContinente end
		return (a.nombre or "") < (b.nombre or "")
	end)
	return grupos
end
