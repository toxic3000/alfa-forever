-- Alfa - Viaje: tu piso en el mapa a pie, seguido por continuidad (1.5.8). toxic3000 / La Jauría. GPL-3.0.
--
-- WoW Forever no da tu altura (UnitPosition da z = 0): en una ciudad con pisos (Ventormenta sobre su
-- suelo escondido, Forjaz bajo la montaña, Entrañas bajo las ruinas) el buscador adivinaba en cada
-- pregunta con IsIndoors() y salía por el suelo de abajo o por el techo. Ahora se sigue tu nodo del
-- mapa a pie como lo vives: cada MIRAR s si te moviste MOVIDO yd, el nodo de tu celda nueva que se une
-- (paso a paso) con el de antes; si ninguno se une (saltaste, caíste), el más alto que no esté más de
-- SUBE yd por encima del de antes («sube poco, baja lo que sea»). Al no saberlo (entrar, /reload, un
-- portal, un salto de más de SALTO yd) se siembra con IsIndoors() y nunca en una zona escondida.
-- Solo mira pedazos ya leídos fuera de una búsqueda (nada pesado en el cuadro de quien pregunta).
--
--   V.MiPiso() -> R, C, capa | nil       (tu nodo ahora; barato: se puede llamar en cada muestra)
--   Pi.NodoEn(c, x, y) -> R, C, capa | nil   (tu nodo si (x, y) es tu celda: el buscador lo usa de salida)
--   V.MiAltura() -> z | nil              (1.6.2: la de tu último piso conocido, cerca de donde estás)

local V, B = AlfaViaje, AlfaBase
local P = V._p
local Se = P.Senderos

local floor, abs, sqrt, max, huge = math.floor, math.abs, math.sqrt, math.max, math.huge

local Pi = {}
P.Piso = Pi

local MIRAR, MOVIDO, SALTO, SUBE = 0.25, 1, 30, 4
local VALE = 3 -- s: lo seguido vale así de viejo para el buscador (más, se vuelve a mirar)
local st = {} -- c, x, y, R, C, k, en (cuándo), z
Pi.estado = st
Pi.medidas = { seguidos = 0, sembrados = 0, saltos = 0, caidas = 0, sinLeer = 0 }

local function cerrado(c, R, C)
	return not Se.EstaAbierto(c, Se.ClaveDe(R, C))
end

-- Sembrar: los nodos de tu celda, el de «adentro/afuera», nunca escondido -> k | nil
local capas = {}
local BAJAS_YD, BAJAS_S = 60, 20 -- (1.7.2) lo que vale saber la altura donde te dejó un transporte
local function sembrar(c, R, C)
	local n = Se.CapasDe(c, R, C, capas)
	if n == 0 then return nil end
	if n == 1 then return capas[1] end
	-- 1.7.2: te acaba de dejar un transporte en un lugar de altura sabida: el piso más cercano a ella
	local b = Pi.baja
	if b and b.c == c and P.Ahora() <= b.hasta then
		local cx, cy = Se.Centro(R, C)
		if sqrt((cx - b.x) ^ 2 + (cy - b.y) ^ 2) <= BAJAS_YD then
			local k, dk
			for q = 1, n do
				local z = Se.AlturaDe(c, R, C, capas[q])
				local d = z and abs(z - b.z)
				if d and d <= Se.PISO and (not dk or d < dk) and not Se.Escondida(c, Se.ZonaDe(c, R, C, capas[q])) then k, dk = capas[q], d end
			end
			if k then return k end
		end
	end
	-- 1.5.10: parado en un puente no estás en el agua de abajo (ni nadando, en el puente de arriba)
	local todos = {}
	for q = 1, n do todos[q] = { R, C, capas[q] } end
	todos = Se.SegunNado(c, todos)
	n = #todos
	for q = 1, n do capas[q] = todos[q][3] end
	if n == 1 then return capas[1] end
	local adentro = Se.Adentro()
	-- (primero la zona más grande: la 1 es la mayor; el suelo escondido bajo una ciudad es una zona
	-- chica. Luego, de esa zona, el de adentro/afuera: en Ventormenta las calles son del edificio de
	-- la ciudad, así que «afuera» solo no sirve)
	local az
	for q = 1, n do
		local zn = Se.ZonaDe(c, R, C, capas[q])
		if not Se.Escondida(c, zn) and zn and (not az or zn < az) then az = zn end
	end
	local mejor, alguno
	for q = 1, n do
		local k = capas[q]
		local zn = Se.ZonaDe(c, R, C, k)
		if not Se.Escondida(c, zn) and (not az or zn == az) then
			alguno = alguno or k
			local _, edificio = Se.AlturaDe(c, R, C, k)
			local int = Se.InteriorDe(c, R, C, k)
			if int ~= nil then edificio = int end
			if adentro == nil or edificio == adentro then mejor = mejor or k end
		end
	end
	return mejor or alguno or capas[1]
end

-- Seguir: de tu nodo de antes (R0, C0, k0) a la celda (R, C), por lados, hasta `pasos` pasos
-- dentro de la caja de las dos celdas (+1). -> k | nil
local function seguir(c, R0, C0, k0, R, C, z0)
	if R0 == R and C0 == C then
		if Se.Bandera(c, R, C, k0) then return k0 end
		return nil
	end
	local pasos = max(abs(R - R0), abs(C - C0)) + 1
	local rmin, rmax = math.min(R0, R) - 1, math.max(R0, R) + 1
	local cmin, cmax = math.min(C0, C) - 1, math.max(C0, C) + 1
	local visto = { [Se.IdDe(R0, C0, k0)] = true }
	local frente, hallados = { { R0, C0, k0 } }, nil
	for _ = 1, pasos do
		local nuevo = {}
		for _, n in ipairs(frente) do
			Se.Vecinos(c, n[1], n[2], n[3], function(R2, C2, k2)
				if R2 < rmin or R2 > rmax or C2 < cmin or C2 > cmax then return end
				local id = Se.IdDe(R2, C2, k2)
				if visto[id] then return end
				visto[id] = true
				if R2 == R and C2 == C then
					hallados = hallados or {}
					hallados[#hallados + 1] = k2
				else
					nuevo[#nuevo + 1] = { R2, C2, k2 }
				end
			end)
		end
		if hallados then break end
		frente = nuevo
		if #frente == 0 then break end
	end
	if not hallados then return nil end
	if #hallados == 1 or not z0 then return hallados[1] end
	-- (varios unidos: el más cercano en altura al de antes)
	local mejor, md = hallados[1], huge
	for _, k in ipairs(hallados) do
		local z = Se.AlturaDe(c, R, C, k)
		local d = z and abs(z - z0) or 50
		if d < md then mejor, md = k, d end
	end
	return mejor
end

-- Caíste o saltaste (nada se une): el más alto que no esté más de SUBE yd arriba del de antes
local function caer(c, R, C, z0)
	local n = Se.CapasDe(c, R, C, capas)
	if n == 0 then return nil end
	if n == 1 or not z0 then return sembrar(c, R, C) end
	local mejor, mz
	for q = 1, n do
		local k = capas[q]
		local z = Se.AlturaDe(c, R, C, k)
		if z and z <= z0 + SUBE and not Se.Escondida(c, Se.ZonaDe(c, R, C, k)) and (not mz or z > mz) then mejor, mz = k, z end
	end
	return mejor or sembrar(c, R, C)
end

local function nadando()
	local f = rawget(_G, "IsSwimming")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f)
	if not ok or (issecretvalue and issecretvalue(v)) then return nil end -- (no se sabe)
	return v and true or false
end
local function aNado(c, R, C, k)
	local fl = Se.Bandera(c, R, C, k)
	return fl ~= nil and Se.ClaseDe(fl) == 2
end

-- 1.7.2: un transporte te dejó en p (c, wx, wy, z): lo seguido hasta ahora no vale y se siembra con esa altura.
function Pi.Bajaste(p)
	if not (p and p.c and p.wx and p.wy and p.z) then return end
	Pi.baja = { c = p.c, x = p.wx, y = p.wy, z = p.z, hasta = P.Ahora() + BAJAS_S }
	st.k = nil
end

-- Mira tu nodo en (c, x, y) -> R, C, k | nil
function Pi.Actualizar(c, x, y)
	if not (c and x and y) or not V.SenderosListos(c) then return nil end
	local R, C = Se.Celda(x, y)
	local ahora = P.Ahora()
	local enBusqueda = Se.EnLaBusqueda()
	-- (fuera de una búsqueda solo con lo ya leído; dentro, la búsqueda ya lee con su presupuesto)
	if not enBusqueda and (cerrado(c, R, C) or (st.R and st.c == c and cerrado(c, st.R, st.C))) then
		Pi.medidas.sinLeer = Pi.medidas.sinLeer + 1
		if Pi.alFaltar then Pi.alFaltar(c, Se.ClaveDe(R, C)) end
		if st.c == c and st.R == R and st.C == C then return st.R, st.C, st.k end
		return nil
	end
	local Ri = Se.Ritmo
	local antes = Ri.noCeder
	Ri.noCeder = true -- (nada a medias: lo de aquí no cede)
	local k
	local salto = not st.k or st.c ~= c or sqrt((x - st.x) ^ 2 + (y - st.y) ^ 2) > SALTO
		or (Pi.entro and Pi.entro > (st.en or 0))
	if salto then
		k = sembrar(c, R, C)
		Pi.medidas.sembrados = Pi.medidas.sembrados + 1
		if st.k then Pi.medidas.saltos = Pi.medidas.saltos + 1 end
	else
		k = seguir(c, st.R, st.C, st.k, R, C, st.z)
		if k then
			Pi.medidas.seguidos = Pi.medidas.seguidos + 1
		else
			k = caer(c, R, C, st.z)
			Pi.medidas.caidas = Pi.medidas.caidas + 1
		end
		-- 1.5.10: ya nadas (saltaste al agua) y lo seguido es un piso seco con agua abajo: el agua
		-- (y al revés: no nadas y lo seguido es el agua de abajo del puente donde estás parado)
		if k then
			local nado = nadando()
			if nado ~= nil and nado ~= aNado(c, R, C, k) then
				local n = Se.CapasDe(c, R, C, capas)
				for q = 1, n do
					if aNado(c, R, C, capas[q]) == nado then k = capas[q] break end
				end
			end
		end
	end
	Ri.noCeder = antes
	if not k then return nil end
	local z = Se.AlturaDe(c, R, C, k)
	st.c, st.x, st.y, st.R, st.C, st.k, st.en = c, x, y, R, C, k, ahora
	if z then st.z, st.zx, st.zy = z, x, y elseif salto then st.z = nil end
	return R, C, k
end

-- Tu nodo si (x, y) cae en tu celda (lo mira si hace falta) -> R, C, k | nil
function Pi.NodoEn(c, x, y)
	local Rx, Cx = Se.Celda(x, y)
	local pc, px, py = P.Mundo(nil)
	-- (el buscador pregunta desde tu lugar: si (x, y) no es donde estás, no se sabe su piso)
	if pc ~= c or not (px and py) or sqrt((px - x) ^ 2 + (py - y) ^ 2) > Se.CEL * 1.5 then
		if st.c == c and st.R == Rx and st.C == Cx and P.Ahora() - (st.en or 0) <= VALE then return st.R, st.C, st.k end
		return nil
	end
	local R, C, k = Pi.Actualizar(c, x, y)
	if R == Rx and C == Cx then return R, C, k end
	return nil
end

-- 1.8.0 (atorado: otro camino): llevas ATORADO s caminando hacia la flecha sin avanzar en una celda de varios pisos:
-- lo seguido por continuidad pudo quedarse en otro piso (el juego no da tu altura). Se prueba el siguiente piso de tu
-- celda (nunca uno escondido); al volver a atorarte, el siguiente (con dos pisos, el de antes). -> capa nueva | nil
function Pi.OtroPiso()
	local c, x, y = P.Mundo(nil)
	if not (c and x and y) then return nil end
	local R, C = Se.Celda(x, y)
	if not (st.c == c and st.R == R and st.C == C and st.k) then Pi.Actualizar(c, x, y) end
	if not (st.c == c and st.R == R and st.C == C and st.k) then return nil end
	local n = Se.CapasDe(c, R, C, capas)
	if n < 2 then return nil end
	local i = 0
	for q = 1, n do if capas[q] == st.k then i = q end end
	-- (nunca uno que contradiga lo que dice el juego: si nadas, uno de agua; si no, uno seco)
	local nado = nadando()
	for d = 1, n - 1 do
		local k = capas[(i + d - 1) % n + 1]
		if not Se.Escondida(c, Se.ZonaDe(c, R, C, k)) and (nado == nil or nado == aNado(c, R, C, k)) then
			local z = Se.AlturaDe(c, R, C, k)
			st.k, st.en, st.x, st.y = k, P.Ahora(), x, y
			if z then st.z, st.zx, st.zy = z, x, y end
			Pi.medidas.otroPiso = (Pi.medidas.otroPiso or 0) + 1
			return k
		end
	end
	return nil
end

-- Tu nodo ahora (cada MIRAR s si te moviste MOVIDO yd)
function V.MiPiso()
	local c, x, y = P.Mundo(nil)
	if not (c and x and y) then return nil end
	if st.c == c and st.k and P.Ahora() - (st.en or 0) < MIRAR then return st.R, st.C, st.k end
	if st.c == c and st.k and sqrt((x - st.x) ^ 2 + (y - st.y) ^ 2) < MOVIDO and not (Pi.entro and Pi.entro > (st.en or 0)) then
		st.en = P.Ahora()
		return st.R, st.C, st.k
	end
	return Pi.Actualizar(c, x, y)
end

-- 1.6.2 (Valle de Pruebas): tu altura, la del último piso conocido de tu camino (en una celda de un
-- solo piso el mapa a pie no la guarda), si la viste a ALTURA_VALE yd o menos. -> z | nil
local ALTURA_VALE = 120
function V.MiAltura()
	local c, x, y = P.Mundo(nil)
	if not (c and x and y) then return nil end
	V.MiPiso()
	if st.c ~= c or not (st.z and st.zx) then return nil end
	if sqrt((x - st.zx) ^ 2 + (y - st.zy) ^ 2) > ALTURA_VALE then return nil end
	return st.z
end

-- (una pantalla de carga: lo seguido ya no vale)
if B.Evento then
	B.Evento("PLAYER_ENTERING_WORLD", function() Pi.entro = P.Ahora() + 0.001 end)
end

-- El banco: olvidar
Se.AlOlvidar[#Se.AlOlvidar + 1] = function()
	for k in pairs(st) do st[k] = nil end
	Pi.entro = nil
end
