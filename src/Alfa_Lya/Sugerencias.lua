-- Alfa - Lya: los ajustes para tu nivel (1.4.3, 27). toxic3000 / La Jauría. GPL-3.0.
--
--   Al llegar a 10, 20, 40 y 60 cambia lo que necesitas de Alfa: más hechizos,
--   las mazmorras, la montura, las bandas. Después del aullido (y nunca en
--   combate), Lya te dice qué te prendería, con «Prepáralo» y «Ahora no».
--   Solo cambia lo que tú no tienes ya así, y solo ajustes que existen en tu
--   Alfa (A.GetDefault). «Prepáralo» guarda cómo estaba cada uno: en su globo
--   de «Listo» sale «Como estaba» para dejarlo igual que antes.
--   Lo que queda sin contestar sale también en Hoy («Para ti ahora», con
--   «Prepáralo» y «Ahora no»): AlfaLya.AjustesNivel().
--   Solo se ofrece lo que llegas a tener jugando (no a quien ya pasó ese nivel
--   antes de la 1.4.3). Por personaje: N.DatosPersonaje("lya").sugeridos[nivel]
--   = { estado = "pendiente" | "aplicado" | "no", antes = { [ruta] = valor } }.
--
--   Su.Para(nivel) -> { nivel, titulo, texto, cambios = { { ruta, valor, texto } } } | nil
--   Su.Pendiente() -> lo mismo, el más alto sin contestar | nil
--   Su.Aplicar(nivel)   Su.Deshacer(nivel)   Su.Descartar(nivel)   Su.Ofrecer(nivel)
--   Su.PlanMontura(nivel) -> { texto, fn } | nil   (1.7.9, 77: en 40, «Seguir el plan de la montura»)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local type, tonumber, ipairs, pairs, pcall, format, concat = type, tonumber, ipairs, pairs, pcall, string.format, table.concat

local Su = {}
M.Sugerencias = Su

-- Cada nivel: su título, su línea y los ajustes (ruta, valor, qué es).
Su.NIVELES = {
	[10] = { titulo = "Ajustes para el nivel 10", texto = "Ya tienes más hechizos.", cambios = {
		{ "combate.efectos", true, "tus efectos a la vista" },
		{ "combate.recargas", true, "tus recargas largas en su barra" },
	} },
	[20] = { titulo = "Listo para las mazmorras", texto = "Ya te tocan las mazmorras.", cambios = {
		{ "inicio.listoAuto", true, "la revisión antes de entrar" },
		{ "combate.salDeAhi", true, "«¡Sal de ahí!»" },
		{ "combate.jefes", true, "los avisos de los jefes" },
		{ "combate.medidorModo", "auto", "la gráfica de daño en grupo" },
		{ "mazmorras.enVivo", true, "la tarjeta del jefe" },
		{ "lya.mazmorras", true, "mi consejo en cada mazmorra" },
	} },
	[40] = { titulo = "Camino a tu montura", texto = "¡Ya puedes tener montura!", cambios = {
		{ "inicio.montura", true, "tu montura en «Cómo voy», con lo que te falta" },
		{ "rutas.grises", true, "las misiones grises que puedes soltar" },
	} },
	[60] = { titulo = "Listo para las bandas", texto = "Llegaste a la cima: ahora vienen las bandas.", cambios = {
		{ "combate.amenaza", true, "la barra de amenaza" },
		{ "combate.cuenta", true, "la cuenta para jalar" },
		{ "combate.medidorModo", "auto", "la gráfica de daño en grupo" },
		{ "combate.jefes", true, "los avisos de los jefes" },
	} },
}

local function libro()
	local d = N.DatosPersonaje(ID)
	d.sugeridos = type(d.sugeridos) == "table" and d.sugeridos or {}
	return d.sugeridos
end

local function existe(ruta) return N.AjusteDeFabrica and N.AjusteDeFabrica(ruta) ~= nil end

-- Lo que de verdad cambiaría ahora en ese nivel (o nil).
function Su.Para(nivel)
	local def = Su.NIVELES[tonumber(nivel) or -1]
	if not def then return nil end
	local cambios = {}
	for _, c in ipairs(def.cambios) do
		if existe(c[1]) and N.Ajuste(c[1]) ~= c[2] then
			cambios[#cambios + 1] = { ruta = c[1], valor = c[2], texto = L[c[3]] }
		end
	end
	if #cambios == 0 then return nil end
	local partes = {}
	for i = 1, math.min(3, #cambios) do partes[i] = cambios[i].texto end
	local lista = concat(partes, ", ")
	if #cambios > 3 then lista = format(L["%s y %d más"], lista, #cambios - 3) end
	return { nivel = tonumber(nivel), titulo = L[def.titulo], linea = L[def.texto], lista = lista, cambios = cambios,
		texto = format(L["%s Te prendería %s."], L[def.texto], lista) }
end

function Su.Pendiente()
	local mejor
	for n, e in pairs(libro()) do
		n = tonumber(n)
		if n and type(e) == "table" and e.estado == "pendiente" and (not mejor or n > mejor) then mejor = n end
	end
	if not mejor then return nil end
	local s = Su.Para(mejor)
	if not s then libro()[mejor] = { estado = "aplicado", antes = {} } end -- ya lo tienes todo así
	return s
end

local function Ce() return M.Cerebro end
local function avisar() if M.Avisar then M.Avisar() end local I = rawget(_G, "AlfaInicio") if type(I) == "table" and type(I.Repintar) == "function" then pcall(I.Repintar) end end

function Su.Aplicar(nivel)
	local s = Su.Para(nivel)
	local e = { estado = "aplicado", antes = {} }
	if s then
		for _, c in ipairs(s.cambios) do
			e.antes[c.ruta] = N.Ajuste(c.ruta)
			N.PonerAjuste(c.ruta, c.valor)
		end
	end
	libro()[tonumber(nivel)] = e
	avisar()
	local C = Ce()
	if s and C and C.Decir then
		C.Decir({ texto = format(L["¡Listo! Ya te prendí %s."], s.lista), pedido = true, salto = true, segundos = 10, lineas = 4, ancho = 340,
			acciones = { { texto = L["Como estaba"], fn = function() Su.Deshacer(nivel) end } } })
	end
	return s ~= nil
end

function Su.Deshacer(nivel)
	local e = libro()[tonumber(nivel)]
	if not (type(e) == "table" and type(e.antes) == "table") then return false end
	for ruta, v in pairs(e.antes) do
		N.PonerAjuste(ruta, v)
	end
	libro()[tonumber(nivel)] = { estado = "no" }
	avisar()
	local C = Ce()
	if C and C.Decir then C.Decir({ texto = L["Listo, lo dejé como estaba."], pedido = true, segundos = 6 }) end
	return true
end

function Su.Descartar(nivel)
	libro()[tonumber(nivel)] = { estado = "no" }
	avisar()
	return true
end

-- 1.7.9 (77): en el 40, el plan de la montura de un clic (Rutas, «Mi primera montura»: el oro, el nivel y la
-- flecha a tu entrenador de equitación). Solo si aún no sabes montar (la plantilla no sale) y no lo sigues ya.
-- -> { texto, fn } | nil
function Su.PlanMontura(nivel)
	if tonumber(nivel) ~= 40 then return nil end
	local P = rawget(_G, "AlfaPlanes")
	if not (type(P) == "table" and type(P.Plantilla) == "function" and type(P.SeguirPlantilla) == "function") then return nil end
	local ok, p = N.Intentar("lya.planMontura", P.Plantilla, "montura")
	if not (ok and p) then return nil end
	local ok2, ya = N.Intentar("lya.planMontura", P.SiguesPlantilla, "montura")
	if ok2 and ya then return nil end
	return { texto = L["Seguir el plan de la montura"], fn = function()
		N.Intentar("lya.planMontura", P.SeguirPlantilla, "montura")
		if M.UI then M.UI.Callar() end
	end }
end

-- Lya lo ofrece (después del aullido: es de lo importante, espera su turno).
-- 1.7.9 (77): en el 40, el segundo botón es «Seguir el plan de la montura» (si te sirve); «Ahora no» sigue en Hoy.
function Su.Ofrecer(nivel)
	local s = Su.Para(nivel)
	if not s then return false end
	local C = Ce()
	if not (C and C.Decir) then return false end
	local segundo = Su.PlanMontura(s.nivel)
		or { texto = L["Ahora no"], fn = function() Su.Descartar(s.nivel) if M.UI then M.UI.Callar() end end }
	local ok = C.Decir({ texto = format(L["Nivel %d. %s ¿Te preparo Alfa?"], s.nivel, s.texto), importante = true, cara = "atenta",
		segundos = 18, lineas = 5, ancho = 360,
		acciones = { { texto = L["Prepáralo"], fn = function() Su.Aplicar(s.nivel) end }, segundo } })
	return ok == true or ok == "espera"
end

-- 1.7.9 (77): en el 40 sin ajustes que cambiar (ya los tienes así), solo el plan de la montura.
function Su.OfrecerPlan(nivel)
	local a = Su.PlanMontura(nivel)
	local C = Ce()
	if not (a and C and C.Decir) then return false end
	local ok = C.Decir({ texto = L["¡Ya puedes tener montura! ¿Te armo el plan? El oro, tu nivel y la flecha a tu entrenador."],
		importante = true, cara = "atenta", segundos = 18, lineas = 4, ancho = 360,
		acciones = { a, { texto = L["Ahora no"], fn = function() if M.UI then M.UI.Callar() end end } } })
	return ok == true or ok == "espera"
end

local ofrecidos = {} -- en esta sesión
function Su.AlSubir(nivel)
	nivel = tonumber(nivel)
	if not (nivel and Su.NIVELES[nivel]) then return end
	if not Su.Para(nivel) then
		if Su.PlanMontura(nivel) then N.Una("lya.sugerencia", 20, function() Su.OfrecerPlan(nivel) end) end
		return
	end
	local lb = libro()
	if type(lb[nivel]) == "table" and lb[nivel].estado ~= "pendiente" then return end
	lb[nivel] = { estado = "pendiente" }
	-- Un rato después del aullido (y de su consejo del nivel).
	N.Una("lya.sugerencia", 20, function()
		if Su.Ofrecer(nivel) then ofrecidos[nivel] = true end
	end)
end

-- El latido: lo pendiente de otra sesión, una vez por sesión.
local function latido()
	local s = Su.Pendiente()
	if not s or ofrecidos[s.nivel] then return false end
	ofrecidos[s.nivel] = true
	return Su.Ofrecer(s.nivel)
end
function Su.Reiniciar() ofrecidos = {} end -- (para el banco)

local C0 = M.Cerebro
if C0 and C0.EnLatido then C0.EnLatido("sugerencias", latido) end
