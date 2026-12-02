-- Alfa - Rutas: las otras metas del paso de ahora en el mapa (1.5.5). toxic3000 / La Jauría. GPL-3.0.
--
-- La capa nav.goals (de siempre en el mapa de Alfa, Marcas.lua) estaba registrada pero
-- nadie la publicaba. El interruptor «Siguiente paso de la guía» (nav.worldPins) ya
-- prometía «el destino de la flecha, su camino y las otras metas del paso»: el destino
-- y el camino salían (Alfa_Mundo/Destino.lua), las otras metas no. Ahora sí: un pin por
-- cada meta abierta del paso de ahora con lugar (de los datos de Alfa o del juego,
-- MotorPasos.lua P.Lugar), salvo la que lleva la flecha (esa ya es nav.target).
--
-- Solo lee la guía (AlfaGuia.PasoVivo): nada se marca ni se cambia. Se rehace cuando
-- la guía avisa que algo cambió (una vez por ráfaga, medio segundo después), nunca por
-- cuadro. En el mapa de Alfa siempre; en el del juego con nav.worldPins; no en el
-- minimapa (ahí ya va el destino, como los otros lugares del objetivo).
--
--   Mm.Lista() -> { meta, ... }   Mm.Actualizar()

local ADDON, M = ...
local L, N = M.L, M.N

local type, ipairs, tonumber, pcall, tostring, format = type, ipairs, tonumber, pcall, tostring, string.format

local Mm = {}
M.MetasMapa = Mm

local CAPA = "nav.goals"
local GLIFO = { hacer = "map:kill", juntar = "map:loot", entregar = "map:quest-turnin", aceptar = "map:quest-available",
	comprar = "map:vendor", entrenar = "map:trainer-class" }

local function guia()
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and type(G.PasoVivo) == "function" then return G end
	return nil
end

-- El motor viejo pinta lo suyo en el mapa del juego (como en Destino.lua).
local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Nav") and true or false
end

local function cerca(a, b)
	return a and b and a.mapa == b.mapa and math.abs((a.x or 0) - (b.x or 0)) < 0.05 and math.abs((a.y or 0) - (b.y or 0)) < 0.05
end

-- Las metas abiertas del paso de ahora con lugar, sin la de la flecha.
function Mm.Lista()
	local out = {}
	local G = guia()
	if not G then return out end
	local ok, _, v = pcall(G.PasoVivo)
	if not (ok and type(v) == "table" and type(v.objetivos) == "table") then return out end
	-- (1.5.5: la de la flecha es la que dice G.Destino: la de ahora o la que elegiste con un clic)
	local fj = v.actual
	local flecha = fj and v.objetivos[fj]
	if type(G.Destino) == "function" then
		local okD, mapa, x, y, _, meta = pcall(G.Destino)
		if okD and mapa then
			flecha = { mapa = mapa, x = x, y = y }
			if type(meta) == "table" and tonumber(meta.indice) then fj = tonumber(meta.indice) end
		end
	end
	for j, m in ipairs(v.objetivos) do
		if type(m) == "table" and m.estado == "abierta" and tonumber(m.mapa) and tonumber(m.x) and tonumber(m.y)
			and j ~= fj and not cerca(m, flecha) then
			out[#out + 1] = m
		end
	end
	return out
end

local function color(alfa)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "mision")
		if ok and type(r) == "number" then return { r, g, b, alfa or 1 } end
	end
	return { 1, 0.82, 0.25, alfa or 1 }
end

local ultimo -- la firma de lo último publicado
function Mm.Actualizar()
	local Pn = N.Pines
	if not (Pn and Pn.Capa and Pn.Limpiar) then return end
	local lista = Mm.Lista()
	local mundo = N.Ajuste("nav.worldPins") ~= false and not hayMotor()
	local firma = mundo and "m" or "-"
	for _, m in ipairs(lista) do
		firma = firma .. format("|%s:%s:%.1f:%.1f:%s", tostring(m.indice), tostring(m.mapa), m.x, m.y, tostring(m.texto))
	end
	if firma == ultimo then return end
	ultimo = firma
	if #lista == 0 then Pn.Limpiar(CAPA) return end
	local col = color(0.95)
	local pines = {}
	for n, m in ipairs(lista) do
		local texto = type(m.texto) == "string" and m.texto or nil
		pines[n] = {
			map = tonumber(m.mapa), x = tonumber(m.x), y = tonumber(m.y), icon = GLIFO[m.tipo] or "map:pin",
			color = col, size = 14, priority = 40 - n, label = texto,
			tooltip = function(tip)
				tip:SetText(L["Otra meta de este paso"])
				if texto then tip:AddLine(texto, 1, 1, 1, true) end
				if m.mundo and m.mundo.juego then tip:AddLine(L["El lugar lo da el juego."], 0.7, 0.7, 0.7) end
			end,
		}
	end
	Pn.Capa(CAPA, pines, { mundo = mundo, minimapa = false })
end

local function pronto() if N.UnaSiNo then N.UnaSiNo("rutas.metasMapa", 0.5, Mm.Actualizar) else Mm.Actualizar() end end
Mm.Pronto = pronto
for _, m in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE", "ALFA_GUIA_OMITIDO", "ALFA_GUIA_PESTANAS", "ALFA_GUIAS" }) do
	N.Escuchar(m, pronto)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nav.worldPins" or ruta == "nav" or ruta == "" then ultimo = nil pronto() end
end)
if M.AlDiario then M.AlDiario("metasMapa", pronto) end
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(function() ultimo = nil pronto() end) end
