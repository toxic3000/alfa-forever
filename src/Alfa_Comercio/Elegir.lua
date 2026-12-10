-- Alfa - Comercio: «¿Qué oficio elijo?» (1.5.7, equipo oficios, C9). toxic3000 / La Jauría. GPL-3.0.
--
-- Para quien empieza: con nivel 5 o más y menos de dos oficios principales, una
-- tarjeta en Hoy (Para ti ahora) y en Comercio. Abre una ventana con las parejas
-- de oficios que se ayudan (Minería + Herrería, Herboristería + Alquimia,
-- Desuello + Peletería...), cada una con:
--   * lo que ganas ahora juntando: sus materiales del primer tramo con el precio
--     de TU reino si ya escaneaste la subasta (si no, lo dice: nada inventado);
--   * lo que te deja hacer para tu clase: cuántas piezas de sus recetas puedes
--     usar tú (tu armadura y tus armas), contadas con los datos de Alfa al abrir
--     la ventana (nunca al entrar ni en combate);
--   * «Aprender»: la flecha al instructor más cercano de cada oficio que te falta.
-- Nada de opiniones: solo cuentas con tus datos («con tus datos, así se ve»).
--
--   El.Toca() -> conocidos, nivel | nil     (nil: no te toca: nivel < 5 o ya tienes dos)
--   El.Parejas() -> { { clave, oficios = { linea, linea|nil }, paraTi, ganas, piezas }, ... }
--   El.Tarjeta() -> tarjeta de Hoy | nil    AlfaComercio.ElegirTarjeta()
--   El.Abrir()   El.Visible()

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ESP = K.ESP

local type, ipairs, pairs, tonumber, pcall, rawget, format, concat, floor, max, min =
	type, ipairs, pairs, tonumber, pcall, rawget, string.format, table.concat, math.floor, math.max, math.min

local El = {}
M.Elegir = El

El.NIVEL = 5
El.OCULTO = "hoy.elegirOficio" -- (la «×» de la tarjeta de Hoy y «Ahora no» de Comercio)

-- Las parejas que se ayudan (lo que se junta lo usa el otro). armadura: los tipos de armadura
-- que crea (1 tela, 2 cuero, 3 malla, 4 placas); armas: crea armas; todos: sirve a cualquier clase.
El.PAREJAS = {
	{ clave = "metal", oficios = { 186, 164 }, armadura = { 3, 4 }, armas = true },
	{ clave = "cuero", oficios = { 393, 165 }, armadura = { 2, 3 } },
	{ clave = "tela", oficios = { 197, 333 }, armadura = { 1 }, tela = true },
	{ clave = "pociones", oficios = { 182, 171 }, todos = true },
	{ clave = "ingenio", oficios = { 186, 202 }, armas = true, todos = true },
	{ clave = "juntar", oficios = { 186, 182 }, todos = true, oro = true },
}
-- La armadura principal de cada clase al 60 (lo que más usa) y sus armas (subclases del juego).
El.ARMADURA = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1 }
El.ARMAS = {
	WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, PALADIN = { 0, 1, 4, 5, 6, 7, 8 },
	HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }, ROGUE = { 2, 3, 4, 7, 13, 15, 16, 18 },
	PRIEST = { 4, 10, 15, 19 }, SHAMAN = { 0, 1, 4, 5, 10, 13, 15 }, MAGE = { 7, 10, 15, 19 },
	WARLOCK = { 7, 10, 15, 19 }, DRUID = { 4, 5, 10, 13, 15 },
}
-- El bit de cada clase en la máscara de clases de un objeto.
El.BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function nivel() return N.LeerNumero and N.LeerNumero(UnitLevel and UnitLevel("player")) or 1 end
local function clase()
	local _, c = llamar(UnitClass, "player")
	-- 1.5.7 (integración): `N.Leer(c) or c` devolvía el secreto cuando N.Leer lo calla (trampa del
	-- secreto de prueba.py); sin poder leerla, ninguna clase.
	return N.Leer(c)
end
local function Of() return M.Oficios end
local function nombreOficio(linea)
	local g = M.OFICIOS_GUIA and M.OFICIOS_GUIA[linea]
	return g and L[g.nombre] or tostring(linea)
end

---------------------------------------------------------------------------
-- ¿Te toca?
---------------------------------------------------------------------------
local cacheToca = { t = -1e9 }
function El.Olvidar() cacheToca = { t = -1e9 } end

-- -> { [linea] = rango } de tus oficios principales (los secundarios no cuentan)
local function principales()
	local out, n = {}, 0
	for _, o in ipairs(Of() and llamar(Of().Lista) or {}) do
		if o.conocido and not (o.guia and o.guia.secundario) then
			out[o.linea] = o.rank or 1
			n = n + 1
		end
	end
	return out, n
end

-- (Hoy repinta cada segundo: se mira una vez cada 30 s)
function El.Toca()
	local t = GetTime and GetTime() or 0
	if t - cacheToca.t < 30 then return cacheToca.r, cacheToca.nv end
	cacheToca.t, cacheToca.r, cacheToca.nv = t, nil, nil
	local nv = nivel()
	if nv < El.NIVEL then return nil end
	local conocidos, n = principales()
	if n >= 2 then return nil end
	cacheToca.r, cacheToca.nv = conocidos, nv
	return conocidos, nv
end

---------------------------------------------------------------------------
-- Las cuentas de cada pareja
---------------------------------------------------------------------------

-- ¿Esta pareja crea lo que usa tu clase? (armadura principal o armas)
local function paraTi(p, c)
	if p.tela and El.ARMADURA[c] == 1 then return true end
	for _, a in ipairs(p.armadura or {}) do if El.ARMADURA[c] == a then return true end end
	return p.armas and (c == "WARRIOR" or c == "PALADIN" or c == "HUNTER") or false
end
El.ParaTi = paraTi

-- Lo que ganas ahora juntando: los materiales del primer tramo de los oficios de juntar de la
-- pareja, con el precio de tu reino. -> { { item, precio | nil }, ... }, conPrecio
local function ganas(p)
	local out, con = {}, 0
	for _, linea in ipairs(p.oficios) do
		local g = M.OFICIOS_GUIA and M.OFICIOS_GUIA[linea]
		local paso = g and g.tipo == "juntar" and g.pasos and g.pasos[1]
		for _, it in ipairs(paso and paso.da or {}) do
			-- 1.7.0 (E1): lo que te queda al subastarlo (la cuenta única de Valor.lua).
			local v = M.Valor and llamar(M.Valor, it) or nil
			local precio = type(v) == "table" and v.subasta and v.subasta.cuenta and v.subasta.neto or nil
			if precio then con = con + 1 end
			out[#out + 1] = { item = it, precio = precio }
		end
	end
	return out, con
end
El.Ganas = ganas

-- Las piezas que puedes usar de las recetas de un oficio de crear (con los datos de Alfa;
-- solo con la ventana abierta y fuera de combate). -> n | nil (sin datos)
-- 1.5.7 (integración): `ceder` (opcional) se llama entre receta y receta: la ventana cuenta en
-- una tarea de Comercio (M.Tarea) para que abrirla no sea un tirón (antes 86-108 ms de una vez:
-- cargar los objetos de Alfa y leer cientos de recetas en el mismo cuadro del clic).
local cachePiezas = {}
local function clavePiezas(linea, c) return tostring(linea) .. ":" .. tostring(c) end
local function piezas(linea, c, ceder)
	local clave = clavePiezas(linea, c)
	if cachePiezas[clave] ~= nil then return cachePiezas[clave] or nil end
	local AD = rawget(_G, "AlfaDatos")
	if enCombate() or not (type(AD) == "table" and AD.RecetasDe and AD.Receta and AD.Objeto and AD.CargarObjetos) then return nil end
	if not llamar(AD.CargarObjetos) then return nil end
	local arm, armas, bit = El.ARMADURA[c], {}, El.BIT[c]
	for _, s in ipairs(El.ARMAS[c] or {}) do armas[s] = true end
	local n, vistos = 0, {}
	for _, h in ipairs(llamar(AD.RecetasDe, linea) or {}) do
		local r = llamar(AD.Receta, h)
		local id = type(r) == "table" and r.objeto
		local o = id and not vistos[id] and llamar(AD.Objeto, id) or nil
		if type(o) == "table" then
			vistos[id] = true
			local deClase = not (o.clases and o.clases > 0 and bit) or (floor(o.clases / bit) % 2 == 1)
			local sirve = (o.clase == 4 and (o.subclase == arm or o.inv == 16 or (o.subclase == 6 and (arm or 0) >= 3)))
				or (o.clase == 2 and armas[o.subclase])
			if deClase and sirve then n = n + 1 end
		end
		if ceder then ceder() end
	end
	cachePiezas[clave] = n
	return n
end
El.Piezas = piezas
-- ¿Ya se contaron las piezas de ese oficio para tu clase? (la ventana no cuenta en el clic)
function El.PiezasListas(linea, c) return cachePiezas[clavePiezas(linea, c or clase())] ~= nil end

-- -> { { clave, oficios, paraTi, ganas, conPrecio, piezas, contando, tienes = { [linea] = true } }, ... } (las de tu clase primero)
-- conPiezas: true las cuenta ahora; "guardadas" (1.5.7, integración) solo usa las ya contadas y marca
-- `contando` donde falta alguna (la ventana las cuenta aparte, en su tarea).
function El.Parejas(conPiezas)
	local c = clase()
	local conocidos = principales()
	local out = {}
	for i, p in ipairs(El.PAREJAS) do
		local g, con = ganas(p)
		local x = { clave = p.clave, oficios = p.oficios, paraTi = paraTi(p, c), todos = p.todos, oro = p.oro, ganas = g, conPrecio = con,
			tienes = {}, orden = i }
		for _, l in ipairs(p.oficios) do if conocidos[l] then x.tienes[l] = true end end
		if conPiezas then
			local total, alguno = 0, false
			for _, l in ipairs(p.oficios) do
				local guia = M.OFICIOS_GUIA and M.OFICIOS_GUIA[l]
				if guia and guia.tipo == "crear" then
					if conPiezas == "guardadas" and cachePiezas[clavePiezas(l, c)] == nil then
						x.contando = true
					else
						local np = piezas(l, c)
						if np then total, alguno = total + np, true end
					end
				end
			end
			x.piezas = (alguno and not x.contando) and total or nil
		end
		out[#out + 1] = x
	end
	-- Primero las que crean lo que usas, luego las que sirven a todos; en su orden.
	table.sort(out, function(a, b)
		local pa, pb = a.paraTi and 0 or (a.todos and 1 or 2), b.paraTi and 0 or (b.todos and 1 or 2)
		if pa ~= pb then return pa < pb end
		return a.orden < b.orden
	end)
	return out
end

local function nombrePareja(x)
	local n = {}
	for _, l in ipairs(x.oficios) do n[#n + 1] = nombreOficio(l) end
	return format(L["%s + %s"], n[1] or "", n[2] or "")
end
El.NombrePareja = nombrePareja

---------------------------------------------------------------------------
-- La tarjeta (Hoy y Comercio)
---------------------------------------------------------------------------
function El.Tarjeta()
	if enCombate() then return nil end
	if K.Descartado and K.Descartado(El.OCULTO) then return nil end
	local conocidos, nv = El.Toca()
	if not conocidos then return nil end
	local n = 0
	for _ in pairs(conocidos) do n = n + 1 end
	local lista = {}
	for _, x in ipairs(El.Parejas(false)) do
		if x.paraTi and #lista < 2 then lista[#lista + 1] = nombrePareja(x) end
	end
	local texto = n == 0 and L["Aún no tienes oficios principales: puedes tener dos."] or L["Tienes un oficio principal: te queda espacio para otro."]
	local cuales = #lista == 2 and format(L["%s o %s"], lista[1], lista[2]) or lista[1]
	if cuales then texto = texto .. " " .. format(L["Para tu clase se ayudan: %s."], cuales) end
	return { clave = "elegirOficio", icono = "ic-oficios", tono = "acento", titulo = L["¿Qué oficio elijo?"], texto = texto,
		ayuda = L["Con tus datos: lo que ganas ahora juntando (con los precios de tu reino) y lo que te deja hacer para tu clase. «Aprender» te lleva al instructor."],
		accion = { texto = L["Ver las opciones"], icono = "ic-seguir", alClic = function() El.Abrir() end } }
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v, ui = nil, {}

local function textoGanas(x)
	local partes = {}
	for i, g in ipairs(x.ganas) do
		if i > 4 then break end
		local nombre = M.NombreObjeto and M.NombreObjeto(g.item) or ("#" .. g.item)
		partes[#partes + 1] = g.precio and format(L["%s (%s c/u)"], nombre, N.DineroTexto(g.precio, true)) or nombre
	end
	if #partes == 0 then return nil end
	local s = format(L["Ahora juntas: %s."], concat(partes, ", "))
	if x.conPrecio == 0 then s = s .. " " .. L["Escanea la subasta y te digo cuánto valen en tu reino."] end
	return s
end

local function tarjetaPareja(x)
	local lineas = {}
	local tg = textoGanas(x)
	if tg then lineas[#lineas + 1] = tg end
	if x.contando then
		lineas[#lineas + 1] = L["Contando las piezas que puedes usar…"]
	elseif x.piezas and x.piezas > 0 then
		lineas[#lineas + 1] = N.Plural(x.piezas, L["Lo que haces: %d pieza que tú puedes usar (tu armadura o tus armas)."], L["Lo que haces: %d piezas que tú puedes usar (tu armadura o tus armas)."])
	elseif x.piezas == 0 and not x.todos then
		lineas[#lineas + 1] = L["Lo que haces casi no lo usa tu clase: sirve para vender o para tu manada."]
	end
	if x.clave == "pociones" then lineas[#lineas + 1] = L["Pociones y elixires: los usa cualquier clase."] end
	if x.clave == "ingenio" then lineas[#lineas + 1] = L["Artilugios, explosivos y miras: sirven a cualquier clase."] end
	if x.clave == "tela" then lineas[#lineas + 1] = L["La tela sale de los humanoides que ya cazas: no hace falta juntar."] end
	if x.oro then lineas[#lineas + 1] = L["Dos de juntar: es lo que más oro deja al empezar (todo se vende)."] end
	local faltan = {}
	for _, l in ipairs(x.oficios) do if not x.tienes[l] then faltan[#faltan + 1] = l end end
	local d = { icono = "ic-oficios", tono = x.paraTi and "acento" or "neutro", titulo = nombrePareja(x),
		sobre = x.paraTi and L["Crea lo que usa tu clase"] or (x.todos and L["Sirve a cualquier clase"] or nil),
		texto = concat(lineas, "\n"), lineas = 6 }
	if #faltan == 0 then
		d.estado = { texto = L["Ya los tienes"], tono = "exito" }
	else
		local l1, l2 = faltan[1], faltan[2]
		d.accion = { texto = format(L["Aprender %s"], nombreOficio(l1)), icono = "ic-flecha", alClic = function() El.Aprender(l1) end }
		if l2 then d.secundaria = { texto = format(L["Aprender %s"], nombreOficio(l2)), alClic = function() El.Aprender(l2) end } end
	end
	return d
end

function El.Aprender(linea)
	if Of() and Of().Instructor then return Of().Instructor(linea) end
	return false
end

local function acomodar()
	if not (v and v:IsShown() and ui.pila) then return end
	local ancho = v:AnchoCuerpo() - 2 * v.margen
	local h = ui.pila:Acomodar(ancho)
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

local function parrafo(p)
	local b = CreateFrame("Frame", nil, p)
	b.Texto = K.Texto(b, "nota", "textoSuave")
	b.Texto:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	function b:Set(t) K.Escribir(self.Texto, t or "") end
	function b:Acomodar(ancho)
		local h = K.Parrafo(self.Texto, ancho)
		self:SetHeight(max(1, h))
		return h
	end
	return b
end

local contar -- (abajo)

local function llenar()
	if not (v and v:IsShown()) then return end
	local conocidos = principales()
	local n = 0
	for _ in pairs(conocidos) do n = n + 1 end
	ui.intro:Set(L["Cada personaje puede tener dos oficios principales (y además Cocina, Pesca y Primeros auxilios). Estas parejas se ayudan: lo que juntas con uno, lo usa el otro. Ninguna es mala: con tus datos, así se ve."]
		.. (n > 0 and (" " .. L["Ya tienes uno: las parejas que lo llevan te piden solo el otro."]) or ""))
	-- 1.5.7 (integración): con las piezas ya contadas; las que faltan, en su tarea (y se vuelve a llenar).
	local datos, falta = {}, false
	for _, x in ipairs(El.Parejas("guardadas")) do
		datos[#datos + 1] = tarjetaPareja(x)
		if x.contando then falta = true end
	end
	ui.rejilla:Llenar(datos)
	acomodar()
	if falta then contar() end
end

-- Cuenta en una tarea de Comercio (M.Tarea: 3 ms por cuadro, nada en combate) las piezas que
-- faltan: primero carga los objetos de Alfa en su propio cuadro, luego las recetas de a poco.
local contando = false
contar = function()
	if contando or enCombate() or type(M.Tarea) ~= "function" then return end
	local c = clase()
	contando = true
	local quedo = M.Tarea("comercio:elegirPiezas", function()
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) == "table" and AD.ObjetosListos and not AD.ObjetosListos() and AD.CargarObjetos then
			llamar(AD.CargarObjetos)
			coroutine.yield() -- (el resto, en otro cuadro)
		end
		for _, p in ipairs(El.PAREJAS) do
			for _, l in ipairs(p.oficios) do
				local guia = M.OFICIOS_GUIA and M.OFICIOS_GUIA[l]
				if guia and guia.tipo == "crear" and cachePiezas[clavePiezas(l, c)] == nil then
					-- (el índice de recetas se arma una vez: en su propio cuadro)
					if AD and AD.RecetasDe then llamar(AD.RecetasDe, l) coroutine.yield() end
					if piezas(l, c, M.Ceder) == nil then cachePiezas[clavePiezas(l, c)] = false end
				end
			end
		end
		contando = false
		if El.Visible() then K.Despues(0, llenar) end
	end, function() contando = false end)
	if not quedo then contando = false end
end

local function armar()
	v = K.Ventana({ nombre = "AlfaComercioElegir", titulo = L["¿Qué oficio elijo?"], icono = "ic-oficios", ancho = 640, alto = 600, desplazar = true })
	v:SetTitulo(L["¿Qué oficio elijo?"], L["Las parejas que se ayudan, con tus números"], "ic-oficios")
	v.alAcomodar = acomodar
	local p = K.Pila(v.Cuerpo, { espacio = ESP.base })
	ui.pila = p
	ui.intro = p:Agregar(parrafo(p))
	ui.rejilla = p:Agregar(K.Rejilla(p, { min = 280, gap = ESP.m }), { espacio = ESP.m })
end

function El.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("comercio.elegir", function() El.Abrir() end) end
		N.Imprimir(L["Te enseño los oficios al terminar el combate."])
		return false
	end
	if not v then armar() end
	-- (lo que no se pudo contar la otra vez, sin datos, se vuelve a intentar)
	for k, x in pairs(cachePiezas) do if x == false then cachePiezas[k] = nil end end
	v:Abrir()
	llenar()
	K.Despues(0.05, acomodar)
	return true
end
function El.Visible() return v ~= nil and v:IsShown() end
function El.Ventana() return v end

-- Lo que cambia: un oficio nuevo (la tarjeta se va sola) y los precios.
N.Evento("SKILL_LINES_CHANGED", function()
	El.Olvidar()
	if El.Visible() then K.Despues(0.4, llenar) end
end)
N.Evento("PLAYER_LEVEL_UP", El.Olvidar)

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.ElegirTarjeta = function() return El.Tarjeta() end
AlfaComercio.ElegirOficio = function() return El.Abrir() end
