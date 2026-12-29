-- Alfa - Inicio: los recordatorios (toxic3000 / La Jauría). GPL-3.0.
--
-- Cada uno con su interruptor y su umbral (ajustes "inicio.*"), y un aviso en
-- pantalla (M.Aviso) solo cuando algo cambia, nunca en bucle:
--   * Durabilidad: al bajar una pieza de durAviso (30 %) y de durUrgente
--     (10 %), con su nombre; el urgente suena. UPDATE_INVENTORY_DURABILITY,
--     PLAYER_EQUIPMENT_CHANGED y al entrar. GetInventoryItemDurability y
--     GetInventoryItemLink (globales clásicas que usa el FrameXML de Forever,
--     EquipmentManager.lua).
--   * Bolsas: con bolsasLibres espacios o menos. Cuenta las bolsas con el
--     contador del motor (Alfa.QoL.Space), que deja fuera carcajes, bolsas de
--     profesión y la de componentes.
--   * Entrenar: un solo mensaje por nivel ("entrenador:<nivel>", N.YaDicho).
--     Al subir lo dice el festejo de nivel (Nivel.lua) o la tarjeta de hechizos
--     (Builds); si ninguno lo dijo (Alfa aún no conoce a tu instructor, o los
--     apagaste), lo dice este recordatorio: cada nivel o cada 2, según
--     behavior.trainReminder (1.5.9: lo mandaba el motor retirado y no salía).
--     Y al llegar a una ciudad o posada con entrenarMin habilidades o más por
--     aprender, una vez por nivel.
--   * Buff propio fuera de combate: una lista mínima por clase (BUFFS). Se
--     busca por nombre (cualquier rango, también si te lo dio otro jugador).
--     Grito de batalla solo se recuerda con 10 de furia o más: sin furia no
--     se puede lanzar. Cada buffCada minutos a lo más por buff (10 de fábrica)
--     y una vez por motivo (1.5.6: hasta que lo vuelvas a tener); con buffQueda
--     también cuando le quedan menos de esos segundos (un temporizador, no un
--     OnUpdate).
--   * Descanso: al entrar a una zona de descanso, y cuando tu XP descansada
--     baja de descansoBajo % de un nivel (o se acaba).
--
--   M.Rec.Estado() -> { equipo, bolsas, entrenar, buff, descanso } para la página

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local Aviso = M.Aviso
local num, texto, miles = M.num, M.texto, M.miles

local type, ipairs, pairs, floor, max, min, format = type, ipairs, pairs, math.floor, math.max, math.min, string.format

local R = {}
M.Rec = R

local function on(clave) return N.Get("inicio", clave) and true or false end
local function valor(clave, def) return tonumber(N.Get("inicio", clave)) or def end
local function combate() return InCombatLockdown and InCombatLockdown() and true or false end
local function nivel() return num(UnitLevel and UnitLevel("player")) end
local function ahora() return GetTime and GetTime() or 0 end

local function maximo()
	local lv, mx = nivel(), num(GetMaxPlayerLevel and GetMaxPlayerLevel())
	return lv ~= nil and mx ~= nil and lv >= mx
end

local function claseJugador()
	if not UnitClass then return nil end
	local _, file = UnitClass("player")
	return texto(file)
end

-- Una llamada que se junta: muchas seguidas corren una vez, `espera` después.
local function juntar(espera, fn)
	local pendiente = false
	return function()
		if pendiente then return end
		pendiente = true
		N.Despues(espera, function()
			pendiente = false
			fn()
		end)
	end
end

-- Con la ruta cargada, su Buscar cerca (AlfaCerca.Ir: mensajes de Alfa, el
-- aviso con el lugar, el rastreador a la vista y las ventanas cerradas); sin
-- ella, el motor directo y N.EmpezarRuta.
local function irA(tipo)
	local Ce = rawget(_G, "AlfaCerca")
	if type(Ce) == "table" and type(Ce.Ir) == "function" then
		local ok, err = pcall(Ce.Ir, tipo)
		if not ok then N.Error(err) end
		return
	end
	N.Imprimir(L["La búsqueda de lugares cercanos no está lista: falta una parte de Alfa. /alfa diagnostico te dice cuál prender."])
end
R.IrA = irA

-- 1.5.0: lo que se leía del motor, propio.
-- ¿Se ve tu guía? (el rastreador de Rutas; si no, lo que dice la base)
local function guiaAlaVista()
	local Ru = rawget(_G, "AlfaRuta")
	if type(Ru) == "table" and type(Ru.RastreadorVisible) == "function" then
		local ok, si = pcall(Ru.RastreadorVisible)
		if ok then return si == true end
	end
	local B = N.Base
	if type(B) == "table" and type(B.GuiaVisible) == "function" then
		local ok, si = pcall(B.GuiaVisible)
		return ok and si == true
	end
	return false
end
R.GuiaAlaVista = guiaAlaVista

-- En cuántos pasos tu guía te lleva a entrenar (1 = el de ahora) o nil, mirando
-- los próximos 15 pasos (N.Guia y la lectura compartida N.VistaPaso).
local ENTRENA = { entrenar = true, train = true }
function R.PasosAEntrenar()
	local Gu = N.Guia
	local i = Gu and Gu.PasoVivo()
	if type(i) ~= "number" then return nil end
	for k = i, i + 14 do
		local v = N.VistaPaso(k)
		if type(v) ~= "table" then return nil end
		-- (1.7.2: uno opcional solo te toca si tu instructor te queda de paso: no se promete)
		if ENTRENA[v.tipo] and v.estado ~= "opcional" then return k - i + 1 end
	end
	return nil
end

-- Lo gris que menos vale en tus bolsas: «Nombre ×3» o nil (fuera de combate).
-- 1.5.7 (P1, una sola voz): con Bolsas, lo primero que nombra su aviso
-- (AlfaBolsas.LoPrimero); sin él, lo que tira el botón de Comodidades; y si
-- tampoco está, la regla de antes (lo gris más barato por pila).
local function nombreObjeto(id, enlace)
	local n = type(enlace) == "string" and enlace:match("%[(.-)%]")
	if n and n ~= "" then return n end
	local I = C_Item
	if I and I.GetItemInfo then
		local ok, nom = pcall(I.GetItemInfo, id)
		nom = ok and texto(nom) or nil
		if nom then return nom end
	end
	return nil
end
function R.LoQueMenosVale()
	if combate() then return nil end
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.LoPrimero) == "function" then
		local ok, g = pcall(B.LoPrimero)
		if ok and type(g) == "table" and g.nombre then
			local c = tonumber(g.cantidad) or 1
			return c > 1 and format("%s \195\151%d", g.nombre, c) or g.nombre
		end
	end
	local Co = rawget(_G, "AlfaComodidades")
	if type(Co) == "table" and type(Co.LoQueMenosVale) == "function" then
		local ok, j = pcall(Co.LoQueMenosVale)
		if ok and type(j) == "table" and j.id then
			local nom = nombreObjeto(j.id, j.enlace)
			local c = tonumber(j.cuantos) or 1
			if nom then return c > 1 and format("%s \195\151%d", nom, c) or nom end
		end
	end
	local C, I = C_Container, C_Item
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo and I and I.GetItemInfo) then return nil end
	local menor, nombre, cuantos
	for bag = 0, NUM_BAG_SLOTS or 4 do
		local okN, n = pcall(C.GetContainerNumSlots, bag)
		for slot = 1, (okN and num(n)) or 0 do
			local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
			if ok and type(info) == "table" and num(info.quality) == 0 and num(info.itemID) then
				local okI, nom, _, _, _, _, _, _, _, _, _, precio = pcall(I.GetItemInfo, info.itemID)
				precio = okI and num(precio) or nil
				local cant = num(info.stackCount) or 1
				if precio and precio > 0 and (not menor or precio * cant < menor) then
					menor, nombre, cuantos = precio * cant, texto(nom), cant
				end
			end
		end
	end
	if not nombre then return nil end
	return cuantos > 1 and format("%s \195\151%d", nombre, cuantos) or nombre
end

local function cambio()
	if M.Pagina and M.Pagina.Pintar then M.Pagina.Pintar() end
end

---------------------------------------------------------------------------
-- Durabilidad
---------------------------------------------------------------------------

local RANURAS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local GLOBAL_RANURA = {
	[1] = "HEADSLOT", [3] = "SHOULDERSLOT", [5] = "CHESTSLOT", [6] = "WAISTSLOT", [7] = "LEGSSLOT", [8] = "FEETSLOT",
	[9] = "WRISTSLOT", [10] = "HANDSSLOT", [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT",
}
local NOMBRE_RANURA = {
	[1] = L["Cabeza"], [3] = L["Hombros"], [5] = L["Pecho"], [6] = L["Cintura"], [7] = L["Piernas"], [8] = L["Pies"],
	[9] = L["Muñecas"], [10] = L["Manos"], [16] = L["Mano principal"], [17] = L["Mano secundaria"], [18] = L["A distancia"],
}

function R.NombreRanura(slot)
	local g = _G[GLOBAL_RANURA[slot] or ""]
	if type(g) == "string" and g ~= "" then return g end
	return NOMBRE_RANURA[slot] or "?"
end

-- El nombre de la pieza con el color de su calidad; nil si no se sabe.
function R.NombrePieza(slot)
	if not GetInventoryItemLink then return nil end
	local ok, link = pcall(GetInventoryItemLink, "player", slot)
	link = ok and texto(link) or nil
	if not link then return nil end
	local name = link:match("%[(.-)%]")
	if not name or name == "" then return nil end
	local color = link:match("^(|c%x%x%x%x%x%x%x%x)")
	return color and (color .. name .. "|r") or name
end

-- Las piezas con durabilidad, de la más gastada a la menos: { { slot, pct } }.
local durCache = {}
function R.LeerDurabilidad()
	local lista = {}
	if GetInventoryItemDurability then
		for _, slot in ipairs(RANURAS) do
			local ok, cur, mx = pcall(GetInventoryItemDurability, slot)
			cur, mx = ok and num(cur) or nil, ok and num(mx) or nil
			if cur and mx and mx > 0 then lista[#lista + 1] = { slot = slot, pct = cur / mx * 100 } end
		end
	end
	table.sort(lista, function(a, b) return a.pct < b.pct end)
	durCache = lista
	return lista
end

-- 1.9.5: -> % de la pieza más gastada, el de tu aviso, el urgente | nil (sin equipo que se gaste, o apagaste el aviso)
function R.Desgaste()
	local p = on("recDurabilidad") and R.LeerDurabilidad()[1]
	if not p then return nil end
	local primer = valor("durAviso", 30)
	return p.pct, primer, min(primer, valor("durUrgente", 10))
end

-- 1.7.2 (36): hasta cuándo sirven estos avisos en «Lo que me perdí».
N.SirveSi("reparar", function()
	local p = R.LeerDurabilidad()[1]
	return p ~= nil and p.pct <= valor("durAviso", 30)
end)
N.SirveSi("bolsas", function()
	local libres = R.Bolsas()
	return libres ~= nil and libres <= R.UmbralBolsas()
end)
N.SirveSi("nivel", function(nivel) return UnitLevel("player") == nivel end)

local nivelDur = {} -- slot -> 0 bien, 1 primer aviso, 2 urgente (lo último que se dijo)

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
R.Dicho, R.AnotarDicho = dicho, anotarDicho

-- 1.3.3: al entrar (y tras /reload) lo de ahora es la base: se anota sin
-- avisar. Solo avisa lo que empeora mientras juegas.
local base = false

local function avisarDurabilidad(peor, otras)
	local urgente = peor.nivel == 2
	if dicho("reparar") and not urgente then return end
	anotarDicho("reparar")
	local pieza = R.NombrePieza(peor.slot) or R.NombreRanura(peor.slot)
	local pct = floor(peor.pct + 0.5)
	local linea = pct <= 0 and format(L["%s está rota"], pieza) or format(L["%s: %d %%"], pieza, pct)
	local txt = urgente and L["Si llega a 0 % se rompe y deja de darte sus estadísticas. Repara cuanto antes con un herrero o un vendedor que repare."]
		or L["Repara con un herrero o un vendedor que repare antes de que se rompa."]
	if otras > 0 then
		txt = txt .. "\n" .. (otras == 1 and L["Y 1 pieza más necesita reparación."] or format(L["Y %d piezas más necesitan reparación."], otras))
	end
	Aviso.Mostrar({
		clave = "durabilidad", tipo = urgente and "peligro" or "aviso", icono = "ic-oficios", sirve = "reparar",
		titulo = urgente and L["¡Repara tu equipo!"] or L["Tu equipo se está gastando"],
		linea = linea, texto = txt, sonido = urgente,
		botones = { { texto = L["Llévame a reparar"], fn = function() irA("repair") end } },
	})
end

local function revisarDurabilidad()
	local lista = R.LeerDurabilidad()
	cambio()
	local activo = on("recDurabilidad")
	local primer, urg = valor("durAviso", 30), valor("durUrgente", 10)
	if urg > primer then urg = primer end
	local peor, otras = nil, 0
	local vistas = {}
	for _, e in ipairs(lista) do
		vistas[e.slot] = true
		local n = (e.pct <= urg and 2) or (e.pct <= primer and 1) or 0
		if n > 0 then otras = otras + 1 end
		if activo and n > (nivelDur[e.slot] or 0) and (not peor or n > peor.nivel or (n == peor.nivel and e.pct < peor.pct)) then
			peor = { slot = e.slot, pct = e.pct, nivel = n }
		end
		nivelDur[e.slot] = n
	end
	for slot in pairs(nivelDur) do
		if not vistas[slot] then nivelDur[slot] = nil end
	end
	if peor and not base then avisarDurabilidad(peor, otras - 1) end
end
local revisarDurabilidadPronto = juntar(1, revisarDurabilidad)

N.Evento("UPDATE_INVENTORY_DURABILITY", revisarDurabilidadPronto)
N.Evento("PLAYER_EQUIPMENT_CHANGED", revisarDurabilidadPronto)

---------------------------------------------------------------------------
-- Bolsas
---------------------------------------------------------------------------

-- Espacios libres y totales de las bolsas que aceptan cualquier objeto.
function R.Bolsas()
	-- 1.5.0: del juego (sin el contador del motor); las bolsas especiales no cuentan.
	local C = C_Container
	if not (C and C.GetContainerNumFreeSlots and C.GetContainerNumSlots) then return nil end
	local f, t = 0, 0
	for bag = 0, NUM_BAG_SLOTS or 4 do
		local free, family = C.GetContainerNumFreeSlots(bag)
		free, family = num(free) or 0, num(family)
		if not family or family == 0 then
			f = f + free
			t = t + (num(C.GetContainerNumSlots(bag)) or 0)
		end
	end
	-- 1.5.0 (paridad con la 1.4.6): al entrar el juego aún no dice cuántas casillas hay
	-- (0 de 0); eso no es «llenas», es «aún no se sabe» (el contador del motor lo cuidaba).
	if t <= 0 then return nil end
	return f, t
end

local nivelBolsas = 0 -- 0 bien, 1 casi llenas, 2 llenas (lo último que se dijo)
local bolsasEn = -1000

-- 1.3.3: una sola voz para las bolsas. Con el módulo Bolsas, el aviso es el
-- suyo (dice qué vender; id «bolsasLlenas», por Lya si está a la vista) y lo
-- mandan sus ajustes; Hoy solo lo muestra en su página. Sin Bolsas, Hoy avisa
-- con los suyos (inicio.recBolsas, inicio.bolsasLibres).
local function bolsas()
	local B = rawget(_G, "AlfaBolsas")
	if not (N.ModuloPorId and N.ModuloPorId("bolsas") and type(B) == "table") then return nil end
	return B
end
function R.BolsasHablan() return bolsas() ~= nil end

-- El umbral y el ajuste que mandan (los de Bolsas si está).
function R.UmbralBolsas()
	if bolsas() then return tonumber(N.Get("bolsas", "avisoLibres")) or 4 end
	return valor("bolsasLibres", 4)
end
function R.AvisoBolsas()
	-- 1.5.7 (P1): un solo aviso (adiós bolsas.avisoCasiLleno).
	if bolsas() then return N.Get("bolsas", "avisoLleno") ~= false end
	return on("recBolsas")
end

local function revisarBolsas()
	local libres, total = R.Bolsas()
	cambio()
	if not libres then return end
	local umbral = R.UmbralBolsas()
	local n = (libres == 0 and 2) or (libres <= umbral and 1) or 0
	local antes = nivelBolsas
	nivelBolsas = n
	if base or bolsas() then return end
	if not on("recBolsas") or n <= antes or n == 0 then return end
	-- Vender y saquear sube y baja el número: no más de un aviso cada 2 minutos, salvo al llenarse.
	if n == 1 and ahora() - bolsasEn < 120 then return end
	if dicho("bolsasLlenas") and n ~= 2 then return end
	anotarDicho("bolsasLlenas")
	bolsasEn = ahora()
	local txt = L["Vende lo gris con cualquier vendedor o tira algo que ya no uses."]
	local barato = R.LoQueMenosVale()
	if barato then txt = txt .. "\n" .. format(L["Lo que menos vale: %s"], barato) end
	-- Con Bolsas (y el consejo de Comercio): qué vender y cuánto te dan. 1.1.9.
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Venta) == "function" then
		local ok, n, cobre, nombres = pcall(B.Venta)
		if ok and type(n) == "number" and n > 0 and type(cobre) == "number" and cobre > 0 then
			txt = txt .. "\n" .. format(L["Puedes vender %s por %s."], nombres or tostring(n), N.Dinero(cobre))
		end
	end
	local botones = { { texto = L["Llévame a un vendedor"], fn = function() irA("vendor") end } }
	if N.ModuloPorId("bolsas") then
		table.insert(botones, 1, { texto = L["Abrir bolsas"], fn = function() N.Abrir("bolsas") end })
	end
	Aviso.Mostrar({
		clave = "bolsas", tipo = n == 2 and "peligro" or "aviso", icono = "ic-bolsas", sirve = "bolsas",
		titulo = n == 2 and L["Tus bolsas están llenas"] or L["Tus bolsas están casi llenas"],
		linea = libres == 1 and L["Te queda 1 espacio"] or format(L["Te quedan %d de %d espacios"], libres, total or 0),
		texto = txt, botones = botones,
	})
end
local revisarBolsasPronto = juntar(0.5, revisarBolsas)

N.Evento("BAG_UPDATE_DELAYED", revisarBolsasPronto)

---------------------------------------------------------------------------
-- Habilidades por entrenar
---------------------------------------------------------------------------

local entrenar = { n = 0, costo = 0, listo = false }

-- Las habilidades que tu entrenador de clase ya te puede enseñar, de todos
-- los niveles hasta el tuyo. 1.5.0: de lo que Alfa leyó en tu instructor
-- (N.PorAprender, Nivel.lua), sin las listas del motor; sin haberlo visto
-- todavía, «listo» queda en false.
local function contarEntrenar()
	local f = rawget(N, "PorAprender")
	local lv = nivel()
	if type(f) ~= "function" or not lv then
		entrenar.listo = false
		return
	end
	local ok, n, costo, conocido = pcall(f, lv)
	if not ok or not conocido then
		entrenar.n, entrenar.costo, entrenar.listo = 0, 0, false
		return
	end
	entrenar.n, entrenar.costo, entrenar.listo = num(n) or 0, num(costo) or 0, true
end

function R.Entrenar()
	return entrenar
end

-- Dónde entrenar. 1.5.0: si tu guía (N.Guia) pasa por el entrenador en los
-- próximos pasos, lo dice; si no, el más cercano de «Buscar cerca».
local function dondeEntrenar()
	local pasos = R.PasosAEntrenar()
	if pasos then
		if pasos <= 1 then return L["El paso de ahora de tu guía te lleva a entrenar."], false end
		return format(L["La guía te lleva a entrenar en %d pasos."], pasos), false
	end
	local Ce = rawget(_G, "AlfaCerca")
	local t = type(Ce) == "table" and type(Ce.Texto) == "function" and Ce.Texto("class")
	if type(t) == "string" and t ~= "" then return format(L["Tu entrenador: %s."], t), true end
	return L["Busca al entrenador de tu clase en la ciudad."], true
end

-- alSubir: el recordatorio que pediste (behavior.trainReminder): sale aunque Alfa esté en Tranquilo.
local function avisarEntrenar(alSubir)
	-- 1.3.7: una sola voz: el entrenador se dice una vez por nivel (Talentos, Lya y el resumen de nivel lo anotan).
	if N.YaDicho and N.YaDicho("entrenador:" .. tostring(nivel())) then return end
	if N.Anotar then N.Anotar("entrenador:" .. tostring(nivel())) end
	local donde, boton = dondeEntrenar()
	local n = entrenar.n
	local linea
	if n > 0 then
		linea = n == 1 and L["1 habilidad por aprender"] or format(L["%d habilidades por aprender"], n)
		if entrenar.costo > 0 then linea = linea .. "  \194\183  " .. N.Dinero(entrenar.costo) end
	else
		linea = L["Tu entrenador tiene algo nuevo para ti"]
	end
	-- 2.0.0: la primera vez, qué es un entrenador (Alfa_Nucleo/Lecciones.lua)
	local leccion = N.Leccion and N.Leccion("entrenador") or nil
	if leccion then donde = L["Tus habilidades no llegan solas: cada dos niveles, tu entrenador de clase te enseña nuevas por unas monedas."] .. " " .. donde end
	N.DatosPersonaje("inicio").entrenarAvisado = nivel()
	if alSubir and N.Kit and N.Kit.Aviso then
		N.Kit.Aviso({ id = "inicio.entrenar", titulo = L["Tienes habilidades nuevas"], texto = linea .. ". " .. donde, icono = "ic-nivel", sirve = "entrenar",
			tope = false, lyaVozNo = leccion, accion = boton and { texto = L["Llévame con mi entrenador"], alClic = function() irA("class") end } or nil })
		return
	end
	Aviso.Mostrar({
		clave = "entrenar", tipo = "info", icono = "ic-nivel", sirve = "entrenar",
		titulo = L["Tienes habilidades nuevas"],
		linea = linea, texto = donde, leccion = leccion,
		botones = boton and { { texto = L["Llévame con mi entrenador"], fn = function() irA("class") end } } or nil,
	})
end

R.AvisarEntrenar = avisarEntrenar -- (para el banco)
N.SirveSi("entrenar", function() return not entrenar.listo or entrenar.n > 0 end)

local function yaAvisado()
	return N.DatosPersonaje("inicio").entrenarAvisado == nivel()
end

local function revisarEntrenar()
	contarEntrenar()
	cambio()
end
local revisarEntrenarPronto = juntar(2, revisarEntrenar)

-- Forever no tiene LEARNED_SPELL_IN_TAB: su evento es este (1.2.0; SPELLS_CHANGED también lo cubre).
N.Evento("LEARNED_SPELL_IN_SKILL_LINE", revisarEntrenarPronto)
N.Evento("SPELLS_CHANGED", revisarEntrenarPronto)
N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, f) return f end)("inicio.entrenar", function() N.Despues(1, revisarEntrenar) end)) -- 1.3.7

-- 1.5.9: al subir de nivel, el instructor (behavior.trainReminder: "2" de fábrica, "1" u "off").
-- Espera al festejo: si él u otro ya lo dijo en este nivel, se calla.
local ESPERA_FESTEJO = 25 -- s tras subir
local PACIENCIA = 600     -- s: si sigues ocupado, se olvida (queda el de la ciudad)

local function tocaInstructor(lv)
	local cada = N.Ajuste("behavior.trainReminder")
	if not lv or cada == "off" or cada == false then return false end
	return cada == "1" or lv % 2 == 0
end

local function recordarInstructor(pistas, desde)
	local oc, motivo
	if N.Ocupado then oc, motivo = N.Ocupado("hoy", 3) end
	local van = ahora() - desde
	if van < ESPERA_FESTEJO or (oc and motivo ~= "calma") or (N.Esperando and N.Esperando("inicio.nivel")) then
		if van < PACIENCIA then N.Una("inicio.recordarInstructor", 5, function() recordarInstructor(pistas, desde) end) end
		return
	end
	if yaAvisado() then return end
	-- El festejo ya te invitó a visitarlo (Nivel.lua, dos veces por cuenta): eso fue el mensaje de este nivel.
	if (num(N.Datos("inicio").pistaInstructor) or 0) > pistas then
		N.Anotar("entrenador:" .. tostring(nivel()))
		return
	end
	contarEntrenar()
	if entrenar.listo and entrenar.n == 0 then return end
	avisarEntrenar(true)
end

N.Evento("PLAYER_LEVEL_UP", function(_, lv)
	if not tocaInstructor(num(lv) or nivel()) then return end
	local pistas = num(N.Datos("inicio").pistaInstructor) or 0
	local desde = ahora()
	N.Una("inicio.recordarInstructor", ESPERA_FESTEJO, function() recordarInstructor(pistas, desde) end)
end)

---------------------------------------------------------------------------
-- Buff propio fuera de combate
---------------------------------------------------------------------------

-- Por clase, una lista mínima. Cada grupo se cumple con cualquiera de sus
-- hechizos (el primer rango basta: se busca por nombre). `furia`: lo que
-- cuesta, para no pedir lo imposible. `nombre`: cómo se dice un grupo de varios.
local BUFFS = {
	WARRIOR = { { ids = { 6673 }, furia = 10 } },                              -- Grito de batalla
	MAGE = {
		{ ids = { 1459 } },                                                     -- Intelecto Arcano
		{ ids = { 168, 7302, 6117 }, nombre = L["una armadura de mago"] },       -- Escarcha, Hielo, Mago
	},
	PRIEST = { { ids = { 1243 } }, { ids = { 588 } } },                          -- Palabra de poder: entereza, Fuego interno
	DRUID = { { ids = { 1126 } } },                                              -- Marca de lo Salvaje
	WARLOCK = { { ids = { 687, 706 }, nombre = L["tu piel o armadura demoníaca"] } },
	PALADIN = {
		{ ids = { 465, 7294, 19746, 19876, 19888, 19891, 20218 }, nombre = L["un aura"] },
		{ ids = { 19740, 19742, 20217, 1038, 19977, 20911 }, nombre = L["una bendición"] },
	},
	HUNTER = { { ids = { 13165, 13163, 5118, 13159, 20043, 13161 }, nombre = L["un aspecto"] } },
	SHAMAN = { { ids = { 324 } } },                                              -- Escudo de relámpagos
	ROGUE = {},
}
R.BUFFS = BUFFS

local function nombreHechizo(id)
	local fn = C_Spell and C_Spell.GetSpellName
	if not fn then return nil end
	local ok, n = pcall(fn, id)
	return ok and texto(n) or nil
end

local function conoce(id)
	local Cl = N.Cliente
	if type(Cl) == "table" and type(Cl.ConoceHechizo) == "function" then
		local ok, k = pcall(Cl.ConoceHechizo, id)
		if ok and k then return true end
	end
	if type(Cl) == "table" and type(Cl.HechizoDelJugador) == "function" then
		local ok, k = pcall(Cl.HechizoDelJugador, id)
		if ok and k == true then return true end
	end
	return false
end

-- El aura del jugador con ese nombre: la tabla, false si no está, nil si el
-- cliente no lo dice.
local function aura(id, nombre)
	local U = C_UnitAuras
	if not U then return nil end
	if U.GetPlayerAuraBySpellID then
		local ok, a = pcall(U.GetPlayerAuraBySpellID, id)
		if ok and type(a) == "table" and not (issecretvalue and issecretvalue(a)) then return a end
	end
	if U.GetAuraDataBySpellName and nombre then
		local ok, a = pcall(U.GetAuraDataBySpellName, "player", nombre, "HELPFUL")
		if not ok or (issecretvalue and issecretvalue(a)) then return nil end
		if type(a) == "table" then return a end
		return false
	end
	return nil
end

-- Segundos que le quedan a un aura (math.huge si no se acaba), nil si no se sabe.
local function queda(a)
	local exp = num(a.expirationTime)
	if not exp then return nil end
	if exp == 0 then return math.huge end
	return max(0, exp - ahora())
end

local buff = { estado = "ninguno" } -- para la página: estado, nombre, id
local buffEn = {}                   -- grupo -> GetTime() del último aviso
local buffDicho = {}                -- grupo -> true: ya se avisó esta vez que falta (1.5.6)
local buffGen = 0

local function furia()
	local p = num(UnitPower and UnitPower("player", 1))
	return p or 0
end

-- Un sí del cliente (un valor secreto cuenta como no).
local function si(v)
	if issecretvalue and issecretvalue(v) then return false end
	return v == true
end

-- Muerto, en un vuelo o montado: no es momento de pedir un buff.
local function impedido()
	if combate() then return true end
	if UnitIsDeadOrGhost and si(UnitIsDeadOrGhost("player")) then return true end
	if UnitOnTaxi and si(UnitOnTaxi("player")) then return true end
	if IsMounted and si(IsMounted()) then return true end
	return false
end

local revisarBuffs

local function programar(segundos)
	buffGen = buffGen + 1
	if not segundos or segundos == math.huge then return end
	local mia = buffGen
	N.Despues(max(1, segundos) + 0.2, function()
		if mia == buffGen then revisarBuffs() end
	end)
end

revisarBuffs = function()
	local grupos = BUFFS[claseJugador() or ""]
	if not grupos or #grupos == 0 then
		buff.estado, buff.nombre, buff.id = "ninguno", nil, nil
		cambio()
		return
	end
	local umbral = valor("buffQueda", 0)
	local cada = valor("buffCada", 10) * 60
	local proximo
	local peor -- el primer grupo que falta, para la página
	local algunoConocido = false
	for gi, g in ipairs(grupos) do
		local conocidos = {}
		for _, id in ipairs(g.ids) do
			if conoce(id) then conocidos[#conocidos + 1] = id end
		end
		if #conocidos > 0 then
			algunoConocido = true
			local presente, incierto, resto
			for _, id in ipairs(conocidos) do
				local a = aura(id, nombreHechizo(id))
				if type(a) == "table" then
					presente = a
					break
				elseif a == nil then
					incierto = true
				end
			end
			local nombre = g.nombre or nombreHechizo(conocidos[1]) or "?"
			local falta = false
			if presente then
				resto = queda(presente)
				if umbral > 0 and resto and resto ~= math.huge then
					if resto <= umbral then
						falta = "poco"
					elseif not proximo or resto - umbral < proximo then
						proximo = resto - umbral
					end
				end
			elseif not incierto then
				falta = "falta"
			end
			if falta and not peor then peor = { estado = falta, nombre = nombre, id = conocidos[1] } end
			-- Grito de batalla sin furia no se puede lanzar: no se pide.
			local puede = not g.furia or furia() >= g.furia
			-- 1.5.6 (N8): una vez por motivo. Ya avisado, no se repite hasta que
			-- vuelvas a tenerlo puesto y se te acabe otra vez (y, aun así, a lo
			-- más cada buffCada minutos).
			if presente then buffDicho[gi] = nil end
			local toca = false
			if falta and puede and on("recBuff") and not impedido() and not buffDicho[gi] and ahora() - (buffEn[gi] or -1e9) >= cada then
				buffEn[gi] = ahora()
				toca = true
			end
			if toca and not base then
				buffDicho[gi] = true
				local icono = type(N.Cliente.IconoHechizo) == "function" and N.Cliente.IconoHechizo(conocidos[1]) or nil
				Aviso.Mostrar({
					clave = "buff" .. gi, tipo = "aviso", textura = icono, icono = "ic-aviso",
					titulo = falta == "poco" and format(L["A %s le queda poco"], nombre) or format(L["Te falta %s"], nombre),
					linea = L["Fuera de combate es el mejor momento"],
					texto = g.furia and L["Tienes furia: úsalo antes de la siguiente pelea, te da más poder de ataque a ti y a tu grupo."]
						or L["Lánzalo antes de la siguiente pelea."],
				})
			end
		end
	end
	if peor then
		buff.estado, buff.nombre, buff.id = peor.estado, peor.nombre, peor.id
	elseif algunoConocido then
		buff.estado, buff.nombre, buff.id = "ok", nil, nil
	else
		buff.estado, buff.nombre, buff.id = "noaprendido", nil, nil
	end
	cambio()
	programar(proximo)
end
local revisarBuffsPronto = juntar(1, function() revisarBuffs() end)

function R.Buff() return buff end

-- Para la tarjeta de la clase (Clase.lua): lo mismo que usan los avisos.
R.NombreHechizo, R.Conoce, R.Furia = nombreHechizo, conoce, furia

-- El estado de un grupo (una tabla { ids = { ... } } como las de BUFFS) sin
-- avisar nada: { estado = "ok" | "falta" | "noaprendido" | "nose", id, nombre
-- (el del grupo), activo (el nombre del aura puesta), resto (segundos,
-- math.huge si no se acaba), cargas }. "nose": el cliente no lo dice ahora
-- (un valor secreto).
function R.Grupo(g)
	local out = { estado = "noaprendido", nombre = g.nombre or nombreHechizo(g.ids[1]) }
	local conocidos = {}
	for _, id in ipairs(g.ids) do
		if conoce(id) then conocidos[#conocidos + 1] = id end
	end
	if #conocidos == 0 then return out end
	out.id = conocidos[1]
	out.nombre = g.nombre or nombreHechizo(conocidos[1]) or out.nombre
	local incierto = false
	for _, id in ipairs(conocidos) do
		local a = aura(id, nombreHechizo(id))
		if type(a) == "table" then
			out.estado, out.id = "ok", id
			out.activo = texto(a.name) or nombreHechizo(id)
			out.resto = queda(a)
			out.cargas = num(a.applications)
			return out
		elseif a == nil then
			incierto = true
		end
	end
	out.estado = incierto and "nose" or "falta"
	return out
end

AlfaNucleo.DeUnidad("UNIT_AURA", "player", function(_, unit)
	if unit == "player" and not combate() then revisarBuffsPronto() end
end)
N.Evento("PLAYER_REGEN_ENABLED", function() N.Despues(1, function() revisarBuffs() end) end)
N.Evento("PLAYER_ALIVE", revisarBuffsPronto)
N.Evento("PLAYER_UNGHOST", revisarBuffsPronto)

---------------------------------------------------------------------------
-- Descanso
---------------------------------------------------------------------------

local function leerDescanso()
	local r = num(GetXPExhaustion and GetXPExhaustion()) or 0
	local mx = num(UnitXPMax and UnitXPMax("player")) or 0
	local pct = mx > 0 and r / mx * 100 or 0
	local resting = IsResting and IsResting() == true or false
	return r, pct, resting
end

function R.Descanso()
	return leerDescanso()
end

local descansando
local pctAntes
local nivelAntes -- al subir de nivel el % baja solo (el nivel pide más XP): no es gastar
local descansoEn = -1000

local function revisarDescanso(entrar)
	local r, pct, resting = leerDescanso()
	cambio()
	if maximo() then
		pctAntes, descansando = pct, resting
		return
	end
	local activo = on("recDescanso")
	-- Al entrar a una posada o ciudad. 1.2.8: se lee un segundo después (al
	-- entrar el juego aún no la actualiza) y con menos de 1 % ya no dice «0 %»:
	-- dice que empiezas a juntarla.
	if entrar and resting and descansando == false and activo and ahora() - descansoEn >= 600 then
		descansoEn = ahora()
		N.Despues(1, function()
			local _, p, sigue = leerDescanso()
			if not sigue then return end
			local redondo = floor(p + 0.5)
			-- 2.0.0: la primera vez, tu piedra de hogar (Alfa_Nucleo/Lecciones.lua)
			local leccion = N.Leccion and N.Leccion("posada") or nil
			Aviso.Mostrar({
				clave = "descanso", tipo = "exito", icono = "ic-hoy", sirve = false, leccion = leccion,
				titulo = L["Estás descansando"],
				linea = redondo >= 1 and format(L["XP descansada: %d %% de un nivel"], redondo) or L["Empiezas a juntar XP descansada"],
				texto = leccion and L["Aquí puedes poner tu hogar: habla con el posadero y deja aquí tu piedra de hogar. Al usarla vuelves a esta posada desde donde estés. Y si cierras sesión aquí, juntas XP descansada."]
					or redondo >= 1 and L["En posadas y ciudades acumulas XP descansada: ganas el doble de XP por enemigo hasta gastarla. Si cierras sesión aquí, también se acumula."]
					or L["Aquí juntas XP descansada poco a poco (más si cierras sesión aquí): luego ganas el doble por enemigo hasta gastarla."],
			})
		end)
	end
	-- Al bajar del umbral (con umbral 0: al acabarse). Un aviso, no dos.
	local umbral = valor("descansoBajo", 5)
	local nivel = UnitLevel and UnitLevel("player")
	if type(nivel) ~= "number" or (issecretvalue and issecretvalue(nivel)) then nivel = nil end
	local subio = nivel and nivelAntes and nivel ~= nivelAntes
	if nivel then nivelAntes = nivel end
	if activo and pctAntes and not resting and not subio then
		local cruzo
		if umbral > 0 then
			cruzo = pctAntes > umbral and pct <= umbral
		else
			cruzo = pctAntes > 0 and r <= 0
		end
		if cruzo then
			Aviso.Mostrar({
				clave = "descansoBajo", tipo = "info", icono = "ic-hoy", sirve = false,
				titulo = r <= 0 and L["Se acabó tu XP descansada"] or L["Te queda poca XP descansada"],
				linea = r <= 0 and L["Ahora ganas la XP normal"] or format(L["%d %% de un nivel"], floor(pct + 0.5)),
				texto = L["Para volver a acumularla, descansa (o cierra sesión) en una posada o una ciudad."],
				-- 1.4.3 (UX-A14): y te lleva a la posada más cercana de un clic.
				botones = { { texto = L["Llévame a la posada"], fn = function() irA("innkeeper") end } },
			})
		end
	end
	pctAntes, descansando = pct, resting
end

N.Evento("PLAYER_UPDATE_RESTING", function() revisarDescanso(true) end)
N.Evento("UPDATE_EXHAUSTION", function() revisarDescanso(false) end)
N.Evento("PLAYER_XP_UPDATE", function(_, unit)
	if unit == nil or unit == "player" then revisarDescanso(false) end
end)

---------------------------------------------------------------------------
-- Al entrar, y lo que lee la página
---------------------------------------------------------------------------

local entrado = false
local listoTodo = false -- 10 s después de entrar: el libro de hechizos ya cargó
N.Evento("PLAYER_ENTERING_WORLD", function()
	if entrado then return end
	entrado = true
	local _, pct, resting = leerDescanso()
	pctAntes, descansando = pct, resting
	-- Después de los avisos del motor al entrar (bienvenida, hechizos: 6 s) y
	-- del resumen de la sesión anterior (8 s), que así sale primero.
	N.Despues(10, function()
		listoTodo = true
		contarEntrenar()
		-- 1.3.3: la base, sin avisar (lo de antes de entrar no es nuevo).
		base = true
		local ok, err = pcall(function()
			revisarDurabilidad()
			revisarBolsas()
			revisarBuffs()
		end)
		base = false
		if not ok then N.Error(err) end
	end)
end)

-- Llegar a una ciudad o posada con habilidades por aprender (una vez por nivel).
N.Evento("PLAYER_UPDATE_RESTING", function()
	if not listoTodo or not (on("recEntrenar") and IsResting and IsResting() == true) or combate() or yaAvisado() then return end
	contarEntrenar()
	if entrenar.listo and entrenar.n >= valor("entrenarMin", 1) then avisarEntrenar() end
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	if path:find("^inicio%.dur") or path == "inicio.recDurabilidad" then
		for k in pairs(nivelDur) do nivelDur[k] = nil end
		revisarDurabilidadPronto()
	elseif path == "inicio.bolsasLibres" or path == "inicio.recBolsas" then
		nivelBolsas = 0
		revisarBolsasPronto()
	elseif path:find("^inicio%.buff") or path == "inicio.recBuff" then
		revisarBuffsPronto()
	end
end)

local estado = { equipo = {}, bolsas = {}, entrenar = entrenar, buff = buff, descanso = {} }

function R.Estado()
	local peor = durCache[1]
	estado.equipo.slot = peor and peor.slot or nil
	estado.equipo.pct = peor and peor.pct or nil
	local n = 0
	for _, e in ipairs(durCache) do
		if e.pct <= valor("durAviso", 30) then n = n + 1 end
	end
	estado.equipo.gastadas = n
	local f, t = R.Bolsas()
	estado.bolsas.libres, estado.bolsas.total = f, t
	local r, pct, resting = leerDescanso()
	estado.descanso.xp, estado.descanso.pct, estado.descanso.activo, estado.descanso.maximo = r, pct, resting, maximo()
	return estado
end

-- Lee todo otra vez (al abrir la página).
function R.Leer()
	R.LeerDurabilidad()
	if not entrenar.listo then contarEntrenar() end
end
