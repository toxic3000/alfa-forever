-- Alfa - La Jauría: los lobos de tu hermandad que usan Alfa (1.3.9).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Dos pedidos en uno:
--   * «¿Dónde está la manada?» (el panel del Escritorio): quién de tu
--     hermandad con Alfa está conectado, su nivel y su zona.
--   * Quiénes usan Alfa y con qué versión, para saber quién debe actualizar
--     (/alfa lobos, y el mismo panel).
-- Va por la Red de La Jauría (AlfaManada.Red, tipo "k", con la marca de tu
-- facción) y solo a tu hermandad: nunca a canales ni a desconocidos.
--   1k|v|<versión>|<nivel>|<mapa>|<marcas>   lo mío (mapa 0 si no compartes tu ubicación);
--                                    1.5.7 (P4): <marcas> = lo que compartes con tu hermandad
--                                    (b botín, s semana, l logros, t «¿Quién tiene…?», Hermandad.lua);
--                                    sin nada que compartir no va (un 1.5.7 sin 5.º campo = nada).
--                                    Un Alfa de antes lee solo los campos 2 a 4: el 5.º lo ignora.
--   1k|q                             «¿quién anda?»: cada quien responde una vez, sin prisa
--   1k|q|w                           (1.5.6, A3) lo mismo, «respóndeme a mí»: la
--                                    respuesta va por susurro solo a quien preguntó
-- 1.5.6 (A3): antes cada lobo respondía a TODA la hermandad (con 40
-- conectados, 39 mensajes que oían los 40 por cada lobo que entraba). Ahora:
--   * quien pregunta (1.5.6 o más) pide «respóndeme a mí» y las respuestas le
--     llegan por susurro, repartidas en Ce.TURNO s (no todas de golpe); a una
--     pregunta vieja (sin «w») se responde como antes, a la hermandad;
--   * al entrar no se pregunta si lo guardado es fresco (alguien habló hace
--     menos de Ce.FRESCO s: un /reload, un cambio de personaje);
--   * una respuesta por susurro solo vale de alguien de tu hermandad y en los
--     Ce.ESPERA s después de tu pregunta.
-- Tu versión sale con manada.censo (de fábrica, sí); tu nivel, solo si
-- compartes tu ubicación o tu clase y nivel (manada.botinCompartir); tu zona,
-- solo si compartes tu ubicación con La Jauría (manada.compartir).
-- Se recuerda por cuenta (AlfaNucleoDB.manada.censo): nombre, versión, nivel
-- y cuándo se supo, 30 días como mucho y 300 lobos.
--   Ce.Lista() -> { { clave, nombre, version, nivel, mapa, zona, t, conectado, yo, vieja, nueva, comparte } }
--     (1.5.7) comparte = "bslt" | "" | nil (Alfa de antes: no se sabe)
--   Ce.Conectados() ; Ce.Nueva() -> versión más nueva que la tuya | nil ; Ce.Comparar(a, b)
-- 1.3.9 (revisión 8): «Hay una versión nueva» solo con una versión de números
-- («1.4.0», nunca «dev») más nueva que la tuya que dicen al menos 2 lobos
-- distintos, o 1 de rango alto de tu hermandad (líder u oficial): un solo
-- lobo no hace saltar el aviso a toda la hermandad con «99.0».

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local U = M.U
local ID = M.ID

local type, ipairs, pairs, tonumber, tostring, format, floor, max, min = type, ipairs, pairs, tonumber, tostring, string.format, math.floor, math.max, math.min

local Ce = {}
M.Censo = Ce

Ce.TIPO = "k"
Ce.CONECTADO = 600      -- se cuenta como conectado si habló hace menos de 10 min
Ce.OLVIDA = 30 * 86400
Ce.MAX = 300
local HUECO = 60        -- lo mío sale como mucho una vez por minuto
local RESP = 120        -- a «¿quién anda?» se responde como mucho una vez cada 2 min
Ce.FRESCO = 600         -- 1.5.6 (A3): lo guardado con menos de 10 min no se vuelve a preguntar al entrar
Ce.TURNO = { 2, 30 }    -- 1.5.6 (A3): la respuesta sale entre 2 y 30 s después (cada lobo a su turno)
Ce.ESPERA = 90          -- 1.5.6 (A3): s en que vale una respuesta por susurro a tu pregunta
Ce.version = 0          -- sube con cada lobo que se anota (la página de La Jauría lo mira)

local function activo() return N.Get(ID, "censo") ~= false end
local function compartoZona() return N.Get(ID, "compartir") and true or false end
local function ahora() return time() end
local function red() local Mn = rawget(_G, "AlfaManada") return type(Mn) == "table" and type(Mn.Red) == "table" and Mn.Red or nil end

local function datos()
	local d = N.Datos(ID)
	if type(d.censo) ~= "table" then d.censo = {} end
	return d.censo
end

local function miVersion() return (tostring(N.version or "dev"):gsub("[|%s]", "")) end
Ce.MiVersion = miVersion

-- "1.3.9" contra "1.3.10": -1, 0 o 1. Lo que no es número («dev») no se
-- puede comparar: cuenta como igual (ni más nueva ni vieja).
function Ce.Comparar(a, b)
	a, b = tostring(a or ""), tostring(b or "")
	if a == b then return 0 end
	local pa, pb = {}, {}
	for x in a:gmatch("%d+") do pa[#pa + 1] = tonumber(x) end
	for x in b:gmatch("%d+") do pb[#pb + 1] = tonumber(x) end
	if #pa == 0 or #pb == 0 then return 0 end
	for i = 1, max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then return x < y and -1 or 1 end
	end
	return 0
end

---------------------------------------------------------------------------
-- Enviar
---------------------------------------------------------------------------
local ultimoEnvio, ultimaResp = -math.huge, -math.huge

local function miMapa()
	if not compartoZona() then return 0 end
	local C = C_Map
	if not (C and C.GetBestMapForUnit) then return 0 end
	local ok, m = pcall(C.GetBestMapForUnit, "player")
	m = ok and tonumber(N.Leer(m)) or nil
	return m and U.ZonaDe(m) or m or 0
end

-- Tu nivel solo si compartes tu ubicación o tu clase y nivel (manada.botinCompartir).
local function comparteNivel() return compartoZona() or N.Get(ID, "botinCompartir") and true or false end

-- 1.5.7 (P4): lo que compartes con tu hermandad, en letras (Hermandad.lua).
local function misMarcas()
	local Hm = M.Hermandad
	local ok, s = pcall(function() return Hm and Hm.Marcas() or "" end)
	return ok and type(s) == "string" and s or ""
end

-- (sin nada que compartir, el mensaje es el de siempre: 4 campos)
function Ce.Mensaje()
	local nivel = comparteNivel() and UnitLevel and tonumber(N.Leer(UnitLevel("player"))) or 0
	local m = format("v|%s|%d|%d", miVersion(), nivel or 0, tonumber(miMapa()) or 0)
	local marcas = misMarcas()
	return marcas ~= "" and (m .. "|" .. marcas) or m
end

-- 1.5.7 (P4): el 5.º campo: solo letras minúsculas (hasta 8; un Alfa más nuevo
-- puede traer otras) y de ellas se quedan las que Alfa conoce. nil: llegó algo
-- raro; "": no comparte nada.
function Ce.LeerMarcas(s)
	if type(s) ~= "string" or #s > 8 or not s:match("^%l*$") then return nil end
	return (s:gsub("[^bslt]", ""))
end
-- Lo que comparte un lobo: con 5.º campo, sus letras; sin él, un Alfa 1.5.7 o
-- más nuevo no comparte nada (""); uno de antes no lo dice (nil: no cuenta).
Ce.DESDE_MARCAS = "1.5.7"
function Ce.Comparte(version, campo)
	if campo ~= nil then return Ce.LeerMarcas(campo) end
	if type(version) == "string" and version:match("^%d+%.%d+%.%d+$") and Ce.Comparar(version, Ce.DESDE_MARCAS) >= 0 then return "" end
	return nil
end

function Ce.Enviar(forzar)
	if not activo() then return false end
	local R = red()
	if not (R and R.EnviarHermandad) then return false end
	local t = GetTime and GetTime() or ahora()
	if not forzar and t - ultimoEnvio < HUECO then return false end
	ultimoEnvio = t
	return R.EnviarHermandad("censo", Ce.TIPO, Ce.Mensaje()) and true or false
end

-- 1.5.6 (A3): ¿alguien de tu hermandad habló hace menos de Ce.FRESCO s?
function Ce.Fresco()
	local t = ahora()
	for _, x in pairs(datos()) do
		if type(x) == "table" and t - (tonumber(x.t) or 0) < Ce.FRESCO then return true end
	end
	return false
end

local preguntadoEn = -math.huge
-- forzar: también con lo guardado fresco (el botón «Preguntar ahora»).
function Ce.Preguntar(forzar)
	if not activo() then return false end
	local R = red()
	if not (R and R.EnviarHermandad) then return false end
	if not forzar and Ce.Fresco() then return false end
	preguntadoEn = GetTime and GetTime() or ahora()
	return R.EnviarHermandad("censo.q", Ce.TIPO, "q|w") and true or false
end

-- La respuesta a «¿quién anda?»: por susurro a quien preguntó (si lo pidió) o,
-- a una pregunta de un Alfa de antes, a la hermandad como siempre.
function Ce.Responder(destino)
	if not activo() then return false end
	local R = red()
	if not R then return false end
	if destino and R.EnviarLibre then
		return R.EnviarLibre("censo.r", Ce.TIPO, Ce.Mensaje(), destino) and true or false
	end
	return Ce.Enviar(true)
end

-- ¿Es de tu hermandad? (para aceptar su respuesta por susurro)
local function deMiHermandad(remitente)
	local G = rawget(_G, "C_GuildInfo")
	local fn = type(G) == "table" and G.MemberExistsByName
	if type(fn) ~= "function" or type(remitente) ~= "string" then return false end
	local ok, si = pcall(fn, U.Destino(remitente) or remitente)
	return ok and N.Leer(si) == true
end
Ce.DeMiHermandad = deMiHermandad

---------------------------------------------------------------------------
-- Recibir
---------------------------------------------------------------------------
local function podar()
	local d = datos()
	local t, n = ahora(), 0
	local lista = {}
	for k, x in pairs(d) do
		if type(x) ~= "table" or t - (tonumber(x.t) or 0) > Ce.OLVIDA then d[k] = nil
		else n = n + 1 lista[#lista + 1] = { k, tonumber(x.t) or 0 } end
	end
	if n > Ce.MAX then
		table.sort(lista, function(a, b) return a[2] < b[2] end)
		for i = 1, n - Ce.MAX do d[lista[i][1]] = nil end
	end
end
Ce.Podar = podar

function Ce.AlMensaje(clave, remitente, campos, canal)
	if not activo() or type(campos) ~= "table" then return end
	if canal == "WHISPER" then
		-- 1.5.6 (A3): solo la respuesta a TU pregunta, de alguien de tu hermandad.
		local t = GetTime and GetTime() or ahora()
		if campos[1] ~= "v" or t - preguntadoEn > Ce.ESPERA or not deMiHermandad(remitente) then return end
	elseif canal ~= "GUILD" then
		return
	end
	if campos[1] == "q" then
		local t = GetTime and GetTime() or ahora()
		if t - ultimaResp < RESP then return end
		ultimaResp = t
		local destino = campos[2] == "w" and type(remitente) == "string" and remitente or nil
		N.Una("manada.censo.resp", Ce.TURNO[1] + math.random() * (Ce.TURNO[2] - Ce.TURNO[1]), function() Ce.Responder(destino) end)
		return
	end
	if campos[1] ~= "v" then return end
	local version = type(campos[2]) == "string" and campos[2]:match("^[%w%.%-]+$") and campos[2]:sub(1, 16) or nil
	local nivel = tonumber(campos[3])
	local mapa = tonumber(campos[4])
	if not version or (campos[3] and not nivel) or (campos[4] and not mapa) then return end
	if type(clave) ~= "string" or clave == "" then return end
	if nivel and (nivel < 1 or nivel > 200) then nivel = nil end -- 0: no lo comparte
	if mapa and (mapa <= 0 or mapa > 100000) then mapa = nil end
	local d = datos()
	-- 1.4.0 (plan 9): f = el bando (la Red va por facción): el instalador cuenta los lobos de cada lado.
	d[clave] = { nombre = U.Mostrar(remitente), version = version, nivel = nivel, mapa = mapa, t = ahora(),
		f = N.FaccionLetra and N.FaccionLetra() or nil, comparte = Ce.Comparte(version, campos[5]) }
	Ce.version = Ce.version + 1
	podar()
	if N.Emitir then N.Emitir("ALFA_MANADA_CENSO") end
	-- Alguien trae una versión más nueva que la tuya: se dice una vez por
	-- versión, cuando la confirman 2 lobos (o 1 de rango alto).
	if Ce.Comparar(version, miVersion()) > 0 then
		local nueva, quien = Ce.Nueva()
		if nueva then Ce.AvisarNueva(nueva, quien) end
	end
end

local avisada = {}
function Ce.AvisarNueva(version, quien)
	if avisada[version] or not (K and K.Aviso) then return false end
	local dn = N.Datos(ID)
	if dn.censoAvisada == version then avisada[version] = true return false end
	avisada[version] = true
	dn.censoAvisada = version
	local libre = N.AlLibre or function(_, f) f() end
	libre("manada.censo.nueva", function()
		K.Aviso({ id = "manada.censoNueva", icono = "ic-manada", tono = "acento", duracion = 8, prioridad = 4, detalle = true,
			titulo = format(L["Hay una versión nueva de Alfa: %s"], version),
			texto = format(L["%s ya la usa. Tú tienes la %s: búscala en CurseForge o con Instalar-Alfa."], quien or "?", miVersion()) })
	end, 4)
	return true
end

---------------------------------------------------------------------------
-- Leer
---------------------------------------------------------------------------
function Ce.Lista()
	local out = {}
	local t = ahora()
	local mia = miVersion()
	local yo = U.Clave(UnitName and N.Leer(UnitName("player")) or "")
	for clave, x in pairs(datos()) do
		if type(x) == "table" and clave ~= yo then
			local e = { clave = clave, nombre = x.nombre or clave, version = x.version, nivel = x.nivel, mapa = x.mapa, t = x.t,
				conectado = t - (tonumber(x.t) or 0) <= Ce.CONECTADO, comparte = type(x.comparte) == "string" and x.comparte or nil }
			e.zona = e.mapa and U.NombreMapa(e.mapa) or nil
			local c = Ce.Comparar(e.version, mia)
			e.vieja, e.nueva = c < 0 or nil, c > 0 or nil
			out[#out + 1] = e
		end
	end
	table.sort(out, function(a, b)
		if a.conectado ~= b.conectado then return a.conectado end
		if (a.nivel or 0) ~= (b.nivel or 0) then return (a.nivel or 0) > (b.nivel or 0) end
		return tostring(a.nombre) < tostring(b.nombre)
	end)
	return out
end

function Ce.Conectados()
	local out = {}
	for _, e in ipairs(Ce.Lista()) do if e.conectado then out[#out + 1] = e end end
	return out
end

-- Una versión de verdad: solo números, «1.4.0».
local function numerica(v) return type(v) == "string" and v:match("^%d+%.%d+%.%d+$") ~= nil end
Ce.Numerica = numerica

-- ¿Es líder u oficial de tu hermandad? (rango 0 o 1 en tu lista de la hermandad)
local function rangoAlto(nombre)
	if type(GetNumGuildMembers) ~= "function" or type(GetGuildRosterInfo) ~= "function" then return false end
	local clave = U.Clave(nombre)
	if not clave then return false end
	local ok, n = pcall(GetNumGuildMembers)
	n = ok and tonumber(N.Leer(n)) or 0
	for i = 1, min(n, 1000) do
		local okI, quien, _, rango = pcall(GetGuildRosterInfo, i)
		if okI and type(quien) == "string" and not N.Secreto(quien) and U.Clave(quien) == clave then
			rango = tonumber(N.Leer(rango))
			return rango ~= nil and rango <= 1
		end
	end
	return false
end
Ce.RangoAlto = rangoAlto

-- La versión más nueva que la tuya que la manada confirma: la que tienen (o
-- pasan) al menos 2 lobos distintos, o la de un lobo de rango alto. Solo
-- versiones de números. -> versión, quién | nil
function Ce.Nueva()
	local mia = miVersion()
	local nuevas = {}
	for _, e in ipairs(Ce.Lista()) do
		if numerica(e.version) and Ce.Comparar(e.version, mia) > 0 then nuevas[#nuevas + 1] = e end
	end
	if #nuevas == 0 then return nil end
	table.sort(nuevas, function(a, b) return Ce.Comparar(a.version, b.version) > 0 end)
	-- La segunda más alta: al menos 2 lobos la tienen o la pasan.
	local mejor, quien
	if nuevas[2] then mejor, quien = nuevas[2].version, nuevas[2].nombre end
	for _, e in ipairs(nuevas) do
		if mejor and Ce.Comparar(e.version, mejor) <= 0 then break end
		if rangoAlto(e.nombre) then mejor, quien = e.version, e.nombre break end
	end
	return mejor, quien
end

-- Cuántos con cada versión -> { { version, n } } (la más nueva primero), con la tuya.
function Ce.Versiones()
	local por = { [miVersion()] = 1 }
	for _, e in ipairs(Ce.Lista()) do if e.version then por[e.version] = (por[e.version] or 0) + 1 end end
	local out = {}
	for v, n in pairs(por) do out[#out + 1] = { version = v, n = n } end
	table.sort(out, function(a, b) return Ce.Comparar(a.version, b.version) > 0 end)
	return out
end

---------------------------------------------------------------------------
-- La ventana «Lobos con Alfa» (/alfa lobos)
---------------------------------------------------------------------------
local v, ui = nil, {}

local function hace(t)
	local s = max(0, ahora() - (tonumber(t) or 0))
	if s < 120 then return L["hace un momento"] end
	if s < 3600 then return format(L["hace %d min"], floor(s / 60)) end
	if s < 86400 then return format(L["hace %d h"], floor(s / 3600)) end
	return N.Plural(floor(s / 86400), L["hace %d día"], L["hace %d días"])
end
Ce.Hace = hace

-- 1.4.3 (UX-B21): buscar por nombre o zona y ver solo a los conectados
-- (lo segundo se recuerda). -> lista filtrada
function Ce.Filtrada(texto, soloConectados)
	local q = U.Plegar(texto or "")
	local out = {}
	for _, e in ipairs(Ce.Lista()) do
		local pasa = not soloConectados or e.conectado
		if pasa and q ~= "" then
			pasa = U.Plegar(e.nombre or ""):find(q, 1, true) or U.Plegar(e.zona or ""):find(q, 1, true)
				or U.Plegar(e.version or ""):find(q, 1, true)
		end
		if pasa then out[#out + 1] = e end
	end
	return out
end
function Ce.SoloConectados() return N.Datos(ID).censoSoloConectados == true end

function Ce.Tarjetas(texto, soloConectados)
	local out = {}
	for _, e in ipairs((texto or soloConectados) and Ce.Filtrada(texto, soloConectados) or Ce.Lista()) do
		local partes = {}
		if e.nivel then partes[#partes + 1] = format(L["Nivel %d"], e.nivel) end
		if e.conectado and e.zona then partes[#partes + 1] = e.zona end
		partes[#partes + 1] = e.conectado and L["Conectado"] or hace(e.t)
		if e.vieja then partes[#partes + 1] = L["Debe actualizar"] elseif e.nueva then partes[#partes + 1] = L["Más nueva"] end
		out[#out + 1] = { variante = "compacta", icono = "ic-manada", tono = e.vieja and "aviso" or (e.conectado and "exito" or "neutro"),
			titulo = e.nombre, texto = table.concat(partes, "  \194\183  "),
			valor = e.version and format(L["Alfa %s"], e.version) or "?",
			ayuda = e.vieja and L["Tiene una versión de Alfa más vieja que la tuya: dile que actualice."]
				or (e.nueva and L["Tiene una versión más nueva que la tuya."] or nil),
			-- 1.4.3 (UX-B21): a quien está conectado, un susurro a un clic (lo envías tú).
			accion = e.conectado and { texto = L["Susurrar"], alClic = function() U.Susurrar(e.nombre) end } or nil }
	end
	return out
end

local buscado = ""
local function llenar()
	if not (v and v:IsShown()) then return end
	local total = #Ce.Lista()
	local lista = Ce.Tarjetas(buscado, Ce.SoloConectados())
	local conectados = #Ce.Conectados()
	local nueva = Ce.Nueva()
	local d = { icono = "ic-manada", tono = nueva and "acento" or "exito", sobre = L["Tu versión"], titulo = format(L["Alfa %s"], miVersion()) }
	if not activo() then
		d.tono, d.texto = "neutro", L["Está apagado: no compartes tu versión ni ves la de los demás. Préndelo en Ajustes > La Jauría."]
		-- 1.4.8 (U75): con su botón.
		d.accion = { texto = L["Prenderlo"], icono = "ic-manada", alClic = function() N.Set(ID, "censo", true) llenar() end }
	elseif not U.EnHermandad() then
		d.tono, d.texto = "neutro", L["Para ver a los lobos con Alfa necesitas estar en una hermandad."]
	elseif nueva then
		d.texto = format(L["Alguien de tu hermandad ya usa la %s: te conviene actualizar."], nueva)
	else
		d.texto = #lista > 0 and L["Tienes la más nueva que se ve en tu hermandad."] or L["Todavía no llega nadie. Los lobos con Alfa aparecen al conectarse."]
	end
	-- 1.4.0 (83): sin hermandad (o apagado) no hay a quién preguntar: ni la
	-- sección vacía con «Preguntar ahora» ni la insignia «1.4.0: 1» (eras tú).
	local hay = activo() and U.EnHermandad() and true or false
	local vs = {}
	if hay then
		for _, x in ipairs(Ce.Versiones()) do
			vs[#vs + 1] = { x.version .. " \194\183 " .. N.Plural(x.n, L["%d lobo"], L["%d lobos"]), x.version == miVersion() and "acento" or "neutro" }
		end
	end
	d.insignias = vs
	ui.estado:Set(d)
	ui.sec:Set(L["Lobos de tu hermandad con Alfa"], { cuenta = total > 0 and format(L["%d conectados de %d"], conectados, total) or nil,
		enlace = { texto = L["Preguntar ahora"], alClic = function() Ce.Preguntar(true) N.Una("manada.censo.ver", 4, llenar) end } })
	K.Mostrar(ui.sec, hay)
	ui.lista:Llenar(lista)
	K.Mostrar(ui.lista, #lista > 0)
	K.Mostrar(ui.barra, hay and total > 1)
	-- Nadie con ese filtro: lo dice y lo quita de un clic.
	local filtrando = total > 0 and #lista == 0
	if filtrando then
		ui.vacio:Set({ lobo = "vacio", titulo = L["Nadie así por ahora"],
			texto = Ce.SoloConectados() and L["Nadie de tu búsqueda está conectado ahora."] or L["Busca por nombre, zona o versión."],
			accion = { texto = L["Ver a todos"], icono = "ic-cerrar", alClic = function()
				N.Datos(ID).censoSoloConectados = nil
				ui.buscador:SetTexto("", true)
				buscado = ""
				ui.solo:SetValor("todos")
				llenar()
			end } })
	end
	K.Mostrar(ui.vacio, hay and filtrando)
	local h = ui.pila:Acomodar(v:AnchoCuerpo()) -- (1.4.0, 120: a todo lo ancho)
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end
Ce.Llenar = llenar

function Ce.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if not v then
		v = K.Ventana({ nombre = "AlfaManadaLobos", titulo = L["Lobos con Alfa"], subtitulo = L["Quién de tu hermandad usa Alfa, su versión y dónde anda"],
			icono = "ic-manada", ancho = 620, alto = 520, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		ui.estado = p:Agregar(K.Tarjeta(p, { variante = "estado" }))
		ui.sec = p:Agregar(K.Seccion(p, ""), { espacio = K.ESP.l })
		-- 1.4.3 (UX-B21): buscar y «Conectados».
		local b = CreateFrame("Frame", nil, p)
		ui.buscador = K.Buscador(b, { ayuda = L["Buscar por nombre, zona o versión"], alCambiar = function(t) buscado = t or "" llenar() end })
		ui.solo = K.Segmentos(b, { estilo = "segmentos", valor = Ce.SoloConectados() and "conectados" or "todos", opciones = {
			{ valor = "todos", texto = L["Todos"] }, { valor = "conectados", texto = L["Conectados"] } },
			alCambiar = function(x) N.Datos(ID).censoSoloConectados = (x == "conectados") or nil llenar() end })
		function b:Acomodar(ancho)
			self:SetWidth(ancho)
			local sh, sw = ui.solo:Acomodar(ancho)
			sh, sw = K.num(sh, K.ALTO.control), K.num(sw, 160)
			ui.buscador:ClearAllPoints() ui.buscador:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
			ui.solo:ClearAllPoints()
			if ancho - sw - K.ESP.s < 180 then
				ui.buscador:SetWidth(ancho)
				ui.solo:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(K.ALTO.control + K.ESP.s))
				self:SetHeight(K.ALTO.control + K.ESP.s + sh)
			else
				ui.buscador:SetWidth(ancho - sw - K.ESP.s)
				ui.solo:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -math.floor((K.ALTO.control - sh) / 2))
				self:SetHeight(K.ALTO.control)
			end
			return self:GetHeight()
		end
		ui.barra = p:Agregar(b, { espacio = K.ESP.s })
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "vacio", titulo = "" }), { espacio = K.ESP.s })
		ui.lista = p:Agregar(K.Rejilla(p, { min = 420, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	Ce.Preguntar()
	N.Una("manada.censo.medir", 40, Ce.Medir, { fueraDeCombate = true })
	return true
end
function Ce.Visible() return v ~= nil and v:IsShown() end

---------------------------------------------------------------------------
-- Cuándo
---------------------------------------------------------------------------
local escuchando = false
function Ce.Escuchar()
	if escuchando then return true end
	local R = red()
	if not (R and R.Escuchar) then return false end
	local ok, si = pcall(R.Escuchar, Ce.TIPO, Ce.AlMensaje, true)
	escuchando = ok and si and true or false
	return escuchando
end

-- 1.7.9 (11): un envío esperando. El forzado (al entrar, al subir de nivel, al cambiar lo que compartes) no lo
-- reemplaza uno normal (al cambiar de zona): antes los dos usaban la misma clave y, si cambiabas de zona en los 5 s
-- tras subir de nivel, el normal pisaba al forzado y tu nivel nuevo podía no compartirse (el freno de HUECO lo callaba).
local forzadoEsperando = false
function Ce.Programar(seg, forzar)
	if forzadoEsperando and not forzar then return false end
	if forzar then forzadoEsperando = true end
	N.Una("manada.censo.envio", seg, function()
		local f = forzadoEsperando
		forzadoEsperando = false
		Ce.Enviar(f)
	end)
	return true
end

N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial)
	Ce.Escuchar()
	podar()
	if inicial then
		Ce.Programar(25, true)
		N.Una("manada.censo.pregunta", 35, Ce.Preguntar)
		N.Una("manada.censo.medir", 80, Ce.Medir, { fueraDeCombate = true })
	end
end)
N.Evento("PLAYER_LEVEL_UP", function() Ce.Programar(5, true) end)
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	if compartoZona() then Ce.Programar(15) end
end)
if N.Escuchar then N.Escuchar("ALFA_MANADA_CENSO", function() if Ce.Visible() then N.Una("manada.censo.ver", 0.5, llenar) end end) end

N.Comando("lobos", function() Ce.Abrir() end, L["quién de tu hermandad usa Alfa, su versión y dónde anda"])

AlfaManada = type(AlfaManada) == "table" and AlfaManada or {}
AlfaManada.Censo = function() return Ce.Lista() end
AlfaManada.Conectados = function() return Ce.Conectados() end
AlfaManada.AbrirLobos = function() return Ce.Abrir() end
-- 1.5.0: la versión más nueva que la manada confirma (Hoy la usa en su tarjeta). -> versión, quién | nil
AlfaManada.VersionNueva = function() return Ce.Nueva() end

---------------------------------------------------------------------------
-- 1.7.1 (P2, T3): ¿cuántos lobos con Alfa se ven? Se mide solo, cuando ya
-- contestaron (al entrar, y al abrir /alfa lobos); se guarda el mejor momento:
--   N.Datos("manada").censoMedida = { con = lobos con Alfa a la vez,
--       de = conectados de tu hermandad entonces, veces, t }
-- Decide si el buscador de compañeros (Buscador.lua) tiene a quién encontrar.
---------------------------------------------------------------------------
Ce.GENTE = 10 -- conectados para que un «nadie» diga algo
Ce.VECES = 5  -- o, si nunca son tantos, las veces que se midió

local function conHermandad() return type(IsInGuild) == "function" and N.Leer(IsInGuild()) and true or false end

local intentos = 0
function Ce.Medir()
	if not conHermandad() or type(GetNumGuildMembers) ~= "function" then return nil end
	local ok, _, linea = pcall(GetNumGuildMembers)
	local de = ok and N.LeerNumero(linea) or nil
	if not de or de < 1 then -- (la lista de la hermandad aún no llega: 1.7.2, se vuelve a ver al minuto; antes se perdía la entrada)
		intentos = intentos + 1
		if intentos <= 5 then N.UnaSiNo("manada.censo.medir", 60, Ce.Medir, { fueraDeCombate = true }) end
		return nil
	end
	local con = #Ce.Conectados()
	local d = N.Datos(ID)
	local m = type(d.censoMedida) == "table" and d.censoMedida or { con = 0, de = 0, veces = 0 }
	m.veces = (tonumber(m.veces) or 0) + 1
	if con > (tonumber(m.con) or 0) or con == (tonumber(m.con) or 0) and de - 1 > (tonumber(m.de) or 0) then
		m.con, m.de, m.t = con, de - 1, ahora() -- (sin contarte a ti)
	end
	d.censoMedida = m
	if N.RevisarPorProbar then N.RevisarPorProbar() end
	return m
end

if N.PorProbar then
	N.PorProbar({ id = "manada.lobos", modulo = "manada", orden = 35, solo = true, titulo = L["Cuántos de tu hermandad usan Alfa"],
		paso = L["Se mide al entrar, cuando hay gente conectada."],
		aplica = function() return conHermandad(), L["Hace falta una hermandad."] end,
		hecho = function()
			local m = N.Datos(ID).censoMedida
			if type(m) ~= "table" then return nil end
			if (m.con or 0) > 0 then return "si", format(L["%d con Alfa entre %d conectados."], m.con, m.de or 0) end
			local s = format(L["Nadie más con Alfa entre %d conectados."], m.de or 0)
			if (m.de or 0) >= Ce.GENTE or (m.veces or 0) >= Ce.VECES then return "no", s end
			return nil, s
		end })
end
