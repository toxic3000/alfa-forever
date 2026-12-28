-- Alfa - Rutas: la biblioteca de guías (toxic3000 / La Jauría). GPL-3.0.
--
-- Reemplaza el selector de guías del motor (SHOW_PICKER, docs/KIT.md). Una
-- ventana del Kit: arriba, en grande, la guía que Alfa recomienda para tu
-- nivel y tu zona (AlfaGuia.Sugerencias); debajo, las demás en tarjetas, con un
-- buscador y las categorías en segmentos (Para ti, Subir de nivel,
-- Profesiones, Clase, Reputación, Coleccionables, Mis rutas, Todas). Solo
-- salen las guías que son para tu personaje (facción, raza y clase).
-- Un clic en una tarjeta la abre: en la pestaña de ahora o en una nueva
-- (pedido.pestanaNueva, el + del rastreador).
-- 1.5.0: las guías son las del motor propio (AlfaGuia: Lista, Sugerencias,
-- ParaTi, Titulo); cada una se lee de su ficha (M.Guias.Info), sin armar pasos.

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local B = {}
M.Biblioteca = B

local type, ipairs, pairs, tostring, tonumber = type, ipairs, pairs, tostring, tonumber
local floor, max, min, format, lower = math.floor, math.max, math.min, string.format, string.lower

local PAGINA = 24 -- tarjetas por tanda ("Ver más")

local v -- la ventana
local ui = {}
local est = { cat = "parati", buscar = "", nueva = false, cuantas = PAGINA }

local function AG() return M.Guia end

local CATS = {
	{ valor = "parati", texto = L["Para ti"] },
	-- 1.3.7: las que abriste hace poco y tus favoritas (95).
	{ valor = "recientes", texto = L["Recientes"] },
	{ valor = "favoritas", texto = L["Favoritas"] },
	{ valor = "Leveling", texto = L["Subir de nivel"] },
	{ valor = "Professions", texto = L["Profesiones"] },
	{ valor = "Class", texto = L["Clase"] },
	{ valor = "Reputation", texto = L["Reputación"] },
	{ valor = "Collectibles", texto = L["Coleccionables"] },
	{ valor = "mias", texto = L["Mis rutas"] },
	{ valor = "todas", texto = L["Todas"] },
}

local ICONO = { Leveling = "ic-nivel", Professions = "ic-oficios", Class = "ic-talentos", Reputation = "ic-manada",
	Collectibles = "ic-bolsas", Exploration = "ic-mapa", Miscellaneous = "ic-guia" }
local TONO = { Leveling = "exito", Professions = "aviso", Class = "clase", Reputation = "acento", Collectibles = "raro", Exploration = "acento" }

local function jugador()
	local C = N.Cliente
	return C and C.Jugador and C.Jugador() or {}
end

local function categoria(g)
	if g.mia then return "mias" end
	local c = g.category
	if type(c) ~= "string" or c == "" then return "Leveling" end
	return c
end

local OTRAS = { Dungeons = "Mazmorras", Exploration = "Exploración", Miscellaneous = "Varias" }
local function nombreCat(c)
	for _, x in ipairs(CATS) do if x.valor == c then return x.texto end end
	return OTRAS[c] and L[OTRAS[c]] or L["Guías"]
end

local function lugarDe(g) return g and g.zoneName or nil end

-- ¿Está abierta en una pestaña? -> índice
local function pestana(id)
	local Gu = AG()
	local tabs = Gu and Gu.Pestanas and (Gu.Pestanas()) or {}
	for i, t in ipairs(tabs) do if t.id == id then return i end end
	return nil
end

---------------------------------------------------------------------------
-- 1.3.7: recientes y favoritas, por personaje (M.Personaje().biblioteca)
---------------------------------------------------------------------------

local RECIENTES = 8

local function mias()
	local d = M.Personaje()
	if type(d.biblioteca) ~= "table" then d.biblioteca = {} end
	local b = d.biblioteca
	if type(b.recientes) ~= "table" then b.recientes = {} end
	if type(b.fav) ~= "table" then b.fav = {} end
	return b
end

function B.Reciente(id)
	if type(id) ~= "string" then return end
	local r = mias().recientes
	for i = #r, 1, -1 do if r[i] == id then table.remove(r, i) end end
	table.insert(r, 1, id)
	while #r > RECIENTES do table.remove(r) end
end

function B.EsFavorita(id) return id ~= nil and mias().fav[id] == true end
function B.Favorita(id, si)
	if type(id) ~= "string" then return end
	if si == nil then si = not B.EsFavorita(id) end
	mias().fav[id] = si and true or nil
	if B.Visible and B.Visible() then B.Pintar() end
end

-- Abre una guía: la pestaña donde ya está, una nueva o la de ahora.
function B.Seguir(id, nueva, armada)
	local Gu = AG()
	if not (Gu and id) then return end
	-- 1.3.9 (oficios): una guía de oficio de Alfa se arma antes de abrirla.
	-- 1.7.2: en el fondo (la primera vez eran 50-120 ms en el clic); armada, se abre como las demás.
	local Of = M.OficiosGuia
	local linea = Of and Of.LineaDe and Of.LineaDe(id)
	if linea and not armada then
		if InCombatLockdown and InCombatLockdown() then return B.Seguir(id, nueva, true) end
		Of.EnFondo(linea, function(r)
			if r then Of.Poner(r) end
			M.Tareas.Luego(function() B.Seguir(id, nueva, true) end)
		end)
		return
	end
	B.Reciente(id)
	local i = pestana(id)
	if i then
		Gu.ElegirPestana(i)
	else
		local k, motivo = Gu.Abrir(id)
		if not k and motivo == "pestanas" then
			if nueva then
				M.EnCurso.AvisoLleno() -- 1.3.7: con «Ver lo que sigues»
				return
			end
			-- sin pestaña nueva: la guía toma el lugar de la de ahora
			local _, activa = Gu.Pestanas()
			if activa then Gu.CerrarPestana(activa, true) end
			k = Gu.Abrir(id)
		end
		if not k then return end
	end
	if v then v:Cerrar() end
	M.Empezar()
end

---------------------------------------------------------------------------
-- Qué se muestra
---------------------------------------------------------------------------

local function plegar(s) return M.Plegar(s or "") end

-- 1.3.7: las misiones de una guía y quién las da y las recibe, en un texto
-- para buscar (94). Sale de la ficha de la guía (qref, sin armar sus pasos)
-- y de la base de misiones (sin cargarla: si no está, no hay). Se arma una
-- vez por guía, la primera vez que se busca con 3 letras o más.
-- 1.5.0: las misiones salen de AlfaGuia.Misiones(id) (las de una guía con
-- sus pasos ya cargados) y los nombres del juego (misión) y de lo aprendido
-- (PNJ, AlfaDatos.Nombre); sin eso, no hay.
local textoMisiones = {}
local function idsDe(id)
	local Gu = AG()
	if not (Gu and type(Gu.Misiones) == "function") then return nil end
	local ok, l = pcall(Gu.Misiones, id)
	return ok and type(l) == "table" and l or nil
end
local function misionesDe(g)
	local t = textoMisiones[g.id]
	if t ~= nil then return t or nil end
	local ids = idsDe(g.id)
	if not ids then return nil end
	local AD = rawget(_G, "AlfaDatos")
	local partes, vistos = {}, {}
	local function poner(s)
		if type(s) == "string" and s ~= "" and not vistos[s] then
			vistos[s] = true
			partes[#partes + 1] = plegar(s)
		end
	end
	for _, q in ipairs(ids) do
		poner(M.TituloMision and M.TituloMision(q) or nil)
		local m = AD and AD.Listo and AD.Listo() and AD.Mision(q)
		if m then
			for _, lista in ipairs({ m.inicio or {}, m.fin or {} }) do
				for _, ref in ipairs(lista) do
					if ref > 0 and AD.Nombre then poner(AD.Nombre("pnj", ref)) end
				end
			end
		end
	end
	t = table.concat(partes, "\n")
	textoMisiones[g.id] = t
	return t
end

local function coincide(g, q)
	if q == "" then return true end
	if plegar(g.title):find(q, 1, true) then return true end
	if g.zoneName and plegar(g.zoneName):find(q, 1, true) then return true end
	for _, k in ipairs(g.keywords or {}) do if plegar(k):find(q, 1, true) then return true end end
	-- 1.3.7: por el nombre de una misión o de un PNJ (94).
	if #q >= 3 and not (InCombatLockdown and InCombatLockdown()) then
		local t = misionesDe(g)
		if t and t:find(q, 1, true) then return true end
	end
	return false
end

-- -> recomendada (header | nil), lista
local function datos()
	local Gu = AG()
	if not (Gu and Gu.Lista) then return nil, {} end
	local p = jugador()
	local nivel = p.level or 1
	local sugeridas = {}
	for _, f in ipairs(Gu.Sugerencias and Gu.Sugerencias(10) or {}) do sugeridas[#sugeridas + 1] = f.id end
	local primera = sugeridas[1] and M.Guias.Info(sugeridas[1])
	local rango = {}
	for i, id in ipairs(sugeridas) do rango[id] = i end
	local q = plegar(est.buscar)
	local out = {}
	-- 1.3.7: «Guías con esta misión»: solo las que la tocan (75).
	local conMision
	if est.mision then
		conMision = {}
		for _, f in ipairs(Gu.Lista()) do
			for _, qq in ipairs(idsDe(f.id) or {}) do
				if qq == est.mision then conMision[f.id] = true break end
			end
		end
	end
	local b = mias()
	local reciente = {}
	for i, id in ipairs(b.recientes) do reciente[id] = i end
	for _, f in ipairs(Gu.Lista()) do
		local g = M.Guias.Info(f.id)
		local mia = g and g.mia
		local para = g ~= nil and (mia or not Gu.ParaTi or Gu.ParaTi(f.id))
		if para and (not conMision or conMision[g.id]) and coincide(g, q) then
			local c = categoria(g)
			local entra
			if conMision or est.cat == "todas" then
				entra = true
			elseif est.cat == "recientes" then
				entra = reciente[g.id] ~= nil
			elseif est.cat == "favoritas" then
				entra = b.fav[g.id] == true
			elseif est.cat == "parati" then
				-- Para ti: tus rutas, las sugeridas y las de subir de nivel o de
				-- tu clase que van con tu nivel (no las de todo el juego).
				local lo, hi = g.minLevel or 1, g.maxLevel or g.minLevel or 60
				entra = mia or rango[g.id] ~= nil
					or ((c == "Leveling" or c == "Class") and nivel >= lo - 1 and nivel <= hi and (hi - lo) < 40)
			else
				entra = c == est.cat
			end
			local sinReco = conMision or est.cat == "recientes" or est.cat == "favoritas"
			if entra and (sinReco or not (primera and g.id == primera.id and q == "")) then out[#out + 1] = g end
		end
	end
	table.sort(out, function(a, b)
		if est.cat == "recientes" and not conMision then return (reciente[a.id] or 99) < (reciente[b.id] or 99) end
		local ra, rb = rango[a.id] or 999, rango[b.id] or 999
		if ra ~= rb then return ra < rb end
		local la, lb = a.minLevel or 0, b.minLevel or 0
		if la ~= lb then return la < lb end
		return tostring(a.title) < tostring(b.title)
	end)
	local sinReco = conMision or est.cat == "recientes" or est.cat == "favoritas"
	return (q == "" and not sinReco) and primera or nil, out
end

-- 1.3.7: cómo vas con una guía (92): «Terminada», «Paso 12 de 80»,
-- «Empezada» o nada (nueva). -> texto, tono | nil
local function estadoDe(g)
	local Gu = AG()
	if not Gu then return nil end
	if Gu.Terminada and Gu.Terminada(g.id) then return L["Terminada"], "exito" end
	-- (de las abiertas en una pestaña se sabe cuánto llevas)
	for _, t in ipairs(Gu.Pestanas and (Gu.Pestanas()) or {}) do
		if t.id == g.id then
			local hechos, todos = tonumber(t.hechos) or 0, tonumber(t.total) or 0
			if todos > 0 and hechos > 0 then return format(L["Paso %d de %d"], math.min(hechos + 1, todos), todos), "acento" end
			if hechos > 0 then return L["Empezada"], "acento" end
			return nil
		end
	end
	return nil
end
B.EstadoDe = estadoDe

-- 1.5.5 (equipo H1): cuántos pasos tiene una guía. Antes se leía g.stepCount, que nadie
-- llenaba desde la 1.5.0 (ni el tiempo ni «N pasos» salían nunca). Ahora: lo último que se
-- contó al abrirla (AlfaGuia.Progreso), sus pasos ya armados o, con su paquete ya cargado,
-- sus renglones (como los lee el motor). Nunca arma pasos ni carga un paquete.
-- -> pasos, hechos | nil
local cuentas = {} -- id -> { v = versión de la guía, n }
local function pasosDe(g)
	local n = tonumber(g.stepCount)
	if n and n > 0 then return n, 0 end
	local Gu = AG()
	if Gu and Gu.Progreso then
		local ok, hechos, total = pcall(Gu.Progreso, g.id)
		total = ok and tonumber(total) or nil
		if total and total > 0 then return total, ok and tonumber(hechos) or 0 end
	end
	local P = M.GuiaP
	local r = P and P.guias and P.guias[g.id]
	if type(r) ~= "table" then return nil end
	if type(r.pasos) == "table" then return #r.pasos, 0 end
	local def = r.def
	if type(def) ~= "table" then return nil end
	if type(def.pasos) == "table" then return #def.pasos, 0 end
	if type(def.pasos) ~= "string" then return nil end
	local c = cuentas[g.id]
	if c and c.v == r.version then return c.n, 0 end
	local k = 0
	for linea in def.pasos:gmatch("[^\r\n]+") do
		local t = linea:match("^%s*(%S.-)%s*$")
		if t and t:sub(1, 2) ~= "--" and not t:match("^Z%d") then k = k + 1 end
	end
	cuentas[g.id] = { v = r.version, n = k }
	return k, 0
end
B.PasosDe = pasosDe

-- 1.3.7: «≈ 2 h a tu ritmo» (96): sus pasos por lo que tardas en cada uno.
-- 1.5.5: con los pasos de verdad (pasosDe); si ya la empezaste, lo que te queda; una guía
-- de oficio ya armada, lo que te falta de ella (Hora.EstimadoPasos con su id).
local function tiempoDe(g)
	local H = M.Hora
	if not (H and H.EstimadoPasos) then return nil end
	local Of = M.OficiosGuia
	local m, queda
	if Of and Of.LineaDe and Of.LineaDe(g.id) then
		m = H.EstimadoPasos(0, g.id)
	else
		local n, hechos = pasosDe(g)
		local total = n
		if n and hechos and hechos > 0 and hechos < n then n, queda = n - hechos, true end
		-- 1.5.6 (G4): una guía generada (trae sus minutos planeados): lo que planeó el generador
		-- para ella, no sus pasos por tu ritmo (que en 40-60 se quedaba 5-7 veces corto)
		local Gu = M.Guia
		local f = Gu and Gu.Ficha and Gu.Ficha(g.id)
		m = n and H.EstimadoPasos(n, f and f.minutos and g.id or nil, total)
	end
	m = tonumber(m)
	if not m or m <= 0 then return nil end
	if m >= 60 then m = floor(m / 5 + 0.5) * 5 end
	if queda then return format(L["Te quedan ≈ %s a tu ritmo"], N.Duracion(m * 60, true)) end
	return format(L["≈ %s a tu ritmo"], N.Duracion(m * 60, true))
end
B.TiempoDe = tiempoDe

local function tarjeta(g)
	local c = categoria(g)
	local abierta = pestana(g.id) ~= nil
	local ins = {}
	local lv = M.Guias.Niveles(g.minLevel, g.maxLevel)
	if lv then ins[#ins + 1] = { format(L["Nivel %s"], lv), "neutro" } end
	local st, tono = estadoDe(g)
	if st then ins[#ins + 1] = { st, tono } elseif abierta then ins[#ins + 1] = { L["Abierta"], "acento" } end
	if B.EsFavorita(g.id) then ins[#ins + 1] = { L["Favorita"], "oro" } end
	local lugar = lugarDe(g)
	return {
		icono = c == "mias" and "ic-ruta" or (ICONO[c] or "ic-guia"), tono = c == "mias" and "acento" or (TONO[c] or "acento"),
		titulo = g.title or g.id, texto = lugar or nombreCat(c), insignias = ins,
		-- 1.3.7: el clic enseña su detalle antes de cargarla (93).
		alClic = function() B.Detalle(g.id) end,
		ayuda = g.pitch,
	}
end

---------------------------------------------------------------------------
-- 1.3.7: el detalle de una guía antes de cargarla (93): de qué trata, sus
-- zonas, cuántos pasos, cómo vas, cuánto te toma y qué sigue. No arma sus
-- pasos ni carga nada: todo sale de su ficha.
---------------------------------------------------------------------------

local det -- { v, tarjeta, texto, id, tramos }

-- 1.9.3: lo que dice un tramo corto: «14 misiones, 52,000 XP · ≈ 3 h» y su peligro.
function B.TextoTramo(t)
	local partes = {}
	if t.misiones > 0 then
		local cuantas = M.Plural(t.misiones, L["%d misión"], L["%d misiones"])
		partes[1] = t.xp and format(L["%s: %s XP al entregarlas"], cuantas, M.Miles(t.xp)) or cuantas
	end
	if t.seg > 0 then
		local m = max(1, floor(t.seg * M.Hora.Factor() / 60 + 0.5))
		if m >= 60 then m = floor(m / 5 + 0.5) * 5 end
		partes[#partes + 1] = format(L["≈ %s"], N.Duracion(m * 60, true))
		if t.caza > t.seg / 2 then partes[#partes + 1] = L["sobre todo cazar"] end
	end
	partes[#partes + 1] = (t.ajena and L["pasa por territorio del otro bando"]) or (t.disputada and L["pasa por zonas disputadas"]) or L["poco peligro"]
	return table.concat(partes, " \194\183 ")
end

function B.TituloTramo(t)
	local zonas = {}
	for _, z in ipairs(t.zonas) do
		local n = #zonas < 2 and M.Zona(z)
		if n then zonas[#zonas + 1] = n end
	end
	local nv = format(L["Nivel %s"], M.Guias.Niveles(t.desde, t.hasta))
	return #zonas > 0 and nv .. " \194\183 " .. table.concat(zonas, ", ") or nv
end

local function llenarTramos(lista)
	local a = AG().Actual()
	local va = a and a.id == det.id and M.Tramos.Ahora(a)
	for i, t in ipairs(lista or {}) do
		local b = det.tramos[i]
		if not b then
			b = K.Barra(det.v.Cuerpo)
			det.tramos[i] = b
		end
		local aqui = va and va.tramo == t
		b:Set({ icono = "ic-ruta", tono = aqui and "acento" or "neutro", titulo = B.TituloTramo(t), texto = B.TextoTramo(t), elegida = aqui,
			accion = not aqui and M.Tramos.Puede(t) and { texto = L["Empezar aquí"], tipo = "secundario", alClic = function()
				det.v:Cerrar()
				M.Tramos.Empezar(det.id, i, est.nueva)
			end } or nil })
		b:Show()
	end
	det.cuantos = #(lista or {})
	for i = det.cuantos + 1, #det.tramos do det.tramos[i]:Hide() end
end

function B.LineasDetalle(g)
	local lineas = {}
	if g.pitch and g.pitch ~= "" then lineas[#lineas + 1] = g.pitch end
	if g.zoneName and g.zoneName ~= "" then lineas[#lineas + 1] = format(L["Zonas: %s"], g.zoneName) end
	local n = pasosDe(g) -- (1.5.5: antes g.stepCount, que nadie llenaba)
	if n and n > 0 then lineas[#lineas + 1] = M.Plural(n, L["%d paso"], L["%d pasos"]) end
	local nq = #(idsDe(g.id) or {})
	if nq > 0 then lineas[#lineas + 1] = M.Plural(nq, L["Toca %d misión"], L["Toca %d misiones"]) end
	local st = estadoDe(g)
	if st then lineas[#lineas + 1] = format(L["Cómo vas: %s"], st) end
	local t = tiempoDe(g)
	if t then lineas[#lineas + 1] = t end
	local sig = type(g.next) == "string" and M.NombreGuia and M.NombreGuia(g.next) or nil
	if sig then lineas[#lineas + 1] = format(L["Después sigue: %s"], sig) end
	return lineas
end

function B.Detalle(id)
	local g = M.Guias.Info(id)
	if not g then return end
	if not det then
		det = {}
		det.v = K.Ventana({ nombre = "AlfaBibliotecaDetalle", titulo = L["Detalle de la guía"], icono = "ic-guia", ancho = 460, alto = 520, desplazar = true })
		det.tramos, det.cuantos = {}, 0
		det.tarjeta = K.Tarjeta(det.v.Cuerpo, { variante = "accion" })
		det.texto = K.Texto(det.v.Cuerpo, "cuerpo", "textoSuave")
		det.texto:SetWordWrap(true)
		det.texto:SetJustifyH("LEFT")
		function det.Acomodar()
			local m, ancho = det.v.margen, det.v:AnchoCuerpo()
			det.tarjeta:ClearAllPoints()
			det.tarjeta:SetPoint("TOPLEFT", det.v.Cuerpo, "TOPLEFT", m, -K.ESP.base)
			det.tarjeta:SetWidth(ancho)
			det.tarjeta:Acomodar(ancho)
			det.texto:ClearAllPoints()
			det.texto:SetPoint("TOPLEFT", det.tarjeta, "BOTTOMLEFT", 0, -K.ESP.m)
			local y = K.ESP.base + det.tarjeta:GetHeight() + K.ESP.m + K.Parrafo(det.texto, ancho, 12)
			for i = 1, det.cuantos do -- (1.9.3: sus tramos cortos)
				local b = det.tramos[i]
				y = y + (i == 1 and K.ESP.m or K.ESP.s)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", det.v.Cuerpo, "TOPLEFT", m, -y)
				y = y + b:Acomodar(ancho)
			end
			det.v:SetAltoContenido(y + K.ESP.base)
		end
		det.v.alAcomodar = function() det.Acomodar() end
	end
	if det.id ~= id then llenarTramos(nil) end
	det.id = id
	local abierta = pestana(id) ~= nil
	local lv = M.Guias.Niveles(g.minLevel, g.maxLevel)
	local fav = B.EsFavorita(id)
	det.tarjeta:Set({ icono = "ic-guia", sobre = lv and format(L["Nivel %s"], lv) or nombreCat(categoria(g)), titulo = g.title or g.id,
		accion = { texto = abierta and L["Continuar"] or L["Seguir esta guía"], icono = "ic-seguir", alClic = function()
			det.v:Cerrar()
			B.Seguir(id, est.nueva)
		end },
		secundaria = { texto = fav and L["Quitar de favoritas"] or L["Agregar a favoritas"], alClic = function()
			B.Favorita(id)
			B.Detalle(id)
		end } })
	K.Escribir(det.texto, table.concat(B.LineasDetalle(g), "\n"))
	det.v:SetTitulo(L["Detalle de la guía"], nil, "ic-guia")
	if not det.v:IsShown() then det.v:Abrir() end
	det.Acomodar()
	-- (sus tramos piden sus pasos: se cargan en el fondo, y salen cuando están; en pelea no se carga nada)
	if M.AlDia.DeNivel(id) and not (InCombatLockdown and InCombatLockdown()) then
		M.Tramos.Pedir(id, function(lista)
			if not (det.id == id and det.v:IsShown()) then return end
			llenarTramos(lista)
			det.Acomodar()
		end)
	end
	return det
end
function B.DatosBanco() return datos() end -- (para el banco)
function B.DetalleVisible() return det ~= nil and det.v:IsShown() and det.id or nil end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------

local function construir()
	v = K.Ventana({ nombre = "AlfaBiblioteca", titulo = L["Guías"], subtitulo = L["La recomendada para ti y todas las demás"],
		icono = "ic-guia", ancho = 900, alto = 620, desplazar = true })
	local c = v.Cuerpo
	ui.pila = K.Pila(c, { espacio = K.ESP.l })
	ui.barra = CreateFrame("Frame", nil, ui.pila)
	ui.buscar = K.Buscador(ui.barra, { ayuda = L["Buscar guías por nombre, zona, misión o PNJ"], alCambiar = function(t)
		est.buscar = t or ""
		est.cuantas = PAGINA
		B.Pintar()
	end, alEnter = function(t) -- 1.4.3 (UX-B15): Enter abre la primera que encontró
		if (t or "") ~= "" and ui.primera then B.Detalle(ui.primera) end
	end })
	ui.cats = K.Segmentos(ui.barra, { estilo = "pildoras", opciones = CATS, valor = est.cat, alCambiar = function(val)
		est.cat = val
		est.mision = nil
		est.cuantas = PAGINA
		B.Pintar()
	end })
	function ui.barra:Acomodar(ancho)
		ui.buscar:ClearAllPoints()
		ui.buscar:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		ui.buscar:SetWidth(ancho)
		local sh = ui.cats:Acomodar(ancho)
		ui.cats:ClearAllPoints()
		ui.cats:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(K.ALTO.control + K.ESP.m))
		local h = K.ALTO.control + K.ESP.m + sh
		self:SetHeight(h)
		return h
	end
	ui.pila:Agregar(ui.barra)
	-- 1.3.7: el filtro «Guías con esta misión», con su «Ver todas» (75).
	ui.filtro = ui.pila:Agregar(K.Boton(ui.pila, "", function()
		est.mision = nil
		B.Pintar()
	end, { tipo = "secundario", tam = "chico", icono = "ic-cerrar" }))
	ui.filtro.alfaAnchoPropio = true
	ui.reco = ui.pila:Agregar(K.Tarjeta(ui.pila, { variante = "accion" }))
	ui.seccion = ui.pila:Agregar(K.Seccion(ui.pila, L["Más guías"]))
	ui.rejilla = ui.pila:Agregar(K.Rejilla(ui.pila, { min = 250, gap = K.ESP.base }), { espacio = K.ESP.m })
	ui.vacio = ui.pila:Agregar(K.Vacio(ui.pila, { lobo = "vacio", titulo = L["No hay guías así"], texto = L["Prueba con otra palabra o elige Todas."],
		-- 1.4.1: el texto pide «Todas»: aquí está el botón.
		accion = { texto = L["Ver todas"], icono = "ic-guia", alClic = function()
			est.cat, est.buscar, est.cuantas, est.mision = "todas", "", PAGINA, nil
			ui.cats:SetValor("todas")
			if ui.buscar.SetTexto then pcall(ui.buscar.SetTexto, ui.buscar, "") end
			B.Pintar()
		end } }))
	ui.mas = ui.pila:Agregar(K.Boton(ui.pila, L["Ver más"], function() est.cuantas = est.cuantas + PAGINA B.Pintar() end, { tipo = "secundario" }))
	ui.mas.alfaAnchoPropio = true
	v.alAcomodar = function() B.Pintar() end
	v:SetPie({ K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" }) },
		{ K.Boton(v, L["¿Qué quieres hacer?"], function() v:Cerrar() if M.Asistente then M.Asistente.Abrir() end end, { tipo = "secundario", icono = "ic-lobo" }) })
end

function B.Pintar()
	if not (v and v:IsShown()) then return end
	local reco, lista = datos()
	if reco then
		local abierta = pestana(reco.id) ~= nil
		local lugar = lugarDe(reco)
		local lv = M.Guias.Niveles(reco.minLevel, reco.maxLevel)
		local ins = {}
		if lv then ins[#ins + 1] = { format(L["Nivel %s"], lv), "acento" } end
		if lugar then ins[#ins + 1] = { lugar, "neutro" } end
		local st, tono = estadoDe(reco)
		if st then ins[#ins + 1] = { st, tono } end
		local t = tiempoDe(reco)
		if t then ins[#ins + 1] = { t, "neutro", "ic-reloj" } end
		ui.reco:Set({
			icono = "ic-huella", sobre = L["Recomendada para ti"], titulo = reco.title or reco.id,
			texto = reco.pitch or L["La guía que mejor te queda por tu nivel y donde estás."], insignias = ins,
			accion = { texto = abierta and L["Continuar"] or L["Seguir esta guía"], icono = "ic-seguir", alClic = function() B.Seguir(reco.id, est.nueva) end },
			secundaria = { texto = L["Ver detalle"], alClic = function() B.Detalle(reco.id) end },
		})
	end
	K.Mostrar(ui.reco, reco ~= nil)
	-- 1.3.7: «Guías con esta misión» se quita con un clic (75).
	if ui.filtro then
		K.Mostrar(ui.filtro, est.mision ~= nil)
		if est.mision then ui.filtro:SetTexto(format(L["Con %s · Ver todas"], M.Citar(M.TituloMision(est.mision)))) end
	end
	local datosRej = {}
	for i = 1, min(#lista, est.cuantas) do datosRej[i] = tarjeta(lista[i]) end
	ui.primera = (lista[1] and lista[1].id) or (reco and reco.id) or nil
	ui.rejilla:Llenar(datosRej)
	ui.seccion:Set(reco and L["Más guías"] or nombreCat(est.cat), { cuenta = #lista })
	K.Mostrar(ui.seccion, #lista > 0)
	K.Mostrar(ui.rejilla, #datosRej > 0)
	K.Mostrar(ui.vacio, #lista == 0 and not reco)
	K.Mostrar(ui.mas, #lista > est.cuantas)
	local ancho = v:AnchoCuerpo()
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -K.ESP.base)
	local h = ui.pila:Acomodar(ancho)
	v:SetAltoContenido(h + 2 * K.ESP.base)
end

-- pedido: { pestanaNueva, alternar, mision }
function B.Abrir(pedido)
	pedido = pedido or {}
	if not v then construir() end
	if pedido.alternar and v:IsShown() then v:Cerrar() return end
	est.nueva = pedido.pestanaNueva and true or false
	if pedido.categoria then
		est.cat, est.cuantas = pedido.categoria, PAGINA
		ui.cats:SetValor(pedido.categoria)
	end
	-- 1.3.7: solo las guías que tocan esa misión, de verdad (75; antes solo
	-- abría «Todas» con un aviso).
	est.mision = tonumber(pedido.mision) or nil
	if est.mision then
		est.cat, est.buscar, est.cuantas = "todas", "", PAGINA
		ui.cats:SetValor("todas")
		if ui.buscar.SetTexto then pcall(ui.buscar.SetTexto, ui.buscar, "") end
	end
	v:SetTitulo(est.nueva and L["Abrir otra guía"] or L["Guías"], L["La recomendada para ti y todas las demás"], "ic-guia")
	v:Abrir()
	B.Pintar()
end

function B.Visible() return v ~= nil and v:IsShown() end
function B.Buscador() return ui.buscar end -- (1.4.3: para el banco)

-- 1.6.0 (la junta: una sola puerta): «Elegir otra guía», venga de donde venga, abre Planes; el catálogo
-- se abre desde ahí (B.Abrir) o con su tecla (TOGGLE_PICKER llega con alternar).
N.Reemplazar("SHOW_PICKER", function(p)
	local EC = M.EnCurso
	if (type(p) == "table" and p.alternar) or not (EC and EC.Abrir) then B.Abrir(p) else EC.Abrir() end
end, B.Visible)
N.Escuchar("ALFA_GUIA_PESTANAS", function() if B.Visible() then B.Pintar() end end)
N.Escuchar("ALFA_GUIAS", function() textoMisiones = {} if B.Visible() then B.Pintar() end end)
