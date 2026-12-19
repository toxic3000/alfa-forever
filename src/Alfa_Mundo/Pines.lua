-- Alfa - Mundo: los pines propios de Alfa (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- N.Pines (= AlfaMundo.Pines): las capas de íconos de Alfa en el mapa del juego,
-- en el minimapa y en el mapa de Alfa (Marcas.lua las lee por nombre), escritas
-- de cero para dejar las del motor (Alfa.Pins). Todo con marcos propios, hechos
-- con N.MarcoBajo: nada de la reserva de pines del mapa del juego
-- (AcquirePin), ningún proveedor de datos y ningún método del mapa que escriba.
-- El mapa del juego solo se lee (GetMapID, GetCanvas, GetCanvasScale,
-- GetCanvasZoomPercent, GetGlobalPinScale, GetGlobalAlpha y el nivel de marco
-- de sus pines): un valor de un addon en sus tablas mancha el código seguro que
-- lo recorre al abrirlo y cerrarlo con la interfaz de mando.
--
--   Pn.Capa(nombre, pines, op)      pone (o cambia) una capa. op = {
--       mundo = true (mapa del juego), minimapa = true, tipoMinimo = nil
--       (Enum.UIMapType: solo en mapas así de chicos o más), escala = 1 }
--       (también entiende world, minimap, minMapType y scale del motor)
--       borde = true (o edge): en el minimapa, lo de lejos se pega a la orilla
--   Pn.Limpiar(nombre)  Pn.Visible(nombre, si)  Pn.EsVisible(nombre) -> bool
--   Pn.Lista(nombre) -> pines | nil   Pn.Version(nombre) -> n   Pn.Capas() -> { nombre, ... }
--   Pn.AlCambiar(fn)                fn(nombre) cuando una capa cambia, se muestra o se oculta
--   Pn.AlPoner(fn)                  fn(nombre, pines) antes de guardar cada capa (DistanciaPines)
--   Pn.Mundo(p) -> c, wx, wy        dónde está un pin, en yardas del mundo
--   Pn.Proyectar(dNorte, dOeste, giro, radio, mitad, rotar, cuadrado, limite) -> x, y, recortado
--       del jugador a un punto (yardas) en píxeles desde el centro del minimapa
--   Pn.VistaMinimapa() -> radio (yd), giro (rad | nil si el norte va arriba), cuadrado
--   Pn.Vista(mapa, fn) -> vista     la vista de un mapa del juego (WorldMapFrame), compartida;
--       fn(vista, que, transcurrido), que: "show" "map" "size" "scale" "alpha" "hide" "tick";
--       vista.canvas, .frame, .shown, .mapID, .width, .height, .scale, .zoom, .pinScale, .alpha;
--       vista:Level(tipo), vista:PinScale(lejos, cerca)
--   Pn.Construir(f)  Pn.Vestir(f, p, tam, lado, nivel)   el aspecto de un pin (lo usa Marcas.lua)
--   1.5.4: op.enlaces = "vuelta" | "camino": una línea de cada pin al que sigue (la vuelta
--       cierra del último al primero), bajo los pines, en el mapa del juego y en el de Alfa;
--       p.enlaceFuerte: el tramo que llega a ese pin va entero (los demás, más suaves).
--       Pn.Enlaces(nombre) -> "vuelta" | "camino" | nil.
--   1.5.5: la línea también en el minimapa (recortada a su orilla; se rehace solo si te
--       moviste un píxel, giró, cambió el zoom o una capa: MM.trazo.trazos) y en el mapa del
--       juego de una zona vecina o del continente, recortada a la orilla del mapa
--       (Pn.RecortarCaja, Pn.RecortarCirculo).
--
-- Un pin: { map, x, y, f } (f = "e": marco Era) o { c, wx, wy }, y icon ("map:<glifo>" o una
-- textura), size, minimapSize, color = { r, g, b, a }, tooltip (texto o fn(tip)),
-- onClick(boton, dueno), priority, text, badge, ring, glow, medal, state ("dim" | "focus"),
-- backdrop, label, etiqueta, rumbo (como los del motor: Marcas.lua los dibuja igual).
--
-- Costo: la posición de cada pin en el mundo se calcula una vez por versión de su capa;
-- la del mapa a la vista, una vez por mapa. El mapa del juego se pinta al abrirse, al
-- cambiar de mapa o una capa (unos pocos por cuadro); el minimapa solo mientras te
-- mueves, giras o cambia el zoom (30 veces por segundo como mucho, y se duerme quieto).

local _, M = ...
local N = AlfaNucleo

local type, pairs, ipairs, pcall, tonumber, tostring = type, pairs, ipairs, pcall, tonumber, tostring
local sqrt, sin, cos, abs, max, min, floor = math.sqrt, math.sin, math.cos, math.abs, math.max, math.min, math.floor

local Pn = {}
N.Pines = Pn
M.Pines = Pn
if type(AlfaMundo) == "table" then AlfaMundo.Pines = Pn end -- (AlfaMundo: Capas.lua)

local MAPA = "Interface\\AddOns\\Alfa\\Media\\Map\\"
local NAV = "Interface\\AddOns\\Alfa\\Media\\Nav\\"
local FLECHA = "Interface\\Minimap\\MinimapArrow"
local MEDALLAS = { alfa = MAPA .. "medallion-alfa", halo = MAPA .. "medallion-halo", hearth = MAPA .. "medallion-hearth" }
Pn.MEDIA_MAPA, Pn.MEDIA_NAV = MAPA, NAV

local MAX_MUNDO = 300        -- pines a la vez en el mapa del juego
local CREAR_POR_CUADRO = 60
local MAX_MINI = 120
local NIVEL_MUNDO = "PIN_FRAME_LEVEL_AREA_POI"
local ZOOM_MUNDO = { 0.7, 0.9 } -- tamaño de un pin en el mapa del juego, lejos y cerca (como los del juego)
local INTERVALO_MINI, DORMIR_MINI, VIGIA_MINI = 1 / 30, 0.4, 0.5
local FLECHA_MINI = 9         -- px: el disco de tu flecha en el centro del minimapa
-- Diámetro (yardas) de la vista del minimapa por zoom, si el juego no da C_Minimap.GetViewRadius.
local AFUERA = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 }
local ADENTRO = { [0] = 300, 240, 180, 120, 80, 50 }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function num(v) return N.LeerNumero(v) end

---------------------------------------------------------------------------
-- Las capas
---------------------------------------------------------------------------
local capas, orden, ocultas = {}, {}, {}
local oyentes, alPoner = {}, {}
local refrescarMundo, refrescarMini -- (más abajo)

local function avisar(nombre)
	for _, fn in ipairs(oyentes) do
		local ok, err = pcall(fn, nombre)
		if not ok then N.Error(err) end
	end
	if refrescarMundo then refrescarMundo() end
	if refrescarMini then refrescarMini() end
end

function Pn.AlCambiar(fn) if type(fn) == "function" then oyentes[#oyentes + 1] = fn end end
function Pn.AlPoner(fn) if type(fn) == "function" then alPoner[#alPoner + 1] = fn end end

local function si(a, b, fabrica)
	if a ~= nil then return a ~= false end
	if b ~= nil then return b ~= false end
	return fabrica
end

function Pn.Capa(nombre, pines, op)
	if type(nombre) ~= "string" then return end
	pines = type(pines) == "table" and pines or {}
	op = type(op) == "table" and op or {}
	for _, fn in ipairs(alPoner) do pcall(fn, nombre, pines) end
	local c = capas[nombre]
	if not c then
		c = { nombre = nombre, version = 0 }
		capas[nombre] = c
		orden[#orden + 1] = nombre
	end
	local mundo, minimapa = si(op.mundo, op.world, true), si(op.minimapa, op.minimap, true)
	local tipoMinimo, escala = tonumber(op.tipoMinimo or op.minMapType), tonumber(op.escala or op.scale) or 1
	-- 1.5.0: borde = en el minimapa, lo que queda lejos se pega a la orilla (el destino)
	local borde = si(op.borde, op.edge, false)
	-- 1.5.4: enlaces = "vuelta" (del último vuelve al primero) | "camino": una línea de un pin
	-- al que sigue, bajo los pines, en el mapa del juego y en el de Alfa (Marcas.lua).
	local enlaces = (op.enlaces == "vuelta" or op.enlaces == "camino") and op.enlaces or nil
	-- 1.5.6 (R5): vacía otra vez, como estaba: nada que avisar ni que rehacer (la manada
	-- publicaba sus capas vacías cada segundo y el mapa de Alfa abierto se recolocaba entero).
	if #pines == 0 and c.pines and #c.pines == 0 and c.mundo == mundo and c.minimapa == minimapa
		and c.tipoMinimo == tipoMinimo and c.escala == escala and c.borde == borde and c.enlaces == enlaces then
		return
	end
	c.pines = pines
	c.mundo, c.minimapa, c.tipoMinimo, c.escala, c.borde, c.enlaces = mundo, minimapa, tipoMinimo, escala, borde, enlaces
	c.wc, c.wx, c.wy = {}, {}, {}   -- dónde está cada pin en el mundo (false: no se supo)
	c.enMapa = nil                    -- { mapa, x = {}, y = {} } del mapa del juego a la vista
	c.cuentas = nil                   -- 1.7.9 (mejora 70): mapa -> cuántos caen ahí (Pn.Cuenta)
	c.version = c.version + 1
	avisar(nombre)
end

function Pn.Limpiar(nombre)
	if not capas[nombre] then return end
	capas[nombre] = nil
	for i = #orden, 1, -1 do
		if orden[i] == nombre then table.remove(orden, i) end
	end
	avisar(nombre)
end

function Pn.Visible(nombre, visible)
	local ahora = not visible or nil
	if ocultas[nombre] == ahora then return end
	ocultas[nombre] = ahora
	avisar(nombre)
end

function Pn.EsVisible(nombre) return capas[nombre] ~= nil and not ocultas[nombre] end
-- 1.5.1: si la capa sale en el minimapa (nil: no existe).
function Pn.EnMinimapa(nombre) local c = capas[nombre] if not c then return nil end return c.minimapa and true or false end
function Pn.Lista(nombre) local c = capas[nombre] return c and c.pines or nil end
function Pn.Version(nombre) local c = capas[nombre] return c and c.version or 0 end
function Pn.Enlaces(nombre) local c = capas[nombre] return c and c.enlaces or nil end -- 1.5.4
function Pn.Capas()
	local out = {}
	for i, n in ipairs(orden) do out[i] = n end
	return out
end

-- Dónde está un pin en el mundo: c, wx (norte), wy (oeste) | nil.
function Pn.Mundo(p)
	if type(p) ~= "table" then return nil end
	local c, wx, wy = tonumber(p.c), tonumber(p.wx), tonumber(p.wy)
	if c and wx and wy then return c, wx, wy end
	local mapa, x, y = tonumber(p.map), tonumber(p.x), tonumber(p.y)
	local Cl = N.Cliente
	if not (mapa and x and y and Cl and Cl.MapaAMundo) then return nil end
	local ok, c2, x2, y2 = pcall(Cl.MapaAMundo, mapa, x, y, p.f)
	if not ok then return nil end
	c2, x2, y2 = num(c2), num(x2), num(y2)
	if not (c2 and x2 and y2) then return nil end
	return c2, x2, y2
end

-- El punto i de la capa en el mundo (una vez por versión; lo que aún no se pudo, se vuelve a probar).
local function enMundo(c, i)
	local wc = c.wc[i]
	if wc == nil then
		local a, b, d = Pn.Mundo(c.pines[i])
		if a then
			c.wc[i], c.wx[i], c.wy[i] = a, b, d
		else
			return nil
		end
		wc = a
	end
	if not wc then return nil end
	return wc, c.wx[i], c.wy[i]
end

---------------------------------------------------------------------------
-- El aspecto de un pin (medalla y glifo, o ícono): el mismo en los tres mapas
---------------------------------------------------------------------------
local function color(nombre, alfa)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, nombre)
		if ok and type(r) == "number" then return r, g, b, alfa or 1 end
	end
	return 1, 1, 1, alfa or 1
end

local function rgba(c)
	if type(c) == "table" then return c[1] or c.r or 1, c[2] or c.g or 1, c[3] or c.b or 1, c[4] or c.a or 1 end
	local K = N.Kit
	if K and type(K.Acento) == "function" then
		local ok, r, g, b = pcall(K.Acento)
		if ok and type(r) == "number" then return r, g, b, 1 end
	end
	return 0.9, 0.73, 0.4, 1
end

-- La medalla bajo cada glifo (nav.mapIcons, el ajuste de siempre): nil = sin medalla.
function Pn.Medalla()
	local v = N.Ajuste("nav.mapIcons")
	if v == "bare" then return nil end
	return MEDALLAS[v] or MEDALLAS.alfa
end

local function ladoPar(v) return max(2, 2 * floor(v / 2 + 0.5)) end

local function letra(fs, rol, alto)
	local K = N.Kit
	if K and type(K.PonerCara) == "function" and type(K.Letra) == "function" then
		K.PonerCara(fs, (K.Letra(rol)), alto, "OUTLINE")
	else
		fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", alto, "OUTLINE")
	end
end

-- Las texturas y textos de un pin, una vez por marco.
-- 1.5.6 (R5): solo el fondo y el ícono nacen con el pin; el brillo, el aro, el
-- texto, la insignia, la flechita y el nombre, la primera vez que un pin los usa
-- (Pn.Parte). Antes cada pin nacía con 8 piezas: abrir el mapa de Alfa creaba
-- ~2 850 de golpe y la mayoría nunca se veía. Quien las lea mira si existen
-- (f.nombre and f.nombre:IsShown()).
local CREAR = {
	brillo = function(f)
		local t = f:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(MAPA .. "glow")
		t:SetPoint("CENTER")
		return t
	end,
	aro = function(f)
		local t = f:CreateTexture(nil, "OVERLAY", nil, 0)
		t:SetTexture(NAV .. "ring")
		t:SetPoint("CENTER")
		return t
	end,
	-- La flechita de una salida de zona (`rumbo`, radianes: 0 = arriba).
	rumbo = function(f)
		local t = f:CreateTexture(nil, "OVERLAY", nil, 1)
		t:SetTexture(FLECHA)
		return t
	end,
	-- Los textos nacen con una letra: un SetText sobre un texto sin letra es
	-- un error de Lua ("Font not set"). Al pintar el pin se pone la del estilo.
	texto = function(f)
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", 0, 0)
		return fs
	end,
	-- La insignia (`badge`): un número o el «?» de un vuelo que aún no conoces.
	insignia = function(f)
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("CENTER", f, "TOPRIGHT", -1, -1)
		return fs
	end,
	-- El nombre de una salida o un portal (`etiqueta`), bajo el pin (lo muestra Marcas.lua).
	nombre = function(f)
		local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetPoint("TOP", f, "BOTTOM", 0, -1)
		fs:Hide()
		return fs
	end,
}
local TEXTOS = { texto = true, insignia = true, nombre = true }

-- La pieza `k` del pin, creada la primera vez (los textos, sobre las texturas).
local function parte(f, k)
	local x = f[k]
	if x then return x end
	x = CREAR[k](f)
	if TEXTOS[k] and x.SetDrawLayer then x:SetDrawLayer("OVERLAY", 2) end
	f[k] = x
	return x
end
Pn.Parte = parte

local function esconder(f, k)
	local x = f[k]
	if x and x:IsShown() then x:Hide() end
end

function Pn.Construir(f)
	f.fondo = f:CreateTexture(nil, "BORDER")
	f.fondo:SetPoint("CENTER")
	f.icono = f:CreateTexture(nil, "ARTWORK")
	f.icono:SetPoint("CENTER")
	return f
end

-- Viste el marco f (de Pn.Construir) como el pin p a tam unidades. lado(v): el
-- tamaño de una textura (Marcas.lua lo pasa a píxeles enteros); nivel: el nivel de
-- marco base (la prioridad lo sube).
function Pn.Vestir(f, p, tam, lado, nivel)
	lado = lado or ladoPar
	local r, g, b, a = rgba(p.color)
	if p.state == "dim" then a = a * 0.6 end
	if p.state == "focus" then tam = tam * 1.3 end
	f.amTam = tam
	local icono = type(p.icon) == "string" and p.icon or nil
	local marca = icono and icono:match("^map:(.+)$")
	-- (1.5.6: el brillo solo existe si algún pin lo pidió; tamaño y color, solo si se ve)
	local brillo = p.glow and parte(f, "brillo") or nil
	if brillo then brillo:Show() else esconder(f, "brillo") end
	if marca then
		local m = p.medal ~= false and Pn.Medalla() or nil
		local medal = lado(tam * 1.4)
		f:SetSize(medal, medal)
		f.fondo:SetTexture(m)
		f.fondo:SetSize(medal, medal)
		f.fondo:SetVertexColor(1, 1, 1, a)
		f.fondo:SetShown(m ~= nil)
		f.icono:SetTexture(MAPA .. "icon-" .. marca)
		f.icono:SetSize(lado(tam * 27 / 24), lado(tam * 27 / 24))
		f.icono:SetVertexColor(r, g, b, a)
		if brillo then brillo:SetSize(lado(medal * 2.3), lado(medal * 2.3)) end
	else
		tam = lado(tam)
		f:SetSize(tam, tam)
		if icono then
			local ruta = icono:find("[\\/]") and icono or (NAV .. icono)
			f.icono:SetTexture(ruta)
			f.icono:SetSize(tam, tam)
			f.icono:SetVertexColor(r, g, b, a)
			f.fondo:SetTexture(NAV .. "pin-fill")
			f.fondo:SetSize(lado(tam * 1.2), lado(tam * 1.2))
			f.fondo:SetVertexColor(color("scrim", 0.55 * a))
			f.fondo:SetShown(p.backdrop and true or false)
		else
			f.fondo:SetTexture(NAV .. "pin-fill")
			f.fondo:SetSize(tam, tam)
			f.fondo:SetVertexColor(r, g, b, a)
			f.fondo:Show()
			f.icono:SetTexture(NAV .. "pin")
			f.icono:SetSize(tam, tam)
			f.icono:SetVertexColor(1, 1, 1, a)
		end
		if brillo then brillo:SetSize(lado(tam * 1.8), lado(tam * 1.8)) end
	end
	if brillo then brillo:SetVertexColor(r, g, b, 0.5) end
	-- El aro fino de color (los marcadores): `ring = { r, g, b, a }`.
	if type(p.ring) == "table" then
		local aro = parte(f, "aro")
		local ar, ag, ab, aa = rgba(p.ring)
		aro:SetSize(lado(tam * 1.3), lado(tam * 1.3))
		aro:SetVertexColor(ar, ag, ab, aa)
		aro:Show()
	else
		esconder(f, "aro")
	end
	if p.text then
		local texto = parte(f, "texto")
		letra(texto, "number", max(8, tam * 0.6))
		texto:SetText(p.text)
		texto:SetTextColor(1, 1, 1, a)
		texto:Show()
	else
		esconder(f, "texto")
	end
	if type(p.rumbo) == "number" then
		local rumbo = parte(f, "rumbo")
		local d = tam * 0.95
		rumbo:SetSize(tam * 0.95, tam * 0.95)
		rumbo:ClearAllPoints()
		rumbo:SetPoint("CENTER", f, "CENTER", -sin(p.rumbo) * d, cos(p.rumbo) * d)
		if rumbo.SetRotation then rumbo:SetRotation(p.rumbo) end
		rumbo:SetVertexColor(r, g, b, a)
		rumbo:Show()
	else
		esconder(f, "rumbo")
	end
	if type(p.etiqueta) == "string" then
		local nombre = parte(f, "nombre")
		letra(nombre, "label", max(9, floor(tam * 0.7 + 0.5)))
		nombre:SetText(p.etiqueta)
		nombre:SetTextColor(color("text", a))
	else
		esconder(f, "nombre")
	end
	if p.badge ~= nil then
		local insignia = parte(f, "insignia")
		letra(insignia, "number", max(8, floor(tam * 0.62 + 0.5)))
		insignia:SetText(tostring(p.badge))
		insignia:SetTextColor(r, g, b, a)
		insignia:Show()
	else
		esconder(f, "insignia")
	end
	if nivel then f:SetFrameLevel(nivel + (tonumber(p.priority) and min(40, floor(p.priority / 3)) or 1) + 2) end
end

local function cuadro(dueno, p)
	local tip = p and p.tooltip
	if not (tip and GameTooltip) then return end
	GameTooltip:SetOwner(dueno, "ANCHOR_RIGHT")
	if type(tip) == "function" then
		-- (1.5.0: el pin va de segundo: un cuadro puede ser una función para todos)
		local ok, err = pcall(tip, GameTooltip, p)
		if not ok then N.Error(err) end
	else
		GameTooltip:SetText(tostring(tip))
	end
	GameTooltip:Show()
end

local function clic(p, boton, dueno)
	if not (p and type(p.onClick) == "function") then return end
	local ok, err = pcall(p.onClick, boton, dueno)
	if not ok then N.Error(err) end
end

local function soltarCuadro(f)
	if GameTooltip and GameTooltip:GetOwner() == f then GameTooltip:Hide() end
end

---------------------------------------------------------------------------
-- La vista de un mapa del juego (solo lecturas; ver la cabecera)
---------------------------------------------------------------------------
local vistas = {}
local Vista = {}
Vista.__index = Vista

local function repartir(v, que, transcurrido)
	local lista, mudos = v.oyentes, v.mudos
	if que == "show" then for k in pairs(mudos) do mudos[k] = nil end end
	for i = 1, #lista do
		local fn = lista[i]
		if not mudos[fn] then
			local ok, err = pcall(fn, v, que, transcurrido)
			if not ok then
				-- Uno que falla calla hasta la próxima vez que se abre el mapa: cada
				-- cuadro, un error sería una cascada de ventanas de error.
				mudos[fn] = true
				if N.AnotarError then pcall(N.AnotarError, err) end
				N.Error(err)
			end
		end
	end
end

local function leer(v)
	local mapa, lienzo = v.map, v.canvas
	local id = mapa:GetMapID()
	local w, h = lienzo:GetWidth() or 0, lienzo:GetHeight() or 0
	local s = mapa.GetCanvasScale and mapa:GetCanvasScale() or 1
	if not s or s <= 0 then s = 1 end
	local z = 0
	if mapa.GetCanvasZoomPercent and (not mapa.HasZoomLevels or mapa:HasZoomLevels()) then
		z = mapa:GetCanvasZoomPercent() or 0
		z = max(0, min(1, z))
	end
	local ps = mapa.GetGlobalPinScale and mapa:GetGlobalPinScale() or 1
	local al = mapa.GetGlobalAlpha and mapa:GetGlobalAlpha() or 1
	return id, w, h, s, z, ps, al
end

local function actualizar(v, transcurrido)
	local id, w, h, s, z, ps, al = leer(v)
	local primera = not v.shown
	local otroMapa = id ~= v.mapID
	local tamano = w ~= v.width or h ~= v.height
	local escala = s ~= v.scale or z ~= v.zoom or ps ~= v.pinScale
	local alfa = al ~= v.alpha
	v.mapID, v.width, v.height, v.scale, v.zoom, v.pinScale, v.alpha = id, w, h, s, z, ps, al
	if primera then
		v.shown = true
		repartir(v, "show")
	elseif otroMapa then
		repartir(v, "map")
	else
		if tamano then repartir(v, "size") end
		if escala then repartir(v, "scale") end
		if alfa then repartir(v, "alpha") end
	end
	if transcurrido then repartir(v, "tick", transcurrido) end
end

function Vista:Level(tipo)
	local mapa = self.map
	local niveles = mapa.GetPinFrameLevelsManager and mapa:GetPinFrameLevelsManager()
	local n = niveles and niveles.GetValidFrameLevel and niveles:GetValidFrameLevel(tipo)
	return n or self.canvas:GetFrameLevel() + 1
end

-- La escala de un pin del juego con SetScalingLimits(1, lejos, cerca): igual en la
-- pantalla, lejos con el mapa alejado y cerca con el mapa encima.
function Vista:PinScale(lejos, cerca)
	return (lejos + (cerca - lejos) * (self.zoom or 0)) * (self.pinScale or 1) / (self.scale or 1)
end

function Pn.Vista(mapa, fn)
	local v = vistas[mapa]
	if not v then
		if not (type(mapa) == "table" and mapa.GetMapID and mapa.GetCanvas) then return nil end
		local lienzo = mapa:GetCanvas()
		if not lienzo then return nil end
		v = setmetatable({ map = mapa, canvas = lienzo, shown = false, oyentes = {}, mudos = {} }, Vista)
		-- Un marco propio sobre el lienzo: el juego no actualiza los hijos de un
		-- mapa cerrado, así que su OnUpdate solo corre con el mapa abierto.
		local f = N.MarcoBajo("Frame", nil, lienzo)
		f:SetScript("OnUpdate", N.Protegido(function(_, t) actualizar(v, t or 0) end))
		f:SetScript("OnHide", function()
			if not v.shown then return end
			v.shown = false
			repartir(v, "hide")
		end)
		f:SetShown(not N.Oculto())
		v.frame = f
		vistas[mapa] = v
	end
	if fn then v.oyentes[#v.oyentes + 1] = fn end
	return v
end

N.Escuchar("ALFA_HIDDEN", function(oculto)
	for _, v in pairs(vistas) do v.frame:SetShown(not oculto) end
end)

---------------------------------------------------------------------------
-- El mapa del juego
---------------------------------------------------------------------------
local W = { pines = {}, usados = 0, lista = {}, n = 0, pintado = 0, sucio = true }
local raton, presionado, botonPresionado
local pasarPendiente = false

local function pasarDerecho(f)
	-- (SetPassThroughButtons no se puede en combate: se deja para después)
	if enCombate() then
		pasarPendiente = true
		return
	end
	if f.SetPassThroughButtons then pcall(f.SetPassThroughButtons, f, "RightButton") end
	f.amPasa = true
end

local function alEntrarMundo(self)
	raton = self
	cuadro(self, self.amPin)
end

local function alSalirMundo(self)
	if raton == self then raton = nil end
	soltarCuadro(self)
end

-- Un pin del mapa del juego: un marco sin OnMouseDown ni OnMouseUp (la interfaz
-- de mando toma por botón a quien los tenga); el clic se lee de GLOBAL_MOUSE_*.
local function pinMundo(k)
	local f = W.pines[k]
	if f then return f end
	f = N.MarcoBajo("Frame", nil, W.vista.frame)
	Pn.Construir(f)
	f:SetScript("OnEnter", alEntrarMundo)
	f:SetScript("OnLeave", alSalirMundo)
	f:EnableMouse(true)
	pasarDerecho(f)
	W.pines[k] = f
	return f
end

local function salirDePelea()
	if not pasarPendiente then return end
	pasarPendiente = false
	for _, f in ipairs(W.pines) do
		if not f.amPasa then pasarDerecho(f) end
	end
end
N.Evento("PLAYER_REGEN_ENABLED", salirDePelea)
-- 1.6.2: sin el fin de la pelea, los pines nuevos se quedaban sin su clic hasta recargar
if N.Destrabar then N.Destrabar("mapa.pines", function() return pasarPendiente end, salirDePelea) end

N.Evento("GLOBAL_MOUSE_DOWN", function(_, boton)
	if boton == "RightButton" then return end
	presionado, botonPresionado = raton, boton
end)
N.Evento("GLOBAL_MOUSE_UP", function(_, boton)
	local f = presionado
	presionado = nil
	if not (f and f == raton and boton == botonPresionado and f:IsVisible()) then return end
	clic(f.amPin, boton, f)
end)

local function tipoDeMapa(id)
	local C = C_Map
	if not (C and C.GetMapInfo) then return nil end
	local ok, info = pcall(C.GetMapInfo, id)
	return ok and type(info) == "table" and tonumber(info.mapType) or nil
end

-- Los pines de la capa c en el mapa id: x[i], y[i] en 0-100 (false: no cae ahí).
local function enMapa(c, id)
	local e = c.enMapa
	if e and e.mapa == id then return e end
	-- (1.5.5: rx, ry = dónde cae aunque sea fuera del mapa: la línea de una capa con
	-- enlaces cruza también el mapa de una zona vecina, recortada a su orilla)
	e = { mapa = id, x = {}, y = {}, rx = {}, ry = {} }
	local Cl = N.Cliente
	for i, p in ipairs(c.pines) do
		local x, y
		if type(p) == "table" and not p.areaOnly then
			if tonumber(p.map) == id and p.f ~= "e" and tonumber(p.x) and tonumber(p.y) then
				x, y = tonumber(p.x), tonumber(p.y)
			else
				local wc, wx, wy = enMundo(c, i)
				if wc and Cl and Cl.MundoAMapa then
					local ok, a, b = pcall(Cl.MundoAMapa, wc, wx, wy, id)
					if ok then x, y = num(a), num(b) end
				end
			end
		end
		if x and y then e.rx[i], e.ry[i] = x, y else e.rx[i], e.ry[i] = false, false end
		if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
			e.x[i], e.y[i] = x, y
		else
			e.x[i], e.y[i] = false, false
		end
	end
	c.enMapa = e
	return e
end

-- 1.7.9 (mejora 70): cuántos pines de una capa caen en el mapa `mapa` (el panel de capas
-- lo dice junto a cada una). Solo lee: nada se dibuja ni se arma. -> n | nil (la capa no
-- existe, o es tan grande que contarla aquí pesaría: entonces se calla).
-- Se guarda por versión de la capa; si el mapa del juego ya está en ese mapa, usa lo suyo.
local CUENTA_TOPE = 1500
Pn.CUENTA_TOPE = CUENTA_TOPE
function Pn.Cuenta(nombre, mapa)
	local c = capas[nombre]
	mapa = tonumber(mapa)
	if not (c and mapa) then return nil end
	if #c.pines == 0 then return 0 end
	if c.tipoMinimo then
		local tipo = tipoDeMapa(mapa)
		if tipo and tipo < c.tipoMinimo then return 0 end
	end
	c.cuentas = c.cuentas or {}
	local n = c.cuentas[mapa]
	if n then return n end
	local e = c.enMapa
	if not (e and e.mapa == mapa) then
		if #c.pines > CUENTA_TOPE then return nil end
		e = nil
	end
	n = 0
	local Cl = N.Cliente
	for i, p in ipairs(c.pines) do
		if e then
			if e.x[i] then n = n + 1 end
		elseif type(p) == "table" and not p.areaOnly then
			local x, y
			if tonumber(p.map) == mapa and p.f ~= "e" then
				x, y = tonumber(p.x), tonumber(p.y)
			else
				local wc, wx, wy = enMundo(c, i)
				if wc and Cl and Cl.MundoAMapa then
					local ok, a, b = pcall(Cl.MundoAMapa, wc, wx, wy, mapa)
					if ok then x, y = num(a), num(b) end
				end
			end
			if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then n = n + 1 end
		end
	end
	c.cuentas[mapa] = n
	return n
end

-- 1.5.6 (L5): dos capas que marcan lo mismo en el mismo lugar. Un pin de la capa de
-- la izquierda no sale si hay uno de la de la derecha a menos de CERCA_CUBRE yardas:
-- el muelle de maps.docks («Barco a X») y el de rutas.barcos (el mismo muelle con su
-- cuenta atrás, Alfa_Rutas/Barcos.lua) salían encimados en el mapa del juego.
local CUBRE = { ["maps.docks"] = "rutas.barcos" }
local CERCA_CUBRE = 60
Pn.CUBRE = CUBRE

local function cubierto(c, i, otra)
	local wc, wx, wy = enMundo(c, i)
	if not wc then return false end
	local d2 = CERCA_CUBRE * CERCA_CUBRE
	for j = 1, #otra.pines do
		local oc, ox, oy = enMundo(otra, j)
		if oc == wc then
			local dx, dy = ox - wx, oy - wy
			if dx * dx + dy * dy < d2 then return true end
		end
	end
	return false
end
Pn.Cubierto = function(nombre, i)
	local c, o = capas[nombre], capas[CUBRE[nombre] or ""]
	return c and o and cubierto(c, i, o) or false
end

-- 1.5.7 (H7a): lo mismo para lo que otro módulo dibuja por su cuenta (no es una capa de
-- aquí): el tesoro de Recolección (su minimapa y el mapa del juego, Alfa_Recoleccion) no
-- sale si «Tesoros vistos» (rares.treasure, RarosPines.lua) ya tiene uno a menos de
-- CERCA_TESORO yardas, a la vista en esa superficie. Salía el mismo cofre dos veces.
--   Pn.Cubre(nombre, c, wx, wy, donde, radio) -> bool   donde: "minimapa" | "mundo"
--   Pn.Version(CUBRE[nombre]) cambia cuando cambia la capa que cubre (para guardar la respuesta)
CUBRE["recoleccion.tesoros"] = "rares.treasure"
-- 1.7.9 (mejora 41): los raros de RarosPines y los de «Raros de tu zona» (Peligros.lua) son los mismos:
-- si los dos salen, el de rares.rare se esconde bajo el otro.
CUBRE["rares.rare"] = "mundo.raros"
local CERCA_TESORO = 30
Pn.CERCA_TESORO = CERCA_TESORO
local indiceMini -- (más abajo: las celdas de CELDA yardas de cada capa)
function Pn.Cubre(nombre, c, wx, wy, donde, radio)
	local otra = CUBRE[nombre]
	local o = otra and capas[otra]
	if not (o and #o.pines > 0 and not ocultas[otra] and c and wx and wy) then return false end
	if donde == "minimapa" and not o.minimapa then return false end
	if donde == "mundo" and not o.mundo then return false end
	if N.Oculto and N.Oculto() then return false end
	radio = radio or CERCA_TESORO
	local porC = indiceMini(o).celdas[c]
	if not porC then return false end
	local r2 = radio * radio
	local CEL = Pn.CELDA
	local c0, c1 = floor((wx - radio) / CEL), floor((wx + radio) / CEL)
	local r0, r1 = floor((wy - radio) / CEL), floor((wy + radio) / CEL)
	for cx = c0, c1 do
		for cy = r0, r1 do
			local l = porC[(cx + 4096) * 8192 + (cy + 4096)]
			for j = 1, l and #l or 0 do
				local oc, ox, oy = enMundo(o, l[j])
				if oc == c then
					local dx, dy = ox - wx, oy - wy
					if dx * dx + dy * dy < r2 then return true end
				end
			end
		end
	end
	return false
end

local function calcularMundo()
	local v = W.vista
	local lista = W.lista
	local n = 0
	if v and v.shown and not N.Oculto() and v.mapID then
		local tipo = tipoDeMapa(v.mapID)
		for _, nombre in ipairs(orden) do
			local c = capas[nombre]
			if c and c.mundo and not ocultas[nombre] and #c.pines > 0
				and not (c.tipoMinimo and tipo and tipo < c.tipoMinimo) then
				local e = enMapa(c, v.mapID)
				local otra = CUBRE[nombre] and capas[CUBRE[nombre]]
				if not (otra and otra.mundo and not ocultas[CUBRE[nombre]] and #otra.pines > 0) then otra = nil end
				for i, p in ipairs(c.pines) do
					if e.x[i] and n < MAX_MUNDO and not (otra and cubierto(c, i, otra)) then
						n = n + 1
						local l = lista[n]
						if not l then l = {} lista[n] = l end
						l.p, l.x, l.y, l.escala = p, e.x[i], e.y[i], c.escala
					end
				end
			end
		end
	end
	for i = n + 1, #lista do lista[i] = nil end
	W.n, W.pintado = n, 0
end

-- Un pin en el lienzo del mapa: x, y en 0-100 del mapa; s, su escala (el
-- punto se divide por ella: el centro queda donde va aunque el pin crezca).
local function colocarMundo(f, x, y, s)
	local v = W.vista
	local px, py = v.width * x / 100, v.height * y / 100
	f:SetScale(s)
	f:ClearAllPoints()
	f:SetPoint("CENTER", v.canvas, "TOPLEFT", px / s, -py / s)
end

local function ocultarMundoDesde(k)
	for j = k, W.usados do
		local f = W.pines[j]
		if f then
			f:Hide()
			f.amPin = nil
			soltarCuadro(f)
		end
	end
	if k <= W.usados then W.usados = k - 1 end
end

local function pintarMundo()
	local v = W.vista
	local s0 = v:PinScale(ZOOM_MUNDO[1], ZOOM_MUNDO[2])
	local nivel = v:Level(NIVEL_MUNDO)
	local creados = 0
	local k = W.pintado + 1
	while k <= W.n do
		local f = W.pines[k]
		if not f then
			if creados >= CREAR_POR_CUADRO then break end
			f = pinMundo(k)
			creados = creados + 1
		end
		local l = W.lista[k]
		-- 1.5.1 (rendimiento): el mismo pin en el mismo marco ya está vestido (antes, al
		-- cambiar cualquier capa se volvían a vestir hasta 300 pines). Solo se recoloca.
		local ok, err = true, nil
		if not (f.amPin == l.p and f.amNivel == nivel and f:IsShown()) then
			ok, err = pcall(Pn.Vestir, f, l.p, tonumber(l.p.size) or 16, nil, nivel)
		end
		if ok then
			f.amPin, f.amNivel = l.p, nivel
			f:SetAlpha(v.alpha or 1)
			colocarMundo(f, l.x, l.y, s0 * (l.escala or 1))
			f:Show()
		else
			f.amPin = nil
			f:Hide()
			if not W.avisado and geterrorhandler then
				W.avisado = true
				geterrorhandler()(err)
			end
		end
		if k > W.usados then W.usados = k end
		W.pintado = k
		k = k + 1
	end
	if W.pintado >= W.n then ocultarMundoDesde(W.n + 1) end
end

local function reescalarMundo()
	local v = W.vista
	local s0 = v:PinScale(ZOOM_MUNDO[1], ZOOM_MUNDO[2])
	for k = 1, min(W.pintado, W.n) do
		local f, l = W.pines[k], W.lista[k]
		if f and f:IsShown() then colocarMundo(f, l.x, l.y, s0 * (l.escala or 1)) end
	end
end

-- Liang-Barsky: el tramo (x1, y1)-(x2, y2) dentro del rectángulo [a, b] x [c, d].
-- -> x1, y1, x2, y2 recortados | nil si no lo toca
local function recortarCaja(x1, y1, x2, y2, a, b, c, d)
	local t0, t1 = 0, 1
	local dx, dy = x2 - x1, y2 - y1
	local p1, p2, p3, p4 = -dx, dx, -dy, dy
	local q1, q2, q3, q4 = x1 - a, b - x1, y1 - c, d - y1
	local P, Q = { p1, p2, p3, p4 }, { q1, q2, q3, q4 }
	for k = 1, 4 do
		local p, q = P[k], Q[k]
		if p == 0 then
			if q < 0 then return nil end
		else
			local t = q / p
			if p < 0 then
				if t > t1 then return nil elseif t > t0 then t0 = t end
			else
				if t < t0 then return nil elseif t < t1 then t1 = t end
			end
		end
	end
	if t1 - t0 <= 0 then return nil end
	return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1
end
Pn.RecortarCaja = recortarCaja

-- 1.5.5: el tramo dentro de un círculo de radio r con centro en 0, 0 (el minimapa redondo).
local function recortarCirculo(x1, y1, x2, y2, r)
	local dx, dy = x2 - x1, y2 - y1
	local a = dx * dx + dy * dy
	if a <= 0 then return nil end
	local b = 2 * (x1 * dx + y1 * dy)
	local cc = x1 * x1 + y1 * y1 - r * r
	local disc = b * b - 4 * a * cc
	if disc <= 0 then return nil end
	local raiz = sqrt(disc)
	local t0, t1 = max(0, (-b - raiz) / (2 * a)), min(1, (-b + raiz) / (2 * a))
	if t1 - t0 <= 0 then return nil end
	return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1
end
Pn.RecortarCirculo = recortarCirculo

-- 1.5.4: las líneas de las capas con enlaces (op.enlaces), en unidades del lienzo,
-- con su contorno. Se rehacen con los pines (W.sucio) y al cambiar la escala (el grosor).
-- 1.5.5: el tramo se recorta a la orilla del mapa: en el del continente y en el de una
-- zona vecina, la línea sale aunque uno de sus cotos (o los dos) quede fuera.
W.lineas, W.bordes, W.enlaces = {}, {}, 0
local function trazarMundo()
	local v = W.vista
	local n = 0
	if v and v.shown and not N.Oculto() and v.mapID then
		local tipo
		local w, h = v.width or 0, v.height or 0
		local s = (v.scale and v.scale > 0) and v.scale or 1
		for _, nombre in ipairs(orden) do
			local c = capas[nombre]
			local m = c and #c.pines or 0
			if c and c.enlaces and c.mundo and not ocultas[nombre] and m > 1 then
				tipo = tipo or tipoDeMapa(v.mapID) or false
				if not (c.tipoMinimo and tipo and tipo < c.tipoMinimo) then
					local e = enMapa(c, v.mapID)
					local ultimo = c.enlaces == "vuelta" and m > 2 and m or m - 1
					for i = 1, ultimo do
						local j = i % m + 1
						local x1, y1, x2, y2
						if e.rx[i] and e.rx[j] then
							x1, y1, x2, y2 = recortarCaja(e.rx[i], e.ry[i], e.rx[j], e.ry[j], 0, 100, 0, 100)
						end
						if x1 then
							n = n + 1
							if not W.marcoLineas then
								W.marcoLineas = N.MarcoBajo("Frame", nil, v.frame)
								W.marcoLineas:EnableMouse(false)
								W.marcoLineas:SetAllPoints(v.canvas)
							end
							local d = W.marcoLineas
							local l, b = W.lineas[n], W.bordes[n]
							if not l then
								b = d:CreateLine(nil, "ARTWORK", nil, -1)
								l = d:CreateLine(nil, "ARTWORK", nil, 1)
								b:SetColorTexture(1, 1, 1, 1)
								l:SetColorTexture(1, 1, 1, 1)
								W.lineas[n], W.bordes[n] = l, b
							end
							x1, y1, x2, y2 = w * x1 / 100, -h * y1 / 100, w * x2 / 100, -h * y2 / 100
							local p = c.pines[j]
							local r, g, bb = rgba(type(p) == "table" and p.color or nil)
							b:SetThickness(5.5 / s)
							b:SetStartPoint("TOPLEFT", d, x1, y1)
							b:SetEndPoint("TOPLEFT", d, x2, y2)
							b:SetVertexColor(color("scrim", 0.55))
							b:Show()
							l:SetThickness(2.5 / s)
							l:SetStartPoint("TOPLEFT", d, x1, y1)
							l:SetEndPoint("TOPLEFT", d, x2, y2)
							l:SetVertexColor(r, g, bb, type(p) == "table" and p.enlaceFuerte and 1 or 0.6)
							l:Show()
						end
					end
				end
			end
		end
	end
	for k = n + 1, #W.lineas do
		W.lineas[k]:Hide()
		W.bordes[k]:Hide()
	end
	if W.marcoLineas then
		W.marcoLineas:SetFrameLevel(max(1, v and v:Level(NIVEL_MUNDO) or 1))
		W.marcoLineas:SetShown(n > 0)
	end
	W.enlaces = n
end

local function alVerMundo(v, que)
	if que == "tick" then
		if W.sucio then
			W.sucio = false
			calcularMundo()
			trazarMundo()
		end
		if W.pintado < W.n or (W.n == 0 and W.usados > 0) then pintarMundo() end
	elseif que == "show" or que == "map" or que == "size" then
		W.sucio = true
	elseif que == "scale" then
		reescalarMundo()
		if W.enlaces > 0 then trazarMundo() end
	elseif que == "alpha" then
		if W.marcoLineas then W.marcoLineas:SetAlpha(v.alpha or 1) end
		for k = 1, W.usados do
			local f = W.pines[k]
			if f then f:SetAlpha(v.alpha or 1) end
		end
	elseif que == "hide" then
		if raton then soltarCuadro(raton) end
		raton, presionado = nil, nil
	end
end

refrescarMundo = function() W.sucio = true end

local function instalarMundo(mapa)
	if W.vista then return true end
	mapa = mapa or rawget(_G, "WorldMapFrame")
	if not mapa then return false end
	W.vista = Pn.Vista(mapa, alVerMundo)
	return W.vista ~= nil
end

if not instalarMundo() then
	local function alCargar(_, nombre)
		if nombre == "Blizzard_WorldMap" and instalarMundo() then N.QuitarEvento("ADDON_LOADED", alCargar) end
	end
	N.Evento("ADDON_LOADED", alCargar)
end

---------------------------------------------------------------------------
-- El minimapa
---------------------------------------------------------------------------
local function radioMinimapa()
	local CM = rawget(_G, "C_Minimap")
	if CM and CM.GetViewRadius then
		local ok, r = pcall(CM.GetViewRadius)
		r = ok and num(r) or nil
		if r and r > 0 then return r end
	end
	local mm = rawget(_G, "Minimap")
	local zoom = mm and mm.GetZoom and mm:GetZoom() or 0
	local adentro = IsIndoors and IsIndoors()
	local d = ((adentro and ADENTRO) or AFUERA)[zoom] or AFUERA[0]
	return d / 2
end

-- 1.8.4 (extra 5): «¿gira el minimapa?» se pregunta una vez por cuadro (el minimapa lo pedía 270 veces en una sesión corta).
local giraT, giraV
local function giraCVar()
	local t = GetTime and GetTime() or nil
	if t and giraT == t and giraV ~= nil then return giraV end
	giraV = GetCVar and GetCVar("rotateMinimap") == "1" or false
	giraT = t
	return giraV
end

local function gira()
	if not giraCVar() then return false end
	local CM = rawget(_G, "C_Minimap")
	if CM and CM.IsRotateMinimapIgnored and CM.IsRotateMinimapIgnored() then return false end
	return true
end

local function esCuadrado()
	local f = rawget(_G, "GetMinimapShape")
	return type(f) == "function" and f() == "SQUARE"
end

function Pn.VistaMinimapa()
	local giro
	if gira() then
		local Cl = N.Cliente
		giro = Cl and Cl.Orientacion and Cl.Orientacion() or nil
	end
	return radioMinimapa(), giro, esCuadrado()
end

-- De yardas (norte, oeste: del jugador al punto) a píxeles desde el centro del
-- minimapa (este, norte). limite: el borde (nil: sin recortar). -> x, y, recortado
function Pn.Proyectar(dNorte, dOeste, giro, radio, mitad, rotar, cuadrado, limite)
	local k = mitad / radio
	local x, y = -dOeste * k, dNorte * k
	if rotar and giro then
		local c, s = cos(giro), sin(giro)
		x, y = x * c + y * s, y * c - x * s
	end
	if limite then
		local largo
		if cuadrado then largo = max(abs(x), abs(y)) else largo = sqrt(x * x + y * y) end
		if largo > limite then
			local f = limite / largo
			return x * f, y * f, true
		end
	end
	return x, y, false
end

local MM = { pines = {}, usados = 0, ultimo = {}, version = 0, revisados = 0 }

-- 1.5.1 (rendimiento): cada capa del minimapa con sus pines por continente y celda de
-- CELDA yardas, armado una vez por versión de la capa (antes, hasta 30 veces por segundo se
-- recorrían todos los pines del mundo para dibujar los pocos de alrededor).
local CELDA = 500
Pn.CELDA = CELDA
local function clave(cx, cy) return (cx + 4096) * 8192 + (cy + 4096) end
-- (1.5.7: declarada arriba, para Pn.Cubre)
indiceMini = function(cp)
	local ix = cp.indice
	if ix and ix.version == cp.version and not (ix.faltan and ix.mm ~= MM.version) then return ix end
	ix = { version = cp.version, mm = MM.version, celdas = {} }
	for i, p in ipairs(cp.pines) do
		if type(p) == "table" and not p.areaOnly then
			local wc, wx, wy = enMundo(cp, i)
			if wc then
				local porC = ix.celdas[wc]
				if not porC then porC = {} ix.celdas[wc] = porC end
				local k = clave(floor(wx / CELDA), floor(wy / CELDA))
				local l = porC[k]
				if not l then l = {} porC[k] = l end
				l[#l + 1] = i
			elseif cp.wc[i] == nil then
				ix.faltan = true -- (se vuelve a probar cuando cambie alguna capa)
			end
		end
	end
	cp.indice = ix
	return ix
end

local function hayEnMinimapa()
	if N.Oculto() then return false end
	for _, nombre in ipairs(orden) do
		local c = capas[nombre]
		if c and c.minimapa and not ocultas[nombre] and #c.pines > 0 then return true end
	end
	return false
end

local function alEntrarMini(self) cuadro(self, self.amPin) end
local function alSalirMini(self) soltarCuadro(self) end
local function alSoltarMini(self, boton) clic(self.amPin, boton, self) end

local function pinMini(k)
	local f = MM.pines[k]
	if f then return f end
	local mm = rawget(_G, "Minimap")
	f = N.MarcoBajo("Frame", nil, mm)
	Pn.Construir(f)
	f:SetFrameLevel((mm:GetFrameLevel() or 1) + 5)
	f:SetScript("OnEnter", alEntrarMini)
	f:SetScript("OnLeave", alSalirMini)
	f:SetScript("OnMouseUp", alSoltarMini)
	-- 1.4.1: después de los scripts (ponerlos le prende el ratón en el juego); en
	-- combate no toman el ratón (atraparían los clics del minimapa).
	f:EnableMouse(not enCombate())
	MM.pines[k] = f
	return f
end

local function ratonMini(si_)
	for _, f in pairs(MM.pines) do
		f:EnableMouse(si_)
		if not si_ then soltarCuadro(f) end
	end
end
N.Evento("PLAYER_REGEN_DISABLED", function() ratonMini(false) end)
N.Evento("PLAYER_REGEN_ENABLED", function() ratonMini(true) end)

local function ocultarMiniDesde(k)
	for j = k, MM.usados do
		local f = MM.pines[j]
		if f then
			f:Hide()
			f.amPin = nil
			soltarCuadro(f)
		end
	end
	if k <= MM.usados then MM.usados = k - 1 end
end

local DM = {} -- lo de este dibujo del minimapa (uno() lo lee; sin cierres por dibujo)
local function uno(cp, i)
	local D = DM
	local c, px, py, alcance2, medida, mitad, giro, radio, cuadrado, mm = D.c, D.px, D.py, D.alcance2, D.medida, D.mitad, D.giro, D.radio, D.cuadrado, D.mm
	local p = cp.pines[i]
	D.revisados = D.revisados + 1
	local wc, wx, wy = enMundo(cp, i)
	if wc == c and type(p) == "table" and not p.areaOnly then
		local dn, dw = wx - px, wy - py
		if cp.borde or dn * dn + dw * dw <= alcance2 then
			local tam = (tonumber(p.minimapSize) or tonumber(p.size) or 14) * medida * cp.escala
			local limite = mitad - tam * 0.5
			local x, y, fuera = Pn.Proyectar(dn, dw, giro, radio, mitad, giro ~= nil, cuadrado, limite)
			if not fuera or cp.borde then
				D.k = D.k + 1
				local f = pinMini(D.k)
				if f.amPin ~= p or f.amMedida ~= tam then
					if pcall(Pn.Vestir, f, p, tam, nil, nil) then f.amPin, f.amMedida = p, tam else f.amPin = nil end
				end
				if f.amPin then
					-- El juego dibuja tu flecha bajo todo lo del minimapa: lo que la tapa se aclara.
					local r = FLECHA_MINI + tam * 0.5
					f:SetAlpha((x * x + y * y < r * r) and 0.35 or 1)
					f:ClearAllPoints()
					f:SetPoint("CENTER", mm, "CENTER", x, y)
					if not f:IsShown() then f:Show() end
				else
					f:Hide()
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- 1.5.5: la línea de las capas con enlaces en el minimapa (la vuelta de caza),
-- recortada a su orilla (redonda o cuadrada). Barata: se rehace solo si te moviste
-- al menos un píxel del minimapa, giró, cambió el zoom o cambió alguna capa; si no,
-- las líneas se quedan como están (los pines sí se reacomodan cada vez).
---------------------------------------------------------------------------
local MT = { lineas = {}, bordes = {}, n = 0, trazos = 0, ultimo = {} }
MM.trazo = MT

local function ocultarTrazoMini()
	for k = 1, MT.n do
		MT.lineas[k]:Hide()
		MT.bordes[k]:Hide()
	end
	MT.n = 0
	MT.ultimo.c = nil
	if MT.marco then MT.marco:Hide() end
end

local function hayEnlacesMini()
	for _, nombre in ipairs(orden) do
		local cp = capas[nombre]
		if cp and cp.enlaces and cp.minimapa and not ocultas[nombre] and #cp.pines > 1 then return true end
	end
	return false
end

local function trazarMini(c, px, py, giro, radio, mitad, cuadrado, mm, forzar)
	if not hayEnlacesMini() then
		if MT.n > 0 or (MT.marco and MT.marco:IsShown()) then ocultarTrazoMini() end
		return false
	end
	local u = MT.ultimo
	if not forzar and u.c == c and u.version == MM.version and u.radio == radio and u.mitad == mitad
		and u.cuadrado == cuadrado and (giro == nil) == (u.giro == nil) and (giro == nil or abs(giro - u.giro) < 0.004) then
		local k = mitad / radio
		local dx, dy = (px - u.x) * k, (py - u.y) * k
		if dx * dx + dy * dy < 1 then return false end
	end
	u.c, u.x, u.y, u.giro, u.radio, u.mitad, u.cuadrado, u.version = c, px, py, giro, radio, mitad, cuadrado, MM.version
	MT.trazos = MT.trazos + 1
	if not MT.marco then
		MT.marco = N.MarcoBajo("Frame", nil, mm)
		MT.marco:EnableMouse(false)
		MT.marco:SetAllPoints(mm)
	end
	local d = MT.marco
	d:SetFrameLevel((mm:GetFrameLevel() or 1) + 4) -- (bajo los pines: +5)
	local limite = mitad - 2
	local n = 0
	for _, nombre in ipairs(orden) do
		local cp = capas[nombre]
		local m = cp and #cp.pines or 0
		if cp and cp.enlaces and cp.minimapa and not ocultas[nombre] and m > 1 then
			local ultimo = cp.enlaces == "vuelta" and m > 2 and m or m - 1
			for i = 1, ultimo do
				local j = i % m + 1
				local ci, xi, yi = enMundo(cp, i)
				local cj, xj, yj = enMundo(cp, j)
				if ci == c and cj == c then
					local x1, y1 = Pn.Proyectar(xi - px, yi - py, giro, radio, mitad, giro ~= nil, cuadrado, nil)
					local x2, y2 = Pn.Proyectar(xj - px, yj - py, giro, radio, mitad, giro ~= nil, cuadrado, nil)
					if cuadrado then
						x1, y1, x2, y2 = recortarCaja(x1, y1, x2, y2, -limite, limite, -limite, limite)
					else
						x1, y1, x2, y2 = recortarCirculo(x1, y1, x2, y2, limite)
					end
					if x1 then
						n = n + 1
						local l, b = MT.lineas[n], MT.bordes[n]
						if not l then
							b = d:CreateLine(nil, "ARTWORK", nil, -1)
							l = d:CreateLine(nil, "ARTWORK", nil, 1)
							b:SetColorTexture(1, 1, 1, 1)
							l:SetColorTexture(1, 1, 1, 1)
							MT.lineas[n], MT.bordes[n] = l, b
						end
						local p = cp.pines[j]
						local r, g, bb = rgba(type(p) == "table" and p.color or nil)
						b:SetThickness(4)
						b:SetStartPoint("CENTER", d, x1, y1)
						b:SetEndPoint("CENTER", d, x2, y2)
						b:SetVertexColor(color("scrim", 0.5))
						b:Show()
						l:SetThickness(2)
						l:SetStartPoint("CENTER", d, x1, y1)
						l:SetEndPoint("CENTER", d, x2, y2)
						l:SetVertexColor(r, g, bb, type(p) == "table" and p.enlaceFuerte and 0.95 or 0.55)
						l:Show()
						MT[n] = MT[n] or {}
						MT[n][1], MT[n][2], MT[n][3], MT[n][4] = x1, y1, x2, y2
					end
				end
			end
		end
	end
	for k = n + 1, MT.n do
		MT.lineas[k]:Hide()
		MT.bordes[k]:Hide()
	end
	MT.n = n
	d:SetShown(n > 0)
	return true
end

-- Reubica los pines del minimapa si algo cambió. -> true si dibujó
local function dibujarMini(forzar)
	local mm = rawget(_G, "Minimap")
	if not (mm and mm:IsVisible() and hayEnMinimapa()) then
		if MM.usados > 0 then ocultarMiniDesde(1) end
		if MT.n > 0 then ocultarTrazoMini() end
		MM.ultimo.c = nil
		return false
	end
	local Cl = N.Cliente
	local c, px, py
	if Cl and Cl.PosicionJugador then c, px, py = M.MiMundo() end -- (1.5.6, R8: una vez por cuadro)
	c, px, py = num(c), num(px), num(py)
	if not (c and px and py) then
		if MM.usados > 0 then ocultarMiniDesde(1) end
		if MT.n > 0 then ocultarTrazoMini() end
		MM.ultimo.c = nil
		return false
	end
	local radio, giro, cuadrado = Pn.VistaMinimapa()
	local mitad = (mm:GetWidth() or 140) / 2
	local u = MM.ultimo
	if not forzar and u.c == c and u.x == px and u.y == py and u.giro == giro and u.radio == radio
		and u.mitad == mitad and u.cuadrado == cuadrado and u.version == MM.version then
		return false
	end
	u.c, u.x, u.y, u.giro, u.radio, u.mitad, u.cuadrado, u.version = c, px, py, giro, radio, mitad, cuadrado, MM.version
	local alcance = radio * (cuadrado and 1.42 or 1) + 40
	local alcance2 = alcance * alcance
	local zoom = mm.GetZoom and mm:GetZoom() or 0
	local medida = (tonumber(N.Ajuste("nav.minimapIconSize")) or 1) * (0.7 + 0.06 * (tonumber(zoom) or 0))
	local D = DM
	D.c, D.px, D.py, D.alcance2, D.medida, D.mitad, D.giro, D.radio, D.cuadrado, D.mm = c, px, py, alcance2, medida, mitad, giro, radio, cuadrado, mm
	D.k, D.revisados = 0, 0
	local c0, c1 = floor((px - alcance) / CELDA), floor((px + alcance) / CELDA)
	local r0, r1 = floor((py - alcance) / CELDA), floor((py + alcance) / CELDA)
	for _, nombre in ipairs(orden) do
		local cp = capas[nombre]
		if cp and cp.minimapa and not ocultas[nombre] and D.k < MAX_MINI then
			if cp.borde then
				-- (lo de lejos se pega a la orilla: todos sus pines, que son pocos: el destino)
				for i = 1, #cp.pines do
					if D.k >= MAX_MINI then break end
					uno(cp, i)
				end
			else
				local porC = indiceMini(cp).celdas[c]
				if porC then
					for cx = c0, c1 do
						for cy = r0, r1 do
							local l = porC[clave(cx, cy)]
							if l then
								for j = 1, #l do
									if D.k >= MAX_MINI then break end
									uno(cp, l[j])
								end
							end
						end
					end
				end
			end
		end
	end
	MM.revisados = D.revisados
	local k = D.k
	if k > MM.usados then MM.usados = k end
	ocultarMiniDesde(k + 1)
	trazarMini(c, px, py, giro, radio, mitad, cuadrado, mm, forzar)
	return true
end

local motorMini, quieto, acumulado = nil, 0, 0
local function despertarMini()
	if not motorMini then return end
	if not motorMini:IsShown() then
		quieto, acumulado = 0, 0
		motorMini:Show()
	end
end

local function vigilarMini()
	if hayEnMinimapa() then
		if not N.HayTarea("mundo.pines.minimapa") then
			N.Cada("mundo.pines.minimapa", VIGIA_MINI, function() if dibujarMini(false) then despertarMini() end end)
		end
	else
		N.Quitar("mundo.pines.minimapa")
		if MM.usados > 0 then ocultarMiniDesde(1) end
		if MT.n > 0 then ocultarTrazoMini() end
	end
end

refrescarMini = function()
	MM.version = MM.version + 1
	if not motorMini then return end
	vigilarMini()
	despertarMini()
end

local function instalarMini()
	if motorMini or not rawget(_G, "Minimap") then return end
	-- El motor cuelga de la capa de Alfa: si Alfa se oculta, se detiene solo.
	motorMini = CreateFrame("Frame", nil, N.Capa)
	motorMini:Hide()
	motorMini:SetScript("OnUpdate", N.Protegido(function(self, t)
		acumulado = acumulado + (t or 0)
		if acumulado < INTERVALO_MINI then return end
		local paso = acumulado
		acumulado = 0
		if dibujarMini(false) then
			quieto = 0
		else
			quieto = quieto + paso
			if quieto >= DORMIR_MINI then self:Hide() end
		end
	end))
	for _, ev in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STARTED_TURNING", "MINIMAP_UPDATE_ZOOM", "CVAR_UPDATE",
		"ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
		N.Evento(ev, despertarMini)
	end
	vigilarMini()
	despertarMini()
end
N.AlConectar(instalarMini)

N.Escuchar("ALFA_HIDDEN", function(oculto)
	if oculto then ocultarMiniDesde(1) ocultarTrazoMini() end
	refrescarMini()
	refrescarMundo()
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nav.mapIcons" or ruta == "nav.minimapIconSize" or ruta == "nav" or ruta == "" then
		for _, f in pairs(MM.pines) do f.amPin = nil end
		for _, f in pairs(W.pines) do f.amNivel = nil end
		refrescarMini()
		refrescarMundo()
	end
end)
if N.Kit and N.Kit.AlCambiarEstilo then
	N.Kit.AlCambiarEstilo(function()
		for _, f in pairs(MM.pines) do f.amPin = nil end
		for _, f in pairs(W.pines) do f.amNivel = nil end
		refrescarMini()
		refrescarMundo()
	end)
end

-- Para el banco: lo que hay en cada superficie.
function Pn._Mundo() return W end
function Pn._Mini() return MM end
function Pn._DibujarMini(forzar) return dibujarMini(forzar) end
-- (para el banco: el mapa del juego simulado no tiene GetMapID ni GetCanvas)
function Pn._MapaDePrueba(mapa)
	for _, f in ipairs(W.pines) do f:Hide() end
	W.vista, W.pines, W.usados, W.n, W.pintado, W.sucio = nil, {}, 0, 0, 0, true
	if W.marcoLineas then W.marcoLineas:Hide() end
	W.marcoLineas, W.lineas, W.bordes, W.enlaces = nil, {}, {}, 0
	return instalarMundo(mapa)
end
