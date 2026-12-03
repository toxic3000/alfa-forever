-- Alfa - Mundo: entradas y salidas (toxic3000 / La Jauría). GPL-3.0.
--
-- Dos capas propias de N.Pines (mapa de Alfa, mapa del juego y minimapa), en
-- el grupo "Entradas y salidas" del control de capas (Capas.lua):
--   mundo.salidas   por dónde se pasa de una zona a otra. 1.5.0: de la red a pie
--                   de Alfa (src/Alfa_Viajes, de CMaNGOS: los caminos que de
--                   verdad se caminan): cada tramo cuyos dos extremos caen en
--                   zonas distintas (lo dice el juego, C_Map) es un paso; se
--                   busca dónde cruza la frontera y se pone un pin de cada
--                   lado, un poco adentro: "Hacia <zona> (niv. x–y)", con una
--                   flechita hacia la otra zona en el mapa de Alfa. En el mapa
--                   del juego solo en los mapas de zona (tipoMinimo).
--   mundo.portales  los portales a pie de la red de Alfa (N.Viaje.Portales) que
--                   llevan de un lugar del mundo a otro (no las entradas de
--                   mazmorra: esas son de la página Mazmorras): "Portal a <zona>".
--
-- Costo: las salidas se arman una sola vez, poco a poco (unos ms por cuadro, del cuadro de
-- trabajo de fondo de todo Alfa: N.Tarea; fuera de combate), unos segundos después de entrar al juego y solo con la red
-- a pie ya armada (la arma N.Viaje la primera vez que alguien pide un camino o
-- al abrir el mapa de Alfa); se rehacen si cambia el tema. El mapa de Alfa solo
-- crea marcos (reusados) para los pines que caen en la vista.
--
--   E.HayDatos() -> bool   E.Refrescar()   E.Preparar()   E.Salidas() -> pines | nil   E.Olvidar()

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local Geo = M.Geo

local type, pairs, ipairs, pcall, format, atan2, sqrt, floor = type, pairs, ipairs, pcall, string.format, math.atan2 or math.atan, math.sqrt, math.floor

local E = {}
M.Entradas = E

local CAPA_SALIDAS, CAPA_PORTALES = "mundo.salidas", "mundo.portales"
E.CAPA_SALIDAS, E.CAPA_PORTALES = CAPA_SALIDAS, CAPA_PORTALES
local JUNTAR = 400      -- yardas: dos salidas de un mismo lado hacia la misma zona más cerca que esto son una
local ADENTRO = 25      -- yardas: el pin queda así de adentro de su lado de la frontera
local PASOS = 8         -- vueltas de la búsqueda de la frontera (la mitad del tramo cada vez)
local PRESUPUESTO_MS = 3 -- (1.5.7, H3: y lo que deje el cuadro de todo Alfa, N.Tarea; 0,5 como mínimo)
local CONTINENTES = { [0] = true, [1] = true }

local salidas          -- lista de pines armada (nil: aún no)
local armando          -- { ids, i, lista, vistos, zonas }
local login = false

local function rgb(nombre)
	local ok, r, g, b = pcall(N.Kit.Color, nombre)
	if ok and type(r) == "number" then return r, g, b end
	return 1, 1, 1
end

local function color(nombre)
	local r, g, b = rgb(nombre)
	return { r, g, b, 1 }
end

local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	return (os and os.clock and os.clock() or 0) * 1000
end

-- La red a pie de Alfa: { c = {}, x = {}, y = {}, lados = { [a] = { [b] = yardas } } } | nil.
-- (N.Viaje.RedAPie si se publica; mientras, la de adentro de AlfaViaje, que
-- también la arma poco a poco y avisa al terminar.)
local function redAPie(listo)
	local V = N.Viaje
	if not V then return nil end
	if type(V.RedAPie) == "function" then return V.RedAPie(listo) end
	local P = rawget(V, "_p")
	if type(P) == "table" and type(P.PrepararCaminos) == "function" then
		if InCombatLockdown and InCombatLockdown() then return P.caminos end
		local ok, g = pcall(P.PrepararCaminos, listo)
		return ok and g or nil
	end
	return nil
end

function E.HayDatos()
	local V = N.Viaje
	return (V and V.Listo and V.Listo()) and true or false
end

---------------------------------------------------------------------------
-- Salidas de zona
---------------------------------------------------------------------------

-- "12–20" de una zona (sin color) | nil
local function niveles(zona)
	local lo, hi = Geo.Niveles(zona)
	if not lo then return nil end
	return (Geo.TextoNiveles(lo, hi)), lo, hi
end

local function tipSalida(zona, nombre)
	return function(tip)
		tip:SetText(format(L["Hacia %s"], nombre), rgb("text"))
		local texto, lo, hi = niveles(zona)
		if texto then
			local _, col = Geo.TextoNiveles(lo, hi)
			col = col or "quest"
			tip:AddLine(format((lo and lo == hi) and L["Nivel %s"] or L["Niveles %s"], texto), rgb(col)) -- 1.4.0: «Nivel 60»
		end
		tip:AddLine(L["En el mapa de Alfa, clic: seguirla con la flecha o guardarla como marcador."], rgb("textDim"))
	end
end

-- La zona (o ciudad) en un punto del mundo, como la dice el juego. -> zona | nil
local function zonaEn(c, x, y)
	local u, v = Geo.DeYardas(c, x, y)
	if not u then return nil end
	local _, z = Geo.Cadena(u, v)
	return z
end
E.ZonaEn = zonaEn

-- Dónde cruza la frontera un tramo recto de (ax, ay) en za a (bx, by) en zb:
-- se parte a la mitad PASOS veces. -> x, y del cruce (del lado de a)
local function frontera(c, ax, ay, za, bx, by)
	local x0, y0, x1, y1 = ax, ay, bx, by
	for _ = 1, PASOS do
		local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
		if zonaEn(c, mx, my) == za then x0, y0 = mx, my else x1, y1 = mx, my end
	end
	return (x0 + x1) / 2, (y0 + y1) / 2
end

-- Un punto ADENTRO yardas desde (x, y) hacia (hx, hy).
local function hacia(x, y, hx, hy, yd)
	local dx, dy = hx - x, hy - y
	local d = sqrt(dx * dx + dy * dy)
	if d < 1 then return x, y end
	if yd > d then yd = d end
	return x + dx / d * yd, y + dy / d * yd
end

-- Un lado de un paso: el pin en (x, y) de la zona `desde` hacia la zona `aquella`;
-- (ox, oy): un punto del otro lado (para la flechita).
local function agregar(lista, vistos, c, x, y, desde, aquella, ox, oy, Wm, Hm)
	local clave = desde .. ">" .. aquella
	local cerca = vistos[clave]
	if not cerca then
		cerca = {}
		vistos[clave] = cerca
	end
	for _, o in ipairs(cerca) do
		if o.c == c and sqrt((o.wx - x) ^ 2 + (o.wy - y) ^ 2) < JUNTAR then return end
	end
	local nombre = Geo.Nombre(aquella)
	if not nombre then return end
	local u, v = Geo.DeYardas(c, x, y)
	local ou, ov = Geo.DeYardas(c, ox, oy)
	if not (u and ou) then return end
	local texto = niveles(aquella)
	local etiqueta = texto and format(L["Hacia %s (niv. %s)"], nombre, texto) or format(L["Hacia %s"], nombre)
	local p = {
		c = c, wx = x, wy = y,
		icon = "map:pass", size = 13, minimapSize = 12, color = color("link"), priority = 1,
		label = etiqueta, etiqueta = etiqueta, tooltip = tipSalida(aquella, nombre),
		-- La flechita del mapa de Alfa: hacia el otro lado (0 = arriba, contra el reloj).
		rumbo = atan2(-(ou - u) * Wm, -(ov - v) * Hm),
	}
	cerca[#cerca + 1] = p
	lista[#lista + 1] = p
end

-- La zona de cada punto de la red se pregunta una vez.
local function zonaDePunto(b, g, id)
	local z = b.zonas[id]
	if z == nil then
		z = zonaEn(g.c[id], g.x[id], g.y[id]) or false
		b.zonas[id] = z
	end
	return z or nil
end

local function pasoSalidas()
	local b = armando
	if not b then return end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.salidas", function() N.Despues(0, pasoSalidas) end)
		return
	end
	-- (la red es de N.Viaje: aquí solo se mira, sin retenerla; si la soltó, no se sigue)
	local g = b.red[1]
	if type(g) ~= "table" then armando = nil return end
	local t0 = reloj()
	-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea)
	local Tr = N.Tarea
	local limite = Tr and Tr.Limite and Tr.Limite(PRESUPUESTO_MS, 0.5) or PRESUPUESTO_MS
	local tt = Tr and Tr.Abrir and Tr.Abrir()
	while b.i <= #b.ids do
		local a = b.ids[b.i]
		local c = g.c[a]
		if CONTINENTES[c] then
			-- (1.5.7, H3: las vecinas del punto en una lista, para cortar a la mitad de un punto y seguir en
			-- el cuadro que viene: un punto con varias fronteras pasaba solo de 8 ms con un presupuesto de 3)
			local vec = b.vec
			if not vec then
				vec = {}
				for o in pairs(g.lados[a] or {}) do
					if o > a and g.c[o] == c then vec[#vec + 1] = o end
				end
				table.sort(vec)
				b.vec, b.j = vec, 1
			end
			while b.j <= #vec do
				local o = vec[b.j]
				b.j = b.j + 1
				local za, zo = zonaDePunto(b, g, a), zonaDePunto(b, g, o)
				if za and zo and za ~= zo then
					local ax, ay, ox, oy = g.x[a], g.y[a], g.x[o], g.y[o]
					local fx, fy = frontera(c, ax, ay, za, ox, oy)
					local pax, pay = hacia(fx, fy, ax, ay, ADENTRO)
					local pox, poy = hacia(fx, fy, ox, oy, ADENTRO)
					agregar(b.lista, b.vistos, c, pax, pay, za, zo, pox, poy, b.Wm, b.Hm)
					agregar(b.lista, b.vistos, c, pox, poy, zo, za, pax, pay, b.Wm, b.Hm)
				end
				if reloj() - t0 >= limite then break end
			end
			if b.j <= #vec then break end -- (se acabó el tiempo a la mitad de este punto)
			b.vec = nil
		end
		b.i = b.i + 1
		if reloj() - t0 >= limite then break end
	end
	if Tr and Tr.Cerrar then Tr.Cerrar(tt) end
	if b.i <= #b.ids then N.Despues(0, pasoSalidas) return end
	salidas = b.lista
	armando = nil
	E.Refrescar()
end

-- Empieza a armar las salidas si la red ya está (si no, al terminar de armarse).
local function armarSalidas()
	if salidas or armando then return end
	local g = redAPie(function() if login and not salidas then N.Despues(0, E.Refrescar) end end)
	if type(g) ~= "table" or type(g.lados) ~= "table" then return end
	local ids = {}
	for id in pairs(g.lados) do ids[#ids + 1] = id end
	table.sort(ids)
	local Wm, Hm = Geo.TamanoMundo()
	armando = { red = setmetatable({ g }, { __mode = "v" }), ids = ids, i = 1, lista = {}, vistos = {}, zonas = {}, Wm = Wm, Hm = Hm }
	N.Despues(0, pasoSalidas)
end
function E.Salidas() return salidas end
function E.Olvidar() salidas, armando = nil, nil end

---------------------------------------------------------------------------
-- Portales a pie
---------------------------------------------------------------------------

local function armarPortales()
	local lista = {}
	local V = N.Viaje
	local ok, todos = false, nil
	if V and type(V.Portales) == "function" and V.Listo and V.Listo() then ok, todos = pcall(V.Portales) end
	if not (ok and type(todos) == "table") then return lista end
	local col = color("link")
	local nivel = Geo.NivelJugador() or 1
	for _, t in ipairs(todos) do
		local a, b = t.a, t.b
		-- Solo de un lugar del mundo a otro (Darnassus, la Ciudad de Ventormenta...):
		-- un portal que lleva dentro de una mazmorra no es de aquí.
		if type(a) == "table" and type(b) == "table" and CONTINENTES[a.c] and CONTINENTES[b.c] and (t.nivel or 0) <= nivel + 10 then
			local zona = zonaEn(b.c, b.wx, b.wy)
			local destino = zona and Geo.Nombre(zona)
			if destino then
				local texto = format(L["Portal a %s"], destino)
				lista[#lista + 1] = {
					c = a.c, wx = a.wx, wy = a.wy,
					icon = "map:portal", size = 15, minimapSize = 13, color = col, priority = 2,
					label = texto, etiqueta = texto,
					tooltip = function(tip)
						tip:SetText(texto, rgb("text"))
						tip:AddLine(L["En el mapa de Alfa, clic: seguirla con la flecha o guardarla como marcador."], rgb("textDim"))
					end,
				}
			end
		end
	end
	return lista
end

---------------------------------------------------------------------------
-- Publicar
---------------------------------------------------------------------------

function E.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	if N.Ajuste("mundo.salidas") ~= false then
		if not salidas then armarSalidas() end
		if salidas and #salidas > 0 then
			Pins.Capa(CAPA_SALIDAS, salidas, { mundo = true, minimapa = true, tipoMinimo = Geo.ZONA })
		else
			Pins.Limpiar(CAPA_SALIDAS)
		end
	else
		Pins.Limpiar(CAPA_SALIDAS)
	end
	local portales = N.Ajuste("mundo.portales") ~= false and armarPortales() or nil
	if portales and #portales > 0 then
		Pins.Capa(CAPA_PORTALES, portales, { mundo = true, minimapa = true })
	else
		Pins.Limpiar(CAPA_PORTALES)
	end
end

-- Al abrir el mapa de Alfa: los datos de viaje (nunca en combate) y lo que falte.
function E.Preparar()
	if not login then return end
	local V = N.Viaje
	if V and V.Cargar and not (V.Listo and V.Listo()) and not (InCombatLockdown and InCombatLockdown()) then pcall(V.Cargar) end
	if (not salidas and N.Ajuste("mundo.salidas") ~= false) or N.Ajuste("mundo.portales") ~= false then E.Refrescar() end
end

if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		login = true
		-- Unos segundos después de entrar: nada de esto traba la pantalla de carga.
		if type(N.Despues) == "function" then N.Despues(4, E.Refrescar) else E.Refrescar() end
	end)
end

N.Evento("ADDON_LOADED", function(_, nombre)
	if nombre == "Alfa_Viajes" and login then N.Despues(1, E.Refrescar) end
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if path == "" or path == "mundo" or path == "mundo.salidas" or path == "mundo.portales" then E.Refrescar() end
end)

N.Kit.AlCambiarEstilo(function()
	salidas, armando = nil, nil -- los colores van dentro de cada pin
	E.Refrescar()
end)
