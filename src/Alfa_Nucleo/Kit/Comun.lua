-- Alfa - Kit: lo que la interfaz de Alfa usaba del motor, ahora en el Kit (1.4.8).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Los módulos ya no le piden al motor (A.Theme, A.UI, A.Anim, A.GamepadUI...):
-- usan estos nombres (la tabla vieja -> nueva: tools/migrar.py, KIT).
--
--   K.ColorClase(archivo) -> r, g, b | nil   el color de una clase ("DRUID"; nil = la tuya)
--   K.Acento() -> r, g, b                    el acento en uso (tuyo, de tu clase o del estilo)
--   K.Legible(r, g, b) -> r, g, b            un color de fuera de la paleta llevado a que se
--                                            lea sobre el fondo más claro (y K.Legible(c, fondos,
--                                            minimo) como siempre: Tokens.lua)
--   K.Letra(rol) -> archivo, tamaño, banderas   la letra de un rol del aspecto («body», «title»...)
--   K.Letra(fs, rol) -> fs                   pone esa letra en un texto y la sigue al cambiar el aspecto
--   K.PonerCara(fs, archivo, tam, banderas)  cambia la letra solo si es otra (y cae a la del juego)
--   K.LetraDeEscritura(texto) -> ruta | nil  la letra del juego para un texto en hangul o chino
--   K.AspectoExterno() -> primitivas | nil   lo que EllesmereUI le dio a Alfa (si está)
--   K.SigueAcentoClase(), K.SigueAcentoExterno(), K.SigueLetraExterna()   de dónde salen el acento y la letra
--   K.FamiliaLetra() -> "inter" | "fira" | "opensans" | "game"; K.EscalaTexto() -> 0.8-1.4; K.Escalon(tam)
--   K.Colorear(region, color, alfa), K.TextoAspecto(padre, rol, color, capa),
--   K.TexturaAspecto(padre, capa, medio, color, sub)   piezas con la letra y el color del aspecto
--   K.ReescribirEn(marco)                    los textos del Kit de una ventana, escritos otra vez un cuadro después
--   K.Contorno(fs, si)                       texto con contorno (se lee sobre cualquier fondo)
--   K.Medio(nombre) -> ruta                  una textura de Alfa (Media\UI\<nombre>)
--   K.AlCambiarEstilo(fn)                    fn() cada vez que cambia el aspecto (estilo, acento, letra)
--   K.MarcoBajo(tipo, nombre, padre, plantilla)   = N.MarcoBajo (la regla de la interfaz de mando)
--   K.CerrarConEsc(nombre)                   = N.CerrarConEsc
--   K.Animar(obj, que, desde, hasta, seg, curva, alTerminar)   una animación corta: que = "alpha",
--                                            "width", "height" o "scale"; curva = "out", "inout",
--                                            "back", "linear", "in". Con «Menos movimiento»
--                                            (ui.reduceMotion) lo que se mueve salta al final y la
--                                            opacidad dura la mitad.
--                                            que = "valor": obj.alfaAlValor(obj, v) pinta cada paso.
--   K.PararAnimacion(obj, que), K.TerminarAnimacion(obj, que), K.Animando(obj, que), K.MenosMovimiento()
--   K.RAPIDO, K.ANIM = { rapido, base, lento }   las duraciones de la casa
--   K.Copiar(titulo, texto, op)              la ventanita para copiar un texto (seleccionado y con
--                                            el foco; Esc la cierra). op = { pista, icono } (también
--                                            { hint, icon }, como lo pedía el motor)

local _, N = ...
local K = N.Kit
local L = K.L

local type, pairs, ipairs, pcall, floor, min, max = type, pairs, ipairs, pcall, math.floor, math.min, math.max

-- 1.4.8 (paquete F): nada de aquí le pide al tema del motor. Los colores salen
-- de K.Color (Tokens.lua, la paleta del Kit); la letra, de la escala de abajo
-- (la misma del aspecto de Alfa: mismos archivos, tamaños y sombras); el
-- aviso de «cambió el aspecto», de K.AlRepintar.

local function secreto(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function ajuste(ruta) return N.Ajuste and N.Ajuste(ruta) end

---------------------------------------------------------------------------
-- EllesmereUI (si está): su acento, su color de panel y su letra. El Kit se
-- registra con él una sola vez y avisa a quien lo use (el tema del motor
-- escucha ALFA_ASPECTO_EXTERNO mientras siga).
---------------------------------------------------------------------------
local externo -- las primitivas de EllesmereUI, cuando su aviso llegó
function K.AspectoExterno() return externo end

local function alRecibirExterno(prim)
	if type(prim) ~= "table" then return end
	externo = prim
	if N.Emitir then pcall(N.Emitir, "ALFA_ASPECTO_EXTERNO", prim) end
	if prim.OnLooksChanged then
		pcall(prim.OnLooksChanged, function()
			if N.Emitir then pcall(N.Emitir, "ALFA_ASPECTO_EXTERNO", prim) end
		end)
	end
end
local Ell = rawget(_G, "EllesmereUI")
if type(Ell) == "table" and type(Ell.RegisterSkin) == "function" then
	pcall(Ell.RegisterSkin, "Alfa", alRecibirExterno)
end

---------------------------------------------------------------------------
-- Colores de clase y acento
---------------------------------------------------------------------------
-- Los colores de clase del juego, para un cliente sin su tabla.
local COLOR_CLASE = {
	WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 }, HUNTER = { 0.67, 0.83, 0.45 },
	ROGUE = { 1, 0.96, 0.41 }, PRIEST = { 1, 1, 1 }, SHAMAN = { 0, 0.44, 0.87 },
	MAGE = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 }, DRUID = { 1, 0.49, 0.04 },
}

-- El color de una clase ("DRUID"; nil = la tuya): el del cliente (un addon de
-- colores de clase también manda), si no el del juego. -> r, g, b | nil
function K.ColorClase(archivo)
	if archivo == nil and UnitClass then
		local ok, _, f = pcall(UnitClass, "player")
		if ok and not secreto(f) then archivo = f end
	end
	if type(archivo) ~= "string" or secreto(archivo) then return nil end
	local CC = rawget(_G, "C_ClassColor")
	local c = type(CC) == "table" and type(CC.GetClassColor) == "function" and CC.GetClassColor(archivo) or nil
	if not (type(c) == "table" and type(c.r) == "number") then
		local R = rawget(_G, "RAID_CLASS_COLORS")
		c = type(R) == "table" and R[archivo] or nil
	end
	if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
	local p = COLOR_CLASE[archivo]
	if p then return p[1], p[2], p[3] end
	return nil
end

-- El acento en uso (el tuyo, el de tu clase o el del estilo): el de la paleta.
function K.Acento()
	local r, g, b = K.Color("acento")
	return r, g, b
end

local function esColor(c) return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" end

-- De dónde sale el acento ahora: un acento a la vez (el tuyo, el de tu clase
-- con ui.classAccent, o el de EllesmereUI con ui.matchAccent).
function K.SigueAcentoClase()
	if esColor(ajuste("ui.accent")) or not ajuste("ui.classAccent") then return false end
	if not UnitClass then return false end
	local ok, _, f = pcall(UnitClass, "player")
	if not ok or secreto(f) or type(f) ~= "string" then return false end
	local CC = rawget(_G, "C_ClassColor")
	local c = type(CC) == "table" and type(CC.GetClassColor) == "function" and CC.GetClassColor(f) or nil
	if not (type(c) == "table" and type(c.r) == "number") then
		local R = rawget(_G, "RAID_CLASS_COLORS")
		c = type(R) == "table" and R[f] or nil
	end
	return type(c) == "table" and type(c.r) == "number"
end
function K.SigueAcentoExterno()
	if not externo or esColor(ajuste("ui.accent")) or K.SigueAcentoClase() then return false end
	return ajuste("ui.matchAccent") and true or ajuste("ui.scheme") == "ellesmere"
end

---------------------------------------------------------------------------
-- Letra del aspecto: los roles de las ventanas de Alfa («body», «title»...;
-- no son los de K.Fuente). Inter en el estilo de Alfa, la del juego en
-- Clásico WoW; la escala de texto del jugador (ui.textSize) y «Letra más
-- grande» (un escalón más de la escala).
---------------------------------------------------------------------------
local FUENTES = "Interface\\AddOns\\Alfa\\Media\\Fonts\\"
local FAMILIAS = {
	inter = { regular = FUENTES .. "Inter-Regular.ttf", medium = FUENTES .. "Inter-Medium.ttf", semibold = FUENTES .. "Inter-SemiBold.ttf" },
	fira = { regular = FUENTES .. "FiraSans-Regular.ttf", medium = FUENTES .. "FiraSans-Medium.ttf", semibold = FUENTES .. "FiraSans-SemiBold.ttf" },
	opensans = { regular = FUENTES .. "OpenSans-Regular.ttf", medium = FUENTES .. "OpenSans-Regular.ttf", semibold = FUENTES .. "OpenSans-Bold.ttf" },
}
-- rol -> { peso, tamaño }
local ROLES = {
	hero = { "semibold", 26 }, pagina = { "semibold", 22 }, display = { "semibold", 18 },
	title = { "semibold", 15 }, heading = { "semibold", 13 }, body = { "medium", 13 },
	label = { "medium", 12 }, note = { "regular", 12 }, small = { "medium", 11 },
	number = { "semibold", 12 }, caption = { "semibold", 11 }, goal = { "medium", 14 },
	name = { "semibold", 15 }, mono = { "medium", 12 },
}
K.ROLES_LETRA = ROLES
-- Clásico WoW: su título grande es un poco menor.
local ROLES_CLASICO = { hero = { "semibold", 24 } }
local CJK = { zhCN = true, zhTW = true, koKR = true }
local ESCALA_GRANDE = { 10, 11, 12, 13, 15, 18, 22, 26 }

local function letraJuego() return type(STANDARD_TEXT_FONT) == "string" and STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF" end

-- La familia en uso (ui.font; "skin" o nada: la del estilo).
local function familia()
	local f = ajuste("ui.font")
	if f == nil or f == "skin" or not (f == "game" or FAMILIAS[f]) then f = K.Clasico() and "game" or "inter" end
	return f
end

local function escalaTexto()
	local v = tonumber(ajuste("ui.textSize")) or 1
	return max(0.8, min(1.4, v))
end

-- 1.5.0 (U24): uno o dos escalones de la escala (K.NivelLetra); los títulos
-- de 26 o más ya son grandes y quedan igual.
local function escalon(tam)
	if type(tam) ~= "number" or tam >= 26 then return tam end
	local n = K.NivelLetra and K.NivelLetra() or (K.LetraGrande() and 1 or 0)
	for _ = 1, n do
		local sig = tam
		for _, s in ipairs(ESCALA_GRANDE) do
			if s > tam then sig = s break end
		end
		tam = sig
		if tam >= 26 then break end
	end
	return tam
end

local function sigueLetraExterna() return externo ~= nil and ajuste("ui.matchFont") and true or false end
K.SigueLetraExterna = sigueLetraExterna
-- (lo que el tema llamaba FontKey, TextScale y Escalon)
K.FamiliaLetra, K.EscalaTexto, K.Escalon = familia, escalaTexto, escalon

-- -> archivo, tamaño, banderas de un rol
local function especie(rol)
	local spec = (K.Clasico() and ROLES_CLASICO[rol]) or ROLES[rol] or ROLES.body
	local tam = floor(escalon(spec[2]) * escalaTexto() * 2 + 0.5) / 2
	if sigueLetraExterna() and type(externo.GetFont) == "function" then
		local ok, ruta, banderas = pcall(externo.GetFont)
		if ok and type(ruta) == "string" then return ruta, tam, banderas or "" end
	end
	local loc = GetLocale and GetLocale()
	local cara = familia()
	-- La letra del juego en ruso no tiene el punto medio, y Open Sans no tiene la
	-- flecha (→): Fira Sans tiene los dos. Solo si la letra es la del estilo.
	local elegida = ajuste("ui.font")
	if (cara == "game" or cara == "opensans") and loc == "ruRU" and (elegida == nil or elegida == "skin") then cara = "fira" end
	if cara == "game" or CJK[loc] then return letraJuego(), tam, "" end
	return FAMILIAS[cara][spec[1]], tam, ""
end

-- Un texto con hangul o chino en un cliente que no es de esa escritura toma la
-- letra del juego para ella (con las de Alfa saldrían cuadros). -> ruta | nil
local ESCRITURAS = {
	hangul = { ruta = "Fonts\\2002.TTF", locales = { koKR = true } },
	han = { ruta = "Fonts\\ARKai_T.ttf", locales = { zhCN = true, zhTW = true } },
}
function K.LetraDeEscritura(texto)
	if secreto(texto) or type(texto) ~= "string" then return nil end
	local en = texto:find("[\227-\237]")
	if not en then return nil end
	local e = ESCRITURAS[texto:byte(en) >= 234 and "hangul" or "han"]
	if e.locales[GetLocale and GetLocale()] then return nil end
	return e.ruta
end

-- Cambia la letra solo si es otra (así no se vuelve a medir); una letra que no
-- carga cae a la del juego.
-- (1.5.0: un texto al que el Kit nunca le puso letra la recibe siempre: lo que
-- dice GetFont antes de la primera puede ser la de una plantilla.)
local conCara = setmetatable({}, { __mode = "k" })
function K.PonerCara(fs, archivo, tam, banderas)
	banderas = banderas or ""
	local a, t, b = fs:GetFont()
	if conCara[fs] and a == archivo and t == tam and (b or "") == banderas then return end
	conCara[fs] = true
	local juego = letraJuego()
	if archivo ~= juego then
		local ok, puesto = pcall(fs.SetFont, fs, archivo, tam, banderas)
		if ok and puesto then return end
	end
	fs:SetFont(juego, tam, banderas)
end

local conLetra = setmetatable({}, { __mode = "k" })   -- texto -> rol
local conContorno = setmetatable({}, { __mode = "k" }) -- texto -> true
local conEscritura = setmetatable({}, { __mode = "k" }) -- texto -> la letra de su escritura o false

-- La sombra: la suave de Alfa (1, -1 en el color "shade", 0.6; 1 con contorno);
-- en Clásico WoW, la dura del juego.
local sinSombra = setmetatable({}, { __mode = "k" }) -- texto -> true (1.5.0: K.SinSombra)
local function sombra(fs)
	if not fs.SetShadowOffset then return end
	fs:SetShadowOffset(1, -1)
	if K.Clasico() then
		fs:SetShadowColor(0, 0, 0, sinSombra[fs] and 0 or 1)
		return
	end
	if sinSombra[fs] then fs:SetShadowColor(0, 0, 0, 0) return end
	local r, g, b = K.Color("shade")
	fs:SetShadowColor(r, g, b, conContorno[fs] and 1 or 0.6)
end

-- Forever deja en blanco un texto con letra nueva hasta que su texto cambia: se
-- escribe otra vez (no en una caja con el cursor: perdería la selección).
local function otraVez(fs)
	if fs.HasFocus and fs:HasFocus() then return end
	local t = fs.GetText and fs:GetText()
	if secreto(t) then return end
	if type(t) == "string" and t ~= "" then
		fs:SetText(t .. " ")
		fs:SetText(t)
	end
end

local function pintarLetra(fs, rol)
	local ruta, tam, banderas = especie(rol)
	local otra = K.LetraDeEscritura(fs.GetText and fs:GetText())
	conEscritura[fs] = otra or false
	if otra then ruta = otra end
	if conContorno[fs] then banderas = "OUTLINE" end
	-- Sin sombra, tampoco contorno (una letra externa trae el suyo): tinta
	-- oscura con borde negro sobre un acento claro se ve borrosa.
	if sinSombra[fs] and banderas then
		banderas = banderas:gsub("THICKOUTLINE", ""):gsub("OUTLINE", ""):gsub("^,+", ""):gsub(",+$", ""):gsub(",,+", ",")
	end
	K.PonerCara(fs, ruta, tam, banderas)
	sombra(fs)
	otraVez(fs)
end

-- Un texto nuevo en otra escritura (un nombre en chino) se pinta otra vez.
local function alEscribir(fs)
	local rol = conLetra[fs]
	if not rol then return end
	local t = fs:GetText()
	if secreto(t) then return end
	if (K.LetraDeEscritura(t) or false) ~= conEscritura[fs] then pintarLetra(fs, rol) end
end

-- K.Letra(rol) -> archivo, tamaño, banderas ; K.Letra(texto, rol) -> texto
function K.Letra(fs, rol)
	if type(fs) == "string" or fs == nil then return especie(fs) end
	if type(fs) ~= "table" or not fs.SetFont then return fs end
	rol = ROLES[rol] and rol or "body"
	if conLetra[fs] == nil and hooksecurefunc and fs.GetText then
		hooksecurefunc(fs, "SetText", alEscribir)
		if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", alEscribir) end
	end
	conLetra[fs] = rol
	K.TEXTOS[fs] = true
	pintarLetra(fs, rol)
	return fs
end

-- 1.5.0: un texto sin sombra (tinta oscura sobre un relleno de acento: un
-- botón principal); sigue al cambiar el aspecto. K.SinSombra(fs, false) la devuelve.
function K.SinSombra(fs, si)
	if type(fs) ~= "table" or not fs.SetFont then return end
	local antes = sinSombra[fs]
	sinSombra[fs] = si and true or nil
	local rol = conLetra[fs]
	if rol and antes ~= sinSombra[fs] then pintarLetra(fs, rol) else sombra(fs) end
end

-- Texto con contorno (se lee sobre cualquier fondo); sigue al cambiar el aspecto.
function K.Contorno(fs, si)
	if type(fs) ~= "table" or not fs.SetFont then return end
	conContorno[fs] = si and true or nil
	local rol = conLetra[fs]
	if rol then pintarLetra(fs, rol) return end
	local a, t = fs:GetFont()
	if a and t then K.PonerCara(fs, a, t, si and "OUTLINE" or "") end
	sombra(fs)
end

local MEDIA = "Interface\\AddOns\\Alfa\\Media\\UI\\"
function K.Medio(nombre)
	if nombre == "icon-skull" then return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" end
	return MEDIA .. tostring(nombre)
end

---------------------------------------------------------------------------
-- Textos y texturas de las ventanas de Alfa con la letra del aspecto (la de
-- la ventana principal, la tarjeta de raros...): un rol de K.Letra y un color
-- de la paleta (nombres del Kit o del tema), los dos repintados con cada
-- cambio de aspecto. region.psVeiled (una pieza que su página esconde) queda
-- en 0; region.psAlpha multiplica la opacidad del color.
--   K.Colorear(region, color, alfa) -> region   (color nil: deja de seguir la paleta)
--   K.TextoAspecto(padre, rol, color, capa) -> fs   una línea, cortada a su ancho
--   K.TexturaAspecto(padre, capa, medio, color, sub) -> tex   (medio nil: blanco)
---------------------------------------------------------------------------
local function pintarColor(region)
	local r, g, b, a = K.Color(region.alfaToken or "text")
	-- alfaVelado (1.5.0: la piel de Clásico WoW tapa el glifo con su arte) o
	-- psVeiled (lo que tapa la piel del motor): queda en 0.
	a = (region.alfaVelado or region.psVeiled) and 0 or (a or 1) * (region.psAlpha or 1)
	if region:GetObjectType() == "Texture" then
		region:SetVertexColor(r, g, b, a)
	else
		region:SetTextColor(r, g, b, a)
	end
end
local function nada() end
-- Vuelve a poner su color (tras quitarle el velo).
function K.Recolorear(region)
	if type(region) == "table" and region.alfaToken then pintarColor(region) end
end

function K.Colorear(region, color, alfa)
	if color == nil then
		region.alfaToken = nil
		K.Pintar(region, nada)
		return region
	end
	region.alfaToken, region.psAlpha = color, alfa
	K.Pintar(region, pintarColor)
	return region
end

function K.TextoAspecto(padre, rol, color, capa)
	local fs = padre:CreateFontString(nil, capa or "OVERLAY", "GameFontNormalSmall")
	K.Letra(fs, rol or "body")
	K.Colorear(fs, color or "text")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

function K.TexturaAspecto(padre, capa, medio, color, sub)
	local t = padre:CreateTexture(nil, capa or "ARTWORK", nil, sub)
	t:SetTexture(K.Medio(medio or "white"))
	if color then K.Colorear(t, color) end
	return t
end

-- fn() cada vez que cambia el aspecto (estilo, acento, letra, tamaño de texto).
function K.AlCambiarEstilo(fn, luego)
	if type(fn) == "function" then K.AlRepintar(fn, luego) end
end

-- Las letras del aspecto se pintan otra vez con cada cambio, antes que las
-- piezas (K.Pintar): así un pintor que cambia la sombra de un texto manda.
-- (1.7.2: las de los textos que no se ven, en el fondo o al verse)
local function suLetra(fs) local rol = conLetra[fs] if rol then pintarLetra(fs, rol) end end
K.AntesDeRepintar(function()
	for fs in pairs(conLetra) do K.PintarCuandoSeVea(fs, suLetra) end
end)

-- Los textos del Kit dentro de `marco`, escritos otra vez un cuadro después de
-- mostrarlo (Forever dejaba en blanco algunos de los primeros textos de una
-- ventana al arrancar el juego). Una vez por cuadro y marco.
local porReescribir = {}
local function dentro(region, marco)
	local p = region.GetParent and region:GetParent()
	for _ = 1, 40 do
		if not p then return false end
		if p == marco then return true end
		p = p.GetParent and p:GetParent()
	end
	return false
end
function K.ReescribirEn(marco)
	if type(marco) ~= "table" or porReescribir[marco] or not N.Despues then return end
	porReescribir[marco] = true
	N.Despues(0, function()
		porReescribir[marco] = nil
		if not (marco.IsVisible and marco:IsVisible()) then return end
		for fs in pairs(K.TEXTOS) do
			if fs.GetObjectType and fs:GetObjectType() == "FontString" and fs:IsVisible() and dentro(fs, marco) then pcall(otraVez, fs) end
		end
	end)
end

K.MarcoBajo = N.MarcoBajo
K.CerrarConEsc = N.CerrarConEsc

---------------------------------------------------------------------------
-- Animaciones: un solo marco con OnUpdate, prendido solo mientras algo se mueve.
---------------------------------------------------------------------------
K.ANIM = { rapido = 0.12, base = 0.18, lento = 0.20 }
K.RAPIDO = K.ANIM.rapido

local CURVAS = {
	out = function(t) local u = 1 - t return 1 - u * u * u * u end,
	inout = function(t) if t < 0.5 then return 4 * t * t * t end local u = 2 - 2 * t return 1 - u * u * u / 2 end,
	back = function(t) local u = t - 1 return 1 + 2.4 * u * u * u + 1.4 * u * u end,
	linear = function(t) return t end,
	["in"] = function(t) return t * t end,
}
local PONER = {
	alpha = function(o, v) o:SetAlpha(v) end,
	width = function(o, v) o:SetWidth(v) end,
	height = function(o, v) o:SetHeight(v) end,
	scale = function(o, v) if v > 0 then o:SetScale(v) end end,
	-- 1.4.8: un número que el objeto pinta a su manera (o.alfaAlValor(o, v)):
	-- un desplazamiento, una cuenta que sube.
	valor = function(o, v) local f = o.alfaAlValor if f then f(o, v) end end,
}
local SE_MUEVE = { width = true, height = true, scale = true, valor = true }

-- «Menos movimiento» (ui.reduceMotion).
function K.MenosMovimiento() return N.Ajuste and N.Ajuste("ui.reduceMotion") and true or false end

-- 1.5.1: un latido o brillo en bucle (AnimationGroup) que respeta «Menos movimiento»:
-- con el ajuste prendido se detiene y lo que late se queda quieto y visible.
-- Devuelve true si quedó latiendo.
function K.Latir(ag, si)
	if not ag then return false end
	if si == false or K.MenosMovimiento() then
		if ag:IsPlaying() then ag:Stop() end
		return false
	end
	if not ag:IsPlaying() then ag:Play() end
	return true
end

local vivas = {} -- obj -> { que -> animación }
local cuantas = 0
local motor

local function terminar(obj, que, a, llegar)
	local del = vivas[obj]
	if not (del and del[que] == a) then return end
	del[que] = nil
	cuantas = cuantas - 1
	if next(del) == nil then vivas[obj] = nil end
	if llegar then pcall(PONER[que], obj, a.hasta) end
	if cuantas <= 0 and motor then motor:SetScript("OnUpdate", nil) end
	if a.alTerminar then N.LlamarProtegido(a.alTerminar, obj) end
end

-- (1.4.8: el tiempo de cada una, sumado de los cuadros: igual en el juego y en el banco)
local function paso(_, dt)
	dt = type(dt) == "number" and dt or 0
	for obj, del in pairs(vivas) do
		for que, a in pairs(del) do
			a.va = a.va + dt
			local t = a.dur > 0 and a.va / a.dur or 1
			if t >= 1 then
				terminar(obj, que, a, true)
			else
				local v = a.desde + (a.hasta - a.desde) * a.curva(t)
				local ok = pcall(PONER[que], obj, v)
				if not ok then terminar(obj, que, a, false) end
			end
		end
	end
end

function K.Animar(obj, que, desde, hasta, seg, curva, alTerminar)
	if type(obj) ~= "table" or not PONER[que] or type(hasta) ~= "number" then return false end
	desde = type(desde) == "number" and desde or hasta
	seg = type(seg) == "number" and seg or K.ANIM.base
	if K.MenosMovimiento() then
		if SE_MUEVE[que] then seg = 0 else seg = seg * 0.5 end
	end
	K.PararAnimacion(obj, que)
	if seg <= 0 then
		pcall(PONER[que], obj, hasta)
		if alTerminar then N.LlamarProtegido(alTerminar, obj) end
		return true
	end
	pcall(PONER[que], obj, desde)
	local a = { desde = desde, hasta = hasta, dur = seg, va = 0, curva = CURVAS[curva or "out"] or CURVAS.out,
		alTerminar = alTerminar }
	vivas[obj] = vivas[obj] or {}
	vivas[obj][que] = a
	cuantas = cuantas + 1
	if not motor then motor = CreateFrame("Frame") end
	motor:SetScript("OnUpdate", paso)
	return true
end

-- Detiene una animación donde va (que = nil: todas las del objeto).
function K.PararAnimacion(obj, que)
	local del = vivas[obj]
	if not del then return end
	for q, a in pairs(del) do
		if que == nil or q == que then terminar(obj, q, a, false) end
	end
end

-- La lleva a su final ya (que = nil: todas las del objeto); avisa como al terminar.
function K.TerminarAnimacion(obj, que)
	local del = vivas[obj]
	if not del then return end
	for q, a in pairs(del) do
		if que == nil or q == que then terminar(obj, q, a, true) end
	end
end

function K.Animando(obj, que)
	local del = vivas[obj]
	if not del then return false end
	if que == nil then return next(del) ~= nil end
	return del[que] ~= nil
end

---------------------------------------------------------------------------
-- La ventanita para copiar
---------------------------------------------------------------------------
local ANCHO = 380
local V

local function armar()
	V = K.Ventana({ nombre = "AlfaCopiar", ancho = ANCHO, alto = 200, capa = "DIALOG", escala = false })
	V:Hide()
	V.Pista = K.Texto(V.Cuerpo, "pequeno", "textoSuave")
	V.Pista:SetPoint("TOPLEFT", V.Cuerpo, "TOPLEFT", K.ESP.l, -K.ESP.m)
	V.Pista:SetWidth(ANCHO - 2 * K.ESP.l)
	V.Pista:SetJustifyH("LEFT")
	V.Pista:SetWordWrap(true)
	local fondo = CreateFrame("Frame", nil, V.Cuerpo)
	V.Fondo = fondo
	fondo.caja = K.Caja(fondo, { fondo = "hundido", borde = "lineaFuerte", corte = K.CORTE.control })
	local e = CreateFrame("EditBox", nil, fondo)
	V.Caja = e
	e:SetPoint("TOPLEFT", fondo, "TOPLEFT", K.ESP.s, -K.ESP.s)
	e:SetPoint("BOTTOMRIGHT", fondo, "BOTTOMRIGHT", -K.ESP.s, K.ESP.s)
	e:SetAutoFocus(false)
	K.Fuente(e, "cuerpo")
	e:SetScript("OnEscapePressed", function() V:Hide() end)
	-- Solo se lee: lo que se teclee vuelve al texto que se dio.
	e:SetScript("OnTextChanged", function(self, delTeclado)
		if delTeclado and V.texto then self:SetText(V.texto) self:HighlightText() end
	end)
	e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	if K.AlCopiar then K.AlCopiar(e, V) end
end

function K.Copiar(titulo, texto, op)
	if not V then armar() end
	op = op or {}
	texto = type(texto) == "string" and texto or tostring(texto or "")
	if N.Secreto(texto) then texto = "" end
	V.texto = texto
	V:SetTitulo(titulo or "", nil, op.icono or op.icon)
	K.Escribir(V.Pista, op.pista or op.hint or L["Ya está seleccionado: cópialo con Ctrl+C y luego presiona Esc."])
	local lineas = 1
	for _ in texto:gmatch("\n") do lineas = lineas + 1 end
	lineas = min(lineas, 12)
	local multi = lineas > 1
	V.Caja:SetMultiLine(multi)
	local alto = multi and (lineas * 16 + 2 * K.ESP.s) or K.ALTO.control
	V.Fondo:ClearAllPoints()
	V.Fondo:SetPoint("TOPLEFT", V.Pista, "BOTTOMLEFT", 0, -K.ESP.m)
	V.Fondo:SetSize(ANCHO - 2 * K.ESP.l, alto)
	local pista = K.num(V.Pista.GetStringHeight and K.AlDia(V.Pista):GetStringHeight(), 16)
	V:SetTamano(ANCHO, 56 + K.ESP.m + pista + K.ESP.m + alto + K.ESP.l)
	V.Caja:SetText(texto)
	V:Show()
	V:Raise()
	V.Caja:SetFocus()
	V.Caja:HighlightText()
	return V
end
