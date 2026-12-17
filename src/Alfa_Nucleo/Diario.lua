-- Alfa - Núcleo: un solo oído del registro de misiones (1.4.9, mejora O8).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- QUEST_LOG_UPDATE llega en ráfagas (cada botín, cada objetivo, cada misión
-- que se abre o se cierra) y una veintena de oyentes de Alfa releían el
-- registro cada vez. Ahora lo lee UNA función, una vez por ráfaga, y solo
-- avisa si de verdad cambió algo (qué misiones hay, cuáles están listas o
-- fallidas, cuánto avance llevan y qué objetivos están terminados).
--
--   N.AlDiario(clave, fn)   fn(gen, firma) cada vez que el registro cambia
--                           (otra con la misma clave reemplaza a la anterior)
--   N.QuitarDiario(clave)
--   N.Diario() -> gen, firma (gen sube con cada cambio; firma = texto corto)
--   N.RevisarDiario()       lee ya (para el banco y para quien acaba de cambiar algo)
-- 1.7.9 (mejora 33): lo leído se comparte, para que nadie más recorra el registro en la misma ráfaga:
--   N.DiarioMisiones(conOcultas) -> { q, ... } | nil   las misiones de la última lectura, en su orden (sin
--                           encabezados; sin las ocultas salvo conOcultas). nil: aún no se ha leído. Solo leer.
--   N.DiarioEstado(q) -> "listo:avance:hechos" | nil   su parte de la firma (cambia si cambió algo de ella)
-- 1.8.0: N.DiarioMarca() -> número que sube con cada aviso del registro (antes de leer): lo guardado
--   de antes de otra marca ya es viejo.
-- Un error en un oyente se anota (N.AnotarError) y no corta a los demás.

local _, N = ...

local type, pairs, ipairs, pcall, tostring = type, pairs, ipairs, pcall, tostring
local concat = table.concat

local oyentes, orden = {}, {}
local gen, firma = 0, ""
-- 1.7.9 (33): lo de la última lectura (todas = sin encabezados; visibles = también sin las ocultas)
local todas, visibles, estados

local function secreto(v) return issecretvalue and issecretvalue(v) or false end

local function leerFirma()
	local C = rawget(_G, "C_QuestLog")
	if type(C) ~= "table" or type(C.GetNumQuestLogEntries) ~= "function" or type(C.GetInfo) ~= "function" then return "" end
	local ok, n = pcall(C.GetNumQuestLogEntries)
	if not ok or type(n) ~= "number" then return "" end
	local partes = {}
	local lt, lv, es = {}, {}, {}
	for i = 1, n do
		local ok2, info = pcall(C.GetInfo, i)
		if ok2 and type(info) == "table" and not info.isHeader and type(info.questID) == "number" then
			local q = info.questID
			local okL, completa = false, nil
			if type(C.IsComplete) == "function" then okL, completa = pcall(C.IsComplete, q) end
			local listo = (okL and completa == true) and 1 or 0
			-- 1.5.1: fallida (escolta perdida, tiempo acabado) también cambia la firma:
			-- sin esto nadie se enteraba (el número de avance no se mueve al fallar).
			if listo == 0 and type(C.IsFailed) == "function" then
				local okF, fallo = pcall(C.IsFailed, q)
				if okF and not (issecretvalue and issecretvalue(fallo)) and fallo == true then listo = 2 end
			end
			local avance, hechos = 0, 0
			if type(C.GetQuestObjectives) == "function" then
				local ok3, obj = pcall(C.GetQuestObjectives, q)
				if ok3 and type(obj) == "table" then
					for k, o in ipairs(obj) do
						local f = o and o.numFulfilled
						if type(f) == "number" and not (issecretvalue and issecretvalue(f)) then avance = avance + f end
						-- 1.4.9: también si cada objetivo está terminado (cambia sin mover el número)
						local fin = o and o.finished
						if fin ~= nil and not (issecretvalue and issecretvalue(fin)) and fin == true and k <= 30 then
							hechos = hechos + 2 ^ (k - 1)
						end
					end
				end
			end
			local e = listo .. ":" .. avance .. ":" .. hechos
			partes[#partes + 1] = q .. ":" .. e
			if not es[q] then
				lt[#lt + 1] = q
				local oculta = info.isHidden
				if secreto(oculta) or oculta ~= true then lv[#lv + 1] = q end
			end
			es[q] = e
		end
	end
	todas, visibles, estados = lt, lv, es
	return concat(partes, ",")
end

function N.DiarioMisiones(conOcultas)
	if conOcultas then return todas end
	return visibles
end
function N.DiarioEstado(q) return estados and estados[q] or nil end

-- 1.8.0: cuántos avisos del registro han llegado (sube con cada uno, antes de leer):
-- quien guarde algo del registro lo da por viejo si la marca cambió (Rutas/Cerrar.lua).
local marca = 0
function N.DiarioMarca() return marca end

function N.RevisarDiario()
	marca = marca + 1
	local nueva = leerFirma()
	if nueva == firma then return false end
	firma = nueva
	gen = gen + 1
	for _, clave in ipairs(orden) do
		local fn = oyentes[clave]
		if fn then
			local ok, err = pcall(fn, gen, firma)
			if not ok and N.AnotarError then N.AnotarError("Diario (" .. tostring(clave) .. "): " .. tostring(err)) end
		end
	end
	return true
end

function N.Diario() return gen, firma end

function N.AlDiario(clave, fn)
	if type(clave) ~= "string" or type(fn) ~= "function" then return end
	if not oyentes[clave] then orden[#orden + 1] = clave end
	oyentes[clave] = fn
end

function N.QuitarDiario(clave)
	if not oyentes[clave] then return end
	oyentes[clave] = nil
	for i = #orden, 1, -1 do if orden[i] == clave then table.remove(orden, i) end end
end

-- 1.4.9 (O7): lo primero que se entera es el reloj (Reloj.lua): olvida las
-- lecturas compartidas de la guía antes de que los demás pregunten.
if N.Reloj and type(N.Reloj.AlDiario) == "function" then N.AlDiario("nucleo.olvidar", N.Reloj.AlDiario) end

local function ponerOido()
	local alCambiar = function()
		marca = marca + 1
		N.UnaSiNo("nucleo.diario", 0.2, N.RevisarDiario)
	end
	for _, ev in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_ENTERING_WORLD" }) do
		if N.Evento then N.Evento(ev, alCambiar) end
	end
end
ponerOido()

---------------------------------------------------------------------------
-- 1.5.0: el título de una misión, para todo Alfa (nunca su número a la vista)
--
--   N.TituloMision(q, respaldo) -> título, true | respaldo, false
--       del juego (C_QuestLog) o de lo aprendido (AlfaDatos.Nombre). Sin él todavía, se
--       le pide al juego UNA vez (RequestLoadQuestByID) y vuelve el respaldo (de fábrica
--       «Una misión»): nunca «Misión 884».
--   ALFA_TITULO_MISION(q)  (N.Escuchar) cuando llega el título de una que se pidió:
--       quien la pintó con el respaldo se rehace.
---------------------------------------------------------------------------
local pedidas = {}
local function textos() return (N.Kit and N.Kit.L) or (N.Textos and N.Textos(N.EN)) or {} end

function N.TituloMision(q, respaldo)
	q = tonumber(q)
	local C = N.Cliente
	if q then
		local t = C and C.TituloMision and C.TituloMision(q)
		if type(t) == "string" and t ~= "" then return t, true end
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) == "table" and type(AD.Nombre) == "function" then
			local ok, n = pcall(AD.Nombre, "mision", q)
			if ok and N.Texto(n) then return n, true end
		end
		if not pedidas[q] and C and C.PedirMision then
			pedidas[q] = true
			C.PedirMision(q)
		end
	end
	if respaldo == nil then respaldo = textos()["Una misión"] end
	return respaldo, false
end

if N.Evento then
	N.Evento("QUEST_DATA_LOAD_RESULT", function(_, q, bien)
		-- (un id secreto da nil, nunca el secreto: nada de «… or tonumber(q)»)
		if N.LeerNumero then q = N.LeerNumero(q) else q = tonumber(q) end
		if not (q and pedidas[q]) or bien == false then return end
		pedidas[q] = nil
		if N.Emitir then N.Emitir("ALFA_TITULO_MISION", q) end
	end)
end
