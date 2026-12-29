-- Alfa - Mazmorras: las entradas de mazmorras en los mapas y el minimapa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.7 (plano, analisis-mapa.md H5): desde la 1.5.0 nadie publicaba la capa
-- "maps.dungeons" (el archivo del motor que la armaba se retiró): «Entradas de
-- mazmorras» estaba prendida y vacía. Ahora sale de aquí, en el mapa del juego y
-- en el de Alfa (interruptor maps.dungeonPins), con su rango de niveles, en verde
-- las que ya hiciste y la cuenta de jefes en el globo. Clic: su página; Mayús+clic:
-- la flecha te lleva (D.GuiarEntrada). Las de Forever, cuando Alfa sabe su entrada
-- (aprendida al entrar: D.AprendidasLeer(key).entrada).
-- Y las mismas entradas en el minimapa (capa "mazmorras.entradas"), con el mismo clic.
--
-- Las posiciones salen de los datos de la cuenta (D.Entradas, guardados la
-- primera vez que se cargaron los datos de Alfa), así que el minimapa no carga
-- nada al iniciar sesión.
--
-- Con Alfa_Mundo, la capa "mazmorras.entradas" vive en su control de capas
-- (AlfaMundo.RegistrarCapa) y su estado manda; sin él, el ajuste
-- mazmorras.capaEntradas.

local ADDON, M = ...
local N = AlfaNucleo
local T = N.Kit
local L = N.Textos(M.EN)
local D, V = M.D, M.V
local ID = D.ID

local type, pairs, ipairs, format = type, pairs, ipairs, string.format

local CAPA = "mazmorras.entradas"
local CAPA_MUNDO = "maps.dungeons" -- 1.5.7 (H5): el mapa del juego y el de Alfa
local ICONO = "Interface\\AddOns\\Alfa\\Media\\Map\\icon-dungeon"

local Capa = {}
M.Capa = Capa

local registrada = false

local function mundo()
	local Mu = AlfaMundo
	if type(Mu) == "table" and type(Mu.RegistrarCapa) == "function" then return Mu end
	return nil
end

function Capa.Activa()
	local Mu = mundo()
	if registrada and Mu and type(Mu.CapaActiva) == "function" then
		return D.Llamar(Mu.CapaActiva, CAPA) == true
	end
	return N.Get(ID, "capaEntradas") and true or false
end

local function color(nombre)
	local r, g, b = T.Color(nombre)
	return { r, g, b, 1 }
end

-- 1.7.9 (mejora 49): «Tienes 2 misiones aquí» (con Mayús, cuáles, en una línea más). Con 0, o si no
-- se sabe (los datos de Alfa sin cargar, una de Forever sin misiones en los datos), nada.
local MAX_TITULOS = 2 -- títulos en la línea de Mayús (el resto, «y N más»)
function Capa.LineaMisiones(tip, key)
	local Vu = M.Vuelta
	local lista = Vu and Vu.MisionesTuyas and Vu.MisionesTuyas(key)
	if type(lista) ~= "table" or #lista == 0 then return 0 end
	tip:AddLine(N.Plural(#lista, L["Tienes %d misión aquí"], L["Tienes %d misiones aquí"]), T.Color("accent"))
	if IsShiftKeyDown and IsShiftKeyDown() then
		local AD = rawget(_G, "AlfaDatos")
		local nombres = {}
		for _, qid in ipairs(lista) do
			local t = AD and AD.Nombre and AD.Nombre("mision", qid)
			if type(t) == "string" and not N.Secreto(t) and t ~= "" and #nombres < MAX_TITULOS then nombres[#nombres + 1] = t end
		end
		if #nombres > 0 then
			local s = table.concat(nombres, ", ")
			if #lista > #nombres then s = format(L["%s y %d más"], s, #lista - #nombres) end
			tip:AddLine(s, T.Color("textDim"))
		end
	end
	return #lista
end

local function tooltip(key, e)
	return function(tip)
		-- (1.5.7: el nombre al pasar el ratón; las de Forever que la cuenta no guarda, del juego)
		tip:SetText(e.nombre or D.Nombre(key) or key, T.Color("text"))
		local lo, hi = e.min, e.max
		if type(lo) == "number" then
			local s = (type(hi) == "number" and hi ~= lo) and format(L["Niveles %s"], lo .. "\226\128\147" .. hi) or format(L["Nivel %d"], lo)
			tip:AddLine(s, T.Color("textDim"))
		end
		local h = D.Hecha(key)
		local v, total = D.Cuenta(key)
		if h then
			tip:AddLine(L["Ya la completaste"], T.Color("success"))
		elseif v > 0 and total > 0 then
			tip:AddLine(format(L["%d de %d jefes"], v, total), T.Color("accent"))
		elseif total > 0 then
			-- (1.5.7: cuántos jefes tiene, aunque aún no la pises)
			tip:AddLine(N.Plural(total, L["%d jefe"], L["%d jefes"]), T.Color("textDim"))
		end
		Capa.LineaMisiones(tip, key)
		tip:AddLine(" ")
		tip:AddLine(L["Clic: su página en Alfa · Mayús+clic: la flecha te lleva"], T.Color("textDim"))
	end
end

-- 1.5.7 (H5): clic, su página; Mayús+clic, la flecha a su entrada.
local function alClic(key)
	return function(button)
		if button ~= "LeftButton" then return end
		local mayus = IsShiftKeyDown and IsShiftKeyDown()
		if mayus and D.GuiarEntrada then
			if not D.GuiarEntrada(key) and V and V.AbrirMazmorra then V.AbrirMazmorra(key) end
			return
		end
		if V and V.AbrirMazmorra then V.AbrirMazmorra(key) end
	end
end

-- Dónde está la entrada de una mazmorra sin cargar nada: la guardada en la cuenta
-- (D.Entradas) o, en las de Forever, la que Alfa aprendió al entrar.
local function entradaDe(key, e)
	if type(e) == "table" and type(e.m) == "number" and type(e.x) == "number" and type(e.y) == "number" then return e.m, e.x, e.y, e.f end
	local a = D.AprendidasLeer and D.AprendidasLeer(key)
	local en = type(a) == "table" and a.entrada
	if type(en) == "table" and tonumber(en.m) and tonumber(en.x) and tonumber(en.y) then return tonumber(en.m), tonumber(en.x), tonumber(en.y) end
	return nil
end
Capa.EntradaDe = entradaDe

-- Los pines de las entradas (una lista nueva cada vez: cada capa guarda la suya).
function Capa.Pines()
	local pins = {}
	local normal, hecha = color("dungeon"), color("success")
	local vistas = {}
	-- (una cuenta nueva aún no guarda las entradas: si los datos de Alfa ya están cargados,
	-- la lista las guarda sin cargar nada más; D.Lista se arma una sola vez)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and AD.Listo and AD.Listo() and D.Lista then pcall(D.Lista) end
	for key, e in pairs(D.Entradas()) do
		local m, x, y, f = entradaDe(key, e)
		if type(key) == "string" and m then
			vistas[key] = true
			pins[#pins + 1] = {
				map = m, x = x, y = y, f = f,
				icon = (type(e) == "table" and e.tipo == "raid") and "map:raid" or "map:dungeon", size = 16, minimapSize = 14, priority = 2,
				color = D.Hecha(key) and hecha or normal,
				tooltip = tooltip(key, type(e) == "table" and e or {}),
				onClick = alClic(key),
				dungeonKey = key,
			}
		end
	end
	-- (las de Forever que la cuenta aún no guarda, si Alfa ya aprendió su entrada)
	for _, key in pairs(D.CLAVES or {}) do
		-- (1.9.6: el Monasterio y La Masacre ya salen por partes)
		if not vistas[key] and not M.Partes.Partes(key) then
			local m, x, y = entradaDe(key, nil)
			if m then
				vistas[key] = true
				pins[#pins + 1] = { map = m, x = x, y = y, icon = "map:dungeon", size = 16, minimapSize = 14, priority = 2,
					color = D.Hecha(key) and hecha or normal, tooltip = tooltip(key, {}), onClick = alClic(key), dungeonKey = key }
			end
		end
	end
	return pins
end

-- 1.7.9 (mejora 45): las entradas con su nombre, para la lupa del mapa de Alfa (Alfa_Mundo/Buscar.lua),
-- sin cargar nada: lo guardado en la cuenta y lo aprendido de las de Forever.
--   AlfaMazmorras.Entradas() -> { { key, nombre, mapa, x, y, f, tipo }, ... }
function Capa.Entradas()
	local out, vistas = {}, {}
	local AD = rawget(_G, "AlfaDatos")
	local listo = type(AD) == "table" and AD.Listo and AD.Listo() and AD.Nombre
	local function nombre(key, e)
		local s = type(e) == "table" and e.nombre or nil
		if (type(s) ~= "string" or s == "") and listo then
			local mapa = D.MapaDe and D.MapaDe(key)
			s = mapa and AD.Nombre("instancia", mapa) or nil
		end
		if type(s) ~= "string" or N.Secreto(s) or s == "" then return nil end
		return s
	end
	local function poner(key, e)
		if vistas[key] or type(key) ~= "string" then return end
		local m, x, y, f = entradaDe(key, e)
		local s = m and nombre(key, e)
		if s then
			vistas[key] = true
			out[#out + 1] = { key = key, nombre = s, mapa = m, x = x, y = y, f = f, tipo = type(e) == "table" and e.tipo or nil }
		end
	end
	for key, e in pairs(D.Entradas()) do poner(key, e) end
	for _, key in pairs(D.CLAVES or {}) do if not M.Partes.Partes(key) then poner(key, nil) end end -- (1.9.6)
	return out
end
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Entradas = function() return Capa.Entradas() end

local pintando = false
function Capa.Pintar()
	-- 1.5.0: los pines propios (N.Pines, Alfa_Mundo/Pines.lua), sin Alfa.Pins.
	local Pins = N.Pines
	if not (Pins and Pins.Capa and Pins.Limpiar) then return end
	-- 1.5.7 (H5): el mapa del juego y el de Alfa, con su interruptor «Entradas de mazmorras».
	local enMundo = N.Ajuste and N.Ajuste("maps.dungeonPins") and true or false
	local mundoPins = enMundo and Capa.Pines() or {}
	if #mundoPins == 0 then
		D.Llamar(Pins.Limpiar, CAPA_MUNDO)
	else
		D.Llamar(Pins.Capa, CAPA_MUNDO, mundoPins, { mundo = true, minimapa = false })
	end
	if not Capa.Activa() then
		D.Llamar(Pins.Limpiar, CAPA)
		return
	end
	local pins = Capa.Pines()
	if #pins == 0 then
		D.Llamar(Pins.Limpiar, CAPA)
	else
		D.Llamar(Pins.Capa, CAPA, pins, { mundo = false, minimapa = true })
	end
end

-- Un solo repintado aunque lleguen varios avisos juntos.
local function pintarPronto()
	if pintando then return end
	pintando = true
	local function ya()
		pintando = false
		Capa.Pintar()
	end
	if N.Despues then N.Despues(0.5, ya) else ya() end
end

function Capa.Poner(on)
	on = on ~= false
	local Mu = mundo()
	if registrada and Mu and type(Mu.PonerCapa) == "function" then
		D.Llamar(Mu.PonerCapa, CAPA, on) -- Mundo llama a alCambiar
	else
		N.Set(ID, "capaEntradas", on)
	end
	pintarPronto()
end

local function registrar()
	if registrada then return end
	local Mu = mundo()
	if not Mu then return end
	local id = D.Llamar(Mu.RegistrarCapa, {
		id = CAPA, grupo = L["Mazmorras"], nombre = L["Entradas en el minimapa"], icono = ICONO, color = "dungeon",
		ayuda = L["La entrada de cada mazmorra en el minimapa, en verde las que ya hiciste. En los mapas, con «Entradas de mazmorras»."],
		activa = true,
		-- (1.5.6: es solo del minimapa: «Limpiar mapa» no la apaga; Capas.SOLO_MINIMAPA queda de respaldo)
		minimapa = true,
		alCambiar = function() pintarPronto() end,
	})
	registrada = id ~= nil
end

registrar()
if N.AlConectar then
	N.AlConectar(function()
		registrar()
		pintarPronto()
	end)
end

D.AlCambiar(function(que)
	if que == "progreso" or que == "codex" or que == "nombres" then pintarPronto() end
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if path == ID .. ".capaEntradas" or path == ID or path == "" or path == "maps.dungeonPins" or path == "maps" then pintarPronto() end
end)
