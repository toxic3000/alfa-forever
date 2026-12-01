-- Alfa - Comodidades: las recompensas de misión, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con el juicio de equipo de Alfa (N.Equipo, Alfa_Builds/Puntaje.lua): todo
-- Alfa dice lo mismo de una pieza (el globo, las bolsas, las recompensas).
--   qol.rewardHighlight  en las recompensas para elegir: una flecha en cada
--                        mejora, un marco de acento en la mejor de dos o más y
--                        una moneda en la que más vale al venderla.
--   qol.rewardAutoPick   (apagado) al entregar, toma la mejor. Mayús: eliges tú.
--   qol.rewardEquip      (apagado) lo que te da una entrega y es mejora se pone
--                        en cuanto llega a tus bolsas, fuera de combate, una
--                        pieza a la vez. Mayús al entregar: nada.
-- La mejor: la mejora más grande (EsMejora); sin mejoras, la que más vale
-- (precio de venta por la pila). Con datos a medias se espera (se reintenta
-- unas veces); nunca se elige a ciegas.
--
-- Cliente (QuestInfo.lua, QuestFrame.lua): GetNumQuestChoices,
-- GetQuestItemInfo("choice", i), GetQuestItemLink, GetNumQuestLogChoices,
-- GetQuestLogChoiceInfo, GetQuestLogItemLink, GetQuestMoneyToGet,
-- GetQuestReward (gancho seguro), GetNumQuestRewards; QuestInfoFrame.
-- rewardsFrame.RewardButtons (type "choice", objectType "item", su Icon);
-- C_Item.EquipItemByName.
--
--   Rc.Leer(delDiario) -> lista, completa, conPrecio
--       lista[i] = { index, link, itemID, count, value, upgrade, delta }
--   Rc.Ordenar(lista) -> { indice, ... }, "upgrade" | "value"
--   Rc.Marcar() -> true (marcó la mejor) | false | nil (no hay mejor)
--   Rc.Pendiente(id) -> bool   (una pieza que Alfa está por ponerte)
--   Rc.Lugar(enlace) -> ranura, pct | nil   (dónde va una mejora y cuánto gana)

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pairs, ipairs, pcall, rawget, tonumber, format, sort = type, pairs, ipairs, pcall, rawget, tonumber, string.format, table.sort

local Rc = {}
M.Recompensas = Rc

local REINTENTOS, ESPERA = 3, 0.3
local INSIGNIA, ARO, ICONO = 20, 2, 39
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local PRINCIPAL, SEGUNDA, DOS_MANOS = 16, 17, 17
local MANO = { [13] = PRINCIPAL, [21] = PRINCIPAL, [14] = SEGUNDA, [22] = SEGUNDA, [23] = SEGUNDA }

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function llamar(n, ...)
	local f = juego(n)
	if not f then return nil end
	local ok, a, b, c, d, e, f2 = pcall(f, ...)
	if ok then return a, b, c, d, e, f2 end
	return nil
end

-- El juicio de equipo, si está (Builds apagado: sin mejoras, solo precios).
function Rc.Equipo()
	local E = N.Equipo
	if not (type(E) == "table" and E.EsMejora and E.Comparar) then return nil end
	if E.Activo and not E.Activo() then return nil end
	return E
end

local function precio(x)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or juego("GetItemInfo")
	if not (x and f) then return nil end
	local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, x)
	return ok and num(venta) or nil
end

local function cuantas(delDiario)
	if delDiario then
		local Q = rawget(_G, "C_QuestLog")
		local q = type(Q) == "table" and Q.GetSelectedQuest and num(select(2, pcall(Q.GetSelectedQuest)))
		return num(llamar("GetNumQuestLogChoices", q, true)) or 0
	end
	return num(llamar("GetNumQuestChoices")) or 0
end

local function opcion(i, delDiario)
	local _, cuenta, id, enlace
	if delDiario then
		_, _, cuenta, _, _, id = llamar("GetQuestLogChoiceInfo", i)
		enlace = llamar("GetQuestLogItemLink", "choice", i)
	else
		_, _, cuenta, _, _, id = llamar("GetQuestItemInfo", "choice", i)
		enlace = llamar("GetQuestItemLink", "choice", i)
	end
	enlace = N.Leer(enlace)
	return type(enlace) == "string" and enlace or nil, num(cuenta), num(id)
end

-- Lo que el juicio no puntúa a propósito (bolsas, camisas, tabardos,
-- consumibles): una respuesta, no una espera.
local function sinPuntos(E, x)
	local CI = rawget(_G, "C_Item")
	if not (type(CI) == "table" and CI.GetItemInfoInstant) then return false end
	local ok, _, _, _, loc = pcall(CI.GetItemInfoInstant, x)
	loc = ok and N.Leer(loc)
	if type(loc) ~= "string" then return false end
	if loc == "" or loc == "INVTYPE_NON_EQUIP_IGNORE" then return true end
	local inv = E.INV and E.INV[loc]
	return inv == nil or (E.Ranuras and E.Ranuras(inv) == nil)
end

function Rc.Leer(delDiario)
	local n = cuantas(delDiario)
	local lista, completa, conPrecio = {}, true, true
	local E = Rc.Equipo()
	for i = 1, n do
		local enlace, cuenta, id = opcion(i, delDiario)
		local p = precio(enlace or id)
		if not enlace or p == nil then completa, conPrecio = false, false end
		local pila = (cuenta and cuenta > 0) and cuenta or 1
		local c = { index = i, link = enlace, itemID = id, count = cuenta or 1, value = (p or 0) * pila }
		local x = enlace or (id and id > 0 and ("item:" .. id)) or nil
		if E and x then
			local okM, si, delta = pcall(E.EsMejora, x)
			local okC, r = pcall(E.Comparar, x)
			r = okC and r or nil
			-- 1.5.1: EsMejora da «false» sin cuánto cuando la pieza no es mejora
			-- (aunque la puedas usar): el cuánto sale del juicio (r.delta). Antes la
			-- lista quedaba «a medias» y no se tomaba ni se marcaba nada.
			c.upgrade = okM and si and true or false
			c.delta = (okM and tonumber(delta)) or (r and tonumber(r.delta)) or nil
			if (not r and not sinPuntos(E, x)) or (r and r.usable and r.delta == nil and c.delta == nil) then completa = false end
		elseif E then
			completa = false
		end
		lista[i] = c
	end
	return lista, completa, conPrecio
end

local function esMejora(c) return c.upgrade and (c.delta or 0) > 0 or false end

function Rc.Ordenar(lista)
	local alguna = false
	for _, c in ipairs(lista) do if esMejora(c) then alguna = true end end
	local orden = {}
	for i = 1, #lista do orden[i] = lista[i] end
	sort(orden, function(a, b)
		if alguna then
			local da, db = esMejora(a) and a.delta or -1, esMejora(b) and b.delta or -1
			if da ~= db then return da > db end
		end
		if (a.value or 0) ~= (b.value or 0) then return (a.value or 0) > (b.value or 0) end
		return a.index < b.index
	end)
	local out = {}
	for i = 1, #orden do out[i] = orden[i].index end
	return out, alguna and "upgrade" or "value"
end

---------------------------------------------------------------------------
-- Las marcas sobre el ícono de cada recompensa (nada sobre el nombre).
---------------------------------------------------------------------------
local marcas = {}

local function orillas(m, sub)
	local e = {}
	for k = 1, 4 do
		local t = m:CreateTexture(nil, "OVERLAY", nil, sub)
		t:SetColorTexture(1, 1, 1, 1)
		e[k] = t
	end
	return e
end
local function acomodarOrillas(e, m, fuera, w)
	local a, b, i, d = e[1], e[2], e[3], e[4]
	a:ClearAllPoints() a:SetPoint("TOPLEFT", m, "TOPLEFT", -fuera, fuera) a:SetPoint("TOPRIGHT", m, "TOPRIGHT", fuera, fuera) a:SetHeight(w)
	b:ClearAllPoints() b:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", -fuera, -fuera) b:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", fuera, -fuera) b:SetHeight(w)
	i:ClearAllPoints() i:SetPoint("TOPLEFT", a, "BOTTOMLEFT") i:SetPoint("BOTTOMLEFT", b, "TOPLEFT") i:SetWidth(w)
	d:ClearAllPoints() d:SetPoint("TOPRIGHT", a, "BOTTOMRIGHT") d:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT") d:SetWidth(w)
end

local function pintarMarca(m)
	local K = N.Kit
	m.Flecha:SetVertexColor(K.Color("exito"))
	local r, g, b = K.Acento()
	m.Moneda:SetVertexColor(r, g, b, 1)
	for k = 1, 4 do m.Aro[k]:SetVertexColor(r, g, b, 1) end
	local sr, sg, sb = K.Color("velo")
	for k = 1, 4 do m.Linea[k]:SetVertexColor(sr, sg, sb, 0.85) end
	local px = K.Pixel(m)
	acomodarOrillas(m.Linea, m, px, px)
end

local function marcaDe(b)
	local m = marcas[b]
	if m then return m end
	m = CreateFrame("Frame", nil, b)
	m:SetFrameLevel((b:GetFrameLevel() or 1) + 3)
	if N.Kit.SinRaton then N.Kit.SinRaton(m, "comodidades.recompensa") else m:EnableMouse(false) end
	local ic = b.Icon
	if ic then
		m:SetPoint("TOPLEFT", ic, "TOPLEFT", -ARO, ARO)
		m:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", ARO, -ARO)
	else
		m:SetPoint("TOPLEFT", b, "TOPLEFT", -ARO, ARO)
		m:SetSize(ICONO + 2 * ARO, ICONO + 2 * ARO)
	end
	m.Linea = orillas(m, 0)
	m.Aro = orillas(m, 1)
	acomodarOrillas(m.Aro, m, 0, ARO)
	m.Flecha = m:CreateTexture(nil, "OVERLAY", nil, 2)
	m.Flecha:SetSize(INSIGNIA, INSIGNIA)
	m.Flecha:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
	m.Flecha:SetTexture(MEDIA .. "com-subir")
	m.Moneda = m:CreateTexture(nil, "OVERLAY", nil, 2)
	m.Moneda:SetSize(INSIGNIA - 4, INSIGNIA - 4)
	m.Moneda:SetPoint("TOPRIGHT", m, "TOPRIGHT", -2, -2)
	m.Moneda:SetTexture(MEDIA .. "com-moneda")
	marcas[b] = m
	N.Kit.Pintar(m, pintarMarca)
	return m
end

local function mostrar(b, sube, moneda, mejor)
	local m = marcaDe(b)
	m.sube, m.moneda, m.mejor = sube, moneda, mejor
	m.Flecha:SetShown(sube and true or false)
	m.Moneda:SetShown(moneda and true or false)
	for k = 1, 4 do m.Aro[k]:SetShown(mejor) m.Linea[k]:SetShown(mejor) end
	pintarMarca(m)
	m:Show()
end

function Rc.OcultarMarcas() for _, m in pairs(marcas) do m:Hide() end end

local function panel()
	local QI = rawget(_G, "QuestInfoFrame")
	local f = (type(QI) == "table" and QI.rewardsFrame) or rawget(_G, "QuestInfoRewardsFrame")
	if not (type(f) == "table" and type(f.RewardButtons) == "table") then return nil end
	if f.IsShown and not f:IsShown() then return nil end
	return f
end

local function botones(f)
	local out = {}
	for _, b in pairs(f.RewardButtons) do
		if b and b.type == "choice" and (b.objectType == nil or b.objectType == "item") and b.IsShown and b:IsShown() then
			out[b:GetID()] = b
		end
	end
	return out
end

local turno = 0
Rc.mejor, Rc.por = nil, nil

function Rc.Marcar()
	Rc.OcultarMarcas()
	if not Ca.Activa("rewardHighlight") or N.Oculto() then return nil end
	local f = panel()
	if not f then return nil end
	local QI = rawget(_G, "QuestInfoFrame")
	local delDiario = type(QI) == "table" and QI.questLog and true or false
	local lista, completa, conPrecio = Rc.Leer(delDiario)
	if #lista == 0 then return nil end
	local mejor
	if #lista >= 2 then
		if completa then mejor = Rc.Ordenar(lista)[1]
		elseif not delDiario and Rc.mejor then mejor = Rc.mejor end
	end
	local tope = 0
	if #lista >= 2 and conPrecio then
		for _, c in ipairs(lista) do if c.value > tope then tope = c.value end end
	end
	local bs = botones(f)
	local marcada = mejor and false or nil
	for i, c in ipairs(lista) do
		local b = bs[i]
		if b then
			local sube, esMejor, moneda = esMejora(c), i == mejor, tope > 0 and c.value == tope
			if sube or esMejor or moneda then
				mostrar(b, sube, moneda, esMejor)
				if esMejor then marcada = true end
			end
		end
	end
	return marcada
end

local pendiente = false
function Rc.Pronto()
	if pendiente then return end
	pendiente = true
	N.Despues(0, function() pendiente = false N.LlamarProtegido(Rc.Marcar) end)
end

local function idMision()
	local q = num(llamar("GetQuestID"))
	return q and q > 0 and q or nil
end

local function puedeTomar(t, q)
	return t == turno and q and idMision() == q and Ca.Activa("rewardAutoPick") and not Ca.Mayus()
end

local function evaluar(t, intento, q)
	if t ~= turno or (q and idMision() ~= q) then return end
	local lista, completa = Rc.Leer(false)
	if #lista < 2 then Rc.Marcar() return end
	if not completa and intento < REINTENTOS then
		if intento == 0 then Rc.Marcar() end
		N.Despues(ESPERA, function() evaluar(t, intento + 1, q) end)
		return
	end
	if not completa then Rc.Marcar() return end -- (a medias: eliges tú)
	local orden, por = Rc.Ordenar(lista)
	local mejor = orden[1]
	Rc.mejor, Rc.por = mejor, por
	local porque = por == "upgrade" and L["mejora"] or L["la que más vale"]
	if puedeTomar(t, q) and (num(llamar("GetQuestMoneyToGet")) or 0) == 0 and juego("GetQuestReward") then
		GetQuestReward(mejor)
		N.Imprimir(format(L["Tomé %s (%s)."], lista[mejor].link or ("#" .. mejor), porque))
		return
	end
	if Ca.Activa("rewardHighlight") and not N.Oculto() and Rc.Marcar() ~= true then
		N.Imprimir(format(L["La mejor recompensa: %s (%s)."], lista[mejor].link or ("#" .. mejor), porque))
	end
end

local function reiniciar()
	turno = turno + 1
	Rc.mejor, Rc.por = nil, nil
	Rc.OcultarMarcas()
end

function Rc.AlCompletar()
	reiniciar()
	if not (Ca.Activa("rewardHighlight") or Ca.Activa("rewardAutoPick")) then return end
	local t, q = turno, idMision()
	N.Despues(0, function() evaluar(t, 0, q) end)
end

---------------------------------------------------------------------------
-- Ponerse lo que da la entrega (qol.rewardEquip)
---------------------------------------------------------------------------
local esperadas, llegadas, poniendo = {}, {}, nil
local ESPERA_LLEGAR = 10

local function idDe(enlace) return type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")) or nil end
local function cuantos(id)
	local Cl = N.Cliente
	return Cl and Cl.CuantosObjetos and (num(Cl.CuantosObjetos(id)) or 0) or 0
end
local function enlacePuesto(r)
	local f = juego("GetInventoryItemLink")
	return f and N.Leer(f("player", r)) or nil
end

-- Dónde va una mejora y cuánto gana. Con un arma de dos manos puesta, una de
-- una mano debe ganarle sola (y va a la mano principal); lo de la otra mano
-- se queda en las bolsas (quitaría el arma y dejaría la principal vacía).
function Rc.Lugar(enlace)
	local E = Rc.Equipo()
	if not E then return nil end
	local okM, si, _, pct = pcall(E.EsMejora, enlace)
	if not (okM and si) then return nil end
	local okC, r = pcall(E.Comparar, enlace)
	r = okC and r or nil
	local principal = enlacePuesto(PRINCIPAL)
	local p = principal and E.Info(principal)
	local info = E.Info(enlace)
	if not (p and p.inv == DOS_MANOS and info and MANO[info.inv]) then return r and r.ranura, pct end
	if MANO[info.inv] == SEGUNDA then return nil end
	local gana = (r and r.puntos or 0) - (r and r.viejo or 0)
	local base = r and r.viejo or 0
	pct = base > 0 and gana / base * 100 or nil
	if gana <= 0 or (pct and pct < (tonumber(N.Ajuste("gear.minUpgrade")) or 0)) then return nil end
	return PRINCIPAL, pct
end

function Rc.Pendiente(id)
	if poniendo and poniendo.id == id then return true end
	for _, e in ipairs(esperadas) do if e.id == id then return true end end
	for _, l in ipairs(llegadas) do if idDe(l) == id then return true end end
	return false
end

local function alTomar(eleccion)
	if not Ca.Activa("rewardEquip") or Ca.Mayus() then return end
	local ahora = GetTime()
	local function anotar(tipo, i)
		local enlace = N.Leer(llamar("GetQuestItemLink", tipo, i))
		local id = idDe(enlace)
		if not id then return end
		for _, e in ipairs(esperadas) do if e.id == id then return end end
		esperadas[#esperadas + 1] = { link = enlace, id = id, antes = cuantos(id), cuando = ahora }
	end
	if eleccion and eleccion > 0 then anotar("choice", eleccion) end
	for i = 1, num(llamar("GetNumQuestRewards")) or 0 do anotar("reward", i) end
end

local function ponerse()
	if not Ca.Activa("rewardEquip") or not Rc.Equipo() then
		for k = #llegadas, 1, -1 do llegadas[k] = nil end
		return
	end
	local CI = rawget(_G, "C_Item")
	while type(CI) == "table" and CI.EquipItemByName and #llegadas > 0 do
		local enlace = table.remove(llegadas, 1)
		local ranura, pct = Rc.Lugar(enlace)
		if ranura then
			local esta = { id = idDe(enlace), ranura = ranura, link = enlace, pct = pct }
			poniendo = esta
			pcall(CI.EquipItemByName, enlace, ranura)
			N.Despues(ESPERA_LLEGAR, function()
				if poniendo == esta then poniendo = nil N.FueraDeCombate("comodidades.ponerse", ponerse) end
			end)
			return
		end
	end
end

local function alBolsas()
	if #esperadas == 0 then return end
	local ahora, quedan = GetTime(), {}
	for _, e in ipairs(esperadas) do
		if ahora - e.cuando <= ESPERA_LLEGAR then
			if cuantos(e.id) > e.antes then llegadas[#llegadas + 1] = e.link else quedan[#quedan + 1] = e end
		end
	end
	esperadas = quedan
	if #llegadas > 0 and not poniendo then N.FueraDeCombate("comodidades.ponerse", ponerse) end
end

local function alEquipo()
	local p = poniendo
	if not (p and idDe(enlacePuesto(p.ranura)) == p.id) then return end
	poniendo = nil
	local E = Rc.Equipo()
	local gana = p.pct and E and E.TextoGanancia and E.TextoGanancia(p.pct)
	N.Imprimir(gana and format(L["Te puse %s (%s)."], p.link, gana) or format(L["Te puse %s."], p.link))
	if #llegadas > 0 then N.FueraDeCombate("comodidades.ponerse", ponerse) end
end

local enganchado = false
local function enganchar()
	if enganchado then return end
	local hs = juego("hooksecurefunc")
	if not hs then return end
	if juego("QuestInfo_Display") then
		hs("QuestInfo_Display", function() if Ca.Activa("rewardHighlight") then Rc.Pronto() end end)
	end
	if juego("GetQuestReward") then hs("GetQuestReward", function(e) N.LlamarProtegido(alTomar, e) end) end
	enganchado = true
end
N.AlConectar(enganchar)

local function abierta() return panel() ~= nil end
Ca.MientrasOn({ "rewardHighlight", "rewardAutoPick" }, "QUEST_COMPLETE", Rc.AlCompletar)
Ca.MientrasOn({ "rewardHighlight", "rewardAutoPick" }, "QUEST_DETAIL", function() reiniciar() Rc.Pronto() end)
Ca.MientrasOn({ "rewardHighlight", "rewardAutoPick" }, "QUEST_FINISHED", reiniciar)
Ca.MientrasOn({ "rewardHighlight" }, "GET_ITEM_INFO_RECEIVED", function() if abierta() then Rc.Pronto() end end)
Ca.MientrasOn({ "rewardEquip" }, "BAG_UPDATE_DELAYED", alBolsas)
Ca.MientrasOn({ "rewardEquip" }, "PLAYER_EQUIPMENT_CHANGED", alEquipo)
N.Escuchar("ALFA_EQUIPO", function() if abierta() then Rc.Pronto() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.rewardHighlight" or ruta == "qol.rewardAutoPick" then reiniciar() Rc.Pronto() end
end)
