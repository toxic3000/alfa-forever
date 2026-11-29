-- Alfa - La Jauría: quién es quién. Tu grupo o banda (con la API del juego) y
-- los usuarios de Alfa que aceptaron compartir su ubicación (lo que llega por
-- Red.lua). Nada más: ni la lista de la hermandad ni la de amigos.
-- toxic3000 / La Jauría. GPL-3.0.
--
--   G.LeerGrupo()        el grupo ahora: una fila por miembro con su posición
--   G.Oido(clave, remitente, via, datos)   un mensaje de un Alfa
--   G.Manada()           la gente a la vista para la página, ya ordenada
--   G.ParaElMapa()       lo mismo con su capa, solo quien tiene posición
--   G.PosicionDe(fila)   map, x, y, edad: dónde está alguien (o nil)
--
-- Una posición recibida caduca a los CADUCA segundos sin noticias (quien la
-- envía refresca cada 4 minutos aunque esté quieto); quien no habla en
-- OLVIDA segundos se olvida del todo. Como mucho se recuerdan MAX personas.
-- 1.4.9 (R37): un /reload no borra la manada del mapa. Al salir (PLAYER_LOGOUT,
-- también al recargar) se anota lo fresco (N.DatosPersonaje("manada").rastros);
-- al volver, si todavía no caduca, cada lobo vuelve a su lugar TENUE
-- (e.recordado) hasta que vuelve a hablar. Se usa una sola vez y se borra.
--   G.Recordar() -> cuántos   G.Restaurar() -> cuántos

local ADDON, M = ...
local N = AlfaNucleo
local U = M.U
local ID = M.ID

local G = {}
M.Gente = G

G.CADUCA = 300
G.VIEJA = 60   -- una posición de más de un minuto se dice "de hace..."
local OLVIDA = 900
local MAX = 200
local MAX_RECORDAR = 40

local alfa = {}       -- clave -> { clave, nombre, envio, via, version, map, x, y, at, oido, nivel, clase }
local cuantos = 0
local grupo = {}      -- filas del grupo, en orden
local enGrupo = {}    -- clave -> fila del grupo

G.version = 0         -- sube con cada cambio: la página y el mapa se rehacen
local function cambio() G.version = G.version + 1 end
G.Cambio = cambio

---------------------------------------------------------------------------
-- Lo que llega de los Alfa
---------------------------------------------------------------------------

-- Hace lugar para alguien nuevo: olvida a quien lleva más tiempo callado.
local function hacerLugar()
	if cuantos < MAX then return true end
	local viejo, cuando
	for clave, e in pairs(alfa) do
		if not cuando or (e.oido or 0) < cuando then viejo, cuando = clave, e.oido or 0 end
	end
	if not viejo then return false end
	alfa[viejo] = nil
	cuantos = cuantos - 1
	return true
end

function G.Oido(clave, remitente, via, d)
	local e = alfa[clave]
	if not e then
		if not hacerLugar() then return end
		e = { clave = clave }
		alfa[clave] = e
		cuantos = cuantos + 1
	end
	e.nombre = U.Mostrar(remitente)
	e.envio = remitente
	e.via = via
	e.oido = U.Ahora()
	e.recordado = nil -- (1.4.9, R37) ya habló: está confirmado
	if d.version then e.version = d.version end
	if d.map then
		e.map, e.x, e.y, e.at = d.map, d.x, d.y, U.Ahora()
		if d.nivel then e.nivel = d.nivel end
		if d.clase then e.clase = d.clase end
	end
	cambio()
end

function G.Alfa(clave) return clave and alfa[clave] end

-- Dejó de compartir (1X): su pin se va ya.
function G.Olvidar(clave)
	if clave and alfa[clave] then
		alfa[clave] = nil
		cuantos = cuantos - 1
		cambio()
	end
end

-- Borra posiciones viejas y a quien no habla hace mucho.
function G.Limpiar()
	local ahora, hubo = U.Ahora(), false
	for clave, e in pairs(alfa) do
		if e.at and ahora - e.at > G.CADUCA then
			e.map, e.x, e.y, e.at = nil, nil, nil, nil
			hubo = true
		end
		if ahora - (e.oido or 0) > OLVIDA then
			alfa[clave] = nil
			cuantos = cuantos - 1
			hubo = true
		end
	end
	if hubo then cambio() end
end

-- Al dejar de compartir: no queda nada de nadie.
function G.OlvidarTodo()
	wipe(alfa)
	cuantos = 0
	cambio()
end

---------------------------------------------------------------------------
-- 1.4.9 (R37): la manada sobrevive a un /reload (tenue hasta confirmar)
---------------------------------------------------------------------------
function G.Recordar()
	local d = N.DatosPersonaje(ID)
	d.rastros = nil
	if not N.Get(ID, "compartir") then return 0 end
	local ahora, lista = U.Ahora(), {}
	for clave, e in pairs(alfa) do
		if e.map and e.at and ahora - e.at <= G.CADUCA and #lista < MAX_RECORDAR then
			lista[#lista + 1] = { clave = clave, nombre = e.nombre, envio = e.envio, via = e.via, map = e.map, x = e.x, y = e.y,
				edad = math.floor(ahora - e.at), nivel = e.nivel, clase = e.clase }
		end
	end
	if #lista > 0 then d.rastros = { t = U.Reloj(), lista = lista } end
	return #lista
end

function G.Restaurar()
	local d = N.DatosPersonaje(ID)
	local r = d.rastros
	d.rastros = nil
	if type(r) ~= "table" or type(r.lista) ~= "table" or not N.Get(ID, "compartir") then return 0 end
	local pasado = U.Reloj() - (tonumber(r.t) or 0)
	if pasado < 0 or pasado > G.CADUCA then return 0 end
	local ahora, n = U.Ahora(), 0
	for _, x in ipairs(r.lista) do
		local edad = (tonumber(x.edad) or 0) + pasado
		if type(x) == "table" and type(x.clave) == "string" and not alfa[x.clave] and type(x.map) == "number"
			and type(x.x) == "number" and type(x.y) == "number" and edad <= G.CADUCA and hacerLugar() then
			alfa[x.clave] = { clave = x.clave, nombre = x.nombre, envio = x.envio, via = x.via, map = x.map, x = x.x, y = x.y,
				at = ahora - edad, oido = ahora - edad, nivel = x.nivel, clase = x.clase, recordado = true }
			cuantos = cuantos + 1
			n = n + 1
		end
	end
	if n > 0 then cambio() end
	return n
end

N.Evento("PLAYER_LOGOUT", function() pcall(G.Recordar) end)

---------------------------------------------------------------------------
-- Tu grupo (la API del juego: posiciones solo para tu grupo)
---------------------------------------------------------------------------

local function unidades()
	local out = {}
	local raid = IsInRaid and IsInRaid() and true or false
	if raid then
		local n = GetNumGroupMembers and U.Numero(GetNumGroupMembers()) or 0
		for i = 1, n do out[#out + 1] = "raid" .. i end
	elseif IsInGroup and IsInGroup() then
		local n = GetNumSubgroupMembers and U.Numero(GetNumSubgroupMembers()) or 0
		for i = 1, n do out[#out + 1] = "party" .. i end
	end
	return out
end

local function esYo(unit)
	if not UnitIsUnit then return false end
	local ok, v = pcall(UnitIsUnit, unit, "player")
	return ok and U.Leer(v) and true or false
end

local function leerUnidad(unit)
	local C = N.Cliente
	local ok, full = pcall(C.NombreCompleto, unit)
	full = ok and U.Texto(full) or nil
	if not full then return nil end
	local fila = { tipo = "grupo", unit = unit, clave = U.Clave(full), nombre = U.Mostrar(full), envio = full }
	if UnitClass then
		local _, file = UnitClass(unit)
		fila.clase = U.Texto(file)
	end
	fila.nivel = UnitLevel and U.Numero(UnitLevel(unit)) or nil
	if fila.nivel and fila.nivel <= 0 then fila.nivel = nil end
	local conectado = UnitIsConnected and U.Leer(UnitIsConnected(unit))
	fila.conectado = conectado ~= false
	fila.muerto = UnitIsDeadOrGhost and U.Leer(UnitIsDeadOrGhost(unit)) and true or false
	local map, x, y = U.PosUnidad(unit)
	if map then
		fila.map, fila.x, fila.y, fila.at = map, x, y, U.Ahora()
	end
	return fila
end

-- Lee el grupo; true si algo cambió (quién está o dónde).
function G.LeerGrupo()
	local nuevo, porClave = {}, {}
	for _, unit in ipairs(unidades()) do
		if not esYo(unit) then
			local fila = leerUnidad(unit)
			if fila and fila.clave and not porClave[fila.clave] then
				nuevo[#nuevo + 1] = fila
				porClave[fila.clave] = fila
			end
		end
	end
	local distinto = #nuevo ~= #grupo
	if not distinto then
		for i, f in ipairs(nuevo) do
			local o = grupo[i]
			if o.clave ~= f.clave or o.map ~= f.map or o.conectado ~= f.conectado or o.nivel ~= f.nivel or o.muerto ~= f.muerto
				or math.abs((o.x or 0) - (f.x or 0)) + math.abs((o.y or 0) - (f.y or 0)) > 0.05 then
				distinto = true
				break
			end
		end
	end
	grupo, enGrupo = nuevo, porClave
	if distinto then cambio() end
	return distinto
end

function G.Grupo() return grupo end
function G.EnGrupo(clave) return clave and enGrupo[clave] or nil end

-- La unidad del grupo de alguien, leída otra vez ahora (para seguir).
function G.UnidadDe(clave)
	for _, unit in ipairs(unidades()) do
		local C = N.Cliente
		local ok, full = pcall(C.NombreCompleto, unit)
		full = ok and U.Texto(full) or nil
		if full and U.Clave(full) == clave then return unit end
	end
	return nil
end

---------------------------------------------------------------------------
-- Juntar: lo que se sabe de cada persona
---------------------------------------------------------------------------

-- Dónde está alguien: map, x, y y hace cuánto se supo; nil si no se sabe o
-- caducó. Para el grupo manda la API del juego.
function G.PosicionDe(fila)
	if not fila then return nil end
	local g = enGrupo[fila.clave]
	if g and g.map then return g.map, g.x, g.y, U.Ahora() - (g.at or U.Ahora()) end
	local e = alfa[fila.clave]
	if e and e.map and e.at then
		local edad = U.Ahora() - e.at
		if edad <= G.CADUCA then return e.map, e.x, e.y, edad end
	end
	return nil
end

-- Una fila lista para mostrar: dónde, a qué distancia, de hace cuánto.
local function completar(f)
	local e = alfa[f.clave]
	f.alfa = e ~= nil
	if e then
		f.nivel = f.nivel or e.nivel
		f.clase = f.clase or e.clase
	end
	local map, x, y, edad = G.PosicionDe(f)
	f.map, f.x, f.y, f.edad = map, x, y, edad
	f.dist, f.otro, f.zona = nil, nil, nil
	if map then
		f.zona = U.NombreMapa(U.ZonaDe(map))
		local yd, otro = U.Distancia(map, x, y)
		if yd ~= yd then yd = nil end -- NaN rompe el orden
		f.dist, f.otro = yd, otro == "otro" or nil
	end
	return f
end

-- La gente a la vista: tu grupo (siempre) y quienes comparten con posición
-- fresca. Nadie sale dos veces. Orden: a quien sigues, luego por distancia
-- (los de otro continente y sin posición al final), y por nombre.
function G.Manada()
	local out, puesto = {}, {}
	for _, f in ipairs(grupo) do
		local fila = {}
		for k, v in pairs(f) do fila[k] = v end
		out[#out + 1] = completar(fila)
		puesto[f.clave] = true
	end
	if N.Get(ID, "compartir") then
		local ahora = U.Ahora()
		for clave, e in pairs(alfa) do
			if not puesto[clave] and e.map and e.at and ahora - e.at <= G.CADUCA then
				out[#out + 1] = completar({
					tipo = "manada", clave = clave, nombre = e.nombre, envio = e.envio,
					nivel = e.nivel, clase = e.clase, conectado = true, via = e.via, recordado = e.recordado,
				})
				puesto[clave] = true
			end
		end
	end
	local S = M.Seguir
	local sigue = S and S.Actual()
	local sclave = sigue and sigue.clave
	table.sort(out, function(a, b)
		local sa, sb = a.clave == sclave, b.clave == sclave
		if sa ~= sb then return sa end
		local da, db = a.dist ~= nil, b.dist ~= nil
		if da ~= db then return da end
		if da and a.dist ~= b.dist then return a.dist < b.dist end
		local ma, mb = a.map ~= nil, b.map ~= nil
		if ma ~= mb then return ma end
		return (a.nombre or "") < (b.nombre or "")
	end)
	return out
end

-- Para el mapa: { capa = "grupo" | "manada", fila } de quien tiene posición.
function G.ParaElMapa()
	local out = {}
	for _, f in ipairs(G.Manada()) do
		if f.map then out[#out + 1] = { capa = f.tipo == "grupo" and "grupo" or "manada", fila = f } end
	end
	return out
end

-- 1.3.9: cuántos Alfa de tu bando se oyen ahora (para el marcador por
-- bando, Marcador.lua): quien habló en los últimos OLVIDA segundos.
-- 1.3.9: con los lobos de tu hermandad que dijeron su versión (Censo.lua,
-- AlfaManada.Conectados), sin contar dos veces al mismo.
function G.Lobos()
	local vistos, n, ahora = {}, 0, U.Ahora()
	for clave, e in pairs(alfa) do
		if e.oido and ahora - e.oido <= OLVIDA then n = n + 1 vistos[clave] = true end
	end
	local Ce = M.Censo
	if Ce and Ce.Conectados then
		local ok, lista = pcall(Ce.Conectados)
		for _, x in ipairs(ok and type(lista) == "table" and lista or {}) do
			if x.clave and not x.yo and not vistos[x.clave] then n = n + 1 vistos[x.clave] = true end
		end
	end
	return n
end

-- Cuántos se ven: de la manada (sin tu grupo) y de tu grupo.
function G.Cuentas()
	local manada, enElGrupo = 0, #grupo
	if N.Get(ID, "compartir") then
		local ahora = U.Ahora()
		for clave, e in pairs(alfa) do
			if not enGrupo[clave] and e.map and e.at and ahora - e.at <= G.CADUCA then manada = manada + 1 end
		end
	end
	return manada, enElGrupo
end
