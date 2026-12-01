-- Alfa - Rutas: señalar los objetos de tus misiones (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «en algunas misiones tengo que darle clic a ciertas cosas
-- (unas cajas) y recuerdo que esos objetos brillaban; me gustaría que los
-- objetos de misión tengan un resplandor que indique que ese es el que le
-- debes dar clic». El destello de los objetos de misión lo dibuja el juego
-- (y puede apagarse con poca densidad de partículas); un addon no puede
-- pintar sobre los objetos del mundo. Lo que sí puede es prender la señal
-- del propio juego para lo que se toca: con SoftTargetInteract y
-- SoftTargetIconGameObject, el objeto con el que puedes interactuar frente a
-- ti lleva su ícono encima (y la tecla de interactuar lo toma).
--
-- Solo mientras haga falta: si una de tus misiones pide tocar objetos (un
-- objetivo de tipo «object» sin terminar) o tu paso de la guía es tomar o
-- usar algo. Al dejar de hacer falta, tus valores vuelven tal cual. Nunca:
-- en combate, mientras la pesca tiene puestas las suyas (Pesca.lua), ni si tú
-- cambiaste esas variables (entonces mandan las tuyas hasta el próximo /reload).
-- SoftTargetIconInteract no se toca: el juego la guarda en caché para las
-- placas de nombre y, cambiada desde un addon, las contaminaría en combate.
--
--   Sn.HaceFalta() -> bool, por qué ("mision" | "guia" | nil)
--   Sn.Revisar()   pone o devuelve según haga falta (fuera de combate)
--   Sn.Puesto() -> bool
-- Ajuste: rutas.senalarObjetos (de fábrica, prendido).

local ADDON, M = ...
local L, N = M.L, M.N
local Sn = {}
M.Senalar = Sn

local type, ipairs, pairs, pcall, tonumber, tostring = type, ipairs, pairs, pcall, tonumber, tostring

N.Fabrica(M.ID, { senalarObjetos = true })

-- Lo que Alfa pone mientras hace falta.
Sn.PONE = { SoftTargetInteract = "3", SoftTargetIconGameObject = "1" }

local escribiendo = false
local soltado = false -- el jugador cambió una de estas: no se vuelve a tocar en la sesión

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function leer(n)
	local f = (C_CVar and C_CVar.GetCVar) or rawget(_G, "GetCVar")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, n)
	if not ok or v == nil then return nil end
	return tostring(v)
end
local function poner(n, v)
	local f = (C_CVar and C_CVar.SetCVar) or rawget(_G, "SetCVar")
	if type(f) ~= "function" then return false end
	escribiendo = true
	local ok = pcall(f, n, v)
	escribiendo = false
	return ok
end
local function igual(a, b)
	if a == b then return true end
	local x, y = tonumber(a), tonumber(b)
	return x ~= nil and y ~= nil and x == y
end

-- Lo guardado vive en la cuenta: si el juego se cierra con la señal puesta,
-- al volver se devuelve lo tuyo.
local function datos()
	local d = N.Datos(M.ID)
	d.senalar = type(d.senalar) == "table" and d.senalar or {}
	return d.senalar
end
function Sn.Puesto() return type(datos().antes) == "table" end

local function pescaLasTiene()
	local P = rawget(_G, "AlfaPesca")
	return type(P) == "table" and type(P.TocaVariables) == "function" and P.TocaVariables() and true or false
end

---------------------------------------------------------------------------
-- ¿Hace falta?
---------------------------------------------------------------------------

-- 1.5.1: ¿el objetivo k (de juntar) de la misión q sale sobre todo de un objeto del
-- mundo? (los datos de Alfa: su objeto y AlfaDatos.Fuentes(item).obj). Sin los datos
-- cargados, no (nunca se cargan aquí).
local function deObjetoDelMundo(q, k)
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Listo and D.Listo() and D.Mision and D.Fuentes) then return false end
	local ok, m = pcall(D.Mision, q)
	local lst = ok and type(m) == "table" and m.objetivos or nil
	if type(lst) ~= "table" then return false end
	local i = (k - 1) * 3 + 1
	if lst[i] ~= 2 or type(lst[i + 1]) ~= "number" then return false end
	local okF, f = pcall(D.Fuentes, lst[i + 1])
	if not (okF and type(f) == "table" and type(f.obj) == "table" and #f.obj > 0) then return false end
	local mejorObj, mejorPnj = 0, 0
	for _, s in ipairs(f.obj) do mejorObj = math.max(mejorObj, tonumber(s.pct) or 0) end
	for _, s in ipairs(f.pnj or {}) do mejorPnj = math.max(mejorPnj, tonumber(s.pct) or 0) end
	return #(f.pnj or {}) == 0 or mejorObj >= mejorPnj
end

local function objetivosDeObjeto()
	local QL = C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetQuestObjectives) then return false end
	local ok, n = pcall(QL.GetNumQuestLogEntries)
	if not ok then return false end
	for i = 1, tonumber(n) or 0 do
		local okI, info = pcall(QL.GetInfo, i)
		local qid = okI and type(info) == "table" and not info.isHeader and N.LeerNumero(info.questID, nil)
		if qid then
			local okO, objs = pcall(QL.GetQuestObjectives, qid)
			for k, o in ipairs(okO and type(objs) == "table" and objs or {}) do
				local tipo, hecho = N.Leer(o.type), N.Leer(o.finished)
				if tipo == "object" and hecho ~= true then return true end
				-- 1.5.1: juntar algo que sale de un objeto del mundo (cajas, plantas)
				if tipo == "item" and hecho ~= true and deObjetoDelMundo(qid, k) then return true end
			end
		end
	end
	return false
end

-- 1.5.0: la meta de ahora de la guía (AlfaGuia.Destino) va a un objeto del
-- mundo (un enemigo no: eso lo marca su placa de nombre).
local function pasoDeTomar()
	local G = M.Guia
	local ok, mapa, _, _, _, m = pcall(G.Destino)
	if not (ok and mapa and type(m) == "table") then return false end
	return m.objetoMundo ~= nil and not m.pnj
end

function Sn.HaceFalta()
	if N.Ajuste(M.ID .. ".senalarObjetos") == false then return false end
	if objetivosDeObjeto() then return true, "mision" end
	if pasoDeTomar() then return true, "guia" end
	return false
end

---------------------------------------------------------------------------
-- Poner y devolver
---------------------------------------------------------------------------
local function devolver()
	local d = datos()
	local antes = d.antes
	if type(antes) ~= "table" then return end
	for n, v in pairs(antes) do
		-- Solo si sigue como la dejó Alfa (si la cambiaste, se queda la tuya).
		if igual(leer(n), Sn.PONE[n]) then poner(n, v) end
	end
	d.antes = nil
end

local function ponerSenal()
	local d = datos()
	if type(d.antes) == "table" then return end
	local antes = {}
	for n in pairs(Sn.PONE) do
		local v = leer(n)
		if v == nil then return end -- (un cliente sin estas variables: nada)
		antes[n] = v
	end
	d.antes = antes
	for n, v in pairs(Sn.PONE) do
		if not igual(leer(n), v) then poner(n, v) end
	end
end

function Sn.Revisar()
	if enCombate() or soltado then return end
	if pescaLasTiene() then return end
	if Sn.HaceFalta() then ponerSenal() else devolver() end
end

local function pronto() if N.Una then N.Una("rutas.senalar", 0.5, Sn.Revisar) else Sn.Revisar() end end

-- 1.4.9 (O29): el registro de misiones por N.AlDiario (una vez por ráfaga y solo si cambió:
-- aceptar, quitar y entregar también lo cambian); lo demás, por su evento.
M.AlDiario("senalar", pronto)
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do

	N.Evento(ev, pronto)
end
if N.Escuchar then
	N.Escuchar("WAYPOINT_CHANGED", pronto)
	N.Escuchar("SETTING_CHANGED", function(ruta) if ruta == M.ID .. ".senalarObjetos" or ruta == M.ID or ruta == "" then pronto() end end)
end

-- Si tú cambias una de estas (Opciones del juego, otro addon), manda la tuya.
N.Evento("CVAR_UPDATE", function(_, nombre)
	if escribiendo or type(nombre) ~= "string" or not Sn.Puesto() then return end
	for n in pairs(Sn.PONE) do
		if n:lower() == nombre:lower() then
			-- (la pesca escribe las suyas: eso no es tuyo)
			if pescaLasTiene() then return end
			soltado = true
			datos().antes = nil
			return
		end
	end
end)

-- Al salir del juego, lo tuyo de vuelta.
N.Evento("PLAYER_LOGOUT", function() if not enCombate() then devolver() end end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.SenalarObjetos = function() return Sn.HaceFalta() end
