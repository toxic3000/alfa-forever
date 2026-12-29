-- Alfa - Builds: equipo meta por ranura (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: recorre el catálogo de objetos de Alfa (Alfa_Datos_Objetos: AlfaDatos.Objeto,
-- se carga a pedido y solo fuera de combate; antes el Codex y el ItemDB del motor),
-- se queda con los que tu clase puede usar cerca de tu nivel, los puntúa con los
-- pesos del build (Pesos.lua, N.Equipo.Puntuar, con las estadísticas del catálogo:
-- también los bonos de equipar) y guarda los mejores de cada ranura. El trabajo se
-- reparte en pedazos por cuadro para no trabar el juego. "Cómo conseguirlo" es el
-- «Guíame» de la Enciclopedia (AlfaEnciclopedia.Guiar) y «De dónde sale», su
-- AlfaEnciclopedia.Subtitulo. Los nombres, del juego.
--
--   E.Buscar(build, alListo)   alListo(resultado | nil, razon)
--       1.7.2 (34): 4.º valor op = { pesos, porGrupo, vale = fn(id) -> bool }: otros pesos, más de
--       POR_GRUPO por ranura y solo las piezas que `vale` acepte (Floja.lua)
--       1.7.7 (33): sin op, la búsqueda honesta: el filtro y el orden de tu ficha (Floja.lua: Fl.Vale, Fl.Fuente,
--       Fl.Precio) y, con tu plan activo, los pesos de N.Equipo. Cada pieza trae `fuente` (tipo) y, por ranura, primero lo
--       que antes consigues para lo que ganas; lo que no puedes ir a buscar no sale. Sin nada: grupos vacíos (un vacío honesto).
--   E.Resultado(build) -> resultado en caché (mismo build y nivel) | nil
--   E.Guiar(itemID)            abre la guía para conseguirlo
--   E.Ocupado() -> bool, avance (0..1)
--
-- resultado = { grupos = { { clave, nombre, slots, items = { { id, puntos,
--   req, calidad, mejora (porcentaje sobre lo que llevas | nil) } } } }, nivel }

local ADDON, M = ...
local N, L = M.N, M.L
local function Eq() return N.Equipo end
local function Datos() return rawget(_G, "AlfaDatos") end
local format = string.format

-- Un objeto del catálogo como lo lee N.Equipo.DeRegistro (y su nivel de objeto).
local function registro(AD, id)
	local r = AD.Objeto(id)
	if not r then return nil end
	return { inv = r.inv, clase = r.clase, subclase = r.subclase, req = r.req, calidad = r.calidad, quality = r.calidad,
		stats = r.stats, unique = r.unico, allow = r.clases, ilvl = r.ilvl, grupo = r.grupo, velocidad = r.velocidad }
end
local E = {}
M.Equipo = E

local POR_GRUPO = 4
local POR_CUADRO = 300
local ATRAS, ADELANTE = 6, 3 -- niveles: de cuánto antes y cuánto después

-- Grupos en el orden de la hoja de personaje. inv: tipos de inventario del
-- juego (Enum.InventoryType, N.Equipo.INV); slots: ranuras equipadas con las que se compara.
local GRUPOS = {
	{ clave = "cabeza", slot = 1, inv = { 1 }, slots = { 1 } },
	{ clave = "cuello", slot = 2, inv = { 2 }, slots = { 2 } },
	{ clave = "hombros", slot = 3, inv = { 3 }, slots = { 3 } },
	{ clave = "espalda", slot = 15, inv = { 16 }, slots = { 15 } },
	{ clave = "pecho", slot = 5, inv = { 5, 20 }, slots = { 5 } },
	{ clave = "munecas", slot = 9, inv = { 9 }, slots = { 9 } },
	{ clave = "manos", slot = 10, inv = { 10 }, slots = { 10 } },
	{ clave = "cintura", slot = 6, inv = { 6 }, slots = { 6 } },
	{ clave = "piernas", slot = 7, inv = { 7 }, slots = { 7 } },
	{ clave = "pies", slot = 8, inv = { 8 }, slots = { 8 } },
	{ clave = "anillo", slot = 11, inv = { 11 }, slots = { 11, 12 } },
	{ clave = "abalorio", slot = 13, inv = { 12 }, slots = { 13, 14 } },
	{ clave = "principal", slot = 16, inv = { 13, 21, 17 }, slots = { 16 } },
	{ clave = "secundaria", slot = 17, inv = { 13, 22, 14, 23 }, slots = { 17 } },
	{ clave = "distancia", slot = 18, inv = { 15, 25, 26, 28 }, slots = { 18 } },
}
E.GRUPOS = GRUPOS

local NOMBRE = {
	cabeza = L["Cabeza"], cuello = L["Cuello"], hombros = L["Hombros"], espalda = L["Espalda"], pecho = L["Pecho"],
	munecas = L["Muñecas"], manos = L["Manos"], cintura = L["Cintura"], piernas = L["Piernas"], pies = L["Pies"],
	anillo = L["Anillos"], abalorio = L["Abalorios"], principal = L["Mano principal"], secundaria = L["Mano secundaria"],
	distancia = L["A distancia"],
}

function E.NombreGrupo(g)
	local Q = Eq()
	local propio = Q and Q.NombreRanura(g.slot)
	if g.clave == "anillo" or g.clave == "abalorio" then propio = nil end
	return propio or NOMBRE[g.clave] or g.clave
end

-- Qué tipos de arma valen según el build: "2h" solo dos manos en la
-- principal y nada en la secundaria; "dual" dos de una mano; "escudo" una mano
-- y escudo; sin dato, cualquiera.
local ARMAS = {
	["2h"] = { principal = { [17] = true }, secundaria = {} },
	dual = { principal = { [13] = true, [21] = true }, secundaria = { [13] = true, [22] = true } },
	escudo = { principal = { [13] = true, [21] = true }, secundaria = { [14] = true, [23] = true } },
}

-- 1.3.7: ¿puedes usar dos armas? CanDualWield del juego; sin ella, por clase
-- 1.5.1: tu nivel. En mazmorras y en combate llega secreto: entonces el último
-- que se pudo leer (o el que sabe N.Equipo), nunca 1 (antes un guerrero de 40
-- «no podía» llevar dos armas dentro de una mazmorra).
local ultimoNivel
function E.MiNivel()
	local n = N.LeerNumero(UnitLevel("player"))
	if n and n > 0 then ultimoNivel = n return n end
	if ultimoNivel then return ultimoNivel end
	local Q = Eq()
	local yo = Q and Q.Jugador and Q.Jugador()
	return (type(yo) == "table" and tonumber(yo.nivel)) or 1
end

-- (pícaro siempre; guerrero desde el 10; cazador desde el 20).
function E.PuedeDosArmas()
	local f = rawget(_G, "CanDualWield")
	if type(f) == "function" then
		local ok, si = pcall(f)
		if ok and type(si) == "boolean" then return si end
	end
	local _, clase = UnitClass("player")
	-- 1.4.0: en mazmorras pueden llegar secretos (no se comparan)
	clase = N.Leer(clase)
	local nivel = E.MiNivel()
	return clase == "ROGUE" or (clase == "WARRIOR" and nivel >= 10) or (clase == "HUNTER" and nivel >= 20)
end

-- 1.3.7: ¿llevas un arma de dos manos en la principal?
function E.LlevasDosManos()
	local link = N.Cliente.Legible(GetInventoryItemLink("player", 16))
	if not link then return false end
	local f = (C_Item and C_Item.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
	if type(f) ~= "function" then return false end
	local ok, _, _, _, equipLoc = pcall(f, link)
	return ok and equipLoc == "INVTYPE_2HWEAPON"
end

-- t (la búsqueda): t.dual (puedes usar dos armas), t.dosManos (llevas una de dos manos).
local function permitido(b, g, inv, t)
	local a = b.armas and ARMAS[b.armas]
	if a and a[g.clave] then return a[g.clave][inv] == true end
	if g.clave == "secundaria" and t then
		-- Con un arma de dos manos no hay mano secundaria (ni escudo ni otra arma).
		if t.dosManos then return false end
		-- Un arma en la secundaria solo si puedes usar dos.
		if (inv == 13 or inv == 22) and not t.dual then return false end
	end
	return true
end

local grupoDeInv = {}
for _, g in ipairs(GRUPOS) do
	for _, inv in ipairs(g.inv) do
		grupoDeInv[inv] = grupoDeInv[inv] or {}
		table.insert(grupoDeInv[inv], g)
	end
end

local cache = {} -- build id -> resultado
local trabajo -- { build, ids, i, mejores, w, alListo, nivel }

function E.Ocupado()
	if not trabajo then return false, 0 end
	return true, (#trabajo.ids > 0) and (trabajo.i / #trabajo.ids) or 0
end

function E.Resultado(b)
	local r = b and cache[b.id]
	local nivel = E.MiNivel() -- 1.5.1: con el nivel secreto, el último que se leyó
	if r and r.nivel == nivel then return r end
	return nil
end

function E.Olvidar() for k in pairs(cache) do cache[k] = nil end end

-- 1.4.8: con N.Equipo (los pesos y el juicio propios de Alfa).
local function puntuar(info, w, offhand)
	local Q = Eq()
	if not Q then return nil end
	local ok, s = pcall(Q.Puntuar, info, w, offhand and true or false)
	return ok and type(s) == "number" and s or nil
end

-- ¿Entraría en la lista? (llena y con el último igual o mejor, no)
local function entra(lista, puntos, tope)
	local ultimo = lista and lista[tope or POR_GRUPO]
	return not ultimo or puntos > ultimo.puntos
end
local function insertar(lista, e, tope)
	tope = tope or POR_GRUPO
	local pos = #lista + 1
	for i, x in ipairs(lista) do
		if e.puntos > x.puntos then pos = i break end
	end
	if pos <= tope then
		table.insert(lista, pos, e)
		if #lista > tope then lista[#lista] = nil end
	end
end

-- 1.9.9: cuánto le mejora una pieza de la lista, con la única cuenta (N.Equipo.QueMejora: la de dos manos contra las dos
-- manos, la de una con lo mejor que trae para la otra, el arma lenta con su ventaja). Antes la hacía esta página por su lado,
-- y tu pieza más floja por el suyo.
--   E.Juzgar(it, gr, w) -> % (100 si no hay con qué comparar) | nil (no se sabe) ; deja it.mejora, it.vacio, it.duda
function E.Juzgar(it, gr, w)
	local Q = Eq()
	local r = Q and Q.QueMejora and Q.QueMejora(it.id, { catalogo = "solo", pesos = w, ranura = #gr.slots == 1 and gr.slots[1] or nil })
	it.mejora, it.vacio, it.duda, it.delta = nil, nil, nil, r and r.delta or nil
	if not r or r.incompleto or not r.delta then it.duda = true return nil end
	it.mejora = r.pct
	it.vacio = not r.pct
	return r.pct or 100
end

-- La mejora de cada objeto sobre lo que llevas puesto ahora.
function E.Mejoras(res, w)
	if not (res and w) then return end
	for _, gr in ipairs(res.grupos) do
		for _, it in ipairs(gr.items) do E.Juzgar(it, gr, w) end
	end
	res.viejo = nil
end

-- 1.7.7 (33): la búsqueda honesta, después de juntar: de dónde sale cada pieza (Fl.Fuente, en pedazos), fuera lo que no
-- puedes ir a buscar, y por ranura primero lo que antes consigues para lo que ganas (como tu ficha).
local function cerrar(t, res)
	trabajo = nil
	cache[t.build.id] = res
	if t.alListo then t.alListo(res) end
end

local function honesta(t, res)
	local Fl = M.Floja
	local items = {}
	for _, gr in ipairs(res.grupos) do for _, it in ipairs(gr.items) do items[#items + 1] = { gr = gr, it = it } end end
	local i = 0
	t.fase = "fuentes"
	local pedazo
	pedazo = function()
		if InCombatLockdown() then
			N.FueraDeCombate("builds.equipoHonesta", function() N.PorPedazos(pedazo) end)
			return nil
		end
		local Tr = N.Tarea
		local t0 = Tr and Tr.Abrir and Tr.Abrir() or nil
		local ok, err = pcall(function()
			repeat
				i = i + 1
				local x = items[i]
				if not x then break end
				local f = Fl.Fuente(x.it.id, t.nivel)
				if f then
					local mejora = E.Juzgar(x.it, x.gr, t.w) or 0
					x.it.fuente, x.it.precio = f.tipo, Fl.Precio(f, mejora)
					x.it.vale = mejora >= (Fl.MINIMO or 0)
				else
					x.it.fuera = true
				end
			until t0 and not Tr.Sigue(t0)
		end)
		if t0 then Tr.Cerrar(t0, "Alfa_Builds/Equipo.lua") end
		if not ok then
			trabajo = nil
			N.Error(err)
			if t.alListo then pcall(t.alListo, nil, "codex") end
			return nil
		end
		if items[i] then return true end
		local grupos = {}
		for _, gr in ipairs(res.grupos) do
			local quedan = {}
			for _, it in ipairs(gr.items) do if not it.fuera then quedan[#quedan + 1] = it end end
			table.sort(quedan, function(a, b)
				if a.vale ~= b.vale then return a.vale == true end
				if a.vale and a.precio ~= b.precio then return a.precio < b.precio end
				return a.puntos > b.puntos
			end)
			for k = POR_GRUPO + 1, #quedan do quedan[k] = nil end
			gr.items = quedan
			if #quedan > 0 then grupos[#grupos + 1] = gr end
		end
		res.grupos, res.honesta = grupos, true
		cerrar(t, res)
		return nil
	end
	N.PorPedazos(pedazo)
end

local function terminar()
	local t = trabajo
	local res = { grupos = {}, nivel = t.nivel, build = t.build.id }
	for _, g in ipairs(GRUPOS) do
		local items = t.mejores[g.clave] or {}
		if g.clave == "principal" then for _, it in ipairs(t.mejores.dosManos or {}) do items[#items + 1] = it end end
		if #items > 0 then
			res.grupos[#res.grupos + 1] = { clave = g.clave, nombre = E.NombreGrupo(g), items = items, slot = g.slot, slots = g.slots }
		end
	end
	-- (con muchas por ranura, quien las pidió las juzga una por una y por partes: E.Juzgar)
	if t.honesta then return honesta(t, res) end
	if (t.porGrupo or POR_GRUPO) <= POR_GRUPO then E.Mejoras(res, t.w) end
	cerrar(t, res)
end

local trozo

local function paso()
	local t = trabajo
	if not t then return end
	if InCombatLockdown() then
		-- En combate se espera: se sigue al salir.
		N.FueraDeCombate(function() N.Despues(0.2, paso) end)
		return
	end
	-- Un objeto raro de la base no deja la búsqueda trabada en "Buscando…"
	-- para siempre: se reporta y la página vuelve a ofrecer buscar.
	-- 1.7.2 (34): con el presupuesto de todos (N.Tarea); antes, 300 piezas por cuadro tardaran lo que tardaran.
	local Tr = N.Tarea
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or nil
	t.t0 = t0
	local ok, err = pcall(trozo, t)
	if t0 then Tr.Cerrar(t0, "Alfa_Builds/Equipo.lua") end
	if ok and t.acabo then ok, err = pcall(terminar) end
	if not ok then
		if trabajo == t then trabajo = nil end
		N.Error(err)
		if t.alListo then pcall(t.alListo, nil, "codex") end
	end
end

-- 1.9.1 (21): lo barato primero. Antes se armaba el registro completo (con sus tablas) de cada uno de los ~17 000 objetos
-- del catálogo, y sus fuentes, para quedarse con unos cientos: 78 MB de basura en una sesión del juego de Toxic. Ahora se leen
-- cinco números de la línea y solo se arma el que pasa. -> false si seguro no sirve
local function puede(AD, id, t)
	if not AD.Campos then return true end
	local calidad, inv, req, ilvl, grupo = AD.Campos("catalogo", id, 3, 4, 5, 6, 13)
	if not calidad then return true end -- (sin línea o sin calidad: lo dice su registro)
	if calidad < 2 or calidad > 4 or not grupoDeInv[inv or 0] or AD.GRUPO[grupo or 0] then return false end
	req, ilvl = req or 0, ilvl or 0
	if req > 0 then return req <= t.nivel + ADELANTE and req >= t.nivel - ATRAS end
	return ilvl <= t.nivel + ADELANTE + 2 and ilvl >= t.nivel - ATRAS
end

trozo = function(t)
	local Q, AD = Eq(), Datos()
	local Tr = N.Tarea
	local fin = math.min(#t.ids, t.i + POR_CUADRO)
	for k = t.i + 1, fin do
		if t.t0 and k > t.i + 1 and k % 5 == 0 and not Tr.Sigue(t.t0) then fin = k - 1 break end
		local id = t.ids[k]
		local rec = puede(AD, id, t) and registro(AD, id) or nil
		if rec and not rec.grupo and grupoDeInv[rec.inv] and (rec.calidad or 0) >= 2 and (rec.calidad or 0) <= 4 then
			local req = rec.req or 0
			local cerca
			if req > 0 then
				cerca = req <= t.nivel + ADELANTE and req >= t.nivel - ATRAS
			else
				cerca = (rec.ilvl or 0) <= t.nivel + ADELANTE + 2 and (rec.ilvl or 0) >= t.nivel - ATRAS
			end
			if cerca then
				local info = Q.DeRegistro(rec, id)
				if info then
					local ok, usable, _, minLevel = pcall(Q.Usable, info)
					local sale -- (solo lo que se consigue: con alguna fuente en los datos; se mira al final, que es lo que más cuesta)
					if ok and usable and (minLevel or 0) <= t.nivel + ADELANTE then
						for _, g in ipairs(grupoDeInv[rec.inv]) do
							if permitido(t.build, g, rec.inv, t) then
								local s = puntuar(info, t.w, g.clave == "secundaria")
								-- (1.9.9: con muchas por ranura, las de dos manos en su propia lista: puntúan más sueltas, pero quitan
								-- las dos manos, y dejaban fuera a las de una)
								local clave = (rec.inv == 17 and (t.porGrupo or 0) > POR_GRUPO) and "dosManos" or g.clave
								if s and s > 0 and sale ~= false and entra(t.mejores[clave], s, t.porGrupo) then
									if sale == nil then sale = (AD.FuentesDe(id) and (not t.vale or t.vale(id))) and true or false end
								end
								if s and s > 0 and sale and entra(t.mejores[clave], s, t.porGrupo) then
									t.mejores[clave] = t.mejores[clave] or {}
									insertar(t.mejores[clave], { id = id, puntos = s, req = math.max(req, minLevel or 0), calidad = rec.calidad }, t.porGrupo)
								end
							end
						end
					end
				end
			end
		end
	end
	t.i = fin
	if t.alAvance then pcall(t.alAvance, t.i / math.max(1, #t.ids)) end
	if t.i >= #t.ids then
		t.acabo = true
	else
		N.Despues(0, paso)
	end
end

-- -> true | false, razon ("espera" | "codex" | "pesos" | "ocupado")
-- 1.4.8 (U26): en combate la búsqueda espera al final de la pelea («espera»).
local HONESTA_POR_GRUPO = 30 -- (las mismas que mira tu ficha por ranura: Fl.POR_GRUPO)

function E.Buscar(b, alListo, alAvance, op)
	local honestaPedida = op == nil
	op = op or {}
	if trabajo then return false, "ocupado" end
	if InCombatLockdown() then
		N.FueraDeCombate("builds.buscarEquipo", function()
			local ok, razon = E.Buscar(b, alListo, alAvance, op)
			if not ok and alListo then alListo(nil, razon) end
		end)
		return false, "espera"
	end
	local w = op.pesos or M.Pesos.Pesos(b)
	if not w then return false, "pesos" end
	local AD, Q = Datos(), Eq()
	if not (AD and AD.CargarObjetos and AD.CadaObjeto and AD.Objeto and Q) then return false, "codex" end
	if not AD.CargarObjetos() then return false, "codex" end
	-- 1.7.7 (33): sin opciones, la búsqueda honesta (el filtro y los pesos de tu ficha).
	local vale, porGrupo, conHonesta = op.vale, op.porGrupo, false
	local Fl = M.Floja
	if honestaPedida and Fl and Fl.Vale and Fl.Fuente and Fl.Precio and AD.Cargar and AD.Cargar(true) then
		local v = Fl.Vale()
		if v then
			vale, porGrupo, conHonesta = v, Fl.POR_GRUPO or HONESTA_POR_GRUPO, true
			if M.Pesos.Activa and M.Pesos.Activa() == b.id and Q.Pesos then w = Q.Pesos() or w end
		end
	end
	local ids = {}
	AD.CadaObjeto(function(id) ids[#ids + 1] = id end)
	if #ids == 0 then return false, "codex" end
	trabajo = { build = b, ids = ids, i = 0, mejores = {}, w = w, alListo = alListo, alAvance = alAvance, vale = vale, porGrupo = porGrupo, honesta = conHonesta,
		nivel = E.MiNivel(), dual = E.PuedeDosArmas(), dosManos = E.LlevasDosManos() }
	N.Despues(0, paso)
	return true
end

E.RAZONES = {
	espera = L["Lo hago en cuanto termine la pelea."],
	codex = L["No pude abrir la lista de objetos de Alfa. Revisa Alfa: te digo qué prender."],
	pesos = L["Esta clase no tiene pesos de estadísticas."],
	ocupado = L["Ya se está buscando, espera un momento."],
}

-- Nombre, color y de dónde sale.
-- 1.5.0: el nombre lo da el juego (en tu idioma); si aún no lo tiene se le pide
-- y la página se repinta al llegar (ITEM_DATA_LOAD_RESULT, abajo).
function E.Nombre(id)
	local n = N.Cliente.NombreObjeto(id)
	if n then return n end
	local AD = Datos()
	if AD and AD.PedirNombre then AD.PedirNombre("objeto", id) end
	return format(L["Objeto n.º %d"], tonumber(id) or 0)
end

-- De dónde sale, en corto (la Enciclopedia: AlfaEnciclopedia.Subtitulo).
function E.Origen(id)
	local Ec = rawget(_G, "AlfaEnciclopedia")
	if not (type(Ec) == "table" and type(Ec.Subtitulo) == "function") then return nil end
	local ok, s = pcall(Ec.Subtitulo, "item", id)
	return ok and s or nil
end

-- «Cómo conseguirlo»: el «Guíame» de la Enciclopedia; sin él, su ficha.
function E.Guiar(id, dueno)
	local Ec = rawget(_G, "AlfaEnciclopedia")
	if type(Ec) ~= "table" then return false end
	if type(Ec.Guiar) == "function" then
		local ok, si, texto = pcall(Ec.Guiar, "item", id, dueno)
		if ok and si then return true, texto end
		if ok and texto then return false, texto end
	end
	if type(Ec.Abrir) == "function" then pcall(Ec.Abrir, "item", id) return true end
	return false
end

local repintar
N.Evento("ITEM_DATA_LOAD_RESULT", function()
	if repintar or not (M.Pagina and M.Pagina.Rehacer and M.Pagina.Visible and M.Pagina.Visible()) then return end
	repintar = true
	N.Despues(0.5, function()
		repintar = nil
		pcall(M.Pagina.Rehacer)
	end)
end)

-- 1.4.8: con los eventos del juego (antes el aviso GEAR_UPDATED del motor).
-- Al cambiar de nivel, E.Resultado ya no da lo de antes (mira el nivel).
N.Evento("PLAYER_EQUIPMENT_CHANGED", function()
	for _, r in pairs(cache) do r.viejo = true end
end)
