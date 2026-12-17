-- Alfa - Núcleo: los datos propios de Alfa en el juego (1.4.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Fase 3 de docs/PLAN-SIN-POLESTAR.md, primera parte: Alfa_Datos (src/Alfa_Datos,
-- lo arma tools/datos.py desde VMaNGOS y CMaNGOS) trae misiones, PNJ, objetos del
-- mundo y de dónde sale cada objeto de misión. Es un paquete aparte que se carga
-- la primera vez que algo lo pide (nunca en combate) y se lee por líneas: cada
-- registro se arma la primera vez que se usa.
-- Los lugares vienen en coordenadas del mundo y el propio juego los pasa a cada
-- mapa (C_Map.GetMapPosFromWorldPos): así cada punto cae en la zona que dice el
-- juego, sin tablas de mapas de nadie.
--
--   AlfaDatos.Cargar() -> bool           (carga el paquete; en combate, false; al cargar,
--                                         N.Emitir("ALFA_DATOS_LISTOS"), 1.5.0)
--   AlfaDatos.Listo() -> bool            (ya cargado)
--   AlfaDatos.Mision(qid) -> { nivel, min, razas, clases, inicio, fin, conObjeto, antes,
--       activaAntes, exclusiva, objetivos = { tipo, id, cuantos, ... }, area, oficio,
--       limite, entregaObj } | nil       (inicio/fin: PNJ > 0, objeto del mundo < 0;
--                                         tipo 1 matar, 2 juntar, 3 usar)
--   AlfaDatos.Lugares(ref) -> { { map, x, y, r, c, wx, wy }, ... }   (ref: PNJ > 0, objeto < 0;
--       map = uiMapID y x, y de 0 a 100, como el resto de Alfa; r en yardas;
--       c, wx, wy: el mismo punto en el mundo)
--   AlfaDatos.Mundo(ref) -> { { c, wx, wy, r }, ... }       (los mismos, en el mundo)
--   AlfaDatos.Fuentes(itemID) -> { pnj = { { id, pct } }, obj = { { id, pct } }, vende = { id, ... } } | nil
--   AlfaDatos.Botin(npcID) -> { { id, pct, mision }, ... } | nil   (solo jefes; 1.4.6, mapa)
--   AlfaDatos.JefeDeEncuentro(encuentro) -> npcID | nil   (el número de ENCOUNTER_START)
--   AlfaDatos.Cuantos(tipo) -> número de registros ("misiones", "pnj", "objetos_mundo", "objetos", "botin", "encuentros",
--       "pnj_info", "objetos_info", "vende")
-- 1.4.8:
--   AlfaDatos.Info(npc) -> { id, rango, nivelMin, nivelMax, banderas, entrenador = { tipo, clase } | nil,
--       reaparece (s), es = { misiones, vende, vuelos, entrena, posada, banco, subasta, establos, repara } } | nil   (R16)
--       (1.5.2: también tipoCriatura (1 bestia...) y desollable)
--   AlfaDatos.Desollables() -> { { id, nivelMin, nivelMax, tipo, rango }, ... }   (1.5.2, Subir Desuello;
--     1.5.3: más las criaturas de Forever que aprendió Alfa_Nucleo/Aprende.lua, que también envuelve AD.Info)
--   AlfaDatos.DesollablesPorConfirmar() (1.5.4) las bestias que se vieron y nadie ha desollado (campo 10 = 2,
--     más las que aprendió Aprende.lua); AD.Info(npc).porConfirmar. Desollables() ya no las trae.
--   AlfaDatos.OlvidarLugares(ref)   (1.5.3) lo aprendido de ese PNJ/objeto cambió: AD.Lugares lo vuelve a armar
--   AlfaDatos.ObjetoInfo(item) -> { id, clase, subclase, tipo ("reactivo" | "municion" | "comida" | "agua" | nil),
--       compra, venta, porCompra, pila } | nil                                                      (R17)
--   AlfaDatos.Vende(npc) -> { { id, maximo }, ... } | nil   (maximo 0 = sin límite)              (R17)
--   AlfaDatos.DaMisiones(ref) / AlfaDatos.RecibeMisiones(ref) / AlfaDatos.PideObjeto(item) -> { qid, ... }   (R18)
--   AlfaDatos.PrepararIndices(fn) -> true si ya estaban; si no, los arma en lotes (fuera de
--       combate, pocos ms por cuadro) y llama fn() al terminar                                     (R18)
--   AlfaDatos.Esquema() -> la versión del formato del paquete cargado (C5)
--   AlfaDatos.Medir(tipo, ids) -> { ms, kb, hallados }  (R14: lo que cuesta buscar, para el banco)
--   Mision(qid).antesUna = { { qid, ... }, ... }  (C17: basta una de cada grupo)
-- 1.5.0 (paquete 3: Enciclopedia, Mazmorras y Builds sin el motor):
--   Mision(qid) gana recompensas = { { id, n } }, elegir = { { id, n } }, dinero, rep = { { faccion, valor } },
--       xp (la de la base) y hechizo; Info(npc).lado ("A" | "H" | nil); Mundo/Lugares traen z dentro
--       de las instancias y Lugares escoge el piso con AD.PisoDe(c, z, ui) (C22, lo pone Alfa_Mazmorras)
--   AD.Mazmorra(mapa), AD.Mazmorras(), AD.MazmorraDeEncuentro(enc), AD.MazmorraDeArea(area),
--       AD.EntradaMazmorra(mapa); AD.Pesca(area) (R31); AD.Pool(ref) (C21); AD.ObjetoMundoInfo(id)
--   Catálogo (paquete aparte Alfa_Datos_Objetos: AD.CargarObjetos, AD.ObjetosListos,
--       AD.MotivoObjetos, AD.ActivarObjetos): AD.Objeto(id), AD.CadaObjeto(fn), AD.CuantosObjetos(),
--       AD.FuentesDe(item), AD.Receta(hechizo), AD.STAT, AD.GRUPO
-- 1.5.0, oleada 3 (ESQUEMA_OBJETOS 2, las guías de oficio de Alfa): Receta(hechizo) gana
--       instructor (lo que cobra si la enseña un instructor; nil: no), alAprender (la sabes al
--       aprender el oficio) y recarga (segundos); AD.RecetasDe(oficio) -> { hechizo, ... }; AD.Oficio(oficio) ->
--       { linea, rangos = { [1..4] = { npc, ... } }, libros = { [1..4] = objeto } }
--   Nombres del juego: AD.Nombre(tipo, id) también "pnj" (globo del juego), "hechizo",
--       "faccion", "mapa", "area", "instancia"; AD.PedirNombre(tipo, id), AD.AlNombre(fn),
--       AD.NombrePendiente(tipo, id)
-- 1.5.5 (la capa de datos, NAV1/NAV8/PL3/PL6/PL16):
--   FuentesDe(item).vende trae TODOS los comerciantes (antes, los 15 de id más bajo) y .pesca todas
--   las áreas; AD.MasCercano(refs, op), AD.VendedoresDe(item), AD.VendedorCercano(item, op),
--   AD.FuentesTodas(item) y AD.MejorFuente(item, desde, op) miden desde donde estás (camino de
--   N.Viaje para los más cercanos); AD.Pesca(area) gana zona, pide y seguro; AD.DondePescar(item, op),
--   AD.MapaDeArea(area), AD.AguaDe(mapa); AD.Receta toma de Forever (lo que leyó Comercio) los
--   reactivos y colores que cambiaron (AD.RecetaBase: la de las bases tal cual). Ver cada sección.
-- 1.5.7 (equipo 1, «mazmorras a fondo»; contrato en docs/notas-1.5.7/datos.md):
--   Mazmorras: AD.ClaveMazmorra(mapa), AD.MapaMazmorra(key), AD.JefesMazmorra(m) (orden, PNJ y los
--   números de encuentro del juego; las 4 de Forever con su lista, del juego instalado),
--   AD.EncuentroJuego(id), AD.PlanoMazmorra(m) (el plano esquemático: partes, niveles, jefes y
--   entradas en yardas de la instancia, como UnitPosition), AD.PuntoEnPlano, AD.NivelEnPlano, AD.AlaDe.
--   JefeDeEncuentro y MazmorraDeEncuentro también entienden los números del juego.
--   Contenido: AD.Bestia, AD.BestiasQueEnsenan, AD.HabilidadMascota, AD.HabilidadesMascota, AD.Domables
--   (C1); AD.MaestrosDeArmas, AD.QuienEnsenaArma (C2); AD.Bolsas, AD.Bolsa, Objeto(id).casillas (C3);
--   AD.Especializaciones, AD.Especializacion, Receta(h).pide, Objeto(id).pide (C4); AD.RepDe,
--   AD.RepPorMuerte, Mision(q).repetible (C5); AD.MisionesDeFiesta, AD.FiestaDeMision, AD.DeFiesta (C8).
-- 1.5.8 (equipo 5, «destinos»; contrato en docs/notas-1.5.8/destinos.md; ningún ESQUEMA cambia):
--   En un continente, Mundo/Lugares traen `alt`: la altura de un lugar que no está sobre el terreno
--   (las calles de Ventormenta, Entrañas y Forjaz bajo tierra, pisos y puentes); `z` sigue siendo la de
--   dentro de una instancia. AD.Altura(ref, c, wx, wy) -> z | nil lee las dos. La zona de cada lugar
--   es la de su terreno en el juego (tools/datos.py), no la de la rejilla de /alfa mapas.
--   AD.SondaInstructor() / AD.LineasInstructor(): qué rangos de oficio enseña de verdad un instructor
--   (sonda S4, /alfa datos instructor y su punto en /alfa confirmar).
-- /alfa datos: si el paquete está y, con un PNJ en el blanco, a cuántas yardas lo
-- ponen los datos de Alfa de donde lo tienes (para revisar los datos en el juego).
-- /alfa datos instructor (1.5.8): lo que enseñan los últimos instructores de oficio que abriste.

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pcall, rawget, tonumber, tostring, pairs = type, pcall, rawget, tonumber, tostring, pairs
local sqrt, floor, format, gmatch = math.sqrt, math.floor, string.format, string.gmatch
local min = math.min
local sort = table.sort
local bit = rawget(_G, "bit")

local AD = {}
AlfaDatos = AD
N.DatosPropios = AD

AD.ADDON = "Alfa_Datos"

-- 1.4.7: crudo[tipo] era todo el texto y la primera consulta armaba un índice con
-- una copia de cada línea (en PNJ, 600 KB copiados y ~40 ms de una sola vez).
-- 1.4.8 (R14/C4): cada bloque se guarda tal como vino (las líneas ya vienen en
-- orden de id: tools/datos.py) y se busca dentro con una búsqueda binaria por
-- bytes (unos 20 string.find de una línea); si un bloque no está en orden (lo
-- aprendido, uno editado a mano), con un string.find del id. Lo hallado queda en
-- una caché con tope; nada se copia. Medido en el banco (AD.Medir): ver
-- docs/notas-1.4.8/g.md.
-- 1.4.9 (O17): lo hallado ya no es una copia de la línea: es dónde está (el
-- bloque y el byte donde empieza), un número; la línea se saca del bloque al
-- pedirla. Y la caché es fija: un anillo de TOPE_LINEAS por tipo (se va la
-- más vieja), en vez de vaciarse entera al llenarse.
local crudo = {}   -- tipo -> { bloque, ... } (cada línea que vale empieza con "\n"; ver AD.Agregar)
-- "tipo:id" -> registro armado. Débil (la memoria se va con la basura), pero los
-- últimos TOPE_REGISTROS se sujetan en un anillo: 1.5.0 (basura) antes cada vuelta
-- de la basura vaciaba la caché y el mapa de Alfa volvía a leer las mismas misiones y
-- PNJ de su zona cada vez (~4 MB por zona).
-- 1.5.9 (memoria): por PESO, no solo por cuenta. Con 3 000 registros de lo que fuera (los lugares de una
-- criatura común, 141 KB; las fuentes de un objeto, 345) sujetaba 11 MB en cuanto usabas la Enciclopedia: en
-- las sesiones de Toxic, el Núcleo de 12 a 24-35 MB. Ahora, a lo más TOPE_PESO (el más viejo se va con la
-- basura y se rearma al pedirlo, como antes el 3 001); uno de más de TOPE_UNO no se sujeta.
local TOPE_REGISTROS = 3000
local TOPE_PESO, TOPE_UNO = 2 * 1024 * 1024, 256 * 1024 -- bytes, a ojo
-- Lo que pesa un registro, a ojo. Una lista larga (los lugares de una criatura) pesa lo de su primero por
-- cuántos son: recorrerla entera costaría casi lo mismo que armarla.
local function pesoDe(v)
	local n, p = #v, 56
	if n > 4 then
		local x = v[1]
		local t = type(x)
		return p + n * (16 + (t == "table" and pesoDe(x) or t == "string" and 25 + #x or 0))
	end
	for _, x in next, v do
		p = p + 48
		local t = type(x)
		if t == "string" then p = p + 25 + #x elseif t == "table" then p = p + pesoDe(x) end
	end
	return p
end
local sujeto = { n = 0, peso = 0 } -- (cuántos sujeta y cuánto pesan)
local function nuevaCache()
	local anillo, pesos, viejo, ultimo = {}, {}, 1, 0
	local s = { n = 0, peso = 0 }
	sujeto = s
	return setmetatable({}, { __mode = "v", __newindex = function(t, k, v)
		rawset(t, k, v)
		if type(v) ~= "table" then return end
		local p = pesoDe(v)
		if p > TOPE_UNO then return end
		ultimo = ultimo + 1
		anillo[ultimo], pesos[ultimo] = v, p
		s.peso, s.n = s.peso + p, s.n + 1
		while s.peso > TOPE_PESO or s.n > TOPE_REGISTROS do
			s.peso, s.n = s.peso - pesos[viejo], s.n - 1
			anillo[viejo], pesos[viejo] = nil, nil
			viejo = viejo + 1
		end
	end })
end
local cache = nuevaCache()
-- (para el banco) -> registros sujetos, KB a ojo, su tope en KB
function AD.CacheRegistros() return sujeto.n, sujeto.peso / 1024, TOPE_PESO / 1024 end
local lineas = {}  -- tipo -> { [id] = posición | false } (con tope: TOPE_LINEAS)
local nLineas = {} -- tipo -> cuántas hay en lineas[tipo]
local anillos = {} -- tipo -> { i = la última puesta, [1..TOPE_LINEAS] = id }
local POS = 16777216 -- posición = bloque * POS + byte (un bloque pesa menos de 16 MB)
local ids = {}     -- tipo -> { id, ... } en orden (para Cada y Cuantos; solo números)
local preparando = {} -- 1.5.0: tipo -> lo leído de sus ids hasta ahora (AD.PrepararIds)
local TOPE_LINEAS = 3000
local cubre = {} -- 1.5.6 (R1): tipo -> cuántos de sus bloques cubren los índices hechos («alreves»)
local cargado, intentado = false, false
local motivo = nil -- 1.4.7 (C3): por qué no está cargado (lo que dijo LoadAddOn)
local esquema = nil -- 1.4.8 (C5): el formato del paquete (D.Agregar("esquema", "2"))
local otrosEsquemas = {} -- 1.7.0 (D1): "esquema_<paquete>" -> su formato (AD.EsquemaDe)

-- 1.4.8 (C5): el formato que sabe leer este Alfa. Un paquete de otro (un zip
-- viejo mezclado con uno nuevo) no se usa: sus campos dirían otra cosa.
-- 1.4.9: 3 (pnj_fiesta y obj_fiesta, R19).
-- 1.5.0: 4 (recompensas de las misiones, el lado de cada PNJ, alturas dentro de
-- las instancias, mazmorras, pesca, pools y obj_info).
-- 1.5.0 (paridad): 5 (cada lugar de un continente con su zona, «mapa,x,y,radio,,zona»).
AD.ESQUEMA = 5

-- 1.4.7 (R13): un paquete a medias (un archivo que falta o no cargó) no vale:
-- se exigen todos sus tipos. Uno nuevo de tools/datos.py se agrega aquí.
-- 1.5.6 (R1, idea A): «alreves» y «roles», los índices al revés hechos en tools/datos.py (Indices.lua,
-- al final del .toc). «historia» y «poi» (F2): lo que el juego trae de las líneas de historia de Forever.
-- 1.5.7: «planos» y «encuentros_juego» (Mazmorras.lua) y lo de Contenido.lua (domar, armas, bolsas,
-- especializaciones, reputación por muerte, misiones de fiesta).
AD.TIPOS = { "misiones", "pnj", "objetos_mundo", "objetos", "botin", "encuentros", "pnj_info", "objetos_info", "vende",
	"pnj_fiesta", "obj_fiesta", "mazmorras", "pesca", "pools", "obj_info", "historia", "poi", "alreves", "roles",
	"planos", "encuentros_juego", "bestias", "habilidades_mascota", "armas", "bolsas", "especialidades", "rep_muerte",
	"mision_fiesta", "caza", -- 1.5.9: «caza», los lugares de «Hacer oro»
	"metas", "maneras" } -- 1.7.2 (14): dónde se hace, o cómo se consigue, lo que pide una misión y lo demás no dice
local function faltan()
	local out = {}
	for _, t in ipairs(AD.TIPOS) do if not crudo[t] then out[#out + 1] = t end end
	return out
end
AD.Faltan = faltan

-- 1.7.2 (6): mientras es true, el paquete ya está en memoria pero nadie lo ha pedido (AD.Precargar).
local callado = false
local function revisarCarga()
	if callado then return end
	cargado = #faltan() == 0 and esquema == AD.ESQUEMA
	if cargado then motivo = nil end
end

-- 1.5.0: el catálogo de objetos va en otro paquete a pedido (Alfa_Datos_Objetos:
-- catálogo, fuentes de todos los objetos y recetas). Solo lo cargan quienes lo
-- usan (la Enciclopedia, la búsqueda de equipo de Builds): pesa unos 2 MB.
AD.ADDON_OBJETOS = "Alfa_Datos_Objetos"
-- (2: recetas con sus instructores y el tipo «oficios», para las guías de oficio de Alfa)
AD.ESQUEMA_OBJETOS = 2
-- 1.5.6 (R2, idea A): «alreves_obj» (lo que suelta, da o contiene cada quien, y la receta de cada
-- hechizo) y «listas_obj» (monturas y mascotas), hechos en tools/datos.py.
AD.TIPOS_OBJETOS = { "catalogo", "fuentes", "recetas", "oficios", "alreves_obj", "listas_obj" }
local DE_OBJETOS = { catalogo = true, fuentes = true, recetas = true, oficios = true, alreves_obj = true, listas_obj = true }
local obj = { cargado = false, intentado = false, motivo = nil, esquema = nil }
local function faltanObjetos()
	local out = {}
	for _, t in ipairs(AD.TIPOS_OBJETOS) do if not crudo[t] then out[#out + 1] = t end end
	return out
end
local function revisarObjetos()
	obj.cargado = #faltanObjetos() == 0 and obj.esquema == AD.ESQUEMA_OBJETOS
	if obj.cargado then obj.motivo = nil end
end

-- Lo llaman los archivos del paquete.
function AD.Agregar(tipo, texto)
	if type(tipo) ~= "string" or type(texto) ~= "string" then return end
	if tipo == "esquema" then
		esquema = tonumber(texto:match("%d+"))
		revisarCarga()
		return
	end
	if tipo == "esquema_objetos" then
		obj.esquema = tonumber(texto:match("%d+"))
		revisarObjetos()
		return
	end
	-- 1.7.0 (D1): el formato de los paquetes a pedido nuevos («esquema_botin» de Alfa_Datos_Botin);
	-- quien lo lee lo pregunta con AD.EsquemaDe.
	if tipo:sub(1, 8) == "esquema_" then
		otrosEsquemas[tipo] = tonumber(texto:match("%d+"))
		return
	end
	local b = crudo[tipo]
	if not b then b = {} crudo[tipo] = b end
	-- (que cada línea empiece con salto de línea: así "\n<id>\t" vale para todas)
	-- 1.5.0 (basura): antes, a un bloque sin salto al principio se le pegaba uno, y
	-- eso copiaba el bloque entero (2 MB del catálogo: 4 MB de basura al abrir la
	-- Enciclopedia). Ahora su primera línea va sola en un bloque chico, delante; el
	-- bloque grande se guarda tal cual (su primera línea no empieza con "\n": nadie
	-- la encuentra ahí, solo en el chico).
	if texto:sub(-1) ~= "\n" then texto = texto .. "\n" end
	if texto:sub(1, 1) ~= "\n" then
		local corte = string.find(texto, "\n", 1, true)
		b[#b + 1] = "\n" .. texto:sub(1, corte)
	end
	b[#b + 1] = texto
	lineas[tipo], nLineas[tipo], ids[tipo], anillos[tipo] = nil, nil, nil, nil
	preparando[tipo] = nil
	-- 1.5.6 (R1): los índices hechos cubren las misiones y los objetos que ya llegaron (el paquete
	-- los manda al final); lo que llegue después (una prueba, un bloque editado) se suma en el juego.
	if tipo == "alreves" then
		cubre.misiones, cubre.objetos = #(crudo.misiones or {}), #(crudo.objetos or {})
		if AD.OlvidarIndices then AD.OlvidarIndices() end
	elseif (tipo == "misiones" or tipo == "objetos") and AD.OlvidarIndices then
		AD.OlvidarIndices()
	end
	if DE_OBJETOS[tipo] then revisarObjetos() else revisarCarga() end
end
function AD.Esquema() return esquema end
-- 1.7.0 (D1): el formato de un paquete a pedido nuevo ("esquema_botin") | nil; si ya llegó un tipo.
function AD.EsquemaDe(tipo) return otrosEsquemas[tipo] end
function AD.HayTipo(tipo) return crudo[tipo] ~= nil end
-- 1.7.0 (D1): tipo -> la función que carga su paquete a pedido (la pone quien lo lee: «suelta» ->
-- AD.CargarBotin, Alfa_Nucleo/DatosBotin.lua). AD.Ids y AD.Cuantos la usan en vez de AD.Cargar.
AD.PAQUETE_DE = {}

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function AD.Listo() return cargado end

-- 1.4.7 (C3): los motivos de LoadAddOn con los que vale volver a intentar
-- cuando otro addon carga (una dependencia que llega tarde) o tras «Activar».
local REINTENTAR = { DISABLED = true, DEP_DISABLED = true, DEP_MISSING = true, DEP_NOT_DEMAND_LOADED = true,
	DEP_LOADABLE = true, NOT_DEMAND_LOADED = true, ERROR = true, SIN_RESPUESTA = true }

local sinIndices = false -- (la carga de la guía al entrar: los índices, cuando alguien los pida)
local function alCargarPaquete()
	-- 1.5.0 (oleada 3): quien esperaba los datos (Rutas) se entera: "ALFA_DATOS_LISTOS".
	if N.Emitir then pcall(N.Emitir, "ALFA_DATOS_LISTOS") end
	-- 1.4.8 (R18): en cuanto carga, los índices al revés se arman en lotes.
	-- 1.5.0 (carga contra la 1.4.6): salvo si los cargó la guía al entrar (AD.Cargar(true)): ahí
	-- son ~30 MB que nadie pidió todavía; quien los necesita los pide (AD.PrepararIndices) o se
	-- arman de una vez al preguntar (indices()).
	if sinIndices then return end
	N.Despues(1, function() if cargado then AD.PrepararIndices() end end) -- (1.7.8: protegido y medido)
end

-- 1.7.2 (6): el paquete se lee mientras el juego aún enseña su pantalla de carga (leerlo son ~50 ms de un jalón, y antes
-- caían 5 s después de entrar, ya jugando), solo si la sesión pasada se usó. Callado: AD.Listo() sigue en falso y nadie se
-- entera hasta que alguien pida AD.Cargar(), que ya solo lo da por cargado. Si el juego no lo da ahí, no pasa nada: se
-- carga como siempre. -> bool (quedó en memoria)
function AD.Precargar()
	if cargado or callado or intentado then return callado end
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false end
	callado = true
	pcall(f, AD.ADDON)
	if #faltan() > 0 or esquema ~= AD.ESQUEMA then callado = false end
	return callado
end
function AD.Precargado() return callado end

-- sinIndices (1.5.0): sin armar los índices al revés en cuanto carga (la guía al entrar).
function AD.Cargar(sinIndices_)
	if cargado then return true end
	sinIndices = sinIndices_ == true
	if enCombate() then
		motivo = motivo or "COMBATE"
		return false
	end
	if intentado then return false end
	intentado = true
	if callado then
		callado = false
		revisarCarga()
		if cargado then
			N.Datos("nucleo").usaDatos = true
			alCargarPaquete()
			return true
		end
	end
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then motivo = "SIN_API" return false end
	local reloj = rawget(_G, "debugprofilestop")
	local t0 = type(reloj) == "function" and reloj() or nil
	local ok, cargo, razon = pcall(f, AD.ADDON)
	if N.Tarea and N.Tarea.Carga then N.Tarea.Carga(AD.ADDON, t0) end -- (1.6.1: cuánto tardó, para /alfa rendimiento)
	if cargado then
		motivo = nil
		N.Datos("nucleo").usaDatos = true -- (1.7.2: la próxima vez, bajo la pantalla de carga)
		alCargarPaquete()
	elseif not ok then
		motivo = "ERROR"
	elseif cargo then
		if #faltan() == 0 and esquema ~= AD.ESQUEMA then motivo = "ESQUEMA"
		else motivo = next(crudo) and "INCOMPLETO" or "VACIO" end
	else
		motivo = type(razon) == "string" and razon ~= "" and razon or "SIN_RESPUESTA"
	end
	return cargado
end

-- -> código, texto para el jugador (nil si está cargado o no se ha intentado).
-- Códigos: los de LoadAddOn (MISSING, DISABLED, CORRUPT, INTERFACE_VERSION,
-- DEP_*...) y los de Alfa: COMBATE, INCOMPLETO (faltan tipos), VACIO, ERROR,
-- SIN_API, SIN_RESPUESTA.
function AD.Motivo()
	if cargado or not motivo then return nil end
	local m = motivo
	if m == "COMBATE" then return m, L["Los datos de Alfa se cargan al salir de combate."] end
	if m == "MISSING" or m == "VACIO" then return m, L["No encontré el paquete Alfa_Datos: reinstala Alfa."] end
	if m == "DISABLED" then return m, L["El paquete Alfa_Datos está apagado en tu lista de addons: actívalo y Alfa sabrá más de misiones, PNJ y lugares."] end
	if m == "INCOMPLETO" then return m, format(L["El paquete Alfa_Datos llegó a medias (falta: %s): reinstala Alfa."], table.concat(faltan(), ", ")) end
	if m == "ESQUEMA" then return m, L["El paquete Alfa_Datos es de otra versión de Alfa: reinstala Alfa."] end
	if m == "INTERFACE_VERSION" or m == "INCOMPATIBLE" then return m, L["El paquete Alfa_Datos es de otra versión del juego: reinstala Alfa."] end
	if m:find("^DEP_") then return m, L["Al paquete Alfa_Datos le falta otra parte de Alfa encendida: reinstala Alfa completo."] end
	return m, format(L["El juego no cargó el paquete Alfa_Datos (%s): reinstala Alfa."], m)
end

-- Activarlo en la lista de addons y cargarlo ya (es a pedido: no hace falta recargar).
function AD.Activar()
	local C = rawget(_G, "C_AddOns")
	local en = (C and C.EnableAddOn) or rawget(_G, "EnableAddOn")
	if type(en) ~= "function" then return false end
	local yo = UnitName and UnitName("player")
	if not (type(yo) == "string" and pcall(en, AD.ADDON, yo)) then pcall(en, AD.ADDON) end
	intentado = false
	return AD.Cargar()
end

-- 1.5.0: el paquete del catálogo de objetos (Alfa_Datos_Objetos), igual que el de
-- arriba: a pedido, nunca en combate, una vez (y otra si el motivo se arregla solo).
function AD.ObjetosListos() return obj.cargado end
function AD.CargarObjetos()
	if obj.cargado then return true end
	if enCombate() then
		obj.motivo = obj.motivo or "COMBATE"
		return false
	end
	if obj.intentado then return false end
	obj.intentado = true
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then obj.motivo = "SIN_API" return false end
	local reloj = rawget(_G, "debugprofilestop")
	local t0 = type(reloj) == "function" and reloj() or nil
	local ok, cargo, razon = pcall(f, AD.ADDON_OBJETOS)
	if N.Tarea and N.Tarea.Carga then N.Tarea.Carga(AD.ADDON_OBJETOS, t0) end -- (1.6.1)
	if obj.cargado then
		obj.motivo = nil
	elseif not ok then
		obj.motivo = "ERROR"
	elseif cargo then
		if #faltanObjetos() == 0 and obj.esquema ~= AD.ESQUEMA_OBJETOS then obj.motivo = "ESQUEMA"
		else obj.motivo = "INCOMPLETO" end
	else
		obj.motivo = type(razon) == "string" and razon ~= "" and razon or "SIN_RESPUESTA"
	end
	return obj.cargado
end
-- -> código (los de AD.Motivo) | nil si está cargado o no se ha intentado. Las
-- palabras para el jugador las pone quien lo usa (la Enciclopedia, Builds).
function AD.MotivoObjetos()
	if obj.cargado or not obj.motivo then return nil end
	return obj.motivo
end
function AD.ActivarObjetos()
	local C = rawget(_G, "C_AddOns")
	local en = (C and C.EnableAddOn) or rawget(_G, "EnableAddOn")
	if type(en) ~= "function" then return false end
	local yo = UnitName and UnitName("player")
	if not (type(yo) == "string" and pcall(en, AD.ADDON_OBJETOS, yo)) then pcall(en, AD.ADDON_OBJETOS) end
	obj.intentado = false
	return AD.CargarObjetos()
end

-- Para el banco y para volver a intentar tras un /reload a medias.
function AD.Olvidar()
	crudo, cache, cargado, intentado, motivo, esquema = {}, nuevaCache(), false, false, nil, nil
	callado = false
	otrosEsquemas = {}
	lineas, nLineas, ids, anillos = {}, {}, {}, {}
	cubre = {}
	preparando = {}
	obj.cargado, obj.intentado, obj.motivo, obj.esquema = false, false, nil, nil
	if AD.OlvidarIndices then AD.OlvidarIndices() end
	if AD.OlvidarDerivados then AD.OlvidarDerivados() end
end

-- 1.4.7 (C3): si el paquete carga por otro lado, o cuando otro addon termina
-- de cargar y el motivo era de los que se arreglan solos, se vuelve a intentar
-- (la próxima vez que algo lo pida).
do
	local quedan = 3 -- (1.7.2: los intentos de la carga callada)
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(_, _, nombre)
		-- 1.5.0: el del catálogo, igual.
		if not obj.cargado then
			if nombre == AD.ADDON_OBJETOS then
				if #faltanObjetos() > 0 then obj.motivo = "INCOMPLETO"
				elseif obj.esquema ~= AD.ESQUEMA_OBJETOS then obj.motivo = "ESQUEMA" end
			elseif obj.motivo and REINTENTAR[obj.motivo] then
				obj.intentado = false
			end
		end
		if cargado then return end
		-- 1.7.2 (6): antes de entrar, si la vez pasada hizo falta (la marca se vuelve a poner cuando alguien lo pide: quien
		-- ya no lo usa deja de cargarlo). Alguna vez en que el juego no lo dé a la primera, con el addon que sigue.
		if quedan > 0 and nombre ~= AD.ADDON and not (N.Conectado and N.Conectado()) then
			local d = type(AlfaNucleoDB) == "table" and AlfaNucleoDB.nucleo
			if type(d) == "table" and d.usaDatos then
				quedan = quedan - 1
				if AD.Precargar() or quedan == 0 then d.usaDatos, quedan = nil, 0 end
			end
			return
		end
		if nombre == AD.ADDON then
			if callado then return end
			if #faltan() > 0 and next(crudo) then motivo = "INCOMPLETO"
			elseif esquema ~= AD.ESQUEMA and next(crudo) then motivo = "ESQUEMA" end
			return
		end
		if motivo and REINTENTAR[motivo] then intentado = false end
	end)
end

local find, sub, match = string.find, string.sub, string.match

-- (R14) la línea de `id` en un bloque en orden: búsqueda binaria por bytes.
-- El id que empieza en el byte p (dígitos y un tabulador) -> id, byte tras el tabulador | nil
local byte = string.byte
-- (un find anclado y un byte con todas las cifras: dos llamadas a C por vuelta)
local function numeroEn(b, p)
	local a, e = find(b, "^%d+\t", p)
	if not a then return nil end
	local n = e - p
	if n > 9 then return nil end
	local d1, d2, d3, d4, d5, d6, d7, d8, d9 = byte(b, p, e - 1)
	local v = d1 - 48
	if n > 1 then v = v * 10 + d2 - 48 end
	if n > 2 then v = v * 10 + d3 - 48 end
	if n > 3 then v = v * 10 + d4 - 48 end
	if n > 4 then v = v * 10 + d5 - 48 end
	if n > 5 then v = v * 10 + d6 - 48 end
	if n > 6 then v = v * 10 + d7 - 48 end
	if n > 7 then v = v * 10 + d8 - 48 end
	if n > 8 then v = v * 10 + d9 - 48 end
	return v, e + 1
end

-- Un entero (con signo) que empieza en el byte p -> n, el byte tras él | nil, p
local function entero(s, p)
	local c = byte(s, p)
	local neg = false
	if c == 45 then neg, p = true, p + 1 c = byte(s, p) end
	if not c or c < 48 or c > 57 then return nil, p end
	local v = 0
	while c and c >= 48 and c <= 57 do
		v = v * 10 + c - 48
		p = p + 1
		c = byte(s, p)
	end
	return neg and -v or v, p
end

-- -> byte donde empieza el resto de la línea | false (no está) | nil (el bloque no está en orden aquí)
local function binaria(b, id)
	local lo, hi = 1, #b - 1
	local vueltas = 0
	while lo <= hi do
		vueltas = vueltas + 1
		if vueltas > 64 then return nil end
		local mid = floor((lo + hi) / 2)
		local q = find(b, "\n", mid, true)
		if not q or q > hi then
			hi = mid - 1
		else
			-- (1.5.0, basura: el número se lee byte a byte, sin sacar un texto por vuelta)
			local i, resto = numeroEn(b, q + 1)
			if not i then return nil end -- (una entrada rara: que busque find)
			if i == id then return resto end
			if i < id then lo = q + 1 else hi = mid - 1 end
		end
	end
	return false
end

-- (R14) la misma con string.find (bloques fuera de orden).
local function directa(b, id)
	local s = "\n" .. id .. "\t"
	local a = find(b, s, 1, true)
	if not a then return false end
	return a + #s
end

-- -> la posición (bloque * POS + byte) | false
local function buscarLinea(tipo, id)
	local bloques = crudo[tipo]
	if not bloques then return false end
	for i = 1, #bloques do
		local r = binaria(bloques[i], id)
		-- (sin orden, o no estaba: find lo confirma; casi siempre «no está»
		-- es de lo propio de Forever, y la caché recuerda que no está).
		-- 1.5.0 (rendimiento): los paquetes van en orden por id (tools/datos.py, y
		-- tools/integridad.py lo revisa en cada prueba): «no está» de la búsqueda
		-- binaria es seguro, sin recorrer los 2 MB con find (los jefes y PNJ de Forever
		-- lo hacían al abrir Hoy). find queda para una entrada rara (nil).
		if r == nil then
			r = directa(bloques[i], id)
		end
		if r then return i * POS + r end
	end
	return false
end

-- El resto de la línea que está en esa posición (se saca del bloque).
local function textoEn(tipo, pos)
	local b = crudo[tipo] and crudo[tipo][floor(pos / POS)]
	if not b then return nil end
	local a = pos % POS
	local fin = find(b, "\n", a, true)
	return sub(b, a, (fin or (#b + 1)) - 1)
end

local function posLinea(tipo, id)
	id = tonumber(id)
	if not id then return nil end
	-- 1.5.0: cada tipo, de su paquete
	if DE_OBJETOS[tipo] then
		if not AD.CargarObjetos() then return nil end
	elseif not AD.Cargar() then
		return nil
	end
	if id < 1 or id ~= floor(id) then return nil end
	local c = lineas[tipo]
	if not c then c = {} lineas[tipo], nLineas[tipo] = c, 0 end
	local v = c[id]
	if v == nil then
		v = buscarLinea(tipo, id)
		-- (O17) el anillo: al llenarse, se va la más vieja (no todas)
		local o = anillos[tipo]
		if not o then o = { i = 0 } anillos[tipo] = o end
		o.i = o.i % TOPE_LINEAS + 1
		local vieja = o[o.i]
		if vieja ~= nil and c[vieja] ~= nil then c[vieja] = nil nLineas[tipo] = nLineas[tipo] - 1 end
		o[o.i] = id
		c[id] = v
		nLineas[tipo] = nLineas[tipo] + 1
	end
	return v or nil
end
local function linea(tipo, id)
	local v = posLinea(tipo, id)
	if not v then return nil end
	return textoEn(tipo, v)
end

-- 1.5.0 (basura): unos campos numéricos de una línea, sin armar su registro ni
-- sacar la línea entera (armar el catálogo de la Enciclopedia leía 17 000 objetos
-- con tablas y textos de más). AD.Campos(tipo, id, n1, n2, ...) con n1 < n2 < ...
-- (hasta 6; el 1 es el primero después del id) -> sus números (nil si vacío), o
-- nada si no hay línea. AD.Tiene(tipo, id) -> bool.
local valores = {}
function AD.Campos(tipo, id, ...)
	local v = posLinea(tipo, id)
	if not v then return nil end
	local blq = crudo[tipo] and crudo[tipo][floor(v / POS)]
	if not blq then return nil end
	local a = v % POS
	local fin = find(blq, "\n", a, true) or (#blq + 1)
	local n = select("#", ...)
	local k, p = 1, a
	for j = 1, n do
		local w = select(j, ...)
		while k < w and p and p < fin do
			p = find(blq, ";", p, true)
			if p and p < fin then p = p + 1 k = k + 1 else p = nil end
		end
		if p and k == w then
			local e = find(blq, ";", p, true)
			if not e or e > fin then e = fin end
			valores[j] = e > p and tonumber(sub(blq, p, e - 1)) or nil
		else
			valores[j] = nil
		end
	end
	return unpack(valores, 1, n)
end
function AD.Tiene(tipo, id) return posLinea(tipo, id) and true or false end
-- 1.7.0 (D1): el texto de la línea de `id` (sin el id), para quien lee un paquete a pedido propio
-- (Alfa_Nucleo/DatosBotin.lua) | nil. No carga nada: el paquete lo carga quien lo pide.
function AD.Linea(tipo, id)
	local s = linea(tipo, id)
	return s
end

-- 1.5.6 (R2): leer un tipo entero en orden, línea por línea, sin buscar cada id (la búsqueda
-- binaria cuesta unos 6 µs por id: armar el catálogo de 17 700 objetos con AD.Campos y AD.Tiene
-- eran ~300 ms). Sin copiar líneas: fn recibe el bloque y dónde empieza y acaba lo de esa línea.
--   AD.Recorrer(tipo, fn(id, bloque, desde, hasta), cursor, sigue) -> cursor (si sigue() dijo que
--       no queda cuadro: se vuelve a llamar con él) | nil (terminó)
--   AD.CamposEn(bloque, desde, hasta, n1, n2, ...) -> los enteros de esos campos (como AD.Campos;
--       n1 < n2 < ..., hasta 8; vacío = nil). Solo enteros (el catálogo, las misiones, pnj_info).
function AD.Recorrer(tipo, fn, cursor, sigue)
	if type(fn) ~= "function" then return nil end
	if DE_OBJETOS[tipo] then
		if not AD.CargarObjetos() then return nil end
	elseif not AD.Cargar() then
		return nil
	end
	local bloques = crudo[tipo]
	if not bloques then return nil end
	if not cursor then
		cursor = { b = 1, p = 1, n = 0 }
		-- (más bloques que el del paquete: lo agregado después puede repetir ids; gana el primero, como al buscar)
		if #bloques > 2 then cursor.visto = {} end
	end
	while cursor.b <= #bloques do
		local blq = bloques[cursor.b]
		local a = find(blq, "\n", cursor.p, true)
		if not a or a >= #blq then
			cursor.b, cursor.p = cursor.b + 1, 1
		else
			local id, desde = numeroEn(blq, a + 1)
			local hasta = find(blq, "\n", a + 1, true) or (#blq + 1)
			cursor.p = hasta
			if id then
				local vis = cursor.visto
				if not (vis and vis[id]) then
					if vis then vis[id] = true end
					fn(id, blq, desde, hasta)
				end
			end
			cursor.n = cursor.n + 1
			if sigue and cursor.n % 64 == 0 and not sigue() then return cursor end
		end
	end
	return nil
end
-- (lo mismo con la lista de campos en una tabla y la salida en `out`: sin select ni varargs,
-- para recorrer miles de líneas; out[j] = el entero del campo lista[j] | nil)
function AD.CamposEnLista(blq, a, fin, lista, out)
	local k, p = 1, a
	for j = 1, #lista do
		local w = lista[j]
		while k < w and p and p < fin do
			p = find(blq, ";", p, true)
			if p and p < fin then p = p + 1 k = k + 1 else p = nil end
		end
		if p and k == w and p < fin then out[j] = (entero(blq, p)) else out[j] = nil end
	end
	return out
end
-- Cuánto lleva un AD.Recorrer (0..1, por bytes leídos), sin contar las líneas.
function AD.AvanceRecorrer(tipo, cursor)
	local bl = crudo[tipo]
	if not bl then return 1 end
	if not cursor then return 0 end
	local total, hecho = 0, 0
	for i = 1, #bl do
		total = total + #bl[i]
		if i < cursor.b then hecho = hecho + #bl[i] elseif i == cursor.b then hecho = hecho + cursor.p end
	end
	return total > 0 and hecho / total or 1
end
local valoresEn = {}
function AD.CamposEn(blq, a, fin, ...)
	local n = select("#", ...)
	local k, p = 1, a
	for j = 1, n do
		local w = select(j, ...)
		while k < w and p and p < fin do
			p = find(blq, ";", p, true)
			if p and p < fin then p = p + 1 k = k + 1 else p = nil end
		end
		if p and k == w and p < fin then
			valoresEn[j] = (entero(blq, p))
		else
			valoresEn[j] = nil
		end
	end
	return unpack(valoresEn, 1, n)
end
-- (para el banco) cuántas posiciones guarda la caché de un tipo y su tope
function AD.CacheLineas(tipo) return nLineas[tipo] or 0, TOPE_LINEAS end
-- 1.5.0: olvida los registros armados (los lugares cambian si se aprende un piso: C22)
function AD.OlvidarCache() cache = nuevaCache() end

-- Los ids de un tipo, en orden (solo números: para Cada y Cuantos).
local function idsDe(tipo)
	local l = ids[tipo]
	if l then return l end
	l = {}
	local visto = {}
	for _, b in ipairs(crudo[tipo] or {}) do
		for i in gmatch(b, "\n(%d+)\t") do
			i = tonumber(i)
			if i and not visto[i] then visto[i] = true l[#l + 1] = i end
		end
	end
	table.sort(l)
	ids[tipo] = l
	return l
end

-- 1.5.0 (rendimiento): los ids de un tipo por partes, sin trabar un cuadro (el
-- catálogo de objetos son ~2 MB: leerlo de una vez eran 100+ ms). sigue() -> bool
-- dice si queda tiempo en el cuadro. -> true al terminar (o si no hay nada que leer).
function AD.PrepararIds(tipo, sigue)
	if ids[tipo] then return true end
	if DE_OBJETOS[tipo] then
		if not AD.CargarObjetos() then return true end
	elseif not AD.Cargar() then
		return true
	end
	local p = preparando[tipo]
	if not p then p = { b = 1, pos = 1, l = {}, visto = {}, enOrden = true, ultimo = -1 } preparando[tipo] = p end
	local bloques = crudo[tipo] or {}
	local n = 0
	while p.b <= #bloques do
		local a, e, d = find(bloques[p.b], "\n(%d+)\t", p.pos)
		if not a then
			p.b, p.pos = p.b + 1, 1
		else
			p.pos = e
			local i = tonumber(d)
			if i and not p.visto[i] then
				p.visto[i] = true
				p.l[#p.l + 1] = i
				if i < p.ultimo then p.enOrden = false end
				p.ultimo = i
			end
			n = n + 1
			if n % 256 == 0 and sigue and not sigue() then return false end
		end
	end
	if not p.enOrden then table.sort(p.l) end
	ids[tipo], preparando[tipo] = p.l, nil
	return true
end

function AD.Cuantos(tipo)
	local cargar = AD.PAQUETE_DE[tipo] or AD.Cargar -- (1.7.0: un tipo de un paquete a pedido, el suyo)
	if not cargar() then return 0 end
	return #idsDe(tipo)
end
-- 1.5.6: los ids de un tipo, en orden (la lista de AlfaDatos: solo para leer, no se cambia).
function AD.Ids(tipo)
	if DE_OBJETOS[tipo] then
		if not AD.CargarObjetos() then return {} end
	elseif AD.PAQUETE_DE[tipo] then
		if not AD.PAQUETE_DE[tipo]() then return {} end
	elseif not AD.Cargar() then
		return {}
	end
	return idsDe(tipo)
end

-- (R14) lo que cuesta buscar: ids = { id, ... } (o los primeros 500 del tipo).
-- -> { ms, kb, hallados } (ms con debugprofilestop u os.clock; kb de memoria
-- de Lua que quedó ocupada). Para el banco y /alfa datos medir.
function AD.Medir(tipo, lista)
	if not AD.Cargar() then return nil end
	lista = type(lista) == "table" and lista or nil
	if not lista then
		lista = {}
		local l = idsDe(tipo)
		for i = 1, min(500, #l) do lista[i] = l[i] end
	end
	lineas[tipo], nLineas[tipo], anillos[tipo] = nil, nil, nil
	local reloj = rawget(_G, "debugprofilestop")
	local os_ = rawget(_G, "os")
	local function ahora()
		if type(reloj) == "function" then local v = reloj() if v and v > 0 then return v end end
		if os_ and os_.clock then return os_.clock() * 1000 end
		return 0
	end
	collectgarbage("collect")
	local kb0 = collectgarbage("count")
	local t0 = ahora()
	local hallados = 0
	for _, id in ipairs(lista) do if linea(tipo, id) then hallados = hallados + 1 end end
	local ms = ahora() - t0
	local kb = collectgarbage("count") - kb0
	return { ms = ms, kb = kb, hallados = hallados, n = #lista }
end

-- (1.5.0, basura: sin copiar la línea con un «;» al final; `out` se puede reusar)
local function campos(s, out)
	out = out or {}
	local i, p, n = 0, 1, #s
	while true do
		local e = find(s, ";", p, true)
		i = i + 1
		out[i] = sub(s, p, (e or (n + 1)) - 1)
		if not e then break end
		p = e + 1
	end
	for k = i + 1, #out do out[k] = nil end
	return out
end

local function numeros(s)
	local out = {}
	if type(s) ~= "string" then return out end
	for n in gmatch(s, "[^,]+") do
		local v = tonumber(n)
		if v then out[#out + 1] = v end
	end
	return out
end

local function num(s) return tonumber(s) end

-- 1.5.0: «a,b,c,d» -> { { [ka] = a, [kb] = b }, { [ka] = c, [kb] = d } }
local function pares(s, ka, kb)
	local l, out = numeros(s), {}
	for i = 1, #l - 1, 2 do out[#out + 1] = { [ka] = l[i], [kb] = l[i + 1] } end
	return out
end

-- 1.5.0 (basura): las listas vacías de una misión son una sola tabla de solo
-- lectura (eran 12 tablas nuevas por misión: armar el índice de colores del mapa,
-- que lee las 4 400, dejaba ~20 MB).
local VACIA_M = setmetatable({}, { __newindex = function() error("AlfaDatos: lista de solo lectura (copia la misión antes de cambiarla)", 2) end })
local function lista(s)
	if s == nil or s == "" then return VACIA_M end
	return numeros(s)
end
local function paresM(s, ka, kb)
	if s == nil or s == "" then return VACIA_M end
	return pares(s, ka, kb)
end
local camposM = {}
function AD.Mision(qid)
	local clave = "m:" .. tostring(qid)
	if cache[clave] then return cache[clave] end
	local s = linea("misiones", qid)
	if not s then return nil end
	local c = campos(s, camposM)
	-- 1.4.8 (C17): antesUna = grupos de «basta una de estas» (campo 16, «a,b/c,d»).
	local una = VACIA_M
	if type(c[16]) == "string" and c[16] ~= "" then
		una = {}
		for g in gmatch(c[16], "[^/]+") do
			local l = numeros(g)
			if #l > 0 then una[#una + 1] = l end
		end
	end
	local r = {
		id = tonumber(qid),
		nivel = num(c[1]), min = num(c[2]), razas = num(c[3]), clases = num(c[4]),
		inicio = lista(c[5]), fin = lista(c[6]), conObjeto = lista(c[7]),
		antes = lista(c[8]), activaAntes = lista(c[9]), exclusiva = num(c[10]),
		objetivos = lista(c[11]), area = num(c[12]), oficio = lista(c[13]),
		limite = num(c[14]), entregaObj = lista(c[15]), antesUna = una,
		-- 1.5.0: lo que da al entregarla (campos 17-22).
		recompensas = paresM(c[17], "id", "n"), elegir = paresM(c[18], "id", "n"), dinero = num(c[19]),
		rep = paresM(c[20], "faccion", "valor"), xp = num(c[21]), hechizo = num(c[22]),
		-- 1.5.7 (C5, campo 23): se puede entregar otra vez
		repetible = c[23] == "1" or nil,
	}
	cache[clave] = r
	return r
end

-- 1.7.1 (L2): las misiones que traen un campo (su número en AD.Mision), de una pasada por el texto y una vez por sesión.
-- Para buscar las pocas que piden un oficio (13: unas 140) o que son de un grupo excluyente (10: unas 430) se armaba el
-- registro de las ~4 400: 0,15 s de un jalón en el banco (abrir la guía de Pesca, o leer una misión excluyente).
-- Se pide con AD.Cada("misiones", fn, campo). -> { qid, ... } por id (la lista guardada: no se cambia)
local function misionesCon(campo)
	local clave = "misionesCon" .. campo
	local t = AD.Derivado(clave)
	if t then return t end
	if not AD.Cargar() then return {} end
	t = {}
	local visto = {}
	local forma = "\n(%d+)\t" .. ("[^;\n]*;"):rep(campo - 1) .. "[^;\n]"
	for _, b in ipairs(crudo.misiones or {}) do
		for id in gmatch(b, forma) do
			id = tonumber(id)
			if not visto[id] then visto[id] = true t[#t + 1] = id end
		end
	end
	table.sort(t)
	AD.Derivado(clave, t)
	return t
end

local anotarZona -- (abajo, con AD.EnMapa)
-- 1.5.8 (destinos): los continentes de tools/datos.py (CONTINENTES). Ahí el 5.º número de un lugar
-- es su altura cuando no está sobre el terreno (un piso de Ventormenta, Entrañas o Forjaz bajo
-- tierra) y sale como `alt`: `z` sigue siendo solo la de dentro de una instancia (quien mira
-- `z == nil` para saber «afuera», como Comercio/RecetasZona.lua, no cambia). AD.Altura lee las dos.
local CONTINENTE = { [0] = true, [1] = true }
AD.CONTINENTE = CONTINENTE
-- (1.7.2: aparte, porque «metas» viene escrito igual)
local function leerLugares(s)
	local out = {}
	if s then
		-- 1.5.0 (C22): dentro de una instancia el punto trae su altura (5.º número).
		-- 1.5.0 (ESQUEMA 5): en un continente, su zona (6.º; solo cuando cambia: la heredan
		-- los lugares que siguen en la línea; 0 = sin zona). AD.EnMapa la usa (zona).
		-- (1.5.0, basura: se lee byte a byte, sin sacar seis textos por lugar)
		local zona
		local p, n = 1, #s
		while p <= n do
			local c, x, y, r, z, zn
			c, p = entero(s, p)
			if c and byte(s, p) == 44 then x, p = entero(s, p + 1) end
			if x and byte(s, p) == 44 then y, p = entero(s, p + 1) end
			if y and byte(s, p) == 44 then r, p = entero(s, p + 1) end
			if r and r >= 0 then
				if byte(s, p) == 44 then
					z, p = entero(s, p + 1)
					if byte(s, p) == 44 then zn, p = entero(s, p + 1) end
				end
				if zn then zona = zn if zona == 0 then zona = nil end end
				-- (1.5.8: la zona heredada es de los continentes; un lugar dentro de una instancia
				-- que sigue a uno de afuera ya no se queda con la zona de afuera: C4 de
				-- analisis-coordenadas.md, «gasta tres preguntas y cae al respaldo»)
				local zl = CONTINENTE[c] and zona or nil
				if z and CONTINENTE[c] then
					out[#out + 1] = { c = c, wx = x, wy = y, r = r, alt = z, zona = zl }
				else
					out[#out + 1] = { c = c, wx = x, wy = y, r = r, z = z, zona = zl }
				end
				if zl then anotarZona(c, x, y, zl) end
			end
			local corte = find(s, "|", p, true)
			if not corte then break end
			p = corte + 1
		end
	end
	return out
end
function AD.Mundo(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return {} end
	local clave = "w:" .. ref
	if cache[clave] then return cache[clave] end
	local out = leerLugares(linea(ref > 0 and "pnj" or "objetos_mundo", ref > 0 and ref or -ref))
	cache[clave] = out
	return out
end

-- 1.7.9 (memoria del Núcleo): un solo vector para todas las preguntas al mapa (el juego lo lee al momento y no
-- lo guarda); antes cada pregunta dejaba uno nuevo de basura. Solo si SetXY/GetXY de verdad lo cambian.
local vector
do
local vec, reusar
vector = function(x, y)
	if reusar then vec:SetXY(x, y) return vec end
	local cv = rawget(_G, "CreateVector2D")
	if type(cv) ~= "function" then return { x = x, y = y, GetXY = function(v) return v.x, v.y end } end
	local v = cv(x, y)
	if reusar == nil and type(x) == "number" and type(y) == "number" then
		reusar = false
		if type(v) == "table" and type(v.SetXY) == "function" and type(v.GetXY) == "function" then
			local ok = pcall(v.SetXY, v, x + 1, y + 2)
			local ok2, a, b = pcall(v.GetXY, v)
			if ok and ok2 and a == x + 1 and b == y + 2 then
				v:SetXY(x, y)
				vec, reusar = v, true
			end
		end
	end
	return v
end
end

---------------------------------------------------------------------------
-- 1.5.0 (paridad, basura): pasar un punto al mapa de una zona sin preguntarle al juego.
-- Cada pregunta (C_Map.GetMapPosFromWorldPos / GetWorldPosFromMapPos) deja un vector nuevo
-- (~1-2 KB): Peligros, Servicios y los Lugares de la Enciclopedia y de Rutas dejaban ~6 KB
-- de basura por lugar. Ahora:
--   * la zona de cada lugar de un continente viene en el paquete (tools/datos.py, de la
--     rejilla de /alfa mapas); AD.Mundo la anota por punto (zonaDe[c][wx * 100000 + wy]);
--   * de yardas al mapa de un mapa es una recta en cada eje (x según wy, y según wx): se
--     mide una vez por mapa con tres preguntas (dos y una que la comprueba) y luego se
--     calcula. Si el punto cae fuera de 0-1 de esa zona, se pregunta como siempre.
---------------------------------------------------------------------------
local DENTRO = 0.002 -- (un borde redondeado no es «fuera»)
local zonaDe = {}  -- c -> wx * 100000 + wy -> zona (de los lugares del paquete)
local rectas = {}  -- "c:mapa" -> { a, b, cc, d } (x = a * wy + b, y = cc * wx + d) | false
function anotarZona(c, wx, wy, zona) -- luego asignada a la local de arriba

	-- (1.5.0, basura: una sola tabla por continente, con la clave wx * 100000 + wy;
	-- antes una tabla por cada wx distinto, casi una por lugar)
	local porC = zonaDe[c]
	if not porC then porC = {} zonaDe[c] = porC end
	porC[wx * 100000 + wy] = zona
end
local function zonaAnotada(c, wx, wy)
	local porC = zonaDe[c]
	return porC and wx and wy and porC[wx * 100000 + wy] or nil
end

local function preguntar(C, c, wx, wy, mapa)
	local ok, ui, pos = pcall(C.GetMapPosFromWorldPos, c, vector(wx, wy), mapa)
	if not ok or ui ~= mapa or type(pos) ~= "table" then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	return x, y
end

local intentos = {} -- clave -> veces que no se pudo medir (se reintenta con otro punto, hasta 3)
local function rectaDe(C, c, mapa, wx, wy)
	local k = c * 100000 + mapa
	local R = rectas[k]
	if R ~= nil then return R end
	if (intentos[k] or 0) >= 3 then return false end
	R = false
	local x1, y1 = preguntar(C, c, wx, wy, mapa)
	local x2, y2 = preguntar(C, c, wx + 200, wy + 200, mapa)
	local x3, y3 = preguntar(C, c, wx - 300, wy + 100, mapa)
	if x1 and x2 and x3 and x2 ~= x1 and y2 ~= y1 then
		local a, cc = (x2 - x1) / 200, (y2 - y1) / 200
		local b, d = x1 - a * wy, y1 - cc * wx
		if math.abs(a * (wy + 100) + b - x3) < 1e-4 and math.abs(cc * (wx - 300) + d - y3) < 1e-4 then
			R = { a, b, cc, d }
		end
	end
	if R then rectas[k] = R else intentos[k] = (intentos[k] or 0) + 1 end
	return R
end
AD.Rectas = function() return rectas end -- (para el banco)

-- Un punto del mundo en su mapa: uiMapID, x, y (0-100) | nil. Lo decide el juego
-- (1.5.0: o en el mapa que se le pide, `piso`: el plano de un piso de una mazmorra).
-- `zona` (opcional; si no, la del paquete para ese punto): la zona que lo contiene.
function AD.EnMapa(c, wx, wy, piso, zona)
	local C = rawget(_G, "C_Map")
	if not (C and C.GetMapPosFromWorldPos) then return nil end
	-- 1.5.0 (paridad): sin preguntarle al juego, si se sabe el mapa (el piso pedido o la
	-- zona del paquete) y su recta ya se midió; con la zona, solo si el punto cae dentro.
	local mapa = piso or zona or zonaAnotada(c, wx, wy)
	if mapa then
		local R = rectaDe(C, c, mapa, wx, wy)
		if R then
			local x, y = R[1] * wy + R[2], R[3] * wx + R[4]
			if piso or (x >= -DENTRO and x <= 1 + DENTRO and y >= -DENTRO and y <= 1 + DENTRO) then
				return mapa, floor(x * 1000 + 0.5) / 10, floor(y * 1000 + 0.5) / 10
			end
		end
	end
	local ok, ui, pos
	if piso then ok, ui, pos = pcall(C.GetMapPosFromWorldPos, c, vector(wx, wy), piso)
	else ok, ui, pos = pcall(C.GetMapPosFromWorldPos, c, vector(wx, wy)) end
	if not ok or type(ui) ~= "number" or type(pos) ~= "table" then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	-- 1.5.0 (bug de Toxic: Los Humedales -> Colina del Centinela): sin mapa pedido,
	-- el juego puede contestar un mapa que no contiene el punto (fuera de 0-1) o uno
	-- que de vuelta no da el mismo lugar. Entonces se busca la zona que sí lo
	-- contiene (los marcos medidos) y se pregunta por ella.
	if not piso and not AD.PuntoBueno(c, wx, wy, ui, x, y) then
		local otro = AD.ZonaQueContiene(c, wx, wy)
		if otro and otro ~= ui then
			local ok2, u2, p2 = pcall(C.GetMapPosFromWorldPos, c, vector(wx, wy), otro)
			if ok2 and u2 == otro and type(p2) == "table" then
				local x2, y2
				if type(p2.GetXY) == "function" then x2, y2 = p2:GetXY() else x2, y2 = p2.x, p2.y end
				if type(x2) == "number" and type(y2) == "number" then ui, x, y = otro, x2, y2 end
			end
		end
	end
	return ui, floor(x * 1000 + 0.5) / 10, floor(y * 1000 + 0.5) / 10
end

-- ¿(ui, x, y en 0-1) es de veras el punto (c, wx, wy)? Que caiga dentro del mapa.
-- (1.5.0, carga contra la 1.4.6: la vuelta al mundo para confirmarlo costaba un
-- vector y una pregunta más por punto, miles al entrar; lo que se vio en el juego
-- —un mapa que no contiene el punto— ya lo atrapa esto.)
function AD.PuntoBueno(c, wx, wy, ui, x, y)
	return not (x < -DENTRO or x > 1 + DENTRO or y < -DENTRO or y > 1 + DENTRO)
end

-- La zona más chica (marcos medidos con /alfa mapas o los ya sabidos) que
-- contiene el punto -> uiMapID | nil. Una vez por celda de 50 yd.
local zonaCache = {}
function AD.ZonaQueContiene(c, wx, wy)
	local k = c .. ":" .. floor(wx / 50) .. ":" .. floor(wy / 50)
	local v = zonaCache[k]
	if v ~= nil then return v or nil end
	local mejor, area
	local function mirar(id, m)
		if type(id) == "number" and type(m) == "table" and m.c == c and (m.tipo == nil or m.tipo >= 3)
			and m.top and m.bottom and m.left and m.right and m.top ~= m.bottom and m.left ~= m.right then
			local x = (wy - m.left) / (m.right - m.left)
			local y = (wx - m.top) / (m.bottom - m.top)
			if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				local a = math.abs((m.right - m.left) * (m.bottom - m.top))
				if not area or a < area then mejor, area = id, a end
			end
		end
	end
	local db = rawget(_G, "AlfaNucleoDB")
	local med = type(db) == "table" and type(db.mapas) == "table" and db.mapas.marcos
	if type(med) == "table" then for id, m in pairs(med) do mirar(id, m) end end
	local B = rawget(_G, "AlfaBase")
	local era = B and B.Cliente and B.Cliente.MARCOS_ERA
	if type(era) == "table" then for id, m in next, era do mirar(id, m) end end
	zonaCache[k] = mejor or false
	return mejor
end

-- (1.7.0: `ceder`, el de una tarea: una veta común tiene cientos de puntos y pasarlos al mapa de un
-- jalón eran 30 ms la primera vez)
function AD.Lugares(ref, ceder)
	ref = tonumber(ref)
	if not ref then return {} end
	local clave = "l:" .. ref
	if cache[clave] then return cache[clave] end
	local out = {}
	local mundo = AD.Mundo(ref)
	for i, p in ipairs(mundo) do
		if ceder and i % 40 == 0 then ceder() end
		local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
		-- 1.5.0 (C22): dentro de una mazmorra de varios pisos, el piso que dice su
		-- altura (lo que aprendió la Brújula: AD.PisoDe, de Alfa_Mazmorras).
		if ui and p.z and type(AD.PisoDe) == "function" then
			local okP, piso = pcall(AD.PisoDe, p.c, p.z, ui)
			if okP and type(piso) == "number" and piso ~= ui then
				local u2, x2, y2 = AD.EnMapa(p.c, p.wx, p.wy, piso)
				if u2 == piso and x2 and x2 >= 0 and x2 <= 100 and y2 >= 0 and y2 <= 100 then ui, x, y = u2, x2, y2 end
			end
		end
		-- 1.4.7 (R12): cada lugar lleva su punto del mundo (c, wx, wy): los que
		-- no caen en ningún mapa se saltan y Lugares[i] ya no es Mundo[i].
		if ui then out[#out + 1] = { map = ui, x = x, y = y, r = p.r, c = p.c, wx = p.wx, wy = p.wy, z = p.z, alt = p.alt } end
	end
	-- 1.4.7 (C2): una lista vacía con puntos en el mundo es que el juego aún
	-- no pasa puntos a mapas (C_Map no responde al entrar): no se guarda, así
	-- la próxima vez se vuelve a preguntar.
	if #out > 0 or #mundo == 0 then cache[clave] = out end
	return out
end

-- 1.7.2 (14): lo que pide una misión y nadie del mapa lo da (tools/metas.py).
--   AD.Meta(qid, k) -> { lugares... } como los de AD.Lugares, del objetivo k de la misión (1, 2, 3...: el orden de
--     AD.Mision(qid).objetivos) | nil. `mapa` (en la lista) = está en ese campo de batalla o esa mazmorra (su número del
--     juego; la lista va vacía): AD.Nombre("instancia", mapa).
--   AD.Manera(objeto) -> { forma = AD.MANERA.X, quien... } | nil   cómo se consigue un objeto que no tiene lugar
AD.MANERA = { FABRICA = 1, OTRA_MISION = 2, BATALLA = 3, DESENCANTA = 4, DESUELLA = 5, USA = 6, SUELTA = 7, ROBA = 8,
	CLASE = 9, DENTRO = 10, VENDE = 11, PESCA = 12 }
function AD.MetaMundo(qid, k)
	qid, k = tonumber(qid), tonumber(k)
	if not (qid and k and k >= 1 and k <= 9) then return nil end
	local clave = "mm:" .. qid .. ":" .. k
	if cache[clave] == nil then
		local s = linea("metas", qid * 10 + k)
		cache[clave] = s and leerLugares(s) or false
	end
	return cache[clave] or nil
end
function AD.Meta(qid, k)
	local mundo = AD.MetaMundo(qid, k)
	if not mundo then return nil end
	local clave = "ml:" .. qid .. ":" .. k
	if cache[clave] then return cache[clave] end
	local out = {}
	for _, p in ipairs(mundo) do
		if not CONTINENTE[p.c] then
			out.mapa = p.c
		else
			local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
			if ui then out[#out + 1] = { map = ui, x = x, y = y, r = p.r, c = p.c, wx = p.wx, wy = p.wy, alt = p.alt } end
		end
	end
	if #out > 0 or out.mapa then cache[clave] = out end -- (vacía: el juego aún no pasa puntos a mapas; se vuelve a preguntar)
	return out
end
function AD.Manera(item)
	local s = linea("maneras", tonumber(item) or 0)
	if not s then return nil end
	local out = { forma = tonumber(s:match("^%d+")) }
	for n in (s:match(";(.*)$") or ""):gmatch("%d+") do out[#out + 1] = tonumber(n) end
	return out
end

-- 1.5.8 (destinos): la altura de un lugar de ref (PNJ > 0, objeto del mundo < 0) -> z | nil.
-- La del lugar más cercano a (c, wx, wy) a lo más ALTURA_YD más su radio; sin punto, la del
-- primero que la tenga. En un continente solo la traen los que no están sobre el terreno (alt);
-- dentro de una instancia, todos (z). nil: sobre el terreno o no se sabe (el buscador de caminos
-- decide el piso como siempre). Contrato con el buscador: docs/notas-1.5.8/destinos.md.
local ALTURA_YD = 20
function AD.Altura(ref, c, wx, wy)
	local mejor, dm
	for _, p in ipairs(AD.Mundo(ref)) do
		local h = p.alt or p.z
		if h then
			if not (c and wx and wy) then return h end
			if p.c == c then
				local d = sqrt((p.wx - wx) ^ 2 + (p.wy - wy) ^ 2)
				if d <= ALTURA_YD + (p.r or 0) and (not dm or d < dm) then mejor, dm = h, d end
			end
		end
	end
	return mejor
end

-- 1.5.3: lo aprendido de un PNJ u objeto cambió (Alfa_Nucleo/Aprende.lua): sus lugares se vuelven a armar.
function AD.OlvidarLugares(ref)
	ref = tonumber(ref)
	if ref then cache["l:" .. ref] = nil end
end

function AD.Fuentes(item)
	local clave = "o:" .. tostring(item)
	if cache[clave] then return cache[clave] end
	local s = linea("objetos", item)
	if not s then return nil end
	local c = campos(s)
	local r = { pnj = {}, obj = {}, vende = numeros(c[3]) }
	local a = numeros(c[1])
	for i = 1, #a - 1, 2 do r.pnj[#r.pnj + 1] = { id = a[i], pct = a[i + 1] } end
	local b = numeros(c[2])
	for i = 1, #b - 1, 2 do r.obj[#r.obj + 1] = { id = b[i], pct = b[i + 1] } end
	cache[clave] = r
	return r
end

-- 1.4.6 (mapa): lo que suelta un jefe -> { { id, pct, mision }, ... } | nil
-- (de más probable a menos; mision = objeto de una misión). Solo jefes
-- (rango de jefe o los que cierran un encuentro de mazmorra). Los nombres y los
-- íconos los da el juego (C_Item), nunca el paquete.
function AD.Botin(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "b:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("botin", npc)
	if not s then return nil end
	local a, r = numeros(s), {}
	for i = 1, #a - 1, 2 do
		local p = a[i + 1]
		r[#r + 1] = { id = a[i], pct = p < 0 and -p or p, mision = p < 0 or nil }
	end
	cache[clave] = r
	return r
end

-- El PNJ que cierra un encuentro de mazmorra (el número de ENCOUNTER_START /
-- ENCOUNTER_END) -> npcID | nil.
function AD.JefeDeEncuentro(encuentro)
	local s = linea("encuentros", encuentro)
	return s and tonumber(s:match("^(%d+)")) or nil
end

---------------------------------------------------------------------------
-- 1.4.9 (R19/C19): PNJ y objetos del mundo que solo salen en una fiesta del
-- año (game_event_creature/gameobject de las bases, solo los de un evento con
-- número de fiesta del juego: 141 Festival de Invierno, 324 Halloween...).
--   AD.Fiesta(ref) -> { fiesta, ... } | nil   (ref: PNJ > 0, objeto del mundo < 0)
--   AD.EsDeFiesta(ref) -> bool
-- Solo números: el nombre de la fiesta lo da el juego.
---------------------------------------------------------------------------
function AD.Fiesta(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return nil end
	local clave = "fi:" .. ref -- (1.7.9: era "f:", la misma de AD.FuentesDe: un objeto con el número de un PNJ de fiesta salía sin fuentes)
	if cache[clave] then return cache[clave] end
	local s = linea(ref > 0 and "pnj_fiesta" or "obj_fiesta", ref > 0 and ref or -ref)
	if not s then return nil end
	local r = numeros(s)
	if #r == 0 then return nil end
	cache[clave] = r
	return r
end
function AD.EsDeFiesta(ref) return AD.Fiesta(ref) ~= nil end

---------------------------------------------------------------------------
-- 1.4.8 (R16): lo que dice la plantilla de un PNJ.
---------------------------------------------------------------------------
local BANDERAS = { misiones = 2, vende = 4, vuelos = 8, entrena = 16, posada = 128, banco = 256,
	subasta = 4096, establos = 8192, repara = 16384 }
AD.BANDERAS = BANDERAS
local function conBandera(f, b)
	if not f or f <= 0 then return false end
	return floor(f / b) % 2 == 1 -- (b es una potencia de 2: sin depender de bit)
end
function AD.Info(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "i:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("pnj_info", npc)
	if not s then return nil end
	local c = campos(s)
	local f = num(c[4]) or 0
	local r = { id = npc, rango = num(c[1]) or 0, nivelMin = num(c[2]) or 0, nivelMax = num(c[3]) or 0,
		banderas = f, reaparece = num(c[7]) or 0, es = {} }
	if r.nivelMax < r.nivelMin then r.nivelMax = r.nivelMin end
	-- 1.5.0: de qué lado es (campo 8: 1 Alianza, 2 Horda; nada: los dos o ninguno)
	local lado = num(c[8])
	r.lado = lado == 1 and "A" or lado == 2 and "H" or nil
	for nombre, b in pairs(BANDERAS) do r.es[nombre] = conBandera(f, b) end
	if r.es.entrena then r.entrenador = { tipo = num(c[5]) or 0, clase = num(c[6]) } end
	-- 1.5.2 (Subir Desuello): el tipo de criatura (campo 9: 1 bestia, 2 dragonante,
	-- 7 humanoide...; nil si el paquete es viejo) y si se desuella (campo 10).
	r.tipoCriatura = num(c[9])
	r.desollable = num(c[10]) == 1
	-- 1.5.4: 2 = una bestia de Forever que se vio y nadie ha desollado (por confirmar)
	r.porConfirmar = num(c[10]) == 2
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.4.8 (R17): los objetos de todos los días y lo que vende cada comerciante.
---------------------------------------------------------------------------
local TIPO_OBJETO = { "reactivo", "municion", "comida", "agua" } -- (1-4: tools/datos.py)
function AD.ObjetoInfo(item)
	item = tonumber(item)
	if not item then return nil end
	local clave = "j:" .. item
	if cache[clave] then return cache[clave] end
	local s = linea("objetos_info", item)
	if not s then return nil end
	local c = campos(s)
	local r = { id = item, clase = num(c[1]) or 0, subclase = num(c[2]) or 0, tipo = TIPO_OBJETO[num(c[3]) or 0],
		compra = num(c[4]) or 0, venta = num(c[5]) or 0, porCompra = num(c[6]) or 1, pila = num(c[7]) or 1 }
	cache[clave] = r
	return r
end
function AD.Vende(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "v:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("vende", npc)
	if not s then return nil end
	local a, r = numeros(s), {}
	for i = 1, #a - 1, 2 do r[#r + 1] = { id = a[i], maximo = a[i + 1] } end
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.4.7: lo que piden los módulos que dejan el Codex del motor. Todo sale de
-- las bases (y, cuando Alfa_Nucleo/Aprende.lua lo llene, de lo aprendido en
-- Forever: AD.DeLoAprendido(tipo, id, campo)). Nunca en combate: AD.Cargar()
-- no carga el paquete en una pelea y entonces todo da vacío.
--
--   AD.Cada(tipo, fn, campo?)    fn(id) por cada registro ("misiones", "pnj",
--                                "objetos_mundo", "objetos", "botin"); fn -> true para
--   AD.Pnj(id) / AD.ObjetoMundo(id) -> { id, lugares, mundo, da = {qid}, recibe = {qid} } | nil
--   AD.ConRol(rol) -> { id, ... }   "da", "recibe" (misiones) o "vende" (objetos)
--   AD.Siguientes(qid) -> { qid, ... }   las que la piden antes (cadena)
--   AD.Lado(qid) -> "A" | "H" | nil (las dos)
--   AD.Elegible(qid, jugador) -> bool, motivo   jugador = { nivel, raza, clase, hecha = fn(qid) }
--                                (sin jugador: el tuyo, del juego)
--   AD.NivelGris(nivel) -> el nivel más alto que es gris para ese nivel (fórmula clásica)
--   AD.ObjetivosDeObjeto(item) / AD.ObjetivosDePnj(npc) -> { qid, ... }
--   AD.MasCerca(ref, mapa, x, y) -> { map, x, y, r }, distancia (en puntos 0-100) | nil
--   AD.MejorFuente(item) -> { tipo = "pnj" | "objeto" | "vende", id, pct } | nil
--   AD.Mazmorra(mapa) -> la mazmorra con sus entradas, jefes y misiones (1.5.0: abajo)
--   AD.Nombre(tipo, id) -> texto | nil   (del juego o de lo aprendido; nunca del paquete: abajo)
---------------------------------------------------------------------------

-- (1.7.1, L2: `campo`, opcional, solo de "misiones": las que traen ese campo, sin armar las demás)
function AD.Cada(tipo, fn, campo)
	if type(fn) ~= "function" or not AD.Cargar() then return end
	local l = campo and tipo == "misiones" and misionesCon(campo) or idsDe(tipo)
	for i = 1, #l do
		if fn(l[i]) == true then return end
	end
end

-- Índices al revés. 1.4.8 (R18): se armaban en lotes (AD.PrepararIndices) y, si
-- alguien los pedía antes, de una vez (~0,12 s y 22 MB: entregar la primera misión,
-- el primer comerciante).
-- 1.5.6 (R1, idea A): vienen hechos en el paquete («alreves» y «roles», tools/datos.py)
-- y aquí solo se leen (una búsqueda binaria por pregunta, como todo lo demás). En el
-- juego solo se arma lo que llegó DESPUÉS de los índices hechos (un bloque de misiones
-- u objetos que agregó una prueba, o un paquete viejo sin ellos: entonces todo, como
-- antes): `alReves` es ese «delta», con la forma de siempre.
local alReves
local armando -- { r, fase, i, lista, oyentes } mientras se arma el delta en lotes
local PRESUPUESTO_MS, POR_LOTE = 4, 250
local lineasH, lineaDe -- (1.5.6, F2: las líneas de historia, abajo)
function AD.OlvidarIndices() alReves, armando, lineasH, lineaDe = nil, nil, nil, nil end
local function agregar(t, k, v)
	local l = t[k]
	if not l then l = {} t[k] = l end
	l[#l + 1] = v
end
local function nuevoIndice()
	return { da = {}, recibe = {}, siguientes = {}, objeto = {}, pnj = {}, vende = {}, exclusivas = {}, empieza = {}, misiones = {} }
end
local function deMision(r, qid)
	local m = AD.Mision(qid)
	if not m then return end
	r.misiones[#r.misiones + 1] = qid
	for _, ref in ipairs(m.inicio) do agregar(r.da, ref, qid) end
	for _, ref in ipairs(m.fin) do agregar(r.recibe, ref, qid) end
	for _, a in ipairs(m.antes) do agregar(r.siguientes, a < 0 and -a or a, qid) end
	for _, g in ipairs(m.antesUna or {}) do
		for _, a in ipairs(g) do agregar(r.siguientes, a, qid) end
	end
	if m.exclusiva and m.exclusiva > 0 then agregar(r.exclusivas, m.exclusiva, qid) end
	local o = m.objetivos
	for i = 1, #o - 1, 3 do
		if o[i + 1] == 0 then -- (1.7.2: una de Forever de la que no se sabe qué pide)
		elseif o[i] == 1 then agregar(r.pnj, o[i + 1], qid) elseif o[i] == 2 then agregar(r.objeto, o[i + 1], qid) end
	end
	for _, it in ipairs(m.conObjeto) do agregar(r.empieza, it, qid) end
end
local function deObjeto(r, item)
	local f = AD.Fuentes(item)
	for _, v in ipairs(f and f.vende or {}) do r.vende[v] = true end
end

-- 1.5.6: ¿hay índices hechos? y los ids de un tipo que NO cubren (los bloques que
-- llegaron después; sin índices hechos, todos). Una id que ya estaba en un bloque
-- cubierto se salta: AD.Mision lee la del paquete, y esa ya está en los hechos.
local function hayHechos() return crudo.alreves ~= nil and cubre.misiones ~= nil end
local SIN_IDS = {}
local function idsSinCubrir(tipo)
	local bl = crudo[tipo] or {}
	local desde = (hayHechos() and cubre[tipo] or 0) + 1
	if desde > #bl then return SIN_IDS end
	if desde == 1 then return idsDe(tipo) end
	local out, visto = {}, {}
	for k = desde, #bl do
		for i in gmatch(bl[k], "\n(%d+)\t") do
			i = tonumber(i)
			if i and not visto[i] then
				visto[i] = true
				local pos = posLinea(tipo, i)
				if not (pos and floor(pos / POS) < desde) then out[#out + 1] = i end
			end
		end
	end
	sort(out)
	return out
end
local function faltaDelta()
	if not hayHechos() then return true end
	return #(crudo.misiones or {}) > (cubre.misiones or 0) or #(crudo.objetos or {}) > (cubre.objetos or 0)
end

-- Un paso de la tarea: hasta `tope` registros (o el presupuesto). -> true al terminar
local function avanzar(t, tope, reloj, sigue)
	local t0 = reloj and reloj() or nil
	local hechos = 0
	t.listas = t.listas or { idsSinCubrir("misiones"), idsSinCubrir("objetos") }
	while true do
		local lista = t.listas[t.fase]
		local i = t.i + 1
		if i > #lista then
			if t.fase == 1 then t.fase, t.i = 2, 0
			else return true end
		else
			t.i = i
			if t.fase == 1 then deMision(t.r, lista[i]) else deObjeto(t.r, lista[i]) end
			hechos = hechos + 1
			if tope and hechos >= tope then return false end
			if t0 and hechos % 25 == 0 and (reloj() - t0 >= PRESUPUESTO_MS or (sigue and not sigue())) then return false end
		end
	end
end
local function terminarIndices(t)
	alReves = t.r
	armando = nil
	for _, fn in ipairs(t.oyentes) do
		local ok, err = pcall(fn)
		if not ok then N.Error(err) end
	end
end
local function lote()
	local t = armando
	if not t then return end
	if enCombate() then
		N.Despues(1, lote)
		return
	end
	local reloj = rawget(_G, "debugprofilestop")
	-- 1.4.9 (O12): el presupuesto del cuadro es de todos (N.Tarea, Reloj.lua).
	local Tr = N.Tarea
	local tt = Tr and Tr.Abrir() or nil
	local sigue = Tr and function() return Tr.Sigue(tt) end or nil
	local ok, fin = pcall(avanzar, t, POR_LOTE, type(reloj) == "function" and reloj or nil, sigue)
	if Tr then Tr.Cerrar(tt) end
	if not ok then
		armando = nil
		N.Error(fin)
		return
	end
	if fin then terminarIndices(t) return end
	t.lotes = t.lotes + 1
	N.Despues(0, lote)
end
-- (1.5.6: con los índices hechos y nada que sumar, el delta vacío está listo al momento)
local function deltaListo()
	if alReves then return true end
	if cargado and not faltaDelta() then alReves = nuevoIndice() return true end
	return false
end
-- -> true si ya estaban (fn corre al momento); false si quedan por armar (fn al terminar)
function AD.PrepararIndices(fn)
	if deltaListo() then
		if type(fn) == "function" then fn() end
		return true
	end
	if not AD.Cargar() then return false end
	if deltaListo() then
		if type(fn) == "function" then fn() end
		return true
	end
	if not armando then
		armando = { r = nuevoIndice(), fase = 1, i = 0, oyentes = {}, lotes = 0 }
		N.Despues(0, lote)
	end
	if type(fn) == "function" then armando.oyentes[#armando.oyentes + 1] = fn end
	return false
end
function AD.IndicesListos() return cargado and deltaListo() or false end
function AD.LotesIndices() return armando and armando.lotes or nil end
-- 1.5.6: cuántas misiones se indexaron en el juego (el delta; 0 con los índices hechos)
function AD.IndicesArmados() return alReves and #alReves.misiones or 0 end
-- 1.5.6: ¿vienen hechos los índices en el paquete cargado?
function AD.IndicesHechos() return cargado and hayHechos() or false end
local function indices()
	if deltaListo() then return alReves end
	if not AD.Cargar() then return nil end
	if deltaListo() then return alReves end
	-- (lo que faltaba se termina de una vez: quien pregunta necesita la respuesta ya;
	-- con los índices hechos es solo lo que llegó después)
	local t = armando or { r = nuevoIndice(), fase = 1, i = 0, oyentes = {}, lotes = 0 }
	armando = t
	avanzar(t, nil, nil)
	terminarIndices(t)
	return alReves
end

-- 1.5.6: un campo de una línea de los índices hechos -> lista nueva de números | nil
local CAMPO = { da = 1, recibe = 2, daObj = 3, recibeObj = 4, siguientes = 5, exclusivas = 6, objeto = 7, pnj = 8,
	empieza = 9, zona = 10, zonaOtra = 11 }
local camposA = {}
local function hecho(campo, id)
	id = tonumber(id)
	if not (id and crudo.alreves) or id < 1 then return nil end
	local s = linea("alreves", id)
	if not s then return nil end
	local c = campos(s, camposA)
	local v = c[CAMPO[campo]]
	if not v or v == "" then return nil end
	return numeros(v)
end
-- Dos listas en orden de id -> una (la primera puede ser nil); sin repetir lo del delta.
local function juntar(a, b)
	if not b or #b == 0 then return a or {} end
	if not a or #a == 0 then
		local out = {}
		for i = 1, #b do out[i] = b[i] end
		return out
	end
	local out, i, j = {}, 1, 1
	while i <= #a or j <= #b do
		local x, y = a[i], b[j]
		if y == nil or (x ~= nil and x <= y) then out[#out + 1] = x i = i + 1
		else out[#out + 1] = y j = j + 1 end
	end
	return out
end
-- La lista de un ref (PNJ > 0, objeto del mundo < 0) en «da» o «recibe».
local function deRef(rol, ref)
	ref = tonumber(ref) or 0
	local r = indices()
	local d = r and r[rol][ref]
	if ref > 0 then return juntar(hecho(rol, ref), d) end
	if ref < 0 then return juntar(hecho(rol == "da" and "daObj" or "recibeObj", -ref), d) end
	return juntar(nil, d)
end
local function deId(campo, delta, id)
	id = tonumber(id) or 0
	local r = indices()
	return juntar(hecho(campo, id), r and r[delta][id])
end

local function copia(l)
	local out = {}
	for i = 1, #(l or {}) do out[i] = l[i] end
	return out
end

local function lugarDe(ref)
	local mundo = AD.Mundo(ref)
	if #mundo == 0 then return nil end
	return { id = ref < 0 and -ref or ref, lugares = AD.Lugares(ref), mundo = mundo,
		da = deRef("da", ref), recibe = deRef("recibe", ref) }
end

function AD.Pnj(id)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	return lugarDe(id)
end

function AD.ObjetoMundo(id)
	id = tonumber(id)
	if not id or id <= 0 then return nil end
	return lugarDe(-id)
end

-- 1.5.6: una línea de «roles» (1 dan misiones, 2 las reciben, 3 venden objetos de misión,
-- 4 misiones sin zona sabida) -> lista nueva
local function rol(n)
	if not crudo.roles then return {} end
	local s = linea("roles", n)
	return s and numeros(s) or {}
end
function AD.ConRol(r_)
	local r = indices()
	if not r then return {} end
	local out
	local de = r_ == "da" and 1 or r_ == "recibe" and 2 or r_ == "vende" and 3 or nil
	if not de then return {} end
	out = hayHechos() and rol(de) or {}
	local ya = {}
	for _, x in ipairs(out) do ya[x] = true end
	local extra = false
	if r_ == "da" or r_ == "recibe" then
		for ref in pairs(r[r_]) do if ref > 0 and not ya[ref] then out[#out + 1] = ref extra = true end end
	else
		for ref in pairs(r.vende) do if not ya[ref] then out[#out + 1] = ref extra = true end end
	end
	if extra then table.sort(out) end
	return out
end

function AD.Siguientes(qid) return deId("siguientes", "siguientes", qid) end

-- 1.4.8 (R18): quién da y quién recibe (ref: PNJ > 0, objeto del mundo < 0) y
-- qué misiones piden juntar un objeto.
function AD.DaMisiones(ref) return deRef("da", ref) end
function AD.RecibeMisiones(ref) return deRef("recibe", ref) end
function AD.PideObjeto(item) return deId("objeto", "objeto", item) end
-- 1.5.6: las misiones que empieza un objeto (el que las da al usarlo: con_objeto)
function AD.EmpiezanCon(item) return deId("empieza", "empieza", item) end
-- 1.5.6: las misiones que se toman en una zona (uiMapID), en orden de nivel y de id, tal
-- como las ordena la Enciclopedia. Solo las de zona sabida en el paquete; las demás (y las
-- que llegaron después) las da AD.MisionesSinZona() para que quien las use calcule la suya.
-- 1.8.1 (punto 17): con todas = true, también las que se toman ahí de otro PNJ u objeto (o de otro lugar del mismo)
-- y cuya zona de arriba es otra (campo 11 de «alreves»): las de la zona primero, luego esas, sin repetir. El
-- minimapa (Alfa_Mundo/MisionesColor.lua) lo usa así; la Enciclopedia, sin todas (cada misión en una zona).
function AD.MisionesDeZona(mapa, todas)
	mapa = tonumber(mapa)
	if not mapa or not AD.Cargar() then return {} end
	local l = hecho("zona", mapa) or {}
	if not todas then return l end
	local otras = hecho("zonaOtra", mapa)
	if not otras then return l end
	local ya = {}
	for _, q in ipairs(l) do ya[q] = true end
	for _, q in ipairs(otras) do if not ya[q] then ya[q] = true l[#l + 1] = q end end
	return l
end
-- 1.5.6 (F2): las líneas de historia de Forever, leídas del juego instalado (tools/datos.py con
-- tools/casc.py: QuestLineXQuest, QuestPOIBlob, QuestPOIPoint; «historia» y «poi», Historia.lua).
-- Las bases de los servidores no las traen: son las misiones propias de Forever.
--   AD.LineasHistoria() -> { { id = línea, misiones = { qid, ... } (en su orden) }, ... } (por id de línea)
--   AD.LineaDeMision(qid) -> línea, posición (1, 2...) | nil
--   AD.ZonasMision(qid) -> { { objetivo = "inicio" | "entrega" | n (1, 2...: el objetivo n de la misión),
--       mapa = uiMapID, c = continente, puntos = { { wx, wy }, ... } (yardas del mundo),
--       wx, wy = el centro }, ... } (vacía si no tiene). Para el mapa: AD.EnMapa(z.c, z.wx, z.wy, z.mapa).
-- (se arman una vez: son 3 líneas y 22 misiones)
local function armarLineas()
	if lineasH then return end
	lineasH, lineaDe = {}, {}
	if not (AD.Cargar() and crudo.historia) then lineasH = nil return end
	for _, b in ipairs(crudo.historia) do
		for l, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
			l = tonumber(l)
			if l and not lineaDe["l" .. l] then
				lineaDe["l" .. l] = true
				local qs = numeros(resto)
				lineasH[#lineasH + 1] = { id = l, misiones = qs }
				for i, q in ipairs(qs) do if not lineaDe[q] then lineaDe[q] = { l, i } end end
			end
		end
	end
	sort(lineasH, function(a, b) return a.id < b.id end)
end
function AD.LineasHistoria()
	armarLineas()
	local out = {}
	for i, l in ipairs(lineasH or {}) do out[i] = { id = l.id, misiones = copia(l.misiones) } end
	return out
end
function AD.LineaDeMision(qid)
	armarLineas()
	local e = lineaDe and lineaDe[tonumber(qid) or 0]
	if type(e) ~= "table" then return nil end
	return e[1], e[2]
end
local QUE_POI = { [32] = "inicio", [-1] = "entrega" }
function AD.ZonasMision(qid)
	qid = tonumber(qid)
	if not qid or qid < 1 or not crudo.poi then return {} end
	local s = linea("poi", qid)
	if not s then return {} end
	local out = {}
	for parte in gmatch(s, "[^|]+") do
		local l = numeros(parte)
		if #l >= 5 then
			local o = l[1]
			local z = { objetivo = QUE_POI[o] or (o >= 0 and o + 1) or o, mapa = l[2], c = l[3], puntos = {} }
			local sx, sy = 0, 0
			for i = 4, #l - 1, 2 do
				z.puntos[#z.puntos + 1] = { l[i], l[i + 1] }
				sx, sy = sx + l[i], sy + l[i + 1]
			end
			z.wx, z.wy = floor(sx / #z.puntos + 0.5), floor(sy / #z.puntos + 0.5)
			out[#out + 1] = z
		end
	end
	return out
end
function AD.MisionesSinZona()
	if not AD.Cargar() then return {} end
	local r = indices()
	local out = hayHechos() and rol(4) or {}
	return juntar(out, r and r.misiones)
end

-- Máscaras de raza clásicas: Humano 1, Enano 4, Elfo de la noche 8, Gnomo 64 /
-- Orco 2, No-muerto 16, Tauren 32, Trol 128.
local ALIANZA, HORDA = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128
local function tiene(mascara, b) return bit and bit.band(mascara, b) ~= 0 or false end

function AD.Lado(qid)
	local m = AD.Mision(qid)
	return AD.LadoDeRazas(m and m.razas)
end
-- 1.5.6: lo mismo desde la máscara de razas (sin armar la misión: la Enciclopedia la lee con AD.CamposEn)
function AD.LadoDeRazas(r)
	if not r or r == 0 or not bit then return nil end
	local a, h = tiene(r, ALIANZA), tiene(r, HORDA)
	if a and not h then return "A" end
	if h and not a then return "H" end
	return nil
end

local function jugadorDelJuego()
	local nivel = UnitLevel and N.LeerNumero(UnitLevel("player"))
	local raza, clase
	if UnitRace then raza = N.LeerNumero((select(3, UnitRace("player")))) end
	if UnitClass then clase = N.LeerNumero((select(3, UnitClass("player")))) end
	local Q = rawget(_G, "C_QuestLog")
	local Cl = N.Cliente
	-- (1.7.0: por N.Cliente, que también sabe de lo que acabas de entregar)
	local hecha = Cl and Cl.MisionHecha or (Q and Q.IsQuestFlaggedCompleted and function(q) return N.Si(Q.IsQuestFlaggedCompleted(q)) end)
	-- 1.4.8 (C17): en tu diario (para las que solo se toman con otra activa).
	local activa = (Cl and Cl.EnMision) and function(q) return Cl.EnMision(q) and true or false end
		or (Q and Q.IsOnQuest and function(q) return N.Si(Q.IsOnQuest(q)) end) or nil
	local faccion = UnitFactionGroup and UnitFactionGroup("player") or nil
	return { nivel = nivel, raza = raza, clase = clase, faccion = faccion, hecha = hecha, activa = activa }
end

-- 1.7.2 (16): ¿hay quien la dé? Las bases traen unas 180 misiones que nadie da ni empieza ningún objeto (pruebas y versiones
-- que el juego ya cambió), y ~2 000 sin bando escrito que solo da (o solo recibe) gente de uno. lado: "A" | "H" (el tuyo)
-- | nil. -> true | false, "nadie" | false, "faccion". Lo que no se sabe cuenta como que sí: las de Forever, quien no tiene
-- bando, lo aprendido jugando (AD.Mision ya lo trae) y las que empieza un objeto (menos si nadie la recibe ni ese objeto
-- sale de ningún lado: la 1, la 1155 y la 3482, de prueba).
local FOREVER = 30000
local function soloDelOtro(refs, lado)
	for _, ref in ipairs(refs) do
		local i = ref > 0 and AD.Info(ref) or nil
		if not (i and i.lado) or i.lado == lado then return false end
	end
	return #refs > 0
end
function AD.HayQuienLaDe(qid, lado)
	local m = AD.Mision(qid)
	if not m then return true end
	local da, recibe, conObjeto = m.inicio or {}, m.fin or {}, m.conObjeto or {}
	local empieza = #conObjeto > 0 or m.lugarInicio
	if (tonumber(qid) or 0) < FOREVER and #da == 0 then
		if not empieza then return false, "nadie" end
		if #recibe == 0 and not m.lugarInicio then
			local sale
			for _, item in ipairs(conObjeto) do sale = sale or linea("objetos", item) end
			if not sale then return false, "nadie" end
		end
	end
	if lado and ((not empieza and soloDelOtro(da, lado)) or soloDelOtro(recibe, lado)) then return false, "faccion" end
	return true
end

function AD.Elegible(qid, jugador)
	local m = AD.Mision(qid)
	if not m then return false, "sinDatos" end
	local j = type(jugador) == "table" and jugador or jugadorDelJuego()
	if j.hecha and j.hecha(m.id) then return false, "hecha" end
	if m.min and j.nivel and j.nivel < m.min then return false, "nivel" end
	if bit and m.razas and m.razas > 0 and j.raza and not tiene(m.razas, 2 ^ (j.raza - 1)) then
		-- 1.5.0: una raza que no es de las 8 clásicas (Skyborne) entra en las de toda su facción
		local f = j.raza > 8 and (j.faccion == "Alliance" and ALIANZA or j.faccion == "Horde" and HORDA) or nil
		if not (f and bit.band(m.razas, f) == f) then return false, "raza" end
	end
	if bit and m.clases and m.clases > 0 and j.clase and not tiene(m.clases, 2 ^ (j.clase - 1)) then return false, "clase" end
	local hay, porque = AD.HayQuienLaDe(qid, j.faccion == "Alliance" and "A" or j.faccion == "Horde" and "H" or nil)
	if not hay then return false, porque end
	if j.hecha then
		for _, a in ipairs(m.antes) do
			if a > 0 and not j.hecha(a) then return false, "antes" end
		end
		-- 1.4.8 (C17): de cada grupo «una de», basta una hecha.
		for _, g in ipairs(m.antesUna or {}) do
			local alguna = false
			for _, a in ipairs(g) do if j.hecha(a) then alguna = true break end end
			if not alguna then return false, "antes" end
		end
		-- y en un grupo excluyente (ExclusiveGroup > 0), hecha una ya no salen las otras.
		if m.exclusiva and m.exclusiva > 0 then
			for _, otra in ipairs(deId("exclusivas", "exclusivas", m.exclusiva)) do
				if otra ~= m.id and j.hecha(otra) then return false, "excluida" end
			end
		end
	end
	-- 1.4.8 (C17): las que solo se toman con otra en el diario.
	if j.activa and #(m.activaAntes or {}) > 0 then
		local alguna = false
		for _, a in ipairs(m.activaAntes) do if j.activa(a) then alguna = true break end end
		if not alguna then return false, "activa" end
	end
	return true
end

function AD.NivelGris(nivel)
	nivel = tonumber(nivel) or 0
	if nivel <= 5 then return 0 end
	if nivel <= 39 then return nivel - floor(nivel / 10) - 5 end
	if nivel <= 59 then return nivel - floor(nivel / 5) - 1 end
	return nivel - 9
end

function AD.ObjetivosDeObjeto(item) return deId("objeto", "objeto", item) end

function AD.ObjetivosDePnj(npc) return deId("pnj", "pnj", npc) end

function AD.MasCerca(ref, mapa, x, y)
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	local mejor, dm
	for _, l in ipairs(AD.Lugares(ref)) do
		if l.map == mapa then
			local d = sqrt((l.x - x) ^ 2 + (l.y - y) ^ 2)
			if not dm or d < dm then mejor, dm = l, d end
		end
	end
	return mejor, dm
end

---------------------------------------------------------------------------
-- 1.5.5 (NAV1, NAV8, PL6): dónde conseguir algo, desde donde estás.
--   AD.MasCercano(refs, op) -> mejor, lista
--     refs: { ref, ... } (PNJ > 0, objeto del mundo < 0). op (todo opcional):
--       desde = { c, wx, wy }   de dónde se mide (de fábrica, tú: N.Cliente.PosicionJugador)
--       lado = "A" | "H" | false   los PNJ del otro lado no cuentan (de fábrica, tu facción; false: todos)
--       viaje = false           sin N.Viaje.Estimar (solo la recta; de fábrica se miden por camino
--                               los AD.CANDIDATOS más cercanos en recta, y solo si se mide desde ti)
--       espera = fn(ref) -> s   segundos que se suman a cada uno (lo que tarda en caer, en comprar)
--     mejor = { ref, c, wx, wy, map, x, y, yardas (recta; nil en otro continente), segundos
--       (camino estimado o la recta con N.Viaje.Segundos —1.5.5, NAV11: × su rodeo, a tu paso; sin
--       N.Viaje, × AD.RODEO / AD.A_PIE—; otro continente: AD.OTRO_CONTINENTE), medido
--       (true: lo midió N.Viaje), espera, total (segundos + espera) } | nil (nadie con lugar)
--     Sin saber dónde estás: el primero (en el orden de refs) que tenga lugar.
--   AD.VendedoresDe(item) -> { npc, ... }   TODOS los que lo venden (catálogo y objetos de misión), sin repetir
--   AD.VendedorCercano(item, op) -> como AD.MasCercano, entre sus comerciantes de tu lado
--       (op.sinLimite = true: sin los de existencias contadas)
--   AD.FuentesTodas(item) -> { pnj, obj, vende, pesca, mision, elegir, dentro, fabrica, mundo } | nil
--       lo de AD.Fuentes (objetos de misión) junto con AD.FuentesDe (el catálogo, si se puede cargar:
--       nunca en combate), sin repetir; pct el mayor de los dos
--   AD.MejorFuente(item, desde, op) -> { tipo = "pnj" | "objeto" | "vende", id, pct, lugar = { map, x, y, c,
--       wx, wy }, yardas, segundos, espera, total } | nil
--     La que menos tarda: el camino a su lugar más cercano (como AD.MasCercano) más lo que tarda en caer
--     (100 / pct intentos de AD.POR_INTENTO s) o en comprarlo (AD.COMPRAR s). Comprar a un comerciante
--     cercano le gana a un botín o una caja; un botín al 100 % lejos ya no le gana a comprar al lado.
--     Sin saber dónde estás: comprarlo (el primer comerciante de tu lado con lugar) y si no, lo de más %.
--     desde = { c, wx, wy } (de fábrica, tú); op = { lado, viaje } como AD.MasCercano. La forma de antes
--     ({ tipo, id, pct }) sigue igual para quien solo mira eso (Comercio, Pesca, Rutas).
--     1.5.9: primero lo de tu nivel (AD.Alto) y fuera de la tierra del otro bando (AD.TierraAjena); de eso,
--     lo que menos tarda. Si no hay, lo de menos nivel, con alto = su nivel. op.nivel = false: sin la regla.
--     op.pesca = true: si solo hay de lo alto y tú lo puedes pescar, { tipo = "pesca", id = área | -banco, pct, lugar }.
--   AD.Alto(npc, nivel) -> nivel, élite | nil     una criatura más de AD.ARRIBA niveles arriba de ti, o de élite
--   AD.TierraAjena(uiMapID | área) -> "A" | "H" | nil   el otro bando, si esa zona es suya (AD.BandoZona)
---------------------------------------------------------------------------
AD.RODEO = 1.25           -- lo que se camina por cada yarda en recta (como N.Viaje)
AD.A_PIE = 7              -- yardas por segundo a pie
AD.OTRO_CONTINENTE = 1800 -- segundos: un barco o un vuelo; siempre detrás de lo de tu continente
AD.CANDIDATOS = 4         -- cuántos de los más cercanos en recta se miden por camino
AD.POR_INTENTO = 20       -- segundos por enemigo o por cofre (pelear o abrir y saquear; como la Enciclopedia)
AD.COMPRAR = 5            -- segundos en el comerciante
AD.POR_LANCE = 15         -- segundos por lance de caña (lanzar, esperar y sacar)
AD.ARRIBA = 2             -- niveles arriba de ti que siguen siendo «de tu nivel» (1.5.9)
AD.PACIENCIA = 3600       -- segundos: lo que tarda más que esto en caer no es una opción de tu nivel

local function miLugar()
	local C = N.Cliente
	if not (C and C.PosicionJugador) then return nil end
	local ok, c, x, y = pcall(C.PosicionJugador)
	if ok and c and type(x) == "number" and type(y) == "number" then return { c = c, wx = x, wy = y } end
	return nil
end
AD.MiLugar = miLugar
local function miLado()
	local f = rawget(_G, "UnitFactionGroup")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, "player")
	v = ok and N.Leer(v) or nil
	return v == "Alliance" and "A" or v == "Horde" and "H" or nil
end
local function ladoDe(ref)
	if ref <= 0 then return nil end
	local ok, i = pcall(AD.Info, ref)
	return ok and type(i) == "table" and i.lado or nil
end
-- 1.5.9: la regla de nivel, una sola para todo Alfa.
local ELITE = { [1] = true, [2] = true, [3] = true } -- élite, raro de élite y jefe
local ELITE_FACIL = 10 -- una de élite así de abajo de ti ya no es peligro
local function miNivel()
	local f = rawget(_G, "UnitLevel")
	local ok, v = pcall(f, "player")
	v = ok and N.LeerNumero(v) or nil
	return v and v > 0 and v or nil
end
function AD.Alto(npc, nivel)
	nivel = tonumber(nivel) or miNivel()
	npc = tonumber(npc)
	if not (nivel and npc and npc > 0) then return nil end
	local ok, i = pcall(AD.Info, npc)
	if not (ok and type(i) == "table" and (i.nivelMin or 0) > 0) then return nil end
	local elite = ELITE[i.rango or 0] or false
	if i.nivelMin > nivel + AD.ARRIBA or (elite and i.nivelMin > nivel - ELITE_FACIL) then return i.nivelMin, elite end
	return nil
end
function AD.TierraAjena(zona)
	local b = zona and AD.BandoZona and AD.BandoZona(zona)
	local yo = b and miLado()
	return yo and b ~= yo and b or nil
end
-- (afuera: lo de adentro de una mazmorra solo si no hay en otra parte)
local function puntoAfuera(p) return p.c == 0 or p.c == 1 or p.zona ~= nil end
local function puntoMio(p) return puntoAfuera(p) and not AD.TierraAjena(p.zona) end
-- 1.5.5 (NAV11): yardas en línea recta -> segundos, con la cuenta única de N.Viaje (V.Segundos:
-- × su rodeo, a tu paso de verdad); sin N.Viaje, × AD.RODEO / AD.A_PIE como antes.
-- (V.Segundos es lineal: los segundos por yarda se preguntan una vez por cuadro, no por cada PNJ)
local porYarda, porYardaEn
local function segundosRecta(yd)
	local ahora = (rawget(_G, "GetTime") and GetTime()) or 0
	if not (porYarda and porYardaEn == ahora) then
		local V = N.Viaje
		local s
		if type(V) == "table" and type(V.Segundos) == "function" then
			local ok, v = pcall(V.Segundos, 1000, { recta = true })
			s = ok and N.LeerNumero(v) or nil
		end
		porYarda, porYardaEn = (s and s > 0) and s / 1000 or AD.RODEO / AD.A_PIE, ahora
	end
	return yd * porYarda
end
AD.SegundosRecta = segundosRecta

-- El viaje de N.Viaje (de ti a un punto de un mapa) -> segundos | nil
local function estimar(map, x, y)
	local V = N.Viaje
	if not (map and type(V) == "table" and type(V.Estimar) == "function") or enCombate() then return nil end
	local ok, s = pcall(V.Estimar, nil, { map = map, x = x, y = y }, true)
	s = ok and N.LeerNumero(s) or nil
	return s and s >= 0 and s or nil
end

function AD.MasCercano(refs, op)
	op = type(op) == "table" and op or {}
	local desde = type(op.desde) == "table" and op.desde or nil
	local deMi = desde == nil
	if deMi then desde = miLugar() end
	local lado = op.lado
	if lado == nil then lado = miLado() end
	local lista, ya = {}, {}
	for _, ref in ipairs(type(refs) == "table" and refs or {}) do
		ref = tonumber(ref)
		if ref and ref ~= 0 and not ya[ref] then
			ya[ref] = true
			local l = lado and ladoDe(ref)
			if not (l and l ~= lado) then
				local mejor, dm
				for _, p in ipairs(AD.Mundo(ref)) do
					if op.punto and not op.punto(p, ref) then
						-- (1.5.9: ese lugar no, p. ej. tierra del otro bando)
					elseif desde and p.c == desde.c then
						local d = sqrt((p.wx - desde.wx) ^ 2 + (p.wy - desde.wy) ^ 2)
						if not dm or d < dm then mejor, dm = p, d end
					elseif not mejor then
						mejor = p
					end
				end
				if mejor then
					local e = op.espera and op.espera(ref) or 0
					local s = dm and segundosRecta(dm) or AD.OTRO_CONTINENTE
					lista[#lista + 1] = { ref = ref, c = mejor.c, wx = mejor.wx, wy = mejor.wy, zona = mejor.zona, yardas = dm,
						segundos = s, espera = e, total = s + e, i = #lista + 1 }
				end
			end
		end
	end
	if #lista == 0 then return nil, lista end
	if desde then
		sort(lista, function(a, b) if a.total ~= b.total then return a.total < b.total end return a.i < b.i end)
		-- Los más cercanos en recta, por camino (una muralla de por medio no es «al lado»).
		if deMi and op.viaje ~= false then
			local medidos = 0
			for i = 1, #lista do
				local e = lista[i]
				if medidos >= AD.CANDIDATOS then break end
				if e.yardas then
					medidos = medidos + 1
					local map, x, y = AD.EnMapa(e.c, e.wx, e.wy, nil, e.zona)
					e.map, e.x, e.y = map, x, y
					local s = map and estimar(map, x, y)
					if s then e.segundos, e.medido, e.total = s, true, s + e.espera end
				end
			end
			sort(lista, function(a, b) if a.total ~= b.total then return a.total < b.total end return a.i < b.i end)
		end
	end
	local m = lista[1]
	if not m.map then m.map, m.x, m.y = AD.EnMapa(m.c, m.wx, m.wy, nil, m.zona) end
	if not desde then m.segundos, m.total = nil, nil end
	return m, lista
end

-- Todos los comerciantes de un objeto: los de su línea en el catálogo (completos desde la 1.5.5),
-- los de los objetos de misión y lo aprendido. -> { npc, ... }
local function sumarSin(out, ya, l)
	for _, v in ipairs(type(l) == "table" and l or {}) do
		local n = tonumber(type(v) == "table" and v.id or v)
		if n and not ya[n] then ya[n] = true out[#out + 1] = n end
	end
end
local function catalogo(item)
	if not AD.ObjetosListos() and (enCombate() or not AD.CargarObjetos()) then return nil end
	local ok, f = pcall(AD.FuentesDe, item)
	return ok and type(f) == "table" and f or nil
end
function AD.VendedoresDe(item)
	item = tonumber(item)
	if not item then return {} end
	local out, ya = {}, {}
	local f = AD.Fuentes(item)
	sumarSin(out, ya, f and f.vende)
	local fc = catalogo(item)
	sumarSin(out, ya, fc and fc.vende)
	return out
end

local function sinLimite(npc, item)
	local ok, l = pcall(AD.Vende, npc)
	if not (ok and type(l) == "table") then return true end
	for _, v in ipairs(l) do if v.id == item then return (v.maximo or 0) == 0 end end
	return true
end
function AD.VendedorCercano(item, op)
	item = tonumber(item)
	if not item then return nil end
	local v = AD.VendedoresDe(item)
	if type(op) == "table" and op.sinLimite then
		local out = {}
		for _, npc in ipairs(v) do if sinLimite(npc, item) then out[#out + 1] = npc end end
		v = out
	end
	if #v == 0 then return nil end
	return AD.MasCercano(v, op)
end

-- Las dos listas de fuentes en una (pct: el mayor).
local function juntarPares(a, b, clave)
	local out, por = {}, {}
	for _, l in ipairs({ a or {}, b or {} }) do
		for _, p in ipairs(l) do
			local k = p[clave]
			if k then
				local e = por[k]
				if not e then
					e = {}
					for kk, vv in pairs(p) do e[kk] = vv end
					por[k] = e
					out[#out + 1] = e
				else
					if (p.pct or 0) > (e.pct or 0) then e.pct = p.pct end
					-- (1.5.5, H2: lo que solo trae el catálogo, como cuántos deja, también)
					for kk, vv in pairs(p) do if e[kk] == nil then e[kk] = vv end end
				end
			end
		end
	end
	sort(out, function(x, y) if (x.pct or 0) ~= (y.pct or 0) then return (x.pct or 0) > (y.pct or 0) end return x[clave] < y[clave] end)
	return out
end
function AD.FuentesTodas(item)
	item = tonumber(item)
	if not item then return nil end
	local f, fc = AD.Fuentes(item), catalogo(item)
	-- (1.5.5, H2: AD.VendedoresDe también trae lo que Alfa vio vender en Forever: Aprende.lua)
	local vende = AD.VendedoresDe(item) or {}
	if not f and not fc and #vende == 0 then return nil end
	f, fc = f or {}, fc or {}
	local ya = {}
	for _, v in ipairs(vende) do ya[v] = true end
	sumarSin(vende, ya, f.vende)
	sumarSin(vende, ya, fc.vende)
	local pnj = juntarPares(f.pnj, fc.pnj, "id")
	-- 1.7.0 (M9): el catálogo guarda las 15 criaturas de más % de cada objeto; con el botín cargado
	-- (Alfa_Datos_Botin, Quien.lua) van todas las que lo sueltan (hasta 100): la más cercana puede no
	-- estar entre las 15 de más %. Lo «de todo el mundo» sigue como antes. No carga nada aquí.
	local todas = not fc.mundo and type(AD.QuienSuelta) == "function" and AD.QuienSuelta(item) or nil
	if todas and #todas > 0 then pnj = juntarPares(pnj, todas, "id") end
	return { pnj = pnj, obj = juntarPares(f.obj, fc.obj, "id"), vende = vende, todas = todas and true or nil,
		pesca = fc.pesca or {}, mision = fc.mision or {}, elegir = fc.elegir or {}, dentro = fc.dentro or {},
		fabrica = fc.fabrica or {}, mundo = fc.mundo, fuente = f.fuente }
end

local function esperaDe(pct)
	pct = tonumber(pct) or 0
	if pct <= 0 then return AD.OTRO_CONTINENTE * 10 end
	if pct >= 100 then return AD.POR_INTENTO end
	return 100 / pct * AD.POR_INTENTO
end

-- 1.7.0 (M9): y si son pocos, lo que tardan en volver. Entre todas las que lo sueltan hay raros y
-- jefecillos de un solo lugar: con un 21 % de uno que tarda cinco minutos en volver no se junta nada
-- (la misma cuenta de Maneras.lua, porUno). El primero ya está ahí: cuentan los intentos siguientes.
local function esperaPnj(npc, pct)
	local e = esperaDe(pct)
	if (tonumber(pct) or 0) <= 0 or pct >= 100 then return e end
	local n = #AD.Mundo(npc)
	if n == 0 then return e end
	local i = AD.Info(npc)
	local vuelve = i and (tonumber(i.reaparece) or 0) > 0 and i.reaparece or 300
	return AD.POR_INTENTO + (100 / pct - 1) * math.max(AD.POR_INTENTO, vuelve / n)
end

function AD.MejorFuente(item, desde, op)
	item = tonumber(item)
	if not item then return nil end
	local f = AD.FuentesTodas(item)
	if not f then return nil end
	op = type(op) == "table" and op or {}
	local lado = op.lado
	if lado == nil then lado = miLado() end
	local yo = type(desde) == "table" and desde or miLugar()
	local nivel = op.nivel
	if nivel == nil then nivel = miNivel() end
	local function alto(npc) return nivel and AD.Alto(npc, nivel) or nil end
	-- Sin saber dónde estás: comprarlo es seguro (el primero de tu lado con lugar); si no, lo de más %.
	if not yo then
		for _, npc in ipairs(f.vende) do
			local l = ladoDe(npc)
			if not (lado and l and l ~= lado) and #AD.Mundo(npc) > 0 then return { tipo = "vende", id = npc, pct = 100 } end
		end
		local mejor
		for _, p in ipairs(f.pnj) do
			local a = alto(p.id)
			if not mejor or (a or 0) < (mejor.alto or 0) or ((a or 0) == (mejor.alto or 0) and (p.pct or 0) > mejor.pct) then
				mejor = { tipo = "pnj", id = p.id, pct = p.pct or 0, alto = a }
			end
		end
		for _, o in ipairs(f.obj) do
			if not mejor or mejor.alto or (o.pct or 0) > mejor.pct then mejor = { tipo = "objeto", id = o.id, pct = o.pct or 0 } end
		end
		if not mejor and f.vende[1] then mejor = { tipo = "vende", id = f.vende[1], pct = 100 } end
		return mejor
	end
	-- Cada fuente con su espera: los comerciantes del otro lado no te venden y a los PNJ de
	-- tu lado no se les puede matar. Primero los comerciantes: lo que tarda el mejor es el tope
	-- (un botín que solo en caer ya tarda más ni se mira: así no se leen los cientos de lugares
	-- de los cofres para algo que se compra al lado).
	local info, desdeOp = {}, type(desde) == "table" and desde or nil
	local function esperaDe_(ref) return info[ref].espera end
	local vende = {}
	for _, npc in ipairs(f.vende) do
		local l = ladoDe(npc)
		if not (lado and l and l ~= lado) then
			vende[#vende + 1] = npc
			info[npc] = { tipo = "vende", id = npc, pct = 100, espera = AD.COMPRAR }
		end
	end
	local m = #vende > 0 and AD.MasCercano(vende, { desde = desdeOp, viaje = op.viaje, lado = false, espera = esperaDe_ }) or nil
	local tope = m and m.total or math.huge
	-- 1.5.9: bien = de tu nivel y en un rato razonable; resto = lo alto, lo que casi no cae y lo que
	-- solo está en tierra del otro bando (si de lo tuyo no hay nada).
	local bien, resto = {}, {}
	for _, p in ipairs(f.pnj) do
		local l = ladoDe(p.id)
		local e = esperaDe(p.pct)
		if not info[p.id] and not (lado and l and l == lado) and (p.pct or 0) > 0 and e < tope then
			e = esperaPnj(p.id, p.pct)
			local a = alto(p.id)
			local t = (a or (nivel and e > AD.PACIENCIA)) and resto or bien
			t[#t + 1] = p.id
			info[p.id] = { tipo = "pnj", id = p.id, pct = p.pct, espera = e, alto = a }
		end
	end
	for _, o in ipairs(f.obj) do
		local e = esperaDe(o.pct)
		if (o.pct or 0) > 0 and not info[-o.id] and e < tope then
			local t = nivel and e > AD.PACIENCIA and resto or bien
			t[#t + 1] = -o.id
			info[-o.id] = { tipo = "objeto", id = o.id, pct = o.pct, espera = e }
		end
	end
	local function cerca(refs, punto)
		return #refs > 0 and AD.MasCercano(refs, { desde = desdeOp, viaje = op.viaje, lado = false, espera = esperaDe_, punto = punto }) or nil
	end
	local mc = cerca(bien, nivel and puntoMio or nil)
	-- Nada de tu nivel: si tú lo puedes pescar, eso; si no, lo que casi no cae o está del otro lado, y
	-- de lo alto, lo de menos nivel.
	if not (mc or m) and op.pesca and type(AD.DondePescar) == "function" then
		local ok, aguas = pcall(AD.DondePescar, item, { desde = desdeOp })
		for _, w in ipairs(ok and type(aguas) == "table" and aguas or {}) do
			local lg = w.puedes and w.lugar
			if lg and lg.map and lg.x and not AD.TierraAjena(lg.map) then
				return { tipo = "pesca", id = w.area or (w.banco and -w.banco), pct = w.pct, lugar = lg, yardas = w.yardas, segundos = w.segundos, total = w.segundos }
			end
		end
	end
	if not (mc or m) then
		for _, ref in ipairs(bien) do resto[#resto + 1] = ref end
		sort(resto, function(a, b)
			local x, y = info[a], info[b]
			local nx, ny = x.alto or 0, y.alto or 0
			if nx ~= ny then return nx < ny end
			if x.espera ~= y.espera then return x.espera < y.espera end
			return a < b
		end)
		-- (los del nivel más bajo que tengan lugar: casi no cae > alto un poco > muy alto)
		local i = 1
		while not mc and i <= #resto do
			local grupo, n = {}, info[resto[i]].alto or 0
			while i <= #resto and (info[resto[i]].alto or 0) <= n + 1 do
				grupo[#grupo + 1] = resto[i]
				i = i + 1
			end
			mc = cerca(grupo, nivel and puntoAfuera or nil)
			-- algo de tu nivel que casi nunca cae no le gana a una criatura que sí lo suelta
			if mc and n == 0 and info[mc.ref].espera > AD.PACIENCIA * 4 and i <= #resto then mc = nil end
		end
		if not mc then mc = cerca(resto) end
	end
	if mc and (not m or (mc.total or math.huge) < (m.total or math.huge)) then m = mc end
	if not m then return nil end
	local x = info[m.ref]
	return { tipo = x.tipo, id = x.id, pct = x.pct, lugar = { map = m.map, x = m.x, y = m.y, c = m.c, wx = m.wx, wy = m.wy },
		yardas = m.yardas, segundos = m.segundos, espera = m.espera, total = m.total, medido = m.medido, alto = x.alto }
end

---------------------------------------------------------------------------
-- 1.5.0: las mazmorras (tools/datos.py, tipo "mazmorras": map_template,
-- instance_template, areatrigger_teleport/template, instance_dungeon_encounters e
-- instance_encounters de las bases; solo números).
--   AD.Mazmorra(mapa) -> { id, tipo = "dungeon" | "raid", min, max, jugadores,
--       entradas = { { c, wx, wy, z, nivel, map, x, y }, ... }   (map/x/y: en el mapa
--         de su zona, lo pasa el juego; nivel: el que pide para entrar),
--       jefes = { { orden, encuentro, npc }, ... }   (npc nil: nadie lo cierra solo),
--       misiones = { qid, ... }, areas = { área, ... } } | nil
--     Lo aprendido en Forever suma jefes que las bases no traen.
--   AD.Mazmorras() -> { mapa, ... }                (en orden)
--   AD.MazmorraDeEncuentro(encuentro) -> mapa | nil, orden
--   AD.MazmorraDeArea(area) -> mapa | nil
--   AD.EntradaMazmorra(mapa) -> { map, x, y, nivel } | nil   (la primera que cae en un mapa)
---------------------------------------------------------------------------
local derivados = {} -- índices armados una vez por paquete (se olvidan con AD.Olvidar)
function AD.OlvidarDerivados() derivados = {} end
function AD.Derivado(nombre, valor) -- (para lo de más arriba; valor = lo guarda)
	if valor ~= nil then derivados[nombre] = valor end
	return derivados[nombre]
end

function AD.Mazmorra(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "z:" .. id
	if cache[clave] then return cache[clave] end
	local s = linea("mazmorras", id)
	local r
	if s then
		local c = campos(s)
		local t = num(c[1])
		r = { id = id, tipo = t == 2 and "raid" or "dungeon", min = num(c[2]), max = num(c[3]), jugadores = num(c[4]),
			entradas = {}, jefes = {}, misiones = numeros(c[7]), areas = numeros(c[8]) }
		for g in gmatch(c[5] or "", "[^|]+") do
			local l = numeros(g)
			if #l >= 3 then
				local e = { c = l[1], wx = l[2], wy = l[3], z = l[4], nivel = l[5] }
				e.map, e.x, e.y = AD.EnMapa(e.c, e.wx, e.wy)
				r.entradas[#r.entradas + 1] = e
			end
		end
		for o, enc, npc in gmatch(c[6] or "", "(%d+):(%d+):(%d+)") do
			npc = tonumber(npc)
			r.jefes[#r.jefes + 1] = { orden = tonumber(o), encuentro = tonumber(enc), npc = npc and npc > 0 and npc or nil }
		end
		table.sort(r.jefes, function(a, b) return a.orden < b.orden end)
	end
	-- (lo aprendido: jefes que la base no trae, por su PNJ)
	local aprendido = type(AD.DeLoAprendido) == "function" and AD.DeLoAprendido("mazmorra", id, "jefes")
	if type(aprendido) == "table" and #aprendido > 0 then
		r = r or { id = id, tipo = "dungeon", entradas = {}, jefes = {}, misiones = {}, areas = {}, fuente = "aprendido" }
		local ya = {}
		for _, j in ipairs(r.jefes) do if j.npc then ya[j.npc] = true end end
		for _, npc in ipairs(aprendido) do
			npc = tonumber(npc)
			if npc and not ya[npc] then
				ya[npc] = true
				r.jefes[#r.jefes + 1] = { orden = #r.jefes, npc = npc, aprendido = true }
			end
		end
	end
	-- (si el juego aún no pasa puntos a mapas, no se guarda: la próxima vez se pregunta)
	local completa = true
	for _, e in ipairs(r and r.entradas or {}) do if not e.map then completa = false end end
	if r and completa then cache[clave] = r end
	return r
end

function AD.Mazmorras()
	if not AD.Cargar() then return {} end
	return copia(idsDe("mazmorras"))
end

local function indiceMazmorras()
	if derivados.mazmorras then return derivados.mazmorras end
	local t = { enc = {}, orden = {}, area = {} }
	local ordenes = {} -- 1.5.7: mapa -> { [n] = orden } (para los números del juego)
	for _, m in ipairs(AD.Mazmorras()) do
		local s = linea("mazmorras", m)
		local c = s and campos(s)
		if c then
			local os_, n = {}, 0
			for o, enc in gmatch(c[6] or "", "(%d+):(%d+):%d+") do
				t.enc[tonumber(enc)], t.orden[tonumber(enc)] = m, tonumber(o)
				n = n + 1
				os_[n] = tonumber(o)
			end
			ordenes[m] = os_
			for _, a in ipairs(numeros(c[8])) do t.area[a] = m end
		end
	end
	-- 1.5.7 (H4): los números de encuentro del juego (los que no son los de las bases)
	for _, id in ipairs(idsDe("encuentros_juego")) do
		if not t.enc[id] then
			local s = linea("encuentros_juego", id)
			local m, n = s and tonumber(s:match("^(%d+)")), s and tonumber(s:match("^%d+;(%d+)"))
			-- (en las de Forever, sin línea de las bases: su lugar en el orden del juego, desde 0)
			if m then t.enc[id], t.orden[id] = m, n and n > 0 and (ordenes[m] and ordenes[m][n] or (not ordenes[m] and n - 1)) or nil end
		end
	end
	if AD.Listo() then derivados.mazmorras = t end
	return t
end
function AD.MazmorraDeEncuentro(enc)
	enc = tonumber(enc)
	if not enc then return nil end
	local t = indiceMazmorras()
	return t.enc[enc], t.orden[enc]
end
function AD.MazmorraDeArea(area) return indiceMazmorras().area[tonumber(area) or 0] end

function AD.EntradaMazmorra(mapa)
	local m = AD.Mazmorra(mapa)
	for _, e in ipairs(m and m.entradas or {}) do
		if e.map and e.x and e.y then return { map = e.map, x = e.x, y = e.y, nivel = e.nivel } end
	end
	return nil
end

---------------------------------------------------------------------------
-- 1.5.7 (equipo 1, «mazmorras a fondo»). Contrato completo: docs/notas-1.5.7/datos.md.
-- Todo se pide por mapa de la instancia o por la clave de Alfa_Mazmorras/Datos.lua.
-- Lo que devuelven estas funciones es para leer: no lo cambien (se guarda y se comparte).
---------------------------------------------------------------------------
-- Las claves de Alfa_Mazmorras/Datos.lua (CLAVES): las mismas, para no cargar ese addon.
local CLAVE_MAZMORRA = {
	[389] = "ragefire-chasm", [43] = "wailing-caverns", [36] = "deadmines", [33] = "shadowfang-keep",
	[48] = "blackfathom-deeps", [34] = "stormwind-stockade", [90] = "gnomeregan", [47] = "razorfen-kraul",
	[189] = "scarlet-monastery", [129] = "razorfen-downs", [70] = "uldaman", [209] = "zulfarrak",
	[349] = "maraudon", [109] = "sunken-temple", [230] = "blackrock-depths", [229] = "blackrock-spire",
	[429] = "dire-maul", [289] = "scholomance", [329] = "stratholme", [409] = "molten-core",
	[249] = "onyxias-lair", [469] = "blackwing-lair", [309] = "zulgurub", [509] = "ruins-of-ahnqiraj",
	[531] = "ahnqiraj-temple", [533] = "naxxramas",
	[2959] = "city-of-dalaran", [2998] = "excavation-site-wetlands", [2999] = "ruins-of-lordaeron", [3065] = "the-hall-of-thanes",
	[2981] = "mount-hyjal", [3052] = "barrow-deeps", -- 1.7.9: las bandas de Forever
}
local MAPA_DE_CLAVE = {}
for m, k in pairs(CLAVE_MAZMORRA) do MAPA_DE_CLAVE[k] = m end
AD.CLAVES_MAZMORRA = CLAVE_MAZMORRA
function AD.ClaveMazmorra(mapa) return CLAVE_MAZMORRA[tonumber(mapa) or 0] end
function AD.MapaMazmorra(key) return type(key) == "string" and MAPA_DE_CLAVE[key] or nil end
local function mapaDe(m)
	if type(m) == "string" then return MAPA_DE_CLAVE[m] or tonumber(m) end
	return tonumber(m)
end

-- H4/H6: los números de encuentro del juego (tipo "encuentros_juego": id -> mapa;n;PNJ;encuentro de
-- las bases;cómo;dificultad;solo del juego). n = el jefe en la lista de AD.JefesMazmorra (0: no se sabe).
local COMO = { "id", "par", "orden", "juego", "solo" }
local function encuentroJuego(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "ej:" .. id
	if cache[clave] then return cache[clave] end
	local s = linea("encuentros_juego", id)
	if not s then return nil end
	local c = campos(s)
	local r = { id = id, mapa = num(c[1]), n = num(c[2]), npc = num(c[3]), encuentro = num(c[4]),
		como = COMO[num(c[5]) or 0], dificultad = num(c[6]), soloJuego = c[7] == "1" or nil }
	if r.n == 0 then r.n = nil end
	if r.npc == 0 then r.npc = nil end
	if r.encuentro == 0 then r.encuentro = nil end
	r.key = CLAVE_MAZMORRA[r.mapa or 0]
	cache[clave] = r
	return r
end

-- mapa -> { porN = { [n] = { e, ... } } } (armado una vez por paquete)
local function juegoPorMapa()
	if derivados.juegoMapa then return derivados.juegoMapa end
	local t = {}
	for _, id in ipairs(idsDe("encuentros_juego")) do
		local e = encuentroJuego(id)
		if e and e.mapa and e.n then
			local m = t[e.mapa]
			if not m then m = { porN = {} } t[e.mapa] = m end
			if e.como == "juego" then m.forever = true end
			local l = m.porN[e.n]
			if not l then l = {} m.porN[e.n] = l end
			l[#l + 1] = e
		end
	end
	for _, m in pairs(t) do
		for _, l in pairs(m.porN) do
			sort(l, function(a, b)
				local na, nb = (a.dificultad or 9) <= 1, (b.dificultad or 9) <= 1
				if na ~= nb then return na end
				return a.id < b.id
			end)
		end
	end
	if AD.Listo() then derivados.juegoMapa = t end
	return t
end

local function conJuego(r, l)
	local juego, principal, como = {}, nil, nil
	for _, e in ipairs(l or {}) do
		juego[#juego + 1] = e.id
		if not principal and (e.dificultad or 9) <= 1 then principal = e.id end
		como = como or e.como
	end
	r.juego, r.principal, r.como = juego, principal, r.como or como
	return r
end

-- -> jefes, total | nil (ver el contrato). Las bases primero (n = 1..), luego lo que solo trae el
-- juego (soloJuego, no cuenta) y al final lo aprendido en Forever que las bases no traen.
-- Las 4 de Forever: la lista y el orden del juego (encuentros_juego); el PNJ, de lo aprendido (su
-- línea de «mazmorras», que sigue como en la 1.5.6: AD.Mazmorra no las mezcla).
local function jefesForever(z, g)
	local jefes, npcDe, usados, total = {}, {}, {}, 0
	for _, j in ipairs(z and z.jefes or {}) do
		if j.encuentro and j.npc then npcDe[j.encuentro] = j.npc end
	end
	local ns = {}
	for n in pairs(g.porN) do ns[#ns + 1] = n end
	sort(ns)
	for _, n in ipairs(ns) do
		local l = g.porN[n]
		local enc = l[1] and l[1].id
		local k = #jefes + 1
		jefes[k] = conJuego({ n = k, orden = k - 1, encuentro = enc, npc = npcDe[enc] or (l[1] and l[1].npc) }, l)
		if enc then usados[enc] = true end
		total = total + 1
	end
	for _, j in ipairs(z and z.jefes or {}) do
		if not (j.encuentro and usados[j.encuentro]) then
			local k = #jefes + 1
			jefes[k] = { n = k, orden = k - 1, npc = j.npc, encuentro = j.encuentro, juego = {}, aprendido = true }
			total = total + 1
		end
	end
	return jefes, total
end

function AD.JefesMazmorra(m)
	local mapa = mapaDe(m)
	if not mapa or not AD.Cargar() then return nil end
	local clave = "jm:" .. mapa
	local ya = cache[clave]
	if ya then return ya.jefes, ya.total end
	local z = AD.Mazmorra(mapa)
	local g = juegoPorMapa()[mapa] or { porN = {} }
	if g.forever then
		local jefes, total = jefesForever(z, g)
		cache[clave] = { jefes = jefes, total = total }
		return jefes, total
	end
	if not z then return nil end
	local jefes, aprendidos, total = {}, {}, 0
	for _, j in ipairs(z.jefes) do
		if j.aprendido then
			aprendidos[#aprendidos + 1] = j
		else
			local n = #jefes + 1
			jefes[n] = conJuego({ n = n, orden = j.orden, npc = j.npc, encuentro = j.encuentro }, g.porN[n])
			total = total + 1
		end
	end
	local base, solo = #jefes, {}
	for n in pairs(g.porN) do if n > base then solo[#solo + 1] = n end end
	sort(solo)
	for _, n in ipairs(solo) do
		local l = g.porN[n]
		local k = #jefes + 1
		jefes[k] = conJuego({ n = k, orden = k - 1, encuentro = l[1] and l[1].id, soloJuego = true, como = "solo" }, l)
	end
	for _, j in ipairs(aprendidos) do
		local k = #jefes + 1
		jefes[k] = { n = k, orden = k - 1, npc = j.npc, juego = {}, aprendido = true }
		total = total + 1
	end
	cache[clave] = { jefes = jefes, total = total }
	return jefes, total
end

-- -> { id, mapa, key, n, npc, encuentro, como, dificultad, soloJuego } | nil (cualquier número de encuentro)
function AD.EncuentroJuego(id)
	local r = encuentroJuego(id)
	if r then return r end
	id = tonumber(id)
	if not id then return nil end
	local mapa = AD.MazmorraDeEncuentro(id)
	if not mapa then return nil end
	for _, j in ipairs(AD.JefesMazmorra(mapa) or {}) do
		if j.encuentro == id then
			return { id = id, mapa = mapa, key = CLAVE_MAZMORRA[mapa], n = j.n, npc = j.npc, encuentro = id }
		end
	end
	return nil
end

-- H2: el plano esquemático (tipo "planos"). Coordenadas: yardas del mundo del mapa de la instancia
-- (wx al norte, wy al oeste, z la altura), las mismas de UnitPosition dentro de ella.
function AD.PuntoEnPlano(caja, wx, wy)
	if type(caja) ~= "table" or not (wx and wy) or not caja.ancho or caja.ancho <= 0 or caja.alto <= 0 then return nil end
	return (caja.oeste - wy) / caja.ancho, (caja.norte - wx) / caja.alto
end

function AD.NivelEnPlano(ala, z)
	local ns = type(ala) == "table" and ala.niveles
	if not ns or #ns == 0 or type(z) ~= "number" then return 1 end
	local mejor, dist = 1, math.huge
	for i, n in ipairs(ns) do
		local d = z < n.zmin and n.zmin - z or z > n.zmax and z - n.zmax or 0
		if d < dist then mejor, dist = i, d end
	end
	return mejor
end

function AD.AlaDe(plano, wx, wy, z)
	if type(plano) ~= "table" or not (wx and wy) then return nil end
	local mejor, falta = nil, math.huge
	for i, a in ipairs(plano.alas or {}) do
		local px, py = AD.PuntoEnPlano(a.caja, wx, wy)
		if px then
			-- (fuera de la caja: cuánto falta para entrar, en «cajas»; adentro, la altura decide)
			local f = math.max(0, -px, px - 1) + math.max(0, -py, py - 1)
			if f == 0 and type(z) == "number" and a.niveles and #a.niveles > 0 then
				local n = a.niveles[AD.NivelEnPlano(a, z)]
				f = (z < n.zmin and n.zmin - z or z > n.zmax and z - n.zmax or 0) / 1000
			end
			if f < falta then mejor, falta = i, f end
		end
	end
	return mejor
end

function AD.PlanoMazmorra(m)
	local mapa = mapaDe(m)
	if not mapa or not AD.Cargar() then return nil end
	local clave = "pl:" .. mapa
	if cache[clave] then return cache[clave] end
	local s = linea("planos", mapa)
	if not s then return nil end
	local c = campos(s)
	local jefes, total = AD.JefesMazmorra(mapa)
	local plano = { mapa = mapa, key = CLAVE_MAZMORRA[mapa], total = total or 0, conLugar = 0, alas = {}, jefes = {},
		entradas = {} }
	for g in gmatch(c[1] or "", "[^|]+") do
		local no, su, oe, es, resto = match(g, "^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),?(.*)$")
		if no then
			local caja = { norte = tonumber(no), sur = tonumber(su), oeste = tonumber(oe), este = tonumber(es) }
			caja.ancho, caja.alto = caja.oeste - caja.este, caja.norte - caja.sur
			local niveles = {}
			for z, z0, z1 in gmatch(resto or "", "(%-?%d+):(%-?%d+):(%-?%d+)") do
				niveles[#niveles + 1] = { z = tonumber(z), zmin = tonumber(z0), zmax = tonumber(z1) }
			end
			plano.alas[#plano.alas + 1] = { n = #plano.alas + 1, caja = caja, niveles = niveles, jefes = {} }
		end
	end
	for i, j in ipairs(jefes or {}) do
		local r = {}
		for k, v in pairs(j) do r[k] = v end
		plano.jefes[i] = r
	end
	for g in gmatch(c[2] or "", "[^|]+") do
		local l = numeros(g)
		local r, a = plano.jefes[l[1] or 0], l[2]
		local ala = a and plano.alas[a]
		if r and ala and #l >= 5 then
			r.ala, r.wx, r.wy, r.z = a, l[3], l[4], l[5]
			r.px, r.py = AD.PuntoEnPlano(ala.caja, r.wx, r.wy)
			r.nivel = AD.NivelEnPlano(ala, r.z)
			ala.jefes[#ala.jefes + 1] = r.n
			plano.conLugar = plano.conLugar + 1
		end
	end
	for g in gmatch(c[3] or "", "[^|]+") do
		local l = numeros(g)
		local ala = l[1] and plano.alas[l[1]]
		if ala and #l >= 4 then
			local e = { ala = l[1], wx = l[2], wy = l[3], z = l[4] }
			e.px, e.py = AD.PuntoEnPlano(ala.caja, e.wx, e.wy)
			e.nivel = AD.NivelEnPlano(ala, e.z)
			plano.entradas[#plano.entradas + 1] = e
			if not ala.entrada then
				ala.entrada = { wx = e.wx, wy = e.wy, z = e.z, px = e.px, py = e.py, nivel = e.nivel }
			end
		end
	end
	if #plano.alas == 0 then return nil end
	cache[clave] = plano
	return plano
end

---------------------------------------------------------------------------
-- 1.5.7: el contenido nuevo (Contenido.lua). Solo PNJ con lugar; los nombres, del juego.
---------------------------------------------------------------------------
-- C1: bestias domables y lo que se aprende domándolas.
function AD.Bestia(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "be:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("bestias", npc)
	if not s then return nil end
	local c = campos(s)
	local r = { npc = npc, familia = num(c[1]), habilidades = numeros(c[2]) }
	cache[clave] = r
	return r
end

local function indiceBestias()
	if derivados.bestias then return derivados.bestias end
	local t = { ensena = {}, familia = {}, todas = {}, porNivel = {} }
	for _, npc in ipairs(idsDe("bestias")) do
		local s = linea("bestias", npc)
		local fam, habs
		if s then fam, habs = match(s, "^(%d*);?(.*)$") end
		if fam then
			t.todas[#t.todas + 1] = npc
			fam = tonumber(fam)
			if fam then
				local l = t.familia[fam]
				if not l then l = {} t.familia[fam] = l end
				l[#l + 1] = npc
			end
			for h in gmatch(habs or "", "%d+") do
				h = tonumber(h)
				local l = t.ensena[h]
				if not l then l = {} t.ensena[h] = l end
				l[#l + 1] = npc
			end
		end
	end
	if AD.Listo() then derivados.bestias = t end
	return t
end

function AD.BestiasQueEnsenan(hechizo)
	hechizo = tonumber(hechizo)
	if not hechizo or not AD.Cargar() then return {} end
	local t = indiceBestias()
	local hecho = t.porNivel[hechizo]
	if not hecho then
		hecho = copia(t.ensena[hechizo])
		local nivel = {}
		for _, npc in ipairs(hecho) do
			local i = AD.Info(npc)
			nivel[npc] = i and i.nivelMin or 0
		end
		sort(hecho, function(a, b)
			if nivel[a] ~= nivel[b] then return nivel[a] < nivel[b] end
			return a < b
		end)
		t.porNivel[hechizo] = hecho
	end
	return copia(hecho)
end

function AD.HabilidadMascota(hechizo)
	hechizo = tonumber(hechizo)
	if not hechizo then return nil end
	local s = linea("habilidades_mascota", hechizo)
	if not s then return nil end
	local g, r = match(s, "^(%d+);(%d+)")
	if not g then return nil end
	return { hechizo = hechizo, grupo = tonumber(g), rango = tonumber(r) }
end

function AD.HabilidadesMascota()
	if not AD.Cargar() then return {} end
	if not derivados.habilidades then
		local l, info = copia(idsDe("habilidades_mascota")), {}
		for _, h in ipairs(l) do info[h] = AD.HabilidadMascota(h) or { grupo = h, rango = 1 } end
		sort(l, function(a, b)
			if info[a].grupo ~= info[b].grupo then return info[a].grupo < info[b].grupo end
			if info[a].rango ~= info[b].rango then return info[a].rango < info[b].rango end
			return a < b
		end)
		if not AD.Listo() then return l end
		derivados.habilidades = l
	end
	return copia(derivados.habilidades)
end

function AD.Domables(familia)
	if not AD.Cargar() then return {} end
	local t = indiceBestias()
	if familia == nil then return copia(t.todas) end
	return copia(t.familia[tonumber(familia) or 0])
end

-- C2: los maestros de armas.
local function indiceArmas()
	if derivados.armas then return derivados.armas end
	local t = { maestros = {}, linea = {}, hechizo = {} }
	for _, npc in ipairs(idsDe("armas")) do
		local s = linea("armas", npc)
		local armas = {}
		for g in gmatch(s or "", "[^|]+") do
			local l = numeros(g)
			if #l >= 6 then
				local a = { linea = l[1], hechizo = l[2], ensena = l[3], costo = l[4], nivel = l[5], clases = l[6] ~= 0 and l[6] or nil }
				armas[#armas + 1] = a
				local q = { npc = npc, costo = a.costo, nivel = a.nivel, ensena = a.ensena, hechizo = a.hechizo, linea = a.linea }
				for _, k in ipairs({ { t.linea, a.linea }, { t.hechizo, a.hechizo } }) do
					local x = k[1][k[2]]
					if not x then x = {} k[1][k[2]] = x end
					x[#x + 1] = q
				end
			end
		end
		if #armas > 0 then t.maestros[#t.maestros + 1] = { npc = npc, armas = armas } end
	end
	if AD.Listo() then derivados.armas = t end
	return t
end
function AD.MaestrosDeArmas()
	if not AD.Cargar() then return {} end
	return copia(indiceArmas().maestros)
end
function AD.QuienEnsenaArma(x)
	x = tonumber(x)
	if not x or not AD.Cargar() then return {} end
	local t = indiceArmas()
	return copia(t.linea[x] or t.hechizo[x])
end

-- C3: las bolsas comunes.
function AD.Bolsa(item)
	item = tonumber(item)
	if not item then return nil end
	local clave = "bo:" .. item
	if cache[clave] then return cache[clave] end
	local s = linea("bolsas", item)
	if not s then return nil end
	local c = campos(s)
	local r = { id = item, casillas = num(c[1]) or 0, calidad = num(c[2]) or 1, nivel = num(c[3]) or 0,
		vende = numeros(c[4]), recetas = numeros(c[5]), misiones = numeros(c[6]), elegir = numeros(c[7]) }
	cache[clave] = r
	return r
end
function AD.Bolsas()
	if not AD.Cargar() then return {} end
	if not derivados.bolsas then
		local l, cas = copia(idsDe("bolsas")), {}
		for _, i in ipairs(l) do
			local s = linea("bolsas", i)
			cas[i] = tonumber(s and s:match("^(%d+)")) or 0
		end
		sort(l, function(a, b)
			if cas[a] ~= cas[b] then return cas[a] < cas[b] end
			return a < b
		end)
		if not AD.Listo() then return l end
		derivados.bolsas = l
	end
	return copia(derivados.bolsas)
end

-- C4: las especializaciones de oficio.
function AD.Especializacion(hechizo)
	hechizo = tonumber(hechizo)
	if not hechizo then return nil end
	local clave = "es:" .. hechizo
	if cache[clave] then return cache[clave] end
	local s = linea("especialidades", hechizo)
	if not s then return nil end
	local c = campos(s)
	local r = { hechizo = hechizo, oficio = num(c[1]), rango = num(c[2]) or 0, misiones = numeros(c[3]),
		recetas = numeros(c[4]), objetos = numeros(c[5]) }
	cache[clave] = r
	return r
end
function AD.Especializaciones(oficio)
	if not AD.Cargar() then return {} end
	oficio = tonumber(oficio)
	local out = {}
	for _, h in ipairs(idsDe("especialidades")) do
		local e = not oficio or AD.Especializacion(h)
		if e == true or (e and e.oficio == oficio) then out[#out + 1] = h end
	end
	return out
end

-- C5: la reputación que da matar a cada PNJ.
local BANDO = { "A", "H" }
function AD.RepDe(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local clave = "rp:" .. npc
	if cache[clave] then return cache[clave] end
	local s = linea("rep_muerte", npc)
	if not s then return nil end
	local r = {}
	for g in gmatch(s, "[^|]+") do
		local l = numeros(g)
		if #l >= 3 then r[#r + 1] = { faccion = l[1], valor = l[2], tope = l[3], bando = BANDO[l[4] or 0] } end
	end
	if #r == 0 then return nil end
	cache[clave] = r
	return r
end
function AD.RepPorMuerte(faccion)
	faccion = tonumber(faccion)
	if not faccion or not AD.Cargar() then return {} end
	local t = derivados.rep
	if not t then
		t = {}
		for _, npc in ipairs(idsDe("rep_muerte")) do
			for _, x in ipairs(AD.RepDe(npc) or {}) do
				local l = t[x.faccion]
				if not l then l = {} t[x.faccion] = l end
				l[#l + 1] = { npc = npc, valor = x.valor, tope = x.tope, bando = x.bando }
			end
		end
		for _, l in pairs(t) do sort(l, function(a, b) if a.valor ~= b.valor then return a.valor > b.valor end return a.npc < b.npc end) end
		if AD.Listo() then derivados.rep = t end
	end
	return copia(t[faccion])
end

-- C8: lo que solo sale en una fiesta (número de fiesta del calendario del juego).
local function indiceFiestas()
	if derivados.fiestas then return derivados.fiestas end
	local t = {}
	local function poner(f, campo, id)
		local x = t[f]
		if not x then x = { misiones = {}, pnj = {}, obj = {} } t[f] = x end
		x[campo][#x[campo] + 1] = id
	end
	for _, q in ipairs(idsDe("mision_fiesta")) do
		for _, f in ipairs(AD.FiestaDeMision(q) or {}) do poner(f, "misiones", q) end
	end
	for _, par in ipairs({ { "pnj_fiesta", "pnj" }, { "obj_fiesta", "obj" } }) do
		for _, id in ipairs(idsDe(par[1])) do
			for f in gmatch(linea(par[1], id) or "", "%d+") do poner(tonumber(f), par[2], id) end
		end
	end
	if AD.Listo() then derivados.fiestas = t end
	return t
end
function AD.FiestaDeMision(qid)
	local s = linea("mision_fiesta", qid)
	if not s then return nil end
	local l = numeros(s)
	return #l > 0 and l or nil
end
function AD.MisionesDeFiesta(fiesta)
	if not AD.Cargar() then return {} end
	local x = indiceFiestas()[tonumber(fiesta) or 0]
	return copia(x and x.misiones)
end
function AD.DeFiesta(fiesta)
	if not AD.Cargar() then return { misiones = {}, pnj = {}, obj = {} } end
	local x = indiceFiestas()[tonumber(fiesta) or 0]
	return { misiones = copia(x and x.misiones), pnj = copia(x and x.pnj), obj = copia(x and x.obj) }
end

---------------------------------------------------------------------------
-- 1.5.0 (R31): lo que se pesca en cada zona o área (fishing_loot_template) y el
-- nivel de Pesca que pide (skill_fishing_base_level).
--   AD.Pesca(area) -> { area, nivel, objetos = { { id, pct }, ... } } | nil
-- 1.5.0 (C21): los PNJ y objetos del mundo que salen «uno de estos» (pool_*).
--   AD.Pool(ref) -> { id, tope, miembros = { ref, ... } } | nil   (ref: PNJ > 0, objeto del mundo < 0)
-- 1.5.0: qué es cada objeto del mundo.
--   AD.ObjetoMundoInfo(id) -> { id, tipo, clase = "cofre" | "hierba" | "mineral" | "pesca" | "mision" | "buzon" } | nil
---------------------------------------------------------------------------
-- 1.5.5 (PL3): también
--   zona   el área de la zona que contiene a esta (la misma si ya es una zona; campo 3 del
--          paquete). Con un paquete de antes, la misma área.
--   nivel  la Pesca del área o, si no trae, la de su zona (así lo decide el servidor; el
--          paquete de la 1.5.5 ya la trae resuelta)
--   pide   la Pesca con la que ya sale algo (el nivel; 1 como poco)
--   seguro la Pesca con la que nunca se escapa (nivel + 95, la regla clásica de las bases)
AD.PESCA_SEGURO = 95
function AD.Pesca(area)
	area = tonumber(area)
	if not area then return nil end
	local clave = "p:" .. area
	if cache[clave] then return cache[clave] end
	local s = linea("pesca", area)
	if not s then return nil end
	local c = campos(s)
	local zona = num(c[3])
	local r = { area = area, nivel = num(c[1]) or 0, objetos = pares(c[2], "id", "pct"), zona = zona and zona > 0 and zona or area }
	-- (un paquete de antes: el nivel 0 de un área es el de su zona, si se sabe)
	if r.nivel == 0 and r.zona ~= area then
		local z = linea("pesca", r.zona)
		if z then r.nivel = num(campos(z)[1]) or 0 end
	end
	r.pide = r.nivel > 1 and r.nivel or 1
	r.seguro = r.nivel + AD.PESCA_SEGURO > 1 and r.nivel + AD.PESCA_SEGURO or 1
	cache[clave] = r
	return r
end

local function indicePools()
	if derivados.pools then return derivados.pools end
	local t = {}
	if not AD.Cargar() then return t end
	for _, b in ipairs(crudo.pools or {}) do
		for id, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
			local tope, refs = match(resto, "^(%d*);(.*)$")
			local p = { id = tonumber(id), tope = tonumber(tope) or 1, miembros = numeros(refs) }
			for _, ref in ipairs(p.miembros) do if not t[ref] then t[ref] = p end end
		end
	end
	derivados.pools = t
	return t
end
function AD.Pool(ref)
	ref = tonumber(ref)
	if not ref or ref == 0 then return nil end
	return indicePools()[ref]
end

local CLASE_OBJETO_MUNDO = { "cofre", "hierba", "mineral", "pesca", "mision", "buzon" }
function AD.ObjetoMundoInfo(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "u:" .. id
	if cache[clave] then return cache[clave] end
	local s = linea("obj_info", id)
	if not s then return nil end
	local c = campos(s)
	local r = { id = id, tipo = num(c[1]) or 0, clase = CLASE_OBJETO_MUNDO[num(c[2]) or 0] }
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.5.5 (PL3): dónde se pesca algo, con la Pesca que pide (para las guías de oficio,
-- «Un plan para conseguir…» y Cocina).
--   AD.MapaDeArea(area) -> uiMapID | nil   el mapa de la zona de un área: el juego le da nombre al
--       área de su zona (C_Map.GetAreaInfo) y a cada mapa de zona (C_Map.GetMapChildrenInfo); se
--       comparan en tu idioma, sin textos en el paquete. Una vez por sesión.
--   AD.AguaDe(mapa) -> { { c, wx, wy }, ... }   donde salen bancos de peces en ese mapa (agua donde se
--       puede pescar: los objetos del mundo de clase «pesca» de los datos de Alfa)
--   AD.DondePescar(item, op) -> { { area, zona, pct, nivel, pide, seguro, map, puedes, aqui, lugar, yardas,
--       banco }, ... }
--     De su lista de pesca (AD.FuentesDe: carga el catálogo si hace falta, nunca en combate) y de los
--     bancos de peces que lo dan (banco = id del objeto del mundo; su lugar es el suyo).
--     lugar = { map, x, y, c, wx, wy }: el banco de peces de esa zona más cercano a ti (o nil);
--     puedes = tu Pesca llega a la que pide (op.pesca = tu habilidad; de fábrica, la del juego; sin Pesca,
--     false); aqui = es el mapa donde estás; segundos = llegar más los lances hasta que pique (100 / %
--     lances de AD.POR_LANCE s). En orden: las que puedes y, de ellas, las que menos tardan.
---------------------------------------------------------------------------
local mapasPorNombre
local function plegarNombre(s) return (s:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
local function indiceMapas()
	if mapasPorNombre then return mapasPorNombre end
	local C = rawget(_G, "C_Map")
	local t = {}
	if not (C and type(C.GetMapChildrenInfo) == "function") then return t end
	local function poner(i)
		if type(i) == "table" and N.Texto(i.name) and tonumber(i.mapID) then
			local k = plegarNombre(i.name)
			if t[k] == nil then t[k] = i.mapID end
		end
	end
	local conts, ya = {}, {}
	local ok, l = pcall(C.GetMapChildrenInfo, 947, 2)
	for _, i in ipairs(ok and type(l) == "table" and l or {}) do
		if tonumber(i.mapID) and not ya[i.mapID] then ya[i.mapID] = true conts[#conts + 1] = i.mapID end
	end
	for _, c in ipairs({ 1414, 1415 }) do if not ya[c] then ya[c] = true conts[#conts + 1] = c end end
	for _, c in ipairs(conts) do
		local ok2, zs = pcall(C.GetMapChildrenInfo, c, 3)
		for _, i in ipairs(ok2 and type(zs) == "table" and zs or {}) do poner(i) end
	end
	if next(t) then mapasPorNombre = t end
	return t
end
local mapaDeArea = {}
function AD.MapaDeArea(area)
	area = tonumber(area)
	if not area then return nil end
	local p = AD.Pesca(area)
	local zona = p and p.zona or area
	local v = mapaDeArea[zona]
	if v ~= nil then return v or nil end
	local n = AD.Nombre("area", zona)
	if not n then return nil end -- (el juego aún no contesta: se vuelve a preguntar)
	v = indiceMapas()[plegarNombre(n)]
	if next(indiceMapas()) then mapaDeArea[zona] = v or false end
	return v
end

local function indiceAgua()
	if derivados.agua then return derivados.agua end
	local t = {}
	if not AD.Cargar() then return t end
	for _, b in ipairs(crudo.obj_info or {}) do
		for id, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
			if match(resto, ";(%d+)$") == "4" then
				for _, p in ipairs(AD.Mundo(-tonumber(id))) do
					local z = p.zona or AD.ZonaQueContiene(p.c, p.wx, p.wy)
					if z then
						local l = t[z]
						if not l then l = {} t[z] = l end
						l[#l + 1] = { c = p.c, wx = p.wx, wy = p.wy, banco = tonumber(id) }
					end
				end
			end
		end
	end
	derivados.agua = t
	return t
end
function AD.AguaDe(mapa)
	return indiceAgua()[tonumber(mapa) or 0] or {}
end

local function masCercanoDe(puntos, yo)
	local mejor, dm
	for _, p in ipairs(puntos or {}) do
		if yo and p.c == yo.c then
			local d = sqrt((p.wx - yo.wx) ^ 2 + (p.wy - yo.wy) ^ 2)
			if not dm or d < dm then mejor, dm = p, d end
		elseif not mejor then
			mejor = p
		end
	end
	return mejor, dm
end

function AD.DondePescar(item, op)
	item = tonumber(item)
	if not item then return {} end
	op = type(op) == "table" and op or {}
	local f = catalogo(item)
	if not f then return {} end
	local hab = tonumber(op.pesca)
	if op.pesca == nil then
		local C = N.Cliente
		local ok, r = pcall(C and C.RangoOficio or function() return nil end, 356)
		hab = ok and tonumber(r) or nil
	end
	local yo = type(op.desde) == "table" and op.desde or miLugar()
	local aquiMapa
	if not op.desde then
		local C = N.Cliente
		local ok, m = pcall(C and C.ZonaUnidad or function() return nil end, "player")
		aquiMapa = ok and tonumber(m) or nil
	end
	local out = {}
	for _, s in ipairs(f.pesca or {}) do
		local p = AD.Pesca(s.area)
		local nivel = p and p.nivel or 0
		local e = { area = s.area, zona = p and p.zona or s.area, pct = s.pct, nivel = nivel,
			pide = p and p.pide or 1, seguro = p and p.seguro or AD.PESCA_SEGURO }
		local okM, map = pcall(AD.MapaDeArea, s.area)
		e.map = okM and map or nil
		e.puedes = hab ~= nil and hab >= e.pide
		e.aqui = e.map ~= nil and e.map == aquiMapa or nil
		if e.map then
			local w, d = masCercanoDe(AD.AguaDe(e.map), yo)
			if w then
				local m, x, y = AD.EnMapa(w.c, w.wx, w.wy, nil, e.map)
				e.lugar, e.yardas = { map = m or e.map, x = x, y = y, c = w.c, wx = w.wx, wy = w.wy }, d
			end
		end
		out[#out + 1] = e
	end
	-- Los bancos de peces que lo dan: su lugar es el suyo (y la Pesca, la del área donde salen).
	for _, o in ipairs(f.obj or {}) do
		local i = AD.ObjetoMundoInfo(o.id)
		if i and i.clase == "pesca" then
			local w, d = masCercanoDe(AD.Mundo(-o.id), yo)
			if w then
				local m, x, y = AD.EnMapa(w.c, w.wx, w.wy, nil, w.zona)
				out[#out + 1] = { banco = o.id, pct = o.pct, map = m, nivel = 0, pide = 1, seguro = AD.PESCA_SEGURO,
					puedes = hab ~= nil, aqui = m ~= nil and m == aquiMapa or nil, yardas = d,
					lugar = { map = m, x = x, y = y, c = w.c, wx = w.wx, wy = w.wy } }
			end
		end
	end
	-- Lo que tarda: llegar (la recta, como AD.MasCercano; sin lugar conocido en esa zona, «lejos»,
	-- salvo si ya estás en ella) más los lances hasta que pique (100 / % de AD.POR_LANCE s).
	for i, e in ipairs(out) do
		e.i = i
		local llegar = e.yardas and segundosRecta(e.yardas) or (e.aqui and 0) or AD.OTRO_CONTINENTE / 2
		local pct = tonumber(e.pct) or 0
		e.segundos = llegar + (pct > 0 and 100 / pct * AD.POR_LANCE or AD.OTRO_CONTINENTE * 10)
	end
	sort(out, function(a, b)
		if a.puedes ~= b.puedes then return a.puedes end
		if a.segundos ~= b.segundos then return a.segundos < b.segundos end
		return a.i < b.i
	end)
	return out
end

---------------------------------------------------------------------------
-- 1.5.0: los instructores de los datos (pnj_info: entrena, su tipo y su clase).
--   AD.Instructores(tipo, clase) -> { npc, ... }   tipo: 0 de clase, 1 monturas,
--     2 oficios, 3 mascotas (nil: todos); clase: la que entrena (1-11; nil: todas)
-- El índice se arma una vez de una pasada por el texto del paquete (sin armar
-- un registro por PNJ).
---------------------------------------------------------------------------
-- 1.7.1 (L1): `ceder` (opcional) = desde una tarea de fondo, en pedacitos: de una vez son ~8 ms en el banco (la
-- primera vez que se mira si te toca entrenar, dentro de «¿Qué quieres hacer?»).
-- 1.7.1 (L2, L3): la misma pasada anota también quién hace qué (comerciante, banquero, maestro de vuelo...): «Buscar
-- cerca» y «Por ciudad» leían la ficha entera de cada criatura para saberlo, una pasada por papel (0,15-0,2 s de un
-- jalón la primera vez).
local PAPELES = {} -- (los de AD.BANDERAS menos «da misiones», que ya tiene su índice)
for nombre, b in pairs(BANDERAS) do if nombre ~= "misiones" then PAPELES[nombre] = b end end
local function indiceInstructores(ceder)
	if derivados.instructores then return derivados.instructores end
	local t, n = {}, 0
	local papeles, visto = {}, {}
	for nombre in pairs(PAPELES) do papeles[nombre] = {} end
	if not AD.Cargar() then return t, papeles end
	local d = derivados -- (si en medio se olvidan, lo leído era de los datos de antes: no se guarda en los nuevos)
	-- 1.6.1: solo el id y el 4.º campo (las banderas) con un patrón; partir en campos las ~7 900 líneas de pnj_info
	-- de un jalón eran 74-78 ms en el banco y 105-113 ms en el juego (el «trabajo de fondo» más largo del 07/12,
	-- al abrir Inicio). Las líneas con menos de 4 campos no tienen banderas: no casan, como antes (0 = sin bandera).
	for _, b in ipairs(crudo.pnj_info or {}) do
		for id, f, resto in gmatch(b, "\n(%d+)\t[^;\n]*;[^;\n]*;[^;\n]*;([^;\n]*)([^\n]*)") do
			if f ~= "" and f ~= "0" then
				f = num(f) or 0
				if conBandera(f, BANDERAS.entrena) then
					local tipo, clase = match(resto, "^;([^;]*);?([^;]*)")
					t[#t + 1] = { id = tonumber(id), tipo = num(tipo) or 0, clase = num(clase) }
				end
				-- (repetida en dos bloques: vale la primera, como en AD.Info)
				id = tonumber(id)
				if not visto[id] then
					visto[id] = true
					for nombre, b in pairs(PAPELES) do
						if f >= b and floor(f / b) % 2 == 1 then
							local l = papeles[nombre]
							l[#l + 1] = id
						end
					end
				end
			end
			n = n + 1
			if ceder and n % 50 == 0 then ceder() end
		end
	end
	for _, l in pairs(papeles) do
		table.sort(l) -- (en el orden de AD.Cada)
		if ceder then ceder() end
	end
	d.instructores, d.papeles = t, papeles
	return t, papeles
end
function AD.PrepararInstructores(ceder) indiceInstructores(ceder) end
function AD.InstructoresListos() return derivados.instructores ~= nil end -- (1.7.2: ¿ya se leyó la lista?)
-- 1.7.1: AD.Papel(nombre, ceder) -> { id, ... } | nil: los PNJ del paquete con ese papel (los nombres de AD.BANDERAS:
-- "vende", "repara", "banco", "vuelos"...), por id. La lista es la guardada: no se cambia. En combate, si todavía no se
-- había leído, nil (nada pesado en una pelea).
function AD.Papel(nombre, ceder)
	if not PAPELES[nombre] then return nil end
	local p = derivados.papeles
	if not p then
		if enCombate() then return nil end
		p = select(2, indiceInstructores(ceder))
	end
	return p and p[nombre] or {}
end
function AD.Instructores(tipo, clase)
	local out = {}
	for _, e in ipairs(indiceInstructores()) do
		if (tipo == nil or e.tipo == tipo) and (clase == nil or e.clase == clase) then out[#out + 1] = e.id end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.5.2 (Subir Desuello): las criaturas que se pueden desollar (pnj_info, campo 10).
--   AD.Desollables() -> { { id, nivelMin, nivelMax, tipo, rango }, ... }
-- (1.5.4: solo las de campo 10 = 1; las de 2, por confirmar, en AD.DesollablesPorConfirmar)
-- Una pasada por el texto del paquete, una vez (como los instructores).
---------------------------------------------------------------------------
function AD.Desollables()
	if derivados.desollables then return derivados.desollables end
	local t = {}
	if not AD.Cargar() then return t end
	for _, b in ipairs(crudo.pnj_info or {}) do
		for id, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
			-- (solo las que acaban en ";1": sin partir en campos las 7,000 que no)
			local c = byte(resto, -1) == 49 and byte(resto, -2) == 59 and campos(resto)
			if c and num(c[10]) == 1 then
				local a, z = num(c[2]) or 0, num(c[3]) or 0
				if z < a then z = a end
				t[#t + 1] = { id = tonumber(id), nivelMin = a, nivelMax = z, tipo = num(c[9]), rango = num(c[1]) or 0 }
			end
		end
	end
	if AD.Listo() then derivados.desollables = t end
	return t
end

-- 1.5.4: las bestias de Forever que se vieron y nadie ha desollado (campo 10 = 2):
-- Subir Desuello las cuenta con menos peso hasta que alguien las desuelle.
--   AD.DesollablesPorConfirmar() -> { { id, nivelMin, nivelMax, tipo, rango, porConfirmar = true }, ... }
function AD.DesollablesPorConfirmar()
	if derivados.porConfirmar then return derivados.porConfirmar end
	local t = {}
	if not AD.Cargar() then return t end
	for _, b in ipairs(crudo.pnj_info or {}) do
		for id, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
			-- (solo las que acaban en ";2")
			local c = byte(resto, -1) == 50 and byte(resto, -2) == 59 and campos(resto)
			if c and num(c[10]) == 2 then
				local a, z = num(c[2]) or 0, num(c[3]) or 0
				if z < a then z = a end
				t[#t + 1] = { id = tonumber(id), nivelMin = a, nivelMax = z, tipo = num(c[9]), rango = num(c[1]) or 0, porConfirmar = true }
			end
		end
	end
	if AD.Listo() then derivados.porConfirmar = t end
	return t
end

---------------------------------------------------------------------------
-- 1.5.9: de qué bando es una zona (la tierra de la Alianza o de la Horda; las demás son de los dos).
-- 1.8.1 (punto 13): todas las zonas, del juego instalado (AreaTable: el grupo de facción y la bandera de santuario),
-- y los pueblos neutrales (donde para un grifo de los dos bandos). El bloque de abajo lo escribe
-- `python -I tools/datos.py --bandos`; sin cargar el paquete.
--   AD.BandoZona(uiMapID | área) -> "A" | "H" | nil, tipo     (el contrato de antes; tipo = "alianza" | "horda" |
--                                     "disputada" | "santuario" | nil: el segundo valor, para quien lo quiera)
--   AD.DuenoZona(uiMapID | área) -> "A" | "H" | "disputada" | "santuario" | nil (no es una zona que Alfa conozca)
--   AD.PueblosNeutrales(uiMapID) -> { { area, c, wx, wy }, ... }   (lista nueva; c, wx, wy: yardas del mundo)
--   AD.EsPuebloNeutral(área) -> bool
-- (dentro de un do ... end: este archivo está cerca del tope de 200 locales de Lua)
---------------------------------------------------------------------------
do
-- (tools/datos.py --bandos: desde aquí; no se edita a mano)
-- uiMapID = "A" (Alianza) | "H" (Horda) | "D" (disputada: de los dos) | "S" (santuario), de AreaTable
local DUENO_ZONA = {
	[1411] = "H", [1412] = "H", [1413] = "H", [1416] = "D", [1417] = "D", [1418] = "D", [1419] = "D", [1420] = "H",
	[1421] = "H", [1422] = "D", [1423] = "D", [1424] = "D", [1425] = "D", [1426] = "A", [1427] = "D", [1428] = "D",
	[1429] = "A", [1430] = "D", [1431] = "D", [1432] = "A", [1433] = "D", [1434] = "D", [1435] = "D", [1436] = "A",
	[1437] = "D", [1438] = "A", [1439] = "A", [1440] = "D", [1441] = "D", [1442] = "D", [1443] = "D", [1444] = "D",
	[1445] = "D", [1446] = "D", [1447] = "D", [1448] = "D", [1449] = "D", [1450] = "D", [1451] = "D", [1452] = "D",
	[1453] = "A", [1454] = "H", [1455] = "A", [1456] = "H", [1457] = "A", [1458] = "H", [2482] = "D", [2521] = "S",
	[2548] = "D", [2652] = "D",
}
-- el área de cada zona (AreaTable, la de arriba) -> su uiMapID: AD.BandoZona(área) como antes
local AREA_ZONA = {
	[1] = 1426, [3] = 1418, [4] = 1419, [8] = 1435, [10] = 1431, [11] = 1437, [12] = 1429, [14] = 1411,
	[15] = 1445, [16] = 1447, [17] = 1413, [28] = 1422, [33] = 1434, [36] = 1416, [38] = 1432, [40] = 1436,
	[41] = 1430, [44] = 1433, [45] = 1417, [46] = 1428, [47] = 1425, [51] = 1427, [85] = 1420, [130] = 1421,
	[139] = 1423, [141] = 1438, [148] = 1439, [215] = 1412, [267] = 1424, [331] = 1440, [357] = 1444, [361] = 1448,
	[400] = 1441, [405] = 1443, [406] = 1442, [440] = 1446, [490] = 1449, [493] = 1450, [616] = 2482, [618] = 1452,
	[1377] = 1451, [1497] = 1458, [1519] = 1453, [1537] = 1455, [1637] = 1454, [1638] = 1456, [1657] = 1457, [16591] = 2548,
	[16593] = 2521, [16651] = 2652,
}
-- los pueblos neutrales: área = { uiMapID de su zona, mapa del servidor, x, y } (yardas del mundo, donde para el grifo)
local PUEBLOS = {
	[35] = { 1434, 0, -14444, 510 }, [392] = { 1413, 1, -895, -3773 }, [541] = { 1449, 1, -6114, -1143 },
	[976] = { 1446, 1, -7224, -3735 }, [1446] = { 1427, 0, -6553, -1168 }, [2255] = { 1452, 1, 6799, -4742 },
	[2268] = { 1423, 0, 2271, -5341 }, [3425] = { 1451, 1, -6811, 837 }, [16727] = { 2548, 0, -8157, -5725 },
	[16849] = { 2482, 1, 5283, -3307 }, [16853] = { 2482, 1, 4394, -2836 },
}
-- (tools/datos.py --bandos: hasta aquí)
local TIPO_DUENO = { A = "alianza", H = "horda", D = "disputada", S = "santuario" }
local function duenoDe(zona)
	zona = tonumber(zona) or 0
	return DUENO_ZONA[zona] or DUENO_ZONA[AREA_ZONA[zona] or 0]
end
function AD.BandoZona(zona)
	local d = duenoDe(zona)
	if d == "A" or d == "H" then return d, TIPO_DUENO[d] end
	return nil, d and TIPO_DUENO[d] or nil
end
function AD.DuenoZona(zona)
	local d = duenoDe(zona)
	if d == "A" or d == "H" then return d end
	return d and TIPO_DUENO[d] or nil
end
function AD.PueblosNeutrales(zona)
	zona = tonumber(zona)
	local out = {}
	for a, p in pairs(PUEBLOS) do
		if p[1] == zona then out[#out + 1] = { area = a, c = p[2], wx = p[3], wy = p[4] } end
	end
	sort(out, function(x, y) return x.area < y.area end)
	return out
end
function AD.EsPuebloNeutral(area) return PUEBLOS[tonumber(area) or 0] ~= nil end
end

---------------------------------------------------------------------------
-- 1.5.0 (C8): lo que viste tú. Cuántas veces abriste el botín de ese PNJ u
-- objeto del mundo y cuántas salió cada cosa (lo que anota Alfa_Nucleo/Aprende.lua
-- fuera de las instancias; dentro, Alfa_Mazmorras lleva su propia cuenta).
--   AD.Visto(ref) -> { abiertos, objetos = { [item] = veces }, lobos } | nil   (ref: PNJ > 0, objeto < 0)
--   1.7.2 (24): suma a tu hermandad (Ap.BotinJunto); lobos = de cuántas personas más
---------------------------------------------------------------------------
function AD.Visto(ref)
	ref = tonumber(ref)
	local Ap = N.Aprende
	local b = ref and Ap and Ap.BotinJunto and Ap.BotinJunto(ref)
	if not b then return nil end
	local out = { abiertos = b.k, objetos = {}, lobos = b.lobos }
	for item, n in pairs(b.n) do out.objetos[item] = n end
	return out
end

---------------------------------------------------------------------------
-- 1.5.0: el catálogo de objetos (Alfa_Datos_Objetos, a pedido).
--   AD.Objeto(id) -> { id, clase, subclase, calidad, inv, req, ilvl, clases, razas
--       (máscaras; nil = todas), oficio, rango, repFaccion, repRango,
--       grupo ("mount" | "pet" | "recipe" | "tabard" | nil), hechizo (lo que enseña o
--       invoca), empieza (misión), liga, unico, stats = { str, agi, sta, int, spi, sp, heal,
--       ap, rap, crit, hit, spellCrit, spellHit, dodge, parry, block, blockValue, mp5, hp5,
--       defense, mana, health, armor, dps }, armadura, danoMin, danoMax, velocidad (ms),
--       venta, compra } | nil
--   AD.CadaObjeto(fn)   fn(id) por cada objeto del catálogo, en orden; fn -> true para
--   AD.FuentesDe(item) -> { pnj = { { id, pct } }, obj = { { id, pct } }, vende = { npc },
--       mision = { qid }, elegir = { qid }, dentro = { { id, pct } } (contenedores),
--       fabrica = { hechizo }, pesca = { { area, pct } }, mundo = { min, max } | nil } | nil
--       1.5.5 (H2): cada fuente de pnj, obj y dentro trae min, max y cuantos (lo que deja cada vez
--       que sale, en promedio: el loto negro 1, la flor de paz 1-3) y las de obj, vecesMin,
--       vecesMax y veces (cuántas veces se saquea el nodo: una veta, de 2 a 4).
--   AD.Receta(hechizo) -> { hechizo, objeto, cuantos, oficio, rango, amarillo, gris,
--       reactivos = { { id, n } }, ensena (el objeto que la enseña),
--       aprende (1.5.5, H2: la habilidad que pide el instructor para enseñarla; nil si no) } | nil
---------------------------------------------------------------------------
AD.STAT = { "mana", "health", "agi", "str", "int", "spi", "sta", "sp", "heal", "ap", "rap", "crit", "hit",
	"spellCrit", "spellHit", "dodge", "parry", "block", "blockValue", "mp5", "hp5", "defense" }
AD.GRUPO = { "mount", "pet", "recipe", "tabard" }

function AD.Objeto(id)
	id = tonumber(id)
	if not id then return nil end
	local clave = "k:" .. id
	if cache[clave] then return cache[clave] end
	local s = linea("catalogo", id)
	if not s then return nil end
	local c = campos(s)
	local r = {
		id = id, clase = num(c[1]) or 0, subclase = num(c[2]) or 0, calidad = num(c[3]) or 1, inv = num(c[4]) or 0,
		req = num(c[5]) or 0, ilvl = num(c[6]) or 0, clases = num(c[7]), razas = num(c[8]), oficio = num(c[9]),
		rango = num(c[10]), repFaccion = num(c[11]), repRango = num(c[12]), grupo = AD.GRUPO[num(c[13]) or 0],
		hechizo = num(c[14]), empieza = num(c[15]), liga = num(c[16]), unico = num(c[17]) == 1 or nil,
		stats = {}, armadura = num(c[19]) or 0, danoMin = num(c[20]) or 0, danoMax = num(c[21]) or 0,
		velocidad = num(c[22]) or 0, venta = num(c[23]) or 0, compra = num(c[24]) or 0,
		-- 1.5.7 (C3, C4; campos 25-26): casillas de un contenedor y el hechizo que pide (una especialización)
		casillas = num(c[25]), pide = num(c[26]),
	}
	if r.casillas == 0 then r.casillas = nil end
	if r.pide == 0 then r.pide = nil end
	for k, v in gmatch(c[18] or "", "(%d+):(%-?%d+)") do
		local n = AD.STAT[tonumber(k)]
		if n then r.stats[n] = (r.stats[n] or 0) + tonumber(v) end
	end
	if r.armadura > 0 then r.stats.armor = r.armadura end
	if r.velocidad > 0 and r.danoMax > 0 then
		r.stats.dps = floor((r.danoMin + r.danoMax) / 2 / (r.velocidad / 1000) * 10 + 0.5) / 10
	end
	cache[clave] = r
	return r
end

function AD.CadaObjeto(fn)
	if type(fn) ~= "function" or not AD.CargarObjetos() then return end
	local l = idsDe("catalogo")
	for i = 1, #l do
		if fn(l[i]) == true then return end
	end
end
function AD.CuantosObjetos()
	if not AD.CargarObjetos() then return 0 end
	return #idsDe("catalogo")
end

-- 1.5.5 (H2): cuántos deja cada fuente (lista = { { id, pct } }; s = «id,mín,máx[,ab. mín,ab. máx],...»
-- con `paso` números por fuente). Cada fuente gana min, max, cuantos (lo que deja cada vez que sale,
-- en promedio) y, en los objetos del mundo, vecesMin, vecesMax, veces (cuántas veces se saquea: una
-- veta se mina de 2 a 4 veces). Sin dato: 1 (lo de siempre).
local function conCuantos(lista, s, paso)
	local t
	if s and s ~= "" then
		local a = numeros(s)
		t = {}
		for i = 1, #a - paso + 1, paso do t[a[i]] = i end
		for _, e in ipairs(lista) do
			local i = t[e.id]
			if i then
				local mn, mx = a[i + 1] or 1, a[i + 2] or 1
				e.min, e.max = mn, math.max(mn, mx)
				if paso >= 5 then
					local v1, v2 = a[i + 3] or 1, a[i + 4] or 1
					e.vecesMin, e.vecesMax = v1, math.max(v1, v2)
				end
			end
		end
	end
	for _, e in ipairs(lista) do
		e.min, e.max = e.min or 1, e.max or e.min or 1
		e.cuantos = (e.min + e.max) / 2
		if paso >= 5 then
			e.vecesMin, e.vecesMax = e.vecesMin or 1, e.vecesMax or e.vecesMin or 1
			e.veces = (e.vecesMin + e.vecesMax) / 2
		end
	end
end
AD.ConCuantos = conCuantos

function AD.FuentesDe(item)
	item = tonumber(item)
	if not item then return nil end
	local clave = "f:" .. item
	if cache[clave] then return cache[clave] end
	local s = linea("fuentes", item)
	if not s then return nil end
	local c = campos(s)
	local m = numeros(c[9])
	local r = { pnj = pares(c[1], "id", "pct"), obj = pares(c[2], "id", "pct"), vende = numeros(c[3]),
		mision = numeros(c[4]), elegir = numeros(c[5]), dentro = pares(c[6], "id", "pct"), fabrica = numeros(c[7]),
		pesca = pares(c[8], "area", "pct"), mundo = #m >= 2 and { min = m[1], max = m[2] } or nil }
	-- 1.5.5 (H2): cuántos deja cada fuente cada vez que sale (campos 10-12; un paquete viejo no los
	-- trae y todo da 1, como antes).
	conCuantos(r.obj, c[10], 5)
	conCuantos(r.pnj, c[11], 3)
	conCuantos(r.dentro, c[12], 3)
	cache[clave] = r
	return r
end

-- 1.5.6 (R2, idea A): lo de cada quien al revés, hecho en tools/datos.py («alreves_obj» y
-- «listas_obj» de Alfa_Datos_Objetos; antes lo armaba la Enciclopedia al abrirla: ~0,5 s y 74 MB).
--   AD.LoQueSuelta(npc) / AD.LoQueDa(objetoDelMundo) / AD.LoQueContiene(objeto) -> { id, %, id, %, ... }
--       (números, en orden de id del objeto; lista nueva)
--   AD.ObjetoDeReceta(hechizo) -> el objeto que la enseña | nil
--   AD.Monturas() / AD.Mascotas() -> { id, ... } (las del catálogo, en orden; lista nueva)
local camposO = {}
local function alrevesObj(k, id)
	id = tonumber(id)
	if not id or id < 1 then return {} end
	local s = linea("alreves_obj", id)
	if not s then return {} end
	local c = campos(s, camposO)
	return numeros(c[k])
end
function AD.LoQueSuelta(npc) return alrevesObj(1, npc) end
function AD.LoQueDa(obj_) return alrevesObj(2, obj_) end
function AD.LoQueContiene(item) return alrevesObj(3, item) end
function AD.ObjetoDeReceta(hechizo) return alrevesObj(4, hechizo)[1] end
local function listaObj(n)
	local s = linea("listas_obj", n)
	return s and numeros(s) or {}
end
function AD.Monturas() return listaObj(1) end
function AD.Mascotas() return listaObj(2) end

-- 1.5.5 (PL16, lo del juego gana): lo que Comercio leyó de tu oficio en Forever
-- (AlfaComercio.CatalogoRecetas: reactivos y gris exactos del juego, el amarillo según los colores
-- que viste) gana a la base clásica cuando no dicen lo mismo. AD.Receta(h) da entonces una copia con
-- los del juego y juego = true; AD.RecetaBase(h), la de las bases tal cual.
local juegoRecetas = {} -- línea -> { t, por = { [hechizo] = receta del juego } }
AD.JUEGO_VIGENTE = 30 -- segundos que vale lo leído de Comercio antes de volver a pedirlo
local function recetaDelJuego(linea, hechizo)
	local C = rawget(_G, "AlfaComercio")
	if not (linea and type(C) == "table" and type(C.CatalogoRecetas) == "function") then return nil end
	local ahora = (rawget(_G, "GetTime") and GetTime()) or 0
	local j = juegoRecetas[linea]
	if not j or ahora - j.t > AD.JUEGO_VIGENTE or ahora < j.t then
		j = { t = ahora, por = {}, copias = {} }
		local ok, l = pcall(C.CatalogoRecetas, linea)
		for _, r in ipairs(ok and type(l) == "table" and l or {}) do
			if type(r) == "table" and tonumber(r.spell) then j.por[r.spell] = r end
		end
		juegoRecetas[linea] = j
	end
	return j.por[hechizo], j
end
function AD.OlvidarRecetasJuego() juegoRecetas = {} end
local function conElJuego(r)
	local g, j = nil, nil
	if r then g, j = recetaDelJuego(r.oficio, r.hechizo) end
	if not g then return r end
	-- (la copia se guarda mientras valga lo leído: las guías piden cada receta muchas veces)
	local ya = j.copias[r.hechizo]
	if ya ~= nil then return ya or r end
	local reac
	if type(g.reagents) == "table" and #g.reagents > 0 then
		reac = {}
		for _, x in ipairs(g.reagents) do
			local id, n = tonumber(x.item or x.id), tonumber(x.count or x.n)
			if id and n and n > 0 then reac[#reac + 1] = { id = id, n = n } end
		end
		if #reac == 0 then reac = nil end
	end
	local gris = tonumber(g.grey)
	if gris and gris <= 1 then gris = nil end
	local otroGris = gris and gris ~= r.gris
	local igualReac = reac and #reac == #r.reactivos
	if igualReac then
		local base = {}
		for _, x in ipairs(r.reactivos) do base[x.id] = x.n end
		for _, x in ipairs(reac) do if base[x.id] ~= x.n then igualReac = false break end end
	end
	local otroObjeto = tonumber(g.item) and tonumber(g.item) > 0 and tonumber(g.item) ~= r.objeto
	if not (otroGris or (reac and not igualReac) or otroObjeto) then j.copias[r.hechizo] = false return r end
	local c = {}
	for k, v in pairs(r) do c[k] = v end
	if reac and not igualReac then c.reactivos = reac end
	if otroGris then
		c.gris = gris
		-- (el amarillo de la base ya no vale con otro gris: el que dicen tus colores, o el de la base
		-- corrido lo mismo que el gris)
		local y = tonumber(g.yellow)
		c.amarillo = (y and y > 0 and y < gris) and y or math.max(1, (r.amarillo or 0) + gris - (r.gris or gris))
	end
	if otroObjeto then c.objeto, c.cuantos = tonumber(g.item), tonumber(g.q) or r.cuantos end
	c.juego = true
	j.copias[r.hechizo] = c
	return c
end

function AD.Receta(hechizo)
	local r = AD.RecetaBase(hechizo)
	if not r then return nil end
	local ok, c = pcall(conElJuego, r)
	return ok and c or r
end

function AD.RecetaBase(hechizo)
	hechizo = tonumber(hechizo)
	if not hechizo then return nil end
	local clave = "r:" .. hechizo
	if cache[clave] then return cache[clave] end
	local s = linea("recetas", hechizo)
	if not s then return nil end
	local c = campos(s)
	local r = { hechizo = hechizo, objeto = num(c[1]), cuantos = num(c[2]) or 1, oficio = num(c[3]), rango = num(c[4]) or 0,
		amarillo = num(c[5]) or 0, gris = num(c[6]) or 0, reactivos = pares(c[7], "id", "n"), ensena = num(c[8]),
		-- 1.5.0, oleada 3 (ESQUEMA_OBJETOS 2): instructor = lo que cobra si la enseña un instructor (nil: no);
		-- alAprender = la sabes en cuanto aprendes el oficio
		instructor = num(c[9]) == 1 and (num(c[10]) or 0) or nil, alAprender = num(c[11]) == 1 or nil,
		recarga = num(c[12]) or 0, -- (segundos: la tela lunar, las transmutaciones)
		-- 1.5.5 (H2, campo 13): la habilidad que pide el instructor para enseñarla (reqskillvalue de
		-- las bases; nil: no la enseña un instructor, no pide nada o el paquete es viejo)
		aprende = num(c[13]),
		-- 1.5.7 (C4, campo 14): la especialización que pide aprenderla (nil: ninguna)
		pide = num(c[14]) }
	if r.pide == 0 then r.pide = nil end
	if r.ensena == 0 then r.ensena = nil end
	if r.aprende and r.aprende <= 0 then r.aprende = nil end
	cache[clave] = r
	return r
end

-- 1.5.0, oleada 3: las recetas de un oficio -> { hechizo, ... } (en orden; el índice
-- se arma una vez de una pasada por el texto, sin armar un registro por receta).
function AD.RecetasDe(oficio)
	oficio = tonumber(oficio)
	if not oficio or not AD.CargarObjetos() then return {} end
	local t = derivados.recetasDe
	if not t then
		t = {}
		for _, b in ipairs(crudo.recetas or {}) do
			for id, resto in gmatch(b, "\n(%d+)\t([^\n]*)") do
				local of = tonumber(match(resto, "^[^;]*;[^;]*;(%d+)"))
				if of then
					local l = t[of]
					if not l then l = {} t[of] = l end
					l[#l + 1] = tonumber(id)
				end
			end
		end
		for _, l in pairs(t) do table.sort(l) end
		derivados.recetasDe = t
	end
	return copia(t[oficio])
end

-- 1.5.0, oleada 3: un oficio -> { linea, rangos = { [1..4] = { npc, ... } }, libros = { [1..4] = objeto } } | nil
-- (rangos: quién enseña Aprendiz, Oficial, Experto y Artesano; libros: el objeto que enseña
-- un rango, como los de Cocina o Primeros auxilios)
function AD.Oficio(oficio)
	oficio = tonumber(oficio)
	if not oficio then return nil end
	local clave = "of:" .. oficio
	if cache[clave] then return cache[clave] end
	local s = AD.CargarObjetos() and linea("oficios", oficio)
	if not s then return nil end
	local c = campos(s)
	local r = { linea = oficio, rangos = {}, libros = {} }
	for k = 1, 4 do
		r.rangos[k] = numeros(c[k])
		local l = num(c[4 + k])
		r.libros[k] = l and l > 0 and l or nil
	end
	cache[clave] = r
	return r
end

---------------------------------------------------------------------------
-- 1.5.0: los nombres, siempre del juego en tu idioma (o de lo aprendido),
-- nunca de un paquete.
--   AD.Nombre(tipo, id) -> texto | nil
--     "objeto" (C_Item), "mision" (C_QuestLog), "pnj" (lo aprendido, o el globo del
--     juego de esa criatura: C_TooltipInfo.GetHyperlink("unit:Creature-...")),
--     "objeto_mundo" (lo aprendido), "hechizo" (C_Spell), "faccion" (C_Reputation),
--     "mapa" (C_Map, uiMapID), "area" (C_Map.GetAreaInfo), "instancia" (GetRealZoneText
--     del mapa de la instancia)
--   AD.PedirNombre(tipo, id) -> true si ya lo sabe; si no, se lo pide al juego
--     (objeto, misión, PNJ) y avisa con AD.AlNombre cuando llega. Los PNJ van de a
--     pocos por segundo (el juego pregunta al servidor por los que no conoce).
--   AD.AlNombre(fn)  fn(tipo, id, nombre) al llegar un nombre pedido
---------------------------------------------------------------------------
-- 1.7.8: el secreto se pregunta PRIMERO. En una mazmorra el globo de una criatura llega en
-- secreto y compararlo (s ~= "") ya truena: «attempt to compare local 's' (a secret string
-- value...)» (DatosPropios.lua:3646, 14/12). tools/trampas.py busca este orden en todo Alfa.
local function texto(s)
	if N.Secreto(s) or type(s) ~= "string" or s == "" then return nil end
	return s
end
local function llamarJuego(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end

local nombresPnj = {} -- id -> nombre (esta sesión, en tu idioma)
-- 1.7.8 (17): con tope. En el juego el núcleo subió de 10 a 19 MB en 6 h: los nombres y los
-- intentos de cada PNJ que pasaba por el ratón se quedaban toda la sesión. Pasado AD.PNJ_TOPE,
-- el más viejo se va (si vuelve a hacer falta, se pregunta otra vez).
AD.PNJ_TOPE = 600
local ordenNombres = {}
local function conTope(t, orden, id, v)
	if t[id] == nil then
		orden[#orden + 1] = id
		while #orden > AD.PNJ_TOPE do t[table.remove(orden, 1)] = nil end
	end
	t[id] = v
end
-- 1.7.8: los PNJ cuyo globo llegó en secreto (dentro de una mazmorra el juego esconde los
-- nombres de las criaturas). No se vuelve a mirar su globo hasta la siguiente pantalla de carga:
-- cada mirada es una pregunta al servidor y la respuesta sería otro secreto.
local pnjSecreto = {}
-- (1.7.9: AD._instanciaSecreta = la instancia de ahora ya dio un globo en secreto; sin local nueva: este archivo
-- está en el tope de 200 locales de Lua)
-- -> nombre | nil, secreto (true si el juego lo dio en secreto)
local function pnjDelGlobo(id)
	local T = rawget(_G, "C_TooltipInfo")
	local d = T and llamarJuego(T.GetHyperlink, "unit:Creature-0-0-0-0-" .. id .. "-0000000000")
	if N.Secreto(d) or type(d) ~= "table" then return nil end
	local lineas = d.lines
	if N.Secreto(lineas) or type(lineas) ~= "table" then return nil end
	local l = lineas[1]
	if N.Secreto(l) or type(l) ~= "table" then return nil end
	local crudo = l.leftText
	if N.Secreto(crudo) then return nil, true end
	local s = texto(crudo)
	-- (un globo vacío o de espera no es un nombre)
	if s and (s == rawget(_G, "RETRIEVING_DATA") or s == rawget(_G, "UNKNOWN")) then s = nil end
	return s
end

local function delJuego(tipo, id)
	if tipo == "objeto" then
		local C = rawget(_G, "C_Item")
		return texto(C and llamarJuego(C.GetItemNameByID, id)) or texto(C and llamarJuego(C.GetItemInfo, id))
	elseif tipo == "mision" then
		local Q = rawget(_G, "C_QuestLog")
		return texto(Q and llamarJuego(Q.GetTitleForQuestID, id))
	elseif tipo == "pnj" then
		local s = nombresPnj[id]
		if s then return s end
		if pnjSecreto[id] then return nil, true end
		-- 1.7.9 (4 globos secretos más en su juego, uno por PNJ nuevo): dentro de una instancia que ya dio un
		-- nombre en secreto, ningún PNJ nuevo se pregunta al servidor hasta la siguiente pantalla de carga.
		if AD._instanciaSecreta then return nil, true end
		local secreto
		s, secreto = pnjDelGlobo(id)
		-- (solo dentro de una instancia se espera a la siguiente pantalla de carga: afuera un
		-- secreto suelto se vuelve a intentar como cualquier globo vacío)
		if secreto and not N.SiJuego(rawget(_G, "IsInInstance")) then secreto = nil end
		if s then conTope(nombresPnj, ordenNombres, id, s) elseif secreto then pnjSecreto[id] = true AD._instanciaSecreta = true end
		return s, secreto
	elseif tipo == "hechizo" then
		local S = rawget(_G, "C_Spell")
		local s = texto(S and llamarJuego(S.GetSpellName, id))
		if s then return s end
		return texto((llamarJuego(rawget(_G, "GetSpellInfo"), id)))
	elseif tipo == "faccion" then
		local R = rawget(_G, "C_Reputation")
		local d = R and llamarJuego(R.GetFactionDataByID, id)
		if type(d) == "table" and texto(d.name) then return d.name end
		return texto((llamarJuego(rawget(_G, "GetFactionInfoByID"), id)))
	elseif tipo == "mapa" then
		local C = rawget(_G, "C_Map")
		local d = C and llamarJuego(C.GetMapInfo, id)
		return type(d) == "table" and texto(d.name) or nil
	elseif tipo == "area" then
		local C = rawget(_G, "C_Map")
		return texto(C and llamarJuego(C.GetAreaInfo, id))
	elseif tipo == "instancia" then
		return texto((llamarJuego(rawget(_G, "GetRealZoneText"), id)))
	end
	return nil
end

function AD.Nombre(tipo, id)
	id = tonumber(id)
	if not id or type(tipo) ~= "string" then return nil end
	-- (lo aprendido de un PNJ de Forever va primero: el juego puede no conocerlo)
	if type(AD.DeLoAprendido) == "function" and (tipo == "pnj" or tipo == "objeto_mundo") then
		local ok, v = pcall(AD.DeLoAprendido, tipo, id, "nombre")
		if ok and texto(v) then return v end
	end
	local s = delJuego(tipo, id)
	if s then return s end
	if type(AD.DeLoAprendido) == "function" and tipo ~= "pnj" and tipo ~= "objeto_mundo" then
		local ok, v = pcall(AD.DeLoAprendido, tipo, id, "nombre")
		if ok and texto(v) then return v end
	end
	return nil
end

-- Lo que se pidió y espera respuesta.
local oyentesNombre = {}
function AD.AlNombre(fn) if type(fn) == "function" then oyentesNombre[#oyentesNombre + 1] = fn end end
local function avisarNombre(tipo, id, nombre)
	for i = 1, #oyentesNombre do
		local ok, err = pcall(oyentesNombre[i], tipo, id, nombre)
		if not ok then N.Error(err) end -- (1.7.8: anotado y sin ventana roja repetida)
	end
end

-- Los PNJ: una cola con tope por segundo (cada uno que el juego no conoce es
-- una pregunta al servidor). Al volver a mirar su globo, el nombre ya está.
AD.PNJ_POR_SEGUNDO = 8
AD.PNJ_REINTENTOS = 3
local colaPnj, enColaPnj, intentosPnj, relojPnj = {}, {}, {}, nil
-- 1.7.8: los que el juego contestó en secreto esperan aquí (sin gastar intentos) a la siguiente
-- pantalla de carga fuera de una mazmorra; entonces vuelven a la cola.
local aparcadosPnj = {}
-- 1.7.8 (17): los que ya gastaron sus intentos (con tope, como los nombres); intentosPnj solo
-- guarda a los que aún esperan.
local agotadosPnj, ordenAgotados = {}, {}
local function revisarPnj()
	relojPnj = nil
	if enCombate() then
		relojPnj = true
		N.Despues(2, revisarPnj)
		return
	end
	local n = 0
	while #colaPnj > 0 and n < AD.PNJ_POR_SEGUNDO do
		local id = table.remove(colaPnj, 1)
		enColaPnj[id] = nil
		n = n + 1
		local s, secreto = delJuego("pnj", id)
		if s then
			intentosPnj[id] = nil
			avisarNombre("pnj", id, s)
		elseif secreto then
			aparcadosPnj[id] = true
		else
			intentosPnj[id] = (intentosPnj[id] or 0) + 1
			if intentosPnj[id] < AD.PNJ_REINTENTOS then
				colaPnj[#colaPnj + 1] = id
				enColaPnj[id] = true
			else
				intentosPnj[id] = nil
				conTope(agotadosPnj, ordenAgotados, id, true)
			end
		end
	end
	if #colaPnj > 0 then
		relojPnj = true
		N.Despues(1, revisarPnj)
	end
end
-- (para el banco) cuántos PNJ esperan su nombre
-- 1.7.8 (17): (para el banco) cuánto guarda la cola de nombres de PNJ
function AD.MemoriaPnj()
	local function contar(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
	return { nombres = contar(nombresPnj), intentos = contar(intentosPnj), agotados = contar(agotadosPnj),
		cola = #colaPnj, secretos = contar(pnjSecreto), aparcados = contar(aparcadosPnj) }
end
function AD.PnjEnCola() return #colaPnj end
-- 1.7.8: los que esperan a salir de la mazmorra (su nombre llegó en secreto), en orden
function AD.PnjAparcados()
	local out = {}
	for id in pairs(aparcadosPnj) do out[#out + 1] = id end
	sort(out)
	return out
end
-- ¿ya se le preguntó al juego por él (y no contestó)?
function AD.NombrePendiente(tipo, id)
	id = tonumber(id)
	if tipo == "pnj" then return enColaPnj[id] == true or aparcadosPnj[id] == true or agotadosPnj[id] == true or (intentosPnj[id] or 0) > 0 end
	return false
end

function AD.PedirNombre(tipo, id)
	id = tonumber(id)
	if not id then return false end
	if tipo == "pnj" then
		-- (sin mirar el globo aquí: mirarlo ya es preguntarle al servidor; eso lo hace la cola)
		if nombresPnj[id] then return true end
		if type(AD.DeLoAprendido) == "function" then
			local ok, v = pcall(AD.DeLoAprendido, "pnj", id, "nombre")
			if ok and texto(v) then return true end
		end
	elseif AD.Nombre(tipo, id) then
		return true
	end
	if tipo == "objeto" then
		local C = rawget(_G, "C_Item")
		if C and C.RequestLoadItemDataByID then llamarJuego(C.RequestLoadItemDataByID, id) end
	elseif tipo == "mision" then
		local Q = rawget(_G, "C_QuestLog")
		if Q and Q.RequestLoadQuestByID then llamarJuego(Q.RequestLoadQuestByID, id) end
	elseif tipo == "pnj" then
		if not enColaPnj[id] and not aparcadosPnj[id] and not agotadosPnj[id] and (intentosPnj[id] or 0) < AD.PNJ_REINTENTOS then
			colaPnj[#colaPnj + 1] = id
			enColaPnj[id] = true
			if not relojPnj then
				relojPnj = true
				N.Despues(0.5, revisarPnj)
			end
		end
	end
	return false
end

local function alCargarDato(ev, id, bien)
	if #oyentesNombre == 0 then return end
	id = N.LeerNumero(id) -- (un secreto da nil, nunca el secreto)
	if not id or bien == false then return end
	local tipo = ev == "ITEM_DATA_LOAD_RESULT" and "objeto" or "mision"
	local s = delJuego(tipo, id)
	if s then avisarNombre(tipo, id, s) end
end
if N.Evento then
	-- (N.Evento da false si el juego no tiene ese evento: no truena)
	N.Evento("ITEM_DATA_LOAD_RESULT", alCargarDato)
	N.Evento("QUEST_DATA_LOAD_RESULT", alCargarDato)
	-- 1.7.8: tras una pantalla de carga los nombres escondidos se pueden volver a mirar; los que
	-- esperaban vuelven a la cola, pero solo fuera de una mazmorra (dentro seguirían en secreto).
	N.Evento("PLAYER_ENTERING_WORLD", function()
		pnjSecreto = {}
		AD._instanciaSecreta = false
		if N.SiJuego(rawget(_G, "IsInInstance")) then return end
		local hay = false
		for _, id in ipairs(AD.PnjAparcados()) do
			aparcadosPnj[id] = nil
			if not enColaPnj[id] then
				colaPnj[#colaPnj + 1] = id
				enColaPnj[id] = true
				hay = true
			end
		end
		if hay and not relojPnj then
			relojPnj = true
			N.Despues(1, revisarPnj)
		end
	end)
end

---------------------------------------------------------------------------
-- /alfa datos
---------------------------------------------------------------------------
local function idDelBlanco()
	local g = UnitGUID and UnitGUID("target")
	if type(g) ~= "string" or (issecretvalue and issecretvalue(g)) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end

-- Yardas entre tu lugar y el punto más cercano de los datos para ese PNJ (en tu mismo mapa).
function AD.RevisarBlanco()
	local id = idDelBlanco()
	if not id then return nil, "sinBlanco" end
	local C = rawget(_G, "C_Map")
	local ui = C and C.GetBestMapForUnit and C.GetBestMapForUnit("player")
	local pos = ui and C.GetPlayerMapPosition and C.GetPlayerMapPosition(ui, "player")
	if not pos then return id, "sinLugar" end
	local px, py
	if type(pos.GetXY) == "function" then px, py = pos:GetXY() else px, py = pos.x, pos.y end
	if type(px) ~= "number" or (issecretvalue and issecretvalue(px)) then return id, "sinLugar" end
	local ok, c, mundo = pcall(C.GetWorldPosFromMapPos, ui, vector(px, py))
	if not ok or not mundo then return id, "sinLugar" end
	local yx, yy
	if type(mundo.GetXY) == "function" then yx, yy = mundo:GetXY() else yx, yy = mundo.x, mundo.y end
	local mejor
	for _, p in ipairs(AD.Mundo(id)) do
		if p.c == c then
			local d = sqrt((p.wx - yx) ^ 2 + (p.wy - yy) ^ 2) - (p.r or 0)
			if not mejor or d < mejor then mejor = d end
		end
	end
	-- Y el mismo punto pasado al mapa por el juego (la conversión que usa Alfa).
	local enMapa
	for _, l in ipairs(AD.Lugares(id)) do
		if l.map == ui then
			local d = sqrt((l.x - px * 100) ^ 2 + (l.y - py * 100) ^ 2)
			if not enMapa or d < enMapa then enMapa = d end
		end
	end
	return id, mejor and math.max(0, floor(mejor + 0.5)) or nil, enMapa
end

---------------------------------------------------------------------------
-- 1.5.8 (destinos, sonda S4 de docs/notas-1.5.8/analisis-coordenadas.md): ¿qué rangos enseña de
-- verdad un instructor de oficio en Forever? Las bases dicen que Cocina Artesano se aprende con
-- la misión de Dirge Hojágil en Gadgetzan (6610); si en Forever el instructor de tu capital ya lo
-- enseña, la guía manda de más. Solo lee: al abrir la lista de un instructor de oficio
-- (TRAINER_SHOW con IsTradeskillTrainer) anota los servicios que son un rango del oficio (los que
-- piden ese mismo oficio: GetTrainerServiceSkillReq) con su rango, si ya lo sabes y lo que piden.
-- Los últimos SONDA_TOPE en AlfaNucleoDB.sondas.instructores[npc]; /alfa datos instructor los dice.
-- La lista sale con los filtros que tenga la ventana del juego (nada se cambia).
---------------------------------------------------------------------------
local SONDA_TOPE = 6
local function texto(v)
	v = N.Leer(v)
	return type(v) == "string" and v ~= "" and v or nil
end
local function npcDe(unidad)
	local g = UnitGUID and UnitGUID(unidad)
	if type(g) ~= "string" or (issecretvalue and issecretvalue(g)) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end
local function llamarG(nombre, ...)
	local f = rawget(_G, nombre)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(f, ...)
	if not ok then return nil end
	return a, b, c, d
end
function AD.SondaInstructor()
	if not N.Si((llamarG("IsTradeskillTrainer"))) then return nil end
	local npc = npcDe("npc")
	if not npc then return nil end
	local n = N.LeerNumero((llamarG("GetNumTrainerServices")), 0)
	local rangos = {}
	for i = 1, n do
		local nombre, rango, tipo = llamarG("GetTrainerServiceInfo", i)
		nombre, rango, tipo = texto(nombre), texto(rango), texto(tipo)
		local hab, habRango = llamarG("GetTrainerServiceSkillReq", i)
		hab = texto(hab)
		habRango = N.LeerNumero(habRango)
		-- (un rango del oficio se llama como el oficio que pide: «Cocina», pide Cocina 200)
		if nombre and hab and nombre == hab and tipo ~= "header" then
			rangos[#rangos + 1] = { rango = rango or "?", tipo = tipo, oficio = hab, pide = habRango,
				nivel = N.LeerNumero((llamarG("GetTrainerServiceLevelReq", i))) }
		end
	end
	local db = rawget(_G, "AlfaNucleoDB")
	if type(db) ~= "table" then return nil end
	if type(db.sondas) ~= "table" then db.sondas = {} end
	local s = db.sondas
	if type(s.instructores) ~= "table" then s.instructores = {} end
	s.instructores[npc] = { t = time and time() or 0, n = n, rangos = rangos }
	-- (solo los últimos SONDA_TOPE)
	local lista = {}
	for id, r in pairs(s.instructores) do lista[#lista + 1] = { id = id, t = type(r) == "table" and tonumber(r.t) or 0 } end
	sort(lista, function(a, b) return a.t > b.t end)
	for k = SONDA_TOPE + 1, #lista do s.instructores[lista[k].id] = nil end
	return npc, rangos
end
N.Evento("TRAINER_SHOW", function()
	-- (un cuadro después: la lista del juego ya está llena)
	if N.Despues then N.Despues(0.2, function() pcall(AD.SondaInstructor) end) else pcall(AD.SondaInstructor) end
end)

local function estado(tipo)
	if tipo == "used" then return L["ya lo sabes"] end
	if tipo == "available" then return L["puedes aprenderlo"] end
	if tipo == "unavailable" then return L["aún no"] end
	return "?"
end
-- -> { línea, ... } (lo que dice /alfa datos instructor)
function AD.LineasInstructor()
	local db = rawget(_G, "AlfaNucleoDB")
	local t = type(db) == "table" and type(db.sondas) == "table" and type(db.sondas.instructores) == "table" and db.sondas.instructores
	local lista = {}
	for id, r in pairs(t or {}) do if type(r) == "table" then lista[#lista + 1] = { id = id, r = r } end end
	sort(lista, function(a, b) return (tonumber(a.r.t) or 0) > (tonumber(b.r.t) or 0) end)
	local out = {}
	for k = 1, math.min(3, #lista) do
		local id, r = lista[k].id, lista[k].r
		local partes = {}
		for _, x in ipairs(type(r.rangos) == "table" and r.rangos or {}) do
			local e = estado(x.tipo)
			partes[#partes + 1] = (x.pide and x.pide > 0) and format(L["%s (%s, pide %d)"], tostring(x.rango), e, x.pide) or format("%s (%s)", tostring(x.rango), e)
		end
		out[#out + 1] = #partes > 0 and format(L["Instructor %d: enseña %s."], id, table.concat(partes, ", "))
			or format(L["Instructor %d: no enseña ningún rango de oficio, solo recetas."], id)
	end
	if #out == 0 then out[1] = L["Abre la lista de un instructor de oficio y escribe /alfa datos instructor otra vez."] end
	return out
end

if N.Confirmar then
	N.Confirmar("nucleo", {
		{ id = "instructorOficio", area = L["Los datos de Alfa"], titulo = L["¿Quién enseña Cocina Artesano en Forever?"],
			texto = L["Con Cocina en 225, abre la lista completa del instructor de tu capital y escribe /alfa datos instructor.\nFunciona si: dice qué rangos enseña. Si alguno pide 200 o más, cuéntanoslo."] },
	})
end

function AD.Comando(resto)
	if type(resto) == "string" and resto:lower():match("^%s*instructor") then
		for _, l in ipairs(AD.LineasInstructor()) do N.Imprimir(l) end
		return
	end
	if not AD.Cargar() then
		-- 1.4.7 (C3): el motivo que dio el juego; apagado, con «Activar».
		local m, texto = AD.Motivo()
		if not texto then texto = enCombate() and L["Los datos de Alfa se cargan al salir de combate."] or L["No encontré el paquete Alfa_Datos: reinstala Alfa."] end
		local K = N.Kit
		if (m == "DISABLED" or m == "DEP_DISABLED") and K and K.Aviso then
			K.Aviso({ titulo = L["Los datos de Alfa"], texto = texto, icono = "ic-info", lya = false,
				acciones = { { texto = L["Activar"], alClic = function()
					if AD.Activar() then
						K.Aviso({ titulo = L["Los datos de Alfa"], texto = L["Listo: activados y cargados."], icono = "ic-exito", lya = false })
					else
						local _, t2 = AD.Motivo()
						N.Imprimir(t2 or texto)
					end
				end } } })
		else
			N.Imprimir(texto)
		end
		return
	end
	N.Imprimir(format(L["Datos de Alfa: %d misiones, %d PNJ y %d objetos del mundo."],
		AD.Cuantos("misiones"), AD.Cuantos("pnj"), AD.Cuantos("objetos_mundo")))
	local id, yd, enMapa = AD.RevisarBlanco()
	if not id then
		N.Imprimir(L["Pon un PNJ en el blanco y escribe /alfa datos otra vez para revisar dónde lo tienen los datos."])
	elseif yd == "sinLugar" then
		N.Imprimir(L["Aquí el juego no dice dónde estás: prueba afuera."])
	elseif not yd then
		N.Imprimir(format(L["Los datos de Alfa no tienen a ese PNJ (%d) en este continente."], id))
	else
		N.Imprimir(format(L["Los datos de Alfa ponen a ese PNJ (%d) a %d yardas de ti%s."], id, yd,
			enMapa and format(L[" (en tu mapa, a %.1f puntos)"], enMapa) or L[" (pero no en tu mapa)"]))
	end
end

if N.Comando then
	N.Comando("datos", function(resto) AD.Comando(resto) end, L["los datos propios de Alfa: cuántos hay y dónde pone a tu blanco"])
end
