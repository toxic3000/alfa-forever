-- Alfa - Rutas: si una misión se puede tomar ya y, si no, qué falta para
-- tomarla. toxic3000 / La Jauría. GPL-3.0.
--
-- Regla de la ruta: nunca mandarte a una misión que no puedes hacer, a menos
-- de que la ruta agregue lo que falta. Se mira el nivel, las misiones previas
-- ("todas" y "una de"), las que piden otra en tu registro, las excluyentes, la
-- facción, la raza, la clase, las fiestas y la profesión.
-- 1.5.0 (R23): con los datos propios de Alfa (AlfaDatos.Mision: VMaNGOS y
-- CMaNGOS, más lo aprendido en Forever) y lo que dice el juego (C_QuestLog:
-- hechas y en el registro; tu nivel y tus profesiones). 1.5.0, oleada 3: una
-- misión nueva de Forever (id 30000 o más) que Alfa aún no aprendió no se
-- cierra por nada (no se sabe qué pide). La reputación que pide una misión no viene en los datos propios: no
-- se cierra nada por eso (docs/notas-1.5.0/guias.md).
--
-- Lo que falta se arregla de dos formas, sin preguntar:
--   - se agrega antes (las previas en orden, con sus propias previas; un nivel
--     que falta: misiones de XP y el paso "Llega a nivel N", Plan.lua);
--   - o, si no se arregla haciendo algo (otra facción, raza o clase, una fiesta,
--     una excluyente ya hecha, una profesión que no tienes), la misión queda
--     fuera con su motivo.
--
--   Disp.Cargar() -> bool                      carga los datos (nunca en combate)
--   Disp.Estado(qid, opts) -> ok, motivo, info opts = { usadas = { [qid] = true }, nivel = n }
--       motivo: "registro" (ya la tienes; ok) | "hecha" | "nivel" | "previas" | "excluida"
--               | "profesion" | "reputacion" | "faccion" | "raza" | "clase" | "fiesta"
--               | "gris" | "desconocida" | "nadie" (1.7.2: nadie la da ni la empieza ningún objeto)
--       info:   { nivel = mínimo, faltan = { qid, ... }, linea = profesión, rep = { faccion, nivel } }
--   Disp.Texto(motivo, info) -> "Disponible a nivel 20", "Antes: ...", ...
--   Disp.Imposible(motivo) -> bool             no se arregla haciendo algo (facción, clase...)
--   Disp.Resolver(qid, opts) -> res            lo que hay que hacer para tomarla, recursivo
--       res = { ok, cadena = { qid, ... } (en orden, la misión al final), nivel (si pide
--               más que el tuyo), dep = { [qid] = { previas de la cadena } }, motivo, info,
--               bloquea (la misión de la cadena que la cierra) }
--   Disp.Desbloquear(qid) -> { cadena = { qid, ... }, nivel, motivo?, info?, bloquea?, antes? }
--   Disp.TextoAntes(cadena, nivel) -> "«A», «B», nivel 20" | nil (sin la misión misma)
--   Disp.Bloqueo(qid) -> texto | nil           lo que la cierra sin remedio
--   Disp.Resumen(qid) -> antes | nil, noDisponible | nil   (para Mis planes)
--   Disp.Faltan(qid) -> que, d                 1.7.1 (Previas.lua), con memoria hasta que algo cambie:
--       "ya" (la puedes tomar, o la llevas) | "faltan" (d.previas = las que van antes, en orden, sin ella)
--       | "nivel" (d.nivel) | "no" (d.texto: no es para ti, ya la hiciste o pide otra en tu registro) | "nose" (los datos no lo dicen)
--       1.8.1: con "no", también d.motivo (el de Disp.Estado) y d.bloquea (la de la cadena que la cierra).
--   Disp.version                               1.8.1: sube con cada D.Limpiar (lo que cambia las respuestas)
--   Disp.Ficha(qid) -> la ficha (para el banco)

local ADDON, M = ...
local L, N = M.L, M.N
local D = {}
M.Disp = D

local type, ipairs, pairs, tonumber, tostring = type, ipairs, pairs, tonumber, tostring
local floor, max, format, concat = math.floor, math.max, string.format, table.concat

local MAX_PROFUNDO = 10 -- previas de previas que se siguen, como mucho
local REP_NEUTRAL = 4
local FOREVER = 30000 -- desde aquí, las misiones nuevas de Forever (las bases no las traen)

local function CP() return N.Cliente end
local function AD()
	local d = rawget(_G, "AlfaDatos")
	return (type(d) == "table" and d.Listo and d.Listo()) and d or nil
end


local function hecha(q)
	local C = CP()
	return C and C.MisionHecha and C.MisionHecha(q) or false
end

local function enRegistro(q)
	local C = CP()
	return C and C.EnMision and C.EnMision(q) or false
end

function D.Cargar()
	if AD() then return true end
	if InCombatLockdown and InCombatLockdown() then return false end
	local d = rawget(_G, "AlfaDatos")
	if type(d) == "table" and d.Cargar then pcall(d.Cargar) end
	return AD() ~= nil
end

local function datosListos() return AD() ~= nil end

-- El rango de una profesión: 0 si no la tienes, nil si el cliente no lo dice
-- (entonces no se cierra nada por eso).
local function rango(linea)
	local C = CP()
	if not (C and C.RangoOficio) then return nil end
	if C.Soporta and not C.Soporta("skill") then return nil end
	local r = C.RangoOficio(linea)
	return type(r) == "number" and r or 0
end

-- Tu reputación con una facción (1 Odiado .. 8 Exaltado); neutral si el
-- juego no la conoce todavía.
local function reputacion(faccion)
	local C = CP()
	local r = C and C.Reputacion and C.Reputacion(faccion)
	return type(r) == "number" and r or REP_NEUTRAL
end

-- Tu nivel, raza y clase (del juego).
local function jugador()
	local C = CP()
	local j = C and C.Jugador and C.Jugador() or {}
	local p = { level = M.num(j.level, 1), faction = j.faction }
	if UnitRace then p.raza = N.LeerNumero((select(3, UnitRace("player"))), nil) end
	if UnitClass then p.clase = N.LeerNumero((select(3, UnitClass("player"))), nil) end
	return p
end

local function band(a, b)
	local bt = rawget(_G, "bit")
	-- (el de verdad, si de verdad suma bits: un «bit» de otro addon o de una prueba puede no hacerlo)
	if bt and bt.band and bt.band(5, 3) == 1 then return bt.band(a, b) end
	local r, v = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + v end
		a, b, v = floor(a / 2), floor(b / 2), v * 2
	end
	return r
end
-- Máscaras de raza clásicas: Alianza = Humano 1, Enano 4, Elfo de la noche 8, Gnomo 64.
local ALIANZA, HORDA = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128



---------------------------------------------------------------------------
-- La ficha de una misión: sus requisitos
---------------------------------------------------------------------------

local fichas = {} -- qid -> ficha | false (nadie la conoce)

-- De los datos de Alfa. -> ficha | nil
local function deAlfa(qid)
	local d = AD()
	local m = d and d.Mision and d.Mision(qid)
	if not m then return nil end
	local f = { id = qid, propia = true, min = m.min, razas = m.razas, clases = m.clases, preAll = {}, preAnyG = {}, activa = {} }
	for _, a in ipairs(m.antes or {}) do
		if a > 0 then f.preAll[#f.preAll + 1] = a else f.activa[#f.activa + 1] = -a end
	end
	for _, g in ipairs(m.antesUna or {}) do
		if #g > 0 then f.preAnyG[#f.preAnyG + 1] = g end
	end
	for _, a in ipairs(m.activaAntes or {}) do f.activa[#f.activa + 1] = a end
	-- (1.9.1: si los datos piden la misma ya entregada, no puede seguir en tu registro: basta con haberla hecho)
	local antes = {}
	for _, a in ipairs(f.preAll) do antes[a] = true end
	for _, a in ipairs(f.activa) do if antes[a] then f.activa = {} break end end
	f.exclusiva = (m.exclusiva and m.exclusiva > 0) and m.exclusiva or nil
	local of = m.oficio or {}
	if (of[1] or 0) > 0 then f.skill = of[1] end
	-- 1.7.2 (16): ¿hay quien la dé, en tu bando?
	if d.HayQuienLaDe then
		local hay, porque = d.HayQuienLaDe(qid, "A")
		if porque == "nadie" then f.nadie = true
		else f.soloDe = not hay and "Horde" or not d.HayQuienLaDe(qid, "H") and "Alliance" or nil end
	end
	-- de una fiesta del año: quien la da solo sale en la fiesta
	if d.EsDeFiesta and #(m.inicio or {}) > 0 then
		local todas = true
		for _, ref in ipairs(m.inicio) do if not d.EsDeFiesta(ref) then todas = false break end end
		if todas then f.fiesta = d.Fiesta and d.Fiesta(m.inicio[1]) or {} end
	end
	-- 1.9.1: o los datos la ponen en una fiesta, aunque quien la da no esté marcado (el regalo 8767, de guerrero)
	if d.FiestaDeMision then f.fiesta = d.FiestaDeMision(qid) or f.fiesta end
	return f
end

-- -> ficha | nil. Nunca carga datos. (1.5.0: una de Forever que Alfa aún no
-- aprendió no tiene ficha: no se sabe qué pide antes y no se cierra por eso.)
local function ficha(qid)
	local f = fichas[qid]
	if f ~= nil then return f or nil end
	f = deAlfa(qid)
	if f then
		if not f.nadie then fichas[qid] = f end -- (en cuanto alguien la aprenda, deja de ser cierto)
	elseif datosListos() and qid < FOREVER then
		fichas[qid] = false
	end
	return f
end
D.Ficha = ficha

-- ¿Cerrada por una excluyente que ya hiciste (o que tienes, o que la ruta hace)?
-- (AlfaDatos.Elegible lo sabe con sus índices: se le pasa un jugador que ya
-- hizo las previas y sin nivel, para que solo diga lo de la excluyente.)
local function excluidaPor(f, usadas)
	if f.excl then
		for _, x in ipairs(f.excl) do
			if hecha(x) or enRegistro(x) or (usadas and usadas[x]) then return x end
		end
		return nil
	end
	if not f.exclusiva then return nil end
	local d = AD()
	if not (d and d.Elegible) then return nil end
	local previas = {}
	for _, a in ipairs(f.preAll or {}) do previas[a] = true end
	for _, g in ipairs(f.preAnyG or {}) do for _, a in ipairs(g) do previas[a] = true end end
	local ok, motivo = d.Elegible(f.id, { nivel = 999, hecha = function(q)
		if q == f.id then return false end
		if previas[q] then return true end
		return hecha(q) or enRegistro(q) or (usadas and usadas[q] and true) or false
	end })
	if not ok and motivo == "excluida" then return true end
	return nil
end

-- 1.9.1: ¿hoy es alguna de sus fiestas? (Fiesta.lua: el calendario del juego; vale 60 s o hasta D.Limpiar)
local hoy = { t = -1e9, ids = {} }
local function enFiesta(fiestas)
	local t = GetTime and GetTime() or 0
	if t - hoy.t >= 60 then
		hoy = { t = t, ids = {} }
		for _, x in ipairs(M.Fiesta and M.Fiesta.Hoy() or {}) do if x.id then hoy.ids[x.id] = true end end
	end
	for _, id in ipairs(fiestas) do if hoy.ids[id] then return true end end
	return false
end

-- Lo que la cierra a ella misma, sin contar sus previas ni el nivel: lo que
-- no se arregla haciendo otras misiones. usadas: las que la ruta hace antes.
-- -> motivo, info | nil
local function cerrada(f, p, usadas)
	local r = tonumber(f.razas)
	if r and r > 0 and p.raza then
		local yo = 2 ^ (p.raza - 1)
		-- 1.5.0: una raza que no es de las 8 clásicas (Skyborne) entra en las de toda su facción
		local suya = p.raza > 8 and (p.faction == "Alliance" and ALIANZA or p.faction == "Horde" and HORDA) or nil
		if band(r, yo) == 0 and not (suya and band(r, suya) == suya) then
			-- toda de la otra facción, o solo de otras razas de la tuya
			local mia = band(yo, ALIANZA) ~= 0 and ALIANZA or (band(yo, HORDA) ~= 0 and HORDA or nil)
			if mia and band(r, mia) == 0 then return "faccion", {} end
			return "raza", {}
		end
	end
	local c = tonumber(f.clases)
	if c and c > 0 and p.clase and band(c, 2 ^ (p.clase - 1)) == 0 then return "clase", {} end
	if f.nadie then return "nadie", {} end
	if f.soloDe and p.faction and f.soloDe ~= p.faction then return "faccion", {} end
	if f.fiesta and not enFiesta(f.fiesta) then return "fiesta", {} end
	local x = excluidaPor(f, usadas)
	if x then return "excluida", { por = x ~= true and x or nil } end
	if f.skill and rango(f.skill) == 0 then return "profesion", { linea = f.skill } end
	return nil
end

-- Las previas que faltan: todas las de preAll y, de cada grupo «una de», la
-- primera si no hiciste ninguna.
local function faltanDe(f, hechaFn)
	local out = {}
	for _, p in ipairs(f.preAll or {}) do if not hechaFn(p) then out[#out + 1] = p end end
	for _, g in ipairs(f.preAnyG or {}) do
		local una = false
		for _, p in ipairs(g) do if hechaFn(p) then una = true break end end
		if not una then out[#out + 1] = g[1] end
	end
	return out
end

function D.Estado(qid, opts)
	qid = tonumber(qid)
	if not qid then return false, "desconocida", {} end
	opts = opts or {}
	local usadas = opts.usadas or {}
	if enRegistro(qid) then return true, "registro", {} end
	if hecha(qid) or usadas[qid] then return false, "hecha", {} end
	local f = ficha(qid)
	if not f then return false, "desconocida", {} end
	local p = jugador()
	local nivel = floor(M.num(opts.nivel, p.level))
	local function hechaFn(q) return usadas[q] or hecha(q) end
	local m, info = cerrada(f, p, usadas)
	if m then return false, m, info end
	if f.min and nivel < f.min then return false, "nivel", { nivel = f.min } end
	-- las que solo se toman con otra en tu registro
	if f.activa and #f.activa > 0 then
		local alguna = false
		for _, a in ipairs(f.activa) do if enRegistro(a) or usadas[a] then alguna = true break end end
		if not alguna then return false, "previas", { faltan = { f.activa[1] }, nivel = f.min } end
	end
	local faltan = faltanDe(f, hechaFn)
	if #faltan > 0 then return false, "previas", { faltan = faltan, nivel = f.min } end
	return true, nil, {}
end

-- Lo que se arregla haciendo algo (subir de nivel, hacer las previas) frente
-- a lo que no (o no haciendo misiones: aprender una profesión, subir una
-- reputación). "desconocida" (los datos no cargaron o no está la misión) no
-- es ninguna de las dos: no se omite ni se bloquea por eso.
local IMPOSIBLE = { faccion = true, raza = true, clase = true, hecha = true, excluida = true, fiesta = true,
	profesion = true, reputacion = true, nadie = true }
function D.Imposible(motivo) return IMPOSIBLE[motivo] or false end

local function nombreProfesion(linea)
	local C = CP()
	local n = linea and C and C.NombreOficio and C.NombreOficio(linea)
	if type(n) == "string" and n ~= "" then return n end
	local Of = M.Oficios
	n = linea and Of and Of.Nombre and Of.Nombre(linea)
	if type(n) == "string" and n ~= "" then return n end
	return L["su profesión"]
end
D.NombreProfesion = nombreProfesion

local function nombreFaccion(id)
	local C = CP()
	local nombre = C and C.Reputacion and select(5, C.Reputacion(id))
	if type(nombre) == "string" and nombre ~= "" then return nombre end
	return format(L["la facción %d"], tonumber(id) or 0)
end

local function nombreRango(n)
	local f = N.NombreReputacion
	local s = type(f) == "function" and f(n) or nil
	return type(s) == "string" and s ~= "" and s or format(L["rango %d"], tonumber(n) or 0)
end

-- "«A», «B» y más": las misiones de una lista, para un texto corto.
local function citarVarias(ids, tope)
	local t = {}
	for i, q in ipairs(ids or {}) do
		if i > (tope or 2) then t[#t + 1] = L["y más"] break end
		t[#t + 1] = M.Citar(M.TituloMision(q))
	end
	return t
end

function D.Texto(motivo, info)
	info = info or {}
	-- Una de la cadena (no la misión misma) es la que no se puede.
	if info.bloquea and info.objetivo and info.bloquea ~= info.objetivo and IMPOSIBLE[motivo] then
		local sub = {}
		for k, v in pairs(info) do sub[k] = v end
		sub.bloquea, sub.objetivo = nil, nil
		return format(L["Antes pide %s (%s)"], M.Citar(M.TituloMision(info.bloquea)), D.Texto(motivo, sub))
	end
	if motivo == "nivel" then return format(L["Disponible a nivel %d"], M.num(info.nivel, 1)) end
	if motivo == "previas" then
		local t = citarVarias(info.faltan, 2)
		if #t == 0 then return L["Antes hay que hacer otra misión"] end
		return format(L["Antes: %s"], concat(t, ", "))
	end
	if motivo == "profesion" then return format(L["Necesitas %s"], nombreProfesion(info.linea)) end
	if motivo == "reputacion" then
		local rep = info.rep or {}
		return format(L["Necesitas %s con %s"], nombreRango(rep.nivel), nombreFaccion(rep.faccion))
	end
	if motivo == "faccion" then return L["Es de la otra facción"] end
	if motivo == "raza" then return L["No es para tu raza"] end
	if motivo == "clase" then return L["No es para tu clase"] end
	if motivo == "hecha" then return L["Ya la hiciste"] end
	if motivo == "excluida" then return L["Cerrada: hiciste otra que la excluye"] end
	if motivo == "fiesta" then return L["Solo en una fiesta del año"] end
	if motivo == "gris" then return L["Ya no da experiencia"] end
	if motivo == "registro" then return L["Ya está en tu registro"] end
	if motivo == "nadie" then return L["Nadie la da en el juego"] end
	return L["No sé si se puede tomar"]
end

---------------------------------------------------------------------------
-- Lo que hay que hacer para tomarla: previas de previas, en orden
---------------------------------------------------------------------------

-- Agrega a `a` las de `b` que no estén.
local function sumar(a, b, en)
	for _, q in ipairs(b) do
		if not en[q] then
			en[q] = true
			a[#a + 1] = q
		end
	end
end

-- ctx = { usadas, visitando, memo, dep, p }. Una misión hecha (o que la ruta
-- hace antes) no pide nada; una del registro solo hay que entregarla. Las
-- previas "todas" se hacen todas; de las "una de" basta la que ya tienes en
-- el registro o la más corta que se pueda (la que no pida más nivel primero).
-- Un ciclo en los datos o una cadena muy honda no cierra nada: se sigue
-- hasta ahí. -> ok, lista (en orden, ella al final), nivel, motivo, info
local function visitar(qid, ctx, prof)
	if ctx.usadas[qid] or hecha(qid) then return true, {}, 0 end
	local memo = ctx.memo[qid]
	if memo then return memo[1], memo[2], memo[3], memo[4], memo[5] end
	if ctx.visitando[qid] then return true, {}, 0 end
	if enRegistro(qid) then
		ctx.dep[qid] = ctx.dep[qid] or {}
		return true, { qid }, 0
	end
	local f = ficha(qid)
	if not f then return true, { qid }, 0 end
	local m, info = cerrada(f, ctx.p, ctx.usadas)
	if m then
		info.bloquea = qid
		ctx.memo[qid] = { false, nil, 0, m, info }
		return false, nil, 0, m, info
	end
	if prof >= MAX_PROFUNDO then return true, { qid }, M.num(f.min, 0) end
	ctx.visitando[qid] = true
	local out, en, deps = {}, {}, {}
	local nivel = M.num(f.min, 0)
	local function falla(m2, i2)
		ctx.visitando[qid] = nil
		ctx.memo[qid] = { false, nil, 0, m2, i2 }
		return false, nil, 0, m2, i2
	end
	for _, p in ipairs(f.preAll) do
		local ok, sub, nv, m2, i2 = visitar(p, ctx, prof + 1)
		if not ok then return falla(m2, i2) end
		sumar(out, sub, en)
		nivel = max(nivel, nv)
		if not (ctx.usadas[p] or hecha(p)) then deps[#deps + 1] = p end
	end
	for _, grupo in ipairs(f.preAnyG or {}) do
		local lista0 = false
		for _, p in ipairs(grupo) do
			if ctx.usadas[p] or hecha(p) or en[p] then lista0 = true break end
		end
		if not lista0 then
			local mejor, primera
			for _, p in ipairs(grupo) do
				local ok, sub, nv, m2, i2 = visitar(p, ctx, prof + 1)
				if ok then
					local costo = #sub + (nv > ctx.p.level and 1000 or 0) - (enRegistro(p) and 500 or 0)
					if not mejor or costo < mejor.costo then mejor = { p = p, sub = sub, nv = nv, costo = costo } end
				elseif not primera then
					primera = { m = m2, i = i2 }
				end
			end
			if not mejor then return falla(primera and primera.m or "previas", primera and primera.i or {}) end
			sumar(out, mejor.sub, en)
			nivel = max(nivel, mejor.nv)
			deps[#deps + 1] = mejor.p
		end
	end
	-- 1.9.1: la que solo se toma con otra en tu registro: esa se lleva sin entregar, y en una cadena en orden no
	-- cabe. Se dice cuál falta, como en D.Estado.
	if #f.activa > 0 then
		local alguna = false
		for _, a in ipairs(f.activa) do if enRegistro(a) or ctx.usadas[a] then alguna = true break end end
		if not alguna then return falla("previas", { faltan = { f.activa[1] }, bloquea = qid }) end
	end
	ctx.visitando[qid] = nil
	sumar(out, { qid }, en)
	ctx.dep[qid] = deps
	ctx.memo[qid] = { true, out, nivel }
	return true, out, nivel
end

function D.Resolver(qid, opts)
	qid = tonumber(qid)
	opts = opts or {}
	local res = { ok = false, cadena = {}, dep = {} }
	if not qid then res.motivo, res.info = "desconocida", {} return res end
	local p = jugador()
	if opts.nivel then p.level = floor(M.num(opts.nivel, p.level)) end
	local usadas = opts.usadas or {}
	if enRegistro(qid) then
		res.ok, res.cadena[1] = true, qid
		return res
	end
	if hecha(qid) or usadas[qid] then res.motivo, res.info = "hecha", {} return res end
	local ctx = { usadas = usadas, visitando = {}, memo = {}, dep = res.dep, p = p }
	local ok, lista0, nivel, motivo, info = visitar(qid, ctx, 0)
	if not ok then
		res.motivo, res.info = motivo, info or {}
		res.bloquea = res.info.bloquea
		res.info.objetivo = qid
		return res
	end
	res.ok, res.cadena = true, lista0
	if (nivel or 0) > p.level then res.nivel = nivel end
	return res
end

-- "«A», «B», nivel 20": lo que la ruta agrega antes de la misión (la última
-- de la cadena), o nil si no agrega nada.
function D.TextoAntes(cadena, nivel)
	local antes = {}
	for i = 1, #(cadena or {}) - 1 do antes[#antes + 1] = cadena[i] end
	local t = citarVarias(antes, 3)
	if nivel then t[#t + 1] = format(L["nivel %d"], nivel) end
	if #t == 0 then return nil end
	return concat(t, ", ")
end

-- Lo que hay que hacer para tomarla, en orden (la misión al final), y el
-- nivel que pide la cadena si es más que el tuyo; motivo cuando no se puede
-- (otra facción, otra clase, cerrada por otra, una de la cadena así).
function D.Desbloquear(qid)
	qid = tonumber(qid)
	local out = { cadena = {}, nivel = nil, linea = nil }
	if not qid then out.motivo = "desconocida" return out end
	local r = D.Resolver(qid)
	if not r.ok then
		out.motivo, out.info, out.bloquea = r.motivo or "desconocida", r.info, r.bloquea
		return out
	end
	out.cadena, out.nivel, out.dep = r.cadena, r.nivel, r.dep
	out.antes = D.TextoAntes(r.cadena, r.nivel)
	return out
end

---------------------------------------------------------------------------
-- Para el rastreador y para Mis planes (con memoria hasta que algo cambie)
---------------------------------------------------------------------------

local memoBloqueo, memoResumen, memoFaltan = {}, {}, {}

-- 1.8.1 (datos, punto 7): D.version sube cada vez que algo cambia la respuesta. Quien guarde algo
-- hecho con D.Faltan (la cadena de un objeto, CadenaObjeto.lua) lo compara y no repite la cuenta.
D.version = 0
function D.Limpiar()
	memoBloqueo, memoResumen, memoFaltan = {}, {}, {}
	hoy.t = -1e9
	D.version = D.version + 1
end

local NADA = {}
function D.Faltan(qid)
	qid = tonumber(qid)
	if not (qid and datosListos()) then return "nose", NADA end -- (sin datos todavía: se vuelve a preguntar)
	local v = memoFaltan[qid]
	if v then return v.que, v end
	v = { que = "nose", previas = {} }
	local ok, motivo, info = D.Estado(qid)
	if ok then
		v.que = "ya"
	elseif motivo == "previas" or motivo == "nivel" then
		local r = D.Resolver(qid)
		if not r.ok then
			-- (1.8.1: y cuál de la cadena la cierra, para enseñarla)
			v.que, v.texto, v.motivo, v.bloquea = "no", D.Texto(r.motivo, r.info), r.motivo, r.bloquea
		else
			for i = 1, #r.cadena - 1 do v.previas[i] = r.cadena[i] end
			v.nivel = r.nivel
			v.que = #v.previas > 0 and "faltan" or r.nivel and "nivel" or "nose"
		end
	elseif motivo ~= "desconocida" then
		v.que, v.texto, v.motivo = "no", D.Texto(motivo, info), motivo
	end
	memoFaltan[qid] = v
	return v.que, v
end

-- Lo que la cierra sin remedio: texto | nil. Ni carga datos ni cierra lo
-- que está en el registro o ya hecho.
function D.Bloqueo(qid)
	qid = tonumber(qid)
	if not qid then return nil end
	local v = memoBloqueo[qid]
	if v == nil then
		v = false
		if not (enRegistro(qid) or hecha(qid)) then
			local f = ficha(qid)
			if f then
				local m, info = cerrada(f, jugador(), nil)
				if m then v = D.Texto(m, info) end
			elseif not datosListos() then
				return nil -- sin datos todavía: se vuelve a preguntar
			end
		end
		memoBloqueo[qid] = v
	end
	return v or nil
end

-- Para una meta de misión de Mis planes: lo que se agregará antes y por qué
-- no se puede. -> antes | nil, noDisponible | nil
function D.Resumen(qid)
	qid = tonumber(qid)
	if not qid then return nil end
	local v = memoResumen[qid]
	if v == nil then
		v = false
		if not (enRegistro(qid) or hecha(qid)) and datosListos() then
			local r = D.Resolver(qid)
			if not r.ok then
				v = { no = D.Texto(r.motivo, r.info) }
			else
				local t = D.TextoAntes(r.cadena, r.nivel)
				if t then v = { antes = t } end
			end
		end
		memoResumen[qid] = v
	end
	if not v then return nil end
	return v.antes, v.no
end

-- Lo que cambia la respuesta: una misión tomada, entregada o quitada, el
-- nivel, las profesiones, las reputaciones y los datos al cargar.
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "UPDATE_FACTION",
	"CALENDAR_UPDATE_EVENT_LIST" }) do -- (1.9.1: las fiestas del día, al contestar el calendario)
	if N.Evento then N.Evento(ev, D.Limpiar) end
end
if N.Escuchar then
	N.Escuchar("ALFA_DATOS_LISTOS", function() fichas = {} D.Limpiar() end)
end
function D.Olvidar() fichas = {} D.Limpiar() end -- (el banco: otro jugador, otros datos)
