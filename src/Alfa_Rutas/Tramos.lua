-- Alfa - Rutas: los tramos cortos de una guía de nivel (1.9.3). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 27/12: «30-40» es demasiado largo. La guía ya sabe a qué nivel llega a cada zona (paso.nivelPlan, paso.seccion):
-- aquí se corta en tramos de 2 o 3 niveles, y cada uno dice sus misiones, su experiencia, su tiempo y su peligro. Es solo
-- una forma de verla: la guía, sus pasos, lo hecho y lo omitido no cambian (nada se guarda), y sigue siendo ella la que
-- escoge el paso de ahora.
--
--   M.Tramos.De(id) -> { tramo, ... } | nil      con sus pasos ya cargados (M.Tramos.Pedir los trae en el fondo)
--       tramo = { n, ini, fin (pasos), desde, hasta (niveles), zonas = { uiMapID, ... } (la que más tiempo lleva primero),
--                 seg, caza (segundos planeados), misiones, xp (al entregarlas, al nivel del plan; solo con Pedir), disputada, ajena }
--   M.Tramos.Pedir(id, fn(lista | nil))
--   M.Tramos.Ahora(a) -> { tramo, nombre, hechos, total, minutos (0: no se sabe) } | nil      el del paso de ahora (a: G.Actual())
--   M.Tramos.Empezar(id, n[, pestaña nueva]) -> bool      abre la guía ahí, sin omitir nada de lo de antes
--   M.Tramos.Puede(t) -> bool            ¿es de tu nivel?

local ADDON, M = ...
local L, N = M.L, M.N
local Tr = {}
M.Tramos = Tr

local ipairs, pairs, type, format, sort, max, floor = ipairs, pairs, type, string.format, table.sort, math.max, math.floor

Tr.CORTO, Tr.LARGO = 2, 3 -- niveles: se corta al cambiar de zona desde CORTO, y donde sea desde LARGO

local function G() return M.Guia end
local function P() return M.GuiaP end

local hechos = setmetatable({}, { __mode = "k" }) -- [pasos] = lista

local function datosDe(t, pasos, seg, faccion)
	local vistas, porZona, zonas, total, disp = {}, {}, {}, 0, 0
	t.seg, t.caza, t.misiones = 0, 0, 0
	for i = t.ini, t.fin do
		local paso, s = pasos[i], seg and seg[i] or 0
		t.seg = t.seg + s
		local o1 = paso.objetivos[1]
		if o1 and o1.tipo == "subir" then t.caza = t.caza + s end
		local z = paso.seccion
		if z then
			if not porZona[z] then porZona[z], zonas[#zonas + 1] = 0, z end
			porZona[z], total = porZona[z] + s + 1, total + s + 1
		end
		for _, o in ipairs(paso.objetivos) do
			local q = o.tipo == "entregar" and o.mision
			if q and not vistas[q] then
				vistas[q] = true
				t.misiones = t.misiones + 1
			end
		end
	end
	sort(zonas, function(a, b)
		if porZona[a] ~= porZona[b] then return porZona[a] > porZona[b] end
		return a < b
	end)
	for _, z in ipairs(zonas) do
		local b = M.ParaTi.Bando(z)
		if b == "disputada" then disp = disp + porZona[z] elseif M.ParaTi.Ajena(b, faccion) then t.ajena = true end
	end
	t.zonas, t.disputada = zonas, total > 0 and disp / total >= 0.2
end

-- La experiencia sale de los datos de cada misión: solo en el fondo (Tr.Pedir). La cabecera del recuadro no la usa, y
-- pintarla no debe cargar Alfa_Datos de un jalón. Sin los datos queda en nil, y la próxima vez se intenta de nuevo.
local function xpDe(t, pasos, ceder)
	local AD = rawget(_G, "AlfaDatos")
	if t.xp or not (AD and AD.Mision and AD.Listo and AD.Listo()) then return end
	local vistas, xp = {}, 0
	for i = t.ini, t.fin do
		local paso = pasos[i]
		for _, o in ipairs(paso.objetivos) do
			local q = o.tipo == "entregar" and o.mision
			if q and not vistas[q] then
				vistas[q] = true
				local m = AD.Mision(q)
				if m and m.xp then xp = xp + floor(m.xp * M.XP.Parte(paso.nivelPlan or t.desde, m.nivel) + 0.5) end
			end
		end
		ceder()
	end
	t.xp = xp
end

function Tr.De(id)
	local Ad = M.AlDia
	local f = G().Ficha(id)
	if not (f and f.desde and f.hasta and Ad and Ad.DeNivel(id) and P().guias[id]) then return nil end
	local pasos = P().Pasos(id)
	if not pasos then return nil end
	if hechos[pasos] ~= nil then return hechos[pasos] or nil end
	local lista, t = {}, nil
	for i, paso in ipairs(pasos) do
		local nv = paso.nivelPlan
		local corta = t and nv and (nv >= t.desde + Tr.LARGO or (nv >= t.desde + Tr.CORTO and (paso.seccion ~= pasos[i - 1].seccion or f.hasta - nv == Tr.CORTO)))
			and f.hasta - nv >= Tr.CORTO -- (el último no se queda en un nivel suelto; ni tan largo: su último corte es ahí)
		if not t or corta then
			if t then t.hasta = nv end
			t = { n = #lista + 1, ini = i, desde = t and nv or f.desde }
			lista[t.n] = t
		end
		t.fin = i
	end
	if t then t.hasta = f.hasta end
	-- (sin niveles en sus pasos, o tan corta que es un solo tramo: se ve entera, como siempre)
	if #lista < 2 then hechos[pasos] = false return nil end
	local seg, faccion = G().Segundos(id), M.Indice.Jugador().faction
	for _, x in ipairs(lista) do datosDe(x, pasos, seg, faccion) end
	hechos[pasos] = lista
	return lista
end

function Tr.Pedir(id, fn)
	M.Tareas.Lanzar("tramos", function(ceder)
		local AD = rawget(_G, "AlfaDatos")
		if AD and AD.Cargar and not (AD.Listo and AD.Listo()) then
			ceder(true)
			AD.Cargar()
		end
		ceder(true)
		if not P().Cargar(id) then return nil end -- (un paquete no se parte: en su propio cuadro)
		ceder(true)
		local pasos = P().Pasos(id)
		ceder(true)
		local lista = Tr.De(id)
		for _, t in ipairs(lista or {}) do
			ceder()
			xpDe(t, pasos, ceder)
		end
		return lista
	end, function(lista) fn(lista) end)
end

---------------------------------------------------------------------------
-- El de ahora (la cabecera del recuadro): una vez por evaluación de la guía
---------------------------------------------------------------------------
local ahora = {}
function Tr.Ahora(a)
	local Pm = P()
	local ev = Pm.ev
	if not (a and ev) then return nil end
	if ahora.pasos == a.pasos and ahora.gen == ev.gen then return ahora.r end
	ahora.pasos, ahora.gen, ahora.r = a.pasos, ev.gen, nil
	local i = Pm.Vivo()
	local lista = i and Tr.De(a.id)
	if ev.gen ~= ahora.gen then ahora.gen = ev.gen end
	local t
	for _, x in ipairs(lista or {}) do if i >= x.ini and i <= x.fin then t = x end end
	if not t then return nil end
	local Ad = M.AlDia
	local seg = G().Segundos(a.id)
	local sigue = Ad.Sigue(Pm.DeGuia(a.id))
	local total, van, falta = 0, 0, 0
	local despues = false -- (lo que sigue, ¿te falta? Un viaje cuenta si te lleva a algo que falta: como Hora.lua)
	for k = t.fin, t.ini, -1 do
		local e, paso = ev.estados[k], a.pasos[k]
		local viaje = Pm.SoloViaje(paso)
		local cuenta = e ~= "na" and e ~= "opcional" and not viaje
		if cuenta and e == "pendiente" and sigue and Ad.Atras(paso) then cuenta = false end
		if cuenta then
			total = total + 1
			if e == "hecho" or e == "omitido" then van = van + 1 end
		end
		local si = e == "vivo" or (cuenta and e == "pendiente")
		if viaje then si = si or despues and e ~= "omitido" else despues = si end
		if si then falta = falta + (seg and seg[k] or 0) end
	end
	local zona = M.Zona(a.pasos[i].seccion or t.zonas[1])
	ahora.r = { tramo = t, hechos = van, total = max(total, 1), de = #lista,
		nombre = format(zona and "%s \194\183 %d-%d" or "%s%d-%d", zona or "", t.desde, t.hasta),
		minutos = falta > 0 and max(1, floor(falta * M.Hora.Factor() / 60 + 0.5)) or 0 }
	return ahora.r
end

---------------------------------------------------------------------------
-- Empezar en uno
---------------------------------------------------------------------------
function Tr.Puede(t)
	local nivel = M.Indice.Jugador().level
	return t.desde <= nivel + 1 and t.hasta >= nivel
end

-- El primer paso del tramo que se puede hacer ya | nil
local function primero(t)
	local mano = P().ev.mano
	for _, menor in ipairs({ 5, 3, 2 }) do
		for i = t.ini, t.fin do if (mano[i] or 0) >= menor then return i end end
	end
	return nil
end

function Tr.Empezar(id, n, nueva)
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(G().Titulo(id) or L["Tu guía"], "tramo", function() Tr.Empezar(id, n, nueva) end)
		return false
	end
	-- (primero abrirla y luego pedir el paso: abrir una pestaña olvida el que iba)
	M.Biblioteca.Seguir(id, nueva)
	local a = G().Actual()
	local lista = a and a.id == id and Tr.De(id)
	local t = lista and lista[n]
	if not t then return false end
	P().Evaluar()
	local vivo = P().Vivo()
	if vivo and vivo >= t.ini and vivo <= t.fin then return true end -- (ya ibas ahí)
	local i = primero(t)
	if i then
		-- (en «Seguirla en su orden» nadie leería lo que pediste: escogiste dónde empezar, así que vuelve a seguirte)
		local g = P().DeGuia(id)
		if g then g.alDiaNo = nil end
		return M.AlDia.Pedir(i)
	end
	M.Aviso(L["Ese tramo no tiene nada para ti ahora"], L["Ya lo hiciste o pide más nivel. Sigues donde ibas."], { icono = "ic-info", tono = "info" })
	return false
end
