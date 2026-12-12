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
--   Mc2.Preparar()  Mc2.Indexar(listo)  Mc2.Lista(zona, nivel) -> { e, ... }
--   Mc2.Color(nivelMision, nivel) -> "facil" | "buena" | "dificil" | "peligrosa" | nil (gris)
--   Mc2.Refrescar()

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
}
local NOMBRE = { facil = "Fácil", buena = "Buena para ti", dificil = "Difícil", peligrosa = "Peligrosa" }
local ORDEN = { peligrosa = 1, dificil = 2, buena = 3, facil = 4 }

local login = false
local pedido = false -- el mapa de Alfa pidió la capa (no se arma sola al entrar)
local indice   -- zona -> { { q, nivel, x, y }, ... }
local armando  -- { ids, i, porZona, ctx, listo }

local function activa() return N.Ajuste(CAPA) ~= false end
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
					l[#l + 1] = { q = q, nivel = tonumber(m.nivel), x = x, y = y }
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
		pcall(anotar, D, b.porZona, b.ids[b.i], b.ctx)
		b.i = b.i + 1
		-- (y nunca más de PRESUPUESTO_MS propios: es un índice de fondo, sin prisa)
		if Tr and Tr.Sigue and not Tr.Sigue(t0) then break end
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
	if b.i > #b.ids then
		indice = b.porZona
		armando = nil
		local fin = b.listo
		Mc2.Refrescar()
		if fin then pcall(fin) end
	else
		return true
	end
end

-- Arma el índice (una vez por sesión); `listo` al terminar.
-- libre (1.5.6, R5): en un rato libre, con los mapas cerrados (no se pausa).
function Mc2.Indexar(listo, libre)
	if indice then if listo then listo() end return true end
	if armando then
		if libre then armando.libre = true end
		if armando.pausado then armando.pausado = nil N.PorPedazos(paso) end
		return false
	end
	local D = lista()
	if not D then return false end
	-- (los ids se leen en el primer paso, por partes)
	armando = { i = 1, porZona = {}, ctx = jugador(), listo = listo, libre = libre and true or nil }
	N.PorPedazos(paso)
	return false
end

-- 1.7.2 (26): la que Alfa aprende jugando (te la ofrecieron, la tomaste) entra al índice ya hecho; antes, hasta /reload.
if N.Aprende and N.Aprende.AlAprender then
	N.Aprende.AlAprender(function(tipo, q)
		local D = tipo == "m" and indice and lista()
		if not D then return end
		for _, l in pairs(indice) do
			for i = #l, 1, -1 do if l[i].q == q then table.remove(l, i) end end
		end
		pcall(anotar, D, indice, q, jugador())
	end)
end

function Mc2.Listo() return indice ~= nil end
function Mc2.Olvidar() indice, armando = nil, nil end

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

-- Las de una zona que puedes tomar ya, con su color: { { q, nivel, x, y, color }, ... }
-- (las más difíciles primero; a lo más PINES).
function Mc2.Lista(zona, nivel)
	local out = {}
	local D = lista()
	if not (indice and zona and D) then return out end
	nivel = nivel or nivelJugador()
	local ctx = jugador()
	ctx.nivel, ctx.hecha, ctx.activa = nivel, hecha, enRegistro
	for _, e in ipairs(indice[zona] or {}) do
		local ok, puede = pcall(D.Elegible, e.q, ctx)
		if ok and puede and not enRegistro(e.q) then
			local c = Mc2.Color(e.nivel, nivel)
			if c then out[#out + 1] = { q = e.q, nivel = e.nivel, x = e.x, y = e.y, color = c } end
		end
	end
	sort(out, function(a, b)
		if a.color ~= b.color then return ORDEN[a.color] < ORDEN[b.color] end
		return a.q < b.q
	end)
	for i = #out, PINES + 1, -1 do out[i] = nil end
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

function Mc2.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	local zona = M.Descubrir and M.Descubrir.Zona()
	if not (activa() and zona) then Pins.Limpiar(CAPA) return end
	if not indice then
		Pins.Limpiar(CAPA)
		if pedido and lista() then Mc2.Indexar() end
		return
	end
	local l = pines(zona)
	if #l > 0 then
		Pins.Capa(CAPA, l, { mundo = true, minimapa = false })
	else
		Pins.Limpiar(CAPA)
	end
end

local pendiente = false
local function pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, e = pcall(Mc2.Refrescar)
		if not ok and geterrorhandler then geterrorhandler()(e) end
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
				respuesta = L["En el mapa de Alfa, la capa «Misiones por color» marca a quien te da misiones en tu zona: verde fácil, amarillo buena, naranja difícil y rojo peligrosa para tu nivel."] })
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
		if path == "" or path == "mundo" or path == CAPA then
			if activa() and pedido and not indice then Mc2.Preparar() end
			pronto(0)
		end
	end)
end
