-- Alfa - La Jauría: los viajes que Alfa aprende, compartidos con tu hermandad (1.4.9).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- La red de viaje propia (N.Viaje, motor/Alfa/Viaje) mide al jugar lo que las
-- bases no saben: cuánto dura cada vuelo y cuándo sale y cuánto tarda cada
-- barco (V.Aprendido). Lo que mediste TÚ sale a tu hermandad por la Red
-- (tipo v, solo por GUILD, con la marca de facción de R.Enviar):
--   1v|f|<a>|<b>|<segundos>                un vuelo: del maestro a al b (sus números)
--   1v|b|<barco>|<a|b>|<salida>|<viaje>    un barco: desde qué muelle, a qué hora
--                                          del servidor salió y cuánto tardó
-- Nada de nombres: solo números (los nombres de los lugares los da el juego).
-- Las mismas reglas que «Alfa aprende Forever» (Aprende.lua):
--   * mismo interruptor: manada.aprendeCompartir (de fábrica, sí);
--   * lo de otro lobo vale cuando DOS lobos distintos dicen lo mismo (un vuelo
--     con menos de ACUERDO de diferencia; un barco con la misma salida dentro
--     de su horario y el mismo viaje); entonces entra con V.Anotar(..., true),
--     que solo llena lo que tú no sabes (lo tuyo manda);
--   * lo que llegó de otros nunca se vuelve a mandar (solo lo que mediste tú);
--   * frenos: POR_MINUTO mensajes de cada lobo por minuto y POR_SESION en la
--     sesión; de los tuyos, ENVIAR_SESION, uno cada 3 s, fuera de combate y
--     nunca dentro de una instancia; lo mismo sale una vez al día (REENVIAR)
--     o cuando cambia.
-- Quién dijo qué se recuerda solo en la sesión (no se guardan nombres).
--
--   Vj.Revisar() -> cuántos quedaron en turno     Vj.AlMensaje(...)   Vj.Resumen() -> texto | nil
--   Vj.Mensaje(tipo, datos) -> texto | nil        Vj.diag = { enviados, recibidos, aceptados, frenados, malos }

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID
local R = M.Red

local type, pairs, ipairs, tonumber, tostring, format, floor, abs, max, rawget, pcall =
	type, pairs, ipairs, tonumber, tostring, string.format, math.floor, math.abs, math.max, rawget, pcall

local Vj = {}
M.Viajes = Vj

Vj.TIPO = "v"
Vj.POR_MINUTO = 20
Vj.POR_SESION = 400
Vj.ENVIAR_SESION = 150
Vj.REENVIAR = 24 * 3600     -- lo mismo, una vez al día (para quien entró después)
Vj.ACUERDO = 0.15           -- un vuelo: hasta 15 % de diferencia (y al menos 5 s)
Vj.ACUERDO_BARCO = 25       -- un barco: su salida y su viaje, hasta 25 s
Vj.MAX_DICHOS = 300         -- lo que se recuerda de otros en la sesión
Vj.MAX_COLA = 200
Vj.diag = { enviados = 0, recibidos = 0, aceptados = 0, frenados = 0, malos = 0 }

local function on() return N.Get(ID, "aprendeCompartir") ~= false end
Vj.Activo = on

local function V()
	local v = N.Viaje
	return type(v) == "table" and type(v.Aprendido) == "function" and type(v.Anotar) == "function" and v or nil
end

local function ahora() return U.Ahora() end
local function reloj() return U.Reloj() end

-- Lo guardado (de la cuenta): lo que ya mandaste y lo que vino de otros.
--   enviados[k] = { v, t }   deOtros[k] = valor con que entró (si cambia, ya es tuyo)
local function datos()
	local d = N.Datos(ID)
	local x = type(d.viajes) == "table" and d.viajes or {}
	d.viajes = x
	x.enviados = type(x.enviados) == "table" and x.enviados or {}
	x.deOtros = type(x.deOtros) == "table" and x.deOtros or {}
	return x
end
Vj.Datos = datos

-- El período (s) de un barco, de la red de Alfa si ya está cargada.
local function periodo(id)
	local v = N.Viaje
	local P = type(v) == "table" and rawget(v, "_p")
	local red = type(P) == "table" and type(P.Red) == "function" and select(2, pcall(P.Red)) or nil
	if type(red) ~= "table" or type(red.transportes) ~= "table" then return nil end
	for _, t in ipairs(red.transportes) do
		if tonumber(t.id) == id then
			local p = tonumber(t.periodo)
			return p and p > 0 and p or nil
		end
	end
	return nil
end
Vj.Periodo = periodo

---------------------------------------------------------------------------
-- Lo que sale
---------------------------------------------------------------------------
local function entero(v)
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
	return floor(v + 0.5)
end

function Vj.Mensaje(tipo, x)
	if type(x) ~= "table" then return nil end
	if tipo == "f" then
		local a, b, s = entero(x.a), entero(x.b), entero(x.s)
		if not (a and b and s) then return nil end
		return format("1%s|f|%d|%d|%d", Vj.TIPO, a, b, s)
	elseif tipo == "b" then
		local id, sal, via = entero(x.id), entero(x.salida), entero(x.viaje)
		if not (id and (x.lado == "a" or x.lado == "b") and (sal or via)) then return nil end
		return format("1%s|b|%d|%s|%s|%s", Vj.TIPO, id, x.lado, sal and tostring(sal) or "", via and tostring(via) or "")
	end
	return nil
end

-- Lo que mediste tú: { { k, tipo, datos, valor } } (sin lo que vino de otros).
local function propios()
	local Vi = V()
	if not Vi then return {} end
	local ok, ap = pcall(Vi.Aprendido)
	if not ok or type(ap) ~= "table" then return {} end
	local d = datos()
	local out = {}
	for k, s in pairs(type(ap.vuelos) == "table" and ap.vuelos or {}) do
		local a, b = tostring(k):match("^(%d+):(%d+)$")
		s = tonumber(s)
		if a and s then
			local clave = "f:" .. a .. ":" .. b
			local otro = d.deOtros[clave]
			if otro ~= nil and tonumber(otro) == s then
				-- vino de otro y no lo has vuelto a medir
			else
				if otro ~= nil then d.deOtros[clave] = nil end
				out[#out + 1] = { clave, "f", { a = tonumber(a), b = tonumber(b), s = s }, tostring(entero(s)) }
			end
		end
	end
	for id, lados in pairs(type(ap.barcos) == "table" and ap.barcos or {}) do
		id = tonumber(id)
		for lado, x in pairs(type(lados) == "table" and lados or {}) do
			if id and (lado == "a" or lado == "b") and type(x) == "table" and (x.salida or x.viaje) then
				local clave = "b:" .. id .. ":" .. lado
				local valor = tostring(entero(x.salida) or "") .. ":" .. tostring(entero(x.viaje) or "")
				local otro = d.deOtros[clave]
				if otro ~= nil and otro == valor then
					-- de otro
				else
					if otro ~= nil then d.deOtros[clave] = nil end
					out[#out + 1] = { clave, "b", { id = id, lado = lado, salida = x.salida, viaje = x.viaje }, valor }
				end
			end
		end
	end
	table.sort(out, function(p, q) return p[1] < q[1] end)
	return out
end
Vj.Propios = propios

local cola, orden = {}, {}
local enviados = 0
function Vj.Pendientes() return #orden end

local salir
local function programar()
	if #orden == 0 then return end
	if N.UnaSiNo then N.UnaSiNo("manada.viajes", 3, salir, { fueraDeCombate = true }) end
end

salir = function()
	if not on() or not U.EnHermandad() or U.EnInstancia() then return end
	local k = table.remove(orden, 1)
	local x = k and cola[k]
	if k then cola[k] = nil end
	if x and enviados < Vj.ENVIAR_SESION and R.EnviarHermandad("v:" .. k, x.texto) then
		enviados = enviados + 1
		Vj.diag.enviados = Vj.diag.enviados + 1
		datos().enviados[k] = { x.valor, reloj() }
	end
	programar()
end
Vj.Salir = salir -- (para el banco)

-- Lo tuyo que tu hermandad aún no oyó (o cambió, o hace un día): a la cola.
function Vj.Revisar()
	if not on() or not U.EnHermandad() then return 0 end
	local d = datos()
	local t = reloj()
	for _, p in ipairs(propios()) do
		local k, tipo, x, valor = p[1], p[2], p[3], p[4]
		local e = d.enviados[k]
		local viejo = type(e) ~= "table" or e[1] ~= valor or t - (tonumber(e[2]) or 0) >= Vj.REENVIAR
		if viejo and not cola[k] and #orden < Vj.MAX_COLA then
			local texto = Vj.Mensaje(tipo, x)
			if texto then
				cola[k] = { texto = texto, valor = valor }
				orden[#orden + 1] = k
			end
		end
	end
	programar()
	return #orden
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------
local frenos = {} -- remitente -> { min, n, total }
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
	return f.n > Vj.POR_MINUTO or f.total > Vj.POR_SESION
end

local ENTERO = "^%d%d?%d?%d?%d?%d?%d?%d?%d?%d?$" -- hasta 10 cifras, sin signo: nada de nan, inf, 1e9 ni 0x10
local function leerEntero(s, minimo, maximo)
	if s == "" or s == nil then return nil, true end
	if type(s) ~= "string" or not s:match(ENTERO) then return nil, false end
	local v = tonumber(s)
	if not v or v < minimo or v > maximo then return nil, false end
	return v, true
end

-- Lo que dijo cada lobo en esta sesión: dichos[k] = { [remitente] = { datos, t } }
local dichos, nDichos = {}, 0
function Vj.Olvidar() dichos, nDichos, frenos = {}, 0, {} end -- (para el banco)

local function deAcuerdo(tipo, x, y, id)
	if tipo == "f" then
		return abs(x.s - y.s) <= max(5, Vj.ACUERDO * max(x.s, y.s))
	end
	if x.viaje and y.viaje and abs(x.viaje - y.viaje) > Vj.ACUERDO_BARCO then return false end
	if x.salida and y.salida then
		local d = abs(x.salida - y.salida)
		local p = periodo(id)
		if p then d = d % p if p - d < d then d = p - d end end
		if d > Vj.ACUERDO_BARCO then return false end
	elseif (x.salida ~= nil) ~= (y.salida ~= nil) and not (x.viaje and y.viaje) then
		return false
	end
	return true
end

local function anotar(tipo, k, x, y, id)
	local Vi = V()
	if not Vi then return false end
	local ok, si
	if tipo == "f" then
		local s = floor((x.s + y.s) / 2 + 0.5)
		ok, si = pcall(Vi.Anotar, "vuelo", { a = x.a, b = x.b, segundos = s }, true)
		if ok and si then datos().deOtros[k] = s end
	else
		local salida = (x.salida and y.salida) and max(x.salida, y.salida) or x.salida or y.salida
		local viaje = (x.viaje and y.viaje) and floor((x.viaje + y.viaje) / 2 + 0.5) or x.viaje or y.viaje
		ok, si = pcall(Vi.Anotar, "barco", { id = id, lado = x.lado, salida = salida, viaje = viaje }, true)
		if ok and si then
			-- Así queda guardado: si luego cambia, es que lo mediste tú.
			local ok2, ap = pcall(Vi.Aprendido)
			local b = ok2 and type(ap) == "table" and type(ap.barcos) == "table" and ap.barcos[id] and ap.barcos[id][x.lado]
			if type(b) == "table" then
				datos().deOtros[k] = tostring(entero(b.salida) or "") .. ":" .. tostring(entero(b.viaje) or "")
			end
		end
	end
	return ok and si and true or false
end

-- R.Oyentes.v: fn(clave, remitente, via, campos, canal)
function Vj.AlMensaje(clave, _, _, f, canal)
	if canal ~= "GUILD" or not on() or type(f) ~= "table" then return end
	Vj.diag.recibidos = Vj.diag.recibidos + 1
	if frenado(clave) then Vj.diag.frenados = Vj.diag.frenados + 1 return end
	local tipo = f[1]
	local k, x, id
	if tipo == "f" then
		local a = leerEntero(f[2], 1, 9999999)
		local b = leerEntero(f[3], 1, 9999999)
		local s = leerEntero(f[4], 10, 1800)
		if not (a and b and s) or a == b then Vj.diag.malos = Vj.diag.malos + 1 return end
		k, x = "f:" .. a .. ":" .. b, { a = a, b = b, s = s }
	elseif tipo == "b" then
		id = leerEntero(f[2], 1, 9999999)
		local lado = f[3]
		local sal, bien1 = leerEntero(f[4], 1000000000, 4000000000)
		local via, bien2 = leerEntero(f[5], 6, 899)
		if not (id and (lado == "a" or lado == "b") and bien1 and bien2 and (sal or via)) then Vj.diag.malos = Vj.diag.malos + 1 return end
		k, x = "b:" .. id .. ":" .. lado, { id = id, lado = lado, salida = sal, viaje = via }
	else
		Vj.diag.malos = Vj.diag.malos + 1
		return
	end
	-- Lo que ya sabes (tuyo o de antes) no se toca.
	local d = datos()
	local Vi = V()
	if not Vi then return end
	local ok, ap = pcall(Vi.Aprendido)
	if ok and type(ap) == "table" then
		if tipo == "f" and type(ap.vuelos) == "table" and ap.vuelos[x.a .. ":" .. x.b] then return "sabido" end
		if tipo == "b" and type(ap.barcos) == "table" and type(ap.barcos[id]) == "table" then
			local b = ap.barcos[id][x.lado]
			if type(b) == "table" and b.salida then return "sabido" end
		end
	end
	local lista = dichos[k]
	if not lista then
		if nDichos >= Vj.MAX_DICHOS then return "lleno" end
		lista = {}
		dichos[k] = lista
		nDichos = nDichos + 1
	end
	lista[clave] = { x = x, t = ahora() }
	for quien, otro in pairs(lista) do
		if quien ~= clave and deAcuerdo(tipo, x, otro.x, id) then
			dichos[k] = nil
			nDichos = nDichos - 1
			if anotar(tipo, k, x, otro.x, id) then
				Vj.diag.aceptados = Vj.diag.aceptados + 1
				return "nuevo"
			end
			return "sabido"
		end
	end
	return "espera"
end

R.Oyentes[Vj.TIPO] = Vj.AlMensaje
R.Libres[Vj.TIPO] = true -- llega por la hermandad aunque no compartas tu ubicación

---------------------------------------------------------------------------
-- Cuándo se mira lo nuevo: al entrar, al aterrizar y tras una pantalla de carga
---------------------------------------------------------------------------
local function luego(seg) if N.UnaSiNo then N.UnaSiNo("manada.viajesRevisar", seg, Vj.Revisar, { fueraDeCombate = true }) end end
N.AlConectar(function() luego(90) end)
N.Evento("PLAYER_CONTROL_GAINED", function() luego(20) end)
N.Evento("PLAYER_ENTERING_WORLD", function() luego(30) end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == ID .. ".aprendeCompartir" and not on() then
		for k in pairs(cola) do cola[k] = nil end
		for i = #orden, 1, -1 do orden[i] = nil end
	end
end)

-- Para /alfa aprende.
function Vj.Resumen()
	local vuelos, barcos, deOtros = 0, 0, 0
	for _, p in ipairs(propios()) do
		if p[2] == "f" then vuelos = vuelos + 1 else barcos = barcos + 1 end
	end
	for _ in pairs(datos().deOtros) do deOtros = deOtros + 1 end
	if vuelos + barcos + deOtros == 0 then return nil end
	return format(L["Viajes: mediste %d vuelos y %d salidas de barco; tu hermandad te enseñó %d."], vuelos, barcos, deOtros)
end
