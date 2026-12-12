-- Alfa - Base: los ajustes de Alfa en AlfaDB.settings (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Fabrica(seccion, t)            los valores de fábrica de una sección ("bolsas", {...})
--   N.Ajuste(ruta) -> valor          "bolsas.orden": lo guardado, o el de fábrica
--   N.AjusteDeFabrica(ruta) -> valor
--   N.AjusteLibre(seccion, ...)       ajustes que de fábrica no tienen nada guardado: dónde
--                                    pusiste una ventana, el orden que elegiste (1.7.2, 45).
--                                    nil = «en su lugar de siempre»
--   N.AjustesLibres() -> { ruta, ... }   para que «Restablecer todos los ajustes» también los regrese
--   N.PonerAjuste(ruta, valor)       guarda y avisa SETTING_CHANGED(ruta, valor de ahora)
--   N.RestablecerAjustes(seccion)    olvida lo guardado de una sección (nil: todas)
--   N.BaseAjustes() -> AlfaDB        (la crea si el juego la devolvió en nil)
--   N.CuentaNueva() / N.PersonajeNuevo()   sin AlfaDB / AlfaCharDB guardada al cargar
--   B.AntesDePoner(fn)               fn(ruta, valor, como) antes de cada cambio:
--                                    como = "poner" (N.PonerAjuste) o "restablecer"
--                                    (N.RestablecerAjustes; ruta = la sección o nil).
--                                    Si fn devuelve true, r, el cambio lo hizo fn a
--                                    su modo y la llamada devuelve r.
--
-- Lo igual a fábrica NO se guarda (se borra): así un valor de fábrica nuevo
-- llega a quien nunca tocó el ajuste, y el archivo guardado queda chico. Los
-- valores no se copian: una tabla que da N.Ajuste es de solo lectura (para
-- cambiarla, N.PonerAjuste con una tabla nueva). Es el mismo registro que usa
-- el motor (el puente le da ns.Get/Set/RegisterDefaults/...).
--
-- AlfaDB puede llegar en nil tras un reinicio en frío: nada guarda una
-- referencia, todo pasa por N.BaseAjustes(). Si un archivo lee un ajuste antes
-- de que el juego cargue lo guardado, la tabla que se hizo entonces se recuerda
-- (hecha): seguir con ella al cargar quiere decir que la cuenta es nueva.

local B = AlfaBase
local type, pairs, pcall, select = type, pairs, pcall, select

local fabrica = {}
local partes = {} -- "ui.scale" -> { "ui", "scale" }

local function claves(ruta)
	local k = partes[ruta]
	if not k then
		k = {}
		for parte in ruta:gmatch("[^.]+") do k[#k + 1] = parte end
		partes[ruta] = k
	end
	return k
end

local function buscar(raiz, k)
	local nodo = raiz
	for i = 1, #k do
		if type(nodo) ~= "table" then return nil end
		nodo = nodo[k[i]]
	end
	return nodo
end

local hecha

local function base()
	-- (sin lo guardado todavía: una nueva, y se recuerda que se hizo aquí)
	if type(AlfaDB) ~= "table" then
		hecha = { schema = 1 }
		AlfaDB = hecha
	end
	local db = AlfaDB
	db.settings = type(db.settings) == "table" and db.settings or {}
	return db
end
B.BaseAjustes = base

-- Para Ciclo.lua: ¿la AlfaDB de ahora es la que se hizo antes de cargar?
function B.EsLaHecha(db) return hecha ~= nil and db == hecha end

function B.Fabrica(seccion, t)
	local d = fabrica[seccion]
	if not d then
		d = {}
		fabrica[seccion] = d
	end
	for k, v in pairs(t) do d[k] = v end
end

function B.Ajuste(ruta)
	local k = claves(ruta)
	local v = buscar(base().settings, k)
	if v == nil then v = buscar(fabrica, k) end
	return v
end

function B.AjusteDeFabrica(ruta)
	return buscar(fabrica, claves(ruta))
end

local vacios = {}
function B.AjusteLibre(seccion, ...)
	for i = 1, select("#", ...) do vacios[#vacios + 1] = seccion .. "." .. select(i, ...) end
end
function B.AjustesLibres() return vacios end

-- Todo lo de fábrica (tools/fabrica.py lo vuelca): de solo lectura.
function B.Fabricas() return fabrica end

local antes = {}
function B.AntesDePoner(fn)
	if type(fn) == "function" then antes[#antes + 1] = fn end
end

-- -> true, r si un gancho tomó el cambio
local function tomado(ruta, valor, como)
	for i = 1, #antes do
		local ok, tomo, r = pcall(antes[i], ruta, valor, como)
		if not ok then
			B.Error(tomo)
		elseif tomo == true then
			return true, r
		end
	end
	return false
end

function B.PonerAjuste(ruta, valor)
	local tomo, r = tomado(ruta, valor, "poner")
	if tomo then return r end
	local k = claves(ruta)
	local nodo = base().settings
	for i = 1, #k - 1 do
		local parte = k[i]
		if type(nodo[parte]) ~= "table" then nodo[parte] = {} end
		nodo = nodo[parte]
	end
	if valor == buscar(fabrica, k) then valor = nil end
	nodo[k[#k]] = valor
	B.Emitir("SETTING_CHANGED", ruta, B.Ajuste(ruta))
end

function B.RestablecerAjustes(seccion)
	local tomo, r = tomado(seccion, nil, "restablecer")
	if tomo then return r end
	local guardados = base().settings
	if seccion then
		guardados[seccion] = nil
	else
		for k in pairs(guardados) do guardados[k] = nil end
	end
	B.Emitir("SETTING_CHANGED", seccion or "", nil)
end

B.Publicar("Fabrica", "AjusteLibre", "AjustesLibres", "Ajuste", "AjusteDeFabrica", "PonerAjuste", "RestablecerAjustes", "BaseAjustes")
