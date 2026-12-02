-- Alfa - Manada: lo que Alfa aprende de Forever, compartido con la hermandad (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que Alfa aprende mientras juegas (Alfa_Nucleo/Aprende.lua: quién da y
-- recibe cada misión, su nivel, experiencia y dinero, la anterior de la cadena,
-- dónde están los PNJ y los objetos del mundo que las bases no tienen) sale a
-- tu hermandad por la Red (tipo g, solo por GUILD), y lo de los demás entra:
--   1g|m|<qid>|<da>|<recibe>|<nivel>|<xp>|<dinero>|<anterior>   (vacío = no se sabe;
--                                         da/recibe: PNJ > 0, objeto del mundo < 0)
--   1g|p|<npc>|<c>|<wx>|<wy>              un lugar de un PNJ (al mundo, enteros)
--   1g|o|<objeto>|<c>|<wx>|<wy>           un lugar de un objeto del mundo
--   1g|c|<npc>|<tipo>|<nivel mín>|<nivel máx>|<rango>|<desuella>   (1.5.3) una criatura de Forever:
--                                         tipo 1 bestia..., rango 0-4, desuella 1 si alguien la desolló
--                                         (un Alfa de antes lo tira como «malo», sin más)
--                                         1.5.5: desuella 0 = a alguien no se le dejó desollar
--                                         (el error del juego en dos cuerpos); vale con dos lobos
--   1g|v|<npc>|<objeto>|<objeto>|...      (1.5.5, H2) lo que vende un comerciante y las bases no
--                                         dicen (hasta VENDE_POR_MENSAJE por mensaje; sale con la
--                                         espera de los lugares); vale con dos lobos que digan lo mismo
-- Con la marca de facción (R.Enviar): la otra facción ni lo oye.
-- Lo que llega vale solo cuando DOS lobos distintos dicen lo mismo, o si ya lo
-- viste tú (Ap.DeLaManada). Nada de nombres: ni el tuyo ni el del PNJ (cada
-- quien lo ve en su idioma).
-- Los lugares salen ESPERA_LUGAR segundos después de aprenderlos: así nadie
-- sabe dónde estás tú ahora. Nada sale en combate ni dentro de instancias.
-- Frenos: como mucho POR_MINUTO mensajes de cada lobo por minuto y POR_SESION
-- en la sesión; de los tuyos, ENVIAR_SESION.
-- Ajuste manada.aprendeCompartir (de fábrica, sí), en La Jauría.
--
--   Ma.Pendientes() -> n ; Ma.Mensaje(tipo, id, dato) -> texto | nil ; Ma.AlMensaje(...)
--   Ma.diag = { enviados, recibidos, aceptados, frenados, malos }
--   /alfa aprende   cuánto aprendió Alfa y si lo compartes

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID
local R = M.Red

local type, pairs, ipairs, tonumber, tostring, format, concat = type, pairs, ipairs, tonumber, tostring, string.format, table.concat

local Ma = {}
M.Aprende = Ma

Ma.TIPO = "g"
Ma.ESPERA_LUGAR = 300
Ma.ESPERA_CRIATURA = 120 -- 1.5.3
Ma.POR_MINUTO = 30
Ma.POR_SESION = 600
Ma.ENVIAR_SESION = 300
Ma.MAX_COLA = 200
Ma.VENDE_POR_MENSAJE = 20 -- 1.5.5 (H2): objetos de un comerciante por mensaje (cabe de sobra en 255)
Ma.diag = { enviados = 0, recibidos = 0, aceptados = 0, frenados = 0, malos = 0 }

N.Fabrica(ID, { aprendeCompartir = true })
local function on() return N.Get(ID, "aprendeCompartir") ~= false end
Ma.Activo = on

local function Ap() return N.Aprende end
local function ahora() return U.Ahora() end

---------------------------------------------------------------------------
-- Lo que sale
---------------------------------------------------------------------------
local function n(v)
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then return "" end
	return tostring(math.floor(v + 0.5))
end

function Ma.Mensaje(tipo, id, dato)
	id = tonumber(id)
	if not id or type(dato) ~= "table" then return nil end
	if tipo == "m" then
		return format("1%s|m|%d|%s|%s|%s|%s|%s|%s", Ma.TIPO, id, n(dato.d), n(dato.r), n(dato.n), n(dato.x), n(dato.o), n(dato.a))
	elseif tipo == "p" or tipo == "o" then
		if not (tonumber(dato.c) and tonumber(dato.wx) and tonumber(dato.wy)) then return nil end
		return format("1%s|%s|%d|%s|%s|%s", Ma.TIPO, tipo, id, n(dato.c), n(dato.wx), n(dato.wy))
	elseif tipo == "c" then
		if not (tonumber(dato.ct) or tonumber(dato.l1) or tonumber(dato.ds)) then return nil end
		return format("1%s|c|%d|%s|%s|%s|%s|%s", Ma.TIPO, id, n(dato.ct), n(dato.l1), n(dato.l2), n(dato.rk), n(dato.ds))
	elseif tipo == "v" then
		-- 1.5.5 (H2): lo que vende un comerciante (dato.ve, hasta Ma.VENDE_POR_MENSAJE objetos: Ma.AlAprender parte la lista)
		local partes = {}
		for _, v in ipairs(type(dato.ve) == "table" and dato.ve or {}) do
			local s = n(v)
			if s ~= "" and #partes < Ma.VENDE_POR_MENSAJE then partes[#partes + 1] = s end
		end
		if #partes == 0 then return nil end
		return format("1%s|v|%d|%s", Ma.TIPO, id, concat(partes, "|"))
	end
	return nil
end

local cola, orden = {}, {} -- clave -> { texto, listo }; claves en turno
local enviados = 0

function Ma.Pendientes() return #orden end

local salir
local function programar()
	if #orden == 0 then return end
	if N.UnaSiNo then N.UnaSiNo("manada.aprende", 3, salir, { fueraDeCombate = true }) end
end

salir = function()
	if not on() or not U.EnHermandad() or U.EnInstancia() then return end
	local t = ahora()
	for i = 1, #orden do
		local k = orden[i]
		local x = cola[k]
		if x and t >= x.listo then
			table.remove(orden, i)
			cola[k] = nil
			if enviados < Ma.ENVIAR_SESION and R.EnviarHermandad("g:" .. k, x.texto) then
				enviados = enviados + 1
				Ma.diag.enviados = Ma.diag.enviados + 1
			end
			break
		end
	end
	programar()
end
Ma.Salir = salir -- (para el banco)

-- Algo nuevo que viste tú (Núcleo, Ap.AlAprender).
function Ma.AlAprender(tipo, id, dato)
	if tipo ~= "m" and tipo ~= "p" and tipo ~= "o" and tipo ~= "c" and tipo ~= "v" then return end
	if not on() or not U.EnHermandad() then return end
	-- 1.5.5 (H2): lo que vende un comerciante sale en pedazos de Ma.VENDE_POR_MENSAJE (siempre los
	-- mismos para la misma lista: así dos lobos que vieron lo mismo mandan lo mismo), con la espera
	-- de los lugares (decir a quién le compras es decir dónde estás).
	if tipo == "v" then
		local ve = type(dato) == "table" and type(dato.ve) == "table" and dato.ve or {}
		local parte = 0
		for i = 1, #ve, Ma.VENDE_POR_MENSAJE do
			local trozo = {}
			for j = i, math.min(#ve, i + Ma.VENDE_POR_MENSAJE - 1) do trozo[#trozo + 1] = ve[j] end
			parte = parte + 1
			local texto = Ma.Mensaje("v", id, { ve = trozo })
			local k = "v:" .. tostring(id) .. ":" .. parte
			if texto then
				if not cola[k] then
					if #orden >= Ma.MAX_COLA then return end
					orden[#orden + 1] = k
				end
				cola[k] = { texto = texto, listo = ahora() + Ma.ESPERA_LUGAR }
			end
		end
		programar()
		return
	end
	-- 1.5.3: de las criaturas solo lo que sirve para desollar (bestias o desolladas).
	-- (1.5.5: también las que no se dejaron desollar, ds = 0)
	if tipo == "c" and not (type(dato) == "table" and (tonumber(dato.ct) == 1 or tonumber(dato.ds) == 1 or tonumber(dato.ds) == 0)) then return end
	local texto = Ma.Mensaje(tipo, id, dato)
	if not texto then return end
	local k = tipo .. ":" .. tostring(id)
	if not cola[k] then
		if #orden >= Ma.MAX_COLA then return end
		orden[#orden + 1] = k
	end
	-- (1.5.3: una criatura espera ESPERA_CRIATURA s: así sale con todos los niveles que viste juntos)
	cola[k] = { texto = texto, listo = ahora() + (tipo == "m" and 0 or tipo == "c" and Ma.ESPERA_CRIATURA or Ma.ESPERA_LUGAR) }
	programar()
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------
local frenos = {} -- clave -> { min, n, total }
local function frenado(clave)
	local t = ahora()
	local f = frenos[clave]
	if not f then
		if U.Podar then U.Podar(frenos, 600, t, "min") end
		f = { min = t, n = 0, total = 0 }
		frenos[clave] = f
	end
	if t - f.min >= 60 then f.min, f.n = t, 0 end
	f.n, f.total = f.n + 1, f.total + 1
	return f.n > Ma.POR_MINUTO or f.total > Ma.POR_SESION
end

local ENTERO = "^%-?%d%d?%d?%d?%d?%d?%d?%d?%d?$" -- hasta 9 cifras: nada de nan, inf, 1e9 ni 0x10
local function entero(s, minimo, maximo)
	if s == "" or s == nil then return nil, true end
	if type(s) ~= "string" or not s:match(ENTERO) then return nil, false end
	local v = tonumber(s)
	if not v or v < minimo or v > maximo then return nil, false end
	return v, true
end

-- R.Oyentes.g: fn(clave, remitente, via, campos, canal)
function Ma.AlMensaje(clave, _, _, f, canal)
	if canal ~= "GUILD" or not on() then return end
	local Apr = Ap()
	if not (Apr and Apr.DeLaManada) then return end
	Ma.diag.recibidos = Ma.diag.recibidos + 1
	if frenado(clave) then Ma.diag.frenados = Ma.diag.frenados + 1 return end
	local tipo = f[1]
	local id = entero(f[2], 1, 16777215)
	if not id then Ma.diag.malos = Ma.diag.malos + 1 return end
	local dato = {}
	if tipo == "m" then
		if id > 1000000 then Ma.diag.malos = Ma.diag.malos + 1 return end
		local RANGOS = { d = { -16777215, 16777215 }, r = { -16777215, 16777215 }, n = { 1, 100 },
			x = { 1, 999999 }, o = { 0, 99999999 }, a = { 1, 1000000 } }
		local campos = { "d", "r", "n", "x", "o", "a" }
		local alguno = false
		for i, k in ipairs(campos) do
			local v, bien = entero(f[i + 2], RANGOS[k][1], RANGOS[k][2])
			if not bien then Ma.diag.malos = Ma.diag.malos + 1 return end
			if v and v ~= 0 then dato[k] = v alguno = true end
		end
		if not alguno then return end
	elseif tipo == "p" or tipo == "o" then
		local c = entero(f[3], 0, 99999)
		local wx = entero(f[4], -99999, 99999)
		local wy = entero(f[5], -99999, 99999)
		if not (c and wx and wy) then Ma.diag.malos = Ma.diag.malos + 1 return end
		dato.c, dato.wx, dato.wy = c, wx, wy
	elseif tipo == "c" then
		-- 1.5.3: tipo;nivel mín;nivel máx;rango;desuella (vacío = no se sabe)
		local RANGOS = { { "ct", 1, 15 }, { "l1", 1, 100 }, { "l2", 1, 100 }, { "rk", 0, 4 }, { "ds", 0, 1 } }
		for i, x in ipairs(RANGOS) do
			local v, bien = entero(f[i + 2], x[2], x[3])
			if not bien then Ma.diag.malos = Ma.diag.malos + 1 return end
			dato[x[1]] = v
		end
		if dato.l1 and dato.l2 and dato.l1 > dato.l2 then Ma.diag.malos = Ma.diag.malos + 1 return end
		if not (dato.ct or dato.l1 or dato.ds ~= nil) then return end
	elseif tipo == "v" then
		-- 1.5.5 (H2): objeto|objeto|... (de 1 a Ma.VENDE_POR_MENSAJE ids de objeto)
		local ve = {}
		for i = 3, #f do
			local v = entero(f[i], 1, 9999999)
			if not v then Ma.diag.malos = Ma.diag.malos + 1 return end
			ve[#ve + 1] = v
		end
		if #ve == 0 or #ve > Ma.VENDE_POR_MENSAJE then Ma.diag.malos = Ma.diag.malos + 1 return end
		dato.ve = ve
	else
		Ma.diag.malos = Ma.diag.malos + 1
		return
	end
	local r = Apr.DeLaManada(tipo, id, dato, clave)
	if r == "nuevo" then Ma.diag.aceptados = Ma.diag.aceptados + 1 end
	return r
end

R.Oyentes[Ma.TIPO] = Ma.AlMensaje
R.Libres[Ma.TIPO] = true -- llega por la hermandad aunque no compartas tu ubicación

if N.Aprende and N.Aprende.AlAprender then
	N.Aprende.AlAprender(function(tipo, id, dato) Ma.AlAprender(tipo, id, dato) end)
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == ID .. ".aprendeCompartir" and not on() then
		for k in pairs(cola) do cola[k] = nil end
		for i = #orden, 1, -1 do orden[i] = nil end
	end
end)

---------------------------------------------------------------------------
-- /alfa aprende
---------------------------------------------------------------------------
function Ma.Resumen()
	local Apr = Ap()
	local c = Apr and Apr.Cuantos and Apr.Cuantos() or {}
	local lineas = {
		format(L["Alfa aprendió de Forever: %d misiones, %d PNJ, %d objetos del mundo y el botín de %d."],
			c.misiones or 0, c.pnj or 0, c.objetos or 0, c.botin or 0),
		on() and L["Lo compartes con tu hermandad (Ajustes > La Jauría)."] or L["No lo compartes con tu hermandad (Ajustes > La Jauría)."],
	}
	-- 1.5.5 (H2): lo que venden los comerciantes de Forever que viste (Alfa_Nucleo/Aprende.lua).
	local nv = Apr and Apr.CuantosVende and Apr.CuantosVende() or 0
	if nv > 0 then table.insert(lineas, 2, format(L["Y lo que venden %d comerciantes que viste en Forever."], nv)) end
	-- 1.4.9: los vuelos y barcos medidos (Viajes.lua), con el mismo interruptor.
	local Vj = M.Viajes
	local viajes = Vj and Vj.Resumen and Vj.Resumen()
	if viajes then table.insert(lineas, 2, viajes) end
	return concat(lineas, "\n"), lineas
end

N.Comando("aprende", function()
	local _, lineas = Ma.Resumen()
	for _, l in ipairs(lineas) do N.Imprimir(l) end
end, L["lo que Alfa aprendió de Forever (misiones, PNJ y botín que las bases no traen)"])
