-- Alfa - Recolección: el catálogo de recursos de Alfa (1.5.0, escrito de cero;
-- toxic3000 / La Jauría, GPL-3.0).
--
-- Qué se recolecta y cómo se llama. Los ids de cada recurso, el nivel de oficio
-- que pide y el objeto que da salen de BaseIndice.lua (tools/nodos.py, desde
-- VMaNGOS y CMaNGOS); los nombres los escribe Alfa aquí, en español, con su
-- inglés en Textos.lua (M.EN) y los demás idiomas por el diccionario de Alfa.
-- Lo que solo tiene WoW Forever no está en las bases: se aprende al
-- recolectarlo (Deteccion.lua: el botín dice qué objeto del juego era; queda
-- como un recurso «aprendido» con el nombre que le da el juego).
--
-- M.GRUPOS[g] = { tipo, clave, ids, niveles, item, es, en, aprendido }
--   tipo     "mineria" | "hierbas" | "pesca" | "tesoros"
--   clave    nombre estable (se guarda en lo que descubres y en el historial)
--   ids      ids de objeto del juego de este recurso
--   niveles  { pide, amarillo, verde, gris } de la habilidad (o nil: no pide oficio)
--   item     el objeto que da (su ícono es el del pin)
--   es, en   su nombre (la clave de texto en español y el inglés)
-- M.porObjeto[id] = g ; M.porClave[clave] = g

local _, M = ...
local N = AlfaNucleo

M.TIPOS = { "mineria", "hierbas", "pesca", "tesoros" }

-- Cada tipo: la línea de habilidad del juego, el hechizo que lo representa y su color en el mapa.
M.TIPO = {
	mineria = { oficio = 186, hechizo = 2575, color = { 0.94, 0.61, 0.33 } },
	hierbas = { oficio = 182, hechizo = 2366, color = { 0.45, 0.85, 0.41 } },
	pesca = { oficio = 356, hechizo = 7620, color = { 0.41, 0.73, 0.99 } },
	tesoros = { hechizo = 3365, color = { 0.99, 0.81, 0.31 } },
}

-- Los colores del juego para la habilidad: naranja hasta 25 puntos por encima de lo
-- que pide, amarillo hasta 50, verde hasta 100 y gris después.
local AMARILLO, VERDE, GRIS = 25, 50, 100
local function niveles(pide)
	if type(pide) ~= "number" or pide <= 0 then return nil end
	return { pide, pide + AMARILLO, pide + VERDE, pide + GRIS }
end
M.Niveles = niveles

-- clave, tipo, nombre en español, en inglés (el nivel y el objeto, de las bases).
local LISTA = {
	{ "copper_vein", "mineria", "Filón de cobre", "Copper Vein" },
	{ "tin_vein", "mineria", "Filón de estaño", "Tin Vein" },
	{ "incendicite_mineral_vein", "mineria", "Filón de incendicita", "Incendicite Mineral Vein" },
	{ "silver_vein", "mineria", "Filón de plata", "Silver Vein" },
	{ "lesser_bloodstone_deposit", "mineria", "Depósito de sangrita inferior", "Lesser Bloodstone Deposit" },
	{ "iron_deposit", "mineria", "Depósito de hierro", "Iron Deposit" },
	{ "indurium_mineral_vein", "mineria", "Filón de indurio", "Indurium Mineral Vein" },
	{ "gold_vein", "mineria", "Filón de oro", "Gold Vein" },
	{ "mithril_deposit", "mineria", "Depósito de mitril", "Mithril Deposit" },
	{ "truesilver_deposit", "mineria", "Depósito de veraplata", "Truesilver Deposit" },
	{ "dark_iron_deposit", "mineria", "Depósito de hierro negro", "Dark Iron Deposit" },
	{ "small_thorium_vein", "mineria", "Filón pequeño de torio", "Small Thorium Vein" },
	{ "hakkari_thorium_vein", "mineria", "Filón de torio de Hakkari", "Hakkari Thorium Vein" },
	{ "rich_thorium_vein", "mineria", "Filón de torio enriquecido", "Rich Thorium Vein" },
	{ "small_obsidian_chunk", "mineria", "Trozo pequeño de obsidiana", "Small Obsidian Chunk" },
	{ "large_obsidian_chunk", "mineria", "Trozo grande de obsidiana", "Large Obsidian Chunk" },

	{ "peacebloom", "hierbas", "Flor de paz", "Peacebloom" },
	{ "silverleaf", "hierbas", "Hojaplata", "Silverleaf" },
	{ "earthroot", "hierbas", "Raíz de tierra", "Earthroot" },
	{ "mageroyal", "hierbas", "Marregal", "Mageroyal" },
	{ "briarthorn", "hierbas", "Brezospina", "Briarthorn" },
	{ "stranglekelp", "hierbas", "Alga estranguladora", "Stranglekelp" },
	{ "bruiseweed", "hierbas", "Hierba cardenal", "Bruiseweed" },
	{ "wild_steelbloom", "hierbas", "Acérita salvaje", "Wild Steelbloom" },
	{ "grave_moss", "hierbas", "Musgo de tumba", "Grave Moss" },
	{ "kingsblood", "hierbas", "Sangrerregia", "Kingsblood" },
	{ "liferoot", "hierbas", "Vidarraíz", "Liferoot" },
	{ "fadeleaf", "hierbas", "Pálida", "Fadeleaf" },
	{ "goldthorn", "hierbas", "Espina de oro", "Goldthorn" },
	{ "khadgars_whisker", "hierbas", "Mostacho de Khadgar", "Khadgar's Whisker" },
	{ "wintersbite", "hierbas", "Invernalia", "Wintersbite" },
	{ "firebloom", "hierbas", "Flor de fuego", "Firebloom" },
	{ "purple_lotus", "hierbas", "Loto cárdeno", "Purple Lotus" },
	{ "arthas_tears", "hierbas", "Lágrimas de Arthas", "Arthas' Tears" },
	{ "sungrass", "hierbas", "Solea", "Sungrass" },
	{ "blindweed", "hierbas", "Carolina", "Blindweed" },
	{ "ghost_mushroom", "hierbas", "Champiñón fantasma", "Ghost Mushroom" },
	{ "gromsblood", "hierbas", "Gromsanguina", "Gromsblood" },
	{ "golden_sansam", "hierbas", "Sansam dorado", "Golden Sansam" },
	{ "dreamfoil", "hierbas", "Hojasueño", "Dreamfoil" },
	{ "mountain_silversage", "hierbas", "Salviargenta de montaña", "Mountain Silversage" },
	{ "plaguebloom", "hierbas", "Flor de plaga", "Plaguebloom" },
	{ "icecap", "hierbas", "Setelo", "Icecap" },
	{ "black_lotus", "hierbas", "Loto negro", "Black Lotus" },

	{ "battered_chest", "tesoros", "Cofre maltrecho", "Battered Chest" },
	{ "solid_chest", "tesoros", "Cofre macizo", "Solid Chest" },
	{ "large_battered_chest", "tesoros", "Cofre maltrecho grande", "Large Battered Chest" },
	{ "large_solid_chest", "tesoros", "Cofre macizo grande", "Large Solid Chest" },
	{ "large_mithril_bound_chest", "tesoros", "Cofre grande reforzado con mitril", "Large Mithril Bound Chest" },
	{ "alliance_strongbox", "tesoros", "Caja fuerte de la Alianza", "Alliance Strongbox" },
	{ "battered_footlocker", "tesoros", "Baúl maltrecho", "Battered Footlocker" },
	{ "waterlogged_footlocker", "tesoros", "Baúl empapado", "Waterlogged Footlocker" },
	{ "dented_footlocker", "tesoros", "Baúl abollado", "Dented Footlocker" },
	{ "mossy_footlocker", "tesoros", "Baúl mohoso", "Mossy Footlocker" },
	{ "scarlet_footlocker", "tesoros", "Baúl Escarlata", "Scarlet Footlocker" },
	{ "giant_clam", "tesoros", "Almeja gigante", "Giant Clam" },
	{ "ungoro_dirt_pile", "tesoros", "Montón de tierra de Un'Goro", "Un'Goro Dirt Pile" },

	{ "fish_pool_debris", "pesca", "Desechos flotantes", "Floating Debris" },
	{ "fish_pool_sagefish", "pesca", "Banco de pez salvia", "Sagefish School" },
	{ "fish_pool_wreckage", "pesca", "Restos flotantes", "Floating Wreckage" },
	{ "fish_pool_oily_blackmouth", "pesca", "Banco de boquerón aceitoso", "Oily Blackmouth School" },
}

M.GRUPOS = {}
M.porObjeto = {}
M.porClave = {}

local function poner(gr)
	local g = #M.GRUPOS + 1
	M.GRUPOS[g] = gr
	M.porClave[gr.clave] = g
	for _, id in ipairs(gr.ids) do
		if not M.porObjeto[id] then M.porObjeto[id] = g end
	end
	return g
end

do
	local porClave = {}
	for oid, clave in pairs(M.RECURSO_ALFA or {}) do
		local t = porClave[clave]
		if not t then t = {} porClave[clave] = t end
		t[#t + 1] = oid
	end
	local NIVEL, OBJETO = M.NIVEL_ALFA or {}, M.OBJETO_ALFA or {}
	for _, r in ipairs(LISTA) do
		local clave, tipo = r[1], r[2]
		local ids = porClave[clave] or {}
		table.sort(ids)
		-- La pesca pide la caña, no un nivel de oficio para cada banco.
		local nv = tipo ~= "tesoros" and tipo ~= "pesca" and niveles(NIVEL[clave]) or nil
		poner({ tipo = tipo, clave = clave, ids = ids, niveles = nv, item = OBJETO[clave], es = r[3], en = r[4] })
	end
end

---------------------------------------------------------------------------
-- Lo aprendido de Forever: un objeto que las bases no traen, recolectado con
-- un hechizo de oficio (o pescado), queda como recurso propio con el nombre
-- que le da el juego. N.Datos("recoleccion").recursos[id] = { t = tipo, n = nombre, i = objeto }
---------------------------------------------------------------------------
local CLAVE_APRENDIDO = "o"
function M.ClaveAprendida(oid) return CLAVE_APRENDIDO .. tostring(oid) end

function M.AgregarAprendido(oid, tipo, nombre, item)
	oid = tonumber(oid)
	if not (oid and M.TIPO[tipo]) or M.porObjeto[oid] then return M.porObjeto[oid or 0] end
	if type(nombre) ~= "string" or nombre == "" or (issecretvalue and issecretvalue(nombre)) then return nil end
	return poner({ tipo = tipo, clave = M.ClaveAprendida(oid), ids = { oid }, item = tonumber(item), es = nombre, en = nombre,
		aprendido = true })
end

-- Lo que se aprendió en otras sesiones vuelve al cargar lo guardado.
if N and N.AlCargar then
	N.AlCargar(function()
		local D = N.Datos and N.Datos("recoleccion")
		local lista = type(D) == "table" and type(D.recursos) == "table" and D.recursos or nil
		for oid, r in pairs(lista or {}) do
			if type(r) == "table" then M.AgregarAprendido(oid, r.t, r.n, r.i) end
		end
	end)
end
