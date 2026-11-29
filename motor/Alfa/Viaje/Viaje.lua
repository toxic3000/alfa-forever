-- Alfa - Viaje: la navegación propia de Alfa (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- AlfaViaje (V, en los módulos N.Viaje) dice a dónde vas y cómo llegar: la red
-- de viaje propia (src/Alfa_Viajes, la arma tools/viajes.py desde VMaNGOS y
-- CMaNGOS; se carga la primera vez que algo pide una ruta, nunca en combate),
-- lo que el juego dice al jugar (los vuelos que conoces, cuánto dura cada vuelo,
-- cuándo sale cada barco, lo que solo tiene Forever: Aprende.lua) y un buscador
-- de rutas propio (Ruta.lua: a pie, en vuelo, en barco, zepelín y tranvía, por
-- portales, con la piedra de hogar y los hechizos de viaje de clase).
-- Carga con la base (Viaje\Viaje.xml va en Alfa.toc justo después de
-- Base\Base.xml) y no usa nada del motor.
--
-- El destino de la flecha sigue siendo el del motor mientras la flecha sea suya:
-- Destino, DestinoActual, Soltar... le pasan la llamada tal cual (mismo
-- comportamiento, mismas respuestas), así los paquetes cambian sus usos de
-- Nav.X a N.Viaje.Y paso a paso (tools/migrar.py, tabla VIAJE). Sin motor,
-- Alfa guarda su propio destino. Firmas: docs/notas-1.4.9/base.md.
--
-- Destino (lo de la flecha)
--   V.Destino(mapa, x, y, etiqueta, op, parada, z, aviso) -> el destino | false
--       (x, y en 0-100; op: el marco «e» de las guías, o una tabla
--        { marco, parada, z, aviso, retener }; lo demás como Nav.SetTarget)
--   V.DestinoActual() -> el destino | nil        V.DestinoPropio() -> bool (puesto a mano)
--   V.Soltar()   (suelta el destino puesto; la flecha vuelve a la guía)
--   V.Borrar()   (lo quita y descarta el punto de la guía hasta el siguiente paso)
--   V.Retener(d) -> bool (sigue aunque la guía cambie de paso)   V.Retenido() -> bool
--   V.Sostener(mapa, x, y, etiqueta, marco) / V.DejarDeSostener()   (encima de todo: el camino al cuerpo)
--   V.Mover(d, mapa, x, y) -> bool      V.ZonaDestino() -> nombre | nil
--   V.MundoDestino() -> c, wx, wy, z     V.Desfase() -> norte, oeste (yardas) | nil
--   V.DistanciaDestino() -> yardas | nil V.OtroPunto(i) -> bool (el siguiente lugar de un objetivo)
--   V.Empezar(d, nombre, etiqueta, termina) -> viaje | nil   V.Terminar(llegaste) -> bool
--   V.ViajeActual() -> { target, name, label, ends, inside } | nil   V.VolverALaGuia() -> bool
--   V.Tramos() -> tramos, actual   (los que sigue la flecha ahora)
-- Rutas (propias)
--   V.Ruta([desde, hasta, op]) -> tramos | nil, motivo   V.Estimar(desde, hasta, op) -> segundos | nil, motivo
--   V.Nodo(id) -> nodo | nil     V.NodosConocidos() -> { [id] = true }   V.NodosPorAprender(c, out) -> out
--   V.Posada() -> { c, wx, wy, nombre } | nil      V.Camino(c, x1, y1, x2, y2) -> puntos, yardas | nil, motivo
--   V.Distancia(yardas, op) -> «120 yd» (o metros, según nav.distanceUnit)
--   V.Cargar() / V.Listo() / V.Motivo()            V.Aprendido() / V.Anotar(tipo, datos)
--   V.Medidas() -> { ruta, estimar, cargar, red } (ms: lo último que costó)

local ADDON = ...
local B = AlfaBase

local V = {}
AlfaViaje = V
B.Viaje = V
B.Publicar("Viaje")

-- Lo de adentro (los demás archivos de Viaje/ y el banco): no es para los módulos.
local P = { medidas = {} }
V._p = P

local type, tonumber, pcall, rawget, floor, sqrt = type, tonumber, pcall, rawget, math.floor, math.sqrt
local format = string.format

V.RADIO = 8 -- yardas: el radio de llegada de siempre (el de las guías)

---------------------------------------------------------------------------
-- Ayudantes
---------------------------------------------------------------------------
function P.Cl() return B.Cliente end

-- Un número legible (ni secreto ni NaN) o nil: N.LeerNumero si el núcleo ya está.
function P.Numero(v)
	local N = rawget(_G, "AlfaNucleo")
	if type(N) == "table" and type(N.LeerNumero) == "function" then return N.LeerNumero(v) end
	if v ~= nil and issecretvalue and issecretvalue(v) then return nil end
	v = tonumber(v)
	if v == nil or v ~= v then return nil end
	return v
end

function P.Reloj() return debugprofilestop and debugprofilestop() or 0 end
function P.Ahora() return GetTime and GetTime() or 0 end
function P.Servidor()
	local t = GetServerTime and P.Numero(GetServerTime())
	return t or (time and time()) or 0
end

function P.Yardas(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 or not (x1 and y1 and x2 and y2) then return nil end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

function P.EnCombate()
	local Cl = P.Cl()
	return Cl and Cl.EnCombate and Cl.EnCombate() or false
end

-- 1 Alianza, 2 Horda, 0 si el juego no dice.
function P.Faccion()
	local Cl = P.Cl()
	local f = Cl and Cl.Faccion and Cl.Faccion()
	return f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

-- Un punto en el mundo: { c, wx, wy } tal cual, { map, x, y, f } por el juego, nil = el jugador.
function P.Mundo(p)
	local Cl = P.Cl()
	if p == nil then
		if not (Cl and Cl.PosicionJugador) then return nil end
		return Cl.PosicionJugador()
	end
	if type(p) ~= "table" then return nil end
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	if p.map and p.x and p.y and Cl and Cl.MapaAMundo then return Cl.MapaAMundo(p.map, p.x, p.y, p.f) end
	return nil
end

---------------------------------------------------------------------------
-- El destino: el del motor mientras la flecha sea suya (puente), si no, propio.
---------------------------------------------------------------------------
-- (1.4.9, E: la flecha pregunta varias veces por muestra; se guarda el Nav ya
-- encontrado mientras el puente sea el mismo)
local motorFn, motorNv
local function motor()
	local f = B.NavDelMotor
	if f == motorFn and motorNv then return motorNv end
	motorFn = f
	local Nv = type(f) == "function" and f() or nil
	motorNv = type(Nv) == "table" and Nv or nil
	return motorNv
end
P.Motor = motor

-- Llama Nav.<nombre> del motor si está: -> true, respuestas... | false
local function delMotor(nombre, ...)
	local Nv = motor()
	local fn = Nv and Nv[nombre]
	if type(fn) ~= "function" then return false end
	return true, fn(...)
end

-- Sin motor: un destino propio (lo mismo que guarda el motor: { map, x, y, f, label, ... }).
local propio, sostenido, viaje = nil, nil, nil
local function avisar(t) if B.Emitir then B.Emitir("WAYPOINT_CHANGED", t) end end
local function actual() return sostenido or propio end

local function opciones(op, parada, z, aviso)
	local marco, retener = op, nil
	if type(op) == "table" then
		marco = op.marco or op.f
		parada = op.parada or op.stop or parada
		z = op.z or z
		aviso = op.aviso or op.warning or aviso
		retener = op.retener
	end
	if type(marco) ~= "string" then marco = nil end
	return marco, parada, z, aviso, retener
end

function V.Destino(mapa, x, y, etiqueta, op, parada, z, aviso)
	local marco, retener
	marco, parada, z, aviso, retener = opciones(op, parada, z, aviso)
	local hay, t = delMotor("SetTarget", mapa, x, y, etiqueta, marco, parada, z, aviso)
	if hay then
		if t and retener then delMotor("KeepTarget", t) end
		P.Olvidar()
		return t
	end
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (mapa and x and y) then return false end
	propio = {
		map = mapa, x = x, y = y, f = marco, label = (etiqueta and etiqueta ~= "") and etiqueta or nil,
		kind = "manual", stop = type(parada) == "string" and parada or nil,
		z = type(z) == "number" and z or nil, warning = type(aviso) == "string" and aviso ~= "" and aviso or nil,
		r = V.RADIO, persistent = retener and true or nil,
	}
	viaje = nil
	P.Olvidar()
	avisar(actual())
	return propio
end

function V.DestinoActual()
	local Nv = motor()
	local fn = Nv and Nv.GetTarget
	if fn then return fn() end
	return actual()
end

function V.DestinoPropio()
	local hay, si = delMotor("IsOverride")
	if hay then return si and true or false end
	return propio ~= nil and actual() == propio
end

function V.Soltar()
	local hay = delMotor("ReleaseTarget")
	if hay then return end
	if not propio then return end
	propio, viaje = nil, nil
	avisar(actual())
end

function V.Borrar()
	local hay = delMotor("ClearTarget")
	if hay then return end
	propio, viaje = nil, nil
	avisar(actual())
end

function V.Retener(t)
	local hay, si = delMotor("KeepTarget", t)
	if hay then return si and true or false end
	if t == nil or t ~= propio then return false end
	t.persistent = true
	return true
end

function V.Retenido()
	local hay, si = delMotor("IsHeld")
	if hay then return si and true or false end
	return sostenido ~= nil
end

function V.Sostener(mapa, x, y, etiqueta, marco)
	local hay, t = delMotor("Hold", mapa, x, y, etiqueta, marco)
	if hay then return t end
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (mapa and x and y) then return nil end
	sostenido = { map = mapa, x = x, y = y, f = type(marco) == "string" and marco or nil, label = etiqueta, kind = "manual", r = V.RADIO }
	avisar(actual())
	return sostenido
end

function V.DejarDeSostener()
	local hay = delMotor("Unhold")
	if hay then return end
	if not sostenido then return end
	sostenido = nil
	avisar(actual())
end

function V.Mover(t, mapa, x, y)
	local hay, si = delMotor("MoveTarget", t, mapa, x, y)
	if hay then return si and true or false end
	mapa, x, y = tonumber(mapa), tonumber(x), tonumber(y)
	if not (t and mapa and x and y and t == propio and actual() == propio) then return false end
	t.map, t.x, t.y = mapa, x, y
	P.Olvidar()
	avisar(t)
	return true
end

function V.ZonaDestino()
	local hay, n = delMotor("GetTargetZoneName")
	if hay then return n end
	local t = actual()
	local Cl = P.Cl()
	if not (t and Cl and Cl.NombreMapa) then return nil end
	return Cl.NombreMapa(t.map)
end

function V.MundoDestino()
	local hay, c, wx, wy, z = delMotor("GetTargetWorld")
	if hay then return c, wx, wy, z end
	local t = actual()
	if not t then return nil end
	c, wx, wy = P.Mundo(t)
	if not c then return nil end
	return c, wx, wy, t.z
end

function V.Desfase()
	local hay, dn, dw = delMotor("TargetOffset")
	if hay then return dn, dw end
	local c, wx, wy = V.MundoDestino()
	local pc, px, py = P.Mundo(nil)
	if not (c and pc) or c ~= pc then return nil end
	return wx - px, wy - py
end

function V.DistanciaDestino()
	local hay, d = delMotor("GetDistance")
	if hay then return d end
	local dn, dw = V.Desfase()
	if not dn then return nil end
	return sqrt(dn * dn + dw * dw)
end

function V.OtroPunto(i)
	local hay, si = delMotor("NextSpot", i)
	if hay then return si and true or false end
	return false
end

function V.Empezar(t, nombre, etiqueta, termina)
	local hay, v = delMotor("StartTrip", t, nombre, etiqueta, termina)
	if hay then return v end
	if not (t and t == propio and actual() == propio) then return nil end
	local Cl = P.Cl()
	viaje = { target = t, name = nombre or t.label, label = etiqueta, ends = termina == "instance" and "instance" or "arrive",
		inside = Cl and Cl.EnInstancia and Cl.EnInstancia() or false }
	if B.Emitir then B.Emitir("NAV_TRIP", viaje) end
	return viaje
end

function V.ViajeActual()
	local hay, v = delMotor("Trip")
	if hay then return v end
	if viaje and not (propio and viaje.target == propio and actual() == propio) then viaje = nil end
	return viaje
end

function V.Terminar(llegaste)
	local hay, si = delMotor("EndTrip", llegaste)
	if hay then return si and true or false end
	if not V.ViajeActual() then return false end
	viaje = nil
	V.Soltar()
	if B.Emitir then B.Emitir("NAV_TRIP", nil) end
	return true
end

function V.VolverALaGuia()
	local hay, si = delMotor("BackToGuide")
	if hay then return si and true or false end
	if V.Terminar() then return true end
	if not propio then return false end
	V.Soltar()
	return true
end

-- V.Tramos(): en Seguir.lua (1.4.9, E): los tramos que sigue la flecha, los de Alfa primero.

---------------------------------------------------------------------------
-- Distancias como las lee el jugador (nav.distanceUnit: yardas o metros)
---------------------------------------------------------------------------
local YARDA = 0.9144
function V.Distancia(yardas, op)
	yardas = P.Numero(yardas)
	if not yardas then return "" end
	local T = P.T
	local paso = op and op.round or op and op.redondeo or 1
	local unidad = B.Ajuste and B.Ajuste("nav.distanceUnit")
	if unidad == "metres" then
		local m = yardas * YARDA
		local n = floor(m / paso + 0.5) * paso
		if n >= 1000 then return format(T("%.1f km"), m / 1000) end
		return format(T("%d m"), n)
	end
	if op and op.compact and yardas >= 1000 then return format(T("%.1fk yd"), yardas / 1000) end
	return format(T("%d yd"), floor(yardas / paso + 0.5) * paso)
end

-- Un texto en el idioma del jugador (la clave en español; el inglés en Textos.lua).
local textos
function P.T(es)
	if type(es) ~= "string" then return es end
	local N = rawget(_G, "AlfaNucleo")
	if not textos and type(N) == "table" and type(N.Textos) == "function" then textos = N.Textos(V.EN or {}) end
	if textos then return textos[es] or es end
	local loc = GetLocale and GetLocale() or "esMX"
	if loc == "esMX" or loc == "esES" then return es end
	return (V.EN and V.EN[es]) or es
end

---------------------------------------------------------------------------
-- Lo que costó (para /alfa viaje y el banco)
---------------------------------------------------------------------------
function V.Medidas()
	local m = P.medidas
	return { ruta = m.ruta, estimar = m.estimar, cargar = m.cargar, red = m.red, caminos = m.caminos, nodos = m.nodos }
end
