-- Alfa - Mazmorras: ¿mazmorra o misiones? (1.9.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Un solo renglón en Mis misiones con la mazmorra que de verdad te conviene ahora, y por qué: lo que te mejora ahí (y
-- cuánto es seguro, por misión), sus misiones que llevas o puedes recoger, las que están por quedarse grises, lo que te
-- rinde comparado con tus misiones y qué tan lejos queda. No abre cuentas: la mazmorra es la recomendada (Vista.lua, la
-- misma de «Para ti»), las mejoras son de ParaMi.lua, las misiones de Plan.lua, lo que rinde de Rendir.lua (tus vueltas)
-- y N.SuHora (tus misiones). Sin vueltas medidas ahí no se da ni experiencia ni minutos de la vuelta: se dice cuál de las dos
-- falta medir. En el nivel más alto ya no se gana experiencia: ni se compara ni se pide medir.
-- Sin nada que lo justifique, dentro de una mazmorra, en combate o antes de tu nivel, no sale.
--   Cv.Estado() -> e | nil     e = { key, nombre, mejoras | nil (sin contar aún), seguras, llevas, recoger, gris, grisNivel,
--                                    aqui, misiones (experiencia por hora, solo si las dos están medidas), viaje (s) | nil, lejos,
--                                    falta = "mazmorra" | "misiones" | nil (cuál falta medir para compararlas) }
--   Cv.Renglon() -> { key, titulo, texto, ayuda } | nil       (AlfaMazmorras.Conviene, para Rutas/Pagina.lua)

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D, P, V = M.D, M.P, M.V

local type, tonumber, ipairs, format, concat = type, tonumber, ipairs, string.format, table.concat

local Cv = {}
M.Conviene = Cv

function Cv.Estado()
	if InCombatLockdown and InCombatLockdown() then return nil end
	local d, modo = V.Recomendada()
	if not d or modo ~= "nivel" or d.kind ~= "dungeon" then return nil end
	local key = d.key
	local plan = P.Estado(key)
	local mejoras, seguras, dan = M.ParaMi.CuentaGuardada(key)
	-- (una misión que ya solo falta entregar afuera no pide ir: ni ella ni su recompensa son motivo)
	for _, q in ipairs(dan or {}) do
		if plan.afuera[q] then mejoras, seguras = mejoras - 1, seguras - 1 end
	end
	local e = { key = key, nombre = d.name or D.Nombre(key), mejoras = mejoras, seguras = seguras or 0,
		llevas = plan.llevas - plan.listas, recoger = #plan.recoger }
	e.gris, e.grisNivel = P.PorGris(key)
	-- Lo que rinde: las dos medidas con lo tuyo, o ninguna.
	local tope = N.NivelTope(D.Nivel())
	local mia = not tope and M.Rendir and M.Rendir.De(key) or nil
	local mis = N.SuHora and N.SuHora.Ritmo and N.SuHora.Ritmo("misiones")
	local medida = mia ~= nil and (tonumber(mia.xpHora) or 0) > 0
	if medida and mis and mis.medido and (tonumber(mis.xpHora) or 0) > 0 then e.aqui, e.misiones = mia.xpHora, mis.xpHora end
	if not tope and not e.aqui then e.falta = medida and "misiones" or "mazmorra" end
	local s = V.Lejania(d, D.Aqui())
	if s and s >= D.OTRO_CONTINENTE then e.lejos = true else e.viaje = s end
	local rinde = e.aqui and e.aqui > e.misiones
	if (e.mejoras or 0) + e.llevas == 0 and not rinde and (e.recoger == 0 or e.aqui) then return nil end
	return e
end

function Cv.Renglon()
	local e = Cv.Estado()
	if not e then return nil end
	local t = {}
	local function poner(s) t[#t + 1] = s end
	if (e.mejoras or 0) > 0 then
		local s = N.Plural(e.mejoras, L["%d mejora para ti"], L["%d mejoras para ti"])
		if e.seguras > 0 then s = s .. " (" .. N.Plural(e.seguras, L["%d segura por misión"], L["%d seguras por misión"]) .. ")" end
		poner(s)
	end
	if e.llevas > 0 then poner(N.Plural(e.llevas, L["llevas %d misión de ahí"], L["llevas %d misiones de ahí"])) end
	if e.recoger > 0 then poner(N.Plural(e.recoger, L["%d misión para recoger"], L["%d misiones para recoger"])) end
	if e.gris then poner(format(e.gris == 1 and L["%d se queda gris al nivel %d"] or L["%d se quedan grises al nivel %d"], e.gris, e.grisNivel)) end
	if e.aqui then poner(format(L["ahí haces %s XP por hora y en misiones %s"], N.Numero(e.aqui), N.Numero(e.misiones))) end
	if e.lejos then poner(L["en otro continente"])
	elseif e.viaje and e.viaje >= 60 then poner(format(L["a unos %s de camino"], N.Duracion(e.viaje, true))) end
	local texto = concat(t, " \194\183 ")
	local ayuda = texto
	if e.falta == "mazmorra" then ayuda = ayuda .. "\n" .. L["Falta medir cuánto te rinde: termina una vuelta ahí y lo comparo con tus misiones."]
	elseif e.falta then ayuda = ayuda .. "\n" .. L["Falta medir tus misiones para compararlas con esta mazmorra: haz algunas y lo calculo solo."] end
	return { key = e.key, titulo = format(L["Te conviene: %s"], e.nombre), texto = texto, ayuda = ayuda .. "\n" .. L["Clic: abre esa mazmorra."] }
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Conviene = function() return Cv.Renglon() end
