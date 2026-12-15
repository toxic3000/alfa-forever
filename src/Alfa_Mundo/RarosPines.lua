-- Alfa - Mundo: los raros y los tesoros en el mapa y el minimapa (1.5.0, oleada 3).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Las capas «rares.rare» y «rares.treasure» de N.Pines, con los ajustes de
-- siempre (rares.worldRares, worldTreasures, minimapRares, minimapTreasures,
-- hideGrey; de fábrica, apagadas). Escritas de cero para dejar las del motor:
--   * los raros de tu zona salen de los datos de Alfa (Peligros.lua los junta
--     por zona desde AlfaDatos: rango 2 y 4), más los que viste y no están ahí;
--   * los tesoros, de lo que tu cuenta vio (el historial de AlfaRaros): los
--     datos no dicen qué cofre es un «tesoro».
-- Un pin recién visto (2 h) brilla. Clic: su ficha (SHOW_RARES); Mayús+clic:
-- la flecha. Mientras el motor siga cargado con sus raros, este calla.
-- 1.7.9 (mejora 41): en los MAPAS los raros los pinta una sola capa, «Raros de tu zona»
-- (mundo.raros, Peligros.lua, con el reloj y lo recién visto). Mientras esté prendida, aquí los
-- raros solo van al minimapa (rares.minimapRares); los tesoros siguen igual.
--
--   M.RarosPines.Refrescar()   M.RarosPines.Pines(tipo, zona, o) -> pines

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, format, abs = type, ipairs, pairs, pcall, tonumber, string.format, math.abs

local RP = {}
M.RarosPines = RP

local CAPA = { rare = "rares.rare", treasure = "rares.treasure" }
local AJUSTE = {
	rare = { mundo = "rares.worldRares", minimapa = "rares.minimapRares" },
	treasure = { mundo = "rares.worldTreasures", minimapa = "rares.minimapTreasures" },
}
local RECIENTE = 2 * 3600
local CERCA = 1.5 -- % del mapa: puntos de un mismo raro más juntos que esto van en un pin
local TOPE = 60

local function activo()
	local R = rawget(_G, "AlfaRaros")
	return type(R) == "table" and type(R.Activo) == "function" and R.Activo()
end

local function rgb(nombre)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, nombre)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 1, 1, 1
end

local function quiere(tipo)
	local a = AJUSTE[tipo]
	if not N.Ajuste("rares.enabled") then return false, false end
	return N.Ajuste(a.mundo) and true or false, N.Ajuste(a.minimapa) and true or false
end

local function nivelGris()
	if not N.Ajuste("rares.hideGrey") then return nil end
	local D = rawget(_G, "AlfaDatos")
	local n = UnitLevel and N.LeerNumero(UnitLevel("player")) or nil
	if not (D and D.NivelGris and n) then return nil end
	return D.NivelGris(n)
end

local function ahora() return (N.Cliente and N.Cliente.Ahora and N.Cliente.Ahora()) or (time and time()) or 0 end

local function textoNivel(lo, hi)
	lo, hi = tonumber(lo), tonumber(hi)
	if lo == -1 then return "??" end
	if not lo then return nil end
	if hi and hi ~= lo then return lo .. "\226\128\147" .. hi end
	return tostring(lo)
end

local function cuadro(nombre, tipo, nivel, nivelMax, elite, visto, cuando)
	return function(tip)
		tip:SetText(nombre or "?", rgb(tipo == "treasure" and "object" or "rare"))
		local que = tipo == "treasure" and L["Tesoro"] or (elite and L["Raro élite"] or L["Raro"])
		local lv = textoNivel(nivel, nivelMax)
		tip:AddLine(lv and format(L["%s, nivel %s"], que, lv) or que, rgb("textDim"))
		if visto and visto.t and N.Duracion then
			tip:AddLine(format(L["Lo viste hace %s."], N.Duracion(cuando - visto.t, true)), rgb("text"))
		end
		tip:AddLine(" ")
		tip:AddLine(L["Clic: su ficha"], rgb("textDim"))
		tip:AddLine(L["Mayús+clic: la flecha hasta ahí"], rgb("textDim"))
	end
end

local function alClic(tipo, id, nombre, p)
	return function()
		if IsShiftKeyDown and IsShiftKeyDown() then
			local V = N.Viaje
			if V and V.Destino then V.Destino(p.map, p.x, p.y, nombre) end
			return
		end
		N.Emitir("SHOW_RARES", tipo, id)
	end
end

-- (pura con o) o = { raros = { criatura de Peligros }, historial, gris, ahora }
function RP.Pines(tipo, zona, o)
	local pines = {}
	if not zona then return pines end
	o = o or {}
	local h = o.historial or {}
	local cuando = o.ahora or ahora()
	local r, g, b = rgb(tipo == "treasure" and "object" or "rare")
	local col = { r, g, b, 1 }
	local icono = tipo == "treasure" and "map:treasure" or "map:rare"
	local vistos = {}
	local function agregar(id, nombre, nivel, nivelMax, elite, puntos, visto)
		local arriba = tonumber(nivelMax or nivel)
		if tipo == "rare" and o.gris and arriba and arriba > 0 and arriba <= o.gris then return end
		local reciente = visto and visto.t and cuando - visto.t < RECIENTE
		local puestos = {}
		for _, p in ipairs(puntos) do
			if #pines >= TOPE then return end
			local junto = false
			for _, q in ipairs(puestos) do
				if abs(q.x - p.x) < CERCA and abs(q.y - p.y) < CERCA then junto = true break end
			end
			if not junto then
				puestos[#puestos + 1] = p
				pines[#pines + 1] = {
					map = zona, x = p.x, y = p.y, f = p.f, icon = icono, size = 14, color = col,
					glow = reciente or nil, priority = reciente and 3 or 2, label = nombre,
					tooltip = cuadro(nombre, tipo, nivel, nivelMax, elite, visto, cuando),
					onClick = alClic(tipo, id, nombre, { map = zona, x = p.x, y = p.y }),
				}
			end
		end
	end
	if tipo == "rare" then
		for _, c in ipairs(o.raros or {}) do
			local visto = h["rare:" .. tostring(c.id)]
			if visto then vistos[c.id] = true end
			agregar(c.id, c.name or (visto and visto.name), c.level, c.levelMax, c.elite, c.puntos or {}, visto)
		end
	end
	for _, e in pairs(h) do
		if type(e) == "table" and e.kind == tipo and tonumber(e.map) == zona and e.x and e.y
			and not (e.id and vistos[e.id]) then
			agregar(e.id, e.name, e.level, nil, false, { { x = e.x, y = e.y } }, e)
		end
	end
	return pines
end

local cargando = false
function RP.Refrescar()
	local Pn = N.Pines
	if not Pn then return end
	if not activo() then return end -- el motor dibuja los suyos
	local zona = M.Descubrir and M.Descubrir.Zona and M.Descubrir.Zona() or nil
	local Ra = rawget(_G, "AlfaRaros")
	local h = Ra and Ra.Historial and Ra.Historial() or {}
	for tipo, capa in pairs(CAPA) do
		local mundo, mini = quiere(tipo)
		if tipo == "rare" and mundo and N.Ajuste("mundo.raros") ~= false then mundo = false end
		if not (zona and (mundo or mini)) then
			Pn.Limpiar(capa)
		else
			local raros
			if tipo == "rare" then
				local Pe = M.Peligros
				if Pe and Pe.Listo and Pe.Listo() then
					raros = Pe.Raros(zona)
				elseif Pe and Pe.Indexar and (not cargando or GetTime() - cargando > 30) then
					local D = rawget(_G, "AlfaDatos")
					if D and D.Listo and not D.Listo() and D.Cargar and not (InCombatLockdown and InCombatLockdown()) then
						pcall(D.Cargar)
					end
					-- (1.6.2: la hora, no true: si el aviso no llega, a los 30 s se vuelve a pedir)
					cargando = GetTime()
					Pe.Indexar(function() cargando = false RP.Pronto(0) end)
				end
			end
			local pines = RP.Pines(tipo, zona, { raros = raros, historial = h, gris = nivelGris() })
			if #pines > 0 then
				Pn.Capa(capa, pines, { mundo = mundo, minimapa = mini })
			else
				Pn.Limpiar(capa)
			end
		end
	end
end

local pendiente = false
function RP.Pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, e = pcall(RP.Refrescar)
		if not ok then N.Error(e) end
	end)
end

N.AlConectar(function()
	if not activo() then return end
	N.Despues(6, RP.Refrescar)
	N.Evento("ZONE_CHANGED_NEW_AREA", function() RP.Pronto(1) end)
	N.Evento("PLAYER_LEVEL_UP", function() if N.Ajuste("rares.hideGrey") then RP.Pronto(1) end end)
	-- Lo visto cambia a menudo: una vez cada 30 s basta.
	N.Escuchar("RARES_HISTORY", function() RP.Pronto(30) end)
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "" or ruta == "rares" or ruta == "mundo" or ruta == "mundo.raros" or (type(ruta) == "string" and ruta:find("^rares%.") and ruta ~= "rares.toastPoint") then
			RP.Pronto(0)
		end
	end)
end)
