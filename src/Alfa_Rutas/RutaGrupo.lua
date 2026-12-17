-- Alfa - Rutas: seguir la ruta de alguien de tu grupo (toxic3000 / La Jauría).
-- GPL-3.0. 1.3.3
--
-- En grupo (nunca en banda), tú sin misiones y Ana con las suyas: Alfa te
-- dice qué lleva ella que tú no («Ana lleva 3 misiones que tú no tienes»),
-- con «Pedírselas» y «Seguir su ruta». Seguirla pone tu flecha donde apunta
-- la de ella y la mueve con ella (un viaje «follow» del motor encima de tu
-- guía: «Volver a la guía» lo deja); su destino sale en tu mapa (capa
-- rutas.rutaGrupo). A Ana, tu pedido le sale como aviso con «Compartir»: el
-- clic es de ella (el botón «Compartir» del registro del juego, por misión).
--
-- Mensajes de addon ocultos por el canal del grupo (PARTY, prefijo «Alfa»,
-- el mismo de Quests/Party.lua, cuyos decodificadores tiran estos tipos):
--   3S|1|<nombre> / 3S|0|<nombre>   te sigo / ya no te sigo (a <nombre>)
--   3W|<map>|<x>|<y>|<f>|<etiqueta>  a dónde apunta mi flecha (solo con
--                                    alguien siguiéndome; «3W|-»: a nada)
--   3P|<nombre>|<id>,<id>,...        ¿me compartes estas? (a <nombre>)
-- Lo que se sabe de sus misiones (1.5.0): lo que publica el grupo de Alfa
-- (N.Grupo.Miembros, si está) o, si no, lo que comparte la manada
-- (AlfaManada.MisionesDe: lobos de tu hermandad). Nada va al chat de nadie (REGLAS-BLIZZARD.md,
-- regla 3). Un freno por remitente: un 3W por segundo, un 3P cada 30 s.
-- Ajuste rutas.rutaGrupo (de fábrica, sí). En combate, nada se ofrece.
--
--   RutaGrupo.Seguir(nombre) -> ok     RutaGrupo.Dejar()
--   RutaGrupo.Siguiendo() -> nombre | nil
--   RutaGrupo.Pedir(nombre, ids) -> ok
--   RutaGrupo.QueLleva() -> { { nombre, completo, ids = { qid... } }, ... }   las que no tienes y ya puedes tomar
--   RutaGrupo.LeFaltan() -> lo mismo, las que piden otras antes (1.7.1; Previas.lua: pedírselas no servía)
--   RutaGrupo.Aviso() -> el aviso del rastreador | nil
--   RutaGrupo.AlMensaje(texto, remitente)   (lo que llega; el banco lo llama)
--   RutaGrupo.TextoMeta(g) -> texto | nil   (1.7.0, G4) tu grupo bajo un objetivo del rastreador:
--                                           «Ana 3/10 · Leo 10/10» y, si a uno solo le falta, «A Leo le faltan 2»
--
-- 1.7.7 (5): quién de tu grupo lleva una misión, aunque no use Alfa. El juego lo sabe
-- (C_QuestLog.IsUnitOnQuest) y aquí se le pregunta en un solo lugar, con una sola guarda: lo secreto
-- no se lee, y antes se le pregunta por una misión que no existe (si dice que sí, dice que sí a todo y
-- Alfa se calla). Las respuestas se recuerdan hasta que cambia el grupo o su registro.
--   RutaGrupo.QuienLleva(u, q, sinRecordar) -> true | false | nil (no se sabe)   (también AlfaRuta.QuienLleva y,
--                                           mientras no viva en Cliente.lua, N.Cliente.QuienLleva)
--   RutaGrupo.Llevan(q) -> { { nombre, completo, u, alfa } }   quién de tu grupo la lleva (Alfa primero, luego el juego)
--   RutaGrupo.ConAlfa(m) -> bool               ese compañero habla con Alfa (el grupo de Alfa o la manada)
-- 1.7.7 (12): «Pídesela», aunque no use Alfa. Lo que lleva cada compañero sin Alfa sale del juego: se le
-- pregunta, en una tarea que cede, por las misiones de tu zona que tú ya puedes tomar (RutaGrupo.QueLleva(true),
-- «Lo que lleva tu grupo» de Mis misiones). Pedírsela a quien usa Alfa es el 3P de siempre; a quien no, con tu
-- clic, una línea en el chat del grupo («¿Me compartes [misión]?»): una por misión cada 30 s, nunca en pelea ni
-- con el chat bloqueado. Antes el aviso decía «Le pediste…» aunque el pedido oculto no le llegara a nadie.

local ADDON, M = ...
local L, K, N = M.L, M.K, M.N
local RG = {}
M.RutaGrupo = RG

N.Fabrica(M.ID, { rutaGrupo = true, sugerirRutaGrupo = true, rutaGrupoMinimapa = true }) -- (1.5.5: el minimapa con su interruptor)

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local format, concat = string.format, table.concat

local PREFIJO = "Alfa"
local CAPA = "rutas.rutaGrupo"
local MAX_IDS = 12
local FRENO = { W = 1, P = 30, S = 1 } -- segundos entre dos mensajes del mismo tipo y remitente
local PERDIDO = 120                    -- sin noticias del guía: se deja de seguir
local CONTROL = 9999999                -- (1.7.7, 5) una misión que no existe: la pregunta de control
local RECUERDA = 5                     -- (1.7.7, 5) segundos que vale una respuesta del juego (además de los eventos)
local PEDIR_CHAT = 30                  -- (1.7.7, 12) segundos entre dos pedidos de la misma misión en el chat
local MAX_CHAT = 3                     -- (1.7.7, 12) misiones en una línea del chat como mucho
local MAX_JUEGO = 40                   -- (1.7.7, 12) si el juego dice que lleva más de estas de tu zona, no sabe

local function CP() return N.Cliente end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end
local function on() return N.Ajuste(M.ID .. ".rutaGrupo") ~= false end
local function ahora() return GetTime and GetTime() or 0 end
local function enBanda() return IsInRaid and IsInRaid() and true or false end
local function enGrupo()
	if enBanda() then return false end
	return IsInGroup and IsInGroup() and true or false
end
local function activo() return on() and enGrupo() end
local function enCombate()
	local Gr = M.Grupo
	if Gr and Gr.EnPelea then return Gr.EnPelea() end
	return InCombatLockdown and InCombatLockdown() or false
end

---------------------------------------------------------------------------
-- Nombres
---------------------------------------------------------------------------

-- El nombre completo («Ana Smith» en Forever) y el corto, de una unidad.
local function nombres(u)
	local Cp = CP()
	if Cp and type(Cp.NombreCompleto) == "function" then
		local ok, completo, corto = pcall(Cp.NombreCompleto, u)
		if ok and type(completo) == "string" and completo ~= "" then
			return completo, (type(corto) == "string" and corto ~= "") and corto or completo
		end
		if ok and completo == false then return nil end
	end
	local n = UnitName and UnitName(u)
	if not secreto(n) and type(n) == "string" and n ~= "" then return n, n end
	return nil
end

local function yo()
	local completo = nombres("player")
	return completo
end

-- Los de tu grupo: { { u, completo, corto } }.
local function miembros()
	local out = {}
	for i = 1, 4 do
		local u = "party" .. i
		if UnitExists and UnitExists(u) then
			local completo, corto = nombres(u)
			if completo then out[#out + 1] = { u = u, completo = completo, corto = corto } end
		end
	end
	return out
end
RG.Miembros = miembros

local function miembro(nombre)
	for _, m in ipairs(miembros()) do
		if m.completo == nombre or m.corto == nombre then return m end
	end
	return nil
end

-- El remitente de un mensaje, como lo da el juego, -> completo | nil
local function remitenteDe(s)
	local Cp = CP()
	if type(s) ~= "string" or secreto(s) then return nil end
	if Cp and type(Cp.SoyYo) == "function" then
		local ok, mio = pcall(Cp.SoyYo, s)
		if ok and mio then return nil end
	end
	local k = s
	if Cp and type(Cp.NombreRemitente) == "function" then
		local ok, n = pcall(Cp.NombreRemitente, s)
		if ok and type(n) == "string" then k = n end
	end
	local m = miembro(k)
	return m and m.completo or nil, m
end

---------------------------------------------------------------------------
-- 1.7.7 (5): ¿la lleva? Lo que dice el juego, con una sola guarda
---------------------------------------------------------------------------

local respuestas, controles = {}, {} -- u -> { [q] = { v, t } } ; u -> { v = confiable, t }
local sonda -- N.Datos(M.ID).quienLleva: cuántas veces dijo que sí, que no y si la de control dijo que sí

local function anotarSonda(campo)
	if not sonda then
		local d = N.Datos(M.ID)
		d.quienLleva = type(d.quienLleva) == "table" and d.quienLleva or {}
		sonda = d.quienLleva
	end
	sonda[campo] = (tonumber(sonda[campo]) or 0) + 1
end

-- -> true | false | nil (no contesta, o lo dice en secreto)
local function alJuego(u, q)
	local QL = C_QuestLog
	local fn = QL and QL.IsUnitOnQuest
	if type(fn) ~= "function" then return nil end
	local ok, si = pcall(fn, u, q)
	if not ok or secreto(si) then return nil end
	if si == true or si == 1 then return true end
	if si == false or si == 0 then return false end
	return nil
end

-- ¿Se le puede creer al juego con esa persona? (a la misión que no existe, dice que no)
local function confiable(u)
	local t = ahora()
	local c = controles[u]
	if not c or t - c.t > RECUERDA then
		local si = alJuego(u, CONTROL)
		c = { v = si ~= true, t = t }
		controles[u] = c
		if si == true then anotarSonda("control") end
	end
	return c.v
end

function RG.QuienLleva(u, q, sinRecordar)
	q = tonumber(q)
	if type(u) ~= "string" or secreto(u) or not q or q <= 0 then return nil end
	if not confiable(u) then return nil end
	local t = ahora()
	local mias = respuestas[u]
	local r = not sinRecordar and mias and mias[q]
	if r and t - r.t <= RECUERDA then return r.v end
	local v = alJuego(u, q)
	if not sinRecordar then
		if not mias then mias = {} respuestas[u] = mias end
		if not mias[q] then anotarSonda(v == true and "si" or v == false and "no" or "nose") end
		mias[q] = { v = v, t = t }
	end
	return v
end

local function olvidarRespuestas(u)
	if u then respuestas[u], controles[u] = nil, nil return end
	respuestas, controles = {}, {}
end
RG.OlvidarRespuestas = olvidarRespuestas -- (para el banco)
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.QuienLleva = RG.QuienLleva
-- (pendiente de integrar: su lugar es motor/Alfa/Base/Cliente.lua; mientras, se le presta)
if type(N.Cliente) == "table" and N.Cliente.QuienLleva == nil then N.Cliente.QuienLleva = RG.QuienLleva end

---------------------------------------------------------------------------
-- Mandar
---------------------------------------------------------------------------

local registrado = false
local function mandar(texto)
	if not activo() or #texto > 250 then return false end
	local C = C_ChatInfo
	if not (C and type(C.SendAddonMessage) == "function") then return false end
	if not registrado and type(C.RegisterAddonMessagePrefix) == "function" then
		pcall(C.RegisterAddonMessagePrefix, PREFIJO)
		registrado = true
	end
	local ok = pcall(C.SendAddonMessage, PREFIJO, texto, "PARTY")
	return ok
end
RG.Mandar = mandar

local function limpio(s)
	return (tostring(s or ""):gsub("[|\n\r]", " "):sub(1, 60))
end

---------------------------------------------------------------------------
-- El que guía: a dónde apunta su flecha, solo si alguien lo sigue
---------------------------------------------------------------------------

local seguidores = {} -- completo -> true

local function miPunto()
	local Nav = N.Viaje
	local ok, t = pcall(function() return Nav and Nav.DestinoActual and Nav.DestinoActual() end)
	if not (ok and type(t) == "table" and t.map and t.x and t.y) then return nil end
	return t
end

local function textoPunto()
	local t = miPunto()
	if not t then return "3W|-" end
	local label = t.label
	if type(label) ~= "string" or secreto(label) then label = "" end
	return format("3W|%d|%.2f|%.2f|%s|%s", t.map, t.x, t.y, t.f == "e" and "e" or "", limpio(label))
end

local ultimoW
local programado = false
function RG.Anunciar(forzar)
	if not (activo() and next(seguidores)) then return false end
	local texto = textoPunto()
	if texto == ultimoW and not forzar then return false end
	ultimoW = texto
	return mandar(texto)
end

local function anunciarLuego()
	if programado or not next(seguidores) then return end
	programado = true
	N.Despues(2, function() programado = false RG.Anunciar() end)
end

---------------------------------------------------------------------------
-- El que sigue: su flecha, la tuya
---------------------------------------------------------------------------

local sig -- { completo, corto, objetivo, at }

function RG.Siguiendo() return sig and sig.completo or nil end

local function pinta()
	local P = N.Pines
	if not (P and P.Capa and P.Limpiar) then return end
	local t = sig and sig.punto
	if not t then P.Limpiar(CAPA) return end
	local r, g, b = K.Color("acento")
	P.Capa(CAPA, { {
		map = t.map, x = t.x, y = t.y, f = t.f, icon = "map:flightmaster", size = 16, priority = 3,
		color = { r, g, b, 1 }, ring = { r, g, b, 1 }, label = format(L["La ruta de %s"], sig.corto),
		tooltip = function(tip)
			tip:SetText(format(L["La ruta de %s"], sig and sig.corto or ""), K.Color("texto"))
			if t.label and t.label ~= "" then tip:AddLine(t.label, K.Color("acento")) end
			tip:AddLine(L["Tu flecha va al mismo lugar."], K.Color("textoTenue"))
		end,
	} }, { world = true, minimap = N.Ajuste(M.ID .. ".rutaGrupoMinimapa") ~= false, edge = false })
end
RG.Pintar = pinta
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".rutaGrupoMinimapa" or ruta == M.ID or ruta == "" then pinta() end
end)

local function soltarFlecha()
	local Nav = N.Viaje
	local t = sig and sig.objetivo
	if not (t and Nav and Nav.DestinoActual) then return end
	local ok, actual = pcall(Nav.DestinoActual)
	if ok and actual == t then
		if Nav.ViajeActual and Nav.ViajeActual() and Nav.Terminar then pcall(Nav.Terminar)
		elseif Nav.Soltar then pcall(Nav.Soltar) end
	end
end

function RG.Dejar(callado)
	if not sig then return false end
	local nombre, corto = sig.completo, sig.corto
	soltarFlecha()
	sig = nil
	N.Quitar("rutas.rutaGrupo")
	pinta()
	mandar("3S|0|" .. limpio(nombre))
	if not callado then M.Aviso(L["Seguir su ruta"], format(L["Ya no sigues la ruta de %s: la flecha vuelve a tu guía."], corto), { icono = "ic-manada" }) end
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

-- ¿La flecha sigue siendo la nuestra? (otro destino la tomó: se deja)
local function vigilar()
	if not sig then N.Quitar("rutas.rutaGrupo") return end
	if not activo() or not miembro(sig.completo) or ahora() - sig.at > PERDIDO then RG.Dejar() return end
	local Nav = N.Viaje
	if sig.objetivo and Nav and Nav.DestinoActual then
		local ok, actual = pcall(Nav.DestinoActual)
		if ok and actual ~= sig.objetivo then RG.Dejar(true) end
	end
end

function RG.Seguir(nombre)
	if not activo() then return false end
	local m = miembro(nombre)
	if not m then return false end
	if sig and sig.completo ~= m.completo then RG.Dejar(true) end
	sig = sig or { completo = m.completo, corto = m.corto }
	sig.at = ahora()
	mandar("3S|1|" .. limpio(m.completo))
	N.Cada("rutas.rutaGrupo", 5, vigilar)
	M.Aviso(L["Seguir su ruta"], format(L["Tu flecha irá a donde apunte la de %s."], m.corto), { icono = "ic-manada" })
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

-- Llegó a dónde apunta la flecha del que sigues.
local function alPunto(completo, map, x, y, f, label)
	if not (sig and sig.completo == completo) then return end
	sig.at = ahora()
	local Nav = N.Viaje
	if not (Nav and Nav.Destino) then return end
	if not map then
		sig.punto = nil
		soltarFlecha()
		sig.objetivo = nil
		pinta()
		return
	end
	local etiqueta = (label and label ~= "") and label or format(L["La ruta de %s"], sig.corto)
	sig.punto = { map = map, x = x, y = y, f = f, label = label }
	local t = sig.objetivo
	local okA, actual = pcall(Nav.DestinoActual)
	if t and okA and actual == t and t.f == f and Nav.Mover then
		pcall(Nav.Mover, t, map, x, y)
		t.label = etiqueta
	else
		local ok, nuevo = pcall(Nav.Destino, map, x, y, etiqueta, f)
		if ok and nuevo then
			sig.objetivo = nuevo
			if Nav.Empezar then pcall(Nav.Empezar, nuevo, sig.corto, L["Con tu grupo"], "follow") end
		end
	end
	pinta()
end

---------------------------------------------------------------------------
-- Lo que lleva cada uno y pedírselas
---------------------------------------------------------------------------

-- Quiénes de tu grupo y qué misiones llevan: { Members = fn -> { { name, quests = { [qid] = true } } } }.
-- 1.5.0: sin el motor, de lo de Alfa (N.Grupo.Miembros, si lo hay; si no, la
-- manada: AlfaManada.MisionesDe de cada uno de tu grupo que sea de tu hermandad).
local function party()
	local G = rawget(_G, "AlfaGrupo") -- (Alfa_Manada/Grupo.lua: lo que publica el grupo de Alfa)
	if type(G) == "table" and type(G.Miembros) == "function" then return { Members = G.Miembros } end
	G = N.Grupo
	if type(G) == "table" and type(G.Miembros) == "function" then return { Members = G.Miembros } end
	local Mn = rawget(_G, "AlfaManada")
	if type(Mn) ~= "table" or type(Mn.MisionesDe) ~= "function" then return nil end
	return { Members = function()
		local out = {}
		for _, m in ipairs(miembros()) do
			local ok, q = pcall(Mn.MisionesDe, m.completo)
			if not (ok and type(q) == "table") then ok, q = pcall(Mn.MisionesDe, m.corto) end
			if ok and type(q) == "table" then out[#out + 1] = { name = m.completo, quests = q } end
		end
		return out
	end }
end

-- 1.7.7 (12): lo que se sabe de cada uno por Alfa (el grupo de Alfa o la manada): nombre -> { [q] = ... }
local function deAlfa()
	local out = {}
	local P = party()
	if not (P and type(P.Members) == "function") then return out end
	local ok, lista = pcall(P.Members)
	if not (ok and type(lista) == "table") then return out end
	for _, pm in ipairs(lista) do
		if type(pm) == "table" and type(pm.name) == "string" and type(pm.quests) == "table" then out[pm.name] = pm.quests end
	end
	return out
end

-- ¿Ese compañero habla con Alfa? (dijo hola por el grupo, o la manada sabe lo que lleva)
function RG.ConAlfa(m, alfa)
	if type(m) ~= "table" then return false end
	local G = rawget(_G, "AlfaGrupo")
	if type(G) == "table" and type(G.Hablo) == "function" then
		for _, n in ipairs({ m.completo, m.corto }) do
			local ok, si = pcall(G.Hablo, n)
			if ok and si == true then return true end
		end
	end
	alfa = alfa or deAlfa()
	return (alfa[m.completo] or alfa[m.corto]) ~= nil
end

-- 1.7.7 (5): quién de tu grupo lleva esa misión: { { nombre, completo, u, alfa } } (lo de Alfa primero; si no, el juego)
function RG.Llevan(q)
	q = tonumber(q)
	local out = {}
	if not q or not enGrupo() then return out end
	local alfa = deAlfa()
	for _, m in ipairs(miembros()) do
		local qs = alfa[m.completo] or alfa[m.corto]
		local si
		if qs then
			local x = qs[q]
			if x == nil then x = qs[tostring(q)] end
			si = x ~= nil and x ~= false
			if not si then si = RG.QuienLleva(m.u, q) == true end -- (lo de Alfa puede llegar tarde)
		else
			si = RG.QuienLleva(m.u, q) == true
		end
		if si then out[#out + 1] = { nombre = m.corto, completo = m.completo, u = m.u, alfa = qs ~= nil } end
	end
	return out
end

-- ¿Te sirve esa misión? (no la tienes, no la hiciste, te alcanza el nivel)
local function teSirve(qid)
	local Cp = CP()
	if Cp and Cp.EnMision and Cp.EnMision(qid) then return false end
	if Cp and Cp.MisionHecha and Cp.MisionHecha(qid) then return false end
	-- 1.4.7: el nivel mínimo, de los datos de Alfa (lo propio de Forever, de lo que
	-- Alfa aprendió; sin dato, no se descarta).
	local minimo
	local m = M.MisionPropia(qid)
	if m then minimo = tonumber(m.min) end
	local I = M.Indice
	local p = minimo and I and I.Jugador and I.Jugador()
	if minimo and p and p.level and p.level < minimo then return false end
	return true
end

-- 1.7.0 (G4): el avance de tu grupo en la misión de una meta (AlfaGrupo.Progreso: lo que publica el
-- grupo de Alfa, solo quien lo usa). Una meta con partes (los objetivos 2 y 3 de la misión) cuenta solo
-- esos. Nunca en banda. -> «Ana 3/10 · Leo 10/10» [+ «\nA Leo le faltan 2»] | nil
function RG.TextoMeta(g)
	local q = type(g) == "table" and tonumber(g.quest) or nil
	if not q or not enGrupo() then return nil end
	local G = rawget(_G, "AlfaGrupo")
	if type(G) ~= "table" or type(G.Progreso) ~= "function" then return nil end
	local ok, lista = pcall(G.Progreso, q)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil end
	local partes
	if type(g.partes) == "table" or tonumber(g.parte) then
		partes = {}
		for _, k in ipairs(type(g.partes) == "table" and g.partes or { g.parte }) do partes[tonumber(k) or 0] = true end
	end
	local trozos, faltan = {}, {}
	for _, p in ipairs(lista) do
		local cur, mx = 0, 0
		for k, c in ipairs(type(p.cuentas) == "table" and p.cuentas or {}) do
			if not partes or partes[k] then
				cur, mx = cur + (tonumber(c[1] or c.cur) or 0), mx + (tonumber(c[2] or c.max) or 0)
			end
		end
		local quien = type(p.nombre) == "string" and (p.nombre:match("^(.-)%-[^%-%s]+$") or p.nombre) or nil
		if quien and mx > 0 then
			cur = math.min(cur, mx)
			trozos[#trozos + 1] = format("%s %d/%d", quien, cur, mx)
			if cur < mx then faltan[#faltan + 1] = { quien = quien, n = mx - cur } end
		end
	end
	if #trozos == 0 then return nil end
	local texto = concat(trozos, "  \194\183  ")
	if #faltan == 1 then
		local f = faltan[1]
		texto = texto .. "\n" .. (f.n == 1 and format(L["A %s le falta 1"], f.quien) or format(L["A %s le faltan %d"], f.quien, f.n))
	end
	return texto
end

-- 1.7.7 (12): lo que el juego dice que llevan los que no usan Alfa (de las de tu zona que ya puedes tomar).
local delJuego = {} -- completo -> { qid, ... }

-- que: "ya" (o no se sabe qué pide: se puede probar) | "faltan" (Disp.Faltan)
-- conJuego (1.7.7, 12): también lo que el juego dice de quien no usa Alfa.
local function repartir(que, conJuego)
	local out = {}
	if not activo() then return out end
	local P = party()
	local lista
	if P and type(P.Members) == "function" then
		local ok, l = pcall(P.Members)
		if ok and type(l) == "table" then lista = l end
	end
	if not lista and not conJuego then return out end
	local function sumar(m, qids, conLlaves)
		local ids = {}
		local function una(qid)
			qid = tonumber(qid)
			if qid and teSirve(qid) then
				local e = M.Disp.Faltan(qid)
				if e == "nose" then e = "ya" end
				if e == que then ids[#ids + 1] = qid end
			end
		end
		if conLlaves then for qid in pairs(qids) do una(qid) end else for _, qid in ipairs(qids) do una(qid) end end
		table.sort(ids)
		if #ids > 0 then out[#out + 1] = { nombre = m.corto, completo = m.completo, ids = ids, juego = not conLlaves or nil } end
	end
	for _, m in ipairs(miembros()) do
		local visto = false
		for _, pm in ipairs(lista or {}) do
			if type(pm) == "table" and (pm.name == m.corto or pm.name == m.completo) and type(pm.quests) == "table" then
				visto = true
				sumar(m, pm.quests, true)
			end
		end
		if not visto and conJuego and delJuego[m.completo] then sumar(m, delJuego[m.completo], false) end
	end
	return out
end
function RG.QueLleva(conJuego) return repartir("ya", conJuego) end
function RG.LeFaltan() return repartir("faltan") end

-- 1.7.7 (12): se le pregunta al juego, en una tarea que cede, qué llevan de tu zona los que no usan Alfa.
local function buscarEnJuego()
	if not activo() then delJuego = {} return end
	if enCombate() then N.FueraDeCombate("rutas.grupoJuego", buscarEnJuego) return end
	local AD = rawget(_G, "AlfaDatos")
	local D = M.Disp
	if not (type(AD) == "table" and type(AD.MisionesDeZona) == "function" and D and D.Cargar and D.Cargar()) then return end
	local map = N.MiPosicion and N.MiPosicion()
	if not map then return end
	local alfa = deAlfa()
	local gente = {}
	for _, m in ipairs(miembros()) do
		if not RG.ConAlfa(m, alfa) then gente[#gente + 1] = m end
	end
	if #gente == 0 then delJuego = {} return end
	M.Tareas.Lanzar("rutas.grupoJuego", function(ceder)
		local zona = AD.MisionesDeZona(map)
		ceder()
		local candidatas = {}
		for i, q in ipairs(zona) do
			if teSirve(q) then
				local e = D.Faltan(q)
				if e == "ya" or e == "nose" then candidatas[#candidatas + 1] = q end
			end
			if i % 25 == 0 then ceder() end
		end
		local out = {}
		for _, m in ipairs(gente) do
			if confiable(m.u) then
				local ids = {}
				for i, q in ipairs(candidatas) do
					if alJuego(m.u, q) == true then ids[#ids + 1] = q end
					if i % 25 == 0 then ceder() end
				end
				if #ids <= MAX_JUEGO then out[m.completo] = ids end -- (más que eso: dice que sí a todo)
			end
		end
		return out
	end, function(r)
		if type(r) ~= "table" then return end
		delJuego = r
		if M.Rehacer then M.Rehacer() end -- (Mis misiones, si está abierta)
	end)
end
RG.BuscarEnJuego = buscarEnJuego -- (para el banco)
local function buscarLuego() if activo() then N.UnaSiNo("rutas.grupoJuego", 3, buscarEnJuego) else delJuego = {} end end

-- 1.3.9 (29): las misiones que llevan los dos (tú y cada compañero).
-- -> { { nombre, completo, ids = { qid... } }, ... }
function RG.EnComun()
	local out = {}
	local P = party()
	if not (activo() and P and type(P.Members) == "function") then return out end
	local ok, lista = pcall(P.Members)
	if not (ok and type(lista) == "table") then return out end
	local Cp = CP()
	if not (Cp and Cp.EnMision) then return out end
	for _, m in ipairs(miembros()) do
		for _, pm in ipairs(lista) do
			if type(pm) == "table" and (pm.name == m.corto or pm.name == m.completo) and type(pm.quests) == "table" then
				local ids = {}
				for qid in pairs(pm.quests) do
					qid = tonumber(qid)
					if qid and Cp.EnMision(qid) then ids[#ids + 1] = qid end
				end
				table.sort(ids)
				if #ids > 0 then out[#out + 1] = { nombre = m.corto, completo = m.completo, ids = ids } end
			end
		end
	end
	return out
end
local MIN_COMUN = 2
local comunes = {} -- completo -> cuántas tenían al cerrar o armar (vuelve si suben)

function RG.ArmarJuntos(c)
	if type(c) ~= "table" or not c.ids then return false end
	comunes[c.completo] = #c.ids
	local solo = {}
	for _, q in ipairs(c.ids) do solo[q] = true end
	local Ct = M.CerrarTodo
	if not Ct then return false end
	return Ct.Abrir({ origen = "grupo", solo = solo, titulo = format(L["Tu ruta con %s"], c.nombre) })
end

local pedidas = {} -- completo -> true: ya pedidas o «Ahora no» (esta sesión)

-- 1.7.7 (12): a quien no usa Alfa se le pide en el chat del grupo, con tu clic.
local pedidoChat = {}   -- qid -> GetTime: la pediste en el chat (una cada PEDIR_CHAT s)
local porCompartirme = {} -- qid -> GetTime: esperando que te la compartan (la sonda de «Pídesela»)

local function enlace(q)
	local QL = C_QuestLog
	local fn = (QL and type(QL.GetQuestLink) == "function" and QL.GetQuestLink) or rawget(_G, "GetQuestLink")
	if type(fn) == "function" then
		local ok, l = pcall(fn, q)
		if ok and type(l) == "string" and not secreto(l) and l ~= "" then return l end
	end
	-- (sin enlace del juego: el título entre comillas; nunca un enlace hecho a mano)
	return M.Citar(M.TituloMision(q))
end

local function chatBloqueado()
	local C = C_ChatInfo
	if not (C and type(C.InChatMessagingLockdown) == "function") then return false end
	local ok, si = pcall(C.InChatMessagingLockdown)
	return ok and not secreto(si) and si == true
end

local function canalGrupo()
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	return "PARTY"
end

local function pedirEnChat(m, ids)
	if not activo() then return false end
	if enCombate() then
		M.Aviso(L["Pedírsela"], L["Se la pido en el chat de tu grupo al terminar la pelea."], { icono = "ic-manada", sirve = 30 })
		N.FueraDeCombate("rutas.pedirChat", function() pedirEnChat(m, ids) end)
		return false
	end
	if chatBloqueado() then
		M.Aviso(L["Pedírsela"], L["Ahora el juego no deja escribir en el chat. Prueba en un momento."], { icono = "ic-info", tono = "neutro", sirve = 30 })
		return false
	end
	local t = ahora()
	local cuales, nombres = {}, {}
	for _, q in ipairs(ids) do
		q = tonumber(q)
		if q and not (pedidoChat[q] and t - pedidoChat[q] < PEDIR_CHAT) and #cuales < MAX_CHAT then
			cuales[#cuales + 1] = q
			nombres[#nombres + 1] = enlace(q)
		end
	end
	if #cuales == 0 then
		M.Aviso(L["Pedírsela"], L["Ya se la pediste hace un momento."], { icono = "ic-manada", sirve = 15 })
		return false
	end
	local texto
	while #nombres > 0 do
		local lista = #nombres == 1 and nombres[1] or (concat(nombres, ", ", 1, #nombres - 1) .. L[" y "] .. nombres[#nombres])
		texto = format(L["¿Me compartes %s?"], lista)
		if #texto <= 250 then break end
		nombres[#nombres], cuales[#cuales], texto = nil, nil, nil
	end
	if not texto then return false end
	local enviar = (C_ChatInfo and type(C_ChatInfo.SendChatMessage) == "function" and C_ChatInfo.SendChatMessage) or rawget(_G, "SendChatMessage")
	if type(enviar) ~= "function" then return false end
	local ok = pcall(enviar, texto, canalGrupo())
	if not ok then return false end
	for _, q in ipairs(cuales) do pedidoChat[q], porCompartirme[q] = t, t end
	anotarSonda("pedidos")
	M.Aviso(L["Pedírsela"], format(#cuales == 1 and L["Se la pediste a %s en el chat de tu grupo."] or L["Se las pediste a %s en el chat de tu grupo."], m.corto),
		{ icono = "ic-manada", sirve = 30 })
	return true
end

function RG.Pedir(nombre, ids)
	local m = miembro(nombre)
	if not (m and type(ids) == "table" and #ids > 0) then return false end
	pedidas[m.completo] = true
	-- 1.7.7 (12): el pedido oculto solo le llega a quien usa Alfa; a los demás, el chat (con tu clic).
	if not RG.ConAlfa(m) then return pedirEnChat(m, ids) end
	local lista = {}
	for i = 1, math.min(#ids, MAX_IDS) do lista[i] = tostring(ids[i]) end
	local ok = mandar("3P|" .. limpio(m.completo) .. "|" .. concat(lista, ","))
	if ok then
		M.Aviso(L["Pedírselas"], format(L["Le pediste a %s que te las comparta."], m.corto), { icono = "ic-manada" })
	end
	return ok
end

-- La sonda: ¿te compartieron lo que pediste? (QUEST_ACCEPTED de esa misión antes de 3 min)
local function alAceptar(...)
	local q
	for i = select("#", ...), 1, -1 do
		local v = select(i, ...)
		if type(v) == "number" and not secreto(v) then q = v break end
	end
	local t0 = q and porCompartirme[q]
	if not t0 then return end
	porCompartirme[q] = nil
	if ahora() - t0 <= 180 then anotarSonda("compartidas") end
end

-- El aviso del rastreador (Grupo.Aviso lo pregunta después de los suyos).
function RG.Aviso()
	if not activo() or enCombate() then return nil end
	if sig then
		return { tono = "acento", icono = "ic-manada", titulo = format(L["Sigues la ruta de %s"], sig.corto),
			texto = L["Tu flecha va a donde apunta la suya."],
			uno = { L["Dejar de seguir"], function() RG.Dejar() end } }
	end
	-- 1.3.8: la sugerencia se apaga sola (rutas.sugerirRutaGrupo) y se cierra con la X.
	if N.Ajuste(M.ID .. ".sugerirRutaGrupo") == false then return nil end
	-- 1.3.9 (29): «Yuki y tú tienen 3 misiones en común: ¿armamos la ruta juntos?»
	for _, c in ipairs(RG.EnComun()) do
		if #c.ids >= MIN_COMUN and #c.ids > (comunes[c.completo] or 0) then
			local este = c
			return { tono = "acento", icono = "ic-manada",
				cerrar = function() comunes[este.completo] = #este.ids end,
				menu = { { valor = function() N.PonerAjuste(M.ID .. ".sugerirRutaGrupo", false) end,
					texto = L["No sugerir rutas de mi grupo"], icono = "ic-cerrar" } },
				titulo = format(L["%s y tú tienen %d misiones en común"], c.nombre, #c.ids),
				texto = L["¿Armamos la ruta juntos? Alfa las pone en el mejor orden y, si tu compañero también usa Alfa, le sale lo mismo."],
				uno = { L["Armar la ruta juntos"], function() RG.ArmarJuntos(este) if M.Rastreador then M.Rastreador.Luego() end end },
				dos = { L["Seguir su ruta"], function() comunes[este.completo] = #este.ids RG.Seguir(este.completo) end } }
		end
	end
	for _, c in ipairs(RG.QueLleva()) do
		if not pedidas[c.completo] and not RG.Cerrada(c.completo, c.ids) then
			local n = #c.ids
			local completo, ids = c.completo, c.ids
			return { tono = "acento", icono = "ic-manada",
				cerrar = function() RG.Cerrar(completo, ids) end,
				menu = { { valor = function() N.PonerAjuste(M.ID .. ".sugerirRutaGrupo", false) end,
					texto = L["No sugerir rutas de mi grupo"], icono = "ic-cerrar" } },
				titulo = format(n == 1 and L["%s lleva 1 misión que tú no tienes"] or L["%s lleva %d misiones que tú no tienes"], c.nombre, n == 1 and nil or n),
				texto = L["Pídeselas y, si quieres, sigue su ruta: tu flecha irá con la suya."],
				uno = { L["Pedírselas"], function() RG.Pedir(c.completo, c.ids) if M.Rastreador then M.Rastreador.Luego() end end },
				dos = { L["Seguir su ruta"], function() pedidas[c.completo] = true RG.Seguir(c.completo) end } }
		end
	end
	return M.Previas.Aviso() -- (1.7.1: las que aún no puedes tomar, con el plan para llegar a ellas)
end

-- 1.3.8: cerrada con la X: no vuelve para ese compañero en la sesión. Si
-- trae misiones nuevas (VUELVE o más que no tenía al cerrarla), vuelve una
-- sola vez.
local VUELVE = 2
local cerradas = {} -- completo -> { ids = { [qid] = true }, volvio = bool }
function RG.Cerrar(completo, ids)
	if not completo then return end
	local antes = cerradas[completo]
	local set = {}
	for _, q in ipairs(ids or {}) do set[q] = true end
	cerradas[completo] = { ids = set, volvio = antes ~= nil }
end
function RG.Cerrada(completo, ids)
	local c = cerradas[completo]
	if not c then return false end
	if c.volvio then return true end
	local nuevas = 0
	for _, q in ipairs(ids or {}) do if not c.ids[q] then nuevas = nuevas + 1 end end
	return nuevas < VUELVE
end

---------------------------------------------------------------------------
-- Al que le piden: «Compartir» con su clic
---------------------------------------------------------------------------

local porCompartir = {} -- completo -> { corto, ids } (esperando a salir de combate)

local function titulo(qid) return M.TituloMision(qid) end

local function ofrecer(completo)
	local p = porCompartir[completo]
	if not p then return end
	if enCombate() then return end -- sale al terminar la pelea
	porCompartir[completo] = nil
	local Gr = M.Grupo
	local nombres = {}
	for i, q in ipairs(p.ids) do
		if i > 3 then break end
		nombres[#nombres + 1] = M.Citar(titulo(q))
	end
	local texto = #p.ids == 1 and format(L["%s te pide %s."], p.corto, nombres[1])
		or format(L["%s te pide %d misiones: %s."], p.corto, #p.ids, concat(nombres, ", "))
	M.Aviso(L["Te piden tus misiones"], texto, { icono = "ic-manada", duracion = 20,
		accion = { texto = L["Compartir"], alClic = function()
			for _, q in ipairs(p.ids) do
				if Gr and Gr.Compartir then Gr.Compartir(q) end
			end
		end } })
end

local function alPedido(completo, corto, destino, cuerpo)
	if destino ~= yo() then return end
	local Cp = CP()
	local ids = {}
	for s in tostring(cuerpo or ""):gmatch("%d+") do
		local q = tonumber(s)
		if q and #ids < MAX_IDS and Cp and Cp.EnMision and Cp.EnMision(q) then
			local QL = C_QuestLog
			local ok, si = false, nil
			if QL and type(QL.IsPushableQuest) == "function" then ok, si = pcall(QL.IsPushableQuest, q) end
			if ok and si == true then ids[#ids + 1] = q end
		end
	end
	if #ids == 0 then return end
	porCompartir[completo] = { corto = corto, ids = ids }
	ofrecer(completo)
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------

local ultimo = {} -- completo .. tipo -> GetTime()

function RG.AlMensaje(texto, remitente)
	if type(texto) ~= "string" or secreto(texto) or #texto > 255 then return false end
	local tipo = texto:match("^3([SWP])|")
	if not tipo or not activo() then return false end
	local completo, m = remitenteDe(remitente)
	if not completo then return false end
	-- El freno: un mensaje de cada tipo por remitente cada tanto.
	local k = completo .. tipo
	local t = ahora()
	if ultimo[k] and t - ultimo[k] < FRENO[tipo] then return false end
	ultimo[k] = t
	if tipo == "S" then
		local si, a = texto:match("^3S|([01])|(.*)$")
		if a ~= yo() then return false end
		seguidores[completo] = si == "1" or nil
		if si == "1" then RG.Anunciar(true) end
		return true
	elseif tipo == "W" then
		if texto == "3W|-" then alPunto(completo) return true end
		local map, x, y, f, label = texto:match("^3W|(%d+)|([%d%.]+)|([%d%.]+)|(e?)|(.*)$")
		map, x, y = tonumber(map), tonumber(x), tonumber(y)
		if not (map and x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100) then return false end
		alPunto(completo, map, x, y, f == "e" and "e" or nil, label)
		return true
	elseif tipo == "P" then
		local destino, cuerpo = texto:match("^3P|([^|]*)|([%d,]*)$")
		if not destino then return false end
		alPedido(completo, m and m.corto or completo, destino, cuerpo)
		return true
	end
	return false
end

local function alAddon(_, prefijo, texto, canal, remitente)
	if secreto(prefijo) or secreto(canal) then return end
	if prefijo ~= PREFIJO or canal ~= "PARTY" then return end
	RG.AlMensaje(texto, remitente)
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

-- Para el banco.
function RG.Reiniciar()
	sig, seguidores, ultimo, pedidas, porCompartir, ultimoW, cerradas = nil, {}, {}, {}, {}, nil, {}
	delJuego, pedidoChat, porCompartirme = {}, {}, {} -- (1.7.7)
	olvidarRespuestas()
	N.Quitar("rutas.rutaGrupo")
end

AlfaNucleo.PorPrefijo(PREFIJO, alAddon)
N.Escuchar("WAYPOINT_CHANGED", anunciarLuego)
N.Evento("GROUP_ROSTER_UPDATE", function()
	olvidarRespuestas() -- (1.7.7: party1 ya puede ser otra persona)
	buscarLuego()
	-- Fuera del grupo (o ya en banda), todo se deja.
	if not activo() then
		seguidores = {}
		if sig then RG.Dejar(true) end
		return
	end
	for nombre in pairs(seguidores) do if not miembro(nombre) then seguidores[nombre] = nil end end
end)
N.Evento("PLAYER_REGEN_ENABLED", function()
	for completo in pairs(porCompartir) do ofrecer(completo) end
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".rutaGrupo" and not on() then
		if sig then RG.Dejar(true) end
		seguidores = {}
	end
end)
-- 1.7.7 (5, 12): lo que lleva tu grupo cambia con su registro, con el tuyo y con la zona.
N.Evento("UNIT_QUEST_LOG_CHANGED", function(_, u)
	if type(u) ~= "string" or secreto(u) or not u:match("^party%d$") then return end
	olvidarRespuestas(u)
	buscarLuego()
end)
N.Evento("QUEST_ACCEPTED", function(_, ...) alAceptar(...) buscarLuego() end)
N.Evento("QUEST_TURNED_IN", buscarLuego)
N.Evento("ZONE_CHANGED_NEW_AREA", buscarLuego)

-- 1.7.7 (18): lo que solo el juego contesta, en /alfa confirmar.
if N.PorProbar then
	-- (uno de los cinco a la vista: necesita tu clic)
	N.PorProbar({ id = "rutas.pidesela", modulo = "rutas", orden = 40, minutos = 3, version = "1.7.7", titulo = L["Pídesela"],
		paso = L["En grupo con alguien que lleva una misión que tú ya puedes tomar: en Mis misiones, «Lo que lleva tu grupo», dale clic."],
		hecho = function()
			local d = N.Datos(M.ID).quienLleva or {}
			if (tonumber(d.compartidas) or 0) > 0 then return "si", format(L["Te compartieron %d de las que pediste."], d.compartidas) end
			return "falta", (tonumber(d.pedidos) or 0) > 0 and format(L["Pediste %d veces y aún no te comparten ninguna."], d.pedidos) or nil
		end })
	-- (callado: la pregunta de control dice si el juego sabe quién de tu grupo lleva tus misiones)
	N.PorProbar({ id = "rutas.quienLleva", modulo = "rutas", orden = 41, callado = true, titulo = L["Quién de tu grupo lleva tus misiones"],
		paso = L["Juega en grupo con alguien que lleve una misión que tú llevas."],
		hecho = function()
			local d = N.Datos(M.ID).quienLleva or {}
			if (tonumber(d.control) or 0) > 0 then return "no", L["El juego dice que sí a todo: Alfa no le hace caso."] end
			if (tonumber(d.si) or 0) > 0 then return "si", format(L["El juego dijo %d veces quién la lleva."], d.si) end
			return "falta"
		end })
end
