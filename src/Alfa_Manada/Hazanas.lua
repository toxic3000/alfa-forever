-- Alfa - La Jauría: las hazañas de la manada (1.4.3). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- OJO: esto NO son las insignias de personas (Insignias.lua, I.LISTA: el lobo
-- en oro o en verde que Toxic pone a mano, con permiso de cada persona). Las
-- hazañas son de lo que TÚ haces con la manada y se ganan jugando, sin lista ni
-- permiso de nadie: tu primer jefe con alguien de tu hermandad, cien misiones
-- entregadas en grupo, diez compañeros de caza... Cada una sale una vez, con un
-- festejo, y queda en «La manada esta semana» (Semana.lua). Son solo tuyas y
-- solo visuales: nada se envía a nadie y nadie más las ve.
--
-- Se guardan por personaje (N.DatosPersonaje("manada").hazanas = { [clave] =
-- { n, hecha = momento } }). Ajuste manada.hazanas (de fábrica, sí).
--
--   Hz.LISTA = { { clave, titulo, texto, meta, icono } }
--   Hz.Lista() -> { { clave, titulo, texto, n, meta, hecha } } ; Hz.Sumar(clave, n) -> true si se ganó
--   Hz.Hechas() -> n ; Hz.ConManada() -> bool (en tu grupo hay alguien de tu hermandad)

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local Hz = {}
M.Hazanas = Hz

local type, pairs, ipairs, tonumber, format, pcall = type, pairs, ipairs, tonumber, string.format, pcall

N.Fabrica(ID, { hazanas = true })
local function activo() return N.Get(ID, "hazanas") ~= false end

Hz.LISTA = {
	{ clave = "jefe", titulo = "Primer jefe juntos", texto = "Venciste a un jefe con alguien de tu hermandad en el grupo.", meta = 1, icono = "ic-mazmorra" },
	{ clave = "misiones", titulo = "Cien misiones en manada", texto = "Entregaste 100 misiones estando en un grupo.", meta = 100, icono = "ic-misiones" },
	{ clave = "mazmorras", titulo = "Diez mazmorras en manada", texto = "Entraste a 10 mazmorras con alguien de tu hermandad.", meta = 10, icono = "ic-mazmorra" },
	{ clave = "companeros", titulo = "Diez compañeros de caza", texto = "Cazaste con 10 personas distintas.", meta = 10, icono = "ic-manada" },
	{ clave = "mentor", titulo = "Le echaste la mano", texto = "Fuiste mentor de un lobo nuevo, o tuviste uno.", meta = 1, icono = "ic-manada" },
}
local POR_CLAVE = {}
for _, h in ipairs(Hz.LISTA) do POR_CLAVE[h.clave] = h end

Hz.version = 0
local function cambio()
	Hz.version = Hz.version + 1
	if M.Avisar then M.Avisar() end
end

local function datos()
	local d = N.DatosPersonaje(ID)
	if type(d.hazanas) ~= "table" then d.hazanas = {} end
	return d.hazanas
end

function Hz.Lista()
	local out, d = {}, datos()
	for _, h in ipairs(Hz.LISTA) do
		local x = type(d[h.clave]) == "table" and d[h.clave] or {}
		out[#out + 1] = { clave = h.clave, titulo = L[h.titulo], texto = L[h.texto], icono = h.icono,
			n = math.min(tonumber(x.n) or 0, h.meta), meta = h.meta, hecha = x.hecha }
	end
	return out
end

function Hz.Hechas()
	local n = 0
	for _, x in pairs(datos()) do if type(x) == "table" and x.hecha then n = n + 1 end end
	return n
end

local function festejar(h)
	if M.Semana and M.Semana.Anotar then N.Intentar("manada.semana.Anotar", M.Semana.Anotar, "h", nil, L[h.titulo], true) end
	if M.U and M.U.Aviso then
		M.U.Aviso({ titulo = format(L["¡Hazaña de la manada: %s!"], L[h.titulo]), texto = L[h.texto],
			lobo = "aullando", icono = h.icono, duracion = 12, detalle = true })
	end
end

-- Suma `n` (o pone el total con `total`): true si con esto se ganó.
function Hz.Sumar(clave, n, total)
	if not activo() then return false end
	local h = POR_CLAVE[clave]
	if not h then return false end
	local d = datos()
	local x = type(d[clave]) == "table" and d[clave] or {}
	d[clave] = x
	if x.hecha then return false end
	local antes = tonumber(x.n) or 0
	if total then x.n = math.max(antes, tonumber(total) or 0)
	else x.n = antes + (tonumber(n) or 1) end
	if x.n >= h.meta then
		x.hecha = U.Reloj()
		cambio()
		festejar(h)
		return true
	end
	-- 1.5.6 (R6): la vuelta de cada minuto vuelve a poner el mismo total: sin
	-- cambio, nada que repintar (antes rehacía la página de La Jauría cada minuto).
	if x.n ~= antes then cambio() end
	return false
end

-- ¿En tu grupo hay alguien de tu hermandad?
function Hz.ConManada()
	if not N.SiJuego(rawget(_G, "IsInGroup")) then return false end
	local mi = rawget(_G, "UnitIsInMyGuild")
	if type(mi) ~= "function" then return false end
	local raid = N.SiJuego(rawget(_G, "IsInRaid"))
	for i = 1, raid and 40 or 4 do
		local u = (raid and "raid" or "party") .. i
		if N.SiJuego(rawget(_G, "UnitExists"), u) and not N.SiJuego(rawget(_G, "UnitIsUnit"), u, "player") and N.SiJuego(mi, u) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Cuándo
---------------------------------------------------------------------------

local jefeEn = {} -- encuentro -> momento (ENCOUNTER_END y BOSS_KILL llegan juntos)
local function jefe(encId, exito)
	if not activo() or exito == false then return end
	local llave = tostring(U.Leer(encId) or "?")
	local t = U.Ahora()
	if jefeEn[llave] and t - jefeEn[llave] < 30 then return end
	jefeEn[llave] = t
	if Hz.ConManada() then Hz.Sumar("jefe", 1) end
end
Hz.Jefe = jefe

N.Evento("ENCOUNTER_END", function(_, encId, _, _, _, exito)
	exito = U.Leer(exito)
	if exito == 1 or exito == true then jefe(encId, true) end
end)
N.Evento("BOSS_KILL", function(_, encId) jefe(encId, true) end)

N.Evento("QUEST_TURNED_IN", function()
	if activo() and N.SiJuego(rawget(_G, "IsInGroup")) then Hz.Sumar("misiones", 1) end
end)

local mazmorraEn = {}
N.Evento("PLAYER_ENTERING_WORLD", function()
	if not activo() then return end
	-- Al rato: la lista del grupo llega después de la pantalla de carga.
	N.Una("manada.hazanas.mazmorra", 5, function()
		local ok, dentro, tipo = pcall(IsInInstance)
		if not (ok and U.Leer(dentro) and U.Leer(tipo) == "party") or not Hz.ConManada() then return end
		local okN, nombre = pcall(GetInstanceInfo)
		nombre = okN and U.Leer(nombre) or "?"
		local t = U.Reloj()
		if mazmorraEn[nombre] and t - mazmorraEn[nombre] < 7200 then return end
		mazmorraEn[nombre] = t
		Hz.Sumar("mazmorras", 1)
	end)
end)

-- Los compañeros y el mentor se miran en la vuelta de La Jauría (cada minuto).
local function revisar()
	if not activo() then return end
	-- (1.4.4) Solo quien cazó contigo (veces > 0): a quien solo le dejaste una nota no cuenta.
	if M.Companeros and M.Companeros.Lista then
		local n = 0
		for _, x in ipairs(M.Companeros.Lista()) do if (tonumber(x.veces) or 0) > 0 then n = n + 1 end end
		Hz.Sumar("companeros", nil, n)
	end
	local Me = M.Mentor
	if Me and ((Me.Mentor and Me.Mentor()) or (Me.Aprendices and #Me.Aprendices() > 0)) then Hz.Sumar("mentor", nil, 1) end
end
Hz.Revisar = revisar

N.AlConectar(function() M.Cada("manada.hazanas", 60, revisar) end)

AlfaManada = type(rawget(_G, "AlfaManada")) == "table" and rawget(_G, "AlfaManada") or {}
function AlfaManada.Hazanas() return Hz.Lista() end
