-- Alfa - Lya: lo que ya te contó esta semana (1.4.3, 71). toxic3000 / La Jauría.
-- GPL-3.0.
--
--   Lya recuerda lo que te dijo: un dato de la zona, una plática (lore, tu
--   gente, un consejo de amiga) o un comentario del momento no se repite en la
--   misma semana (7 días). Lo que le pides con clic sí lo dice (lo pediste), y
--   lo importante (morir, subir de nivel, tus logros) siempre sale.
--   1.8.0: cubre también cada frase de Frases.lua (saludos, ánimos, salchichas,
--   despedidas, también las de lo importante): al elegir, Cerebro.lua salta las
--   que ya dijo esta semana y, si ya las dijo todas, esa frase no sale (el
--   aviso con el dato, como el de tu cuerpo al morir, sí).
--   Por personaje: N.DatosPersonaje("lya").semana = { [texto] = cuándo }, con
--   las 300 más nuevas como mucho; lo de hace más de 7 días se olvida solo.
--   Charla.lua también lo usa al elegir: lo dicho esta semana no se vuelve a
--   elegir sin pedirlo (si ya contó todo, se calla un rato en vez de repetir).
--
--   Me.Aplica(c) -> bool   Me.EstaSemana(texto) -> bool   Me.Anotar(texto)
--   Me.Reciente(t) -> bool (una hora guardada: ¿de esta semana?)   Me.Olvidar()

local ADDON, M = ...
local N = AlfaNucleo
local ID = M.ID

local type, tonumber, pairs = type, tonumber, pairs

local Me = {}
M.Memoria = Me

Me.SEMANA = 7 * 24 * 3600
Me.MAX = 300

-- Las clases de globo que cuentan (las demás ya tienen sus reglas: los
-- consejos salen 3 veces, lo de tu historia una vez).
local CLASES = { charla = true, dato = true, momento = true }
-- Y las frases sueltas del ánimo, el cariño y el ambiente (Frases.lua).
local PREFIJOS = { animo = true, carino = true, ambiente = true }

local function reloj() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

local function libro()
	local d = N.DatosPersonaje(ID)
	d.semana = type(d.semana) == "table" and d.semana or {}
	return d.semana
end

function Me.Aplica(c)
	if type(c) ~= "table" or type(c.texto) ~= "string" then return false end
	if c.semana == false then return false end
	if c.clase and CLASES[c.clase] then return true end
	local cat = type(c.id) == "string" and c.id:match("^(%a+)") or ""
	if PREFIJOS[cat] then return true end
	-- 1.8.0: y toda frase de Frases.lua (saludos, ánimos, salchichas, despedidas…):
	-- ninguna se repite en la semana (Cerebro.lua, decirDe).
	if type(M.FRASES) == "table" and type(M.FRASES[cat]) == "table" then return true end
	return c.semana == true
end

function Me.Reciente(t)
	t = tonumber(t)
	return t ~= nil and t > 1 and reloj() - t < Me.SEMANA
end

function Me.EstaSemana(texto)
	if type(texto) ~= "string" then return false end
	return Me.Reciente(libro()[texto])
end

-- Poda: lo viejo fuera; si aún sobran, las más viejas.
local function podar(l)
	local n, viejo, viejoT = 0, nil, nil
	for k, t in pairs(l) do
		if not Me.Reciente(t) then l[k] = nil else n = n + 1 end
	end
	while n > Me.MAX do
		viejo, viejoT = nil, nil
		for k, t in pairs(l) do if not viejoT or t < viejoT then viejo, viejoT = k, t end end
		if not viejo then break end
		l[viejo] = nil
		n = n - 1
	end
	return n
end

local anotadas = 0
function Me.Anotar(texto)
	if type(texto) ~= "string" or texto == "" then return end
	local l = libro()
	l[texto] = reloj()
	anotadas = anotadas + 1
	if anotadas % 25 == 1 then podar(l) end
end

function Me.Cuantas() return podar(libro()) end
function Me.Olvidar() N.DatosPersonaje(ID).semana = {} end
