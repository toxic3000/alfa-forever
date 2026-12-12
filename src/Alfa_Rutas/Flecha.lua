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

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local Fl = {}
M.Flecha = Fl

local type, pairs, pcall = type, pairs, pcall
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

local function esconder()
	N.PonerAjuste("nav.arrow", false)
	M.Aviso(L["Flecha escondida"], L["La flecha se escondió. Para verla otra vez, «Mostrarla» aquí o en el menú del botón del minimapa."], {
		icono = "ic-flecha", duracion = 15, acciones = { { texto = L["Mostrarla"], alClic = function() N.PonerAjuste("nav.arrow", true) end } } })
end

function Fl.Opciones()
	local op = {}
	local Ar, V = arrow(), N.Viaje
	if Ar and si(Ar.HayOtroLugar) then
		op[#op + 1] = { valor = function() if Ar.OtroLugar then Ar.OtroLugar() end end, texto = L["Otro lugar"], icono = "ic-huella" }
	end
	-- 1.5.0 (oleada 3, B): saltar el tramo de ahora (N.Viaje; su texto lo da N.Viaje).
	if V and si(V.PuedeSaltarTramo) then
		op[#op + 1] = { valor = function() V.SaltarTramo() end, texto = V.TextoSaltarTramo(), icono = "ic-huella" }
	end
	if V and destinoAMano(V) and hayGuia() then
		op[#op + 1] = { valor = function() if V.VolverALaGuia then V.VolverALaGuia() end end, texto = L["Volver a la guía"], icono = "ic-guia" }
	end
	if M.IrMision then
		op[#op + 1] = { valor = function() M.IrMision.MasCerca() end, texto = L["La misión más cerca"], icono = "ic-misiones" }
	end
	local Ca = M.ListaAviso
	local listas = 0
	if Ca then for _ in pairs(Ca.Listas()) do listas = listas + 1 end end
	if listas >= 2 and N.Ajuste(M.ID .. ".vueltaEntregar") ~= false then
		op[#op + 1] = { valor = function() M.EntregarListas() end, texto = format(L["Entregar lo listo (%d)"], listas), icono = "ic-misiones" }
	end
	-- 1.5.9: un solo «Llévame a…» (los lugares de cerca; su última fila abre las ciudades y zonas).
	if M.Cerca then
		op[#op + 1] = { valor = function() M.Cerca.Menu(marco()) end, texto = L["Llévame a…"], icono = "ic-huella" }
	elseif M.Viaje and N.Ajuste(M.ID .. ".llevame") ~= false then
		op[#op + 1] = { valor = function() M.Viaje.Abrir() end, texto = L["Llévame a…"], icono = "ic-huella" }
	end
	-- 1.4.3 (31): el circuito de la zona a un clic (Circuito.lua).
	if M.Circuito and N.Ajuste(M.ID .. ".circuito") ~= false then
		op[#op + 1] = { valor = function() M.Circuito.Ahora() end, texto = L["Misiones cerca"], icono = "ic-ruta" }
	end
	-- 1.4.3 (36): el camino pensado a pie o en montura (Montura.lua); el clic pasa al siguiente modo.
	local Mt = M.Montura
	if Mt then
		local sig = Mt.Siguiente()
		op[#op + 1] = { valor = function() Mt.Cambiar(sig, true) end, icono = "ic-flecha",
			texto = format(L["Camino: %s"], L[Mt.NOMBRE[Mt.Modo()]]) }
	end
	if M.Rastreador and M.Rastreador.VerEnMapa then
		op[#op + 1] = { valor = function() M.Rastreador.VerEnMapa() end, texto = L["Ver el camino en el mapa"], icono = "ic-mapa" }
	end
	op[#op + 1] = { separador = true }
	local Vr = N.Viaje
	if Vr and type(Vr.RestablecerFlecha) == "function" and N.Ajuste("nav.arrowPos") ~= nil then
		op[#op + 1] = { valor = function() Vr.RestablecerFlecha() end, texto = L["Devolver la flecha a su lugar"], icono = "ic-ventana" }
	end

	op[#op + 1] = { valor = esconder, texto = L["Esconder la flecha"], icono = "ic-cerrar" }
	return op
end

function Fl.Menu()
	local f = marco()
	if not (f and K and K.Menu) then return false end
	K.Menu(f, Fl.Opciones(), nil, function(fn) if type(fn) == "function" then fn() end end, 220)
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

local enganchada = false
local function enganchar()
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
