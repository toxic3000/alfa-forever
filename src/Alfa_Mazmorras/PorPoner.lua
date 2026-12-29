-- Alfa - Mazmorras: comida y filo, lo que ya llevas y no traes puesto (1.9.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta aquí Alfa solo recordaba la comida y la piedra de afilar antes de un jefe (Consumibles.lua). En el campo se
-- quedaban en la bolsa. Esto dice QUÉ usar ahora, una cosa a la vez; el botón es uno más del recuadro
-- (Alfa_Comodidades/Botones.lua, AlfaReadyButton) y siempre lo aprietas tú.
--   * Tu arma sin nada: el veneno (pícaro), la piedra o el contrapeso (quien pega con ella) o el aceite (quien lanza).
--     Lo mismo con la otra mano si llevas un arma ahí. La lectura del arma es la de siempre: AlfaInicio.Arma.
--   * Sin «Bien alimentado»: la mejor comida que da un beneficio y te sirve. La lectura es la de Consumibles (MisBufos).
--   * Solo lo que LLEVAS y puedes usar a tu nivel. Lo que ya no pesa a tu nivel (25 niveles abajo), no se ofrece.
--   * Calla en pelea, en la ciudad, en montura, en vuelo, muerto o si el juego no deja saber qué traes puesto.
-- Ids, nivel y lo que da cada cosa: VMaNGOS (GPL-2+), item_template y spell_template. Una comida de Forever que no está
-- aquí se reconoce si su cuadro nombra «Bien alimentado» en el idioma de tu juego.
--
--   Po.Siguiente(filtro) -> { clave = "arma" | "otra" | "comida", id, ranura = 16 | 17 | nil } | nil
--        filtro(id) -> false para dejar algo en paz (candado, lo que pide una misión)
--   Po.Lleva() -> bool       ¿hay algo de esto en tus bolsas? (barato)
--   Po.Usado(clave)          le diste clic: no se vuelve a ofrecer mientras hace efecto
--   AlfaMazmorras.PorPoner / LlevaPorPoner / PorPonerUsado: lo mismo para los demás módulos

local ADDON, M = ...
local N = AlfaNucleo
local D = M.D
local Co = M.Consumibles

local type, ipairs, pairs, rawget = type, ipairs, pairs, rawget

local Po = {}
M.PorPoner = Po

Po.DE_MENOS = 25                                   -- niveles: más abajo que esto ya no pesa
Po.ESPERA = { comida = 32, arma = 6, otra = 6 }    -- s: comer (10 para el beneficio, 30 en total); aplicarlo a tu arma

-- { id, nivel que pide } de menor a mayor. (Piedras y contrapesos: Co.AFILAR, con su nivel en NIVEL.)
local NIVEL = { [2862] = 1, [2863] = 5, [2871] = 15, [7964] = 25, [12404] = 35, [18262] = 50,
	[3239] = 1, [3240] = 5, [3241] = 15, [7965] = 25, [12643] = 35 }
local function lista(t)
	local out = {}
	for i = 1, #t, 2 do out[#out + 1] = t[i] NIVEL[t[i]] = t[i + 1] end
	return out
end
Po.ARMA = {
	instantaneo = lista({ 6947, 20, 6949, 28, 6950, 36, 8926, 44, 8927, 52, 8928, 60 }),
	mortal = lista({ 2892, 30, 2893, 38, 8984, 46, 8985, 54, 20844, 60 }),
	heridas = lista({ 10918, 32, 10920, 40, 10921, 48, 10922, 56 }),
	hechizos = lista({ 20744, 5, 20746, 30, 20750, 40, 20749, 45 }),
	mana = lista({ 20745, 20, 20747, 40, 20748, 45 }),
	golpe = lista({ 3824, 24, 3829, 30 }), -- aceite de las Sombras y de Escarcha
}
-- Qué le toca a cada clase, en orden. «piedra»: la de tu tipo de arma. El chamán y el cazador no están: uno le pone sus
-- propios hechizos al arma y al otro su arma de mano casi no le cuenta.
local PARA = {
	WARRIOR = { "piedra", "golpe" }, PALADIN = { "piedra", "mana", "golpe" },
	ROGUE = { "instantaneo", "mortal", "heridas", "piedra", "golpe" },
	MAGE = { "hechizos", "mana" }, WARLOCK = { "hechizos", "mana" },
	PRIEST = { "mana", "hechizos" }, DRUID = { "mana", "hechizos" },
}
-- (la segunda arma: el veneno que se acumula, primero)
local PARA_OTRA = { ROGUE = { "mortal", "instantaneo", "heridas", "piedra", "golpe" }, WARRIOR = PARA.WARRIOR }

-- La comida: id -> { nivel, cuánto pesa, a quién le sirve | nil = a todos }
local COMIDA = {}
Po.COMIDA = COMIDA
local function comida(pesa, para, t)
	for i = 1, #t, 2 do COMIDA[t[i]] = { t[i + 1], pesa, para } end
end
comida(2, nil, { 2680, 1, 2888, 1, 5472, 1, 5474, 1, 6888, 1, 11584, 1, 12224, 1, 17197, 1, 17199, 1, 7806, 1, 7807, 1, 7808, 1 })
comida(4, nil, { 724, 5, 2683, 5, 2684, 5, 2687, 5, 3220, 5, 3662, 5, 5476, 5, 5477, 5, 5525, 5 })
comida(6, nil, { 1082, 10, 5479, 12, 1017, 15, 3663, 15, 3664, 15, 3665, 15, 3666, 15, 3726, 15, 3727, 15, 5480, 15, 5527, 15, 12209, 15 })
comida(8, nil, { 3728, 20, 20074, 20, 3729, 25, 4457, 25, 6038, 25, 12210, 25, 12211, 25, 12212, 25, 12213, 25, 12214, 25, 13851, 25 })
comida(12, nil, { 12215, 35, 17222, 35, 12216, 40, 12218, 40, 16971, 40, 18045, 40 })
comida(10, nil, { 13927, 35, 11950, 45, 13934, 45 })   -- aguante
comida(11, "pega", { 13928, 35, 13810, 45 })           -- agilidad; fuerza
comida(20, "pega", { 20452, 45 })                      -- fuerza
comida(11, "lanza", { 13929, 35, 13931, 35, 13813, 45, 18254, 45 }) -- espíritu, maná, intelecto
comida(25, nil, { 21023, 55 })
local PEGA = { WARRIOR = true, ROGUE = true, HUNTER = true, PALADIN = true }
local LANZA = { MAGE = true, WARLOCK = true, PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }

local function leer(v) return D.Legible(v) end
local function si(nombre, ...)
	local f = rawget(_G, nombre)
	return type(f) == "function" and leer(D.Llamar(f, ...)) == true
end
local function clase()
	local _, c = D.Llamar(rawget(_G, "UnitClass"), "player")
	return leer(c)
end

---------------------------------------------------------------------------
-- Lo que llevas (una vuelta por las bolsas cada vez que cambian)
---------------------------------------------------------------------------
local lleva        -- { [id] = true }
local nuevas = {}  -- id -> ¿su cuadro nombra «Bien alimentado»? (se pregunta una vez por objeto)
local TODO = {}
for _, l in pairs(Po.ARMA) do for _, id in ipairs(l) do TODO[id] = true end end
for _, l in pairs(Co.AFILAR) do for _, id in ipairs(l) do TODO[id] = true end end
for id in pairs(COMIDA) do TODO[id] = true end

local function esConsumible(id)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI.GetItemInfoInstant
	local _, _, _, _, _, cl = D.Llamar(f, id)
	return leer(cl) == 0
end

local function daBeneficio(bolsa, casilla, id)
	if nuevas[id] ~= nil then return nuevas[id] end
	if not esConsumible(id) then nuevas[id] = false return false end
	local T, nombre = rawget(_G, "C_TooltipInfo"), Co.BienAlimentado()
	if not (type(T) == "table" and nombre) then return false end
	local d = leer(D.Llamar(T.GetBagItem, bolsa, casilla))
	local lineas = type(d) == "table" and leer(d.lines)
	if type(lineas) ~= "table" or #lineas < 2 then return false end -- (el juego aún no lo trae: otra vez será)
	nombre = nombre:lower()
	nuevas[id] = false
	for _, l in ipairs(lineas) do
		local t = type(l) == "table" and leer(l.leftText)
		if type(t) == "string" and t:lower():find(nombre, 1, true) then nuevas[id] = true break end
	end
	return nuevas[id]
end

local function mirar()
	if lleva then return lleva end
	lleva = {}
	for bolsa = 0, NUM_BAG_SLOTS or 4 do
		for casilla = 1, N.BolsaCasillas(bolsa) do
			local i = N.BolsaInfo(bolsa, casilla)
			local id = i and N.LeerNumero(i.itemID)
			if id and (TODO[id] or daBeneficio(bolsa, casilla, id)) then lleva[id] = true end
		end
	end
	return lleva
end
function Po.Lleva() return next(mirar()) ~= nil end
function Po.Olvidar() lleva = nil end
N.Evento("BAG_UPDATE_DELAYED", Po.Olvidar)

---------------------------------------------------------------------------
-- Qué toca
---------------------------------------------------------------------------
local usado = {} -- clave -> hasta cuándo no se ofrece
function Po.Usado(clave) usado[clave] = GetTime() + (Po.ESPERA[clave] or 6) end

function Po.EsMomento()
	return not (si("InCombatLockdown") or si("IsResting") or si("IsMounted") or si("UnitOnTaxi", "player") or si("UnitIsDeadOrGhost", "player"))
end

local function sirve(id, nivel, filtro)
	local pide = NIVEL[id] or (COMIDA[id] and COMIDA[id][1]) or Co.NivelPide(id)
	return lleva[id] and pide <= nivel and nivel - pide <= Po.DE_MENOS and not (filtro and filtro(id) == false)
end

local function paraArma(ranura, quiere, nivel, filtro)
	local tipo = Co.TipoArma(ranura)
	if not tipo then return nil end
	local AI = rawget(_G, "AlfaInicio")
	local arma = type(AI) == "table" and D.Llamar(AI.Arma, ranura == 17 and 1 or 0)
	if type(arma) ~= "table" or arma.tiene then return nil end -- (no se sabe, o ya trae algo)
	for _, q in ipairs(quiere) do
		local l = q == "piedra" and Co.AFILAR[tipo] or Po.ARMA[q] or {}
		for i = #l, 1, -1 do if sirve(l[i], nivel, filtro) then return l[i] end end
	end
end

function Po.Siguiente(filtro)
	if not Po.EsMomento() or not Po.Lleva() then return nil end
	local c, nivel, ahora = clase(), D.Nivel(), GetTime()
	for _, x in ipairs({ { "arma", 16, PARA[c] }, { "otra", 17, PARA_OTRA[c] } }) do
		if x[3] and ahora >= (usado[x[1]] or 0) then
			local id = paraArma(x[2], x[3], nivel, filtro)
			if id then return { clave = x[1], id = id, ranura = x[2] } end
		end
	end
	if ahora < (usado.comida or 0) then return nil end
	local mejor, pesa = nil, -1
	for id in pairs(lleva) do
		local f = COMIDA[id] or (nuevas[id] and { 0, 1 })
		if f and f[2] >= pesa and (not f[3] or (f[3] == "pega" and PEGA[c]) or (f[3] == "lanza" and LANZA[c])) and sirve(id, nivel, filtro)
			and (f[2] > pesa or id < mejor) then mejor, pesa = id, f[2] end
	end
	if not mejor then return nil end
	local comido, _, nose = Co.MisBufos()
	if comido or nose then return nil end
	return { clave = "comida", id = mejor }
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.PorPoner, AlfaMazmorras.LlevaPorPoner, AlfaMazmorras.PorPonerUsado = Po.Siguiente, Po.Lleva, Po.Usado
