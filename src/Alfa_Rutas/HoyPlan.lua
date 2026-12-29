-- Alfa - Rutas: cuánto le falta a tu plan y qué toca hoy, en una línea arriba de Planes (1.9.9). toxic3000 / La Jauría. GPL-3.0.
--
-- «El nivel 40, en unos 3 días de juego; el oro, en unos 10. Hoy te faltan 6 de oro y medio nivel.»
-- Días de juego = los días en que juegas, nunca un día del calendario. Solo las metas de oro y de nivel del plan que sigues.
-- No tiene cuentas propias: el nivel es el de tu diario (AlfaInicio.DiasHasta), el oro sale de tu ritmo de «Su hora»
-- (Pl.TiempoOro) entre lo que juegas por día (AlfaInicio.SegPorDia), y lo de hoy es la meta diaria de la montura
-- (AlfaInicio.MonturaHoy; para otro oro, la misma cuenta: AlfaInicio.MetaDeOro). Sin ritmo medido no dice nada.
--
--   Hp.DiasDeOro(cobre) -> días de juego | nil          (AlfaRuta.DiasDeOro: también la usa la portada)
--   Hp.Datos(pl) -> { nivel, diasNivel, hoyNivel, oro, diasOro, hoyOro } | nil      hoy* = lo que falta de hoy (0 = ya está)
--   Hp.Texto(pl) -> texto | nil

local ADDON, M = ...
local L, N = M.L, M.N
local type, ipairs, tonumber, rawget = type, ipairs, tonumber, rawget
local floor, ceil, max, format = math.floor, math.ceil, math.max, string.format

local Hp = {}
M.HoyPlan = Hp
Hp.MUESTRA = 3600 -- sin una hora medida, el oro no promete días

local function inicio(clave, ...)
	local I = rawget(_G, "AlfaInicio")
	local f = type(I) == "table" and I[clave]
	if type(f) ~= "function" then return nil end
	local ok, a, b = N.Intentar("rutas.hoyPlan." .. clave, f, ...)
	if ok then return a, b end
	return nil
end

function Hp.DiasDeOro(cobre)
	cobre = tonumber(cobre)
	if not cobre or cobre <= 0 then return nil end
	local Sh = N.SuHora
	local t = type(Sh) == "table" and Sh.RitmoTotal and Sh.RitmoTotal() or nil
	if not (t and (tonumber(t.seg) or 0) >= Hp.MUESTRA) then return nil end
	local seg, de = M.Planes.TiempoOro(cobre)
	local porDia = inicio("SegPorDia")
	if not (seg and de == "suhora" and porDia and porDia > 0) then return nil end
	return max(1, ceil(seg / porDia))
end

function Hp.Datos(pl)
	local Pl = M.Planes
	if type(pl) ~= "table" then return nil end
	local oro, nivel
	for _, m in ipairs(pl.metas) do
		if (m.tipo == "oro" or m.tipo == "nivel") and not Pl.EstaHecha(pl, m) and not Pl.Estado(m) then
			if m.tipo == "oro" then oro = max(oro or 0, m.cobre) else nivel = max(nivel or 0, m.nivel) end
		end
	end
	local d = {}
	if nivel then
		local dias = inicio("DiasHasta", nivel)
		if dias then
			d.nivel, d.diasNivel = nivel, dias
			local tuyo, llevas = inicio("NivelHoy")
			if tuyo then
				llevas = max(0, tonumber(llevas) or 0)
				d.hoyNivel = max(0, (max(0, nivel - tuyo) + llevas) / dias - llevas)
			end
		end
	end
	if oro then
		oro = max(0, oro - M.num(N.LeerNumero(GetMoney and GetMoney()), 0))
		local dias = Hp.DiasDeOro(oro)
		if dias then
			d.oro, d.diasOro = oro, dias
			local h = Pl.DeMontura(pl) and inicio("MonturaHoy")
			if type(h) ~= "table" then h = inicio("MetaDeOro", oro, max(dias, d.diasNivel or 0)) end
			if type(h) == "table" then d.hoyOro = max(0, h.meta - h.llevas) end
		end
	end
	return (d.nivel or d.oro) and d or nil
end

local function enDias(n) return n <= 1 and L["en un día de juego, más o menos"] or format(L["en unos %d días de juego"], n) end

-- «medio nivel», «2 niveles y medio» | nil si ya casi no falta nada
local function parteDeNivel(x)
	if x < 0.06 then return nil end
	if x < 0.375 then return L["un cuarto de nivel"] elseif x < 0.625 then return L["medio nivel"] elseif x < 0.875 then return L["tres cuartos de nivel"] end
	local medios = floor(x * 2 + 0.5)
	local n = floor(medios / 2)
	if medios % 2 == 0 then return M.Plural(n, L["%d nivel"], L["%d niveles"]) end
	return M.Plural(n, L["%d nivel y medio"], L["%d niveles y medio"])
end

-- El oro de hoy, sin cobres: de un oro en adelante, en oros enteros | nil si ya casi no falta nada
local function parteDeOro(c)
	if c < 100 then return nil end
	local paso = c >= 10000 and 10000 or 100
	return N.DineroTexto(floor(c / paso + 0.5) * paso, true)
end

function Hp.Texto(pl)
	local d = Hp.Datos(pl)
	if not d then return nil end
	local t
	if d.nivel and d.oro and d.diasNivel == d.diasOro then
		t = format(L["El nivel %d y el oro, %s."], d.nivel, enDias(d.diasOro))
	elseif d.nivel and d.oro then
		t = format(L["El nivel %d, %s; el oro, %s."], d.nivel, enDias(d.diasNivel), enDias(d.diasOro))
	elseif d.nivel then
		t = format(L["El nivel %d, %s."], d.nivel, enDias(d.diasNivel))
	else
		t = format(L["El oro que te falta, %s."], enDias(d.diasOro))
	end
	if not (d.hoyOro or d.hoyNivel) then return t end
	local oro, nivel = d.hoyOro and parteDeOro(d.hoyOro), d.hoyNivel and parteDeNivel(d.hoyNivel)
	local falta = oro and nivel and format(L["%s y %s"], oro, nivel) or oro or nivel
	return t .. " " .. (falta and format(L["Para hoy te falta: %s."], falta) or L["Lo de hoy ya está."])
end

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.DiasDeOro = Hp.DiasDeOro
