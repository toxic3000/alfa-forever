-- Alfa - Inicio: camino a tu montura (1.4.3, 74). toxic3000 / La Jauría. GPL-3.0.
--
--   En Hoy («Para ti ahora»), desde el nivel 30 y hasta que tienes montura:
--   cuántos niveles y cuánto oro te faltan, con su barra, y cuánto cuesta
--   (unos 100 de oro entre la equitación y la montura a nivel 40; la épica,
--   unos 1000 a nivel 60, desde el 50). Los paladines y los brujos tienen la
--   suya de clase: su entrenador se la enseña (sin barra de oro).
--   Si ya tienes montura se sabe por tu habilidad de equitación (línea 762:
--   75 la normal, 150 la épica), leída sin valores secretos. Los precios son
--   aproximados (cambian con tu reputación) y así se dice.
--   Ajuste inicio.montura (de fábrica, sí). Lya lo comenta en tu ficha.
--
--   Mo.Estado() -> { tiene, epica, meta = { nivel, oro (cobre), epica, clase }, nivel, oro,
--                    faltanNiveles, faltaOro, listo } | nil (nada que mostrar)
--   Mo.Tarjeta() -> la tarjeta de Hoy | nil      AlfaInicio.Montura() -> Mo.Estado()
--   Mo.Renglon() -> el renglón de la portada (1.7.9: del 36 al 39, sin montura) | nil

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, tonumber, pcall, rawget, format, floor, max, min = type, tonumber, pcall, rawget, string.format, math.floor, math.max, math.min

local Mo = {}
M.Montura = Mo

N.Fabrica("inicio", { montura = true })

local ORO = 10000
Mo.NORMAL = { nivel = 40, oro = 100 * ORO, desde = 30 }
Mo.EPICA = { nivel = 60, oro = 1000 * ORO, desde = 50, epica = true }
Mo.DE_CLASE = { PALADIN = true, WARLOCK = true }
Mo.EQUITACION = 762

local function leer(v) if issecretvalue and issecretvalue(v) then return nil end return v end
local function numero(v) return tonumber(leer(v)) end

-- Tu equitación (0 si no tienes o no se sabe).
function Mo.Equitacion()
	local C = N.Cliente
	if C and type(C.RangoOficio) == "function" then
		local ok, r = pcall(C.RangoOficio, Mo.EQUITACION)
		if ok and numero(r) then return numero(r) end
	end
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, Mo.EQUITACION)
		if ok and type(info) == "table" and numero(info.rank) then return numero(info.rank) end
	end
	if S and S.GetNumSkillLines and S.GetSkillLineInfo then
		local ok, n = pcall(S.GetNumSkillLines)
		for i = 1, ok and (numero(n) or 0) or 0 do
			local bien, info = pcall(S.GetSkillLineInfo, i)
			if bien and type(info) == "table" and numero(info.skillID) == Mo.EQUITACION then return numero(info.rank) or 0 end
		end
	end
	return 0
end

function Mo.Estado()
	if N.Get("inicio", "montura") == false then return nil end
	local nivel = numero(UnitLevel and UnitLevel("player")) or 1
	local clase = nil
	if UnitClass then clase = select(2, UnitClass("player")) end
	clase = leer(clase)
	local eq = Mo.Equitacion()
	local tiene, epica = eq >= 75, eq >= 150
	local meta
	if not tiene then meta = Mo.NORMAL elseif not epica then meta = Mo.EPICA end
	local e = { tiene = tiene, epica = epica, nivel = nivel, oro = numero(GetMoney and GetMoney()) or 0, clase = clase }
	-- 1.9.4 (5): lo que de verdad te cobran, si Alfa ya lo leyó en tu maestro de equitación
	local R = rawget(_G, "AlfaRuta")
	local real = meta == Mo.NORMAL and type(R) == "table" and type(R.CostoMontura) == "function" and R.CostoMontura() or nil
	if real then meta = { nivel = meta.nivel, oro = real, desde = meta.desde } end
	if not meta or nivel < meta.desde then e.meta = nil return e end
	e.meta = { nivel = meta.nivel, oro = meta.oro, epica = meta.epica, clase = Mo.DE_CLASE[clase] == true }
	e.faltanNiveles = max(0, meta.nivel - nivel)
	e.faltaOro = e.meta.clase and 0 or max(0, meta.oro - e.oro)
	e.listo = e.faltanNiveles == 0 and e.faltaOro == 0
	return e
end

local function dinero(c) return N.Dinero and N.Dinero(c, true) or tostring(floor(c / ORO)) end
local function monedas(c) return floor((tonumber(c) or 0) / ORO) end

local function guia()
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) == "table" and type(E.Abrir) == "function" then
		return { texto = L["Cómo conseguirla"], icono = "ic-enciclopedia", alClic = function() pcall(E.Abrir, "guia", "montura") end }
	end
	return nil
end

-- 1.9.4 (5): del 39 en adelante, lo de la montura en un solo viaje (Alfa_Rutas/Dia40.lua) -> botón, texto | nil
local function viaje()
	local R = rawget(_G, "AlfaRuta")
	local D = type(R) == "table" and R.Dia40
	local o = type(D) == "table" and D.Ofrece() or nil
	if not o then return nil end
	return { texto = L["Hacerlo en un viaje"], icono = "ic-seguir", alClic = function() D.Empezar() end }, D.Texto(o)
end

-- Lo que te falta, en una línea.
function Mo.Texto(e)
	e = e or Mo.Estado()
	if not (e and e.meta) then return nil end
	if e.meta.clase then
		if e.faltanNiveles > 0 then
			-- (2.0.0, 9: con 1 nivel, «te falta»; antes decía «Te faltan 1 nivel»)
			local uno = e.faltanNiveles == 1
			return format(e.meta.epica and (uno and L["La tuya es de clase: a nivel %d empieza su cadena de misiones. Te falta %s."] or L["La tuya es de clase: a nivel %d empieza su cadena de misiones. Te faltan %s."])
				or (uno and L["La tuya es de clase: tu entrenador te la enseña a nivel %d. Te falta %s."] or L["La tuya es de clase: tu entrenador te la enseña a nivel %d. Te faltan %s."]),
				e.meta.nivel, N.Plural(e.faltanNiveles, L["%d nivel"], L["%d niveles"]))
		end
		return e.meta.epica and L["¡Ya puedes! Tu entrenador te dice cómo empezar la cadena de tu montura épica."] or L["¡Ya puedes! Ve con tu entrenador a aprender tu montura."]
	end
	if e.listo then return L["¡Ya puedes! Ve con tu maestro de equitación de tu ciudad."] end
	if e.faltanNiveles > 0 and e.faltaOro > 0 then
		return format(e.faltanNiveles == 1 and L["Te falta %s y %s de oro."] or L["Te faltan %s y %s de oro."], N.Plural(e.faltanNiveles, L["%d nivel"], L["%d niveles"]), dinero(e.faltaOro))
	end
	if e.faltanNiveles > 0 then return format(e.faltanNiveles == 1 and L["El oro ya lo tienes: te falta %s."] or L["El oro ya lo tienes: te faltan %s."], N.Plural(e.faltanNiveles, L["%d nivel"], L["%d niveles"])) end
	return format(L["Ya tienes el nivel: te faltan %s de oro."], dinero(e.faltaOro))
end

function Mo.Tarjeta()
	local e = Mo.Estado()
	if not (e and e.meta) then return nil end
	local t = { clave = "montura", icono = "ic-huella", tono = e.listo and "exito" or "acento",
		titulo = e.meta.epica and L["Tu montura épica"] or L["Tu montura"], texto = Mo.Texto(e), accion = guia() }
	if e.meta.clase then
		t.progreso = { actual = min(e.nivel, e.meta.nivel), total = e.meta.nivel, texto = format(L["Nivel %d de %d"], min(e.nivel, e.meta.nivel), e.meta.nivel) }
		t.ayuda = L["Los paladines y los brujos tienen montura de clase: no se compra."]
	else
		t.progreso = { actual = min(monedas(e.oro), monedas(e.meta.oro)), total = monedas(e.meta.oro),
			texto = format(L["%s de %s de oro"], N.Numero and N.Numero(min(monedas(e.oro), monedas(e.meta.oro))) or monedas(e.oro), N.Numero and N.Numero(monedas(e.meta.oro)) or monedas(e.meta.oro)) }
		-- 1.9.4 (4): lo que ya tienes guardado y no te hace falta
		local B = rawget(_G, "AlfaBolsas")
		local b = e.faltaOro > 0 and type(B) == "table" and type(B.OroDelBanco) == "function" and B.OroDelBanco() or nil
		if b then t.texto = t.texto .. " " .. B.LineaOroDelBanco(b) end
		if not e.meta.epica then
			local boton, dice = viaje()
			if boton then t.accion, t.texto = boton, t.texto .. " " .. dice end
		end
		t.ayuda = format(L["Cuesta unos %s entre la equitación y la montura, desde el nivel %d. Con buena reputación con tu ciudad sale un poco más barata."], dinero(e.meta.oro), e.meta.nivel)
	end
	return t
end

-- 1.7.9 (62): la tarjeta vive en «Cómo voy», que casi nadie abre. Del nivel 36 al 39, sin montura, la portada
-- (Portada.lua, Po.Urgentes) usa un renglón libre de abajo: lo que te falta y «Ver» (la guía «Mi primera montura»).
-- Se va sola al tenerla o al pasar del 39 (entonces «¡Ya puedes!» vive en Cómo voy). Precio aproximado: lo dice su ayuda.
-- 1.9.4: al 40 sigue ahí solo mientras haya un viaje que ofrecer; su botón («Ir») lo arma.
Mo.PORTADA = { desde = 36, hasta = 39 }
-- 1.8.2 (35): la montura en una frase corta para la portada: «faltan 2 niveles y 62 de oro» (sin punto ni «Te»).
function Mo.Corto(e)
	e = e or Mo.Estado()
	if not (e and e.meta) then return nil end
	local niveles = e.faltanNiveles > 0 and N.Plural(e.faltanNiveles, L["%d nivel"], L["%d niveles"]) or nil
	if e.listo then return L["¡ya puedes!"] end
	if e.meta.clase then return niveles and format(e.faltanNiveles == 1 and L["falta %s"] or L["faltan %s"], niveles) or L["¡ya puedes!"] end
	if niveles and e.faltaOro > 0 then return format(e.faltanNiveles == 1 and L["falta %s y %s de oro"] or L["faltan %s y %s de oro"], niveles, dinero(e.faltaOro)) end
	if niveles then return format(e.faltanNiveles == 1 and L["falta %s"] or L["faltan %s"], niveles) end
	return format(L["faltan %s de oro"], dinero(e.faltaOro))
end

-- 1.9.1 (32): cuánto oro hoy para llegar con todo al nivel de la montura. Lo que falta (con lo que hoy ya ganaste de
-- vuelta) entre los días de juego que te quedan (Camino.lua); con el nivel ya hecho o sin datos, en una semana.
--   Mo.Hoy(e) -> { meta, llevas (cobre), dias } | nil
--   Mo.MetaDeOro(falta, dias) -> { meta, llevas, dias }   (1.9.9, 5: la misma cuenta para cualquier meta de oro de Planes)
Mo.DIAS = 7
function Mo.MetaDeOro(falta, dias)
	local Ca = M.Camino
	local d = Ca and Ca.Dias and Ca.Dias(1)[1]
	local S = M.Sesion
	-- 1.9.4 (3): lo ganado y lo que te quedó de tus ventas en la subasta (lo que compras no se resta de la meta)
	local _, ganado, subasta = nil, 0, nil
	if S and S.OroDeHoy then _, ganado, _, subasta = S.OroDeHoy() elseif d and d.hoy then ganado, subasta = d.ganado or 0, d.subasta end
	ganado = max(0, tonumber(ganado) or 0) + max(0, tonumber(subasta) or 0)
	dias = max(1, dias or Mo.DIAS)
	return { meta = max(1, floor((falta + ganado) / dias + 0.5)), llevas = ganado, dias = dias }
end
function Mo.Hoy(e)
	e = e or Mo.Estado()
	if not (e and e.meta) or e.meta.clase or e.faltaOro <= 0 then return nil end
	local Ca = M.Camino
	local dias = e.faltanNiveles > 0 and Ca and Ca.DiasHasta and Ca.DiasHasta(e.meta.nivel) or nil
	-- (1.9.9: sin niveles por delante, los días que de verdad tardas en juntarlo, si ya se midió: los mismos que dice Planes)
	local R = rawget(_G, "AlfaRuta")
	if not dias and type(R) == "table" and type(R.DiasDeOro) == "function" then dias = R.DiasDeOro(e.faltaOro) end
	return Mo.MetaDeOro(e.faltaOro, dias)
end
-- «faltan 2 niveles · hoy, 3 de 9 de oro» | nil. Redondo: oro entero desde 1 de oro; menos, plata entera.
local function redondo(c)
	local paso = c >= ORO and ORO or 100
	return floor(c / paso) * paso
end
function Mo.TextoHoy(h, e)
	if not h then return nil end
	local t = redondo(h.llevas) >= max(100, redondo(h.meta)) and format(L["hoy ya juntaste %s"], dinero(redondo(h.llevas)))
		or format(L["hoy, %s de %s"], dinero(redondo(h.llevas)), dinero(max(100, redondo(h.meta))))
	if e and e.faltanNiveles > 0 then t = format(e.faltanNiveles == 1 and L["falta %s"] or L["faltan %s"], N.Plural(e.faltanNiveles, L["%d nivel"], L["%d niveles"])) .. " \194\183 " .. t end
	return t
end

function Mo.Renglon()
	local e = Mo.Estado()
	if not (e and e.meta) or e.tiene or e.meta.epica then return nil end
	if e.nivel < Mo.PORTADA.desde or e.nivel > Mo.PORTADA.hasta + 1 then return nil end
	local t = Mo.Tarjeta()
	if not t then return nil end
	local g = guia()
	local v = viaje()
	if e.nivel > Mo.PORTADA.hasta and not v then return nil end
	-- (1.9.1: la meta de hoy en lugar de lo que falta en total, que pasa a la ayuda: el renglón no crece)
	local h = Mo.Hoy(e)
	local texto, ayuda = Mo.TextoHoy(h, e), t.ayuda
	if h then
		ayuda = t.texto .. " " .. N.Plural(h.dias, L["A tu paso te queda %d día de juego: por eso esa meta."], L["A tu paso te quedan %d días de juego: por eso esa meta."]) .. "\n" .. ayuda
	end
	return { clave = "montura", icono = "ic-huella", tono = "neutro", titulo = t.titulo, texto = texto or Mo.Corto(e) or t.texto, ayuda = ayuda,
		accion = v and { texto = L["Ir"], tipo = "secundario", alClic = v.alClic } or g and { texto = L["Ver"], tipo = "secundario", alClic = g.alClic } or nil }
end

AlfaInicio = type(rawget(_G, "AlfaInicio")) == "table" and rawget(_G, "AlfaInicio") or {}
AlfaInicio.Montura = function() return Mo.Estado() end
AlfaInicio.MonturaHoy = function() return Mo.Hoy() end
AlfaInicio.MetaDeOro = Mo.MetaDeOro
