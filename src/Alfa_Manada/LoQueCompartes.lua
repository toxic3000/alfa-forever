-- Alfa - La Jauría: lo que compartes con la manada y cómo viaja (1.5.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- U58: una tarjeta en los ajustes de La Jauría con todo lo que sale de tu
-- juego hacia otros jugadores que usan Alfa (tu lugar en el mapa, tu versión,
-- tu ficha, tus notas...), cada cosa con a quién le llega, y «Dejar de
-- compartir todo» de un clic (con «Deshacer», N.ConDeshacer).
-- U59: el censo («Lobos con Alfa») y la ficha también comparten: aquí y en el
-- asistente se dice, aunque no dejes que te vean en el mapa.
-- U60: cómo funciona la Red: por dónde va ahora (el canal oculto de tu
-- facción, tu hermandad o nada) y el último mensaje que salió y que llegó.
--
--   Lq.LISTA = { { ruta, que, a, requiere? }, ... }   (solo las rutas que existen salen)
--   Lq.Prendidas() -> { entrada, ... }      lo que ahora sale de tu juego
--   Lq.Texto() -> texto                     «Ahora compartes: …» o «No compartes nada…»
--   Lq.DejarTodo() -> cuántos ajustes cambió (con «Deshacer»)
--   Lq.TextoRed() -> texto                  la vía y los últimos mensajes
-- Comando: /alfa manada compartes (lo mismo, en tu chat).

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local U, ID = M.U, M.ID

local type, ipairs, pcall, tonumber, format = type, ipairs, pcall, tonumber, string.format
local concat = table.concat

local Lq = {}
M.LoQueCompartes = Lq

-- Lo que comparte cada ajuste (y a quién). `requiere`: solo sale con ese otro prendido.
Lq.LISTA = {
	{ ruta = "manada.compartir", que = L["dónde anda tu personaje (zona, punto en el mapa, nivel y clase)"], a = L["La manada [a quién]"] },
	{ ruta = "manada.cazarJuntos", que = L["qué misiones llevas (solo cuáles son)"], a = L["La manada [a quién]"], requiere = "manada.compartir" },
	-- 1.7.0 (G3): la respuesta a «¿quién hace esta misión?» (Buscador.lua), por susurro a quien preguntó.
	{ ruta = "manada.cazarJuntos", que = L["tu avance, tu nivel, tu zona y tu idioma en una misión, solo si alguien pregunta quién la hace"], a = L["La manada [a quién]"], requiere = "manada.compartir" },
	{ ruta = "manada.censo", que = L["tu versión de Alfa (y tu nivel y tu zona si te dejas ver)"], a = L["Tu hermandad [a quién]"] },
	{ ruta = "manada.ficha", que = L["tu ficha (nivel, oficios y lo que fabricas) cuando te la piden"], a = L["Tu hermandad y tu grupo [a quién]"] },
	{ ruta = "manada.notasCompartir", que = L["tus notas del mapa"], a = L["Tu hermandad [a quién]"], requiere = "manada.notas" },
	{ ruta = "manada.spotsCompartir", que = L["tus lugares para farmear"], a = L["Tu hermandad [a quién]"] },
	-- 1.5.7 (P4): estos cuatro son una sola decisión (Hermandad.lua): juntos, una sola frase.
	{ ruta = "manada.logrosCompartir", que = L["tus logros (el 60, tu montura, tus raros)"], a = L["Tu hermandad [a quién]"], hermandad = true },
	{ ruta = "manada.semanaCompartir", que = L["tu semana (misiones, raros, mazmorras y niveles)"], a = L["Tu hermandad [a quién]"], hermandad = true },
	{ ruta = "manada.botinCompartir", que = L["tu clase y tu nivel, para repartir el botín"], a = L["Tu hermandad [a quién]"], hermandad = true },
	{ ruta = "manada.quienTiene", que = L["cuántos llevas de un objeto, solo si te preguntan"], a = L["Tu hermandad [a quién]"], hermandad = true },
	{ ruta = "manada.aprendeCompartir", que = L["lo que Alfa aprende de Forever (misiones, PNJ, vuelos), nunca tu nombre"], a = L["Tu hermandad [a quién]"] },
	{ ruta = "manada.ignoradosCompartir", que = L["a quién ignoras"], a = L["Tu hermandad [a quién]"] },
	{ ruta = "lya.manada", que = L["el saludo de tu Lya a las de tu grupo"], a = L["Tu grupo [a quién]"] },
	{ ruta = "mazmorras.salasManada", que = L["en qué sala de la mazmorra vas"], a = L["Tu grupo [a quién]"] },
	{ ruta = "party.chat", que = L["tus avisos de misiones en el chat"], a = L["Tu grupo [a quién]"] },
}

local function existe(ruta)
	if N.AjusteDeFabrica and N.AjusteDeFabrica(ruta) ~= nil then return true end
	return N.Ajuste(ruta) ~= nil
end

function Lq.Prendidas()
	local out = {}
	for _, e in ipairs(Lq.LISTA) do
		if existe(e.ruta) and N.Ajuste(e.ruta) == true and (not e.requiere or N.Ajuste(e.requiere) == true) then
			out[#out + 1] = e
		end
	end
	return out
end

-- «Ahora compartes con tu hermandad: tu versión de Alfa y tu ficha…», una línea por destinatario.
function Lq.Texto()
	local p = Lq.Prendidas()
	if #p == 0 then return L["No compartes nada con la manada: nada de tu juego sale hacia otros jugadores."] end
	local orden, por = {}, {}
	-- 1.5.7 (P4): con los cuatro de «Compartir con mi hermandad» prendidos, una sola frase.
	local nh = 0
	for _, e in ipairs(p) do if e.hermandad then nh = nh + 1 end end
	local juntos = nh == 4
	for _, e in ipairs(p) do
		if not por[e.a] then por[e.a] = {} orden[#orden + 1] = e.a end
		local l = por[e.a]
		if not (juntos and e.hermandad) then
			l[#l + 1] = e.que
		elseif not por[e.a].hermandad then
			por[e.a].hermandad = true
			l[#l + 1] = L["tu clase y nivel, tu semana y tus logros, y cuántos llevas de un objeto si te preguntan (nunca dónde estás)"]
		end
	end
	local lineas = {}
	for _, a in ipairs(orden) do
		lineas[#lineas + 1] = format(L["%s: %s. [compartes]"], a, concat(por[a], "; "))
	end
	return concat(lineas, "\n")
end

function Lq.DejarTodo()
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("manada.dejarTodo", Lq.DejarTodo)
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		return 0
	end
	local p = Lq.Prendidas()
	if #p == 0 then return 0 end
	local hecho = function()
		for _, e in ipairs(p) do N.PonerAjuste(e.ruta, false) end
		N.Datos(ID).preguntado = true
	end
	local n = 0
	if N.ConDeshacer then
		local _, c = N.ConDeshacer({ titulo = L["Dejaste de compartir"], icono = "ic-manada",
			texto = L["Nada de tu juego sale hacia la manada. Lo vuelves a prender cuando quieras en La Jauría."] }, hecho)
		n = c or 0
	else
		hecho()
		n = #p
	end
	if N.Emitir then N.Emitir("ALFA_MANADA_COMPARTE") end
	return n
end

-- U60: la vía y los últimos mensajes.
local function hace(t)
	if type(t) ~= "number" then return nil end
	return U.Hace(U.Ahora() - t)
end
local CANALES = { GUILD = L["hermandad [vía]"], PARTY = L["grupo [vía]"], RAID = L["banda [vía]"], WHISPER = L["susurro [vía]"], CHANNEL = L["canal oculto [vía]"] }

function Lq.TextoRed()
	local R = M.Red
	local partes = { L["La Red de Alfa son mensajes entre addons: no salen en el chat ni los ve quien no usa Alfa. Lo de la manada va por un canal oculto de tu facción; lo de tu hermandad y tu grupo, por su canal del juego; nada sale dentro de mazmorras."] }
	local via, porque = R.Via()
	if via == "canal" then
		local C = M.Canal
		local nombre = C and C.NOMBRE ~= "" and C.NOMBRE or nil
		partes[#partes + 1] = nombre and format(L["Ahora va por el canal oculto «%s»."], nombre) or L["Ahora va por el canal oculto de Alfa."]
	elseif via == "hermandad" then
		partes[#partes + 1] = L["Ahora va por tu hermandad (el canal oculto no está disponible)."]
	elseif porque == "entrando" then
		partes[#partes + 1] = L["Ahora Alfa está entrando a su canal oculto."]
	else
		partes[#partes + 1] = L["Ahora no hay por dónde: sin hermandad ni canal, solo tu grupo."]
	end
	local d = R.diag or {}
	local sale = hace(d.ultimoEn)
	if sale then
		partes[#partes + 1] = format(L["El último que salió: %s (%s)."], sale, (CANALES[d.por or ""] or L["la manada [vía]"]))
	else
		partes[#partes + 1] = L["Todavía no sale nada en esta sesión."]
	end
	local llega = hace(d.recibidoEn)
	if llega then
		partes[#partes + 1] = format(L["El último que llegó: %s (%s)."], llega, (CANALES[d.recibidoPor or ""] or L["la manada [vía]"]))
	else
		partes[#partes + 1] = L["Todavía no llega nada en esta sesión."]
	end
	partes[#partes + 1] = format(L["En esta sesión: %d enviados y %d recibidos."], tonumber(d.enviados) or 0, tonumber(d.recibidos) or 0)
	return concat(partes, " ")
end

AlfaManada = type(AlfaManada) == "table" and AlfaManada or {}
AlfaManada.LoQueCompartes = function() return Lq.Prendidas() end
AlfaManada.DejarDeCompartir = function() return Lq.DejarTodo() end
