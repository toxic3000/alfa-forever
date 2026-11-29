-- Alfa - Comodidades: marcar un objeto como basura o para guardar (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- qol.itemMarks (prendido de fábrica), solo cuando Alfa la hace (Ca.Manda).
-- Ctrl+Alt+clic en un objeto de tus bolsas, del botín o de un enlace del chat:
-- la primera vez queda como basura, la segunda para guardar y la tercera sin
-- marca. Las marcas son por personaje y por objeto, en el lugar de siempre
-- (AlfaCharDB.qol.marks: las que ya tenías siguen valiendo) y el globo del
-- objeto dice la que tiene.
--   basura: se vende con lo gris al hablar con un comerciante (Mercader.lua).
--   guardar: Alfa nunca lo vende ni lo tira, gris o no.
-- Lo que la guía pide para más adelante se guarda diga lo que diga la marca
-- (Ca.Proteger).
--
-- Cliente: HandleModifiedItemClick (por N.ClicObjeto, Base/Ganchos.lua),
-- IsControlKeyDown, IsAltKeyDown, IsShiftKeyDown.

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit
local Ca = M.Calidad

local type, format, rawget = type, string.format, rawget

local Mc = {}
M.Marcas = Mc

local SIGUIENTE = { [false] = "junk", junk = "keep", keep = false }

local function tecla(nombre)
	local f = rawget(_G, nombre)
	return type(f) == "function" and f() and true or false
end

-- Solo Ctrl+Alt (con Mayús es otra cosa del juego).
function Mc.SoloCtrlAlt()
	return tecla("IsControlKeyDown") and tecla("IsAltKeyDown") and not tecla("IsShiftKeyDown")
end

local function nombre(enlace, id)
	if type(enlace) == "string" and enlace:find("|H", 1, true) then return enlace end
	return format(L["El objeto %d"], id)
end

-- La siguiente marca, dicha en el chat. -> la marca nueva ("junk", "keep" o false)
function Mc.Siguiente(enlace, id)
	if type(id) ~= "number" then return nil end
	local marca = SIGUIENTE[Ca.Marca(id) or false] or nil
	Ca.PonerMarca(id, marca)
	local n = nombre(enlace, id)
	if marca == "junk" then
		N.Imprimir(format(L["%s ahora es basura: lo vendo con lo gris al hablar con un comerciante."], n))
	elseif marca == "keep" then
		N.Imprimir(format(L["%s ahora se guarda: Alfa nunca lo vende ni lo tira."], n))
	else
		N.Imprimir(format(L["%s ya no tiene marca."], n))
	end
	return marca or false
end

function Mc.AlClic(enlace, id)
	if not (Ca.Activa("itemMarks") and Mc.SoloCtrlAlt()) then return end
	Mc.Siguiente(enlace, id)
end

function Mc.Linea(globo, _, id)
	if not Ca.Activa("itemMarks") then return end
	local marca = Ca.Marca(id)
	if not marca then return end
	local lr, lg, lb = K.Color("textoTenue")
	local r, g, b
	if marca == "junk" then r, g, b = K.Color("peligro") else r, g, b = K.Color("exito") end
	N.AgregarLinea(globo, "Alfa", marca == "junk" and L["Marcado como basura"] or L["Marcado para guardar"], lr, lg, lb, r, g, b)
end

N.ClicObjeto("comodidades.marcas", function(enlace, id) Mc.AlClic(enlace, id) end)
N.LineasObjeto("comodidades.marcas", function(globo, enlace, id) Mc.Linea(globo, enlace, id) end)
