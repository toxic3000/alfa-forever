-- Alfa - Base: líneas en los globos y clics en objetos, con un solo gancho al juego (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.LineasObjeto(dueno, fn(globo, enlace, idObjeto))        globos de objetos (GameTooltip, ItemRefTooltip)
--   N.LineasUnidad(dueno, fn(globo, unidad))                  globos de unidades (GameTooltip)
--   N.LineasObjetoMundo(dueno, fn(globo, idObjeto, nombre))   globos de objetos del mundo
--                                                             (GameTooltip; id o nombre pueden faltar, nunca los dos)
--   N.ClicObjeto(dueno, fn(enlace, idObjeto))                 clic con Mayús/Ctrl/Alt en un objeto
--   N.AgregarLinea(globo, izq, der?, r, g, b, rd, gd, bd, envolver, clase)
--   N.AgregarTexto(globo, texto, r, g, b, envolver, clase)    como AddLine, pero por aquí; clase: 0 principal,
--     1 detalle, 2 pista, -1 fija: la pediste tú con su ajuste y ni se esconde ni ocupa lugar («ver el ID
--     siempre») (nil: la primera línea de su dueño es la principal; las demás, detalle)
--   N.AgregarDetalle(globo, texto, r, g, b, envolver)         una segunda línea, aunque sea la primera de su dueño
--   N.AgregarPista(globo, texto, r, g, b)                     la pista de un gesto («Alt+clic: ...»): va al final
--
-- 1.7.1 (U2, «ruido»): en el cuadro del juego salen como mucho B.TOPE_GLOBO (2) líneas de Alfa, las
-- más útiles; con Mayús (o con el ajuste comodidades.cuadroTodo), todas. Mientras corren los dueños de
-- un globo, lo que ponen con N.AgregarLinea/Texto/Pista no se escribe: se junta, y al final este archivo
-- (el único que decide) escoge y pinta:
--   1. la línea principal (la primera) de cada dueño, en el orden de B.ORDEN_GLOBO;
--   2. si queda lugar, sus segundas líneas, en el mismo orden;
--   3. al último, las pistas de un gesto.
-- Si algo quedó escondido, «Mayús: más» va tenue en una de las líneas que sí salen (nunca una línea
-- más). Al presionar o soltar Mayús con el cuadro abierto se rehace (RefreshData), nunca en combate.
-- Quien escribe directo en el globo (globo:AddLine) no se puede esconder: sus líneas cuentan en el tope.
--   B.JuntandoGlobo() -> true mientras corren los dueños (para las pruebas)
--   B.GloboDecorado(globo) -> true si Alfa ya puso líneas en lo que enseña ese globo (o la base lo
--     acaba de rehacer): al cambiar Mayús lo rehace la base, y nadie más tiene que hacerlo
--
-- Un registro por dueño: registrar otra vez lo cambia en su lugar; fn = nil lo
-- quita. Corren en el orden en que se registraron, cada uno protegido (el
-- error de uno no le quita sus líneas a otro). El gancho al juego se pone
-- cuando llega el primero de su tipo:
--   * globos: TooltipDataProcessor.AddTooltipPostCall (Item, Unit, Object); sin
--     él, OnTooltipSetItem / OnTooltipSetUnit (y Show() para que mida bien);
--   * clics: hooksecurefunc("HandleModifiedItemClick") (bolsas, botín y
--     enlaces del chat pasan por ahí), que nunca contamina a quien llama.
-- Se saltan los globos prohibidos (IsForbidden) y los valores secretos. Con
-- Alfa oculto (N.Oculto) nadie agrega líneas ni atiende clics.

local B = AlfaBase
local type, pcall, tonumber = type, pcall, tonumber

local function secreto(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end

local registros = { objeto = {}, unidad = {}, mundo = {}, clic = {} }
local instalar = {} -- tipo -> fn (se borra al usarse)

local function registrar(tipo, dueno, fn)
	if dueno == nil then return false end
	local lista = registros[tipo]
	for i = 1, #lista do
		if lista[i].dueno == dueno then
			if fn == nil then table.remove(lista, i) else lista[i].fn = fn end
			return true
		end
	end
	if type(fn) ~= "function" then return false end
	lista[#lista + 1] = { dueno = dueno, fn = fn }
	local poner = instalar[tipo]
	if poner then
		instalar[tipo] = nil
		poner()
	end
	return true
end

function B.LineasObjeto(dueno, fn) return registrar("objeto", dueno, fn) end
function B.LineasUnidad(dueno, fn) return registrar("unidad", dueno, fn) end
function B.LineasObjetoMundo(dueno, fn) return registrar("mundo", dueno, fn) end
function B.ClicObjeto(dueno, fn) return registrar("clic", dueno, fn) end

-- Corre los de un tipo. -> cuántos terminaron sin error
local junta -- (abajo) lo que se va juntando del globo de ahora
local function correr(tipo, ...)
	local lista = registros[tipo]
	local n = #lista
	if n == 0 then return 0 end
	-- (una copia: quien registra o quita durante el reparto no salta a nadie)
	local copia = {}
	for i = 1, n do copia[i] = lista[i] end
	local bien = 0
	for i = 1, n do
		local o = copia[i]
		if junta then junta.dueno = o.dueno end
		local ok, err = pcall(o.fn, ...)
		if ok then bien = bien + 1 else B.Error(err) end
	end
	return bien
end

---------------------------------------------------------------------------
-- 1.7.1 (U2, «ruido»): lo que se ve en el globo (el contrato, arriba)
---------------------------------------------------------------------------
B.TOPE_GLOBO = 2

-- De lo más útil a lo menos: primero lo que te pide algo (una misión, la guía), luego qué hacer con
-- el objeto y cuánto deja, si te sirve de equipo, lo que tú marcaste, de dónde sale y cuántos tienes
-- (lo de tus bolsas ya se ve en el ícono).
-- En una criatura o un jugador: la misión, cuándo vuelve un raro, lo que suelta o lo que tiene para
-- ti, quién es de la manada y su guarida, a quién apunta y su montura. El ID, al final (sale con Mayús).
local ORDEN = {}
B.ORDEN_GLOBO = {
	"Alfa_Combate:puedo", "comodidades.misiones", "Alfa_Comodidades_ParaDespues", "enciclopedia.jefe", "comercio", "comodidades.equipo", "Alfa_Bolsas_Comparar",
	"Alfa_Bolsas_Candado", "comodidades.marcas", "Alfa_Comercio_Pila", "enciclopedia.origen", "Alfa_Bolsas",
	"Alfa_Manada:reloj", "Alfa_Enciclopedia:blanco", "Alfa_Manada", "Alfa_Manada:guaridas", "Alfa_Manada:companeros", "Alfa_Comodidades",
	"enciclopedia.montura", "Alfa_Comodidades:ids", "Alfa_Comodidades:ids:u",
}
for i, d in ipairs(B.ORDEN_GLOBO) do ORDEN[d] = i end
local SIN_LUGAR = 500 -- (un dueño que no está en la lista va después, en su orden de registro)

local libres = {} -- las juntas se reusan (un globo se rehace a cada rato)
local function tomarJunta(globo)
	local j = table.remove(libres) or { lineas = {}, cuenta = {}, elegidas = {} }
	j.globo, j.n, j.dueno, j.fijas = globo, 0, nil, 0
	for k in pairs(j.cuenta) do j.cuenta[k] = nil end
	return j
end
local function soltarJunta(j)
	j.globo, j.dueno = nil, nil
	for i = #j.elegidas, 1, -1 do j.elegidas[i] = nil end
	libres[#libres + 1] = j
end

-- clase: -1 fija, 0 principal, 1 detalle, 2 pista; nil: la primera línea de su dueño es la principal.
local function anotar(izq, der, r, g, b, rd, gd, bd, envolver, clase)
	local j = junta
	local n = j.n + 1
	local x = j.lineas[n]
	if not x then x = {} j.lineas[n] = x end
	x.izq, x.der, x.r, x.g, x.b, x.rd, x.gd, x.bd, x.envolver = izq, der, r, g, b, rd, gd, bd, envolver and true or false
	local quien = j.dueno or ""
	local k = (j.cuenta[quien] or 0) + 1
	j.cuenta[quien] = k
	local lugar = (ORDEN[quien] or SIN_LUGAR) * 1000 + n
	-- clave: para escoger (la principal de cada dueño, luego las demás, luego las pistas);
	-- pinta: para pintar (cada dueño con sus líneas juntas; las pistas al final)
	x.clave = (clase or (k > 1 and 1 or 0)) * 1000000 + lugar
	x.pinta = (clase == 2 and 1000000 or 0) + lugar
	j.n = n
	if clase == -1 then j.fijas = j.fijas + 1 end
end

local function escribir(globo, izq, der, r, g, b, rd, gd, bd, envolver)
	if der ~= nil and globo.AddDoubleLine then
		globo:AddDoubleLine(izq, der, r, g, b, rd, gd, bd)
	elseif globo.AddLine then
		globo:AddLine(izq, r, g, b, envolver and true or nil)
	end
end

function B.AgregarLinea(globo, izq, der, r, g, b, rd, gd, bd, envolver, clase)
	if not globo or izq == nil then return end
	if junta and junta.globo == globo then return anotar(izq, der, r, g, b, rd, gd, bd, envolver, clase) end
	escribir(globo, izq, der, r, g, b, rd, gd, bd, envolver)
end
function B.AgregarTexto(globo, texto, r, g, b, envolver, clase)
	if not globo or texto == nil then return end
	if junta and junta.globo == globo then return anotar(texto, nil, r, g, b, nil, nil, nil, envolver, clase) end
	escribir(globo, texto, nil, r, g, b, nil, nil, nil, envolver)
end
function B.AgregarDetalle(globo, texto, r, g, b, envolver) return B.AgregarTexto(globo, texto, r, g, b, envolver, 1) end
function B.AgregarPista(globo, texto, r, g, b) return B.AgregarTexto(globo, texto, r, g, b, false, 2) end

local function porClave(a, b) return a.clave < b.clave end
local function porPinta(a, b) return a.pinta < b.pinta end

local function conMayus() return IsShiftKeyDown ~= nil and IsShiftKeyDown() == true end
local function verTodo() return conMayus() or (B.Ajuste ~= nil and B.Ajuste("comodidades.cuadroTodo") == true) end

-- Escoge y pinta. sueltas: las líneas que alguien puso directo en el globo. -> cuántas se escondieron
local PISTA_COLOR = "|cff8a8f99"
local function pintarJunta(globo, j, sueltas)
	local n = j.n
	if n == 0 then return 0 end
	local el = j.elegidas
	for i = 1, n do el[i] = j.lineas[i] end
	for i = #el, n + 1, -1 do el[i] = nil end
	local caben = verTodo() and n or math.max(0, B.TOPE_GLOBO - (sueltas or 0)) + j.fijas
	if n > caben then
		table.sort(el, porClave)
		for i = n, caben + 1, -1 do el[i] = nil end
	end
	table.sort(el, porPinta)
	local escondidas = n - #el
	-- «Mayús: más», tenue: a la derecha de la primera línea sin nada a la derecha (ni que se
	-- envuelva); si no hay, al final de la última.
	local donde
	if escondidas > 0 and #el > 0 then
		for i = 1, #el do
			if el[i].der == nil and not el[i].envolver then donde = i break end
		end
		-- (un texto secreto, en una mazmorra, no se puede pegar con otro: sin pista)
		local ultima = el[#el]
		if not donde and not (issecretvalue and (issecretvalue(ultima.izq) or issecretvalue(ultima.der))) then donde = -#el end
	end
	local pista = donde and (PISTA_COLOR .. (B.T and B.T("Mayús: más") or "Mayús: más") .. "|r") or nil
	for i = 1, #el do
		local x = el[i]
		if donde == i then
			escribir(globo, x.izq, pista, x.r, x.g, x.b, 0.54, 0.56, 0.6)
		elseif donde == -i then
			if x.der ~= nil then escribir(globo, x.izq, x.der .. "  " .. pista, x.r, x.g, x.b, x.rd, x.gd, x.bd)
			else escribir(globo, x.izq .. "  " .. pista, nil, x.r, x.g, x.b, nil, nil, nil, x.envolver) end
		else
			escribir(globo, x.izq, x.der, x.r, x.g, x.b, x.rd, x.gd, x.bd, x.envolver)
		end
	end
	return escondidas
end

---------------------------------------------------------------------------
-- Globos
---------------------------------------------------------------------------
local function prohibido(globo)
	if not (globo and globo.IsForbidden) then return false end
	local ok, si = pcall(globo.IsForbidden, globo)
	if not ok or secreto(si) then return true end
	return si and true or false
end

local function lineas(globo)
	if not globo.NumLines then return nil end
	local ok, n = pcall(globo.NumLines, globo)
	if ok and type(n) == "number" and not secreto(n) then return n end
	return nil
end

-- Lo último que recibió cada globo: { tipo, clave, lineas }. Mientras no se
-- limpie, otra llamada por lo mismo (el juego la repite al agregar líneas)
-- no las pone otra vez. El conteo solo no basta: al rehacerse puede traer más
-- líneas del juego, por eso se escucha OnTooltipCleared (una vez por globo).
local puestas = setmetatable({}, { __mode = "k" })
local escuchado = setmetatable({}, { __mode = "k" })
-- 1.7.1: los globos donde Alfa puso (o escondió) algo, y si fue con Mayús.
local decorados = setmetatable({}, { __mode = "k" })

local function alLimpiar(globo) puestas[globo], decorados[globo] = nil, nil end

local function escucharLimpieza(globo)
	if escuchado[globo] then return end
	escuchado[globo] = true
	if not globo.HookScript then return end
	local ok, tiene = true, true
	if globo.HasScript then ok, tiene = pcall(globo.HasScript, globo, "OnTooltipCleared") end
	if not ok then
		B.AnotarSinAvisar(tiene)
	elseif tiene ~= false then
		local bien, err = pcall(globo.HookScript, globo, "OnTooltipCleared", alLimpiar)
		if not bien then B.AnotarSinAvisar(err) end
	end
end

-- -> cuántas líneas se agregaron
local function decorar(tipo, globo, clave, ...)
	if B.Oculto() then return 0 end
	escucharLimpieza(globo)
	local antes = lineas(globo)
	local ultima = puestas[globo]
	if ultima and ultima.clave == clave and ultima.tipo == tipo and antes and antes >= ultima.lineas then return 0 end
	local j, previa = tomarJunta(globo), junta
	junta = j
	correr(tipo, globo, ...)
	junta = previa
	local alCorrer = lineas(globo)
	local sueltas = alCorrer and antes and alCorrer > antes and alCorrer - antes or 0
	local n = j.n
	local ok, err = pcall(pintarJunta, globo, j, sueltas)
	if not ok then B.Error(err) end
	local fijas = j.fijas
	soltarJunta(j)
	if n > 0 or sueltas > 0 then decorados[globo] = conMayus() and 2 or 1 end
	local despues = lineas(globo)
	if despues and antes and despues > antes then
		puestas[globo] = { tipo = tipo, clave = clave, lineas = despues }
		-- 1.7.2 (42): mientras /alfa confirmar no sepa si en el juego salen las que tocan, mira lo que quedó a la vista
		-- (AlPintarGlobo(tipo, globo, antes, despues, cuántas había, fijas, si iban todas); nil en cuanto lo sabe).
		if B.AlPintarGlobo then B.Intentar("globo.mirar", B.AlPintarGlobo, tipo, globo, antes, despues, n + sueltas, fijas, verTodo()) end
		return despues - antes
	end
	puestas[globo] = nil
	return 0
end

local function enlaceDe(globo)
	local enlace
	if TooltipUtil and TooltipUtil.GetDisplayedItem then
		local ok, _, l = pcall(TooltipUtil.GetDisplayedItem, globo)
		if ok then enlace = l end
	end
	if enlace == nil and globo.GetItem then
		local ok, _, l = pcall(globo.GetItem, globo)
		if ok then enlace = l end
	end
	if type(enlace) ~= "string" or secreto(enlace) then return nil end
	return enlace
end

local function idDeEnlace(enlace)
	return type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")) or nil
end

function B.AlGloboObjeto(globo, datos)
	if globo ~= GameTooltip and globo ~= ItemRefTooltip then return 0 end
	if prohibido(globo) or #registros.objeto == 0 then return 0 end
	local id = datos and datos.id
	if secreto(id) or type(id) ~= "number" then id = nil end
	local enlace = enlaceDe(globo)
	id = id or idDeEnlace(enlace)
	if not id then return 0 end
	return decorar("objeto", globo, enlace or id, enlace, id)
end

local function unidadDe(globo, datos)
	local guid = datos and datos.guid
	if guid ~= nil and not secreto(guid) and UnitTokenFromGUID then
		local ok, u = pcall(UnitTokenFromGUID, guid)
		if ok and type(u) == "string" and not secreto(u) then return u end
	end
	if globo.GetUnit then
		local ok, _, u = pcall(globo.GetUnit, globo)
		if ok and type(u) == "string" and not secreto(u) then return u end
	end
	return nil
end

function B.AlGloboUnidad(globo, datos)
	if globo ~= GameTooltip or prohibido(globo) or #registros.unidad == 0 then return 0 end
	local u = unidadDe(globo, datos)
	if not u then return 0 end
	local guid = UnitGUID and UnitGUID(u)
	if secreto(guid) then guid = nil end
	return decorar("unidad", globo, guid or u, u)
end

-- "GameObject-0-4372-0-17-2843-0000123456" -> 2843
local function idDeGuidMundo(guid)
	if type(guid) ~= "string" or secreto(guid) then return nil end
	local clase, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	if clase ~= "GameObject" then return nil end
	return tonumber(id)
end

function B.AlGloboMundo(globo, datos)
	if globo ~= GameTooltip or prohibido(globo) or #registros.mundo == 0 or type(datos) ~= "table" then return 0 end
	local id = datos.id
	if secreto(id) or type(id) ~= "number" then id = idDeGuidMundo(datos.guid) end
	local nombre
	local ls = datos.lines
	if type(ls) == "table" and not secreto(ls) then
		local primera = ls[1]
		if type(primera) == "table" and not secreto(primera) then
			local t = primera.leftText
			if type(t) == "string" and not secreto(t) and t ~= "" then nombre = t end
		end
	end
	if not (id or nombre) then return 0 end
	return decorar("mundo", globo, id or nombre, id, nombre)
end

local function procesador()
	local P = TooltipDataProcessor
	local T = Enum and Enum.TooltipDataType
	if P and P.AddTooltipPostCall and T then return P, T end
	return nil
end

-- Los scripts de respaldo corren antes de que el globo mida: Show() lo vuelve a medir.
local function mostrarSiPuso(globo, n)
	if n > 0 and globo.Show then globo:Show() end
end

---------------------------------------------------------------------------
-- 1.7.1: Mayús con el cuadro abierto
---------------------------------------------------------------------------
function B.JuntandoGlobo() return junta ~= nil end
local rehecho = setmetatable({}, { __mode = "k" }) -- globo -> cuándo lo rehízo la base (por si al soltar se quedó sin líneas)
local function ahora() return GetTime and GetTime() or 0 end
function B.GloboDecorado(globo) return globo ~= nil and (decorados[globo] ~= nil or rehecho[globo] == ahora()) end

local function rehacer(globo)
	if not globo or prohibido(globo) or type(globo.RefreshData) ~= "function" then return end
	if globo.IsShown and not globo:IsShown() then return end
	rehecho[globo] = ahora()
	local ok, err = pcall(globo.RefreshData, globo)
	if not ok then B.AnotarSinAvisar(err) end
end

local escuchandoMayus = false
local function escucharMayus()
	if escuchandoMayus then return end
	escuchandoMayus = B.Evento("MODIFIER_STATE_CHANGED", function(_, tecla)
		if tecla ~= "LSHIFT" and tecla ~= "RSHIFT" then return end
		if InCombatLockdown and InCombatLockdown() then return end
		local con = conMayus()
		for _, globo in ipairs({ GameTooltip, ItemRefTooltip }) do
			local estado = globo and decorados[globo]
			-- (1 = se armó sin Mayús, 2 = con Mayús: solo se rehace si cambió)
			if estado and (estado == 2) ~= con then rehacer(globo) end
		end
	end) or true
end

instalar.objeto = function()
	escucharMayus()
	local P, T = procesador()
	if P and T.Item then
		P.AddTooltipPostCall(T.Item, function(globo, datos) B.AlGloboObjeto(globo, datos) end)
		return
	end
	for _, globo in ipairs({ GameTooltip, ItemRefTooltip }) do
		if globo and globo.HookScript then
			globo:HookScript("OnTooltipSetItem", function(g) mostrarSiPuso(g, B.AlGloboObjeto(g, nil)) end)
		end
	end
end

instalar.unidad = function()
	escucharMayus()
	local P, T = procesador()
	if P and T.Unit then
		P.AddTooltipPostCall(T.Unit, function(globo, datos) B.AlGloboUnidad(globo, datos) end)
		return
	end
	if GameTooltip and GameTooltip.HookScript then
		GameTooltip:HookScript("OnTooltipSetUnit", function(g) mostrarSiPuso(g, B.AlGloboUnidad(g, nil)) end)
	end
end

instalar.mundo = function()
	local P, T = procesador()
	if P and T.Object then
		P.AddTooltipPostCall(T.Object, function(globo, datos) B.AlGloboMundo(globo, datos) end)
	end
end

---------------------------------------------------------------------------
-- Clics con modificador en objetos
---------------------------------------------------------------------------
function B.AlClicObjeto(enlace)
	if type(enlace) ~= "string" or secreto(enlace) or B.Oculto() then return end
	local id = idDeEnlace(enlace)
	if not id then return end
	correr("clic", enlace, id)
end

instalar.clic = function()
	if type(HandleModifiedItemClick) == "function" and hooksecurefunc then
		hooksecurefunc("HandleModifiedItemClick", B.AlClicObjeto)
	end
end

B.Publicar("LineasObjeto", "LineasUnidad", "LineasObjetoMundo", "ClicObjeto", "AgregarLinea", "AgregarTexto", "AgregarDetalle", "AgregarPista",
	"GloboDecorado")
