-- Alfa - Núcleo de los módulos propios (toxic3000 / La Jauría). GPL-3.0.
--
-- Todo módulo de Alfa (Alfa_Inicio, Alfa_Bolsas, ...) se cuelga de aquí:
--   local N = AlfaNucleo          -- este archivo
--   local A = N.A                 -- el motor de Alfa (Polestar renombrado)
--   local L = N.Textos(EN)        -- textos en español con traducción al inglés
--   N.Modulo({ ... })             -- su página en la ventana de Alfa
-- Contrato completo: docs/ARQUITECTURA.md.

local _, N = ...
AlfaNucleo = N

-- 1.4.7: la base propia de Alfa (motor/Alfa/Base, AlfaBase). Cada nombre de su
-- API queda en N: N.Evento, N.Escuchar, N.Emitir, N.Ajuste, N.PonerAjuste,
-- N.Fabrica, N.Comando, N.Despues, N.Pagina, N.LineasObjeto, N.Escribir,
-- N.Oculto... (la lista: AlfaBase.API; las firmas, docs/notas-1.4.7/base.md).
local B = AlfaBase
N.Base = B
if type(B) == "table" then
	for _, nombre in ipairs(B.API) do N[nombre] = B[nombre] end
end

local A = Alfa
N.A = A
N.version = type(B) == "table" and B.version or "dev"
N.COLOR = "8be04e"
N.HEX = "|cff8be04e"

---------------------------------------------------------------------------
-- Idioma: los textos se escriben en español. En otros clientes se busca la
-- traducción en el diccionario de ese idioma (Idiomas/<locale>.lua, generado
-- con tools/textos.py), luego en la tabla en inglés del módulo, y si falta,
-- se deja el texto español.
---------------------------------------------------------------------------
local locale = GetLocale and GetLocale() or "esMX"
N.locale = locale
N.espanol = (locale == "esMX" or locale == "esES")
N.ingles = (locale == "enUS" or locale == "enGB")
-- [locale] = { ["texto en español"] = "traducción" }. Los diccionarios viven
-- en el paquete de idioma del motor (Alfa_<locale>, que solo se carga en su
-- idioma; tools/build.py los pone ahí) y llegan en AlfaNucleoIdiomas, que
-- se lee en cada consulta por si el paquete cargó después.
N.idiomas = N.idiomas or {}
local function diccionario()
	return N.idiomas[locale] or (AlfaNucleoIdiomas and AlfaNucleoIdiomas[locale])
end

-- Una clave puede llevar su contexto al final, entre corchetes ("Alto [calidad]",
-- "Guardar [conservar]"): así dos textos iguales en español que en otro idioma se
-- dicen distinto tienen cada uno su traducción (docs/IDIOMAS.md). En español, y si
-- falta la traducción, se muestra sin el corchete.
local function sinContexto(k)
	if type(k) ~= "string" then return k end
	return (k:gsub(" %[[^%]]-%]$", ""))
end
N.SinContexto = sinContexto

-- 1.3.7 (arreglos): valores secretos. En combate y en mazmorras el juego puede dar un
-- valor «secreto» (UnitIsAFK, UnitOnTaxi, nombres, vida...): no se compara
-- (==, <), no se prueba en un if ni con and/or/not, no sirve de clave ni se
-- pasa a tonumber. Siempre se pregunta antes con estas.
local function esSecreto(v)
	if type(v) == "nil" or issecretvalue == nil or not issecretvalue(v) then return false end
	-- 1.7.8 (18): la sonda de secretos (Medidas.lua) anota quién preguntó, solo dentro de una
	-- instancia y hasta llenarse; después N.AlSecreto queda en nil y esto no cuesta nada.
	local sonda = N.AlSecreto
	if sonda then sonda() end
	return true
end
N.Secreto = esSecreto
-- El valor si se puede leer; si es secreto, 'otro' (nil si no se da).
function N.Leer(v, otro)
	if esSecreto(v) then return otro end
	return v
end
-- 1.4.0: un número del juego que se puede usar (tonumber de lo legible), u
-- 'otro'. Ojo: `N.Leer and N.Leer(x) or x` devuelve el secreto (el «or»).
-- Antes de copiar un `local function num(v)` en un módulo, usa este.
function N.LeerNumero(v, otro)
	if esSecreto(v) then return otro end
	v = tonumber(v)
	if v == nil or v ~= v then return otro end
	return v
end
-- true solo con un «sí» que se puede leer; un secreto cuenta como «no sé».
function N.Si(v)
	if esSecreto(v) then return false end
	return v and true or false
end
-- N.Si de lo que da una función del juego (false si no existe o falla).
function N.SiJuego(fn, ...)
	if type(fn) ~= "function" then return false end
	local ok, v = pcall(fn, ...)
	if not ok then return false end
	return N.Si(v)
end

local inglesas = {} -- (1.7.2) los M.EN de cada módulo, para N.TextoDe (vacía en español)
function N.Textos(en)
	-- 1.3.6: cada lectura de L[...] corría un gsub (español) o buscaba en el
	-- diccionario: el resultado se guarda en la tabla (rawset), y la próxima
	-- lectura ya no pasa por aquí. El idioma no cambia sin /reload. Solo claves
	-- de texto que se pueden leer (nunca un valor secreto); la clave guardada es
	-- la completa, con su contexto («Listo [estado]»), así que cada contexto
	-- conserva su propia traducción.
	local function guardable(k)
		return type(k) == "string" and not (issecretvalue and issecretvalue(k))
	end
	if N.espanol then
		-- En español nadie vuelve a leer la tabla en inglés (el idioma no cambia
		-- sin /reload): se vacía para que sus textos no ocupen memoria (1.2.9).
		if type(en) == "table" and wipe then wipe(en) end
		return setmetatable({}, { __index = function(t, k)
			local v = sinContexto(k)
			if guardable(k) then rawset(t, k, v) end
			return v
		end })
	end
	-- 1.4.8 (O11): en inglés no hay paquete de idioma que pueda llegar después
	-- (el inglés viaja en M.EN de cada módulo): lo hallado se guarda también,
	-- como en los otros idiomas. Lo que falta no se guarda (un M.EN que se
	-- llena más abajo en el mismo módulo todavía puede traerlo).
	local ingles = N.ingles
	if type(en) == "table" and inglesas[#inglesas] ~= en then inglesas[#inglesas + 1] = en end
	return setmetatable({}, { __index = function(t, k)
		local d = diccionario()
		local v = (d and d[k]) or (type(en) == "table" and en[k])
		if v ~= nil then
			-- Solo lo traducido: si falta, el paquete de idioma puede llegar después.
			if guardable(k) and (d or ingles) then rawset(t, k, v) end
			return v
		end
		-- 1.9.0 (textos, 5): en inglés cada módulo trae solo su M.EN; un texto que otro módulo ya traduce
		-- («Consejos» en la página de Lya, que Mazmorras traduce) salía en español. Se busca en los demás.
		if ingles and guardable(k) then
			for i = 1, #inglesas do
				local o = inglesas[i]
				local w
				if o ~= en then w = o[k] end
				if type(w) == "string" then rawset(t, k, w) return w end
			end
		end
		return sinContexto(k)
	end })
end

-- 1.7.2: un texto de cualquier módulo en tu idioma, por su clave en español (el índice de ajustes del buscador).
function N.TextoDe(k)
	if N.espanol or type(k) ~= "string" then return sinContexto(k) end
	local d = diccionario()
	local v = d and d[k]
	for i = 1, v == nil and #inglesas or 0 do
		v = inglesas[i][k]
		if v ~= nil then break end
	end
	return v or sinContexto(k)
end

-- Un texto suelto que trae su versión en español y en inglés (por ejemplo,
-- los consejos de Mazmorras): devuelve el del idioma del cliente.
function N.Traducir(es, en)
	if N.espanol then return es end
	local d = diccionario()
	return (d and d[es]) or en or es
end

---------------------------------------------------------------------------
-- Módulos: cada uno es una página de la ventana de Alfa (la de opciones de
-- Polestar), con su ícono, su orden y su vista propia.
-- spec = {
--   id = "bolsas",            -- clave estable: página, ajustes y comandos
--   nombre = "Bolsas",        -- título visible
--   icono = "icon-collect",   -- nombre de un .tga de Alfa/Media/UI
--   orden = 40,               -- posición en la barra lateral
--   subtitulo = "...",        -- una línea bajo el título
--   ajustes = { ... },        -- valores por omisión (N.Fabrica)
--   construir = function(view) end,  -- arma la vista la primera vez
--   controles = { ... },      -- opcional: controles estándar de N.Pagina
--   comando = "bolsas",       -- opcional: /alfa bolsas abre la página
--   alComando = function(resto) end, -- opcional (1.1.9): /alfa bolsas <algo>
--                             -- llama aquí con "<algo>"; sin nada, abre la página
-- }
---------------------------------------------------------------------------
N.modulos = {}
local porId = {}

function N.Modulo(spec)
	assert(type(spec) == "table" and type(spec.id) == "string", "Modulo: falta id")
	assert(not porId[spec.id], "Modulo: id repetido " .. spec.id)
	porId[spec.id] = spec
	N.modulos[#N.modulos + 1] = spec
	if spec.ajustes then N.Fabrica(spec.id, spec.ajustes) end
	local ok, err = N.Pagina({
		page = spec.nombre, key = spec.id, icon = spec.icono, order = spec.orden,
		-- 1.7.0 (E5): la vista sabe de qué página es (N.Uso cuenta sus botones).
		subtitle = spec.subtitulo, controls = spec.controles or {},
		custom = spec.construir and function(view, ...)
			if N.Uso then N.Uso.Vigilar(view, spec.id) end
			return spec.construir(view, ...)
		end,
		seccion = spec.seccion, -- hoy, aventura, personaje, mundo, oficios, manada o ajustes (docs/INTERFAZ.md)
		-- 1.3.2: { texto = fn(etiquetas) -> el aviso de «Restablecer página», fn = lo que además vuelve }
		restablecer = spec.restablecer,
		dot = spec.dot, -- 1.3.3: fn() -> true: un punto en la página (algo nuevo sin ver)
	})
	if not ok then N.Error(err) end
	if spec.comando then
		N.Comando(spec.comando, function(resto)
			if type(spec.alComando) == "function" and type(resto) == "string" and resto ~= "" then
				return spec.alComando(resto)
			end
			N.Abrir(spec.id)
		end, spec.subtitulo)
	end
	N.Emitir("ALFA_MODULO", spec)
	return spec
end

function N.ModuloPorId(id) return porId[id] end
function N.Abrir(id) N.Emitir("SHOW_OPTIONS", id) end

---------------------------------------------------------------------------
-- El idioma de Alfa (src/Alfa_Idioma) y la bienvenida obligatoria
---------------------------------------------------------------------------
-- -> true si hace falta /reload para verlo. loc nil: el idioma del juego.
function N.PonerIdioma(loc)
	if type(AlfaPonerIdioma) ~= "function" then return false end
	return AlfaPonerIdioma(loc) and true or false
end
function N.Idiomas() return AlfaIdiomas or { { N.locale, N.locale } } end

---------------------------------------------------------------------------
-- Empezar una ruta o seguir algo desde una ventana de Alfa ("Seguir",
-- "Guíame", "Llévame"...): se cierran las ventanas de Alfa que tapan la
-- pantalla y queda la de seguimiento con la flecha hacia el objetivo.
-- Se llama desde el clic del jugador, nunca por un avance automático.
---------------------------------------------------------------------------
local TAPAN = { "AlfaEnciclopediaVentana", "AlfaAsistente", "AlfaBiblioteca", "AlfaCamino",
	"AlfaRutaTexto", "AlfaMundoMapa" }
-- (1.5.0: cuántas veces se pidió abrir la ventana de Alfa; si la abriste otra vez
-- entre el clic y el cierre, ya no se cierra: es lo que estás viendo ahora)
local aperturas, ultimaApertura = 0, -1
if N.Escuchar then N.Escuchar("SHOW_OPTIONS", function() aperturas, ultimaApertura = aperturas + 1, GetTime and GetTime() or 0 end) end
-- 1.7.0: desde = cuándo lo pidió el jugador (GetTime), si Alfa tardó en pensarlo: la ventana que abrió
-- mientras tanto (v.alfaAbierta, Kit/Ventanas.lua) es lo que está viendo, y se queda.
-- 1.7.9 (27): sinRecuadro = el recuadro se queda como está (lo cerraste tú: elegir una misión solo cambia la flecha).
function N.EmpezarRuta(desde, sinRecuadro)
	if N.PonerAjuste and not sinRecuadro then N.PonerAjuste("ui.shown", true) end
	local pedida = aperturas
	local function cerrar()
		-- 1.5.0: la ventana de Alfa (N.Ventana); la biblioteca de guías va en TAPAN.
		if aperturas == pedida and not (desde and ultimaApertura > desde) then N.CerrarVentana() end
		for _, nombre in ipairs(TAPAN) do
			local f = rawget(_G, nombre)
			local nueva = desde and f and type(f.alfaAbierta) == "number" and f.alfaAbierta > desde
			if f and f.IsShown and f:IsShown() and not nueva then f:Hide() end
		end
		-- Y cualquier otra ventana del Kit que tape (Kit/Ventanas.lua): así
		-- una ventana nueva no tiene que anotarse en TAPAN.
		local K = N.Kit
		if K and K.CerrarLasQueTapan then pcall(K.CerrarLasQueTapan, desde) end
	end
	-- en el siguiente cuadro: no cerrar la ventana a mitad de su propio clic
	N.Despues(0, cerrar)
end

-- Mientras falte terminar la bienvenida (Alfa_Bienvenida), Alfa no se usa:
-- abrir cualquier ventana suya abre la bienvenida. Los módulos que abren una
-- ventana sin pasar por el motor preguntan antes con N.Permitido().
local function pendiente()
	local B = rawget(_G, "AlfaBienvenida")
	if not (B and type(B.Pendiente) == "function") then return false end
	local ok, si = pcall(B.Pendiente)
	return ok and si == true
end
function N.Permitido()
	if not pendiente() then return true end
	local B = rawget(_G, "AlfaBienvenida")
	if B and type(B.Abrir) == "function" then pcall(B.Abrir) end
	return false
end
do
	-- Reportar un problema (y copiar su texto o la invitación al Discord)
	-- sigue abierto aunque falte la configuración: quien se atora en ella
	-- tiene que poder decirlo.
	local SIEMPRE = { SHOW_REPORT = true, SHOW_COPY = true, SHOW_DISCORD = true }
	N.PonerPuerta(function(msg)
		if SIEMPRE[msg] then return false end
		return not N.Permitido()
	end)
	-- "Reportar un problema" del motor (botón del bicho, menú del minimapa,
	-- /alfa report) abre el reporte de Alfa (Alfa_Manada: va al buzón privado
	-- del Discord de La Jauría); sin ese módulo, sigue el del motor.
	N.Desviar("SHOW_REPORT", function()
		local R = rawget(_G, "AlfaReporte")
		if not (R and type(R.Abrir) == "function") then return false end
		local ok = pcall(R.Abrir, "error")
		return ok
	end)
end

-- Ancho útil de una página de la ventana de Alfa.
function N.AnchoPagina()
	local O = N.Ventana
	local win = O and O.frame
	local w = win and win.BodyWidth
	return type(w) == "number" and w or 874
end

-- Alto visible de una página (sin desplazarla): para las plantillas que
-- llenan la página (lista con ficha, asistente).
function N.AltoPagina()
	local O = N.Ventana
	local win = O and O.frame
	local h = win and win.psViewH
	return type(h) == "number" and h or 470
end

-- Margen a los lados de una página (el contenido empieza ahí).
-- 1.5.0: medido en la propia ventana (el cuerpo es el ancho útil más un margen a cada lado).
function N.MargenPagina()
	local O = N.Ventana
	local win = type(O) == "table" and O.frame
	local cuerpo, util = win and win.Body, win and win.BodyWidth
	if type(cuerpo) == "table" and type(cuerpo.GetWidth) == "function" and type(util) == "number" then
		local p = (cuerpo:GetWidth() - util) / 2
		if p > 0 and p < 200 then return p end
	end
	return 32
end

-- 1.5.0: el alto del contenido de la ventana de Alfa y su barra (lo que antes
-- hacía la interfaz del motor): el área desplazable toma el alto nuevo y la
-- barra se acomoda con su propio OnSizeChanged.
local function medirCuerpo(win, h)
	local sf = type(win) == "table" and win.Scroll
	if type(sf) ~= "table" then return end
	h = h > 1 and h or 1
	sf.psSized = true
	sf.psContent = h
	if type(win.psViewH) == "number" then sf.psView = win.psViewH end
	if sf.Child and sf.Child.SetHeight then sf.Child:SetHeight(h) end
	if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
	local acomodar = sf.GetScript and sf:GetScript("OnSizeChanged")
	if type(acomodar) == "function" then pcall(acomodar, sf) end
end
local function desplazar(win, y)
	local sf = type(win) == "table" and win.Scroll
	if type(sf) ~= "table" or type(sf.SetVerticalScroll) ~= "function" then return end
	sf:SetVerticalScroll(y > 0 and y or 0)
	local acomodar = sf.GetScript and sf:GetScript("OnSizeChanged")
	if type(acomodar) == "function" then pcall(acomodar, sf) end
end
N.MedirCuerpoVentana = medirCuerpo

-- Mide otra vez una página que está a la vista (cambió algo) y ajusta el
-- desplazamiento de la ventana.
function N.RehacerPagina(view)
	-- 1.3.6: sucia antes de ver si se ve: si cambió algo con la página oculta,
	-- se llena otra vez al volver (K.EnPagina reusa las páginas limpias).
	if type(view) == "table" then view.alfaSucio = true end
	if not (view and view.Refresh and view.IsVisible and view:IsVisible()) then return end
	-- 1.7.2: a medio armar (UI/Options.lua, O.Select por partes) no se llena encima: se apunta y se hace al acabar.
	if view.alfaArmando then view.alfaOtraVez = true return end
	local h = view.Refresh()
	if type(h) ~= "number" then return end
	view:SetHeight(h)
	local O = N.Ventana
	if O and O.frame then medirCuerpo(O.frame, h) end
end

-- La página `id`, si está a la vista: se vuelve a medir y dibujar (1.1.9: así
-- un módulo no toca las piezas internas de la ventana). arriba: vuelve al
-- principio de la página. -> true si estaba a la vista.
function N.Repintar(id, arriba)
	local O = N.Ventana
	if not (O and type(O.Views) == "function") then return false end
	local hubo = false
	for _, v in ipairs(O.Views(id)) do
		-- 1.3.6: las ocultas también quedan sucias (se llenan al volver a ellas).
		if type(v) == "table" then v.alfaSucio = true end
		if v.IsVisible and v:IsVisible() then
			N.RehacerPagina(v)
			hubo = true
		end
	end
	if hubo and arriba then N.SubirPagina() end
	return hubo
end

-- La ventana de Alfa vuelve al principio de la página que muestra.
function N.SubirPagina()
	local O = N.Ventana
	local win = O and O.frame
	if win then desplazar(win, 0) end
end

-- Cierra la ventana de Alfa (si está abierta).
function N.CerrarVentana()
	local O = N.Ventana
	local win = type(O) == "table" and O.frame
	if type(win) == "table" and type(win.Hide) == "function" then win:Hide() end
end

-- Una ventana o un aviso del motor que toma un módulo de Alfa (docs/KIT.md,
-- "Reemplazos"): desde ese momento el motor llama a fn(pedido) en lugar de
-- mostrar la suya. visible(): opcional, si tu ventana está a la vista.
-- -> true | false, por qué
-- 1.5.0: la lista es de Alfa (N.Reemplazo, N.ReemplazoVisible). Mientras el
-- motor viva, se le pasa por la base (AlfaBase.Reemplazar, del puente); sin
-- él, los mensajes que abren ventanas (SHOW_*) se desvían aquí mismo.
local reemplazos = {} -- clave -> { fn, visible }
local MENSAJES_REEMPLAZO = {
	SHOW_PICKER = { SHOW_PICKER = function() return {} end, TOGGLE_PICKER = function() return { alternar = true } end },
	SHOW_LOOKUP = { SHOW_LOOKUP = function(q, k, id) return { buscar = q, tipo = k, id = id } end },
	SHOW_DUNGEON = { SHOW_DUNGEON = function(key) return { mazmorra = key } end },
	SHOW_TALENTS = { SHOW_TALENTS = function() return {} end },
	SHOW_RARES = { SHOW_RARES = function(kind, id) return { tipo = kind, id = id } end },
	SHOW_ALTS = { SHOW_ALTS = function() return {} end },
	SHOW_IMPORT = { SHOW_IMPORT = function() return {} end },
	SHOW_WELCOME = { SHOW_WELCOME = function() return { motivo = "asked", Listo = function() N.Emitir("WELCOME_CLOSED") end } end },
	SHOW_WHATSNEW = { SHOW_WHATSNEW = function() return { motivo = "asked" } end },
}
function N.Reemplazar(clave, fn, visible)
	if type(clave) ~= "string" then return false, "Reemplazar: falta la clave" end
	if fn ~= nil and type(fn) ~= "function" then return false, "Reemplazar: fn debe ser una funcion (o nil)" end
	if visible ~= nil and type(visible) ~= "function" then return false, "Reemplazar: visible debe ser una funcion (o nil)" end
	reemplazos[clave] = fn and { fn = fn, visible = visible } or nil
	local delMotor = type(B) == "table" and B.Reemplazar
	if type(delMotor) == "function" then
		local ok, bien, porque = pcall(delMotor, clave, fn, visible)
		if ok and bien then return true end
		if not MENSAJES_REEMPLAZO[clave] then return ok and bien or false, porque end
	end
	for msg, armar in pairs(MENSAJES_REEMPLAZO[clave] or {}) do
		N.Desviar(msg, fn and function(...)
			local ok = pcall(fn, armar(...))
			return ok
		end or nil)
	end
	return true
end
function N.Reemplazo(clave)
	local r = reemplazos[clave]
	return r and r.fn or nil
end
function N.ReemplazoVisible(clave)
	local r = reemplazos[clave]
	if not r then return nil end
	if not r.visible then return false end
	local ok, v = pcall(r.visible)
	return ok and v and true or false
end

-- Dentro de una página propia (construir), dibuja controles estándar del motor
-- (toggle, slider, dropdown, button, binding; los mismos de A.RegisterOptions)
-- desde la altura y. Devuelve la nueva altura. Los controles con `key` leen y
-- guardan "id.clave" en los ajustes, como los de cualquier página del motor.
function N.FilasDeAjustes(view, controles, y)
	local O = N.Ventana
	if not (O and O.Rows) then return y end
	view.alfaFilas = view.alfaFilas or {}
	return O.Rows(view, controles, y, view.alfaFilas)
end

-- Ajustes del módulo, guardados en AlfaDB.settings[id].
-- 1.4.7 (O10): la ruta "id.clave" se arma una sola vez (antes, un texto nuevo
-- en cada lectura: N.Get se llama miles de veces por minuto).
local rutas = {}
local function ruta(id, clave)
	local r = rutas[id]
	if not r then r = {} rutas[id] = r end
	local s = r[clave]
	if not s then s = id .. "." .. clave r[clave] = s end
	return s
end
N.RutaAjuste = ruta
function N.Get(id, clave) return N.Ajuste(ruta(id, clave)) end
function N.Set(id, clave, valor) N.PonerAjuste(ruta(id, clave), valor) end

-- Datos propios del módulo que no son ajustes (historiales, precios, etc.):
-- AlfaNucleoDB[id] para la cuenta y AlfaNucleoCharDB[id] para el personaje.
-- Se leen siempre por aquí: el juego puede devolverlas en nil al arrancar.
function N.Datos(id)
	AlfaNucleoDB = type(AlfaNucleoDB) == "table" and AlfaNucleoDB or {}
	AlfaNucleoDB[id] = type(AlfaNucleoDB[id]) == "table" and AlfaNucleoDB[id] or {}
	return AlfaNucleoDB[id]
end

---------------------------------------------------------------------------
-- 1.4.8 (R7): reparar datos guardados de tipo equivocado. Un archivo de
-- SavedVariables editado a mano, cortado o de una versión vieja puede traer
-- un texto donde iba un número, o un número donde iba una tabla, y el módulo
-- tronaba al leerlo. N.Forma(t, plantilla) deja t con la forma de la plantilla:
--   plantilla = { veces = 0, nombre = "", prendido = false, lista = {},
--                 opciones = { tam = 1 } }
--   - un campo con otro tipo (o NaN) vuelve al de la plantilla; uno que falta, también;
--   - una tabla vacía en la plantilla = «una tabla, con lo que sea adentro»;
--   - una tabla con campos = se repara por dentro (sin límite de hondura);
--   - lo que la plantilla no nombra se deja como está.
-- Los valores de la plantilla se copian (nunca se comparte su tabla).
-- -> t (o una tabla nueva si t no era tabla), cuántos campos se arreglaron
---------------------------------------------------------------------------
local function copiaHonda(v)
	if type(v) ~= "table" then return v end
	local c = {}
	for k, x in pairs(v) do c[k] = copiaHonda(x) end
	return c
end
local function forma(t, plantilla, hondo)
	local n = 0
	if type(t) ~= "table" then t, n = {}, 1 end
	if type(plantilla) ~= "table" or hondo > 20 then return t, n end
	for k, def in pairs(plantilla) do
		local v = t[k]
		local tv, td = type(v), type(def)
		if tv ~= td or (tv == "number" and v ~= v) then
			t[k] = copiaHonda(def)
			n = n + 1
		elseif td == "table" and next(def) ~= nil then
			local _, m = forma(v, def, hondo + 1)
			n = n + m
		end
	end
	return t, n
end
function N.Forma(t, plantilla) return forma(t, plantilla, 0) end

-- N.Datos(id, plantilla): con plantilla, los datos ya vienen reparados (N.Forma).
local datosBase = N.Datos
function N.Datos(id, plantilla)
	local d = datosBase(id)
	if type(plantilla) == "table" then forma(d, plantilla, 0) end
	return d
end

function N.DatosPersonaje(id, plantilla)
	if type(plantilla) == "table" then
		local d = N.DatosPersonaje(id)
		forma(d, plantilla, 0)
		return d
	end
	AlfaNucleoCharDB = type(AlfaNucleoCharDB) == "table" and AlfaNucleoCharDB or {}
	AlfaNucleoCharDB[id] = type(AlfaNucleoCharDB[id]) == "table" and AlfaNucleoCharDB[id] or {}
	return AlfaNucleoCharDB[id]
end

-- 1.3.7: tu reino. Desde el 20/11/2026 Forever da GetRealmName() vacío, y
-- Bolsas y Comercio (que guardan por «Nombre-Reino») empezaban otro registro
-- del mismo personaje («Toxic-», «?-Alliance»). De dónde sale, en orden:
--   1. el juego (se recuerda en AlfaNucleoCharDB.reino: es de este personaje);
--   2. lo que el juego le dio antes a este mismo personaje (AlfaNucleoCharDB);
--   3. una suposición: el único registro de Bolsas con tu nombre, tu clase y
--      tu facción (y no más nivel que tú). Si hay dos o más, no se supone.
-- El reino de la cuenta (AlfaNucleoDB.reino, el último visto) no sirve para
-- saber quién eres: puede ser de otro personaje. Lo seguro (1 y 2) se guarda
-- para toda la sesión; la suposición (3) se busca una sola vez y nunca se
-- guarda como certeza.
-- normalizado: sin espacios ni guiones (GetNormalizedRealmName).
-- -> el nombre (o nil si no se sabe), seguro (true si vino de 1 o 2)
local reinoSesion        -- { nombre, normal } seguro
local reinoGuardado      -- ya se escribió en AlfaNucleoCharDB
local reinoSupuesto      -- { nombre, normal } | false (se buscó y no hubo una sola)

local function sinSeparar(t) return (t:gsub("[%s%-]", "")) end

local function leerReinoJuego(fn)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn)
	if ok and type(v) == "string" and not esSecreto(v) and v ~= "" then return v end
	return nil
end

local function leerJugador(fn, i)
	if type(fn) ~= "function" then return nil end
	local r = { pcall(fn, "player") }
	if not r[1] then return nil end
	local v = r[(i or 1) + 1]
	if esSecreto(v) then return nil end
	return v
end

-- La suposición (3). -> { nombre, normal } | false (no hubo una sola), o nil
-- si todavía no se puede buscar (las guardadas o tus datos no han llegado).
local function suponerReino()
	local db = type(AlfaNucleoDB) == "table" and AlfaNucleoDB
	local lista = db and type(db.bolsas) == "table" and type(db.bolsas.personajes) == "table" and db.bolsas.personajes
	if not lista or type(AlfaNucleoCharDB) ~= "table" then return nil end
	local yo = leerJugador(UnitName)
	local clase = leerJugador(UnitClass, 2)
	local faccion = leerJugador(UnitFactionGroup)
	local nivel = leerJugador(UnitLevel)
	if type(yo) ~= "string" or yo == "" or type(clase) ~= "string" or type(faccion) ~= "string"
		or type(nivel) ~= "number" or nivel < 1 then
		return nil
	end
	local hallado, cuantos, vistos = nil, 0, {}
	for _, r in pairs(lista) do
		if type(r) == "table" and r.nombre == yo and type(r.reino) == "string" and r.reino ~= "" then
			-- (cada reino con alguien de tu nombre cuenta, aunque no se parezca:
			-- con dos «Toxic» en dos reinos no se supone ninguno)
			local s = sinSeparar(r.reino)
			if not vistos[s] then
				vistos[s] = true
				cuantos = cuantos + 1
				if (r.clase == nil or r.clase == clase) and (r.faccion == nil or r.faccion == faccion)
					and (tonumber(r.nivel) or 0) <= nivel then
					hallado = r.reino
				end
			end
		end
	end
	if cuantos ~= 1 or not hallado then return false end
	return { nombre = hallado, normal = sinSeparar(hallado) }
end

function N.Reino(normalizado)
	if not reinoSesion then
		local nombre = leerReinoJuego(GetRealmName)
		if nombre then
			reinoSesion = { nombre = nombre, normal = leerReinoJuego(GetNormalizedRealmName) or sinSeparar(nombre) }
		else
			local d = type(AlfaNucleoCharDB) == "table" and type(AlfaNucleoCharDB.reino) == "table" and AlfaNucleoCharDB.reino
			if d and type(d.nombre) == "string" and d.nombre ~= "" then
				reinoSesion = { nombre = d.nombre, normal = type(d.normal) == "string" and d.normal ~= "" and d.normal or sinSeparar(d.nombre) }
				reinoGuardado = true
			end
		end
	end
	if reinoSesion then
		-- (las guardadas pueden llegar después de la primera consulta)
		if not reinoGuardado and type(AlfaNucleoCharDB) == "table" then
			reinoGuardado = true
			local d = N.DatosPersonaje("reino")
			d.nombre, d.normal = reinoSesion.nombre, reinoSesion.normal
			local c = N.Datos("reino")
			c.nombre, c.normal = reinoSesion.nombre, reinoSesion.normal
		end
		return normalizado and reinoSesion.normal or reinoSesion.nombre, true
	end
	if reinoSupuesto == nil then reinoSupuesto = suponerReino() end
	if reinoSupuesto then return normalizado and reinoSupuesto.normal or reinoSupuesto.nombre, false end
	return nil, false
end

-- Para el banco de pruebas (y por si cambias de personaje sin recargar):
-- olvida lo que se supo del reino en esta sesión.
function N.ReinoOlvidar()
	reinoSesion, reinoGuardado, reinoSupuesto = nil, nil, nil
end

---------------------------------------------------------------------------
-- Utilidades comunes
---------------------------------------------------------------------------
-- 1.3.3: mientras se entra al juego (Entrada.lua) no escribe en el chat: lo
-- guarda para Hoy y Lya. Los errores no pasan por aquí (geterrorhandler).
function N.Imprimir(...)
	if N.Entrando and N.Entrando() and N.GuardarAlEntrar then
		local partes = {}
		for i = 1, select("#", ...) do partes[i] = tostring((select(i, ...))) end
		local t = table.concat(partes, " ")
		N.GuardarAlEntrar({ id = "chat:" .. t, texto = t, icono = "ic-info", origen = "chat" })
		return
	end
	-- 1.3.8: lo mismo que acaba de salir (en el chat, un aviso o Lya) no se
	-- escribe otra vez, salvo lo que pediste tú.
	if N.Visto and select("#", ...) > 0 then
		local partes = {}
		for i = 1, select("#", ...) do
			local v = (select(i, ...))
			if N.Secreto and N.Secreto(v) then partes = nil break end
			partes[i] = tostring(v)
		end
		local t = partes and table.concat(partes, " ")
		if t then
			local pidio = N.PidioJugador and N.PidioJugador()
			if not pidio and N.YaSeVio and N.YaSeVio(t, 10) then return end
			N.Visto(t, "chat")
			-- 1.4.1 (homologar): la respuesta a un botón de una ventana de Alfa
			-- sale como aviso, junto a la ventana, como en el resto de Alfa (antes
			-- unas salían abajo en el chat y otras en un aviso). Lo de /alfa,
			-- en el chat.
			local K = N.Kit
			if N.RespuestaDeClic and N.RespuestaDeClic() and K and K.Aviso then
				local ok = K.Aviso({ titulo = "Alfa", texto = t, icono = "ic-info", duracion = 6, lya = false, pedido = true })
				if ok then return end
			end
		end
	end
	N.Escribir(...)
end

-- 123456 cobre -> "12 34 56" con el ícono de cada moneda y los colores del
-- juego. Las monedas siguen el estilo de Alfa: en Alfa y Cristal, las propias
-- (Media/moneda-<metal>-<estilo>, tools/monedas.py); en Clásico WoW, las del
-- juego. N.DineroTexto da "12o 34p 56c" sin íconos, para textos que se copian
-- (una caja de texto muestra los códigos de los íconos tal cual).
-- 1.5.0 (C75): las letras del dinero en tu idioma. Las del juego (GOLD_AMOUNT_SYMBOL...)
-- cuando el idioma de Alfa es el del juego; si no (o sin ellas), las de cada idioma.
local LETRAS_IDIOMA = {
	esMX = { "o", "p", "c" }, esES = { "o", "p", "c" }, ptBR = { "o", "p", "c" },
	deDE = { "g", "s", "k" }, frFR = { "po", "pa", "pc" }, ruRU = { "з", "с", "м" },
	zhCN = { "金", "银", "铜" }, zhTW = { "金", "銀", "銅" },
}
local function letrasDinero()
	local loc = N.locale or "enUS"
	local real = rawget(_G, "GetLocale")
	local okR, delJuego = false, nil
	if type(real) == "function" then okR, delJuego = pcall(real) end
	if okR and delJuego == loc then
		local g, s, c = rawget(_G, "GOLD_AMOUNT_SYMBOL"), rawget(_G, "SILVER_AMOUNT_SYMBOL"), rawget(_G, "COPPER_AMOUNT_SYMBOL")
		if type(g) == "string" and g ~= "" and type(s) == "string" and s ~= "" and type(c) == "string" and c ~= "" then return { g, s, c } end
	end
	return LETRAS_IDIOMA[loc] or { "g", "s", "c" }
end
N.LetrasDinero = letrasDinero
local COLOR = { "|cffffd700", "|cffc7c7cf", "|cffeda55f" }
local METAL = { "oro", "plata", "cobre" }
local DEL_JUEGO = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
local PROPIAS = "Interface\\AddOns\\Alfa_Nucleo\\Media\\moneda-%s-%s"

local function iconoMoneda(i)
	local K = N.Kit
	local estilo = K and K.Estilo and K.Estilo() or "alfa"
	local ruta = estilo == "clasico" and DEL_JUEGO[i] or PROPIAS:format(METAL[i], estilo == "cristal" and "cristal" or "alfa")
	return "|T" .. ruta .. ":0:0:1:0|t"
end

-- 1.3.9 (66): un número con su separador de miles, el de tu idioma:
-- 12,345 (español de México, inglés, coreano, chino), 12.345 (alemán,
-- portugués) o 12 345 (francés, ruso; con un espacio que no se parte).
local MILES = { deDE = ".", ptBR = ".", esES = ".", frFR = "\194\160", ruRU = "\194\160" }
function N.Numero(n)
	n = tonumber(n)
	if not n then return "" end
	local signo = n < 0 and "-" or ""
	-- 1.4.7 (C61): primero se redondea a un decimal (12.97 da «13», no «12.0»).
	n = math.floor(math.abs(n) * 10 + 0.5) / 10
	if n == 0 then signo = "" end
	local entero = math.floor(n)
	local resto = n - entero
	local s = tostring(entero)
	if #s > 3 then
		local sep = MILES[N.locale or ""] or ","
		-- (al revés por bytes: una marca de un byte y luego el separador)
		s = s:reverse():gsub("(%d%d%d)", "%1\1"):reverse():gsub("^\1", "")
		s = s:gsub("\1", sep)
	end
	if resto > 0.05 then
		local dec = MILES[N.locale or ""] and "," or "."
		s = s .. dec .. tostring(math.floor(resto * 10 + 0.5) % 10)
	end
	return signo .. s
end

local function dinero(cobre, corto, conIconos)
	cobre = math.floor(tonumber(cobre) or 0)
	local signo = cobre < 0 and "-" or ""
	cobre = math.abs(cobre)
	local valores = { math.floor(cobre / 10000), math.floor(cobre / 100) % 100, cobre % 100 }
	local partes = {}
	local function poner(i)
		local marca = conIconos and iconoMoneda(i) or letrasDinero()[i]
		partes[#partes + 1] = COLOR[i] .. (i == 1 and N.Numero(valores[i]) or valores[i]) .. "|r" .. marca
	end
	local o, p, c = valores[1], valores[2], valores[3]
	if o > 0 then poner(1) end
	if p > 0 and not (corto and o >= 100) then poner(2) end
	if (c > 0 and not (corto and o > 0)) or #partes == 0 then poner(3) end
	return signo .. table.concat(partes, " ")
end

function N.Dinero(cobre, corto) return dinero(cobre, corto, true) end
function N.DineroTexto(cobre, corto) return dinero(cobre, corto, false) end

-- Un número con su palabra en singular o plural (1.3.7): N.Plural(1, L["%d misión"], L["%d misiones"])
-- -> "1 misión"; con 0 o 2+ -> "3 misiones". Las dos formas son claves de texto completas
-- (con su %d), así cada idioma las traduce enteras. Sin %d, el número va delante.
-- 1.4.9 (C63): con la regla de cada idioma. En francés 0 y 1 van en singular
-- («0 quête»); en ruso hay tres formas: la traducción de `varios` puede traer
-- las dos de plural separadas por «||» («%d задания||%d заданий»: 2-4 y 5+);
-- con una sola, vale para las dos. En los demás, solo el 1 es singular.
--   N.FormaPlural(n [, idioma]) -> 1 (singular), 2 (pocos, ruso) o 3 (varios)
local function formaPlural(n, idioma)
	n = math.abs(math.floor(tonumber(n) or 0))
	idioma = idioma or N.locale
	if idioma == "frFR" then return n <= 1 and 1 or 3 end
	if idioma == "ruRU" then
		local d, c = n % 10, n % 100
		if d == 1 and c ~= 11 then return 1 end
		if d >= 2 and d <= 4 and (c < 12 or c > 14) then return 2 end
		return 3
	end
	return n == 1 and 1 or 3
end
N.FormaPlural = formaPlural
function N.Plural(n, uno, varios, idioma)
	n = tonumber(n) or 0
	local forma = formaPlural(n, idioma)
	local f = (forma == 1) and uno or (varios or uno)
	if type(f) == "string" and f:find("||", 1, true) then
		local pocos, muchos = f:match("^(.-)||(.*)$")
		f = (forma == 2) and pocos or muchos
	end
	if type(f) ~= "string" then return tostring(n) end
	if f:find("%%[ds]") then return (f:gsub("%%d", tostring(n), 1):gsub("%%s", tostring(n), 1)) end
	return n .. " " .. f
end

-- 1.4.9 (C64): el nivel más alto de tu personaje (60 en Forever hoy; si el
-- juego sube el tope, Alfa lo sigue sin cambiar nada).
function N.NivelMaximo()
	for _, nombre in ipairs({ "GetMaxLevelForPlayerExpansion", "GetMaxPlayerLevel" }) do
		local f = rawget(_G, nombre)
		if type(f) == "function" then
			local ok, v = pcall(f)
			v = ok and N.LeerNumero(v) or nil
			if v and v >= 10 and v <= 200 then return math.floor(v) end
		end
	end
	local m = tonumber(rawget(_G, "MAX_PLAYER_LEVEL"))
	if m and m >= 10 and m <= 200 then return math.floor(m) end
	return 60
end
-- ¿Ya estás en el nivel más alto? (con un nivel que no se puede leer: no)
function N.NivelTope(nivel)
	nivel = tonumber(nivel)
	if not nivel then
		local f = rawget(_G, "UnitLevel")
		if type(f) == "function" then
			local ok, v = pcall(f, "player")
			nivel = ok and N.LeerNumero(v) or nil
		end
	end
	return nivel ~= nil and nivel >= N.NivelMaximo()
end

-- Segundos -> "1 h 05 min" / "4 min 10 s".
-- 1.3.7: N.Duracion(seg, true) redondea al minuto (un estimado): "25 min",
-- "1 h 05 min"; menos de un minuto, "1 min".
-- 1.4.8 (C62): con los textos traducidos («%d Std.», «%d мин»...); antes
-- salía «h»/«min»/«s» en todos los idiomas.
local LD
local function Ldur()
	local K = N.Kit
	if K and K.L then return K.L end
	if not LD then LD = N.Textos(N.EN) end
	return LD
end
local function fmt(clave, ...)
	local f = Ldur()[clave]
	local ok, t = pcall(string.format, f, ...)
	if ok then return t end
	return clave:format(...) -- (una traducción con otros huecos no rompe nada)
end
function N.Duracion(seg, redondo)
	if redondo then
		local m = math.max(1, math.floor((tonumber(seg) or 0) / 60 + 0.5))
		seg = m * 60
		if m < 60 then return fmt("%d min", m) end
	end
	seg = math.max(0, math.floor(tonumber(seg) or 0))
	local h, m, s = math.floor(seg / 3600), math.floor(seg / 60) % 60, seg % 60
	-- 1.3.7: sin la parte en cero: «2 h», «15 min» (no «2 h 00 min»).
	if h > 0 then return m > 0 and fmt("%d h %02d min", h, m) or fmt("%d h", h) end
	if m > 0 then return s > 0 and fmt("%d min %02d s", m, s) or fmt("%d min", m) end
	return fmt("%d s", s)
end

-- Ejecuta fn cuando el jugador sale de combate (o ya, si no está en combate).
-- Para todo lo que toca marcos protegidos: nunca durante el combate.
-- N.FueraDeCombate(fn) o N.FueraDeCombate(clave, fn): con clave, lo que
-- espera con la misma clave se reemplaza (una sola vez al salir, con lo más
-- nuevo), en lugar de juntarse muchas copias durante un combate largo (1.2.0).
---------------------------------------------------------------------------
-- 1.4.7 (R2): correr con la pila del error. Un pcall pierde dónde fue el
-- error (el manejador del juego solo ve dónde se avisó); con xpcall la pila
-- se toma en el momento del error y viaja con él a N.AnotarError (Errores.lua
-- guarda 2-3 líneas de Alfa en e.pila).
--   N.Correr(fn, ...) -> ok, err   como pcall; si falla, avisa con su pila
--   N.AvisarError(err, pila)       al manejador del juego (y a Alfa), una vez
---------------------------------------------------------------------------
local pilaTomada
local function tomarPila(e)
	if debugstack then
		local ok, p = pcall(debugstack, 2, 14, 0)
		pilaTomada = ok and type(p) == "string" and p or nil
	end
	return e
end
function N.AvisarError(err, pila)
	if type(N.PasarError) == "function" then return N.PasarError(err, pila) end
	if geterrorhandler then pcall(geterrorhandler(), err) end
end
-- (sin un cierre nuevo por llamada: fn y sus argumentos van en una tabla que
-- se lee al empezar, así una llamada de adentro no estorba a la de afuera)
local cFn, cN, cArgs = nil, 0, {}
local unpack = unpack or table.unpack
local function llamarGuardado()
	local fn, n = cFn, cN
	if n == 0 then return fn() end
	return fn(unpack(cArgs, 1, n))
end
function N.Correr(fn, ...)
	local n = select("#", ...)
	cFn, cN = fn, n
	for i = 1, n do cArgs[i] = (select(i, ...)) end
	local ok, err = xpcall(llamarGuardado, tomarPila)
	for i = 1, n do cArgs[i] = nil end
	if not ok then
		local p = pilaTomada
		pilaTomada = nil
		N.AvisarError(err, p)
	end
	return ok, err
end

-- 1.4.8 (R10): al salir de combate lo pendiente se reparte en varios cuadros
-- (antes todo corría en el mismo: tras una pelea larga, un tirón). Cada cuadro
-- corre hasta POR_CUADRO cosas o PRESUPUESTO_MS; si vuelves a pelear a mitad,
-- lo que falta espera a la siguiente salida. El orden se respeta y una clave
-- que se vuelve a pedir fuera de combate quita su copia vieja de la espera.
local POR_CUADRO, PRESUPUESTO_MS = 20, 4
local pendientes = {}  -- { fn, clave } en orden (false = quitada)
local porClave = {}    -- clave -> su entrada en pendientes
local repartiendo = false
local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end
local function quitarPendiente(clave)
	local e = clave and porClave[clave]
	if not e then return end
	porClave[clave] = nil
	for i = 1, #pendientes do if pendientes[i] == e then pendientes[i] = false break end end
end
-- 1.7.8 (Toxic, en grupo: «Ajustes.lua:60: stack overflow» al terminar una pelea): fuera de pelea
-- fn corre al momento; si mientras corre se vuelve a pedir a sí misma (su «¿peleo?» dice que sí y
-- el candado ya no: el oyente de su módulo aún no se entera del fin de la pelea), ya no se anida:
-- espera en la cola y se reparte un momento después.
-- (sin pcall: el error sigue llegando a quien llamó, con su pila, y lo que fn devuelve también;
-- la marca guarda el cuadro, así un error a media corrida no la deja puesta para siempre)
-- 1.7.9 (lo medido en su juego el 14/12: cinco tirones de unos 600 ms al terminar la pelea, que el informe
-- cargó a «Nucleo.lua:966», el que reparte, y no a quien tardaba). Cinco cosas más:
--   1. lo que corre desde la cola también lleva su marca: si ahí se vuelve a pedir a sí mismo, no se anida;
--   2. lo que se vuelve a pedir mientras corre espera aparte (otraVez) CICLO_ESPERA y no vuelve a la cola de
--      este mismo cuadro (antes se repetía hasta 20 veces por cuadro si la bandera de su módulo se atoraba);
--   3. lo que se vuelve a pedir más de CICLO_TOPE veces sin una pelea en medio se suelta hasta la siguiente
--      pelea, anotado en silencio («/alfa errores»);
--   4. nada corre al momento con más de HONDO_TOPE corridas anidadas en el mismo cuadro (un cierre nuevo
--      sin clave que se pide a sí mismo ya no revienta la pila: espera como en el punto 2);
--   5. cada corrida de la cola se mide: el tirón dice «fuera de combate «clave»» (o el archivo que la pidió),
--      y lo que tardó LARGA_MS o más la vez pasada corre solo en su cuadro.
local corriendo = {} -- fn o clave -> GetTime() del cuadro en que corre
local CICLO_ESPERA, CICLO_TOPE, CICLO_VENTANA, HONDO_TOPE, LARGA_MS, CAUSA_MS = 0.5, 3, 10, 3, 16, 8
local otraVez = {}  -- { fn, clave } que se pidieron a sí mismos mientras corrían
local ciclos = {}   -- fn o clave -> { n, t }: veces seguidas que se volvió a pedir sin pelea
local soltadas = {} -- fn o clave -> true: ya no se encola hasta la siguiente pelea
local costo = {}    -- fn o clave -> ms de su última corrida desde la cola
local hondo, hondoEn = 0, nil
local repartir -- (abajo)
local function cuadro() return GetTime and GetTime() or 0 end
local function enCurso(k) return k ~= nil and corriendo[k] ~= nil and corriendo[k] == cuadro() end
local function soltar(k1, k2, ...)
	corriendo[k1] = nil
	if k2 then corriendo[k2] = nil end
	if hondo > 0 then hondo = hondo - 1 end
	return ...
end
local function correrAhora(clave, fn)
	local t = cuadro()
	-- (un error a media corrida no baja la cuenta: cada cuadro empieza de cero)
	if hondoEn ~= t then hondo, hondoEn = 0, t end
	hondo = hondo + 1
	corriendo[fn] = t
	if clave then corriendo[clave] = t end
	return soltar(fn, clave, fn())
end
-- «Rutas/RutaGrupo.lua:558»: quién pidió algo sin clave (solo al encolarlo, pocas veces)
local function quienPide()
	local f = rawget(_G, "debugstack")
	if type(f) ~= "function" then return nil end
	local ok, s = pcall(f, 2, 8, 0)
	if not (ok and type(s) == "string") then return nil end
	for mod, archivo, linea in s:gmatch("(Alfa[%w_]*)[/\\]([^%]:\"\n]+%.lua)[%]\"]*:(%d+)") do
		if not (mod == "Alfa_Nucleo" and archivo == "Nucleo.lua") then
			return (mod:gsub("^Alfa_", "")) .. "/" .. (archivo:gsub("\\", "/")) .. ":" .. linea
		end
	end
	return nil
end
local function pasarOtraVez()
	if #otraVez == 0 then return end
	local l = otraVez
	otraVez = {}
	for i = 1, #l do
		local e = l[i]
		quitarPendiente(e.clave)
		pendientes[#pendientes + 1] = e
		if e.clave then porClave[e.clave] = e end
	end
	repartir()
end
local function esperarOtraVez(clave, fn)
	local k = clave or fn
	if soltadas[k] then return end
	-- (seguidas: lo de hace más de CICLO_VENTANA s ya no cuenta)
	local c = ciclos[k]
	if not c or cuadro() - c.t > CICLO_VENTANA then c = { n = 0, t = cuadro() } ciclos[k] = c end
	c.n = c.n + 1
	if c.n > CICLO_TOPE then
		soltadas[k] = true
		quitarPendiente(clave)
		for i = #otraVez, 1, -1 do
			local e = otraVez[i]
			if e.fn == fn or (clave and e.clave == clave) then table.remove(otraVez, i) end
		end
		if N.AnotarSilencio then
			pcall(N.AnotarSilencio, "nucleo.cicloFueraDeCombate",
				"se volvía a pedir sin fin al terminar la pelea: " .. tostring(clave or quienPide() or "?"))
		end
		return
	end
	for i = 1, #otraVez do
		local e = otraVez[i]
		if e.fn == fn or (clave and e.clave == clave) then e.fn = fn return end
	end
	otraVez[#otraVez + 1] = { fn = fn, clave = clave, donde = not clave and quienPide() or nil }
	N.Una("nucleo.fueraDeCombate.ciclo", CICLO_ESPERA, pasarOtraVez)
end
function N.FueraDeCombate(a, b)
	local clave, fn = nil, a
	if type(a) == "string" then clave, fn = a, b end
	if type(fn) ~= "function" then return end
	if not enPelea() then
		if enCurso(fn) or enCurso(clave) or (hondoEn == cuadro() and hondo >= HONDO_TOPE) then
			-- (se pidió a sí misma mientras corría, o ya van muchas anidadas: espera un momento)
			return esperarOtraVez(clave, fn)
		end
		quitarPendiente(clave)
		return correrAhora(clave, fn)
	end
	if clave and porClave[clave] then
		porClave[clave].fn = fn
		return
	end
	-- La misma función ya en espera no se encola dos veces.
	for i = 1, #pendientes do local e = pendientes[i] if e and e.fn == fn then return end end
	local e = { fn = fn, clave = clave, donde = not clave and quienPide() or nil }
	pendientes[#pendientes + 1] = e
	if clave then porClave[clave] = e end
end
-- -> cuántas cosas esperan a que termine la pelea (para el banco y Diagnóstico)
function N.PendientesDeCombate()
	local n = 0
	for i = 1, #pendientes do if pendientes[i] then n = n + 1 end end
	return n
end
local reloj = rawget(_G, "debugprofilestop")
repartir = function()
	repartiendo = false
	if enPelea() then return end
	local t0 = type(reloj) == "function" and reloj() or nil
	-- 1.4.9 (O12): el presupuesto del cuadro es de todos (N.Tarea, Reloj.lua).
	local Tr = N.Tarea
	local tt = Tr and Tr.Abrir() or nil
	local hechas, peor, peorQuien = 0, 0, nil
	local function cerrar()
		if Tr then Tr.Cerrar(tt, peorQuien and ("fuera de combate «" .. peorQuien .. "»") or nil) end
	end
	while #pendientes > 0 do
		local e = pendientes[1]
		if not e then
			table.remove(pendientes, 1)
		else
			local k = e.clave or e.fn
			-- (lo que tardó mucho la vez pasada, solo en su cuadro)
			if hechas > 0 and (costo[k] or 0) >= LARGA_MS then break end
			table.remove(pendientes, 1)
			if e.clave and porClave[e.clave] == e then porClave[e.clave] = nil end
			local t = cuadro()
			corriendo[e.fn] = t
			if e.clave then corriendo[e.clave] = t end
			local t1 = t0 and reloj() or nil
			N.Correr(e.fn) -- 1.4.7 (R2): con su pila
			corriendo[e.fn] = nil
			if e.clave then corriendo[e.clave] = nil end
			if t1 then
				local d = reloj() - t1
				costo[k] = d
				local quien = e.clave or e.donde or "?"
				if d > peor then peor, peorQuien = d, quien end
				if d >= CAUSA_MS then
					local Me = N.Medidas
					if Me and Me.Causa then Me.Causa("fuera de combate " .. quien, d) end
				end
			end
			hechas = hechas + 1
			if enPelea() then cerrar() return end -- (lo que falta, a la próxima salida)
			if hechas >= POR_CUADRO or (t0 and reloj() - t0 >= PRESUPUESTO_MS) or (Tr and not Tr.Sigue(tt)) then break end
		end
	end
	cerrar()
	if #pendientes > 0 and not repartiendo then
		repartiendo = true
		N.Despues(0, repartir)
	end
end
N.Evento("PLAYER_REGEN_ENABLED", repartir)
-- (una pelea nueva: lo que se soltó por ciclo puede volver a pedirse)
N.Evento("PLAYER_REGEN_DISABLED", function()
	for k in pairs(ciclos) do ciclos[k] = nil end
	for k in pairs(soltadas) do soltadas[k] = nil end
end)

---------------------------------------------------------------------------
-- 1.6.2: Alfa se destraba solo (bug de Toxic: «de vez en cuando el mapa o las bolsas dejan de funcionar, sin
-- avisar; tengo que desactivarlo y volverlo a activar»). Varias piezas esperan el fin de la pelea
-- (PLAYER_REGEN_ENABLED) para seguir: la cola de N.FueraDeCombate, las bolsas del juego que se prestan en la
-- pelea, el terreno y los pines del mapa. Si ese aviso no llega (una pantalla de carga en plena pelea, un
-- /reload, la muerte), se quedaban esperando hasta recargar. Ahora, fuera de pelea, se revisa cada 2 s:
--   N.Destrabar(clave, atorado, arreglar)   atorado() -> bool; si sigue atorado dos revisiones seguidas
--                                           (2-4 s fuera de pelea), arreglar() y se anota en «/alfa errores»
--                                           (Fallas en silencio, «destrabado: clave»), para saber cuál fue.
--   N.Destrabados() -> { [clave] = veces }  (para el banco)
-- También al terminar cada pantalla de carga.
---------------------------------------------------------------------------
local destrabes, vistosAtorados, destrabados = {}, {}, {}
function N.Destrabar(clave, atorado, arreglar)
	if type(clave) ~= "string" or type(atorado) ~= "function" or type(arreglar) ~= "function" then return end
	destrabes[#destrabes + 1] = { clave = clave, atorado = atorado, arreglar = arreglar }
end
function N.Destrabados() return destrabados end
function N.RevisarAtorados()
	if enPelea() then
		for k in pairs(vistosAtorados) do vistosAtorados[k] = nil end
		return
	end
	for i = 1, #destrabes do
		local d = destrabes[i]
		local ok, si = pcall(d.atorado)
		if ok and si then
			if vistosAtorados[d.clave] then
				vistosAtorados[d.clave] = nil
				destrabados[d.clave] = (destrabados[d.clave] or 0) + 1
				N.Correr(d.arreglar)
				-- (1.7.9, 12: un aviso del sistema, no una falla: su propia lista en /alfa errores)
				local anotar = N.AnotarSistema or N.AnotarSilencio
				if anotar then pcall(anotar, "destrabado: " .. d.clave, "Alfa lo destrabó solo") end
			else
				vistosAtorados[d.clave] = true
			end
		else
			vistosAtorados[d.clave] = nil
		end
	end
end
-- (la cola de esta misma página)
N.Destrabar("nucleo.fueraDeCombate", function() return N.PendientesDeCombate() > 0 and not repartiendo end, repartir)
N.Evento("PLAYER_LOGIN", function()
	if N.Cada then N.Cada("nucleo.destrabar", 2, N.RevisarAtorados) end
end)
N.Evento("LOADING_SCREEN_DISABLED", function()
	N.Despues(2, N.RevisarAtorados)
end)

---------------------------------------------------------------------------
-- Migraciones de los ajustes (1.1.9). Cuando una versión cambia dónde vive
-- un ajuste (la 1.2.0 reacomoda Ajustes), su módulo registra un paso:
--   N.Migracion(n, function(db) ... end)   -- db: AlfaDB (sus .settings)
-- Al entrar, los pasos que faltan corren una sola vez, en orden; cada uno
-- que termina bien se anota, así nadie pierde su configuración ni la muda dos
-- veces. Un paso que falla se avisa y detiene los siguientes hasta la próxima vez.
-- 1.3.1: los hechos se anotan uno por uno (AlfaDB.alfaMigraciones[n] = true;
-- la primera vez se siembra con todo lo que sea <= AlfaDB.alfaSchema). Así un
-- paso de un módulo que estaba apagado corre cuando se prende, aunque ya
-- hayan corrido otros con número mayor. AlfaDB.alfaSchema sigue siendo el
-- número más alto hecho; bajarlo (N.MigrarDesde) vuelve a correr los de después.
---------------------------------------------------------------------------
local migraciones = {}

-- 1.3.1: el conjunto de las hechas (sembrado la primera vez; lo que pasa de
-- alfaSchema, porque alguien lo bajó, se vuelve a hacer).
local function hechas(db)
	local hasta = math.max(0, math.min(1000, math.floor(tonumber(db.alfaSchema) or 0)))
	local h = db.alfaMigraciones
	if type(h) ~= "table" then
		h = {}
		for n = 1, hasta do h[n] = true end
		db.alfaMigraciones = h
	else
		for n in pairs(h) do
			if type(n) ~= "number" or n > hasta then h[n] = nil end
		end
	end
	return h
end

-- 1.4.8 (R6): cuántas veces falló cada paso (AlfaDB.alfaMigracionesFallos[n]).
local MAX_FALLOS_MIGRACION = 3
N.MAX_FALLOS_MIGRACION = MAX_FALLOS_MIGRACION
local function fallosDe(db)
	local f = db.alfaMigracionesFallos
	if type(f) ~= "table" then
		f = {}
		db.alfaMigracionesFallos = f
	end
	for n, v in pairs(f) do
		if type(n) ~= "number" or type(v) ~= "number" then f[n] = nil end
	end
	return f
end

-- Los pasos que se saltaron por fallar 3 veces (y no se han hecho). -> { n, ... }
function N.MigracionesSaltadas()
	local db = N.BaseAjustes and N.BaseAjustes()
	local out = {}
	if type(db) ~= "table" or type(db.alfaMigracionesFallos) ~= "table" then return out end
	local h = type(db.alfaMigraciones) == "table" and db.alfaMigraciones or {}
	for n, v in pairs(db.alfaMigracionesFallos) do
		if type(n) == "number" and (tonumber(v) or 0) >= MAX_FALLOS_MIGRACION and not h[n] then out[#out + 1] = n end
	end
	table.sort(out)
	return out
end

-- «Reintentar»: los saltados vuelven a intentarse (con otras 3 oportunidades).
-- -> cuántos pasos corrieron, cuántos siguen saltados
function N.ReintentarMigraciones()
	local db = N.BaseAjustes and N.BaseAjustes()
	if type(db) ~= "table" then return 0, 0 end
	if type(db.alfaMigracionesFallos) == "table" then
		for n in pairs(db.alfaMigracionesFallos) do db.alfaMigracionesFallos[n] = nil end
	end
	local corridas = N.CorrerMigraciones()
	return corridas, #N.MigracionesSaltadas()
end

function N.Migracion(n, fn)
	n = tonumber(n)
	assert(n and n >= 1 and type(fn) == "function", "Migracion: número y función")
	for _, m in ipairs(migraciones) do assert(m.n ~= n, "Migracion: número repetido " .. n) end
	migraciones[#migraciones + 1] = { n = n, fn = fn }
end

-- o (1.3.1, opcional): { sinRespaldo = true } no respalda antes (ya se
-- respaldó o se restauró), { vieja = true } le dice a cada paso que esos
-- ajustes vienen de antes aunque la cuenta parezca nueva. Cada paso recibe
-- fn(db, o). -> cuántos pasos corrieron
function N.CorrerMigraciones(o)
	local db = N.BaseAjustes and N.BaseAjustes()
	if type(db) ~= "table" then return 0 end
	o = type(o) == "table" and o or nil
	local h = hechas(db)
	table.sort(migraciones, function(a, b) return a.n < b.n end)
	local corridas = 0
	-- 1.2.9: antes de mudar nada, un respaldo de los ajustes (Respaldos.lua).
	local falta = false
	for _, m in ipairs(migraciones) do if not h[m.n] then falta = true break end end
	-- 1.4.3 (100): ese respaldo se recuerda para ofrecer «Volver como estaban»
	-- de un clic (ALFA_MIGRADO, Alfa_Bienvenida/Respaldos.lua).
	local respaldo
	if falta and not (o and o.sinRespaldo) and type(N.AntesDeMigrar) == "function" then
		local ok, hecho, r = pcall(N.AntesDeMigrar)
		if ok and hecho and type(r) == "table" then respaldo = r end
	end
	-- 1.4.8 (R6): un paso que falla detiene a los siguientes hasta la próxima
	-- vez, como siempre; pero a la tercera vez que falla se salta y los demás
	-- corren (antes uno roto dejaba a todos sin mudar para siempre). Los
	-- saltados se ofrecen con «Reintentar» (N.ReintentarMigraciones).
	local fallos = fallosDe(db)
	for _, m in ipairs(migraciones) do
		if not h[m.n] and (tonumber(fallos[m.n]) or 0) < MAX_FALLOS_MIGRACION then
			local ok, err = pcall(m.fn, db, o)
			if not ok then
				fallos[m.n] = (tonumber(fallos[m.n]) or 0) + 1
				N.Error(err)
				if fallos[m.n] < MAX_FALLOS_MIGRACION then return corridas end
				if N.Emitir then pcall(N.Emitir, "ALFA_MIGRACION_SALTADA", m.n) end
			else
				fallos[m.n] = nil
				h[m.n] = true
				if m.n > (tonumber(db.alfaSchema) or 0) then db.alfaSchema = m.n end
				corridas = corridas + 1
			end
		end
	end
	if next(fallos) == nil then db.alfaMigracionesFallos = nil end
	if corridas > 0 and respaldo and N.Emitir then N.Emitir("ALFA_MIGRADO", respaldo, corridas) end
	return corridas
end

-- 1.3.1: el número de la última migración hecha (lo guardan los respaldos y
-- los perfiles, para mudar lo que traen si vienen de antes).
function N.Esquema()
	local db = N.BaseAjustes and N.BaseAjustes()
	return type(db) == "table" and tonumber(db.alfaSchema) or 0
end

-- 1.3.1: unos ajustes que vienen de antes (un respaldo que se restaura, un
-- perfil que se aplica o se importa) se mudan como se mudó la cuenta: se baja
-- el número al suyo (las de después dejan de contar como hechas) y corren las
-- migraciones que les faltan, sin otro respaldo.
-- -> cuántos pasos corrieron
function N.MigrarDesde(n)
	local db = N.BaseAjustes and N.BaseAjustes()
	n = tonumber(n)
	if type(db) ~= "table" or not n then return 0 end
	if n < (tonumber(db.alfaSchema) or 0) then db.alfaSchema = math.max(0, math.floor(n)) end
	return N.CorrerMigraciones({ sinRespaldo = true, vieja = true })
end

-- 1.2.9: al entrar, primero se mira si los ajustes llegaron vacíos (antes de
-- que una migración los llene), luego las migraciones y el respaldo semanal.
N.AlConectar(function()
	if type(N.RevisarAjustes) == "function" then pcall(N.RevisarAjustes) end
	N.CorrerMigraciones()
	if type(N.RespaldoSemanal) == "function" then pcall(N.RespaldoSemanal) end
	if N.CorrerMigracionesDatos then N.CorrerMigracionesDatos() end
end)

---------------------------------------------------------------------------
-- 1.5.0 (R11): migraciones de los datos de un módulo (AlfaNucleoDB[id]), por
-- módulo y con su propio número: la versión de sus datos va en
-- AlfaNucleoDB[id]._v. Cada paso corre una sola vez, en orden, al entrar al
-- juego (o al momento si el módulo se registra después). Unos datos vacíos
-- (módulo nuevo) no tienen nada que mudar: quedan en el número más alto. Un
-- paso que falla se reintenta la próxima vez; a la tercera se salta (se anota
-- en /alfa errores) y siguen los demás, como las de los ajustes (R6).
--   N.MigracionDatos(id, n, fn)    fn(datos) muda los datos de `id` a la versión n
--   N.VersionDatos(id) -> n        la versión de sus datos (0: nunca migrados)
--   N.CorrerMigracionesDatos(id?) -> cuántos pasos corrieron
-- Opcional: solo los módulos que la piden tienen «_v» en sus datos.
---------------------------------------------------------------------------
do
	local porModulo = {} -- id -> { { n, fn }, ... }
	local pendientes = {}
	local conectado = false
	local MAX_FALLOS = 3

	function N.VersionDatos(id)
		local db = rawget(_G, "AlfaNucleoDB")
		local d = type(db) == "table" and rawget(db, id)
		return type(d) == "table" and tonumber(d._v) or 0
	end

	local function correr(id)
		local lista = porModulo[id]
		if not lista then return 0 end
		table.sort(lista, function(a, b) return a.n < b.n end)
		local d = N.Datos(id)
		local v = tonumber(d._v) or 0
		local tope = lista[#lista].n
		if v >= tope then return 0 end
		-- Datos vacíos: nada que mudar.
		local vacio = true
		for k in pairs(d) do if k ~= "_v" and k ~= "_vf" then vacio = false break end end
		if vacio then
			d._v, d._vf = tope, nil
			return 0
		end
		local corridas = 0
		for _, m in ipairs(lista) do
			if m.n > v then
				local fallos = type(d._vf) == "table" and d._vf or {}
				local ok, err = pcall(m.fn, d)
				if ok then
					fallos[m.n] = nil
					v = m.n
					d._v = v
					corridas = corridas + 1
				else
					fallos[m.n] = (tonumber(fallos[m.n]) or 0) + 1
					d._vf = fallos
					if N.AnotarError then pcall(N.AnotarError, "migración de datos " .. tostring(id) .. " " .. m.n .. ": " .. tostring(err)) end
					if fallos[m.n] < MAX_FALLOS then return corridas end
					-- A la tercera: se salta y siguen las demás.
					v = m.n
					d._v = v
				end
			end
		end
		if type(d._vf) == "table" and next(d._vf) == nil then d._vf = nil end
		return corridas
	end

	function N.CorrerMigracionesDatos(id)
		conectado = true
		if id then return correr(id) end
		local n = 0
		for clave in pairs(porModulo) do n = n + correr(clave) end
		return n
	end

	function N.MigracionDatos(id, n, fn)
		n = tonumber(n)
		assert(type(id) == "string" and n and n >= 1 and type(fn) == "function", "MigracionDatos: id, número y función")
		local lista = porModulo[id] or {}
		for _, m in ipairs(lista) do assert(m.n ~= n, "MigracionDatos: número repetido " .. id .. " " .. n) end
		lista[#lista + 1] = { n = n, fn = fn }
		porModulo[id] = lista
		-- Ya dentro del juego (un módulo que se cargó después): en el siguiente
		-- cuadro, cuando ya registró todos sus pasos (así corren en orden).
		if conectado and not pendientes[id] then
			pendientes[id] = true
			N.Despues(0, function() pendientes[id] = nil correr(id) end)
		end
	end
end
