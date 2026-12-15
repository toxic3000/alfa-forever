-- Alfa - Mundo: los peligros y los raros de tu zona (1.3.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos capas propias de N.Pines (Pines.lua), de la zona donde estás, según los
-- datos de criaturas de Alfa (AlfaDatos.Info: rango 1 élite, 2 raro élite,
-- 4 raro; 1.5.0, R52: solo AlfaDatos, ya sin el Codex del motor):
--   mundo.peligros  los élites y los raros que te pueden ganar, contra tu nivel:
--     * un élite cuenta si su nivel más alto no es gris para ti (todavía pega);
--     * un raro cuenta si es élite o si te pasa por 2 niveles o más;
--     * lo de dentro de mazmorras y bandas no (eso es la página Mazmorras).
--     Rojo si te pasa por 3 niveles o más; ámbar si no. Un pin por grupo de
--     apariciones cercanas; PINES como mucho, los más peligrosos primero.
--   mundo.raros     (1.5.0, R54) TODOS los raros de tu zona, peligrosos o no, con
--     su reloj: cada cuánto suelen volver (el tiempo de reaparición de las
--     bases) y, si viste caer a uno (en tu blanco o bajo el ratón, ya muerto),
--     cuánto le falta. Lo visto queda por personaje (AlfaNucleoCharDB.mundo.raros),
--     solo de las últimas 24 h y con tope.
--   mundo.peligrosMinimapa (1.7.9, mejora 46) los peligros ROJOS (te pasan por 3 niveles o más)
--     también en el minimapa, tenues y PINES_MINI como mucho (los más cercanos), sin abrir el
--     mapa: con la capa prendida y los datos de Alfa ya cargados, el índice se arma en un rato
--     libre. Solo del minimapa: «Limpiar mapa» no la apaga (1.5.6, B1: es de los mapas).
--
-- El índice (zona -> criaturas) se arma una vez por sesión, poco a poco (unos
-- ms por cuadro, fuera de combate) y solo con los datos ya cargados: los carga
-- el mapa de Alfa al abrirse (Marcas.lua, Mc.PrepararDatos) o cualquier otra cosa
-- que los use. Nada se arma con las dos capas apagadas. Quien ofrece algo
-- (misiones, comercio, un guardia que charla: banderas) no cuenta: es de los tuyos.
--
--   Pe.Indexar(listo)  Pe.Lista(zona) -> { { c, peligro }, ... }  Pe.Refrescar()
--   Pe.Peligro(c, nivel) -> "alto" | "medio" | nil
--   Pe.Raros(zona) -> { criatura, ... }
--   Pe.Reloj(c, ahora) -> texto, falta (s; 0 = ya pudo volver) | nil
--   Pe.VioCaer(id, cuando)   Pe.Vistos() -> { [id] = cuándo }

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local Geo = M.Geo

local type, ipairs, pairs, pcall, tonumber, format, floor, abs = type, ipairs, pairs, pcall, tonumber, string.format, math.floor, math.abs
local sort = table.sort

local Pe = {}
M.Peligros = Pe

local CAPA, CAPA_RAROS, CAPA_MINI = "mundo.peligros", "mundo.raros", "mundo.peligrosMinimapa"
Pe.CAPA, Pe.CAPA_RAROS, Pe.CAPA_MINI = CAPA, CAPA_RAROS, CAPA_MINI
local PINES_MINI = 5 -- 1.7.9 (46): peligros rojos en el minimapa, a lo más
local MINI_CADA = 20 -- s: con la capa del minimapa prendida, cada cuánto se miran los más cercanos
Pe.PINES_MINI = PINES_MINI
N.Fabrica("mundo", { peligrosMinimapa = true })
local PRESUPUESTO_MS = 1 -- por cuadro (1.5.0: los tres índices del mapa, 3 ms entre todos)
local PINES = 40
local PINES_RAROS = 30
local GRUPO = 6 -- 1.4.0 (72): % del mapa: los peligros más juntos que esto van en un solo pin con su número
local CERCA = 4 -- % del mapa: apariciones más juntas que esto comparten pin
local VISTO_MAX = 24 * 3600 -- s: lo que viste caer vale un día
local TOPE_VISTOS = 200
local OTRA_VEZ = 120        -- s: verlo muerto otra vez en este tiempo no cuenta como otra caída

local login = false
local indice        -- zona -> { criatura, ... } (nil: sin armar)
local raros         -- zona -> { raro, ... } (se arma con el índice)
local armando       -- { ids, i, porZona, raros, listo }

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end

local function rgb(nombre)
	local T = N.Kit
	if T and type(T.Color) == "function" then
		local ok, r, g, b = pcall(T.Color, nombre)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 1, 1, 1
end
local function color(nombre) local r, g, b = rgb(nombre) return { r, g, b, 1 } end

local function activa() return N.Ajuste(CAPA) ~= false end
local function activaRaros() return N.Ajuste(CAPA_RAROS) ~= false end
local function activaMini() return N.Ajuste(CAPA_MINI) ~= false end

local function ahora() return (time and time()) or 0 end

local function nivelJugador()
	local n = Geo.NivelJugador and Geo.NivelJugador()
	if n then return n end
	n = UnitLevel and UnitLevel("player")
	return not secreto(n) and tonumber(n) or 1
end

-- El nivel más alto que ya no da experiencia (gris), la regla del juego.
local function gris(nivel)
	local AD = rawget(_G, "AlfaDatos")
	if AD and type(AD.NivelGris) == "function" then return AD.NivelGris(nivel) end
	if nivel <= 5 then return 0 end
	if nivel <= 39 then return nivel - 5 - floor(nivel / 10) end
	if nivel <= 59 then return nivel - 1 - floor(nivel / 5) end
	return nivel - 9
end

-- -> "alto" (te pasa por 3 o más), "medio" o nil (no es peligro para ti).
function Pe.Peligro(c, nivel)
	nivel = nivel or nivelJugador()
	local hi = tonumber(c.levelMax) or tonumber(c.level)
	if not hi then return c.elite and "medio" or nil end
	if c.elite then
		if hi <= gris(nivel) then return nil end
	elseif c.rare then
		if hi < nivel + 2 then return nil end
	else
		return nil
	end
	return hi >= nivel + 3 and "alto" or "medio"
end

---------------------------------------------------------------------------
-- El índice
---------------------------------------------------------------------------
-- Los datos de Alfa, si ya están cargados.
local function datos()
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Listo and D.Listo() and D.Cada and D.Info and D.Mundo and D.EnMapa) then return nil end
	return D
end

local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	return (os and os.clock and os.clock() or 0) * 1000
end

-- Una criatura de AlfaDatos con la forma que se anota: élite y raro por su
-- rango, sus niveles, su tiempo de reaparición y cada punto en el mapa de su
-- zona (una cueva cuenta como su zona, Niveles.lua). Los jefes (rango 3) y lo
-- que tiene banderas (misiones, comercio, guardias) no. El nombre lo da el
-- juego o lo aprendido (si no, el cuadro dice su tipo y su nivel).
local RANGO = { [1] = { elite = true }, [2] = { elite = true, rare = true }, [4] = { rare = true } }
local function deDatos(D, id)
	-- 1.5.0 (paridad con la 1.4.6, basura): el rango y las banderas en crudo antes de armar la ficha
	-- (D.Info guarda una tabla por PNJ: recorrer los 30 000 dejaba ~30 MB por armar este índice).
	if D.Campos then
		local rango, banderas = D.Campos("pnj_info", id, 1, 4)
		if not RANGO[rango or 0] or (banderas or 0) ~= 0 then return nil end
	end
	local info = D.Info(id)
	local r = info and RANGO[info.rango]
	if not r or (info.banderas or 0) ~= 0 then return nil end
	local Nv, Cl = M.Niveles, N.Cliente
	local spawns = {}
	for _, p in ipairs(D.Mundo(id)) do
		local ui, x, y = D.EnMapa(p.c, p.wx, p.wy)
		local zona = ui and Nv and Nv.ZonaDe and Nv.ZonaDe(ui) or ui
		if zona and zona ~= ui and Cl and Cl.MundoAMapa then
			local ok, a, b = pcall(Cl.MundoAMapa, p.c, p.wx, p.wy, zona)
			x, y = ok and N.LeerNumero(a) or nil, ok and N.LeerNumero(b) or nil
		end
		if zona and x and y then spawns[#spawns + 1] = { map = zona, x = x, y = y } end
	end
	if #spawns == 0 then return nil end
	local nombre = D.Nombre and D.Nombre("pnj", id) or nil
	return { name = nombre, level = info.nivelMin, levelMax = info.nivelMax, elite = r.elite, rare = r.rare, spawns = spawns,
		reaparece = tonumber(info.reaparece) or 0 }
end
Pe.DeDatos = deDatos

-- 1.4.0 (72): un PNJ de tu facción (o de las dos) no es un peligro. Con
-- AlfaDatos ya no hay facción (quien tiene banderas queda fuera antes), pero
-- quien anote a mano una criatura con `faction` («A», «H», «AH») la respeta.
local FACCION = { Alliance = "A", Horde = "H" }
local function amistoso(f)
	if type(f) ~= "string" or f == "" then return false end
	if f == "AH" then return true end
	local mia = UnitFactionGroup and UnitFactionGroup("player")
	mia = not secreto(mia) and FACCION[mia] or nil
	return mia ~= nil and f:find(mia, 1, true) ~= nil
end
Pe.Amistoso = amistoso

-- Una criatura y sus apariciones en cada zona (agrupadas). Un punto puede
-- llevar su marco (f = "e": Era) y solo se juntan puntos del mismo marco
-- (los de AlfaDatos ya vienen en el mapa del juego: sin marco).
local function anotar(porZona, id, n, porZonaRaros)
	if type(n) ~= "table" or n.instance or n.boss or not (n.elite or n.rare) then return end
	if amistoso(n.faction) or (type(n.roles) == "table" and #n.roles > 0) then return end
	if type(n.spawns) ~= "table" then return end
	local zonas = {}
	for _, s in ipairs(n.spawns) do
		local map, x, y = tonumber(s.map), tonumber(s.x), tonumber(s.y)
		local f = s.f == "e" and "e" or nil
		if map and x and y then
			local g = zonas[map]
			if not g then g = {} zonas[map] = g end
			local junto = false
			for _, p in ipairs(g) do
				if p.f == f and abs(p.x - x) < CERCA and abs(p.y - y) < CERCA then junto = true break end
			end
			if not junto then g[#g + 1] = { x = x, y = y, f = f } end
		end
	end
	for map, puntos in pairs(zonas) do
		local c = { id = id, name = n.name, level = n.level, levelMax = n.levelMax,
			elite = n.elite and true or false, rare = n.rare and true or false, puntos = puntos,
			reaparece = tonumber(n.reaparece) or 0 }
		local lista = porZona[map]
		if not lista then lista = {} porZona[map] = lista end
		lista[#lista + 1] = c
		if c.rare and porZonaRaros then
			local l2 = porZonaRaros[map]
			if not l2 then l2 = {} porZonaRaros[map] = l2 end
			l2[#l2 + 1] = c
		end
	end
end

local function paso() -- (true: otro pedazo en el cuadro siguiente; un número: en esos segundos. N.PorPedazos)
	local b = armando
	if not b then return end
	local D = datos()
	if not D then armando = nil return end
	-- 1.5.0 (rendimiento): solo pinta en un mapa; con los dos cerrados se pausa
	-- y sigue al abrir uno (Indexar). Antes seguía detrás de lo que abrías después.
	-- 1.5.6 (R5): salvo el que se arma en un rato libre (b.libre: Marcas.lua, Mc.PrepararEnLibre).
	if not b.libre and M.MapaAbierto and not M.MapaAbierto() then b.pausado = true return end
	-- 1.7.0: lo que se arma en un rato libre, con el mapa cerrado, espera a la ventana que el jugador abrió y
	-- se está armando (N.Tarea.Cede: la Enciclopedia)
	if b.libre and not (M.MapaAbierto and M.MapaAbierto()) and N.Tarea and N.Tarea.Cede and N.Tarea.Cede() then
		return 0.25
	end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.peligros", function() N.PorPedazos(paso) end)
		return
	end
	-- 1.5.0 (rendimiento): el cuadro es de todos (N.Tarea, Reloj.lua): antes cada índice
	-- del mapa tomaba sus 3 ms aparte (tres a la vez: 9 ms más lo demás).
	local Tr = N.Tarea
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or reloj()
	-- 1.5.6 (R5): los ids de todos los PNJ se leen por partes (AD.PrepararIds): leerlos de
	-- una vez era el tirón de 11 ms de la primera apertura del mapa.
	if not b.ids then
		local sigue = function() return (not (Tr and Tr.Sigue) or Tr.Sigue(t0)) and reloj() - t0 < PRESUPUESTO_MS end
		if D.PrepararIds and not D.PrepararIds("pnj", sigue) then
			if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
			return true
		end
		-- (AlfaDatos.Ids: la lista misma, de solo lectura, sin copiarla; si no, una copia)
		local ids = D.Ids and D.Ids("pnj")
		if type(ids) ~= "table" then
			ids = {}
			D.Cada("pnj", function(id) ids[#ids + 1] = id end)
		end
		b.ids = ids
	end
	while b.i <= #b.ids do
		local id = b.ids[b.i]
		local ok, n = pcall(deDatos, D, id)
		if ok and n then anotar(b.porZona, id, n, b.raros) end
		b.i = b.i + 1
		-- (y nunca más de PRESUPUESTO_MS propios: es un índice de fondo, sin prisa)
		if Tr and Tr.Sigue and not Tr.Sigue(t0) then break end
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
	if b.i > #b.ids then
		indice, raros = b.porZona, b.raros
		armando = nil
		local fin = b.listo
		Pe.Refrescar()
		if fin then pcall(fin) end
	else
		return true
	end
end

-- Arma el índice (una vez, con AlfaDatos ya cargado); `listo` al terminar.
-- libre (1.5.6, R5): en un rato libre, con los mapas cerrados (no se pausa).
function Pe.Indexar(listo, libre)
	if indice then if listo then listo() end return true end
	if armando then
		if libre then armando.libre = true end
		-- (1.6.2: el que pide mientras se arma también se entera al terminar; antes su aviso se perdía y
		-- los pines de raros esperaban para siempre)
		if listo then
			local antes = armando.listo
			armando.listo = antes and function() pcall(antes) listo() end or listo
		end
		if armando.pausado then armando.pausado = nil N.PorPedazos(paso) end
		return false
	end
	local D = datos()
	if not D then return false end
	-- (los ids se leen en el primer paso, por partes)
	armando = { i = 1, porZona = {}, raros = {}, listo = listo, libre = libre and true or nil }
	N.PorPedazos(paso)
	return false
end

function Pe.Listo() return indice ~= nil end
-- (para el banco) anotar una criatura (con la forma de deDatos) y poner un índice armado a mano.
Pe.Anotar = anotar
function Pe.PonerIndice(t, r) indice, raros = t, r or raros or {} end
function Pe.Olvidar() indice, raros, armando = nil, nil, nil end
-- (para quien lo leía: el índice siempre sale de AlfaDatos)
Pe.DeAlfa = true

-- Los peligros de una zona para tu nivel, los más peligrosos primero.
function Pe.Lista(zona, nivel)
	local out = {}
	if not (indice and zona) then return out end
	nivel = nivel or nivelJugador()
	for _, c in ipairs(indice[zona] or {}) do
		local p = Pe.Peligro(c, nivel)
		if p then out[#out + 1] = { c = c, peligro = p } end
	end
	sort(out, function(a, b)
		if a.peligro ~= b.peligro then return a.peligro == "alto" end
		if a.c.rare ~= b.c.rare then return a.c.rare end
		return (tonumber(a.c.levelMax or a.c.level) or 0) > (tonumber(b.c.levelMax or b.c.level) or 0)
	end)
	return out
end

-- Los raros de una zona (todos), por nivel.
function Pe.Raros(zona)
	local out = {}
	for _, c in ipairs(raros and zona and raros[zona] or {}) do out[#out + 1] = c end
	sort(out, function(a, b)
		local la, lb = tonumber(a.levelMax or a.level) or 0, tonumber(b.levelMax or b.level) or 0
		if la ~= lb then return la < lb end
		return a.id < b.id
	end)
	return out
end

---------------------------------------------------------------------------
-- El reloj de los raros (R54)
---------------------------------------------------------------------------
local function vistos()
	local d = N.DatosPersonaje("mundo")
	if type(d.raros) ~= "table" then d.raros = {} end
	return d.raros
end
Pe.Vistos = vistos

-- Lo viejo se va; si hay demasiado, lo más viejo primero.
local function podar(t, cuando)
	local n, viejo, idViejo = 0, nil, nil
	for id, v in pairs(t) do
		if type(v) ~= "number" or cuando - v > VISTO_MAX then
			t[id] = nil
		else
			n = n + 1
			if not viejo or v < viejo then viejo, idViejo = v, id end
		end
	end
	if n > TOPE_VISTOS and idViejo then t[idViejo] = nil end
end

function Pe.VioCaer(id, cuando)
	id, cuando = tonumber(id), tonumber(cuando) or ahora()
	if not id then return false end
	local t = vistos()
	local antes = tonumber(t[id])
	if antes and cuando - antes < OTRA_VEZ then return false end
	t[id] = cuando
	podar(t, cuando)
	return true
end

-- «Suele volver en ~1 h», y si lo viste caer, lo que le falta.
function Pe.Reloj(c, cuando)
	if type(c) ~= "table" then return nil end
	cuando = cuando or ahora()
	local cada = tonumber(c.reaparece) or 0
	local visto = tonumber(vistos()[c.id])
	if visto and cuando - visto > VISTO_MAX then visto = nil end
	if visto and cada > 0 then
		local falta = visto + cada - cuando
		local hace = N.Duracion(cuando - visto, true)
		if falta > 0 then return format(L["Lo viste caer hace %s: vuelve en ~%s."], hace, N.Duracion(falta, true)), falta end
		return format(L["Lo viste caer hace %s: ya pudo volver."], hace), 0
	end
	if visto then return format(L["Lo viste caer hace %s."], N.Duracion(cuando - visto, true)), nil end
	if cada > 0 then return format(L["Suele volver en ~%s."], N.Duracion(cada, true)), nil end
	return nil
end

-- El id de una criatura por su GUID («Creature-0-...-id-...»), si se puede leer.
local function idDe(unidad)
	local g = UnitGUID and UnitGUID(unidad)
	if type(g) ~= "string" or secreto(g) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end

local function mirar(unidad)
	if not (activaRaros() and raros) then return end
	local Cl = N.Cliente
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return end
	local id = idDe(unidad)
	if not id then return end
	local muerto = UnitIsDead and UnitIsDead(unidad)
	if secreto(muerto) or not muerto then return end
	local D = rawget(_G, "AlfaDatos")
	local info = D and D.Info and D.Listo and D.Listo() and D.Info(id)
	if not (info and (info.rango == 2 or info.rango == 4)) then return end
	if Pe.VioCaer(id) then Pe.Pronto(1) end
end
Pe.Mirar = mirar

---------------------------------------------------------------------------
-- Las capas
---------------------------------------------------------------------------
local function textoNivel(c)
	local lo, hi = tonumber(c.level), tonumber(c.levelMax)
	if lo and hi and hi ~= lo then return format("%d-%d", lo, hi) end
	return lo and tostring(lo) or "?"
end

local function tipo(c)
	if c.rare and c.elite then return L["Raro élite"] end
	if c.rare then return L["Raro"] end
	return L["Élite"]
end

local function nombreDe(c)
	if type(c.name) == "string" and not secreto(c.name) and c.name ~= "" then return c.name end
	return format(L["%s, nivel %s"], tipo(c), textoNivel(c))
end

-- 1.4.0 (72): los peligros cercanos van juntos en un pin con su número
-- (insignia), del color del peor; el cuadro dice quiénes son. Primero los
-- de cerca de ti. Como mucho PINES pines.
local function aqui(zona)
	local Mp = C_Map
	if not (Mp and Mp.GetPlayerMapPosition) then return nil end
	local ok, pos = pcall(Mp.GetPlayerMapPosition, zona, "player")
	if not (ok and pos) then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	if secreto(x) or secreto(y) or type(x) ~= "number" or type(y) ~= "number" then return nil end
	return x * 100, y * 100
end

function Pe.Grupos(zona, nivel)
	local grupos = {}
	for _, e in ipairs(Pe.Lista(zona, nivel)) do
		for _, pt in ipairs(e.c.puntos) do
			local g
			for _, h in ipairs(grupos) do
				if h.f == pt.f and abs(h.x - pt.x) < GRUPO and abs(h.y - pt.y) < GRUPO then g = h break end
			end
			if g then
				g.n = g.n + 1
				if e.peligro == "alto" then g.peligro = "alto" end
				if e.c.rare then g.raro = true end
				local ya = false
				for _, c in ipairs(g.criaturas) do if c == e.c then ya = true break end end
				if not ya then g.criaturas[#g.criaturas + 1] = e.c end
			else
				grupos[#grupos + 1] = { x = pt.x, y = pt.y, f = pt.f, n = 1, peligro = e.peligro, raro = e.c.rare, criaturas = { e.c } }
			end
		end
	end
	local px, py = aqui(zona)
	sort(grupos, function(a, b)
		if a.peligro ~= b.peligro then return a.peligro == "alto" end
		if px then
			local da = (a.x - px) ^ 2 + (a.y - py) ^ 2
			local db = (b.x - px) ^ 2 + (b.y - py) ^ 2
			if da ~= db then return da < db end
		end
		return a.n > b.n
	end)
	return grupos
end

-- El pin de un grupo de peligros (el mapa y, tenue, el minimapa).
local function pinGrupo(zona, g)
	local p = g.peligro
	local col = color(p == "alto" and "danger" or "warning")
	local primera = g.criaturas[1]
	local nombre = g.n > 1 and format(L["%d peligros aquí"], g.n) or (primera.name or L["Criatura peligrosa"])
	return {
		map = zona, x = g.x, y = g.y, f = g.f, icon = g.raro and "map:rare" or "map:kill", size = g.n > 1 and 16 or 14,
		color = col, ring = col, badge = g.n > 1 and g.n or nil,
		priority = p == "alto" and 3 or 2, label = nombre,
		tooltip = function(tip)
			tip:SetText(nombre, rgb(p == "alto" and "danger" or "warning"))
			for i, c in ipairs(g.criaturas) do
				if i > 6 then
					tip:AddLine(format(L["y %d más"], #g.criaturas - 6), rgb("textDim"))
					break
				end
				tip:AddLine(format("%s  \194\183  %s", c.name or L["Criatura peligrosa"], format(L["%s, nivel %s"], tipo(c), textoNivel(c))), rgb("textDim"))
			end
			tip:AddLine(p == "alto" and L["Muy peligroso para tu nivel: mejor con grupo o rodéalo."]
				or L["Pega fuerte: ve con cuidado y con la vida llena."], rgb(p == "alto" and "danger" or "text"))
		end,
	}
end

local function pines(zona)
	local lista = {}
	for _, g in ipairs(Pe.Grupos(zona)) do
		if #lista >= PINES then break end
		lista[#lista + 1] = pinGrupo(zona, g)
	end
	return lista
end
Pe.Pines = pines

-- Los raros: un pin por punto (a lo más PINES_RAROS), con su reloj en el cuadro.
-- 1.7.9 (mejora 41): una sola capa de raros en los mapas. Antes «Raros en el mapa» (rares.rare,
-- RarosPines.lua) pintaba los mismos raros del mismo índice y salían encimados; ahora esta trae
-- lo suyo: el que viste hace poco (2 h) brilla y dice cuándo lo viste, los que viste y los datos
-- no traen (lo de Forever) también salen, y clic = su ficha, Mayús+clic = la flecha.
-- RarosPines solo pinta el minimapa mientras esta esté prendida (y Pines.lua CUBRE por si acaso).
local RECIENTE = 2 * 3600
Pe.RECIENTE = RECIENTE
local function historial()
	local R = rawget(_G, "AlfaRaros")
	if not (type(R) == "table" and type(R.Historial) == "function") then return {} end
	local ok, h = pcall(R.Historial)
	return ok and type(h) == "table" and h or {}
end
local function reloj2() return (N.Cliente and N.Cliente.Ahora and N.Cliente.Ahora()) or ahora() end

local function alClicRaro(id, nombre, zona, x, y)
	return function()
		if IsShiftKeyDown and IsShiftKeyDown() then
			local V = N.Viaje
			if V and V.Destino then V.Destino(zona, x, y, nombre) end
			return
		end
		if id and N.Emitir then N.Emitir("SHOW_RARES", "rare", id) end
	end
end

local function pinesRaros(zona)
	local lista = {}
	local col, nivel = color("rare"), nivelJugador()
	local h, cuando = historial(), reloj2()
	local deDatos = {}
	local function poner(c, puntos, visto)
		local peligro = Pe.Peligro(c, nivel)
		local reciente = visto and tonumber(visto.t) and cuando - visto.t < RECIENTE or false
		for _, pt in ipairs(puntos) do
			if #lista >= PINES_RAROS then return end
			local nombre = nombreDe(c)
			lista[#lista + 1] = {
				map = zona, x = pt.x, y = pt.y, f = pt.f, icon = "map:rare", size = 14, color = col,
				ring = peligro == "alto" and color("danger") or nil, glow = reciente or nil,
				priority = reciente and 3 or 2, label = nombre,
				onClick = alClicRaro(c.id, nombre, zona, pt.x, pt.y),
				tooltip = function(tip)
					tip:SetText(nombre, rgb("rare"))
					tip:AddLine(format(L["%s, nivel %s"], tipo(c), textoNivel(c)), rgb("textDim"))
					if visto and tonumber(visto.t) and N.Duracion then
						tip:AddLine(format(L["Lo viste hace %s."], N.Duracion(reloj2() - visto.t, true)), rgb("text"))
					end
					local texto, falta = Pe.Reloj(c)
					if texto then tip:AddLine(texto, rgb(falta == 0 and "success" or "text")) end
					if peligro == "alto" then tip:AddLine(L["Muy peligroso para tu nivel: mejor con grupo o rodéalo."], rgb("danger")) end
					tip:AddLine(L["Clic: su ficha"], rgb("textDim"))
					tip:AddLine(L["Mayús+clic: la flecha hasta ahí"], rgb("textDim"))
				end,
			}
		end
	end
	for _, c in ipairs(Pe.Raros(zona)) do
		deDatos[c.id] = true
		poner(c, c.puntos, h["rare:" .. tostring(c.id)])
	end
	-- Los que viste en esta zona y los datos no traen (lo de Forever).
	for _, e in pairs(h) do
		if #lista >= PINES_RAROS then break end
		if type(e) == "table" and e.kind == "rare" and tonumber(e.map) == zona and tonumber(e.x) and tonumber(e.y)
			and not (e.id and deDatos[e.id]) then
			local c = { id = e.id, name = e.name, level = e.level, rare = true, reaparece = 0 }
			poner(c, { { x = tonumber(e.x), y = tonumber(e.y) } }, e)
		end
	end
	return lista
end
Pe.PinesRaros = pinesRaros

-- 1.7.9 (46): solo los élites rojos (te pasan por 3 niveles o más), los PINES_MINI más cercanos,
-- tenues, para el minimapa. (Revisión: un raro que no es élite también da «alto» en Pe.Peligro; un
-- grupo entra solo si trae un élite rojo: lo que dice la capa.)
local function eliteRojo(g, nivel)
	for _, c in ipairs(g.criaturas) do
		if c.elite and Pe.Peligro(c, nivel) == "alto" then return true end
	end
	return false
end
Pe.EliteRojo = eliteRojo

local function pinesMinimapa(zona)
	local out = {}
	local nivel = nivelJugador()
	for _, g in ipairs(Pe.Grupos(zona, nivel)) do
		if #out >= PINES_MINI or g.peligro ~= "alto" then break end -- (los altos van primero)
		if eliteRojo(g, nivel) then
			local q = pinGrupo(zona, g)
			q.state, q.size, q.minimapSize, q.priority, q.label = "dim", 12, 12, 1, nil
			out[#out + 1] = q
		end
	end
	return out
end
Pe.PinesMinimapa = pinesMinimapa

local function poner(Pins, capa, lista, mini)
	if lista and #lista > 0 then
		Pins.Capa(capa, lista, mini and { mundo = false, minimapa = true } or { mundo = true, minimapa = false })
	else
		Pins.Limpiar(capa)
	end
end

-- 1.7.9 (46, integración: carga al entrar): el índice de todos los PNJ son ~9 MB que se apartan; con la
-- capa del minimapa prendida de fábrica se armaba al entrar para todos. Ahora el minimapa usa el que
-- arma el mapa (al abrirlo una vez en la sesión) y nunca lo pide solo, mientras los datos no traigan
-- los PNJ por zona (apuntado para otra versión).
local function indexarParaMinimapa() end

function Pe.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	local zona = M.Descubrir and M.Descubrir.Zona()
	local p, r, mini = activa(), activaRaros(), activaMini()
	if not ((p or r or mini) and zona) then Pins.Limpiar(CAPA) Pins.Limpiar(CAPA_RAROS) Pins.Limpiar(CAPA_MINI) return end
	if not indice then
		Pins.Limpiar(CAPA)
		Pins.Limpiar(CAPA_RAROS)
		Pins.Limpiar(CAPA_MINI)
		-- (1.5.0, carga contra la 1.4.6: sus pines son del mapa; el índice se arma con un mapa
		-- abierto, no porque la guía cargó los datos al entrar)
		if M.MapaAbierto == nil or M.MapaAbierto() then Pe.Indexar()
		elseif mini then indexarParaMinimapa() end
		return
	end
	poner(Pins, CAPA, p and pines(zona) or nil)
	poner(Pins, CAPA_RAROS, r and pinesRaros(zona) or nil)
	poner(Pins, CAPA_MINI, mini and pinesMinimapa(zona) or nil, true)
end

-- 1.7.9 (46): solo la capa del minimapa (los más cercanos a donde estás ahora).
function Pe.RefrescarMinimapa()
	local Pins = N.Pines
	if not (login and Pins and indice) then return end
	local zona = M.Descubrir and M.Descubrir.Zona()
	poner(Pins, CAPA_MINI, (zona and activaMini()) and pinesMinimapa(zona) or nil, true)
end

local pendiente = false
local function pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, e = pcall(Pe.Refrescar)
		if not ok then N.Error(e) end
	end)
end
Pe.Pronto = pronto

if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		login = true
		N.Despues(8, Pe.Refrescar)
		-- 1.7.9 (46): los más cercanos cambian al caminar (fuera de pelea; quieto, nada que hacer).
		if N.Cada then
			N.Cada("mundo.peligrosMinimapa", MINI_CADA, function()
				if not activaMini() or (InCombatLockdown and InCombatLockdown()) then return end
				-- (revisión: sin índice, pedirlo en un rato libre si los datos de Alfa ya están; antes
				-- este reloj salía y el minimapa esperaba a cambiar de zona)
				if not indice then indexarParaMinimapa() return end
				local ok, e = pcall(Pe.RefrescarMinimapa)
				if not ok then N.Error(e) end
			end)
		end
		local Lya = rawget(_G, "AlfaLya")
		if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
			pcall(Lya.Ensenar, { id = "mundo.peligros", icono = "ic-raros", modulo = "mundo",
				pregunta = L["¿Qué es peligroso en esta zona?"],
				respuesta = L["En el mapa de Alfa, la capa «Peligros» marca los élites y los raros de tu zona que te pueden ganar: en rojo los que te pasan por mucho. Se arma al abrir el mapa."] })
		end
	end)
end

for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP" }) do
	-- 1.3.7: al subir de nivel, tras la animación del juego (N.TrasNivel).
	local fn = function() if login then pronto(2) end end
	N.Evento(ev, ev == "PLAYER_LEVEL_UP" and N.TrasNivel and N.TrasNivel("mundo.peligros", fn) or fn)
end
-- R54: un raro muerto en tu blanco o bajo el ratón (nada en combate que pese: una búsqueda por id).
N.Evento("PLAYER_TARGET_CHANGED", function() pcall(mirar, "target") end)
N.Evento("UPDATE_MOUSEOVER_UNIT", function() pcall(mirar, "mouseover") end)
-- Los datos de Alfa, al cargarse (por quien sea).
N.Evento("ADDON_LOADED", function(_, nombre)
	if nombre == "Alfa_Datos" and login and (activa() or activaRaros() or activaMini()) then pronto(2) end
end)
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(path)
		if path == "" or path == "mundo" or path == CAPA or path == CAPA_RAROS or path == CAPA_MINI then pronto(0) end
	end)
	-- 1.7.9 (41): un raro recién visto brilla en «Raros de tu zona» (lo visto cambia a menudo: cada 30 s basta).
	N.Escuchar("RARES_HISTORY", function() if login and activaRaros() and indice then pronto(30) end end)
end
