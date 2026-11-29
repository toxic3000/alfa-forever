-- Alfa - Núcleo: un solo oído para las unidades que ves (1.5.0, O51).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- La Jauría (lobos cerca, guaridas), lo que Alfa aprende de Forever y otros
-- módulos miran a cada criatura o jugador que aparece: una placa de nombre
-- nueva, lo que está bajo el ratón y tu objetivo. Antes cada uno escuchaba los
-- tres eventos y leía la unidad por su cuenta; ahora se escuchan una vez y cada
-- interesado recibe la unidad ya revisada (nunca un valor secreto) y su GUID,
-- leído una sola vez por evento.
--
--   N.AlVerUnidad(clave, fn, op) -> true      fn(unidad, fuente, guid)
--       fuente: "placa" | "raton" | "objetivo"; guid: el de la unidad o nil
--       op = { placa = true, raton = true, objetivo = true,   (de cuáles; de fábrica, las tres)
--              enCombate = false }                            (en combate no se llama, salvo enCombate = true)
--       La misma clave otra vez cambia la anterior; fn = nil la quita.
--   N.UnidadesVistas() -> { [clave] = veces }  (para el banco y /alfa rendimiento)
--
-- Un error en un interesado no corta a los demás (se anota como siempre).

local _, N = ...

local type, pairs, pcall, rawget = type, pairs, pcall, rawget

local oyentes = {}   -- clave -> { fn, op }
local orden = {}     -- las claves, en el orden en que llegaron
local veces = {}

local FUENTES = { placa = true, raton = true, objetivo = true }

local function secreto(v) return N.Secreto and N.Secreto(v) or false end

local function enCombate()
	return InCombatLockdown and InCombatLockdown() and true or false
end

local function repartir(unidad, fuente)
	if type(unidad) ~= "string" or secreto(unidad) or unidad == "" then return end
	local guid
	local f = rawget(_G, "UnitGUID")
	if type(f) == "function" then
		local ok, g = pcall(f, unidad)
		if ok and type(g) == "string" and not secreto(g) then guid = g end
	end
	local pelea = enCombate()
	for i = 1, #orden do
		local clave = orden[i]
		local o = oyentes[clave]
		if o and o.op[fuente] ~= false and (not pelea or o.op.enCombate) then
			veces[clave] = (veces[clave] or 0) + 1
			local ok, err = pcall(o.fn, unidad, fuente, guid)
			if not ok then
				if N.AnotarError then pcall(N.AnotarError, err) elseif geterrorhandler then geterrorhandler()(err) end
			end
		end
	end
end

local oyendo = false
local function oir()
	if oyendo or not N.Evento then return end
	oyendo = true
	N.Evento("NAME_PLATE_UNIT_ADDED", function(_, unidad) repartir(unidad, "placa") end)
	N.Evento("UPDATE_MOUSEOVER_UNIT", function() repartir("mouseover", "raton") end)
	N.Evento("PLAYER_TARGET_CHANGED", function() repartir("target", "objetivo") end)
end

function N.AlVerUnidad(clave, fn, op)
	if type(clave) ~= "string" then return false end
	if fn == nil then
		if oyentes[clave] then
			oyentes[clave] = nil
			for i = #orden, 1, -1 do if orden[i] == clave then table.remove(orden, i) end end
		end
		return true
	end
	if type(fn) ~= "function" then return false end
	local o = {}
	for k in pairs(FUENTES) do o[k] = true end
	if type(op) == "table" then
		for k, v in pairs(op) do o[k] = v end
	end
	if not oyentes[clave] then orden[#orden + 1] = clave end
	oyentes[clave] = { fn = fn, op = o }
	oir()
	return true
end

function N.UnidadesVistas() return veces end
-- (para el banco: lo mismo que haría el juego)
N.RepartirUnidad = repartir
