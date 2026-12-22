-- Alfa - Bolsas: lo que se abre y las recetas que ya puedes aprender, marcados en tus bolsas (toxic3000 / La Jauría).
-- GPL-3.0. 1.4.0 (diario, 92 y 93); 1.9.1 (35): una marca en el objeto, sin aviso.
--
-- Dos cosas que se quedan olvidadas en las bolsas ocupando lugar:
--   * lo que se abre (almejas, bolsitas, cajas ya forzadas, regalos): el
--     juego lo marca con hasLoot (C_Container.GetContainerItemInfo);
--   * las recetas que ya puedes aprender: clase de objeto 9 (Receta), sin el
--     «Ya lo conoces» del juego (ITEM_SPELL_KNOWN) y sin requisitos en rojo en
--     su cuadro (C_TooltipInfo.GetBagItem, el mismo que ve el jugador).
-- Hasta la 1.9.0 salía un aviso con «Abrir» o «Aprender» (y en la 1.7.8 hubo que frenarlo: en una mazmorra no paraba).
-- El juego ya lo hace con un clic derecho: lo que faltaba era verlo. Ahora el objeto lleva una marca en la esquina de
-- arriba a la izquierda (la de la flecha de mejora, que nunca toca a estos), en las bolsas de Alfa (Botones.lua) y en
-- las del juego (Ab.Juego). Nada en pelea (la marca espera al final); lo que tiene candado no se marca. Ajuste
-- bolsas.porAbrir (sí).
--
--   Ab.Revisar() -> { abrir = { { id, bolsa, casilla, cuantos, link } }, aprender = { ... }, marcas = { [bolsa*1000+casilla] = tipo } }
--   Ab.Pendientes(tipo) -> lista        Ab.Marca(bolsa, casilla) -> "abrir" | "aprender" | nil
--   Ab.ICONO[tipo]    Ab.RevisarAhora() (relee y repinta si algo cambió)    Ab.Juego() -> marcas en las bolsas del juego

local ADDON, M = ...
local N, L = M.N, M.L
local D = M.Datos
local K = N.Kit

local type, ipairs, pairs, pcall, rawget = type, ipairs, pairs, pcall, rawget
local floor, max = math.floor, math.max

local Ab = {}
M.Abrir = Ab

local RECETA = 9 -- Enum.ItemClass.Recipe

local function encendido() return M.Get("porAbrir") ~= false end

-- 1.8.4 (extra 1): una sola lectura de las bolsas para todos (Nucleo/Bolsas.lua).
local function info(bolsa, casilla) return N.BolsaInfo(bolsa, casilla) end

local function numCasillas(bolsa) return N.BolsaCasillas(bolsa) end

local function claseDe(id)
	local CI = rawget(_G, "C_Item")
	local f = CI and CI.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, clase = pcall(f, id)
	return ok and M.Num(clase) or nil
end

local function conCandado(bolsa, casilla)
	local c = M.Candado
	return c and c.TieneCasilla and c.TieneCasilla(bolsa, casilla) and true or false
end

-- El color de una línea del cuadro: -> r, g, b
local function colorDe(c)
	if type(c) ~= "table" then return nil end
	if type(c.GetRGB) == "function" then
		local ok, r, g, b = pcall(c.GetRGB, c)
		if ok then return M.Num(r), M.Num(g), M.Num(b) end
	end
	return M.Num(c.r), M.Num(c.g), M.Num(c.b)
end

-- ¿La receta de esa casilla se puede aprender ya? -> true | false | nil (no se sabe)
function Ab.SePuedeAprender(bolsa, casilla)
	local T = rawget(_G, "C_TooltipInfo")
	if not (T and type(T.GetBagItem) == "function") then return nil end
	local ok, datos = pcall(T.GetBagItem, bolsa, casilla)
	if not ok or type(datos) ~= "table" or type(datos.lines) ~= "table" then return nil end
	local conocida = M.Texto(rawget(_G, "ITEM_SPELL_KNOWN"))
	for _, l in ipairs(datos.lines) do
		if type(l) == "table" then
			local t = M.Texto(l.leftText)
			if t and conocida and t == conocida then return false end
			local r, g, b = colorDe(l.leftColor)
			if r and g and b and r > 0.9 and g < 0.2 and b < 0.2 then return false end
			r, g, b = colorDe(l.rightColor)
			if r and g and b and r > 0.9 and g < 0.2 and b < 0.2 then return false end
		end
	end
	return true
end

function Ab.Revisar()
	local out = { abrir = {}, aprender = {}, marcas = {}, ids = {} }
	local vistos = { abrir = {}, aprender = {} }
	for _, bolsa in ipairs(D.BOLSAS) do
		for casilla = 1, numCasillas(bolsa) do
			local i = info(bolsa, casilla)
			local id = i and M.Num(i.itemID)
			if id and not N.Si(i.isLocked) and not conCandado(bolsa, casilla) then
				local tipo
				if N.Si(i.hasLoot) then
					tipo = "abrir"
				elseif claseDe(id) == RECETA and Ab.SePuedeAprender(bolsa, casilla) then
					tipo = "aprender"
				end
				if tipo then
					out.marcas[bolsa * 1000 + casilla], out.ids[bolsa * 1000 + casilla] = tipo, id
					local cuantos = M.Num(i.stackCount) or 1
					local e = vistos[tipo][id]
					if e then
						e.cuantos = e.cuantos + cuantos
					else
						e = { id = id, bolsa = bolsa, casilla = casilla, cuantos = cuantos, link = M.Texto(i.hyperlink), icono = M.Leer(i.iconFileID) }
						vistos[tipo][id] = e
						out[tipo][#out[tipo] + 1] = e
					end
				end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.9.1 (35): la marca en el objeto
---------------------------------------------------------------------------
local pend = { abrir = {}, aprender = {}, marcas = {}, ids = {} }
Ab.ICONO = { abrir = "ic-mas", aprender = "ic-oficios" }

function Ab.Pendientes(tipo) return pend[tipo] or {} end
function Ab.Marca(bolsa, casilla)
	if type(bolsa) ~= "number" or type(casilla) ~= "number" or not encendido() then return nil end
	local k = bolsa * 1000 + casilla
	if not pend.marcas[k] then return nil end
	-- (en pelea no se vuelve a mirar: si en esa casilla ya hay otra cosa, la marca no es suya)
	local i = info(bolsa, casilla)
	if not i or M.Num(i.itemID) ~= pend.ids[k] then return nil end
	return pend.marcas[k]
end

-- Una marca (icono y su fondo) sobre `capa`, en la esquina de arriba a la izquierda de `b`. -> textura
function Ab.CrearMarca(capa, b)
	local t = capa:CreateTexture(nil, "OVERLAY", nil, 7)
	t:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	local fondo = capa:CreateTexture(nil, "OVERLAY", nil, 6)
	fondo:SetTexture("Interface\\Buttons\\WHITE8x8")
	fondo:SetVertexColor(0, 0, 0, 0.65)
	fondo:SetPoint("TOPLEFT", t, "TOPLEFT", -1, 1)
	fondo:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 1, -1)
	t.fondo = fondo
	t:Hide()
	fondo:Hide()
	return t
end
function Ab.PonerMarca(t, tipo, tam)
	if not t then return end
	if tipo then
		local lado = max(11, floor((tam or 36) * 0.36 + 0.5))
		t:SetTexture(K.Ruta(Ab.ICONO[tipo]))
		t:SetSize(lado, lado)
		t:SetVertexColor(M.Acento())
	end
	t:SetShown(tipo and true or false)
	t.fondo:SetShown(tipo and true or false)
end

-- Las bolsas del juego (si Alfa no las reemplaza): la misma marca.
local juego = setmetatable({}, { __mode = "k" }) -- botón del juego -> textura
function Ab.Juego()
	local R, Cd = M.Reemplazo, M.Candado
	local n = 0
	if (R and R.Activo and R.Activo()) or not (Cd and Cd.BotonesJuego) then
		for _, t in pairs(juego) do Ab.PonerMarca(t, nil) end
		return n
	end
	for _, b in ipairs(Cd.BotonesJuego()) do
		local tipo = Ab.Marca(Cd.BolsaDe(b), b.GetID and M.Num(b:GetID()))
		if tipo and not juego[b] then
			local capa = CreateFrame("Frame", nil, b)
			capa:SetAllPoints(b)
			capa:SetFrameLevel(b:GetFrameLevel() + 3)
			juego[b] = Ab.CrearMarca(capa, b)
		end
		if juego[b] then Ab.PonerMarca(juego[b], tipo, M.Num(b:GetWidth())) end
		if tipo then n = n + 1 end
	end
	return n
end

local function iguales(a, b)
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k, v in pairs(b) do if a[k] ~= v then return false end end
	return true
end

local function revisar()
	if M.EnCombate() then return end
	local r = encendido() and Ab.Revisar() or { abrir = {}, aprender = {}, marcas = {} }
	local igual = iguales(pend.marcas, r.marcas)
	pend = r
	if not igual and M.Ventana and M.Ventana.Repasar then M.Ventana.Repasar() end
	Ab.Juego()
end
Ab.RevisarAhora = revisar

-- Un instante después del último cambio (una vez por ráfaga de botín) y nunca en pelea.
local function pronto()
	N.Una("bolsas.porAbrir", 0.4, function()
		-- (en pelea solo se quita la marca de lo que ya no está; lo que se abre se mira al acabar)
		if M.EnCombate() then M.Seguro(Ab.Juego) N.FueraDeCombate("bolsas.porAbrir", pronto) return end
		revisar()
	end)
end
N.Evento("BAG_UPDATE_DELAYED", pronto)
N.Evento("PLAYER_ENTERING_WORLD", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == M.ID or ruta == M.ID .. ".porAbrir" then pronto() end
end)
for _, cual in ipairs({ "ToggleAllBags", "ToggleBackpack", "ToggleBag", "OpenAllBags", "OpenBackpack", "OpenBag" }) do
	if type(rawget(_G, cual)) == "function" and hooksecurefunc then
		hooksecurefunc(cual, function() N.Una("bolsas.porAbrir.juego", 0.1, function() M.Seguro(Ab.Juego) end) end)
	end
end
