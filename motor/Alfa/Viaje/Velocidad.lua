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
local function leer()
	local f = rawget(_G, "GetUnitSpeed")
	if type(f) ~= "function" then return nil, nil end
	local ok, ahora, correr = pcall(f, "player")
	if not ok then return nil, nil end
	ahora, correr = P.Numero(ahora), P.Numero(correr)
	if ahora and (ahora < 0 or ahora > TOPE) then ahora = nil end
	if correr and (correr < 1 or correr > TOPE) then correr = nil end
	return ahora, correr
end

local function guardadas()
	local d = P.Personaje and P.Personaje()
	if not d then return nil end
	if type(d.velocidad) ~= "table" then d.velocidad = {} end
	return d.velocidad
end

-- Lo que el juego dice ahora, al estado en que estás (no en vuelo: el grifo no es tuyo).
function P.AnotarVelocidad()
	local estado = V.EstadoMovimiento()
	if estado == "vuelo" then return nil end
	local _, correr = leer()
	if not correr then return nil end
	local g = guardadas()
	if not g then return nil end
	if estado == "montado" and correr >= EPICA then g.epica = true elseif estado == "montado" then g.epica = nil end
	if g[estado] ~= correr then g[estado] = correr end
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
