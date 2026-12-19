-- Alfa - Mundo: un solo control de capas para todo lo que se pinta en los
-- mapas (toxic3000 / La Jauría). GPL-3.0.
--
-- Cada capa es un interruptor con nombre, grupo e ícono:
--   * las del motor (guía, misiones, raros, viaje, zonas) están enlazadas a
--     sus propios ajustes (nav.*, qol.*, rares.*, maps.*): no se duplican,
--     moverlas aquí es moverlas en la página Mapa y al revés;
--   * las del mapa de Alfa (tu grupo, nombres de zona) son ajustes de Mundo;
--   * las de otros módulos llegan por AlfaMundo.RegistrarCapa (contrato en
--     LEEME.md) y su estado se guarda en mundo.capas.<id>.
--
-- Modo limpio: de un clic deja solo lo esencial (tú, tu grupo y el
-- siguiente paso de la guía). Apaga las demás capas recordando cómo
-- estaban (mundo.antes / mundo.suprimidas) y al salir las devuelve, salvo
-- las que tocaste mientras tanto.
-- 1.5.6 (B1): «Limpiar mapa» es de los MAPAS. Lo que solo se ve en el minimapa
-- (`minimapa = true`) no se toca, y una capa de los dos (la recolección) sigue en
-- el minimapa como la elegiste: Capas.Activa(e, "minimapa") no mira el modo limpio.
-- Y el clic es UNA decisión: los ajustes que mueve van como un cambio en lote
-- (ALFA_CAMBIO_MASIVO), que «Lo más usado» no cuenta capa por capa.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pairs, ipairs, pcall, tonumber, tostring, next = type, pairs, ipairs, pcall, tonumber, tostring, next
local sort = table.sort

local ID = "mundo"
local Capas = {}
M.Capas = Capas

local MAPA = "Interface\\AddOns\\Alfa\\Media\\Map\\icon-"
local UI = "Interface\\AddOns\\Alfa\\Media\\UI\\"

local lista, porId, porRuta = {}, {}, {}
local grupos, grupoPorNombre = {}, {}
local porOmision = {} -- llave -> estado inicial de las capas de otros módulos
local reportado = {} -- id -> último estado efectivo dado a alCambiar
local oyentes = {}
local secuencia = 0

-- Ajustes del control de capas (el resto de Mundo los registra Mundo.lua).
N.Fabrica(ID, { capas = porOmision, limpio = false, antes = false, suprimidas = false })

---------------------------------------------------------------------------
-- Grupos
---------------------------------------------------------------------------

local function grupo(nombre, orden)
	local g = grupoPorNombre[nombre]
	if g then return g end
	secuencia = secuencia + 1
	g = { nombre = nombre, orden = orden or (1000 + secuencia), capas = {} }
	grupoPorNombre[nombre] = g
	grupos[#grupos + 1] = g
	sort(grupos, function(a, b) return a.orden < b.orden end)
	return g
end

local G_ESENCIAL = grupo(L["Lo esencial"], 1)
local G_MARCAS = grupo(L["Tus marcadores"], 1.5)
local G_GUIA = grupo(L["Guía"], 2)
local G_MISIONES = grupo(L["Misiones"], 3)
local G_RAROS = grupo(L["Raros y tesoros"], 4)
local G_ENTRADAS = grupo(L["Entradas y salidas"], 4.5)
local G_VIAJE = grupo(L["Viaje y servicios"], 5)
local G_ZONAS = grupo(L["Zonas"], 6)
-- Nombres que otros módulos pueden usar para caer en un grupo de aquí.
local ALIAS = {
	esencial = G_ESENCIAL, marcadores = G_MARCAS, guia = G_GUIA, ["guía"] = G_GUIA, misiones = G_MISIONES,
	raros = G_RAROS, viaje = G_VIAJE, zonas = G_ZONAS, entradas = G_ENTRADAS, ["entradas y salidas"] = G_ENTRADAS,
}

local function agregar(g, e)
	secuencia = secuencia + 1
	e.seq = secuencia
	e.grupo = g
	local cs = g.capas
	cs[#cs + 1] = e
	sort(cs, function(a, b)
		if (a.orden or 0) ~= (b.orden or 0) then return (a.orden or 0) < (b.orden or 0) end
		return a.seq < b.seq
	end)
end

---------------------------------------------------------------------------
-- Valores
---------------------------------------------------------------------------

local function apagado(e)
	if e.apagado ~= nil then return e.apagado end
	return false
end

-- Lo que vale encendida (las zonas sin descubrir guardan "tint" u "on":
-- vuelve el último que tenía).
local function encendido(e)
	if e.ultimo ~= nil then return e.ultimo end
	if type(e.encendido) == "function" then return e.encendido() end
	if e.encendido ~= nil then return e.encendido end
	return true
end

local function limpio() return N.Ajuste(ID .. ".limpio") == true end
Capas.Limpio = limpio

-- 1.5.6 (B1): las capas de otros módulos que solo pintan en el minimapa (las
-- nuevas lo dicen con `minimapa = true` al registrarse).
local SOLO_MINIMAPA = { ["mazmorras.entradas"] = true }
Capas.SOLO_MINIMAPA = SOLO_MINIMAPA

-- ¿El modo limpio la apaga? Ni lo esencial ni lo que solo es del minimapa.
local function limpiable(e) return not e.esencial and not e.minimapa end
Capas.Limpiable = limpiable

local function suprimida(id)
	if not limpio() then return false end
	local s = N.Ajuste(ID .. ".suprimidas")
	return type(s) == "table" and s[id] == true
end

-- La capa existe en este motor (su ajuste tiene valor por omisión).
local function existe(e)
	if e.tipo ~= "ajuste" or e.propia then return true end
	if type(N.AjusteDeFabrica) ~= "function" then return true end
	return N.AjusteDeFabrica(e.ruta) ~= nil
end
Capas.Existe = existe

-- El estado guardado (lo que muestra el interruptor).
function Capas.Valor(e)
	if e.tipo == "ajuste" then
		local v = N.Ajuste(e.ruta)
		if e.leer then return e.leer(v) and true or false end
		return v ~= nil and v ~= false and v ~= apagado(e)
	end
	return N.Ajuste(ID .. ".capas." .. e.llave) ~= false
end

-- El estado que manda: el guardado, salvo lo que el modo limpio apagó.
-- donde = "minimapa" (1.5.6, B1): el modo limpio es de los mapas; en el
-- minimapa manda lo que elegiste.
function Capas.Activa(e, donde)
	if not Capas.Valor(e) then return false end
	if e.tipo == "modulo" and donde ~= "minimapa" and limpiable(e) and suprimida(e.id) then return false end
	return true
end

-- Una capa que depende de otra cosa (la base de misiones, los raros):
-- -> false, por qué
function Capas.Disponible(e)
	if type(e.requiere) ~= "function" then return true end
	local ok, si, porque = pcall(e.requiere)
	if not ok then return true end
	return si and true or false, porque
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------

local pendiente = false
local reportadoGuardada = {} -- 1.5.6 (B1): id -> último estado guardado (tu elección) dado a alCambiar

-- alCambiar(activa, guardada): `activa` cuenta el modo limpio (el mapa); `guardada`
-- es lo que elegiste (1.5.6, B1: lo que un módulo copia en su ajuste y lo que ve su
-- minimapa: antes copiaba `activa` y «Limpiar mapa» le dejaba su ajuste en false).
local function avisarModulo(e)
	if e.tipo ~= "modulo" or not e.alCambiar then return end
	local act, guardada = Capas.Activa(e), Capas.Valor(e)
	if reportado[e.id] == act and reportadoGuardada[e.id] == guardada then return end
	reportado[e.id], reportadoGuardada[e.id] = act, guardada
	local ok, err = pcall(e.alCambiar, act, guardada)
	if not ok then N.Error(err) end
end

local function vaciar()
	pendiente = false
	for _, e in ipairs(lista) do avisarModulo(e) end
	for i = 1, #oyentes do
		local ok, err = pcall(oyentes[i])
		if not ok then N.Error(err) end
	end
end

-- Todo lo que cambió en este cuadro se avisa una vez, en el siguiente.
local function avisar()
	if pendiente then return end
	pendiente = true
	if type(N.Despues) == "function" then N.Despues(0, vaciar) else vaciar() end
end
Capas.Avisar = avisar

-- fn() cuando cambia cualquier capa, el modo limpio o la lista.
function Capas.AlCambiar(fn)
	if type(fn) == "function" then oyentes[#oyentes + 1] = fn end
end

---------------------------------------------------------------------------
-- Cambiar
---------------------------------------------------------------------------

local function copiaSin(t, clave)
	if type(t) ~= "table" then return false end
	local out = {}
	for k, v in pairs(t) do if k ~= clave then out[k] = v end end
	return next(out) and out or false
end

-- mundo.suprimidas: id -> true (el modo limpio la apagó) | false (la
-- encendiste tú durante el modo limpio: se respeta aunque el módulo se
-- vuelva a registrar tras un /reload).
local function marcarSuprimida(id, valor)
	local s = N.Ajuste(ID .. ".suprimidas")
	local out = {}
	if type(s) == "table" then for k, v in pairs(s) do out[k] = v end end
	out[id] = valor
	N.PonerAjuste(ID .. ".suprimidas", out)
end

-- 1.7.9 (39): las capas que prendes o apagas tú (el panel, la página Mundo, la leyenda, el menú del mapa del
-- juego), en N.Uso («mapa», «capa · id» con si/no). Lo que pide otro módulo (API.*) no cuenta.
local porModulo = 0
local function anotarCapa(id, on)
	if porModulo > 0 or not (N.Uso and N.Uso.Anotar) then return end
	N.Intentar("uso.capa", N.Uso.Anotar, "mapa", "capa · " .. tostring(id), on and "si" or "no")
end
local function deModulo(fn, ...)
	porModulo = porModulo + 1
	local ok, r = N.Intentar("mundo.capaDeModulo", fn, ...)
	porModulo = porModulo - 1
	return ok and r or false
end

function Capas.Poner(e, on)
	if type(e) == "string" then e = porId[e] end
	if type(e) ~= "table" then return false end
	on = on and true or false
	anotarCapa(e.id, on)
	if e.tipo == "ajuste" then
		-- Tocarla en modo limpio la saca de lo que se devolverá al salir.
		local antes = N.Ajuste(ID .. ".antes")
		if type(antes) == "table" and antes[e.ruta] ~= nil then N.PonerAjuste(ID .. ".antes", copiaSin(antes, e.ruta)) end
		local ahora = N.Ajuste(e.ruta)
		if not on and e.leer and e.leer(ahora) then e.ultimo = ahora end
		N.PonerAjuste(e.ruta, on and encendido(e) or apagado(e))
	else
		if limpio() then marcarSuprimida(e.id, false) end
		N.PonerAjuste(ID .. ".capas." .. e.llave, on)
	end
	avisar()
	return true
end

function Capas.Alternar(e)
	if type(e) == "string" then e = porId[e] end
	if type(e) ~= "table" then return false end
	return Capas.Poner(e, not Capas.Valor(e))
end

-- 1.5.6 (B1): «Limpiar mapa» mueve muchos ajustes de un clic: van en lote
-- (ALFA_CAMBIO_MASIVO, con la clave que de verdad decidiste), así «Lo más usado»
-- (Alfa_Bienvenida/Usados.lua) no los anota uno por uno.
local function enLote(si)
	if type(N.Emitir) ~= "function" then return end
	local ok, err = pcall(N.Emitir, "ALFA_CAMBIO_MASIVO", si, ID .. ".limpio")
	if not ok then N.Error(err) end
end

local ponerLimpio
-- Modo limpio: apaga lo que no es esencial y recuerda cómo estaba.
function Capas.PonerLimpio(on)
	on = on and true or false
	if on == limpio() then return end
	anotarCapa("limpio", on)
	enLote(true)
	local ok, err = pcall(ponerLimpio, on)
	enLote(false)
	if not ok then N.Error(err) end
	avisar()
end

ponerLimpio = function(on)
	if on then
		local antes, sup = {}, {}
		for _, e in ipairs(lista) do
			if limpiable(e) and existe(e) and Capas.Valor(e) then
				if e.tipo == "ajuste" then
					antes[e.ruta] = N.Ajuste(e.ruta)
				else
					sup[e.id] = true
				end
			end
		end
		N.PonerAjuste(ID .. ".antes", next(antes) and antes or false)
		N.PonerAjuste(ID .. ".suprimidas", next(sup) and sup or false)
		N.PonerAjuste(ID .. ".limpio", true)
		for ruta in pairs(antes) do
			local e = porRuta[ruta]
			N.PonerAjuste(ruta, e and apagado(e) or false)
		end
	else
		local antes = N.Ajuste(ID .. ".antes")
		N.PonerAjuste(ID .. ".limpio", false)
		N.PonerAjuste(ID .. ".antes", false)
		N.PonerAjuste(ID .. ".suprimidas", false)
		if type(antes) == "table" then
			for ruta, v in pairs(antes) do
				local e = porRuta[ruta]
				-- Solo lo que sigue apagado: lo que encendiste a mano se queda.
				if N.Ajuste(ruta) == (e and apagado(e) or false) then N.PonerAjuste(ruta, v) end
			end
		end
	end
end

function Capas.AlternarLimpio() Capas.PonerLimpio(not limpio()) end

-- Cuántas capas apagó el modo limpio (para el texto de los botones).
function Capas.CuantasOcultas()
	if not limpio() then return 0 end
	local n = 0
	local antes, sup = N.Ajuste(ID .. ".antes"), N.Ajuste(ID .. ".suprimidas")
	if type(antes) == "table" then
		for ruta in pairs(antes) do
			local e = porRuta[ruta]
			if not e or limpiable(e) then n = n + 1 end
		end
	end
	if type(sup) == "table" then
		for id, v in pairs(sup) do
			local e = porId[id]
			if v == true and (not e or limpiable(e)) then n = n + 1 end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- Lectura
---------------------------------------------------------------------------

function Capas.PorId(id) return porId[id] end

-- Las capas de otros módulos, en orden de registro.
local modulos = {}
function Capas.Modulos()
	for i = #modulos, 1, -1 do modulos[i] = nil end
	for _, e in ipairs(lista) do if e.tipo == "modulo" then modulos[#modulos + 1] = e end end
	return modulos
end

-- Sube cada vez que se registra una capa (las páginas se rearman).
Capas.version = 0

-- La ruta de ajustes de una capa (para marcar las que no están como vienen).
function Capas.Ruta(e)
	if e.tipo == "ajuste" then return e.ruta end
	return ID .. ".capas." .. e.llave
end

-- Cómo viene la capa de fábrica.
function Capas.PorOmision(e)
	if e.tipo == "ajuste" then
		local d = type(N.AjusteDeFabrica) == "function" and N.AjusteDeFabrica(e.ruta)
		if e.leer then return e.leer(d) and true or false end
		return d ~= nil and d ~= false and d ~= apagado(e)
	end
	return porOmision[e.llave] ~= false
end

-- Los grupos con sus capas existentes: { { nombre, capas = { e, ... } }, ... }
function Capas.Grupos()
	local out = {}
	for _, g in ipairs(grupos) do
		local cs = {}
		for _, e in ipairs(g.capas) do
			if existe(e) then cs[#cs + 1] = e end
		end
		if #cs > 0 then out[#out + 1] = { nombre = g.nombre, capas = cs } end
	end
	return out
end

---------------------------------------------------------------------------
-- Las capas del motor y las del mapa de Alfa
---------------------------------------------------------------------------

local function motor(g, id, ruta, nombre, ayuda, icono, color, extra)
	local e = { id = id, tipo = "ajuste", ruta = ruta, nombre = nombre, ayuda = ayuda, icono = icono, color = color }
	if extra then for k, v in pairs(extra) do e[k] = v end end
	lista[#lista + 1] = e
	porId[id] = e
	porRuta[ruta] = e
	agregar(g, e)
	return e
end

local function ajuste(ruta) return function() return N.Ajuste(ruta) and true or false end end
local function conBase() return ajuste("qol.questDB")() , L["Necesita la base de misiones (página Misiones)."] end
local function conRaros() return ajuste("rares.enabled")(), L["Los raros están apagados (página Descubrimiento)."] end

-- Lo esencial: siempre se queda en modo limpio.
motor(G_ESENCIAL, "esencial.grupo", ID .. ".grupo", L["Tu grupo"],
	L["Tus compañeros de grupo y de banda en el mapa de Alfa."], MAPA .. "pin-small", "personName",
	{ esencial = true, propia = true, orden = 1 })
motor(G_ESENCIAL, "guia.mapa", "nav.worldPins", L["Siguiente paso de la guía"],
	L["El destino de la flecha, su camino y las otras metas del paso, en el mapa."], MAPA .. "target", "accent",
	{ esencial = true, orden = 2 })

-- Guía
motor(G_GUIA, "guia.ruta", "nav.routeLines", L["Línea de la ruta"],
	L["El camino hasta el destino dibujado en el mapa."], UI .. "icon-goto", "accent", { esencial = true })
motor(G_GUIA, "guia.vuelo", ID .. ".vueloEnMapa", L["Tu vuelo en el mapa"],
	L["Mientras vuelas en grifo, la línea de tu viaje en el mapa de Alfa: por dónde vas y dónde aterrizas."],
	MAPA .. "flightmaster", "success", { esencial = true, propia = true })
motor(G_GUIA, "guia.rastro", ID .. ".rastro", L["Tu camino de hoy"],
	L["Por dónde pasaste hoy en puntitos (tenues los de la mañana) y una huella donde empezaste. Ayer, apenas marcado, y los tramos que la flecha rodea porque te atoraste."],
	UI .. "icon-goto", "accent", { propia = true }) -- 1.3.7c (Rastro.lua)
-- 1.7.9 (mejora 43): dónde caíste hoy, con tu camino del día (Rastro.lua).
motor(G_GUIA, "guia.caidas", ID .. ".caidas", L["Dónde caíste hoy"],
	L["Una calavera tenue donde caíste, con la hora y qué te tumbó. Las de otros días de la semana salen más chicas."],
	MAPA .. "kill", "danger", { propia = true })
motor(G_GUIA, "guia.distancia", ID .. ".distanciaPines", L["La distancia en el cuadro de los pines"],
	L["Al pasar el ratón por un pin del minimapa o de los mapas: a cuántas yardas está y hacia dónde."],
	MAPA .. "pin", "accent", { esencial = true, propia = true }) -- 1.3.7c (DistanciaPines.lua)
motor(G_GUIA, "guia.siguientes", "nav.upcomingPins", L["Pasos que siguen, numerados"],
	L["Un pin pequeño con su número donde te llevan los próximos pasos."], MAPA .. "pin", "accent")
motor(G_GUIA, "guia.minimapa", "nav.minimapPins", L["La guía en el minimapa"],
	L["El destino de la flecha y sus zonas en el minimapa."], MAPA .. "target", "accent", { esencial = true })
motor(G_GUIA, "guia.rutaMinimapa", "nav.minimapRoute", L["Ruta en el minimapa"],
	L["La línea del camino también en el minimapa."], UI .. "icon-goto", "accent",
	{ esencial = true, requiere = function() return N.Ajuste("nav.minimapPins") and true or false, L["Enciende primero la guía en el minimapa."] end })

-- Misiones
-- 1.7.9 (mejora 40): una sola capa para quien te da misiones, con el color de dificultad de la que
-- era «Misiones por color» (MisionesColor.lua da el índice, MisionesMapa.lua la pinta).
motor(G_MISIONES, "misiones.disponibles", "qol.availableQuests", L["Misiones que puedes aceptar"],
	L["Quien te da misiones que ya puedes tomar, del color de lo difícil que son: verde fácil, amarillo buena, naranja difícil y rojo peligrosa."],
	MAPA .. "quest-available", "quest", { requiere = conBase })
motor(G_MISIONES, "misiones.entregas", "qol.turnInMarkers", L["Dónde entregar"],
	L["Un signo de interrogación sobre quien recibe una misión ya lista."], MAPA .. "quest-turnin", "quest", { requiere = conBase })
motor(G_MISIONES, "misiones.objetivos", "qol.mapObjectives", L["Objetivos de tus misiones"],
	L["Zonas de enemigos, objetos y lugares de las misiones de tu registro."], MAPA .. "kill", "quest", { requiere = conBase })
motor(G_MISIONES, "misiones.minimapa", "qol.minimapObjectives", L["Misiones en el minimapa"],
	L["Los mismos marcadores de misiones en el minimapa."], MAPA .. "quest-available", "textDim", { requiere = conBase, minimapa = true })

-- (1.3.8-1.7.8: «Misiones por color» era otra capa; desde la 1.7.9 es el color de la de arriba)

-- Raros y tesoros
-- (1.7.9, mejora 41: «Raros en el mapa» se fundió en «Raros de tu zona», abajo: pintaban lo mismo)
motor(G_RAROS, "raros.tesoros", "rares.worldTreasures", L["Tesoros en el mapa"],
	L["Cada cofre o tesoro conocido."], MAPA .. "treasure", "quest", { requiere = conRaros })
motor(G_RAROS, "raros.minimapa", "rares.minimapRares", L["Raros en el minimapa"],
	L["Los raros también en el minimapa."], MAPA .. "rare", "textDim", { requiere = conRaros, minimapa = true })
motor(G_RAROS, "raros.tesorosMinimapa", "rares.minimapTreasures", L["Tesoros en el minimapa"],
	L["Los tesoros también en el minimapa."], MAPA .. "treasure", "textDim", { requiere = conRaros, minimapa = true })

-- 1.3.0: los élites y raros peligrosos de tu zona (Peligros.lua).
motor(G_RAROS, "raros.peligros", ID .. ".peligros", L["Peligros"],
	L["Los élites y los raros de tu zona que te pueden ganar: en rojo los que te pasan por mucho. Se arman al abrir el mapa de Alfa."],
	MAPA .. "kill", "danger", { propia = true })
-- 1.5.0 (R54): todos los raros de tu zona, con cada cuánto vuelven (Peligros.lua).
motor(G_RAROS, "raros.zona", ID .. ".raros", L["Raros de tu zona"],
	L["Los raros de tu zona: cada cuánto suelen volver, el que viste hace poco brilla y, si viste caer a uno, cuánto le falta."],
	MAPA .. "rare", "rare", { propia = true })
-- 1.7.9 (mejora 46): los peligros rojos también en el minimapa (Peligros.lua).
motor(G_RAROS, "raros.peligrosMinimapa", ID .. ".peligrosMinimapa", L["Peligros rojos en el minimapa"],
	L["Los élites que te pasan por 3 niveles o más, también en el minimapa: los 5 más cercanos, tenues."],
	MAPA .. "kill", "danger", { propia = true, minimapa = true })

-- Entradas y salidas: mazmorras y barcos (capas del motor, con sus ids de
-- siempre), las salidas de cada zona y los portales (Entradas.lua).
motor(G_ENTRADAS, "viaje.mazmorras", "maps.dungeonPins", L["Entradas de mazmorras"],
	L["Cada entrada de mazmorra y banda con su rango de niveles. Clic: su página; Mayús+clic: la flecha te lleva."],
	MAPA .. "dungeon", "dungeon", { orden = 1 })
motor(G_ENTRADAS, "entradas.salidas", ID .. ".salidas", L["Salidas de zona"],
	L["Por dónde se pasa a otra zona (caminos, pasos, túneles y puertas), con una flecha hacia ella y su rango de niveles. Se ven al acercarte a una zona."],
	MAPA .. "pass", "link", { propia = true, orden = 2,
	  requiere = function()
		local E = M.Entradas
		return (E and E.HayDatos()) and true or false, L["Se arman con los caminos de Alfa, que se cargan solos la primera vez que pides una ruta o abres el mapa de Alfa."]
	  end })
motor(G_ENTRADAS, "entradas.portales", ID .. ".portales", L["Portales"],
	L["Los portales a pie que puedes usar, con a dónde llevan."], MAPA .. "portal", "link", { propia = true, orden = 4 })
motor(G_VIAJE, "viaje.vuelo", "maps.taxiPins", L["Puntos de vuelo"],
	L["Los maestros de vuelo de tu facción y los neutrales: verdes si ya los conoces, ámbar con «?» si te falta descubrirlos. Clic: seguirlo con la flecha."],
	MAPA .. "flightmaster", "success")
-- 1.2.9: los vuelos que te faltan en tu zona (Descubrir.lua).
motor(G_VIAJE, "viaje.vuelosFaltan", ID .. ".vuelosFaltan", L["Vuelos que te faltan"],
	L["Los maestros de vuelo de tu zona que todavía no conoces, resaltados. Clic: la flecha te lleva."],
	MAPA .. "flightmaster", "warning", { propia = true })
motor(G_ENTRADAS, "viaje.barcos", "maps.dockPins", L["Barcos, zepelines y tranvía"],
	L["Muelles y torres de zepelín, con a dónde van."], MAPA .. "boat", "link", { orden = 3 })
motor(G_VIAJE, "viaje.posadas", "maps.innPins", L["Posadas"],
	L["Posaderos; se marca el de tu piedra de hogar."], MAPA .. "inn", "place")
motor(G_VIAJE, "viaje.servicios", "maps.servicePins", L["Servicios"],
	L["Los buzones, el banco, la casa de subastas y los establos de tu zona. Clic: la flecha te lleva."], MAPA .. "mailbox", "npc") -- 1.5.1 (Servicios.lua)
-- 1.4.0 (35, 36): tus entrenadores y tus provisiones en tu zona (Servicios.lua).
motor(G_VIAJE, "viaje.entrenadores", ID .. ".entrenadores", L["Tus entrenadores"],
	L["El entrenador de tu clase y los de tus oficios en tu zona. Clic: la flecha te lleva."],
	MAPA .. "trainer-class", "npc", { propia = true })
motor(G_VIAJE, "viaje.provisiones", ID .. ".provisiones", L["Comida, agua y reparación"],
	L["Quien te vende comida y agua y quien te repara el equipo en tu zona. Clic: la flecha te lleva."],
	MAPA .. "vendor", "place", { propia = true })
motor(G_VIAJE, "viaje.minimapa", "maps.travelMinimap", L["Iconos de viaje en el minimapa"],
	L["Vuelos, barcos y posadas también en el minimapa."], MAPA .. "flightmaster", "textDim", { minimapa = true })
motor(G_VIAJE, "viaje.serviciosMinimapa", "maps.serviceMinimap", L["Servicios en el minimapa"],
	L["Los servicios también en el minimapa."], MAPA .. "mailbox", "textDim",
	{ minimapa = true, requiere = function() return N.Ajuste("maps.servicePins") and true or false, L["Enciende primero los servicios."] end })

-- Zonas
motor(G_ZONAS, "zonas.descubrir", "maps.reveal", L["Zonas sin descubrir"],
	L["Muestra lo que aún no exploras, con un tono más frío para distinguirlo."], UI .. "icon-explore", "accent",
	{ esencial = true, apagado = "off",
	  leer = function(v) return v == "on" or v == "tint" end,
	  encendido = function() return "tint" end })
-- 1.2.9: los rincones de tu zona que no exploras (Descubrir.lua).
motor(G_ZONAS, "zonas.porDescubrir", ID .. ".porDescubrir", L["Por descubrir"],
	L["Los rincones de tu zona que todavía no pisas, con la experiencia que da descubrirlos."],
	UI .. "icon-explore", "accent", { propia = true })
motor(G_ZONAS, "zonas.niveles", "maps.zoneLevels", L["Niveles de zona"],
	L["El rango de niveles de cada zona, con color según tu nivel."], UI .. "icon-level", "quest")
motor(G_ZONAS, "zonas.nombres", ID .. ".nombres", L["Nombres de zona"],
	L["El nombre de cada zona sobre el mapa de Alfa."], UI .. "icon-note", "textDim", { propia = true })
motor(G_ZONAS, "zonas.coordenadas", "maps.coords", L["Coordenadas en el mapa"],
	L["Tu posición y la del cursor bajo el mapa."], UI .. "qol-target", "textDim", { esencial = true })
motor(G_ZONAS, "zonas.coordMinimapa", "maps.minimapCoords", L["Coordenadas en el minimapa"],
	L["Tu posición en la parte de abajo del minimapa."], UI .. "qol-target", "textDim", { esencial = true })

---------------------------------------------------------------------------
-- Capas de otros módulos (contrato en LEEME.md)
---------------------------------------------------------------------------

local function llave(id) return (id:gsub("[^%w]", "_")) end

-- spec = { id, grupo, nombre, icono?, activa? (true), alCambiar?, ayuda?,
--          esencial?, color?, orden? } -> id | nil, error
function Capas.Registrar(spec)
	if type(spec) ~= "table" or type(spec.id) ~= "string" or spec.id == "" then
		return nil, "RegistrarCapa: falta id"
	end
	if type(spec.nombre) ~= "string" or spec.nombre == "" then return nil, "RegistrarCapa: falta nombre" end
	local e = porId[spec.id]
	if e and e.tipo ~= "modulo" then return nil, "RegistrarCapa: id ocupado: " .. spec.id end
	local nuevo = not e
	if nuevo then
		e = { id = spec.id, tipo = "modulo", llave = llave(spec.id) }
		porId[spec.id] = e
		lista[#lista + 1] = e
	end
	e.nombre = spec.nombre
	e.ayuda = type(spec.ayuda) == "string" and spec.ayuda or (type(spec.descripcion) == "string" and spec.descripcion or nil)
	e.icono = (type(spec.icono) == "string" or type(spec.icono) == "number") and spec.icono or nil
	e.color = type(spec.color) == "string" and spec.color or nil
	e.esencial = spec.esencial == true
	-- 1.5.6 (B1): solo del minimapa: el modo limpio (de los mapas) no la apaga.
	e.minimapa = spec.minimapa == true or SOLO_MINIMAPA[spec.id] == true
	e.orden = tonumber(spec.orden)
	e.alCambiar = type(spec.alCambiar) == "function" and spec.alCambiar or nil
	e.pines = type(spec.pines) == "string" and spec.pines or nil
	e.zoom = tonumber(spec.zoom)
	-- El estado de fábrica es el de la primera vez que se registró: muchos
	-- módulos pasan en `activa` su propio ajuste, que es copia del de aquí
	-- (alCambiar), y si cambiara el valor por omisión cambiaría lo guardado.
	local datos = N.Datos(ID)
	if type(datos.fabrica) ~= "table" then datos.fabrica = {} end
	if datos.fabrica[e.llave] == nil then datos.fabrica[e.llave] = spec.activa ~= false end
	porOmision[e.llave] = datos.fabrica[e.llave] ~= false
	Capas.version = Capas.version + 1
	if nuevo then
		local nombreGrupo = type(spec.grupo) == "string" and spec.grupo ~= "" and spec.grupo or L["Otros"]
		agregar(ALIAS[nombreGrupo:lower()] or grupo(nombreGrupo), e)
		-- Llega en pleno modo limpio por primera vez: también se oculta.
		if limpio() and limpiable(e) and Capas.Valor(e) then
			local sup = N.Ajuste(ID .. ".suprimidas")
			if not (type(sup) == "table" and sup[e.id] ~= nil) then marcarSuprimida(e.id, true) end
		end
	end
	-- La primera vez el módulo oye su estado guardado, en el siguiente cuadro.
	reportado[e.id], reportadoGuardada[e.id] = nil, nil
	avisar()
	return e.id
end

---------------------------------------------------------------------------
-- Cualquier ajuste de una capa que cambie fuera de aquí (la página Mapa,
-- el menú del mapa del juego, /alfa reset) repinta los controles.
---------------------------------------------------------------------------

N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	-- Las zonas sin descubrir recuerdan su último modo encendido ("on" o "tint").
	local e = porRuta[path]
	if e and e.leer then
		local v = N.Ajuste(path)
		if e.leer(v) then e.ultimo = v end
	end
	if path == "" or porRuta[path] or path:sub(1, #ID + 1) == ID .. "." or path == ID
		or path == "maps" or path == "nav" or path == "qol" or path == "rares"
		or path == "qol.questDB" or path == "rares.enabled" then
		avisar()
	end
end)

---------------------------------------------------------------------------
-- AlfaMundo: lo que otros módulos usan (LEEME.md, "Contrato de capas").
-- Si un módulo cargó antes que Mundo y dejó sus capas en
-- AlfaMundo.pendientes = { spec, ... }, se registran ahora.
---------------------------------------------------------------------------

local API = type(AlfaMundo) == "table" and AlfaMundo or {}
AlfaMundo = API
local pendientes = rawget(API, "pendientes")
API.pendientes = nil
API.version = 1

-- -> id | nil, error (el error se devuelve: nunca salta una ventana de
-- error al jugador por un registro mal hecho; 1.5.0: los últimos quedan en
-- AlfaMundo.erroresCapas, para quien hace el módulo)
function API.RegistrarCapa(spec)
	local id, err = Capas.Registrar(spec)
	if not id then
		local e = rawget(API, "erroresCapas") or {}
		API.erroresCapas = e
		if #e >= 10 then table.remove(e, 1) end
		e[#e + 1] = tostring(err)
	end
	return id, err
end

-- El estado que manda (el modo limpio incluido). Una capa que no existe: false.
-- donde = "minimapa" (1.5.6): sin el modo limpio, que es de los mapas.
function API.CapaActiva(id, donde)
	local e = porId[id]
	return e and Capas.Activa(e, donde) or false
end

-- 1.5.6 (B1): lo que elegiste (el interruptor), sin el modo limpio.
function API.CapaGuardada(id)
	local e = porId[id]
	return e and Capas.Valor(e) or false
end

-- 1.5.6 (B1): cambiar tu elección desde la página de otro módulo, como su
-- interruptor en el panel de capas (en modo limpio, prenderla también la deja a la
-- vista en el mapa). Pedir lo que ya elegiste no cambia nada.
function API.GuardarCapa(id, on)
	local e = porId[id]
	if not e then return false end
	on = on and true or false
	if Capas.Valor(e) == on then return true end
	return deModulo(Capas.Poner, e, on)
end

-- Desde otro módulo: pedir el estado que ya manda no cambia nada. Así un
-- módulo que copia en su ajuste lo que oyó en alCambiar y lo devuelve no
-- convierte el modo limpio en una decisión tuya.
function API.ActivarCapa(id, on)
	local e = porId[id]
	if not e then return false end
	on = on and true or false
	if Capas.Activa(e) == on then return true end
	return deModulo(Capas.Poner, e, on)
end
API.PonerCapa = API.ActivarCapa
function API.ModoLimpio() return limpio() end
function API.PonerModoLimpio(on) deModulo(Capas.PonerLimpio, on) end

-- Una copia de la lista: { { id, grupo, nombre, activa, esencial }, ... }
function API.Capas()
	local out = {}
	for _, g in ipairs(Capas.Grupos()) do
		for _, e in ipairs(g.capas) do
			out[#out + 1] = { id = e.id, grupo = g.nombre, nombre = e.nombre, activa = Capas.Activa(e), esencial = e.esencial and true or false }
		end
	end
	return out
end

if type(pendientes) == "table" then
	for _, spec in ipairs(pendientes) do API.RegistrarCapa(spec) end
end

---------------------------------------------------------------------------
-- 1.5.6 (B1), migración 10: lo que «Limpiar mapa» dejó guardado antes de esta
-- versión. La regla, para no tocar nada que apagaste tú:
--  1. Recolección en el minimapa. Un tipo (minería, hierbas, pesca, tesoros)
--     apagado en recoleccion.<tipo> se vuelve a prender solo si las tres cosas
--     dicen que lo apagó el modo limpio: el mapa sigue limpio (mundo.limpio), el
--     tipo está en lo que el modo limpio ocultó (mundo.suprimidas[recoleccion.<tipo>]
--     = true) y tu elección en su capa sigue prendida (mundo.capas.recoleccion_<tipo>).
--     Si lo apagaste tú (en la página Recolección o en las capas), su capa quedó en
--     false o salió de suprimidas: se queda apagado. En el mapa sigue oculto mientras
--     esté limpio (suprimidas no se toca).
--  2. Lo que solo es del minimapa (misiones, raros, tesoros, viajes y servicios en
--     el minimapa) y el modo limpio apagó: si sigue apagado, vuelve a como estaba
--     (mundo.antes) y sale de esa lista; si lo prendiste tú, ya había salido.
--  3. «Lo más usado»: un lote de más de 5 claves con el mismo segundo no es tuyo
--     (nadie cambia 6 ajustes en un segundo). A cada clave se le restan las veces
--     que se repitió el lote (el número que más se repite en él) y la que queda en
--     0 se borra. mundo.limpio, que sí fue tu clic, se queda.
-- Capas.Reparar156(db, usados) -> { recoleccion, minimapa, usados } (cuántas)
---------------------------------------------------------------------------
local TIPOS_RECOLECCION = { "mineria", "hierbas", "pesca", "tesoros" }
local LOTE_USADOS = 5

local function partes(ruta)
	local out = {}
	for p in ruta:gmatch("[^%.]+") do out[#out + 1] = p end
	return out
end

local function leerEn(s, ruta)
	local nodo = s
	local k = partes(ruta)
	for i = 1, #k - 1 do
		nodo = type(nodo) == "table" and nodo[k[i]] or nil
	end
	if type(nodo) ~= "table" then return nil end
	return nodo[k[#k]]
end

local function ponerEn(s, ruta, valor)
	local k = partes(ruta)
	local nodo = s
	for i = 1, #k - 1 do
		if type(nodo[k[i]]) ~= "table" then nodo[k[i]] = {} end
		nodo = nodo[k[i]]
	end
	nodo[k[#k]] = valor
end

local function repararUsados(u)
	if type(u) ~= "table" then return 0 end
	local porT = {}
	for k, x in pairs(u) do
		local t = type(x) == "table" and tonumber(x.t) or nil
		if t then
			local l = porT[t]
			if not l then l = {} porT[t] = l end
			l[#l + 1] = k
		end
	end
	local quitadas = 0
	for _, l in pairs(porT) do
		if #l > LOTE_USADOS then
			local veces, moda, mas = {}, 0, 0
			for _, k in ipairs(l) do
				local n = tonumber(u[k].n) or 0
				veces[n] = (veces[n] or 0) + 1
				if veces[n] > mas or (veces[n] == mas and n > moda) then moda, mas = n, veces[n] end
			end
			for _, k in ipairs(l) do
				if k ~= ID .. ".limpio" then
					local n = (tonumber(u[k].n) or 0) - moda
					if n <= 0 then
						u[k] = nil
						quitadas = quitadas + 1
					else
						u[k].n = n
					end
				end
			end
		end
	end
	return quitadas
end

function Capas.Reparar156(db, usados)
	local hecho = { recoleccion = 0, minimapa = 0, usados = 0 }
	local s = type(db) == "table" and type(db.settings) == "table" and db.settings or nil
	local mundo = s and type(s.mundo) == "table" and s.mundo or nil
	if mundo and mundo.limpio == true then
		local sup = type(mundo.suprimidas) == "table" and mundo.suprimidas or nil
		local capas = type(mundo.capas) == "table" and mundo.capas or {}
		local fab = N.Datos(ID).fabrica
		fab = type(fab) == "table" and fab or {}
		local rec = type(s.recoleccion) == "table" and s.recoleccion or nil
		for _, tipo in ipairs(TIPOS_RECOLECCION) do
			local llaveCapa = "recoleccion_" .. tipo
			local eleccion = capas[llaveCapa]
			if eleccion == nil then eleccion = fab[llaveCapa] ~= false end
			if rec and rec[tipo] == false and sup and sup["recoleccion." .. tipo] == true and eleccion ~= false then
				rec[tipo] = nil -- (de fábrica: prendido)
				hecho.recoleccion = hecho.recoleccion + 1
			end
		end
		-- Las del motor que solo son del minimapa.
		local antes = type(mundo.antes) == "table" and mundo.antes or nil
		if antes then
			for ruta, v in pairs(antes) do
				local e = porRuta[ruta]
				if e and e.minimapa then
					local ahora = leerEn(s, ruta)
					if ahora == nil and type(N.AjusteDeFabrica) == "function" then ahora = N.AjusteDeFabrica(ruta) end
					if ahora == nil then ahora = false end
					if ahora == apagado(e) then
						local fabrica = type(N.AjusteDeFabrica) == "function" and N.AjusteDeFabrica(ruta) or nil
						ponerEn(s, ruta, (v == fabrica) and nil or v)
						hecho.minimapa = hecho.minimapa + 1
					end
					antes[ruta] = nil
				end
			end
			if next(antes) == nil then mundo.antes = nil end -- (de fábrica: false)
		end
		-- Las de otros módulos que solo son del minimapa: ya no se ocultan.
		if sup then
			for id in pairs(SOLO_MINIMAPA) do
				if sup[id] ~= nil then sup[id] = nil end
			end
			for id in pairs(sup) do
				local e = porId[id]
				if e and e.minimapa then sup[id] = nil end
			end
			if next(sup) == nil then mundo.suprimidas = nil end
		end
	end
	hecho.usados = repararUsados(usados)
	return hecho
end

---------------------------------------------------------------------------
-- 1.7.9 (mejoras 40 y 41), migración 15: capas que se volvieron una.
--  * «Misiones que puedes aceptar» (qol.availableQuests, ahora de fábrica prendida) queda
--    prendida si tenías cualquiera de las dos («Misiones por color» venía prendida de fábrica);
--    si tenías las dos apagadas, apagada.
--  * «Raros en el mapa» (rares.worldRares) prendido: «Raros de tu zona» (mundo.raros) queda
--    prendida y rares.worldRares vuelve a su valor de fábrica (sus raros ya salen ahí).
-- Capas.Migrar179(db) -> { misiones = "prendida" | "apagada" | nil, raros = true | nil }
---------------------------------------------------------------------------
function Capas.Migrar179(db)
	local hecho = {}
	local s = type(db) == "table" and type(db.settings) == "table" and db.settings or nil
	if not s then return hecho end
	local qol = type(s.qol) == "table" and s.qol or nil
	local mundo = type(s.mundo) == "table" and s.mundo or nil
	local disp = qol and qol.availableQuests
	local color = mundo and mundo.misionesColor
	if disp == true or color ~= false then
		if qol and qol.availableQuests == false then qol.availableQuests = nil end
		hecho.misiones = "prendida"
	else
		if not qol then qol = {} s.qol = qol end
		qol.availableQuests = false
		hecho.misiones = "apagada"
	end
	local rares = type(s.rares) == "table" and s.rares or nil
	if rares and rares.worldRares == true then
		if mundo and mundo.raros == false then mundo.raros = nil end
		rares.worldRares = nil
		hecho.raros = true
	end
	return hecho
end

if type(N.Migracion) == "function" then
	N.Migracion(15, function(db) Capas.Migrar179(db) end)
	N.Migracion(10, function(db)
		local b = N.Datos("bienvenida")
		Capas.Reparar156(db, type(b) == "table" and b.usados or nil)
	end)
end
