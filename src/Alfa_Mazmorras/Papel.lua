-- Alfa - Mazmorras: voy de tanque o voy de daño (1.9.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Un guerrero de armas puede tanquear una mazmorra de su nivel, y el grupo se arma antes. Aquí se elige, por personaje, en
-- «Antes de entrar» de la página de cada mazmorra (Cotejo.lua): cambia lo que Alfa te escribe para pedir grupo
-- (N.PedirGrupo) y dice si te falta el escudo, un arma de una mano o la actitud defensiva. Nunca dice que «puedes»
-- tanquear: solo lo que te falta. Sin elegir, el de tus talentos. Solo para las clases que tienen de dónde escoger.
-- El papel de todo Alfa sigue siendo uno: Ev.Papel (EnVivo.lua) lo pregunta aquí.
--
--   Pp.Opciones() -> { "tanque", "dano"[, "cura"] } | nil    las de tu clase (nil: solo tiene una)
--   Pp.Elegido() -> papel | nil       lo que elegiste con este personaje
--   Pp.DeTalentos() -> papel | nil    el de tus talentos (nil: sin talentos puestos, o la clase no escoge)
--   Pp.Elegir(papel)  Pp.Siguiente() -> el que sigue en la vuelta
--   Pp.ParaGrupo() -> papel | nil     lo que se dice al pedir grupo: el mismo del renglón (Ev.PapelSabido); nil si nada lo dice
--   Pp.Falta() -> { texto, ... }      lo que te falta para ir de tanque (vacío si no vas de tanque)
--   Pp.Fila() -> el renglón de «Antes de entrar» | nil
--   AlfaMazmorras.PapelGrupo() -> papel | nil      (lo lee N.PedirGrupo)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, format, concat, tonumber = type, ipairs, string.format, table.concat, tonumber

local Pp = {}
M.Papel = Pp

local ID = D.ID
local OPCIONES = {
	WARRIOR = { "tanque", "dano" },
	PALADIN = { "tanque", "dano", "cura" },
	DRUID = { "tanque", "dano", "cura" },
}
-- La rama de cada papel (N.Equipo.Rama). La feral del druida es de oso y de gato: no dice cuál.
local RAMA = {
	WARRIOR = { arms = "dano", fury = "dano", protection = "tanque" },
	PALADIN = { holy = "cura", protection = "tanque", retribution = "dano" },
	DRUID = { balance = "dano", restoration = "cura" },
}
local ACTITUD_DEFENSIVA = 71 -- (el hechizo del juego)

local function clase()
	if not UnitClass then return nil end
	local _, c = D.Llamar(UnitClass, "player")
	return D.Legible(c)
end

function Pp.Opciones() return OPCIONES[clase() or ""] end

local function vale(p)
	for _, o in ipairs(Pp.Opciones() or {}) do if o == p then return true end end
	return false
end

function Pp.Elegido()
	local p = N.DatosPersonaje(ID).papel
	return vale(p) and p or nil
end

function Pp.DeTalentos()
	local E = N.Equipo
	local r = RAMA[clase() or ""]
	if not (r and E and E.Rama) then return nil end
	local rama, _, fuente = D.Llamar(E.Rama)
	if fuente == "fabrica" then return nil end -- (sin talentos puestos no se sabe)
	return r[rama]
end

function Pp.ParaGrupo()
	if not Pp.Opciones() then return nil end
	return M.EnVivo.PapelSabido()
end

function Pp.Elegir(p)
	if not vale(p) then return false end
	N.DatosPersonaje(ID).papel = p
	if N.Uso and N.Uso.Anotar then N.Uso.Anotar("mazmorras", "papel." .. p) end
	local V = M.V
	if V and V.Visible and V.Visible() then V.RefrescarPronto(0.05) end
	return true
end

function Pp.Siguiente()
	local op = Pp.Opciones()
	if not op then return nil end
	local ahora = M.EnVivo.Papel()
	for i, p in ipairs(op) do if p == ahora then return op[i % #op + 1] end end
	return op[1]
end

-- Quien cambia «Tu papel» en Ajustes manda: lo de este personaje se suelta.
N.Escuchar("SETTING_CHANGED", function(path)
	if path == ID .. ".enVivoRol" then N.DatosPersonaje(ID).papel = nil end
end)

---------------------------------------------------------------------------
-- Lo que te falta para ir de tanque
---------------------------------------------------------------------------
local function queEs(id)
	local CI = rawget(_G, "C_Item")
	local fn = type(CI) == "table" and CI.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
	if not id or type(fn) ~= "function" then return nil end
	local _, _, _, loc, _, cl, sub = D.Llamar(fn, id)
	return D.Legible(loc), D.Legible(cl), D.Legible(sub)
end
local UNA_MANO = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true }
local function sirve(loc, cl, sub, buscas)
	if buscas == "escudo" then return loc == "INVTYPE_SHIELD" end
	if not UNA_MANO[loc or ""] then return false end
	local E = N.Equipo
	return not (E and E.PuedeLlevar) or D.Llamar(E.PuedeLlevar, clase(), cl, sub) ~= false
end
-- -> "puesto" | "bolsas" | "no" | nil (el juego no lo dejó leer)
local function tengo(ranura, buscas)
	if not GetInventoryItemID then return nil end
	local id = D.Llamar(GetInventoryItemID, "player", ranura)
	if N.Secreto(id) then return nil end
	local loc, cl, sub = queEs(tonumber(id))
	if id and not loc then return nil end
	if loc and sirve(loc, cl, sub, buscas) then return "puesto" end
	for b = 0, NUM_BAG_SLOTS or 4 do
		for r = 1, N.BolsaCasillas(b) do
			local info = N.BolsaInfo(b, r)
			local de = type(info) == "table" and N.LeerNumero(info.itemID) or nil
			if de then
				local l, c, s = queEs(de)
				if l and sirve(l, c, s, buscas) then return "bolsas" end
			end
		end
	end
	return "no"
end

function Pp.Falta()
	local out = {}
	local c = clase()
	if M.EnVivo.Papel() ~= "tanque" or (c ~= "WARRIOR" and c ~= "PALADIN") then return out end -- (el oso no usa escudo)
	local escudo, arma = tengo(17, "escudo"), tengo(16, "arma")
	if escudo == "no" then out[#out + 1] = L["un escudo"] elseif escudo == "bolsas" then out[#out + 1] = L["ponerte el escudo que llevas"] end
	if arma == "no" then out[#out + 1] = L["un arma de una mano"] elseif arma == "bolsas" then out[#out + 1] = L["ponerte el arma de una mano que llevas"] end
	local Cl = N.Cliente
	if c == "WARRIOR" and Cl and D.Llamar(Cl.ConoceHechizo, ACTITUD_DEFENSIVA) == false and D.Llamar(Cl.HechizoDelJugador, ACTITUD_DEFENSIVA) == false then out[#out + 1] = L["aprender la actitud defensiva"] end
	return out
end

---------------------------------------------------------------------------
-- El renglón de «Antes de entrar»
---------------------------------------------------------------------------
local VOY = { tanque = L["Voy de tanque"], dano = L["Voy de daño"], cura = L["Voy a curar"] }

function Pp.Fila()
	if not Pp.Opciones() then return nil end
	local papel = M.EnVivo.Papel()
	local falta = Pp.Falta()
	local otro = Pp.Siguiente()
	local texto = VOY[papel] or VOY.dano
	if #falta > 0 then
		texto = format(L["%s. Te falta: %s"], texto, concat(falta, ", "))
	elseif papel == "tanque" and clase() == "WARRIOR" then
		texto = L["Voy de tanque: entra en actitud defensiva"]
	end
	return { clave = "papel", hecho = #falta == 0, texto = texto, siempre = true,
		ayuda = L["Cambia lo que Alfa escribe para pedir grupo y los consejos de cada jefe. Es de este personaje."],
		accion = { texto = VOY[otro], alClic = function() Pp.Elegir(otro) end } }
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.PapelGrupo = function()
	local ok, p = N.Intentar("mazmorras.papelGrupo", Pp.ParaGrupo)
	return ok and p or nil
end
