-- Alfa - Recolección: saber qué recolectaste y dónde (toxic3000 / La Jauría, GPL-3.0).
--
-- Con lo que dice el juego en cada paso (1.5.0: reescrito por Alfa, sin nada
-- de otros addons):
--   UNIT_SPELLCAST_SENT      vas a minar, herborizar, abrir o forzar: el juego
--                            da el nombre de lo que tocas y aquí se anota dónde estás
--   UNIT_SPELLCAST_SUCCEEDED terminó: ese nodo cuenta una vez más
--   LOOT_OPENED              el botín va al historial, y su origen
--                            (GetLootSourceInfo: el GUID trae el id del objeto del
--                            juego) dice qué era aunque el nombre no se conociera
--                            (el nombre se aprende) y cuenta los bancos de peces
-- Un objeto que el catálogo no trae (lo que solo tiene WoW Forever) queda como
-- recurso aprendido, con el nombre que le dio el juego (M.AgregarAprendido) y
-- guardado en N.Datos("recoleccion").recursos. Nada de esto corre en instancias.

local _, M = ...
local N = AlfaNucleo
local R = M.R

local pcall, type, tonumber, pairs, ipairs, max = pcall, type, tonumber, pairs, ipairs, math.max
local secreto = R.Secreto

-- Hechizos de recolección (todos sus rangos de Classic); otro ID con el mismo
-- nombre en tu idioma también cuenta.
local HECHIZOS = {
	[2575] = "mineria", [2576] = "mineria", [3564] = "mineria", [10248] = "mineria",
	[2366] = "hierbas", [2368] = "hierbas", [3570] = "hierbas", [11993] = "hierbas",
	[3365] = "tesoros", [1804] = "tesoros",
}
local BASE_HECHIZO = { [2575] = "mineria", [2366] = "hierbas", [3365] = "tesoros", [1804] = "tesoros" }

local nombresHechizo = {}
local function nombreHechizo(id)
	local n = nombresHechizo[id]
	if n ~= nil then return n or nil end
	local S = C_Spell
	local ok, nombre = false, nil
	if S and S.GetSpellName then ok, nombre = pcall(S.GetSpellName, id) end
	if ok and type(nombre) == "string" and not secreto(nombre) and nombre ~= "" then
		nombresHechizo[id] = nombre
		return nombre
	end
	return nil
end

local function tipoDeHechizo(spellID)
	if secreto(spellID) or type(spellID) ~= "number" then return nil end
	local t = HECHIZOS[spellID]
	if t ~= nil then return t or nil end
	local nombre = nombreHechizo(spellID)
	if not nombre then return nil end
	for id, tipo in pairs(BASE_HECHIZO) do
		if nombreHechizo(id) == nombre then
			HECHIZOS[spellID] = tipo
			return tipo
		end
	end
	HECHIZOS[spellID] = false
	return nil
end

---------------------------------------------------------------------------
-- Nombres: "Filón de cobre" -> grupo, por tipo de hechizo.
---------------------------------------------------------------------------
local function normalizar(s)
	s = s:gsub("|A.-|a", ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
	-- Mayúsculas con acento (UTF-8 de Latin-1) a minúsculas; el apóstrofo curvo al recto.
	s = s:gsub("\195[\128-\150\152-\158]", function(c) return "\195" .. string.char(c:byte(2) + 32) end)
	s = s:gsub("\226\128\153", "'")
	s = s:lower():gsub("^%s+", ""):gsub("%s+$", "")
	return s
end
R.Normalizar = normalizar

local porNombre -- tipo -> { [nombre normalizado] = grupo }

local function armarNombres()
	porNombre = {}
	for _, tipo in ipairs(M.TIPOS) do porNombre[tipo] = {} end
	for g, gr in ipairs(M.GRUPOS) do
		local t = porNombre[gr.tipo]
		local function poner(nombre)
			if type(nombre) == "string" and nombre ~= "" then
				local k = normalizar(nombre)
				if t[k] == nil then t[k] = g end
			end
		end
		poner(gr.es)
		poner(gr.en)
		poner(R.Nombre(g)) -- (en tu idioma, por el diccionario)
	end
	-- Los nombres que se aprendieron del botín.
	local aprendidos = R.Datos().nombres
	if type(aprendidos) == "table" then
		for tipo, lista in pairs(aprendidos) do
			local t = porNombre[tipo]
			if t and type(lista) == "table" then
				for k, clave in pairs(lista) do
					local g = M.porClave[clave]
					if g and t[k] == nil then t[k] = g end
				end
			end
		end
	end
end

function R.GrupoPorNombre(tipo, nombre, mapID)
	if not porNombre then armarNombres() end
	if type(nombre) ~= "string" or secreto(nombre) then return nil end
	local t = porNombre[tipo]
	local g = t and t[normalizar(nombre)]
	if g and M.GRUPOS[g].mapa and mapID and M.GRUPOS[g].mapa ~= mapID then return nil end
	return g
end

local function aprender(tipo, nombre, g)
	if not (tipo and type(nombre) == "string" and g) or secreto(nombre) then return end
	local D = R.Datos()
	if type(D.nombres) ~= "table" then D.nombres = {} end
	if type(D.nombres[tipo]) ~= "table" then D.nombres[tipo] = {} end
	local k = normalizar(nombre)
	if k == "" then return end
	D.nombres[tipo][k] = M.GRUPOS[g].clave
	if porNombre and porNombre[tipo] then porNombre[tipo][k] = g end
end

---------------------------------------------------------------------------
-- El botín abierto
---------------------------------------------------------------------------
local function numBotin()
	if not GetNumLootItems then return 0 end
	local ok, n = pcall(GetNumLootItems)
	if not ok or secreto(n) or type(n) ~= "number" then return 0 end
	return n
end

-- El ID del objeto del juego que dio el botín, si es un objeto (no un PNJ).
local function objetoDelBotin()
	if not GetLootSourceInfo then return nil end
	for slot = 1, numBotin() do
		local ok, guid = pcall(GetLootSourceInfo, slot)
		if ok and not secreto(guid) and type(guid) == "string" then
			local id = guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
			if id then return tonumber(id) end
		end
	end
	return nil
end

local function leerBotin()
	local objetos = {}
	if not (GetLootSlotLink and GetLootSlotInfo) then return objetos end
	for slot = 1, numBotin() do
		local ok, link = pcall(GetLootSlotLink, slot)
		if ok and not secreto(link) and type(link) == "string" then
			local id = tonumber(link:match("item:(%d+)"))
			if id then
				local ok2, _, _, cantidad = pcall(GetLootSlotInfo, slot)
				cantidad = ok2 and not secreto(cantidad) and tonumber(cantidad) or 1
				objetos[id] = (objetos[id] or 0) + max(1, cantidad)
			end
		end
	end
	return objetos
end

---------------------------------------------------------------------------
-- El seguimiento de un lanzamiento
---------------------------------------------------------------------------
local seg = {}            -- tipo, cast, hechizo, mapa, x, y, nombre, g, termino, contado
local ultimo = 0          -- GetTime() del último nodo anotado

local function limpiar() for k in pairs(seg) do seg[k] = nil end end

-- El objeto que más da un botín (el ícono de un recurso aprendido).
local function principal(objetos)
	local mejor, n = nil, 0
	for id, c in pairs(objetos or {}) do
		if c > n or (c == n and mejor and id < mejor) then mejor, n = id, c end
	end
	return mejor
end

-- -> el grupo nuevo | nil. Guardado: N.Datos("recoleccion").recursos[id] = { t, n, i }
function R.AprenderRecurso(oid, tipo, nombre, objetos)
	if type(nombre) ~= "string" or nombre == "" or secreto(nombre) or not M.AgregarAprendido then return nil end
	local item = principal(objetos)
	local g = M.AgregarAprendido(oid, tipo, nombre, item)
	if not g then return nil end
	local D = R.Datos()
	if type(D.recursos) ~= "table" then D.recursos = {} end
	D.recursos[oid] = { t = tipo, n = nombre, i = item }
	porNombre = nil
	if R.Refiltrar then R.Refiltrar() end
	return g
end

local function anotar(g, mapID, x, y, objectID)
	R.Registrar(g, mapID, x, y, objectID)
	R.Anotar(g, mapID)
	ultimo = GetTime()
	if M.Ruta and M.Ruta.Recolectado then M.Ruta.Recolectado(mapID, x, y) end
end

local function alEnviar(_, unidad, objetivo, castGUID, spellID)
	if secreto(unidad) or unidad ~= "player" then return end
	limpiar()
	if secreto(objetivo) or secreto(castGUID) or secreto(spellID) then return end
	local tipo = tipoDeHechizo(spellID)
	if not tipo or type(castGUID) ~= "string" or R.EnInstancia() then return end
	local mapID, x, y = R.PosicionJugador()
	if not mapID then return end
	seg.tipo, seg.cast, seg.hechizo, seg.mapa, seg.x, seg.y = tipo, castGUID, spellID, mapID, x, y
	if type(objetivo) == "string" and objetivo ~= "" then
		seg.nombre = objetivo
		seg.g = R.GrupoPorNombre(tipo, objetivo, mapID)
	end
end

local function alTerminar(_, unidad, castGUID, spellID)
	if secreto(unidad) or unidad ~= "player" then return end
	if secreto(castGUID) or secreto(spellID) then return end
	if not seg.cast or castGUID ~= seg.cast or spellID ~= seg.hechizo then return end
	seg.termino = GetTime()
	if seg.g then
		anotar(seg.g, seg.mapa, seg.x, seg.y)
		seg.contado = true
	end
end

local function alFallar(_, unidad, castGUID)
	if secreto(unidad) or unidad ~= "player" or secreto(castGUID) then return end
	if seg.cast and castGUID == seg.cast and not seg.termino then limpiar() end
end

local function alAbrirBotin()
	if R.EnInstancia() then return limpiar() end
	local ahora = GetTime()
	local objeto = objetoDelBotin()
	local gObjeto = objeto and M.porObjeto[objeto]
	-- 1.5.0: un objeto que nadie conoce, abierto con tu hechizo de oficio: se aprende.
	if objeto and not gObjeto and seg.termino and ahora - seg.termino < 3 and not seg.g and seg.tipo then
		gObjeto = R.AprenderRecurso(objeto, seg.tipo, seg.nombre, leerBotin())
	end
	if seg.termino and ahora - seg.termino < 3 then
		if not seg.contado and gObjeto and M.GRUPOS[gObjeto].tipo == seg.tipo then
			-- El nombre no estaba en el catálogo: el botín dice qué era.
			anotar(gObjeto, seg.mapa, seg.x, seg.y, objeto)
			seg.contado = true
			aprender(seg.tipo, seg.nombre, gObjeto)
		elseif seg.contado and gObjeto and gObjeto ~= seg.g and M.GRUPOS[gObjeto].tipo == seg.tipo then
			aprender(seg.tipo, seg.nombre, gObjeto)
		end
		if seg.contado then R.AnotarBotin(leerBotin()) end
	elseif gObjeto and ahora - ultimo > 3 then
		-- Botín de un nodo sin hechizo seguido (un banco de peces, un cofre flotante).
		local mapID, x, y = R.PosicionJugador()
		if mapID then
			anotar(gObjeto, mapID, x, y, objeto)
			R.AnotarBotin(leerBotin())
		end
	end
	limpiar()
end

-- 1.4.3 (plan 19): sin oficio de recolección (R.Dormido) no se escucha nada:
-- los marcos de cada lanzamiento se sueltan y el botín también; al aprender
-- uno, vuelven.
local UNIDAD = {
	{ "UNIT_SPELLCAST_SENT", alEnviar }, { "UNIT_SPELLCAST_SUCCEEDED", alTerminar },
	{ "UNIT_SPELLCAST_FAILED", alFallar }, { "UNIT_SPELLCAST_INTERRUPTED", alFallar },
}
local marcos = {}
for i, x in ipairs(UNIDAD) do marcos[i] = AlfaNucleo.DeUnidad(x[1], "player", x[2]) end
N.Evento("LOOT_OPENED", alAbrirBotin)
local escuchando = true
local function escuchar(si)
	if si == escuchando then return end
	escuchando = si
	for i, f in ipairs(marcos) do
		if f then
			if si then
				if not (f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, UNIDAD[i][1], "player")) then pcall(f.RegisterEvent, f, UNIDAD[i][1]) end
			else
				f:UnregisterAllEvents()
			end
		end
	end
	if si then N.Evento("LOOT_OPENED", alAbrirBotin) elseif N.QuitarEvento then N.QuitarEvento("LOOT_OPENED", alAbrirBotin) end
	limpiar()
end
R.AlCambiar(function(que) if que == "sueno" then escuchar(not R.Dormido()) end end)
M.DeteccionEscucha = function() return escuchando end -- para las pruebas
