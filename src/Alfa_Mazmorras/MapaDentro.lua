-- Alfa - Mazmorras: el mapa por dentro (1.3.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: un mapa para hacer zoom dentro de la mazmorra y saber
-- dónde estás, con el mismo manejo que el mapa de Alfa (la rueda acerca,
-- arrastrar mueve, botones de pisos, centrar).
--
-- Lo que el juego da (documentación en referencia/, MapDocumentation.lua):
--   * C_Map.GetBestMapForUnit("player"): dentro de una instancia, el mapa de
--     la mazmorra si el juego tiene uno para ella (tipo Dungeon, 4); si no,
--     otro mapa (la zona de afuera) o nada. Alfa solo usa uno de tipo mazmorra.
--   * C_Map.GetMapGroupID / GetMapGroupMembersInfo: los pisos (cada uno es su
--     propio mapa, con su nombre y su altura).
--   * C_Map.GetMapArtLayers / GetMapArtLayerTextures: el arte del plano en
--     piezas (las mismas que pinta el mapa del juego).
--   * C_Map.GetPlayerMapPosition(mapa, "player"): «solo para el jugador y su
--     grupo»; dentro de las instancias el juego suele no darla (nil). Alfa no
--     inventa una posición: sin ella lo dice claro y marca tu avance por jefes.
-- (Desde la 1.5.7 los datos de Alfa sí traen dónde está cada jefe por dentro: ver «el plano
-- propio» abajo; el camino de jefes de Piezas.lua va además, debajo del plano.)
-- Ligero: el plano se arma al abrir la ventana o al cambiar de piso; la
-- flecha se mueve con un reloj chico (N.Cada) solo mientras la ventana está a
-- la vista y el juego da tu posición. En combate el plano no toma clics.
-- Se abre desde Mazmorras (dentro), desde el mapa del juego (un botón, solo
-- dentro de una instancia), con su tecla y como panel del Escritorio.
--   Md.Leer() -> s ; Md.Abrir() ; Md.Alternar() ; Md.Visible() ; Md.TextoAvance(key)
--
-- 1.5.7 (plano, analisis-mapa.md H1, H2, H7, H9): WoW Forever no trae ningún
-- plano de mazmorra (0 mapas de instancia en sus tablas). Alfa dibuja el suyo:
--   * Md.PlanoPropio(key) -> pp | nil: un esquema con sus datos (dónde está
--     cada jefe, con su altura, y la entrada por dentro; AlfaDatos.PlanoMazmorra
--     si el paquete lo trae, si no se arma aquí con AlfaDatos.Mundo de cada jefe),
--     más lo que Alfa aprende si el juego da tu posición dentro (Bj.Sonda). Es el
--     orden y el lugar de los jefes, sin paredes: las paredes llegan en la 1.5.8.
--     Sus «pisos» son los niveles por altura (o las alas, si la mazmorra tiene
--     partes lejos una de otra), con números negativos en lugar de un uiMapID
--     (Md.EsPropio(mapa)): así el lienzo, los pines y la brújula los tratan igual.
--   * Md.HayPlano(key | s) -> bool: nada promete un plano que no existe (la M,
--     «Ver el mapa», «Mapa por dentro», Lya, el Escritorio, el botón del mapa del juego).
--   * Md.Posicion(mapa) en un plano propio: tu lugar por UnitPosition dentro de la
--     instancia, si el juego lo da (lo anota la sonda; /alfa confirmar).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local floor, max, min, ceil, abs = math.floor, math.max, math.min, math.ceil, math.abs
local ESP = K.ESP

local Md = {}
M.MapaDentro = Md

-- Enum.UIMapType.Dungeon = 4 (UIMapType en MapConstantsDocumentation.lua).
local DUNGEON = 4
do
	local E = Enum and Enum.UIMapType
	local d = type(E) == "table" and tonumber(rawget(E, "Dungeon")) or nil
	if d and d > 0 then DUNGEON = d end
end
-- 1.7.0 (M2): hasta ×8 (antes ×4: en las mazmorras grandes los jefes juntos no se leían).
local ZOOM_MAX = 8
-- 1.7.0 (M4): los enemigos en el plano, de fábrica prendidos.
if N.Fabrica then N.Fabrica(D.ID or "mazmorras", { planoEnemigos = true }) end
Md.ZOOM_MAX = ZOOM_MAX
local DOBLE_CLIC = 0.35 -- segundos entre dos clics para que sea doble (acerca ×2 donde está el ratón)

local function leer(v) return D.Legible(v) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function cmap(fn, ...)
	local C = C_Map
	if not (C and type(C[fn]) == "function") then return nil end
	local ok, a = pcall(C[fn], ...)
	if not ok then return nil end
	if N.Secreto and N.Secreto(a) then return nil end
	return a
end

local function enInstancia()
	if not IsInInstance then return false end
	local ok, si, tipo = pcall(IsInInstance)
	if not ok or (N.Secreto and N.Secreto(si)) then return false end
	return si == true, leer(tipo)
end

---------------------------------------------------------------------------
-- Lo que el juego dice
---------------------------------------------------------------------------
local function infoMapa(id)
	local info = id and cmap("GetMapInfo", id)
	return type(info) == "table" and info or nil
end

-- 1.5.7: los planos propios usan números negativos (nunca un uiMapID del juego).
local function esPropio(mapa) return type(mapa) == "number" and mapa < 0 end
Md.EsPropio = esPropio

-- Los pisos de un mapa: { { mapa, nombre, altura } } (uno solo si no tiene pisos).
function Md.Pisos(mapa)
	local out = {}
	if esPropio(mapa) then return out end
	local grupo = mapa and cmap("GetMapGroupID", mapa)
	local miembros = type(grupo) == "number" and cmap("GetMapGroupMembersInfo", grupo)
	if type(miembros) == "table" then
		for _, x in ipairs(miembros) do
			if type(x) == "table" and type(x.mapID) == "number" then
				out[#out + 1] = { mapa = x.mapID, nombre = leer(x.name), altura = tonumber(x.relativeHeightIndex) or #out }
			end
		end
		table.sort(out, function(a, b) return a.altura < b.altura end)
	end
	if #out == 0 and mapa then
		local info = infoMapa(mapa)
		out[1] = { mapa = mapa, nombre = info and leer(info.name), altura = 0 }
	end
	for i, p in ipairs(out) do
		if type(p.nombre) ~= "string" or p.nombre == "" then p.nombre = format(L["Piso %d"], i) end
	end
	return out
end

-- El arte del plano -> { ancho, alto, tw, th, texturas } | nil
function Md.Arte(mapa)
	if esPropio(mapa) then return nil end
	local capas = mapa and cmap("GetMapArtLayers", mapa)
	local c = type(capas) == "table" and capas[1]
	if type(c) ~= "table" then return nil end
	local w, h, tw, th = tonumber(c.layerWidth), tonumber(c.layerHeight), tonumber(c.tileWidth), tonumber(c.tileHeight)
	if not (w and h and tw and th and w > 0 and h > 0 and tw > 0 and th > 0) then return nil end
	local tex = cmap("GetMapArtLayerTextures", mapa, 1)
	if type(tex) ~= "table" or #tex == 0 then return nil end
	return { ancho = w, alto = h, tw = tw, th = th, texturas = tex }
end

-- Tu posición en ese mapa (0-1) o nil si el juego no la da.
function Md.Posicion(mapa)
	if esPropio(mapa) then return Md.PosicionPropia(mapa) end
	local p = mapa and cmap("GetPlayerMapPosition", mapa, "player")
	if p == nil then return nil end
	local x, y
	if type(p) == "table" and type(p.GetXY) == "function" then
		local ok, a, b = pcall(p.GetXY, p)
		if ok then x, y = a, b end
	elseif type(p) == "table" then
		x, y = p.x, p.y
	end
	if (N.Secreto and (N.Secreto(x) or N.Secreto(y))) then return nil end
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
	return x, y
end

---------------------------------------------------------------------------
-- 1.5.7 (H2): el plano propio de Alfa
---------------------------------------------------------------------------
-- De los datos de Alfa (las bases libres: dónde está cada jefe dentro de su
-- instancia, en yardas, con su altura) y de lo que Alfa aprende al jugar (si el
-- juego da tu posición dentro: Md.AprenderJefeMundo / Md.AprenderEntradaMundo).
-- En el plano el norte va arriba: x crece al este (-wy) y y al sur (-wx).
--   pp = { key, inst, vistas = { { mapa (negativo), i, nombre, tipo = "nivel" | "ala",
--            caja = { x0, y0, ancho, alto }, desde, hasta (altura) } },
--          jefes = { [j.id] = { x, y (0-1), z, vista, de } }, entrada = { x, y, z, vista } | nil,
--          comun (los niveles comparten el mismo plano), n (jefes en el plano) }
local ALA = 450          -- yardas: jefes así de lejos son partes distintas (el Monasterio, La Masacre)
local NIVEL = 18         -- yardas de altura entre dos jefes seguidos para que sea otro nivel
local MAX_NIVELES = 3
local MARGEN, MIN_LADO = 0.14, 120
local ASPECTO_MIN, ASPECTO_MAX = 0.8, 2.2 -- ancho / alto del plano (la ventana es más ancha que alta)
local SEPARAR = 0.06     -- dos jefes más cerca que esto (del lado mayor) se apartan para que se lean
local BASE_ID = 100      -- el id de una vista: -(instancia * BASE_ID + i)
local TOPE_JEFES, TOPE_INST = 40, 80

local propios = {}       -- key -> pp | false
local porVista = {}      -- id de vista -> { pp, vista }
local enemigosDe = {}    -- (1.7.0, M4) id de vista -> sus grupos de enemigos

local function guardadoMundo(campo)
	local d = N.Datos(D.ID or "mazmorras")
	if type(d[campo]) ~= "table" then d[campo] = {} end
	return d[campo]
end

local function contar(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- Lo que Alfa aprende si el juego da tu posición dentro (Brujula.lua, la sonda):
-- dónde empieza la pelea con cada jefe (por su encuentro) y dónde apareces al entrar.
function Md.AprenderJefeMundo(inst, enc, wx, wy, z)
	inst, enc = tonumber(inst), tonumber(enc)
	if not (inst and enc and type(wx) == "number" and type(wy) == "number") then return false end
	local t = guardadoMundo("jefesMundo")
	if type(t[inst]) ~= "table" then
		if contar(t) >= TOPE_INST then return false end
		t[inst] = {}
	end
	local g = t[inst]
	if not g[enc] and contar(g) >= TOPE_JEFES then return false end
	if type(g[enc]) == "table" then return false end -- (el primero gana: donde empezó la pelea)
	g[enc] = { x = floor(wx + 0.5), y = floor(wy + 0.5), z = type(z) == "number" and floor(z + 0.5) or nil }
	Md.OlvidarPropios()
	return true
end

function Md.AprenderEntradaMundo(inst, wx, wy, z)
	inst = tonumber(inst)
	if not (inst and type(wx) == "number" and type(wy) == "number") then return false end
	local t = guardadoMundo("entradaMundo")
	if type(t[inst]) == "table" then return false end
	if contar(t) >= TOPE_INST then return false end
	t[inst] = { x = floor(wx + 0.5), y = floor(wy + 0.5), z = type(z) == "number" and floor(z + 0.5) or nil }
	Md.OlvidarPropios()
	return true
end

-- Tu lugar en la instancia por UnitPosition (wx, wy, z) | nil. Solo si el juego lo da
-- para ESA instancia y nada viene secreto (en el resto del mundo lo pide N.Cliente).
-- 1.8.8 (1, mazmorras): si no lo da, se anota POR QUÉ (Md.SinLugar): el juego no lo da (`nada`), lo da escondido
-- (`secreto`), lo da de otra instancia (`otra`) o cae fuera del plano (`fuera`, PosicionPropia). Así el plano
-- nunca pinta un «tú estás aquí» que no es tuyo y puede decir de qué se trata.
local razonSinLugar
function Md.SinLugar() return razonSinLugar end
function Md.MiLugarMundo(inst)
	razonSinLugar = "nada"
	local f = rawget(_G, "UnitPosition")
	if type(f) ~= "function" then return nil end
	local ok, wx, wy, z, c = pcall(f, "player")
	if not ok then return nil end
	if N.Secreto and (N.Secreto(wx) or N.Secreto(wy) or N.Secreto(z) or N.Secreto(c)) then razonSinLugar = "secreto" return nil end
	wx, wy, z, c = tonumber(wx), tonumber(wy), tonumber(z), tonumber(c)
	if not (wx and wy and c) or (wx == 0 and wy == 0) then return nil end
	if inst and c ~= inst then razonSinLugar = "otra" return nil end
	razonSinLugar = nil
	return wx, wy, z, c
end

-- Un punto de los datos de Alfa dentro de la instancia -> wx, wy, z | nil
local function puntoMundo(AD, inst, npc)
	if not (AD and type(AD.Mundo) == "function" and npc) then return nil end
	local ok, l = pcall(AD.Mundo, npc)
	if not ok or type(l) ~= "table" then return nil end
	for _, p in ipairs(l) do
		if p.c == inst and type(p.wx) == "number" and type(p.wy) == "number" then return p.wx, p.wy, tonumber(p.z) end
	end
	return nil
end

-- Los niveles por altura (de abajo arriba): { { desde, hasta }, ... }
local function niveles(pts)
	local zs = {}
	for _, p in ipairs(pts) do if p.z then zs[#zs + 1] = p.z end end
	table.sort(zs)
	local cortes = {}
	for i = 2, #zs do
		local g = zs[i] - zs[i - 1]
		if g > NIVEL then cortes[#cortes + 1] = { z = (zs[i] + zs[i - 1]) / 2, g = g } end
	end
	-- Con más de MAX_NIVELES, se juntan los saltos más chicos.
	while #cortes > MAX_NIVELES - 1 do
		local k = 1
		for i = 2, #cortes do if cortes[i].g < cortes[k].g then k = i end end
		table.remove(cortes, k)
	end
	local out, abajo = {}, -math.huge
	for _, c in ipairs(cortes) do out[#out + 1] = { desde = abajo, hasta = c.z } abajo = c.z end
	out[#out + 1] = { desde = abajo, hasta = math.huge }
	return out
end

local function nivelDe(lista, z)
	if not z then return nil end
	for i, n in ipairs(lista) do if z >= n.desde and z < n.hasta then return i end end
	return nil
end

-- El recuadro de unos puntos, con su margen y una proporción que cabe en la ventana.
local function caja(pts)
	local x0, x1, y0, y1
	for _, p in ipairs(pts) do
		local sx, sy = -p.wy, -p.wx
		x0, x1 = min(x0 or sx, sx), max(x1 or sx, sx)
		y0, y1 = min(y0 or sy, sy), max(y1 or sy, sy)
	end
	local w, h = max(1, x1 - x0), max(1, y1 - y0)
	local m = max(w, h) * MARGEN
	w, h = max(w + 2 * m, MIN_LADO), max(h + 2 * m, MIN_LADO)
	if w / h > ASPECTO_MAX then h = w / ASPECTO_MAX elseif w / h < ASPECTO_MIN then w = h * ASPECTO_MIN end
	local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
	return { x0 = cx - w / 2, y0 = cy - h / 2, ancho = w, alto = h }
end

local function aPlano(c, wx, wy) return (-wy - c.x0) / c.ancho, (-wx - c.y0) / c.alto end
Md.APlano = aPlano

-- Dos jefes encimados (o casi) se apartan un poco: el plano dice el orden, no la yarda exacta.
local function apartar(lista, c)
	local lado = max(c.ancho, c.alto)
	local minimo = SEPARAR * lado
	for _ = 1, 6 do
		local movio = false
		for a = 1, #lista do
			for b = a + 1, #lista do
				local p, q = lista[a], lista[b]
				local dx, dy = (q.x - p.x) * c.ancho, (q.y - p.y) * c.alto
				local d = math.sqrt(dx * dx + dy * dy)
				if d < minimo then
					if d < 0.01 then
						local ang = b * 2.4
						dx, dy, d = math.cos(ang), math.sin(ang), 1
					end
					local falta = (minimo - d) / 2
					local ux, uy = dx / d * falta, dy / d * falta
					p.x, p.y = p.x - ux / c.ancho, p.y - uy / c.alto
					q.x, q.y = q.x + ux / c.ancho, q.y + uy / c.alto
					movio = true
				end
			end
		end
		if not movio then break end
	end
	for _, p in ipairs(lista) do
		p.x = max(0.03, min(0.97, p.x))
		p.y = max(0.04, min(0.96, p.y))
	end
end

-- AlfaDatos.PlanoMazmorra (docs/notas-1.5.7/datos.md, «El plano esquemático»): el lugar de
-- cada jefe en yardas de la instancia (wx, wy, z, como UnitPosition dentro), su ala y la
-- entrada por dentro de cada ala -> porEnc { [encuentro] = p }, porNpc { [npc] = p }, entradas | nil
-- (p = { wx, wy, z, ala }). El acomodo en la ventana (proporción, niveles, apartar) es de aquí.
local function delPaquete(AD, key, inst)
	local f = AD and AD.PlanoMazmorra
	if type(f) ~= "function" then return nil end
	local ok, r = pcall(f, key)
	if not (ok and type(r) == "table") then ok, r = pcall(f, inst) end
	if not (ok and type(r) == "table") then return nil end
	local porEnc, porNpc, entradas = {}, {}, {}
	for _, j in pairs(type(r.jefes) == "table" and r.jefes or {}) do
		local wx, wy = type(j) == "table" and tonumber(j.wx), type(j) == "table" and tonumber(j.wy)
		if wx and wy then
			local p = { wx = wx, wy = wy, z = tonumber(j.z), ala = tonumber(j.ala) }
			if tonumber(j.encuentro) then porEnc[tonumber(j.encuentro)] = p end
			-- (los números del juego también: en las de Forever, D.Jefes usa esos)
			for _, g in ipairs(type(j.juego) == "table" and j.juego or {}) do
				if tonumber(g) and not porEnc[tonumber(g)] then porEnc[tonumber(g)] = p end
			end
			if tonumber(j.npc) then porNpc[tonumber(j.npc)] = p end
		end
	end
	for i, a in ipairs(type(r.alas) == "table" and r.alas or {}) do
		local e = type(a) == "table" and a.entrada
		if type(e) == "table" and tonumber(e.wx) and tonumber(e.wy) then
			entradas[#entradas + 1] = { wx = tonumber(e.wx), wy = tonumber(e.wy), z = tonumber(e.z), ala = tonumber(a.n) or i }
		end
	end
	return porEnc, porNpc, entradas
end

-- Los nombres de los niveles, de abajo arriba (con 4 o más: «Piso N»).
local function nombresNivel(n)
	if n == 2 then return { L["Abajo [nivel]"], L["Arriba [nivel]"] } end
	if n == 3 then return { L["Abajo [nivel]"], L["En medio [nivel]"], L["Arriba [nivel]"] } end
	return nil
end

-- Las alas por distancia (sin las del paquete): grupos de jefes lejos uno de otro.
local function alasPorDistancia(pts)
	local n = #pts
	local raizDe = {}
	for i = 1, n do raizDe[i] = i end
	local function raiz(i) while raizDe[i] ~= i do i = raizDe[i] end return i end
	for a = 1, n do
		for b = a + 1, n do
			local dx, dy = pts[a].wx - pts[b].wx, pts[a].wy - pts[b].wy
			if dx * dx + dy * dy <= ALA * ALA then
				local ra, rb = raiz(a), raiz(b)
				if ra ~= rb then raizDe[max(ra, rb)] = min(ra, rb) end
			end
		end
	end
	for i = 1, n do pts[i].grupo = raiz(i) end
end

-- Los jefes con su lugar (yardas de la instancia) y las entradas: de los datos, de un guion o de
-- lo aprendido al jugar -> pts { { j, n, wx, wy, z, de, ala } }, ents { { wx, wy, z, ala } }
-- (1.7.8: lo usan el plano de Alfa y el plano real del juego, PlanoJuego.lua)
-- 1.7.8 (mapa, tercera vuelta): el lugar que TÚ le pusiste a un jefe (Mayús + arrastrar en el plano, o
-- desde la tira de abajo) manda sobre todo lo demás; se guarda por instancia y por jefe, en yardas.
--   AlfaNucleoDB.mazmorras.jefesPuestos[inst][clave] = { x = wx, y = wy }   (clave: su encuentro o su id)
local function claveJefe(j) return type(j) == "table" and tostring(j.encuentro or j.id or "") or "" end
Md.ClaveJefe = claveJefe
local function puestosDe(inst)
	local t = guardadoMundo("jefesPuestos")[inst]
	return type(t) == "table" and t or nil
end

local function puntosDe(key, inst, AD)
	local pEnc, pNpc, pEnts = delPaquete(AD, key, inst)
	local aprendidos = guardadoMundo("jefesMundo")[inst]
	aprendidos = type(aprendidos) == "table" and aprendidos or {}
	local puestos = puestosDe(inst) or {}
	local marcas = type(M.LUGARES_FOREVER) == "table" and M.LUGARES_FOREVER[inst] or nil
	local pts = {}
	for i, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol then
			local wx, wy, z, de, ala
			local tuyo = puestos[claveJefe(j)]
			if type(tuyo) == "table" and tonumber(tuyo.x) and tonumber(tuyo.y) then wx, wy, de = tonumber(tuyo.x), tonumber(tuyo.y), "tuyo" end
			local q = not wx and ((pEnc and j.encuentro and pEnc[j.encuentro]) or (pNpc and j.npc and pNpc[tonumber(j.npc)]))
			if q then wx, wy, z, de, ala = q.wx, q.wy, q.z, "datos", q.ala end
			if not wx then
				wx, wy, z = puntoMundo(AD, inst, tonumber(j.npc))
				if wx then de = "datos" end
			end
			-- 1.7.0 (M5): los que no están desde el principio (los invoca un guion de la visita).
			if not wx then
				for _, e in ipairs(M.JEFES_INVOCADOS and M.JEFES_INVOCADOS[inst] or {}) do
					if (e[1] > 0 and e[1] == tonumber(j.npc)) or (e[2] and e[2] == j.encuentro) then
						wx, wy, z, de = e[3], e[4], e[5], "invocado"
						break
					end
				end
			end
			local a = j.encuentro and aprendidos[j.encuentro]
			if not wx and type(a) == "table" and tonumber(a.x) and tonumber(a.y) then
				wx, wy, z, de = tonumber(a.x), tonumber(a.y), tonumber(a.z), "aprendido"
			end
			-- (1.7.8: en las de Forever, las marcas de Toxic sobre el plano real: LugaresForever.lua)
			local mk = not wx and marcas and type(marcas.jefes) == "table" and j.encuentro and marcas.jefes[j.encuentro]
			if type(mk) == "table" and tonumber(mk[1]) and tonumber(mk[2]) then wx, wy, de = tonumber(mk[1]), tonumber(mk[2]), "marca" end
			if wx then pts[#pts + 1] = { j = j, n = i, wx = wx, wy = wy, z = z, de = de, ala = ala } end
		end
	end
	local ents = {}
	-- (1.9.6: de una parte del Monasterio o de La Masacre, solo su puerta)
	local parte = M.Partes and M.Partes.De(key)
	for _, e in ipairs(pEnts or {}) do if not parte or e.ala == parte.ala then ents[#ents + 1] = e end end
	if #ents == 0 then
		local e = guardadoMundo("entradaMundo")[inst]
		if type(e) == "table" and tonumber(e.x) and tonumber(e.y) then ents[1] = { wx = tonumber(e.x), wy = tonumber(e.y), z = tonumber(e.z) } end
	end
	local me = #ents == 0 and marcas and marcas.entrada
	if type(me) == "table" and tonumber(me[1]) and tonumber(me[2]) then ents[1] = { wx = tonumber(me[1]), wy = tonumber(me[2]) } end
	return pts, ents
end

-- 1.7.8 (mapa): poner o quitar el lugar de un jefe (wx, wy nil: vuelve al de antes). -> true si cambió
local TOPE_PUESTOS = 40
function Md.PonerJefe(inst, j, wx, wy)
	inst = tonumber(inst)
	local k = claveJefe(j)
	if not inst or k == "" then return false end
	local t = guardadoMundo("jefesPuestos")
	if wx == nil then
		if not (type(t[inst]) == "table" and t[inst][k]) then return false end
		t[inst][k] = nil
		if next(t[inst]) == nil then t[inst] = nil end
	else
		if type(wx) ~= "number" or type(wy) ~= "number" then return false end
		if type(t[inst]) ~= "table" then
			if contar(t) >= TOPE_INST then return false end
			t[inst] = {}
		end
		if not t[inst][k] and contar(t[inst]) >= TOPE_PUESTOS then return false end
		t[inst][k] = { x = floor(wx * 10 + 0.5) / 10, y = floor(wy * 10 + 0.5) / 10 }
	end
	Md.OlvidarPropios()
	return true
end

-- 1.7.8 (mapa): tus marcas en el plano (Mayús + clic), por instancia, en yardas.
--   AlfaNucleoDB.mazmorras.marcasPlano[inst] = { { x = wx, y = wy }, ... }
Md.TOPE_MARCAS = 20
function Md.Marcas(inst)
	local t = guardadoMundo("marcasPlano")[tonumber(inst) or 0]
	return type(t) == "table" and t or {}
end
function Md.PonerMarca(inst, wx, wy)
	inst = tonumber(inst)
	if not (inst and type(wx) == "number" and type(wy) == "number") then return false end
	local t = guardadoMundo("marcasPlano")
	if type(t[inst]) ~= "table" then
		if contar(t) >= TOPE_INST then return false end
		t[inst] = {}
	end
	if #t[inst] >= Md.TOPE_MARCAS then return false end
	t[inst][#t[inst] + 1] = { x = floor(wx * 10 + 0.5) / 10, y = floor(wy * 10 + 0.5) / 10 }
	return true
end
function Md.QuitarMarca(inst, i)
	local t = guardadoMundo("marcasPlano")[tonumber(inst) or 0]
	if type(t) ~= "table" or not t[i] then return false end
	table.remove(t, i)
	if #t == 0 then guardadoMundo("marcasPlano")[tonumber(inst)] = nil end
	return true
end

-- Del plano (0-1) a las yardas de la instancia, y al revés (la caja de la vista).
function Md.DelPlano(c, x, y)
	local sx, sy = c.x0 + x * c.ancho, c.y0 + y * c.alto
	return -sy, -sx
end

local function armarPropio(key)
	local inst = D.MapaDe and D.MapaDe(key)
	if type(inst) ~= "number" then return nil, true end
	local AD = D.Datos and D.Datos() or nil
	local pts, ents = puntosDe(key, inst, AD)
	-- (sin los datos cargados no se sabe si falta algo: no se recuerda el «no hay»)
	if #pts == 0 or #pts + #ents < 2 then return nil, AD ~= nil end
	-- Las alas: las del paquete si todos sus jefes la traen; si no, por distancia.
	local conAla = true
	for _, p in ipairs(pts) do if not p.ala then conAla = false break end end
	if conAla then
		for _, p in ipairs(pts) do p.grupo = p.ala end
	else
		alasPorDistancia(pts)
	end
	local alas, deGrupo = {}, {}
	for _, p in ipairs(pts) do
		if not deGrupo[p.grupo] then alas[#alas + 1] = {} deGrupo[p.grupo] = #alas end
		local a = alas[deGrupo[p.grupo]]
		a[#a + 1] = p
		p.ala = deGrupo[p.grupo]
	end
	-- La entrada de cada ala (la del paquete, o la más cercana a sus jefes).
	local entradaDe = {}
	for _, e in ipairs(ents) do
		local i = conAla and e.ala and deGrupo[e.ala] or nil
		if not i then
			local d2
			for _, p in ipairs(pts) do
				local dx, dy = p.wx - e.wx, p.wy - e.wy
				local d = dx * dx + dy * dy
				if not d2 or d < d2 then i, d2 = p.ala, d end
			end
		end
		if i and not entradaDe[i] then entradaDe[i] = e end
	end
	local pp = { key = key, inst = inst, vistas = {}, jefes = {}, n = #pts }
	-- 1.9.6: las partes comparten instancia: los números de sus vistas van aparte (11, 21…), o se pisarían.
	local parte = M.Partes and M.Partes.De(key)
	local desde = parte and parte.n * 10 or 0
	if #alas > 1 then
		for i, a in ipairs(alas) do
			local todos = {}
			for _, p in ipairs(a) do todos[#todos + 1] = p end
			local ent = entradaDe[i]
			if ent then todos[#todos + 1] = ent end
			local c = caja(todos)
			local v = { mapa = -(inst * BASE_ID + desde + i), i = i, tipo = "ala", caja = c, nombre = format(L["Parte %d"], i) }
			-- (1.9.6: la mazmorra entera, cuando no se sabe en cuál estás: con el nombre de cada una)
			for _, p in ipairs(M.Partes and M.Partes.Partes(key) or {}) do if a[1].grupo == p.ala then v.nombre = p.nombre end end
			pp.vistas[i] = v
			local lista = {}
			for _, p in ipairs(a) do
				local x, y = aPlano(c, p.wx, p.wy)
				local q = { x = x, y = y, z = p.z, vista = i, de = p.de }
				pp.jefes[p.j.id] = q
				lista[#lista + 1] = q
			end
			if ent then
				local x, y = aPlano(c, ent.wx, ent.wy)
				v.entrada = { x = x, y = y, z = ent.z, vista = i }
				lista[#lista + 1] = v.entrada
			end
			apartar(lista, c)
		end
	else
		pp.comun = true
		local todos = {}
		for _, p in ipairs(pts) do todos[#todos + 1] = p end
		local ent = entradaDe[1]
		if ent then todos[#todos + 1] = ent end
		local c = caja(todos)
		local nv = niveles(todos)
		local nombres = nombresNivel(#nv)
		for i = 1, #nv do
			pp.vistas[i] = { mapa = -(inst * BASE_ID + desde + i), i = i, tipo = "nivel", caja = c, desde = nv[i].desde, hasta = nv[i].hasta,
				nombre = nombres and nombres[i] or format(L["Piso %d"], i) }
		end
		local lista, ultimo = {}, 1
		for _, p in ipairs(pts) do
			local x, y = aPlano(c, p.wx, p.wy)
			local v = nivelDe(nv, p.z) or ultimo
			ultimo = v
			local q = { x = x, y = y, z = p.z, vista = v, de = p.de }
			pp.jefes[p.j.id] = q
			lista[#lista + 1] = q
		end
		if ent then
			local x, y = aPlano(c, ent.wx, ent.wy)
			pp.entrada = { x = x, y = y, z = ent.z, vista = nivelDe(nv, ent.z) or 1 }
			lista[#lista + 1] = pp.entrada
		end
		apartar(lista, c)
	end
	for _, v in ipairs(pp.vistas) do
		v.arte = { ancho = v.caja.ancho, alto = v.caja.alto, tw = 1, th = 1, texturas = {}, propio = true }
		porVista[v.mapa] = { pp, v }
	end
	return pp, true
end

-- -> pp | nil. Se arma una vez por mazmorra (fuera de combate: los datos no se cargan en una pelea).
function Md.PlanoPropio(key)
	if type(key) ~= "string" then return nil end
	local c = propios[key]
	if c ~= nil then return c or nil end
	local ok, pp, recordar = pcall(armarPropio, key)
	if not ok then
		if N.AnotarError then N.AnotarError("Interface/AddOns/Alfa_Mazmorras/MapaDentro.lua: " .. tostring(pp), nil) end
		return nil
	end
	if pp then propios[key] = pp elseif recordar then propios[key] = false end
	return pp
end

local juegos = {}        -- (1.7.8) key -> { firma, pp } (el plano real del juego, PlanoJuego.lua)

function Md.OlvidarPropios()
	propios = {}
	porVista = {}
	enemigosDe = {}
	juegos = {}
	-- (1.7.8: los pines de este cuadro salían del plano de antes)
	if M.Brujula and M.Brujula.OlvidarPines then M.Brujula.OlvidarPines() end
end

---------------------------------------------------------------------------
-- 1.7.8 (mapa): el plano real. Toxic, en el Salón de Señores Feudales, sobre el esquema de jefes
-- en orden (de la primera vuelta de la 1.7.8): «lo de rojo, todo mal; esperaría ver el mapa de la
-- mazmorra, con más margen de maniobra, además del mapa de la esquina». WoW Forever no trae planos
-- de mazmorra para el mapa del juego, pero sí las piezas del minimapa de cada una (las que dibuja
-- el minimapa de la esquina). tools/planos_juego.py mide en el juego instalado el recuadro del
-- plano de las 4 de Forever y las piezas que lo tocan (M.PLANOS_JUEGO, PlanosJuego.lua): aquí se
-- pintan con SetTexture(fileID), una máscara propia tapa su gris de relleno y encima van los jefes
-- cuyo lugar ya se sabe (datos o aprendido), la entrada y tú (si el juego da tu posición dentro).
-- Se arrastra y se acerca como el plano de Alfa. Sin lugar de un jefe, no se inventa: va en la
-- tira de jefes de abajo, con su cara si Alfa ya lo conoce.
--   Md.PlanoJuego(key) -> pp | nil (pp.juego = true; una sola vista con arte.juego)
--   Md.PlanoDe(key) -> el plano real del juego, o si no el plano de Alfa | nil
---------------------------------------------------------------------------
local JUEGO_ID = 98      -- su vista: -(instancia * BASE_ID + 98) (los niveles y las alas usan 1, 2, 3…)
local LADO_PIEZA = 1600 / 3
local MASCARAS = "Interface\\AddOns\\Alfa_Mazmorras\\Media\\Planos\\"
Md.JUEGO_ID = JUEGO_ID

local function piezasDe(texto)
	local out = {}
	for a, b, fid in tostring(texto or ""):gmatch("(%d+),(%d+),(%d+)") do
		out[#out + 1] = { sx = (tonumber(a) - 32) * LADO_PIEZA, sy = (tonumber(b) - 32) * LADO_PIEZA, fid = tonumber(fid) }
	end
	return out
end

local function armarJuego(key, inst, datosPlano)
	local c = { x0 = datosPlano.x0, y0 = datosPlano.y0, ancho = datosPlano.ancho, alto = datosPlano.alto }
	local piezas = {}
	for _, p in ipairs(piezasDe(datosPlano.piezas)) do
		-- (la pieza en yardas del plano: su esquina de arriba a la izquierda y su lado)
		piezas[#piezas + 1] = { x = p.sx - c.x0, y = p.sy - c.y0, lado = LADO_PIEZA, fid = p.fid }
	end
	if #piezas == 0 then return nil end
	local v = { mapa = -(inst * BASE_ID + JUEGO_ID), i = 1, tipo = "juego", caja = c, desde = -math.huge, hasta = math.huge,
		nombre = L["El plano"] }
	v.arte = { ancho = c.ancho, alto = c.alto, tw = 1, th = 1, texturas = {}, propio = true,
		juego = { piezas = piezas, mascara = MASCARAS .. inst } }
	local pp = { key = key, inst = inst, vistas = { v }, jefes = {}, n = 0, comun = true, juego = true }
	local AD = D.Datos and D.Datos() or nil
	local pts, ents = puntosDe(key, inst, AD)
	for _, p in ipairs(pts) do
		local x, y = aPlano(c, p.wx, p.wy)
		if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
			pp.jefes[p.j.id] = { x = x, y = y, z = p.z, vista = 1, de = p.de }
			pp.n = pp.n + 1
		end
	end
	local e = ents[1]
	if e then
		local x, y = aPlano(c, e.wx, e.wy)
		if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
			pp.entrada = { x = x, y = y, z = e.z, vista = 1 }
			v.entrada = pp.entrada
		end
	end
	porVista[v.mapa] = { pp, v }
	return pp
end

function Md.PlanoJuego(key)
	if type(key) ~= "string" then return nil end
	local inst = D.MapaDe and D.MapaDe(key)
	local datosPlano = type(inst) == "number" and type(M.PLANOS_JUEGO) == "table" and M.PLANOS_JUEGO[inst] or nil
	if type(datosPlano) ~= "table" then return nil end
	-- (se rehace solo si cambia lo que se sabe: cuántos jefes y lugares; lo aprendido llega con D.AlCambiar)
	local c = juegos[key]
	if c and porVista[c.pp.vistas[1].mapa] then return c.pp end
	local ok, pp = pcall(armarJuego, key, inst, datosPlano)
	if not ok then
		if N.AnotarError then N.AnotarError("Interface/AddOns/Alfa_Mazmorras/MapaDentro.lua: " .. tostring(pp), nil) end
		return nil
	end
	if pp then juegos[key] = { pp = pp } end
	return pp
end

function Md.PlanoDe(key)
	return Md.PlanoJuego(key) or Md.PlanoPropio(key)
end

-- 1.7.0 (M5): de los jefes de una mazmorra, cuántos tienen lugar (datos, guion o aprendido) -> n, total
function Md.Cobertura(key)
	local inst = type(key) == "string" and D.MapaDe and D.MapaDe(key) or nil
	local aprendidos = type(inst) == "number" and guardadoMundo("jefesMundo")[inst] or nil
	local pp = Md.PlanoDe(key) -- (1.7.8: en las de Forever, el plano real)
	local n, total = 0, 0
	for _, j in ipairs(type(key) == "string" and D.Jefes(key) or {}) do
		if not j.rol then
			total = total + 1
			if (pp and pp.jefes[j.id]) or (type(aprendidos) == "table" and j.encuentro and aprendidos[j.encuentro]) then n = n + 1 end
		end
	end
	return n, total
end

-- id de vista -> pp, vista | nil
function Md.VistaPropia(mapa)
	local t = esPropio(mapa) and porVista[mapa]
	if not t then return nil end
	return t[1], t[2]
end

function Md.ArtePropio(mapa)
	local _, v = Md.VistaPropia(mapa)
	return v and v.arte or nil
end

-- 1.7.0 (M4): los grupos de enemigos de una vista del plano de Alfa (AlfaDatos.GruposMazmorra: el
-- paquete del botín, a pedido) -> { { x, y (0-1), z, total, enemigos = { { id, n } } } } (vacía sin
-- datos). En un plano por niveles, solo los de ese nivel; en uno por partes, los de su recuadro.
function Md.EnemigosVista(mapa)
	local c = enemigosDe[mapa]
	if c then return c end
	local pp, v = Md.VistaPropia(mapa)
	local AD = pp and v and rawget(_G, "AlfaDatos")
	local gs = AD and type(AD.GruposMazmorra) == "function" and AD.GruposMazmorra(pp.inst) or nil
	if not gs then return {} end
	local out = {}
	for _, g in ipairs(gs) do
		local x, y = aPlano(v.caja, g.wx, g.wy)
		local si = x >= 0.01 and x <= 0.99 and y >= 0.01 and y <= 0.99
		if si and pp.comun and v.desde and type(g.z) == "number" then si = g.z >= v.desde and g.z < v.hasta end
		if si then out[#out + 1] = { x = x, y = y, z = g.z, total = g.total, enemigos = g.enemigos } end
	end
	enemigosDe[mapa] = out
	return out
end

-- El nombre de un PNJ (lo da el juego; si aún no lo conoce, se le pide y se dice «…»).
local function nombrePnj(id)
	local AD = rawget(_G, "AlfaDatos")
	local n = AD and AD.Nombre and AD.Nombre("pnj", id)
	if type(n) == "string" and n ~= "" then return n end
	if AD and AD.PedirNombre then pcall(AD.PedirNombre, "pnj", id) end
	return nil
end
Md.NombrePnj = nombrePnj

-- Lo que dice un grupo al pasar el ratón -> título, texto
function Md.InfoGrupo(g)
	if type(g) ~= "table" then return nil end
	local lineas = {}
	for _, e in ipairs(g.enemigos or {}) do
		lineas[#lineas + 1] = format("%d × %s", e.n or 1, nombrePnj(e.id) or L["un enemigo que el juego aún no nombra"])
	end
	lineas[#lineas + 1] = K.Tenir("textoTenue", L["Clic: lo que sueltan."])
	return N.Plural(g.total or 1, L["%d enemigo"], L["%d enemigos"]),
		table.concat(lineas, "\n")
end

-- La vista (su índice) donde estás, si el juego da tu posición -> i, wx, wy, z | nil
function Md.VistaDondeEstas(pp)
	if not pp then return nil end
	local wx, wy, z = Md.MiLugarMundo(pp.inst)
	if not wx then return nil end
	return Md.VistaDe(pp, wx, wy, z), wx, wy, z
end

-- La vista de un punto cualquiera de la instancia (1.7.2: también lo pregunta Contraste.lua) -> i
function Md.VistaDe(pp, wx, wy, z)
	if pp.comun then
		local i = 1
		for k, v in ipairs(pp.vistas) do if z and z >= v.desde and z < v.hasta then i = k end end
		return i
	end
	-- (las alas: la más cercana a ti)
	local mejor, d2
	for k, v in ipairs(pp.vistas) do
		local x, y = aPlano(v.caja, wx, wy)
		local dx, dy = (x - 0.5) * v.caja.ancho, (y - 0.5) * v.caja.alto
		local d = dx * dx + dy * dy
		if not d2 or d < d2 then mejor, d2 = k, d end
	end
	return mejor
end

-- Tu lugar en esa vista (0-1) | nil (sin posición del juego o en otra vista).
function Md.PosicionPropia(mapa)
	local pp, v = Md.VistaPropia(mapa)
	if not pp then return nil end
	local i, wx, wy = Md.VistaDondeEstas(pp)
	if not i or i ~= v.i then return nil end
	local x, y = aPlano(v.caja, wx, wy)
	-- 1.8.8 (1, mazmorras): un punto bien fuera del plano (otra ala sin dibujar, una zona sin mapa) ya no se pega al
	-- borde como si fueras tú ahí: no hay lugar que enseñar (Md.SinLugar dice «fuera»).
	if x < -Md.MARGEN_FUERA or x > 1 + Md.MARGEN_FUERA or y < -Md.MARGEN_FUERA or y > 1 + Md.MARGEN_FUERA then
		razonSinLugar = "fuera"
		return nil
	end
	return max(0.01, min(0.99, x)), max(0.01, min(0.99, y))
end
Md.MARGEN_FUERA = 0.1 -- (un poco de orilla sí se perdona: el plano se dibuja con su margen)

-- ¿Hay un plano que enseñar? (el del juego, solo de la mazmorra donde estás, o el de Alfa)
function Md.HayPlano(x)
	if type(x) == "table" then
		if x.arte or x.propio then return true end
		x = x.key
	end
	local actual = D.MazmorraActual and D.MazmorraActual() or nil
	if type(x) ~= "string" then x = actual end
	if type(x) ~= "string" then return false end
	if x == actual then
		local mapa = cmap("GetBestMapForUnit", "player")
		local info = type(mapa) == "number" and infoMapa(mapa)
		if info and tonumber(leer(info.mapType)) == DUNGEON and Md.Arte(mapa) then return true end
	end
	-- (1.7.8: en las de Forever, el plano real del juego)
	return Md.PlanoDe(x) ~= nil
end

---------------------------------------------------------------------------
-- 1.4.0 (44): los jefes en el plano, donde Alfa los conoce. Los datos de
-- Alfa no traen dónde está cada jefe por dentro, así que se aprende: al
-- empezar un encuentro (ENCOUNTER_START) con el plano de la mazmorra y tu
-- posición a la mano, ese lugar queda guardado para la cuenta
-- (AlfaNucleoDB.mazmorras.jefesPlano[mapa][jefe] = { x, y }). La siguiente
-- vez, el plano marca a cada jefe que ya conoce con su calavera y su nombre
-- (palomita si ya lo vencieron esta vez). Sin posición del juego, nada se
-- inventa. Nada se lee en combate más que el evento y tu posición (sin
-- secretos: N.Secreto).
--   Md.Jefes(mapa) -> { { nombre, x, y }, ... }   Md.Aprender(mapa, nombre, x, y)
---------------------------------------------------------------------------
local function guardados()
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.jefesPlano) ~= "table" then d.jefesPlano = {} end
	return d.jefesPlano
end

function Md.Aprender(mapa, nombre, x, y)
	if (N.Secreto and N.Secreto(nombre)) or type(mapa) ~= "number" or type(nombre) ~= "string" or nombre == "" then return false end
	if type(x) ~= "number" or type(y) ~= "number" then return false end
	local g = guardados()
	g[mapa] = type(g[mapa]) == "table" and g[mapa] or {}
	g[mapa][nombre] = { x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000 }
	return true
end

function Md.Jefes(mapa)
	local out = {}
	local g = mapa and guardados()[mapa]
	if type(g) ~= "table" then return out end
	for nombre, p in pairs(g) do
		if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then out[#out + 1] = { nombre = nombre, x = tonumber(p.x), y = tonumber(p.y) } end
	end
	table.sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

local function rumbo()
	if not GetPlayerFacing then return nil end
	local ok, f = pcall(GetPlayerFacing)
	if not ok or (N.Secreto and N.Secreto(f)) then return nil end
	return tonumber(f)
end

-- «Vas entre el jefe 3 y el 4» (o lo que toque).
-- 1.5.7 (H3): con los jefes de ESTA vuelta (Bj.Cuenta / Bj.Siguiente) y sin
-- decir que ya cayeron todos si no se sabe cuántos son.
function Md.TextoAvance(key)
	if type(key) ~= "string" then return nil end
	local Bj = M.Brujula
	if not (Bj and Bj.Cuenta and Bj.Siguiente) then return nil end
	local j, i = Bj.Siguiente(key)
	local v, total = Bj.Cuenta(key)
	if not total or total == 0 then
		if v > 0 then return format(L["Alfa aprende sus jefes al pelear con ellos: llevas %d."], v) end
		return nil
	end
	if not j then
		if v >= total then return L["Ya vencieron a todos sus jefes."] end
		return format(L["Llevan %d de %d: los que faltan, Alfa los aprende al pelear con ellos."], v, total)
	end
	if v == 0 or (i or 1) <= 1 then return L["Vas camino al primer jefe."] end
	return format(L["Vas entre el jefe %d y el %d (%d de %d vencidos)."], i - 1, i, v, total)
end

-- 1.4.5 (6): lo que dice un pin al pasar el ratón: si ya cayó o es el
-- siguiente, y su consejo para tu papel (AntesDelJefe.lua, Aj.ConsejoJefe).
local PAPEL = { tanque = "Tanque", cura = "Cura", dano = "Daño" }
function Md.InfoPin(plano, pin)
	if type(pin) ~= "table" then return nil end
	local titulo = pin.nombre or "?"
	if pin.final then titulo = format(L["%s (jefe final)"], titulo) end
	local partes = {}
	if pin.vencido then partes[#partes + 1] = K.Tenir("exito", L["Ya cayó."])
	elseif pin.siguiente then partes[#partes + 1] = K.Tenir("acento", L["Es el siguiente."]) end
	-- 1.7.8 (mapa): cuándo cayó en esta vuelta y de dónde sale su lugar.
	if pin.vencido and pin.cayo and M.Brujula and M.Brujula.Reloj then
		partes[#partes + 1] = format(L["Cayó a los %s de esta vuelta."], M.Brujula.Reloj(pin.cayo))
	end
	if pin.de == "tuyo" then partes[#partes + 1] = L["Este lugar lo pusiste tú."] .. " " .. K.Tenir("textoTenue", L["Mayús + clic derecho: volver al de antes."])
	elseif pin.de == "marca" then partes[#partes + 1] = L["Su lugar es aproximado."] .. " " .. K.Tenir("textoTenue", L["Mayús + arrastrar: moverlo."]) end
	if pin.aprendido then partes[#partes + 1] = L["Alfa aprendió su lugar al pelear con él."] .. " " .. L["Es aproximado."] end
	if pin.invocado then partes[#partes + 1] = L["No está desde el principio: aparece aquí durante la visita."] end
	-- 1.5.7 (H2): en el plano de Alfa, su nivel y si hay que subir o bajar desde el anterior.
	if pin.nivelNombre then partes[#partes + 1] = format(L["Está en otro nivel: %s."], pin.nivelNombre) end
	if pin.altura == "sube" then partes[#partes + 1] = L["Desde el jefe anterior, hay que subir."]
	elseif pin.altura == "baja" then partes[#partes + 1] = L["Desde el jefe anterior, hay que bajar."] end
	local Aj = M.AntesDelJefe
	local c, papel
	if pin.jefe and Aj and Aj.ConsejoJefe then c, papel = Aj.ConsejoJefe(plano and plano.key, pin.jefe) end
	if c then
		partes[#partes + 1] = K.Tenir("acento", papel and format(L["Para ti (%s):"], L[PAPEL[papel]]) or L["Para todos:"]) .. "\n" .. c
	elseif pin.jefe then
		partes[#partes + 1] = L["Alfa aún no tiene consejos para este jefe."]
	end
	if pin.jefe or pin.dungeon then partes[#partes + 1] = K.Tenir("textoTenue", L["Clic: lo que suelta y el jefe en 3D."]) end
	return titulo, table.concat(partes, "\n")
end

---------------------------------------------------------------------------
-- 1.7.8 (mapa): una mazmorra que Alfa no conoce (ni en sus datos ni aprendida).
-- La M abre igual el mapa de Alfa, con lo honesto: su nombre (del juego) y los jefes
-- de ESTA visita, en el orden en que pelearon, con su nombre si el juego lo dio sin
-- secreto. Solo en memoria (se olvida al salir).
--   Md.InstanciaDesconocida() -> nombre | nil, tipo, mapa | nil (solo party o raid)
--   Md.Visita() -> { inst, jefes = { { enc, nombre | nil, vencido } } } | nil
---------------------------------------------------------------------------
local TIPOS_MAZMORRA = { party = true, raid = true }
function Md.InstanciaDesconocida()
	local f = rawget(_G, "GetInstanceInfo")
	if type(f) ~= "function" then return nil end
	local ok, nom, tipo, _, _, _, _, _, inst = pcall(f)
	if not ok then return nil end
	tipo = leer(tipo)
	if not TIPOS_MAZMORRA[tipo] then return nil, tipo end
	nom = leer(nom)
	if type(nom) ~= "string" or nom == "" then nom = nil end
	inst = tonumber(leer(inst))
	return nom, tipo, inst
end

local visita = nil
function Md.Visita() return visita end
local function anotarVisita(enc, nombre, vencido)
	enc = N.LeerNumero(enc)
	if not enc or not enInstancia() or D.MazmorraActual() then return end
	local _, _, inst = Md.InstanciaDesconocida()
	if not visita or visita.inst ~= inst then visita = { inst = inst, jefes = {} } end
	local j
	for _, x in ipairs(visita.jefes) do if x.enc == enc then j = x end end
	if not j then
		if #visita.jefes >= 40 then return end
		j = { enc = enc }
		visita.jefes[#visita.jefes + 1] = j
	end
	if not (N.Secreto and N.Secreto(nombre)) and type(nombre) == "string" and nombre ~= "" and #nombre <= 60 then j.nombre = nombre end
	if vencido then j.vencido = true end
end
Md.AnotarVisita = anotarVisita
N.Evento("ENCOUNTER_START", function(_, enc, nombre) anotarVisita(enc, nombre, false) end)
N.Evento("ENCOUNTER_END", function(_, enc, nombre, _, _, exito)
	exito = N.LeerNumero(exito)
	anotarVisita(enc, nombre, exito == 1)
end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	-- (fuera de una mazmorra desconocida, la visita se olvida)
	if visita and not (enInstancia() and not D.MazmorraActual()) then visita = nil end
end)

-- «1. Nombre ✓  2. Jefe 2» -> texto corto con lo de esta visita | nil
function Md.TextoVisita()
	if not (visita and #visita.jefes > 0) then return nil end
	local partes = {}
	for i, j in ipairs(visita.jefes) do
		local nombre = j.nombre or format(L["Jefe %d"], i)
		partes[#partes + 1] = j.vencido and K.Tenir("exito", format(L["%d. %s (vencido)"], i, nombre)) or format("%d. %s", i, nombre)
	end
	return table.concat(partes, "   ")
end

-- Todo junto -> { dentro, key, nombre, mapa (de la mazmorra) | nil, pisos, piso, arte, x, y }
-- 1.5.7 (H2): sin plano del juego, el de Alfa (s.propio = pp): sus pisos son sus
-- niveles o sus alas y s.mapa es donde estás (tu posición si el juego la da; si
-- no, donde está el siguiente jefe).
function Md.Leer(verMapa)
	local s = { dentro = false }
	local dentro = enInstancia()
	s.key = dentro and D.MazmorraActual() or nil
	s.dentro = dentro and s.key ~= nil
	if s.key then s.nombre = D.Nombre(s.key) end
	-- 1.7.8 (mapa): dentro, el nombre que da el juego (en una de Forever los datos solo saben
	-- «Instancia 3065»).
	if s.dentro then
		local nom = Md.InstanciaDesconocida()
		if nom and not (M.Partes and M.Partes.De(s.key)) then s.nombre = nom end -- (1.9.6: de una parte, el de la parte)
	end
	-- 1.7.8 (mapa): una mazmorra que Alfa no conoce (s.otra): su nombre del juego y lo que pasó en
	-- esta visita; la M también abre el de Alfa (nunca el mapa del mundo).
	if dentro and not s.key then
		local nom, tipo, inst = Md.InstanciaDesconocida()
		if nom or inst then s.otra, s.nombre, s.inst = true, nom, inst end
		s.tipoInst = tipo
	end
	local mapa = cmap("GetBestMapForUnit", "player")
	local info = type(mapa) == "number" and infoMapa(mapa)
	if info and tonumber(leer(info.mapType)) == DUNGEON then s.mapa = mapa end
	if s.mapa then
		s.pisos = Md.Pisos(s.mapa)
		for i, p in ipairs(s.pisos) do if p.mapa == s.mapa then s.piso = i end end
	else
		s.pisos = {}
		-- (1.7.8: en las de Forever, el plano real del juego; si no, el de Alfa)
		local pp = s.dentro and Md.PlanoDe(s.key) or nil
		-- (el del juego, si lo hay, manda; si no hay arte del juego en ese mapa, el de Alfa)
		if pp then
			s.propio = pp
			s.juego = pp.juego or nil
			for i, v in ipairs(pp.vistas) do
				s.pisos[i] = { mapa = v.mapa, nombre = v.nombre, altura = v.tipo == "nivel" and i or 0, tipo = v.tipo }
			end
			local aqui = Md.VistaDondeEstas(pp)
			s.real = aqui ~= nil or nil
			if not aqui then
				local Bj = M.Brujula
				local j = Bj and Bj.Siguiente and Bj.Siguiente(s.key) or nil
				local q = j and pp.jefes[j.id]
				aqui = q and q.vista or (pp.entrada and pp.entrada.vista) or 1
			end
			s.piso = aqui
			s.mapa = pp.vistas[aqui] and pp.vistas[aqui].mapa or pp.vistas[1].mapa
		end
	end
	if s.propio and verMapa and Md.VistaPropia(verMapa) ~= s.propio then verMapa = nil end
	s.ver = verMapa or s.mapa
	s.arte = s.ver and (Md.Arte(s.ver) or Md.ArtePropio(s.ver)) or nil
	if s.mapa and s.ver == s.mapa then s.x, s.y = Md.Posicion(s.mapa) end
	return s
end

---------------------------------------------------------------------------
-- El plano: zoom con la rueda, arrastrar, centrar
---------------------------------------------------------------------------
-- Todos los planos (el de la ventana y los del Escritorio): en combate
-- ninguno toma el ratón (1.3.9, revisión 11).
local planos = setmetatable({}, { __mode = "k" })
-- 1.7.0: el clic de un punto también llega al plano (para arrastrarlo). Esto el juego no lo deja tocar en pelea en
-- ningún marco: el punto que se arma peleando lo recibe al salir de la pelea (ratonPlano).
local function pasarClics(m)
	if m.alfaPasa or enCombate() or not m.SetPropagateMouseClicks then return end
	pcall(m.SetPropagateMouseClicks, m, true)
	m.alfaPasa = true
end
local function ratonPlano(c, si)
	if not si then
		c.arrastre = nil
		if c.SetScript then c:SetScript("OnUpdate", nil) end
		if c.CancelarMover then c:CancelarMover() end -- (1.7.8: mover un jefe o ponerlo se cancela en pelea)
		c.poniendo = nil
	end
	c:EnableMouse(si)
	if c.EnableMouseWheel then c:EnableMouseWheel(si) end
	-- 1.4.5 (6): los pines de los jefes (su consejo al pasar el ratón) tampoco en combate.
	for _, l in ipairs({ c.jefes or {}, c.enemigos or {}, c.marcas or {} }) do -- (los enemigos: 1.7.0, M4; tus marcas: 1.7.8)
		for _, m in ipairs(l) do
			if si then pasarClics(m) end
			m:EnableMouse(si)
		end
	end
end

local function mayus() return IsShiftKeyDown and IsShiftKeyDown() and true or false end
Md.Mayus = mayus

-- 1.7.8 (mapa, tercera vuelta): el brillo de una marca del plano, como lo que Toxic dibujó sobre su
-- captura: verde fosforescente el jefe que sigue (late), amarillo los que faltan, azul tú.
-- Una textura tiene UNA opacidad (el alfa de su color es su SetAlpha): solo se pinta con el color.
local BRILLO = "Interface\\AddOns\\Alfa_Mazmorras\\Media\\brillo"
Md.TONOS = { verde = { 0.45, 1, 0.25, 0.95 }, amarillo = { 1, 0.86, 0.12, 0.75 }, azul = { 0.3, 0.85, 1, 0.95 }, marca = { 0.75, 0.55, 1, 0.7 } }
Md.ENFOQUE = 3
function Md.Brillo(m)
	local t = m:CreateTexture(nil, "BACKGROUND")
	t:SetTexture(BRILLO)
	if t.SetBlendMode then t:SetBlendMode("ADD") end
	t:SetPoint("CENTER", m, "CENTER", 0, 0)
	t:Hide()
	local ag = t.CreateAnimationGroup and t:CreateAnimationGroup() or nil
	if ag then
		ag:SetLooping("BOUNCE")
		local a = ag:CreateAnimation("Alpha")
		a:SetFromAlpha(0.35)
		a:SetToAlpha(1)
		a:SetDuration(0.75)
		if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
	end
	m.Brillo, m.BrilloLatido = t, ag
	return t
end
-- tono: "verde" | "amarillo" | "azul" | "marca" | nil (sin brillo)
function Md.PintarBrillo(m, tono, tam, latir)
	local t = m and m.Brillo
	if not t then return end
	local c = tono and Md.TONOS[tono]
	m.alfaBrillo = c and tono or nil
	if not c then
		K.Latir(m.BrilloLatido, false)
		t:Hide()
		return
	end
	t:SetSize(max(8, tam or 40), max(8, tam or 40))
	t:SetVertexColor(c[1], c[2], c[3], c[4])
	t:Show()
	K.Latir(m.BrilloLatido, latir and true or false)
end

-- 1.7.2 (33): lo que mide un nombre del plano, en un renglón y en dos, y con su número (al margen):
-- una vez por texto y por letra, no en cada acercamiento. -> el item que acomoda Rotulos.lua:
--   { w, h, t1 } { w2, h2, t2 } (en dos) { wm, hm, tm } { wm2, hm2, tm2 } (al margen)
local ANCLA = { LEFT = "TOPLEFT", RIGHT = "TOPRIGHT", CENTER = "TOP" }
local function ponerRotulo(fs, it, texto, lienzo, R)
	local c, al = it.caja, it.alinear or "CENTER"
	fs:SetWordWrap(it.dos and true or false) -- (el salto de renglón ya va en el texto)
	fs:SetJustifyH(al)
	K.Escribir(fs, texto)
	-- (al margen casi siempre sobra lugar hacia afuera: unos pixeles de más y ninguna letra se corta)
	local sobra = it.lugar == "margen" and max(0, min(8, al == "RIGHT" and c[1] - R.x0 or R.x1 - c[3])) or 0
	fs:SetWidth(c[3] - c[1] + sobra)
	fs:ClearAllPoints()
	fs:SetPoint(ANCLA[al], lienzo, "TOPLEFT", (al == "LEFT" and c[1]) or (al == "RIGHT" and c[3]) or (c[1] + c[3]) / 2, -c[2])
end
local function anchoDe(fs, texto)
	K.Escribir(fs, texto)
	fs:SetWidth(0)
	-- (un respiro de 3 %: con la ventana a escala, la letra dibujada mide un pelo más de lo
	-- que dice la medida y el nombre salía «(jefe fin…»)
	return floor(K.AnchoTexto(fs) * 1.03 + 2)
end
-- En dos renglones parejos, por el espacio de en medio (el chino casi nunca lleva: se queda en uno).
local function partir(texto)
	local mejor, corte
	for i in texto:gmatch("() ") do
		local l = max(K.AnchoEstimado(texto:sub(1, i - 1), 11), K.AnchoEstimado(texto:sub(i + 1), 11))
		if not mejor or l < mejor then mejor, corte = l, i end
	end
	if corte then return texto:sub(1, corte - 1), texto:sub(corte + 1) end
end
local DOS_RENGLONES = 80 -- un nombre más corto que esto no se parte
local function medirRotulo(fs, texto, num, it)
	if it and it.t1 == texto and it.num == num and it.gen == K.genPintado then return it end
	it = { t1 = texto, num = num, gen = K.genPintado, w = 1, h = 12, wm = 1, hm = 12 }
	if texto == "" then K.Escribir(fs, "") return it end
	fs:SetWordWrap(false)
	it.w, it.h = anchoDe(fs, texto), K.num(K.AltoTexto(fs), 12)
	local prefijo = num ~= "" and (num .. " · ") or ""
	it.tm, it.wm, it.hm = prefijo .. texto, it.w, it.h
	if prefijo ~= "" then it.wm = anchoDe(fs, it.tm) end
	local a, b = nil, nil
	if it.w > DOS_RENGLONES then a, b = partir(texto) end
	if a then
		local wb = anchoDe(fs, b)
		it.w2, it.t2 = max(anchoDe(fs, a), wb), a .. "\n" .. b
		it.wm2, it.tm2 = max(prefijo ~= "" and anchoDe(fs, prefijo .. a) or it.w2, wb), prefijo .. a .. "\n" .. b
		fs:SetWordWrap(true)
		K.Escribir(fs, it.t2)
		fs:SetWidth(it.w2)
		it.h2 = max(it.h * 2, K.num(K.AltoTexto(fs), 24))
		it.hm2 = it.h2
	end
	return it
end

local function crearPlano(padre)
	local c = CreateFrame("Frame", nil, padre)
	planos[c] = true
	c.caja = K.Caja(c, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	if c.SetClipsChildren then c:SetClipsChildren(true) end
	c.Lienzo = CreateFrame("Frame", nil, c)
	c.Lienzo:SetSize(10, 10)
	-- 1.7.2 (33): los letreros, en su propia capa sobre los puntos rojos (y hasta el margen del plano).
	c.Letreros = CreateFrame("Frame", nil, c.Lienzo)
	c.Letreros:SetAllPoints(c.Lienzo)
	c.piezas = {}
	c.zoom, c.ox, c.oy = 1, 0, 0
	c.Flecha = K.Icono(c.Lienzo, "ic-flecha", 22, "acento", "OVERLAY")
	c.Flecha:Hide()
	c.Vacio = K.Vacio(c, { lobo = "atento", titulo = "", texto = "" })
	c.Vacio:Hide()
	function c:Medidas()
		local w, h = K.num(self:GetWidth(), 1), K.num(self:GetHeight(), 1)
		local a = self.arte
		if not a then return w, h, 0, 0 end
		local s0 = min(w / a.ancho, h / a.alto)
		return w, h, a.ancho * s0 * self.zoom, a.alto * s0 * self.zoom
	end
	function c:Limitar()
		local w, h, lw, lh = self:Medidas()
		local mx, my = max(0, (lw - w) / 2), max(0, (lh - h) / 2)
		self.ox = max(-mx, min(mx, self.ox))
		self.oy = max(-my, min(my, self.oy))
	end
	-- 1.5.7 (H9): al arrastrar solo se mueve el lienzo (los pines, el camino y las
	-- marcas son sus hijos): nada se recoloca en cada cuadro.
	function c:Mover()
		if not self.arte then return end
		self:Limitar()
		self.Lienzo:ClearAllPoints()
		self.Lienzo:SetPoint("CENTER", self, "CENTER", self.ox, self.oy)
	end
	-- 1.5.7 (H2): el fondo del plano de Alfa: una rejilla tenue (sin arte del juego).
	c.rejilla = {}
	function c:PonerRejilla(lw, lh)
		local a = self.arte
		local n = 0
		if a and a.propio and not a.juego then
			local paso = max(24, min(lw, lh) / 6)
			local r, g, b = K.Color("linea")
			local function linea(vertical, pos)
				n = n + 1
				local t = self.rejilla[n] or self.Lienzo:CreateTexture(nil, "BACKGROUND", nil, 1)
				self.rejilla[n] = t
				t:SetTexture("Interface\\Buttons\\WHITE8X8")
				t:SetVertexColor(r or 1, g or 1, b or 1, 0.16)
				t:ClearAllPoints()
				if vertical then
					t:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", pos, 0)
					t:SetSize(1, max(1, lh))
				else
					t:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", 0, -pos)
					t:SetSize(max(1, lw), 1)
				end
				t:Show()
			end
			-- (con su orilla: el plano es un tablero, no unas líneas sueltas)
			local cx, cy = max(1, floor(lw / paso + 0.5)), max(1, floor(lh / paso + 0.5))
			for i = 0, min(cx, 30) do linea(true, min(lw - 1, floor(i * lw / cx + 0.5))) end
			for i = 0, min(cy, 30) do linea(false, min(lh - 1, floor(i * lh / cy + 0.5))) end
		end
		for i = n + 1, #self.rejilla do self.rejilla[i]:Hide() end
	end
	function c:Colocar()
		local a = self.arte
		if not a then self.Lienzo:Hide() return end
		self:Limitar()
		local _, _, lw, lh = self:Medidas()
		self.Lienzo:ClearAllPoints()
		self.Lienzo:SetPoint("CENTER", self, "CENTER", self.ox, self.oy)
		self.Lienzo:SetSize(max(1, lw), max(1, lh))
		self:PonerRejilla(lw, lh)
		self.colocados = (self.colocados or 0) + 1
		local s = lw / a.ancho
		local cols = ceil(a.ancho / a.tw)
		local lista = a.juego and a.juego.piezas
		for i, t in ipairs(self.piezas) do
			if t:IsShown() and lista then
				-- 1.7.8 (mapa): cada pieza del juego en su lugar, recortada al recuadro del plano.
				local p = lista[i]
				local l, r = max(0, p.x), min(a.ancho, p.x + p.lado)
				local tp, b = max(0, p.y), min(a.alto, p.y + p.lado)
				t:ClearAllPoints()
				if p and r > l and b > tp then
					t:SetAlpha(1)
					t:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", l * s, -tp * s)
					t:SetSize(max(1, (r - l) * s), max(1, (b - tp) * s))
					t:SetTexCoord((l - p.x) / p.lado, (r - p.x) / p.lado, (tp - p.y) / p.lado, (b - p.y) / p.lado)
				else
					t:SetAlpha(0)
				end
			elseif t:IsShown() then
				local col, fila = (i - 1) % cols, floor((i - 1) / cols)
				-- La última columna y la última fila se recortan al borde del plano.
				local fw = min(1, (a.ancho - col * a.tw) / a.tw)
				local fh = min(1, (a.alto - fila * a.th) / a.th)
				t:ClearAllPoints()
				if fw <= 0 or fh <= 0 then
					t:SetAlpha(0)
				else
					t:SetAlpha(1)
					t:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", col * a.tw * s, -fila * a.th * s)
					t:SetSize(a.tw * s * fw, a.th * s * fh)
					t:SetTexCoord(0, fw, 0, fh)
				end
			end
		end
		self.Lienzo:Show()
		self:PonerFlecha()
		self:PonerEnemigos(lw, lh)
		self:PonerMarcas(lw, lh)
		self:PonerJefes()
	end
	-- 1.4.0 (44): las calaveras de los jefes que Alfa ya conoce en este plano.
	c.jefes = {}
	-- 1.4.3: los jefes que el juego marca en el plano (Brujula.lua, Bj.Pines),
	-- numerados en su orden: el siguiente resalta, los que cayeron se apagan
	-- con su palomita y el jefe final va más grande. Entre ellos, el camino
	-- punteado; y «Estás por aquí» donde Alfa cree que vas (Bj.Donde).
	c.puntos = {}
	function c:PonerJefes()
		local Bj = M.Brujula
		local lista = (self.arte and self.mapaArte and Bj and Bj.Pines(self.mapaArte, self.key)) or (self.arte and self.mapaArte and Md.Jefes(self.mapaArte)) or {}
		self.pines = lista
		local _, _, lw, lh = self:Medidas()
		-- 1.7.2 (33): con jefes casi encimados, calaveras más chicas (si no, se tapan entre ellas).
		local cerca
		for a = 1, #lista do
			for b = a + 1, #lista do
				local dx, dy = (lista[a].x - lista[b].x) * lw, (lista[a].y - lista[b].y) * lh
				local d = dx * dx + dy * dy
				if not cerca or d < cerca then cerca = d end
			end
		end
		local achica = cerca and cerca < 17 * 17 and 0.75 or 1
		for i, j in ipairs(lista) do
			local m = self.jefes[i]
			if not m then
				m = CreateFrame("Frame", nil, self.Lienzo)
				m:SetSize(18, 18)
				-- 1.5.7 (H9): la calavera propia (ic-jefe), no la mira de «Centrar en mí».
				m.Icono = K.Icono(m, "ic-jefe", 16, "texto", "OVERLAY")
				m.Icono:SetPoint("CENTER")
				-- 1.7.8 (mapa, tercera vuelta): su brillo, como las marcas de Toxic (Md.Brillo).
				Md.Brillo(m)
				m.Numero = K.Texto(self.Letreros, "pequeno", "texto")
				m.Numero:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 6, -4)
				m.Listo = K.Icono(m, "ic-exito", 12, "exito", "OVERLAY")
				m.Listo:SetPoint("TOPRIGHT", m, "TOPRIGHT", 6, 4)
				m.Nombre = K.Texto(self.Letreros, "pequeno", "texto")
				-- (1.7.0, M2: el nombre puede ir escondido si no cabe sin encimarse: lo dice su globo)
				m:SetScript("OnShow", function(me) me.Nombre:SetShown(not me.sinNombre) if me.alfaNum then me.Numero:Show() end end)
				m:SetScript("OnHide", function(me) me.Nombre:Hide() me.Numero:Hide() end)
				-- 1.4.5 (6): al pasar el ratón, su consejo para tu papel.
				if K.ConInfo then K.ConInfo(m, function(me) return Md.InfoPin(me.plano, me.pin) end) end
				-- 1.4.6 (mapa): un clic (no un arrastre del plano) abre lo que suelta y
				-- el jefe en 3D (PinJefe.lua). Los scripts antes de EnableMouse (1.4.1).
				m:SetScript("OnMouseDown", function(me, boton)
					local pl = me.plano
					-- 1.7.8 (mapa): Mayús + arrastrar mueve al jefe (su lugar queda guardado: Md.PonerJefe).
					if boton == "LeftButton" and pl and mayus() and not enCombate() then
						me.alfaClic = nil
						pl:EmpezarMover(me)
						return
					end
					me.alfaClic = (boton == "LeftButton" and pl) and { ox = pl.ox or 0, oy = pl.oy or 0 } or nil
				end)
				m:SetScript("OnMouseUp", function(me, boton)
					local c = me.alfaClic
					me.alfaClic = nil
					local pl = me.plano
					if pl and pl.moviendo == me then pl:SoltarMover() return end
					-- (Mayús + clic derecho: el jefe vuelve al lugar de antes)
					if boton == "RightButton" and pl and mayus() and not enCombate() then pl:RegresarJefe(me.pin) return end
					if not c or boton ~= "LeftButton" or enCombate() then return end
					if pl and (math.abs((pl.ox or 0) - c.ox) > 4 or math.abs((pl.oy or 0) - c.oy) > 4) then return end
					local Pj = M.PinJefe
					if Pj and Pj.Alternar then Pj.Alternar(pl, me.pin) end
				end)
				pasarClics(m)
				m:EnableMouse(not enCombate())
				m.plano = self
				self.jefes[i] = m
			end
			m.pin = j
			local tam = floor((j.final and 28 or (j.siguiente and 26 or 22)) * achica)
			m:SetSize(tam, tam)
			m.alfaTam = tam
			m:SetFrameLevel(self.Lienzo:GetFrameLevel() + 4) -- (sobre los puntos de los enemigos)
			m.Icono:SetSize(tam - 2, tam - 2)
			-- 1.5.7 (H9): los pendientes en el color del texto (el rojo se leía como peligro);
			-- el siguiente resaltado, el final dorado y los vencidos apagados con su palomita.
			K.SetIcono(m.Icono, "ic-jefe", j.vencido and "textoTenue" or (j.siguiente and "acento" or (j.final and "oro" or "texto")))
			-- (los de otro nivel del plano de Alfa, tenues)
			m:SetAlpha(j.tenue and 0.3 or (j.vencido and 0.6 or 1))
			m.Listo:SetShown(j.vencido and true or false)
			-- 1.7.8 (mapa): el siguiente brilla en verde y late; los que faltan, en amarillo; los vencidos, sin brillo.
			local resaltado = self.resaltado ~= nil and self.resaltado == claveJefe(j.jefe)
			local tono
			if j.vencido or j.tenue then tono = resaltado and "amarillo" or nil
			else tono = j.siguiente and "verde" or "amarillo" end
			Md.PintarBrillo(m, tono, tam * (resaltado and 3 or 2.3), (j.siguiente and not j.vencido) or resaltado)
			-- 1.5.7 (H9): el número siempre (en modo historia se esconde el nombre, no el orden).
			local num = (j.orden and j.orden < 50) and tostring(j.orden) or ""
			K.Escribir(m.Numero, num)
			m.alfaNum = num ~= "" or nil
			m.Numero:SetShown(num ~= "")
			m.Numero:SetAlpha(j.tenue and 0.4 or 1)
			m:ClearAllPoints()
			m:SetPoint("CENTER", self.Lienzo, "TOPLEFT", j.x * lw, -j.y * lh)
			-- (en modo historia, el que aún no vences va sin nombre: su número basta en el plano)
			local nombre = j.oculto and "" or j.nombre
			if j.final and not j.oculto then nombre = format(L["%s (jefe final)"], nombre) end
			-- 1.7.0 (M5): lo que Alfa aprendió al pelear, siempre dicho como aproximado.
			if j.aprendido and j.propio then nombre = nombre ~= "" and format(L["%s (aprox.)"], nombre) or L["aprox."] end
			K.ColorTexto(m.Nombre, j.siguiente and "acento" or ((j.vencido or j.oculto or j.tenue) and "textoTenue" or "texto"))
			m.alfaItem = medirRotulo(m.Nombre, nombre, num, m.alfaItem)
			m.Nombre:SetAlpha(j.tenue and 0.4 or 1)
			m:Show()
		end
		for i = #lista + 1, #self.jefes do self.jefes[i]:Hide() end
		-- 1.4.5 (7): la entrada, y el camino empieza en ella.
		local ruta = lista
		local Bj = M.Brujula
		local ex, ey, de
		if Bj and Bj.Entrada and self.arte and self.mapaArte then ex, ey, de = Bj.Entrada(self.mapaArte) end
		self.entrada = ex and { x = ex, y = ey, fuente = de } or nil
		self:PonerEntrada(lw, lh)
		if ex and #lista > 0 then
			ruta = { { x = ex, y = ey } }
			for _, p in ipairs(lista) do ruta[#ruta + 1] = p end
		end
		self:PonerCamino(ruta, lw, lh)
		self:PonerAqui(lista, lw, lh)
		self:AcomodarNombres(lw, lh)
	end
	-- 1.7.0 (M2): los nombres de los jefes no se enciman a ningún zoom; los que importan más eligen
	-- lugar primero (el siguiente, el final, los que faltan).
	local function prioridad(j)
		if j.siguiente and not j.tenue then return 1 end
		if j.final and not j.tenue then return 2 end
		if j.tenue then return 5 end
		return j.vencido and 4 or 3
	end
	-- Las guías (del nombre a su calavera, cuando va al margen o en un hueco).
	c.guias = {}
	local function guia(self, i, it, lw, rol, alfa)
		local l = self.guias[i]
		if not l then
			l = self.Lienzo:CreateLine(nil, "ARTWORK", nil, 7)
			l:SetColorTexture(1, 1, 1, 1)
			l:SetThickness(1.5)
			self.guias[i] = l
		end
		-- (sale del borde de la calavera, no de en medio)
		local dx, dy = it.gx - it.px, it.gy - it.py
		local d = math.sqrt(dx * dx + dy * dy)
		local r = min(d, it.t / 2 + 1)
		local ux, uy = d > 0 and dx / d * r or 0, d > 0 and dy / d * r or 0
		l:SetStartPoint("TOPLEFT", self.Lienzo, it.px + ux, -(it.py + uy))
		l:SetEndPoint("TOPLEFT", self.Lienzo, it.gx, -it.gy)
		local R, G, B = K.Color(rol)
		l:SetVertexColor(R or 1, G or 1, B or 1)
		l:SetAlpha(alfa)
		l:Show()
	end
	-- 1.7.2 (33): el acomodo es de Rotulos.lua: junto a su calavera si ahí no tapa nada; si no, al
	-- margen del plano con su número y una guía. «Entrada» y «Estás por aquí» buscan lugar igual.
	local items, muros, puntos = {}, {}, {}
	function c:AcomodarNombres(lw, lh)
		local w, h = self:Medidas()
		wipe(items) wipe(muros) wipe(puntos)
		for _, f in ipairs({ self.Entrada or false, self.Aqui or false }) do
			if f and f:IsShown() and f.alfaItem then
				local it = f.alfaItem
				it.texto, it.prioridad, it.orden = f.Texto, 0, #items
				items[#items + 1] = it
				muros[#muros + 1] = { it.px - it.t / 2, it.py - it.t / 2, it.px + it.t / 2, it.py + it.t / 2, dueno = it }
			end
		end
		for _, m in ipairs(self.jefes) do
			if m:IsShown() and m.pin then
				local px, py, t = m.pin.x * lw, m.pin.y * lh, m.alfaTam or 22
				local it = m.alfaItem
				it.px, it.py, it.t, it.texto, it.pin = px, py, t, m.Nombre, m
				it.prioridad, it.orden = prioridad(m.pin), tonumber(m.pin.orden) or 0
				-- (la calavera con su número abajo a la derecha y su palomita arriba)
				muros[#muros + 1] = { px - t / 2, py - t / 2 - 4, px + t / 2 + 6, py + t / 2 + 4, dueno = it }
				m.sinNombre, m.alfaLugar = nil, nil
				if it.w > 1 then items[#items + 1] = it else m.Nombre:Hide() end
			end
		end
		for _, m in ipairs(self.enemigos) do
			if m:IsShown() and m.grupo then
				local n = #puntos
				puntos[n + 1], puntos[n + 2], puntos[n + 3] = m.grupo.x * lw, m.grupo.y * lh, (m.alfaTam or 8) / 2
			end
		end
		-- (hasta dónde se escribe: lo que se ve del recuadro, o el plano entero si ya es más grande)
		local mx, my = max(0, (w - lw) / 2 - 4), max(0, (h - lh) / 2 - 2)
		self.Letreros:ClearAllPoints()
		self.Letreros:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", -mx - 2, my)
		self.Letreros:SetPoint("BOTTOMRIGHT", self.Lienzo, "BOTTOMRIGHT", mx + 2, -my)
		self.Letreros:SetFrameLevel(self.Lienzo:GetFrameLevel() + 3) -- (sobre los puntos, bajo las calaveras)
		local R = { lw = lw, lh = lh, x0 = -mx - 2, x1 = lw + mx + 2, y0 = -my, y1 = lh + my }
		self.nombresEscondidos = M.Rotulos.Acomodar(items, muros, puntos, R)
		local nGuias = 0
		for _, it in ipairs(items) do
			local fs, m = it.texto, it.pin
			if m then m.alfaLugar, m.sinNombre = it.lugar, not it.lugar or nil end
			if it.lugar then
				local margen = it.lugar ~= "cerca"
				ponerRotulo(fs, it, it.dos and (margen and it.tm2 or it.t2) or (margen and it.tm or it.t1), self.Lienzo, R)
				if it.gx then
					nGuias = nGuias + 1
					local j = m and m.pin
					guia(self, nGuias, it, lw, (not j and it.rol) or (j.siguiente and "acento") or "textoSuave", (j and j.tenue and 0.3) or (j and not j.siguiente and 0.5) or 0.8)
				end
			end
			if not it.lugar then K.Escribir(fs, it.t1) end -- (escondido, pero dice su nombre entero)
			fs:SetShown(it.lugar ~= nil)
		end
		for i = nGuias + 1, #self.guias do self.guias[i]:Hide() end
	end
	-- 1.7.0 (M4): los grupos de enemigos (Alfa_Datos_Botin, Grupos.lua: las mismas yardas que los
	-- jefes) como puntos chicos debajo de las calaveras; clic = lo que sueltan (PinJefe.lua).
	c.enemigos = {}
	function c:PonerEnemigos(lw, lh)
		local lista = (self.propio and N.Get(D.ID, "planoEnemigos") ~= false and Md.EnemigosVista(self.mapaArte)) or {}
		self.grupos = lista
		for i, g in ipairs(lista) do
			local m = self.enemigos[i]
			if not m then
				m = CreateFrame("Frame", nil, self.Lienzo)
				m.Punto = m:CreateTexture(nil, "ARTWORK")
				m.Punto:SetTexture(K.Ruta("circle"))
				m.Punto:SetAllPoints()
				if K.ConInfo then K.ConInfo(m, function(me) return Md.InfoGrupo(me.grupo) end) end
				-- (como los pines: un clic, no un arrastre del plano; los scripts antes de EnableMouse)
				m:SetScript("OnMouseDown", function(me, boton)
					local pl = me.plano
					me.alfaClic = (boton == "LeftButton" and pl) and { ox = pl.ox or 0, oy = pl.oy or 0 } or nil
				end)
				m:SetScript("OnMouseUp", function(me, boton)
					local cl = me.alfaClic
					me.alfaClic = nil
					if not cl or boton ~= "LeftButton" or enCombate() then return end
					local pl = me.plano
					if pl and (math.abs((pl.ox or 0) - cl.ox) > 4 or math.abs((pl.oy or 0) - cl.oy) > 4) then return end
					local Pj = M.PinJefe
					if Pj and Pj.Alternar then Pj.Alternar(pl, me.grupo) end
				end)
				pasarClics(m)
				m:EnableMouse(not enCombate())
				m.plano = self
				self.enemigos[i] = m
			end
			m.grupo = g
			local tam = 7 + min(4, (g.total or 1) - 1)
			m:SetSize(tam, tam)
			m.alfaTam = tam
			local r, gg, b = K.Color("peligro")
			m.Punto:SetVertexColor(r or 1, gg or 0.3, b or 0.3, 0.7)
			m:ClearAllPoints()
			m:SetPoint("CENTER", self.Lienzo, "TOPLEFT", g.x * lw, -g.y * lh)
			m:SetFrameLevel(self.Lienzo:GetFrameLevel() + 1)
			m:Show()
		end
		for i = #lista + 1, #self.enemigos do self.enemigos[i]:Hide() end
	end
	-- La marca de la entrada (la reja de la mazmorra con «Entrada»).
	function c:PonerEntrada(lw, lh)
		local e = self.entrada
		if not e then
			if self.Entrada then self.Entrada:Hide() self.Entrada.Texto:Hide() end
			return
		end
		if not self.Entrada then
			self.Entrada = CreateFrame("Frame", nil, self.Lienzo)
			self.Entrada:SetSize(22, 22)
			self.Entrada.Icono = K.Icono(self.Entrada, "ic-mazmorra", 20, "exito", "OVERLAY")
			self.Entrada.Icono:SetPoint("CENTER")
			self.Entrada.Texto = K.Texto(self.Letreros, "pequeno", "exito")
		end
		self.Entrada:ClearAllPoints()
		self.Entrada:SetPoint("CENTER", self.Lienzo, "TOPLEFT", e.x * lw, -e.y * lh)
		-- (1.7.2: su letrero busca lugar como los nombres: antes se salía por abajo en La Masacre)
		local it = medirRotulo(self.Entrada.Texto, L["Entrada"], "", self.Entrada.alfaItem)
		it.px, it.py, it.t, it.rol = e.x * lw, e.y * lh, 22, "exito"
		self.Entrada.alfaItem = it
		self.Entrada:Show()
	end
	-- El camino punteado de un jefe al siguiente (en este piso).
	function c:PonerCamino(lista, lw, lh)
		local n = 0
		local PASO = 12
		for i = 2, #lista do
			local a, b = lista[i - 1], lista[i]
			do
				local ax, ay, bx, by = a.x * lw, a.y * lh, b.x * lw, b.y * lh
				local dx, dy = bx - ax, by - ay
				local largo = math.sqrt(dx * dx + dy * dy)
				local pasos = floor(largo / PASO)
				for k = 1, pasos - 1 do
					if n >= 400 then break end
					n = n + 1
					local t = self.puntos[n] or self.Lienzo:CreateTexture(nil, "ARTWORK", nil, 6)
					self.puntos[n] = t
					t:SetTexture("Interface\\Buttons\\WHITE8X8")
					local r, g, bb = K.Color(b.vencido and "textoTenue" or ((b.siguiente) and "acento" or "texto"))
					t:SetVertexColor(r or 1, g or 1, bb or 1, (a.tenue or b.tenue) and 0.2 or (b.vencido and 0.45 or 0.9))
					t:SetSize(4, 4)
					t:ClearAllPoints()
					t:SetPoint("CENTER", self.Lienzo, "TOPLEFT", ax + dx * k / pasos, -(ay + dy * k / pasos))
					t:Show()
				end
			end
		end
		for k = n + 1, #self.puntos do self.puntos[k]:Hide() end
	end
	-- «Estás aquí» (con la flecha si el juego da tu posición) o «Por aquí vas».
	function c:PonerAqui(lista, lw, lh)
		local Bj = M.Brujula
		if not self.Aqui then
			self.Aqui = CreateFrame("Frame", nil, self.Lienzo)
			self.Aqui:SetSize(30, 30)
			Md.Brillo(self.Aqui) -- (1.7.8: tu lugar brilla en azul y late)
			self.Aqui.Aro = K.Icono(self.Aqui, "ic-huella", 24, "info", "OVERLAY")
			self.Aqui.Aro:SetPoint("CENTER")
			self.Aqui.Texto = K.Texto(self.Letreros, "pequeno", "info")
		end
		local d = Bj and self.arte and Bj.Donde({ ver = self.mapaArte, mapa = self.mapaJugador, x = self.px, y = self.py, key = self.key }, lista) or nil
		self.donde = d
		-- 1.7.8 (mapa, «que me diga dónde estoy»): también en la entrada (al entrar) y junto al jefe que
		-- acabas de vencer; con tu posición del juego, la flecha (PonerFlecha).
		if not d or d.fuente == "tu" then
			self.Aqui:Hide() self.Aqui.Texto:Hide()
			K.Latir(self.Aqui.BrilloLatido, false)
			return
		end
		self.Aqui:SetFrameLevel(self.Lienzo:GetFrameLevel() + 6) -- (sobre la entrada y las calaveras)
		self.Aqui:ClearAllPoints()
		self.Aqui:SetPoint("CENTER", self.Lienzo, "TOPLEFT", d.x * lw, -d.y * lh)
		local texto = (d.fuente == "sala" or d.fuente == "entrada" or d.fuente == "jefe") and L["Estás por aquí"] or L["Vas por aquí (aprox.)"]
		local it = medirRotulo(self.Aqui.Texto, texto, "", self.Aqui.alfaItem)
		it.px, it.py, it.t, it.rol = d.x * lw, d.y * lh, 26, "info"
		self.Aqui.alfaItem = it
		self.Aqui:Show()
		Md.PintarBrillo(self.Aqui, "azul", 64, true)
	end
	-- 1.7.8 (mapa): el punto del plano (0-1) bajo el ratón -> x, y
	function c:PuntoRaton()
		local _, _, lw, lh = self:Medidas()
		local cx, cy = self:Cursor()
		local x = ((cx - (self.ox or 0)) + lw / 2) / max(1, lw)
		local y = (lh / 2 - (cy - (self.oy or 0))) / max(1, lh)
		return max(0, min(1, x)), max(0, min(1, y))
	end
	-- La caja de la vista y la instancia del plano que se ve -> caja, inst | nil
	function c:CajaInst()
		local pp, vista = Md.VistaPropia(self.mapaArte)
		if not (pp and vista and vista.caja) then return nil end
		return vista.caja, pp.inst
	end
	-- 1.7.8 (mapa): mover a un jefe con Mayús + arrastrar (sigue al ratón; al soltar, se guarda).
	function c:EmpezarMover(m)
		if enCombate() or not (m and m.pin and m.pin.jefe) then return end
		self.moviendo = m
		self.arrastre = nil
		N.Script(m, "OnUpdate", function(me)
			local pl = me.plano
			if not (pl and pl.moviendo == me) then me:SetScript("OnUpdate", nil) return end
			local _, _, lw, lh = pl:Medidas()
			local x, y = pl:PuntoRaton()
			me.alfaDestino = { x = x, y = y }
			me:ClearAllPoints()
			me:SetPoint("CENTER", pl.Lienzo, "TOPLEFT", x * lw, -y * lh)
		end)
	end
	function c:CancelarMover()
		local m = self.moviendo
		self.moviendo = nil
		if m then m:SetScript("OnUpdate", nil) m.alfaDestino = nil end
	end
	function c:SoltarMover()
		local m = self.moviendo
		local destino = m and m.alfaDestino
		self:CancelarMover()
		if not (m and destino and m.pin and m.pin.jefe) or enCombate() then
			if self.arte then self:Colocar() end
			return false
		end
		local caja, inst = self:CajaInst()
		if caja and Md.PonerJefe(inst, m.pin.jefe, Md.DelPlano(caja, destino.x, destino.y)) then
			if self.alCambiar then self.alCambiar() end
			return true
		end
		if self.arte then self:Colocar() end
		return false
	end
	-- Mayús + clic derecho: el jefe vuelve al lugar de antes (el de los datos, aprendido o de las marcas).
	function c:RegresarJefe(pin)
		local _, inst = self:CajaInst()
		if inst and pin and pin.jefe and Md.PonerJefe(inst, pin.jefe, nil) then
			if self.alCambiar then self.alCambiar() end
			return true
		end
		return false
	end
	-- 1.7.8 (mapa): un jefe sin lugar se pone desde la tira: el siguiente clic en el plano dice dónde está.
	function c:Poniendo(jefe)
		self.poniendo = (not enCombate() and type(jefe) == "table") and jefe or nil
		if self.alCambiar then self.alCambiar() end
	end
	-- El pin de un jefe (por su clave) | nil
	function c:PinDe(clave)
		for _, m in ipairs(self.jefes) do
			if m:IsShown() and m.pin and m.pin.jefe and claveJefe(m.pin.jefe) == clave then return m end
		end
		return nil
	end
	-- 1.7.8 (mapa): ir a un jefe (clic en la tira): se acerca a él y brilla (Md.ENFOQUE segundos).
	function c:Enfocar(clave)
		local m = self:PinDe(clave)
		if not (m and self.arte) then return false end
		if self.zoom < 2.5 then self.zoom = 2.5 end
		local _, _, lw, lh = self:Medidas()
		self.ox, self.oy = (0.5 - m.pin.x) * lw, (m.pin.y - 0.5) * lh
		self.resaltado = clave
		self:Colocar()
		-- (el brillo de más dura un momento: lo justo para encontrarlo)
		N.Despues(Md.ENFOQUE, function() if self.resaltado == clave then self:Resaltar(nil) end end)
		return true
	end
	-- Ratón sobre un jefe de la tira: su marca brilla más (clave nil: ninguna).
	function c:Resaltar(clave)
		if self.resaltado == clave then return end
		self.resaltado = clave
		if self.arte then self:PonerJefes() end
	end
	-- 1.7.8 (mapa): tus marcas (Mayús + clic en el plano; clic derecho en una la quita).
	c.marcas = {}
	function c:PonerMarcas(lw, lh)
		local caja, inst = self:CajaInst()
		local lista = (caja and inst) and Md.Marcas(inst) or {}
		local n = 0
		for i, p in ipairs(lista) do
			local x, y = aPlano(caja, tonumber(p.x) or 0, tonumber(p.y) or 0)
			if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				n = n + 1
				local m = self.marcas[n]
				if not m then
					m = CreateFrame("Frame", nil, self.Lienzo)
					m:SetSize(18, 18)
					Md.Brillo(m)
					m.Punto = m:CreateTexture(nil, "ARTWORK")
					m.Punto:SetTexture(K.Ruta("circle"))
					m.Punto:SetSize(12, 12)
					m.Punto:SetPoint("CENTER")
					m.Num = K.Texto(m, "pequeno", "texto")
					m.Num:SetPoint("CENTER", m, "CENTER", 0, 0)
					if K.ConInfo then K.ConInfo(m, function(me) return format(L["Tu marca %d"], me.alfaNum or 0), L["Clic derecho: quitarla."] end) end
					m:SetScript("OnMouseUp", function(me, boton)
						local pl = me.plano
						if boton ~= "RightButton" or not pl or enCombate() then return end
						local _, ins = pl:CajaInst()
						if ins and Md.QuitarMarca(ins, me.alfaIndice) and pl.alCambiar then pl.alCambiar() end
					end)
					pasarClics(m)
					m:EnableMouse(not enCombate())
					m.plano = self
					self.marcas[n] = m
				end
				m.alfaIndice, m.alfaNum = i, n
				local R, G, B = K.Color("info")
				m.Punto:SetVertexColor(R or 0.6, G or 0.5, B or 1, 0.95)
				K.Escribir(m.Num, tostring(n))
				m:SetFrameLevel(self.Lienzo:GetFrameLevel() + 3)
				m:ClearAllPoints()
				m:SetPoint("CENTER", self.Lienzo, "TOPLEFT", x * lw, -y * lh)
				Md.PintarBrillo(m, "marca", 30, false)
				m:Show()
			end
		end
		for i = n + 1, #self.marcas do self.marcas[i]:Hide() end
	end
	function c:PonerFlecha()
		local x, y = self.px, self.py
		if not (self.arte and x and y) then self.Flecha:Hide() return end
		local _, _, lw, lh = self:Medidas()
		self.Flecha:ClearAllPoints()
		self.Flecha:SetPoint("CENTER", self.Lienzo, "TOPLEFT", x * lw, -y * lh)
		local r = rumbo()
		if r and self.Flecha.SetRotation then self.Flecha:SetRotation(r) end
		self.Flecha:Show()
	end
	function c:SetArte(a)
		self.arte = a
		self.propio = a and a.propio or nil
		-- 1.7.8 (mapa): el plano real del juego: sus piezas del minimapa (SetTexture con su número)
		-- y la máscara propia que tapa su gris de relleno (Media/Planos, tools/planos_juego.py).
		local j = a and a.juego
		local lista = j and j.piezas or nil
		local n = lista and #lista or (a and #a.texturas or 0)
		if j and not self.Mascara and self.Lienzo.CreateMaskTexture then
			self.Mascara = self.Lienzo:CreateMaskTexture()
			self.Mascara:SetAllPoints(self.Lienzo)
		end
		if self.Mascara then
			if j then self.Mascara:SetTexture(j.mascara, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") self.Mascara:Show()
			else self.Mascara:Hide() end
		end
		for i = 1, n do
			local t = self.piezas[i] or self.Lienzo:CreateTexture(nil, "ARTWORK")
			self.piezas[i] = t
			t:SetTexture(lista and lista[i].fid or a.texturas[i])
			if self.Mascara then
				if j then t:AddMaskTexture(self.Mascara) else t:RemoveMaskTexture(self.Mascara) end
			end
			t:Show()
		end
		for i = n + 1, #self.piezas do self.piezas[i]:Hide() end
	end
	function c:Zoom(z, cx, cy)
		if not self.arte then return end
		local antes = self.zoom
		z = max(1, min(ZOOM_MAX, z))
		if z == antes then return end
		-- Que el punto bajo el ratón se quede bajo el ratón.
		cx, cy = cx or 0, cy or 0
		local f = z / antes
		self.ox = cx - (cx - self.ox) * f
		self.oy = cy - (cy - self.oy) * f
		self.zoom = z
		self:Colocar()
	end
	-- 1.7.0 (M2): «Ver todo»: el plano entero, sin zoom.
	function c:VerTodo()
		self.zoom, self.ox, self.oy = 1, 0, 0
		if self.arte then self:Colocar() end
	end
	function c:Centrar()
		local _, _, lw, lh = self:Medidas()
		-- (1.7.8, mapa: sin tu posición del juego, tu lugar aproximado: la entrada o el último jefe)
		local px, py = self.px, self.py
		if not (px and py) and self.donde then px, py = self.donde.x, self.donde.y end
		if px and py then
			if self.zoom < 2 then self.zoom = 2 _, _, lw, lh = self:Medidas() end
			self.ox, self.oy = (0.5 - px) * lw, (py - 0.5) * lh
		else
			self.zoom, self.ox, self.oy = 1, 0, 0
		end
		self:Colocar()
	end
	local function cursor(self)
		local x, y = GetCursorPosition()
		local e = self:GetEffectiveScale() or 1
		local l, b = self:GetLeft() or 0, self:GetBottom() or 0
		local w, h = K.num(self:GetWidth(), 1), K.num(self:GetHeight(), 1)
		return x / e - l - w / 2, y / e - b - h / 2
	end
	c:SetScript("OnMouseWheel", function(self, delta)
		if enCombate() then return end
		local x, y = cursor(self)
		self:Zoom(self.zoom * (delta > 0 and 1.25 or 0.8), x, y)
	end)
	c.Cursor = cursor
	c:SetScript("OnMouseDown", function(self, boton)
		if boton ~= "LeftButton" or not self.arte or enCombate() then return end
		local x, y = cursor(self)
		-- 1.7.8 (mapa): con Mayús el plano no se arrastra (Mayús + clic: tu marca; Mayús + arrastrar un jefe: moverlo).
		if mayus() or self.moviendo then
			self.arrastre = { x = x, y = y, ox = self.ox, oy = self.oy, mayus = true }
			return
		end
		self.arrastre = { x = x, y = y, ox = self.ox, oy = self.oy }
		N.Script(self, "OnUpdate", function(me)
			local a = me.arrastre
			if not a then me:SetScript("OnUpdate", nil) return end
			local nx, ny = cursor(me)
			me.ox, me.oy = a.ox + (nx - a.x), a.oy + (ny - a.y)
			me:Mover()
		end)
	end)
	-- 1.7.0 (M2): un doble clic (sin arrastrar, no sobre una calavera ni un punto) acerca ×2 donde
	-- está el ratón.
	c:SetScript("OnMouseUp", function(self, boton)
		local a = self.arrastre
		self.arrastre = nil
		self:SetScript("OnUpdate", nil)
		-- (1.7.8: clic derecho mientras pones a un jefe: ya no)
		if boton == "RightButton" and self.poniendo then self:Poniendo(nil) return end
		if boton ~= "LeftButton" or not (a and self.arte) or enCombate() then return end
		if self.moviendo then return end -- (lo suelta el pin)
		local x, y = cursor(self)
		if math.abs(x - a.x) > 4 or math.abs(y - a.y) > 4 then self.ultimoClic = nil return end
		for _, l in ipairs({ self.jefes, self.enemigos, self.marcas }) do
			for _, m in ipairs(l) do
				if m:IsShown() and m.IsMouseOver and m:IsMouseOver() then self.ultimoClic = nil return end
			end
		end
		-- 1.7.8 (mapa): el jefe que pusiste a elegir en la tira va donde hiciste clic.
		if self.poniendo then
			local jefe = self.poniendo
			self.poniendo = nil
			local caja, inst = self:CajaInst()
			local px, py = self:PuntoRaton()
			if caja then Md.PonerJefe(inst, jefe, Md.DelPlano(caja, px, py)) end
			if self.alCambiar then self.alCambiar() end
			return
		end
		-- Mayús + clic: tu marca.
		if a.mayus then
			local caja, inst = self:CajaInst()
			local px, py = self:PuntoRaton()
			if caja and Md.PonerMarca(inst, Md.DelPlano(caja, px, py)) then
				if self.alCambiar then self.alCambiar() else self:Colocar() end
			end
			return
		end
		local ahora = GetTime and GetTime() or 0
		if self.ultimoClic and ahora - self.ultimoClic <= DOBLE_CLIC then
			self.ultimoClic = nil
			self:Zoom(self.zoom * 2, x, y)
		else
			self.ultimoClic = ahora
		end
	end)
	c:SetScript("OnHide", function(self) self.arrastre = nil self:SetScript("OnUpdate", nil) end)
	-- 1.5.7: lo que lee Md.Leer en este plano (la ventana y el panel del Escritorio):
	-- el arte (del juego o de Alfa), la mazmorra, tu piso y tu lugar.
	function c:Ver(s)
		if type(s) ~= "table" then return end
		self.key, self.mapaJugador = s.key, s.mapa
		-- (el arte del juego es una tabla nueva en cada lectura: se cambia solo con el
		-- mapa; el de Alfa, también si el plano se rehízo: aprendió un jefe nuevo)
		local otro = self.mapaArte ~= s.ver
		if otro or (s.arte and s.arte.propio and self.arte ~= s.arte) or (not s.arte and self.arte) then
			if otro then
				if self.mapaArte and M.PinJefe and M.PinJefe.Cerrar then M.PinJefe.Cerrar() end
				self.zoom, self.ox, self.oy = 1, 0, 0
			end
			self.mapaArte = s.ver
			self:SetArte(s.arte)
		end
		self.px, self.py = s.x, s.y
	end
	-- 1.4.1: después de los scripts (ponerlos le prende ratón y rueda en el
	-- juego): armado en combate, no se queda con la rueda de la cámara.
	ratonPlano(c, not enCombate())
	return c
end
Md.CrearPlano = crearPlano

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v, ui = nil, {}
local estado = { ver = nil }

-- 1.4.8 (U54): los botones del mapa vacío -> accion, accion2 (para K.Vacio) | nil.
--   Fuera: «Ver la que te toca» (la mazmorra para tu nivel) y «Llévame a la entrada».
--   Dentro sin plano: «Ver sus jefes» (con lo que ya vencieron).
-- En combate no se busca nada (la lista de mazmorras no se carga en una pelea).
function Md.AccionesVacio(s)
	if type(s) ~= "table" or s.arte then return nil end
	local V, P = M.V, M.P
	if s.otra then return nil end -- (1.7.8: dentro de una que Alfa no conoce, nada que ofrecer de afuera)
	if s.dentro then
		local key = s.key
		if not (key and V and V.AbrirMazmorra) then return nil end
		return { texto = L["Ver sus jefes"], icono = "ic-seguir", alClic = function() V.AbrirMazmorra(key, "jefes") end }
	end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, rec = pcall(function() return V and V.Recomendada and V.Recomendada() end)
	local key = ok and type(rec) == "table" and rec.key or nil
	if not key then return nil end
	local a = { texto = L["Ver la que te toca"], icono = "ic-mazmorra", alClic = function() V.AbrirMazmorra(key) end }
	local b = P and P.Entrada and { texto = L["Llévame a la entrada"], icono = "ic-seguir", alClic = function() P.Entrada(key) end } or nil
	return a, b
end

-- 1.7.8 (mapa, tercera vuelta): la leyenda corta del plano real (los colores del brillo) y la ayuda entera.
local function hex(t) return format("|cff%02x%02x%02x", floor(t[1] * 255 + 0.5), floor(t[2] * 255 + 0.5), floor(t[3] * 255 + 0.5)) end
function Md.Leyenda()
	local T = Md.TONOS
	return table.concat({
		hex(T.verde) .. L["Verde: el jefe que sigue"] .. "|r",
		hex(T.amarillo) .. L["Amarillo: los que faltan"] .. "|r",
		L["Palomita: vencido"],
		hex(T.azul) .. L["Azul: tú"] .. "|r",
	}, " · ")
end
function Md.Ayuda()
	local lineas = {
		L["Rueda o doble clic: acercar. Arrastra: mover el plano."],
		L["Clic en un jefe: lo que suelta y el jefe en 3D."],
		L["Mayús + arrastrar un jefe: moverlo a su lugar. Mayús + clic derecho: volver al de antes."],
		L["Clic en un jefe de la tira de abajo: verlo en el plano (o ponerlo, si aún no tiene lugar)."],
		L["Mayús + clic en el plano: tu marca. Clic derecho en ella: quitarla."],
		L["Dentro de las mazmorras el juego no comparte tu posición: Alfa te marca en la entrada al llegar y junto al último jefe que venciste."],
	}
	local alt = M.Brujula and M.Brujula.TeclaJuego and M.Brujula.TeclaJuego()
	if alt then lineas[#lineas + 1] = format(L["%s: el mapa del juego"], alt) end
	return L["Cómo se usa el plano"], table.concat(lineas, "\n")
end

local function pintar()
	if not (v and v:IsShown()) then return end
	local s = Md.Leer(estado.ver)
	ui.s = s
	estado.ver = s.ver
	estado.juego = s.juego or nil
	-- 1.5.7 (H1): el subtítulo dice lo que de verdad hay (el plano del juego, el de Alfa o solo sus jefes).
	local sub = s.otra and L["Alfa aprende esta mazmorra mientras la juegas"]
		or not s.dentro and L["Entra a una mazmorra para verla por dentro"]
		or (s.juego and L["El plano de la mazmorra, con tu avance"])
		or (s.propio and L["El plano de Alfa: sus jefes en orden y tu avance"])
		or (s.arte and L["El plano por dentro, con tu avance"])
		or L["Su camino de jefes, con tu avance"]
	v:SetTitulo(s.nombre or L["Mapa de la mazmorra"], sub, "ic-mazmorra")
	-- Los pisos (en el plano de Alfa: sus niveles por altura o sus partes).
	local ops = {}
	for _, p in ipairs(s.pisos) do ops[#ops + 1] = { valor = p.mapa, texto = p.nombre } end
	ui.pisos:SetOpciones(ops)
	ui.pisos:SetValor(s.ver)
	ui.pisos:SetShown(#ops > 1)
	ui.ayuda:SetShown(s.arte ~= nil and s.juego ~= nil)
	ui.mas:SetShown(s.arte ~= nil)
	ui.menos:SetShown(s.arte ~= nil)
	ui.todo:SetShown(s.arte ~= nil)
	-- 1.7.0 (M4): los enemigos del plano de Alfa vienen del paquete del botín (a pedido, fuera de combate).
	local conEnemigos = s.propio ~= nil and N.Get(D.ID, "planoEnemigos") ~= false
	if conEnemigos and not enCombate() then
		local AD = rawget(_G, "AlfaDatos")
		if AD and AD.CargarBotin and not (AD.BotinListo and AD.BotinListo()) then pcall(AD.CargarBotin) end
	end
	-- (sin grupos en los datos —las de Forever—, ni interruptor ni puntos rojos en la leyenda)
	local hayEnemigos = false
	for _, vi in ipairs(s.propio and s.propio.vistas or {}) do
		if #Md.EnemigosVista(vi.mapa) > 0 then hayEnemigos = true break end
	end
	ui.enemigos:SetShown(hayEnemigos)
	ui.enemigosTexto:SetShown(hayEnemigos)
	ui.enemigos:SetValor(N.Get(D.ID, "planoEnemigos") ~= false)
	-- El plano.
	local p = ui.plano
	p:Ver(s)
	-- (el camino de jefes de abajo: con él se sabe si hay algo que señalar ahí)
	local camino = s.key and M.V and M.V.DatosMapa and M.V.DatosMapa(s.key) or {}
	if s.arte then
		p.Vacio:Hide()
		p:Colocar()
	else
		p.donde = nil
		p.Lienzo:Hide()
		p.Flecha:Hide()
		local titulo, texto
		-- 1.4.8 (U54): el mapa vacío no se queda sin salida: la mazmorra que te
		-- toca y su entrada, o (dentro, sin plano) sus jefes.
		local accion, accion2 = Md.AccionesVacio(s)
		if s.otra then
			-- 1.7.8 (mapa): una que Alfa no conoce: lo de esta visita, nunca el mapa del mundo.
			local vis = Md.TextoVisita()
			titulo = L["Alfa aún no conoce esta mazmorra"]
			texto = vis and (L["Jefes de esta visita:"] .. "\n" .. vis)
				or L["Aprende sus jefes al pelear con ellos: aquí verás su orden y quién cayó."]
		elseif not s.dentro then
			titulo, texto = L["No estás en una mazmorra"], L["Al entrar a una, aquí ves su plano y por dónde vas."]
		else
			-- 1.5.7 (H1): sin culpar al juego ni prometer un plano: Alfa aún no sabe dónde están sus jefes.
			titulo, texto = L["Alfa aún no tiene el plano de esta mazmorra"], #camino > 0 and L["Todavía no sabe dónde está cada jefe. Abajo va su camino de jefes, con lo que ya vencieron."]
				or L["Todavía no sabe dónde está cada jefe: lo aprende al pelear con ellos."]
			-- 1.7.0 (M5): cuántos lleva aprendidos (las mazmorras de Forever no vienen en las bases).
			local sabe, total = Md.Cobertura(s.key)
			if sabe > 0 then texto = texto .. " " .. format(L["Ya aprendió el lugar de %d de %d (aproximado)."], sabe, total) end
		end
		p.Vacio:Set({ lobo = (s.dentro or s.otra) and "atento" or "dormido", titulo = titulo, texto = texto, accion = accion, accion2 = accion2 })
		p.Vacio:Show()
	end
	-- («Centrar en mí» si se sabe dónde estás: tu posición del juego o, 1.7.8, tu lugar aproximado)
	ui.centrar:SetShown(s.arte ~= nil and (not s.propio or s.x ~= nil or p.donde ~= nil))
	-- Lo que se sabe de dónde vas.
	local partes = {}
	local porque -- 1.4.9 (U55): el porqué largo va en el globo de «¿Por qué aproximado?»
	if s.dentro then
		local Bj = M.Brujula
		local sala = Bj and Bj.Sala()
		if sala then partes[#partes + 1] = format(L["Estás en: %s."], sala) end
		if s.arte and not s.x then
			local d = p.donde
			-- 1.5.7 (H9): «¿Por qué aproximado?» solo cuando de verdad hay algo aproximado en el plano.
			if d and d.fuente == "jefe" then porque = L["Dentro de las mazmorras el juego no comparte tu posición: la huella marca al último jefe que venciste."]
			elseif d and d.fuente == "sala" then porque = L["Dentro de las mazmorras el juego no comparte tu posición: la huella marca la sala en la que estás."]
			elseif d and d.fuente == "entrada" then porque = L["Dentro de las mazmorras el juego no comparte tu posición: el camino empieza en la entrada."]
			elseif d then porque = L["Dentro de las mazmorras el juego no comparte tu posición: la huella marca el tramo entre el último jefe y el siguiente."] end
			-- (1.7.8: en el plano real, sin lugar aproximado no se dice nada: menos texto)
			if d then partes[#partes + 1] = L["Tu lugar en el plano es aproximado."]
			elseif not s.juego then
				-- 1.8.8 (2, mazmorras): el porqué de verdad (Md.SinLugar), no siempre el mismo
				local r = Md.SinLugar()
				partes[#partes + 1] = (r == "fuera" and L["Estás fuera de lo que muestra el plano."])
					or (r == "secreto" and L["El juego guarda tu lugar aquí dentro y no lo comparte."])
					or L["El juego no dice dónde estás aquí dentro."]
			end
		end
		if s.piso and #s.pisos > 1 and (not s.propio or s.real) then partes[#partes + 1] = format(L["Piso: %s."], s.pisos[s.piso].nombre) end
		-- 1.7.0 (M5): en el plano de Alfa, si falta el lugar de alguno, se dice (y cómo llega).
		-- (1.7.8: en el plano real los que no tienen lugar ya van en la tira de jefes de abajo)
		if s.propio and not s.juego then
			local sabe, total = Md.Cobertura(s.key)
			if sabe < total then
				partes[#partes + 1] = format(L["En el plano: %d de %d jefes; los que faltan, Alfa los aprende al pelear con ellos."], sabe, total)
			end
		end
		local r = Bj and Bj.Leer(s)
		if r and r.texto and not (s.juego and r.sinLugar) then partes[#partes + 1] = r.texto end
		local av = Md.TextoAvance(s.key)
		if av and av ~= (r and r.texto) then partes[#partes + 1] = av end
	end
	-- 1.7.8 (mapa): poniendo a un jefe desde la tira, se dice qué hacer.
	if p.poniendo then
		local j = p.poniendo
		partes = { K.Tenir("acento", format(L["Haz clic en el plano donde está %s (clic derecho: ya no)."], j.nombre or format(L["Jefe %d"], j.indice or tonumber(j.orden) or 0))) }
	end
	K.Escribir(ui.estado, table.concat(partes, "  "))
	ui.porqueTexto = porque
	ui.porque:SetShown(porque ~= nil)
	-- 1.4.9 (U55): qué es cada marca y cómo se maneja, en una línea corta.
	ui.pista:SetShown(s.arte ~= nil)
	-- (1.7.0, M2/M4: el doble clic y los puntos de los enemigos)
	-- 1.7.8 (mapa, tercera vuelta): en el plano real, una leyenda corta con los colores del brillo;
	-- cómo se maneja todo, en el globo de «?» (Md.Ayuda).
	local pista = s.juego and Md.Leyenda()
		or hayEnemigos and L["Plano de Alfa, sin paredes · Calavera: un jefe (resaltada: la que sigue; con palomita: vencido) · Punto rojo: enemigos · Rueda o doble clic: acercar · Arrastra: mover · Clic: lo que suelta"]
		or s.propio and L["Plano de Alfa, sin paredes · Calavera: un jefe (resaltada: la que sigue; con palomita: vencido) · Rueda: acercar · Arrastra: mover · Clic en un jefe: lo que suelta"]
		or L["Flecha o huella: tú · Calavera: un jefe (resaltada: la que sigue; con palomita: vencido) · Rueda: acercar · Arrastra: mover · Clic en un jefe: lo que suelta"]
	-- 1.7.8 (mapa): el mapa del juego sigue a una tecla (Alt + la del mapa, Brujula.lua), y se dice.
	local alt = M.Brujula and M.Brujula.TeclaJuego and M.Brujula.TeclaJuego()
	if alt and (s.dentro or s.otra) then pista = pista .. " · " .. format(L["%s: el mapa del juego"], alt) end
	if s.otra and not s.arte then
		pista = alt and format(L["%s: el mapa del juego"], alt) or ""
		ui.pista:SetShown(alt ~= nil)
	end
	K.Escribir(ui.pista, pista)
	-- 1.7.8 (mapa): en la tira, qué hace su clic (ir a él en el plano, o ponerlo si no tiene lugar).
	if s.arte and s.propio then
		for _, d in ipairs(camino) do
			if not d.oculto then d.pista = p:PinDe(claveJefe(d.jefe)) and L["Clic: verlo en el plano."] or L["Clic: ponerlo en el plano."] end
		end
	end
	ui.jefes:Set(camino)
	-- La flecha se mueve sola solo si hay posición que mover.
	if s.x then N.Cada("mazmorras.mapaDentro", 0.25, Md.Latido) else N.Quitar("mazmorras.mapaDentro") end
	Md.Acomodar()
end
Md.Pintar = pintar

function Md.Latido()
	if not (v and v:IsShown() and ui.s and ui.s.mapa and ui.s.ver == ui.s.mapa) then N.Quitar("mazmorras.mapaDentro") return end
	local x, y = Md.Posicion(ui.s.mapa)
	ui.plano.px, ui.plano.py = x, y
	ui.plano:PonerFlecha()
end

-- 1.7.2 (33): con más de dos filas de jefes abajo (Profundidades de Roca Negra trae 19), la ventana crece
-- un poco: si no, al plano le quedaban 170 de alto y no había renglones para todos los nombres.
local ALTO, ALTO_LARGA, MUCHOS = 600, 700, 14 -- (1.7.8: 700, las medallas de abajo crecieron para la cara)
-- 1.7.8 (mapa): el plano real del juego suele ser vertical (el Salón: 580 × 790 yardas): con él la
-- ventana crece, pero nunca más que la pantalla.
local ALTO_JUEGO = 680
function Md.Acomodar()
	if not (v and v:IsShown()) then return end
	local quiere = #(ui.jefes.lista or {}) > MUCHOS and ALTO_LARGA or ALTO
	if estado and estado.juego then quiere = max(quiere, ALTO_JUEGO) end
	local pantalla = UIParent and K.num(UIParent:GetHeight(), 0) or 0
	if pantalla > 0 then quiere = max(ALTO, min(quiere, pantalla - 80)) end
	if abs(K.num(v:GetHeight(), quiere) - quiere) > 0.5 then v:SetHeight(quiere) end
	local ancho, alto = v:AnchoCuerpo(), v:AltoCuerpo()
	local m = v.margen or ESP.base
	local y = ESP.base
	-- La barra: pisos a la izquierda; centrar, zoom y «Ver todo» a la derecha (1.7.0: solo los que se
	-- ven, de derecha a izquierda, sin hueco por el que falta).
	local derecha, ancla = 0, nil
	for _, b in ipairs({ ui.ayuda, ui.centrar, ui.mas, ui.menos, ui.todo }) do
		b:ClearAllPoints()
		if b:IsShown() then
			if ancla then b:SetPoint("RIGHT", ancla, "LEFT", -(b == ui.menos and ESP.xs or ESP.s), 0)
			else b:SetPoint("TOPRIGHT", v.Cuerpo, "TOPRIGHT", -m, -y) end
			derecha = derecha + K.num(b:GetWidth(), 0) + ESP.s
			ancla = b
		end
	end
	if derecha > 0 then derecha = derecha + ESP.s end
	if ui.pisos:IsShown() then
		ui.pisos:Acomodar(ancho - derecha - ESP.base)
		ui.pisos:ClearAllPoints()
		ui.pisos:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	end
	local barra = (ui.pisos:IsShown() or derecha > 0) and max(K.ALTO.control, K.num(ui.pisos:GetHeight(), 0)) or 0
	if barra > 0 then y = y + barra + ESP.s end
	-- Abajo: tu avance y el camino de jefes.
	local hJ = ui.jefes:Acomodar(ancho)
	local hE = K.Parrafo(ui.estado, ancho, 3)
	-- 1.4.9 (U55): «¿Por qué aproximado?» y la leyenda, en una fila.
	local wP = ui.porque:IsShown() and K.num(ui.porque:GetWidth(), 120) or 0
	-- (1.7.0, M4: el interruptor de los enemigos al final de la leyenda)
	local wT = ui.enemigos:IsShown() and (K.Ajustar(ui.enemigosTexto) + ESP.xs + K.num(ui.enemigos:GetWidth(), 36) + ESP.s) or 0
	local hL = ui.pista:IsShown() and K.Parrafo(ui.pista, ancho - (wP > 0 and (wP + ESP.s) or 0) - wT, 3) or 0
	local hF = max(wP > 0 and K.num(ui.porque:GetHeight(), 22) or 0, hL, wT > 0 and K.num(ui.enemigos:GetHeight(), 18) or 0)
	local abajo = hJ + (hE > 0 and (hE + ESP.s) or 0) + (hF > 0 and (hF + ESP.s) or 0) + ESP.base
	local hp = max(140, alto - y - abajo - ESP.base)
	ui.plano:ClearAllPoints()
	ui.plano:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	-- (1.5.7: el plano se recoloca aquí solo si cambió su tamaño; pintar() ya lo colocó)
	local tam = floor(ancho + 0.5) .. "x" .. floor(hp + 0.5)
	local cambio = ui.plano.alfaTam ~= tam
	ui.plano.alfaTam = tam
	ui.plano:SetSize(ancho, hp)
	y = y + hp + ESP.s
	ui.estado:ClearAllPoints()
	ui.estado:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	if hE > 0 then y = y + hE + ESP.s end
	if hF > 0 then
		ui.porque:ClearAllPoints()
		ui.porque:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
		ui.pista:ClearAllPoints()
		ui.pista:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m + (wP > 0 and (wP + ESP.s) or 0), -(y + max(0, floor((hF - hL) / 2))))
		if wT > 0 then
			ui.enemigos:ClearAllPoints()
			ui.enemigos:SetPoint("TOPRIGHT", v.Cuerpo, "TOPRIGHT", -m, -(y + max(0, floor((hF - K.num(ui.enemigos:GetHeight(), 18)) / 2))))
			ui.enemigosTexto:ClearAllPoints()
			ui.enemigosTexto:SetPoint("RIGHT", ui.enemigos, "LEFT", -ESP.xs, 0)
		end
		y = y + hF + ESP.s
	end
	ui.jefes:ClearAllPoints()
	ui.jefes:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	local vh = ui.plano.Vacio:IsShown() and ui.plano.Vacio:Acomodar(ancho - 2 * ESP.l) or 0
	ui.plano.Vacio:ClearAllPoints()
	ui.plano.Vacio:SetPoint("TOP", ui.plano, "TOP", 0, -max(ESP.base, floor((hp - vh) / 2)))
	if cambio and ui.s and ui.s.arte then ui.plano:Colocar() end
end

local function armar()
	v = K.Ventana({ nombre = "AlfaMazmorraMapa", titulo = L["Mapa de la mazmorra"], icono = "ic-mazmorra", ancho = 720, alto = ALTO, capa = "MEDIUM" })
	v.alAcomodar = Md.Acomodar
	ui.pisos = K.Segmentos(v.Cuerpo, { estilo = "pildoras", opciones = {}, alCambiar = function(mapa)
		estado.ver = mapa
		pintar()
	end })
	-- 1.4.7 (U51): «Centrar en mí» igual que en el mapa del mundo (Alfa_Mundo/Ventana.lua):
	-- el mismo ícono (la mira), el mismo nombre y el mismo globo.
	-- (1.5.7: el mismo ícono que el mapa del mundo; la mira ya no se confunde con los jefes)
	ui.centrar = K.Boton(v.Cuerpo, L["Centrar en mí"], function() ui.plano:Centrar() end,
		{ tipo = "secundario", tam = "chico", icono = "ic-personaje" })
	K.ConInfo(ui.centrar, L["Centrar en mí"])
	ui.mas = K.Boton(v.Cuerpo, "+", function() ui.plano:Zoom(ui.plano.zoom * 1.25) end, { tipo = "secundario", tam = "chico", ayuda = L["Acercar (también con la rueda del ratón)"] })
	ui.menos = K.Boton(v.Cuerpo, "-", function() ui.plano:Zoom(ui.plano.zoom * 0.8) end, { tipo = "secundario", tam = "chico", ayuda = L["Alejar"] })
	-- 1.7.0 (M2): el plano entero de un clic (el zoom llega a ×8).
	ui.todo = K.Boton(v.Cuerpo, L["Ver todo"], function() ui.plano:VerTodo() end,
		{ tipo = "secundario", tam = "chico", ayuda = L["El plano entero, sin zoom (doble clic en el plano: acercar ahí)."] })
	-- 1.7.0 (M4): los enemigos en el plano, con su interruptor en la leyenda (ajuste mazmorras.planoEnemigos).
	ui.enemigosTexto = K.Texto(v.Cuerpo, "pequeno", "textoSuave")
	ui.enemigosTexto:SetWordWrap(false)
	K.Escribir(ui.enemigosTexto, L["Enemigos"])
	ui.enemigos = K.Interruptor(v.Cuerpo, { get = function() return N.Get(D.ID, "planoEnemigos") ~= false end,
		set = function(si) N.Set(D.ID, "planoEnemigos", si and true or false) end,
		alCambiar = function() pintar() end, ayuda = L["Los grupos de enemigos como puntos rojos; clic en uno: lo que sueltan."] })
	-- 1.7.8 (mapa, tercera vuelta): cómo se usa el plano, en el globo de «?».
	ui.ayuda = K.Boton(v.Cuerpo, "?", nil, { tipo = "secundario", tam = "chico" })
	K.ConInfo(ui.ayuda, Md.Ayuda)
	ui.plano = crearPlano(v.Cuerpo)
	-- (lo que cambia el plano —un jefe movido, tu marca— se repinta entero: la tira y el texto también)
	ui.plano.alCambiar = function() pintar() end
	ui.estado = K.Texto(v.Cuerpo, "nota", "textoSuave")
	-- 1.4.9 (U55): el porqué en su globo, y la leyenda con los controles.
	ui.porque = K.Boton(v.Cuerpo, L["¿Por qué aproximado?"], nil, { tipo = "fantasma", tam = "chico", icono = "ic-info" })
	K.ConInfo(ui.porque, function() return L["¿Por qué aproximado?"], ui.porqueTexto end)
	ui.porque:Hide()
	ui.pista = K.Texto(v.Cuerpo, "pequeno", "textoTenue")
	ui.pista:SetJustifyH("LEFT")
	ui.jefes = M.Pz.MapaJefes(v.Cuerpo)
	-- 1.7.8 (mapa): clic en un jefe de la tira: ir a él en el plano (o ponerlo); el ratón encima: su brillo.
	ui.jefes.alClic = function(d, boton)
		local p = ui.plano
		if boton ~= "LeftButton" or not (d and d.jefe and p.arte and ui.s and ui.s.propio) or d.oculto then return end
		if not p:Enfocar(claveJefe(d.jefe)) then p:Poniendo(d.jefe) end
	end
	ui.jefes.alSobre = function(d)
		local p = ui.plano
		if not (p.arte and ui.s and ui.s.propio) then return end
		p:Resaltar(d and d.jefe and not d.oculto and claveJefe(d.jefe) or nil)
	end
	v:HookScript("OnHide", function() N.Quitar("mazmorras.mapaDentro") end)
end

-- verMapa (1.4.5, 9): abrir en ese piso (la brújula: «Ver ese piso»).
function Md.Abrir(verMapa)
	if N.Permitido and not N.Permitido() then return false end
	if not v then armar() end
	estado.ver = type(verMapa) == "number" and verMapa or nil
	v:Abrir()
	pintar()
	return true
end
function Md.VerPiso(mapa) return Md.Abrir(mapa) end
function Md.Alternar() if v and v:IsShown() then v:Cerrar() else Md.Abrir() end end
function Md.Visible() return v ~= nil and v:IsShown() end
function Md.Ventana() return v end
function Md.Plano() return ui.plano end
function Md.UI() return ui end -- (1.5.7: para el banco)

-- Cambios: de piso o de zona, un jefe vencido.
local function cambio()
	if not Md.Visible() then return end
	N.Una("mazmorras.mapaDentroCambio", 0.5, function() estado.ver = nil pintar() end)
end
for _, ev in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "BOSS_KILL" }) do
	pcall(N.Evento, ev, cambio)
end
-- 1.5.7 (H2): el plano de Alfa se rehace si cambian sus datos o sus jefes (no con tu avance).
if D.AlCambiar then
	local NO = { progreso = true, botin = true, vuelta = true, crono = true }
	D.AlCambiar(function(que) if not NO[que] then Md.OlvidarPropios() end end)
end
-- En combate el plano no toma clics (ni la rueda ni arrastrar).
N.Evento("PLAYER_REGEN_DISABLED", function() for c in pairs(planos) do ratonPlano(c, false) end end)
N.Evento("PLAYER_REGEN_ENABLED", function() for c in pairs(planos) do ratonPlano(c, true) end end)
Md.Planos = planos -- (para el banco)

---------------------------------------------------------------------------
-- El botón en el mapa del juego (solo dentro de una mazmorra que Alfa conoce)
---------------------------------------------------------------------------
local boton
function Md.BotonMapaJuego()
	local W = rawget(_G, "WorldMapFrame")
	if not (W and W.HookScript) then return nil end
	if not boton then
		local host = W.ScrollContainer or W
		boton = K.Boton(W, L["Mapa de Alfa de esta mazmorra"], function() Md.Abrir() end,
			{ tipo = "acento", tam = "chico", icono = "ic-mazmorra", ayuda = L["Su plano con zoom, sus pisos y por dónde vas con tus jefes."] })
		boton:SetPoint("TOPRIGHT", host, "TOPRIGHT", -8, -42) -- (1.9.1: bajo «Limpiar mapa» y «Mapa de Alfa»)
		boton:SetFrameLevel((host:GetFrameLevel() or 1) + 30)
		boton:Hide()
	end
	return boton
end

function Md.RevisarBotonMapa()
	local b = Md.BotonMapaJuego()
	if not b then return end
	-- 1.7.8 (mapa): dentro de cualquier mazmorra (el de Alfa siempre tiene qué enseñar: su plano, el
	-- plano real del juego o lo de esta visita). Antes, solo con plano.
	local s = N.Get(D.ID, "mapaDentro") ~= false and enInstancia() and Md.Leer() or nil
	local on = s and (s.dentro or s.otra)
	b:SetShown(on and true or false)
end

-- 1.7.8 (mapa): Toxic, dentro del Salón de Señores Feudales: «al dar M me sale el mapa normal y no
-- el de la mazmorra». La M la toma Alfa (Bj.Teclas, en cualquier mazmorra). Si el mapa del juego se
-- abre por otro lado (Alt+M, el botón del minimapa, otro addon), se queda: el jugador lo pidió, y
-- cerrarlo desde Alfa (HideUIPanel o Hide) deja al administrador de ventanas del juego con la
-- mancha de Alfa (la lección de la 1.5.0, GameMenu.lua): después, en pelea, el juego bloquea las
-- ventanas que abras tú. Solo se ofrece el botón «Mapa de Alfa» arriba (Md.RevisarBotonMapa).
--   Md.AlMostrarMapaJuego() -> false (nunca cierra el del juego)
function Md.AlMostrarMapaJuego()
	Md.RevisarBotonMapa()
	return false
end

N.AlConectar(function()
	local W = rawget(_G, "WorldMapFrame")
	if not (W and W.HookScript) then return end
	local enganchar = K.Enganchar or function(f, script, fn) return pcall(f.HookScript, f, script, fn) end
	enganchar(W, "OnShow", function() Md.AlMostrarMapaJuego() end)
end)

_G.BINDING_NAME_ALFA_MAZMORRA_MAPA = L["Mapa de la mazmorra (por dentro)"]
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.MapaDentro = function() return Md.Alternar() end
AlfaMazmorras.LeerMapaDentro = function() return Md.Leer() end
AlfaMazmorras.AvanceDentro = function(key) return Md.TextoAvance(key or D.MazmorraActual()) end
AlfaMazmorras.CrearPlano = function(padre) return crearPlano(padre) end
-- 1.5.7 (H1): ¿hay un plano que enseñar? (Lya, el Escritorio y la página lo preguntan antes de ofrecerlo)
AlfaMazmorras.HayPlano = function(key) return Md.HayPlano(key) end
-- (sin plano, lo que sí hay: sus jefes en la página)
AlfaMazmorras.VerJefes = function(key)
	key = key or D.MazmorraActual()
	local V = M.V
	if key and V and V.AbrirMazmorra then V.AbrirMazmorra(key, "jefes") return true end
	return false
end

-- 1.4.0 (44): al empezar un encuentro, su lugar en el plano (si el juego da tu posición).
N.Evento("ENCOUNTER_START", function(_, _, nombre)
	if N.Secreto and N.Secreto(nombre) then return end
	if not enInstancia() then return end
	local mapa = cmap("GetBestMapForUnit", "player")
	local info = type(mapa) == "number" and infoMapa(mapa)
	if not (info and tonumber(leer(info.mapType)) == DUNGEON) then return end
	local x, y = Md.Posicion(mapa)
	if x and Md.Aprender(mapa, nombre, x, y) and v and v:IsShown() then N.FueraDeCombate("mazmorras.mapaJefes", pintar) end
end)

-- 1.4.9 (U57): la primera vez que entras a una mazmorra (en esta cuenta), Lya
-- ofrece su mapa por dentro, una sola vez (K.Aviso: con Lya a la vista lo dice
-- ella). Solo si el juego trae su plano; nunca en combate; con calma (N.AlLibre).
--   Md.OfrecerPrimeraVez() -> true si lo ofreció
function Md.OfrecerPrimeraVez()
	if enCombate() or N.Get(D.ID, "mapaDentro") == false or not enInstancia() then return false end
	local key = D.MazmorraActual and D.MazmorraActual()
	if not key then return false end
	local d = N.Datos(D.ID)
	if type(d.mapaOfrecido) ~= "table" then d.mapaOfrecido = {} end
	if d.mapaOfrecido[key] then return false end
	local s = Md.Leer()
	-- (1.5.7: solo con el plano del juego; el de Alfa ya lo ofrece la tarjeta de entrada con «Ver el mapa»)
	if not (s and s.dentro and s.arte and not s.propio) then return false end
	d.mapaOfrecido[key] = true
	K.Aviso({ id = "mazmorras.mapaPrimeraVez", titulo = format(L["Primera vez en %s"], D.Nombre(key) or key),
		texto = L["¿Te enseño su mapa por dentro? Ahí ves sus pisos, sus jefes y por dónde vas."],
		icono = "ic-mazmorra", tono = "mazmorra", modulo = "mazmorras", duracion = 14, prioridad = 3,
		accion = { texto = L["Ver el mapa"], alClic = function() Md.Abrir() end } })
	return true
end
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.Despues(7, function()
		N.FueraDeCombate("mazmorras.mapaPrimeraVez", function()
			local libre = N.AlLibre or function(_, f) f() end
			libre("mazmorras.mapaPrimeraVez", function() Md.OfrecerPrimeraVez() end, 3)
		end)
	end)
end)
