-- Alfa - Lya: lo nuevo para ti (1.4.3, 21). toxic3000 / La Jauría. GPL-3.0.
--
--   De lo nuevo de una versión, lo que de verdad te sirve a ti: según tu
--   clase, tu papel (sanador o no), tus oficios y tu nivel, y nunca algo de un
--   módulo que no tienes. No es la lista completa (esa la da la bienvenida).
--   Cada punto puede llevar sus etiquetas:
--     clases = { "PRIEST", ... }   oficios = { 182, 186, ... } (línea de habilidad)
--     sanador = true               nivelMin / nivelMax        modulo = "pesca"
--     peso (más alto: más arriba)  ver = fn (su botón «Ver»)
--   Un punto con clase u oficio tuyo sube arriba; uno con etiquetas que no son
--   tuyas no sale. Sin etiquetas, sale para todos.
--   La bienvenida (Alfa_Bienvenida, del Núcleo) puede pasar los suyos:
--     AlfaLya.LoNuevoParaTi(puntos [, n]) -> los n más tuyos (de fábrica, 4)
--   Sin puntos, los de esta versión que conoce Lya (Lo de Lya y de Hoy).
--   Hoy los enseña en «Para ti ahora» los primeros 7 días de una versión
--   nueva (Inicio/ParaTi.lua), hasta que le das «Entendido».
--
--   Ln.Para(puntos, n) -> { punto, ... }   Ln.Perfil() -> { clase, nivel, oficios = { [linea] = rango }, sanador }
--   Ln.PUNTOS (los de la 1.4.3)

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local L = M.L

local type, tonumber, ipairs, pairs, pcall, rawget, sort = type, tonumber, ipairs, pairs, pcall, rawget, table.sort

local Ln = {}
M.LoNuevo = Ln

local SANADORES = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true }
local RECOLECCION = { 182, 186, 393, 356 } -- herboristería, minería, desuello, pesca

local function leer(v) if issecretvalue and issecretvalue(v) then return nil end return v end

local function rango(linea)
	local C = A.Compat
	if C and type(C.GetSkillRank) == "function" then
		local ok, r = pcall(C.GetSkillRank, linea)
		if ok and type(leer(r)) == "number" then return r end
	end
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, linea)
		if ok and type(info) == "table" then return tonumber(leer(info.rank)) end
	end
	return nil
end

function Ln.Perfil()
	local clase = nil
	if UnitClass then clase = select(2, UnitClass("player")) end
	clase = leer(clase)
	local nivel = tonumber(leer(UnitLevel and UnitLevel("player")))
	local oficios = {}
	for _, l in ipairs({ 164, 165, 171, 182, 186, 197, 202, 333, 393, 185, 129, 356 }) do
		local r = rango(l)
		if r and r > 0 then oficios[l] = r end
	end
	return { clase = type(clase) == "string" and clase or nil, nivel = nivel or 1, oficios = oficios, sanador = SANADORES[clase] == true }
end

local function abrir(fn) return function() if N.FueraDeCombate then N.FueraDeCombate("lya.lonuevo", fn) else fn() end end end
local function hoy() N.Abrir("inicio") end

-- Lo de esta versión que Lya conoce (lo suyo y lo de Hoy).
Ln.PUNTOS = {
	{ icono = "ic-exito", texto = "Tus logros de Alfa: lo que vas juntando con Lya, con su página (/alfa logros).", peso = 3,
		ver = abrir(function() if M.Logros then M.Logros.Abrir() end end) },
	{ icono = "ic-hoy", texto = "«Tu plan de 30 minutos» en Hoy: lo que más te conviene hacer ahora, a un clic.", nivelMax = 59, peso = 5, ver = abrir(hoy) },
	{ icono = "ic-huella", texto = "Tu montura en Hoy: cuánto te falta de nivel y de oro, y cuánto cuesta.", nivelMin = 25, peso = 6, montura = true, ver = abrir(hoy) },
	{ icono = "ic-oro", texto = "Tu oro por hora de la sesión, en Hoy en números.", peso = 2, ver = abrir(hoy) },
	{ icono = "ic-oro", texto = "Tu oro por hora también cuenta lo que juntas recolectando y pescando.", oficios = RECOLECCION, peso = 4, ver = abrir(hoy) },
	{ icono = "ic-reloj", texto = "Lya te avisa de tu descanso y te lleva a la posada más cercana.", nivelMax = 59, peso = 3 },
	{ icono = "ic-ajustes", texto = "Al llegar a 10, 20, 40 y 60, Lya te prepara Alfa para lo que viene, con un clic.", nivelMax = 59, peso = 4 },
	{ icono = "ic-mazmorra", texto = "En las mazmorras, Lya te da un consejo para el siguiente jefe, nunca en combate.", nivelMin = 13, peso = 4 },
	{ icono = "ic-curacion", texto = "Sanando en mazmorras, Lya te cuenta qué cuidar de cada jefe.", sanador = true, nivelMin = 13, peso = 5 },
	{ icono = "ic-lobo", texto = "Lya tiene días: se le nota contenta, cansada o preocupada.", peso = 1 },
	{ icono = "ic-lista", texto = "Lya ya no te repite un dato en la misma semana, y ahora eliges cuánto habla con tres niveles claros.", peso = 2,
		ver = abrir(function() N.Abrir("lya") end) },
	{ icono = "ic-comunidad", texto = "Copia tu historia para presumirla en Discord, sin tu nombre ni tu reino.", peso = 1,
		ver = abrir(function() N.Abrir("lya") end) },
}

local function contiene(lista, x)
	for _, y in ipairs(lista) do if y == x then return true end end
	return false
end

local function tieneMontura()
	local I = rawget(_G, "AlfaInicio")
	if type(I) == "table" and type(I.Montura) == "function" then
		local ok, e = pcall(I.Montura)
		if ok and type(e) == "table" then return e.tiene == true end
	end
	return false
end

-- -> nil (no es para ti) o lo cerca que está de ti (más alto, más arriba).
local function cuanto(p, yo)
	if type(p) ~= "table" or type(p.texto) ~= "string" then return nil end
	local extra = 0
	if p.modulo and not N.ModuloPorId(p.modulo) then return nil end
	if p.nivelMin and yo.nivel < p.nivelMin then return nil end
	if p.nivelMax and yo.nivel > p.nivelMax then return nil end
	if p.clases then
		if not (yo.clase and contiene(p.clases, yo.clase)) then return nil end
		extra = extra + 10
	end
	if p.sanador then
		if not yo.sanador then return nil end
		extra = extra + 8
	end
	if p.oficios then
		local mio = false
		for _, l in ipairs(p.oficios) do if yo.oficios[l] then mio = true end end
		if not mio then return nil end
		extra = extra + 6
	end
	if p.montura and tieneMontura() then return nil end
	return (tonumber(p.peso) or 1) + extra
end

function Ln.Para(puntos, n)
	puntos = type(puntos) == "table" and puntos or Ln.PUNTOS
	local yo = Ln.Perfil()
	local l = {}
	for i, p in ipairs(puntos) do
		local c = cuanto(p, yo)
		if c then l[#l + 1] = { p = p, c = c, i = i } end
	end
	sort(l, function(a, b) if a.c ~= b.c then return a.c > b.c end return a.i < b.i end)
	local out = {}
	for i = 1, math.min(n or 4, #l) do
		local p = l[i].p
		out[i] = { icono = p.icono or "ic-info", titulo = p.titulo and L[p.titulo] or nil, texto = L[p.texto], ver = p.ver, original = p }
	end
	return out
end
