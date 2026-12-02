-- Alfa - Comodidades: fuera lo que ya nadie lee, con respaldo antes (1.5.6, L7). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.5.0 Alfa corría sobre otro motor, que guardaba en tus archivos
-- cosas que el Alfa de hoy ya no lee (se comprobó con una búsqueda en todo el
-- código: ninguna de estas claves tiene quien la lea ni la escriba):
--   * de la cuenta (AlfaDB): «update» (con «probed»: nombres de OTROS
--     jugadores con su fecha, 144 en la cuenta de Toxic), «names» (los nombres
--     de PNJ de aquel motor, ~26 KB), «gearScales», «gearScaleSeq», «transit»,
--     «instanceHint», «lineStyleKept», «instances»;
--   * de cada personaje (AlfaCharDB): «stepKeys» (~30 KB), «shapes»,
--     «ownShapes», «shapeVersions», «closedTabs», «gone», «guideEnds»,
--     «guideEndsV», «instanceRuns», «dungeonPickup», «dungeonToastSeen»,
--     «pickupOffer», «classToastSeen», «added», «trainDueShown»,
--     «classTrainVisit», «classTrainLevel», «passedBefore», «activeTab»
--     (~45 KB por personaje).
-- NO se tocan las que el Alfa de hoy sí lee aunque vengan de antes
-- («skippedQuests» y «pinnedQuests» las hereda la guía, «skipped», «when»,
-- «manual», «flags», «pins», «tabs», «guide», «qol», «flightTimes»...).
--
-- Migración 11 (decisión de Toxic: sí, con respaldo antes): lo de la cuenta,
-- una vez. Lo de cada personaje, la primera vez que entra con la 1.5.6
-- (AlfaCharDB.alfaLimpio = 1; los demás personajes no se cargan hasta que
-- entras con ellos). Antes de borrar, una copia va a AlfaRespaldosDB.limpieza
-- (el archivo de los respaldos de Alfa) y se guarda 14 días: con
-- «/alfa limpieza volver» regresa todo. A los 14 días la copia se borra
-- sola (lleva nombres de otros jugadores: no deben quedarse para siempre). Un
-- respaldo nunca va en un reporte (/alfa reportar no lo lee).
--
--   Li.Cuenta(db) -> cuántas claves quitó      Li.Personaje() -> cuántas quitó
--   Li.Volver() -> cuántas regresó             Li.Respaldo() -> la copia | nil

local ADDON, M = ...
local N, L = M.N, M.L

local type, pairs, ipairs, rawget, time, format = type, pairs, ipairs, rawget, time, string.format

local Li = {}
M.Limpieza = Li

Li.CUENTA = { "update", "names", "gearScales", "gearScaleSeq", "transit", "instanceHint", "lineStyleKept", "instances" }
Li.PERSONAJE = { "stepKeys", "shapes", "ownShapes", "shapeVersions", "closedTabs", "gone", "guideEnds", "guideEndsV",
	"instanceRuns", "dungeonPickup", "dungeonToastSeen", "pickupOffer", "classToastSeen", "added", "trainDueShown",
	"classTrainVisit", "classTrainLevel", "passedBefore", "activeTab" }
Li.DIAS = 14

local function ahora() return type(time) == "function" and time() or 0 end

local function copia(v)
	if type(v) ~= "table" then return v end
	if type(N.CopiarTabla) == "function" then return N.CopiarTabla(v) end
	local out = {}
	for k, x in pairs(v) do out[k] = copia(x) end
	return out
end

-- El lugar del respaldo: AlfaRespaldosDB.limpieza (Alfa_Nucleo/Respaldos.lua: N.ArchivoRespaldos).
local function archivo()
	local db = type(N.ArchivoRespaldos) == "function" and N.ArchivoRespaldos() or rawget(_G, "AlfaRespaldosDB")
	if type(db) ~= "table" then
		db = {}
		AlfaRespaldosDB = db
	end
	return db
end

function Li.Respaldo()
	local r = archivo().limpieza
	return type(r) == "table" and r or nil
end

local function respaldo()
	local db = archivo()
	local r = db.limpieza
	if type(r) ~= "table" then
		local t = ahora()
		r = { t = t, hasta = t + Li.DIAS * 86400, v = "1.5.6", cuenta = {}, pj = {} }
		db.limpieza = r
	end
	r.cuenta = type(r.cuenta) == "table" and r.cuenta or {}
	r.pj = type(r.pj) == "table" and r.pj or {}
	return r
end

local function quien()
	local n = UnitName and UnitName("player")
	n = type(n) == "string" and not N.Secreto(n) and n or "?"
	local reino = N.Reino and N.Reino() or nil
	return n .. "-" .. (type(reino) == "string" and reino or "")
end

-- Lo de la cuenta (la migración 11). db: AlfaDB.
function Li.Cuenta(db)
	if type(db) ~= "table" then return 0 end
	local hay = false
	for _, k in ipairs(Li.CUENTA) do if db[k] ~= nil then hay = true break end end
	if not hay then return 0 end
	local r = respaldo()
	local n = 0
	for _, k in ipairs(Li.CUENTA) do
		if db[k] ~= nil then
			if r.cuenta[k] == nil then r.cuenta[k] = copia(db[k]) end
			db[k] = nil
			n = n + 1
		end
	end
	return n
end

-- Lo del personaje con el que entraste (una vez por personaje).
function Li.Personaje()
	local s = rawget(_G, "AlfaCharDB")
	if type(s) ~= "table" or s.alfaLimpio == 1 then return 0 end
	local hay = false
	for _, k in ipairs(Li.PERSONAJE) do if s[k] ~= nil then hay = true break end end
	local n = 0
	if hay then
		local r = respaldo()
		local yo = quien()
		local mio = type(r.pj[yo]) == "table" and r.pj[yo] or {}
		r.pj[yo] = mio
		for _, k in ipairs(Li.PERSONAJE) do
			if s[k] ~= nil then
				if mio[k] == nil then mio[k] = copia(s[k]) end
				s[k] = nil
				n = n + 1
			end
		end
	end
	s.alfaLimpio = 1
	return n
end

-- «/alfa limpieza volver»: todo regresa (lo de la cuenta y lo de este personaje).
function Li.Volver()
	local r = Li.Respaldo()
	if not r then return 0 end
	local n = 0
	local db = N.BaseAjustes and N.BaseAjustes()
	if type(db) == "table" then
		for k, v in pairs(type(r.cuenta) == "table" and r.cuenta or {}) do
			if db[k] == nil then db[k] = copia(v) n = n + 1 end
		end
	end
	local s = rawget(_G, "AlfaCharDB")
	local mio = type(r.pj) == "table" and r.pj[quien()]
	if type(s) == "table" and type(mio) == "table" then
		for k, v in pairs(mio) do
			if s[k] == nil then s[k] = copia(v) n = n + 1 end
		end
	end
	return n
end

-- A los 14 días la copia se va (lleva nombres de otros jugadores).
function Li.Caducar()
	local db = archivo()
	local r = db.limpieza
	if type(r) == "table" and (tonumber(r.hasta) or 0) > 0 and ahora() > tonumber(r.hasta) then
		db.limpieza = nil
		return true
	end
	return false
end

N.Migracion(11, function(db)
	Li.Cuenta(db)
	Li.Personaje()
end)
N.AlConectar(function()
	N.LlamarProtegido(Li.Personaje)
	N.LlamarProtegido(Li.Caducar)
end)

N.Comando("limpieza", function(arg)
	arg = type(arg) == "string" and arg:lower():match("^%s*(.-)%s*$") or ""
	if arg == "volver" or arg == "undo" then
		local n = Li.Volver()
		if n > 0 then
			N.Imprimir(L["Listo: volvió lo que Alfa había limpiado de tus archivos."])
		else
			N.Imprimir(L["No hay nada que volver: no queda respaldo de la limpieza."])
		end
		return
	end
	local r = Li.Respaldo()
	if r then
		N.Imprimir(format(L["Alfa quitó de tus archivos datos viejos que ya nadie leía. Hay respaldo hasta el %s: /alfa limpieza volver los regresa."],
			date and date("%d/%m/%Y", tonumber(r.hasta) or 0) or "?"))
	else
		N.Imprimir(L["No hay nada que volver: no queda respaldo de la limpieza."])
	end
end, L["Datos viejos que Alfa quitó de tus archivos (y cómo regresarlos)"], true)
