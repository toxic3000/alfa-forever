-- Alfa - Comodidades: tus misiones en los globos (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- qol.questTooltips (de fábrica, sí): al pasar el ratón por algo que cuenta
-- para una misión de tu registro, su globo lo dice en una línea, con el título
-- de la misión a la izquierda y lo que falta a la derecha:
--   en el bicho que hay que matar      «La amenaza kobold:   Matar Kobold 3/10»
--   en el que suelta lo que juntas     «Velas para Elwynn:   Vela grande 3/8»
--   en el objeto que juntas            «Velas para Elwynn:   3/8»
--   en un objeto del mundo que usas    «Ritual:              Altar 0/1»
-- Lo terminado (o la misión lista para entregar) va en verde; lo que falta, tenue.
-- Todo sale de lo ya juntado (MisionesDatos.lua): un globo cuesta una búsqueda
-- en una tabla y jamás carga datos. Nada en un globo prohibido ni con un valor
-- secreto (los ganchos de la base ya los saltan). La marca ∞ de lo nuevo de
-- Forever va tras el título (ui.newInForever).
-- Las placas de nombre con la marca de misión son de Alfa_Combate (MarcaMision.lua).
--
--   Gl.Lineas(lista, propio, idPropio, nombrePropio) -> { { izquierda, derecha, hecho }, ... }
--   (nombrePropio: el del bicho del globo, para «Matar <nombre>»; sin él, el del objetivo)

local ADDON, M = ...
local N, L = M.N, M.L
local Md = M.MisionesDatos

local type, ipairs, pcall, tostring, format = type, ipairs, pcall, tostring, string.format

local Gl = {}
M.MisionesGlobo = Gl

local function encendido()
	return Md.Manda() and N.Ajuste("qol.questTooltips") ~= false
end

local function cuenta(e) return format("%d/%d", e.lleva or 0, e.pide or 1) end

-- propio: el tipo de lo que está en el globo («matar» en un bicho, «juntar» en
-- un objeto, «usar» en un objeto del mundo) para no repetir su nombre.
function Gl.Lineas(lista, propio, idPropio, nombrePropio)
	local out = {}
	for _, e in ipairs(lista or {}) do
		local derecha
		local esEl = e.tipo == propio and not e.suelta and (idPropio == nil or e.id == nil or e.id == idPropio)
		if esEl and e.tipo == "matar" then
			derecha = L["Matar"] .. " " .. (nombrePropio or e.texto or "") .. " " .. cuenta(e)
		elseif esEl then
			derecha = cuenta(e)
		else
			derecha = (e.texto and (e.texto .. " ") or "") .. cuenta(e)
		end
		out[#out + 1] = { (e.titulo or "") .. Md.Marca(e.q) .. ":", derecha, e.hecho and true or false }
	end
	return out
end

-- 1.8.5: cuántas faltan para el final de su cadena y qué da (Rutas/Cadena.lua, la misma línea del menú de la
-- misión). UNA sola, de la primera misión del globo que sigue una cadena: es una segunda línea (sale si hay lugar o
-- con Mayús). -> texto | nil
local function lineaCadena(lista)
	local R = rawget(_G, "AlfaRuta")
	local f = type(R) == "table" and R.LineaCadena
	if type(f) ~= "function" then return nil end
	for _, e in ipairs(lista or {}) do
		if e.q and not e.hecho then
			local ok, t = pcall(f, e.q)
			if ok and type(t) == "string" and t ~= "" then return t end
		end
	end
	return nil
end
Gl.LineaCadena = lineaCadena

local function poner(globo, lineas, cadena)
	local K = N.Kit
	local qr, qg, qb = 0.95, 0.82, 0.42
	local dr, dg, db, hr, hg, hb = 0.69, 0.72, 0.8, 0.42, 0.85, 0.6
	if K and K.Color then
		qr, qg, qb = K.Color("quest")
		dr, dg, db = K.Color("textDim")
		hr, hg, hb = K.Color("success")
	end
	for _, l in ipairs(lineas) do
		if l[3] then N.AgregarLinea(globo, l[1], l[2], qr, qg, qb, hr, hg, hb)
		else N.AgregarLinea(globo, l[1], l[2], qr, qg, qb, dr, dg, db) end
	end
	if cadena and N.AgregarDetalle then N.AgregarDetalle(globo, cadena, dr, dg, db, true) end
end

local function nombreDe(unidad)
	local n = UnitName and UnitName(unidad)
	if n == nil or (N.Secreto and N.Secreto(n)) then return nil end
	return n
end

function Gl.Unidad(globo, unidad)
	if not encendido() or not unidad then return end
	local Cl = N.Cliente
	local npc = Cl and Cl.IdPnj and Cl.IdPnj(unidad)
	local nombre = nombreDe(unidad)
	local lista = npc and Md.DePnj(npc)
	if not lista then
		-- (una misión que los datos no conocen: por el nombre del bicho)
		if UnitIsPlayer and UnitIsPlayer(unidad) then return end
		lista = Md.DeNombre(nombre)
	end
	if lista then poner(globo, Gl.Lineas(lista, "matar", npc, nombre), lineaCadena(lista)) end
end

function Gl.Objeto(globo, _, item)
	if not encendido() or not item then return end
	local lista = Md.DeObjeto(item)
	if not lista then
		local Cl = N.Cliente
		local nombre = Cl and Cl.NombreObjeto and Cl.NombreObjeto(item)
		lista = Md.DeNombre(nombre)
	end
	if lista then poner(globo, Gl.Lineas(lista, "juntar", item), lineaCadena(lista)) end
end

function Gl.Mundo(globo, obj, nombre)
	if not encendido() then return end
	local lista = obj and Md.DeMundo(obj)
	if not lista and nombre then lista = Md.DeNombre(nombre) end
	if lista then poner(globo, Gl.Lineas(lista, "usar", obj), lineaCadena(lista)) end
end

local function seguro(fn) return function(...) local ok = pcall(fn, ...) return ok end end
if N.LineasUnidad then N.LineasUnidad("comodidades.misiones", seguro(Gl.Unidad)) end
if N.LineasObjeto then N.LineasObjeto("comodidades.misiones", seguro(Gl.Objeto)) end
if N.LineasObjetoMundo then N.LineasObjetoMundo("comodidades.misiones", seguro(Gl.Mundo)) end
