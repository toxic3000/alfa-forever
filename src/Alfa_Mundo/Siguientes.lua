-- Alfa - Mundo: los pasos que siguen de la guía, numerados (1.5.1). toxic3000 / La Jauría. GPL-3.0.
--
-- La capa nav.upcoming (interruptor «Pasos que siguen, numerados», nav.upcomingPins, apagado
-- de fábrica): un pin chico con su número (1, 2, 3) donde te llevan los pasos que siguen al de
-- ahora. Antes el interruptor estaba en Capas pero nadie publicaba sus pines.
--
-- Solo lee la guía (AlfaGuia.PasoVivo, Vista, Total): nada se marca ni se cambia. Se rehace
-- cuando la guía avisa que algo cambió (un rato después, una vez por ráfaga). Sale en el mapa
-- de Alfa y en el del juego (con nav.worldPins), no en el minimapa.
--
--   Sg.Lista() -> { { i, paso }, ... }   Sg.Actualizar()

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, tonumber, pcall, format = type, tonumber, pcall, string.format

local Sg = {}
M.Siguientes = Sg

local CAPA = "nav.upcoming"
local CUANTOS = 3   -- pasos que siguen
local MIRAR = 25    -- pasos hacia adelante que se miran, como mucho

local function guia()
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and type(G.PasoVivo) == "function" and type(G.Vista) == "function" then return G end
	return nil
end

local function llamar(fn, ...)
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end

-- Los siguientes pasos por hacer que tienen un lugar.
function Sg.Lista()
	local out = {}
	local G = guia()
	if not G then return out end
	local vivo = tonumber((llamar(G.PasoVivo)))
	if not vivo then return out end
	local total = tonumber(type(G.Total) == "function" and llamar(G.Total)) or (vivo + MIRAR)
	-- 1.5.9: en una guía que te sigue, lo que viene de verdad (lo mismo que dice el rastreador)
	local sig = type(G.Proximos) == "function" and llamar(G.Proximos, CUANTOS + 3) or nil
	local i, s = vivo + 1, 1
	if sig then i = sig[1] end
	while i and i <= total and (sig or i <= vivo + MIRAR) and #out < CUANTOS do
		local p = llamar(G.Vista, i)
		local e = type(p) == "table" and p.estado
		if e ~= "hecho" and e ~= "omitido" and e ~= "na" and type(p) == "table"
			and tonumber(p.mapa) and tonumber(p.x) and tonumber(p.y) then
			out[#out + 1] = { i = i, paso = p }
		end
		s = s + 1
		if sig then i = sig[s] else i = i + 1 end
	end
	return out
end

local function colorFlecha(alfa)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "arrow")
		if ok and type(r) == "number" then return { r, g, b, alfa or 1 } end
	end
	return { 0.9, 0.73, 0.4, alfa or 1 }
end

local function enMapaDelJuego()
	local Ds = M.Destino
	if Ds and Ds.HayMotor and Ds.HayMotor() then return false end
	return N.Ajuste("nav.worldPins") ~= false
end

local ultimo -- la firma de lo último publicado
function Sg.Actualizar()
	local Pn = N.Pines
	if not Pn then return end
	if not N.Ajuste("nav.upcomingPins") then
		ultimo = nil
		Pn.Limpiar(CAPA)
		return
	end
	local lista = Sg.Lista()
	local mundo = enMapaDelJuego()
	local firma = mundo and "m" or "-"
	for _, s in ipairs(lista) do
		firma = firma .. format("|%d:%s:%.1f:%.1f", s.i, tostring(s.paso.mapa), s.paso.x, s.paso.y)
	end
	if firma == ultimo then return end
	ultimo = firma
	if #lista == 0 then Pn.Limpiar(CAPA) return end
	local col = colorFlecha(0.9)
	local pines = {}
	for n, s in ipairs(lista) do
		local p, i = s.paso, s.i
		local texto = type(p.texto) == "string" and p.texto or nil
		pines[n] = {
			map = tonumber(p.mapa), x = tonumber(p.x), y = tonumber(p.y), color = col, size = 13,
			text = tostring(n), priority = 30 - n, label = texto,
			tooltip = function(tip)
				tip:SetText(format(L["Lo que sigue: %d"], n))
				if texto then tip:AddLine(texto, 1, 1, 1, true) end
				tip:AddLine(format(L["Paso %d de la guía"], i), 0.7, 0.7, 0.7)
			end,
		}
	end
	Pn.Capa(CAPA, pines, { mundo = mundo, minimapa = false })
end

local function pronto() N.UnaSiNo("mundo.siguientes", 0.5, Sg.Actualizar) end
for _, m in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE", "ALFA_GUIA_OMITIDO", "ALFA_GUIA_PESTANAS", "ALFA_GUIAS" }) do
	N.Escuchar(m, pronto)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nav.upcomingPins" or ruta == "nav.worldPins" or ruta == "nav" or ruta == "" then
		ultimo = nil
		pronto()
	end
end)
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(function() ultimo = nil pronto() end) end
N.AlConectar(pronto)
