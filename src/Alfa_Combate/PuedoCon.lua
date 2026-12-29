-- Alfa - Combate: «¿Puedo con esto?» (1.8.2, mejora 11). toxic3000 / La Jauría. GPL-3.0.
--
-- Muchas caídas son jalar a uno y que lleguen tres. Antes de pelear, al apuntar a un enemigo, UNA línea en su
-- cuadro: «Cerca de él: 3 (nivel 36-38) · peligroso» (rojo si la suma pasa de lo que aguantas; gris si no) o
-- «Va solo» (gris). Nunca dice «fácil»: solo cuenta lo que ve y lo dice así.
--
-- Cómo se sabe quién está cerca (sin adivinar lo que el juego no da):
--   * El juego NO da la posición de un enemigo (UnitPosition solo sirve con tu grupo) ni la distancia entre dos
--     enemigos. Lo que sí hay: las placas de nombre de enemigos (C_NamePlate), cada una en un lugar de la pantalla.
--   * «Cerca de él» = placas de enemigos vivos que están a menos de Pc.RADIO (en alto de pantalla) de la placa
--     de tu objetivo. Es cercanía EN PANTALLA: dos que se ven pegados pueden estar a distinta profundidad. Por eso
--     la línea dice «cerca de él», no «a 8 yardas», y el radio es corto.
--   * Sin placas de enemigos (apagadas en el juego) o sin la del objetivo, no se dice nada: no hay línea.
--   * Nada dentro de la pelea (todo se lee fuera de ella). Dentro de una instancia el juego puede dar en secreto
--     el nivel o el estado: ese enemigo no se cuenta (y se anota en la sonda), nada se compara a ciegas.
--   * La suma: cada enemigo pesa 1 a tu nivel, 0,25 más por cada nivel sobre el tuyo (menos por cada uno bajo);
--     con calavera (??) cuenta como +10 niveles y un élite pesa el doble. Aguantas Pc.AGUANTE (más por cada
--     miembro de tu grupo, hasta 5).
-- Ajuste combate.puedoCon (sí). La línea va con N.AgregarLinea (nunca tooltip:AddLine): cuenta en las dos líneas
-- que Alfa puede poner en un cuadro (B.ORDEN_GLOBO).
--
-- 1.9.7 (2 y 3): en 40 de 40 veces el juego no dio el lugar de la placa, así que la línea nunca salía en rojo. Ahora también
-- avisa por el enemigo mismo, que sí se puede leer: su nivel, si es élite o calavera, y si ya te tumbó.
--   * rojo («peligroso»): 3 niveles o más sobre ti, un élite de tu nivel (en grupo, según cuántos son) o una calavera (siempre: no se sabe cuánto te pasa);
--   * ámbar («con cuidado»): 2 niveles sobre ti, o un élite uno o dos abajo. De tu nivel o menos: como antes, sin alarma;
--   * el que ya te tumbó (Quienes.lua): «Cuidado con este: te tumbó 2 veces · córtale Bola de fuego», EN VEZ de la línea;
--   * sin lugar en pantalla no se dice que estén juntos: con otros a la vista, el consejo va en gris («jala de uno en uno»).
-- Lo que aguantas (2,2) se ajusta solo a tus peleas (Quienes.lua, con 20 o más).
--
--   Pc.Juicio(nivel, elite, yo, miembros) -> "malo" | "justo" | nil, motivo
--   Pc.Contar(unidad?) -> { cerca, lo, hi, elites, suma, aguante, peligroso, solo } | nil, motivo
--   Pc.Linea(r) -> texto, "peligro" | "textoTenue"

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Pc = {}
M.PuedoCon = Pc

local type, rawget, pcall, ipairs, tonumber = type, rawget, pcall, ipairs, tonumber
local format, min, max = string.format, math.min, math.max

M.AJUSTES.puedoCon = true

Pc.RADIO = 0.18    -- de lo alto de la pantalla: más cerca que esto de la placa de tu objetivo = «cerca de él»
Pc.AGUANTE = 2.2   -- lo que aguantas solo (un enemigo de tu nivel pesa 1)
Pc.PLACAS = 40     -- placas que se miran
Pc.VALE = 0.4      -- s: lo que vale una cuenta (el cuadro se rehace seguido)

local function sonda()
	local d = N.DatosPersonaje(M.ID)
	if type(d.puedoCon) ~= "table" then d.puedoCon = { lineas = 0, rojas = 0, sinPlaca = 0, secretos = 0 } end
	return d.puedoCon
end

local function miNivel() return M.Legible(M.Llamar(UnitLevel, "player")) or 1 end

-- ¿Es un enemigo vivo que puedo atacar? -> true | false | "secreto"
local function enemigo(u)
	if M.Legible(M.Llamar(UnitExists, u)) ~= true then return false end
	local ataca = M.Llamar(UnitCanAttack, "player", u)
	if M.Secreto(ataca) then return "secreto" end
	if ataca ~= true then return false end
	local muerto = M.Llamar(UnitIsDead, u)
	if M.Secreto(muerto) then return "secreto" end
	if muerto == true then return false end
	local jugador = M.Llamar(UnitIsPlayer, u)
	if M.Secreto(jugador) then return "secreto" end
	return jugador ~= true
end

-- Lo que pesa un enemigo para ti (1 = uno de tu nivel).
function Pc.Peso(nivel, elite, yo)
	local d
	if nivel == nil then d = 0 elseif nivel < 0 then d = 10 else d = nivel - (yo or 1) end
	local p = 1 + 0.25 * d
	if p < 0.25 then p = 0.25 elseif p > 3 then p = 3 end
	if elite then p = p * 2 end
	return p
end

-- El enemigo solo, sin contar a los de cerca.
Pc.MALO, Pc.JUSTO = 1.75, 1.5
function Pc.Juicio(nivel, elite, yo, miembros)
	local p, k = Pc.Peso(nivel, elite, yo), miembros or 1
	local calavera = nivel ~= nil and nivel < 0
	local que = (calavera or p >= Pc.MALO * k) and "malo" or ((p >= Pc.JUSTO * k or (elite and p >= k)) and "justo") or nil
	if not que then return nil end
	if calavera then return que, L["Te pasa por mucho"] end
	if elite then return que, L["Es élite"] end
	return que, format(L["%d niveles más que tú"], nivel - yo)
end

local function miembrosTuyos()
	if IsInGroup and M.Legible(M.Llamar(IsInGroup)) == true and GetNumGroupMembers then
		return min(5, max(1, M.Legible(M.Llamar(GetNumGroupMembers)) or 1))
	end
	return 1
end

local ELITES = { elite = true, rareelite = true, worldboss = true }
local function datosDe(u, yo)
	local nivel = M.Legible(M.Llamar(UnitLevel, u))
	if type(nivel) ~= "number" then nivel = nil end
	local clase = M.Legible(M.Llamar(UnitClassification, u))
	local elite = type(clase) == "string" and ELITES[clase] == true
	return nivel, elite, Pc.Peso(nivel, elite, yo)
end

-- ¿Te ataca si te ve? (los neutrales no se suman a la pelea)
local function hostil(u)
	local r = M.Legible(M.Llamar(UnitReaction, u, "player"))
	return type(r) == "number" and r <= 3
end

-- El centro de la placa de un enemigo, en unidades de UIParent | nil
local function centro(u)
	local CN = rawget(_G, "C_NamePlate")
	if type(CN) ~= "table" or type(CN.GetNamePlateForUnit) ~= "function" then return nil end
	local ok, placa = pcall(CN.GetNamePlateForUnit, u)
	if not ok or type(placa) ~= "table" or type(placa.GetCenter) ~= "function" then return nil end
	if placa.IsVisible and not placa:IsVisible() then return nil end
	local ok2, x, y = pcall(placa.GetCenter, placa)
	if not ok2 or type(x) ~= "number" or type(y) ~= "number" or M.Secreto(x) or M.Secreto(y) then return nil end
	local e = (placa.GetEffectiveScale and placa:GetEffectiveScale() or 1)
	local ue = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	if type(e) ~= "number" or type(ue) ~= "number" or ue == 0 then return nil end
	return x * e / ue, y * e / ue
end

local cache = { t = -1e9 }
local function ahora() return GetTime and GetTime() or 0 end

-- -> { cerca, lo, hi, elites, suma, aguante, peligroso, solo } | nil, motivo
function Pc.Contar()
	if not M.Opt("puedoCon") then return nil, "apagado" end
	if M.EnCombate() then return nil, "combate" end
	if enemigo("target") ~= true then return nil, "blanco" end
	local t = ahora()
	local g = M.Legible(M.Llamar(UnitGUID, "target"))
	if cache.r and cache.g == g and t - cache.t < Pc.VALE then return cache.r end
	local s = sonda()
	local tx, ty = centro("target")
	-- 1.9.1 (6): en el juego de Toxic, 40 de 40 veces sin lugar en pantalla (el juego no lo deja medir) y la línea nunca salió.
	-- Sin eso se cuentan los hostiles con placa que tienes a la vista, y se dice así: «A la vista».
	local vista = not tx
	if vista then s.sinPlaca = s.sinPlaca + 1 end
	local yo = miNivel()
	local nT, eT, pT = datosDe("target", yo)
	local alto = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 768
	local radio = Pc.RADIO * alto
	local cerca, lo, hi, elites, suma = 0, nil, nil, 0, pT
	local placas, otras = 0, 0 -- (otras: enemigos con placa que no son tu objetivo)
	for i = 1, Pc.PLACAS do
		local u = "nameplate" .. i
		if M.Legible(M.Llamar(UnitExists, u)) == true then
			placas = placas + 1
			local es = M.Llamar(UnitIsUnit, u, "target")
			if M.Secreto(es) then otras = -1e9 end -- (puede ser otro: no se sabe)
			if not M.Secreto(es) and es ~= true then
				local e = enemigo(u)
				if e == "secreto" then
					s.secretos = s.secretos + 1
					otras = -1e9
				elseif e == true then
					otras = otras + 1
					local x, y
					if not vista then x, y = centro(u) end
					local entra
					if vista then
						entra = hostil(u)
						if M.Secreto(M.Llamar(UnitReaction, u, "player")) then s.secretos, otras = s.secretos + 1, -1e9 end
					else entra = x and (x - tx) * (x - tx) + (y - ty) * (y - ty) <= radio * radio
					end
					if entra then
						local n, el, p = datosDe(u, yo)
						cerca, suma = cerca + 1, suma + p
						if el then elites = elites + 1 end
						if n and n > 0 then
							lo = (lo and min(lo, n)) or n
							hi = (hi and max(hi, n)) or n
						end
					end
				end
			end
		end
	end
	-- (placas apagadas, solo la de tu objetivo o la de un amigo, o alguna en secreto: no se sabe si está solo, y no se dice)
	if (vista and placas == 0) or (cerca == 0 and (otras < 0 or (vista and otras == 0))) then return nil, "sinPlaca" end
	local aguante = M.Quienes.Aguante(Pc.AGUANTE) * miembrosTuyos()
	local r = { cerca = cerca, lo = lo, hi = hi, elites = elites, suma = suma, aguante = aguante,
		vista = vista or nil, peligroso = not vista and cerca > 0 and suma > aguante, solo = cerca == 0, nivel = nT, elite = eT, peso = pT }
	cache.t, cache.g, cache.r = t, g, r
	return r
end

-- 1.9.7: el enemigo de esta unidad por sí mismo: { que = "malo" | "justo" | nil, motivo, ya = lo de Quienes.lua | nil } | nil
function Pc.Mirar(u)
	if not M.Opt("puedoCon") or M.EnCombate() or enemigo(u) ~= true then return nil end
	local yo = miNivel()
	local nivel, elite = datosDe(u, yo)
	local r = { ya = M.Quienes.Cuidado(M.Legible(M.Llamar(UnitName, u))) }
	r.que, r.motivo = Pc.Juicio(nivel, elite, yo, miembrosTuyos())
	return (r.que or r.ya) and r or nil
end

-- «Cuidado con este»: cuántas veces y una sola cosa que hacer, de lo que pasó.
local function lineaYa(r, e)
	local ya = e.ya
	local n = tonumber(ya.n) or 1
	local t = n > 1 and format(L["Cuidado con este: te tumbó %d veces"], n) or L["Cuidado con este: ya te tumbó"]
	local que
	if ya.h then que = format(L["córtale %s"], M.Caida and M.Caida.Corto(ya.h, 24) or ya.h)
	elseif (tonumber(ya.iban) or 0) >= 2 then que = L["jálalo solo"]
	else que = L["llega con la vida llena"] end
	return t .. " \194\183 " .. que, (n > 1 or e.que == "malo" or (r and r.peligroso)) and "peligro" or "aviso"
end

-- El texto y su color (de Alfa) | nil. r: lo de cerca (Pc.Contar) | nil; e: lo de él mismo (Pc.Mirar) | nil
function Pc.Linea(r, e)
	if type(e) == "table" and e.ya then return lineaYa(r, e) end
	if type(e) == "table" and e.que then
		local t = e.motivo
		if type(r) == "table" and r.cerca > 0 then t = t .. " \194\183 " .. format(r.vista and L["otros a la vista: %d"] or L["cerca: %d"], r.cerca) end
		if e.que == "malo" or (type(r) == "table" and r.peligroso) then return t .. " \194\183 " .. L["peligroso"], "peligro" end
		return t .. " \194\183 " .. L["con cuidado"], "aviso"
	end
	if type(r) ~= "table" then return nil end
	if r.solo then return r.vista and L["No veo a otros enemigos"] or L["Va solo"], "textoTenue" end
	local partes = {}
	if r.lo then
		partes[#partes + 1] = format(L["nivel %s"], r.lo == r.hi and tostring(r.lo) or (r.lo .. "-" .. r.hi))
	end
	if r.elites > 0 then partes[#partes + 1] = L["con élite"] end
	local texto = format(r.vista and L["Otros a la vista: %d"] or L["Cerca de él: %d"], r.cerca)
	if #partes > 0 then texto = texto .. " (" .. table.concat(partes, " \194\183 ") .. ")" end
	if r.peligroso then return texto .. " \194\183 " .. L["peligroso"], "peligro" end
	-- (a la vista no es «juntos»: el consejo va sin alarma, y solo si con dos como él ya no puedes o si son muchos)
	if r.vista and (r.peso or 0) * 2 > r.aguante then texto = texto .. " \194\183 " .. L["uno sí; dos, no"]
	elseif r.vista and r.suma > r.aguante then texto = texto .. " \194\183 " .. L["jala de uno en uno"] end
	return texto, "textoTenue"
end

local function alGlobo(globo, unidad)
	if not unidad or M.Secreto(unidad) then return end
	local es = M.Llamar(UnitIsUnit, unidad, "target")
	if M.Secreto(es) then return end
	local e = Pc.Mirar(unidad)
	-- (en el cuadro de uno que no es tu objetivo, solo el que ya te tumbó o el que es rojo por sí mismo)
	if es ~= true and not (e and (e.ya or e.que == "malo")) then return end
	local r = es == true and Pc.Contar() or nil
	if not (r or e) then return end
	local texto, tono = Pc.Linea(r, e)
	if not texto then return end
	local rr, gg, bb = K.Color(tono)
	N.AgregarLinea(globo, texto, nil, rr, gg, bb)
	local s = sonda()
	s.lineas = s.lineas + 1
	if tono == "peligro" then s.rojas = s.rojas + 1 end
end
Pc.AlGlobo = alGlobo

if N.LineasUnidad then
	N.LineasUnidad("Alfa_Combate:puedo", function(globo, unidad)
		local ok, err = pcall(alGlobo, globo, unidad)
		if not ok and N.Error then N.Error(err) end
	end)
end

function Pc.Olvidar() cache = { t = -1e9 } end
N.Evento("PLAYER_TARGET_CHANGED", Pc.Olvidar)
