-- Alfa - Rutas: la flecha «a pie o en montura» (1.4.3, 36). toxic3000 / La Jauría. GPL-3.0.
--
-- El camino de la flecha (Nav/Travel.lua del motor) pone precio a cada tramo
-- a pie como si corrieras sin montura: con montura, un vuelo corto o esperar
-- el barco sale «más rápido» que cabalgar, y no lo es. Un ajuste elige cómo
-- vas (rutas.montura):
--   "auto"     (de fábrica) en montura si vas montado al armar el camino;
--   "pie"      siempre a pie (lo de antes);
--   "montura"  siempre en montura (aunque te bajes un momento).
-- En montura, cada tramo a pie cuesta lo que tardarías montado (la velocidad
-- de tu montura, o 60 % más rápido si no se sabe), así el camino prefiere
-- cabalgar a esperar un transporte que apenas ahorra. Solo cambia la
-- elección del camino (Travel.WalkCostHook): los tiempos que ves siguen
-- siendo los de verdad. Un tramo a pie muy largo (más de LARGO yardas) no se
-- abarata: en línea recta puede cruzar agua, y nadar no va a la velocidad
-- de la montura. Al cambiar el ajuste, o al montarte o bajarte en "auto",
-- el camino se vuelve a armar (Travel.Replan; nunca en combate).
--
--   Mt.Modo() -> "auto" | "pie" | "montura"     Mt.Cambiar(modo)
--   Mt.EnMontura() -> bool       (lo que usa el camino ahora)
--   Mt.Factor() -> n (0..1)      lo que se multiplica el costo a pie
--   Mt.Costo(walk, costo) -> costo   (el gancho; para el banco)

local ADDON, M = ...
local A, L, N = M.A, M.L, M.N
local Mt = {}
M.Montura = Mt

N.Fabrica(M.ID, { montura = "auto" })

local type, pcall, rawget, sqrt = type, pcall, rawget, math.sqrt

local CORRER = 7         -- yd/s sin montura (la del motor)
local MONTADO = 1.6      -- 60 % más rápido: la primera montura
local LARGO = 2500       -- yardas: un tramo recto más largo no se abarata
local MODOS = { auto = true, pie = true, montura = true }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function Mt.Modo()
	local m = N.Ajuste(M.ID .. ".montura")
	return MODOS[m] and m or "auto"
end

local function montado()
	local fn = rawget(_G, "IsMounted")
	if type(fn) ~= "function" then return false end
	local ok, si = pcall(fn)
	return ok and N.Si(si) or false
end

function Mt.EnMontura()
	local m = Mt.Modo()
	if m == "montura" then return true end
	if m == "pie" then return false end
	return montado()
end

-- La velocidad de tu montura (montado: la de correr que da el juego; si no
-- se puede leer o no vas montado, la de una montura de nivel 40).
local function velocidad()
	if montado() and type(GetUnitSpeed) == "function" then
		local ok, _, correr = pcall(GetUnitSpeed, "player")
		correr = ok and N.LeerNumero(correr) or nil
		if correr and correr > CORRER * 1.2 and correr < CORRER * 4 then return correr end
	end
	return CORRER * MONTADO
end

-- El planificador llama al gancho miles de veces por camino: el factor se
-- mira una vez y vale un momento (VALE segundos) o hasta cambiar el ajuste.
local VALE = 1
local guardado, cuando = nil, -10
function Mt.Factor()
	local t = GetTime and GetTime() or 0
	if guardado and t - cuando < VALE then return guardado end
	guardado, cuando = Mt.FactorAhora(), t
	return guardado
end
function Mt.Olvidar() guardado = nil end

function Mt.FactorAhora()
	if not Mt.EnMontura() then return 1 end
	local f = CORRER / velocidad()
	if f < 0.25 then f = 0.25 elseif f > 1 then f = 1 end
	return f
end

function Mt.Costo(walk, costo)
	if type(costo) ~= "number" then return costo end
	local f = Mt.Factor()
	if f >= 1 then return costo end
	if type(walk) == "table" and type(walk.from) == "table" and type(walk.to) == "table" then
		local a, b = walk.from, walk.to
		if a.c ~= b.c then return costo end
		local dx, dy = (a.wx or 0) - (b.wx or 0), (a.wy or 0) - (b.wy or 0)
		if sqrt(dx * dx + dy * dy) > LARGO then return costo end
	end
	return costo * f
end

local function replan()
	Mt.Olvidar()
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("rutas.montura", replan) end
		return
	end
	local T = A.Nav and A.Nav.travel
	local Nav = N.Viaje
	if T and type(T.Replan) == "function" and Nav and Nav.DestinoActual and Nav.DestinoActual() then pcall(T.Replan) end
end
Mt.Replan = replan

-- avisar: dilo (desde el menú de la flecha).
function Mt.Cambiar(modo, avisar)
	if not MODOS[modo] then return false end
	N.PonerAjuste(M.ID .. ".montura", modo)
	Mt.Olvidar()
	if avisar then
		M.Aviso(L["Camino de la flecha"], string.format(L["Ahora el camino se piensa %s."], L[Mt.NOMBRE[modo]]) .. " "
			.. L["Con otro clic en este renglón del menú, pasa al siguiente modo."], { icono = "ic-flecha", duracion = 8 })
	end
	return true
end

-- El gancho del motor (una vez).
local puesto = false
local function poner()
	if puesto then return end
	local T = A.Nav and A.Nav.travel
	if T and type(T.WalkCostHook) == "function" then
		T.WalkCostHook(function(walk, costo) return Mt.Costo(walk, costo) end)
		puesto = true
	end
end
Mt.Poner = poner
poner()
N.AlConectar(poner)

N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".montura" then replan() end
end)

-- En "auto", montarte o bajarte cambia el camino (un momento después, una vez).
local antes
N.Evento("PLAYER_MOUNT_DISPLAY_CHANGED", function()
	if Mt.Modo() ~= "auto" then return end
	local ahora = montado()
	if ahora == antes then return end
	antes = ahora
	if N.Una then N.Una("rutas.montura", 2, replan) else replan() end
end)

-- El texto del modo, para el menú de la flecha y los ajustes.
Mt.NOMBRE = { auto = "según vayas", pie = "a pie", montura = "en montura" }
function Mt.Siguiente()
	local m = Mt.Modo()
	return (m == "auto" and "montura") or (m == "montura" and "pie") or "auto"
end
