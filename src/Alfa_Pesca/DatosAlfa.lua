-- Alfa - Pesca: lo que se pesca, de los datos de Alfa (1.5.6, L3). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.5.5, el catálogo de lo que se pesca, las recetas de pescado, los
-- bancos de peces y las misiones de pesca eran listas fijas (Datos.lua) que
-- salieron en la 1.1.0 del Codex del motor de antes: les faltaban 66 cosas que
-- los datos de Alfa sí conocen, y tocaban la regla de docs/LEGAL.md (nada de
-- datos de otros addons). Ahora salen de los datos de Alfa (AlfaDatos, de
-- VMaNGOS y CMaNGOS, con su licencia en Alfa_Datos), armadas una vez por
-- sesión cuando hacen falta (al abrir la pesca o su ventana; nunca al entrar
-- ni en combate), en las MISMAS tablas de antes (M.CATALOGO, M.CLASE,
-- M.RECETAS, M.RECETAS_DE, M.BANCOS, M.BANCOS_DE, M.MISIONES): quien las leía
-- sigue igual.
--   * el catálogo: todo lo que pica en cada agua (AlfaDatos.Pesca) y lo que dan
--     los bancos de peces (AlfaDatos.LoQueDa; sin él, las fuentes de cada objeto);
--     la clase sale del objeto (AlfaDatos.Objeto): de misión, trofeo (los que
--     se venden caros), del agua (cofres, cajas y lo demás) o pez;
--   * los bancos: los objetos del mundo de clase «pesca», con las zonas donde
--     salen (AlfaDatos.Mundo) y lo que dan;
--   * las recetas: las de Cocina (185) que llevan algo de lo que se pesca;
--   * las misiones: las que piden algo de lo que se pesca (con el índice de los
--     datos ya armado: si no, se pide en lotes y se llenan al terminar).
--
-- 1.7.3: al ponerte la caña se armaban de un jalón (38 ms y 7,8 MB en ese cuadro). Ahora se
-- arman por partes (N.EnPedazos) en tablas aparte, y las de todos se llenan juntas al final:
-- nadie las ve a medias. Quien las necesita ya (la ventana de Pesca) termina lo que falte.
--
--   Da.Armar() -> true si quedó (ahora mismo; carga los datos si hace falta, fuera de combate)
--   Da.Listo() -> bool      Da.ArmarLuego() (por partes)     M.EsBanco(objetoDelMundo) -> bool

local ADDON, M = ...
local N = AlfaNucleo

local type, ipairs, pairs, pcall, rawget, tonumber, sort = type, ipairs, pairs, pcall, rawget, tonumber, table.sort

local Da = {}
M.DatosAlfa = Da

local COCINA = 185
local listo = false
local misionesListas = false
local trabajo = nil     -- el armado por partes que corre ahora (N.EnPedazos)
local TOPE_MS = 4       -- ms por cuadro

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- Los datos de Alfa, cargados (con el catálogo de objetos si se pide). Nunca en combate.
local function datos(objetos)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" then return nil end
	local cargado = type(AD.Listo) == "function" and AD.Listo()
	if not cargado then
		if enCombate() then return nil end
		local ok, si = pcall(AD.Cargar)
		if not (ok and si) then return nil end
	end
	if objetos and type(AD.ObjetosListos) == "function" and not AD.ObjetosListos() then
		if enCombate() or type(AD.CargarObjetos) ~= "function" then return nil end
		local ok, si = pcall(AD.CargarObjetos)
		if not (ok and si) then return nil end
	end
	return AD
end

local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end

-- La clase de lo pescado, por lo que es el objeto.
local function claseDe(AD, id)
	local o = llamar(AD.Objeto, id)
	if type(o) ~= "table" then return "pez" end
	local c, v = tonumber(o.clase) or 0, tonumber(o.venta) or 0
	if c == 12 then return "mision" end
	if c == 15 then
		if v == 0 then return "mision" end   -- (lo que se entrega: no se vende)
		if v >= 3 then return "trofeo" end   -- (los peces de peso, que se venden caros)
		return "botin"
	end
	if c == 0 or c == 7 then return "pez" end
	if c == 1 then return "sorpresa" end
	return "botin"
end

-- Lo armado pasa a la tabla de todos (la misma de siempre: hay quien la guarda).
local function poner(t, nuevo)
	for k in pairs(t) do t[k] = nil end
	for k, v in pairs(nuevo) do t[k] = v end
end
local function respiro() if N.Respiro then N.Respiro() end end
local ORDEN = { pez = 1, trofeo = 2, concurso = 3, mision = 4, sorpresa = 5, botin = 6 }

function Da.Listo() return listo end

-- Las misiones que piden algo de lo que se pesca (necesita el índice de los datos).
function Da.Misiones()
	local AD = datos(false)
	if not AD or misionesListas then return misionesListas end
	if type(AD.IndicesListos) == "function" and not AD.IndicesListos() then
		if type(AD.PrepararIndices) == "function" and not enCombate() then
			pcall(AD.PrepararIndices, function() if Da.Misiones() and M.Avisar then M.Avisar("todo") end end)
		end
		return false
	end
	local misiones, vistas = {}, {}
	for _, c in ipairs(M.CATALOGO) do
		for _, q in ipairs(llamar(AD.PideObjeto, c.id) or {}) do
			if not vistas[q] then
				vistas[q] = true
				misiones[#misiones + 1] = q
			end
		end
	end
	sort(misiones)
	poner(M.MISIONES, misiones)
	misionesListas = true
	return true
end

local function armar()
	local AD = datos(true)
	if not AD or type(AD.Cada) ~= "function" then return false end
	respiro()
	local CLASE, CATALOGO, BANCOS, BANCOS_DE, RECETAS, RECETAS_DE = {}, {}, {}, {}, {}, {}
	local items, orden = {}, {}
	local function agregar(id)
		id = tonumber(id)
		if id and id > 0 and not items[id] then items[id] = true orden[#orden + 1] = id end
	end
	-- 1) Lo que pica en cada agua.
	AD.Cada("pesca", function(area)
		respiro()
		local p = llamar(AD.Pesca, area)
		for _, o in ipairs(type(p) == "table" and p.objetos or {}) do agregar(o.id) end
	end)
	-- 2) Los bancos de peces: dónde salen y lo que dan.
	local loQueDa = type(AD.LoQueDa) == "function" and AD.LoQueDa or nil
	AD.Cada("obj_info", function(id)
		respiro()
		if type(AD.Campos) == "function" and llamar(AD.Campos, "obj_info", id, 2) ~= 4 then return end
		local info = not AD.Campos and llamar(AD.ObjetoMundoInfo, id) or nil
		if info and info.clase ~= "pesca" then return end
		local b = { mapas = {}, da = {} }
		local vistos = {}
		for _, p in ipairs(llamar(AD.Mundo, -id) or {}) do
			if p.zona and not vistos[p.zona] then
				vistos[p.zona] = true
				b.mapas[#b.mapas + 1] = p.zona
			end
		end
		if loQueDa then
			local l = llamar(loQueDa, id) or {}
			for k = 1, #l - 1, 2 do
				b.da[#b.da + 1] = l[k]
				agregar(l[k])
			end
		end
		BANCOS[id] = b
	end)
	if not loQueDa and type(AD.FuentesDe) == "function" then
		for _, item in ipairs(orden) do
			respiro()
			local f = llamar(AD.FuentesDe, item)
			for _, o in ipairs(type(f) == "table" and f.obj or {}) do
				local b = BANCOS[o.id]
				if b then b.da[#b.da + 1] = item end
			end
		end
	end
	for banco, b in pairs(BANCOS) do
		for _, id in ipairs(b.da) do
			local t = BANCOS_DE[id] or {}
			t[#t + 1] = banco
			BANCOS_DE[id] = t
		end
	end
	-- 3) El catálogo, por clase y por id.
	for _, id in ipairs(orden) do
		respiro()
		CLASE[id] = claseDe(AD, id)
	end
	sort(orden, function(a, b)
		local ca, cb = ORDEN[CLASE[a]] or 9, ORDEN[CLASE[b]] or 9
		if ca ~= cb then return ca < cb end
		return a < b
	end)
	for _, id in ipairs(orden) do CATALOGO[#CATALOGO + 1] = { id = id, clase = CLASE[id] } end
	-- 4) Las recetas de Cocina con pescado.
	for _, h in ipairs(llamar(AD.RecetasDe, COCINA) or {}) do
		respiro()
		local r = llamar(AD.Receta, h)
		if type(r) == "table" and tonumber(r.objeto) then
			local crudo
			for _, x in ipairs(r.reactivos or {}) do
				local id = tonumber(x.id or x[1])
				if id and items[id] and CLASE[id] == "pez" then crudo = id break end
			end
			if crudo then
				local ensena = tonumber(r.ensena) or (type(AD.ObjetoDeReceta) == "function" and llamar(AD.ObjetoDeReceta, h)) or nil
				RECETAS[#RECETAS + 1] = { crudo = crudo, cocinado = tonumber(r.objeto), receta = ensena, hechizo = h,
					habilidad = tonumber(r.rango) or 1 }
			end
		end
	end
	sort(RECETAS, function(a, b)
		if a.habilidad ~= b.habilidad then return a.habilidad < b.habilidad end
		return a.hechizo < b.hechizo
	end)
	for _, r in ipairs(RECETAS) do
		local t = RECETAS_DE[r.crudo] or {}
		t[#t + 1] = r
		RECETAS_DE[r.crudo] = t
	end
	if #CATALOGO == 0 then return false end
	poner(M.CLASE, CLASE)
	poner(M.CATALOGO, CATALOGO)
	poner(M.BANCOS, BANCOS)
	poner(M.BANCOS_DE, BANCOS_DE)
	poner(M.RECETAS, RECETAS)
	poner(M.RECETAS_DE, RECETAS_DE)
	listo = true
	return true
end

-- Al quedar: las misiones, la cocina y quien esté mirando.
local function alAcabar(ok, si)
	trabajo = nil
	if ok and si then
		Da.Misiones()
		if M.Cocina and M.Cocina.AlArmarDatos then N.Intentar("pesca.cocina.AlArmarDatos", M.Cocina.AlArmarDatos) end
		N.Emitir("ALFA_PESCA_DATOS")
	end
end

local function empezar()
	if listo or trabajo then return end
	local acabo = false
	local j = N.EnPedazos(armar, { tope = TOPE_MS, alAcabar = function(...) acabo = true alAcabar(...) end })
	if not acabo then trabajo = j end
end

-- Ahora mismo: lo que falte, de un jalón.
function Da.Armar()
	if listo then return true end
	if trabajo then
		trabajo:Terminar()
	else
		local ok, si = N.Intentar("pesca.datosAlfa", armar) -- (2.0.0: LlamarProtegido no devuelve nada: no avisaba a nadie)
		alAcabar(ok, si)
	end
	return listo
end

-- Por partes y fuera de combate, en cuanto se pueda (al abrir el modo pesca).
function Da.ArmarLuego()
	if listo or trabajo then return end
	-- (un momento después: el cuadro en que te pones la caña ya trae lo suyo)
	N.UnaSiNo("pesca.datosAlfa", 0.3, empezar, { fueraDeCombate = true })
end

-- ¿Es un banco de peces? (el GUID de lo que pescaste o de lo que apuntas)
function M.EsBanco(objeto)
	objeto = tonumber(objeto)
	if not objeto then return false end
	if M.BANCOS[objeto] then return true end
	if listo then return false end
	-- (sin armar todavía: se le pregunta a los datos por ese objeto; lo demás sigue en el fondo)
	Da.ArmarLuego()
	local AD = datos(false)
	if AD then
		if type(AD.Campos) == "function" then return llamar(AD.Campos, "obj_info", objeto, 2) == 4 end
		local i = llamar(AD.ObjetoMundoInfo, objeto)
		return type(i) == "table" and i.clase == "pesca" or false
	end
	return false
end
