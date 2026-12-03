-- Alfa - Rutas: la ventana «Un plan para conseguir…» (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.3. Compacta y movible (la cabecera de K.Ventana), nada en combate.
--
-- Arriba, el buscador: «40 barras de cobre», «20 tela de seda», «100 de oro».
-- Sin nada escrito: ideas de lo que más vale para ti (tu Minería, tu
-- Herboristería, lo que sabes hacer, la tela de tu nivel). Al elegir algo,
-- los pasos del plan (Conseguir.lua) con su «Llévame», que se rehacen solos
-- al cambiar de zona y cuando cambian tus bolsas; abajo, «Seguir este plan»
-- y «Agregar a mi plan». Con oro, lo que más oro te deja y en cuánto tiempo.
--
--   VC.Abrir(texto | itemID, cantidad)  VC.Visible()  VC.Estado() (para el banco)

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local Cs = M.Conseguir

local VC = {}
M.VistaConseguir = VC

local ipairs, type, tonumber, format, max = ipairs, type, tonumber, string.format, math.max
local ESP = K.ESP

local v
local ui = {}
local est = { texto = "", resultados = nil, elegido = nil, plan = nil, oro = nil }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function parrafo(pila, rol, color)
	local b = CreateFrame("Frame", nil, pila)
	b.Texto = K.Texto(b, rol or "nota", color or "textoSuave")
	b.Texto:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	function b:Set(t) K.Escribir(self.Texto, t or "") end
	function b:Acomodar(ancho)
		local h = K.Parrafo(self.Texto, ancho)
		self:SetHeight(max(1, h))
		return h
	end
	return b
end

local ICONO = { traer = "ic-bolsas", juntar = "ic-recoleccion", fundir = "ic-oficios", fabricar = "ic-oficios", comprar = "ic-comercio", conseguir = "ic-guia" }
local TONO = { traer = "neutro", juntar = "acento", fundir = "aviso", fabricar = "aviso", comprar = "oro", conseguir = "neutro" }

local acomodar -- adelante

-- El pie: «Agregar a mi plan» y «Seguir este plan» (solo con un plan que armar).
local function pie(con)
	if con then v:SetPie({ ui.agregar, ui.seguir }) else
		ui.agregar:Hide()
		ui.seguir:Hide()
		v:SetPie({})
	end
	if con then ui.agregar:Show() ui.seguir:Show() end
end

local function acomodarYa()
	if not (v and v:IsShown() and ui.pila) then return end
	local ancho = v:AnchoCuerpo()
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -ESP.base)
	local h = ui.pila:Acomodar(ancho)
	v:SetAltoContenido(h + 2 * ESP.base)
end
acomodar = acomodarYa

---------------------------------------------------------------------------
-- Lo que se pinta
---------------------------------------------------------------------------

local function tarjetaPaso(p, i, total)
	local nombre = M.NombreObjeto(p.item)
	local n = p.tipo == "traer" and (p.meta - p.bolsas) or (p.tipo == "fundir" or p.tipo == "fabricar") and (p.hace or p.falta) or p.falta
	local bolsas = Cs.Tienes(p.item)
	local d = {
		icono = (p.como == "pesca" and "ic-pesca") or ICONO[p.tipo] or "ic-huella", tono = TONO[p.tipo] or "neutro",
		sobre = format(L["Paso %d de %d"], i, total),
		titulo = Cs.TituloPaso(p.tipo, max(1, n), nombre),
		texto = Cs.TextoPaso(p),
		progreso = p.meta and p.meta > 1 and { actual = math.min(bolsas, p.meta), total = p.meta, texto = format(L["%d de %d en tus bolsas"], math.min(bolsas, p.meta), p.meta) } or nil,
		accion = { texto = Cs.TextoIr(p.tipo, p.como, p.receta and p.receta.linea, p.item), icono = "ic-flecha", alClic = function(b) Cs.Ir(p, b) end },
	}
	if bolsas >= (p.meta or 1) then d.estado = { texto = L["Hecho"], tono = "exito" } end
	-- 1.4.5 (plan 14): lo que Alfa no sabe cómo se hace, a tu manada.
	local Co = rawget(_G, "AlfaComercio")
	if p.como == "botin" and type(Co) == "table" and type(Co.PreguntarMateriales) == "function" then
		d.secundaria = { texto = L["Preguntar a mi manada"], alClic = function()
			local ok, _, texto = Co.PreguntarMateriales(p.item)
			if ok then
				M.Aviso(nombre, L["Le pregunté a tu manada qué lleva. Si alguien sabe, el plan se rehace solo."], { icono = "ic-oficios" })
			elseif texto then
				M.Aviso(nombre, texto, { icono = "ic-aviso", tono = "aviso" })
			end
		end }
	end
	return d
end

local function pintarPlan()
	local plan = est.plan
	ui.seccion:Set(Cs.NombrePlan(plan), { cuenta = #plan.pasos > 0 and #plan.pasos or nil })
	K.Mostrar(ui.seccion, true)
	local partes = {}
	if plan.listo then
		partes[1] = format(L["¡Ya tienes los %d entre tus bolsas, tu banco y tus personajes!"], plan.cantidad)
	else
		partes[1] = L["Los pasos, de lo primero a lo último. Cada «Llévame» te dice a dónde y la flecha te guía."]
		if plan.costo then partes[#partes + 1] = format(L["Comprar los materiales (comerciante o subasta, lo más barato): ≈ %s."], N.DineroTexto(plan.costo, true)) end
		if plan.precioHecho then partes[#partes + 1] = format(L["Comprarlo ya hecho: ≈ %s."], N.DineroTexto(plan.precioHecho, true)) end
	end
	ui.resumen:Set(table.concat(partes, " "))
	K.Mostrar(ui.resumen, true)
	local datos = {}
	for i, p in ipairs(plan.pasos) do datos[i] = tarjetaPaso(p, i, #plan.pasos) end
	ui.rejilla:Llenar(datos)
	K.Mostrar(ui.rejilla, #datos > 0)
	pie(not plan.listo)
end

-- 1.4.8 (U45): tu oficio que se abre en una ventana (el de fabricar primero;
-- Minería abre Fundir) -> { linea, hechizo = su nombre en tu idioma } | nil.
local OFICIO_HECHIZO = {
	{ 171, 2259 }, { 164, 2018 }, { 165, 2108 }, { 197, 3908 }, { 202, 4036 }, { 333, 7411 },
	{ 185, 2550 }, { 129, 3273 }, { 186, 2656 },
}
local function nombreHechizo(id)
	local S = rawget(_G, "C_Spell")
	local f = S and S.GetSpellName
	local ok, n
	if type(f) == "function" then ok, n = pcall(f, id) end
	if not (ok and type(n) == "string" and n ~= "") and type(rawget(_G, "GetSpellInfo")) == "function" then ok, n = pcall(GetSpellInfo, id) end
	return ok and type(n) == "string" and n ~= "" and n or nil
end
function VC.MiOficio()
	local Cl = N.Cliente
	if not (Cl and Cl.RangoOficio) then return nil end
	for _, par in ipairs(OFICIO_HECHIZO) do
		local ok, r = pcall(Cl.RangoOficio, par[1])
		if ok and type(r) == "number" and r > 0 then
			local n = nombreHechizo(par[2])
			if n then return { linea = par[1], hechizo = n } end
		end
	end
	return nil
end

local function pintarOro()
	local r = est.oro
	ui.seccion:Set(format(L["Juntar %s"], N.Dinero(r.meta, true)))
	K.Mostrar(ui.seccion, true)
	if r.falta <= 0 then
		ui.resumen:Set(format(L["Ya tienes %s: ¿quieres juntar %s más?"], N.DineroTexto(r.tienes, true), N.DineroTexto(r.meta, true)))
		ui.rejilla:Llenar({ { icono = "ic-oro", tono = "oro", titulo = format(L["%s más"], N.Dinero(r.meta, true)),
			accion = { texto = L["Armar el plan"], icono = "ic-seguir", alClic = function()
				est.oro = Cs.Oro(r.tienes + r.meta)
				VC.Pintar()
			end } } })
		K.Mostrar(ui.rejilla, true)
		pie(false)
		return
	end
	local resumen = format(L["Te faltan %s. Lo que más oro por hora te deja, lo mejor primero (tiempos aproximados):"], N.DineroTexto(r.falta, true))
	if (r.lentas or 0) > 0 then
		resumen = resumen .. " " .. M.Plural(r.lentas, L["Dejé fuera %d forma que te llevaría más de 8 horas."], L["Dejé fuera %d formas que te llevarían más de 8 horas."])
	end
	ui.resumen:Set(resumen)
	local datos = {}
	for i, o in ipairs(r.opciones) do
		local ins = {}
		if o.porHora then ins[#ins + 1] = { format(L["≈ %s por hora"], N.DineroTexto(o.porHora, true)), "oro" } end
		if o.minutos then ins[#ins + 1] = { format(L["≈ %d min"], o.minutos), "neutro" } end
		datos[#datos + 1] = { icono = o.icono, tono = i == 1 and "oro" or "neutro", sobre = i == 1 and o.porHora and L["Lo mejor para ti"] or nil,
			titulo = o.titulo, texto = o.texto, insignias = ins,
			accion = { texto = o.metas and L["Seguir este plan"] or L["Empezar"], icono = "ic-seguir", alClic = function()
				if Cs.SeguirOro(o, r.meta) ~= false then v:Cerrar() end
			end } }
	end
	if #datos == 0 then
		-- 1.4.8 (U45): con los dos caminos para que lo sepa, a un clic: la
		-- subasta (sus precios) y tu oficio (sus recetas; el botón seguro lo abre).
		local of = VC.MiOficio()
		datos[1] = { icono = "ic-oro", tono = "neutro", titulo = L["Aún no sé qué te deja más"],
			texto = L["Abre tu oficio y visita la subasta una vez: con sus precios te digo qué conviene."],
			accion = { texto = L["Llévame a la subasta"], icono = "ic-flecha", alClic = function()
				local Ce = M.Cerca
				if Ce and Ce.Ir("auction") then v:Cerrar() end
			end },
			secundaria = of and { texto = L["Abrir mi oficio"], seguro = { type = "spell", spell = of.hechizo }, alClic = function() end } or nil }
	end
	ui.rejilla:Llenar(datos)
	K.Mostrar(ui.rejilla, true)
	pie(false)
end

local function elegir(id, cantidad)
	est.elegido = { id = id, cantidad = cantidad }
	est.plan = Cs.Armar(id, cantidad)
	est.oro = nil
	VC.Pintar()
end

local function pintarLista()
	local lista, titulo
	if est.resultados then
		lista = est.resultados
		titulo = #lista > 0 and L["¿Cuál de estos?"] or L["No encontré eso"]
	else
		lista = Cs.Sugerencias(6)
		titulo = L["Ideas para ti"]
	end
	ui.seccion:Set(titulo)
	K.Mostrar(ui.seccion, true)
	if est.resultados and #lista == 0 then
		ui.resumen:Set(L["Prueba con el nombre del objeto como sale en el juego, por ejemplo «barra de cobre», «tela de seda» o «poción de sanación»."])
	elseif est.resultados then
		ui.resumen:Set(L["Elige uno y te armo el plan."])
	else
		ui.resumen:Set(L["Escribe arriba qué quieres y cuánto: «40 barras de cobre», «20 tela de seda» o «100 de oro». O empieza por una de estas:"])
	end
	K.Mostrar(ui.resumen, true)
	local datos = {}
	local cantidad = est.cantidad
	for _, x in ipairs(lista) do
		local n = cantidad or x.cantidad or 20
		local ins = {}
		if x.precio then ins[1] = { format(L["≈ %s c/u"], N.DineroTexto(x.precio, true)), "oro" } end
		local id = x.id
		datos[#datos + 1] = { variante = "compacta", icono = "ic-bolsas", tono = "acento", titulo = format(L["%d × %s"], n, x.nombre),
			insignias = ins, alClic = function() elegir(id, n) end, ayuda = L["Clic: armar el plan."] }
	end
	ui.rejilla:Llenar(datos)
	K.Mostrar(ui.rejilla, #datos > 0)
	pie(false)
end

function VC.Pintar()
	if not (v and v:IsShown()) then return end
	if est.oro then pintarOro()
	elseif est.plan then pintarPlan()
	else pintarLista() end
	-- 1.4.7 (U46): los ejemplos, solo con el buscador vacío.
	if ui.ejemplos then K.Mostrar(ui.ejemplos, not est.oro and not est.plan and not est.resultados) end
	if ui.volver then K.Mostrar(ui.volver, VC.HayAtras()) end
	acomodar()
end

local function alEscribir(texto)
	est.texto = texto or ""
	local q = Cs.Interpretar(est.texto)
	est.plan, est.oro, est.resultados, est.cantidad = nil, nil, nil, nil
	if q and q.oro then
		est.oro = Cs.Oro(q.oro > 0 and q.oro or 100 * 10000)
	elseif q and q.consulta then
		est.cantidad = q.cantidad
		est.resultados = Cs.Buscar(q.consulta, 6)
	end
	VC.Pintar()
end

local function alEnter()
	if est.resultados and est.resultados[1] then
		local x = est.resultados[1]
		elegir(x.id, est.cantidad or 20)
	end
end

---------------------------------------------------------------------------
-- 1.4.7 (U46): los ejemplos, como botones que llenan el buscador. Los nombres
-- de los objetos los da el juego en tu idioma (así lo que se escribe es lo que
-- el buscador entiende); uno que el juego aún no trae espera a la siguiente vez.
---------------------------------------------------------------------------
VC.EJEMPLOS = { { item = 2840, cantidad = 40 }, { item = 4306, cantidad = 20 }, { oro = 100 } }

local function nombreDelJuego(id)
	local D = rawget(_G, "AlfaDatos")
	local n = type(D) == "table" and type(D.Nombre) == "function" and D.Nombre("objeto", id) or nil
	if type(n) == "string" and n ~= "" then return n end
	local CI = rawget(_G, "C_Item")
	if type(CI) == "table" and type(CI.RequestLoadItemDataByID) == "function" then pcall(CI.RequestLoadItemDataByID, id) end
	return nil
end

-- -> el texto que va en el buscador | nil (el juego aún no da el nombre)
function VC.TextoEjemplo(e)
	if e.oro then return format(L["%d de oro"], e.oro) end
	local nombre = nombreDelJuego(e.item)
	return nombre and (e.cantidad .. " " .. nombre) or nil
end

local function usarEjemplo(e)
	local texto = VC.TextoEjemplo(e)
	if not texto then return end
	ui.buscador:SetTexto(texto, true)
	if e.oro then
		-- «100 de oro» se dice distinto en cada idioma: el plan se arma directo.
		est.texto = texto
		est.plan, est.resultados, est.cantidad = nil, nil, nil
		est.oro = Cs.Oro(e.oro * 10000)
		VC.Pintar()
	else
		alEscribir(texto)
	end
end
VC.UsarEjemplo = usarEjemplo

local function filaEjemplos(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.botones = {}
	function f:Acomodar(ancho)
		local x, y, alto = 0, 0, 0
		for i, e in ipairs(VC.EJEMPLOS) do
			local b = self.botones[i]
			if not b then
				b = K.Boton(self, "", function() usarEjemplo(e) end, { tipo = "secundario", tam = "chico",
					ayuda = L["Clic: lo escribo arriba por ti."] })
				self.botones[i] = b
			end
			local texto = VC.TextoEjemplo(e)
			if texto then
				b:SetTexto(texto)
				local w = math.min(ancho, b:AnchoNatural())
				b:SetAncho(w)
				if x > 0 and x + w > ancho then x, y = 0, y + alto + ESP.s end
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
				b:Show()
				x = x + w + ESP.s
				alto = max(alto, b:GetHeight() or 0)
			else
				b:Hide()
			end
		end
		local h = max(1, y + alto)
		self:SetHeight(h)
		return h
	end
	return f
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------

local function construir()
	v = K.Ventana({ nombre = "AlfaConseguir", titulo = L["Un plan para conseguir…"], subtitulo = L["Tú dices qué y cuánto; Alfa arma los pasos"],
		icono = "ic-lista", ancho = 560, alto = 600, desplazar = true })
	v.alAcomodar = function() acomodar() end
	ui.pila = K.Pila(v.Cuerpo, { espacio = ESP.m })
	-- 1.4.7 (U44): cada botón dice qué hace con el plan que ya sigues.
	ui.agregar = K.Boton(v, L["Agregar a mi plan"], function() if est.plan then Cs.Agregar(est.plan) v:Cerrar() end end, { tipo = "secundario",
		ayudaTitulo = L["Agregar a mi plan"],
		ayuda = L["Suma estos pasos al final del plan que ya sigues, sin quitarle nada. Si no sigues ninguno, empieza uno nuevo con ellos."] })
	ui.seguir = K.Boton(v, L["Seguir este plan"], function() if est.plan and Cs.Seguir(est.plan) then v:Cerrar() end end, { tipo = "primario", icono = "ic-seguir",
		ayudaTitulo = L["Seguir este plan"],
		ayuda = L["Arma un plan nuevo con estos pasos y lo sigues ya: la flecha y el rastreador te llevan al primero. Tu plan de antes no se borra."] })
	ui.buscador = ui.pila:Agregar(K.Buscador(ui.pila, { ayuda = L["Ej.: 40 barras de cobre, 20 tela de seda, 100 de oro"], alCambiar = alEscribir, alEnter = alEnter, retraso = 0.3 }))
	-- 1.4.7 (U46): los ejemplos son botones que llenan el buscador.
	ui.ejemplos = ui.pila:Agregar(filaEjemplos(ui.pila), { espacio = ESP.s })
	ui.seccion = ui.pila:Agregar(K.Seccion(ui.pila, ""), { espacio = ESP.l })
	ui.resumen = ui.pila:Agregar(parrafo(ui.pila), { espacio = ESP.s })
	ui.rejilla = ui.pila:Agregar(K.Rejilla(ui.pila, { min = 9999, gap = ESP.s }), { espacio = ESP.m })
	-- 1.5.7 (oficios, P5): «‹ Otra cosa» siempre vuelve un paso. Con un plan de oro
	-- (o de lo que el buscador ya no lista) volvía a leer el mismo texto y armaba el
	-- mismo plan: ahora el buscador se vacía y salen las ideas. De una lista de
	-- resultados, también a las ideas.
	ui.volver = K.Boton(ui.pila, L["‹ Otra cosa"], function() VC.OtraCosa() end, { tipo = "fantasma", tam = "chico" })
	ui.pila:Agregar(ui.volver, { espacio = ESP.s })
	ui.volver.alfaAnchoPropio = true
end

-- que: texto («40 barras de cobre») o un itemID (con su cantidad).
function VC.Abrir(que, cantidad)
	if enCombate() then
		M.TrasPelea(L["Un plan para conseguir…"], "conseguir", function() VC.Abrir(que, cantidad) end)
		return false
	end
	if not v then construir() end
	v:Abrir()
	if v.Desplazable then v.Desplazable:IrArriba() end
	est.plan, est.oro, est.resultados, est.cantidad = nil, nil, nil, nil
	if tonumber(que) then
		ui.buscador:SetTexto("", true)
		elegir(tonumber(que), tonumber(cantidad) or 20)
	else
		ui.buscador:SetTexto(type(que) == "string" and que or "", true)
		alEscribir(type(que) == "string" and que or "")
	end
	K.Mostrar(ui.volver, VC.HayAtras())
	acomodar()
	K.Despues(0.05, acomodar)
	return true
end

-- 1.5.7 (oficios, P5): ¿hay a dónde volver? (un plan, oro o una lista de resultados;
-- en las ideas, «‹ Otra cosa» no tendría a dónde ir y no se enseña).
function VC.HayAtras() return (est.plan or est.oro or est.resultados) and true or false end

function VC.OtraCosa()
	local texto = ui.buscador and ui.buscador:Texto() or ""
	local q = (est.plan or est.oro) and Cs.Interpretar(texto or "") or nil
	-- De un plan que salió de buscar algo, a esa lista; de todo lo demás, a las ideas.
	if not (q and q.consulta) then
		texto = ""
		if ui.buscador then ui.buscador:SetTexto("", true) end
	end
	est.plan, est.oro, est.elegido = nil, nil, nil
	alEscribir(texto)
end

function VC.Visible() return v ~= nil and v:IsShown() end
function VC.Estado() return est end
function VC.Ventana() return v end
-- (para el banco) «Agregar a mi plan», «Seguir este plan», la fila de ejemplos y el buscador
function VC.Botones() return ui.agregar, ui.seguir, ui.ejemplos, ui.buscador end

-- En vivo: al cambiar tus bolsas o de zona se rehace el plan (una vez, tras la ráfaga).
local function rehacer()
	if not VC.Visible() or enCombate() then return end
	if est.plan and est.elegido then est.plan = Cs.Armar(est.elegido.id, est.elegido.cantidad) end
	if est.oro then est.oro = Cs.Oro(est.oro.meta) end
	VC.Pintar()
end
local function pronto()
	if not VC.Visible() then return end
	N.Una("rutas.conseguir", 0.5, rehacer)
end
N.Evento("BAG_UPDATE_DELAYED", pronto)
-- 1.4.5 (plan 14): tu manada dijo qué lleva una receta: el índice se rehace.
if N.Escuchar then N.Escuchar("ALFA_MATERIALES", function()
	Cs.Indice(true)
	pronto()
end) end
N.Evento("PLAYER_MONEY", pronto)
-- 1.4.8 (U45): al cerrar tu oficio o la subasta ya hay recetas y precios nuevos.
N.Evento("TRADE_SKILL_CLOSE", function() if VC.Visible() then Cs.Indice(true) pronto() end end)
N.Evento("AUCTION_HOUSE_CLOSED", pronto)
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	Cs.OlvidarDonde()
	pronto()
end)
-- Nada en combate: la ventana se cierra al empezar.
N.Evento("PLAYER_REGEN_DISABLED", function() if VC.Visible() then v:Cerrar() end end)

N.Comando("conseguir", function(resto)
	VC.Abrir(resto and resto:gsub("^%s+", "") or "")
end, L["arma un plan para conseguir algo: /alfa conseguir 40 barras de cobre (o 100 de oro)"])
