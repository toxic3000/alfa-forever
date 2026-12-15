-- Alfa - Comodidades: las misiones con tiempo (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Mientras corre el reloj de una misión de tu registro:
--   * qol.questTimerAlerts (de fábrica, sí): una línea en el chat y un sonido
--     al pasar los 5 minutos que quedan, al pasar el minuto y si se acaba el
--     tiempo («… falló: se acabó el tiempo. Abandónala en tu registro y tómala
--     otra vez.»);
--   * cada segundo avisa «QUEST_TIMER» (la flecha pinta su cuenta con
--     Arrow.TextoTiempo; el rastreador de Rutas también lo escucha).
-- El reloj es el del juego (GetQuestTimers, o C_QuestLog.GetTimeAllowed: lo
-- permitido menos lo que llevas). Si el juego no dice nada pero la misión tiene
-- límite en los datos de Alfa (AlfaDatos.Mision(q).limite, en segundos), cuenta
-- desde que la tomaste: AlfaCharDB.timedAccepts[q] = { at = hora del servidor,
-- limit = segundos } (lo de siempre, sobrevive a un /reload). Lo de los datos
-- que se pasó GRACIA segundos sin que la misión fallara ni se fuera se borra
-- sin decir nada (el dato estaba mal).
-- La hora en que termina se fija la primera vez y solo puede adelantarse: un
-- juego que deja quieto lo transcurrido entre lecturas no la estira.
-- Un solo reloj de un segundo, y solo mientras corre alguno. Lo que dice al
-- tomar una misión con tiempo es de Misiones.lua (no se repite aquí).
-- 1.7.9 (mejora 33): el registro lo lee una vez por ráfaga el Diario del núcleo (N.AlDiario, N.DiarioMisiones):
-- aquí solo se pregunta el tiempo de las misiones que él ya leyó (más las que corren y la recién tomada). Sin el
-- Diario, como antes (QUEST_LOG_UPDATE y el registro entero). Tm.Leer() a secas (al entrar, el banco) lee el
-- registro entero: es el respaldo.
--
--   Tm.Queda(q) -> segundos | nil     Tm.Primera() -> q | nil   (la que acaba antes)
--   Tm.Reloj(seg) -> "8:42" | "1:02:03"
--   Tm.Leer(sinCuenta, conDiario)     lee el registro otra vez (eventos y el banco); conDiario: solo las
--                                     misiones que el Diario ya leyó (1.7.9)
--   AlfaComodidades.TiempoMision(q), AlfaComodidades.MisionConPrisa()

local ADDON, M = ...
local N, L = M.N, M.L
local Md = M.MisionesDatos

local type, pairs, ipairs, pcall, rawget, tonumber, next, select, format = type, pairs, ipairs, pcall, rawget, tonumber, next, select, string.format
local floor = math.floor

local Tm = {}
M.MisionesTiempo = Tm

Tm.AVISOS = { 300, 60 }
Tm.GRACIA = 30
Tm.CADA_LECTURA = 5

local fin = {}     -- q -> GetTime() en que termina
local antes = {}   -- q -> segundos que quedaban en el último segundo
local lectura = {} -- q -> segundos que quedan (la última lectura)
local leidoEn
local corriendo = false

local function ahora() return GetTime and GetTime() or 0 end
local function servidor() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

local function legible(v)
	if v == nil or (N.Secreto and N.Secreto(v)) then return nil end
	return v
end

local function QL() return rawget(_G, "C_QuestLog") end

local function fallida(q)
	local Q = QL()
	if not (Q and Q.IsFailed) then return nil end
	local ok, si = pcall(Q.IsFailed, q)
	if not ok then return nil end
	return legible(si) == true
end

local function enMision(q)
	local Cl = N.Cliente
	return Cl and Cl.EnMision and Cl.EnMision(q) and true or false
end

function Tm.Reloj(seg)
	seg = floor((seg or 0) + 0.5)
	if seg >= 3600 then return format("%d:%02d:%02d", floor(seg / 3600), floor(seg / 60) % 60, seg % 60) end
	return format("%d:%02d", floor(seg / 60), seg % 60)
end

function Tm.Queda(q)
	local f = q and fin[q]
	if not f then return nil end
	local r = f - ahora()
	return r > 0 and r or 0
end

function Tm.Primera()
	local mejor, cuando
	for q, f in pairs(fin) do
		if not cuando or f < cuando then mejor, cuando = q, f end
	end
	return mejor
end

---------------------------------------------------------------------------
-- Lo tomado con límite (de los datos de Alfa)
---------------------------------------------------------------------------
local function tomadas()
	local s = rawget(_G, "AlfaCharDB")
	if type(s) ~= "table" then
		s = {}
		AlfaCharDB = s
	end
	if type(s.timedAccepts) ~= "table" then s.timedAccepts = {} end
	return s.timedAccepts
end

local function limiteDe(q)
	local Q = QL()
	if Q and Q.GetTimeAllowed then
		local ok, total = pcall(Q.GetTimeAllowed, q)
		total = ok and tonumber(legible(total)) or nil
		if total and total > 0 then return total end
	end
	local d = rawget(_G, "AlfaDatos")
	if type(d) == "table" and d.Listo and d.Listo() and d.Mision then
		local ok, m = pcall(d.Mision, q)
		local l = ok and type(m) == "table" and tonumber(m.limite) or nil
		if l and l > 0 then return l end
	end
	return nil
end

---------------------------------------------------------------------------
-- Leer los relojes
---------------------------------------------------------------------------
local function delJuego(out, conDiario)
	for q in pairs(out) do out[q] = nil end
	local Q = QL()
	if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then return out end
	local GT, GI = rawget(_G, "GetQuestTimers"), rawget(_G, "GetQuestIndexForTimer")
	if type(GT) == "function" and type(GI) == "function" then
		local n = select("#", GT())
		for i = 1, n do
			local queda = tonumber(legible((select(i, GT()))))
			local ok, info = pcall(Q.GetInfo, GI(i))
			local q = ok and type(info) == "table" and tonumber(legible(info.questID)) or nil
			if q and q > 0 and queda then out[q] = queda > 0 and queda or 0 end
		end
	end
	if Q.GetTimeAllowed then
		local function tiempoDe(q)
			if not (q and q > 0) or out[q] ~= nil then return end
			local okT, total, lleva = pcall(Q.GetTimeAllowed, q)
			total, lleva = okT and tonumber(legible(total)) or nil, okT and tonumber(legible(lleva)) or 0
			if total and total > 0 then
				local queda = total - (lleva or 0)
				out[q] = queda > 0 and queda or 0
			end
		end
		-- 1.7.9 (33): lo que el Diario ya leyó en esta ráfaga; las que corren y la recién tomada, también
		-- (el Diario las lee 0,2 s después). Sin él, el registro entero.
		local lista = conDiario and N.DiarioMisiones and N.DiarioMisiones(true)
		if type(lista) == "table" then
			for _, q in ipairs(lista) do tiempoDe(q) end
			for q in pairs(fin) do tiempoDe(q) end
			tiempoDe(Tm.recien)
		else
			local ok, n = pcall(Q.GetNumQuestLogEntries)
			for i = 1, ok and tonumber(legible(n)) or 0 do
				local okI, info = pcall(Q.GetInfo, i)
				local q = okI and type(info) == "table" and not info.isHeader and tonumber(legible(info.questID)) or nil
				tiempoDe(q)
			end
		end
	end
	for q in pairs(out) do
		if fallida(q) then out[q] = nil end
	end
	return out
end

local function deLosDatos()
	local lista, t = tomadas(), servidor()
	for q, r in pairs(lista) do
		local queda = type(r) == "table" and type(r.at) == "number" and type(r.limit) == "number" and r.limit - (t - r.at) or nil
		if not queda or (not enMision(q) and t - r.at > 5) or fallida(q) or queda < -Tm.GRACIA then
			lista[q] = nil
		elseif lectura[q] == nil and enMision(q) then
			lectura[q] = queda > 0 and queda or 0
		end
	end
end

local function titulo(q)
	local Cl = N.Cliente
	local t = Cl and Cl.TituloMision and Cl.TituloMision(q)
	return "«" .. (type(t) == "string" and t or format(L["Misión n.º %d"], q)) .. "»"
end

local function avisar(texto)
	if N.Ajuste("qol.questTimerAlerts") == false then return end
	N.Imprimir(texto)
	if N.SonarId then N.SonarId("RAID_WARNING", 8959, "tiempo", 1) end
end

local function cada()
	if not leidoEn or ahora() - leidoEn >= Tm.CADA_LECTURA then Tm.Leer(true, true) end
	if not next(fin) then
		N.Quitar("comodidades.tiempoMision")
		corriendo = false
		N.Emitir("QUEST_TIMER") -- la última cuenta se va de la flecha
		return
	end
	for q in pairs(fin) do
		local queda = Tm.Queda(q)
		local eran = antes[q]
		if eran then
			for _, marca in ipairs(Tm.AVISOS) do
				if eran > marca and queda <= marca then
					if marca >= 120 then avisar(format(L["%s: te quedan %d minutos"], titulo(q), floor(marca / 60)))
					else avisar(format(L["%s: te queda 1 minuto"], titulo(q))) end
				end
			end
		end
		antes[q] = queda
	end
	N.Emitir("QUEST_TIMER")
end

-- sinCuenta: solo leer (el reloj ya va a contar); conDiario: lo que el Diario ya leyó (1.7.9, 33)
function Tm.Leer(sinCuenta, conDiario)
	if not Md.Manda() then
		if next(fin) then fin, antes = {}, {} end
		return
	end
	local habia = next(fin) ~= nil
	leidoEn = ahora()
	delJuego(lectura, conDiario)
	deLosDatos()
	for q in pairs(fin) do
		if not lectura[q] then
			-- se acabó: la entregaste o la dejaste (nada que decir), o falló
			local f = fallida(q)
			if f == nil and fin[q] <= leidoEn then f = enMision(q) end
			if f then avisar(format(L["%s falló: se acabó el tiempo. Abandónala en tu registro y tómala otra vez."], titulo(q))) end
			fin[q], antes[q] = nil, nil
		end
	end
	for q, queda in pairs(lectura) do
		local f = leidoEn + queda
		if not fin[q] or f < fin[q] then fin[q] = f end
	end
	if next(fin) and not corriendo then
		corriendo = true
		N.Cada("comodidades.tiempoMision", 1, cada)
	end
	if not sinCuenta and (habia or next(fin)) then cada() end
end

N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local q = tonumber(legible(b)) or tonumber(legible(a))
	if q and q > 0 then
		Tm.recien = q
		fin[q], antes[q] = nil, nil
		local l = Md.Manda() and limiteDe(q)
		tomadas()[q] = l and { at = servidor(), limit = l } or nil
	end
	Tm.Leer(nil, true)
end)
-- 1.7.9 (33): con el Diario, solo cuando el registro de verdad cambió (él ya lo leyó una vez por ráfaga).
if N.AlDiario then
	N.AlDiario("comodidades.tiempoMision", function() Tm.Leer(nil, true) end)
	N.Evento("PLAYER_ENTERING_WORLD", function() Tm.Leer() end)
else
	for _, ev in ipairs({ "QUEST_LOG_UPDATE", "QUEST_REMOVED", "PLAYER_ENTERING_WORLD" }) do
		N.Evento(ev, function() Tm.Leer() end)
	end
end

local API = rawget(_G, "AlfaComodidades")
if type(API) == "table" then
	API.TiempoMision = Tm.Queda
	API.MisionConPrisa = Tm.Primera
end
