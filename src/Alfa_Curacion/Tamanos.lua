-- Alfa - Curación: las medidas de tus marcos según el tamaño del grupo
-- (1.4.0, mejora 40). toxic3000 / La Jauría. GPL-3.0.
--
-- Con curacion.porTamano (de fábrica, sí) cada situación guarda sus propias
-- medidas: solo (tu marco con «Verte a ti estando solo»), en grupo (hasta 5)
-- y en banda. Lo que ajustas (ancho, alto, compañeros por columna y hacia
-- dónde crecen) se guarda en la situación en la que estás, y al cambiar de
-- situación se ponen solas las de la nueva (fuera de combate; si cambias en
-- una pelea, al terminarla). La primera vez cada situación empieza con tus
-- medidas de siempre: nada cambia hasta que ajustes algo estando ahí, o hasta
-- que elijas un acomodo para la banda. Se guarda por personaje (M.Datos().tamanos).
-- Los ajustes vivos son de toda la cuenta: N.Datos("curacion").base guarda los de fuera de la banda, para que el
-- acomodo de banda de un personaje no le llegue a otro.
-- 1.7.9: cada situación guarda también su orden, y la banda tiene tres acomodos de un clic: una columna
-- por grupo, compacto y por rol (tanques, sanadores y daño). Elegir uno solo cambia la banda.
--   Tm.Contexto() -> "solo" | "grupo" | "banda"
--   Tm.Medidas(ctx) -> { ancho, alto, porColumna, crecer } | nil
--   Tm.PonerAcomodo("grupos"|"compacta"|"rol") -> puesto, espera (en pelea: al salir)
--   Tm.Acomodo() -> cuál tiene tu banda | "medida"   Tm.DeBanda() -> las medidas de tu banda
--   Tm.Cambiar(ctx)   Tm.Texto() -> «Solo 84×32 · Grupo 84×32 · Banda 72×26»

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local type, pairs, ipairs, tonumber, format = type, pairs, ipairs, tonumber, string.format

local Tm = {}
M.Tamanos = Tm

local CLAVES = { "ancho", "alto", "porColumna", "crecer", "orden" }
local ES_CLAVE = { ancho = true, alto = true, porColumna = true, crecer = true, orden = true }
Tm.ACOMODOS = {
	grupos = { ancho = 84, alto = 32, porColumna = 5, crecer = "abajo", orden = "grupo" },
	compacta = { ancho = 72, alto = 26, porColumna = 5, crecer = "abajo", orden = "grupo" },
	rol = { ancho = 72, alto = 26, porColumna = 4, crecer = "derecha", orden = "rol" },
}
Tm.COMPACTA = Tm.ACOMODOS.compacta

local poniendo = false
local actual -- la situación cuyas medidas están puestas ahora
local espera -- el acomodo elegido en plena pelea, hasta que termina

local function opt(k) return N.Get(ID, k) end
local function activo() return opt("porTamano") ~= false end

local function tabla()
	local d = M.Datos()
	if type(d.tamanos) ~= "table" then d.tamanos = {} end
	return d.tamanos
end

function Tm.Contexto()
	if IsInRaid and N.Si(IsInRaid()) then return "banda" end
	if IsInGroup and N.Si(IsInGroup()) then return "grupo" end
	return "solo"
end

local function vivas()
	local m = {}
	for _, k in ipairs(CLAVES) do m[k] = opt(k) end
	return m
end

function Tm.Medidas(ctx) return tabla()[ctx or Tm.Contexto()] end

local function copia(m)
	local c = {}
	for _, k in ipairs(CLAVES) do c[k] = m[k] end
	return c
end

-- 1.7.9: lo de fuera de la banda, de toda la cuenta (los ajustes vivos pueden ser los de la banda de otro personaje).
local function base()
	local b = N.Datos(ID).base
	return type(b) == "table" and b or vivas()
end

-- 1.7.9: las medidas guardadas antes no traían su orden (era uno para todo): llevan el de siempre.
local function rellenar(t)
	for _, m in pairs(t) do
		if type(m) == "table" and m.orden == nil then m.orden = base().orden end
	end
end

-- Tus medidas de siempre, para una situación nueva: las de donde vienes, las de otra situación tuya o las de la
-- cuenta. Nunca las de la banda.
local function deSiempre(t)
	return copia(actual and actual ~= "banda" and t[actual] or t.grupo or t.solo or base())
end

-- Guarda las medidas de ahora en la situación en que se pusieron.
local function guardar()
	if not actual then return end
	tabla()[actual] = vivas()
end

local function poner(m)
	poniendo = true
	for _, k in ipairs(CLAVES) do
		if m[k] ~= nil and opt(k) ~= m[k] then N.Set(ID, k, m[k]) end
	end
	poniendo = false
end

-- Cambia a las medidas de `ctx` (fuera de combate).
function Tm.Cambiar(ctx)
	ctx = ctx or Tm.Contexto()
	if not activo() then actual = ctx return false end
	if M.EnCombate() then
		N.FueraDeCombate("curacion.tamanos", function() Tm.Cambiar() end)
		return false
	end
	if ctx == actual then return false end
	local t = tabla()
	rellenar(t)
	if actual then guardar() end
	if not t[ctx] then t[ctx] = deSiempre(t) end
	-- (antes de poner lo de la banda: la primera vez puedes entrar al juego ya en una)
	N.Datos(ID).base = copia(ctx ~= "banda" and t[ctx] or deSiempre(t))
	actual = ctx
	poner(t[ctx])
	return true
end

-- Las medidas de tu banda, estés donde estés.
function Tm.DeBanda()
	if activo() and actual ~= "banda" and type(tabla().banda) == "table" then return tabla().banda end
	return vivas()
end

-- 1.7.9: el acomodo de tu banda, con un clic. Solo toca la banda: lo de solo y lo de grupo se quedan.
function Tm.PonerAcomodo(clave)
	local a = Tm.ACOMODOS[clave]
	if not a then return false end
	if M.EnCombate() then
		espera = clave
		N.FueraDeCombate("curacion.acomodo", function() Tm.PonerAcomodo(espera) end)
		return true, true
	end
	espera = nil
	local t = tabla()
	if not activo() then
		-- (una medida para todo: cada situación empieza con esa, y solo cambia la banda)
		t.solo, t.grupo, t.banda = vivas(), vivas(), vivas()
		N.Set(ID, "porTamano", true)
	end
	if not actual then Tm.Cambiar() end
	rellenar(t)
	t.solo, t.grupo = t.solo or deSiempre(t), t.grupo or deSiempre(t)
	t.banda = {}
	for k, v in pairs(a) do t.banda[k] = v end
	if clave == "grupos" and opt("porGrupos") == false then N.Set(ID, "porGrupos", true) end
	if actual == "banda" then poner(t.banda) end
	if M.EnPrueba() then M.Prueba(M.EnPrueba()) end
	M.Avisar()
	return true
end

function Tm.Acomodo()
	if espera then return espera end
	local m = Tm.DeBanda()
	for clave, a in pairs(Tm.ACOMODOS) do
		local igual = clave ~= "grupos" or opt("porGrupos") ~= false
		for _, k in ipairs(CLAVES) do
			local v = m[k]
			if v == nil then v = opt(k) end
			if v ~= a[k] then igual = false end
		end
		if igual then return clave end
	end
	return "medida"
end

function Tm.BandaCompacta()
	Tm.PonerAcomodo("compacta")
	return tabla().banda
end

local NOMBRE = { solo = "Solo", grupo = "En grupo", banda = "En banda" }
function Tm.Texto()
	local partes = {}
	for _, ctx in ipairs({ "solo", "grupo", "banda" }) do
		local m = ctx == actual and vivas() or tabla()[ctx]
		if type(m) == "table" and tonumber(m.ancho) and tonumber(m.alto) then
			partes[#partes + 1] = format("%s %d\195\151%d", L[NOMBRE[ctx]], tonumber(m.ancho), tonumber(m.alto))
		end
	end
	return table.concat(partes, "  \194\183  ")
end
function Tm.Actual() return actual end

-- 1.4.0 (revisión): «Restablecer» de la página Curación (y «Restablecer todos
-- los ajustes») también olvida las medidas de cada situación: si no, al pasar
-- de solo a grupo volvían solas las que acababas de restablecer.
function Tm.Restablecer()
	M.Datos().tamanos, N.Datos(ID).base = {}, nil
	actual, espera = nil, nil
	-- 1.5.0: y las medidas de ahora, a las de fábrica. «Restablecer página» pone cada
	-- ajuste de fábrica uno por uno, y el de «porTamano» volvía a poner las de antes
	-- (las de solo) justo antes de llegar aquí: se quedaban como nuevas «de siempre».
	if not M.EnCombate() then
		poniendo = true
		for _, k in ipairs(CLAVES) do N.Set(ID, k, nil) end
		poniendo = false
	end
	if activo() and not M.EnCombate() then Tm.Cambiar() end
end

-- Lo que ajustas va a la situación en que estás.
N.Escuchar("SETTING_CHANGED", function(path)
	if poniendo or type(path) ~= "string" then return end
	-- Todos los ajustes de Curación (o de Alfa) de vuelta a los de fábrica.
	if path == ID or path == "" then Tm.Restablecer() return end
	local k = path:match("^" .. ID .. "%.(.+)$")
	if k and ES_CLAVE[k] then
		local si = activo()
		if si and actual then tabla()[actual] = vivas() end
		if not si or (actual and actual ~= "banda") then N.Datos(ID).base = vivas() end
	elseif k == "porTamano" then
		actual = nil
		if activo() then Tm.Cambiar() end
	end
end)

N.Evento("GROUP_ROSTER_UPDATE", function() if activo() then Tm.Cambiar() end end)
N.Evento("PLAYER_ENTERING_WORLD", function() N.Despues(2, function() if activo() then Tm.Cambiar() else actual = Tm.Contexto() end end) end)
