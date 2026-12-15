-- Alfa - Núcleo: los errores de Alfa que se atrapan (1.2.9). toxic3000 / La
-- Jauría. GPL-3.0.
--
-- Alfa se pone delante del manejador de errores del juego (el de siempre,
-- BugSack/BugGrabber o el que haya) sin quitarlo: anota el error y se lo pasa
-- tal cual. Solo se anotan los errores cuyo mensaje o cuya pila nombran una
-- carpeta de Alfa (Alfa o Alfa_*, del autor de Alfa). Con BugGrabber (que no
-- deja cambiar el manejador) se escucha su aviso BugGrabber_BugGrabbed.
--
-- Se guardan en la cuenta (AlfaNucleoDB.errores), sin repetir: cada error una
-- vez, con cuántas veces salió, la versión de Alfa y cuándo fue la última.
-- Solo los últimos 30. Nunca llevan el nombre del personaje ni el reino.
--
--   N.Errores() -> { { msg, n, v, cuando, t, addon, pila }, ... }  el más nuevo al final
--   N.ErroresTexto() -> texto para copiar ("" si no hay)
--   N.BorrarErrores()
--   N.AnotarError(msg, pila) -> true si era de Alfa (lo usa el manejador; y las pruebas)
--   N.ManejadorErrores        el manejador que se pone delante del del juego
--   N.PasarError(err, pila)   (1.4.7, R2) un error atrapado con su pila (N.Correr)
--   N.PonerManejador()        (1.4.7, R4) vuelve a ponerse delante si otro se puso
--   N.PilaCorta(pila) -> "Alfa_X/a.lua:12 < Alfa_Y/b.lua:30" (hasta 3 líneas de Alfa)
--   N.VerErrores(como)        (1.4.7, R1) la ventana de /alfa errores
--                             (como = "copiar": con el texto ya seleccionado)
--   1.5.6 (C2, caja negra), junto a los errores y en la misma cuenta:
--   N.Intentar(clave, fn, ...) -> ok, ...   (Base.lua) un pcall que anota su falla en silencio
--   N.AnotarSilencio(clave, err), N.FallasEnSilencio()   lo que falló dentro de un N.Intentar
--   N.AnotarBloqueo(addon, fn), N.Bloqueos()              lo que el juego le bloqueó (guardado)
--   N.CajaNegraTexto() -> las listas para copiar (N.BorrarErrores las borra todas)
--   1.7.9 (12): N.AnotarSistema(clave, texto), N.AvisosDelSistema()   lo que Alfa avisa de sí misma y no es una
--       falla de su código (el testigo de guardado, «Alfa se destrabó solo»): su propia lista, para que la cuenta de
--       fallas solo cuente fallas. Lo de antes de la 1.7.9 con esas claves se pasa ahí al cargar.
--
-- /alfa errores: la lista para copiar, borrarla (/alfa errores borrar) y las
-- tareas de Alfa que se apagaron por fallar, con «Volver a encender» (Reloj.lua).

local ADDON, N = ...

local type, tostring, pairs, ipairs, pcall, format = type, tostring, pairs, ipairs, pcall, string.format

local MAX = 30
local MAX_LINEA = 300
local MAX_PILA = 3
local sesion = {}   -- lo que llegó antes de que el juego cargara lo guardado
local cargado = false

local function lista()
	if not cargado then return sesion end
	local d = N.Datos("errores")
	d.lista = type(d.lista) == "table" and d.lista or {}
	return d.lista
end

-- 1.5.6 (C2, caja negra): las otras dos listas de la cuenta, junto a la de los
-- errores (AlfaNucleoDB.errores): «silencio» (lo que falló dentro de un
-- N.Intentar) y «bloqueos» (lo que el juego le bloqueó a Alfa). Lo que llega
-- antes de cargar lo guardado espera aquí.
local pendientes = { silencio = {}, bloqueos = {}, sistema = {} }
local function listaDe(campo)
	if not cargado then return pendientes[campo] end
	local d = N.Datos("errores")
	d[campo] = type(d[campo]) == "table" and d[campo] or {}
	return d[campo]
end

-- Una carpeta de Alfa: "Alfa" o "Alfa_Algo", y si el juego dice su autor,
-- que sea el de Alfa (otro autor puede tener un addon "Alfa_Lo_Que_Sea").
local nuestras = {}
local function esNuestra(carpeta)
	if nuestras[carpeta] ~= nil then return nuestras[carpeta] end
	local si = carpeta == "Alfa" or carpeta:find("^Alfa_") ~= nil
	if si then
		local get = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
		local ok, autor = pcall(get, carpeta, "Author")
		-- Los paquetes de datos dicen "Alfa"; los módulos, "toxic3000 - La Jauria".
		if ok and type(autor) == "string" and autor ~= "" and autor ~= "Alfa"
			and not autor:lower():find("toxic3000", 1, true) then si = false end
	end
	nuestras[carpeta] = si
	return si
end

local function carpetaAlfa(s)
	if type(s) ~= "string" then return nil end
	for carpeta in s:gmatch("AddOns[/\\](Alfa[%w_]*)[/\\]") do
		if esNuestra(carpeta) then return carpeta end
	end
	return nil
end

local function cortar(s, n)
	if #s <= n then return s end
	return (s:sub(1, n - 3):gsub("[\192-\255][\128-\191]*$", "")) .. "..."
end

-- La primera línea, sin la ruta larga de la carpeta de addons.
local function limpiar(msg)
	local s = msg:match("^[^\n]*") or ""
	s = s:gsub('%[string "@?([^"]*)"%]', "%1")
	s = s:gsub("Interface[/\\]AddOns[/\\]", "")
	return cortar(s, MAX_LINEA)
end

-- 1.4.7 (R2): de la pila, las primeras líneas que son de Alfa (archivo:línea),
-- sin repetir y sin este archivo. Sirven para saber por dónde pasó el error
-- cuando el mensaje solo nombra la función del juego que falló.
function N.PilaCorta(pila)
	if issecretvalue and issecretvalue(pila) then return nil end
	if type(pila) ~= "string" or pila == "" then return nil end
	local out, visto = {}, {}
	for ruta, n in pila:gmatch("AddOns[/\\](Alfa[%w_]*[/\\][^:\"%]\n]+)[\"%]]*:(%d+)") do
		local carpeta = ruta:match("^(Alfa[%w_]*)")
		local l = ruta:gsub("\\", "/") .. ":" .. n
		if not visto[l] and not l:find("^Alfa_Nucleo/Errores%.lua") and carpeta and esNuestra(carpeta) then
			visto[l] = true
			out[#out + 1] = l
			if #out >= MAX_PILA then break end
		end
	end
	if #out == 0 then return nil end
	return table.concat(out, " < ")
end

-- 1.4.8 (R3): dónde estaba el jugador cuando falló, sin nada suyo (ni nombre
-- ni reino): la última página de Alfa que vio, si estaba en combate, el tipo
-- de instancia y la tarea del reloj que corría. -> { p, c, i, t } | nil
local function leible(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end
function N.ContextoError()
	local c = {}
	local O = rawget(N, "Ventana")
	local p = type(O) == "table" and leible(rawget(O, "ultimaVista"))
	if type(p) == "string" and p ~= "" then c.p = p:sub(1, 40) end
	local ok, enC = pcall(function() return InCombatLockdown and InCombatLockdown() end)
	if ok and leible(enC) == true then c.c = true end
	local ok2, dentro, tipo = false, nil, nil
	if type(IsInInstance) == "function" then ok2, dentro, tipo = pcall(IsInInstance) end
	dentro, tipo = leible(dentro), leible(tipo)
	if ok2 and dentro == true and type(tipo) == "string" and tipo ~= "" and tipo ~= "none" then c.i = tipo end
	local tarea = type(N.TareaActual) == "function" and N.TareaActual() or nil
	if type(tarea) == "string" and tarea ~= "" then c.t = tarea:sub(1, 60) end
	if next(c) == nil then return nil end
	return c
end

local function textoContexto(c)
	if type(c) ~= "table" then return nil end
	local out = {}
	if type(c.p) == "string" then out[#out + 1] = "página " .. c.p end
	if c.c then out[#out + 1] = "en combate" end
	if type(c.i) == "string" then out[#out + 1] = "instancia " .. c.i end
	if type(c.t) == "string" then out[#out + 1] = "tarea " .. c.t end
	if #out == 0 then return nil end
	return table.concat(out, ", ")
end
N.TextoContextoError = textoContexto

-- 1.6.2: ¿un error del juego en lo que Alfa toca (el mapa del mundo, las bolsas, el banco)? -> "mapa" | "bolsas" | nil
local DEL_JUEGO = { { "WorldMap", "mapa" }, { "MapCanvas", "mapa" }, { "ContainerFrame", "bolsas" }, { "BankFrame", "bolsas" },
	{ "Blizzard_Bank", "bolsas" }, { "Blizzard_Container", "bolsas" } }
function N.ErrorDelJuegoCercano(msg, pila)
	for _, s in ipairs({ msg, pila }) do
		if type(s) == "string" then
			for _, d in ipairs(DEL_JUEGO) do
				if s:find(d[1], 1, true) then return d[2] end
			end
		end
	end
	return nil
end

function N.AnotarError(msg, pila)
	if issecretvalue and (issecretvalue(msg) or issecretvalue(pila)) then return false end
	if type(msg) ~= "string" then
		if msg == nil then return false end
		msg = tostring(msg)
	end
	local carpeta = carpetaAlfa(msg) or carpetaAlfa(pila)
	if not carpeta then
		-- 1.6.2 (bug de Toxic: «el mapa o las bolsas dejan de funcionar, sin ningún aviso»): un error del mapa o de
		-- las bolsas DEL JUEGO, sin Alfa en la pila, no se anotaba, y el jugador no lo veía (scriptErrors apagado).
		-- Alfa toca esas ventanas: se anota aparte, en silencio, para saber qué pasó la próxima vez.
		local donde = N.ErrorDelJuegoCercano(msg, pila)
		if donde and N.AnotarSilencio then pcall(N.AnotarSilencio, "juego:" .. donde, msg) end
		return false
	end
	local linea = limpiar(msg)
	local corta = N.PilaCorta(pila)
	local okC, ctx = pcall(N.ContextoError)
	ctx = okC and ctx or nil
	local v = tostring(N.version or "dev")
	local l = lista()
	local t = time and time() or 0
	local cuando = date and date("%d/%m %H:%M") or ""
	for i = #l, 1, -1 do
		local e = l[i]
		if type(e) == "table" and e.msg == linea and e.v == v then
			table.remove(l, i)
			e.n, e.t, e.cuando = (tonumber(e.n) or 1) + 1, t, cuando
			if corta and not e.pila then e.pila = corta end
			if ctx then e.ctx = ctx end -- (el de la última vez)
			l[#l + 1] = e
			return true
		end
	end
	l[#l + 1] = { msg = linea, n = 1, v = v, t = t, cuando = cuando, addon = carpeta, pila = corta, ctx = ctx }
	while #l > MAX do table.remove(l, 1) end
	return true
end

function N.Errores() return lista() end

-- 1.5.6 (C2): lo que falló dentro de un N.Intentar (un pcall de Alfa que antes
-- se tragaba la falla): se anota en silencio, sin aviso ni ventana (puede ser en
-- plena pelea), una vez por clave y mensaje, con cuántas veces. Las últimas 20.
--   N.AnotarSilencio(clave, err) -> true | false
--   N.FallasEnSilencio() -> { { clave, msg, n, v, cuando, t, ctx }, ... }  (la más nueva al final)
local MAX_SILENCIO = 20
function N.AnotarSilencio(clave, err)
	if issecretvalue and (issecretvalue(clave) or issecretvalue(err)) then return false end
	if err == nil then return false end
	clave = type(clave) == "string" and clave:sub(1, 60) or "?"
	local linea = limpiar(type(err) == "string" and err or tostring(err))
	local v = tostring(N.version or "dev")
	local l = listaDe("silencio")
	local t = time and time() or 0
	for i = #l, 1, -1 do
		local e = l[i]
		if type(e) == "table" and e.clave == clave and e.msg == linea and e.v == v then
			-- (la misma otra vez: solo se cuenta; la hora y el lugar, a lo más cada minuto)
			e.n = (tonumber(e.n) or 1) + 1
			if t - (tonumber(e.t) or 0) >= 60 then
				e.t, e.cuando = t, date and date("%d/%m %H:%M") or ""
				local okC, ctx = pcall(N.ContextoError)
				if okC and ctx then e.ctx = ctx end
			end
			if i ~= #l then table.remove(l, i) l[#l + 1] = e end
			return true
		end
	end
	local okC, ctx = pcall(N.ContextoError)
	l[#l + 1] = { clave = clave, msg = linea, n = 1, v = v, t = t, cuando = date and date("%d/%m %H:%M") or "",
		ctx = okC and ctx or nil }
	while #l > MAX_SILENCIO do table.remove(l, 1) end
	return true
end
function N.FallasEnSilencio() return listaDe("silencio") end

-- 1.7.9 (12): los avisos del sistema (no son fallas del código de Alfa). Las mismas reglas que las fallas en
-- silencio: una vez por clave y texto, con cuántas veces; las últimas MAX_SISTEMA.
local MAX_SISTEMA = 20
function N.AnotarSistema(clave, texto)
	if issecretvalue and (issecretvalue(clave) or issecretvalue(texto)) then return false end
	if texto == nil then return false end
	clave = type(clave) == "string" and clave:sub(1, 60) or "?"
	local linea = limpiar(type(texto) == "string" and texto or tostring(texto))
	local v = tostring(N.version or "dev")
	local l = listaDe("sistema")
	local t = time and time() or 0
	for i = #l, 1, -1 do
		local e = l[i]
		if type(e) == "table" and e.clave == clave and e.msg == linea and e.v == v then
			e.n, e.t, e.cuando = (tonumber(e.n) or 1) + 1, t, date and date("%d/%m %H:%M") or ""
			if i ~= #l then table.remove(l, i) l[#l + 1] = e end
			return true
		end
	end
	l[#l + 1] = { clave = clave, msg = linea, n = 1, v = v, t = t, cuando = date and date("%d/%m %H:%M") or "" }
	while #l > MAX_SISTEMA do table.remove(l, 1) end
	return true
end
function N.AvisosDelSistema() return listaDe("sistema") end
-- ¿Es de las del sistema una clave que antes se anotaba entre las fallas? Con la clave «guardado» se anotaban dos
-- cosas: el testigo («perdido (N s)» / «otro (N s)», sí es del sistema) y lo que el juego no puede guardar
-- («funcion AlfaNucleoCharDB.x», es una falla de Alfa: se queda entre las fallas).
local function deSistema(clave, msg)
	if type(clave) ~= "string" then return false end
	if clave:find("^destrabado") then return true end
	return clave == "guardado" and type(msg) == "string" and (msg:find("^perdido %(") or msg:find("^otro %(")) ~= nil
end
N.EsAvisoDelSistema = deSistema

-- Borra las tres listas de la caja negra (errores, fallas en silencio y bloqueos).
function N.BorrarErrores()
	local l = lista()
	for i = #l, 1, -1 do l[i] = nil end
	for _, campo in ipairs({ "silencio", "bloqueos", "sistema" }) do
		local x = listaDe(campo)
		for i = #x, 1, -1 do x[i] = nil end
	end
end

local function lineaViejos()
	local n, desde = N.ErroresViejos()
	if n <= 0 then return nil end
	return format("+ %d de versiones viejas (desde %s)", n, tostring(desde or "?"))
end

function N.ErroresTexto()
	local l = lista()
	if #l == 0 then return "" end
	local out = { format("Alfa %s - %d", tostring(N.version or "dev"), #l) }
	out[#out + 1] = lineaViejos()
	for _, e in ipairs(l) do
		if type(e) == "table" then
			out[#out + 1] = format("%dx [%s] %s  %s", tonumber(e.n) or 1, tostring(e.v or "?"), tostring(e.cuando or ""), tostring(e.msg or ""))
			if type(e.pila) == "string" and e.pila ~= "" then out[#out + 1] = "    < " .. e.pila end
			local c = textoContexto(e.ctx)
			if c then out[#out + 1] = "    @ " .. c end
		end
	end
	return table.concat(out, "\n")
end

-- 1.5.6 (C2): la caja negra entera, para copiar: los errores, las fallas en
-- silencio y lo que el juego le bloqueó a Alfa ("" si no hay nada). Sin nombres.
function N.CajaNegraTexto()
	local out = {}
	local errores = N.ErroresTexto()
	if errores ~= "" then out[#out + 1] = errores end
	local s = listaDe("silencio")
	if #s > 0 then
		out[#out + 1] = format("Fallas en silencio - %d", #s)
		for _, e in ipairs(s) do
			if type(e) == "table" then
				out[#out + 1] = format("%dx [%s] %s  %s: %s", tonumber(e.n) or 1, tostring(e.v or "?"), tostring(e.cuando or ""),
					tostring(e.clave or "?"), tostring(e.msg or ""))
				local c = textoContexto(e.ctx)
				if c then out[#out + 1] = "    @ " .. c end
			end
		end
	end
	-- 1.7.9 (12): lo que Alfa avisó de sí misma (no son fallas)
	local si = listaDe("sistema")
	if #si > 0 then
		out[#out + 1] = format("Avisos del sistema - %d", #si)
		for _, e in ipairs(si) do
			if type(e) == "table" then
				out[#out + 1] = format("%dx [%s] %s  %s: %s", tonumber(e.n) or 1, tostring(e.v or "?"), tostring(e.cuando or ""),
					tostring(e.clave or "?"), tostring(e.msg or ""))
			end
		end
	end
	local b = listaDe("bloqueos")
	if #b > 0 then
		out[#out + 1] = format("Bloqueos del juego - %d", #b)
		for _, e in ipairs(b) do
			if type(e) == "table" then
				out[#out + 1] = format("%dx [%s] %s  %s en %s%s%s", tonumber(e.count) or 1, tostring(e.v or "?"), tostring(e.at or ""),
					tostring(e.fn or "?"), tostring(e.addon or "?"), e.where and (" < " .. tostring(e.where)) or "",
					e.c and ", en combate" or "")
			end
		end
	end
	if #out == 0 then return "" end
	if errores == "" then table.insert(out, 1, format("Alfa %s", tostring(N.version or "dev"))) end
	return table.concat(out, "\n")
end

---------------------------------------------------------------------------
-- El manejador: delante del que haya, nunca en su lugar
---------------------------------------------------------------------------
local previo        -- el que estaba cuando Alfa se puso delante (al que se pasa)
local original      -- 1.4.7 (R4): el primero que hubo (el del juego)
local dentro = false
local pasando = 0
local pilaPendiente -- 1.4.7 (R2): la pila que trae N.PasarError
local ultimoDirecto -- (lo anotado sin el manejador, para no contarlo dos veces)

local function manejador(msg, ...)
	-- 1.4.7 (R4): otro manejador que se puso encima de Alfa y nos llama de
	-- vuelta: el error ya se anotó; sigue al del juego y ahí termina.
	if pasando > 0 then
		if original and original ~= previo then return original(msg, ...) end
		return
	end
	if not dentro then
		dentro = true
		local pila = pilaPendiente
		pilaPendiente = nil
		if not pila or pila == "" then
			local okP, p = pcall(debugstack, 2, 20, 0)
			pila = okP and p or nil
		end
		pcall(N.AnotarError, msg, pila)
		dentro = false
	end
	if previo then
		pasando = pasando + 1
		local ok, r = pcall(previo, msg, ...)
		pasando = pasando - 1
		if ok then return r end
	end
end
N.ManejadorErrores = manejador

local function ponerManejador()
	if not (geterrorhandler and seterrorhandler) then return false end
	local ok, actual = pcall(geterrorhandler)
	if not ok or actual == manejador or type(actual) ~= "function" then return false end
	previo = actual
	if not original then original = actual end
	return pcall(seterrorhandler, manejador) and true or false
end
N.PonerManejador = ponerManejador
ponerManejador()

-- Para las pruebas: el manejador que estaba antes (al que se pasa el error).
function N.ManejadorPrevio() return previo end

-- 1.4.7 (R2): un error que Alfa atrapó (N.Correr) va al manejador del juego
-- con la pila de donde pasó, no la de donde se avisa.
function N.PasarError(err, pila)
	local ok, h = pcall(geterrorhandler)
	if ok and h == manejador then
		pilaPendiente = pila
		pcall(h, err)
		pilaPendiente = nil
		return
	end
	-- Otro manejador (BugGrabber no deja ponerse delante): Alfa lo anota aquí.
	if pcall(N.AnotarError, err, pila) then ultimoDirecto = limpiar(tostring(err or "")) end
	if ok and type(h) == "function" then pcall(h, err) end
end

-- 1.7.8 (19): lo de versiones viejas no tapa lo de ahora. Al cargar, los errores (y las fallas en
-- silencio y los bloqueos) de más de VERSIONES_VIVAS parches atrás salen de las listas y quedan
-- como una cuenta en AlfaNucleoDB.errores.viejos = { cuenta, desde (la versión más vieja) }:
-- /alfa errores, el informe y «Reportar» dicen solo lo de ahora y una línea con esa cuenta.
-- (Toxic tenía 6 errores de la 1.3.7 y la 1.3.9, ya arreglados, encima de los de la 1.7.6.)
N.VERSIONES_VIVAS = 2
local function numeroVersion(v)
	if type(v) ~= "string" then return nil end
	local a, b, c = v:match("^(%d+)%.(%d+)%.(%d+)")
	if not a then return nil end
	return tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
end
N.NumeroVersion = numeroVersion
local function esVieja(v, ahora)
	local x = numeroVersion(v)
	return x ~= nil and ahora ~= nil and ahora - x > N.VERSIONES_VIVAS
end
function N.ApartarErroresViejos()
	local ahora = numeroVersion(tostring(N.version or ""))
	if not ahora then return 0 end
	local d = N.Datos("errores")
	local viejos = type(d.viejos) == "table" and d.viejos or { cuenta = 0 }
	local movidos = 0
	for _, campo in ipairs({ "lista", "silencio", "bloqueos", "sistema" }) do
		local l = type(d[campo]) == "table" and d[campo] or {}
		for i = #l, 1, -1 do
			local e = l[i]
			if type(e) == "table" and esVieja(e.v, ahora) then
				table.remove(l, i)
				movidos = movidos + 1
				viejos.cuenta = (tonumber(viejos.cuenta) or 0) + (tonumber(e.n or e.count) or 1)
				local x = numeroVersion(viejos.desde)
				if not x or numeroVersion(e.v) < x then viejos.desde = e.v end
			end
		end
	end
	if movidos > 0 or (tonumber(viejos.cuenta) or 0) > 0 then d.viejos = viejos end
	return movidos
end
-- -> cuántas veces salieron errores de versiones viejas, y desde cuál (0 si nada)
function N.ErroresViejos()
	if not cargado then return 0 end
	local v = N.Datos("errores").viejos
	if type(v) ~= "table" then return 0 end
	return tonumber(v.cuenta) or 0, v.desde
end

local function alCargar()
	if cargado then return end
	cargado = true
	pcall(N.ApartarErroresViejos)
	local l = lista()
	for _, e in ipairs(sesion) do
		local repetido = false
		for _, x in ipairs(l) do
			if type(x) == "table" and x.msg == e.msg and x.v == e.v then
				x.n, x.t, x.cuando = (tonumber(x.n) or 1) + e.n, e.t, e.cuando
				repetido = true
			end
		end
		if not repetido then l[#l + 1] = e end
	end
	sesion = {}
	while #l > MAX do table.remove(l, 1) end
	-- 1.5.6 (C2): las fallas en silencio y los bloqueos de antes de cargar.
	for campo, tope in pairs({ silencio = MAX_SILENCIO, bloqueos = 20, sistema = MAX_SISTEMA }) do
		local guardada = listaDe(campo)
		for _, e in ipairs(pendientes[campo]) do guardada[#guardada + 1] = e end
		pendientes[campo] = {}
		while #guardada > tope do table.remove(guardada, 1) end
	end
	-- 1.7.9 (12): lo del sistema que antes se anotó entre las fallas en silencio, a su lista.
	local s, si = listaDe("silencio"), listaDe("sistema")
	for i = #s, 1, -1 do
		local e = s[i]
		if type(e) == "table" and deSistema(e.clave, e.msg) then
			table.remove(s, i)
			table.insert(si, 1, e)
		end
	end
	while #si > MAX_SISTEMA do table.remove(si, 1) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
local escuchaBG = false
ev:SetScript("OnEvent", function(self, evento, nombre)
	-- 1.4.7 (R4): otro addon puede cambiar el manejador al cargar o al entrar
	-- (sin pasarle el error a nadie): Alfa se vuelve a poner delante.
	ponerManejador()
	if evento == "ADDON_LOADED" then
		if nombre == ADDON then alCargar() end
		return
	end
	alCargar()
	-- BugGrabber no deja cambiar el manejador: se escucha su aviso. Si el
	-- nuestro sigue puesto, ya lo vimos (y no se cuenta dos veces).
	local BG = rawget(_G, "BugGrabber")
	if not escuchaBG and type(BG) == "table" and type(BG.RegisterCallback) == "function" then
		escuchaBG = true
		pcall(BG.RegisterCallback, N, "BugGrabber_BugGrabbed", function(_, e)
			local ok, actual = pcall(geterrorhandler)
			if ok and actual == manejador then return end
			if type(e) ~= "table" then return end
			if ultimoDirecto and type(e.message) == "string" and limpiar(e.message) == ultimoDirecto then
				ultimoDirecto = nil
				return
			end
			pcall(N.AnotarError, e.message, e.stack)
		end)
	end
end)

---------------------------------------------------------------------------
-- 1.4.7 (R1): /alfa errores. La lista para copiar, borrarla y las tareas que
-- el reloj de Alfa apagó por fallar (con «Volver a encender»).
---------------------------------------------------------------------------
local v, ui = nil, {}

local function textoDeApagadas()
	local K = N.Kit
	local L = K.L
	local t = N.TareasApagadas and N.TareasApagadas() or {}
	if #t == 0 then return nil, 0 end
	return N.Plural(#t, L["%d tarea de Alfa se apagó por fallar varias veces seguidas. Puedes volver a encenderla."],
		L["%d tareas de Alfa se apagaron por fallar varias veces seguidas. Puedes volver a encenderlas."]), #t
end

local function cuadroCopiar(padre)
	local K = N.Kit
	local ESP = K.ESP
	local c = CreateFrame("Frame", nil, padre)
	c:EnableMouse(true)
	c.caja = K.Caja(c, { fondo = "hundido", borde = "linea", corte = K.CORTE.control })
	local e = CreateFrame("EditBox", nil, c)
	c.Campo = e
	e:SetAutoFocus(false)
	e:SetMultiLine(true)
	K.Pintar(e, function(x)
		K.FuenteSegura(x, K.Cara("medium"), K.Tamano("nota"), "")
		x:SetTextColor(K.Color("texto"))
	end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, usuario)
		if usuario and self:GetText() ~= (c.texto or "") then
			self:SetText(c.texto or "")
			self:HighlightText()
		end
	end)
	e:SetScript("OnMouseUp", function(self) self:HighlightText() end)
	e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	if K.AlCopiar then K.AlCopiar(e, c) end
	c:SetScript("OnMouseDown", function() e:SetFocus() end)
	function c:Set(t)
		self.texto = t or ""
		e:SetText(self.texto)
		e:SetCursorPosition(0)
	end
	function c:Seleccionar() e:SetFocus() e:HighlightText() end
	function c:Acomodar(ancho)
		self:SetWidth(ancho)
		local lineas = 1
		for _ in tostring(self.texto or ""):gmatch("\n") do lineas = lineas + 1 end
		-- (una línea larga se parte en dos o tres al ancho de la caja)
		local largas = 0
		for l in (tostring(self.texto or "") .. "\n"):gmatch("([^\n]*)\n") do
			largas = largas + math.floor(#l / math.max(40, math.floor(ancho / 6)))
		end
		local alto = (lineas + largas) * (K.Tamano("nota") + 4) + 2 * ESP.m
		e:ClearAllPoints()
		e:SetPoint("TOPLEFT", self, "TOPLEFT", ESP.m, -ESP.m)
		e:SetWidth(math.max(60, ancho - 2 * ESP.m))
		e:SetHeight(alto - 2 * ESP.m)
		self:SetHeight(alto)
		return alto
	end
	return c
end

local function nuevoParrafo(padre, rol, color)
	local K = N.Kit
	local f = CreateFrame("Frame", nil, padre)
	f.Texto = K.Texto(f, rol or "nota", color or "textoSuave")
	f.Texto:SetPoint("TOPLEFT")
	function f:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho) self:SetHeight(h) return h end
	return f
end

-- (los textos nuevos de la 1.5.6 traen su inglés en motor/Alfa/Interfaz/TextosCalidad.lua)
local function T(s)
	local B = N.Base
	return type(B) == "table" and type(B.T) == "function" and B.T(s) or s
end

local function llenar()
	if not v then return end
	local K = N.Kit
	local L = K.L
	local l = lista()
	-- 1.5.6 (C2): la caja negra entera: errores, fallas en silencio y bloqueos.
	local texto = N.CajaNegraTexto()
	local nS, nB, nSi = #listaDe("silencio"), #listaDe("bloqueos"), #listaDe("sistema")
	local apagadas, nApagadas = textoDeApagadas()
	ui.copiar:Set(texto)
	K.Mostrar(ui.copiar, texto ~= "")
	local partes = {}
	if #l > 0 then partes[#partes + 1] = N.Plural(#l, L["%d error atrapado"], L["%d errores atrapados"]) end
	if nS > 0 then partes[#partes + 1] = N.Plural(nS, T("%d falla en silencio"), T("%d fallas en silencio")) end
	if nB > 0 then partes[#partes + 1] = N.Plural(nB, T("%d bloqueo del juego"), T("%d bloqueos del juego")) end
	-- 1.7.9 (12): su propia línea (no son fallas de Alfa)
	if nSi > 0 then partes[#partes + 1] = N.Plural(nSi, L["%d aviso del sistema"], L["%d avisos del sistema"]) end
	partes[#partes + 1] = L["Toca «Copiar», luego Ctrl+C, y pégalo en tu reporte. No lleva tu nombre ni tu reino."]
	K.Escribir(ui.resumen.Texto, texto ~= "" and table.concat(partes, "  \194\183  ") or "")
	K.Mostrar(ui.resumen, texto ~= "")
	K.Escribir(ui.explica.Texto, (nS + nB > 0) and T("Las fallas en silencio son cosas que Alfa intentó y no salieron (no te avisó para no interrumpirte); los bloqueos, lo que el juego no le dejó hacer. Las dos le sirven a Toxic para arreglarlo.") or "")
	K.Mostrar(ui.explica, nS + nB > 0)
	K.Escribir(ui.apagadas.Texto, apagadas or "")
	K.Mostrar(ui.apagadas, nApagadas > 0)
	K.Mostrar(ui.encender, nApagadas > 0)
	-- 1.4.8 (R6): los cambios de una versión nueva que fallaron 3 veces y se saltaron.
	local saltadas = N.MigracionesSaltadas and N.MigracionesSaltadas() or {}
	K.Escribir(ui.migraciones.Texto, #saltadas > 0 and N.Plural(#saltadas,
		L["%d cambio de tus ajustes de una versión nueva falló tres veces y lo dejé pendiente. Puedes reintentarlo."],
		L["%d cambios de tus ajustes de una versión nueva fallaron tres veces y los dejé pendientes. Puedes reintentarlos."]) or "")
	K.Mostrar(ui.migraciones, #saltadas > 0)
	K.Mostrar(ui.reintentar, #saltadas > 0)
	if ui.vacio.Set then
		ui.vacio:Set({ lobo = "dormido", titulo = L["Todo en orden"], texto = L["Alfa no ha atrapado ningún error."], sinSalida = true })
	end
	K.Mostrar(ui.vacio, texto == "" and nApagadas == 0 and #saltadas == 0)
	if ui.botonCopiar then ui.botonCopiar:SetActivo(texto ~= "") end
	if ui.botonBorrar then ui.botonBorrar:SetActivo(texto ~= "") end
	if v.alAcomodar then v.alAcomodar() end
end

local function acomodar()
	if not (v and v:IsShown() and ui.pila) then return end
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

local function armar()
	local K = N.Kit
	local L = K.L
	v = K.Ventana({ nombre = "AlfaErrores", titulo = L["Errores atrapados"], icono = "ic-lista", ancho = 640, alto = 480, desplazar = true,
		alAbrir = function() llenar() end })
	v:SetTitulo(L["Errores atrapados"], L["Lo que falló en Alfa, para mandárselo a Toxic"], "ic-lista")
	v.alAcomodar = acomodar
	local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
	ui.pila = p
	ui.resumen = p:Agregar(nuevoParrafo(p, "nota", "textoSuave"))
	ui.copiar = p:Agregar(cuadroCopiar(p), { espacio = K.ESP.s })
	ui.explica = p:Agregar(nuevoParrafo(p, "nota", "textoSuave"), { espacio = K.ESP.s })
	ui.apagadas = p:Agregar(nuevoParrafo(p, "cuerpo", "texto"), { espacio = K.ESP.l })
	ui.encender = p:Agregar(K.Boton(p, L["Volver a encender"], function()
		if N.ReencenderTarea then N.ReencenderTarea() end
		K.Aviso({ titulo = L["Las volví a encender"], icono = "ic-exito", lya = false })
		llenar()
	end, { tipo = "secundario" }), { espacio = K.ESP.s })
	ui.encender.alfaAnchoPropio = true
	ui.migraciones = p:Agregar(nuevoParrafo(p, "cuerpo", "texto"), { espacio = K.ESP.l })
	ui.reintentar = p:Agregar(K.Boton(p, L["Reintentar"], function()
		local _, quedan = 0, 0
		if N.ReintentarMigraciones then _, quedan = N.ReintentarMigraciones() end
		if quedan == 0 then
			K.Aviso({ titulo = L["Listo: tus ajustes quedaron al día"], icono = "ic-exito", lya = false })
		else
			K.Aviso({ titulo = L["Todavía falla"], texto = L["Copia la lista de errores y mándasela a Toxic."], icono = "ic-aviso", lya = false })
		end
		llenar()
	end, { tipo = "secundario" }), { espacio = K.ESP.s })
	ui.reintentar.alfaAnchoPropio = true
	ui.vacio = p:Agregar(K.Vacio(p, {}), { espacio = K.ESP.l })
	ui.botonCopiar = K.Boton(v, L["Copiar"], function() ui.copiar:Seleccionar() end, { tipo = "primario" })
	ui.botonBorrar = K.Boton(v, L["Borrar la lista"], function()
		N.BorrarErrores()
		K.Aviso({ titulo = L["Lista de errores borrada"], icono = "ic-cerrar", lya = false })
		llenar()
	end, { tipo = "secundario" })
	v:SetPie({ ui.botonBorrar, ui.botonCopiar }, { K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" }) })
end

function N.VerErrores(como)
	if not N.Kit then return nil end
	if not v then armar() end
	v:Abrir()
	llenar()
	if como == "copiar" and ui.copiar:IsShown() then ui.copiar:Seleccionar() end
	return v
end
function N.VentanaErrores() return v end

if N.Comando then
	N.Comando("errores", function(resto)
		local q = type(resto) == "string" and resto:lower():match("^%s*(%S*)") or ""
		if q == "borrar" or q == "clear" then
			N.BorrarErrores()
			local K = N.Kit
			if K and K.Aviso then K.Aviso({ titulo = K.L["Lista de errores borrada"], icono = "ic-cerrar", lya = false }) end
			if v and v:IsShown() then llenar() end
			return
		end
		N.VerErrores((q == "copiar" or q == "copy") and "copiar" or nil)
	end, (N.Kit and N.Kit.L or N.Textos(N.EN))["tus errores de Alfa: verlos y copiarlos para tu reporte (/alfa errores borrar los quita)"])
end

---------------------------------------------------------------------------
-- 1.5.0: lo que el juego le bloqueó a Alfa (ADDON_ACTION_BLOCKED y
-- ADDON_ACTION_FORBIDDEN), propio: era la lista del motor. Las repetidas juntas.
-- 1.5.6 (C2, caja negra): se guardan en la cuenta (AlfaNucleoDB.errores.bloqueos,
-- las últimas 20, con la versión y si fue en pelea): antes vivían solo en la
-- sesión (5) y al salir del juego no quedaba rastro. /alfa errores las muestra.
--   N.Bloqueos() -> { { addon, fn, where, count, at, v, c, t }, ... }   (la más nueva al final; solo leer)
---------------------------------------------------------------------------
do
	local MAX_BLOQUEOS = 20
	local function deAlfa(addon)
		return type(addon) == "string" and (addon == "Alfa" or addon:find("^Alfa_") ~= nil)
	end
	-- Dónde: el primer archivo de Alfa en la pila que no es este.
	local function donde()
		if type(debugstack) ~= "function" then return nil end
		local ok, pila = pcall(debugstack, 3, 40, 0)
		if not ok or type(pila) ~= "string" then return nil end
		for ruta, linea in pila:gmatch("AddOns[/\](Alfa[%w_]*[/\][^:\"%]\n]-%.lua)\"?%]?:(%d+)") do
			local rel = ruta:gsub("\\", "/")
			if not rel:find("Alfa_Nucleo/Errores.lua", 1, true) then return rel .. ":" .. linea end
		end
		return nil
	end
	local function enPelea()
		local ok, si = pcall(function() return InCombatLockdown and InCombatLockdown() end)
		return ok and not (issecretvalue and issecretvalue(si)) and si == true or nil
	end
	function N.AnotarBloqueo(addon, fn)
		if issecretvalue and (issecretvalue(addon) or issecretvalue(fn)) then return false end
		if not deAlfa(addon) then return false end
		fn = tostring(fn or "?"):sub(1, 80)
		local where = donde()
		local v = tostring(N.version or "dev")
		local at = date and date("%d/%m %H:%M:%S") or "?"
		local bloqueos = listaDe("bloqueos")
		for i = 1, #bloqueos do
			local e = bloqueos[i]
			if type(e) == "table" and e.addon == addon and e.fn == fn and e.where == where and (e.v == nil or e.v == v) then
				table.remove(bloqueos, i)
				e.count, e.at, e.v, e.t = (tonumber(e.count) or 1) + 1, at, v, time and time() or 0
				e.c = e.c or enPelea()
				bloqueos[#bloqueos + 1] = e
				return true
			end
		end
		bloqueos[#bloqueos + 1] = { addon = addon, fn = fn, where = where, count = 1, at = at, v = v, c = enPelea(),
			t = time and time() or 0 }
		while #bloqueos > MAX_BLOQUEOS do table.remove(bloqueos, 1) end
		return true
	end
	function N.Bloqueos() return listaDe("bloqueos") end
	if N.Evento then
		N.Evento("ADDON_ACTION_BLOCKED", function(_, addon, fn) N.AnotarBloqueo(addon, fn) end)
		N.Evento("ADDON_ACTION_FORBIDDEN", function(_, addon, fn) N.AnotarBloqueo(addon, fn) end)
	end
	-- 1.7.7 (T10, el canario de los bloqueos silenciosos): HideUIPanel/ShowUIPanel y compañía, llamados por un
	-- addon en pelea, no disparan ADDON_ACTION_BLOCKED: el juego solo dice «Acción de interfaz bloqueada»
	-- (DisplayInterfaceActionBlockedMessage, UIParent.lua) y nadie sabía quién fue. Se anota solo si un archivo
	-- de Alfa está en la pila (la vía de ADDON_ACTION_BLOCKED también lo llama, pero desde el evento del juego:
	-- esa ya se anotó arriba y aquí no cuenta dos veces). fn = «silencioso».
	--   N.BloqueosSilenciosos() -> cuántos van en esta sesión
	local silenciosos = 0
	function N.BloqueosSilenciosos() return silenciosos end
	local function canario()
		local addon, archivo = nil, donde()
		if not archivo then return end
		addon = archivo:match("^(Alfa[%w_]*)/")
		if not addon then return end
		silenciosos = silenciosos + 1
		N.AnotarBloqueo(addon, "silencioso")
	end
	if type(hooksecurefunc) == "function" and type(rawget(_G, "DisplayInterfaceActionBlockedMessage")) == "function" then
		pcall(hooksecurefunc, "DisplayInterfaceActionBlockedMessage", function() pcall(canario) end)
	end
end
