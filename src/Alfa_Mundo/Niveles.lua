-- Alfa - Mundo: los niveles de cada zona, de los datos de Alfa (1.4.9).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.4.8 el rango de niveles de una zona salía de una tabla del motor
-- (Maps/ZoneLevels.lua, con datos de terceros). Ahora sale de AlfaDatos
-- (VMaNGOS y CMaNGOS, src/Alfa_Datos): las criaturas normales (rango 0) sin nada
-- que ofrecer (ni misiones, ni comercio, ni guardias que charlan: banderas 0) de
-- cada zona, contadas por cada punto donde aparecen; el rango es del 10 % al 90 %
-- de esos niveles, sin los bichitos (más de 8 niveles bajo la mediana). La zona
-- de cada punto la dice el juego (C_Map.GetMapPosFromWorldPos, como AlfaDatos.Lugares):
-- un punto en una cueva cuenta para la zona que la contiene.
--
-- 1.5.0 (paridad con la 1.4.6): el rango ya viene calculado en el paquete
-- (NivelesDatos.lua, M.NIVELES_ZONA, de tools/niveles.py con la rejilla de zonas que
-- midió /alfa mapas): en el juego no se calcula nada. Antes, la primera vez que algo
-- pedía niveles, el juego hacía ~27 000 preguntas de mapa (más otras tantas de vuelta).
-- Lo de abajo queda solo para un paquete sin esa tabla:
-- se calcula una vez por cuenta (y otra si cambia el paquete de datos), poco a poco
-- (PRESUPUESTO_MS por cuadro, nunca en combate) y solo si AlfaDatos ya está
-- cargado (lo carga el mapa de Alfa al abrirse, o lo que lo pida): nada se carga
-- desde aquí. Lo calculado queda en AlfaNucleoDB.mundo.nivelesZona. Mientras no
-- esté (y en las zonas que las bases no traen, las de Forever), la del juego
-- (C_Map.GetMapLevels). 1.5.0: la tabla vieja del motor ya no se usa.
--
--   Nv.De(zona) -> lo, hi, fuente ("alfa" | "juego") | nil
--   Nv.Calcular(listo) -> true si ya estaba   Nv.Listo() -> bool   Nv.Olvidar()
--   Nv.Comparar() -> { { zona, alfa = { lo, hi }, juego = { lo, hi } }, ... }
--   Nv.DeLista(niveles) -> lo, hi | nil   (el cálculo, para el banco)

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pairs, ipairs, pcall, tonumber, floor, ceil, format = type, pairs, ipairs, pcall, tonumber, math.floor, math.ceil, string.format
local sort = table.sort

local Nv = {}
M.Niveles = Nv

local VERSION = 1          -- súbelo si cambia la forma de calcular
local PRESUPUESTO_MS = 3   -- por cuadro
local MINIMO = 8           -- puntos: con menos, la zona no tiene rango propio
local BICHITOS = 8         -- niveles bajo la mediana que ya no cuentan (1.5.0: era 15; tools/niveles.py)
local RANGO_MAX = 25       -- un rango más ancho no es de una zona de caza (un santuario)
local ZONA = 3             -- Enum.UIMapType.Zone

local armando  -- { ids, i, porZona, listo = { fn, ... } }

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
-- La tabla ya calculada (NivelesDatos.lua) | nil
local function tabla()
	local t = M.NIVELES_ZONA
	return type(t) == "table" and next(t) ~= nil and t or nil
end
local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	return (os and os.clock and os.clock() or 0) * 1000
end

local function guardado()
	local d = N.Datos("mundo")
	local g = d.nivelesZona
	return type(g) == "table" and g or nil
end

-- La firma de los datos: si cambia el paquete o la forma de calcular, se rehace.
local function firma()
	local D = AD()
	if not D then return nil end
	local e = D.Esquema and D.Esquema() or 0
	local n = D.Cuantos and D.Cuantos("pnj") or 0
	return format("%d:%s:%s", VERSION, tostring(e), tostring(n))
end

function Nv.Listo()
	if tabla() then return true end
	local g = guardado()
	return g ~= nil and g.firma ~= nil and g.firma == firma() and type(g.z) == "table"
end


-- El nivel en el que la suma de pesos (en orden) llega a la parte q del total.
local function cuantil(lista, total, q)
	local meta, suma = total * q, 0
	for _, e in ipairs(lista) do
		suma = suma + e[2]
		if suma >= meta then return e[1] end
	end
	return lista[#lista][1]
end

local function pesos(lista)
	local t = 0
	for _, e in ipairs(lista) do t = t + e[2] end
	return t
end

-- El rango de una lista de { nivel, peso }: del 10 % al 90 %, sin los bichitos.
function Nv.DeLista(lista)
	if type(lista) ~= "table" or #lista == 0 then return nil end
	sort(lista, function(a, b) return a[1] < b[1] end)
	local total = pesos(lista)
	if total < MINIMO then return nil end
	-- Fuera los bichitos: lo que está más de BICHITOS niveles bajo la mediana.
	local piso = cuantil(lista, total, 0.5) - BICHITOS
	local quedan = {}
	for _, e in ipairs(lista) do
		if e[1] >= piso then quedan[#quedan + 1] = e end
	end
	local resto = pesos(quedan)
	if resto < MINIMO then return nil end
	local lo, hi = floor(cuantil(quedan, resto, 0.1)), ceil(cuantil(quedan, resto, 0.9))
	if lo < 1 then lo = 1 end
	if hi < lo then hi = lo end
	if hi - lo > RANGO_MAX then return nil end
	return lo, hi
end

-- La zona (uiMapType 3) que contiene un mapa: él mismo o un padre.
local zonaDe = {}
local function zonaDeMapa(ui)
	local z = zonaDe[ui]
	if z ~= nil then return z or nil end
	z = false
	local C = rawget(_G, "C_Map")
	local id, vueltas = ui, 0
	while C and C.GetMapInfo and id and vueltas < 6 do
		local ok, info = pcall(C.GetMapInfo, id)
		if not (ok and type(info) == "table") then break end
		local tipo = tonumber(info.mapType)
		if tipo == ZONA then z = id break end
		if tipo and tipo < ZONA then break end -- (un continente: no es de ninguna zona)
		id = tonumber(info.parentMapID)
		vueltas = vueltas + 1
	end
	zonaDe[ui] = z
	return z or nil
end
Nv.ZonaDe = zonaDeMapa

function Nv.Olvidar()
	N.Datos("mundo").nivelesZona = nil
	armando = nil
	for k in pairs(zonaDe) do zonaDe[k] = nil end
end

local function anotar(porZona, D, id)
	local info = D.Info(id)
	if not (info and info.rango == 0 and (info.banderas or 0) == 0 and (info.nivelMax or 0) > 0) then return end
	local nivel = ((info.nivelMin or info.nivelMax) + info.nivelMax) / 2
	for _, p in ipairs(D.Mundo(id)) do
		local ui = D.EnMapa(p.c, p.wx, p.wy)
		local z = ui and zonaDeMapa(ui)
		if z then
			local t = porZona[z]
			if not t then t = {} porZona[z] = t end
			local k = floor(nivel * 2 + 0.5) / 2
			t[k] = (t[k] or 0) + 1
		end
	end
end

local function terminar(b)
	local z = {}
	for zona, cuentas in pairs(b.porZona) do
		local lista = {}
		for nivel, peso in pairs(cuentas) do lista[#lista + 1] = { nivel, peso } end
		local lo, hi = Nv.DeLista(lista)
		if lo then z[zona] = { lo, hi } end
	end
	N.Datos("mundo").nivelesZona = { firma = b.firma, z = z }
	armando = nil
	for _, fn in ipairs(b.listo) do pcall(fn) end
	-- Los nombres de zona del mapa de Alfa se vuelven a escribir con lo nuevo.
	if M.Marcas and M.Marcas.OlvidarEtiquetas then M.Marcas.OlvidarEtiquetas() end
end

local function paso()
	local b = armando
	if not b then return end
	local D = AD()
	if not (D and D.Listo and D.Listo()) then armando = nil return end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.niveles", function() N.Despues(0, paso) end)
		return
	end
	local t0 = reloj()
	while b.i <= #b.ids do
		pcall(anotar, b.porZona, D, b.ids[b.i])
		b.i = b.i + 1
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if b.i > #b.ids then terminar(b) else N.Despues(0, paso) end
end

-- Empieza el cálculo si hace falta y AlfaDatos ya está cargado. -> true si ya estaba
function Nv.Calcular(listo)
	if Nv.Listo() then if listo then listo() end return true end -- (con la tabla, siempre)
	if armando then
		if listo then armando.listo[#armando.listo + 1] = listo end
		return false
	end
	local D = AD()
	if not (D and D.Listo and D.Listo() and D.Cada and D.Info and D.Mundo and D.EnMapa) then return false end
	local ids = {}
	D.Cada("pnj", function(id) ids[#ids + 1] = id end)
	if #ids == 0 then return false end
	armando = { ids = ids, i = 1, porZona = {}, listo = {}, firma = firma() }
	if listo then armando.listo[1] = listo end
	N.Despues(0, paso)
	return false
end

-- Para otros módulos (Recolección, Rutas): AlfaMundo.NivelesZona(zona) -> lo, hi, fuente | nil.
AlfaMundo = type(rawget(_G, "AlfaMundo")) == "table" and AlfaMundo or {}
AlfaMundo.NivelesZona = function(zona) return Nv.De(zona) end

-- 1.5.0: sin la tabla vieja del motor (venía de otro addon). Mientras Alfa no
-- termina su cuenta (o para una zona que las bases no traen, como las de
-- Forever), el rango que dice el propio juego.
local function delJuego(zona)
	local C = rawget(_G, "C_Map")
	if not (C and C.GetMapLevels) then return nil end
	local ok, lo, hi = pcall(C.GetMapLevels, zona)
	lo, hi = ok and tonumber(lo), ok and tonumber(hi)
	if lo and hi and lo > 0 and hi >= lo then return lo, hi end
	return nil
end

function Nv.De(zona)
	zona = tonumber(zona)
	if not zona then return nil end
	local t = tabla()
	if t then
		local v = t[zona]
		if type(v) == "table" then return v[1], v[2], "alfa" end
	elseif Nv.Listo() then
		local v = guardado().z[zona]
		if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) then return v[1], v[2], "alfa" end
	else
		Nv.Calcular()
	end
	local lo, hi = delJuego(zona)
	if lo then return lo, hi, "juego" end
	return nil
end

-- Lo calculado contra lo que dice el juego (para /alfa niveles y las notas).
function Nv.Comparar()
	local out = {}
	local g = tabla() or (Nv.Listo() and guardado().z) or {}
	for zona, v in pairs(g) do
		local lo, hi = delJuego(zona)
		out[#out + 1] = { zona = zona, alfa = { v[1], v[2] }, juego = lo and { lo, hi } or nil }
	end
	sort(out, function(a, b) return a.zona < b.zona end)
	return out
end

-- /alfa niveles: el rango de tu zona y de dónde sale (y, con «todas», cada zona contra el de antes).
local function comando(resto)
	local Ds = M.Descubrir
	if not Nv.Listo() then
		if not Nv.Calcular(function() N.Imprimir(L["Ya calculé los niveles de cada zona. Escribe /alfa niveles otra vez para verlos."]) end) then
			N.Imprimir(L["Estoy calculando los niveles de cada zona con los datos de Alfa; tardo unos segundos. Abre el mapa de Alfa si no avanza."])
			return
		end
	end
	if type(resto) == "string" and resto:lower():find("toda") then
		for _, e in ipairs(Nv.Comparar()) do
			local nombre = M.Geo.Nombre(e.zona) or tostring(e.zona)
			local juego = e.juego and format("%d-%d", e.juego[1], e.juego[2]) or "-"
			N.Imprimir(format(L["%s: %d-%d (el juego dice %s)"], nombre, e.alfa[1], e.alfa[2], juego))
		end
		return
	end
	local zona = Ds and Ds.Zona and Ds.Zona()
	local lo, hi = Nv.De(zona)
	if not (zona and lo) then
		N.Imprimir(L["No sé los niveles de esta zona."])
		return
	end
	N.Imprimir(format(L["%s: niveles %d-%d."], M.Geo.Nombre(zona) or "?", lo, hi))
end
if type(N.Comando) == "function" then N.Comando("niveles", comando, nil, true) end

-- Al cargarse AlfaDatos (por quien sea), fuera de combate y sin prisa.
N.Evento("ADDON_LOADED", function(_, nombre)
	if nombre == "Alfa_Datos" and not Nv.Listo() then N.Despues(5, function() Nv.Calcular() end) end
end)
