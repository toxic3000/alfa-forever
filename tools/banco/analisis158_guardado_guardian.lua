-- Análisis 1.5.8 (guardado): el guardián de las variables guardadas.
--
-- Se corre AL FINAL de una escena larga (después de PLAYER_LOGOUT, como el
-- juego antes de escribir). Recorre cada variable de SavedVariables y
-- SavedVariablesPerCharacter de los .toc cargados y dice lo que el juego no
-- podría escribir tal cual o que no volvería igual al entrar:
--   * un valor secreto (el banco los simula como userdata: SECRETO)
--   * funciones, userdata, hilos
--   * tablas con metatabla (marcos, objetos) o compartidas por dos rutas
--     (el juego las escribiría dos veces; un ciclo no tiene fin)
--   * claves que no son cadena ni número, números NaN o infinitos
--   * cadenas enormes (más de 20 000 letras)
-- Y el peso de cada rama (aprox. en bytes, como lo escribiría el juego).
-- Lo usan las escenas tools/banco/analisis158_guardado_*.lua (componer.py).

local GUARDIAN_MAX_LINEAS = 60
local rtype = type
local problemas, porTipo, pesos = {}, {}, {}
local function anota(tipo, ruta, extra)
	porTipo[tipo] = (porTipo[tipo] or 0) + 1
	if #problemas < GUARDIAN_MAX_LINEAS then
		problemas[#problemas + 1] = ("%s en %s%s"):format(tipo, ruta, extra and (" (" .. extra .. ")") or "")
	end
end

local function esSecreto(v)
	return rawget(_G, "issecretvalue") and issecretvalue(v) or false
end

local function nombreClave(k)
	local t = rtype(k)
	if t == "string" then return k end
	if t == "number" then return "[" .. tostring(k) .. "]" end
	if esSecreto(k) then return "<secreto>" end
	return "<" .. t .. ">"
end

local visto = {}
local function recorrer(v, ruta, prof)
	local t = rtype(v)
	if t == "string" then
		if #v > 20000 then anota("cadena enorme", ruta, #v .. " letras") end
		return #v + 4
	elseif t == "number" then
		if v ~= v then anota("número NaN", ruta) elseif v == math.huge or v == -math.huge then anota("número infinito", ruta) end
		return 8
	elseif t == "boolean" or t == "nil" then
		return 6
	elseif t == "userdata" then
		if esSecreto(v) then
			local oculto = rawget(_G, "SECRETO_VALOR") and SECRETO_VALOR(v)
			anota("VALOR SECRETO", ruta, "esconde " .. rtype(oculto))
		else
			anota("userdata", ruta)
		end
		return 0
	elseif t ~= "table" then
		anota(t, ruta)
		return 0
	end
	if visto[v] then
		anota(visto[v] == "en curso" and "CICLO" or "tabla compartida", ruta, "ya estaba en " .. tostring(visto[v]))
		return 0
	end
	visto[v] = "en curso"
	if getmetatable(v) ~= nil then anota("tabla con metatabla (¿marco u objeto?)", ruta) end
	if prof > 40 then anota("demasiado honda", ruta) return 0 end
	local s = 4
	for k, x in next, v do
		local tk = rtype(k)
		local sub = ruta .. "." .. nombreClave(k)
		if tk == "number" then
			if k ~= k or k == math.huge or k == -math.huge then anota("clave NaN/infinita", sub) end
		elseif tk ~= "string" then
			anota("clave de tipo " .. (esSecreto(k) and "SECRETO" or tk), sub)
		end
		s = s + recorrer(k, sub .. "<clave>", prof + 1) + recorrer(x, sub, prof + 1) + 6
	end
	visto[v] = ruta
	return s
end

local nombres = {}
for addon, meta in pairs(rawget(_G, "ADDON_META") or {}) do
	if rtype(meta) == "table" and rawget(_G, "LOADED") and LOADED[addon] then
		for _, campo in ipairs({ "SavedVariables", "SavedVariablesPerCharacter" }) do
			for n in tostring(meta[campo] or ""):gmatch("[^,%s]+") do nombres[#nombres + 1] = n end
		end
	end
end
table.sort(nombres)

local total = 0
for _, n in ipairs(nombres) do
	local v = rawget(_G, n)
	if rtype(v) == "table" then
		for k, x in pairs(v) do
			local b = recorrer(x, n .. "." .. nombreClave(k), 1)
			pesos[#pesos + 1] = { n .. "." .. nombreClave(k), b }
			total = total + b
		end
	elseif v ~= nil then
		recorrer(v, n, 1)
	end
end
table.sort(pesos, function(a, b) return a[2] > b[2] end)

print(("GUARDADO: %d variables guardadas (%s), ~%d bytes al escribirlas"):format(#nombres, table.concat(nombres, ", "), total))
for i = 1, math.min(10, #pesos) do print(("GUARDADO: pesa %8d  %s"):format(pesos[i][2], pesos[i][1])) end
local tipos = {}
for tipo, n in pairs(porTipo) do tipos[#tipos + 1] = tipo .. "=" .. n end
table.sort(tipos)
print(("GUARDADO: %d problemas (%s)"):format(#problemas == 0 and 0 or (function() local s = 0 for _, n in pairs(porTipo) do s = s + n end return s end)(),
	#tipos > 0 and table.concat(tipos, ", ") or "ninguno"))
for _, p in ipairs(problemas) do print("GUARDADO:   " .. p) end
GUARDIAN_PROBLEMAS = porTipo
