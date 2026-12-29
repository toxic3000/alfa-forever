-- Alfa - Lya: cuando caes (1.2.9). toxic3000 / La Jauría. GPL-3.0.
--
--   Ya como espíritu (al liberar), Lya te dice qué conviene: correr por tu
--   cuerpo o revivir con el ángel. Lo cuenta con números: a cuánto está tu
--   cuerpo y cuánto tardas, lo que cuesta el ángel (25 % de durabilidad en
--   todo tu equipo y la debilidad de resurrección a tu nivel) y cómo va ya tu
--   equipo. Una vez por caída; siempre fuera de combate (un espíritu no pelea).
--
--   La flecha: Lya la pone en tu cuerpo (C_DeathInfo.GetCorpseMapPosition, en
--   0-100 para N.Viaje.Destino) cuando conviene correr, y siempre te ofrece
--   «Vuelve a tu cuerpo». 1.5.0: la cuenta es solo de Alfa (sin el consejo
--   del motor): la debilidad sale de tu nivel (Forever: nada hasta el 10).
--   lya.muerte lo apaga.
--
--   1.8.2 (13): si la tarjeta de la caída (Alfa_Combate/Caida.lua, AlfaCombate.TarjetaCaida) ya dijo qué
--   conviene y trae «Vuelve a tu cuerpo», Lya no saca otra: solo pone la flecha si conviene tu cuerpo.
--
--   Mu.Consejo() -> { cuerpoYd, cuerpoSeg, choice, sickness, via, mapa, x, y, motor } | nil
--   Mu.Aconsejar() -> true si habló   Mu.Flecha(c) -> true si puso la flecha

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local type, tonumber, pcall, rawget, format, floor, sqrt = type, tonumber, pcall, rawget, string.format, math.floor, math.sqrt

local Mu = {}
M.Muerte = Mu

local ANGEL = 25          -- % de durabilidad que cuesta el ángel (en todo el equipo)
local CORRER = 7          -- yardas por segundo de un espíritu, si el juego no lo dice
local DEBIL = 600         -- s de debilidad de resurrección desde el nivel 11 (Forever)

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function num(v) if secreto(v) then return nil end return tonumber(v) end
local function si(v) return not secreto(v) and v == true end

local function esEspiritu() return UnitIsGhost and si(UnitIsGhost("player")) or false end

local function nivel() return num(UnitLevel and UnitLevel("player")) or 1 end

-- La debilidad de resurrección a tu nivel (Forever: ninguna hasta el 10).
local function debilidad()
	return nivel() <= 10 and 0 or DEBIL
end
Mu.Debilidad = debilidad

local function distancia(yd)
	if type(N.Viaje.Distancia) == "function" then
		local ok, t = pcall(N.Viaje.Distancia, yd)
		if ok and type(t) == "string" then return t end
	end
	return format(L["%d yardas"], floor(yd + 0.5))
end

local function tiempo(seg)
	seg = floor((tonumber(seg) or 0) + 0.5)
	if seg < 60 then return format(L["%d s"], seg) end
	return format(L["%d min"], floor(seg / 60 + 0.5))
end

-- Tu cuerpo, sin el motor: el mapa donde estás y su punto en 0-100.
local function vector(x, y)
	if type(CreateVector2D) == "function" then return CreateVector2D(x, y) end
	return { x = x, y = y, GetXY = function(s) return s.x, s.y end }
end
local function xy(v)
	if type(v) ~= "table" then return nil end
	if type(v.GetXY) == "function" then return v:GetXY() end
	return v.x, v.y
end

local function cuerpoPropio()
	local Mp, Di = C_Map, C_DeathInfo
	if not (Mp and Mp.GetBestMapForUnit and Di and Di.GetCorpseMapPosition) then return nil end
	local ok, mapa = pcall(Mp.GetBestMapForUnit, "player")
	mapa = ok and num(mapa) or nil
	if not mapa then return nil end
	local bien, pos = pcall(Di.GetCorpseMapPosition, mapa)
	local cx, cy = xy(bien and pos or nil)
	cx, cy = num(cx), num(cy)
	if not (cx and cy) then return nil end
	local c = { mapa = mapa, x = cx * 100, y = cy * 100 }
	-- Las yardas: los dos puntos en el mundo.
	if Mp.GetPlayerMapPosition and Mp.GetWorldPosFromMapPos then
		local ok2, yo = pcall(Mp.GetPlayerMapPosition, mapa, "player")
		local px, py = xy(ok2 and yo or nil)
		px, py = num(px), num(py)
		if px and py then
			local a1, _, w1 = pcall(Mp.GetWorldPosFromMapPos, mapa, vector(px, py))
			local a2, _, w2 = pcall(Mp.GetWorldPosFromMapPos, mapa, vector(cx, cy))
			local x1, y1 = xy(a1 and w1 or nil)
			local x2, y2 = xy(a2 and w2 or nil)
			if num(x1) and num(y1) and num(x2) and num(y2) then
				c.yd = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
			end
		end
	end
	return c
end

-- Lo que conviene (1.5.0: la cuenta de Alfa, sin el consejo del motor).
function Mu.Consejo()
	local c = cuerpoPropio()
	if not c then return nil end
	local s = debilidad()
	local seg = c.yd and c.yd / CORRER or nil
	-- Correr gana si llegas antes de lo que dura la debilidad (o si no la hay, siempre: el ángel cuesta durabilidad).
	local choice = (not seg or s == 0 or seg <= s) and "corpse" or "healer"
	return { motor = false, choice = choice, cuerpoYd = c.yd, cuerpoSeg = seg, sickness = s, mapa = c.mapa, x = c.x, y = c.y }
end

-- 1.4.0 (45): la flecha dice «Vuelve a tu cuerpo» y, debajo, cuánto tardas
-- corriendo (la flecha lo calcula sola); al revivir se quita si sigue ahí.
-- 1.5.0 (paridad con la 1.4.6): va ENCIMA de lo que había (N.Viaje.Sostener, la
-- capa del cuerpo, la misma que usa Comodidades/Fantasma.lua): al revivir se deja
-- de sostener y la flecha vuelve sola a lo de antes (el paso de la guía o lo que
-- pusiste a mano). Antes era un destino propio y borraba lo tuyo.
local flechaCuerpo -- el destino que puso Lya
function Mu.Flecha(c)
	c = c or Mu.Consejo()
	local Nav = N.Viaje
	-- (1.9.7: si la flecha ya va al punto donde revivir sin que te vuelvan a tumbar, ahí se queda: Alfa_Comodidades/ReviveAqui.lua)
	local Cm = rawget(_G, "AlfaComodidades")
	if type(Cm) == "table" and type(Cm.PuntoSeguro) == "function" and Cm.PuntoSeguro() then return true end
	if not (type(c) == "table" and c.mapa and c.x and c.y and type(Nav) == "table") then return false end
	local nombre = L["Vuelve a tu cuerpo"]
	if c.cuerpoSeg and c.cuerpoSeg > 0 then nombre = format(L["Vuelve a tu cuerpo (%s corriendo)"], tiempo(c.cuerpoSeg)) end
	local t
	if type(Nav.Sostener) == "function" then
		t = Nav.Sostener(c.mapa, c.x, c.y, nombre)
	elseif type(Nav.Destino) == "function" then
		t = Nav.Destino(c.mapa, c.x, c.y, nombre)
		if t and type(Nav.Empezar) == "function" then pcall(Nav.Empezar, t, L["Vuelve a tu cuerpo"], L["Lya"], "arrive") end
	end
	flechaCuerpo = t or nil
	return t and true or false
end

-- Al revivir, la flecha al cuerpo ya no sirve.
function Mu.QuitarFlecha()
	local Nav = N.Viaje
	if not (flechaCuerpo and type(Nav) == "table" and type(Nav.DestinoActual) == "function") then flechaCuerpo = nil return false end
	local quitada = false
	local ok, t = pcall(Nav.DestinoActual)
	if ok and t == flechaCuerpo and type(Nav.Retenido) == "function" and Nav.Retenido() and type(Nav.DejarDeSostener) == "function" then
		-- (lo sostenido es el cuerpo: se suelta y vuelve lo de abajo)
		quitada = pcall(Nav.DejarDeSostener)
	elseif type(Nav.SoltarEste) == "function" then
		-- (una flecha vieja puesta como destino propio, aunque otro esté encima)
		local ok2, si = pcall(Nav.SoltarEste, flechaCuerpo)
		quitada = ok2 and si or false
	elseif ok and t == flechaCuerpo and type(Nav.Borrar) == "function" then
		quitada = pcall(Nav.Borrar)
	end
	flechaCuerpo = nil
	return quitada
end

local function texto(c)
	local partes = {}
	if c.via then
		partes[#partes + 1] = format(L["Tu cuerpo quedó dentro de %s: corre a su entrada."], c.via)
	elseif c.cuerpoYd then
		partes[#partes + 1] = format(L["Tu cuerpo está a %s, como %s corriendo."], distancia(c.cuerpoYd), tiempo(c.cuerpoSeg))
	end
	if (c.sickness or 0) > 0 then
		partes[#partes + 1] = format(L["El ángel te revive ya, pero tu equipo pierde %d %% de durabilidad y quedas débil %s."], ANGEL, tiempo(c.sickness))
	else
		partes[#partes + 1] = format(L["El ángel te revive ya y a tu nivel no quedas débil, pero tu equipo pierde %d %% de durabilidad."], ANGEL)
	end
	local Ce = M.Cerebro
	local pct = Ce and Ce.PeorDurabilidad and Ce.PeorDurabilidad()
	if pct and pct <= 40 then
		partes[#partes + 1] = format(L["Tu equipo ya va en %d %%: cuídalo."], floor(pct + 0.5))
	end
	partes[#partes + 1] = c.choice == "healer" and L["Esta vez conviene el ángel."] or L["Yo correría por tu cuerpo."]
	return table.concat(partes, " ")
end

local dicho = false -- ya habló en esta caída

function Mu.Aconsejar()
	if N.Get(ID, "muerte") == false or dicho or not esEspiritu() then return false end
	local c = Mu.Consejo()
	if not c then return false end
	-- 1.8.2 (13): una sola tarjeta por caída.
	local Co = rawget(_G, "AlfaCombate")
	local tj = type(Co) == "table" and type(Co.TarjetaCaida) == "function" and Co.TarjetaCaida() or nil
	if type(tj) == "table" and tj.choice then
		if not c.motor and c.mapa and c.choice == "corpse" then Mu.Flecha(c) end
		dicho = true
		return true
	end
	local acciones
	-- Sin el motor, Lya pone la flecha ella misma (si conviene el cuerpo).
	if not c.motor and c.mapa then
		if c.choice == "corpse" then Mu.Flecha(c) end
		-- (1.5.1: el botón se queda en el historial de Lya; ya vivo, no pone la flecha a un
		-- cuerpo que ya no está: antes «Vuelve a tu cuerpo» se quedaba pegada)
		acciones = { { texto = L["Vuelve a tu cuerpo"], fn = function() if esEspiritu() then Mu.Flecha(c) end end } }
	end
	local Ce = M.Cerebro
	local ok = Ce and Ce.Decir({ texto = texto(c), importante = true, tope = false, cara = "atenta", segundos = 16, lineas = 5, ancho = 360,
		clase = "muerte", acciones = acciones })
	if ok == true or ok == "espera" then dicho = true return true end
	return false
end

local turno = 0
local function intentar(mio, vez)
	if mio ~= turno or dicho or not esEspiritu() then return end
	local ok, hablo = pcall(Mu.Aconsejar)
	if not ok then N.Error(hablo) end
	if ok and hablo or vez >= 4 then return end
	K.Despues(3, function() intentar(mio, vez + 1) end)
end

-- Al liberar el espíritu el juego te devuelve "vivo" como espíritu.
N.Evento("PLAYER_ALIVE", function()
	-- (te revivió alguien o el ángel: vivo y no espíritu, la flecha al cuerpo sobra)
	if not esEspiritu() then dicho = false Mu.QuitarFlecha() return end
	turno = turno + 1
	local mio = turno
	-- Que el motor alcance a decidir (revisa cada segundo).
	N.Despues(2, function() intentar(mio, 1) end)
end)
N.Evento("PLAYER_DEAD", function() dicho = false end)
N.Evento("PLAYER_UNGHOST", function() dicho = false turno = turno + 1 Mu.QuitarFlecha() end)
