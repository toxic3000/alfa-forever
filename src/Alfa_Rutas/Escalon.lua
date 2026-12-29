-- Alfa - Rutas: las metas del 40 al 60, después de aprender a montar (1.9.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Entre la montura del 40 y la épica del 60 Planes no ofrecía nada. Ahora, en cuanto sabes montar, ofrece un escalón corto (dos
-- niveles) con lo que de verdad necesitas en los 40: las habilidades de tu clase, tu arma y tus bolsas; y desde el 50, la
-- montura épica. Son dos plantillas más de Planes (Planes.lua, PLANTILLAS): salen como ideas de un clic y en el aviso de «¡Terminaste…!»
-- del plan de la montura. Nada empieza solo.
--
-- Los costos: las habilidades, lo que Alfa leyó en tu instructor (N.PorAprender; sin haberlo visto no se da cifra y se te manda
-- con él); la bolsa, la que más conviene (AlfaBolsas.SiguienteBolsa); el arma, la mejor a tu alcance cuando ya se halló
-- en el fondo (AlfaBuilds.MejorarEquipo). La épica: el precio de siempre del maestro (unos 1000 de oro).
--
--   Ec.Hasta(nivel) -> el nivel del escalón (42, 44… 60)
--   Ec.Metas() -> metas, texto | nil      Ec.Epica() -> metas, texto | nil      (nil = no te toca)

local ADDON, M = ...
local L, N = M.L, M.N
local type, ipairs, tonumber, rawget, select = type, ipairs, tonumber, rawget, select
local floor, min, max, format = math.floor, math.min, math.max, string.format

local Ec = {}
M.Escalon = Ec
Ec.DESDE, Ec.TOPE, Ec.EPICA = 40, 60, 50
local RIDING = 762
local DE_CLASE = { PALADIN = true, WARLOCK = true }

local function de(tabla, clave, ...)
	local t = rawget(_G, tabla)
	local f = type(t) == "table" and t[clave]
	if type(f) ~= "function" then return nil end
	local ok, a = N.Intentar("rutas.escalon." .. clave, f, ...)
	return ok and a or nil
end
local function nivel() return M.num(N.LeerNumero(UnitLevel and UnitLevel("player")), 1) end
local function dinero() return M.num(N.LeerNumero(GetMoney and GetMoney()), 0) end
local function equitacion()
	local C = N.Cliente
	local ok, r = N.Intentar("rutas.escalon.rango", C and C.RangoOficio, RIDING)
	return ok and M.num(N.LeerNumero(r), 0) or 0
end
local function clase() return N.Leer(UnitClass and select(2, UnitClass("player"))) end
local function entrenador() return { tipo = "lugar", modo = "servicio", servicio = "class", nombre = L["Tu entrenador de clase"] } end

-- Los precios de las bolsas están en los objetos de Alfa: si faltan, se cargan un momento después, fuera de combate y una vez,
-- y las ideas de Planes se arman otra vez.
local pedidos = false
local function pedirDatos()
	local AD = rawget(_G, "AlfaDatos")
	if pedidos or not (type(AD) == "table" and AD.ObjetosListos and AD.CargarObjetos) or AD.ObjetosListos() then return end
	pedidos = true
	N.Una("rutas.escalon.datos", 2, function()
		local ok, si = N.Intentar("rutas.escalon.datos", AD.CargarObjetos)
		if ok and si then
			M.Planes.ideasViejas = true
			M.Avisar("PLANES")
		end
	end, { fueraDeCombate = true })
end

function Ec.Hasta(n) return min(Ec.TOPE, floor(n / 2) * 2 + 2) end

function Ec.Metas()
	local n = nivel()
	if n < Ec.DESDE or n >= Ec.TOPE or equitacion() <= 0 then return nil end
	local hasta = Ec.Hasta(n)
	local cuantas, costo, conocido
	if N.PorAprender then cuantas, costo, conocido = N.PorAprender(hasta) end
	costo = conocido and M.num(costo, 0) or 0
	pedirDatos()
	local bolsa = de("AlfaBolsas", "SiguienteBolsa")
	if not (type(bolsa) == "table" and tonumber(bolsa.item)) then bolsa = nil end
	local eq = de("AlfaBuilds", "MejorarEquipo")
	local arma = type(eq) == "table" and eq.arma or nil
	if not (type(arma) == "table" and tonumber(arma.id)) then arma = nil end
	-- Lo que cuesta de verdad: solo lo que tiene precio.
	local costoBolsa = bolsa and M.num(tonumber(bolsa.costo), 0) or 0
	local costoArma = arma and (arma.tipo == "vende" or arma.tipo == "subasta") and M.num(tonumber(arma.precio), 0) or 0
	local total = costo + costoBolsa + costoArma
	local out = {}
	if not conocido then out[#out + 1] = entrenador() end -- (de paso Alfa ve lo que cuestan las que siguen)
	if total > dinero() then out[#out + 1] = { tipo = "oro", cobre = total } end
	if arma then out[#out + 1] = { tipo = "objeto", item = arma.id, cantidad = 1, fuente = arma } end
	if bolsa then out[#out + 1] = { tipo = "objeto", item = bolsa.item, cantidad = 1 } end
	out[#out + 1] = { tipo = "nivel", nivel = hasta }
	if conocido and M.num(cuantas, 0) > 0 then out[#out + 1] = entrenador() end
	if #out == 1 then return nil end -- (solo subir de nivel: no hay nada que ofrecer)
	-- Dice solo lo que de verdad lleva.
	local p = { format(L["Hasta el nivel %d."], hasta) }
	if not conocido then p[2] = L["Pasa con tu entrenador: así Alfa ve cuánto cuestan tus habilidades."]
	elseif costo > 0 then p[2] = format(L["Tus habilidades nuevas cuestan %s."], N.DineroTexto(costo, true)) end
	if arma then
		local Me, pieza = M.MejorarEquipo, M.NombreObjeto(arma.id)
		local origen = Me and Me.Texto({ fuente = arma })
		p[#p + 1] = format(L["Tu mejor arma a tu alcance: %s"], origen and format(L["%s (%s)"], pieza, origen) or pieza) .. "."
	end
	if bolsa then
		p[#p + 1] = costoBolsa > 0 and format(L["Una bolsa de %d casillas, unos %s."], bolsa.casillas, N.DineroTexto(costoBolsa, true))
			or format(L["Una bolsa de %d casillas."], bolsa.casillas)
	end
	return out, table.concat(p, " ")
end

function Ec.Epica()
	local n, r = nivel(), equitacion()
	if n < Ec.EPICA or r <= 0 or r >= 150 then return nil end
	local out, p = {}, {}
	local faltan = max(0, Ec.TOPE - n)
	local niveles = faltan > 0 and M.Plural(faltan, L["%d nivel"], L["%d niveles"]) or nil
	if DE_CLASE[clase() or ""] then
		if niveles then out[1] = { tipo = "nivel", nivel = Ec.TOPE } end
		out[#out + 1] = entrenador()
		out[#out + 1] = { tipo = "prof", linea = RIDING, nivel = 150 }
		return out, (niveles and format(L["Para eso te falta: %s."], niveles) .. " " or "") .. L["La tuya es de clase: tu entrenador te dice cómo empezar su cadena."]
	end
	local costo = M.num(tonumber((de("AlfaComodidades", "CostoMontar", 2))), 10000000)
	local falta = max(0, costo - dinero())
	if falta > 0 then out[1] = { tipo = "oro", cobre = costo } end
	if niveles then out[#out + 1] = { tipo = "nivel", nivel = Ec.TOPE } end
	out[#out + 1] = { tipo = "prof", linea = RIDING, nivel = 150 }
	p[1] = format(L["Cuesta unos %s."], N.DineroTexto(costo, true))
	local oro = falta > 0 and N.DineroTexto(falta, true) or nil
	if niveles or oro then p[2] = format(L["Para eso te falta: %s."], niveles and oro and format(L["%s y %s"], niveles, oro) or niveles or oro) end
	return out, table.concat(p, " ")
end

-- Lo que sigue al terminar el plan de la montura: la plantilla, para ofrecerla en su aviso | nil
function Ec.Sigue(pl)
	local Pl = M.Planes
	if not (Pl.DeMontura(pl) and equitacion() > 0) then return nil end
	local p = Pl.Plantilla("escalon")
	return p and Pl.Ofrece(p) and p or nil
end
