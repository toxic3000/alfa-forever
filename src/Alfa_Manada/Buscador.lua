-- Alfa - La Jauría: «¿Quién hace esta misión?» (1.7.0, frente G: G3 y G6). toxic3000 / La
-- Jauría. GPL-3.0.
--
-- Nunca cazas solo. Desde el rastreador (el botón de la manada o el clic derecho «Buscar quién
-- la hace») preguntas a la manada quién lleva una misión; quien la lleva te contesta por
-- susurro oculto con su avance, su nivel, su zona y su idioma. La ventana «Cazan contigo»
-- (CazanContigo.lua) lo enseña.
--
-- Reglas (docs/PLAN-1.7.0.md, frente G; REGLAS-BLIZZARD.md):
--   * solo al dar clic: nada se difunde con un reloj (la red ya carga 1M cada 5 min);
--   * una búsqueda cada CADA_BUSQUEDA segundos; las respuestas salen escalonadas (una espera
--     al azar de ESPERA_MIN a ESPERA_MAX) y cada quien contesta a la misma persona una vez cada
--     CADA_RESPUESTA, y como mucho TOPE_RESPUESTAS veces en VENTANA_RESPUESTAS segundos;
--   * nunca dentro de una instancia (ni se pregunta ni se contesta); en combate la respuesta
--     espera al final (si la pregunta sigue viva);
--   * solo tu facción (Red.lua marca y filtra cada mensaje: N.ConFaccion / N.PorPrefijo);
--   * contestan solo quienes comparten con la manada y tienen «Cazar juntos» prendido
--     (manada.cazarJuntos): su línea en «Lo que compartes»;
--   * a quien silenciaste no le contestas, y lo que él contesta no sale.
--
-- Mensajes (Red.lua, prefijo AlfaManada; letras de docs/RED.md):
--   1m|<consulta>|<misión>[|a|<zona>]   por el canal o la hermandad (lo que use la Red), solo al
--                                       dar clic. «a»: además se anuncia a los lobos de esa zona
--                                       (G6, «Anunciar»): les sale una tarjeta con «Susurrar».
--   1n|<consulta>|<misión>|<avance>|<nivel>|<zona>|<CLASE>|<idioma>   por susurro, a quien preguntó.
--       avance: "3/10,0/5" (hasta 6 objetivos), "ok" (lista para entregar) o "-"; zona: el mapa
--       de su zona (0 si no se sabe), nunca su lugar exacto; idioma: el del juego ("esMX"). El
--       idioma va al final: un Alfa que no lo conozca lee los campos de antes y lo ignora.
--
--   Bu.Buscar(q) -> ok, motivo          ("compartir", "instancia", "espera", "red", "mision")
--   Bu.Anunciar(q) -> ok, motivo        (G6: a los lobos de tu zona; también busca)
--   Bu.EscribirEnChat(q) -> ok          (G6: deja el mensaje en tu cuadro de chat; tú das Intro)
--   Bu.Consulta() -> { cid, q, at, anuncio } | nil
--   Bu.Resultados() -> { { clave, nombre, destino, nivel, clase, idioma, zona, avance, listo,
--                          yardas, lugar = "cerca"|"zona"|"otra", nombreZona, mas, at } }  (por cercanía)
--   Bu.Dejar()                          deja de buscar (lo que llegue después ya no sale)
--   Bu.Espera() -> segundos para poder buscar otra vez (0: ya)
--   Bu.MOTIVOS[motivo] -> el texto para quien juega

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local Bu = {}
M.Buscador = Bu

local type, pairs, ipairs, tonumber, tostring, pcall, format = type, pairs, ipairs, tonumber, tostring, pcall, string.format
local concat, sort, floor, random, min, max = table.concat, table.sort, math.floor, math.random, math.min, math.max

local V = "1"
Bu.TIPO_PREGUNTA = "m"
Bu.TIPO_RESPUESTA = "n"
Bu.CADA_BUSQUEDA = 30        -- segundos entre dos búsquedas tuyas
Bu.VIGENCIA = 90             -- una pregunta vale esto (lo que llega después no sale)
Bu.CADA_RESPUESTA = 30       -- a la misma persona, una respuesta cada tanto
Bu.TOPE_RESPUESTAS = 10      -- respuestas tuyas (a todos) en VENTANA_RESPUESTAS
Bu.VENTANA_RESPUESTAS = 300
Bu.ESPERA_MIN, Bu.ESPERA_MAX = 0.5, 4
Bu.CADA_ANUNCIO = 300        -- la misma misión se anuncia una vez cada 5 min
Bu.CADA_ANUNCIO_LOBO = 300   -- de un mismo lobo, una tarjeta de anuncio cada 5 min
Bu.TOPE = 30                 -- respuestas que se juntan en una búsqueda
Bu.MAX_OBJETIVOS = 6

local function on(clave) return N.Get(ID, clave) and true or false end
-- Quien comparte con la manada y tiene «Cazar juntos» (el mismo permiso que 1M).
local function activo() return on("compartir") and N.Get(ID, "cazarJuntos") ~= false end
Bu.Activo = activo
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

Bu.version = 0
local function cambio()
	Bu.version = Bu.version + 1
	if N.Emitir then N.Emitir("ALFA_MANADA_BUSCADOR", Bu.version) end
end

Bu.MOTIVOS = {
	compartir = "Para buscar, prende «Que la manada vea a mi personaje en el mapa» y «Cazar juntos» en La Jauría.",
	instancia = "Dentro de una mazmorra no se pregunta a la manada.",
	espera = "Espera unos segundos antes de buscar otra vez.",
	red = "Ahora no se puede hablar con la manada. Prueba en un rato.",
	mision = "No sé qué misión es esta.",
	anuncio = "Ya la anunciaste hace poco: espera unos minutos.",
	lleno = "Tu grupo ya está completo: no cabe nadie más.",
}
function Bu.Motivo(por)
	local t = Bu.MOTIVOS[por]
	return t and L[t] or nil
end

---------------------------------------------------------------------------
-- Lo tuyo: si llevas la misión y cómo vas
---------------------------------------------------------------------------

local function Cl() return N.Cliente end

local function llevas(q)
	local C = Cl()
	if C and C.EnMision then
		local ok, si = pcall(C.EnMision, q)
		return ok and si and true or false
	end
	return false
end

local function lista(q)
	local C = Cl()
	if C and C.ListaParaEntregar then
		local ok, si = pcall(C.ListaParaEntregar, q)
		return ok and si and true or false
	end
	return false
end

-- Tu avance en `q`: "3/10,0/5" | "ok" | "-".
function Bu.MiAvance(q)
	if lista(q) then return "ok" end
	local C = Cl()
	local objs = C and C.ObjetivosMision and C.ObjetivosMision(q)
	if type(objs) ~= "table" or #objs == 0 then return "-" end
	local t = {}
	for i = 1, min(#objs, Bu.MAX_OBJETIVOS) do
		local o = objs[i]
		local cur, mx = tonumber(o.numFulfilled) or 0, tonumber(o.numRequired) or 1
		t[i] = format("%d/%d", max(0, min(cur, 999)), max(1, min(mx, 999)))
	end
	return concat(t, ",")
end

-- Los nombres de los objetivos de `q` (los tuyos, en tu idioma) | nil.
function Bu.Etiquetas(q)
	local C = Cl()
	local objs = C and C.ObjetivosMision and C.ObjetivosMision(q)
	if type(objs) ~= "table" or #objs == 0 then return nil end
	local out = {}
	for i, o in ipairs(objs) do
		local e = C.EtiquetaObjetivo and C.EtiquetaObjetivo(o.text) or ""
		out[i] = (type(e) == "string" and e ~= "") and e or nil
	end
	return out
end

local function miNivel()
	if not UnitLevel then return 0 end
	local n = N.LeerNumero and N.LeerNumero(UnitLevel("player"), 0) or 0
	return (type(n) == "number" and n > 0 and n <= 200) and floor(n) or 0
end

local function miClase()
	if not UnitClass then return "" end
	local _, c = UnitClass("player")
	c = U.Texto(c)
	return (type(c) == "string" and c:match("^%u+$")) and c or ""
end

local function miIdioma()
	local l = GetLocale and GetLocale()
	l = U.Texto(l)
	return (type(l) == "string" and l:match("^%l%l%u%u$")) and l or ""
end

local function miZona()
	local map = U.MiPosicion()
	return map and U.ZonaDe(map) or nil
end
Bu.MiZona = miZona

-- El título de una misión: la tuya (Juntos la leyó del diario) o la del juego.
function Bu.Titulo(q)
	local J = M.Juntos
	local t = J and J.Mias and J.Mias()[q]
	if type(t) == "string" and t ~= "" then return t end
	if N.TituloMision then
		local ok, s = pcall(N.TituloMision, q, L["una misión"])
		if ok and type(s) == "string" and s ~= "" then return s end
	end
	return L["una misión"]
end

---------------------------------------------------------------------------
-- Preguntar
---------------------------------------------------------------------------

local consulta -- { cid, q, at, anuncio, respuestas = { clave -> r }, n }
local ultimaBusqueda = -math.huge
local anunciadas = {} -- q -> momento del último anuncio
local cuenta = 0

function Bu.Espera()
	local falta = Bu.CADA_BUSQUEDA - (U.Ahora() - ultimaBusqueda)
	return falta > 0 and math.ceil(falta) or 0
end

-- 1.8.8 (grupo, M9): con 5 en el grupo (no banda) buscar a otros no sirve: no cabe nadie y la manada recibiría un
-- mensaje de balde.
local function grupoLleno()
	local g, r = rawget(_G, "IsInGroup"), rawget(_G, "IsInRaid")
	if not (g and N.Si(g())) or (r and N.Si(r())) then return false end
	return (N.LeerNumero(rawget(_G, "GetNumGroupMembers") and GetNumGroupMembers(), 0) or 0) >= 5
end
Bu.GrupoLleno = grupoLleno

local function puedePreguntar(q)
	if not q or q <= 0 then return false, "mision" end
	if not activo() then return false, "compartir" end
	if U.EnInstancia() then return false, "instancia" end
	if grupoLleno() then return false, "lleno" end
	return true
end

-- 1.8.8 (grupo, M10): quien ya va en tu grupo no es una respuesta: no hay a quién invitar.
local function enMiGrupo(destino)
	local C = N.Cliente
	if not (C and C.RemitenteEs and type(destino) == "string") then return false end
	if C.RemitenteEs(destino, "player") then return true end
	local g = rawget(_G, "IsInGroup")
	if not (g and N.Si(g())) then return false end
	local n = N.LeerNumero(rawget(_G, "GetNumSubgroupMembers") and GetNumSubgroupMembers(), 0) or 0
	for i = 1, math.min(n, 4) do
		if C.RemitenteEs(destino, "party" .. i) then return true end
	end
	return false
end

local function preguntar(q, anuncio)
	cuenta = (cuenta % 999) + 1
	local cid = tostring(cuenta)
	local texto = format("%sm|%s|%d", V, cid, q)
	local zona = anuncio and miZona() or nil
	if anuncio then texto = texto .. "|a|" .. tostring(zona or 0) end
	if not M.Red.Enviar("m", texto) then return false, "red" end
	ultimaBusqueda = U.Ahora()
	consulta = { cid = cid, q = q, at = ultimaBusqueda, anuncio = anuncio and true or nil, respuestas = {}, n = 0 }
	cambio()
	return true
end

function Bu.Buscar(q)
	q = tonumber(q)
	local ok, por = puedePreguntar(q)
	if not ok then return false, por end
	if Bu.Espera() > 0 then return false, "espera" end
	return preguntar(q, false)
end

-- G6: a los lobos de tu zona por la red (como el Tablón, con la misión). También es una búsqueda.
function Bu.Anunciar(q)
	q = tonumber(q)
	local ok, por = puedePreguntar(q)
	if not ok then return false, por end
	local ahora = U.Ahora()
	if anunciadas[q] and ahora - anunciadas[q] < Bu.CADA_ANUNCIO then return false, "anuncio" end
	-- (un anuncio justo después de buscar: lo pide el clic, no un reloj; aun así, no dos en el mismo segundo)
	if ahora - ultimaBusqueda < 1 then return false, "espera" end
	local hecho, motivo = preguntar(q, true)
	if hecho then
		U.Podar(anunciadas, Bu.CADA_ANUNCIO, ahora)
		anunciadas[q] = ahora
	end
	return hecho, motivo
end

-- G6: el mensaje queda escrito en tu cuadro de chat; tú eliges el canal y das Intro. Nunca sale solo.
-- 1.7.7 (mejora 9): con el enlace de la misión (el mismo que tu chat de misiones, AlfaBase.ChatGrupo.Enlace):
-- quien lo lea le pasa el ratón y ve cuál es. Sin enlace del juego, con su nombre entre comillas, como antes.
local function enlaceMision(q)
	local Cg = rawget(_G, "AlfaBase") and AlfaBase.ChatGrupo
	if not (Cg and Cg.Enlace) then return nil end
	local ok, l = pcall(Cg.Enlace, q)
	if ok and type(l) == "string" and l:find("|H", 1, true) then return l end
	return nil
end
function Bu.TextoChat(q)
	-- 1.8.2 (10): un solo texto de «Busco grupo» en Alfa, con la zona (N.PedirGrupo, Alfa_Nucleo/PedirGrupo.lua)
	local Pg = N.PedirGrupo
	if Pg and Pg.Texto then
		local s = Pg.Texto({ qid = q })
		if s then return s end
	end
	local n = miNivel()
	local l = enlaceMision(q)
	if l then
		if n > 0 then return format(L["Busco grupo para %s (nivel %d). ¡Susúrrame!"], l, n) end
		return format(L["Busco grupo para %s. ¡Susúrrame!"], l)
	end
	local t = Bu.Titulo(q)
	if n > 0 then return format(L["Busco grupo para «%s» (nivel %d). ¡Susúrrame!"], t, n) end
	return format(L["Busco grupo para «%s». ¡Susúrrame!"], t)
end

function Bu.EscribirEnChat(q)
	q = tonumber(q)
	if not q then return false end
	local Pg = N.PedirGrupo
	if Pg and Pg.Escribir then return Pg.Escribir({ qid = q }) end -- (1.8.2: el mismo texto, y se cuenta)
	return N.AbrirChat(Bu.TextoChat(q))
end

function Bu.Consulta() return consulta end
function Bu.Buscando(q)
	local c = consulta
	if not c or U.Ahora() - c.at > Bu.VIGENCIA then return false end
	return q == nil or c.q == tonumber(q)
end

function Bu.Dejar()
	if not consulta then return end
	consulta = nil
	cambio()
end

-- (para el banco)
function Bu.Olvidar()
	consulta, ultimaBusqueda, anunciadas = nil, -math.huge, {}
	Bu.respondidoA, Bu.respuestas, Bu.tarjetas = {}, {}, {}
	cambio()
end

---------------------------------------------------------------------------
-- Las respuestas que llegan
---------------------------------------------------------------------------

local function numero(s, tope)
	if type(s) ~= "string" or not s:match("^%d+$") or #s > 9 then return nil end
	local n = tonumber(s)
	return n and n <= tope and n or nil
end

local function leerAvance(s)
	if s == "ok" then return {}, true end
	if s == "-" or type(s) ~= "string" or #s > 60 then return {}, false end
	local out = {}
	for c, m in s:gmatch("(%d+)/(%d+)") do
		if #out >= Bu.MAX_OBJETIVOS then break end
		c, m = tonumber(c), tonumber(m)
		if c and m and m > 0 and m <= 999 then out[#out + 1] = { cur = min(c, m), max = m } end
	end
	return out, false
end

-- Dónde está ese lobo para ti: yardas (solo si comparte su ubicación y es fresca), o si es de
-- tu zona. -> lugar ("cerca" | "zona" | "otra"), yardas | nil, nombre de su zona | nil
-- («otra» puede traer yardas: comparte su ubicación y anda en otra zona de tu continente)
function Bu.DondeEsta(clave, zona)
	local G = M.Gente
	local e = G and G.Alfa(clave)
	local ahora = U.Ahora()
	if e and e.map and e.at and ahora - e.at <= (G.CADUCA or 300) then
		local yd = U.Distancia(e.map, e.x, e.y)
		local suZona = U.ZonaDe(e.map)
		-- (de otra zona, aunque se sepa a cuántas yardas: va tras los de la tuya)
		if yd then return (not miZona() or suZona == miZona()) and "cerca" or "otra", yd, U.NombreMapa(suZona) end
		zona = suZona or zona
	end
	local mia = miZona()
	if zona and zona > 0 then
		local nombre = U.NombreMapa(zona)
		if mia and U.ZonaDe(zona) == mia then return "zona", nil, nombre end
		return "otra", nil, nombre
	end
	return "otra", nil, nil
end

-- «+2 misiones más contigo»: las que también llevan los dos (lo que dijo por 1M), sin esta.
local function masContigo(remitente, q)
	local J = M.Juntos
	local suyas = J and J.De and J.De(remitente)
	if type(suyas) ~= "table" then return 0 end
	local mias = J.Mias and J.Mias() or {}
	local n = 0
	for id in pairs(suyas) do
		if id ~= q and mias[id] then n = n + 1 end
	end
	return n
end
Bu.MasContigo = masContigo

M.Red.Oyentes.n = function(clave, remitente, _, f, canal)
	if canal ~= "WHISPER" then return end
	local c = consulta
	if not c or f[1] ~= c.cid or U.Ahora() - c.at > Bu.VIGENCIA then return end
	local q = numero(f[2], 10000000)
	if q ~= c.q then return end
	-- callados respetados: lo que contesta un lobo que silenciaste no sale.
	local Ca = M.Callados
	if Ca and Ca.Esta and Ca.Esta(clave) then
		if Ca.Contar then Ca.Contar() end
		return
	end
	if not c.respuestas[clave] and c.n >= Bu.TOPE then return end
	local avance, listo = leerAvance(f[3])
	local nivel = numero(f[4] or "", 200)
	local zona = numero(f[5] or "", 100000)
	local clase = type(f[6]) == "string" and f[6]:match("^%u+$") and f[6]:sub(1, 16) or nil
	local idioma = type(f[7]) == "string" and f[7]:match("^%l%l%u%u$") or nil
	if not c.respuestas[clave] then c.n = c.n + 1 end
	c.respuestas[clave] = { clave = clave, nombre = U.Mostrar(remitente), destino = remitente, nivel = nivel ~= 0 and nivel or nil,
		clase = clase ~= "" and clase or nil, idioma = idioma, zona = zona ~= 0 and zona or nil, avance = avance, listo = listo,
		at = U.Ahora() }
	cambio()
end

-- Lo que llegó, con dónde está cada uno (ahora) y ordenado por cercanía.
local ORDEN_LUGAR = { cerca = 1, zona = 2, otra = 3 }
function Bu.Resultados()
	local out = {}
	local c = consulta
	if not c then return out end
	local Ca = M.Callados
	for clave, r in pairs(c.respuestas) do
		if not (Ca and Ca.Esta and Ca.Esta(clave)) and not enMiGrupo(r.destino) then
			local lugar, yd, nombreZona = Bu.DondeEsta(clave, r.zona)
			r.lugar, r.yardas, r.nombreZona = lugar, yd, nombreZona
			r.mas = masContigo(r.destino, c.q)
			out[#out + 1] = r
		end
	end
	sort(out, function(a, b)
		local la, lb = ORDEN_LUGAR[a.lugar] or 9, ORDEN_LUGAR[b.lugar] or 9
		if la ~= lb then return la < lb end
		if a.yardas and b.yardas and a.yardas ~= b.yardas then return a.yardas < b.yardas end
		return (a.nombre or "") < (b.nombre or "")
	end)
	return out
end

---------------------------------------------------------------------------
-- Contestar (solo con «Cazar juntos», fuera de instancias)
---------------------------------------------------------------------------

Bu.respondidoA, Bu.respuestas, Bu.tarjetas = {}, {}, {}

local function cuantasRespuestas(ahora)
	local n = 0
	for i = #Bu.respuestas, 1, -1 do
		if ahora - Bu.respuestas[i] > Bu.VENTANA_RESPUESTAS then table.remove(Bu.respuestas, i) else n = n + 1 end
	end
	return n
end

local function contestar(clave, remitente, cid, q, pedida)
	if not activo() or U.EnInstancia() or U.SocialEnPausa() then return end
	if U.Ahora() - pedida > Bu.VIGENCIA - 5 then return end
	if not llevas(q) then return end
	local texto = format("%sn|%s|%d|%s|%d|%d|%s|%s", V, cid, q, Bu.MiAvance(q), miNivel(), miZona() or 0, miClase(), miIdioma())
	M.Red.Enviar("n:" .. clave, texto, "WHISPER", U.Destino(remitente))
end
Bu.Contestar = contestar -- (para el banco)

-- G6: el anuncio de un lobo de tu zona: una tarjeta con «Susurrar» (tu clic). Nada sale solo.
local function tarjetaAnuncio(clave, remitente, q, zona)
	if N.Get(ID, "tablonAviso") == false or enCombate() then return end
	local mia = miZona()
	if not (mia and zona and U.ZonaDe(zona) == mia) then return end
	local ahora = U.Ahora()
	local llave = clave .. ":" .. q
	if Bu.tarjetas[clave] and ahora - Bu.tarjetas[clave] < Bu.CADA_ANUNCIO_LOBO then return end
	U.Podar(Bu.tarjetas, Bu.CADA_ANUNCIO_LOBO, ahora)
	Bu.tarjetas[clave] = ahora
	local quien = U.Mostrar(remitente)
	local titulo = Bu.Titulo(q)
	local texto = llevas(q) and format(L["Para «%s», que tú también llevas."], titulo)
		or format(L["Para «%s», aquí en tu zona."], titulo)
	U.Aviso({
		de = clave, -- (callados respetados)
		titulo = format(L["%s busca grupo"], quien),
		texto = texto, icono = "ic-manada", duracion = 20,
		accion = { texto = L["Susurrar"], alClic = function()
			U.Susurrar(remitente, format(L["¡Voy contigo a «%s»!"], titulo))
			if M.CazanContigo and M.CazanContigo.GrupoPara then M.CazanContigo.GrupoPara(q) end
		end },
	})
	return llave
end
Bu.TarjetaAnuncio = tarjetaAnuncio -- (para el banco)

M.Red.Oyentes.m = function(clave, remitente, _, f, canal)
	if canal == "WHISPER" then return end -- (nunca por susurro: se difunde)
	if not activo() or U.EnInstancia() then return end
	local cid = f[1]
	if type(cid) ~= "string" or not cid:match("^%d+$") or #cid > 4 then return end
	local q = numero(f[2], 10000000)
	if not q or q <= 0 then return end
	local Ca = M.Callados
	if Ca and Ca.Esta and Ca.Esta(clave) then return end -- a quien silenciaste no le contestas
	if f[3] == "a" then tarjetaAnuncio(clave, remitente, q, numero(f[4] or "", 100000)) end
	if not llevas(q) then return end
	local ahora = U.Ahora()
	if Bu.respondidoA[clave] and ahora - Bu.respondidoA[clave] < Bu.CADA_RESPUESTA then return end
	if cuantasRespuestas(ahora) >= Bu.TOPE_RESPUESTAS then return end
	U.Podar(Bu.respondidoA, Bu.CADA_RESPUESTA, ahora)
	Bu.respondidoA[clave] = ahora
	Bu.respuestas[#Bu.respuestas + 1] = ahora
	-- Escalonadas: no todos a la vez (la cola de la Red y la de quien pregunta lo agradecen).
	local espera = Bu.ESPERA_MIN + random() * (Bu.ESPERA_MAX - Bu.ESPERA_MIN)
	N.Despues(espera, function()
		if enCombate() and N.FueraDeCombate then
			N.FueraDeCombate("manada.buscador." .. clave, function() contestar(clave, remitente, cid, q, ahora) end)
		else
			contestar(clave, remitente, cid, q, ahora)
		end
	end)
end

---------------------------------------------------------------------------
-- El rastreador (G1): cuántos lobos llevan una misión (de 1M, Juntos.lua)
---------------------------------------------------------------------------

-- -> n, { claves }: los lobos que dijeron (1M, frescos) que llevan `q`, sin los de tu grupo ni
-- los que silenciaste.
function Bu.LobosEnMision(q)
	local J = M.Juntos
	if not (J and J.ConMision) then return 0, {} end
	return J.ConMision(q)
end

---------------------------------------------------------------------------
-- El contrato (Rutas: el rastreador)
---------------------------------------------------------------------------

function AlfaManada.LobosEnMision(q)
	local ok, n = pcall(Bu.LobosEnMision, tonumber(q))
	return ok and tonumber(n) or 0
end
-- Abre «Cazan contigo» para `q` y busca (si se puede). -> ok
function AlfaManada.CazanContigo(q)
	local C = M.CazanContigo
	if not (C and C.Abrir) then return false end
	return C.Abrir(tonumber(q))
end
