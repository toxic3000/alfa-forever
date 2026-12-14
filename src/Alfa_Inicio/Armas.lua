-- Alfa - Inicio: tus armas (1.5.7, C2). toxic3000 / La Jauría. GPL-3.0.
--
-- Subiendo, cambiar a un arma con la habilidad baja es fallar golpes sin
-- saber por qué; y aprender un arma nueva es un paseo a la capital que nadie
-- explica. Aquí:
--   * tu habilidad con cada arma (del juego: C_SkillInfo), para tu ficha;
--   * el arma que llevas en la mano, si su habilidad va a menos de la mitad
--     de su tope: «Mazas 45/150: fallas más hasta subirla (pega a enemigos de
--     tu nivel)», en tu ficha y en un aviso tranquilo al cambiar de arma (uno
--     por arma al día, nunca en combate);
--   * quién te enseña la que te falta: los maestros de armas de los datos de
--     Alfa (AlfaDatos.QuienEnsenaArma / MaestrosDeArmas, solo ids; los
--     nombres los da el juego), el más cercano de tu lado, con «Llévame».
-- Nada se carga en combate ni al entrar: los datos se piden al usarlos.
--
--   AlfaArmas.Tuyas() -> { { linea, nombre, r, m, icono }, ... }   (la de la mano primero)
--   AlfaArmas.Mano() -> { linea, nombre, r, m } | nil              (el arma de la mano principal)
--   AlfaArmas.Baja() -> { linea, nombre, r, m } | nil              (la de la mano, a menos de la mitad)
--   AlfaArmas.LineaDe(enlace|id) -> linea | nil                     (la habilidad de un arma)
--   AlfaArmas.QuienEnsena(linea, cargar) -> { npc, nombre, costo, nivel, map, x, y } | nil
--   AlfaArmas.TeFaltan(cargar) -> { { linea, maestro }, ... }        (las que tu clase puede aprender)
--   AlfaArmas.Llevar(linea) -> bool                                 (la flecha al maestro, tu clic)
--   AlfaArmas.TextoBaja(b) / AlfaArmas.TextoMaestro(m, linea) -> texto
--   AlfaArmas.EnRanura(16|17|18) / AlfaArmas.Habilidad(linea) / AlfaArmas.OfertaBaja(arma) -> { linea, nombre, r, m } | nil
--   (1.7.7, 27: el aviso de habilidad baja mira las tres ranuras de armas, no solo la mano)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, format, floor = type, ipairs, pairs, pcall, tonumber, string.format, math.floor

local Ar = {}
M.Armas = Ar

-- Las líneas de habilidad de armas (las de C_SkillInfo) y su ícono del juego.
Ar.ICONOS = {
	[43] = "Interface\\Icons\\INV_Sword_04", [55] = "Interface\\Icons\\INV_Sword_06",
	[44] = "Interface\\Icons\\INV_Axe_01", [172] = "Interface\\Icons\\INV_Axe_04",
	[54] = "Interface\\Icons\\INV_Mace_01", [160] = "Interface\\Icons\\INV_Mace_04",
	[45] = "Interface\\Icons\\INV_Weapon_Bow_05", [46] = "Interface\\Icons\\INV_Weapon_Rifle_01",
	[226] = "Interface\\Icons\\INV_Weapon_Crossbow_01", [176] = "Interface\\Icons\\INV_ThrowingKnife_02",
	[136] = "Interface\\Icons\\INV_Staff_08", [173] = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
	[228] = "Interface\\Icons\\INV_Wand_01", [229] = "Interface\\Icons\\INV_Spear_06",
	[473] = "Interface\\Icons\\INV_Gauntlets_04",
}
-- La subclase de un arma (clase 2 del juego) -> su línea de habilidad.
Ar.SUBCLASE = { [0] = 44, [1] = 172, [2] = 45, [3] = 46, [4] = 54, [5] = 160, [6] = 229, [7] = 43, [8] = 55,
	[10] = 136, [13] = 473, [15] = 173, [16] = 176, [18] = 226, [19] = 228 }
-- La máscara de clases de los datos (1 guerrero, 2 paladín, 4 cazador, 8 pícaro, 16 sacerdote,
-- 64 chamán, 128 mago, 256 brujo, 1024 druida).
Ar.BIT_CLASE = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
Ar.MITAD = 0.5

local function leer(v) return N.Leer(v) end
local function numero(v) return N.LeerNumero(v, nil) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function bit(m, b)
	m, b = tonumber(m) or 0, tonumber(b) or 0
	if b <= 0 then return false end
	return floor(m / b) % 2 == 1
end

---------------------------------------------------------------------------
-- Tu habilidad (del juego)
---------------------------------------------------------------------------
function Ar.Tuyas()
	local out = {}
	local S = rawget(_G, "C_SkillInfo")
	if not (type(S) == "table" and S.GetNumSkillLines and S.GetSkillLineInfo) then return out end
	local ok, n = pcall(S.GetNumSkillLines)
	for i = 1, ok and numero(n) or 0 do
		local bien, info = pcall(S.GetSkillLineInfo, i)
		if bien and type(info) == "table" and leer(info.isHeader) ~= true then
			local linea, r, mx = numero(info.skillID), numero(info.rank), numero(info.maxRank)
			local nombre = leer(info.skillName) or leer(info.name)
			if linea and Ar.ICONOS[linea] and r and mx and mx > 0 then
				out[#out + 1] = { linea = linea, nombre = type(nombre) == "string" and nombre or tostring(linea), r = r, m = mx,
					icono = Ar.ICONOS[linea] }
			end
		end
	end
	local mano = Ar.LineaMano()
	table.sort(out, function(a, b)
		if (a.linea == mano) ~= (b.linea == mano) then return a.linea == mano end
		if a.r / a.m ~= b.r / b.m then return a.r / a.m > b.r / b.m end
		return a.nombre < b.nombre
	end)
	return out
end

-- La línea de habilidad de un arma (enlace o id), o nil si no es un arma.
function Ar.LineaDe(x)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	if type(f) ~= "function" or x == nil then return nil end
	local ok, _, _, _, _, _, clase, sub = pcall(f, x)
	clase, sub = ok and numero(clase), ok and numero(sub)
	if clase ~= 2 or sub == nil then return nil end
	return Ar.SUBCLASE[sub]
end

-- 1.7.7 (27): las tres ranuras de armas: la mano (16), la otra mano (17) y la de distancia (18).
Ar.RANURAS = { 16, 17, 18 }

function Ar.LineaRanura(ranura)
	local f = rawget(_G, "GetInventoryItemID")
	if type(f) ~= "function" then return nil end
	local ok, id = pcall(f, "player", ranura or 16)
	id = ok and numero(id) or nil
	return id and Ar.LineaDe(id) or nil
end

function Ar.LineaMano() return Ar.LineaRanura(16) end

-- Tu habilidad con una línea de armas. -> { linea, nombre, r, m } | nil
function Ar.Habilidad(linea)
	if not linea then return nil end
	for _, a in ipairs(Ar.Tuyas()) do if a.linea == linea then return a end end
	return nil
end

function Ar.EnRanura(ranura) return Ar.Habilidad(Ar.LineaRanura(ranura)) end
function Ar.Mano() return Ar.EnRanura(16) end

local function baja(a) return a and a.r < a.m * Ar.MITAD and a or nil end

-- La de esa ranura (de fábrica, la mano), a menos de la mitad.
function Ar.Baja(ranura) return baja(Ar.EnRanura(ranura or 16)) end

function Ar.TextoBaja(a)
	return format(L["%s %d/%d: fallas más hasta subirla (pega a enemigos de tu nivel)."], a.nombre, a.r, a.m)
end

-- 1.7.7 (27): un arma que te ofrecen (enlace o id) cuya habilidad sabes, pero baja (la línea de la
-- oferta la dice con AlfaBuilds.LineaArma). Un arma que no sabes usar no entra aquí (eso lo dice el maestro de armas).
--   Ar.OfertaBaja(x) -> { linea, nombre, r, m } | nil
function Ar.OfertaBaja(x) return baja(Ar.Habilidad(Ar.LineaDe(x))) end

---------------------------------------------------------------------------
-- Quién te enseña (los datos de Alfa)
---------------------------------------------------------------------------
local function datos(cargar)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" then return nil end
	if AD.Listo and not AD.Listo() then
		if not cargar or enCombate() or not (AD.Cargar and AD.Cargar()) then return nil end
	end
	return AD
end

local function clase()
	if not UnitClass then return nil end
	local ok, _, c = pcall(UnitClass, "player")
	c = ok and leer(c) or nil
	return type(c) == "string" and c or nil
end

-- -> { npc, nombre, costo, nivel, map, x, y } | nil (el más cercano de tu lado)
function Ar.QuienEnsena(linea, cargar)
	linea = tonumber(linea)
	local AD = linea and datos(cargar)
	if not (AD and type(AD.QuienEnsenaArma) == "function") then return nil end
	local ok, l = pcall(AD.QuienEnsenaArma, linea)
	if not (ok and type(l) == "table") or #l == 0 then return nil end
	local por, npcs = {}, {}
	for _, e in ipairs(l) do
		local npc = tonumber(type(e) == "table" and e.npc)
		if npc and not por[npc] then por[npc] = e npcs[#npcs + 1] = npc end
	end
	local m
	if type(AD.MasCercano) == "function" then
		local okM, r = pcall(AD.MasCercano, npcs)
		m = okM and type(r) == "table" and r or nil
	end
	local npc = m and m.ref or npcs[1]
	local e = por[npc]
	if not e then return nil end
	local function nombre(tipo, id)
		if type(AD.Nombre) ~= "function" or not id then return nil end
		local okN, s = pcall(AD.Nombre, tipo, id)
		return okN and type(s) == "string" and s ~= "" and s or nil
	end
	return { npc = npc, nombre = nombre("pnj", npc), costo = tonumber(e.costo), nivel = tonumber(e.nivel),
		map = m and m.map, x = m and m.x, y = m and m.y, zona = m and nombre("area", m.zona) }
end

-- Las armas que tu clase puede aprender y aún no sabes, con su maestro más cercano.
function Ar.TeFaltan(cargar)
	local out = {}
	local AD = datos(cargar)
	if not (AD and type(AD.MaestrosDeArmas) == "function") then return out end
	local b = Ar.BIT_CLASE[clase() or ""]
	if not b then return out end
	local sabes = {}
	for _, a in ipairs(Ar.Tuyas()) do sabes[a.linea] = true end
	local ok, lista = pcall(AD.MaestrosDeArmas)
	if not (ok and type(lista) == "table") then return out end
	local ya = {}
	for _, ma in ipairs(lista) do
		for _, w in ipairs(type(ma) == "table" and type(ma.armas) == "table" and ma.armas or {}) do
			local linea = tonumber(w.linea)
			if linea and Ar.ICONOS[linea] and not sabes[linea] and not ya[linea] and bit(w.clases, b) then
				ya[linea] = true
				out[#out + 1] = { linea = linea }
			end
		end
	end
	table.sort(out, function(x, y) return x.linea < y.linea end)
	return out
end

-- El nombre de una línea en tu idioma (el juego), o nil.
function Ar.NombreLinea(linea)
	local S = rawget(_G, "C_SkillInfo")
	if type(S) == "table" and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, linea)
		local n = ok and type(info) == "table" and (leer(info.skillName) or leer(info.name)) or nil
		if type(n) == "string" and n ~= "" then return n end
	end
	local Sp = rawget(_G, "GetSkillLineDisplayName")
	if type(Sp) == "function" then
		local ok, n = pcall(Sp, linea)
		n = ok and leer(n) or nil
		if type(n) == "string" and n ~= "" then return n end
	end
	return nil
end

function Ar.TextoMaestro(m, linea)
	local arma = Ar.NombreLinea(linea) or L["Esa arma"]
	local quien = m.nombre or L["un maestro de armas"]
	local donde = m.zona
	local costo = m.costo and m.costo > 0 and N.Dinero(m.costo, true) or nil
	if donde and costo then return format(L["%s: te la enseña %s, en %s, por %s."], arma, quien, donde, costo) end
	if costo then return format(L["%s: te la enseña %s, por %s."], arma, quien, costo) end
	return format(L["%s: te la enseña %s."], arma, quien)
end

-- La flecha al maestro más cercano (tu clic).
function Ar.Llevar(linea)
	if enCombate() then
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		N.FueraDeCombate("inicio.armas.llevar", function() Ar.Llevar(linea) end)
		return false
	end
	local m = Ar.QuienEnsena(linea, true)
	local V = N.Viaje
	if not (m and m.map and m.x and V and V.Destino) then
		N.Imprimir(L["Aún no sé dónde está ese maestro de armas: pregunta a un guardia de tu ciudad."])
		return false
	end
	local ok, si = pcall(V.Destino, m.map, m.x, m.y, m.nombre or L["Maestro de armas"])
	return ok and si ~= false
end

---------------------------------------------------------------------------
-- Al cambiar de arma: un aviso tranquilo si su habilidad va muy baja (uno
-- por arma al día; nunca en combate ni con Alfa sencillo).
---------------------------------------------------------------------------
-- 1.7.7 (27): las tres ranuras de armas, cada una con lo que llevaba antes (la munición no es arma).
Ar.CADA = 86400
local antes = {}
local function revisarRanura(ranura)
	if enCombate() then return end
	local linea = Ar.LineaRanura(ranura)
	local cambio = linea ~= antes[ranura]
	antes[ranura] = linea
	if not (cambio and linea) then return end
	local b = Ar.Baja(ranura)
	if not b then return end
	local d = N.DatosPersonaje and N.DatosPersonaje("inicio") or {}
	d.armasAvisadas = type(d.armasAvisadas) == "table" and d.armasAvisadas or {}
	local ahora = time and time() or 0
	if ahora - (tonumber(d.armasAvisadas[linea]) or 0) < Ar.CADA then return end
	d.armasAvisadas[linea] = ahora
	if K and K.Aviso then
		K.Aviso({ titulo = L["Tus armas"], texto = Ar.TextoBaja(b), icono = "ic-personaje", tono = "aviso", detalle = true,
			prioridad = "util", accion = { texto = L["Ver mi ficha"], alClic = function() if M.Ficha and M.Ficha.Abrir then M.Ficha.Abrir("yo") end end } })
	end
end
Ar.RevisarRanura = revisarRanura
function Ar.RevisarMano() return revisarRanura(16) end

local VIGILADA = { [16] = true, [17] = true, [18] = true }
N.Evento("PLAYER_EQUIPMENT_CHANGED", function(_, ranura)
	ranura = tonumber(ranura)
	local cuales = ranura and (VIGILADA[ranura] and { ranura } or nil) or Ar.RANURAS
	if not cuales then return end
	for _, r in ipairs(cuales) do
		local fn = function() revisarRanura(r) end
		if N.Una then N.Una("inicio.armas." .. r, 1, fn) else fn() end
	end
end)
N.AlConectar(function() for _, r in ipairs(Ar.RANURAS) do antes[r] = Ar.LineaRanura(r) end end)

AlfaArmas = {
	Tuyas = Ar.Tuyas, Mano = Ar.Mano, Baja = Ar.Baja, LineaDe = Ar.LineaDe, QuienEnsena = Ar.QuienEnsena,
	TeFaltan = Ar.TeFaltan, Llevar = Ar.Llevar, TextoBaja = Ar.TextoBaja, TextoMaestro = Ar.TextoMaestro,
	NombreLinea = Ar.NombreLinea,
	-- 1.7.7 (27)
	EnRanura = Ar.EnRanura, Habilidad = Ar.Habilidad, OfertaBaja = Ar.OfertaBaja,
}
