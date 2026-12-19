-- Alfa - Rutas: planes que no se tiran (1.8.2, mejora 8). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, del 12 al 18/12: en Planes tocó «Ya no lo quiero» 5 veces y «Quitar» 2, y el aviso «Plan quitado» se fue
-- solo 2 de 2 (nadie lo leyó). Ahora quitar no avisa: la primera vez que quitas uno de cada clase, Alfa pregunta UNA
-- vez por qué (se puede saltar: un clic fuera o «Mejor no digo») y deja de ofrecerte los parecidos:
--   lejos       los de esa clase más lejos que el que quitaste (o que Rz.LEJOS, si no se sabía a cuánto estaba);
--   dificil     los de esa clase con peligro (élite, de grupo, nivel alto); una mazmorra siempre es de grupo;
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
--       no pregunta (se pregunta la próxima vez). Nunca en pelea (K.Menu no se abre en pelea).
--   Rz.Ofrece(o) -> bool      o = { familia, clave?, seg?, peligro? = { elite, grupo, alto } }: ¿se ofrece?
--       Lo leen las ideas de Planes (Pl.Ofrecidas: PaginaPlanes, VistaPlanes, Asistente) y «Para ti» (Pt.Lista).
--   Rz.SegDe(it, op) -> segundos | nil     a cuánto estaba (lo que decía la flecha si era lo que seguías)
--   Rz.Razon(familia) -> razon | false (la saltaste) | nil (nunca se preguntó)
--   Rz.Cuenta(dias) -> cuántos de Alfa quitaste en los últimos `dias` (el KPI: la base es la primera semana)
--   Rz.Olvidar() (el banco)     M.RechazosUI = { menu = las opciones de la última pregunta } (el banco)
--
-- Lo guardado (por personaje, chico): M.Personaje().rechazos = { f = { [familia] = { r, s, c, t } },
--   n = { ["aaaammdd"] = cuantos } } — r = razón o false, s = segundos de lejos, c = la clave, t = cuándo.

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
Rz.CUENTA_DIAS = 35 -- días de la cuenta de quitados (el KPI)

local PLANTILLA = { mazmorra = "mazmorra", montura = "montura", oficios = "oficio", cocinaPesca = "oficio", conseguir = "objeto" }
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
	-- (lo de más de Rz.DIAS días vuelve a ofrecerse; la cuenta guarda Rz.CUENTA_DIAS días)
	local ya = reloj()
	for k, x in pairs(r.f) do
		if type(x) ~= "table" or ya - (tonumber(x.t) or 0) > Rz.DIAS * 86400 then r.f[k] = nil end
	end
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
		return ESPECIAL[resto], nil -- (las demás de «mis-rutas» son tus rutas)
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
	local x = db().f[o.familia]
	if type(x) ~= "table" or not x.r then return true end
	if x.r == "nointeresa" then
		if o.familia == "mision" then return not (x.c and o.clave and tostring(x.c) == tostring(o.clave)) end
		return false
	end
	if x.r == "dificil" then return not conPeligro(o) end
	if x.r == "lejos" then
		local seg = tonumber(o.seg)
		if not seg then return true end
		return seg <= max(Rz.CERCA, tonumber(x.s) or Rz.LEJOS)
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
	x.r, x.c, x.t = razon or false, clave, reloj()
	-- (de «lejos»: lo más cerca que te quedó lejos)
	if razon == "lejos" and seg then x.s = floor(seg) else x.s = nil end
end

local function contar(d)
	local r = db()
	local k = hoy()
	r.n[k] = max(0, (tonumber(r.n[k]) or 0) + d)
	if r.n[k] == 0 then r.n[k] = nil end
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

local function anclaPlanes()
	local ui = M.PlanesUI
	local s = ui and ui.secAhora
	if s and s.IsVisible and s:IsVisible() then return s end
	return nil
end

function Rz.AlQuitar(it, op)
	op = type(op) == "table" and op or {}
	local familia, clave = Rz.Familia(it)
	if not familia then return false end
	contar(1)
	if db().f[familia] ~= nil then return false end -- (ya se preguntó por esta clase)
	local dueno = op.dueno
	if not (dueno and dueno.IsVisible and dueno:IsVisible()) then dueno = anclaPlanes() end
	if not dueno or enCombate() or not (K and K.Menu) then return false end
	local seg = Rz.SegDe(it, op)
	local deshacer = op.deshacer
	local opciones = {
		{ valor = "titulo", texto = L["¿Por qué lo quitaste?"], apagada = true },
		{ valor = "lejos", texto = L["Está lejos"], icono = "ic-mapa" },
		{ valor = "dificil", texto = L["Es difícil"], icono = "ic-alerta" },
		{ valor = "nointeresa", texto = L["Ya no me interesa"], icono = "ic-cerrar" },
		{ separador = true },
	}
	if deshacer then opciones[#opciones + 1] = { valor = "deshacer", texto = L["Deshacer"], icono = "ic-flecha" } end
	opciones[#opciones + 1] = { valor = "saltar", texto = L["Mejor no digo"] }
	-- (se pregunta una vez: cerrar la pregunta con un clic fuera cuenta como saltarla)
	anotar(familia, clave, false)
	M.RechazosUI.menu, M.RechazosUI.familia = opciones, familia
	K.Menu(dueno, opciones, nil, function(v)
		if v == "deshacer" then
			db().f[familia] = nil
			contar(-1)
			if deshacer then deshacer() end
		elseif v == "lejos" or v == "dificil" or v == "nointeresa" then
			anotar(familia, clave, v, seg)
			if N.Uso and N.Uso.Anotar then N.Uso.Anotar("planes", "porque." .. v) end
			M.Avisar("PARATI")
			M.Avisar("PLAN_AVANCE")
		end
	end, 220)
	return true
end

function Rz.Olvidar()
	M.Personaje().rechazos = nil
	M.RechazosUI.menu, M.RechazosUI.familia = nil, nil
end
