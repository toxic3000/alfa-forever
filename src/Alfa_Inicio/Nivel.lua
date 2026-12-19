-- Alfa - Inicio: el festejo de nivel (1.4.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Cada nivel es una fiesta de la manada. Al subir sale el anuncio grande de
-- Alfa (Kit/Anuncio.lua, estilo «nivel»: el medallón dorado y las chispas)
-- con «¡Nivel 24!» y lo que ganaste: «+48 de vida · +35 de maná · +2 de
-- aguante...». Se va solo; un clic abre «Lo que ganaste», la ventana con todo:
-- tus cifras nuevas, lo nuevo en tu instructor y lo que conviene hacer ahora
-- (tu punto de talento, ir a entrenar, la mazmorra que se abre).
--
-- Lo que ganaste: el juego lo dice en PLAYER_LEVEL_UP (nivel, vida, poder,
-- talentos, pvp, fuerza, agilidad, aguante, intelecto, espíritu; documentado
-- en referencia/ UnitDocumentation.lua). Si algo llega secreto o no llega, se
-- mide: UnitHealthMax / UnitPowerMax / UnitStat antes y después.
--
-- Lo nuevo en tu instructor: Alfa no trae una tabla de hechizos por nivel
-- (ni la copia de una web o de otro addon). La aprende del juego: cuando abres
-- a tu instructor de clase (TRAINER_SHOW) lee su lista (GetNumTrainerServices,
-- GetTrainerServiceInfo, GetTrainerServiceLevelReq: globales clásicas, sin
-- restricciones; las usa también Alfa_Rutas/Entrenador.lua) y guarda, por
-- clase y en la cuenta, cada hechizo con su rango y el nivel que pide. Los
-- nombres son los del juego (en tu idioma). Desde entonces, al subir te dice
-- qué hay nuevo. Sin visita, la ventana lo explica: «visítalo una vez y lo
-- aprendo». Nunca cambia los filtros del instructor (lee lo que muestra).
--
-- Una sola voz: el resumen de nivel de Núcleo (Momentos.lua) le pasa sus
-- partes (N.FestejoNivel) y no sale aparte; Lya solo aúlla (N.FestejoNivelCubre)
-- y el 60 de Lya (Festejos.lua) no sale encima. Al entrar al juego no sale
-- nada: se guarda en «Mientras entrabas» (N.GuardarAlEntrar). En combate,
-- en una pantalla de carga o con la animación del juego, espera (N.AlLibre).
-- Sin anuncios grandes (bienvenida.anuncios, la calma), lo que ganaste va en
-- el resumen de Núcleo (o en un aviso, si el resumen está apagado).
--
--   Nv.AlSubir(nivel, vida, poder, talentos, _, fue, agi, agu, int, esp)  (lo llama PLAYER_LEVEL_UP)
--   Nv.Ganancias(f) -> { { clave, n, texto } }    Nv.Linea(f) -> «+48 de vida · ...»
--   Nv.Aprender() -> cuántos hechizos leyó del instructor abierto (0: no era el de tu clase)
--   Nv.Instructor(nivel) -> { { n, r, l, texto } } | nil (nil: aún no conoce a tu instructor)
--   Nv.Abrir(nivel)   Nv.Ventana()   Nv.Festejo(nivel) -> el festejo   Nv.Ultimo() -> nivel
--   N.FestejoNivel(nivel, partes) -> bool   N.FestejoNivelCubre(nivel) -> bool
--   N.Proximos(n) -> lo que llega en tus próximos niveles y lo que cuesta (1.7.7, 22: la línea de Talentos)
-- Ajuste: inicio.festejoNivel (de fábrica, sí), en Hoy > Habilidades por entrenar.
-- Comando: /alfa nivel (la ventana del último festejo).
-- 1.4.9: C37 el último festejo se guarda una hora (N.DatosPersonaje("inicio")
-- .ultimoFestejo): /alfa nivel sigue sirviendo tras un /reload. C38 la lista
-- del instructor se vuelve a leer con TRAINER_UPDATE (al cambiar su filtro) y,
-- si el filtro esconde lo «No disponible», una pista (dos veces por personaje)
-- para que Alfa aprenda también lo de tus próximos niveles. C39 si te saltaste
-- un nivel (el anterior que Alfa vio, .nivelVisto, era más bajo), lo nuevo del
-- instructor es de todos los niveles que subiste: Nv.Instructor(nivel, desde).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, pairs, ipairs, pcall, tostring, rawget, next = type, pairs, ipairs, pcall, tostring, rawget, next
local format, floor, max, sort, concat = string.format, math.floor, math.max, table.sort, table.concat

local Nv = {}
M.Nivel = Nv

N.Fabrica("inicio", { festejoNivel = true })

local PUNTO = "  \194\183  "
local MAX_INSTRUCTOR = 600 -- hechizos guardados por clase como mucho
local PISTAS = 2           -- veces que el anuncio recuerda visitar al instructor

local function encendido() return N.Get("inicio", "festejoNivel") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function num(v) return N.LeerNumero(v) end
local function texto(v)
	v = N.Leer(v)
	return type(v) == "string" and v ~= "" and v or nil
end
local function ahora() return GetTime and GetTime() or 0 end
local function hora() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

-- Una función del juego por su nombre (nil si no existe); solo su primer valor.
local function uno(nombre, ...)
	local fn = rawget(_G, nombre)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if not ok then return nil end
	return v
end

local function miClase()
	local fn = rawget(_G, "UnitClass")
	if type(fn) ~= "function" then return nil end
	local ok, _, clase = pcall(fn, "player")
	return ok and texto(clase) or nil
end
local function idioma() return texto(uno("GetLocale")) or "?" end

---------------------------------------------------------------------------
-- Lo que ganaste
---------------------------------------------------------------------------
-- El poder de tu clase: 0 maná, 1 ira, 3 energía (Enum.PowerType).
local PODER = { [0] = L["+%d de maná"], [1] = L["+%d de ira"], [3] = L["+%d de energía"] }
local STATS = { -- UnitStat: 1 fuerza, 2 agilidad, 3 aguante, 4 intelecto, 5 espíritu
	{ clave = "fue", texto = L["+%d de fuerza"] }, { clave = "agi", texto = L["+%d de agilidad"] },
	{ clave = "agu", texto = L["+%d de aguante"] }, { clave = "int", texto = L["+%d de intelecto"] },
	{ clave = "esp", texto = L["+%d de espíritu"] },
}

-- 1.4.7 (C34): el poder de tu clase, no el de tu forma: un druida en oso
-- (ira) o en gato (energía) sube de maná, que es lo que da el nivel.
local SIEMPRE_MANA = { DRUID = true }
local function tipoPoder()
	if SIEMPRE_MANA[miClase() or ""] then return 0 end
	return num(uno("UnitPowerType", "player")) or 0
end
Nv.TipoPoder = tipoPoder

-- Tus cifras de ahora (para medir si el juego no dice cuánto subieron).
local function medir()
	local m = { vida = num(uno("UnitHealthMax", "player")), poder = num(uno("UnitPowerMax", "player", tipoPoder())) }
	for i, s in ipairs(STATS) do m[s.clave] = num(uno("UnitStat", "player", i)) end
	return m
end
local antes -- la última medida (al entrar, al cambiar de equipo y después de cada festejo)
local function anotarMedida() antes = medir() end

-- f = { vida, poder, talentos, fue, agi, agu, int, esp, medir = {clave = true} }
local function completar(f)
	if not f.medir or not next(f.medir) or not antes then return end
	local ya = medir()
	for c in pairs(f.medir) do
		local a, b = antes[c], ya[c]
		if a and b and b > a then f[c] = b - a end
	end
	f.medir = nil
end

function Nv.Ganancias(f)
	local out = {}
	if type(f) ~= "table" then return out end
	local function poner(clave, n, plantilla)
		n = num(n)
		if n and n > 0 then out[#out + 1] = { clave = clave, n = floor(n + 0.5), texto = format(plantilla, floor(n + 0.5)) } end
	end
	poner("vida", f.vida, L["+%d de vida"])
	local p = PODER[f.tipoPoder or 0]
	if p then poner("poder", f.poder, p) end
	for _, s in ipairs(STATS) do poner(s.clave, f[s.clave], s.texto) end
	local t = num(f.talentos)
	if t and t > 0 then
		out[#out + 1] = { clave = "talentos", n = t, texto = N.Plural(t, L["+%d punto de talento"], L["+%d puntos de talento"]) }
	end
	return out
end

function Nv.Linea(f)
	local partes = {}
	for _, g in ipairs(Nv.Ganancias(f)) do partes[#partes + 1] = g.texto end
	return #partes > 0 and concat(partes, PUNTO) or nil
end

---------------------------------------------------------------------------
-- Tu instructor (lo que Alfa aprende del juego)
---------------------------------------------------------------------------
local function guardado()
	local d = N.Datos("inicio")
	if type(d.instructor) ~= "table" then d.instructor = {} end
	return d.instructor
end

local function deMiClase()
	local clase = miClase()
	local c = clase and guardado()[clase]
	if type(c) ~= "table" or type(c.hechizos) ~= "table" then return nil end
	if c.idioma ~= idioma() then return nil end -- otro idioma: los nombres ya no son los tuyos
	return c
end

local function nombreCon(n, r) return r and format(L["%s (%s)"], n, r) or n end

-- Lo que el instructor muestra, si es el de tu clase. -> { { n, r, l } } | nil
local function leerLista()
	-- Un instructor de oficios o de mascotas no es el tuyo (C_Trainer.GetTrainerType: 2, 3).
	local CT = rawget(_G, "C_Trainer")
	if type(CT) == "table" and type(CT.GetTrainerType) == "function" then
		local ok, t = pcall(CT.GetTrainerType)
		t = ok and num(t) or nil
		if t == 2 or t == 3 then return nil end
	end
	if uno("IsTradeskillTrainer") then return nil end
	local total = num(uno("GetNumTrainerServices")) or 0
	local info = rawget(_G, "GetTrainerServiceInfo")
	if total <= 0 or type(info) ~= "function" then return nil end
	local lista, conRango, niveles, distintos = {}, 0, {}, 0
	for i = 1, total do
		local ok, nombre, rango, tipo = pcall(info, i)
		nombre, rango, tipo = ok and texto(nombre) or nil, ok and texto(rango) or nil, ok and texto(tipo) or nil
		if nombre and tipo ~= "header" then
			local l = num(uno("GetTrainerServiceLevelReq", i))
			if l and l > 0 then
				-- 1.5.0: s = ya lo sabes («used»); c = lo que cuesta (para «por aprender»).
				local costo = num(uno("GetTrainerServiceCost", i))
				lista[#lista + 1] = { n = nombre, r = rango, l = floor(l), s = tipo == "used" or nil,
					c = costo and costo > 0 and floor(costo) or nil }
				if rango then conRango = conRango + 1 end
				if not niveles[l] then niveles[l], distintos = true, distintos + 1 end
			end
		end
	end
	-- Un maestro de armas o de equitación también es «general»: su lista no
	-- trae rangos y casi no cambia de nivel. La de tu clase sí.
	if #lista == 0 or (conRango == 0 and distintos < 4) then return nil end
	return lista
end

function Nv.Aprender()
	if enCombate() then return 0 end
	local clase = miClase()
	if not clase then return 0 end
	local lista = leerLista()
	if not lista then return 0 end
	local todo = guardado()
	local c = todo[clase]
	if type(c) ~= "table" or type(c.hechizos) ~= "table" or c.idioma ~= idioma() then
		c = { idioma = idioma(), hechizos = {} }
		todo[clase] = c
	end
	local primera = next(c.hechizos) == nil
	local cuantos = 0
	for _ in pairs(c.hechizos) do cuantos = cuantos + 1 end
	for _, s in ipairs(lista) do
		local clave = s.n .. "|" .. (s.r or "")
		if not c.hechizos[clave] then cuantos = cuantos + 1 end
		if c.hechizos[clave] or cuantos <= MAX_INSTRUCTOR then c.hechizos[clave] = s end
	end
	c.visto = hora()
	if Nv.PistaFiltro then Nv.PistaFiltro() end -- 1.4.9 (C38)
	if primera and not c.avisado then
		c.avisado = true
		if K and K.Aviso then
			K.Aviso({ id = "inicio.instructor", titulo = L["Ya conozco a tu instructor"], icono = "ic-nivel", tono = "exito", prioridad = 3,
				texto = L["Ahora, cada vez que subas de nivel, te diré qué hay nuevo para ti en tu instructor."] })
		end
	end
	return #lista
end

function Nv.Instructor(nivel, desde)
	nivel = num(nivel)
	desde = num(desde) or nivel
	if desde and nivel and desde > nivel then desde = nivel end
	local c = deMiClase()
	if not (c and nivel and next(c.hechizos)) then return nil end
	local out = {}
	for _, s in pairs(c.hechizos) do
		if type(s) == "table" and type(s.l) == "number" and s.l >= desde and s.l <= nivel and type(s.n) == "string" then
			out[#out + 1] = { n = s.n, r = s.r, l = s.l, texto = nombreCon(s.n, s.r) }
		end
	end
	sort(out, function(a, b)
		if a.l ~= b.l then return a.l < b.l end
		return a.texto < b.texto
	end)
	return out
end

-- 1.5.0: lo que tu instructor de clase ya te puede enseñar (de todos tus
-- niveles hasta `nivel`), de lo que Alfa leyó en él: sin las listas del
-- motor. Lo que ya sabías al visitarlo no cuenta, y al aprenderlo allí su
-- lista se vuelve a leer (TRAINER_UPDATE).
--   N.PorAprender(nivel) -> n, costo, conocido   (conocido = false: Alfa aún no vio a tu instructor)
function Nv.PorAprender(nivel)
	nivel = num(nivel) or num(uno("UnitLevel", "player"))
	local c = deMiClase()
	if not (c and nivel and next(c.hechizos)) then return 0, 0, false end
	local n, costo = 0, 0
	for _, s in pairs(c.hechizos) do
		if type(s) == "table" and type(s.l) == "number" and s.l <= nivel and not s.s then
			n = n + 1
			costo = costo + (num(s.c) or 0)
		end
	end
	return n, costo, true
end
N.PorAprender = Nv.PorAprender

-- 1.8.3 (43): al subir, si el oro no alcanza para todo lo que tu instructor ya te puede enseñar, en qué orden conviene.
-- El orden sale de lo que Alfa leyó en tu instructor (nada de tablas por clase copiadas de otro lado) y de tus barras:
--   1. lo que ya tienes en tus barras (el mismo hechizo, un rango menor: el nuevo rango mejora lo que ya usas);
--   2. lo de nivel más alto (lo más reciente);   3. lo más barato primero (así caben más).
-- No sabe lo que usas más que lo que ves en tus barras: lo dice («empieza por lo que ya usas»).
--   Nv.Orden(nivel[, oro]) -> { primeros = { {n, r, c, texto, barra} }, despues = {...}, costo, oro, falta } | nil, por
--       por: "instructor" (Alfa aún no lo ve) | "nada" (no hay nada por aprender) | "alcanza" (el oro alcanza para todo)
--   Nv.TextoOrden(o) -> «Aprende primero: A, B. Después: C.» (de 200 letras como mucho)
if N.Uso and N.Uso.Declarar then N.Uso.Declarar("inicio", { "orden al subir", "camino al 40" }) end
Nv.ORDEN_TOPE = 3 -- los que se nombran de cada lado
local function nombresEnBarras()
	local set = {}
	local GAI = rawget(_G, "GetActionInfo")
	if type(GAI) ~= "function" then return set end
	local S = rawget(_G, "C_Spell")
	for casilla = 1, 180 do
		local ok, tipo, id = pcall(GAI, casilla)
		if ok and tipo == "spell" and not N.Secreto(id) and num(id) then
			local n
			if type(S) == "table" and S.GetSpellName then n = S.GetSpellName(id) elseif GetSpellInfo then n = GetSpellInfo(id) end
			if type(n) == "string" and not N.Secreto(n) and n ~= "" then set[n] = true end
		end
	end
	return set
end

function Nv.Orden(nivel, oro)
	nivel = num(nivel) or num(uno("UnitLevel", "player"))
	oro = num(oro) or num(uno("GetMoney")) or 0
	local c = deMiClase()
	if not (c and nivel and next(c.hechizos)) then return nil, "instructor" end
	local pend, costo = {}, 0
	for _, s in pairs(c.hechizos) do
		if type(s) == "table" and type(s.l) == "number" and s.l <= nivel and not s.s and type(s.n) == "string" then
			pend[#pend + 1] = { n = s.n, r = s.r, l = s.l, c = num(s.c) or 0, texto = nombreCon(s.n, s.r) }
			costo = costo + (num(s.c) or 0)
		end
	end
	if #pend == 0 then return nil, "nada" end
	if costo <= oro then return nil, "alcanza" end
	local barras = nombresEnBarras()
	for _, x in ipairs(pend) do x.barra = barras[x.n] == true end
	sort(pend, function(a, b)
		if a.barra ~= b.barra then return a.barra end
		if a.l ~= b.l then return a.l > b.l end
		if a.c ~= b.c then return a.c < b.c end
		return a.texto < b.texto
	end)
	local resto, primeros, despues = oro, {}, {}
	for _, x in ipairs(pend) do
		if x.c <= resto then primeros[#primeros + 1] = x resto = resto - x.c else despues[#despues + 1] = x end
	end
	return { primeros = primeros, despues = despues, costo = costo, oro = oro, falta = costo - oro }
end
N.OrdenAprender = Nv.Orden

local function nombrar(l)
	local out = {}
	for i = 1, math.min(Nv.ORDEN_TOPE, #l) do out[i] = l[i].texto end
	local s = concat(out, ", ")
	if #l > Nv.ORDEN_TOPE then s = format(L["%s y %d más"], s, #l - Nv.ORDEN_TOPE) end
	return s
end
function Nv.TextoOrden(o)
	if type(o) ~= "table" then return nil end
	local t
	if #o.primeros == 0 then
		t = format(L["Aún no te alcanza para ninguno. Cuando junte oro, empieza por: %s."], nombrar(o.despues))
	elseif #o.despues == 0 then
		t = format(L["Aprende primero: %s."], nombrar(o.primeros))
	else
		t = format(L["Aprende primero: %s. Después, cuando te alcance: %s."], nombrar(o.primeros), nombrar(o.despues))
	end
	return t
end

-- 1.5.0 (oleada 3, B2): lo nuevo para ti justo en `nivel` (lo que no sabías al
-- visitar a tu instructor), para el aviso de hechizos nuevos (Alfa_Builds/Hechizos.lua).
--   N.HechizosDeNivel(nivel) -> { { nombre, rango, costo } } | nil (Alfa aún no vio a tu instructor)
function Nv.HechizosDeNivel(nivel)
	nivel = num(nivel)
	local c = deMiClase()
	if not (c and nivel and next(c.hechizos)) then return nil end
	local out = {}
	for _, s in pairs(c.hechizos) do
		if type(s) == "table" and s.l == nivel and not s.s and type(s.n) == "string" then
			out[#out + 1] = { nombre = s.n, rango = s.r, costo = num(s.c) or 0, texto = nombreCon(s.n, s.r) }
		end
	end
	sort(out, function(a, b) return a.texto < b.texto end)
	return out
end
N.HechizosDeNivel = Nv.HechizosDeNivel

-- 1.7.7 (22): lo que llega en tus próximos niveles, de lo que Alfa ya leyó en tu instructor
-- (también lo «No disponible», si su filtro lo mostró). Hasta `n` niveles arriba y, si está a 5
-- o menos, el siguiente hito (40 y 60 son los grandes; si no, la siguiente decena).
--   N.Proximos(n) -> { lista = { { n, r, l, c, texto } }, hasta, costo, hito } | nil, por
--   por: "instructor" (Alfa aún no lo ve) | "filtro" (no guardó nada de tus próximos niveles: su filtro lo esconde)
Nv.HITO_CERCA = 5
function Nv.Proximos(n)
	local lv = num(uno("UnitLevel", "player"))
	n = num(n) or 3
	if not lv or lv >= 60 then return nil, "tope" end
	local c = deMiClase()
	if not (c and next(c.hechizos)) then return nil, "instructor" end
	local hito = lv < 40 and 40 or 60
	if hito - lv > Nv.HITO_CERCA then hito = (floor(lv / 10) + 1) * 10 end
	local hasta = lv + n
	if hito - lv <= Nv.HITO_CERCA and hito > hasta then hasta = hito end
	if hasta > 60 then hasta = 60 end
	local out, costo, futuro = {}, 0, false
	for _, s in pairs(c.hechizos) do
		if type(s) == "table" and type(s.l) == "number" and type(s.n) == "string" and s.l > lv then
			futuro = true
			if s.l <= hasta and not s.s then
				local x = { n = s.n, r = s.r, l = s.l, c = num(s.c), texto = nombreCon(s.n, s.r) }
				out[#out + 1] = x
				costo = costo + (x.c or 0)
			end
		end
	end
	if not futuro then return nil, "filtro" end
	sort(out, function(a, b)
		if a.l ~= b.l then return a.l < b.l end
		return a.texto < b.texto
	end)
	return { lista = out, hasta = hasta, costo = costo, hito = hito <= hasta and hito or nil }
end
N.Proximos = Nv.Proximos

-- 1.4.9 (C38): ¿el filtro del instructor esconde lo «No disponible»? (nil: no se sabe)
function Nv.FiltroEsconde()
	local f = rawget(_G, "GetTrainerServiceTypeFilter")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, "unavailable")
	if not ok then return nil end
	v = N.Leer(v)
	return not (v == true or v == 1)
end
local PISTAS_FILTRO = 2
local pistaFiltroDada = false
local function pistaFiltro()
	if pistaFiltroDada or not (K and K.Aviso) then return false end
	if (num(uno("UnitLevel", "player")) or 1) >= 60 then return false end
	if Nv.FiltroEsconde() ~= true then return false end
	local d = N.DatosPersonaje("inicio")
	local n = num(d.pistaFiltro) or 0
	if n >= PISTAS_FILTRO then return false end
	d.pistaFiltro = n + 1
	pistaFiltroDada = true
	K.Aviso({ id = "inicio.instructorFiltro", titulo = L["Tu instructor esconde lo que viene"], icono = "ic-nivel", prioridad = 3,
		texto = L["Marca también «No disponible» en el filtro de tu instructor y aprendo lo de tus próximos niveles; así al subir te digo qué hay nuevo."] })
	return true
end
Nv.PistaFiltro = pistaFiltro

---------------------------------------------------------------------------
-- El festejo
---------------------------------------------------------------------------
local festejos, ultimo = {}, nil

function Nv.Festejo(nivel) return festejos[num(nivel) or -1] end
function Nv.Ultimo() return ultimo end

local function anuncioPosible()
	if not (K and K.Anuncio) then return false end
	return not (K.AnuncioPrendido and not K.AnuncioPrendido("nivel"))
end
-- ¿Saldrá el resumen de nivel de Núcleo? (con él, lo que ganaste va adentro)
local function resumenSale()
	return N.MomentosActivos ~= nil and N.MomentosActivos() and N.Ajuste("nucleo.resumenNivel") ~= false
end

local function abrirDe(nivel) return function() Nv.Abrir(nivel) end end

-- La línea del instructor, en el anuncio.
local function lineaInstructor(f)
	if f.instructor and #f.instructor > 0 then
		return N.Plural(#f.instructor, L["%d cosa nueva en tu instructor"], L["%d cosas nuevas en tu instructor"])
	end
	if not f.instructor then
		local d = N.Datos("inicio")
		local n = num(d.pistaInstructor) or 0
		if n < PISTAS then
			d.pistaInstructor = n + 1
			return L["Visita a tu instructor una vez y te diré qué hay nuevo en cada nivel."]
		end
	end
	return nil
end

-- 1.8.3 (43): el orden de lo que conviene aprender, solo si no alcanza; cuenta cada vez que se dice (KPI: subidas con el orden
-- a la vista cuando no alcanza). -> texto | nil
function Nv.OrdenDeSubida(f)
	if not f or enCombate() then return nil end
	local ok, o = pcall(Nv.Orden, f.nivel)
	if not ok or type(o) ~= "table" then return nil end
	local d = N.DatosPersonaje("inicio")
	d.ordenSubidas = (num(d.ordenSubidas) or 0) + 1
	f.orden = o
	if N.Uso and N.Uso.Fuera then N.Intentar("uso.orden", N.Uso.Fuera, "inicio", "orden al subir") end
	return Nv.TextoOrden(o)
end

local ESPERA_RESUMEN = 15 -- s que el anuncio espera las partes del resumen de Núcleo

-- 1.7.7 (30): al subir no cambió tu bolsa, cambiaste tú: lo que llevas y ya te puedes poner (N.Equipo.YaPuedes).
-- Una línea en la tarjeta; «Ponte esto» (Bolsas) te las ofrece una por una. -> texto | nil (nada en pelea)
local function lineaEquipo(f)
	local Q = N.Equipo
	if enCombate() or not (Q and type(Q.YaPuedes) == "function") then return nil end
	local ok, l, _, n = pcall(Q.YaPuedes, (num(f.desdeNivel) or f.nivel) - 1)
	if not ok or type(l) ~= "table" then return nil end
	if #l == 1 then return L["Ya puedes ponerte 1 pieza que llevas en tus bolsas."] end
	if #l > 1 then return format(L["Ya puedes ponerte %d piezas que llevas en tus bolsas."], #l) end
	if (num(n) or 0) > 0 then return L["Aprende Placas o Malla con tu instructor: llevas piezas que ya te tocan."] end
	return nil
end
Nv.LineaEquipo = lineaEquipo

local function tiene(partes, clave)
	for _, p in ipairs(partes or {}) do if type(p) == "table" and p.clave == clave then return true end end
	return false
end

local mostrar
mostrar = function(nivel)
	local f = festejos[nivel]
	if not f or f.mostrado then return end
	-- El resumen de Núcleo trae tu punto de talento y la mazmorra: el anuncio
	-- lo espera un momento para decirlo todo junto (una sola tarjeta).
	if f.modo == "anuncio" and not f.tomado and resumenSale() and ahora() - f.desde < ESPERA_RESUMEN and N.Una then
		N.Una("inicio.nivelEspera", 0.5, function() N.AlLibre("inicio.nivel", function() mostrar(nivel) end, 2, { tipo = "anuncio" }) end)
		return
	end
	f.mostrado = ahora()
	completar(f)
	anotarMedida()
	local conInstructor = f.instructor ~= nil and #f.instructor > 0
	if conInstructor then N.Anotar("entrenador:" .. nivel) end
	-- Lo que ganaste (sin el punto de talento si el resumen ya dice los que tienes libres).
	local g = {}
	for _, x in ipairs(Nv.Ganancias(f)) do
		if not (x.clave == "talentos" and tiene(f.partes, "talento")) then g[#g + 1] = x.texto end
	end
	local linea = #g > 0 and concat(g, PUNTO) or nil
	local titulo = format(L["¡Nivel %d!"], nivel)
	if f.modo == "aviso" then
		K.Aviso({ id = "inicio.nivel", titulo = titulo, icono = "ic-nivel", tono = "exito", prioridad = 2, sonido = "nivel", lya = false,
			texto = linea or L["La manada aúlla por ti."], acciones = { { texto = L["Ver lo que ganaste"], alClic = abrirDe(nivel) } } })
		return
	end
	local lineas = {}
	if linea then lineas[#lineas + 1] = linea end
	-- Lo que conviene hacer (del resumen): tu talento, la mazmorra; lo de
	-- entrenar, con los nombres de tu instructor si los conozco.
	local hacer = {}
	for _, p in ipairs(f.partes or {}) do
		if type(p) == "table" and type(p.texto) == "string" and p.clave ~= "ganancias" and not (p.clave == "hechizos" and conInstructor) then
			hacer[#hacer + 1] = p.texto
		end
	end
	if #hacer > 0 then lineas[#lineas + 1] = concat(hacer, PUNTO) end
	if nivel == 60 then lineas[#lineas + 1] = L["Llegaste a la cima, alfa. Lya está orgullosa de ti."] end
	-- 1.8.3 (43): si el oro no alcanza para todo lo de tu instructor, esta línea dice por dónde empezar (en vez de la
	-- cuenta de cosas nuevas: va sobre lo mismo)
	local orden = Nv.OrdenDeSubida(f)
	if orden then
		lineas[#lineas + 1] = orden
	elseif #lineas < 3 then
		local li = lineaInstructor(f)
		if li then lineas[#lineas + 1] = li end
	end
	if #lineas < 3 then
		local le = lineaEquipo(f)
		if le then lineas[#lineas + 1] = le end
	end
	-- 1.5.6 (N4): dos niveles en menos de 30 min: lo dice el anuncio (antes lo
	-- decía Lya en su globo 2 s antes, y hablaban dos; ahora ella solo aúlla).
	local previo = festejos[nivel - 1]
	local racha = previo ~= nil and previo.desde ~= nil and f.desde - previo.desde < 1800
	K.Anuncio({ estilo = "nivel", sobre = racha and L["¡Dos niveles seguidos!"] or L["La manada aúlla"], titulo = titulo, texto = concat(lineas, "\n"),
		segundos = 8, prioridad = 2, clave = "inicio.nivel", suceso = "nivel:" .. nivel,
		alClic = abrirDe(nivel), pista = L["Clic: lo que ganaste y lo nuevo en tu instructor"] })
end

function Nv.AlSubir(nivel, vida, poder, talentos, _pvp, fue, agi, agu, int, esp)
	nivel = num(nivel) or num(uno("UnitLevel", "player"))
	if not nivel or not encendido() then return false end
	local f = { nivel = nivel, t = hora(), desde = ahora(), tipoPoder = tipoPoder(), medir = {},
		vida = num(vida), poder = num(poder), talentos = num(talentos),
		fue = num(fue), agi = num(agi), agu = num(agu), int = num(int), esp = num(esp) }
	-- Lo que el juego no dijo se mide después (cuando ya subieron tus cifras).
	for _, c in ipairs({ "vida", "poder", "fue", "agi", "agu", "int", "esp" }) do
		if f[c] == nil then f.medir[c] = true end
	end
	-- 1.4.9 (C39): si Alfa no vio el nivel de antes, lo nuevo es desde el último que vio.
	local dp = N.DatosPersonaje("inicio")
	local visto = num(dp.nivelVisto)
	f.desdeNivel = nivel
	if visto and visto < nivel - 1 and visto >= 1 and not festejos[nivel - 1] then f.desdeNivel = visto + 1 end
	dp.nivelVisto = nivel
	f.instructor = Nv.Instructor(nivel, f.desdeNivel)
	f.partes = {}
	festejos[nivel] = f
	ultimo = nivel
	-- Al entrar al juego: a «Mientras entrabas», sin anuncio.
	if M.Entrando() then
		f.modo, f.mostrado = "guardado", ahora()
		completar(f)
		M.GuardarAlEntrar({ id = "inicio.nivel", titulo = format(L["¡Nivel %d!"], nivel), icono = "ic-nivel",
			texto = Nv.Linea(f) or L["La manada aúlla por ti."], accion = { texto = L["Ver lo que ganaste"], alClic = abrirDe(nivel) } })
		return true
	end
	if anuncioPosible() then f.modo = "anuncio"
	elseif resumenSale() then f.modo = "resumen" -- (lo que ganaste va en el resumen de Núcleo)
	else f.modo = "aviso" end
	if f.modo == "resumen" then return true end
	-- Espera la animación del juego, la pelea y las pantallas de carga.
	if N.AlLibre then
		N.AlLibre("inicio.nivel", function() mostrar(nivel) end, 2, { tipo = f.modo == "aviso" and "aviso" or "anuncio", caduca = 300,
			alCaducar = function()
				if f.mostrado then return end
				f.mostrado = ahora()
				completar(f)
				if N.Perdido then
					N.Perdido({ titulo = format(L["¡Nivel %d!"], nivel), texto = Nv.Linea(f) or "", icono = "ic-nivel", origen = "inicio.nivel", sirve = "nivel", dato = nivel,
						accion = { texto = L["Ver lo que ganaste"], alClic = abrirDe(nivel) } })
				end
			end })
	else
		mostrar(nivel)
	end
	return true
end

-- Núcleo (Momentos.lua, el resumen de nivel) pregunta si el festejo lo dice.
-- partes = { { clave = "talento" | "hechizos" | "mazmorra", texto, boton = { texto, alClic } } }
function N.FestejoNivel(nivel, partes)
	local f = festejos[num(nivel) or -1]
	if not f or not encendido() then return false end
	f.partes = type(partes) == "table" and partes or {}
	f.tomado = true
	if f.modo == "resumen" then
		-- Sin anuncio grande: lo que ganaste va primero en el resumen (una sola tarjeta).
		completar(f)
		anotarMedida()
		local linea = Nv.Linea(f)
		if linea and type(partes) == "table" then table.insert(partes, 1, { clave = "ganancias", texto = linea }) end
		return false
	end
	if Nv.Ventana() and Nv.Ventana():IsShown() and Nv.Mostrando() == f.nivel then Nv.Pintar() end
	return true
end

-- Lya pregunta si su aullido de nivel ya lo dice el festejo (entonces solo aúlla).
function N.FestejoNivelCubre(nivel)
	nivel = num(nivel)
	if not (nivel and encendido()) then return false end
	local f = festejos[nivel]
	if f then return f.modo == "anuncio" end
	-- (aún no llega aquí su PLAYER_LEVEL_UP: lo que pasará)
	return nivel == num(uno("UnitLevel", "player")) and anuncioPosible() and not M.Entrando()
end

---------------------------------------------------------------------------
-- La ventana: lo que ganaste
---------------------------------------------------------------------------
local v, ui, viendo = nil, {}, nil
local ANCHO, ALTO = 440, 480
local ESP = K and K.ESP or { s = 8, m = 12, base = 16 }

function Nv.Ventana() return v end
function Nv.Mostrando() return viendo end

local function irAEntrenar()
	local Cerca = rawget(_G, "AlfaCerca")
	if type(Cerca) == "table" and type(Cerca.Ir) == "function" then
		local ok, puesto = pcall(Cerca.Ir, "class")
		if ok and puesto and N.EmpezarRuta then N.EmpezarRuta() end
	end
end

local function textoDe(padre, rol, color)
	ui.textos = ui.textos or {}
	local fs = K.Texto(padre, rol, color)
	ui.textos[#ui.textos + 1] = fs
	return fs
end

local function armar()
	v = K.Ventana({ nombre = "AlfaInicioNivel", titulo = L["Lo que ganaste"], subtitulo = "", icono = "ic-nivel",
		ancho = ANCHO, alto = ALTO, desplazar = true })
	local c = v.Cuerpo
	ui.secGanaste = K.Seccion(c, L["Lo que ganaste"])
	ui.ganaste = textoDe(c, "cuerpo", "texto")
	ui.secInstructor = K.Seccion(c, L["Lo nuevo en tu instructor"])
	ui.instructor = textoDe(c, "cuerpo", "texto")
	ui.notaInstructor = textoDe(c, "nota", "textoTenue")
	ui.secHacer = K.Seccion(c, L["Para hacer ahora"])
	ui.filas = {}
	ui.Entrenar = K.Boton(v, L["Llévame a entrenar"], function() irAEntrenar() end, { tipo = "secundario", icono = "ic-flecha" })
	ui.Listo = K.Boton(v, L["Listo"], function() v:Cerrar() end, { tipo = "primario" })
	v:SetPie({ ui.Listo }, { ui.Entrenar })
	v.alAcomodar = function() Nv.Pintar() end
	v:HookScript("OnHide", function() viendo = nil end)
end

local function fila(i)
	local f = ui.filas[i]
	if f then return f end
	f = CreateFrame("Frame", nil, v.Cuerpo)
	f:SetHeight(32)
	f.Texto = K.Texto(f, "cuerpo", "texto")
	f.Texto:SetPoint("LEFT", f, "LEFT", 0, 0)
	f.Boton = K.Boton(f, "", nil, { tipo = "fantasma", tam = "chico" })
	f.Boton:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	ui.filas[i] = f
	return f
end

local function colocar(region, y, ancho, alto)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -y)
	if ancho then region:SetWidth(ancho) end
	return y + (alto or K.num(region:GetHeight(), 0))
end

function Nv.Pintar()
	if not v then return end
	local f = festejos[viendo or -1]
	if not f then return end
	v:SetTitulo(format(L["¡Nivel %d!"], f.nivel), L["Lo que ganaste al subir"], "ic-nivel")
	local ancho = max(200, v:AnchoCuerpo() - 8)
	local y = ESP.s
	-- Lo que ganaste: una por línea.
	ui.secGanaste:Set(L["Lo que ganaste"])
	y = colocar(ui.secGanaste, y, ancho) + ESP.s
	local g = {}
	for _, x in ipairs(Nv.Ganancias(f)) do g[#g + 1] = x.texto end
	K.Escribir(ui.ganaste, #g > 0 and concat(g, "\n") or L["El juego no dijo cuánto subieron tus cifras esta vez."])
	y = colocar(ui.ganaste, y, nil, K.Parrafo(ui.ganaste, ancho)) + ESP.base
	-- Lo nuevo en tu instructor.
	ui.secInstructor:Set(L["Lo nuevo en tu instructor"], { cuenta = f.instructor and #f.instructor > 0 and #f.instructor or nil })
	y = colocar(ui.secInstructor, y, ancho) + ESP.s
	local nota
	if f.instructor and #f.instructor > 0 then
		local l = {}
		for _, s in ipairs(f.instructor) do l[#l + 1] = s.texto end
		K.Escribir(ui.instructor, concat(l, "\n"))
		nota = L["Los nombres son los que me enseñó tu instructor la última vez que lo visitaste."]
		if f.orden then nota = Nv.TextoOrden(f.orden) .. " " .. nota end -- 1.8.3 (43)
		-- 1.4.9 (C39): saltaste niveles: lo de todos.
		if (f.desdeNivel or f.nivel) < f.nivel then nota = format(L["Desde el nivel %d: lo de todos los niveles que subiste."], f.desdeNivel) .. " " .. nota end
	elseif f.instructor and (f.desdeNivel or f.nivel) < f.nivel then
		K.Escribir(ui.instructor, L["En estos niveles tu instructor no tiene nada nuevo para ti."])
		nota = L["Lo sé por tu última visita. Si algo cambió, visítalo y lo aprendo otra vez."]
	elseif f.instructor then
		K.Escribir(ui.instructor, L["En este nivel tu instructor no tiene nada nuevo para ti."])
		nota = L["Lo sé por tu última visita. Si algo cambió, visítalo y lo aprendo otra vez."]
	else
		K.Escribir(ui.instructor, L["Todavía no conozco a tu instructor."])
		nota = L["Al subir te diré qué hay nuevo en tu instructor: visítalo una vez y lo aprendo."]
	end
	y = colocar(ui.instructor, y, nil, K.Parrafo(ui.instructor, ancho)) + ESP.xs
	K.Escribir(ui.notaInstructor, nota)
	y = colocar(ui.notaInstructor, y, nil, K.Parrafo(ui.notaInstructor, ancho)) + ESP.base
	-- Para hacer ahora (del resumen de nivel de Núcleo).
	local partes = {}
	for _, p in ipairs(f.partes or {}) do
		if type(p) == "table" and type(p.texto) == "string" and p.clave ~= "ganancias" then partes[#partes + 1] = p end
	end
	K.Mostrar(ui.secHacer, #partes > 0)
	if #partes > 0 then
		ui.secHacer:Set(L["Para hacer ahora"])
		y = colocar(ui.secHacer, y, ancho) + ESP.s
	end
	for i, p in ipairs(partes) do
		local r = fila(i)
		K.Escribir(r.Texto, p.texto)
		local b = type(p.boton) == "table" and p.boton or nil
		if b then
			r.Boton:SetTexto(b.texto)
			r.Boton.alClic = b.alClic
			r.Boton:Show()
		else
			r.Boton:Hide()
		end
		r.Texto:SetWidth(max(60, ancho - (b and (K.num(r.Boton:GetWidth(), 100) + ESP.s) or 0)))
		r:Show()
		y = colocar(r, y, ancho) + ESP.xs
	end
	for i = #partes + 1, #ui.filas do ui.filas[i]:Hide() end
	K.Mostrar(ui.Entrenar, f.instructor ~= nil and #f.instructor > 0 and rawget(_G, "AlfaCerca") ~= nil)
	v:SetAltoContenido(y + ESP.base)
end

function Nv.Abrir(nivel)
	nivel = num(nivel) or ultimo
	if not (nivel and festejos[nivel]) then
		if N.Imprimir then N.Imprimir(L["Todavía no subes de nivel en esta sesión. ¡A cazar!"]) end
		return false
	end
	if not v then armar() end
	viendo = nivel
	v:Abrir()
	Nv.Pintar()
	return true
end

---------------------------------------------------------------------------
-- Eventos y comando
---------------------------------------------------------------------------
N.Evento("PLAYER_LEVEL_UP", function(_, ...) Nv.AlSubir(...) end)
local entrenando = false
N.Evento("TRAINER_SHOW", function()
	entrenando = true
	-- La lista del juego llega un instante después.
	if N.Una then N.Una("inicio.instructor", 0.3, function() pcall(Nv.Aprender) end) else pcall(Nv.Aprender) end
end)
-- 1.4.9 (C38): al cambiar el filtro (o llegar la lista tarde) se vuelve a leer, una vez por ráfaga.
N.Evento("TRAINER_UPDATE", function()
	if entrenando and N.UnaSiNo then N.UnaSiNo("inicio.instructor", 0.3, function() pcall(Nv.Aprender) end) end
end)
N.Evento("TRAINER_CLOSED", function() entrenando = false end)
local function medirPronto()
	if N.Una then N.Una("inicio.nivelMedida", 2, function() if not enCombate() then anotarMedida() end end) else anotarMedida() end
end
N.Evento("PLAYER_ENTERING_WORLD", function()
	medirPronto()
	-- 1.4.9 (C39): el nivel con que entras es el último que Alfa vio.
	local n = num(uno("UnitLevel", "player"))
	if n and n >= 1 then N.DatosPersonaje("inicio").nivelVisto = n end
end)

---------------------------------------------------------------------------
-- 1.4.9 (C37): el último festejo dura una hora (sobrevive a un /reload)
---------------------------------------------------------------------------
local GUARDA = 3600
local CAMPOS = { "nivel", "t", "tipoPoder", "vida", "poder", "talentos", "fue", "agi", "agu", "int", "esp", "desdeNivel" }
function Nv.Guardar()
	local d = N.DatosPersonaje("inicio")
	local f = ultimo and festejos[ultimo]
	if not f then return false end
	local g = {}
	for _, c in ipairs(CAMPOS) do if type(f[c]) == "number" then g[c] = f[c] end end
	if f.instructor then
		g.instructor = {}
		for i, s in ipairs(f.instructor) do g.instructor[i] = { n = s.n, r = s.r, l = s.l, texto = s.texto } end
	end
	g.partes = {}
	for _, p in ipairs(f.partes or {}) do
		if type(p) == "table" and type(p.texto) == "string" then g.partes[#g.partes + 1] = { clave = p.clave, texto = p.texto } end
	end
	d.ultimoFestejo = g
	return true
end
function Nv.Recuperar()
	local d = N.DatosPersonaje("inicio")
	local g = d.ultimoFestejo
	if type(g) ~= "table" then return false end
	local nivel = num(g.nivel)
	if not nivel or hora() - (num(g.t) or 0) > GUARDA then d.ultimoFestejo = nil return false end
	if festejos[nivel] then return false end
	local f = { mostrado = ahora(), desde = ahora(), modo = "guardado", recuperado = true, partes = {} }
	for _, c in ipairs(CAMPOS) do f[c] = num(g[c]) end
	if type(g.instructor) == "table" then
		f.instructor = {}
		for _, s in ipairs(g.instructor) do
			if type(s) == "table" and type(s.texto) == "string" then f.instructor[#f.instructor + 1] = s end
		end
	end
	for _, p in ipairs(type(g.partes) == "table" and g.partes or {}) do
		if type(p) == "table" and type(p.texto) == "string" then f.partes[#f.partes + 1] = { clave = p.clave, texto = p.texto } end
	end
	festejos[nivel] = f
	if not ultimo or ultimo < nivel then ultimo = nivel end
	return true
end
N.Evento("PLAYER_LOGOUT", function() pcall(Nv.Guardar) end)
if N.AlConectar then N.AlConectar(function() pcall(Nv.Recuperar) end) end
N.Evento("PLAYER_EQUIPMENT_CHANGED", medirPronto)
N.Comando("nivel", function() Nv.Abrir() end, L["lo que ganaste en tu último nivel"])
