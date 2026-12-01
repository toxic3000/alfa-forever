-- Alfa - Combate: marca de misión en las placas de nombre (toxic3000 / La Jauría). GPL-3.0.
--
-- Quien te falta para una misión de tu registro lleva en su placa de nombre
-- un ícono de misión de Alfa y, si quieres, un brillo suave que late
-- alrededor de su barra (combate.marcaMision, combate.marcaMisionBrillo).
-- Cómo se sabe, con lo que el cliente deja leer:
--   * C_TooltipInfo.GetUnit(unidad): sus líneas de objetivo de misión
--     (Enum.TooltipDataLineType.QuestObjective) que aún no están completas y
--     son tuyas (no las de otro del grupo, que van tras su nombre);
--   * los datos de Alfa (1.5.0, R49): los bichos que cuentan para una misión de
--     tu registro que aún te falta (AlfaDatos.Mision(q).objetivos) y los que
--     sueltan un objeto que te falta juntar (AlfaDatos.Fuentes), por el id del
--     PNJ, para lo que el cuadro no diga (se arma una vez por cambio de tu
--     registro, fuera de combate; en combate se usa lo armado);
--   * UnitIsQuestBoss.
-- Si algo llega secreto (mazmorras, encuentros) se toma como "no se sabe" y
-- la placa queda sin marca, sin errores. El motor ya pone su calavera en las
-- placas de lo que hay que matar (qol.nameplateIcons, apagado de fábrica);
-- desde la 1.5.0 Alfa ya no lo mira (se va con el motor).
-- Se repasa al aparecer una placa, al cambiar tu registro de misiones y al
-- salir de combate. Los objetos del mundo (cajas, plantas...) no se pueden
-- marcar desde un addon.
-- 1.4.9 (O36): lo que se supo de cada criatura se recuerda por su GUID hasta
-- que tu registro cambia (la generación de N.Diario): una placa que vuelve a
-- aparecer (te alejas y regresas, la cámara gira) no lee otra vez su cuadro.
-- El registro se oye una sola vez (N.AlDiario: una vez por ráfaga y solo si
-- de verdad cambió), no con cada QUEST_LOG_UPDATE.

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local MM = {}
M.MarcaMision = MM

local type, ipairs, pairs, pcall, tonumber, floor = type, ipairs, pairs, pcall, tonumber, math.floor

local TAM = 18
local LINEA = Enum and Enum.TooltipDataLineType or {}
local OBJETIVO = LINEA.QuestObjective or 8
local TITULO = LINEA.QuestTitle or 17
local JUGADOR = LINEA.QuestPlayer or 18

local placas = {}   -- unidad -> true mientras su placa está a la vista
local marcas = {}   -- unidad -> marca
local reserva = {}
local pendiente = false
local sabido, nSabido, genSabido = {}, 0, nil -- GUID -> true | false, de la generación genSabido del diario
local TOPE_SABIDO = 300

local function encendida()
	if not M.Opt("marcaMision") then return false end
	if N.Oculto and N.Oculto() then return false end
	return true
end

---------------------------------------------------------------------------
-- ¿Te falta para una misión? true, false o nil (no se sabe)
---------------------------------------------------------------------------
local function porCuadro(unidad)
	local fn = C_TooltipInfo and C_TooltipInfo.GetUnit
	if type(fn) ~= "function" then return nil end
	local ok, datos = pcall(fn, unidad)
	if not ok or M.Secreto(datos) or type(datos) ~= "table" then return nil end
	local lineas = datos.lines
	if M.Secreto(lineas) or type(lineas) ~= "table" then return nil end
	local yo = M.Legible(M.Llamar(UnitName, "player"))
	local mia, falta, dudosa = true, false, false
	for _, ln in ipairs(lineas) do
		if M.Secreto(ln) or type(ln) ~= "table" then
			dudosa = true
		else
			local tipo = M.Legible(ln.type)
			if tipo == TITULO then
				mia = true
			elseif tipo == JUGADOR then
				-- Lo que sigue es de otro del grupo (o tuyo, si dice tu nombre).
				local quien = M.Legible(ln.leftText)
				mia = type(quien) == "string" and quien == yo
			elseif tipo == OBJETIVO and mia then
				local hecha = M.Legible(ln.completed)
				if hecha == false then
					falta = true
				elseif hecha == nil then
					local t = M.Legible(ln.leftText)
					if type(t) == "string" then
						local a, b = t:match("(%d+)%s*/%s*(%d+)")
						if not a or tonumber(a) < tonumber(b) then falta = true end
					else
						dudosa = true
					end
				end
			end
		end
		if falta then return true end
	end
	if dudosa then return nil end
	return false
end

-- 1.5.0 (R49): id del PNJ -> true, armado de tu registro con los datos de Alfa.
local faltan, genFaltan, armando = nil, nil, false

local function objetivosDe(Cl, q)
	local lista = Cl.ObjetivosMision and Cl.ObjetivosMision(q)
	local matar, juntar = false, false
	for _, o in ipairs(type(lista) == "table" and lista or {}) do
		if not o.finished then
			if o.type == "monster" then matar = true elseif o.type == "item" then juntar = true end
		end
	end
	-- Sin lo que dice el juego, se cuenta como que falta (los datos deciden).
	if type(lista) ~= "table" then matar, juntar = true, true end
	return matar, juntar
end

function MM.ArmarFaltan()
	local AD, Cl = rawget(_G, "AlfaDatos"), N.Cliente
	if type(AD) ~= "table" or not (AD.Mision and AD.Fuentes) or type(Cl) ~= "table" or not Cl.MisionesDelDiario then return nil end
	if not (AD.Listo and AD.Listo()) then return nil end
	local out = {}
	local ok, qs = pcall(Cl.MisionesDelDiario)
	for _, q in ipairs(ok and type(qs) == "table" and qs or {}) do
		if not (Cl.ListaParaEntregar and Cl.ListaParaEntregar(q)) then
			local okM, m = pcall(AD.Mision, q)
			local ob = okM and type(m) == "table" and m.objetivos
			if type(ob) == "table" then
				local matar, juntar = objetivosDe(Cl, q)
				for i = 1, #ob - 1, 3 do
					local t, id, n = ob[i], ob[i + 1], tonumber(ob[i + 2]) or 1
					if t == 1 and matar and type(id) == "number" and id > 0 then
						out[id] = true
					elseif t == 2 and juntar and type(id) == "number" and id > 0
						and ((Cl.CuantosObjetos and Cl.CuantosObjetos(id)) or 0) < n then
						local okF, f = pcall(AD.Fuentes, id)
						for _, p in ipairs(okF and type(f) == "table" and f.pnj or {}) do
							if (p.pct or 0) > 0 and p.id then out[p.id] = true end
						end
					end
				end
			end
		end
	end
	return out
end

-- Los datos se cargan una sola vez, unos segundos después de que haga falta
-- y fuera de combate (nunca al aparecer una placa).
local function pedirDatos()
	if armando then return end
	armando = true
	N.Una("combate.marcaDatos", 5, function()
		armando = false
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) ~= "table" or (InCombatLockdown and InCombatLockdown()) then return end
		if AD.Cargar and AD.Cargar() then
			genFaltan = nil
			if encendida() and MM.Ver then MM.Ver() end
		end
	end)
end

local function porMotor(unidad)
	local C = N.Cliente
	if type(C) ~= "table" or type(C.IdPnj) ~= "function" then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" then return nil end
	if not (AD.Listo and AD.Listo()) then
		if not (InCombatLockdown and InCombatLockdown()) then pedirDatos() end
		return nil
	end
	local gen = type(N.Diario) == "function" and N.Diario() or 0
	if genFaltan ~= gen and not (InCombatLockdown and InCombatLockdown()) then
		faltan, genFaltan = MM.ArmarFaltan(), gen
	end
	if not faltan then return nil end
	local ok, npc = pcall(C.IdPnj, unidad)
	if not ok or type(npc) ~= "number" then return nil end
	return faltan[npc] == true
end

function MM.Falta(unidad)
	if type(unidad) ~= "string" then return nil end
	if M.Legible(M.Llamar(UnitIsPlayer, unidad)) == true then return false end
	if M.Legible(M.Llamar(UnitIsDead, unidad)) == true then return false end
	if M.Legible(M.Llamar(UnitIsQuestBoss, unidad)) == true then return true end
	-- En combate, sin leer el cuadro de cada placa (pesa con muchas a la vista):
	-- solo lo que sabe el motor; al salir del combate se repasa todo (1.2.0).
	local a = nil
	if not (InCombatLockdown and InCombatLockdown()) then a = porCuadro(unidad) end
	if a == true then return true end
	local b = porMotor(unidad)
	if b == true then return true end
	if a == nil and b == nil then return nil end
	return false
end

-- Lo mismo, recordado por GUID mientras tu registro no cambie. Lo de un
-- combate no se recuerda (en combate no se lee el cuadro: es a medias).
local function generacion()
	if type(N.Diario) ~= "function" then return 0 end
	local g = N.Diario()
	return type(g) == "number" and g or 0
end

function MM.Recordada(unidad)
	if type(unidad) ~= "string" then return nil end
	if M.Legible(M.Llamar(UnitIsPlayer, unidad)) == true then return false end
	if M.Legible(M.Llamar(UnitIsDead, unidad)) == true then return false end
	local gen = generacion()
	if gen ~= genSabido then sabido, nSabido, genSabido = {}, 0, gen end
	local guid = M.Legible(M.Llamar(UnitGUID, unidad))
	-- Solo criaturas (Creature-/Vehicle-): un jugador o una mascota no llevan la marca.
	if type(guid) ~= "string" or not (guid:find("^Creature%-") or guid:find("^Vehicle%-")) then guid = nil end
	if guid and sabido[guid] ~= nil then return sabido[guid] end
	MM.lecturas = (MM.lecturas or 0) + 1 -- (pruebas: cuántas veces se leyó de verdad)
	local v = MM.Falta(unidad)
	if guid and v ~= nil and not (InCombatLockdown and InCombatLockdown()) then
		if nSabido >= TOPE_SABIDO then sabido, nSabido = {}, 0 end
		sabido[guid] = v
		nSabido = nSabido + 1
	end
	return v
end

---------------------------------------------------------------------------
-- La marca
---------------------------------------------------------------------------
local function placaDe(unidad)
	if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil end
	local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, unidad)
	if not ok or type(p) ~= "table" then return nil end
	if p.IsForbidden and p:IsForbidden() then return nil end
	return p
end

-- El marco que el jugador ve y su barra de vida.
local function partes(placa)
	local uf = rawget(placa, "UnitFrame")
	if type(uf) ~= "table" or (uf.IsForbidden and uf:IsForbidden()) then uf = nil end
	local barra
	if uf then
		barra = rawget(uf, "healthBar")
		local cont = rawget(uf, "HealthBarsContainer")
		if not barra and type(cont) == "table" then barra = rawget(cont, "healthBar") end
		if type(barra) ~= "table" then barra = nil end
	end
	return uf or placa, barra
end

local function brilloMedia()
	local T = N.Kit
	if T and T.Medio then
		local ok, p = pcall(T.Medio, "glow")
		if ok and type(p) == "string" then return p end
	end
	return "Interface\\Buttons\\WHITE8x8"
end

local function nueva()
	local m = CreateFrame("Frame")
	m:SetSize(TAM, TAM)
	m.caja = K.Caja(m, { fondo = "fondo", alfaFondo = K.OPACIDAD.hud, borde = "mision", corte = K.CORTE.casilla })
	m.Icono = K.Icono(m, "ic-misiones", TAM - 6, "mision")
	m.Icono:SetPoint("CENTER", m, "CENTER", 0, 0)
	-- El brillo: un marco aparte, debajo de la barra, que late.
	local g = CreateFrame("Frame")
	g.Luz = g:CreateTexture(nil, "BACKGROUND")
	g.Luz:SetTexture(brilloMedia())
	g.Luz:SetBlendMode("ADD")
	g.Luz:SetAllPoints(g)
	K.Pintar(g.Luz, function(t) t:SetVertexColor(K.Color("mision")) end)
	local ag = g:CreateAnimationGroup()
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(0.85)
	a:SetToAlpha(0.3)
	a:SetDuration(0.9)
	a:SetSmoothing("IN_OUT")
	ag:SetLooping("BOUNCE")
	g.late = ag
	m.Aura = g
	return m
end

local function soltar(unidad)
	local m = marcas[unidad]
	if not m then return end
	marcas[unidad] = nil
	m.Aura.late:Stop()
	m.Aura:Hide()
	m.Aura:ClearAllPoints()
	m.Aura:SetParent(nil)
	m:Hide()
	m:ClearAllPoints()
	m:SetParent(nil)
	reserva[#reserva + 1] = m
end

-- (1.5.0: el ícono de misión del motor ya no se mira: se va con él.)
local function iconoDelMotor() return false end

local function poner(unidad)
	local placa = placaDe(unidad)
	if not placa then soltar(unidad) return end
	local m = marcas[unidad]
	if not m then
		m = table.remove(reserva) or nueva()
		marcas[unidad] = m
	end
	local dueno, barra = partes(placa)
	local ok = pcall(function()
		local ref = barra or dueno
		m:SetParent(dueno)
		m:ClearAllPoints()
		if barra then
			m:SetPoint("RIGHT", barra, "LEFT", -4, 0)
		else
			m:SetPoint("BOTTOM", dueno, "TOP", 0, 2)
		end
		m:SetFrameStrata(ref:GetFrameStrata())
		m:SetFrameLevel(ref:GetFrameLevel() + 6)
		local g = m.Aura
		g:SetParent(dueno)
		g:ClearAllPoints()
		g:SetPoint("TOPLEFT", ref, "TOPLEFT", -8, 6)
		g:SetPoint("BOTTOMRIGHT", ref, "BOTTOMRIGHT", 8, -6)
		g:SetFrameStrata(ref:GetFrameStrata())
		g:SetFrameLevel(math.max(0, ref:GetFrameLevel() - 1))
	end)
	if not ok then soltar(unidad) return end
	-- Si el motor ya puso su calavera, no se repite el ícono.
	m:SetShown(not iconoDelMotor(unidad))
	local luz = M.Opt("marcaMisionBrillo") and true or false
	m.Aura:SetShown(luz)
	N.Kit.Latir(m.Aura.late, luz) -- 1.5.1: quieto con «Menos movimiento»
end

local function revisar(unidad)
	if not (encendida() and placas[unidad]) then soltar(unidad) return end
	if MM.Recordada(unidad) == true then poner(unidad) else soltar(unidad) end
end

local function todas()
	pendiente = false
	for u in pairs(marcas) do
		if not placas[u] then soltar(u) end
	end
	for u in pairs(placas) do K.Llamar(revisar, u) end
end

-- Muchos eventos seguidos (QUEST_LOG_UPDATE): se repasa una vez.
local function pronto(seg)
	if pendiente then return end
	pendiente = true
	N.Despues(seg or 0.3, todas)
end

-- Las placas que ya están a la vista (al encender o al entrar).
local function leerPlacas()
	for u in pairs(placas) do placas[u] = nil end
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
	local lista = M.Llamar(C_NamePlate.GetNamePlates)
	if type(lista) ~= "table" or M.Secreto(lista) then return end
	for _, p in ipairs(lista) do
		local u = type(p) == "table" and (rawget(p, "namePlateUnitToken") or (type(p.UnitFrame) == "table" and p.UnitFrame.unit))
		if type(u) == "string" and not M.Secreto(u) then placas[u] = true end
	end
end

-- Lo llama M.Refrescar al cambiar un ajuste (también desde el asistente).
function MM.Ver()
	if not encendida() then
		for u in pairs(marcas) do soltar(u) end
		return
	end
	leerPlacas()
	pronto(0)
end

-- Cuántas placas llevan la marca ahora (pruebas, la página).
function MM.Cuantas()
	local n = 0
	for _ in pairs(marcas) do n = n + 1 end
	return n
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function cada(fn) return function(...) K.Llamar(fn, ...) end end

-- Algunas placas se arman un cuadro después: otra mirada, una sola pasada
-- por cuadro para todas las placas nuevas (1.4.7, O37: antes un temporizador
-- por placa; al entrar a un campamento llegan decenas juntas).
local nuevas = {}
local function otraMirada()
	for u in pairs(nuevas) do
		nuevas[u] = nil
		if placas[u] and marcas[u] then K.Llamar(poner, u) end
	end
end
MM.Nuevas = nuevas -- (pruebas)

N.Evento("NAME_PLATE_UNIT_ADDED", cada(function(_, unidad)
	if M.Secreto(unidad) or type(unidad) ~= "string" then return end
	placas[unidad] = true
	if encendida() then
		revisar(unidad)
		if marcas[unidad] then
			nuevas[unidad] = true
			N.UnaSiNo("combate.marcaNuevas", 0, otraMirada)
		end
	end
end))
N.Evento("NAME_PLATE_UNIT_REMOVED", cada(function(_, unidad)
	if M.Secreto(unidad) or type(unidad) ~= "string" then return end
	placas[unidad] = nil
	soltar(unidad)
end))
-- Tu registro cambió (una vez por ráfaga, ya calmada: Núcleo/Diario.lua).
N.AlDiario("combate.marcaMision", function() K.Llamar(function() if encendida() then pronto(0) end end) end)
N.Evento("PLAYER_REGEN_ENABLED", cada(function() if encendida() then pronto(0.2) end end))
N.Evento("PLAYER_ENTERING_WORLD", cada(function() MM.Ver() end))
N.Escuchar("ALFA_HIDDEN", function() K.Llamar(MM.Ver) end)
