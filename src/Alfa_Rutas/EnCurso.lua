-- Alfa - Rutas: «Lo que sigues» (1.3.7), todo lo que tienes en curso
-- (toxic3000 / La Jauría). GPL-3.0.
--
-- El motor deja abiertas hasta AlfaGuia.MAX_PESTANAS guías a la vez (Motor.lua;
-- 1.5.0: el motor propio): las que abres tú, y también los planes, rutas,
-- circuitos y recogidas que arma Alfa (cada uno es una guía en su pestaña).
-- Se ven y se manejan en la sección Planes de la ventana de Alfa
-- (PaginaPlanes.lua): cuánto llevas de cada una, cuándo la tocaste, Seguir,
-- Fijar y Quitar (con Deshacer). Tu plan de metas (Mis planes) sale también,
-- aunque no ocupa pestaña.
--
-- Con todas ocupadas, abrir otra no se bloquea: el motor llama a
-- AlfaGuia.HacerLugar (EC.HacerLugar) y Alfa quita la que tocaste hace más
-- tiempo (a igual, la que da menos experiencia), nunca la que sigues ni las
-- fijadas, con un aviso «Quité "X" para hacer lugar» y su Deshacer. Solo si
-- todas están fijadas sale el cuadro «¿cuál quitas?» (EC.Elegir).
--
--   EC.Lista() -> { { tipo = "guia" | "plan", id, nombre, activa, fijada, paso, pasos, hechos, total, tocada }, ... }
--   EC.Cuantas() -> guías abiertas, máximo, ¿lleno?     EC.CuentaTexto() -> "10/12", tono | nil
--   EC.Abrir()  EC.Seguir(it)  EC.Quitar(it[, op])  EC.QuitarOtras(sinPreguntar)  EC.Deshacer()
--       (1.8.2: EC.Quitar no avisa; pregunta por qué ahí mismo, con «Deshacer»: Rechazos.lua)
--   EC.Fijada(id)  EC.Fijar(id, si)  EC.Candidata() -> la que se quitaría sola
--   EC.HacerLugar(nuevoId) -> true   EC.Elegir(nuevoId)   el cuadro de elegir
--   EC.AvisoLleno(texto)  ya no cabe otra (todas fijadas): el cuadro, o el aviso
--   EC.AccionLleno() -> { texto, alClic }  «Editar planes», para quien arma su aviso
--   EC.AbandonarMision(qid)  con confirmación (Grises.lua)
-- AlfaRuta.EnCurso(), AlfaRuta.AvisoLleno(texto), AlfaRuta.AccionLleno(),
-- AlfaRuta.CuentaPlanes(), AlfaRuta.TextoLleno().

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local EC = {}
M.EnCurso = EC

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local format, floor, max, min, concat = string.format, math.floor, math.max, math.min, table.concat

local PAGINA = "planes" -- la sección Planes (PaginaPlanes.lua)

local function G() return M.Guia end
local function ahora() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	N.Error(a)
	return nil
end

---------------------------------------------------------------------------
-- Cuándo tocaste cada cosa (por personaje): rutas.tocadas[id] = hora
-- Y las que fijaste (nunca se quitan solas): rutas.fijadas[id] = true
---------------------------------------------------------------------------
local MAX_TOCADAS = 40
local function tocadas()
	local d = M.Personaje()
	if type(d.tocadas) ~= "table" then d.tocadas = {} end
	return d.tocadas
end
local function tocar(id)
	if type(id) ~= "string" or id == "" then return end
	local t = tocadas()
	t[id] = ahora()
	-- Que no crezca sin fin: fuera las más viejas.
	local n, vieja, cual = 0, nil, nil
	for k, v in pairs(t) do
		n = n + 1
		if not vieja or (tonumber(v) or 0) < vieja then vieja, cual = tonumber(v) or 0, k end
	end
	if n > MAX_TOCADAS and cual then t[cual] = nil end
end
EC.Tocar = tocar

local function fijadas()
	local d = M.Personaje()
	if type(d.fijadas) ~= "table" then d.fijadas = {} end
	return d.fijadas
end
function EC.Fijada(id) return type(id) == "string" and fijadas()[id] == true end

local function guiaActiva()
	local g = G().Actual()
	return type(g) == "table" and g.id or nil
end

---------------------------------------------------------------------------
-- La lista
---------------------------------------------------------------------------
function EC.Maximo()
	return tonumber(G().MAX_PESTANAS) or 5
end

local function pestanas()
	local ok, tabs, activa = pcall(G().Pestanas)
	if not ok or type(tabs) ~= "table" then return {}, 0 end
	return tabs, tonumber(activa) or 0
end

local function fichaDe(id) return G().Ficha(id) end

local function nombreDe(t)
	local n = G().Titulo(t.id)
	if type(n) == "string" and n ~= "" then return n end
	return type(t.titulo) == "string" and t.titulo ~= "" and t.titulo or tostring(t.id or "?")
end

function EC.Cuantas()
	local n, maxi = 0, EC.Maximo()
	for _, t in ipairs((pestanas(false))) do if not G().SIN_CUPO[t.id] then n = n + 1 end end -- (1.7.1: la misión elegida está de paso)
	return n, maxi, n >= maxi
end

-- El número de la sección Planes: «10/12» cuando está casi llena (te faltan
-- dos o menos), con su tono. -> texto, tono | nil
function EC.CuentaTexto()
	local n, maxi, lleno = EC.Cuantas()
	if n < maxi - 2 or n == 0 then return nil end
	return format("%d/%d", n, maxi), lleno and "peligro" or "aviso"
end

function EC.Lista()
	local out = {}
	local suyo -- (1.7.1: el plan para llegar a una misión y su guía son un solo renglón: Previas.lua)
	local tabs, activa = pestanas(true)
	local toc, fij = tocadas(), fijadas()
	for i, t in ipairs(tabs) do
		if type(t) == "table" and t.id then
			local paso = (i == activa) and G().Indice() or nil
			out[#out + 1] = { tipo = "guia", indice = i, id = t.id, nombre = nombreDe(t), activa = i == activa,
				fijada = fij[t.id] == true,
				paso = tonumber(paso), pasos = (i == activa) and G().Total() or nil, hechos = tonumber(t.hechos), total = tonumber(t.total),
				tocada = tonumber(toc[t.id]) }
			local pl = M.Previas.DeLaGuia(t.id)
			if pl then
				local it = out[#out]
				suyo, it.plan, it.nombre = pl.id, pl.id, pl.nombre
				it.hechos, it.total = M.Planes.Avance(pl)
			end
		end
	end
	local Pl = M.Planes
	local pl = Pl and Pl.Activo and Pl.Activo()
	if pl and pl.id ~= suyo then
		local n, total = Pl.Avance(pl)
		out[#out + 1] = { tipo = "plan", id = pl.id, nombre = pl.nombre or L["Mi plan"], hechos = n, total = total,
			tocada = tonumber(toc["plan:" .. tostring(pl.id)]) }
	end
	return out
end

-- «Paso 12 de 40 · 30 % · la tocaste hace 5 min»
local function hace(t)
	if not t then return nil end
	local s = ahora() - t
	if s < 60 then return L["hace un momento"] end
	if s >= 86400 then
		local d = floor(s / 86400)
		return N.Plural(d, L["hace %d día"], L["hace %d días"])
	end
	return format(L["hace %s"], N.Duracion(s, true))
end
function EC.Linea(it, sinTocada)
	local partes = {}
	if it.tipo == "plan" or it.plan then
		partes[#partes + 1] = format(L["%d de %d metas"], it.hechos or 0, it.total or 0)
	-- 1.4.0 (83): primero lo hecho, como el rastreador y Hoy («12 de 22 pasos
	-- hechos»); con pasos hechos fuera de orden «Paso 2 de 22 · 55 %» confundía.
	elseif it.total and it.total > 0 then
		partes[#partes + 1] = format(L["%d de %d pasos hechos"], it.hechos or 0, it.total)
	elseif it.paso and it.pasos and it.pasos > 0 then
		partes[#partes + 1] = format(L["Paso %d de %d"], min(it.paso, it.pasos), it.pasos)
	elseif it.pasos and it.pasos > 0 then
		partes[#partes + 1] = M.Plural(it.pasos, L["%d paso"], L["%d pasos"])
	end
	if it.total and it.total > 0 then
		partes[#partes + 1] = format(L["%d %%"], floor(100 * (it.hechos or 0) / it.total + 0.5))
	end
	if not sinTocada then
		local h = hace(it.tocada)
		partes[#partes + 1] = h and format(L["la tocaste %s"], h) or L["todavía sin tocar"]
	end
	return concat(partes, "  \194\183  ")
end

---------------------------------------------------------------------------
-- Seguir, fijar, quitar y deshacer
---------------------------------------------------------------------------
local refrescar
local deshacer -- { guias = { { id, at } }, activa = id, plan = id } | { lugar = { id, at }, nueva = id, activa = id }

local function indiceDe(id)
	for i, t in ipairs((pestanas())) do
		if t.id == id then return i end
	end
	return nil
end

-- La pone como la guía que sigues (la flecha y el rastreador van con ella).
function EC.Seguir(it)
	if type(it) ~= "table" then return false end
	if it.tipo == "plan" then
		if AlfaPlanes and AlfaPlanes.Abrir then AlfaPlanes.Abrir(it.id) end
		return true
	end
	local i = indiceDe(it.id)
	if not i then return false end
	llamar(G().ElegirPestana, i)
	tocar(it.id)
	if N.PonerAjuste then N.PonerAjuste("ui.shown", true) end
	if refrescar then refrescar() end
	M.Avisar("SEGUIR", "encurso")
	return true
end

function EC.Fijar(id, si)
	if type(id) ~= "string" then return false end
	if si == nil then si = not EC.Fijada(id) end
	fijadas()[id] = si and true or nil
	if refrescar then refrescar() end
	return si
end

local function avisoDeshacer(titulo, texto, conPlanes)
	local acs = { { texto = L["Deshacer"], alClic = function() EC.Deshacer() end } }
	if conPlanes then acs[2] = { texto = L["Ver Planes"], alClic = function() EC.Abrir() end } end
	M.Aviso(titulo, texto, { icono = "ic-lista", pedido = true, lya = false, historial = false, acciones = acs })
end

-- Cierra la pestaña de la guía `id` (como la X: queda entre las cerradas,
-- para volver a abrirla en su lugar). -> true
local function cerrarGuia(id)
	local i = indiceDe(id)
	if not i then return false end
	llamar(G().CerrarPestana, i)
	return indiceDe(id) == nil
end

-- 1.8.2 (8): quitar ya no avisa (el aviso «Plan quitado» se iba solo, sin que nadie lo leyera). Se pregunta por qué,
-- con «Deshacer» ahí mismo, cada vez (1.9.1; antes, solo la primera de cada clase) (Rechazos.lua). op = { dueno = el marco del que cuelga la
-- pregunta, seg = a cuánto estaba } (sin dueño: la página de Planes, si se ve).
function EC.Quitar(it, op)
	if type(it) ~= "table" then return false end
	local Rz = M.Rechazos
	local seg = Rz and Rz.SegDe and Rz.SegDe(it, op) -- (antes de soltar la flecha)
	local familia, clave
	if Rz and Rz.Familia then familia, clave = Rz.Familia(it) end
	-- 1.9.1: ¿ya estaba terminado? (antes de cerrarlo: después ya no se sabe). Entonces no es un «no lo quiero».
	local hecha = familia == "mision" and tonumber(clave) and N.Cliente and N.Cliente.MisionHecha and N.Cliente.MisionHecha(tonumber(clave)) and true or false
	if not hecha and it.tipo == "plan" then hecha = M.Planes and M.Planes.Terminado(M.Planes.De(it.id)) or false
	elseif not hecha then hecha = it.activa and M.GuiaTerminada and M.GuiaTerminada() and true or false end
	if it.tipo == "plan" then
		local Pl = M.Planes
		if not (Pl and Pl.Dejar) then return false end
		-- (1.7.1: el de llegar a una misión se va con su guía)
		local g = guiaActiva()
		local suya = M.Previas.DeLaGuia(g)
		local at = suya and suya.id == it.id and indiceDe(g)
		Pl.Dejar()
		deshacer = { plan = it.id }
		if at and cerrarGuia(g) then deshacer.guias, deshacer.activa = { { id = g, at = at } }, g end
	else
		local activa = guiaActiva()
		local at = indiceDe(it.id)
		local suyo = M.Previas.DeLaGuia(it.id)
		if not cerrarGuia(it.id) then return false end
		deshacer = { guias = { { id = it.id, at = at } }, activa = activa ~= it.id and activa or it.id }
		if suyo then
			deshacer.plan = suyo.id
			M.Planes.Dejar()
		end
	end
	-- (1.9.1: quitaste la guía a la que «desbloquear» iba a volver)
	local pj = M.Personaje()
	if it.id ~= nil and pj.vuelta == it.id then deshacer.vuelta, pj.vuelta = it.id, nil end
	if refrescar then refrescar() end
	M.Avisar("SEGUIR", "encurso")
	if Rz and Rz.AlQuitar then
		N.Intentar("rutas.rechazos", Rz.AlQuitar, it, { dueno = type(op) == "table" and op.dueno or nil, seg = seg, familia = familia, clave = clave, hecha = hecha, pausa = type(op) == "table" and op.pausa or nil, deshacer = EC.Deshacer })
	end
	return true
end

-- Todas las guías menos la que sigues ahora y las fijadas (tu plan se
-- queda). -> cuántas
function EC.QuitarOtras(sinPreguntar)
	local activa = guiaActiva()
	local otras = {}
	for _, it in ipairs(EC.Lista()) do
		if it.tipo == "guia" and not it.activa and not it.fijada then otras[#otras + 1] = it end
	end
	if #otras == 0 then return 0 end
	local function hacer()
		local hechas = {}
		-- 1.7.9 (9): el lugar de cada una ANTES de cerrar ninguna (al cerrar la primera, las demás se recorren y
		-- con 3 o más quedaban todas anotadas en el mismo lugar: «Deshacer» las regresaba revueltas).
		local lugares = {}
		for _, it in ipairs(otras) do lugares[it.id] = indiceDe(it.id) end
		for _, it in ipairs(otras) do
			if cerrarGuia(it.id) then hechas[#hechas + 1] = { id = it.id, at = lugares[it.id] } end
		end
		if #hechas > 0 then
			deshacer = { guias = hechas, activa = activa }
			local pj = M.Personaje()
			for _, h in ipairs(hechas) do if pj.vuelta == h.id then deshacer.vuelta, pj.vuelta = h.id, nil end end -- (1.9.1)
			-- 1.9.1 (31): «Deshacer» cuelga de la página, donde diste el clic; el aviso, solo si ya no la ves
			local Rz = M.Rechazos
			if not (Rz and Rz.MenuDeshacer and Rz.MenuDeshacer(N.Plural(#hechas, L["Quitaste %d plan"], L["Quitaste %d planes"]), EC.Deshacer)) then
				avisoDeshacer(L["Planes quitados"], N.Plural(#hechas, L["Quitaste %d plan; sigues con el de ahora."], L["Quitaste %d planes; sigues con el de ahora."]))
			end
		end
		if refrescar then refrescar() end
		M.Avisar("SEGUIR", "encurso")
		return #hechas
	end
	if sinPreguntar then return hacer() end
	local nombres = {}
	for i, it in ipairs(otras) do
		if i > 8 then nombres[#nombres + 1] = format(L["y %d más"], #otras - 8) break end
		nombres[#nombres + 1] = "- " .. it.nombre
	end
	K.Dialogo({
		titulo = N.Plural(#otras, L["¿Quitar %d plan?"], L["¿Quitar %d planes?"]),
		texto = concat(nombres, "\n") .. "\n\n" .. L["Sigues con el de ahora y con los que fijaste. Puedes deshacerlo enseguida."],
		aceptar = L["Quitar"], peligro = true, alAceptar = hacer, pedido = true,
	})
	return #otras
end

function EC.PuedeDeshacer() return deshacer ~= nil end

-- Vuelve lo último que quitaste, en su lugar. -> true
function EC.Deshacer()
	local d = deshacer
	if not d then return false end
	deshacer = nil
	if d.vuelta then M.Personaje().vuelta = d.vuelta end
	local hizo = false
	if d.plan then
		local Pl = M.Planes
		if Pl and Pl.Seguir then hizo = Pl.Seguir(d.plan, d.guias ~= nil) and true or false end
	end
	local Gu = G()
	-- La que se quitó para hacer lugar: se va la nueva y vuelve ella.
	if d.lugar then
		if d.nueva and indiceDe(d.nueva) then cerrarGuia(d.nueva) end
		if not indiceDe(d.lugar.id) and llamar(Gu.ReabrirCerrada, d.lugar.id) then hizo = true end
		local i = d.activa and indiceDe(d.activa)
		if i then llamar(Gu.ElegirPestana, i) end
	end
	if d.guias then
		-- En el orden en que estaban (de izquierda a derecha), cada una a su lugar.
		-- 1.7.9 (9): de menor a mayor y con su lugar de antes (el que anotó el motor al cerrarla es el de ese
		-- momento, ya recorrido por las que se cerraron antes).
		table.sort(d.guias, function(a, b) return (a.at or 99) < (b.at or 99) end)
		for _, g in ipairs(d.guias) do
			if not indiceDe(g.id) and llamar(Gu.ReabrirCerrada, g.id, g.at) then hizo = true end
		end
		-- Reabrir activa la guía: se vuelve a la que seguías.
		local i = d.activa and indiceDe(d.activa)
		if i then llamar(Gu.ElegirPestana, i) end
	end
	if refrescar then refrescar() end
	M.Avisar("SEGUIR", "encurso")
	return hizo
end

---------------------------------------------------------------------------
-- Hacer lugar: con las 12 ocupadas, la que se va sola
---------------------------------------------------------------------------
-- Cuánta experiencia da todavía una guía (para desempatar): una de subir de
-- nivel, sus pasos que faltan; las demás (profesiones, un objeto, una
-- mazmorra...) casi nada.
local function experienciaDe(it)
	if type(it.id) == "string" and it.id:find("^lookup/") then return 0 end
	local g = fichaDe(it.id)
	local cat = g and g.categoria
	if cat ~= nil and cat ~= "" and cat ~= "nivel" then return 0 end
	if it.pasos and it.paso then return max(0, it.pasos - it.paso) + 1 end
	if it.total then return max(0, it.total - (it.hechos or 0)) + 1 end
	return 1
end

-- La que se quitaría sola: la que tocaste hace más tiempo (nunca tocada:
-- la más vieja) y, a igual, la que da menos experiencia; nunca la que sigues
-- ni una fijada. -> it | nil (todas fijadas)
function EC.Candidata()
	local mejor
	for _, it in ipairs(EC.Lista()) do
		if it.tipo == "guia" and not it.activa and not it.fijada then
			it.xp = experienciaDe(it)
			local t = it.tocada or 0
			if not mejor or t < (mejor.tocada or 0) or (t == (mejor.tocada or 0) and it.xp < mejor.xp) then mejor = it end
		end
	end
	return mejor
end

local pendiente -- la guía que no cupo (todas fijadas): la abre EC.Elegir

function EC.HacerLugar(nuevoId)
	local n, maxi = EC.Cuantas()
	if n < maxi then return true end
	local it = EC.Candidata()
	if not it then
		pendiente = type(nuevoId) == "string" and nuevoId or nil
		return false
	end
	local activa = guiaActiva()
	local at = indiceDe(it.id)
	if not cerrarGuia(it.id) then return false end
	deshacer = { lugar = { id = it.id, at = at }, nueva = nuevoId, activa = activa }
	avisoDeshacer(format(L["Quité «%s» para hacer lugar"], it.nombre),
		format(L["Ya seguías %d planes: guardé el que tocaste hace más tiempo (su avance se queda). Los que fijas en Planes nunca se quitan solos."], maxi), true)
	if refrescar then refrescar() end
	return true
end
EC.Pendiente = function() return pendiente end

---------------------------------------------------------------------------
-- El cuadro de elegir (todas fijadas): «¿cuál quitas para seguir esta?»
---------------------------------------------------------------------------
local elegir, elegirUi = nil, {}

-- Tras abrir la guía nueva: la flecha y el rastreador con ella, y las
-- ventanas de Alfa se cierran (la Enciclopedia, si su ajuste lo pide).
local function empezarNueva()
	local Enc = rawget(_G, "AlfaEnciclopediaVentana")
	local deEnc = Enc and Enc.IsShown and Enc:IsShown()
	if deEnc and N.Ajuste and N.Ajuste("enciclopedia.cerrarAlGuiar") == false then
		if N.PonerAjuste then N.PonerAjuste("ui.shown", true) end
		return
	end
	M.Empezar()
end

local function elegida(it, nuevoId)
	local activa = guiaActiva()
	local at = indiceDe(it.id)
	fijadas()[it.id] = nil
	if not cerrarGuia(it.id) then return false end
	if elegir then elegir:Cerrar() end
	pendiente = nil
	local i = llamar(G().AbrirPestana, nuevoId, true)
	deshacer = { lugar = { id = it.id, at = at }, nueva = i and nuevoId or nil, activa = activa }
	avisoDeshacer(format(L["Quité «%s» para hacer lugar"], it.nombre), i and L["La nueva ya arrancó: sigue la flecha."] or nil, true)
	if i then
		tocar(nuevoId)
		empezarNueva()
	end
	if refrescar then refrescar() end
	M.Avisar("SEGUIR", "encurso")
	return i ~= nil
end

local function filaElegir(p)
	local f = CreateFrame("Frame", nil, p)
	f.caja = K.Caja(f, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	f.Titulo = K.Texto(f, "cuerpo", "texto")
	f.Texto = K.Texto(f, "pequeno", "textoTenue")
	f.Boton = K.Boton(f, L["Quitar esta"], nil, { tipo = "secundario", tam = "chico" })
	function f:Acomodar(ancho)
		local pad = K.ESP.m
		local bw = self.Boton:AnchoNatural()
		self.Boton:ClearAllPoints()
		self.Boton:SetPoint("RIGHT", self, "RIGHT", -pad, 0)
		local tw = max(60, ancho - 3 * pad - bw)
		self.Titulo:ClearAllPoints()
		self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -pad)
		self.Titulo:SetWordWrap(true)
		local h1 = K.Parrafo(self.Titulo, tw, 2)
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("TOPLEFT", self.Titulo, "BOTTOMLEFT", 0, -2)
		local h2 = K.Parrafo(self.Texto, tw, 2)
		local h = max(pad * 2 + h1 + 2 + h2, K.num(self.Boton:GetHeight(), 26) + 2 * pad)
		self:SetHeight(h)
		return h
	end
	return f
end

local function llenarElegir(nuevoId)
	local lista = {}
	for _, it in ipairs(EC.Lista()) do if it.tipo == "guia" then lista[#lista + 1] = it end end
	K.Escribir(elegirUi.intro.Texto, L["Todas están fijadas. Elige cuál quitas y la nueva arranca enseguida; puedes deshacerlo en el aviso."])
	for i, it in ipairs(lista) do
		local f = elegirUi.filas[i]
		if not f then
			f = elegirUi.pila:Agregar(filaElegir(elegirUi.pila))
			elegirUi.filas[i] = f
		end
		local extra = {}
		if it.activa then extra[#extra + 1] = L["La sigues ahora"] end
		if it.fijada then extra[#extra + 1] = L["Fijada"] end
		K.Escribir(f.Titulo, it.nombre)
		extra[#extra + 1] = EC.Linea(it)
		K.Escribir(f.Texto, concat(extra, "  \194\183  "))
		f.Boton.alClic = function() elegida(it, nuevoId) end
		f:Show()
	end
	for i = #lista + 1, #elegirUi.filas do elegirUi.filas[i]:Hide() end
	local ancho = elegir:AnchoCuerpo()
	local h = elegirUi.pila:Acomodar(ancho)
	elegirUi.pila:ClearAllPoints()
	elegirUi.pila:SetPoint("TOPLEFT", elegir.Cuerpo, "TOPLEFT", elegir.margen, -elegir.margen)
	elegir:SetAltoContenido(h + 2 * elegir.margen)
end

function EC.Elegir(nuevoId)
	nuevoId = nuevoId or pendiente
	if not (K and type(nuevoId) == "string") then return nil end
	pendiente = nuevoId
	if not elegir then
		elegir = K.Ventana({ nombre = "AlfaRutasElegir", titulo = L["¿Cuál quitas?"], icono = "ic-lista", ancho = 480, alto = 520, desplazar = true })
		local p = K.Pila(elegir.Cuerpo, { espacio = K.ESP.s })
		elegirUi.pila, elegirUi.filas = p, {}
		elegirUi.intro = p:Agregar((function()
			local f = CreateFrame("Frame", nil, p)
			f.Texto = K.Texto(f, "nota", "textoSuave")
			f.Texto:SetPoint("TOPLEFT")
			function f:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho) self:SetHeight(h) return h end
			return f
		end)())
		local editar = K.Boton(elegir, L["Editar planes"], function() elegir:Cerrar() EC.Abrir() end, { tipo = "secundario" })
		local cancelar = K.Boton(elegir, L["Cancelar"], function() pendiente = nil elegir:Cerrar() end, { tipo = "fantasma" })
		elegir:SetPie({ cancelar }, { editar })
		elegir.alAcomodar = function() if elegir:IsShown() and pendiente then pcall(llenarElegir, pendiente) end end
	end
	local nombre = G().Titulo(nuevoId) or nuevoId
	elegir:SetTitulo(format(L["Ya sigues %d planes"], EC.Maximo()), format(L["¿Cuál quitas para seguir «%s»?"], nombre), "ic-lista")
	elegir:Abrir()
	local ok, err = pcall(llenarElegir, nuevoId)
	if not ok then N.Error(err) end
	return elegir
end

---------------------------------------------------------------------------
-- El aviso de «ya no cabe otra guía» (todas fijadas, o algo automático)
---------------------------------------------------------------------------
function EC.AccionLleno()
	return { texto = L["Editar planes"], alClic = function() EC.Abrir() end }
end

function EC.TextoLleno()
	return format(L["Ya sigues %d planes y todos están fijados. Suelta uno en Planes y vuelve a intentar."], EC.Maximo())
end

function EC.AvisoLleno(texto)
	-- La que no cupo se elige ahí mismo: ¿cuál quitas?
	if pendiente and EC.Elegir(pendiente) then return true end
	return M.Aviso(format(L["Ya sigues %d planes"], EC.Maximo()), texto or EC.TextoLleno(),
		{ icono = "ic-aviso", tono = "aviso", pedido = true, importante = true, lya = false,
			acciones = { EC.AccionLleno() } })
end

---------------------------------------------------------------------------
-- Abandonar una misión (con confirmación; el juego no la restringe)
---------------------------------------------------------------------------
function EC.AbandonarMision(qid)
	if InCombatLockdown and InCombatLockdown() then
		-- 1.4.8 (U26): al terminar la pelea, la misma pregunta (nada se abandona sin tu «Sí»).
		M.TrasPelea(L["Abandonar misión"], "abandonar", function() EC.AbandonarMision(qid) end, "pregunto")
		return false
	end
	local Gr = M.Grises
	if not (Gr and Gr.Abandonar) then return false end
	return Gr.Abandonar(qid)
end

---------------------------------------------------------------------------
-- La sección Planes (PaginaPlanes.lua la llena)
---------------------------------------------------------------------------
function EC.Abrir()
	if N.Abrir then N.Abrir(PAGINA) end
	return true
end

refrescar = function()
	if EC.alCambiar then pcall(EC.alCambiar) end
	if elegir and elegir:IsShown() and pendiente then pcall(llenarElegir, pendiente) end
end
EC.Refrescar = function() refrescar() end

---------------------------------------------------------------------------
-- Lo que cambia
---------------------------------------------------------------------------
if N.Escuchar then
	N.Escuchar("ALFA_GUIA", function(id)
		tocar(type(id) == "string" and id or guiaActiva())
		refrescar()
	end)
	N.Escuchar("ALFA_GUIA_PASO", function() tocar(guiaActiva()) end)
	N.Escuchar("ALFA_GUIA_PESTANAS", function() refrescar() end)
end
M.Escuchar("PLAN_AVANCE", function()
	local Pl = M.Planes
	local pl = Pl and Pl.Activo and Pl.Activo()
	if pl then tocar("plan:" .. tostring(pl.id)) end
	refrescar()
end)

-- El motor pregunta aquí al abrir una guía con todas las pestañas ocupadas
-- (AlfaGuia.AbrirPestana llama G.HacerLugar(id) si existe y vuelve a intentar).
G().HacerLugar = function(id) return EC.HacerLugar(id) end

-- 1.6.0 (la junta: menos cosas a la vez): el tope bajó de 12 a 5. Quien traía
-- más guarda las de sobra: se cierran como con la X (su avance se queda y
-- vuelven desde «Elegir otra guía»), primero las que tocaste hace más tiempo;
-- nunca la que sigues ni las fijadas. Una vez por entrada, fuera de la pelea.
-- -> cuántas guardó
function EC.Recortar()
	local n, maxi = EC.Cuantas()
	if n <= maxi then return 0 end
	local hechas = {}
	while n > maxi do
		local it = EC.Candidata()
		if not (it and cerrarGuia(it.id)) then break end
		hechas[#hechas + 1] = it.nombre
		n = EC.Cuantas()
	end
	if #hechas > 0 then
		M.Aviso(L["Ahora sigues hasta 5 planes"],
			N.Plural(#hechas, L["Guardé %d que no tocabas; su avance se queda y lo vuelves a abrir cuando quieras."],
				L["Guardé %d que no tocabas; su avance se queda y los vuelves a abrir cuando quieras."]),
			{ icono = "ic-lista", lya = false, acciones = { { texto = L["Ver Planes"], alClic = function() EC.Abrir() end } } })
		if refrescar then refrescar() end
		M.Avisar("SEGUIR", "encurso")
	end
	return #hechas
end
-- 1.7.9 (34): las guías de nivel terminadas o ya muy pasadas de tu nivel (EC.PASADA niveles arriba de su tope) se
-- guardan solas, en silencio, al entrar y al subir de nivel: se cierran como con la X (quedan en «Cerradas» con su
-- avance y vuelven con un clic). Nunca la que sigues, una fijada, una de oficio ni lo que no es guía de nivel. Una que
-- ya se guardó sola y vuelves a abrir tú, se respeta (rutas.guardadasSolas).
-- -> cuántas guardó
EC.PASADA = 2
local function guardadasSolas()
	local d = M.Personaje()
	if type(d.guardadasSolas) ~= "table" then d.guardadasSolas = {} end
	return d.guardadasSolas
end
function EC.Pasada(id)
	local f = type(id) == "string" and fichaDe(id)
	-- (solo las guías de nivel de Alfa: tus rutas, la misión elegida y las de un plan son «mis-rutas/…»)
	if not (f and f.categoria == "nivel" and not id:find("^mis%-rutas/")) then return false end
	if G().Terminada(id) then return true, "terminada" end
	local hasta = tonumber(f.hasta)
	local nv = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if hasta and nv and nv > hasta + EC.PASADA then return true, "pasada" end
	return false
end
function EC.GuardarPasadas()
	local activa, fij, ya = guiaActiva(), fijadas(), guardadasSolas()
	local cuales = {}
	for _, t in ipairs((pestanas())) do
		local id = t.id
		if id and id ~= activa and not fij[id] and not ya[id] and not G().SIN_CUPO[id] and EC.Pasada(id) then
			cuales[#cuales + 1] = id
		end
	end
	local n = 0
	for _, id in ipairs(cuales) do
		if cerrarGuia(id) then
			ya[id] = true
			n = n + 1
		end
	end
	if n > 0 then
		if refrescar then refrescar() end
		M.Avisar("SEGUIR", "encurso")
	end
	return n
end
local function guardarLuego()
	if N.FueraDeCombate then N.FueraDeCombate("rutas.guardarPasadas", function() N.Intentar("rutas.guardarPasadas", EC.GuardarPasadas) end)
	else N.Intentar("rutas.guardarPasadas", EC.GuardarPasadas) end
end
if N.Evento then
	N.Evento("PLAYER_LEVEL_UP", function() if N.Despues then N.Despues(2, guardarLuego) end end)
end

if N.Evento then
	N.Evento("PLAYER_LOGIN", function()
		local function hacer() pcall(EC.Recortar) guardarLuego() end
		if N.Despues then N.Despues(3, function()
			if N.FueraDeCombate then N.FueraDeCombate("rutas.recortar", hacer) else hacer() end
		end) else hacer() end
	end)
end

-- AlfaRuta (Contrato.lua lo completa).
local R = AlfaRuta or {}
AlfaRuta = R
R.EnCurso = function() return EC.Abrir() end
R.AvisoLleno = function(texto) return EC.AvisoLleno(texto) end
R.AccionLleno = function() return EC.AccionLleno() end
R.TextoLleno = function() return EC.TextoLleno() end
R.ListaEnCurso = function() return EC.Lista() end
R.CuentaPlanes = function() return EC.CuentaTexto() end
-- 1.3.8: «Planes» en el Escritorio de Alfa: la línea de cada una y seguirla.
R.LineaEnCurso = function(it) return EC.Linea(it) end
R.SeguirEnCurso = function(it) return EC.Seguir(it) end
-- ¿Cabe otra? (hay lugar, o una que se puede quitar sola)
R.PuedeAbrir = function()
	local n, maxi = EC.Cuantas()
	return n < maxi or EC.Candidata() ~= nil
end
