-- Alfa - Comodidades: no pierdas lo que una misión pide (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos avisos, con lo que tu registro aún pide juntar (MisionesDatos.lua, Md.Necesita):
--   * qol.questSellWarning (de fábrica, sí): vendiste en un comerciante algo
--     que una misión todavía pide. «Vendiste [Ojo de múrloc], que «Caldo de
--     múrloc» todavía pide. ¿Lo recompras por 3c?». «Sí» lo recompra de la
--     lista de recompra del comerciante (cuesta lo que te pagó). La venta es del
--     juego y un addon no la puede frenar: se cuentan tus bolsas al abrir el
--     comerciante y tras cada cambio, y si bajó algo que está en la recompra,
--     se pregunta. Nada se compra sin tu clic.
--   * al borrar: los cuatro cuadros de borrar del juego suman «Lo pide: «…»»
--     si lo que llevas en el cursor lo pide una misión (Alfa_Bolsas/Candado.lua
--     ya canceló antes lo que tiene candado). Solo se agrega texto al cuadro que
--     el juego ya mostró (hooksecurefunc: nunca toca a quien llama).
-- Con la interfaz de mando de Forever (el mando es dueño de esos cuadros), nada.
--
--   Av.Contar() -> { [id] = cuantos }   lo que una misión pide, en tus bolsas
--   Av.Revisar()                        compara con lo de antes y pregunta (el banco)
--   Av.Abierto(si)                      el comerciante abierto o cerrado (el banco)
--   Av.Borrar(cuadro)                   el texto en el cuadro de borrar (el banco)

local ADDON, M = ...
local N, L = M.N, M.L
local Md = M.MisionesDatos

local type, pairs, ipairs, pcall, rawget, tonumber, tostring, format, concat = type, pairs, ipairs, pcall, rawget, tonumber, tostring, string.format, table.concat
local max = math.max

local Av = {}
M.MisionesAvisos = Av

local CUADRO = "ALFA_QUEST_BUYBACK"
local ESPERA = 0.3 -- la lista de recompra llega después del cambio de bolsas

local function conMando()
	return N.MandoActivo and N.MandoActivo() and true or false
end

local function vigila()
	return Md.Manda() and N.Ajuste("qol.questSellWarning") ~= false and not conMando()
end

---------------------------------------------------------------------------
-- Vender
---------------------------------------------------------------------------
local abierto, antes, esperando = false, nil, false

local function C() return rawget(_G, "C_Container") end

function Av.Contar()
	local out = {}
	local Cc = C()
	if not (Cc and Cc.GetContainerNumSlots and Cc.GetContainerItemInfo) then return out end
	for bolsa = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) do
		local ok, n = pcall(Cc.GetContainerNumSlots, bolsa)
		for ranura = 1, ok and tonumber(n) or 0 do
			local okI, info = pcall(Cc.GetContainerItemInfo, bolsa, ranura)
			local id = okI and type(info) == "table" and tonumber(info.itemID) or nil
			if id and Md.Necesita(id) then out[id] = (out[id] or 0) + (tonumber(info.stackCount) or 1) end
		end
	end
	return out
end

local function idDe(enlace)
	return type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")) or nil
end

-- La más nueva de la lista de recompra con ese objeto -> índice, enlace, precio
local function enRecompra(item)
	if not (GetNumBuybackItems and GetBuybackItemLink and GetBuybackItemInfo) then return nil end
	for i = (tonumber(GetNumBuybackItems()) or 0), 1, -1 do
		local enlace = GetBuybackItemLink(i)
		if idDe(enlace) == item then
			local _, _, precio = GetBuybackItemInfo(i)
			return i, enlace, tonumber(precio) or 0
		end
	end
	return nil
end

local function monedas(cobre)
	local t = N.Dinero and N.Dinero(cobre, true)
	if type(t) ~= "string" and GetCoinTextureString then t = GetCoinTextureString(cobre) end
	return type(t) == "string" and t or tostring(cobre)
end

local function recomprar(item)
	local i, _, precio = enRecompra(item)
	if not i then
		N.Imprimir(L["Ya no está en la lista de recompra del comerciante."])
	elseif (GetMoney and GetMoney() or 0) < precio then
		N.Imprimir(L["No te alcanza para recomprarlo."])
	elseif BuybackItem then
		BuybackItem(i)
	end
end

local function preguntar(item)
	if not (abierto and StaticPopupDialogs and StaticPopup_Show) then return false end
	local i, enlace, precio = enRecompra(item)
	if not i then return false end
	local titulos = Md.Titulos(item)
	if #titulos == 0 then return false end
	if not StaticPopupDialogs[CUADRO] then
		StaticPopupDialogs[CUADRO] = {
			text = "%s", button1 = YES, button2 = NO,
			OnAccept = function(_, dato) recomprar(dato) end,
			timeout = 0, whileDead = false, hideOnEscape = true, preferredIndex = 3,
		}
	end
	StaticPopup_Show(CUADRO, format(L["Vendiste %s, que %s todavía pide. ¿Lo recompras por %s?"], enlace, concat(titulos, ", "), monedas(precio)), nil, item)
	return true
end

function Av.Revisar()
	if not (abierto and antes and vigila()) then return false end
	local ahora, eran = Av.Contar(), antes
	antes = ahora
	for id, n in pairs(eran) do
		if (ahora[id] or 0) < n then return preguntar(id) end
	end
	return false
end

function Av.Abierto(si)
	abierto = si and true or false
	antes = (abierto and vigila()) and Av.Contar() or nil
	if not abierto then
		esperando = false
		if StaticPopup_Hide then StaticPopup_Hide(CUADRO) end
	end
end

N.Evento("MERCHANT_SHOW", function() Av.Abierto(true) end)
N.Evento("MERCHANT_CLOSED", function() Av.Abierto(false) end)
N.Evento("BAG_UPDATE_DELAYED", function()
	if esperando or not (abierto and antes) then return end
	esperando = true
	N.Despues(ESPERA, function()
		esperando = false
		N.Intentar("comodidades.misionesAvisos", Av.Revisar)
	end)
end)

---------------------------------------------------------------------------
-- Borrar
---------------------------------------------------------------------------
local BORRAR = { DELETE_ITEM = true, DELETE_GOOD_ITEM = true, DELETE_QUEST_ITEM = true, DELETE_GOOD_QUEST_ITEM = true }

local function enCursor()
	if not GetCursorInfo then return nil end
	local tipo, id = GetCursorInfo()
	if tipo == "item" and type(id) == "number" then return id end
	return nil
end

function Av.Borrar(cuadro)
	if not BORRAR[cuadro] or not Md.Manda() or conMando() then return false end
	local id = enCursor()
	local titulos = id and Md.Titulos(id) or {}
	if #titulos == 0 then return false end
	local d = StaticPopup_FindVisible and StaticPopup_FindVisible(cuadro)
	local texto = d and (d.text or d.Text)
	if not (texto and texto.GetText and texto.SetText) then return false end
	local alto, altoTexto = d:GetHeight(), texto:GetStringHeight()
	texto:SetText((texto:GetText() or "") .. "\n\n|cffffd100" .. L["Lo pide:"] .. " " .. concat(titulos, ", ") .. "|r")
	if type(d.Resize) == "function" then pcall(d.Resize, d) end
	if StaticPopup_Resize and d:GetHeight() == alto then pcall(StaticPopup_Resize, d, cuadro) end
	-- (si el juego no lo volvió a medir, crece lo que creció el texto: los botones quedan dentro)
	if d:GetHeight() == alto then d:SetHeight(alto + max(0, texto:GetStringHeight() - altoTexto)) end
	return true
end

if hooksecurefunc and StaticPopup_Show then
	hooksecurefunc("StaticPopup_Show", function(cuadro) pcall(Av.Borrar, cuadro) end)
end
