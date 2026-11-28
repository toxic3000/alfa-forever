-- Alfa - Comercio: las pestañas de las ventanas del juego (1.4.3). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic: «que las funcionalidades de las pestañas de subasta y demás no se
-- vean afectadas». Las pestañas del buzón (Buzón / Enviar), del comerciante
-- (Comerciante / Recompra) y de la subasta (Comprar / Vender / Subastas)
-- cuelgan BAJO su ventana. Una placa de Alfa anclada justo bajo la ventana
-- caía encima de ellas (la de «Tomar todo» del buzón, 1.3.2-1.4.2). Aquí se
-- mide dónde terminan las pestañas que se ven para poner lo de Alfa debajo.
-- Solo se leen posiciones (GetBottom, GetEffectiveScale): nada se engancha ni
-- se escribe en los marcos del juego.
--
--   M.PestanasDe(marco, prefijo, nombres) -> { pestaña, ... } (las que se ven)
--   M.BajoPestanas(marco, prefijo, nombres, propio) -> cuánto bajar (en la escala de `propio`)

local _, M = ...
local N = AlfaNucleo
local K = N.Kit

local type, ipairs, pairs, max, tonumber = type, ipairs, pairs, math.max, tonumber

local function num(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return tonumber(v)
end

local function escala(f, otra)
	local e = K and K.num and K.num(f and f.GetEffectiveScale and f:GetEffectiveScale(), otra or 1) or (otra or 1)
	if type(e) ~= "number" or e <= 0 then e = otra or 1 end
	return e
end

function M.PestanasDe(marco, prefijo, nombres)
	local out, vistos = {}, {}
	if type(marco) ~= "table" then return out end
	local function poner(t)
		if type(t) == "table" and not vistos[t] and t.IsShown and t:IsShown() and t.GetBottom then
			vistos[t] = true
			out[#out + 1] = t
		end
	end
	local tabs = rawget(marco, "Tabs")
	if type(tabs) == "table" then for _, t in pairs(tabs) do poner(t) end end
	for _, n in ipairs(nombres or {}) do poner(rawget(_G, n)) end
	if prefijo then for i = 1, 6 do poner(rawget(_G, prefijo .. i)) end end
	-- Aunque no se llamen como se espera (Forever puede nombrarlas distinto):
	-- todo lo que se ve y cuelga bajo el borde de la ventana (sus hijos y
	-- nietos) cuenta como pestaña.
	for _, t in ipairs(M.Colgantes(marco)) do poner(t) end
	return out
end

-- Los hijos (y nietos) de la ventana que se ven y bajan de su borde inferior.
function M.Colgantes(marco)
	local out = {}
	if type(marco) ~= "table" or not (marco.GetChildren and marco.GetBottom) then return out end
	local abajo = num(marco:GetBottom())
	if not abajo then return out end
	local function mirar(f, hondo)
		local ok, hijos = pcall(function() return { f:GetChildren() } end)
		if not ok then return end
		for _, h in ipairs(hijos) do
			if type(h) == "table" and h.IsShown and h:IsShown() and h.GetBottom then
				local b, t = num(h:GetBottom()), num(h.GetTop and h:GetTop())
				local w, al = num(h.GetWidth and h:GetWidth()) or 0, num(h.GetHeight and h:GetHeight()) or 0
				-- (lo que cubre toda la pantalla o es enorme no es una pestaña)
				if b and t and b < abajo - 1 and t > b and w > 0 and w < 400 and al < 120 then out[#out + 1] = h end
				if hondo < 2 then mirar(h, hondo + 1) end
			end
		end
	end
	mirar(marco, 1)
	return out
end

-- Lo que sobresalen las pestañas bajo la ventana, más un respiro. Sin
-- pestañas a la vista, 2 (como antes).
function M.BajoPestanas(marco, prefijo, nombres, propio)
	if type(marco) ~= "table" or not marco.GetBottom then return 2 end
	local eM = escala(marco)
	local eP = escala(propio, eM)
	local abajo = num(marco:GetBottom())
	if not abajo then return 2 end
	local bajan = 0
	for _, t in ipairs(M.PestanasDe(marco, prefijo, nombres)) do
		local b = num(t:GetBottom())
		if b then
			b = b * escala(t, eM) / eM
			bajan = max(bajan, abajo - b)
		end
	end
	if bajan <= 0 then return 2 end
	return bajan * eM / eP + 4
end

-- ¿El marco de Alfa cruza alguno de esos? (en píxeles de pantalla)
local function caja(f)
	if not (f and f.GetLeft) then return nil end
	local l, r, b, t = num(f:GetLeft()), num(f:GetRight()), num(f:GetBottom()), num(f:GetTop())
	if not (l and r and b and t) then return nil end
	local e = escala(f)
	return l * e, r * e, b * e, t * e
end
function M.CruzaAlgo(propio, lista)
	local l, r, b, t = caja(propio)
	if not l then return false end
	for _, f in ipairs(lista or {}) do
		local l2, r2, b2, t2 = caja(f)
		if l2 and l < r2 - 0.5 and l2 < r - 0.5 and b < t2 - 0.5 and b2 < t - 0.5 then return true, f end
	end
	return false
end
