-- Alfa - Bolsas: buscar en las bolsas y bancos de todos tus personajes
-- (toxic3000 / La Jauría). GPL-3.0. 1.3.0.
--
-- Lo que guardó Datos.lua de cada personaje (bolsas, banco y equipo) con la
-- misma búsqueda de la ventana (nombre, tipo, calidad, nivel: Objetos.lua) y
-- tres filtros: tipo (las categorías de la ventana), calidad y personaje.
-- Solo lee lo guardado: el personaje actual, al día; los demás, su última foto.
-- Ajuste bolsas.buscarTodos (de fábrica, encendido).
-- 1.4.3 (53): y dónde (opts.donde: "bolsas" | "banco" | "equipo"; nil, todo):
-- el banco de todos tus personajes, buscable desde cualquiera (la página y
-- /alfa banco <texto>).
--   Bt.Buscar(texto, { tipo, calidad, clave, donde }) -> { { id, link, q, total, partes = { { clave, r, bolsas, banco, equipo } } }, ... }, cuantos
--   Bt.Texto(x) -> "Lobato: 7 en bolsas · Alt: 5 en banco"

local ADDON, M = ...
local N, L = M.N, M.L
local D, O = M.Datos, M.Objetos

local type, pairs, ipairs, tonumber, format = type, pairs, ipairs, tonumber, string.format

local Bt = {}
M.Todos = Bt

Bt.MAX = 40

-- Las categorías que se pueden elegir (sin Recientes ni Espacio libre).
function Bt.Tipos()
	local out = {}
	for _, c in ipairs(O.CATEGORIAS) do
		if c.clave ~= "recientes" and c.clave ~= "libre" then out[#out + 1] = c end
	end
	return out
end

local function sumar(res, porId, p, rec, campo)
	local id = tonumber(rec.i)
	if not id then return end
	-- Por objeto y nombre: «Espada del oso» y «Espada del mono» van aparte.
	-- (1.4.9, O43: un enlace común puede no estar guardado; solo el que dice algo más separa)
	local clave = id .. ":" .. (O.NombreEnlace(D.EnlaceUtil(rec.l)) or "")
	local x = porId[clave]
	if not x then
		x = { id = id, link = rec.l or M.EnlaceDe(rec), q = rec.q, total = 0, partes = {}, porClave = {} }
		porId[clave] = x
		res[#res + 1] = x
	end
	if not x.link and rec.l then x.link = rec.l end
	local parte = x.porClave[p.clave]
	if not parte then
		parte = { clave = p.clave, r = p.r, bolsas = 0, banco = 0, equipo = 0 }
		x.porClave[p.clave] = parte
		x.partes[#x.partes + 1] = parte
	end
	local n = tonumber(rec.c) or 1
	parte[campo] = parte[campo] + n
	x.total = x.total + n
end

-- ¿Pasa los filtros? (cada objeto se mira una vez por id)
local function pasa(rec, filtro, opts, cache)
	local id = rec.i
	local k = id .. ":" .. (O.NombreEnlace(D.EnlaceUtil(rec.l)) or "") .. ":" .. tostring(rec.q)
	local hit = cache[k]
	if hit ~= nil then return hit end
	local e = O.Info(id, rec.l)
	local ok = true
	if opts.calidad ~= nil and rec.q ~= opts.calidad then ok = false end
	if ok and opts.tipo then
		ok = O.CategoriaFija({ i = id, q = rec.q, l = rec.l }, e, nil) == opts.tipo
	end
	if ok and filtro then
		local ent = { rec = { i = id, q = rec.q, l = rec.l }, e = e, cat = O.CategoriaFija({ i = id, q = rec.q, l = rec.l }, e, nil) }
		if O.EsEquipo(e) then ent.nivel = O.Nivel(M.EnlaceDe(rec)) or e.nivelBase end
		ok = O.Coincide(filtro, ent)
	end
	cache[k] = ok
	return ok
end

-- -> resultados (los de mejor calidad y más cantidad primero), cuántos en total
function Bt.Buscar(texto, opts)
	opts = opts or {}
	local filtro = O.Compilar(texto)
	local res, porId, cache = {}, {}, {}
	if not filtro and opts.tipo == nil and opts.calidad == nil and opts.clave == nil and opts.donde == nil then return res, 0 end
	local donde = opts.donde
	for _, p in ipairs(D.Lista()) do
		if opts.clave == nil or opts.clave == p.clave then
			for _, grupo in ipairs({ { p.r.bolsas, "bolsas" }, { p.r.banco, "banco" } }) do
				if type(grupo[1]) == "table" and (donde == nil or donde == grupo[2]) then
					for _, t in pairs(grupo[1]) do
						if type(t) == "table" then
							for s = 1, tonumber(t.n) or 0 do
								local rec = t[s]
								if type(rec) == "table" and type(rec.i) == "number" and pasa(rec, filtro, opts, cache) then
									sumar(res, porId, p, rec, grupo[2])
								end
							end
						end
					end
				end
			end
			if type(p.r.equipo) == "table" and (donde == nil or donde == "equipo") then
				for _, rec in pairs(p.r.equipo) do
					if type(rec) == "table" and type(rec.i) == "number" and pasa(rec, filtro, opts, cache) then
						sumar(res, porId, p, { i = rec.i, l = rec.l, q = rec.q, c = 1 }, "equipo")
					end
				end
			end
		end
	end
	-- 1.7.9 (58, revisión): opts.primero = la clave de un personaje: lo suyo va antes de recortar a Bt.MAX (si no, un
	-- objeto tuyo de calidad común quedaba fuera cuando tus otros personajes tenían más de 40 que coincidían).
	local primero = opts.primero
	if primero ~= nil then
		for _, x in ipairs(res) do x.primero = x.porClave[primero] ~= nil end
	end
	table.sort(res, function(a, b)
		if a.primero ~= b.primero then return a.primero == true end
		local qa, qb = a.q or 1, b.q or 1
		if qa ~= qb then return qa > qb end
		if a.total ~= b.total then return a.total > b.total end
		return a.id < b.id
	end)
	local cuantos = #res
	for i = cuantos, Bt.MAX + 1, -1 do res[i] = nil end
	for _, x in ipairs(res) do x.porClave, x.primero = nil, nil end
	return res, cuantos
end

-- "Lobato: 7 en bolsas · Alt: 5 en banco"
function Bt.Texto(x)
	local trozos = {}
	for _, p in ipairs(x.partes or {}) do
		local donde = {}
		if p.bolsas > 0 then donde[#donde + 1] = format(L["%d en bolsas"], p.bolsas) end
		if p.banco > 0 then donde[#donde + 1] = format(L["%d en banco"], p.banco) end
		if p.equipo > 0 then donde[#donde + 1] = format(p.equipo == 1 and L["%d equipado"] or L["%d equipados"], p.equipo) end
		trozos[#trozos + 1] = tostring(p.r.nombre or p.clave) .. ": " .. table.concat(donde, L[" y "])
	end
	return table.concat(trozos, " \194\183 ")
end

-- El nombre de un resultado (el del enlace, con su sufijo).
function Bt.Nombre(x)
	return O.NombreEnlace(x.link) or O.Info(x.id, x.link).nombre or ("#" .. tostring(x.id))
end

---------------------------------------------------------------------------
-- 1.7.9 (58): el buscador de la ventana de Alfa también busca aquí («En tus bolsas y banco»). Antes solo se podía
-- desde la página Bolsas. Solo lee lo guardado (el banco, como quedó la última vez que lo abriste). Lo tuyo primero
-- y, sin «Buscar en todos tus personajes», solo lo tuyo.
--   Bt.TextoCorto(x) -> "7 en bolsas y 5 en banco · Alt: 2 en banco" (lo tuyo sin nombre)
--   AlfaBolsas.Buscar(texto, n) -> { { id, link, nombre, total, texto, banco }, ... }, cuantos
--   AlfaBolsas.VerEnPagina(texto)   la página Bolsas con esa búsqueda en «Buscar en todos tus personajes»
---------------------------------------------------------------------------
function Bt.TextoCorto(x)
	local mio = D.Clave()
	local trozos = {}
	for _, p in ipairs(x.partes or {}) do
		local donde = {}
		if p.bolsas > 0 then donde[#donde + 1] = format(L["%d en bolsas"], p.bolsas) end
		if p.banco > 0 then donde[#donde + 1] = format(L["%d en banco"], p.banco) end
		if p.equipo > 0 then donde[#donde + 1] = format(p.equipo == 1 and L["%d equipado"] or L["%d equipados"], p.equipo) end
		local t = table.concat(donde, L[" y "])
		if p.clave ~= mio then t = tostring(p.r.nombre or p.clave) .. ": " .. t end
		trozos[#trozos + 1] = t
	end
	return table.concat(trozos, " \194\183 ")
end

function Bt.BuscarCorto(texto, n)
	n = tonumber(n) or 5
	if type(texto) ~= "string" or texto:gsub("%s", "") == "" then return {}, 0 end
	local mio = D.Clave()
	local res, cuantos = Bt.Buscar(texto, { clave = M.Get("buscarTodos") == false and mio or nil, primero = mio })
	-- lo tuyo primero (en su orden: mejor calidad y más cantidad)
	local tuyo, otros = {}, {}
	for _, x in ipairs(res) do
		local esMio = false
		for _, p in ipairs(x.partes or {}) do if p.clave == mio then esMio = true break end end
		local l = esMio and tuyo or otros
		l[#l + 1] = x
	end
	local out = {}
	for _, l in ipairs({ tuyo, otros }) do
		for _, x in ipairs(l) do
			if #out >= n then break end
			local banco = false
			for _, p in ipairs(x.partes or {}) do if p.banco > 0 then banco = true end end
			out[#out + 1] = { id = x.id, link = x.link, nombre = Bt.Nombre(x), total = x.total, texto = Bt.TextoCorto(x), banco = banco }
		end
	end
	return out, cuantos
end

function Bt.VerEnPagina(texto)
	Bt.pendiente = type(texto) == "string" and texto or nil
	N.Abrir(M.ID)
end

AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.Buscar = function(texto, n)
	local ok, out, cuantos = pcall(Bt.BuscarCorto, texto, n)
	if not ok then
		if N.Error then N.Error(out) end
		return {}, 0
	end
	return out, cuantos
end
AlfaBolsas.VerEnPagina = function(texto) return Bt.VerEnPagina(texto) end
