-- Alfa - Comodidades: el equipo en el globo, en las bolsas del juego y las piezas que te convienen (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Todo con el juicio de equipo de Alfa (N.Equipo, Alfa_Builds/Puntaje.lua),
-- para que el globo, las bolsas, las recompensas y Alfa_Bolsas digan lo mismo:
--   gear.tooltip     una línea en el globo de cada objeto: mejora (+12 % · Cabeza),
--                    igual, peor, «desde el nivel N», o por qué no puedes usarlo
--   gear.bagArrows   la flecha verde en lo que es mejora, en las bolsas del juego
--                    (Alfa_Bolsas pinta la suya con el mismo N.Equipo.Flecha)
--   gear.pickTooltip en una recompensa a elegir de una misión: «La mejor elección»
--                    o cuál conviene más de esa misión, si es una mejora (los datos
--                    de Alfa: AlfaDatos.FuentesDe(id).elegir y Mision(q).elegir; solo
--                    con el catálogo ya cargado, nunca se carga por un globo)
--   gear.hideForPawn con Pawn prendido, las bolsas son suyas
--   qol.wearOffer    una pieza de botín o de un comerciante que es mejora: Alfa
--                    te la ofrece (una a la vez: «Ponérmela» / «Esta no»).
--                    Nada se pone sin tu clic.
-- Las líneas y las flechas las hace Alfa sin el motor (o cuando el puente se
-- las apaga al motor: AlfaBase.ComodidadesApagadas.equipo); la oferta, cuando
-- el puente cede qol.wearOffer (Calidad.lua).
--
--   Mj.Linea(enlace) -> izquierda, derecha, r, g, b | nil
--   Mj.Oferta() -> { id, link, slot, pct } | nil     (avisa «WEAR_OFFER» al cambiar)
--   Mj.Ponerla() / Mj.NoEsta() / Mj.Cerrar()

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Rc = M.Calidad, M.Recompensas

local type, pairs, ipairs, pcall, rawget, tonumber, tostring, format = type, pairs, ipairs, pcall, rawget, tonumber, tostring, string.format
local abs = math.abs

local Mj = {}
M.Mejoras = Mj

local IGUAL = 0.05
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function E() return Rc.Equipo() end

local function lineasPropias() return Ca.Manda("equipo") and N.Ajuste("gear.enabled") ~= false end

local function prefijo(Eq)
	local etiqueta
	if Eq.Rama then
		local _, e = Eq.Rama()
		etiqueta = e
	end
	if type(etiqueta) == "string" and etiqueta ~= "" then return "Alfa · " .. etiqueta end
	return "Alfa"
end

function Mj.Linea(enlace)
	local Eq = E()
	if not (Eq and enlace) then return nil end
	local ok, r = pcall(Eq.Comparar, enlace)
	r = ok and r or nil
	if not r or r.puesto then return nil end
	local K = N.Kit
	if not r.usable then
		-- 1.8.2 (39): el texto del motivo es uno solo, el de N.Equipo (el mismo que guarda la decisión)
		local t = r.razon and Eq.TextoMotivo and Eq.TextoMotivo(r.razon)
		if not t then return nil end
		local cr, cg, cb = K.Color("textoTenue")
		return prefijo(Eq), t, cr, cg, cb, r.razon
	end
	if not r.delta then return nil end
	local der, color
	local nivel = (Eq.Jugador and (Eq.Jugador() or {}).nivel) or 0
	local despues = (r.nivelMin or 0) > nivel
	if r.vacia then
		der, color = L["mejora (ranura vacía)"], "exito"
	elseif not r.pct or abs(r.pct) < IGUAL then
		der, color = L["igual a lo que llevas"], "textoTenue"
	elseif r.pct > 0 then
		local t, mucho = Eq.TextoGanancia(r.pct)
		der, color = mucho and t or (t .. " " .. L["mejor"]), "exito"
	else
		der, color = Eq.TextoGanancia(r.pct) .. " " .. L["peor"], "peligro"
	end
	if despues and (r.vacia or (r.pct and r.pct > 0)) then
		der, color = der .. " " .. format(L["desde el nivel %d"], r.nivelMin), "aviso"
	end
	-- 1.8.2 (39): si es peor, por qué («-3 Fuerza», «quitas tu arma de dos manos») en vez de la ranura (la línea no crece)
	local porque
	if color == "peligro" and Eq.PorQue then
		local okP, t = pcall(Eq.PorQue, enlace)
		porque = okP and t or nil
	end
	local ranura = not porque and r.ranura and not r.vacia and Eq.NombreRanura and Eq.NombreRanura(r.ranura)
	if porque or ranura then der = der .. " · " .. (porque or ranura) end
	-- 1.7.7 (26 y 27): en la misma línea (nunca una más en el globo), si el arma no es la de tu plan o tu habilidad es baja
	local B = rawget(_G, "AlfaBuilds")
	if not porque and type(B) == "table" and type(B.LineaArma) == "function" then
		local ok, arma = pcall(B.LineaArma, enlace)
		if ok and type(arma) == "string" and arma ~= "" then der, color = der .. " · " .. arma, "aviso" end
	end
	local cr, cg, cb = K.Color(color)
	return prefijo(Eq), der, cr, cg, cb
end

-- 1.9.1 (34): a Toxic le llegaron 8 piezas y ninguna servía. En una que no te sirve, el globo dice dónde está la mejora de
-- esa ranura: la misión de «Para ti» que la da (Rutas/ParaTi.lua: lo ya armado, nada se busca al pasar el ratón).
-- -> «Mejora para ahí: Peto de placas, de la misión «El ladrón» (Arathi)» | nil
function Mj.DondeMejora(enlace)
	local Eq, R = E(), rawget(_G, "AlfaRuta")
	if not (Eq and Eq.Info and type(R) == "table" and R.MejoraDe) then return nil end
	local ok, r = pcall(Eq.Comparar, enlace)
	if not ok or type(r) ~= "table" or r.puesto or (r.usable and not (r.delta and r.delta <= 0)) then return nil end
	local okI, info = pcall(Eq.Info, enlace)
	local inv = okI and type(info) == "table" and info.inv or nil
	local okM, m = pcall(R.MejoraDe, inv)
	if not (okM and m) or m.id == num(tostring(enlace):match("item:(%d+)")) then return nil end
	local Cl = N.Cliente
	local nombre = Cl and Cl.NombreObjeto and Cl.NombreObjeto(m.id)
	if type(nombre) ~= "string" or nombre == "" then
		if Cl and Cl.PedirObjeto then pcall(Cl.PedirObjeto, m.id) end
		nombre = nil
	end
	local de = format(L["la misión «%s»"], m.titulo) .. (type(m.zona) == "string" and m.zona ~= "" and " (" .. m.zona .. ")" or "")
	return nombre and format(L["Mejora para ahí: %s, de %s"], nombre, de) or format(L["Mejora para ahí: la da %s"], de)
end

-- La mejor recompensa a elegir de una misión: -> { id, mejora } | false (en caché)
local eleccion, deObjeto = {}, {}
function Mj.EleccionDe(q)
	local hit = eleccion[q]
	if hit ~= nil then return hit or nil end
	local AD, Eq = rawget(_G, "AlfaDatos"), E()
	local m = Eq and type(AD) == "table" and AD.Mision and select(2, pcall(AD.Mision, q)) or nil
	local res = false
	if type(m) == "table" and type(m.elegir) == "table" and #m.elegir > 0 then
		local mejor, mDelta, mPuntos = nil, nil, nil
		for _, c in ipairs(m.elegir) do
			local x = "item:" .. c.id
			local okM, si, delta = pcall(Eq.EsMejora, x)
			local okC, r = pcall(Eq.Comparar, x)
			r = okC and r or nil
			if r and r.usable then
				local d = okM and si and (delta or 0) or nil
				local p = r.puntos or 0
				if not mejor or (d and not mDelta) or (d and mDelta and d > mDelta) or (not d and not mDelta and p > mPuntos) then
					mejor, mDelta, mPuntos = c.id, d, p
				end
			end
		end
		if mejor then res = { id = mejor, mejora = mDelta ~= nil } end
	end
	eleccion[q] = res
	return res or nil
end

-- La misión que da este objeto para elegir: -> qid, eleccion | nil
function Mj.MisionDe(id)
	local hit = deObjeto[id]
	if hit ~= nil then
		if not hit then return nil end
		return hit, Mj.EleccionDe(hit)
	end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.FuentesDe and AD.ObjetosListos and AD.ObjetosListos()) then return nil end
	local ok, f = pcall(AD.FuentesDe, id)
	local q = ok and type(f) == "table" and type(f.elegir) == "table" and f.elegir[1] or nil
	deObjeto[id] = q or false
	if not q then return nil end
	return q, Mj.EleccionDe(q)
end

function Mj.LineaEleccion(id)
	local q, e = Mj.MisionDe(id)
	if not (q and e and e.mejora) then return nil end
	local K = N.Kit
	local Cl = N.Cliente
	local titulo = (Cl and Cl.TituloMision and Cl.TituloMision(q)) or (N.TituloMision and N.TituloMision(q)) or L["Misión %d"]:format(q) -- (1.5.0: nunca su número)
	if e.id == id then
		local r, g, b = K.Color("exito")
		return L["La mejor elección"], titulo, r, g, b
	end
	local r, g, b = K.Color("textoTenue")
	-- 1.5.6 (B4, equipo «ruido»): nunca «#1234»: sin el nombre del juego, esta vez
	-- no hay línea y se pide el objeto (la próxima vez que mires, ya sale).
	local nombre = Cl and Cl.NombreObjeto and Cl.NombreObjeto(e.id)
	if type(nombre) ~= "string" or nombre == "" then
		if Cl and Cl.PedirObjeto then pcall(Cl.PedirObjeto, e.id) end
		return nil
	end
	return L["Conviene más"], nombre, r, g, b
end

N.LineasObjeto("comodidades.equipo", function(globo, enlace, id)
	if not lineasPropias() then return end
	if type(enlace) ~= "string" then enlace = id and ("item:" .. id) or nil end
	if not enlace then return end
	local lr, lg, lb = N.Kit.Color("textoSuave")
	if N.Ajuste("gear.tooltip") ~= false then
		local izq, der, r, g, b, razon = Mj.Linea(enlace)
		if izq then N.AgregarLinea(globo, izq, der, lr, lg, lb, r, g, b) end
		-- 1.5.7 (C2): un arma que aún no sabes usar: quién te la enseña (los datos de
		-- Alfa, solo si ya están: un globo nunca carga datos).
		if razon == "skill" then
			local Ar = rawget(_G, "AlfaArmas")
			local linea = type(Ar) == "table" and Ar.LineaDe and Ar.LineaDe(enlace)
			local m = linea and Ar.QuienEnsena(linea, false)
			if m then N.AgregarTexto(globo, Ar.TextoMaestro(m, linea), r, g, b, true) end
		end
		local donde = Mj.DondeMejora(enlace)
		if donde then
			local er, eg, eb = N.Kit.Color("exito")
			N.AgregarTexto(globo, donde, er, eg, eb, true)
		end
	end
	local x = tonumber(id) or tonumber(enlace:match("item:(%d+)"))
	if x and N.Ajuste("gear.pickTooltip") ~= false then
		local izq, der, r, g, b = Mj.LineaEleccion(x)
		if izq then N.AgregarLinea(globo, izq, der, lr, lg, lb, r, g, b) end
	end
end)
N.Escuchar("ALFA_EQUIPO", function()
	for k in pairs(eleccion) do eleccion[k] = nil end
end)

---------------------------------------------------------------------------
-- Las flechas en las bolsas del juego (ContainerFrame: el UpdateItems de cada
-- marco, que el juego copia del mixin a cada bolsa al crearla).
---------------------------------------------------------------------------
local flechas = setmetatable({}, { __mode = "k" })

local function flechasPrendidas()
	if not lineasPropias() or N.Oculto() or N.Ajuste("gear.bagArrows") == false then return false end
	local Cl = N.Cliente
	if N.Ajuste("gear.hideForPawn") and Cl and Cl.HayAddon and Cl.HayAddon("Pawn") then return false end
	return true
end

function Mj.Flecha(enlace)
	if type(enlace) ~= "string" or not flechasPrendidas() then return false end
	local Eq = N.Equipo
	if not (Eq and Eq.Flecha) then return false end
	local ok, si = pcall(Eq.Flecha, enlace)
	return ok and si and true or false
end

local function flechaDe(b)
	local t = flechas[b]
	if t then return t end
	t = b:CreateTexture(nil, "OVERLAY", nil, 3)
	t:SetSize(18, 18)
	t:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
	t:SetTexture(MEDIA .. "com-subir")
	N.Kit.Pintar(t, function(x) x:SetVertexColor(N.Kit.Color("exito")) end)
	flechas[b] = t
	return t
end

local function enlaceDe(b)
	local ok, bolsa = pcall(b.GetBagID, b)
	if not (ok and type(bolsa) == "number") then return nil end
	local C = rawget(_G, "C_Container")
	if not (type(C) == "table" and C.GetContainerItemLink) then return nil end
	local okL, l = pcall(C.GetContainerItemLink, bolsa, b:GetID())
	return okL and N.Leer(l) or nil
end

local function marcarBolsa(f)
	if type(f.EnumerateValidItems) ~= "function" then return end
	local on = flechasPrendidas()
	for _, b in f:EnumerateValidItems() do
		if on and Mj.Flecha(enlaceDe(b)) then flechaDe(b):Show() elseif flechas[b] then flechas[b]:Hide() end
	end
end

local function marcos()
	local out = {}
	local CC = rawget(_G, "ContainerFrameContainer")
	for _, f in ipairs(type(CC) == "table" and type(CC.ContainerFrames) == "table" and CC.ContainerFrames or {}) do out[#out + 1] = f end
	local juntas = rawget(_G, "ContainerFrameCombinedBags")
	if juntas then out[#out + 1] = juntas end
	return out
end

local enganchados = setmetatable({}, { __mode = "k" })
local function engancharBolsas()
	local hs = juego("hooksecurefunc")
	if not hs then return end
	for _, f in ipairs(marcos()) do
		if not enganchados[f] and type(f.UpdateItems) == "function" then
			hs(f, "UpdateItems", function(self) N.LlamarProtegido(marcarBolsa, self) end)
			enganchados[f] = true
		end
	end
end
N.AlConectar(engancharBolsas)

-- 1.8.7 (4): la misma flecha verde en lo que vende el comerciante: se ve ahí mismo qué te sirve, sin pasar el
-- ratón por cada cosa. Mismo cálculo (N.Equipo.Flecha) y mismo ajuste (gear.bagArrows) que en las bolsas.
local function marcarTienda()
	local MF = rawget(_G, "MerchantFrame")
	if type(MF) ~= "table" or not (MF.IsShown and MF:IsShown()) then return end
	local tab = MF.selectedTab
	local on = flechasPrendidas() and (tab == nil or tab == 1)
	local porPag = tonumber(rawget(_G, "MERCHANT_ITEMS_PER_PAGE")) or 10
	local pag = tonumber(MF.page) or 1
	local link = rawget(_G, "GetMerchantItemLink")
	for i = 1, porPag do
		local b = rawget(_G, "MerchantItem" .. i .. "ItemButton")
		if type(b) == "table" then
			local enlace
			if on and type(link) == "function" then
				local ok, l = N.Intentar("comodidades.mejoras", link, (pag - 1) * porPag + i)
				enlace = ok and N.Leer(l) or nil
			end
			if on and Mj.Flecha(enlace) then flechaDe(b):Show() elseif flechas[b] then flechas[b]:Hide() end
		end
	end
end
Mj.MarcarTienda = marcarTienda

local tiendaEnganchada = false
local function engancharTienda()
	if tiendaEnganchada then return end
	local hs = juego("hooksecurefunc")
	if not (hs and type(rawget(_G, "MerchantFrame_UpdateMerchantInfo")) == "function") then return end
	hs("MerchantFrame_UpdateMerchantInfo", function() N.LlamarProtegido(marcarTienda) end)
	tiendaEnganchada = true
end
N.AlConectar(engancharTienda)
N.Evento("MERCHANT_SHOW", function()
	engancharTienda()
	N.LlamarProtegido(marcarTienda)
end)

-- 1.8.7 (10): y en lo que cae al saquear (la ventana del botín del juego): la flecha en la pieza que te sirve, para
-- decidir de un vistazo qué llevarte. La ranura de cada botón es la del juego (button.slot).
local function marcarBotin()
	local LF = rawget(_G, "LootFrame")
	if type(LF) ~= "table" or not (LF.IsShown and LF:IsShown()) then return end
	local on = flechasPrendidas()
	local enlaceDe = rawget(_G, "GetLootSlotLink")
	for i = 1, tonumber(rawget(_G, "LOOTFRAME_NUMBUTTONS")) or 4 do
		local b = rawget(_G, "LootButton" .. i)
		if type(b) == "table" then
			local enlace
			local ranura = b.slot or (b.GetID and b:GetID())
			if on and ranura and type(enlaceDe) == "function" and b.IsShown and b:IsShown() then
				local ok, l = N.Intentar("comodidades.mejoras", enlaceDe, ranura)
				enlace = ok and N.Leer(l) or nil
			end
			if on and Mj.Flecha(enlace) then flechaDe(b):Show() elseif flechas[b] then flechas[b]:Hide() end
		end
	end
end
Mj.MarcarBotin = marcarBotin
local function botinPronto() if N.UnaSiNo then N.UnaSiNo("comodidades.flechasBotin", 0.1, marcarBotin) else N.LlamarProtegido(marcarBotin) end end
for _, ev in ipairs({ "LOOT_OPENED", "LOOT_SLOT_CHANGED", "LOOT_SLOT_CLEARED" }) do N.Evento(ev, botinPronto) end

function Mj.Repintar()
	for f in pairs(enganchados) do
		if f.IsShown and f:IsShown() then N.LlamarProtegido(marcarBolsa, f) end
	end
	N.LlamarProtegido(marcarTienda)
	N.LlamarProtegido(marcarBotin)
end
local function pronto() if N.UnaSiNo then N.UnaSiNo("comodidades.flechas", 0.2, Mj.Repintar) else Mj.Repintar() end end
N.Escuchar("ALFA_EQUIPO", pronto)
N.Escuchar("ALFA_HIDDEN", pronto)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or (type(ruta) == "string" and ruta:sub(1, 5) == "gear.") then pronto() end
end)

---------------------------------------------------------------------------
-- La oferta (qol.wearOffer): solo una copia NUEVA de algo que se puede poner
-- (lo que tenías al entrar nunca se ofrece, ni lo que te acabas de quitar).
-- Tampoco: lo que dijiste «Esta no» (por personaje: AlfaCharDB.qol.wearDeclined,
-- lo de siempre), lo protegido para la guía, lo marcado como basura o lo que
-- Recompensas.lua está por ponerte.
---------------------------------------------------------------------------
local cuentas, enlaces = nil, {}
local puestos, ofertas, mostrada, poniendo = {}, {}, nil, nil

local function ofrece() return Ca.Activa("wearOffer") and E() ~= nil end

-- 1.7.7 (28): «Esta no» guarda tu nivel y se olvida a los 5 niveles (lo de antes, true, sigue para siempre).
Mj.OLVIDA_NO = 5
local function rechazada(id)
	local d = Ca.Estado().wearDeclined
	local v = type(d) == "table" and d[id]
	if v == true then return true end
	if type(v) ~= "number" then return false end
	local lv = num(juego("UnitLevel") and juego("UnitLevel")("player")) or 0
	return lv - v < Mj.OLVIDA_NO
end

local function equipable(id)
	local CI = rawget(_G, "C_Item")
	if not (type(CI) == "table" and CI.GetItemInfoInstant) then return false end
	local ok, _, _, _, loc = pcall(CI.GetItemInfoInstant, id)
	loc = ok and N.Leer(loc)
	return type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_BAG"
end

local function aParte(id)
	if rechazada(id) then return true end
	if Ca.LoProtege("guia", id) then return true end
	if Ca.Marca(id) == "junk" then return true end
	return Rc.Pendiente(id)
end

local function avisar()
	local primera = ofrece() and ofertas[1] or nil
	if primera ~= mostrada then
		mostrada = primera
		N.Emitir("WEAR_OFFER")
	end
end

function Mj.Revisar()
	if not ofrece() then
		cuentas = nil
		for k = #ofertas, 1, -1 do ofertas[k] = nil end
		avisar()
		return
	end
	local ahora, nuevos = {}, {}
	local C = rawget(_G, "C_Container")
	if type(C) == "table" and C.GetContainerNumSlots and C.GetContainerItemInfo then
		for bolsa = 0, Ca.UltimaBolsa() do
			for s = 1, N.BolsaCasillas(bolsa) do -- 1.8.4 (extra 1): la lectura de todos
				local okI, info = true, N.BolsaInfo(bolsa, s)
				local id = okI and type(info) == "table" and num(info.itemID)
				if id then
					ahora[id] = (ahora[id] or 0) + (num(info.stackCount) or 1)
					if not nuevos[id] then nuevos[id] = N.Leer(info.hyperlink) end
				end
			end
		end
	end
	local antes = cuentas
	cuentas, enlaces = ahora, nuevos
	if antes then
		-- 1.7.9 (79): cada pieza nueva lleva su decisión (N.Equipo.Decidir): a la cola de ofertas o por qué no.
		local Eq = N.Equipo
		local decidir = Eq and type(Eq.Decidir) == "function" and Eq.Decidir or nil
		for id, n in pairs(ahora) do
			if n > (antes[id] or 0) and not puestos[id] and equipable(id) then
				if aParte(id) then
					if decidir then N.Intentar("comodidades.mejoras", decidir, id, "aparte") end
				elseif not nuevos[id] then
					if decidir then N.Intentar("comodidades.mejoras", decidir, id, "sindatos") end
				else
					local ranura, pct = Rc.Lugar(nuevos[id])
					local ya = false
					for _, o in ipairs(ofertas) do if o.id == id then ya = true break end end
					if ranura and not ya then
						ofertas[#ofertas + 1] = { id = id, link = nuevos[id], slot = ranura, pct = pct }
						if decidir then N.Intentar("comodidades.mejoras", decidir, id, "cola") end
					elseif not ranura and decidir then
						local ok, que = pcall(Eq.PorQueNo, nuevos[id])
						-- (1.9.1, 34: para decirte en su globo dónde está la que sí)
						local R = rawget(_G, "AlfaRuta")
						if ok and que and type(R) == "table" and R.PedirMejoras then N.Intentar("comodidades.mejoras", R.PedirMejoras) end
						N.Intentar("comodidades.mejoras", decidir, id, ok and (que or "dosmanos") or "sindatos")
					end
				end
			end
		end
	end
	local quedan = {}
	for _, o in ipairs(ofertas) do
		if ahora[o.id] and not aParte(o.id) then
			local ranura, pct = Rc.Lugar(enlaces[o.id] or o.link)
			if ranura then o.slot, o.pct = ranura, pct quedan[#quedan + 1] = o end
		end
	end
	ofertas = quedan
	for k in pairs(puestos) do puestos[k] = nil end
	local f = juego("GetInventoryItemID")
	for r = 1, 19 do
		local id = f and num(f("player", r))
		if id then puestos[id] = true end
	end
	avisar()
end

local function revisarPronto() if N.UnaSiNo then N.UnaSiNo("comodidades.oferta", 0.1, Mj.Revisar) else Mj.Revisar() end end

function Mj.Oferta() return ofrece() and ofertas[1] or nil end

function Mj.Ponerla()
	local o = Mj.Oferta()
	if not o then return end
	table.remove(ofertas, 1)
	poniendo = o
	N.FueraDeCombate("comodidades.oferta.poner", function()
		local CI = rawget(_G, "C_Item")
		if type(CI) == "table" and CI.EquipItemByName then pcall(CI.EquipItemByName, o.link, o.slot) end
	end)
	avisar()
end

function Mj.NoEsta()
	local o = Mj.Oferta()
	if not o then return end
	local s = Ca.Estado()
	if type(s.wearDeclined) ~= "table" then s.wearDeclined = {} end
	local f = juego("UnitLevel")
	s.wearDeclined[o.id] = (f and num(f("player"))) or true
	-- 1.7.7 (40): «Esta no» se cuenta en tu PC (la oferta ya la anotó Bolsas al mostrarla)
	if N.Equipo and type(N.Equipo.Anotar) == "function" then pcall(N.Equipo.Anotar, "estano", o.id) end
	table.remove(ofertas, 1)
	avisar()
end

-- 1.7.7 (28): lo que dejaste pasar va al final de la cola (no se pierde ni atora a las demás)
function Mj.Cerrar()
	if not Mj.Oferta() then return end
	local o = table.remove(ofertas, 1)
	if #ofertas > 0 then ofertas[#ofertas + 1] = o end
	avisar()
end

local function alEquipo()
	local p = poniendo
	local f = juego("GetInventoryItemID")
	if p and f and num(f("player", p.slot)) == p.id then
		poniendo = nil
		local Eq = E()
		local gana = p.pct and Eq and Eq.TextoGanancia and Eq.TextoGanancia(p.pct)
		N.Imprimir(gana and format(L["Te puse %s (%s)."], p.link, gana) or format(L["Te puse %s."], p.link))
	end
	revisarPronto()
end

N.AlConectar(function() if ofrece() then Mj.Revisar() end end)
Ca.MientrasOn({ "wearOffer" }, "BAG_UPDATE_DELAYED", revisarPronto)
Ca.MientrasOn({ "wearOffer" }, "PLAYER_EQUIPMENT_CHANGED", alEquipo)
N.Escuchar("ITEM_MARKS", function() if ofrece() then revisarPronto() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.wearOffer" then Mj.Revisar()
	elseif type(ruta) == "string" and ruta:sub(1, 5) == "gear." then avisar() end
end)
