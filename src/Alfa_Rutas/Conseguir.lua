-- Alfa - Rutas: «Un plan para conseguir…» (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.3, pedido de Toxic: «Que se hagan planes más personalizados, tipo
-- "quiero conseguir 40 lingotes". Que si el paso 1 es encontrar el mineral, no
-- te diga nada más cuántos debes encontrar, sino dónde, dependiendo de la zona
-- en la que estés. Y los datos que ya teníamos: los óptimos y el más cercano.»
--
-- Escribes la meta («40 barras de cobre», «20 tela de seda», «10 pociones de
-- sanación», «100 de oro») y Alfa arma los pasos con lo que ya sabe:
--   * las recetas: las fundiciones de Minería (OficiosDatos: D.FUNDIR,
--     D.ALEACION, D.RINDE), las de los datos de Alfa (Alfa_Datos_Objetos, de
--     VMaNGOS y CMaNGOS) y las que Comercio leyó del juego al abrir tu oficio
--     (con lo que rinde cada una). Nada inventado ni de webs.
--   * lo que tienes: bolsas, banco (Bolsas) y tus otros personajes;
--   * de dónde sale lo demás: Recolección (minas y hierbas: la zona más
--     cercana, la recomendada para tu nivel y facción y la de más nodos, con
--     «Llévame» a cada una; cambia sola al cambiar de zona), la tela (de
--     humanoides de qué nivel y en qué zonas), el cuero, los comerciantes de
--     tu facción (datos de Alfa) y el precio de la subasta (Comercio) para comparar comprar
--     contra juntar.
-- 1.5.9: la manera de conseguir cada cosa (quién la vende o la suelta, en qué zona, el
-- viaje y el trabajo) sale de Maneras.lua, y solo se usan recetas que tu personaje puede hacer.
-- Los pasos van de lo más hondo a la meta («Juntar 40 menas», «Fundir 40
-- barras»; lo que se junta, lo cercano primero) y se siguen como cualquier plan (Planes.lua: metas «objeto» con su
-- paso), con el rastreador, la flecha y el avance en vivo.
--
--   Cs.Interpretar(texto) -> { oro = cobre } | { nivel } | { prof = { linea, nivel } } | { cantidad, consulta }
--   Cs.Buscar(consulta, tope) -> { { id, nombre, como, precio }, ... }
--   Cs.Receta(id) -> receta | nil, cuántas hay
--   Cs.Armar(id, cantidad) -> plan { id, cantidad, nombre, pasos, listo, costo, tiempo (s), primero }
--   Cs.Metas(plan) -> metas para Planes ; Cs.Seguir(plan) ; Cs.Agregar(plan)
--   Cs.Donde(item) -> opciones de Recolección (en caché por zona) ; Cs.DondeCorto(item)
--   Cs.Ir(paso | meta, boton) -> lo que acerca a ese paso
--   Cs.Sugerencias() -> { { id, cantidad, nombre, precio, por }, ... }
--   Cs.Oro(cobre) -> { falta, opciones = { { clave, titulo, texto, minutos, metas | alClic } } }
--   AlfaRuta.Conseguir(texto | id, cantidad) abre la ventana (VistaConseguir.lua)

local ADDON, M = ...
local L, N = M.L, M.N
local D = M.OficiosDatos

local Cs = {}
M.Conseguir = Cs

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local floor, ceil, max, min, format, concat = math.floor, math.ceil, math.max, math.min, string.format, table.concat

Cs.HONDO = 6           -- pasos intermedios como mucho (barra -> aleación -> ...)
Cs.POR_NODO = 2        -- sin tus datos: una veta o una hierba da de 1 a 3
Cs.SEG_NODO = 60       -- sin tus datos: un minuto por nodo, con el camino
Cs.CACHE_DONDE = 30    -- segundos que vale «dónde» en la misma zona
Cs.TOPE_MIN = 8 * 60   -- minutos: una opción de oro o un paso más largo que esto es «muy lento»

local function Of() return M.OficiosGuia end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function Cp() return N.Cliente end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
	return nil
end

local function AR()
	local x = rawget(_G, "AlfaRecoleccion")
	return type(x) == "table" and x or nil
end

local function ahora() return GetTime and GetTime() or 0 end

function Cs.Nombre(id) return M.NombreObjeto(id) end

---------------------------------------------------------------------------
-- Las recetas que Alfa conoce (se arman al pedirlas, una vez por minuto)
---------------------------------------------------------------------------

local indice, indiceT

local function agregar(t, item, r)
	if not (item and type(r.reagents) == "table" and #r.reagents > 0) then return end
	for _, x in ipairs(r.reagents) do if x.item == item then return end end
	local l = t.recetas[item]
	if not l then
		l = {}
		t.recetas[item] = l
	end
	for _, x in ipairs(l) do
		if x.spell and r.spell and x.spell == r.spell then
			-- La misma receta del juego y de los datos: el juego dice lo que rinde.
			if r.fuente == "juego" then x.rinde, x.reagents = r.rinde or x.rinde, r.reagents end
			if r.sabe then x.sabe = true end
			return
		end
	end
	l[#l + 1] = r
end

-- 1.5.0 (oleada 3): las recetas de los oficios de fabricación, de los datos de
-- Alfa (Alfa_Datos_Objetos: objeto, lo que rinde y sus reactivos), y quién vende
-- cada material (t.vende, al pedirlo: los comerciantes de tu facción).
local function leerPropios(t)
	local Ofi = Of()
	local Dt = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
	if not (Dt and Dt.RecetasDe and Dt.Receta) then return end
	for _, linea in ipairs(D.ORDEN) do
		if D.OFICIOS[linea].tipo == "crear" then
			for _, sid in ipairs(Dt.RecetasDe(linea)) do
				local r = llamar(Dt.Receta, sid)
				if type(r) == "table" and r.objeto and #r.reactivos > 0 then
					local re = {}
					for i, x in ipairs(r.reactivos) do re[i] = { item = x.id, count = x.n } end
					agregar(t, r.objeto, { item = r.objeto, linea = linea, spell = sid, reagents = re, rinde = r.cuantos or 1, fuente = "alfa" })
				end
			end
		end
	end
	local hechos = {}
	setmetatable(t.vende, { __index = function(_, item)
		if type(item) ~= "number" then return nil end
		local v = hechos[item]
		if v == nil then
			v = false
			local f = llamar(Dt.FuentesDe, item) or llamar(Dt.Fuentes, item)
			if type(f) == "table" and f.vende and f.vende[1] then
				local ctx = { fac = Ofi.CodigoFaccion(Ofi.Jugador()) }
				local c = Ofi.Candidatos(ctx, Dt, f.vende)
				if #c > 0 then v = { t = "buy", item = item, count = 1, candidates = c } end
			end
			hechos[item] = v
		end
		return v or nil
	end })
end

local function leerCatalogo(t)
	local Co = rawget(_G, "AlfaComercio")
	if not (type(Co) == "table" and type(Co.CatalogoRecetas) == "function") then return end
	for _, linea in ipairs(D.ORDEN) do
		if D.OFICIOS[linea].tipo == "crear" then
			local lista = llamar(Co.CatalogoRecetas, linea)
			for _, r in ipairs(type(lista) == "table" and lista or {}) do
				if r.item then
					agregar(t, r.item, { item = r.item, linea = linea, spell = r.spell, reagents = r.reagents, rinde = r.q or 1, fuente = "juego", sabe = r.sabe })
				end
			end
		end
	end
end

-- 1.4.5 (plan 14): las recetas que tu manada te dijo qué llevan (Comercio,
-- RecetasManada.lua: sin la base de Polestar; confirmadas con el juego si se puede).
local function leerManada(t)
	local Co = rawget(_G, "AlfaComercio")
	if not (type(Co) == "table" and type(Co.RecetasManada) == "function") then return end
	for _, r in ipairs(llamar(Co.RecetasManada) or {}) do
		if r.item and type(r.reagents) == "table" then
			agregar(t, r.item, { item = r.item, linea = r.linea, spell = r.spell, reagents = r.reagents, rinde = r.rinde or 1, fuente = "manada", quien = r.quien })
		end
	end
end

-- -> { recetas = { [item] = { receta, ... } }, vende = { [item] = meta «buy» con sus comerciantes } }
function Cs.Indice(forzar)
	if indice and not forzar and ahora() - indiceT < 60 then return indice end
	local t = { recetas = {}, vende = {} }
	for bar, mena in pairs(D.FUNDIR) do
		if not D.ALEACION[bar] then
			agregar(t, bar, { item = bar, linea = 186, reagents = { { item = mena, count = 1 } }, rinde = D.RINDE[bar] or 1, fuente = "fundir" })
		end
	end
	for bar, par in pairs(D.ALEACION) do
		agregar(t, bar, { item = bar, linea = 186, reagents = { { item = par[1], count = 1 }, { item = par[2], count = 1 } }, rinde = D.RINDE[bar] or 1, fuente = "fundir" })
	end
	-- Los datos de Alfa pueden cargar un paquete: nunca en combate.
	if not enCombate() then leerPropios(t) end
	leerCatalogo(t)
	leerManada(t)
	indice, indiceT = t, ahora()
	return t
end

-- La mejor receta para ti: la que sabes, la de un oficio que tienes, la de
-- fundir; con menos reactivos. -> receta, cuántas hay
function Cs.Receta(id)
	local l = Cs.Indice().recetas[tonumber(id) or 0]
	if not l or #l == 0 then return nil, 0 end
	local Ofi = Of()
	local mejor, pm
	for _, r in ipairs(l) do
		local p = 0
		if r.sabe then p = p + 4 end
		if Ofi and Ofi.Habilidad(r.linea) then p = p + 2 end
		if r.fuente == "fundir" then p = p + 1 end
		p = p - #r.reagents * 0.01
		if not pm or p > pm then mejor, pm = r, p end
	end
	return mejor, #l
end

---------------------------------------------------------------------------
-- Lo que tienes y lo que vale
---------------------------------------------------------------------------

-- -> bolsas, banco
function Cs.Tienes(id)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Cuantos) == "function" then
		local _, bo, ba = llamar(B.Cuantos, id)
		if type(bo) == "number" then return bo, tonumber(ba) or 0 end
	end
	local C = Cp()
	local bo = M.num(C and llamar(C.CuantosObjetos, id, false), 0)
	local todo = M.num(C and llamar(C.CuantosObjetos, id, true), bo)
	return bo, max(0, todo - bo)
end

function Cs.Precio(id)
	local Ofi = Of()
	return Ofi and Ofi.Precio(id) or nil
end

-- 1.4.5 (plan 11): lo que cuesta comprárselo a un comerciante, de lo que
-- Comercio vio en el juego al abrir su ventana. -> cobre c/u, «Nombre (Zona)», { mapa, x, y } | nil
-- 1.4.9 (R44): si Alfa no lo vio en el juego, el precio de los datos propios
-- (lo que cobra un comerciante según la plantilla del objeto, buyprice entre
-- los que da cada compra) y el comerciante que lo vende más cerca de ti.
function Cs.PrecioComerciante(id)
	local Co = rawget(_G, "AlfaComercio")
	if type(Co) == "table" and type(Co.Vendedor) == "function" then
		local c, quien, pos = llamar(Co.Vendedor, id)
		if type(c) == "number" and c > 0 then return c, quien, pos end
	end
	return Cs.PrecioDeDatos(id)
end

-- Solo lo que de verdad vende alguien: los datos traen la plantilla de los
-- objetos que vende un comerciante (sin tipo) y de reactivos, munición, comida
-- y agua (con tipo: esos, solo si se sabe quién los vende).
-- -> cobre c/u, «Nombre (Zona)» | «un comerciante de Zona» | nil, { mapa, x, y } | nil
local deDatos = {} -- id -> { c, quien, pos, mapa }: el más cercano depende de tu zona
function Cs.PrecioDeDatos(id)
	id = tonumber(id)
	if not id or enCombate() then
		local g = id and deDatos[id]
		if g then return g.c, g.quien, g.pos end
		return nil
	end
	local aqui = M.Aqui()
	local mapa = aqui and aqui.map or 0
	local g = deDatos[id]
	if g and g.mapa == mapa then
		if g.c then return g.c, g.quien, g.pos end
		return nil
	end
	g = { mapa = mapa }
	deDatos[id] = g
	local AD = M.Datos()
	if not (AD and AD.Fuentes and AD.ObjetoInfo) then deDatos[id] = nil return nil end
	local f = AD.Fuentes(id)
	local info = AD.ObjetoInfo(id)
	local compra = info and tonumber(info.compra) or 0
	local vendedores = f and type(f.vende) == "table" and f.vende or {}
	if compra <= 0 or #vendedores == 0 then return nil end
	-- El comerciante más cercano (línea recta; los de otro continente al final), de tu bando.
	-- 1.5.9: si ninguno está en el mundo (o solo en una fiesta), no hay a quién comprárselo y no
	-- hay precio (antes: «Con el comerciante: 10 de oro» de un silbato que ya nadie vende).
	local mejor, md, npc
	local fac = UnitFactionGroup and N.Leer(UnitFactionGroup("player"))
	local lado = (fac == "Alliance" and "A") or (fac == "Horde" and "H") or nil
	for _, quien in ipairs(vendedores) do
		local i = AD.Info and llamar(AD.Info, quien)
		if not (i and i.lado and lado and i.lado ~= lado) and not (AD.EsDeFiesta and llamar(AD.EsDeFiesta, quien)) then
			for _, l in ipairs(AD.Lugares(quien) or {}) do
				local d = aqui and M.LineaRecta(aqui, l) or M.LEJOS
				if d and (not md or d < md) then mejor, md, npc = l, d, quien end
			end
		end
	end
	if not npc then return nil end
	g.c = max(1, floor(compra / max(1, tonumber(info.porCompra) or 1) + 0.5))
	local zona = mejor and M.Zona(mejor.map)
	local nombre = npc and AD.Nombre and AD.Nombre("pnj", npc) or nil
	if nombre and zona then g.quien = format(L["%s (%s)"], nombre, zona)
	elseif zona then g.quien = format(L["un comerciante de %s"], zona)
	else g.quien = nombre end

	g.pos = mejor and { mapa = mejor.map, x = mejor.x, y = mejor.y } or nil
	g.npc = npc
	return g.c, g.quien, g.pos
end
function Cs.OlvidarPrecios() deDatos = {} end

-- 1.4.5 (plan 11): lo más barato de comprar (comerciante o subasta). -> cobre c/u, "comerciante" | "subasta" | nil
function Cs.MejorCompra(id)
	local com = Cs.PrecioComerciante(id)
	local sub = Cs.Precio(id)
	if com and (not sub or com <= sub) then return com, "comerciante" end
	if sub then return sub, "subasta" end
	return nil
end

-- Lo que paga el comerciante por uno (cobre) | nil
function Cs.Venta(id)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, _, _, _, _, _, venta = pcall(f, id)
	venta = ok and N.Leer(venta) or nil
	return type(venta) == "number" and venta > 0 and venta or nil
end

-- 1.4.7 (C26): lo que de veras te queda al vender en la subasta (antes «Junta
-- y vende» y «Haz y vende» contaban el precio entero). 1.7.0 (E1): la cuenta
-- es la única de Comercio (AlfaComercio.Valor: sin la comisión y solo con un
-- precio de estas dos semanas). El depósito ya no se resta: el juego lo
-- devuelve cuando se vende, y lo que no se vende lo dice la confianza.
-- -> cobre por uno, ya sin comisión | nil (sin precio de la subasta que cuente)
function Cs.NetoSubasta(id)
	local C = rawget(_G, "AlfaComercio")
	if type(C) ~= "table" or type(C.Valor) ~= "function" then return nil end
	local v = llamar(C.Valor, id)
	local sub = type(v) == "table" and v.subasta or nil
	if not (sub and sub.cuenta) then return nil end
	return tonumber(sub.neto)
end

-- 1.4.7 (C27): lo que cuesta comprar un material: lo más barato entre la
-- subasta y el comerciante que Comercio vio; si solo se sabe que lo vende un
-- comerciante (las guías), el precio de comerciante del juego clásico: cuatro
-- veces lo que él te paga. Nunca 0 (antes un material de comerciante salía gratis).
-- -> cobre c/u | nil
function Cs.CostoMaterial(id, vende)
	local c = Cs.MejorCompra(id)
	if c then return c end
	if vende then
		local v = Cs.Venta(id)
		if v then return v * 4 end
	end
	return nil
end

---------------------------------------------------------------------------
-- De dónde sale lo que no se fabrica
---------------------------------------------------------------------------

-- -> tipo ("juntar" | "comprar" | "conseguir"), como ("recoleccion" | "cuero" | "tela" | "vendedor" | "pesca" | "subasta" | "botin")
-- 1.5.5 (PL3): lo que se pesca, «pesca» (antes un salmón salía «de botín o en la subasta»).
-- 1.5.9: la mejor manera para tu personaje (Maneras.lua); lo de abajo, si aún no hay datos. -> ..., manera
function Cs.Como(id, cuantos)
	local w = M.Maneras and M.Maneras.De(id, cuantos)
	if w then return w.tipo, w.como, w end
	local R = AR()
	if R and type(R.GruposDe) == "function" then
		local g = llamar(R.GruposDe, id)
		if type(g) == "table" and #g > 0 then return "juntar", "recoleccion" end
	end
	if D.ES_CUERO[id] then return "juntar", "cuero" end
	if D.TELA[id] then return "juntar", "tela" end
	if Cs.Indice().vende[id] or Cs.PrecioComerciante(id) then return "comprar", "vendedor" end
	if Cs.Pesca(id) then return "juntar", "pesca" end
	if Cs.Precio(id) then return "comprar", "subasta" end
	return "conseguir", "botin"
end

-- 1.5.5 (PL3): dónde se pesca y si tu Pesca llega (OficiosGuia.PescaDe). -> info | nil
function Cs.Pesca(id)
	if enCombate() then return nil end
	local Ofi = Of()
	local Dt = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
	if not (Dt and Ofi.PescaDe) then return nil end
	return Ofi.PescaDe(Dt, tonumber(id), (Ofi.Habilidad(Ofi.PESCA)) or 0)
end

---------------------------------------------------------------------------
-- 1.5.5 (PL8): cuánto rinde juntar ESE objeto (antes: «cada nodo es de lo que
-- buscas y da 2», y salía «3 lotos negros: 2 nodos, 2 min»). Por cada grupo de
-- nodos que lo da, su % en ese nodo (los datos de Alfa: FuentesDe(item).obj) y
-- cuántos de esos nodos hay vivos en la zona entre todos los de su tipo (lo
-- esperado vivo de Recolección: AlfaRecoleccion.Zonas); con tu ritmo (segundos por
-- nodo de ese tipo). Con Recolección (1.5.5, equipo E: AlfaRecoleccion.RitmoDe, los
-- objetos por nodo en la ruta de ESE nodo), cuántos nodos y por nodo son los suyos; el
-- tiempo, el más lento de los dos (su ruta pasa por los lugares del loto, pero un loto
-- negro vivo hay uno o dos por zona: no sale uno cada minuto).
--   Cs.RitmoObjeto(item, zona?) -> { seg (por objeto), porNodo (de los suyos),
--     nodosHora (de los suyos), parte (de los nodos de la zona, los que lo dan),
--     zona, tuyo } | nil
--   Cs.SegPorObjeto(item) -> segundos por objeto | nil
---------------------------------------------------------------------------
Cs.NODOS_HORA_MIN = 2  -- «Junta y vende» no ofrece lo que no llega a esto por hora
Cs.CACHE_RITMO = 300   -- segundos que vale lo vivo por zona

local vivos, ritmos = {}, {} -- clave/tipo -> { t, porMapa } ; item -> { t, r }
-- 1.8.4 (1): con `ceder` (una tarea de fondo) la cuenta de las zonas va por pedazos y sin pcall (Lua 5.1 no cede dentro
-- de uno): Cs.CalentarRitmo la deja lista antes de que RitmoObjeto la pida (sin ceder, como siempre).
local function vivoPorZona(clave, claves, ceder)
	local c = vivos[clave]
	if c and ahora() - c.t < Cs.CACHE_RITMO then return c.porMapa end
	local R = AR()
	local porMapa = {}
	if R and type(R.Zonas) == "function" and #claves > 0 then
		local op = { claves = claves, actual = -1, pos = { -1 }, ceder = ceder }
		local zs
		if ceder then
			zs = R.Zonas(op) -- (sin pcall: dentro de una tarea, un error lo atrapa la tarea)
		else
			zs = llamar(R.Zonas, op)
		end
		for _, z in ipairs(type(zs) == "table" and zs or {}) do
			if z.mapa then porMapa[z.mapa] = tonumber(z.efectivo) or tonumber(z.puntos) or 0 end
		end
	end
	vivos[clave] = { t = ahora(), porMapa = porMapa }
	return porMapa
end

-- Los grupos de nodos de un tipo y los que dan ese objeto (con su %). -> todas (claves), grupos { { clave, pct } }
local function gruposDeItem(item, tipo, Dr, Dt)
	local pctDe = {}
	local f = Dt and Dt.FuentesDe and llamar(Dt.FuentesDe, item)
	for _, x in ipairs(type(f) == "table" and f.obj or {}) do pctDe[x.id] = max(pctDe[x.id] or 0, tonumber(x.pct) or 0) end
	local todas, grupos = {}, {}
	for _, gr in ipairs(Dr.grupos) do
		if gr.tipo == tipo and type(gr.niveles) == "table" then
			todas[#todas + 1] = gr.clave
			local p = 0
			for _, oid in ipairs(gr.ids or {}) do p = max(p, pctDe[oid] or 0) end
			if p <= 0 and gr.item == item then p = 100 end
			if p > 0 then grupos[#grupos + 1] = { clave = gr.clave, pct = min(100, p) } end
		end
	end
	return todas, grupos
end

-- 1.8.4 (1): deja en la caché lo vivo por zona de ese objeto (el de su tipo y el de cada grupo suyo), por pedazos con
-- `ceder` y fuera de cualquier pcall. La primera vez, RitmoObjeto lo calculaba de un jalón: 24 ms en el banco, 85-119 ms
-- en el juego al abrir la guía de Encantamiento (cada tipo de nodo, una vez; luego valen 5 minutos).
function Cs.CalentarRitmo(item, ceder)
	item = tonumber(item)
	if not item or not ceder or enCombate() then return false end
	local R = AR()
	local tipo = Cs.TipoNodo(item)
	local Dr = R and type(R.Datos) == "function" and llamar(R.Datos) or nil
	local Ofi = Of()
	local Dt = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
	if not (tipo and Dr and type(Dr.grupos) == "table") then return false end
	local todas, grupos = gruposDeItem(item, tipo, Dr, Dt)
	if #grupos == 0 then return false end
	ceder()
	vivoPorZona("tipo:" .. tipo, todas, ceder)
	for _, g in ipairs(grupos) do
		ceder()
		vivoPorZona("g:" .. g.clave, { g.clave }, ceder)
	end
	return true
end

function Cs.RitmoObjeto(item, zona)
	item = tonumber(item)
	if not item or enCombate() then return nil end
	local R = AR()
	local c = ritmos[item]
	if c and not zona and ahora() - c.t < Cs.CACHE_RITMO then return c.r end
	local tipo = Cs.TipoNodo(item)
	local Dr = R and type(R.Datos) == "function" and llamar(R.Datos) or nil
	local Ofi = Of()
	local Dt = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
	if not (tipo and Dr and type(Dr.grupos) == "table") then return nil end
	local seg, por, tuyo = Cs.Ritmo(tipo)
	local e = R and type(R.RitmoDe) == "function" and llamar(R.RitmoDe, item) or nil
	if type(e) ~= "table" or (tonumber(e.porNodo) or 0) <= 0 then e = nil end
	-- 1.5.9: lo que deja cada nodo, de los datos: una veta se mina unas 3 veces antes de acabarse (antes se
	-- contaba un minuto por CADA mineral: 40 de cobre salían en 40 nodos). Tu ritmo ya es por cada vez que juntas.
	if e and tonumber(e.cuantos) then por = e.tuyo and e.cuantos or e.cuantos * max(1, tonumber(e.veces) or 1) end
	local todas, grupos = gruposDeItem(item, tipo, Dr, Dt)
	if #grupos == 0 then return nil end
	local total = vivoPorZona("tipo:" .. tipo, todas)
	-- Por zona: objetos por nodo que juntas ahí (de cualquier nodo de su tipo) y nodos suyos.
	local objZ, suyosZ, cuentaZ = {}, {}, {}
	for _, g in ipairs(grupos) do
		local cuenta = (g.pct >= 50 and por) or 1
		for mapa, n in pairs(vivoPorZona("g:" .. g.clave, { g.clave })) do
			local t = total[mapa]
			if t and t > 0 and n > 0 then
				objZ[mapa] = (objZ[mapa] or 0) + n * g.pct / 100 * cuenta / t
				suyosZ[mapa] = (suyosZ[mapa] or 0) + n / t
				cuentaZ[mapa] = max(cuentaZ[mapa] or 0, g.pct / 100 * cuenta)
			end
		end
	end
	local mapa = zona and objZ[zona] and zona or nil
	if not mapa then
		for m, v in pairs(objZ) do if not mapa or v > objZ[mapa] or (v == objZ[mapa] and m < mapa) then mapa = m end end
	end
	if not mapa or (objZ[mapa] or 0) <= 0 then return nil end
	local nodosHora = 3600 / max(1, seg)
	local r = { seg = seg / objZ[mapa], porNodo = cuentaZ[mapa], nodosHora = nodosHora * min(1, suyosZ[mapa]),
		parte = min(1, suyosZ[mapa]), zona = mapa, tuyo = tuyo }
	if e then
		local porVeta = tonumber(e.porVeta) or e.porNodo
		local segE = (tonumber(e.segPorNodo) or seg) / (e.tuyo and e.porNodo or porVeta)
		r.porNodo, r.tuyo = porVeta, e.tuyo or tuyo
		if segE > r.seg then r.seg = segE end
		r.nodosHora = 3600 / r.seg / r.porNodo
	end
	if not zona then ritmos[item] = { t = ahora(), r = r } end
	return r
end

function Cs.SegPorObjeto(item)
	local r = Cs.RitmoObjeto(item)
	return r and r.seg or nil
end
function Cs.OlvidarRitmos() vivos, ritmos = {}, {} end

-- Las opciones de Recolección para ese material, en caché por tu zona.
local donde = {}
local function mapaAqui()
	local C = Cp()
	return C and llamar(C.PosicionEnMapa) or nil
end
Cs.MapaAqui = mapaAqui

function Cs.Donde(id)
	local R = AR()
	if not (R and type(R.Opciones) == "function") then return {} end
	local mapa = mapaAqui()
	local c = donde[id]
	if c and c.mapa == mapa and ahora() - c.t < Cs.CACHE_DONDE then return c.ops end
	if enCombate() then return c and c.ops or {} end
	local ops = llamar(R.Opciones, id)
	ops = type(ops) == "table" and ops or {}
	donde[id] = { mapa = mapa, t = ahora(), ops = ops }
	return ops
end
function Cs.OlvidarDonde() donde = {} end

local function nombreZona(mapa) return M.Zona(mapa) or ("#" .. tostring(mapa)) end

local function distancia(z)
	if not (z and z.distancia) then return nil end
	return type(N.Viaje.Distancia) == "function" and llamar(N.Viaje.Distancia, z.distancia) or (floor(z.distancia + 0.5) .. " yd")
end

-- «Cerca de ti: Bosque de Elwynn · 320 yd» (para el rastreador).
function Cs.DondeCorto(id)
	local o = Cs.Donde(id)[1]
	if not o then return nil end
	local d = distancia(o.z)
	return format(L["%s: %s"], o.titulo, nombreZona(o.zona)) .. (d and (" · " .. d) or "")
end

-- La tela: de humanoides de qué nivel y en qué zonas.
function Cs.TextoTela(id)
	local t = D.TELA[id]
	if not t then return nil end
	local partes = { format(L["Sale de humanoides de nivel %d a %d."], t[1], t[2]) }
	local R = AR()
	local zonas = R and type(R.ZonasDeNivel) == "function" and llamar(R.ZonasDeNivel, t[1], t[2], 3) or nil
	if type(zonas) == "table" and #zonas > 0 then
		local nombres = {}
		for i, z in ipairs(zonas) do nombres[i] = z.nombre end
		partes[2] = format(L["Por ejemplo en %s."], concat(nombres, ", "))
	end
	return concat(partes, " ")
end

-- El comerciante más cercano de tu facción que lo vende (de los datos de Alfa). -> candidato | nil
function Cs.Vendedor(id)
	local goal = Cs.Indice().vende[id]
	if not (goal and type(goal.candidates) == "table") then return nil end
	local Ofi = Of()
	local fac = Ofi and Ofi.CodigoFaccion(Ofi.Jugador()) or nil
	local C = Cp()
	-- (`C and f()` deja solo el primer valor: por eso con if.)
	local pc, px, py
	if C then pc, px, py = llamar(C.PosicionJugador) end
	local mejor, md
	for _, x in ipairs(goal.candidates) do
		if type(x) == "table" and x.map and x.x and (not x.faction or not fac or x.faction == fac) then
			local d = 1e12
			local c, wx, wy
			if C then c, wx, wy = llamar(C.MapaAMundo, x.map, x.x, x.y, x.f) end
			if pc and c == pc and type(wx) == "number" and type(px) == "number" then d = (wx - px) ^ 2 + (wy - py) ^ 2 end
			if not md or d < md then mejor, md = x, d end
		end
	end
	return mejor
end

---------------------------------------------------------------------------
-- Leer lo que escribes
---------------------------------------------------------------------------

local ACENTOS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n" }
-- Palabras que se dicen de otro modo (Toxic: «40 lingotes» son barras).
-- En el juego en español la tela es «Paño de seda».
local SINONIMOS = { lingote = "barra", lingot = "barra", mineral = "mena", ingot = "bar", hierba = "", tela = "pano" }
local VACIAS = { de = true, del = true, la = true, el = true, las = true, los = true, of = true, the = true, un = true, una = true, unos = true, unas = true, quiero = true, conseguir = true, juntar = true, hacer = true }

local function plegar(s)
	s = (type(s) == "string" and s or ""):lower()
	s = s:gsub("[\195][\128-\191]", function(c) return ACENTOS[c] or c end)
	-- (1.5.9: las letras de otros idiomas se quedan; antes en ruso, coreano o chino no encontraba nada)
	s = s:gsub("\194[\128-\191]", " ")
	return (s:gsub("[^%w%s\128-\255]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
Cs.Plegar = plegar

-- Una palabra en singular y con su sinónimo: «lingotes» -> «barra», «pociones» -> «pocion».
local function raiz(w)
	if #w > 4 and w:sub(-3) == "nes" then w = w:sub(1, -3)       -- pociones -> pocion
	elseif #w > 4 and w:sub(-2) == "es" and not w:find("[aeiou]es$") then w = w:sub(1, -3) -- vetas no; flores -> flor
	elseif #w > 3 and w:sub(-1) == "s" then w = w:sub(1, -2) end
	local s = SINONIMOS[w]
	if s ~= nil then return s end
	return w
end

local function palabras(s)
	local out = {}
	for w in plegar(s):gmatch("%S+") do
		if not VACIAS[w] then
			local r = raiz(w)
			if r ~= "" then out[#out + 1] = r end
		end
	end
	return out
end
Cs.Palabras = palabras

-- 1.5.9: un oficio, por su nombre en tu idioma («Cocina a 225», «subir minería 150»). -> línea | nil
local function oficioEn(t)
	local Ofi = Of()
	if not (Ofi and Ofi.Nombre) then return nil end
	local mejor, largo
	for _, linea in ipairs(D.ORDEN) do
		local n = plegar(Ofi.Nombre(linea))
		if n ~= "" and n ~= "?" and (not largo or #n > largo) then
			local a, b = t:find(n, 1, true)
			if a and (a == 1 or t:sub(a - 1, a - 1) == " ") and (b == #t or t:sub(b + 1, b + 1) == " ") then mejor, largo = linea, #n end
		end
	end
	return mejor
end

-- -> { oro = cobre } | { nivel } | { prof = { linea, nivel } } | { cantidad, consulta }
function Cs.Interpretar(texto)
	local t = plegar(texto)
	if t == "" then return nil end
	-- 1.5.9: «Cocina a 225», «nivel 40». (Un oficio sin número: hasta donde te deja tu rango.)
	local linea = oficioEn(t)
	if linea then
		local Ofi = Of()
		local resto = t:gsub("%d+", " ")
		resto = plegar((resto:gsub(plegar(Ofi.Nombre(linea)), " ", 1)))
		-- (solo si no nombra otra cosa: «manual de cocina» es un objeto)
		local PALABRAS = { subir = true, sube = true, a = true, al = true, hasta = true, nivel = true, llegar = true, level = true, to = true, de = true,
			quiero = true, tener = true, mi = true, la = true, aprender = true }
		local solo = true
		for w in resto:gmatch("%S+") do if not PALABRAS[w] then solo = false end end
		if solo then
			local n = tonumber(t:match("(%d+)"))
			local tienes, tope = Ofi.Habilidad(linea)
			return { prof = { linea = linea, nivel = max(1, min(300, n or (tienes and tope and tope > tienes and tope) or (tienes and min(300, (tope or 75) + 75)) or 75)) } }
		end
	end
	local palabraNivel = plegar(rawget(_G, "LEVEL"))
	local nv = t:match("nivel (%d+)$") or t:match("level (%d+)$") or (palabraNivel ~= "" and t:match("^" .. palabraNivel .. " (%d+)$"))
	if nv and (t:match("^%a* ?%a* ?nivel %d+$") or t:match("^level %d+$") or (palabraNivel ~= "" and t:find(palabraNivel, 1, true) == 1)) then
		return { nivel = max(2, min(60, tonumber(nv))) }
	end
	local n, unidad = t:match("^(%d+)%s*(%a*)")
	local resto
	if n then
		resto = t:sub(#n + 1):gsub("^%s+", "")
	else
		resto, n = t:match("^(.-)%s*[x]?%s*(%d+)$")
		resto = resto or t
	end
	n = tonumber(n)
	-- «100 de oro», «100 oro», «100g», «100 gold», «50 de plata»
	local u = resto:gsub("^de ", "")
	if n and (u == "oro" or u == "g" or u == "gold" or u == "po" or u == "monedas de oro" or unidad == "g" and u == "g") then
		return { oro = n * 10000 }
	end
	if n and (u == "plata" or u == "silver" or u == "s") then return { oro = n * 100 } end
	if not n and (t == "oro" or t == "gold" or t == "dinero") then return { oro = 0 } end
	return { cantidad = n, consulta = resto ~= "" and resto or t }
end

-- Las cosas que Alfa sabe armar o dónde juntar (para buscar y sugerir).
local function candidatos()
	local t = Cs.Indice()
	local out, visto = {}, {}
	local function poner(id, por)
		if id and not visto[id] then
			visto[id] = true
			out[#out + 1] = { id = id, por = por }
		end
	end
	for id in pairs(t.recetas) do poner(id, "receta") end
	for _, l in pairs(t.recetas) do
		for _, r in ipairs(l) do for _, x in ipairs(r.reagents) do poner(x.item, "material") end end
	end
	local R = AR()
	local Dt = R and type(R.Datos) == "function" and llamar(R.Datos) or nil
	for _, gr in ipairs(Dt and Dt.grupos or {}) do
		if gr.item and (gr.tipo == "mineria" or gr.tipo == "hierbas") and type(gr.niveles) == "table" then poner(gr.item, "juntar") end
	end
	for id in pairs(D.TELA) do poner(id, "tela") end
	for id in pairs(D.ES_CUERO) do poner(id, "cuero") end
	return out
end
Cs.Candidatos = candidatos

local function nombresDe(id)
	return { M.NombreObjeto(id) }
end

-- -> { { id, nombre, como, puntos }, ... } (lo que Alfa sabe armar o juntar primero)
-- Qué tan bien dice un nombre lo que buscas (todas tus palabras deben estar). -> puntos | nil
local function puntaje(q, nombre)
	local ws = palabras(nombre)
	local p = 0
	for _, w in ipairs(q) do
		local esta = 0
		for _, x in ipairs(ws) do
			if x == w then esta = max(esta, 3)
			elseif #w >= 3 and x:sub(1, #w) == w then esta = max(esta, 2)
			elseif #w >= 4 and x:find(w, 1, true) then esta = max(esta, 1) end
		end
		if esta == 0 then return nil end
		p = p + esta
	end
	return p - #ws * 0.2 + (#ws == #q and 1 or 0)
end
Cs.Puntaje = puntaje

function Cs.Buscar(consulta, tope)
	tope = tope or 8
	local q = palabras(consulta)
	if #q == 0 then return {} end
	local out, visto = {}, {}
	for _, c in ipairs(candidatos()) do
		local mejor
		for _, nombre in ipairs(nombresDe(c.id)) do
			local p = puntaje(q, nombre)
			if p and (not mejor or p > mejor) then mejor = p end
		end
		if mejor then
			if c.por == "receta" then mejor = mejor + 0.5 end
			visto[c.id] = true
			out[#out + 1] = { id = c.id, nombre = M.NombreObjeto(c.id), por = c.por, puntos = mejor }
		end
	end
	-- Lo demás: cualquier objeto del catálogo de Alfa (Alfa_Datos_Objetos) cuyo
	-- nombre ya sabe el juego en tu idioma («Guíame» busca de dónde sale), con las
	-- mismas palabras y la misma regla; cuenta menos que lo que Alfa sabe armar.
	if #out < tope and not enCombate() then
		local Ofi = Of()
		local Dt = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
		local CI = rawget(_G, "C_Item")
		local nombreDe = type(CI) == "table" and CI.GetItemNameByID
		if Dt and Dt.CadaObjeto and type(nombreDe) == "function" then
			local extra = 0
			Dt.CadaObjeto(function(id)
				if not visto[id] then
					local ok, nombre = pcall(nombreDe, id)
					if ok and type(nombre) == "string" and not N.Secreto(nombre) and nombre ~= "" then
						local p = puntaje(q, nombre)
						if p then
							visto[id] = true
							out[#out + 1] = { id = id, nombre = nombre, por = "buscador", puntos = p - 1 }
							extra = extra + 1
							if extra >= 20 then return true end
						end
					end
				end
			end)
		end
	end
	table.sort(out, function(a, b)
		if a.puntos ~= b.puntos then return a.puntos > b.puntos end
		return a.id < b.id
	end)
	for i = #out, tope + 1, -1 do out[i] = nil end
	return out
end

---------------------------------------------------------------------------
-- Armar el plan
---------------------------------------------------------------------------

-- Cada paso: { tipo = "traer" | "juntar" | "fundir" | "fabricar" | "comprar" | "conseguir",
--   item, pedido (lo que pide quien lo usa), falta, meta (lo que debes tener en las bolsas al
--   terminar el paso), bolsas, banco, otros, quien, veces, hace, receta, como, nivel }
-- 1.5.9: un paso también puede ser { tipo = "oficio", linea, nivel, tienes }: lo que te falta subir para poder.
-- Las recetas, solo las que puedes hacer: con su oficio (o uno secundario, que aprende cualquiera).
-- -> receta | nil, { linea, nivel } si primero hay que subirla, la línea que no tienes
local SECUNDARIO = { [185] = true, [129] = true }
function Cs.RecetaMia(id)
	local r = Cs.Receta(id)
	if not r then return nil end
	local Mn = M.Maneras
	if not Mn then return r end
	local ok, por, pide = Mn.Puede(r)
	if ok then return r end
	if por == "nivel" then return r, { linea = r.linea, nivel = pide } end
	if SECUNDARIO[r.linea] then return r, { linea = r.linea, nivel = 1 } end
	return nil, nil, r.linea
end

-- Lo que tardas en llegar al servicio más cercano ("bank", "mailbox", "auction"). -> segundos | nil
local function viajeServicio(tipo)
	local Ce, Mn = M.Cerca, M.Maneras
	if not (Ce and Mn) or enCombate() then return nil end
	local p = llamar(Ce.Lugar, tipo)
	return type(p) == "table" and Mn.Viaje({ map = p.map, x = p.x, y = p.y }) or nil
end
Cs.ViajeServicio = viajeServicio

Cs.SEG_HACER = 4 -- segundos por cada vez que fundes o fabricas

-- (rapido: sin medir el viaje al banco o a la subasta; para pensar en segundo plano)
function Cs.Armar(id, cantidad, rapido)
	id = tonumber(id)
	if not id then return nil end
	cantidad = max(1, min(9999, floor(tonumber(cantidad) or 1)))
	local recetas, subir, ajena = {}, {}, {} -- item -> receta (o false) ; línea -> nivel ; item -> línea que no tienes
	local function recetaDe(x)
		if recetas[x] == nil then
			local r, sube, otra = Cs.RecetaMia(x)
			recetas[x], ajena[x] = r or false, otra
			if r and sube then recetas[r] = sube end
		end
		return recetas[x] or nil
	end
	local nivel = {}
	local function hondo(x, d, camino)
		if camino[x] or d > Cs.HONDO then return end
		if (nivel[x] or -1) < d then nivel[x] = d end
		local r = recetaDe(x)
		if not r then return end
		camino[x] = true
		for _, re in ipairs(r.reagents) do hondo(re.item, d + 1, camino) end
		camino[x] = nil
	end
	hondo(id, 0, {})
	local items = {}
	for x in pairs(nivel) do items[#items + 1] = x end
	table.sort(items, function(a, b) if nivel[a] ~= nivel[b] then return nivel[a] < nivel[b] end return a < b end)
	local demanda = { [id] = cantidad }
	local porItem = {}
	local Ofi = Of()
	for _, x in ipairs(items) do
		local n = demanda[x] or 0
		if n > 0 then
			local bolsas, banco = Cs.Tienes(x)
			local otros, quien = 0, {}
			if Ofi then otros, quien = Ofi.Otros(x) end
			local cubre = min(n, bolsas + banco + otros)
			local p = { item = x, pedido = n, bolsas = bolsas, banco = banco, otros = otros, quien = quien, falta = n - cubre, nivel = nivel[x] }
			if p.falta > 0 then
				local r = recetaDe(x)
				-- Una receta cuyo material ya se contó más arriba (un ciclo) no se abre.
				if r then
					for _, re in ipairs(r.reagents) do if (nivel[re.item] or 0) <= nivel[x] then r = nil break end end
				end
				if r then
					p.receta = r
					p.veces = ceil(p.falta / max(1, r.rinde or 1))
					p.hace = p.veces * max(1, r.rinde or 1)
					p.tipo = r.linea == 186 and "fundir" or "fabricar"
					local s = recetas[r]
					if s then subir[s.linea] = max(subir[s.linea] or 0, s.nivel) end
					for _, re in ipairs(r.reagents) do demanda[re.item] = (demanda[re.item] or 0) + p.veces * (re.count or 1) end
				else
					p.tipo, p.como, p.manera = Cs.Como(x, p.falta)
					p.ajena = ajena[x]
					local s = p.manera and p.manera.pide
					if s then subir[s.linea] = max(subir[s.linea] or 0, s.nivel) end
				end
			end
			p.precio = Cs.Precio(x)
			porItem[x] = p
		end
	end
	-- Los pasos. 1.5.9: primero lo que se trae, se junta o se compra (lo más cercano a ti primero);
	-- después lo que se hace con eso, de lo más hondo a la meta.
	local hojas, hechos, servicio = {}, {}, {}
	local function irA(tipo)
		if servicio[tipo] == nil then servicio[tipo] = not rapido and viajeServicio(tipo) or false end
		return servicio[tipo] or nil
	end
	for _, p in pairs(porItem) do
		local guardado = min(p.pedido, p.banco + p.otros)
		if guardado > 0 and p.bolsas < p.pedido then
			hojas[#hojas + 1] = { tipo = "traer", item = p.item, pedido = p.pedido, meta = min(p.pedido, p.bolsas + guardado), bolsas = p.bolsas,
				banco = p.banco, otros = p.otros, quien = p.quien, falta = 0, nivel = p.nivel, llegar = irA(p.banco > 0 and "bank" or "mailbox") }
		end
		if p.falta > 0 then
			p.meta = p.pedido
			if p.receta then
				hechos[#hechos + 1] = p
			else
				p.llegar = p.manera and (p.manera.viaje or (p.manera.clase == "subasta" and irA("auction"))) or nil
				hojas[#hojas + 1] = p
			end
		end
	end
	table.sort(hojas, function(a, b)
		local x, y = a.llegar or 86400, b.llegar or 86400
		if x ~= y then return x < y end
		if a.nivel ~= b.nivel then return a.nivel > b.nivel end
		if a.item ~= b.item then return a.item < b.item end
		return a.tipo == "traer" and b.tipo ~= "traer"
	end)
	table.sort(hechos, function(a, b)
		if a.nivel ~= b.nivel then return a.nivel > b.nivel end
		return a.item < b.item
	end)
	local pasos, tiempo = {}, 0
	for _, linea in ipairs(D.ORDEN) do
		local tienes = subir[linea] and Ofi and Ofi.Habilidad(linea) or nil
		if subir[linea] and (tienes or 0) < subir[linea] then
			pasos[#pasos + 1] = { tipo = "oficio", linea = linea, nivel = subir[linea], tienes = tienes or 0, falta = 0 }
			tiempo = nil
		end
	end
	local taller
	for _, p in ipairs(hojas) do
		pasos[#pasos + 1] = p
		local w = p.manera
		local t = (p.tipo == "traer" and p.llegar) or (w and w.total) or (w and w.clase == "subasta" and p.llegar) or nil
		tiempo = tiempo and t and tiempo + t or nil
	end
	for _, p in ipairs(hechos) do
		pasos[#pasos + 1] = p
		if tiempo then
			tiempo = tiempo + p.veces * Cs.SEG_HACER
			if p.tipo == "fundir" and not taller then
				taller = true
				local f = Cs.Taller("forja")
				tiempo = tiempo + (f and f.seg or 0)
			end
		end
	end
	local plan = { id = id, cantidad = cantidad, nombre = M.NombreObjeto(id), pasos = pasos, porItem = porItem, listo = #pasos == 0,
		primero = pasos[1], tiempo = #pasos > 0 and tiempo or nil }
	-- Lo que cuesta: los materiales que se compran o se juntan, al precio de la subasta.
	local costo, todo = 0, true
	for _, p in pairs(porItem) do
		if p.falta > 0 and not p.receta then
			-- 1.4.5: lo más barato entre el comerciante y la subasta.
			-- 1.4.7 (C27): el de comerciante sin precio visto ya no cuenta 0.
			local c = Cs.CostoMaterial(p.item, p.como == "vendedor")
			if c then costo = costo + c * p.falta
			else todo = false end
		end
	end
	plan.costo = todo and costo > 0 and costo or nil
	local top = porItem[id]
	plan.precioHecho = top and top.precio and top.falta > 0 and top.receta and top.precio * top.falta or nil
	return plan
end

-- «Juntar 40 × Mena de cobre», «Fundir 40 × Barra de cobre»...
local TITULO = {
	traer = "Sacar %d × %s de lo guardado", juntar = "Juntar %d × %s", fundir = "Fundir %d × %s",
	fabricar = "Hacer %d × %s", comprar = "Comprar %d × %s", conseguir = "Conseguir %d × %s",
}
function Cs.TituloPaso(tipo, n, nombre)
	return format(L[TITULO[tipo] or TITULO.conseguir], n, nombre)
end
local function tituloOficio(linea, nivel)
	local Ofi = Of()
	local nombre = Ofi and Ofi.Nombre(linea) or "?"
	if nivel <= 1 then return format(L["Aprender %s"], nombre) end
	return format(L["Subir %s a %d"], nombre, nivel)
end
Cs.TituloOficio = tituloOficio

-- Una o dos líneas de lo que dice cada paso (para la ventana).
function Cs.TextoPaso(p)
	local partes = {}
	if p.tipo == "oficio" then
		return p.tienes > 0 and format(L["Tienes %d: sin eso no puedes con lo que sigue."], p.tienes) or L["Aún no la aprendes: sin ella no puedes con lo que sigue."]
	end
	if p.tipo == "traer" then
		if p.banco > 0 then partes[#partes + 1] = format(L["Tienes %d en el banco."], min(p.banco, p.pedido)) end
		for i = 1, min(2, #(p.quien or {})) do
			partes[#partes + 1] = format(L["%s tiene %d (mándalo por correo)."], p.quien[i].nombre or "?", p.quien[i].n)
		end
		return concat(partes, " ")
	end
	if p.bolsas > 0 or p.banco > 0 or p.otros > 0 then
		partes[#partes + 1] = format(p.falta == 1 and L["Te falta %d de %d (lo que tienes ya está contado)."] or L["Te faltan %d de %d (lo que tienes ya está contado)."], p.falta, p.pedido)
	elseif p.falta == 1 then
		partes[#partes + 1] = L["Te falta uno."]
	else
		partes[#partes + 1] = format(L["Te faltan %d."], p.falta)
	end
	if p.tipo == "fundir" then
		-- 1.4.5 (plan 12): la forja más cercana. 1.5.9: de las que ya usaste o de las de los pueblos de tu bando.
		local f = Cs.Taller("forja")
		if f then
			partes[#partes + 1] = format(L["%s en una forja: la más cercana está en %s."],
				M.Plural(p.veces, L["%d vez"], L["%d veces"]), Cs.TextoLugar(f))
		else
			partes[#partes + 1] = format(L["%s en una forja (casi siempre junto al instructor de Minería)."],
				M.Plural(p.veces, L["%d vez"], L["%d veces"]))
		end
	elseif p.tipo == "fabricar" then
		local Ofi = Of()
		local oficio = p.receta.linea and Ofi and Ofi.Nombre(p.receta.linea) or L["su oficio"]
		partes[#partes + 1] = format(L["Con %s, %s."], oficio, M.Plural(p.veces, L["%d vez"], L["%d veces"]))
		if p.receta.rinde and p.receta.rinde > 1 then partes[#partes + 1] = format(L["Cada una da %s."], N.Numero(p.receta.rinde)) end
		if p.receta.linea and p.receta.fuente ~= "fundir" and not p.receta.sabe and Ofi and not Ofi.Habilidad(p.receta.linea) then
			partes[#partes + 1] = format(L["Te falta %s: un instructor te lo enseña."], oficio)
		end
		-- 1.4.5 (plan 14): de dónde salió la receta si no es tuya.
		if p.receta.fuente == "manada" then
			partes[#partes + 1] = p.receta.quien and format(L["Lo que lleva te lo dijo %s, de tu manada."], p.receta.quien) or L["Lo que lleva te lo dijo tu manada."]
		end
		if p.receta.linea == 164 then
			local y = Cs.Taller("yunque")
			partes[#partes + 1] = y and format(L["Necesitas un yunque: el más cercano está en %s."], Cs.TextoLugar(y))
				or L["Necesitas un yunque (junto al instructor de Herrería)."]
		end
		if p.receta.linea == 185 then partes[#partes + 1] = L["Necesitas un fuego: una fogata o el de una posada."] end
	elseif p.manera then
		-- 1.5.9: quién, dónde, a cuánto y en cuánto tiempo (Maneras.lua: lo mismo que hace la flecha).
		local w = p.manera
		if p.ajena then
			local Ofi = Of()
			partes[#partes + 1] = format(L["Se hace con %s, y no la tienes."], Ofi and Ofi.Nombre(p.ajena) or "?")
		end
		partes[#partes + 1] = M.Maneras.Texto(w, p.falta)
		if w.clase == "nodos" then
			local _, _, tuyo, porHora = Cs.Ritmo(Cs.TipoNodo(p.item), p.item)
			if tuyo and porHora then partes[#partes + 1] = format(L["(Con tu ritmo: %s nodos por hora.)"], N.Numero(porHora)) end
			if w.parte and w.parte < 0.2 then
				partes[#partes + 1] = format(L["Sale poco: de cada %d nodos de la zona, más o menos uno es de los suyos."], max(2, floor(1 / max(0.001, w.parte) + 0.5)))
			end
		end
	elseif p.como == "recoleccion" then
		-- Dónde, desde la zona en que estás: las dos primeras opciones (todas en «¿Dónde?»).
		local ops = Cs.Donde(p.item)
		for i = 1, min(2, #ops) do partes[#partes + 1] = "\n• " .. format(L["%s: %s"], ops[i].titulo, ops[i].texto) end
		if #ops > 0 then partes[#partes + 1] = "\n" end
		-- 1.4.5 (plan 13): con tu ritmo de verdad (nodos por hora de tus sesiones, por tipo).
		local seg, por, tuyo, porHora = Cs.Ritmo(Cs.TipoNodo(p.item), p.item)
		local nodos = ceil(p.falta / por)
		local total = nodos * seg
		-- 1.5.5 (PL8): por lo que de verdad da ESE objeto en la zona (un loto negro no sale
		-- de cada hierba que encuentras): sus nodos, su % y lo que tardas en dar con ellos.
		local ro = Cs.RitmoObjeto(p.item, ops[1] and ops[1].zona or nil)
		if ro then
			nodos = max(1, ceil(p.falta / max(0.01, ro.porNodo or 1) - 0.001))
			total = p.falta * ro.seg
			porHora = ro.nodosHora and floor(ro.nodosHora + 0.5) or porHora
		end
		local dura = N.Duracion and N.Duracion(total, true) or (ceil(total / 60) .. " min")
		if tuyo and porHora then
			partes[#partes + 1] = format(L["Unos %s nodos (≈ %s a tu ritmo: %s nodos por hora)."], N.Numero(nodos), dura, N.Numero(porHora))
		else
			partes[#partes + 1] = format(L["Unos %s nodos (≈ %s)."], N.Numero(nodos), dura)
		end
		if ro and ro.parte and ro.parte < 0.2 then
			partes[#partes + 1] = format(L["Sale poco: de cada %d nodos de la zona, más o menos uno es de los suyos."], max(2, floor(1 / max(0.001, ro.parte) + 0.5)))
		end
		-- 1.4.3 (revisión): una cuenta de más de 8 h se dice como lo que es.
		if total > Cs.TOPE_MIN * 60 then
			partes[#partes + 1] = p.precio and L["Es muchísimo para juntarlo: comprarlo te sale mejor."] or L["Es muchísimo para juntarlo de una vez: pártelo en varios días."]
		end
	elseif p.como == "pesca" then
		-- 1.5.5 (PL3): dónde se pesca y si tu Pesca llega
		local pe = Cs.Pesca(p.item)
		local Ofi = Of()
		local t = pe and Ofi and Ofi.TextoPesca(pe)
		if t then partes[#partes + 1] = (t:gsub("^%l", string.upper)) .. "." end
		if pe and not pe.solo then partes[#partes + 1] = L["También sale de botín: «Guíame» te lleva a quien lo suelta."] end
	elseif p.como == "tela" then
		partes[#partes + 1] = Cs.TextoTela(p.item)
	elseif p.como == "cuero" then
		partes[#partes + 1] = L["Se desuella de bestias (Desuello)."]
	elseif p.como == "vendedor" then
		local _, quien = Cs.PrecioComerciante(p.item)
		local v = not quien and Cs.Vendedor(p.item)
		if quien then partes[#partes + 1] = format(L["Lo vende %s."], quien)
		elseif v and v.npcName then partes[#partes + 1] = format(L["Lo vende %s (%s)."], v.npcName, nombreZona(v.map))
		else partes[#partes + 1] = L["Lo venden los comerciantes."] end
	elseif p.como == "botin" then
		partes[#partes + 1] = L["Sale de botín o en la subasta: «Guíame» busca de dónde."]
		-- 1.4.5 (plan 14): dicho claro, sin inventar.
		partes[#partes + 1] = L["Si se fabrica, Alfa aún no sabe qué lleva: abre ese oficio una vez (con cualquiera de tus personajes) o pregúntale a tu manada."]
	end
	local cmp = Cs.Comparar(p)
	if cmp then partes[#partes + 1] = cmp end
	return (concat(partes, " "):gsub(" ?\n ?", "\n"))
end

-- 1.4.5 (plan 11): comprar al comerciante contra la subasta (contra juntar
-- ya lo dice el paso con su tiempo). -> texto | nil
function Cs.Comparar(p)
	local falta = p.falta or 0
	if falta <= 0 then return nil end
	-- (1.5.9: el que solo tiene uno o dos a la vez no es a quien comprarle diez)
	local com = not (p.manera and p.manera.porQue) and Cs.PrecioComerciante(p.item) or nil
	local sub = p.precio
	local partes = {}
	if com then
		partes[#partes + 1] = falta == 1 and format(L["Con el comerciante: ≈ %s."], N.DineroTexto(com, true))
			or format(L["Con el comerciante: ≈ %s c/u (%s por los %d)."], N.DineroTexto(com, true), N.DineroTexto(com * falta, true), falta)
	end
	if sub then
		partes[#partes + 1] = falta == 1 and format(L["En la subasta: ≈ %s."], N.DineroTexto(sub, true))
			or format(L["En la subasta: ≈ %s c/u (%s por los %d)."], N.DineroTexto(sub, true), N.DineroTexto(sub * falta, true), falta)
	end
	if com and sub then
		if com < sub then partes[#partes + 1] = L["Comprarlo al comerciante te sale más barato."]
		elseif sub < com then partes[#partes + 1] = L["En la subasta te sale más barato."] end
	end
	if #partes == 0 then return nil end
	return concat(partes, " ")
end

-- De qué nodo sale (para tu ritmo por tipo). -> "mineria" | "hierbas" | nil
function Cs.TipoNodo(item)
	local R = AR()
	return R and type(R.TipoDe) == "function" and llamar(R.TipoDe, item) or nil
end

-- 1.4.5 (plan 12): la forja o el yunque más cercano de los que ya usaste (Comercio). -> lugar | nil
function Cs.Forja(tipo)
	local Co = rawget(_G, "AlfaComercio")
	if not (type(Co) == "table" and type(Co.ForjaCercana) == "function") then return nil end
	local f = llamar(Co.ForjaCercana, tipo)
	return type(f) == "table" and f.mapa and f or nil
end

-- 1.5.9: la más cercana entre las que ya usaste y las de los pueblos de tu bando (Maneras.Taller).
-- -> { mapa, x, y, seg?, distancia?, nombre? } | nil
function Cs.Taller(tipo)
	local usada = Cs.Forja(tipo)
	local Mn = M.Maneras
	local mia = Mn and llamar(Mn.Taller, tipo)
	if not (usada and mia) then return usada or mia or nil end
	local seg = Mn.Viaje({ map = usada.mapa, x = usada.x, y = usada.y })
	if seg and mia.seg and mia.seg < seg then return mia end
	return usada
end

-- «Orgrimmar, a 1 min»
function Cs.TextoLugar(f)
	local Mn = M.Maneras
	local t = nombreZona(f.mapa)
	local seg = Mn and Mn.Tiempo(f.seg or Mn.Viaje({ map = f.mapa, x = f.x, y = f.y }))
	return seg and format(L["%s, %s"], t, seg) or t
end

-- Tu ritmo al juntar: segundos por nodo, objetos por nodo, si es tuyo, nodos por hora.
-- 1.4.5 (plan 13): con `tipo`, el de ese tipo de nodo si ya hay bastante medido.
-- 1.5.5 (equipo E): con `item`, los objetos por nodo de ese objeto (AlfaRecoleccion.Ritmo(tipo, item)).
function Cs.Ritmo(tipo, item)
	local R = AR()
	local seg, por, _, porHora = nil, nil, nil, nil
	if R and type(R.Ritmo) == "function" then seg, por, _, porHora = llamar(R.Ritmo, tipo, item) end
	return seg or Cs.SEG_NODO, por or Cs.POR_NODO, seg ~= nil, porHora or (seg and floor(3600 / max(1, seg) + 0.5)) or nil
end

---------------------------------------------------------------------------
-- Del plan a Mis planes
---------------------------------------------------------------------------

-- 1.5.5 (PL18, equipo H1): lo ya fundido (o hecho) cuenta como su material. «Juntar 40 menas»
-- → «Fundir 40 barras»: si fundes a medias, las menas en tus bolsas bajan y la meta de juntar
-- pedía las 40 otra vez (juntabas de más). Ahora la meta lleva `equivale = { [barra] = 1 }`
-- (cuántos de su material vale cada uno, por la receta: reactivos ÷ lo que rinde; en cadena,
-- multiplicado: una barra de bronce vale media de cobre) y `base = { [barra] = n }` (las
-- que ya tenías: esas no salieron de lo que juntas). Planes.lua las cuenta (Pl.Estado).
-- -> { [item] = { [hecho] = cuántos vale } } de los materiales del plan
local function equivalencias(plan)
	local directo = {} -- material -> { [lo que se hace con él] = cuántos lleva cada uno }
	for x, p in pairs(plan and plan.porItem or {}) do
		local r = p.receta
		if r and (p.veces or 0) > 0 then
			local rinde = max(1, r.rinde or 1)
			for _, re in ipairs(r.reagents or {}) do
				local d = directo[re.item]
				if not d then d = {} directo[re.item] = d end
				d[x] = (d[x] or 0) + (re.count or 1) / rinde
			end
		end
	end
	local out = {}
	local function subir(material, x, f, hondo)
		if hondo > Cs.HONDO then return end
		for y, g in pairs(directo[x] or {}) do
			if y ~= material then
				local e = out[material]
				if not e then e = {} out[material] = e end
				e[y] = (e[y] or 0) + f * g
				subir(material, y, f * g, hondo + 1)
			end
		end
	end
	for material in pairs(directo) do subir(material, material, 1, 0) end
	return out
end
Cs.Equivalencias = equivalencias

function Cs.Metas(plan)
	local out = {}
	local eq = equivalencias(plan)
	for _, p in ipairs(plan and plan.pasos or {}) do
		local oficio = p.tipo == "oficio"
		local m = oficio and { tipo = "prof", linea = p.linea, nivel = p.nivel }
			or { tipo = "objeto", item = p.item, cantidad = p.meta, paso = p.tipo, veces = p.veces, como = p.como,
				oficio = p.receta and p.receta.linea or nil, receta = p.receta and p.receta.spell or nil, nombre = M.NombreConocido(p.item) }
		local e = not oficio and eq[p.item]
		if e and next(e) then
			m.equivale, m.base = {}, {}
			for y, f in pairs(e) do
				m.equivale[y] = f
				-- (lo que ya tenías de eso al armar el plan: bolsas, banco y otros personajes)
				local py = plan.porItem[y]
				m.base[y] = py and max(0, (py.pedido or 0) - (py.falta or 0)) or 0
			end
		end
		out[#out + 1] = m
	end
	return out
end

function Cs.NombrePlan(plan) return format(L["Conseguir %d × %s"], plan.cantidad, plan.nombre) end

function Cs.Seguir(plan)
	local Pl = M.Planes
	if not (Pl and plan and #plan.pasos > 0) then return nil end
	-- 1.4.8 (C30): el plan guarda el id; su nombre sale al pintar (Pl.NombrePlan).
	local pl = Pl.Nuevo(Cs.NombrePlan(plan), Cs.Metas(plan), "conseguir", { item = plan.id, cantidad = plan.cantidad })
	if pl and #pl.metas > 0 then Pl.Seguir(pl.id) end
	return pl
end

-- A tu plan activo (o a uno nuevo con su nombre).
function Cs.Agregar(plan)
	local Pl = M.Planes
	if not (Pl and plan and #plan.pasos > 0) then return nil end
	local pl = Pl.Activo()
	if not pl then return Cs.Seguir(plan) end
	for _, m in ipairs(Cs.Metas(plan)) do Pl.AgregarMeta(pl.id, m) end
	M.Aviso(L["Agregado a tu plan"], format(L["%s, en %s."], Cs.NombrePlan(plan), pl.nombre), { icono = "ic-lista" })
	return pl
end

---------------------------------------------------------------------------
-- Llévame: lo que acerca a cada paso (desde la ventana o desde el plan)
---------------------------------------------------------------------------

local function flecha(mapa, x, y, nombre, f)
	local Nav = N.Viaje
	if not (type(Nav) == "table" and type(Nav.Destino) == "function") then return false end
	local t = llamar(Nav.Destino, mapa, x, y, nombre, f)
	if t and type(Nav.Empezar) == "function" then llamar(Nav.Empezar, t, nombre, L["Mi plan"]) end
	return t ~= nil
end

Cs.Flecha = flecha

local function cerca(tipo, linea)
	local Ce = M.Cerca
	return Ce and Ce.Ir(tipo, linea) or false
end

-- 1.5.9: a la forja o al yunque más cercano.
local function alTaller(tipo, nombre)
	local f = Cs.Taller(tipo)
	if f and flecha(f.mapa, f.x, f.y, f.nombre or nombre) then
		M.Empezar()
		return true
	end
	return false
end

-- Juntar en la zona elegida (Recolección arma la ruta y la flecha va).
function Cs.LlevarA(item, zona, cuenta)
	local R = AR()
	if not (R and type(R.Llevar) == "function") then return false end
	local ok = llamar(R.Llevar, item, { zona = zona, cuenta = cuenta })
	if ok then M.Empezar() end
	return ok and true or false
end

-- p: un paso de Cs.Armar o una meta de Planes (item, paso, oficio, cantidad).
-- boton: el botón que lo pidió (para el menú de lugares).
function Cs.Ir(p, boton)
	if enCombate() then
		M.TrasPelea(L["Mi plan"], "conseguirIr", function() Cs.Ir(p, boton) end, "llevo")
		return false
	end
	if p.tipo == "oficio" then return M.Planes.Ir({ tipo = "prof", linea = p.linea, nivel = p.nivel }) end
	-- 1.5.9: un objeto suelto (sin paso): el primer paso de su plan (las menas antes que la barra...).
	if p.tipo == "objeto" and not p.paso then return Cs.IrObjeto(p, boton) end
	local tipo = p.tipo == "objeto" and p.paso or p.tipo
	local item = p.item
	local falta = p.falta or p.cantidad
	-- (1.5.5, PL18: una meta de Mis planes: lo que de verdad falta, con lo ya fundido o hecho)
	if p.tipo == "objeto" and M.Planes and M.Planes.Falta then
		local f = M.Planes.Falta(p)
		if f and f > 0 then falta = f end
	end
	-- (1.5.9: en una meta guardada `receta` es el número del hechizo; antes «Cómo hacerlo» daba error)
	local oficio = type(p.receta) == "table" and p.receta.linea or p.oficio
	if tipo == "traer" then
		local _, banco = Cs.Tienes(item)
		return cerca(banco > 0 and "bank" or "mailbox")
	elseif tipo == "fundir" then
		-- 1.4.5 (plan 12): a la forja más cercana; si no se sabe de ninguna, al
		-- instructor de Minería (casi siempre hay una al lado).
		return alTaller("forja", L["Forja"]) or cerca("trainer", 186)
	elseif tipo == "fabricar" then
		if oficio == 164 then
			return alTaller("yunque", L["Yunque"]) or cerca("trainer", 164)
		end
		if oficio == 185 then return cerca("innkeeper") end
		local Ofi = Of()
		if oficio and Ofi and not Ofi.Habilidad(oficio) then return cerca("trainer", oficio) end
		M.Aviso(Cs.TituloPaso("fabricar", p.veces or falta or 1, M.NombreObjeto(item)), L["Abre tu oficio y hazlo: lo vas a ver avanzar aquí solo."], { icono = "ic-oficios" })
		return true
	end
	-- 1.5.9: al mismo lugar que dice el plan, medido desde donde estás ahora (Maneras.lua).
	local w = M.Maneras and M.Maneras.De(item, falta)
	if w then return M.Maneras.Ir(w, item, falta, boton) end
	local como = p.como or select(2, Cs.Como(item))
	if como == "recoleccion" then
		local ops = Cs.Donde(item)
		local K = M.K
		if #ops > 1 and boton and K and K.Menu then
			local items = {}
			for i, o in ipairs(ops) do items[i] = { valor = i, icono = o.icono, texto = o.titulo .. ": " .. o.texto } end
			K.Menu(boton, items, nil, function(i)
				local o = ops[i]
				if o then Cs.LlevarA(item, o.zona, falta) end
			end, 420)
			return true
		end
		return Cs.LlevarA(item, ops[1] and ops[1].zona or nil, falta)
	elseif como == "vendedor" then
		-- 1.4.5 (plan 11): el comerciante donde ya lo compraste (Comercio vio dónde estaba).
		local _, quien, pos = Cs.PrecioComerciante(item)
		if type(pos) == "table" and pos.mapa and flecha(pos.mapa, pos.x, pos.y, quien or M.NombreObjeto(item)) then
			M.Empezar()
			return true
		end
		local v = Cs.Vendedor(item)
		if v and flecha(v.map, v.x, v.y, v.npcName or M.NombreObjeto(item), v.f) then
			M.Empezar()
			return true
		end
		return cerca("vendor")
	elseif como == "subasta" then
		return cerca("auction")
	elseif como == "pesca" then
		-- 1.5.5 (PL3): dónde pescarlo (aún sin flecha a un banco de pesca: los datos dan el área);
		-- si también lo suelta alguien, la guía hacia quien lo suelta.
		local pe = Cs.Pesca(item)
		if pe and not pe.solo and M.Guias.GuiarObjeto and llamar(M.Guias.GuiarObjeto, item, falta) then
			M.Empezar()
			return true
		end
		local Ofi = Of()
		-- el banco de peces más cercano donde tu Pesca alcanza (AlfaDatos.DondePescar)
		local AD = Ofi and Ofi.DatosAlfa and Ofi.DatosAlfa()
		local donde = AD and AD.DondePescar and llamar(AD.DondePescar, item, { pesca = pe and pe.mi or nil })
		for _, e in ipairs(type(donde) == "table" and donde or {}) do
			local p = e.lugar
			if e.puedes and p and p.map and p.x and flecha(p.map, p.x, p.y, M.NombreObjeto(item)) then
				M.Empezar()
				return true
			end
		end
		local t = pe and Ofi and Ofi.TextoPesca(pe)
		if t then
			M.Aviso(M.NombreObjeto(item), (t:gsub("^%l", string.upper)) .. ".", { icono = "ic-pesca" })
			return true
		end
	end
	-- Lo demás (tela, cuero, botín): la guía hacia ese objeto (de dónde sale, datos de Alfa).
	if not (InCombatLockdown and InCombatLockdown()) and M.Guias.GuiarObjeto then
		local gid = llamar(M.Guias.GuiarObjeto, item, falta)
		if gid then
			M.Empezar()
			return true
		end
	end
	M.Aviso(M.NombreObjeto(item), L["No hay un camino que Alfa pueda guiar para esto."], { icono = "ic-aviso", tono = "aviso" })
	return false
end

-- 1.5.9: un objeto suelto de tu plan: el primer paso de lo que hace falta para tenerlo.
function Cs.IrObjeto(m, boton)
	local plan = Cs.Armar(m.item, m.cantidad)
	local p = plan and plan.primero
	if not p then
		M.Aviso(M.NombreObjeto(m.item), L["Ya lo tienes: no hace falta ir por él."], { icono = "ic-exito", pedido = true })
		return true
	end
	return Cs.Ir(p, boton)
end

---------------------------------------------------------------------------
-- 1.5.9: dónde toca lo de ahora, corto («Costasur, a 3 min»), para el rastreador, Inicio y la lista de
-- planes. Pensarlo mide varios viajes: se hace una vez (pensar = true, fuera de combate) y lo demás lee
-- lo último que se supo.
--   Cs.DondeMeta(meta, pensar) -> texto | nil
--   Cs.PensarMeta(meta)           lo piensa solo, en un momento libre, y repinta
---------------------------------------------------------------------------
local sabido = {} -- uid -> { t, mapa, texto }
Cs.CACHE_META = 60

local function dondePaso(p)
	if not p then return nil end
	if p.tipo == "fundir" or (p.tipo == "fabricar" and p.receta and p.receta.linea == 164) then
		local f = Cs.Taller(p.tipo == "fundir" and "forja" or "yunque")
		return f and Cs.TextoLugar(f) or nil
	end
	if p.manera then
		return M.Maneras.Donde(p.manera) or (p.manera.clase == "nada" and L["no sé de dónde sale"]) or (p.manera.clase == "subasta" and L["en la subasta"]) or nil
	end
	return nil
end

local function conLugar(m) return type(m) == "table" and m.uid ~= nil and not m.jefe and (m.tipo == "objeto" or (m.tipo == "lugar" and M.Planes ~= nil)) end

function Cs.DondeMeta(m, pensar)
	if not conLugar(m) then return nil end
	local s = sabido[m.uid]
	local mapa = mapaAqui()
	if s and (not pensar or (s.mapa == mapa and ahora() - s.t < Cs.CACHE_META)) then return s.mapa == mapa and s.texto or nil end
	if not pensar or enCombate() then return nil end
	local texto
	local falta = m.tipo == "objeto" and (M.Planes and M.Planes.Falta(m) or m.cantidad) or 0
	if m.tipo == "lugar" then
		local map, x, y = M.Planes.Destino(m)
		local Mn = M.Maneras
		local seg = map and x and Mn and Mn.Viaje({ map = map, x = x, y = y })
		texto = seg and format(L["%s, %s"], nombreZona(map), Mn.Tiempo(seg)) or nil
	elseif falta > 0 then
		if not m.paso then
			local plan = Cs.Armar(m.item, m.cantidad, true)
			local p = plan and plan.primero
			texto = dondePaso(p)
			-- (lo primero no es el objeto mismo: se dice qué)
			if texto and p.item and p.item ~= m.item then texto = format(L["%s: %s"], M.NombreObjeto(p.item), texto) end
		elseif m.paso == "fundir" or m.paso == "fabricar" then
			texto = dondePaso({ tipo = m.paso, receta = { linea = m.oficio } })
		elseif m.paso ~= "traer" and M.Maneras then
			texto = dondePaso({ tipo = m.paso, manera = M.Maneras.De(m.item, falta) })
		end
	end
	sabido[m.uid] = { t = ahora(), mapa = mapa, texto = texto }
	return texto
end

function Cs.PensarMeta(m)
	if not conLugar(m) or enCombate() then return end
	local s = sabido[m.uid]
	if s and s.mapa == mapaAqui() and ahora() - s.t < Cs.CACHE_META then return end
	N.UnaSiNo("rutas.planes.donde", 2, function()
		if enCombate() or (N.Entrando and N.Entrando()) then return end
		local antes = sabido[m.uid] and sabido[m.uid].texto
		local ok, texto = N.Intentar("rutas.planes.donde", Cs.DondeMeta, m, true)
		if ok and texto ~= antes then M.Avisar("PLAN_AVANCE") end
	end)
end

-- El texto del botón de cada paso.
local IR = { traer = "Al banco o al buzón", fundir = "A la forja", juntar = "¿Dónde?", comprar = "Llévame", conseguir = "Guíame" }
-- (1.5.5: item, para lo que se pesca: «Guíame» si también lo suelta alguien)
function Cs.TextoIr(tipo, como, oficio, item, w)
	if tipo == "oficio" then return L["Cómo subirla"] end
	if w then -- 1.5.9: lo que de verdad hace el botón (Maneras.Ir)
		local c = w.clase
		if c == "nada" then return L["Ver de dónde sale"] end
		if c == "mision" then return L["A su misión"] end
		if c == "subasta" then return L["A la subasta"] end
		if c == "pesca" and not w.lugar then return L["¿Dónde?"] end
		if c == "nodos" and #(w.ops or {}) > 1 then return L["¿Dónde?"] end
		return L["Llévame"]
	end
	if tipo == "fabricar" then
		if oficio == 164 then return L["Al yunque"] end
		if oficio == 185 then return L["A un fuego"] end
		return L["Cómo hacerlo"]
	end
	if tipo == "juntar" and como == "pesca" then
		local pe = item and Cs.Pesca(item)
		return (pe and not pe.solo) and L["Guíame"] or L["¿Dónde?"]
	end
	if tipo == "juntar" and como ~= "recoleccion" then return L["Guíame"] end
	if tipo == "comprar" and como == "subasta" then return L["A la subasta"] end
	return L[IR[tipo] or "Guíame"]
end

---------------------------------------------------------------------------
-- Sugerencias: lo que más vale para ti
---------------------------------------------------------------------------

-- La barra que sale de un mineral (al revés de D.FUNDIR).
local function barraDe(mena)
	for bar, m in pairs(D.FUNDIR) do if m == mena and not D.ALEACION[bar] then return bar end end
	return nil
end

function Cs.Sugerencias(tope)
	local out, visto = {}, {}
	local function poner(id, n, por)
		if not id or visto[id] then return end
		visto[id] = true
		local p = Cs.Precio(id)
		out[#out + 1] = { id = id, cantidad = n, nombre = M.NombreObjeto(id), precio = p, por = por, valor = (p or Cs.Venta(id) or 0) * n }
	end
	local R = AR()
	-- Lo que juntas con tu Minería y tu Herboristería (y su barra).
	for _, tipo in ipairs({ "mineria", "hierbas" }) do
		local lista = R and type(R.LoQueJuntas) == "function" and llamar(R.LoQueJuntas, tipo) or nil
		for _, x in ipairs(type(lista) == "table" and lista or {}) do
			local bar = tipo == "mineria" and barraDe(x.item)
			if bar then poner(bar, 20, "mineria") end
			poner(x.item, 20, tipo)
		end
	end
	-- Lo que sabes hacer (Comercio leyó tu oficio).
	local t = Cs.Indice()
	for item, l in pairs(t.recetas) do
		for _, r in ipairs(l) do
			if r.sabe and r.fuente == "juego" then poner(item, 10, "receta") break end
		end
	end
	-- La tela de tu nivel.
	local C = Cp()
	local info = C and llamar(C.Jugador) or {}
	local nv = tonumber(info.level) or 1
	for id, r in pairs(D.TELA) do
		if nv >= r[1] - 2 and nv <= r[2] + 5 then poner(id, 20, "tela") end
	end
	table.sort(out, function(a, b)
		if a.valor ~= b.valor then return a.valor > b.valor end
		return a.id < b.id
	end)
	for i = #out, (tope or 6) + 1, -1 do out[i] = nil end
	return out
end

---------------------------------------------------------------------------
-- «Quiero 100 de oro»: lo que más oro deja para tu personaje
---------------------------------------------------------------------------

local function dinero() return M.num(GetMoney and N.Leer(GetMoney()), 0) end
Cs.Dinero = dinero

local function minutos(seg) return max(1, ceil(seg / 60)) end

---------------------------------------------------------------------------
-- 1.4.9 (R22): cazar para vender. Lo que sueltan los enemigos sale de lo que
-- Alfa aprendió de tus botines (N.Aprende: cuántas veces abriste a cada uno y
-- qué soltó; nada de webs); su nivel, cuántos hay y cada cuánto vuelven, de los
-- datos propios (AD.Info, AD.Lugares). Valor esperado por enemigo (lo mejor
-- entre la subasta, ya sin comisión, y el comerciante) × los que caben en una
-- hora: pelea más caminar al siguiente según cuántos hay en su zona, topado por
-- lo que tardan en volver. Solo los de tu continente, ni grises ni élites.
---------------------------------------------------------------------------
Cs.CAZA_MIN = 8       -- botines abiertos para fiarse del promedio
Cs.CAZA_PELEA = 25    -- segundos por enemigo: la pelea y un respiro
Cs.CAZA_TOPE = 400    -- enemigos distintos que se miran como mucho
Cs.CAZA_ARRIBA = 2    -- niveles por encima del tuyo que aún se proponen

-- 1.7.0 (E1): la cuenta única de Comercio (subasta neta si gana por un 10 %;
-- si no, el comerciante); sin Comercio o sin el objeto en el juego, lo que
-- paga el comerciante según los datos. -> cobre c/u, esDeSubasta
local function valorDe(item)
	local C = rawget(_G, "AlfaComercio")
	local val = type(C) == "table" and type(C.Valor) == "function" and llamar(C.Valor, item) or nil
	if type(val) == "table" and val.donde == "subasta" then return val.neto, true end
	local v = Cs.Venta(item)
	if not v then -- (el juego aún no trae el objeto: lo que paga el comerciante, de los datos)
		local AD = M.Datos()
		local oi = AD and AD.ObjetoInfo and AD.ObjetoInfo(item)
		v = oi and tonumber(oi.venta) and oi.venta > 0 and oi.venta or nil
	end
	return v or 0, false
end
Cs.ValorDe = valorDe

local function nivelJugador()
	local n = UnitLevel and N.LeerNumero and N.LeerNumero(UnitLevel("player")) or nil
	return type(n) == "number" and n > 0 and n or nil
end

-- 1.5.5 (NAV11): de un enemigo al siguiente, a pie (se caza a pie) y a tu paso: la cuenta
-- de N.Viaje (V.Segundos). Antes, yardas / 7.
local A_PIE_CAZA = { estado = "pie" }
local function entreUnoYOtro(yd)
	local V = N.Viaje
	local ok, s = false, nil
	if type(V) == "table" and type(V.Segundos) == "function" then ok, s = pcall(V.Segundos, yd, A_PIE_CAZA) end
	return (ok and type(s) == "number" and s > 0) and s or yd / 7
end

-- Un enemigo: -> { valor, porHora, porPrecio, map, x, y, cuantos, rango } | nil
local function cazaDe(npc, b, AD, nivel, gris, yc)
	local info = AD.Info(npc)
	if not info or (info.rango or 0) ~= 0 then return nil end
	local lo, hi = info.nivelMin or 0, info.nivelMax or 0
	if hi <= gris or lo > nivel + Cs.CAZA_ARRIBA or lo <= 0 then return nil end
	local valor, deSubasta = 0, 0
	for item, n in pairs(b) do
		if type(item) == "number" and type(n) == "number" then
			local v, sub = valorDe(item)
			local parte = v * n / b.k
			valor = valor + parte
			if sub then deSubasta = deSubasta + parte end
		end
	end
	if valor < 1 then return nil end
	-- Dónde hay más (su mapa con más puntos) y qué tan juntos están.
	local porMapa, mejor = {}, nil
	for _, l in ipairs(AD.Lugares(npc) or {}) do
		if l.c == yc and l.map then
			local m = porMapa[l.map]
			if not m then
				m = { map = l.map, n = 0, x1 = l.wx, x2 = l.wx, y1 = l.wy, y2 = l.wy, puntos = {} }
				porMapa[l.map] = m
			end
			m.n = m.n + 1
			m.puntos[#m.puntos + 1] = l
			if l.wx < m.x1 then m.x1 = l.wx elseif l.wx > m.x2 then m.x2 = l.wx end
			if l.wy < m.y1 then m.y1 = l.wy elseif l.wy > m.y2 then m.y2 = l.wy end
			if not mejor or m.n > mejor.n then mejor = m end
		end
	end
	if not mejor or mejor.n < 3 then return nil end
	local area = (mejor.x2 - mejor.x1 + 40) * (mejor.y2 - mejor.y1 + 40)
	local espacio = min(200, max(15, math.sqrt(area / mejor.n)))
	-- (1.5.5, NAV11: de uno a otro, a pie y a tu paso: la cuenta de N.Viaje; antes / 7)
	local porHora = 3600 / (Cs.CAZA_PELEA + entreUnoYOtro(espacio))
	local vuelven = 3600 * mejor.n / max(60, info.reaparece and info.reaparece > 0 and info.reaparece or 300)
	porHora = min(porHora, vuelven)
	-- El punto del medio (el que queda más cerca del centro de todos).
	local cx, cy = (mejor.x1 + mejor.x2) / 2, (mejor.y1 + mejor.y2) / 2
	local centro, dc
	for _, l in ipairs(mejor.puntos) do
		local d = (l.wx - cx) ^ 2 + (l.wy - cy) ^ 2
		if not dc or d < dc then centro, dc = l, d end
	end
	return { npc = npc, valor = valor, porHora = porHora, porPrecio = deSubasta * 2 > valor, map = mejor.map,
		x = centro.x, y = centro.y, punto = centro, cuantos = mejor.n, rango = lo == hi and tostring(lo) or (lo .. "–" .. hi) }
end

-- falta: cobre. -> { n, valor, minutos, porPrecio, zona, map, x, y, cuantos, rango, npc } | nil
function Cs.Cazar(falta)
	falta = tonumber(falta) or 0
	if falta <= 0 or enCombate() then return nil end
	local Ap = N.Aprende
	local AD = M.Datos()
	if not (Ap and type(Ap.Datos) == "function" and AD and AD.Info and AD.Lugares) then return nil end
	local aqui = M.Aqui()
	local nivel = nivelJugador()
	local Cl = Cp()
	if not (aqui and nivel and Cl and Cl.MapaAMundo) then return nil end
	local okM, yc = pcall(Cl.MapaAMundo, aqui.map, aqui.x, aqui.y)
	if not (okM and yc) then return nil end
	local gris = AD.NivelGris and AD.NivelGris(nivel) or 0
	local botin = Ap.Datos().b
	-- (lista de claves antes: nada de pairs sobre una tabla que otro escribe mientras se mira)
	local ids = {}
	for ref, b in pairs(type(botin) == "table" and botin or {}) do
		if type(ref) == "number" and ref > 0 and type(b) == "table" and (b.k or 0) >= Cs.CAZA_MIN then ids[#ids + 1] = ref end
		if #ids >= Cs.CAZA_TOPE then break end
	end
	table.sort(ids)
	local mejor
	for _, npc in ipairs(ids) do
		local ok, c = pcall(cazaDe, npc, botin[npc], AD, nivel, gris, yc)
		if ok and c and (not mejor or c.valor * c.porHora > mejor.valor * mejor.porHora) then mejor = c end
	end
	if not mejor then return nil end
	mejor.n = ceil(falta / mejor.valor)
	local viaje = M.LineaRecta(aqui, mejor.punto) or 0
	mejor.minutos = minutos(mejor.n / mejor.porHora * 3600 + viaje)
	mejor.valor = floor(mejor.valor + 0.5)
	mejor.zona = M.Zona(mejor.map) or L["Esta zona"]
	return mejor
end

-- 1.5.9: el mejor lugar de caza de los datos (Oro.lua); mide unos viajes, así que se guarda un rato. -> lugar | nil
local lugarOro
function Cs.LugarOro()
	local mapa = mapaAqui()
	if lugarOro and lugarOro.mapa == mapa and ahora() - lugarOro.t < 120 then return lugarOro.lugar end
	if enCombate() then return nil end
	local lg = M.Oro and llamar(M.Oro.Mejor)
	lugarOro = { mapa = mapa, t = ahora(), lugar = lg }
	return lg
end

-- -> { meta, tienes, falta, opciones = { { clave, icono, titulo, texto, minutos, metas | alClic, porPrecio } } }
function Cs.Oro(cobre)
	cobre = floor(tonumber(cobre) or 0)
	local tienes = dinero()
	local r = { meta = cobre, tienes = tienes, falta = max(0, cobre - tienes), opciones = {} }
	if r.falta <= 0 then return r end
	local falta = r.falta
	local ops = r.opciones
	local metaOro = { tipo = "oro", cobre = cobre }
	-- 1. Lo que no usas, al comerciante.
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Venta) == "function" then
		local n, valor = llamar(B.Venta)
		if type(n) == "number" and n > 0 and type(valor) == "number" and valor > 0 then
			-- 1.5.9: se hace una vez: no lleva «por hora» (antes, con 3 minutos inventados, «2 072 380 por
			-- hora»); lo que tardas es llegar al comerciante. Primero si es una parte que se nota.
			local viaje = viajeServicio("vendor")
			ops[#ops + 1] = { clave = "vender", icono = "ic-comercio", minutos = viaje and minutos(viaje), valor = valor, primero = valor * 20 >= falta,
				titulo = format(L["Vende lo que no usas: %s"], N.DineroTexto(valor, true)),
				texto = format(L["%s en tus bolsas que nadie usa. El comerciante más cercano y listo."], M.Plural(n, L["%d cosa"], L["%d cosas"])),
				metas = { { tipo = "lugar", modo = "servicio", servicio = "vendor", nombre = L["Vender lo que no usas"] }, metaOro } }
		end
	end
	-- 2. Las misiones que ya terminaste.
	local listas = M.Cerrar and M.Cerrar.ListasAhora and llamar(M.Cerrar.ListasAhora) or 0
	if type(listas) == "number" and listas > 0 then
		ops[#ops + 1] = { clave = "listas", icono = "ic-misiones", primero = true,
			titulo = listas == 1 and L["Cobra tu misión lista"] or format(L["Cobra tus %d misiones listas"], listas),
			texto = L["Su oro y sus recompensas ya son tuyos: solo falta entregarlas."],
			alClic = function() if M.EntregarListas then M.EntregarListas() end end }
	end
	-- 3. Juntar y vender: lo que tu habilidad junta y más vale.
	local R = AR()
	for _, tipo in ipairs({ "mineria", "hierbas" }) do
		local seg, por, tuyo = Cs.Ritmo(tipo) -- 1.4.5: tu ritmo en ese tipo de nodo
		local lista = R and type(R.LoQueJuntas) == "function" and llamar(R.LoQueJuntas, tipo) or nil
		local mejor, mp, subasta, mro, mph
		for _, x in ipairs(type(lista) == "table" and lista or {}) do
			-- 1.4.7 (C26) / 1.7.0 (E1): lo que vale, con la cuenta única de Comercio.
			local p, s = valorDe(x.item)
			if not p or p <= 0 then p, s = nil, false end
			-- 1.5.5 (PL8): por el oro por hora de ESE objeto (lo que vale × los que
			-- juntas en una hora), no por el que más vale: un loto negro vale mucho y
			-- sale poquísimo. Lo que no llega a Cs.NODOS_HORA_MIN de los suyos por hora, no.
			local ro = p and Cs.RitmoObjeto(x.item) or nil
			local ph = ro and p * 3600 / max(1, ro.seg) or (p and p * por * 3600 / max(1, seg)) or nil
			if ro and (ro.nodosHora or 0) < Cs.NODOS_HORA_MIN then ph = nil end
			if ph and (not mph or ph > mph) then mejor, mp, subasta, mro, mph = x, p, s, ro, ph end
		end
		if mejor then
			local n = ceil(falta / mp)
			local nodos = ceil(n / por)
			local t = nodos * seg
			if mro then
				nodos = max(1, ceil(n / max(0.01, mro.porNodo or 1) - 0.001))
				t = n * mro.seg
			end
			-- 1.5.9: en la zona que te conviene, con el viaje (Maneras.lua).
			local w = M.Maneras and M.Maneras.De(mejor.item, n)
			if w and w.clase == "nodos" and w.total then t, nodos = w.total, w.veces or nodos end
			ops[#ops + 1] = { clave = "juntar-" .. tipo, icono = "ic-recoleccion", minutos = minutos(t), porPrecio = subasta, gana = n * mp,
				titulo = format(L["Junta y vende %d × %s"], n, M.NombreObjeto(mejor.item)),
				texto = format(subasta and L["≈ %s c/u en la subasta. Unos %s nodos, %s."] or L["≈ %s c/u con el comerciante. Unos %s nodos, %s."],
					N.DineroTexto(mp, true), N.Numero(nodos), N.Duracion and N.Duracion(t, true) or (minutos(t) .. " min"))
					.. (tuyo and "" or (" " .. L["(Con tu ritmo real en cuanto recolectes un rato.)"])),
				metas = { { tipo = "objeto", item = mejor.item, cantidad = n + (Cs.Tienes(mejor.item)), paso = "juntar", como = "recoleccion", nombre = M.NombreObjeto(mejor.item) },
					{ tipo = "lugar", modo = "servicio", servicio = subasta and "auction" or "vendor", nombre = subasta and L["Vender en la subasta"] or L["Vender al comerciante"] },
					metaOro } }
		end
	end
	-- 4. Fabricar y vender: lo que sabes hacer y deja ganancia (con precios de la subasta).
	local t = Cs.Indice()
	local mejor, mg
	for item, l in pairs(t.recetas) do
		local pv = Cs.NetoSubasta(item) -- 1.4.7 (C26): sin la comisión (la cuenta única, 1.7.0)
		if pv and pv > 0 then
			for _, rc in ipairs(l) do
				if rc.sabe then
					local costo, ok = 0, true
					for _, re in ipairs(rc.reagents) do
						-- 1.4.7 (C27): un material que solo vende un comerciante también cuesta.
						local pr = Cs.CostoMaterial(re.item, t.vende[re.item])
						if pr then costo = costo + pr * (re.count or 1)
						else ok = false break end
					end
					local gana = ok and (pv * max(1, rc.rinde or 1) - costo) or 0
					if gana > 0 and (not mg or gana > mg) then mejor, mg = { item = item, receta = rc }, gana end
				end
			end
		end
	end
	local veces = mejor and ceil(falta / mg)
	if mejor and 10 + veces <= Cs.TOPE_MIN then
		local n = veces * max(1, mejor.receta.rinde or 1)
		local plan = Cs.Armar(mejor.item, n + (Cs.Tienes(mejor.item)))
		local metas = Cs.Metas(plan)
		metas[#metas + 1] = { tipo = "lugar", modo = "servicio", servicio = "auction", nombre = L["Vender en la subasta"] }
		metas[#metas + 1] = metaOro
		ops[#ops + 1] = { clave = "fabricar", icono = "ic-oficios", minutos = 10 + veces, porPrecio = true, gana = veces * mg,
			titulo = format(L["Haz y vende %d × %s"], n, M.NombreObjeto(mejor.item)),
			texto = format(L["Te deja ≈ %s cada vez con los precios de la subasta."], N.DineroTexto(mg, true)), metas = metas }
	end
	-- 6. (1.4.9, R22) Caza y vende: los enemigos de tu nivel que ya cazaste.
	local caza = Cs.Cazar(falta)
	if caza then
		ops[#ops + 1] = { clave = "cazar", icono = "ic-cerca", minutos = caza.minutos, gana = caza.n * caza.valor,
			porPrecio = caza.porPrecio,
			titulo = format(L["Caza y vende en %s: unos %d enemigos"], caza.zona, caza.n),
			texto = format(L["De nivel %s. Cada uno deja ≈ %s (lo que soltaron los que ya cazaste) y hay unos %d por ahí: %s."],
				caza.rango, N.DineroTexto(caza.valor, true), caza.cuantos, N.Duracion and N.Duracion(caza.minutos * 60, true) or (caza.minutos .. " min")),
			-- (1.5.9: sin «vender» en medio: al llegar a cazar, la flecha se iba sola al comerciante)
			metas = { { tipo = "lugar", modo = "punto", mapa = caza.map, x = caza.x, y = caza.y, nombre = format(L["Cazar en %s"], caza.zona) }, metaOro } }
	else
		-- 1.5.9: si aún no has cazado bastante para saberlo, el mejor lugar de los datos (Oro.lua), de tu nivel y
		-- tu bando y contando el camino. Se ofrece aunque tarde más de 8 horas: es lo que hay para ti.
		local lg = Cs.LugarOro()
		if lg then
			local Mn = M.Maneras
			local zona = M.Zona(lg.map) or L["Esta zona"]
			local donde = lg.segundos and Mn and Mn.Tiempo(lg.segundos)
			ops[#ops + 1] = { clave = "cazar", icono = "ic-cerca", minutos = minutos(falta / lg.porHora * 3600 + (lg.segundos or 0)), porHora = lg.porHora, siempre = true,
				titulo = format(L["Caza y vende en %s"], donde and format(L["%s, %s"], zona, donde) or zona),
				texto = format(L["Enemigos de nivel %d a %d: lo que dejan, vendido al comerciante. Es un cálculo."], lg.desde, lg.hasta),
				metas = { { tipo = "lugar", modo = "punto", mapa = lg.map, x = lg.x, y = lg.y, nombre = format(L["Cazar en %s"], zona) }, metaOro } }
		end
	end
	-- 5. La ruta de misiones de oro de Alfa.
	if M.DesdePlantilla then
		ops[#ops + 1] = { clave = "misiones", icono = "ic-oro",
			titulo = L["Mi ruta: hacer oro"], texto = L["Misiones que dejan dinero y materiales de tu profesión para vender."],
			alClic = function()
				local ruta = M.DesdePlantilla("oro", { seguira = true })
				if ruta and M.Seguir then M.Seguir(ruta) end
			end }
	end
	-- 1.4.3 (revisión): lo que pasa de Cs.TOPE_MIN (8 h) no se ofrece («Junta y vende
	-- 14 610 menas, 121 h» no le sirve a nadie): se cuenta en r.lentas y se dice
	-- aparte. Lo demás, por oro por hora, lo mejor primero; lo que no se puede
	-- medir (misiones), al final.
	local quedan = {}
	r.lentas = 0
	for _, o in ipairs(ops) do
		if o.minutos and o.minutos > Cs.TOPE_MIN and not o.siempre then
			r.lentas = r.lentas + 1
		else
			if o.minutos and o.gana then o.porHora = floor(o.gana * 60 / max(1, o.minutos)) end
			quedan[#quedan + 1] = o
		end
	end
	r.opciones = quedan
	r.ritmo = M.Planes and M.Planes.TiempoOro(falta) or nil -- (1.5.9: a tu ritmo de hoy, en segundos)
	table.sort(quedan, function(a, b)
		if (a.primero or false) ~= (b.primero or false) then return a.primero == true end
		local x, y = a.porHora or -1, b.porHora or -1
		if x ~= y then return x > y end
		local m, n = a.minutos or 9999, b.minutos or 9999
		if m ~= n then return m < n end
		return a.clave < b.clave
	end)
	return r
end

-- Una opción de oro como plan que se sigue.
function Cs.SeguirOro(o, cobre)
	if type(o) ~= "table" then return nil end
	if o.alClic then return o.alClic() end
	local Pl = M.Planes
	if not (Pl and o.metas) then return nil end
	local pl = Pl.Nuevo(format(L["Juntar %s"], N.Dinero(cobre, true)), o.metas, "oro")
	if pl and #pl.metas > 0 then Pl.Seguir(pl.id) end
	return pl
end

---------------------------------------------------------------------------
-- Para los demás
---------------------------------------------------------------------------

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.Conseguir = function(que, cantidad)
	if M.VistaConseguir then return M.VistaConseguir.Abrir(que, cantidad) end
end
AlfaRuta.PlanConseguir = function(id, cantidad) return Cs.Armar(id, cantidad) end
-- 1.7.0 (E9): lo que tardas en juntar `n` de un objeto tú mismo (la mejor manera de Maneras.lua:
-- el viaje y el trabajo), para «¿Qué compro?» de Comercio (comprar o juntar).
-- -> segundos, clase ("botin" | "nodos" | "cuero" | "pesca" | "cofre" | "vende"), manera | nil, clase
-- (nil si solo sale de la subasta, de una misión o no se sabe; en combate, nil)
AlfaRuta.Juntar = function(item, n)
	local Mn = M.Maneras
	if not (Mn and type(Mn.De) == "function") or (InCombatLockdown and InCombatLockdown()) then return nil end
	local ok, w = pcall(Mn.De, tonumber(item), math.max(1, tonumber(n) or 1))
	if not (ok and type(w) == "table") then return nil end
	if w.clase == "subasta" or w.clase == "mision" or w.clase == "nada" or w.sinOficio then return nil, w.clase end
	local seg = tonumber(w.total)
	if not seg or seg <= 0 then return nil, w.clase end
	return seg, w.clase, w
end
