-- Alfa - Rutas: planes que no se tiran (1.8.2, mejora 8). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, del 12 al 18/12: en Planes tocó «Ya no lo quiero» 5 veces y «Quitar» 2, y el aviso «Plan quitado» se fue
-- solo 2 de 2 (nadie lo leyó). Desde la 1.8.2 quitar no avisa: ahí mismo sale por qué (se puede saltar: un clic fuera o
-- «Mejor no digo») con su «Deshacer», y Alfa deja de ofrecerte los parecidos. 1.9.1 (30 y 31): sale cada vez (antes, solo
-- la primera de cada clase: la segunda se quedaba sin «Deshacer» y sin aprender nada), lo que respondes se suma a lo de
-- antes en vez de borrarlo, y justo lo que quitaste (esa misión, esa mazmorra, esa idea) no vuelve aunque no digas por qué:
--   lejos       los de esa clase más lejos que el que quitaste (o que Rz.LEJOS, si no se sabía a cuánto estaba);
--   dificil     los de esa clase con peligro (élite, de grupo, nivel alto); una mazmorra siempre es de grupo;
--   hecha       (1.9.1) ya lo hizo: nada de los parecidos, solo no se vuelve a ofrecer;
--   nointeresa  toda esa clase (de una misión, solo esa misión: las demás no se parecen tanto).
-- Todo vuelve a ofrecerse a los Rz.DIAS días (a lo mejor ya te interesa) y entonces se puede volver a preguntar.
--
-- Las clases (familias): mazmorra, montura, oficio, objeto, mision («Llegar a X», la misión que elegiste), hacer
-- («¿Qué quieres hacer?» y la vuelta de oro), cerca (misiones cerca, el circuito), nivel (tu guía de nivel), guia.
-- Lo tuyo (tus planes y tus rutas) no tiene clase: no se pregunta ni se cuenta.
--
--   Rz.Familia(it) -> familia, clave | nil      de lo que quitas (un renglón de EC.Lista)
--   Rz.DePlantilla(clave) -> familia | nil      de una plantilla de Planes (mazmorra, montura, oficios…)
--   Rz.AlQuitar(it, op) -> true si preguntó     lo llama EC.Quitar después de quitar; op = { dueno = marco del que
--       cuelga la pregunta, deshacer = fn, seg = a cuánto estaba }; sin dueño y sin la página de Planes a la vista,
--       no pregunta (se pregunta la próxima vez); familia y clave: lo de Rz.Familia antes de cerrarlo. Nunca en pelea (K.Menu no se abre en pelea).
--   Rz.Ofrece(o) -> bool      o = { familia, clave?, qid? (la primera de la cadena), seg?, peligro? = { elite, grupo, alto } }: ¿se ofrece?
--       Lo leen las ideas de Planes (Pl.Ofrecidas: PaginaPlanes, VistaPlanes, Asistente) y «Para ti» (Pt.Lista).
--   Rz.SegDe(it, op) -> segundos | nil     a cuánto estaba (lo que decía la flecha si era lo que seguías)
--   Rz.Razon(familia) -> razon (la última) | false (la saltaste) | nil (nunca se preguntó)
--   Rz.Cuenta(dias) -> cuántos de Alfa quitaste en los últimos `dias` (el KPI: la base es la primera semana)
--   Rz.Olvidar() (el banco)     M.RechazosUI = { menu = las opciones de la última pregunta } (el banco)
--
-- Lo guardado (por personaje, chico): M.Personaje().rechazos = { f = { [familia] = { r, s, d, i, c, t } },
--   n = { ["aaaammdd"] = cuantos }, q = { ["familia:clave"] = cuándo } } — r = la última razón o false, s = segundos de
--   lejos, d = difícil, i = ya no me interesa, c = la clave, t = cuándo; q = lo que quitaste (Rz.QUITADOS como mucho).

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local Rz = {}
M.Rechazos = Rz
M.RechazosUI = {}

local type, pairs, ipairs, tonumber, tostring, pcall, rawget = type, pairs, ipairs, tonumber, tostring, pcall, rawget
local floor, max = math.floor, math.max

Rz.DIAS = 30        -- lo que dura un «no» (días)
Rz.LEJOS = 600      -- «está lejos» sin saber a cuánto estaba: más de 10 min de camino
Rz.CERCA = 300      -- «está lejos» nunca quita lo que está a menos de esto (5 min)
Rz.QUITADOS = 30    -- cuántas cosas quitadas se recuerdan una por una
Rz.CUENTA_DIAS = 35 -- días de la cuenta de quitados (el KPI)

local PLANTILLA = { mazmorra = "mazmorra", montura = "montura", oficios = "oficio", cocinaPesca = "oficio", conseguir = "objeto",
	equipo = "equipo", escalon = "escalon", epica = "montura" } -- (1.9.9: tu equipo, y del 40 al 60)
local ESPECIAL = { mision = "mision", desbloquear = "mision", hacer = "hacer", recoger = "cerca", circuito = "cerca", objeto = "objeto" }
local SIEMPRE_DIFICIL = { mazmorra = true } -- (una mazmorra es de grupo)

local function reloj() return time and time() or 0 end
local function hoy()
	local ok, d = pcall(date, "%Y%m%d")
	return ok and type(d) == "string" and d or "0"
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function db()
	local p = M.Personaje()
	local r = p.rechazos
	if type(r) ~= "table" then
		r = {}
		p.rechazos = r
	end
	if type(r.f) ~= "table" then r.f = {} end
	if type(r.n) ~= "table" then r.n = {} end
	if type(r.q) ~= "table" then r.q = {} end
	-- (lo de más de Rz.DIAS días vuelve a ofrecerse; la cuenta guarda Rz.CUENTA_DIAS días)
	local ya = reloj()
	for k, x in pairs(r.f) do
		if type(x) ~= "table" or ya - (tonumber(x.t) or 0) > Rz.DIAS * 86400 then r.f[k] = nil end
	end
	for k, t in pairs(r.q) do if ya - (tonumber(t) or 0) > Rz.DIAS * 86400 then r.q[k] = nil end end
	local dias = {}
	for k in pairs(r.n) do dias[#dias + 1] = tostring(k) end
	if #dias > Rz.CUENTA_DIAS then
		table.sort(dias, function(a, b) return a > b end)
		for i = Rz.CUENTA_DIAS + 1, #dias do r.n[dias[i]] = nil end
	end
	return r
end

---------------------------------------------------------------------------
-- De qué clase es lo que quitas
---------------------------------------------------------------------------
local function dePlan(pl)
	if type(pl) ~= "table" then return nil end
	if pl.mision then return "mision", tonumber(pl.mision) end
	for _, m in ipairs(type(pl.metas) == "table" and pl.metas or {}) do
		if type(m) == "table" and m.mazmorra then return "mazmorra", m.mazmorra end
	end
	if pl.plantilla and PLANTILLA[pl.plantilla] then
		local c = type(pl.objeto) == "table" and tonumber(pl.objeto.item) or pl.plantilla
		return PLANTILLA[pl.plantilla], c
	end
	return nil -- (tu plan)
end

function Rz.DePlantilla(clave) return PLANTILLA[clave] end

function Rz.Familia(it)
	if type(it) ~= "table" then return nil end
	local Pl = M.Planes
	if it.tipo == "plan" then return dePlan(Pl and Pl.De and Pl.De(it.id)) end
	if it.plan then
		local f, c = dePlan(Pl and Pl.De and Pl.De(it.plan))
		if f then return f, c end
	end
	local id = tostring(it.id or "")
	local pack, resto = id:match("^([^/]+)/(.+)$")
	if pack == M.PACK then
		-- (1.9.1: y de qué misión es, para no volver a ofrecerla; las demás de «mis-rutas» son tus rutas)
		local q
		if resto == "desbloquear" then q = tonumber(M.Personaje().desbloqueando)
		elseif resto == "mision" then q = M.Seguida and M.Seguida.Actual() end
		return ESPECIAL[resto], q
	end
	if M.Oficios and pack == M.Oficios.PACK then return "oficio", id end
	local G = M.Guias
	local ok, ficha = pcall(function() return G and G.Ficha and G.Ficha(id) end)
	if ok and type(ficha) == "table" and ficha.categoria == "nivel" then return "nivel", id end
	if id ~= "" then return "guia", id end
	return nil
end

---------------------------------------------------------------------------
-- ¿Se ofrece?
---------------------------------------------------------------------------
local function conPeligro(o)
	if SIEMPRE_DIFICIL[o.familia] then return true end
	local p = o.peligro
	return type(p) == "table" and (p.elite or p.grupo or p.alto) and true or false
end

function Rz.Ofrece(o)
	if type(o) ~= "table" or not o.familia then return true end
	local r = db()
	if o.clave and r.q[o.familia .. ":" .. tostring(o.clave)] then return false end -- (1.9.1: justo lo que quitaste)
	if o.qid and r.q[o.familia .. ":" .. tostring(o.qid)] then return false end -- (o la cadena que empieza con ella)
	local x = r.f[o.familia]
	if type(x) ~= "table" or not x.r then return true end
	if x.i or x.r == "nointeresa" then
		if o.familia ~= "mision" then return false end
		if x.c and o.clave and tostring(x.c) == tostring(o.clave) then return false end
	end
	if (x.d or x.r == "dificil") and conPeligro(o) then return false end
	if x.s or x.r == "lejos" then
		local seg = tonumber(o.seg)
		if seg and seg > max(Rz.CERCA, tonumber(x.s) or Rz.LEJOS) then return false end
	end
	return true
end

function Rz.Razon(familia)
	local x = db().f[familia]
	if type(x) ~= "table" then return nil end
	return x.r or false
end

function Rz.Cuenta(dias)
	local r = db()
	local desde = reloj() - (tonumber(dias) or 7) * 86400
	local ok, corte = pcall(date, "%Y%m%d", desde)
	corte = ok and corte or "0"
	local n = 0
	for k, v in pairs(r.n) do if tostring(k) > corte then n = n + (tonumber(v) or 0) end end
	return n
end

---------------------------------------------------------------------------
-- La pregunta
---------------------------------------------------------------------------
local function anotar(familia, clave, razon, seg)
	local x = db().f[familia]
	if type(x) ~= "table" then
		x = {}
		db().f[familia] = x
	end
	-- (1.9.1: una razón nueva no borra la de antes; de «lejos», lo más cerca que te quedó lejos)
	-- (sin razón, la fecha no se mueve: quitar otra cosa no alarga los 30 días de la de antes)
	x.r = razon or x.r or false
	if razon or not x.t then x.t = reloj() end
	if razon == "lejos" then
		seg = floor(tonumber(seg) or Rz.LEJOS)
		x.s = x.s and math.min(x.s, seg) or seg
	elseif razon == "dificil" then x.d = true
	elseif razon == "nointeresa" then x.i, x.c = true, clave end
end

-- 1.9.1 (30): justo lo que quitaste, para no volver a ofrecerlo (si == false: «Deshacer»).
local function recordar(familia, clave, si)
	if clave == nil then return end
	local q = db().q
	q[familia .. ":" .. tostring(clave)] = si ~= false and reloj() or nil
	local n, vieja = 0, nil
	for k, t in pairs(q) do
		n = n + 1
		if not vieja or t < q[vieja] or (t == q[vieja] and k < vieja) then vieja = k end
	end
	if n > Rz.QUITADOS then q[vieja] = nil end
end

-- 1.9.1: ¿la quitaste? (y Rz.Volver: la elegiste otra vez)
function Rz.Quitada(familia, clave) return db().q[familia .. ":" .. tostring(clave)] ~= nil end
function Rz.Volver(familia, clave) if Rz.Quitada(familia, clave) then recordar(familia, clave, false) end end

local function contar(d)
	local r = db()
	local k = hoy()
	r.n[k] = max(0, (tonumber(r.n[k]) or 0) + d)
	if r.n[k] == 0 then r.n[k] = nil end
	db() -- (y lo de más días se va)
end

-- A cuánto estaba lo que quitas: lo que dice la flecha si era lo que seguías.
function Rz.SegDe(it, op)
	if type(op) == "table" and tonumber(op.seg) then return tonumber(op.seg) end
	if type(it) ~= "table" or not (it.activa or it.tipo == "plan") then return nil end
	local V = N.Viaje
	if not (V and V.UltimaMuestra) then return nil end
	local ok, est, _, _, seg = pcall(V.UltimaMuestra, true)
	if ok and est and tonumber(seg) and seg > 0 then return seg end
	return nil
end

local function parati()
	local Pt = M.ParaTi
	if Pt and Pt.AlRechazar then Pt.AlRechazar() end -- (avisa con PARATI)
end

local function anclaPlanes()
	local ui = M.PlanesUI
	local s = ui and ui.secAhora
	if s and s.IsVisible and s:IsVisible() then return s end
	return nil
end

function Rz.AlQuitar(it, op)
	op = type(op) == "table" and op or {}
	local familia, clave = op.familia, op.clave
	if not familia then familia, clave = Rz.Familia(it) end
	if not familia then return false end
	-- 1.9.1: quitar algo que ya terminaste no es un rechazo: ni se cuenta ni se pregunta por qué.
	if op.hecha then return Rz.MenuDeshacer(L["Ya lo habías terminado"], op.deshacer) end
	contar(1)
	-- (1.9.1: «Dejar de seguirlo» es una pausa: se queda en espera, salvo que elijas un motivo)
	if not op.pausa then recordar(familia, clave) end
	parati()
	local dueno = op.dueno
	if not (dueno and dueno.IsVisible and dueno:IsVisible()) then dueno = anclaPlanes() end
	if not dueno or enCombate() or not (K and K.Menu) then return false end
	local seg = Rz.SegDe(it, op)
	local deshacer = op.deshacer
	local opciones = {
		{ valor = "titulo", texto = L["¿Por qué lo quitaste?"], apagada = true },
		{ valor = "hecha", texto = L["Ya lo hice"], icono = "ic-exito" },
		{ valor = "lejos", texto = L["Está lejos"], icono = "ic-mapa" },
		{ valor = "dificil", texto = L["Es difícil"], icono = "ic-alerta" },
		{ valor = "nointeresa", texto = L["Ya no me interesa"], icono = "ic-cerrar" },
		{ separador = true },
	}
	if deshacer then opciones[#opciones + 1] = { valor = "deshacer", texto = L["Deshacer"], icono = "ic-flecha" } end
	opciones[#opciones + 1] = { valor = "saltar", texto = L["Mejor no digo"] }
	-- (cerrar la pregunta con un clic fuera cuenta como saltarla; «Deshacer» deja lo aprendido como estaba)
	local antes = db().f[familia]
	local copia
	if antes then
		copia = {}
		for k, v in pairs(antes) do copia[k] = v end
	end
	anotar(familia, clave, false)
	M.RechazosUI.menu, M.RechazosUI.familia = opciones, familia
	K.Menu(dueno, opciones, nil, function(v)
		if v == "deshacer" then
			db().f[familia] = copia
			recordar(familia, clave, false)
			contar(-1)
			parati()
			if deshacer then deshacer() end
		elseif v == "hecha" then
			-- (1.9.1: no enseña nada de los parecidos ni cuenta como rechazo; solo no se vuelve a ofrecer)
			db().f[familia] = copia
			contar(-1)
			recordar(familia, clave)
			if N.Uso and N.Uso.Anotar then N.Uso.Anotar("planes", "porque.hecha") end
			parati()
			M.Avisar("PLAN_AVANCE")
		elseif v == "lejos" or v == "dificil" or v == "nointeresa" then
			anotar(familia, clave, v, seg)
			recordar(familia, clave)
			if N.Uso and N.Uso.Anotar then N.Uso.Anotar("planes", "porque." .. v) end
			parati()
			M.Avisar("PLAN_AVANCE")
		end
	end, 220)
	return true
end

-- 1.9.1 (31): «Deshacer» ahí mismo, sin aviso (quitar varios de una vez). -> true si salió
function Rz.MenuDeshacer(titulo, deshacer)
	local dueno = anclaPlanes()
	if not dueno or enCombate() or not (K and K.Menu) then return false end
	local opciones = { { valor = "titulo", texto = titulo, apagada = true }, { valor = "deshacer", texto = L["Deshacer"], icono = "ic-flecha" } }
	M.RechazosUI.menu, M.RechazosUI.familia = opciones, nil
	K.Menu(dueno, opciones, nil, function(v) if v == "deshacer" then deshacer() end end, 220)
	return true
end

function Rz.Olvidar()
	M.Personaje().rechazos = nil
	M.RechazosUI.menu, M.RechazosUI.familia = nil, nil
end
