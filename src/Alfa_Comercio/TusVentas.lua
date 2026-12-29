-- Alfa - Comercio: qué objeto fue cada venta y lo que te suele dejar (1.9.8). toxic3000 / La Jauría. GPL-3.0.
--
-- La carta de la subasta trae el nombre del objeto, no su número. Alfa lo buscaba solo en el juego y en tus bolsas, donde
-- lo vendido ya no está: 166 de 248 ventas se quedaron sin saber qué eran. Aquí se guarda el nombre de lo que publicas (al
-- publicarlo y al leer tus propias subastas), y con él se reconoce cada carta.
-- Las ventas de antes se reconocen una vez por sesión, por partes, y solo si el nombre es de un único objeto entre todo lo
-- que se sabe: lo publicado, otras ventas ya reconocidas y aquello a lo que pusiste precio. Con duda, se quedan como están.
--
-- N.Datos("comercio").nombres = { [nombre] = { id (0: dos objetos se llaman igual), cuándo } }, hasta TOPE nombres (se van
-- los que llevan más sin publicarse).
--
--   Tv.Aprender(nombre, id)          Tv.IdDe(nombre) -> itemID | nil
--   Tv.Recuperar(ceder) -> cuántas reconoció       Tv.Cuenta() -> reconocidas, ventas (las guardadas de este personaje)
--   Tv.Suele(id) -> { u = cobre c/u ya sin la comisión, ventas, q } | nil   (de 2 ventas en adelante, en 30 días)
--   Tv.Linea(id, nombre) -> «Paño de seda te suele dejar unos X c/u (18 ventas en 30 días).» | nil

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, pairs, ipairs, tonumber, floor, format = type, pairs, ipairs, tonumber, math.floor, string.format

local Tv = {}
M.TusVentas = Tv

Tv.TOPE = 250
Tv.MIN_VENTAS = 2
local DIAS = 30

local function nombres()
	local d = M.Datos()
	if type(d.nombres) ~= "table" then d.nombres = {} end
	return d.nombres
end

local function podar(t, nuevo)
	local n, viejo, cuando = 0, nil, nil
	for nombre, e in pairs(t) do
		n = n + 1
		local c = type(e) == "table" and tonumber(e[2]) or 0
		if nombre ~= nuevo and (not cuando or c < cuando) then viejo, cuando = nombre, c end
	end
	if n > Tv.TOPE then t[viejo] = nil end
end

function Tv.Aprender(nombre, id)
	nombre, id = N.Leer(nombre), N.LeerNumero(id)
	if type(nombre) ~= "string" or nombre == "" or not id then return false end
	local t = nombres()
	local e = t[nombre]
	if type(e) == "table" then
		if e[1] ~= id then e[1] = 0 end -- (dos objetos con el mismo nombre: ese nombre ya no dice cuál)
		e[2] = M.Ahora()
	else
		t[nombre] = { id, M.Ahora() }
		podar(t, nombre)
	end
	return true
end

-- Un id que el juego dice que se llama así, o nil si se sabe que se llama de otro modo.
local function confirma(id, nombre)
	local info = id and M.InfoObjeto(id)
	if info and info.nombre ~= nombre then return nil end
	return id
end

function Tv.IdDe(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	local e = nombres()[nombre]
	if type(e) == "table" then return e[1] ~= 0 and e[1] or nil end
	return confirma(M.BuscarPorNombre(nombre, true), nombre)
end

-- Todo lo que se sabe: nombre -> id, o false si es de más de un objeto.
local function indice(l, ceder)
	local de = {}
	local function poner(nombre, id)
		if type(nombre) ~= "string" or nombre == "" or type(id) ~= "number" then return end
		if de[nombre] == nil then de[nombre] = id elseif de[nombre] ~= id then de[nombre] = false end
	end
	for nombre, e in pairs(nombres()) do
		if type(e) == "table" then
			if e[1] == 0 then de[nombre] = false else poner(nombre, e[1]) end
		end
	end
	for _, m in ipairs(l) do if type(m) == "table" then poner(m.n, m.id) end end
	for _, o in ipairs(M.Subastas.Todas()) do poner(o.n, o.id) end
	local ids = {}
	for id in pairs(type(M.Reino().mio) == "table" and M.Reino().mio or {}) do ids[#ids + 1] = id end
	for _, id in ipairs(ids) do
		if type(id) == "number" then poner(M.NombreSabido(id), id) end -- (el que aún no se sabe, se pide)
		if ceder then ceder() end
	end
	return de
end

function Tv.Recuperar(ceder)
	local l = M.Movimientos()
	local faltan = {}
	for _, m in ipairs(l) do if type(m) == "table" and not m.id and m.n then faltan[#faltan + 1] = m end end
	if #faltan == 0 then return 0 end
	local de, k = indice(l, ceder), 0
	for _, m in ipairs(faltan) do
		local id = de[m.n]
		if id and not m.id then
			m.id = id
			k = k + 1
		end
	end
	if k > 0 then M.Cambio() end
	return k
end

function Tv.Cuenta()
	local con, total = 0, 0
	for _, m in ipairs(M.Movimientos()) do
		if type(m) == "table" and m.k == "v" then
			total = total + 1
			if m.id then con = con + 1 end
		end
	end
	return con, total
end

function Tv.Suele(id)
	if not id then return nil end
	local c, q, n = 0, 0, 0
	for _, m in ipairs(M.Semana(DIAS).lista) do
		if m.k == "v" and m.id == id then c, q, n = c + (m.c or 0), q + (m.q or 1), n + 1 end
	end
	if n < Tv.MIN_VENTAS or q <= 0 or c <= 0 then return nil end
	return { u = floor(c / q + 0.5), ventas = n, q = q }
end

function Tv.Linea(id, nombre)
	local s = Tv.Suele(id)
	if not s then return nil end
	return format(L["%s te suele dejar unos %s c/u (%d ventas en 30 días)."], nombre or M.NombreObjeto(id), M.Dinero(s.u), s.ventas)
end

-- Dos vueltas: en la primera se piden al juego los nombres que falten; en la segunda ya llegaron.
local function recuperarLuego()
	if #M.Movimientos() > 0 then M.Tarea("tusVentas", function() Tv.Recuperar(M.Ceder) end) end
end
N.AlConectar(function()
	N.Una("comercio.tusVentas", 75, function()
		recuperarLuego()
		N.Una("comercio.tusVentas2", 30, recuperarLuego, { fueraDeCombate = true })
	end, { fueraDeCombate = true })
end)
