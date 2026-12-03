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
--     memFin y memFinA (lo mismo al salir: lo que creció en la sesión) }
-- pk = el momento más largo de un addon de Alfa (ms) y de = cuál; c5/c10/c50 = cuántos
-- cuadros pasaron de 5/10/50 ms (C_AddOnProfiler, si el juego lo trae y responde).
--   N.Medidas.Entradas() -> el anillo      N.Medidas.Texto() -> líneas para el chat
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

-- (las cuentas del perfilador son desde que se abrió el juego: se guarda la de al entrar)
local actual, base, t0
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
	-- A los 30 s, fuera de pelea: lo que costó arrancar, la memoria y los primeros tirones.
	if N.Despues then
		N.Despues(ENTRADA_S, function()
			local function anotar()
				if not actual then return end
				actual.arranque = med.login and floor(med.login + 0.5) or nil
				actual.mem, actual.memA = memoria()
				actual.entrada = resta(M.Perfilador())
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
	if not actual.arranque and type(B) == "table" and B.medidas and B.medidas.login then actual.arranque = floor(B.medidas.login + 0.5) end
	-- 1.5.7 (H5): la memoria al salir (lo que creció en la sesión), con lo que más pesaba
	actual.memFin, actual.memFinA = memoria()
end
M.Entrar, M.Salir = entrar, salir -- (para el banco)

if type(B) == "table" and B.AlConectar then B.AlConectar(entrar) end
if N.Evento then N.Evento("PLAYER_LOGOUT", salir) end

-- Las líneas para el chat (las últimas `n`, la más nueva primero).
local function corto(nombre) return type(nombre) == "string" and (nombre:gsub("^Alfa_", "")) or "?" end
function M.Texto(n)
	local l = M.Entradas()
	local out = {}
	if #l == 0 then return out end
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
		end
	end
	return out
end

-- /alfa rendimiento: al terminar lo de siempre (Alfa_Bienvenida/Perfiles.lua), estas líneas.
if type(B) == "table" and B.AntesDeComando then
	B.AntesDeComando(function(nombre, resto)
		if nombre ~= "rendimiento" then return nil end
		local q = type(resto) == "string" and resto:match("^%s*(%S*)") or ""
		if q ~= "" then return nil end
		return function()
			for _, linea in ipairs(M.Texto(5)) do
				if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(linea) end
			end
		end
	end)
end
