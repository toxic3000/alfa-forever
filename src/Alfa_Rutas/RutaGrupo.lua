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

-- que: "ya" (o no se sabe qué pide: se puede probar) | "faltan" (Disp.Faltan)
local function repartir(que)
	local out = {}
	local P = party()
	if not (activo() and P and type(P.Members) == "function") then return out end
	local ok, lista = pcall(P.Members)
	if not (ok and type(lista) == "table") then return out end
	for _, m in ipairs(miembros()) do
		for _, pm in ipairs(lista) do
			if type(pm) == "table" and (pm.name == m.corto or pm.name == m.completo) and type(pm.quests) == "table" then
				local ids = {}
				for qid in pairs(pm.quests) do
					qid = tonumber(qid)
					if qid and teSirve(qid) then
						local e = M.Disp.Faltan(qid)
						if e == "nose" then e = "ya" end
						if e == que then ids[#ids + 1] = qid end
					end
				end
				table.sort(ids)
				if #ids > 0 then out[#out + 1] = { nombre = m.corto, completo = m.completo, ids = ids } end
			end
		end
	end
	return out
end
function RG.QueLleva() return repartir("ya") end
function RG.LeFaltan() return repartir("faltan") end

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

function RG.Pedir(nombre, ids)
	local m = miembro(nombre)
	if not (m and type(ids) == "table" and #ids > 0) then return false end
	local lista = {}
	for i = 1, math.min(#ids, MAX_IDS) do lista[i] = tostring(ids[i]) end
	local ok = mandar("3P|" .. limpio(m.completo) .. "|" .. concat(lista, ","))
	pedidas[m.completo] = true
	if ok then
		M.Aviso(L["Pedírselas"], format(L["Le pediste a %s que te las comparta."], m.corto), { icono = "ic-manada" })
	end
	return ok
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
	if type(texto) ~= "string" or #texto > 255 or secreto(texto) then return false end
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
function RG.Reiniciar() sig, seguidores, ultimo, pedidas, porCompartir, ultimoW, cerradas = nil, {}, {}, {}, {}, nil, {} N.Quitar("rutas.rutaGrupo") end

AlfaNucleo.PorPrefijo(PREFIJO, alAddon)
N.Escuchar("WAYPOINT_CHANGED", anunciarLuego)
N.Evento("GROUP_ROSTER_UPDATE", function()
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
