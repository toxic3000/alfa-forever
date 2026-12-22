-- Alfa - Bolsas (toxic3000 / La Jauría). GPL-3.0.
--
-- Tus bolsas y tu banco en una sola ventana de Alfa, con tres vistas (todo
-- junto, por categorías o por bolsa), la barra de las bolsas equipadas,
-- ordenar, buscar, marcas sobre cada objeto, el inventario de todos tus
-- personajes (también en el cuadro de cada objeto), depositar rápido y
-- comprar espacio en el banco, y qué vender o conservar cuando las bolsas se
-- empiezan a llenar. Todo con código propio.
--
-- Archivos (en el orden del .toc):
--   Bolsas.lua       registro del módulo, ajustes y utilidades comunes (este)
--   Datos.lua        el registro por personaje y los conteos del cuadro de objeto
--   Objetos.lua      datos de cada objeto, categorías y búsqueda
--   Botones.lua      los botones de objeto (seguros en vivo, de foto) y sus marcas
--   Lotes.lua        mover objetos por lotes tras un clic (depositar, vender)
--   Banco.lua        depositar rápido y comprar espacio en el banco
--   Sugerencias.lua  qué vender o conservar cuando las bolsas se llenan
--   Barra.lua        la barra de las bolsas equipadas (ver, cambiar, resaltar)
--   Ventana.lua      las ventanas de bolsas y de banco
--   Reemplazo.lua    abrir la ventana de Alfa en lugar de las bolsas de Blizzard
--   Pagina.lua       la página "Bolsas" en la ventana de Alfa

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

M.N, M.L = N, L

-- 1.5.0: las comodidades propias (Alfa_Comodidades, AlfaComodidades), sin el
-- motor: las marcas, lo protegido, lo que se vende solo. Carga después de
-- Bolsas: se busca al usarlo.
function M.Comodidades()
	local C = rawget(_G, "AlfaComodidades")
	return type(C) == "table" and C or nil
end

-- 1.5.6 (L1): vender es la única venta de Alfa (AlfaComodidades.Vender,
-- Alfa_Comodidades/Mercader.lua): las mismas reglas, una sola línea en el chat
-- y «[Ver lo que vendí]» con «Recomprar». Antes Bolsas tenía dos bucles propios.
function M.Vendiendo()
	local C = M.Comodidades()
	return C and type(C.Vendiendo) == "function" and C.Vendiendo() and true or false
end
function M.CancelarVenta()
	local C = M.Comodidades()
	if C and type(C.CancelarVenta) == "function" then C.CancelarVenta() end
end
function M.AvanceVenta()
	local C = M.Comodidades()
	if C and type(C.AvanceVenta) == "function" then return C.AvanceVenta() end
	return nil
end
-- -> true si empezó
function M.Vender(lista, op)
	local C = M.Comodidades()
	if not (C and type(C.Vender) == "function") then
		N.Imprimir(L["Para vender desde aquí, prende el módulo «Ayudas automáticas»."])
		return false
	end
	return C.Vender(lista, op) and true or false
end

-- 1.5.0 (R48): lo que tus misiones piden de un objeto, sin el motor: qué
-- misiones lo piden (los datos de Alfa, AlfaDatos.PideObjeto) y, de las que
-- llevas en tu registro, cuánto falta según el juego (C_QuestLog: el objetivo
-- de objeto con su nombre; si el juego no lo dice, la cuenta de los datos
-- menos lo que llevas en las bolsas). Nunca en combate (los datos no se cargan
-- en combate); sin datos, nada.
-- -> falta (0 si nada), título de la misión que más pide, qid
local function nombreObjeto(id)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI.GetItemNameByID
	if type(f) ~= "function" then return nil end
	local ok, s = pcall(f, id)
	s = ok and N.Leer(s)
	return type(s) == "string" and s ~= "" and s or nil
end

-- cargar: cargar los datos si faltan (al aceptar, con el banco); sin él (al
-- pintar las bolsas) solo si ya están, con sus índices armados.
function M.FaltaDeMisiones(id, cargar)
	id = tonumber(id)
	local AD = rawget(_G, "AlfaDatos")
	local Cl = N.Cliente
	if not (id and type(AD) == "table" and AD.PideObjeto and AD.Mision and Cl and Cl.EnMision) then return 0 end
	if InCombatLockdown and InCombatLockdown() then return 0 end
	if AD.Listo and not AD.Listo() then
		if not (cargar and AD.Cargar and AD.Cargar()) then return 0 end
	end
	if not cargar and AD.IndicesListos and not AD.IndicesListos() then return 0 end
	local ok, qs = pcall(AD.PideObjeto, id)
	if not ok or type(qs) ~= "table" then return 0 end
	local nombre
	local mas, titulo, deCual = 0, nil, nil
	for _, q in ipairs(qs) do
		if Cl.EnMision(q) and not (Cl.ListaParaEntregar and Cl.ListaParaEntregar(q)) then
			local f
			local objs = Cl.ObjetivosMision and Cl.ObjetivosMision(q)
			if type(objs) == "table" then
				nombre = nombre or nombreObjeto(id)
				local deObjeto, uno = 0, nil
				for _, o in ipairs(objs) do
					if o.type == "item" then
						deObjeto = deObjeto + 1
						uno = uno or o
						if nombre and type(o.text) == "string" and o.text:find(nombre, 1, true) then
							f = o.finished and 0 or math.max(0, (o.numRequired or 0) - (o.numFulfilled or 0))
						end
					end
				end
				if f == nil and deObjeto == 1 and uno then
					f = uno.finished and 0 or math.max(0, (uno.numRequired or 0) - (uno.numFulfilled or 0))
				end
			end
			if f == nil then
				local okM, m = pcall(AD.Mision, q)
				local ob = okM and type(m) == "table" and m.objetivos
				for i = 1, type(ob) == "table" and #ob - 1 or 0, 3 do
					if ob[i] == 2 and ob[i + 1] == id then
						f = math.max(0, (tonumber(ob[i + 2]) or 1) - ((Cl.CuantosObjetos and Cl.CuantosObjetos(id)) or 0))
					end
				end
			end
			if (f or 0) > mas then
				mas, deCual = f, q
				titulo = Cl.TituloMision and Cl.TituloMision(q) or nil
			end
		end
	end
	return mas, titulo, deCual
end

-- Lo que la guía pide para un paso de más adelante (no se deposita ni se vende).
function M.GuardaLaGuia(id)
	local C = M.Comodidades()
	return C and type(C.LoProtege) == "function" and C.LoProtege("guia", id) or false
end
-- 1.8.5 (encontrar 7): un objeto de misión que ya no le sirve a ninguna. Todas las misiones que lo piden (los datos de
-- Alfa, AlfaDatos.PideObjeto) ya las entregaste y ninguna está en tu registro, ni se repite. Hasta aquí esas cosas
-- se quedaban en las bolsas para siempre (el candado de «misión» no las dejaba vender ni tirar, y nadie las
-- ofrecía). Sin los datos de Alfa a la mano, o en pelea, nadie sobra: nunca los carga. Se guarda la respuesta por
-- objeto hasta que tu registro cambia.
local sobraMision = {}
local function olvidarSobra() sobraMision = {} if M.Sugerencias and M.Sugerencias.Invalidar then M.Sugerencias.Invalidar() end end
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do N.Evento(ev, olvidarSobra) end
function M.SobraDeMisiones(id)
	id = tonumber(id)
	if not id then return false end
	local c = sobraMision[id]
	if c ~= nil then return c end
	local AD = rawget(_G, "AlfaDatos")
	local Cl = N.Cliente
	if not (type(AD) == "table" and AD.PideObjeto and AD.IndicesListos and Cl and Cl.EnMision and Cl.MisionHecha) then return false end
	if (InCombatLockdown and InCombatLockdown()) or not AD.IndicesListos() then return false end
	local ok, qs = pcall(AD.PideObjeto, id)
	if not (ok and type(qs) == "table" and #qs > 0) then return false end
	local sobra = true
	for _, q in ipairs(qs) do
		-- (una repetible se puede volver a tomar: «repite» en lo entregado hoy; su objeto no sobra)
		if Cl.EnMision(q) or not Cl.MisionHecha(q) or (Cl.Entregadas and Cl.Entregadas[q] == "repite") then sobra = false break end
	end
	sobraMision[id] = sobra
	return sobra
end

M.ID = "bolsas"

local type, tonumber, pairs, pcall = type, tonumber, pairs, pcall
local format = string.format

---------------------------------------------------------------------------
-- Ajustes (AlfaDB.settings.bolsas)
---------------------------------------------------------------------------

M.AJUSTES = {
	vista = "categorias",     -- "una" (todo junto) | "categorias" | "bolsa"
	tamIcono = 36,            -- lado de cada casilla, en puntos
	columnas = 10,            -- casillas por fila
	reemplazar = true,        -- abrir la ventana de Alfa en lugar de las bolsas de Blizzard
	banco = true,             -- y en lugar del banco de Blizzard
	llavero = true,           -- mostrar el llavero junto a las bolsas
	ordenar = true,           -- el botón Ordenar
	ordenarInverso = false,   -- ordenar de derecha a izquierda
	marcaNivel = true,        -- nivel de objeto
	marcaCalidad = true,      -- borde del color de la calidad
	marcaChatarra = true,     -- moneda sobre la chatarra
	marcaNuevos = true,       -- brillo en los objetos nuevos
	marcaMejora = true,       -- flecha de mejora
	marcaMision = true,       -- marca de objeto de misión (el marco dorado fijo)
	brilloMision = true,      -- los objetos de misión brillan (borde que late e insignia «!»)
	cuadroConteo = true,      -- "Tienes 12 (...)" en el cuadro de cada objeto
	barra = true,             -- la barra de las bolsas equipadas en la ventana
	avisoLleno = true,        -- avisar (y sugerir qué vender) cuando se llenan
	avisoLibres = 4,          -- ... al quedar estas casillas libres o menos
	-- 1.5.7 (P1, P3): se fueron avisoCasiLleno (un solo aviso, con avisoLibres) y
	-- ponteEsto (un solo interruptor: qol.wearOffer). Migración 12 (Alfa_Bienvenida/Pasos.lua).
	queGuardar = true,        -- 1.2.9: qué guardar en el banco o para otro personaje (Guardar.lua)
	conjuntos = true,         -- 1.3.0: conjuntos de equipo con nombre (Conjuntos.lua)
	comparar = true,          -- 1.3.0: +/- contra lo que llevas, en el cuadro del equipo (Comparar.lua)
	buscarTodos = true,       -- 1.3.0: buscar en todos tus personajes, en la página (Todos.lua)
	acomodar = true,          -- 1.3.0: el botón «Acomodar» (Acomodar.lua)
	barraConjuntos = false,   -- 1.4.0: apagado (tapaba las pestañas de Forever; migración 5). 1.3.7: un botón por conjunto junto a tu personaje (Cambio.lua)
	nivelPersonaje = true,    -- 1.3.7: nivel de objeto y durabilidad en tu personaje y la inspección (Ranuras.lua)
	atajos = true,            -- 1.3.7: «3 nuevos» y «1 mejora» en la búsqueda, a un clic (Atajos.lua)
	separar = true,           -- 1.3.8: el botón «Separar»: subasta o vendedor (Separar.lua)
	candado = true,           -- 1.3.8: el candado de objetos: no se borra ni se vende por error (Candado.lua)
	candadoAuto = true,       -- 1.3.8: candado solo en lo épico, de misión, la piedra de hogar y tus conjuntos
	candadoCuenta = false,    -- 1.3.8: los candados nuevos valen para toda la cuenta
	separarEpicos = false,    -- 1.3.9: «Separar» marca también lo épico con candado que vale para la subasta
	sobra = true,             -- 1.3.9: el botón «Lo que me sobra»: vender o mandar a otro personaje (Sobra.lua)
	ordenarModo = "juego",    -- 1.3.9: "juego" (el del juego) | "tipo" | "calidad" | "nombre" (Ordenar.lua)
	ordenarCandado = false,   -- 1.3.9: Ordenar deja en su lugar lo que tiene candado (con el orden de Alfa)
	porAbrir = true,          -- 1.4.0 (diario): «Abrir» lo que se abre y «Aprender» las recetas nuevas (Abrir.lua)
	paraMisiones = true,      -- 1.4.0 (diario): lo que piden tus misiones y está en tu banco (ParaMisiones.lua)
	deposito = "banco",       -- lo último que elegiste en "Depositar"
}

M.VISTAS = { una = true, categorias = true, bolsa = true, uso = true } -- 1.4.3 (52): «uso» (Uso.lua)

-- Para la búsqueda de ajustes de la ventana de Alfa (la página es propia,
-- Pagina.lua): los mismos ajustes que la página, con su texto.
local function clave(k) return M.ID .. "." .. k end
local function apagado(k) return function() return not M.Get(k) end end
local function entero(v) return tostring(math.floor(v + 0.5)) end

-- "Objetos de misión": un solo selector para brilloMision y marcaMision
-- (brilloMision manda, Botones.lua), igual que en la página.
local function misionActual()
	if M.Get("brilloMision") then return "brillo" end
	return M.Get("marcaMision") and "marco" or "nada"
end

local CONTROLES = {
	{ kind = "dropdown", key = clave("vista"), label = L["Vista"],
		help = L["Todo junto muestra cada casilla en su lugar; por categorías agrupa equipo, consumibles, misiones y materiales; por bolsa pone cada bolsa en su bloque."],
		choices = { { value = "una", label = L["Todo junto"] }, { value = "categorias", label = L["Categorías"] }, { value = "bolsa", label = L["Por bolsa"] }, { value = "uso", label = L["Por uso"] } },
		get = function() return M.Vista() end, set = function(v) M.Set("vista", v) end,
		search = "bag view, categories, all in one, by bag" },
	{ kind = "slider", key = clave("tamIcono"), label = L["Tamaño de las casillas"], help = L["Qué tan grande se ve cada casilla."],
		min = 28, max = 48, step = 1, format = function(v) return math.floor(v + 0.5) .. " px" end, search = "icon size, slot size" },
	{ kind = "slider", key = clave("columnas"), label = L["Columnas"], help = L["Cuántas casillas caben en cada fila."],
		min = 6, max = 20, step = 1, format = entero, search = "columns, width" },
	{ kind = "toggle", key = clave("barra"), label = L["Barra de tus bolsas"],
		help = L["Arriba de la ventana, cada bolsa equipada con su espacio: pasa el ratón para resaltar lo que lleva y arrastra otra bolsa para cambiarla."],
		search = "bag bar, equipped bags" },
	{ kind = "toggle", key = clave("llavero"), label = L["Mostrar el llavero"], help = L["Tus llaves junto a tus bolsas."], search = "keyring, keys" },
	{ kind = "toggle", key = clave("reemplazar"), label = L["Usar las bolsas de Alfa"],
		help = L["La B, Mayús+B, la tecla de cada bolsa y los comerciantes abren la ventana de Alfa. Apágalo para volver a las del juego."],
		search = "replace bags, blizzard bags, one bag" },
	{ kind = "toggle", key = clave("banco"), label = L["Usar el banco de Alfa"], child = true, disabled = apagado("reemplazar"),
		help = L["Al hablar con un banquero se abre el banco de Alfa, con depositar rápido. La primera visita de cada personaje muestra el del juego: así recibe su primera pestaña."],
		search = "bank, replace bank" },
	{ kind = "toggle", key = clave("ordenar"), label = L["Botón Ordenar"], help = L["Junta los montones y acomoda tus objetos con un clic."], search = "sort, sort button" },
	-- 1.3.9: tu orden y el candado (Ordenar.lua).
	{ kind = "dropdown", key = clave("ordenarModo"), label = L["Cómo ordenar"], child = true, disabled = apagado("ordenar"),
		help = L["Como el juego, o el orden de Alfa: por tipo (equipo, consumibles, materiales… y la chatarra al final), por calidad o por nombre."],
		choices = { { value = "juego", label = L["Como el juego"] }, { value = "tipo", label = L["Por tipo"] },
			{ value = "calidad", label = L["Por calidad"] }, { value = "nombre", label = L["Por nombre"] } },
		search = "sort order, sort by type, sort by quality, sort by name" },
	{ kind = "toggle", key = clave("ordenarCandado"), label = L["No mover lo que tiene candado"], child = true, disabled = apagado("ordenar"),
		help = L["Al ordenar, lo que tiene candado se queda en su casilla y lo demás se acomoda alrededor."],
		search = "sort, locked items, keep in place" },
	{ kind = "toggle", key = clave("ordenarInverso"), label = L["Ordenar de derecha a izquierda"], child = true, disabled = apagado("ordenar"),
		help = L["Los objetos se juntan al final de tus bolsas en lugar de al principio."], search = "reverse sort" },
	-- 1.5.7 (P1): un solo aviso, un solo umbral y el botón para hacer lugar (de 5 ajustes a 3).
	{ kind = "toggle", key = clave("avisoLleno"), label = L["Avisarme cuando se llenen"],
		help = L["Al quedar pocas casillas, un aviso con lo primero que puedes soltar y una franja en tus bolsas con qué vender, qué conservar y a qué comerciante ir."],
		search = "bags full, sell, junk, bags almost full, free slots, sell junk, bolsas llenas, casi llenas" },
	{ kind = "slider", key = clave("avisoLibres"), label = L["Avisar cuando queden"], min = 1, max = 10, step = 1, format = entero,
		child = true, disabled = apagado("avisoLleno"), help = L["Cuántas casillas libres quedan cuando Alfa te avisa (y sale el botón para hacer lugar)."], search = "free slots" },
	{ kind = "toggle", key = "qol.bagSpace", label = L["Con el botón para hacer lugar"], child = true, disabled = apagado("avisoLleno"),
		help = L["Junto al aviso, un botón con lo mismo que nombra el aviso para tirarlo con dos clics. Puedes ponerle tecla."],
		search = "bag space button, destroy, make room, hacer lugar, tirar" },
	-- 1.5.7 (P3): «Ponte esto» con un solo interruptor, el de Comodidades (qol.wearOffer).
	{ kind = "toggle", key = "qol.wearOffer", label = L["«Ponte esto» con el equipo mejor"],
		help = L["Cuando te llega equipo mejor que lo que llevas puesto, un aviso con un botón para ponértelo (solo con tu clic y fuera de combate)."],
		search = "upgrade, equip, wear it, better gear" },
	{ kind = "toggle", key = clave("queGuardar"), label = L["Sugerir qué guardar"],
		help = L["En esta página, lo que te sirve más en el banco o con otro personaje: materiales de sus recetas, lo que piden sus misiones y equipo que tu clase no usa."],
		search = "bank, store, alts, boe, what to keep" },
	{ kind = "toggle", key = clave("conjuntos"), label = L["Conjuntos de equipo"],
		help = L["Guarda lo que llevas puesto con un nombre (curar, daño, pesca…) y póntelo con un clic, fuera de combate."],
		search = "gear sets, equipment sets, outfits, swap gear" },
	{ kind = "toggle", key = clave("barraConjuntos"), label = L["Botones de tus conjuntos"], child = true, disabled = apagado("conjuntos"),
		help = L["Junto a la ventana de tu personaje, un botón por conjunto. En combate te cambia las armas al momento y lo demás al terminar. Clic derecho: ponértelo al salir de cada combate."],
		search = "gear set buttons, quick swap, weapon swap, combat" },
	{ kind = "toggle", key = clave("nivelPersonaje"), label = L["Nivel y durabilidad en tu personaje"],
		help = L["En la ventana de tu personaje y al inspeccionar a alguien: el nivel de objeto de cada pieza y, si se está gastando, cuánto le queda."],
		search = "item level, ilvl, durability, character sheet, paper doll, inspect" },
	{ kind = "toggle", key = clave("comparar"), label = L["Comparar con lo que llevas"],
		help = L["En el cuadro de cada pieza de equipo: lo que ganas y lo que pierdes contra lo que llevas puesto, con números."],
		search = "compare gear, stats, tooltip, upgrade" },
	{ kind = "toggle", key = clave("buscarTodos"), label = L["Buscar en todos tus personajes"],
		help = L["En esta página, un buscador por las bolsas, bancos y equipo de todos tus personajes, con filtros de tipo, calidad y personaje."],
		search = "search alts, find item, all characters" },
	{ kind = "toggle", key = clave("acomodar"), label = L["Botón «Acomodar»"],
		help = L["En tus bolsas: con un comerciante vende tu chatarra; con un banquero guarda tus materiales. Con tu clic."],
		search = "tidy, clean bags, sell junk, deposit materials" },
	-- 1.3.8: el candado de objetos (Candado.lua).
	{ kind = "toggle", key = clave("candado"), label = L["Candado de objetos"],
		help = L["Alt+clic derecho sobre un objeto de tus bolsas le pone o le quita el candado. Con candado no se borra, no se vende y nada de Alfa lo toca."],
		search = "item lock, lock, protect, delete, sell, padlock" },
	{ kind = "toggle", key = clave("candadoAuto"), label = L["Candado automático"], child = true, disabled = apagado("candado"),
		help = L["Sin que hagas nada: lo épico y legendario, lo de misiones, tu piedra de hogar, lo de tus conjuntos de equipo, tus herramientas de oficio (caña, pico, martillo, cuchillo) y lo que te lleva de viaje."],
		search = "auto lock, epic, quest items, hearthstone, gear sets, tools, fishing pole, mining pick, mount" },
	-- 1.3.9
	{ kind = "toggle", key = clave("separarEpicos"), label = L["«Separar»: lo épico con candado a la subasta"],
		help = L["Con «Separar», lo épico que tiene candado también sale con el martillo si vale más en la subasta. El candado sigue: no se vende ni se borra."],
		search = "separate, epic, auction, locked" },
	{ kind = "toggle", key = clave("sobra"), label = L["Botón «Lo que me sobra»"],
		help = L["En tus bolsas: lo que te sobra para venderlo de un clic con un comerciante o mandárselo a otro de tus personajes desde el buzón. Nunca toca lo que tiene candado."],
		search = "leftovers, surplus, sell, send to alt, mail" },
	-- 1.4.0 (diario)
	{ kind = "toggle", key = clave("porAbrir"), label = L["Marcar lo que se abre y las recetas por aprender"],
		help = L["En tus bolsas, una marca en la esquina de lo que se abre (almejas, cajas) y de las recetas que ya puedes aprender: clic derecho y listo. Si llega una bolsa nueva, te lo digo con «Ponérmela» a un clic."],
		search = "open, clam, container, lockbox, recipe, learn, abrir, almeja, receta, aprender" },
	{ kind = "toggle", key = clave("paraMisiones"), label = L["Lo que piden tus misiones y está en tu banco"],
		help = L["Si una misión pide algo que guardaste en el banco, Alfa te lo dice; con el banco abierto, «Sacarlo» lo pasa a tus bolsas."],
		search = "quest items in bank, withdraw, banco, misión, sacar" },
	{ kind = "toggle", key = clave("candadoCuenta"), label = L["Candados para toda la cuenta"], child = true, disabled = apagado("candado"),
		help = L["Los candados que pongas valen también para tus otros personajes. Apagado, cada personaje tiene los suyos."],
		search = "account wide lock, all characters" },
	{ kind = "toggle", key = clave("marcaNivel"), label = L["Nivel de objeto"], help = L["El número abajo a la izquierda de cada pieza de equipo."], search = "item level, ilvl" },
	{ kind = "toggle", key = clave("marcaCalidad"), label = L["Borde de calidad"], help = L["Un borde del color de la calidad: verde, azul, morado…"], search = "quality border, rarity" },
	{ kind = "toggle", key = clave("marcaChatarra"), label = L["Chatarra"], help = L["Una moneda sobre lo gris y lo que marcaste como chatarra."], search = "junk, grey items" },
	{ kind = "toggle", key = clave("marcaNuevos"), label = L["Objetos nuevos"], help = L["Brillan los objetos que acabas de conseguir, hasta que cierras las bolsas."], search = "new items, glow" },
	{ kind = "toggle", key = clave("marcaMejora"), label = L["Flecha de mejora"],
		help = L["Una flecha verde en el equipo que es mejor que lo que llevas puesto, según tu clase y nivel."], search = "upgrade arrow" },
	{ kind = "toggle", key = clave("atajos"), label = L["Atajos a lo nuevo y a tus mejoras"],
		help = L["En la búsqueda de tus bolsas, «3 nuevos» y «1 mejora»: un clic resalta solo eso."], search = "new items, upgrades, filter, shortcut" },
	{ kind = "dropdown", key = clave("brilloMision"), label = L["Objetos de misión"],
		help = L["Brillo: un borde dorado que late y una insignia «!» (llena si el objeto empieza una misión). Marco fijo: el marco dorado del juego. Nada: sin marca."],
		choices = { { value = "brillo", label = L["Brillo"] }, { value = "marco", label = L["Marco fijo"] }, { value = "nada", label = L["Nada"] } },
		get = misionActual,
		set = function(v)
			if v == nil then -- nil: los dos vuelven a como vienen
				M.Set("brilloMision", nil)
				M.Set("marcaMision", nil)
			elseif v == "brillo" then
				M.Set("brilloMision", true)
			else
				M.Set("brilloMision", false)
				M.Set("marcaMision", v == "marco")
			end
		end,
		search = "quest items, quest glow, quest border" },
	{ kind = "toggle", key = clave("cuadroConteo"), label = L["Cuántos tienes, en el cuadro de cada objeto"],
		help = L["Al pasar el ratón por un objeto: «Tienes 12 (Lobato: 7 en bolsas, Alt: 5 en banco)», con todos tus personajes."],
		search = "tooltip count, alts, item count" },
}

N.Modulo({
	id = M.ID, nombre = L["Bolsas"], icono = "ic-bolsas", orden = 40,
	subtitulo = L["Tus bolsas, tu banco y lo de cada personaje."],
	comando = "bolsas",
	ajustes = M.AJUSTES,
	controles = CONTROLES,
	construir = function(view) if M.ConstruirPagina then M.ConstruirPagina(view) end end,
})

function M.Get(clave)
	local v = N.Get(M.ID, clave)
	if v == nil then v = M.AJUSTES[clave] end
	return v
end

function M.Set(clave, valor) N.Set(M.ID, clave, valor) end

-- La vista de la ventana: "una", "categorias" o "bolsa".
function M.Vista()
	local v = M.Get("vista")
	return M.VISTAS[v] and v or "categorias"
end

function M.EnCombate() return InCombatLockdown and InCombatLockdown() and true or false end
-- 1.7.1: ¿el juego impide ahora mismo mover, mostrar u ocultar las casillas en vivo (y la ventana que las lleva)?
-- Solo en pelea y solo si el juego las trata como protegidas (Botones.lua, B.Protegidas: se le pregunta a él).
function M.Bloqueado() return M.EnCombate() and M.Botones.Protegidas() end

-- Un número del ajuste, dentro de [lo, hi].
function M.Numero(clave, lo, hi)
	local v = tonumber(M.Get(clave)) or tonumber(M.AJUSTES[clave]) or lo
	if v < lo then v = lo elseif v > hi then v = hi end
	return math.floor(v + 0.5)
end

---------------------------------------------------------------------------
-- Valores del juego: los secretos (Forever) se leen como desconocidos.
---------------------------------------------------------------------------

local function secreto(v)
	return type(v) ~= "nil" and issecretvalue ~= nil and issecretvalue(v) and true or false
end

function M.Leer(v)
	if secreto(v) then return nil end
	return v
end

function M.Num(v)
	if secreto(v) then return nil end
	return tonumber(v)
end

function M.Texto(v)
	if secreto(v) or type(v) ~= "string" then return nil end
	return v
end

-- Una llamada al cliente protegida con pcall: -> sus resultados, o nada.
local function resultados(ok, ...)
	if ok then return ... end
	return nil
end

function M.Llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	return resultados(pcall(fn, ...))
end

-- C_Container leído al usarlo (1.3.0): si el juego lo crea tarde o lo
-- cambia, Datos.lua y Ventana.lua no se quedan con una tabla vieja o vacía.
M.CC = setmetatable({}, { __index = function(_, k)
	local t = rawget(_G, "C_Container")
	return type(t) == "table" and t[k] or nil
end })

function M.ItemID(link)
	if type(link) == "number" then return link end
	if type(link) ~= "string" then return nil end
	return tonumber(link:match("item:(%d+)"))
end

-- Error de una función nuestra al manejador del juego, sin cortar el resto.
function M.Seguro(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		if N.AnotarError then pcall(N.AnotarError, err) end
		N.Error(err)
	end
	return ok
end

---------------------------------------------------------------------------
-- Avisos internos del módulo (sin pasar por el motor)
---------------------------------------------------------------------------

local oyentes = {}

function M.Escuchar(que, fn)
	oyentes[que] = oyentes[que] or {}
	local lista = oyentes[que]
	lista[#lista + 1] = fn
end

function M.Avisar(que, ...)
	local lista = oyentes[que]
	if not lista then return end
	for i = 1, #lista do M.Seguro(lista[i], ...) end
end

-- fn en el siguiente cuadro (o ya, si no hay temporizador).
-- 1.8.2 (3): fn va tal cual a N.Despues (ya la protege: un error se anota igual) y con `return` (llamada de cola):
-- el tirón y la memoria dicen quién la pidió. Antes todo lo de Bolsas salía a nombre de esta línea («temporizador
-- Bolsas/Bolsas.lua:437», 29-35 ms en el juego) y no se sabía cuál de sus 20 esperas era la lenta.
function M.Luego(seg, fn)
	if N.Despues then return N.Despues(seg or 0, fn) end
	M.Seguro(fn)
end

---------------------------------------------------------------------------
-- Comandos: /alfa bolsas abre la página; con "abrir" o "banco", las ventanas.
---------------------------------------------------------------------------

N.Comando("bolsas", function(resto)
	local arg = type(resto) == "string" and resto:lower():match("^%s*(%S*)") or ""
	if arg == "abrir" or arg == "open" then
		if M.Ventana then M.Ventana.AlternarBolsas() end
	elseif arg == "banco" or arg == "bank" then
		M.ComandoBanco(resto:match("^%s*%S+%s*(.-)%s*$") or "")
	elseif arg == "conjunto" or arg == "set" or arg == "guardar" or arg == "save" then
		-- 1.3.0: /alfa bolsas conjunto <nombre> (ponértelo) o guardar <nombre>.
		local nombre = resto:match("^%s*%S+%s+(.-)%s*$")
		local Cj = M.Conjuntos
		if not Cj then return end
		if not nombre or nombre == "" then
			local lista = {}
			for _, c in ipairs(Cj.Lista()) do lista[#lista + 1] = c.n end
			N.Imprimir(#lista > 0 and (L["Tus conjuntos:"] .. " " .. table.concat(lista, ", ")) or L["Aún no guardas ningún conjunto."])
		elseif arg == "guardar" or arg == "save" then
			Cj.Guardar(nombre)
		else
			Cj.Poner(nombre)
		end
	else
		N.Abrir(M.ID)
	end
end, L["La página de Bolsas; «abrir», «banco», «conjunto <nombre>» y «guardar <nombre>»"])

-- 1.4.3: /alfa banco [juego | <qué buscas>]: tu banco; «juego», la siguiente
-- visita con el banco del juego sin Alfa (Reemplazo.lua); otra cosa, la busca
-- en los bancos de todos tus personajes (Todos.lua, mejora 53).
function M.ComandoBanco(resto)
	resto = type(resto) == "string" and resto:match("^%s*(.-)%s*$") or ""
	local arg = resto:lower()
	if arg == "" then
		if M.Ventana then M.Ventana.MostrarBanco() end
	elseif arg == "juego" or arg == "game" then
		local R = M.Reemplazo
		if R and R.PedirJuego then R.PedirJuego() end
	else
		local Bt = M.Todos
		if not Bt then return end
		local res, cuantos = Bt.Buscar(resto, { donde = "banco" })
		if cuantos == 0 then
			N.Imprimir(format(L["Ninguno de tus personajes tiene «%s» en el banco."], resto))
			return
		end
		N.Imprimir(format(L["En los bancos de tus personajes (%d):"], cuantos))
		for i = 1, math.min(#res, 5) do
			local x = res[i]
			N.Imprimir("  " .. tostring(x.link or Bt.Nombre(x)) .. " ×" .. x.total .. ": " .. Bt.Texto(x))
		end
		if cuantos > 5 then N.Imprimir(format(L["…y %d más: búscalos en Personaje > Bolsas."], cuantos - 5)) end
	end
end

N.Comando("banco", function(resto) M.ComandoBanco(resto) end,
	L["Tu banco; «juego»: la próxima visita con el banco del juego; o busca algo en los bancos de todos tus personajes"])

-- Un texto de color: "|cffrrggbb...|r".
function M.Pintado(texto, r, g, b)
	return ("|cff%02x%02x%02x%s|r"):format(math.floor((r or 1) * 255 + 0.5), math.floor((g or 1) * 255 + 0.5),
		math.floor((b or 1) * 255 + 0.5), tostring(texto or ""))
end

-- Color del tema por nombre, con respaldo.
function M.Color(nombre, r, g, b)
	local T = N.Kit
	if T and T.Color then
		local ok, cr, cg, cb, ca = pcall(T.Color, nombre)
		if ok and type(cr) == "number" then return cr, cg, cb, ca or 1 end
	end
	return r or 1, g or 1, b or 1, 1
end

function M.Acento()
	local T = N.Kit
	if T and T.Acento then
		local ok, r, g, b = pcall(T.Acento)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 0.55, 0.88, 0.31
end

-- Color de una clase ("WARRIOR").
function M.ColorClase(clase)
	local T = N.Kit
	if T and T.ColorClase and type(clase) == "string" then
		local ok, r, g, b = pcall(T.ColorClase, clase)
		if ok and type(r) == "number" then return r, g, b end
	end
	return M.Color("text")
end

-- "hoy", "ayer", "hace 3 días".
function M.Hace(t)
	t = tonumber(t)
	if not t or t <= 0 then return L["nunca"] end
	local ahora = time and time() or t
	local dias = math.floor((ahora - t) / 86400)
	if dias <= 0 then return L["hoy"] end
	if dias == 1 then return L["ayer"] end
	return (L["hace %d días"]):format(dias)
end
