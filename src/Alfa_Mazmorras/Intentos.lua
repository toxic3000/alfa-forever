-- Alfa - Mazmorras: los intentos contra cada jefe (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Cuando el grupo cae ante un jefe, un aviso con el número de intento y lo
-- que más importa de esa pelea para tu papel (de sus consejos, como la
-- tarjeta en vivo, EnVivo.lua), con «Ver sus consejos». Cuando por fin lo
-- vencen después de caer, «¡Lo vencieron al intento 3!». La tarjeta en vivo
-- del jefe dice en qué intento van (Iv.EnVuelta).
-- De dónde sale: ENCOUNTER_START y ENCOUNTER_END del juego (su id de
-- encuentro y si se ganó); el jefe, de los datos de la mazmorra (D.Jefes).
-- Reglas:
--   * Un valor secreto no se lee: si el juego oculta si se ganó, no cuenta.
--   * Nada en combate: se cuenta y se avisa fuera de combate (N.FueraDeCombate).
--   * La cuenta de esta vuelta va en LA vuelta (1.5.7, Vuelta.lua: sobrevive a un
--     /reload; empieza de cero con otra vuelta: un reinicio, otra copia u otra
--     mazmorra), cada jefe por su encuentro; tu historial por jefe
--     (victorias y caídas) se guarda por personaje: N.DatosPersonaje("mazmorras").intentos.
--   * 1.5.7 (P7): si caíste tú en esa pelea, el aviso de la caída del grupo dice lo
--     que te tumbó (Alfa_Combate/Caida.lua ya no saca el suyo: un aviso por caída).
--   * Nada se manda a nadie.
-- Ajuste mazmorras.intentos (sí).
--
--   Iv.Fin(encId, nombre, gano) -> { key, jefe, intento, gano } | nil
--   Iv.EnVuelta(key, jid) -> caídas en esta vuelta   Iv.Historial(key, jid) -> { victorias, caidas }
-- 1.7.9 (73): yendo solo, el aviso habla en singular («Caíste ante X») y desde la
-- segunda caída ante el mismo jefe dice su nivel y el tuyo («Es nivel 42 de élite y
-- eres 37: vuelve en 3-4 niveles»), solo con los datos ya cargados (nunca los carga).
--   Iv.Solo() -> true si vas sin grupo   Iv.LineaNivel(jefe) -> texto | nil

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local K = N.Kit

local Iv = {}
M.Intentos = Iv

local ID = D.ID
N.Fabrica(ID, { intentos = true })

local type, ipairs, pcall, tostring, format, lower = type, ipairs, pcall, tostring, string.format, string.lower

local function leer(v) return D.Legible(v) end
local function activo() return N.Get(ID, "intentos") ~= false end

-- 1.4.8 (C45): cada jefe se cuenta por su encuentro («e123»), no por su lugar en la lista.
-- 1.5.7 (P1): las caídas de esta vuelta viven en LA vuelta (Vuelta.lua: v.caidas[clave] = n),
-- con sus reglas: un reinicio, otra copia u otra mazmorra empiezan de cero (antes, una
-- cuenta aparte de 2 horas por jefe que seguía tras un reinicio).
local function vuelta(key) return M.Vuelta and M.Vuelta.De(key) or nil end
Iv.Vuelta = function() return M.Vuelta and M.Vuelta.Actual() or nil end

-- La clave de un jefe: su encuentro si lo tiene; si no, su id de la lista.
local function claveDe(key, jid, encId)
	if encId then return "e" .. tostring(encId) end
	jid = tostring(jid)
	if key and jid:sub(1, 1) ~= "e" then
		for _, j in ipairs(D.Jefes(key)) do
			if tostring(j.id) == jid and type(j.encuentro) == "number" then return "e" .. j.encuentro end
		end
	end
	return jid
end
Iv.Clave = claveDe

-- El jefe de un encuentro en la mazmorra donde estás (o nil).
local function jefeDe(key, encId, nombre)
	if not key then return nil end
	-- 1.5.7 (H4): con los números del juego de Forever (Datos.lua los pasa al jefe de la lista).
	if encId and D.JefePorEncuentro then
		local ok, j = pcall(D.JefePorEncuentro, key, encId, nombre)
		if ok and j then return j end
	end
	local jefes = D.Jefes(key)
	for _, j in ipairs(jefes) do
		if encId and j.encuentro == encId then return j end
	end
	if type(nombre) == "string" and nombre ~= "" then
		local n = lower(nombre)
		for _, j in ipairs(jefes) do
			if type(j.nombre) == "string" and lower(j.nombre) == n then return j end
		end
	end
	return nil
end

local function historial()
	local p = N.DatosPersonaje(ID)
	if type(p.intentos) ~= "table" then p.intentos = {} end
	return p.intentos
end

-- El historial de un jefe; lo guardado antes de la 1.4.8 con el id de la
-- lista pasa a la clave por encuentro la primera vez que se lee.
local function entradaHistorial(key, jid, encId, crear)
	local h = historial()
	local clave = tostring(key) .. ":" .. claveDe(key, jid, encId)
	local x = h[clave]
	if type(x) ~= "table" and jid ~= nil then
		local vieja = tostring(key) .. ":" .. tostring(jid)
		if vieja ~= clave and type(h[vieja]) == "table" then
			x, h[clave], h[vieja] = h[vieja], h[vieja], nil
		end
	end
	if type(x) ~= "table" and crear then
		x = { victorias = 0, caidas = 0 }
		h[clave] = x
	end
	return type(x) == "table" and x or nil
end

function Iv.Historial(key, jid, encId)
	return entradaHistorial(key, jid, encId, false)
end

-- Cuántas veces cayeron ante ese jefe en esta vuelta.
function Iv.EnVuelta(key, jid, encId)
	local v = vuelta(key)
	if not (v and type(v.caidas) == "table") then return 0 end
	return tonumber(v.caidas[claveDe(key, jid, encId)]) or 0
end

-- Lo más importante de la pelea para tu papel (EnVivo.lua) o nil.
local function consejo(jefe)
	local Ev = M.EnVivo
	if not (Ev and type(jefe) == "table" and jefe.consejos) then return nil end
	local ok, papel = pcall(Ev.Papel)
	if not ok then return nil end
	local ok2, c = pcall(Ev.LoMasImportante, jefe, papel)
	return ok2 and type(c) == "string" and c or nil
end

function Iv.Fin(encId, nombre, gano)
	local key = D.MazmorraActual()
	if not key then return nil end
	local jefe = jefeDe(key, encId, nombre)
	local jid = jefe and jefe.id or (encId and ("e" .. tostring(encId))) or nil
	if not jid then return nil end
	local nombreJefe = (jefe and type(jefe.nombre) == "string" and jefe.nombre) or (type(nombre) == "string" and nombre) or L["el jefe"]
	local enc = encId or (jefe and type(jefe.encuentro) == "number" and jefe.encuentro) or nil
	-- (1.5.7: con el número del juego de Forever, la clave es la del jefe de la lista)
	if jefe and type(jefe.encuentro) == "number" then enc = jefe.encuentro end
	local antes = Iv.EnVuelta(key, jid, enc)
	local x = entradaHistorial(key, jid, enc, true)
	local c = claveDe(key, jid, enc)
	local r = { key = key, jefe = jefe, nombre = nombreJefe, gano = gano and true or false }
	local v = M.Vuelta and M.Vuelta.Abierta and M.Vuelta.Abierta(key) or nil
	if v and type(v.caidas) ~= "table" then v.caidas = {} end
	r.intento = antes + 1
	if gano then
		x.victorias = (x.victorias or 0) + 1
		if v then
			v.caidas[c] = nil
			local vv = type(v.vencidos) == "table" and v.vencidos[tostring(jid)]
			if type(vv) == "table" then vv.intento = r.intento end
		end
	else
		x.caidas = (x.caidas or 0) + 1
		if v then v.caidas[c] = antes + 1 end
	end
	if activo() then Iv.Avisar(r) end
	return r
end

-- 1.7.9 (73): ¿vas solo? (el de Antes del jefe: sin grupo y no en el instante de entrar)
function Iv.Solo()
	local Aj = M.AntesDelJefe
	if Aj and Aj.Solo then
		local ok, si = N.Intentar("mazmorras.intentos", Aj.Solo)
		return ok and si == true
	end
	return false
end

Iv.CAIDAS_NIVEL = 2 -- desde esta caída ante el mismo jefe se dice su nivel
-- Élite: rango 1 (élite), 2 (raro élite) o 3 (jefe) de los datos (AlfaDatos.Info).
local function esElite(npc)
	local AD = rawget(_G, "AlfaDatos")
	if not (npc and type(AD) == "table" and type(AD.Listo) == "function" and type(AD.Info) == "function") then return nil end
	local okL, listo = pcall(AD.Listo)
	if not (okL and listo) then return nil end -- (nunca se cargan aquí)
	local ok, info = N.Intentar("mazmorras.intentos", AD.Info, npc)
	local r = ok and type(info) == "table" and tonumber(info.rango) or nil
	if not r then return nil end
	return r >= 1 and r <= 3
end
function Iv.LineaNivel(jefe)
	local nj = type(jefe) == "table" and tonumber(leer(jefe.nivel)) or nil
	if not nj or nj <= 0 then return nil end
	local yo = tonumber(D.Nivel()) or 0
	if yo <= 0 then return nil end
	local d = nj - yo
	local elite = esElite(jefe.npc)
	if d >= 3 then
		local a, b = d - 2, d - 1
		if elite then return format(L["Es nivel %d de élite y eres %d: vuelve en %d-%d niveles."], nj, yo, a, b) end
		return format(L["Es nivel %d y eres %d: vuelve en %d-%d niveles."], nj, yo, a, b)
	end
	if elite and d >= 0 then return format(L["Es nivel %d de élite y eres %d: yendo solo, mejor con un amigo."], nj, yo) end
	return nil
end

function Iv.Avisar(r)
	if type(r) ~= "table" or not (K and K.Aviso) then return false end
	local solo = Iv.Solo()
	if r.gano then
		if (r.intento or 1) <= 1 then return false end
		K.Aviso({ id = "mazmorras.intentos", titulo = format(L["¡Vencieron a %s al intento %d!"], r.nombre, r.intento),
			texto = L["La manada no se rinde."], icono = "ic-mazmorra", tono = "exito", duracion = 8, detalle = true })
		return true
	end
	local lineas = { format(L["Van %d intentos. Respiren, esperen a que todos tengan maná y vuelvan."], r.intento) }
	if r.intento == 1 then lineas[1] = L["Primer intento. Respiren, esperen a que todos tengan maná y vuelvan."] end
	if solo then
		lineas[1] = r.intento == 1 and L["Primer intento. Respira, espera a tener maná y vuelve."]
			or format(L["Van %d intentos. Respira, espera a tener maná y vuelve."], r.intento)
		local nivel = (r.intento or 1) >= Iv.CAIDAS_NIVEL and Iv.LineaNivel(r.jefe) or nil
		if nivel then lineas[#lineas + 1] = nivel end
	end
	-- 1.5.7 (P7): si caíste tú, lo que te tumbó va aquí (Alfa_Combate/Caida.lua ya no saca su
	-- propio aviso de esta caída): un solo aviso por caída.
	local AC = rawget(_G, "AlfaCombate")
	local tuCaida = Iv.TuCaida()
	if tuCaida and type(AC) == "table" and type(AC.GolpeFinal) == "function" then
		local ok, golpe = pcall(AC.GolpeFinal, type(AC.LeerCaida) == "function" and AC.LeerCaida() or nil)
		if ok and type(golpe) == "string" then lineas[#lineas + 1] = format(L["Te tumbó: %s."], golpe) end
	end
	local c = consejo(r.jefe)
	if c then lineas[#lineas + 1] = format(L["Lo que más importa: %s"], c) end
	local key = r.key
	local acciones = { { texto = L["Ver sus consejos"], alClic = function()
		if M.V and M.V.AbrirMazmorra then M.V.AbrirMazmorra(key, "jefes") end
	end } }
	if tuCaida and type(AC) == "table" and type(AC.VerCaida) == "function" then
		acciones[#acciones + 1] = { texto = L["¿Qué me tumbó?"], alClic = function() pcall(AC.VerCaida, true) end }
	end
	K.Aviso({ id = "mazmorras.intentos", titulo = format(solo and L["Caíste ante %s"] or L["Cayeron ante %s"], r.nombre), texto = table.concat(lineas, "\n"),
		icono = "ic-mazmorra", tono = "aviso", duracion = 14, prioridad = 2, agrupar = false, acciones = acciones })
	return true
end

---------------------------------------------------------------------------
-- 1.5.7 (P7): la pelea con el jefe que está pasando (para que tu caída tenga un solo aviso).
--   Iv.TuCaida() -> true si caíste en la última pelea de jefe
--   AlfaMazmorras.CaidaEnJefe() -> "pelea" (sigue la pelea) | "cayeron" (el grupo cayó hace poco: este
--     aviso ya lo dice) | nil
---------------------------------------------------------------------------
Iv.RECIENTE = 60
local pelea, finPelea, yoCai = nil, nil, false
local function reloj() return GetTime and GetTime() or 0 end

function Iv.TuCaida() return (finPelea and finPelea.yo) or (pelea ~= nil and yoCai) or false end

function Iv.CaidaEnJefe()
	if not activo() then return nil end
	if pelea then return "pelea" end
	if finPelea and finPelea.gano == false and reloj() - finPelea.t < Iv.RECIENTE then return "cayeron" end
	return nil
end
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.CaidaEnJefe = function() return Iv.CaidaEnJefe() end

N.Evento("ENCOUNTER_START", function(_, encId)
	pelea, yoCai = tonumber(leer(encId)) or true, false
end)
N.Evento("PLAYER_DEAD", function() if pelea then yoCai = true end end)
N.Evento("PLAYER_ENTERING_WORLD", function() pelea = nil end)

N.Evento("ENCOUNTER_END", function(_, encId, nombre, _, _, exito)
	encId, nombre, exito = leer(encId), leer(nombre), leer(exito)
	-- (1.5.7: cómo terminó, ya; secreto: no se sabe y la caída tiene su propio aviso)
	finPelea = { t = reloj(), yo = yoCai }
	if exito ~= nil then finPelea.gano = exito == 1 or exito == true end
	pelea, yoCai = nil, false
	if exito == nil then return end -- secreto (o el juego no lo dice): no cuenta
	encId = tonumber(encId)
	local gano = exito == 1 or exito == true
	if type(nombre) ~= "string" then nombre = nil end
	N.FueraDeCombate("mazmorras.intentos", function() pcall(Iv.Fin, encId, nombre, gano) end)
end)

-- (1.5.7: otra mazmorra, otra copia o un reinicio empiezan otra vuelta en Vuelta.lua, y con ella
-- la cuenta de los intentos)

if N.AlConectar then
	N.AlConectar(function()
		local Lya = rawget(_G, "AlfaLya")
		if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
			pcall(Lya.Ensenar, { id = "mazmorras.intentos", icono = "ic-mazmorra", modulo = "mazmorras",
				pregunta = L["Caímos ante el jefe, ¿y ahora?"],
				respuesta = L["Alfa lleva la cuenta de los intentos contra cada jefe y te dice lo que más importa de esa pelea para tu papel. Respiren, esperen el maná y vuelvan."] })
		end
	end)
end
