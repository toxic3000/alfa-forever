-- Alfa - Mazmorras: las salas que aprende la manada (1.4.5, plan 1.4.4 mejora 10).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Dentro de las mazmorras el juego casi nunca da tu posición: Alfa sabe «estás
-- por aquí» por la sala en la que estás (GetSubZoneText), y el lugar de cada
-- sala se aprende al pelear con un jefe (Brujula.lua). Con esto, lo que cada
-- lobo de tu hermandad aprende sirve para todos desde su primera visita.
--
-- Opcional y APAGADO de fábrica (ajuste mazmorras.salasManada, en Ajustes >
-- Mazmorras). Quien no lo prende no envía ni guarda nada de nadie.
-- Va por la Red de La Jauría (AlfaManada.Red, tipo "s", solo por la
-- hermandad: nunca canales públicos ni susurros) y nunca dentro de una
-- instancia (la Red no envía ahí): lo aprendido espera a que salgas.
--   1s|<idioma>|<mapa>|<x>|<y>|<sala>      x, y en milésimas (0-1000)
-- Solo se mandan las salas que aprendiste TÚ (nunca se reenvía lo de otro).
-- Lo que llega se valida entero antes de guardarse:
--   * mismo idioma del cliente (el nombre de la sala viene en su idioma);
--   * el mapa es un número y el juego dice que es el plano de una mazmorra;
--   * x, y solo dígitos y dentro del plano; la sala, texto corto sin códigos
--     (ni «|», ni saltos de línea, ni caracteres de control);
--   * como mucho TOPE_LOBO salas por lobo y por sesión, TOPE_SALAS por mapa
--     y TOPE_MAPAS mapas;
--   * la sala propia siempre gana; si dos lobos dicen lugares lejanos para la
--     misma sala, gana la que más lobos dicen (cada lobo cuenta una vez).
-- Se guarda en la cuenta: AlfaNucleoDB.mazmorras.salasManada[mapa][sala] =
-- { x, y, n (lobos que coinciden), contra (lobos que dicen otro lugar), t }.
--   Sm.Lugar(mapa, sala) -> x, y | nil ; Sm.Activo() ; Sm.AlMensaje(...) ;
--   Sm.Pendientes() ; Sm.Enviar() ; Sm.Texto(mapa, sala, x, y)

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local D = M.D

local type, ipairs, pairs, pcall, tonumber, tostring, format, floor = type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.floor

local Sm = {}
M.SalasManada = Sm

Sm.TIPO = "s"
Sm.TOPE_SALAS = 40
Sm.TOPE_MAPAS = 120
Sm.TOPE_LOBO = 30      -- salas que se aceptan de un mismo lobo por sesión
Sm.TOPE_ENVIO = 12     -- salas que salen al dejar una mazmorra
Sm.LARGO_SALA = 48     -- bytes
Sm.CERCA = 0.08        -- dos lugares de la misma sala «coinciden» si están así de cerca

local DUNGEON = 4
do
	local E = Enum and Enum.UIMapType
	local d = type(E) == "table" and tonumber(rawget(E, "Dungeon")) or nil
	if d and d > 0 then DUNGEON = d end
end

function Sm.Activo() return N.Get(D.ID or "mazmorras", "salasManada") == true end

local function red()
	local Ma = rawget(_G, "AlfaManada")
	local R = type(Ma) == "table" and rawget(Ma, "Red")
	if type(R) == "table" and type(R.EnviarHermandad) == "function" and type(R.Escuchar) == "function" then return R end
	return nil
end

local function idioma()
	local f = rawget(_G, "GetLocale")
	if type(f) == "function" then
		local ok, l = pcall(f)
		if ok and type(l) == "string" and l:match("^%a%a%a%a$") then return l end
	end
	return "esMX"
end

local function guardadas()
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.salasManada) ~= "table" then d.salasManada = {} end
	return d.salasManada
end

---------------------------------------------------------------------------
-- Validar
---------------------------------------------------------------------------
-- Un nombre de sala que se puede guardar y mostrar: texto corto, sin códigos.
function Sm.SalaValida(s)
	if type(s) ~= "string" or s == "" or #s > Sm.LARGO_SALA then return false end
	if N.Secreto and N.Secreto(s) then return false end
	-- (no %c: según el cliente, cuenta letras con acento como «control»)
	if s:find("[%z\001-\031\127|\\]") then return false end
	if s:match("^%s") or s:match("%s$") then return false end
	return true
end

function Sm.EsMazmorra(mapa)
	local C = rawget(_G, "C_Map")
	if not (type(C) == "table" and type(C.GetMapInfo) == "function") then return false end
	local ok, info = pcall(C.GetMapInfo, mapa)
	if not ok or type(info) ~= "table" then return false end
	return N.LeerNumero(info.mapType) == DUNGEON
end

local function milesimas(s)
	if type(s) ~= "string" or not s:match("^%d%d?%d?%d?$") then return nil end
	local n = tonumber(s)
	if not n or n < 0 or n > 1000 then return nil end
	return n / 1000
end

---------------------------------------------------------------------------
-- Lo que se sabe (las tuyas siempre ganan: Bj.LugarSala las pide antes)
---------------------------------------------------------------------------
function Sm.Lugar(mapa, sala)
	if not Sm.Activo() or type(mapa) ~= "number" or type(sala) ~= "string" then return nil end
	local m = guardadas()[mapa]
	local p = type(m) == "table" and m[sala]
	if type(p) ~= "table" then return nil end
	local x, y = tonumber(p.x), tonumber(p.y)
	if not (x and y) then return nil end
	return x, y
end

-- Guarda lo que dijo un lobo -> true si quedó (nuevo, más votos o reemplazo).
local votos = {} -- "mapa|sala" -> { [clave] = true }: cada lobo cuenta una vez
function Sm.Anotar(clave, mapa, sala, x, y)
	local g = guardadas()
	local m = g[mapa]
	if type(m) ~= "table" then
		local n = 0
		for _ in pairs(g) do n = n + 1 end
		if n >= Sm.TOPE_MAPAS then return false end
		m = {}
		g[mapa] = m
	end
	local p = m[sala]
	local llave = mapa .. "|" .. sala
	local ya = votos[llave] or {}
	votos[llave] = ya
	if ya[clave] then return false end
	ya[clave] = true
	local t = D.Ahora() -- 1.5.0 (C48): la hora del servidor, la misma para toda la hermandad
	if type(p) ~= "table" then
		local n = 0
		for _ in pairs(m) do n = n + 1 end
		if n >= Sm.TOPE_SALAS then return false end
		m[sala] = { x = x, y = y, n = 1, contra = 0, t = t }
		return true
	end
	local dx, dy = (tonumber(p.x) or 0) - x, (tonumber(p.y) or 0) - y
	if dx * dx + dy * dy <= Sm.CERCA * Sm.CERCA then
		p.n, p.t = (tonumber(p.n) or 1) + 1, t
		return true
	end
	-- Otro lugar: si ya son más los que lo dicen distinto, se cambia.
	p.contra = (tonumber(p.contra) or 0) + 1
	if p.contra > (tonumber(p.n) or 1) then
		m[sala] = { x = x, y = y, n = 1, contra = 0, t = t }
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- Llega un mensaje: fn(clave, remitente, campos, canal)
---------------------------------------------------------------------------
local porLobo = {} -- clave -> salas aceptadas en esta sesión
Sm.diag = { recibidas = 0, guardadas = 0, malas = 0 }

function Sm.AlMensaje(clave, _, campos, canal)
	if not Sm.Activo() then return false end
	if canal ~= "GUILD" or type(clave) ~= "string" or type(campos) ~= "table" then return false end
	Sm.diag.recibidas = Sm.diag.recibidas + 1
	local function malo() Sm.diag.malas = Sm.diag.malas + 1 return false end
	local loc, smapa, sx, sy, sala = campos[1], campos[2], campos[3], campos[4], campos[5]
	if loc ~= idioma() then return false end
	if type(smapa) ~= "string" or not smapa:match("^%d%d?%d?%d?%d?%d?$") then return malo() end
	local mapa = tonumber(smapa)
	if not mapa or mapa < 1 or mapa > 100000 then return malo() end
	local x, y = milesimas(sx), milesimas(sy)
	if not (x and y) or (x == 0 and y == 0) then return malo() end
	if not Sm.SalaValida(sala) then return malo() end
	if not Sm.EsMazmorra(mapa) then return malo() end
	-- Lo tuyo manda: una sala que ya conoces no se toca.
	local Bj = M.Brujula
	local d = N.Datos(D.ID or "mazmorras")
	local mias = type(d.salas) == "table" and d.salas[mapa]
	if type(mias) == "table" and mias[sala] then return false end
	if (porLobo[clave] or 0) >= Sm.TOPE_LOBO then return false end
	porLobo[clave] = (porLobo[clave] or 0) + 1
	local ok = Sm.Anotar(clave, mapa, sala, x, y)
	if ok then
		Sm.diag.guardadas = Sm.diag.guardadas + 1
		if Bj and Bj.OlvidarPines then Bj.OlvidarPines() end
	end
	return ok
end

---------------------------------------------------------------------------
-- Lo que aprendes tú sale al dejar la mazmorra
---------------------------------------------------------------------------
local pendientes, orden = {}, {}

function Sm.Texto(mapa, sala, x, y)
	return format("%s|%d|%d|%d|%s", idioma(), mapa, floor(x * 1000 + 0.5), floor(y * 1000 + 0.5), sala)
end

function Sm.AlAprender(mapa, sala, x, y)
	if not Sm.Activo() or type(mapa) ~= "number" or not Sm.SalaValida(sala) then return false end
	if type(x) ~= "number" or type(y) ~= "number" then return false end
	local llave = mapa .. "|" .. sala
	if not pendientes[llave] then orden[#orden + 1] = llave end
	pendientes[llave] = { mapa = mapa, sala = sala, x = x, y = y }
	return true
end

function Sm.Pendientes() return #orden end

local function enInstancia()
	if not IsInInstance then return false end
	local ok, si = pcall(IsInInstance)
	-- Un secreto cuenta como «dentro»: nada se manda (no se compara el secreto).
	if ok and issecretvalue and issecretvalue(si) then return true end
	return ok and si == true
end

-- -> cuántas salieron
function Sm.Enviar()
	if not Sm.Activo() then pendientes, orden = {}, {} return 0 end
	if #orden == 0 or enInstancia() then return 0 end
	local R = red()
	if not R then return 0 end
	local n = 0
	while #orden > 0 and n < Sm.TOPE_ENVIO do
		local llave = table.remove(orden, 1)
		local p = pendientes[llave]
		pendientes[llave] = nil
		if p then
			local ok, si = pcall(R.EnviarHermandad, "mazmorras.sala:" .. llave, Sm.TIPO, Sm.Texto(p.mapa, p.sala, p.x, p.y))
			if ok and si then n = n + 1 end
		end
	end
	return n
end

function Sm.Olvidar() pendientes, orden, porLobo, votos = {}, {}, {}, {} end

---------------------------------------------------------------------------
-- Escuchar y enviar
---------------------------------------------------------------------------
local escuchando = false
function Sm.Escuchar()
	if escuchando then return true end
	local R = red()
	if not R then return false end
	local ok, si = pcall(R.Escuchar, Sm.TIPO, Sm.AlMensaje, true)
	escuchando = ok and si and true or false
	return escuchando
end

if M.Brujula then M.Brujula.alAprenderSala = Sm.AlAprender end

local oido = CreateFrame("Frame")
oido:RegisterEvent("PLAYER_LOGIN")
oido:RegisterEvent("PLAYER_ENTERING_WORLD")
oido:SetScript("OnEvent", function(_, ev)
	Sm.Escuchar()
	if ev == "PLAYER_ENTERING_WORLD" and Sm.Pendientes() > 0 then
		N.Una("mazmorras.salasManada", 8, function() Sm.Enviar() end)
	end
end)
