-- Alfa - Rutas: las guías de oficios de Alfa (toxic3000 / La Jauría). GPL-3.0.
-- 1.3.9, pedido de Toxic: «las guías de profesiones están algo genéricas, por
-- no decir que son de ayuda cero».
--
-- Una guía por oficio, por tramos (1–75, 75–150, 150–225, 225–300), armada
-- para tu personaje cuando la pides (nunca al entrar):
--   * recolección (OficiosJuntar.lua): en cada tramo, la mejor zona para tu
--     facción y tu nivel con su ruta de nodos (Recolección), qué nodos dan
--     puntos y en qué color, cuándo ir al instructor y la herramienta;
--   * fabricación (OficiosCrear.lua): las recetas de cada tramo en orden (de
--     los datos de Alfa: la más barata que sigue en naranja o amarillo),
--     cuántas hacer, los materiales del tramo con lo que ya tienes y lo de tus
--     otros personajes descontado, dónde comprar lo que se vende, dónde se
--     junta lo demás y dónde aprender cada receta.
-- Cada paso tiene su meta real (la habilidad, «hasta N») y se salta solo si
-- ya la pasaste (`when` de habilidad), así «Restablecer esta guía» sabe
-- dónde vas. Son guías del motor propio (AlfaGuia, categoría "oficio",
-- ids alfa-oficios/<oficio>), con la categoría Profesiones de la Biblioteca y
-- del Asistente.
-- 1.5.0: los textos ya llevan el nombre del juego (Of.Tok da el nombre, no un
-- «{item:id}» que traducía el motor viejo). Oleada 3: los instructores de cada
-- rango, las recetas (colores, reactivos, quién las enseña o las vende), lo que
-- se compra y a quién y lo que se junta salen de los datos de Alfa (AlfaDatos y
-- Alfa_Datos_Objetos, de VMaNGOS y CMaNGOS: leerPropios), nunca de las guías de
-- otro addon.
--
-- Al cargar solo se registra una ficha corta por oficio (sin pasos de verdad);
-- la guía se arma al abrirla (Of.Abrir, la Biblioteca, el Asistente,
-- Comercio > Oficios) o si se abre la ficha por su cuenta (una pestaña
-- guardada): ALFA_GUIA la arma en cuanto puede.
--
--   Of.Id(linea) -> "alfa-oficios/mineria" ; Of.LineaDe(id) -> linea | nil
--   Of.Habilidad(linea) -> rank, max | nil
--   Of.Armar(linea) -> def | nil, motivo        (sin registrarla)
--   Of.Preparar(id) -> true si la armó (para la Biblioteca)
--   Of.Abrir(linea) -> ok                       (la arma, la registra y la abre, de una vez)
--   Of.Pedir(linea, alAbrir) -> ok              1.7.2: lo mismo desde un clic, en el fondo: de una vez eran 50-120 ms
--                                               en el clic (la primera vez lee cientos de objetos). Se abre sola en
--                                               un momento; si pides otra antes, gana la última.
--   Of.EnFondo(linea, alListo(r | nil, motivo)) 1.7.2: solo armarla, por pedazos (una a la vez por oficio). r lleva su
--                                               def y su ctx: Of.Poner(r) la registra
--   Of.Vista(linea, alCambiar) -> def | nil     1.7.2: la última armada, para enseñar sus pasos sin armarla al pintar;
--                                               si cambió algo tuyo la rehace en el fondo y avisa
--   Of.Oculta(g) -> bool                        (la guía de oficio vieja que esta reemplaza)
--   AlfaRuta.GuiaOficio(linea), AlfaRuta.TieneGuiaOficio(linea)

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local D = M.OficiosDatos
local Of = {}
M.OficiosGuia = Of

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local floor, ceil, max, min, format, concat = math.floor, math.ceil, math.max, math.min, string.format, table.concat

local PACK = "alfa-oficios"
Of.PACK = PACK

local function num(v)
	if v == nil or N.Secreto(v) then return nil end
	return tonumber(v)
end
Of.num = num

---------------------------------------------------------------------------
-- Ids y habilidad
---------------------------------------------------------------------------

local porId = {}
for linea, o in pairs(D.OFICIOS) do porId[PACK .. "/" .. o.clave] = linea end

function Of.Id(linea)
	local o = D.OFICIOS[linea]
	return o and (PACK .. "/" .. o.clave) or nil
end
function Of.LineaDe(id) return type(id) == "string" and porId[id] or nil end

function Of.Habilidad(linea)
	local C = N.Cliente
	if not (C and C.RangoOficio) then return nil end
	local ok, r, mx = pcall(C.RangoOficio, linea)
	if not ok then return nil end
	r, mx = num(r), num(mx)
	if not r or not mx or mx <= 0 then return nil end
	return r, mx
end

-- El nombre del oficio en el idioma del cliente.
local ES = { [186] = "Minería", [182] = "Herboristería", [393] = "Desuello", [164] = "Herrería", [171] = "Alquimia",
	[197] = "Sastrería", [165] = "Peletería", [202] = "Ingeniería", [333] = "Encantamiento", [185] = "Cocina", [129] = "Primeros auxilios",
	[356] = "Pesca" }
function Of.Nombre(linea)
	local C = N.Cliente
	local n = C and C.NombreOficio and C.NombreOficio(linea)
	if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	-- (sin el nombre del juego: el de Alfa, en tu idioma)
	return L[ES[linea] or "?"]
end

local function jugador()
	local C = N.Cliente
	return C and C.Jugador and C.Jugador() or {}
end
Of.Jugador = jugador

local function codigoFaccion(p)
	return (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
end
Of.CodigoFaccion = codigoFaccion

---------------------------------------------------------------------------
-- Lo que tienes: aquí (bolsas y banco) y en tus otros personajes (Bolsas)
---------------------------------------------------------------------------

function Of.Aqui(id)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Cuantos) == "function" then
		local ok, n = pcall(B.Cuantos, id)
		if ok and type(n) == "number" then return n end
	end
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemCount) or rawget(_G, "GetItemCount")
	if type(f) == "function" then
		local ok, n = pcall(f, id, true)
		if ok then return num(n) or 0 end
	end
	return 0
end

-- -> total, { { nombre, n }, ... } de tus otros personajes de esta facción
function Of.Otros(id)
	local B = rawget(_G, "AlfaBolsas")
	if not (type(B) == "table" and type(B.QuienTiene) == "function") then return 0, {} end
	local ok, lista = pcall(B.QuienTiene, id)
	if not ok or type(lista) ~= "table" then return 0, {} end
	local total, quien = 0, {}
	for _, x in ipairs(lista) do
		local n = (tonumber(x.bolsas) or 0) + (tonumber(x.banco) or 0)
		if n > 0 and not x.otraFaccion then
			total = total + n
			quien[#quien + 1] = { nombre = x.nombre, n = n }
		end
	end
	table.sort(quien, function(a, b) return a.n > b.n end)
	return total, quien
end

function Of.Precio(id)
	local C = rawget(_G, "AlfaComercio")
	if type(C) == "table" and type(C.PrecioSubasta) == "function" then
		local ok, p = pcall(C.PrecioSubasta, id)
		if ok and type(p) == "number" and p > 0 then return p end
	end
	return nil
end

---------------------------------------------------------------------------
-- El contexto de una guía en armado: tokens y los datos de Alfa del oficio
---------------------------------------------------------------------------

local function nombreSuelto(kind, id)
	if kind == "item" then
		local CI = rawget(_G, "C_Item")
		local n = type(CI) == "table" and CI.GetItemNameByID and CI.GetItemNameByID(id)
		if type(n) ~= "string" then n = M.NombreObjeto and M.NombreObjeto(id) end
		if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	elseif kind == "zone" then
		local n = M.Zona and M.Zona(id)
		if type(n) == "string" and n ~= "" then return n end
	elseif kind == "skill" then
		return Of.Nombre(id)
	elseif kind == "npc" then
		-- 1.5.7 (oficios, C4): quien da la misión de una especialización
		local Dt = rawget(_G, "AlfaDatos")
		local n = type(Dt) == "table" and type(Dt.Nombre) == "function" and select(2, pcall(Dt.Nombre, "pnj", id)) or nil
		if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	elseif kind == "spell" then
		local CS = rawget(_G, "C_Spell")
		local n = type(CS) == "table" and CS.GetSpellName and CS.GetSpellName(id)
		if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	end
	return nil
end

-- El nombre de un objeto, hechizo, zona u oficio para los textos de la guía,
-- en el idioma del juego. Mientras el juego no lo trae: el que se le pasó, o
-- «#id» (y se le pide al juego para la próxima vez).
function Of.Tok(ctx, kind, id, base)
	local k = kind .. ":" .. tostring(id)
	local n = ctx.names[k]
	if n then return n end
	if kind == "skill" then n = Of.Nombre(id) else n = nombreSuelto(kind, id) end
	if not n then
		n = (type(base) == "string" and base ~= "" and base) or ("#" .. tostring(id))
		if kind == "item" and M.NombreObjeto then M.NombreObjeto(id) end -- (lo pide al juego para la próxima vez)
	end
	ctx.names[k] = n
	return n
end

---------------------------------------------------------------------------
-- 1.5.0 (oleada 3): los datos del oficio salen de Alfa (AlfaDatos y su
-- catálogo Alfa_Datos_Objetos: VMaNGOS y CMaNGOS, solo números). De ahí:
--   ctx.trenes[r]   el instructor de cada rango (los de tu facción, con su lugar);
--                   sin instructor, el libro que lo enseña si lo vende alguien
--   ctx.compras[id] lo que vende un comerciante de tu facción (reactivos, la
--                   herramienta, las recetas), como meta «buy» con sus candidatos
--   ctx.recoger[id] lo que se junta (lo suelta un PNJ o sale de un objeto del mundo)
--   ctx.recetas     las recetas que puedes aprender: la sabes al aprender el oficio,
--                   te la enseña un instructor o la vende un comerciante de tu facción
--   ctx.pasosMotor  los pasos de rango (en orden), los que recorre OficiosCrear
-- compras y recoger se calculan al pedirlos (una vez por objeto y por guía).
---------------------------------------------------------------------------

local LUGARES_POR_PNJ = 3

local function datosAlfa()
	local d = rawget(_G, "AlfaDatos")
	if type(d) ~= "table" or type(d.Oficio) ~= "function" then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	if not ((d.Listo and d.Listo()) or (d.Cargar and d.Cargar())) then return nil end
	if not (d.CargarObjetos and d.CargarObjetos()) then return nil end
	return d
end
Of.DatosAlfa = datosAlfa

-- El lado de un PNJ ("A" | "H" | nil: de los dos) y si es para ti.
local function ladoDe(Dt, npc)
	local ok, info = pcall(Dt.Info, npc)
	return ok and type(info) == "table" and info.lado or nil
end

-- Los lugares de unos PNJ de tu facción, como candidatos de una meta
-- ({ npc, map, x, y, faction }): la guía va al más cercano.
function Of.Candidatos(ctx, Dt, npcs)
	local out = {}
	for _, npc in ipairs(npcs or {}) do
		local lado = ladoDe(Dt, npc)
		if not (lado and ctx.fac and lado ~= ctx.fac) then
			local ok, l = pcall(Dt.Lugares, npc)
			if ok and type(l) == "table" then
				for k = 1, min(#l, LUGARES_POR_PNJ) do
					local s = l[k]
					if s.map and s.x and s.y then
						out[#out + 1] = { npc = npc, map = s.map, x = s.x, y = s.y, z = s.z, faction = lado }
					end
				end
			end
		end
	end
	return out
end

-- 1.5.5 (PL10): ¿ese «continente» de AlfaDatos.Mundo es una mazmorra? -> su
-- entrada { map, x, y } | nil
local function entradaDe(Dt, c)
	if type(c) ~= "number" or c <= 1 or not (Dt.Mazmorra and Dt.EntradaMazmorra) then return nil end
	local ok, m = pcall(Dt.Mazmorra, c)
	if not (ok and type(m) == "table") then return nil end
	local okE, e = pcall(Dt.EntradaMazmorra, c)
	return okE and type(e) == "table" and e.map and e or nil
end
Of.EntradaDe = entradaDe

-- De unos PNJ, el de tu facción más cercano a ti (por sus puntos en el mundo,
-- AlfaDatos.Mundo: no hace falta que el juego los pase a un mapa). Sin tu lugar,
-- el primero de tu facción. -> npc | nil
-- 1.5.5 (PL10): uno con lugar gana a uno sin lugar (antes «el primero» podía ser un
-- instructor que los datos no saben dónde está: la nota prometía la flecha y no había);
-- en otro continente antes que dentro de una mazmorra.
function Of.MasCercano(ctx, Dt, npcs)
	local C = N.Cliente
	local pc, px, py
	if C and C.PosicionJugador then
		local ok, a, b, c = pcall(C.PosicionJugador)
		if ok then pc, px, py = a, b, c end
	end
	local mejor, dm, primero, lejos, dentro
	for _, npc in ipairs(npcs or {}) do
		local lado = ladoDe(Dt, npc)
		if not (lado and ctx.fac and lado ~= ctx.fac) then
			primero = primero or npc
			local ok, l = false, nil
			if Dt.Mundo then ok, l = pcall(Dt.Mundo, npc) end
			for _, w in ipairs(ok and type(l) == "table" and l or {}) do
				if pc and type(px) == "number" and w.c == pc then
					local d = (w.wx - px) ^ 2 + (w.wy - py) ^ 2
					if not dm or d < dm then mejor, dm = npc, d end
				elseif entradaDe(Dt, w.c) then
					dentro = dentro or npc
				else
					lejos = lejos or npc
				end
			end
		end
	end
	return mejor or lejos or dentro or primero
end

-- Quién vende un objeto (los comerciantes de las bases).
local function vendedores(Dt, item)
	local f = Dt.FuentesDe and select(2, pcall(Dt.FuentesDe, item))
	if type(f) ~= "table" and Dt.Fuentes then f = select(2, pcall(Dt.Fuentes, item)) end
	return type(f) == "table" and f or nil
end

-- ¿Lo vende sin límite? (un comerciante con existencias contadas no sirve para
-- subir un oficio: la tela vil de un solo vendedor)
local function sinLimite(Dt, npc, item)
	if not Dt.Vende then return true end
	local ok, l = pcall(Dt.Vende, npc)
	if not (ok and type(l) == "table") then return true end
	for _, v in ipairs(l) do if v.id == item then return (v.maximo or 0) == 0 end end
	return true
end

local function compraDe(ctx, Dt, item)
	local f = vendedores(Dt, item)
	if not (f and f.vende and f.vende[1]) then return nil end
	-- (una receta o un libro sí: casi siempre se venden de a uno)
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, item))
	local receta = type(o) == "table" and o.clase == 9
	local quien = {}
	for _, v in ipairs(f.vende) do if receta or sinLimite(Dt, v, item) then quien[#quien + 1] = v end end
	-- 1.5.5: los datos ya traen TODOS los que lo venden (192 el agua): los más cercanos de tu
	-- lado (AlfaDatos.MasCercano, en recta: nada de caminos al armar) y solo esos de candidatos.
	if Dt.MasCercano and #quien > Of.VENDEDORES_TOPE then
		local ok, _, lista = pcall(Dt.MasCercano, quien, { lado = ctx.fac or false, viaje = false })
		if ok and type(lista) == "table" and #lista > 0 then
			local cerca = {}
			for i = 1, min(Of.VENDEDORES_TOPE, #lista) do cerca[i] = lista[i].ref end
			quien = cerca
		end
	end
	local npc = Of.MasCercano(ctx, Dt, quien)
	if not npc then return nil end
	local c = Of.Candidatos(ctx, Dt, quien)
	return { t = "buy", item = item, count = 1, npc = npc, candidates = #c > 0 and c or nil }
end
Of.VENDEDORES_TOPE = 8 -- comerciantes por meta de comprar (los más cercanos)

local function recogerDe(Dt, item)
	local f = vendedores(Dt, item)
	if not f or #(f.pnj or {}) + #(f.obj or {}) == 0 then return nil end
	return { { t = "collect", item = item } }
end

---------------------------------------------------------------------------
-- 1.5.5 (PL3): los peces. El catálogo de Alfa ya trae dónde se pesca cada objeto
-- (AlfaDatos.FuentesDe(item).pesca = { { area, pct } }) y la Pesca que pide cada
-- área (AlfaDatos.Pesca(area).nivel; 0 = la de su zona, que los datos no dicen).
--   Of.PescaDe(Dt, item, tuPesca) -> { zonas = { { area, pct, nivel } } (las que
--     te sirven primero), minimo (la Pesca más baja que pide), alcanza (tu Pesca
--     llega), solo (no sale de otra parte), mi } | nil
--   Of.TextoPesca(pe, nombreArea) -> «se pesca en Tanaris (pide Pesca 205)» | nil
---------------------------------------------------------------------------
Of.PESCA = 356
Of.PESCA_PCT_MIN = 3     -- % mínimo de un área para decir «se pesca ahí» (menos es casualidad)
Of.PESCA_PARTE_MIN = 0.25 -- ...y al menos esta parte del % del área donde más sale
function Of.PescaDe(Dt, item, miPesca)
	if not (Dt and Dt.FuentesDe and Dt.Pesca) then return nil end
	local okF, f = pcall(Dt.FuentesDe, item)
	if not (okF and type(f) == "table" and type(f.pesca) == "table" and f.pesca[1]) then return nil end
	local mejorPct = 0
	for _, p in ipairs(f.pesca) do mejorPct = max(mejorPct, tonumber(p.pct) or 0) end
	local corte = min(mejorPct, max(Of.PESCA_PCT_MIN, mejorPct * Of.PESCA_PARTE_MIN))
	local lista, minimo = {}, nil
	for _, p in ipairs(f.pesca) do
		local pct = tonumber(p.pct) or 0
		if pct >= corte then
			local okP, pe = pcall(Dt.Pesca, p.area)
			-- (1.5.5, datos: `pide` es la Pesca con la que ya sale algo; un área sin la suya toma
			-- la de su zona; 1 o menos, nada que pedir)
			local nivel = okP and type(pe) == "table" and tonumber(pe.pide or pe.nivel) or nil
			if nivel and nivel <= 1 then nivel = nil end
			if nivel and (not minimo or nivel < minimo) then minimo = nivel end
			lista[#lista + 1] = { area = p.area, pct = pct, nivel = nivel }
		end
	end
	local mi = tonumber(miPesca) or 0
	local function sirve(z) return mi > 0 and (z.nivel or minimo or 0) <= mi end
	table.sort(lista, function(a, b)
		local sa, sb = sirve(a), sirve(b)
		if sa ~= sb then return sa end
		-- (lo que se sabe qué Pesca pide, antes)
		local ka, kb = a.nivel ~= nil, b.nivel ~= nil
		if ka ~= kb then return ka end
		if not sa and (a.nivel or 0) ~= (b.nivel or 0) then return (a.nivel or 0) < (b.nivel or 0) end
		if a.pct ~= b.pct then return a.pct > b.pct end
		return a.area < b.area
	end)
	return { zonas = lista, minimo = minimo, alcanza = mi > 0 and (minimo or 0) <= mi, mi = mi,
		solo = #(f.pnj or {}) + #(f.obj or {}) + #(f.vende or {}) == 0 }
end

-- El nombre de un área (el del juego, en tu idioma).
function Of.NombreArea(area)
	local d = rawget(_G, "AlfaDatos")
	local n = type(d) == "table" and d.Nombre and select(2, pcall(d.Nombre, "area", area))
	if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	return nil
end

-- Las áreas que se nombran: con tu Pesca, las que te sirven (la que más da primero);
-- sin ella, las que piden menos. -> nombres (hasta 2), la Pesca que piden
local function areasDe(pe)
	local nombres, nivel = {}, nil
	for _, z in ipairs(pe.zonas) do
		local zn = z.nivel or pe.minimo
		local vale
		if pe.alcanza then vale = zn == nil or zn <= pe.mi else vale = zn == pe.minimo end
		local n = vale and Of.NombreArea(z.area) or nil
		if n then
			local ya = false
			for _, x in ipairs(nombres) do if x == n then ya = true end end
			if not ya then
				nombres[#nombres + 1] = n
				if zn and (not nivel or zn > nivel) then nivel = zn end
			end
		end
		if #nombres >= 2 then break end
	end
	return nombres, nivel or pe.minimo
end

function Of.TextoPesca(pe)
	if not pe then return nil end
	local nombres, nivel = areasDe(pe)
	local donde = #nombres > 0 and concat(nombres, ", ") or nil
	if not nivel then
		return donde and format(L["se pesca en %s"], donde) or L["se pesca"]
	end
	if pe.alcanza then
		return donde and format(L["se pesca en %s (pide Pesca %d)"], donde, nivel) or format(L["se pesca (pide Pesca %d)"], nivel)
	end
	if pe.mi > 0 then
		return donde and format(L["se pesca en %s, pero pide Pesca %d y tienes %d: súbela o cómpralo en la subasta"], donde, nivel, pe.mi)
			or format(L["se pesca, pero pide Pesca %d y tienes %d: súbela o cómpralo en la subasta"], nivel, pe.mi)
	end
	return donde and format(L["se pesca en %s (pide Pesca %d y no la tienes): apréndela o cómpralo en la subasta"], donde, nivel)
		or format(L["se pesca (pide Pesca %d y no la tienes): apréndela o cómpralo en la subasta"], nivel)
end

-- Lo que pesa un material sin precio de subasta (OficiosCrear: la receta más
-- barata por punto), de dónde sale según los datos: de un nodo o de una criatura
-- común que lo suelta seguido, 1; si casi nunca cae, más; si solo lo sueltan
-- élites o jefes (las bandas), o es épico, mucho más (nunca «lo más barato»).
-- 1.5.5 (PL9): lo de un nodo pesa por su % (un cristal arcano sale de pocas vetas,
-- no «como el mineral»); lo que los datos no saben de dónde sale, PESO_SIN_FUENTE
-- (salvo el cuero y la tela, de lo más común); lo que se fabrica con recarga (la
-- transmutación de arcanita: una al día) nunca es material de a montones; un pez,
-- según tu Pesca (sin la que pide, no se elige).
local PESO_ELITE, PESO_EPICO, PESO_RARO_TOPE = 25, 50, 10
local PESO_SIN_FUENTE, PESO_PESCA, PESO_CAJA = 3, 2, 2
-- (una al día: 35 barras de arcanita son 35 días; solo si no hay otra receta para ese punto)
local PESO_RECARGA = 100
-- (lo raro de un nodo, como un ópalo grande: caro, pero no «de banda»)
local PESO_OBJ_TOPE = 20
Of.PESO_ELITE, Of.PESO_SIN_FUENTE, Of.PESO_PESCA = PESO_ELITE, PESO_SIN_FUENTE, PESO_PESCA
local function pesoDe(ctx, Dt, item, hondo)
	hondo = hondo or 0
	local v
	local f = vendedores(Dt, item)
	if type(f) == "table" then
		local comun, elite = 0, false
		for _, x in ipairs(f.pnj or {}) do
			local ok, info = pcall(Dt.Info, x.id)
			local rango = ok and type(info) == "table" and info.rango or 0
			if rango == 0 then comun = max(comun, x.pct or 0) else elite = true end
		end
		if comun > 0 then v = comun >= 10 and 1 or min(PESO_RARO_TOPE, 10 / comun)
		elseif elite then v = PESO_ELITE end
		-- de un nodo u objeto del mundo: por su %
		local po = 0
		for _, x in ipairs(f.obj or {}) do po = max(po, tonumber(x.pct) or 0) end
		if po > 0 then
			local vo = po >= 100 and 1 or min(PESO_OBJ_TOPE, 100 / po)
			v = v and min(v, vo) or vo
		end
		-- de una caja o una almeja; o lo vende alguien que no te sirve del todo (de la otra
		-- facción, o con existencias contadas)
		if not v and f.dentro and f.dentro[1] then v = PESO_CAJA end
		if not v and f.vende and f.vende[1] then v = 1 end
		-- se pesca
		local pe = f.pesca and f.pesca[1] and Of.PescaDe(Dt, item, ctx and ctx.pesca) or nil
		if pe then
			local vp = pe.alcanza and PESO_PESCA or PESO_ELITE
			v = v and min(v, vp) or vp
		end
		-- lo fabrica otro oficio (la barra de arcanita): lo que pesan sus reactivos
		if not v and f.fabrica and f.fabrica[1] and hondo < 2 then
			for _, sid in ipairs(f.fabrica) do
				local okR, r = pcall(Dt.Receta, sid)
				if okR and type(r) == "table" and #(r.reactivos or {}) > 0 then
					local w
					if (r.recarga or 0) > 0 then
						w = PESO_RECARGA
					else
						w = 0
						for _, x in ipairs(r.reactivos) do w = w + (x.n or 1) * pesoDe(ctx, Dt, x.id, hondo + 1) end
						w = w / max(1, r.cuantos or 1)
					end
					if not v or w < v then v = w end
				end
			end
		end
	end
	if not v then v = (D.ES_CUERO[item] or D.TELA[item]) and 1 or PESO_SIN_FUENTE end
	-- (lo que Alfa ya sabía que es raro, D.PESO, nunca pesa menos de eso)
	if D.PESO[item] and D.PESO[item] > v then v = D.PESO[item] end
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, item))
	local q = type(o) == "table" and o.calidad or 1
	if q >= 4 then v = max(v, PESO_EPICO) elseif q == 3 then v = max(v, 5) end
	return v
end
Of.PesoDe = pesoDe

-- ¿Tienes la reputación que pide comprar una receta? (sin pedir, sí)
local function repAlcanza(Dt, libro)
	local o = Dt.Objeto and select(2, pcall(Dt.Objeto, libro))
	local fac = type(o) == "table" and o.repFaccion or 0
	if not fac or fac <= 0 then return true end
	local C = N.Cliente
	local ok, st = false, nil
	if C and C.Reputacion then ok, st = pcall(C.Reputacion, fac) end
	-- (el juego da la reacción, 1-8; la base pide el rango, 0-7)
	return ok and type(st) == "number" and st >= (o.repRango or 0) + 1 or false
end

-- Una tabla que se llena al pedirla (nil: no hay).
local function perezosa(fn)
	local hecho = {}
	return setmetatable({}, { __index = function(_, k)
		if type(k) ~= "number" then return nil end
		local v = hecho[k]
		if v == nil then
			local ok, r = pcall(fn, k)
			v = ok and r or false
			hecho[k] = v
		end
		return v or nil
	end })
end

-- 1.5.5: la misión que enseña un rango de oficio (sin instructor ni libro a la venta):
-- la que pide ese oficio en `tope` y enseña un hechizo; si ninguna enseña, la primera que
-- lo pide en ese tope. Recorre las misiones una vez por guía armada (solo si hace falta).
-- -> { id, inicio, fin } | nil
-- 1.5.5 (PL10): solo las de tu lado (la de quien la da, o la misión si es de una sola
-- facción) y, de esas, la de quien te queda más cerca: Primeros auxilios Artesano es
-- la 6622 en Sentencia (Horda) y la 6624 en Theramore (Alianza); antes ganaba la de id
-- menor para todos. ctx (opcional): { fac }; sin él, tu facción.
function Of.MisionRango(Dt, linea, tope, ctx)
	if not (Dt and Dt.Cada and Dt.Mision and linea and tope) then return nil end
	ctx = ctx or { fac = codigoFaccion(jugador()) }
	-- (1.7.2: en el fondo, armar ese índice y leerlo no van en el mismo pedazo)
	if ctx.ceder then pcall(Dt.Cada, "misiones", function() return true end, 13) ctx.ceder(true) end
	local conHechizo, otras = {}, {}
	-- (1.7.1, L2: solo las que piden un oficio, unas 140; armar el registro de las ~4 400 era 0,15 s de un jalón al abrir
	-- la guía de Pesca o de Cocina)
	pcall(Dt.Cada, "misiones", function(id)
		local m = Dt.Mision(id)
		local of = m and m.oficio
		if type(of) == "table" and of[1] == linea and of[2] == tope and m.inicio and m.inicio[1] then
			local lado = Dt.Lado and select(2, pcall(Dt.Lado, id)) or nil
			if type(lado) ~= "string" then lado = ladoDe(Dt, m.inicio[1]) end
			if not (lado and ctx.fac and lado ~= ctx.fac) then
				local q = { id = id, inicio = m.inicio, fin = m.fin }
				local l = (m.hechizo and m.hechizo > 0) and conHechizo or otras
				l[#l + 1] = q
			end
		end
	end, 13)
	local lista = #conHechizo > 0 and conHechizo or otras
	if #lista == 0 then return nil end
	table.sort(lista, function(a, b) return a.id < b.id end)
	if #lista == 1 then return lista[1] end
	local quien = {}
	for _, q in ipairs(lista) do quien[#quien + 1] = q.inicio[1] end
	local npc = Of.MasCercano(ctx, Dt, quien)
	for _, q in ipairs(lista) do if q.inicio[1] == npc then return q end end
	return lista[1]
end

-- Lo que pide juntar una misión: «12 Huevo gigante, 20 Queso de Alterac» | nil
function Of.LoQuePide(ctx, qid)
	local Dt = ctx and ctx.Dt
	local m = Dt and Dt.Mision and select(2, pcall(Dt.Mision, qid))
	local ob = type(m) == "table" and m.objetivos or {}
	local partes = {}
	for i = 1, #ob - 2, 3 do
		if ob[i] == 2 and tonumber(ob[i + 1]) then
			partes[#partes + 1] = format("%d %s", tonumber(ob[i + 2]) or 1, Of.Tok(ctx, "item", ob[i + 1]))
		end
	end
	return #partes > 0 and concat(partes, ", ") or nil
end

-- 1.5.5: desde qué habilidad se aprende una receta. Los datos traen 1 en casi todas
-- (skill_line_ability.req_skill_value) y el optimizador mandaba a aprender la Hebilla de
-- hierro (150) con Herrería 40. La que sabes al aprender el oficio, desde 1; la de un
-- libro, lo que pide el libro (su RequiredSkillRank); la de un instructor, por sus
-- colores (el naranja dura lo que va del amarillo al gris: 2 × amarillo − gris, la
-- regla de las recetas clásicas), nunca después del amarillo.
-- 1.5.5 (H3, con los datos de H2): la habilidad que pide el instructor para enseñarla
-- (reqskillvalue de npc_trainer: AlfaDatos.Receta(h).aprende, campo 13 de las recetas) es la de
-- verdad: con ella ya no hace falta la regla de colores. Un paquete de antes no la trae (nil) y
-- un 0 es «no pide nada o no se sabe»: entonces, lo de siempre.
function Of.DesdeReceta(Dt, r, como)
	local desde = max(1, tonumber(r.rango) or 1)
	if r.alAprender or como == "oficio" then return desde end
	local aprende = tonumber(r.aprende)
	if aprende and aprende > 0 and (como == "instructor" or (como == nil and r.instructor)) then return max(desde, aprende) end
	if desde > 1 then return desde end
	if r.ensena and Dt.Objeto then
		local ok, o = pcall(Dt.Objeto, r.ensena)
		local pide = ok and type(o) == "table" and tonumber(o.rango) or 0
		if pide > 1 then return pide end
	end
	local y, g = tonumber(r.amarillo), tonumber(r.gris)
	if y and g and g > y then return max(1, min(y, 2 * y - g)) end
	return desde
end

local function leerPropios(ctx)
	ctx.pasosMotor, ctx.trenes, ctx.recetas = {}, {}, {}
	local Dt = datosAlfa()
	if not Dt then
		ctx.compras, ctx.recoger, ctx.peso = {}, {}, {}
		return false
	end
	ctx.Dt = Dt
	ctx.compras = perezosa(function(item) return compraDe(ctx, Dt, item) end)
	ctx.recoger = perezosa(function(item) return recogerDe(Dt, item) end)
	ctx.peso = perezosa(function(item) return pesoDe(ctx, Dt, item) end)
	ctx.pescaDe = perezosa(function(item) return Of.PescaDe(Dt, item, ctx.pesca) or false end)
	local of = Dt.Oficio(ctx.linea)
	local ceder = ctx.ceder
	ceder()
	for r = 1, #D.RANGOS do
		local npc = of and Of.MasCercano(ctx, Dt, of.rangos[r])
		if npc then
			local c = Of.Candidatos(ctx, Dt, of.rangos[r])
			-- 1.5.5 (PL10): un instructor dentro de una mazmorra (Annora, en Uldaman): la
			-- flecha va a la entrada y la nota lo dice.
			local dentro
			local tieneLugar = false
			for _, x in ipairs(c) do if x.npc == npc then tieneLugar = true end end
			if not tieneLugar and Dt.Mundo then
				local ok, l = pcall(Dt.Mundo, npc)
				for _, w in ipairs(ok and type(l) == "table" and l or {}) do
					local e = entradaDe(Dt, w.c)
					if e then
						dentro = { mazmorra = w.c, map = e.map, x = e.x, y = e.y }
						table.insert(c, 1, { npc = npc, map = e.map, x = e.x, y = e.y })
						break
					end
				end
			end
			ctx.trenes[r] = { t = "train", skill = ctx.of.en, skillLine = ctx.linea, rank = r, npc = npc, candidates = #c > 0 and c or nil,
				dentro = dentro }
		elseif of and of.libros[r] and ctx.compras[of.libros[r]] then
			-- (Cocina, Primeros auxilios: Experto y Artesano vienen en un libro)
			local b = ctx.compras[of.libros[r]]
			ctx.trenes[r] = { t = "buy", item = b.item, count = 1, npc = b.npc, candidates = b.candidates, libro = true }
		elseif r > 1 then
			-- 1.5.5: ni instructor ni quien venda el libro (Cocina Artesano): la misión que lo
			-- enseña, si los datos la conocen (pide tu oficio en el tope del rango anterior y
			-- enseña un hechizo al entregarla), con quien la da.
			local q = Of.MisionRango(Dt, ctx.linea, D.RANGOS[r - 1].tope, ctx)
			if q then
				ctx.trenes[r] = { t = "accept", quest = q.id, npc = q.inicio[1], mision = true, fin = q.fin and q.fin[1] or nil }
			end
		end
		-- (el rango se aprende al llegar al tope del anterior: 75, 150, 225)
		ctx.pasosMotor[#ctx.pasosMotor + 1] = { pos = r == 1 and 1 or D.RANGOS[r - 1].tope,
			goals = { { t = "train", skillLine = ctx.linea, rank = r } } }
		ceder()
	end
	-- Las recetas que puedes aprender.
	for _, sid in ipairs(Dt.RecetasDe and Dt.RecetasDe(ctx.linea) or {}) do
		ceder()
		local ok, r = pcall(Dt.Receta, sid)
		-- (sin recarga: la tela lunar o una transmutación no se repiten para subir)
		if ok and type(r) == "table" and r.gris > r.amarillo and #r.reactivos > 0 and (r.recarga or 0) == 0 then
			local como
			if r.alAprender then como = "oficio"
			elseif r.instructor then como = "instructor"
			elseif r.ensena and ctx.compras[r.ensena] and repAlcanza(Dt, r.ensena) then como = "comprar" end
			if como then
				local reactivos = {}
				for i, x in ipairs(r.reactivos) do reactivos[i] = { item = x.id, count = x.n } end
				ctx.recetas[#ctx.recetas + 1] = { spell = sid, item = (r.objeto or 0) > 0 and r.objeto or nil, rinde = r.cuantos or 1,
					reagents = reactivos, yellow = r.amarillo, grey = r.gris, desde = Of.DesdeReceta(Dt, r, como), como = como,
					libro = como == "comprar" and r.ensena or nil, costo = r.instructor }
			end
		end
	end
	return true
end

-- Una copia de una meta, con sus candidatos solo de tu facción.
function Of.Copiar(ctx, goal, extra)
	local c = M.Copia(goal)
	setmetatable(c, nil)
	if type(goal.spotsPacked) == "string" then c.spotsPacked = goal.spotsPacked c.spots = nil end
	if type(c.candidates) == "table" then
		local out = {}
		for _, x in ipairs(c.candidates) do
			if not (type(x) == "table" and x.faction and ctx.fac and x.faction ~= ctx.fac) then out[#out + 1] = x end
		end
		c.candidates = #out > 0 and out or c.candidates
	end
	for k, v in pairs(extra or {}) do c[k] = v end
	return c
end

-- 1.7.2: `ceder` (opcional) = el de una tarea: los armadores lo llaman entre un material y otro (ctx.ceder; sin él, no
-- hace nada). Nunca dentro de un pcall ni de una tabla perezosa: Lua 5.1 no deja ceder ahí.
local function sinCeder() end
function Of.Ctx(linea, ceder)
	local o = D.OFICIOS[linea]
	if not o then return nil end
	local p = jugador()
	local rank, mx = Of.Habilidad(linea)
	local ctx = { linea = linea, of = o, p = p, fac = codigoFaccion(p), nivel = p.level or 1, rank = rank or 0, max = mx or 0,
		conoce = rank ~= nil, names = {}, steps = {}, ceder = ceder or sinCeder, enFondo = ceder ~= nil }
	-- 1.5.5 (PL3): tu Pesca (los peces de Cocina y lo que pesa cada uno)
	ctx.pesca = (Of.Habilidad(Of.PESCA)) or 0
	-- (cada paquete de datos, en su propio pedazo: no se parten)
	local AD = rawget(_G, "AlfaDatos")
	if ceder and type(AD) == "table" and not (InCombatLockdown and InCombatLockdown()) then
		if AD.Cargar and not (AD.Listo and AD.Listo()) then AD.Cargar() ceder(true) end
		if AD.CargarObjetos then AD.CargarObjetos() ceder() end
	end
	ctx.datosOk = leerPropios(ctx)
	ctx.ceder()
	ctx.skillTok = Of.Tok(ctx, "skill", linea)
	ctx.juego = Of.RecetasJuego(linea)
	return ctx
end

-- 1.4.0 (plan 8): las recetas reales de Forever que leyó Comercio al abrir tu
-- oficio (reactivos, colores y las que ya sabes), para C.Optimizar.
-- -> { { spell, item, q, n, reagents, yellow, grey, sabe, desde }, ... } | nil
function Of.RecetasJuego(linea)
	local C = rawget(_G, "AlfaComercio")
	if not (type(C) == "table" and type(C.CatalogoRecetas) == "function") then return nil end
	local ok, lista = pcall(C.CatalogoRecetas, linea)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil end
	return lista
end

-- El tramo (1-4) de una habilidad: 75 ya es del segundo.
function Of.Tramo(h)
	for i, t in ipairs(D.TRAMOS) do
		if h < t[2] then return i end
	end
	return #D.TRAMOS
end

-- Un paso; hasta: la habilidad con la que se salta solo.
function Of.Paso(ctx, tramo, titulo, nota, metas, hasta)
	local s = { title = titulo, note = nota, section = tramo, goals = metas }
	if hasta then s.when = { { k = "skill", name = ctx.of.en, skillLine = ctx.linea, n = hasta, neg = true } } end
	ctx.steps[#ctx.steps + 1] = s
	return s
end

function Of.MetaHabilidad(ctx, nivel)
	return { t = "skill", skill = ctx.of.en, skillLine = ctx.linea, level = nivel }
end

-- El paso del instructor para el rango r (1 Aprendiz ... 4 Artesano); tramo: su sección
-- (de fábrica, la de la habilidad con que se aprende).
function Of.PasoRango(ctx, r, extra, tramo)
	local rg = D.RANGOS[r]
	if not rg then return nil end
	local metas = {}
	if rg.nivel > 1 then metas[#metas + 1] = { t = "level", level = rg.nivel } end
	local tren = ctx.trenes[r]
	local entrenar = { t = "train", skill = ctx.of.en, skillLine = ctx.linea, rank = r }
	if tren then
		metas[#metas + 1] = Of.Copiar(ctx, tren)
		-- 1.5.5 (PL10): con una misión, después de tomarla: hacerla y entregarla (antes la
		-- flecha se quedaba sin destino en cuanto la tomabas).
		if tren.mision and tren.quest then
			metas[#metas + 1] = { t = "complete", quest = tren.quest }
			metas[#metas + 1] = { t = "turnin", quest = tren.quest, npc = tren.fin or tren.npc }
		end
		-- 1.5.5: con un libro o una misión, la meta del rango sigue ahí: el paso queda
		-- hecho al aprenderlo (tu tope sube), no al comprar el libro (MotorPasos.lua).
		if tren.t ~= "train" then metas[#metas + 1] = entrenar end
	else
		metas[#metas + 1] = entrenar
	end
	for _, g in ipairs(extra or {}) do metas[#metas + 1] = g end
	local titulo, nota
	-- 1.5.5 (H3): la misión de un rango pide el tope del rango de antes (Of.MisionRango la busca
	-- así: Nat Pagle, Pesca 225; Dirge, Cocina 225), no el «desde» de un instructor (200).
	local desde = (tren and tren.mision and r > 1) and D.RANGOS[r - 1].tope or rg.desde
	if r == 1 then
		titulo = format(L["Aprende %s"], ctx.skillTok)
		nota = L["Cualquier instructor de tu facción te lo enseña, a cualquier nivel; la flecha te lleva al más cercano."]
	else
		titulo = format(L["Rango %s: tu tope sube a %d"], L[rg.nombre], rg.tope)
		nota = format(L["Lo aprendes con habilidad %d y nivel %d. No todos los instructores lo enseñan: la flecha te lleva al más cercano de tu facción que sí."], rg.desde, rg.nivel)
		-- 1.5.5: cuando no lo enseña un instructor, el paso dice cómo se aprende
		if tren and tren.libro then
			nota = format(L["Lo aprendes con habilidad %d y nivel %d leyendo un libro: la flecha te lleva a quien lo vende. Cómpralo y úsalo desde tus bolsas."], rg.desde, rg.nivel)
		elseif tren and tren.mision then
			nota = format(L["Ningún instructor enseña este rango: lo aprendes con una misión (habilidad %d y nivel %d). La flecha te lleva a quien la da; al entregarla, tu tope sube."], desde, rg.nivel)
			local pide = Of.LoQuePide(ctx, tren.quest)
			if pide then nota = nota .. " " .. format(L["La misión pide: %s."], pide) end
		elseif tren and tren.dentro then
			-- 1.5.5 (PL10): el único que lo enseña está dentro de una mazmorra
			nota = format(L["Lo aprendes con habilidad %d y nivel %d. Quien lo enseña está dentro de una mazmorra: la flecha te lleva a su entrada, en %s."],
				rg.desde, rg.nivel, Of.Tok(ctx, "zone", tren.dentro.map))
		elseif not tren then
			nota = format(L["No sé qué instructor enseña este rango (habilidad %d y nivel %d): pregúntale a un instructor de tu oficio en una capital, o busca su libro o su misión."], rg.desde, rg.nivel)
		end
	end
	return Of.Paso(ctx, tramo or Of.Tramo(rg.desde), titulo, nota, metas)
end

---------------------------------------------------------------------------
-- Armar
---------------------------------------------------------------------------

-- 1.5.5 (H3): lo que dice la ficha de cada guía (la de Pesca, la suya).
local function pitchDe(o)
	if o.pesca then return L["Por tramos: en qué agua pescar con tu habilidad y tu nivel, la caña, los cebos y cuándo subir de rango."] end
	return o.tipo == "juntar" and L["Por tramos: la mejor zona para tu nivel con su ruta, qué da puntos y cuándo ir al instructor."]
		or L["Por tramos: qué receta hacer y cuántas, tus materiales con lo que ya tienes descontado y dónde comprar lo demás."]
end
Of.Pitch = pitchDe

-- Quién arma la guía de un oficio: Pesca (OficiosPesca), recolección (OficiosJuntar) o fabricación (OficiosCrear).
function Of.Armador(o)
	if type(o) ~= "table" then return nil end
	if o.pesca then return M.OficiosPesca end
	return o.tipo == "juntar" and M.OficiosJuntar or M.OficiosCrear
end

function Of.Def(ctx)
	local o = ctx.of
	local secciones = {}
	for i, t in ipairs(D.TRAMOS) do secciones[i] = { skill = o.en, skillLine = ctx.linea, from = t[1], to = t[2] } end
	local fac = ctx.p.faction
	return {
		id = Of.Id(ctx.linea), pack = PACK,
		title = ctx.skillTok .. " 1-300",
		category = "Professions", author = "Alfa", version = 1,
		faction = (fac == "Alliance" or fac == "Horde") and fac or nil,
		minLevel = o.tipo == "juntar" and 1 or 5, maxLevel = 60,
		pitch = pitchDe(o),
		keywords = { L["profesión"], L["oficio"], o.en, Of.Nombre(ctx.linea), "alfa" },
		sections = secciones, names = ctx.names, steps = ctx.steps,
	}
end

function Of.Armar(linea, ceder)
	local ctx = Of.Ctx(linea, ceder)
	if not ctx then return nil, "oficio" end
	local armador = Of.Armador(ctx.of)
	if not armador then return nil, "armador" end
	if ceder then
		armador.Armar(ctx) -- (si falla, la tarea lo anota y quien la pidió lo dice)
	else
		local ok, err = pcall(armador.Armar, ctx)
		if not ok then
			if N.AnotarError then N.AnotarError("Oficios: " .. tostring(err)) end
			return nil, "error", err
		end
	end
	if #ctx.steps == 0 then return nil, "vacia" end
	return Of.Def(ctx), ctx
end

---------------------------------------------------------------------------
-- El paquete, las fichas y abrir
---------------------------------------------------------------------------

local registrado = false
local armadas = {} -- id -> true: ya tiene sus pasos de verdad (esta sesión)

local function AG() return M.Guia end
local function paquete()
	registrado = AG() ~= nil and type(AG().Registrar) == "function"
	return registrado
end

-- Una guía de oficio en el formato de AlfaGuia (de la forma de siempre, Guias.Convertir).
local function aGuia(def, linea)
	local g = M.Guias.Convertir(def)
	g.categoria, g.oculta, g.especial = "oficio", nil, nil
	g.niveles = { def.minLevel or 1, def.maxLevel or 60 }
	g.nota = def.pitch
	g.oficio = linea
	-- Un paso que ya dejaste atrás por tu habilidad (comprar el pico de un tramo que
	-- pasaste) también está hecho: vale el «hasta N» del paso que sigue.
	-- 1.5.5 (PL5): menos el paso de un rango: ese queda hecho al aprenderlo (tu tope),
	-- nunca por tu habilidad. En Minería, Herboristería y Desuello el rango va antes de
	-- la parte que termina en el tope viejo (125→150): con 150/150 heredaba «hasta 150»
	-- y salía hecho sin haberlo aprendido.
	local siguiente
	for i = #g.pasos, 1, -1 do
		local p = g.pasos[i]
		if p.hastaOficio then siguiente = p.hastaOficio
		elseif siguiente and not Of.EsPasoRango(p) then p.hastaOficio = siguiente end
	end
	return g
end

-- ¿Es el paso de un rango (aprender Oficial, Experto, Artesano)? (en el formato de AlfaGuia)
function Of.EsPasoRango(p)
	for _, o in ipairs(type(p) == "table" and p.objetivos or {}) do
		if o.tipo == "entrenar" and o.oficio and tonumber(o.rango) then return true end
	end
	return false
end

-- La ficha de cada oficio: lo que la Biblioteca enseña antes de abrirla.
local function ficha(linea)
	local o = D.OFICIOS[linea]
	local nombre = Of.Nombre(linea)
	return {
		id = Of.Id(linea), title = nombre .. " 1-300", author = "Alfa",
		minLevel = o.tipo == "juntar" and 1 or 5, maxLevel = 60,
		pitch = pitchDe(o),
		steps = { { title = format(L["Preparando tu guía de %s…"], nombre),
			goals = { { t = "note", text = L["Un momento. Si no cambia, ábrela otra vez."] } } } },
	}
end

function Of.Fichas()
	if not paquete() then return false end
	for _, linea in ipairs(D.ORDEN) do
		local id = Of.Id(linea)
		if not armadas[id] then AG().Registrar(aGuia(ficha(linea), linea)) end
	end
	return true
end

local base, defs = {}, {} -- id -> la habilidad con la que se armó, su def (Of.RevisarHabilidad)
local vistas = {} -- linea -> { def, sucia } (Of.Vista)

-- Lo armado, listo para registrar. -> { linea, def, ctx, guia, tiempo, partes } | nil, motivo
local function preparar(linea, ceder)
	local def, ctx = Of.Armar(linea, ceder)
	if not def then return nil, ctx end
	ctx.ceder()
	def.pide = ctx.pide -- (1.9.4: los materiales de cada receta por hacer)
	local r = { linea = linea, def = def, ctx = ctx, guia = aGuia(def, linea) }
	ctx.ceder()
	-- 1.5.5 (PL4): cuánto te falta de verdad (Hora.lua lo dice en el rastreador y en Hoy)
	local armador = Of.Armador(ctx.of)
	if armador and armador.Tiempo then
		if ceder then r.tiempo, r.partes = armador.Tiempo(ctx)
		else
			local ok, seg, partes = pcall(armador.Tiempo, ctx)
			if ok then r.tiempo, r.partes = seg, partes end
		end
	end
	-- (1.7.2: en el fondo, también los lugares de los materiales que se pintan primero: donde vas y el que sigue)
	local P = M.GuiaP
	if ceder and P and P.Preparar then
		local _, _, i = Of.SiguientePaso(linea, def)
		ceder()
		if i then P.Preparar(r.guia.pasos, i, i + 1, ceder) end
	end
	return r
end

-- Registra una guía ya armada. -> ok, motivo
function Of.Poner(r)
	if not paquete() then return false, "paquete" end
	local def, ctx, linea = r.def, r.ctx, r.linea
	local ok, err = AG().Registrar(r.guia)
	if not ok then return false, err end
	armadas[def.id] = true
	Of.ultimo = { linea = linea, def = def }
	-- 1.4.0 (plan 31): qué paso de materiales tiene algo que comprar (OficiosComprar.lua).
	local porIndice = {}
	for i, s in ipairs(def.steps) do
		local c = ctx.comprarPaso and ctx.comprarPaso[s]
		if c then porIndice[i] = c end
	end
	Of.comprar = Of.comprar or {}
	Of.comprar[def.id] = { linea = linea, pasos = porIndice }
	-- 1.5.5 (H3): qué paso pide un pez que tu Pesca aún no alcanza (OficiosCrear): bajo el
	-- rastreador sale «Abrir la guía de Pesca» (OficiosComprar.AvisoPesca).
	local pidePesca = {}
	for i, s in ipairs(def.steps) do
		local p = ctx.pidePesca and ctx.pidePesca[s]
		if p then pidePesca[i] = p end
	end
	Of.pidePesca = Of.pidePesca or {}
	Of.pidePesca[def.id] = next(pidePesca) and pidePesca or nil
	-- Lo que te falta (preparar, arriba) y las recetas que aún no sabes (al aprender una, la guía se rehace).
	Of.tiempos = Of.tiempos or {}
	Of.tiempos[def.id] = type(r.tiempo) == "number" and { linea = linea, desde = ctx.rank or 0, seg = r.tiempo, partes = r.partes } or nil
	Of.porAprender = Of.porAprender or {}
	Of.porAprender[def.id] = ctx.porAprender
	base[def.id], defs[def.id] = ctx.rank or 0, def
	vistas[linea] = { def = def }
	return true
end

-- Arma y registra la guía de un oficio, de una vez. -> ok, motivo
function Of.Instalar(linea)
	if not paquete() then return false, "paquete" end
	local r, motivo = preparar(linea)
	if not r then return false, motivo end
	return Of.Poner(r)
end

---------------------------------------------------------------------------
-- 1.7.2 (1): armarla en el fondo. La primera vez lee cientos de objetos, vendedores y enemigos (50-120 ms): lo que se
-- pide con un clic, lo que se rehace solo y lo que solo enseña sus pasos se arma por pedazos (Tareas.lua) y llega en
-- un momento.
---------------------------------------------------------------------------
local oyendo = {} -- linea -> { fn, ... } de quienes esperan lo que se está armando
function Of.EnFondo(linea, alListo)
	linea = tonumber(linea)
	if not (linea and D.OFICIOS[linea]) then return false end
	if oyendo[linea] then oyendo[linea][#oyendo[linea] + 1] = alListo return true end
	oyendo[linea] = { alListo }
	local motivo
	M.Tareas.Lanzar("oficio:" .. linea, function(ceder)
		local r
		r, motivo = preparar(linea, ceder)
		return r
	end, function(r)
		local l = oyendo[linea]
		oyendo[linea] = nil
		if r then vistas[linea] = { def = r.def } end
		for _, fn in ipairs(l or {}) do fn(r, not r and (motivo or "error") or nil) end
	end)
	return true
end

-- Rehacer una guía abierta: en el fondo (lo pide un evento) o de una vez.
local function rehacer(linea, enFondo)
	if not enFondo then return (Of.Instalar(linea)) end
	return Of.EnFondo(linea, function(r) if r then Of.Poner(r) end end)
end
Of.Rehacer = rehacer

-- La última armada, para pintar. Lo tuyo cambió (tu habilidad, una receta, tus bolsas): se rehace en el fondo, y
-- alCambiar() avisa cuando hay otra. Sin ninguna todavía: nil, y avisa en un momento.
function Of.Vista(linea, alCambiar)
	linea = tonumber(linea)
	if not (linea and D.OFICIOS[linea]) then return nil end
	local v = vistas[linea]
	if (not v or v.sucia) and not (InCombatLockdown and InCombatLockdown()) then
		Of.EnFondo(linea, function(r) if r and alCambiar then alCambiar() end end)
	end
	return v and v.def or nil
end
function Of.OlvidarVistas() for _, v in pairs(vistas) do v.sucia = true end end
for _, ev in ipairs({ "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }) do
	N.Evento(ev, function() Of.OlvidarVistas() end)
end

-- La Biblioteca (y quien abra una de nuestras fichas): la arma antes.
function Of.Preparar(id)
	local linea = Of.LineaDe(id)
	if not linea then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	return (Of.Instalar(linea))
end

local function noPude()
	-- 1.4.9 (U75): con su botón, sin el comando.
	M.Aviso(L["Guía de oficio"], L["No pude armar esta guía ahora. Prueba de nuevo en un momento; si sigue, «Revisar Alfa» lo revisa."],
		{ icono = "ic-aviso", tono = "aviso", accion = M.AccionRevisar() })
end
local function abrirArmada(linea)
	local id = Of.Id(linea)
	if M.Biblioteca and M.Biblioteca.Reciente then M.Biblioteca.Reciente(id) end
	local i = M.Guias and M.Guias.Abrir and M.Guias.Abrir(id)
	return i ~= nil
end

function Of.Abrir(linea)
	linea = tonumber(linea)
	if not (linea and D.OFICIOS[linea]) then return false end
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(L["Guía de oficio"], "oficio", function() Of.Abrir(linea) end)
		return false
	end
	local ok, motivo = Of.Instalar(linea)
	if not ok then
		noPude()
		return false, motivo
	end
	return abrirArmada(linea)
end

local pedida -- (la última guía de oficio que pediste: la de antes ya no se abre)
function Of.Pedir(linea, alAbrir)
	linea = tonumber(linea)
	if not (linea and D.OFICIOS[linea]) then return false end
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(L["Guía de oficio"], "oficio", function() Of.Pedir(linea, alAbrir) end)
		return false
	end
	local cual = {}
	pedida = cual
	return Of.EnFondo(linea, function(r)
		if pedida ~= cual then return end
		if not (r and Of.Poner(r)) then pedida = nil return noPude() end
		-- (registrarla y abrirla, en dos cuadros)
		M.Tareas.Luego(function()
			if pedida ~= cual then return end
			pedida = nil
			if abrirArmada(linea) and alAbrir then alAbrir() end
		end)
	end)
end

function Of.Tiene(linea) return D.OFICIOS[tonumber(linea) or 0] ~= nil end

-- Las guías de oficio viejas (las de Polestar, por su id) que estas reemplazan:
-- si alguna sigue registrada, la Biblioteca no la repite.
local REEMPLAZA = {}
for _, o in pairs(D.OFICIOS) do REEMPLAZA[o.vieja] = true end
function Of.Oculta(g)
	return type(g) == "table" and REEMPLAZA[g.id] == true and registrado
end

-- Tus oficios: { { linea, rank, max }, ... } (los principales primero, por habilidad).
function Of.Mios()
	local out = {}
	for _, linea in ipairs(D.ORDEN) do
		local r, mx = Of.Habilidad(linea)
		if r then out[#out + 1] = { linea = linea, rank = r, max = mx, secundario = D.OFICIOS[linea].secundario } end
	end
	table.sort(out, function(a, b)
		if (a.secundario and true or false) ~= (b.secundario and true or false) then return not a.secundario end
		return a.rank < b.rank
	end)
	return out
end

-- El primer paso que te falta (para el Asistente): título | nil. Arma la guía.
-- 1.5.5 (PL19): antes devolvía siempre el primero («Aprende X» no tiene «hasta»). Un
-- paso de rango falta si tu tope aún no es el suyo; uno con «hasta N», si no llegas a N;
-- los demás (sin «hasta» ni rango) no dicen dónde vas y se saltan.
-- (def, 1.7.2: la ya armada, Of.Vista; sin ella, se arma aquí)
function Of.SiguientePaso(linea, def)
	def = def or Of.Armar(linea)
	if not def then return nil end
	local r, tope = Of.Habilidad(linea)
	r, tope = r or 0, tope or 0
	for i, s in ipairs(def.steps) do
		local hasta = s.when and s.when[1] and s.when[1].n
		local rango
		for _, g in ipairs(s.goals or {}) do if g.t == "train" and tonumber(g.rank) then rango = tonumber(g.rank) end end
		if rango then
			local rg = D.RANGOS[rango]
			if (rango == 1 and r <= 0) or (rango > 1 and rg and tope < rg.tope) then return s.title, def, i end
		elseif hasta and r < hasta then
			return s.title, def, i
		end
	end
	return nil, def
end

---------------------------------------------------------------------------
-- Al cargar: las fichas; una ficha abierta por el motor se arma sola
---------------------------------------------------------------------------

Of.Fichas()

-- 1.5.1: `armando` frena el «sin fin» de la 1.5.0 (registrar la guía puede avisar
-- ALFA_GUIA otra vez) sin marcarla armada antes de tiempo: si Of.Instalar falla
-- (los datos aún no cargaban), «Preparando tu guía…» ya no se queda para siempre:
-- se reintenta unas veces y al volver a abrirla.
local armando, fallos = {}, {}
Of.REINTENTOS = 3
local function revisarAbierta(id)
	local a = AG() and AG().Actual and AG().Actual()
	id = id or (a and a.id)
	if type(id) ~= "string" or not Of.LineaDe(id) or armadas[id] or armando[id] then return end
	local linea = Of.LineaDe(id)
	armando[id] = true
	N.FueraDeCombate("rutas.oficioAbierto", function() Of.EnFondo(linea, function(r)
		local ok = r and Of.Poner(r)
		armando[id] = nil
		if ok then
			armadas[id], fallos[id] = true, nil
			return
		end
		fallos[id] = (fallos[id] or 0) + 1
		if fallos[id] < Of.REINTENTOS and N.Una then
			N.Una("rutas.oficioReintento", 5, function() revisarAbierta(id) end)
		end
	end) end)
end
Of.RevisarAbierta = revisarAbierta
N.Escuchar("ALFA_GUIA", function(id) revisarAbierta(id) end)
N.AlConectar(function()
	if N.Una then N.Una("rutas.oficioAbierto", 3, function() revisarAbierta() end) end
end)

---------------------------------------------------------------------------
-- 1.5.1: la guía activa se rehace con tu habilidad. Las notas («más o menos N
-- veces», los materiales descontados, la receta que elige C.Optimizar) se
-- calculan al armarla; al cruzar un «hasta N» o cada +10 puntos se vuelve a
-- armar, fuera de combate. El paso en que vas no se pierde: cada paso se salta
-- por tu habilidad (hastaOficio) y el motor guarda lo hecho al registrarla otra vez.
---------------------------------------------------------------------------
Of.CADA = 10

-- ¿Cruzaste un «hasta N» de la guía entre `antes` y `ahora`?
function Of.Cruzo(def, antes, ahora)
	for _, s in ipairs(def and def.steps or {}) do
		local n = s.when and s.when[1] and s.when[1].n
		if type(n) == "number" and antes < n and ahora >= n then return true end
	end
	return false
end

-- (enFondo, 1.7.2: lo pide el evento: por pedazos)
function Of.RevisarHabilidad(enFondo)
	local a = AG() and AG().Actual and AG().Actual()
	local id = a and a.id
	local linea = Of.LineaDe(id)
	if not (linea and armadas[id]) then return false end
	local r = Of.Habilidad(linea)
	local antes = base[id]
	if not (r and antes) or r <= antes then return false end
	local def = defs[id]
	if r - antes < Of.CADA and not Of.Cruzo(def, antes, r) then return false end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("rutas.oficioRehacer", function() Of.RevisarHabilidad(enFondo) end)
		return false
	end
	return rehacer(linea, enFondo)
end
---------------------------------------------------------------------------
-- 1.5.5 (PL4): cuánto te falta de una guía de oficio y su %, por tu habilidad (no
-- por pasos: un paso es «junta 41 peces» o «haz 41 recetas», no 40 segundos).
-- El tiempo lo arma cada armador al instalar la guía (OficiosCrear.Tiempo,
-- OficiosJuntar.Tiempo: lo que falta subir por lo que tarda cada receta o nodo, más
-- juntar, pescar, comprar y viajar lo que te falta); entre una rehechura y otra
-- (cada 10 puntos), en proporción a lo que subiste. Con tu ritmo de verdad en ese
-- oficio (segundos por punto mientras subes, sin los huecos de más de 15 min), la
-- parte de subir es la tuya.
--   Of.Estimado(id) -> minutos | nil      Of.Porcentaje(id) -> 0-100 | nil
--   Of.RitmoOficio(linea) -> segundos por punto | nil (pocas medidas)
---------------------------------------------------------------------------
Of.FIN = D.TRAMOS[#D.TRAMOS][2]
Of.RITMO_MIN = 10   -- puntos medidos para creerle a tu ritmo
Of.RITMO_HUECO = 900 -- segundos: más entre dos puntos no es subir (te fuiste a juntar u otra cosa)

function Of.RitmoOficio(linea)
	local pj = M.Personaje and M.Personaje()
	local x = type(pj) == "table" and type(pj.ritmoOficio) == "table" and pj.ritmoOficio[linea] or nil
	if type(x) ~= "table" or (tonumber(x.n) or 0) < Of.RITMO_MIN or (tonumber(x.prom) or 0) <= 0 then return nil end
	return tonumber(x.prom)
end

function Of.Estimado(id)
	local t = Of.tiempos and Of.tiempos[id]
	if not t then return nil end
	local r = (Of.Habilidad(t.linea)) or t.desde or 0
	if r >= Of.FIN then return nil end
	local parte = min(1, (Of.FIN - r) / max(1, Of.FIN - (t.desde or 0)))
	local seg = t.seg * parte
	local rt = Of.RitmoOficio(t.linea)
	if rt and t.partes and t.partes.subir then seg = seg - t.partes.subir * parte + (Of.FIN - r) * rt end
	if seg <= 0 then return nil end
	return max(1, floor(seg / 60 + 0.5))
end

function Of.Porcentaje(id)
	local linea = Of.LineaDe(id)
	local r = linea and Of.Habilidad(linea)
	if not r then return nil end
	return floor(min(1, max(0, r / Of.FIN)) * 100 + 0.0001)
end

local ultimoPunto = {} -- linea -> { r, t, p }: tu último punto (y la pausa de Hora de entonces)
function Of.MedirRitmo(ahora)
	local a = AG() and AG().Actual and AG().Actual()
	local linea = a and Of.LineaDe(a.id)
	if not linea then return end
	local r = Of.Habilidad(linea)
	if not r then return end
	ahora = ahora or (GetTime and GetTime()) or 0
	local H = M.Hora
	local pausa = H and H.Pausa and H.Pausa() or 0
	local u = ultimoPunto[linea]
	if u and r > u.r then
		local d = r - u.r
		local dt = ahora - u.t - max(0, pausa - (u.p or pausa))
		if d <= 5 and dt > 0 and dt / d <= Of.RITMO_HUECO then
			local pj = M.Personaje()
			if type(pj.ritmoOficio) ~= "table" then pj.ritmoOficio = {} end
			local x = pj.ritmoOficio[linea]
			if type(x) ~= "table" then x = { prom = 0, n = 0 } pj.ritmoOficio[linea] = x end
			x.prom, x.n = tonumber(x.prom) or 0, tonumber(x.n) or 0
			local peso = max(1 / (x.n + 1), 0.15)
			x.prom = x.prom + (dt / d - x.prom) * peso
			x.n = min(x.n + d, 9999)
		end
	end
	if not u or r ~= u.r then ultimoPunto[linea] = { r = r, t = ahora, p = pausa } end
end

N.Evento("SKILL_LINES_CHANGED", function()
	Of.MedirRitmo()
	if N.UnaSiNo then
		N.UnaSiNo("rutas.oficioHabilidad", 1, function() Of.RevisarHabilidad(true) end, { fueraDeCombate = true })
	else
		Of.RevisarHabilidad(true)
	end
end)

---------------------------------------------------------------------------
-- 1.5.5 (PL7): al aprender una receta que la guía pedía, la guía se rehace: el
-- paso ya no pide comprarla (un libro usado no está en tus bolsas y su meta de
-- comprar se volvía a abrir; la flecha regresaba al vendedor mientras fabricabas).
---------------------------------------------------------------------------
function Of.AlAprenderReceta(enFondo)
	local a = AG() and AG().Actual and AG().Actual()
	local id = a and a.id
	local linea = Of.LineaDe(id)
	local pend = linea and armadas[id] and Of.porAprender and Of.porAprender[id]
	if type(pend) ~= "table" then return false end
	local C = N.Cliente
	for sid in pairs(pend) do
		if C and C.ConoceHechizo and C.ConoceHechizo(sid) then
			if InCombatLockdown and InCombatLockdown() then
				N.FueraDeCombate("rutas.oficioReceta", function() Of.AlAprenderReceta(enFondo) end)
				return false
			end
			return rehacer(linea, enFondo)
		end
	end
	return false
end
local function alAprender()
	if N.UnaSiNo then
		N.UnaSiNo("rutas.oficioReceta", 1, function() Of.AlAprenderReceta(true) end, { fueraDeCombate = true })
	else
		Of.AlAprenderReceta(true)
	end
end
N.Evento("NEW_RECIPE_LEARNED", alAprender)
N.Evento("LEARNED_SPELL_IN_SKILL_LINE", alAprender)

---------------------------------------------------------------------------
-- 1.5.1: la receta del paso vivo de tu guía de oficio (para «Siguiente de mi
-- guía» en la ventana de oficios del juego, Alfa_Comercio/SiguienteGuia.lua).
-- -> { linea, spell, item, titulo } | nil
---------------------------------------------------------------------------
function Of.RecetaViva(linea)
	local G = AG()
	local a = G and G.Actual and G.Actual()
	local l = a and Of.LineaDe(a.id)
	if not l or (linea and tonumber(linea) ~= l) then return nil end
	local i = G.PasoVivo and G.PasoVivo()
	local paso = i and a.pasos and a.pasos[i]
	if type(paso) ~= "table" then return nil end
	for _, o in ipairs(paso.objetivos or {}) do
		if o.tipo == "fabricar" and tonumber(o.hechizo) then
			return { linea = l, spell = tonumber(o.hechizo), item = tonumber(o.objeto), titulo = paso.titulo, paso = i }
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- 1.5.7 (oficios, C4): las especializaciones. Hoy la guía de 1 a 300 llegaba a
-- Herrería 200 (Peletería 225, Ingeniería 200) y seguía de largo: elegir Armero
-- o Forjador de armas es una decisión grande y nadie la decía. Ahora:
--   Of.Especialidad(linea) -> info | nil
--     { linea, rango, nivel, rank, puede, cerca, elegida = op | nil, enCurso = op | nil,
--       opciones = { { clave, nombre, hechizo, mision, recetas, ranuras, sabe, enRegistro, hecha } } }
--     puede: ya tienes el rango y el nivel; cerca: te faltan 25 puntos o menos.
--   Of.TextoEspecialidad(op) -> «21 recetas: cabeza, pecho, manos y piernas»
--   Of.IrEspecialidad(linea, clave) -> ok   la flecha a quien da su misión (o a la misión, si ya la tomaste)
-- Los datos: AlfaDatos.Especializaciones(linea) si los trae; si no, OficiosDatos.lua.
---------------------------------------------------------------------------
-- La ranura de lo que crea una receta (InventoryType del catálogo) en las palabras de la tarjeta.
local INV_RANURA = { [1] = "cabeza", [3] = "hombros", [5] = "pecho", [20] = "pecho", [7] = "piernas", [8] = "pies",
	[10] = "manos", [13] = "arma", [21] = "arma", [22] = "arma", [17] = "dosmanos", [12] = "artilugios" }
local ORDEN_RANURA = { "cabeza", "hombros", "pecho", "manos", "piernas", "pies", "arma", "dosmanos", "artilugios" }

-- Las ranuras que más abre (las 4 con más recetas), de las recetas de los datos. -> { ranura, ... } | nil
local function ranurasDe(Dt, recetas)
	if not (type(recetas) == "table" and #recetas > 0 and Dt.ObjetosListos and Dt.ObjetosListos() and Dt.Receta and Dt.Objeto) then return nil end
	local cuenta = {}
	for _, h in ipairs(recetas) do
		local okR, r = pcall(Dt.Receta, h)
		local okO, o = false, nil
		if okR and type(r) == "table" and r.objeto then okO, o = pcall(Dt.Objeto, r.objeto) end
		local k = okO and type(o) == "table" and INV_RANURA[tonumber(o.inv) or -1] or nil
		if k then cuenta[k] = (cuenta[k] or 0) + 1 end
	end
	local l = {}
	for _, k in ipairs(ORDEN_RANURA) do if cuenta[k] then l[#l + 1] = k end end
	table.sort(l, function(x, y) if cuenta[x] ~= cuenta[y] then return cuenta[x] > cuenta[y] end return false end)
	while #l > 4 do table.remove(l) end
	return #l > 0 and l or nil
end

-- Lo de cada oficio: { rango, nivel, opciones = { { clave, hechizo, misiones = { A, H } | lista, recetas, ranuras } } }.
-- Con los datos de Alfa ya cargados (nunca los carga solo: la página de Comercio no pesa),
-- los suyos (AlfaDatos.Especializaciones/Especializacion, del equipo de datos): las de menor
-- rango son la elección; su nivel, el de sus misiones. Si no, OficiosDatos.lua.
local function datosEspecialidad(linea)
	linea = tonumber(linea) or 0
	local base = D.ESPECIALIZACIONES[linea]
	local Dt = rawget(_G, "AlfaDatos")
	if not (type(Dt) == "table" and type(Dt.Especializaciones) == "function" and type(Dt.Especializacion) == "function"
		and Dt.Listo and Dt.Listo()) then return base end
	local ok, hs = pcall(Dt.Especializaciones, linea)
	if not (ok and type(hs) == "table" and #hs > 0) then return base end
	local lista, minR = {}, nil
	for _, h in ipairs(hs) do
		local okE, e = pcall(Dt.Especializacion, h)
		if okE and type(e) == "table" and tonumber(e.rango) and tonumber(e.rango) > 0 then
			lista[#lista + 1] = e
			minR = minR and math.min(minR, e.rango) or e.rango
		end
	end
	if not minR then return base end
	local out = { rango = minR, nivel = base and base.nivel or 1, opciones = {} }
	local nivelMis
	for _, e in ipairs(lista) do
		if e.rango == minR then
			local resp
			for _, o in ipairs(base and base.opciones or {}) do if o.hechizo == e.hechizo then resp = o end end
			out.opciones[#out.opciones + 1] = { clave = resp and resp.clave or tostring(e.hechizo), hechizo = e.hechizo,
				misiones = (type(e.misiones) == "table" and #e.misiones > 0) and e.misiones or (resp and resp.misiones),
				recetas = type(e.recetas) == "table" and #e.recetas > 0 and #e.recetas or (resp and resp.recetas),
				ranuras = ranurasDe(Dt, e.recetas) or (resp and resp.ranuras) }
			for _, q in ipairs(type(e.misiones) == "table" and e.misiones or {}) do
				local okM, m = pcall(Dt.Mision, q)
				local mn = okM and type(m) == "table" and tonumber(m.min)
				if mn and mn > 0 then nivelMis = nivelMis and math.min(nivelMis, mn) or mn end
			end
		end
	end
	if nivelMis then out.nivel = nivelMis end
	table.sort(out.opciones, function(x, y) return x.hechizo < y.hechizo end)
	return #out.opciones > 0 and out or base
end

-- De una lista de misiones (todas las que enseñan una especialización), la de tu lado.
local function misionDeMiLado(lista, fac)
	if type(lista) ~= "table" then return tonumber(lista) end
	if lista.A or lista.H then return lista[fac] or lista.A or lista.H end
	local Dt = rawget(_G, "AlfaDatos")
	local libre
	for _, q in ipairs(lista) do
		local lado = type(Dt) == "table" and Dt.Lado and select(2, pcall(Dt.Lado, q)) or nil
		-- (sin raza en la misión, el lado de quien la da)
		if type(lado) ~= "string" and type(Dt) == "table" and Dt.Mision and Dt.Info then
			local okM, m = pcall(Dt.Mision, q)
			local npc = okM and type(m) == "table" and m.inicio and m.inicio[1]
			local okI, info = false, nil
			if npc then okI, info = pcall(Dt.Info, npc) end
			lado = okI and type(info) == "table" and info.lado or nil
		end
		if type(lado) ~= "string" then libre = libre or q
		elseif lado == fac then return q end
	end
	return libre or lista[1]
end
Of.MisionDeMiLado = misionDeMiLado

local function nombreHechizo(id, respaldo)
	local Dt = rawget(_G, "AlfaDatos")
	local n = type(Dt) == "table" and type(Dt.Nombre) == "function" and select(2, pcall(Dt.Nombre, "hechizo", id)) or nil
	if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end
	return respaldo and L[respaldo] or tostring(id)
end

function Of.Especialidad(linea)
	linea = tonumber(linea)
	local e = linea and datosEspecialidad(linea)
	if not e then return nil end
	local C = N.Cliente
	local fac = codigoFaccion(jugador())
	local rank = Of.Habilidad(linea) or 0
	local nivel = jugador().level or 1
	local info = { linea = linea, rango = e.rango, nivel = e.nivel, rank = rank, opciones = {} }
	for _, o in ipairs(e.opciones) do
		local mision = misionDeMiLado(o.misiones or o.mision, fac)
		local op = { clave = o.clave, hechizo = o.hechizo, mision = mision, recetas = o.recetas, ranuras = o.ranuras,
			nombre = nombreHechizo(o.hechizo, D.NOMBRE_ESPECIALIZACION[o.clave]) }
		if C and C.ConoceHechizo then op.sabe = select(2, pcall(C.ConoceHechizo, o.hechizo)) == true end
		if mision and C and C.EnMision then op.enRegistro = select(2, pcall(C.EnMision, mision)) == true end
		if mision and C and C.MisionHecha then op.hecha = select(2, pcall(C.MisionHecha, mision)) == true end
		info.opciones[#info.opciones + 1] = op
		if op.sabe then info.elegida = op end
		if op.enRegistro and not info.enCurso then info.enCurso = op end
	end
	info.puede = rank >= e.rango and nivel >= e.nivel
	info.cerca = not info.puede and rank >= e.rango - 25 and rank > 0
	return info
end

-- «21 recetas: cabeza, pecho, manos y piernas»
function Of.TextoEspecialidad(op)
	if type(op) ~= "table" then return "" end
	local r = {}
	for _, k in ipairs(op.ranuras or {}) do r[#r + 1] = L[D.RANURA_TEXTO[k] or k] end
	local donde = #r > 1 and format(L["%s y %s"], concat(r, ", ", 1, #r - 1), r[#r]) or (r[1] or "")
	if op.recetas and op.recetas > 0 then
		local cuantas = N.Plural(op.recetas, L["%d receta propia"], L["%d recetas propias"])
		return donde ~= "" and format(L["%s: %s"], cuantas, donde) or cuantas
	end
	return donde
end

-- El nombre de las opciones, juntas: «Armero o Forjador de armas»
function Of.NombresEspecialidad(info)
	local n = {}
	for _, op in ipairs(info and info.opciones or {}) do n[#n + 1] = op.nombre end
	if #n <= 1 then return n[1] or "" end
	return format(L["%s o %s"], concat(n, ", ", 1, #n - 1), n[#n])
end

function Of.IrEspecialidad(linea, clave)
	local info = Of.Especialidad(linea)
	if not info then return false end
	local op
	for _, o in ipairs(info.opciones) do if o.clave == clave then op = o end end
	if not (op and op.mision) then return false end
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(op.nombre, "especialidad", function() Of.IrEspecialidad(linea, clave) end)
		return false
	end
	local AR = rawget(_G, "AlfaRuta")
	if op.enRegistro and type(AR) == "table" and type(AR.LlevameMision) == "function" then
		local ok, si = pcall(AR.LlevameMision, op.mision)
		if ok and si then return true end
	end
	if M.Recoger and M.Recoger.Desbloquear then
		local ok = pcall(M.Recoger.Desbloquear, op.mision)
		if ok then return true end
	end
	return false
end

-- El paso de la guía: «Es hora de elegir: Armero o Forjador de armas», en su tramo y en
-- su lugar (antes del primer paso que sube más allá del rango). Sus metas son una por
-- especialización y opcionales: el paso no frena la guía y queda hecho en cuanto sabes
-- una. Con una ya elegida, no sale. -> el paso | nil
function Of.PasoEspecialidad(ctx)
	local info = Of.Especialidad(ctx.linea)
	if not info or info.elegida then return nil end
	local metas, lineas = {}, {}
	for _, op in ipairs(info.opciones) do
		local m = { t = "learn", spell = op.hechizo, skillLine = ctx.linea, optional = true,
			text = format(L["Elige %s"], op.nombre) }
		local Dt = ctx.Dt
		local mi = op.mision and Dt and Dt.Mision and select(2, pcall(Dt.Mision, op.mision))
		local npc = type(mi) == "table" and mi.inicio and mi.inicio[1] or nil
		if npc then
			local tok = Of.Tok(ctx, "npc", npc)
			m.npc = npc
			if ctx.Dt and Of.Candidatos then
				local cands = Of.Candidatos(ctx, ctx.Dt, { npc })
				if type(cands) == "table" and cands[1] then m.candidates = cands end
			end
			if tok:sub(1, 1) ~= "#" then
				lineas[#lineas + 1] = format(L["%s: %s. Su misión te la da %s."], op.nombre, Of.TextoEspecialidad(op), tok)
			else
				lineas[#lineas + 1] = format(L["%s: %s. La flecha te lleva a quien da su misión."], op.nombre, Of.TextoEspecialidad(op))
			end
		else
			lineas[#lineas + 1] = format(L["%s: %s."], op.nombre, Of.TextoEspecialidad(op))
		end
		metas[#metas + 1] = m
	end
	lineas[#lineas + 1] = format(L["Se elige con una misión desde %d de habilidad y nivel %d. Piénsalo bien: el juego no te deja cambiarla sin olvidar el oficio (y sus recetas)."], info.rango, info.nivel)
	local titulo = format(L["Es hora de elegir: %s"], Of.NombresEspecialidad(info))
	local s = { title = titulo, note = concat(lineas, "\n"), section = Of.Tramo(info.rango), goals = metas, especialidad = true }
	-- (en su lugar: antes del primer paso de su tramo que sube más allá del rango)
	local pos = #ctx.steps + 1
	for i, p in ipairs(ctx.steps) do
		local hasta = p.when and p.when[1] and tonumber(p.when[1].n)
		if (tonumber(p.section) or 0) > s.section or ((tonumber(p.section) or 0) == s.section and hasta and hasta > info.rango) then
			pos = i
			break
		end
	end
	table.insert(ctx.steps, pos, s)
	return s
end

if N.Confirmar then
	N.Confirmar("rutas", {
		{ id = "especialidad", area = L["Oficios"], titulo = L["Tu especialización de oficio"],
			texto = L["Con Herrería o Ingeniería en 200, o Peletería en 225, abre su guía y toca «Guíame» en «Es hora de elegir».\nFunciona si: la flecha te lleva a quien da esa misión y, al elegirla, el paso queda hecho."] },
	})
end

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.Especialidad = function(linea) return Of.Especialidad(linea) end
AlfaRuta.IrEspecialidad = function(linea, clave) return Of.IrEspecialidad(linea, clave) end
AlfaRuta.TextoEspecialidad = function(op) return Of.TextoEspecialidad(op) end
AlfaRuta.NombresEspecialidad = function(info) return Of.NombresEspecialidad(info) end
AlfaRuta.GuiaOficio = function(linea) return Of.Pedir(linea) end -- (1.7.2: en el fondo)
AlfaRuta.TieneGuiaOficio = function(linea) return Of.Tiene(linea) end
AlfaRuta.RecetaOficioViva = function(linea) return Of.RecetaViva(linea) end
-- 1.5.6 (L4): una sola guía de oficio. Comercio abre esta y su ventana de
-- oficios dice el mismo «siguiente paso» (el título del primer paso que te falta).
-- -> título, nota (la del paso) | nil
-- 1.7.2 (1): con alCambiar() no la arma al pintar (abrir la ventana de un oficio costaba la guía entera): da lo de la última
-- armada y, si algo tuyo cambió o no hay ninguna, la arma en el fondo y avisa para repintar. Igual AlfaRuta.PasosOficio.
AlfaRuta.SiguientePasoOficio = function(linea, alCambiar)
	local armada
	if alCambiar then
		armada = Of.Vista(linea, alCambiar)
		if not armada then return nil end
	elseif InCombatLockdown and InCombatLockdown() then return nil end
	local ok, titulo, def = pcall(Of.SiguientePaso, linea, armada)
	if not (ok and titulo) then return nil end
	for _, s in ipairs(type(def) == "table" and def.steps or {}) do
		if s.title == titulo then return titulo, s.note end
	end
	return titulo
end
-- 1.9.4 (4): los materiales de tus profesiones hasta el siguiente rango: { [item] = cuántos } | false (se están armando sus
-- guías en el fondo: alCambiar avisa). Una de juntar no pide nada.
-- Lo que lleva cada receta no cambia con un botín: se guarda por oficio y se rehace solo si cambió tu habilidad, tus
-- recetas o tu nivel (con Of.Vista, cada cosa que juntabas volvía a armar la guía entera). Mientras se rehace vale lo de
-- antes: con la habilidad más baja pide de más, nunca de menos.
local pideDe = {} -- linea -> { rank, pide, vieja }
local function pideOficio(linea, rank, alCambiar)
	local p = pideDe[linea]
	if (not p or p.vieja or p.rank ~= rank) and not (InCombatLockdown and InCombatLockdown()) then
		Of.EnFondo(linea, function(r)
			if not r then return end
			pideDe[linea] = { rank = rank, pide = r.def.pide or {} }
			if alCambiar then alCambiar() end
		end)
	end
	return p and p.pide
end
for _, ev in ipairs({ "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP" }) do
	N.Evento(ev, function() for _, p in pairs(pideDe) do p.vieja = true end end)
end
AlfaRuta.MaterialesOficio = function(alCambiar)
	local out, falta = {}, false
	for _, o in ipairs(Of.Mios()) do
		local _, hasta = M.Planes.Siguiente(o.linea)
		if hasta then
			local pide = pideOficio(o.linea, o.rank, alCambiar)
			if not pide then falta = true end
			for _, x in ipairs(pide or {}) do
				if x.desde < hasta then
					for id, n in pairs(x.d) do out[id] = (out[id] or 0) + n end
				end
			end
		end
	end
	if falta then return false end
	for id, n in pairs(out) do out[id] = math.ceil(n - 0.001) end
	return out
end
-- 1.5.6 (L3): los pasos de la guía de un oficio, para enseñarlos fuera de ella (la pestaña
-- Guía de la ventana de Pesca dice lo mismo que «Pesca 1-300»). Arma la guía (sin registrarla).
-- -> { { titulo, nota, hasta, hecho, tramo }, ... } | nil
AlfaRuta.PasosOficio = function(linea, alCambiar)
	local ok, def = true, nil
	if alCambiar then def = Of.Vista(linea, alCambiar)
	elseif InCombatLockdown and InCombatLockdown() then return nil
	else ok, def = pcall(Of.Armar, linea) end
	if not ok or type(def) ~= "table" then return nil end
	local r = Of.Habilidad(linea) or 0
	local out = {}
	for _, s in ipairs(def.steps or {}) do
		local hasta = s.when and s.when[1] and tonumber(s.when[1].n)
		out[#out + 1] = { titulo = s.title, nota = s.note, hasta = hasta, hecho = hasta ~= nil and r >= hasta, tramo = s.section }
	end
	return out
end
