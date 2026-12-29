-- Alfa - Comercio: tu visita a la subasta, en una lista (1.9.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Para saber a cuánto poner cada cosa había que meterla en la pestaña de vender, una por una. Ahora el panel que ya
-- cuelga de la subasta (Vender.lua), mientras no hay un objeto puesto, dice qué publicar de lo que llevas: a cuánto y
-- cuánto te quedaría, de lo que más deja a lo que menos, hasta RENGLONES. Lo que publicas se tacha solo y sigue el
-- siguiente, que además se resalta en las bolsas de Alfa (Bolsas/Separar.lua). «Ver qué vender», de la tarjeta de la
-- subasta (AlVender.lua), lleva aquí. Alfa solo lee: publicar, y a cuánto, es tuyo.
-- Se tacha cuando de verdad salió de tus bolsas (publicar puede fallar). Si publicas una parte y lo que queda todavía
-- vale la pena, sigue en la lista con lo que queda.
-- Un precio de hace días (M.Viejo, como en el panel de un objeto) se usa, pero se dice cuál es y de cuándo.
-- 1.9.9: debajo, lo que te mejora y te alcanza (TeMejora.lua); si no hay nada que publicar, solo eso.
-- La lista se arma por partes al abrir la subasta y cuando cambian tus bolsas o los precios; nunca por cuadro.
--
--   Vi.Pedir() ; Vi.Armar(ceder)           (rehace la lista)
--   Vi.Lista() -> { { id, nombre, cantidad, precio (c/u), neto (por todo), fecha, hecho } }     Vi.Sigue() -> su renglón | nil
--   Vi.Ver() -> true si se ve               (el botón de la tarjeta)
--   Vi.Mostrar(objeto) -> true si pintó     (lo llama Ve.Refrescar)
--   AlfaComercio.SiguientePublicar() -> itemID | nil ; mensaje ALFA_SIGUIENTE_PUBLICAR al cambiar

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pairs, min, format, concat = type, ipairs, pairs, math.min, string.format, table.concat
local ESP = K.ESP
local Ve = M.Vender

local Vi = {}
M.Visita = Vi

Vi.RENGLONES = 8
Vi.HECHOS = 3 -- de esos, los tachados que se siguen viendo (los últimos)

local pendientes, hechos = {}, {}
local alComerciante, porJuntar = {}, {} -- nombres: lo que no paga la subasta
local puestos = {} -- [id] = true: lo mandaste publicar; se confirma cuando baja en tus bolsas
local vuelta, pintada = 0, nil
local lista, fija = false, nil -- lista: ya se armó en esta visita; fija: se pidió con el botón (con qué objeto puesto)
local sigue
local sucia, sinNombre = false, false -- cambió algo mientras se armaba; falta el nombre de algún objeto

local function avisarSigue()
	local id = pendientes[1] and M.SubastaAbierta() and pendientes[1].id or nil
	if id == sigue then return end
	sigue = id
	N.Emitir("ALFA_SIGUIENTE_PUBLICAR", id)
end

local function vaciar()
	pendientes, hechos, alComerciante, porJuntar, puestos = {}, {}, {}, {}, {}
	lista, fija, pintada, vuelta = false, nil, nil, vuelta + 1
	avisarSigue()
end

function Vi.Armar(ceder)
	sucia = false
	local datos, _, faltan = M.AnalizarBolsas(ceder)
	sinNombre = (faltan or 0) > 0
	local nuevos, cuantos, co, ju = {}, {}, {}, {}
	for _, g in ipairs(datos) do
		if not g.ligado then cuantos[g.id] = (cuantos[g.id] or 0) + g.cantidad end -- (lo ligado no se publica)
		if g.cat == "subastar" or g.c.poco then
			if not M.NoVender(g.id, g.link) then
				if g.cat == "subastar" then
					local precio, neto, fecha = Ve.ParaPublicar(g.id, g.cantidad)
					if precio then
						nuevos[#nuevos + 1] = { id = g.id, nombre = g.c.info.nombre, cantidad = g.cantidad, precio = precio, neto = neto, fecha = fecha }
					end
				elseif g.c.junta then
					ju[#ju + 1] = format(L["%s (hasta %d)"], g.c.info.nombre, g.c.junta)
				elseif g.cat == "vender" then
					co[#co + 1] = g.c.info.nombre
				end
			end
			if ceder then ceder() end
		end
	end
	table.sort(nuevos, function(a, b)
		if a.neto ~= b.neto then return a.neto > b.neto end
		return a.id < b.id
	end)
	local quedan = {}
	for _, x in ipairs(nuevos) do quedan[x.id], x.habia = true, cuantos[x.id] end
	for _, x in ipairs(pendientes) do
		if puestos[x.id] and (cuantos[x.id] or 0) < (x.habia or x.cantidad) then
			puestos[x.id] = nil
			if N.Uso and N.Uso.Fuera then N.Intentar("uso.comercio", N.Uso.Fuera, "comercio", "visita · publicado") end
			if not quedan[x.id] then
				x.hecho = true
				hechos[#hechos + 1] = x
			end
		end
	end
	-- (lo que volvió a tus bolsas: ya no está tachado)
	for i = #hechos, 1, -1 do if quedan[hechos[i].id] then table.remove(hechos, i) end end
	pendientes, alComerciante, porJuntar = nuevos, co, ju
	lista, vuelta = true, vuelta + 1
	avisarSigue()
	Ve.Refrescar()
	if sucia then Vi.Pedir() end
end

function Vi.Pedir()
	if not (M.SubastaAbierta() and M.Ajuste("vender") ~= false) then return end
	sucia = true
	N.UnaSiNo("comercio.visita", 0.5, function()
		if M.SubastaAbierta() then M.Tarea("visita", function() if M.SubastaAbierta() then Vi.Armar(M.Ceder) end end) end
	end)
end

function Vi.AlPublicar(id) if id then puestos[id] = true end end
function Vi.Sigue() return pendientes[1] end
function Vi.Lista()
	local out, ver = {}, min(#hechos, Vi.HECHOS)
	for i = #hechos - ver + 1, #hechos do out[#out + 1] = hechos[i] end
	for i = 1, min(#pendientes, Vi.RENGLONES - ver) do out[#out + 1] = pendientes[i] end
	return out, #pendientes - min(#pendientes, Vi.RENGLONES - ver)
end

---------------------------------------------------------------------------
-- En el panel de Vender.lua
---------------------------------------------------------------------------

local function crear(p)
	if p.Visita then return p.Visita end
	local v = CreateFrame("Frame", nil, p)
	v:SetAllPoints(p)
	v.Total = K.Texto(v, "nota", "textoSuave")
	v.filas = {}
	for i = 1, Vi.RENGLONES do
		local f = { Nombre = K.Texto(v, "nota", "texto"), Precio = K.Texto(v, "nota", "texto"), Raya = K.Plano(v, "textoTenue", "OVERLAY") }
		f.Nombre:SetWordWrap(false)
		f.Nombre:SetJustifyH("LEFT")
		f.Raya:SetHeight(1)
		f.Raya:SetPoint("LEFT", f.Nombre, "LEFT", 0, 0)
		v.filas[i] = f
	end
	v.Queda = K.Texto(v, "pequeno", "acento") -- bajo el que sigue
	v.Mas = K.Texto(v, "pequeno", "textoTenue")
	v.Viejo = K.Texto(v, "nota", "aviso")
	v.Suele = K.Texto(v, "nota", "textoSuave")
	v.Comerciante = K.Texto(v, "nota", "textoSuave")
	v.Junta = K.Texto(v, "nota", "textoSuave")
	v.Pie = K.Texto(v, "pequeno", "textoTenue")
	p.Visita = v
	return v
end

local function nombresDe(l)
	local s = concat(l, ", ", 1, min(3, #l))
	return #l > 3 and format(L["%s y %d más"], s, #l - 3) or s
end

-- Los que tienen precio de hace días, y de cuándo es el más antiguo.
local function viejos()
	local l, desde = {}, nil
	for _, x in ipairs(pendientes) do
		if M.Viejo(x.fecha) then
			l[#l + 1] = x.nombre
			if type(x.fecha) == "number" and (not desde or x.fecha < desde) then desde = x.fecha end
		end
	end
	return #l > 0 and format(L["Con precio viejo (%s): %s. Búscalo o escanea antes de publicar."], M.Hace(desde), nombresDe(l)) or nil
end

local function pintar(p)
	local v = crear(p)
	Ve.SoloLista(p, true)
	v:Show()
	-- (1.9.9: sin nada que publicar, el panel es de lo que te mejora)
	local Tm = M.TeMejora
	local solo = #pendientes + #hechos == 0 and not fija and Tm and Tm.Hay()
	K.Escribir(p.Titulo, solo and L["Para tu equipo"] or L["Qué publicar"])
	local tw = p:GetWidth() - 2 * ESP.m
	local y = ESP.m + 20 + ESP.s
	local function poner(fs, texto, lineas)
		K.Escribir(fs, texto or "")
		fs:SetShown(texto ~= nil)
		if not texto then return end
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", p, "TOPLEFT", ESP.m, -y)
		y = y + K.Parrafo(fs, tw, lineas or 3) + ESP.s
	end
	local total = 0
	for _, x in ipairs(pendientes) do total = total + x.neto end
	poner(v.Total, not solo and (#pendientes > 0 and format(L["Si se vende todo, te quedan unos %s tras la comisión."], M.Dinero(total))
		or #hechos > 0 and L["Listo: ya publicaste lo que convenía."] or L["Nada de lo que llevas conviene publicarlo ahora."]) or nil)
	local l, mas = Vi.Lista()
	local yQueda
	for i = 1, Vi.RENGLONES do
		local f, x = v.filas[i], l[i]
		f.Nombre:SetShown(x ~= nil)
		f.Precio:SetShown(x ~= nil)
		f.Raya:SetShown(x ~= nil and x.hecho or false)
		if x then
			local este = x == pendientes[1]
			local color = x.hecho and "textoTenue" or este and "acento" or "texto"
			K.ColorTexto(f.Nombre, color)
			K.ColorTexto(f.Precio, color)
			K.Escribir(f.Precio, format(L["%s c/u"], M.Dinero(x.precio)))
			f.Precio:ClearAllPoints()
			f.Precio:SetPoint("TOPRIGHT", p, "TOPRIGHT", -ESP.m, -y)
			local cabe = tw - K.num(K.AnchoTexto(f.Precio), 70) - ESP.s
			K.Escribir(f.Nombre, x.cantidad > 1 and format("%s \195\151%d", x.nombre, x.cantidad) or x.nombre)
			f.Nombre:ClearAllPoints()
			f.Nombre:SetPoint("TOPLEFT", p, "TOPLEFT", ESP.m, -y)
			f.Nombre:SetWidth(cabe)
			f.Raya:SetWidth(min(cabe, K.num(K.AnchoTexto(f.Nombre), cabe)))
			y = y + K.num(K.AltoTexto(f.Precio), 14) + ESP.xs
			if este then
				yQueda = true
				poner(v.Queda, format(L["Sigue este: te quedan unos %s por todo."], M.Dinero(x.neto)), 2)
			end
		end
	end
	if not yQueda then v.Queda:Hide() end
	poner(v.Mas, mas > 0 and format(L["y %d más"], mas) or nil, 1)
	poner(v.Viejo, viejos())
	local s = pendientes[1]
	poner(v.Suele, s and M.TusVentas.Linea(s.id, s.nombre) or nil)
	poner(v.Comerciante, #alComerciante > 0 and format(L["Mejor al comerciante (aquí dejan muy poco): %s."], nombresDe(alComerciante)) or nil)
	poner(v.Junta, #porJuntar > 0 and format(L["Junta más antes de publicar: %s."], nombresDe(porJuntar)) or nil)
	if Tm then y = Tm.Pintar(p, v, y) end
	poner(v.Pie, solo and L["Alfa solo te sugiere: compras tú."] or L["Alfa solo te sugiere: publicas tú."], 2)
	p:SetHeight(y + ESP.s)
	Ve.Colocar(p)
	p:Show()
end

-- objeto: el que está puesto en la pestaña de vender (nil si no hay).
function Vi.Mostrar(objeto)
	if fija and fija ~= (objeto or 0) then fija = nil end
	if objeto and not fija then return false end
	if not lista or M.Ajuste("vender") == false or not M.SubastaAbierta() then return false end
	local Tm = M.TeMejora
	if not fija and #pendientes + #hechos == 0 and not (Tm and Tm.Hay()) then return false end
	local esta = vuelta .. ":" .. (Tm and Tm.version or 0)
	local p = Ve.Crear()
	if not p then return false end
	if pintada ~= esta or not p:IsShown() or not (p.Visita and p.Visita:IsShown()) then
		pintada = esta
		pintar(p)
	end
	return true
end

function Vi.Ver()
	if not (M.SubastaAbierta() and M.Ajuste("vender") ~= false) then return false end
	fija = Ve.ObjetoPuesto() or 0
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and B.Abrir and not (InCombatLockdown and InCombatLockdown()) then N.Intentar("comercio.visita", B.Abrir) end
	if not lista then Vi.Pedir() end
	Ve.Refrescar()
	return true
end

N.Evento("AUCTION_HOUSE_SHOW", function() vaciar() Vi.Pedir() end)
N.Evento("AUCTION_HOUSE_CLOSED", vaciar)
N.Evento("BAG_UPDATE_DELAYED", Vi.Pedir)
N.Evento("GET_ITEM_INFO_RECEIVED", function() if sinNombre then Vi.Pedir() end end)
N.Escuchar("ALFA_COMERCIO", Vi.Pedir) -- (un precio nuevo: tu búsqueda o el escaneo)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if type(ruta) == "string" and ruta:find("^" .. M.ID .. "%.") then Vi.Pedir() end
end)

AlfaComercio.SiguientePublicar = function() return sigue end
