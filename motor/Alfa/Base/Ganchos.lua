-- Alfa - Base: líneas en los globos y clics en objetos, con un solo gancho al juego (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.LineasObjeto(dueno, fn(globo, enlace, idObjeto))        globos de objetos (GameTooltip, ItemRefTooltip)
--   N.LineasUnidad(dueno, fn(globo, unidad))                  globos de unidades (GameTooltip)
--   N.LineasObjetoMundo(dueno, fn(globo, idObjeto, nombre))   globos de objetos del mundo
--                                                             (GameTooltip; id o nombre pueden faltar, nunca los dos)
--   N.ClicObjeto(dueno, fn(enlace, idObjeto))                 clic con Mayús/Ctrl/Alt en un objeto
--   N.AgregarLinea(globo, izq, der?, r, g, b, rd, gd, bd)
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
local function correr(tipo, ...)
	local lista = registros[tipo]
	local n = #lista
	if n == 0 then return 0 end
	-- (una copia: quien registra o quita durante el reparto no salta a nadie)
	local fns = {}
	for i = 1, n do fns[i] = lista[i].fn end
	local bien = 0
	for i = 1, n do
		local ok, err = pcall(fns[i], ...)
		if ok then bien = bien + 1 else B.Error(err) end
	end
	return bien
end

function B.AgregarLinea(globo, izq, der, r, g, b, rd, gd, bd)
	if not globo or izq == nil then return end
	if der ~= nil and globo.AddDoubleLine then
		globo:AddDoubleLine(izq, der, r, g, b, rd, gd, bd)
	elseif globo.AddLine then
		globo:AddLine(izq, r, g, b)
	end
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

local function alLimpiar(globo) puestas[globo] = nil end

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
	correr(tipo, globo, ...)
	local despues = lineas(globo)
	if despues and antes and despues > antes then
		puestas[globo] = { tipo = tipo, clave = clave, lineas = despues }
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

instalar.objeto = function()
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

B.Publicar("LineasObjeto", "LineasUnidad", "LineasObjetoMundo", "ClicObjeto", "AgregarLinea")
