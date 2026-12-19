-- Alfa - Rutas: el clic derecho en la flecha, todo lo de la flecha a la mano (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- La flecha solo sabía moverse y, en un área, ir al siguiente lugar. Para
-- todo lo demás había que abrir el rastreador o la ventana de Alfa. Ahora su
-- clic derecho abre un menú corto con lo que se pide a la flecha:
--   Otro lugar (si el objetivo está en varios) · Volver a la guía (si va a un
--   lugar elegido a mano) · La misión más cerca · Vuelta a entregar (con 2 o
--   más listas) · Llévame a… · Buscar cerca… · Ver el camino en el mapa ·
--   Devolver la flecha a su lugar · Esconder la flecha (con «Mostrarla» en el aviso).
-- Su globo dice «Clic derecho: más opciones». El gancho va con K.Enganchar
-- (la flecha ya toma el ratón: es lo que se mueve) y nada de esto toca algo
-- protegido.
--
--   Fl.Opciones() -> { { valor = fn, texto, icono }, ... }   lo que trae el menú ahora
--   Fl.Menu()                                             lo abre junto a la flecha
--   Fl.Uso(clave)                                         cuenta lo que usas (1.7.9, 36)

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local Fl = {}
M.Flecha = Fl

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall
local format = string.format

-- La flecha y su lugar en pantalla son de Alfa (motor/Alfa/Nav/Arrow.lua):
-- N.Viaje.Flecha() y N.Viaje.RestablecerFlecha() (1.5.0).
local function arrow()
	local V = N.Viaje
	return V and type(V.Flecha) == "function" and V.Flecha() or nil
end
local function marco() return rawget(_G, "AlfaNavArrow") end

local function si(fn, ...)
	if type(fn) ~= "function" then return false end
	local ok, r = pcall(fn, ...)
	return ok and r and true or false
end

local function hayGuia()
	local ok, g = pcall(M.Guia.Actual)
	return ok and g ~= nil
end

-- 1.5.0: un destino puesto a mano (el de la guía también es propio de N.Viaje
-- cuando no hay motor: ese no cuenta).
local function destinoAMano(V)
	if not si(V.DestinoPropio) then return false end
	local t = V.DestinoActual and V.DestinoActual()
	return not (M.Guia.EsMiDestino and M.Guia.EsMiDestino(t))
end

-- 1.7.9 (36): lo que haces con la flecha, solo en tu PC (N.Uso, la «página» flecha, como el recuadro): cada opción de
-- su menú, abrir el menú, y lo de la flecha misma (Arrow.Usar: el clic que te llevó a otro lugar, «Siguiente lugar»
-- de la placa, moverla, cerrar la tarjeta de viaje). Antes nada se contaba: 0 de 18. Claves fijas: el conteo no crece
-- más allá de esta lista (y N.Uso tiene su tope). tools/leer_juego.py lee los nombres de Fl.USO_CLAVES.
Fl.USO = "flecha"
Fl.USO_CLAVES = {
	{ "menu", L["Menú de la flecha"] }, { "clic", L["Clic en la flecha"] }, { "placaSiguiente", L["Siguiente lugar"] },
	{ "mover", L["Mover la flecha"] }, { "tarjetaCerrar", L["Cerrar la tarjeta de viaje"] },
	{ "otroLugar", L["Otro lugar"] }, { "saltarTramo", L["Saltar este tramo"] }, { "porAquiNo", L["Por aquí no"] },
	{ "volverGuia", L["Volver a la guía"] },
	{ "masCerca", L["La misión más cerca"] }, { "misiones", L["Tus misiones"] }, { "entregar", L["Entregar lo listo"] },
	{ "llevame", L["Llévame a…"] }, { "circuito", L["Misiones cerca"] }, { "camino", L["Cambiar a pie o en montura"] },
	{ "verMapa", L["Ver el camino en el mapa"] }, { "restablecer", L["Devolver la flecha a su lugar"] },
	{ "esconder", L["Esconder la flecha"] }, { "mostrar", L["Mostrarla"] },
}
do
	local sembrado = false
	function Fl.Uso(clave)
		local U = N.Uso
		if not (U and U.Anotar) then return end
		if not sembrado and U.Sembrar then
			sembrado = true
			local claves = {}
			for i, x in ipairs(Fl.USO_CLAVES) do claves[i] = x[1] end
			U.Sembrar(Fl.USO, claves)
		end
		if type(clave) == "string" then U.Anotar(Fl.USO, clave) end
	end
	if N.Uso and N.Uso.Nombrar then
		local nombres = {}
		for _, x in ipairs(Fl.USO_CLAVES) do nombres[x[1]] = x[2] end
		N.Uso.Nombrar(Fl.USO, function(clave) return nombres[clave] end)
	end
end
local function contar(clave, fn)
	return function(...)
		Fl.Uso(clave)
		return fn(...)
	end
end

local function esconder()
	N.PonerAjuste("nav.arrow", false)
	M.Aviso(L["Flecha escondida"], L["La flecha se escondió. Para verla otra vez, «Mostrarla» aquí o en el menú del botón del minimapa."], {
		icono = "ic-flecha", duracion = 15, acciones = { { texto = L["Mostrarla"],
			alClic = contar("mostrar", function() N.PonerAjuste("nav.arrow", true) end) } } })
end

-- 1.8.6 (flecha, 8): «Por aquí no» ya no calla: antes, tras el clic solo cambiaba la flecha (y si no había nada que cerrar, ni eso). Ahora
-- dice qué pasó, en una línea (es la respuesta a tu clic: sale aunque haya otros avisos). -> true si cerró un tramo
function Fl.PorAquiNo()
	local V = N.Viaje
	if not (V and type(V.PorAquiNo) == "function") then return false end
	local n = V.PorAquiNo()
	if n and n ~= false then
		M.Aviso(L["Por aquí no"], L["Cerré ese tramo por 30 minutos y busco otro camino."], { icono = "ic-flecha", lya = false, sirve = false, pedido = true, duracion = 6 })
		return true
	end
	M.Aviso(L["Por aquí no"], L["No hay un camino a pie que cerrar desde aquí."], { icono = "ic-flecha", lya = false, sirve = false, pedido = true, duracion = 6 })
	return false
end

function Fl.Opciones()
	local op = {}
	local Ar, V = arrow(), N.Viaje
	if Ar and si(Ar.HayOtroLugar) then
		op[#op + 1] = { valor = function() if Ar.OtroLugar then Ar.OtroLugar() end end, texto = L["Otro lugar"], icono = "ic-huella", uso = "otroLugar" }
	end
	-- 1.5.0 (oleada 3, B): saltar el tramo de ahora (N.Viaje; su texto lo da N.Viaje).
	if V and si(V.PuedeSaltarTramo) then
		op[#op + 1] = { valor = function() V.SaltarTramo() end, texto = V.TextoSaltarTramo(), icono = "ic-huella", uso = "saltarTramo" }
	end
	-- 1.8.0 (atorado: otro camino): por aquí no se pasa (una cerca, un poste, un cerro): el tramo de adelante se cierra para
	-- ti 30 min y la flecha busca otro desde donde estás (AlfaViaje/Atorado.lua). Solo con un camino a pie que seguir.
	if V and si(V.PuedePorAquiNo) then
		op[#op + 1] = { valor = function() Fl.PorAquiNo() end, texto = L["Por aquí no"], icono = "ic-huella", uso = "porAquiNo" }
	end
	if V and destinoAMano(V) and hayGuia() then
		op[#op + 1] = { valor = function() if V.VolverALaGuia then V.VolverALaGuia() end end, texto = L["Volver a la guía"], icono = "ic-guia", uso = "volverGuia" }
	end
	if M.IrMision then
		op[#op + 1] = { valor = function() M.IrMision.MasCerca() end, texto = L["La misión más cerca"], icono = "ic-misiones", uso = "masCerca", mas = true }
	end
	-- 1.7.9 (31): elegir cuál, sin abrir la ventana
	local tm = Fl.OpcionMisiones(marco())
	if tm then tm.uso = "misiones" tm.mas = true op[#op + 1] = tm end
	local Ca = M.ListaAviso
	local listas = 0
	if Ca then for _ in pairs(Ca.Listas()) do listas = listas + 1 end end
	if listas >= 2 and N.Ajuste(M.ID .. ".vueltaEntregar") ~= false then
		op[#op + 1] = { valor = function() M.EntregarListas() end, texto = format(L["Entregar lo listo (%d)"], listas), icono = "ic-misiones", uso = "entregar", mas = true }
	end
	-- 1.5.9: un solo «Llévame a…» (los lugares de cerca; su última fila abre las ciudades y zonas).
	if M.Cerca then
		op[#op + 1] = { valor = function() M.Cerca.Menu(marco()) end, texto = L["Llévame a…"], icono = "ic-huella", uso = "llevame", mas = true }
	elseif M.Viaje and N.Ajuste(M.ID .. ".llevame") ~= false then
		op[#op + 1] = { valor = function() M.Viaje.Abrir() end, texto = L["Llévame a…"], icono = "ic-huella", uso = "llevame", mas = true }
	end
	-- 1.4.3 (31): el circuito de la zona a un clic (Circuito.lua).
	if M.Circuito and N.Ajuste(M.ID .. ".circuito") ~= false then
		op[#op + 1] = { valor = function() M.Circuito.Ahora() end, texto = L["Misiones cerca"], icono = "ic-ruta", uso = "circuito", mas = true }
	end
	-- 1.4.3 (36): el camino pensado a pie o en montura (Montura.lua); el clic pasa al siguiente modo.
	local Mt = M.Montura
	if Mt then
		local sig = Mt.Siguiente()
		op[#op + 1] = { valor = function() Mt.Cambiar(sig, true) end, icono = "ic-flecha", uso = "camino", mas = true,
			texto = format(L["Camino: %s"], L[Mt.NOMBRE[Mt.Modo()]]) }
	end
	if M.Rastreador and M.Rastreador.VerEnMapa then
		op[#op + 1] = { valor = function() M.Rastreador.VerEnMapa() end, texto = L["Ver el camino en el mapa"], icono = "ic-mapa", uso = "verMapa" }
	end
	op[#op + 1] = { separador = true }
	local Vr = N.Viaje
	if Vr and type(Vr.RestablecerFlecha) == "function" and N.Ajuste("nav.arrowPos") ~= nil then
		op[#op + 1] = { valor = function() Vr.RestablecerFlecha() end, texto = L["Devolver la flecha a su lugar"], icono = "ic-ventana", uso = "restablecer", mas = true }
	end

	op[#op + 1] = { valor = esconder, texto = L["Esconder la flecha"], icono = "ic-cerrar", uso = "esconder" }
	-- 1.7.9 (36): cada opción cuenta su clic (lo que la elige es el jugador: el menú solo se abre con su clic)
	for _, o in ipairs(op) do
		if o.uso and type(o.valor) == "function" then o.valor = contar(o.uso, o.valor) end
	end
	return op
end

-- 1.8.3 (22): el menú a la vista deja lo que importa (otro lugar, saltar este tramo, por aquí no, volver a
-- la guía, ver en el mapa, esconderla) y lo demás va en «Más ›». Fl.Opciones() sigue trayendo todo (lo que
-- cada opción hace y su `mas`); lo que se ve lo arma Fl.Vista().
--   Fl.Vista() -> opciones a la vista (con «Más ›» al final si hay más)     Fl.OpcionesMas() -> las de «Más»
function Fl.OpcionesMas()
	local mas = {}
	for _, o in ipairs(Fl.Opciones()) do if o.mas then mas[#mas + 1] = o end end
	return mas
end
function Fl.Vista()
	local vista, mas = {}, 0
	for _, o in ipairs(Fl.Opciones()) do
		if o.mas then
			mas = mas + 1
		elseif not o.separador then
			vista[#vista + 1] = o
		end
	end
	if mas > 0 then
		vista[#vista + 1] = { texto = L["Más"] .. " \226\128\186", icono = "ic-lista", valor = function()
			if InCombatLockdown and InCombatLockdown() then return end
			local f = marco()
			if f and K and K.Menu then
				K.Menu(f, Fl.OpcionesMas(), nil, function(fn) if type(fn) == "function" then fn() end end, 220)
			end
		end }
	end
	return vista
end

-- 1.7.9 (31): para cambiar de misión abrías Mis misiones (76 veces). «Tus misiones ›» abre otro menú en el mismo
-- lugar con las 5 más cerca de tu registro (las listas para entregar primero; la que sigues, marcada con la huella) y
-- «Ver todas» (la página). Elegir una es como su «Llévame». Nunca en la pelea. También en el menú del recuadro.
--   Fl.MisionesOpciones() -> opciones     Fl.OpcionMisiones(dueno) -> la opción «Tus misiones ›» | nil
Fl.TOPE_MISIONES = 5
function Fl.MisionesOpciones()
	local op = {}
	local Ir, Se = M.IrMision, M.Seguida
	local l = Ir and Ir.Cercanas and Ir.Cercanas({ tope = Fl.TOPE_MISIONES }) or {}
	local sigo = Se and Se.Actual and Se.Actual()
	if sigo then
		local esta = false
		for _, x in ipairs(l) do if x.qid == sigo then esta = true end end
		if not esta then
			table.insert(l, 1, { qid = sigo, lista = N.Cliente.ListaParaEntregar and N.Cliente.ListaParaEntregar(sigo) and true or false })
			l[Fl.TOPE_MISIONES + 1] = nil
		end
	end
	for _, x in ipairs(l) do
		local q = x.qid
		local det = x.lista and L["Lista para entregar"] or (x.seg and N.Duracion(math.max(60, x.seg), true)) or nil
		local titulo = M.TituloMision(q) or ""
		op[#op + 1] = { valor = function()
				if M.Rastreador and M.Rastreador.Uso then M.Rastreador.Uso("misionMenu") end
				AlfaRuta.LlevameMision(q)
			end, texto = det and (titulo .. "  \194\183  " .. det) or titulo,
			icono = q == sigo and "ic-huella" or (x.lista and "ic-exito" or "ic-misiones") }
	end
	if #op > 0 then op[#op + 1] = { separador = true } end
	op[#op + 1] = { valor = function() N.Abrir(M.ID) end, texto = L["Ver todas"], icono = "ic-lista" }
	return op
end
function Fl.OpcionMisiones(dueno)
	if InCombatLockdown and InCombatLockdown() then return nil end
	local Cp = N.Cliente
	local l = Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario()
	if not (type(l) == "table" and #l > 0 and dueno and K and K.Menu) then return nil end
	return { valor = function()
		if InCombatLockdown and InCombatLockdown() then return end
		K.Menu(dueno, Fl.MisionesOpciones(), nil, function(fn) if type(fn) == "function" then fn() end end, 260)
	end, texto = L["Tus misiones"] .. " \226\128\186", icono = "ic-misiones" }
end

function Fl.Menu()
	local f = marco()
	if not (f and K and K.Menu) then return false end
	Fl.Uso("menu")
	K.Menu(f, Fl.Vista(), nil, function(fn) if type(fn) == "function" then fn() end end, 220)
	return true
end

function Fl.Globo()
	local f = marco()
	if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(f) then
		local r, g, b = K.Color("textoSuave")
		GameTooltip:AddLine(L["Clic derecho: más opciones."], r, g, b)
		GameTooltip:Show()
	end
end

-- 1.8.3 (22): Lya lo dice una vez, la primera vez que la flecha te lleva lejos (más de 3 min).
Fl.LEJOS_SEGUNDOS = 180
function Fl.EnsenarLejos(segundos)
	local d = N.Datos and N.Datos(M.ID)
	if not d or d.menuFlechaDicho or type(segundos) ~= "number" or segundos < Fl.LEJOS_SEGUNDOS then return false end
	d.menuFlechaDicho = true
	M.Aviso(L["La flecha tiene más"], L["Clic derecho en la flecha: otro lugar, saltar este tramo o esconderla. Lo demás está en «Más»."], {
		icono = "ic-flecha", duracion = 14, id = "rutas.menuFlecha" })
	return true
end
if N.Escuchar then
	N.Escuchar("ALFA_VIAJE_RUTA", function()
		N.Despues(2, function()
			local V = N.Viaje
			if not (V and V.UltimaMuestra) then return end
			local _, _, _, seg = V.UltimaMuestra()
			Fl.EnsenarLejos(seg)
		end)
	end)
end

local enganchada = false
local function enganchar()
	local Ar = arrow()
	if Ar and Ar.AlUsar then Ar.AlUsar(Fl.Uso) end -- (1.7.9, 36: lo de la flecha misma)
	local f = marco()
	if enganchada or not (f and K and K.Enganchar) then return end
	enganchada = true
	K.Enganchar(f, "OnMouseUp", function(_, boton) if boton == "RightButton" then Fl.Menu() end end)
	K.Enganchar(f, "OnEnter", Fl.Globo)
end
Fl.Enganchar = enganchar

-- 1.7.1: el botón seguro que va encima de la flecha (Comodidades/BlancoFlecha.lua) también los usa.
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.FlechaMenu, AlfaRuta.FlechaGlobo = Fl.Menu, Fl.Globo

enganchar()
N.AlConectar(enganchar)
-- (1.7.9, 36: las opciones con 0 desde que entras, para saber cuáles nunca usas)
N.AlConectar(function() Fl.Uso() end)
