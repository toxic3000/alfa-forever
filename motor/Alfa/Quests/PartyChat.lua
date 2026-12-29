-- Alfa - tus misiones en el chat (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo para Alfa (paquete 2); dice lo mismo, cuando mismo.
--
-- Líneas cortas sobre tus misiones, cada una con la marca de Alfa al
-- principio ({rt1} es la estrella de banda, que todo cliente dibuja; en ruso
-- el cliente escribe {звезда}):
--   «{rt1} Alfa: [Pieles de jabalí] Pieles 5/5, Lobos 8/8»
--   «{rt1} Alfa: [Pieles de jabalí] está lista para entregar»
--   «{rt1} Alfa: consiguió [Carta misteriosa], que inicia [La guerra del Hierro Negro]»
--   «{rt1} Alfa: ¡Misión completada: [Pieles de jabalí]!»
-- con los enlaces del juego (los corchetes sueltos los cambia el servidor: se quitan).
--
-- Dónde salen (reglas de Blizzard, docs/REGLAS-BLIZZARD.md, 3):
--   * solo, o en grupo con party.chat apagado (de fábrica): en TU chat, con
--     el lobo de Alfa en lugar de la marca; nadie más las ve;
--   * en grupo con party.chat: en el chat del grupo (o de la instancia), una
--     cada GAP s, esperando si el juego bloquea el chat (jefes), y la primera
--     vez por cuenta Alfa dice dónde apagarlo; nunca en una banda;
--   * con party.chatOnlyNeeded, nada al grupo mientras todos los conectados
--     tienen Alfa (lo dicen sus mensajes ocultos del grupo).
-- party.chatLoot: el objeto que recoges y que inicia una misión.
-- Lo de un mismo instante se junta: los objetivos de una misión hechos en
-- JUNTAR s, una línea; la que queda lista dice solo eso; varias listas a la
-- vez, en tu chat, una sola línea («3 misiones listas para entregar: …»).
-- Cada objetivo y cada misión se dice una vez mientras sigue en tu registro.
-- Al entrar, recargar, entrar a un grupo o tras una pantalla de carga, las
-- primeras CALMA s solo se aprende el registro (el juego llena las cuentas
-- tarde): nada de lo ya hecho se dice.
-- El filtro del chat del grupo: tus propias líneas se ven solo con
-- party.chatEcho; las de otros, ocultas con party.chatHideOthers; y en las de
-- Alfa la marca se dibuja como el lobo.
--
--   AlfaBase.ChatGrupo = Cg
--   Cg.LineaObjetivos(enlace, textos) -> texto | nil     (cabe en TOPE bytes)
--   Cg.Lista(enlace, qid), Cg.SoltarListas()             (las listas que se juntan)
--   1.7.7: Cg.QuienLleva(qid) -> true | false | nil (mejora 8: al grupo solo lo de misiones que alguien más
--          lleva; nil = el juego no sabe, sale como antes), Cg.Cuentas = { grupo, solo, noSe },
--          Cg.DichaEnChat(qid, s) -> bool (mejora 6), Cg.Enlace(qid) -> enlace (mejora 9).
--          Tu chat va por la salida única (N.LineaChat «misiones», mejora 10).
--   Cg.Local(texto) -> texto con el lobo                 (para tu chat)
--   Cg.Marca(texto) -> largo de la marca | nil           (si es una línea de Alfa)
--   Cg.TodosConAlfa() -> bool
--   Cg.ListaDeMas(anotar) -> bool   1.7.3: antes del nivel NOVATO, «lista para entregar» sale una sola vez por personaje
--                                   (en 10 minutos de alguien nuevo salía cuatro veces); true: ya salió, no la repitas
--   Cg.ICONO, Cg.TOPE
--   1.7.9 (mejora 33): el registro lo lee una vez por ráfaga el Diario del núcleo (AlfaNucleo.AlDiario); aquí solo
--          se piden los objetivos de las misiones cuya parte de la firma cambió (AlfaNucleo.DiarioEstado). Al entrar,
--          tras una pantalla de carga o al dejar la banda, una lectura entera propia (aprender lo de antes); sin el
--          Diario, como antes (QUEST_LOG_UPDATE). Cg.PorDiario() -> bool (va con el Diario).

local ADDON = ...
local B = AlfaBase
local T = B.T

local ipairs, pairs, type, tonumber, concat, remove = ipairs, pairs, type, tonumber, table.concat, table.remove

local Cg = {}
B.ChatGrupo = Cg

local ESPERA_LEER = 0.5 -- tras QUEST_LOG_UPDATE: una lectura por ráfaga
local CALMA = 5 -- segundos en que solo se aprende el registro
local JUNTAR = 3 -- los objetivos de una misión esperan esto a los que siguen
local GAP = 1.5 -- entre dos líneas al grupo
local REINTENTO = 2 -- mientras el juego bloquea el chat
local VIEJA = 120 -- una línea que esperó esto se tira
local COLA_MAX = 5
local NOVATO = 5 -- (1.7.3: nivel desde el que cada misión lista se dice, como siempre)
local TOPE = 255 -- lo más que lleva un mensaje del chat
local PUNTOS = "\226\128\166"
Cg.TOPE = TOPE
Cg.ICONO = "|TInterface\\AddOns\\" .. ADDON .. "\\Media\\UI\\logo:0|t"

-- La marca y los separadores por idioma (el formato del chat del grupo).
local idioma = GetLocale and GetLocale() or "enUS"
local MARCA = (idioma == "ruRU" and "{звезда} Alfa: ") or (idioma == "frFR" and "{rt1} Alfa : ") or "{rt1} Alfa: "
local COMA = (idioma == "zhCN" or idioma == "zhTW") and "，" or ", "
local FICHAS = { "{rt1}", "{звезда}" }

local Cl = B.Cliente

local enMarcha = false -- escuchando (no en banda)
local oyeRegistro, oyeBotin = false, false
local visto = {} -- qid -> { hechos = { [i] = true }, lista = bool }
local juntando = {} -- qid -> { texto, ... }
local cola = {} -- { texto, cuando }
local dichoBotin = {} -- qid -> true: su objeto ya se dijo esta sesión
local dichaEntrega = {} -- qid -> momento
local calmaHasta = 0
local leyendo, enviando = false, false
local ultimoEnvio
local listas -- los enlaces de las que quedaron listas juntas

local function ahora() return GetTime() end

local function enGrupo()
	if not (IsInGroup and IsInGroup()) then return false end
	return not (IsInRaid and IsInRaid())
end

local function canal()
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	return "PARTY"
end

local function chatBloqueado()
	local C = C_ChatInfo
	return C and C.InChatMessagingLockdown and C.InChatMessagingLockdown() and true or false
end

local function sinCorchetes(s) return (s:gsub("[%[%]]", "")) end

-- A lo más n bytes, sin partir una letra de UTF-8.
local function recortar(s, n)
	if #s <= n then return s end
	while n > 0 do
		local b = s:byte(n + 1)
		if b < 0x80 or b >= 0xC0 then break end
		n = n - 1
	end
	return s:sub(1, n)
end

local function legible(v) return B.Texto(v) ~= nil end -- (1.7.8: el secreto primero)

-- El enlace del juego (lo que pondría un Mayús+clic) o, si no, el título entre
-- comillas; nil si no hay ninguno.
local function enlace(q)
	local l = GetQuestLink and GetQuestLink(q)
	if legible(l) then return l end
	local t = Cl.TituloMision(q)
	if not legible(t) then
		local D = rawget(_G, "AlfaDatos")
		if type(D) == "table" and type(D.Nombre) == "function" then
			local bien, n = pcall(D.Nombre, "mision", q)
			if bien then t = n end
		end
	end
	if legible(t) then return B.Comillas(sinCorchetes(t)) end
	return nil
end

Cg.Enlace = enlace -- 1.7.7 (mejora 9): «Busco grupo» deja el mismo enlace en tu caja

-- «[Misión] Pieles 5/5, Lobos 8/8»: los objetivos que quepan; lo demás, «…».
function Cg.LineaObjetivos(l, textos)
	local cabe = TOPE - #MARCA - #l - 1
	if cabe <= #PUNTOS or #textos == 0 then return nil end
	for n = #textos, 1, -1 do
		local lista = concat(textos, COMA, 1, n)
		if n < #textos then lista = lista .. COMA .. PUNTOS end
		if #lista <= cabe then return l .. " " .. lista end
	end
	return l .. " " .. recortar(textos[1], cabe - #PUNTOS) .. PUNTOS
end

---------------------------------------------------------------------------
-- Quién del grupo tiene Alfa: lo dicen sus mensajes ocultos del grupo
-- (prefijo «Alfa», canal PARTY). Se olvida a quien ya no está en el grupo.
---------------------------------------------------------------------------
local conAlfa = {}

function Cg.TodosConAlfa()
	if not enGrupo() then return false end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if n == 0 then return false end
	for i = 1, n do
		local u = "party" .. i
		-- (UnitIsConnected puede llegar secreto: sin poder leerlo, cuenta como conectado)
		local conectado = true
		if UnitIsConnected then
			local c = UnitIsConnected(u)
			if not Cl.Secreto(c) and c == false then conectado = false end
		end
		if conectado then
			local nombre = Cl.NombreCompleto(u)
			if not (nombre and conAlfa[nombre]) then return false end
		end
	end
	return true
end

local function alMensajeOculto(_, prefijo, _, canalDe, quien)
	if prefijo ~= "Alfa" or canalDe ~= "PARTY" or not legible(quien) then return end
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.FaccionAjena) == "function" and Nu.FaccionAjena(quien) then return end
	local nombre = Cl.NombreRemitente(quien)
	if nombre then conAlfa[nombre] = true end
end

local function olvidarIdos()
	if not (IsInGroup and IsInGroup()) then conAlfa = {} return end
	local siguen = {}
	for i = 1, (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) do
		local nombre = Cl.NombreCompleto("party" .. i)
		if nombre and conAlfa[nombre] then siguen[nombre] = true end
	end
	conAlfa = siguen
end

local function callarAlGrupo() return B.Ajuste("party.chatOnlyNeeded") and Cg.TodosConAlfa() or false end

---------------------------------------------------------------------------
-- 1.7.7 (mejora 8): al grupo, solo lo que les sirve. ¿Alguien más del grupo lleva la misión q?
--   Cg.QuienLleva(q) -> true (alguien más la lleva) | false (nadie) | nil (el juego no sabe: secreto,
--   desconectado o sin la función). Con nil, como antes (sale al grupo): nunca se calla sin saber.
-- Pregunta por cada compañero a la pregunta de todos (N.Cliente.QuienLleva(u, q) de la mejora 5, que no lee
-- secretos y hace la pregunta de control) o, sin ella, al juego (C_QuestLog.IsUnitOnQuest) sin leer secretos.
-- Cg.Cuentas = { grupo, solo, noSe }: cuántas líneas fueron a cada lado (solo en tu PC).
---------------------------------------------------------------------------
Cg.Cuentas = { grupo = 0, solo = 0, noSe = 0 }
local function llevaUnidad(u, q)
	local f = rawget(Cl, "QuienLleva")
	if type(f) == "function" then
		local ok, v = pcall(f, u, q)
		if ok and (v == true or v == false) then return v end
		return nil
	end
	local QL = rawget(_G, "C_QuestLog")
	local g = type(QL) == "table" and rawget(QL, "IsUnitOnQuest") or nil
	if type(g) ~= "function" then return nil end
	local ok, si = pcall(g, u, q)
	if not ok or Cl.Secreto(si) or si == nil then return nil end
	return si and true or false
end
function Cg.QuienLleva(q)
	q = tonumber(q)
	if not q then return nil end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if Cl.Secreto(n) or type(n) ~= "number" or n == 0 then return nil end
	local dudas = false
	for i = 1, n do
		local v = llevaUnidad("party" .. i, q)
		if v == true then return true end
		if v == nil then dudas = true end
	end
	if dudas then return nil end
	return false
end
-- Quién la llevaba cuando quedó lista (para «¡Misión completada!», que llega cuando ya la entregaron).
local llevaban = {}

---------------------------------------------------------------------------
-- La salida
---------------------------------------------------------------------------
local function avisarUnaVez()
	local db = B.BaseAjustes()
	if db.partyChatTold then return end
	db.partyChatTold = true
	B.Escribir(T("Alfa le contó a tu grupo en el chat cómo van tus misiones (Ajustes > Misiones > Grupo, para cambiarlo)."))
end

-- 1.7.7 (mejoras 6 y 10): tu chat por la salida única de Alfa (N.LineaChat, «misiones»: la pestaña que
-- elegiste o General). Lo que sale se anota (N.Visto) para que otra voz no lo repita, y por misión
-- (Cg.DichaEnChat): el aviso de «¡Lista para entregar!» sabe que ya lo leíste aquí.
local dichaEnChat = {} -- qid -> momento
local function aTuChat(texto, q)
	local linea = Cg.Local(texto)
	B.LineaChat(linea, "misiones")
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.Visto) == "function" then pcall(Nu.Visto, linea, "chat") end
	q = tonumber(q)
	if q then dichaEnChat[q] = ahora() end
end
-- (revisión 1.7.7) En el juego el aviso del registro (ListaAviso, 0,8 s) llega antes que la línea (JUNTAR, 3 s):
-- una misión que ya espera en las listas también cuenta (la línea viene en camino).
local porDecir = {} -- qid -> momento en que entró a las listas
function Cg.DichaEnChat(q, ventana)
	q = tonumber(q) or -1
	local t = dichaEnChat[q] or (listas and porDecir[q])
	return t ~= nil and ahora() - t < (tonumber(ventana) or 600)
end

-- 1.7.7 (8): ¿esta línea le sirve al grupo? false solo si el juego dice que nadie más lleva su misión.
local function alGrupoSirve(e)
	if not e.q then return true end
	local lleva = e.lleva
	if lleva == nil then lleva = Cg.QuienLleva(e.q) end
	if lleva == false then return false end
	if lleva == nil then Cg.Cuentas.noSe = Cg.Cuentas.noSe + 1 else Cg.Cuentas.grupo = Cg.Cuentas.grupo + 1 end
	return true
end

local function sacar()
	enviando = false
	local t = ahora()
	while cola[1] and t - cola[1].cuando > VIEJA do remove(cola, 1) end
	if not cola[1] then return end
	-- Solo, o sin party.chat: todo a tu chat, sin esperas.
	if enMarcha and not (enGrupo() and B.Ajuste("party.chat")) then
		while cola[1] do
			local e = remove(cola, 1)
			aTuChat(e.texto, e.q)
		end
		return
	end
	local mandar = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not (enMarcha and mandar) or callarAlGrupo() then
		cola = {}
		return
	end
	-- 1.7.7 (8): lo de misiones que nadie más del grupo lleva, solo a tu chat (nada nuevo sale al grupo:
	-- solo sale menos).
	while cola[1] and cola[1].alGrupo == nil do
		if alGrupoSirve(cola[1]) then
			cola[1].alGrupo = true
		else
			local e = remove(cola, 1)
			Cg.Cuentas.solo = Cg.Cuentas.solo + 1
			aTuChat(e.texto, e.q)
		end
	end
	if not cola[1] then return end
	local espera
	if chatBloqueado() then
		espera = REINTENTO
	elseif ultimoEnvio and t - ultimoEnvio < GAP then
		espera = GAP - (t - ultimoEnvio)
	else
		mandar(remove(cola, 1).texto, canal())
		ultimoEnvio = t
		avisarUnaVez()
		if not cola[1] then return end
		espera = GAP
	end
	enviando = true
	B.Despues(espera, sacar)
end

-- q: la misión de la línea (1.7.7: para no mandarle al grupo lo que solo es tuyo); lleva: lo que ya se sabe.
local function decir(texto, q, lleva)
	if not texto or #cola >= COLA_MAX then return end
	texto = MARCA .. texto
	if #texto > TOPE then return end
	cola[#cola + 1] = { texto = texto, cuando = ahora(), q = tonumber(q), lleva = lleva }
	if not enviando then sacar() end
end

-- ¿Alguien nuevo que ya la vio una vez? (AlfaCharDB.listaDicha; al grupo, con party.chat, se dice siempre: lo leen otros)
function Cg.ListaDeMas(anotar)
	local nivel = UnitLevel and UnitLevel("player")
	if Cl.Secreto(nivel) or type(nivel) ~= "number" or nivel >= NOVATO then return false end
	if type(AlfaCharDB) ~= "table" then AlfaCharDB = {} end
	if AlfaCharDB.listaDicha then return true end
	if anotar then AlfaCharDB.listaDicha = true end
	return false
end

-- Las que quedaron listas juntas: en tu chat, una línea; al grupo, una cada una
-- (cada una lleva su enlace).
function Cg.SoltarListas()
	local l = listas
	listas = nil
	porDecir = {}
	if not l or #l == 0 then return end
	local alGrupo = enGrupo() and B.Ajuste("party.chat")
	if not alGrupo and Cg.ListaDeMas(true) then return end
	if #l == 1 or alGrupo then
		local frase = T("%s está lista para entregar")
		-- 2.0.0: la primera de todas dice qué hacer (Alfa_Nucleo/Lecciones.lua); solo a ti
		local Nu = rawget(_G, "AlfaNucleo")
		if not alGrupo and type(Nu) == "table" and Nu.Leccion then
			local larga = T("%s está lista: vuelve con quien la recibe, el del signo ? amarillo sobre la cabeza")
			if #MARCA + #larga + #l[1].e <= TOPE and Nu.Leccion("entregar") then frase = larga end
		end
		for _, x in ipairs(l) do decir(frase:format(x.e), x.q, x.lleva) end
		return
	end
	local Nu = rawget(_G, "AlfaNucleo")
	local cabeza
	if type(Nu) == "table" and type(Nu.Plural) == "function" then
		cabeza = Nu.Plural(#l, T("%d misión lista para entregar"), T("%d misiones listas para entregar"))
		-- (2.0.0: si las primeras quedan listas juntas, también se dice qué hacer)
		if enMarcha and Nu.Leccion and Nu.Leccion("entregar") then
			cabeza = T("%d misiones listas: vuelve con quien recibe cada una, el del signo ? amarillo sobre la cabeza"):format(#l)
		end
	else
		cabeza = T("%d misiones listas para entregar"):format(#l)
	end
	if enMarcha then
		local enlaces = {}
		for i, x in ipairs(l) do enlaces[i] = x.e end
		aTuChat(MARCA .. cabeza .. ": " .. concat(enlaces, ", "))
		for _, x in ipairs(l) do if x.q then dichaEnChat[x.q] = ahora() end end
	end
end

-- e: el enlace; q (1.7.7): su misión (quién del grupo la lleva se pregunta al quedar lista).
function Cg.Lista(e, q)
	if not listas then
		listas = {}
		B.Despues(JUNTAR, Cg.SoltarListas)
	end
	q = tonumber(q)
	local lleva
	if q and enGrupo() then
		lleva = Cg.QuienLleva(q)
		llevaban[q] = lleva
	end
	listas[#listas + 1] = { e = e, q = q, lleva = lleva }
	if q then porDecir[q] = ahora() end
end

---------------------------------------------------------------------------
-- El registro de misiones
---------------------------------------------------------------------------
local function textoObjetivo(o)
	if Cl.Secreto(o.text) then return nil end
	local nombre = sinCorchetes(Cl.EtiquetaObjetivo(o.text) or "")
	local cuenta = o.numFulfilled .. "/" .. o.numRequired
	if nombre == "" then return cuenta end
	return nombre .. " " .. cuenta
end

local function soltarObjetivos(q, grupo)
	if juntando[q] ~= grupo then return end
	juntando[q] = nil
	if not oyeRegistro or #grupo == 0 then return end
	local e = enlace(q)
	if e then decir(Cg.LineaObjetivos(e, grupo), q) end
end

-- La primera vez que se ve una misión solo se aprende. `finished` es lo que
-- dice el juego: Forever puede mostrar 1/1 en uno que aún no se cumple.
local function revisar(q, objetivos, callado)
	local lista = Cl.ListaParaEntregar(q)
	local v = visto[q]
	if not v then
		v = { hechos = {}, lista = lista }
		for i, o in ipairs(objetivos) do if o.finished then v.hechos[i] = true end end
		visto[q] = v
		return
	end
	local nuevos = {}
	for i, o in ipairs(objetivos) do
		if o.finished and not v.hechos[i] then
			v.hechos[i] = true
			nuevos[#nuevos + 1] = o
		end
	end
	local recienLista = lista and not v.lista
	if recienLista then v.lista = true end
	if callado or (not recienLista and #nuevos == 0) then return end
	if recienLista then
		juntando[q] = nil -- «lista para entregar» lo dice todo
		local e = enlace(q)
		if e then Cg.Lista(e, q) end
		return
	end
	local grupo = juntando[q]
	if not grupo then
		grupo = {}
		juntando[q] = grupo
		B.Despues(JUNTAR, function() soltarObjetivos(q, grupo) end)
	end
	for _, o in ipairs(nuevos) do
		local t = textoObjetivo(o)
		if t then grupo[#grupo + 1] = t end
	end
end

local function leer()
	leyendo = false
	if not oyeRegistro then return end
	local callado = ahora() < calmaHasta
	local enRegistro = {}
	for _, q in ipairs(Cl.MisionesDelDiario() or {}) do
		if not enRegistro[q] then
			enRegistro[q] = true
			local objetivos = Cl.ObjetivosMision(q)
			if objetivos then revisar(q, objetivos, callado) end
		end
	end
	-- Ya no está (entregada, abandonada): si la vuelves a tomar, empieza de nuevo.
	for q in pairs(visto) do
		if not enRegistro[q] and not Cl.EnMision(q) then visto[q], juntando[q] = nil, nil end
	end
end

local function alRegistro()
	if leyendo then return end
	leyendo = true
	B.Despues(ESPERA_LEER, leer)
end

-- 1.7.9 (33): lo que el Diario ya leyó. Solo se piden los objetivos de lo que cambió.
local estados = {} -- qid -> su parte de la firma del Diario, la última vez que se miró
local function diario()
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.AlDiario) == "function" and type(Nu.DiarioMisiones) == "function"
		and type(Nu.DiarioEstado) == "function" and type(Nu.QuitarDiario) == "function" then return Nu end
	return nil
end
local porDiario = false
function Cg.PorDiario() return porDiario end

local function alDiario()
	if not oyeRegistro then return end
	local Nu = diario()
	local lista = Nu and Nu.DiarioMisiones()
	if type(lista) ~= "table" then return alRegistro() end
	local callado = ahora() < calmaHasta
	local enRegistro = {}
	for _, q in ipairs(lista) do
		if not enRegistro[q] then
			enRegistro[q] = true
			local e = Nu.DiarioEstado(q)
			if e == nil or e ~= estados[q] or not visto[q] then
				estados[q] = e
				local objetivos = Cl.ObjetivosMision(q)
				if objetivos then revisar(q, objetivos, callado) end
			end
		end
	end
	for q in pairs(estados) do if not enRegistro[q] then estados[q] = nil end end
	for q in pairs(visto) do
		if not enRegistro[q] and not Cl.EnMision(q) then visto[q], juntando[q] = nil, nil end
	end
end

local function calmar()
	calmaHasta = ahora() + CALMA
	alRegistro()
end

local function alEntregar(_, q)
	q = tonumber(q)
	if not (oyeRegistro and q) or Cl.Secreto(q) then return end
	local t = ahora()
	if dichaEntrega[q] and t - dichaEntrega[q] < 30 then return end
	dichaEntrega[q] = t
	local e = enlace(q)
	local lleva = llevaban[q]
	llevaban[q] = nil
	if e then decir(T("¡Misión completada: %s!"):format(e), q, lleva) end
end

---------------------------------------------------------------------------
-- El objeto que recoges e inicia una misión (lo dice el juego: la misión del
-- objeto en tus bolsas, que todavía no tienes).
---------------------------------------------------------------------------
local patrones
local function patronesBotin()
	if patrones then return patrones end
	patrones = {}
	-- «Recibes botín: %sx%d.» antes que «Recibes botín: %s.» (la segunda encaja en la primera).
	for _, f in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF }) do
		if type(f) == "string" then
			local p = f:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
			p = p:gsub("%%%%s", "(.+)", 1):gsub("%%%%d", "%%d+")
			patrones[#patrones + 1] = "^" .. p .. "$"
		end
	end
	return patrones
end

local function misionDelObjeto(id)
	local C = C_Container
	if not (C and C.GetContainerNumSlots and C.GetContainerItemID and C.GetContainerItemQuestInfo) then return nil end
	for bolsa = 0, (NUM_BAG_SLOTS or 4) do
		for r = 1, C.GetContainerNumSlots(bolsa) or 0 do
			if C.GetContainerItemID(bolsa, r) == id then
				local info = C.GetContainerItemQuestInfo(bolsa, r)
				local q = type(info) == "table" and tonumber(info.questID) or nil
				if q and q > 0 and not info.isActive and not dichoBotin[q] and not Cl.MisionHecha(q) and not Cl.EnMision(q) then
					return q
				end
			end
		end
	end
	return nil
end

local function alBotin(_, msg)
	if not oyeBotin or not legible(msg) then return end
	local objeto
	for _, p in ipairs(patronesBotin()) do
		objeto = msg:match(p)
		if objeto then break end
	end
	local id = objeto and tonumber(objeto:match("|Hitem:(%d+)"))
	if not id then return end
	-- El objeto llega a la bolsa justo después del mensaje.
	B.Despues(ESPERA_LEER, function()
		if not oyeBotin then return end
		local q = misionDelObjeto(id)
		if not q then return end
		dichoBotin[q] = true
		Cl.PedirMision(q) -- su enlace pide que el juego la conozca
		B.Despues(ESPERA_LEER, function()
			if not oyeBotin then return end
			local e = enlace(q)
			if e then decir(T("consiguió %s, que inicia %s"):format(objeto, e), q) end
		end)
	end)
end

---------------------------------------------------------------------------
-- Prender y apagar lo que se escucha
---------------------------------------------------------------------------
local function poner(ev, fn, si)
	if si then B.Evento(ev, fn) else B.QuitarEvento(ev, fn) end
end

local function aplicar()
	-- Las líneas de tus misiones salen siempre (a tu chat si no van al grupo).
	local botin = B.Ajuste("party.chatLoot") and true or false
	B.Evento("GROUP_ROSTER_UPDATE", aplicar)
	B.Evento("GROUP_LEFT", aplicar)
	enMarcha = not (IsInRaid and IsInRaid())
	if not enMarcha then cola = {} end
	olvidarIdos()
	if enMarcha ~= oyeRegistro then
		oyeRegistro = enMarcha
		-- 1.7.9 (33): con el Diario, él avisa (una lectura por ráfaga); sin él, el evento del juego.
		local Nu = diario()
		porDiario = enMarcha and Nu ~= nil
		if Nu then
			if enMarcha then Nu.AlDiario("motor.chatMisiones", alDiario) else Nu.QuitarDiario("motor.chatMisiones") end
			estados = {}
		end
		poner("QUEST_LOG_UPDATE", alRegistro, enMarcha and not Nu)
		poner("PLAYER_ENTERING_WORLD", calmar, enMarcha)
		poner("QUEST_TURNED_IN", alEntregar, enMarcha)
		if enMarcha then calmar() else visto, juntando = {}, {} end
	end
	local quiereBotin = enMarcha and botin
	if quiereBotin ~= oyeBotin then
		oyeBotin = quiereBotin
		poner("CHAT_MSG_LOOT", alBotin, quiereBotin)
	end
end

---------------------------------------------------------------------------
-- El filtro del chat del grupo
---------------------------------------------------------------------------
function Cg.Marca(msg)
	if not legible(msg) then return nil end
	for _, f in ipairs(FICHAS) do
		if msg:sub(1, #f) == f and msg:find("^ Alfa ?: ", #f + 1) then return #f end
	end
	return nil
end

function Cg.Local(texto)
	local n = Cg.Marca(texto)
	if n then return Cg.ICONO .. texto:sub(n + 1) end
	return Cg.ICONO .. " " .. texto
end

-- true tira la línea; false y los argumentos la muestran con ellos.
local function filtro(_, _, msg, autor, ...)
	local n = Cg.Marca(msg)
	if not n then return false end
	if Cl.SoyYo(autor) then
		if not B.Ajuste("party.chatEcho") then return true end
	elseif B.Ajuste("party.chatHideOthers") then
		return true
	end
	return false, Cg.ICONO .. msg:sub(n + 1), autor, ...
end

local CANALES = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" }
local conFiltro = false
local function ponerFiltro()
	local agregar = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if conFiltro or not agregar then return end
	conFiltro = true
	for _, ev in ipairs(CANALES) do agregar(ev, filtro) end
end

B.Evento("CHAT_MSG_ADDON", alMensajeOculto)
B.AlConectar(function()
	ponerFiltro()
	aplicar()
end)
B.Escuchar("SETTING_CHANGED", function(ruta)
	if type(ruta) ~= "string" or not B.Conectado() then return end
	if ruta == "" or ruta == "party" or ruta:find("^party%.chat") then aplicar() end
end)
