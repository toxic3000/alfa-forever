-- Alfa - Inicio: qué sigue al llegar al 60 (2.0.0). toxic3000 / La Jauría. GPL-3.0.
--
-- La ventana «Camino al 60» al llegar solo felicitaba. Ahora, bajo la felicitación, lo que de verdad sigue, cada cosa con su
-- botón: los accesos y llaves que te faltan (los que menos piden, primero), tu pieza más floja y de dónde sale la siguiente, y
-- el oro de tu montura épica. Aquí no se calcula nada: los accesos los sabe Alfa_Mazmorras (AlfaMazmorras.Accesos), la pieza
-- Alfa_Builds (Floja.lua) y la montura, Montura.lua.
-- Solo lo que el juego confirma en ese momento: una llave o una misión que este cliente no conoce no sale, y si sus datos
-- vienen en camino, sale cuando llegan. Sin nada que decir, la ventana lo dice y la tarjeta de «Cómo voy» deja de ofrecerlo.
--
--   T6.Renglones(alCambiar) -> { tarjeta, ... }     alCambiar(): algo que faltaba llegó, píntalo otra vez
--   T6.nada = true                                  la ventana ya miró y no te falta nada (Inicio.lua; vive en la sesión)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, rawget, format = type, ipairs, rawget, string.format

local T6 = {}
M.Tras60 = T6
T6.ACCESOS = 3 -- los que salen a la vez, como mucho

local function de(tabla, clave, ...)
	local t = rawget(_G, tabla)
	local f = type(t) == "table" and t[clave]
	if type(f) ~= "function" then return nil end
	local ok, a = N.Intentar("inicio.tras60." .. clave, f, ...)
	return ok and a or nil
end

local function guiar(a)
	N.FueraDeCombate("inicio.tras60", function()
		if a.guiar() then
			if N.EmpezarRuta then N.EmpezarRuta() end
		else
			de("AlfaMazmorras", "Abrir", a.key)
		end
	end)
end

function T6.Renglones(alCambiar)
	local out = {}
	for i, a in ipairs(de("AlfaMazmorras", "Accesos", alCambiar) or {}) do
		if i > T6.ACCESOS then break end
		out[#out + 1] = { variante = "normal", icono = a.llave and "ic-exito" or "ic-ruta", titulo = a.mazmorra,
			texto = format(a.llave and L["Te falta su llave: %s."] or L["Te falta su acceso: %s."], a.nombre)
				.. (a.faltan and (" " .. N.Plural(a.faltan, L["Es %d misión."], L["Son %d misiones."])) or ""),
			accion = a.guiar and { texto = L["Guíame"], icono = "ic-seguir", alClic = function() guiar(a) end }
				or { texto = L["Ver la mazmorra"], icono = "ic-mazmorra", alClic = function() de("AlfaMazmorras", "Abrir", a.key) end } }
	end
	local p = de("AlfaBuilds", "PiezaFloja", alCambiar)
	if type(p) == "table" and p.texto then
		out[#out + 1] = { variante = "normal", icono = p.icono, titulo = L["Tu equipo"], texto = p.texto, lineas = p.lineas,
			accion = p.boton and { texto = p.boton, icono = "ic-seguir", alClic = p.alClic } or nil }
	end
	local Mo = M.Montura
	local m = Mo and Mo.Tarjeta and Mo.Tarjeta()
	if m then
		m.variante, m.clave = "normal", nil
		out[#out + 1] = m
	end
	return out
end
