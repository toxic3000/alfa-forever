-- Alfa - La Jauría: los mensajes entre los Alfa de la manada.
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Mensajes de addon ocultos con el prefijo propio "AlfaManada". Solo hablan
-- quienes aceptaron compartir su ubicación con La Jauría (manada.compartir):
-- quien no comparte no envía ni recibe nada (y su grupo se sigue viendo con
-- la API del juego).
--
-- Por dónde (R.Via):
--   "canal"      el canal oculto de Alfa (Canal.lua): todos los Alfa que
--                comparten, estén o no en tu grupo o tu hermandad
--   "hermandad"  si el canal no está (el juego no dejó entrar, o todavía no
--                entramos), la hermandad, y solo se ve a quien usa Alfa y
--                comparte
-- Nunca canales públicos del juego. Nada sale dentro de instancias, con el
-- bloqueo de mensajes del juego ni desde una cuenta de prueba.
--
-- Mensajes (versión 1, campos separados por "|"):
--   1H|<versión>|1                       "estoy aquí": al entrar al canal
--   1P|<mapa>|<x>|<y>|<nivel>|<CLASE>    dónde estás (x, y en 0-100 del mapa)
--   1X                                   dejé de compartir: borra mi pin
--   1J|<versión>, 1K|<versión>           "Quiero unirme" (susurro a un oficial
--                                        del clan, solo al pulsar el botón)
-- La 0.1.0 también mandaba 1Y (respuesta al saludo): se acepta y se ignora.
-- Otros tipos viven en su archivo (R.Oyentes): 1G/1Q/1R/1V/1L/1O en
-- Guaridas.lua, 1A/1B en Llamado.lua, 1M en Juntos.lua, 1C/1D en Cita.lua,
-- 1T en Reloj.lua, 1N en Notas.lua, 1W/1U en QuienTiene.lua y 1E/1S/1F en
-- Logros.lua (1.2.9).
-- 1.3.0, en minúscula (un Alfa viejo los descarta): 1b en Tablon.lua (el
-- tablón), 1a en Mentor.lua, 1i en Botin.lua; los spots van en 1N (5.º campo
-- "s"). 1Y queda para los saludos entre Lyas (Alfa_Lya). 1.3.8: 1p es la
-- tabla de pescadores (Alfa_Pesca/Jauria.lua, por la hermandad, con su ajuste
-- pesca.jauria). Por AlfaManada.Red (de fuera y de aquí): e Encargos.lua, f
-- Alfa_Comercio/RecetasManada.lua, h Ficha.lua, k Censo.lua, r Compartir.lua,
-- t Alfa_Mundo/Horarios.lua, z Ignorados.lua (la s quedó libre en la 1.7.0).
-- 1.4.7: g en Aprende.lua (lo que Alfa aprende de Forever, por la hermandad,
-- con su ajuste manada.aprendeCompartir). La prueba 140 usa q como «tipo que
-- no se conoce» (reservada: tools/red.py, RESERVADAS). 1.7.0: m/n en
-- Buscador.lua («¿quién hace esta misión?», solo al dar clic). Las libres de
-- hoy las dice docs/RED.md (python -I tools/red.py).
--
-- La posición sale cada ENVIO segundos como mínimo y solo si te moviste más
-- de MOVER yardas; quieto, una vez cada REFRESCO para que tu pin no caduque.
-- A un saludo se responde con la posición, tras una espera al azar y como
-- mucho una vez cada RESP_HUECO (no todos a la vez, no más de una vez).
--
-- Todo envío pasa por una cola: como mucho TOPE mensajes por segundo (con
-- una ráfaga de RAFAGA), y un mensaje nuevo del mismo tipo reemplaza al que
-- esperaba (una posición vieja nunca sale después de una nueva). Si el
-- servidor frena (AddonMessageThrottle, ChannelThrottle), la cola espera
-- FRENO segundos y lo vuelve a intentar.
--
-- 1.3.1: un susurro oculto a alguien desconectado hace que el juego diga «No
-- hay ningún jugador llamado...» en tu chat. Cada destino de un susurro queda
-- SILENCIO segundos en una lista: ese aviso se oculta y quien lo pidió se
-- entera (R.AlNoEstar[nombre] = fn(clave), Mentor.lua). Lo que se difunde
-- (1G, 1V, 1A, 1T, 1M) no se acepta por susurro: solo por el canal o la
-- hermandad, y solo si compartes.
--
-- 1.3.8 (Horda y Alianza, cada una por su lado): todo mensaje sale con la
-- facción de quien lo manda como último campo ("|~H" o "|~A", R.Enviar), y
-- al llegar (N.PorPrefijo, Alfa_Nucleo/Faccion.lua) se ignora el de la otra
-- facción. Uno sin marca (un Alfa viejo) solo se acepta por la hermandad, el
-- grupo o la banda, que ya son de tu facción. El canal oculto es uno por
-- facción (Canal.lua): la otra ni lo oye.
--
-- 1.4.0 (16, la 1.3.x y la 1.4 se entienden): todo mensaje lleva, antes de
-- la facción, la versión del idioma de la Red ("|^2", R.PROTO). Un Alfa
-- 1.3.x lo ve como un campo de más al final y lo ignora (todos leen por
-- posición); uno sin marca es de la versión 1. Lo que se sabe de cada lobo
-- queda en R.VersionDe(clave) = { proto, version (del saludo 1H) }. Un tipo
-- que no se conoce se ignora en silencio, y si leer un mensaje falla (un
-- campo raro de una versión más nueva), se cuenta en R.diag.malos y no sale
-- ningún error de Lua. Mientras se lee un mensaje, R.De() dice de quién es
-- (Callados.lua no deja salir los avisos de un lobo que silenciaste).
--
-- 1.4.7 (R32/C66): las marcas («|^2» y «|~H», 6 letras) siempre caben: lo que
-- pasa de LARGO - MARCAS se corta antes (sin partir una letra ni un número) y
-- se cuenta en R.diag.largos; al final se mide otra vez y lo que pase de 255
-- no sale (el juego lo rechazaba y se perdía sin decir nada).
-- 1.4.7 (R33): un mensaje que no se entiende (R.diag.malos) no es lo mismo que
-- un error de Alfa al atenderlo: el error de un oyente de esta misma versión
-- de la Red va a /alfa errores (N.AnotarError) y a R.diag.errores; el de un
-- Alfa más nuevo (otra versión de la Red) sigue contando como malo.
-- 1.4.8 (R35): si en SOLO_TRAS segundos no se oye a ningún lobo, la posición
-- sale cada SOLO_ENVIO segundos (nadie la está mirando); al oír a alguien
-- vuelve a ENVIO y sale ya. (R36) R.Costo() cuenta lo que manda y recibe la
-- Red por tipo (mensajes y bytes), para /alfa manada estado. (O53) Lo que
-- llega se lee con patrones fijos y tablas que se reusan.
-- 1.7.7 (13): «hay canal» no es «hay quien oiga». R.HayQuienCerca() dice si en los
-- últimos CERCA_VALE segundos llegó un mensaje real de otro Alfa desde tu zona (su
-- posición 1P o un llamado 1A traen el mapa). Llamar a la manada, cambiar de plano
-- y lo que pide que alguien conteste solo se ofrecen con quien oiga; al oír a
-- alguien en tu zona, vuelven solos.
--   R.HayQuienCerca() -> bool    R.OirLobo(mapa?) (para el banco)    R.OlvidarCerca()

local ADDON, M = ...
local N = AlfaNucleo
local U = M.U
local ID = M.ID

local R = {}
M.Red = R

R.PREFIJO = "AlfaManada"
local V = "1"
R.PROTO = 2        -- (1.4.0) la versión del idioma de la Red: 1 = 1.3.x (sin marca), 2 = 1.4
local LARGO = 255  -- lo más que deja mandar el juego en un mensaje de addon
local MARCAS = 6   -- (1.4.7) «|^2» (versión de la Red) y «|~H» (facción)
R.LARGO, R.MARCAS = LARGO, MARCAS
local TOPE, RAFAGA = 1, 3
local FRENO = 3
local ENVIO, REFRESCO, MOVER = 10, 240, 10
local SOLO_TRAS, SOLO_ENVIO = 600, 60 -- (1.4.8, R35) sin oír a nadie en 10 min, cada minuto
R.ENVIO, R.SOLO_TRAS, R.SOLO_ENVIO = ENVIO, SOLO_TRAS, SOLO_ENVIO
local RESP_HUECO = 30      -- segundos entre dos respuestas a saludos
local RESP_AZAR = { 2, 8 } -- espera al azar antes de responder
local OFICIAL_ESPERA = 5   -- segundos esperando que un oficial responda
local SILENCIO = 10        -- (1.3.1) segundos que se oculta el «no está conectado» de un susurro

local RES = Enum and Enum.SendAddonMessageResult
local EXITO = RES and RES.Success or 0
local FRENOS = {
	[RES and RES.AddonMessageThrottle or 3] = true,
	[RES and RES.ChannelThrottle or 8] = true,
}
local BLOQUEO = RES and RES.AddOnMessageLockdown or 11
local CANAL_MALO = RES and RES.InvalidChannel or 7

local function version() return (tostring(N.version or "dev"):gsub("|", "")) end
local function on(clave) return N.Get(ID, clave) and true or false end

---------------------------------------------------------------------------
-- Estado de envío
---------------------------------------------------------------------------

R.diag = { enviados = 0, frenados = 0, recibidos = 0, largos = 0, errores = 0 }

-- 1.4.8 (R36): lo que cuesta la Red, por tipo («P», «G», «g»...):
-- costo.salen[tipo] = { n, bytes }, costo.llegan[tipo] = { n, bytes }.
local costo = { salen = {}, llegan = {}, desde = nil }
local function sumarCosto(lado, tipo, bytes)
	if type(tipo) ~= "string" or tipo == "" then tipo = "?" end
	local t = costo[lado]
	local c = t[tipo]
	if not c then
		c = { 0, 0 }
		t[tipo] = c
	end
	c[1], c[2] = c[1] + 1, c[2] + (bytes or 0)
end
-- -> { salen = { { tipo, n, bytes }, ... }, llegan = { ... }, segundos } (lo que más pesa primero)
function R.Costo()
	local function lista(t)
		local out = {}
		for tipo, c in pairs(t) do out[#out + 1] = { tipo = tipo, n = c[1], bytes = c[2] } end
		table.sort(out, function(a, b) if a.bytes ~= b.bytes then return a.bytes > b.bytes end return a.tipo < b.tipo end)
		return out
	end
	local desde = costo.desde
	return { salen = lista(costo.salen), llegan = lista(costo.llegan), segundos = desde and math.max(0, GetTime() - desde) or 0 }
end
function R.OlvidarCosto() wipe(costo.salen) wipe(costo.llegan) costo.desde = GetTime() end
costo.desde = GetTime and GetTime() or 0

-- Si se puede enviar ahora: true, o false y la razón (para la página).
-- `despedida`: el último aviso "dejé de compartir" sale aunque compartir se
-- acabe de apagar.
function R.PuedeEnviar(despedida)
	if not despedida and not on("compartir") then return false, "apagado" end
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false, "sinapi" end
	if U.CuentaDePrueba() then return false, "prueba" end
	if U.EnInstancia() then return false, "instancia" end
	if C_ChatInfo.InChatMessagingLockdown then
		local ok, bloqueado = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok and U.Leer(bloqueado) == true then return false, "bloqueo" end
	end
	return true
end

-- Por dónde sale lo que se difunde: "canal", número | "hermandad" | nil, por qué.
function R.Via()
	local C = M.Canal
	local id = C.Listo() and C.Id()
	if id then return "canal", id end
	if U.EnHermandad() then return "hermandad" end
	local estado = C.Estado()
	if estado == "entrando" or estado == "esperando" then return nil, "entrando" end
	return nil, "sinvia"
end

local prefijoListo = false
function R.Prefijo()
	if prefijoListo or not (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) then return end
	local esta = C_ChatInfo.IsAddonMessagePrefixRegistered
	if esta and esta(R.PREFIJO) then prefijoListo = true return end
	local ok, r = pcall(C_ChatInfo.RegisterAddonMessagePrefix, R.PREFIJO)
	R.diag.prefijo = ok and r or "error"
	-- Listo solo si de verdad quedó registrado: si no, se reintenta la próxima vez.
	if esta then prefijoListo = esta(R.PREFIJO) and true or false
	else prefijoListo = ok and r ~= false end
end

---------------------------------------------------------------------------
-- Susurros a quien no está (1.3.1)
---------------------------------------------------------------------------

local silencio = {} -- clave -> hasta (GetTime): a quién se le susurró hace poco
R.AlNoEstar = {}    -- nombre -> fn(clave): un susurro de Alfa no llegó (desconectado)

-- El aviso del juego para un susurro a alguien desconectado, como patrón.
local patronNoEsta
local function patron()
	if patronNoEsta ~= nil then return patronNoEsta end
	local s = type(ERR_CHAT_PLAYER_NOT_FOUND_S) == "string" and ERR_CHAT_PLAYER_NOT_FOUND_S or nil
	if not s then patronNoEsta = false return false end
	s = s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	patronNoEsta = "^" .. s:gsub("%%%%s", "(.+)") .. "$"
	return patronNoEsta
end

-- La clave de quien no está, si el aviso es por un susurro de Alfa; o nil.
local function quienNoEsta(msg)
	if next(silencio) == nil or type(msg) ~= "string" or U.Secreto(msg) then return nil end
	local p = patron()
	local quien = p and msg:match(p)
	if not quien then return nil end
	quien = quien:gsub("^['\"]", ""):gsub("['\"]$", "")
	local clave = U.Clave(quien)
	local hasta = clave and silencio[clave]
	if not hasta then return nil end
	if U.Ahora() > hasta then silencio[clave] = nil return nil end
	return clave
end

-- Oculta en el chat el aviso "no hay ningún jugador llamado..." de los
-- susurros ocultos de Alfa (los oficiales a los que se les preguntó, tu
-- mentor, las Lyas del grupo...).
local function filtroSistema(_, _, msg) return quienNoEsta(msg) ~= nil end

-- Quien pidió el susurro se entera una vez (el filtro corre por cada ventana de chat).
local function alSistema(_, msg)
	local clave = quienNoEsta(msg)
	if not clave then return end
	R.diag.noEsta = (R.diag.noEsta or 0) + 1
	for _, fn in pairs(R.AlNoEstar) do pcall(fn, clave) end
end

local filtroPuesto = false
local function ponerFiltro()
	if filtroPuesto then return end
	filtroPuesto = true
	local CFU = ChatFrameUtil
	if type(CFU) == "table" and type(CFU.AddMessageEventFilter) == "function" then
		pcall(CFU.AddMessageEventFilter, "CHAT_MSG_SYSTEM", filtroSistema)
	elseif ChatFrame_AddMessageEventFilter then
		pcall(ChatFrame_AddMessageEventFilter, "CHAT_MSG_SYSTEM", filtroSistema)
	end
	-- 1.4.3 (17): un solo oído para las líneas del sistema (Núcleo, Sistema.lua).
	if type(N.AlSistema) == "function" then N.AlSistema("manada.red", function(msg) alSistema(nil, msg) end)
	else N.Evento("CHAT_MSG_SYSTEM", alSistema) end
end

-- `nombre` recibe un susurro: su "no está conectado" se oculta `seg` segundos.
local function anotarSilencio(nombre, seg)
	local clave = U.Clave(nombre)
	if not clave then return end
	ponerFiltro()
	local ahora = U.Ahora()
	for k, hasta in pairs(silencio) do
		if ahora > hasta then silencio[k] = nil end
	end
	silencio[clave] = math.max(silencio[clave] or 0, ahora + (seg or SILENCIO))
end
R.Silenciar = anotarSilencio
R.FiltroSistema = filtroSistema -- (para las pruebas)

---------------------------------------------------------------------------
-- La cola
---------------------------------------------------------------------------

local cola, orden = {}, {} -- clave -> { texto, canal, destino, difundir, despedida }; claves en turno
local fichas, pausaHasta = RAFAGA, 0
local motor = CreateFrame("Frame")
motor:Hide()
R.motor = motor -- (para /alfa manada estado y las pruebas)

local function sacar()
	local k = table.remove(orden, 1)
	if not k then return nil end
	local m = cola[k]
	cola[k] = nil
	return k, m
end

local function devolver(k, m)
	if cola[k] then return end -- llegó uno más nuevo: ese sale
	cola[k] = m
	table.insert(orden, 1, k)
end

-- El canal y el destino de un mensaje que se difunde, al momento de salir.
local function destinoDe(m)
	if not m.difundir then return m.canal, m.destino end
	local via, id = R.Via()
	if via == "canal" then return "CHANNEL", tostring(id) end
	if via == "hermandad" then return "GUILD", nil end
	return nil
end

local espera = 0
-- Por A.Safe: un error aquí se avisa una vez, no en cada cuadro (1.2.0).
motor:SetScript("OnUpdate", N.Protegido(function(self, dt)
	espera = espera - (tonumber(dt) or 0)
	if espera > 0 then return end
	espera = 0.1
	fichas = math.min(RAFAGA, fichas + TOPE * 0.1)
	local ahora = U.Ahora()
	if ahora < pausaHasta then return end
	-- 1.4.3 (16): en una banda o en un combate grande la cola espera (lo de
	-- adentro sale en cuanto haya calma); la despedida («dejé de compartir») sale igual.
	if orden[1] ~= "X" and U.SocialEnPausa() then
		R.diag.enPausa = (R.diag.enPausa or 0) + 1
		pausaHasta = ahora + 2
		return
	end
	while fichas >= 1 do
		local k, m = sacar()
		if not k then self:Hide() return end
		local puede, por = R.PuedeEnviar(m.despedida)
		if not puede and por == "bloqueo" then
			devolver(k, m)
			pausaHasta = ahora + 10
			return
		end
		-- Apagado, en una instancia o sin API: ese mensaje ya no vale (sigue
		-- con el siguiente, que puede ser una despedida).
		local canal, destino = destinoDe(m)
		if puede and canal then
			fichas = fichas - 1
			-- 1.3.1: si no está conectado, su aviso no sale en tu chat.
			if canal == "WHISPER" and destino then anotarSilencio(destino) end
			local ok, r = pcall(C_ChatInfo.SendAddonMessage, R.PREFIJO, m.texto, canal, destino)
			R.diag.enviados = R.diag.enviados + 1
			sumarCosto("salen", m.texto:sub(2, 2), #m.texto)
			R.diag.ultimo, R.diag.por = m.texto:sub(1, 2), canal
			R.diag.ultimoEn = ahora -- 1.5.0 (U60): cuándo salió el último
			if ok then R.diag.resultado = r == nil and "ok" or r else R.diag.resultado = "error" end
			if not ok or r == nil or r == true or r == EXITO then
				-- Salió (o el juego no dice nada más).
			elseif FRENOS[r] then
				R.diag.frenados = R.diag.frenados + 1
				devolver(k, m)
				pausaHasta = ahora + FRENO
				return
			elseif r == BLOQUEO then
				devolver(k, m)
				pausaHasta = ahora + 10
				return
			elseif r == CANAL_MALO and canal == "CHANNEL" and not m.reintento then
				m.reintento = true
				-- El número del canal cambió: se vuelve a leer en el siguiente.
				devolver(k, m)
				pausaHasta = ahora + 1
				return
			end
		end
	end
end))

-- (1.4.7, R32) Corta `s` a `n` bytes sin partir una letra (UTF-8) ni un
-- número (un id cortado a la mitad sería otro id).
local function cortar(s, n)
	if #s <= n then return s end
	local c = s:sub(1, n)
	c = c:gsub("[\192-\255][\128-\191]*$", "")
	if s:sub(#c + 1, #c + 1):match("%d") then c = c:gsub("[%d%.%-]+$", "") end
	return c
end
R.Cortar = cortar -- (para el banco)

-- Pone un mensaje en la cola; `clave` identifica su tipo y destino.
-- Sin `canal`, se difunde a la manada por R.Via().
function R.Enviar(clave, texto, canal, destino, despedida)
	if type(texto) ~= "string" or U.Secreto(texto) then return false end
	if not R.PuedeEnviar(despedida) then return false end
	R.Prefijo()
	-- 1.4.7 (R32/C66): las marcas siempre caben (antes un mensaje largo salía
	-- sin la versión y, con la facción, podía pasar de 255 y perderse).
	if #texto > LARGO - MARCAS then
		R.diag.largos = R.diag.largos + 1
		R.diag.ultimoLargo = texto:sub(1, 2)
		texto = cortar(texto, LARGO - MARCAS)
	end
	-- 1.4.0: la versión de la Red, antes de la facción.
	texto = texto .. "|^" .. R.PROTO
	-- 1.3.8: todo lo de la manada lleva tu facción al final ("|~H" / "|~A");
	-- quien es de la otra lo ignora (Núcleo, Faccion.lua).
	if N.ConFaccion then texto = N.ConFaccion(texto) end
	-- Y se mide al final: lo que no cabe no sale.
	if type(texto) ~= "string" or #texto > LARGO then
		R.diag.largos = R.diag.largos + 1
		return false
	end
	-- (1.4.8, O53) uno que espera se reemplaza en su misma tabla
	local m = cola[clave]
	if not m then
		orden[#orden + 1] = clave
		m = {}
		cola[clave] = m
	end
	m.texto, m.canal, m.destino, m.difundir, m.despedida, m.reintento = texto, canal, destino, canal == nil, despedida or nil, nil
	motor:Show()
	return true
end

function R.Pendientes() return #orden end

-- 1.2.9: lo que va solo a tu hermandad y tiene su propio permiso (los logros,
-- la semana, «¿Quién tiene...?»): sale aunque no compartas tu ubicación, pero
-- nunca por el canal de Alfa ni a quien no es de tu hermandad. Sin hermandad,
-- nada.
function R.EnviarHermandad(clave, texto)
	if not U.EnHermandad() then return false end
	return R.Enviar(clave, texto, "GUILD", nil, true)
end

-- Por susurro, con su propio permiso (sin pedir compartir la ubicación).
function R.EnviarLibre(clave, texto, destino)
	if not destino then return false end
	return R.Enviar(clave, texto, "WHISPER", destino, true)
end

---------------------------------------------------------------------------
-- Mi posición
---------------------------------------------------------------------------

local ultimo = { at = -math.huge } -- c, wx, wy, map, at, via: lo último que envié
local compartiendo = false          -- mi posición está en el aire

function R.ForzarPosicion() ultimo.at = -math.huge; ultimo.forzar = true end

-- Hace cuánto salió la última posición (para la página y el estado).
function R.UltimoEnvio()
	if ultimo.at == -math.huge then return nil end
	return U.Ahora() - ultimo.at
end

local function nivelYClase()
	local nivel = UnitLevel and U.Numero(UnitLevel("player")) or 0
	local clase = ""
	if UnitClass then
		local _, file = UnitClass("player")
		file = U.Texto(file)
		if file and file:match("^%u+$") then clase = file end
	end
	return nivel or 0, clase
end

-- 1.4.8 (R35): cuándo se oyó por última vez a otro lobo (cualquier mensaje
-- de la Red que se entendió). Al entrar cuenta como recién oído.
local oidoEn = GetTime and GetTime() or 0
function R.UltimoOido() return U.Ahora() - oidoEn end
-- 1.7.9 (80): ¿la manada calla? (SOLO_TRAS sin oír a nadie): sus tareas de la Red duermen (Util.lua, M.Cada).
function R.Callada() return U.Ahora() - oidoEn >= SOLO_TRAS end
-- 1.7.7 (13): de qué zona (mapa) llegó, y cuándo. Al entrar no cuenta: nadie se oyó todavía.
local CERCA_VALE = 600
R.CERCA_VALE = CERCA_VALE
local oidoEnZona = {} -- mapa -> cuándo
function R.HayQuienCerca()
	local map = U.MiPosicion()
	local t = map and oidoEnZona[map]
	return t ~= nil and U.Ahora() - t < CERCA_VALE
end
function R.OlvidarCerca() wipe(oidoEnZona) end
-- Cada cuántos segundos sale tu posición si te mueves: ENVIO, o SOLO_ENVIO
-- si hace SOLO_TRAS que nadie de la manada habla.
function R.Ritmo()
	return (U.Ahora() - oidoEn >= SOLO_TRAS) and SOLO_ENVIO or ENVIO
end
local function oirLobo(map)
	local ahora = U.Ahora()
	local estabaSolo = ahora - oidoEn >= SOLO_TRAS
	oidoEn = ahora
	if type(map) == "number" then
		local antes = R.HayQuienCerca()
		oidoEnZona[map] = ahora
		U.Podar(oidoEnZona, CERCA_VALE, ahora)
		if not antes and R.HayQuienCerca() and M.Avisar then M.Avisar() end -- (la página: los botones vuelven)
	end
	-- Volvió alguien: tu posición sale ya (no al minuto).
	if estabaSolo and on("compartir") then R.ForzarPosicion() end
	-- 1.7.9 (80): y las tareas de la manada que dormían despiertan.
	if estabaSolo and M.Despertar then M.Despertar() end
end
R.OirLobo = oirLobo -- (para el banco)

-- Cada pocos segundos (Manada.lua): envía mi posición si toca.
function R.Tick()
	if not on("compartir") then return end
	if U.SocialEnPausa() then return end -- 1.4.3 (16)
	if not R.PuedeEnviar() then return end
	local via = R.Via()
	if not via then return end
	local map, x, y = U.MiPosicion()
	if not map then return end
	local c, wx, wy = U.AlMundo(map, x, y)
	local ahora = U.Ahora()
	local movido = ultimo.forzar or not c or c ~= ultimo.c or map ~= ultimo.map or via ~= ultimo.via
	if not movido then
		local dx, dy = wx - ultimo.wx, wy - ultimo.wy
		movido = dx * dx + dy * dy >= MOVER * MOVER
	end
	local hueco = ahora - ultimo.at
	if not ((movido and hueco >= R.Ritmo()) or hueco >= REFRESCO or ultimo.forzar) then return end
	local nivel, clase = nivelYClase()
	local texto = ("%sP|%d|%.2f|%.2f|%d|%s"):format(V, map, x, y, nivel, clase)
	ultimo.c, ultimo.wx, ultimo.wy, ultimo.map, ultimo.at, ultimo.forzar, ultimo.via = c, wx, wy, map, ahora, nil, via
	if R.Enviar("P", texto) then compartiendo = true end
end

-- "Estoy aquí": al entrar al canal (o a la hermandad, sin canal). Los demás
-- responden con su posición.
function R.Saludar()
	if not on("compartir") then return false end
	R.ForzarPosicion()
	return R.Enviar("H", V .. "H|" .. version() .. "|1")
end

-- Al apagar compartir: quienes tenían mi pin lo borran ya.
-- Sale por donde salía mi posición ahora mismo (luego se deja el canal).
function R.Despedir()
	if not compartiendo then return end
	compartiendo = false
	wipe(cola)
	wipe(orden)
	local via, id = R.Via()
	if via == "canal" then
		R.Enviar("X", V .. "X", "CHANNEL", tostring(id), true)
	elseif via == "hermandad" then
		R.Enviar("X", V .. "X", "GUILD", nil, true)
	end
end

local respPendiente, respEn = false, -math.huge
local function responder()
	if respPendiente then return end
	local ahora = U.Ahora()
	if ahora - respEn < RESP_HUECO then return end
	respPendiente = true
	N.Despues(RESP_AZAR[1] + math.random() * (RESP_AZAR[2] - RESP_AZAR[1]), function()
		respPendiente = false
		respEn = U.Ahora()
		if on("compartir") then R.ForzarPosicion() end
	end)
end

---------------------------------------------------------------------------
-- "Quiero unirme": ¿qué oficial está conectado?
---------------------------------------------------------------------------

local busqueda -- { nombres = { clave -> nombre }, hasta, alListo }

-- Pregunta en silencio a los oficiales si están conectados; alListo(nombre)
-- con el primero que responde, o alListo(nil) si nadie responde a tiempo.
-- Solo al pulsar el botón: nunca solo. (Va por susurro: no depende de
-- compartir la ubicación.)
function R.BuscarOficial(nombres, alListo)
	local puede = R.PuedeEnviar(true)
	if not puede then alListo(nil, "nopuede") return false end
	local mia = U.MiClave()
	busqueda = { nombres = {}, hasta = U.Ahora() + OFICIAL_ESPERA, alListo = alListo }
	local n = 0
	for _, nombre in ipairs(nombres or {}) do
		local clave = U.Clave(nombre)
		if clave and clave ~= mia and not busqueda.nombres[clave] and n < 6 then
			n = n + 1
			busqueda.nombres[clave] = nombre
			anotarSilencio(nombre, OFICIAL_ESPERA + 5)
			R.Enviar("J:" .. clave, V .. "J|" .. version(), "WHISPER", U.Destino(nombre), true)
		end
	end
	if n == 0 then
		busqueda = nil
		alListo(nil, "nadie")
		return false
	end
	local esta = busqueda
	N.Despues(OFICIAL_ESPERA, function()
		if busqueda == esta then
			busqueda = nil
			alListo(nil, "nadie")
		end
	end)
	return true
end

function R.Buscando() return busqueda ~= nil end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------

local partes = {}
local function dividir(s)
	wipe(partes)
	for p in (s .. "|"):gmatch("([^|]*)|") do partes[#partes + 1] = p end
	return partes
end
-- (1.4.8, O53) patrones fijos (antes se armaban con cada mensaje) y lo que se
-- le pasa a Gente en tablas que se reusan (Gente copia los campos).
local PATRON_PROTO = "^(.*)|%^(%d%d?)$"
local PATRON_TIPO = "^" .. V .. "(%a)|?(.*)$"
local datoSaludo, datoPos = {}, {}

local respOficialEn = {} -- clave -> GetTime(): a quién respondí "aquí estoy"

-- Otros tipos de mensaje (1.2.4, Guaridas.lua): R.Oyentes[tipo] =
-- fn(clave, remitente, via, campos, canal). Los susurros llegan aunque no
-- compartas; lo difundido, solo si compartes.
R.Oyentes = {}
-- (1.2.9) Tipos que llegan por la hermandad aunque no compartas tu ubicación:
-- cada uno revisa su propio ajuste (Logros.lua, QuienTiene.lua).
R.Libres = {}

---------------------------------------------------------------------------
-- (1.4.0) Quién habla qué versión, y de quién es lo que se está leyendo
---------------------------------------------------------------------------

local versiones, nVersiones = {}, 0 -- clave -> { proto, version, at }
local MAX_VERSIONES = 300
R.diag.malos = 0   -- mensajes que no se pudieron leer (se ignoran sin error)
R.diag.nuevos = 0  -- mensajes de un Alfa con una Red más nueva que la tuya

local function anotarVersion(clave, proto, version)
	local v = versiones[clave]
	if not v then
		if nVersiones >= MAX_VERSIONES then
			-- Lugar para alguien nuevo: se va quien lleva más tiempo callado.
			local viejo, t = nil, math.huge
			for k, x in pairs(versiones) do if x.at < t then viejo, t = k, x.at end end
			if viejo then versiones[viejo] = nil nVersiones = nVersiones - 1 end
		end
		v = {}
		versiones[clave] = v
		nVersiones = nVersiones + 1
	end
	v.proto, v.at = proto, U.Ahora()
	if version then v.version = version end
end

-- -> { proto = 1 | 2 | ..., version = "1.4.0" | nil } | nil: lo que se sabe de su Alfa.
function R.VersionDe(clave)
	local v = clave and versiones[clave]
	if not v then return nil end
	return { proto = v.proto, version = v.version }
end

-- ¿Su Alfa ya habla la 1.4 (o más nueva)? nil si nunca se le oyó.
function R.EsNuevo(clave)
	local v = clave and versiones[clave]
	if not v then return nil end
	return (v.proto or 1) >= 2
end

local actual -- la clave de quien mandó lo que se está leyendo ahora
function R.De() return actual end
R.RESPUESTAS = { R = true, D = true, B = true, U = true, K = true, h = true }

-- (para el banco)
function R.OlvidarVersiones() wipe(versiones) nVersiones = 0 end

local procesar
local enOyente, protoLeido -- (1.4.7, R33) quién atendía y de qué versión de la Red era

-- (evento, prefijo, texto, canal, remitente, destino, zona, número del canal, nombre del canal)
-- 1.4.0: un mensaje que no se puede leer nunca da un error de Lua: se cuenta y se ignora.
-- 1.4.7 (R33): si el error salió de quien lo atendía (y el mensaje es de tu
-- versión de la Red), es un error de Alfa: va a /alfa errores, no a «malos».
local function alMensaje(...)
	enOyente, protoLeido = nil, nil
	local ok, err = pcall(procesar, ...)
	local deOyente, proto = enOyente, protoLeido
	actual, enOyente, protoLeido = nil, nil, nil
	if ok then return end
	if deOyente and (proto or 1) <= R.PROTO then
		R.diag.errores = R.diag.errores + 1
		R.diag.ultimoError = tostring(deOyente) .. ": " .. tostring(err):sub(1, 160)
		if N.AnotarError then pcall(N.AnotarError, tostring(err)) end
	else
		R.diag.malos = R.diag.malos + 1
		R.diag.ultimoMalo = tostring(err):sub(1, 160)
	end
end
R.AlMensaje = alMensaje -- (para el banco)

procesar = function(_, prefijo, texto, canal, remitente, _, _, localID, nombreCanal)
	if U.Secreto(prefijo) or U.Secreto(texto) or U.Secreto(canal) or U.Secreto(remitente) then return end
	if prefijo ~= R.PREFIJO or type(texto) ~= "string" or type(remitente) ~= "string" then return end
	local C = M.Canal
	local via
	if canal == "CHANNEL" then
		if U.Secreto(localID) or U.Secreto(nombreCanal) then return end
		if not (C.EsNuestro(nombreCanal) or (localID ~= nil and localID == C.Id())) then return end
		via = "canal"
	elseif canal == "GUILD" then
		via = "hermandad"
	elseif canal ~= "WHISPER" then
		return
	end
	local okYo, yo = pcall(N.Cliente.SoyYo, remitente)
	if okYo and yo then return end
	local clave = U.Clave(remitente)
	if not clave or clave == U.MiClave() then return end
	-- 1.4.0: la versión de la Red va al final (ya sin la facción); sin ella, la 1.
	local proto = 1
	local cuerpo, p = texto:match(PATRON_PROTO)
	if cuerpo then texto, proto = cuerpo, tonumber(p) or 1 end
	-- (1.3.0) También minúsculas: las letras mayúsculas ya casi se acabaron y
	-- un Alfa viejo descarta solo lo que no entiende.
	local tipo, resto = texto:match(PATRON_TIPO)
	if not tipo then return end
	R.diag.recibidos = R.diag.recibidos + 1
	R.diag.recibidoEn, R.diag.recibidoPor = U.Ahora(), canal -- 1.5.0 (U60): cuándo llegó el último y por dónde
	sumarCosto("llegan", tipo, #texto)
	oirLobo() -- (1.4.8, R35)
	protoLeido = proto
	if proto > R.PROTO then R.diag.nuevos = R.diag.nuevos + 1 end
	anotarVersion(clave, proto)
	-- (56) Las respuestas a lo que tú pediste (te abre la puerta, va a tu cita,
	-- viene a tu llamado, tiene lo que buscas, su ficha) salen aunque lo silenciaras.
	if not R.RESPUESTAS[tipo] then actual = clave end

	-- "Quiero unirme", por susurro: respondo si soy de la hermandad del clan,
	-- a cualquiera, una vez por minuto por persona.
	local oyente = R.Oyentes[tipo]
	if oyente then
		if canal ~= "WHISPER" and not on("compartir") and not (R.Libres[tipo] and canal == "GUILD") then return end
		enOyente = tipo
		oyente(clave, remitente, via or "susurro", dividir(resto or ""), canal)
		enOyente = nil
		return
	end
	if canal == "WHISPER" then
		if tipo == "J" then
			if not U.EnElClan() then return end
			local ahora = U.Ahora()
			if respOficialEn[clave] and ahora - respOficialEn[clave] < 60 then return end
			U.Podar(respOficialEn, 60, ahora) -- (1.3.1)
			respOficialEn[clave] = ahora
			R.Enviar("K:" .. clave, V .. "K|" .. version(), "WHISPER", remitente, true)
		elseif tipo == "K" then
			if not busqueda or U.Ahora() > busqueda.hasta then return end
			local nombre = busqueda.nombres[clave]
			if not nombre then return end
			local fin = busqueda.alListo
			busqueda = nil
			fin(nombre)
		end
		return
	end

	-- La manada: solo entre quienes comparten.
	if not on("compartir") then return end
	local G = M.Gente
	local f = dividir(resto or "")
	enOyente = tipo -- (lo de abajo ya leyó el mensaje: un error es de Gente)
	if tipo == "H" then
		local ver = type(f[1]) == "string" and f[1]:match("^[%w%.%-]+$") and f[1]:sub(1, 16) or nil
		if ver then anotarVersion(clave, proto, ver) end
		datoSaludo.version = f[1]
		G.Oido(clave, remitente, via, datoSaludo)
		-- Responde por donde hablo yo (un saludo de la hermandad, si hablo
		-- por el canal, ya lo escuchó por el canal).
		if via == R.Via() then responder() end
	elseif tipo == "P" then
		-- Solo dígitos: tonumber acepta "nan", "inf", "1e300" o "0x10", que
		-- rompen la capa del mapa y el orden de la gente.
		local s1, s2, s3 = f[1] or "", f[2] or "", f[3] or ""
		-- (el "-" solo deja pasar "-0.00" del borde del mapa; el rango corta el resto).
		if not (s1:match("^%d+$") and s2:match("^%-?%d+%.?%d*$") and s3:match("^%-?%d+%.?%d*$")) then return end
		local map, x, y = tonumber(s1), tonumber(s2), tonumber(s3)
		if not (map and x and y) or map < 1 or map > 100000 or x < 0 or x > 100 or y < 0 or y > 100 then return end
		local nivel = tonumber(f[4])
		local clase = f[5] and f[5]:match("^%u+$") or nil
		datoPos.map, datoPos.x, datoPos.y = map, x, y
		datoPos.nivel = nivel and nivel > 0 and nivel <= 200 and nivel or nil
		datoPos.clase = clase
		oirLobo(map) -- (1.7.7, 13: alguien de esa zona)
		G.Oido(clave, remitente, via, datoPos)
	elseif tipo == "X" then
		G.Olvidar(clave)
	end
end

-- El prefijo y el evento quedan siempre: "Quiero unirme" funciona aunque no
-- compartas, y lo de la manada se descarta arriba si no compartes.
local escuchando = false
function R.Escuchar()
	if escuchando then return end
	escuchando = true
	R.Prefijo()
	AlfaNucleo.PorPrefijo(R.PREFIJO, alMensaje)
end

-- Al entrar al canal: saludar.
M.Canal.alEntrar = function()
	if M.Gente then M.Gente.Cambio() end
	R.Saludar()
end
