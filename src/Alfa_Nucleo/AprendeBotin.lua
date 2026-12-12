-- Alfa - Núcleo: el botín que viste tú, junto con el de tu hermandad (1.7.2, punto 24). toxic3000 / La Jauría. GPL-3.0.
--
-- Los % de las bases son del juego clásico; los de Forever solo se saben abriendo cuerpos, y uno solo junta pocos:
-- 16 criaturas con muestra suficiente de 72, en semanas. Cada Alfa de la hermandad cuenta lo suyo y se lo pasa a
-- los demás (Alfa_Manada/Aprende.lua, Red g, tipo b, con el mismo permiso de siempre: manada.aprendeCompartir).
--
-- Cada mensaje trae la cuenta ENTERA de una criatura («la abrí 40 veces y esto salió tantas»), no lo nuevo: si se
-- pierde uno, el siguiente lo arregla, y recibirlo dos veces no cuenta doble. Por eso se guarda por persona:
--   d.bm[ref][cuenta] = "día;firma;k;objeto,n,objeto,n..."
--     cuenta = un número al azar por cuenta del juego (d.yo): los personajes de alguien comparten lo aprendido y sin
--              esto sus tres personajes contarían triple. firma = quién lo dijo (Ap.Firma, nunca su nombre).
--
-- Para que nadie tuerza los números:
--   * de una persona pesan LOBO_K aperturas como mucho (sus veces se reducen en proporción);
--   * una criatura que tú no has abierto necesita a dos personas; y un objeto que solo dijo una y las bases no traen
--     no se enseña (solo[objeto]);
--   * topes: LOBOS por criatura, MAX_BM criaturas, BM_DIAS días.
--
-- API (N.Aprende = Ap):
--   Ap.BotinJunto(ref) -> { k, propio, lobos, n = { [objeto] = veces }, solo = { [objeto] = true } } | nil
--     k = aperturas en total; propio = las tuyas; lobos = de cuántas personas más
--   Ap.RefsBotin() -> { ref, ... }        las que tienen algo (lo tuyo o lo de la hermandad)
--   Ap.BotinPorObjeto() -> { [objeto] = { [ref] = { pct, k, solo, lobos } } }
--   Ap.CambioBotin(ref)                   cambió lo de esa criatura (sin ref: todo)
--   Ap.AlAbrir(fn)                        fn(ref) cada vez que abres un cuerpo u objeto
--   Ap.BotinDeManada(ref, dato, de) -> "nuevo" | "visto" | nil   dato = { k, yo, ob = { objeto, n, ... } }
--   Ap.MiCuenta() -> número               Ap.CuantosJuntos() -> criaturas que sumaron algo de otros

local _, N = ...
local Ap = N.Aprende
if type(Ap) ~= "table" then return end

local type, pairs, ipairs, tonumber, tostring, next = type, pairs, ipairs, tonumber, tostring, next
local floor, min, max, random = math.floor, math.min, math.max, math.random
local gmatch, format, concat, sort = string.gmatch, string.format, table.concat, table.sort

Ap.LOBO_K = 50
Ap.LOBOS = 5
Ap.MAX_BM = 400     -- (con LOBOS: ~150 KB lleno del todo; un compañero de verdad, unos 4 KB)
Ap.BM_DIAS = 90
Ap.BM_PARES = 24    -- (lo más visto en el juego: 15 objetos distintos en una criatura)

local function hoy() return floor(((rawget(_G, "time") and time()) or 0) / 86400) end
local function guardado()
	local d = Ap.Datos()
	if type(d.bm) ~= "table" then d.bm = {} end
	return d
end

function Ap.MiCuenta()
	local d = Ap.Datos()
	if not tonumber(d.yo) then d.yo = random(1, 16777215) end
	return d.yo
end

-- "día;firma;k;objeto,n,..." -> día, firma, k, texto de los pares
local function partes(s)
	if type(s) ~= "string" then return nil end
	local a, b, c, p = s:match("^(%d+);(%d+);(%d+);(.*)$")
	if not a then return nil end
	return tonumber(a), tonumber(b), tonumber(c), p
end

---------------------------------------------------------------------------
-- Junto
---------------------------------------------------------------------------
local junto = {} -- ref -> tabla | { vacio = true }
local inversa, objetosDe, faltan -- (al revés, abajo)
local version -- la de Ap.botinVersion con la que se armó todo esto
local function alDia()
	if version == Ap.botinVersion then return end
	junto, inversa, objetosDe, faltan, version = {}, nil, nil, nil, Ap.botinVersion
end

local function armar(ref)
	local d = Ap.Datos()
	local n, quienes, propio, k, lobos = {}, {}, 0, 0, 0
	local b = d.b[ref]
	if type(b) == "table" and (tonumber(b.k) or 0) > 0 then
		propio, k = b.k, b.k
		for item, v in pairs(b) do
			if type(item) == "number" and type(v) == "number" then n[item], quienes[item] = v, 2 end
		end
	end
	for _, s in pairs(type(d.bm) == "table" and type(d.bm[ref]) == "table" and d.bm[ref] or {}) do
		local _, _, kl, pares = partes(s)
		if kl and kl > 0 then
			lobos = lobos + 1
			local peso = min(1, Ap.LOBO_K / kl)
			k = k + min(kl, Ap.LOBO_K)
			for item, v in gmatch(pares, "(%d+),(%d+)") do
				item, v = tonumber(item), tonumber(v)
				n[item] = (n[item] or 0) + v * peso
				quienes[item] = (quienes[item] or 0) + 1
			end
		end
	end
	if k <= 0 or (propio == 0 and lobos < 2) then return { vacio = true, propio = propio } end
	local solo
	for item, v in pairs(n) do
		n[item] = min(k, max(1, floor(v + 0.5)))
		if quienes[item] < 2 then solo = solo or {} solo[item] = true end
	end
	return { k = k, propio = propio, lobos = lobos, n = n, solo = solo }
end

function Ap.BotinJunto(ref)
	ref = tonumber(ref)
	if not ref then return nil end
	alDia()
	local c = junto[ref]
	local b = Ap.Datos().b[ref]
	if not c or c.propio ~= (type(b) == "table" and tonumber(b.k) or 0) then c = armar(ref) junto[ref] = c end
	return not c.vacio and c or nil
end

function Ap.RefsBotin()
	local d = Ap.Datos()
	local out = {}
	for ref in pairs(d.b) do if type(ref) == "number" then out[#out + 1] = ref end end
	for ref in pairs(type(d.bm) == "table" and d.bm or {}) do
		if type(ref) == "number" and d.b[ref] == nil then out[#out + 1] = ref end
	end
	return out
end

function Ap.CuantosJuntos()
	local n = 0
	for ref in pairs(type(Ap.Datos().bm) == "table" and Ap.Datos().bm or {}) do
		local j = Ap.BotinJunto(ref)
		if j and j.lobos > 0 then n = n + 1 end
	end
	return n
end

---------------------------------------------------------------------------
-- Al revés: por objeto. Lo tuyo, de una vez (como antes); lo de la hermandad puede ser mucho, así que entra en
-- pedacitos la primera vez, y después solo se rehace la criatura que cambió (antes, cada cuerpo abierto tiraba todo).
---------------------------------------------------------------------------
local function quitar(ref)
	for _, item in ipairs(objetosDe[ref] or {}) do
		local l = inversa[item]
		if l then
			l[ref] = nil
			if not next(l) then inversa[item] = nil end
		end
	end
	objetosDe[ref] = nil
end
local function poner(ref)
	quitar(ref)
	local j = Ap.BotinJunto(ref)
	if not j then return end
	local l = {}
	for item, v in pairs(j.n) do
		local t = inversa[item]
		if not t then t = {} inversa[item] = t end
		t[ref] = { pct = floor(v * 1000 / j.k + 0.5) / 10, k = j.k, solo = j.solo and j.solo[item] or nil, lobos = j.lobos }
		l[#l + 1] = item
	end
	objetosDe[ref] = l
end
local function pedazo()
	if not faltan then return end
	for _ = 1, 15 do
		local ref = table.remove(faltan)
		if not ref then faltan = nil return end
		poner(ref)
	end
	return true
end
function Ap.BotinPorObjeto()
	alDia()
	if inversa then return inversa end
	inversa, objetosDe, faltan = {}, {}, nil
	local d = Ap.Datos()
	local propias = {}
	for ref in pairs(d.b) do if type(ref) == "number" then propias[#propias + 1] = ref end end
	for _, ref in ipairs(propias) do poner(ref) end
	local otras = {}
	for ref in pairs(type(d.bm) == "table" and d.bm or {}) do
		if type(ref) == "number" and d.b[ref] == nil then otras[#otras + 1] = ref end
	end
	if #otras > 0 then
		faltan = otras
		if N.PorPedazos and #otras > 15 then N.PorPedazos(pedazo) else while pedazo() do end end
	end
	return inversa
end

function Ap.CambioBotin(ref)
	alDia()
	Ap.botinVersion = (Ap.botinVersion or 0) + 1
	if ref == nil then return end -- (todo: se rehace al preguntar)
	version = Ap.botinVersion
	junto[ref] = nil
	if inversa then poner(ref) end
end
function Ap.OlvidarBotin() Ap.CambioBotin(nil) end

---------------------------------------------------------------------------
-- Lo que abres tú
---------------------------------------------------------------------------
local oyentes = {}
function Ap.AlAbrir(fn) if type(fn) == "function" then oyentes[#oyentes + 1] = fn end end
function Ap.Abierto(ref)
	Ap.CambioBotin(ref)
	for _, fn in ipairs(oyentes) do N.Intentar("aprende.alAbrir", fn, ref) end
end

---------------------------------------------------------------------------
-- Lo que llega
---------------------------------------------------------------------------
local function contar(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- El más flojo (el que menos abrió) deja su lugar a quien abrió más.
local function hacerLugar(l, k)
	if contar(l) < Ap.LOBOS then return true end
	local peor, kp
	for quien, s in pairs(l) do
		local _, _, kl = partes(s)
		kl = kl or 0
		if not kp or kl < kp then peor, kp = quien, kl end
	end
	if not peor or kp >= k then return false end
	l[peor] = nil
	return true
end

function Ap.BotinDeManada(ref, dato, de)
	ref = tonumber(ref)
	if not ref or ref == 0 or type(dato) ~= "table" or de == nil then return nil end
	local k, yo = tonumber(dato.k), tonumber(dato.yo)
	if not (k and k >= 1 and yo and yo >= 1) then return nil end
	if yo == Ap.MiCuenta() then return nil end -- (otro personaje tuyo: ya está en lo tuyo)
	local pares, ya = {}, {}
	local ob = type(dato.ob) == "table" and dato.ob or {}
	for i = 1, min(#ob, Ap.BM_PARES * 2) - 1, 2 do
		local item, n = tonumber(ob[i]), tonumber(ob[i + 1])
		if not (item and n) or item < 1 or n < 1 or n > k or ya[item] then return nil end
		ya[item] = true
		pares[#pares + 1] = format("%d,%d", item, n)
	end
	local d = guardado()
	local l = d.bm[ref]
	if type(l) ~= "table" then
		if contar(d.bm) >= Ap.MAX_BM then return nil end
		l = {}
	end
	local firma = Ap.Firma(de)
	local texto = format("%d;%.0f;%d;%s", hoy(), firma, k, concat(pares, ","))
	if l[yo] == texto then return "visto" end
	-- Una persona, una cuenta: la misma firma con otro número reemplaza a la suya de antes.
	for quien, s in pairs(l) do
		local _, f = partes(s)
		if f == firma and quien ~= yo then l[quien] = nil break end
	end
	if not l[yo] and not hacerLugar(l, k) then return nil end
	l[yo] = texto
	d.bm[ref] = l
	Ap.CambioBotin(ref)
	return "nuevo"
end

-- Lo de hace mucho (o roto) se va, al entrar.
function Ap.PodarBotin()
	local d = Ap.Datos()
	if type(d.bm) ~= "table" then return end
	local refs, t = {}, hoy()
	for ref in pairs(d.bm) do refs[#refs + 1] = ref end
	for _, ref in ipairs(refs) do
		local l = d.bm[ref]
		if type(l) == "table" then
			local fuera = {}
			for quien, s in pairs(l) do
				local dia = partes(s)
				if not dia or t - dia > Ap.BM_DIAS or dia - t > 2 then fuera[#fuera + 1] = quien end
			end
			for _, quien in ipairs(fuera) do l[quien] = nil end
		end
		if type(l) ~= "table" or not next(l) then d.bm[ref] = nil end
	end
end

---------------------------------------------------------------------------
-- Lo que sale: la cuenta entera de una criatura, lo que más salió primero
---------------------------------------------------------------------------
-- -> { k, yo, ob = { objeto, n, ... } } | nil
function Ap.BotinParaManada(ref)
	local b = Ap.Datos().b[tonumber(ref) or 0]
	local k = type(b) == "table" and tonumber(b.k) or 0
	if k <= 0 then return nil end
	local l = {}
	for item, n in pairs(b) do
		if type(item) == "number" and type(n) == "number" and n > 0 then l[#l + 1] = { item, min(n, k) } end
	end
	sort(l, function(a, c) if a[2] ~= c[2] then return a[2] > c[2] end return a[1] < c[1] end)
	local ob = {}
	for i = 1, min(#l, Ap.BM_PARES) do ob[#ob + 1], ob[#ob + 2] = l[i][1], l[i][2] end
	return { k = k, yo = Ap.MiCuenta(), ob = ob }
end
