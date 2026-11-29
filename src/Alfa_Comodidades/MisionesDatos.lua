-- Alfa - Comodidades: lo que tu registro de misiones pide, a la mano (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- La base de lo que hacía la base de misiones del motor para el jugador (los
-- globos, «¿lo recompras?», «lo pide una misión» al borrar, el nivel junto al
-- título, la cuenta de las misiones con tiempo y la marca de lo nuevo de
-- Forever), escrita de cero con lo de Alfa: tu registro del juego (N.Cliente)
-- y los datos de Alfa (AlfaDatos), nunca el Codex.
--
-- Qué junta (una vez por cambio de tu registro, N.AlDiario; en combate espera
-- a que termine):
--   * por PNJ: a quién hay que matar (objetivos de matar) y quién suelta lo que
--     una misión pide juntar (AlfaDatos.Fuentes del objeto);
--   * por objeto: qué misiones lo piden y cuánto llevas;
--   * por objeto del mundo: lo que hay que usar o abrir, y lo que suelta un
--     objeto que una misión pide;
--   * por nombre, para lo que los datos no conocen (las misiones propias de
--     Forever): el nombre que el juego da al objetivo («Lobo de la bruma»).
-- Los datos de Alfa solo se leen si ya están cargados; si faltan, se piden 5 s
-- después y nunca en combate (un globo jamás carga nada).
--
-- Ajustes de siempre (los mismos del motor, con sus valores de fábrica; solo se
-- registran si nadie los registró): qol.questDB (todo esto), qol.questTooltips,
-- qol.questLevels, qol.questSellWarning, qol.questTimerAlerts y ui.newInForever.
--
-- Mientras el motor siga cargado con su base de misiones (AlfaBase.MotorTiene
-- ("QuestDB")), esto calla: el motor ya lo hace y nada sale dos veces.
--
--   Md.Manda() -> bool                 Alfa (y no el motor) hace estas comodidades
--   Md.Armar()                         vuelve a juntar (el banco; se hace solo)
--   Md.DePnj(npc), Md.DeObjeto(item), Md.DeMundo(obj) -> { entrada, ... } | nil
--   Md.DeNombre(nombre) -> { entrada, ... } | nil
--       entrada = { q, titulo, texto, lleva, pide, hecho, lista, tipo ("matar" |
--                   "juntar" | "usar"), id, suelta (lo suelta / sale de ahí) }
--   Md.Necesita(item) -> { entrada, ... } | nil   lo que aún falta juntar de ese objeto
--   Md.Titulos(item) -> { «título», ... }         las misiones que lo piden (para avisos)
--   Md.Nueva(q) -> bool                ¿Forever agregó esa misión? (no está en las bases)
--   Md.Marca(q) -> " <∞>" | ""         la marca tras el nombre (ui.newInForever)
--   AlfaComodidades.MisionPide(item), AlfaComodidades.MisionNueva(q) y N.MisionNueva(q)

local ADDON, M = ...
local N, L = M.N, M.L

local type, pairs, ipairs, pcall, rawget, tonumber, tostring, format = type, pairs, ipairs, pcall, rawget, tonumber, tostring, string.format
local lower = string.lower

local Md = {}
M.MisionesDatos = Md

---------------------------------------------------------------------------
-- Los ajustes (los del motor, iguales)
---------------------------------------------------------------------------
do
	local QOL = { questDB = true, questTooltips = true, questLevels = true, questSellWarning = true, questTimerAlerts = true }
	local faltan
	for k, v in pairs(QOL) do
		if N.AjusteDeFabrica("qol." .. k) == nil then
			faltan = faltan or {}
			faltan[k] = v
		end
	end
	if faltan then N.Fabrica("qol", faltan) end
	if N.AjusteDeFabrica("ui.newInForever") == nil then N.Fabrica("ui", { newInForever = true }) end
end

local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and rawget(B, "MotorTiene")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, "QuestDB")
	return ok and si == true
end

function Md.Manda()
	return not hayMotor() and N.Ajuste("qol.questDB") ~= false
end

local function AD()
	local d = rawget(_G, "AlfaDatos")
	return type(d) == "table" and d or nil
end
local function datosListos()
	local d = AD()
	return d and type(d.Listo) == "function" and d.Listo() and d or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return a end
	return nil
end

---------------------------------------------------------------------------
-- Lo nuevo de Forever
---------------------------------------------------------------------------
-- Las misiones que trajo Forever no están en las bases clásicas de Alfa; sin
-- los datos cargados, las de número alto (las de Forever empiezan en 30000).
local PRIMERA_FOREVER = 30000
function Md.Nueva(q)
	q = tonumber(q)
	if not q or q <= 0 then return false end
	if q >= PRIMERA_FOREVER then return true end
	local d = datosListos()
	if d and d.Mision then return llamar(d.Mision, q) == nil end
	return false
end

-- El ∞ dorado y tenue (Media/com-infinito.tga, de tools/comodidades_texturas.py):
-- 16x8 en la línea, un poco bajo la altura de las mayúsculas.
local MARCA = "|TInterface\\AddOns\\" .. ADDON .. "\\Media\\com-infinito:8:16:0:0:32:32:0:32:8:24:212:186:110|t"
function Md.Glifo() return MARCA end
function Md.Marca(q)
	if N.Ajuste("ui.newInForever") == false or not Md.Nueva(q) then return "" end
	return " " .. MARCA
end

---------------------------------------------------------------------------
-- Juntar lo que pide tu registro
---------------------------------------------------------------------------
local porPnj, porObjeto, porMundo, porNombre = {}, {}, {}, {}
local pendiente, pedidos = false, false

local function agregar(t, k, e)
	if k == nil then return end
	local l = t[k]
	if not l then l = {} t[k] = l end
	l[#l + 1] = e
end

local function legible(v)
	if v == nil or (N.Secreto and N.Secreto(v)) then return nil end
	return v
end

local function titulo(Cl, q)
	local t = Cl.TituloMision and llamar(Cl.TituloMision, q)
	if type(t) == "string" and t ~= "" then return t end
	return format(L["Misión n.º %d"], q)
end

-- La clase del objetivo del juego que va con cada tipo de los datos.
local CLASE = { [1] = "monster", [2] = "item", [3] = "object" }
local TIPO = { [1] = "matar", [2] = "juntar", [3] = "usar" }
local TIPO_JUEGO = { monster = "matar", item = "juntar", object = "usar" }

-- La k-ésima de esa clase en la lista del juego (los datos y el juego las dan
-- en el mismo orden dentro de cada clase).
local function delJuego(lista, clase, k)
	local n = 0
	for _, o in ipairs(lista) do
		if o.type == clase then
			n = n + 1
			if n == k then return o end
		end
	end
	return nil
end

local function entrada(q, tit, lista, tipo, id, o, cuantos, Cl)
	local e = { q = q, titulo = tit, lista = lista, tipo = tipo, id = id }
	if o then
		local etq = Cl.EtiquetaObjetivo and llamar(Cl.EtiquetaObjetivo, o.text) or ""
		e.texto = etq ~= "" and etq or nil
		e.lleva, e.pide, e.hecho = o.numFulfilled or 0, o.numRequired or 1, o.finished and true or false
	else
		e.pide = cuantos or 1
		e.lleva = (tipo == "juntar" and Cl.CuantosObjetos and llamar(Cl.CuantosObjetos, id)) or 0
		if e.lleva > e.pide then e.lleva = e.pide end
		e.hecho = e.lleva >= e.pide
	end
	if lista then e.hecho = true end
	return e
end

local function deMision(Cl, d, q)
	local tit = titulo(Cl, q)
	local lista = Cl.ListaParaEntregar and llamar(Cl.ListaParaEntregar, q) and true or false
	local juego = Cl.ObjetivosMision and llamar(Cl.ObjetivosMision, q)
	juego = type(juego) == "table" and juego or {}
	local m = d and d.Mision and llamar(d.Mision, q)
	local ob = type(m) == "table" and type(m.objetivos) == "table" and m.objetivos or nil
	local usados = {}
	if ob then
		local cuenta = {}
		for i = 1, #ob - 2, 3 do
			local t, id, n = ob[i], ob[i + 1], tonumber(ob[i + 2]) or 1
			local clase = CLASE[t]
			if clase and type(id) == "number" and id ~= 0 then
				cuenta[t] = (cuenta[t] or 0) + 1
				local o = delJuego(juego, clase, cuenta[t])
				if o then usados[o] = true end
				local e = entrada(q, tit, lista, TIPO[t], id, o, n, Cl)
				if t == 1 then
					agregar(porPnj, id, e)
				elseif t == 2 then
					agregar(porObjeto, id, e)
					-- quién lo suelta y de dónde sale
					local f = d.Fuentes and llamar(d.Fuentes, id)
					if type(f) == "table" then
						local nombre = (Cl.NombreObjeto and llamar(Cl.NombreObjeto, id)) or e.texto
						for _, p in ipairs(f.pnj or {}) do
							if p.id and (p.pct or 0) > 0 then
								agregar(porPnj, p.id, { q = q, titulo = tit, lista = lista, tipo = "juntar", id = id, suelta = true,
									texto = nombre, lleva = e.lleva, pide = e.pide, hecho = e.hecho })
							end
						end
						for _, x in ipairs(f.obj or {}) do
							if x.id then
								agregar(porMundo, x.id, { q = q, titulo = tit, lista = lista, tipo = "juntar", id = id, suelta = true,
									texto = nombre, lleva = e.lleva, pide = e.pide, hecho = e.hecho })
							end
						end
					end
				else
					agregar(porMundo, id < 0 and -id or id, e)
				end
			end
		end
	end
	-- Lo que los datos no conocen: por el nombre que da el juego.
	for _, o in ipairs(juego) do
		local tipo = TIPO_JUEGO[o.type]
		if tipo and not usados[o] then
			local e = entrada(q, tit, lista, tipo, nil, o, nil, Cl)
			if e.texto then
				local clave = lower(e.texto)
				agregar(porNombre, clave, e)
				-- «Lobo de la bruma muerto»: el juego suma una palabra tras el
				-- nombre del bicho (muerto, asesinado, slain...): sin ella también.
				local sin = tipo == "matar" and clave:match("^(.+%S)%s+%S+$")
				if sin then agregar(porNombre, sin, e) end
			end
		end
	end
end

function Md.Armar()
	porPnj, porObjeto, porMundo, porNombre = {}, {}, {}, {}
	pendiente = false
	if not Md.Manda() then return false end
	local Cl = N.Cliente
	if type(Cl) ~= "table" or not Cl.MisionesDelDiario then return false end
	local qs = llamar(Cl.MisionesDelDiario)
	if type(qs) ~= "table" or #qs == 0 then return true end
	local d = datosListos()
	for _, q in ipairs(qs) do pcall(deMision, Cl, d, q) end
	if not d then Md.PedirDatos() end
	N.Emitir("ALFA_MISIONES_DATOS")
	return true
end

-- Los datos, una vez, 5 s después de que hagan falta y fuera de combate.
function Md.PedirDatos()
	if pedidos then return end
	local d = AD()
	if not (d and d.Cargar) then return end
	pedidos = true
	N.Una("comodidades.misionesCargar", 5, function()
		pedidos = false
		local x = AD()
		if not x or enCombate() or not Md.Manda() then return end
		if x.Listo() or x.Cargar() then Md.Armar() end
	end)
end

local function pronto()
	if enCombate() then
		pendiente = true
		return
	end
	Md.Armar()
end

if N.AlDiario then N.AlDiario("comodidades.misionesDatos", pronto) end
N.Evento("PLAYER_REGEN_ENABLED", function() if pendiente then Md.Armar() end end)
N.Evento("PLAYER_ENTERING_WORLD", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.questDB" then pronto() end
end)

function Md.DePnj(npc) return npc and porPnj[npc] or nil end
function Md.DeObjeto(item) return item and porObjeto[item] or nil end
function Md.DeMundo(obj) return obj and porMundo[obj] or nil end
function Md.DeNombre(nombre)
	nombre = legible(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	return porNombre[lower(nombre)]
end

-- Lo que aún falta juntar de un objeto (por su id o, si los datos no lo
-- conocen, por su nombre en el juego).
function Md.Necesita(item)
	item = tonumber(item)
	if not item or not Md.Manda() then return nil end
	local out
	local function mirar(l)
		for _, e in ipairs(l or {}) do
			if e.tipo == "juntar" and not e.hecho and not e.suelta then
				out = out or {}
				out[#out + 1] = e
			end
		end
	end
	mirar(porObjeto[item])
	if not out then
		local Cl = N.Cliente
		local nombre = Cl and Cl.NombreObjeto and llamar(Cl.NombreObjeto, item)
		if type(nombre) == "string" then mirar(Md.DeNombre(nombre)) end
	end
	return out
end

function Md.Titulos(item)
	local out, visto = {}, {}
	for _, e in ipairs(Md.Necesita(item) or {}) do
		if not visto[e.q] then
			visto[e.q] = true
			out[#out + 1] = "«" .. e.titulo .. "»"
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Para los demás
---------------------------------------------------------------------------
local API = rawget(_G, "AlfaComodidades")
if type(API) == "table" then
	API.MisionPide = function(item) return Md.Necesita(item) ~= nil end
	API.MisionNueva = Md.Nueva
	API.MarcaNueva = Md.Marca
end
N.MisionNueva = N.MisionNueva or Md.Nueva
