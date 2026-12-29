-- Alfa - Comercio: subastar fácil (toxic3000 / La Jauría). GPL-3.0. 1.2.9.
--
-- Con la casa de subastas abierta y un objeto puesto en la pestaña de vender,
-- un panel de Alfa junto a la ventana dice el precio sugerido (el más bajo que
-- viste: escaneo completo o tus búsquedas, Precios.lua), el historial de ese
-- objeto (un precio por día, los últimos 14) con su más bajo, su promedio y su
-- más alto, y un aviso si tu precio queda muy por debajo de lo que vale
-- (comercio.precioBajo, en %). Solo se ve: Alfa nunca pone ni cambia precios
-- ni publica nada (la venta es tu clic en el botón del juego).
--
-- La ventana de la subasta no viene en referencia/ (se carga a pedido): sus
-- piezas se leen con cuidado y con pcall, y si alguna falta el panel no sale.
--   AuctionHouseFrame.CommoditiesSellFrame / .ItemSellFrame (la que se ve):
--     :GetItem() -> ItemLocation ; C_Item.GetItemID(itemLocation)
--       (ItemDocumentation.lua) ; precio: :GetUnitPrice(), :GetBuyoutAmount()
--       o .PriceInput:GetAmount().
-- El panel cuelga de la capa de Alfa y solo se ancla a la subasta, como la
-- barra de Subasta.lua. Se mira cada medio segundo mientras la subasta está
-- abierta (nada corre con ella cerrada).
--
-- 1.7.0 (E8): un precio realista para publicar. Antes el sugerido era el más bajo visto, aunque fuera
-- una subasta suelta a la mitad de lo que piden las demás (un regalo que alguien se lleva en minutos).
-- Ahora 1 o 2 subastas muy por debajo del resto, y con poca cantidad, no cuentan: se dice el precio de
-- las demás (Ve.PrecioPublicar, con las 10 más baratas que viste). Y se dice cuánto hay a la venta: con
-- mucho, puede tardar o volver sin venderse (Alfa nunca dice que algo se vende rápido: no lo sabe).
-- 1.9.8: sin objeto puesto, el mismo panel enseña la lista de tu visita (Visita.lua).
--   Ve.ParaPublicar(id, n) -> precio c/u, lo que te queda por todo ya sin la comisión, fecha del precio | nil
--   Ve.PrecioPublicar(id) -> precio | nil, { cuantas, desde (cobre) } | nil (lo que no contó), aLaVenta, fecha

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, floor, max, min, format, tonumber = type, ipairs, math.floor, math.max, math.min, string.format, tonumber
local ESP = K.ESP
local DIA = 86400

local Ve = {}
M.Vender = Ve

local ANCHO, BARRAS = 260, 14
local panel, reloj
local estado -- lo último que se mostró: { id, precio, sugerido, bajo, ... }

local function encendido() return M.Ajuste("vender") ~= false end

local function llamar(obj, metodo, ...)
	if type(obj) ~= "table" or type(obj[metodo]) ~= "function" then return nil end
	local ok, a, b = pcall(obj[metodo], obj, ...)
	if ok then return a, b end
	return nil
end

local function secreto(v) return type(v) ~= "nil" and issecretvalue ~= nil and issecretvalue(v) and true or false end
local function num(v) if secreto(v) then return nil end return tonumber(v) end

-- La pestaña de vender que se ve: -> marco, "commodity" | "item"
local function ventaVisible()
	local AH = rawget(_G, "AuctionHouseFrame")
	if type(AH) ~= "table" or not (AH.IsShown and AH:IsShown()) then return nil end
	for _, par in ipairs({ { AH.CommoditiesSellFrame, "commodity" }, { AH.ItemSellFrame, "item" } }) do
		local f = par[1]
		if type(f) == "table" and f.IsShown and f:IsShown() then return f, par[2] end
	end
	return nil
end

local function objetoDe(f)
	local loc = llamar(f, "GetItem")
	if type(loc) ~= "table" then return nil end
	local CI = C_Item
	if CI and CI.DoesItemExist then
		local ok, hay = pcall(CI.DoesItemExist, loc)
		if ok and hay == false then return nil end
	end
	if CI and CI.GetItemID then
		local ok, id = pcall(CI.GetItemID, loc)
		if ok and num(id) then return num(id) end
	end
	return nil
end

local function precioDe(f)
	local p = num(llamar(f, "GetUnitPrice")) or num(llamar(f, "GetBuyoutAmount"))
	if not p and type(f.PriceInput) == "table" then p = num(llamar(f.PriceInput, "GetAmount")) end
	if p and p > 0 then return p end
	return nil
end

---------------------------------------------------------------------------
-- El historial de un objeto (Precios.lua guarda un precio por día)
---------------------------------------------------------------------------

-- -> { { dia, precio }, ... } (el más viejo primero), bajo, promedio, alto
function Ve.Historial(id)
	local r = M.Reino()
	local s = r.h[id]
	local lista = {}
	if type(s) ~= "string" then return lista end
	local suma, bajo, alto = 0, nil, nil
	for _, e in ipairs(M.LeerHistoria(s)) do
		local p = e[2]
		lista[#lista + 1] = e
		suma = suma + p
		if not bajo or p < bajo then bajo = p end
		if not alto or p > alto then alto = p end
	end
	if #lista == 0 then return lista end
	return lista, bajo, floor(suma / #lista + 0.5), alto
end

Ve.SUELTAS = 2          -- cuántas subastas baratas pueden no contar
Ve.SALTO = 0.7          -- «muy por debajo»: menos del 70 % de la siguiente
Ve.SUELTAS_PARTE = 0.25 -- y entre ellas, no más de esta parte de lo que hay en las 10 más baratas
Ve.MUCHO_PILAS = 10     -- «hay mucho»: 10 pilas o más (10 piezas si no se apila)

function Ve.PrecioPublicar(id)
	local sug, fecha, cantidad = M.PrecioSubasta(id)
	if not sug then return nil end
	local l = M.Escalera(id)
	local total = 0
	for _, e in ipairs(l) do total = total + (e[2] or 0) end
	local aLaVenta = max(tonumber(cantidad) or 0, total)
	-- (la escalera vale si es de la misma lectura: su primer precio es el sugerido)
	if #l < 3 or math.abs(l[1][1] - sug) > sug * 0.02 then return sug, nil, aLaVenta, fecha end
	for k = min(Ve.SUELTAS, #l - 2), 1, -1 do
		local pocas = 0
		for i = 1, k do pocas = pocas + (l[i][2] or 0) end
		if l[k][1] < l[k + 1][1] * Ve.SALTO and pocas <= total * Ve.SUELTAS_PARTE then
			return l[k + 1][1], { cuantas = pocas, desde = l[1][1] }, aLaVenta, fecha
		end
	end
	return sug, nil, aLaVenta, fecha
end

function Ve.ParaPublicar(id, n)
	local precio, _, _, fecha = Ve.PrecioPublicar(id)
	if not precio then return nil end
	return precio, (M.NetoSubasta(precio) or 0) * (n or 1), fecha
end

-- ¿Hay mucho a la venta? (por pilas de lo que se apila; sin saberlo, por piezas)
function Ve.HayMucho(id, aLaVenta)
	local info = M.InfoObjeto and M.InfoObjeto(id)
	local pila = type(info) == "table" and tonumber(info.pila) or 1
	return (aLaVenta or 0) >= Ve.MUCHO_PILAS * max(1, pila or 1)
end

function Ve.ObjetoPuesto()
	local f = ventaVisible()
	return f and objetoDe(f) or nil
end

-- El estado del objeto en venta: -> { id, precio, sugerido, fecha, viejo, bajo, historia } | nil
function Ve.Leer()
	if not (encendido() and M.SubastaAbierta()) then return nil end
	local f = ventaVisible()
	if not f then return nil end
	local id = objetoDe(f)
	if not id then return nil end
	local e = { id = id, precio = precioDe(f) }
	local sug, sueltas, aLaVenta, fecha = Ve.PrecioPublicar(id)
	e.sugerido, e.fecha = sug, fecha
	e.sueltas = sueltas
	if sug and (aLaVenta or 0) > 0 and Ve.HayMucho(id, aLaVenta) then e.mucho = aLaVenta end
	e.viejo = sug and M.Viejo(fecha) or false
	e.historia, e.minimo, e.promedio, e.maximo = Ve.Historial(id)
	-- 1.4.3 (plan 56): sube, baja o estable (tus lecturas de estos días).
	if M.TextoTendencia then e.tendencia, e.tonoTendencia, e.fraccion = M.TextoTendencia(id) end
	-- 1.4.2: el último precio que le pusiste (Subastas.lua).
	if M.Subastas then e.ultimo, e.ultimoT = M.Subastas.UltimoPrecio(id) end
	-- Un precio para comparar: el sugerido o, sin él, el promedio de los días.
	local ref = sug or e.promedio
	local umbral = (tonumber(M.Ajuste("precioBajo")) or 30) / 100
	if e.precio and ref and ref > 0 and e.precio < ref * (1 - umbral) then
		e.bajo = (ref - e.precio) / ref
	end
	-- 1.8.7 (C10): lo que te queda de verdad. Con el precio que pusiste (o el sugerido), por unidad y ya sin la comisión
	-- (M.NetoSubasta), contra lo que te daría el comerciante: si el comerciante da más, se dice (la subasta no siempre gana).
	local base = e.precio or e.sugerido
	if base and M.NetoSubasta then
		e.neto = M.NetoSubasta(base)
		local info = M.InfoObjeto and M.InfoObjeto(id)
		local venta = type(info) == "table" and tonumber(info.venta) or 0
		if venta > 0 then e.comerciante = venta end
	end
	return e
end

---------------------------------------------------------------------------
-- El panel
---------------------------------------------------------------------------

local function crear()
	if panel then return panel end
	local AH = rawget(_G, "AuctionHouseFrame")
	if type(AH) ~= "table" then return nil end
	panel = CreateFrame("Frame", nil, K.Raiz())
	if AH.GetFrameStrata then panel:SetFrameStrata(AH:GetFrameStrata()) end
	panel:SetWidth(ANCHO)
	if panel.SetClampedToScreen then panel:SetClampedToScreen(true) end
	panel.caja = K.Caja(panel, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	panel.Marca = K.Marca(panel, K.CORTE.panel, "acento")
	panel.Icono = K.Icono(panel, "ic-comercio", 18, "acento")
	panel.Icono:SetPoint("TOPLEFT", panel, "TOPLEFT", ESP.m, -ESP.m)
	panel.Titulo = K.Texto(panel, "encabezado", "texto")
	panel.Titulo:SetPoint("LEFT", panel.Icono, "RIGHT", ESP.s, 0)
	K.Escribir(panel.Titulo, L["Precio sugerido"])
	panel.Valor = K.Texto(panel, "cifra", "texto")
	panel.Tendencia = K.Texto(panel, "nota", "textoSuave") -- 1.4.3
	panel.Detalle = K.Texto(panel, "nota", "textoSuave")
	panel.Mucho = K.Texto(panel, "nota", "aviso") -- 1.7.0 (E8)
	panel.Aviso = K.Texto(panel, "nota", "aviso")
	panel.Ultima = K.Texto(panel, "nota", "textoSuave") -- 1.4.2
	panel.Neto = K.Texto(panel, "nota", "textoSuave") -- 1.8.7 (C10)
	panel.Historia = K.Texto(panel, "pequeno", "textoTenue")
	panel.Pie = K.Texto(panel, "pequeno", "textoTenue")
	panel.barras = {}
	for i = 1, BARRAS do
		local b = K.Plano(panel, "acento", "ARTWORK")
		b:SetWidth(floor((ANCHO - 2 * ESP.m) / BARRAS) - 2)
		panel.barras[i] = b
	end
	panel:SetScript("OnHide", function() estado = nil end)
	panel:Hide()
	return panel
end

local ALTO_BARRAS = 36

-- 1.4.5 (21): a la derecha de la subasta si cabe; si no, a su izquierda; si
-- tampoco, adentro, en su esquina de arriba a la derecha (bajo sus pestañas).
local function colocar(p)
	local AH = rawget(_G, "AuctionHouseFrame")
	if type(AH) ~= "table" then return end
	p:ClearAllPoints()
	local raiz = p:GetParent() or UIParent
	local s = K.num(AH.GetEffectiveScale and AH:GetEffectiveScale(), 1) / math.max(0.01, K.num(raiz.GetEffectiveScale and raiz:GetEffectiveScale(), 1))
	local der, izq = K.num(AH:GetRight(), 0) * s, K.num(AH:GetLeft(), 0) * s
	local ancho = K.num(raiz.GetWidth and raiz:GetWidth(), 0)
	if ancho <= 0 then ancho = K.num(GetScreenWidth and GetScreenWidth(), 1920) end
	if der + 4 + ANCHO <= ancho then
		p:SetPoint("TOPLEFT", AH, "TOPRIGHT", 4, -24)
	elseif izq - 4 - ANCHO >= 0 then
		p:SetPoint("TOPRIGHT", AH, "TOPLEFT", -4, -24)
	else
		p:SetPoint("TOPRIGHT", AH, "TOPRIGHT", -8, -60)
	end
end
Ve.Crear, Ve.Colocar = crear, colocar
-- 1.9.8: lo de un objeto se esconde mientras se ve la lista de la visita, y al revés.
function Ve.SoloLista(p, si)
	if not si then
		if p.Visita then p.Visita:Hide() end
		K.Escribir(p.Titulo, L["Precio sugerido"])
		return
	end
	for _, k in ipairs({ "Valor", "Tendencia", "Detalle", "Mucho", "Aviso", "Ultima", "Neto", "Historia", "Pie" }) do p[k]:Hide() end
	for _, b in ipairs(p.barras) do b:Hide() end
	estado = nil
end
local function pintar(e)
	local p = crear()
	if not p then return end
	Ve.SoloLista(p, false)
	local tw = ANCHO - 2 * ESP.m
	local y = ESP.m + 20 + ESP.s
	local function poner(fs, texto, lineas)
		K.Escribir(fs, texto or "")
		if (texto or "") == "" then fs:Hide() return end
		fs:Show()
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", p, "TOPLEFT", ESP.m, -y)
		y = y + K.Parrafo(fs, tw, lineas or 3) + ESP.s
	end
	poner(p.Valor, e.sugerido and M.Dinero(e.sugerido) or "—", 1)
	poner(p.Tendencia, e.tendencia, 2)
	if e.tendencia then K.ColorTexto(p.Tendencia, e.tonoTendencia or "textoSuave") end
	local detalle
	if e.sugerido then
		if e.sueltas then
			detalle = format(e.sueltas.cuantas == 1 and L["Lo que piden las demás, %s. Sin contar %d suelta a %s: es mucho más barata."]
				or L["Lo que piden las demás, %s. Sin contar %d sueltas desde %s: son mucho más baratas."], M.Hace(e.fecha), e.sueltas.cuantas, M.Dinero(e.sueltas.desde))
		else
			detalle = format(L["El más bajo que viste, %s."], M.Hace(e.fecha))
		end
		if e.viejo then detalle = detalle .. " " .. L["Es viejo: escanea para tenerlo al día."] end
	else
		detalle = L["Aún no conozco su precio. Al buscarlo o escanear, Alfa lo aprende."]
	end
	poner(p.Detalle, detalle, 4)
	poner(p.Mucho, e.mucho and format(L["Hay %d a la venta: puede tardar en venderse o volver por el buzón."], e.mucho) or nil)
	-- 1.4.2: «La última vez lo pusiste a 1o 20p c/u, hace 3 d.»
	poner(p.Ultima, e.ultimo and format(L["La última vez lo pusiste a %s c/u, %s."], M.Dinero(e.ultimo), M.Hace(e.ultimoT)) or nil)
	-- 1.8.7 (C10): lo que te queda tras la comisión, o que el comerciante da más.
	if e.neto and e.neto > 0 then
		if e.comerciante and e.comerciante > e.neto then
			poner(p.Neto, format(L["Ojo: el comerciante te da %s c/u y aquí te quedarían %s."], M.Dinero(e.comerciante), M.Dinero(e.neto)))
			K.ColorTexto(p.Neto, "aviso")
		else
			poner(p.Neto, format(L["Si se vende a ese precio, te quedan unos %s c/u tras la comisión."], M.Dinero(e.neto)))
			K.ColorTexto(p.Neto, "textoSuave")
		end
	else
		poner(p.Neto, nil)
	end
	if e.bajo then
		poner(p.Aviso, format(L["¡Ojo! Tu precio está %d %% por debajo de lo que vale."], floor(e.bajo * 100 + 0.5)))
	else
		poner(p.Aviso, nil)
	end
	-- Las barras de los últimos días.
	local h = e.historia or {}
	local alto = e.maximo or 0
	local desde = max(1, #h - BARRAS + 1)
	local bw = floor(tw / BARRAS)
	for i = 1, BARRAS do
		local b = p.barras[i]
		local dato = h[desde + i - 1]
		if dato and alto > 0 and #h >= 2 then
			local bh = max(2, floor(ALTO_BARRAS * dato[2] / alto + 0.5))
			b:SetHeight(bh)
			b:ClearAllPoints()
			b:SetPoint("BOTTOMLEFT", p, "TOPLEFT", ESP.m + (i - 1) * bw, -(y + ALTO_BARRAS))
			K.ColorPlano(b, (desde + i - 1) == #h and "acento" or "lineaFuerte")
			b:Show()
		else
			b:Hide()
		end
	end
	if #h >= 2 then
		y = y + ALTO_BARRAS + ESP.s
		poner(p.Historia, format(#h == 1 and L["%d día: más bajo %s · promedio %s · más alto %s"] or L["%d días: más bajo %s · promedio %s · más alto %s"], #h, M.Dinero(e.minimo), M.Dinero(e.promedio), M.Dinero(e.maximo)))
	elseif #h == 1 then
		poner(p.Historia, L["Un solo día de precios: el historial crece con cada escaneo o búsqueda."])
	else
		poner(p.Historia, L["Sin historial todavía."])
	end
	poner(p.Pie, L["Alfa solo te sugiere: el precio lo pones tú."], 2)
	p:SetHeight(y + ESP.s)
	colocar(p)
	p:Show()
end

local function ocultar()
	estado = nil
	if panel then panel:Hide() end
end

function Ve.Refrescar()
	local e = Ve.Leer()
	if M.Visita and M.Visita.Mostrar(e and e.id) then return end
	if not e then return ocultar() end
	local clave = table.concat({ e.id, e.precio or 0, e.sugerido or 0, #(e.historia or {}), e.bajo and 1 or 0, M.version or 0, e.ultimo or 0, e.tendencia or "",
		e.sueltas and e.sueltas.cuantas or 0, e.mucho or 0, e.neto or 0, e.comerciante or 0 }, ":")
	if estado and estado.clave == clave and panel and panel:IsShown() then return end
	-- 1.3.8: un objeto con candado (Alfa_Bolsas, Candado.lua) en la subasta: un aviso.
	if not (estado and estado.id == e.id) and AlfaBolsas and AlfaBolsas.AvisarCandado then
		pcall(AlfaBolsas.AvisarCandado, e.id, nil, "subasta")
	end
	e.clave = clave
	estado = e
	pintar(e)
end

function Ve.Estado() return estado end
function Ve.Panel() return panel end

local function parar()
	if reloj then reloj:Cancel() reloj = nil end
	ocultar()
end

local function empezar()
	if not encendido() then return parar() end
	-- 1.4.1: un reloj que ya no corre (otra tarea con la misma clave lo quitó) se rehace.
	if reloj and reloj.IsCancelled and reloj:IsCancelled() then reloj = nil end
	if not reloj then
		reloj = N.Ticker("comercio.vender", 0.5, function() M.Seguro(Ve.Refrescar) end)
	end
	Ve.Refrescar()
end

-- Un error del panel no corta la subasta.
function M.Seguro(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then N.Error(err) end
	return ok
end

N.Evento("AUCTION_HOUSE_SHOW", function() N.Una("comercio.venderAbrir", 0.2, empezar) end) -- 1.3.7: reloj de Alfa
N.Evento("AUCTION_HOUSE_CLOSED", parar)
N.Escuchar("SETTING_CHANGED", function(path)
	if path == M.ID .. ".vender" or path == M.ID .. ".precioBajo" then
		if M.SubastaAbierta() then empezar() else parar() end
	end
end)
