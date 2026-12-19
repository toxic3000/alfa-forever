-- Alfa - Mazmorras: el nombre de cada jefe (1.7.8, mapa). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, en las mazmorras de Forever (el Salón de Señores Feudales): la brújula y el mapa decían
-- «Jefe 1, Jefe 2, Jefe 3, Jefe 4». Dentro de las mazmorras el juego da en secreto el nombre del
-- encuentro (ENCOUNTER_START/END), el de las criaturas y su globo; Alfa no lee nada secreto. Así
-- que lo aprende de lo que el juego sí da sin secreto, de lo más seguro a lo menos:
--   1. el cierre de tu copia (GetInstanceLockTimeRemainingEncounter: su lista de jefes con su
--      nombre y si ya cayó): al vencer a UN jefe, fuera de combate, el de esa lista que pasó a
--      vencido es el que acabas de vencer;
--   2. tu blanco, fuera de combate: si es el PNJ de un jefe que aún no tiene nombre;
--   3. al salir de la mazmorra: el nombre de cada jefe cuyo PNJ ya se sabe (AlfaDatos.Nombre: el
--      globo del juego, que afuera no es secreto). Dentro nunca se le pregunta.
-- Lo aprendido entra con D.AprenderJefe (en tu idioma) y solo llena un nombre que falta: lo usan
-- solos la brújula, el mapa de la mazmorra, el esquema y la página.
-- Nada en combate, nada secreto, nada pesado: una lectura por suceso.
--   Nm.Cierre() -> { { nombre | nil, muerto } }, total, conSecreto | nil
--   Nm.Foto()   Nm.AlVencer(enc)   Nm.Procesar() -> nombres aprendidos
--   Nm.DelBlanco() -> true si aprendió   Nm.AlSalir() -> nombres aprendidos (y los pedidos)
-- 1.7.9 (13): el jefe vencido que no se pudo nombrar dentro (saliste justo después, o el cierre aún
-- no lo daba por vencido) ya no se pierde en la pantalla de carga: queda en Nm.PorCompletar() y, al
-- salir, se completa con su PNJ conocido. Nm.Sonda() -> "si" | "no" | nil, detalle (/alfa confirmar).

local ADDON, M = ...
local N = AlfaNucleo
local D = M.D
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, rawget = type, ipairs, pairs, pcall, tonumber, rawget
local min, format = math.min, string.format

local Nm = {}
M.Nombres = Nm

local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function numero(v) if secreto(v) then return nil end return tonumber(v) end
-- (primero si es secreto, después todo lo demás: comparar un secreto truena)
local function texto(v)
	if v == nil or secreto(v) or type(v) ~= "string" or v == "" or #v > 60 then return nil end
	return v
end
local function dentro()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and not secreto(si) and si == true
end

---------------------------------------------------------------------------
-- Aprender un nombre (solo si falta)
---------------------------------------------------------------------------
local function jefeDe(key, enc)
	enc = tonumber(enc)
	if not (key and enc) then return nil end
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and j.encuentro == enc then return j end
	end
	return nil
end

-- -> true si lo aprendió
local function aprender(key, enc, nombre)
	nombre = texto(nombre)
	local j = nombre and jefeDe(key, enc)
	if not (j and not j.nombre) then return false end
	local r, _, cambio = D.AprenderJefe(key, j.encuentro, { n = nombre })
	if r and cambio then
		Nm.aprendidos = (Nm.aprendidos or 0) + 1
		return true
	end
	return false
end
Nm.Aprender = aprender

---------------------------------------------------------------------------
-- 1. El cierre de tu copia
---------------------------------------------------------------------------
function Nm.Cierre()
	local f = rawget(_G, "GetInstanceLockTimeRemaining")
	local g = rawget(_G, "GetInstanceLockTimeRemainingEncounter")
	if type(f) ~= "function" or type(g) ~= "function" then return nil end
	local ok, _, _, total = pcall(f)
	total = ok and numero(total) or nil
	if not total or total <= 0 then return nil end
	local out, conSecreto = {}, false
	for i = 1, min(total, 40) do
		local ok2, nombre, _, muerto = pcall(g, i)
		if not ok2 then return nil end
		if secreto(nombre) or secreto(muerto) then conSecreto = true end
		out[i] = { nombre = texto(nombre), muerto = (not secreto(muerto)) and muerto == true }
	end
	return out, total, conSecreto
end

local foto = nil        -- { key, lista } la última lectura del cierre (fuera de una pelea)
local pendientes = {}   -- { { key, enc } } encuentros vencidos que esperan su nombre (dentro)
-- 1.7.9 (13): los que se nombran al salir, con su PNJ: { { key, enc } }. Antes la pantalla de carga
-- vaciaba `pendientes` y el último jefe (saliste justo al vencerlo) se quedaba como «Jefe N».
local porCompletar = {}
local reintentos = 0    -- lecturas del cierre que aún no daban al jefe por vencido
Nm.REINTENTOS, Nm.ESPERA_CIERRE = 3, 2
function Nm.PorCompletar() return porCompletar end
local function completarLuego(lista)
	for _, p in ipairs(lista) do
		if p.key and p.enc then
			local ya = false
			for _, q in ipairs(porCompletar) do if q.key == p.key and q.enc == p.enc then ya = true end end
			if not ya and #porCompletar < 40 then porCompletar[#porCompletar + 1] = { key = p.key, enc = p.enc } end
		end
	end
end
-- La sonda: cuántos jefes vencidos se nombraron y cuántos se quedaron sin nombre al salir.
local function sonda() local d = N.Datos(D.ID) if type(d.nombresSonda) ~= "table" then d.nombresSonda = {} end return d.nombresSonda end

function Nm.Foto()
	local key = dentro() and D.MazmorraActual() or nil
	if not key then foto = nil return nil end
	local l, _, conSecreto = Nm.Cierre()
	-- (revisión 1.7.8: en una pelea el juego puede dar el cierre en secreto; una foto así diría
	-- «nadie ha caído» y, al vencer al siguiente, todos los de antes parecerían nuevos. Se queda
	-- la foto buena de antes.)
	if conSecreto and foto and foto.key == key then return foto end
	foto = l and { key = key, lista = l } or nil
	return foto
end

function Nm.AlVencer(enc)
	enc = numero(enc)
	if not enc then return end
	-- (con su mazmorra: si sales antes de nombrarlo, al salir se sabe de dónde era)
	local key = dentro() and D.MazmorraActual() or (foto and foto.key) or nil
	pendientes[#pendientes + 1] = { key = key, enc = enc }
	reintentos = 0
	if enCombate() then
		N.FueraDeCombate("mazmorras.nombres", Nm.Procesar)
	else
		Nm.Procesar() -- (sin pelea, al momento)
	end
end

-- -> cuántos nombres aprendió
function Nm.Procesar()
	if enCombate() then return 0 end
	local key = dentro() and D.MazmorraActual() or nil
	local pend = pendientes
	pendientes = {}
	-- (1.7.9, 13: afuera, o los de otra mazmorra, se nombran al salir con su PNJ)
	if not key then foto = nil completarLuego(pend) return 0 end
	local aqui = {}
	for _, p in ipairs(pend) do
		if p.key == nil or p.key == key then p.key = key aqui[#aqui + 1] = p else completarLuego({ p }) end
	end
	pend = aqui
	local antes = foto and foto.key == key and foto.lista or nil
	local ahora = Nm.Cierre()
	local n = 0
	-- (solo con UN jefe vencido desde la última foto se sabe quién es quién)
	if ahora and #pend == 1 then
		local nuevos = {}
		for i, x in ipairs(ahora) do
			local era = antes and antes[i] and antes[i].muerto
			if x.muerto and not era then nuevos[#nuevos + 1] = x end
		end
		if #nuevos == 1 then
			if aprender(key, pend[1].enc, nuevos[1].nombre) then n = n + 1 end
			local s = sonda()
			s.dentro = (tonumber(s.dentro) or 0) + 1
		elseif #nuevos == 0 and reintentos < Nm.REINTENTOS then
			-- (1.7.9, 13: el cierre del juego aún no lo da por vencido: otra lectura en un momento,
			-- con la foto de antes)
			reintentos = reintentos + 1
			pendientes = pend
			N.Una("mazmorras.nombresOtraVez", Nm.ESPERA_CIERRE, function() N.FueraDeCombate("mazmorras.nombres", Nm.Procesar) end)
			return 0
		else
			completarLuego(pend)
		end
	elseif #pend > 1 then
		completarLuego(pend) -- (varios a la vez: el cierre no dice quién es quién; su PNJ sí)
	end
	foto = ahora and { key = key, lista = ahora } or nil
	return n
end

---------------------------------------------------------------------------
-- 2. Tu blanco, fuera de combate
---------------------------------------------------------------------------
function Nm.DelBlanco()
	if enCombate() or not dentro() then return false end
	local key = D.MazmorraActual()
	if not key then return false end
	local fg, fn = rawget(_G, "UnitGUID"), rawget(_G, "UnitName")
	if type(fg) ~= "function" or type(fn) ~= "function" then return false end
	local ok, g = pcall(fg, "target")
	if not ok or secreto(g) or type(g) ~= "string" then return false end
	local Pj = M.PinJefe
	local npc = Pj and Pj.NpcDeGuid and Pj.NpcDeGuid(g)
	if not npc then return false end
	local nombre
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and not j.nombre and tonumber(j.npc) == npc and j.encuentro then
			if nombre == nil then
				local ok2, x = pcall(fn, "target")
				nombre = ok2 and texto(x) or false
			end
			if nombre and aprender(key, j.encuentro, nombre) then return true end
		end
	end
	return false
end

---------------------------------------------------------------------------
-- 3. Al salir: los jefes con PNJ sabido y sin nombre (las de Forever)
---------------------------------------------------------------------------
local esperando = {}    -- npc -> { key, enc } (pedidos al juego)
local oyendo = false

-- 1.8.2 (4): tras cada pantalla de carga, afuera, por partes (Nm.TOPE_MS por cuadro): repasar a los jefes de las
-- mazmorras de Forever sin nombre (y preguntarle al juego por cada uno) era el tirón más largo jugando en el juego de
-- Toxic, 54-57 ms de un jalón («tarea mazmorras.nombresEntrar»). Uno a la vez; si entras a pelear o a una mazmorra a
-- medias, lo que falte espera a la siguiente pantalla de carga.
Nm.TOPE_MS = 6 -- (cada jefe cuesta lo suyo después de mirar el reloj: con 6, el cuadro queda en unos 8)
local repasando
function Nm.AlSalirPorPartes()
	if repasando or not N.EnPedazos then
		if not repasando then N.Intentar("mazmorras.nombres", Nm.AlSalir) end
		return
	end
	local acabo = false
	-- (empieza en el cuadro que sigue, no encima de la pantalla de carga que acaba de irse; un error se anota callado,
	-- como con el pcall de antes, y puede pausar adentro: N.LlamarCediendo)
	local function repaso()
		if N.OtroCuadro then N.OtroCuadro() end
		local ok, err = (N.LlamarCediendo or pcall)(Nm.AlSalir)
		if not ok and N.AnotarSilencio then N.AnotarSilencio("mazmorras.nombres", err) end
	end
	local j = N.EnPedazos(repaso, { tope = Nm.TOPE_MS, alAcabar = function() acabo, repasando = true, nil end })
	if not acabo then repasando = j end
end
-- (entre jefe y jefe: en un trabajo por partes, si el cuadro ya gastó lo suyo, sigue en el otro; -> sigue afuera y en paz)
local function respiro()
	if N.Respiro then N.Respiro() end
	return not (enCombate() or dentro())
end

function Nm.AlSalir()
	if enCombate() or dentro() then return 0 end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Nombre) ~= "function" then return 0 end
	-- (integración 1.7.8: solo con los datos de Alfa ya cargados; al entrar nunca se cargan ~10 MB
	-- por esto: se aprende en la siguiente pantalla de carga con los datos ya abiertos)
	if type(AD.Listo) == "function" and not AD.Listo() then return 0 end
	-- 1.7.9 (13): primero los vencidos que no se nombraron dentro (con el PNJ que se sabe de su
	-- encuentro: el de los datos, el aprendido al pelear o el visto como boss1..5)
	local n = 0
	if #porCompletar > 0 then
		local quedan, s = {}, sonda()
		for i, p in ipairs(porCompletar) do
			if not respiro() then -- (1.8.2, 4: lo que falte, en la siguiente pantalla de carga)
				for k = i, #porCompletar do quedan[#quedan + 1] = porCompletar[k] end
				break
			end
			local j = jefeDe(p.key, p.enc)
			if j and not j.nombre then
				local npcs = {}
				if tonumber(j.npc) then npcs[1] = tonumber(j.npc) end
				if D.NpcsDelEncuentro then
					local ok, l = N.Intentar("mazmorras.nombres", D.NpcsDelEncuentro, p.key, p.enc)
					for _, x in ipairs(ok and type(l) == "table" and l or {}) do npcs[#npcs + 1] = x end
				end
				local listo = false
				for _, npc in ipairs(npcs) do
					local ok, nombre = pcall(AD.Nombre, "pnj", npc)
					if ok and aprender(p.key, p.enc, nombre) then listo = true n = n + 1 s.alSalir = (tonumber(s.alSalir) or 0) + 1 break end
				end
				if not listo then
					if npcs[1] and type(AD.PedirNombre) == "function" then
						esperando[npcs[1]] = { key = p.key, enc = p.enc, sonda = true }
						N.Intentar("mazmorras.nombres", AD.PedirNombre, "pnj", npcs[1])
					else
						s.sinNombre = (tonumber(s.sinNombre) or 0) + 1 -- (sin PNJ conocido: no hay de dónde sacarlo)
					end
				end
			end
		end
		porCompletar = quedan
	end
	if not oyendo and type(AD.AlNombre) == "function" then
		oyendo = true
		AD.AlNombre(function(tipo, id, nombre)
			local e = tipo == "pnj" and esperando[tonumber(id)]
			if not e then return end
			esperando[tonumber(id)] = nil
			if not dentro() and aprender(e.key, e.enc, nombre) and e.sonda then
				local s = sonda()
				s.alSalir = (tonumber(s.alSalir) or 0) + 1
			end
		end)
	end
	-- (1.8.2, 4: las claves primero: entre una pausa y otra, nadie más escribe esta tabla, pero así no importa)
	local mapas = {}
	for mapa in pairs(D.FOREVER or {}) do mapas[#mapas + 1] = mapa end
	for _, mapa in ipairs(mapas) do
		local key = D.ClaveDe(mapa)
		for _, j in ipairs(key and D.Jefes(key) or {}) do
			local npc = tonumber(j.npc)
			if not respiro() then return n end
			if not j.rol and not j.nombre and npc and j.encuentro then
				local ok, nombre = pcall(AD.Nombre, "pnj", npc)
				if ok and aprender(key, j.encuentro, nombre) then
					n = n + 1
				elseif type(AD.PedirNombre) == "function" then
					esperando[npc] = { key = key, enc = j.encuentro }
					pcall(AD.PedirNombre, "pnj", npc)
				end
			end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- Los sucesos
---------------------------------------------------------------------------
N.Evento("ENCOUNTER_END", function(_, enc, _, _, _, exito)
	if numero(exito) == 1 then Nm.AlVencer(enc) end
end)
-- (la foto se toma antes de cada pelea y al entrar: entre una y otra cae a lo más un jefe)
N.Evento("PLAYER_REGEN_DISABLED", function() if dentro() then pcall(Nm.Foto) end end)
-- (revisión 1.7.8: y al acabar una pelea sin jefe, fuera de combate, donde el cierre no es secreto)
N.Evento("PLAYER_REGEN_ENABLED", function() if #pendientes == 0 and dentro() then pcall(Nm.Foto) end end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	-- (1.7.9, 13: lo vencido que esperaba su nombre ya no se tira: se nombra al salir)
	foto = nil
	completarLuego(pendientes)
	pendientes = {}
	N.Una("mazmorras.nombresEntrar", 3.8, function() -- (1.8.8: su turno, aparte de la vuelta y de lo aprendido)
		if enCombate() then return end
		if dentro() then pcall(Nm.Foto) else Nm.AlSalirPorPartes() end
	end)
end)

-- 1.7.9 (13): ¿quedan jefes vencidos como «Jefe N»? (/alfa confirmar, en silencio)
function Nm.Sonda()
	local s = N.Datos(D.ID).nombresSonda
	if type(s) ~= "table" then return nil end
	local bien = (tonumber(s.dentro) or 0) + (tonumber(s.alSalir) or 0)
	local mal = tonumber(s.sinNombre) or 0
	if bien + mal == 0 then return nil end
	return mal == 0 and "si" or "no", format(L["%d jefes vencidos con su nombre; %d sin nombre."], bien, mal)
end
N.AlConectar(function()
	if N.PorProbar then
		N.PorProbar({ id = "mazmorras.jefesNombre", modulo = D.ID, callado = true, version = "1.7.9",
			titulo = L["¿Cada jefe que vences queda con su nombre?"],
			paso = L["Vence al último jefe de una mazmorra y sal enseguida; luego abre su mapa."],
			hecho = Nm.Sonda })
	end
end)
N.Evento("PLAYER_TARGET_CHANGED", function()
	if not enCombate() and dentro() then pcall(Nm.DelBlanco) end
end)
