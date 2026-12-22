-- Alfa - Núcleo: qué páginas y botones de Alfa usas (1.7.0, E5; 1.7.1, U1: todas). toxic3000 / La Jauría. GPL-3.0.
--
-- Para saber qué se usa y qué sobra sin adivinar. Solo en tu PC (nada sale de ella), en
--   N.Datos("nucleo").uso = { desde = time, v = versión, entradas = n, aperturas = n,
--       p = { [página] = { n = visitas, t, desde?, b = { [clave] = { n, t } } } } }
-- y lo dicen `/alfa rendimiento` (pocas líneas: lo que más y lo que nunca) y `/alfa uso` (página por página).
--
-- 1.7.1 (U1): cada página de la ventana de Alfa cuenta sus visitas con el aviso de la ventana
-- (ALFA_PAGINA), sin importar quién la armó: antes solo las cuatro de Oficios y oro. Una visita es
-- abrir la ventana en esa página o cambiar a ella; repintar la que ya ves no cuenta otra vez.
-- `entradas` (entrar al juego, sin /reload) y `aperturas` (abrir la ventana) dicen si una página sin
-- visitas es que no la abriste o que Alfa no contó: en la 1.7.0, Oficios y oro salía vacío y no
-- había cómo saberlo (P3).
--
-- Los botones: cada botón del Kit (K.Boton, K.BotonIcono y las tarjetas K.Tarjeta que se pueden
-- clicar) dice su clic a N.Uso.Clic, que sube hasta su página; la primera vez que ves una página en
-- la sesión se anotan los suyos (con 0 si nunca se tocan). Las filas de las listas (elegir un objeto)
-- no son botones: no se cuentan. Planes (Us.EXPLICITAS) cuenta sus botones con sus propias claves
-- (Alfa_Rutas/UsoPlanes.lua): el clic del Kit ahí no suma.
--
-- La clave de un botón: b.alfaUso (o el `uso` de los datos de una tarjeta) si la tiene; si no, su
-- texto (de una tarjeta, su título; sin colores ni números: «Armar la ruta con 5» y «… con 7» son el
-- mismo botón) o su ícono. Hasta Us.TOPE claves por página y Us.TOPE_TOTAL en todas (lo demás, «otros»).
-- 1.7.9 (69): un texto que se repite en la página (varios «Ver», «Seguir», «Elegir») lleva delante su bloque
-- («Tu montura · Ver»: la tarjeta, la fila o la sección donde vive; o b.alfaUsoBloque de un padre). Us.Claves(vista)
-- da todas; tools/banco/prueba_botones.lua anota las que aún se repiten (NOMBRE REPETIDO, tools/botones.py).
--
--   N.Uso.Clic(boton) ; N.Uso.Vigilar(vista, pagina) ; N.Uso.Datos() ; N.Uso.Clave(boton) ; N.Uso.Claves(vista) ;
--   N.Uso.Pagina(p) -> { n, b } ; N.Uso.Anotar(p, clave) (un botón, a mano) ; N.Uso.Sembrar(p, claves) (con 0) ;
--   N.Uso.Nombrar(p, fn) (fn(clave) -> cómo se lee) ; N.Uso.Lineas() (cortas) ; N.Uso.Detalle() ; N.Uso.Olvidar()
--
-- 1.7.9 (39): lo que no es una página, también (todo con una suma y un tope, nada del texto que escribes):
--   * el mapa: «mapa» como si fuera una página (n = veces que abres el mapa de Alfa; sus botones con su
--     alfaUso, Alfa_Mundo/Ventana.lua; las capas que prendes o apagas, «capa · id» con si/no, Capas.lua;
--     y el mapa del juego, «juego · …», MapaJuego.lua).
--   * por dónde abres Alfa: «entradas» (Us.Puerta(nombre) justo antes de abrirla: la tecla, el minimapa,
--     el menú Esc, el recuadro, /alfa, el menú de Alfa, la lista de addons, el botón flotante, los ajustes
--     del juego; sin puerta, «otra»).
--   * las búsquedas terminadas: «buscadores» (Enter, salir del campo o cerrar con algo escrito por ti; dos
--     letras o más, una vez por búsqueda). Us.VigilarBuscador(caja, nombre): K.Buscador lo hace solo.
--   * los avisos: «avisos», uno por aviso (su firma y su id o título, sin números): n = salió, y cómo se
--     fue: toco (su botón o su cuerpo), x, esc, solo (se le acabó el tiempo), lya (lo dijo ella), otro.
--   N.Uso.Visita(p) ; N.Uso.Puerta(nombre) ; N.Uso.Busqueda(nombre, texto, caja) ; N.Uso.VigilarBuscador(caja, nombre) ;
--   N.Uso.AvisoSalio(o, como) -> clave ; N.Uso.AvisoFin(clave, como) ; N.Uso.Lugar(marco)

local N = AlfaNucleo
local type, pairs, ipairs, format, sort, concat, tostring, rawget, min = type, pairs, ipairs, string.format, table.sort, table.concat, tostring, rawget, math.min

local Us = {}
N.Uso = Us

Us.TOPE = 60
Us.TOPE_TOTAL = 800
Us.CLAVES = 2 -- (1.7.9, 69: la forma de las claves; 2 = «bloque · texto» si el texto se repite en la página)
-- 1.7.7 (mejora 16): el recuadro de tu guía no es una página, pero cuenta igual: sus controles con sus claves
-- (Alfa_Rutas/Rastreador.lua, Rs.USO_CLAVES; los botones del paso, Alfa_Comodidades/Botones.lua).
-- 1.7.7 (mejora 40): los avisos de equipo («Ponte esto»: ofrecida, puesta, «Esta no», ignorada, tirada; N.Equipo.Anotar).
Us.EXPLICITAS = { planes = true, recuadro = true, ["equipo.avisos"] = true, entradas = true, buscadores = true, avisos = true, fuera = true }
-- 1.7.9 (39): lo que no es una página (sin visitas): se cuenta y se dice aparte, no entre las páginas.
Us.GRUPOS = { entradas = true, buscadores = true, avisos = true, fuera = true }
Us.TOPES = { mapa = 120, avisos = 150, fuera = 80 } -- (claves por «página»; las demás, Us.TOPE)
Us.PUERTA_VALE = 3 -- s entre decir la puerta y que la ventana enseñe su página
Us.BUSCA_MIN = 2 -- letras para que una búsqueda cuente
local OTROS = "otros"
local nombres = {} -- [página] = fn(clave) -> texto (Us.Nombrar)

local function ahora() return time and time() or 0 end
local function version()
	local v = rawget(_G, "C_AddOns") and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("Alfa", "Version")
	return type(v) == "string" and v or nil
end

function Us.Datos()
	local d = N.Datos("nucleo")
	local u = d.uso
	if type(u) ~= "table" or type(u.p) ~= "table" then
		u = { desde = ahora(), v = version(), p = {} }
		d.uso = u
	end
	-- 1.7.9 (69): desde aquí un texto repetido en su página lleva su bloque («Tu montura · Ver»): lo contado antes
	-- con la clave suelta («Ver») no se compara con lo de ahora. Se anota cuándo y con qué versión cambió.
	if u.claves ~= Us.CLAVES then
		u.claves, u.clavesDesde, u.clavesV = Us.CLAVES, ahora(), version()
	end
	return u
end

function Us.Pagina(p)
	local u = Us.Datos()
	local x = u.p[p]
	if type(x) ~= "table" or type(x.b) ~= "table" then
		x = { n = 0, b = {} }
		u.p[p] = x
	end
	return x
end

function Us.Olvidar() N.Datos("nucleo").uso = nil end

-- 1.9.1 (39): ¿esta página se guarda en «Más»? Solo si nunca la abriste, Alfa ya te conoce (Us.PLIEGA_DIAS días contando y
-- Us.PLIEGA_ABRES veces abierto) y la página no es nueva: la que llega en otra versión tiene sus propios días a la vista.
Us.PLIEGA_DIAS, Us.PLIEGA_ABRES = 7, 10
function Us.Plegada(p)
	if type(p) ~= "string" then return false end
	local u = Us.Datos()
	local x = u.p[p]
	if type(x) == "table" and (tonumber(x.n) or 0) > 0 then return false end
	if type(u.alta) ~= "table" then u.alta, u.altaV = {}, version() or "" end
	if not tonumber(u.alta[p]) then u.alta[p] = u.altaV == (version() or "") and tonumber(u.desde) or ahora() end
	return (tonumber(u.aperturas) or 0) >= Us.PLIEGA_ABRES and ahora() - u.alta[p] >= Us.PLIEGA_DIAS * 86400
end

-- Un texto del juego como clave: sin colores, íconos ni números, hasta `tope` bytes (nil: vacío o secreto).
local function limpio(s, tope)
	if type(s) ~= "string" or (issecretvalue and issecretvalue(s)) or s == "" then return nil end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	-- Rangos a mano: «%d» y «%s» pueden tomar un byte de una letra rusa, coreana o
	-- china; y el corte, siempre antes de una letra entera (nunca a la mitad).
	s = s:gsub("[0-9][0-9%.,]*", "#"):gsub("[ \t\r\n]+", " "):gsub("^ ", ""):gsub(" $", "")
	local fin = tope
	while #s > fin and fin > 0 do
		local sig = s:byte(fin + 1)
		if sig < 128 or sig > 191 then break end
		fin = fin - 1
	end
	if s == "" then return nil end
	return s:sub(1, fin)
end

-- La clave propia (b.alfaUso, o el `uso` de los datos de una tarjeta) | nil.
local function propia(b)
	if type(b.alfaUso) == "string" and b.alfaUso ~= "" then return b.alfaUso end
	local d = rawget(b, "alfaTarjeta") and b.alfaDatos
	if type(d) == "table" and type(d.uso) == "string" and d.uso ~= "" then return d.uso end
	return nil
end

-- Lo que dice el botón (de una tarjeta, su título) o su ícono | nil.
local function texto(b)
	local fs = rawget(b, "alfaTarjeta") and b.Titulo or b.Texto
	local s = limpio(fs and fs.GetText and fs:GetText(), 48)
	if s then return s end
	if type(b.alfaIcono) == "string" then return "[" .. b.alfaIcono .. "]" end
	return nil
end
Us.Texto = function(b) return type(b) == "table" and texto(b) or nil end

-- 1.7.9 (69): el bloque donde vive un botón, para darle nombre propio: el primero de sus padres (hasta la página)
-- con alfaUsoBloque, con un título (una tarjeta, una fila de ajuste, un bloque con su encabezado) o con una sección.
local function tituloDe(f)
	local t = rawget(f, "Titulo")
	if type(t) == "table" and t.GetText then return limpio(t:GetText(), 32) end
	local sec = rawget(f, "Seccion")
	t = type(sec) == "table" and rawget(sec, "Titulo")
	if type(t) == "table" and t.GetText then return limpio(t:GetText(), 32) end
	return nil
end
local function bloqueDe(b, raiz)
	local f = b.GetParent and b:GetParent() or nil
	for _ = 1, 14 do
		if type(f) ~= "table" or f == raiz then return nil end
		local s = rawget(f, "alfaUsoBloque")
		if type(s) == "string" and s ~= "" then return s end
		s = tituloDe(f)
		if s then return s end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end
Us.Bloque = bloqueDe

-- La vista de la página en la que está un marco (la que lleva alfaPagina) | nil.
local function raizDe(f)
	for _ = 1, 40 do
		if type(f) ~= "table" then return nil end
		if type(rawget(f, "alfaPagina")) == "string" then return f end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end

-- Los botones del Kit que se ven en una vista, en orden.
local function botonesDe(raiz, out)
	out = out or {}
	local function recorrer(f, nivel)
		if nivel > 12 then return end
		for _, h in ipairs({ f:GetChildren() }) do
			if type(h) == "table" and h.IsShown and h:IsShown() then
				if Us.EsBoton(h) then out[#out + 1] = h end
				recorrer(h, nivel + 1)
			end
		end
	end
	recorrer(raiz, 1)
	return out
end

-- 1.7.9 (69): las claves de los botones de una vista. Un texto que se repite en la página (varios «Ver», «Seguir»
-- o «Elegir») lleva delante su bloque: «Tu montura · Ver». Lo de una sola vez queda como antes (sus datos siguen).
-- -> { [boton] = clave }
function Us.Claves(raiz)
	local out, porTexto, lista = {}, {}, {}
	if type(raiz) ~= "table" or not raiz.GetChildren then return out end
	for _, b in ipairs(botonesDe(raiz)) do
		local p = propia(b)
		if p then
			out[b] = p
		else
			local t = texto(b)
			if t then
				lista[#lista + 1] = { b, t }
				porTexto[t] = (porTexto[t] or 0) + 1
			end
		end
	end
	for _, x in ipairs(lista) do
		local b, t = x[1], x[2]
		local bloque = porTexto[t] > 1 and bloqueDe(b, raiz) or nil
		out[b] = bloque and (bloque .. " · " .. t) or t
	end
	return out
end

-- La clave de un botón (nil: no se puede decir cuál es).
function Us.Clave(b)
	if type(b) ~= "table" then return nil end
	local p = propia(b)
	if p then return p end
	local t = texto(b)
	if not t then return nil end
	-- ¿Otro botón de su página dice lo mismo? Entonces lleva su bloque (Us.Claves).
	local raiz = raizDe(b)
	if raiz and raiz ~= b then
		local x = Us.Claves(raiz)[b]
		if x then return x end
	end
	return t
end

-- ¿Lo cuenta N.Uso? Los botones del Kit y las tarjetas que hacen algo al clic.
function Us.EsBoton(f)
	if type(f) ~= "table" then return false end
	if rawget(f, "alfaBoton") then return true end
	if rawget(f, "alfaTarjeta") then
		local d = f.alfaDatos
		return type(d) == "table" and d.alClic ~= nil
	end
	return false
end

-- La página en la que está un marco (sube por sus padres). -> clave | nil
local function paginaDe(f)
	for _ = 1, 40 do
		if type(f) ~= "table" then return nil end
		local p = rawget(f, "alfaPagina")
		if type(p) == "string" then return p end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end

-- Cuántas claves hay guardadas entre todas (se cuentan una vez y luego se suma: no en cada botón nuevo).
local contadas, deQuien = 0, nil
local function total(u)
	if deQuien ~= u then
		deQuien, contadas = u, 0
		for _, x in pairs(u.p) do
			if type(x) == "table" and type(x.b) == "table" then for _ in pairs(x.b) do contadas = contadas + 1 end end
		end
	end
	return contadas
end

-- Lo guardado de un botón (nuevo: con 0; pasado el tope, el de «otros»).
local function entrada(p, clave)
	local x = Us.Pagina(p)
	if type(x.b[clave]) == "table" then return x.b[clave] end
	local enLaPagina, entreTodas = 0, total(Us.Datos())
	for _ in pairs(x.b) do enLaPagina = enLaPagina + 1 end
	if enLaPagina >= (Us.TOPES[p] or Us.TOPE) or entreTodas >= Us.TOPE_TOTAL then
		clave = OTROS
		if type(x.b[clave]) == "table" then return x.b[clave] end
	end
	x.b[clave] = { n = 0 }
	contadas = contadas + 1
	return x.b[clave]
end

-- Un botón contado a mano (Planes: su clave propia). 1.7.9 (39): `campo` suma también ahí (una capa: si/no).
function Us.Anotar(p, clave, campo)
	if type(p) ~= "string" or type(clave) ~= "string" or clave == "" then return end
	local e = entrada(p, clave)
	e.n, e.t = (e.n or 0) + 1, ahora()
	if type(campo) == "string" then e[campo] = (tonumber(e[campo]) or 0) + 1 end
	return e
end

-- 1.7.9 (39): una visita a algo que no es una página de la ventana (el mapa de Alfa).
function Us.Visita(p)
	if type(p) ~= "string" then return end
	local x = Us.Pagina(p)
	x.n, x.t = (tonumber(x.n) or 0) + 1, ahora()
end

-- Los botones de una página que aún no se tocan (con 0), para saber cuáles sobran.
function Us.Sembrar(p, claves)
	for _, clave in ipairs(type(claves) == "table" and claves or {}) do entrada(p, clave) end
end

-- 1.8.3 (16): lo que se usa SIN abrir la página. «Vender y subastar», «Pescar» y «Juntar» salían como nunca
-- abiertos, pero se usan desde la tarjeta al vender, la barra de pesca o los puntos del mapa: «nunca abierto» puede ser
-- «usado sin abrir». Cada módulo anota su uso donde ocurre, con la misma cuenta, en la «página» «fuera» (clave
-- «módulo · qué»). Un módulo se declara con Us.Declarar(módulo, { claves }) al cargar (con 0, para ver lo que sobra).
--   N.Uso.Fuera(modulo, clave) ; N.Uso.Declarar(modulo, claves) ; N.Uso.Cobertura() -> { medidos, total, faltan = { ... } }
--   N.Uso.UsadosFuera() -> { [modulo] = n }
Us.FUERA = { "comercio", "pesca", "recoleccion", "mazmorras", "inicio" } -- los módulos que se usan fuera de su página
local declarados, semillas = {}, {}

function Us.Declarar(modulo, claves)
	if type(modulo) ~= "string" or modulo == "" then return end
	declarados[modulo] = true
	semillas[modulo] = type(claves) == "table" and claves or {}
end

-- (con 0, para ver lo que sobra: ya con los datos guardados a mano, no al cargar el archivo)
function Us.SembrarFuera()
	for m, claves in pairs(semillas) do
		for _, c in ipairs(claves) do entrada("fuera", m .. " \194\183 " .. c) end
	end
end

function Us.Fuera(modulo, clave)
	if type(modulo) ~= "string" or modulo == "" or type(clave) ~= "string" or clave == "" then return end
	declarados[modulo] = true
	return Us.Anotar("fuera", modulo .. " \194\183 " .. clave)
end

function Us.UsadosFuera()
	local out = {}
	local x = Us.Datos().p.fuera
	for clave, e in pairs(type(x) == "table" and type(x.b) == "table" and x.b or {}) do
		local m = tostring(clave):match("^(.-) \194\183 ")
		if m and type(e) == "table" and (tonumber(e.n) or 0) > 0 then out[m] = (out[m] or 0) + e.n end
	end
	return out
end

function Us.Cobertura()
	local faltan = {}
	for _, m in ipairs(Us.FUERA) do if not declarados[m] then faltan[#faltan + 1] = m end end
	return { medidos = #Us.FUERA - #faltan, total = #Us.FUERA, faltan = faltan }
end

function Us.Nombrar(p, fn) nombres[p] = type(fn) == "function" and fn or nil end

-- Un clic en un botón del Kit.
function Us.Clic(b)
	local p = paginaDe(b)
	if not p or Us.EXPLICITAS[p] then return end
	local clave = Us.Clave(b)
	if not clave then return end
	Us.Anotar(p, clave)
end

-- Anota los botones que se ven en la página (con 0 si son nuevos).
local function anotarVistos(vista, p)
	for _, clave in pairs(Us.Claves(vista)) do entrada(p, clave) end
end

-- La vista sabe de qué página es (N.Modulo lo hace con cada página propia): así un clic sube hasta ella.
function Us.Vigilar(vista, p)
	if type(vista) ~= "table" or type(p) ~= "string" then return end
	vista.alfaPagina = p
end

-- 1.7.9 (39): dónde vive un marco, para nombrar su buscador: su página, o el primer padre con nombre
-- («AlfaEnciclopedia» -> «Enciclopedia»). -> texto | nil
function Us.Lugar(f)
	local p = paginaDe(f)
	if p then return p end
	for _ = 1, 20 do
		if type(f) ~= "table" then return nil end
		local nombre = f.GetName and f:GetName()
		if type(nombre) == "string" and nombre ~= "" then
			return (nombre:gsub("^Alfa_?", ""):gsub("[0-9]+$", ""))
		end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end

---------------------------------------------------------------------------
-- 1.7.9 (39): las búsquedas terminadas (nunca se guarda lo que escribiste: solo cuántas, por buscador)
---------------------------------------------------------------------------
local function recortado(s)
	if type(s) ~= "string" or (issecretvalue and issecretvalue(s)) then return nil end
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- -> true si contó. caja (opcional): recuerda la última que contó (en memoria) para no contarla dos veces.
function Us.Busqueda(nombre, texto, caja)
	if type(nombre) ~= "string" or nombre == "" then return false end
	texto = recortado(texto)
	if not texto or #texto < Us.BUSCA_MIN then
		if type(caja) == "table" then caja.alfaUsoBuscado = nil end
		return false
	end
	if type(caja) == "table" then
		if caja.alfaUsoBuscado == texto then return false end
		caja.alfaUsoBuscado = texto
	end
	Us.Anotar("buscadores", nombre)
	return true
end

-- Un campo de búsqueda (EditBox): cuenta al dar Enter, al salir del campo o al cerrarse, solo si lo
-- escribiste tú (un texto que puso Alfa no cuenta). nombre: texto o fn() -> texto.
function Us.VigilarBuscador(caja, nombre)
	if type(caja) ~= "table" or not caja.HookScript or rawget(caja, "alfaUsoVigilado") then return end
	caja.alfaUsoVigilado = true
	local function fin(self)
		if not rawget(self, "alfaUsoEscrito") then return end
		local n = nombre
		if type(n) == "function" then
			local ok, s = N.Intentar("uso.buscador", n)
			n = ok and s or nil
		end
		if Us.Busqueda(n or "otro", self:GetText(), self) then self.alfaUsoEscrito = nil end
	end
	caja:HookScript("OnTextChanged", function(self, usuario) if usuario then self.alfaUsoEscrito = true end end)
	caja:HookScript("OnEnterPressed", fin)
	caja:HookScript("OnEditFocusLost", fin)
	caja:HookScript("OnHide", fin)
end

---------------------------------------------------------------------------
-- 1.7.9 (39): los avisos (K.Aviso): cuántas veces salió cada uno y cómo se fue
---------------------------------------------------------------------------
Us.COMO_AVISO = { "toco", "x", "esc", "solo", "lya", "otro" }
local COMO = {}
for _, c in ipairs(Us.COMO_AVISO) do COMO[c] = true end

local function claveAviso(o)
	if type(o.uso) == "string" and o.uso ~= "" then return o.uso end
	local firma = type(o.alfaFirma) == "string" and o.alfaFirma ~= "" and o.alfaFirma or "alfa"
	local id = o.id or o.clave
	local s = (type(id) == "string" or type(id) == "number") and limpio(tostring(id), 40) or nil
	s = s or limpio(o.titulo, 40) or limpio(o.texto, 40)
	return firma .. " · " .. (s or "?")
end
Us.ClaveAviso = function(o) return type(o) == "table" and claveAviso(o) or nil end

-- Salió un aviso (con `como`, ya dicho y terminado: «lya»). -> su clave
function Us.AvisoSalio(o, como)
	if type(o) ~= "table" then return nil end
	local clave = claveAviso(o)
	Us.Anotar("avisos", clave, COMO[como] and como or nil)
	return clave
end

-- Cómo se fue (Kit/Ventanas.lua, quitar).
function Us.AvisoFin(clave, como)
	if type(clave) ~= "string" then return end
	local b = Us.Pagina("avisos").b
	local e = b[clave] or b[OTROS] -- (pasado el tope, salió como «otros»)
	if type(e) ~= "table" then return end
	como = COMO[como] and como or "otro"
	e[como] = (tonumber(e[como]) or 0) + 1
end

---------------------------------------------------------------------------
-- Las visitas (ALFA_PAGINA: la ventana de Alfa ya enseña esa página)
---------------------------------------------------------------------------
local aLaVista -- la página que ves ahora (nil: la ventana está cerrada)
local enganchada = false
local sembradas = {} -- páginas con sus botones anotados en esta sesión

-- 1.7.9 (39): por dónde abriste Alfa. Quien la abre dice su puerta justo antes (Us.Puerta); al enseñar su
-- primera página se anota esa (si es de hace menos de Us.PUERTA_VALE s) o «otra» (un aviso, Lya, otra ventana).
local puerta -- { nombre, t }
local function reloj() return GetTime and GetTime() or 0 end
function Us.Puerta(nombre)
	if type(nombre) == "string" and nombre ~= "" then puerta = { nombre, reloj() } end
end
local function puertaDe()
	local p = puerta
	puerta = nil
	if p and reloj() - p[2] <= Us.PUERTA_VALE then return p[1] end
	return "otra"
end

local function alVerPagina(clave)
	if type(clave) ~= "string" then return end
	local V = N.Ventana
	local marco = type(V) == "table" and V.Marco and V.Marco() or nil
	if type(marco) == "table" then
		if not enganchada then
			enganchada = true
			-- (cerrarla con su tecla también dice «tecla»: esa puerta no es de la siguiente vez)
			marco:HookScript("OnHide", function() aLaVista, puerta = nil, nil end)
		end
		if not marco:IsShown() then return end
	end
	local vista = type(V) == "table" and V.Vista and V.Vista() or nil
	if type(vista) == "table" and rawget(vista, "alfaPagina") == nil then vista.alfaPagina = clave end
	if aLaVista == clave then return end -- (repintar la que ya ves no es otra visita)
	local u = Us.Datos()
	if aLaVista == nil then
		u.aperturas = (u.aperturas or 0) + 1
		Us.Anotar("entradas", puertaDe())
	end
	aLaVista = clave
	local x = Us.Pagina(clave)
	x.n, x.t = (x.n or 0) + 1, ahora()
	if type(vista) ~= "table" or sembradas[clave] or Us.EXPLICITAS[clave] then return end
	-- Sus botones, una vez por sesión y fuera de pelea (las filas se llenan al refrescar: un momento después).
	sembradas[clave] = true
	local function ver()
		if type(vista) == "table" and vista:IsVisible() then anotarVistos(vista, clave) else sembradas[clave] = nil end
	end
	if N.Una then N.Una("uso.vistos." .. clave, 0.5, ver, { fueraDeCombate = true }) else ver() end
end
Us.AlVerPagina = alVerPagina -- (para el banco)
if N.Escuchar then N.Escuchar("ALFA_PAGINA", alVerPagina) end

-- Cuántas veces entraste al juego con la cuenta viva (un /reload no suma).
if N.Evento then
	N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		if inicial == true and recarga ~= true then
			local u = Us.Datos()
			u.entradas = (u.entradas or 0) + 1
		end
		N.Intentar("uso.fuera", Us.SembrarFuera)
	end)
end

---------------------------------------------------------------------------
-- Lo que dice
---------------------------------------------------------------------------
-- Los nombres de las páginas como los ves en la ventana. -> { [clave] = nombre }, { clave, ... } (las que se ven)
local function paginas()
	local de, lista = {}, {}
	local V = N.Ventana
	local ok, l = N.Intentar("uso.paginas", type(V) == "table" and V.Paginas or nil)
	for _, p in ipairs(ok and type(l) == "table" and l or {}) do
		if type(p) == "table" and type(p.key) == "string" then
			de[p.key] = type(p.name) == "string" and p.name ~= "" and p.name or p.key
			if not (N.PaginaVisible and not N.PaginaVisible(p.key)) then lista[#lista + 1] = p.key end
		end
	end
	return de, lista
end
local function nombreDe(de, p) return de[p] or (p == "mapa" and N.Kit.L["El mapa de Alfa"]) or p end
local function claveDe(p, clave)
	local f = nombres[p]
	if not f then return clave end
	local ok, s = N.Intentar("uso.nombre", f, clave)
	return ok and type(s) == "string" and s ~= "" and s or clave
end
local function fechaDe(t) return (date and type(t) == "number" and t > 0) and date("%d/%m", t) or "?" end
local function lista(t, tope)
	local out = {}
	for i = 1, min(tope, #t) do out[i] = t[i] end
	local s = concat(out, " · ")
	return #t > tope and format(N.Kit.L["%s y %d más"], s, #t - tope) or s
end

-- 1.7.9 (39): por dónde abres Alfa, qué buscas y qué pasa con los avisos (al final de Us.Lineas y Us.Detalle).
local function nombrePuerta(L, k)
	local t = { tecla = L["la tecla"], minimapa = L["el minimapa"], esc = L["el menú Esc"], recuadro = L["el recuadro"],
		comando = "/alfa", menu = L["el menú de Alfa"], addons = L["la lista de addons"], flotante = L["el botón flotante"],
		juego = L["los ajustes del juego"], otra = L["otro lado"] }
	return t[k] or k
end
local function nombreBuscador(L, de, k)
	if k == "ventana" then return L["la ventana de Alfa"] end
	if k == "mapa" then return L["el mapa"] end
	return nombreDe(de, k)
end
local function cuentas(b, nombre)
	local l = {}
	for k, e in pairs(type(b) == "table" and b or {}) do
		local n = type(e) == "table" and tonumber(e.n) or 0
		if n > 0 then l[#l + 1] = { k, n } end
	end
	sort(l, function(a, b2) if a[2] ~= b2[2] then return a[2] > b2[2] end return tostring(a[1]) < tostring(b2[1]) end)
	local partes = {}
	for i, x in ipairs(l) do partes[i] = format("%s %d", nombre(x[1]), x[2]) end
	return partes
end
function Us.LineasGrupos(out, de, tope)
	local L = N.Kit.L
	local u = Us.Datos()
	local function b(p) local x = u.p[p] return type(x) == "table" and x.b or nil end
	local partes = cuentas(b("entradas"), function(k) return nombrePuerta(L, k) end)
	if #partes > 0 then out[#out + 1] = format(L["Cómo abres Alfa: %s"], lista(partes, tope + 3)) end
	partes = cuentas(b("buscadores"), function(k) return nombreBuscador(L, de, k) end)
	if #partes > 0 then out[#out + 1] = format(L["Lo que buscas (búsquedas terminadas): %s"], lista(partes, tope + 3)) end
	-- 1.8.3 (16): lo que usas sin abrir su página (la tarjeta al vender, la barra de pesca, los puntos del mapa)
	partes = cuentas(b("fuera"), function(k)
		local m, c = tostring(k):match("^(.-) \194\183 (.+)$")
		return m and (nombreDe(de, m) .. ": " .. c) or k
	end)
	if #partes > 0 then out[#out + 1] = format(L["Lo que usas sin abrir su página: %s"], lista(partes, tope + 3)) end
	local av = b("avisos")
	if type(av) ~= "table" then return out end
	local suma, solos = { n = 0, toco = 0, x = 0, esc = 0, solo = 0, lya = 0 }, {}
	for k, e in pairs(av) do
		if type(e) == "table" then
			for c in pairs(suma) do suma[c] = suma[c] + (tonumber(e[c]) or 0) end
			local s = tonumber(e.solo) or 0
			if s > 0 then solos[#solos + 1] = { k, s, tonumber(e.n) or 0 } end
		end
	end
	if suma.n == 0 then return out end
	out[#out + 1] = format(L["Avisos: salieron %d; tocaste %d, cerraste %d, se fueron solos %d y Lya dijo %d"], suma.n, suma.toco,
		suma.x + suma.esc, suma.solo, suma.lya)
	sort(solos, function(a, b2) if a[2] ~= b2[2] then return a[2] > b2[2] end return tostring(a[1]) < tostring(b2[1]) end)
	if #solos > 0 then
		partes = {}
		for i, x in ipairs(solos) do partes[i] = format(L["%s %d de %d"], x[1], x[2], x[3]) end
		out[#out + 1] = format(L["Los avisos que más se van solos: %s"], lista(partes, tope))
	end
	return out
end

-- Pocas líneas para `/alfa rendimiento`: lo que más abres, lo que nunca, tus botones y los que sobran.
function Us.Lineas()
	local L = N.Kit.L
	local u = Us.Datos()
	local de, todas = paginas()
	local abiertas, botones, sin = {}, {}, {}
	for p, x in pairs(u.p) do
		if type(x) == "table" and type(x.b) == "table" and not Us.GRUPOS[p] then
			local n = tonumber(x.n) or 0
			if n > 0 then abiertas[#abiertas + 1] = { p, n } end
			local usados, hay = 0, 0
			for clave, e in pairs(x.b) do
				if clave ~= OTROS and type(e) == "table" then
					hay = hay + 1
					if (e.n or 0) > 0 then
						usados = usados + 1
						botones[#botones + 1] = { p, clave, e.n }
					end
				end
			end
			if n > 0 and hay > usados then sin[#sin + 1] = { p, hay - usados, hay } end
		end
	end
	sort(abiertas, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	sort(botones, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
	sort(sin, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	local out, partes = {}, {}
	for i, a in ipairs(abiertas) do partes[i] = format("%s %d", nombreDe(de, a[1]), a[2]) end
	out[1] = format(L["Desde el %s: entradas al juego, %d; Alfa abierta, %d. Lo que más ves: %s"], fechaDe(u.desde), u.entradas or 0,
		u.aperturas or 0, #partes > 0 and lista(partes, 6) or L["nada aún"])
	local nunca, fuera = {}, Us.UsadosFuera() -- 1.8.3 (16): lo usado sin abrir su página no es «nunca abierto»
	for _, p in ipairs(todas) do
		local x = u.p[p]
		if not (type(x) == "table" and (tonumber(x.n) or 0) > 0) and not fuera[p] then nunca[#nunca + 1] = nombreDe(de, p) end
	end
	if #nunca > 0 then out[#out + 1] = format(L["Lo que nunca abriste: %s"], lista(nunca, 8)) end
	if #botones > 0 then
		partes = {}
		for i, b in ipairs(botones) do partes[i] = format("%s: %s %d", nombreDe(de, b[1]), claveDe(b[1], b[2]), b[3]) end
		out[#out + 1] = format(L["Los botones que más usas: %s"], lista(partes, 5))
	end
	if #sin > 0 then
		partes = {}
		for i, s in ipairs(sin) do partes[i] = format(L["%s %d de %d"], nombreDe(de, s[1]), s[2], s[3]) end
		out[#out + 1] = format(L["Botones sin tocar en lo que abres: %s"], lista(partes, 5))
	end
	Us.LineasGrupos(out, de, 3)
	return out
end

-- Página por página (`/alfa uso`): «Juntar, desde el 10/12: 12 visitas; 4 de 9 botones usados (Llévame 6 · …); sin usar: …»
function Us.Detalle()
	local L = N.Kit.L
	local u = Us.Datos()
	local de = paginas()
	local orden = {}
	for p, x in pairs(u.p) do if type(x) == "table" and type(x.b) == "table" and not Us.GRUPOS[p] then orden[#orden + 1] = p end end
	sort(orden, function(a, b)
		local na, nb = tonumber(u.p[a].n) or 0, tonumber(u.p[b].n) or 0
		if na ~= nb then return na > nb end
		return a < b
	end)
	local out = {}
	for _, p in ipairs(orden) do
		local x = u.p[p]
		local usados, sin = {}, {}
		for k, e in pairs(x.b) do
			if type(e) == "table" and (e.n or 0) > 0 then usados[#usados + 1] = { k, e.n } else sin[#sin + 1] = claveDe(p, k) end
		end
		sort(usados, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return tostring(a[1]) < tostring(b[1]) end)
		sort(sin, function(a, b) return tostring(a) < tostring(b) end)
		local partes = {}
		for i, e in ipairs(usados) do partes[i] = format("%s %d", claveDe(p, e[1]), e[2]) end
		local s = format(L["%s, desde el %s: %d visitas; %d de %d botones usados"], nombreDe(de, p), fechaDe(tonumber(x.desde) or u.desde),
			tonumber(x.n) or 0, #usados, #usados + #sin)
		if #partes > 0 then s = s .. " (" .. concat(partes, " · ") .. ")" end
		if #sin > 0 then s = s .. "; " .. format(L["sin usar: %s"], concat(sin, ", ")) end
		out[#out + 1] = s
	end
	Us.LineasGrupos(out, de, 10)
	return out
end

if N.Medidas and N.Medidas.AgregarLineas then
	N.Medidas.AgregarLineas(function() return Us.Lineas() end)
end

N.Comando("uso", function()
	local l = Us.Detalle()
	if #l == 0 then N.Imprimir(N.Kit.L["Aún no hay nada contado: abre Alfa y úsala un rato."]) return end
	for _, s in ipairs(l) do N.Imprimir(s) end
end, N.Kit and N.Kit.L["qué páginas y botones de Alfa usas más y cuáles nunca (solo en tu PC)"] or nil)
