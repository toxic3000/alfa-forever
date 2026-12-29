-- Alfa - Mundo: tus misiones en el mapa y el minimapa (1.5.0, oleada 3, B7).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Las tres capas de misiones de N.Pines, con los ajustes de siempre (todas
-- apagadas de fábrica; sus interruptores están en Capas.lua):
--   quests.objectives  dónde se hace lo que pide cada misión de tu registro:
--                      a quién matar, quién suelta lo que juntas, qué usar y
--                      quién lo vende (qol.mapObjectives; en el minimapa,
--                      qol.minimapObjectives)
--   quests.turnin      a quién entregar lo que ya terminaste (qol.turnInMarkers)
--   quests.available   quién te da misiones que puedes tomar ya, en tu zona y en
--                      la que miras en el mapa (qol.availableQuests), sin las
--                      grises salvo qol.lowLevelQuests, y hasta tu nivel más
--                      qol.questLevelWindow
-- El aspecto: qol.objectiveSpots «groups» junta tres o más puntos cercanos de
-- un objetivo en una mancha suave con una sola marca al centro, «icons» deja
-- cada punto con su marca y «areas» solo la mancha (los vendedores siempre
-- marca); la mancha lleva qol.objectiveAreaAlpha y todo crece con
-- qol.questMarkerSize. Con una guía de Alfa, lo de su paso vivo sale más
-- grande y con aro (qol.guideHighlight) y, con qol.guideDim, lo demás tenue.
--
-- Escrito de cero con los datos de Alfa (AlfaDatos: Mision, Fuentes, Lugares,
-- DaMisiones, Elegible) y tu registro del juego (N.Cliente); nunca el Codex.
-- Costo: se arma solo con una capa prendida, al cambiar tu registro
-- (N.AlDiario), tu zona o tu nivel, nunca en combate ni los primeros segundos
-- al entrar; las disponibles se buscan por lotes y quedan por mapa. Cambiar
-- de paso o un ajuste de aspecto solo vuelve a vestir los pines.
--
--   MM.Armar()               vuelve a juntar todo (el banco; se hace solo)
--   MM.Disponibles(mapa, fn) busca las disponibles de ese mapa (fn al terminar)
--   MM.Estado() -> { objetivos, entregas, disponibles = { [mapa] = n } }
--   MM.TieneLugar(q)  MM.PinesMision(q)   (1.7.9, mejora 47: «Ver en el mapa» una sola misión)
--
-- 1.7.9 (mejora 40): una sola capa para quien te da misiones. Las disponibles ya no arman su
-- propio índice (antes: todos los que dan misiones, por lotes, por mapa): salen del índice de
-- MisionesColor.lua (Mc2.Lista, el que ya sabía las misiones aprendidas de Forever) y cada pin
-- lleva el color de la más difícil que da (verde, amarillo, naranja, rojo; gris con «grises»),
-- salvo mundo.misionesColor = false (entonces, el color de siempre). «Misiones por color» ya
-- no es otra capa. De fábrica, prendida (como lo estaba «Misiones por color»); la migración
-- 15 (Capas.lua) la deja prendida si tenías cualquiera de las dos.

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pairs, ipairs, pcall, tonumber, tostring, rawget = type, pairs, ipairs, pcall, tonumber, tostring, rawget
local format, sqrt, min, max, sort = string.format, math.sqrt, math.min, math.max, table.sort

local MM = {}
M.MisionesMapa = MM

---------------------------------------------------------------------------
-- Los ajustes (los de siempre, con sus valores de fábrica)
---------------------------------------------------------------------------
do
	local FABRICA = {
		availableQuests = true, turnInMarkers = false, mapObjectives = false, minimapObjectives = false,
		lowLevelQuests = false, questLevelWindow = 5, objectiveSpots = "groups", objectiveAreaAlpha = 0.6,
		questMarkerSize = 1, guideHighlight = true, guideDim = false,
	}
	local faltan
	for k, v in pairs(FABRICA) do
		if N.AjusteDeFabrica("qol." .. k) == nil then
			faltan = faltan or {}
			faltan[k] = v
		end
	end
	if faltan then N.Fabrica("qol", faltan) end
end

local CAPA = { objetivos = "quests.objectives", entregas = "quests.turnin", disponibles = "quests.available" }
MM.CAPA = CAPA

-- El aspecto de cada marca: glifo del mapa, color del Kit, tamaño en el mapa y
-- en el minimapa, prioridad y rango (qué glifo gana si un punto junta varias).
local ESTILO = {
	matar = { icono = "map:kill", color = "danger", tam = 16, mini = 14, prio = 2, rango = 5 },
	juntar = { icono = "map:loot", color = "item", tam = 16, mini = 14, prio = 2, rango = 4 },
	usar = { icono = "map:use", color = "place", tam = 16, mini = 14, prio = 2, rango = 3 },
	vende = { icono = "map:vendor", color = "item", tam = 16, mini = 14, prio = 2, rango = 1, sinMancha = true },
	entrega = { icono = "map:quest-turnin", color = "quest", tam = 18, mini = 16, prio = 3 },
	disponible = { icono = "map:quest-available", color = "quest", tam = 16, mini = 14, prio = 1 },
}
local ENFOQUE, ENFOQUE_PRIO, TENUE = 1.35, 2, 0.45
local JUNTOS = 150          -- yardas: puntos de un objetivo más cerca que esto van en un grupo
local GRUPO = 3             -- puntos para que un grupo sea mancha
local TOPE_PUNTOS = 60      -- puntos por objetivo (los más cercanos a ti)
local TOPE_ENTREGA = 6
local ESPERA_ENTRAR = 6
local TIPO = { [1] = "matar", [2] = "juntar", [3] = "usar" }
local CLASE = { [1] = "monster", [2] = "item", [3] = "object" }

local function AD()
	local d = rawget(_G, "AlfaDatos")
	return type(d) == "table" and d or nil
end
local function Cl() return N.Cliente or {} end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end
local function ajuste(k) return N.Ajuste("qol." .. k) end
local function numAjuste(k, fab, lo, hi)
	local v = tonumber(ajuste(k)) or fab
	return max(lo, min(hi, v))
end

local function rgb(nombre)
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, nombre)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 1, 1, 1
end

-- ¿El motor sigue con su base de misiones? (el armado viejo): entonces calla.
local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("QuestDB") and true or false
end

-- Qué capas se ven y dónde.
local function donde(capa)
	local mini = ajuste("minimapObjectives") and true or false
	local mundo
	if capa == CAPA.disponibles then mundo = ajuste("availableQuests")
	elseif capa == CAPA.entregas then mundo = ajuste("turnInMarkers")
	else return ajuste("mapObjectives") and true or false, mini end
	mundo = mundo and true or false
	return mundo, mini and mundo
end
local function algunaPrendida()
	if hayMotor() or ajuste("questDB") == false then return false end
	for _, c in pairs(CAPA) do
		local m, n = donde(c)
		if m or n then return true end
	end
	return false
end
MM.Prendida = algunaPrendida

---------------------------------------------------------------------------
-- Las misiones del paso vivo de la guía (para resaltar o atenuar)
---------------------------------------------------------------------------
local delPaso, hayPaso = {}, false
local function leerPaso()
	for k in pairs(delPaso) do delPaso[k] = nil end
	hayPaso = false
	local G = N.Guia
	local _, paso = llamar(G and G.PasoVivo)
	if type(paso) ~= "table" then return end
	hayPaso = true
	for _, o in ipairs(type(paso.objetivos) == "table" and paso.objetivos or {}) do
		local q = type(o) == "table" and tonumber(o.mision)
		if q then delPaso[q] = true end
	end
end
MM._delPaso = delPaso

---------------------------------------------------------------------------
-- Lo que se junta: marcas base (sin vestir)
---------------------------------------------------------------------------
-- marca = { estilo, map, x, y, c, wx, wy, qs = { q, ... }, nombre, lineas = { texto, ... },
--           mancha = { tam, mini } | nil, soloMancha }
local objetivos, entregas = {}, {}
local disponibles = {}      -- mapa -> { marca, ... }
local buscando = {}         -- mapa -> { oyentes } mientras se busca
local vistoEnMapa           -- el último mapa de zona abierto en el mapa del juego
local listo = false         -- pasaron los primeros segundos

local function yo()
	local c, wx, wy = llamar(Cl().PosicionJugador)
	return c, tonumber(wx), tonumber(wy)
end

local function titulo(q)
	local t = llamar(Cl().TituloMision, q)
	if type(t) == "string" and t ~= "" then return t end
	return format(L["Misión n.º %d"], q)
end

local function nombreDe(ref)
	local d = AD()
	if not (d and d.Nombre) then return nil end
	return llamar(d.Nombre, ref > 0 and "pnj" or "objeto_mundo", ref > 0 and ref or -ref)
end

-- Los puntos de un PNJ (> 0) u objeto del mundo (< 0) en tu continente, los
-- más cercanos primero, con tope.
local function puntos(d, ref, c, wx, wy, tope)
	local l = llamar(d.Lugares, ref)
	if type(l) ~= "table" or #l == 0 then return nil end
	local out = {}
	for _, p in ipairs(l) do
		if p.map and p.x and p.y and (not c or not p.c or p.c == c) then out[#out + 1] = p end
	end
	if #out > tope and wx and wy then
		local dist = {}
		for _, p in ipairs(out) do
			local a, b = (p.wx or 0) - wx, (p.wy or 0) - wy
			dist[p] = a * a + b * b
		end
		sort(out, function(a, b) return dist[a] < dist[b] end)
	end
	for i = #out, tope + 1, -1 do out[i] = nil end
	return out
end

-- Junta los puntos de un objetivo en grupos (por cercanía, en yardas).
local function agrupar(lista)
	local grupos = {}
	for _, p in ipairs(lista) do
		local puesto
		if p.wx and p.wy then
			for _, g in ipairs(grupos) do
				local a, b = g.wx - p.wx, g.wy - p.wy
				if a * a + b * b < JUNTOS * JUNTOS then puesto = g break end
			end
		end
		if puesto then
			local n = #puesto.p + 1
			puesto.p[n] = p
			puesto.wx = puesto.wx + (p.wx - puesto.wx) / n
			puesto.wy = puesto.wy + (p.wy - puesto.wy) / n
		else
			grupos[#grupos + 1] = { p = { p }, wx = p.wx or 0, wy = p.wy or 0 }
		end
	end
	return grupos
end

-- La marca al centro de un grupo: el punto del grupo más cerca de su centro
-- (así cae en un mapa y en un lugar que existe).
local function centro(g)
	local mejor, md
	for _, p in ipairs(g.p) do
		local a, b = (p.wx or 0) - g.wx, (p.wy or 0) - g.wy
		local d2 = a * a + b * b
		if not md or d2 < md then mejor, md = p, d2 end
	end
	local ancho = 0
	for _, p in ipairs(g.p) do
		local a, b = (p.wx or 0) - g.wx, (p.wy or 0) - g.wy
		local d = sqrt(a * a + b * b)
		if d > ancho then ancho = d end
	end
	return mejor, ancho
end

local function nuevaMarca(lista, estilo, p, q, nombre, linea)
	local m = { estilo = estilo, map = p.map, x = p.x, y = p.y, c = p.c, wx = p.wx, wy = p.wy, qs = { q }, nombre = nombre, lineas = { linea } }
	lista[#lista + 1] = m
	return m
end

-- Pone los puntos de una cosa que pide una misión, según qol.objectiveSpots.
local function ponerPuntos(lista, estilo, pts, q, nombre, linea)
	local modo = ajuste("objectiveSpots")
	if modo ~= "icons" and modo ~= "areas" then modo = "groups" end
	if modo == "icons" or ESTILO[estilo].sinMancha then
		for _, p in ipairs(pts) do nuevaMarca(lista, estilo, p, q, nombre, linea) end
		return
	end
	for _, g in ipairs(agrupar(pts)) do
		if #g.p >= GRUPO or modo == "areas" then
			local p, ancho = centro(g)
			local m = nuevaMarca(lista, estilo, p, q, nombre, linea)
			m.mancha = { tam = max(28, min(110, 24 + ancho * 0.25)), mini = max(18, min(70, ancho * 0.7)) }
			m.soloMancha = modo == "areas"
		else
			for _, p in ipairs(g.p) do nuevaMarca(lista, estilo, p, q, nombre, linea) end
		end
	end
end

-- La k-ésima de esa clase en la lista del juego (los datos y el juego van en
-- el mismo orden dentro de cada clase).
local function delJuego(juego, clase, k)
	local n = 0
	for _, o in ipairs(juego) do
		if o.type == clase then
			n = n + 1
			if n == k then return o end
		end
	end
	return nil
end

local function textoObjetivo(o, nombre, cuantos)
	if o then
		local e = llamar(Cl().EtiquetaObjetivo, o.text)
		if type(e) ~= "string" or e == "" then e = nombre or "" end
		return format("%s %d/%d", e, o.numFulfilled or 0, o.numRequired or cuantos or 1)
	end
	return nombre or ""
end

-- Lo de una misión de tu registro: a quién entregar (lista) o dónde se hace lo que pide (si no),
-- en `entregas` y `objetivos`. (1.7.9, mejora 47: también para «Ver en el mapa» una sola misión)
local function deMision(d, q, c, wx, wy, objetivos, entregas, quiereObj, quiereEnt)
	local m = llamar(d.Mision, q)
	local tit = titulo(q)
	local lista = llamar(Cl().ListaParaEntregar, q) and true or false
	if lista and quiereEnt and type(m) == "table" and m.fin then
		local pts = puntos(d, m.fin, c, wx, wy, TOPE_ENTREGA)
		for _, p in ipairs(pts or {}) do
			nuevaMarca(entregas, "entrega", p, q, nombreDe(m.fin), format(L["Entregar: «%s»"], tit))
		end
	elseif not lista and quiereObj and type(m) == "table" and type(m.objetivos) == "table" then
		local juego = llamar(Cl().ObjetivosMision, q)
		juego = type(juego) == "table" and juego or {}
		local ob, cuenta = m.objetivos, {}
		for i = 1, #ob - 2, 3 do
			local t, id, n = ob[i], tonumber(ob[i + 1]), tonumber(ob[i + 2]) or 1
			local estilo = TIPO[t]
			if estilo and id and id ~= 0 then
				cuenta[t] = (cuenta[t] or 0) + 1
				local o = delJuego(juego, CLASE[t], cuenta[t])
				if not (o and o.finished) then
					local cabeza = tit
					if t == 1 then
						local nombre = nombreDe(id)
						local pts = puntos(d, id, c, wx, wy, TOPE_PUNTOS)
						if pts then ponerPuntos(objetivos, "matar", pts, q, nombre, cabeza .. ": " .. textoObjetivo(o, nombre, n)) end
					elseif t == 2 then
						local nombre = llamar(Cl().NombreObjeto, id)
						local linea = cabeza .. ": " .. textoObjetivo(o, nombre, n)
						local f = llamar(d.Fuentes, id)
						if type(f) == "table" then
							for _, s in ipairs(f.pnj or {}) do
								local pts = s.id and (s.pct or 0) > 0 and puntos(d, s.id, c, wx, wy, TOPE_PUNTOS)
								if pts then ponerPuntos(objetivos, "juntar", pts, q, nombreDe(s.id), linea) end
							end
							for _, s in ipairs(f.obj or {}) do
								local ref = s.id and -(s.id < 0 and -s.id or s.id)
								local pts = ref and puntos(d, ref, c, wx, wy, TOPE_PUNTOS)
								if pts then ponerPuntos(objetivos, "usar", pts, q, nombreDe(ref), linea) end
							end
							for _, v in ipairs(f.vende or {}) do
								local ref = type(v) == "table" and v.id or v
								local pts = tonumber(ref) and puntos(d, tonumber(ref), c, wx, wy, 4)
								if pts then ponerPuntos(objetivos, "vende", pts, q, nombreDe(tonumber(ref)), linea) end
							end
						end
					else
						local ref = id < 0 and id or -id
						local nombre = nombreDe(ref)
						local pts = puntos(d, ref, c, wx, wy, TOPE_PUNTOS)
						if pts then ponerPuntos(objetivos, "usar", pts, q, nombre, cabeza .. ": " .. textoObjetivo(o, nombre, n)) end
					end
				end
			end
		end
	end
end

local function armarRegistro(d)
	objetivos, entregas = {}, {}
	local c, wx, wy = yo()
	local quiereObj, quiereObjMini = donde(CAPA.objetivos)
	local quiereEnt, quiereEntMini = donde(CAPA.entregas)
	for _, q in ipairs(llamar(Cl().MisionesDelDiario) or {}) do
		deMision(d, q, c, wx, wy, objetivos, entregas, quiereObj or quiereObjMini, quiereEnt or quiereEntMini)
	end
end

---------------------------------------------------------------------------
-- Las disponibles de un mapa (1.7.9: del índice de MisionesColor)
---------------------------------------------------------------------------
local function jugador()
	local n = tonumber(N.LeerNumero and N.LeerNumero(UnitLevel and UnitLevel("player")) or nil) or 1
	return n
end

local function terminar(mapa, marcas)
	if marcas then disponibles[mapa] = marcas end
	local b = buscando[mapa]
	buscando[mapa] = nil
	for _, fn in ipairs(b or {}) do pcall(fn) end
end

-- 1.7.9 (40): sin índice propio: pide el de MisionesColor (en un rato libre si los mapas están
-- cerrados) y avisa al tenerlo. -> true si lo pidió o ya estaba
function MM.Disponibles(mapa, fn)
	mapa = tonumber(mapa)
	local Mc2 = M.MisionesColor
	if not (mapa and Mc2 and Mc2.Indexar) then return false end
	if Mc2.Listo and Mc2.Listo(mapa) then
		if fn then N.Intentar("mundo.misionesMapa", fn) end
		return true
	end
	if buscando[mapa] then
		if fn then buscando[mapa][#buscando[mapa] + 1] = fn end
		return true
	end
	buscando[mapa] = { fn }
	local d = AD()
	if not (d and d.Listo and d.Listo()) then buscando[mapa] = nil return false end
	-- 1.7.9 (integración, carga al entrar): con los mapas cerrados (el minimapa, o el del juego sin
	-- abrir) basta tu zona: el índice de todo el mundo (~13 MB que se apartaban al entrar, ahora que
	-- la capa viene prendida) solo con un mapa abierto.
	local soloZona = not (M.MapaAbierto and M.MapaAbierto()) and mapa or nil
	llamar(Mc2.Indexar, function() terminar(mapa, nil) end, true, soloZona)
	return true
end

---------------------------------------------------------------------------
-- Vestir y publicar
---------------------------------------------------------------------------
local publicadas = {}

local function enfoque(m, resaltar, atenuar)
	if not (hayPaso and resaltar) then return nil end
	for _, q in ipairs(m.qs) do if delPaso[q] then return "focus" end end
	if atenuar then return "dim" end
	return nil
end

local function cuadro(m)
	return function(tip)
		local r, g, b = rgb("quest")
		tip:SetText(m.nombre or L["Misión"], r, g, b)
		local tr, tg, tb = rgb("text")
		for _, l in ipairs(m.lineas) do tip:AddLine(l, tr, tg, tb, true) end
	end
end

local porColor = true
local function vestir(lista, pines, resaltar, atenuar, k, alfa)
	porColor = N.Ajuste("mundo.misionesColor") ~= false
	local mancha = ((N.Pines and N.Pines.MEDIA_MAPA) or "Interface\\AddOns\\Alfa\\Media\\Map\\") .. "glow"
	local ar, ag, ab = rgb("accent")
	for _, m in ipairs(lista) do
		local s = ESTILO[m.estilo]
		local foco = enfoque(m, resaltar, atenuar)
		local kk = (foco == "focus" and ENFOQUE or 1) * k
		local r, g, b = rgb(s.color)
		-- 1.7.9 (40): quien da misiones, del color de la más difícil (como «Misiones por color»)
		local Mc2 = M.MisionesColor
		local dif = m.color and porColor and Mc2 and Mc2.COLORES and Mc2.COLORES[m.color]
		if dif then r, g, b = dif[1], dif[2], dif[3] end
		local a = foco == "dim" and TENUE or 1
		if m.mancha then
			pines[#pines + 1] = { map = m.map, x = m.x, y = m.y, icon = mancha, size = m.mancha.tam * k, minimapSize = m.mancha.mini * k,
				color = { ar, ag, ab, 0.35 * alfa * a }, priority = 0 }
		end
		if not m.soloMancha then
			pines[#pines + 1] = {
				map = m.map, x = m.x, y = m.y, icon = s.icon or s.icono, size = s.tam * kk, minimapSize = s.mini * kk,
				color = { r, g, b, a }, priority = s.prio + (foco == "focus" and ENFOQUE_PRIO or 0),
				ring = foco == "focus" and { ar, ag, ab, 1 } or (dif and { r, g, b, a }) or nil, glow = foco == "focus" and m.estilo == "entrega" or nil,
				state = foco, label = m.nombre, tooltip = cuadro(m),
			}
		end
	end
end
-- (icon: el campo que lee N.Pines)
for _, s in pairs(ESTILO) do s.icon = s.icono end

local function publicar(capa, lista)
	local Pn = N.Pines
	if not Pn then return end
	local mundo, mini = donde(capa)
	if hayMotor() or not (mundo or mini) or ajuste("questDB") == false or #lista == 0 then
		if publicadas[capa] then
			Pn.Limpiar(capa)
			publicadas[capa] = nil
		end
		return
	end
	local pines = {}
	vestir(lista, pines, ajuste("guideHighlight") ~= false, ajuste("guideDim") and true or false,
		numAjuste("questMarkerSize", 1, 0.6, 1.6), numAjuste("objectiveAreaAlpha", 0.6, 0.2, 1))
	Pn.Capa(capa, pines, { mundo = mundo, minimapa = mini, borde = false })
	publicadas[capa] = true
end

local function zonaMia()
	local z = llamar(Cl().ZonaUnidad, "player")
	return tonumber(z)
end

-- 1.7.9 (40): las disponibles de un mapa, del índice de MisionesColor: una marca por quien las da
-- (y su lugar), con la más difícil primero y su color.
local function marcasDe(mapa)
	local Mc2 = M.MisionesColor
	if not (Mc2 and Mc2.Listo and Mc2.Listo(mapa) and Mc2.Lista) then return nil end
	local ok, l = pcall(Mc2.Lista, mapa, jugador(), { ventana = numAjuste("questLevelWindow", 5, 0, 60), grises = ajuste("lowLevelQuests") and true or false })
	if not (ok and type(l) == "table") then return nil end
	local marcas, porLugar = {}, {}
	for _, e in ipairs(l) do
		local k = tostring(e.ref) .. ":" .. format("%.1f:%.1f", e.x, e.y)
		local m = porLugar[k]
		if not m then
			m = { estilo = "disponible", map = mapa, x = e.x, y = e.y, qs = {}, lineas = {}, color = e.color,
				nombre = e.ref and nombreDe(e.ref) or nil }
			porLugar[k] = m
			marcas[#marcas + 1] = m
		end
		m.qs[#m.qs + 1] = e.q
		local nm = tonumber(e.nivel)
		m.lineas[#m.lineas + 1] = nm and nm > 0 and format("[%d] %s", nm, titulo(e.q)) or titulo(e.q)
	end
	return marcas
end

local function listaDisponibles()
	local out, vistos = {}, {}
	for _, mapa in ipairs({ zonaMia(), vistoEnMapa }) do
		if mapa and not vistos[mapa] then
			vistos[mapa] = true
			local l = marcasDe(mapa)
			disponibles[mapa] = l
			for _, m in ipairs(l or {}) do out[#out + 1] = m end
		end
	end
	return out
end

function MM.Vestir()
	leerPaso()
	publicar(CAPA.objetivos, objetivos)
	publicar(CAPA.entregas, entregas)
	publicar(CAPA.disponibles, listaDisponibles())
end

local function pedirDisponibles()
	local mundo, mini = donde(CAPA.disponibles)
	if not (mundo or mini) then return end
	for _, mapa in ipairs({ zonaMia(), vistoEnMapa }) do
		if mapa and not disponibles[mapa] and not buscando[mapa] then
			MM.Disponibles(mapa, MM.Vestir)
		end
	end
end

---------------------------------------------------------------------------
-- 1.7.9 (mejora 47): «Ver en el mapa» una sola misión (Mis misiones, clic derecho en su renglón).
-- Lo de esa misión, aunque tus capas de misiones estén apagadas y sin tocarlas: dónde se hace lo
-- que pide o, lista (o sin lugar para lo que pide), a quién entregarla. En tu continente si ahí
-- hay; si no, donde sea. Ventana.lua lo pinta en su capa de un rato (quests.una) y encuadra.
--   MM.TieneLugar(q) -> bool   (barato: sin datos cargados o de Forever sin lugar aprendido, false)
--   MM.PinesMision(q) -> pines | nil
---------------------------------------------------------------------------
local conLugar = {} -- q -> true (lo sabido no cambia en la sesión)

function MM.TieneLugar(q)
	q = tonumber(q)
	if not q then return false end
	if conLugar[q] then return true end
	local d = AD()
	if not (d and d.Listo and d.Listo() and d.Mision and d.Lugares) then return false end
	local m = llamar(d.Mision, q)
	if type(m) ~= "table" then return false end
	local function hay(ref)
		local l = ref and llamar(d.Lugares, ref)
		return type(l) == "table" and #l > 0
	end
	local si = hay(tonumber(m.fin))
	local ob = type(m.objetivos) == "table" and m.objetivos or {}
	for i = 1, #ob - 2, 3 do
		if si then break end
		local t, id = ob[i], tonumber(ob[i + 1])
		if id and id ~= 0 then
			if t == 1 then si = hay(id)
			elseif t == 3 then si = hay(id < 0 and id or -id)
			elseif t == 2 then
				local f = llamar(d.Fuentes, id)
				for _, x in ipairs(type(f) == "table" and f.pnj or {}) do
					if x.id and (x.pct or 0) > 0 and hay(x.id) then si = true break end
				end
			end
		end
	end
	if si then conLugar[q] = true end
	return si and true or false
end

local function marcasMision(q)
	local d = AD()
	q = tonumber(q)
	if not (q and d and d.Listo and d.Listo() and d.Mision) then return nil end
	local c, wx, wy = yo()
	local obj, ent = {}, {}
	deMision(d, q, c, wx, wy, obj, ent, true, true)
	if #obj + #ent == 0 and c then deMision(d, q, nil, wx, wy, obj, ent, true, true) end
	if #obj + #ent == 0 then
		-- (nada con lugar en lo que pide, como hablar con alguien: a quién entregarla)
		local m = llamar(d.Mision, q)
		local fin = type(m) == "table" and tonumber(m.fin)
		local pts = fin and (puntos(d, fin, c, wx, wy, TOPE_ENTREGA) or puntos(d, fin, nil, wx, wy, TOPE_ENTREGA))
		for _, p in ipairs(pts or {}) do nuevaMarca(ent, "entrega", p, q, nombreDe(fin), format(L["Entregar: «%s»"], titulo(q))) end
	end
	for _, m in ipairs(obj) do ent[#ent + 1] = m end
	return ent
end

function MM.PinesMision(q)
	if enCombate() then return nil end
	local l = marcasMision(q)
	if not l or #l == 0 then return nil end
	local pines = {}
	vestir(l, pines, false, false, numAjuste("questMarkerSize", 1, 0.6, 1.6), numAjuste("objectiveAreaAlpha", 0.6, 0.2, 1))
	return pines
end

function MM.Armar()
	if not algunaPrendida() then
		objetivos, entregas = {}, {}
		MM.Vestir()
		return
	end
	if enCombate() then
		N.FueraDeCombate("mundo.misionesMapa", MM.Armar)
		return
	end
	local d = AD()
	if not d then return end
	if not (d.Listo and d.Listo()) then
		-- 1.7.1 (L4): cargar los datos ya es un cuadro lleno; el mapa se arma después, con su aviso (ALFA_DATOS_LISTOS)
		-- 1.7.9 (40): solo por tus objetivos o tus entregas; quien da misiones espera a que otro los cargue
		-- (el mapa de Alfa al abrirse, la guía): como «Misiones por color», nunca al entrar.
		local o1, o2 = donde(CAPA.objetivos)
		local e1, e2 = donde(CAPA.entregas)
		if listo and d.Cargar and (o1 or o2 or e1 or e2) then llamar(d.Cargar) end
		return
	end
	armarRegistro(d)
	pedirDisponibles()
	MM.Vestir()
end

function MM.Estado()
	local n = {}
	for mapa, l in pairs(disponibles) do n[mapa] = #l end
	return { objetivos = #objetivos, entregas = #entregas, disponibles = n }
end

-- Lo que cambia quién puede tomar qué: tu registro, tu nivel.
local function olvidarDisponibles() for k in pairs(disponibles) do disponibles[k] = nil end end

local pendiente = false
local function pronto()
	if pendiente then return end
	pendiente = true
	N.Despues(0.3, function()
		pendiente = false
		if listo then MM.Armar() end
	end)
end

N.AlDiario("mundo.misionesMapa", function() olvidarDisponibles() pronto() end)
N.Evento("PLAYER_LEVEL_UP", function() olvidarDisponibles() pronto() end)
N.Evento("ZONE_CHANGED_NEW_AREA", pronto)
N.Escuchar("ALFA_DATOS_LISTOS", pronto)
-- (2.0.0: una vez y un momento después; se repasaban todas las disponibles de la zona dos veces en el cuadro que abría la guía)
local function vestirPronto() N.UnaSiNo("mundo.misionesMapa.vestir", 0.1, MM.Vestir) end
for _, m in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE" }) do N.Escuchar(m, vestirPronto) end

local ARMAR = { mapObjectives = true, minimapObjectives = true, turnInMarkers = true, availableQuests = true,
	objectiveSpots = true, questDB = true }
local FILTRO = { lowLevelQuests = true, questLevelWindow = true }
local VESTIR = { objectiveAreaAlpha = true, questMarkerSize = true, guideHighlight = true, guideDim = true }
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" then olvidarDisponibles() pronto() return end
	local k = type(ruta) == "string" and ruta:match("^qol%.(.+)$")
	if not k then return end
	if FILTRO[k] then olvidarDisponibles() pronto()
	elseif ARMAR[k] then pronto()
	elseif VESTIR[k] then MM.Vestir() end
end)

-- El mapa de zona que abres en el mapa del juego también trae sus disponibles.
local function alVer(v, que)
	if que ~= "show" and que ~= "map" then return end
	local mapa = tonumber(v and v.mapID)
	if not mapa or mapa == vistoEnMapa then return end
	local info = C_Map and C_Map.GetMapInfo and llamar(C_Map.GetMapInfo, mapa)
	if type(info) ~= "table" or info.mapType ~= 3 then return end
	vistoEnMapa = mapa
	if listo and not enCombate() and donde(CAPA.disponibles) then
		MM.Disponibles(mapa, MM.Vestir)
		MM.Vestir()
	end
end

N.AlConectar(function()
	local Pn = N.Pines
	local WM = rawget(_G, "WorldMapFrame")
	if Pn and Pn.Vista and WM then Pn.Vista(WM, alVer) end
	N.Despues(ESPERA_ENTRAR, function()
		listo = true
		MM.Armar()
	end)
end)

-- (el banco)
function MM._Listo(si) listo = si ~= false end
function MM._Olvidar() objetivos, entregas = {}, {} olvidarDisponibles() vistoEnMapa = nil end
