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
--     1.5.9 (memoria): serie = la memoria a lo largo de la sesión, { "min;KB;Addon=KB,...", ... } (cada
--     10 min o en una pantalla de carga; solo las SERIES últimas entradas la conservan); tareaDe = el
--     archivo del pedazo de fondo más largo; cargas = { [paquete a pedido] = ms }; tirones = los cuadros
--     más largos por culpa de Alfa, { { ms, de (addon), q (qué corría), s (segundo de la sesión) }, ... } }
-- pk = el momento más largo de un addon de Alfa (ms) y de = cuál; c5/c10/c50 = cuántos
-- cuadros pasaron de 5/10/50 ms (C_AddOnProfiler, si el juego lo trae y responde).
--   N.Medidas.Entradas() -> el anillo      N.Medidas.Texto() -> líneas para el chat
--   N.Medidas.Causa(qué, ms)   algo de Alfa tardó ms en este cuadro (un evento, una tarea del reloj, un
--       paquete): si el cuadro acaba siendo un tirón, se guarda con él
--   N.Medidas.Muestra() -> anota la memoria de ahora en la serie (nada en pelea)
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
local function memoria()
	if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then return nil end
	pcall(UpdateAddOnMemoryUsage)
	local total, l = 0, {}
	for _, nombre in ipairs(deAlfa()) do
		local ok, kb = pcall(GetAddOnMemoryUsage, nombre)
		kb = ok and num(kb) or 0
		total = total + kb
		if kb > 0 then l[#l + 1] = { nombre, kb } end
	end
	if total <= 0 then return nil end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local top = {}
	for i = 1, math.min(TOP, #l) do top[(l[i][1]:gsub("^Alfa_", ""))] = floor(l[i][2]) end
	return floor(total), top
end
M.Memoria = memoria

---------------------------------------------------------------------------
-- 1.5.9 (memoria): los tirones. El perfilador del juego decía «el peor momento de Alfa fue de 259 ms»
-- sin decir cuándo ni por qué. Aquí, en cada cuadro, UNA pregunta barata (lo que gastaron todos los
-- addons en el cuadro anterior); solo si pasó de TIRON ms se mira cuál de Alfa fue y qué corría
-- (M.Causa: lo anotan los eventos, N.Reloj y los paquetes a pedido cuando tardan 6 ms o más).
---------------------------------------------------------------------------
local TIRON, MAX_TIRONES = 25, 6
local causa, causaMs, antes, antesMs = nil, 0, nil, 0
local tirones = {}
function M.Causa(que, ms)
	ms = num(ms)
	if ms and ms > causaMs then causa, causaMs = tostring(que), ms end
end
local vigia
local actual, base, t0
local function anotarTiron(ms, de, que)
	local s = floor((GetTime and GetTime() or 0) - (t0 or 0) + 0.5)
	tirones[#tirones + 1] = { ms = floor(ms + 0.5), de = de, q = que, s = s }
	table.sort(tirones, function(a, b) return a.ms > b.ms end)
	tirones[MAX_TIRONES + 1] = nil
	if actual then actual.tirones = tirones end
end
M.AnotarTiron = anotarTiron -- (para el banco)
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
	local cargados = deAlfa()
	vigia = CreateFrame("Frame")
	vigia:SetScript("OnUpdate", function(self)
		local ms = todos(LAST)
		if issecretvalue and issecretvalue(ms) then self:Hide() return end
		if type(ms) == "number" and ms >= TIRON then
			local suma, peor, quien = 0, 0, nil
			for i = 1, #cargados do
				local v = num(uno(cargados[i], LAST)) or 0
				suma = suma + v
				if v > peor then peor, quien = v, cargados[i] end
			end
			if suma >= TIRON * 0.6 then
				local que = causaMs >= antesMs and causa or antes
				-- (los primeros segundos van bajo la pantalla de carga: ya los cuenta «arranque»)
				if #tirones < MAX_TIRONES or suma > tirones[#tirones].ms then anotarTiron(suma, quien, que) end
			end
		end
		antes, antesMs = causa, causaMs
		causa, causaMs = nil, 0
	end)
	if type(B) == "table" then
		B.AlLento = function(ev, i, ms) M.Causa(tostring(ev) .. " #" .. tostring(i), ms) end
	end
end
M.Vigilar = vigilar

---------------------------------------------------------------------------
-- 1.5.9 (memoria): la memoria a lo largo de la sesión. Contar la memoria le cuesta al juego (recorre
-- la de todos los addons): a los 30 s, luego en cada pantalla de carga (ahí no se nota; a lo más una
-- cada 5 min) y, si contarla salió barata, cada 10 min fuera de pelea.
---------------------------------------------------------------------------
local CADA, CADA_PANTALLA, BARATA, MAX_SERIE, SERIES = 600, 300, 8, 18, 3
local ultimaMuestra, costoMuestra = -1e9, nil
local function muestra()
	if not actual then return nil end
	local reloj = rawget(_G, "debugprofilestop")
	local a = type(reloj) == "function" and reloj() or nil
	local total, top = memoria()
	local b = a and reloj() or nil
	if not total then return nil end
	if a and b and b >= a then costoMuestra = b - a end
	local ahora = GetTime and GetTime() or 0
	ultimaMuestra = ahora
	local l = {}
	for nombre, kb in pairs(top) do l[#l + 1] = { nombre, kb } end
	table.sort(l, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
	local partes = {}
	for i = 1, #l do partes[i] = l[i][1] .. "=" .. l[i][2] end
	local s = type(actual.serie) == "table" and actual.serie or {}
	actual.serie = s
	s[#s + 1] = format("%d;%d;%s", floor((ahora - (t0 or ahora)) / 60 + 0.5), total, table.concat(partes, ","))
	-- (una sesión muy larga: se queda una de cada dos, y la última)
	if #s > MAX_SERIE then
		local corta = {}
		for i = 1, #s - 1, 2 do corta[#corta + 1] = s[i] end
		corta[#corta + 1] = s[#s]
		actual.serie = corta
	end
	return total, top
end
M.Muestra = muestra
local function muestraSiToca(pantalla)
	local ahora = GetTime and GetTime() or 0
	if ahora - ultimaMuestra < (pantalla and CADA_PANTALLA or CADA) then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if not pantalla and costoMuestra and costoMuestra > BARATA then return end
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
	local carga = (med.start and med.last) and floor(med.last - med.start + 0.5) or nil
	actual = { v = tostring(N.version or "dev"), f = date and date("%d/%m %H:%M") or "", carga = carga }
	t0 = GetTime and GetTime() or 0
	base = M.Perfilador()
	local l = M.Entradas()
	l[#l + 1] = actual
	while #l > MAX do table.remove(l, 1) end
	-- 1.5.9: la serie de memoria, solo de las últimas sesiones (lo guardado no crece)
	for i = 1, #l - SERIES do if type(l[i]) == "table" then l[i].serie = nil end end
	tirones, ultimaMuestra, costoMuestra = {}, -1e9, nil
	-- A los 30 s, fuera de pelea: lo que costó arrancar, la memoria y los primeros tirones.
	if N.Despues then
		N.Despues(ENTRADA_S, function()
			local function anotar()
				if not actual then return end
				actual.arranque = med.login and floor(med.login + 0.5) or nil
				actual.mem, actual.memA = muestra()
				actual.entrada = resta(M.Perfilador())
				vigilar()
				if N.Cada then N.Cada("nucleo.memoria", CADA, function() muestraSiToca(false) end, { fueraDeCombate = true }) end
			end
			if N.FueraDeCombate then N.FueraDeCombate("nucleo.medidas", anotar) else anotar() end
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
		local c, hay = {}, false
		for _, x in ipairs(type(tarea.cargas) == "table" and tarea.cargas or {}) do
			c[(tostring(x[1]):gsub("^Alfa_", ""))] = floor((num(x[2]) or 0) + 0.5)
			hay = true
		end
		actual.cargas = hay and c or nil
	end
	if not actual.arranque and type(B) == "table" and B.medidas and B.medidas.login then actual.arranque = floor(B.medidas.login + 0.5) end
	-- 1.5.7 (H5): la memoria al salir (lo que creció en la sesión), con lo que más pesaba
	actual.memFin, actual.memFinA = muestra()
end
M.Entrar, M.Salir = entrar, salir -- (para el banco)

if type(B) == "table" and B.AlConectar then B.AlConectar(entrar) end
if N.Evento then
	N.Evento("PLAYER_LOGOUT", salir)
	-- 1.5.9: una pantalla de carga a media sesión (mazmorra, barco, portal)
	N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		if inicial == false and recarga == false and actual and actual.mem then muestraSiToca(true) end
	end)
end

-- Las líneas para el chat (las últimas `n`, la más nueva primero).
local function corto(nombre) return type(nombre) == "string" and (nombre:gsub("^Alfa_", "")) or "?" end
-- 1.6.1: otros módulos agregan sus líneas al final (Planes: cuánto se usa cada botón).
local extras = {}
function M.AgregarLineas(fn) if type(fn) == "function" then extras[#extras + 1] = fn end end
local function conExtras(out)
	for _, fn in ipairs(extras) do
		local ok, l = pcall(fn)
		if ok and type(l) == "table" then for _, x in ipairs(l) do if type(x) == "string" then out[#out + 1] = x end end end
	end
	return out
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
		end
	end
	return conExtras(out)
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
				if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(linea) end
			end
		end
	end)
end
