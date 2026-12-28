-- Alfa - Núcleo: una sola cuenta de experiencia por hora (1.5.7, P2). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes había tres cuentas que decían tres números a la vez: la barra de
-- información (el promedio de toda la sesión, con el vuelo dentro), /alfa xp
-- y Rutas (los últimos 15 min de reloj, con el vuelo dentro) y Hoy (los
-- últimos 15 min de juego activo). Con 20 min cazando y 10 en grifo daban
-- 11 495, 6 000 y 17 008. «Empezar la sesión de cero» reiniciaba solo una y
-- no se veía. Ahora todas leen esta (como N.Viaje.Segundos en la 1.5.5):
--
--   * lo ganado se cuenta de UnitXP/UnitXPMax/UnitLevel (las subidas de nivel
--     dentro), con lo que fue del descanso aparte (lo que bajó tu descanso al
--     ganar, hasta la mitad de lo ganado);
--   * el tiempo que cuenta es el de JUEGO ACTIVO: ausente, en la subasta o en
--     vuelo no (en una mazmorra sí: ahí se gana);
--   * el ritmo es el de los últimos 15 min de juego activo, cerca de tu nivel
--     (lo de dos niveles abajo no cuenta), con un mínimo de 2 min medidos; sin
--     esa medida, el promedio activo de la sesión.
--
--   N.Experiencia.Ritmo() -> xp/h | nil, xp/h sin el descanso | nil, medido (bool)
--   N.Experiencia.Sesion() -> { xp, bono, activo, segundos, ritmo }   (una tabla que se reusa)
--   N.Experiencia.Reiniciar()     la sesión empieza de cero (emite ALFA_XP_REINICIO)
--   N.Experiencia.Tic()           anota el tiempo de ahora (lo llama su reloj; sirve a las pruebas)
--   N.Experiencia.Olvidar()       olvida la medida (no lo ganado)
--   N.Experiencia.Pausado() -> bool, motivo   ("ausente" | "subasta" | "vuelo")
--   Mensaje ALFA_XP(d, bono) al ganar experiencia; ALFA_XP_DESCANSO(extra) si el descanso bajó después (1.9.4).
-- Vive en memoria: tras /reload se mide de nuevo (como antes cada una).

local _, N = ...

local type, pcall, rawget, tonumber, max, min, floor = type, pcall, rawget, tonumber, math.max, math.min, math.floor

local X = {}
N.Experiencia = X

X.VENTANA = 900     -- segundos de juego activo que se miden
X.MIN_MEDIDA = 120  -- con menos que esto no hay medida
X.MIN_SESION = 120  -- ni promedio de la sesión
X.CADA = 15         -- cada cuánto se anota el tiempo (y una muestra)
local MAX_MUESTRAS = 100

local function ahora() return GetTime and GetTime() or 0 end
-- (nunca «N.LeerNumero(v) or tonumber(v)»: con un secreto, tonumber devuelve el secreto)
local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function leer(n, ...)
	local f = juego(n)
	if not f then return nil end
	local ok, v = pcall(f, ...)
	return ok and num(v) or nil
end

local sesion = { inicio = nil, xp = 0, bono = 0, activo = 0 }
local ultimoTic         -- GetTime() del último tic
local muestras = {}     -- { activo, xp, bono, nivel }
local prev = {}         -- { nivel, xp, tope } de la última lectura
local descansoPrev
local ultima = { t = -1000, d = 0, bono = 0 }

---------------------------------------------------------------------------
-- El tiempo activo
---------------------------------------------------------------------------
local enSubasta = false
function X.Pausado()
	if enSubasta then return true, "subasta" end
	-- (UnitIsAFK / UnitOnTaxi pueden llegar secretos: un secreto es «no sé» y no pausa)
	if N.SiJuego and N.SiJuego(rawget(_G, "UnitIsAFK"), "player") then return true, "ausente" end
	if N.SiJuego and N.SiJuego(rawget(_G, "UnitOnTaxi"), "player") then return true, "vuelo" end
	return false
end

local function nivel() return leer("UnitLevel", "player") end

local function anotarMuestra()
	local m = { activo = sesion.activo, xp = sesion.xp, bono = sesion.bono, nivel = nivel() or prev.nivel or 0 }
	-- Una muestra cada 15 s de juego activo a lo más: si la de antes de la
	-- última está más cerca, la última se pone al día. Así 100 cubren más de 15 min.
	local p = muestras[#muestras - 1]
	if p and m.activo - p.activo < X.CADA then
		muestras[#muestras] = m
	else
		muestras[#muestras + 1] = m
	end
	while #muestras > MAX_MUESTRAS do table.remove(muestras, 1) end
end

-- El rato desde el último tic cuenta si ahora no estás en pausa.
function X.Tic()
	local t = ahora()
	if not sesion.inicio then sesion.inicio = t end
	if ultimoTic and t > ultimoTic and not X.Pausado() then
		sesion.activo = sesion.activo + (t - ultimoTic)
	end
	ultimoTic = t
	anotarMuestra()
end

---------------------------------------------------------------------------
-- Lo ganado y el descanso
---------------------------------------------------------------------------
local function leerDescanso()
	local r = leer("GetXPExhaustion")
	return r and max(0, r) or 0
end

local function bonoDe(d)
	local r = leerDescanso()
	local bajo = descansoPrev and max(0, descansoPrev - r) or 0
	descansoPrev = r
	local bono = min(bajo, d / 2)
	ultima.t, ultima.d, ultima.bono = ahora(), d, bono
	return bono
end

local function leerJuego()
	return nivel(), leer("UnitXP", "player"), leer("UnitXPMax", "player")
end

local function empezar()
	local lv, xp, tope = leerJuego()
	prev.nivel, prev.xp, prev.tope = lv, xp, tope
	descansoPrev = leerDescanso()
	if not sesion.inicio then sesion.inicio = ahora() end
	if not ultimoTic then ultimoTic = ahora() end
	if #muestras == 0 then anotarMuestra() end
end

function X.AlGanar()
	local lv, xp, tope = leerJuego()
	if not (lv and xp and tope) then return end
	if not (prev.nivel and prev.xp and prev.tope) then
		prev.nivel, prev.xp, prev.tope = lv, xp, tope
		if not ultimoTic then empezar() end
		return
	end
	local d
	if lv > prev.nivel then
		d = max(0, prev.tope - prev.xp) + xp
	elseif xp < prev.xp then
		-- (de Info, 1.3.7) subiste y el juego aún no dice tu nivel nuevo: no se
		-- pisa nada; PLAYER_LEVEL_UP lo cuenta bien medio segundo después.
		return
	else
		d = xp - prev.xp
	end
	prev.nivel, prev.xp, prev.tope = lv, xp, tope
	if d <= 0 then return end
	X.Tic()
	local bono = bonoDe(d)
	sesion.xp = sesion.xp + d
	sesion.bono = sesion.bono + bono
	anotarMuestra()
	if N.Emitir then N.Emitir("ALFA_XP", d, bono) end
end

-- El descanso bajó después de ganar (UPDATE_EXHAUSTION llega tarde): va a la
-- última ganancia, si fue hace nada. Si subió (posada), solo se anota.
local function alCambiarDescanso()
	local r = leerDescanso()
	local antes = descansoPrev
	descansoPrev = r
	if not antes or r >= antes then return end
	if ahora() - ultima.t > 2 then return end
	local extra = min(antes - r, max(0, ultima.d / 2 - ultima.bono))
	if extra > 0 then
		ultima.bono = ultima.bono + extra
		sesion.bono = sesion.bono + extra
		local u = muestras[#muestras]
		if u then u.bono = sesion.bono end
		if N.Emitir then N.Emitir("ALFA_XP_DESCANSO", extra) end -- (1.9.4: SuHora.lua)
	end
end

---------------------------------------------------------------------------
-- Lo que leen los demás
---------------------------------------------------------------------------

-- -> xp/h, xp/h sin descanso, medido (true: de los últimos 15 min) | nil
local function medir()
	local n = #muestras
	if n < 2 then return nil end
	local u = muestras[n]
	local lv = u.nivel
	local base
	for i = n - 1, 1, -1 do
		local m = muestras[i]
		if u.activo - m.activo > X.VENTANA then break end
		if m.nivel < lv - 1 then break end -- cerca de tu nivel: el de antes sí, dos abajo no
		base = m
	end
	if not base then return nil end
	local seg = u.activo - base.activo
	local xp = u.xp - base.xp
	if seg < X.MIN_MEDIDA or xp <= 0 then return nil end
	local sinBono = max(0, xp - max(0, u.bono - base.bono))
	return xp / seg * 3600, sinBono / seg * 3600
end

function X.Ritmo()
	if not ultimoTic then empezar() end
	X.Tic()
	local r, base = medir()
	if r then return r, base, true end
	if sesion.activo >= X.MIN_SESION and sesion.xp > 0 then
		local prom = sesion.xp / sesion.activo * 3600
		local parte = sesion.bono / sesion.xp
		return prom, prom * (1 - min(0.5, parte)), false
	end
	return nil, nil, false
end

local datos = {}
function X.Sesion()
	if not ultimoTic then empezar() end
	X.Tic()
	local d = datos
	d.xp, d.bono, d.activo = sesion.xp, min(sesion.xp, sesion.bono), sesion.activo
	d.segundos = sesion.inicio and max(0, ahora() - sesion.inicio) or 0
	d.ritmo = (sesion.activo >= X.MIN_SESION and sesion.xp > 0) and sesion.xp / sesion.activo * 3600 or nil
	return d
end

function X.Olvidar()
	for i = #muestras, 1, -1 do muestras[i] = nil end
	anotarMuestra()
end

function X.Reiniciar()
	local t = ahora()
	sesion.inicio, sesion.xp, sesion.bono, sesion.activo = t, 0, 0, 0
	ultimoTic = t
	for i = #muestras, 1, -1 do muestras[i] = nil end
	local lv, xp, tope = leerJuego()
	prev.nivel, prev.xp, prev.tope = lv, xp, tope
	descansoPrev = leerDescanso()
	anotarMuestra()
	if N.Emitir then N.Emitir("ALFA_XP_REINICIO") end
end

-- Para las pruebas.
X.Muestras = function() return muestras end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function tocarPausa(fn) return function(...) X.Tic() fn(...) end end

N.Evento("PLAYER_XP_UPDATE", function(_, u) if u == nil or u == "player" then X.AlGanar() end end)
N.Evento("PLAYER_LEVEL_UP", function() N.Una("nucleo.experienciaNivel", 0.5, X.AlGanar) end)
N.Evento("UPDATE_EXHAUSTION", alCambiarDescanso)
-- Los cambios de pausa cierran el rato de antes con su estado de antes.
N.Evento("AUCTION_HOUSE_SHOW", tocarPausa(function() enSubasta = true end))
N.Evento("AUCTION_HOUSE_CLOSED", tocarPausa(function() enSubasta = false end))
N.Evento("PLAYER_FLAGS_CHANGED", function(_, u) if u == nil or u == "player" then X.Tic() end end)
N.Evento("PLAYER_CONTROL_LOST", function() X.Tic() end)
N.Evento("PLAYER_CONTROL_GAINED", function() X.Tic() end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	if not ultimoTic then empezar() end
	N.Cada("nucleo.experiencia", X.CADA, X.Tic)
end)
