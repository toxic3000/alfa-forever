-- Alfa - Núcleo: lo que midió el juego en cada entrada, guardado (1.5.6, R10). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.5.5 no había un solo número del juego real: /alfa rendimiento decía cuánto
-- tardó Alfa al entrar, pero no se guardaba, y el banco mide distinto de lo que se siente.
-- Aquí, un anillo chico con las últimas MAX entradas (unos 4 KB) en
-- AlfaNucleoDB.medidas.entradas, la más nueva al final:
--   { v (versión), f (fecha), carga (ms: leer los archivos de Alfa), arranque (ms: lo que
--     corre al entrar), mem (KB de Alfa a los 30 s), entrada = { pk, de, c5, c10, c50 } (el
--     perfilador del juego en los primeros 30 s), sesion (s), fin = { pk, de, c5, c10, c50 }
--     (toda la sesión), tarea (ms: el cuadro más cargado del trabajo de fondo de Alfa),
--     1.5.7: memA (los 5 addons de Alfa que más pesan a los 30 s: { [nombre] = KB }),
--     memFin y memFinA (lo mismo al salir: lo que creció en la sesión)
--     1.7.9: memFin es lo vivo (se recoge la basura antes de contar); memBruta = lo que contaba el juego
--     antes de recogerla y memBasura = la diferencia; memL y memLA = la base limpia de la primera pantalla de carga
--     1.5.9 (memoria): serie = la memoria a lo largo de la sesión, { "min;KB;Addon=KB,...", ... } (cada
--     10 min o en una pantalla de carga; solo las SERIES últimas entradas la conservan); tareaDe = el
--     archivo del pedazo de fondo más largo; cargas = { [paquete a pedido] = ms }; tirones = los cuadros
--     más largos por culpa de Alfa, { { ms, de (addon), q (qué corría), s (segundo de la sesión) }, ... } }
--     1.7.1 (L2): tareaP = ms del pedazo de fondo más largo (el de tareaDe; `tarea` es el cuadro entero). Cada
--     tirón dice además qué pasaba en ese cuadro (lo que no hubo, no se guarda): cu = ms que duró el cuadro
--     entero; qm = ms de su causa (q): si es menos de la mitad del tirón, no lo explica; mb = MB que subió (o bajó, la basura recogida) la memoria de todos los addons; con = lo demás de
--     Alfa que tardó 6 ms o más («X 12; Y 8»); otros = los otros addons de Alfa («Rutas 12; Inicio 8»); clic =
--     el botón de Alfa que acababas de tocar; pag = su página; carga = bajo una pantalla de carga; pelea.
--     tironesE = lo mismo, los MAX_ENTRADA más largos de los primeros 30 s
--     1.7.9 (17): mem/memA se cuentan bajo la pantalla de carga de la entrada (ya no a los 30 s: contar por addon cuesta
--     22-30 ms); serieL = la memoria de TODOS los addons (collectgarbage, barato) cada 5 min fuera de pelea,
--     { "min;KB", ... } (no es solo de Alfa: va aparte de serie)
--     1.7.9 (26): cargaA = lo que tardó en cargar cada addon de Alfa antes de entrar, { [nombre corto] = ms }
--     (motor/Alfa/Base/Ciclo.lua); recarga = true si la entrada fue un /reload (se cuenta aparte)
--     1.8.2 (1): cargaA de un paquete a pedido es lo que tardó SU carga; esperaA = { [nombre corto] = ms } lo que se
--     esperó antes de pedirlo (no es de Alfa) y `carga` ya no lo cuenta; cargas (los de ya jugando) son todos los
--     paquetes, también las guías
-- pk = el momento más largo de un addon de Alfa (ms) y de = cuál; c5/c10/c50 = cuántos
-- cuadros pasaron de 5/10/50 ms (C_AddOnProfiler, si el juego lo trae y responde).
--   N.Medidas.Entradas() -> el anillo      N.Medidas.Texto() -> líneas para el chat
--   N.Medidas.Causa(qué, ms)   algo de Alfa tardó ms en este cuadro (un evento, una tarea del reloj, un
--       paquete, un temporizador, un comando, la flecha): si el cuadro acaba siendo un tirón, se guarda con él
--   N.Medidas.Muestra() -> anota la memoria de ahora en la serie (nada en pelea)
--   N.Medidas.Ligera() -> "si" | "no" | nil, "lo que vio"   (1.7.1: ¿fue ligera tu última sesión larga? el punto
--       «ligera.fondo» de /alfa confirmar)
-- /alfa rendimiento las enseña al final (B.AntesDeComando), y tools/ puede leerlas del WTF.

local N = AlfaNucleo
local B = N.Base
local M = {}
N.Medidas = M

local MAX = 10
local ENTRADA_S = 30
local type, tonumber, pairs, ipairs, format, floor = type, tonumber, pairs, ipairs, string.format, math.floor

local function T(s) return type(B) == "table" and type(B.T) == "function" and B.T(s) or s end
local function num(v) return N.LeerNumero(v) end -- (un secreto da nil, nunca el secreto)

function M.Entradas()
	local d = N.Datos("medidas")
	d.entradas = type(d.entradas) == "table" and d.entradas or {}
	return d.entradas
end

-- Los addons de Alfa cargados (nombre).
local function deAlfa()
	local CA = rawget(_G, "C_AddOns")
	local out = {}
	if not (type(CA) == "table" and CA.GetNumAddOns and CA.GetAddOnInfo and CA.IsAddOnLoaded) then return out end
	local ok, n = pcall(CA.GetNumAddOns)
	for i = 1, ok and num(n) or 0 do
		local ok2, nombre = pcall(CA.GetAddOnInfo, i)
		if ok2 and type(nombre) == "string" and (nombre == "Alfa" or nombre:find("^Alfa_")) then
			local ok3, si = pcall(CA.IsAddOnLoaded, nombre)
			if ok3 and si == true then out[#out + 1] = nombre end
		end
	end
	return out
end

-- Lo que dice el perfilador del juego de los addons de Alfa: { pk, de, c5, c10, c50 } | nil.
local METRICAS = { pk = "PeakTime", c5 = "CountTimeOver5Ms", c10 = "CountTimeOver10Ms", c50 = "CountTimeOver50Ms" }
function M.Perfilador()
	local P = rawget(_G, "C_AddOnProfiler")
	local E = rawget(_G, "Enum")
	E = type(E) == "table" and E.AddOnProfilerMetric
	if not (type(P) == "table" and type(P.GetAddOnMetric) == "function" and type(E) == "table") then return nil end
	if type(P.IsEnabled) == "function" then
		local ok, si = pcall(P.IsEnabled)
		if not ok or si ~= true then return nil end
	end
	local r = { pk = 0, c5 = 0, c10 = 0, c50 = 0 }
	local alguno = false
	for _, nombre in ipairs(deAlfa()) do
		for k, metrica in pairs(METRICAS) do
			local id = E[metrica]
			if id ~= nil then
				local ok, v = pcall(P.GetAddOnMetric, nombre, id)
				v = ok and num(v) or nil
				if v then
					alguno = true
					if k == "pk" then
						if v > r.pk then r.pk, r.de = v, nombre end
					else
						r[k] = r[k] + v
					end
				end
			end
		end
	end
	if not alguno then return nil end
	r.pk = floor(r.pk * 10 + 0.5) / 10
	return r
end

-- KB de memoria de los addons de Alfa (pide al juego que la cuente: a los 30 s y al salir).
-- 1.5.7 (H5): también los TOP que más pesan, { [nombre corto] = KB } (para saber cuál
-- crece en una sesión: antes solo el total).
local TOP = 5
-- 1.8.4 (4): la memoria de CADA parte de Alfa en la última cuenta (porAddon) y en la primera de la sesión (baseAddon, la
-- de la entrada): /alfa rendimiento dice cuánto creció cada una desde que entraste, no solo el total. Ya se contaba
-- por addon; solo se guardaba el top 5.
local porAddon, baseAddon
local function memoria()
	if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then return nil end
	pcall(UpdateAddOnMemoryUsage)
	local total, l, todos = 0, {}, {}
	for _, nombre in ipairs(deAlfa()) do
		local ok, kb = pcall(GetAddOnMemoryUsage, nombre)
		kb = ok and num(kb) or 0
		total = total + kb
		if kb > 0 then l[#l + 1] = { nombre, kb } todos[nombre] = kb end
	end
	if total <= 0 then return nil end
	porAddon = todos
	if not baseAddon then
		baseAddon = {}
		for nombre, kb in pairs(todos) do baseAddon[nombre] = kb end
	end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local top = {}
	for i = 1, math.min(TOP, #l) do top[(l[i][1]:gsub("^Alfa_", ""))] = floor(l[i][2]) end
	return floor(total), top
end
M.Memoria = memoria
-- -> { nombre = KB } de la última cuenta, { nombre = KB } de la primera de la sesión | nil, nil
function M.PorAddon() return porAddon, baseAddon end

---------------------------------------------------------------------------
-- 1.5.9 (memoria): los tirones. El perfilador del juego decía «el peor momento de Alfa fue de 259 ms»
-- sin decir cuándo ni por qué. Aquí, en cada cuadro, UNA pregunta barata (lo que gastaron todos los
-- addons en el cuadro anterior); solo si pasó de TIRON ms se mira cuál de Alfa fue y qué corría
-- (M.Causa: lo anotan los eventos, N.Reloj y los paquetes a pedido cuando tardan 6 ms o más).
---------------------------------------------------------------------------
-- 1.7.1 (L2): los de 281 y 308 ms del 09 y el 10 de diciembre salieron sin causa. Ahora cada cuadro guarda sus
-- CAUSAS más largas (no solo una) y el tirón dice también el cuadro, la memoria, el clic y la pantalla de carga.
-- Los de la entrada (hasta medio segundo después de contar la memoria) van aparte, en tironesE: la primera entrada con
-- una versión nueva llegó a 214 ms y tampoco se sabía de qué.
---------------------------------------------------------------------------
local TIRON, MAX_TIRONES, MAX_ENTRADA, CAUSAS = 25, 6, 3, 4
local BASURA_JALON = 8 -- MB que suelta de una vez
local cuadroA, cuadroB = { n = 0, q = {}, ms = {} }, { n = 0, q = {}, ms = {} } -- (este cuadro y el anterior; se reúsan)
local tirones, tironesE, enEntrada = {}, {}, false
M.cuentaTirones, M.peorTiron = 0, 0 -- (1.9.4, 8: todos los de la sesión, no solo los que se guardan; MedidaVersion.lua)
function M.Causa(que, ms)
	ms = num(ms)
	if not ms or ms <= 0 then return end
	local c = cuadroA
	local i = c.n + 1
	if i > CAUSAS then
		if ms <= c.ms[CAUSAS] then return end
		i = CAUSAS
	end
	c.n, c.q[i], c.ms[i] = i, tostring(que), ms
	while i > 1 and c.ms[i] > c.ms[i - 1] do -- (la más larga primero)
		c.q[i], c.q[i - 1], c.ms[i], c.ms[i - 1] = c.q[i - 1], c.q[i], c.ms[i - 1], c.ms[i]
		i = i - 1
	end
end
-- «Alfa_Rutas/Planes.lua:1234» de un renglón de la pila de un temporizador
local function deDonde(pila)
	if type(pila) ~= "string" then return nil end
	local mod, archivo, linea = pila:match("(Alfa[%w_]*)[/\\]([^%]:\"\n]+%.lua)[%]\"]*:(%d+)")
	if not mod then return nil end
	return (mod:gsub("^Alfa_", "")) .. "/" .. (archivo:gsub("\\", "/")) .. ":" .. linea
end
local vigia
local actual, base, t0
-- mas = lo demás de ese cuadro ({ cu, mb, con, otros, clic, pag, carga, pelea })
local function anotarTiron(ms, de, que, mas)
	local s = floor((GetTime and GetTime() or 0) - (t0 or 0) + 0.5)
	local t = { ms = floor(ms + 0.5), de = de, q = que, s = s }
	for k, v in pairs(mas or {}) do t[k] = v end
	if enEntrada then
		tironesE[#tironesE + 1] = t
		table.sort(tironesE, function(a, b) return a.ms > b.ms end)
		tironesE[MAX_ENTRADA + 1] = nil
		if actual then actual.tironesE = tironesE end
		return
	end
	tirones[#tirones + 1] = t
	-- (los que tapó una pantalla de carga, al final: nadie los ve y sacaban de la lista a los que sí)
	table.sort(tirones, function(a, b)
		if (a.carga ~= nil) ~= (b.carga ~= nil) then return a.carga == nil end
		return a.ms > b.ms
	end)
	tirones[MAX_TIRONES + 1] = nil
	if actual then actual.tirones = tirones end
end
M.AnotarTiron = anotarTiron -- (para el banco)

-- El último clic: qué había bajo el ratón (se lee solo si hubo un tirón).
local clicEn, clicT = nil, -1e9
local CLIC_VALE = 1
if N.Evento then
	N.Evento("GLOBAL_MOUSE_DOWN", function()
		if not vigia then return end
		clicT = GetTime and GetTime() or 0
		local l = GetMouseFoci and GetMouseFoci()
		clicEn = type(l) == "table" and l[1] or nil
	end)
end
-- -> el texto del botón de Alfa que acababas de tocar, y su página | nil
local function deBoton(f)
	local clave = N.Uso and N.Uso.Clave and N.Uso.Clave(f) or nil
	local pag, deAlfa
	for _ = 1, 40 do
		if type(f) ~= "table" or (f.IsForbidden and f:IsForbidden()) then break end
		local nombre = f.GetName and f:GetName()
		if type(nombre) == "string" and nombre:sub(1, 4) == "Alfa" then
			deAlfa = true
			clave = clave or nombre
		end
		pag = pag or rawget(f, "alfaPagina")
		f = f.GetParent and f:GetParent() or nil
	end
	if not (deAlfa or pag) then return nil end
	return clave or "?", type(pag) == "string" and pag or nil
end
local function elClic()
	if type(clicEn) ~= "table" or (GetTime and GetTime() or 0) - clicT > CLIC_VALE then return nil end
	return deBoton(clicEn)
end
if type(B) == "table" then -- (1.9.1, 27: ver B.Clic, Base/Eventos.lua)
	B.NombreClic = function(f)
		local ok, clave = pcall(deBoton, f)
		return ok and type(clave) == "string" and "«" .. clave .. "»" or nil
	end
end
-- Las causas de ese cuadro -> la más larga, las demás («X 12; Y 8»), ms de la más larga
local function lasCausas()
	local c = (cuadroA.ms[1] or 0) >= (cuadroB.ms[1] or 0) and cuadroA or cuadroB
	if c.n == 0 then return nil end
	local l = {}
	for i = 2, c.n do l[#l + 1] = format("%s %d", c.q[i], floor(c.ms[i] + 0.5)) end
	return c.q[1], #l > 0 and table.concat(l, "; ") or nil, floor(c.ms[1] + 0.5)
end
local function alEmpezarCuadro()
	cuadroA, cuadroB = cuadroB, cuadroA
	for i = 1, cuadroA.n do cuadroA.q[i], cuadroA.ms[i] = nil, nil end
	cuadroA.n = 0
end
local function memoriaLua()
	local v = type(collectgarbage) == "function" and collectgarbage("count") or nil
	return type(v) == "number" and v or nil
end
local function vigilar()
	local P = rawget(_G, "C_AddOnProfiler")
	local E = rawget(_G, "Enum")
	E = type(E) == "table" and E.AddOnProfilerMetric
	local LAST = type(E) == "table" and E.LastTime
	if vigia or LAST == nil or not (type(P) == "table" and type(P.GetOverallMetric) == "function" and type(P.GetAddOnMetric) == "function") then return end
	if type(P.IsEnabled) == "function" then
		local ok, si = pcall(P.IsEnabled)
		if not ok or si ~= true then return end
	end
	local todos, uno = P.GetOverallMetric, P.GetAddOnMetric
	local cargados, leidos = deAlfa(), 0
	local memAntes = memoriaLua()
	vigia = CreateFrame("Frame")
	-- (lo del cuadro anterior: LAST y `dt` son de él; una resta de memoria y una pregunta por cuadro, sin basura)
	local function revisar(suma, peor, quien, dt, mem)
		local que, con, qm = lasCausas()
		local mas = { con = con, qm = qm }
		if type(dt) == "number" then mas.cu = floor(dt * 1000 + 0.5) end
		local mb = mem and memAntes and (mem - memAntes) / 1024 or 0
		if mb >= 1 or mb <= -1 then mas.mb = floor(mb * 10 + 0.5) / 10 end
		-- (1.9.1, 27: el juego recogió la basura de un jalón y nada de Alfa tardó: esa es la causa)
		if not que and mb <= -BASURA_JALON then que = "el juego recogió la basura" end
		local l = {}
		for i = 1, #cargados do
			local v = cargados[i] ~= quien and num(uno(cargados[i], LAST)) or 0
			if v >= 5 and #l < 3 then l[#l + 1] = format("%s %d", (cargados[i]:gsub("^Alfa_", "")), floor(v + 0.5)) end
		end
		if #l > 0 then mas.otros = table.concat(l, "; ") end
		local ok, clic, pag = pcall(elClic)
		if ok then mas.clic, mas.pag = clic, pag end
		-- (1.9.1, 27: un botón que aún no pasa por N.Clic: al menos se sabe tras cuál)
		if not que and ok and clic then que = "tras tocar «" .. tostring(clic) .. "»" end
		if N.Cargando and N.Cargando() then mas.carga = true end
		if InCombatLockdown and InCombatLockdown() then mas.pelea = true end
		anotarTiron(suma, quien, que, mas)
	end
	vigia:SetScript("OnUpdate", function(self, dt) -- trampa: ok (es quien mide: no se mide a sí mismo)
		local ms = todos(LAST)
		if issecretvalue and issecretvalue(ms) then self:Hide() return end
		local mem = memoriaLua()
		if type(ms) == "number" and ms >= TIRON then
			-- (los paquetes a pedido que cargaron después de empezar a vigilar también cuentan)
			local ahora = GetTime and GetTime() or 0
			if ahora - leidos > 5 then leidos, cargados = ahora, deAlfa() end
			local suma, peor, quien = 0, 0, nil
			for i = 1, #cargados do
				local v = num(uno(cargados[i], LAST)) or 0
				suma = suma + v
				if v > peor then peor, quien = v, cargados[i] end
			end
			if suma >= TIRON * 0.6 then
				-- (los de la entrada y los que tapa una pantalla de carga no se sienten: no cuentan)
				if not enEntrada and not (N.Cargando and N.Cargando()) then
					M.cuentaTirones, M.peorTiron = M.cuentaTirones + 1, math.max(M.peorTiron, suma)
				end
				local ultimo = enEntrada and tironesE[MAX_ENTRADA] or not enEntrada and tirones[MAX_TIRONES]
				if not ultimo or (ultimo.carga and not enEntrada) or suma > ultimo.ms then revisar(suma, peor, quien, dt, mem) end
			end
		end
		memAntes = mem
		alEmpezarCuadro()
	end)
	if type(B) == "table" then
		-- (i = el lugar del oyente en su evento; en un temporizador, la pila de quien lo pidió)
		B.AlLento = function(ev, i, ms)
			if type(i) == "number" then M.Causa(tostring(ev) .. " #" .. i, ms) return end
			local donde = deDonde(i)
			M.Causa(tostring(ev) .. (donde and " " .. donde or (i ~= nil and ev ~= "temporizador" and " " .. tostring(i) or "")), ms)
		end
	end
end
M.Vigilar = vigilar

---------------------------------------------------------------------------
-- 1.7.9 (18): quién de Alfa aparta la memoria. El juego recogió de 31 a 55 MB de basura de un jalón en cuadros con
-- tirones de 35-611 ms, y el reloj medía el tiempo de cada tarea pero nadie cuánta memoria apartaba. Ahora los embudos
-- (los eventos de N.Evento, las tareas del reloj, los temporizadores y los OnUpdate/OnEvent envueltos con N.Medir)
-- suman los KB que aparta cada clave: B.AlApartar(tipo, clave, sub, kb). Solo números en tablas que ya existen (la
-- primera vez de cada clave, una tabla): medir no hace basura. Lo que el juego recoge en medio da una resta negativa:
-- no cuenta (se pierde poco: la cuenta es de lo que más aparta, no exacta).
--   M.Apartado(n) -> { { que = "tarea rutas.planes", kb = 12345 }, ... } las n claves que más apartaron en la sesión
---------------------------------------------------------------------------
local aparta = {} -- tipo -> clave -> sub (0 si no hay) -> KB
-- (revisión 1.7.9, 18: con tope. Varias tareas llevan un id en su clave —«comercio.materiales.<objeto>»,
-- «uso.vistos.<clave>», «rutas.escolta.<misión>»— y cada id dejaba su tabla hasta el /reload. Pasadas TOPE_APARTADO
-- claves de un tipo, se quedan con su nombre la mitad que más apartó y lo demás se suma en «otras»: el total no cambia.)
local TOPE_APARTADO, OTRAS = 250, "\0otras"
M.TOPE_APARTADO = TOPE_APARTADO
local cuantas = {} -- tipo -> claves guardadas
local function podarApartado(tipo, t)
	local l = {}
	for clave, c in pairs(t) do
		if clave ~= OTRAS then
			local s = 0
			for _, kb in pairs(c) do s = s + kb end
			l[#l + 1] = { clave, s }
		end
	end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local otras = t[OTRAS] or {}
	local quedan = floor(TOPE_APARTADO / 2)
	for i = quedan + 1, #l do
		otras[0] = (otras[0] or 0) + l[i][2]
		t[l[i][1]] = nil
	end
	t[OTRAS] = otras
	cuantas[tipo] = math.min(quedan, #l) + 1
end
local function apartar(tipo, clave, sub, kb)
	local t = aparta[tipo]
	if not t then t = {} aparta[tipo] = t end
	if clave == nil then clave = "?" end
	local c = t[clave]
	if not c then
		c = {}
		t[clave] = c
		local n = (cuantas[tipo] or 0) + 1
		cuantas[tipo] = n
		if n > TOPE_APARTADO then
			podarApartado(tipo, t)
			c = t[clave] -- (la nueva, recién llegada, pudo irse a «otras»)
			if not c then c = t[OTRAS] sub = 0 end
		end
	end
	sub = sub or 0
	c[sub] = (c[sub] or 0) + kb
end
M.Apartar = apartar
local function nombreDe(tipo, clave, sub)
	if clave == OTRAS then return (tipo == "tarea" and "tareas" or tostring(tipo)) .. " (otras)" end
	if tipo == "evento" then return tostring(clave) .. " #" .. tostring(sub) end
	if tipo == "temporizador" then return "temporizador " .. (deDonde(clave) or "?") end
	if tipo == "tarea" then return "tarea " .. tostring(clave) end
	return tostring(clave) -- (script: ya trae «OnUpdate archivo:línea»)
end
function M.Apartado(n)
	local l = {}
	for tipo, t in pairs(aparta) do
		for clave, c in pairs(t) do
			for sub, kb in pairs(c) do l[#l + 1] = { tipo, clave, sub, kb } end
		end
	end
	table.sort(l, function(a, b) return a[4] > b[4] end)
	local out = {}
	for i = 1, math.min(n or 5, #l) do
		local x = l[i]
		out[i] = { que = nombreDe(x[1], x[2], x[3] ~= 0 and x[3] or nil), kb = floor(x[4] + 0.5) }
	end
	return out
end
function M.OlvidarApartado() aparta, cuantas = {}, {} end -- (para el banco)
-- (desde que cargó Alfa: así se ve también lo de la entrada)
if type(B) == "table" then B.AlApartar = apartar end
-- Las líneas de /alfa rendimiento: las 5 que más apartaron en esta sesión
local function lineaApartado(l)
	local partes = {}
	for i, x in ipairs(l) do partes[i] = format("%s %.1f MB", x.que, x.kb / 1024) end
	return table.concat(partes, " · ")
end

---------------------------------------------------------------------------
-- 1.5.9 (memoria): la memoria a lo largo de la sesión. Contar la memoria le cuesta al juego (recorre
-- la de todos los addons): a los 30 s, luego en cada pantalla de carga (ahí no se nota; a lo más una
-- cada 5 min) y, si contarla salió barata, cada 10 min fuera de pelea.
-- 1.7.9 (17): contarla por addon costó 22-30 ms en tu juego, así que la de cada 10 min nunca corría (una sesión de horas
-- tenía 2 puntos). Ahora, por addon, solo bajo una pantalla de carga (la de la entrada también) y al salir; jugando, cada
-- CADA_LIGERA s fuera de pelea, el total barato de todos los addons (collectgarbage: no recorre nada) en serieL.
---------------------------------------------------------------------------
local CADA_PANTALLA, MAX_SERIE, SERIES = 300, 18, 3
local CADA_LIGERA, MAX_SERIE_L = 300, 48
M.CADA_LIGERA = CADA_LIGERA
local ultimaMuestra, costoMuestra = -1e9, nil
local recogiendo -- (1.8.4: ¿hay una recogida de basura por partes en marcha?)
-- (una sesión muy larga: se queda una de cada dos, y la última)
local function podarSerie(s, tope)
	if #s <= tope then return s end
	local corta = {}
	for i = 1, #s - 1, 2 do corta[#corta + 1] = s[i] end
	corta[#corta + 1] = s[#s]
	return corta
end
-- 1.9.1 (16 y 17): los tirones de 59 y 44 ms del 21/12 (PLAYER_ENTERING_WORLD #25 y «recoger basura») no eran la guía ni la
-- basura: 41 y 44 de esos ms eran esta cuenta (UpdateAddOnMemoryUsage: no se puede partir, y crece con todos tus addons).
-- Medir no puede ser el tirón: lo que costó se guarda (medidas.costoMem) y, si pasa de CARA ms, ya no se cuenta en las
-- pantallas de carga (ni se recoge la basura para eso): ahí se anota el total barato. Al entrar se cuenta una vez por
-- versión (lo que pesa Alfa recién cargada no cambia de una entrada a otra) y las demás usan esa (medidas.baseMem).
-- Al salir y en /alfa rendimiento se cuenta como siempre: así lo que creció cada parte se sigue sabiendo.
local CARA = 8
local function guardadas() return N.Datos("medidas") end
function M.EsCara()
	local g = guardadas()
	local c = costoMuestra or (g and num(g.costoMem))
	return c ~= nil and c >= CARA
end
local function anotarSerie(total, top, minuto)
	local l = {}
	for nombre, kb in pairs(top) do l[#l + 1] = { nombre, kb } end
	table.sort(l, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
	local partes = {}
	for i = 1, #l do partes[i] = l[i][1] .. "=" .. l[i][2] end
	local s = type(actual.serie) == "table" and actual.serie or {}
	s[#s + 1] = format("%d;%d;%s", minuto, total, table.concat(partes, ","))
	actual.serie = podarSerie(s, MAX_SERIE)
end
local function muestra()
	if not actual then return nil end
	local reloj = rawget(_G, "debugprofilestop")
	local a = type(reloj) == "function" and reloj() or nil
	local total, top = memoria()
	local b = a and reloj() or nil
	if not total then return nil end
	if a and b and b >= a then
		costoMuestra = b - a
		-- 1.7.1 (L2): contar la memoria también es un tirón (25-38 ms en el juego): que diga que fue esto
		if costoMuestra >= 6 then M.Causa("contar la memoria", costoMuestra) end
		local g = guardadas()
		if g then g.costoMem = floor(costoMuestra + 0.5) end
	end
	local ahora = GetTime and GetTime() or 0
	ultimaMuestra = ahora
	anotarSerie(total, top, floor((ahora - (t0 or ahora)) / 60 + 0.5))
	return total, top
end
M.Muestra = muestra
-- La memoria de la entrada: la guardada de esta versión si contarla sale cara; si no, se cuenta (en su propio cuadro)
local function muestraDeEntrada()
	if not actual or actual.mem then return end
	local g = guardadas()
	local b = g and type(g.baseMem) == "table" and g.baseMem or nil
	if b and b.v == actual.v and num(b.kb) and type(b.top) == "table" and type(b.por) == "table" and M.EsCara() then
		actual.mem, actual.memA = b.kb, {}
		for nombre, kb in pairs(b.top) do actual.memA[nombre] = kb end
		if not baseAddon then
			baseAddon = {}
			for nombre, kb in pairs(b.por) do baseAddon[nombre] = kb end
		end
		anotarSerie(b.kb, actual.memA, 0)
		return
	end
	N.Despues(0, function()
		if not actual or actual.mem then return end
		actual.mem, actual.memA = muestra()
		if g and actual.mem then
			g.baseMem = { v = actual.v, kb = actual.mem, top = {}, por = {} }
			for nombre, kb in pairs(actual.memA) do g.baseMem.top[nombre] = kb end
			for nombre, kb in pairs(porAddon or {}) do g.baseMem.por[nombre] = floor(kb) end
		end
	end)
end
-- 1.7.9 (17): el total barato (todos los addons, sin pedirle al juego que cuente) -> KB | nil. Nada en pelea.
local function muestraLigera()
	if not actual or (InCombatLockdown and InCombatLockdown()) then return nil end
	local kb = memoriaLua()
	if not kb then return nil end
	local ahora = GetTime and GetTime() or 0
	local s = type(actual.serieL) == "table" and actual.serieL or {}
	s[#s + 1] = format("%d;%d", floor((ahora - (t0 or ahora)) / 60 + 0.5), floor(kb))
	actual.serieL = podarSerie(s, MAX_SERIE_L)
	return kb
end
M.MuestraLigera = muestraLigera
-- 1.7.9 (16): contar la memoria (22-30 ms en el juego: no se parte) va sola en su cuadro. A los 30 s de entrar caían
-- juntos esta cuenta, la flecha que por fin carga su mapa a pie (Buscador.lua, ENTRANDO = 30) y un paquete de
-- senderos: 36-50 ms en 4 de 5 sesiones. Ahora espera un cuadro donde Alfa aún no hizo nada (N.Tarea.Libre, a lo más
-- SOLO_CUADROS) y lo gasta entero (N.Tarea.Gastar): lo de fondo que venga después en ese cuadro cede.
M.SOLO_CUADROS = 30
M.enSolo = 0 -- (para el banco: cuántas veces esperó)
local function enCuadroSolo(clave, fn)
	local T = N.Tarea
	if not (T and T.Libre and T.Gastar and N.PorPedazos) then return fn() end
	local intentos = 0
	local reloj = rawget(_G, "debugprofilestop")
	N.PorPedazos(function()
		intentos = intentos + 1
		if not T.Libre() and intentos < M.SOLO_CUADROS then
			M.enSolo = M.enSolo + 1
			return true
		end
		local t0 = type(reloj) == "function" and reloj() or nil
		N.Intentar(clave, fn)
		if t0 then T.Gastar(t0) end
	end)
end
M.EnCuadroSolo = enCuadroSolo
-- pantalla = bajo una pantalla de carga (ahí, por addon); si no, solo el total barato (1.7.9, 17)
local function muestraSiToca(pantalla)
	if not pantalla then return muestraLigera() end
	local ahora = GetTime and GetTime() or 0
	if ahora - ultimaMuestra < CADA_PANTALLA then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if M.EsCara() then return muestraLigera() end -- (1.9.1)
	muestra()
end
M.MuestraSiToca = muestraSiToca
-- -> { { min, KB, { [addon] = KB } }, ... } de una entrada
function M.Serie(e)
	local out = {}
	for _, s in ipairs(type(e) == "table" and type(e.serie) == "table" and e.serie or {}) do
		local m, kb, resto = tostring(s):match("^(%d+);(%d+);(.*)$")
		if m then
			local por = {}
			for nombre, v in resto:gmatch("([%w_]+)=(%d+)") do por[nombre] = tonumber(v) end
			out[#out + 1] = { tonumber(m), tonumber(kb), por }
		end
	end
	return out
end
-- 1.7.9 (17): -> { { min, KB de todos los addons }, ... } de una entrada
function M.SerieL(e)
	local out = {}
	for _, s in ipairs(type(e) == "table" and type(e.serieL) == "table" and e.serieL or {}) do
		local m, kb = tostring(s):match("^(%d+);(%d+)$")
		if m then out[#out + 1] = { tonumber(m), tonumber(kb) } end
	end
	return out
end

-- 1.7.9 (26): lo que tardó en cargar cada addon de Alfa (Ciclo.lua: B.medidas.cargas) -> { [nombre corto] = ms } | nil
-- 1.8.2 (1): -> cargaA, esperaA (lo que se esperó antes de pedir cada paquete; nil si nada)
local function cargasDeAhora(med)
	local l = type(med) == "table" and type(med.cargas) == "table" and med.cargas or nil
	if not l then return nil end
	local out, hay, espera = {}, false, nil
	for _, x in ipairs(l) do
		local ms = type(x) == "table" and num(x[2])
		if ms and type(x[1]) == "string" then
			local corto = (x[1]:gsub("^Alfa_", ""))
			out[corto] = floor(ms * 10 + 0.5) / 10
			hay = true
			local e = num(x[3])
			if e and e >= 1 then
				espera = espera or {}
				espera[corto] = floor(e + 0.5)
			end
		end
	end
	return hay and out or nil, espera
end
-- -> { { nombre, ms }, ... } los n que más tardaron en cargar en la entrada e (n = todos si nil)
function M.LentosCarga(e, n)
	local l = {}
	for nombre, ms in pairs(type(e) == "table" and type(e.cargaA) == "table" and e.cargaA or {}) do
		if num(ms) then l[#l + 1] = { tostring(nombre), ms } end
	end
	table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	if n then for i = #l, n + 1, -1 do l[i] = nil end end
	return l
end

-- (las cuentas del perfilador son desde que se abrió el juego: se guarda la de al entrar)
local function resta(r)
	if not r then return nil end
	if base then
		for _, k in ipairs({ "c5", "c10", "c50" }) do r[k] = math.max(0, (r[k] or 0) - (base[k] or 0)) end
	end
	return r
end

local function entrar()
	local med = type(B) == "table" and B.medidas or {}
	-- (1.8.2 (1): sin lo que se esperó antes de pedir un paquete: eso no lo tardó Alfa)
	local carga = (med.start and med.last) and floor(med.last - med.start - math.max(0, num(med.espera) or 0) + 0.5) or nil
	actual = { v = tostring(N.version or "dev"), f = date and date("%d/%m %H:%M") or "", carga = carga }
	actual.cargaA, actual.esperaA = cargasDeAhora(med) -- (1.7.9, 26; 1.8.2, 1)
	t0 = GetTime and GetTime() or 0
	base = M.Perfilador()
	local l = M.Entradas()
	l[#l + 1] = actual
	while #l > MAX do table.remove(l, 1) end
	-- 1.5.9: la serie de memoria, solo de las últimas sesiones (lo guardado no crece)
	for i = 1, #l - SERIES do if type(l[i]) == "table" then l[i].serie, l[i].serieL = nil, nil end end
	tirones, tironesE, enEntrada, ultimaMuestra, costoMuestra = {}, {}, true, -1e9, nil
	M.cuentaTirones, M.peorTiron = 0, 0
	vigilar() -- (1.7.1: desde que entras; antes, a los 30 s)
	-- A los 30 s, fuera de pelea: lo que costó arrancar, la memoria y los primeros tirones.
	if N.Despues then
		N.Despues(ENTRADA_S, function()
			local function anotar()
				if not actual then return end
				actual.arranque = med.login and floor(med.login + 0.5) or nil
				-- (1.7.9, 17: la memoria por addon ya se contó bajo la pantalla de carga; aquí, solo el total barato)
				muestraLigera()
				actual.entrada = resta(M.Perfilador())
				-- (1.7.1, L2: la sesión empieza medio segundo después: su primer «tirón» era siempre esta cuenta)
				N.Despues(0.5, function()
					enEntrada = false
					vigilar() -- (si el perfilador no contestaba al entrar)
				end)
				if N.Cada then N.Cada("nucleo.memoria", CADA_LIGERA, function() muestraSiToca(false) end, { fueraDeCombate = true }) end
			end
			-- (1.7.9, 16: en su propio cuadro)
			local function solo() enCuadroSolo("medidas.entrada", anotar) end
			if N.FueraDeCombate then N.FueraDeCombate("nucleo.medidas", solo) else solo() end
		end)
	end
end

local function salir()
	if not actual then return end
	actual.sesion = floor((GetTime and GetTime() or 0) - (t0 or 0) + 0.5)
	actual.fin = resta(M.Perfilador())
	local tarea = N.Tarea and N.Tarea.Medidas and N.Tarea.Medidas()
	if type(tarea) == "table" and num(tarea.max) then actual.tarea = floor(tarea.max * 10 + 0.5) / 10 end
	-- 1.5.9: quién corrió el pedazo más largo, y lo que tardó cada paquete a pedido
	if type(tarea) == "table" then
		actual.tareaDe = type(tarea.quien) == "string" and tarea.quien or nil
		if num(tarea.peor) and tarea.peor > 0 then actual.tareaP = floor(tarea.peor * 10 + 0.5) / 10 end -- (1.7.1)
		local c, hay, quien = {}, false, {}
		local pidio = type(B) == "table" and type(B.medidas) == "table" and B.medidas.pidio
		for _, x in ipairs(type(tarea.cargas) == "table" and tarea.cargas or {}) do
			local corto = (tostring(x[1]):gsub("^Alfa_", ""))
			c[corto] = floor((num(x[2]) or 0) + 0.5)
			hay = true
			-- 1.8.4 (6): quién lo pidió (el primer lugar de Alfa; sin «Alfa_» ni nombres de nadie)
			local p = type(pidio) == "table" and pidio[tostring(x[1])]
			if type(p) == "string" and p ~= "?" then quien[corto] = (p:match("^[^<]+"):gsub("^%s+", ""):gsub("%s+$", ""):gsub("^Alfa_", "")) end
		end
		actual.cargas = hay and c or nil
		actual.cargasQuien = next(quien) and quien or nil
	end
	if not actual.arranque and type(B) == "table" and B.medidas and B.medidas.login then actual.arranque = floor(B.medidas.login + 0.5) end
	-- 1.5.7 (H5): la memoria al salir (lo que creció en la sesión), con lo que más pesaba
	-- 1.7.9 (lo de Toxic: «el Núcleo creció de 10 a 20 MB»): el juego cuenta también la basura que Lua aún no
	-- recoge (en la misma sesión soltó 42,6 MB en un cuadro), y al salir la muestra caía en cualquier punto de
	-- esa sierra. Ahora se cuenta tal cual (memBruta), se recoge la basura (al cerrar ya hay una pausa: no se
	-- nota) y se vuelve a contar: memFin es lo vivo y memBasura lo que no se había recogido.
	local bruta = muestra()
	pcall(collectgarbage, "collect")
	actual.memFin, actual.memFinA = muestra()
	actual.memBruta = bruta
	-- 1.7.9 (18): las 5 claves que más memoria apartaron, { "que=KB", ... }
	local ap = {}
	for i, x in ipairs(M.Apartado(5)) do ap[i] = x.que .. "=" .. x.kb end
	actual.aparta = #ap > 0 and ap or nil
	if bruta and actual.memFin and bruta > actual.memFin then actual.memBasura = bruta - actual.memFin end
	-- 1.8.0 (la flecha, punto 11): lo que la flecha contó en la sesión (AlfaViaje/Atorado.lua), con claves fijas
	-- (el tope: nada crece con la sesión) y solo si la usaste
	local V = N.Viaje
	local f = V and type(V.MedidasFlecha) == "function" and V.MedidasFlecha()
	if type(f) == "table" and ((num(f.buscas) or 0) > 0 or (num(f.porAquiNo) or 0) > 0) then
		local c = {}
		for _, k in ipairs(M.FLECHA) do
			local v = num(f[k])
			if v and v > 0 then c[k] = floor(v * 10 + 0.5) / 10 end
		end
		actual.flecha = c
	end
	-- 1.8.6 (flecha, 3): de dónde a dónde no hubo camino (12 como mucho, en texto «c,x,y,tx,ty,motivo,veces»: tools/leer_juego.py
	-- los enseña y tools/banco/referencia los puede volver escenas)
	local sl = V and type(V.SinCaminoLista) == "function" and V.SinCaminoLista()
	if type(sl) == "table" and #sl > 0 then
		local lista = {}
		for i, l in ipairs(sl) do
			if i > 12 then break end
			lista[i] = format("%d,%d,%d,%d,%d,%s,%d", num(l.c) or 0, num(l.x) or 0, num(l.y) or 0, num(l.tx) or 0, num(l.ty) or 0,
				tostring(l.motivo), num(l.n) or 1)
		end
		actual.sinCamino = lista
	end
	-- 1.9.4 (8): y el resumen de esta versión
	if N.MedidaVersion then N.Intentar("medidas.version", N.MedidaVersion.Cerrar, actual) end
end
-- (las claves de V.MedidasFlecha que se guardan; tools/leer_juego.py, «La flecha»)
M.FLECHA = { "buscas", "rebuscas", "caminos", "sinCamino", "hallados", "tiempoSuma", "tiempoMax", "atorado", "atorado20",
	"atoradoMax", "cierres", "otroPiso", "muertes", "porAquiNo", "celdas",
	-- 1.8.1 (punto 15): el tiempo de hallar un camino, en partes (esperando el mapa a pie, en pelea, buscando)
	"datosSuma", "peleaSuma", "buscaSuma", "buscaMax", "peorDatos", "peorPelea", "peorBusca" }
-- 1.8.2 (33, la flecha): por qué volvió a buscar (AlfaViaje/Atorado.lua: te saliste, sin camino, atorado; las que no
-- buscaron nada; el camino que llegó tarde y el mismo destino otra vez). Siete claves fijas: nada crece con la sesión.
for _, k in ipairs({ "reSalio", "reFallo", "reSenal", "reAtorado", "reVacias", "reTarde", "reDestino" }) do
	M.FLECHA[#M.FLECHA + 1] = k
end
M.Entrar, M.Salir = entrar, salir -- (para el banco)

-- 1.8.4 (momentos, 3): una recogida completa de basura repartida en cuadros. collectgarbage("step", KB) trabaja un poco y dice
-- si el ciclo ya acabó. Sin N.PorPedazos (o si algo falla), la de siempre de un jalón. luego(acabo) corre al acabar (una vez).
local PASO_BASURA_KB, TOPE_CUADROS_BASURA = 128, 2400
recogiendo = false
function M.RecogerPorPartes(luego)
	if recogiendo then return false end
	if not (N.PorPedazos and type(collectgarbage) == "function") then
		pcall(collectgarbage, "collect")
		if luego then luego(true) end
		return true
	end
	recogiendo = true
	local cuadros = 0
	N.PorPedazos(function()
		cuadros = cuadros + 1
		if InCombatLockdown and InCombatLockdown() and cuadros < TOPE_CUADROS_BASURA then return true end -- (en pelea no se trabaja: se espera)
		local ok, acabo = pcall(collectgarbage, "step", PASO_BASURA_KB)
		if ok and acabo ~= true and cuadros < TOPE_CUADROS_BASURA then return true end
		recogiendo = false
		if luego then luego(ok and acabo == true) end
	end)
	return true
end
if type(B) == "table" and B.AlConectar then B.AlConectar(entrar) end
if N.Evento then
	N.Evento("PLAYER_LOGOUT", salir)
	-- 1.5.9: una pantalla de carga a media sesión (mazmorra, barco, portal)
	N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		-- 1.7.9 (17 y 26): la pantalla de carga de la entrada (o de un /reload): la memoria por addon, ahí no se nota
		if (inicial == true or recarga == true) and actual and not actual.mem then
			actual.recarga = recarga == true or nil
			muestraDeEntrada()
			return
		end
		if inicial == false and recarga == false and actual and actual.mem then
			if M.EsCara() then muestraLigera() return end -- (1.9.1, 16 y 17)
			-- 1.7.9: la primera pantalla de carga da la base limpia (memL: sin basura, como memFin); ahí no se nota
			-- 1.8.4 (momentos, 3): la recogida completa de basura se hacía aquí de un jalón («collect»): con ~60 MB de Lua, 100 ms
			-- o más en este mismo evento (PLAYER_ENTERING_WORLD #25: 157 ms en tu juego). Ahora se hace en trocitos, uno por cuadro,
			-- y al acabar el ciclo se toma la base limpia (memL), igual que antes pero sin un cuadro de más de 100 ms.
			if not actual.memL and not recogiendo and not (InCombatLockdown and InCombatLockdown()) then
				M.RecogerPorPartes(function(acabo)
					if acabo and actual and not actual.memL then actual.memL, actual.memLA = muestra() end
					muestraSiToca(true)
				end)
			else
				muestraSiToca(true)
			end
		end
	end)
end

-- Las líneas para el chat (las últimas `n`, la más nueva primero).
local function corto(nombre) return type(nombre) == "string" and (nombre:gsub("^Alfa_", "")) or "?" end
-- 1.6.1: otros módulos agregan sus líneas al final (Planes: cuánto se usa cada botón).
local extras = {}
function M.AgregarLineas(fn) if type(fn) == "function" then extras[#extras + 1] = fn end end
-- 1.7.7 (mejora 8): a dónde fueron tus líneas de misiones en grupo (PartyChat, Cg.Cuentas; solo en tu PC).
M.AgregarLineas(function()
	local Cg = type(B) == "table" and B.ChatGrupo
	local c = type(Cg) == "table" and type(Cg.Cuentas) == "table" and Cg.Cuentas
	local g, s, n = c and num(c.grupo) or 0, c and num(c.solo) or 0, c and num(c.noSe) or 0
	if g + s + n == 0 then return nil end
	return { format(T("Tus líneas de misiones en grupo: %d al grupo, %d solo en tu chat (nadie más la llevaba) y %d sin saberlo."), g, s, n) }
end)
-- 1.7.9 (18): lo que más memoria apartó en esta sesión
M.AgregarLineas(function()
	local l = M.Apartado(5)
	if #l == 0 then return nil end
	return { format(T("Lo que más memoria apartó en esta sesión: %s"), lineaApartado(l)) }
end)
local function conExtras(out)
	for _, fn in ipairs(extras) do
		local ok, l = pcall(fn)
		if ok and type(l) == "table" then for _, x in ipairs(l) do if type(x) == "string" then out[#out + 1] = x end end end
	end
	return out
end

-- 1.7.1 (L2): lo que pasaba en un tirón, para el chat | nil
function M.Detalle(x)
	if type(x) ~= "table" then return nil end
	local p = {}
	if num(x.cu) then p[#p + 1] = format(T("el cuadro duró %d ms"), x.cu) end
	if type(x.clic) == "string" then p[#p + 1] = format(T("tocaste «%s»"), x.clic) end
	if x.carga then p[#p + 1] = T("pantalla de carga") end
	if x.pelea then p[#p + 1] = T("en pelea") end
	local mb = num(x.mb)
	if mb and mb > 0 then p[#p + 1] = format(T("la memoria subió %.1f MB"), mb) end
	if mb and mb < 0 then p[#p + 1] = format(T("se limpiaron %.1f MB de memoria"), -mb) end
	local demas = {}
	if type(x.con) == "string" then demas[1] = x.con end
	if type(x.otros) == "string" then demas[#demas + 1] = x.otros end
	if #demas > 0 then p[#p + 1] = format(T("también: %s"), table.concat(demas, "; ")) end
	return #p > 0 and table.concat(p, " · ") or nil
end

function M.Texto(n)
	local l = M.Entradas()
	local out = {}
	if #l == 0 then return conExtras(out) end
	out[1] = T("Tus últimas entradas, medidas por el juego:")
	for i = #l, math.max(1, #l - (n or 5) + 1), -1 do
		local e = l[i]
		if type(e) == "table" then
			local s = format(T("%s · Alfa %s: tardó %d ms en cargar y %d ms en arrancar"), tostring(e.f or ""), tostring(e.v or "?"),
				num(e.carga) or 0, num(e.arranque) or 0)
			if num(e.mem) then s = s .. format(" · %.1f MB", e.mem / 1024) end
			out[#out + 1] = "  " .. s
			local x = type(e.fin) == "table" and e.fin or (type(e.entrada) == "table" and e.entrada) or nil
			if x and num(x.pk) then
				out[#out + 1] = "    " .. format(T("su momento más pesado: %d ms (%s); %d momentos de más de 50 ms"),
					floor(x.pk + 0.5), corto(x.de), num(x.c50) or 0)
			end
			-- 1.5.7 (H5): lo que más pesaba (al salir, o a los 30 s)
			local top = type(e.memFinA) == "table" and e.memFinA or (type(e.memA) == "table" and e.memA) or nil
			if top then
				local l = {}
				for nombre, kb in pairs(top) do if num(kb) then l[#l + 1] = { tostring(nombre), kb } end end
				table.sort(l, function(a, b) return a[2] > b[2] end)
				local partes = {}
				for i = 1, math.min(3, #l) do partes[i] = format("%s %.1f MB", l[i][1], l[i][2] / 1024) end
				if #partes > 0 then
					local lista = table.concat(partes, " · ")
					local s = num(e.memFin) and format(T("lo que más pesaba: %s; al salir, %.1f MB en total"), lista, e.memFin / 1024)
						or format(T("lo que más pesaba: %s"), lista)
					out[#out + 1] = "    " .. s
				end
			end
			-- 1.7.9: la basura que el juego aún no recogía al salir no es crecimiento
			if num(e.memBasura) and e.memBasura >= 1024 then
				out[#out + 1] = "    " .. format(T("al salir había %.1f MB de basura que el juego aún no recogía (no cuenta como crecimiento)"), e.memBasura / 1024)
			end
			-- 1.5.9 (memoria): cómo fue en la sesión, lo que más creció, el trabajo de fondo que se pasó y los tirones
			local serie = M.Serie(e)
			if #serie >= 2 then
				local partes, salto = {}, math.max(1, math.ceil(#serie / 8))
				for k = 1, #serie do
					if (k - 1) % salto == 0 or k == #serie then partes[#partes + 1] = format("%d min %.0f MB", serie[k][1], serie[k][2] / 1024) end
				end
				out[#out + 1] = "    " .. format(T("su memoria en la sesión: %s"), table.concat(partes, " · "))
				local a, b = serie[1][3], serie[#serie][3]
				local quien, crecio = nil, 1024
				for nombre, kb in pairs(b) do
					if a[nombre] and kb - a[nombre] > crecio then quien, crecio = nombre, kb - a[nombre] end
				end
				if quien then
					out[#out + 1] = "    " .. format(T("lo que más creció: %s, de %.1f a %.1f MB"), quien, a[quien] / 1024, b[quien] / 1024)
				end
			end
			-- 1.7.9 (17): todos los addons, cada 5 min (lo barato; no es solo Alfa)
			local serieL = M.SerieL(e)
			if #serieL >= 2 then
				local partes, salto = {}, math.max(1, math.ceil(#serieL / 8))
				for k = 1, #serieL do
					if (k - 1) % salto == 0 or k == #serieL then partes[#partes + 1] = format("%d min %.0f MB", serieL[k][1], serieL[k][2] / 1024) end
				end
				out[#out + 1] = "    " .. format(T("la memoria de todos tus addons en la sesión: %s"), table.concat(partes, " · "))
			end
			-- 1.7.9 (26): los tres addons de Alfa que más tardaron en cargar (un /reload, aparte)
			local lentos = M.LentosCarga(e, 3)
			if #lentos > 0 and lentos[1][2] >= 1 then -- (en el banco todo carga en 0 ms)
				local partes = {}
				for k, x in ipairs(lentos) do partes[k] = format("%s %d ms", x[1], floor(x[2] + 0.5)) end
				out[#out + 1] = "    " .. format(e.recarga and T("lo que más tardó en cargar (con /reload): %s") or T("lo que más tardó en cargar: %s"),
					table.concat(partes, " · "))
			end
			-- 1.8.2 (1): lo que se esperó antes de pedir un paquete (el juego aún no te dejaba entrar): no es de Alfa
			if type(e.esperaA) == "table" then
				local l, partes = {}, {}
				for nombre, ms in pairs(e.esperaA) do if num(ms) then l[#l + 1] = { tostring(nombre), num(ms) } end end
				table.sort(l, function(a, b) return a[2] > b[2] end)
				for k = 1, math.min(3, #l) do partes[k] = format("%s %.1f s", l[k][1], l[k][2] / 1000) end
				if #partes > 0 then
					out[#out + 1] = "    " .. format(T("antes de entrar, esperando al juego (no cuenta como carga): %s"), table.concat(partes, " · "))
				end
			end
			-- 1.8.2 (1): los paquetes que cargaron ya jugando, con lo que tardó cada uno
			if type(e.cargas) == "table" then
				local l, partes = {}, {}
				for nombre, ms in pairs(e.cargas) do if num(ms) then l[#l + 1] = { tostring(nombre), num(ms) } end end
				table.sort(l, function(a, b) return a[2] > b[2] end)
				local quien = type(e.cargasQuien) == "table" and e.cargasQuien or {}
				for k = 1, math.min(4, #l) do
					partes[k] = format("%s %d ms", l[k][1], floor(l[k][2] + 0.5))
					-- 1.8.4 (6): y quién lo pidió, para ver cuáles se cargan sin que abras nada
					if type(quien[l[k][1]]) == "string" then partes[k] = partes[k] .. " " .. format(T("(lo pidió %s)"), quien[l[k][1]]) end
				end
				if #partes > 0 then
					out[#out + 1] = "    " .. format(T("paquetes que cargó jugando (%d): %s"), #l, table.concat(partes, " · "))
				end
			end
			-- 1.8.1 (punto 15): la flecha, cuánto tardó en hallar sus caminos y en qué se fue el peor
			local f = type(e.flecha) == "table" and e.flecha or nil
			if f and (num(f.hallados) or 0) > 0 then
				out[#out + 1] = "    " .. format(T("la flecha halló %d caminos en %.1f s de promedio; el peor, %.1f s: %.1f esperando el mapa a pie, %.1f en pelea y %.1f buscando"),
					num(f.hallados), (num(f.tiempoSuma) or 0) / num(f.hallados), num(f.tiempoMax) or 0, num(f.peorDatos) or 0,
					num(f.peorPelea) or 0, num(f.peorBusca) or 0)
			end
			if type(e.tareaDe) == "string" and num(e.tarea) then
				out[#out + 1] = "    " .. format(T("su trabajo de fondo más largo: %d ms (%s)"), floor(e.tarea + 0.5), corto(e.tareaDe))
			end
			local tr = {}
			for k, x in ipairs(type(e.tirones) == "table" and e.tirones or {}) do
				if k <= 3 and type(x) == "table" and num(x.ms) then
					tr[#tr + 1] = format(T("%d ms (%s) a los %d min"), x.ms, corto(x.de) .. (x.q and ": " .. tostring(x.q) or ""), floor((num(x.s) or 0) / 60 + 0.5))
				end
			end
			if #tr > 0 then out[#out + 1] = "    " .. format(T("sus tirones: %s"), table.concat(tr, " · ")) end
			-- 1.7.1 (L2): qué pasaba en el más largo (solo de la entrada más nueva)
			if i == #l and #tr > 0 then
				local d = M.Detalle(e.tirones[1])
				if d then out[#out + 1] = "    " .. format(T("en el más largo: %s"), d) end
			end
		end
	end
	return conExtras(out)
end

---------------------------------------------------------------------------
-- 1.7.1 (L1 y L2): ¿fue ligera? Se mide jugando: la sesión más nueva de LARGA s o más con esta versión (la de ahora, si
-- ya los lleva). «si»: ningún pedazo de fondo pasó de META ms y ningún cuadro de más de CUADRO ms se quedó sin causa.
---------------------------------------------------------------------------
local LARGA, META, CUADRO = 1200, 8, 100
-- El más largo de esos cuadros: sin causa, y con ella (lo que tapó una pantalla de carga no se ve: no cuenta).
local function largos(e)
	local sin, con
	for _, l in ipairs({ e.tirones or false, e.tironesE or false }) do
		for _, x in ipairs(type(l) == "table" and l or {}) do
			if type(x) == "table" and (num(x.ms) or 0) > CUADRO and not x.carga then
				-- (una causa que no llega a la mitad no explica el cuadro)
				if x.q and (num(x.qm) or x.ms) >= x.ms / 2 then
					if not con or x.ms > con.ms then con = x end
				elseif not sin or x.ms > sin.ms then sin = x end
			end
		end
	end
	return sin, con
end
function M.Ligera()
	local v = tostring(N.version or "dev")
	local va = actual and (GetTime and GetTime() or 0) - (t0 or 0) or 0
	local e, s
	if actual and va >= LARGA then
		if not vigia then return nil, T("el juego no está midiendo los cuadros") end
		local f = N.Tarea and N.Tarea.Medidas and N.Tarea.Medidas() or {}
		s = va
		e = { tarea = num(f.max), tareaP = (num(f.peor) or 0) > 0 and f.peor or nil, tareaDe = f.quien,
			tirones = actual.tirones, tironesE = actual.tironesE }
	else
		local l = M.Entradas()
		for i = #l, 1, -1 do
			local x = l[i]
			if type(x) == "table" and x ~= actual and tostring(x.v) == v and (num(x.sesion) or 0) >= LARGA and type(x.fin) == "table" then
				e, s = x, x.sesion
				break
			end
		end
	end
	-- (sin trabajo de fondo en toda la sesión no hay nada que decir)
	if not e or (num(e.tarea) or 0) <= 0 then return nil, va > 0 and format(T("llevas %d de 20 min"), math.min(20, floor(va / 60))) or nil end
	local mal, sin, con = {}, largos(e)
	if (num(e.tareaP) or 0) >= META then
		mal[1] = format(T("El trabajo de fondo más largo tardó %.1f ms (%s)."), e.tareaP, type(e.tareaDe) == "string" and e.tareaDe or "?")
	end
	if sin then mal[#mal + 1] = format(T("Un cuadro de %d ms sin causa, a los %d min."), sin.ms, floor((num(sin.s) or 0) / 60 + 0.5)) end
	local dice = #mal > 0 and table.concat(mal, " ") or format(T("En %d min, ningún trabajo de fondo pasó de 8 ms."), floor(s / 60))
	if con then dice = dice .. " " .. format(T("El tirón más largo con causa: %d ms (%s)."), con.ms, tostring(con.q)) end
	return #mal > 0 and "no" or "si", dice
end
---------------------------------------------------------------------------
-- 1.7.8 (18): la sonda de secretos. El banco no sabía qué da en secreto Forever FUERA de pelea en
-- sus mazmorras (el 14/12 fue el texto del globo de una criatura: DatosPropios.lua:3646). Dentro
-- de una instancia, N.Secreto que da «sí» anota quién preguntó (archivo:línea de Alfa) y si había
-- pelea: los SECRETOS_TOPE primeros lugares, en AlfaNucleoDB.medidas.secretos = { { d, c, n, v } }
-- (d = «Alfa_X/a.lua:12», c = 1 en pelea, n = veces, v = versión). Solo local y sin nombres: la
-- lista de FIEL_MAZMORRA (banco) sale de aquí y no de suponer. Mira la pila a lo más SONDA_TOPE
-- veces por sesión; llena o agotada, se apaga sola (N.AlSecreto = nil).
---------------------------------------------------------------------------
M.SECRETOS_TOPE = 20
M.SONDA_TOPE = 400
local sondaVeces = 0
local function sondaLista()
	local d = N.Datos("medidas")
	local v = tostring(N.version or "dev")
	if type(d.secretos) ~= "table" or d.secretosV ~= v then d.secretos, d.secretosV = {}, v end
	return d.secretos, v
end
function M.Secretos() return sondaLista() end
local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and not (issecretvalue and issecretvalue(si)) and si == true
end
local function anotarSecreto()
	if not enInstancia() then return end
	sondaVeces = sondaVeces + 1
	if sondaVeces > M.SONDA_TOPE then N.AlSecreto = nil return end
	local ds = rawget(_G, "debugstack")
	local okP, pila = pcall(ds, 3, 4, 0)
	if not okP or type(pila) ~= "string" then return end
	local donde
	for ruta, n in pila:gmatch("(Alfa[%w_]*[/\\][^:\"%]\n]-%.lua)[\"%]]*:(%d+)") do
		ruta = ruta:gsub("\\", "/")
		if ruta ~= "Alfa_Nucleo/Nucleo.lua" and ruta ~= "Alfa_Nucleo/Medidas.lua" then donde = ruta .. ":" .. n break end
	end
	if not donde then return end
	local l, v = sondaLista()
	local pelea = InCombatLockdown and InCombatLockdown() and 1 or 0
	for _, e in ipairs(l) do
		if e.d == donde and e.c == pelea then e.n = (tonumber(e.n) or 1) + 1 return end
	end
	if #l >= M.SECRETOS_TOPE then N.AlSecreto = nil return end
	l[#l + 1] = { d = donde, c = pelea, n = 1, v = v }
	if N.Probado and N.FaltaProbar and N.FaltaProbar("nucleo.secretos") then
		N.Intentar("medidas.secretos", N.Probado, "nucleo.secretos", "si", format(T("%d lugares anotados"), #l))
	end
end
if N.AlConectar then N.AlConectar(function() N.AlSecreto = anotarSecreto end) else N.AlSecreto = anotarSecreto end

if N.PorProbar then
	N.PorProbar({ id = "nucleo.secretos", modulo = "nucleo", orden = 60, callado = true, sonda = true, version = "1.7.8",
		titulo = T("Lo que el juego esconde en las mazmorras"),
		paso = T("Entra a una mazmorra y juega un rato: Alfa anota qué le llega escondido, sin nombres.") })
end

if N.PorProbar then
	N.PorProbar({ id = "ligera.fondo", modulo = "nucleo", orden = 15, solo = true, titulo = T("Alfa sin tirones mientras juegas"),
		paso = T("Juega 20 minutos o más, como siempre: Alfa se mide sola y lo marca aquí."), hecho = M.Ligera })
end

-- /alfa rendimiento: al terminar lo de siempre (Alfa_Bienvenida/Perfiles.lua), estas líneas.
if type(B) == "table" and B.AntesDeComando then
	B.AntesDeComando(function(nombre, resto)
		if nombre ~= "rendimiento" then return nil end
		local q = type(resto) == "string" and resto:match("^%s*(%S*)") or ""
		if q ~= "" then return nil end
		return function()
			-- (1.5.9: lo pediste tú: la memoria de este momento entra a la serie)
			if not (InCombatLockdown and InCombatLockdown()) then muestra() end
			for _, linea in ipairs(M.Texto(5)) do
				N.LineaChat(linea)
			end
		end
	end)
end
