-- Alfa - Inicio: la franja de lo nuevo arriba de Hoy (1.5.6). toxic3000 / La Jauría. GPL-3.0.
--
--   EXP-H1 del análisis de la 1.5.6: actualizar Alfa no se notaba. «Lo nuevo
--   para ti» quedaba a 700 px, debajo de lo que se ve sin bajar. Los primeros
--   días de una versión nueva (hasta 7, mientras no veas sus notas), Hoy lleva
--   arriba de todo una franja de una línea: «Nuevo en Alfa 1.5.6: <su nombre>»,
--   «Ver lo nuevo» (abre las notas: clic en cualquier parte de la franja) y su
--   ×. Cuándo sale lo decide la Bienvenida (AlfaBienvenida.Franja); aquí solo
--   se pinta. Nunca se corta: si no cabe en una línea, baja a la segunda.
--
--   P.NuevaFranja(padre) -> bloque: b:Llenar() -> bool ; b:Acomodar(ancho) -> alto
--   (Inicio.lua la pone en la pila del tablero, arriba del saludo)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local ESP = K.ESP
local P = M.Pagina

local format, max, floor = string.format, math.max, math.floor

local ICONO = 16
local CERRAR = 20

local function bienvenida()
	local B = rawget(_G, "AlfaBienvenida")
	return type(B) == "table" and type(B.Franja) == "function" and B or nil
end

local function ver()
	local B = bienvenida()
	if B and B.VerFranja then K.Llamar(B.VerFranja) end
	if P.Relayout then P.Relayout() end
end

local function cerrar()
	local B = bienvenida()
	if B and B.CerrarFranja then K.Llamar(B.CerrarFranja) end
	if P.Relayout then P.Relayout() end
end

function P.NuevaFranja(padre)
	local b = CreateFrame("Button", nil, padre)
	b:RegisterForClicks("LeftButtonUp")
	b.Fondo = K.Plano(b, "elevado", "BACKGROUND", 0)
	b.Fondo:SetAllPoints(b)
	b.Luz = K.Plano(b, "elevado", "HIGHLIGHT", 1)
	b.Luz:SetAllPoints(b)
	b.Barra = K.Plano(b, "acento", "ARTWORK", 2)
	b.Barra:SetWidth(3)
	b.Barra:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Barra:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	b.Icono = K.Icono(b, "ic-lobo", ICONO, "acento")
	b.Texto = K.Texto(b, "cuerpo", "texto")
	b.Ver = K.Boton(b, L["Ver lo nuevo"], ver, { tipo = "secundario", tam = "chico", icono = "ic-seguir" })
	b.Cerrar = K.BotonIcono(b, "ic-cerrar", cerrar, { tam = CERRAR, ayuda = L["Ya lo vi"],
		ayudaTexto = L["La franja no vuelve a salir en esta versión. Lo nuevo sigue con Lya, en «Lo nuevo de esta versión»."] })
	b:SetScript("OnClick", ver)
	K.ConInfo(b, L["Lo nuevo de Alfa"], L["Clic para ver lo que trae esta versión."])
	b:Hide()

	-- -> true si sale (hay lo nuevo que mostrar)
	function b:Llenar()
		local B = bienvenida()
		local d = B and B.Franja() or nil
		self.alfaDato = d
		self.alfaVisible = d ~= nil
		if not d then
			K.Mostrar(self, false)
			return false
		end
		K.SetIcono(self.Icono, d.icono or "ic-lobo", "acento")
		K.Escribir(self.Texto, format(L["Nuevo en Alfa %s: %s"], d.version, d.titulo or ""))
		K.Mostrar(self, true)
		return true
	end

	function b:Acomodar(ancho)
		local pad = ESP.s + 2
		local x = 3 + ESP.base
		local wVer = K.num(self.Ver:GetWidth(), 96)
		local derecha = CERRAR + ESP.s + wVer + ESP.m
		local wT = max(60, ancho - x - ICONO - ESP.s - derecha - pad)
		local h = K.Parrafo(self.Texto, wT)
		local alto = max(h, K.ALTO.botonChico, ICONO) + pad * 2
		alto = floor(alto + 0.5)
		self.Icono:ClearAllPoints()
		self.Icono:SetPoint("LEFT", self, "LEFT", x, 0)
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("LEFT", self.Icono, "RIGHT", ESP.s, 0)
		self.Cerrar:ClearAllPoints()
		self.Cerrar:SetPoint("RIGHT", self, "RIGHT", -pad, 0)
		self.Ver:ClearAllPoints()
		self.Ver:SetPoint("RIGHT", self.Cerrar, "LEFT", -ESP.s, 0)
		self:SetSize(ancho, alto)
		return alto
	end
	return b
end

-- Las notas se vieron (o se cerró la franja): Hoy se acomoda sin ella.
N.Escuchar("ALFA_FRANJA", function() if P.Relayout then P.Relayout() end end)
