-- Alfa - Núcleo: el testigo de guardado y el guardián de lo guardado (1.5.8). toxic3000 / La Jauría. GPL-3.0.
--
-- ¿Se guardó tu última salida? El juego escribe lo de Alfa al salir o con /reload; si se cae, se
-- cierra a la fuerza o se apaga la PC, lo de esa sesión no se guarda. Alfa no sabía distinguir «no
-- jugaste» de «jugaste y no se guardó» (en la 1.5.8 hubo que sacarlo a mano de los registros de
-- Windows: docs/notas-1.5.8/analisis-guardado.md). El testigo compara el tiempo jugado del servidor
-- (el /played que Alfa_Inicio/Jugado.lua pide al entrar, callado) con lo que Alfa dejó guardado:
--   esperado = jugado.total + (la última vez que Alfa te vio - jugado.en)
--   hueco    = /played de ahora - esperado - lo que llevas desde que cargó Alfa
--     de -60 a 120 s   «tu última salida se guardó bien»
--     más de 120 s     «Alfa no vio N min de juego de este personaje» (se cerró sin guardar, o sin Alfa)
--     menos de -60 s   «lo guardado es de antes»: un respaldo u otra PC
-- Lo de antes se lee de AlfaNucleoCharDB.inicio al cargar el Núcleo (ADDON_LOADED), antes de que
-- Alfa_Inicio lo cambie. Nada nuevo se guarda: todo sale de lo que ya guardan Jugado.lua y Sesion.lua.
--
--   N.UltimoGuardado() -> { estado, hueco, fin, texto }
--       estado = "esperando" (aún no llega el /played) | "bien" | "perdido" | "otro" | "sinDatos"
--   N.RevisarGuardado(op) -> { problemas = { { tipo, ruta }, ... }, pesos = { [variable] = bytes },
--                               total = bytes, valores = n, cortado = bool }
--       El guardián: recorre las variables guardadas de Alfa y anota lo que el juego no puede guardar
--       (un valor secreto, una función, un marco, un hilo, una tabla con metatabla, un ciclo, una
--       clave que no es texto ni número, NaN o infinito, un texto de más de 20 000 letras).
--       op.tope (nodos, de fábrica 400 000); op.compartidas: anota también las tablas que están en
--       dos lugares (el juego las escribe dos veces; al volver son dos tablas distintas).
--       Lo usa el banco (REVISA_GUARDADO en tools/banco/comun.lua) y «Abrirlo» en /alfa confirmar.
-- Un punto en /alfa confirmar («¿Se guardó tu última salida?») dice qué pasó. Si algo se perdió, una
-- línea en el chat (una vez) y en la caja negra de /alfa errores.

local ADDON, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pairs, tostring, tonumber, format, floor, getmetatable = type, pairs, tostring, tonumber, string.format, math.floor, getmetatable

local G = {}
N.Guardado = G

local BIEN_MIN, BIEN_MAX = -60, 120 -- s
local VARIABLES = { "AlfaDB", "AlfaCharDB", "AlfaIdiomaDB", "AlfaNucleoDB", "AlfaRespaldosDB", "AlfaNucleoCharDB" }
G.VARIABLES = VARIABLES

local function num(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return tonumber(v)
end
local function ahora() return time and time() or 0 end

---------------------------------------------------------------------------
-- El testigo
---------------------------------------------------------------------------
local previo, cargaEn
local resultado = { estado = "esperando" }

-- Lo que dejó guardado la última sesión: { total, en, fin } | nil
local function leerPrevio()
	local c = type(AlfaNucleoCharDB) == "table" and AlfaNucleoCharDB.inicio
	if type(c) ~= "table" then return nil end
	local j = c.jugado
	if type(j) ~= "table" or not (num(j.total) and num(j.en)) then return nil end
	-- 1.7.9 (1): el fin y la sesión de la que es (cuándo empezó), para saber si el /played es de esa misma.
	local fin, inicio
	local a = c.actual
	if type(a) == "table" then fin, inicio = num(a.visto), num(a.inicio) end
	local ses = c.sesiones
	local s = type(ses) == "table" and ses[#ses]
	if type(s) == "table" and num(s.fin) and (not fin or num(s.fin) > fin) then fin, inicio = num(s.fin), num(s.inicio) end
	if not fin or fin < num(j.en) then return nil end
	-- 1.7.9 (1): el /played de otra sesión (de antes) no sirve: entre esa y la última pasó el tiempo que no
	-- jugaste y salía «lo guardado es de antes» (el 14/12: «otro (-26228 s)», justo 7 h 17 min fuera).
	-- Misma sesión: Jugado.lua anota cuál (j.sesion); lo de antes de la 1.7.9, por la hora en que empezó.
	local misma
	if num(j.sesion) then misma = inicio ~= nil and num(j.sesion) == inicio
	else misma = inicio ~= nil and num(j.en) >= inicio end
	return { total = num(j.total), en = num(j.en), fin = fin, otraSesion = not misma or nil }
end
G._LeerPrevio = leerPrevio -- (para el banco)
-- Lo que se leyó al cargar (para el banco y /alfa confirmar): { total, en, fin } | nil, y cuándo cargó
function G.Previo() return previo, cargaEn end

local function duracion(s)
	if N.Duracion then
		local ok, t = pcall(N.Duracion, s, true)
		if ok and type(t) == "string" then return t end
	end
	return format("%d min", floor(s / 60 + 0.5))
end

local function texto(r)
	if r.estado == "bien" then
		return format(L["Tu última salida se guardó bien: el tiempo jugado del juego y el que guardó Alfa difieren %d s."], floor(r.hueco + 0.5))
	elseif r.estado == "perdido" then
		return format(L["Alfa no vio %s de juego de este personaje: la última vez el juego se cerró sin guardar (se cayó, se cerró a la fuerza o se apagó la PC) o jugaste sin Alfa."], duracion(r.hueco))
	elseif r.estado == "otro" then
		return L["Lo que Alfa tiene guardado es de antes de tu último juego: viene de un respaldo o de otra PC."]
	elseif r.estado == "sinDatos" then
		return L["Alfa aún no tiene con qué comparar: lo sabrá la próxima vez que entres (con «Tiempo jugado» prendido)."]
	end
	return L["Alfa lo sabe unos segundos después de entrar, cuando el juego le da tu tiempo jugado."]
end

local function registrar()
	if not N.Confirmar then return end
	N.Confirmar("nucleo", { {
		id = "guardado", area = L["Ajustes"], titulo = L["¿Se guardó tu última salida?"],
		texto = texto(resultado) .. "\n\n" .. L["1. Juega unos minutos y sal del juego como siempre.\n2. Entra otra vez y abre /alfa confirmar.\nFunciona si: este punto dice que tu última salida se guardó bien. Si cierras el juego a la fuerza (Administrador de tareas), al volver dice cuántos minutos no vio."],
		abrir = function() G.Contar() end,
	} })
end

-- 1.8.9 (9): lo perdido era una línea de chat con palabras técnicas y sin salida. Ahora un aviso callado con lo que pasó
-- en palabras de todos los días y un botón que abre el punto de /alfa confirmar. Sin K.Aviso (el banco viejo), el chat.
function G.AvisarPerdido()
	local K = N.Kit
	local r = resultado
	if K and K.Aviso then
		K.Aviso({ id = "nucleo.guardadoPerdido", icono = "ic-info", prioridad = 3, sirve = 900, lya = false,
			titulo = L["La última vez no se guardó todo"],
			texto = format(L["El juego se cerró antes de guardar y Alfa no vio %s de lo que jugaste. Lo que guardaste antes sigue ahí."], duracion(r.hueco or 0)),
			acciones = { { texto = L["Ver qué pasó"], alClic = function()
				local C = rawget(_G, "AlfaConfirmar")
				if type(C) == "table" and type(C.Abrir) == "function" then C.Abrir("guardado") end
			end } } })
	elseif N.Imprimir then
		N.Imprimir(r.texto)
	end
end

function N.UltimoGuardado()
	resultado.texto = texto(resultado)
	return resultado
end

-- Lo que dice el /played contra lo guardado (el primero de la sesión)
function G.Comparar(total)
	total = num(total)
	if not total or resultado.estado ~= "esperando" then return resultado end
	if not previo or previo.otraSesion then
		-- (1.7.9, 1: un /played de otra sesión no se compara: la próxima vez sí)
		resultado.estado = "sinDatos"
	else
		local esperado = previo.total + (previo.fin - previo.en)
		local hueco = total - esperado - math.max(0, ahora() - (cargaEn or ahora()))
		resultado.hueco, resultado.fin = hueco, previo.fin
		if hueco > BIEN_MAX then resultado.estado = "perdido"
		elseif hueco < BIEN_MIN then resultado.estado = "otro"
		else resultado.estado = "bien" end
	end
	resultado.texto = texto(resultado)
	registrar()
	if resultado.estado == "perdido" or resultado.estado == "otro" then
		-- (1.7.9, 12: es un aviso del sistema, no una falla del código: va en su propia lista)
		local anotar = N.AnotarSistema or N.AnotarSilencio
		if anotar then anotar("guardado", format("%s (%d s)", resultado.estado, floor(resultado.hueco or 0))) end
		if resultado.estado == "perdido" then G.AvisarPerdido() end
	end
	if N.Emitir then N.Emitir("ALFA_GUARDADO", resultado.estado) end
	return resultado
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:RegisterEvent("TIME_PLAYED_MSG")
	f:SetScript("OnEvent", function(self, ev, a)
		if ev == "ADDON_LOADED" then
			if a == ADDON then
				cargaEn = ahora()
				local ok, p = pcall(leerPrevio)
				previo = ok and p or nil
				self:UnregisterEvent("ADDON_LOADED")
			end
		else
			pcall(G.Comparar, a)
		end
	end)
end
registrar()

---------------------------------------------------------------------------
-- El guardián
---------------------------------------------------------------------------
local TEXTO_MAX = 20000
-- 1.9.1 (23): los únicos textos largos a propósito, lo que se guarda en su forma corta: los precios (Comercio/Precios.lua) y
-- las dos copias comprimidas (Respaldos.lua). Con su propio tope: 4 000 precios son 71 KB y la copia de la limpieza, 87.
local EMPACADOS = { "^AlfaNucleoDB%.comercio%.reinos%..+%.[phb]s$", "^AlfaNucleoDB%.comercio%.reinos%..+%.ps2$",
	"^AlfaRespaldosDB%.limpieza%.z$", "^AlfaRespaldosDB%.datos%.z$" }
local EMPACADO_MAX = 250000
local function topeDe(ruta)
	for _, p in ipairs(EMPACADOS) do if ruta:find(p) then return EMPACADO_MAX end end
	return TEXTO_MAX
end

function N.RevisarGuardado(op)
	op = op or {}
	local tope = tonumber(op.tope) or 400000
	local out = { problemas = {}, pesos = {}, total = 0, valores = 0, cortado = false }
	local vistos, nodos = {}, 0
	local function mal(tipo, ruta)
		local p = out.problemas
		if #p < 200 then p[#p + 1] = { tipo = tipo, ruta = ruta } end
	end
	local peso = 0
	local function recorrer(v, ruta, enCamino)
		nodos = nodos + 1
		if nodos > tope then out.cortado = true return end
		if issecretvalue and issecretvalue(v) then mal("secreto", ruta) return end
		local t = type(v)
		if t == "string" then
			peso = peso + #v + 3
			if #v > TEXTO_MAX and #v > topeDe(ruta) then mal("texto", ruta) end
			out.valores = out.valores + 1
		elseif t == "number" then
			peso = peso + 8
			if v ~= v or v == math.huge or v == -math.huge then mal("numero", ruta) end
			out.valores = out.valores + 1
		elseif t == "boolean" then
			peso = peso + 5
			out.valores = out.valores + 1
		elseif t == "table" then
			if enCamino[v] then mal("ciclo", ruta) return end
			if vistos[v] then
				if op.compartidas then mal("compartida", ruta .. " = " .. vistos[v]) end
				return
			end
			if getmetatable(v) ~= nil then mal("metatabla", ruta) end
			vistos[v] = ruta
			enCamino[v] = true
			peso = peso + 4
			for k, x in pairs(v) do
				if out.cortado then break end
				local tk = type(k)
				local sub
				if issecretvalue and issecretvalue(k) then
					mal("clave", ruta .. ".?")
				elseif tk == "string" then
					sub = ruta .. "." .. k
					peso = peso + #k + 5
				elseif tk == "number" and k == k and k ~= math.huge and k ~= -math.huge then
					sub = ruta .. "[" .. tostring(k) .. "]"
					peso = peso + 6
				else
					mal("clave", ruta .. "[" .. tk .. "]")
				end
				if sub then recorrer(x, sub, enCamino) end
			end
			enCamino[v] = nil
		elseif t == "function" then mal("funcion", ruta)
		elseif t == "userdata" then mal("userdata", ruta)
		elseif t == "thread" then mal("hilo", ruta)
		end
	end
	for _, nombre in ipairs(op.variables or VARIABLES) do
		local v = rawget(_G, nombre)
		if v ~= nil then
			peso = 0
			recorrer(v, nombre, {})
			out.pesos[nombre] = peso
			out.total = out.total + peso
		end
	end
	return out
end

-- «Abrirlo» en /alfa confirmar: lo del testigo y lo que dice el guardián, en el chat.
function G.Contar()
	local r = N.UltimoGuardado()
	local say = N.Imprimir or print
	say(r.texto)
	local ok, g = pcall(N.RevisarGuardado)
	if not ok or type(g) ~= "table" then return end
	if #g.problemas == 0 then
		say(format(L["Lo que Alfa guarda está sano: %d valores, %d KB."], g.valores, floor(g.total / 1024 + 0.5)))
	else
		local p = g.problemas[1]
		-- 1.8.9 (2): con su botón «Ver las fallas» (antes mandaba a escribir /alfa errores). Sin K.Aviso, el chat.
		local K = N.Kit
		local t = format(L["Alfa tiene %d cosas que el juego no puede guardar (la primera: %s, %s)."], #g.problemas, tostring(p.ruta), tostring(p.tipo))
		if K and K.Aviso then
			K.Aviso({ id = "nucleo.guardadoProblemas", icono = "ic-info", prioridad = 3, sirve = 600, lya = false,
				titulo = L["Algo no se puede guardar"], texto = t,
				acciones = { { texto = L["Ver las fallas"], alClic = function() if N.VerErrores then N.VerErrores("copiar") end end } } })
		else
			say(t)
		end
		-- (1.7.9, 12: esto SÍ es una falla del código de Alfa —un dato que el juego no puede guardar y se pierde al
		-- salir—: va entre las fallas, con su propia clave para no confundirse con el aviso del testigo)
		if N.AnotarSilencio then
			for i = 1, math.min(5, #g.problemas) do
				N.AnotarSilencio("guardado.datos", g.problemas[i].tipo .. " " .. g.problemas[i].ruta)
			end
		end
	end
end
