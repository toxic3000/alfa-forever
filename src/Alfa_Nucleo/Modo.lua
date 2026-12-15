-- Alfa - Núcleo: Alfa sencillo o completo (1.2.9). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- 1.5.9 (pedido de Toxic): «Sencillo» trae el menú completo. Esconde ajustes
-- (las páginas de N.AVANZADAS, que siguen en el buscador y con su comando),
-- nunca actividades: antes quitaba Oficios, Mazmorras y Manada a quien
-- empezaba. Y salen menos avisos: los marcados K.Aviso({ detalle = true }).
-- «Completo» es todo Alfa. El ajuste es bienvenida.modo (Alfa_Bienvenida lo
-- registra; sin ella, Alfa es completo).
--
--   N.Modo() -> "sencillo" | "completo"     N.Sencillo() -> bool
--   N.AVANZADAS[clave de página] = true       N.PaginaVisible(clave) -> bool
--
-- La barra del motor pregunta N.PaginaVisible por cada página (listed, en
-- motor/Alfa/UI/Options.lua); con «Completo» todas salen.

local _, N = ...
local format = string.format

function N.Modo()
	local m = N.Ajuste and N.Ajuste("bienvenida.modo")
	return m == "sencillo" and "sencillo" or "completo"
end
function N.Sencillo() return N.Modo() == "sencillo" end

local function opciones() return N.Ventana end

-- 1.3.2: las páginas avanzadas del motor (para autores de guías y quien usa
-- mando u otros addons) no salen en Ajustes con Alfa sencillo; siguen ahí con
-- su comando, la búsqueda o «Completo».
N.AVANZADAS = { recorder = true, guidepacks = true, integrations = true, gamepad = true, thanks = true,
	-- 1.3.6: con Alfa sencillo, Ajustes deja Estilo y sonido, Comodidades (lo
	-- de cada día, a propósito desde la 1.3.2), Misiones y Acerca de. La guía,
	-- la apariencia fina, el mapa y el descubrimiento siguen en el buscador,
	-- con su comando y en «Completo».
	guide = true, appearance = true, map = true, discovery = true }

function N.PaginaVisible(clave)
	if type(clave) ~= "string" then return true end
	-- 1.7.9 (65): las que tú escondiste del menú (abajo, N.PaginaEscondida), con Sencillo o Completo.
	if N.PaginaEscondida and N.PaginaEscondida(clave) then return false end
	if not N.Sencillo() then return true end
	return not N.AVANZADAS[clave]
end

-- La barra de la ventana de Alfa pregunta N.PaginaVisible por cada página
-- (motor/Alfa/UI/Options.lua, listed): sin páginas a la vista, una sección
-- no sale, y elegir una sección abre una de sus páginas a la vista.
-- (Hasta la primera ola de la 1.2.9 el núcleo envolvía la barra; ya no hace falta.)
N.EnvolverBarra = function() return true end

local function repintarBarra()
	local O = opciones()
	if O and O.frame and O.frame.IsShown and O.frame:IsShown() and O.RefreshNav then pcall(O.RefreshNav) end
end

if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "bienvenida.modo" or ruta == "bienvenida" or ruta == "" then repintarBarra() end
	end)
end

---------------------------------------------------------------------------
-- 1.7.9 (65): tu menú, a tu medida. Sencillo esconde una lista fija (N.AVANZADAS); esto esconde las TUYAS: las
-- páginas del menú que no abriste en N.MENU_DIAS días medidos (N.Uso cuenta las visitas). Nunca solo: una tarjeta en
-- Ajustes > Estilo y sonido (N.TarjetaMenu, no un aviso) las ofrece con casillas sin marcar, y esconder es tu clic.
-- Escondidas siguen en el buscador, con N.Abrir, sus comandos y sus enlaces (solo salen de la barra: listed en
-- motor/Alfa/UI/Options.lua pregunta N.PaginaVisible); la misma tarjeta las devuelve con un clic.
--   AlfaNucleoDB.nucleo.menu = { escondidas = { [página] = true }, ofertaNo = time }   (por cuenta)
--   N.PaginaEscondida(clave) -> bool ; N.MenuSinAbrir() -> { { key, nombre, seccion, icono } }, días
--   N.PaginasEscondidas() -> la misma forma ; N.EsconderPaginas(claves) -> n ; N.DevolverPaginas() -> n
--   N.MenuAhoraNo() ; N.TarjetaMenu(padre, alCambiar) -> bloque con :Refrescar()
---------------------------------------------------------------------------
N.MENU_DIAS = 7        -- 4 días no alcanzan para decir «nunca la abres»
N.MENU_APERTURAS = 10  -- y con Alfa abierta pocas veces, 0 visitas no dice nada
N.MENU_OTRA_VEZ = 30   -- días sin volver a ofrecer tras «Ahora no» (o tras decidir)
N.MENU_NUNCA = { inicio = true } -- (con ella abre la ventana)

local function ahora() return time and time() or 0 end

-- Solo lee (la barra pregunta por cada página en cada repintado: nada se crea aquí).
local function escondidas()
	local db = rawget(_G, "AlfaNucleoDB")
	local d = type(db) == "table" and db.nucleo
	local m = type(d) == "table" and d.menu
	return type(m) == "table" and type(m.escondidas) == "table" and m.escondidas or nil
end
function N.PaginaEscondida(clave)
	local e = escondidas()
	return e ~= nil and type(clave) == "string" and not N.MENU_NUNCA[clave] and e[clave] == true
end

function N.MenuDatos()
	local d = N.Datos("nucleo")
	local m = d.menu
	if type(m) ~= "table" then
		m = {}
		d.menu = m
	end
	if type(m.escondidas) ~= "table" then m.escondidas = {} end
	return m
end

-- Las páginas del menú que tú puedes esconder (Options.lua, O.PaginasDelMenu).
local function delMenu()
	local O = opciones()
	if not (type(O) == "table" and type(O.PaginasDelMenu) == "function") then return {} end
	local ok, l = N.Intentar("menu.paginas", O.PaginasDelMenu)
	return ok and type(l) == "table" and l or {}
end

function N.PaginasEscondidas()
	local out, e = {}, escondidas()
	if not e then return out end
	for _, p in ipairs(delMenu()) do
		if e[p.key] == true and not N.MENU_NUNCA[p.key] then out[#out + 1] = p end
	end
	return out
end

-- Las del menú con 0 visitas en N.MENU_DIAS días o más (y Alfa abierta N.MENU_APERTURAS veces). -> lista, días medidos
function N.MenuSinAbrir()
	local Us = N.Uso
	if not (type(Us) == "table" and type(Us.Datos) == "function") then return {}, 0 end
	local m = N.MenuDatos()
	local t = ahora()
	if (tonumber(m.ofertaNo) or 0) + N.MENU_OTRA_VEZ * 86400 > t then return {}, 0 end
	local u = Us.Datos()
	if (tonumber(u.aperturas) or 0) < N.MENU_APERTURAS then return {}, 0 end
	local out, dias = {}, nil
	for _, p in ipairs(delMenu()) do
		if not m.escondidas[p.key] and not N.MENU_NUNCA[p.key] then
			local x = type(u.p) == "table" and u.p[p.key] or nil
			local n = type(x) == "table" and tonumber(x.n) or 0
			local desde = math.max(tonumber(u.desde) or t, type(x) == "table" and tonumber(x.desde) or 0)
			local d = math.floor((t - desde) / 86400)
			if n == 0 and d >= N.MENU_DIAS then
				out[#out + 1] = p
				dias = math.min(dias or d, d)
			end
		end
	end
	return out, dias or 0
end

-- Esconde esas (solo las que el menú deja esconder). -> cuántas
function N.EsconderPaginas(claves)
	local m = N.MenuDatos()
	local vale = {}
	for _, p in ipairs(delMenu()) do vale[p.key] = true end
	local n = 0
	for _, k in ipairs(type(claves) == "table" and claves or {}) do
		if vale[k] and not N.MENU_NUNCA[k] and not m.escondidas[k] then
			m.escondidas[k] = true
			n = n + 1
		end
	end
	-- (lo que no marcaste también fue tu decisión: la oferta descansa)
	m.ofertaNo = ahora()
	if n > 0 then repintarBarra() end
	return n
end

-- Todas de vuelta al menú. -> cuántas
function N.DevolverPaginas()
	local m = N.MenuDatos()
	local n = 0
	for _ in pairs(m.escondidas) do n = n + 1 end
	m.escondidas = {}
	if n > 0 then repintarBarra() end
	return n
end

function N.MenuAhoraNo() N.MenuDatos().ofertaNo = ahora() end

-- La tarjeta de Ajustes > Estilo y sonido (Alfa_Bienvenida/Pagina.lua). Sin nada que ofrecer ni nada escondido, no sale.
-- alCambiar(): la página se vuelve a medir (un clic en una casilla cambia el pie).
function N.TarjetaMenu(padre, alCambiar)
	local K = N.Kit
	local L, ESP = K.L, K.ESP
	local b = K.Pila(padre, { espacio = ESP.s })
	local cabeza = b:Agregar(K.Barra(b))
	local casillas = b:Agregar(K.Casillas(b), { espacio = ESP.xs })
	local pie = b:Agregar(K.Barra(b), { espacio = ESP.xs })
	local fuera = b:Agregar(K.Barra(b))
	local marcadas = {}
	local function cambio()
		if type(alCambiar) == "function" then alCambiar() else b:Refrescar() end
	end
	casillas.alCambiar = function(clave, si)
		marcadas[clave] = si and true or nil
		cambio()
	end
	b.alfaMarcadas, b.Cabeza, b.Casillas, b.Pie, b.Fuera = marcadas, cabeza, casillas, pie, fuera -- (para el banco)
	N.MenuTarjeta = b
	function b:Refrescar()
		local lista, dias = N.MenuSinAbrir()
		local esc = N.PaginasEscondidas()
		local hay = {}
		for _, p in ipairs(lista) do hay[p.key] = true end
		for k in pairs(marcadas) do if not hay[k] then marcadas[k] = nil end end
		local ofrece = #lista > 0
		if ofrece then
			cabeza:Set({ icono = "ic-lista", tono = "acento", titulo = L["Tu menú, a tu medida"],
				texto = format(L["En %d días no abriste estas páginas. Marca las que quieras quitar del menú: siguen en el buscador y las devuelves con un clic."], dias),
				accion = { texto = L["Ahora no"], tipo = "secundario", alClic = function()
					N.MenuAhoraNo()
					cambio()
				end } })
			local datos, n = {}, 0
			for i, p in ipairs(lista) do
				datos[i] = { clave = p.key, icono = p.icono, titulo = p.nombre, texto = format(L["En %s"], p.seccion), elegida = marcadas[p.key] }
				if marcadas[p.key] then n = n + 1 end
			end
			casillas:Llenar(datos)
			pie:Set({ titulo = N.Plural(n, L["%d página marcada"], L["%d páginas marcadas"]),
				accion = { texto = L["Quitar del menú"], tipo = "primario", alClic = function()
					local claves = {}
					for _, p in ipairs(lista) do if marcadas[p.key] then claves[#claves + 1] = p.key end end
					for k in pairs(marcadas) do marcadas[k] = nil end
					N.EsconderPaginas(claves)
					cambio()
				end } })
			K.Mostrar(pie, n > 0)
		else
			K.Mostrar(pie, false)
		end
		K.Mostrar(cabeza, ofrece)
		K.Mostrar(casillas, ofrece)
		if #esc > 0 then
			local nombres = {}
			for i, p in ipairs(esc) do nombres[i] = p.nombre end
			fuera:Set({ icono = "ic-lista", tono = "neutro", titulo = L["Fuera de tu menú"],
				texto = format(L["%s. Siguen en el buscador de la ventana."], table.concat(nombres, ", ")),
				accion = { texto = #esc == 1 and L["Devolverla"] or L["Devolverlas"], tipo = "secundario", alClic = function()
					N.DevolverPaginas()
					cambio()
				end } })
		end
		K.Mostrar(fuera, #esc > 0)
		K.Mostrar(self, ofrece or #esc > 0)
	end
	return b
end
