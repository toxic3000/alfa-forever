-- Alfa - Lya: Lya comenta tu ficha (1.4.3, 72). toxic3000 / La Jauría. GPL-3.0.
--
--   Al abrir tu ficha (/alfa ficha, Alfa_Inicio/Ficha.lua), Lya mira lo
--   mismo que tú y dice una sola cosa, la que más importa ahora:
--     1. tu montura, si ya va cerca o ya puedes (AlfaInicio.Montura);
--     2. tu equipo gastado;
--     3. un oficio a punto de topar su rango (que busques a tu instructor) o
--        recién llegado al máximo;
--     4. tu descanso lleno;
--     5. si no hay nada, un cumplido.
--   Cada tema, una vez al día (N.DatosPersonaje("lya").fichaDicho[tema] = fecha).
--   Lo abriste tú, así que cuenta como pedido (sale aunque esté en «pocos»);
--   nunca en combate (Cerebro).
--
--   Tf.Elegir(d) -> tema, texto | nil    AlfaLya.ComentarFicha(d) -> true si habló

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local type, tonumber, ipairs, pcall, rawget, format = type, tonumber, ipairs, pcall, rawget, string.format

local Tf = {}
M.TuFicha = Tf

local function fecha() return date and date("%Y-%m-%d") or "?" end
local function dichos()
	local d = N.DatosPersonaje(ID)
	d.fichaDicho = type(d.fichaDicho) == "table" and d.fichaDicho or {}
	return d.fichaDicho
end

local function montura()
	local I = rawget(_G, "AlfaInicio")
	if not (type(I) == "table" and type(I.Montura) == "function") then return nil end
	local ok, e = pcall(I.Montura)
	return ok and type(e) == "table" and e.meta and e or nil
end

local function niveles(n) return N.Plural(n, L["%d nivel"], L["%d niveles"]) end

-- -> tema, texto (lo primero que aplica y que no dijo hoy) | nil
function Tf.Elegir(d)
	d = type(d) == "table" and d or {}
	local hoy = fecha()
	local ya = dichos()
	local function libre(tema) return ya[tema] ~= hoy end
	-- 1. La montura
	local e = montura()
	if e and libre("montura") then
		local epica = e.meta.epica
		if e.listo then
			return "montura", epica and L["¡Ya puedes tener tu montura épica! Vamos por ella: quiero correr a tu lado más rápido que nunca."]
				or L["¡Ya puedes tener tu montura! Ve con tu maestro de equitación y luego me llevas de paseo."]
		end
		if e.faltanNiveles == 0 and not e.meta.clase and e.faltaOro <= e.meta.oro * 0.25 then
			return "montura", format(L["¡Ya casi tienes tu montura! Solo te faltan %s de oro."], N.Dinero(e.faltaOro, true))
		end
		if e.faltanNiveles > 0 and e.faltanNiveles <= 2 then
			return "montura", format(L["¡Ya casi tienes tu montura! Te faltan %s. Ve juntando oro desde ahora."], niveles(e.faltanNiveles))
		end
	end
	-- 2. El equipo
	local dur = tonumber(d.durabilidad)
	if dur and dur < 35 and libre("equipo") then
		return "equipo", format(L["Tu equipo está al %d %%. Antes de la próxima pelea, pasemos con alguien que lo repare."], dur)
	end
	-- 3. Tus oficios
	for _, o in ipairs(type(d.oficios) == "table" and d.oficios or {}) do
		local r, m = tonumber(o.r), tonumber(o.m)
		if r and m and type(o.nombre) == "string" then
			if r >= 300 and libre("oficio" .. tostring(o.linea)) then
				return "oficio" .. tostring(o.linea), format(L["¡Tu %s está al máximo! Eso no lo logra cualquiera."], o.nombre)
			end
			if m < 300 and r >= m - 5 and libre("rango" .. tostring(o.linea)) then
				return "rango" .. tostring(o.linea), format(L["Tu %s ya casi llega a %d: busca a tu instructor para aprender el siguiente rango."], o.nombre, m)
			end
		end
	end
	-- 4. El descanso
	local xp = type(d.xp) == "table" and d.xp or nil
	if xp and not xp.maximo and (tonumber(xp.descansada) or 0) >= 1.49 and libre("descanso") then
		return "descanso", L["Traes el descanso lleno: lo que cacemos da el doble por un buen rato. ¡Vámonos!"]
	end
	-- 5. Un cumplido
	if libre("cumplido") then
		local n = tonumber(d.nivel)
		return "cumplido", n and format(L["Mírate nada más: nivel %d y cada día más fuerte. Me da gusto cazar contigo."], n)
			or L["Mírate nada más: cada día más fuerte. Me da gusto cazar contigo."]
	end
	return nil
end

function Tf.Comentar(d)
	local Ce = M.Cerebro
	if not (Ce and Ce.Decir and Ce.Activa()) then return false end
	local tema, texto = Tf.Elegir(d)
	if not tema then return false end
	local ok = Ce.Decir({ texto = texto, pedido = true, cara = tema == "montura" and "feliz" or "atenta", salto = tema == "montura" or nil,
		segundos = 10, lineas = 4, ancho = 340 })
	if ok == true then dichos()[tema] = fecha() end
	return ok == true
end
