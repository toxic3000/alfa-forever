-- Alfa - La Jauría: «La manada esta semana», lo que pasó (1.4.3). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- La tarjeta «La semana de la manada» suma números (Logros.lua). Esta ventana
-- cuenta lo que pasó: quién cazó qué raro, qué jefes vencieron, quién llegó a
-- un nivel redondo o al máximo, una primera montura, un cumpleaños con Alfa y
-- tus hazañas (Hazanas.lua). Sale de los logros que la manada ya comparte
-- (1E, con su permiso de siempre: manada.logrosCompartir de cada quien) y de
-- los tuyos; no envía nada nuevo. Se guarda por cuenta y se vacía cada lunes
-- (la semana de Logros.lua). Abre con /alfa semana o desde La Jauría.
--
--   Se.Anotar(tipo, quien, dato, tuyo) ; Se.Lista() -> { { t, tipo, quien, dato, tuyo } }
--   Se.Grupos() -> { { clave, titulo, filas = { texto } } } ; Se.Abrir() ; Se.Visible()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L, ID = M.U, M.L, M.ID

local Se = {}
M.Semana = Se

local type, pairs, ipairs, tonumber, tostring, format, sort, concat = type, pairs, ipairs, tonumber, tostring, string.format, table.sort, table.concat

local MAX = 80
local TIPOS = { r = true, j = true, n = true, v = true, m = true, c = true, h = true }

Se.version = 0

local function semana()
	return M.Logros and M.Logros.NumeroSemana and M.Logros.NumeroSemana() or math.floor((U.Reloj() + 3 * 86400) / 604800)
end

local function diario()
	local d = N.Datos(ID)
	local s = semana()
	if type(d.diario) ~= "table" or d.diario.s ~= s or type(d.diario.lista) ~= "table" then
		d.diario = { s = s, lista = {} }
	end
	return d.diario.lista
end

local function limpiar(v)
	if v == nil then return nil end
	v = tostring(v)
	if N.Secreto(v) then return nil end
	v = U.Cortar((v:gsub("[|\n\r]", "")), 48)
	return v ~= "" and v or nil
end

function Se.Anotar(tipo, quien, dato, tuyo)
	if not TIPOS[tipo] then return false end
	local l = diario()
	quien = tuyo and L["Tú"] or limpiar(quien)
	if not quien then return false end
	dato = limpiar(dato)
	local t = U.Reloj()
	-- El mismo logro de la misma persona en poco rato es el mismo (se repite al salir de una mazmorra).
	for i = #l, math.max(1, #l - 10), -1 do
		local x = l[i]
		if x.tipo == tipo and x.quien == quien and x.dato == dato and t - (x.t or 0) < 600 then return false end
	end
	l[#l + 1] = { t = t, tipo = tipo, quien = quien, dato = dato, tuyo = tuyo and true or nil }
	while #l > MAX do table.remove(l, 1) end
	Se.version = Se.version + 1
	if Se.Visible() then Se.Llenar() end
	return true
end

function Se.Lista()
	local out = {}
	for _, x in ipairs(diario()) do out[#out + 1] = x end
	sort(out, function(a, b) return (a.t or 0) > (b.t or 0) end)
	return out
end

local DIAS = { "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado" }
local function cuando(t)
	local ok, f = pcall(date, "*t", tonumber(t) or 0)
	if not ok or type(f) ~= "table" then return "" end
	return format("%s %02d:%02d", L[DIAS[f.wday or 1]], f.hour, f.min)
end

local function linea(x)
	local quien, dato = x.quien or "?", x.dato or ""
	local anios = function() return N.Plural(tonumber(dato) or 1, L["%d año"], L["%d años"]) end
	if x.tuyo then
		if x.tipo == "r" then return format(L["Cazaste a %s"], dato) end
		if x.tipo == "j" then return format(L["Venciste a %s"], dato) end
		if x.tipo == "n" or x.tipo == "v" then return format(L["Llegaste al nivel %s"], dato) end
		if x.tipo == "m" then return L["Conseguiste tu primera montura"] end
		if x.tipo == "c" then return format(L["Cumpliste %s con Alfa"], anios()) end
		if x.tipo == "h" then return format(L["Ganaste la hazaña «%s»"], dato) end
	end
	if x.tipo == "r" then return format(L["%s cazó a %s"], quien, dato) end
	if x.tipo == "j" then return format(L["%s venció a %s"], quien, dato) end
	if x.tipo == "n" or x.tipo == "v" then return format(L["%s llegó al nivel %s"], quien, dato) end
	if x.tipo == "m" then return format(L["%s consiguió su primera montura"], quien) end
	if x.tipo == "c" then return format(L["%s cumplió %s con Alfa"], quien, anios()) end
	if x.tipo == "h" then return format(L["%s ganó la hazaña «%s»"], quien, dato) end
	return quien
end
Se.Linea = linea

local GRUPOS = {
	{ clave = "raros", titulo = "Raros", tipos = { r = true }, icono = "ic-raros" },
	{ clave = "jefes", titulo = "Jefes", tipos = { j = true }, icono = "ic-mazmorra" },
	{ clave = "niveles", titulo = "Niveles", tipos = { n = true, v = true }, icono = "ic-nivel" },
	{ clave = "otros", titulo = "Y además", tipos = { m = true, c = true, h = true }, icono = "ic-manada" },
}

function Se.Grupos()
	local lista = Se.Lista()
	local out = {}
	for _, g in ipairs(GRUPOS) do
		local filas = {}
		for _, x in ipairs(lista) do
			if g.tipos[x.tipo] then filas[#filas + 1] = { texto = linea(x), cuando = cuando(x.t), tuyo = x.tuyo } end
		end
		out[#out + 1] = { clave = g.clave, titulo = L[g.titulo], icono = g.icono, filas = filas }
	end
	return out
end

---------------------------------------------------------------------------
-- La ventana (/alfa semana)
---------------------------------------------------------------------------
local v, ui = nil, {}

local function llenar()
	if not (v and v:IsShown()) then return end
	local Lo = M.Logros
	local hay = false
	-- Los números de la semana, arriba.
	local resumen = ""
	if Lo and Lo.Manada and Lo.TextoCuenta then
		local ok, _, tot = pcall(Lo.Manada, "nombre")
		if ok and type(tot) == "table" then
			resumen = (tot.lobos or 0) > 1 and format(L["Esta semana, entre %d lobos: %s"], tot.lobos, Lo.TextoCuenta(tot, ", "))
				or format(L["Tu semana: %s"], Lo.TextoCuenta(tot, ", "))
		end
	end
	K.Escribir(ui.resumen, resumen)
	for i, g in ipairs(Se.Grupos()) do
		local sec, rej = ui.secs[i], ui.rejs[i]
		local tarjetas = {}
		for _, f in ipairs(g.filas) do
			tarjetas[#tarjetas + 1] = { variante = "compacta", icono = g.icono, tono = f.tuyo and "acento" or "neutro",
				titulo = f.texto, texto = f.cuando }
		end
		sec:Set(g.titulo, { cuenta = #tarjetas > 0 and #tarjetas or nil })
		rej:Llenar(tarjetas)
		K.Mostrar(sec, #tarjetas > 0)
		K.Mostrar(rej, #tarjetas > 0)
		if #tarjetas > 0 then hay = true end
	end
	-- Tus hazañas (las de la manada, no las insignias de personas).
	local Hz = M.Hazanas
	local haz = {}
	for _, h in ipairs(Hz and Hz.Lista and Hz.Lista() or {}) do
		haz[#haz + 1] = { variante = "compacta", icono = h.icono or "ic-manada", tono = h.hecha and "exito" or "neutro",
			titulo = h.titulo, texto = h.texto, valor = h.hecha and L["¡Lograda!"] or format("%d/%d", h.n, h.meta) }
	end
	ui.secHaz:Set(L["Tus hazañas de la manada"], { cuenta = Hz and Hz.Hechas and format("%d/%d", Hz.Hechas(), #haz) or nil })
	ui.rejHaz:Llenar(haz)
	K.Mostrar(ui.secHaz, #haz > 0)
	K.Mostrar(ui.rejHaz, #haz > 0)
	K.Mostrar(ui.vacio, not hay)
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end
Se.Llenar = llenar

function Se.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if M.Logros and M.Logros.PedirSemanas then N.Intentar("manada.logros.PedirSemanas", M.Logros.PedirSemanas) end
	if not v then
		v = K.Ventana({ nombre = "AlfaManadaSemana", titulo = L["La manada esta semana"],
			subtitulo = L["Raros, jefes y niveles de tu hermandad, desde el lunes"],
			icono = "ic-manada", ancho = 620, alto = 560, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		local r = CreateFrame("Frame", nil, p)
		ui.resumen = K.Texto(r, "texto", "textoSuave")
		ui.resumen:SetPoint("TOPLEFT")
		function r:Acomodar(ancho)
			self:SetWidth(ancho)
			local h = (ui.resumen:GetText() or "") ~= "" and K.Parrafo(ui.resumen, ancho, 3) or 1
			self:SetHeight(h)
			return h
		end
		p:Agregar(r)
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "dormido", titulo = L["Una semana tranquila"],
			texto = L["Cuando un lobo de tu hermandad cace un raro, venza a un jefe o suba de nivel (y lo comparta), sale aquí. Lo tuyo también."],
			accion = { texto = L["Ver quién está"], icono = "ic-manada", alClic = function() v:Cerrar() N.Abrir("manada") end } })) -- 1.7.2 (38)
		ui.secs, ui.rejs = {}, {}
		for i = 1, #GRUPOS do
			ui.secs[i] = p:Agregar(K.Seccion(p, ""))
			ui.rejs[i] = p:Agregar(K.Rejilla(p, { min = 260, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
		end
		ui.secHaz = p:Agregar(K.Seccion(p, ""))
		ui.rejHaz = p:Agregar(K.Rejilla(p, { min = 260, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	return true
end
function Se.Visible() return v ~= nil and v:IsShown() end
function Se.Ventana() return v end

AlfaManada = type(rawget(_G, "AlfaManada")) == "table" and rawget(_G, "AlfaManada") or {}
function AlfaManada.Semana() return Se.Abrir() end

N.Comando("semana", function() Se.Abrir() end, L["lo que pasó esta semana en la manada: raros, jefes y niveles"])
