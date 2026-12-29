-- Alfa - Bolsas: qué vender, qué conservar o ir al comerciante cuando las
-- bolsas se empiezan a llenar. GPL-3.0.
--
-- Cuando quedan pocas casillas libres (ajuste avisoLibres) Alfa mira lo que
-- llevas y separa:
--   * vender: lo gris y lo que marcaste como chatarra (seguro), y lo que el
--     consejo de Comercio dice que solo sirve para el comerciante cuando no
--     hace falta (equipo que no es mejora, chatarra blanca, materiales que no
--     usa ninguna de tus recetas);
--   * conservar: lo que vale más en la subasta, desencantado o en una receta;
--   * nunca sugiere: misiones, consumibles, bolsas, llaves, la piedra de
--     hogar, lo que marcaste para conservar o lo que tu guía aún necesita.
-- Lo muestra en la ventana de bolsas y con un aviso del Kit, con acciones de
-- un clic: marcar como chatarra (Alfa.QoL.Marks: el motor la vende al abrir
-- un comerciante), llevarte al comerciante o al banco (1.4.9: «Buscar cerca»
-- de Alfa, AlfaCerca.Ir) y, con el comerciante abierto, vender la chatarra
-- (por lotes, tras el clic: Lotes.lua, con la misma regla del motor,
-- Alfa.QoL.Vendor.JunkAt).
-- Con Alfa_Comercio usa su consejo y su valor (AlfaComercio.Consejo); sin
-- él, el precio del comerciante.

local ADDON, M = ...
local N, L = M.N, M.L
local D, O = M.Datos, M.Objetos
local K = N.Kit

local type, pairs, ipairs, tonumber, format, floor, max, min = type, pairs, ipairs, tonumber, string.format, math.floor, math.max, math.min

local S = {}
M.Sugerencias = S

local PIEDRA_HOGAR = 6948
local ORIGEN = { 0, 1, 2, 3, 4, 5 }
local GENERALES = { 0, 1, 2, 3, 4 } -- las que cuentan como espacio libre
local CADA_AVISO = 10 * 60          -- un aviso como mucho cada 10 minutos

local function comercio()
	local C = AlfaComercio
	return type(C) == "table" and type(C.Consejo) == "function" and C or nil
end
S.Comercio = comercio

-- 1.5.0: las marcas de las comodidades propias (AlfaComodidades), con los
-- nombres de antes (Get, Set, Protected, Junk) para lo de abajo.
local puente = {}
local function marcas()
	local C = M.Comodidades()
	if not (C and C.Marca and C.PonerMarca) then return nil end
	puente.Get, puente.Set, puente.Junk = C.Marca, C.PonerMarca, C.EsBasura
	-- Lo protegido de siempre (para guardar, candado, la guía), sin lo que pide
	-- una misión que puedes tomar: eso lo decide la sugerencia (como antes).
	puente.Protected = function(id) return C.ProtegidoPor and C.ProtegidoPor(id, "mision") ~= nil or false end
	return puente
end

-- 1.5.7 (P1): el precio del comerciante si el juego ya lo sabe (nil si aún no:
-- «no lo compra» y «no sé» no son lo mismo).
local function precioConocido(id)
	local CI = rawget(_G, "C_Item")
	local get = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(get) ~= "function" then return nil end
	local ok, nombre, _, _, _, _, _, _, _, _, _, venta = pcall(get, id)
	if not ok or type(nombre) ~= "string" then return nil end
	return M.Num(venta) or 0
end

local function precioVenta(id) return precioConocido(id) or 0 end

-- 1.8.2 (3): la primera pregunta tras un cambio en las bolsas arma el puntaje de todo tu equipo de una vez (Builds,
-- N.Equipo.Flecha: 12 de los 66 ms del análisis en prueba_182_bolsas_entrar, y las demás no cuestan nada). En un
-- trabajo por partes, esa empieza en un cuadro nuevo: así no se suma a lo que el cuadro ya llevaba.
local vuelta = 0 -- (cambia con cada S.Invalidar; ver abajo)
local mejoraEn
local function esMejora(link)
	local E = N.Equipo
	if not (E and E.Flecha and type(link) == "string") then return false end
	if mejoraEn ~= vuelta and N.EnTrabajo and N.EnTrabajo() then
		mejoraEn = vuelta
		N.OtroCuadro()
	end
	return M.Leer(M.Llamar(E.Flecha, link)) and true or false
end

local function guardaLaGuia(id) return M.GuardaLaGuia(id) end

-- Espacio libre en las bolsas que aceptan cualquier objeto: -> libres, total
function S.Espacio()
	local C = C_Container
	local libres, total = 0, 0
	if not C then return 0, 0 end
	for _, bolsa in ipairs(GENERALES) do
		local n = M.Num(M.Llamar(C.GetContainerNumSlots, bolsa)) or 0
		if n > 0 then
			local f, familia = M.Llamar(C.GetContainerNumFreeSlots, bolsa)
			if (M.Num(familia) or 0) == 0 then
				libres = libres + (M.Num(f) or 0)
				total = total + n
			end
		end
	end
	return libres, total
end

---------------------------------------------------------------------------
-- El análisis (se rehace solo cuando cambian las bolsas, las marcas o los
-- precios)
---------------------------------------------------------------------------

local cache, sucio = nil, true
-- 1.8.2 (3): el análisis se reparte en varios cuadros cuando corre dentro de un trabajo por partes (N.EnPedazos: el
-- botón de Comodidades y el aviso de bolsas llenas). En el juego, entrar con las bolsas casi llenas daba un cuadro de
-- 118 ms («tarea comodidades.bolsas», 66 suyos) y cada cambio en las bolsas, uno de 29-35 ms (el aviso). `vuelta`
-- cambia con cada S.Invalidar: un análisis que se pausó y vio cambiar las bolsas en medio no se queda como el bueno.
-- 1.8.7 (5): un cambio «suave» (se movió algo en las bolsas, llegó el nombre de un objeto) no obliga a un análisis nuevo
-- si se acaba de hacer uno: durante un saqueo (40 cambios en 2 s) se repetía el análisis entero por cada uno, 30 ms cada
-- vez en el juego. Se sirve el de hace un instante y el cambio se ve en <= REPOSO s. Lo «duro» (S.Invalidar() sin nada:
-- tus marcas, el candado, una venta, «fresco») sigue siendo al momento.
S.REPOSO = 1.5
local duro, ultimoAnalisis, esperaReposo = false, nil, false
function S.Invalidar(suave)
	sucio = true
	vuelta = vuelta + 1
	if not suave then duro = true end
end
-- 1.8.7 (1): «fresco» (el que pide el comerciante al abrirse, Comodidades, Hoy) solo repite el análisis si algo pudo
-- cambiar desde el último: tus bolsas, tu equipo, tu nivel o los precios. Antes cada visita al comerciante lo repetía.
local tocadas = true
function S.Tocar() tocadas = true end
function S.Fresco() if tocadas then S.Invalidar() end end
local Respiro = N.Respiro or function() end

-- ¿Se puede sugerir venderlo aunque no sea chatarra? Solo cuando se sabe
-- que no vale más de otra forma: equipo que no es mejora (el verde, si está
-- ligado o la subasta lo paga menos), chatarra blanca y materiales que
-- ninguna receta tuya usa y que en la subasta valen menos (sin precio de la
-- subasta, un material no se sugiere: puede valer más).
local function vendible(e, q, link, c)
	if type(e) ~= "table" then return false end
	q = q or 1
	local cl, sub = e.clase, e.subclase
	if O.EsEquipo(e) then
		if esMejora(link) then return false end
		return q <= 1 or (q == 2 and c ~= nil and (c.ligado or c.subasta ~= nil))
	end
	if cl == 15 and sub == 0 then return q <= 1 end
	if cl == 7 then return c ~= nil and c.subasta ~= nil and not c.receta and q <= 1 end
	return false
end

local function analizar()
	local C = C_Container
	local Mk = marcas()
	local CM = comercio()
	local libres, total = S.Espacio()
	local grupos, orden = {}, {}
	if C then
		for _, bolsa in ipairs(ORIGEN) do
			Respiro() -- (1.8.2, 3: fuera de un trabajo por partes no hace nada)
			for s = 1, N.BolsaCasillas(bolsa) do -- 1.8.4 (extra 1): la lectura de todos
				local info = N.BolsaInfo(bolsa, s)
				local id = type(info) == "table" and M.Num(info.itemID)
				if id then
					local g = grupos[id]
					if not g then
						local mision = false
						local qi = M.Llamar(C.GetContainerItemQuestInfo, bolsa, s)
						if type(qi) == "table" then mision = (M.Leer(qi.isQuestItem) or M.Num(qi.questID)) and true or false end
						g = { id = id, cantidad = 0, casillas = 0, q = M.Num(info.quality), link = M.Texto(info.hyperlink),
							sinValor = M.Leer(info.hasNoValue) and true or false, mision = mision }
						grupos[id] = g
						orden[#orden + 1] = g
					end
					g.cantidad = g.cantidad + (M.Num(info.stackCount) or 1)
					g.casillas = g.casillas + 1
				end
			end
		end
	end
	local vender, conservar, tirar = {}, {}, {}
	local valorVenta, casillasVenta, sinMarcar = 0, 0, 0
	local sinPrecio = 0 -- 1.8.7 (3)
	for _, g in ipairs(orden) do
		Respiro() -- (1.8.2, 3: cada objeto con su consejo de Comercio y si es mejora: lo que pesa)
		local e = O.Info(g.id, g.link)
		g.nombre = e.nombre or (g.link and g.link:match("%[(.-)%]")) or ("#" .. g.id)
		-- 1.3.0: Mk.Get por M.Llamar (sin él, un motor sin Get dejaba vacía la sugerencia).
		local conservarlo = Mk and M.Llamar(Mk.Get, g.id) == "keep"
		-- 1.8.5 (encontrar 7): lo de una misión que ya entregaste (y nadie más pide) deja de ser «de misión»
		g.sobraMision = (g.mision or e.clase == 12) and M.SobraDeMisiones and M.SobraDeMisiones(g.id) or false
		local guardar = (Mk and (conservarlo or M.Leer(M.Llamar(Mk.Protected, g.id)))) or (g.mision and not g.sobraMision)
			or (e.clase == 12 and not g.sobraMision) or g.id == PIEDRA_HOGAR or guardaLaGuia(g.id)
		-- 1.3.9: con bolsas.separarEpicos, lo épico con candado (que nunca se
		-- vende) sí sale como «a la subasta» si su mejor destino es ese. Solo
		-- en «conservar»: el candado sigue sin dejarlo vender ni borrar.
		if guardar and not conservarlo and CM and (g.q or 0) >= 4 and M.Get("separarEpicos") and not g.mision
			and e.clase ~= 12 and g.id ~= PIEDRA_HOGAR and not guardaLaGuia(g.id) and not g.sinValor then
			local c = M.Llamar(CM.Consejo, g.id, { link = g.link })
			if type(c) == "table" and c.mejor == "subastar" and (c.valor or 0) > 0 then
				g.valor = (c.valor or 0) * g.cantidad
				g.motivo = CM.TextoMejor and M.Llamar(CM.TextoMejor, c) or nil
				g.mejor, g.candado = c.mejor, true
				conservar[#conservar + 1] = g
			end
		end
		if not guardar then
			local basura = Mk and M.Leer(M.Llamar(Mk.Junk, g.id)) and true or false
			local conocido = precioConocido(g.id)
			local venta = conocido or 0
			-- 1.8.7 (3): un objeto cuyo precio el juego aún no ha dado no es «nada que vender»: se pide y se cuenta.
			if conocido == nil and not g.sinValor then
				sinPrecio = sinPrecio + 1
				local Cl = N.Cliente
				if Cl and Cl.PedirObjeto then N.Intentar("bolsas.sugerencias", Cl.PedirObjeto, g.id) end
			end
			-- 1.5.7 (P1): lo gris (o la basura marcada, común o menos) que el
			-- comerciante no compra: solo sirve tirarlo y no pierdes nada. Va primero.
			if g.sobraMision then
				-- (se vende si el comerciante lo compra; si no, solo sirve tirarlo)
				g.motivo = L["De una misión que ya entregaste"]
				if g.sinValor or conocido == 0 then
					g.tirar, g.chatarra, g.valor = true, true, 0
					tirar[#tirar + 1] = g
				elseif conocido then
					g.chatarra, g.valor = true, venta * g.cantidad
					vender[#vender + 1] = g
				end
			elseif (g.q == 0 or (basura and (g.q or 1) <= 1)) and (g.sinValor or conocido == 0) then
				g.tirar, g.chatarra, g.valor = true, true, 0
				tirar[#tirar + 1] = g
			elseif (g.q == 0 or basura) and not g.sinValor and venta > 0 then
				g.chatarra, g.valor = true, venta * g.cantidad
				vender[#vender + 1] = g
			elseif not g.sinValor and venta > 0 then
				local c = CM and M.Llamar(CM.Consejo, g.id, { link = g.link }) or nil
				-- 1.9.8: el montón entero (Comercio/Monton.lua): lo que no paga la subasta, al comerciante o a juntar más
				if type(c) == "table" and CM.ConsejoMonton then c = M.Llamar(CM.ConsejoMonton, c, g.cantidad) or c end
				if type(c) == "table" and c.mejor ~= "vender" and c.mejor ~= "guardar" and (c.valor or 0) > 0 then
					g.valor = (c.valor or 0) * g.cantidad
					g.motivo = CM.TextoMejor and M.Llamar(CM.TextoMejor, c) or nil
					g.mejor = c.mejor -- 1.3.8: «Separar» (Separar.lua) marca lo de la subasta
					conservar[#conservar + 1] = g
				elseif type(c) == "table" and c.junta then
					g.valor, g.motivo, g.mejor = venta * g.cantidad, c.motivo, c.mejor
					conservar[#conservar + 1] = g
				elseif vendible(e, g.q, g.link, type(c) == "table" and c or nil) and (CM == nil or type(c) ~= "table" or c.mejor == "vender") then
					g.valor = venta * g.cantidad
					vender[#vender + 1] = g
				end
			end
		end
	end
	table.sort(vender, function(a, b)
		if a.chatarra ~= b.chatarra then return a.chatarra and true or false end
		local va, vb = a.valor / max(1, a.casillas), b.valor / max(1, b.casillas)
		if va ~= vb then return va < vb end
		return tostring(a.nombre) < tostring(b.nombre)
	end)
	table.sort(conservar, function(a, b) return (a.valor or 0) > (b.valor or 0) end)
	-- Lo que se tira: lo que más casillas te devuelve primero.
	table.sort(tirar, function(a, b)
		if a.casillas ~= b.casillas then return a.casillas > b.casillas end
		return tostring(a.nombre) < tostring(b.nombre)
	end)
	for _, g in ipairs(vender) do
		valorVenta = valorVenta + g.valor
		casillasVenta = casillasVenta + g.casillas
		if not g.chatarra then sinMarcar = sinMarcar + 1 end
	end
	local umbral = M.Numero("avisoLibres", 0, 20)
	return {
		libres = libres, total = total, lleno = total > 0 and libres <= umbral,
		vender = vender, conservar = conservar, valorVenta = valorVenta, casillasVenta = casillasVenta,
		sinMarcar = sinMarcar, conComercio = CM ~= nil, sinPrecio = sinPrecio,
		-- 1.5.7 (P1): lo que solo se tira y lo primero de todo (el aviso, el
		-- botón de Comodidades y Hoy nombran este mismo objeto).
		tirar = tirar, primero = tirar[1] or vender[1],
	}
end

local VACIO = { libres = 0, total = 0, lleno = false, vender = {}, conservar = {}, tirar = {}, valorVenta = 0, casillasVenta = 0, sinMarcar = 0 }

-- (1.8.2, 3: cuántos análisis van a medias, en pausa hasta el siguiente cuadro)
local enCurso = 0
function S.Estado()
	-- 1.8.2 (3): uno a la vez. Si otro trabajo por partes ya lo lleva a medias (el botón de Comodidades y el aviso
	-- se piden juntos al cambiar las bolsas), éste espera a que acabe y usa el mismo, en vez de empezar otro.
	while enCurso > 0 and (sucio or not cache) and N.EnTrabajo and N.EnTrabajo() do
		local t = GetTime and GetTime()
		N.OtroCuadro()
		if not t or GetTime() == t then break end -- (no pudo esperar: lo hace él)
	end
	if sucio and cache and not duro and ultimoAnalisis and enCurso == 0 then
		local ahora = GetTime and GetTime() or 0
		local falta = S.REPOSO - (ahora - ultimoAnalisis)
		if falta > 0 then
			if not esperaReposo then
				esperaReposo = true
				N.Despues(falta + 0.05, function()
					esperaReposo = false
					if sucio then M.Avisar("SUGERENCIAS") end
				end)
			end
			S.reposos = (S.reposos or 0) + 1
			return cache
		end
	end
	if sucio or not cache then
		-- 1.8.2 (3): N.LlamarCediendo es pcall, y dentro de un trabajo por partes deja que el análisis siga en otro cuadro
		local antes = vuelta
		S.analisis = (S.analisis or 0) + 1 -- 1.8.7 (1): cuántos análisis completos van (la prueba lo cuenta)
		tocadas = false
		duro = false
		ultimoAnalisis = GetTime and GetTime() or 0
		enCurso = enCurso + 1
		local ok, r = (N.LlamarCediendo or pcall)(analizar)
		enCurso = enCurso - 1
		if ok then cache = r else
			cache = VACIO
			N.Error(r)
		end
		if vuelta == antes then sucio = false end
	end
	return cache
end

-- 1.5.7 (P1): lo primero que conviene soltar y qué hacer con ello:
-- -> g | nil, "vender" (con el comerciante abierto) | "tirar" (gris, chatarra o
-- sin valor de venta) | "llevar" (al comerciante: vale algo y no es chatarra).
-- g = { id, nombre, cantidad, casillas, valor, link, chatarra, tirar }
function S.LoPrimero(est)
	est = est or S.Estado()
	local g = est.primero
	if not g then return nil end
	if g.tirar then return g, "tirar" end
	if S.ComercianteAbierto() then return g, "vender" end
	if g.chatarra then return g, "tirar" end
	return g, "llevar"
end

-- "Lino ×12, Garra rota ×3 y 2 más" (hasta `n` nombres).
function S.Nombres(lista, n)
	n = n or 3
	local partes = {}
	for i = 1, min(#lista, n) do
		local g = lista[i]
		partes[#partes + 1] = g.cantidad > 1 and format("%s \195\151%d", g.nombre, g.cantidad) or g.nombre
	end
	local texto = table.concat(partes, ", ")
	if #lista > n then texto = format(L["%s y %d más"], texto, #lista - n) end
	return texto
end

-- Las líneas del cuadro de información: una por objeto, con su valor.
function S.Lineas(lista, n)
	local out = {}
	for i = 1, min(#lista, n or 12) do
		local g = lista[i]
		local nombre = g.cantidad > 1 and format("%s \195\151%d", g.nombre, g.cantidad) or g.nombre
		local extra = g.motivo and ("  ·  " .. g.motivo) or ""
		out[#out + 1] = nombre .. "  ·  " .. N.Dinero(g.valor or 0, true) .. extra
	end
	if #lista > (n or 12) then out[#out + 1] = format(L["y %d más"], #lista - (n or 12)) end
	return out
end

---------------------------------------------------------------------------
-- Acciones (siempre tras un clic)
---------------------------------------------------------------------------

local comercianteAbierto = false
function S.ComercianteAbierto() return comercianteAbierto end

-- Marca como chatarra lo sugerido para vender que todavía no lo es.
function S.MarcarChatarra()
	local Mk = marcas()
	if not (Mk and Mk.Set) then
		N.Imprimir(L["No pude marcarlo: falta la parte principal de Alfa. Revisa que «Alfa» esté activado en tu lista de addons."])
		return 0
	end
	local est = S.Estado()
	local marcados = {}
	for _, g in ipairs(est.vender) do
		if not g.chatarra then
			M.Llamar(Mk.Set, g.id, "junk")
			marcados[#marcados + 1] = g
		end
	end
	S.Invalidar()
	if #marcados > 0 then
		local C = M.Comodidades()
		local vende = C and C.On and M.Leer(M.Llamar(C.On, "sellJunk"))
		N.Imprimir(format(vende and L["Marcaste como chatarra: %s. Se vende sola al hablar con un comerciante."]
			or L["Marcaste como chatarra: %s. Véndela con «Vender la chatarra» en el comerciante."], S.Nombres(marcados, 6)))
	end
	M.Avisar("SUGERENCIAS")
	return #marcados
end

-- 1.4.9: por «Buscar cerca» de Alfa (AlfaCerca, Alfa_Rutas/Cerca.lua: el más
-- cercano por tiempo de camino, con la flecha), no por el Nav.nearby del motor.
local function irA(clase)
	local Ce = rawget(_G, "AlfaCerca")
	if not (type(Ce) == "table" and type(Ce.Ir) == "function") then
		N.Imprimir(L["No pude buscar el lugar más cercano. Prueba de nuevo en un momento; si sigue, /alfa diagnostico lo revisa."])
		return false
	end
	return M.Llamar(Ce.Ir, clase) and true or false
end

function S.LlevarComerciante() return irA("vendor") end
function S.LlevarBanco() return irA("bank") end

-- La chatarra que se puede vender ahora (la regla del motor). -> lista, valor
local function chatarraAhora()
	local C = M.Comodidades()
	local junkAt = C and C.BasuraEn
	local C = C_Container
	local lista, valor = {}, 0
	if type(junkAt) ~= "function" or not C then return lista, 0 end
	for _, bolsa in ipairs(ORIGEN) do
		for s = 1, M.Num(M.Llamar(C.GetContainerNumSlots, bolsa)) or 0 do
			local id, cantidad, precio = M.Llamar(junkAt, bolsa, s)
			id = M.Num(id)
			-- 1.3.8: lo que tiene candado nunca se vende (Candado.lua; el motor ya lo salta).
			if id and M.Candado and M.Candado.TieneCasilla(bolsa, s) then id = nil end
			if id then
				-- 1.3.1: con su precio, para sumar al vender solo lo que de verdad se vendió.
				lista[#lista + 1] = { bolsa, s, id, precio = M.Num(precio) or 0 }
				valor = valor + (M.Num(cantidad) or 1) * (M.Num(precio) or 0)
			end
		end
	end
	return lista, valor
end
S.ChatarraAhora = chatarraAhora

function S.Vendiendo() return M.Vendiendo() end

-- 1.5.6 (L1): con la única venta de Alfa (M.Vender): una sola línea en el chat.
function S.VenderChatarra()
	if M.Vendiendo() then
		M.CancelarVenta()
		return
	end
	if not comercianteAbierto then
		N.Imprimir(L["Para vender, habla con un comerciante."])
		return
	end
	local lista = chatarraAhora()
	if #lista == 0 then
		N.Imprimir(L["No llevas chatarra para vender."])
		return
	end
	-- La regla de la venta sola, y el candado otra vez justo antes (pudiste
	-- ponérselo mientras tanto).
	local Cm = M.Comodidades()
	local regla = Cm and Cm.BasuraEn
	M.Vender(lista, {
		motivo = "chatarra",
		releer = function(bolsa, casilla)
			if M.Candado and M.Candado.TieneCasilla(bolsa, casilla) then return nil end
			if type(regla) ~= "function" then return nil end
			return regla(bolsa, casilla)
		end,
		alAvanzar = function() M.Avisar("LOTE", "vender") end,
		alTerminar = function()
			S.Invalidar()
			M.Avisar("SUGERENCIAS")
			M.Avisar("LOTE", "vender")
		end,
	})
end

---------------------------------------------------------------------------
-- 1.5.7 (P1): las bolsas casi llenas, con una sola voz. Antes eran dos
-- avisos (al quedar avisoLibres casillas y, aparte, al quedar 2) y el botón
-- de Comodidades con su propio umbral (qol.bagsLow) y su propio criterio: el
-- aviso decía «vender» una cosa y el botón «tirar» otra. Ahora:
--   * un criterio: S.LoPrimero (lo que el comerciante no compra, luego la
--     chatarra, luego lo demás que solo vale para el comerciante; siempre por
--     lo que te dan por casilla);
--   * un umbral: avisoLibres. El aviso sale al cruzarlo; al llegar a 0 se
--     repite una sola vez; y si empeora, como mucho uno cada 10 minutos;
--   * su acción es la mano para hacer lugar: «Vender (N)» con el comerciante
--     abierto; si no, «Hacer lugar» (el botón de Comodidades sobre el mismo
--     objeto que nombra) y «Llévame al comerciante».
---------------------------------------------------------------------------

local estabaLleno, ultimoAviso, pendiente = false, 0, false
local avisoCero, avisoPendiente, libresAvisadas = false, false, nil

local function nombreDe(g)
	return g.cantidad > 1 and format("%s \195\151%d", g.nombre, g.cantidad) or g.nombre
end

-- 1.8.7 (3): «nada que vender» solo si de verdad se miró todo: con precios que el juego aún no da, lo dice.
function S.SinNada(est)
	local n = est and est.sinPrecio or 0
	if n > 0 then
		return N.Plural(n, L["Aún no sé el precio de %d objeto: lo estoy pidiendo."], L["Aún no sé el precio de %d objetos: los estoy pidiendo."])
	end
	return L["No llevas nada que convenga vender: guarda algo en el banco."]
end

-- 1.8.7 (2): lo primero que soltar, con su precio, en una frase corta para la franja de tus bolsas.
-- -> texto | nil
function S.PrimeroCorto(est)
	local g = est and est.primero
	if not g then return nil end
	if g.tirar then return format(L["Primero: %s (no se vende)"], nombreDe(g)) end
	return format(L["Primero: %s · %s"], nombreDe(g), N.Dinero(g.valor or 0, true))
end

-- Lo que dicen el aviso, la franja de la página y el globo del botón de Comodidades.
local function textoAviso(est)
	local base = est.libres == 0 and L["Ya no te queda ninguna casilla libre."]
		or est.libres == 1 and L["Te queda 1 casilla libre."]
		or format(L["Te quedan %d casillas libres."], est.libres)
	local g = est.primero
	if not g then return base .. " " .. S.SinNada(est) end
	local texto
	if g.tirar then
		texto = base .. " " .. format(L["Lo primero que puedes tirar: %s (el comerciante no lo compra)."], nombreDe(g))
	else
		texto = base .. " " .. format(L["Lo primero que puedes soltar: %s (%s)."], nombreDe(g), N.Dinero(g.valor or 0, true))
	end
	local n = #est.vender
	if n > (g.tirar and 0 or 1) then
		texto = texto .. " " .. format(n == 1 and L["En total, %d cosa por unos %s."] or L["En total, %d cosas por unos %s."], n, N.Dinero(est.valorVenta, true))
	end
	return texto
end
S.TextoAviso = textoAviso
S.TextoCasi = textoAviso

-- 1.3.3: una sola voz. Lo que se dice (por Lya o por aquí) queda en
-- AlfaNucleo.dichosSesion[id] = GetTime(). Si ya se dijo hace menos de
-- DICHO_SEG, no se repite (lo que empeora, como llegar a 0 o lo urgente, sí).
local DICHO_SEG = 600
local function dicho(id)
	local t = rawget(N, "dichosSesion")
	local cuando = type(t) == "table" and tonumber(t[id]) or nil
	return cuando ~= nil and ((GetTime and GetTime() or 0) - cuando) < DICHO_SEG
end
local function anotarDicho(id)
	local t = rawget(N, "dichosSesion")
	if type(t) ~= "table" then
		t = {}
		rawset(N, "dichosSesion", t)
	end
	t[id] = GetTime and GetTime() or 0
end
S.Dicho = dicho

function S.VerBolsas()
	if M.Bloqueado() then
		-- 1.4.8 (U26): si el juego no deja ahora, se abren al terminar la pelea.
		N.Imprimir(L["Lo abro en cuanto termine la pelea."])
		N.FueraDeCombate("bolsas.verBolsas", S.VerBolsas)
		return
	end
	local V = M.Ventana
	if V and V.MostrarBolsas then V.MostrarBolsas(true) end
end

-- «Hacer lugar»: el botón de Comodidades (AlfaBagButton) sobre lo primero.
-- Sin Comodidades, abre tus bolsas.
local function hacerLugarDeComodidades()
	local C = M.Comodidades()
	return C and type(C.HacerLugar) == "function" and C.HacerLugar or nil
end
function S.PuedeHacerLugar() return hacerLugarDeComodidades() ~= nil end
function S.HacerLugar()
	local f = hacerLugarDeComodidades()
	if not f then return S.VerBolsas() end
	local g, que = S.LoPrimero()
	if not (g and que == "tirar") then
		N.Imprimir(L["No llevas nada que convenga tirar: lo que queda vale algo con el comerciante."])
		return "nada"
	end
	return f(g.id)
end

-- El botón principal y el de al lado del aviso (y de la franja).
function S.Acciones(est)
	est = est or S.Estado()
	local chatarra = comercianteAbierto and #chatarraAhora() or 0
	if chatarra > 0 then
		return { texto = format(L["Vender (%d)"], chatarra), alClic = S.VenderChatarra }
	end
	local g, que = S.LoPrimero(est)
	if not g then return { texto = L["Llévame al banco"], alClic = S.LlevarBanco } end
	local llevar = not comercianteAbierto and { texto = L["Llévame al comerciante"], alClic = S.LlevarComerciante } or nil
	if que == "tirar" and S.PuedeHacerLugar() then
		return { texto = L["Hacer lugar"], alClic = S.HacerLugar }, llevar
	end
	return llevar or { texto = L["Ver bolsas"], alClic = S.VerBolsas }
end

local function avisar(est)
	if not (K and K.Aviso) then return end
	if dicho("bolsasLlenas") and est.libres > 0 then return end
	anotarDicho("bolsasLlenas")
	local accion, otra = S.Acciones(est)
	local texto = textoAviso(est)
	-- 1.5.7 (C3): si se llenan seguido (dos veces en la semana), además de hacer
	-- lugar, crecer: «Tu siguiente bolsa» (Siguiente.lua, sin cargar datos aquí). 1.9.8: va primero; el de siempre, al lado.
	local Sg = M.Siguiente
	if Sg and Sg.AlAvisar then
		local ok, op, r = pcall(Sg.AlAvisar)
		if ok and type(op) == "table" and type(r) == "table" then
			texto = texto .. " " .. format(L["Se llenan seguido: una bolsa de %d casillas te da %d más."], op.casillas, op.casillas - (r.chica or 0))
			local sig = { texto = L["Tu siguiente bolsa"], alClic = Sg.Mostrar }
			-- (con el comerciante enfrente y algo que venderle, vender va primero: hace lugar ahí mismo y junta para la bolsa)
			if comercianteAbierto and #chatarraAhora() > 0 then otra = sig else accion, otra = sig, accion end
		end
	end
	-- 1.3.3: id «bolsasLlenas»: el único aviso de bolsas (si Lya está a la vista, lo dice ella).
	K.Aviso({ id = "bolsasLlenas", titulo = est.libres == 0 and L["Tus bolsas están llenas"] or L["Tus bolsas se están llenando"],
		texto = texto, icono = "ic-bolsas", tono = "aviso", duracion = 10, accion = accion, sirve = "bolsas",
		acciones = otra and { otra } or nil })
	S.avisos = (S.avisos or 0) + 1
end

-- 1.3.3: al entrar al juego y tras /reload, lo de ahora es la base: bolsas
-- que ya venían llenas no se avisan al entrar, solo cuando se llenan jugando.
local BASE_SEG = 8
local baseHasta = (GetTime and GetTime() or 0) + 30
local function enBase() return (GetTime and GetTime() or 0) < baseHasta end

-- Anota cómo están sin avisar (la base).
local function tomarBase()
	local libres, total = S.Espacio()
	if not (total and total > 0) then return end
	estabaLleno = libres <= M.Numero("avisoLibres", 0, 20)
	avisoCero = libres == 0
	avisoPendiente = false
	libresAvisadas = estabaLleno and libres or nil
	if estabaLleno then ultimoAviso = GetTime and GetTime() or 0 end
	S.bases = (S.bases or 0) + 1
end
S.TomarBase = tomarBase

local function revisar()
	pendiente = false
	if enBase() then return tomarBase() end
	if not M.Get("avisoLleno") then
		estabaLleno, avisoPendiente = false, false
		return
	end
	-- 1.3.2: primero lo barato (cuántas casillas libres). Lejos del umbral no
	-- hay nada que avisar y el análisis completo (el consejo de Comercio de cada
	-- objeto) no se hace aquí: la ventana y la página lo piden al dibujarse.
	local libres, total = S.Espacio()
	if total > 0 and libres > M.Numero("avisoLibres", 0, 20) then
		S.analisisSaltados = (S.analisisSaltados or 0) + 1
		estabaLleno, avisoCero, avisoPendiente, libresAvisadas = false, false, false, nil
		return
	end
	local est = S.Estado()
	if not est.lleno then
		estabaLleno, avisoPendiente = false, false
		return
	end
	if est.libres > 0 then avisoCero = false end
	local ahora = GetTime and GetTime() or 0
	local cero = est.libres == 0 and not avisoCero
	local cruza = not estabaLleno
	local empeora = libresAvisadas ~= nil and est.libres < libresAvisadas and ahora - ultimoAviso >= CADA_AVISO
	estabaLleno = true
	if not (cero or cruza or empeora or avisoPendiente) then return end
	-- En combate no se avisa: se mira otra vez al salir (PLAYER_REGEN_ENABLED).
	if M.EnCombate() then avisoPendiente = true return end
	avisoPendiente = false
	if cero or ultimoAviso == 0 or ahora - ultimoAviso >= CADA_AVISO then
		ultimoAviso, libresAvisadas = ahora, est.libres
		if est.libres == 0 then avisoCero = true end
		avisar(est)
	end
end

-- 1.8.2 (3): el repaso tras un cambio en las bolsas, por partes (S.TOPE_MS ms por cuadro como mucho: con las bolsas
-- casi llenas, el análisis entero eran 29-35 ms en un cuadro en el juego). Uno a la vez: si llega otro cambio mientras
-- corre, se repasa otra vez al acabar.
S.TOPE_MS = 8
local repaso, otraVez = nil, false
function S.RevisarPorPartes()
	if repaso then
		otraVez = true
		return
	end
	if not N.EnPedazos then return revisar() end
	local acabo = false
	local j = N.EnPedazos(revisar, { tope = S.TOPE_MS, alAcabar = function()
		acabo, repaso = true, nil
		if otraVez then
			otraVez = false
			N.Despues(0, S.RevisarPorPartes)
		end
	end })
	if not acabo then repaso = j end
end

local function programar(seg, igual)
	-- 1.8.7 (1): abrir o cerrar al comerciante no cambia lo que llevas: el análisis de antes sigue valiendo
	-- (en el juego, cerrarlo repetía el análisis entero: ~28 ms). Lo que sí cambia (venderlo) llega por BAG_UPDATE_DELAYED.
	if not igual then S.Invalidar(true) end
	M.Avisar("SUGERENCIAS")
	if pendiente then return end
	pendiente = true
	M.Luego(seg or 1, S.RevisarPorPartes)
end

N.Evento("BAG_UPDATE_DELAYED", function() programar(1) end)
for _, ev in ipairs({ "BAG_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }) do
	N.Evento(ev, S.Tocar) -- 1.8.7 (1)
end
N.Escuchar("ALFA_EQUIPO", S.Tocar)
N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
	if inicial == true or recarga == true then
		baseHasta = (GetTime and GetTime() or 0) + BASE_SEG
		M.Luego(2, tomarBase)
	end
end)
N.Evento("PLAYER_REGEN_ENABLED", function() if not estabaLleno or avisoPendiente then programar(2) end end)
N.Evento("MERCHANT_SHOW", function() comercianteAbierto = true programar(1.5, true) end)
N.Evento("MERCHANT_CLOSED", function()
	comercianteAbierto = false
	programar(0.5, true)
end)
N.Escuchar("ITEM_MARKS", function() programar(0.2) end)
N.Escuchar("ALFA_COMERCIO", function() S.Tocar() programar(2) end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".avisoLibres" or ruta == M.ID .. ".avisoLleno" then
		estabaLleno = false
		programar(0.2)
	end
end)
-- 1.3.9: lo épico con candado en «Separar» cambia el análisis.
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".separarEpicos" or ruta == M.ID .. ".candadoAuto" then programar(0.2) end
end)
M.Escuchar("ITEM", function() S.Invalidar(true) end)

---------------------------------------------------------------------------
-- 1.5.7 (P1): para los demás módulos (el botón de Comodidades y Hoy nombran
-- lo mismo que el aviso).
--   AlfaBolsas.LoPrimero() -> { id, nombre, cantidad, casillas, valor, tirar, chatarra } | nil, accion
--       accion: "vender" | "tirar" | "llevar"
--   AlfaBolsas.TextoAviso() -> el texto del aviso (lo dice también el globo del botón)
--   AlfaBolsas.Umbral() -> casillas libres a las que se avisa (bolsas.avisoLibres)
---------------------------------------------------------------------------
AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.LoPrimero = function(fresco)
	if fresco then S.Fresco() end
	local g, que = S.LoPrimero()
	if not g then return nil end
	return { id = g.id, nombre = g.nombre, cantidad = g.cantidad, casillas = g.casillas, valor = g.valor,
		tirar = g.tirar and true or false, chatarra = g.chatarra and true or false }, que
end
AlfaBolsas.TextoAviso = function() return textoAviso(S.Estado()) end
AlfaBolsas.Umbral = function() return M.Numero("avisoLibres", 0, 20) end
AlfaBolsas.Avisa = function() return M.Get("avisoLleno") and true or false end
-- 1.7.0 (E7, Comercio/AlVender.lua): lo que se puede vender sin perder nada (la lista «vender» de
-- arriba: ni mejoras, ni lo protegido, ni lo de misiones o de tu guía), para la tarjeta del comerciante.
--   AlfaBolsas.ParaVender(fresco) -> { { id, nombre, cantidad, casillas, valor, chatarra }, ... }
AlfaBolsas.ParaVender = function(fresco)
	if fresco then S.Fresco() end
	local out = {}
	for _, g in ipairs(S.Estado().vender or {}) do
		out[#out + 1] = { id = g.id, nombre = g.nombre, cantidad = g.cantidad, casillas = g.casillas, valor = g.valor,
			chatarra = g.chatarra and true or false }
	end
	return out
end
