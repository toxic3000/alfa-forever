-- Alfa - Mundo: los horarios de barcos de La Jauría (1.4.0, mejora 37; 1.5.0 con lo de Alfa).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Cada barco, zepelín y tranvía da vueltas fijas (su período, de las bases),
-- pero en qué punto de su vuelta va depende de cuándo arrancó el servidor:
-- nadie lo sabe hasta que alguien lo toma y Alfa mide su salida en el muelle
-- (motor/Alfa/Viaje/Aprende.lua). Con esto, cuando un lobo de tu hermandad
-- mide uno, todos tienen la cuenta real: la tarjeta del viaje dice «sale en
-- 1:20» en vez de «~3 min», y quién lo midió.
--
-- Cómo se comparte: con la red de La Jauría (AlfaManada.Red, tipo "t"), solo
-- por la hermandad; nunca a canales públicos ni por susurro. Todo mensaje
-- lleva la facción al final (la red la pone) y versión:
--   1t|S|2|<id>:<lado>:<salida>:<viaje>;...   tus salidas medidas (segundos del servidor)
--   1t|Q|2                                    «¿alguien midió algo?»
-- La 1.5.0 sube la versión a 2 (las salidas de Alfa; la 1 era el formato del
-- motor y ya no se lee: no se adivina un formato que no es el tuyo); una más
-- nueva que la tuya se ignora. Solo se comparte lo que TÚ mediste en este
-- reino en las últimas 6 horas, y lo que llega solo llena lo que no sabes
-- (lo tuyo siempre gana). Ajuste mundo.horariosManada (de fábrica, sí). Sin hermandad, nada.
--
--   Ho.Mios() -> { "id:lado:salida:viaje", ... }   Ho.Texto(entradas) ; Ho.Leer(campos) -> cuerpo | nil
--   Ho.Enviar() ; Ho.Preguntar() ; Ho.AlMensaje(clave, remitente, campos, canal) -> cuántas
--   Ho.Fuente(id de transporte) -> { nombre, t } | nil   quién te pasó su horario (la tarjeta lo dice)

local ADDON, M = ...
local N = AlfaNucleo

local type, ipairs, pairs, pcall, tonumber, tostring, floor = type, ipairs, pairs, pcall, tonumber, tostring, math.floor

local Ho = {}
M.Horarios = Ho

Ho.TIPO = "t"
Ho.VERSION = 2
local MAX_EDAD = 6 * 3600   -- s: un reinicio del servidor rehace las vueltas
local RESP_HUECO = 120      -- s entre dos respuestas a una pregunta
local TOPE = 220            -- letras por mensaje (la red tiene 255 con el prefijo y la facción)
local ultimaRespuesta = -math.huge
local fuentes = {}          -- id de transporte -> { nombre, t }

local function activo() return N.Ajuste("mundo.horariosManada") ~= false end
local function ahoraJuego() return GetTime and GetTime() or 0 end
local function viaje() return N.Viaje end
local function servidor()
	local t = GetServerTime and N.LeerNumero(GetServerTime())
	return t or (time and time()) or 0
end
local function reinoAhora()
	local V = viaje()
	return V and V._p and V._p.Reino and V._p.Reino() or "?"
end

local function red()
	local Ma = rawget(_G, "AlfaManada")
	local R = type(Ma) == "table" and rawget(Ma, "Red")
	if type(R) == "table" and type(R.EnviarHermandad) == "function" and type(R.Escuchar) == "function" then return R end
	return nil
end

local function enHermandad()
	if not IsInGuild then return false end
	local ok, si = pcall(IsInGuild)
	return ok and N.Si(si) or false
end

-- Tus salidas medidas de este reino, frescas (lo que aprendió N.Viaje).
function Ho.Mios()
	local V = viaje()
	local out = {}
	if not (V and V.Aprendido) then return out end
	local ok, ap = pcall(V.Aprendido)
	if not (ok and type(ap) == "table" and type(ap.barcos) == "table") then return out end
	local ahora, reino = servidor(), reinoAhora()
	for id, lados in pairs(ap.barcos) do
		for lado, b in pairs(lados) do
			local s, v, visto = tonumber(b.salida), tonumber(b.viaje), tonumber(b.visto)
			if b.propio and s and visto and b.reino == reino and ahora - visto <= MAX_EDAD and tonumber(id) then
				out[#out + 1] = ("%d:%s:%d:%d"):format(tonumber(id), tostring(lado), floor(s + 0.5), floor((v or 0) + 0.5))
			end
		end
	end
	table.sort(out)
	return out
end

-- Los mensajes de unas entradas (varios si no caben en uno).
function Ho.Texto(entradas)
	local mensajes, actual = {}, {}
	local base = "S|" .. Ho.VERSION .. "|"
	local largo = #base
	for _, e in ipairs(entradas or {}) do
		if largo + #e + 1 > TOPE and #actual > 0 then
			mensajes[#mensajes + 1] = base .. table.concat(actual, ";")
			actual, largo = {}, #base
		end
		actual[#actual + 1] = e
		largo = largo + #e + 1
	end
	if #actual > 0 then mensajes[#mensajes + 1] = base .. table.concat(actual, ";") end
	return mensajes
end

function Ho.Enviar()
	if not (activo() and enHermandad()) then return false end
	local R = red()
	if not R then return false end
	local mios = Ho.Mios()
	if #mios == 0 then return false end
	local algo = false
	for i, texto in ipairs(Ho.Texto(mios)) do
		local ok, r = pcall(R.EnviarHermandad, "mundo.horarios." .. i, Ho.TIPO, texto)
		algo = algo or (ok and r and true or false)
	end
	return algo
end

function Ho.Preguntar()
	if not (activo() and enHermandad()) then return false end
	local R = red()
	if not R then return false end
	local ok, r = pcall(R.EnviarHermandad, "mundo.horarios.q", Ho.TIPO, "Q|" .. Ho.VERSION)
	return ok and r and true or false
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------
-- campos = { "S", versión, "id:lado:salida:viaje;..." } -> el cuerpo | nil
function Ho.Leer(campos)
	if type(campos) ~= "table" or campos[1] ~= "S" then return nil end
	local v = tonumber(campos[2])
	if v ~= Ho.VERSION then return nil end
	local cuerpo = campos[3]
	if type(cuerpo) ~= "string" or cuerpo == "" or #cuerpo > 255 then return nil end
	if not cuerpo:match("^[%d:ab;]+$") then return nil end
	return cuerpo
end

local function nombreCorto(remitente)
	return type(remitente) == "string" and (remitente:match("^([^%-]+)") or remitente) or nil
end

function Ho.AlMensaje(_, remitente, campos, canal)
	if not activo() or canal ~= "GUILD" or type(campos) ~= "table" then return end
	if campos[1] == "Q" then
		local ahora = ahoraJuego()
		if ahora - ultimaRespuesta < RESP_HUECO then return end
		if #Ho.Mios() == 0 then return end
		ultimaRespuesta = ahora
		N.Una("mundo.horarios.respuesta", 3 + math.random() * 9, Ho.Enviar)
		return
	end
	local cuerpo = Ho.Leer(campos)
	local V = viaje()
	if not (cuerpo and V and V.Anotar) then return end
	local ahora = servidor()
	local quien = nombreCorto(remitente) or "?"
	local cuantas = 0
	for id, lado, salida, dura in cuerpo:gmatch("(%d+):([ab]):(%d+):(%d+)") do
		id, salida, dura = tonumber(id), tonumber(salida), tonumber(dura)
		-- (lo de hace más de 6 h no sirve: el servidor pudo reiniciar)
		if id and salida and ahora - salida <= MAX_EDAD and salida <= ahora + 60 then
			local ok, si = pcall(V.Anotar, "barco", { id = id, lado = lado, salida = salida, viaje = dura > 0 and dura or nil, visto = salida }, true)
			if ok and si then
				cuantas = cuantas + 1
				fuentes[id] = { nombre = quien, t = time and time() or 0 }
			end
		end
	end
	return cuantas
end

-- Quién te pasó el horario de un transporte (la tarjeta del viaje lo dice).
function Ho.Fuente(id)
	local f = id ~= nil and (fuentes[id] or fuentes[tonumber(id)])
	if not f then return nil end
	if (time and time() or 0) - (f.t or 0) > MAX_EDAD then fuentes[id] = nil return nil end
	return f
end

local escuchando = false
function Ho.Escuchar()
	if escuchando then return true end
	local R = red()
	if not R then return false end
	local ok, si = pcall(R.Escuchar, Ho.TIPO, Ho.AlMensaje, true)
	escuchando = ok and si and true or false
	return escuchando
end

-- La tarjeta del viaje pregunta por aquí (motor/Alfa/Nav/Arrow.lua: V.HorarioDeLaManada o AlfaMundo.HorarioDeLaManada).
local function horario(id) local f = Ho.Fuente(id) return f and f.nombre or nil end
if type(rawget(_G, "AlfaMundo")) == "table" then AlfaMundo.HorarioDeLaManada = horario end
if N.Viaje then N.Viaje.HorarioDeLaManada = horario end

if N.Escuchar then
	-- Lo que mediste tú (N.Viaje avisa NAV_TRANSIT(cambios, propio)): ya no es de otro, y se comparte.
	N.Escuchar("NAV_TRANSIT", function(cambios, propio)
		if propio and type(cambios) == "table" and next(cambios) then
			for id in pairs(cambios) do fuentes[id] = nil end
			if activo() then N.Una("mundo.horarios.envio", 5, Ho.Enviar) end
		end
	end)
	N.Escuchar("SETTING_CHANGED", function(path)
		if path == "mundo.horariosManada" and activo() then
			Ho.Escuchar()
			N.Una("mundo.horarios.pregunta", 2, Ho.Preguntar)
		end
	end)
end

N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial)
	Ho.Escuchar()
	if not (inicial and activo()) then return end
	-- Al entrar: lo tuyo (si mediste algo hace poco) y la pregunta, sin prisa.
	N.Una("mundo.horarios.envio", 45, Ho.Enviar)
	N.Una("mundo.horarios.pregunta", 60, Ho.Preguntar)
end)
