-- Alfa - Mazmorras: lo que te falta tomar antes de un jefe (1.3.7).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Al apuntar a un jefe fuera de combate (EnVivo.lua llama a Co.AlJefe) y al
-- entrar a una banda, un aviso chico con lo que no llevas puesto o encima:
--   * comida de bufo («Bien alimentado»), desde el nivel COMIDA o en banda;
--   * frasco o elixir, solo en banda;
--   * piedra de salud, si hay un brujo en tu grupo (o lo eres) y no llevas;
--   * munición, si eres cazador y te quedan pocas;
--   * 1.7.7 (37): la piedra de afilar o el contrapeso que llevas, si tu arma no tiene nada (Co.Afilar).
-- Una vez por jefe y por entrada; nunca en combate; espera a que Alfa esté
-- libre (N.AlLibre) para no taparte una cinemática o una pantalla de carga.
-- Solo se leen tus propios bufos y tus bolsas, nada del enemigo.
-- Ajuste: mazmorras.consumibles (sí).
--
--   Co.Faltas(enBanda) -> { texto, ... }    Co.AlJefe(key, jefe)    Co.AlEntrarBanda()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format

local Co = {}
M.Consumibles = Co

local ID = D.ID
local COMIDA = 30      -- desde este nivel se recuerda la comida en mazmorras
local MUNICION = 200   -- menos de esto, se recuerda

local function leer(v) return D.Legible(v) end
local function activo() return N.Get(ID, "consumibles") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- «Bien alimentado» de la comida de bufo (sus hechizos más comunes; su
-- nombre en el idioma del cliente sale del primero que el juego conozca).
local COMIDA_IDS = { 19705, 19706, 19708, 19709, 19710, 19711, 24799, 18191, 18192, 18193, 18194, 18125, 18141, 22730, 25661, 5004, 5005, 5006, 5007, 10256, 10257 }
local ICONO_COMIDA = 136000 -- Spell_Misc_Food
-- Frascos y elixires (de batalla y de guardián) de Clásico, y el Espíritu de Zanza.
local ELIXIR_IDS = {
	17626, 17627, 17628, 17629, 17538, 11405, 11334, 11328, 3160, 2374, 11396, 17535, 11474, 26276, 7844, 21920,
	17539, 11390, 3593, 11348, 11349, 3220, 673, 17537, 3164, 2378, 3166, 24382, 16323, 16329, 11406, 17549, 17548,
}
-- Piedras de salud (de menor a mayor, con sus talentos).
local PIEDRAS = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 }

local function conjunto(t)
	local s = {}
	for _, id in ipairs(t) do s[id] = true end
	return s
end
local ES_COMIDA, ES_ELIXIR = conjunto(COMIDA_IDS), conjunto(ELIXIR_IDS)

local nombreComida
local function nombreBienAlimentado()
	if nombreComida ~= nil then return nombreComida end
	nombreComida = false
	local S = rawget(_G, "C_Spell")
	for _, id in ipairs(COMIDA_IDS) do
		local n
		if type(S) == "table" and type(S.GetSpellName) == "function" then n = D.Llamar(S.GetSpellName, id) end
		if not n and GetSpellInfo then n = D.Llamar(GetSpellInfo, id) end
		if type(n) == "string" and n ~= "" then nombreComida = n break end
	end
	return nombreComida
end

-- Tus bufos: -> comida, elixir, no se sabe
local function misBufos()
	local comida, elixir, nose = false, false, false -- (nose: el juego escondió alguno, 1.9.7)
	local nombre = nombreBienAlimentado()
	local CU = rawget(_G, "C_UnitAuras")
	for i = 1, 40 do
		local id, icono, n
		if type(CU) == "table" and type(CU.GetAuraDataByIndex) == "function" then
			local a = D.Llamar(CU.GetAuraDataByIndex, "player", i, "HELPFUL")
			if N.Secreto(a) then nose = true break end
			if type(a) ~= "table" then break end
			if N.Secreto(a.spellId) then nose = true end
			id, icono, n = leer(a.spellId), leer(a.icon), leer(a.name)
		elseif UnitBuff then
			local nb, ic, _, _, _, _, _, _, _, sid = D.Llamar(UnitBuff, "player", i)
			if not leer(nb) then break end
			id, icono, n = leer(sid), leer(ic), leer(nb)
		else
			break
		end
		if ES_COMIDA[id] or icono == ICONO_COMIDA or (nombre and n == nombre) then comida = true end
		if ES_ELIXIR[id] then elixir = true end
	end
	return comida, elixir, nose
end
Co.MisBufos, Co.BienAlimentado = misBufos, nombreBienAlimentado

local function cuantos(id)
	local CI = rawget(_G, "C_Item")
	local fn = type(CI) == "table" and CI.GetItemCount or rawget(_G, "GetItemCount")
	local n = type(fn) == "function" and leer(D.Llamar(fn, id)) or 0
	return type(n) == "number" and n or 0
end

local function clase(unidad)
	if not UnitClass then return nil end
	local ok, _, c = pcall(UnitClass, unidad)
	return ok and leer(c) or nil
end

local function hayBrujo()
	if clase("player") == "WARLOCK" then return true end
	local n = GetNumGroupMembers and leer(D.Llamar(GetNumGroupMembers)) or 0
	if type(n) ~= "number" or n <= 1 then return false end
	local banda = IsInRaid and IsInRaid()
	for i = 1, (banda and n or n - 1) do
		local u = (banda and "raid" or "party") .. i
		if clase(u) == "WARLOCK" then return true end
	end
	return false
end

local function tengoPiedra()
	for _, id in ipairs(PIEDRAS) do if cuantos(id) > 0 then return true end end
	return false
end

-- 1.7.7 (37): una piedra de afilar (filos) o un contrapeso (mazas y bastones) que llevas y tu arma sin nada: daño gratis
-- que se queda en la bolsa. Ids del juego (los de VMaNGOS, GPL-2+: item_template, sus «Sharpening Stone» y «Weightstone»
-- de menor a mayor). La elemental sirve a cualquier arma cuerpo a cuerpo. Si no la llevas, no se dice nada (nada de
-- empujar compras). El arma se lee una sola vez para todo Alfa: AlfaInicio.Arma (Alfa_Inicio/Clase.lua).
Co.AFILAR = {
	filo = { 2862, 2863, 2871, 7964, 12404, 18262 },
	peso = { 3239, 3240, 3241, 7965, 12643, 18262 },
}
-- Subclase de arma (Enum.ItemWeaponSubclass): hachas, armas de asta, espadas y dagas; mazas y bastones.
local FILO = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }
local PESO = { [4] = true, [5] = true, [10] = true }

-- El arma de esa ranura (16 la mano, 17 la otra): -> "filo" | "peso" (la lista de Co.AFILAR) | "otra" | nil sin arma o con la caña de pescar
function Co.TipoArma(ranura)
	local id = GetInventoryItemID and leer(D.Llamar(GetInventoryItemID, "player", ranura))
	if type(id) ~= "number" then return nil end
	local CI = rawget(_G, "C_Item")
	local fn = (type(CI) == "table" and CI.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
	if type(fn) ~= "function" then return nil end
	local ok, _, _, _, _, _, claseObj, sub = pcall(fn, id)
	claseObj, sub = ok and leer(claseObj), ok and leer(sub)
	if claseObj ~= 2 or sub == 20 then return nil end
	return FILO[sub] and "filo" or PESO[sub] and "peso" or "otra"
end

-- -> texto | nil
function Co.Afilar()
	local Ai = rawget(_G, "AlfaInicio")
	if not (type(Ai) == "table" and type(Ai.Arma) == "function") then return nil end
	local tipo = Co.TipoArma(16)
	local lista = Co.AFILAR[tipo or ""]
	if not lista then return nil end
	local n = 0
	for _, x in ipairs(lista) do n = n + cuantos(x) end
	if n == 0 then return nil end
	local okA, arma = pcall(Ai.Arma, 0)
	if not (okA and type(arma) == "table") or arma.tiene then return nil end
	return tipo == "filo" and L["Usa la piedra de afilar que llevas: tu arma no tiene nada"]
		or L["Usa el contrapeso que llevas: tu arma no tiene nada"]
end

-- Lo que te falta: -> { texto, ... }
function Co.Faltas(enBanda)
	local out = {}
	local nivel = D.Nivel()
	local comida, elixir = misBufos()
	if not comida and (enBanda or nivel >= COMIDA) then out[#out + 1] = L["Comida de bufo («Bien alimentado»)"] end
	if enBanda and not elixir then out[#out + 1] = L["Un frasco o un elixir"] end
	if hayBrujo() and not tengoPiedra() then out[#out + 1] = L["Una piedra de salud (pídela a tu brujo)"] end
	local afilar = Co.Afilar()
	if afilar then out[#out + 1] = afilar end
	if clase("player") == "HUNTER" and GetInventoryItemCount then
		local n = leer(D.Llamar(GetInventoryItemCount, "player", 0))
		if type(n) == "number" and n < MUNICION then
			out[#out + 1] = N.Plural(n, L["Munición: te queda %d"], L["Munición: te quedan %d"])
		end
	end
	return out
end

local function avisar(titulo, faltas)
	if #faltas == 0 then return false end
	local lineas = {}
	for i, f in ipairs(faltas) do
		if i > 3 then break end
		lineas[i] = "\194\183 " .. f
	end
	if K and K.Aviso then
		K.Aviso({ titulo = titulo, texto = table.concat(lineas, "\n"), icono = "ic-mazmorra", tono = "aviso", duracion = 8 })
	else
		N.Imprimir(titulo .. " " .. table.concat(faltas, ", "))
	end
	return true
end

-- "party" | "raid" | nil
function Co.Tipo()
	if not (M.Crono and M.Crono.Instancia) then return nil end
	local dentro, tipo = M.Crono.Instancia()
	return dentro and tipo or nil
end

local libre = function(clave, fn, prioridad)
	if N.AlLibre then return N.AlLibre(clave, fn, prioridad) end
	return fn()
end

local vistos = {} -- key:jefe -> true (en esta entrada)

function Co.AlJefe(key, jefe)
	if not activo() or enCombate() or type(jefe) ~= "table" then return false end
	local llave = tostring(key) .. ":" .. tostring(jefe.id or jefe.nombre)
	if vistos[llave] or D.Vencido(key, jefe.id) then return false end
	vistos[llave] = true
	local tipo = Co.Tipo()
	local faltas = Co.Faltas(tipo == "raid")
	if #faltas == 0 then return false end
	libre("mazmorras.consumibles", function()
		if enCombate() then return end
		avisar(format(L["Antes de %s, te falta:"], type(jefe.nombre) == "string" and jefe.nombre or L["este jefe"]), Co.Faltas(tipo == "raid"))
	end, 3)
	return true
end

function Co.AlEntrarBanda()
	if not activo() then return false end
	local faltas = Co.Faltas(true)
	if #faltas == 0 then return false end
	libre("mazmorras.consumibles", function()
		if enCombate() then return end
		avisar(L["Antes de la banda, te falta:"], Co.Faltas(true))
	end, 3)
	return true
end

function Co.Olvidar() vistos = {} end

N.Evento("PLAYER_ENTERING_WORLD", function()
	vistos = {}
	local f = function()
		N.FueraDeCombate("mazmorras.consumibles", function()
			local tipo = Co.Tipo()
			if tipo == "raid" then Co.AlEntrarBanda() end
		end)
	end
	if N.Una then N.Una("mazmorras.consumiblesBanda", 8, f) elseif N.Despues then N.Despues(8, f) end
end)

---------------------------------------------------------------------------
-- 1.4.3 (47): lo que conviene llevar a ESTA mazmorra con TU clase y tu papel:
--   * pociones de salud (todos, desde el nivel 10);
--   * pociones de maná (si curas, o si usas maná desde el nivel 30);
--   * vendas (guerrero y pícaro: sin maná, se curan con primeros auxilios);
--   * venenos para tus armas (pícaro, desde el nivel 20);
--   * antídotos o remedios si sus jefes envenenan o enferman (de sus
--     consejos, Consejos/*.lua: se busca «veneno», «envenen», «enfermedad»).
-- Se cuentan tus objetos (C_Item.GetItemCount) por sus ids del juego: cada
-- cosa dice si ya llevas suficiente. Nada se compra ni se usa solo.
--   Co.Recomendados(key) -> { { clave, texto, tienes, quiere, ok }, ... }
---------------------------------------------------------------------------
Co.OBJETOS = {
	salud = { 118, 858, 929, 1710, 3928, 13446, 18839 },
	mana = { 2455, 3385, 3827, 6149, 13443, 13444, 18841 },
	vendas = { 1251, 2581, 3530, 3531, 6450, 6451, 8544, 8545, 14529, 14530 },
	venenos = { 6947, 6949, 6950, 8926, 8927, 8928, 2892, 2893, 8984, 8985, 20844 },
	antidoto = { 6452, 6453, 2633, 3386, 13462, 9030 },
	enfermedad = { 2633, 13462, 9030 },
}
local SIN_MANA = { WARRIOR = true, ROGUE = true }

-- 1.9.6 (9): una poción de más nivel que el tuyo no te sirve hoy: no cuenta. Si el juego aún no dice su nivel, cuenta.
local function nivelPide(id)
	local CI = rawget(_G, "C_Item")
	local fn = type(CI) == "table" and CI.GetItemInfo or rawget(_G, "GetItemInfo")
	if type(fn) ~= "function" then return 0 end
	local _, _, _, _, n = D.Llamar(fn, id)
	return N.LeerNumero(n) or 0
end
Co.NivelPide = nivelPide
local function contar(lista)
	local n, nivel = 0, D.Nivel() or 1
	for _, id in ipairs(lista) do
		local k = cuantos(id)
		if k > 0 and nivelPide(id) <= nivel then n = n + k end
	end
	return n
end

-- ¿Sus jefes envenenan o enferman? (de sus consejos, en español)
function Co.Peligros(key)
	local out = {}
	if type(key) ~= "string" then return out end
	for _, j in ipairs(D.Jefes(key) or {}) do
		for _, c in ipairs(type(j.consejos) == "table" and j.consejos or {}) do
			local t = type(c) == "table" and type(c[1]) == "string" and c[1]:lower() or ""
			if t:find("veneno", 1, true) or t:find("envenen", 1, true) then out.veneno = true end
			if t:find("enfermedad", 1, true) then out.enfermedad = true end
		end
	end
	return out
end

function Co.Recomendados(key)
	local out = {}
	local nivel = D.Nivel() or 1
	local c = clase("player")
	local papel = M.EnVivo and M.EnVivo.Papel and M.EnVivo.Papel() or "dano"
	local function poner(clave, texto, quiere)
		local n = contar(Co.OBJETOS[clave])
		out[#out + 1] = { clave = clave, texto = texto, tienes = n, quiere = quiere, ok = n >= quiere }
	end
	if nivel >= 10 then poner("salud", L["Pociones de salud"], papel == "tanque" and 5 or 3) end
	if c and not SIN_MANA[c] and (papel == "cura" or nivel >= 30) then poner("mana", L["Pociones de maná"], papel == "cura" and 4 or 2) end
	if c and SIN_MANA[c] and nivel >= 10 then poner("vendas", L["Vendas"], 10) end
	if c == "ROGUE" and nivel >= 20 then poner("venenos", L["Venenos para tus armas"], 1) end
	local pel = Co.Peligros(key)
	if pel.veneno then poner("antidoto", L["Antídotos (aquí envenenan)"], 2) end
	if pel.enfermedad then poner("enfermedad", L["Remedios contra enfermedades"], 1) end
	return out
end

-- 1.9.6 (9): «Llévame» a comprar lo que falta. De cada cosa, la de tu nivel: { nivel desde el que se usa, objeto } de los
-- datos del juego (VMaNGOS, item_template: RequiredLevel); las vendas no piden nivel: la de la tela de tu nivel. Los comerciantes,
-- de los datos de Alfa (AlfaDatos.VendedorCercano), y solo al hacer clic: pintar nunca carga nada. Solo cuenta quien está ahí
-- cualquier día: ni dentro de una instancia ni solo en una feria. Si la de tu nivel no la vende nadie así (de salud, la de
-- nivel 45; de maná, desde la de 41), la anterior que sí. Si nadie vende nada de lo que falta, «Cómo conseguirlo»
-- (AlfaRuta.Conseguir) con la primera.
--   Co.Objeto(clave) -> itemID | nil    Co.Comprar(key) -> "vendedor" | "conseguir" | false, r, itemID
Co.DE_NIVEL = {
	salud = { { 1, 118 }, { 3, 858 }, { 12, 929 }, { 21, 1710 }, { 35, 3928 }, { 45, 13446 } },
	mana = { { 5, 2455 }, { 14, 3385 }, { 22, 3827 }, { 31, 6149 }, { 41, 13443 }, { 49, 13444 } },
	vendas = { { 1, 1251 }, { 15, 3530 }, { 25, 6450 }, { 35, 8544 }, { 50, 14529 } },
	venenos = { { 20, 6947 }, { 28, 6949 }, { 36, 6950 }, { 44, 8926 }, { 52, 8927 }, { 60, 8928 } },
	antidoto = { { 1, 6452 }, { 20, 6453 } },
	enfermedad = { { 1, 9030 } },
}
Co.SE_VENDE = { salud = true, mana = true } -- (lo demás se fabrica; venenos solo los venden dentro del Valle de Alterac)
function Co.Objeto(clave)
	local nivel, id = D.Nivel() or 1, nil
	for _, x in ipairs(Co.DE_NIVEL[clave] or {}) do if x[1] <= nivel then id = x[2] end end
	return id
end

local function vendedor(id)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or not (AD.VendedorCercano and D.Datos()) then return nil end
	local v = D.Llamar(AD.VendedorCercano, id, { punto = function(p, npc)
		return (p.c == 0 or p.c == 1) and not (AD.EsDeFiesta and AD.EsDeFiesta(npc))
	end })
	if type(v) ~= "table" then return nil end
	if not v.map and AD.EnMapa and v.c and v.wx and v.wy then v.map, v.x, v.y = D.Llamar(AD.EnMapa, v.c, v.wx, v.wy, nil, v.zona) end
	if not (v.map and v.x and v.y) then return nil end
	return { map = v.map, x = v.x, y = v.y, name = AD.Nombre and v.ref and D.Llamar(AD.Nombre, "pnj", v.ref) or nil }
end

-- La de tu nivel o, si a esa nadie la vende, la anterior que sí -> comerciante, itemID | nil
local function dondeComprar(clave)
	local nivel, de = D.Nivel() or 1, Co.DE_NIVEL[clave]
	for i = Co.SE_VENDE[clave] and #de or 0, 1, -1 do
		local v = de[i][1] <= nivel and vendedor(de[i][2])
		if v then return v, de[i][2] end
	end
	return nil
end

function Co.Comprar(key)
	if enCombate() then
		N.FueraDeCombate("mazmorras.comprar", function() Co.Comprar(key) end)
		return false
	end
	local primera
	for _, r in ipairs(Co.Recomendados(key)) do
		local id = not r.ok and Co.Objeto(r.clave)
		if id then
			primera = primera or { r, id }
			local v, vende = dondeComprar(r.clave)
			if v then
				id = vende
				local que = (N.Cliente and D.Llamar(N.Cliente.NombreObjeto, id)) or r.texto
				if M.P.Llevame(v, v.name and (que .. " \194\183 " .. v.name) or que) then return "vendedor", r, id end
			end
		end
	end
	local R = rawget(_G, "AlfaRuta")
	if primera and type(R) == "table" and type(R.Conseguir) == "function" then
		N.Intentar("mazmorras.comprar", R.Conseguir, primera[2], primera[1].quiere - primera[1].tienes)
		return "conseguir", primera[1], primera[2]
	end
	return false
end

-- Lo que falta de lo recomendado -> { texto, ... }
function Co.FaltanRecomendados(key)
	local out = {}
	for _, r in ipairs(Co.Recomendados(key)) do
		if not r.ok then out[#out + 1] = r.texto end
	end
	return out
end
