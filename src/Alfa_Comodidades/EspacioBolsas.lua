-- Alfa - Comodidades: el botón de las bolsas casi llenas (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.bagSpace (prendido de fábrica): cuando en tus bolsas normales
-- quedan bolsas.avisoLibres casillas o menos (4 de fábrica; el MISMO umbral
-- del aviso de Bolsas, 1.5.7) y ese aviso está prendido, sale AlfaBagButton (el
-- mismo nombre: la tecla de siempre sirve) con las casillas libres y lo
-- primero que conviene tirar. 1.5.7 (P1, una sola voz): con el módulo Bolsas,
-- es lo mismo que nombra su aviso (AlfaBolsas.LoPrimero: lo que el
-- comerciante no compra, luego lo gris y la chatarra, por lo que te dan por
-- casilla), y el globo dice sus mismas palabras. Sin Bolsas, la regla de
-- antes: algo gris, o marcado como basura de calidad común o menos, el más
-- barato por casilla (sin valor de venta primero; sin saberlo aún, al final).
-- Nunca algo marcado para guardar o protegido por otro módulo (la guía, el
-- candado, lo que pide una misión: AlfaComodidades.Protegido), ni un objeto de
-- misión o que empieza una.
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
--   EB.Tocar() -> "listo" | "cursor" | "nada" | "ocupado" | "combate" | "apagado"
--   EB.HacerLugar(id) -> "cursor" | "nada" | "ocupado" | "combate"   (1.5.7: el botón del aviso
--                        de Bolsas, «Hacer lugar»: los dos toques de una vez sobre ese objeto)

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

-- 1.5.7 (P1): el umbral y el interruptor del aviso de Bolsas (antes, qol.bagsLow:
-- otro umbral, y el botón salía de la nada con 2 libres).
local function bolsasMod()
	local B = rawget(_G, "AlfaBolsas")
	return type(B) == "table" and type(B.LoPrimero) == "function" and B or nil
end
function EB.Umbral()
	local B = bolsasMod()
	if B and B.Umbral then return tonumber(B.Umbral()) or 4 end
	return tonumber(N.Ajuste("bolsas.avisoLibres")) or tonumber(N.Ajuste("inicio.bolsasLibres")) or 4
end
local function avisoPrendido()
	local B = bolsasMod()
	if B and B.Avisa then return B.Avisa() and true or false end
	return N.Ajuste("bolsas.avisoLleno") ~= false
end
function EB.Libres() return libres, total end
function EB.Bajo() return Ca.Activa("bagSpace") and avisoPrendido() and total > 0 and libres <= EB.Umbral() end
function EB.MasBarato() return barato end

local function deMision(bolsa, ranura)
	local C = cont()
	if not (C and C.GetContainerItemQuestInfo) then return false end
	local ok, q = pcall(C.GetContainerItemQuestInfo, bolsa, ranura)
	if not ok or type(q) ~= "table" then return false end
	return N.Leer(q.isQuestItem) == true or (num(q.questID) or 0) > 0
end

-- conBolsas: lo eligió Bolsas (gris, chatarra o sin valor): solo lo que nunca se tira.
local function sirve(info, bolsa, ranura, conBolsas)
	if type(info) ~= "table" or N.Leer(info.isLocked) then return false end
	local id = num(info.itemID)
	if not id or Ca.Protegido(id) then return false end
	if deMision(bolsa, ranura) then return false end
	if conBolsas then return true end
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

-- 1.5.7 (P1): con Bolsas, la casilla de lo primero que nombra su aviso (la
-- pila más chica de ese objeto: lo que menos pierdes). -> j | nil
local function deBolsas(C, id)
	local mejor
	for bolsa = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) + 1 do
		local okN, n = pcall(C.GetContainerNumSlots, bolsa)
		for ranura = 1, okN and num(n) or 0 do
			local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
			if ok and type(info) == "table" and num(info.itemID) == id and sirve(info, bolsa, ranura, true) then
				local cuantos = num(info.stackCount) or 1
				if not mejor or cuantos < mejor.cuantos then
					local p = N.Leer(info.hasNoValue) and 0 or precio(id)
					mejor = { bolsa = bolsa, ranura = ranura, id = id, cuantos = cuantos, valor = p and p * cuantos or huge,
						enlace = N.Leer(info.hyperlink), deBolsas = true }
				end
			end
		end
	end
	return mejor
end

function EB.Buscar()
	local C = cont()
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return nil end
	local B = bolsasMod()
	if B then
		for intento = 1, 2 do
			-- (1.8.2, 3: como pcall, pero en el repaso por partes el análisis de Bolsas puede seguir en otro cuadro)
			local okB, g, que = (N.LlamarCediendo or pcall)(B.LoPrimero, intento == 2)
			if okB and type(g) == "table" then
				if que ~= "tirar" and not g.chatarra then return nil end -- vale algo: el aviso dice «Llévame al comerciante»
				local j = deBolsas(C, g.id)
				if j then return j end
			elseif okB then
				break
			end
		end
	end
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
	-- 1.5.7 (P1): con Bolsas, las mismas palabras que su aviso.
	local B = bolsasMod()
	local dice
	if B and type(B.TextoAviso) == "function" then
		local ok, t = pcall(B.TextoAviso)
		dice = ok and t or nil
	end
	local j = barato
	if type(dice) == "string" and dice ~= "" and j and j.deBolsas then
		T:AddLine(dice, 1, 1, 1, true)
		T:AddLine(L["Dos clics lo ponen en tu cursor: suéltalo fuera de las bolsas y confirma."], 0.6, 0.6, 0.6)
		return
	end
	T:AddLine(format(L["Casillas libres: %d de %d"], libres, total), 1, 1, 1)
	if j then
		local v = j.valor < huge and (N.Dinero and N.Dinero(j.valor, true) or tostring(j.valor)) or "?"
		T:AddLine(format(L["Lo que menos vale: %s (%s)"], texto(j), v), 1, 1, 1)
		T:AddLine(L["Dos clics lo ponen en tu cursor: suéltalo fuera de las bolsas y confirma."], 0.6, 0.6, 0.6)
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
	boton.Etiqueta:SetText(estaListo() and L["Toca otra vez para tomarlo"] or "")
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
-- 1.5.9: siempre contesta: en tu cursor, o por qué no. -> "cursor" | "ocupado" | "combate"
local function levantar(j)
	local C = cont()
	if enCombate() then
		N.Imprimir(L["En combate no: hazlo al terminar la pelea."])
		return "combate"
	end
	local libre = not (GetCursorInfo and GetCursorInfo())
	if libre and C and C.PickupContainerItem then
		C.PickupContainerItem(j.bolsa, j.ranura)
		if (CursorHasItem and CursorHasItem()) or (GetCursorInfo and GetCursorInfo() == "item") then
			N.Imprimir(format(L["%s está en tu cursor: suéltalo fuera de las bolsas y el juego te pide confirmar para tirarlo."], texto(j)))
			return "cursor"
		end
	end
	N.Imprimir(L["Suelta lo que llevas en el cursor y toca otra vez."])
	return "ocupado"
end

-- 1.5.7 (P1): «Hacer lugar» del aviso de Bolsas: el aviso ya nombra el objeto
-- y el clic es tuyo, así que los dos toques van juntos. Lo pone en tu cursor;
-- tirarlo sigue siendo del juego (su cuadro de confirmar).
function EB.HacerLugar(id)
	if enCombate() then
		N.Imprimir(L["En combate no: hazlo al terminar la pelea."])
		return "combate"
	end
	local C = cont()
	local l, t = Ca.Libres()
	libres, total = l or libres, t or total
	local j = C and (tonumber(id) and deBolsas(C, tonumber(id)) or EB.Buscar()) or nil
	if not j then return "nada" end
	local r = levantar(j)
	if r ~= "cursor" then return r end
	listo = nil
	EB.Pronto()
	return r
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
		-- (j es de ahora: EB.Repasar acaba de mirar que siga ahí y que se pueda tirar. 1.5.9:
		-- antes se volvía a mirar con otra regla y, si no era gris, el segundo clic no hacía nada.)
		local r = levantar(j)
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

-- 1.8.2 (3): el repaso, por partes (EB.TOPE_MS por cuadro como mucho). En el juego, entrar con las bolsas casi llenas
-- daba un cuadro de 118 ms: «tarea comodidades.bolsas» se llevaba 66 (el análisis entero de Bolsas de un jalón, bajo
-- la pantalla de carga). Uno a la vez: lo que llegue mientras corre se repasa al acabar. Un clic tuyo (EB.Tocar) sigue
-- siendo de un jalón: ahí esperas la respuesta.
EB.TOPE_MS = 8
local repaso, otraVez = nil, false
local function repasarPorPartes()
	if repaso then
		otraVez = true
		return
	end
	if not N.EnPedazos then return M.Seguro(EB.Repasar) end
	local acabo = false
	local j = N.EnPedazos(EB.Repasar, { tope = EB.TOPE_MS, alAcabar = function()
		acabo, repaso = true, nil
		if otraVez then
			otraVez = false
			EB.Pronto()
		end
	end })
	if not acabo then repaso = j end
end
local function pronto() N.UnaSiNo("comodidades.bolsas", 0.2, repasarPorPartes) end
EB.Pronto = pronto

N.AlConectar(pronto)
N.Evento("BAG_UPDATE_DELAYED", pronto)
N.Evento("PLAYER_REGEN_ENABLED", function() if barato and not boton then pronto() end end)
N.Escuchar("ITEM_MARKS", pronto)
N.Escuchar("ALFA_HIDDEN", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.bagSpace" or ruta == "bolsas" or ruta == "bolsas.avisoLibres" or ruta == "bolsas.avisoLleno" then pronto() end
	if ruta == "" or ruta == "qol" or ruta == "qol.buttonScale" then acomodar() end
end)

-- 1.5.7 (P1): para el aviso de Bolsas («Hacer lugar») y para Hoy sin Bolsas
-- (lo que nombra su aviso es lo que tira el botón).
AlfaComodidades.HacerLugar = function(id) return EB.HacerLugar(id) end
AlfaComodidades.LoQueMenosVale = function()
	if enCombate() then return nil end
	return EB.Buscar()
end
