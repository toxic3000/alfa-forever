-- Alfa - Recolección: los nodos en el mapa continuo de Alfa_Mundo
-- (toxic3000 / La Jauría, GPL-3.0). 1.1.8.
--
-- Alfa_Mundo dibuja las capas de Alfa.Pins que tienen el id de una capa
-- registrada (recoleccion.<tipo>, Recoleccion.lua). Aquí se publican esos
-- pines, pero solo de las zonas que el mapa continuo muestra en este momento
-- (AlfaMundo.ZonasALaVista) y agrupados: los nodos de un mismo tipo que caen
-- en una celda de la zona son un solo punto del color de su tipo, con su
-- cantidad. Así el mapa no se llena de miles de pines ni le quita lugar a
-- las misiones. Con world = false y minimap = false: el mapa del juego y el
-- minimapa siguen con lo suyo (Mapa.lua y Minimapa.lua).

local _, M = ...
local N = AlfaNucleo
local R = M.R
local L = N.Textos(M.EN)

local floor, max = math.floor, math.max
local ID = R.ID

local MM = {}
M.MapaMundo = MM

local CELDAS = 28        -- celdas por lado de cada zona para agrupar
local CADA = 0.75        -- segundos entre miradas al mapa abierto
local ZOOM = 4.5         -- desde qué zoom del mapa continuo se ven

local firmaHecha = {}    -- tipo -> la firma de lo publicado
local vacias = {}        -- tipo -> ya se publicó vacía

local colores = {}       -- tipo -> { r, g, b, 1 } (una tabla por tipo: la comparten sus pines)
local function colorTipo(tipo)
	local col = colores[tipo]
	if col then return col end
	local t = M.TIPO and M.TIPO[tipo]
	local c = t and t.color
	col = c and { c[1], c[2], c[3], 1 } or { 1, 1, 1, 1 }
	colores[tipo] = col
	return col
end

-- El cuadro de un punto: qué hay y cuántos.
local function cuadro(pin)
	return function(tt)
		tt:SetText(R.NombreTipo(pin.tipo))
		for g, n in pairs(pin.cuenta) do
			local r, gg, b = 0.85, 0.85, 0.85
			if R.ColorNivel then r, gg, b = R.ColorNivel(g) end
			tt:AddLine(n > 1 and (R.Nombre(g) .. "  x" .. n) or R.Nombre(g), r, gg, b)
		end
		if pin.total > 1 then tt:AddLine(L["Varios puntos juntos: acércate en el mapa para verlos."], 0.6, 0.6, 0.6, true) end
	end
end

-- Los puntos de un tipo en una zona: { pins, firma }. 1.5.0 (basura): se guardan
-- mientras el mapa siga abierto y no cambien los nodos ni los filtros (cada pin
-- trae su cuadro, una función: antes se rehacían todos al moverte de zona, unos
-- 5 MB al ir a Durotar con sus vecinas).
local porZona = {}       -- tipo -> mapa -> { pins = { pin, ... }, firma = "..." }
local function deZona(tipo, mapa, color)
	local pt = porZona[tipo]
	if not pt then pt = {} porZona[tipo] = pt end
	local e = pt[mapa]
	if e then return e end
	if not R.BaseCargada() and R.EsConocido(mapa) then R.CargarBase(true) end -- (O60: el mapa abierto)
	local idx = R.IndiceSiHay(mapa)
	if not idx then return nil end -- (todavía sin índice: no se guarda)
	local lista, partes = {}, {}
	if idx.n > 0 then
		local celdas = {}
		for i = 1, idx.n do
			local g = idx.g[i]
			local gr = M.GRUPOS[g]
			if gr and gr.tipo == tipo and R.Muestra(idx, i) then
				local cx = floor(idx.x[i] * CELDAS)
				local cy = floor(idx.y[i] * CELDAS)
				local k = cx * CELDAS + cy
				local c = celdas[k]
				if not c then
					c = { sx = 0, sy = 0, total = 0, cuenta = {}, tenue = true }
					celdas[k] = c
				end
				c.sx, c.sy, c.total = c.sx + idx.x[i], c.sy + idx.y[i], c.total + 1
				c.cuenta[g] = (c.cuenta[g] or 0) + 1
				if R.Puede(g) then c.tenue = false end
			end
		end
		for k, c in pairs(celdas) do
			local pin = {
				map = mapa, x = c.sx / c.total * 100, y = c.sy / c.total * 100,
				color = color, size = c.total > 1 and 13 or 11, priority = 1,
				badge = c.total > 1 and c.total or nil,
				state = c.tenue and "dim" or nil,
				tipo = tipo, total = c.total, cuenta = c.cuenta, tooltip = false,
				-- (1.5.0, basura: los que pone DistanciaPines.lua, ya con su lugar: sin rehacer la tabla)
				alfaTipTexto = false, alfaTipDP = false,
			}
			pin.tooltip = cuadro(pin)
			lista[#lista + 1] = pin
			partes[#partes + 1] = k .. ":" .. c.total
		end
		if #partes == 0 then partes[1] = "-" end
		table.sort(partes)
	end
	e = { pins = lista, firma = mapa .. "=" .. table.concat(partes, ",") }
	pt[mapa] = e
	return e
end

-- Los puntos de un tipo en las zonas a la vista: { pin, ... }, y su firma.
local function puntos(tipo, zonas)
	local lista, partes = {}, {}
	local color = colorTipo(tipo)
	for _, mapa in ipairs(zonas) do
		local e = deZona(tipo, mapa, color)
		if e then
			local l = e.pins
			for i = 1, #l do lista[#lista + 1] = l[i] end
			partes[#partes + 1] = e.firma
		end
	end
	table.sort(partes)
	return lista, table.concat(partes, ";")
end

local function publicar(tipo, pines, firma)
	local P = N.Pines
	if not P then return end
	if firmaHecha[tipo] == firma then return end
	firmaHecha[tipo] = firma
	-- (solo el mapa de Alfa: el del juego y el minimapa los pintan Mapa.lua y Minimapa.lua)
	P.Capa("recoleccion." .. tipo, pines, { mundo = false, minimapa = false })
end

-- 1.5.6 (R5): lo que falta armar de las zonas a la vista, por partes (N.Tarea, el
-- presupuesto del cuadro de todo Alfa): la primera apertura del mapa ya no arma
-- todas las zonas (y carga la base) en un solo cuadro. -> true si ya está todo
local enPreparar = false
-- (solo: sin `forzar`, cargar la base de nodos, ~3 ms, es un pedazo por sí solo)
local function preparar(zonas, solo)
	local Tr = N.Tarea
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or nil
	if solo and not R.BaseCargada() and not R.motivoBase and not (InCombatLockdown and InCombatLockdown()) then
		R.CargarBase(true)
		if t0 and Tr.Cerrar then Tr.Cerrar(t0) end
		return false
	end
	local listo = true
	for _, tipo in ipairs(M.TIPOS) do
		if R.TipoActivo(tipo) then
			local pt = porZona[tipo]
			for _, mapa in ipairs(zonas) do
				if not (pt and pt[mapa]) and R.EsConocido(mapa) then
					deZona(tipo, mapa, colorTipo(tipo))
					pt = porZona[tipo]
					-- (siempre al menos una zona; luego, solo si queda tiempo en el cuadro)
					if t0 and Tr.Sigue and not Tr.Sigue(t0) then listo = false break end
				end
			end
		end
		if not listo then break end
	end
	if t0 and Tr.Cerrar then Tr.Cerrar(t0) end
	return listo
end
MM.Preparar = preparar

-- Mira el mapa abierto y publica lo que cambió. Sin cambios en las zonas a
-- la vista (ni en los nodos o filtros: `forzar`), no recorre nada.
-- 1.5.6 (R5): al cerrar el mapa lo armado se queda (los puntos de cada zona y la capa
-- publicada, que solo dibuja el mapa de Alfa): antes se tiraba y cada apertura volvía a
-- armar ~2 900 puntos (9 ms y 4,8 MB). Se rehace solo si cambian los nodos o los filtros.
local claveHecha, siguiendo = nil, false
-- Seguir en el siguiente cuadro (con el reloj de Alfa: N.Una a 0 s).
local function seguirLuego()
	if siguiendo then return end
	siguiendo = true
	N.Una("recoleccion.mapaMundoSigue", 0, function() siguiendo = false MM.Refrescar(false) end)
end
function MM.Refrescar(forzar)
	if forzar then firmaHecha, porZona, claveHecha = {}, {}, nil end
	-- (la base de nodos llegó a media preparación y avisó «nodos»: se sigue ahí mismo)
	if enPreparar then return end
	local API = AlfaMundo
	local zonas = type(API) == "table" and type(API.ZonasALaVista) == "function" and API.ZonasALaVista() or nil
	if not zonas then return end -- (cerrado: nada que mirar)
	local encendido = N.Get(ID, "mapa") ~= false and not N.Oculto()
	-- 1.5.0 (basura): de lejos la capa no se dibuja (Capas: zoom ZOOM): no se arman sus
	-- puntos (al abrir el mapa eran ~2 900 de 11 zonas). Se arman al acercarte.
	local z = type(API) == "table" and type(API.ZoomVista) == "function" and API.ZoomVista() or nil
	local lejos = z ~= nil and z < ZOOM
	local clave = "-"
	if encendido and not lejos then
		local ordenadas = {}
		for i, z in ipairs(zonas) do ordenadas[i] = z end
		table.sort(ordenadas)
		clave = table.concat(ordenadas, ",")
	end
	if clave == claveHecha then return end
	-- Lo que falta, en el cuadro que sigue (y se publica todo junto, sin medias capas).
	if clave ~= "-" then
		enPreparar = true
		local ok, listo = pcall(preparar, zonas, not forzar)
		enPreparar = false
		if not ok then error(listo, 0) end
		if not listo then
			seguirLuego()
			return
		end
	end
	claveHecha = clave
	for _, tipo in ipairs(M.TIPOS) do
		if encendido and not lejos and R.TipoActivo(tipo) then
			local pines, firma = puntos(tipo, zonas)
			publicar(tipo, pines, firma)
			vacias[tipo] = nil
		elseif not vacias[tipo] then
			-- Apagado o de lejos: la capa queda vacía una sola vez (nada que recorrer).
			publicar(tipo, {}, "")
			vacias[tipo] = true
		end
	end
end

-- 1.5.6 (R5): los puntos de la zona donde estás, en un rato libre (Alfa_Mundo los pide
-- antes de que abras el mapa, si ya lo usas: AlfaMundo.AlPrepararMapa).
function MM.PrepararAqui()
	if not (R.mundo and N.Get(ID, "mapa") ~= false) then return false end
	local mapa = R.PosicionJugador()
	if not (mapa and R.EsConocido(mapa)) then return false end
	if not R.BaseCargada() then R.CargarBase(true) end
	local hecho = false
	for _, tipo in ipairs(M.TIPOS) do
		if R.TipoActivo(tipo) and deZona(tipo, mapa, colorTipo(tipo)) then hecho = true end
	end
	return hecho
end

-- 1.3.2: la mirada al mapa corre solo con el mapa de Alfa abierto
-- (ALFA_VENTANA del Kit); al cerrarlo, la capa queda vacía y el reloj se quita.
local MAPA = "AlfaMundoMapa"
local RELOJ = "recoleccion.mapaMundo"
local instalado = false
local function mapaAbierto()
	local f = rawget(_G, MAPA)
	return type(f) == "table" and f.IsShown and f:IsShown() and true or false
end

---------------------------------------------------------------------------
-- 1.5.7 (H5, memoria): con el mapa de Alfa cerrado un rato (SOLTAR_TRAS s, fuera de
-- combate), lo armado para él se suelta: los puntos de las zonas que no son la tuya
-- (la capa publicada solo la dibuja ese mapa) y los índices de nodos de las zonas
-- lejos de ti (el minimapa usa los de alrededor: esos se quedan). Era ~2-3 MB que se
-- quedaban toda la sesión; al volver a abrir el mapa se rearma por partes (R5).
--   MM.Soltar() -> cuántas zonas soltó    MM.SOLTAR_TRAS    MM.Soltados()
---------------------------------------------------------------------------
MM.SOLTAR_TRAS = 300
local CERCA_YD = 800      -- los índices de las zonas a menos de esto de ti se quedan (el minimapa)
local cerradoEn, vecesSoltado, estabaAbierto = nil, 0, false
local function ahora() return GetTime and GetTime() or 0 end
function MM.Soltados() return vecesSoltado end

function MM.Soltar()
	local zona, _, _, c, px, py = R.PosicionJugador()
	local n = 0
	for _, pt in pairs(porZona) do
		for mapa in pairs(pt) do
			if mapa ~= zona then pt[mapa] = nil n = n + 1 end
		end
	end
	-- la capa (solo del mapa de Alfa, cerrado): vacía; al abrirlo se publica otra vez
	local P = N.Pines
	for _, tipo in ipairs(M.TIPOS) do
		if P and P.Lista and P.Lista("recoleccion." .. tipo) and #P.Lista("recoleccion." .. tipo) > 0 then
			firmaHecha[tipo] = nil
			publicar(tipo, {}, "")
			vacias[tipo] = true
		end
	end
	claveHecha = nil
	-- los índices de nodos de las zonas lejos de ti
	if R.SoltarIndices then
		n = n + R.SoltarIndices(function(mapID)
			if mapID == zona then return true end
			local b = c and R.Limites(mapID)
			if not (b and b.c == c and px and py) then return false end
			local n0, n1 = math.min(b.top, b.bottom) - CERCA_YD, math.max(b.top, b.bottom) + CERCA_YD
			local w0, w1 = math.min(b.left, b.right) - CERCA_YD, math.max(b.left, b.right) + CERCA_YD
			return px >= n0 and px <= n1 and py >= w0 and py <= w1
		end)
	end
	if n > 0 then
		vecesSoltado = vecesSoltado + 1
		-- Los registros que AlfaDatos armó para el mapa (un anillo de hasta 3 000: peligros,
		-- servicios, misiones de cada zona): se sueltan también si la Enciclopedia no está abierta.
		local E = rawget(_G, "AlfaEnciclopediaVentana")
		local AD = rawget(_G, "AlfaDatos")
		if not (E and E.IsShown and E:IsShown()) and type(AD) == "table" and type(AD.OlvidarCache) == "function" then
			N.Intentar("recoleccion.soltarRegistros", AD.OlvidarCache)
		end
	end
	return n
end

local function revisarSoltar()
	if mapaAbierto() or not cerradoEn then return end
	local falta = MM.SOLTAR_TRAS - (ahora() - cerradoEn)
	if falta > 1 then
		N.Una("recoleccion.soltarMapa", falta, revisarSoltar, { fueraDeCombate = true })
		return
	end
	cerradoEn = nil
	MM.Soltar()
end

function MM.Vigilar()
	if not instalado then return end
	if mapaAbierto() then
		estabaAbierto = true
		cerradoEn = nil
		N.Quitar("recoleccion.soltarMapa")
		if not N.HayTarea(RELOJ) then N.Cada(RELOJ, CADA, function() MM.Refrescar(false) end) end
		-- 1.5.6 (R5): no en el mismo cuadro en que se abre el mapa (ese ya es pesado): en el que sigue.
		seguirLuego()
	else
		N.Quitar(RELOJ)
		-- 1.5.7 (H5): cerrado un rato (después de abrirlo), lo suyo se suelta
		if estabaAbierto then
			cerradoEn = ahora()
			N.Una("recoleccion.soltarMapa", MM.SOLTAR_TRAS, revisarSoltar, { fueraDeCombate = true })
		end
		estabaAbierto = false
	end
end

function MM.Instalar()
	if instalado or not (R.mundo and type(AlfaMundo) == "table" and type(AlfaMundo.ZonasALaVista) == "function") then return end
	instalado = true
	N.Escuchar("ALFA_VENTANA", function(nombre) if nombre == MAPA then MM.Vigilar() end end)
	-- 1.5.6 (R5): los puntos de tu zona, antes de abrir el mapa (si ya lo usas).
	if type(AlfaMundo.AlPrepararMapa) == "function" then AlfaMundo.AlPrepararMapa(MM.PrepararAqui) end
	MM.Vigilar()
	MM.Refrescar(true)
end

-- 1.5.6 (R5): un nodo recolectado rehace solo su zona, y releer los filtros sin que
-- nada cambie (cada subida de habilidad) no rehace nada.
function MM.OlvidarZona(mapa)
	for _, pt in pairs(porZona) do pt[mapa] = nil end
	claveHecha = nil
	MM.Refrescar(false)
end

R.AlCambiar(function(que, x)
	if que == "nodos" then
		if type(x) == "number" then MM.OlvidarZona(x) else MM.Refrescar(true) end
	elseif que == "filtros" and x ~= false then
		MM.Refrescar(true)
	end
end)

MM.ZOOM = ZOOM
