-- Alfa - La Jauría: el módulo. Registra la página, los ajustes y el comando
-- /alfa manada, mueve el pulso (grupo, envío de tu posición, marcas del mapa)
-- y publica el contrato AlfaManada para otras áreas. toxic3000 / La Jauría. GPL-3.0.
--
-- Contrato (global AlfaManada):
--   AlfaManada.PreguntarCompartir(alTerminar)  la ventana "¿Compartes tu
--       ubicación con La Jauría?" (la llama el asistente de primer arranque);
--       alTerminar(comparte) al responder o cerrar
--   AlfaManada.Compartir(si)     enciende o apaga compartir (sin preguntar)
--   AlfaManada.Comparte()        true si compartes tu ubicación
--   AlfaManada.Abrir()           abre la página de La Jauría
--   AlfaManada.Resumen()         { comparte, manada, grupo, siguiendo, via }:
--       cuántos de la manada (sin tu grupo) y de tu grupo se ven ahora, a
--       quién sigues (nombre o nil) y por dónde sale tu rastro
--   AlfaManada.Insignia(nombre)  "alfa" | "jauria" | nil: la insignia de un
--       personaje ("Nombre Apellido", "Nombre-Reino"; la lista y cómo se
--       comparan los nombres: Insignias.lua)
--   AlfaManada.InsigniaDeUnidad(unit)  lo mismo para una unidad del juego
--   AlfaManada.EstiloInsignia(tipo)  { texto, icono, color = { r, g, b } } o
--       nil: cómo se dibuja, para que se vea igual en todas partes
--   AlfaManada.CambiarPlano()    (1.2.9) «Cambiar de plano»: pide a la manada
--       con la guarida abierta en otro plano de tu zona que te invite; avisa
--       si no se puede (y ofrece preguntar a la manada). -> ok, motivo
--   AlfaManada.Plano()           (1.2.9) { capa, nombre, nivel, puntos, texto }
--       o nil: tu plano ahora y cómo está de lleno
--   AlfaManada.Red               (1.3.0) los mensajes ocultos de la manada
--       para otros módulos: .EnviarHermandad(clave, tipo, texto),
--       .EnviarLibre(clave, tipo, texto, destino) (susurro) y
--       .Escuchar(tipo, fn(clave, remitente, campos, canal), libre). `tipo` es
--       una letra que nadie use (Red.lua: la lista); 1Y es de Alfa_Lya.
--   AlfaManada.Tablon(), .Mentor(), .Botin()  (1.3.0) lo que hay: anuncios del
--       tablón, tu mentor y tus aprendices, las sugerencias de regalo
--   AlfaManada.CompartirHermandad(si, opts), .CompartesHermandad() -> "todo" |
--       "parte" | "nada", .PreguntaHermandad()  (1.5.7, P4: Hermandad.lua) la
--       pregunta única de la hermandad: clase y nivel, semana, logros y
--       «¿Quién tiene…?» de un clic, con «Deshacer»; nunca la ubicación
--   AlfaManada.MisionesDe(nombre)  (1.3.1) { [questID] = true } con las
--       misiones que ese lobo dijo a la manada (1M, Juntos.lua), o nil si no
--       se sabe (no compartes, cazarJuntos apagado, no lo dijo o hace más de
--       15 min): con nil, quien pregunta usa lo del juego. "Ana Smith" o
--       "Ana Smith-Reino". (Rutas: MapaGrupo.lua y Grupo.lua)
--
-- Sin asistente de primer arranque (Alfa_Bienvenida), la pregunta sale sola
-- una vez, al poco de entrar, fuera de combate y de instancias.

-- 1.3.6: «buen lugar para juntar» en vez de «spot de farmeo» en lo que lees (/alfa spot sigue igual).
local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID
local G, R, S, Mapa, P, C = M.Gente, M.Red, M.Seguir, M.Mapa, M.Pagina, M.Canal

local PULSO = 2       -- segundos: grupo, envío de posición y marcas
local LIMPIEZA = 30   -- segundos: posiciones que caducan
local CONSENTIMIENTO = 2 -- la versión de la pregunta (la 0.1.0 preguntaba por la hermandad)

local function on(clave) return N.Get(ID, clave) and true or false end

N.Modulo({
	id = ID,
	nombre = L["La Jauría"],
	icono = "ic-manada",
	orden = 8,
	-- 1.3.6: subtítulo corto (la ventana esconde los de más de 60 letras).
	subtitulo = L["Tu grupo y la manada en el mapa: síguelos e invítalos."],
	comando = "manada",
	ajustes = {
		compartir = false,  -- mi ubicación a La Jauría (se pregunta al instalar)
		capaGrupo = true, capaJauria = true,
		minimapa = true,
		invitarMenu = true, -- «Invitar al clan» en el clic derecho de un jugador
		insigniaRetrato = true, -- la insignia de La Jauría en el borde del retrato (1.2.2)
		guaridaAbierta = false, -- avisarte (con «Invitar») cuando alguien pida entrar a tu guarida (capa) (1.2.4; 1.7.0: tu clic invita)
		rarosManada = true, -- los raros que encuentra la manada, con su guarida (1.2.5)
		guaridaVisible = true, -- tu guarida en el rastreador y el aviso al cambiar (1.2.5)
		llamados = true, -- recibir los llamados de ayuda de la manada (1.2.6)
		marcarRaro = true, -- en grupo, ofrecer la calavera para el raro que seleccionas (1.2.7)
		cazarJuntos = true, -- compartir tus misiones con la manada y ver con quién cazar (1.2.7)
		saludo = true, -- al entrar, quién de tu hermandad anda conectado (1.2.7)
		lobosCerca = true, -- un lobo que usa Alfa entra a la vista (1.3.2, Cerca.lua)
		citas = true, -- proponer y recibir citas de la manada (1.2.8)
		quienVa = true, -- al llegar a una zona con mazmorra, quién de la manada podría ir (1.2.8)
		rarosReloj = true, -- cuándo cazaron un raro y si pudo volver (1.2.8)
		notas = true, -- tus notas en el mapa (1.2.8)
		notasCompartir = false, -- tus notas también para la manada, y las suyas (1.2.8)
		planoAviso = true, -- Lya propone cambiar de plano cuando está lleno (1.2.9)
		quienTiene = false, -- contestar «¿Quién tiene...?» con lo que llevas (1.2.9)
		logros = true, -- festejar los logros de la manada (1.2.9)
		logrosCompartir = false, -- tu hermandad se entera de tus logros (1.2.9)
		semanaCompartir = false, -- tu semana suma en la de la manada (1.2.9)
		spots = true, -- los spots de farmeo en su capa del mapa (1.3.0)
		spotsCompartir = false, -- tus spots también para tu hermandad, y los suyos (1.3.0)
		tablon = true, -- el tablón de la manada: quién busca grupo (1.3.0)
		mentor = true, -- adoptar aprendices y recibir propuestas de mentor (1.3.0)
		botin = true, -- sugerir regalar lo que le sirve a otro lobo (1.3.0)
		botinCompartir = false, -- tu clase y nivel a tu hermandad, para el botín (1.3.0)
		guaridasMapa = true, -- las guaridas de la manada en el mapa (1.3.0)
		guaridasMinimapa = false, -- 1.5.5: y también en el minimapa (Guaridas.lua)
		calendario = true, -- el calendario de la semana con las citas (1.3.0)
		censo = true, -- 1.3.9: tu versión de Alfa a tu hermandad; tu nivel y tu zona solo si los compartes (Censo.lua)
		tablonAviso = true, -- 1.3.8: la tarjeta «Me apunto» cuando un lobo busca grupo (Tablon.lua)
		ficha = true, -- 1.3.8: contestar «tu ficha» (nivel, oficios, qué fabricas) a tu hermandad y tu grupo (Ficha.lua)
		recibirRutas = true, -- 1.3.8: recibir el plan o la guía que te comparte un lobo (Compartir.lua)
		bienvenida = true, -- 1.4.0 (52): la tarjeta al entrar a una hermandad y al llegar un lobo con Alfa (Bienvenida.lua)
		semanaLogros = true, -- 1.4.0 (55): Lya festeja tus logros de la semana (Logros.lua)
	},
	construir = P.Construir,
})

---------------------------------------------------------------------------
-- El contrato
---------------------------------------------------------------------------

AlfaManada = type(AlfaManada) == "table" and AlfaManada or {}

function AlfaManada.PreguntarCompartir(alTerminar)
	return P.Preguntar({ alTerminar = alTerminar })
end

function AlfaManada.Compartir(si)
	N.Datos(ID).preguntado = true
	N.Set(ID, "compartir", si and true or false)
end

function AlfaManada.Comparte() return on("compartir") end
-- 1.7.7 (13): ¿alguien con Alfa te oye ahora? (compartes y llegó un mensaje de otro Alfa de tu zona en 10 min)
-- Lo que necesita que alguien conteste (llamar a la manada, cambiar de plano) solo se ofrece con esto.
function AlfaManada.HayQuienCerca() return on("compartir") and R.HayQuienCerca() or false end

function AlfaManada.Abrir() P.Abrir() end
-- 1.3.7: «Sigues a X» de Hoy deja de seguir con un clic.
function AlfaManada.DejarDeSeguir() return M.Seguir and M.Seguir.Parar() end


function AlfaManada.Resumen()
	local manada, grupo = G.Cuentas()
	local s = S.Actual()
	return { comparte = on("compartir"), manada = manada, grupo = grupo, siguiendo = s and s.nombre or nil, via = (R.Via()) }
end

function AlfaManada.Insignia(nombre) return M.Insignias.De(nombre) end
-- El nombre de tu guarida ahora («Guarida Colmillo»), o nil (1.2.5).
function AlfaManada.Guarida()
	if not on("guaridaVisible") then return nil end
	local a = M.Guaridas and M.Guaridas.Actual()
	return a and M.Guaridas.Nombre(a.capa) or nil
end
function AlfaManada.InsigniaDeUnidad(unit) return M.Insignias.DeUnidad(unit) end
-- 1.2.9: cambiar de plano (Plano.lua). Lo usa el botón de la página, /alfa
-- plano y quien quiera ofrecerlo (el menú de Lya, por ejemplo).
function AlfaManada.CambiarPlano()
	if not M.Plano then return false, "sinplano" end
	return M.Plano.CambiarYDecir()
end
function AlfaManada.Plano()
	local a = M.Guaridas and M.Guaridas.Actual()
	if not (a and M.Plano) then return nil end
	local e = M.Plano.Estado()
	return { capa = a.capa, nombre = M.Guaridas.Nombre(a.capa), nivel = e.nivel, puntos = e.puntos, texto = M.Plano.Texto(e) }
end
function AlfaManada.EstiloInsignia(tipo) return M.Insignias.Estilo(tipo) end

-- 1.3.0: la red de la manada para otros módulos (Lya se saluda con 1Y).
local externos = {}
local function tipoValido(tipo)
	return type(tipo) == "string" and #tipo == 1 and tipo:match("^%a$") ~= nil
end
AlfaManada.Red = {
	EnviarHermandad = function(clave, tipo, texto)
		if not tipoValido(tipo) or type(texto) ~= "string" then return false end
		return R.EnviarHermandad("ext:" .. tostring(clave), "1" .. tipo .. "|" .. texto)
	end,
	EnviarLibre = function(clave, tipo, texto, destino)
		if not tipoValido(tipo) or type(texto) ~= "string" then return false end
		return R.EnviarLibre("ext:" .. tostring(clave), "1" .. tipo .. "|" .. texto, destino)
	end,
	-- fn(clave, remitente, campos, canal). `libre`: llega por la hermandad
	-- aunque no compartas tu ubicación (cada quien revisa su propio ajuste).
	Escuchar = function(tipo, fn, libre)
		if not tipoValido(tipo) or type(fn) ~= "function" then return false end
		-- Un tipo de La Jauría no se pisa; uno de fuera, sí (su dueño lo renueva).
		if R.Oyentes[tipo] and not externos[tipo] then return false end
		externos[tipo] = true
		R.Oyentes[tipo] = function(clave, remitente, _, campos, canal) pcall(fn, clave, remitente, campos, canal) end
		if libre then R.Libres[tipo] = true end
		return true
	end,
}
function AlfaManada.Tablon() return M.Tablon and M.Tablon.Lista() or {} end
-- 1.3.8: «Busco grupo para X» al tablón de tu hermandad (el clic derecho de una
-- misión de élite o de mazmorra en Rutas). tipo: "m" mazmorra | "q" misión | "f" farmear.
-- 1.4.3 (62): opts = { busca = "t" | "s" | "d" | "ts" ... } (a quién busca una mazmorra).
-- 1.7.7 (mejora 9): con opts.qid, el texto con el enlace de la misión queda escrito en tu caja del chat (tú eliges el
-- canal y das Intro; Buscador.EscribirEnChat): sin hermandad ya no termina en «Necesitas una hermandad». Con
-- hermandad, además, al tablón.
function AlfaManada.BuscoGrupo(texto, tipo, opts)
	local q = type(opts) == "table" and tonumber(opts.qid) or nil
	local escrito = q and M.Buscador and M.Buscador.EscribirEnChat and M.Buscador.EscribirEnChat(q) or false
	if not M.Tablon then return escrito end
	if escrito and not (IsInGuild and IsInGuild()) then return true end
	return M.Tablon.PonerYDecir(tipo or "m", texto, opts) or escrito
end
-- 1.8.2 (10): solo el tablón de tu hermandad (quien ya dejó el texto en tu chat con N.PedirGrupo: Rutas y Mazmorras).
function AlfaManada.AlTablon(texto, tipo, opts)
	if not (M.Tablon and IsInGuild and IsInGuild()) then return false end
	return M.Tablon.PonerYDecir(tipo or "m", texto, opts) and true or false
end
-- 1.3.8: la ficha de un lobo por su nombre (la página de La Jauría la abre con un clic).
function AlfaManada.Ficha(nombre)
	if not (M.Ficha and nombre) then return false end
	local clave = U.Clave(nombre)
	for _, f in ipairs(M.Gente.Manada() or {}) do
		if f.clave == clave then return M.Ficha.Abrir(f) end
	end
	return M.Ficha.Abrir({ clave = clave, nombre = U.Mostrar(nombre), envio = nombre })
end
function AlfaManada.Mentor()
	if not M.Mentor then return nil end
	return { mentor = M.Mentor.Mentor(), aprendices = M.Mentor.Aprendices() }
end
function AlfaManada.Botin() return M.Botin and M.Botin.Sugerencias() or {} end
-- 1.3.1: las misiones de un lobo (Juntos.lua), o nil si no se sabe.
function AlfaManada.MisionesDe(nombre)
	if not (M.Juntos and M.Juntos.De) then return nil end
	return M.Juntos.De(nombre)
end

---------------------------------------------------------------------------
-- Comando: /alfa manada [seguir <nombre> | parar | compartir sí/no | estado]
---------------------------------------------------------------------------

local function ayuda()
	U.Decir(L["La Jauría: tus comandos"])
	local hex = N.HEX
	for _, l in ipairs({
		{ "/alfa manada", L["abre la página de La Jauría"] },
		{ "/alfa manada seguir <nombre>", L["la flecha te lleva con esa persona"] },
		{ "/alfa manada parar", L["deja de seguir"] },
		{ "/alfa manada compartir sí|no", L["que la manada vea a tu personaje en el mapa"] },
		{ "/alfa manada hermandad sí|no", L["tu clase y nivel, tu semana y tus logros a tu hermandad (nunca dónde estás)"] },
		{ "/alfa manada estado", L["qué se envía y qué se recibe ahora"] },
		{ "/alfa manada llamar", L["pide ayuda a los lobos de tu zona"] },
		{ "/alfa plano", L["pásate al plano de un lobo de la manada"] },
		{ "/alfa manada tiene <objeto>", L["pregunta a tu hermandad quién lo tiene"] },
		{ "/alfa cita mañana 21:30 <qué>", L["propón una salida a la manada"] },
		{ "/alfa nota <texto>", L["deja una nota en tu mapa donde estás"] },
		{ "/alfa spot <texto>", L["marca un buen lugar para juntar donde estás"] },
		{ "/alfa manada tablon <texto>", L["pon tu anuncio en el tablón de la manada"] },
		{ "/alfa manada silenciar <nombre>", L["sus avisos ya no te salen (otra vez: vuelven)"] },
		{ "/alfa manada silenciados", L["a quién silenciaste"] },
	}) do
		N.LineaChat("  " .. hex .. l[1] .. "|r  " .. l[2])
	end
end

local SI = { ["si"] = true, ["sí"] = true, ["on"] = true, ["yes"] = true, ["1"] = true }
local NO = { ["no"] = true, ["off"] = true, ["0"] = true }

local VIAS = { canal = "el canal oculto de Alfa", hermandad = "tu hermandad" }

local function estado()
	local diag = R.diag
	local puede, por = R.PuedeEnviar()
	local via, porVia = R.Via()
	local ce, cr = C.Estado()
	U.Decir(L["La Jauría: estado"])
	local lineas = {
		L["La manada te ve en el mapa: %s"]:format(on("compartir") and L["sí"] or L["no"]),
		L["Se puede enviar ahora: %s"]:format(puede and L["sí"] or (L["no"] .. " (" .. tostring(por) .. ")")),
		L["Por dónde sale: %s"]:format(via and L[VIAS[via]] or (L["ninguno"] .. " (" .. tostring(porVia) .. ")")),
		L["Canal oculto: %s (%s, número %s, intentos %d)"]:format(C.NOMBRE, tostring(ce) .. (cr and ("/" .. tostring(cr)) or ""), tostring(C.Id() or "-"), C.Intentos()),
		L["Mensajes enviados: %d (frenados: %d) · recibidos: %d · en cola: %d"]:format(diag.enviados, diag.frenados, diag.recibidos, R.Pendientes()),
	}
	if diag.resultado ~= nil then lineas[#lineas + 1] = L["Último envío: %s por %s, respuesta %s"]:format(tostring(diag.ultimo), tostring(diag.por), tostring(diag.resultado)) end
	-- 1.4.8 (R36): lo que cuesta la Red, por tipo (lo que más pesa primero).
	if R.Costo then
		local c = R.Costo()
		local function tipos(lista)
			if #lista == 0 then return L["nada todavía"] end
			local t = {}
			for i = 1, math.min(6, #lista) do
				local x = lista[i]
				local peso = x.bytes >= 1024 and ("%.1f KB"):format(x.bytes / 1024) or (x.bytes .. " B")
				t[#t + 1] = ("%s ×%d (%s)"):format(x.tipo, x.n, peso)
			end
			return table.concat(t, " · ")
		end
		lineas[#lineas + 1] = L["Lo que sale, por tipo: %s"]:format(tipos(c.salen))
		lineas[#lineas + 1] = L["Lo que llega, por tipo: %s"]:format(tipos(c.llegan))
	end
	-- 1.4.8 (R35): sin nadie que la mire, tu posición sale menos seguido.
	if R.Ritmo and R.Ritmo() > (R.ENVIO or 10) then
		lineas[#lineas + 1] = L["Tu posición sale cada %d s: nadie de la manada habló en los últimos 10 minutos."]:format(R.Ritmo())
	end
	-- 1.4.0 (16): la versión de la Red y lo que no se pudo leer (se ignora sin error).
	lineas[#lineas + 1] = L["Versión de la Red: %d · mensajes que no se entendieron: %d · de un Alfa más nuevo: %d"]:format(R.PROTO or 1, diag.malos or 0, diag.nuevos or 0)
	local env = R.UltimoEnvio()
	if env then lineas[#lineas + 1] = L["Última posición enviada %s."]:format(U.Hace(env)) end
	local manada, grupo = G.Cuentas()
	lineas[#lineas + 1] = L["A la vista: %d de la manada · %d de tu grupo"]:format(manada, grupo)
	if C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted then
		local ok, r = pcall(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)
		if ok and U.Leer(r) ~= nil then lineas[#lineas + 1] = L["El reino limita los mensajes de addon salientes: %s"]:format(U.Leer(r) and L["sí"] or L["no"]) end
	end
	local s = S.Actual()
	if s then lineas[#lineas + 1] = L["Siguiendo a %s."]:format(s.nombre or "?") end
	for _, l in ipairs(lineas) do N.LineaChat("  " .. l) end
end

N.Comando("manada", function(rest)
	local cmd, arg = tostring(rest or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = U.Plegar(cmd or "")
	if cmd == "" then
		P.Abrir()
	elseif cmd == "llamar" or cmd == "call" then
		if M.Llamado then M.Llamado.LlamarYDecir() end
	elseif cmd == "plano" or cmd == "layer" then
		AlfaManada.CambiarPlano()
	elseif (cmd == "tiene" or cmd == "quien" or cmd == "quién" or cmd == "who") and M.QuienTiene then
		if arg == "" then P.Abrir() else M.QuienTiene.BuscarYDecir(arg) end
	elseif cmd == "seguir" or cmd == "follow" then
		if arg == "" then P.Abrir() else S.PorNombre(arg) end
	elseif cmd == "parar" or cmd == "stop" then
		if not S.Parar() then U.Decir(L["No estás siguiendo a nadie."]) end
	elseif cmd == "compartir" or cmd == "share" then
		local v = U.Plegar(arg)
		if SI[v] then
			AlfaManada.Compartir(true)
			U.Decir(L["La manada ya ve a tu personaje en el mapa del juego."])
		elseif NO[v] then
			AlfaManada.Compartir(false)
			U.Decir(L["La manada ya no ve a tu personaje en el mapa."])
		else
			U.Decir(on("compartir") and L["La manada ya ve a tu personaje en el mapa del juego."] or L["La manada no ve a tu personaje en el mapa."])
		end
	elseif (cmd == "hermandad" or cmd == "guild") and M.Hermandad then
		-- 1.5.7 (P4): la pregunta de la hermandad, también por comando.
		local v = U.Plegar(arg)
		if SI[v] then M.Hermandad.Compartir(true)
		elseif NO[v] then M.Hermandad.Compartir(false)
		else U.Decir(M.Hermandad.TextoEstado()) end
	elseif cmd == "estado" or cmd == "status" then
		estado()
	elseif (cmd == "silenciar" or cmd == "mute" or cmd == "callar") and M.Callados then
		if arg == "" then M.Callados.Decir() else M.Callados.Alternar(arg) end
	elseif (cmd == "silenciados" or cmd == "muted") and M.Callados then
		M.Callados.Decir()
	elseif cmd == "cita" and M.Cita then
		if arg == "" then P.Abrir() else
			local que, cuando = M.Cita.Leer(arg)
			if que then M.Cita.ProponerYDecir(que, cuando) else U.Decir(L["Así: /alfa cita mañana 21:30 Minas de la Muerte"]) end
		end
	elseif (cmd == "tablon" or cmd == "tablón" or cmd == "board") and M.Tablon then
		if arg == "" then P.Abrir() else M.Tablon.PonerYDecir("m", arg) end
	elseif cmd == "spot" and M.Notas then
		if arg == "" then U.Decir(L[M.Notas.MOTIVOS.textoSpot]) else M.Notas.AgregarYDecir(arg, "spot") end
	elseif cmd == "nota" and M.Notas then
		if arg == "" then U.Decir(L[M.Notas.MOTIVOS.texto]) else M.Notas.AgregarYDecir(arg) end
	else
		ayuda()
	end
end, L["La Jauría: tu manada en el mapa, Seguir y el clan (/alfa manada ayuda)"])

-- 1.2.9: /alfa plano (sin más: cambiar de plano; «estado»: cómo está el tuyo).
N.Comando("plano", function(rest)
	local cmd = U.Plegar(tostring(rest or ""))
	if cmd == "estado" or cmd == "status" then
		local p = AlfaManada.Plano()
		U.Decir(p and L["Estás en la %s. Cómo está: %s."]:format(p.nombre, p.texto) or L[M.Plano.MOTIVOS.sincapa])
	else
		AlfaManada.CambiarPlano()
	end
end, L["Cambiar de plano: te pasa al de un lobo de la manada con su guarida abierta"])

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

local pendiente = {}
local function luego(clave, seg, fn)
	if pendiente[clave] then return end
	pendiente[clave] = true
	N.Despues(seg, function()
		pendiente[clave] = nil
		fn()
	end)
end

local function alPulso()
	G.LeerGrupo()
	R.Tick()
	Mapa.Refrescar()
end

N.Evento("GROUP_ROSTER_UPDATE", function()
	luego("grupo", 0.5, function()
		G.LeerGrupo()
		Mapa.Refrescar(true)
	end)
end)

-- Sin canal, la hermandad es el camino: al llegar a una, saludar.
N.Evento("PLAYER_GUILD_UPDATE", function()
	luego("hermandad", 2, function()
		if on("compartir") and R.Via() == "hermandad" then R.Saludar() end
		M.Avisar()
	end)
end)

-- Al salir de una instancia, la posición sale ya (la de antes ya caducó).
local dentro = false
N.Evento("PLAYER_ENTERING_WORLD", function()
	local ahora = U.EnInstancia()
	if dentro and not ahora then R.ForzarPosicion() end
	dentro = ahora
	luego("grupo", 1, function()
		G.LeerGrupo()
		Mapa.Refrescar(true)
	end)
end)

-- Compartir: al encenderlo se entra al canal y se saluda; al apagarlo, la
-- despedida sale primero y luego se deja el canal.
local function salirDelCanal(intento)
	if on("compartir") then return end
	if R.Pendientes() > 0 and intento < 6 then
		N.Despues(1, function() salirDelCanal(intento + 1) end)
		return
	end
	C.Querer(false)
end

local antes
N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	if not (path == "" or path == ID or path:sub(1, #ID + 1) == ID .. ".") then return end
	local ahora = on("compartir")
	if antes ~= nil and ahora ~= antes then
		if ahora then
			C.Querer(true)
			R.Saludar()
		else
			R.Despedir()
			G.OlvidarTodo()
			N.Despues(1, function() salirDelCanal(1) end)
		end
	end
	antes = ahora
	Mapa.AlCambiarAjustes()
	M.Avisar()
end)

---------------------------------------------------------------------------
-- Al entrar
---------------------------------------------------------------------------

local function hayBienvenida()
	if type(rawget(_G, "AlfaBienvenida")) == "table" then return true end
	local CA = C_AddOns
	if CA and CA.IsAddOnLoaded then
		local ok, v = pcall(CA.IsAddOnLoaded, "Alfa_Bienvenida")
		return ok and U.Leer(v) and true or false
	end
	return false
end

-- La pregunta, una sola vez, cuando no estorba.
local function preguntarSola(intento)
	local d = N.Datos(ID)
	if d.preguntado or on("compartir") or hayBienvenida() then return end
	local velo = rawget(_G, "AlfaKitVelo")
	local Kit = N.Kit
	local abierto = (Kit and Kit.DialogoAbierto and Kit.DialogoAbierto()) or (velo and velo.IsShown and velo:IsShown())
	local ocupado = U.EnInstancia() or (InCombatLockdown and InCombatLockdown()) or abierto
	if ocupado then
		if intento < 20 then N.Despues(30, function() preguntarSola(intento + 1) end) end
		return
	end
	P.Preguntar()
end

-- 1.7.7 (20): la sonda del buscador de grupos del juego (GruposJuego.lua, 1.7.0-1.7.6) ya contestó «no» y se
-- quitó. Lo que anotó (AlfaNucleoDB.manada.gruposJuego: solo números de misión) se va de tus archivos una vez,
-- con una copia antes en AlfaRespaldosDB.limpieza (la de los datos muertos, Alfa_Comodidades/Limpieza.lua),
-- que se borra sola con ella. Es la primera mudanza de los datos de la manada (N.MigracionDatos).
local LIMPIEZA_DIAS = 14
function M.QuitarGruposJuego(d)
	if type(d) ~= "table" or d.gruposJuego == nil then return false end
	local db = type(N.ArchivoRespaldos) == "function" and N.ArchivoRespaldos() or rawget(_G, "AlfaRespaldosDB")
	if type(db) ~= "table" then
		db = {}
		AlfaRespaldosDB = db
	end
	local r = db.limpieza
	if type(r) ~= "table" then
		local t = time and time() or 0
		r = { t = t, hasta = t + LIMPIEZA_DIAS * 86400, v = "1.7.7", cuenta = {}, pj = {} }
		db.limpieza = r
	end
	r.nucleo = type(r.nucleo) == "table" and r.nucleo or {}
	if r.nucleo["manada.gruposJuego"] == nil then
		r.nucleo["manada.gruposJuego"] = type(N.CopiarTabla) == "function" and N.CopiarTabla(d.gruposJuego) or d.gruposJuego
	end
	d.gruposJuego = nil
	return true
end
if N.MigracionDatos then N.MigracionDatos(ID, 1, M.QuitarGruposJuego) end

N.AlConectar(function()
	-- La 0.1.0 preguntaba por compartir con la hermandad: La Jauría es otra
	-- cosa (todos los que usan Alfa), así que se vuelve a preguntar.
	local d = N.Datos(ID)
	if d.consentimiento ~= CONSENTIMIENTO then
		d.consentimiento = CONSENTIMIENTO
		d.preguntado = nil
		d.visto = nil
		if on("compartir") then N.Set(ID, "compartir", false) end
	end
	antes = on("compartir")
	dentro = U.EnInstancia()
	pcall(G.Restaurar) -- 1.4.9 (R37): la manada de antes del /reload, tenue hasta confirmar
	R.Escuchar()
	Mapa.RegistrarEnMundo()
	N.Cada("manada.pulso", PULSO, alPulso)
	M.Cada("manada.limpieza", LIMPIEZA, function()
		G.Limpiar()
		Mapa.Refrescar(true)
	end)
	-- El canal, cuando el juego ya puso los suyos (Canal.lua espera al General).
	N.Despues(8, function()
		if on("compartir") then C.Querer(true) end
	end)
	-- Sin canal todavía, la hermandad: un saludo para ver ya a quien comparte.
	N.Despues(20, function()
		if on("compartir") and R.Via() == "hermandad" then R.Saludar() end
	end)
	N.Despues(20, function() preguntarSola(1) end)
	-- 1.2.8: Lya sabe contar lo nuevo de la manada (Pregúntale a Lya).
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
		for _, p in ipairs({
			{ id = "manada.cita", icono = "ic-reloj", pregunta = L["¿Cómo junto a la manada para una mazmorra?"],
				respuesta = L["En La Jauría, en «Citas de la manada», escribe qué, elige día y hora y pulsa «Proponer». A tu hermandad le llega con «Voy» y yo te recuerdo 15 minutos antes."] },
			{ id = "manada.quienva", icono = "ic-mazmorra", pregunta = L["¿Quién de la manada puede ir a una mazmorra conmigo?"],
				respuesta = L["Al llegar a una zona con una mazmorra para tu nivel, te digo quién de la manada anda cerca y va a tu nivel, con «Invitar»."] },
			{ id = "manada.reloj", icono = "ic-raros", pregunta = L["¿Cuándo vuelve un raro?"],
				respuesta = L["Cuando ves caer a un raro, me acuerdo: en su cuadro y en La Jauría te digo hace cuánto lo cazaron y si pudo volver ya (a la media hora, más o menos)."] },
			{ id = "manada.notas", icono = "icon-note", pregunta = L["¿Puedo dejar notas en el mapa?"],
				respuesta = L["Sí: escribe /alfa nota y tu texto, o usa «Nota aquí» en La Jauría. Sale en tu mapa donde estás; un clic y la flecha te lleva."] },
			-- 1.2.9
			{ id = "manada.plano", icono = "ic-manada", pregunta = L["¿Cómo me cambio de plano si hay mucha gente?"],
				respuesta = L["Pulsa «Cambiar de plano» en La Jauría o escribe /alfa plano: le pido a un lobo con su guarida abierta en otro plano que te invite. Acepta, y al llegar sales del grupo."] },
			{ id = "manada.quientiene", icono = "ic-bolsas", pregunta = L["¿Alguien de la manada tiene lo que busco?"],
				respuesta = L["En La Jauría, en «¿Quién tiene…?», escribe el objeto y pulsa «Buscar». Te contestan los lobos de tu hermandad que lo permiten, con «Susurrar» para pedírselo."] },
			{ id = "manada.semana", icono = "ic-reloj", pregunta = L["¿Qué hizo la manada esta semana?"],
				respuesta = L["En La Jauría está «La semana de la manada»: misiones, raros, mazmorras y niveles de los lobos que la comparten. Nadie compite: todo suma."] },
			-- 1.3.0
			{ id = "manada.spots", icono = "ic-recoleccion", pregunta = L["¿Dónde caza o recolecta la manada?"],
				respuesta = L["Marca un buen lugar con «Buen lugar aquí» en La Jauría o /alfa spot. Sale dorado en tu mapa y, si lo compartes, también en el de tu hermandad."] },
			{ id = "manada.tablon", icono = "ic-lista", pregunta = L["¿Cómo encuentro grupo en la manada?"],
				respuesta = L["En La Jauría está «El tablón de la manada»: pon qué buscas y a tu hermandad le llega. Se quita solo en una hora."] },
			{ id = "manada.mentor", icono = "ic-manada", pregunta = L["¿Puedo cuidar a un lobo nuevo?"],
				respuesta = L["Sí: en «Mentor», pulsa «Adoptar» junto a un lobo 10 niveles menor. Si acepta, ves cómo va y te aviso si se atora."] },
			{ id = "manada.botin", icono = "ic-bolsas", pregunta = L["¿Y si me sale algo que le sirve a otro lobo?"],
				respuesta = L["Te aviso con «Regalárselo»: abre el comercio si está a tu lado o te deja su nombre en el correo. Necesitan compartir su clase y nivel."] },
			{ id = "manada.guaridasvivo", icono = "ic-huella", pregunta = L["¿En qué guarida anda la manada?"],
				respuesta = L["En La Jauría, «Las guaridas de la manada» dice cuántos lobos hay en cada guarida de cada zona. En el mapa también sale."] },
			{ id = "manada.calendario", icono = "ic-reloj", pregunta = L["¿Qué citas tiene la manada esta semana?"],
				respuesta = L["En La Jauría, «El calendario de la manada» acomoda las citas de los próximos siete días."] },
			-- 1.5.7 (P4, C10)
			{ id = "manada.hermandad", icono = "ic-manada", pregunta = L["¿Qué comparto con mi hermandad?"],
				respuesta = L["Con «Compartir con mi hermandad» en La Jauría, tu hermandad ve tu clase y nivel, tu semana y tus logros, y contestas «¿Quién tiene…?». Es un solo clic, con «Deshacer», y nunca dice dónde estás."] },
			{ id = "manada.meta", icono = "ic-reloj", pregunta = L["¿Qué es la meta de la manada?"],
				respuesta = L["Cuando tú y otro lobo comparten su semana, «La semana de la manada» pone una meta de misiones entre todos: lo de la semana pasada y un poquito más. Al cumplirla, aúllo por la manada."] },
		}) do
			p.modulo = ID
			pcall(Lya.Ensenar, p)
		end
	end
end)
