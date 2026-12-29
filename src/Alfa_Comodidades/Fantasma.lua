-- Alfa - Comodidades: «¿Cuerpo o ángel?», con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- qol.deathHelper (prendido): como fantasma, Alfa compara correr a tu cuerpo
-- con revivir con el ángel (el Espíritu sanador más cercano, de los datos de
-- Alfa: AlfaDatos.Mundo(6491)), sostiene la flecha en lo más rápido
-- (N.Viaje.Sostener: ni un cambio de paso ni otro punto se la quitan mientras
-- seas fantasma) y lo dice en una línea. Al revivir, la flecha vuelve a lo de
-- antes (N.Viaje.DejarDeSostener).
-- Cuánto cuesta cada uno, en segundos: la carrera (a tu velocidad de
-- fantasma) y, con el ángel, el mareo de resurrección: lo que el juego te dio
-- la última vez a ese nivel (AlfaCharDB.qol.resSickness, lo de siempre) o, si
-- no, la regla de Forever (nada hasta el nivel 10, luego 10 minutos). Solo
-- cambia de idea si el otro gana por 5 s o más (la flecha no parpadea).
-- Si moriste en una mazmorra y saliste como fantasma, tu cuerpo está adentro:
-- su entrada (AlfaDatos.EntradaMazmorra) cuenta como tu cuerpo
-- (AlfaCharDB.qol.diedIn, lo de siempre).
--
-- 1.8.2 (13): una sola tarjeta al caer. «Lo que te tumbó» (Alfa_Combate/Caida.lua) pregunta al caer qué
-- conviene (AlfaComodidades.CuerpoOAngel: tu cuerpo es donde estás y el espíritu aparece junto al ángel más
-- cercano) y lo dice con su botón «Vuelve a tu cuerpo» (AlfaComodidades.AlCuerpo: la flecha va a tu cuerpo
-- aunque el ángel saliera mejor). Ya como espíritu, la línea del chat solo sale si la tarjeta no lo dijo
-- (AlfaCombate.TarjetaCaida) o si cambió lo que conviene.
--
--   Ft.Consejo() -> { choice = "corpse" | "healer", corpseYards, healerYards,
--                     corpseSeconds, healerSeconds, sickness, note } | nil
--   Ft.AlCaer() -> { choice, nota } | nil      Ft.AlCuerpo()
--   Ft.Decidir(yardasCuerpo, yardasAngel, velocidad, nivel, antes, visto) -> eleccion, sCuerpo, sAngel, mareo
--   Ft.Mareo(nivel, visto) -> segundos

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, pcall, rawget, ipairs, sqrt, floor, format, abs = type, pcall, rawget, ipairs, math.sqrt, math.floor, string.format, math.abs

local Ft = {}
M.Fantasma = Ft

local ANGEL = 6491          -- el Espíritu sanador (el mismo en todos los cementerios)
local MAREO_HECHIZO = 15007 -- Mareo de resurrección
local MAREO = 600           -- Forever, desde el nivel 11
local CORRE = 7
local MARGEN = 5
local CAPA = "comodidades.fantasma"

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function Cl() return N.Cliente or {} end

function Ft.Mareo(nivel, visto)
	nivel = nivel or 1
	if type(visto) == "table" and visto.level == nivel and type(visto.seconds) == "number" then return visto.seconds end
	if nivel <= 10 then return 0 end
	return MAREO
end

local function nivelTuyo()
	local j = Cl().Jugador and Cl().Jugador()
	return (type(j) == "table" and j.level) or num(juego("UnitLevel") and UnitLevel("player")) or 1
end

local function leerMareo()
	local Au = rawget(_G, "C_UnitAuras")
	if not (type(Au) == "table" and Au.GetPlayerAuraBySpellID) then return end
	local ok, aura = pcall(Au.GetPlayerAuraBySpellID, MAREO_HECHIZO)
	local s = ok and type(aura) == "table" and num(aura.duration)
	if not (s and s > 0) then return end
	Ca.Estado().resSickness = { level = nivelTuyo(), seconds = floor(s + 0.5) }
end
Ft.LeerMareo = leerMareo

local function fantasma()
	local f = juego("UnitIsGhost")
	return f and N.Leer(f("player")) and true or false
end

local function velocidad()
	local f = juego("GetUnitSpeed")
	if f then
		local _, v = f("player")
		v = num(v)
		if v and v > 0 then return v end
	end
	return CORRE
end

function Ft.Decidir(yc, ya, vel, nivel, antes, visto)
	vel = vel and vel > 0 and vel or CORRE
	local mareo = Ft.Mareo(nivel, visto)
	local sc = yc and yc / vel or nil
	local sa = ya and (ya / vel + mareo) or nil
	if not sc and not sa then return nil end
	if not sa then return "corpse", sc, sa, mareo end
	if not sc then return "healer", sc, sa, mareo end
	local e = sc <= sa and "corpse" or "healer"
	if antes and antes ~= e and abs(sc - sa) < MARGEN then e = antes end
	return e, sc, sa, mareo
end

-- El ángel más cercano en tu continente: c, wx, wy, yardas.
function Ft.AngelCerca(c, x, y)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Mundo) then return nil end
	if AD.Listo and not AD.Listo() then
		if not (AD.Cargar and AD.Cargar()) then return nil end
	end
	local ok, lista = pcall(AD.Mundo, ANGEL)
	if not ok or type(lista) ~= "table" then return nil end
	local mejor, dm
	for _, p in ipairs(lista) do
		if p.c == c and p.wx and p.wy then
			local d = (p.wx - x) ^ 2 + (p.wy - y) ^ 2
			if not dm or d < dm then mejor, dm = p, d end
		end
	end
	if not mejor then return nil end
	return mejor.c, mejor.wx, mejor.wy, sqrt(dm)
end

-- Tu cuerpo: c, wx, wy, mapa, x, y (0-100).
local function cuerpo()
	local C = Cl()
	local D = rawget(_G, "C_DeathInfo")
	local mapa = C.PosicionEnMapa and C.PosicionEnMapa()
	if not (mapa and type(D) == "table" and D.GetCorpseMapPosition) then return nil end
	local ok, p = pcall(D.GetCorpseMapPosition, mapa)
	if not ok or not p then return nil end
	local x, y
	if p.GetXY then x, y = p:GetXY() else x, y = p.x, p.y end
	x, y = num(x), num(y)
	if not (x and y) or (x == 0 and y == 0) then return nil end
	local c, wx, wy = C.MapaAMundo(mapa, x * 100, y * 100)
	if not c then return nil end
	return c, wx, wy, mapa, x * 100, y * 100
end

local consejo, actual, sostenido, dicho = {}, nil, false, false
local puesto -- 1.9.7 (7): el punto seguro al que apunta la flecha | nil
local quiere -- 1.8.2 (13): pediste ir a tu cuerpo con el botón de la tarjeta

-- Donde moriste, si fue en una mazmorra o banda: { map } hasta que revivas.
local function anotarDondeMoriste()
	local C = Cl()
	local dentro, tipo = false, nil
	if C.EnInstancia then dentro, tipo = C.EnInstancia() end
	local mapa = dentro and (tipo == "party" or tipo == "raid") and C.MapaInstancia and C.MapaInstancia() or nil
	Ca.Estado().diedIn = mapa and { map = mapa } or nil
end
Ft.AnotarDondeMoriste = anotarDondeMoriste

-- La entrada de la mazmorra donde moriste: mapa, x, y, nombre | nil.
function Ft.Entrada(mapa)
	local AD = rawget(_G, "AlfaDatos")
	if not (mapa and type(AD) == "table" and AD.EntradaMazmorra) then return nil end
	local ok, e = pcall(AD.EntradaMazmorra, mapa)
	if not (ok and type(e) == "table" and e.map and e.x and e.y) then return nil end
	local nombre = AD.Nombre and select(2, pcall(AD.Nombre, "instancia", mapa)) or nil
	return e.map, e.x, e.y, type(nombre) == "string" and nombre or nil
end

local function distancia(yd)
	local V = N.Viaje
	if V and V.Distancia then return V.Distancia(yd) end
	return format("%d yd", floor(yd + 0.5))
end
local function duracion(s) return N.Duracion(s or 0, true) end

local function nota(a)
	if a.choice == "corpse" then
		-- 1.9.7 (7): segunda caída seguida ahí (ReviveAqui.lua)
		if a.seguro then return format(L["Revive a %s de tu cuerpo, donde suele estar libre, y come antes de seguir."], distancia(a.seguro.yd)) end
		if a.via then
			return format(L["Corre a %s, tu cuerpo está adentro: %s (~%s)."], a.via, distancia(a.corpseYards), duracion(a.corpseSeconds))
		end
		if a.healerYards and a.sickness > 0 then
			return format(L["Corre a tu cuerpo: %s (~%s). Con el ángel te tocarían %s de mareo."], distancia(a.corpseYards), duracion(a.corpseSeconds), duracion(a.sickness))
		end
		return format(L["Corre a tu cuerpo: %s (~%s)."], distancia(a.corpseYards), duracion(a.corpseSeconds))
	end
	if a.sickness == 0 then
		return format(L["Revive con el ángel (%s): a tu nivel no hay mareo."], distancia(a.healerYards))
	end
	if a.corpseYards then
		return format(L["Revive con el ángel (%s): tu cuerpo está a %s, más que %s de mareo."], distancia(a.healerYards), distancia(a.corpseYards), duracion(a.sickness))
	end
	return format(L["Revive con el ángel (%s)."], distancia(a.healerYards))
end

local function apuntar(a)
	local V = N.Viaje
	if not (V and V.Sostener) then return end
	if sostenido and a.choice == actual and a.seguro == puesto then return end
	local C = Cl()
	puesto = a.seguro
	local sx, sy
	if a.seguro and C.MundoAMapa then sx, sy = C.MundoAMapa(a.seguro.c, a.seguro.x, a.seguro.y, a.corpseMap) end
	if sx then
		N.Intentar("comodidades.fantasma", V.Sostener, a.corpseMap, sx, sy, L["Revive aquí: suele estar libre"])
	elseif a.choice == "corpse" then
		pcall(V.Sostener, a.corpseMap, a.corpseX, a.corpseY, a.via and format(L["%s (tu cuerpo está adentro)"], a.via) or L["Tu cuerpo"])
	else
		local mapa = C.PosicionEnMapa and C.PosicionEnMapa()
		local x, y
		if mapa and C.MundoAMapa then x, y = C.MundoAMapa(a.healerC, a.healerWX, a.healerWY, mapa) end
		if x then pcall(V.Sostener, mapa, x, y, L["Espíritu sanador"]) end
	end
	sostenido = true
	actual = a.choice
end

local pinesPuestos = {}
local function pines(a)
	local P = N.Pines
	if not (P and P.Capa) then return end
	if pinesPuestos.e == a.choice and pinesPuestos.h == a.healerWX and pinesPuestos.c == a.corpseWX then return end
	pinesPuestos.e, pinesPuestos.h, pinesPuestos.c = a.choice, a.healerWX, a.corpseWX
	local K = N.Kit
	local lista = {}
	if a.healerC then
		local r, g, b = K.Color("pnj")
		lista[#lista + 1] = { c = a.healerC, wx = a.healerWX, wy = a.healerWY, icon = "Interface\\Icons\\Spell_Holy_Resurrection", size = 18,
			color = { r, g, b, 1 }, tooltip = L["Espíritu sanador"], priority = a.choice == "healer" and 2 or 1 }
	end
	if a.corpseC then
		local r, g, b = K.Color("objeto")
		lista[#lista + 1] = { c = a.corpseC, wx = a.corpseWX, wy = a.corpseWY, icon = "Interface\\Icons\\Ability_Rogue_FeignDeath", size = 18,
			color = { r, g, b, 1 }, tooltip = L["Tu cuerpo"], priority = a.choice == "corpse" and 2 or 1 }
	end
	pcall(P.Capa, CAPA, lista, { mundo = true, minimapa = true })
end

function Ft.Revisar()
	if not (Ca.Activa("deathHelper") and fantasma()) then return nil end
	local C = Cl()
	local pc, px, py
	if C.PosicionJugador then pc, px, py = C.PosicionJugador() end
	if not pc then return nil end
	local cc, cwx, cwy, cmap, cx, cy = cuerpo()
	local via
	local murio = Ca.Estado().diedIn
	if not cc and type(murio) == "table" and not (C.EnInstancia and C.EnInstancia()) then
		local em, ex, ey, nombre = Ft.Entrada(murio.map)
		local ec, ewx, ewy
		if em and C.MapaAMundo then ec, ewx, ewy = C.MapaAMundo(em, ex, ey) end
		if ec then cc, cwx, cwy, cmap, cx, cy, via = ec, ewx, ewy, em, ex, ey, nombre or L["la mazmorra"] end
	end
	local yc
	if cc == pc then yc = sqrt((cwx - px) ^ 2 + (cwy - py) ^ 2) end
	local hc, hwx, hwy, ya = Ft.AngelCerca(pc, px, py)
	local e, sc, sa, mareo = Ft.Decidir(yc, ya, velocidad(), nivelTuyo(), actual, Ca.Estado().resSickness)
	if not e then return nil end
	if quiere == "corpse" and (yc or via) then e = "corpse" end
	local a = consejo
	a.choice, a.sickness = e, mareo
	a.corpseYards, a.corpseSeconds, a.healerYards, a.healerSeconds = yc, sc, ya, sa
	a.corpseC, a.corpseWX, a.corpseWY = yc and cc, cwx, cwy
	a.corpseMap, a.corpseX, a.corpseY, a.via = cmap, cx, cy, via
	a.healerC, a.healerWX, a.healerWY = hc, hwx, hwy
	-- 1.9.7 (7): si caíste dos veces seguidas ahí, un punto cerca de tu cuerpo lejos de los enemigos conocidos
	local Rv = M.ReviveAqui
	if Rv then Rv.Llego(pc, px, py) end
	local sg = Rv and e == "corpse" and yc and not via and Rv.Punto() or nil
	-- (sin poder pasarlo a tu mapa la flecha va a tu cuerpo: tampoco se dice otra cosa)
	a.seguro = sg and C.MundoAMapa and C.MundoAMapa(sg.c, sg.x, sg.y, cmap) and sg or nil
	a.note = nota(a)
	local cambio = e ~= actual
	apuntar(a)
	pines(a)
	if not dicho or cambio then
		dicho = true
		-- 1.8.2 (13): lo que ya dijo la tarjeta de la caída no se repite en el chat.
		local Co = rawget(_G, "AlfaCombate")
		local t = type(Co) == "table" and type(Co.TarjetaCaida) == "function" and Co.TarjetaCaida() or nil
		if not (type(t) == "table" and t.choice == e) then N.Imprimir(a.note) end
	end
	return a
end

-- 1.8.2 (13): al caer (aún no eres espíritu): tu cuerpo es donde estás; al liberarte apareces junto al
-- ángel más cercano, así que la carrera es de ese ángel a ti. -> { choice, nota, dentro (de una mazmorra o banda) } | nil
function Ft.AlCaer()
	if not Ca.Activa("deathHelper") then return nil end
	local C = Cl()
	if C.EnInstancia then
		local dentro, tipo = C.EnInstancia()
		if dentro and (tipo == "party" or tipo == "raid") then
			return { choice = "corpse", dentro = true, nota = L["Tu cuerpo queda adentro: al liberarte, la flecha te lleva a la entrada."] }
		end
	end
	local pc, px, py
	if C.PosicionJugador then pc, px, py = C.PosicionJugador() end
	if not pc then return nil end
	local _, _, _, yd = Ft.AngelCerca(pc, px, py)
	if not yd then return nil end
	local e, sc, _, mareo = Ft.Decidir(yd, 0, CORRE, nivelTuyo(), nil, Ca.Estado().resSickness)
	local seguro = e == "corpse" and M.ReviveAqui and M.ReviveAqui.Punto() or nil
	if seguro then return { choice = e, nota = nota({ choice = e, seguro = seguro }) } end
	if e == "corpse" then
		return { choice = e, nota = format(L["Corre a tu cuerpo: %s (~%s)."], distancia(yd), duracion(sc)) }
	end
	if (mareo or 0) <= 0 then return { choice = e, nota = L["Revive con el ángel: a tu nivel no hay mareo."] } end
	return { choice = e, nota = format(L["Revive con el ángel: tu cuerpo está a %s."], distancia(yd)) }
end

-- 1.8.2 (13): «Vuelve a tu cuerpo» de la tarjeta: la flecha a tu cuerpo (ya, o en cuanto seas espíritu).
function Ft.AlCuerpo()
	quiere = "corpse"
	if fantasma() then
		sostenido = false
		Ft.Revisar()
	end
end

-- 1.9.7 (7): las yardas de ti a tu cuerpo | nil (ReviveAqui.lua aprende hasta dónde se puede revivir)
function Ft.YardasCuerpo()
	local C = Cl()
	local pc, px, py
	if C.PosicionJugador then pc, px, py = C.PosicionJugador() end
	local cc, cwx, cwy = cuerpo()
	if not pc or cc ~= pc then return nil end
	return sqrt((cwx - px) ^ 2 + (cwy - py) ^ 2)
end

function Ft.Consejo()
	if not (Ca.Activa("deathHelper") and fantasma() and actual) then return nil end
	return consejo
end

local function soltar()
	N.Quitar(CAPA)
	local V = N.Viaje
	if sostenido and V and V.DejarDeSostener then pcall(V.DejarDeSostener) end
	sostenido, actual, dicho, quiere, puesto = false, nil, false, nil, nil
	local P = N.Pines
	if P and P.Limpiar then pcall(P.Limpiar, CAPA) end
	pinesPuestos.e, pinesPuestos.h, pinesPuestos.c = nil, nil, nil
end

function Ft.Mirar()
	if Ca.Activa("deathHelper") and fantasma() then
		if not N.HayTarea or not N.HayTarea(CAPA) then N.Cada(CAPA, 1, Ft.Revisar) end
		Ft.Revisar()
	elseif sostenido or (N.HayTarea and N.HayTarea(CAPA)) then
		soltar()
	end
end

local function vivo()
	Ft.Mirar()
	local f = juego("UnitIsDeadOrGhost")
	if not fantasma() and not (f and N.Leer(f("player"))) then Ca.Estado().diedIn = nil end
	if not Ca.Activa("deathHelper") or fantasma() then return end
	leerMareo()
	N.Despues(1, leerMareo)
end

Ca.MientrasOn({ "deathHelper" }, "PLAYER_DEAD", function() anotarDondeMoriste() Ft.Mirar() end)
Ca.MientrasOn({ "deathHelper" }, "PLAYER_ALIVE", Ft.Mirar)
Ca.MientrasOn({ "deathHelper" }, "PLAYER_UNGHOST", vivo)
Ca.MientrasOn({ "deathHelper" }, "PLAYER_ENTERING_WORLD", vivo)
-- 1.8.2 (13): para la tarjeta de la caída (Alfa_Combate/Caida.lua).
if type(AlfaComodidades) == "table" then
	AlfaComodidades.CuerpoOAngel = function() return Ft.AlCaer() end
	AlfaComodidades.AlCuerpo = function() return Ft.AlCuerpo() end
	-- 1.9.7 (7): ¿la flecha va al punto donde revivir? (Lya no la regresa a tu cuerpo)
	AlfaComodidades.PuntoSeguro = function() return Ca.Activa("deathHelper") and M.ReviveAqui and M.ReviveAqui.Punto() or nil end
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.deathHelper" or ruta == "qol" or ruta == "" then Ft.Mirar() end
end)
