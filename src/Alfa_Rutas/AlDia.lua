-- Alfa - Rutas: una guía de nivel sigue al jugador (toxic3000 / La Jauría). GPL-3.0.
-- 1.5.6 (G2) «Ponerte al día»; 1.5.9b: ya no se pregunta, va sola
--
-- Antes el paso de ahora era siempre el primero que faltaba de la lista: a quien abría su guía a medio camino (nivel 35,
-- parado en Costasur) lo mandaba a las misiones de nivel 30 del principio, a Forjaz a entregar nada y de ida y vuelta
-- entre zonas. Ahora la guía va con él:
--   * Una ESTANCIA son los pasos seguidos de una misma zona. Al abrir la guía escoge por dónde entrar: la primera de tu
--     nivel, salvo que otra te rinda bastante más desde donde estás (la experiencia de sus misiones, según tu nivel,
--     entre lo que se tarda en llegar y en hacerlas).
--   * Se COMPROMETE: no cambia hasta que ahí no queda nada que puedas hacer. Luego, lo demás de esa misma zona; luego,
--     en el orden de la ruta, la zona que rinda casi como la mejor de ese continente; luego, cazar ahí (1.7.5: hasta
--     dos niveles si ahí queda una misión que solo espera tu nivel); y al final, cruzar el mar (1.7.6: antes, lo que
--     quedó de tu nivel en las partes de atrás de este lado). El compromiso se guarda (g.va): después de un /reload
--     sigue el mismo paso.
--   * 1.7.6: «lo de la misma zona» te lleva a veces a una estancia de otra parte de la ruta (atrás o adelante); la ruta
--     sigue desde la estancia donde entraste por ella (g.desde), no desde esa: así no regresa a lo que quedó del otro
--     lado del mar ni se salta lo que toca allá. Y lo que queda al final, primero de este lado: se cruza una vez.
--   * Dentro de la estancia manda el orden de la guía, entre lo que ya se puede hacer. Lo que te queda a un brinco
--     (entregar, aceptar o un maestro de vuelo que no conoces, a menos de 60 yd) va primero.
--   * 1.7.2: cada dos niveles, los pasos de entrenar de la guía (opcionales: antes nunca salían) te tocan cuando el
--     instructor de TU clase te queda de paso: cerca y sin desviarte de lo que sigue. Una vez por cada dos niveles: si
--     lo omites o sigues de largo, ya no insiste.
--   * Lo gris y lo que ya no se puede tomar queda atrás solo (MotorPasos.lua, `alcanzable`).
--   * Lo que el jugador pide manda (g.pide: «Empezar desde este paso»).
-- «Seguirla en su orden» (menú de la guía) la deja en el orden de la lista (g.alDiaNo); «Ponerte al día» vuelve a
-- escoger desde donde estás.
--
-- 1.9.9 (8): el peligro que elegiste (Pt.Modo) también escoge aquí. Tranquilo: lo de élite o de grupo, lo de más de un nivel arriba
-- del tuyo y lo que se hace en tierra del otro bando queda para el final; si ya solo queda eso, lo menos difícil, y se dice
-- (la línea «calma» del recuadro y la nota de «Para ti»). Arriesgado: lo de nivel alto ya no espera y vale más. Equilibrado: como siempre.
--
--   AlDia.Arriesga(paso, mision, su nivel, tu nivel) -> cuánto | nil     (nil: es tranquilo)
--   AlDia.Calma() -> { deja = misiones para el final, peor = bool (solo queda eso) } | nil       AlDia.NotaPeligro() -> texto | nil
--   AlDia.DeNivel(id) -> bool        AlDia.Sigue(g) -> bool
--   AlDia.ElegirPaso(a, antes) -> i | nil       (MotorPasos.lua, en cada evaluación)
--   AlDia.AlMoverte(a) -> bool       ¿el paso de ahora ya es otro por dónde estás? (MotorFlecha.lua, cada 2 s)
--   AlDia.Estancias(a) -> { lista = { { ini, fin, seccion, nivel } }, de = { [i] = k }, paso = { [clave] = i } }
--   AlDia.MismaEstancia(i, k) -> bool
--   AlDia.Pedir(i)                   el jugador pide seguir desde el paso i
--   AlDia.Calcular() -> { { i, j, q, motivo } }, pasos     lo que quedó atrás solo
--   AlDia.Aplicar() -> n | false     AlDia.Deshacer() -> bool     AlDia.PuedeDeshacer() -> bool

local ADDON, M = ...
local L, N = M.L, M.N
local Ad = {}
M.AlDia = Ad

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local min, max = math.min, math.max

local function G() return M.Guia end
local function P() return M.GuiaP end

function Ad.DeNivel(id)
	local f = G().Ficha(id)
	if not f or (f.categoria or "nivel") ~= "nivel" then return false end
	if P().OficioDe(id) then return false end
	return not (M.Guias and M.Guias.EsNuestra and M.Guias.EsNuestra(id))
end
function Ad.Sigue(g) return not (g and g.alDiaNo) end

---------------------------------------------------------------------------
-- Las estancias de una guía
---------------------------------------------------------------------------
local estancias = {}
function Ad.Estancias(a)
	if estancias.pasos == a.pasos then return estancias end
	local E = { pasos = a.pasos, lista = {}, de = {}, paso = {} }
	local e
	for i, paso in ipairs(a.pasos) do
		if not e or paso.seccion ~= e.seccion then
			e = { ini = i, fin = i, seccion = paso.seccion, nivel = paso.nivelPlan }
			E.lista[#E.lista + 1] = e
		end
		e.fin = i
		E.de[i] = #E.lista
		if paso.clave then E.paso[paso.clave] = i end
	end
	estancias = E
	return E
end

-- ¿Un paso que falta quedó atrás? (la ruta lo pensó para un nivel que ya pasaste)
local BAJO, ALTO = 2, 1    -- niveles: una estancia es de tu nivel si la ruta la pensó para uno de estos
function Ad.Atras(paso) return (paso.nivelPlan or 99) < P().juego.nivel - BAJO end

function Ad.MismaEstancia(i, k)
	local a = G().Actual()
	if not (a and i and k) then return false end
	local de = Ad.Estancias(a).de
	return de[i] ~= nil and de[i] == de[k]
end

---------------------------------------------------------------------------
-- 1.9.9 (8): el peligro que elegiste
---------------------------------------------------------------------------
Ad.CALMA = 2.5 -- qué tan a la mano queda lo que se deja para el final (MotorPasos.lua, aLaMano)
function Ad.Arriesga(paso, q, nv, nivel)
	local Pt = M.ParaTi
	local s = 0
	if P().Grupo(q) then s = 10 end
	if nv and nv > nivel + Pt.TECHO.tranquilo then s = s + nv - nivel end
	if paso.deQuien == nil then paso.deQuien = Pt.Bando(paso.seccion) or false end
	if paso.deQuien and Pt.Ajena(paso.deQuien, UnitFactionGroup and N.Leer((UnitFactionGroup("player")))) then s = s + 5 end
	return s > 0 and s or nil
end

-- Lo menos difícil de lo que quedó para el final (lo que ya tomaste, primero: no se deja a medias) -> i | nil
-- sinGrupo: solo lo que se puede a solas
local function menosMalo(a, sinGrupo)
	local Pm = P()
	local cual, menos
	for i, paso in ipairs(a.pasos) do
		if Pm.ev.mano[i] == Ad.CALMA then
			local s
			for _, o in ipairs(paso.objetivos) do
				local m = o.mision and o.tipo ~= "entregar" and not Pm.Hecha(o.mision) and Pm.Mision(o.mision)
				local x = m and (Ad.Arriesga(paso, o.mision, tonumber(m.nivel), Pm.juego.nivel) or 0) - (Pm.EnMision(o.mision) and 20 or 0)
				if x and (not s or x > s) then s = x end
			end
			if s and not (sinGrupo and s >= 10) and (not menos or s < menos) then cual, menos = i, s end
		end
	end
	return cual
end

---------------------------------------------------------------------------
-- Escoger estancia
---------------------------------------------------------------------------
-- Lo que vale una misión por tu nivel menos el suyo (1 = de tu nivel; más abajo o más arriba, menos).
local AJUSTE = { [-4] = 0.4, [-3] = 0.7, [4] = 0.9, [5] = 0.8, [6] = 0.7, [7] = 0.5 }
local function ajuste(dif)
	if dif < -P().DIF_TOPE or dif > P().DIF_BAJA then return 0 end
	return AJUSTE[dif] or 1
end
-- Qué parte de su experiencia cuenta cada cosa, y lo que se tarda (segundos).
local PARTE = { aceptar = 0.1, hacer = 0.6, entregar = 0.3 }
local TARDA = { aceptar = 15, hacer = 180, entregar = 15 }
local EXTRA = 60           -- s de más en cada cambio de lugar
local A_PIE, LEJOS = 7, 1200 -- yd/s en recta; s a otro continente o sin saber dónde
local MAR = 3              -- cuántas veces más debe rendir algo del otro lado del mar
local GANA = 1.5           -- cuántas veces más debe rendir otra para no entrar por la primera
local CASI, VIAJE = 0.8, 2 -- qué tan buena debe ser una zona para respetar el orden; cuánto pesa llegar a ella
Ad.CAZA_AQUI = 2           -- 1.7.5: niveles que se cazan en la parte donde estás antes de cruzar el mar a la que sigue,
                           -- si aquí queda una misión que solo espera tu nivel (si no, volverías por ella)

local function puedeTomar(m, ent)
	local Pm = P()
	local function ya(q) return ent[q] or Pm.Hecha(q) end
	for _, q in ipairs(m and m.antes or {}) do
		if q > 0 and not ya(q) then return false end
		if q < 0 and not (Pm.EnMision(-q) or ya(-q)) then return false end
	end
	for _, l in ipairs(m and m.antesUna or {}) do
		local una = false
		for _, q in ipairs(l) do if ya(q) then una = true break end end
		if not una then return false end
	end
	return not (m and m.min and Pm.juego.nivel < m.min)
end

-- La experiencia que da una estancia, jugada en su orden desde hoy, y lo que se tarda en hacerla.
local function rinde(a, e, idx)
	local Pm = P()
	local nivel, omitidas = Pm.juego.nivel, Pm.estado.omitidas
	local peligro = Pm.juego.peligro
	local estados = Pm.ev.estados
	local tom, hecho, ent = {}, {}, {}
	local xp, seg = 0, 0
	for i = e.ini, e.fin do
		local est = estados[i]
		for _, o in ipairs((est == "pendiente" or est == "vivo") and a.pasos[i].objetivos or {}) do
			local q, t = o.mision, o.tipo
			if q and PARTE[t] and not omitidas[q] and not Pm.Hecha(q) and Pm.Alcanzable(q) then
				local m = Pm.Mision(q)
				local nv = m and tonumber(m.nivel)
				if not (nv and nv > 0) then nv = nivel end
				local si
				local deja = t ~= "entregar" and peligro == "tranquilo" and Ad.Arriesga(a.pasos[i], q, nv, nivel)
				if t == "aceptar" then
					si = not Pm.EnMision(q) and puedeTomar(m, ent)
					if si then tom[q] = true end
				elseif t == "hacer" then
					si = not Pm.Lista(q) and (tom[q] or Pm.EnMision(q))
					if si then hecho[q] = true end
				else
					local sinHacer = true
					for _, r in ipairs(idx[q] or {}) do if r[2] == "hacer" then sinHacer = false break end end
					si = Pm.Lista(q) or hecho[q] or (sinHacer and (tom[q] or Pm.EnMision(q)))
					if si then ent[q] = true end
				end
				if si then
					local da = (m and tonumber(m.xp)) or nv * 60
					local dif = nivel - nv
					local parte = (M.XP and M.XP.Parte and M.XP.Parte(nivel, nv)) or 1
					if deja then parte = 0 elseif peligro == "arriesgado" and nv > nivel + 1 then parte = parte * M.ParaTi.RETO end
					xp, seg = xp + da * PARTE[t] * ajuste(dif) * parte, seg + TARDA[t]
				end
			end
		end
	end
	return xp, seg
end

-- El lugar de lo primero que se puede hacer en un paso.
local function lugarDe(a, i, c, x, y)
	local Pm = P()
	local paso = a.pasos[i]
	local g = Pm.DeGuia(a.id)
	for j, o in ipairs(paso.objetivos) do
		if not Pm.DeViaje(o, true) and Pm.EstadoObjetivo(o, g, paso, j) == "abierta" then
			local p = Pm.Lugar(o, c, x, y)
			if p and p.c then return p end
		end
	end
	return nil
end

-- El primer paso entre ini y fin que ya se puede hacer: primero los de tu nivel, luego los que te quedan altos.
local function primero(ini, fin, menor)
	local mano = P().ev.mano
	for i = ini, fin do if mano[i] == 5 then return i end end
	for i = ini, fin do if (mano[i] or 0) >= menor then return i end end
	return nil
end

-- Lo primero que puedes hacer en una estancia.
local function algo(e) return primero(e.ini, e.fin, 4) end

-- Por dónde entrar. -> estancia | nil
-- (aca: 1.7.6, desde «la que sigue»: lo que quedó de este lado del mar antes que lo del otro, aunque rinda menos;
-- al final de la ruta el celeste de la Alianza cruzaba tres veces en el 60 por lo que quedaba de cada lado)
local function entrada(a, E, aca)
	local Pm = P()
	local nivel = Pm.juego.nivel
	local c, x, y = Pm.Aqui()
	local idx = Pm.IndiceMisiones(a)
	local otro, otroR
	for vuelta = 1, 2 do
		local cual, mejor, primera
		for k, e in ipairs(E.lista) do
			local n = e.nivel or nivel
			local i = (vuelta == 2 or (n >= nivel - BAJO and n <= nivel + ALTO)) and algo(e)
			if i then
				local xp, seg = rinde(a, e, idx)
				local p = xp > 0 and lugarDe(a, i, c, x, y)
				local d = p and c and Pm.Dist(c, x, y, p)
				local r = xp / (seg + EXTRA + (d and d / A_PIE or LEJOS)) / (d and 1 or MAR)
				if aca and not d then
					if r > 0 and (not otro or r > otroR) then otro, otroR = k, r end
				else
					if r > 0 and (not cual or (r > mejor and r > primera * GANA)) then cual, mejor = k, r end
					primera = primera or (r > 0 and r) or nil
				end
			end
		end
		if cual then return cual end
		if otro and vuelta == 2 then return otro end
	end
	return nil
end

local function sube(paso)
	for _, o in ipairs(paso.objetivos) do if o.tipo == "subir" then return tonumber(o.nivel) end end
	return nil
end

-- La guía que sigue ya te toca: lo suelto que quede en esta no te detiene.
local function yaSigue(a, nivel)
	local f = G().Ficha(a.id)
	return f ~= nil and f.siguiente ~= nil and f.siguiente[1] ~= nil and (tonumber(f.hasta) or 99) <= nivel
end

-- La ruta va por PARTES: las estancias seguidas de un mismo continente. Cruzar el mar es pasar a otra parte, y no se
-- cruza mientras en esta quede algo de tu nivel. (E.lado[p] = el continente de la parte p)
-- (1.7.6: se probó juntar las visitas cortas al otro lado del mar con la parte de después: en el elfo y el celeste
-- lo de la visita, hecho al final, ya no daba experiencia y se cazaba más; en el enano lo de después dependía de la
-- visita y cruzaba lo mismo. Las visitas cortas de la ruta se quedan: docs/notas-1.7.6/ir-y-venir.md)
local function partes(E)
	if E.partes then return end
	local C = N.Cliente
	local p, antes = 1, nil
	local lado = {}
	for _, e in ipairs(E.lista) do
		local c = e.seccion and C and C.Continente and C.Continente(e.seccion)
		if c and antes and c ~= antes then p = p + 1 end
		antes = c or antes
		e.parte = p
		lado[p] = lado[p] or c
	end
	E.partes, E.lado = p, lado
end

-- 1.7.5: ¿el paso tiene una misión que solo espera a que subas, y que tendrás al llegar a `hasta`? (tomarla o hacerla:
-- te pide más nivel, o es de más de P.DIF_TOPE niveles arriba)
local function esperaNivel(paso, nivel, hasta)
	local Pm = P()
	for _, o in ipairs(paso.objetivos) do
		local q, t = o.mision, o.tipo
		if q and not o.opcional and ((t == "aceptar" and not Pm.EnMision(q)) or (t == "hacer" and Pm.EnMision(q))) and not Pm.Hecha(q) then
			local m = Pm.Mision(q)
			local nv, mn = m and tonumber(m.nivel), m and tonumber(m.min)
			local alta = (mn and mn > nivel) or (nv and nv - nivel > Pm.DIF_TOPE)
			if alta and not (mn and mn > hasta) and not (nv and nv - hasta > Pm.DIF_TOPE) then return true end
		end
	end
	return false
end

-- La que sigue después de k (sin: una que no, para mirar adelante). -> estancia, paso, porRuta | nil
-- (porRuta: la escogió la ruta, no «lo de la misma zona»: desde ella sigue la próxima vez, g.desde)
local function siguiente(a, E, k, sin)
	local Pm = P()
	partes(E)
	local nivel, mano = Pm.juego.nivel, Pm.ev.mano
	local aqui = E.lista[k]
	-- 1.7.6: la parte por donde vas en la ruta (g.desde), aunque «lo de la misma zona» te haya llevado a otra
	local g = Pm.DeGuia(a.id, true)
	local kd = g.desde and E.de[E.paso[g.desde] or 0]
	local va = kd and E.lista[kd].parte or aqui.parte
	local c, x, y = Pm.Aqui()
	local idx = Pm.IndiceMisiones(a)
	local function vale(q, e, p) return e.parte == p and q ~= sin and (e.nivel or 0) <= nivel + ALTO end
	-- lo que queda en la misma zona (aunque la ruta volviera después: ya estás aquí)
	for q, e in ipairs(E.lista) do
		local i = e.seccion == aqui.seccion and vale(q, e, e.parte) and algo(e)
		if i then return q, i end
	end
	-- Lo de una parte -> estancia y paso de la zona que toca (la primera de la ruta que rinda casi como la mejor, contando
	-- llegar), o nil y la caza que toca ahí
	local function mirar(p)
		local zonas, caza, cazaAqui, espera = {}, nil, nil, false
		for q, e in ipairs(E.lista) do
			if vale(q, e, p) and (p == va or (e.nivel or 0) >= nivel - BAJO) then
				local i = algo(e)
				if i then
					local xp, seg = rinde(a, e, idx)
					local pt = xp > 0 and lugarDe(a, i, c, x, y)
					local d = pt and c and Pm.Dist(c, x, y, pt) or A_PIE * LEJOS
					local z = zonas[e.seccion or 0]
					if not z then
						z = { q = q, i = i, xp = 0, seg = EXTRA, d = d }
						zonas[e.seccion or 0], zonas[#zonas + 1] = z, z
					end
					z.xp, z.seg, z.d = z.xp + xp, z.seg + seg, min(z.d, d)
				elseif not caza then
					for s = e.ini, e.fin do
						local n = mano[s] == 2 and sube(a.pasos[s])
						if n and n <= nivel + 1 then caza = { q, s } break end
						-- 1.7.5: en la parte donde estás, también la que pide más de un nivel (Ad.CAZA_AQUI), si aquí queda una
						-- misión que solo espera tu nivel: sin ella el tauren iba a Kalimdor en el 39, volvía en el 40 por la
						-- 621 y cruzaba otra vez. Si aquí ya no queda nada, cruzar primero y hacer misiones rinde más que cazar.
						if p == va then
							if n and not cazaAqui and n <= nivel + Ad.CAZA_AQUI then cazaAqui = { q, s } end
							if mano[s] == 1 and not espera then espera = esperaNivel(a.pasos[s], nivel, nivel + Ad.CAZA_AQUI) end
						end
					end
				end
			end
		end
		local mejor = 0
		for _, z in ipairs(zonas) do
			z.r = z.xp / (z.seg + VIAJE * z.d / A_PIE)
			mejor = max(mejor, z.r)
		end
		for _, z in ipairs(zonas) do if z.r >= mejor * CASI then return z.q, z.i end end
		return nil, nil, caza or (espera and cazaAqui) or nil
	end
	local vistas = {}
	local function parte(p)
		local v = vistas[p]
		if not v then v = { mirar(p) } vistas[p] = v end
		return v[1], v[2], v[3]
	end
	-- La parte por donde vas y las que siguen; antes de la primera del otro lado del mar, lo que quedó de tu nivel en las
	-- partes de atrás de este lado (si no, volverías por ello).
	local lado = E.lado
	local orden = {}
	for p = va, E.partes do orden[#orden + 1] = p end
	local aca = lado[va]
	for n, p in ipairs(orden) do
		if aca and lado[p] ~= aca then
			for x = va - 1, 1, -1 do
				if lado[x] == aca then table.insert(orden, n, x) end
			end
			break
		end
	end
	for _, p in ipairs(orden) do
		local q, i, caza = parte(p)
		if q then return q, i, true end
		if caza then return caza[1], caza[2], true end
	end
	-- lo que se quedó atrás, o lo de más adelante que ya se puede
	if sin or yaSigue(a, nivel) then return nil end
	local q = entrada(a, E, true)
	return q, q and algo(E.lista[q]), true
end

local function elegido(a)
	local Pm = P()
	local mano = Pm.ev.mano
	local g = Pm.DeGuia(a.id, true)
	local E = Ad.Estancias(a)
	if g.pide then
		local i = E.paso[g.pide]
		if i and (mano[i] or 0) >= 1 then return i end
		g.pide = nil
	end
	local k = g.va and E.de[E.paso[g.va] or 0]
	local i = k and algo(E.lista[k])
	if i then return i end
	if not Pm.AD() then return primero(1, #a.pasos, 4) end -- (aún sin los datos: en orden y sin comprometerse)
	local porRuta = true
	if k then
		k, i, porRuta = siguiente(a, E, k)
		-- 1.9.9 (8): antes que solo cazar, lo peligroso que se puede a solas (lo de élite, después)
		if i and mano[i] == 2 and Pm.juego.peligro == "tranquilo" then
			local peor = menosMalo(a, true)
			if peor then return peor end
		end
	else
		k = entrada(a, E)
		i = k and algo(E.lista[k])
	end
	if i then
		g.va = a.pasos[E.lista[k].ini].clave
		if porRuta then g.desde = g.va end
		return i
	end
	-- nada de tu nivel: si ya te toca la guía que sigue, aquí termina; si no, lo que casi no da, cazar y esperar
	if yaSigue(a, Pm.juego.nivel + 1) then return nil end
	for n = 5, 1, -1 do
		local peor = n == 2 and menosMalo(a, true)
		if peor then return peor end
		for s = 1, #a.pasos do if mano[s] == n then return s end end
	end
	return menosMalo(a)
end

---------------------------------------------------------------------------
-- A un brinco
---------------------------------------------------------------------------
Ad.CERCA, Ad.SUELTA = 60, 120          -- yd: entregar, aceptar o un maestro de vuelo que no conoces
Ad.ENTRENA, Ad.RODEO, Ad.LARGO = 300, 300, 75 -- tu instructor: a cuántas yd, cuánto te desvía (yd) y por el camino (s)
local base                             -- el paso escogido, sin contar el brinco
local salto                            -- { id, i }
local soltados = {}                    -- [clave] = true: un maestro de vuelo del que te fuiste sin hablarle (esta sesión);
                                       -- [nivel par] = true: entrenar, lo omitiste o seguiste de largo
local lugares = setmetatable({}, { __mode = "k" })
local cerca                            -- los que se pueden hacer (se rehace en cada evaluación)

-- Dónde está quien la da o la recibe (no cambia: se guarda).
local function puntos(o)
	local l = lugares[o]
	if l then return l end
	local Pm = P()
	local d = Pm.AD()
	if not d then return {} end
	l = {}
	local m = Pm.Mision(o.mision)
	local refs = (o.pnj and { o.pnj }) or (o.objetoMundo and { -o.objetoMundo })
		or (m and (o.tipo == "aceptar" and m.inicio or o.tipo == "entregar" and m.fin)) or {}
	local f = UnitFactionGroup and UnitFactionGroup("player")
	local lado = (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
	for _, r in ipairs(refs) do
		local i = r > 0 and d.Info and d.Info(r)
		if not (i and i.lado and lado and i.lado ~= lado) then
			for _, p in ipairs(d.Mundo(r) or {}) do l[#l + 1] = p end
		end
	end
	lugares[o] = l
	return l
end

-- 1.7.2 (17): los puntos de los instructores de tu clase. La lista se lee la primera vez, en pedacitos y fuera de combate.
local function misInstructores(a)
	local Pm = P()
	local d = Pm.AD()
	if not (d and d.Instructores) then return nil end
	if d.InstructoresListos and not d.InstructoresListos() then
		local T = M.Tareas
		if T and not T.Corriendo("guia:instructores") and not Pm.EnCombate() then
			T.Lanzar("guia:instructores", function(ceder) d.PrepararInstructores(ceder) return true end, function(ok)
				cerca = nil
				if ok and G().Actual() and Ad.AlMoverte(G().Actual()) then Pm.Pedir(true) end
			end)
		end
		return nil
	end
	return Pm.PuntosEntrenador(d)
end

-- El paso de entrenar que toca: el que ya te tocó o el más cercano al de ahora. -> i | nil
local function pasoEntrenar(a)
	local Pm = P()
	local estados, g = Pm.ev.estados, Pm.DeGuia(a.id)
	local cual
	for i, paso in ipairs(a.pasos) do
		if estados[i] == "opcional" or estados[i] == "vivo" then
			for j, o in ipairs(paso.objetivos) do
				if o.tipo == "entrenar" and not o.oficio and Pm.EstadoObjetivo(o, g, paso, j) == "abierta" then
					if salto and salto.i == i then return i end
					if not cual or math.abs(i - (base or 1)) < math.abs(cual - (base or 1)) then cual = i end
				end
			end
		end
	end
	return cual
end

local function candidatos(a)
	if cerca then return cerca end
	local Pm = P()
	local mano, estados = Pm.ev.mano, Pm.ev.estados
	local g = Pm.DeGuia(a.id)
	local lleno = Pm.BitacoraJusta()
	cerca = {}
	for i, paso in ipairs(a.pasos) do
		local n = mano[i] or 0
		if n >= 3 then
			for j, o in ipairs(paso.objetivos) do
				local t = o.tipo
				local si = t == "entregar"
				if t == "aceptar" and n == 5 and not lleno then
					local m = Pm.Mision(o.mision)
					si = not (m and (m.limite or 0) > 0) and not Pm.Grupo(o.mision)
				end
				if si and Pm.EstadoObjetivo(o, g, paso, j) == "abierta" then
					cerca[#cerca + 1] = { i = i, puntos = puntos(o) }
				end
			end
		elseif estados[i] == "opcional" or estados[i] == "vivo" then
			for j, o in ipairs(paso.objetivos) do
				if o.tipo == "ir" and o.pnj and o.lugar and not soltados[paso.clave] and Pm.EstadoObjetivo(o, g, paso, j) == "abierta" then
					cerca[#cerca + 1] = { i = i, puntos = { o.lugar }, vuelo = paso.clave }
				end
			end
		end
	end
	local par = G().TocaEntrenar()
	local i = par and not soltados[par] and pasoEntrenar(a)
	local l = i and misInstructores(a)
	if l and #l > 0 then cerca[#cerca + 1] = { i = i, puntos = l, entrena = par } end
	return cerca
end

local function aCuanto(l, c, x, y)
	local dm
	for _, p in ipairs(l) do
		local d = P().Dist(c, x, y, p)
		if d and (not dm or d < dm) then dm = d end
	end
	return dm
end

-- 1.7.2 (17): ¿tu instructor te queda de paso? Sin desviarte más de RODEO yd de lo que sigue (p) y a menos de LARGO s por el
-- camino (los de Entrañas quedan abajo, los de una ciudad detrás de su muralla). El camino se pide una vez por lugar.
local largo = {}
local function dePaso(l, c, x, y, p)
	local Pm = P()
	local q, dq
	for _, r in ipairs(l) do
		local d = Pm.Dist(c, x, y, r)
		if d and (not dq or d < dq) then q, dq = r, d end
	end
	if not q then return false end
	local directo = p and Pm.Dist(c, x, y, p)
	local resto = directo and Pm.Dist(q.c, q.wx, q.wy, p)
	if resto and dq + resto - directo > Ad.RODEO then return false end
	local celda = format("%d:%d:%d", c, x / Pm.CELDA_LUGAR, y / Pm.CELDA_LUGAR)
	if largo.celda ~= celda or largo.q ~= q then
		local V = N.Viaje
		local ok, s = false, nil
		if V and V.Estimar then ok, s = N.Intentar("guia.instructor", V.Estimar, nil, q) end
		largo = { celda = celda, q = q, s = ok and type(s) == "number" and s or 0 }
	end
	return largo.s <= Ad.LARGO
end

-- -> el paso a un brinco | nil
local function brinco(a)
	local Pm = P()
	if salto and salto.id ~= a.id then salto = nil end
	if salto and salto.entrena and Pm.ev.estados[salto.i] == "omitido" then soltados[salto.entrena], cerca = true, nil end
	local C, V = N.Cliente, N.Viaje
	if Pm.EnCombate() or (C and C.EnVuelo and C.EnVuelo()) then
		local e = salto and Pm.ev.estados[salto.i]
		if e ~= "pendiente" and e ~= "vivo" and e ~= "opcional" then salto = nil end
		return salto and salto.i
	end
	-- vas a otro lado por tu cuenta: la guía no te distrae
	local t = V and V.DestinoActual and V.DestinoActual()
	local c, x, y = Pm.Aqui()
	-- (1.7.2: con un destino tuyo no empieza otro brinco; el de entrenar se queda mientras estés cerca: si cambiara de paso,
	-- tu destino se soltaría al llegar, como cuando la guía avanza)
	local tuyo = t ~= nil and not G().EsMiDestino(t)
	if not c or (tuyo and not (salto and salto.entrena)) then salto = nil return nil end
	local cual, dm, entrena
	for _, q in ipairs(candidatos(a)) do
		local d = aCuanto(q.puntos, c, x, y)
		if salto and salto.i == q.i then
			if d and d <= (q.entrena and Ad.ENTRENA * 1.5 or Ad.SUELTA) then return q.i end
			if not tuyo and (q.vuelo or q.entrena) then soltados[q.vuelo or q.entrena], cerca = true, nil end
		elseif not tuyo and d and d <= (q.entrena and Ad.ENTRENA or Ad.CERCA) and q.i ~= base and (not dm or d < dm) then
			cual, dm, entrena = q.i, d, q.entrena
		end
	end
	salto = nil
	if not cual then return nil end
	-- (lo de ahora también está aquí: primero eso)
	local p = base and lugarDe(a, base, c, x, y)
	local d = p and Pm.Dist(c, x, y, p)
	if d and d <= max(Ad.CERCA, dm) then return nil end
	if entrena and not dePaso(misInstructores(a), c, x, y, p) then return nil end
	salto = { id = a.id, i = cual, entrena = entrena }
	-- (una sola voz: si la guía te lleva, Lya, Hoy y Talentos ya no te lo recuerdan en este nivel)
	if entrena and N.Anotar then N.Anotar("entrenador:" .. tostring(N.LeerNumero(UnitLevel("player"), entrena))) end
	return cual
end

---------------------------------------------------------------------------
-- El paso de ahora
---------------------------------------------------------------------------
function Ad.ElegirPaso(a)
	cerca = nil
	base = elegido(a)
	return brinco(a) or base
end

-- Lo que viene después del paso de ahora, para el rastreador: lo que falta de la estancia, en su orden, y luego lo
-- primero de la que sigue. -> { i, ... } (hasta n)
local proximos = {}
function Ad.Proximos(n)
	local Pm = P()
	local a = G().Actual()
	local vivo = a and Pm.Vivo()
	if not vivo then return {} end
	if proximos.gen == Pm.ev.gen and proximos.vivo == vivo and proximos.n >= n then return proximos.l end
	local E, mano, estados = Ad.Estancias(a), Pm.ev.mano, Pm.ev.estados
	local out, toma = {}, {}
	-- (1.7.2: mientras vas a entrenar, lo que sigue es lo que dejaste)
	local va = vivo
	if salto and salto.entrena and salto.i == vivo and base and base ~= vivo then va, out[1] = base, base end
	local g, k = Pm.DeGuia(a.id), E.de[va]
	local e = E.lista[k]
	local function mirar(i)
		if #out >= n or i == vivo or estados[i] ~= "pendiente" then return end
		local si = (mano[i] or 0) >= 4
		-- (lo de una misión que tomas antes, aquí mismo)
		if not si then
			for _, o in ipairs(a.pasos[i].objetivos) do
				if (o.tipo == "hacer" or o.tipo == "entregar") and o.mision and (toma[o.mision] or Pm.EnMision(o.mision)) then si = true end
			end
		end
		if si then out[#out + 1] = i end
	end
	for i = e.ini, e.fin do
		if i == vivo or (estados[i] == "pendiente" and (mano[i] or 0) >= 4) then
			for j, o in ipairs(a.pasos[i].objetivos) do
				if o.tipo == "aceptar" and o.mision and Pm.EstadoObjetivo(o, g, a.pasos[i], j) == "abierta" then toma[o.mision] = true end
			end
		end
	end
	for i = va + 1, e.fin do mirar(i) end
	for i = e.ini, va - 1 do if (mano[i] or 0) >= 4 then mirar(i) end end
	if #out < n then
		local q = siguiente(a, E, k, k)
		for i = q and E.lista[q].ini or 1, q and E.lista[q].fin or 0 do if (mano[i] or 0) >= 4 then mirar(i) end end
	end
	proximos = { gen = Pm.ev.gen, vivo = vivo, n = n, l = out }
	return out
end

-- Lo mismo, para quien pinta fuera de Rutas (el mapa): nil si la guía va en el orden de su lista.
M.Guia.Proximos = function(n)
	local a = G().Actual()
	if not (a and Ad.DeNivel(a.id) and Ad.Sigue(P().DeGuia(a.id))) then return nil end
	return Ad.Proximos(n)
end

function Ad.AlMoverte(a)
	local Pm = P()
	if Pm.ev.id ~= a.id or not Ad.DeNivel(a.id) or not Ad.Sigue(Pm.DeGuia(a.id)) then return false end
	return (brinco(a) or base) ~= Pm.ev.vivo
end

-- El jugador pide seguir desde un paso: ahí sigue la guía, y en esa zona.
function Ad.Pedir(i)
	local a = G().Actual()
	local paso = a and a.pasos[tonumber(i) or 0]
	if not (paso and Ad.DeNivel(a.id)) then return false end
	local g = P().DeGuia(a.id, true)
	g.pide, g.va, g.desde, salto = paso.clave, paso.clave, paso.clave, nil
	P().Pedir(true)
	return true
end

---------------------------------------------------------------------------
-- 1.9.9 (8): decir lo que tu guía deja para el final, o que ya solo queda eso
---------------------------------------------------------------------------
local calma = {}
function Ad.Calma()
	local Pm, a = P(), G().Actual()
	if not (a and Ad.DeNivel(a.id) and Ad.Sigue(Pm.DeGuia(a.id)) and M.ParaTi.Modo() == "tranquilo") then return nil end
	local vivo = Pm.Vivo()
	if calma.gen == Pm.ev.gen and calma.pasos == a.pasos then return calma.r end
	local vistas, n = {}, 0
	for i, paso in ipairs(a.pasos) do
		for _, o in ipairs(Pm.ev.mano[i] == Ad.CALMA and paso.objetivos or {}) do
			local q = o.mision
			if q and not vistas[q] and not Pm.Hecha(q) then vistas[q], n = true, n + 1 end
		end
	end
	calma = { gen = Pm.ev.gen, pasos = a.pasos, r = { deja = n, peor = vivo ~= nil and Pm.ev.mano[vivo] == Ad.CALMA } }
	return calma.r
end

local function textoDeja(n) return M.Plural(n, L["Tu guía deja %d misión peligrosa para el final."], L["Tu guía deja %d misiones peligrosas para el final."]) end
local function textoPeor() return L["En tu guía ya no queda nada tranquilo de tu nivel: te doy lo menos difícil."] end
function Ad.NotaPeligro()
	local r = Ad.Calma()
	if r then return r.peor and textoPeor() or r.deja > 0 and textoDeja(r.deja) or nil end
	local a = G().Actual()
	if a and M.ParaTi.Modo() == "arriesgado" and Ad.DeNivel(a.id) and Ad.Sigue(P().DeGuia(a.id)) then return L["Tu guía ya no deja para después las de más nivel."] end
	return nil
end

-- Cambiaste el peligro (ParaTi.lua): la guía se mira otra vez, y lo que cambie se dice una vez.
local dicha = {} -- [guía] = hasta cuándo sigue la línea a la vista
function Ad.AlCambiarPeligro()
	dicha = {}
	local a = G().Actual()
	local g = a and P().DeGuia(a.id)
	if g then g.calma = nil end
	P().Pedir(true)
end

function Ad.LineaCalma()
	local r = Ad.Calma()
	if not r or not (r.peor or r.deja > 0) then return nil end
	local id = G().Actual().id
	local g, t = P().DeGuia(id, true), GetTime()
	if not r.peor and g.calma and t > (dicha[id] or 0) then return nil end
	return { tono = "neutro", icono = "ic-info", clave = r.peor and "calma:peor" or "calma:deja", titulo = r.peor and textoPeor() or textoDeja(r.deja),
		uno = { L["Cambiar el peligro"], M.ParaTi.AbrirNivel },
		alVerse = function() if not g.calma then g.calma, dicha[id] = true, t + 600 end end }
end

---------------------------------------------------------------------------
-- «Ponerte al día» y deshacerlo
---------------------------------------------------------------------------
function Ad.Calcular()
	local Pm = P()
	local a = G().Actual()
	if not a then return nil end
	Pm.Evaluar()
	local g = Pm.DeGuia(a.id)
	local out, pasos = {}, 0
	for i, paso in ipairs(a.pasos) do
		local n = #out
		for j, o in ipairs(paso.objetivos) do
			local e, _, _, motivo = Pm.EstadoObjetivo(o, g, paso, j)
			if e == "na" and (motivo == "gris" or motivo == "previas") then
				out[#out + 1] = { i = i, j = j, q = o.mision, motivo = motivo }
			end
		end
		if #out > n then pasos = pasos + 1 end
	end
	return out, pasos
end

local function rehacer(g, no)
	g.alDiaNo, g.va, g.desde, g.pide, salto = no, nil, nil, nil, nil
	P().Olvidar()
	P().Pedir(true)
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
end

function Ad.Aplicar()
	local a = G().Actual()
	if not a then
		M.Aviso(L["Ponerte al día"], L["No sigues ninguna guía ahora."], { icono = "ic-info" })
		return false
	end
	if P().EnCombate() then
		M.TrasPelea(L["Ponerte al día"], "alDia", function() Ad.Aplicar() end, "hago")
		return false
	end
	rehacer(P().DeGuia(a.id, true), nil)
	local _, n = Ad.Calcular()
	n = n or 0
	if n == 0 then
		M.Aviso(L["Ponerte al día"], L["Tu guía ya está al día: todo lo que sigue lo puedes hacer."], { icono = "ic-exito" })
	else
		M.Aviso(L["Te puse al día"], M.Plural(n, L["Salté %d paso que hiciste por otro camino o que ya no puedes hacer en esta guía."],
			L["Salté %d pasos que hiciste por otro camino o que ya no puedes hacer en esta guía."]),
			-- 1.7.8 (27): responde a tu clic («Ponerte al día»): pedido, no «siempre»
			{ icono = "ic-exito", duracion = 10, pedido = true,
				accion = { texto = L["Deshacer"], alClic = function() Ad.Deshacer() end } })
	end
	return n
end

function Ad.PuedeDeshacer()
	local a = G().Actual()
	return a ~= nil and Ad.DeNivel(a.id) and Ad.Sigue(P().DeGuia(a.id))
end

function Ad.Deshacer()
	if not Ad.PuedeDeshacer() then return false end
	local a = G().Actual()
	rehacer(P().DeGuia(a.id, true), true)
	local n = a.titulo or G().Titulo(a.id)
	M.Aviso(L["Volvió como estaba"], type(n) == "string" and n ~= "" and n or L["Tu guía"], { icono = "ic-exito" })
	return true
end

-- Lo que guardaba «Ponerte al día» hasta la 1.5.9: ya se calcula solo.
N.Escuchar("ALFA_GUIA", function(id)
	local g = type(id) == "string" and P().DeGuia(id)
	if g then g.fuera, g.alDia, g.alDiaPreguntado = nil, nil, nil end
end)
