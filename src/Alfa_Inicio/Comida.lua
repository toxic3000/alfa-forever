-- Alfa - Inicio: comida y agua (toxic3000 / La Jauría). GPL-3.0. -- 1.2.9
--
-- Cuenta lo que llevas para comer y beber (las bolsas, con los objetos que
-- se usan con el hechizo «Comida» o «Bebida», más una lista de los de
-- vendedor y los conjurados por si el juego no lo dice todavía) y avisa
-- cuando se te acaba: una vez al bajar de inicio.comidaMin y otra al
-- quedarte sin nada (nunca en combate). El agua solo cuenta para las clases
-- con maná. Sugiere qué comprar a tu nivel (la comida de vendedor por
-- niveles, Co.NIVELES) y la flecha al vendedor de comida más cercano.
--
--   M.Comida.Contar() -> comida, agua, curar   lo que llevas en las bolsas (1.8.2 (15): «lo que llevas», una sola
--                                          cuenta con tres renglones: curar = pociones de salud, vendas y piedras de salud)
--   M.Comida.NecesitaAgua() -> bool        tu clase usa maná
--   M.Comida.Sugerencia(nivel) -> { comida = id, agua = id, nivel }
--   M.Comida.Nombre(id) -> texto           el nombre del objeto (el del juego si ya lo sabe)
--   M.Comida.Estado() -> { comida, agua, agua?, curar, bajo = { comida = bool, agua = bool } }
--   M.Comida.Bajo() -> bool                ya avisó y sigue bajo (la alerta de Hoy)
--   M.Comida.Revisar(silencio)             vuelve a contar (y avisa si toca)
--   M.Comida.Ir()                          la flecha al vendedor de comida
--   1.8.2 (15): M.Comida.Curar(nivel) -> id   la poción de vendedor de tu nivel
--               M.Comida.DondeCurar(id) -> { nombre, zona, mapa, x, y } | nil   el vendedor más cercano (AlfaDatos)
--               M.Comida.IrCurar()           la flecha a ese vendedor (si no se sabe, «Cómo conseguirlo»)
--               M.Comida.Salida(motivo)      cuenta una salida (otra zona o una mazmorra) y si ibas sin con qué curarte

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local num, texto = M.num, M.texto

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local floor = math.floor

local Co = {}
M.Comida = Co

-- La comida y el agua de vendedor, por el nivel que piden.
Co.NIVELES = {
	{ nivel = 1, pan = 4540, carne = 117, agua = 159 },
	{ nivel = 5, pan = 4541, carne = 2287, agua = 1179 },
	{ nivel = 15, pan = 4542, carne = 3770, agua = 1205 },
	{ nivel = 25, pan = 4544, carne = 3771, agua = 1708 },
	{ nivel = 35, pan = 4601, carne = 4599, agua = 1645 },
	{ nivel = 45, pan = 8950, carne = 8952, agua = 8766 },
}

-- Por si el juego todavía no tiene el nombre (la primera vez que lo pides).
local NOMBRES = {
	[4540] = L["Pedazo de pan duro"], [4541] = L["Pan recién horneado"], [4542] = L["Pan de maíz húmedo"],
	[4544] = L["Pan de especias de Mulgore"], [4601] = L["Pan de plátano suave"], [8950] = L["Pastel de cerezas casero"],
	[117] = L["Cecina dura"], [2287] = L["Pierna de carne"], [3770] = L["Chuleta de cordero"],
	[3771] = L["Pata de jabalí salvaje"], [4599] = L["Filete de jamón curado"], [8952] = L["Codorniz asada"],
	[159] = L["Agua de manantial refrescante"], [1179] = L["Leche helada"], [1205] = L["Jugo de melón"],
	[1708] = L["Néctar dulce"], [1645] = L["Jugo de baya lunar"], [8766] = L["Rocío de gloria de la mañana"],
}

-- Lo que se sabe sin preguntarle al juego: "agua" o "comida".
local CONOCIDOS = {}
for _, f in ipairs(Co.NIVELES) do
	CONOCIDOS[f.pan], CONOCIDOS[f.carne], CONOCIDOS[f.agua] = "comida", "comida", "agua"
end
for _, id in ipairs({ 5350, 2288, 2136, 3772, 8077, 8078, 8079 }) do CONOCIDOS[id] = "agua" end -- agua conjurada
for _, id in ipairs({ 5349, 1113, 1114, 1487, 8075, 8076, -- pan conjurado
	2070, 414, 422, 1707, 3927, 8932, 787, 4592, 4593, 4594, 8957, 4536, 4537, 4538, 4539, 4602, 8953,
	4604, 4605, 4606, 4607, 4608, 8948 }) do CONOCIDOS[id] = "comida" end
-- 1.8.2 (15): para curarte (sin cocinar ni beber): pociones de salud, vendas y piedras de salud del brujo. Las de
-- Forever que no están aquí se reconocen por su hechizo («Primeros auxilios» y las pociones de curación).
Co.CURAR = {
	pociones = { 118, 858, 929, 1710, 3928, 13446, 18839, 17349, 17348, 2456, 18253 },
	vendas = { 1251, 2581, 3530, 3531, 6450, 6451, 8544, 8545, 14529, 14530, 19066, 19067, 19068, 19307,
		20065, 20066, 20067, 20232, 20234, 20235, 20237, 20243, 20244, 23684 },
	piedras = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 },
}
for _, l in pairs(Co.CURAR) do for _, id in ipairs(l) do CONOCIDOS[id] = "curar" end end
-- Las pociones que venden los comerciantes, por el nivel que piden.
Co.CURAR_NIVELES = { { nivel = 1, id = 858 }, { nivel = 12, id = 929 }, { nivel = 21, id = 1710 }, { nivel = 35, id = 3928 },
	{ nivel = 45, id = 13446 } }
Co.CURAR_MIN = 2 -- con menos, «Listo para salir» lo dice
Co.CONOCIDOS = CONOCIDOS

local MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true, HUNTER = true }

local function on(clave) return N.Get("inicio", clave) and true or false end
local function combate() return InCombatLockdown and InCombatLockdown() and true or false end
local function nivel() return num(UnitLevel and UnitLevel("player")) or 1 end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d, e = pcall(fn, ...)
	if ok then return a, b, c, d, e end
	return nil
end

-- 1.3.1: lo de los objetos, primero con C_Item (el de Forever) y el global
-- viejo solo de respaldo. Antes, sin el GetItemSpell global, solo contaba la
-- comida de la lista de abajo (la de cocina o de botín no).
local function deItem(nombre)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI[nombre]
	if type(f) == "function" then return f end
	f = rawget(_G, nombre)
	return type(f) == "function" and f or nil
end

---------------------------------------------------------------------------
-- Qué es comida y qué es agua
---------------------------------------------------------------------------

local function nombreHechizo(id)
	local CS = rawget(_G, "C_Spell")
	local n = CS and CS.GetSpellName and llamar(CS.GetSpellName, id)
	if not n and GetSpellInfo then n = llamar(GetSpellInfo, id) end
	return texto(n)
end

local hechizos -- { [nombre] = "comida" | "agua" | "curar" }
-- 1.8.2 (15): Primeros auxilios (las vendas) y los hechizos de las pociones de curación.
local HECHIZOS_CURAR = { 746, 439, 440, 441, 2024, 4042, 17534 }
local function porHechizo()
	if hechizos then return hechizos end
	local h = {}
	local comida, bebida = nombreHechizo(433), nombreHechizo(430)
	if comida then h[comida] = "comida" end
	if bebida then h[bebida] = "agua" end
	for _, id in ipairs(HECHIZOS_CURAR) do
		local n = nombreHechizo(id)
		if n and not h[n] then h[n] = "curar" end
	end
	if next(h) then hechizos = h end
	return h
end

local tipos = {} -- id -> "comida" | "agua" | false
function Co.Tipo(id)
	id = num(id)
	if not id then return nil end
	if CONOCIDOS[id] then return CONOCIDOS[id] end
	local t = tipos[id]
	if t ~= nil then return t or nil end
	local f = deItem("GetItemSpell")
	if not f then return nil end
	local n = texto((llamar(f, id)))
	if not n then return nil end -- aún no lo sabe: se vuelve a preguntar después
	-- Sin los nombres de «Comida» y «Bebida» todavía, no se anota que no lo es.
	local h = porHechizo()
	if not next(h) then return nil end
	t = h[n] or false
	tipos[id] = t
	return t or nil
end

function Co.NecesitaAgua()
	if UnitPowerMax then
		local mx = num(llamar(UnitPowerMax, "player", 0))
		if mx ~= nil then return mx > 0 end
	end
	-- 1.4.3: «local _, x = UnitClass and UnitClass()» solo da el primer valor
	-- (el nombre): la clase salía nil y nadie «necesitaba agua».
	local file
	if UnitClass then file = select(2, UnitClass("player")) end
	return MANA[texto(file) or ""] or false
end

-- 1.8.2 (37): qué tanto cura cada poción y venda (más alto, mejor). Las vendas, por su lugar en la lista de arriba
-- (de lino a tela de las Tierras de la Peste y más allá); las pociones, a mano.
Co.POTENCIA = { [118] = 1, [858] = 2, [2456] = 2, [929] = 3, [1710] = 4, [3928] = 5, [17349] = 5, [18839] = 5.5,
	[13446] = 6, [17348] = 6, [18253] = 6 }
local POT_VENDA = {}
for i, id in ipairs(Co.CURAR.vendas) do POT_VENDA[id] = i end
local POCION = {}
for _, id in ipairs(Co.CURAR.pociones) do POCION[id] = true end
local PIEDRA = {}
for i, id in ipairs(Co.CURAR.piedras) do PIEDRA[id] = i end

-- ¿Se puede usar ya (nivel, clase)? Sin la pregunta del juego, sí.
local function sePuede(id)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI.IsUsableItem or rawget(_G, "IsUsableItem")
	if type(f) ~= "function" then return true end
	local ok, si = pcall(f, id)
	return not ok or N.Leer(si) ~= false
end

-- Lo que llevas, en una sola vuelta por las bolsas: la cuenta de cada tipo y, 1.8.2 (37), con qué curarte mejor
-- (una poción antes que una venda: la poción sirve en la pelea; la venda, no). Lo leen Contar y MejorCurar.
local function escanear()
	local cuenta = { comida = 0, agua = 0, curar = 0 }
	local mejor, rango = nil, -1
	local cada, altura = {}, {} -- (1.9.7) la mejor de cada clase
	local function deSuClase(id)
		local que = POCION[id] and "pocion" or POT_VENDA[id] and "venda" or PIEDRA[id] and "piedra" or nil
		if not que then return end
		local r = que == "pocion" and (Co.POTENCIA[id] or 0) or POT_VENDA[id] or PIEDRA[id]
		if r > (altura[que] or -1) and sePuede(id) then cada[que], altura[que] = id, r end
	end
	local function ver(id, n)
		local t = id and Co.Tipo(id)
		if not t then return end
		cuenta[t] = cuenta[t] + n
		if t == "curar" then deSuClase(id) end
		if t == "curar" and (POCION[id] or POT_VENDA[id]) and sePuede(id) then
			local r = POCION[id] and (100 + (Co.POTENCIA[id] or 0)) or POT_VENDA[id]
			if r > rango then mejor, rango = id, r end
		end
	end
	local C = rawget(_G, "C_Container")
	if C and C.GetContainerNumSlots and C.GetContainerItemInfo then
		for bag = 0, NUM_BAG_SLOTS or 4 do
			local n = N.BolsaCasillas(bag) -- 1.8.4 (extra 1): la lectura de todos
			for slot = 1, n do
				local info = N.BolsaInfo(bag, slot)
				if type(info) == "table" then ver(num(info.itemID), num(info.stackCount) or 1) end
			end
		end
		return cuenta, mejor, cada
	end
	local contar = deItem("GetItemCount")
	if contar then
		for id, t in pairs(CONOCIDOS) do
			local k = num(llamar(contar, id)) or 0
			cuenta[t] = cuenta[t] + k
			if t == "curar" and k > 0 then deSuClase(id) end
			if t == "curar" and k > 0 and (POCION[id] or POT_VENDA[id]) and sePuede(id) then
				local r = POCION[id] and (100 + (Co.POTENCIA[id] or 0)) or POT_VENDA[id]
				if r > rango then mejor, rango = id, r end
			end
		end
	end
	return cuenta, mejor, cada
end

-- Lo que llevas: comida y agua (la que sirve para las dos cuenta en cada una) y, 1.8.2 (15), con qué curarte.
function Co.Contar()
	local cuenta = escanear()
	return cuenta.comida, cuenta.agua, cuenta.curar
end

-- 1.8.2 (37): la mejor poción de vida (o, sin ella, venda) que llevas -> itemID | nil. El botón de curarse del
-- recuadro (Alfa_Comodidades/Botones.lua) lee esto: nada se cuenta dos veces.
function Co.MejorCurar()
	local _, mejor = escanear()
	return mejor
end

-- 1.9.7: la mejor de cada una que llevas y puedes usar -> poción, venda, piedra de salud (ids | nil). La lee
-- Alfa_Combate/VidaBaja.lua: en pelea la venda no sirve y fuera no se gasta una poción.
function Co.ParaCurar()
	local _, _, cada = escanear()
	return cada.pocion, cada.venda, cada.piedra
end

function Co.Sugerencia(lv)
	lv = num(lv) or nivel()
	local f = Co.NIVELES[1]
	for _, x in ipairs(Co.NIVELES) do
		if x.nivel <= lv then f = x end
	end
	return { comida = f.pan, carne = f.carne, agua = f.agua, nivel = f.nivel }
end

function Co.Nombre(id)
	local n = texto((llamar(deItem("GetItemInfo"), id)))
	return n or NOMBRES[id] or ("#" .. tostring(id))
end

-- La flecha al vendedor de comida (o al posadero) más cercano.
function Co.Ir()
	if M.Rec and M.Rec.IrA then M.Rec.IrA("food") end
end

---------------------------------------------------------------------------
-- 1.8.2 (15): con qué curarte
---------------------------------------------------------------------------

function Co.Curar(lv)
	lv = num(lv) or nivel()
	local id = Co.CURAR_NIVELES[1].id
	for _, x in ipairs(Co.CURAR_NIVELES) do if x.nivel <= lv then id = x.id end end
	return id
end

function Co.NombreCurar(id)
	return texto((llamar(deItem("GetItemInfo"), id))) or L["Pociones de salud"]
end

-- El vendedor más cercano de esa poción (de los datos de Alfa; nunca los carga en combate).
function Co.DondeCurar(id)
	local AD = rawget(_G, "AlfaDatos")
	if combate() or type(AD) ~= "table" or not (AD.VendedorCercano and AD.EnMapa) then return nil end
	if AD.Listo and not AD.Listo() and not (AD.Cargar and llamar(AD.Cargar)) then return nil end
	local v = llamar(AD.VendedorCercano, id)
	if type(v) ~= "table" or not (v.c and v.wx and v.wy) then return nil end
	local mapa, x, y = llamar(AD.EnMapa, v.c, v.wx, v.wy, nil, v.zona)
	if not (mapa and x and y) then return nil end
	local CM = rawget(_G, "C_Map")
	local mi = CM and CM.GetMapInfo and llamar(CM.GetMapInfo, mapa)
	local zona = type(mi) == "table" and texto(mi.name) or nil
	local nombre = AD.Nombre and texto((llamar(AD.Nombre, "pnj", v.ref))) or nil
	return { ref = v.ref, nombre = nombre, zona = zona, mapa = mapa, x = x, y = y }
end

function Co.IrCurar()
	local id = Co.Curar()
	local d = Co.DondeCurar(id)
	local V = N.Viaje
	if d and V and V.Destino then
		local ok, si = pcall(V.Destino, d.mapa, d.x, d.y, d.nombre or Co.NombreCurar(id))
		if ok and si ~= false then return true end
	end
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.Conseguir) == "function" then
		N.Intentar("inicio.curar", R.Conseguir, id, Co.CURAR_MIN)
		return true
	end
	return false
end

-- El KPI: cuántas veces saliste (a otra zona o a una mazmorra) sin con qué curarte. Solo se cuenta, en tu PC:
-- N.DatosPersonaje("inicio").salidas = { n, sin, desde, ultima }. Lo lee tools/leer_juego.py.
function Co.Salida(motivo)
	if nivel() < 10 or combate() then return end
	local d = N.DatosPersonaje and N.DatosPersonaje("inicio")
	if type(d) ~= "table" then return end
	local s = type(d.salidas) == "table" and d.salidas or { n = 0, sin = 0, desde = time and time() or 0 }
	d.salidas = s
	local _, _, curar = Co.Contar()
	s.n = (tonumber(s.n) or 0) + 1
	if curar < Co.CURAR_MIN then s.sin = (tonumber(s.sin) or 0) + 1 end
	s.ultima = motivo
end

-- Salir a otra zona (fuera de instancias; la mazmorra la cuenta Listo.lua al entrar).
local ultimaZona
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	if IsInInstance and N.Leer((IsInInstance())) == true then return end
	local CM = rawget(_G, "C_Map")
	local z = CM and CM.GetBestMapForUnit and num(llamar(CM.GetBestMapForUnit, "player")) or nil
	if not z or z == ultimaZona then return end
	local antes = ultimaZona
	ultimaZona = z
	if antes then Co.Salida("zona") end
end)

---------------------------------------------------------------------------
-- El aviso
---------------------------------------------------------------------------

local nivelAviso = { comida = 0, agua = 0 } -- 0 bien, 1 poca, 2 nada (lo último que se dijo)
local conocido = false                      -- la primera cuenta no avisa
local tuvo = {}                             -- comida / agua: alguna vez llevabas bastante (esta sesión)
local estado = { comida = 0, agua = 0, bajo = {} }

local function grado(n, umbral)
	if n <= 0 then return 2 end
	if n <= umbral then return 1 end
	return 0
end

-- "Pan de maíz húmedo" o "Jugo de melón": lo de tu nivel para lo que falta.
function Co.QueComprar(faltan)
	local s = Co.Sugerencia()
	if faltan.comida and faltan.agua then return format(L["%s y %s"], Co.Nombre(s.comida), Co.Nombre(s.agua)) end
	return Co.Nombre(faltan.agua and s.agua or s.comida)
end

local function avisar(faltan, nada, cuantos)
	local titulo
	if faltan.comida and faltan.agua then
		titulo = nada and L["Te quedaste sin comida ni agua"] or L["Te queda poca comida y agua"]
	elseif faltan.agua then
		titulo = nada and L["Te quedaste sin agua"] or L["Te queda poca agua"]
	else
		titulo = nada and L["Te quedaste sin comida"] or L["Te queda poca comida"]
	end
	local txt = format(L["A tu nivel te conviene %s: lo vende el posadero o un vendedor de comida."], Co.QueComprar(faltan))
	if cuantos and cuantos > 0 then txt = (cuantos == 1 and L["Te queda 1."] or format(L["Te quedan %d."], cuantos)) .. " " .. txt end
	K.Aviso({ titulo = titulo, texto = txt, icono = "ic-comercio", tono = "aviso", duracion = 10, sirve = "comida",
		accion = { texto = L["Llévame a comprar"], alClic = Co.Ir } })
end

-- 1.7.2 (36): el aviso que no viste sirve mientras te siga faltando.
N.SirveSi("comida", function()
	local comida, agua = Co.Contar()
	local umbral = tonumber(N.Get("inicio", "comidaMin")) or 5
	return grado(comida, umbral) > 0 or (Co.NecesitaAgua() and grado(agua, umbral) > 0) or false
end)

function Co.Revisar(silencio)
	if combate() then
		N.FueraDeCombate("inicio.comida", function() Co.Revisar(silencio) end)
		return
	end
	local comida, agua, curar = Co.Contar()
	local umbral = tonumber(N.Get("inicio", "comidaMin")) or 5
	local mana = Co.NecesitaAgua()
	estado.comida, estado.agua, estado.mana, estado.curar = comida, agua, mana, curar
	local gc = grado(comida, umbral)
	local ga = mana and grado(agua, umbral) or 0
	local faltan, nada, sube = {}, false, false
	local primera = not conocido
	if gc > nivelAviso.comida then faltan.comida, sube = true, true end
	if ga > nivelAviso.agua then faltan.agua, sube = true, true end
	-- Al avisar de una, la otra también si ya anda baja.
	if sube then
		if gc > 0 then faltan.comida = true end
		if ga > 0 then faltan.agua = true end
		nada = (not faltan.comida or gc == 2) and (not faltan.agua or ga == 2)
	end
	nivelAviso.comida, nivelAviso.agua = gc, ga
	-- La alerta de Hoy solo para lo que sí llevabas (o ya se avisó).
	if gc == 0 then tuvo.comida = true end
	if ga == 0 then tuvo.agua = true end
	if faltan.comida and not primera and not silencio then tuvo.comida = true end
	if faltan.agua and not primera and not silencio then tuvo.agua = true end
	estado.bajo.comida, estado.bajo.agua = gc > 0 and tuvo.comida or false, ga > 0 and tuvo.agua or false
	conocido = true
	if primera or silencio or not sube or not on("comidaAviso") then return end
	if N.Oculto and N.Oculto() then return end
	local cuantos = (faltan.comida and not faltan.agua and comida) or (faltan.agua and not faltan.comida and agua) or nil
	avisar(faltan, nada, cuantos)
	if M.Pagina and M.Pagina.Relayout then M.Pagina.Relayout() end
end

function Co.Estado() return estado end

-- Para el banco: como recién entrando.
function Co.Reiniciar()
	nivelAviso.comida, nivelAviso.agua = 0, 0
	conocido = false
	tuvo = {}
end

-- La alerta de Hoy: solo después de que se te acabó (no a quien nunca lleva).
function Co.Bajo()
	if not on("comidaAviso") then return false end
	return (estado.bajo.comida or estado.bajo.agua) and true or false
end

local pendiente = false
local function pronto()
	if pendiente then return end
	pendiente = true
	N.Despues(2, function()
		pendiente = false
		Co.Revisar()
	end)
end
Co.Pronto = pronto

N.Evento("BAG_UPDATE_DELAYED", pronto)
N.Evento("PLAYER_ENTERING_WORLD", function() N.Despues(5, function() Co.Revisar(true) end) end)
N.Escuchar("SETTING_CHANGED", function(path)
	if path == "inicio.comidaMin" or path == "inicio.comidaAviso" then
		Co.Revisar(true)
		if M.Pagina and M.Pagina.Relayout then M.Pagina.Relayout() end
	end
end)
