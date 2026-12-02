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
--   Da.Armar() -> true si quedó (carga los datos si hace falta, fuera de combate)
--   Da.Listo() -> bool      Da.ArmarLuego()     M.EsBanco(objetoDelMundo) -> bool

local ADDON, M = ...
local N = AlfaNucleo

local type, ipairs, pairs, pcall, rawget, tonumber, sort = type, ipairs, pairs, pcall, rawget, tonumber, table.sort

local Da = {}
M.DatosAlfa = Da

local COCINA = 185
local listo = false
local misionesListas = false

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

local function vaciar(t) for k in pairs(t) do t[k] = nil end end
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
	vaciar(M.MISIONES)
	local vistas = {}
	for _, c in ipairs(M.CATALOGO) do
		for _, q in ipairs(llamar(AD.PideObjeto, c.id) or {}) do
			if not vistas[q] then
				vistas[q] = true
				M.MISIONES[#M.MISIONES + 1] = q
			end
		end
	end
	sort(M.MISIONES)
	misionesListas = true
	return true
end

function Da.Armar()
	if listo then return true end
	local AD = datos(true)
	if not AD or type(AD.Cada) ~= "function" then return false end
	vaciar(M.CLASE)
	vaciar(M.CATALOGO)
	vaciar(M.BANCOS)
	vaciar(M.BANCOS_DE)
	vaciar(M.RECETAS)
	vaciar(M.RECETAS_DE)
	local items, orden = {}, {}
	local function agregar(id)
		id = tonumber(id)
		if id and id > 0 and not items[id] then items[id] = true orden[#orden + 1] = id end
	end
	-- 1) Lo que pica en cada agua.
	AD.Cada("pesca", function(area)
		local p = llamar(AD.Pesca, area)
		for _, o in ipairs(type(p) == "table" and p.objetos or {}) do agregar(o.id) end
	end)
	-- 2) Los bancos de peces: dónde salen y lo que dan.
	local loQueDa = type(AD.LoQueDa) == "function" and AD.LoQueDa or nil
	AD.Cada("obj_info", function(id)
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
		M.BANCOS[id] = b
	end)
	if not loQueDa and type(AD.FuentesDe) == "function" then
		for _, item in ipairs(orden) do
			local f = llamar(AD.FuentesDe, item)
			for _, o in ipairs(type(f) == "table" and f.obj or {}) do
				local b = M.BANCOS[o.id]
				if b then b.da[#b.da + 1] = item end
			end
		end
	end
	for banco, b in pairs(M.BANCOS) do
		for _, id in ipairs(b.da) do
			local t = M.BANCOS_DE[id] or {}
			t[#t + 1] = banco
			M.BANCOS_DE[id] = t
		end
	end
	-- 3) El catálogo, por clase y por id.
	for _, id in ipairs(orden) do M.CLASE[id] = claseDe(AD, id) end
	sort(orden, function(a, b)
		local ca, cb = ORDEN[M.CLASE[a]] or 9, ORDEN[M.CLASE[b]] or 9
		if ca ~= cb then return ca < cb end
		return a < b
	end)
	for _, id in ipairs(orden) do M.CATALOGO[#M.CATALOGO + 1] = { id = id, clase = M.CLASE[id] } end
	-- 4) Las recetas de Cocina con pescado.
	for _, h in ipairs(llamar(AD.RecetasDe, COCINA) or {}) do
		local r = llamar(AD.Receta, h)
		if type(r) == "table" and tonumber(r.objeto) then
			local crudo
			for _, x in ipairs(r.reactivos or {}) do
				local id = tonumber(x.id or x[1])
				if id and items[id] and M.CLASE[id] == "pez" then crudo = id break end
			end
			if crudo then
				local ensena = tonumber(r.ensena) or (type(AD.ObjetoDeReceta) == "function" and llamar(AD.ObjetoDeReceta, h)) or nil
				M.RECETAS[#M.RECETAS + 1] = { crudo = crudo, cocinado = tonumber(r.objeto), receta = ensena, hechizo = h,
					habilidad = tonumber(r.rango) or 1 }
			end
		end
	end
	sort(M.RECETAS, function(a, b)
		if a.habilidad ~= b.habilidad then return a.habilidad < b.habilidad end
		return a.hechizo < b.hechizo
	end)
	for _, r in ipairs(M.RECETAS) do
		local t = M.RECETAS_DE[r.crudo] or {}
		t[#t + 1] = r
		M.RECETAS_DE[r.crudo] = t
	end
	listo = #M.CATALOGO > 0
	if listo then
		Da.Misiones()
		if M.Cocina and M.Cocina.AlArmarDatos then pcall(M.Cocina.AlArmarDatos) end
		N.Emitir("ALFA_PESCA_DATOS")
	end
	return listo
end

-- Fuera de combate, en cuanto se pueda (al abrir el modo pesca o la ventana).
function Da.ArmarLuego()
	if listo then return end
	if N.FueraDeCombate then
		N.FueraDeCombate("pesca.datosAlfa", function() N.LlamarProtegido(Da.Armar) end)
	else
		N.LlamarProtegido(Da.Armar)
	end
end

-- ¿Es un banco de peces? (el GUID de lo que pescaste o de lo que apuntas)
function M.EsBanco(objeto)
	objeto = tonumber(objeto)
	if not objeto then return false end
	if M.BANCOS[objeto] then return true end
	if listo then return false end
	-- (sin armar todavía: fuera de combate se arma ahora; casi siempre ya lo armó el modo pesca)
	if not enCombate() and Da.Armar() then return M.BANCOS[objeto] ~= nil end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.Listo) == "function" and AD.Listo() then
		if type(AD.Campos) == "function" then return llamar(AD.Campos, "obj_info", objeto, 2) == 4 end
		local i = llamar(AD.ObjetoMundoInfo, objeto)
		return type(i) == "table" and i.clase == "pesca" or false
	end
	return false
end
