-- Alfa - Rutas: sigue una misión y haz las de al lado (1.9.5, punto 2). toxic3000 / La Jauría. GPL-3.0.
--
-- La misión que eliges es lo único que enseña el recuadro (Seguida.lua): ibas, matabas lo suyo y volvías otro día al mismo
-- campamento por otra que ya llevabas. Ahora, estando ahí, la línea de abajo dice lo que tus otras misiones piden en ese
-- mismo lugar, con su cuenta al día: «Aquí también: Colmillo de raptor 3/8». Se va al completarlo o al alejarte. La
-- misión que sigues no cambia: «Llévame» solo pone la flecha en lo de al lado, y al acabarlo la flecha regresa sola.
--
-- «El mismo lugar» = a Al.CERCA yardas o menos de donde se hace la que sigues. Eso se busca una vez, en el fondo y por
-- pedazos (los lugares de lo que te falta: AlfaGuia, P.PuntosAbiertos), cuando cambia tu registro o la que sigues; al
-- caminar solo se mide a qué distancia te queda lo ya encontrado. No se ofrece lo de élite si vas sin grupo, ni donde ya
-- caíste seguido (Muertes.lua), ni la que sacaste de tu ruta.
--
--   M.AlLado.Lista() -> { { mision, parte, nombre, cur, max, mapa, x, y, yardas }, ... }   lo que tienes al lado ahora
--       (lo lee AlfaGuia.Cerca, «Mientras estás aquí», y la línea del recuadro: Lineas.lua, clase «alLado»)
--   M.AlLado.Buscar()                buscarlo otra vez (se junta; nunca en la pelea)
--   Se cuenta en N.Uso, «recuadro»: alLadoOfrecida (por misión seguida), alLadoTomada (el clic) y alLadoAvance (misiones
--   que avanzaron mientras se veía).

local ADDON, M = ...
local L, N = M.L, M.N
local G, P = M.Guia, M.GuiaP
local Al = {}
M.AlLado = Al

local type, ipairs, pairs, next, tonumber, tostring, floor, format, concat, sort = type, ipairs, pairs, next, tonumber, tostring, math.floor, string.format, table.concat, table.sort

Al.CERCA = 150    -- yardas: de donde se hace la tuya a lo de al lado, y de ti a eso
Al.SALE = 200     -- yardas: ya a la vista, se va al pasar de aquí (no parpadea en la orilla)
Al.TOPE = 2       -- cosas que caben en la línea; las demás, «y 2 más»
Al.CADA = 2       -- segundos entre una mirada y otra, solo si hay algo al lado

local function Cp() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function solo() return not N.SiJuego(rawget(_G, "IsInGroup")) end

local hallado          -- { de = la que sigues, firma, piezas = { { mision, parte, puntos } } }
local dentro = {}      -- "mision:parte" -> true: a la vista ahora
local visto = ""       -- lo último que se pintó
local avances = {}     -- lo que llevaba cada una al empezar a verse, y las ya contadas
local flecha           -- { t = el destino que puso «Llévame», clave }

local function contar(clave) if M.Rastreador and M.Rastreador.Uso then M.Rastreador.Uso(clave) end end

-- La que sigues, si es lo que se ve y todavía se está haciendo (lista, ya vas a entregarla).
local function seguida()
	local q = M.Seguida and M.Seguida.Actual()
	local a = q and G.Actual()
	if not (a and M.Seguida.Antes(a.id) ~= a.id) or Cp().ListaParaEntregar(q) then return nil end
	return q
end

-- Lo que falta de una misión: { parte, ... } (sin cuentas todavía: nil)
local function faltan(q)
	local out = {}
	for k, o in ipairs(Cp().ObjetivosMision(q) or {}) do if not o.finished then out[#out + 1] = k end end
	return out
end

local function vale(q, de)
	if q == de or Cp().ListaParaEntregar(q) or (Cp().MisionFallida and Cp().MisionFallida(q)) then return false end
	if G.MisionOmitida(q) or M.Muertes.Evitar(q) then return false end
	return not (solo() and P.Grupo(q))
end

-- Qué hay que buscar, en texto: si no cambia, lo hallado sirve.
local function firmaDe(de)
	local t = { de, concat(faltan(de), ","), solo() and "s" or "g", M.Muertes.Revision() }
	for _, q in ipairs(Cp().MisionesDelDiario() or {}) do
		if vale(q, de) then t[#t + 1] = q .. ":" .. concat(faltan(q), ",") end
	end
	return concat(t, "|")
end

-- Los lugares de una parte: los de los datos o, si no los traen (las de Forever), la marca que da el juego.
local function puntosDe(q, k)
	local o = { tipo = "hacer", mision = q, partes = k and { k } or nil }
	local l = P.PuntosAbiertos(o)
	if l and l[1] then return l end
	local p = P.DelJuego(o)
	return p and p.c and { p } or nil
end

local function celda(v) return floor(v / Al.CERCA) end

function Al.Armar(ceder, de)
	local mapa = {} -- "continente:celda:celda" -> puntos de la que sigues
	for _, p in ipairs(puntosDe(de) or {}) do
		local c = p.c .. ":" .. celda(p.wx) .. ":" .. celda(p.wy)
		mapa[c] = mapa[c] or {}
		mapa[c][#mapa[c] + 1] = p
	end
	ceder()
	local function junto(p)
		for i = -1, 1 do for j = -1, 1 do
			for _, m in ipairs(mapa[p.c .. ":" .. celda(p.wx) + i .. ":" .. celda(p.wy) + j] or {}) do
				if (m.wx - p.wx) ^ 2 + (m.wy - p.wy) ^ 2 <= Al.CERCA ^ 2 then return true end
			end
		end end
		return false
	end
	local piezas = {}
	if next(mapa) == nil then return piezas end
	for _, q in ipairs(Cp().MisionesDelDiario() or {}) do
		for _, k in ipairs(vale(q, de) and faltan(q) or {}) do
			local cerca, n = {}, 0
			for _, p in ipairs(puntosDe(q, k) or {}) do
				if not p.vende and junto(p) then cerca[#cerca + 1] = p end
				n = n + 1
				if n % 40 == 0 then ceder() end
			end
			if cerca[1] then piezas[#piezas + 1] = { mision = q, parte = k, puntos = cerca, juego = cerca[1].juego } end
			ceder()
		end
	end
	return piezas
end

local function llano(t) return type(t) == "string" and not N.Secreto(t) and t ~= "" and t or nil end

function Al.Lista()
	local out = {}
	local de = hallado and seguida()
	if not de or de ~= hallado.de then return out end
	local c, x, y = P.Aqui()
	if not c then return out end
	local delJuego = {} -- (de esas el juego da una marca para toda la misión: basta con lo primero que falta)
	for _, z in ipairs(hallado.piezas) do
		local o = Cp().EnMision(z.mision) and not Cp().ListaParaEntregar(z.mision) and (Cp().ObjetivosMision(z.mision) or {})[z.parte]
		if o and not o.finished and not (z.juego and delJuego[z.mision]) then
			local mejor, dm
			for _, p in ipairs(z.puntos) do
				local d = P.Dist(c, x, y, p)
				if d and (not dm or d < dm) then mejor, dm = p, d end
			end
			if dm and dm <= (dentro[z.mision .. ":" .. z.parte] and Al.SALE or Al.CERCA) then
				local nombre = llano(Cp().EtiquetaObjetivo(o.text)) or M.TituloMision(z.mision)
				delJuego[z.mision] = true
				out[#out + 1] = { mision = z.mision, parte = z.parte, nombre = nombre, cur = M.num(o.numFulfilled, 0), max = M.num(o.numRequired, 1),
					punto = mejor, yardas = dm }
			end
		end
	end
	sort(out, function(a, b)
		if a.yardas ~= b.yardas then return a.yardas < b.yardas end
		return a.mision < b.mision
	end)
	for _, e in ipairs(out) do e.mapa, e.x, e.y = P.EnMapa(e.punto) end
	return out
end

function Al.Texto(e) return e.max > 1 and format("%s %d/%d", e.nombre, e.cur, e.max) or e.nombre end

---------------------------------------------------------------------------
-- La línea del recuadro
---------------------------------------------------------------------------
local function llevame(e)
	contar("alLadoTomada")
	local t = e.mapa and N.Viaje.Destino(e.mapa, e.x, e.y, e.nombre)
	flecha = t and { t = t, clave = e.mision .. ":" .. e.parte } or nil
end

M.Lineas.Fuente("alLado", function()
	if N.Ajuste("behavior.whileHere") == false then return nil end
	local l = Al.Lista()
	if not l[1] then return nil end
	local dice, de, ya = {}, {}, {}
	for i, e in ipairs(l) do
		if i <= Al.TOPE then dice[i] = Al.Texto(e) end
		if not ya[e.mision] then ya[e.mision] = true de[#de + 1] = M.Citar(M.TituloMision(e.mision)) end
	end
	local titulo = format(L["Aquí también: %s"], concat(dice, "  \194\183  "))
	if #l > Al.TOPE then titulo = titulo .. "  \194\183  " .. format(L["y %d más"], #l - Al.TOPE) end
	return { tono = "acento", icono = "ic-misiones", clave = "alLado:" .. hallado.de, titulo = titulo,
		texto = format(L["Lo piden otras misiones que llevas: %s."], concat(de, ", ")),
		uno = l[1].mapa and { L["Llévame"], function() llevame(l[1]) end } or nil }
end)

-- Cada Al.CADA s, solo con algo al lado: ¿cambió lo que se ve? (y lo que avanzó mientras se veía)
local function mirar()
	if enCombate() then return end
	local l, t = Al.Lista(), {}
	dentro = {}
	for i, e in ipairs(l) do
		local k = e.mision .. ":" .. e.parte
		dentro[k] = true
		t[i] = k .. ":" .. e.cur
	end
	if flecha and not dentro[flecha.clave] then
		if N.Viaje.DestinoActual() == flecha.t then N.Viaje.Soltar() end
		flecha = nil
	end
	local clase = M.Lineas.Ahora()
	if clase == "alLado" then
		if not avances.dicho then avances.dicho = true contar("alLadoOfrecida") end
		for _, e in ipairs(l) do
			local k = e.mision .. ":" .. e.parte
			avances[k] = avances[k] or e.cur
		end
	end
	local s = concat(t, "|")
	if s ~= visto then
		visto = s
		if M.Rastreador.Luego then M.Rastreador.Luego() end
	end
end
Al.Mirar = mirar

-- ¿Avanzó una de las que se enseñaron? (cada misión, una vez por misión seguida; también si con eso quedó lista)
local function anotarAvance()
	local si = {}
	for k, antes in pairs(avances) do
		local q, parte = tostring(k):match("^(%d+):(%d+)$")
		q = tonumber(q)
		local o = q and not avances["m" .. q] and Cp().EnMision(q) and (Cp().ObjetivosMision(q) or {})[tonumber(parte)]
		if o and M.num(o.numFulfilled, 0) > antes then si[q] = true end
	end
	for q in pairs(si) do
		avances["m" .. q] = true
		contar("alLadoAvance")
		M.Personaje().alLadoAvanzo = (M.Personaje().alLadoAvanzo or 0) + 1
	end
end

local function guardar(de, firma, piezas)
	hallado = { de = de, firma = firma, piezas = piezas }
	if avances.de ~= de then avances = { de = de } end
	if piezas[1] then N.Cada("rutas.alLado", Al.CADA, mirar) else N.Quitar("rutas.alLado") end
	mirar()
end
local function nada()
	if not hallado then return end
	hallado = nil
	N.Quitar("rutas.alLado")
	mirar()
end

local function buscar()
	local de = seguida()
	if not (de and P.AD()) then return nada() end
	local f = firmaDe(de)
	if hallado and hallado.de == de and hallado.firma == f then return end
	M.Tareas.Lanzar("guia:alLado", function(ceder) return Al.Armar(ceder, de) end, function(piezas)
		if piezas and seguida() == de then guardar(de, f, piezas) end
	end)
end
function Al.Buscar() N.UnaSiNo("rutas.alLado.buscar", 0.5, buscar, { fueraDeCombate = true }) end

for _, msg in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_DATOS_LISTOS" }) do N.Escuchar(msg, Al.Buscar) end
M.AlDiario("alLado", function()
	if M.Seguida and M.Seguida.Actual() then
		anotarAvance()
		Al.Buscar()
	elseif hallado then nada() end
end)
N.Evento("GROUP_ROSTER_UPDATE", function() if hallado then Al.Buscar() end end)

if N.PorProbar then
	N.PorProbar({ id = "rutas.alLado", modulo = "rutas", orden = 15, solo = true, version = "1.9.5", titulo = L["Lo que piden tus otras misiones ahí mismo"],
		paso = L["Sigue una misión en un lugar donde lleves otra: la línea del recuadro dice «Aquí también» con su cuenta."],
		hecho = function()
			local n = M.Personaje().alLadoAvanzo
			if n then return "si", M.Plural(n, L["Avanzó %d misión."], L["Avanzaron %d misiones."]) end
		end })
end

function Al.Olvidar() nada() dentro, visto, avances, flecha = {}, "", {}, nil end -- (el banco)
