-- Alfa - La Jauría: tu grupo con Alfa (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que tu grupo sabe de tus misiones y tú de las suyas, sin el motor: quién
-- del grupo usa Alfa, cómo va cada uno en cada misión («Ana 5/8»), su nivel,
-- su experiencia y el paso de la guía de Alfa en que va. Solo números (ids de
-- misión y cuentas), nunca textos: así coinciden aunque cada quien juegue en
-- otro idioma. Lo usan el panel del grupo (GrupoPanel.lua), las líneas del
-- botín (GrupoBotin.lua), la ruta del grupo de Rutas (RutaGrupo.lua) y el
-- chat de misiones (motor/Alfa/Quests/PartyChat.lua, que oye el mismo prefijo).
--
-- Reglas (REGLAS-BLIZZARD, regla 3): mensajes ocultos de addon, solo por
-- PARTY (nunca banda, nunca el chat) y solo a quien ya dijo que usa Alfa.
-- Al entrar a un grupo, al entrar al juego en uno o cuando llega alguien que
-- todavía no habló, un saludo; quien contesta recibe tu foto completa; a
-- quien nunca contesta no le llega nada más. Luego, solo los cambios (2 s
-- después del último cambio del registro); nunca con un reloj.
--
-- El mismo idioma que hablaba el Alfa de la 1.4 (se entienden los dos):
--   "1H|<versión>"  hola (¿quién usa Alfa?)      "1Y|<versión>"  sí, sin compartir
--   "1|33:5/8,0/1;60:-"   cambios ("33:-" se fue del registro; "33:" sin objetivos)
--   "1S|..." foto (reemplaza lo sabido)  "1R|..." foto que pide la suya  "1Q|" solo pide
--   "2U|<nivel>|<% xp>|<clase>|<raza>|<versión>"   quién eres
-- y uno nuevo, que los Alfa viejos tiran por no conocerlo:
--   "3E|<i>|<guía>"   el paso de la guía de Alfa en que vas (0: ninguno)
-- Los de la guía del motor («1P», «2P», «2D», «2B», sincronizar «2G»/«2A») se
-- quedaron con el motor: la guía de Alfa no los usa. Llegan y se ignoran.
--
-- Ajustes de siempre: party.share (mandar), party.show (recibir y mostrar),
-- party.lootNeeds, party.panel, party.panelPos y los del chat (PartyChat).
-- AlfaDB.partySyncTold: el aviso de una vez por cuenta.
--
-- Mientras el motor traiga su Party (AlfaBase.MotorTiene("Party")), él
-- manda y esto calla: AlfaGrupo pasa lo que él sabe. Sin él, todo es de aquí.
--
--   AlfaGrupo.Activo() -> bool                        en grupo (no banda) y compartir o ver prendido
--   AlfaGrupo.Miembros() -> { { name, key, quests = { [q] = { { cur, max } } }, unit, paso } }
--   AlfaGrupo.Progreso(q) -> { { nombre, cuentas = { { cur, max } } } }
--   AlfaGrupo.Lista() -> { { nombre, unidad, clase, nivel, xp, paso, otraGuia, desconectado, caido, lejos } }
--   AlfaGrupo.TodosConAlfa() -> bool                  todo el grupo conectado habló Alfa
--   AlfaGrupo.Hablo(nombre) -> bool
--   AlfaGrupo.Necesitan(itemID) -> { { nombre, unidad, falta } }   (GrupoBotin.lua)
--   AlfaGrupo.TextoNecesita(e) -> «Para Ana: le faltan 2»
--   AlfaGrupo.Diagnostico() -> { línea, ... }         (/alfa party debug)
--   G.Codificar/Decodificar/... para el banco.
-- Avisa PARTY_LIVE(on), PARTY_PROGRESS y PARTY_PANEL (los mismos nombres del motor).

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local type, pairs, ipairs, next, tonumber, tostring, pcall = type, pairs, ipairs, next, tonumber, tostring, pcall
local concat, sort, floor, min = table.concat, table.sort, math.floor, math.min

local G = {}
M.GrupoAlfa = G

G.PREFIJO = "Alfa"
local TOPE_BYTES = 255
local TOPE_MISIONES, TOPE_OBJETIVOS, TOPE_CUENTA = 40, 10, 999
local ESPERA = 2              -- segundos tras el último cambio del registro
local LLEGADA, AZAR = 3, 3    -- la foto 3 a 6 s después de que alguien llega
local REINTENTO, INTENTOS = 10, 5

---------------------------------------------------------------------------
-- ¿Manda el motor?
---------------------------------------------------------------------------
local function motorParty()
	local B = rawget(_G, "AlfaBase")
	local f = B and B.MotorTiene
	if not (f and f("Party")) then return nil end
	local A = rawget(_G, "Alfa")
	local P = type(A) == "table" and rawget(A, "Party") or nil
	return type(P) == "table" and P or nil
end
G.Motor = motorParty
local function propio() return motorParty() == nil end

local Cl -- N.Cliente, al usarlo
local function cliente() Cl = Cl or N.Cliente return Cl end
local function secreto(v) return N.Secreto and N.Secreto(v) or false end
local function ajuste(k) return N.Ajuste("party." .. k) and true or false end
local function ahora() return GetTime and GetTime() or 0 end

local function enGrupo()
	if IsInRaid and IsInRaid() then return false end
	return IsInGroup and IsInGroup() and true or false
end

---------------------------------------------------------------------------
-- Los ajustes de fábrica (los mismos del motor; solo si nadie los registró)
---------------------------------------------------------------------------
if N.AjusteDeFabrica and N.AjusteDeFabrica("party.share") == nil then
	N.Fabrica("party", { share = true, show = true, lootNeeds = true, panel = true, panelPos = false,
		chat = false, chatLoot = true, chatEcho = true, chatHideOthers = false, chatOnlyNeeded = false })
end

---------------------------------------------------------------------------
-- El idioma de los mensajes
---------------------------------------------------------------------------
local function limpio(v) return (tostring(v or ""):gsub("|", "")) end

local function pieza(e)
	if e.cuentas == false then return e.q .. ":-" end
	local t = {}
	for i, c in ipairs(e.cuentas) do t[i] = c[1] .. "/" .. c[2] end
	return e.q .. ":" .. concat(t, ",")
end

-- lista = { { q, cuentas = { {cur,max} } | false } } -> mensajes, y hasta qué
-- entrada llega cada uno. Solo el primero lleva la marca de foto.
function G.Codificar(lista, foto, pide)
	local out, hasta, partes, largo = {}, {}, {}, 0
	local function cabeza()
		if #out > 0 or not (foto or pide) then return "1|" end
		return pide and "1R|" or "1S|"
	end
	for i, e in ipairs(lista) do
		local p = pieza(e)
		local mas = (#partes > 0 and 1 or 0) + #p
		if #partes > 0 and (#partes >= TOPE_MISIONES or #cabeza() + largo + mas > TOPE_BYTES) then
			out[#out + 1] = cabeza() .. concat(partes, ";")
			hasta[#out] = i - 1
			partes, largo, mas = {}, 0, #p
		end
		partes[#partes + 1] = p
		largo = largo + mas
	end
	if #partes > 0 or #out == 0 then
		out[#out + 1] = cabeza() .. concat(partes, ";")
		hasta[#out] = #lista
	end
	return out, hasta
end

local function cuenta(s)
	local n = tonumber(s)
	return n and n <= TOPE_CUENTA and n or nil
end

-- -> foto, lista, pide; nil si no es de este tipo o viene mal.
function G.Decodificar(texto)
	if type(texto) ~= "string" then return nil end
	local marca, cuerpo = texto:match("^1([SRQ]?)|(.*)$")
	if not marca or (marca == "Q" and cuerpo ~= "") then return nil end
	local lista = {}
	if cuerpo ~= "" then
		for p in (cuerpo .. ";"):gmatch("([^;]*);") do
			local q, resto = p:match("^(%d+):(.*)$")
			q = tonumber(q)
			if not q or q <= 0 or #lista >= TOPE_MISIONES then return nil end
			local cs = false
			if resto ~= "-" then
				cs = {}
				if resto ~= "" then
					for c in (resto .. ","):gmatch("([^,]*),") do
						local a, b = c:match("^(%d+)/(%d+)$")
						a, b = cuenta(a), cuenta(b)
						if not (a and b) or #cs >= TOPE_OBJETIVOS then return nil end
						cs[#cs + 1] = { a, b }
					end
				end
			end
			lista[#lista + 1] = { q = q, cuentas = cs }
		end
	end
	return marca == "S" or marca == "R", lista, marca == "R" or marca == "Q"
end

G.PEDIR = "1Q|"
function G.Hola(respuesta) return (respuesta and "1Y|" or "1H|") .. limpio(N.version):sub(1, 32) end
function G.LeerHola(texto)
	if type(texto) ~= "string" then return nil end
	return texto:match("^1([HY])|([^|]*)$")
end

-- u = { nivel, xp, clase, raza, version } -> "2U|..."
function G.Quien(u)
	local nivel = type(u) == "table" and tonumber(u.nivel)
	if not nivel or nivel < 1 then return nil end
	local function n(v, tope)
		v = tonumber(v)
		return v and v >= 0 and v <= tope and tostring(floor(v)) or ""
	end
	local xp = n(u.xp, 100)
	local t = "2U|" .. n(nivel, TOPE_CUENTA) .. "|" .. (xp ~= "" and xp or "0") .. "|" .. n(u.clase, TOPE_CUENTA) .. "|" .. n(u.raza, TOPE_CUENTA)
	local v = limpio(u.version):sub(1, 32)
	return v ~= "" and (t .. "|" .. v) or t
end
function G.LeerQuien(texto)
	if type(texto) ~= "string" then return nil end
	local nivel, xp, clase, raza, resto = texto:match("^2U|(%d+)|(%d+)|(%d*)|(%d*)(.*)$")
	if not nivel or (resto ~= "" and resto:sub(1, 1) ~= "|") then return nil end
	nivel, xp = cuenta(nivel), tonumber(xp)
	if not nivel or nivel < 1 or xp > 100 then return nil end
	local v = resto:match("^|([^|]*)")
	return { nivel = nivel, xp = xp, clase = cuenta(clase), raza = cuenta(raza), version = (v ~= "" and v) or nil }
end

-- El paso de la guía de Alfa: "3E|<i>|<guía>" (i = 0: ninguno).
function G.Paso(i, guia)
	guia = limpio(guia)
	if guia == "" then return nil end
	local t = "3E|" .. (tonumber(i) and floor(tonumber(i)) or 0) .. "|" .. guia
	return #t <= TOPE_BYTES and t or nil
end
function G.LeerPaso(texto)
	if type(texto) ~= "string" then return nil end
	local i, guia = texto:match("^3E|(%d+)|([^|]+)")
	if not i then return nil end
	i = tonumber(i)
	return { i = i > 0 and i or nil, guia = guia }
end

-- ¿a es una versión más nueva que b? («1.5.0» > «1.4.9»); false si alguna no es de números.
function G.MasNueva(a, b)
	if type(a) ~= "string" or type(b) ~= "string" or not a:match("^%d+[%.%d]*$") or not b:match("^%d+[%.%d]*$") then return false end
	local x, y = {}, {}
	for n in a:gmatch("%d+") do x[#x + 1] = tonumber(n) end
	for n in b:gmatch("%d+") do y[#y + 1] = tonumber(n) end
	for i = 1, math.max(#x, #y) do
		if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
	end
	return false
end

---------------------------------------------------------------------------
-- Tu registro
---------------------------------------------------------------------------
function G.LeerRegistro()
	local out = {}
	local Q = C_QuestLog
	if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then return out end
	local n, puestas = Q.GetNumQuestLogEntries() or 0, 0
	for i = 1, n do
		local info = Q.GetInfo(i)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and not secreto(q) and q > 0 and not out[q] and puestas < TOPE_MISIONES then
			puestas = puestas + 1
			local objs = cliente() and Cl.ObjetivosMision and Cl.ObjetivosMision(q) or {}
			local t = {}
			for j = 1, min(#objs, TOPE_OBJETIVOS) do
				local o = objs[j]
				t[j] = min(tonumber(o.numFulfilled) or 0, TOPE_CUENTA) .. "/" .. min(tonumber(o.numRequired) or 0, TOPE_CUENTA)
			end
			out[q] = concat(t, ",")
		end
	end
	return out
end

local function cuentasDe(s)
	if s == nil then return false end
	local t = {}
	for a, b in s:gmatch("(%d+)/(%d+)") do t[#t + 1] = { tonumber(a), tonumber(b) } end
	return t
end

local function yo()
	local nivel = UnitLevel and N.LeerNumero and N.LeerNumero(UnitLevel("player")) or (UnitLevel and UnitLevel("player"))
	local xp, tope = UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player")
	if secreto(xp) or secreto(tope) then xp, tope = nil, nil end
	local clase, raza
	if UnitClass then clase = select(3, UnitClass("player")) end
	if UnitRace then raza = select(3, UnitRace("player")) end
	return { nivel = nivel, xp = (xp and tope and tope > 0) and floor(xp * 100 / tope) or 0, clase = clase, raza = raza, version = N.version }
end

local function miPaso()
	local Gu = N.Guia
	local g = Gu and Gu.Actual and Gu.Actual()
	if not g then return nil end
	local i = Gu.Indice and Gu.Indice() or nil
	return G.Paso(i or 0, g.id)
end

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
local lista = {}        -- nombre del grupo (como lo da N.Cliente) -> corto: conectados, sin ti
local unidades = {}     -- nombre -> "party2"
local hablo = {}        -- nombre -> true: dijo que usa Alfa
local miembros = {}     -- nombre -> { name, key, quests, n, unit, paso }
local mandado = {}      -- q -> la cuenta que el grupo tiene tuya
local compartido = false
local pendiente = { cambios = false, foto = false, pide = false, hola = false, quien = false, paso = false }
local debe = nil        -- una foto que el juego no dejó salir: { pide }
local holaDebe, holaVeces = false, 0
local ultimaFoto, quienMandado, pasoMandado
local vivo = false
local diag = { mandados = 0, oidos = 0, delGrupo = 0 }
G.diag = diag

local function mandar(msgs)
	local f = C_ChatInfo and C_ChatInfo.SendAddonMessage
	if not f then return 0 end
	local E = Enum and Enum.SendAddonMessageResult
	local bien = E and E.Success or 0
	for i, m in ipairs(msgs) do
		local ok, r = pcall(f, G.PREFIJO, m, "PARTY")
		diag.mandados, diag.ultimo, diag.resultado = diag.mandados + 1, m:sub(1, 3), r
		if not ok or r == false or (type(r) == "number" and r ~= bien) then return i - 1 end
	end
	return #msgs
end
G.Mandar = mandar

local function compartiendo() return ajuste("share") and enGrupo() and next(hablo) ~= nil end

local avisarCambio, avisarPanel
do
	local cambio, panel = false, false
	avisarCambio = function()
		if cambio then return end
		cambio = true
		N.Despues(0.5, function()
			cambio, panel = false, false
			N.Emitir("PARTY_PROGRESS")
		end)
	end
	avisarPanel = function()
		if cambio or panel then return end
		panel = true
		N.Despues(0.5, function()
			if not panel then return end
			panel = false
			N.Emitir("PARTY_PANEL")
		end)
	end
end

local function mandarMisiones(ids, ya, foto, pide)
	local l = {}
	for i, q in ipairs(ids) do l[i] = { q = q, cuentas = cuentasDe(ya[q]) } end
	local msgs, hasta = G.Codificar(l, foto, pide)
	local n = mandar(msgs)
	if n == 0 then return false end
	if foto then mandado = {} end
	for i = 1, hasta[n] do mandado[ids[i]] = ya[ids[i]] end
	if hasta[n] > 0 then compartido = true elseif foto then compartido = false end
	return true
end

local function mandarQuien(siempre)
	pendiente.quien = false
	if not compartiendo() then return end
	local t = G.Quien(yo())
	if not t or (t == quienMandado and not siempre) then return end
	if mandar({ t }) == 1 then quienMandado = t end
end

local function mandarPaso(siempre)
	pendiente.paso = false
	if not compartiendo() then return end
	local t = miPaso() or "3E|0|-"
	if t == pasoMandado and not siempre then return end
	if mandar({ t }) == 1 then pasoMandado = t end
end

local function foto(pide)
	pendiente.foto, pendiente.pide = false, false
	if not enGrupo() or next(hablo) == nil then return end
	if not ajuste("share") then
		if pide and ajuste("show") then mandar({ G.PEDIR }) end
		return
	end
	local ya, ids = G.LeerRegistro(), {}
	for q in pairs(ya) do ids[#ids + 1] = q end
	sort(ids)
	if mandarMisiones(ids, ya, true, pide) then
		debe, ultimaFoto = nil, ahora()
		mandarQuien(true)
		mandarPaso(true)
	else
		debe = { pide = (debe and debe.pide) or pide }
	end
end

local function pedirFoto(pide)
	if pide then pendiente.pide = true end
	if pendiente.foto then return end
	pendiente.foto = true
	N.Despues(LLEGADA + math.random() * AZAR, function() foto(pendiente.pide) end)
end

local pedirHola
local function hola()
	pendiente.hola = false
	if not enGrupo() or not (ajuste("share") or ajuste("show")) then return end
	holaDebe = mandar({ G.Hola(false) }) == 0
	if not holaDebe then
		holaVeces = 0
	elseif holaVeces < INTENTOS then
		holaVeces = holaVeces + 1
		N.Despues(REINTENTO, function() if holaDebe then pedirHola() end end)
	end
end
pedirHola = function()
	if pendiente.hola then return end
	pendiente.hola = true
	N.Despues(LLEGADA + math.random() * AZAR, hola)
end

local function soltarCambios()
	pendiente.cambios = false
	if not compartiendo() or pendiente.foto then return end
	if debe then return foto(debe.pide) end
	local ya, ids = G.LeerRegistro(), {}
	for q, s in pairs(ya) do if mandado[q] ~= s then ids[#ids + 1] = q end end
	for q in pairs(mandado) do if ya[q] == nil then ids[#ids + 1] = q end end
	if #ids == 0 then return end
	sort(ids)
	mandarMisiones(ids, ya, false)
end

local function alRegistro()
	if pendiente.cambios or not compartiendo() then return end
	pendiente.cambios = true
	N.Despues(ESPERA, soltarCambios)
end
local function alQuien()
	if pendiente.quien or not compartiendo() then return end
	pendiente.quien = true
	N.Despues(ESPERA, function() mandarQuien(false) end)
end
local function alPaso()
	if pendiente.paso or not compartiendo() then return end
	pendiente.paso = true
	N.Despues(ESPERA, function() mandarPaso(false) end)
end

---------------------------------------------------------------------------
-- La lista del grupo
---------------------------------------------------------------------------
local function nombreDe(u)
	if not cliente() or not Cl.NombreCompleto then return nil end
	local ok, completo, corto = pcall(Cl.NombreCompleto, u)
	if not ok then return nil end
	return completo, corto
end

local function conectado(u)
	if not UnitIsConnected then return true end
	local c = UnitIsConnected(u)
	if secreto(c) then return true end
	return c ~= false
end

local llegada = {} -- 1.8.8 (grupo, M12): cuándo vimos llegar a cada quien (para no decir «sin Alfa» antes de que pueda contestar)
local function olvidarTodo()
	local habia = next(miembros) ~= nil or next(lista) ~= nil
	llegada = {}
	lista, unidades, hablo, miembros, mandado = {}, {}, {}, {}, {}
	compartido, debe, holaDebe, holaVeces, quienMandado, pasoMandado = false, nil, false, 0, nil, nil
	if habia then avisarCambio() end
end

local aplicarVivo
local function leerLista()
	if not enGrupo() then
		olvidarTodo()
		if aplicarVivo then aplicarVivo() end
		return
	end
	if aplicarVivo then aplicarVivo() end
	local nueva, uni, gano, perdio, nuevo = {}, {}, false, false, false
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if secreto(n) then return end
	for i = 1, n do
		local u = "party" .. i
		local clave, corto = nombreDe(u)
		if clave == false then return end -- un nombre secreto: se queda como estaba
		if clave then
			uni[clave] = u
			if conectado(u) then
				nueva[clave] = corto or clave
				if not lista[clave] then
					llegada[clave] = ahora()
					gano = true
					if not hablo[clave] then nuevo = true end
				end
			end
		end
	end
	for clave in pairs(lista) do if not nueva[clave] then perdio = true end end
	lista, unidades = nueva, uni
	for clave in pairs(miembros) do if not nueva[clave] then miembros[clave] = nil end end
	for clave in pairs(hablo) do if not uni[clave] then hablo[clave] = nil end end
	if gano or perdio then avisarCambio() end
	if nuevo then pedirHola() end
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------
local function avisoUnaVez()
	local db = N.Base and N.Base.BaseAjustes and N.Base.BaseAjustes() or rawget(_G, "AlfaDB")
	if type(db) ~= "table" or db.partySyncTold or not (ajuste("share") and ajuste("show")) then return end
	db.partySyncTold = true
	N.Imprimir(L["Tu grupo y tú ven cómo van las misiones de cada quien. Lo apagas en Ajustes > Misiones > Grupo."])
end

local function miembroDe(clave, corto)
	local m = miembros[clave]
	if not m then
		m = { name = corto, key = clave, quests = {}, n = 0 }
		miembros[clave] = m
	end
	avisoUnaVez()
	return m
end

local dichos = {}
-- 1.9.0 (batería): lo dicho de cada compañero se guarda (N.Datos("manada").versionDicha): tras un /reload o al entrar otra
-- vez no se repite el mismo aviso («Ana usa Alfa 1.8.9») hasta que ella cambie de versión.
local function yaDicha(clave, v)
	local d = N.Datos and N.Datos("manada")
	return type(d) == "table" and type(d.versionDicha) == "table" and d.versionDicha[clave] == v
end
local function anotarDicha(clave, v)
	local d = N.Datos and N.Datos("manada")
	if type(d) ~= "table" then return end
	if type(d.versionDicha) ~= "table" then d.versionDicha = {} end
	local n = 0
	for _ in pairs(d.versionDicha) do n = n + 1 end
	if n > 200 then d.versionDicha = {} end
	d.versionDicha[clave] = v
end
local function decirVersion(clave, nombre, v)
	if not ajuste("show") or type(v) ~= "string" or not v:match("^%d+[%.%d]*$") or dichos[clave] == v or yaDicha(clave, v) then return end
	local mia = N.version
	if type(mia) ~= "string" or not mia:match("^%d+[%.%d]*$") then return end
	local nueva = G.MasNueva(v, mia)
	if not (nueva or G.MasNueva(mia, v)) then return end
	dichos[clave] = v
	anotarDicha(clave, v)
	if nueva then
		N.Imprimir(L["%s usa Alfa %s: sus guías pueden ser otras. Ya salió una versión más nueva."]:format(nombre, v))
	else
		N.Imprimir(L["%s usa Alfa %s: sus guías pueden ser otras."]:format(nombre, v))
	end
end

local function oyo(clave, pide)
	if hablo[clave] then return false end
	hablo[clave] = true
	avisarCambio()
	if not pide and ajuste("share") then pedirFoto(false) end
	return true
end

local function aplicar(m, l, esFoto)
	if esFoto then m.quests, m.n = {}, 0 end
	for _, e in ipairs(l) do
		local habia = m.quests[e.q] ~= nil
		if e.cuentas == false then
			if habia then m.quests[e.q], m.n = nil, m.n - 1 end
		elseif habia or m.n < TOPE_MISIONES then
			if not habia then m.n = m.n + 1 end
			m.quests[e.q] = e.cuentas
		end
	end
end

local function alMensaje(_, pre, texto, canal, remitente)
	if not propio() then return end
	if pre ~= G.PREFIJO or canal ~= "PARTY" or type(remitente) ~= "string" or type(texto) ~= "string" then return end
	if not cliente() then return end
	local clave = Cl.NombreRemitente and Cl.NombreRemitente(remitente)
	if not clave then return end
	diag.oidos, diag.de = diag.oidos + 1, remitente
	if Cl.SoyYo and Cl.SoyYo(remitente) then return end
	local corto = lista[clave]
	if not corto then
		leerLista()
		corto = lista[clave]
		for k, u in pairs(unidades) do
			if corto then break end
			if lista[k] and Cl.RemitenteEs and Cl.RemitenteEs(remitente, u) then clave, corto = k, lista[k] end
		end
		if not corto then return end
	end
	diag.delGrupo = diag.delGrupo + 1
	local marca, v = G.LeerHola(texto)
	if marca == "H" then
		oyo(clave, true)
		decirVersion(clave, corto, v)
		if ajuste("share") then pedirFoto(true) else mandar({ G.Hola(true) }) end
		return
	elseif marca == "Y" then
		oyo(clave, false)
		decirVersion(clave, corto, v)
		return
	end
	local u = G.LeerQuien(texto)
	if u then
		oyo(clave, false)
		decirVersion(clave, corto, u.version)
		if not ajuste("show") then return end
		local m = miembros[clave]
		local antes = m and m.unit
		miembroDe(clave, corto).unit = u
		if antes and antes.nivel == u.nivel and antes.clase == u.clase and antes.raza == u.raza then
			if antes.xp ~= u.xp then avisarPanel() end
		else
			avisarCambio()
		end
		return
	end
	local p = G.LeerPaso(texto)
	if p then
		oyo(clave, false)
		if not ajuste("show") then return end
		miembroDe(clave, corto).paso = p
		avisarPanel()
		return
	end
	-- Los de la guía del motor (1P, 2P, 2D, 2B, 2G, 2A): Alfa sí lo usa, pero de esos nada.
	if texto:match("^[12][PDBGA]|") then
		oyo(clave, false)
		return
	end
	local esFoto, l, pide = G.Decodificar(texto)
	if esFoto == nil then return end
	oyo(clave, pide)
	if pide and compartiendo() and not pendiente.foto and not (ultimaFoto and ahora() - ultimaFoto < LLEGADA) then pedirFoto(false) end
	if not ajuste("show") or (not esFoto and #l == 0) then return end
	aplicar(miembroDe(clave, corto), l, esFoto)
	avisarCambio()
end
G.AlMensaje = alMensaje

---------------------------------------------------------------------------
-- Encender y apagar (solo lo que hace falta: solo, nada más la lista)
---------------------------------------------------------------------------
local oidos = {}
local function oir(ev, si, fn)
	if (oidos[ev] == fn) == si then return end
	if si then N.Evento(ev, fn) oidos[ev] = fn
	else N.QuitarEvento(ev, fn) oidos[ev] = nil end
end

local function alConexion(_, u) if type(u) == "string" and u:match("^party%d$") then leerLista() end end
local function alRegistroDeOtro(_, u)
	if type(u) == "string" and u:match("^party%d$") then
		if holaDebe then pedirHola() end
		avisarCambio()
	end
end

aplicarVivo = function()
	local on = propio() and (ajuste("share") or ajuste("show")) and enGrupo() or false
	local share, show = ajuste("share"), ajuste("show")
	oir("UNIT_CONNECTION", on, alConexion)
	oir("QUEST_LOG_UPDATE", on and share, alRegistro)
	oir("UNIT_QUEST_LOG_CHANGED", on and show, alRegistroDeOtro)
	oir("PLAYER_XP_UPDATE", on and share, alQuien)
	oir("PLAYER_LEVEL_UP", on and share, alQuien)
	if on ~= vivo then
		vivo = on
		N.Emitir("PARTY_LIVE", on)
	end
end

local prefijo = false
local antesShare
function G.Aplicar()
	if not propio() then
		oir("GROUP_ROSTER_UPDATE", false, leerLista)
		oir("GROUP_LEFT", false, olvidarTodo)
		return aplicarVivo()
	end
	local share, show = ajuste("share"), ajuste("show")
	oir("GROUP_ROSTER_UPDATE", share or show, leerLista)
	oir("GROUP_LEFT", share or show, olvidarTodo)
	aplicarVivo()
	if antesShare and not share then
		if enGrupo() and compartido then mandar(G.Codificar({}, true)) end
		mandado, debe, compartido, quienMandado, pasoMandado = {}, nil, false, nil, nil
	end
	local volvio = antesShare == false and share
	antesShare = share
	if not (share or show) then return olvidarTodo() end
	if not show and next(miembros) then
		miembros = {}
		avisarCambio()
	end
	-- El prefijo «Alfa» lo oyen también el chat de misiones y la ruta del grupo.
	if not prefijo and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		prefijo = true
		local ok, r = pcall(C_ChatInfo.RegisterAddonMessagePrefix, G.PREFIJO)
		diag.prefijo = ok and r or false
	end
	if volvio and enGrupo() then
		mandado = {}
		pedirFoto(true)
	end
	leerLista()
end

N.PorPrefijo(G.PREFIJO, alMensaje)
N.AlConectar(function() G.Aplicar() end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if type(ruta) == "string" and (ruta == "" or ruta == "party" or ruta:sub(1, 6) == "party.") and N.Conectado() then G.Aplicar() end
end)
for _, msj in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE" }) do N.Escuchar(msj, function() if propio() then alPaso() end end) end

---------------------------------------------------------------------------
-- Para los demás
---------------------------------------------------------------------------
local function lejos(u)
	if not (u and cliente() and Cl.ZonaUnidad) then return false end
	local mia = Cl.ZonaUnidad("player")
	local suya = mia and Cl.ZonaUnidad(u)
	return suya ~= nil and suya ~= mia
end

function G.Activo()
	local P = motorParty()
	if P then return P.IsLive and P.IsLive() or false end
	return vivo
end

function G.Miembros()
	local P = motorParty()
	if P and P.Members then
		local ok, l = pcall(P.Members)
		return ok and type(l) == "table" and l or {}
	end
	local out = {}
	for _, m in pairs(miembros) do out[#out + 1] = m end
	sort(out, function(a, b) return a.name < b.name end)
	return out
end

function G.Progreso(q)
	q = tonumber(q)
	local out = {}
	if not q then return out end
	for _, m in ipairs(G.Miembros()) do
		local c = type(m.quests) == "table" and m.quests[q]
		if type(c) == "table" then out[#out + 1] = { nombre = m.name, cuentas = c } end
	end
	return out
end

function G.Hablo(nombre)
	local P = motorParty()
	if P and P.Spoke then return P.Spoke(nombre) and true or false end
	return hablo[nombre] == true
end

-- 1.8.8 (grupo, M12): quienes van en tu grupo, conectados, y no han dicho que usan Alfa (12 s después de llegar: el
-- saludo tarda de 3 a 6 s en ir y venir). Nada de esto sale del grupo: son nombres que el juego ya te da.
G.ESPERA_SIN_ALFA = 12
function G.SinAlfa()
	local out = {}
	if not enGrupo() or motorParty() then return out end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if secreto(n) then return out end
	for i = 1, n do
		local u = "party" .. i
		local clave, corto = nombreDe(u)
		if clave and conectado(u) and not hablo[clave] and llegada[clave]
			and ahora() - llegada[clave] >= G.ESPERA_SIN_ALFA then
			out[#out + 1] = corto or clave
		end
	end
	return out
end

function G.TodosConAlfa()
	local P = motorParty()
	if P and P.AllRunAlfa then return P.AllRunAlfa() and true or false end
	if not enGrupo() then return false end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if secreto(n) or n == 0 then return false end
	for i = 1, n do
		local u = "party" .. i
		if conectado(u) then
			local clave = nombreDe(u)
			if not (clave and hablo[clave]) then return false end
		end
	end
	return true
end

-- Lo de cada uno para el panel.
local function infoDe(u, m)
	local q = m and m.unit
	local nivel = q and q.nivel
	if not nivel and u and UnitLevel then
		nivel = N.LeerNumero and N.LeerNumero(UnitLevel(u)) or nil
		if type(nivel) ~= "number" or nivel <= 0 then nivel = nil end
	end
	local clase
	if u and UnitClass then clase = N.Leer and N.Leer((select(2, UnitClass(u)))) end
	if not clase and q and q.clase and GetClassInfo then clase = select(2, GetClassInfo(q.clase)) end
	return nivel, q and q.xp, clase
end

local function textoPaso(p)
	if not (p and p.i) then return nil, false end
	local Gu = N.Guia
	local g = Gu and Gu.Actual and Gu.Actual()
	if not (g and g.id == p.guia) then return nil, true end
	local v = Gu.Vista and Gu.Vista(p.i)
	local t = v and Gu.Texto and Gu.Texto(v.texto) or (v and v.texto)
	if type(t) ~= "string" or t == "" then t = L["Paso %d"]:format(p.i) end
	return t, false
end

function G.Lista()
	local out = {}
	if not enGrupo() then return out end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if secreto(n) then return out end
	for i = 1, n do
		local u = "party" .. i
		local clave, corto = nombreDe(u)
		if clave and hablo[clave] then
			local m = ajuste("show") and miembros[clave] or nil
			local nivel, xp, clase = infoDe(u, m)
			local caido = UnitIsDeadOrGhost and N.Leer and N.Leer(UnitIsDeadOrGhost(u)) or false
			local fila = { nombre = corto or clave, clave = clave, unidad = u, clase = clase, nivel = nivel, xp = xp,
				desconectado = not conectado(u), caido = caido == true, lejos = lejos(u) }
			if m then fila.paso, fila.otraGuia = textoPaso(m.paso) end
			out[#out + 1] = fila
		end
	end
	return out
end

-- ¿Te sigue sirviendo el objeto itemID? (una misión de tu registro que lo pide y aún no tienes)
local function teSirve(itemID)
	local D = rawget(_G, "AlfaDatos")
	if not (D and D.Listo and D.Listo() and D.PideObjeto) or not cliente() then return false end
	for _, q in ipairs(D.PideObjeto(itemID) or {}) do
		if Cl.EnMision and Cl.EnMision(q) then
			local m = D.Mision(q)
			local o = m and m.objetivos or {}
			local k = 0
			local objs = Cl.ObjetivosMision and Cl.ObjetivosMision(q) or {}
			for j = 1, #o - 1, 3 do
				k = k + 1
				if o[j] == 2 and o[j + 1] == itemID then
					local x = objs[k]
					if not x or (tonumber(x.numFulfilled) or 0) < (tonumber(x.numRequired) or 1) then return true end
				end
			end
		end
	end
	return false
end

-- La línea del objeto en una misión (por los datos de Alfa, si sus objetivos
-- son tantos como las cuentas del compañero).
local function lineaDe(q, itemID, cuantas)
	local D = rawget(_G, "AlfaDatos")
	local m = D and D.Mision and D.Mision(q)
	local o = m and m.objetivos
	if type(o) ~= "table" or floor(#o / 3) ~= cuantas then return nil end
	local k = 0
	for j = 1, #o - 1, 3 do
		k = k + 1
		if o[j] == 2 and o[j + 1] == itemID then return k end
	end
	return nil
end

function G.Necesitan(itemID)
	itemID = tonumber(itemID)
	local out = {}
	if not itemID or not (ajuste("show") and ajuste("lootNeeds") and enGrupo()) then return out end
	local D = rawget(_G, "AlfaDatos")
	if not (D and D.Listo and D.Listo()) then return out end
	if teSirve(itemID) then return out end
	for clave, m in pairs(miembros) do
		for q, cs in pairs(m.quests) do
			local k = lineaDe(q, itemID, #cs)
			local c = k and cs[k]
			if c and c[1] < c[2] then
				out[#out + 1] = { nombre = m.name, unidad = unidades[clave], falta = c[2] - c[1] }
				break
			end
		end
	end
	sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

function G.TextoNecesita(e)
	local s = e.unidad and UnitSex and N.Leer and N.Leer(UnitSex(e.unidad))
	if s == 3 then return L["Para %s: a ella le faltan %d"]:format(e.nombre, e.falta) end
	if s == 2 then return L["Para %s: a él le faltan %d"]:format(e.nombre, e.falta) end
	return L["Para %s: le faltan %d"]:format(e.nombre, e.falta)
end

function G.Diagnostico()
	local out = {}
	local reg = C_ChatInfo and C_ChatInfo.IsAddonMessagePrefixRegistered and C_ChatInfo.IsAddonMessagePrefixRegistered(G.PREFIJO)
	out[#out + 1] = ("Alfa %s; prefijo %s registrado %s (%s)"):format(tostring(N.version), G.PREFIJO, tostring(reg), tostring(diag.prefijo))
	out[#out + 1] = ("grupo %s, banda %s, vivo %s, share %s, show %s, panel %s, motor %s"):format(tostring(enGrupo()),
		tostring(IsInRaid and IsInRaid() or false), tostring(vivo), tostring(ajuste("share")), tostring(ajuste("show")),
		tostring(ajuste("panel")), tostring(not propio()))
	out[#out + 1] = ("mandados %d, último %s (%s); oídos %d, del grupo %d, último de %s"):format(diag.mandados, tostring(diag.ultimo),
		tostring(diag.resultado), diag.oidos, diag.delGrupo, tostring(diag.de))
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, (secreto(n) and 0 or n) do
		local clave = nombreDe("party" .. i)
		out[#out + 1] = ("party%d %s: en la lista %s, habló Alfa %s"):format(i, clave == false and "(secreto)" or tostring(clave),
			tostring(clave and lista[clave] ~= nil or false), tostring(clave and hablo[clave] or false))
	end
	return out
end

-- Para el banco.
function G.Olvidar() olvidarTodo() dichos = {} antesShare = nil end

AlfaGrupo = {
	Activo = G.Activo, Miembros = G.Miembros, Progreso = G.Progreso, Lista = G.Lista, TodosConAlfa = G.TodosConAlfa,
	Hablo = G.Hablo, SinAlfa = G.SinAlfa, Necesitan = G.Necesitan, TextoNecesita = G.TextoNecesita, Diagnostico = G.Diagnostico,
}
