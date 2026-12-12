-- Alfa - Recolección: los nodos, los filtros y el historial (toxic3000 / La Jauría, GPL-3.0).
--
-- Los nodos de cada zona se arman la primera vez que hacen falta (al abrir
-- el mapa en esa zona o al pasar cerca en el minimapa): los de la base propia
-- de Alfa (tools/nodos.py, desde VMaNGOS y CMaNGOS), más los que tú descubres
-- al recolectar, guardados en N.Datos("recoleccion").nodos[mapa]. Cada zona
-- queda en una cuadrícula de CELDAS x CELDAS para que el mapa y el minimapa
-- lean solo lo que está a la vista.
--
-- Coordenadas: x, y de 0 a 1 en el mapa de la zona. Para distancias se
-- pasan a yardas del mundo con los bordes del mapa (N.Cliente.MapaAMundo de dos
-- esquinas): wx crece al norte, wy al oeste.
--
-- 1.5.0: una sola base, la de Alfa (fuera la de otro addon), y a pedido (O60):
-- lo chico (qué id es qué, cuántos puntos hay por zona: BaseIndice.lua) carga
-- al entrar; los puntos (Alfa_Recoleccion_Nodos) la primera vez que el mapa, el
-- minimapa, una ruta o «Llévame» los piden, nunca en combate (R.CargarBase).
-- «El mismo nodo»: a menos de MISMO yardas en el mundo (en cada zona, su
-- equivalente en el mapa).

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local floor, abs, max = math.floor, math.abs, math.max
local pairs, ipairs, type, tonumber, pcall = pairs, ipairs, type, tonumber, pcall

local ID = "recoleccion"
local R = { ID = ID, version = 0 }
M.R = R

local CELDAS = 32         -- celdas por lado de la cuadrícula de cada zona
local MISMO = 22          -- yardas: lo que recolectas a menos de esto es ese nodo
local MISMO_PESCA = 42    -- al pescar estás lejos del banco
local RANGO_SIN_MAPA = 0.0062 -- lo mismo, en el mapa, si el juego aún no da sus bordes
local MAX_SESIONES = 12
R.MISMO, R.MISMO_PESCA = MISMO, MISMO_PESCA

---------------------------------------------------------------------------
-- La base a pedido (O60)
---------------------------------------------------------------------------
R.PAQUETE = "Alfa_Recoleccion_Nodos"
local base           -- [id][uiMapID] = "x,y,..." una vez cargada
local cargando = false

local function enCombate()
	return (InCombatLockdown and InCombatLockdown()) and true or false
end

-- El paquete la entrega aquí (BaseAlfa.lua del paquete a pedido).
AlfaRecoleccion = type(rawget(_G, "AlfaRecoleccion")) == "table" and rawget(_G, "AlfaRecoleccion") or {}
AlfaRecoleccion._PonerBase = function(t)
	if type(t) ~= "table" then return end
	base = t
end

-- 1.7.2: quien la va a necesitar en el fondo la pide antes, en su propio pedazo (es un paquete: no se parte).
AlfaRecoleccion.CargarBase = function() return R.CargarBase(true) ~= nil end

function R.BaseCargada() return base ~= nil end
function R.SoltarBase() base = nil R.motivoBase = nil if R.OlvidarIndices then R.OlvidarIndices() end end -- (el banco)

-- -> la base | nil. Sin cargar: la carga si se puede (fuera de combate); en
-- combate, al terminar la pelea. Cuando llega, los índices se rehacen.
-- (al entrar, nada pesado: lo que pida los puntos en los primeros segundos —el
-- minimapa— espera ESPERA_ENTRADA s; lo que pide el jugador con un clic, no)
local ESPERA_ENTRADA = 6
local puede, pendiente = false, false
function R.CargarBase(ya)
	if base then return base end
	if cargando then return nil end
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("recoleccion.base", function() R.CargarBase(true) end) end
		return nil
	end
	-- (sin el paquete —apagado o sin instalar— no se insiste a cada cuadro)
	if R.motivoBase and not ya then return nil end
	-- 1.5.0 (carga contra la 1.4.6): lo que no pide nadie a propósito (el minimapa al entrar)
	-- solo carga la base si recolectas: con tus habilidades ya leídas y alguna de hierbas,
	-- minería o pesca a la vista. El mapa, la página, una ruta o «Llévame» la piden con `ya`.
	if not ya and not R.QuiereBase() then return nil end
	if not (ya or puede) then
		if not pendiente and N.Despues then
			pendiente = true
			N.Despues(ESPERA_ENTRADA, function() puede = true R.CargarBase(true) end)
		end
		return nil
	end
	local C = rawget(_G, "C_AddOns")
	local cargar = (type(C) == "table" and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(cargar) ~= "function" then return nil end
	cargando = true
	local ok, si, motivo = pcall(cargar, R.PAQUETE)
	cargando = false
	R.motivoBase = (not ok and "error") or (not si and (motivo or "MISSING")) or nil
	if base then
		R.OlvidarIndices()
		R.Avisar("nodos")
	end
	return base
end

-- Lo que trae la base de un objeto en una zona (texto «x,y,...» o nil). Con
-- `cargar`, la pide si hace falta.
function R.BaseEn(oid, mapID, cargar)
	local b = base or (cargar and R.CargarBase(true)) or nil
	local porMapa = b and b[oid]
	return porMapa and porMapa[mapID] or nil
end

---------------------------------------------------------------------------
-- Avisos internos: el mapa, el minimapa, la ruta y la página escuchan.
--   que: "nodos" | "filtros" | "historial" | "ruta"
---------------------------------------------------------------------------
local oyentes = {}
function R.AlCambiar(fn) oyentes[#oyentes + 1] = fn end
function R.Avisar(que, ...)
	R.version = R.version + 1
	for i = 1, #oyentes do N.LlamarProtegido(oyentes[i], que, ...) end
end

local function secreto(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
R.Secreto = secreto

---------------------------------------------------------------------------
-- Nombres e íconos
---------------------------------------------------------------------------
function R.Nombre(g)
	local gr = M.GRUPOS[g]
	if not gr then return "?" end
	-- (lo aprendido trae el nombre que le da el juego; lo del catálogo, por el diccionario)
	if gr.aprendido then return gr.es end
	return L[gr.es] or gr.es
end

local NOMBRE_TIPO = {
	mineria = L["Minería"], hierbas = L["Hierbas"], pesca = L["Bancos de peces"], tesoros = L["Tesoros"],
}
function R.NombreTipo(tipo) return NOMBRE_TIPO[tipo] or tipo end

-- El nombre de la profesión como lo escribe el juego ("Minería"), o el nuestro.
local OFICIO = { [186] = L["Minería"], [182] = L["Herboristería"], [356] = L["Pesca"] }
function R.NombreOficio(tipo)
	local t = M.TIPO[tipo]
	if not (t and t.oficio) then return nil end
	local nombre = N.Cliente.NombreOficio(t.oficio)
	return nombre or OFICIO[t.oficio]
end

local GLIFO_TESORO = "Interface\\AddOns\\Alfa\\Media\\Map\\icon-treasure"
local ICONO_DEFECTO = "Interface\\Icons\\INV_Misc_QuestionMark"
local iconos, glifos = {}, {}

-- Ícono del recurso: el del objeto que da (un número de archivo), el del
-- hechizo de su profesión, o el cofre de Alfa para los tesoros (un glifo
-- blanco que se tiñe). -> textura, esGlifo
function R.Icono(g)
	local hecho = iconos[g]
	if hecho then return hecho, glifos[g] end
	local gr = M.GRUPOS[g]
	if not gr then return ICONO_DEFECTO, false end
	local tex = gr.item and N.Cliente.IconoObjeto(gr.item)
	if tex then
		iconos[g] = tex
		return tex, false
	end
	if gr.tipo == "tesoros" then
		iconos[g], glifos[g] = GLIFO_TESORO, true
		return GLIFO_TESORO, true
	end
	local t = M.TIPO[gr.tipo]
	tex = t and t.hechizo and N.Cliente.IconoHechizo(t.hechizo)
	return tex or ICONO_DEFECTO, false
end

-- El ícono de un tipo (capas, chips de la página).
function R.IconoTipo(tipo)
	if tipo == "tesoros" then return GLIFO_TESORO, true end
	local t = M.TIPO[tipo]
	local tex = t and t.hechizo and N.Cliente.IconoHechizo(t.hechizo)
	return tex or ICONO_DEFECTO, false
end

---------------------------------------------------------------------------
-- Bordes de un mapa en yardas del mundo (una vez por mapa).
---------------------------------------------------------------------------
local limites = {}
function R.Limites(mapID)
	if not mapID then return nil end
	local b = limites[mapID]
	if b ~= nil then return b or nil end
	local Cl = N.Cliente
	local c1, top, left = Cl.MapaAMundo(mapID, 0, 0)
	local c2, bottom, right = Cl.MapaAMundo(mapID, 100, 100)
	if c1 and c1 == c2 and top ~= bottom and left ~= right then
		b = { c = c1, top = top, left = left, bottom = bottom, right = right,
			ancho = abs(right - left), alto = abs(bottom - top) }
		limites[mapID] = b
		return b
	end
	-- Antes de entrar al mundo el juego puede no responder: se vuelve a intentar.
	if N.Conectado and N.Conectado() then limites[mapID] = false end
	return nil
end

-- Un punto (0..1) del mapa en yardas del mundo: c, wx, wy.
function R.AlMundo(b, x, y)
	return b.c, b.top + (b.bottom - b.top) * y, b.left + (b.right - b.left) * x
end

---------------------------------------------------------------------------
-- Datos guardados. Se piden siempre a N.Datos; si la tabla cambió (el
-- juego la devolvió vacía y se creó otra), los índices se rehacen.
---------------------------------------------------------------------------
local mapas = {}        -- mapID -> índice de la zona
local conocidos         -- lista de mapas con nodos (base o descubiertos)
local enConocidos = {}
local refDatos

local function datos()
	local D = N.Datos(ID)
	if D ~= refDatos then
		refDatos = D
		for k in pairs(mapas) do mapas[k] = nil end
		conocidos = nil
	end
	if type(D.nodos) ~= "table" then D.nodos = {} end
	return D
end
R.Datos = datos

-- Los índices se rehacen (llegó la base, cambió lo que se suma de otras fuentes).
function R.OlvidarIndices(mapID)
	if mapID then mapas[mapID] = nil return end
	for k in pairs(mapas) do mapas[k] = nil end
	conocidos = nil
end

local function personaje()
	local P = N.DatosPersonaje(ID)
	if type(P.zonas) ~= "table" then P.zonas = {} end
	if type(P.objetos) ~= "table" then P.objetos = {} end
	if type(P.sesiones) ~= "table" then P.sesiones = {} end
	return P
end
R.Personaje = personaje

function R.MapasConocidos()
	datos()
	if conocidos then return conocidos end
	conocidos = {}
	for k in pairs(enConocidos) do enConocidos[k] = nil end
	local function poner(m)
		if type(m) == "number" and not enConocidos[m] then
			enConocidos[m] = true
			conocidos[#conocidos + 1] = m
		end
	end
	-- (del índice chico: no hace falta cargar los puntos para saber dónde hay)
	for _, porMapa in pairs(M.ZONAS_ALFA or {}) do
		for mapID in pairs(porMapa) do poner(mapID) end
	end
	for mapID in pairs(R.extras) do poner(mapID) end
	for mapID in pairs(refDatos.nodos) do poner(mapID) end
	table.sort(conocidos)
	return conocidos
end

function R.EsConocido(mapID)
	R.MapasConocidos()
	return enConocidos[mapID] == true
end

---------------------------------------------------------------------------
-- Índice de una zona
--   idx.n, idx.x[i], idx.y[i], idx.g[i] (grupo), idx.base[i] (viene de la
--   base), idx.d[i] (lo que guardaste de ese nodo, o false), idx.celdas[k]
---------------------------------------------------------------------------
local function celdaDe(v)
	local c = floor(v * CELDAS)
	if c < 0 then return 0 elseif c >= CELDAS then return CELDAS - 1 end
	return c
end
R.CELDAS = CELDAS
R.CeldaDe = celdaDe

local function agregar(idx, x, y, g, rec, base)
	local i = idx.n + 1
	idx.n = i
	idx.x[i], idx.y[i], idx.g[i], idx.d[i], idx.base[i] = x, y, g, rec or false, base and true or false
	local k = celdaDe(x) * CELDAS + celdaDe(y)
	local lista = idx.celdas[k]
	if not lista then
		lista = {}
		idx.celdas[k] = lista
	end
	lista[#lista + 1] = i
	return i
end

-- El nodo del grupo g más cerca de (x, y) dentro de r, o nil.
local function cercano(idx, x, y, g, r)
	local cx, cy = celdaDe(x), celdaDe(y)
	local mejor, mejorD = nil, r * r
	for dx = -1, 1 do
		local gx = cx + dx
		if gx >= 0 and gx < CELDAS then
			for dy = -1, 1 do
				local gy = cy + dy
				local lista = gy >= 0 and gy < CELDAS and idx.celdas[gx * CELDAS + gy]
				if lista then
					for k = 1, #lista do
						local i = lista[k]
						if idx.g[i] == g then
							local ex, ey = idx.x[i] - x, idx.y[i] - y
							local d = ex * ex + ey * ey
							if d <= mejorD then mejor, mejorD = i, d end
						end
					end
				end
			end
		end
	end
	return mejor
end

-- Cada zona de cada objeto es un texto "x,y,x,y,..." que se lee aquí la
-- primera vez que esa zona hace falta: no ocupa memoria lo que no visitas.
local function puntosDe(v)
	if type(v) ~= "string" then return v end
	local t, n = {}, 0
	for num in v:gmatch("[^,]+") do
		n = n + 1
		t[n] = tonumber(num)
	end
	return t
end
R.PuntosDe = puntosDe

-- Las zonas de un objeto en la base -> { [mapID] = true } (del índice chico).
function R.ZonasDe(oid)
	local out = {}
	for mapID in pairs(M.ZONAS_ALFA and M.ZONAS_ALFA[oid] or {}) do out[mapID] = true end
	return out
end

-- Para quien lee base[oid][mapa] (AlfaRecoleccion.Datos: las guías de oficio):
-- la base de solo lectura; la carga la primera vez (fuera de combate).
local vistaBase = setmetatable({}, { __index = function(_, oid)
	if not (M.ZONAS_ALFA and M.ZONAS_ALFA[oid]) then return nil end
	return setmetatable({}, { __index = function(_, mapID) return R.BaseEn(oid, mapID, true) end })
end })
R.VistaBase = vistaBase

local function grupoDe(rec)
	if type(rec) ~= "table" then return nil end
	return (rec.k and M.porClave[rec.k]) or (rec.o and M.porObjeto[rec.o]) or nil
end

-- «El mismo nodo» en el mapa de una zona: MISMO yardas (o MISMO_PESCA) en sus unidades.
local radios = {}
local function rango(g, mapID)
	local gr = M.GRUPOS[g]
	local yd = gr and gr.tipo == "pesca" and MISMO_PESCA or MISMO
	local por = radios[mapID]
	if por == nil then
		local b = R.Limites(mapID)
		por = b and (b.ancho + b.alto) / 2 or false
		if b then radios[mapID] = por end
	end
	if not por or por <= 0 then return yd == MISMO and RANGO_SIN_MAPA or RANGO_SIN_MAPA * MISMO_PESCA / MISMO end
	return yd / por
end
R.Rango = rango
-- (el banco: otro mundo de prueba)
function R.OlvidarLimites()
	for k in pairs(limites) do limites[k] = nil end
	for k in pairs(radios) do radios[k] = nil end
end

-- 1.5.0 (R55): puntos de otra fuente para una zona sin puntos de la base
-- (Llevar.lua: los objetos del mundo de AlfaDatos). R.extras[mapID][g] = { x, y, ... }
R.extras = {}
function R.AgregarExtra(mapID, g, puntos)
	if not (mapID and M.GRUPOS[g] and type(puntos) == "table" and #puntos >= 2) then return end
	local e = R.extras[mapID]
	if not e then e = {} R.extras[mapID] = e end
	e[g] = puntos
	mapas[mapID] = nil
	conocidos = nil
end

function R.Indice(mapID)
	local D = datos()
	local idx = mapas[mapID]
	-- (armado sin la base: se rehace en cuanto llega)
	if idx and not (idx.sinBase and base) then return idx end
	local b = base or R.CargarBase()
	idx = { mapa = mapID, n = 0, x = {}, y = {}, g = {}, d = {}, base = {}, celdas = {}, sinBase = not b or nil }
	-- O61: la base no trae repetidos (tools/nodos.py los junta al armarla): cada
	-- punto entra sin buscar vecinos. Solo los ids de ESTA zona (el índice chico).
	if b then
		for oid, zonas in pairs(M.ZONAS_ALFA or {}) do
			if zonas[mapID] then
				local g = M.porObjeto[oid]
				local puntos = g and b[oid] and puntosDe(b[oid][mapID])
				if puntos then
					for i = 1, #puntos - 1, 2 do agregar(idx, puntos[i], puntos[i + 1], g, nil, true) end
				end
			end
		end
	end
	for g, puntos in pairs(R.extras[mapID] or {}) do
		for i = 1, #puntos - 1, 2 do
			local x, y = puntos[i], puntos[i + 1]
			if not cercano(idx, x, y, g, rango(g, mapID)) then
				local j = agregar(idx, x, y, g, nil, true)
				idx.extra = idx.extra or {}
				idx.extra[j] = true
			end
		end
	end
	local propios = D.nodos[mapID]
	if type(propios) == "table" then
		for _, rec in ipairs(propios) do
			local g = grupoDe(rec) -- nil si lo guardado no es una tabla: se salta
			local x, y = g and tonumber(rec.x), g and tonumber(rec.y)
			if g and x and y then
				local j = cercano(idx, x, y, g, rango(g, mapID))
				if j and not idx.d[j] then idx.d[j] = rec else agregar(idx, x, y, g, rec, false) end
			end
		end
	end
	mapas[mapID] = idx
	return idx
end

-- 1.5.7 (H5, memoria): suelta los índices de las zonas (se rearman al pedirlos, de
-- la base de texto: unos ms por zona). quedarse(mapID) -> true para guardar ese.
-- -> cuántos soltó
function R.SoltarIndices(quedarse)
	local n = 0
	for k in pairs(mapas) do
		if not (quedarse and quedarse(k)) then
			mapas[k] = nil
			n = n + 1
		end
	end
	return n
end
function R.IndicesArmados()
	local n = 0
	for _ in pairs(mapas) do n = n + 1 end
	return n
end

-- El índice de una zona solo si tiene nodos (no arma índices vacíos de
-- ciudades, cuevas o continentes).
function R.IndiceSiHay(mapID)
	if not (mapID and R.EsConocido(mapID)) then return nil end
	return R.Indice(mapID)
end

local function redondear(v) return floor(v * 10000 + 0.5) / 10000 end

-- Un nodo recolectado en (x, y) del mapa: lo une al nodo que ya estaba ahí
-- o crea uno. cuenta: cuántas veces sumar.
-- -> índice del nodo en la zona, lo guardado
local function anotarNodo(g, mapID, x, y, objectID, cuenta, cuando)
	local D = datos()
	local idx = R.Indice(mapID)
	local j = cercano(idx, x, y, g, rango(g, mapID))
	local rec = j and idx.d[j] or nil
	if not rec then
		local lista = D.nodos[mapID]
		if type(lista) ~= "table" then
			lista = {}
			D.nodos[mapID] = lista
		end
		rec = { x = redondear(x), y = redondear(y), k = M.GRUPOS[g].clave, o = objectID, n = 0 }
		lista[#lista + 1] = rec
		if j then idx.d[j] = rec else j = agregar(idx, x, y, g, rec, false) end
		if not enConocidos[mapID] then conocidos = nil end
	end
	rec.n = (tonumber(rec.n) or 0) + (cuenta or 1)
	local antes = tonumber(rec.t)
	-- 1.4.3 (plan 7): el mismo nodo recolectado otra vez dice cuánto tardó en volver.
	-- 1.4.4: un banco de peces se pesca varias veces seguidas sin irse: no
	-- dice cuánto tarda en volver.
	if cuando and antes and M.GRUPOS[g].tipo ~= "pesca" then R.AnotarReaparicion(rec.k, cuando - antes) end
	if cuando and (not antes or cuando > antes) then rec.t = cuando end
	return j, rec
end

---------------------------------------------------------------------------
-- 1.4.3 (plan 7): cuánto tarda en volver cada tipo de nodo, medido por ti.
-- Recolectar dos veces el mismo nodo dice que ya había vuelto: el hueco más
-- corto que viste es lo más cerca del tiempo real. Solo cuentan huecos de
-- 4 minutos a 3 horas (lo demás es el mismo nodo vivo u otro día). Con REAPARICION_MIN huecos
-- vistos, ese tiempo reemplaza los 8 minutos fijos (Pines.lua, Ruta.lua).
--   N.Datos("recoleccion").reaparicion[clave] = { n, min, suma }
---------------------------------------------------------------------------
R.REAPARICION_MIN = 3
-- 1.4.4: el piso sube de 1 a 4 minutos. Dos recolecciones seguidas del mismo
-- nodo vivo (hierbas juntas, una veta que das dos veces, la que sigues tras
-- pelear) no son «volvió»: con 60 s de piso daban reapariciones de 1 minuto.
R.HUECO_MIN, R.HUECO_MAX = 240, 3 * 3600

-- Lo medido con el piso viejo (un mínimo por debajo del de hoy) no sirve.
local function medidaVieja(e)
	return type(e) == "table" and tonumber(e.min) ~= nil and tonumber(e.min) < R.HUECO_MIN
end

function R.AnotarReaparicion(clave, hueco)
	hueco = tonumber(hueco)
	if type(clave) ~= "string" or not hueco or hueco < R.HUECO_MIN or hueco > R.HUECO_MAX then return end
	local D = N.Datos(ID)
	if type(D.reaparicion) ~= "table" then D.reaparicion = {} end
	local e = D.reaparicion[clave]
	if type(e) ~= "table" or medidaVieja(e) then
		e = { n = 0, suma = 0 }
		D.reaparicion[clave] = e
	end
	e.n = (tonumber(e.n) or 0) + 1
	e.suma = (tonumber(e.suma) or 0) + hueco
	e.min = math.min(tonumber(e.min) or hueco, hueco)
end

-- -> segundos que tarda en volver (medido por ti) | defecto, medido (bool), veces
function R.Reaparece(clave, defecto)
	local D = N.Datos(ID)
	local e = type(D.reaparicion) == "table" and type(clave) == "string" and D.reaparicion[clave] or nil
	local n = type(e) == "table" and not medidaVieja(e) and tonumber(e.n) or 0
	if n >= R.REAPARICION_MIN and tonumber(e.min) then return math.max(R.HUECO_MIN, tonumber(e.min)), true, n end
	return defecto, false, n
end

---------------------------------------------------------------------------
-- 1.5.0 (R56): los lugares que salen vacíos. Una parada de ruta a la que
-- llegaste y no había nada se recuerda (por celda de VACIO_CELDA yardas del
-- mundo); cada vez pesa menos al armar la siguiente ruta (R.PesoVacio: 1 / (1 + n),
-- y lo viejo se olvida a la mitad cada VACIO_MEDIA s); recolectar ahí le quita una.
--   N.Datos("recoleccion").vacios[mapa]["x:y"] = { n, t }
---------------------------------------------------------------------------
local VACIO_CELDA, VACIO_MEDIA, VACIO_TOPE = 20, 2 * 86400, 1500
R.VACIO_CELDA, R.VACIO_MEDIA = VACIO_CELDA, VACIO_MEDIA
local function celdaVacia(wx, wy)
	return floor(wx / VACIO_CELDA) .. ":" .. floor(wy / VACIO_CELDA)
end
local function vacios(mapID, crear)
	local D = N.Datos(ID)
	if type(D.vacios) ~= "table" then
		if not crear then return nil end
		D.vacios = {}
	end
	local t = D.vacios[mapID]
	if type(t) ~= "table" and crear then t = {} D.vacios[mapID] = t end
	return type(t) == "table" and t or nil
end
local function vigente(e, ahora)
	local n, t = tonumber(e.n) or 0, tonumber(e.t) or ahora
	if n <= 0 then return 0 end
	return n * 0.5 ^ (math.max(0, ahora - t) / VACIO_MEDIA)
end

function R.AnotarVacio(mapID, wx, wy)
	if not (mapID and wx and wy) then return end
	local t = vacios(mapID, true)
	local k = celdaVacia(wx, wy)
	local ahora = time()
	local e = t[k]
	local n = e and vigente(e, ahora) or 0
	t[k] = { n = floor((n + 1) * 10 + 0.5) / 10, t = ahora }
	-- (un tope: lo más viejo se va)
	local cuantos, viejo, kv = 0, math.huge, nil
	for k2, e2 in pairs(t) do
		cuantos = cuantos + 1
		local te = type(e2) == "table" and tonumber(e2.t) or 0
		if te < viejo then viejo, kv = te, k2 end
	end
	if cuantos > VACIO_TOPE and kv then t[kv] = nil end
end

function R.AnotarLleno(mapID, wx, wy)
	local t = mapID and wx and wy and vacios(mapID, false)
	local k = t and celdaVacia(wx, wy)
	local e = k and t[k]
	if type(e) ~= "table" then return end
	local n = vigente(e, time()) - 1
	if n <= 0.05 then t[k] = nil else t[k] = { n = floor(n * 10 + 0.5) / 10, t = time() } end
end

-- -> de 0 a 1: cuánto vale ese lugar al armar una ruta.
function R.PesoVacio(mapID, wx, wy)
	local t = mapID and wx and wy and vacios(mapID, false)
	local e = t and t[celdaVacia(wx, wy)]
	if type(e) ~= "table" then return 1 end
	return 1 / (1 + vigente(e, time()))
end

function R.Registrar(g, mapID, x, y, objectID)
	if not (M.GRUPOS[g] and mapID and x and y) then return nil end
	local j, rec = anotarNodo(g, mapID, x, y, objectID, 1, time())
	R.Avisar("nodos", mapID)
	return j, rec
end

function R.BorrarDescubiertos()
	local D = datos()
	D.nodos = {}
	for k in pairs(mapas) do mapas[k] = nil end
	conocidos = nil
	R.Avisar("nodos")
end

-- Cuántos puntos trae la base y cuántos descubriste: base, propios, zonas.
function R.Conteos()
	local D = datos()
	local enBase, propios = R.cuentaBase, 0
	if not enBase then
		-- (del índice chico: sin cargar los puntos)
		enBase = 0
		for _, porMapa in pairs(M.ZONAS_ALFA or {}) do
			for _, n in pairs(porMapa) do enBase = enBase + (tonumber(n) or 0) end
		end
		R.cuentaBase = enBase
	end
	for _, lista in pairs(D.nodos) do
		if type(lista) == "table" then propios = propios + #lista end
	end
	return enBase, propios, #R.MapasConocidos()
end

---------------------------------------------------------------------------
-- Habilidades y filtros
---------------------------------------------------------------------------
local habilidades = {}   -- tipo -> rango efectivo (con bonos) | nil sin la profesión
local listas = false     -- el juego ya dio las habilidades
local visibles = {}      -- grupo -> se muestra (en los mapas)
local visiblesMini = {}  -- 1.5.6 (B1): grupo -> se muestra en el minimapa (el modo limpio no cuenta)
local puede = {}         -- grupo -> tu habilidad alcanza
local usarBase = true

local function leerHabilidad(oficio)
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, oficio)
		if ok and type(info) == "table" and not secreto(info.rank) then
			local rank, maxRank = tonumber(info.rank) or 0, tonumber(info.maxRank) or 0
			if rank > 0 or maxRank > 0 then return rank + (tonumber(info.modifier) or 0) end
			return nil
		end
	end
	local rango = N.Cliente.RangoOficio(oficio)
	return rango
end

function R.LeerHabilidades()
	local S = C_SkillInfo
	local hay = true
	if S and S.GetNumSkillLines then
		local ok, n = pcall(S.GetNumSkillLines)
		hay = ok and type(n) == "number" and n > 0
	end
	listas = hay
	for _, tipo in ipairs(M.TIPOS) do
		local t = M.TIPO[tipo]
		habilidades[tipo] = t.oficio and hay and leerHabilidad(t.oficio) or nil
	end
	R.RevisarSueno()
end

-- 1.4.3 (plan 19): sin Minería, Herboristería ni Pesca, lo de los nodos de
-- oficio no tiene nada que hacer. Recolección duerme del todo (el minimapa no
-- vigila ni dibuja y la detección no escucha lanzamientos ni botín:
-- Minimapa.lua, Deteccion.lua, R.AlCambiar «sueno») solo si además no hay a la
-- vista nada que no pida oficio (los tesoros): esos siguen igual para todos.
-- El mapa del mundo sigue mostrando lo que pidas al abrirlo. Al aprender un
-- oficio o encender los tesoros, despierta.
R.dormido = false
function R.Dormido() return R.dormido end
-- ¿Hay a la vista un tipo que no pide oficio (los tesoros)? (1.5.6: lo que
-- elegiste, como el minimapa: el modo limpio del mapa no lo duerme)
function R.SinOficioActivo()
	for _, tipo in ipairs(M.TIPOS) do
		if not M.TIPO[tipo].oficio and R.TipoActivo(tipo, "minimapa") then return true end
	end
	return false
end
function R.RevisarSueno()
	local d = false
	if listas then
		d = not R.SinOficioActivo()
		for _, tipo in ipairs(M.TIPOS) do
			if M.TIPO[tipo].oficio and habilidades[tipo] then d = false end
		end
	end
	if d ~= R.dormido then
		R.dormido = d
		R.Avisar("sueno")
	end
end

function R.Habilidad(tipo) return habilidades[tipo] end
-- 1.5.2 (Desuello.lua): la habilidad de cualquier oficio (393 Desuello), con bonos. nil sin él.
function R.LeerOficio(oficio) return leerHabilidad(oficio) end
function R.HabilidadesListas() return listas end

-- ¿El tipo se muestra? Con Alfa_Mundo manda su capa; si no, el ajuste propio.
-- 1.5.6 (B1): donde = "minimapa": lo que elegiste, sin el modo limpio (que es
-- de los mapas: antes «Limpiar mapa» dejaba el minimapa sin nodos).
function R.TipoActivo(tipo, donde)
	if R.mundo and R.capas and R.capas[tipo] and type(AlfaMundo) == "table" and type(AlfaMundo.CapaActiva) == "function" then
		local ok, v = pcall(AlfaMundo.CapaActiva, "recoleccion." .. tipo, donde)
		if ok and v ~= nil then return v and true or false end
	end
	return N.Get(ID, tipo) ~= false
end
-- Lo que elegiste para un tipo (el interruptor de la página): el del minimapa.
function R.TipoElegido(tipo) return R.TipoActivo(tipo, "minimapa") end

-- Avisa "filtros", cambio: cambio = false si nada de lo que se ve cambió (1.5.6, R5:
-- subir la habilidad de un oficio relee los filtros a cada rato; el mapa de Alfa solo
-- rehace sus puntos si algo cambió de verdad).
function R.Refiltrar()
	local soloOficio = N.Get(ID, "soloProfesiones") ~= false
	local soloHabilidad = N.Get(ID, "soloHabilidad") == true
	local base0 = usarBase
	usarBase = N.Get(ID, "base") ~= false
	local cambio = base0 ~= usarBase
	local activo, activoMini = {}, {}
	for _, tipo in ipairs(M.TIPOS) do
		activo[tipo] = R.TipoActivo(tipo)
		activoMini[tipo] = R.TipoActivo(tipo, "minimapa")
	end
	for g, gr in ipairs(M.GRUPOS) do
		local tipo = gr.tipo
		local rank = habilidades[tipo]
		local oficio = M.TIPO[tipo].oficio
		local pu = (not gr.niveles) or (rank ~= nil and rank >= gr.niveles[1])
		-- Sin las habilidades del juego todavía, no se esconde nada por profesión.
		local sirve = not (soloOficio and oficio and listas and rank == nil)
			and not (soloHabilidad and listas and not pu)
		local v, vm = activo[tipo] and sirve or false, activoMini[tipo] and sirve or false
		if puede[g] ~= pu or visibles[g] ~= v or visiblesMini[g] ~= vm then cambio = true end
		puede[g], visibles[g], visiblesMini[g] = pu, v, vm
	end
	R.Avisar("filtros", cambio)
	R.RevisarSueno() -- 1.4.3: encender o apagar los tesoros cambia si duerme
end

-- mini (1.5.6): en el minimapa.
function R.GrupoVisible(g, mini) return (mini and visiblesMini or visibles)[g] == true end

-- 1.5.0: ¿recolectas algo que se ve? (tus habilidades ya leídas y un grupo de un oficio que tienes)
function R.QuiereBase()
	if not listas then return false end
	for g, gr in ipairs(M.GRUPOS) do
		local t = M.TIPO[gr.tipo]
		if (visibles[g] or visiblesMini[g]) and t and t.oficio and habilidades[gr.tipo] ~= nil then return true end
	end
	return false
end

-- ¿Se ve algún tipo? Sin ninguno, el minimapa y el mapa no trabajan (1.1.8).
-- mini (1.5.6): en el minimapa.
function R.AlgunoVisible(mini)
	for _, v in pairs(mini and visiblesMini or visibles) do if v then return true end end
	return false
end
function R.Puede(g) return puede[g] ~= false end

-- ¿Se pinta el nodo i de la zona? mini (1.5.6): en el minimapa.
function R.Muestra(idx, i, mini)
	if not (mini and visiblesMini or visibles)[idx.g[i]] then return false end
	return usarBase or not idx.base[i] or idx.d[i] ~= false
end

-- Para una ruta: el tipo elegido aunque su capa esté apagada, sin lo que tu
-- habilidad todavía no alcanza (si tienes la profesión; sin ella se planea
-- con todo) y respetando la base.
function R.ParaRuta(idx, i)
	local g = idx.g[i]
	if listas and not puede[g] and habilidades[M.GRUPOS[g].tipo] ~= nil then return false end
	return usarBase or not idx.base[i] or idx.d[i] ~= false
end

-- Color del nivel necesario con tu habilidad (rojo, naranja, amarillo,
-- verde, gris), como el juego.
function R.ColorNivel(g)
	local gr = M.GRUPOS[g]
	local lv = gr and gr.niveles
	if not lv then return 0.75, 0.75, 0.75 end
	local rank = habilidades[gr.tipo]
	if not rank or rank < lv[1] then return 1, 0.25, 0.2 end
	if lv[4] and rank >= lv[4] then return 0.62, 0.62, 0.62 end
	if lv[3] and rank >= lv[3] then return 0.25, 1, 0.25 end
	if lv[2] and rank >= lv[2] then return 1, 1, 0 end
	if lv[2] then return 1, 0.5, 0.25 end
	return 1, 1, 1
end

---------------------------------------------------------------------------
-- Cerca del jugador (el minimapa): los nodos visibles a menos de `radio`
-- yardas de (c, px, py), en todas las zonas del continente que alcanzan.
-- Llena out.idx[k], out.i[k], out.wx[k], out.wy[k]; out.n = cuántos.
---------------------------------------------------------------------------
function R.Cercanos(c, px, py, radio, out)
	local n = 0
	local r2 = radio * radio
	for _, mapID in ipairs(R.MapasConocidos()) do
		local b = R.Limites(mapID)
		if b and b.c == c then
			local ux = (py - b.left) / (b.right - b.left)
			local uy = (px - b.top) / (b.bottom - b.top)
			local rx, ry = radio / b.ancho, radio / b.alto
			if ux + rx >= 0 and ux - rx <= 1 and uy + ry >= 0 and uy - ry <= 1 then
				local idx = R.Indice(mapID)
				local kx, ky = b.right - b.left, b.bottom - b.top
				for gx = celdaDe(ux - rx), celdaDe(ux + rx) do
					for gy = celdaDe(uy - ry), celdaDe(uy + ry) do
						local lista = idx.celdas[gx * CELDAS + gy]
						if lista then
							for k = 1, #lista do
								local i = lista[k]
								if R.Muestra(idx, i, true) then
									local wx, wy = b.top + ky * idx.y[i], b.left + kx * idx.x[i]
									local dn, dw = wx - px, wy - py
									if dn * dn + dw * dw <= r2 then
										n = n + 1
										out.idx[n], out.i[n], out.wx[n], out.wy[n] = idx, i, wx, wy
									end
								end
							end
						end
					end
				end
			end
		end
	end
	for k = n + 1, (out.n or 0) do out.idx[k] = nil end
	out.n = n
	return n
end

---------------------------------------------------------------------------
-- Dónde está el jugador, en el mapa de su zona (no el de una cueva o un
-- pueblo): mapID, x, y (0..1), c, wx, wy. nil si el juego no lo dice.
---------------------------------------------------------------------------
function R.PosicionJugador()
	local C = N.Cliente
	local map, x, y = (N.MiPosicion or C.PosicionEnMapa)() -- (1.5.6, R8: una vez por cuadro)
	if not (type(map) == "number" and type(x) == "number" and type(y) == "number") then return nil end
	local c, wx, wy = C.MapaAMundo(map, x, y)
	local zona = C.ZonaUnidad("player")
	if zona and zona ~= map and c then
		local zx, zy = C.MundoAMapa(c, wx, wy, zona)
		if zx and zy and zx >= 0 and zx <= 100 and zy >= 0 and zy <= 100 then map, x, y = zona, zx, zy end
	end
	return map, x / 100, y / 100, c, wx, wy
end

function R.EnInstancia()
	return N.Cliente.EnInstancia() and true or false
end

---------------------------------------------------------------------------
-- Historial, por personaje: total, por zona, objetos y sesiones.
--   P.zonas[mapa] = { total, tipos = { [tipo] = n }, recursos = { [clave] = n } }
--   P.objetos[itemID] = cantidad
--   P.sesiones = { { inicio, fin, total, tipos, recursos, objetos, zonas }, ... }
-- Una sesión sigue tras un /reload (menos de 15 minutos desde su final).
---------------------------------------------------------------------------
local sesion
R.HUECO_MAX = 5 * 60   -- 1.4.5: entre dos nodos, más que esto no cuenta como recolectar

local function nuevaSesion(ahora)
	return { inicio = ahora, fin = ahora, total = 0, tipos = {}, recursos = {}, objetos = {}, zonas = {} }
end

function R.Sesion()
	local P = personaje()
	local lista = P.sesiones
	if sesion and lista[#lista] == sesion then return sesion end
	local ahora = time()
	local ultima = lista[#lista]
	if type(ultima) == "table" and type(ultima.fin) == "number" and ahora - ultima.fin < 15 * 60 then
		sesion = ultima
	elseif type(ultima) == "table" and (tonumber(ultima.total) or 0) == 0 then
		sesion = nuevaSesion(ahora)
		lista[#lista] = sesion
	else
		sesion = nuevaSesion(ahora)
		lista[#lista + 1] = sesion
		while #lista > MAX_SESIONES do table.remove(lista, 1) end
	end
	for _, campo in ipairs({ "tipos", "recursos", "objetos", "zonas" }) do
		if type(sesion[campo]) ~= "table" then sesion[campo] = {} end
	end
	sesion.total = tonumber(sesion.total) or 0
	return sesion
end

local function sumar(t, k, n) t[k] = (tonumber(t[k]) or 0) + (n or 1) end

function R.Anotar(g, mapID)
	local gr = M.GRUPOS[g]
	if not (gr and mapID) then return end
	local P = personaje()
	P.total = (tonumber(P.total) or 0) + 1
	local z = P.zonas[mapID]
	if type(z) ~= "table" then
		z = { total = 0, tipos = {}, recursos = {} }
		P.zonas[mapID] = z
	end
	if type(z.tipos) ~= "table" then z.tipos = {} end
	if type(z.recursos) ~= "table" then z.recursos = {} end
	z.total = (tonumber(z.total) or 0) + 1
	sumar(z.tipos, gr.tipo)
	sumar(z.recursos, gr.clave)
	local s = R.Sesion()
	s.total = s.total + 1
	local t = time()
	-- 1.4.5 (plan 13): el tiempo de verdad recolectando. La sesión dura desde
	-- que entras hasta que sales (con ratos de misiones, de charla...); aquí se
	-- suma solo el hueco entre dos nodos seguidos, hasta R.HUECO_MAX (más que
	-- eso es que hacías otra cosa), y aparte por tipo (mina, hierba...).
	if type(s.ultimo) == "number" and t >= s.ultimo then
		local hueco = math.min(t - s.ultimo, R.HUECO_MAX)
		s.activo = (tonumber(s.activo) or 0) + hueco
		if type(s.activoTipos) ~= "table" then s.activoTipos = {} end
		if type(s.nodosTipos) ~= "table" then s.nodosTipos = {} end
		sumar(s.activoTipos, gr.tipo, hueco)
		sumar(s.nodosTipos, gr.tipo)
	end
	s.ultimo = t
	s.fin = t
	sumar(s.tipos, gr.tipo)
	sumar(s.recursos, gr.clave)
	sumar(s.zonas, mapID)
	R.Avisar("historial")
end

function R.AnotarBotin(objetos)
	if type(objetos) ~= "table" or next(objetos) == nil then return end
	local P = personaje()
	local s = R.Sesion()
	for itemID, n in pairs(objetos) do
		sumar(P.objetos, itemID, n)
		sumar(s.objetos, itemID, n)
	end
	R.Avisar("historial")
end

-- 1.4.0 (plan 48): lo que vale un objeto. 1.7.0 (E1): la cuenta de Comercio
-- (AlfaComercio.ValorNeto: la subasta sin la comisión y solo con un precio de
-- estas semanas; antes aquí contaba entera y de cuando fuera); sin Comercio,
-- lo que paga el comerciante. -> cobre por unidad
function R.ValorObjeto(id)
	id = tonumber(id)
	if not id then return 0 end
	local C = rawget(_G, "AlfaComercio")
	if type(C) == "table" and type(C.ValorNeto) == "function" then
		local ok, p = pcall(C.ValorNeto, id)
		if ok and type(p) == "number" then return p end
	end
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) == "function" then
		local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
		venta = ok and N.Leer(venta) or nil
		if type(venta) == "number" and venta > 0 then return venta end
	end
	return 0
end

-- Lo que vale lo juntado en una sesión (cobre).
function R.ValorSesion(s)
	local total = 0
	for id, n in pairs(type(s) == "table" and type(s.objetos) == "table" and s.objetos or {}) do
		total = total + R.ValorObjeto(id) * (tonumber(n) or 0)
	end
	return math.floor(total + 0.5)
end

-- Al salir: la sesión se cierra; si quedó vacía, se borra.
function R.CerrarSesion()
	if not sesion then return end
	local P = personaje()
	local lista = P.sesiones
	if lista[#lista] ~= sesion then return end
	if (tonumber(sesion.total) or 0) == 0 then
		lista[#lista] = nil
		sesion = nil
	else
		sesion.fin = time()
	end
end

function R.BorrarHistorial()
	local P = personaje()
	P.zonas, P.objetos, P.sesiones, P.total = {}, {}, {}, 0
	sesion = nil
	R.Sesion()
	R.Avisar("historial")
end
