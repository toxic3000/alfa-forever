-- Alfa - Enciclopedia: su página en la ventana de Alfa, los reemplazos de lo
-- que fue del motor y lo que usan los demás módulos (toxic3000 / La Jauría). GPL-3.0.
--
-- La página (Aventura > Enciclopedia) es un Tablero: arriba, en grande,
-- abrir la enciclopedia; debajo, un acceso por tipo (con cuántos hay cuando
-- los datos ya están cargados), lo último que consultaste y el atajo de
-- Alt+clic. Abrir la página no carga los datos: eso pasa al abrir la ventana.
--
-- Reemplaza el buscador del motor (SHOW_LOOKUP) y su sección de raros
-- (SHOW_RARES): Alt+clic en un objeto, /alfa lookup, /alfa rares, el aviso
-- de un raro y el buscador del selector de guías abren la enciclopedia.
--
--   AlfaEnciclopedia.Abrir(tipo, id)   tipo: "objeto" | "montura" | "mascota" | "pnj" | "mision" | "zona" | "raro"
--       o "guia" con id "montura" (Mi primera montura) o "legado" (Puntos del legado)
--       o el del motor ("item", "npc", "quest", "zone", "rare", "treasure", "object"...);
--       sin id abre ese tipo. AlfaEnciclopedia.Buscar(texto), .Cerrar(), .Visible()
--   AlfaEnciclopedia.Flecha(tipo, id) -> bool   la flecha al lugar más cercano de un PNJ o
--       raro ("npc", "rare", "pnj", "raro"); false si los datos no están o no se sabe dónde
--       (1.2.8, para «Buscar en todo Alfa» de la ventana de Ajustes)
--   AlfaEnciclopedia.BotinZona(ref)   (1.7.1: lo que sueltan los enemigos de una zona; sin ref, donde estás)
--   AlfaEnciclopedia.MiBlanco()   (1.7.0: la página de tu blanco, con todo lo que suelta)
--   AlfaEnciclopedia.Subtitulo(tipo, id) -> «Lo suelta X (20 %)» | nil   (1.5.0: de dónde sale, en corto)
--   AlfaEnciclopedia.Guiar(tipo, id, dueno) -> ok, texto   (1.5.0: el «Guíame» de su ficha, desde otro módulo)
-- 1.5.0: Alt+clic en un objeto (bolsas, botín, chat) abre su ficha (N.ClicObjeto,
-- ajuste lookup.altClick) sin el buscador del motor.

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local V, Cat = M.V, M.Cat
local ID = M.ID

local type, tostring, ipairs, format = type, tostring, ipairs, string.format

local vista

---------------------------------------------------------------------------
-- Lo que usan los demás
---------------------------------------------------------------------------
local API = type(AlfaEnciclopedia) == "table" and AlfaEnciclopedia or {}
AlfaEnciclopedia = API
API.version = 1

function API.Abrir(tipo, id)
	-- Un tipo sin id ("objeto" o "item", "pnj" o "npc"...): su lista entera.
	if type(tipo) == "string" and M.TIPO[tipo] and id == nil then return V.Abrir({ tipo = tipo, texto = "" }) end
	local kind = M.KindDe(tipo)
	if kind and id ~= nil then return V.Abrir({ kind = kind, id = id }) end
	if kind and M.TIPO_DE_KIND[kind] then return V.Abrir({ tipo = M.TIPO_DE_KIND[kind], texto = "" }) end
	return V.Abrir()
end
function API.Buscar(texto) return V.Abrir({ texto = texto }) end
-- 1.5.6 (A2): la tecla de la Enciclopedia (Bindings.xml): abre con el buscador listo para escribir
-- (lo que escribas, con su ficha y «Cómo se consigue» en cuanto aparece); otra vez, la cierra.
function API.Tecla()
	if V.Visible() then return V.Cerrar() end
	return V.Abrir({ foco = true })
end
BINDING_NAME_ALFA_ENCICLOPEDIA = L["Enciclopedia: ¿dónde se consigue…?"]
-- 1.7.0 (M7): «Mi blanco» (el botón de la ventana, su tecla y /alfa botin): la página de la criatura
-- que tienes en el blanco (o bajo el ratón), con todo lo que suelta. Otra vez, la cierra. En combate
-- no se abre ni se carga nada: llega al salir de la pelea (la que elegiste ahora). Un GUID secreto
-- (mazmorras, combate) no se lee: no se sabe quién es. -> "abierta" | "cerrada" | "combate" | nil
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
function API.MiBlanco()
	local Bl = M.Blanco
	local id, unidad
	for _, u in ipairs({ "target", "mouseover" }) do
		local x = Bl and Bl.IdDe(u)
		if x then id, unidad = x, u break end
	end
	if not id then
		N.Imprimir(L["Elige una criatura como blanco (o pon el ratón encima) y otra vez: verás todo lo que suelta."])
		return nil
	end
	-- (el nombre de una que Alfa no tiene en sus datos: lo dice el juego ahora)
	local nombre = UnitName and UnitName(unidad)
	if type(nombre) == "string" and not N.Secreto(nombre) and nombre ~= "" and not M.nombresPnj[id] then M.nombresPnj[id] = nombre end
	if enCombate() then
		N.FueraDeCombate("enciclopedia.miBlanco", function() V.Abrir({ kind = "npc", id = id }) end)
		N.Imprimir(L["Al salir de la pelea te enseño lo que suelta."])
		return "combate"
	end
	if V.Visible() then
		local a = type(V.est) == "table" and V.est.actual or nil
		if type(a) == "table" and (a.kind == "npc" or a.kind == "rare") and tostring(a.id) == tostring(id) then V.Cerrar() return "cerrada" end
	end
	V.Abrir({ kind = "npc", id = id })
	return "abierta"
end
BINDING_NAME_ALFA_BOTIN_BLANCO = L["Lo que suelta mi blanco"]
-- 1.7.1: los objetos que sueltan los enemigos de una zona (uiMapID), una mazmorra ("m<mapa>") o donde estás.
function API.BotinZona(ref)
	return V.Abrir({ tipo = "objeto", texto = "", filtros = { zona = ref or "aqui", orden = "probable" } })
end
-- 1.7.9: el botín de una banda o mazmorra, por jefe. ref: "m<mapa>" o el mapa (sin él, la banda donde estás o la
-- última que miraste); enc: su número de encuentro.
function API.BotinJefe(ref, enc)
	if enCombate() then
		N.FueraDeCombate("enciclopedia.botinJefe", function() API.BotinJefe(ref, enc) end)
		N.Imprimir(L["Al salir de la pelea te enseño lo que suelta."])
		return
	end
	if type(ref) == "number" then ref = "m" .. ref end
	return V.Abrir({ tipo = "objeto", texto = "", filtros = { zona = ref or M.BotinJefe.Ref(), jefe = enc, orden = "probable" } })
end
function API.Cerrar() return V.Cerrar() end
function API.Flecha(tipo, id)
	local kind = M.KindDe(tipo)
	if not (kind == "npc" or kind == "rare") or id == nil then return false end
	local C = M.Datos()
	if not (C and C.Npc) then return false end
	local ok, ent = pcall(C.Npc, id)
	if not (ok and type(ent) == "table" and type(ent.spawns) == "table" and ent.spawns[1]) then return false end
	local s = M.Lk.Nearest(ent.spawns, M.Aqui()) or ent.spawns[1]
	if not (s and s.map and s.x and s.y) then return false end
	V.Flecha({ map = s.map, x = s.x, y = s.y, f = s.f, z = s.z, nombre = ent.name })
	return true
end
function API.Visible() return V.Visible() end
-- 1.5.0: «Guíame» a algo desde otro módulo (Builds: «Cómo conseguirlo»), igual que el
-- botón de su ficha. -> ok, texto para el jugador | nil
function API.Guiar(tipo, id, dueno)
	local kind = M.KindDe(tipo)
	if not (kind and id ~= nil and M.F and M.F.Guiar) then return false end
	local ok, si, texto = pcall(M.F.Guiar, kind, tonumber(id) or id, nil, dueno, true)
	if not ok then return false end
	return si, texto
end
function API.Subtitulo(tipo, id)
	local kind = M.KindDe(tipo) or "item"
	if not (M.DatosListos() and id) then return nil end
	local ok, s = pcall(M.Lk.Subtitle, kind, tonumber(id) or id)
	return ok and s or nil
end
-- 1.5.0 (oleada 3): lo que se llama como `texto` en un tipo ("mision", "raro",
-- "pnj"...), para «Buscar en todo Alfa» de la ventana de Alfa. Solo con el
-- catálogo de ese tipo ya armado; si no, lo pide (fuera de combate) y da nil.
-- -> { { kind, id, title } } | nil, nombres que faltan por llegar | nil
-- 1.9.1: aviso(ok), si lo hay, corre cuando ese catálogo termina de armarse (el editor de planes repite su búsqueda).
function API.Resultados(tipo, texto, n, aviso)
	local Cat = M.Cat
	if not (Cat and Cat.Col and Cat.Listo and M.TIPO[tipo]) then return nil end
	if not Cat.Listo(tipo) then
		if Cat.Pedir and not (InCombatLockdown and InCombatLockdown()) then pcall(Cat.Pedir, tipo, aviso or function() end) end
		return nil
	end
	local ok, filas = pcall(Cat.Buscar, tipo, texto, {})
	if not (ok and type(filas) == "table") then return nil end
	local c = Cat.Col(tipo)
	local AD = rawget(_G, "AlfaDatos")
	local out = {}
	for k = 1, math.min(tonumber(n) or 5, #filas) do
		local i = filas[k]
		local id = c.id[i]
		local nombre = AD and type(AD.Nombre) == "function" and AD.Nombre(tipo == "raro" and "pnj" or tipo, id) or nil
		out[#out + 1] = { kind = Cat.Kind(c, i), id = id, title = nombre or tostring(id) }
	end
	return out, API.NombresFaltan(tipo)
end
function API.CatalogoListo(tipo) return M.Cat and M.Cat.Listo and M.Cat.Listo(tipo) or false end
-- 1.9.1: cuántos de ese tipo siguen sin nombre en el juego -> n | nil (ya están todos, o su catálogo no está armado)
function API.NombresFaltan(tipo)
	local Nm = M.Nombres
	if not (Nm and Nm.Avance) then return nil end
	local sabidos, total = Nm.Avance(tipo)
	return sabidos and total > sabidos and total - sabidos or nil
end
-- 2.0.0 (9): otra ventana busca `texto` y le faltan nombres: se piden al juego sin abrir la Enciclopedia, al mismo ritmo,
-- mientras vigente() sea cierto. alHallar() corre cuando llega uno que va con lo escrito. -> ¿se están pidiendo?
function API.PedirNombres(texto, tipo, vigente, alHallar)
	local Nm = M.Nombres
	return Nm and Nm.BuscarDesde and Nm.BuscarDesde(texto, tipo, vigente, alHallar) or false
end
-- 1.3.9: lo último que viste, para el Escritorio -> { { kind, id, nombre } }
function API.Recientes()
	local d = N.DatosPersonaje(ID)
	local out = {}
	for _, r in ipairs(type(d.recientes) == "table" and d.recientes or {}) do
		if type(r) == "table" and r.k and r.id ~= nil then
			local ok, nombre = pcall(M.Nombre, r.k, r.id)
			out[#out + 1] = { kind = r.k, id = r.id, nombre = ok and type(nombre) == "string" and nombre or tostring(r.id) }
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Reemplazos: la enciclopedia en lugar del buscador y los raros del motor
---------------------------------------------------------------------------
-- Una guía: en las guías de Alfa (AlfaGuia), si están.
local function abrirGuia(id)
	if M.F and M.F.AbrirGuia then return M.F.AbrirGuia(id) end
end

-- 1.5.0: Alt+clic en un objeto abre su ficha (antes lo hacía el buscador del motor).
local ultimoAlt
if N.ClicObjeto then
	N.ClicObjeto("Alfa_Enciclopedia", function(enlace, id)
		if not (IsAltKeyDown and IsAltKeyDown()) or IsShiftKeyDown and IsShiftKeyDown() or IsControlKeyDown and IsControlKeyDown() then return end
		if N.Ajuste and N.Ajuste("lookup.altClick") == false then return end
		-- 1.5.9: con el derecho es el candado de tus bolsas (Alfa_Bolsas/Candado.lua): la ficha lo tapaba.
		if GetMouseButtonClicked and GetMouseButtonClicked() == "RightButton" then return end
		id = tonumber(id) or (type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")))
		if not id then return end
		-- (una sola vez por clic, aunque llegue por dos lados)
		local t = GetTime and GetTime() or 0
		if ultimoAlt and ultimoAlt.id == id and t - ultimoAlt.t < 0.3 then return end
		ultimoAlt = { id = id, t = t }
		V.Abrir({ kind = "item", id = id })
	end)
end

N.Reemplazar("SHOW_LOOKUP", function(p)
	p = p or {}
	if p.alternar then return V.Alternar() end
	if p.tipo == "guide" and p.id then return abrirGuia(p.id) end
	V.Abrir({ texto = p.buscar, kind = p.tipo, id = p.id })
end, V.Visible)

N.Reemplazar("SHOW_RARES", function(p)
	p = p or {}
	if p.id ~= nil and (p.tipo == "rare" or p.tipo == "treasure") then
		return V.Abrir({ kind = p.tipo, id = p.id })
	end
	V.Abrir({ tipo = "raro" })
end, V.Visible)

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------
local function contar(tipo)
	local C = M.DatosListos()
	local meta = C and C.Meta and C.Meta()
	local c = type(meta) == "table" and type(meta.counts) == "table" and meta.counts
	if not c then return nil end
	local n = 0
	for _, k in ipairs(M.TIPO[tipo].kinds) do n = n + (tonumber(c[k]) or 0) end
	return n > 0 and n or nil
end

-- 1.5.7 (oficios, P5): una tarjeta de lo que la ventana ya enseña la cierra
-- (alterna, como «Bolsas» y «Banco» de «Tus personajes»): antes el clic volvía a
-- abrir lo mismo y no pasaba nada que se viera.
local function yaAbierta(kind, id)
	if not (V.Visible and V.Visible()) then return false end
	local a = type(V.est) == "table" and V.est.actual or nil
	return type(a) == "table" and a.kind == kind and tostring(a.id) == tostring(id)
end
M.YaAbiertaEnciclopedia = yaAbierta
local function abrirOCerrar(kind, id)
	if yaAbierta(kind, id) then V.Cerrar() else V.Abrir({ kind = kind, id = id }) end
end

local function opciones()
	local out = {}
	for _, t in ipairs(M.TIPOS) do
		local n = contar(t.clave)
		local ins = n and { { M.Miles(n), "neutro" } } or nil
		-- Monturas y mascotas: cuántas tienes (cuando ya se armaron).
		if (t.clave == "montura" or t.clave == "mascota") and M.Col then
			local tienes, total, sabe = M.Col.Cuenta(t.clave)
			if sabe then ins = { { format(L["Tienes %d de %d"], tienes, total), "exito" } } end
		end
		out[#out + 1] = {
			icono = t.icono, titulo = t.texto, texto = t.descripcion, insignias = ins,
			alClic = function() V.Abrir({ tipo = t.clave }) end,
		}
	end
	-- Las guías.
	out[#out + 1] = { icono = "ic-huella", titulo = L["Mi primera montura"],
		texto = L["Qué necesitas a tu nivel: la equitación, el oro, a quién ir y tu montura de clase."],
		alClic = function() abrirOCerrar("guia", "montura") end }
	local disp = M.Legado and M.Legado.Resumen()
	out[#out + 1] = { icono = "ic-nivel", titulo = L["Puntos del legado"],
		texto = L["Qué son, cómo se gana cada uno, en qué se gastan y cuántos tienes."],
		insignias = disp and disp > 0 and { { format(L["%d para gastar"], disp), "exito" } } or nil,
		alClic = function() abrirOCerrar("guia", "legado") end }
	return out
end

local ICONO = { item = "ic-bolsas", mount = "ic-huella", pet = "ic-lobo", recipe = "ic-oficios", tabard = "ic-bolsas",
	npc = "ic-personajes", rare = "ic-raros", treasure = "ic-raros", object = "ic-recoleccion", quest = "ic-misiones", zone = "ic-mapa",
	mountspell = "ic-huella", guia = "ic-guia" }
local CLASE = { item = L["Objeto"], mount = L["Montura"], pet = L["Mascota"], recipe = L["Receta"], tabard = L["Tabardo"],
	npc = L["PNJ"], rare = L["Raro"], treasure = L["Tesoro"], object = L["Objeto del mundo"], quest = L["Misión"], zone = L["Zona"],
	mountspell = L["Montura"], guia = L["Guía"] }

-- Lo último que consultaste: tarjetas compactas (solo si hay).
local function recientes(padre)
	local b = K.Pila(padre, { espacio = K.ESP.m })
	b.Seccion = b:Agregar(K.Seccion(b, L["Lo último que consultaste"]))
	b.Rejilla = b:Agregar(K.Rejilla(b, { min = 240, gap = K.ESP.s, variante = "compacta" }), { espacio = K.ESP.s })
	function b:Llenar()
		local d = N.DatosPersonaje(ID)
		local lista = type(d.recientes) == "table" and d.recientes or {}
		local datos = {}
		for i = 1, math.min(8, #lista) do
			local r = lista[i]
			if type(r) == "table" and r.k and r.id ~= nil then
				local nombre = M.DatosListos() and M.NombreSiSe(r.k, r.id) or nil
				datos[#datos + 1] = { variante = "compacta", icono = ICONO[r.k] or "ic-enciclopedia",
					titulo = nombre or r.nombre or tostring(r.id), texto = CLASE[r.k],
					alClic = function() abrirOCerrar(r.k, r.id) end }
				if nombre then r.nombre = nombre end
			end
		end
		self.Rejilla:Llenar(datos)
		K.Mostrar(self, #datos > 0)
	end
	return b
end

M.BUSQUEDAS_VISIBLES = 3 -- 1.8.9 (E1)
-- 1.7.1: las búsquedas ya hechas y las tuyas, a un clic.
local function busquedas(padre)
	local b = K.Pila(padre, { espacio = K.ESP.m })
	b.Seccion = b:Agregar(K.Seccion(b, L["Búsquedas a un clic"]))
	b.Rejilla = b:Agregar(K.Rejilla(b, { min = 240, gap = K.ESP.s, variante = "compacta" }), { espacio = K.ESP.s })
	function b:Llenar()
		local Bq, datos = M.Busquedas, {}
		-- 1.8.9 (paginas, E1): las tuyas primero; de las ya hechas, tres a la vista y «Ver todas» (eran 6 tarjetas que decían «Ya hecha»).
		for _, x in ipairs(Bq.Tuyas()) do
			datos[#datos + 1] = { variante = "compacta", icono = M.TIPO[x.tipo].icono, titulo = x.nombre, texto = L["Tuya"],
				alClic = function() V.UsarBusqueda(x) end }
		end
		local todas = M.masBusquedas == true
		for i, x in ipairs(Bq.LISTAS) do
			if todas or i <= M.BUSQUEDAS_VISIBLES then
				datos[#datos + 1] = { variante = "compacta", icono = x.icono, titulo = x.nombre, texto = L["Ya hecha"], ayuda = x.ayuda,
					alClic = function() V.UsarBusqueda(x) end }
			end
		end
		if #Bq.LISTAS > M.BUSQUEDAS_VISIBLES then
			datos[#datos + 1] = { variante = "compacta", icono = todas and "ic-cerrar" or "ic-mas",
				titulo = todas and L["Ver menos"] or L["Ver todas"],
				texto = todas and "" or format(L["%d más"], #Bq.LISTAS - M.BUSQUEDAS_VISIBLES),
				alClic = function() M.masBusquedas = not todas M.alRecientes() end }
		end
		self.Rejilla:Llenar(datos)
	end
	return b
end

local function atajos(padre)
	local g = K.GrupoAjustes(padre, { titulo = L["Atajos"] })
	g:Fila({ titulo = L["Alt+clic en un objeto abre su ficha"],
		texto = L["En tus bolsas, el botín, el chat o cualquier enlace: Alt+clic abre la guía para conseguirlo o, si no hay, su ficha en la enciclopedia."],
		control = function(fila) return K.Interruptor(fila, { clave = "lookup.altClick" }) end })
	-- 1.3.7: el cuadro de un objeto al pasar el ratón por la lista (Cuadro.lua).
	g:Fila({ titulo = L["Cuadro del objeto al pasar el ratón"],
		texto = L["Cuánto esperar con el ratón quieto antes de enseñarlo. Con Mayús lo ves al momento y comparado con tu equipo; con clic derecho, comparar y más."],
		control = function(fila)
			return K.Desplegable(fila, { clave = ID .. ".cuadro", ancho = 220, opciones = M.Cuadro.OPCIONES })
		end })
	g:Fila({ titulo = L["Comando"], texto = L["/alfa enciclopedia abre la ventana; /alfa enciclopedia <texto> busca de una vez."] })
	return g
end

local function construir(view)
	local ui = {}
	local t = K.Tablero(view, { margen = N.MargenPagina(), accion = "accion", tituloOpciones = L["Qué quieres buscar"], min = 240 })
	ui.busquedas = t:AgregarBloque(busquedas(t.Extra))
	ui.recientes = t:AgregarBloque(recientes(t.Extra), { espacio = K.ESP.xl })
	ui.atajos = t:AgregarBloque(atajos(t.Extra), { espacio = K.ESP.xl })
	K.EnPagina(view, t, function()
		t:SetAccion({
			icono = "ic-enciclopedia", sobre = M.Mayus(L["La enciclopedia de La Jauría"]), titulo = L["Busca cualquier cosa del juego"],
			texto = L["Todos los objetos, monturas, mascotas, PNJ, misiones, zonas y raros, aunque no los tengas: quién lo suelta y con qué probabilidad, quién lo vende y dónde, qué misión lo da y cómo llegar."],
			accion = { texto = L["Abrir la enciclopedia"], icono = "ic-buscar", alClic = function() V.Abrir() end },
		})
		t:SetOpciones(opciones(), L["Qué quieres buscar"])
		ui.busquedas:Llenar()
		ui.recientes:Llenar()
		ui.atajos:Refrescar()
	end)
	vista = view
end

M.alRecientes = function() if vista then N.RehacerPagina(vista) end end
N.Escuchar("ALFA_DATOS_LISTOS", function() if vista then N.RehacerPagina(vista) end end)

N.Modulo({
	id = ID, nombre = L["Enciclopedia"], icono = "ic-enciclopedia", orden = 25, seccion = "aventura",
	-- 1.3.6: subtítulo corto (la ventana esconde los de más de 60 letras).
	subtitulo = L["Todo el juego: objetos, monturas, PNJ, misiones y más."],
	construir = construir,
	-- 1.3.7: Cuadro.lua; cerrarAlGuiar: Fichas.lua; 1.5.0 (R60) fichaBlanco: Blanco.lua
	ajustes = { cuadro = "normal", cerrarAlGuiar = true, fichaBlanco = true },
	controles = {
		{ kind = "toggle", key = ID .. ".cerrarAlGuiar", label = L["Cerrar la Enciclopedia al darle «Guíame»"],
			help = L["Al arrancar la guía se cierra (y la ventana de Alfa, si de ahí vino): queda la flecha y el rastreador."],
			search = "guide me, close, encyclopedia, guiame, cerrar" },
		{ kind = "toggle", key = ID .. ".fichaBlanco", label = L["Lo que sabe de un PNJ, en su globo"],
			help = L["Al pasar el ratón por un PNJ: las misiones que tiene para ti, lo que vende, lo que suelta con su % y lo que deja matarlo. Nunca en combate."],
			search = "npc tooltip, quests, sells, drops, pnj, globo, vende, suelta" },
		{ kind = "dropdown", key = ID .. ".cuadro", label = L["Cuadro del objeto al pasar el ratón"],
			help = L["Cuánto esperar con el ratón quieto antes de enseñarlo. Con Mayús lo ves al momento y comparado con tu equipo; con clic derecho, comparar y más."],
			choices = (function()
				local t = {}
				for _, o in ipairs(M.Cuadro.OPCIONES) do t[#t + 1] = { value = o.valor, label = o.texto } end
				return t
			end)(),
			search = "tooltip, delay, hover, compare, encyclopedia, item tooltip" },
	},
})

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function comando(resto)
	resto = type(resto) == "string" and resto:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if resto == "" then return V.Alternar() end
	V.Abrir({ texto = resto })
end
N.Comando("enciclopedia", comando, L["abre la Enciclopedia (o busca: /alfa enciclopedia <texto>)"])
N.Comando("wiki", comando, L["lo mismo que /alfa enciclopedia"])
N.Comando("botin", function(resto)
	resto = type(resto) == "string" and resto:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if resto:lower() == "zona" then return API.BotinZona() end -- 1.7.1
	if resto:lower() == "jefes" then return API.BotinJefe() end -- 1.7.9
	if resto ~= "" then return V.Abrir({ tipo = "pnj", texto = resto }) end
	API.MiBlanco()
end, L["todo lo que suelta tu blanco, con su % (o búscala: /alfa botin <criatura>; /alfa botin zona, lo que cae donde estás)"])
N.Comando("monturas", function() V.Abrir({ tipo = "montura" }) end, L["abre las monturas de la Enciclopedia"])
N.Comando("mascotas", function() V.Abrir({ tipo = "mascota" }) end, L["abre las mascotas de la Enciclopedia"])
N.Comando("legado", function() V.Abrir({ kind = "guia", id = "legado" }) end, L["abre la guía de los puntos del legado"])
