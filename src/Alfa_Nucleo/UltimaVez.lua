-- Alfa - Núcleo: «La última vez…» (1.3.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic (mejora 9): al entrar, si saliste con cosas pendientes
-- (misiones listas para entregar, una guía a medias, una carta con objetos
-- por vencer), un resumen corto en la tarjeta de Hoy, no como aviso: va a la
-- fila «Mientras entrabas» (N.GuardarAlEntrar, Entrada.lua), con su botón.
--
-- Qué se guarda (por personaje, N.DatosPersonaje("ultimaVez")), al salir del
-- juego (PLAYER_LOGOUT) y al cambiar de mapa (PLAYER_LEAVING_WORLD), sin
-- nada pesado: cuántas misiones de tu registro están listas, el nombre de tu
-- guía y su avance (el motor: Engine.GetGuide / GetProgress) y, si abriste
-- el buzón, cuándo vence la primera carta con objetos o dinero (MAIL_INBOX_UPDATE).
-- Solo al entrar de verdad (no con /reload) y si saliste hace más de 10 min.
--
--   N.UltimaVez.Guardar()            lo anota ahora (el banco lo llama)
--   N.UltimaVez.Resumen([d]) -> titulo, texto, accion | nil
--   N.UltimaVez.AlEntrar()           lo pone en Hoy si hay algo
--   N.UltimaVez.Vuelta() -> { dias = "12 días", zona } | nil    2.0.0: volviste tras 2 días o más sin jugar (sin límite:
--       antes, al mes ya no se contaba nada): el renglón de tu guía en Inicio lo dice (Portada.lua), hasta que la sigues
--       (N.UltimaVez.Volviste()) o avanza sola
-- Ajuste: nucleo.ultimaVez (de fábrica, prendido).

local _, N = ...
local K = N.Kit
local L = K and K.L or N.Textos(N.EN)

local type, pcall, tonumber, rawget, format = type, pcall, tonumber, rawget, string.format
local floor, concat = math.floor, table.concat

local U = {}
N.UltimaVez = U

local MIN_FUERA = 600        -- s fuera del juego para que valga contarlo
local CARTA_DIAS = 3         -- días: una carta que vence antes, se cuenta
local VUELTA = 2 * 86400     -- 2.0.0: tras estos días fuera, tu guía en Inicio dice dónde quedaste (U.Vuelta)

if N.Fabrica then N.Fabrica("nucleo", { ultimaVez = true }) end

local function reloj() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function datos() return N.DatosPersonaje("ultimaVez") end
-- (1.3.8 revisión) Todos los valores (GetInboxHeaderInfo da más de tres:
-- sin ellos, la carta por vencer nunca se anotaba).
local function devolver(ok, ...)
	if not ok then return nil end
	return ...
end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	return devolver(pcall(fn, ...))
end
local function num(v) if N.Secreto(v) then return nil end return tonumber(v) end
local function texto(v) if type(v) ~= "string" or N.Secreto(v) or v == "" then return nil end return v end

-- Cuántas misiones de tu registro están listas para entregar, y cuántos renglones tiene el registro.
local function listas()
	local Q = C_QuestLog
	if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo and Q.ReadyForTurnIn) then return 0, 0 end
	local n = 0
	local renglones = num(llamar(Q.GetNumQuestLogEntries)) or 0
	for i = 1, renglones do
		local info = llamar(Q.GetInfo, i)
		if type(info) == "table" and not N.Si(info.isHeader) then
			local q = num(info.questID)
			if q and N.Si(llamar(Q.ReadyForTurnIn, q)) then n = n + 1 end
		end
	end
	return n, renglones
end

-- 1.7.1 (P3): al salir el juego puede dar ya el registro vacío (con tu dinero y tus oficios lo hace): se
-- queda lo último leído jugando.
local leidas, leidaZona
local function zona() return texto(llamar(rawget(_G, "GetRealZoneText"))) end
function U.LeerListas() leidas, leidaZona = listas(), zona() or leidaZona end

-- Tu guía y su avance: nombre, hechos, total | nil.
local function guia()
	-- 1.5.0: del motor de guías propio (N.Guia).
	local G = N.Guia
	local g = G and G.Actual()
	if not g then return nil end
	local nombre = texto(g.titulo)
	local hechos, total = G.Avance()
	if not (nombre and total and total > 0 and hechos) then return nil end
	return nombre, hechos, total
end

function U.Guardar()
	local d = datos()
	d.t = reloj()
	local n, renglones = listas()
	d.listas = renglones == 0 and leidas or n
	d.zona = zona() or leidaZona -- (2.0.0)
	local nombre, hechos, total = guia()
	if nombre and hechos < total then
		d.guia, d.hechos, d.total = nombre, hechos, total
	else
		d.guia, d.hechos, d.total = nil, nil, nil
	end
	return d
end

-- El buzón abierto: la carta con objetos o dinero que vence antes.
local function leerBuzon()
	local n = num(llamar(rawget(_G, "GetInboxNumItems")))
	if not n then return end
	local menor
	for i = 1, n do
		local _, _, _, _, dinero, cobro, dias, objetos = llamar(rawget(_G, "GetInboxHeaderInfo"), i)
		dias, dinero, cobro = num(dias), num(dinero) or 0, num(cobro) or 0
		local conAlgo = (objetos ~= nil and not N.Secreto(objetos) and objetos ~= false and objetos ~= 0) or dinero > 0
		if dias and conAlgo and cobro == 0 and (not menor or dias < menor) then menor = dias end
	end
	datos().carta = menor and (reloj() + floor(menor * 86400)) or nil
end
U.LeerBuzon = leerBuzon

local function dias(seg)
	local d = seg / 86400
	if d >= 2 then return N.Plural(floor(d), L["%d día"], L["%d días"]) end
	if d >= 1 then return L["un día"] end
	return L["menos de un día"]
end

-- -> titulo, texto, accion | nil
function U.Resumen(d)
	d = d or datos()
	local ahora = reloj()
	if not tonumber(d.t) then return nil end
	local partes = {}
	local n = tonumber(d.listas) or 0
	if n > 0 then
		partes[#partes + 1] = N.Plural(n, L["Dejaste %d misión lista para entregar."], L["Dejaste %d misiones listas para entregar."])
	end
	local accion
	-- (2.0.0: de vuelta tras días sin jugar, tu guía ya lo dice en su renglón de Inicio: aquí no se repite)
	if type(d.guia) == "string" and tonumber(d.hechos) and tonumber(d.total) and not U.Vuelta() then
		partes[#partes + 1] = format(L["Tu guía «%s» iba en %d de %d pasos."], d.guia, d.hechos, d.total)
		accion = { texto = L["Seguir mi guía"], alClic = function() N.Abrir("rutas") end }
	end
	local c = tonumber(d.carta)
	if c and c > ahora and c - ahora < CARTA_DIAS * 86400 then
		partes[#partes + 1] = format(L["Una carta con objetos vence en %s."], dias(c - ahora))
	end
	if #partes == 0 then return nil end
	if not accion and n > 0 then accion = { texto = L["Ver mi ruta"], alClic = function() N.Abrir("rutas") end } end
	return L["La última vez…"], concat(partes, "\n"), accion
end

-- De vuelta tras días sin jugar. Se arma al entrar, antes de que Guardar pise lo de la vez pasada; vive en la sesión.
local vuelta
function U.Volviste() vuelta = nil end
function U.Vuelta()
	if vuelta then
		local nombre, hechos = guia()
		-- (la guía avanzó, o sigues otra: ya estás jugando)
		if nombre and (nombre ~= vuelta.guia or hechos > (vuelta.hechos or hechos)) then vuelta = nil end
	end
	return vuelta
end

function U.AlEntrar()
	if N.Ajuste and N.Ajuste("nucleo.ultimaVez") == false then return false end
	local d = datos()
	if not tonumber(d.t) or reloj() - d.t < MIN_FUERA then return false end
	-- (sin una guía a medias al salir no hay nada que retomar: la que elijas ahora es nueva)
	vuelta = texto(d.guia) and reloj() - d.t >= VUELTA and { dias = dias(reloj() - d.t), zona = texto(d.zona), guia = texto(d.guia), hechos = num(d.hechos) } or nil
	local titulo, txt, accion = U.Resumen(d)
	if not titulo or not N.GuardarAlEntrar then return false end
	N.GuardarAlEntrar({ id = "ultimaVez", titulo = titulo, texto = txt, icono = "ic-reloj", accion = accion, origen = "ultimaVez" })
	return true
end

if N.Evento then
	local entro = false
	N.Evento("PLAYER_ENTERING_WORLD", function(_, esLogin, esRecarga)
		if entro then return end
		entro = true
		if esLogin == true and esRecarga ~= true then pcall(U.AlEntrar) end
	end)
	N.Evento("PLAYER_LOGOUT", function() pcall(U.Guardar) end)
	N.Evento("PLAYER_LEAVING_WORLD", function() pcall(U.Guardar) end)
	N.Evento("MAIL_INBOX_UPDATE", function() pcall(leerBuzon) end)
	N.Evento("QUEST_LOG_UPDATE", function()
		if N.UnaSiNo then N.UnaSiNo("nucleo.ultimaVez.listas", 3, U.LeerListas, { fueraDeCombate = true }) end
	end)
end
