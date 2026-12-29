-- Alfa - Viaje: una sola velocidad de verdad (1.4.9, C50). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes cada quien leía GetUnitSpeed a su manera (la flecha, la tarjeta del
-- viaje, el buscador de rutas, el rastreador) y en combate o en mazmorras la
-- velocidad llega en secreto. Aquí hay una sola, siempre legible
-- (N.LeerNumero: un secreto cuenta como «no sé») y aprendida por estado: a pie,
-- montado (la montura de nivel 40 o la épica), nadando y en forma de viaje
-- (druida, lobo fantasmal). Lo aprendido es la velocidad de carrera del juego
-- en ese estado (el 2.º valor de GetUnitSpeed, que ya incluye la montura o la
-- forma), la última vista, por personaje (AlfaCharDB.alfaViaje.velocidad).
-- Así, parado y a pie, la flecha puede decir cuánto tardarías montado con TU
-- montura, no con una de fábrica.
--
--   V.Velocidad([estado]) -> yd/s   la de carrera del estado (sin nada: el de ahora)
--   V.VelocidadAhora() -> yd/s      la de ahora si te mueves; si no, la de carrera del estado
--   V.EstadoMovimiento() -> "pie" | "montado" | "nadando" | "forma" | "vuelo"
--   V.Moviendote() -> true | false | nil (nil: el juego no lo dice: secreto)
--   V.VELOCIDADES = { pie = 7, montado = 11.2, epica = 14, nadando = 4.72, forma = 9.8, vuelo = 30 }
-- Lo nuevo se anota con P.AnotarVelocidad() (Aprende.lua la llama en sus
-- muestras y la flecha a lo más una vez por segundo): nada por cuadro.
--
-- 1.5.5 (NAV11): una sola cuenta de «cuánto tardas» para todo Alfa (antes cada quien
-- dividía entre 7, con o sin × 1,25, o contaba «1 % del mapa ≈ 35 yd»):
--   V.Segundos(yardas, op) -> segundos | nil
--       yardas: lo que se camina. op.recta = true: son yardas en línea recta y se cuenta lo
--       que de veras se camina (× V.RODEO, 1,25). op.estado: "pie" | "montado" | "nadando" |
--       "forma" (sin él, el de ahora); op.velocidad: yd/s (manda sobre el estado).
--   V.SegundosEntre(a, b, op) -> segundos, yardas | nil   de a a b, en recta × V.RODEO, a tu paso
--       a, b: { c, wx, wy }, { map, x, y [, f] } (x, y en 0-100) o nil (tú). Otro continente: nil.
--       (barata: para ordenar listas y decir «≈ 4 min»; lo que se elige, con V.Estimar)
--   V.SegundosFlecha(yardas, medido) (Seguir.lua): lo que diría la flecha.

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, rawget, pcall = type, rawget, pcall

-- De fábrica (las del juego clásico): correr, montura de nivel 40 (+60 %),
-- épica (+100 %), nadar, forma de viaje (+40 %) y el grifo.
local FABRICA = { pie = 7, montado = 11.2, epica = 14, nadando = 4.72, forma = 9.8, vuelo = 30 }
V.VELOCIDADES = FABRICA
local TOPE = 60       -- yd/s: nada en el juego va más rápido (lo de más es un error)
local EPICA = 13      -- yd/s: montado y más rápido que esto, es una montura épica
-- Formas de viaje (GetShapeshiftFormID): druida 3 (viaje), 4 (acuática), 27 (vuelo); chamán 16 (lobo fantasmal).
local FORMAS = { [3] = true, [4] = true, [16] = true, [27] = true }

local function si(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if not ok or (v ~= nil and issecretvalue and issecretvalue(v)) then return nil end
	return v
end

function V.EstadoMovimiento()
	local Cl = P.Cl()
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return "vuelo" end
	local nada = si(rawget(_G, "IsSwimming"))
	if nada then return "nadando" end
	local montado = si(rawget(_G, "IsMounted"))
	if montado then return "montado" end
	local forma = si(rawget(_G, "GetShapeshiftFormID"))
	if forma and FORMAS[forma] then return "forma" end
	return "pie"
end

-- -> ahora, carrera (yd/s legibles o nil)
-- 1.8.4 (extra 6): una sola pregunta por cuadro (la flecha, el atorado y esto la pedían cada uno por su cuenta: 570 veces).
local leidaT, leidaAhora, leidaCorrer, leidaVale, leidaF
local function leer()
	local tt = GetTime and GetTime() or nil
	local f = rawget(_G, "GetUnitSpeed")
	if tt and leidaVale and leidaT == tt and leidaF == f and not rawget(_G, "BANCO_SIN_GUARDAR") then return leidaAhora, leidaCorrer end
	if type(f) ~= "function" then return nil, nil end
	local ok, ahora, correr = pcall(f, "player")
	if not ok then return nil, nil end
	ahora, correr = P.Numero(ahora), P.Numero(correr)
	if ahora and (ahora < 0 or ahora > TOPE) then ahora = nil end
	if correr and (correr < 1 or correr > TOPE) then correr = nil end
	leidaT, leidaAhora, leidaCorrer, leidaVale, leidaF = tt, ahora, correr, true, f
	return ahora, correr
end
V.LeerRapidez = leer -- (ahora, carrera) de este cuadro: quien necesite la velocidad la lee de aquí

local function guardadas()
	local d = P.Personaje and P.Personaje()
	if not d then return nil end
	if type(d.velocidad) ~= "table" then d.velocidad = {} end
	return d.velocidad
end

-- Lo que el juego dice ahora, al estado en que estás (no en vuelo: el grifo no es tuyo).
-- 1.8.6 (flecha, 2): lo aprendido es TU paso de siempre, no lo de un momento: un sprint, un aspecto del guepardo o un
-- frenazo duran unos segundos y antes pisaban lo aprendido (y con ello «cuánto tardarías montado» y el tiempo de cada
-- plan). Un valor distinto solo reemplaza a lo aprendido si el juego lo dice ESTABLE_S segundos seguidos en ese estado;
-- el primero de cada estado, al momento. (V.Velocidad() del estado de ahora sigue leyendo el juego: lo de ahora es de ahora.)
local ESTABLE_S = 30      -- lecturas (una por segundo como mucho) iguales para cambiar lo aprendido
local MISMA = 0.1         -- yd/s: dos lecturas así de cerca son la misma
local nuevo = { estado = nil, v = nil, n = 0 }
V.ESTABLE_S = ESTABLE_S
function P.AnotarVelocidad()
	local estado = V.EstadoMovimiento()
	if estado == "vuelo" then return nil end
	local _, correr = leer()
	if not correr then return nil end
	local g = guardadas()
	if not g then return nil end
	local antes = g[estado]
	if type(antes) == "number" and antes - correr < MISMA and correr - antes < MISMA then
		nuevo.n = 0
		return correr
	end
	if type(antes) == "number" then
		if nuevo.estado == estado and nuevo.v and nuevo.v - correr < MISMA and correr - nuevo.v < MISMA then
			nuevo.n = nuevo.n + 1
		else
			nuevo.estado, nuevo.v, nuevo.n = estado, correr, 1
		end
		if nuevo.n < ESTABLE_S then return correr end
	end
	nuevo.estado, nuevo.v, nuevo.n = nil, nil, 0
	if estado == "montado" and correr >= EPICA then g.epica = true elseif estado == "montado" then g.epica = nil end
	g[estado] = correr
	return correr
end

function V.Velocidad(estado)
	if estado == nil then
		estado = V.EstadoMovimiento()
		-- El estado de ahora: lo que el juego diga, si lo dice.
		if estado ~= "vuelo" then
			local _, correr = leer()
			if correr then return correr end
		end
	end
	local g = guardadas()
	local v = g and type(g[estado]) == "number" and g[estado] or nil
	if v then return v end
	if estado == "montado" and g and g.epica then return FABRICA.epica end
	return FABRICA[estado] or FABRICA.pie
end

function V.VelocidadAhora()
	local ahora = leer()
	if ahora and ahora >= 1 then return ahora end
	return V.Velocidad()
end

-- 1.5.5 (NAV11): cuánto tardas (arriba, la firma).
function V.Segundos(yardas, op)
	yardas = P.Numero(yardas)
	if not yardas or yardas < 0 then return nil end
	if type(op) ~= "table" then op = nil end
	local v = op and P.Numero(op.velocidad) or nil
	if not (v and v > 0) then v = V.Velocidad(op and op.estado or nil) end
	if not (type(v) == "number" and v > 0) then v = FABRICA.pie end
	local f = op and op.recta and (tonumber(V.RODEO) or 1.25) or 1
	-- (1.9.1, 14: por lo que de veras tardaste en tus últimas caminatas: Cumple.lua)
	if P.Cumple then f = f * P.Cumple.Factor(op and op.estado) end
	return yardas * f / v
end

-- 2.0.0: entre cuántos minutos llegas (s: lo que da V.Segundos), si tus viajes varían -> a, b | nil. De 3 minutos a una
-- hora: menos no hace falta y más ya es otra cuenta. nil también si al redondear es el mismo minuto.
function V.RangoViaje(s, estado)
	s = P.Numero(s)
	if not (s and s >= 180 and s <= 3600 and P.Cumple) then return nil end
	local menos, mas = P.Cumple.Rango(estado)
	if not menos then return nil end
	local a, b = math.max(1, math.floor(s * menos / 60 + 0.5)), math.floor(s * mas / 60 + 0.5)
	if a < b then return a, b end
end

function V.SegundosEntre(a, b, op)
	local c1, x1, y1 = P.Mundo(a)
	local c2, x2, y2 = P.Mundo(b)
	local yd = P.Yardas(c1, x1, y1, c2, x2, y2)
	if not yd then return nil end
	local o = { recta = true }
	if type(op) == "table" then
		o.estado, o.velocidad = op.estado, op.velocidad
		if op.recta == false then o.recta = false end
	end
	return V.Segundos(yd, o), yd
end

-- 1.7.9 (mejora 48): cuánto tardas en llegar a un punto de OTRO continente (o lejos), para el
-- globo de un pin. Usa el buscador de rutas con su tope de ms por cuadro (op.presupuesto) y su
-- respuesta guardada 5 s; nunca en pelea (contesta nil). Dice también en qué cruzas el mar.
--   V.TiempoHasta(hasta) -> segundos, medio | nil, motivo   medio: "barco" | "zepelin" | "tranvia" | "portal" | nil
--     motivo (sin respuesta): el de V.Ruta ("ocupado" = el tope del cuadro: pregunta luego, no lo recuerdes)
local CRUCES = { barco = true, zepelin = true, tranvia = true, portal = true }
function V.TiempoHasta(hasta)
	if type(hasta) ~= "table" or type(V.Ruta) ~= "function" then return nil end
	local ok, tramos, motivo = pcall(V.Ruta, nil, hasta, { presupuesto = true })
	if not ok then return nil end
	if type(tramos) ~= "table" or not tramos[1] then return nil, motivo end
	local s = P.Total and P.Total(tramos) or nil
	s = P.Numero(s)
	if not (s and s > 0) then return nil end
	local medio
	for i = 1, #tramos do
		local t = tramos[i]
		if type(t) == "table" and CRUCES[t.tipo] then medio = t.tipo break end
	end
	return s, medio
end

function V.Moviendote()
	local ahora = leer()
	if ahora == nil then return nil end
	return ahora > 0
end

-- 1.5.0: tu altura (yardas; la z de UnitPosition), para saber si el destino
-- queda un piso arriba o abajo. nil si el juego no la da (secreta, o 0: sin altura).
function V.Altura()
	local f = rawget(_G, "UnitPosition")
	if type(f) ~= "function" then return nil end
	local ok, _, _, z = pcall(f, "player")
	if not ok then return nil end
	z = P.Numero(z)
	if not z or z == 0 then return nil end
	return z
end
