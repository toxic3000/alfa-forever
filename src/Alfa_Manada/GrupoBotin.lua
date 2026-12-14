-- Alfa - La Jauría: el botín que le falta a tu grupo (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- En la ventana de botín o en una tirada, bajo un objeto de misión que a
-- alguien de tu grupo le falta y a ti no (Grupo.lua, AlfaGrupo.Necesitan),
-- una línea corta: «Costillas de jabalí · Para Ana: a ella le faltan 2».
-- Solo letras en pantalla: nada se pasa, se tira ni se dice por ti. Oye los
-- eventos del botín solo mientras el grupo está vivo (PARTY_LIVE) y
-- party.lootNeeds está prendido. El marco: AlfaLootNeeds (el de siempre).
-- Mientras el motor traiga su Party, sus líneas mandan y estas callan.
-- 1.7.7 (36): en una tirada, si el objeto es mejora para ti, «Ropa de X · Para ti: +12 % · Cabeza» (N.Equipo.ParaTi),
-- siempre (sin depender del grupo de Alfa ni de party.lootNeeds; lo calla gear.tooltip). Alfa nunca tira por ti.
--   Gb.LineasDe(enlace) -> { texto } ; Gb.Lineas() -> { texto } ; Gb.Marco() ; Gb.ParaTi(id) -> texto | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit

local type, ipairs, pairs, tonumber, sort, floor, concat = type, ipairs, pairs, tonumber, table.sort, math.floor, table.concat

local Gb = {}
M.GrupoBotin = Gb

local MARGEN = 8
local PUNTO = "  \194\183  "

local F
local abierto = {}  -- las líneas de la ventana de botín
local tiradas = {}  -- id de tirada -> sus líneas
local paraTi = {}   -- id de tirada -> «… · Para ti: …» (1.7.7, 36)

local function G() return M.GrupoAlfa end
local function propio() return not (G() and G().Motor and G().Motor()) end

local function deEnlace(enlace)
	if type(enlace) ~= "string" or (N.Secreto and N.Secreto(enlace)) then return nil end
	return tonumber(enlace:match("item:(%d+)")), enlace:match("%[(.-)%]")
end

function Gb.LineasDe(enlace)
	local id, nombre = deEnlace(enlace)
	local g = G()
	if not (id and g) then return {} end
	local out = {}
	for _, e in ipairs(g.Necesitan(id)) do
		local t = g.TextoNecesita(e)
		out[#out + 1] = nombre and (nombre .. PUNTO .. t) or t
	end
	return out
end

function Gb.Lineas()
	local out = {}
	for _, l in ipairs(abierto) do out[#out + 1] = l end
	local ids, vistos = {}, {}
	for id in pairs(tiradas) do ids[#ids + 1] = id vistos[id] = true end
	for id in pairs(paraTi) do if not vistos[id] then ids[#ids + 1] = id end end
	sort(ids)
	for _, id in ipairs(ids) do
		if paraTi[id] then out[#out + 1] = paraTi[id] end
		for _, l in ipairs(tiradas[id] or {}) do out[#out + 1] = l end
	end
	return out
end
function Gb.ParaTi(id) return paraTi[id] end

local function anclar()
	local botin = LootFrame and LootFrame.IsShown and LootFrame:IsShown() and LootFrame
	local tirada = GroupLootContainer and GroupLootContainer.IsShown and GroupLootContainer:IsShown() and GroupLootContainer
	local en = (#abierto > 0 and botin) or ((next(tiradas) or next(paraTi)) and tirada) or botin or tirada
	F:ClearAllPoints()
	if en then F:SetPoint("TOPLEFT", en, "BOTTOMLEFT", 0, -4) else F:SetPoint("TOP", UIParent, "TOP", 0, -160) end
end

local function pintar()
	local l = Gb.Lineas()
	if #l == 0 then
		if F then F:Hide() end
		return
	end
	if not F then
		F = CreateFrame("Frame", "AlfaLootNeeds", N.Capa or UIParent)
		F:SetFrameStrata("HIGH")
		F:SetClampedToScreen(true)
		F:EnableMouse(false)
		if K.SinRaton then K.SinRaton(F, "botín del grupo") end
		F.caja = K.Caja(F, { corte = K.CORTE.panel })
		F.Texto = K.Texto(F, "pequeno", "texto")
		F.Texto:SetPoint("TOPLEFT", F, "TOPLEFT", MARGEN, -MARGEN)
		F.Texto:SetWordWrap(true)
	end
	F.Texto:SetText(concat(l, "\n"))
	F:SetSize(floor((K.AlDia(F.Texto):GetStringWidth() or 100) + MARGEN * 2 + 0.5), floor((K.AlDia(F.Texto):GetStringHeight() or 12) + MARGEN * 2 + 0.5))
	anclar()
	F:Show()
end

function Gb.Marco() return F end

local function alBotin()
	abierto = {}
	local n = GetNumLootItems and GetNumLootItems() or 0
	for s = 1, n do
		for _, l in ipairs(Gb.LineasDe(GetLootSlotLink and GetLootSlotLink(s))) do abierto[#abierto + 1] = l end
	end
	pintar()
end
local function alCerrar() abierto = {} pintar() end
local function alTirar(_, id, tiempo)
	if not id then return end
	local l = Gb.LineasDe(GetLootRollItemLink and GetLootRollItemLink(id))
	tiradas[id] = #l > 0 and l or nil
	pintar()
	if tiradas[id] then
		N.Despues((tonumber(tiempo) or 60000) / 1000 + 1, function()
			if tiradas[id] then tiradas[id] = nil pintar() end
		end)
	end
end
local function alQuitarTirada(_, id)
	if id and tiradas[id] then tiradas[id] = nil pintar() end
end

-- 1.7.7 (36): «Para ti» en la tirada (siempre oído: solo lee tu equipo y pinta una línea; nada protegido).
local function alTirarParaTi(_, id, tiempo)
	if not id or (N.Secreto and N.Secreto(id)) then return end -- (nunca un secreto como llave)
	local enlace = GetLootRollItemLink and GetLootRollItemLink(id)
	if type(enlace) ~= "string" or (N.Secreto and N.Secreto(enlace)) then return end
	local Q = N.Equipo
	local t
	if Q and type(Q.ParaTi) == "function" then
		local ok, r = N.Intentar("manada.paraTi", Q.ParaTi, enlace)
		t = ok and r or nil
	end
	if type(t) ~= "string" or t == "" then return end
	local itemId, nombre = deEnlace(enlace)
	paraTi[id] = nombre and (nombre .. PUNTO .. t) or t
	if type(Q.Anotar) == "function" then pcall(Q.Anotar, "tirada", itemId) end
	pintar()
	N.Despues((tonumber(tiempo) or 60000) / 1000 + 1, function()
		if paraTi[id] then paraTi[id] = nil pintar() end
	end)
end
N.Evento("START_LOOT_ROLL", alTirarParaTi)
N.Evento("CANCEL_LOOT_ROLL", function(_, id) if id and not (N.Secreto and N.Secreto(id)) and paraTi[id] then paraTi[id] = nil pintar() end end)

local oidos = {}
local function oir(ev, si, fn)
	if (oidos[ev] ~= nil) == si then return end
	if si then N.Evento(ev, fn) oidos[ev] = fn else N.QuitarEvento(ev, fn) oidos[ev] = nil end
end

function Gb.Aplicar()
	local g = G()
	local on = propio() and g and g.Activo() and N.Ajuste("party.show") and N.Ajuste("party.lootNeeds") and true or false
	oir("LOOT_OPENED", on, alBotin)
	oir("LOOT_CLOSED", on, alCerrar)
	oir("START_LOOT_ROLL", on, alTirar)
	oir("CANCEL_LOOT_ROLL", on, alQuitarTirada)
	if not on then
		abierto, tiradas = {}, {}
		pintar()
	end
end

N.Escuchar("PARTY_LIVE", Gb.Aplicar)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "party" or ruta == "party.lootNeeds" or ruta == "party.show" then Gb.Aplicar() end
end)
