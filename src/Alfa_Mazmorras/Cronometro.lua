-- Alfa - Mazmorras: el cronómetro de las mazmorras (1.3.7). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- Dos cosas que el juego no te dice:
--   * cuánto tardas en cada mazmorra: la vuelta empieza al entrar y termina
--     al vencer a su último jefe (Datos.lua llama a Cr.Fin). Se guarda tu
--     récord por mazmorra (por personaje), y la vuelta en curso sobrevive a
--     un /reload y a salir un momento (hasta VUELTA segundos fuera);
--   * el límite de instancias por hora del juego (LIMITE por cuenta): cada
--     instancia nueva en la que entras cuenta una hora. Volver a la misma
--     (sin reiniciarla) no cuenta otra vez. Con el límite lleno: «Puedes
--     entrar a otra en 12 min».
-- Solo se leen los eventos de entrar y salir y el aviso del juego al
-- reiniciar una instancia (CHAT_MSG_SYSTEM, INSTANCE_RESET_SUCCESS). Nada
-- en combate y nada se manda a nadie.
--
-- Datos: por personaje N.DatosPersonaje("mazmorras").crono[key] =
-- { mejor, ultima, veces } y .vuelta = { key, inicio, visto }; por cuenta
-- N.Datos("mazmorras").horas = { { t, m }, ... } (m: el mapa de la instancia).
--
--   Cr.Estado() -> { hora, limite, libreEn, dentro = { key, seg } | nil }
--   Cr.Record(key) -> segundos | nil ; Cr.Datos(key) -> { mejor, ultima, veces } | nil
--   Cr.Fin(key) -> { seg, record, antes } | nil
--   Cr.Linea() -> texto | nil   (para la página: «Esta hora: 3 de 5 instancias»)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, pairs, ipairs, tonumber, pcall, format = type, pairs, ipairs, tonumber, pcall, string.format
local max, min, floor = math.max, math.min, math.floor

local Cr = {}
M.Crono = Cr

local ID = D.ID
Cr.LIMITE = 5      -- instancias por hora (Clásico; Forever usa la misma regla)
Cr.HORA = 3600
local VUELTA = 1800 -- media hora fuera y la vuelta se olvida
local MAX_HORAS = 20

local function ahora() return D.Ahora() end
local function leer(v) return D.Legible(v) end

local function prog()
	local d = N.DatosPersonaje(ID)
	if type(d.crono) ~= "table" then d.crono = {} end
	return d
end

local function cuenta()
	local d = N.Datos(ID)
	if type(d.horas) ~= "table" then d.horas = {} end
	return d
end

-- -> dentro, tipo, mapa de la instancia
local function instancia()
	if not IsInInstance then return false end
	local ok, dentro, tipo = pcall(IsInInstance)
	dentro, tipo = ok and leer(dentro), ok and leer(tipo)
	if dentro ~= true or (tipo ~= "party" and tipo ~= "raid") then return false end
	local mapa
	if GetInstanceInfo then
		local ok2, _, _, _, _, _, _, _, m = pcall(GetInstanceInfo)
		mapa = ok2 and tonumber(leer(m)) or nil
	end
	return true, tipo, mapa
end
Cr.Instancia = instancia

---------------------------------------------------------------------------
-- El límite por hora
---------------------------------------------------------------------------

-- Las entradas de la última hora (lo viejo se borra).
local function recientes()
	local c = cuenta()
	local t = ahora()
	local out = {}
	for _, e in ipairs(c.horas) do
		if type(e) == "table" and type(e.t) == "number" and t - e.t < Cr.HORA then out[#out + 1] = e end
	end
	while #out > MAX_HORAS do table.remove(out, 1) end
	c.horas = out
	return out
end

local fuera = true -- fuera de una instancia (alEntrar lo cambia)

-- Entraste a una instancia: cuenta si es nueva (otra, o la misma reiniciada).
-- Cr.visita = la entrada de esta visita (la huella llega después, C44).
local function contarEntrada(mapa)
	local lista = recientes()
	local c = cuenta()
	local t = ahora()
	local ultima
	for _, e in ipairs(lista) do
		if e.m == mapa and (not ultima or e.t > ultima.t) then ultima = e end
	end
	if ultima and not (c.reinicio and c.reinicio > ultima.t) then
		ultima.visto = t
		Cr.visita = { e = ultima, nueva = false }
		return false
	end
	local e = { t = t, m = mapa or 0 }
	lista[#lista + 1] = e
	Cr.visita = { e = e, nueva = true }
	return true
end
Cr.ContarEntrada = contarEntrada

-- 1.4.8 (C44): la huella de la copia de la instancia (el 4.º y 5.º campo del
-- GUID de una criatura: instancia y zoneUID). Con ella se corrige la cuenta:
-- otra copia del mismo mapa que no se contó (un reinicio que no viste) cuenta
-- una hora más; y si el aviso de reinicio contó una nueva pero la copia es la
-- misma de antes, esa entrada se quita. -> huella | nil (nada secreto)
local function huellaDe(guid)
	if type(guid) ~= "string" or D.Legible(guid) == nil then return nil end
	local tipo, _, _, inst, zona = strsplit("-", guid)
	if tipo ~= "Creature" and tipo ~= "Vehicle" then return nil end
	if not (tonumber(inst) and tonumber(zona)) then return nil end
	return inst .. "-" .. zona
end
Cr.HuellaDe = huellaDe

function Cr.Huella(guid)
	local v = Cr.visita
	if not (v and v.e) or v.lista then return false end
	local h = huellaDe(guid)
	if not h then return false end
	v.lista = true -- una vez por visita: la copia no cambia sin salir
	local e = v.e
	local lista = recientes()
	-- Otra entrada de esta hora con la misma copia (no la de esta visita).
	local misma
	for _, x in ipairs(lista) do
		if x ~= e and x.m == e.m and x.h == h then misma = x end
	end
	if v.nueva then
		local antes = misma
		if antes then
			-- Contada de más: es la misma copia de antes.
			for i = #lista, 1, -1 do if lista[i] == e then table.remove(lista, i) break end end
			antes.visto = ahora()
			v.e, v.nueva = antes, false
			D.Avisar("crono")
			return true
		end
		e.h = h
		return false
	end
	if e.h and e.h ~= h and misma then
		-- Volviste a una copia que ya contaba esta hora.
		misma.visto = ahora()
		v.e = misma
		return false
	end
	if e.h and e.h ~= h then
		-- Otra copia del mismo mapa: cuenta como entrada nueva.
		local nueva = { t = ahora(), m = e.m, h = h }
		lista[#lista + 1] = nueva
		v.e, v.nueva = nueva, true
		D.Avisar("crono")
		return true
	end
	e.h = h
	return false
end

local function mirarUnidad(u)
	if fuera or not Cr.visita or Cr.visita.lista then return end
	if InCombatLockdown and InCombatLockdown() then return end
	local ok, g = pcall(UnitGUID, u)
	if ok then Cr.Huella(g) end
end
N.Evento("PLAYER_TARGET_CHANGED", function() mirarUnidad("target") end)
N.Evento("UPDATE_MOUSEOVER_UNIT", function() mirarUnidad("mouseover") end)
N.Evento("NAME_PLATE_UNIT_ADDED", function(_, u) if type(u) == "string" then mirarUnidad(u) end end)

function Cr.Estado()
	local lista = recientes()
	local n = #lista
	local libre
	if n >= Cr.LIMITE then
		local mas = lista[n - Cr.LIMITE + 1]
		libre = max(0, (mas.t + Cr.HORA) - ahora())
	end
	local v = prog().vuelta
	local dentro
	if type(v) == "table" and v.key and instancia() then
		dentro = { key = v.key, seg = max(0, ahora() - (v.inicio or ahora())) }
	end
	return { hora = n, limite = Cr.LIMITE, libreEn = libre, dentro = dentro }
end

-- «Esta hora: 3 de 5 instancias» / «Puedes entrar a otra en 12 min».
function Cr.Linea()
	local e = Cr.Estado()
	if e.hora == 0 then return nil end
	if e.libreEn then
		local min_ = max(1, floor(e.libreEn / 60 + 0.5))
		return format(L["Llegaste al límite del juego (%d instancias por hora): puedes entrar a otra en %d min."], e.limite, min_), "aviso"
	end
	return format(L["Esta hora: %d de %d instancias que deja el juego."], e.hora, e.limite), e.hora >= e.limite - 1 and "aviso" or "neutro"
end

---------------------------------------------------------------------------
-- La vuelta
---------------------------------------------------------------------------

function Cr.Datos(key)
	local r = prog().crono[key]
	return type(r) == "table" and r or nil
end
function Cr.Record(key)
	local r = Cr.Datos(key)
	return r and type(r.mejor) == "number" and r.mejor or nil
end

local function empezar(key)
	local d = prog()
	local v = d.vuelta
	local t = ahora()
	local visto = type(v) == "table" and (v.visto or v.inicio) or 0
	-- 1.3.7: la instancia se reinició después de la última vez que te vimos: vuelta nueva.
	local reinicio = tonumber(cuenta().reinicio)
	if type(v) == "table" and v.key == key and (t - visto) < VUELTA and not (reinicio and reinicio > visto) then
		v.visto = t
		return v
	end
	d.vuelta = { key = key, inicio = t, visto = t }
	return d.vuelta
end
Cr.Empezar = empezar

-- El último jefe cayó: -> { seg, record (true si es el mejor), antes (el récord de antes) }
function Cr.Fin(key)
	local d = prog()
	local v = d.vuelta
	if type(v) ~= "table" or v.key ~= key or type(v.inicio) ~= "number" then return nil end
	local seg = max(1, ahora() - v.inicio)
	d.vuelta = nil
	local r = d.crono[key]
	if type(r) ~= "table" then
		r = { veces = 0 }
		d.crono[key] = r
	end
	local antes = r.mejor
	r.veces = (r.veces or 0) + 1
	r.ultima = seg
	local record = not antes or seg < antes
	if record then r.mejor = seg end
	D.Avisar("crono")
	return { seg = seg, record = record and antes ~= nil, antes = antes, primera = antes == nil }
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

local function alEntrar()
	local dentro, _, mapa = instancia()
	if not dentro then
		local v = prog().vuelta
		if not fuera and type(v) == "table" then v.visto = ahora() end
		fuera = true
		Cr.visita = nil
		return
	end
	fuera = false
	contarEntrada(mapa)
	if not D.Listo() then return end
	local key = D.MazmorraActual()
	if key then empezar(key) end
	-- 1.3.7: dentro, «te vimos» cada minuto: un /reload o una reconexión tras
	-- media hora adentro no reinicia la vuelta.
	if N.Cada then
		N.Cada("mazmorras.cronoVisto", 60, function()
			local v = prog().vuelta
			if not instancia() then
				if N.Quitar then N.Quitar("mazmorras.cronoVisto") end
				return
			end
			if type(v) == "table" then v.visto = ahora() end
		end)
	end
	D.Avisar("crono")
end
Cr.AlEntrar = alEntrar

N.Evento("PLAYER_LEAVING_WORLD", function()
	local v = prog().vuelta
	if not fuera and type(v) == "table" then v.visto = ahora() end
end)

N.Evento("PLAYER_ENTERING_WORLD", function()
	local f = function() N.FueraDeCombate("mazmorras.crono", function() pcall(alEntrar) end) end
	if N.Una then N.Una("mazmorras.crono", 3, f) elseif N.Despues then N.Despues(3, f) else f() end
end)

-- «Minas de la Muerte se ha reiniciado.»: la siguiente entrada cuenta como nueva.
local reinicio
-- 1.4.3: el lector único del chat del sistema (Alfa_Nucleo/Sistema.lua).
local function alSistema(texto)
	if type(texto) ~= "string" or D.Legible(texto) == nil then return end
	if not reinicio then reinicio = D.Patron(rawget(_G, "INSTANCE_RESET_SUCCESS")) end
	if reinicio and texto:find(reinicio) then cuenta().reinicio = ahora() end
end
if type(N.AlSistema) == "function" then N.AlSistema("mazmorras.crono", alSistema)
else N.Evento("CHAT_MSG_SYSTEM", function(_, texto) alSistema(texto) end) end
