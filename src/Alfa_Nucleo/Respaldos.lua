-- Alfa - Núcleo: respaldos automáticos de tus ajustes (1.2.9). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- Una copia de los ajustes de la cuenta (AlfaDB.settings) y de lo que los
-- módulos anotan como suyo (los perfiles de Alfa_Bienvenida) cada semana y
-- antes de cualquier migración. Se guardan los últimos 3, con su fecha y su
-- versión, en AlfaNucleoDB.respaldos: otro archivo que el de los ajustes,
-- así un AlfaDB dañado o vacío no se lleva sus respaldos.
--
-- Al entrar, antes de las migraciones, se revisa si los ajustes llegaron
-- vacíos cuando el último respaldo tenía muchos (el archivo se dañó o se
-- borró): N.AjustesDanados() lo dice y el mensaje ALFA_AJUSTES_DANADOS avisa
-- (Alfa_Bienvenida ofrece restaurar). Mientras tanto no se respalda encima.
--
--   N.Respaldar(motivo) -> ok, respaldo    motivo: "semanal" | "migracion" | "manual"
--   N.Respaldos() -> { { t, cuando, v, motivo, n, ajustes, extras }, ... } el más nuevo al final
--   N.RestaurarRespaldo(i) -> ok           pone los ajustes de ese respaldo
--   N.RespaldoExtra(clave, leer, poner)    algo más que va en cada respaldo:
--                                          leer() -> tabla, poner(tabla) al restaurar
--   N.AjustesDanados() -> respaldo | nil
--   N.EsquemaDeRespaldo(r) -> n            1.3.1: el número de migración de sus ajustes
--
-- 1.3.1: cada respaldo lleva el número de la última migración (esquema); al
-- restaurar uno de antes, sus ajustes se mudan con las migraciones que le
-- faltan (N.MigrarDesde), como se mudó la cuenta.
--
-- 1.4.9:
--   R8  los respaldos viven en su propio archivo (AlfaRespaldosDB, otro
--       SavedVariables de Alfa_Nucleo): un AlfaNucleoDB dañado ya no se los
--       lleva. Los de antes se mudan solos la primera vez. Además se guarda una
--       copia de lo valioso de N.Datos (lo que anotas tú: candados, lugares de
--       las ventanas, tu ficha, tus récords de pesca...): N.Valioso(id).
--   R9  la huella de los datos: al salir se anota cuánto tiene cada parte de
--       AlfaNucleoDB; si al entrar llega vacío (o casi) cuando la huella decía
--       que tenía mucho, N.DatosDanados() lo dice, ALFA_DATOS_DANADOS avisa y
--       sale un aviso con «Restaurar» (N.RestaurarDatos()). Mientras tanto no
--       se respalda encima.
--   O18 el respaldo semanal solo se hace si los ajustes cambiaron desde el último (su
--       firma) y solo guarda lo que difiere de fábrica.
--
--   N.Valioso(id) / N.Valiosos() -> { id, ... }
--   N.RespaldarDatos(forzar) -> ok        (al salir; con forzar, aunque no cambien)
--   N.RespaldoDeDatos() -> { t, cuando, v, firma, datos = { [id] = copia } } | nil
--   N.HuellaDatos() -> { t, total, n = { [id] = valores } } | nil   (la de la última salida)
--   N.DatosDanados() -> { total, huella } | nil
--   N.RestaurarDatos() -> cuántas partes volvieron
--   N.FirmaTabla(t) -> número                (la firma de una tabla: mismo contenido, mismo número)

local _, N = ...

local type, pairs, ipairs, pcall, tonumber, next = type, pairs, ipairs, pcall, tonumber, next

local MAX = 3
local SEMANA = 7 * 24 * 3600
local POCOS = 5       -- con menos ajustes que esto, un respaldo no cuenta como "lleno"
local MAX_NODOS = 60000

local extras = {}
local danado

-- 1.4.9 (R8): el archivo propio de los respaldos. La primera vez se mudan los
-- de AlfaNucleoDB.respaldos (allá queda solo una nota de que se mudaron).
local function d()
	local db = rawget(_G, "AlfaRespaldosDB")
	if type(db) ~= "table" then db = {} AlfaRespaldosDB = db end
	if not db.v then
		db.v = 1
		local viejo = type(AlfaNucleoDB) == "table" and AlfaNucleoDB.respaldos
		if type(viejo) == "table" and type(viejo.lista) == "table" and type(db.lista) ~= "table" then
			db.lista, db.ultimo, db.ofrecido = viejo.lista, viejo.ultimo, viejo.ofrecido
			AlfaNucleoDB.respaldos = { movido = 1 }
		end
	end
	return db
end
N.ArchivoRespaldos = d
local function guardados()
	local x = d()
	x.lista = type(x.lista) == "table" and x.lista or {}
	return x.lista
end

local function ajustes()
	local db = N.BaseAjustes and N.BaseAjustes()
	return type(db) == "table" and db or nil, type(db) == "table" and db.settings or nil
end

-- Una copia de sí/no, números, textos y tablas (sin funciones ni ciclos).
local function copiar(t, cuenta, prof)
	local out = {}
	prof = prof or 0
	if prof > 12 then return out end
	for k, v in pairs(t) do
		cuenta.n = cuenta.n + 1
		if cuenta.n > MAX_NODOS then break end
		local tk, tv = type(k), type(v)
		if tk == "string" or tk == "number" then
			if tv == "table" then out[k] = copiar(v, cuenta, prof + 1)
			elseif tv == "boolean" or tv == "number" or tv == "string" then out[k] = v end
		end
	end
	return out
end
local function copia(t) return copiar(t, { n = 0 }) end
N.CopiarTabla = copia

-- Cuántos valores (hojas) tiene una tabla de ajustes.
local function contar(t, prof)
	if type(t) ~= "table" then return 0 end
	prof = prof or 0
	if prof > 12 then return 0 end
	local n = 0
	for _, v in pairs(t) do
		if type(v) == "table" then n = n + contar(v, prof + 1) else n = n + 1 end
	end
	return n
end
N.ContarAjustes = contar

-- 1.4.9 (O18): la firma de una tabla (las mismas claves y valores dan el
-- mismo número, sin importar el orden en que se guardaron).
local function firmaTabla(t, prof)
	prof = prof or 0
	if type(t) ~= "table" or prof > 12 then return 0 end
	local claves = {}
	for k in pairs(t) do
		local tk = type(k)
		if tk == "string" or tk == "number" then claves[#claves + 1] = k end
	end
	table.sort(claves, function(a, b)
		local ta, tb = type(a), type(b)
		if ta ~= tb then return ta < tb end
		return a < b
	end)
	local h = 5381
	local function sumar(s)
		for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
	end
	for _, k in ipairs(claves) do
		local v = t[k]
		sumar(tostring(k) .. "=")
		local tv = type(v)
		if tv == "table" then sumar(tostring(firmaTabla(v, prof + 1)))
		elseif tv == "number" or tv == "string" or tv == "boolean" then sumar(tv:sub(1, 1) .. tostring(v)) end
		sumar(";")
	end
	return h
end
N.FirmaTabla = firmaTabla

-- 1.4.9 (O18): una copia de los ajustes sin lo que vale lo de fábrica (la ruta
-- de cada hoja con puntos: «ui.scale»). Una tabla que queda vacía no va.
local function sinFabrica(t, ruta, cuenta, prof)
	local out = {}
	if prof > 12 then return out end
	local fab = N.AjusteDeFabrica
	for k, v in pairs(t) do
		cuenta.n = cuenta.n + 1
		if cuenta.n > MAX_NODOS then break end
		local tk, tv = type(k), type(v)
		if tk == "string" or tk == "number" then
			local r = ruta and (ruta .. "." .. tostring(k)) or tostring(k)
			if tv == "table" then
				local c = sinFabrica(v, r, cuenta, prof + 1)
				if next(c) ~= nil then out[k] = c end
			elseif tv == "boolean" or tv == "number" or tv == "string" then
				local f = nil
				if type(fab) == "function" and tk == "string" then
					local ok, x = pcall(fab, r)
					if ok then f = x end
				end
				if f == nil or type(f) == "table" or f ~= v then out[k] = v end
			end
		end
	end
	return out
end
N.SinFabrica = function(t) return sinFabrica(type(t) == "table" and t or {}, nil, { n = 0 }, 0) end

function N.RespaldoExtra(clave, leer, poner)
	if type(clave) ~= "string" or type(leer) ~= "function" then return false end
	extras[clave] = { leer = leer, poner = poner }
	return true
end

function N.Respaldos() return guardados() end
function N.AjustesDanados() return danado end

function N.Respaldar(motivo)
	local _, s = ajustes()
	if type(s) ~= "table" then return false, "sin ajustes" end
	motivo = motivo or "manual"
	-- 1.4.9 (O18): solo lo que difiere de fábrica.
	local aj = sinFabrica(s, nil, { n = 0 }, 0)
	local r = {
		t = time and time() or 0, cuando = date and date("%d/%m/%Y %H:%M") or "",
		v = tostring(N.version or "dev"), motivo = motivo,
		ajustes = aj, n = contar(s), extras = {},
		esquema = N.Esquema and N.Esquema() or nil, -- 1.3.1
	}
	for clave, e in pairs(extras) do
		local ok, x = pcall(e.leer)
		if ok and type(x) == "table" then r.extras[clave] = copia(x) end
	end
	-- 1.4.9 (O18): si nada cambió desde el último respaldo, el semanal no se
	-- hace (el último cuenta como de hoy). El que pides tú y el de antes de una
	-- migración sí (de este sale «Volver como estaban»).
	r.firma = firmaTabla({ a = r.ajustes, x = r.extras, e = r.esquema })
	local l = guardados()
	local ult = l[#l]
	if motivo == "semanal" and type(ult) == "table" and ult.firma == r.firma then
		d().ultimo = r.t
		return false, "igual", ult
	end
	l[#l + 1] = r
	while #l > MAX do table.remove(l, 1) end
	d().ultimo = r.t
	if N.Emitir then N.Emitir("ALFA_RESPALDO", r) end
	return true, r
end

-- 1.3.1: los respaldos de antes no traen su número. Uno de antes de la 1.2.9,
-- o el de «antes de actualizar» (se hizo antes de la migración 3 de su misma
-- versión), cuenta como 2; los demás, como 3 (la última hasta la 1.3.0).
function N.EsquemaDeRespaldo(r)
	if type(r) ~= "table" then return nil end
	local e = tonumber(r.esquema)
	if e then return e end
	local x, y, z = tostring(r.v or ""):match("^(%d+)%.(%d+)%.(%d+)")
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	local antes129 = x ~= nil and (x * 10000 + y * 100 + z) < 10209
	if antes129 or r.motivo == "migracion" then return 2 end
	return 3
end

-- o (1.4.3, opcional): { sinMigrar = true } pone los ajustes tal cual, sin
-- volver a correr las migraciones (el «Volver como estaban» de justo después
-- de una migración: lo que quieres es lo de antes de mudarlos).
function N.RestaurarRespaldo(i, o)
	local l = guardados()
	local r = l[tonumber(i) or #l]
	local db = ajustes()
	if type(r) ~= "table" or type(r.ajustes) ~= "table" or not db then return false end
	db.settings = copia(r.ajustes)
	for clave, x in pairs(r.extras or {}) do
		local e = extras[clave]
		if e and type(e.poner) == "function" and type(x) == "table" then pcall(e.poner, copia(x)) end
	end
	-- 1.3.1: lo que le falta mudar (Nucleo.lua).
	if type(N.MigrarDesde) == "function" and not (type(o) == "table" and o.sinMigrar) then pcall(N.MigrarDesde, N.EsquemaDeRespaldo(r)) end
	danado = nil
	-- Todos los módulos escuchan el cambio general ("" = todo).
	if N.Emitir then N.Emitir("SETTING_CHANGED", "") end
	local K = N.Kit
	if K and K.Repintar then pcall(K.Repintar) end
	return true, r
end

-- El último respaldo con ajustes de verdad.
local function ultimoLleno()
	local l = guardados()
	for i = #l, 1, -1 do
		local r = l[i]
		if type(r) == "table" and (tonumber(r.n) or 0) >= POCOS and type(r.ajustes) == "table" then return r, i end
	end
	return nil
end

-- Al entrar, antes de las migraciones: ¿llegaron los ajustes vacíos?
function N.RevisarAjustes()
	danado = nil
	local r = ultimoLleno()
	if not r then return nil end
	local _, s = ajustes()
	local n = contar(s)
	local nueva = N.CuentaNueva and N.CuentaNueva() or false
	if type(s) ~= "table" or n == 0 or (nueva and n < POCOS) then
		-- Una vez por respaldo: quien lo dejó así a propósito no lo vuelve a ver.
		if d().ofrecido ~= r.t then
			danado = r
			d().ofrecido = r.t
			if N.Emitir then N.Emitir("ALFA_AJUSTES_DANADOS", r) end
		end
	end
	return danado
end

-- Antes de una migración (Nucleo.lua, N.CorrerMigraciones).
function N.AntesDeMigrar()
	if danado then return false end
	local _, s = ajustes()
	if contar(s) == 0 then return false end
	return N.Respaldar("migracion")
end

---------------------------------------------------------------------------
-- 1.4.9 (R8/R9): lo valioso de N.Datos y la huella de AlfaNucleoDB
---------------------------------------------------------------------------
-- Lo que anotas tú y no se vuelve a armar solo. Lo que el juego vuelve a dar
-- (precios, lo aprendido de Forever, errores, mapas) no hace falta copiarlo.
local VALIOSOS = { "candado", "movibles", "inicio", "pesca", "lya", "bienvenida", "manada", "kit" }
-- 1.7.2: lo que no va en la copia, aunque sea de una parte valiosa. Las historias de Lya son el texto entero de tus
-- misiones: su copia era la quinta parte de todo el archivo de Alfa (170 de 850 KB), y vive en el mismo archivo.
local SIN_COPIA = { lya = { historias = true } }
local MAX_VALIOSO = 20000 -- valores por parte (lo más grande no se copia: se avisa en la huella)
local POCOS_DATOS = 40    -- con menos valores que esto en la huella, no se avisa nada
local datosDanados

function N.Valioso(id)
	if type(id) ~= "string" or id == "" then return false end
	for _, x in ipairs(VALIOSOS) do if x == id then return true end end
	VALIOSOS[#VALIOSOS + 1] = id
	return true
end
function N.Valiosos() local out = {} for i, x in ipairs(VALIOSOS) do out[i] = x end return out end

-- Cuántos valores tiene cada parte de AlfaNucleoDB (con tope: es al salir).
local function huellaActual()
	local db = rawget(_G, "AlfaNucleoDB")
	local h = { t = time and time() or 0, total = 0, n = {} }
	if type(db) ~= "table" then return h end
	for id, x in pairs(db) do
		if type(id) == "string" and id ~= "respaldos" then
			local n = type(x) == "table" and math.min(contar(x), 100000) or 1
			h.n[id] = n
			h.total = h.total + n
		end
	end
	return h
end

-- 1.9.1 (23): lo que se guarda por si acaso y casi nunca se lee, comprimido con lo que trae el propio juego
-- (C_EncodingUtil: CBOR, Deflate y base 64). Solo si al volver a abrirlo queda idéntico; si no, o si el juego no lo trae, se
-- queda como estaba. La copia de la limpieza pasa de 182 a 87 KB y la de tus datos, de 40 a 10 (cuenta de Toxic).
--   N.Empacar(tabla) -> texto | nil       N.Desempacar(texto) -> tabla | nil
local function iguales(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not iguales(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
function N.Desempacar(s)
	local C = rawget(_G, "C_EncodingUtil")
	if type(s) ~= "string" or type(C) ~= "table" then return nil end
	local ok, t = pcall(function() return C.DeserializeCBOR(C.DecompressString(C.DecodeBase64(s))) end)
	return ok and type(t) == "table" and t or nil
end
function N.Empacar(t)
	local C = rawget(_G, "C_EncodingUtil")
	if type(t) ~= "table" or type(C) ~= "table" then return nil end
	local ok, s = pcall(function() return C.EncodeBase64(C.CompressString(C.SerializeCBOR(t))) end)
	if not ok or type(s) ~= "string" then return nil end
	local otra = N.Desempacar(s)
	return otra and iguales(t, otra) and s or nil
end
-- Lo que guarda la copia de tus datos, abierta (no la cambia).
local function deLaCopia(r)
	if type(r) ~= "table" then return nil end
	return type(r.datos) == "table" and r.datos or N.Desempacar(r.z)
end

function N.HuellaDatos() return d().huella end
function N.DatosDanados() return datosDanados end
function N.RespaldoDeDatos() return d().datos end

-- -> ok, motivo
function N.RespaldarDatos(forzar)
	if datosDanados then return false, "danados" end
	local db = rawget(_G, "AlfaNucleoDB")
	if type(db) ~= "table" then return false, "vacio" end
	local copiaDatos, nada = {}, true
	for _, id in ipairs(VALIOSOS) do
		local x = db[id]
		if type(x) == "table" and next(x) ~= nil then
			local cuenta = { n = 0 }
			local sin = SIN_COPIA[id]
			if sin then
				local y = {}
				for k, v in pairs(x) do if not sin[k] then y[k] = v end end
				x = y
			end
			local c = copiar(x, cuenta)
			if cuenta.n <= MAX_VALIOSO then copiaDatos[id] = c nada = false end
		end
	end
	if nada then return false, "vacio" end
	local firma = firmaTabla(copiaDatos)
	local arch = d()
	if not forzar and type(arch.datos) == "table" and arch.datos.firma == firma then return false, "igual" end
	arch.datos = { t = time and time() or 0, cuando = date and date("%d/%m/%Y %H:%M") or "",
		v = tostring(N.version or "dev"), firma = firma, datos = copiaDatos }
	return true
end

-- Al salir: la huella y lo valioso (si cambió).
function N.AlSalirRespaldos()
	if datosDanados then return false end
	local h = huellaActual()
	d().huella = h
	pcall(N.RespaldarDatos)
	local r = d().datos
	local z = type(r) == "table" and N.Empacar(r.datos)
	if z then r.z, r.datos = z, nil end
	return true
end

-- Al cargar Alfa_Nucleo (el juego ya puso lo guardado): ¿AlfaNucleoDB llegó
-- vacío (o casi) cuando la huella de la última salida decía que tenía mucho?
function N.RevisarDatos()
	datosDanados = nil
	local h = d().huella
	if type(h) ~= "table" or (tonumber(h.total) or 0) < POCOS_DATOS then return nil end
	local ahora = huellaActual()
	if ahora.total >= math.max(5, (tonumber(h.total) or 0) * 0.05) then return nil end
	datosDanados = { total = ahora.total, huella = h }
	if N.Emitir then pcall(N.Emitir, "ALFA_DATOS_DANADOS", datosDanados) end
	return datosDanados
end

-- «Restaurar»: lo valioso vuelve a su lugar (solo en las partes que llegaron
-- vacías: lo que ya volviste a anotar no se pisa). -> cuántas partes volvieron
function N.RestaurarDatos()
	local r = deLaCopia(d().datos)
	if not r then return 0 end
	AlfaNucleoDB = type(AlfaNucleoDB) == "table" and AlfaNucleoDB or {}
	local n = 0
	for id, x in pairs(r) do
		local ahora = AlfaNucleoDB[id]
		if type(x) == "table" and (type(ahora) ~= "table" or next(ahora) == nil) then
			AlfaNucleoDB[id] = copia(x)
			n = n + 1
		end
	end
	datosDanados = nil
	if N.Emitir then pcall(N.Emitir, "ALFA_DATOS_RESTAURADOS", n) end
	return n
end

-- El aviso con «Restaurar» (al entrar, cuando ya hay dónde mostrarlo).
function N.AvisarDatosDanados()
	local x = datosDanados
	local K = N.Kit
	if not (x and K and K.Aviso) then return false end
	local L = K.L or {}
	local r = d().datos
	local dentro = deLaCopia(r)
	local hay = dentro ~= nil and next(dentro) ~= nil
	K.Aviso({
		titulo = L["Tus datos de Alfa llegaron vacíos"],
		texto = hay and string.format(L["El archivo de Alfa llegó casi vacío (el juego lo cortó o se borró). Tengo una copia del %s: tus candados, lugares de ventanas, tu ficha y tus récords."], tostring(r.cuando or "?"))
			or L["El archivo de Alfa llegó casi vacío (el juego lo cortó o se borró) y no tengo copia de tus datos. Tus ajustes tienen sus propios respaldos."],
		icono = "ic-aviso", tono = "aviso", importante = "siempre", alEntrar = true, duracion = 60,
		acciones = hay and { { texto = L["Restaurar"], alClic = function()
			local n = N.RestaurarDatos()
			if K.Aviso then K.Aviso({ titulo = L["Datos restaurados"], pedido = true, icono = "ic-exito",
				texto = N.Plural(n, L["Volvió %d parte. Algunas cosas se ven completas al recargar la interfaz."],
					L["Volvieron %d partes. Algunas cosas se ven completas al recargar la interfaz."]) }) end
		end } } or nil,
	})
	return true
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:RegisterEvent("PLAYER_LOGOUT")
	f:SetScript("OnEvent", function(_, ev, nombre)
		if ev == "ADDON_LOADED" then
			if nombre == "Alfa_Nucleo" then pcall(N.RevisarDatos) end
		else
			pcall(N.AlSalirRespaldos)
		end
	end)
end
if N.AlConectar then
	N.AlConectar(function()
		if datosDanados and N.Una then N.Una("nucleo.datosDanados", 3, function() pcall(N.AvisarDatosDanados) end) end
	end)
end

-- Una vez por semana (al entrar, después de las migraciones).
function N.RespaldoSemanal()
	if danado then return false end
	local _, s = ajustes()
	if contar(s) == 0 then return false end
	local ult = tonumber(d().ultimo) or 0
	local now = time and time() or 0
	if now - ult < SEMANA then return false end
	return N.Respaldar("semanal")
end
