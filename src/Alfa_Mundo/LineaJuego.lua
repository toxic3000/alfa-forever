-- Alfa - Mundo: la línea de la ruta en el mapa del juego y en el minimapa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- La misma ruta que dibuja el mapa de Alfa (Trayecto.Caminos: los tramos de
-- N.Viaje con sus puntos en yardas), ahora también sobre el mapa del juego
-- (WorldMapFrame, en un marco propio sobre su lienzo, bajo los pines) y en el
-- minimapa (recortada a su orilla). Mismo estilo que en el mapa de Alfa: la
-- línea con su contorno o los puntos (nav.lineStyle; los destellos van como
-- línea), su grosor (nav.lineWidth), el color de cada tramo (o nav.dotColor
-- para lo que se camina). En el minimapa: nav.minimapRoute, su tamaño
-- (nav.minimapLineSize / minimapDotsSize por nav.minimapRouteSize) y su
-- opacidad (nav.minimapRouteAlpha). Todo con nav.routeLines.
--
-- Costo: en el mapa del juego, los puntos se pasan al mapa una vez por ruta y
-- por mapa, y se redibuja al abrirlo, al cambiar de mapa, de tamaño o de
-- escala; en el minimapa, como mucho 15 veces por segundo y solo si te
-- moviste, giraste o cambió el zoom (quieto, se duerme). Mientras el motor
-- siga dibujando su línea (Maps/RouteLines), esta calla.
--
--   Lj.Mundo() -> marco | nil     Lj.Mini() -> marco | nil
--   Lj.Redibujar()                Lj.HayMotor() -> bool

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit

local type, ipairs, pairs, pcall, tonumber, max, min, sqrt = type, ipairs, pairs, pcall, tonumber, math.max, math.min, math.sqrt

local Lj = {}
M.LineaJuego = Lj

local RUTA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Ruta\\"
local PUNTO, SUAVE = RUTA .. "punto", RUTA .. "linea-suave"
local TOPE = 900                 -- pedazos por superficie, a lo más
local INTERVALO, DORMIR = 1 / 15, 0.5
local MOVIDO2 = 1                -- yardas² que te mueves antes de redibujar el minimapa
local TOKEN = { walk = "routeWalk", flight = "routeFlight", boat = "routeBoat", zeppelin = "routeZeppelin", tram = "routeTram", lift = "routeTram" }
local TINTES = { white = { 1, 1, 1 }, cyan = { 0.25, 0.88, 1 }, magenta = { 1, 0.35, 0.85 } }
local GROSOR = { 2, 8, 4 }
-- 1.8.1 (punto 5): sin puntos bajo tu flecha del minimapa ni bajo la marca de la meta (px de pantalla). La meta del
-- mapa del juego y del minimapa es el pin de N.Pines (16 y 14 por 1,4: radio ~11) más medio punto.
local HUECO_YO, HUECO_META = 9, 14

function Lj.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("RouteLines") and true or false
end

local function num(v) return N.LeerNumero(v) end

---------------------------------------------------------------------------
-- Un juego de líneas y puntos que se reusa (uno por superficie)
---------------------------------------------------------------------------
local function nuevoTrazo(padre)
	local d = N.MarcoBajo("Frame", nil, padre)
	d:EnableMouse(false)
	d:SetAllPoints(padre)
	d.lineas, d.bordes, d.puntos = {}, {}, {}
	d.nL, d.nP, d.uL, d.uP = 0, 0, 0, 0
	return d
end

local function empezar(d) d.nL, d.nP = 0, 0 end

local function linea(d, ancla, x1, y1, x2, y2, col, ancho, alfa, fondo)
	local i = d.nL + 1
	if i > TOPE then return end
	d.nL = i
	local l, b = d.lineas[i], d.bordes[i]
	if not l then
		b = d:CreateLine(nil, "ARTWORK", nil, -1)
		l = d:CreateLine(nil, "ARTWORK")
		b:SetTexture(SUAVE)
		l:SetColorTexture(1, 1, 1, 1)
		d.lineas[i], d.bordes[i] = l, b
	end
	local dx, dy = x2 - x1, y2 - y1
	local largo = sqrt(dx * dx + dy * dy)
	local ux, uy = 0, 0
	if largo > 0 then ux, uy = dx / largo * ancho * 0.5, dy / largo * ancho * 0.5 end
	b:SetThickness(ancho * 2.2)
	b:SetVertexColor(fondo[1], fondo[2], fondo[3])
	b:SetAlpha(alfa * 0.75)
	b:SetStartPoint(ancla, d, x1 - ux, y1 - uy)
	b:SetEndPoint(ancla, d, x2 + ux, y2 + uy)
	b:Show()
	l:SetThickness(ancho)
	l:SetVertexColor(col[1], col[2], col[3])
	l:SetAlpha(alfa)
	l:SetStartPoint(ancla, d, x1, y1)
	l:SetEndPoint(ancla, d, x2, y2)
	l:Show()
end

local function punto(d, ancla, x, y, col, tam, alfa)
	local i = d.nP + 1
	if i > TOPE then return end
	d.nP = i
	local t = d.puntos[i]
	if not t then
		t = d:CreateTexture(nil, "ARTWORK")
		t:SetTexture(PUNTO)
		d.puntos[i] = t
	end
	t:SetSize(tam, tam)
	t:SetVertexColor(col[1], col[2], col[3])
	t:SetAlpha(alfa)
	t:ClearAllPoints()
	t:SetPoint("CENTER", d, ancla, x, y)
	t:Show()
end

-- Los huecos del dibujo de ahora (donde no van puntos): { x, y, r², ... } en las unidades de la superficie.
local huecos, nHuecos = {}, 0
local function sinHuecos() nHuecos = 0 end
local function hueco(x, y, r)
	if not (x and y and r and r > 0) then return end
	huecos[nHuecos + 1], huecos[nHuecos + 2], huecos[nHuecos + 3] = x, y, r * r
	nHuecos = nHuecos + 3
end
local function enHueco(x, y)
	for k = 1, nHuecos, 3 do
		local dx, dy = x - huecos[k], y - huecos[k + 1]
		if dx * dx + dy * dy <= huecos[k + 2] then return true end
	end
	return false
end

local function terminar(d)
	for i = d.nL + 1, d.uL do d.lineas[i]:Hide() d.bordes[i]:Hide() end
	for i = d.nP + 1, d.uP do d.puntos[i]:Hide() end
	d.uL, d.uP = d.nL, d.nP
end

-- Un pedazo con su estilo: línea, o puntos cada `paso` (lo que sobró pasa al siguiente).
local function pedazo(d, ancla, x1, y1, x2, y2, col, ancho, alfa, fondo, conPuntos, resto)
	if not conPuntos then
		linea(d, ancla, x1, y1, x2, y2, col, ancho, alfa, fondo)
		return 0
	end
	local dx, dy = x2 - x1, y2 - y1
	local largo = sqrt(dx * dx + dy * dy)
	local paso = max(8, ancho * 3)
	local t = resto or 0
	while t < largo do
		local x, y = x1 + dx * t / largo, y1 + dy * t / largo
		if nHuecos == 0 or not enHueco(x, y) then punto(d, ancla, x, y, col, ancho + 2, alfa) end
		t = t + paso
	end
	return t - largo
end

---------------------------------------------------------------------------
-- Estilo y colores (los mismos del mapa de Alfa)
---------------------------------------------------------------------------
local colores, fondo = {}, { 0.02, 0.03, 0.06 }
for k in pairs(TOKEN) do colores[k] = { 1, 1, 1 } end
local paleta = colores
local conTinte = {} -- (1.5.1, basura: la paleta con nav.dotColor se rehace en su lugar)

-- 1.5.7 (H7c): solo si cambió la paleta del Kit (se arma otra al cambiar el estilo o un
-- ajuste del aspecto: K.Paleta da otra tabla) o el tinte de los puntos (nav.dotColor).
-- Antes se releían los colores en cada dibujo del minimapa (hasta 15 por segundo).
local paletaVista, tinteVisto = nil, nil
local function recolorear()
	local p = K and K.Paleta and K.Paleta() or nil
	local t = N.Ajuste("nav.dotColor")
	if p ~= nil and p == paletaVista and t == tinteVisto then return end
	paletaVista, tinteVisto = p, t
	for kind, token in pairs(TOKEN) do
		local ok, r, g, b = pcall(K.Color, token)
		if ok and type(r) == "number" then colores[kind][1], colores[kind][2], colores[kind][3] = r, g, b end
	end
	local ok, r, g, b = pcall(K.Color, "scrim")
	if ok and type(r) == "number" then fondo[1], fondo[2], fondo[3] = r, g, b end
	local tinte = TINTES[t]
	if tinte then
		paleta = conTinte
		for kind, c in pairs(colores) do paleta[kind] = kind == "walk" and tinte or c end
	else
		paleta = colores
	end
end

local function conPuntos() return N.Ajuste("nav.lineStyle") == "dots" end
local function grosor()
	local w = tonumber(N.Ajuste("nav.lineWidth")) or GROSOR[3]
	return max(GROSOR[1], min(GROSOR[2], w))
end

-- Los caminos de ahora (los de Trayecto) | nil.
local function caminos()
	if Lj.HayMotor() or not N.Ajuste("nav.routeLines") or (N.Oculto and N.Oculto()) then return nil end
	local Tr = M.Trayecto
	if not (Tr and Tr.Caminos) then return nil end
	local ok, lst = pcall(Tr.Caminos)
	if not (ok and type(lst) == "table" and #lst > 0) then return nil end
	return lst
end

---------------------------------------------------------------------------
-- El mapa del juego
---------------------------------------------------------------------------
local W = { cache = {}, usados = {} } -- cache[path] = { mapa, x = {}, y = {} } (0-100; false: fuera)

-- 1.5.1 (visual): dónde vas en el primer camino (Trayecto.Avance, el mismo recorte del mapa de
-- Alfa): -> desde (índice del punto que sigue), c, x, y | nil. Antes la línea del mapa del
-- juego y la del minimapa seguían dibujando lo ya caminado.
local function avance(lst)
	local Tr = M.Trayecto
	if not (Tr and Tr.Avance) then return nil end
	local Cl = N.Cliente
	if not (Cl and Cl.PosicionJugador) then return nil end
	local c, x, y = M.MiMundo() -- (1.5.6, R8: una vez por cuadro)
	c, x, y = num(c), num(x), num(y)
	if not (c and x and y) then return nil end
	local enAire = Cl.EnVuelo and Cl.EnVuelo() and true or false
	local desde = Tr.Avance(lst, c, x, y, enAire)
	if not desde then return nil end
	return desde, c, x, y
end

local function enMapa(path, mapa)
	local e = W.cache[path]
	if e and e.mapa == mapa and e.n == path.n then return e end
	e = { mapa = mapa, n = path.n, x = {}, y = {} }
	local Cl = N.Cliente
	for i = 1, path.n do
		local x, y
		if Cl and Cl.MundoAMapa then
			local ok, a, b = pcall(Cl.MundoAMapa, path.c[i], path.x[i], path.y[i], mapa)
			if ok then x, y = num(a), num(b) end
		end
		if x and y and x >= -50 and x <= 150 and y >= -50 and y <= 150 then
			e.x[i], e.y[i] = x, y
		else
			e.x[i], e.y[i] = false, false
		end
	end
	W.cache[path] = e
	return e
end

local function dibujarMundo()
	local v, d = W.vista, W.trazo
	if not (v and d) then return end
	empezar(d)
	local lst = v.shown and v.mapID and caminos() or nil
	W.dibujadoEn = nil
	if lst then
		recolorear()
		local w, h = v.width or 0, v.height or 0
		local s = (v.scale and v.scale > 0) and v.scale or 1
		local ancho, puntos = grosor() / s, conPuntos()
		local usados = W.usados
		for k in pairs(usados) do usados[k] = nil end
		local desde, yc, yx, yy = avance(lst)
		sinHuecos()
		do
			local u = lst[#lst]
			local e = u and u.n > 0 and enMapa(u, v.mapID)
			if e and e.x[u.n] then hueco(w * e.x[u.n] / 100, -h * e.y[u.n] / 100, HUECO_META / s) end
		end
		-- (dónde estabas al dibujar: al caminar 10 yd se vuelve a dibujar, alVer)
		do
			local Cl = N.Cliente
			local _, px, py
			if Cl and Cl.PosicionJugador then _, px, py = M.MiMundo() end
			W.dibujadoEn, W.dibujadoEnY = num(px), num(py)
		end
		for n, path in ipairs(lst) do
			usados[path] = true
			local e = enMapa(path, v.mapID)
			local col = paleta[path.kind] or paleta.walk
			local alfa = path.later and 0.6 or (path.buscando and 0.45 or 1) -- (1.5.8: buscando, tenue)
			local resto = 0
			local i0 = 2
			if n == 1 and desde and path.c[desde] == yc then
				-- de ti al punto que sigue, y de ahí en adelante
				local Cl = N.Cliente
				local ok, ax, ay = pcall(Cl.MundoAMapa, yc, yx, yy, v.mapID)
				ax, ay = ok and num(ax) or nil, ok and num(ay) or nil
				if ax and ay and e.x[desde] then
					resto = pedazo(d, "TOPLEFT", w * ax / 100, -h * ay / 100,
						w * e.x[desde] / 100, -h * e.y[desde] / 100, col, ancho, alfa, fondo, puntos, resto)
				end
				i0 = desde + 1
			end
			for i = i0, path.n do
				if e.x[i] and e.x[i - 1] and path.c[i] == path.c[i - 1] then
					resto = pedazo(d, "TOPLEFT", w * e.x[i - 1] / 100, -h * e.y[i - 1] / 100,
						w * e.x[i] / 100, -h * e.y[i] / 100, col, ancho, alfa, fondo, puntos, resto)
				end
			end
		end
		for path in pairs(W.cache) do if not usados[path] then W.cache[path] = nil end end
	end
	terminar(d)
	d:SetShown(d.nL + d.nP > 0)
end

local function alVer(v, que)
	if que == "show" or que == "map" or que == "size" or que == "scale" then
		W.sucio = true
	elseif que == "tick" then
		-- (1.5.1: con el mapa abierto y caminando, lo ya caminado se va quitando)
		if not W.sucio and W.dibujadoEn and W.dibujadoEnY then
			local Cl = N.Cliente
			local _, x, y
			if Cl and Cl.PosicionJugador then _, x, y = M.MiMundo() end
			x, y = num(x), num(y)
			if x and y and (x - W.dibujadoEn) ^ 2 + (y - W.dibujadoEnY) ^ 2 > 100 then W.sucio = true end
		end
		if W.sucio then
			W.sucio = false
			dibujarMundo()
		end
	elseif que == "alpha" and W.trazo then
		W.trazo:SetAlpha(v.alpha or 1)
	end
end

local function instalarMundo(mapa)
	if W.vista then return true end
	mapa = mapa or rawget(_G, "WorldMapFrame")
	local Pn = N.Pines
	if not (mapa and Pn and Pn.Vista) then return false end
	local v = Pn.Vista(mapa, alVer)
	if not v then return false end
	W.vista = v
	W.trazo = nuevoTrazo(v.canvas)
	-- Bajo los pines del juego y los de Alfa, sobre el arte.
	W.trazo:SetFrameLevel(max(1, v:Level("PIN_FRAME_LEVEL_AREA_POI") - 1))
	W.sucio = true
	return true
end

---------------------------------------------------------------------------
-- El minimapa
---------------------------------------------------------------------------
local MM = { ultimo = {} }

-- Recorta el pedazo a un círculo de radio r (o a un cuadro de lado 2r) -> x1, y1, x2, y2 | nil
-- 1.5.7 (H7c, basura): las dos tablas de cada recorte cuadrado se reusan (antes, dos nuevas en
-- cada pedazo de cada dibujo: ~200-580 KB por minuto caminando con el minimapa cuadrado).
local p, q = {}, {}
local function recortar(x1, y1, x2, y2, r, cuadrado)
	if cuadrado then
		local t0, t1 = 0, 1
		local dx, dy = x2 - x1, y2 - y1
		p[1], p[2], p[3], p[4] = -dx, dx, -dy, dy
		q[1], q[2], q[3], q[4] = x1 + r, r - x1, y1 + r, r - y1
		for k = 1, 4 do
			if p[k] == 0 then
				if q[k] < 0 then return nil end
			else
				local t = q[k] / p[k]
				if p[k] < 0 then if t > t1 then return nil elseif t > t0 then t0 = t end
				else if t < t0 then return nil elseif t < t1 then t1 = t end end
			end
		end
		return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1
	end
	local dentro1 = x1 * x1 + y1 * y1 <= r * r
	local dentro2 = x2 * x2 + y2 * y2 <= r * r
	if dentro1 and dentro2 then return x1, y1, x2, y2 end
	local dx, dy = x2 - x1, y2 - y1
	local a = dx * dx + dy * dy
	if a == 0 then return nil end
	local b = 2 * (x1 * dx + y1 * dy)
	local c = x1 * x1 + y1 * y1 - r * r
	local disc = b * b - 4 * a * c
	if disc < 0 then return nil end
	local raiz = sqrt(disc)
	local ta, tb = (-b - raiz) / (2 * a), (-b + raiz) / (2 * a)
	local t0, t1 = max(0, ta), min(1, tb)
	if t0 >= t1 then return nil end
	return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1
end
Lj._Recortar = recortar

local function dibujarMini(forzar)
	local d = MM.trazo
	local mm = rawget(_G, "Minimap")
	if not (d and mm and mm:IsVisible()) then return false end
	local lst = N.Ajuste("nav.minimapRoute") ~= false and caminos() or nil
	local Cl = N.Cliente
	local c, px, py
	if lst and Cl and Cl.PosicionJugador then c, px, py = M.MiMundo() end
	c, px, py = num(c), num(px), num(py)
	if not (lst and c and px and py) then
		if d.uL + d.uP > 0 then empezar(d) terminar(d) end
		MM.ultimo.c = nil
		return false
	end
	local Pn = N.Pines
	local radio, giro, cuadrado = Pn.VistaMinimapa()
	local mitad = (mm:GetWidth() or 140) / 2
	local u = MM.ultimo
	local dx0, dy0 = (u.x or 0) - px, (u.y or 0) - py
	if not forzar and u.c == c and dx0 * dx0 + dy0 * dy0 < MOVIDO2 and u.giro == giro and u.radio == radio
		and u.mitad == mitad and u.lst == lst and u.n == #lst and u.primero == lst[1] then
		return false
	end
	u.c, u.x, u.y, u.giro, u.radio, u.mitad, u.lst, u.n, u.primero = c, px, py, giro, radio, mitad, lst, #lst, lst[1]
	recolorear()
	local puntos = conPuntos()
	local escala = (tonumber(N.Ajuste("nav.minimapRouteSize")) or 1)
		* (tonumber(N.Ajuste(puntos and "nav.minimapDotsSize" or "nav.minimapLineSize")) or (puntos and 0.8 or 0.5))
	local ancho = max(1, grosor() * escala)
	local alfaMini = max(0, min(1, tonumber(N.Ajuste("nav.minimapRouteAlpha")) or 1))
	local r = mitad - 2
	local alcance = radio * (cuadrado and 1.42 or 1) + 60
	local alcance2 = alcance * alcance
	empezar(d)
	local desde = avance(lst)
	sinHuecos()
	hueco(0, 0, HUECO_YO)
	do
		local u = lst[#lst]
		if u and u.n > 0 and u.c[u.n] == c then
			local mx, my = Pn.Proyectar(u.x[u.n] - px, u.y[u.n] - py, giro, radio, mitad, giro ~= nil, cuadrado, nil)
			hueco(mx, my, HUECO_META)
		end
	end
	for n, path in ipairs(lst) do
		local col = paleta[path.kind] or paleta.walk
		local alfa = (path.later and 0.6 or (path.buscando and 0.45 or 1)) * alfaMini
		local cs, xs, ys = path.c, path.x, path.y
		local resto = 0
		local i0 = 2
		-- 1.5.1 (visual): lo ya caminado no se dibuja; de ti (el centro) al punto que sigue.
		if n == 1 and desde and cs[desde] == c then
			local bx, by = Pn.Proyectar(xs[desde] - px, ys[desde] - py, giro, radio, mitad, giro ~= nil, cuadrado, nil)
			local a1, b1, a2, b2 = recortar(0, 0, bx, by, r, cuadrado)
			if a1 then resto = pedazo(d, "CENTER", a1, b1, a2, b2, col, ancho, alfa, fondo, puntos, resto) end
			i0 = desde + 1
		end
		for i = i0, path.n do
			if cs[i] == c and cs[i - 1] == c then
				local an, aw = xs[i - 1] - px, ys[i - 1] - py
				local bn, bw = xs[i] - px, ys[i] - py
				-- Un pedazo lejos de las dos puntas puede cruzar la vista: se mira su punto más cercano.
				local lejos = an * an + aw * aw > alcance2 and bn * bn + bw * bw > alcance2
				if lejos then
					local sx, sy = bn - an, bw - aw
					local l2 = sx * sx + sy * sy
					local t = l2 > 0 and max(0, min(1, -(an * sx + aw * sy) / l2)) or 0
					local qn, qw = an + sx * t, aw + sy * t
					lejos = qn * qn + qw * qw > alcance2
				end
				if not lejos then
					local x1, y1 = Pn.Proyectar(an, aw, giro, radio, mitad, giro ~= nil, cuadrado, nil)
					local x2, y2 = Pn.Proyectar(bn, bw, giro, radio, mitad, giro ~= nil, cuadrado, nil)
					local a1, b1, a2, b2 = recortar(x1, y1, x2, y2, r, cuadrado)
					if a1 then resto = pedazo(d, "CENTER", a1, b1, a2, b2, col, ancho, alfa, fondo, puntos, resto) end
				end
			end
		end
	end
	terminar(d)
	return true
end

local motor, quieto, acumulado = nil, 0, 0
local function despertar()
	if motor and not motor:IsShown() then
		quieto, acumulado = 0, 0
		motor:Show()
	end
end

local function instalarMini()
	local mm = rawget(_G, "Minimap")
	if MM.trazo or not mm then return end
	MM.trazo = nuevoTrazo(mm)
	MM.trazo:SetFrameLevel((mm:GetFrameLevel() or 1) + 1)
	motor = CreateFrame("Frame", nil, N.Capa)
	motor:Hide()
	motor:SetScript("OnUpdate", N.Protegido(function(self, t)
		acumulado = acumulado + (t or 0)
		if acumulado < INTERVALO then return end
		local paso = acumulado
		acumulado = 0
		if dibujarMini(false) then
			quieto = 0
		else
			quieto = quieto + paso
			if quieto >= DORMIR then self:Hide() end
		end
	end))
	for _, ev in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STARTED_TURNING", "MINIMAP_UPDATE_ZOOM",
		"ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
		N.Evento(ev, despertar)
	end
	-- Mientras haya ruta, un vistazo cada medio segundo (la ruta cambia sin que te muevas).
	-- 1.5.6 (R5, C1): despierta al motor solo si algo cambió (la ruta, o te movieron sin
	-- caminar: un barco, un elevador); antes lo despertaba siempre y redibujaba en reposo.
	N.Cada("mundo.lineaJuego", 0.5, function()
		local lst = caminos()
		local u = MM.ultimo
		if not lst then
			if u.c ~= nil then despertar() end
			return
		end
		if u.c == nil or u.lst ~= lst or u.n ~= #lst or u.primero ~= lst[1] then
			despertar()
			return
		end
		local Cl = N.Cliente
		local c, x, y
		if Cl and Cl.PosicionJugador then c, x, y = M.MiMundo() end
		c, x, y = num(c), num(x), num(y)
		if c ~= u.c or (x and y and u.x and u.y and (x - u.x) ^ 2 + (y - u.y) ^ 2 >= MOVIDO2) then despertar() end
	end)
	despertar()
end

---------------------------------------------------------------------------
function Lj.Redibujar()
	paletaVista = nil -- (1.5.7: un ajuste o el estilo cambió: los colores se releen)
	W.sucio = true
	MM.ultimo.c = nil
	despertar()
	if W.vista and W.vista.shown then
		W.sucio = false
		dibujarMundo()
	end
	-- 1.5.8 (integración): el minimapa también en el mismo cuadro. Antes solo despertaba a su motor, que
	-- dibuja cada 1/15 s: en ese rato la flecha ya seguía el camino nuevo y el minimapa el de antes
	-- (prueba_158_barco: «el minimapa no dibuja lo que sigue la flecha» en 1 de 30 muestras, a veces).
	if MM.trazo then
		acumulado = 0
		dibujarMini(true)
	end
end
function Lj.Mundo() return W.trazo end
function Lj.Mini() return MM.trazo end
function Lj._DibujarMini(forzar) return dibujarMini(forzar) end
function Lj._DibujarMundo() return dibujarMundo() end
function Lj._Instalar(mapa)
	if mapa then W.vista, W.trazo = nil, nil end
	instalarMundo(mapa)
	instalarMini()
end

N.AlConectar(function()
	if not instalarMundo() then
		local function alCargar(_, nombre)
			if nombre == "Blizzard_WorldMap" and instalarMundo() then N.QuitarEvento("ADDON_LOADED", alCargar) end
		end
		N.Evento("ADDON_LOADED", alCargar)
	end
	instalarMini()
end)

local AJUSTES = {
	["nav.routeLines"] = true, ["nav.lineStyle"] = true, ["nav.lineWidth"] = true, ["nav.dotColor"] = true,
	["nav.minimapRoute"] = true, ["nav.minimapRouteAlpha"] = true, ["nav.minimapRouteSize"] = true,
	["nav.minimapLineSize"] = true, ["nav.minimapDotsSize"] = true, nav = true, [""] = true,
}
N.Escuchar("SETTING_CHANGED", function(ruta) if AJUSTES[ruta or ""] then Lj.Redibujar() end end)
N.Escuchar("ALFA_VIAJE_RUTA", function() Lj.Redibujar() end)
-- 1.5.8 (una sola verdad): la flecha tiene otro camino: el mapa del juego y el minimapa lo dibujan ya
-- (antes se quedaban con el primero de la caminata: la red de los bots, 29 982 yd).
N.Escuchar("ALFA_VIAJE_CAMINO", function() Lj.Redibujar() end)
N.Escuchar("WAYPOINT_CHANGED", function() Lj.Redibujar() end)
N.Escuchar("ALFA_HIDDEN", function() Lj.Redibujar() end)
if K and K.AlCambiarEstilo then K.AlCambiarEstilo(function() Lj.Redibujar() end) end
