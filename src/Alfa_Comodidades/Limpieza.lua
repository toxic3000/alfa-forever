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
--   Li.Caducar() -> true si la borró           Li.AvisarAntes() -> true si avisó
--
-- 1.8.2 (34): un aviso, una vez, en los últimos Li.AVISO_DIAS días de la copia (solo si guarda algo que
-- «/alfa limpieza volver» regresa: lo de la cuenta o de un personaje). La copia de Toxic pesaba 182 KB de sus 777, y
-- se iba sin decir nada. Se queda en 14 días (no 30): lleva nombres de otros jugadores y pesa en cada carga.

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
Li.AVISO_DIAS = 3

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

-- 1.9.1 (23): mientras vence, la copia se guarda comprimida (N.Empacar: r.z) y se abre cuando hace falta: al «volver», al
-- avisar o si algo más se va a copiar. Lo que ya estaba en la copia manda sobre lo que se copie después, como siempre.
local PARTES = { "cuenta", "pj", "nucleo" }
function Li.Abrir(r)
	if type(r) ~= "table" or r.z == nil then return r end
	local dentro = N.Desempacar and N.Desempacar(r.z)
	if not dentro then return r end -- (no se pudo: se deja como está)
	for _, k in ipairs(PARTES) do
		local vieja, nueva = dentro[k], r[k]
		if type(vieja) == "table" then
			for a, v in pairs(type(nueva) == "table" and nueva or {}) do if vieja[a] == nil then vieja[a] = v end end
			r[k] = vieja
		end
	end
	r.z = nil
	return r
end
function Li.Cerrar()
	local r = archivo().limpieza
	if type(r) ~= "table" or not N.Empacar then return false end
	local algo = false
	for _, k in ipairs(PARTES) do if type(r[k]) == "table" and next(r[k]) ~= nil then algo = true end end
	if not algo then return false end -- (nada, o ya comprimida)
	if r.z ~= nil then
		Li.Abrir(r)
		if r.z ~= nil then return false end
	end
	local z = N.Empacar({ cuenta = r.cuenta, pj = r.pj, nucleo = r.nucleo })
	if not z then return false end
	r.z, r.cuenta, r.pj, r.nucleo = z, nil, nil, nil
	return true
end
if N.AlFinal then N.AlFinal(function() pcall(Li.Cerrar) end) end

function Li.Respaldo()
	local r = archivo().limpieza
	return type(r) == "table" and Li.Abrir(r) or nil
end

local function respaldo()
	local db = archivo()
	local r = db.limpieza
	if type(r) ~= "table" then
		local t = ahora()
		r = { t = t, hasta = t + Li.DIAS * 86400, v = "1.5.6", cuenta = {}, pj = {} }
		db.limpieza = r
	end
	Li.Abrir(r)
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

-- 1.8.2 (34): ¿guarda la copia algo que «volver» regresa? (lo de la mudanza de Lya o de la manada, no: eso ya no lo
-- lee nadie y solo se guardó por si acaso)
local function conAlgo(t) return type(t) == "table" and next(t) ~= nil end
function Li.HayQueVolver()
	local r = Li.Respaldo()
	if not r then return false end
	if conAlgo(r.cuenta) then return true end
	for _, mio in pairs(type(r.pj) == "table" and r.pj or {}) do
		if conAlgo(mio) then return true end
	end
	return false
end

local function fecha(t) return date and date("%d/%m/%Y", tonumber(t) or 0) or "?" end

-- 1.8.2 (34): antes de borrarla, una vez, se dice (y hasta ese día, «volver» la regresa).
function Li.AvisarAntes()
	local r = archivo().limpieza
	r = type(r) == "table" and r or nil
	local hasta = r and tonumber(r.hasta) or 0
	if not r or r.avisado or hasta <= 0 or hasta - ahora() > Li.AVISO_DIAS * 86400 or not Li.HayQueVolver() then return false end
	r.avisado = true
	local K = N.Kit
	local texto = format(L["El %s Alfa borra la copia de los datos viejos que quitó de tus archivos. Si los quieres de vuelta, escribe /alfa limpieza volver antes de ese día."], fecha(hasta))
	if K and type(K.Aviso) == "function" then
		K.Aviso({ id = "comodidades.limpieza", titulo = L["Una copia que se va"], texto = texto, icono = "ic-alerta",
			tono = "aviso", prioridad = "util", lya = false, sirve = math.max(60, hasta - ahora()),
			acciones = { { texto = L["Regresarlos"], alClic = function()
				if (Li.Volver() or 0) > 0 then N.Imprimir(L["Listo: volvió lo que Alfa había limpiado de tus archivos."]) end
			end } } })
	else
		N.Imprimir(texto)
	end
	return true
end

N.Migracion(11, function(db)
	Li.Cuenta(db)
	Li.Personaje()
end)
N.AlConectar(function()
	N.LlamarProtegido(Li.Personaje)
	N.LlamarProtegido(Li.Caducar)
	N.LlamarProtegido(Li.AvisarAntes)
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
			fecha(r.hasta)))
	else
		N.Imprimir(L["No hay nada que volver: no queda respaldo de la limpieza."])
	end
end, L["Datos viejos que Alfa quitó de tus archivos (y cómo regresarlos)"], true)
