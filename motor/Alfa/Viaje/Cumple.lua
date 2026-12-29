-- Alfa - Viaje: el tiempo que promete la flecha contra el que tardas de verdad (1.9.1, mejora 14). toxic3000 / La Jauría. GPL-3.0.
--
-- La flecha dice «≈ 5 min a pie» con las yardas del camino entre tu paso, como si nadie te pegara. En el camino peleas, nadas,
-- rodeas y te atoras: tardabas más de lo que decía, siempre, y Alfa no lo sabía. Aquí, por cada caminata que terminas, se
-- compara lo que habría tardado sin nada en medio con lo que tardó, y con las últimas se corrige la promesa (V.Segundos,
-- la cuenta de todo Alfa). Lo que cuenta y lo que no:
--   * caminatas de MIN_YD yardas o más por el mapa a pie, de tener el camino a llegar a su final;
--   * pelear, recoger y rodear cuentan (es lo que de veras tardas); parado sin pelear, solo los primeros QUIETO_S segundos
--     de cada vez (vender, leer o irte por un café no es el camino);
--   * lo esperado se suma por tramos a tu paso de ese momento: si te montas a la mitad, cada parte con lo suyo;
--   * a pie y montado, cada uno con lo suyo; nadando y en forma cuentan como a pie.
-- La corrección es la mediana de las últimas USA de ese modo, desde MIN_VIAJES, entre CORTO y LARGO: un viaje raro no la mueve.
-- Si los viajes no se parecen entre sí, se corrige a medias o nada (`calcular`).
-- Se guardan TOPE por personaje (AlfaCharDB.alfaViaje.cumple, un texto de unos 20 bytes cada una): «modo,esperado,dicho,real».
-- Lo lee tools/leer_juego.py. Nada por cuadro: corre con la muestra de la flecha.
--
--   P.Cumple.Paso(c, tx, ty, yd, ahora)   (Seguir.lua, en cada muestra con camino) yd: lo que falta de esta caminata
--   P.Cumple.Llego(c, tx, ty, ahora)   la flecha dio por llegado su destino (su radio puede ser de más de LLEGO_YD)
--   P.Cumple.Factor([estado]) -> número   por cuánto se multiplica lo prometido (1 mientras no se sabe)
--   P.Cumple.Rango([estado]) -> menos, más | nil   2.0.0: entre cuántas veces lo prometido tardas la mitad de las veces, solo
--     si tus viajes varían (VARIA); si se parecen, o no se sabe, nil: la flecha dice un solo número
--   P.Cumple.Error() -> cuántas, mediana del error (0-1) con lo dicho, y con lo esperado sin corregir

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, tonumber, floor, abs, max, min = type, tonumber, math.floor, math.abs, math.max, math.min
local sort, remove = table.sort, table.remove

local Cu = {}
P.Cumple = Cu

local MIN_YD = 150       -- yd: una más corta no dice nada
local LLEGO_YD = 20      -- yd del final: ya llegaste (hablas con él desde ahí)
local QUIETO_S = 10      -- s parado sin pelear que todavía son del camino, cada vez
local HUECO_S = 5        -- s sin muestras: una pantalla de carga; esa caminata no se cuenta
local TOPE = 24          -- caminatas guardadas por personaje
local USA, MIN_VIAJES = 9, 3
local CORTO, LARGO = 0.8, 2.5
local VARIA = 0.25       -- lo que se separan tus viajes de su mediana (de ida y vuelta) para decir un rango
local RARO = 5           -- tardar más de estas veces lo esperado es que te fuiste a otra cosa
Cu.TOPE, Cu.MIN_YD = TOPE, MIN_YD

local function guardadas(crea)
	local d = P.Personaje and P.Personaje()
	if type(d) ~= "table" then return nil end
	if type(d.cumple) ~= "table" then
		if not crea then return nil end
		d.cumple = {}
	end
	return d.cumple
end

local function modo(estado)
	return (estado or V.EstadoMovimiento()) == "montado" and "montado" or "pie"
end

local function leer(t)
	if type(t) ~= "string" then return nil end
	local m, e, d, r = t:match("^(%a+),(%d+),(%d+),(%d+)$")
	e, d, r = tonumber(e), tonumber(d), tonumber(r)
	if not (e and e > 0 and r and r > 0) then return nil end
	return m, e, d, r
end

local function mediana(t)
	if #t == 0 then return nil end
	sort(t)
	local n = #t
	return n % 2 == 1 and t[(n + 1) / 2] or (t[n / 2] + t[n / 2 + 1]) / 2
end

local rangos -- { [modo] = { menos, más } } de la misma lista
local factores, deQuien = nil, nil -- { pie, montado } de la lista `deQuien` (se rehace al anotar o al cambiar de personaje)
local function calcular(l)
	factores, deQuien, rangos = { pie = 1, montado = 1 }, l, {}
	for m in pairs(factores) do
		local t = {}
		for k = #l, 1, -1 do
			local mk, e, _, r = leer(l[k])
			if mk == m then t[#t + 1] = r / e end
			if #t == USA then break end
		end
		if #t >= MIN_VIAJES then
			-- 1.9.1 (su partida del 24/12): dos viajes con muchas peleas (tres veces lo previsto) duplicaban la promesa de los
			-- siguientes: fallaba 61 % en medio, contra 33 % sin corregir. Ahora pesa lo que se parecen: 26 %.
			local med = mediana(t)
			for i = 1, #t do t[i] = abs(t[i] - med) end
			local separan = mediana(t)
			local parecido = max(0, 1 - 2 * separan / med)
			local f = 1 + (max(CORTO, min(LARGO, med)) - 1) * parecido
			factores[m] = f
			-- 2.0.0: el rango, con la misma cuenta. Lo que ya se promete siempre queda adentro.
			if 1 - parecido >= VARIA then
				rangos[m] = { min(1, max(CORTO, med - separan) / f), max(1, min(LARGO, med + separan) / f) }
			end
		end
	end
end
function Cu.Factor(estado)
	local l = guardadas()
	if not l or #l < MIN_VIAJES then return 1 end
	if deQuien ~= l or not factores then calcular(l) end
	return factores[modo(estado)] or 1
end

function Cu.Rango(estado)
	Cu.Factor(estado) -- (deja `rangos` al día)
	local l = guardadas()
	local r = l and #l >= MIN_VIAJES and rangos and rangos[modo(estado)]
	if r then return r[1], r[2] end
end

function Cu.Error()
	local l = guardadas() or {}
	local con, sin = {}, {}
	for k = 1, #l do
		local _, e, d, r = leer(l[k])
		if e then con[#con + 1], sin[#sin + 1] = abs(d - r) / r, abs(e - r) / r end
	end
	return #con, mediana(con), mediana(sin)
end

local v -- la caminata de ahora
local function terminar()
	local x = v
	v = nil
	if not x or x.esperado < MIN_YD / 14 or x.real > x.esperado * RARO then return end
	local l = guardadas(true)
	if not l then return end
	l[#l + 1] = (x.montado > x.esperado / 2 and "montado" or "pie") .. "," .. floor(x.esperado + 0.5) .. ","
		.. floor(x.dicho + 0.5) .. "," .. floor(x.real + 0.5)
	-- (1.9.4: el resumen por versión, Alfa_Nucleo/MedidaVersion.lua)
	if Cu.AlTerminar then B.Intentar("flecha.cumple", Cu.AlTerminar, x.dicho, x.real) end
	while #l > TOPE do remove(l, 1) end
	factores = nil
end

local function misma(c, tx, ty)
	return v ~= nil and v.c == c and abs(v.tx - tx) < 1 and abs(v.ty - ty) < 1
end

function Cu.Paso(c, tx, ty, yd, ahora)
	if type(yd) ~= "number" then return end
	if not misma(c, tx, ty) then
		-- (otro destino: la de antes no se terminó y no se cuenta)
		v = nil
		if yd < MIN_YD then return end
		v = { c = c, tx = tx, ty = ty, en = ahora, mejor = yd, real = 0, esperado = 0, montado = 0, quieto = 0, dicho = V.Segundos(yd) or 0 }
		return
	end
	local dt = ahora - v.en
	if dt <= 0 then return end
	v.en = ahora
	if dt > HUECO_S then v = nil return end
	if V.Moviendote() == false and not P.EnCombate() then v.quieto = v.quieto + dt else v.quieto = 0 end
	if v.quieto <= QUIETO_S then v.real = v.real + dt end
	if yd < v.mejor then
		local m = modo()
		local s = (v.mejor - yd) / V.Velocidad()
		v.esperado, v.mejor = v.esperado + s, yd
		if m == "montado" then v.montado = v.montado + s end
	end
	if yd <= LLEGO_YD then terminar() end
end

function Cu.Llego(c, tx, ty, ahora)
	-- (si lo que faltaba era mucho, no llegaste por el camino: no se cuenta)
	if misma(c, tx, ty) and v.mejor <= 80 and ahora - v.en <= HUECO_S then terminar() else v = nil end
end
