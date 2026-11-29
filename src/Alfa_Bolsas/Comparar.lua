-- Alfa - Bolsas: comparar con lo que llevas puesto (toxic3000 / La Jauría). GPL-3.0. 1.3.0.
--
-- En el cuadro de una pieza de equipo, una línea con lo que ganas y lo que
-- pierdes contra lo que llevas en esa ranura, con números claros:
--   Contra lo que llevas: +5 Fuerza · +12 Armadura · −3 Aguante
-- La ranura con la que se compara la decide el equipo de Alfa (N.Equipo.Comparar,
-- de Alfa_Builds: el anillo o abalorio más flojo, un arma de dos manos contra las
-- dos manos) y los números salen de N.Equipo.Info (las cifras del juego,
-- C_Item.GetItemStats, con los sufijos «del oso»). El orden: lo que más pesa
-- para tu clase primero (N.Equipo.Pesos). Sin Alfa_Builds no hay línea.
-- Esta línea solo dice qué cambia.
-- Se cuelga de Alfa.Hooks.ItemLines (cuadros prohibidos y enlaces secretos
-- fuera). Ajuste bolsas.comparar (de fábrica, encendido).
--   Co.Diferencias(link) -> { { clave, delta }, ... } | nil ; Co.Linea(link) -> texto | nil

local ADDON, M = ...
local N, A, L = M.N, M.A, M.L

local type, pairs, ipairs, abs, floor, format = type, pairs, ipairs, math.abs, math.floor, string.format

local Co = {}
M.Comparar = Co

local MAX = 5
local MAIN, OFF, DOS_MANOS = 16, 17, 17 -- ranuras; 17 es también el tipo «dos manos» del motor

-- Las cifras del motor (Gear.CLIENT_STATS) con su nombre.
Co.NOMBRES = {
	str = L["Fuerza"], agi = L["Agilidad"], sta = L["Aguante"], int = L["Intelecto"], spi = L["Espíritu"],
	armor = L["Armadura"], dps = L["Daño por segundo"], health = L["Salud"], mana = L["Maná"],
	ap = L["Poder de ataque"], rap = L["Poder de ataque a distancia"], sp = L["Poder con hechizos"],
	heal = L["Curación"], mp5 = L["Maná cada 5 s"], hp5 = L["Salud cada 5 s"], crit = L["Golpe crítico"],
	hit = L["Golpe"], spellCrit = L["Crítico con hechizos"], spellHit = L["Golpe con hechizos"],
	defense = L["Defensa"], dodge = L["Esquivar"], parry = L["Parar"], block = L["Bloquear"],
	blockValue = L["Valor de bloqueo"],
}

local function encendido() return M.Get("comparar") ~= false end

local function equipo()
	local E = N.Equipo
	if not (E and type(E.Comparar) == "function" and type(E.Info) == "function") then return nil end
	if type(E.Activo) == "function" and not M.Leer(M.Llamar(E.Activo)) then return nil end
	return E
end

local function cifras(E, link)
	if type(link) ~= "string" then return nil end
	local info = M.Llamar(E.Info, link)
	return type(info) == "table" and type(info.stats) == "table" and info.stats or nil, info
end

local function puesto(ranura)
	return GetInventoryItemLink and M.Texto(M.Llamar(GetInventoryItemLink, "player", ranura)) or nil
end

-- -> { { clave, delta }, ... } (lo que más pesa primero) | nil
function Co.Diferencias(link)
	local E = equipo()
	if not E or type(link) ~= "string" then return nil end
	local r = M.Llamar(E.Comparar, link)
	if type(r) ~= "table" or r.puesto or r.usable == false or not r.ranura then return nil end
	local nuevas, info = cifras(E, link)
	if not nuevas then return nil end
	-- Lo que se quita: la ranura; un arma de dos manos quita también la otra mano.
	local viejas = {}
	local ranuras = { r.ranura }
	if info and info.inv == DOS_MANOS and r.ranura == MAIN then ranuras[2] = OFF end
	local alguna = false
	for _, s in ipairs(ranuras) do
		local l = puesto(s)
		local t = l and cifras(E, l)
		if t then
			alguna = true
			for k, v in pairs(t) do viejas[k] = (viejas[k] or 0) + v end
		end
	end
	if not alguna and not r.vacia then return nil end
	local pesos = M.Llamar(E.Pesos)
	pesos = type(pesos) == "table" and pesos or {}
	local out = {}
	local claves = {}
	for k in pairs(nuevas) do claves[k] = true end
	for k in pairs(viejas) do claves[k] = true end
	for k in pairs(claves) do
		local d = (nuevas[k] or 0) - (viejas[k] or 0)
		if Co.NOMBRES[k] and abs(d) >= 0.05 then out[#out + 1] = { clave = k, delta = d } end
	end
	table.sort(out, function(a, b)
		local pa, pb = abs(a.delta * (tonumber(pesos[a.clave]) or 0.01)), abs(b.delta * (tonumber(pesos[b.clave]) or 0.01))
		if pa ~= pb then return pa > pb end
		return a.clave < b.clave
	end)
	-- 1.4.0 (24): cuánto pesa el cambio para tu clase (con los pesos del motor).
	local puntos, conPeso = 0, false
	for _, x in ipairs(out) do
		local w = tonumber(pesos[x.clave])
		if w and w ~= 0 then puntos, conPeso = puntos + x.delta * w, true end
	end
	out.puntos = conPeso and puntos or nil
	return out, r
end

-- 1.4.0 (24): «mejor», «peor» o nil (parecido o sin pesos para tu clase).
function Co.Veredicto(lista)
	local p = type(lista) == "table" and tonumber(lista.puntos)
	if not p then return nil end
	if p > 0.5 then return "mejor" end
	if p < -0.5 then return "peor" end
	return nil
end

local function numero(d)
	local n = abs(d)
	local t = (n == floor(n)) and tostring(floor(n)) or format("%.1f", n)
	return (d >= 0 and "+" or "\226\136\146") .. t
end

-- 1.4.9 (O42): la línea de cada enlace se guarda hasta que cambie lo que
-- llevas puesto (PLAYER_EQUIPMENT_CHANGED), tu nivel, tus pesos (ALFA_EQUIPO)
-- o el estilo; pasar el ratón por el mismo objeto ya no compara otra vez.
local LINEAS_TOPE = 200
local lineas, nLineas = {}, 0
Co.armadas = 0 -- (para el banco)
function Co.Olvidar() lineas, nLineas = {}, 0 end
for _, ev in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED" }) do
	pcall(N.Evento, ev, Co.Olvidar)
end
if N.Escuchar then N.Escuchar("ALFA_EQUIPO", Co.Olvidar) end
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(Co.Olvidar) end

local armar -- (abajo)
-- "Contra lo que llevas: +5 Fuerza · −3 Aguante" (con colores) | nil
function Co.Linea(link)
	if not encendido() or type(link) ~= "string" then return nil end
	-- Vale si es el mismo N.Equipo y lo puesto en esas ranuras sigue igual
	-- (un cambio de equipo trae su evento, pero se mira igual: es barato).
	local E = equipo()
	local c = lineas[link]
	if c and c.E == E then
		local igual = true
		for s, l in pairs(c.puestos) do if (puesto(s) or false) ~= l then igual = false break end end
		if igual then return c.t end
	end
	local t, ranuras = armar(link)
	-- (sin respuesta, no se guarda: el juego puede no tener aún el objeto)
	if t then
		if not c then
			if nLineas >= LINEAS_TOPE then lineas, nLineas = {}, 0 end
			nLineas = nLineas + 1
		end
		local puestos = {}
		for _, s in ipairs(ranuras or {}) do puestos[s] = puesto(s) or false end
		lineas[link] = { t = t, E = E, puestos = puestos }
	end
	return t
end

armar = function(link)
	Co.armadas = Co.armadas + 1
	local lista, r = Co.Diferencias(link)
	local ranuras = r and r.ranura and { r.ranura, r.ranura == MAIN and OFF or nil } or nil
	if not lista then return nil end
	if #lista == 0 then return L["Contra lo que llevas: lo mismo."], ranuras end
	local gr, gg, gb = M.Color("success", 0.42, 0.85, 0.6)
	local rr, rg, rb = M.Color("danger", 0.96, 0.45, 0.45)
	local partes = {}
	for i = 1, math.min(#lista, MAX) do
		local x = lista[i]
		local texto = numero(x.delta) .. " " .. Co.NOMBRES[x.clave]
		if x.delta >= 0 then partes[i] = M.Pintado(texto, gr, gg, gb) else partes[i] = M.Pintado(texto, rr, rg, rb) end
	end
	-- 1.4.0 (24): primero el veredicto, en la misma línea: «Mejor que lo que llevas:».
	local cabeza = L["Contra lo que llevas:"]
	local v = Co.Veredicto(lista)
	if r and r.vacia then cabeza = L["Ranura vacía:"]
	elseif v == "mejor" then cabeza = M.Pintado(L["Mejor que lo que llevas:"], gr, gg, gb)
	elseif v == "peor" then cabeza = M.Pintado(L["Peor que lo que llevas:"], rr, rg, rb) end
	local texto = cabeza .. " " .. table.concat(partes, " \194\183 ")
	if #lista > MAX then texto = texto .. " " .. format(L["y %d más"], #lista - MAX) end
	return texto, ranuras
end

if N.LineasObjeto then
	N.LineasObjeto("Alfa_Bolsas_Comparar", function(tooltip, link)
		if not encendido() or type(link) ~= "string" or not (tooltip and tooltip.AddLine) then return end
		local texto = Co.Linea(link)
		if not texto then return end
		local r, g, b = M.Color("textDim", 0.75, 0.78, 0.85)
		tooltip:AddLine(texto, r, g, b, true)
	end)
end
