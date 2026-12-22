-- Alfa - Mundo: la ventana del mapa continuo (toxic3000 / La Jauría). GPL-3.0.
--
-- Una ventana del Kit (K.Ventana), aparte del mapa de Blizzard: no toca
-- WorldMapFrame ni reemplaza ninguna de sus funciones, así que no puede
-- contaminarlo. En la vista:
--   rueda          acercar y alejar donde está el cursor (suave)
--   arrastrar      mover, con inercia al soltar
--   doble clic     acercar
--   clic derecho   (o Mayús+clic) poner ahí un marcador
--   Ctrl+clic      la flecha y la ruta te llevan ahí, sin marcador
-- Arriba: buscar cerca (si Rutas lo ofrece), tus marcadores, las capas, el
-- modo limpio, el mapa del juego y el engrane (estilo del mapa y opciones).
-- Abajo a la derecha: +, – y centrar en mí. En el pie, la zona bajo el
-- cursor con su rango de niveles y las coordenadas tuyas y del cursor. La
-- ventana se mueve por su cabecera y cambia de tamaño por su esquina;
-- recuerda los dos. El marco sigue el estilo de Alfa (K.SetEstilo): en
-- Clásico WoW el mapa se mete dentro del borde del cuadro de diálogo.
--
-- El zoom nunca agranda un texel de la mejor capa que hay donde se acerca
-- (el terreno o el arte de la zona, Lz.Densidad) a más de NITIDEZ píxeles
-- de la pantalla: así no se ve pixelado.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local Geo, Lz, Mc, Capas, Panel = M.Geo, M.Lienzo, M.Marcas, M.Capas, M.Panel
local Mk, PM, Tr = M.Marcadores, M.PanelMarcadores, M.Trayecto

local type, pairs, ipairs, pcall, tonumber, min, max, floor, abs, exp, sqrt = type, pairs, ipairs, pcall, tonumber, math.min, math.max, math.floor, math.abs, math.exp, math.sqrt
local format = string.format
local ESP = K.ESP

local V = {}
M.Ventana = V

-- 1.7.9 (39): lo que usas del mapa (N.Uso, solo en tu PC): cada vez que lo abres, sus botones (con estas
-- claves), las capas que prendes o apagas (Capas.lua: «capa · id») y lo de Alfa en el mapa del juego
-- (MapaJuego.lua: «juego · …»). tools/leer_juego.py lee los nombres de V.USO_CLAVES.
V.USO = "mapa"
V.USO_BOTONES = { BAjustes = "ajustes", BJuego = "juego", BLimpio = "limpio", BCapas = "capas", BMarcas = "marcas",
	BCerca = "cerca", BBuscar = "buscar", Mas = "mas", Menos = "menos", Centrar = "centrar", BSeguir = "seguir" }
V.USO_CLAVES = {
	{ "ajustes", L["Ajustes del mapa"] },
	{ "juego", L["Ir al mapa del juego"] },
	{ "limpio", L["Modo limpio"] },
	{ "capas", L["Capas de Alfa"] },
	{ "marcas", L["Tus marcadores"] },
	{ "cerca", L["Llévame a… (vuelo, posada, banco)"] },
	{ "buscar", L["Buscar un lugar y leyenda"] },
	{ "mas", L["Acercar"] },
	{ "menos", L["Alejar"] },
	{ "centrar", L["Centrar en mí"] },
	{ "seguir", L["Seguirme"] },
	{ "entendido", L["Entendido"] },
	{ "juego · abierto", L["Abrir el mapa del juego"] },
	{ "juego · limpio", L["Limpiar mapa"] },
	{ "juego · alfa", L["Mapa de Alfa"] },
}
if N.Uso and N.Uso.Nombrar then
	local nombres = {}
	for _, x in ipairs(V.USO_CLAVES) do nombres[x[1]] = x[2] end
	N.Uso.Nombrar(V.USO, function(clave)
		if nombres[clave] then return nombres[clave] end
		local id = type(clave) == "string" and clave:match("^capa · (.+)$")
		if id == "limpio" then return L["Modo limpio"] end
		local e = id and Capas and Capas.PorId and Capas.PorId(id)
		return type(e) == "table" and type(e.nombre) == "string" and e.nombre or nil
	end)
end

local NOMBRE = "AlfaMundoMapa"
local PIE, BORDE = 32, 1
local Z_MIN, Z_MAX = 0.9, 90
local PASO = 1.4          -- zoom por golpe de rueda
local SUAVE = 14          -- qué tan rápido llega el zoom a su meta
local LATIDO = 0.1        -- segundos entre repintados de lo que se mueve solo
local DOBLE = 0.32        -- segundos para un doble clic
local FRENO = 5.5         -- qué tan rápido se detiene la inercia
local INERCIA_MIN = 40    -- unidades de la vista por segundo para que siga sola
local ANCHO_MIN, ALTO_MIN = 600, 420
local NITIDEZ = 2         -- píxeles de la pantalla por texel, como mucho, al acercar
local RECORDAR = 180      -- 1.5.1: segundos en que reabrir el mapa vuelve a la vista que dejaste

local F, vista
local cu, cv, z = 0.5, 0.5, 1          -- la vista: centro y zoom
local meta = { z = 1 }                 -- a dónde va: zoom (y ancla) o centro
local arrastre                          -- { x, y, cu, cv, movido }
local inercia                           -- { vu, vv } al soltar un arrastre rápido
local sucio = true
local reloj, relojTitulo = 0, 0
local ultimoClic = { t = 0, x = 0, y = 0 }
local sinArte = false
local porEncuadrar -- { mapa } mientras la ventana recién abierta no tiene tamaño
local zoomCaja -- 1.7.9 (mejora 47), abajo
local soloLienzo = false -- 1.5.1: el arte aún llega con el mapa quieto (solo se recoloca el lienzo)
local siguiendo = false  -- 1.5.1: «Seguirme», la vista va tras de ti
local dejada            -- 1.5.1: { cu, cv, z, t } la vista al cerrar
local tocada = false     -- 1.5.1: moviste o acercaste el mapa desde que se abrió (solo eso se recuerda)
local pintarSeguir      -- 1.5.1: el botón «Seguirme» marcado o no (con los botones)

---------------------------------------------------------------------------
-- Medidas
---------------------------------------------------------------------------

local function tamVista()
	local w, h = vista:GetWidth() or 0, vista:GetHeight() or 0
	if type(w) ~= "number" or w < 1 then w = 1 end
	if type(h) ~= "number" or h < 1 then h = 1 end
	return w, h
end

local function escala(zoom)
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	return min(vw / Wm, vh / Hm) * zoom
end

-- El cursor sobre la vista (unidades de la vista) | nil si está fuera.
local function cursor()
	if not (vista and GetCursorPosition) then return nil end
	local x, y = GetCursorPosition()
	local s = vista:GetEffectiveScale()
	local l, t = vista:GetLeft(), vista:GetTop()
	if not (type(x) == "number" and type(s) == "number" and s > 0 and type(l) == "number" and type(t) == "number") then return nil end
	x, y = x / s - l, t - y / s
	local vw, vh = tamVista()
	if x < 0 or y < 0 or x > vw or y > vh then return nil end
	return x, y
end

-- Un punto de la vista en el mundo (0..1).
local function aMundo(x, y)
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local k = escala(z)
	return cu + (x - vw / 2) / (k * Wm), cv + (y - vh / 2) / (k * Hm)
end

local function encajar()
	cu, cv = Geo.Encajar(cu, cv)
	if z < Z_MIN then z = Z_MIN elseif z > Z_MAX then z = Z_MAX end
end

-- Píxeles de la pantalla por unidad de la vista.
local function pixeles()
	local s = vista and vista:GetEffectiveScale() or 1
	if type(s) ~= "number" or s <= 0 then s = 1 end
	local alto
	if GetPhysicalScreenSize then
		local ok, _, h = pcall(GetPhysicalScreenSize)
		if ok and type(h) == "number" and h > 0 then alto = h end
	end
	return alto and s * alto / 768 or s
end

-- El zoom más alto en el punto (u, v) del mundo sin que se vea pixelado.
local function tope(u, v)
	local d = Lz.Densidad(u, v)
	if not (type(d) == "number" and d > 0) then return Z_MAX end
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local base = min(vw / Wm, vh / Hm)
	if not (base > 0) then return Z_MAX end
	local px = pixeles()
	local t = NITIDEZ * d / px / base
	-- 1.5.0 (paridad): y ninguna zona que quede a la vista se estira de más (antes solo la
	-- del centro: una vecina de arte más chico salía a 2,2 veces). Dos vueltas: al alejar,
	-- la vista se ensancha y puede entrar otra.
	if Lz.DensidadMin then
		for _ = 1, 2 do
			local k = base * t
			local hu, hv = vw / (2 * k * Wm), vh / (2 * k * Hm)
			local dm = Lz.DensidadMin(u - hu, v - hv, u + hu, v + hv)
			if type(dm) == "number" and dm > 0 and dm < d then
				d = dm
				t = NITIDEZ * d / px / base
			else
				break
			end
		end
	end
	return max(Z_MIN * 2, min(Z_MAX, t))
end

-- Un zoom pedido en (u, v): si pasa del tope, no acerca más que eso (pero
-- nunca obliga a alejarse de lo que ya ves).
local function limitar(nuevo, u, v)
	local t = tope(u, v)
	if nuevo > t then nuevo = max(t, min(nuevo, meta.z or z)) end
	return nuevo
end

---------------------------------------------------------------------------
-- Dibujar
---------------------------------------------------------------------------

-- El arte y lo de encima, cada uno por su cuenta: si uno falla, el otro igual
-- se mueve con la vista (el error se avisa una vez por sesión).
local avisoColocar = false
local function aparte(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not avisoColocar and geterrorhandler then
		avisoColocar = true
		geterrorhandler()(err)
	end
end

local function colocar()
	sucio = false
	if sinArte then return end
	encajar()
	local vw, vh = tamVista()
	local k = escala(z)
	aparte(Lz.Colocar, cu, cv, k, vw, vh, z)
	aparte(Mc.Colocar, cu, cv, k, vw, vh, z, true) -- (1.5.6: los pines nuevos, unos por cuadro)
	aparte(Tr.Colocar, cu, cv, k, vw, vh, z)
	if M.Rastro then aparte(M.Rastro.Colocar, cu, cv, k, vw, vh, z) end -- 1.3.7c: tu camino de hoy
	-- 1.5.1 (rendimiento): mientras llega el arte con el mapa quieto, en cada cuadro solo se
	-- recoloca el lienzo (antes, todo: pines, nombres, ruta y rastro, cada cuadro).
	soloLienzo = Lz.Pendiente() and true or false
end

-- El arte llegando con la vista quieta: el lienzo, y al terminar una vez todo.
local function recolocarLienzo()
	local vw, vh = tamVista()
	aparte(Lz.Colocar, cu, cv, escala(z), vw, vh, z)
	if not Lz.Pendiente() then
		soloLienzo = false
		sucio = true
	end
end

function V.Repintar() sucio = true end

-- Lleva la vista a un zoom manteniendo fijo el punto (x, y) de la vista.
local function zoomEn(nuevo, x, y)
	nuevo = max(Z_MIN, min(Z_MAX, nuevo))
	if not (x and y) then
		local vw, vh = tamVista()
		x, y = vw / 2, vh / 2
	end
	local u, v = aMundo(x, y)
	nuevo = limitar(nuevo, u, v)
	tocada = true
	inercia = nil
	meta.z, meta.x, meta.y, meta.u, meta.v = nuevo, x, y, u, v
	meta.cu, meta.cv = nil, nil
end

-- 1.5.7 (oficios, P5): «+» y «–» apagados en su tope, con su porqué en el globo
-- (antes salían clicables y el clic no hacía nada). Se miran con el zoom al que va
-- la vista (meta.z), al abrir, al clicar y cada medio segundo.
local zoomPintado = {}
local pintarZoom = function()
	if not (F and F.Mas and F.Menos and F.Mas.SetActivo) then return end
	local zt = meta.z or z
	if not (type(zt) == "number" and zt > 0) then return end
	local vw, vh = tamVista()
	local u, v = aMundo(vw / 2, vh / 2)
	local mas = limitar(min(Z_MAX, zt * 2), meta.cu or u, meta.cv or v) > zt * 1.001
	local menos = max(Z_MIN, zt / 2) < zt * 0.999
	if zoomPintado.mas ~= mas then
		zoomPintado.mas = mas
		F.Mas:SetActivo(mas, L["Ya está lo más cerca que se ve nítido."])
	end
	if zoomPintado.menos ~= menos then
		zoomPintado.menos = menos
		F.Menos:SetActivo(menos, L["Ya está lo más lejos: ves todo el mundo."])
	end
end
V.PintarZoom = function() zoomPintado = {} pintarZoom() return zoomPintado.mas, zoomPintado.menos end -- (para el banco)

-- ¿La vista ya estaba ahí? (u0, v0, z0: el centro y el zoom de antes de «Centrar en mí»)
function V.YaCentrado(u0, v0, z0)
	local u1, v1, z1 = meta.cu or cu, meta.cv or cv, meta.z or z
	if not (u0 and v0 and z0 and u1 and v1 and z1) then return false end
	return math.abs(u1 - u0) < 1e-4 and math.abs(v1 - v0) < 1e-4 and math.abs(z1 - z0) <= z0 * 0.001
end

-- Desliza la vista hasta (u, v) con el zoom dado.
local function irA(u, v, zoom, deSeguir)
	if siguiendo and not deSeguir then
		siguiendo = false
		if pintarSeguir then pintarSeguir() end
	end
	if not deSeguir then tocada = true end
	inercia = nil
	meta.cu, meta.cv = Geo.Encajar(u, v)
	meta.z = limitar(max(Z_MIN, min(Z_MAX, zoom or z)), meta.cu, meta.cv)
	meta.u = nil
	pintarZoom() -- 1.5.7 (oficios, P5): «–»/«+» ya saben su tope al llegar (Ver el camino, una zona...)
end

-- El zoom que hace caber un mapa en la vista.
local function zoomPara(mapa, holgura)
	local l, t, w, h = Lz.RectZona(mapa)
	if not l then return nil end
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local base = min(vw / Wm, vh / Hm)
	local zz = min(vw / (max(w, 1e-4) * Wm), vh / (max(h, 1e-4) * Hm)) / base
	return zz * (holgura or 0.85), l + w / 2, t + h / 2
end

-- suave: deslizarse hasta ahí; al abrir, el zoom de tu zona (si no, nunca
-- se aleja de lo que ya ves).
local function centrarEnMi(suave, alAbrir)
	local u, v, mapa = Geo.Jugador()
	if not u then return false end
	local Ccompat = N.Cliente
	local zona = Ccompat and type(Ccompat.ZonaUnidad) == "function" and Ccompat.ZonaUnidad("player") or mapa
	local zz = zoomPara(zona) or zoomPara(mapa) or 12
	zz = min(zz, 26, tope(u, v))
	if not alAbrir then zz = max(z, zz) end
	if suave then
		irA(u, v, zz, true)
	else
		cu, cv, z = u, v, zz
		meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
		sucio = true
		pintarZoom()
	end
	return true
end

-- 1.5.1: «Seguirme». La vista se desliza tras de ti al caminar (sin cambiar el zoom); se
-- apaga al arrastrar el mapa o al ir a otro lado (buscar, una zona, un marcador).
function V.Seguir(on)
	on = on and true or false
	if siguiendo == on then return end
	siguiendo = on
	if on then centrarEnMi(true) end
	if pintarSeguir then pintarSeguir() end
end
function V.Siguiendo() return siguiendo end

local function seguir()
	if not siguiendo or arrastre then return end
	local u, v = Geo.Jugador()
	if not u then return end
	u, v = Geo.Encajar(u, v)
	if abs(u - (meta.cu or cu)) > 1e-6 or abs(v - (meta.cv or cv)) > 1e-6 then
		inercia = nil
		meta.cu, meta.cv, meta.u = u, v, nil
	end
end

local function animar(dt)
	local f = min(1, dt * SUAVE)
	local cambio = false
	if inercia then
		cu, cv = cu + inercia.vu * dt, cv + inercia.vv * dt
		local freno = exp(-FRENO * dt)
		inercia.vu, inercia.vv = inercia.vu * freno, inercia.vv * freno
		local Wm, Hm = Lz.Tamano()
		local k = escala(z)
		if sqrt((inercia.vu * k * Wm) ^ 2 + (inercia.vv * k * Hm) ^ 2) < 8 then inercia = nil end
		cambio = true
	end
	if meta.cu then
		local du, dv = meta.cu - cu, meta.cv - cv
		cu, cv = cu + du * f, cv + dv * f
		if abs(du) < 1e-6 and abs(dv) < 1e-6 then cu, cv, meta.cu, meta.cv = meta.cu, meta.cv, nil, nil end
		cambio = true
	end
	if abs(meta.z - z) > 1e-4 then
		z = z * (meta.z / z) ^ f
		if abs(meta.z - z) / meta.z < 0.002 then z = meta.z end
		-- Mientras se arrastra, el arrastre deja bajo el cursor el punto que
		-- agarraste (arrastrar, después de esto): el ancla del zoom no pelea con él.
		if meta.u and not (arrastre and arrastre.movido) then
			-- El punto bajo el cursor no se mueve mientras se acerca.
			local Wm, Hm = Lz.Tamano()
			local vw, vh = tamVista()
			local k = escala(z)
			cu = meta.u - (meta.x - vw / 2) / (k * Wm)
			cv = meta.v - (meta.y - vh / 2) / (k * Hm)
		end
		cambio = true
	end
	return cambio
end

---------------------------------------------------------------------------
-- El pie: la zona bajo el cursor y las coordenadas
---------------------------------------------------------------------------

local textoCoords = Mk.TextoCoords
local mostrado = {}

local anchoPie
-- 1.5.1 (visual): lo que cabe a la izquierda de las coordenadas (nombres largos en alemán o
-- francés se montaban en ellas). El rango va completo; el nombre se recorta con «…».
anchoPie = function()
	local pie = F and F.Pie
	if not pie then return 0 end
	local w = K.num(pie:GetWidth(), 0)
	local cw = F.Coords:GetText() and K.num(K.AlDia(F.Coords):GetStringWidth(), 0) or 0
	return floor(max(0, w - ESP.base - 36 - cw - ESP.m))
end

local function acomodarPie()
	local libre = anchoPie()
	local wn = (F.Niveles:GetText() or "") ~= "" and K.num(K.AlDia(F.Niveles):GetStringWidth(), 0) + ESP.m or 0
	local wz = max(0, libre - wn)
	F.Zona:SetWidth(0)
	if K.num(K.AlDia(F.Zona):GetStringWidth(), 0) > wz then F.Zona:SetWidth(max(1, wz)) end
	F.Niveles:SetShown(wn <= libre)
end

local function actualizarPie()
	local x, y = cursor()
	local zona, cx, cy
	if x then
		local u, v = aMundo(x, y)
		local _, zz = Geo.Cadena(u, v)
		zona = zz
		if zona then cx, cy = Geo.AMapa(zona, u, v) end
	end
	-- La zona y su rango
	if zona ~= mostrado.zona or mostrado.anchoPie ~= anchoPie() then
		mostrado.anchoPie = anchoPie()
		mostrado.zona = zona
		if zona then
			K.Escribir(F.Zona, Geo.Nombre(zona) or "")
			local lo, hi = Geo.Niveles(zona)
			local texto, col = Geo.TextoNiveles(lo, hi)
			if texto and N.Ajuste("maps.zoneLevels") then
				K.Escribir(F.Niveles, format((lo and lo == hi) and L["Nivel %s"] or L["Niveles %s"], texto)) -- 1.4.0: «Nivel 60»
				local T = N.Kit
				local r, g, b = 1, 1, 1
				if T and T.Color then r, g, b = T.Color(col or "quest") end
				F.Niveles:SetTextColor(r or 1, g or 1, b or 1)
			else
				K.Escribir(F.Niveles, "")
			end
		else
			K.Escribir(F.Zona, "")
			K.Escribir(F.Niveles, "")
		end
		F.Ayuda:SetShown(not zona)
		acomodarPie()
	end
	-- Coordenadas
	local partes1, partes2
	if N.Ajuste("maps.coords") ~= false then
		local _, _, mapa, px, py = Geo.Jugador()
		if mapa then partes1 = L["Tú"] .. "  " .. textoCoords(px, py) end
		if cx and cx >= 0 and cx <= 100 and cy >= 0 and cy <= 100 then partes2 = L["Cursor"] .. "  " .. textoCoords(cx, cy) end
	end
	-- (1.5.1, basura: sin tabla ni concat cada décima de segundo)
	local texto = (partes1 and partes2 and (partes1 .. "     " .. partes2)) or partes1 or partes2 or ""
	if texto ~= mostrado.coords then
		mostrado.coords = texto
		F.Coords:SetText(texto)
		acomodarPie()
	end
end

-- El subtítulo: lo que hay en el centro de la vista.
local function actualizarTitulo()
	local texto
	if z >= 3 then
		local _, zona = Geo.Cadena(cu, cv)
		if zona then
			texto = Geo.Nombre(zona)
			local lo, hi = Geo.Niveles(zona)
			local niveles = Geo.TextoNiveles(lo, hi)
			if texto and niveles then texto = texto .. "  \194\183  " .. niveles end
		end
	end
	if not texto and z >= 1.5 then
		local cont = Geo.Cadena(cu, cv)
		texto = cont and Geo.Nombre(cont)
	end
	texto = texto or Geo.Nombre(Geo.MUNDO) or L["Azeroth"]
	if Capas.Limpio() then texto = texto .. "  \194\183  " .. L["Modo limpio"] end
	K.Escribir(F.Cabecera.Subtitulo, texto)
end

-- Buscar cerca: la API de Alfa_Rutas (Cerca.lua), si está cargada.
local function hayCerca()
	local C = AlfaCerca
	return type(C) == "table" and type(C.Menu) == "function"
end

-- El título llega hasta el botón de más a la izquierda que se ve.
local function acomodarTitulo()
	local c = F.Cabecera
	-- 1.9.1 (43): la lupa va junto a la X (siempre a la vista); a su izquierda, lo que sale al acercar el ratón. El título
	-- deja libre ese lugar siempre: nada brinca.
	local izq = hayCerca() and F.BCerca or F.BCapas
	c.Subtitulo:SetPoint("RIGHT", izq, "LEFT", -ESP.base, 0)
	c.Titulo:SetPoint("RIGHT", izq, "LEFT", -ESP.base, 0)
end

-- 1.3.6: el reloj de 0,5 s la llama aunque nada cambie: si el estado de los
-- botones es el mismo que el último pintado, no se toca nada. forzar: al abrir.
-- 1.4.8 (O58): se comparan los valores sueltos (antes se armaba un texto con
-- format cada medio segundo solo para compararlo: basura para el recolector).
local ultimo = {}
-- 1.9.1 (43): en reposo el mapa queda con tres botones: buscar, centrar en ti y cerrar. Marcadores, capas, «Llévame a…»,
-- «Más», acercar y alejar salen al llevar el ratón a la barra de arriba o a la esquina de abajo, y se van poco después.
V.ESPERA = 0.6 -- s que se quedan al quitar el ratón
local asomado, asomadoHasta = nil, 0
local function sobreBotones()
	if F.Cabecera:IsMouseOver() or (F.Zoom and F.Zoom:IsMouseOver(ESP.xl, -ESP.xl, -ESP.xl, ESP.xl)) then return true end
	local m = rawget(_G, "AlfaKitMenu")
	return (m and m:IsShown()) or Panel.Visible() or PM.Visible() or (AlfaCerca and AlfaCerca.Visible and AlfaCerca.Visible()) or false
end
function V.Asomar(forzar)
	if not (F and F.Mas) then return end
	local t = GetTime and GetTime() or 0
	if forzar == true or (forzar == nil and sobreBotones()) then asomadoHasta = t + V.ESPERA end
	local ver = forzar ~= false and t < asomadoHasta
	if ver == asomado then return ver end
	asomado = ver
	for _, b in ipairs({ F.BMarcas, F.BCapas, F.BAjustes, F.Sep, F.Mas, F.Menos }) do b:SetShown(ver) end
	F.BCerca:SetShown(ver and hayCerca())
	return ver
end
local function pintarBotones(forzar)
	if not F then return end
	local cerca = hayCerca()
	local limpio, capas, marcas, n = Capas.Limpio() and true or false, Panel.Visible() and true or false, PM.Visible() and true or false, tonumber(Mk.Cuantos()) or 0
	local u = ultimo
	if not forzar and u.cerca == cerca and u.limpio == limpio and u.capas == capas and u.marcas == marcas and u.n == n then return end
	u.cerca, u.limpio, u.capas, u.marcas, u.n = cerca, limpio, capas, marcas, n
	F.BCerca:SetShown(cerca and asomado == true)
	acomodarTitulo()
	-- 1.8.3 (23): «Modo limpio» y «Tus marcadores» viven en el menú de «Más»; se marca «Más» si alguno está activo.
	F.BCapas:SetMarcado(capas)
	F.BAjustes:SetMarcado(limpio)
	F.BMarcas:SetMarcado(marcas)
end

---------------------------------------------------------------------------
-- Ratón
---------------------------------------------------------------------------

-- El punto de la vista en el mapa de su zona (o del continente): mapa, x, y, nombre
local function lugarEn(x, y)
	local u, v = aMundo(x, y)
	local cont, zona = Geo.Cadena(u, v)
	local mapa = zona or cont
	if not mapa then return nil end
	local px, py = Geo.AMapa(mapa, u, v)
	if not px then return nil end
	return mapa, px, py, Geo.Nombre(mapa)
end

-- 1.3.7: lo que sale mal en el mapa se dice en el mapa, no en el chat: un
-- letrero abajo de la vista que se va solo. Con el mapa cerrado, al chat.
local mensaje
function V.Decir(texto, tono)
	if not (F and F:IsShown() and vista) then
		N.Imprimir(texto)
		return false
	end
	if not mensaje then
		mensaje = CreateFrame("Frame", nil, vista)
		mensaje:SetFrameLevel(vista:GetFrameLevel() + (Lz.NIVELES or 30) + 140)
		mensaje:EnableMouse(false)
		if Mc.NoTapar then Mc.NoTapar(mensaje) end
		mensaje.caja = K.Caja(mensaje, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.chico })
		mensaje.Icono = K.Icono(mensaje, "ic-alerta", 14, "aviso")
		mensaje.Icono:SetPoint("LEFT", mensaje, "LEFT", ESP.m, 0)
		mensaje.Texto = K.Texto(mensaje, "nota", "texto")
		mensaje.Texto:SetPoint("LEFT", mensaje.Icono, "RIGHT", ESP.s, 0)
	end
	K.SetIcono(mensaje.Icono, tono == "info" and "ic-info" or "ic-alerta", tono == "info" and "acento" or "aviso")
	K.Escribir(mensaje.Texto, texto or "")
	local vw = K.num(vista:GetWidth(), 600)
	local tw = min(K.AnchoTexto(mensaje.Texto) + 4, vw - 120)
	local h = K.Parrafo(mensaje.Texto, tw, 2)
	mensaje:SetSize(tw + ESP.m * 2 + 14 + ESP.s, max(28, h + ESP.s * 2))
	mensaje:ClearAllPoints()
	mensaje:SetPoint("BOTTOM", vista, "BOTTOM", 0, ESP.m)
	mensaje:Show()
	-- 1.5.7 (oficios, P5): entra con un fundido corto cada vez (el mismo mensaje dos veces
	-- seguidas, «Aquí estás», también se nota).
	if not mensaje.Entra and mensaje.CreateAnimationGroup then
		local ag = mensaje:CreateAnimationGroup()
		local a = ag:CreateAnimation("Alpha")
		if a.SetFromAlpha then a:SetFromAlpha(0.2) a:SetToAlpha(1) end
		if a.SetDuration then a:SetDuration(0.2) end
		mensaje.Entra = ag
	end
	if mensaje.Entra then mensaje.Entra:Stop() mensaje.Entra:Play() end
	V.mensaje = texto
	if N.Una then
		N.Una("mundo.mensaje", 4, function() if mensaje then mensaje:Hide() end V.mensaje = nil end)
	end
	return true
end
M.Decir = V.Decir

-- 1.3.7: la primera vez que abres el mapa, sus atajos a la vista (una
-- tarjetita arriba de la vista con «Entendido»). Se guarda por cuenta.
local atajos
local function atajosVistos()
	local d = N.Datos("mundo")
	return d.atajosVistos == true
end
function V.OcultarAtajos(guardar)
	if guardar then N.Datos("mundo").atajosVistos = true end
	if atajos then atajos:Hide() end
end
function V.AtajosVisibles() return atajos ~= nil and atajos:IsShown() end
local function mostrarAtajos()
	if atajosVistos() or sinArte or not vista then return end
	if not atajos then
		atajos = CreateFrame("Frame", nil, vista)
		atajos:SetFrameLevel(vista:GetFrameLevel() + (Lz.NIVELES or 30) + 140)
		atajos:EnableMouse(true)
		if Mc.NoTapar then Mc.NoTapar(atajos) end -- (1.5.0: los nombres de los pines no quedan debajo)
		atajos.caja = K.Caja(atajos, { fondo = "panel", borde = "acento", corte = K.CORTE.panel })
		atajos.Icono = K.Icono(atajos, "ic-mapa", 16, "acento")
		atajos.Icono:SetPoint("TOPLEFT", atajos, "TOPLEFT", ESP.base, -ESP.base)
		atajos.Titulo = K.Texto(atajos, "subtitulo", "texto")
		atajos.Titulo:SetPoint("LEFT", atajos.Icono, "RIGHT", ESP.s, 0)
		K.Escribir(atajos.Titulo, L["Así se usa el mapa de Alfa"])
		atajos.Lineas = K.Texto(atajos, "nota", "textoSuave")
		atajos.Lineas:SetJustifyH("LEFT")
		K.Escribir(atajos.Lineas, table.concat({
			L["Clic derecho: pon un marcador ahí."],
			L["Ctrl+clic: la flecha te lleva ahí."],
			L["Rueda: acerca y aleja. Arrastra para moverte."],
		}, "\n")) -- 1.3.7c: «\n» como en todo Alfa (con «|n» el banco no medía los renglones)
		atajos.Ok = K.Boton(atajos, L["Entendido"], function() V.OcultarAtajos(true) end, { tipo = "primario", tam = "chico" })
		atajos.Ok.alfaUso = "entendido" -- (1.7.9, 39)
	end
	local w = 300
	atajos.Titulo:SetWidth(w - ESP.base * 2 - 22)
	local h = K.Parrafo(atajos.Lineas, w - ESP.base * 2, 4)
	atajos.Lineas:ClearAllPoints()
	atajos.Lineas:SetPoint("TOPLEFT", atajos, "TOPLEFT", ESP.base, -(ESP.base + 22 + ESP.s))
	atajos.Ok:ClearAllPoints()
	atajos.Ok:SetPoint("BOTTOMRIGHT", atajos, "BOTTOMRIGHT", -ESP.base, ESP.base)
	atajos:SetSize(w, ESP.base + 22 + ESP.s + h + ESP.m + K.num(atajos.Ok:GetHeight(), 24) + ESP.base)
	atajos:ClearAllPoints()
	atajos:SetPoint("TOP", vista, "TOP", 0, -ESP.m)
	atajos:Show()
end
V.MostrarAtajos = mostrarAtajos

local function nuevoMarcador(x, y)
	V.OcultarAtajos(true) -- ya lo usó
	local mapa, px, py = lugarEn(x, y)
	if not mapa then
		V.Decir(L["Ahí no hay ninguna zona: pon el marcador sobre tierra."])
		return
	end
	M.Editor.Abrir({ nuevo = { mapa = mapa, x = px, y = py } })
end

local function llevarme(x, y)
	V.OcultarAtajos(true)
	local mapa, px, py, nombre = lugarEn(x, y)
	if not mapa then
		V.Decir(L["Ahí no se puede poner la flecha."])
		return
	end
	if Mk.SeguirPunto(mapa, px, py, format(L["%s (%s)"], nombre or L["Destino"], textoCoords(px, py))) then Mc.Latido() end
end

local function rueda(_, delta)
	if sinArte or type(delta) ~= "number" then return end
	local x, y = cursor()
	-- (siguiéndote, el zoom va desde el centro: tú no te sales de la vista)
	if siguiendo then x, y = nil, nil end
	zoomEn(meta.z * PASO ^ delta, x, y)
end
V.Rueda = rueda

local function alPresionar(_, boton)
	if sinArte then return end
	local x, y = cursor()
	if not x then return end
	if boton == "LeftButton" then
		-- gu, gv: el punto del mundo que agarraste; se queda bajo el cursor
		-- aunque el zoom cambie durante el arrastre (la rueda).
		local gu, gv = aMundo(x, y)
		arrastre = { x = x, y = y, cu = cu, cv = cv, gu = gu, gv = gv, movido = false, vu = 0, vv = 0 }
		inercia = nil
		meta.cu, meta.cv, meta.u = nil, nil, nil
		meta.z = z
	elseif boton == "RightButton" then
		arrastre = { derecho = true, x = x, y = y }
	end
end

-- Un zoom que sigue animándose al terminar un arrastre: su ancla pasa al
-- punto bajo el cursor de ahora (si no, la vista saltaría al ancla vieja).
local function reanclarZoom()
	if not meta.u then return end
	if inercia then meta.u = nil return end -- la inercia mueve; el zoom, desde el centro
	local x, y = cursor()
	if not x then
		local vw, vh = tamVista()
		x, y = vw / 2, vh / 2
	end
	meta.x, meta.y = x, y
	meta.u, meta.v = aMundo(x, y)
end

local finArrastre = -1 -- cuándo terminó el último arrastre con movimiento

-- Fin de un arrastre que movió el mapa.
local function terminarArrastre(a)
	-- Un arrastre rápido sigue solo un poco y se frena.
	local Wm, Hm = Lz.Tamano()
	local k = escala(z)
	local rapidez = sqrt((a.vu * k * Wm) ^ 2 + (a.vv * k * Hm) ^ 2)
	if rapidez > INERCIA_MIN and not (N.Ajuste("ui.reduceMotion")) then inercia = { vu = a.vu, vv = a.vv } end
	reanclarZoom()
	finArrastre = GetTime and GetTime() or 0
end

local function alSoltar(_, boton)
	if sinArte then return end
	local x, y = cursor()
	local a = arrastre
	arrastre = nil
	if boton == "RightButton" then
		if x and a and a.derecho and abs(x - a.x) + abs(y - a.y) < 6 then nuevoMarcador(x, y) end
		return
	end
	if boton ~= "LeftButton" or not a or a.derecho then return end
	if a.movido then
		terminarArrastre(a)
		return
	end
	if not x then return end
	if IsShiftKeyDown and IsShiftKeyDown() then
		nuevoMarcador(x, y)
		return
	end
	if IsControlKeyDown and IsControlKeyDown() then
		llevarme(x, y)
		return
	end
	local ahora = GetTime and GetTime() or 0
	if ahora - ultimoClic.t < DOBLE and abs(x - ultimoClic.x) < 8 and abs(y - ultimoClic.y) < 8 then
		zoomEn(meta.z * 2, x, y)
		ultimoClic.t = 0
	else
		ultimoClic.t, ultimoClic.x, ultimoClic.y = ahora, x, y
	end
end

-- Los pines y los puntos del grupo (Marcas.lua) se quedan el botón al
-- presionarlos: reenvían el izquierdo aquí para que arrastrar empezando sobre
-- uno también mueva el mapa.
function V.Presionar(boton)
	if boton == "LeftButton" then alPresionar(nil, boton) end
end

-- Al soltar sobre un pin: solo actúa si el arrastre movió el mapa (-> true).
function V.SoltarArrastre(boton)
	local a = arrastre
	if sinArte or boton ~= "LeftButton" or not a or a.derecho then return false end
	arrastre = nil
	if not a.movido then return false end
	terminarArrastre(a)
	return true
end

-- Si el clic de un pin viene de soltar un arrastre (no debe dispararse).
function V.RecienArrastrado()
	if arrastre and arrastre.movido then return true end
	local ahora = GetTime and GetTime() or 0
	return ahora - finArrastre < 0.1
end

local function arrastrar(dt)
	local a = arrastre
	if not a or a.derecho then return false end
	if not (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then
		arrastre = nil
		if a.movido then reanclarZoom() end
		return false
	end
	local x, y = cursor()
	if not x then return false end
	local dx, dy = x - a.x, y - a.y
	if not a.movido and abs(dx) + abs(dy) < 3 then return false end
	a.movido = true
	tocada = true
	if siguiendo then V.Seguir(false) end
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local k = escala(z)
	-- El punto agarrado bajo el cursor, con el zoom de ahora (sin zoom de por
	-- medio es lo mismo que mover el centro lo que se movió el cursor).
	local nu, nv = a.gu - (x - vw / 2) / (k * Wm), a.gv - (y - vh / 2) / (k * Hm)
	-- La rapidez del arrastre (suavizada), para la inercia al soltar.
	if dt > 0 then
		local f = min(1, dt * 18)
		a.vu = a.vu + ((nu - cu) / dt - a.vu) * f
		a.vv = a.vv + ((nv - cv) / dt - a.vv) * f
	end
	cu, cv = nu, nv
	return true
end

local encuadrar -- (abajo, con V.Abrir)

local function alActualizar(_, dt)
	dt = type(dt) == "number" and dt or 0
	if porEncuadrar and encuadrar then encuadrar() pintarZoom() end
	-- El zoom primero: el arrastre se acomoda al zoom de este mismo cuadro.
	if animar(dt) then sucio = true end
	if arrastrar(dt) then sucio = true end
	if sucio then
		colocar()
	elseif soloLienzo then
		recolocarLienzo()
	elseif Mc.Faltaron and Mc.Faltaron() then
		aparte(Mc.Completar) -- (1.5.6: los pines que no se alcanzaron a crear en el cuadro anterior)
	end
	reloj = reloj + dt
	if reloj >= LATIDO then
		reloj = 0
		V.Asomar()
		if not sucio then
			Mc.Latido()
			aparte(Tr.Latido)
			if M.Rastro then aparte(M.Rastro.Latido) end
		end
		seguir()
		actualizarPie()
	elseif not sucio then
		-- 1.5.1 (visual): tu flecha en cada cuadro, no a saltos de 0,1 s.
		aparte(Mc.MoverYo)
	end
	relojTitulo = relojTitulo + dt
	if relojTitulo >= 0.5 then
		relojTitulo = 0
		actualizarTitulo()
		pintarBotones()
		pintarZoom()
	end
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------

-- El tamaño se guarda en mundo.ventana ({ ancho, alto }); el lugar lo
-- guarda la ventana del Kit. (El formato viejo era { punto, x, y, ancho, alto }.)
local function tamanoGuardado()
	local g = N.Ajuste("mundo.ventana")
	if type(g) ~= "table" then return nil end
	if type(g[1]) == "string" then return tonumber(g[4]), tonumber(g[5]) end
	return tonumber(g.ancho), tonumber(g.alto)
end

local function guardarTamano()
	N.PonerAjuste("mundo.ventana", { ancho = floor(F:GetWidth() + 0.5), alto = floor(F:GetHeight() + 0.5) })
	-- Cambiar el tamaño mueve el ancla de la ventana: su lugar se guarda como
	-- lo guarda la ventana del Kit al arrastrarla (AlfaNucleoDB.kit.ventanas).
	local p, _, rp, x, y = F:GetPoint(1)
	if p then
		local d = N.Datos("kit")
		d.ventanas = type(d.ventanas) == "table" and d.ventanas or {}
		d.ventanas[NOMBRE] = { p, rp, floor((tonumber(x) or 0) + 0.5), floor((tonumber(y) or 0) + 0.5) }
	end
end

local function tamanoInicial()
	local uw, uh = UIParent:GetWidth() or 1280, UIParent:GetHeight() or 800
	local w, h = tamanoGuardado()
	if not w then
		w = min(1120, floor(uw * 0.72))
		h = min(floor(uh * 0.82), floor(w * 0.68))
	end
	return max(ANCHO_MIN, min(w, uw)), max(ALTO_MIN, min(h or ALTO_MIN, uh))
end

local function botonCab(icono, ayuda, fn, texto)
	local b = K.BotonIcono(F.Cabecera, icono, fn, { tam = 30, icono = 16, ayuda = ayuda, ayudaTexto = texto })
	return b
end

-- El engrane: el estilo del mapa (terreno o clásico; 1.5.0: el terreno volvió) y las
-- opciones de Mundo.
-- 1.8.3 (23): cuántos botones del mapa se ven (sin la X): capas, «Llévame a…», buscar, «Más» y los tres de la
-- esquina (acercar, alejar, centrar). Eran 16.
function V.BotonesAVista()
	local n = 0
	if not F then return 0 end
	for _, campo in ipairs({ "BCapas", "BCerca", "BBuscar", "BAjustes", "Mas", "Menos", "Centrar", "BJuego", "BLimpio", "BMarcas", "BSeguir" }) do
		local b = F[campo]
		if b and b.IsShown and b:IsShown() then n = n + 1 end
	end
	return n
end
function V.UsoMenu(clave)
	local U = N.Uso
	if U and U.Anotar then pcall(U.Anotar, V.USO, clave) end
end
local function menuAjustes(boton)
	-- 1.8.3 (23): lo que se usa menos que centrar, buscar, «Llévame a…» y las capas: en «Más».
	local n = tonumber(Mk.Cuantos()) or 0
	local opciones = {
		{ valor = "limpio", texto = L["Modo limpio"], icono = Capas.Limpio() and "ic-exito" or "ic-descubrir" },
		{ valor = "marcas", texto = n > 0 and (L["Tus marcadores"] .. "  \194\183  " .. n) or L["Tus marcadores"], icono = "ic-huella" },
		{ valor = "seguir", texto = L["Seguirme"], icono = siguiendo and "ic-exito" or "ic-seguir" },
		{ valor = "juego", texto = L["Ir al mapa del juego"], icono = "ic-mapa" },
		{ separador = true },
	}
	for _, o in ipairs(M.OpcionesEstilo and M.OpcionesEstilo() or {}) do opciones[#opciones + 1] = o end
	if #opciones > 0 then opciones[#opciones + 1] = { separador = true } end
	opciones[#opciones + 1] = { valor = "opciones", texto = L["Más opciones en la página Mundo"], icono = "ic-ajustes" }
	local actual = N.Ajuste("mundo.estiloMapa") == "clasico" and "clasico" or "terreno"
	K.Menu(boton, opciones, actual, function(v)
		if v == "limpio" then
			V.UsoMenu("limpio")
			Capas.AlternarLimpio()
		elseif v == "marcas" then
			V.UsoMenu("marcas")
			PM.Alternar(boton)
			pintarBotones()
		elseif v == "seguir" then
			V.UsoMenu("seguir")
			if not siguiendo and not Geo.Jugador() then
				V.Decir(L["Aquí el juego no da tu posición (por ejemplo, dentro de una mazmorra)."], "info")
			else
				V.Seguir(not siguiendo)
			end
		elseif v == "juego" then
			V.UsoMenu("juego")
			V.AlMapaDelJuego()
		elseif v == "opciones" then
			N.Abrir("mundo")
		elseif v == "terreno" or v == "clasico" then
			N.PonerAjuste("mundo.estiloMapa", v)
		end
	end, 280)
	-- Junto al borde derecho de la ventana: el menú se abre hacia la izquierda.
	local m = _G.AlfaKitMenu
	if m and m:IsShown() then
		m:ClearAllPoints()
		m:SetPoint("TOPRIGHT", boton, "BOTTOMRIGHT", 0, -4)
	end
end

local function botonZoom(padre, texto, fn, ayuda)
	local b = K.Boton(padre, texto, fn, { tipo = "secundario", ancho = 32 })
	b:SetAncho(32)
	b:SetHeight(32)
	K.ConInfo(b, ayuda, nil)
	return b
end

local function construir()
	local w, h = tamanoInicial()
	F = K.Ventana({ nombre = NOMBRE, titulo = L["Mapa de Alfa"], subtitulo = " ", icono = "ic-mundo",
		ancho = w, alto = h,
		alAbrir = function(self)
			mostrado.zona, mostrado.coords = -1, nil
			asomado = nil
			V.Asomar(false)
			pintarBotones(true)
			actualizarTitulo()
			mostrarAtajos()
		end,
		alCerrar = function()
			-- 1.5.1: la vista que dejaste, por si vuelves pronto (mundo.recordarVista).
			-- (solo si la moviste: si no, al reabrir se abre sobre ti, como siempre)
			if not sinArte and tocada and not porEncuadrar then dejada = { cu = cu, cv = cv, z = z, t = GetTime and GetTime() or 0 } end
			arrastre, inercia = nil, nil
			-- 1.7.9 (mejora 42): cerrado SOLTAR s (y fuera de pelea), el terreno se suelta (Lz.Soltar).
			if N.Una and Lz.Soltar then N.Una("mundo.soltarLienzo", V.SOLTAR, V.SoltarTerreno, { fueraDeCombate = true }) end
			V.SoltarMision() -- 1.7.9 (mejora 47): la misión que pediste ver se va con el mapa
			M.CerrarEmergentes()
			if M.Editor and M.Editor.Visible() then M.Editor.Cerrar() end
		end })
	F:SetResizable(true)
	if F.SetResizeBounds then F:SetResizeBounds(ANCHO_MIN, ALTO_MIN) elseif F.SetMinResize then F:SetMinResize(ANCHO_MIN, ALTO_MIN) end
	local c = F.Cabecera

	-- Los botones de la cabecera, de derecha a izquierda junto a la X.
	-- 1.8.3 (23): solo lo que se usa: capas, «Llévame a…» y buscar; lo demás (modo limpio, marcadores, seguirme,
	-- el mapa del juego, el estilo) va en «Más» (el engrane de siempre). Nada se borró: cambió de lugar.
	F.BBuscar = botonCab("ic-buscar", L["Buscar un lugar y leyenda"], function(self)
		if M.Buscar then M.Buscar.Alternar(self) end
	end, L["Escribe una zona, una ciudad o uno de tus marcadores y el mapa va hasta ahí. Sin escribir nada, la leyenda: qué pinta cada capa."])
	F.BBuscar:SetPoint("RIGHT", c.Cerrar, "LEFT", -ESP.xs, 0)
	F.BAjustes = botonCab("ic-ajustes", L["Más"], function(self) menuAjustes(self) end,
		L["Modo limpio, tus marcadores, seguirme, el mapa del juego y el estilo del mapa."])
	F.BAjustes:SetPoint("RIGHT", F.BBuscar, "LEFT", -ESP.xs, 0)
	F.Sep = K.Linea(c, "linea", true)
	F.Sep:SetHeight(22)
	F.Sep:SetPoint("RIGHT", F.BAjustes, "LEFT", -ESP.s, 0)
	F.BCapas = botonCab("ic-capas", L["Capas de Alfa"], function(self)
		Panel.Alternar(self, { punto = "TOPRIGHT", relativo = "BOTTOMRIGHT", x = 0, y = -6, sinMapa = true })
		pintarBotones()
	end, L["Elige qué se ve en el mapa: guía, misiones, raros, viajes, zonas y lo que agregan otros módulos."])
	F.BMarcas = botonCab("ic-huella", L["Tus marcadores"], function(self)
		V.UsoMenu("marcas")
		PM.Alternar(self)
		pintarBotones()
	end)
	F.BMarcas:SetPoint("RIGHT", F.Sep, "LEFT", -ESP.s, 0)
	F.BCapas:SetPoint("RIGHT", F.BMarcas, "LEFT", -ESP.xs, 0)
	-- Buscar cerca (Alfa_Rutas): solo se ve si su API está; se mira otra vez al hacer clic.
	F.BCerca = botonCab("ic-cerca", L["Llévame a… (vuelo, posada, banco)"], function(self)
		if hayCerca() then K.Llamar(AlfaCerca.Menu, self) end
	end)
	F.BCerca:SetPoint("RIGHT", F.BCapas, "LEFT", -ESP.xs, 0)
	acomodarTitulo()
	c.Subtitulo:SetWordWrap(false)

	-- La vista del mapa
	vista = CreateFrame("Frame", nil, F.Cuerpo)
	vista:EnableMouse(true)
	vista:EnableMouseWheel(true)
	vista.Fondo = K.Plano(vista, "hundido", "BACKGROUND", -8)
	vista.Fondo:SetAllPoints(vista)
	vista:SetScript("OnMouseWheel", N.Protegido(rueda))
	vista:SetScript("OnMouseDown", N.Protegido(alPresionar))
	vista:SetScript("OnMouseUp", N.Protegido(alSoltar))
	vista:SetScript("OnSizeChanged", function() sucio = true end)
	vista:SetScript("OnUpdate", N.Protegido(alActualizar))
	F.Vista = vista
	local lienzo = Lz.Crear(vista)
	Mc.Crear(vista)
	-- Tu camino (1.2.1): la ruta, el vuelo y el destino, entre el arte y los pines.
	Tr.Crear(vista)
	if M.Rastro then M.Rastro.Crear(vista) end -- 1.3.7c: tu camino de hoy, bajo la ruta
	Tr.alVerCamino = function() V.VerCamino() end
	if not lienzo then
		sinArte = true
		F.SinArte = K.Vacio(vista, { lobo = "vacio", titulo = L["Este cliente no da el arte del mapa"],
			texto = L["No se puede dibujar el mapa continuo. El mapa del juego sigue funcionando con todas las capas de Alfa."],
			accion = { texto = L["Ir al mapa del juego"], icono = "ic-mapa", alClic = function() V.AlMapaDelJuego() end } })
		F.SinArte:Acomodar(420)
		F.SinArte:SetPoint("CENTER", vista, "CENTER", 0, 0)
	end

	-- Zoom y centrar, abajo a la derecha de la vista.
	local zoom = CreateFrame("Frame", nil, vista)
	F.Zoom = zoom
	zoom:SetSize(32, 32 * 3 + ESP.xs * 2)
	zoom:SetPoint("BOTTOMRIGHT", vista, "BOTTOMRIGHT", -ESP.m, ESP.m)
	-- Encima del lienzo y de los pines (Marcas: hasta ~100 sobre su capa).
	zoom:SetFrameLevel(vista:GetFrameLevel() + (Lz.NIVELES or 30) + 130)
	if Mc.NoTapar then Mc.NoTapar(zoom) end
	F.Mas = botonZoom(zoom, "+", function() zoomEn(meta.z * 2) pintarZoom() end, L["Acercar"])
	F.Mas:SetPoint("TOP", zoom, "TOP", 0, 0)
	F.Menos = botonZoom(zoom, "\226\128\147", function() zoomEn(meta.z / 2) pintarZoom() end, L["Alejar"])
	F.Menos:SetPoint("TOP", F.Mas, "BOTTOM", 0, -ESP.xs)
	-- 1.5.7 (oficios, P5): con el ícono de tu personaje (antes el de los raros) y, si ya
	-- estabas centrado, lo dice («Aquí estás») en vez de no hacer nada que se vea.
	F.Centrar = K.BotonIcono(zoom, "ic-personaje", function()
		local u0, v0, z0 = meta.cu or cu, meta.cv or cv, meta.z
		if not centrarEnMi(true) then
			V.Decir(L["Aquí el juego no da tu posición (por ejemplo, dentro de una mazmorra)."], "info")
		elseif V.YaCentrado(u0, v0, z0) then
			V.Decir(L["Aquí estás: el mapa ya está centrado en ti."], "info")
		end
		pintarZoom()
	end, { tam = 32, icono = 16, tipo = "secundario", ayuda = L["Centrar en mí"] }) -- 1.4.7 (U51): igual en el mapa de la mazmorra
	F.Centrar:SetPoint("TOP", F.Menos, "BOTTOM", 0, -ESP.xs)
	-- 1.5.1: «Seguirme» (la vista va tras de ti; se apaga al arrastrar el mapa). 1.8.3 (23): ahora en «Más».
	pintarSeguir = function() end

	-- Pie: zona bajo el cursor, ayuda y coordenadas.
	local pie = CreateFrame("Frame", nil, F.Cuerpo)
	pie:SetHeight(PIE - BORDE)
	pie.Linea = K.Linea(pie, "linea")
	pie.Linea:SetPoint("TOPLEFT", pie, "TOPLEFT", 0, 0)
	pie.Linea:SetPoint("TOPRIGHT", pie, "TOPRIGHT", 0, 0)
	F.Zona = K.Texto(pie, "etiqueta", "texto")
	F.Zona:SetPoint("LEFT", pie, "LEFT", ESP.base, 0)
	F.Zona:SetWordWrap(false)
	F.Niveles = K.Texto(pie, "numero", "mision")
	F.Niveles:SetPoint("LEFT", F.Zona, "RIGHT", ESP.m, 0)
	F.Niveles:SetWordWrap(false)
	F.Ayuda = K.Texto(pie, "pequeno", "textoTenue")
	F.Ayuda:SetPoint("LEFT", pie, "LEFT", ESP.base, 0)
	F.Ayuda:SetWordWrap(false)
	K.Escribir(F.Ayuda, L["Rueda: zoom  \194\183  Arrastra: mover  \194\183  Clic derecho: marcador  \194\183  Ctrl+clic: llévame"])
	F.Coords = K.Texto(pie, "numero", "textoSuave")
	F.Coords:SetPoint("RIGHT", pie, "RIGHT", -36, 0)
	F.Coords:SetJustifyH("RIGHT")
	F.Ayuda:SetPoint("RIGHT", F.Coords, "LEFT", -ESP.m, 0)
	F.Pie = pie

	-- Asa para cambiar el tamaño.
	local asa = CreateFrame("Button", nil, F)
	asa:SetSize(16, 16)
	asa:SetFrameLevel(F:GetFrameLevel() + 40)
	asa.t = K.Icono(asa, "resize", 16, "textoTenue", "OVERLAY")
	asa.t:SetAllPoints()
	asa:SetScript("OnEnter", function(self) K.SetIcono(self.t, "resize", "texto") end)
	asa:SetScript("OnLeave", function(self) K.SetIcono(self.t, "resize", "textoTenue") end)
	asa:SetScript("OnMouseDown", function() if F.StartSizing then F:StartSizing("BOTTOMRIGHT") end end)
	asa:SetScript("OnMouseUp", function()
		F:StopMovingOrSizing()
		guardarTamano()
		sucio = true
	end)
	K.ConInfo(asa, L["Cambiar el tamaño"], nil)

	-- El marco sigue el estilo de Alfa: en Clásico WoW el borde del cuadro de
	-- diálogo es ancho, y el mapa, el pie y el asa se meten dentro de él.
	K.Pintar({ vista, pie, asa }, function(x)
		local izq, der, abajo, esquina = BORDE, BORDE, BORDE, 6
		local mj = K.Clasico() and K.MARCOS and K.MARCOS.dialogo
		if mj then izq, der, abajo, esquina = mj.izq, mj.der, mj.abajo, mj.der + 2 end
		x[1]:ClearAllPoints()
		x[1]:SetPoint("TOPLEFT", F.Cuerpo, "TOPLEFT", izq, 0)
		x[1]:SetPoint("BOTTOMRIGHT", F.Cuerpo, "BOTTOMRIGHT", -der, PIE + abajo - BORDE)
		x[2]:ClearAllPoints()
		x[2]:SetPoint("BOTTOMLEFT", F.Cuerpo, "BOTTOMLEFT", izq, abajo)
		x[2]:SetPoint("BOTTOMRIGHT", F.Cuerpo, "BOTTOMRIGHT", -der, abajo)
		x[3]:ClearAllPoints()
		x[3]:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -esquina, esquina)
		sucio = true
	end)

	Capas.AlCambiar(function()
		sucio = true
		pintarBotones()
		if F:IsShown() then actualizarTitulo() end
	end)
	-- 1.7.9 (39): el mapa cuenta en N.Uso como una página («mapa»): sus botones con su clave (V.USO_CLAVES).
	F.alfaPagina = V.USO
	for campo, clave in pairs(V.USO_BOTONES) do
		if F[campo] then F[campo].alfaUso = clave end
	end
	Mk.AlCambiar(function()
		sucio = true
		pintarBotones()
	end)
end

-- Por encima del mapa del juego si está abierto (su estrato, uno más).
local SIGUIENTE = { LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN", FULLSCREEN = "FULLSCREEN_DIALOG" }
local function estrato()
	local mapa = WorldMapFrame
	if mapa and mapa.IsShown and mapa:IsShown() and mapa.GetFrameStrata then
		local s = SIGUIENTE[mapa:GetFrameStrata() or ""]
		if s then return s end
	end
	return "HIGH"
end

-- mapa: uiMapID para encuadrar (nil: tu zona, o el mundo si no hay posición).
function V.Abrir(mapa)
	if not F then construir() end
	if not F:IsShown() and N.Uso and N.Uso.Visita then N.Uso.Visita(V.USO) end -- 1.7.9 (39): una vez por apertura
	-- 1.5.6 (R5): lo usas: desde la próxima sesión, lo suyo se arma en un rato libre (V.PrepararEnLibre).
	local dm = N.Datos("mundo")
	if dm.usaMapa ~= true then dm.usaMapa = true end
	F:SetFrameStrata(estrato())
	F:Abrir()
	if sinArte and Lz.Reintentar and Lz.Reintentar() then
		sinArte = false
		if F.SinArte then F.SinArte:Hide() end
		sucio = true
	end
	if sinArte then return end
	Mc.PrepararDatos()
	if M.Entradas then M.Entradas.Preparar() end
	-- El encuadre espera a que la vista tenga su tamaño (el primer cuadro).
	porEncuadrar = { mapa = mapa }
	-- 1.5.1: reabrir pronto (sin pedir otro lugar) vuelve a la vista que dejaste.
	local d = dejada
	local ahora = GetTime and GetTime() or 0
	if not mapa and d and N.Ajuste("mundo.recordarVista") ~= false and ahora - d.t < RECORDAR then
		porEncuadrar = { u = d.cu, v = d.cv, z = d.z }
	end
	dejada, tocada = nil, false
	sucio = true
end

-- 1.8.6 (M3): con la meta lejos (no cabe en la vista de tu zona) el mapa abre centrado en la ruta, de ti a la meta,
-- en vez de en ti con la meta fuera de la vista. Solo al abrir sin pedir una zona. -> true si encuadró
function V.AbrirEnRuta()
	local Tr = M.Trayecto
	if not (Tr and Tr.Encuadre) then return false end
	local u0, v0, u1, v1 = Tr.Encuadre()
	if not u0 then return false end
	local u, v, mapa = Geo.Jugador()
	if not u then return false end
	local Cc = N.Cliente
	local zona = Cc and type(Cc.ZonaUnidad) == "function" and Cc.ZonaUnidad("player") or mapa
	local zonaZ = zoomPara(zona) or zoomPara(mapa) or 12
	local zz, cx, cy = zoomCaja({ u0, v0, u1, v1 })
	if not zz or zz >= zonaZ * 0.9 then return false end
	cu, cv, z = cx, cy, max(Z_MIN, min(Z_MAX, zz, tope(cx, cy)))
	meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
	sucio = true
	pintarZoom()
	return true
end

function encuadrar()
	local p = porEncuadrar
	local vw = tamVista()
	if not p or vw < 20 then return end
	porEncuadrar = nil
	if p.caja then
		-- 1.7.9 (mejora 47): que quepa todo lo de una misión
		local zz, u, v = zoomCaja(p.caja)
		if zz then
			cu, cv, z = u, v, max(Z_MIN, min(Z_MAX, zz, tope(u, v)))
			meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
			sucio = true
			return
		end
	end
	if p.u then
		-- (1.5.1: una vista recordada vuelve tal cual, sin topes de nitidez nuevos)
		if p.z and not p.mapa then
			cu, cv, z = p.u, p.v, max(Z_MIN, min(Z_MAX, p.z))
			meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
			sucio = true
			return
		end
		local zz = p.z or min(26, p.mapa and zoomPara(p.mapa) or 12)
		cu, cv, z = p.u, p.v, max(Z_MIN, min(Z_MAX, zz, tope(p.u, p.v)))
		meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
		sucio = true
		return
	end
	local zz, u, v = nil, nil, nil
	if type(p.mapa) == "number" then zz, u, v = zoomPara(p.mapa) end
	if zz then
		cu, cv, z = u, v, max(Z_MIN, min(Z_MAX, zz, tope(u, v)))
		meta.z, meta.cu, meta.cv, meta.u = z, nil, nil, nil
	elseif p.mapa == nil and V.AbrirEnRuta() then
		return
	elseif not centrarEnMi(false, true) then
		cu, cv, z = 0.5, 0.5, 1
		meta.z, meta.cu, meta.cv, meta.u = 1, nil, nil, nil
	end
	sucio = true
end

function V.Cerrar() if F then F:Cerrar() end end

-- 1.7.9 (mejora 42): el terreno del mapa cerrado, fuera de memoria (abierto o en pelea, nada).
V.SOLTAR = 120
function V.SoltarTerreno()
	if V.Visible() or (InCombatLockdown and InCombatLockdown()) then return 0 end
	return Lz.Soltar and Lz.Soltar() or 0
end
-- La vista de ahora: centro (0..1 del mundo) y zoom.
function V.Vista() return cu, cv, z end
function V.Visible() return F and F:IsShown() or false end
-- 1.5.0 (carga contra la 1.4.6): ¿algún mapa a la vista (el de Alfa o el del juego)? Lo que
-- solo pinta en el mapa (Peligros, Servicios) arma sus índices entonces, no al entrar.
function M.MapaAbierto()
	if V.Visible() then return true end
	local w = rawget(_G, "WorldMapFrame")
	return w ~= nil and w.IsShown ~= nil and w:IsShown() and true or false
end
function V.Alternar(mapa)
	if V.Visible() then V.Cerrar() else V.Abrir(mapa) end
end

---------------------------------------------------------------------------
-- 1.5.6 (R5): si ya usas el mapa de Alfa, lo que pide al abrirse se arma antes,
-- en un rato libre después de entrar (fuera de combate y por partes, con el
-- presupuesto de N.Tarea): los índices de peligros y raros, de entrenadores,
-- provisiones y servicios, y de misiones por color (con los datos de Alfa ya
-- cargados por la guía: nada se carga para esto), y lo de otros módulos que lo
-- pida (AlfaMundo.AlPrepararMapa: los nodos de tu zona, Recolección). Así la
-- primera apertura no los arma con el mapa a la vista. Quien nunca abre el mapa
-- no paga nada.
---------------------------------------------------------------------------
local PREPARAR_TRAS = 40 -- s después de entrar
local preparadores = {}
V.reintentos = 0
function V.AlPrepararMapa(fn) if type(fn) == "function" then preparadores[#preparadores + 1] = fn end end

function V.UsaMapa() return N.Datos("mundo").usaMapa == true end

-- -> true si pidió algo
function V.PrepararEnLibre()
	if F and F:IsShown() then return false end -- (abierto: ya se arma solo)
	if not V.UsaMapa() then return false end
	if InCombatLockdown and InCombatLockdown() then
		if N.FueraDeCombate then N.FueraDeCombate("mundo.prepararMapa", function() N.Despues(2, V.PrepararEnLibre) end) end
		return false
	end
	local pidio = false
	local D = rawget(_G, "AlfaDatos")
	local listos = type(D) == "table" and type(D.Listo) == "function" and D.Listo()
	-- (los datos de Alfa los carga la guía al entrar; si aún no llegan, se vuelve a mirar
	-- en un minuto, unas pocas veces: esto nunca los carga por su cuenta)
	if not listos and V.reintentos < 3 then
		V.reintentos = V.reintentos + 1
		N.Despues(60, function() if N.AlLibre then N.AlLibre("mundo.prepararMapa", V.PrepararEnLibre, 4, { tipo = "pesado" }) else V.PrepararEnLibre() end end)
	end
	if listos then
		local Pe, Sv, Mc2 = M.Peligros, M.Servicios, M.MisionesColor
		if Pe and Pe.Indexar and (N.Ajuste("mundo.peligros") ~= false or N.Ajuste("mundo.raros") ~= false) then
			pcall(Pe.Indexar, nil, true)
			pidio = true
		end
		if Sv and Sv.Indexar then pidio = (pcall(Sv.Indexar, nil, true)) or pidio end
		if Mc2 and Mc2.Indexar and (not Mc2.Activa or Mc2.Activa()) then -- (1.7.9, 40: la capa es «Misiones que puedes aceptar»)
			pcall(Mc2.Indexar, nil, true)
			pidio = true
		end
	end
	for _, fn in ipairs(preparadores) do
		local ok, si = pcall(fn)
		if ok and si then pidio = true end
	end
	return pidio
end

if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		N.Despues(PREPARAR_TRAS, function()
			if not V.UsaMapa() then return end
			if N.AlLibre then
				N.AlLibre("mundo.prepararMapa", V.PrepararEnLibre, 4, { tipo = "pesado" })
			else
				V.PrepararEnLibre()
			end
		end)
	end)
end

-- 1.3.9 (78): la vista va hasta una zona, un continente o una ciudad (Buscar.lua).
function V.IrAZona(mapa)
	if type(mapa) ~= "number" then return end
	if not V.Visible() then
		V.Abrir(mapa)
		return
	end
	local zz, u, v = zoomPara(mapa)
	if zz then irA(u, v, min(Z_MAX, zz)) end
end

-- 1.7.9 (mejora 45): la zona en el centro de la vista (con el mapa abierto y de cerca), para
-- que la lupa entienda «45 60» en lo que estás viendo. -> mapa | nil
function V.ZonaEnVista()
	if not V.Visible() or z < 3 then return nil end
	local _, zona = Geo.Cadena(cu, cv)
	return zona
end

-- La vista va hasta un marcador (abre el mapa si hace falta).
function V.IrAMarcador(m)
	local u, v = Geo.DeMapa(m.mapa, m.x, m.y)
	if not u then return end
	if not V.Visible() then
		-- El zoom se mide al encuadrar: antes de abrirla por primera vez la
		-- vista no existe (ni tiene tamaño).
		V.Abrir()
		porEncuadrar = { u = u, v = v, mapa = m.mapa }
		return
	end
	irA(u, v, max(z, min(26, zoomPara(m.mapa) or 12)))
end

---------------------------------------------------------------------------
-- 1.7.9 (mejora 47): «Ver en el mapa» una sola misión (Mis misiones, clic derecho en su renglón).
-- Abre el mapa de Alfa encuadrado en lo de esa misión (MisionesMapa: dónde se hace o a quién
-- entregarla) y la pinta en su propia capa (V.CAPA_MISION), sin tocar tus capas; se va al cerrar
-- el mapa o al pedir otra. -> true si había algo que enseñar
--   V.VerMision(q)  V.MisionVista() -> q | nil  V.SoltarMision()
---------------------------------------------------------------------------
V.CAPA_MISION = "quests.una"
V.HOLGURA_MISION = 0.012 -- (en 0..1 del mundo: lo de un solo punto se ve con algo de alrededor)
local misionVista

function zoomCaja(caja)
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local base = min(vw / Wm, vh / Hm)
	if not (base > 0) then return nil end
	local u0, v0, u1, v1 = caja[1], caja[2], caja[3], caja[4]
	local h = V.HOLGURA_MISION
	local w, hh = max(u1 - u0, h), max(v1 - v0, h)
	local zz = min(vw / (w * Wm), vh / (hh * Hm)) / base * 0.75
	return min(zz, 26), (u0 + u1) / 2, (v0 + v1) / 2
end

function V.MisionVista() return misionVista end

function V.SoltarMision()
	if not misionVista then return end
	misionVista = nil
	local Pn = N.Pines
	if Pn and Pn.Limpiar then Pn.Limpiar(V.CAPA_MISION) end
end

function V.VerMision(q)
	q = tonumber(q)
	local MM = M.MisionesMapa
	local pines = q and MM and MM.PinesMision and MM.PinesMision(q)
	if type(pines) ~= "table" or #pines == 0 then return false end
	local u0, v0, u1, v1
	for _, p in ipairs(pines) do
		local u, v = Geo.DePin(p)
		if u and v then
			u0, v0 = min(u0 or u, u), min(v0 or v, v)
			u1, v1 = max(u1 or u, u), max(v1 or v, v)
		end
	end
	if not u0 then return false end
	local Pn = N.Pines
	if not (Pn and Pn.Capa) then return false end
	local caja = { u0, v0, u1, v1 }
	-- (primero se abre: la primera vez, armar la ventana la cierra una vez y eso suelta la misión)
	local abrir = not V.Visible()
	if abrir then V.Abrir() end
	Pn.Capa(V.CAPA_MISION, pines, { mundo = false, minimapa = false })
	misionVista = q
	if abrir then
		porEncuadrar = { caja = caja }
	else
		local zz, u, v = zoomCaja(caja)
		if zz then irA(u, v, zz) end
	end
	return true
end
if type(rawget(_G, "AlfaMundo")) == "table" then
	AlfaMundo.VerMision = function(q) return V.VerMision(q) end
	AlfaMundo.MisionConLugar = function(q)
		local MM = M.MisionesMapa
		return MM and MM.TieneLugar and MM.TieneLugar(q) or false
	end
end

-- La ficha del camino (Trayecto.lua): la vista se desliza hasta que se ve
-- todo, de ti al destino (1.2.1).
function V.VerCamino()
	if not (F and F:IsShown()) or sinArte then return end
	local u0, v0, u1, v1 = Tr.Encuadre()
	if not u0 then return end
	local Wm, Hm = Lz.Tamano()
	local vw, vh = tamVista()
	local base = min(vw / Wm, vh / Hm)
	if not (base > 0) then return end
	local w, h = max(u1 - u0, 1e-4), max(v1 - v0, 1e-4)
	local zz = min(vw / (w * Wm), vh / (h * Hm)) / base * 0.8
	irA((u0 + u1) / 2, (v0 + v1) / 2, max(Z_MIN, min(zz, 26)))
end

-- Al mapa del juego en la zona que ves (desde un addon no se abre en combate:
-- su abridor del cliente, N.Cliente.AbrirMapa, no contamina el mapa).
function V.AlMapaDelJuego()
	local C = N.Cliente
	if not C.PuedeAbrirMapa() then
		V.Decir(L["Con la interfaz de mando el mapa del juego se abre con su tecla."], "info")
		return
	end
	local zona
	if V.Visible() then
		-- Desde el mapa de Alfa: la zona que miras.
		local _, enVista = Geo.Cadena(cu, cv)
		zona = enVista or (z >= 1.5 and Geo.Cadena(cu, cv)) or nil
	else
		-- 1.3.2: desde la página (el mapa de Alfa cerrado): donde estás, no la
		-- última vista del mapa de Alfa.
		local mapa = C.PosicionEnMapa()
		zona = type(mapa) == "number" and mapa or nil
	end
	if C.AbrirMapa(zona) then
		V.Cerrar()
	else
		V.Decir(L["En combate el mapa del juego no se abre desde Alfa: usa el de Alfa."])
	end
end

-- Lo que cambia el arte (exploración, zonas sin descubrir, detalle).
function V.RehacerArte()
	if F and not sinArte then
		Lz.Rehacer()
		sucio = true
	end
end

function V.Detalle()
	if F and not sinArte then
		Lz.Detalle()
		sucio = true
	end
end

-- Terreno o clásico (mundo.estiloMapa).
function V.Estilo()
	if F and not sinArte then
		Lz.Estilo()
		sucio = true
	end
end

-- Para el contrato público (AlfaMundo.Abrir / Alternar / Cerrar).
local API = AlfaMundo
API.Abrir = V.Abrir
API.Alternar = V.Alternar
API.Cerrar = V.Cerrar
-- 1.5.6 (R5): fn() -> true si armó algo; corre en un rato libre tras entrar, si usas el mapa.
API.AlPrepararMapa = V.AlPrepararMapa

-- Las zonas (y ciudades) que el mapa continuo muestra ahora con su arte, o
-- nil si está cerrado: así un módulo publica sus pines solo de lo que se ve
-- (Recolección). 1.1.8.
-- 1.5.0: el zoom del mapa de Alfa ahora (el de las capas: Capas.lua `zoom`), o nil cerrado.
API.ZoomVista = function()
	if not (F and F:IsShown()) then return nil end
	return M.Marcas and M.Marcas.Zoom and M.Marcas.Zoom() or nil
end

API.ZonasALaVista = function()
	if not (F and F:IsShown()) then return nil end
	local ids = {}
	for _, lista in ipairs({ Lz.Zonas() or {}, Lz.Ciudades() or {} }) do
		for _, z in ipairs(lista) do
			if z.visible then ids[#ids + 1] = z.id end
		end
	end
	return ids
end
