-- Alfa - Rutas: la fiesta de hoy (1.5.7, C8). toxic3000 / La Jauría. GPL-3.0.
--
-- Cuando el calendario del juego dice que hoy hay fiesta (Halloween de Azeroth,
-- el Festival de Invierno, el Fuego del Solsticio…), Hoy («Para ti ahora»)
-- trae una tarjeta: «4 misiones de la fiesta a tu nivel · 2 comerciantes de la
-- fiesta cerca», con «Guíame» a quien te da la primera (o al comerciante más
-- cercano) y «Ver todo» con cada una. Sin fiesta no sale nada.
-- Antes los datos de la fiesta solo servían para SACAR a sus PNJ de las guías
-- (Alfa_Mundo/MisionesColor.lua) y Lya solo la comentaba (Alfa_Lya/Ahora.lua).
--
-- De dónde sale:
--   * qué fiesta hay hoy: el calendario del juego (C_Calendar, los eventos de tipo
--     HOLIDAY de hoy, su número = eventID); si no responde, las de fecha fija del
--     Clásico (141 Festival de Invierno, 324 Halloween, 341 Fuego del Solsticio);
--   * sus misiones y sus PNJ: los datos de Alfa (AlfaDatos.DeFiesta /
--     MisionesDeFiesta, de game_event de las bases: solo números); los nombres, del juego.
-- Solo lectura; nada en combate; lo armado vale 60 s.
--
--   Fi.Hoy() -> { { id, nombre }, ... }
--   Fi.DeHoy() -> { id, nombre, misiones = { { qid, titulo, lugar } }, comerciantes = { { npc, nombre, lugar, segundos } } } | nil
--   Fi.Tarjeta() -> tarjeta de Hoy | nil     Fi.Guiar(x) -> ok     Fi.Abrir()
-- Contrato: AlfaRuta.FiestaHoy(), AlfaRuta.FiestaTarjeta(), AlfaRuta.FiestaResumen() -> nombre, misiones, comerciantes | nil.

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local type, ipairs, pairs, tonumber, tostring, pcall, rawget, format = type, ipairs, pairs, tonumber, tostring, pcall, rawget, string.format
local min, max = math.min, math.max

local Fi = {}
M.Fiesta = Fi

Fi.CACHE = 60
Fi.CERCA = 900        -- s: un comerciante «cerca» (lo que se tarda en recta a tu paso)
Fi.MAX = 12           -- cuántas misiones y comerciantes se miran, como mucho

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function AD()
	local D = rawget(_G, "AlfaDatos")
	return type(D) == "table" and D or nil
end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end
local function nivel() return N.LeerNumero and N.LeerNumero(UnitLevel and UnitLevel("player")) or 1 end

---------------------------------------------------------------------------
-- Qué fiesta hay hoy
---------------------------------------------------------------------------
-- Las de fecha fija del Clásico (por si el calendario no responde): { id, desde, hasta }
Fi.FIJAS = {
	{ id = 341, desde = { 6, 21 }, hasta = { 7, 5 }, nombre = "el Festival del Fuego del Solsticio de Verano" },
	{ id = 324, desde = { 10, 18 }, hasta = { 11, 1 }, nombre = "Halloween de Azeroth" },
	{ id = 141, desde = { 12, 15 }, hasta = { 1, 2 }, nombre = "el Festival de Invierno" },
}
local function dentro(m, d, desde, hasta)
	local v, a, b = m * 100 + d, desde[1] * 100 + desde[2], hasta[1] * 100 + hasta[2]
	if a <= b then return v >= a and v <= b end
	return v >= a or v <= b
end

local function delCalendario()
	local out = {}
	local C, T = rawget(_G, "C_Calendar"), rawget(_G, "C_DateAndTime")
	if not (type(C) == "table" and type(T) == "table" and type(C.GetNumDayEvents) == "function"
		and type(C.GetDayEvent) == "function" and type(T.GetCurrentCalendarTime) == "function") then return out end
	local hoy = llamar(T.GetCurrentCalendarTime)
	if type(hoy) ~= "table" or secreto(hoy) or not tonumber(hoy.monthDay) then return out end
	-- (el mes que tiene abierto el calendario debe ser el de hoy: el desfase 0)
	if type(C.GetMonthInfo) == "function" then
		local info = llamar(C.GetMonthInfo, 0)
		if type(info) == "table" and tonumber(info.month) and (info.month ~= hoy.month or info.year ~= hoy.year) then return out end
	end
	local n = llamar(C.GetNumDayEvents, 0, hoy.monthDay)
	n = not secreto(n) and tonumber(n) or 0
	for i = 1, min(n, 20) do
		local e = llamar(C.GetDayEvent, 0, hoy.monthDay, i)
		if type(e) == "table" and not secreto(e) and e.calendarType == "HOLIDAY" and type(e.title) == "string"
			and not secreto(e.title) and e.title ~= "" then
			out[#out + 1] = { id = tonumber(e.eventID), nombre = e.title }
		end
	end
	return out
end

function Fi.Hoy(m, d)
	local out = delCalendario()
	if #out > 0 then return out end
	m = tonumber(m) or tonumber(date and date("%m")) or 1
	d = tonumber(d) or tonumber(date and date("%d")) or 1
	for _, f in ipairs(Fi.FIJAS) do
		if dentro(m, d, f.desde, f.hasta) then out[#out + 1] = { id = f.id, nombre = L[f.nombre] } end
	end
	return out
end

---------------------------------------------------------------------------
-- Sus misiones y sus comerciantes
---------------------------------------------------------------------------
local function lado()
	local f = N.FaccionLetra and N.FaccionLetra() or nil
	return f == "A" and "A" or f == "H" and "H" or nil
end

local function deFiesta(id)
	local D = AD()
	if not (D and id) then return { misiones = {}, pnj = {} } end
	local x = D.DeFiesta and llamar(D.DeFiesta, id)
	if type(x) ~= "table" then
		x = { misiones = D.MisionesDeFiesta and llamar(D.MisionesDeFiesta, id) or {}, pnj = {} }
	end
	x.misiones = type(x.misiones) == "table" and x.misiones or {}
	x.pnj = type(x.pnj) == "table" and x.pnj or {}
	return x
end

-- El lugar más cercano de un PNJ (y lo que se tarda en recta).
local function lugar(npc, desde)
	local D = AD()
	local ls = D and D.Lugares and llamar(D.Lugares, npc)
	local mejor, mc
	for _, p in ipairs(type(ls) == "table" and ls or {}) do
		if type(p) == "table" and p.map and p.x and p.y then
			local c = desde and M.LineaRecta and tonumber(M.LineaRecta(desde, p)) or M.LEJOS or 3600
			if not mc or c < mc then mejor, mc = p, c end
		end
	end
	return mejor, mc
end

local function armar(f)
	local D = AD()
	local x = deFiesta(f.id)
	local nv, yo, desde = nivel(), lado(), M.Aqui and M.Aqui() or nil
	local C = N.Cliente
	local r = { id = f.id, nombre = f.nombre, misiones = {}, comerciantes = {} }
	for _, q in ipairs(x.misiones) do
		if #r.misiones >= Fi.MAX then break end
		local m = D and D.Mision and llamar(D.Mision, q)
		local hecha = C and C.MisionHecha and C.MisionHecha(q)
		local suLado = D and D.Lado and llamar(D.Lado, q)
		local minimo = type(m) == "table" and tonumber(m.min) or 0
		if not hecha and minimo <= nv and (not suLado or not yo or suLado == yo) then
			local quien = type(m) == "table" and type(m.inicio) == "table" and m.inicio[1] or nil
			local l, c = nil, nil
			if quien and quien > 0 then l, c = lugar(quien, desde) end
			r.misiones[#r.misiones + 1] = { qid = q, titulo = M.TituloMision(q), lugar = l, segundos = c, enRegistro = C and C.EnMision and C.EnMision(q) or false }
		end
	end
	table.sort(r.misiones, function(a, b) return (a.segundos or 1e9) < (b.segundos or 1e9) end)
	for _, npc in ipairs(x.pnj) do
		local info = D and D.Info and llamar(D.Info, npc)
		if type(info) == "table" and info.es and info.es.vende and (not info.lado or not yo or info.lado == yo) then
			local l, c = lugar(npc, desde)
			if l and c and c <= Fi.CERCA then
				r.comerciantes[#r.comerciantes + 1] = { npc = npc, nombre = D.Nombre and llamar(D.Nombre, "pnj", npc) or nil, lugar = l, segundos = c }
			end
		end
	end
	table.sort(r.comerciantes, function(a, b) return a.segundos < b.segundos end)
	return r
end

local cache = { t = -1e9 }
function Fi.Olvidar() cache = { t = -1e9 } end

function Fi.DeHoy()
	local t = GetTime and GetTime() or 0
	if cache.listo and (t - cache.t < Fi.CACHE or enCombate()) then return cache.r end
	cache.t, cache.listo, cache.r = t, true, nil
	for _, f in ipairs(Fi.Hoy()) do
		local ok, r = pcall(armar, f)
		if ok and r and (#r.misiones > 0 or #r.comerciantes > 0) then cache.r = r break end
	end
	return cache.r
end

---------------------------------------------------------------------------
-- Guíame
---------------------------------------------------------------------------
function Fi.Guiar(x)
	if type(x) ~= "table" then
		local r = Fi.DeHoy()
		x = r and (r.misiones[1] and r.misiones[1].lugar and r.misiones[1] or r.comerciantes[1]) or nil
	end
	if not x then return false, "nada" end
	if enCombate() then
		M.TrasPelea(L["La fiesta de hoy"], "fiesta", function() Fi.Guiar(x) end, "llevo")
		return false, "combat"
	end
	if x.qid and x.enRegistro and AlfaRuta and AlfaRuta.LlevameMision then return AlfaRuta.LlevameMision(x.qid) end
	local p = x.lugar
	local Ir = M.IrMision
	local nombre = x.nombre or x.titulo or L["La fiesta de hoy"]
	local t = p and Ir and Ir.Viajar and Ir.Viajar({ map = p.map, x = p.x, y = p.y }, nombre, L["La fiesta de hoy"])
	if not t then
		M.Aviso(L["La fiesta de hoy"], L["Todavía no sé dónde queda: el juego lo marca en tu mapa durante la fiesta."], { icono = "ic-aviso", tono = "aviso" })
		return false, "sinLugar"
	end
	M.Empezar()
	M.Aviso(L["La fiesta de hoy"], format(L["Vamos con %s. Sigue la flecha."], M.Citar(nombre)), { icono = "ic-flecha" })
	return true
end

---------------------------------------------------------------------------
-- La tarjeta de Hoy
---------------------------------------------------------------------------
function Fi.Tarjeta()
	if enCombate() then return nil end
	-- (sin fiesta hoy no hace falta nada; con fiesta, los datos de Alfa sin cargarlos en este cuadro)
	if #Fi.Hoy() == 0 or (M.DatosParaHoy and not M.DatosParaHoy()) then return nil end
	local r = Fi.DeHoy()
	if not r then return nil end
	local partes = {}
	if #r.misiones > 0 then partes[#partes + 1] = N.Plural(#r.misiones, L["%d misión de la fiesta a tu nivel"], L["%d misiones de la fiesta a tu nivel"]) end
	if #r.comerciantes > 0 then partes[#partes + 1] = N.Plural(#r.comerciantes, L["%d comerciante de la fiesta cerca"], L["%d comerciantes de la fiesta cerca"]) end
	local primero = (r.misiones[1] and (r.misiones[1].lugar or r.misiones[1].enRegistro) and r.misiones[1]) or r.comerciantes[1]
	local t = {
		clave = "fiesta", icono = "ic-raros", tono = "acento", sobre = L["La fiesta de hoy"],
		titulo = r.nombre or L["Hoy hay fiesta en Azeroth"], texto = table.concat(partes, "  \194\183  "),
		ayuda = L["Lo que solo hay en esta fiesta, a tu nivel. «Guíame» te lleva con quien da la primera misión."],
		descartarClave = "hoy.fiesta." .. tostring(r.id) .. "." .. (date and date("%Y") or ""),
	}
	if primero then t.accion = { texto = L["Guíame"], icono = "ic-seguir", alClic = function() Fi.Guiar(primero) end } end
	t.secundaria = { texto = L["Ver todo"], alClic = function() Fi.Abrir() end }
	return t
end

---------------------------------------------------------------------------
-- La ventana: cada misión y cada comerciante, con «Guíame»
---------------------------------------------------------------------------
local v, ui = nil, {}

local function llenar()
	if not (v and v:IsShown()) then return end
	Fi.Olvidar()
	local r = Fi.DeHoy()
	local lista = {}
	for _, x in ipairs(r and r.misiones or {}) do
		lista[#lista + 1] = { variante = "compacta", icono = "ic-misiones", tono = "acento", titulo = x.titulo or L["Una misión"],
			texto = x.lugar and (M.Zona(x.lugar.map) or "") or L["Aún no sé dónde se toma"],
			accion = (x.lugar or x.enRegistro) and { texto = L["Guíame"], alClic = function() Fi.Guiar(x) end } or nil }
	end
	for _, x in ipairs(r and r.comerciantes or {}) do
		lista[#lista + 1] = { variante = "compacta", icono = "ic-oro", tono = "neutro", titulo = x.nombre or L["Comerciante de la fiesta"],
			texto = format(L["Comerciante de la fiesta · %s"], M.Zona(x.lugar.map) or ""),
			accion = { texto = L["Guíame"], alClic = function() Fi.Guiar(x) end } }
	end
	v:SetTitulo(r and r.nombre or L["La fiesta de hoy"], L["Lo que solo hay en esta fiesta, a tu nivel"], "ic-raros")
	ui.lista:Llenar(lista)
	K.Mostrar(ui.lista, #lista > 0)
	K.Mostrar(ui.vacio, #lista == 0)
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

function Fi.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if enCombate() then M.TrasPelea(L["La fiesta de hoy"], "fiestaVer", Fi.Abrir) return false end
	if not v then
		v = K.Ventana({ nombre = "AlfaFiestaHoy", titulo = L["La fiesta de hoy"], subtitulo = L["Lo que solo hay en esta fiesta, a tu nivel"],
			icono = "ic-raros", ancho = 560, alto = 440, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "dormido", titulo = L["Hoy no hay fiesta"],
			texto = L["Cuando el calendario del juego diga que hay fiesta, aquí salen sus misiones a tu nivel y sus comerciantes."] }))
		ui.lista = p:Agregar(K.Rejilla(p, { min = 420, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	return true
end

N.Evento("QUEST_TURNED_IN", function() Fi.Olvidar() end)
N.Evento("PLAYER_LEVEL_UP", function() Fi.Olvidar() end)
N.Evento("CALENDAR_UPDATE_EVENT_LIST", function() Fi.Olvidar() end)
N.Escuchar("ALFA_DATOS_LISTOS", function() Fi.Olvidar() end)

if N.Confirmar then
	N.Confirmar("rutas", {
		{ id = "fiestaHoy", area = L["La fiesta de hoy"], titulo = L["La fiesta de hoy en «Cómo voy»"],
			texto = L["1. Un día de fiesta del juego (mira el calendario del juego), abre «Cómo voy».\n2. Mira «Para ti ahora».\nFunciona si: sale «La fiesta de hoy» con el nombre de la fiesta, sus misiones a tu nivel y sus comerciantes cerca, y «Guíame» pone la flecha con quien da la primera. Sin fiesta no sale nada."],
			abrir = function() if N.Abrir then N.Abrir("inicio") end end },
	})
end

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.FiestaHoy = function() return Fi.DeHoy() end
AlfaRuta.FiestaTarjeta = function() return Fi.Tarjeta() end
AlfaRuta.AbrirFiesta = function() return Fi.Abrir() end
-- Para Lya (Ahora.lua): -> nombre, misiones, comerciantes | nil
AlfaRuta.FiestaResumen = function(sinCargar)
	local D = AD()
	if sinCargar and D and D.Listo and not D.Listo() then return nil end
	local r = Fi.DeHoy()
	if not r then return nil end
	return r.nombre, #r.misiones, #r.comerciantes
end
