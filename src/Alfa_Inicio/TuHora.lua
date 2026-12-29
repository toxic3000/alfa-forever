-- Alfa - Inicio: dónde se va su hora (1.9.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Un renglón en Inicio, debajo del lobo, con lo que más se pasa de lo normal y un solo consejo, y el reparto completo en su
-- globo. La cuenta es de N.SuHora (Alfa_Nucleo/SuHora.lua): aquí no se mide nada, solo se dice.
--   * Con menos de una hora medida no sale.
--   * Sin nada que se pase de lo normal: cuánto peleas, y ningún consejo. «Va bien repartida», solo con Th.BIEN o más.
--   * Es un estimado (lo dice): pelear va al segundo; lo demás se mira cada 15 s. Las mazmorras no entran.
--
--   Th.Renglon() -> { clave = "hora", icono, tono, titulo, texto, ayuda } | nil     (para Po.Vamos, Portada.lua)
--   Th.Desglose(h) -> texto

local ADDON, M = ...
local N, L = M.N or AlfaNucleo, M.L or AlfaNucleo.Textos(M.EN)
local Th = {}
M.TuHora = Th

Th.BIEN = 30 -- % peleando

local ipairs, floor, format = ipairs, math.floor, string.format

local NOMBRE = {
	pelea = L["Peleando"], camino = L["De camino"], comer = L["Comiendo o recuperando vida"], ciudad = L["En ciudad o posada"],
	muerto = L["Muerto o volviendo"], otro = L["Lo demás"],
}
local CONSEJO = {
	muerto = L["%d %% muerto o volviendo: jala de uno en uno"],
	comer = L["%d %% recuperando vida: lleva vendas y comida"],
	camino = L["%d %% de camino: junta misiones de la misma zona"],
	ciudad = L["%d %% en ciudad: vende y entrena en una sola vuelta"],
}

function Th.Desglose(h)
	local l = {}
	for _, p in ipairs(N.SuHora.PARTES) do
		local x = floor(h[p] / h.seg * 100 + 0.5)
		if x > 0 then l[#l + 1] = { x, NOMBRE[p] } end
	end
	table.sort(l, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end return a[2] < b[2] end)
	for i, x in ipairs(l) do l[i] = format("%s: %d %%", x[2], x[1]) end
	l[#l + 1] = format(L["Estimado de unas %s de juego de tus últimos días, sin mazmorras."], N.Duracion(h.seg, true))
	return table.concat(l, "\n")
end

function Th.Renglon()
	local Sh = N.SuHora
	local h = Sh and Sh.Hora and Sh.Hora()
	if not (h and h.medido) then return nil end
	local que, pct = Sh.Exceso(h)
	local pelea, otro = floor(h.pelea / h.seg * 100 + 0.5), floor(h.otro / h.seg * 100 + 0.5)
	local texto
	if que then texto = format(CONSEJO[que], pct)
	elseif pelea >= Th.BIEN then texto = format(L["%d %% peleando: va bien repartida"], pelea)
	else texto = format(L["%d %% peleando, %d %% en lo demás"], pelea, otro) end
	return { clave = "hora", icono = "ic-hoy", tono = "neutro", titulo = L["Tu hora"], texto = texto, ayuda = Th.Desglose(h) }
end
