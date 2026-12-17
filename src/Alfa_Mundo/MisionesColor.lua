-- Alfa - Mundo: misiones cercanas por color (1.3.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Una capa propia de N.Pines, mundo.misionesColor: quien te da misiones en
-- tu zona que ya puedes tomar, con el color de lo difícil que es para tu
-- nivel, como el registro de misiones del juego:
--   verde: fácil (2 niveles o más por debajo del tuyo, sin ser gris)
--   amarillo: buena (de 2 abajo a 2 arriba)
--   naranja: difícil (3 o 4 arriba)
--   rojo: peligrosa (5 arriba o más)
-- Las grises no salen (no dan experiencia que valga).
--
-- 1.5.0: los datos son los de Alfa (AlfaDatos: VMaNGOS y CMaNGOS, más lo que
-- Alfa aprende de Forever), ya nada del motor. No se cargan al entrar: se
-- piden al abrir el mapa de Alfa con la capa encendida (Marcas.lua,
-- Mc.PrepararDatos), o se usan si ya los cargó otra cosa (ADDON_LOADED de
-- Alfa_Datos). El índice (zona -> misiones que te tocan por raza y clase, sin
-- las de fiesta, con el lugar de quien la da) se arma una vez por sesión, poco
-- a poco (unos ms por cuadro, nunca en combate). Si puedes tomarla ya (nivel,
-- previas, excluyentes, hecha) lo dice AlfaDatos.Elegible, y que no esté en tu
-- registro, el juego (C_QuestLog).
--
--   Mc2.Preparar()  Mc2.Indexar(listo)  Mc2.Lista(zona, nivel[, op]) -> { e, ... }
--   Mc2.Color(nivelMision, nivel) -> "facil" | "buena" | "dificil" | "peligrosa" | nil (gris)
--   Mc2.Refrescar()
--
-- 1.7.9 (mejora 40): UNA sola capa para quien te da misiones. «Misiones que puedes aceptar»
-- (quests.available, MisionesMapa.lua) y esta pintaban lo mismo y cada una armaba su índice.
-- Ahora este índice (el que ya sabía las misiones que Alfa aprende de Forever) es el único y la
-- capa es quests.available, con el color de dificultad de aquí (mundo.misionesColor = pintarla
-- por color; apagado, del color de siempre). Esta ya no publica su capa: Mc2.Refrescar le avisa
-- a MisionesMapa. Mc2.Lista(zona, nivel, { ventana, grises }) le da lo que pide su capa (con
-- grises, las grises salen con color "gris"); cada misión lleva `ref`, quien la da.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, format, floor = type, ipairs, pairs, pcall, tonumber, string.format, math.floor
local sort = table.sort

local Mc2 = {}
M.MisionesColor = Mc2

local CAPA = "mundo.misionesColor"
Mc2.CAPA = CAPA
local PRESUPUESTO_MS = 1 -- (1.5.0: los tres índices del mapa, 3 ms entre todos: el mapa se mueve suave mientras se arman)
local PINES = 60
local CERCA = 1.5 -- % del mapa: dos misiones del mismo PNJ comparten pin

-- Los colores de dificultad del juego (QuestDifficultyColors del Clásico).
Mc2.COLORES = {
	facil = { 0.25, 0.75, 0.25, 1 },
	buena = { 1, 0.82, 0, 1 },
	dificil = { 1, 0.5, 0.25, 1 },
	peligrosa = { 1, 0.1, 0.1, 1 },
	gris = { 0.62, 0.62, 0.62, 1 }, -- 1.7.9 (40): solo con «Mostrar las grises» (qol.lowLevelQuests)
}
local NOMBRE = { facil = "Fácil", buena = "Buena para ti", dificil = "Difícil", peligrosa = "Peligrosa", gris = "Gris para ti" }
local ORDEN = { peligrosa = 1, dificil = 2, buena = 3, facil = 4, gris = 5 }
Mc2.ORDEN = ORDEN

local login = false
local pedido = false -- el mapa de Alfa pidió la capa (no se arma sola al entrar)
local indice   -- zona -> { { q, nivel, x, y }, ... }
local armando  -- { ids, i, porZona, ctx, listo[, zona] }
-- 1.7.9 (integración, carga al entrar): sin el índice entero, el de una sola zona (el minimapa y el
-- mapa del juego cerrado solo piden la tuya): zona -> la lista de esa zona, ya completa.
local parcial = {}

-- 1.7.9 (40): la capa que manda es «Misiones que puedes aceptar» (con su base de misiones).
local function activa() return N.Ajuste("qol.availableQuests") and N.Ajuste("qol.questDB") ~= false and true or false end
Mc2.Activa = activa
local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
-- Los datos de Alfa, si ya están cargados.
local function lista()
	local D = AD()
	if not (D and D.Listo and D.Listo() and D.Cada and D.Mision and D.Lugares and D.Elegible) then return nil end
	return D
end
local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	return (os and os.clock and os.clock() or 0) * 1000
end

local function nivelJugador()
	local n = UnitLevel and UnitLevel("player")
	n = N.Leer(n)
	return tonumber(n) or 1
end

-- El nivel más alto que es gris para ti (el del juego, como el motor).
-- 1.4.7: de AlfaDatos (la misma regla del juego, sin el motor).
local function gris(nivel)
	local AD = rawget(_G, "AlfaDatos")
	if AD and type(AD.NivelGris) == "function" then return AD.NivelGris(nivel) end
	if nivel <= 5 then return 0 end
	if nivel <= 39 then return nivel - 5 - floor(nivel / 10) end
	if nivel <= 59 then return nivel - 1 - floor(nivel / 5) end
	return nivel - 9
end

function Mc2.Color(nm, nivel)
	nm, nivel = tonumber(nm), tonumber(nivel) or nivelJugador()
	if not nm or nm <= 0 then nm = nivel end -- sin nivel: de tu nivel
	if nm <= gris(nivel) then return nil end
	local d = nm - nivel
	if d >= 5 then return "peligrosa" end
	if d >= 3 then return "dificil" end
	if d >= -2 then return "buena" end
	return "facil"
end

function Mc2.NombreColor(c) return c and NOMBRE[c] and L[NOMBRE[c]] or nil end

---------------------------------------------------------------------------
-- El índice
---------------------------------------------------------------------------

-- Tu raza y tu clase (los números del juego): las misiones que no son para ti
-- no entran al índice.
local function jugador()
	local raza = UnitRace and N.LeerNumero((select(3, UnitRace("player"))))
	local clase = UnitClass and N.LeerNumero((select(3, UnitClass("player"))))
	return { raza = raza, clase = clase }
end

local function anotar(D, porZona, q, ctx)
	-- 1.5.0 (basura): la raza y la clase en crudo antes de armar la misión (las de la
	-- otra facción o de otra clase no entran: eran ~3 KB de basura cada una).
	local bit = rawget(_G, "bit")
	if D.Campos and bit then
		local razas, clases = D.Campos("misiones", q, 3, 4)
		if ctx.raza and ctx.raza <= 8 and razas and razas > 0 and bit.band(razas, 2 ^ (ctx.raza - 1)) == 0 then return end
		if ctx.clase and clases and clases > 0 and bit.band(clases, 2 ^ (ctx.clase - 1)) == 0 then return end
	end
	local m = D.Mision(q)
	if not (m and type(m.inicio) == "table" and #m.inicio > 0) then return end
	local ok, eleg = pcall(D.Elegible, q, ctx)
	if not (ok and eleg) then return end
	local Nv = M.Niveles
	local vistos = {}
	for _, ref in ipairs(m.inicio) do
		if not (D.EsDeFiesta and D.EsDeFiesta(ref)) then
			for _, s in ipairs(D.Lugares(ref) or {}) do
				local map, x, y = tonumber(s.map), tonumber(s.x), tonumber(s.y)
				local zona = map and Nv and Nv.ZonaDe and Nv.ZonaDe(map) or map
				if zona and zona ~= map then
					local C = N.Cliente
					if C and C.MundoAMapa and s.c then
						local bien, a, b = pcall(C.MundoAMapa, s.c, s.wx, s.wy, zona)
						x, y = bien and N.LeerNumero(a) or nil, bien and N.LeerNumero(b) or nil
					end
				end
				if zona and x and y and not vistos[zona] then
					vistos[zona] = true
					local l = porZona[zona]
					if not l then l = {} porZona[zona] = l end
					l[#l + 1] = { q = q, nivel = tonumber(m.nivel), x = x, y = y, ref = ref }
				end
			end
		end
	end
end

local function paso() -- (true: otro pedazo en el cuadro siguiente; un número: en esos segundos. N.PorPedazos)
	local b = armando
	if not b then return end
	local D = lista()
	if not D then armando = nil return end
	-- 1.5.0 (rendimiento): solo pinta en un mapa; con los dos cerrados se pausa
	-- y sigue al abrir uno (Indexar). Antes seguía detrás de lo que abrías después.
	-- 1.5.6 (R5): salvo el que se arma en un rato libre (b.libre: Marcas.lua, Mc.PrepararEnLibre).
	if not b.libre and M.MapaAbierto and not M.MapaAbierto() then b.pausado = true return end
	-- 1.7.0: lo que se arma en un rato libre, con el mapa cerrado, espera a la ventana que el jugador abrió y
	-- se está armando (N.Tarea.Cede: la Enciclopedia)
	if b.libre and not (M.MapaAbierto and M.MapaAbierto()) and N.Tarea and N.Tarea.Cede and N.Tarea.Cede() then
		return 0.25
	end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.misionesColor", function() N.PorPedazos(paso) end)
		return
	end
	-- 1.5.0 (rendimiento): el cuadro es de todos (N.Tarea, Reloj.lua): antes cada índice
	-- del mapa tomaba sus 3 ms aparte (tres a la vez: 9 ms más lo demás).
	local Tr = N.Tarea
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or reloj()
	-- 1.5.6 (R5): los ids de las misiones, por partes (AD.PrepararIds), en el primer paso.
	if not b.ids and b.zona then
		-- (las que se toman en esa zona y las que el paquete no ubica: anotar les pone su zona)
		-- 1.8.1 (punto 17): «true», también las que da ahí otro PNJ (antes, solo la zona del primero que la da: la
		-- misión con varios que la dan no salía en el minimapa de la zona del segundo hasta tener el índice entero)
		local ok1, a = N.Intentar("mundo.misionesColor", D.MisionesDeZona, b.zona, true)
		local ok2, s = N.Intentar("mundo.misionesColor", D.MisionesSinZona)
		if ok1 and ok2 and type(a) == "table" and type(s) == "table" then
			local ids, ya = {}, {}
			for _, q in ipairs(a) do if not ya[q] then ya[q] = true ids[#ids + 1] = q end end
			-- (de las que el paquete no ubica casi ninguna tiene lugar: 1 de 423 en el banco. Esas se
			-- miran antes de armarlas: quién la da y si tiene lugar, sin la misión entera)
			b.dudosa = {}
			for _, q in ipairs(s) do if not ya[q] then ya[q] = true ids[#ids + 1] = q b.dudosa[q] = true end end
			b.ids = ids
		else
			b.zona = nil -- (sin esas listas: el índice entero)
		end
	end
	if not b.ids then
		local sigue = function() return (not (Tr and Tr.Sigue) or Tr.Sigue(t0)) and reloj() - t0 < PRESUPUESTO_MS end
		if D.PrepararIds and not D.PrepararIds("misiones", sigue) then
			if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
			return true
		end
		-- (AlfaDatos.Ids: la lista misma, de solo lectura, sin copiarla; si no, una copia)
		local ids = D.Ids and D.Ids("misiones")
		if type(ids) ~= "table" then
			ids = {}
			D.Cada("misiones", function(q) ids[#ids + 1] = q end)
		end
		b.ids = ids
	end
	while b.i <= #b.ids do
		local q = b.ids[b.i]
		local da = b.dudosa and b.dudosa[q] and D.Campos and D.Campos("misiones", q, 5)
		if not (b.dudosa and b.dudosa[q]) or (da and #(D.Lugares(da) or {}) > 0) then
			N.Intentar("mundo.misionesColor", anotar, D, b.porZona, q, b.ctx)
		end
		b.i = b.i + 1
		-- (y nunca más de PRESUPUESTO_MS propios: es un índice de fondo, sin prisa)
		if Tr and Tr.Sigue and not Tr.Sigue(t0) then break end
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
	if b.i > #b.ids then
		if b.zona then
			parcial[b.zona] = b.porZona[b.zona] or {}
		else
			indice = b.porZona
			parcial = {}
		end
		armando = nil
		local fin = b.listo
		Mc2.Refrescar()
		if fin then N.Intentar("mundo.misionesColor", fin) end
	else
		return true
	end
end

-- Arma el índice (una vez por sesión); `listo` al terminar.
-- libre (1.5.6, R5): en un rato libre, con los mapas cerrados (no se pausa).
-- zona (1.7.9, integración): solo esa zona (parcial); sin zona, todas.
function Mc2.Indexar(listo, libre, zona)
	zona = tonumber(zona)
	if indice or (zona and parcial[zona]) then if listo then listo() end return true end
	if armando then
		if libre then armando.libre = true end
		if armando.zona and not zona then
			-- (se pide el entero mientras se arma una zona: sigue como el entero, desde el principio)
			armando.zona, armando.ids, armando.i, armando.porZona = nil, nil, 1, {}
		elseif armando.zona and zona and armando.zona ~= zona then
			-- (otra zona: al terminar esta)
			local antes, l2 = armando.listo, listo
			armando.listo = function() if antes then N.Intentar("mundo.misionesColor", antes) end Mc2.Indexar(l2, libre, zona) end
			return false
		end
		-- (1.7.9: quien pide mientras se arma también se entera al terminar, como en Peligros.lua)
		if listo then
			local antes = armando.listo
			armando.listo = antes and function() N.Intentar("mundo.misionesColor", antes) listo() end or listo
		end
		if armando.pausado then armando.pausado = nil N.PorPedazos(paso) end
		return false
	end
	local D = lista()
	if not D then return false end
	-- (los ids se leen en el primer paso, por partes)
	armando = { i = 1, porZona = {}, ctx = jugador(), listo = listo, libre = libre and true or nil, zona = zona }
	N.PorPedazos(paso)
	return false
end

-- 1.7.2 (26): la que Alfa aprende jugando (te la ofrecieron, la tomaste) entra al índice ya hecho; antes, hasta /reload.
if N.Aprende and N.Aprende.AlAprender then
	N.Aprende.AlAprender(function(tipo, q)
		local D = tipo == "m" and (indice or next(parcial)) and lista()
		if not D then return end
		local t = indice or parcial
		for _, l in pairs(t) do
			for i = #l, 1, -1 do if l[i].q == q then table.remove(l, i) end end
		end
		if indice then N.Intentar("mundo.misionesColor", anotar, D, indice, q, jugador()) return end
		-- (parcial: solo en las zonas ya completas)
		local tmp = {}
		N.Intentar("mundo.misionesColor", anotar, D, tmp, q, jugador())
		for z, l in pairs(tmp) do
			local dest = parcial[z]
			if dest then for _, e in ipairs(l) do dest[#dest + 1] = e end end
		end
	end)
end

-- (zona, 1.7.9: ¿está lista esa zona? con el índice entero o el suyo)
function Mc2.Listo(zona)
	if indice then return true end
	zona = tonumber(zona)
	return zona ~= nil and parcial[zona] ~= nil
end
function Mc2.Olvidar() indice, armando, parcial = nil, nil, {} end

-- Los datos de Alfa: si no están, se piden (al abrir el mapa de Alfa).
function Mc2.Preparar()
	if not (login and activa()) then return false end
	pedido = true
	if lista() then
		if not indice then Mc2.Indexar() end
		return true
	end
	local D = AD()
	if not (D and type(D.Cargar) == "function") or (InCombatLockdown and InCombatLockdown()) then return false end
	local ok, si = pcall(D.Cargar)
	if ok and si and lista() then Mc2.Indexar() end
	return ok and si and true or false
end

---------------------------------------------------------------------------
-- Las que puedes tomar ya
---------------------------------------------------------------------------

local function hecha(q) return N.Cliente.MisionHecha(q) end -- (1.7.0: y lo que acabas de entregar)

local function enRegistro(q)
	local C = C_QuestLog
	local f = C and C.GetLogIndexForQuestID
	if type(f) == "function" then
		local ok, i = pcall(f, q)
		i = ok and tonumber(N.Leer(i)) or nil
		if i and i > 0 then return true end
	end
	f = C and C.IsOnQuest
	if type(f) == "function" then
		local ok, v = pcall(f, q)
		return ok and N.Si(v)
	end
	return false
end

-- Las de una zona que puedes tomar ya, con su color: { { q, nivel, x, y, color, ref }, ... }
-- (las más difíciles primero; a lo más PINES). op (1.7.9, 40): { ventana = niveles arriba del
-- tuyo que se ven, grises = true (también las grises, color "gris") }: sin tope.
function Mc2.Lista(zona, nivel, op)
	local out = {}
	local D = lista()
	local fuente = zona and (indice and indice[zona] or parcial[tonumber(zona) or 0])
	if not ((indice or fuente) and zona and D) then return out end
	nivel = nivel or nivelJugador()
	local ctx = jugador()
	ctx.nivel, ctx.hecha, ctx.activa = nivel, hecha, enRegistro
	local ventana = type(op) == "table" and tonumber(op.ventana) or nil
	local grises = type(op) == "table" and op.grises and true or false
	for _, e in ipairs(fuente or {}) do
		local nm = tonumber(e.nivel)
		if not (ventana and nm and nm > 0 and nm > nivel + ventana) then
			local ok, puede = pcall(D.Elegible, e.q, ctx)
			if ok and puede and not enRegistro(e.q) then
				local c = Mc2.Color(e.nivel, nivel) or (grises and "gris" or nil)
				if c then out[#out + 1] = { q = e.q, nivel = e.nivel, x = e.x, y = e.y, color = c, ref = e.ref } end
			end
		end
	end
	sort(out, function(a, b)
		if a.color ~= b.color then return ORDEN[a.color] < ORDEN[b.color] end
		return a.q < b.q
	end)
	if not op then for i = #out, PINES + 1, -1 do out[i] = nil end end
	return out
end

---------------------------------------------------------------------------
-- La capa
---------------------------------------------------------------------------

-- El título lo da el juego (o lo aprendido): AlfaDatos.Nombre.
local function titulo(q)
	local D = AD()
	local t = D and D.Nombre and D.Nombre("mision", q) or nil
	-- (1.5.0: nunca «Misión 884»: N.TituloMision lo pide y avisa al llegar)
	if type(t) ~= "string" or N.Secreto(t) or t == "" then t = N.TituloMision and N.TituloMision(q) or L["Una misión"] end
	return t
end

local function pines(zona)
	local out, juntos = {}, {}
	for _, e in ipairs(Mc2.Lista(zona)) do
		-- Varias del mismo PNJ: un pin, con la más difícil (ya van primero).
		local llave
		for _, j in ipairs(juntos) do
			if j.f == e.f and math.abs(j.x - e.x) < CERCA and math.abs(j.y - e.y) < CERCA then llave = j break end
		end
		if llave then
			llave.mas[#llave.mas + 1] = e
		else
			local p = { e = e, mas = {}, x = e.x, y = e.y, f = e.f }
			juntos[#juntos + 1] = p
		end
	end
	for _, j in ipairs(juntos) do
		local e = j.e
		local col = Mc2.COLORES[e.color]
		local todos = { e }
		for _, x in ipairs(j.mas) do todos[#todos + 1] = x end
		out[#out + 1] = {
			map = zona, x = e.x, y = e.y, f = e.f, icon = "map:quest-available", size = 14, color = col, ring = col,
			priority = 5 - ORDEN[e.color], label = titulo(e.q),
			tooltip = function(tip)
				for i, x in ipairs(todos) do
					local r, g, b = Mc2.COLORES[x.color][1], Mc2.COLORES[x.color][2], Mc2.COLORES[x.color][3]
					if i == 1 then tip:SetText(titulo(x.q), r, g, b) else tip:AddLine(titulo(x.q), r, g, b) end
					local nv = tonumber(x.nivel)
					tip:AddLine(nv and nv > 0 and format(L["Nivel %d · %s"], nv, Mc2.NombreColor(x.color)) or Mc2.NombreColor(x.color), 0.8, 0.8, 0.8)
				end
			end,
		}
	end
	return out
end
Mc2.Pines = pines

-- 1.7.9 (40): ya no publica su capa (la de antes se limpia): la pinta MisionesMapa.lua
-- (quests.available) con este índice y estos colores.
function Mc2.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	if Pins.Lista and Pins.Lista(CAPA) then Pins.Limpiar(CAPA) end
	if not activa() then return end
	if not indice then
		if pedido and lista() then Mc2.Indexar() end
		return
	end
	local MM = M.MisionesMapa
	if MM and MM.Vestir then MM.Vestir() end
end

local pendiente = false
local function pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, e = pcall(Mc2.Refrescar)
		if not ok then N.Error(e) end
	end)
end
Mc2.Pronto = pronto

-- Para el banco.
function Mc2.Login() login = true end
function Mc2.Pedido() return pedido end

if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		login = true
		local Lya = rawget(_G, "AlfaLya")
		if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
			pcall(Lya.Ensenar, { id = "mundo.misionesColor", icono = "ic-misiones", modulo = "mundo",
				pregunta = L["¿Qué misiones me quedan bien aquí?"],
				respuesta = L["En el mapa, la capa «Misiones que puedes aceptar» marca a quien te da misiones en tu zona: verde fácil, amarillo buena, naranja difícil y rojo peligrosa para tu nivel."] })
		end
	end)
end

local function luego() if login and activa() and indice then pronto(1) end end
if N.Escuchar then N.Escuchar("ALFA_TITULO_MISION", luego) end -- (llegó un título: las etiquetas se rehacen)
for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP" }) do
	N.Evento(ev, ev == "PLAYER_LEVEL_UP" and N.TrasNivel and N.TrasNivel("mundo.misionesColor", luego) or luego)
end
if N.Escuchar then
	N.Evento("ADDON_LOADED", function(_, nombre)
		if nombre == "Alfa_Datos" and login and pedido and activa() and not indice then N.Despues(1, function() Mc2.Indexar() end) end
	end)
	N.Escuchar("SETTING_CHANGED", function(path)
		if path == "" or path == "mundo" or path == CAPA or path == "qol" or path == "qol.availableQuests" or path == "qol.questDB" then
			if activa() and pedido and not indice then Mc2.Preparar() end
			pronto(0)
		end
	end)
end
