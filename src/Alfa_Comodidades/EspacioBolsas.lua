-- Alfa - Comodidades: el botón de las bolsas casi llenas (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.bagSpace (prendido de fábrica): cuando en tus bolsas normales
-- quedan qol.bagsLow casillas o menos (2 de fábrica), sale AlfaBagButton (el
-- mismo nombre: la tecla de siempre sirve) con las casillas libres y lo que
-- menos vale de tus bolsas para tirar: algo gris, o marcado como basura de
-- calidad común o menos. Nunca algo marcado para guardar o protegido por
-- otro módulo (la guía, el candado, lo que pide una misión: AlfaComodidades.
-- Protegido), ni un objeto de misión o que empieza una. Lo que vale es su
-- precio de venta por la pila (sin precio, nada; sin saberlo aún, al final).
-- Tirarlo pide dos toques (clic o tecla): el primero lo deja listo 5 s, el
-- segundo lo pone en tu cursor si sigue ahí (si lo moviste, el siguiente toque
-- empieza de nuevo); al soltarlo fuera de las bolsas, el juego pide confirmar y
-- lo tira él. 1.5.0 (la mancha del juego): Alfa nunca llama DeleteCursorItem
-- (HasRestrictions en la documentación del juego: desde un addon sale «Alfa_
-- Comodidades se ha bloqueado de una acción...»); el cuadro del juego, sí.
-- No es otro aviso de bolsas llenas (eso lo dice Alfa_Bolsas): es la mano
-- para hacer lugar. El lugar es por personaje (AlfaCharDB.qol.bagButtonPos).
-- Avisa BAG_SPACE cuando cambia lo que muestra.
--
--   EB.Libres() -> libres, total      EB.MasBarato() -> { bolsa, ranura, id, cuantos, valor, enlace } | nil
--   EB.Tocar() -> "listo" | "cursor" | "nada" | "ocupado" | "apagado"

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, ipairs, pairs, tonumber, rawget, pcall = type, ipairs, pairs, tonumber, rawget, pcall
local huge, format, floor = math.huge, string.format, math.floor

local EB = {}
M.EspacioBolsas = EB

local LISTO = 5 -- segundos que el primer toque deja listo el objeto
local GRIS, COMUN = 0, 1

local libres, total = 0, 0
local barato, listo
local firma
local boton

local function num(v) return N.LeerNumero(v) end
local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function EB.Umbral() return tonumber(N.Ajuste("qol.bagsLow")) or 0 end
function EB.Libres() return libres, total end
function EB.Bajo() return Ca.Activa("bagSpace") and total > 0 and libres <= EB.Umbral() end
function EB.MasBarato() return barato end

local function deMision(bolsa, ranura)
	local C = cont()
	if not (C and C.GetContainerItemQuestInfo) then return false end
	local ok, q = pcall(C.GetContainerItemQuestInfo, bolsa, ranura)
	if not ok or type(q) ~= "table" then return false end
	return N.Leer(q.isQuestItem) == true or (num(q.questID) or 0) > 0
end

local function sirve(info, bolsa, ranura)
	if type(info) ~= "table" or N.Leer(info.isLocked) then return false end
	local id = num(info.itemID)
	if not id or Ca.Protegido(id) then return false end
	if deMision(bolsa, ranura) then return false end
	local q = num(info.quality)
	if q == GRIS then return true end
	return Ca.Marca(id) == "junk" and q ~= nil and q <= COMUN
end
EB.Sirve = sirve

local function precio(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, nombre, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
	if not ok or nombre == nil then return nil end
	return num(venta) or 0
end

function EB.Buscar()
	local C = cont()
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return nil end
	local mejor, valor
	for bolsa = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) + 1 do
		local okN, n = pcall(C.GetContainerNumSlots, bolsa)
		for ranura = 1, okN and num(n) or 0 do
			local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
			if ok and sirve(info, bolsa, ranura) then
				local id = num(info.itemID)
				local cuantos = num(info.stackCount) or 1
				local v
				if N.Leer(info.hasNoValue) then v = 0 else
					local p = precio(id)
					v = p and p * cuantos or huge
				end
				if not mejor or v < valor then
					mejor = { bolsa = bolsa, ranura = ranura, id = id, cuantos = cuantos, valor = v, enlace = N.Leer(info.hyperlink) }
					valor = v
				end
			end
		end
	end
	return mejor
end

local function estaListo()
	return listo ~= nil and barato ~= nil and listo.bolsa == barato.bolsa and listo.ranura == barato.ranura and listo.id == barato.id
end
EB.EstaListo = estaListo

local function texto(j)
	local nombre = j.enlace or (L["Objeto"] .. " " .. j.id)
	if j.cuantos > 1 then nombre = nombre .. " x" .. j.cuantos end
	return nombre
end
EB.Texto = texto

---------------------------------------------------------------------------
-- El botón
---------------------------------------------------------------------------
local function lugar()
	local p = Ca.Estado().bagButtonPos
	if type(p) == "table" and type(p[1]) == "string" then return p end
	return { "CENTER", "CENTER", 260, -140 + 2 * 44 }
end

local function acomodar()
	if not boton then return end
	N.FueraDeCombate("comodidades.bolsas.lugar", function()
		local p = lugar()
		boton:SetScale(tonumber(N.Ajuste("qol.buttonScale")) or 1)
		boton:ClearAllPoints()
		boton:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	end)
end

local function globo(_, T)
	T:SetText(L["Hacer lugar en tus bolsas"])
	T:AddLine(format(L["Casillas libres: %d de %d"], libres, total), 1, 1, 1)
	local j = barato
	if j then
		local v = j.valor < huge and (N.Dinero and N.Dinero(j.valor, true) or tostring(j.valor)) or "?"
		T:AddLine(format(L["Lo que menos vale: %s (%s)"], texto(j), v), 1, 1, 1)
		T:AddLine(L["Dos clics para tirarlo."], 0.6, 0.6, 0.6)
	end
end

local function pintarBoton()
	if not boton then return end
	local j = barato
	if j then
		local Cl = N.Cliente or {}
		boton.Icono:SetTexture((Cl.IconoObjeto and Cl.IconoObjeto(j.id)) or "Interface\\Icons\\INV_Misc_Bag_08")
	end
	boton.Icono:SetDesaturated(not estaListo())
	boton.Cuenta:SetText(tostring(libres))
	boton.Etiqueta:SetText(estaListo() and L["Toca otra vez para tirarlo"] or "")
end

local function mostrar()
	if not boton then return end
	local ver = EB.Bajo() and barato ~= nil and not N.Oculto()
	N.FueraDeCombate("comodidades.bolsas.ver", function()
		if ver then boton:Show() else boton:Hide() end
	end)
	pintarBoton()
end

local function armar()
	if boton or enCombate() then return boton end
	local Bt = M.Botones
	if not (Bt and Bt.Nuevo) then return nil end
	local b = Bt.Nuevo("AlfaBagButton", globo)
	b:SetMovable(true)
	b:SetClampedToScreen(true)
	b:SetAttribute("type", nil)
	local moviendo = false
	b:SetScript("OnDragStart", function(self)
		if enCombate() or (N.ArrastreBloqueado and N.ArrastreBloqueado()) then return end
		moviendo = true
		self:StartMoving()
	end)
	b:SetScript("OnDragStop", function(self)
		if not moviendo then return end
		moviendo = false
		self:StopMovingOrSizing()
		local a, _, r, x, y = self:GetPoint(1)
		if a then Ca.Estado().bagButtonPos = { a, r, floor((x or 0) + 0.5), floor((y or 0) + 0.5) } end
	end)
	b:HookScript("PostClick", function(_, _, abajo)
		if abajo then return end
		M.Seguro(EB.Tocar)
	end)
	boton = b
	acomodar()
	return b
end
EB.Boton = function() return boton end

function EB.Repasar()
	if not Ca.Manda("bagSpace") then
		if boton then boton:Hide() end
		return
	end
	local l, t = Ca.Libres()
	libres, total = l or 0, t or 0
	barato = EB.Bajo() and EB.Buscar() or nil
	if barato and not boton then armar() end
	local j = barato
	local f = libres .. ":" .. total .. ":" .. (j and (j.bolsa .. "/" .. j.ranura .. "/" .. j.id .. "/" .. j.cuantos) or "-")
		.. ":" .. (estaListo() and "listo" or "") .. ":" .. (EB.Bajo() and "bajo" or "")
	if f ~= firma then
		firma = f
		N.Emitir("BAG_SPACE")
	end
	mostrar()
end

-- Lo pone en tu cursor (PickupContainerItem no tiene restricciones); tirarlo es
-- del juego: al soltarlo fuera de las bolsas sale su cuadro de confirmar.
local function levantar(j)
	local C = cont()
	if not (C and C.PickupContainerItem) then return false end
	if GetCursorInfo and GetCursorInfo() then return false end
	if enCombate() then return false end
	C.PickupContainerItem(j.bolsa, j.ranura)
	return (CursorHasItem and CursorHasItem()) or (GetCursorInfo and GetCursorInfo() == "item") or false
end

function EB.Tocar()
	if not Ca.Activa("bagSpace") then return "apagado" end
	EB.Repasar()
	local j = barato
	if not j then
		listo = nil
		return "nada"
	end
	local ahora = GetTime and GetTime() or 0
	if estaListo() and ahora - listo.en <= LISTO then
		listo = nil
		local C = cont()
		local ok, info = false, nil
		if C and C.GetContainerItemInfo then ok, info = pcall(C.GetContainerItemInfo, j.bolsa, j.ranura) end
		local r = "ocupado"
		if ok and type(info) == "table" and num(info.itemID) == j.id and sirve(info, j.bolsa, j.ranura) and levantar(j) then
			N.Imprimir(format(L["%s está en tu cursor: suéltalo fuera de las bolsas y el juego te pide confirmar para tirarlo."], texto(j)))
			r = "cursor"
		end
		EB.Repasar()
		return r
	end
	local este = { bolsa = j.bolsa, ranura = j.ranura, id = j.id, en = ahora }
	listo = este
	N.Despues(LISTO, function()
		if listo == este then
			listo = nil
			EB.Repasar()
		end
	end)
	EB.Repasar()
	return "listo"
end

local function pronto() N.UnaSiNo("comodidades.bolsas", 0.2, function() M.Seguro(EB.Repasar) end) end
EB.Pronto = pronto

N.AlConectar(pronto)
N.Evento("BAG_UPDATE_DELAYED", pronto)
N.Evento("PLAYER_REGEN_ENABLED", function() if barato and not boton then pronto() end end)
N.Escuchar("ITEM_MARKS", pronto)
N.Escuchar("ALFA_HIDDEN", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.bagSpace" or ruta == "qol.bagsLow" then pronto() end
	if ruta == "" or ruta == "qol" or ruta == "qol.buttonScale" then acomodar() end
end)
