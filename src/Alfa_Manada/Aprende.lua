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
--   1g|q|<qid>|<tipo>|<id>|<cuántos>|...  (1.5.6, F1) los objetivos de una misión con los ids que se
--                                         aprendieron (id 0 = no se sabe); hasta 8 objetivos
--   1g|z|<qid>|<k>|<c>|<wx>|<wy>          (1.5.6, F1) dónde se cumple el objetivo k (0 = la zona del
--                                         mapa del juego); sale con la espera de los lugares
--   1g|j|<mapa>|<encuentro>|<npc>|<orden>|<plano>|<x>|<y>|<total>|<final>
--                                         (1.5.6, F4) un jefe de una mazmorra de Forever: mapa de la
--                                         instancia, su encuentro, su PNJ, su orden, su lugar en el
--                                         plano (x, y en milésimas) y, si se sabe, cuántos jefes tiene
--                                         y el encuentro del último
--   1g|k|<npc>|<objeto>|<objeto>|...      (1.5.6, F4) lo que soltó ese jefe (hasta VENDE_POR_MENSAJE)
--                                         Un Alfa de antes tira q, z, j y k como «malos», sin más.
--   1g|e|<mapa>|<plano>|<x>|<y>           (1.5.7, H5) la entrada de una mazmorra de Forever: el mapa
--                                         de la instancia y el punto del mapa de la zona (x, y en
--                                         décimas de %); sale con la espera de los lugares. Un Alfa
--                                         de antes lo tira como «malo».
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
	elseif tipo == "k" then
		-- 1.5.6 (F4): lo que soltó un jefe de Forever (mismo tope que lo que vende un comerciante)
		local partes = {}
		for _, v in ipairs(type(dato.ve) == "table" and dato.ve or {}) do
			local s = n(v)
			if s ~= "" and #partes < Ma.VENDE_POR_MENSAJE then partes[#partes + 1] = s end
		end
		if #partes == 0 then return nil end
		return format("1%s|k|%d|%s", Ma.TIPO, id, concat(partes, "|"))
	elseif tipo == "q" then
		-- 1.5.6 (F1): los objetivos con sus ids (tipo|id|cuántos por objetivo)
		local ob = type(dato.ob) == "table" and dato.ob or {}
		if #ob < 3 or #ob % 3 ~= 0 or #ob > 24 then return nil end
		local partes = {}
		for i = 1, #ob do partes[i] = n(ob[i]) ~= "" and n(ob[i]) or "0" end
		return format("1%s|q|%d|%s", Ma.TIPO, id, concat(partes, "|"))
	elseif tipo == "z" then
		if not (tonumber(dato.k) and tonumber(dato.c) and tonumber(dato.wx) and tonumber(dato.wy)) then return nil end
		return format("1%s|z|%d|%s|%s|%s|%s", Ma.TIPO, id, n(dato.k), n(dato.c), n(dato.wx), n(dato.wy))
	elseif tipo == "j" then
		-- 1.5.6 (F4): un jefe de una mazmorra de Forever (id = el mapa de la instancia)
		if not tonumber(dato.enc) then return nil end
		return format("1%s|j|%d|%s|%s|%s|%s|%s|%s|%s|%s", Ma.TIPO, id, n(dato.enc), n(dato.npc), n(dato.orden), n(dato.ui),
			n(dato.x), n(dato.y), n(dato.total), n(dato.final))
	elseif tipo == "e" then
		-- 1.5.7 (H5): la entrada de una mazmorra de Forever (id = el mapa de la instancia)
		if not (tonumber(dato.ui) and tonumber(dato.x) and tonumber(dato.y)) then return nil end
		return format("1%s|e|%d|%s|%s|%s", Ma.TIPO, id, n(dato.ui), n(dato.x), n(dato.y))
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
local ACEPTA = { m = true, p = true, o = true, c = true, v = true, q = true, z = true, j = true, k = true, e = true }
function Ma.AlAprender(tipo, id, dato)
	if not ACEPTA[tipo] then return end
	if not on() or not U.EnHermandad() then return end
	-- 1.5.5 (H2): lo que vende un comerciante sale en pedazos de Ma.VENDE_POR_MENSAJE (siempre los
	-- mismos para la misma lista: así dos lobos que vieron lo mismo mandan lo mismo), con la espera
	-- de los lugares (decir a quién le compras es decir dónde estás).
	-- 1.5.6 (F4): lo que soltó un jefe de Forever (k) sale igual, con la espera de las criaturas.
	if tipo == "v" or tipo == "k" then
		local ve = type(dato) == "table" and type(dato.ve) == "table" and dato.ve or {}
		local parte = 0
		for i = 1, #ve, Ma.VENDE_POR_MENSAJE do
			local trozo = {}
			for j = i, math.min(#ve, i + Ma.VENDE_POR_MENSAJE - 1) do trozo[#trozo + 1] = ve[j] end
			parte = parte + 1
			local texto = Ma.Mensaje(tipo, id, { ve = trozo })
			local k = tipo .. ":" .. tostring(id) .. ":" .. parte
			if texto then
				if not cola[k] then
					if #orden >= Ma.MAX_COLA then return end
					orden[#orden + 1] = k
				end
				cola[k] = { texto = texto, listo = ahora() + (tipo == "k" and Ma.ESPERA_CRIATURA or Ma.ESPERA_LUGAR) }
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
	-- 1.5.6: varios jefes de la misma mazmorra (j) y varios lugares del mismo objetivo (z) no se pisan en la cola.
	if tipo == "j" then k = k .. ":" .. tostring(dato.enc) end
	if tipo == "z" then
		k = k .. ":" .. tostring(dato.k) .. ":" .. tostring(math.floor((tonumber(dato.wx) or 0) / 30)) .. ":" .. tostring(math.floor((tonumber(dato.wy) or 0) / 30))
	end
	if not cola[k] then
		if #orden >= Ma.MAX_COLA then return end
		orden[#orden + 1] = k
	end
	-- (1.5.3: una criatura espera ESPERA_CRIATURA s: así sale con todos los niveles que viste juntos)
	-- (1.5.6: los objetivos con sus ids (q), enseguida, como la misión; un jefe (j), como una criatura)
	local espera = (tipo == "m" or tipo == "q") and 0 or (tipo == "c" or tipo == "j") and Ma.ESPERA_CRIATURA or Ma.ESPERA_LUGAR
	cola[k] = { texto = texto, listo = ahora() + espera }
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
	elseif tipo == "k" then
		-- 1.5.6 (F4): objeto|objeto|... lo que soltó un jefe de Forever (id = su PNJ)
		local ve = {}
		for i = 3, #f do
			local v = entero(f[i], 1, 9999999)
			if not v then Ma.diag.malos = Ma.diag.malos + 1 return end
			ve[#ve + 1] = v
		end
		if #ve == 0 or #ve > Ma.VENDE_POR_MENSAJE then Ma.diag.malos = Ma.diag.malos + 1 return end
		dato.ve = ve
	elseif tipo == "q" then
		-- 1.5.6 (F1): tipo|id|cuántos por objetivo (tipo 1-3; id 0 = no se sabe)
		if id > 1000000 or (#f - 2) < 3 or (#f - 2) % 3 ~= 0 or (#f - 2) > 24 then Ma.diag.malos = Ma.diag.malos + 1 return end
		local ob = {}
		for i = 3, #f, 3 do
			local t = entero(f[i], 1, 3)
			local x = entero(f[i + 1], 0, 16777215)
			local c = entero(f[i + 2], 1, 999)
			if not (t and x and c) then Ma.diag.malos = Ma.diag.malos + 1 return end
			ob[#ob + 1], ob[#ob + 2], ob[#ob + 3] = t, x, c
		end
		dato.ob = ob
	elseif tipo == "z" then
		-- 1.5.6 (F1): objetivo|c|wx|wy
		if id > 1000000 then Ma.diag.malos = Ma.diag.malos + 1 return end
		local k = entero(f[3], 0, 8)
		local c = entero(f[4], 0, 99999)
		local wx = entero(f[5], -99999, 99999)
		local wy = entero(f[6], -99999, 99999)
		if not (k and c and wx and wy) then Ma.diag.malos = Ma.diag.malos + 1 return end
		dato.k, dato.c, dato.wx, dato.wy = k, c, wx, wy
	elseif tipo == "j" then
		-- 1.5.6 (F4): encuentro|npc|orden|plano|x|y|total|final (vacío = no se sabe; x, y en milésimas)
		local RANGOS = { { "enc", 1, 99999 }, { "npc", 1, 16777215 }, { "orden", 1, 40 }, { "ui", 1, 99999 },
			{ "x", 0, 1000 }, { "y", 0, 1000 }, { "total", 1, 40 }, { "final", 1, 99999 } }
		for i, x in ipairs(RANGOS) do
			local v, bien = entero(f[i + 2], x[2], x[3])
			if not bien then Ma.diag.malos = Ma.diag.malos + 1 return end
			dato[x[1]] = v
		end
		if not dato.enc or (dato.x ~= nil) ~= (dato.y ~= nil) or (dato.x and not dato.ui) then Ma.diag.malos = Ma.diag.malos + 1 return end
	elseif tipo == "e" then
		-- 1.5.7 (H5): plano|x|y (x, y en décimas de %: 0-1000)
		local ui = entero(f[3], 1, 99999)
		local x = entero(f[4], 0, 1000)
		local y = entero(f[5], 0, 1000)
		if not (ui and x and y) or id > 99999 then Ma.diag.malos = Ma.diag.malos + 1 return end
		dato.ui, dato.x, dato.y = ui, x, y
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
	-- 1.5.6 (F4): los jefes de las mazmorras de Forever (Alfa_Mazmorras/Aprender.lua).
	-- (el texto, ya en tu idioma, lo arma Mazmorras)
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) == "table" and type(Mz.AprendidoTexto) == "function" then
		local ok, t = pcall(Mz.AprendidoTexto)
		if ok and type(t) == "string" and t ~= "" then table.insert(lineas, 2, t) end
	end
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
