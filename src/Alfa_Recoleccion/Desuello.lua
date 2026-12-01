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

local function nivelJugador()
	local C = N.Cliente
	local p = C and C.Jugador and C.Jugador() or {}
	return tonumber(p.level) or 1, (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
end

-- Las criaturas que te dan puntos: fuertes (naranja y amarillo) y flojas (verde).
function De.Criaturas(hab, nivel)
	local fuertes, flojas = {}, {}
	hab = tonumber(hab)
	local AD = hab and datos()
	if not (AD and AD.Desollables) then return fuertes, flojas end
	nivel = tonumber(nivel) or nivelJugador()
	for _, c in ipairs(AD.Desollables()) do
		if (c.rango or 0) == 0 and c.nivelMin <= nivel + De.SOBRE_TI then
			local color = De.Color(c.nivelMax, hab)
			if color == "naranja" or color == "amarillo" then fuertes[#fuertes + 1] = c
			elseif color == "verde" then flojas[#flojas + 1] = c end
		end
	end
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
	if not actual or not pos then
		local m, _, _, c, wx, wy = R.PosicionJugador()
		actual = actual or m
		if not pos and c and wx then pos = { c, wx, wy } end
	end
	local por = {}
	local function sumar(lista, peso)
		for _, cr in ipairs(lista or {}) do
			local ok, lugares = pcall(AD.Lugares, cr.id)
			for _, l in ipairs(ok and type(lugares) == "table" and lugares or {}) do
				local mapa = l.map
				if mapa and Ll.ZONAS[mapa] and type(l.x) == "number" and type(l.y) == "number" then
					local z = por[mapa]
					if not z then z = { mapa = mapa, puntos = 0, efectivo = 0, pts = {}, criaturas = {}, vistas = {} } por[mapa] = z end
					z.puntos = z.puntos + 1
					z.efectivo = z.efectivo + peso
					z.pts[#z.pts + 1] = { x = l.x, y = l.y, c = l.c, wx = l.wx, wy = l.wy, peso = peso }
					if not z.vistas[cr.id] then z.vistas[cr.id] = true z.criaturas[#z.criaturas + 1] = cr end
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

-- El coto: el lugar de la zona con más criaturas cerca (en yardas del mundo;
-- sin ellas, en el mapa). Una vez por zona elegida.
function De.Coto(z)
	if not (z and z.pts and z.pts[1]) then return nil end
	if z.coto then return z.coto end
	local pts, r2 = z.pts, De.COTO * De.COTO
	local mejor, cuenta
	for i = 1, #pts do
		local a, n = pts[i], 0
		for j = 1, #pts do
			local b = pts[j]
			local dd
			if a.wx and b.wx and a.c == b.c then
				local dx, dy = a.wx - b.wx, a.wy - b.wy
				dd = dx * dx + dy * dy
			else
				-- (sin el mundo: 1 punto del mapa ~ 30 yd en una zona típica)
				local dx, dy = (a.x - b.x) * 30, (a.y - b.y) * 30
				dd = dx * dx + dy * dy
			end
			if dd <= r2 then n = n + (b.peso or 1) end
		end
		if not cuenta or n > cuenta then mejor, cuenta = a, n end
	end
	z.coto = { x = mejor.x, y = mejor.y, n = floor(cuenta + 0.5) }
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

-- Hasta 3 nombres de las criaturas de la zona (los del juego, si ya los sabe).
local function nombres(z, cuantos)
	local AD = rawget(_G, "AlfaDatos")
	local out = {}
	if not (z and z.criaturas and AD and type(AD.Nombre) == "function") then return "" end
	for _, cr in ipairs(z.criaturas) do
		if #out >= cuantos then break end
		local ok, n = pcall(AD.Nombre, "pnj", cr.id)
		if ok and type(n) == "string" and n ~= "" then out[#out + 1] = n end
	end
	return table.concat(out, ", ")
end

function De.Texto(z, op)
	local a, b = rango(op.fuertes)
	local partes = {}
	if a and b then
		partes[1] = a == b and format(L["Con Desuello %d te dan puntos las criaturas de nivel %d."], op.habilidad, a)
			or format(L["Con Desuello %d te dan puntos las criaturas de nivel %d a %d."], op.habilidad, a, b)
	end
	local n = nombres(z, 3)
	if n ~= "" then partes[#partes + 1] = format(L["Aquí: %s."], n) end
	partes[#partes + 1] = M.Llevar.Motivo(z, op) or ""
	local coto = De.Coto(z)
	if coto and coto.n > 1 then partes[#partes + 1] = format(L["La flecha va donde hay %d juntas."], coto.n) end
	return table.concat(partes, " ")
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
	local coto = De.Coto(z)
	if not coto then
		N.Imprimir(De.TextoMotivo("nada"))
		return false, "nada"
	end
	Ruta.LlevarA(z.mapa, coto.x / 100, coto.y / 100, format(L["Bestias para desollar en %s"], M.Llevar.NombreZona(z.mapa)))
	if N.EmpezarRuta then pcall(N.EmpezarRuta) end
	local texto = De.Texto(z, ped)
	local K = N.Kit
	if op.silencio then
		-- quien la pidió lo dice a su manera
	elseif K and K.Aviso then
		K.Aviso({ id = "recoleccion.desuello", titulo = format(L["A subir %s"], De.Nombre()), texto = texto, icono = "ic-recoleccion",
			tono = "acento", duracion = 12, pedido = true })
	else
		N.Imprimir(texto)
	end
	De.ultima = { zona = z, op = ped, coto = coto, texto = texto }
	return true, z
end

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
