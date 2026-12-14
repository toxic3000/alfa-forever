-- Alfa - Curación: cada quien su tono dentro de su clase (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.7.7 (frente G, pedido de Toxic: «se ven muy parecidos; con 20 personas
-- todo se vería igual»). Con «Por clase» el color decía solo la clase: dos
-- cazadores eran el mismo cuadrito. Ahora cada clase tiene cuatro tonos de su
-- color y la llave del tono es la PERSONA:
--   * tú llevas siempre el 1.º de tu clase (el de siempre);
--   * quien entra toma el tono libre más bajo de su clase;
--   * del 5.º de una clase en adelante, el que nadie usa en su columna de banda
--     (su grupo) y, si no, el menos usado;
--   * nadie cambia de tono mientras siga en el grupo (llave UnitGUID); quien
--     sale deja su tono libre y Alfa lo recuerda 30 minutos (si vuelve, le toca
--     el mismo si sigue libre). Nada se guarda en SavedVariables: tras un
--     /reload los tonos se vuelven a repartir en el orden del grupo.
--   * Ruta del secreto: si el GUID llega secreto o vacío (en JcJ puede no
--     llegar: UnitTokenPvPRestrictedForAddOns), la llave es la ficha de la unidad
--     (party2, raid7) mientras el grupo no cambie; si tampoco hay clase legible,
--     el color de hoy (Color.lua, con C_ClassColor y opacidad). Nada secreto se
--     compara ni sirve de llave: issecretvalue (M.Secreto) siempre primero.
-- Solo cambian colores (SetStatusBarColor/SetVertexColor): se puede en combate.
--
-- La tabla M.TONOS la escribe tools/tonos.py (--escribir) y la revisa
-- (--revisar) con las reglas R1-R9 del plan (docs/PLAN-1.7.7.md, frente G):
-- nombre blanco legible, nada chillón, lejos de los rojos de peligro, del gris
-- de Muerto y de los bordes de perjuicio, daltonismo, cada tono más cerca de su
-- clase de hoy que de otra y el 1.º casi igual al color de hoy. Con
-- nucleo.daltonico va la tabla aparte M.TONOS_DALTONICO. La intensidad
-- (apagado/normal/vivo) mueve el croma con la luz fija: el nombre no pierde
-- contraste.
--
--   M.Tonos.De(u, esJugador) -> índice (1..4) | nil      (asigna si hace falta)
--   M.Tonos.Color(clase, i) -> r, g, b  (ya con la intensidad; nil sin clase)
--   M.Tonos.Repartir({ clase, ... }) -> { i, ... }        (prueba y «Así se ven»)
--   M.Tonos.Revisar() -> true si alguien cambió o entró
--   M.Tonos.Olvidar()                                      (banco)
--   M.Tonos.Estado() -> { [llave] = { clase, i, columna, ficha } }, recuerdo (banco)

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID
local secreto = M.Secreto

local T = {}
M.Tonos = T
T.MAX = 4
T.RECUERDO = 1800 -- segundos que se recuerda el tono de quien salió

-- TONOS: generado por tools/tonos.py --escribir (no tocar a mano)
M.TONOS = {
	apagado = {
		WARRIOR = { { 0.471, 0.386, 0.336 }, { 0.409, 0.328, 0.311 }, { 0.338, 0.282, 0.206 }, { 0.388, 0.359, 0.277 } },
		PALADIN = { { 0.482, 0.332, 0.391 }, { 0.557, 0.412, 0.582 }, { 0.594, 0.412, 0.453 }, { 0.725, 0.334, 0.445 } },
		HUNTER = { { 0.402, 0.450, 0.317 }, { 0.378, 0.469, 0.399 }, { 0.183, 0.303, 0.224 }, { 0.274, 0.426, 0.242 } },
		ROGUE = { { 0.540, 0.509, 0.343 }, { 0.612, 0.584, 0.461 }, { 0.634, 0.583, 0.358 }, { 0.574, 0.599, 0.409 } },
		PRIEST = { { 0.590, 0.582, 0.560 }, { 0.558, 0.588, 0.599 }, { 0.525, 0.519, 0.530 }, { 0.580, 0.578, 0.625 } },
		SHAMAN = { { 0.170, 0.281, 0.430 }, { 0.172, 0.245, 0.590 }, { 0.242, 0.392, 0.609 }, { 0.204, 0.318, 0.609 } },
		MAGE = { { 0.292, 0.423, 0.461 }, { 0.212, 0.341, 0.338 }, { 0.308, 0.507, 0.541 }, { 0.307, 0.464, 0.577 } },
		WARLOCK = { { 0.335, 0.338, 0.437 }, { 0.421, 0.337, 0.532 }, { 0.366, 0.195, 0.513 }, { 0.455, 0.442, 0.628 } },
		DRUID = { { 0.423, 0.289, 0.191 }, { 0.582, 0.364, 0.271 }, { 0.466, 0.308, 0.253 }, { 0.399, 0.236, 0.171 } },
	},
	normal = {
		WARRIOR = { { 0.503, 0.377, 0.293 }, { 0.439, 0.318, 0.290 }, { 0.361, 0.277, 0.138 }, { 0.403, 0.358, 0.216 } },
		PALADIN = { { 0.529, 0.306, 0.400 }, { 0.601, 0.381, 0.635 }, { 0.651, 0.383, 0.448 }, { 0.825, 0.230, 0.436 } },
		HUNTER = { { 0.384, 0.459, 0.226 }, { 0.334, 0.480, 0.370 }, { 0.098, 0.316, 0.189 }, { 0.179, 0.445, 0.070 } },
		ROGUE = { { 0.557, 0.510, 0.188 }, { 0.628, 0.584, 0.374 }, { 0.659, 0.584, 0.015 }, { 0.570, 0.607, 0.258 } },
		PRIEST = { { 0.594, 0.582, 0.548 }, { 0.544, 0.591, 0.607 }, { 0.527, 0.518, 0.534 }, { 0.579, 0.576, 0.646 } },
		SHAMAN = { { 0.053, 0.283, 0.490 }, { 0.061, 0.225, 0.694 }, { 0.072, 0.394, 0.694 }, { 0.056, 0.310, 0.707 } },
		MAGE = { { 0.204, 0.434, 0.489 }, { 0.113, 0.352, 0.348 }, { 0.130, 0.523, 0.572 }, { 0.183, 0.473, 0.634 } },
		WARLOCK = { { 0.329, 0.334, 0.477 }, { 0.443, 0.315, 0.597 }, { 0.404, 0.129, 0.596 }, { 0.452, 0.431, 0.698 } },
		DRUID = { { 0.469, 0.271, 0.028 }, { 0.650, 0.330, 0.121 }, { 0.517, 0.285, 0.180 }, { 0.449, 0.209, 0.057 } },
	},
	vivo = {
		WARRIOR = { { 0.520, 0.371, 0.264 }, { 0.455, 0.311, 0.278 }, { 0.373, 0.275, 0.075 }, { 0.410, 0.357, 0.171 } },
		PALADIN = { { 0.554, 0.290, 0.405 }, { 0.624, 0.363, 0.663 }, { 0.682, 0.364, 0.446 }, { 0.857, 0.177, 0.432 } },
		HUNTER = { { 0.373, 0.465, 0.146 }, { 0.305, 0.487, 0.352 }, { 0.000, 0.323, 0.165 }, { 0.080, 0.455, 0.000 } },
		ROGUE = { { 0.566, 0.511, 0.000 }, { 0.637, 0.585, 0.312 }, { 0.673, 0.584, 0.000 }, { 0.568, 0.612, 0.064 } },
		PRIEST = { { 0.597, 0.582, 0.541 }, { 0.536, 0.592, 0.612 }, { 0.528, 0.518, 0.537 }, { 0.578, 0.575, 0.658 } },
		SHAMAN = { { 0.000, 0.285, 0.520 }, { 0.027, 0.222, 0.707 }, { 0.023, 0.394, 0.703 }, { 0.033, 0.310, 0.713 } },
		MAGE = { { 0.124, 0.440, 0.504 }, { 0.000, 0.358, 0.354 }, { 0.000, 0.532, 0.589 }, { 0.000, 0.479, 0.664 } },
		WARLOCK = { { 0.326, 0.332, 0.498 }, { 0.455, 0.301, 0.630 }, { 0.425, 0.066, 0.638 }, { 0.450, 0.425, 0.734 } },
		DRUID = { { 0.492, 0.261, 0.000 }, { 0.680, 0.312, 0.000 }, { 0.543, 0.271, 0.118 }, { 0.475, 0.193, 0.000 } },
	},
}
M.TONOS_DALTONICO = {
	apagado = {
		WARRIOR = { { 0.394, 0.317, 0.267 }, { 0.356, 0.252, 0.236 }, { 0.304, 0.276, 0.192 }, { 0.401, 0.373, 0.298 } },
		PALADIN = { { 0.589, 0.321, 0.399 }, { 0.419, 0.198, 0.369 }, { 0.558, 0.392, 0.552 }, { 0.488, 0.236, 0.338 } },
		HUNTER = { { 0.417, 0.480, 0.386 }, { 0.336, 0.388, 0.339 }, { 0.373, 0.405, 0.234 }, { 0.220, 0.310, 0.263 } },
		ROGUE = { { 0.644, 0.579, 0.369 }, { 0.540, 0.509, 0.329 }, { 0.611, 0.583, 0.470 }, { 0.574, 0.599, 0.409 } },
		PRIEST = { { 0.528, 0.540, 0.520 }, { 0.547, 0.571, 0.587 }, { 0.582, 0.577, 0.635 }, { 0.595, 0.579, 0.581 } },
		SHAMAN = { { 0.227, 0.361, 0.577 }, { 0.204, 0.236, 0.593 }, { 0.194, 0.277, 0.428 }, { 0.232, 0.318, 0.673 } },
		MAGE = { { 0.322, 0.420, 0.437 }, { 0.322, 0.449, 0.521 }, { 0.316, 0.509, 0.511 }, { 0.214, 0.374, 0.358 } },
		WARLOCK = { { 0.365, 0.344, 0.476 }, { 0.451, 0.425, 0.609 }, { 0.351, 0.436, 0.699 }, { 0.552, 0.469, 0.806 } },
		DRUID = { { 0.575, 0.387, 0.321 }, { 0.399, 0.236, 0.171 }, { 0.466, 0.308, 0.253 }, { 0.423, 0.289, 0.191 } },
	},
	normal = {
		WARRIOR = { { 0.423, 0.308, 0.222 }, { 0.391, 0.237, 0.210 }, { 0.317, 0.275, 0.121 }, { 0.414, 0.372, 0.246 } },
		PALADIN = { { 0.664, 0.265, 0.397 }, { 0.475, 0.134, 0.409 }, { 0.608, 0.358, 0.600 }, { 0.554, 0.175, 0.348 } },
		HUNTER = { { 0.391, 0.490, 0.337 }, { 0.312, 0.395, 0.318 }, { 0.364, 0.413, 0.017 }, { 0.169, 0.321, 0.247 } },
		ROGUE = { { 0.674, 0.578, 0.113 }, { 0.558, 0.511, 0.142 }, { 0.625, 0.584, 0.392 }, { 0.570, 0.607, 0.258 } },
		PRIEST = { { 0.523, 0.543, 0.511 }, { 0.535, 0.573, 0.598 }, { 0.582, 0.574, 0.661 }, { 0.602, 0.577, 0.580 } },
		SHAMAN = { { 0.081, 0.361, 0.660 }, { 0.148, 0.211, 0.698 }, { 0.126, 0.277, 0.488 }, { 0.127, 0.302, 0.785 } },
		MAGE = { { 0.267, 0.429, 0.454 }, { 0.238, 0.458, 0.561 }, { 0.157, 0.526, 0.528 }, { 0.060, 0.388, 0.364 } },
		WARLOCK = { { 0.367, 0.335, 0.526 }, { 0.453, 0.412, 0.676 }, { 0.283, 0.430, 0.796 }, { 0.567, 0.438, 0.915 } },
		DRUID = { { 0.636, 0.360, 0.235 }, { 0.449, 0.209, 0.057 }, { 0.517, 0.285, 0.180 }, { 0.469, 0.271, 0.028 } },
	},
	vivo = {
		WARRIOR = { { 0.438, 0.303, 0.192 }, { 0.409, 0.228, 0.194 }, { 0.325, 0.274, 0.049 }, { 0.422, 0.372, 0.209 } },
		PALADIN = { { 0.702, 0.225, 0.396 }, { 0.504, 0.078, 0.430 }, { 0.634, 0.337, 0.625 }, { 0.588, 0.125, 0.354 } },
		HUNTER = { { 0.375, 0.495, 0.304 }, { 0.298, 0.399, 0.305 }, { 0.359, 0.418, 0.000 }, { 0.130, 0.326, 0.237 } },
		ROGUE = { { 0.680, 0.578, 0.000 }, { 0.568, 0.512, 0.000 }, { 0.634, 0.584, 0.338 }, { 0.568, 0.612, 0.064 } },
		PRIEST = { { 0.521, 0.544, 0.506 }, { 0.529, 0.574, 0.604 }, { 0.582, 0.572, 0.675 }, { 0.605, 0.575, 0.579 } },
		SHAMAN = { { 0.000, 0.361, 0.680 }, { 0.104, 0.195, 0.749 }, { 0.060, 0.277, 0.518 }, { 0.114, 0.301, 0.794 } },
		MAGE = { { 0.228, 0.434, 0.463 }, { 0.169, 0.463, 0.583 }, { 0.000, 0.535, 0.538 }, { 0.000, 0.396, 0.367 } },
		WARLOCK = { { 0.369, 0.330, 0.552 }, { 0.454, 0.405, 0.712 }, { 0.233, 0.427, 0.845 }, { 0.576, 0.419, 0.971 } },
		DRUID = { { 0.667, 0.343, 0.163 }, { 0.475, 0.193, 0.000 }, { 0.543, 0.271, 0.118 }, { 0.492, 0.261, 0.000 } },
	},
}
-- /TONOS

local ahora = function() return (GetTime and GetTime()) or 0 end

---------------------------------------------------------------------------
-- El color de un tono
---------------------------------------------------------------------------
local function daltonico()
	local K = N.Kit
	return K and K.Daltonico and K.Daltonico() and true or false
end

function T.Tabla()
	local t = (daltonico() and M.TONOS_DALTONICO) or M.TONOS
	if type(t) ~= "table" then return nil end
	local int = M.IntensidadColor and M.IntensidadColor() or "normal"
	return t[int] or t.normal
end

-- -> r, g, b (ya con la intensidad) | nil
function T.Color(clase, i)
	if type(clase) ~= "string" then return nil end
	local t = T.Tabla()
	local fila = t and t[clase]
	if type(fila) ~= "table" then return nil end
	local c = fila[i or 1] or fila[1]
	if type(c) ~= "table" then return nil end
	return c[1], c[2], c[3]
end

---------------------------------------------------------------------------
-- Quién lleva qué tono
---------------------------------------------------------------------------
local porLlave = {}   -- llave -> { clase, i, columna, ficha = true|nil }
local recuerdo = {}   -- llave (GUID) -> { clase, i, hasta }
local firma = nil     -- cómo era el grupo la última vez (para las llaves de ficha)
local revisadoEn = -1

-- Las unidades del grupo, en su orden (tú primero). -> { { u, columna }, ... }
local function unidades()
	local out = { { "player", nil } }
	local okR, enBanda = pcall(IsInRaid)
	enBanda = okR and not secreto(enBanda) and enBanda == true
	local okN, n = pcall(GetNumGroupMembers)
	if not okN or secreto(n) or type(n) ~= "number" then n = 0 end
	if enBanda then
		for i = 1, math.min(n, 40) do
			local col
			if GetRaidRosterInfo then
				local okI, _, _, sub = pcall(GetRaidRosterInfo, i)
				if okI and not secreto(sub) and type(sub) == "number" then col = sub end
			end
			out[#out + 1] = { "raid" .. i, col }
		end
	else
		for i = 1, math.min(n - 1, 4) do out[#out + 1] = { "party" .. i, nil } end
	end
	return out, enBanda
end

-- -> llave, esFicha | nil (la ficha solo si el GUID no se puede leer)
local function llaveDe(u)
	local ok, g = pcall(UnitGUID, u)
	if ok and not secreto(g) and type(g) == "string" and g ~= "" then return g, false end
	if ok and secreto(g) then T.secretos = (T.secretos or 0) + 1 end
	return "ficha:" .. u, true
end

-- -> clase legible | nil
local function claseDe(u)
	local ok, _, clase = pcall(UnitClass, u)
	if not ok then return nil end
	if secreto(clase) then
		T.secretos = (T.secretos or 0) + 1
		return nil
	end
	if type(clase) == "string" and clase ~= "" then return clase end
	return nil
end

-- El tono para alguien nuevo de `clase` en `columna`, viendo lo que ya se usa.
local function elegir(clase, columna, quiere)
	local usados, enColumna = {}, {}
	for _, e in pairs(porLlave) do
		if e.clase == clase then
			usados[e.i] = (usados[e.i] or 0) + 1
			if columna and e.columna == columna then enColumna[e.i] = true end
		end
	end
	if quiere and not usados[quiere] then return quiere end
	for i = 1, T.MAX do
		if not usados[i] then return i end
	end
	-- Del 5.º en adelante: uno que nadie use en su columna; luego, el menos usado.
	local mejor, puntos
	for i = 1, T.MAX do
		local p = (enColumna[i] and 1000 or 0) + (usados[i] or 0) * 10 + i
		if not puntos or p < puntos then mejor, puntos = i, p end
	end
	return mejor
end

-- Repasa el grupo entero: suelta a quien salió y da tono a quien entró, en el
-- orden del grupo (tú primero). -> cambio (alguien entró o cambió), movido
-- (alguien que ya tenía tono lo cambió).
function T.Revisar()
	revisadoEn = ahora()
	local lista, enBanda = unidades()
	local nueva = (enBanda and "b" or "g") .. #lista
	for _, x in ipairs(lista) do nueva = nueva .. "," .. x[1] end
	-- Las llaves de ficha solo valen mientras el grupo no cambie.
	local cambio, movido = false, false
	if nueva ~= firma then
		for k, e in pairs(porLlave) do
			if e.ficha then porLlave[k] = nil cambio = true movido = true end
		end
		firma = nueva
	end
	local presentes, nuevos, pendiente = {}, {}, {}
	local miLlave
	for idx, x in ipairs(lista) do
		local u, col = x[1], x[2]
		local okE, existe = pcall(UnitExists, u)
		if idx == 1 or (okE and not secreto(existe) and existe) then
			local llave, ficha = llaveDe(u)
			if idx == 1 then
				miLlave = llave
			elseif ficha then
				-- (sin GUID, tu ficha de banda sería otra llave: tú, dos tonos)
				local okU, soyYo = pcall(UnitIsUnit, u, "player")
				if okU and not secreto(soyYo) and soyYo == true then llave, ficha = miLlave, miLlave and miLlave:sub(1, 6) == "ficha:" end
			end
			local clase = claseDe(u)
			-- (en banda tú también eres raidN: tu GUID ya está; nunca dos veces,
			-- pero tu columna sale de esa ficha: «player» no tiene grupo)
			if clase and presentes[llave] and col then
				if porLlave[llave] then porLlave[llave].columna = col end
				if pendiente[llave] then pendiente[llave][3] = col end
			end
			if clase and not presentes[llave] then
				presentes[llave] = true
				local e = porLlave[llave]
				if e and e.clase ~= clase then porLlave[llave] = nil e = nil end
				if e then
					if col then e.columna = col end
				else
					nuevos[#nuevos + 1] = { llave, clase, col, ficha, idx == 1 }
					pendiente[llave] = nuevos[#nuevos]
				end
			end
		end
	end
	-- Quien salió: su tono queda libre y se recuerda un rato.
	local t = ahora()
	for k, e in pairs(porLlave) do
		if not presentes[k] then
			if not e.ficha then recuerdo[k] = { e.clase, e.i, t + T.RECUERDO } end
			porLlave[k] = nil
		end
	end
	for k, r in pairs(recuerdo) do
		if r[3] < t then recuerdo[k] = nil end
	end
	-- Quien entró (tú siempre el 1.º de tu clase).
	for _, n in ipairs(nuevos) do
		local llave, clase, col, ficha, esYo = n[1], n[2], n[3], n[4], n[5]
		local i
		if esYo then
			i = 1
			for k, e in pairs(porLlave) do
				-- (si alguien de tu clase tenía el 1.º antes que tú, lo cede)
				if e.clase == clase and e.i == 1 then
					porLlave[k] = nil
					nuevos[#nuevos + 1] = { k, e.clase, e.columna, e.ficha, false }
					movido = true
				end
			end
		else
			local r = recuerdo[llave]
			i = elegir(clase, col, r and r[1] == clase and r[2] or nil)
		end
		porLlave[llave] = { clase = clase, i = i, columna = col, ficha = ficha or nil }
		recuerdo[llave] = nil
		cambio = true
	end
	return cambio, movido
end

-- -> índice (1..T.MAX) | nil (sin clase legible)
function T.De(u, esJugador)
	if type(u) ~= "string" then return nil end
	if esJugador then u = "player" end
	local llave = llaveDe(u)
	local e = porLlave[llave]
	if e then return e.i end
	-- Alguien que no se conocía: se repasa el grupo (una vez por momento). Si
	-- a otro le cambió el tono (cedió el 1.º o se soltaron las fichas), se
	-- repintan todos en el cuadro siguiente: su marco ya estaba pintado.
	if revisadoEn ~= ahora() then
		local _, movido = T.Revisar()
		e = porLlave[llave]
		if movido and M.RepintarColor and C_Timer and C_Timer.After then C_Timer.After(0, M.RepintarColor) end
	end
	if e then return e.i end
	-- (una unidad fuera de la lista del grupo: el de su clase)
	return claseDe(u) and 1 or nil
end

-- Un reparto sin grupo (modo prueba, «Así se ven»): el mismo orden de llegada.
function T.Repartir(clases)
	local cuenta, out = {}, {}
	for k, c in ipairs(clases) do
		local n = (cuenta[c] or 0) + 1
		cuenta[c] = n
		out[k] = (n - 1) % T.MAX + 1
	end
	return out
end

function T.Olvidar()
	porLlave, recuerdo, firma, revisadoEn = {}, {}, nil, -1
	T.secretos = 0
end

function T.Estado() return porLlave, recuerdo end

N.Evento("GROUP_ROSTER_UPDATE", function()
	if T.Revisar() and M.RepintarColor and M.ModoColor and M.ModoColor() == "clase" then M.RepintarColor() end
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nucleo.daltonico" or ruta == "nucleo" then
		if M.RepintarColor then M.RepintarColor() end
	end
end)

---------------------------------------------------------------------------
-- Lo que se mira en el juego (/alfa confirmar)
---------------------------------------------------------------------------
-- T6 (callada): ¿la identidad del grupo llega secreta en mazmorras? La
-- documentación dice que no. Se cuenta, sin leer nunca el secreto.
-- T7 (sola): los colores de clase de Forever son los de siempre.
T.COLORES_JUEGO = { -- ChrClasses.db2 del juego instalado (informe 2 de la 1.7.7)
	WARRIOR = { 198, 155, 109 }, PALADIN = { 244, 140, 186 }, HUNTER = { 170, 211, 114 },
	ROGUE = { 255, 244, 104 }, PRIEST = { 255, 255, 255 }, SHAMAN = { 0, 112, 221 },
	MAGE = { 63, 199, 235 }, WARLOCK = { 135, 136, 238 }, DRUID = { 255, 124, 10 },
}
function T.ColoresIguales()
	local CC = rawget(_G, "C_ClassColor")
	if not (CC and CC.GetClassColor) then return nil end
	local distintas = {}
	for clase, c in pairs(T.COLORES_JUEGO) do
		local ok, col = pcall(CC.GetClassColor, clase)
		if not ok or type(col) ~= "table" or secreto(col.r) or type(col.r) ~= "number" then return nil end
		if math.abs(col.r - c[1] / 255) > 0.01 or math.abs(col.g - c[2] / 255) > 0.01 or math.abs(col.b - c[3] / 255) > 0.01 then
			distintas[#distintas + 1] = clase
		end
	end
	table.sort(distintas)
	return #distintas == 0, table.concat(distintas, ", ")
end

-- Cuántos compañeros se leyeron bien dentro de una mazmorra (para T6).
T.leidosDentro = 0
local function contarDentro()
	local okI, dentro = pcall(IsInInstance)
	if not okI or secreto(dentro) or dentro ~= true then return end
	local lista = unidades()
	for k = 2, #lista do
		local u = lista[k][1]
		local okG, g = pcall(UnitGUID, u)
		local okC, _, c = pcall(UnitClass, u)
		if okG and okC and not secreto(g) and not secreto(c) and type(g) == "string" and type(c) == "string" then
			T.leidosDentro = T.leidosDentro + 1
		end
	end
end
N.Evento("GROUP_ROSTER_UPDATE", contarDentro)
N.Evento("PLAYER_ENTERING_WORLD", contarDentro)

if N.PorProbar then
	N.PorProbar({ id = "curacion.tonos", modulo = ID, orden = 30, minutos = 3,
		titulo = L["Cada quien su tono"],
		paso = L["Entra en grupo o escribe /alfa curacion prueba20: los de la misma clase llevan tonos distintos de su color."],
		ojo = { pregunta = L["¿Distingues a cada quien por su color, aun a dos de la misma clase?"],
			si = L["Sí, se distinguen"], no = L["No, se parecen"] },
		aplica = function()
			if N.Get(ID, "activo") == false then return false, L["Tus marcos de Curación están apagados."] end
			if M.ModoColor and M.ModoColor() ~= "clase" then return false, L["Tu color no es «Por clase»."] end
			return true
		end,
		abrir = function() if M.Prueba then M.Prueba(20) end end, abrirTexto = L["Ver con 20"] })
	N.PorProbar({ id = "curacion.identidad", modulo = ID, orden = 90, callado = true,
		titulo = L["Tu grupo en las mazmorras"],
		paso = L["Alfa mira solo, sin que hagas nada, si el juego esconde quién es quién en tu grupo."],
		hecho = function()
			if (T.secretos or 0) > 0 then return "no", string.format(L["llegó escondido %d veces"], T.secretos) end
			if T.leidosDentro >= 4 then return "si", L["se lee bien dentro de las mazmorras"] end
			return nil
		end })
	N.PorProbar({ id = "curacion.coloresClase", modulo = ID, orden = 95, solo = true,
		titulo = L["Los colores de las clases"],
		paso = L["Alfa compara solo los colores de las nueve clases con los que conoce."],
		hecho = function()
			local iguales, cuales = T.ColoresIguales()
			if iguales == nil then return nil end
			if iguales then return "si", L["los nueve, como siempre"] end
			return "no", cuales
		end })
end
