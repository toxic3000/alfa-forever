-- Alfa - Builds: tu pieza más floja y de dónde sale la siguiente (1.7.2, punto 34). toxic3000 / La Jauría. GPL-3.0.
--
-- Un renglón de «Lo que sigue» en tu ficha (Alfa_Inicio/Ficha.lua): «Hombros: tu pieza más floja. La siguiente: X, de Y,
-- en Z». Nada se calcula otra vez por su lado: lo que llevas lo lee Inspeccion.lua (In.Leer), las piezas que tu clase usa
-- cerca de tu nivel y cuánto ganas las da el buscador de «Equipo» (E.Buscar, con los pesos de N.Equipo), y de dónde sale
-- cada una, AlfaDatos. Aquí solo se elige: la ranura más floja que sí tiene algo mejor a tu alcance y, de lo suyo, lo que
-- antes consigues para lo que ganas.
--
-- Solo lo que de verdad puedes conseguir:
--   * hasta 3 niveles arriba de ti, de tu raza, tu clase y tu tipo de armadura, y sin pedir reputación ni otro oficio;
--   * de una misión que ya puedes tomar (o que llevas); no de una que todavía pide otras antes;
--   * de un jefe de mazmorra de tu nivel, fuera de las ciudades del otro bando (bandas, solo al 60);
--   * de un comerciante de tu lado, si te alcanza. Solo lo verde: lo azul y morado que venden pide rango de honor;
--   * con tu oficio, si ya puedes; si otro lo hace y no se liga, al final;
--   * de un enemigo de tu nivel que lo suelte al menos 5 de cada 100 veces.
-- Sin nada así, no dice nada.
--
-- Se arma en pedazos, fuera de combate y solo con tu ficha abierta. Lo hallado se guarda con la firma de tu equipo (nivel,
-- rama y lo que llevas): la ficha lo tiene listo la próxima vez y solo se vuelve a buscar si algo de eso cambió, o al día.
-- 1.9.9: también si llegaron precios de la subasta o ya tienes bastante más oro libre (a lo más cada Fl.REPASO); mientras, sale lo de antes.
--
--   AlfaBuilds.PiezaFloja(alCambiar) -> { icono, texto, boton, alClic } | nil
--       nil: aún no se sabe (alCambiar() cuando cambie) o no hay nada mejor conocido
--   Fl.Actual() -> r | false | nil     lo hallado (false: no hay nada mejor; nil: falta buscar)
--       r = { id, grupo, ranura, vacia, floja, req, mejora, tipo = "bolsas" | "mision" | "jefe" | "vende" | "oficio" | "otro" |
--             "enemigo", seg, npc, mapa, qid, zona, map, x, y, precio, aveces,
--             oficio }
--   Fl.Buscar(alListo) ; Fl.Fuente(id) -> la más cercana | nil ; Fl.Olvidar()
--   1.9.9: además de la más floja, las tres y tu mejor arma, para el plan «Mejorar mi equipo» (Alfa_Rutas/MejorarEquipo.lua),
--   que las busca aunque no abras tu ficha:
--   AlfaBuilds.MejorarEquipo() -> { piezas = { r, … hasta Fl.CUANTAS, de la más floja a la menos }, arma = r | nil } |
--       false (nada mejor a tu alcance) | nil (se está buscando: ALFA_MEJORAS al acabar o al llegar un nombre)
--       r como el de arriba, más tipo = "subasta" (precio, fecha) y arma = true en la que es arma
--   AlfaBuilds.IrPieza(r) (te lleva: misión, comerciante, mazmorra, subasta o su guía) ; AlfaBuilds.OrigenPieza(r) -> «de la misión «X»»
--   Lo que cuesta oro (comerciante, subasta) solo si te alcanza sin tocar lo apartado (AlfaRuta.OroLibre: la montura, tu plan).
--   1.7.7 (33): Fl.Vale() -> fn(id) -> bool (el filtro de arriba) ; Fl.Precio(fuente, mejora) (cuánto tardas por lo que ganas)

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pairs, tonumber, tostring, pcall, rawget = type, ipairs, pairs, tonumber, tostring, pcall, rawget
local floor, max, min, format = math.floor, math.max, math.min, string.format

local Fl = {}
M.Floja = Fl

Fl.MINIMO = 10          -- % que gana al menos (menos no vale el viaje)
Fl.POR_GRUPO = 30       -- piezas que se miran por ranura
Fl.PCT = 5              -- % mínimo con que cae
Fl.VIGENTE = 86400      -- s que vale lo hallado con el mismo equipo
Fl.JEFES_ARRIBA = 4     -- niveles arriba de ti de un jefe al que ya vas con tu grupo
Fl.VUELTA = 2400        -- s de una vuelta de mazmorra
Fl.AGOTADO = 1800       -- s que se le suman a un comerciante que a veces no la tiene
Fl.CUANTAS = 3          -- 1.9.9: piezas flojas del plan «Mejorar mi equipo»
Fl.ARMA_TOPE = 9600     -- 1.9.9: s: un arma que pide más que esto (cuatro vueltas) no está «a tu alcance» si hay otra
Fl.SUBASTA = 900        -- 1.9.9: s de ir a la subasta y comprarla (estimado; no se dice)
Fl.SUBASTA_ORO = 7200   -- 1.9.9: s que pesa gastarse todo el oro libre en una pieza (la mitad, la mitad)
Fl.REPASO = 60          -- 1.9.9: s entre una búsqueda y la siguiente cuando solo cambiaron los precios o tu oro
Fl.ESPERA_NOMBRE = 8    -- s que se le da al juego para decir un nombre

local LADO = { Alliance = "A", Horde = "H" }
local RAZAS = { A = { 1, 4, 8, 64 }, H = { 2, 16, 32, 128 } } -- (máscaras de las 4 razas clásicas de cada bando)

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function Q() return N.Equipo end
local function datos()
	local AD = rawget(_G, "AlfaDatos")
	return type(AD) == "table" and type(AD.FuentesDe) == "function" and AD or nil
end
local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end

---------------------------------------------------------------------------
-- Tu personaje
---------------------------------------------------------------------------
-- Lo que llevas, por ranura, y su firma. -> { [ranura] = { link, nivel } }, firma | nil (el juego no lo deja leer)
local function leer()
	local In, E, Eq = M.Inspeccion, M.Equipo, Q()
	if not (In and E and Eq) then return nil end
	local puesto, medio = In.Leer("player")
	if not medio then return nil end
	local f = { tostring(E.MiNivel()), tostring(llamar(Eq.Rama)) }
	for _, r in ipairs(In.RANURAS) do
		local p = puesto[r[1]]
		if p and not p.nivel then return nil end -- (el juego aún no dice su nivel: no es una ranura vacía)
		f[#f + 1] = p and (p.link:match("item:(%d+)") or "?") or "0"
	end
	return puesto, table.concat(f, ",")
end

local function lado()
	local f = UnitFactionGroup and N.Leer(UnitFactionGroup("player"))
	return LADO[type(f) == "string" and f or ""]
end
-- 1.9.9: el oro que puedes gastar en esa pieza: sin lo apartado para la montura ni lo que junta tu plan (salvo que sea para ella).
local function dinero(id)
	local R = rawget(_G, "AlfaRuta")
	local v = type(R) == "table" and llamar(R.OroLibre, id) or nil
	return tonumber(v) or N.LeerNumero(GetMoney and GetMoney()) or 0
end
-- 1.9.9: a cuánto está en la subasta, si se vio hace poco y se puede comprar -> precio, fecha | nil
local function enSubasta(id, o)
	if not o or o.liga == 1 then return nil end
	local Co = rawget(_G, "AlfaComercio")
	return llamar(type(Co) == "table" and Co.PrecioReciente or nil, id)
end
local function cambios() -- (1.9.9: cuántos precios se han anotado)
	local Co = rawget(_G, "AlfaComercio")
	return tonumber(llamar(type(Co) == "table" and Co.CambiosDePrecio or nil)) or 0
end
local function tiene(mascara, b) return floor(mascara / b) % 2 == 1 end
local function miRaza()
	if not UnitRace then return nil end
	local _, _, n = UnitRace("player")
	return N.LeerNumero(n)
end
local function rango(linea) return N.Cliente.RangoOficio and N.LeerNumero((llamar(N.Cliente.RangoOficio, linea))) or nil end
local function cuantos(id) return N.LeerNumero((llamar(N.Cliente.CuantosObjetos, id, true))) or 0 end

---------------------------------------------------------------------------
-- De dónde sale: la fuente que antes te lo da
---------------------------------------------------------------------------
-- Segundos en línea recta hasta el más cercano de `refs`, nunca en tierra del otro bando. -> s, lugar | nil
local function llegar(AD, refs)
	if #refs == 0 then return nil end
	local m = llamar(AD.MasCercano, refs, { viaje = false, punto = function(p) return not AD.TierraAjena(p.zona) end })
	if type(m) ~= "table" or not m.ref then return nil end
	return tonumber(m.segundos) or AD.OTRO_CONTINENTE, m
end

-- ¿Entra a esa mazmorra? Por su nivel, y por una entrada que no esté en una ciudad o zona del otro bando.
local function entra(AD, md, nivel)
	for _, e in ipairs(md.entradas) do
		local zona = e.map or AD.ZonaQueContiene(e.c, e.wx, e.wy)
		if (e.nivel or 0) <= nivel and not (zona and AD.TierraAjena(zona)) then return true end
	end
	return false
end

-- Lo que los datos de una misión no dicen: estas piden reputación (contadas en VMaNGOS). Las demás que la piden son de
-- los campos de batalla, de una banda o dan algo épico, y esas solo cuentan si ya la llevas.
local PIDE_REPUTACION = { [6031] = true, [9221] = true, [9223] = true, [9226] = true, [9227] = true, [9248] = true }
local CAMPO_DE_BATALLA = { [2597] = true, [3277] = true, [3358] = true }

-- ¿La puedes tomar y hacer hoy? -> s de más (una vuelta de mazmorra) | nil
local function alcance(AD, m, calidad)
	if calidad >= 4 or PIDE_REPUTACION[m.id] or CAMPO_DE_BATALLA[m.area or 0] or m.repetible then return nil end
	if m.oficio[1] and (rango(m.oficio[1]) or -1) < (m.oficio[2] or 1) then return nil end
	if not AD.Elegible(m.id) then return nil end
	local md = AD.MazmorraDeArea(m.area)
	md = md and AD.Mazmorra(md)
	if not md then return 1200 end
	return md.tipo ~= "raid" and entra(AD, md, M.Equipo.MiNivel()) and Fl.VUELTA or nil
end

local function deMision(AD, f, nivel, o)
	local mejor
	local C = N.Cliente
	for _, l in ipairs({ f.mision or {}, f.elegir or {} }) do
		for _, qid in ipairs(l) do
			local m = AD.Mision(qid)
			if m and (m.nivel or 0) <= nivel + 3 and not AD.FiestaDeMision(qid) then
				local s, lugar
				if C.EnMision(qid) then
					s = 600
				else
					local mas = alcance(AD, m, o.calidad or 1)
					if mas then
						s, lugar = llegar(AD, m.inicio)
						s = s and s + mas
					end
				end
				if s and (not mejor or s < mejor.seg) then
					mejor = { tipo = "mision", qid = qid, seg = s, npc = lugar and lugar.ref or nil }
				end
			end
		end
	end
	return mejor
end

local function deComerciante(AD, id, o)
	-- (lo azul y lo morado que vende un comerciante pide rango de honor: 273 y 179 piezas en las bases, ninguna verde)
	if (o.calidad or 1) > 2 or (o.compra or 0) <= 0 or o.compra > dinero(id) then return nil end
	local refs = {}
	for _, npc in ipairs(AD.VendedoresDe(id) or {}) do
		if not AD.EsDeFiesta(npc) then refs[#refs + 1] = npc end
	end
	local s, m = llegar(AD, refs)
	if not s then return nil end
	-- (casi todo lo verde que venden es de existencia limitada: a veces ya no tiene)
	local aveces
	for _, v in ipairs(AD.Vende(m.ref) or {}) do if v.id == id and (v.maximo or 0) > 0 then aveces = true end end
	return { tipo = "vende", npc = m.ref, seg = s + (aveces and Fl.AGOTADO or 60), map = m.map, x = m.x, y = m.y, zona = m.zona,
		precio = o.compra, aveces = aveces }
end

local function deOficio(AD, f, o)
	local mejor
	for _, h in ipairs(f.fabrica or {}) do
		local rc = AD.Receta(h)
		if rc and rc.oficio then
			local r = rango(rc.oficio)
			-- (la sabes, o te la enseña un instructor con la habilidad que ya tienes; un plano que falta, no)
			local tu = r and not rc.pide and (llamar(N.Cliente.ConoceHechizo, h) or rc.alAprender or rc.instructor and r >= max(rc.aprende or 999, rc.rango or 0))
			local x
			if tu then x = { tipo = "oficio", oficio = rc.oficio, seg = 1200 }
			elseif o.liga ~= 1 and (o.calidad or 1) <= 3 then x = { tipo = "otro", oficio = rc.oficio, seg = 7200 } end
			if x and (not mejor or x.seg < mejor.seg) then mejor = x end
		end
	end
	return mejor
end

-- Los que lo sueltan: jefes de tus mazmorras y enemigos de afuera.
local function deBotin(AD, f, nivel)
	local mejor, afuera, espera = nil, {}, {}
	local mio = lado()
	for _, p in ipairs(f.pnj or {}) do
		local pct = tonumber(p.pct) or 0
		local i = pct >= Fl.PCT and AD.Info(p.id) or nil
		if i and not (i.lado and i.lado == mio) and not AD.EsDeFiesta(p.id) then
			local lg = AD.Mundo(p.id)
			local c = lg and lg[1] and lg[1].c
			local md = c and c ~= 0 and c ~= 1 and AD.Mazmorra(c) or nil
			if md then
				local banda = md.tipo == "raid"
				if (i.nivelMin or 0) <= nivel + Fl.JEFES_ARRIBA and (not banda or nivel >= 60) and entra(AD, md, nivel) then
					-- (llegar, más las vueltas que pide su %: una de cada tres veces son tres vueltas)
					local s = Fl.VUELTA * min(20, 100 / pct) * (banda and 4 or 1)
					if not mejor or s < mejor.seg then mejor = { tipo = "jefe", npc = p.id, mapa = c, seg = s, pct = pct } end
				end
			elseif (c == 0 or c == 1) and not f.mundo and not AD.Alto(p.id, nivel) then
				afuera[#afuera + 1] = p.id
				espera[p.id] = AD.POR_INTENTO + (100 / pct - 1) * max(AD.POR_INTENTO, ((i.reaparece or 0) > 0 and i.reaparece or 300) / #lg)
			end
		end
	end
	if #afuera > 0 then
		local s, m = llegar(AD, afuera)
		local total = s and s + espera[m.ref]
		if total and total < AD.PACIENCIA and (not mejor or total < mejor.seg) then
			mejor = { tipo = "enemigo", npc = m.ref, seg = total, zona = m.zona, map = m.map }
		end
	end
	return mejor
end

local function deSubasta(id, o)
	local p, fecha = enSubasta(id, o)
	local oro = dinero(id)
	if not p or p > oro then return nil end
	return { tipo = "subasta", seg = Fl.SUBASTA + Fl.SUBASTA_ORO * p / max(1, oro), precio = p, fecha = fecha }
end

function Fl.Fuente(id, nivel)
	local AD = datos()
	local o = AD and AD.Objeto(id)
	local f = o and AD.FuentesDe(id)
	if not f then return nil end
	nivel = nivel or M.Equipo.MiNivel()
	if cuantos(id) > 0 then return { tipo = "bolsas", seg = 0 } end
	local mejor
	local function ver(x) if x and (not mejor or x.seg < mejor.seg) then mejor = x end end
	ver(deMision(AD, f, nivel, o))
	ver(deComerciante(AD, id, o))
	ver(deBotin(AD, f, nivel))
	ver(deOficio(AD, f, o))
	ver(deSubasta(id, o))
	return mejor
end

-- ¿La puede llevar este personaje y sale de algún lado? (barato: se pregunta por cada pieza de tu nivel)
local function vale(AD, id, puestos, raza, clase, nivel)
	local o = AD.Objeto(id)
	if not o or puestos[id] or o.repFaccion or o.pide or o.oficio and o.oficio > 0 then return false end
	if o.razas and o.razas > 0 and raza then
		if raza <= 8 then
			if not tiene(o.razas, 2 ^ (raza - 1)) then return false end
		else -- (una raza de Forever: solo lo que es de todo su bando, como AD.Elegible)
			for _, b in ipairs(RAZAS[lado() or ""] or {}) do if not tiene(o.razas, b) then return false end end
		end
	end
	-- (de tu armadura o un escalón menos: nada de tela para quien lleva placas)
	if o.clase == 4 and (o.subclase or 0) >= 1 and o.subclase <= 4 and o.inv ~= 16 then
		local a = M.Inspeccion.ARMADURA[clase or ""]
		local tope = a and (a[2] and max(nivel, o.req or 0) >= (a[3] or 40) and a[2] or a[1])
		if tope and o.subclase < tope - 1 then return false end
	end
	local f = AD.FuentesDe(id)
	if #f.mision > 0 or #f.elegir > 0 or #f.fabrica > 0 or (#f.vende > 0 and (o.calidad or 1) <= 2) then return true end
	for _, p in ipairs(f.pnj) do if (tonumber(p.pct) or 0) >= Fl.PCT then return true end end
	return enSubasta(id, o) ~= nil
end

-- 1.7.7 (33): el mismo filtro para la página «Equipo» (Equipo.lua, E.Buscar sin opciones): una sola respuesta a «¿qué
-- me pongo después?». -> fn(id) -> bool | nil (sin los datos de Alfa)
function Fl.Vale()
	local AD = datos()
	local Eq, E = Q(), M.Equipo
	if not (AD and AD.Objeto and Eq and E) then return nil end
	local puestos = {}
	local puesto = leer()
	for _, p in pairs(puesto or {}) do puestos[tonumber(p.link:match("item:(%d+)")) or 0] = true end
	local yo, raza, nivel = Eq.Jugador(), miRaza(), E.MiNivel()
	return function(id) return vale(AD, id, puestos, raza, yo.clase, nivel) end
end

---------------------------------------------------------------------------
-- La búsqueda
---------------------------------------------------------------------------
-- Cuánto tardas por lo que ganas: el doble de bueno vale tres veces el camino.
local function precioDe(x, mejora) return (x.seg + 300) / (1 + min(mejora, 100) / 50) end
Fl.Precio = precioDe -- 1.7.7 (33): la página «Equipo» ordena igual

-- Las ranuras, de la más floja a la menos: la vacía primero, luego por nivel de objeto.
-- floja: es la de menos nivel de todo lo que llevas (si no, se dice de otra forma: hay algo más flojo sin nada mejor).
local function enOrden(res, puesto)
	local l, menor = {}, nil
	for _, p in pairs(puesto) do menor = min(menor or p.nivel, p.nivel) end
	for i, g in ipairs(res.grupos) do
		local nv, vacia
		for _, s in ipairs(g.slots) do
			local n = puesto[s] and puesto[s].nivel or 0
			-- (sin arma a distancia ni reliquia se vive bien: va al final, como en Inspeccion.lua)
			if n == 0 and s == 18 then n = 999 end
			if not nv or n < nv then nv, vacia = n, not puesto[s] end
		end
		l[#l + 1] = { g = g, nivel = nv or 0, vacia = vacia, floja = nv == menor, i = i }
	end
	table.sort(l, function(a, b) if a.nivel ~= b.nivel then return a.nivel < b.nivel end return a.i < b.i end)
	return l
end

local buscando = false
function Fl.Buscando() return buscando end

-- alListo(r | false | nil)   false: no hay nada mejor a tu alcance; nil: no se pudo mirar (combate, sin datos)
function Fl.Buscar(alListo)
	if buscando then return false end
	local Eq, E, AD = Q(), M.Equipo, datos()
	if not (Eq and E and AD) or (Eq.Activo and not Eq.Activo()) or enCombate() then return false end
	buscando = true
	local function fin(r, todo)
		buscando = false
		if alListo then alListo(r, todo) end
	end
	local puesto, nivel, orden, co, pesos
	local rama = llamar(Eq.Rama)
	-- 3) de la ranura más floja a la menos, las primeras con algo a tu alcance; unas cuantas piezas por cuadro. Y de tus
	-- armas, la que más te da (1.9.9). La cuenta de cada una es la de todos (E.Juzgar: N.Equipo.QueMejora).
	local function elegir()
		local piezas = {}
		local arma, armaV
		local deArma = Eq.Jugador().clase == "HUNTER" and { distancia = true } or { principal = true, secundaria = true }
		for _, x in ipairs(orden) do
			local g, mejor, vale_ = x.g, nil, nil
			local arma_ = deArma[g.clave]
			if #piezas < Fl.CUANTAS or arma_ then
				for _, it in ipairs(g.items) do
					local mejora = E.Juzgar(it, g, pesos) or 0
					if mejora >= Fl.MINIMO then
						local f = Fl.Fuente(it.id, nivel)
						if f then
							f.id, f.grupo, f.ranura, f.vacia, f.floja = it.id, g.clave, g.slot, x.vacia or nil, x.floja or nil
							f.req, f.mejora, f.rama = it.req, floor(mejora + 0.5), rama
							local v = precioDe(f, mejora)
							if not vale_ or v < vale_ then mejor, vale_ = f, v end
							local o = arma_ and AD.Objeto(it.id)
							if o and o.clase == 2 then
								-- (primero las que están a tu alcance; entre esas, la que más te da)
								f.arma = true
								local cerca = f.seg <= Fl.ARMA_TOPE
								local gana = cerca and (it.delta or 0) or -v
								if not arma or cerca and not armaV.cerca or cerca == armaV.cerca and gana > armaV.gana then arma, armaV = f, { cerca = cerca, gana = gana } end
							end
						end
					end
					coroutine.yield()
				end
				if mejor and #piezas < Fl.CUANTAS then piezas[#piezas + 1] = mejor end
			end
		end
		return piezas[1] or arma or false, { piezas = piezas, arma = arma }
	end
	local function pedazo()
		if enCombate() then -- (espera a que acabe la pelea y sigue donde iba)
			N.FueraDeCombate("builds.floja", function() N.PorPedazos(pedazo) end)
			return nil
		end
		local Tr = N.Tarea
		local t0 = Tr.Abrir()
		local ok, r, todo
		repeat ok, r, todo = coroutine.resume(co) until not ok or coroutine.status(co) == "dead" or not Tr.Sigue(t0)
		Tr.Cerrar(t0, "Alfa_Builds/Floja.lua")
		if not ok then
			fin(nil)
			N.Error(r)
			return nil
		end
		if coroutine.status(co) == "dead" then fin(r, todo) return nil end
		return true
	end
	-- 2) las piezas que le sirven a tu clase, por ranura (el buscador de «Equipo»)
	local function piezas()
		local puestos = {}
		for _, p in pairs(puesto) do puestos[tonumber(p.link:match("item:(%d+)")) or 0] = true end
		local yo = Eq.Jugador()
		local raza = miRaza()
		pesos = Eq.Pesos()
		local ok, razon = E.Buscar({ id = "floja" }, function(res)
			if not res then return fin(nil) end
			orden = enOrden(res, puesto)
			co = coroutine.create(elegir)
			N.PorPedazos(pedazo)
		end, nil, { pesos = pesos, porGrupo = Fl.POR_GRUPO, vale = function(id) return vale(AD, id, puestos, raza, yo.clase, nivel) end })
		if ok then return end
		buscando = false
		-- (la página Equipo está buscando: cuando acabe)
		if razon == "ocupado" then N.Una("builds.floja.otra", 2, function() Fl.Buscar(alListo) end, { fueraDeCombate = true }) else fin(nil) end
	end
	-- 1) los datos, cada paquete en su cuadro
	local paso = 0
	N.PorPedazos(function()
		if enCombate() then buscando = false return nil end
		paso = paso + 1
		if paso == 1 then
			if not AD.Cargar(true) then fin(nil) return nil end
			return true
		elseif paso == 2 then
			if not AD.CargarObjetos() then fin(nil) return nil end
			return true
		end
		nivel = E.MiNivel()
		puesto = leer()
		if not puesto then fin(nil) return nil end
		piezas()
		return nil
	end)
	return true
end

---------------------------------------------------------------------------
-- Lo guardado
---------------------------------------------------------------------------
local function guardado()
	local d = N.DatosPersonaje(M.ID)
	return type(d) == "table" and d or {}
end
function Fl.Olvidar() guardado().floja = nil end

-- Lo guardado, si es de lo que llevas ahora y de hoy -> g, firma | nil, firma
local function vigente()
	local _, firma = leer()
	local g = guardado().floja
	if not firma or type(g) ~= "table" or g.f ~= firma then return nil, firma end
	if type(g.t) ~= "number" or (time and time() or 0) - g.t > Fl.VIGENTE then return nil, firma end
	return g, firma
end
-- (ya la tienes, ya hiciste la misión o ya no te alcanza: se busca otra vez)
local function sirve(r)
	if r.tipo ~= "bolsas" and cuantos(r.id) > 0 then return false end
	if r.tipo == "bolsas" and cuantos(r.id) == 0 then return false end
	if r.tipo == "mision" and N.Cliente.MisionHecha(r.qid) then return false end
	if (r.tipo == "vende" or r.tipo == "subasta") and (r.precio or 0) > dinero(r.id) then return false end
	return true
end

function Fl.Actual()
	local g = vigente()
	if not g then return nil end
	if type(g.r) ~= "table" then return false end
	return sirve(g.r) and g.r or nil
end

-- 1.9.9: la búsqueda, guardada con la firma de lo que llevas. alAcabar(r | false, firma)
local function buscarYGuardar(alAcabar)
	local _, firma = leer()
	if not firma then return false end
	local p, oro = cambios(), dinero()
	return Fl.Buscar(function(x, todo)
		if x == nil then return end
		guardado().floja = { f = firma, t = time and time() or 0, r = x, todo = todo, p = p, oro = oro }
		if alAcabar then alAcabar(x, firma) end
		N.Emitir("ALFA_MEJORAS")
	end)
end

-- 1.9.9: ¿llegaron precios de la subasta, o tienes bastante más oro libre (un cuarto más), desde esa búsqueda?
local function pasado(g)
	return g.p ~= cambios() or dinero() >= (tonumber(g.oro) or 0) * 1.25 + 1000
end
local function repasar(g, alAcabar)
	if not g or buscando or enCombate() or not pasado(g) then return end
	N.UnaSiNo("builds.floja.repaso", max(0.6, Fl.REPASO - ((time and time() or 0) - g.t)), function()
		local x = vigente()
		if x and pasado(x) and not buscando then buscarYGuardar(alAcabar) end
	end, { fueraDeCombate = true })
end

-- 1.9.9: tus piezas más flojas con lo que sigue de cada una, y tu mejor arma (la cabecera dice cómo). En tarea de fondo.
local intento -- cuándo se pidió la última búsqueda que no se pudo empezar o acabar
function Fl.Mejoras()
	local Eq = Q()
	if not (Eq and M.Inspeccion and M.Equipo and datos()) or (Eq.Activo and not Eq.Activo()) then return false end
	local g, firma = vigente()
	repasar(g)
	local todo = g and type(g.todo) == "table" and type(g.todo.piezas) == "table" and g.todo or nil
	if todo then
		if #todo.piezas == 0 and not todo.arma then return false end
		local bien = not todo.arma or sirve(todo.arma)
		for _, r in ipairs(todo.piezas) do bien = bien and sirve(r) end
		if bien then return todo end
	elseif g and g.r == false then return false end
	local t = GetTime and GetTime() or 0
	if firma and not buscando and not enCombate() and not (intento and t - intento < 5) then
		intento = t
		N.Una("builds.mejoras", 0.6, function() if not buscando then buscarYGuardar() end end, { fueraDeCombate = true })
	end
	return nil
end

---------------------------------------------------------------------------
-- El renglón
---------------------------------------------------------------------------
local pedidos = {} -- "tipo:id" -> cuándo se pidió su nombre (GetTime)
local avisar       -- la ficha, para pintarla otra vez

-- -> nombre | nil, ¿ya se esperó bastante?
local function nombre(tipo, id)
	local AD = datos()
	if not (AD and id) then return nil, true end
	local s = AD.Nombre(tipo, id)
	if s then return s end
	local k, t = tipo .. ":" .. id, GetTime and GetTime() or 0
	if not pedidos[k] then
		pedidos[k] = t
		AD.PedirNombre(tipo, id)
		N.Una("builds.floja.nombre", Fl.ESPERA_NOMBRE + 0.5, function() if avisar then avisar() end end)
	end
	return nil, t - pedidos[k] >= Fl.ESPERA_NOMBRE
end

-- -> texto | nil (falta un nombre y el juego aún puede darlo)
local function origen(r)
	if r.tipo == "bolsas" then return L["que ya traes en tus bolsas"] end
	if r.tipo == "mision" then
		local s, ya = nombre("mision", r.qid)
		if s then return format(L["de la misión «%s»"], s) end
		return ya and L["de una misión"] or nil
	end
	if r.tipo == "oficio" or r.tipo == "otro" then
		local of = N.Cliente.NombreOficio(r.oficio)
		if r.tipo == "oficio" then return of and format(L["que puedes hacer con %s"], of) or L["que puedes hacer con tu oficio"] end
		return of and format(L["que se hace con %s (búscala en la subasta)"], of) or L["que hace otro jugador"]
	end
	if r.tipo == "subasta" then
		local Co = rawget(_G, "AlfaComercio")
		local hace = type(Co) == "table" and llamar(Co.Hace, r.fecha) or nil
		local costo = N.Dinero(r.precio or 0, true)
		return hace and format(L["en la subasta, a %s (%s)"], costo, hace) or format(L["en la subasta, a %s"], costo)
	end
	local quien, ya = nombre("pnj", r.npc)
	if not quien and not ya then return nil end
	if r.tipo == "jefe" then
		local donde = datos().Nombre("instancia", r.mapa)
		if quien and donde then return format(L["de %s, en %s"], quien, donde) end
		return donde and format(L["de un jefe de %s"], donde) or quien and format(L["de %s"], quien) or L["de un jefe de mazmorra"]
	end
	local donde = datos().Nombre("mapa", r.map or r.zona)
	if r.tipo == "vende" then
		local costo = N.Dinero(r.precio or 0, true)
		if quien and donde then
			return format(r.aveces and L["que a veces vende %s, en %s, por %s"] or L["que vende %s, en %s, por %s"], quien, donde, costo)
		end
		return donde and format(L["que vende un comerciante de %s, por %s"], donde, costo) or format(L["que vende un comerciante, por %s"], costo)
	end
	if quien and donde then return format(L["de %s, en %s"], quien, donde) end
	return quien and format(L["de %s"], quien) or donde and format(L["de un enemigo de %s"], donde) or nil
end

function Fl.Texto(r)
	local AD, E = datos(), M.Equipo
	if not (AD and E) then return nil end
	local grupo
	for _, g in ipairs(E.GRUPOS) do if g.clave == r.grupo then grupo = g end end
	local pieza = nombre("objeto", r.id)
	local de = origen(r)
	if not (grupo and pieza and de) then return nil end
	local nivel = E.MiNivel()
	if (r.req or 0) > nivel then pieza = format(L["%s (nivel %d)"], pieza, r.req) end
	return format(r.vacia and L["%s: no llevas nada. Te sirve: %s, %s."] or r.floja and L["%s: tu pieza más floja. La siguiente: %s, %s."]
		or L["%s: hay algo mejor para ti: %s, %s."], E.NombreGrupo(grupo), pieza, de)
end

-- Tu clic: la mazmorra, la misión, el comerciante o la ficha de la pieza.
function Fl.Ir(r)
	local Ec, Mz = rawget(_G, "AlfaEnciclopedia"), rawget(_G, "AlfaMazmorras")
	local AD = datos()
	if r.tipo == "bolsas" then return N.Abrir("bolsas") end
	if r.tipo == "subasta" then return Fl.Llevar(r) end
	if r.tipo == "jefe" and type(Mz) == "table" and type(Mz.Abrir) == "function" and AD and AD.ClaveMazmorra(r.mapa) then
		-- (1.9.6: en la parte del Monasterio donde está ese jefe)
		return Mz.Abrir(Mz.ClaveDeJefe and Mz.ClaveDeJefe(r.mapa, r.npc) or AD.ClaveMazmorra(r.mapa), "botin")
	end
	if r.tipo == "mision" and type(Ec) == "table" and type(Ec.Guiar) == "function" then
		local ok, si, texto = pcall(Ec.Guiar, "mision", r.qid)
		if ok and texto then N.Imprimir(texto) end
		if ok and si then return true end
		return Ec.Abrir and Ec.Abrir("mision", r.qid)
	end
	if r.tipo == "vende" and r.map and r.x and N.Viaje and N.Viaje.Destino then
		if enCombate() then
			N.Imprimir(L["Te llevo en cuanto termine la pelea."])
			N.FueraDeCombate("builds.floja.ir", function() Fl.Ir(r) end)
			return true
		end
		local ok, si = pcall(N.Viaje.Destino, r.map, r.x, r.y, nombre("pnj", r.npc) or L["Un comerciante"])
		if ok and si ~= false then
			if N.EmpezarRuta then N.EmpezarRuta() end
			return true
		end
	end
	if type(Ec) == "table" and type(Ec.Abrir) == "function" then return Ec.Abrir("item", r.id) end
	return false
end

Fl.Origen = origen

-- 1.9.9: «Llévame» del plan «Mejorar mi equipo»: al lugar, no a su ficha. Con tu clic. -> bool
function Fl.Llevar(r)
	if type(r) ~= "table" or not r.id then return false end
	if cuantos(r.id) > 0 then return N.Abrir("bolsas") ~= false end
	local Mz, R = rawget(_G, "AlfaMazmorras"), rawget(_G, "AlfaRuta")
	if r.tipo == "jefe" and type(Mz) == "table" and type(Mz.Entrada) == "function" then
		local AD = datos()
		local clave = Mz.ClaveDeJefe and llamar(Mz.ClaveDeJefe, r.mapa, r.npc) or AD and AD.ClaveMazmorra(r.mapa)
		if clave and llamar(Mz.Entrada, clave) then return true end
	elseif r.tipo == "subasta" and type(R) == "table" and type(R.IrServicio) == "function" then
		return llamar(R.IrServicio, "auction") and true or false
	elseif r.tipo == "enemigo" or r.tipo == "oficio" or r.tipo == "otro" then
		local si, texto = M.Equipo.Guiar(r.id)
		if texto then N.Imprimir(texto) end
		return si and true or false
	end
	return Fl.Ir(r) and true or false
end

local LLEVA = { mision = true, vende = true, subasta = true }
function Fl.Renglon(alCambiar)
	avisar = alCambiar or avisar
	local Eq = Q()
	if not (Eq and M.Inspeccion and M.Equipo) or (Eq.Activo and not Eq.Activo()) then return nil end
	local r = Fl.Actual()
	if r == nil then
		if not buscando and not enCombate() and alCambiar then
			-- (un momento después de abrir tu ficha: primero ella)
			N.Una("builds.floja", 0.6, function()
				if Fl.Actual() ~= nil then return end
				buscarYGuardar(function(x, firma)
					-- (o cambiaste de equipo mientras buscaba: al pintarse, la ficha la pide otra vez)
					if avisar and (x or select(2, leer()) ~= firma) then avisar() end
				end)
			end, { fueraDeCombate = true })
		end
		return nil
	end
	if alCambiar then repasar((vigente()), function() if avisar then avisar() end end) end
	local texto = r and Fl.Texto(r)
	if not texto then return nil end
	return { icono = "ic-personaje", texto = texto, lineas = 3, boton = LLEVA[r.tipo] and L["Llévame"] or L["Ver"], alClic = function() Fl.Ir(r) end }
end

-- Los nombres que faltaban llegan del juego un momento después.
do
	local AD = datos()
	if AD and AD.AlNombre then
		AD.AlNombre(function(tipo, id)
			if not pedidos[tostring(tipo) .. ":" .. tostring(id)] then return end
			N.Una("builds.floja.nombres", 0.3, function() if avisar then avisar() end N.Emitir("ALFA_MEJORAS") end)
		end)
	end
end

AlfaBuilds = type(rawget(_G, "AlfaBuilds")) == "table" and rawget(_G, "AlfaBuilds") or {}
AlfaBuilds.PiezaFloja = Fl.Renglon
AlfaBuilds.MejorarEquipo = function() return Fl.Mejoras() end
AlfaBuilds.IrPieza = function(r) return Fl.Llevar(r) end
AlfaBuilds.OrigenPieza = function(r) return type(r) == "table" and origen(r) or nil end
AlfaBuilds.NombreGrupo = function(clave)
	for _, g in ipairs(M.Equipo and M.Equipo.GRUPOS or {}) do if g.clave == clave then return M.Equipo.NombreGrupo(g) end end
	return nil
end

