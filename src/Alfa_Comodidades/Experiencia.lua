-- Alfa - Comodidades: tu experiencia, la meta de la guía en la barra y el descanso, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
--   qol.xpTracker    XP por hora (la sesión y los últimos 15 min), cuánto falta
--                    para subir, muertes y misiones para subir, y cuánto te
--                    tomó cada nivel (AlfaCharDB.qol.xp.splits[nivel], lo de
--                    siempre). /alfa xp. Lo cuenta Alfa solo sin el motor (el
--                    motor lo cuenta aunque esté apagado: nunca los dos a la vez).
--   qol.xpTargetMark una rayita en la barra de experiencia del juego con el
--                    nivel que la guía quiere (Paso.lua: «subir»): «Guía: 12»,
--                    «Guía: 14 (4 niveles)», «Guía: 40 % de este nivel».
--   qol.boostedRest  el Descanso reforzado de la fogata y la recarga del saco de
--                    dormir (Ex.Descanso()).
-- De dónde viene la XP: QUEST_TURNED_IN trae la de la misión; lo demás es una
-- muerte si CHAT_MSG_COMBAT_XP_GAIN llega a un segundo (antes o después). El
-- texto del chat nunca se lee (puede ser secreto en combate).
-- 1.5.7 (P2): la XP por hora y lo ganado en la sesión son los de N.Experiencia
-- (Alfa_Nucleo/Experiencia.lua: la única cuenta; solo el juego activo, sin
-- vuelos ni ratos ausente). Aquí quedan las muertes, las misiones, lo que te
-- tomó cada nivel y la meta de la guía. «Empezar la sesión de cero» reinicia
-- esa cuenta (la ven la barra, /alfa xp, Hoy y Rutas) y lo dice.
--
--   Ex.Datos() -> datos | nil (apagado)   una tabla que se reusa: solo leer
--       { level, xp, xpMax, remaining, percent, rested, restedPercent, maxed,
--         sessionXP, sessionSeconds, sessionRate, rollingRate, rate, timeToLevel,
--         sessionKills, sessionQuests, avgKillXP, avgQuestXP, killsToLevel,
--         questsToLevel, levelSeconds, splits }
--   Ex.Reiniciar()   Ex.Resumen(d) -> texto   Ex.Etiqueta(nivel, meta, fraccion) -> texto | nil
--   Ex.Descanso() -> { texto, ... }   Ex.DescansoQueda() -> s | true | nil   Ex.SacoQueda() -> nil | 0 | s
--   Mensajes: QOL_XP_UPDATED(datos), QOL_REST_UPDATED(cambio) (los de siempre)

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Pa = M.Calidad, M.Paso

local type, pcall, rawget, ipairs, format, floor, ceil, min, max = type, pcall, rawget, ipairs, string.format, math.floor, math.ceil, math.min, math.max

local Ex = {}
M.Experiencia = Ex

local VENTANA, MINIMO, ANILLO = 900, 60, 256
local MUERTES, MISIONES, A_TIEMPO = 20, 10, 1

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function llamar(n, ...) local f = juego(n) if not f then return nil end local ok, a = pcall(f, ...) return ok and a or nil end
local function ahora() return GetTime() end
local function cuenta() return Ca.Manda("xpTracker") end
local function prendida() return cuenta() and Ca.On("xpTracker") end
-- 1.5.7 (P2): la única cuenta de XP por hora de Alfa (Alfa_Nucleo/Experiencia.lua).
local function unica() local X = N.Experiencia return type(X) == "table" and type(X.Ritmo) == "function" and X or nil end

-- Anillos (nada se crea por ganancia)
local gT, gA, gI, gN = {}, {}, 0, 0
local mu, muI, muN = {}, 0, 0
local mi, miI, miN = {}, 0, 0
local function ganancia(t, a)
	gI = gI % ANILLO + 1
	gT[gI], gA[gI] = t, a
	if gN < ANILLO then gN = gN + 1 end
end
local function sumaReciente(t)
	local s, i = 0, gI
	for _ = 1, gN do
		if t - gT[i] > VENTANA then break end
		s = s + gA[i]
		i = i - 1
		if i < 1 then i = ANILLO end
	end
	return s
end
local function promedio(l, n, tope, i)
	if n == 0 then return nil end
	local s = 0
	for _ = 1, n do
		s = s + l[i]
		i = i - 1
		if i < 1 then i = tope end
	end
	return s / n
end

local sesion = { inicio = nil, xp = 0, muertes = 0, misiones = 0 }
local ultimo = { nivel = nil, xp = 0, tope = 0 }
local marcaT
local deMision, deMisionT = 0, 0
local suelta, sueltaT = 0, 0
local avisoMuerteT
local ultimaMuerte, ultimaMuerteT

local function estado()
	local q = Ca.Estado()
	local s = q.xp
	if type(s) ~= "table" then s = {} q.xp = s end
	if type(s.splits) ~= "table" then s.splits = {} end
	return s
end

local function nivelNuevo(s, nivel, aMedias)
	s.level = nivel
	s.levelSeconds, s.levelXP, s.levelKills, s.levelQuests = 0, 0, 0, 0
	s.partial = aMedias and true or nil
end

local function tic()
	local t = ahora()
	if marcaT then
		local s = estado()
		s.levelSeconds = (s.levelSeconds or 0) + (t - marcaT)
	end
	marcaT = t
end

local function leer()
	return num(llamar("UnitLevel", "player")), num(llamar("UnitXP", "player")), num(llamar("UnitXPMax", "player"))
end

local function cerrarNivel(s, nivel)
	s.splits[nivel] = { seconds = floor((s.levelSeconds or 0) + 0.5), xp = s.levelXP or 0, kills = s.levelKills or 0,
		quests = s.levelQuests or 0, at = num(llamar("GetServerTime")), partial = s.partial }
end

local function muerte(a)
	muI = muI % MUERTES + 1
	mu[muI] = a
	if muN < MUERTES then muN = muN + 1 end
	sesion.muertes = sesion.muertes + 1
	local s = estado()
	s.levelKills = (s.levelKills or 0) + 1
	ultimaMuerte, ultimaMuerteT = a, ahora()
end

local function avisar() if prendida() then N.Emitir("QOL_XP_UPDATED", Ex.Datos()) end end

local function repartir(d)
	local t = ahora()
	if deMision > 0 and t - deMisionT > A_TIEMPO * 2 then deMision = 0 end
	local q = min(d, deMision)
	deMision = deMision - q
	local resto = d - q
	if resto <= 0 then return end
	if avisoMuerteT and t - avisoMuerteT <= A_TIEMPO then
		avisoMuerteT = nil
		muerte(resto)
	else
		suelta, sueltaT = resto, t
	end
end

function Ex.AlGanar()
	if not cuenta() then return end
	-- (la cuenta única ya oyó el mismo evento: aquí no suma dos veces; si te
	-- llaman directo, se pone al día)
	local X = unica()
	if X and X.AlGanar then X.AlGanar() end
	local nivel, xp, tope = leer()
	if not (nivel and xp and tope) then return end
	tic()
	local s = estado()
	local d = 0
	if ultimo.nivel then
		if nivel > ultimo.nivel or xp < ultimo.xp then
			local nuevo = max(nivel, ultimo.nivel + 1)
			local resto = max(0, ultimo.tope - ultimo.xp)
			s.levelXP = (s.levelXP or 0) + resto
			cerrarNivel(s, ultimo.nivel)
			nivelNuevo(s, nuevo, false)
			d = resto + xp
			s.levelXP = xp
			nivel = nuevo
		else
			d = xp - ultimo.xp
			s.levelXP = (s.levelXP or 0) + d
		end
	end
	ultimo.nivel, ultimo.xp, ultimo.tope = nivel, xp, tope
	if d > 0 then
		sesion.xp = sesion.xp + d
		ganancia(ahora(), d)
		repartir(d)
	end
	avisar()
end

function Ex.AlMatar()
	if not cuenta() then return end
	local t = ahora()
	if suelta > 0 and t - sueltaT <= A_TIEMPO then
		local a = suelta
		suelta = 0
		muerte(a)
	else
		avisoMuerteT = t
	end
end

function Ex.AlEntregar(_, _, xp)
	if not cuenta() then return end
	xp = num(xp) or 0
	local s = estado()
	sesion.misiones = sesion.misiones + 1
	s.levelQuests = (s.levelQuests or 0) + 1
	if xp <= 0 then return end
	miI = miI % MISIONES + 1
	mi[miI] = xp
	if miN < MISIONES then miN = miN + 1 end
	local t = ahora()
	if suelta > 0 and t - sueltaT <= A_TIEMPO then
		local a = min(suelta, xp)
		suelta, xp = suelta - a, xp - a
	elseif ultimaMuerte and ultimaMuerteT and t - ultimaMuerteT <= A_TIEMPO and ultimaMuerte == xp then
		-- La «muerte» que llegó con la XP de la misión era la misión.
		mu[muI] = nil
		muI = muI - 1
		if muI < 1 then muI = MUERTES end
		muN = max(0, muN - 1)
		sesion.muertes = sesion.muertes - 1
		s.levelKills = max(0, (s.levelKills or 0) - 1)
		ultimaMuerte, xp = nil, 0
	end
	if xp > 0 then deMision, deMisionT = deMision + xp, t end
	avisar()
end

local function empezar()
	if not cuenta() then return end
	local nivel, xp, tope = leer()
	sesion.inicio, marcaT = ahora(), ahora()
	if not nivel then return end
	local s = estado()
	if s.level ~= nivel then nivelNuevo(s, nivel, (xp or 0) > 0) end
	ultimo.nivel, ultimo.xp, ultimo.tope = nivel, xp or 0, tope or 0
end

Ex.Empezar = function() empezar() end

local datos = {}
function Ex.Datos()
	if not prendida() then return nil end
	local nivel, xp, tope = leer()
	nivel, xp, tope = nivel or ultimo.nivel or 0, xp or ultimo.xp or 0, tope or ultimo.tope or 0
	local t = ahora()
	local s = estado()
	local maxNivel = num(llamar("GetMaxPlayerLevel"))
	local alTope = tope <= 0 or (maxNivel ~= nil and nivel >= maxNivel)
	local falta = alTope and 0 or max(0, tope - xp)
	local descanso = num(llamar("GetXPExhaustion")) or 0
	local seg = sesion.inicio and (t - sesion.inicio) or 0
	local rS = sesion.xp / max(seg, MINIMO) * 3600
	local rR = sumaReciente(t) / max(min(seg, VENTANA), MINIMO) * 3600
	local r = rR > 0 and rR or rS
	local xpSesion = sesion.xp
	-- 1.5.7 (P2): la única cuenta de Alfa.
	local X = unica()
	if X then
		local es = X.Sesion()
		local ritmo, _, medido = X.Ritmo()
		seg, xpSesion = es.activo or 0, es.xp or 0
		rS = es.ritmo or 0
		rR = medido and ritmo or 0
		r = ritmo or 0
	end
	local pm, pq = promedio(mu, muN, MUERTES, muI), promedio(mi, miN, MISIONES, miI)
	local d = datos
	d.level, d.xp, d.xpMax, d.remaining = nivel, xp, tope, falta
	d.percent = tope > 0 and xp / tope * 100 or 100
	d.rested, d.restedPercent = descanso, tope > 0 and descanso / tope * 100 or 0
	d.maxed = alTope
	d.sessionXP, d.sessionSeconds = xpSesion, seg
	d.sessionRate, d.rollingRate, d.rate = rS, rR, r
	d.timeToLevel = (not alTope and r > 0) and falta / r * 3600 or nil
	d.sessionKills, d.sessionQuests = sesion.muertes, sesion.misiones
	d.avgKillXP, d.avgQuestXP = pm, pq
	d.killsToLevel = (not alTope and pm and pm > 0) and ceil(falta / pm) or nil
	d.questsToLevel = (not alTope and pq and pq > 0) and ceil(falta / pq) or nil
	d.levelSeconds = (s.levelSeconds or 0) + (marcaT and (t - marcaT) or 0)
	d.splits = s.splits
	return d
end

local function reiniciarPropio()
	sesion.inicio, sesion.xp, sesion.muertes, sesion.misiones = ahora(), 0, 0, 0
	gI, gN = 0, 0
	avisar()
end

-- 1.5.7 (P2): reinicia la única cuenta (N.Experiencia avisa ALFA_XP_REINICIO y
-- aquí se ponen en cero las muertes y las misiones) y, con decir, lo dice.
function Ex.Reiniciar(decir)
	local X = unica()
	if X and X.Reiniciar then X.Reiniciar() else reiniciarPropio() end
	if decir then N.Imprimir(L["Listo: tu sesión de experiencia empieza de cero."]) end
end
N.Escuchar("ALFA_XP_REINICIO", reiniciarPropio)

local function corto(n)
	if n >= 10000 then return format("%.1fk", n / 1000) end
	return format("%d", floor(n + 0.5))
end
Ex.Corto = corto

function Ex.Resumen(d)
	d = d or Ex.Datos()
	if not d then return nil end
	if d.maxed then return format(L["Nivel %d"], d.level) end
	local p = { format(L["Nivel %d (%.1f %%)"], d.level, d.percent) }
	if d.rate > 0 then
		-- 1.5.7 (P2): «ahora» = los últimos 15 min de juego (la sesión va en su propia línea).
		p[#p + 1] = format(L["%s XP/h ahora"], corto(d.rate))
		if d.timeToLevel then p[#p + 1] = format(L["%s para subir"], N.Duracion(d.timeToLevel, true)) end
	end
	if d.killsToLevel then p[#p + 1] = N.Plural(d.killsToLevel, L["%d muerte"], L["%d muertes"]) end
	if d.rested > 0 then p[#p + 1] = format(L["descanso %s"], corto(d.rested)) end
	return table.concat(p, " · ")
end

function Ex.Comando()
	local d = Ex.Datos()
	if not d then
		N.Imprimir(cuenta() and L["La cuenta de experiencia está apagada (Ajustes > Ayudas automáticas)."] or L["Por ahora la cuenta de experiencia la lleva la ventana de la guía."])
		return
	end
	N.Imprimir(Ex.Resumen(d))
	-- 1.5.7 (P2): la sesión con su etiqueta: el tiempo es el de juego activo.
	N.Imprimir(format(L["En la sesión: %s XP en %s de juego (%s XP/h), %s, %s"], corto(d.sessionXP), N.Duracion(d.sessionSeconds, true), corto(d.sessionRate),
		N.Plural(d.sessionKills, L["%d muerte"], L["%d muertes"]), N.Plural(d.sessionQuests, L["%d misión"], L["%d misiones"])))
	local vistos = 0
	for n = d.level - 1, 1, -1 do
		local sp = d.splits[n]
		if sp then
			N.Imprimir(format(L["Nivel %d: %s, %s, %s%s"], n, N.Duracion(sp.seconds, true), N.Plural(sp.kills, L["%d muerte"], L["%d muertes"]),
				N.Plural(sp.quests, L["%d misión"], L["%d misiones"]), sp.partial and L[" (a medias)"] or ""))
			vistos = vistos + 1
			if vistos >= 5 then break end
		end
	end
end

N.Evento("PLAYER_XP_UPDATE", function(_, u) if u == nil or u == "player" then Ex.AlGanar() end end)
N.Evento("QUEST_TURNED_IN", Ex.AlEntregar)
N.Evento("CHAT_MSG_COMBAT_XP_GAIN", Ex.AlMatar)
N.Evento("UPDATE_EXHAUSTION", avisar)
N.Evento("PLAYER_LOGOUT", function() if cuenta() then tic() end end)
N.AlConectar(function()
	empezar()
	local B = N.Base
	local hay = false
	for _, c in ipairs(B and B.ListaDeComandos and B.ListaDeComandos() or {}) do if c.nombre == "xp" then hay = true break end end
	if not hay then N.Comando("xp", Ex.Comando, L["XP por hora, cuánto falta para subir y lo que tomó cada nivel"], true) end
end)

---------------------------------------------------------------------------
-- La meta de la guía en la barra de experiencia del juego (solo se lee la
-- barra: la marca es un marco nuestro hecho bajo ella, sin ratón).
---------------------------------------------------------------------------
function Ex.Etiqueta(nivel, meta, frac)
	if type(nivel) ~= "number" or type(meta) ~= "number" or meta < nivel then return nil end
	local pct = type(frac) == "number" and frac > 0 and frac < 1 and floor(frac * 100 + 0.5) or nil
	if meta == nivel then return pct and format(L["Guía: %d %% de este nivel"], pct) or nil end
	if pct then return format(L["Guía: %d (%d %%)"], meta, pct) end
	if meta == nivel + 1 then return format(L["Guía: %d"], meta) end
	return format(L["Guía: %d (%d niveles)"], meta, meta - nivel)
end

local function barra()
	local info = rawget(_G, "StatusTrackingBarInfo")
	local exp = type(info) == "table" and type(info.BarsEnum) == "table" and info.BarsEnum.Experience
	local G = rawget(_G, "StatusTrackingBarManager")
	local cs = exp and type(G) == "table" and G.barContainers
	if type(cs) ~= "table" then return nil end
	for _, c in ipairs(cs) do
		local b = type(c.bars) == "table" and c.bars[exp]
		if type(b) == "table" and b.StatusBar and b.IsShown and b:IsShown() then return b end
	end
	return nil
end

local nivelVisto = 0
local raya
local function ponerRaya(fr)
	local t = raya.Raya
	local x = fr and -(1 - fr) * (raya:GetWidth() or 0) or 0
	t:ClearAllPoints()
	t:SetPoint("TOPRIGHT", raya, "TOPRIGHT", x, 2)
	t:SetPoint("BOTTOMRIGHT", raya, "BOTTOMRIGHT", x, -2)
end

local function armarRaya(b)
	local K = N.Kit
	raya = (N.MarcoBajo and N.MarcoBajo("Frame", nil, b)) or CreateFrame("Frame", nil, b)
	raya:EnableMouse(false)
	local t = raya:CreateTexture(nil, "OVERLAY")
	t:SetColorTexture(1, 1, 1, 1)
	t:SetWidth(2)
	local e = raya:CreateFontString(nil, "OVERLAY")
	K.Fuente(e, "pequeno")
	if K.Contorno then K.Contorno(e, true) end
	e:SetJustifyH("RIGHT")
	e:SetPoint("RIGHT", t, "LEFT", -3, 0)
	raya.Raya, raya.Texto = t, e
	ponerRaya(nil)
	raya:SetScript("OnSizeChanged", function() ponerRaya(raya.fr) end)
	K.Pintar(raya, function(x)
		local r, g, bl = K.Acento()
		x.Raya:SetVertexColor(r, g, bl, 1)
		x.Texto:SetTextColor(r, g, bl, 1)
	end)
end

function Ex.Raya()
	local b = barra()
	if not b then if raya then raya:Hide() end return end
	if not (b.IsVisible and b:IsVisible()) then return end
	local texto, fr
	if Ca.Activa("xpTargetMark") and not N.Oculto() then
		local nivel = max(num(llamar("UnitLevel", "player")) or 0, nivelVisto)
		local tope = num(llamar("GetMaxPlayerLevel"))
		if nivel > 0 and not (tope and nivel >= tope) then
			local meta, f = Pa.MetaNivel(nivel)
			texto = Ex.Etiqueta(nivel, meta, f)
			if texto and meta == nivel then fr = f end
		end
	end
	if not texto then if raya then raya:Hide() end return end
	if not raya then armarRaya(b) end
	if raya.barra ~= b then
		raya.barra = b
		raya:SetParent(b)
		raya:ClearAllPoints()
		raya:SetAllPoints(b.StatusBar)
	end
	raya:SetFrameStrata("MEDIUM")
	raya:SetFrameLevel(((b.OverlayFrame and b.OverlayFrame:GetFrameLevel()) or b:GetFrameLevel() or 1) + 1)
	raya.Texto:SetText(texto)
	if raya.fr ~= fr then raya.fr = fr ponerRaya(fr) end
	raya:Show()
end
Ex.Marca = function() return raya end

local pendiente = false
local function rayaPronto()
	if pendiente then return end
	pendiente = true
	N.Despues(0, function() pendiente = false N.LlamarProtegido(Ex.Raya) end)
end
N.Evento("PLAYER_LEVEL_UP", function(_, n) nivelVisto = num(n) or nivelVisto rayaPronto() end)
Ca.MientrasOn({ "xpTargetMark" }, "PLAYER_XP_UPDATE", rayaPronto)
Ca.MientrasOn({ "xpTargetMark" }, "PLAYER_ENTERING_WORLD", rayaPronto)
Pa.AlCambiar(rayaPronto)
N.AlConectar(rayaPronto)
N.Escuchar("ALFA_HIDDEN", rayaPronto)

---------------------------------------------------------------------------
-- El descanso de la fogata y el saco de dormir
---------------------------------------------------------------------------
Ex.HECHIZO_DESCANSO, Ex.SACO = 1229451, 211527
local termina, sacoListo

local function descansoActivo() return Ca.Activa("boostedRest") end

local function leerAura()
	local Au = rawget(_G, "C_UnitAuras")
	if not (type(Au) == "table" and Au.GetPlayerAuraBySpellID) then return nil end
	local ok, a = pcall(Au.GetPlayerAuraBySpellID, Ex.HECHIZO_DESCANSO)
	if not ok or type(a) ~= "table" then return nil end
	local fin = num(a.expirationTime)
	if fin and fin > 0 then return fin end
	return true
end

local function leerSaco()
	local Cl = N.Cliente
	if not (Cl and Cl.CuantosObjetos) or (num(Cl.CuantosObjetos(Ex.SACO)) or 0) <= 0 then return nil end
	local f = (rawget(_G, "C_Container") or {}).GetItemCooldown or (rawget(_G, "C_Item") or {}).GetItemCooldown
	if type(f) ~= "function" then return 0 end
	local ok, ini, dur = pcall(f, Ex.SACO)
	ini, dur = ok and num(ini) or 0, ok and num(dur) or 0
	if (dur or 0) <= 1.5 then return 0 end
	local fin = ini + dur
	return fin > GetTime() and fin or 0
end

function Ex.DescansoQueda()
	if termina == true or termina == nil then return termina end
	local q = termina - GetTime()
	return q > 0 and q or nil
end
function Ex.SacoQueda()
	if sacoListo == nil or sacoListo == 0 then return sacoListo end
	local q = sacoListo - GetTime()
	return q > 0 and q or 0
end

local function minutos(q)
	local m = ceil(floor(q * 1000 + 0.5) / 60000)
	return N.Duracion(m * 60, true)
end

local partes = {}
function Ex.Descanso()
	for i = #partes, 1, -1 do partes[i] = nil end
	if not descansoActivo() then return partes end
	local q = Ex.DescansoQueda()
	if q == true then partes[1] = L["Descanso reforzado: activo"]
	elseif q then partes[1] = format(L["Descanso reforzado: %s"], minutos(q)) end
	local s = Ex.SacoQueda()
	if s ~= nil and not partes[1] then partes[1] = L["Descanso reforzado: no"] end
	if s == 0 then partes[#partes + 1] = L["Saco de dormir listo"]
	elseif s then partes[#partes + 1] = format(L["Saco de dormir: %s"], minutos(s)) end
	return partes
end

local turnoMin = 0
local function cadaMinuto()
	turnoMin = turnoMin + 1
	if not descansoActivo() then return end
	local pronto
	local q, s = Ex.DescansoQueda(), Ex.SacoQueda()
	for _, x in ipairs({ type(q) == "number" and q or 0, s or 0 }) do
		if x > 0 then
			local e = x % 60
			if e < 0.05 then e = 60 end
			if not pronto or e < pronto then pronto = e end
		end
	end
	if not pronto then return end
	local mio = turnoMin
	N.Despues(pronto + 0.05, function()
		if mio ~= turnoMin then return end
		N.Emitir("QOL_REST_UPDATED", false)
		cadaMinuto()
	end)
end

function Ex.RevisarDescanso(forzar)
	local a, b = nil, nil
	if descansoActivo() then a, b = leerAura(), leerSaco() end
	if not forzar and a == termina and b == sacoListo then return end
	termina, sacoListo = a, b
	N.Emitir("QOL_REST_UPDATED", true)
	cadaMinuto()
end

Ca.MientrasOn({ "boostedRest" }, "UNIT_AURA", function(_, u) if u == "player" then Ex.RevisarDescanso(false) end end)
Ca.MientrasOn({ "boostedRest" }, "BAG_UPDATE_COOLDOWN", function() Ex.RevisarDescanso(false) end)
Ca.MientrasOn({ "boostedRest" }, "BAG_UPDATE_DELAYED", function() Ex.RevisarDescanso(false) end)
N.AlConectar(function() if descansoActivo() then Ex.RevisarDescanso(true) end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" then rayaPronto() Ex.RevisarDescanso(true) avisar() return end
	if ruta == "qol.xpTargetMark" then rayaPronto() end
	if ruta == "qol.boostedRest" then Ex.RevisarDescanso(true) end
	if ruta == "qol.xpTracker" then avisar() end
end)
