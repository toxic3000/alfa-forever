-- Alfa - Rutas: los hechos de las guías de oficios de Alfa (toxic3000 / La
-- Jauría). GPL-3.0. 1.3.9.
--
-- Lo que no está en otra parte de Alfa y las guías de oficios necesitan:
-- cada oficio, su herramienta, los rangos (tope, habilidad y nivel para
-- aprender el siguiente), de qué cuero sale en cada tramo de Desuello. Las
-- recetas, sus colores, sus reactivos, los instructores y los vendedores
-- salen de los datos de Alfa (AlfaDatos y Alfa_Datos_Objetos, de VMaNGOS y
-- CMaNGOS); los nodos de cada zona, de Recolección (con sus propios datos);
-- los precios, de Comercio. Oficios.lua arma la guía.

local ADDON, M = ...
local D = {}
M.OficiosDatos = D

-- Los cuatro tramos de cada guía (sus secciones).
D.TRAMOS = { { 1, 75 }, { 75, 150 }, { 150, 225 }, { 225, 300 } }

-- Los rangos: tope, desde qué habilidad y nivel se aprenden (el juego clásico).
D.RANGOS = {
	{ tope = 75, desde = 1, nivel = 1, nombre = "Aprendiz" },
	{ tope = 150, desde = 50, nivel = 10, nombre = "Oficial" },
	{ tope = 225, desde = 125, nivel = 20, nombre = "Experto" },
	{ tope = 300, desde = 200, nivel = 35, nombre = "Artesano" },
}

-- tipo: "juntar" (recolección) | "crear" (fabricación).
-- en: su nombre en inglés (la clave de la habilidad en las metas de oficio).
-- vieja: el id de la guía de oficio de Polestar que esta reemplaza (si alguna
-- sigue registrada, la Biblioteca no la repite: Of.Oculta).
-- recurso: el tipo de Recolección (sus nodos); buscar: el hechizo de rastreo.
D.OFICIOS = {
	[186] = { clave = "mineria", en = "Mining", tipo = "juntar", vieja = "forever/professions/mining", recurso = "mineria", buscar = 2580, herramienta = 2901, icono = 2770, forja = true },
	[182] = { clave = "herboristeria", en = "Herbalism", tipo = "juntar", vieja = "forever/professions/herbalism", recurso = "hierbas", buscar = 2383, icono = 2447 },
	[393] = { clave = "desuello", en = "Skinning", tipo = "juntar", vieja = "forever/professions/skinning", herramienta = 7005, icono = 2318 },
	[164] = { clave = "herreria", en = "Blacksmithing", tipo = "crear", vieja = "forever/professions/blacksmithing", herramienta = 5956, icono = 2862, yunque = true },
	[171] = { clave = "alquimia", en = "Alchemy", tipo = "crear", vieja = "forever/professions/alchemy", icono = 118 },
	[197] = { clave = "sastreria", en = "Tailoring", tipo = "crear", vieja = "forever/professions/tailoring", icono = 2996 },
	[165] = { clave = "peleteria", en = "Leatherworking", tipo = "crear", vieja = "forever/professions/leatherworking", icono = 2304 },
	[202] = { clave = "ingenieria", en = "Engineering", tipo = "crear", vieja = "forever/professions/engineering", icono = 4357 },
	[333] = { clave = "encantamiento", en = "Enchanting", tipo = "crear", vieja = "forever/professions/enchanting", icono = 10940 },
	[185] = { clave = "cocina", en = "Cooking", tipo = "crear", vieja = "forever/professions/cooking", icono = 2681, secundario = true },
	[129] = { clave = "auxilios", en = "First Aid", tipo = "crear", vieja = "forever/professions/first-aid", icono = 1251, secundario = true },
	-- 1.5.5 (H3, PL21): Pesca. Se junta en el mundo (tipo "juntar": el Asistente la cuenta como
	-- recolección), pero la arma OficiosPesca.lua (pesca = true): el agua de cada tramo, la caña y
	-- los cebos. La herramienta es la Caña de pescar (6256), la del instructor.
	[356] = { clave = "pesca", en = "Fishing", tipo = "juntar", pesca = true, vieja = "forever/professions/fishing", herramienta = 6256, icono = 6256, secundario = true },
}

-- El orden en el Asistente y en la Biblioteca.
D.ORDEN = { 186, 182, 393, 164, 171, 197, 165, 202, 333, 185, 356, 129 }

-- 1.5.5 (H3): los cebos de pesca y lo que suman a tu Pesca mientras duran (10 minutos en la
-- caña; como Alfa_Pesca/Datos.lua M.CEBOS). Desde qué Pesca se usan y quién los vende salen
-- de los datos de Alfa (AlfaDatos.Objeto(id).rango y sus comerciantes): la guía de Pesca
-- solo sugiere uno que te vende alguien de tu lado.
D.CEBOS = { [6529] = 25, [6530] = 50, [6811] = 50, [6532] = 75, [7307] = 75, [6533] = 100 }
D.CEBO_MINUTOS = 10
-- 1.5.7 (oficios, P8): una sola tabla de cebos. La de Pesca (Alfa_Pesca/Datos.lua, M.CEBOS:
-- bono, desde qué Pesca y cuántos minutos) manda si Pesca la presta (AlfaPesca.Cebos());
-- si no, esta, que dice lo mismo. Antes aquí todos duraban 10 minutos y el Atrayente de
-- peces acuadinámico dura 5: la guía pedía la mitad de los que hacían falta.
D.CEBOS_RESPALDO = {
	[6529] = { bono = 25, pide = 0, min = 10 }, [6530] = { bono = 50, pide = 50, min = 10 },
	[6811] = { bono = 50, pide = 50, min = 10 }, [6532] = { bono = 75, pide = 100, min = 10 },
	[7307] = { bono = 75, pide = 100, min = 10 }, [6533] = { bono = 100, pide = 100, min = 5 },
}
-- -> { [item] = { bono, pide, min } }
function D.Cebos()
	local P = rawget(_G, "AlfaPesca")
	local f = type(P) == "table" and rawget(P, "Cebos")
	if type(f) == "function" then
		local ok, t = pcall(f)
		if ok and type(t) == "table" and next(t) ~= nil then return t end
	end
	return D.CEBOS_RESPALDO
end
-- Cuántos minutos dura un cebo en tu caña.
function D.MinutosCebo(item)
	local c = D.Cebos()[tonumber(item) or 0]
	return type(c) == "table" and tonumber(c.min) or D.CEBO_MINUTOS
end
-- Lo que suma un cebo a tu Pesca (de la tabla de Pesca si la hay).
function D.BonoCebo(item)
	local c = D.Cebos()[tonumber(item) or 0]
	return type(c) == "table" and tonumber(c.bono) or D.CEBOS[tonumber(item) or 0]
end

-- La zona de cada tramo de recolección la elige Recolección
-- (AlfaRecoleccion.Zonas: tu facción, tu nivel, cuántos puntos y su densidad).

-- Desuello: lo que sale de las bestias en cada tramo (itemID).
D.CUEROS = {
	{ 2934, 2318, 783 },
	{ 2318, 2319, 4232 },
	{ 2319, 4234, 4235 },
	{ 4304, 8169, 8170 },
}

-- Cada tramo de recolección se parte donde se aprende un rango (50, 125,
-- 200), además de donde aparece un recurso nuevo: así el instructor sale
-- justo cuando ya puedes subir de rango.
D.CORTES_RANGO = { 50, 125, 200 }

-- Desuello: el nivel más alto de bestia que puedes desollar con tu habilidad
-- (hasta el 10, cualquiera; del 11 al 20, (nivel - 10) x 10; desde el 21,
-- nivel x 5).
function D.NivelDesollar(habilidad)
	habilidad = habilidad or 1
	if habilidad < 100 then return math.max(10, 10 + math.floor(habilidad / 10)) end
	return math.floor(habilidad / 5)
end

-- Las barras: de qué mineral se funden (Minería).
D.FUNDIR = { [2840] = 2770, [3576] = 2771, [2841] = 2840, [2842] = 2775, [3575] = 2772, [3577] = 2776,
	[3859] = 3575, [3860] = 3858, [6037] = 7911, [12359] = 10620, [11371] = 11370 }

-- Las aleaciones: dos barras (o barra y carbón) en una forja.
D.ALEACION = { [2841] = { 2840, 3576 }, [3859] = { 3575, 3857 } }

-- 1.4.3 (Conseguir.lua): cuántas barras da cada fundición cuando no es una
-- (el bronce: una de cobre y una de estaño dan dos). Si Comercio ya leyó la
-- receta del juego, manda lo que dice el juego.
D.RINDE = { [2841] = 2 }

-- La tela: de qué nivel de humanoides sale.
D.TELA = { [2589] = { 5, 20 }, [2592] = { 15, 30 }, [4306] = { 25, 40 }, [4338] = { 35, 50 }, [14047] = { 48, 60 } }

-- 1.3.9 (pedido de Toxic: llegar más rápido y más barato): lo que pesa cada
-- material cuando no hay precio de subasta (OficiosCrear.lua elige la receta
-- más barata por punto). Un material base (mineral, barra, tela, cuero,
-- piedra) pesa 1; lo que venden los proveedores, 0,1; las gemas y lo raro que
-- casi nunca sale, más (una de cada cien vetas o menos).
D.PESO_VENDEDOR = 0.1
D.PESO = {
	[1210] = 3,   -- Gema de las sombras
	[1529] = 3, [1705] = 3, [3864] = 3, -- Jade, Piedra lunar menor, Topacio citrino
	[7909] = 5, [7910] = 5, [7971] = 5, -- Aguamarina, Rubí estrella, Perla negra
	[12799] = 5, [12800] = 5, [12361] = 5, [12364] = 5, -- Ópalo grande, Diamante azur, Zafiro azul, Esmeralda enorme
	[7076] = 4, [7078] = 4, [7080] = 4, [7082] = 4, -- Esencias (tierra, fuego, agua, aire)
	[7077] = 3, [7079] = 3, [7081] = 3, [7075] = 3, -- Corazón de fuego y demás núcleos
	[13468] = 25, -- 1.5.5 (PL9): Loto negro (uno o dos vivos por zona: nunca material de a montones)
}

-- Los cueros, para decir que se desuellan.
D.ES_CUERO = {}
for _, l in ipairs(D.CUEROS) do for _, it in ipairs(l) do D.ES_CUERO[it] = true end end

-- 1.5.7 (oficios, C4): las especializaciones de oficio. Al llegar al rango (Herrería 200,
-- Peletería 225, Ingeniería 200) y al nivel, una cadena de misiones te deja elegir una.
-- Solo ids y cuentas de las bases clásicas (CMaNGOS: quest_template con RequiredSkill y
-- RewSpell; las recetas que la piden, item_template.requiredspell y npc_trainer.ReqAbility;
-- la ranura de lo que crean); los nombres los da el juego (el hechizo de la especialización y
-- la misión). misiones: la primera de la cadena por facción (A, H). Si los datos de Alfa
-- traen las suyas (AlfaDatos.Especializaciones, del equipo de datos), mandan ellas.
D.ESPECIALIZACIONES = {
	[164] = { rango = 200, nivel = 40, opciones = {
		{ clave = "armero", hechizo = 9788, misiones = { A = 5283, H = 5301 }, recetas = 21,
			ranuras = { "cabeza", "pecho", "manos", "piernas" } },
		{ clave = "forjador", hechizo = 9787, misiones = { A = 5284, H = 5302 }, recetas = 8,
			ranuras = { "dosmanos", "arma" } },
	} },
	[165] = { rango = 225, nivel = 40, opciones = {
		{ clave = "dragontina", hechizo = 10656, misiones = { A = 5141, H = 5145 }, recetas = 13,
			ranuras = { "pecho", "piernas", "hombros" } },
		{ clave = "elemental", hechizo = 10658, misiones = { A = 5144, H = 5146 }, recetas = 13,
			ranuras = { "piernas", "hombros", "pecho" } },
		{ clave = "tribal", hechizo = 10660, misiones = { A = 5143, H = 5148 }, recetas = 17,
			ranuras = { "piernas", "pecho", "pies", "manos" } },
	} },
	[202] = { rango = 200, nivel = 30, opciones = {
		{ clave = "gnomo", hechizo = 20219, misiones = { A = 3640, H = 3642 }, recetas = 4, ranuras = { "artilugios" } },
		{ clave = "goblin", hechizo = 20222, misiones = { A = 3638, H = 3638 }, recetas = 2, ranuras = { "artilugios" } },
	} },
}
-- El nombre de cada una si el juego aún no da el del hechizo (en tu idioma, por la clave).
D.NOMBRE_ESPECIALIZACION = {
	armero = "Armero", forjador = "Forjador de armas", dragontina = "Peletería de escamas de dragón",
	elemental = "Peletería elemental", tribal = "Peletería tribal", gnomo = "Ingeniero gnómico", goblin = "Ingeniero goblin",
}
-- Cómo se dice cada ranura en la tarjeta.
D.RANURA_TEXTO = {
	cabeza = "cabeza", pecho = "pecho", manos = "manos", piernas = "piernas", hombros = "hombros", pies = "pies",
	arma = "armas de una mano", dosmanos = "armas de dos manos", artilugios = "artilugios y abalorios",
}
