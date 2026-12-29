-- Alfa - Bolsas: tu siguiente bolsa (1.5.7, C3). toxic3000 / La Jauría. GPL-3.0.
--
-- En los primeros niveles las bolsas son el cuello de botella de todo (vender,
-- misiones, botín). El aviso de bolsas llenas (Sugerencias.lua) ayuda a hacer
-- lugar; esto ayuda a crecer: «Tus bolsas: 16, 6, 6, 8 y 10. Tu bolsa más chica
-- es de 6: la que la mejora por menos es la de 10 casillas, que vende <PNJ> en
-- <zona> (unos 85 de plata)», o la que haces con tu Sastrería, o la de la
-- subasta a su precio. Con «Llévame» o «Agregar a mi lista».
--
-- Los números salen de tus bolsas (del juego) y de los datos de Alfa
-- (AlfaDatos.Bolsas / Bolsa: casillas, nivel, quién la vende, qué receta la
-- hace; AlfaDatos.Objeto(id).compra: su precio con el comerciante), y la subasta
-- de tus precios de Comercio (si escaneaste). Nada de listas fijas. Nunca se
-- cargan datos en combate ni desde un aviso: la página los pide al abrirse; el
-- aviso solo usa lo que ya está.
--
-- Cuándo sale:
--   * en la página de Bolsas, una tarjeta «Tu siguiente bolsa»;
--   * en el aviso de bolsas llenas, cuando se llenan seguido (Sg.FRECUENTE
--     avisos en 7 días): su primer botón es «Tu siguiente bolsa» (1.9.8; antes, el segundo), o el segundo si estás con el comerciante y traes qué venderle;
--   * con la subasta o un comerciante de bolsas abierto, en «¿Qué compro?» (Comercio/Comprar.lua), la que menos cuesta por
--     cada casilla que ganas (Sg.Oferta, 1.9.8).
--   Solo se miran las bolsas 1 a 4: la quinta ranura (la de componentes) no se aconseja cambiar.
--
--   Sg.Tuyas() -> { tam = { 16, 6, ... }, chica, vacias, especiales }
--   Sg.Calcular(cargar) -> r | nil   r = { tuyas, chica, opciones = { op, ... }, mejor = op }
--       op = { item, casillas, como = "comprar" | "hacer" | "subasta", costo, npc, nombre, zona,
--              map, x, y, oficio, rango }
--   Sg.Texto(r) -> texto ; Sg.Llevar(op) ; Sg.Lista(op) ; Sg.Mostrar()
--   Sg.Oferta(precioDe) -> { item, casillas, gana, costo, porCasilla } | nil   (AlfaBolsas.OfertaDeBolsa)
--       precioDe(item) -> cobre | nil: lo que cuesta donde estás. Solo lo que puedes usar y pagar; nunca carga datos
--   Sg.AlAvisar() -> op | nil   (anota un aviso de bolsas llenas; op si ya se llenan seguido)

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pairs, pcall, tonumber, format, min, max = type, ipairs, pairs, pcall, tonumber, string.format, math.min, math.max

local Sg = {}
M.Siguiente = Sg

Sg.FRECUENTE = 2           -- avisos de bolsas llenas en Sg.SEMANA para sugerirla en el aviso
Sg.SEMANA = 7 * 86400
Sg.MAX_OPCIONES = 3

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

---------------------------------------------------------------------------
-- Tus bolsas (del juego)
---------------------------------------------------------------------------
function Sg.Tuyas()
	local C = M.CC
	local out = { tam = {}, chica = nil, vacias = 0, especiales = 0 }
	local fijo = M.Num(M.Llamar(C.GetContainerNumSlots, 0)) or 16
	out.tam[1] = fijo
	for bolsa = 1, 4 do
		local n = M.Num(M.Llamar(C.GetContainerNumSlots, bolsa)) or 0
		if n <= 0 then
			out.vacias = out.vacias + 1
			out.chica = 0
		else
			local _, familia = M.Llamar(C.GetContainerNumFreeSlots, bolsa)
			if (M.Num(familia) or 0) ~= 0 then
				out.especiales = out.especiales + 1 -- (un carcaj o una bolsa de hierbas: no se cambia por otra)
			else
				out.tam[#out.tam + 1] = n
				if not out.chica or n < out.chica then out.chica = n end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Las bolsas que la mejoran (los datos de Alfa)
---------------------------------------------------------------------------
local function datos(cargar)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and type(AD.Bolsas) == "function" and type(AD.Bolsa) == "function") then return nil end
	if AD.Listo and not AD.Listo() then
		if not cargar or enCombate() or not (AD.Cargar and AD.Cargar()) then return nil end
	end
	return AD
end

local function objetos(AD, cargar)
	if not AD.ObjetosListos then return false end
	if AD.ObjetosListos() then return true end
	if not cargar or enCombate() or not AD.CargarObjetos then return false end
	local ok, si = pcall(AD.CargarObjetos)
	return ok and si and true or false
end

-- El rango que llevas en un oficio (línea del juego), o nil.
local function rangoOficio(linea)
	local S = rawget(_G, "C_SkillInfo")
	if not (type(S) == "table" and S.GetNumSkillLines and S.GetSkillLineInfo) then return nil end
	local ok, n = pcall(S.GetNumSkillLines)
	for i = 1, ok and M.Num(n) or 0 do
		local bien, info = pcall(S.GetSkillLineInfo, i)
		if bien and type(info) == "table" and M.Num(info.skillID) == linea then return M.Num(info.rank) end
	end
	return nil
end

local function nombreDe(AD, tipo, id)
	if type(AD.Nombre) ~= "function" or not id then return nil end
	local ok, s = pcall(AD.Nombre, tipo, id)
	return ok and type(s) == "string" and s ~= "" and s or nil
end

local cache, firmaCache
local function firma(t, nivel)
	return table.concat(t.tam, ",") .. ":" .. t.vacias .. ":" .. tostring(nivel)
end

function Sg.Calcular(cargar)
	local t = Sg.Tuyas()
	if t.chica == nil then return nil end -- (sin bolsas que se puedan cambiar)
	local nivel = M.Num(M.Llamar(UnitLevel, "player")) or 1
	local f = firma(t, nivel)
	if cache ~= nil and firmaCache == f then return cache or nil end
	local AD = datos(cargar)
	if not AD then return nil end
	local conObjetos = objetos(AD, cargar)
	local ok, lista = pcall(AD.Bolsas)
	if not (ok and type(lista) == "table") then return nil end
	local CM = rawget(_G, "AlfaComercio")
	local opciones = {}
	for _, item in ipairs(lista) do
		local okB, b = pcall(AD.Bolsa, item)
		local cas = okB and type(b) == "table" and tonumber(b.casillas) or nil
		if cas and cas > t.chica and (tonumber(b.nivel) or 0) <= nivel then
			-- Con un comerciante (el más cercano de tu lado: se busca abajo, solo
			-- para las que quedan primero; buscarlo para cada bolsa era lo caro).
			if type(b.vende) == "table" and #b.vende > 0 and type(AD.MasCercano) == "function" then
				local costo
				if conObjetos then
					local okO, o = pcall(AD.Objeto, item)
					costo = okO and type(o) == "table" and tonumber(o.compra) or nil
					if costo and costo <= 0 then costo = nil end
				end
				opciones[#opciones + 1] = { item = item, casillas = cas, como = "comprar", costo = costo, vende = b.vende }
			end
			-- Con tu oficio (la receta que ya puedes hacer).
			if conObjetos and type(b.recetas) == "table" and type(AD.Receta) == "function" then
				for _, h in ipairs(b.recetas) do
					local okR, rc = pcall(AD.Receta, h)
					local of, rg = okR and type(rc) == "table" and tonumber(rc.oficio), okR and type(rc) == "table" and tonumber(rc.rango) or 0
					local tuyo = of and rangoOficio(of)
					if tuyo and tuyo >= rg then
						opciones[#opciones + 1] = { item = item, casillas = cas, como = "hacer", oficio = of, rango = rg }
						break
					end
				end
			end
			-- En la subasta (lo que viste en tus escaneos).
			if type(CM) == "table" and type(CM.Precio) == "function" then
				local okP, p = pcall(CM.Precio, item)
				p = okP and tonumber(p) or nil
				if p and p > 0 then opciones[#opciones + 1] = { item = item, casillas = cas, como = "subasta", costo = p } end
			end
		end
	end
	-- La que la mejora por menos: lo más barato (lo de precio conocido primero);
	-- al mismo precio, la de más casillas; lo que haces tú va antes que lo que no tiene precio.
	local ORDEN = { comprar = 1, hacer = 2, subasta = 3 }
	table.sort(opciones, function(a, b)
		local ca, cb = a.costo or (a.como == "hacer" and 0) or math.huge, b.costo or (b.como == "hacer" and 0) or math.huge
		if ca ~= cb then return ca < cb end
		-- (sin precio, la más chica que la mejora: suele ser la más barata)
		if a.casillas ~= b.casillas then
			if ca == math.huge then return a.casillas < b.casillas end
			return a.casillas > b.casillas
		end
		if ORDEN[a.como] ~= ORDEN[b.como] then return ORDEN[a.como] < ORDEN[b.como] end
		return a.item < b.item
	end)
	-- El comerciante más cercano de tu lado, solo para las primeras (una que solo
	-- vende el otro bando se salta).
	local quedan = {}
	for _, op in ipairs(opciones) do
		if #quedan >= Sg.MAX_OPCIONES then break end
		if op.como == "comprar" then
			local okM, m = pcall(AD.MasCercano, op.vende)
			if okM and type(m) == "table" and m.ref then
				op.npc, op.nombre, op.zona = m.ref, nombreDe(AD, "pnj", m.ref), nombreDe(AD, "area", m.zona)
				op.map, op.x, op.y = m.map, m.x, m.y
				op.vende = nil
				quedan[#quedan + 1] = op
			end
		else
			quedan[#quedan + 1] = op
		end
	end
	opciones = quedan
	local r = #opciones > 0 and { tuyas = t, chica = t.chica, opciones = opciones, mejor = opciones[1] } or false
	cache, firmaCache = r, f
	return r or nil
end

function Sg.Olvidar() cache, firmaCache = nil, nil end

-- 1.9.8: de las que hay donde estás, la que menos cuesta por cada casilla que ganas.
function Sg.Oferta(precioDe)
	local t = Sg.Tuyas()
	local AD = t.chica ~= nil and datos(false)
	if not AD then return nil end
	local nivel = M.Num(M.Llamar(UnitLevel, "player")) or 1
	local oro = M.Num(M.Llamar(GetMoney)) or 0
	local ok, lista = pcall(AD.Bolsas)
	local mejor
	for _, item in ipairs(ok and type(lista) == "table" and lista or {}) do
		local b = AD.Bolsa(item)
		local gana = type(b) == "table" and (tonumber(b.casillas) or 0) - t.chica or 0
		if gana > 0 and (tonumber(b.nivel) or 0) <= nivel then
			local costo = tonumber(precioDe(item))
			if costo and costo > 0 and costo <= oro then
				local por = costo / gana
				if not mejor or por < mejor.porCasilla or (por == mejor.porCasilla and gana > mejor.gana) then
					mejor = { item = item, casillas = b.casillas, gana = gana, costo = costo, porCasilla = por }
				end
			end
		end
	end
	return mejor
end
AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.OfertaDeBolsa = Sg.Oferta
-- (1.9.9: Alfa_Rutas/Escalon.lua; sin los objetos cargados no se calcula: se quedaría guardada sin sus precios)
AlfaBolsas.SiguienteBolsa = function()
	local AD = datos(false)
	if not (AD and AD.ObjetosListos and AD.ObjetosListos()) then return nil end
	local r = Sg.Calcular(false)
	return r and r.mejor or nil
end

---------------------------------------------------------------------------
-- Lo que se dice
---------------------------------------------------------------------------
local function lista(t)
	local n = {}
	for i, x in ipairs(t) do n[i] = tostring(x) end
	if #n <= 1 then return n[1] or "" end
	return format(L["%s y %s"], table.concat(n, ", ", 1, #n - 1), n[#n])
end

function Sg.NombreBolsa(item)
	local CI = rawget(_G, "C_Item")
	local f = type(CI) == "table" and CI.GetItemNameByID
	local n = type(f) == "function" and M.Texto(M.Llamar(f, item)) or nil
	if not n then
		local g = type(CI) == "table" and CI.GetItemInfo or rawget(_G, "GetItemInfo")
		n = type(g) == "function" and M.Texto((M.Llamar(g, item))) or nil
	end
	return n
end

function Sg.TextoOpcion(op)
	local bolsa = Sg.NombreBolsa(op.item)
	local cual = bolsa and format(L["%s (%d casillas)"], bolsa, op.casillas) or format(L["Una bolsa de %d casillas"], op.casillas)
	if op.como == "comprar" then
		local quien = op.nombre or L["un comerciante"]
		local costo = op.costo and N.Dinero(op.costo, true)
		if op.zona and costo then return format(L["%s: la vende %s, en %s, por %s."], cual, quien, op.zona, costo) end
		if costo then return format(L["%s: la vende %s, por %s."], cual, quien, costo) end
		return format(L["%s: la vende %s."], cual, quien)
	elseif op.como == "hacer" then
		return format(L["%s: la puedes hacer tú con tu oficio."], cual)
	end
	return format(L["%s: en la subasta, unos %s."], cual, N.Dinero(op.costo or 0, true))
end

function Sg.Texto(r)
	local t = r.tuyas
	local base = format(L["Tus bolsas: %s."], lista(t.tam))
	if t.vacias > 0 then
		base = base .. " " .. N.Plural(t.vacias, L["Te falta %d bolsa: cualquiera te da más lugar."], L["Te faltan %d bolsas: cualquiera te da más lugar."])
	else
		base = base .. " " .. format(L["La más chica es de %d."], r.chica)
	end
	return base .. " " .. Sg.TextoOpcion(r.mejor)
end

---------------------------------------------------------------------------
-- Acciones (tu clic)
---------------------------------------------------------------------------
function Sg.Llevar(op)
	if enCombate() then
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		N.FueraDeCombate("bolsas.siguiente.llevar", function() Sg.Llevar(op) end)
		return false
	end
	local V = N.Viaje
	if not (op and op.map and op.x and V and V.Destino) then return false end
	local ok, si = pcall(V.Destino, op.map, op.x, op.y, op.nombre or Sg.NombreBolsa(op.item) or L["Tu siguiente bolsa"])
	return ok and si ~= false
end

function Sg.Lista(op)
	local CM = rawget(_G, "AlfaComercio")
	local Li = type(CM) == "table" and CM.Lista
	if not (op and type(Li) == "table" and type(Li.Agregar) == "function") then
		N.Imprimir(L["Para tu lista de compras, prende el módulo Comercio."])
		return false
	end
	local ok, si = pcall(Li.Agregar, op.item, 1)
	if ok and si then N.Imprimir(format(L["%s está en tu lista de compras."], Sg.NombreBolsa(op.item) or L["Tu siguiente bolsa"])) end
	return ok and si and true or false
end

function Sg.Mostrar() N.Abrir(M.ID) end

-- Los botones de una opción: -> principal, secundario | nil
function Sg.Botones(op)
	if not op then return nil end
	local agregar = { texto = L["Agregar a mi lista"], alClic = function() Sg.Lista(op) end }
	if op.como == "comprar" and op.map then
		return { texto = L["Llévame"], icono = "ic-flecha", alClic = function() Sg.Llevar(op) end }, agregar
	elseif op.como == "hacer" then
		return { texto = L["Ver mis oficios"], alClic = function() N.Abrir("comercio") end }
	end
	return agregar
end

---------------------------------------------------------------------------
-- El aviso de bolsas llenas: cuántas veces se llenaron esta semana
---------------------------------------------------------------------------
local function veces()
	local d = N.DatosPersonaje and N.DatosPersonaje("bolsas") or nil
	if type(d) ~= "table" then return {} end
	d.llenas = type(d.llenas) == "table" and d.llenas or {}
	return d.llenas
end

-- Anota un aviso de bolsas llenas. -> la mejor opción si ya se llenan seguido (sin cargar datos)
function Sg.AlAvisar()
	local l = veces()
	local ahora = time and time() or 0
	local quedan = {}
	for _, t in ipairs(l) do
		if type(t) == "number" and ahora - t < Sg.SEMANA then quedan[#quedan + 1] = t end
	end
	quedan[#quedan + 1] = ahora
	while #quedan > 10 do table.remove(quedan, 1) end
	for i = #l, 1, -1 do l[i] = nil end
	for i, t in ipairs(quedan) do l[i] = t end
	if #quedan < Sg.FRECUENTE then return nil end
	local ok, r = pcall(Sg.Calcular, false)
	return ok and type(r) == "table" and r.mejor or nil, ok and r or nil
end

-- (Si cambian tus bolsas o tu nivel, la firma cambia y se calcula de nuevo;
-- los precios de la subasta, al escanear.)
N.Escuchar("ALFA_COMERCIO", Sg.Olvidar)
