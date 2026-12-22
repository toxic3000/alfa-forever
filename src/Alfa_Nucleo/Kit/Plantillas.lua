-- Alfa - Kit: plantillas de página (toxic3000 / La Jauría). GPL-3.0.
--
-- Tres acomodos fijos para que toda página se vea ordenada, alineada y sin
-- espacio perdido. Todas miden y se acomodan al ancho que se les da: el de la
-- ventana principal (AlfaNucleo.AnchoPagina(), con AlfaNucleo.MargenPagina()
-- a los lados) o el de una ventana propia (v:AnchoCuerpo(), con v.margen).
--
--   K.Tablero(padre, opts)      la acción recomendada en grande y debajo una rejilla
--   K.ListaFicha(padre, opts)   filtros arriba, la lista a la izquierda y la ficha a la derecha
--   K.Asistente(padre, opts)    pasos con huellas, el paso de ahora y Atrás / Siguiente
--   K.EnPagina(view, plantilla) la conecta con una página de la ventana principal

local _, N = ...
local K = N.Kit
local L = K.L

local floor, max, min, type, ipairs = math.floor, math.max, math.min, type, ipairs
local ESP = K.ESP

---------------------------------------------------------------------------
-- Tablero
--   opts = { margen = 32, arriba = 16, abajo = 24, encabezado = { icono, titulo, subtitulo },
--            accion = "accion" | "estado" (la variante de la tarjeta de arriba),
--            tituloOpciones = "Otras opciones", min = 256 (ancho de tarjeta), variante = "normal" }
--   t:SetAccion(datos | nil)          la tarjeta grande (K.Tarjeta "accion" o "estado")
--   t:SetOpciones(lista, titulo)      las alternativas, en rejilla
--   t:AgregarBloque(bloque, opts)     más secciones debajo (ajustes, listas...)
--   t:Acomodar(ancho) -> alto total (con sus márgenes de arriba y abajo)
---------------------------------------------------------------------------
function K.Tablero(padre, opts)
	opts = opts or {}
	local t = K.Pila(padre, { espacio = ESP.l })
	t.alfaPadre = padre
	t.alfaMargen, t.alfaArriba, t.alfaAbajo = opts.margen or 0, opts.arriba or ESP.base, opts.abajo or ESP.l
	if opts.encabezado then t.Encabezado = t:Agregar(K.Encabezado(t, opts.encabezado)) end
	t.Accion = t:Agregar(K.Tarjeta(t, { variante = opts.accion or "accion" }))
	t.Opciones = t:Agregar(K.Seccion(t, opts.tituloOpciones or L["Otras opciones"]))
	t.Rejilla = t:Agregar(K.Rejilla(t, { min = opts.min, variante = opts.variante }), { espacio = ESP.m })
	t.Extra = t:Agregar(K.Pila(t, { espacio = ESP.l }))
	K.Mostrar(t.Accion, false)
	K.Mostrar(t.Opciones, false)
	K.Mostrar(t.Rejilla, false)

	function t:SetAccion(d)
		if d then self.Accion:Set(d) end
		K.Mostrar(self.Accion, d ~= nil)
	end
	function t:SetOpciones(lista, titulo, o)
		lista = lista or {}
		self.Rejilla:Llenar(lista)
		if titulo then self.Opciones:Set(titulo, o) end
		K.Mostrar(self.Opciones, #lista > 0 and titulo ~= false)
		K.Mostrar(self.Rejilla, #lista > 0)
	end
	function t:AgregarBloque(b, o) return self.Extra:Agregar(b, o) end
	local acomodarPila = t.Acomodar
	function t:Acomodar(ancho)
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", self.alfaPadre, "TOPLEFT", self.alfaMargen, -self.alfaArriba)
		local h = acomodarPila(self, ancho)
		return self.alfaArriba + h + self.alfaAbajo
	end
	return t
end

---------------------------------------------------------------------------
-- Lista con filtros y ficha
--   opts = { margen, arriba = 16, abajo = 16, anchoFicha = 340,
--            buscador = { ayuda, alCambiar }, segmentos = { opciones, valor, alCambiar },
--            alto = 36 (de fila), crear = fn(fila), pintar = fn(fila, dato, i, elegida),
--            ficha = fn(pila, dato, plantilla)  (llena la ficha: crea sus bloques la
--                    primera vez en la pila y los actualiza después),
--            vacio = { lobo, titulo, texto }       (sin resultados),
--            vacioFicha = { lobo, titulo, texto }  (nada elegido),
--            elegirPrimero = true, cuenta = fn(n) -> "12 resultados" }
--   t:SetDatos(lista, conservar) ; t:Elegir(i) ; t:Elegido() -> dato
--   t:RehacerFicha() ; t:Acomodar(ancho, alto) -> alto
---------------------------------------------------------------------------
function K.ListaFicha(padre, opts)
	opts = opts or {}
	local t = CreateFrame("Frame", nil, padre)
	t.alfaPadre = padre
	t.alfaMargen, t.alfaArriba, t.alfaAbajo = opts.margen or 0, opts.arriba or ESP.base, opts.abajo or ESP.base
	t.alfaAnchoFicha = opts.anchoFicha or K.ANCHO.ficha
	t.alfaOpts = opts
	t.Barra = CreateFrame("Frame", nil, t)
	if opts.buscador then t.Buscador = K.Buscador(t.Barra, opts.buscador) end
	if opts.segmentos then t.Segmentos = K.Segmentos(t.Barra, opts.segmentos) end
	t.Cuenta = K.Texto(t, "pequeno", "textoTenue")

	t.MarcoLista = CreateFrame("Frame", nil, t)
	t.MarcoLista.caja = K.Caja(t.MarcoLista, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	t.Lista = K.Lista(t.MarcoLista, {
		alto = opts.alto, crear = opts.crear, pintar = opts.pintar, alClic = opts.alClic,
		vacio = opts.vacio or { lobo = "vacio", titulo = L["Nada por aquí"], texto = L["Prueba con otra búsqueda o quita un filtro."] },
	})
	t.Lista.alElegir = function(dato) t:MostrarFicha(dato) end

	t.Ficha = CreateFrame("Frame", nil, t)
	t.Ficha.caja = K.Caja(t.Ficha, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	t.FichaDesp = K.Desplazable(t.Ficha)
	t.FichaDesp:SetPoint("TOPLEFT", t.Ficha, "TOPLEFT", ESP.base, -ESP.base)
	t.FichaPila = K.Pila(t.FichaDesp.Contenido, { espacio = ESP.base })
	t.FichaPila:SetPoint("TOPLEFT", t.FichaDesp.Contenido, "TOPLEFT", 0, 0)
	t.FichaVacia = K.Vacio(t.Ficha, opts.vacioFicha or { lobo = "atento", titulo = L["Elige algo de la lista"], texto = L["Aquí ves todo lo que hay que saber, con qué hacer después."], sinSalida = true })

	function t:SetDatos(lista, conservar)
		lista = lista or {}
		self.Lista:SetDatos(lista, conservar)
		local n = #lista
		K.Escribir(self.Cuenta, opts.cuenta and opts.cuenta(n) or (n == 1 and L["1 resultado"] or (L["%d resultados"]):format(n)))
		if not conservar then
			if opts.elegirPrimero ~= false and n > 0 then self.Lista:Elegir(1) else self:MostrarFicha(nil) end
		end
	end
	function t:Elegir(i) self.Lista:Elegir(i) end
	function t:Elegido() local _, d = self.Lista:Elegida() return d end
	function t:MostrarFicha(dato)
		self.alfaFicha = dato
		local hay = dato ~= nil
		self.FichaDesp:SetShown(hay)
		self.FichaVacia:SetShown(not hay)
		if hay and opts.ficha then
			-- (1.9.1, 26: dentro de un trabajo por partes, la ficha también puede soltar el cuadro a medias)
			if N.EnTrabajo and N.EnTrabajo() then
				local ok, err = N.LlamarCediendo(opts.ficha, self.FichaPila, dato, self)
				if not ok then N.Error(err) end
				N.Respiro()
			else
				K.Llamar(opts.ficha, self.FichaPila, dato, self)
			end
			-- (quien la llena dice que ya es la que se ve: no se vuelve a medir ni se sube)
			if self.alfaIgual then self.alfaIgual = nil return end
		end
		self:RehacerFicha()
		self.FichaDesp:IrArriba()
	end
	function t:RehacerFicha()
		local w = K.num(self.Ficha:GetWidth(), self.alfaAnchoFicha)
		local h = K.num(self.Ficha:GetHeight(), 200)
		self.FichaDesp:Acomodar(w - ESP.base - 4, h - 2 * ESP.base)
		if self.FichaDesp:IsShown() then
			local alto = self.FichaPila:Acomodar(self.FichaDesp:AnchoUtil() - ESP.base + 4)
			self.FichaDesp:SetAltoContenido(alto)
		else
			local vh = self.FichaVacia:Acomodar(w - 2 * ESP.l)
			self.FichaVacia:ClearAllPoints()
			self.FichaVacia:SetPoint("TOP", self.Ficha, "TOP", 0, -max(ESP.l, floor((h - vh) / 2.4)))
		end
	end
	function t:Acomodar(ancho, alto)
		alto = alto or K.num(self:GetHeight(), 400)
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", self.alfaPadre, "TOPLEFT", self.alfaMargen, -self.alfaArriba)
		local disponible = alto - self.alfaArriba - self.alfaAbajo
		self:SetSize(ancho, disponible)
		-- La barra de filtros: el buscador ocupa lo que dejan los segmentos.
		local by, bh = 0, K.ALTO.control
		local segW = 0
		if self.Segmentos then
			local sh, sw = self.Segmentos:Acomodar(ancho)
			segW = sw
			if ancho - sw < 260 then
				-- Angosto: los segmentos bajan a su propia fila.
				self.Segmentos:ClearAllPoints()
				self.Segmentos:SetPoint("TOPLEFT", self.Barra, "TOPLEFT", 0, -(K.ALTO.control + ESP.s))
				bh = K.ALTO.control + ESP.s + sh
				segW = 0
			else
				self.Segmentos:ClearAllPoints()
				self.Segmentos:SetPoint("TOPRIGHT", self.Barra, "TOPRIGHT", 0, -floor((K.ALTO.control - sh) / 2))
			end
		end
		if self.Buscador then
			self.Buscador:ClearAllPoints()
			self.Buscador:SetPoint("TOPLEFT", self.Barra, "TOPLEFT", 0, 0)
			self.Buscador:SetWidth(max(160, ancho - (segW > 0 and segW + ESP.base or 0)))
		end
		self.Barra:ClearAllPoints()
		self.Barra:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -by)
		self.Barra:SetSize(ancho, bh)
		local hayBarra = self.Buscador or self.Segmentos
		local y = hayBarra and (bh + ESP.base) or 0
		-- La cuenta, sobre la lista.
		self.Cuenta:ClearAllPoints()
		self.Cuenta:SetPoint("TOPLEFT", self, "TOPLEFT", 2, -y)
		y = y + 18 + ESP.xs
		local resto = max(120, disponible - y)
		local angosto = ancho < 680
		local fw = angosto and ancho or min(self.alfaAnchoFicha, floor(ancho * 0.45))
		local lw = angosto and ancho or (ancho - fw - ESP.base)
		local lh = angosto and floor(resto * 0.45) or resto
		self.MarcoLista:ClearAllPoints()
		self.MarcoLista:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		self.MarcoLista:SetSize(lw, lh)
		self.Lista:ClearAllPoints()
		self.Lista:SetPoint("TOPLEFT", self.MarcoLista, "TOPLEFT", 4, -4)
		self.Lista:Acomodar(lw - 8, lh - 8)
		self.Ficha:ClearAllPoints()
		if angosto then
			self.Ficha:SetPoint("TOPLEFT", self.MarcoLista, "BOTTOMLEFT", 0, -ESP.base)
			self.Ficha:SetSize(fw, resto - lh - ESP.base)
		else
			self.Ficha:SetPoint("TOPLEFT", self.MarcoLista, "TOPRIGHT", ESP.base, 0)
			self.Ficha:SetSize(fw, resto)
		end
		self:RehacerFicha()
		return alto
	end
	return t
end

---------------------------------------------------------------------------
-- Asistente por pasos
--   opts = { margen, arriba = 16, abajo = 16,
--            pasos = { { titulo, texto, construir = fn(pila, asistente), alMostrar = fn(pila),
--                        listo = fn() -> bool (puede seguir), alSalir = fn() } },
--            alTerminar = fn(), textoTerminar = "Listo" }
--   a:Ir(i) a:Siguiente() a:Atras() a:Paso() -> i ; a:Acomodar(ancho, alto) -> alto
--   Con `alto`, el pie queda abajo; sin él, el asistente mide lo que ocupa.
---------------------------------------------------------------------------
function K.Asistente(padre, opts)
	opts = opts or {}
	local a = CreateFrame("Frame", nil, padre)
	a.alfaPadre = padre
	a.alfaMargen, a.alfaArriba, a.alfaAbajo = opts.margen or 0, opts.arriba or ESP.base, opts.abajo or ESP.base
	a.pasos = opts.pasos or {}
	a.pilas = {}
	a.alfaPaso = 1
	a.Huellas = K.Huellas(a, { tam = 18, max = 10, gap = 6 })
	a.Numero = K.Texto(a, "mayus", "acento")
	a.Titulo = K.Texto(a, "titulo", "texto")
	a.Texto = K.Texto(a, "texto", "textoSuave")
	a.Linea = K.Linea(a, "linea")
	a.BotonAtras = K.Boton(a, L["Atrás"], function() a:Atras() end, { tipo = "fantasma" })
	a.BotonSiguiente = K.Boton(a, L["Siguiente"], function() a:Siguiente() end, { tipo = "primario", conIcono = true })

	local function pila(i)
		local p = a.pilas[i]
		if p then return p end
		p = K.Pila(a, { espacio = ESP.base })
		local paso = a.pasos[i]
		if paso and paso.construir then K.Llamar(paso.construir, p, a) end
		a.pilas[i] = p
		return p
	end

	function a:Paso() return self.alfaPaso end
	function a:Refrescar()
		local n = #self.pasos
		local i = self.alfaPaso
		local paso = self.pasos[i] or {}
		self.Huellas:Set(i - 1, n)
		K.Escribir(self.Numero, K.Mayus((L["Paso %d de %d"]):format(i, n)))
		K.Escribir(self.Titulo, paso.titulo or "")
		K.Escribir(self.Texto, paso.texto or "")
		self.BotonAtras:SetShown(i > 1)
		self.BotonSiguiente:SetTexto(i >= n and (opts.textoTerminar or L["Listo"]) or L["Siguiente"])
		self.BotonSiguiente:SetIcono(i >= n and "ic-exito" or "ic-seguir")
		self.BotonSiguiente:SetActivo(not paso.listo or paso.listo() and true or false)
	end
	function a:Ir(i)
		i = max(1, min(#self.pasos, i))
		local antes = self.pasos[self.alfaPaso]
		if antes and antes.alSalir and i ~= self.alfaPaso then K.Llamar(antes.alSalir) end
		self.alfaPaso = i
		for k, p in pairs(self.pilas) do p:SetShown(k == i) end
		local p = pila(i)
		p:Show()
		local paso = self.pasos[i]
		if paso and paso.alMostrar then K.Llamar(paso.alMostrar, p, self) end
		self:Refrescar()
		if self.alfaAncho then
			local h = self:Acomodar(self.alfaAncho, self.alfaAlto)
			-- Dentro de un área desplazable, su alto cambia con cada paso: sin
			-- esto la barra se quedaba con el alto del paso anterior y no
			-- dejaba bajar hasta el final.
			local sf = self.alfaPadre and self.alfaPadre.GetParent and self.alfaPadre:GetParent()
			if sf and sf.Contenido == self.alfaPadre and sf.SetAltoContenido then sf:SetAltoContenido(h) end
		end
		if self.alCambiar then K.Llamar(self.alCambiar, i) end
	end
	function a:Siguiente()
		local paso = self.pasos[self.alfaPaso]
		if paso and paso.listo and not paso.listo() then return end
		if self.alfaPaso >= #self.pasos then
			if opts.alTerminar then K.Llamar(opts.alTerminar, self) end
			return
		end
		self:Ir(self.alfaPaso + 1)
	end
	function a:Atras() self:Ir(self.alfaPaso - 1) end
	function a:Acomodar(ancho, alto)
		self.alfaAncho, self.alfaAlto = ancho, alto
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", self.alfaPadre, "TOPLEFT", self.alfaMargen, -self.alfaArriba)
		local y = 0
		local hw = self.Huellas:Acomodar()
		self.Huellas:ClearAllPoints()
		self.Huellas:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		self.Numero:ClearAllPoints()
		self.Numero:SetPoint("LEFT", self.Huellas, "RIGHT", ESP.m, 0)
		y = y + 26 + ESP.base
		self.Titulo:ClearAllPoints()
		self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		self.Titulo:SetWidth(ancho)
		y = y + K.AltoTexto(self.Titulo)
		if (self.Texto:GetText() or "") ~= "" then
			y = y + 6
			self.Texto:ClearAllPoints()
			self.Texto:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			y = y + K.Parrafo(self.Texto, min(ancho, 640))
		end
		y = y + ESP.l
		local p = pila(self.alfaPaso)
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		y = y + p:Acomodar(ancho)
		-- El pie: abajo del todo si hay alto; si no, tras el contenido.
		local pie = K.ALTO.boton
		local yPie = y + ESP.l
		if alto then yPie = max(yPie, alto - self.alfaArriba - self.alfaAbajo - pie) end
		self.Linea:ClearAllPoints()
		self.Linea:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(yPie - ESP.base))
		self.Linea:SetPoint("TOPRIGHT", self, "TOPLEFT", ancho, -(yPie - ESP.base))
		self.BotonAtras:ClearAllPoints()
		self.BotonAtras:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -yPie)
		self.BotonSiguiente:ClearAllPoints()
		self.BotonSiguiente:SetPoint("TOPRIGHT", self, "TOPLEFT", ancho, -yPie)
		local total = yPie + pie
		self:SetSize(ancho, total)
		return self.alfaArriba + total + self.alfaAbajo
	end
	-- 1.4.8 (U8): con el teclado, fuera de combate: Enter = «Siguiente» (o
	-- «Listo»), Alt+← = «Atrás». Las demás teclas siguen siendo del juego
	-- (moverte, el chat...); en combate el asistente no toma ninguna.
	local tec = CreateFrame("Frame", nil, a)
	a.Teclado = tec
	local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end
	local function poner()
		local si = a:IsVisible() and not enPelea() and opts.teclado ~= false
		tec:EnableKeyboard(si and true or false)
		if si and tec.SetPropagateKeyboardInput then tec:SetPropagateKeyboardInput(true) end
	end
	function a:TeclaPulsada(tecla)
		local alt = IsAltKeyDown and IsAltKeyDown()
		if (tecla == "ENTER" or tecla == "NUMPADENTER") and not alt then
			local b = self.BotonSiguiente
			if b:IsShown() and (not b.IsEnabled or b:IsEnabled()) and b.alfaActivo ~= false then
				self:Siguiente()
				return true
			end
		elseif tecla == "LEFT" and alt and self.BotonAtras:IsShown() then
			self:Atras()
			return true
		end
		return false
	end
	tec:SetScript("OnKeyDown", function(self, tecla)
		if enPelea() then return end
		local usada = a:TeclaPulsada(tecla)
		if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(not usada) end
	end)
	tec:SetScript("OnShow", poner)
	tec:SetScript("OnHide", function(self) self:EnableKeyboard(false) end)
	tec:RegisterEvent("PLAYER_REGEN_DISABLED")
	tec:RegisterEvent("PLAYER_REGEN_ENABLED")
	tec:SetScript("OnEvent", function(self, ev)
		if ev == "PLAYER_REGEN_DISABLED" then self:EnableKeyboard(false) else poner() end
	end)
	a:Ir(1)
	return a
end

---------------------------------------------------------------------------
-- Una plantilla dentro de una página de la ventana principal: su
-- view.Refresh mide la plantilla con el ancho de la página. `antes` (opcional)
-- pone los datos antes de medir. Con ListaFicha o Asistente, el alto es el
-- visible de la página (sin desplazar la página entera).
--
-- 1.3.6: la página «sucia». Volver a una página ya vista corría siempre el
-- llenado (`antes`) y el acomodo completos. Ahora una página PUEDE decir
-- cuándo sus datos siguen igual, con un cuarto argumento (opcional):
--   K.EnPagina(view, t, llenar, {
--     firma = function() return "..." end, -- una cadena (o número) que cambia
--                          -- cuando cambia lo que la página muestra; si al
--                          -- volver da lo mismo, no se llena ni se acomoda
--     edad = 30,           -- o/y: segundos que el llenado sigue valiendo
--   })
-- (también vale K.EnPagina(view, t, { llenar = fn, firma = fn, edad = n })).
-- Con las dos, la página se reusa solo si la firma es la misma Y no pasó la edad.
-- SIN firma NI edad la página se llena y acomoda en cada visita, como antes:
-- solo cambian las páginas que lo declaran. Una página que lee datos del juego
-- sin aviso debe poner `edad` o una `firma` que los incluya.
-- Siempre se vuelve a llenar (sucia) tras: K.Rehacer / N.RehacerPagina /
-- N.Repintar de esa página (aunque esté oculta: se pinta al volver),
-- cualquier SETTING_CHANGED, ALFA_MODULO, K.Repintar (cambio de aspecto), un
-- cambio de letra o de estilo, o view.alfaSucio = true. Si solo cambió el
-- ancho (o el alto visible) de la página, solo se acomoda (sin llenar).
-- La firma corre en cada visita: que sea barata y no lea textos secretos.
---------------------------------------------------------------------------
local genPaginas = 0
-- 1.3.6: todas las páginas del Kit quedan sucias (se llenan en su próxima visita).
function K.EnsuciarPaginas() genPaginas = genPaginas + 1 end
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", K.EnsuciarPaginas)
	N.Escuchar("ALFA_MODULO", K.EnsuciarPaginas)
end
K.AlRepintar(K.EnsuciarPaginas)

-- 1.3.6: la letra y el estilo con que se acomodó. El aviso de letra nueva
-- (W.OnFontChanged) llega a la ventana antes que K.Repintar al Kit, así que
-- la página lo compara ella misma.
local function aspecto()
	if K.Letra then
		local ok, cara, tam, banderas = pcall(K.Letra, "body")
		if ok then return tostring(cara) .. "|" .. tostring(tam) .. "|" .. tostring(banderas) .. "|" .. K.Estilo() end
	end
	return K.Estilo()
end

function K.EnPagina(view, plantilla, antes, opc)
	if type(antes) == "table" and opc == nil then opc, antes = antes, antes.llenar end
	opc = type(opc) == "table" and opc or {}
	local firma = type(opc.firma) == "function" and opc.firma or nil
	local edad = type(opc.edad) == "number" and opc.edad or nil
	local conMemoria = firma ~= nil or edad ~= nil
	plantilla.alfaVista = view
	view.alfaSucio = true
	local function leerFirma()
		local ok, v = pcall(firma)
		if not ok then
			N.Error(v)
			return nil
		end
		if issecretvalue and issecretvalue(v) then return nil end
		return v
	end
	view.Refresh = function()
		-- 1.7.2: a medio armar, solo quien la arma la llena; lo demás se apunta y se hace al acabar (N.RehacerPagina).
		if view.alfaArmando and not N.EnTrabajo() then
			view.alfaSucio, view.alfaOtraVez = true, true
			return view.alfaAltoMedido or max(1, K.num(view:GetHeight(), 1))
		end
		if K.DespertarEn then K.DespertarEn(view) end -- (1.7.2: tras un cambio de estilo, sus textos primero)
		local ancho = N.AnchoPagina()
		local alto = (plantilla.MostrarFicha or plantilla.BotonSiguiente) and N.AltoPagina() or nil
		local asp = aspecto()
		local sucio = view.alfaSucio or not conMemoria or view.alfaGen ~= genPaginas
			or view.alfaGenPintado ~= K.genPintado or view.alfaAspecto ~= asp
			or type(view.alfaAltoMedido) ~= "number"
		if not sucio and firma then
			local f = leerFirma()
			if f == nil or f ~= view.alfaFirma then sucio = true end
		end
		if not sucio and edad then
			local ahora = GetTime and GetTime()
			if type(ahora) ~= "number" or type(view.alfaLleno) ~= "number" or ahora - view.alfaLleno >= edad then sucio = true end
		end
		if not sucio and ancho == view.alfaAncho and alto == view.alfaAltoPag then
			return view.alfaAltoMedido -- 1.3.6: nada cambió
		end
		if K.JuntarDespertar then K.JuntarDespertar(true) end
		if sucio then
			local ok = true
			-- (1.7.2: como K.Llamar, pero llenar también puede seguir en el otro cuadro)
			if antes then
				local err
				ok, err = N.LlamarCediendo(antes)
				if not ok then N.Error(err) end
			end
			view.alfaSucio = false
			view.alfaGen, view.alfaGenPintado, view.alfaAspecto = genPaginas, K.genPintado, asp
			-- La firma se toma tras llenar: la de los datos que se muestran.
			view.alfaFirma = firma and leerFirma() or nil
			-- Un llenado que falló, o una firma que no se pudo leer: sigue sucia.
			if not ok or (firma and view.alfaFirma == nil) then view.alfaSucio = true end
			local ahora = GetTime and GetTime()
			view.alfaLleno = type(ahora) == "number" and ahora or nil
		end
		local h
		if alto then h = plantilla:Acomodar(ancho, alto) else h = plantilla:Acomodar(ancho) end
		if K.JuntarDespertar then K.JuntarDespertar(false) end
		view.alfaAncho, view.alfaAltoPag, view.alfaAltoMedido = ancho, alto, h
		return h
	end
	return plantilla
end

-- Vuelve a medir una página de la ventana principal que está a la vista
-- (tras un cambio de datos).
function K.Rehacer(plantillaOVista)
	local view = plantillaOVista and (plantillaOVista.alfaVista or plantillaOVista)
	-- 1.3.6: sucia aunque no se vea: lo que cambió oculto se pinta al volver.
	if type(view) == "table" and view.Refresh then view.alfaSucio = true end
	if not (view and view.Refresh and view.IsVisible and view:IsVisible()) then return end
	N.RehacerPagina(view)
end
