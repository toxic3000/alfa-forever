-- Alfa - Inicio: «Para ti ahora» en Hoy (1.4.3). toxic3000 / La Jauría. GPL-3.0.
--
--   Una parte de Hoy (debajo de Alertas) con lo que te toca a ti en este
--   momento, cada cosa con su botón y su «Ahora no» (la ×):
--     * Lo nuevo para ti (21): lo de la versión nueva que te sirve por tu
--       clase, tus oficios y tu nivel (AlfaLya.LoNuevoParaTi), los primeros 7
--       días de la versión;
--     * Lo esencial en un minuto (22): con un personaje de nivel 1 a 3 que aún
--       no lo vio (AlfaLya.Esencial);
--     * Los ajustes para tu nivel (27): lo que Lya te ofreció al llegar a 10,
--       20, 40 o 60 y no contestaste (AlfaLya.AjustesNivel);
--     * Tu plan de 30 minutos (73): lo que más te conviene hacer ahora, armado
--       con «¿Cuánto tiempo tienes?» (Tiempo.lua) y empezado de un clic;
--     * Tu montura (74): lo que te falta y cuánto cuesta (Montura.lua);
--     * 1.5.7: la fiesta de hoy, la historia de Forever que llevas y el reto
--       del Legado más a la mano (de Alfa_Rutas: AlfaRuta.*Tarjeta, Pt.FOREVER).
--   Sin nada, la parte no sale. Su lugar se cambia en «Acomodar Hoy» (paraTi).
--
--   Pt.Tarjetas() -> { tarjeta, ... }   Pt.PlanCorto() -> plan | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, tonumber, tostring, ipairs, pcall, rawget, format, concat = type, tonumber, tostring, ipairs, pcall, rawget, string.format, table.concat

local Pt = {}
M.ParaTi = Pt

local DIAS_NUEVO = 7 * 24 * 3600
local DOT = "  \194\183  "

local function lya(nombre)
	local Ly = rawget(_G, "AlfaLya")
	local fn = type(Ly) == "table" and Ly[nombre]
	return type(fn) == "function" and fn or nil
end
local function llamar(fn, ...)
	if not fn then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	N.Error(a)
	return nil
end
local function relayout() local P = M.Pagina if P and P.Relayout then P.Relayout() end end
local function descartar(clave) return K.Descartado and { clave = clave, alDescartar = relayout } or nil end
local function oculto(clave) return K.Descartado and K.Descartado(clave) or false end
local function nivel()
	local n = UnitLevel and UnitLevel("player")
	if issecretvalue and issecretvalue(n) then return 1 end
	return tonumber(n) or 1
end

---------------------------------------------------------------------------
-- 21. Lo nuevo para ti
---------------------------------------------------------------------------
local function version() return type(N.version) == "string" and N.version or nil end

-- Desde cuándo tienes esta versión (por personaje; la primera vez que la ves).
function Pt.DesdeVersion()
	local v = version()
	if not v then return nil end
	local db = N.DatosPersonaje("inicio")
	if type(db.loNuevo) ~= "table" or db.loNuevo.version ~= v then
		db.loNuevo = { version = v, desde = time and time() or 0 }
	end
	return db.loNuevo.desde, v
end

local function loNuevo(lista)
	local fn = lya("LoNuevoParaTi")
	local desde, v = Pt.DesdeVersion()
	if not (fn and desde and v) then return end
	if (time and time() or 0) - desde > DIAS_NUEVO then return end
	local clave = "hoy.lonuevo." .. v
	if oculto(clave) then return end
	-- 1.9.0 (1): viniendo de varias versiones atrás, UNA tarjeta (lo que más te sirve de todas) que abre el resumen.
	local B = rawget(_G, "AlfaBienvenida")
	local salto = type(B) == "table" and type(B.Salto) == "function" and llamar(B.Salto) or nil
	if type(salto) == "table" and type(salto.versiones) == "table" then
		local uno = llamar(fn, nil, 1, salto.versiones)
		local p = type(uno) == "table" and uno[1] or nil
		if p then
			lista[#lista + 1] = { clave = "lonuevo1", icono = p.icono or "ic-info", tono = "acento",
				sobre = format(L["Lo nuevo para ti desde la %s"], salto.desde or "?"), titulo = L["Lo que más te va a servir"], texto = p.texto,
				descartar = descartar(clave),
				accion = { texto = L["Ver"], icono = "ic-seguir", alClic = function() if B.Notas then K.Llamar(B.Notas) end end } }
		end
		return
	end
	local puntos = llamar(fn, nil, 2)
	if type(puntos) ~= "table" then return end
	for i, p in ipairs(puntos) do
		local t = { clave = "lonuevo" .. i, icono = p.icono or "ic-info", tono = "acento", sobre = format(L["Lo nuevo para ti en %s"], v),
			titulo = p.titulo or (i == 1 and L["Esto te va a servir"] or L["Y también"]), texto = p.texto, descartar = descartar(clave) }
		if type(p.ver) == "function" then t.accion = { texto = L["Ver"], icono = "ic-seguir", alClic = function() K.Llamar(p.ver) end } end
		lista[#lista + 1] = t
	end
end

---------------------------------------------------------------------------
-- 22. Lo esencial en un minuto
---------------------------------------------------------------------------
local function esencial(lista)
	if nivel() > 3 or oculto("hoy.esencial") then return end
	local pend = lya("EsencialPendiente")
	if not (pend and llamar(pend)) then return end
	lista[#lista + 1] = { clave = "esencial", icono = "ic-lobo", tono = "acento", titulo = L["Lo esencial en un minuto"],
		texto = L["Lya te enseña la flecha, Inicio, a ella misma y tu mapa: cuatro cositas y a cazar."],
		accion = { texto = L["Enséñame"], icono = "ic-seguir", alClic = function() N.CerrarVentana() llamar(lya("Esencial")) end },
		descartar = descartar("hoy.esencial") }
end

---------------------------------------------------------------------------
-- 27. Los ajustes para tu nivel
---------------------------------------------------------------------------
local function ajustesNivel(lista)
	local s = llamar(lya("AjustesNivel"))
	if type(s) ~= "table" or not s.nivel then return end
	lista[#lista + 1] = { clave = "ajustesNivel", icono = "ic-ajustes", tono = "acento", titulo = s.titulo, texto = s.texto,
		accion = { texto = L["Prepáralo"], icono = "ic-exito", alClic = function() llamar(lya("AplicarAjustesNivel"), s.nivel) relayout() end },
		secundaria = { texto = L["Ahora no"], alClic = function() llamar(lya("DescartarAjustesNivel"), s.nivel) relayout() end } }
end

---------------------------------------------------------------------------
-- 73. Tu plan de 30 minutos
---------------------------------------------------------------------------
local cache = { t = -1e9 }
function Pt.PlanCorto()
	local TM = M.Tiempo
	if not (TM and TM.Armar) then return nil end
	local t = GetTime and GetTime() or 0
	if t - cache.t < 30 and cache.plan then return cache.plan end -- se arma una vez cada 30 s (Hoy repinta cada segundo)
	local plan = llamar(TM.Armar, 30)
	cache.t, cache.plan = t, plan
	return plan
end
function Pt.Olvidar() cache = { t = -1e9 } end

local function planCorto(lista)
	local TM = M.Tiempo
	if not TM or N.Get("inicio", "horaPlan") == false or oculto("hoy.plan30") then return end
	if TM.Actual and TM.Actual() then return end -- ya tienes un plan en marcha
	if InCombatLockdown and InCombatLockdown() then return end
	local plan = Pt.PlanCorto()
	if type(plan) ~= "table" or type(plan.pasos) ~= "table" or #plan.pasos == 0 then return end
	local partes = {}
	for i = 1, math.min(3, #plan.pasos) do
		local titulo = TM.Textos and select(1, TM.Textos(plan.pasos[i])) or nil
		if type(titulo) == "string" and titulo ~= "" then partes[#partes + 1] = titulo end
	end
	if #partes == 0 then return end
	lista[#lista + 1] = { clave = "plan30", icono = "ic-reloj", tono = "acento", titulo = L["Tu plan de 30 minutos"],
		texto = concat(partes, DOT),
		ayuda = L["Lo que más te conviene hacer ahora, en orden y con sus minutos. «Empezar» pone la flecha en el primer paso."],
		accion = { texto = L["Empezar"], icono = "ic-seguir", alClic = function()
			local p = llamar(TM.Armar, 30)
			if p and TM.Empezar then llamar(TM.Empezar, p) end
			Pt.Olvidar()
			relayout()
		end },
		descartar = descartar("hoy.plan30") }
end

---------------------------------------------------------------------------
-- 74. Tu montura
---------------------------------------------------------------------------
local function montura(lista)
	local Mo = M.Montura
	if not Mo or oculto("hoy.montura") then return end
	local t = llamar(Mo.Tarjeta)
	if type(t) ~= "table" then return end
	t.descartar = descartar("hoy.montura")
	lista[#lista + 1] = t
end

---------------------------------------------------------------------------
-- 1.4.9 (R26): lo que te queda aquí. De tu registro, las misiones de la zona
-- donde estás (las de su encabezado), sin las listas para entregar: si alguna
-- todavía da experiencia, «Te quedan 4 misiones aquí»; si todas ya son grises
-- (AlfaDatos.NivelGris), «Aquí todo es gris» y la zona que sigue en tu camino
-- al 60 (Camino.lua). Una vez cada 30 s, nunca en combate.
--   Pt.Aqui() -> { zona, verdes, grises, sigue } | nil
---------------------------------------------------------------------------
local aqui = { t = -1e9 }
function Pt.OlvidarAqui() aqui = { t = -1e9 } end

local function grisDe(nv)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.NivelGris) == "function" then
		local ok, g = pcall(AD.NivelGris, nv)
		if ok and type(g) == "number" then return g end
	end
	if nv <= 5 then return 0 end
	if nv <= 39 then return nv - math.floor(nv / 10) - 5 end
	if nv <= 59 then return nv - math.floor(nv / 5) - 1 end
	return nv - 9
end

local function zonaSiguiente(zona)
	local Ca = M.Camino
	if not (Ca and Ca.Tramos) then return nil end
	local tramos = llamar(Ca.Tramos)
	if type(tramos) ~= "table" then return nil end
	for _, t in ipairs(tramos) do
		local z = type(t) == "table" and (t.zona or t.titulo) or nil
		if type(z) == "string" and z ~= "" and z ~= zona then return z end
	end
	return nil
end

function Pt.Aqui()
	local t = GetTime and GetTime() or 0
	if t - aqui.t < 30 then return aqui.r end
	if InCombatLockdown and InCombatLockdown() then return aqui.r end
	aqui.t, aqui.r = t, nil
	local Q = rawget(_G, "C_QuestLog")
	if type(Q) ~= "table" or type(Q.GetNumQuestLogEntries) ~= "function" or type(Q.GetInfo) ~= "function" then return nil end
	local zona = N.Leer(GetZoneText and GetZoneText())
	if type(zona) ~= "string" or zona == "" then zona = N.Leer(GetRealZoneText and GetRealZoneText()) end
	if type(zona) ~= "string" or zona == "" then return nil end
	local gris = grisDe(nivel())
	local n = N.LeerNumero(llamar(Q.GetNumQuestLogEntries)) or 0
	local enZona, verdes, grises = false, 0, 0
	for i = 1, math.min(n, 80) do
		local info = llamar(Q.GetInfo, i)
		if type(info) == "table" then
			if N.Leer(info.isHeader) == true then
				enZona = N.Leer(info.title) == zona
			elseif enZona then
				local q = N.LeerNumero(info.questID)
				local lvl = N.LeerNumero(info.level)
				local lista = q and type(Q.IsComplete) == "function" and N.Leer(llamar(Q.IsComplete, q)) == true
				if q and lvl and not lista then
					if lvl > gris then verdes = verdes + 1 else grises = grises + 1 end
				end
			end
		end
	end
	if verdes == 0 and grises == 0 then return nil end
	aqui.r = { zona = zona, verdes = verdes, grises = grises, sigue = verdes == 0 and zonaSiguiente(zona) or nil }
	return aqui.r
end

local function loDeAqui(lista)
	local x = Pt.Aqui()
	if not x then return end
	local clave = "hoy.aqui." .. x.zona
	if oculto(clave) then return end
	if x.verdes > 0 then
		lista[#lista + 1] = { clave = "aqui", icono = "ic-misiones", tono = "acento",
			titulo = N.Plural(x.verdes, L["Te queda %d misión aquí"], L["Te quedan %d misiones aquí"]),
			texto = format(L["Todavía dan experiencia: termínalas antes de dejar %s."], x.zona), descartar = descartar(clave) }
	elseif x.grises > 0 then
		lista[#lista + 1] = { clave = "aqui", icono = "ic-misiones", tono = "aviso", titulo = L["Aquí todo es gris"],
			texto = x.sigue and format(L["Lo que llevas en %s ya casi no da experiencia: sube a %s."], x.zona, x.sigue)
				or format(L["Lo que llevas en %s ya casi no da experiencia: busca una zona de tu nivel."], x.zona),
			descartar = descartar(clave) }
	end
end

---------------------------------------------------------------------------
-- 1.5.7 (C7, C6, C8): lo propio de Forever, de Rutas (AlfaRuta): la historia
-- que llevas, el reto del Legado más a la mano y la fiesta de hoy. Cada una es
-- una sola tarjeta (o ninguna), con su «Ahora no»; las arma Rutas con su caché
-- de 30 s (Hoy repinta cada segundo). Nunca en combate.
---------------------------------------------------------------------------
Pt.FOREVER = { "FiestaTarjeta", "HistoriaTarjeta", "LegadoTarjeta" }
local function deForever(lista)
	if InCombatLockdown and InCombatLockdown() then return end
	local R = rawget(_G, "AlfaRuta")
	if type(R) ~= "table" then return end
	for _, nombre in ipairs(Pt.FOREVER) do
		local t = type(R[nombre]) == "function" and llamar(R[nombre]) or nil
		if type(t) == "table" and t.titulo then
			local clave = type(t.descartarClave) == "string" and t.descartarClave or ("hoy." .. tostring(t.clave or nombre))
			if not oculto(clave) then
				t.descartarClave = nil
				t.descartar = descartar(clave)
				lista[#lista + 1] = t
			end
		end
	end
end

function Pt.Tarjetas()
	local lista = {}
	esencial(lista)
	ajustesNivel(lista)
	loNuevo(lista)
	planCorto(lista)
	montura(lista)
	loDeAqui(lista) -- 1.4.9 (R26)
	deForever(lista) -- 1.5.7 (C7, C6, C8)
	-- 1.5.7 (oficios, C9): «¿Qué oficio elijo?» (Comercio/Elegir.lua; cada 30 s, nunca en combate)
	local Co = rawget(_G, "AlfaComercio")
	local el = type(Co) == "table" and type(Co.ElegirTarjeta) == "function" and llamar(Co.ElegirTarjeta) or nil
	if type(el) == "table" and el.titulo then el.descartar = descartar("hoy.elegirOficio") lista[#lista + 1] = el end
	return lista
end
