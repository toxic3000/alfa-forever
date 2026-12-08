-- Alfa - Núcleo: dos piezas del Kit para las páginas sencillas (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Las dos salen de la tarjeta compacta de siempre (K.Tarjeta), con sus mismos colores y su letra; aquí el título
-- y el texto bajan de renglón en vez de cortarse (alemán, ruso, letra grande).
--
--   K.Barra(padre)     un renglón con su botón a la derecha
--     b:Set({ icono | lobo, tono, titulo, texto, elegida, alto = 54, ayuda,
--             accion = { texto, alClic, icono, tipo = "primario" | "secundario" } | nil })
--     b:Acomodar(ancho, altoMin) -> alto ; b.Boton
--
--   K.Casillas(padre)  tarjetas con su cuadrito: se marcan una o varias
--     c:Llenar({ { clave, icono, tono, titulo, texto, elegida = bool, puede = false, porque = "por qué no" }, ... })
--     c.alCambiar = fn(clave, si)
--     c:Acomodar(ancho) -> alto ; c.pool[i] (cada tarjeta, con .alfaClave)

local _, N = ...
local K = N.Kit
local ESP = K.ESP
local max, floor, ipairs = math.max, math.floor, ipairs

local BALDOSA = 28
local CUADRITO = 20

-- El ícono, el título y el texto de una tarjeta compacta, dejando `derecha` libre a la derecha.
local function acomodarFila(c, ancho, altoMin, derecha)
	local pad = ESP.m
	local x = pad + (c.Baldosa:IsShown() and (BALDOSA + ESP.m) or 0)
	local tw = max(40, ancho - x - pad - derecha)
	local th = K.Parrafo(c.Titulo, tw, 2)
	local conTexto = (c.Texto:GetText() or "") ~= ""
	local xh = conTexto and K.Parrafo(c.Texto, tw, 3) or 0
	local bloque = th + (conTexto and (2 + xh) or 0)
	local alto = max(K.ALTO.compacta, altoMin or 0, bloque + 2 * ESP.s)
	c.Baldosa:ClearAllPoints()
	c.Baldosa:SetPoint("LEFT", c, "LEFT", pad, 0)
	c.Titulo:ClearAllPoints()
	c.Titulo:SetPoint("TOPLEFT", c, "TOPLEFT", x, -floor((alto - bloque) / 2))
	c.Texto:ClearAllPoints()
	c.Texto:SetPoint("TOPLEFT", c.Titulo, "BOTTOMLEFT", 0, -2)
	c.Sobre:Hide()
	c.Valor:Hide()
	c:SetSize(ancho, alto)
	return alto
end

---------------------------------------------------------------------------
-- Barra
---------------------------------------------------------------------------
function K.Barra(padre)
	local c = K.Tarjeta(padre, { variante = "compacta" })
	local boton = K.Boton(c, "", nil, { tipo = "primario", tam = "normal", conIcono = true })
	c.Boton = boton
	local poner = c.Set
	local datos
	function c:Set(d)
		datos = d or {}
		local accion = datos.accion
		-- (la tarjeta compacta no acomoda su botón: el de la barra va aparte)
		poner(self, { icono = datos.icono, lobo = datos.lobo, tono = datos.tono, titulo = datos.titulo, texto = datos.texto,
			elegida = datos.elegida, ayuda = datos.ayuda, alClic = datos.alClic })
		if accion then
			boton:SetTipo(accion.tipo or "primario")
			boton:SetTexto(accion.texto)
			boton:SetIcono(accion.icono)
			boton.alClic = accion.alClic
		end
		boton:SetShown(accion ~= nil)
	end
	function c:Acomodar(ancho, altoMin)
		local derecha = 0
		if boton:IsShown() then
			boton:SetAncho(nil)
			derecha = boton:AnchoNatural() + ESP.base
			boton:ClearAllPoints()
			boton:SetPoint("RIGHT", self, "RIGHT", -ESP.m, 0)
		end
		return acomodarFila(self, ancho, max(altoMin or 0, datos and datos.alto or 54), derecha)
	end
	return c
end

---------------------------------------------------------------------------
-- Casillas
---------------------------------------------------------------------------
local function pintarCuadrito(t)
	local on = t.alfaElegida
	t.Cuadrito.caja:Estilo({ fondo = on and "acento" or "hundido", borde = on and "acento" or "lineaFuerte" })
	t.Cuadrito.Marca:SetShown(on and true or false)
	t.Cuadrito:SetShown(t.alfaPuede)
end

local function nuevaCasilla(r, i)
	local t = K.Tarjeta(r, { variante = "compacta" })
	local q = CreateFrame("Frame", nil, t)
	q:SetSize(CUADRITO, CUADRITO)
	q:SetPoint("RIGHT", t, "RIGHT", -ESP.m, 0)
	q.caja = K.Caja(q, { corte = K.CORTE.chico })
	q.Marca = K.Icono(q, "check", 14, "fondo")
	q.Marca:SetPoint("CENTER")
	t.Cuadrito = q
	function t:Acomodar(ancho, altoMin)
		return acomodarFila(self, ancho, altoMin, self.alfaPuede and (CUADRITO + ESP.s) or 0)
	end
	r.pool[i] = t
	return t
end

function K.Casillas(padre)
	local r = K.Rejilla(padre, { min = 190, gap = 10, variante = "compacta" })
	-- Nunca una suelta en su renglón: cuatro, dos o una por fila.
	function r:Columnas(ancho)
		local function caben(n) return ancho >= n * self.alfaMin + (n - 1) * self.alfaGap end
		return caben(4) and 4 or (caben(2) and 2 or 1)
	end
	function r:Llenar(lista)
		local visibles = {}
		for i, d in ipairs(lista or {}) do
			local t = self.pool[i] or nuevaCasilla(self, i)
			local puede = d.puede ~= false
			t.alfaClave, t.alfaPuede, t.alfaElegida = d.clave, puede, puede and d.elegida and true or false
			local texto = puede and d.texto or (d.porque or d.texto)
			t:Set({ icono = d.icono, tono = puede and d.tono or "neutro", titulo = d.titulo, texto = texto,
				elegida = t.alfaElegida,
				alClic = puede and function()
					if r.alCambiar then K.Llamar(r.alCambiar, d.clave, not t.alfaElegida) end
				end or nil })
			-- Apagada: se lee igual, en tenue y sin cuadrito.
			K.ColorTexto(t.Titulo, puede and "texto" or "textoSuave")
			K.ColorTexto(t.Texto, puede and "textoSuave" or "textoTenue")
			pintarCuadrito(t)
			t:Show()
			visibles[i] = t
		end
		for i = #visibles + 1, #self.pool do self.pool[i]:Hide() end
		self:SetElementos(visibles)
	end
	return r
end
