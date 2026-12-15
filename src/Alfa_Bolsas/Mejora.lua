-- Alfa - Bolsas: «Ponte esto», el equipo nuevo que es mejor (toxic3000 / La Jauría). GPL-3.0. 1.2.9.
--
-- Cuando te llega a las bolsas una pieza de equipo que es mejor que lo que
-- llevas puesto para tu clase (botín, comerciante, correo, misión), un aviso
-- «Ponte esto» con lo que ganas y el botón «Ponérmelo»: solo con tu clic y
-- fuera de combate (en combate, se pone al terminar).
--
-- Quién decide si es mejor: el equipo de Alfa (N.Equipo, de Alfa_Builds; 1.4.8,
-- antes Alfa.Gear del motor). Sin Alfa_Builds no hay ofertas propias. La oferta sale
-- de su vigía de equipo (QoL/Wear.lua: Wear.Offer, el evento WEAR_OFFER), que
-- ya sabe qué es nuevo, la ranura (el anillo o abalorio más flojo, una mano
-- contra un arma de dos) y lo que no quieres; sin el módulo Comodidades, Alfa
-- mira por su cuenta lo nuevo de tus bolsas con N.Equipo.EsMejora y
-- N.Equipo.Comparar (y respeta igual «Esta no», la guía y la basura marcada).
--
-- Ponerse equipo: C_Item.EquipItemByName(objeto, ranura)
-- (ItemDocumentation.lua; sin HasRestrictions, pero el juego no deja cambiar
-- la armadura en combate). Una pieza que se liga al equiparla trae la
-- confirmación del propio juego.
-- 1.5.7 (P3): un solo interruptor, qol.wearOffer (en Comodidades y en Bolsas).
-- Antes había dos (bolsas.ponteEsto y qol.wearOffer) y apagar el de
-- Comodidades no apagaba nada: Bolsas pasaba a su respaldo, que además no
-- respetaba «Esta no», lo protegido para la guía ni la basura marcada.
--   Mj.Oferta() -> { id, link, slot, pct } | nil ; Mj.Poner(o) ; Mj.Revisar()
-- 1.7.7 (40): cada oferta que sale, cada «Ponérmelo» y la que se queda sin respuesta se cuentan en tu PC (N.Equipo.Anotar).
-- 1.7.9 (79): y cada pieza nueva que se puede poner, con su decisión: ofrecida o por qué no (N.Equipo.Decidir).

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local type, pairs, ipairs, tonumber, format = type, pairs, ipairs, tonumber, string.format

local Mj = {}
M.Mejora = Mj

local avisados = {}   -- itemID -> true: ya se avisó en esta sesión
local propias = {}    -- las ofertas de Alfa cuando el vigía del motor está apagado
local cuentas         -- itemID -> cuántos había en las bolsas la última vez
local aviso, turno    -- el aviso a la vista

local function encendido() return N.Ajuste("qol.wearOffer") ~= false end

local function equipo()
	local E = N.Equipo
	if not (E and type(E.EsMejora) == "function" and type(E.Comparar) == "function") then return nil end
	if type(E.Activo) == "function" and not M.Leer(M.Llamar(E.Activo)) then return nil end
	return E
end

-- 1.5.0: el vigía de las comodidades (Alfa_Comodidades/Mejoras.lua, el que
-- reemplaza al del motor), si es de Alfa. 1.5.7 (P3): el respaldo de aquí
-- (mirarBolsas) es solo para cuando el MÓDULO Comodidades no está; nunca
-- porque su ajuste esté apagado (apagado es apagado: encendido()).
local function vigia()
	local C = M.Comodidades()
	if not (C and type(C.Oferta) == "function" and type(C.Manda) == "function" and C.Manda("wearOffer")) then return nil end
	return C
end

-- Lo que no se ofrece (lo mismo que Comodidades: «Esta no», lo que la guía
-- necesita más adelante y lo marcado como basura).
local function aParte(id)
	local q = type(rawget(_G, "AlfaCharDB")) == "table" and AlfaCharDB.qol
	local d = type(q) == "table" and q.wearDeclined
	local v = type(d) == "table" and d[id]
	if v == true then return true end
	if type(v) == "number" and (M.Num(M.Llamar(UnitLevel, "player")) or 0) - v < 5 then return true end
	if M.GuardaLaGuia(id) then return true end
	local C = M.Comodidades()
	return C and type(C.Marca) == "function" and C.Marca(id) == "junk" or false
end

local function idDe(link) return M.ItemID(link) end

-- La ranura y la ganancia de una pieza: -> ranura, pct | nil
local function lugar(E, link)
	local up, _, pct = M.Llamar(E.EsMejora, link)
	if not up then return nil end
	local r = M.Llamar(E.Comparar, link)
	return type(r) == "table" and r.ranura or nil, pct
end

local function equipable(id)
	local CI = C_Item
	if not (CI and CI.GetItemInfoInstant) then return false end
	local _, _, _, loc = M.Llamar(CI.GetItemInfoInstant, id)
	loc = M.Texto(loc)
	return loc ~= nil and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_BAG"
end

-- 1.7.9 (79): la decisión de cada pieza nueva (N.Equipo.Decidir): ofrecida o por qué no.
local function decidir(id, que)
	local E = N.Equipo
	if E and type(E.Decidir) == "function" then N.Intentar("bolsas.mejora", E.Decidir, id, que) end
end

-- Lo nuevo de tus bolsas, sin el vigía del motor.
local function mirarBolsas()
	local E = equipo()
	local C = C_Container
	if not (E and C) then return end
	local ahora, enlaces = {}, {}
	for _, bolsa in ipairs({ 0, 1, 2, 3, 4 }) do
		for s = 1, M.Num(M.Llamar(C.GetContainerNumSlots, bolsa)) or 0 do
			local info = M.Llamar(C.GetContainerItemInfo, bolsa, s)
			local id = type(info) == "table" and M.Num(info.itemID)
			if id then
				ahora[id] = (ahora[id] or 0) + (M.Num(info.stackCount) or 1)
				enlaces[id] = enlaces[id] or M.Texto(info.hyperlink)
			end
		end
	end
	local antes = cuentas
	cuentas = ahora
	if not antes then return end
	for id, n in pairs(ahora) do
		if n > (antes[id] or 0) and equipable(id) then
			-- 1.7.9 (79): cada pieza nueva lleva su decisión (a la cola o por qué no)
			if aParte(id) then
				decidir(id, "aparte")
			elseif not enlaces[id] then
				decidir(id, "sindatos")
			else
				local slot, pct = lugar(E, enlaces[id])
				if slot then
					local ya = false
					for _, o in ipairs(propias) do if o.id == id then ya = true end end
					if not ya then
						propias[#propias + 1] = { id = id, link = enlaces[id], slot = slot, pct = pct }
						decidir(id, "cola")
					end
				else
					decidir(id, type(E.PorQueNo) == "function" and M.Llamar(E.PorQueNo, enlaces[id]) or "sindatos")
				end
			end
		end
	end
	-- Lo que ya no está en tus bolsas, o ya no es mejor, se va.
	local quedan = {}
	for _, o in ipairs(propias) do
		if ahora[o.id] and not aParte(o.id) and lugar(E, o.link) then quedan[#quedan + 1] = o end
	end
	propias = quedan
end

function Mj.Oferta()
	if not encendido() then return nil end
	local W = vigia()
	if W then
		local o = M.Llamar(W.Oferta)
		if type(o) == "table" and o.id and o.link then return { id = o.id, link = o.link, slot = o.slot, pct = o.pct, motor = true } end
		return nil
	end
	return propias[1]
end

-- 1.7.7 (40): medir en tu PC (N.Equipo.Anotar, sin nombres): ofrecida al mostrarla, puesta con tu clic. «Esta no» la
-- anota Comodidades (Mejoras.lua); ignorada = ofrecida sin «Ponérmelo» ni «Esta no».
local function anotar(que, id)
	local E = N.Equipo
	if E and type(E.Anotar) == "function" then pcall(E.Anotar, que, id) end
end

-- La última oferta a la vista sin respuesta: si llega otra sin que la pusieras ni dijeras «Esta no», fue ignorada.
local sinRespuesta
local function declinada(id)
	local q = type(rawget(_G, "AlfaCharDB")) == "table" and AlfaCharDB.qol
	local d = type(q) == "table" and q.wearDeclined
	return type(d) == "table" and d[id] ~= nil and d[id] ~= false
end
local function respondida(id) if sinRespuesta == id then sinRespuesta = nil end end

local function cerrarAviso()
	if aviso and aviso.Cerrar and turno then aviso:Cerrar(turno) end
	aviso, turno = nil, nil
end

function Mj.Poner(o)
	o = o or Mj.Oferta()
	if not (o and o.link) then return false end
	if M.EnCombate() then
		N.Imprimir(L["En combate no se puede cambiar el equipo: te lo pongo al terminar."])
		N.FueraDeCombate("bolsas.ponteEsto", function() Mj.Poner(o) end)
		return "espera"
	end
	-- 1.3.0: lo que se pidió en combate se pone al terminar, pero si ya lo
	-- llevas en esa ranura (te lo pusiste tú, o el motor) no se toca: ponerlo
	-- otra vez movía anillos y abalorios de una ranura a la otra.
	if o.slot and o.id and GetInventoryItemID and M.Num(M.Llamar(GetInventoryItemID, "player", o.slot)) == o.id then
		for i, x in ipairs(propias) do
			if x.id == o.id then table.remove(propias, i) break end
		end
		return false
	end
	-- Del vigía de las comodidades: él lo pone (y sabe cuándo quedó puesto).
	if o.motor then
		local W = vigia()
		local ahora = W and M.Llamar(W.Oferta)
		if W and type(W.Ponerla) == "function" and type(ahora) == "table" and ahora.id == o.id then
			M.Seguro(W.Ponerla)
			anotar("puesta", o.id)
			respondida(o.id)
			return true
		end
	end
	local CI = C_Item
	if not (CI and CI.EquipItemByName) then return false end
	M.Seguro(CI.EquipItemByName, o.link, o.slot)
	anotar("puesta", o.id)
	respondida(o.id)
	for i, x in ipairs(propias) do
		if x.id == o.id then table.remove(propias, i) break end
	end
	return true
end

local function textoGanancia(o)
	local E = N.Equipo
	if o.pct and E and type(E.TextoGanancia) == "function" then
		local t = M.Texto(M.Llamar(E.TextoGanancia, o.pct))
		if t then return t end
	end
	if type(o.pct) == "number" and o.pct > 0 then return format(L["+%d %%"], math.floor(o.pct + 0.5)) end
	return nil
end

local function mostrar(o)
	if not (o and encendido()) then return end
	if M.EnCombate() then
		decidir(o.id, "pelea") -- (si sale al terminar, pasa a «ofrecida»)
		N.FueraDeCombate("bolsas.ponteEstoAviso", function() mostrar(Mj.Oferta()) end)
		return
	end
	avisados[o.id] = true
	if sinRespuesta and sinRespuesta ~= o.id and not declinada(sinRespuesta) then anotar("ignorada", sinRespuesta) end
	sinRespuesta = o.id
	anotar("ofrecida", o.id)
	local gana = textoGanancia(o)
	local texto = gana and format(L["%s es mejor que lo que llevas puesto (%s)."], o.link, gana)
		or format(L["%s es mejor que lo que llevas puesto."], o.link)
	-- 1.7.7 (26 y 27): en la misma línea, si el arma no es la de tu plan o tu habilidad con ella es baja
	local B = rawget(_G, "AlfaBuilds")
	local arma = type(B) == "table" and type(B.LineaArma) == "function" and M.Texto(M.Llamar(B.LineaArma, o.link)) or nil
	if arma then texto = texto .. " " .. format(L["Ojo: %s."], arma) end
	-- 1.7.7 (28): «Esta no», y si lo dejas pasar va al final de la cola (la siguiente sí sale)
	local contestada = false
	local a = K.Aviso({
		titulo = L["Ponte esto"], texto = texto, icono = "ic-nivel", tono = "exito", duracion = 15,
		lya = false, -- (con sus botones y su alCerrar: Lya no lo dice por su globo)
		accion = { texto = L["Ponérmelo"], alClic = function() contestada = true Mj.Poner(o) end },
		acciones = { { texto = L["Esta no"], alClic = function() contestada = true Mj.NoEsta(o) end } },
		alCerrar = function() if not contestada then Mj.Ignorada(o) end end,
		alMostrar = function() decidir(o.id, "ofrecida") end, -- 1.7.9 (79): también si salió después de esperar
	})
	-- 1.7.9 (79): a la vista, ofrecida; si el aviso esperó o se calló (calma, tope, mazmorra), «calma» hasta que salga
	decidir(o.id, type(a) == "table" and "ofrecida" or "calma")
	if type(a) == "table" and a.Cerrar then aviso, turno = a, a.turno else aviso, turno = nil, nil end
	Mj.ultimo = o
end

-- 1.7.7 (28): «Esta no» (lo guarda con tu nivel: a los 5 niveles se vuelve a ofrecer) y lo que dejaste pasar.
function Mj.NoEsta(o)
	if not (o and o.id) then return end
	respondida(o.id)
	local W = o.motor and vigia()
	local ahora = W and M.Llamar(W.Oferta)
	-- (Comodidades anota «estano» en su Mj.NoEsta; aquí solo cuando la oferta es de Bolsas)
	if W and type(W.NoEsta) == "function" and type(ahora) == "table" and ahora.id == o.id then M.Seguro(W.NoEsta) return end
	anotar("estano", o.id)
	AlfaCharDB = type(rawget(_G, "AlfaCharDB")) == "table" and AlfaCharDB or {}
	AlfaCharDB.qol = type(AlfaCharDB.qol) == "table" and AlfaCharDB.qol or {}
	local d = type(AlfaCharDB.qol.wearDeclined) == "table" and AlfaCharDB.qol.wearDeclined or {}
	AlfaCharDB.qol.wearDeclined = d
	d[o.id] = M.Num(M.Llamar(UnitLevel, "player")) or true
	for i, x in ipairs(propias) do if x.id == o.id then table.remove(propias, i) break end end
	avisados[o.id] = nil
	Mj.Revisar()
end

function Mj.Ignorada(o)
	if not (o and o.id) then return end
	local W = o.motor and vigia()
	local ahora = W and M.Llamar(W.Oferta)
	if W and type(W.Cerrar) == "function" and type(ahora) == "table" and ahora.id == o.id then M.Seguro(W.Cerrar) return end
	for i, x in ipairs(propias) do
		if x.id == o.id then table.remove(propias, i) propias[#propias + 1] = x break end
	end
	Mj.Revisar()
end

function Mj.Revisar()
	if not encendido() then return cerrarAviso() end
	if not vigia() then mirarBolsas() end
	local o = Mj.Oferta()
	if not o then return cerrarAviso() end
	if avisados[o.id] then return end
	mostrar(o)
end

local pendiente = false
local function revisarLuego()
	if pendiente then return end
	pendiente = true
	M.Luego(0.3, function()
		pendiente = false
		Mj.Revisar()
	end)
end

N.Escuchar("WEAR_OFFER", revisarLuego)
N.Evento("BAG_UPDATE_DELAYED", function() if not vigia() then revisarLuego() end end)
N.AlConectar(function()
	-- La foto de lo que ya llevabas al entrar: eso no es nuevo.
	if not vigia() then mirarBolsas() end
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or ruta == "qol.wearOffer" then
		cuentas = nil
		propias = {}
		if not vigia() then mirarBolsas() end
		if not encendido() then cerrarAviso() end
	end
end)
