-- Alfa - Mundo: los tramos que la flecha rodea, en el mapa (1.8.6). toxic3000 / La Jauría. GPL-3.0.
--
-- 1.8.6 (M1, M2, M7): cuando te atoras o caes siguiendo la flecha, Atorado.lua (motor/Alfa/Viaje) cierra las celdas de
-- ese tramo 30 min y busca otro camino. Eso no se veía: la flecha rodeaba y no sabías por qué (17 cierres en las
-- sesiones de Toxic). Aquí solo se LEE lo cerrado (Senderos.CerradasDe / Centro, nunca se cambia) y se junta en pocos
-- puntos (las celdas a menos de Ce.JUNTAS yd son uno) en la capa «mundo.cerrados» de N.Pines: mapa del juego, mapa
-- de Alfa y minimapa (lo de cerca). Cada punto dice cuánto falta para que se abra solo y un clic dice «ya puedo
-- pasar» (la flecha vuelve a usar esos tramos en su próxima búsqueda). Va con «Tu camino de hoy» (mundo.rastro): es
-- parte de por dónde fuiste. Nada en pelea; sin nada cerrado no hay capa ni trabajo.
--   Ce.Puntos() -> { { c, x, y, n, hasta }, ... }   lo cerrado ahora, junto
--   Ce.Actualizar() -> cuántos puntos hay            Ce.Reabrir() -> cuántas celdas se abrieron
--   Ce.Restante(p) -> segundos que faltan             (el banco: Ce.CAPA, Ce.Capa())

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local K = N.Kit

local type, pairs, ipairs, pcall, floor, max = type, pairs, ipairs, pcall, math.floor, math.max
local format = string.format

local Ce = {}
M.Cerrados = Ce

Ce.CAPA = "mundo.cerrados"
Ce.JUNTAS = 40          -- yd: las celdas cerradas así de cerca son un solo punto
Ce.MAPAS = { 0, 1, 2991 } -- los mapas a pie (Este, Kalimdor, Zephras)
Ce.CADA = 5             -- s entre miradas (nada en pelea)

local function prendido() return N.Ajuste("mundo.rastro") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- Lo de Senderos, solo leído: la tabla del motor está en su ámbito privado (V._p).
local function senderos()
	local V = N.Viaje
	local P = V and type(V) == "table" and V._p
	local Se = P and P.Senderos
	if type(Se) ~= "table" or type(Se.CerradasDe) ~= "function" or type(Se.Centro) ~= "function" then return nil end
	return Se, P
end

local function ahoraViaje()
	local _, P = senderos()
	if P and type(P.Ahora) == "function" then return P.Ahora() end
	return GetTime and GetTime() or 0
end

local function numero(v)
	if N.Secreto and N.Secreto(v) then return nil end
	return type(v) == "number" and v or nil
end

-- Lo cerrado ahora, junto -> { { c, x, y, n, hasta } }  (x norte y oeste, en yardas del mundo)
function Ce.Puntos()
	local Se = senderos()
	if not Se then return {} end
	local out = {}
	for _, mapa in ipairs(Ce.MAPAS) do
		local ok, cerr = pcall(Se.CerradasDe, mapa)
		if ok and type(cerr) == "table" then
			-- (las claves van en orden: el mismo mapa da siempre los mismos puntos)
			local claves = {}
			for k in pairs(cerr) do claves[#claves + 1] = k end
			table.sort(claves)
			for _, k in ipairs(claves) do
				local R, C = floor(k / 4096), k % 4096
				local okc, x, y = pcall(Se.Centro, R, C)
				x, y = okc and numero(x), okc and numero(y)
				if x and y then
					local g
					for _, o in ipairs(out) do
						if o.c == mapa and (o.x - x) ^ 2 + (o.y - y) ^ 2 <= Ce.JUNTAS ^ 2 then g = o break end
					end
					if g then
						g.x, g.y, g.n = (g.x * g.n + x) / (g.n + 1), (g.y * g.n + y) / (g.n + 1), g.n + 1
						g.hasta = max(g.hasta, cerr[k])
					else
						out[#out + 1] = { c = mapa, x = x, y = y, n = 1, hasta = cerr[k] }
					end
				end
			end
		end
	end
	return out
end

function Ce.Restante(p) return max(0, (type(p) == "table" and tonumber(p.hasta) or 0) - ahoraViaje()) end

-- Ya puedo pasar: todo lo cerrado vuelve a servir -> cuántas celdas se abrieron
function Ce.Reabrir()
	local Se = senderos()
	if not (Se and type(Se.Cierres) == "function" and type(Se.OlvidarCierres) == "function") then return 0 end
	local n = Se.Cierres() or 0
	Se.OlvidarCierres()
	-- (2.0.0: también lo que se recuerda de un día para otro: Viaje/Recuerda.lua)
	if N.Viaje.OlvidarAtoros then N.Viaje.OlvidarAtoros() end
	Ce.Actualizar()
	return n
end

local firma = ""
function Ce.Capa() return N.Pines and N.Pines.Lista and N.Pines.Lista(Ce.CAPA) or nil end

local function tip(p)
	return function(t)
		local mins = max(1, floor(Ce.Restante(p) / 60 + 0.5))
		t:SetText(L["Aquí te atoraste"], 1, 0.82, 0.3)
		-- (2.0.0: lo que ya te atoró en dos días distintos queda cerrado toda la sesión)
		t:AddLine(mins > 60 and L["Ya te pasó en dos días distintos: la flecha lo rodea."] or format(L["La flecha lo rodea %d min más."], mins), 0.9, 0.9, 0.9, true)
		t:AddLine(L["Clic: ya puedo pasar, que la flecha lo use otra vez."], 0.6, 0.6, 0.6, true)
	end
end

-- 1.9.0 (textos, 8): el naranja de «alto» ya no es un valor fijo: es el color de aviso del Kit (con «Colores para daltonismo», el
-- amarillo de Okabe e Ito). El punto además lleva su ícono de alto: el color no es lo único que dice «cerrado».
local function colorAviso()
	local ok, r, g, b = pcall(K.Color, "warning")
	if ok and type(r) == "number" then return r, g, b end
	return 1, 0.62, 0.2
end
Ce.ColorAviso = colorAviso

-- Pone (o quita) la capa; solo si cambió algo. -> cuántos puntos hay
function Ce.Actualizar()
	local Pn = N.Pines
	if not (Pn and Pn.Capa) then return 0 end
	if enCombate() then return #(Ce.Capa() or {}) end -- (en pelea no se toca lo que ya está)
	local lista = prendido() and Ce.Puntos() or {}
	local f = {}
	for _, p in ipairs(lista) do f[#f + 1] = format("%d:%d:%d:%d:%d", p.c, floor(p.x), floor(p.y), p.n, floor(p.hasta / 30)) end
	-- (1.9.0, textos: el color sigue «Colores para daltonismo»; cambiarlo vuelve a pintar los puntos)
	local nueva = table.concat(f, "|") .. (K and K.Daltonico and K.Daltonico() and "|d" or "")
	if nueva == firma then return #lista end
	firma = nueva
	if #lista == 0 then
		if Pn.Limpiar then Pn.Limpiar(Ce.CAPA) end
		return 0
	end
	local pines = {}
	local cr, cg, cb = colorAviso()
	for _, p in ipairs(lista) do
		pines[#pines + 1] = { c = p.c, wx = p.x, wy = p.y, icon = "map:stop", medal = false, size = 12,
			color = { cr, cg, cb, 0.9 }, priority = 1, tooltip = tip(p),
			onClick = function(boton)
				if boton ~= "LeftButton" then return end
				if Ce.Reabrir() > 0 then
					K.Aviso({ id = "mundo.cerrados", titulo = L["Tramos abiertos"], texto = L["La flecha vuelve a usar esos tramos."],
						icono = "ic-flecha", tono = "acento", duracion = 5, prioridad = "util", caduca = 30 })
				end
			end }
	end
	-- Mapa del juego y de Alfa desde la zona; en el minimapa, lo de cerca (Pines.lua lo recorta solo).
	Pn.Capa(Ce.CAPA, pines, { mundo = true, minimapa = true, tipoMinimo = 3 })
	return #lista
end

N.Cada("mundo.cerrados", Ce.CADA, function() Ce.Actualizar() end)
N.Escuchar("SETTING_CHANGED", function(path)
	if path == "mundo.rastro" or path == "nucleo.daltonico" or path == "" or path == "mundo" then firma = "?" Ce.Actualizar() end
end)
-- (para el banco: olvida lo publicado)
function Ce.Olvidar() firma = "" if N.Pines and N.Pines.Limpiar then N.Pines.Limpiar(Ce.CAPA) end end
