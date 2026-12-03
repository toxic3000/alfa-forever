-- Alfa - Recolección: «Subir Desuello» (1.5.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Como «Subir Minería» (Subir.lua), pero lo que se junta son criaturas: Alfa
-- mira tu habilidad de Desuello, elige las criaturas desollables que todavía
-- te dan puntos (los datos de Alfa: pnj_info trae si se desuellan, de las bases
-- libres VMaNGOS/CMaNGOS; solo números), busca la zona con más de ellas, de tu
-- facción, de tu nivel y cerca de ti, y la flecha te lleva a su coto: el lugar
-- de esa zona con más de ellas juntas.
--
-- La regla del juego clásico (la del servidor, igual en las dos bases):
--   * Se puede desollar una criatura si tu habilidad llega a lo que pide su nivel:
--       nivel 1-9 -> cualquiera; nivel 10-19 -> (nivel - 10) × 10; nivel 20+ -> nivel × 5.
--     (Al revés: con menos de 100, hasta el nivel habilidad / 10 + 10; con 100 o
--     más, hasta habilidad / 5. Desuello 150 -> nivel 30; 300 -> nivel 60.)
--   * Cuánto sube, por lo que te sobra sobre lo que pide (como los nodos): menos
--     de 25 naranja (siempre), menos de 50 amarillo, menos de 100 verde (a veces),
--     más gris (nunca). Lo naranja y amarillo manda; lo verde cuenta un cuarto
-- (sube una de cada cuatro, más o menos; hay muchas más criaturas verdes que nodos).
-- Se usa el nivel más alto de cada criatura (así todas las que ves se pueden
-- desollar). Ni élites ni raros: un raro sale una vez y una élite pide grupo.
--
--   De.Requiere(nivel) -> habilidad que pide          De.Color(nivel, hab) -> "naranja" | ...
--   De.Habilidad() -> tu Desuello (con bonos) | nil   De.Puedes() -> bool (lo tienes y no está al máximo)
--   De.Criaturas(hab, nivel) -> fuertes, flojas  ({ id, nivelMin, nivelMax })
--   De.Zonas(op) -> { zona, ... }   zona = { mapa, puntos, efectivo, min, max, distancia, puntaje, pts }
--   De.Coto(z) -> { x, y (0-100), n }                  el lugar de la zona con más juntas
--   De.Mejor() -> zona, op | nil, motivo ("oficio" | "tope" | "datos" | "nada")
--   De.Llevar(op) -> true, zona | false, motivo         (op.zona: otra zona; op.modo = "cerca")
--   De.Opciones() / De.Elegir(dueno)                    el menú «Cerca de ti / Recomendado»
--   AlfaRecoleccion.SubirDesuello(), /alfa recoleccion subir desuello
--
-- 1.5.3 (la caza completa):
--   * La vuelta de caza: la flecha ya no va a un solo coto. De.Cotos(z) elige
--     hasta VUELTA_MAX cotos de la zona (los lugares con más criaturas que te
--     dan puntos, separados VUELTA_SEPARA yardas), Ruta.Ordenar (el mismo orden
--     corto que las rutas de nodos) los pone en una vuelta que empieza en el más
--     cercano, y la flecha va de uno en otro: al llegar (LLEGADA yd) y desollar
--     PIELES, o si pasan SIN_PIELES segundos sin desollar ni pelear, pasa al
--     siguiente. Un clic en la flecha salta al siguiente (N.Viaje.OtroLugar).
--     De.Parar() (o /alfa recoleccion parar, o «Parar la vuelta» del aviso) la
--     detiene; si la flecha pasa a otra cosa, la vuelta se suelta sola.
--       De.Cotos(z, n) -> { { x, y, c, wx, wy, n } }   De.Vuelta() -> la vuelta | nil
--       De.Siguiente(motivo) ; De.Parar(silencio) -> true si había una ; De.AlDesollar()
--   * Las bestias propias de Forever: las que Alfa aprende en el juego
--     (Alfa_Nucleo/Aprende.lua: tipo, nivel y si las desollaste) llegan por
--     AlfaDatos.Desollables y AlfaDatos.Lugares como las de las bases.
--   * El aviso al cambiar de color (como el de Minería, ajuste
--     recoleccion.avisoNuevo): al subir Desuello, si la zona donde cazas ya casi
--     no te da puntos o hay otra mejor, un aviso con «Llévame».
--       De.Cambio(antes, ahora, actual) -> { tipo = "gris" | "nuevo", zona, ... } | nil
--       De.AlSubir() (SKILL_LINES_CHANGED)
--
-- 1.5.4 (la manada viaja):
--   * Desollables de verdad: solo cuenta lo que alguien desolló (las bases, o ds = 1 en lo
--     aprendido: tú o dos lobos). Las bestias de Forever que solo se vieron llegan aparte
--     (AlfaDatos.DesollablesPorConfirmar, porConfirmar = true) y pesan PESO_SIN_CONFIRMAR:
--     su zona sigue saliendo, pero lo confirmado le gana; el aviso lo dice.
--   * La vuelta en el mapa: De.Pintar() publica la capa De.CAPA (recoleccion.vuelta) en
--     N.Pines con enlaces = "vuelta": los cotos numerados, el de ahora resaltado, la línea
--     entre ellos; clic en un coto = la flecha va ahí (De.IrA(k)). Se quita al parar.
--
-- 1.5.5 (sin pendientes):
--   * La línea de la vuelta también en el minimapa y en el mapa del continente o de una zona
--     vecina (Pines.lua la recorta a la orilla).
--   * Las bestias que no se dejan desollar (el error del juego en dos cuerpos, o dos lobos:
--     Alfa_Nucleo/Aprende.lua, ds = 0) salen de la caza.
--   * El aviso dice qué hay aunque el juego no sepa los nombres: De.QueHay(z) («bestias de
--     nivel 12 a 18»); los nombres se le piden al juego (AlfaDatos.PedirNombre) y salen en
--     el cuadro de cada coto del mapa en cuanto llegan. De.Nombres(z, n, pedir).
--   * El aviso al cambiar de color ya no espera a que otro cargue los datos de Alfa: los carga
--     él (fuera de combate y nunca mientras entras al juego).

local _, M = ...
local N = AlfaNucleo
local R, Ruta = M.R, M.Ruta
local L = N.Textos(M.EN)

local type, ipairs, pairs, tonumber, format, floor, min, sqrt = type, ipairs, pairs, tonumber, string.format, math.floor, math.min, math.sqrt

local De = {}
M.Desuello = De

De.OFICIO = 393
De.TOPE = 300
De.SOBRE_TI = 4   -- criaturas de hasta 4 niveles arriba del tuyo (más, te comen)
De.COTO = 150     -- yardas: lo que cuenta como «juntas» para el coto
De.PESO_VERDE = 0.25 -- lo verde sube pocas veces (en el juego, ~1 de 4): cuenta un cuarto
-- 1.5.4: una bestia de Forever que se vio pero nadie ha desollado cuenta la mitad (en el
-- clásico casi todas se desuellan: su zona no desaparece, pero lo confirmado le gana).
De.PESO_SIN_CONFIRMAR = 0.5
-- 1.5.3: la vuelta de caza
De.VUELTA_MAX = 6       -- cotos como mucho
De.VUELTA_SEPARA = 250  -- yardas entre un coto y otro
De.VUELTA_MINIMO = 3    -- criaturas (con su peso) para que un lugar sea coto
De.VUELTA_PARTE = 0.3   -- y al menos esta parte del mejor coto
De.LLEGADA = 70         -- yardas: llegaste al coto
De.PIELES = 6           -- pieles en un coto y vamos al siguiente
De.SIN_PIELES = 120     -- s en el coto sin desollar ni pelear: está vacío
De.ESPERA_ENTRADA = 30  -- 1.5.5: s para volver a mirar el aviso de color si subiste mientras entrabas

function De.Requiere(nivel)
	nivel = tonumber(nivel) or 1
	if nivel < 10 then return 0 end
	if nivel < 20 then return (nivel - 10) * 10 end
	return nivel * 5
end

function De.Color(nivel, hab)
	local r = De.Requiere(nivel)
	hab = tonumber(hab) or 0
	if r > hab then return "rojo" end
	local d = hab - r
	if d < 25 then return "naranja" end
	if d < 50 then return "amarillo" end
	if d < 100 then return "verde" end
	return "gris"
end

function De.Habilidad()
	local h = R.LeerOficio and R.LeerOficio(De.OFICIO)
	return tonumber(h)
end

function De.Puedes()
	local h = De.Habilidad()
	return h ~= nil and h < De.TOPE
end

function De.Nombre() return L["Desuello"] end

local function datos()
	local Ll = M.Llevar
	local AD = Ll and Ll.DatosListos and Ll.DatosListos()
	if AD then return AD end
	if Ll and Ll.PrepararDatos and Ll.PrepararDatos() then return Ll.DatosListos() end
	return nil
end

-- 1.5.7 (P8, ECO-B11): quién te enseña Desuello: el instructor de tu lado más cercano
-- que enseña el rango que te toca (AlfaDatos.Oficio: los de cada rango; si ninguno de ese
-- rango tiene lugar, uno de un rango menor). La tarjeta de «Sube tu Desuello» decía
-- «Instructor de Minería». Es un clic del jugador: puede cargar los datos de objetos.
-- -> true | false, motivo ("combate" | "datos" | "lejos" | "flecha")
function De.RangoQueToca(h)
	h = tonumber(h) or 0
	return h >= 200 and 4 or h >= 125 and 3 or h >= 50 and 2 or 1
end
function De.Instructor()
	if InCombatLockdown and InCombatLockdown() then return false, "combate" end
	local AD = datos()
	if not (AD and AD.Oficio and AD.MasCercano) then return false, "datos" end
	if AD.CargarObjetos and not AD.CargarObjetos() then return false, "datos" end
	local of = AD.Oficio(De.OFICIO)
	if not (type(of) == "table" and type(of.rangos) == "table") then return false, "datos" end
	local mejor
	for r = De.RangoQueToca(De.Habilidad()), 1, -1 do
		local l = of.rangos[r]
		if type(l) == "table" and #l > 0 then
			mejor = AD.MasCercano(l, { viaje = false })
			if mejor and mejor.map then break end
			mejor = nil
		end
	end
	if not mejor then return false, "lejos" end
	local V = N.Viaje
	if not (V and V.Destino) then return false, "flecha" end
	local etiqueta = format(L["Instructor de %s"], De.Nombre())
	local t = V.Destino(mejor.map, mejor.x, mejor.y, etiqueta, { pnj = mejor.ref, mundo = { c = mejor.c, wx = mejor.wx, wy = mejor.wy } })
	if not t then return false, "flecha" end
	if V.Empezar then V.Empezar(t, t.label or etiqueta) end
	if N.EmpezarRuta then pcall(N.EmpezarRuta) end
	return true
end

local function nivelJugador()
	local C = N.Cliente
	local p = C and C.Jugador and C.Jugador() or {}
	return tonumber(p.level) or 1, (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
end

-- Las criaturas que te dan puntos: fuertes (naranja y amarillo) y flojas (verde).
-- 1.5.4: más las bestias por confirmar (vistas, nadie las ha desollado), con
-- porConfirmar = true: cuentan con PESO_SIN_CONFIRMAR (De.Zonas).
function De.Criaturas(hab, nivel)
	local fuertes, flojas = {}, {}
	hab = tonumber(hab)
	local AD = hab and datos()
	if not (AD and AD.Desollables) then return fuertes, flojas end
	nivel = tonumber(nivel) or nivelJugador()
	local function mirar(lista)
		for _, c in ipairs(lista or {}) do
			if (c.rango or 0) == 0 and c.nivelMin <= nivel + De.SOBRE_TI then
				local color = De.Color(c.nivelMax, hab)
				if color == "naranja" or color == "amarillo" then fuertes[#fuertes + 1] = c
				elseif color == "verde" then flojas[#flojas + 1] = c end
			end
		end
	end
	mirar(AD.Desollables())
	if AD.DesollablesPorConfirmar then mirar(AD.DesollablesPorConfirmar()) end
	return fuertes, flojas
end

-- op: { fuertes, flojas, nivel, faccion, actual, pos = { c, wx, wy } }
function De.Zonas(op)
	op = op or {}
	local Ll = M.Llevar
	local AD = datos()
	if not AD then return {} end
	local nivel, fac = nivelJugador()
	nivel, fac = op.nivel or nivel, op.faccion or fac
	local actual, pos = op.actual, op.pos
	if op.sinLugar then
		-- 1.5.3 (el aviso al subir): sin tu lugar, para comparar una habilidad con otra
		pos = nil
	elseif not actual or not pos then
		local m, _, _, c, wx, wy = R.PosicionJugador()
		actual = actual or m
		if not pos and c and wx then pos = { c, wx, wy } end
	end
	local por = {}
	local function sumar(lista, pesoColor)
		for _, cr in ipairs(lista or {}) do
			local peso = cr.porConfirmar and pesoColor * De.PESO_SIN_CONFIRMAR or pesoColor
			local ok, lugares = pcall(AD.Lugares, cr.id)
			for _, l in ipairs(ok and type(lugares) == "table" and lugares or {}) do
				local mapa = l.map
				if mapa and Ll.ZONAS[mapa] and type(l.x) == "number" and type(l.y) == "number" then
					local z = por[mapa]
					if not z then z = { mapa = mapa, puntos = 0, efectivo = 0, pts = {}, criaturas = {}, vistas = {}, cuenta = {} } por[mapa] = z end
					z.puntos = z.puntos + 1
					z.cuenta[cr.id] = (z.cuenta[cr.id] or 0) + 1 -- (1.5.5: las más comunes se nombran primero)
					z.efectivo = z.efectivo + peso
					z.pts[#z.pts + 1] = { x = l.x, y = l.y, c = l.c, wx = l.wx, wy = l.wy, peso = peso }
					if not z.vistas[cr.id] then
						z.vistas[cr.id] = true
						z.criaturas[#z.criaturas + 1] = cr
						if cr.porConfirmar then z.porConfirmar = (z.porConfirmar or 0) + 1 end
					end
					if pos and l.c == pos[1] and l.wx and l.wy then
						local dx, dy = l.wx - pos[2], l.wy - pos[3]
						local d = sqrt(dx * dx + dy * dy)
						if not z.distancia or d < z.distancia then z.distancia = d end
					end
				end
			end
		end
	end
	sumar(op.fuertes, 1)
	sumar(op.flojas, De.PESO_VERDE)
	local lista = {}
	for mapa, z in pairs(por) do
		z.min, z.max = Ll.NivelesZona(mapa)
		z.puntaje = z.efectivo * Ll.FactorFaccion(mapa, fac) * Ll.FactorNivel(z.min, z.max, nivel)
			* (mapa == actual and 1.15 or 1) * Ll.FactorCerca(z.distancia, pos ~= nil)
		if z.puntaje > 0 and Ll.FactorFaccion(mapa, fac) > 0.1 then lista[#lista + 1] = z end
	end
	table.sort(lista, function(a, b)
		if a.puntaje ~= b.puntaje then return a.puntaje > b.puntaje end
		return a.mapa < b.mapa
	end)
	return lista
end

-- Distancia al cuadrado entre dos lugares (en yardas del mundo; sin ellas,
-- en el mapa: 1 punto del mapa ~ 30 yd en una zona típica).
local function dist2(a, b)
	if a.wx and b.wx and a.c == b.c then
		local dx, dy = a.wx - b.wx, a.wy - b.wy
		return dx * dx + dy * dy
	end
	local dx, dy = (a.x - b.x) * 30, (a.y - b.y) * 30
	return dx * dx + dy * dy
end

-- Cuántas criaturas (con su peso) hay a COTO yardas de cada lugar. Una vez por zona.
local function densidades(z)
	if z.densidad then return z.densidad end
	local pts, r2, out = z.pts, De.COTO * De.COTO, {}
	for i = 1, #pts do
		local a, n = pts[i], 0
		for j = 1, #pts do
			local b = pts[j]
			if dist2(a, b) <= r2 then n = n + (b.peso or 1) end
		end
		out[i] = n
	end
	z.densidad = out
	return out
end

-- 1.5.3: los cotos de la zona, del mejor al peor, separados VUELTA_SEPARA yardas.
function De.Cotos(z, n)
	if not (z and z.pts and z.pts[1]) then return {} end
	n = n or De.VUELTA_MAX
	if z.cotos and z.cotosN == n then return z.cotos end
	local pts, dens = z.pts, densidades(z)
	local orden = {}
	for i = 1, #pts do orden[i] = i end
	table.sort(orden, function(a, b)
		if dens[a] ~= dens[b] then return dens[a] > dens[b] end
		return a < b
	end)
	local mejor = dens[orden[1]]
	local minimo = math.max(math.min(De.VUELTA_MINIMO, mejor), mejor * De.VUELTA_PARTE)
	local sep2 = De.VUELTA_SEPARA * De.VUELTA_SEPARA
	local out = {}
	for _, i in ipairs(orden) do
		if #out >= n or dens[i] < minimo then break end
		local a, lejos = pts[i], true
		for _, e in ipairs(out) do
			if dist2(a, e) < sep2 then lejos = false break end
		end
		if lejos then
			out[#out + 1] = { x = a.x, y = a.y, c = a.c, wx = a.wx, wy = a.wy, n = floor(dens[i] + 0.5) }
		end
	end
	z.cotos, z.cotosN = out, n
	return out
end

-- El coto: el lugar de la zona con más criaturas cerca. Una vez por zona elegida.
function De.Coto(z)
	if not (z and z.pts and z.pts[1]) then return nil end
	if z.coto then return z.coto end
	local c = De.Cotos(z)[1]
	if not c then return nil end
	z.coto = { x = c.x, y = c.y, n = c.n }
	return z.coto
end

-- Lo que valdrá para tu habilidad de ahora.
local function pedido()
	local hab = De.Habilidad()
	if not hab then return nil, "oficio" end
	if hab >= De.TOPE then return nil, "tope" end
	if not datos() then return nil, "datos" end
	local fuertes, flojas = De.Criaturas(hab)
	if #fuertes == 0 and #flojas == 0 then return nil, "nada" end
	-- Sin nada naranja ni amarillo, lo verde manda (cuenta entero).
	if #fuertes == 0 then return { fuertes = flojas, flojas = {}, habilidad = hab } end
	return { fuertes = fuertes, flojas = flojas, habilidad = hab }
end

function De.Mejor()
	local op, motivo = pedido()
	if not op then return nil, motivo end
	local zonas = De.Zonas(op)
	if not zonas[1] then return nil, "nada" end
	return zonas[1], op, zonas
end

local MOTIVO = {
	oficio = "Tu personaje no tiene Desuello. Te lo enseña un instructor de profesión; necesitas también un cuchillo de desollar.",
	tope = "Tu oficio ya está al máximo. ¡Bien hecho!",
	datos = "Los datos de Alfa no están listos. Intenta de nuevo en un momento, fuera de combate.",
	nada = "No encontré una zona de tu facción con criaturas que te den puntos.",
}
function De.TextoMotivo(m) return L[MOTIVO[m] or MOTIVO.nada] end

-- Los niveles de lo que te da puntos: «nivel 12–18».
local function rango(lista)
	local a, b
	for _, c in ipairs(lista or {}) do
		if not a or c.nivelMax < a then a = c.nivelMax end
		if not b or c.nivelMax > b then b = c.nivelMax end
	end
	return a, b
end

-- Hasta 3 nombres de las criaturas de la zona (las más comunes primero). 1.5.5: los
-- nombres salen de lo que el juego ya sabe en vivo (AlfaDatos.Nombre: lo que aprendiste
-- al verlas, o el juego si ya las tiene) y nunca de un paquete; de las que el juego aún
-- no sabe, se le piden (AlfaDatos.PedirNombre, de a pocas y fuera de combate): la próxima
-- vez, o al pasar el ratón por un coto del mapa, ya salen.
local function ordenadas(z)
	if z.ordenadas then return z.ordenadas end
	local l = {}
	for i, cr in ipairs(z.criaturas or {}) do l[i] = cr end
	local cuenta = z.cuenta or {}
	table.sort(l, function(a, b)
		local na, nb = cuenta[a.id] or 0, cuenta[b.id] or 0
		if na ~= nb then return na > nb end
		return a.id < b.id
	end)
	z.ordenadas = l
	return l
end

local function nombres(z, cuantos, pedir)
	local AD = rawget(_G, "AlfaDatos")
	local out = {}
	if not (z and z.criaturas and AD and type(AD.Nombre) == "function") then return "" end
	local pedidos = 0
	for _, cr in ipairs(ordenadas(z)) do
		if #out >= cuantos then break end
		local ok, n = pcall(AD.Nombre, "pnj", cr.id)
		if ok and type(n) == "string" and n ~= "" then
			out[#out + 1] = n
		elseif pedir and pedidos < cuantos and type(AD.PedirNombre) == "function" then
			pedidos = pedidos + 1
			pcall(AD.PedirNombre, "pnj", cr.id)
		end
	end
	return table.concat(out, ", ")
end
De.Nombres = nombres

-- 1.5.5: lo que hay en la zona sin nombres: «bestias de nivel 12 a 18» (o «criaturas»,
-- si no todas son bestias), con el nivel de las que te dan puntos ahí.
function De.QueHay(z)
	local a, b, bestias = nil, nil, true
	for _, cr in ipairs(z and z.criaturas or {}) do
		local x, y = tonumber(cr.nivelMin) or tonumber(cr.nivelMax), tonumber(cr.nivelMax) or tonumber(cr.nivelMin)
		if x and (not a or x < a) then a = x end
		if y and (not b or y > b) then b = y end
		if cr.tipo ~= 1 and not cr.porConfirmar then bestias = false end
	end
	if not (a and b) then return nil end
	if a == b then
		return format(bestias and L["Aquí hay bestias de nivel %d."] or L["Aquí hay criaturas de nivel %d."], a)
	end
	return format(bestias and L["Aquí hay bestias de nivel %d a %d."] or L["Aquí hay criaturas de nivel %d a %d."], a, b)
end

function De.Texto(z, op, vuelta)
	local a, b = rango(op.fuertes)
	local partes = {}
	if a and b then
		partes[1] = a == b and format(L["Con Desuello %d te dan puntos las criaturas de nivel %d."], op.habilidad, a)
			or format(L["Con Desuello %d te dan puntos las criaturas de nivel %d a %d."], op.habilidad, a, b)
	end
	local n = nombres(z, 3, true)
	if n ~= "" then
		partes[#partes + 1] = format(L["Aquí: %s."], n)
	else
		-- 1.5.5: el juego aún no sabe sus nombres: al menos qué son y de qué nivel
		partes[#partes + 1] = De.QueHay(z)
	end
	-- 1.5.4: bestias de Forever que nadie ha desollado todavía (cuentan la mitad)
	if (z.porConfirmar or 0) > 0 then
		partes[#partes + 1] = L["Algunas de aquí nadie las ha desollado todavía: si una no se deja, sigue con las demás."]
	end
	partes[#partes + 1] = M.Llevar.Motivo(z, op) or ""
	local cotos = vuelta and vuelta.cotos
	if cotos and #cotos > 1 then
		-- 1.5.3: la vuelta de caza
		partes[#partes + 1] = format(L["Una vuelta por %d cotos: al desollar %d en uno, la flecha te lleva al siguiente. Clic en la flecha para saltar uno."],
			#cotos, De.PIELES)
	else
		local coto = (cotos and cotos[1]) or De.Coto(z)
		if coto and coto.n > 1 then partes[#partes + 1] = format(L["La flecha va donde hay %d juntas."], coto.n) end
	end
	return table.concat(partes, " ")
end

---------------------------------------------------------------------------
-- 1.5.3: la vuelta de caza (de coto en coto)
---------------------------------------------------------------------------
local vuelta  -- { mapa, cotos = { ordenados }, siguiente, guiando, objetivo, llegada, pieles, ultimaPiel }
local vigia
function De.Vuelta() return vuelta end

local function etiqueta(k)
	local zona = M.Llevar.NombreZona(vuelta.mapa)
	if #vuelta.cotos < 2 then return format(L["Bestias para desollar en %s"], zona) end
	return format(L["Coto %d de %d: bestias para desollar en %s"], k, #vuelta.cotos, zona)
end

---------------------------------------------------------------------------
-- 1.5.4: la vuelta en el mapa (N.Pines, capa recoleccion.vuelta): los cotos
-- numerados, el de ahora resaltado (más grande, con brillo; nada se mueve, así
-- que «Menos movimiento» no tiene nada que parar) y la línea entre ellos
-- (enlaces = "vuelta"), en el mapa de Alfa, el del juego y (solo los pines) el
-- minimapa. Se publica al empezar, al cambiar de coto y se quita al parar:
-- nada por cuadro.
---------------------------------------------------------------------------
De.CAPA = "recoleccion.vuelta"
local apuntar -- (más abajo)

function De.Pintar()
	local Pn = N.Pines
	if not Pn then return end
	if not (vuelta and vuelta.guiando and vuelta.cotos[1]) then
		if Pn.Lista(De.CAPA) then Pn.Limpiar(De.CAPA) end
		return
	end
	local K = N.Kit
	local r, g, b = 0.9, 0.73, 0.4
	if K and K.Acento then
		local ok, a1, a2, a3 = pcall(K.Acento)
		if ok and type(a1) == "number" then r, g, b = a1, a2, a3 end
	end
	local actual = vuelta.siguiente or 1
	local pines = {}
	for k, co in ipairs(vuelta.cotos) do
		local ahora = k == actual
		pines[k] = {
			map = vuelta.mapa, x = co.x, y = co.y, c = co.c, wx = co.wx, wy = co.wy,
			text = tostring(k), size = ahora and 15 or 12, minimapSize = ahora and 14 or 11,
			color = { r, g, b, ahora and 1 or 0.85 }, glow = ahora or nil, state = ahora and "focus" or nil,
			priority = ahora and 45 or (30 - k), enlaceFuerte = ahora or nil,
			tooltip = function(tip)
				if not vuelta then return end
				tip:SetText(etiqueta(k), 1, 0.82, 0, 1, true)
				if co.n and co.n > 1 then tip:AddLine(N.Plural(co.n, L["Unas %d criatura juntas."], L["Unas %d criaturas juntas."]), 0.8, 0.8, 0.8) end
				-- 1.5.5: qué hay (los nombres que el juego ya sabe, en vivo; si no, qué son y su nivel)
				local z = vuelta.zona
				if z then
					local n = nombres(z, 3, false)
					local que = n ~= "" and format(L["Aquí: %s."], n) or De.QueHay(z)
					if que then tip:AddLine(que, 0.8, 0.8, 0.8, true) end
				end
				if ahora then
					tip:AddLine(L["La flecha va aquí ahora."], 0.55, 0.85, 1)
				else
					tip:AddLine(L["Clic: la flecha va a este coto."], 0.6, 0.6, 0.6)
				end
			end,
			onClick = function(boton)
				if boton ~= "LeftButton" or not (vuelta and vuelta.guiando) or vuelta.siguiente == k then return end
				apuntar(k)
			end,
		}
	end
	Pn.Capa(De.CAPA, pines, { mundo = true, minimapa = true, enlaces = "vuelta" })
end

apuntar = function(k)
	if not vuelta then return end
	local co = vuelta.cotos[k]
	if not co then return end
	vuelta.siguiente, vuelta.llegada, vuelta.pieles, vuelta.ultimaPiel = k, nil, 0, nil
	vuelta.objetivo = Ruta.LlevarA(vuelta.mapa, co.x / 100, co.y / 100, etiqueta(k))
	De.Pintar()
end
De.IrA = function(k) if vuelta and vuelta.guiando then apuntar(k) return true end return false end

local function enCombate()
	return (InCombatLockdown and InCombatLockdown()) or N.SiJuego(rawget(_G, "UnitAffectingCombat"), "player") and true or false
end

-- ¿Estás en el coto al que vas?
local function enElCoto()
	local co = vuelta and vuelta.cotos[vuelta.siguiente]
	local C = N.Cliente
	if not (co and co.wx and C and C.PosicionJugador) then return false end
	local c, px, py = C.PosicionJugador()
	if not (c and px and py) or c ~= co.c then return false end
	local dx, dy = co.wx - px, co.wy - py
	return dx * dx + dy * dy <= De.LLEGADA * De.LLEGADA
end

local SIGUIENTE = {
	pieles = "Buena caza aquí. Vamos al siguiente coto (%d de %d).",
	vacio = "Aquí ya no queda mucho. Vamos al siguiente coto (%d de %d).",
	clic = "Voy al siguiente coto (%d de %d).",
}
function De.Siguiente(motivo)
	if not (vuelta and vuelta.guiando and #vuelta.cotos > 1) then return false end
	local n = #vuelta.cotos
	local k = (vuelta.siguiente or 1) % n + 1
	N.Imprimir(format(L[SIGUIENTE[motivo] or SIGUIENTE.clic], k, n))
	apuntar(k)
	return true
end

-- El clic en la flecha (N.Viaje.OtroLugar) salta al siguiente coto mientras la vuelta guía.
local gancho, ganchoAntes
gancho = {
	disponible = function()
		local V = N.Viaje
		return vuelta ~= nil and vuelta.guiando and #vuelta.cotos > 1 and vuelta.objetivo ~= nil
			and V and V.DestinoActual and V.DestinoActual() == vuelta.objetivo or false
	end,
	ir = function() return De.Siguiente("clic") end,
}
De.Gancho = gancho
local function tomarGancho()
	local V = N.Viaje
	if type(V) ~= "table" then return end
	if V.OtroLugar ~= gancho then ganchoAntes = V.OtroLugar end
	V.OtroLugar = gancho
end
local function soltarGancho()
	local V = N.Viaje
	if type(V) == "table" and V.OtroLugar == gancho then V.OtroLugar = ganchoAntes end
	ganchoAntes = nil
end

function De.Parar(silencio)
	soltarGancho()
	if vigia then
		if vigia.Cancel then vigia:Cancel() end
		vigia = nil
	end
	if not (vuelta and vuelta.guiando) then De.Pintar() return false end
	local V = N.Viaje
	if vuelta.objetivo and V and V.DestinoActual and V.DestinoActual() == vuelta.objetivo and V.Soltar then V.Soltar() end
	vuelta.guiando, vuelta.objetivo = false, nil
	De.Pintar() -- (1.5.4: la vuelta se quita del mapa)
	if not silencio then N.Imprimir(L["Paraste la vuelta de caza."]) end
	return true
end

function De.Vigilar()
	if not (vuelta and vuelta.guiando) then return De.Parar(true) end
	local V = N.Viaje
	-- La flecha pasó a otra cosa (la guía, un clic en el mapa): la vuelta se suelta.
	if vuelta.objetivo and V and V.DestinoActual and V.DestinoActual() ~= vuelta.objetivo then
		vuelta.objetivo = nil
		De.Parar(true)
		N.Imprimir(L["La flecha ya no sigue tu vuelta de caza."])
		return
	end
	if #vuelta.cotos < 2 then return end
	local ahora = GetTime()
	if not vuelta.llegada and enElCoto() then vuelta.llegada, vuelta.ultimaPiel = ahora, ahora end
	if not vuelta.llegada then return end
	if (vuelta.pieles or 0) >= De.PIELES then return De.Siguiente("pieles") end
	if enCombate() then
		vuelta.ultimaPiel = ahora -- (cazando: el coto rinde)
	elseif ahora - (vuelta.ultimaPiel or vuelta.llegada) >= De.SIN_PIELES then
		return De.Siguiente("vacio")
	end
end

-- Desollaste algo (Alfa_Nucleo/Aprende.lua, tu hechizo de Desuello).
function De.AlDesollar()
	if not (vuelta and vuelta.guiando) then return end
	if not vuelta.llegada and enElCoto() then vuelta.llegada = GetTime() end
	if not vuelta.llegada then return end
	vuelta.pieles = (vuelta.pieles or 0) + 1
	vuelta.ultimaPiel = GetTime()
end

-- Arma la vuelta por los cotos de la zona, en un orden corto desde donde estás.
local function armarVuelta(z)
	local cotos = De.Cotos(z)
	if not cotos[1] then return nil end
	local lista = {}
	for i, co in ipairs(cotos) do
		lista[i] = { wx = co.wx or co.x * 30, wy = co.wy or co.y * 30 }
	end
	local C = N.Cliente
	local c, px, py
	if C and C.PosicionJugador then c, px, py = C.PosicionJugador() end
	if not (cotos[1].wx and c == cotos[1].c) then px, py = nil, nil end
	local orden = Ruta.Ordenar and Ruta.Ordenar(lista, px, py)
	local ordenados = {}
	for i, k in ipairs(orden or {}) do ordenados[i] = cotos[k] end
	if #ordenados ~= #cotos then ordenados = cotos end
	return { mapa = z.mapa, cotos = ordenados, siguiente = 1, guiando = true, pieles = 0, zona = z }
end

function De.Llevar(op)
	op = op or {}
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("recoleccion.desuello", function() De.Llevar(op) end)
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		return false, "combate"
	end
	local z, ped, zonas = De.Mejor()
	if not z then
		N.Imprimir(De.TextoMotivo(ped))
		return false, ped
	end
	if op.zona then
		for _, x in ipairs(zonas) do if x.mapa == op.zona then z = x end end
	elseif op.modo == "cerca" then
		z = M.Llevar.MasCerca(zonas) or z
	end
	local nueva = armarVuelta(z)
	if not nueva then
		N.Imprimir(De.TextoMotivo("nada"))
		return false, "nada"
	end
	De.Parar(true)
	vuelta = nueva
	apuntar(1)
	tomarGancho()
	vigia = N.Ticker and N.Ticker("recoleccion.desuello", 1, De.Vigilar) or nil
	if N.EmpezarRuta then pcall(N.EmpezarRuta) end
	local texto = De.Texto(z, ped, vuelta)
	local K = N.Kit
	if op.silencio then
		-- quien la pidió lo dice a su manera
	elseif K and K.Aviso then
		local acciones
		if #vuelta.cotos > 1 then acciones = { { texto = L["Parar la vuelta"], alClic = function() De.Parar() end } } end
		K.Aviso({ id = "recoleccion.desuello", titulo = format(L["A subir %s"], De.Nombre()), texto = texto, icono = "ic-recoleccion",
			tono = "acento", duracion = 12, pedido = true, acciones = acciones })
	else
		N.Imprimir(texto)
	end
	De.ultima = { zona = z, op = ped, coto = vuelta.cotos[1], cotos = vuelta.cotos, texto = texto }
	return true, z
end

---------------------------------------------------------------------------
-- 1.5.3: el aviso al cambiar de color (como el de Minería: recoleccion.avisoNuevo)
---------------------------------------------------------------------------
-- Cuánto rinde cada zona con esa habilidad (solo lo naranja y amarillo), sin tu lugar.
-- -> { [mapa] = zona }, la mejor, fuertes
local function rinde(fuertes, nivel, fac)
	local por, mejor = {}, nil
	if #fuertes == 0 then return por, nil, fuertes end
	local zonas = De.Zonas({ fuertes = fuertes, flojas = {}, nivel = nivel, faccion = fac, sinLugar = true })
	for _, z in ipairs(zonas) do por[z.mapa] = z end
	return por, zonas[1], fuertes
end

-- antes, ahora: tu Desuello de antes y de ahora; actual: la zona donde cazas.
-- -> { tipo = "gris" | "nuevo", zona (la mejor ahora), actual, min, max } | nil
function De.Cambio(antes, ahora, actual, nivel, fac)
	antes, ahora = tonumber(antes), tonumber(ahora)
	if not (antes and ahora) or ahora <= antes or ahora >= De.TOPE then return nil end
	if not datos() then return nil end
	local n0, f0 = nivelJugador()
	nivel, fac = nivel or n0, fac or f0
	-- Si lo que te da puntos (naranja y amarillo) no cambió, nada cambió: sin calcular zonas.
	local fa, fb = De.Criaturas(antes, nivel), De.Criaturas(ahora, nivel)
	local function firma(l)
		local t = 0
		for _, c in ipairs(l) do t = (t + c.id) % 1000000007 end
		return #l .. ":" .. t
	end
	if firma(fa) == firma(fb) then return nil end
	local porAntes, mejorAntes = rinde(fa, nivel, fac)
	local porAhora, mejor, fuertes = rinde(fb, nivel, fac)
	if not mejor then return nil end
	local a, b = rango(fuertes)
	local info = { zona = mejor, actual = actual, min = a, max = b }
	if actual and porAntes[actual] and not porAhora[actual] and mejor.mapa ~= actual then
		info.tipo = "gris"
	elseif mejorAntes and mejorAntes.mapa ~= mejor.mapa and mejor.mapa ~= actual then
		info.tipo = "nuevo"
	else
		return nil
	end
	return info
end

function De.Avisar(info, hab)
	local K = N.Kit
	if not (info and K and K.Aviso) then return nil end
	local Ll = M.Llevar
	local donde = Ll.NombreZona(info.zona.mapa)
	local niveles = (info.min and info.max) and (info.min == info.max and format(L["nivel %d"], info.min)
		or format(L["nivel %d–%d"], info.min, info.max)) or ""
	local texto
	if info.tipo == "gris" then
		texto = format(L["En %s ya casi nada te da puntos. Ahora te conviene %s (criaturas de %s)."], Ll.NombreZona(info.actual), donde, niveles)
	else
		texto = format(L["Ya te dan puntos criaturas nuevas. Ahora te conviene %s (criaturas de %s)."], donde, niveles)
	end
	local mapa = info.zona.mapa
	return K.Aviso({
		id = "recoleccion.desuello.color", titulo = format(L["¡%s %d!"], De.Nombre(), hab or De.Habilidad() or 0), texto = texto,
		icono = "ic-recoleccion", tono = "exito", duracion = 12, prioridad = "util",
		suceso = "recoleccion.desuello.color." .. tostring(mapa), ventana = 3600,
		acciones = { { texto = L["Llévame"], alClic = function() De.Llevar({ zona = mapa }) end } },
	})
end

local vistoHab -- tu Desuello la última vez que se miró
function De.Visto(v) vistoHab = v end -- (para el banco)
function De.AlSubir()
	if R.HabilidadesListas and not R.HabilidadesListas() then return end
	local ahora = De.Habilidad()
	local antes = vistoHab
	vistoHab = ahora
	if not (antes and ahora) or ahora <= antes or ahora >= De.TOPE then return end
	if N.Get(R.ID, "avisoNuevo") == false or enCombate() then return end
	-- 1.5.5: si los datos de Alfa no están cargados, se cargan ahora (ya fuera de combate:
	-- SKILL_LINES_CHANGED llega aquí por N.FueraDeCombate), sin los índices que nadie pidió.
	-- Mientras entras al juego, no: se espera y se vuelve a mirar con la misma habilidad de antes.
	local Ll = M.Llevar
	if not (Ll and Ll.DatosListos and Ll.DatosListos()) then
		if N.Entrando and N.Entrando() then
			vistoHab = antes
			N.Una("recoleccion.desuello.color", De.ESPERA_ENTRADA, function() N.FueraDeCombate("recoleccion.desuello.color", De.AlSubir) end)
			return
		end
		if not (Ll and Ll.PrepararDatos and Ll.PrepararDatos(true)) then return end
	end
	local actual = (vuelta and vuelta.guiando and vuelta.mapa) or R.PosicionJugador()
	local info = De.Cambio(antes, ahora, actual)
	if info then De.Avisar(info, ahora) end
	return info
end

N.Evento("SKILL_LINES_CHANGED", function()
	N.Una("recoleccion.desuello.color", 0.8, function() N.FueraDeCombate("recoleccion.desuello.color", De.AlSubir) end)
end)
N.AlConectar(function() N.Una("recoleccion.desuello.color", 5, function() vistoHab = De.Habilidad() end) end)
-- 1.5.4: con otro estilo, la vuelta del mapa toma su color
if N.Kit and N.Kit.AlCambiarEstilo then N.Kit.AlCambiarEstilo(function() if vuelta and vuelta.guiando then De.Pintar() end end) end
if N.Aprende and N.Aprende.AlDesollar then N.Aprende.AlDesollar(function() De.AlDesollar() end) end

-- Las opciones para elegir (como Llevar.lua Ll.Opciones): cerca, recomendado y otras.
function De.Opciones()
	local z, _, zonas = De.Mejor()
	if not z then return {} end
	local Ll = M.Llevar
	local out, puestas = {}, {}
	local function poner(modo, x, titulo, icono)
		if not x or puestas[x.mapa] then return end
		puestas[x.mapa] = true
		local partes = { Ll.NombreZona(x.mapa) }
		if x.min and x.max then partes[#partes + 1] = format(L["nivel %d–%d"], x.min, x.max) end
		partes[#partes + 1] = format(L["%d lugares"], x.puntos or 0)
		local v = Ll.Viaje(x)
		out[#out + 1] = { modo = modo, zona = x.mapa, titulo = titulo, icono = icono, z = x,
			texto = table.concat(partes, " · ") .. (v and (" · " .. v.texto) or ""), lejos = v and v.lejos or false }
	end
	local cerca = Ll.MasCerca(zonas)
	poner("cerca", cerca, (cerca and cerca.mapa == z.mapa) and L["Cerca de ti y recomendado"] or L["Cerca de ti"], "ic-huella")
	poner("recomendado", z, L["El lugar recomendado"], "ic-exito")
	for i = 2, #zonas do
		if #out >= 4 then break end
		poner("zona", zonas[i], L["Otra zona"], "ic-mapa")
	end
	return out
end

function De.Elegir(dueno)
	local K = N.Kit
	if InCombatLockdown and InCombatLockdown() then return De.Llevar() end
	local opciones = De.Opciones()
	if #opciones <= 1 or not (dueno and K and K.Menu) then return De.Llevar() end
	local items = {}
	for i, o in ipairs(opciones) do items[i] = { valor = i, icono = o.icono, texto = o.titulo .. ": " .. o.texto } end
	K.Menu(dueno, items, nil, function(i)
		local o = opciones[i]
		if o then De.Llevar({ zona = o.zona }) end
	end, 420)
	return true, "menu"
end

AlfaRecoleccion = type(rawget(_G, "AlfaRecoleccion")) == "table" and rawget(_G, "AlfaRecoleccion") or {}
AlfaRecoleccion.SubirDesuello = function(dueno) if dueno then return De.Elegir(dueno) end return De.Llevar() end
AlfaRecoleccion.PuedesDesuello = function() return De.Puedes() end
AlfaRecoleccion.PararDesuello = function() return De.Parar() end -- 1.5.3
