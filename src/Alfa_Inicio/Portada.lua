-- Alfa - Inicio: la portada de Alfa (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- La página Inicio, como la aprobó Toxic («menos es más»): una sola pantalla, sin bajar.
--   1. la franja del lobo de siempre (P.NuevoSaludo: tu saludo, tu personaje y tus tres cifras);
--   2. «Sigue tu guía», con Seguir;
--   3. «¿Qué quieres hacer?»: marcas una o varias casillas y, debajo, tu ruta con Empezar (AlfaRuta.Hacer; sin
--      ella, no sale nada de esto);
--   4. «Llévame a…»: los lugares de siempre a un clic;
--   5. solo si hace falta, hasta dos renglones: lo urgente (reparar, bolsas llenas) y, si queda lugar, «Mientras
--      entrabas: 3 cosas», cuyo «Ver» abre ahí mismo un menú con ellas (1.7.9), y del 36 al 39 tu montura (1.7.9).
--   1.8.2 (35): debajo de la franja del lobo (que no se toca), hasta tres líneas que solo salen cuando dicen algo,
--      de «Cómo voy»: tu descanso, tu montura (del 36 al 39) y lo nuevo en tu entrenador, con «Llévame». Lo leen de
--      lo que Alfa ya calcula (Subir.lua, Montura.lua, Recordatorios.lua); la página «Cómo voy» sigue igual.
-- Los días de versión nueva, la franja de lo nuevo va al final (Franja.lua). Lo demás que traía Hoy (tus números,
-- el camino al 60, ¿cuánto tiempo tienes?, tu clase, tu diario) vive en Mi personaje > Cómo voy (Inicio.lua).
--
--   Po.Construir(view)   arma la página ; Po.Relayout() la acomoda otra vez (si está a la vista)
--   Po.BarraGuia() / Po.Urgentes() -> los datos de cada pieza (para el banco)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local ESP = K.ESP
local P = M.Pagina

local Po = {}
M.Portada = Po

local type, ipairs, pcall, rawget, tostring = type, ipairs, pcall, rawget, tostring
local format, concat = string.format, table.concat

local CADA_COMPLETO = 3 -- segundos entre revisiones de todo lo de la portada
local MAX_URGENTES = 2

---------------------------------------------------------------------------
-- 2. Sigue tu guía
---------------------------------------------------------------------------

local function elegirGuia() N.Emitir("SHOW_PICKER") end

-- «, a 2 min de aquí»: lo mismo que dice la flecha, o nada si no camina a ningún lado.
local function aCuanto()
	local V = N.Viaje
	if type(V) ~= "table" or type(V.UltimaMuestra) ~= "function" then return "" end
	local ok, estado, _, _, seg = pcall(V.UltimaMuestra, true)
	if not ok or estado ~= "travel" or type(seg) ~= "number" or seg < 45 then return "" end
	return format(L[", a %s de aquí"], N.Duracion(seg, true))
end

local hacer, pedir -- (abajo)

-- 2.0.0: de vuelta tras días sin jugar (N.UltimaVez.Vuelta), el mismo renglón dice hace cuánto y dónde quedaste, y
-- «Retomar» empieza por lo que tengas listo para entregar (AlfaRuta.Hacer); al acabar, la flecha vuelve a tu guía sola.
local function retomar()
	local U, H = N.UltimaVez, hacer()
	U.Volviste()
	if (pedir(H, "Listas") or 0) > 0 then
		local ok, porque = pedir(H, "Entregar")
		if ok then
			if N.EmpezarRuta then N.EmpezarRuta() end
			return
		elseif type(porque) == "string" and porque ~= "" then
			N.Imprimir(porque)
		end
	end
	P.SeguirRuta()
end

local function deVuelta(paso)
	local U = N.UltimaVez
	local v = U and U.Vuelta and N.Ajuste("nucleo.ultimaVez") ~= false and U.Vuelta() or nil
	if not v then return nil end
	local n = pedir(hacer(), "Listas") or 0
	local sigue = n > 0 and N.Plural(n, L["Primero, entregar %d misión lista"], L["Primero, entregar %d misiones listas"])
		or (paso.titulo or "") ~= "" and format(L["Sigue: %s"], paso.titulo) or nil
	local donde = format(v.zona and L["Hace %s, en %s."] or L["Hace %s."], v.dias, v.zona)
	return { icono = "ic-huella", titulo = format(L["Retoma tu guía: %s"], paso.guia ~= "" and paso.guia or L["Tu guía"]),
		texto = donde .. (sigue and (" " .. sigue) or ""),
		accion = { texto = L["Retomar"], icono = "ic-seguir", alClic = retomar } }
end

function Po.BarraGuia()
	local paso = AlfaInicio and AlfaInicio.Paso and AlfaInicio.Paso() or nil
	if not paso then
		return { icono = "ic-guia", titulo = L["Todavía no sigues una guía"], texto = L["Elige una y Alfa te lleva paso a paso."],
			accion = { texto = L["Elegir mi guía"], icono = "ic-seguir", alClic = elegirGuia } }
	end
	-- Sin paso de ahora (terminada, o quedó algo atrás): lo mismo que dice el rastreador.
	if not paso.num then
		local d = P.TarjetaPaso()
		if d then
			return { icono = d.icono, lobo = d.lobo, tono = d.tono, titulo = d.titulo, texto = d.texto,
				accion = d.accion and { texto = d.accion.texto, icono = d.accion.icono, alClic = d.accion.alClic } or nil }
		end
	end
	local vuelta = deVuelta(paso)
	if vuelta then return vuelta end
	local ahora = paso.titulo or ""
	return { icono = "ic-huella", titulo = format(L["Sigue tu guía: %s"], paso.guia ~= "" and paso.guia or L["Tu guía"]),
		texto = ahora ~= "" and (format(L["Ahora: %s"], ahora) .. aCuanto()) or nil,
		accion = { texto = L["Seguir"], icono = "ic-seguir", alClic = function() P.SeguirRuta() end } }
end

---------------------------------------------------------------------------
-- 3. ¿Qué quieres hacer? (AlfaRuta.Hacer)
---------------------------------------------------------------------------

function hacer()
	local R = rawget(_G, "AlfaRuta")
	local H = type(R) == "table" and R.Hacer
	return type(H) == "table" and type(H.Opciones) == "function" and H or nil
end

function pedir(H, nombre, ...)
	local fn = H and H[nombre]
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	N.Error(a)
	return nil
end

local function casillas()
	local H = hacer()
	local lista = {}
	local ops = pedir(H, "Opciones")
	for _, o in ipairs(type(ops) == "table" and ops or {}) do
		lista[#lista + 1] = { clave = o.clave, icono = o.icono, tono = o.tono, titulo = o.titulo, texto = o.texto,
			puede = o.puede, porque = o.porque, elegida = pedir(H, "Elegida", o.clave) and true or false }
	end
	return lista
end

local function empezar()
	local ok, porque = pedir(hacer(), "Empezar")
	if ok then
		if N.EmpezarRuta then N.EmpezarRuta() end
	elseif type(porque) == "string" and porque ~= "" then
		N.Imprimir(porque)
	end
end

local function barraRuta()
	local r = pedir(hacer(), "Resumen")
	if type(r) ~= "table" then return nil end
	local lista = r.estado == "lista"
	local peligro = type(r.peligro) == "string" and r.peligro ~= "" and K.Tenir("aviso", r.peligro) or nil
	return { icono = lista and "ic-ruta" or (r.estado == "nada" and "ic-info" or "ic-reloj"), elegida = lista,
		tono = not lista and "neutro" or nil,
		titulo = lista and format(L["Tu ruta: %s"], r.titulo or "") or r.titulo or "", texto = peligro or r.texto,
		accion = lista and { texto = L["Empezar"], icono = "ic-seguir", alClic = empezar } or nil }
end

---------------------------------------------------------------------------
-- 4. Llévame a…
---------------------------------------------------------------------------

local OTRO = "_otro"

local function lugares()
	local lista = {}
	for _, t in ipairs(P.Rapidos()) do lista[#lista + 1] = { valor = t.tipo, texto = P.NombreCorto(t) } end
	if #lista > 0 then lista[#lista + 1] = { valor = OTRO, texto = L["Otro lugar…"] } end
	return lista
end

local function llevame(v, boton)
	local Ce = rawget(_G, "AlfaCerca")
	if type(Ce) ~= "table" then return end
	if v == OTRO then
		if type(Ce.Menu) == "function" then K.Llamar(Ce.Menu, boton) end
	elseif type(Ce.Ir) == "function" then
		K.Llamar(Ce.Ir, v)
	end
end

---------------------------------------------------------------------------
-- 5. Lo urgente
---------------------------------------------------------------------------

local URGE = { equipo = true, bolsas = true }

function Po.Urgentes()
	local lista = {}
	local ok, alertas = pcall(function() return AlfaInicio.Alertas() end)
	for _, a in ipairs(ok and type(alertas) == "table" and alertas or {}) do
		if URGE[a.clave] and #lista < MAX_URGENTES then
			lista[#lista + 1] = { icono = a.icono, tono = a.tono, titulo = a.titulo, texto = a.texto, alto = K.ALTO.compacta,
				accion = a.accion and { texto = L["Llévame"], icono = "ic-seguir", tipo = "secundario", alClic = a.accion.alClic } or nil }
		end
	end
	-- Lo que se guardó mientras entrabas (N.AlEntrar).
	local n = #P.TarjetasAlEntrar()
	if n > 0 and #lista < MAX_URGENTES then
		lista[#lista + 1] = { icono = "ic-hoy", tono = "neutro", alto = K.ALTO.compacta, entrabas = n,
			titulo = N.Plural(n, L["Mientras entrabas: %d cosa"], L["Mientras entrabas: %d cosas"]),
			accion = { texto = L["Ver"], tipo = "secundario", alClic = function(boton) Po.MenuEntrabas(boton) end } }
	end
	-- (1.8.2, 35: la montura pasó a Po.Vamos, debajo de la franja del lobo: una sola vez, no aquí también)
	return lista
end

---------------------------------------------------------------------------
-- 1.8.2 (35): lo de «Cómo voy» donde ya miras
---------------------------------------------------------------------------
Po.MAX_VAMOS = 3

-- -> { { clave, icono, tono, titulo, texto, ayuda, accion = { texto, alClic } }, ... } (solo lo que dice algo)
function Po.Vamos()
	local lista = {}
	-- Descansado: tu descanso, en lo que vale (un nivel entero = 100 %).
	local Sb = M.Subir
	local ok, d = N.Intentar("inicio.vamos.descanso", function() return Sb and Sb.Datos() end)
	if ok and type(d) == "table" and not d.maximo and (d.descanso or 0) > 0 and (d.xpMax or 0) > 0 then
		local pct = math.max(1, math.floor(d.descanso / d.xpMax * 100 + 0.5))
		lista[#lista + 1] = { clave = "descanso", icono = "ic-hoy", tono = "neutro", titulo = L["Descansado"],
			texto = format(L["%d %% de un nivel"], pct),
			ayuda = L["Lo que cazas da el doble de experiencia hasta gastar tu descanso. Se llena en una posada o en una ciudad."] }
	end
	-- Tu montura (del 36 al 39, sin montura: Montura.lua).
	local Mo = M.Montura
	if Mo and Mo.Renglon then
		local ok2, r = N.Intentar("inicio.montura", Mo.Renglon)
		if ok2 and r then lista[#lista + 1] = r end
	end
	-- Entrenador: lo que ya te puede enseñar (Recordatorios.lua lo cuenta de lo que Alfa leyó en tu instructor).
	local Rc = M.Rec
	local e = Rc and Rc.Entrenar and Rc.Entrenar()
	if type(e) == "table" and e.listo and (e.n or 0) > 0 then
		local texto = N.Plural(e.n, L["%d cosa nueva"], L["%d cosas nuevas"])
		if (e.costo or 0) > 0 then texto = texto .. " \194\183 " .. N.Dinero(e.costo) end
		lista[#lista + 1] = { clave = "entrenador", icono = "ic-nivel", tono = "acento", titulo = L["Entrenador"], texto = texto,
			ayuda = L["Lo que tu entrenador de clase ya te puede enseñar, de lo que Alfa vio en él."],
			accion = { texto = L["Llévame"], alClic = function() if Rc.IrA then Rc.IrA("class") end end } }
	end
	-- 1.9.7 (9): dónde se va tu hora, con un consejo (TuHora.lua). Al final: es lo primero que cede si no cabe.
	local ok3, hora = N.Intentar("inicio.tuhora", function() return M.TuHora and M.TuHora.Renglon() end)
	if ok3 and hora then lista[#lista + 1] = hora end
	while #lista > Po.MAX_VAMOS do lista[#lista] = nil end
	return lista
end

-- Las líneas: un ícono, «Titulo: texto» en una sola línea y, si trae, su botón.
local FILA_VAMOS = 20
local function armarVamos(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.filas = {}
	local function fila(i)
		local r = f.filas[i]
		if r then return r end
		r = CreateFrame("Frame", nil, f)
		r:SetHeight(FILA_VAMOS)
		r.Icono = K.Icono(r, "ic-hoy", 14, "acento")
		r.Icono:SetPoint("LEFT", r, "LEFT", 4, 0)
		r.Texto = K.Texto(r, "cuerpo", "texto")
		r.Texto:SetPoint("LEFT", r.Icono, "RIGHT", ESP.s, 0)
		r.Texto:SetJustifyH("LEFT")
		r.Texto:SetWordWrap(false)
		r.Boton = K.Boton(r, L["Llévame"], function(b)
			local d = b:GetParent().alfaDatos
			local a = d and d.accion
			if a and a.alClic then
				if N.Uso and N.Uso.Anotar then N.Uso.Anotar("inicio", "vamos." .. tostring(d.clave)) end
				K.Llamar(a.alClic, b)
			end
		end, { tipo = "secundario", tam = "chico" })
		r.Boton:SetPoint("RIGHT", r, "RIGHT", 0, 0)
		f.filas[i] = r
		return r
	end
	function f:Poner(lista)
		self.lista = lista or {}
		for i, d in ipairs(self.lista) do
			local r = fila(i)
			r.alfaDatos = d
			K.SetIcono(r.Icono, d.icono or "ic-hoy", d.tono == "acento" and "acento" or "textoSuave")
			r.Texto:SetText((d.titulo or "") .. ": " .. (d.texto or ""))
			local a = d.accion
			r.Boton:SetShown(a and true or false)
			if a then r.Boton:SetTexto(a.texto or L["Llévame"]) end
			if d.ayuda then K.ConInfo(r, d.titulo, d.ayuda) end
			r:Show()
		end
		for i = #self.lista + 1, #self.filas do self.filas[i].alfaDatos = nil self.filas[i]:Hide() end
	end
	function f:Acomodar(ancho)
		local n = self.lista and #self.lista or 0
		for i = 1, n do
			local r = self.filas[i]
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(i - 1) * FILA_VAMOS)
			r:SetSize(ancho, FILA_VAMOS)
			local a = self.lista[i].accion
			local ocupa = a and (r.Boton:GetWidth() + ESP.s) or 0
			r.Texto:SetWidth(math.max(40, ancho - 4 - 14 - ESP.s - ocupa))
		end
		local alto = n * FILA_VAMOS
		self:SetSize(ancho, math.max(1, alto))
		return alto
	end
	return f
end

-- 1.7.9 (63): «Mientras entrabas: Ver» ya no te manda a Cómo voy (una página que casi nadie abre): abre ahí mismo un
-- menú con lo guardado (lo más nuevo primero, hasta MAX_MENU), cada cosa con su acción, y al final «Ver todo en Lo que
-- me perdí» (tus avisos, pestaña «Al entrar»). Lo que eliges se da por visto (como su «Listo» en Cómo voy).
local MAX_MENU = 5
local VER_TODO = "_todo"
Po.MAX_MENU = MAX_MENU

-- -> { { valor = id, texto, icono }, ..., separador, «Ver todo» }
function Po.OpcionesEntrabas()
	local guardado, ops = P.AlEntrar(), {}
	for i = #guardado, 1, -1 do
		local o = guardado[i]
		if #ops >= MAX_MENU then break end
		if type(o) == "table" and o.id and (o.titulo or o.texto) then
			local t = (type(o.titulo) == "string" and o.titulo ~= "") and o.titulo or o.texto
			ops[#ops + 1] = { valor = o.id, texto = t, icono = o.icono or "ic-hoy" }
		end
	end
	if #ops > 0 then ops[#ops + 1] = { separador = true, valor = "_sep" } end
	ops[#ops + 1] = { valor = VER_TODO, texto = L["Ver todo en Lo que me perdí"], icono = "ic-aviso" }
	return ops
end

local function usar(clave) if N.Uso and N.Uso.Anotar then N.Uso.Anotar("inicio", clave) end end

function Po.ElegirEntrabas(valor)
	if valor == VER_TODO then
		usar("Mientras entrabas · Ver todo")
		if N.AlEntrarAAvisos then N.AlEntrarAAvisos() end
		if N.VerAvisos then N.VerAvisos("deentrada") end
		return
	end
	local o
	for _, x in ipairs(P.AlEntrar()) do if type(x) == "table" and x.id == valor then o = x end end
	if not o then return end
	usar("Mientras entrabas · una cosa")
	if N.OlvidarAlEntrar then N.OlvidarAlEntrar(o.id) end
	local a = type(o.accion) == "table" and o.accion or nil
	if a and type(a.alClic) == "function" then
		K.Llamar(a.alClic)
	else
		-- Sin acción: lo que decía, en un aviso junto a la ventana.
		K.Aviso({ titulo = o.titulo, texto = o.texto, icono = o.icono or "ic-hoy", pedido = true })
	end
	Po.Relayout(0)
end

function Po.MenuEntrabas(boton)
	if type(boton) ~= "table" then return end
	K.Menu(boton, Po.OpcionesEntrabas(), nil, Po.ElegirEntrabas, 300)
end

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------

local ui

-- Todo lo que se ve, en una sola firma: si no cambió, no se vuelve a acomodar nada.
local function leer()
	-- (1.9.1, 25: entre dato y dato, N.Respiro: con un clic, lo que no quepa sigue en el otro cuadro)
	local d = { guia = Po.BarraGuia() }
	N.Respiro()
	d.casillas = casillas()
	N.Respiro()
	d.lugares = lugares()
	d.urgentes = Po.Urgentes()
	N.Respiro()
	d.vamos = Po.Vamos()
	N.Respiro()
	-- (con algo urgente a la vista, «Cómo voy» espera: la portada cabe sin bajar)
	while #d.urgentes > 0 and #d.vamos > 0 do d.vamos[#d.vamos] = nil end
	if #d.casillas > 0 then d.ruta = barraRuta() end
	-- Con algo urgente, los renglones van más juntos: todo sigue cabiendo sin bajar.
	if #d.urgentes > 0 then
		d.guia.alto = K.ALTO.compacta
		if d.ruta then d.ruta.alto = K.ALTO.compacta end
	end
	local f = {}
	local function anotar(x)
		if x then f[#f + 1] = concat({ tostring(x.icono), x.titulo or "", x.texto or "", x.accion and x.accion.texto or "" }, "\1") end
	end
	anotar(d.guia)
	for _, c in ipairs(d.casillas) do
		anotar(c)
		f[#f + 1] = tostring(c.elegida) .. tostring(c.puede) .. tostring(c.porque)
	end
	anotar(d.ruta)
	for _, o in ipairs(d.lugares) do f[#f + 1] = o.valor end
	for _, u in ipairs(d.urgentes) do anotar(u) end
	for _, v in ipairs(d.vamos) do anotar(v) end
	d.firma = concat(f, "\2")
	return d
end

local function llenar()
	local d = leer()
	Po.firma = d.firma
	Po.vamosDe = d.vamos
	Po.guiaDe, Po.rutaDe = d.guia, d.ruta
	ui.enVamos.espacio, ui.enGuia.espacio = ESP.s, ESP.m
	K.Mostrar(ui.numeros, true)
	N.Respiro()
	P.franja:Llenar()
	N.Respiro()
	P.saludo:Llenar()
	N.Respiro()
	ui.vamos:Poner(d.vamos) -- 1.8.2 (35)
	K.Mostrar(ui.vamos, #d.vamos > 0)
	N.Respiro()
	ui.guia:Set(d.guia)
	N.Respiro()
	ui.numeros:Llenar()
	N.Respiro()
	local conCasillas = #d.casillas > 0
	ui.casillas:Llenar(d.casillas)
	K.Mostrar(ui.secHacer, conCasillas)
	K.Mostrar(ui.casillas, conCasillas)
	N.Respiro()
	if d.ruta then ui.ruta:Set(d.ruta) end
	K.Mostrar(ui.ruta, d.ruta ~= nil)
	N.Respiro()
	ui.lugares:SetOpciones(d.lugares)
	for i, o in ipairs(d.lugares) do
		if o.valor ~= OTRO then K.ConInfo(ui.lugares.botones[i], P.InfoLugar(o.valor)) end
	end
	K.Mostrar(ui.secLugares, #d.lugares > 0)
	K.Mostrar(ui.lugares, #d.lugares > 0)
	local visibles = {}
	for i, u in ipairs(d.urgentes) do
		N.Respiro()
		local b = ui.urgentesPool[i]
		if not b then
			b = K.Barra(ui.urgentes)
			ui.urgentesPool[i] = b
		end
		b:Set(u)
		b:Show()
		visibles[i] = b
	end
	for i = #visibles + 1, #ui.urgentesPool do ui.urgentesPool[i]:Hide() end
	ui.urgentes:SetElementos(visibles)
	K.Mostrar(ui.urgentes, #visibles > 0)
end

local pendiente = false
function Po.Relayout(en)
	if pendiente or not (Po.view and Po.view:IsVisible()) then return end
	pendiente = true
	N.Despues(type(en) == "number" and en or 0.3, function()
		pendiente = false
		if Po.view and Po.view:IsVisible() then N.RehacerPagina(Po.view) end
	end)
end

-- Cada segundo con la portada a la vista: las cifras de la franja; cada tres, si algo más cambió.
local function latido()
	if not (Po.view and Po.view:IsVisible() and ui) then return end
	Po.tick = (Po.tick or 0) + 1
	if P.saludo:Repintar() then return Po.Relayout() end
	if Po.tick % CADA_COMPLETO == 0 then
		if ui.numeros:Repintar() then return Po.Relayout() end
		-- (2.0.0: y si van en una línea, su línea)
		for i, x in ipairs(Po.vamosDe or {}) do
			if x.clave == "numeros" then Po.vamosDe[i] = P.LineaNumeros() ui.vamos:Poner(Po.vamosDe) break end
		end
		Po.Revisar()
	end
end
Po.Latido = latido

-- Si algo de lo que se ve cambió, la portada se vuelve a acomodar (Recordatorios.lua lo pide al cambiar una alerta).
function Po.Revisar()
	if Po.view and Po.view:IsVisible() and ui and leer().firma ~= Po.firma then Po.Relayout(0) end
end

local function alMostrar()
	if Po.ticker then Po.ticker:Cancel() end
	Po.tick = 0
	Po.ticker = N.Ticker("inicio.portada", 1, latido)
end
local function alOcultar()
	if Po.ticker then
		Po.ticker:Cancel()
		Po.ticker = nil
	end
end

function Po.Construir(view)
	Po.view = view
	local t = K.Tablero(view, { margen = N.MargenPagina(), arriba = ESP.m, abajo = ESP.m })
	Po.tablero = t
	t:SetAccion(nil)
	if K.SelloBando then
		K.SelloBando(view, { tira = false, nivel = 0 })
		if K.SelloVentanaAlfa then K.SelloVentanaAlfa() end
	end
	local x = t.Extra
	ui = { urgentesPool = {} }
	Po.ui = ui
	P.saludo = t:AgregarBloque(P.NuevoSaludo(x))
	-- 1.8.2 (35): debajo de la franja del lobo (que no se toca), lo de «Cómo voy» que dice algo
	ui.vamos = t:AgregarBloque(armarVamos(x), { espacio = ESP.s })
	ui.enVamos = x.bloques[#x.bloques]
	ui.guia = t:AgregarBloque(K.Barra(x), { espacio = ESP.m })
	ui.enGuia = x.bloques[#x.bloques]
	-- 1.9.1 (40): tu XP por hora, tu nivel y tu oro de hoy (lo útil de «Cómo voy»)
	ui.numeros = t:AgregarBloque(P.NuevosNumerosInicio(x), { espacio = ESP.s })
	ui.secHacer = t:AgregarBloque(K.Seccion(x, L["¿Qué quieres hacer? Marca una o varias"]), { espacio = ESP.s })
	ui.casillas = t:AgregarBloque(K.Casillas(x), { espacio = ESP.xs })
	ui.casillas.alCambiar = function(clave, si)
		pedir(hacer(), "Elegir", clave, si)
		Po.Relayout(0)
	end
	ui.ruta = t:AgregarBloque(K.Barra(x), { espacio = ESP.s })
	ui.secLugares = t:AgregarBloque(K.Seccion(x, L["Llévame a…"]), { espacio = ESP.s })
	-- (su engrane: los lugares de la fila los eliges tú)
	ui.secLugares.Enlace = K.BotonIcono(ui.secLugares, "ic-ajustes", function(b) P.MenuRapidos(b) end,
		{ tam = K.ALTO.botonChico, ayuda = L["Elegir los lugares de esta fila"] })
	ui.lugares = t:AgregarBloque(K.Segmentos(x, { estilo = "pildoras", opciones = {}, valor = "", alCambiar = function(v, seg)
		seg:SetValor("") -- (no es una elección: es un botón; se puede volver a tocar)
		local boton
		for _, b in ipairs(seg.botones) do if b.alfaValorOpcion == v then boton = b end end
		llevame(v, boton)
	end }), { espacio = ESP.xs })
	ui.urgentes = t:AgregarBloque(K.Rejilla(x, { min = 340, gap = ESP.s }), { espacio = ESP.m })
	P.franja = t:AgregarBloque(P.NuevaFranja(x), { espacio = ESP.m })
	-- 1.9.1 (40): todo cabe sin bajar. Si va llena (un destino marcado, algo urgente, la montura), primero se va «Descansado»
	-- (ya lo dice la barra de arriba), luego los tres números quedan en un renglón y, si aún no cabe, esperan.
	-- 2.0.0 (9): antes que nada se compactan tu guía y tu ruta; y ese renglón es una línea de verdad (antes medía igual que
	-- las tarjetas y, con guía y ruta, los números nunca salían).
	local acomodar = t.Acomodar
	local function sin(clave)
		return function()
			local v = Po.vamosDe or {}
			for i, x in ipairs(v) do
				if x.clave == clave then
					table.remove(v, i)
					ui.vamos:Poner(v)
					K.Mostrar(ui.vamos, #v > 0)
					return true
				end
			end
		end
	end
	local function compactar(b, d)
		if not d or d.alto == K.ALTO.compacta then return false end
		d.alto = K.ALTO.compacta
		b:Set(d)
		return true
	end
	local pasos = {
		function()
			ui.enVamos.espacio, ui.enGuia.espacio = ESP.xs, ESP.s
			local g, r = compactar(ui.guia, Po.guiaDe), compactar(ui.ruta, Po.rutaDe)
			return g or r
		end,
		sin("hora"), -- (1.9.7)
		sin("descanso"),
		function()
			if not ui.numeros:IsShown() then return end
			K.Mostrar(ui.numeros, false)
			local v = Po.vamosDe or {}
			v[#v + 1] = P.LineaNumeros()
			ui.vamos:Poner(v)
			K.Mostrar(ui.vamos, true)
			return true
		end,
		sin("numeros"),
	}
	function t:Acomodar(ancho)
		local alto = acomodar(self, ancho)
		local cabe = N.AltoPagina and N.AltoPagina() or alto
		-- (2.0.0: si solo sobra el margen de abajo, que está vacío, cabe: se come casi todo)
		local function lleno() return alto > cabe + self.alfaAbajo - 2 end
		for _, paso in ipairs(pasos) do
			if not lleno() then break end
			if paso() then alto = acomodar(self, ancho) end
		end
		return lleno() and alto or math.min(alto, cabe)
	end
	K.EnPagina(view, t, function()
		llenar()
		-- (la ventana crea la vista ya visible: su primer OnShow no llega)
		if view:IsVisible() and not Po.ticker then alMostrar() end
	end)
	view:HookScript("OnShow", alMostrar)
	view:HookScript("OnHide", alOcultar)
end

-- Lo que cambia la portada se ve al momento.
for _, msg in ipairs({ "ALFA_HACER", "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_FIN", "ALFA_ALENTRAR", "ALFA_DESCARTE", "ALFA_BANDO",
	"ALFA_PANTALLA", "ALFA_DATOS_LISTOS", "INICIO_HORA" }) do
	N.Escuchar(msg, function() Po.Relayout() end)
end
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING" }) do
	N.Evento(ev, function() Po.Relayout() end)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "inicio.portada" or ruta == "inicio.cercaRapidos" or ruta == "rutas.cercaHoy" then Po.Relayout() end
end)
