-- Alfa - Comercio: precios de la subasta (toxic3000 / La Jauría). GPL-3.0.
--
-- Guarda, por reino y facción, el precio mínimo por unidad de cada objeto en
-- la casa de subastas, con su fecha y un historial corto (un precio por día,
-- 14 días). Los precios son solo de Alfa y llegan de dos lados:
--   * el escaneo completo (Subasta.lua: C_AuctionHouse.ReplicateItems),
--   * lo que el jugador ya busca a mano (eventos de resultados de búsqueda).
-- También anota lo que cuesta comprar cada objeto a un comerciante (al abrir
-- su ventana), para el costo de los reactivos de las recetas.
--
-- API verificada en referencia/.../Blizzard_APIDocumentationGenerated:
--   AuctionHouseDocumentation.lua: GetNumCommoditySearchResults,
--   GetCommoditySearchResultInfo (unitPrice), GetCommoditySearchResultsQuantity,
--   GetNumItemSearchResults, GetItemSearchResultInfo (buyoutAmount, quantity),
--   GetBrowseResults (BrowseResultInfo.minPrice, totalQuantity, itemKey) y los
--   eventos COMMODITY_SEARCH_RESULTS_UPDATED/ADDED, ITEM_SEARCH_RESULTS_UPDATED/
--   ADDED, AUCTION_HOUSE_BROWSE_RESULTS_UPDATED/ADDED.
--   MerchantFrameDocumentation.lua: C_MerchantFrame.GetItemInfo, MERCHANT_SHOW.
--   GetMerchantNumItems / GetMerchantItemID: globales clásicas que el motor ya
--   usa (Alfa/QoL/Buy.lua).

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, pairs, floor, tonumber, tostring = type, pairs, math.floor, tonumber, tostring
local DIA = 86400
local HISTORIA = 14

M.ID = "comercio"

-- 1.5.0 (C60): el día del historial es TU día (la medianoche de tu reloj), no
-- el del meridiano de Greenwich: un precio visto a las 11 de la noche ya no cae
-- en «mañana». El desfase de tu hora se calcula una vez por hora de juego
-- (cambia con el horario de verano).
local desfase, desfaseDesde, desfaseHasta = 0, 1, 0
local function calcularDesfase(t)
	local fecha, hora = rawget(_G, "date") or (os and os.date), rawget(_G, "time") or (os and os.time)
	if type(fecha) ~= "function" or type(hora) ~= "function" then return 0 end
	local ok, l = pcall(fecha, "*t", t)
	local ok2, u = pcall(fecha, "!*t", t)
	if not (ok and ok2 and type(l) == "table" and type(u) == "table") then return 0 end
	u.isdst = l.isdst
	local okL, tl = pcall(hora, l)
	local okU, tu = pcall(hora, u)
	if not (okL and okU and type(tl) == "number" and type(tu) == "number") then return 0 end
	return tl - tu
end
-- 1.7.0 (E4): el desfase de cada hora se recuerda (hasta 256 horas): la poda
-- y el tope leen precios de días distintos uno tras otro y antes se calculaba
-- otra vez en cada uno (7 000 precios: 41 ms en el banco).
local desfases, nDesfases = {}, 0
function M.DiaDe(t)
	t = tonumber(t) or 0
	if t < desfaseDesde or t >= desfaseHasta then
		local desde = t - t % 3600
		local d = desfases[desde]
		if not d then
			if nDesfases >= 256 then desfases, nDesfases = {}, 0 end
			d = calcularDesfase(t)
			desfases[desde], nDesfases = d, nDesfases + 1
		end
		desfase, desfaseDesde, desfaseHasta = d, desde, desde + 3600
	end
	return floor((t + desfase) / DIA)
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------

function M.Ahora()
	local C = N.Cliente
	if C and C.Ahora then
		local t = C.Ahora()
		if type(t) == "number" then return t end
	end
	return time and time() or 0
end

function M.Ajuste(clave) return N.Get(M.ID, clave) end

-- 1.3.7: N.Reino recuerda tu reino cuando el juego lo da vacío (Nucleo.lua).
-- -> el reino ("?" si no se sabe), seguro (del juego o de este personaje)
local function nombreReino()
	local r, seguro
	if N.Reino then r, seguro = N.Reino() else r, seguro = GetRealmName and GetRealmName(), true end
	if type(r) ~= "string" or r == "" then return "?", false end
	return r, seguro
end

-- "Reino-Facción": cada casa de subastas tiene sus precios.
function M.ClaveReino()
	local C = N.Cliente
	local f = C and C.Faccion and C.Faccion() or "Neutral"
	if type(f) ~= "string" then f = "Neutral" end
	return (nombreReino()) .. "-" .. f
end

function M.NombrePersonaje()
	local n = UnitName and UnitName("player")
	if type(n) ~= "string" or n == "" then n = "?" end
	return n
end

function M.ClavePersonaje()
	return M.NombrePersonaje() .. "-" .. (nombreReino())
end

-- "hace 5 min" / "hace 3 h" / "hace 2 d".
function M.Hace(t)
	if type(t) ~= "number" then return L["sin fecha"] end
	local s = M.Ahora() - t
	if s < 60 then return L["hace un momento"] end
	if s < 3600 then return L["hace %d min"]:format(floor(s / 60)) end
	if s < 2 * DIA then return L["hace %d h"]:format(floor(s / 3600)) end
	return L["hace %d d"]:format(floor(s / DIA))
end

-- "+700%" / "-20%".
function M.Porcentaje(f)
	if type(f) ~= "number" then return "" end
	local p = floor(f * 100 + 0.5)
	return (p > 0 and "+" or "") .. p .. "%"
end

function M.Dinero(cobre) return N.Dinero(cobre or 0) end

-- Avisar a la página y a la barra de la subasta que algo cambió.
local avisoPendiente = false
function M.Cambio()
	M.version = (M.version or 0) + 1
	if avisoPendiente then return end
	avisoPendiente = true
	local function avisar()
		avisoPendiente = false
		N.Emitir("ALFA_COMERCIO")
	end
	-- 1.3.7: con el reloj de Alfa (N.Una), no un C_Timer suelto.
	if N.Una then N.Una("comercio.cambio", 0.2, avisar) else avisar() end
end

---------------------------------------------------------------------------
-- Tareas por lotes: el trabajo largo (escaneo completo, recetas) corre en
-- una corrutina que cede el cuadro al pasar su presupuesto de tiempo, así el
-- juego no se congela.
---------------------------------------------------------------------------

-- 1.4.8 (O45): 3 ms por cuadro (antes 8: en un equipo modesto se notaba el
-- tirón al escanear la subasta). Sin reloj del juego, 150 pasos.
M.PRESUPUESTO_MS = 3
local PASOS_SIN_RELOJ = 150
local tareas = {}
local motor = CreateFrame("Frame")
motor:Hide()
local reloj = type(debugprofilestop) == "function" and debugprofilestop or nil
local inicio, pasos = 0, 0
-- 1.5.7 (H3, navegación): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea): cada
-- pedazo toma lo que queda del cuadro, hasta PRESUPUESTO_MS (y 0,5 ms como mínimo).
local limite = M.PRESUPUESTO_MS

-- Para las pruebas: otro reloj (en ms).
function M.UsarReloj(fn) reloj = type(fn) == "function" and fn or nil end

-- Llamar dentro de una tarea cada tanto: cede si ya se usó el cuadro.
function M.Ceder()
	pasos = pasos + 1
	if reloj then
		if reloj() - inicio < limite then return end
	elseif pasos < PASOS_SIN_RELOJ then
		return
	end
	coroutine.yield()
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function correr()
	local t = tareas[1]
	if not t then
		motor:Hide()
		return
	end
	-- 1.3.7: el escaneo de la subasta y la lectura de recetas esperan a que
	-- termine el combate (siguen donde iban). 1.4.8 (O45): en pausa de verdad,
	-- sin mirar cada cuadro: el motor se apaga y lo prende el fin del combate.
	if enCombate() then
		motor:Hide()
		return
	end
	local Tr = N.Tarea -- (1.5.7, H3)
	limite = Tr and Tr.Limite and Tr.Limite(M.PRESUPUESTO_MS, 0.5) or M.PRESUPUESTO_MS
	local tt = Tr and Tr.Abrir and Tr.Abrir()
	inicio, pasos = reloj and reloj() or 0, 0
	local ok, err = coroutine.resume(t.co)
	if Tr and Tr.Cerrar then Tr.Cerrar(tt) end
	if not ok then
		table.remove(tareas, 1)
		if t.alFallar then pcall(t.alFallar, err) end
		N.Error(err)
	elseif coroutine.status(t.co) == "dead" then
		table.remove(tareas, 1)
	end
	if #tareas == 0 then motor:Hide() end
end
motor:SetScript("OnUpdate", correr)
M.motorTareas = motor -- para las pruebas

-- nombre: una sola tarea con ese nombre a la vez (la nueva reemplaza a la que
-- aún no empieza). -> true si quedó en cola.
function M.Tarea(nombre, fn, alFallar)
	for i = 2, #tareas do
		if tareas[i].nombre == nombre then table.remove(tareas, i) break end
	end
	if tareas[1] and tareas[1].nombre == nombre then return false end
	tareas[#tareas + 1] = { nombre = nombre, co = coroutine.create(fn), alFallar = alFallar }
	if not enCombate() then motor:Show() end
	return true
end

N.Evento("PLAYER_REGEN_ENABLED", function()
	if #tareas > 0 then motor:Show() end
end)

function M.Ocupado(nombre)
	for i = 1, #tareas do
		if tareas[i].nombre == nombre then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Datos guardados
--   N.Datos("comercio") = {
--     reinos = { ["Reino-Facción"] = {
--       p = { [itemID] = "precio,fecha,cantidad,fuente" },       -- fuente 1 escaneo, 2 búsqueda
--           (1.4.9, O47: una cadena; antes { precio, fecha, cantidad, fuente }, que se lee igual
--           y se reescribe al podar. M.LeerPrecio(e) lee las dos formas)
--       b = { [itemID] = "precio:cantidad,..." },              -- 1.4.9 (C58): las 10 subastas
--           más baratas de tu última búsqueda (por unidad), para el costo de N (M.CostoDeN)
--       h = { [itemID] = "día:precio,día:precio" },             -- historial corto
--       escaneo = { fecha, objetos, subastas },                  -- último escaneo completo
--       pedido = fecha,                                          -- última petición de escaneo
--     } },
--     comprar = { [itemID] = precio por unidad con el comerciante },
--     recetas, encantar  (Recetas.lua)
--   }
---------------------------------------------------------------------------

-- 1.8.7 (C1): lo guardado de precios en texto compacto, como el recetario de la 1.7.2. Cada reino llevaba tres
-- tablas con miles de entradas («[12345] = "100,2000,1,1",» entre tabuladores y comillas); ahora son tres textos
-- («12345=100,2000,1,1;»). Se abren una sola vez al primer M.Datos() de la sesión (todo el código sigue leyendo
-- r.p, r.h y r.b como siempre) y se vuelven a cerrar al salir. Lo que no cabe en el formato (precios en la forma
-- vieja de tabla) se queda como estaba. El tope de precios no se toca: es solo el formato.
local TEXTO_DE = { p = "ps", h = "hs", b = "bs" }
local juntarHistoria -- (más abajo)
local JUNTO_AL_CORTO = { h = "hs2", b = "bs2" }
local abiertoDatos -- (lo abierto esta sesión; si algo lo pide después de cerrar, se vuelve a abrir: nunca se esconde nada)

local function codificarMapa(t)
	local partes, n = {}, 0
	for id, v in pairs(t) do
		if type(id) ~= "number" or type(v) ~= "string" or v:find("[^%d,:+]") then return nil end
		n = n + 1
		partes[n] = id .. "=" .. v .. ";"
	end
	if n == 0 then return nil end
	return table.concat(partes)
end
M.CodificarMapa = codificarMapa

-- 1.9.1 (23): los precios, aún más cortos (175 KB -> 71 KB en la cuenta de Toxic, los mismos 4 000 precios con todo lo
-- suyo). El texto empieza con «2;» y va por número de objeto: cada renglón guarda la diferencia con el de antes (objeto y
-- fecha), el precio de costumbre como diferencia con el precio, y los números en base 36:
--   «objeto,precio,fecha,cantidad,fuente[,días[,costumbre]];»   (fecha vacía = la de antes; fuente vacía = 1)
-- Si algún precio no se puede escribir así, o al volver a leerlo no queda idéntico, se usa el formato de la 1.8.7.
local CIFRAS = "0123456789abcdefghijklmnopqrstuvwxyz"
local TOPE36 = 2 ^ 31 -- (tonumber(s, 36) usa 32 bits)
local function a36(n)
	if n < 36 then return CIFRAS:sub(n + 1, n + 1) end
	local s = ""
	while n > 0 do
		local m = n % 36
		s = CIFRAS:sub(m + 1, m + 1) .. s
		n = (n - m) / 36
	end
	return s
end
local function conSigno(n) return a36(n >= 0 and 2 * n or -2 * n - 1) end
local function deSigno(s)
	local n = tonumber(s, 36)
	return n % 2 == 0 and n / 2 or -(n + 1) / 2
end

local function abrirCorto(s, destino)
	-- (lo que se repite, fecha, cantidad, fuente y días, se convierte una vez: la mitad del tiempo)
	local n, id, fecha, textoFecha = 0, 0, 0, ",0"
	local suelto = setmetatable({}, { __index = function(t, k) local v = "," .. tonumber(k, 36) t[k] = v return v end })
	suelto[""] = ""
	local tonumber = tonumber
	for i, p, f, c, fu, d, c2 in s:gmatch("(%w+),(%w+),(%w*),(%w+),(%w*),?(%w*),?(%w*);") do
		id = id + tonumber(i, 36)
		if f ~= "" then fecha = fecha + deSigno(f) textoFecha = "," .. fecha end
		if destino[id] == nil then
			local precio = tonumber(p, 36)
			fu = fu == "" and ",1" or suelto[fu]
			if c2 == "" then
				destino[id] = precio .. textoFecha .. suelto[c] .. fu .. suelto[d]
			else
				local m = tonumber(c2, 36)
				destino[id] = precio .. textoFecha .. suelto[c] .. fu .. suelto[d] .. "," .. (precio + (m % 2 == 0 and m / 2 or -(m + 1) / 2))
			end
			n = n + 1
		end
	end
	return n
end

local function cerrarCorto(t)
	local ids = {}
	for id, v in pairs(t) do
		if type(id) ~= "number" or type(v) ~= "string" or id < 0 or id >= TOPE36 or id % 1 ~= 0 then return nil end
		ids[#ids + 1] = id
	end
	if #ids == 0 then return nil end
	table.sort(ids)
	local partes, antesId, antesFecha = { "2;" }, 0, 0
	for k = 1, #ids do
		local id = ids[k]
		local p, f, c, fu, d, c2 = t[id]:match("^(%d+),(%d+),(%d+),(%d+),?(%d*),?(%d*)$")
		p, f, c, fu = tonumber(p), tonumber(f), tonumber(c), tonumber(fu)
		if not p then return nil end
		local s = a36(id - antesId) .. "," .. a36(p) .. "," .. (f == antesFecha and "" or conSigno(f - antesFecha)) .. "," .. a36(c)
			.. "," .. (fu == 1 and "" or a36(fu))
		if d ~= "" then s = s .. "," .. a36(tonumber(d)) end
		if c2 ~= "" then s = s .. "," .. conSigno(tonumber(c2) - p) end
		partes[k + 1] = s .. ";"
		antesId, antesFecha = id, f
	end
	local texto = table.concat(partes)
	-- (se vuelve a leer: solo se guarda así si queda idéntico)
	local otra = {}
	if abrirCorto(texto, otra) ~= #ids then return nil end
	for id, v in pairs(t) do if otra[id] ~= v then return nil end end
	return texto
end
M.CerrarPrecios, M.AbrirPrecios = cerrarCorto, abrirCorto -- (para el banco)

function M.AbrirDatos(d)
	d = d or N.Datos(M.ID)
	abiertoDatos = d
	if type(d.reinos) ~= "table" then return 0 end
	local n = 0
	for _, r in pairs(d.reinos) do
		if type(r) == "table" then
			for campo, clave in pairs(TEXTO_DE) do
				local s = r[clave]
				if type(s) == "string" then
					local destino = type(r[campo]) == "table" and r[campo] or {}
					r[campo] = destino
					for id, v in s:gmatch("(%d+)=([^;]*);") do
						id = tonumber(id)
						if destino[id] == nil then destino[id] = v n = n + 1 end
					end
					r[clave] = nil
				end
			end
			-- (1.9.1: el texto corto y lo que va con él, en sus propias claves: una versión de antes no lo entiende y lo
			-- borraría. Lo que ella haya anotado mientras tanto es más nuevo y gana)
			for campo, clave in pairs(JUNTO_AL_CORTO) do
				local s = r[clave]
				if type(s) == "string" then
					local destino = type(r[campo]) == "table" and r[campo] or {}
					r[campo], r[clave] = destino, nil
					for id, v in s:gmatch("(%d+)=([^;]*);") do
						id = tonumber(id)
						if destino[id] == nil then destino[id] = v n = n + 1
						elseif campo == "h" then destino[id] = juntarHistoria(v, destino[id]) end
					end
				end
			end
			if type(r.ps2) == "string" then
				r.p = type(r.p) == "table" and r.p or {}
				n = n + abrirCorto(r.ps2, r.p)
				r.ps2 = nil
			end
		end
	end
	return n
end

function M.CerrarDatos()
	local d = N.Datos(M.ID)
	abiertoDatos = nil
	if type(d.reinos) ~= "table" then return 0 end
	local n = 0
	for _, r in pairs(d.reinos) do
		if type(r) == "table" then
			local p = r.p
			local corto = type(p) == "table" and next(p) ~= nil and cerrarCorto(p) or nil
			if corto then
				-- (y un precio como antes, el más nuevo: con ninguno, la 1.9.0 da el reino por vacío y lo tira)
				local id, fecha
				for i, v in pairs(p) do
					local f = tonumber(tostring(v):match("^%d+,(%d+)")) or 0
					if not fecha or f > fecha then id, fecha = i, f end
				end
				r.ps2, r.ps, r.p = corto, id .. "=" .. p[id] .. ";", nil
				n = n + 1
			end
			for campo, clave in pairs(TEXTO_DE) do
				local t = r[campo]
				local texto = type(t) == "table" and next(t) ~= nil and codificarMapa(t) or nil
				if texto then r[corto and JUNTO_AL_CORTO[campo] or clave], r[campo] = texto, nil n = n + 1 end
			end
		end
	end
	return n
end
-- 1.9.1 (23): al final de la salida. Con el oyente de siempre, el recetario (el que seguía) volvía a abrir los precios un
-- instante después y se guardaban enteros: lo de la 1.8.7 nunca llegó al archivo de nadie.
N.AlFinal(function()
	N.Intentar("comercio.recetario", M.CerrarCatalogo)
	N.Intentar("comercio.precios", M.CerrarDatos)
end)

function M.Datos()
	local d = N.Datos(M.ID)
	if abiertoDatos ~= d then M.AbrirDatos(d) end
	d.reinos = type(d.reinos) == "table" and d.reinos or {}
	d.comprar = type(d.comprar) == "table" and d.comprar or {}
	d.comprarT = type(d.comprarT) == "table" and d.comprarT or {}
	d.comprarDe = type(d.comprarDe) == "table" and d.comprarDe or {}
	return d
end

function M.Reino(clave)
	local d = M.Datos()
	clave = clave or M.ClaveReino()
	local r = d.reinos[clave]
	if type(r) ~= "table" then
		r = {}
		d.reinos[clave] = r
	end
	r.p = type(r.p) == "table" and r.p or {}
	r.h = type(r.h) == "table" and r.h or {}
	return r
end

-- 1.4.3 (plan 12): el historial ocupaba dos tercios de lo guardado de Alfa
-- (690 KB de 1,1 MB en la cuenta de Toxic): cada punto repetía el día entero
-- («20776:2799»). Ahora el primero lleva el día y los demás, cuántos días
-- después («20773:1090,+3:2799,+1:2799»). Se leen las dos formas (lo viejo
-- se reescribe solo al podar).
--   M.LeerHistoria(s) -> { { dia, precio }, ... }   M.EscribirHistoria(lista, desde) -> texto
function M.LeerHistoria(s)
	local lista = {}
	if type(s) ~= "string" then return lista end
	local antes
	for mas, d, p in s:gmatch("(%+?)(%d+):(%d+)") do
		d = tonumber(d)
		if mas == "+" and antes then d = antes + d end
		antes = d
		lista[#lista + 1] = { d, tonumber(p) }
	end
	return lista
end

function M.EscribirHistoria(lista, desde)
	local partes, antes = {}, nil
	for i = desde or 1, #lista do
		local d, p = lista[i][1], lista[i][2]
		if antes and d > antes then partes[#partes + 1] = "+" .. (d - antes) .. ":" .. p
		else partes[#partes + 1] = d .. ":" .. p end
		antes = d
	end
	return #partes > 0 and table.concat(partes, ",") or nil
end

-- 1.5.0 (O46): el historial se lee y se escribe en dos listas que se
-- reusan (días y precios): anotar un precio ya no arma tablas nuevas (el
-- escaneo de la subasta anota miles seguidas).
local dias, precios, partes = {}, {}, {}
local function leerEn(s)
	local n, antes = 0, nil
	if type(s) ~= "string" then return 0 end
	for mas, d, p in s:gmatch("(%+?)(%d+):(%d+)") do
		d = tonumber(d)
		if mas == "+" and antes then d = antes + d end
		antes = d
		n = n + 1
		dias[n], precios[n] = d, tonumber(p)
	end
	return n
end
local function escribirDe(desde, n)
	local k, antes = 0, nil
	for i = desde, n do
		local d, p = dias[i], precios[i]
		k = k + 1
		if antes and d > antes then partes[k] = "+" .. (d - antes) .. ":" .. p else partes[k] = d .. ":" .. p end
		antes = d
	end
	for i = #partes, k + 1, -1 do partes[i] = nil end
	return k > 0 and table.concat(partes, ",", 1, k) or nil
end
M.LeerHistoriaEn = function(s) return leerEn(s), dias, precios end

-- Agrega el precio del día al historial (el mínimo del día).
function M.Historia(r, id, precio, fecha)
	local dia = M.DiaDe(fecha)
	local n = leerEn(r.h[id])
	if n > 0 and dias[n] == dia then
		if precio < precios[n] then precios[n] = precio end
	else
		n = n + 1
		dias[n], precios[n] = dia, precio
	end
	r.h[id] = escribirDe(math.max(1, n - HISTORIA + 1), n)
end

-- 1.5.0 (C59): la mediana de una parte de la lista (sin tocarla): un día raro
-- (alguien que vendió regalado, o a precio de locura) ya no mueve la tendencia.
local orden = {}
local function mediana(lista, desde, hasta)
	local k = 0
	for i = desde, hasta do
		k = k + 1
		orden[k] = lista[i]
	end
	for i = #orden, k + 1, -1 do orden[i] = nil end
	if k == 0 then return nil end
	table.sort(orden)
	if k % 2 == 1 then return orden[(k + 1) / 2] end
	return (orden[k / 2] + orden[k / 2 + 1]) / 2
end
M.Mediana = mediana

-- Tendencia: el último precio contra la mediana de los anteriores.
-- -> fracción (+0.12 = sube 12 %) o nil sin historia suficiente.
function M.Tendencia(id)
	local r = M.Reino()
	local s = r.h[id]
	if type(s) ~= "string" then
		-- 1.7.0 (E4): sin historia, contra su precio de costumbre (3 días vistos o más).
		local precio, _, _, _, _, normal = M.LeerPrecio(r.p[id])
		if not (precio and normal and normal > 0 and M.DiasVistos(id, r) >= 3) then return nil end
		return (precio - normal) / normal
	end
	local n = leerEn(s)
	if n < 2 then return nil end
	local base = mediana(precios, 1, n - 1)
	if not base or base <= 0 then return nil end
	return (precios[n] - base) / base
end

-- 1.4.3 (plan 56): la tendencia en palabras, con tus propias lecturas (hacen
-- falta 3 días de historial). Menos de un 5 % arriba o abajo es «estable».
-- -> texto, tono ("exito" sube | "aviso" baja | "textoSuave" estable), fracción | nil
M.TENDENCIA_MIN = 0.05
function M.TextoTendencia(id)
	local r = M.Reino()
	-- (1.7.0, E4: sin historia, con 3 días vistos y su precio de costumbre)
	if #M.LeerHistoria(r.h[id]) < 3 and not (r.h[id] == nil and M.DiasVistos(id, r) >= 3) then return nil end
	local t = M.Tendencia(id)
	if not t then return nil end
	local p = math.floor(math.abs(t) * 100 + 0.5)
	if t >= M.TENDENCIA_MIN then return L["Va subiendo: %d %% sobre lo de estos días"]:format(p), "exito", t end
	if t <= -M.TENDENCIA_MIN then return L["Va bajando: %d %% bajo lo de estos días"]:format(p), "aviso", t end
	return L["Estable estos días"], "textoSuave", t
end

-- 1.4.9 (O47): un precio guardado, en cadena (o en tabla, de antes).
-- 1.7.0 (E4): con un quinto campo, los días en que se vio de los últimos 14
-- (una máscara: el bit 0 es el día de la fecha, el bit k, k días antes). Así
-- se sabe qué tan seguido sale cualquier objeto sin guardar su historia.
-- Y un sexto: su precio de costumbre (un promedio que se mueve con el precio
-- de cada día anterior), para las gangas y la tendencia de lo que no lleva historia.
-- -> precio, fecha, cantidad, fuente, dias (máscara | nil si es de antes), normal | nil
function M.LeerPrecio(e)
	if type(e) == "string" then
		local a, b, c, d, m, n = e:match("^(%d+),(%d+),(%d*),(%d*),?(%d*),?(%d*)$")
		if not a then return nil end
		return tonumber(a), tonumber(b), tonumber(c) or 0, tonumber(d) or 2, tonumber(m), tonumber(n)
	elseif type(e) == "table" then
		local a, b = tonumber(e[1]), tonumber(e[2])
		if not a then return nil end
		return a, b, tonumber(e[3]) or 0, tonumber(e[4]) or 2, tonumber(e[5]), tonumber(e[6])
	end
	return nil
end
function M.EscribirPrecio(precio, fecha, cantidad, fuente, dias, normal)
	local s = floor(precio) .. "," .. floor(tonumber(fecha) or 0) .. "," .. floor(tonumber(cantidad) or 0) .. "," .. floor(tonumber(fuente) or 2)
	dias, normal = tonumber(dias), tonumber(normal)
	if normal and normal > 0 then
		s = s .. "," .. floor(dias or 1) .. "," .. floor(normal + 0.5)
	elseif dias and dias > 1 then
		s = s .. "," .. floor(dias) -- (1 = solo el día de la fecha: no hace falta)
	end
	return s
end

---------------------------------------------------------------------------
-- 1.7.0 (E4): la historia, solo de lo que te importa
--
-- Antes cada objeto con precio llevaba 14 días de historia: tras un escaneo
-- completo eran 7 000 objetos y lo guardado pasaba de 1 MB. Ahora llevan
-- historia (la tendencia, el mínimo y el máximo de estos días) solo:
--   * lo que tienes (bolsas, banco o puesto, de tus personajes de esta facción),
--   * lo que fabricas (reactivos y productos de tus recetas),
--   * lo que buscas (la lista de compras, las recetas que buscas) y tus subastas.
-- Lo demás guarda su último precio, en qué días se vio (la máscara) y, si
-- se ve seguido, su precio de costumbre (normal): con eso salen las gangas y
-- la tendencia sin guardar 14 días de cada cosa. Lo guardado queda acotado
-- por lo que tienes, no por cuántas veces escaneas.
---------------------------------------------------------------------------
M.VENTANA_DIAS = 14
M.RELEVANTES_SEG = 60
M.NORMAL_PESO = 0.3 -- cuánto pesa cada día nuevo en el precio de costumbre
local TOPE_MASCARA = 2 ^ M.VENTANA_DIAS

-- La máscara de días movida `dias` días hacia hoy (lo que pasó de 14 se va).
function M.CorrerDias(mascara, dias)
	mascara = tonumber(mascara) or 1
	dias = floor(tonumber(dias) or 0)
	if dias <= 0 then return mascara end
	if dias >= M.VENTANA_DIAS then return 0 end
	return (mascara * 2 ^ dias) % TOPE_MASCARA
end

-- Cuántos días tiene la máscara.
function M.ContarDias(mascara)
	mascara = floor(tonumber(mascara) or 0)
	local n = 0
	while mascara > 0 do
		n = n + mascara % 2
		mascara = floor(mascara / 2)
	end
	return n
end

-- Lo guardado antes de la 1.7.0 no trae la máscara: sale de su historia
-- (un punto por día), contada desde el día de su precio. -> máscara | nil
function M.MascaraDeHistoria(s, diaFecha)
	if type(s) ~= "string" or not diaFecha then return nil end
	local n = leerEn(s) -- (llena dias y precios)
	local m = 0
	for i = 1, n do
		local k = diaFecha - dias[i]
		if k >= 0 and k < M.VENTANA_DIAS then
			local bit = 2 ^ k
			if floor(m / bit) % 2 == 0 then m = m + bit end
		end
	end
	return m > 0 and m or nil
end

-- Días en que se vio el objeto, de los últimos 14 contados desde hoy.
function M.DiasVistos(id, r)
	r = r or M.Reino()
	local _, fecha, _, _, mascara = M.LeerPrecio(r.p[id])
	if not fecha then return 0 end
	return M.ContarDias(M.CorrerDias(mascara or 1, M.DiaDe(M.Ahora()) - M.DiaDe(fecha)))
end

-- Lo que te importa (se arma una vez por minuto como mucho): { [id] = true }
local relevantes, relevantesEn = nil, -1e9
function M.OlvidarRelevantes() relevantes = nil end
function M.Relevantes()
	local t = GetTime and GetTime() or 0
	if relevantes and t - relevantesEn < M.RELEVANTES_SEG then return relevantes end
	local s = {}
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.IdsCuenta) == "function" then
		local ok, ids = pcall(B.IdsCuenta)
		if ok and type(ids) == "table" then
			for id in pairs(ids) do s[id] = true end
		end
	end
	if M.Personajes then
		local ok, lista = pcall(M.Personajes)
		for _, p in ipairs(ok and type(lista) == "table" and lista or {}) do
			local recetas = type(p.ficha) == "table" and type(p.ficha.r) == "table" and p.ficha.r or {}
			for _, rec in pairs(recetas) do
				if type(rec) == "table" then
					if type(rec.o) == "number" then s[rec.o] = true end
					if type(rec.r) == "table" then
						for i = 1, #rec.r, 2 do
							if type(rec.r[i]) == "number" then s[rec.r[i]] = true end
						end
					end
				end
			end
		end
	end
	if M.Buscados then
		local ok, b = pcall(M.Buscados)
		for id in pairs(ok and type(b) == "table" and b or {}) do s[id] = true end
	end
	if M.RecetasBuscadas and M.RecetasBuscadas.Lista then
		local ok, l = pcall(M.RecetasBuscadas.Lista)
		for _, e in ipairs(ok and type(l) == "table" and l or {}) do s[e.id] = true end
	end
	local r = M.Reino()
	for id in pairs(type(r.mio) == "table" and r.mio or {}) do s[id] = true end
	relevantes, relevantesEn = s, t
	return s
end

-- ¿Lleva historia? Solo lo que te importa.
function M.ConHistoria(id)
	return M.Relevantes()[id] == true
end

-- El precio de costumbre: de la historia (el promedio de los días antes del
-- de su precio) o el que guarda el precio. -> cobre | nil (sin 2 días vistos)
function M.Normal(id, r)
	r = r or M.Reino()
	local s = type(r.h) == "table" and r.h[id] or nil
	local precio, fecha, _, _, _, normal = M.LeerPrecio(r.p[id])
	if type(s) == "string" then
		local n = leerEn(s)
		local hasta = fecha and M.DiaDe(fecha) or math.huge
		local suma, k = 0, 0
		for i = 1, n do
			if dias[i] < hasta and precios[i] > 0 then suma, k = suma + precios[i], k + 1 end
		end
		if k >= 2 then return suma / k end
	end
	if precio and normal and M.DiasVistos(id, r) >= 2 then return normal end
	return nil
end

-- Guarda un precio visto (por unidad, en cobre).
function M.Anotar(id, precio, cantidad, fuente, fecha, r)
	if type(id) ~= "number" or type(precio) ~= "number" or precio <= 0 then return end
	r = r or M.Reino()
	fecha = fecha or M.Ahora()
	precio = floor(precio)
	-- 1.7.0 (E4): los días en que se vio, su precio de costumbre (al pasar a
	-- otro día, el último precio del día de antes entra en el promedio) y la
	-- historia solo si te importa.
	local precioAntes, fechaAntes, _, _, mascara, normal = M.LeerPrecio(r.p[id])
	if fechaAntes then
		local salto = M.DiaDe(fecha) - M.DiaDe(fechaAntes)
		mascara = M.CorrerDias(mascara or 1, salto)
		if mascara % 2 == 0 then mascara = mascara + 1 end
		if salto > 0 and precioAntes then
			normal = normal and (normal + (precioAntes - normal) * M.NORMAL_PESO) or precioAntes
		end
	else
		mascara, normal = 1, nil
	end
	r.cambios = (tonumber(r.cambios) or 0) + 1 -- (1.9.9: AlfaComercio.CambiosDePrecio; quien guardó una cuenta sabe si llegó otro)
	r.p[id] = M.EscribirPrecio(precio, fecha, type(cantidad) == "number" and cantidad or 0, fuente or 2, mascara, normal)
	if M.ConHistoria(id) then
		M.Historia(r, id, precio, fecha)
	elseif r.h[id] ~= nil then
		r.h[id] = nil
	end
end

-- 1.4.9 (C58): las 10 subastas más baratas que viste (por unidad) y cuánto hay de cada una.
M.ESCALERA = 10
function M.AnotarEscalera(id, lista, r)
	if type(id) ~= "number" or type(lista) ~= "table" then return end
	r = r or M.Reino()
	r.b = type(r.b) == "table" and r.b or {}
	table.sort(lista, function(a, b) return a[1] < b[1] end)
	local partes = {}
	for i = 1, math.min(#lista, M.ESCALERA) do
		local u, q = floor(lista[i][1] + 0.5), floor(lista[i][2] or 1)
		if u > 0 and q > 0 then partes[#partes + 1] = u .. ":" .. q end
	end
	r.b[id] = #partes > 0 and table.concat(partes, ",") or nil
end
function M.Escalera(id)
	local r = M.Reino()
	local s = type(r.b) == "table" and r.b[id] or nil
	local out = {}
	if type(s) ~= "string" then return out end
	for u, q in s:gmatch("(%d+):(%d+)") do out[#out + 1] = { tonumber(u), tonumber(q) } end
	return out
end
-- Lo que cuestan n: el comerciante si es más barato; si no, subiendo la
-- escalera de subastas (lo que no alcanza, al último precio visto).
-- -> total | nil, completo (false si falta saber el precio)
function M.CostoDeN(id, n)
	n = tonumber(n) or 0
	if n <= 0 then return 0, true end
	local com = M.Datos().comprar[id]
	if type(com) ~= "number" then com = nil end
	local escalera = M.Escalera(id)
	if #escalera == 0 then
		local c = M.CostoCompra(id)
		if not c then return nil, false end
		return c * n, true
	end
	if com and com <= escalera[1][1] then return com * n, true end
	local total, falta, ultimo = 0, n, escalera[1][1]
	for _, e in ipairs(escalera) do
		local u, q = e[1], e[2]
		if com and u >= com then break end -- de aquí en adelante, mejor el comerciante
		local k = math.min(falta, q)
		total, falta, ultimo = total + k * u, falta - k, u
		if falta <= 0 then break end
	end
	if falta > 0 then total = total + falta * (com or ultimo) end
	return total, true
end

-- Lo viejo se olvida (1.2.0): un precio de hace más de PODAR_DIAS días ya no
-- dice nada, y sin podar los datos guardados crecían para siempre (más lento
-- al entrar y al salir del juego). Un reino sin nada reciente se borra.
local PODAR_DIAS = 30 -- 1.4.9 (O47): antes 45 (y 60 antes de la 1.4.3)
-- 1.4.0: tope a la historia. Cada punto de la historia vale HISTORIA_DIAS
-- días (la tendencia compara lo de ahora con lo reciente), y un reino guarda a
-- lo más TOPE_OBJETOS objetos: si pasa, se van los vistos hace más tiempo.
local HISTORIA_DIAS = 30
local TOPE_OBJETOS = 4000 -- 1.4.9 (O47): antes 6000 (y 8000 antes de la 1.4.3)
M.TOPE_OBJETOS, M.HISTORIA_DIAS = TOPE_OBJETOS, HISTORIA_DIAS

local function historiaReciente(s, desdeDia)
	if type(s) ~= "string" then return nil end
	local quedan = {}
	for _, e in ipairs(M.LeerHistoria(s)) do
		if e[1] >= desdeDia then quedan[#quedan + 1] = e end
	end
	return M.EscribirHistoria(quedan)
end

-- 1.4.3 (plan 13): también lo demás que guarda Comercio, con fecha y tope:
-- las fotos de tus subastas de cada personaje (SUBASTAS_DIAS), el último
-- precio que pusiste (PODAR_DIAS) y lo que Alfa vio que compras a un
-- comerciante («¿Siempre a la mano?», VISTOS_TOPE por personaje).
local SUBASTAS_DIAS, VISTOS_TOPE = 14, 150
M.SUBASTAS_DIAS = SUBASTAS_DIAS

local function podarResto(d, ahora, limite)
	local quitados = 0
	local subs = type(d.subastas) == "table" and d.subastas or nil
	for clave, s in pairs(subs or {}) do
		if type(s) ~= "table" or (tonumber(s.t) or 0) < ahora - SUBASTAS_DIAS * DIA then
			subs[clave] = nil
			quitados = quitados + 1
		end
	end
	for _, r in pairs(d.reinos) do
		if type(r) == "table" and type(r.mio) == "table" then
			for id, m in pairs(r.mio) do
				if type(m) ~= "table" or (tonumber(m[2]) or 0) < limite then r.mio[id] = nil quitados = quitados + 1 end
			end
		end
	end
	local yo = N.DatosPersonaje and N.DatosPersonaje(M.ID)
	local vistos = type(yo) == "table" and type(yo.reponerVistos) == "table" and yo.reponerVistos or nil
	if vistos then
		local ids = {}
		for id in pairs(vistos) do ids[#ids + 1] = id end
		if #ids > VISTOS_TOPE then
			-- 1.4.4: se van los vistos hace más tiempo ({visitas, ultima}), no
			-- los de id más bajo (los materiales básicos, que más se compran).
			local function ultima(id)
				local v = vistos[id]
				return type(v) == "table" and tonumber(v[2]) or 0
			end
			table.sort(ids, function(a, b)
				local ua, ub = ultima(a), ultima(b)
				if ua ~= ub then return ua < ub end
				return (tonumber(a) or 0) < (tonumber(b) or 0)
			end)
			for i = 1, #ids - VISTOS_TOPE do vistos[ids[i]] = nil quitados = quitados + 1 end
		end
	end
	return quitados
end

-- 1.7.0 (E4): el tope de objetos por reino, sin ordenar los objetos. Cada
-- precio tiene un grado (te importa, días vistos de 14, día de su precio): se
-- cuentan los de cada grado y se van primero los de grado más bajo; del grado
-- donde cae el tope, los que falten (dan igual: se ven igual de seguido y son
-- del mismo día). Antes: una tabla por objeto y un orden con función sobre
-- todos (el pedazo más largo de Comercio, 12,8 ms en el juego).
-- ceder(): se llama cada tanto (dentro de M.Tarea). -> cuántos se fueron
local function clavesDe(t)
	local lista = {}
	if type(t) == "table" then
		for k in pairs(t) do lista[#lista + 1] = k end
	end
	return lista
end
function M.Recortar(r, ceder, tope)
	tope = tope or TOPE_OBJETOS
	ceder = ceder or function() end
	if type(r) ~= "table" or type(r.p) ~= "table" then return 0 end
	local ids = clavesDe(r.p)
	if #ids <= tope then return 0 end
	local hoy = M.DiaDe(M.Ahora())
	local rel = M.Relevantes()
	local grados, cuantos = {}, {}
	for i, id in ipairs(ids) do
		local _, fecha, _, _, m = M.LeerPrecio(r.p[id])
		local g = -1 -- (sin precio que se lea: se va primero)
		if fecha then
			local dia = M.DiaDe(fecha)
			local vistos = M.ContarDias(M.CorrerDias(m or 1, hoy - dia))
			g = (rel[id] and 2 ^ 20 or 0) + vistos * 2 ^ 15 + math.max(0, math.min(dia, 32767))
		end
		grados[i] = g
		cuantos[g] = (cuantos[g] or 0) + 1
		if i % 25 == 0 then ceder() end
	end
	local orden = {}
	for g in pairs(cuantos) do orden[#orden + 1] = g end
	table.sort(orden) -- (unos cuantos grados, no miles de objetos)
	local sobran, todo, corte, delCorte = #ids - tope, {}, nil, 0
	for _, g in ipairs(orden) do
		if sobran <= 0 then break end
		if cuantos[g] <= sobran then
			todo[g], sobran = true, sobran - cuantos[g]
		else
			corte, delCorte, sobran = g, sobran, 0
		end
	end
	local fuera = 0
	for i, id in ipairs(ids) do
		local g = grados[i]
		local va = todo[g]
		if not va and g == corte and delCorte > 0 then va, delCorte = true, delCorte - 1 end
		if va and r.p[id] ~= nil then
			r.p[id] = nil
			if type(r.h) == "table" then r.h[id] = nil end
			if type(r.b) == "table" then r.b[id] = nil end
			fuera = fuera + 1
		end
		if i % 50 == 0 then ceder() end
	end
	return fuera
end

-- enTarea: dentro de M.Tarea (cede el cuadro cada tanto).
function M.Podar(ahora, enTarea)
	local d = M.Datos()
	ahora = ahora or M.Ahora()
	local limite = ahora - PODAR_DIAS * DIA
	local desdeDia = M.DiaDe(ahora - HISTORIA_DIAS * DIA)
	local quitados = 0
	local vuelta = 0
	-- 1.7.0 (E4): mira el reloj cada 25 (antes cada 200: un pedazo pasaba del cuadro).
	local function ceder()
		vuelta = vuelta + 1
		if enTarea and vuelta % 25 == 0 then M.Ceder() end
	end
	-- 1.4.4: las claves se toman antes de recorrer. La poda cede el cuadro
	-- (M.Ceder) y mientras tanto la subasta anota precios nuevos (M.Anotar):
	-- seguir un pairs() con claves nuevas daba «invalid key to 'next'».
	local function claves(t)
		local lista = {}
		if type(t) == "table" then
			for k in pairs(t) do lista[#lista + 1] = k end
		end
		return lista
	end
	for _, clave in ipairs(claves(d.reinos)) do
		local r = d.reinos[clave]
		if r == nil then
			-- se fue mientras cedía
		elseif type(r) ~= "table" then
			d.reinos[clave] = nil
		else
			local quedan = 0
			for _, id in ipairs(claves(r.p)) do
				local e = type(r.p) == "table" and r.p[id] or nil
				local precio, fecha, cantidad, fuente, dias, normal = M.LeerPrecio(e)
				if e == nil then
					-- ya no está (se borró mientras cedía)
				elseif not fecha or fecha < limite then
					r.p[id] = nil
					if type(r.h) == "table" then r.h[id] = nil end
					if type(r.b) == "table" then r.b[id] = nil end
					quitados = quitados + 1
				else
					-- 1.4.9 (O47): lo de antes (en tabla) pasa a cadena. 1.7.0 (E4): y lo
					-- de antes sin días vistos los saca de su historia (una vez).
					local sinDias = dias == nil and type(r.h) == "table" and r.h[id] ~= nil
					if sinDias then
						dias = M.MascaraDeHistoria(r.h[id], M.DiaDe(fecha))
						normal = normal or M.Normal(id, r)
					end
					if type(e) == "table" or (sinDias and dias) then r.p[id] = M.EscribirPrecio(precio, fecha, cantidad, fuente, dias, normal) end
					quedan = quedan + 1
				end
				ceder()
			end
			-- 1.4.9 (C58): la escalera solo de lo que tiene precio.
			if type(r.b) == "table" then
				for _, id in ipairs(claves(r.b)) do
					if not (type(r.p) == "table" and r.p[id] ~= nil) then r.b[id] = nil end
				end
			end
			if type(r.h) == "table" then
				for _, id in ipairs(claves(r.h)) do
					local s = r.h[id]
					-- 1.7.0 (E4): solo de lo que te importa o se ve seguido.
					local sigue = type(r.p) == "table" and r.p[id] ~= nil and M.ConHistoria(id)
					local nueva = sigue and historiaReciente(s, desdeDia) or nil
					if nueva ~= s then r.h[id] = nueva end
					ceder()
				end
			end
			if quedan > TOPE_OBJETOS then
				quitados = quitados + M.Recortar(r, enTarea and M.Ceder or nil)
				quedan = TOPE_OBJETOS
			end
			if quedan == 0 and not (type(r.pedido) == "number" and r.pedido >= limite) then d.reinos[clave] = nil end
		end
	end
	return quitados + podarResto(d, ahora, limite)
end
-- 1.3.7: lo que se guardó con el reino vacío («?-Alliance», «Toxic-?»: el
-- juego dio GetRealmName() vacío desde el 20/11/2026) vuelve a tu reino de
-- verdad en cuanto Alfa lo sabe (N.Reino): precios (el más nuevo gana), su
-- historial (el mínimo de cada día), el último escaneo, tus recetas y tu
-- Encantamiento. -> cuántas cosas se mudaron
juntarHistoria = function(a, b)
	local dias = {}
	for _, s in ipairs({ a, b }) do
		for _, e in ipairs(M.LeerHistoria(s)) do
			local dia, precio = e[1], e[2]
			if not dias[dia] or precio < dias[dia] then dias[dia] = precio end
		end
	end
	local orden = {}
	for dia in pairs(dias) do orden[#orden + 1] = dia end
	table.sort(orden)
	local lista = {}
	for i = math.max(1, #orden - HISTORIA + 1), #orden do lista[#lista + 1] = { orden[i], dias[orden[i]] } end
	return M.EscribirHistoria(lista)
end
-- Solo con el reino seguro de este personaje (N.Reino: del juego o de lo que
-- el juego le dio antes), y solo lo suyo: sus recetas «Nombre-?» y los
-- precios «?-SuFacción». Las recetas se juntan receta por receta (nada se tira).
local function juntarFicha(f, otra)
	if type(otra) ~= "table" then return f end
	-- otra (la que ya tenía reino) queda de base; lo de «?» es lo más nuevo
	for campo, v in pairs(f) do
		if campo ~= "r" and campo ~= "profs" and campo ~= "s" and v ~= nil then otra[campo] = v end
	end
	if type(f.r) == "table" then
		otra.r = type(otra.r) == "table" and otra.r or {}
		for rid, rec in pairs(f.r) do otra.r[rid] = rec end
	end
	if type(f.profs) == "table" then
		otra.profs = type(otra.profs) == "table" and otra.profs or {}
		for prof, nivel in pairs(f.profs) do
			if type(nivel) ~= "number" or nivel >= (tonumber(otra.profs[prof]) or 0) then otra.profs[prof] = nivel end
		end
	end
	if type(f.s) == "number" and f.s > (tonumber(otra.s) or 0) then otra.s = f.s end
	return otra
end

function M.JuntarReinoSinNombre()
	local real, seguro = nombreReino()
	if real == "?" then return 0 end
	local d = M.Datos()
	local n = 0
	local C = N.Cliente
	local miFaccion = C and C.Faccion and C.Faccion()
	-- 1.4.0: con el reino supuesto (el juego lo sigue dando vacío) también,
	-- pero solo los precios y solo si en la cuenta no hay otro reino de tu
	-- facción: así «?-Facción» no puede ser de otro reino. Las recetas
	-- esperan a saberlo seguro.
	if not seguro then
		if type(miFaccion) ~= "string" then return 0 end
		for clave in pairs(d.reinos) do
			local reino, f
			if type(clave) == "string" then reino, f = clave:match("^(.+)%-([^%-]+)$") end
			if f == miFaccion and reino ~= "?" and reino ~= real then return 0 end
		end
	end
	-- (primero las claves: agregar a una tabla mientras se recorre no se vale)
	local sueltos = {}
	for clave in pairs(d.reinos) do sueltos[#sueltos + 1] = clave end
	for _, clave in ipairs(sueltos) do
		local r = d.reinos[clave]
		local faccion = type(clave) == "string" and clave:match("^%?%-(.+)$")
		if faccion and faccion == miFaccion and type(r) == "table" then
			local dest = M.Reino(real .. "-" .. faccion)
			for id, e in pairs(type(r.p) == "table" and r.p or {}) do
				local otro = dest.p[id]
				local _, fe = M.LeerPrecio(e)
				local _, fo = M.LeerPrecio(otro)
				if fe and (not fo or fe > fo) then
					dest.p[id] = e
				end
				n = n + 1
			end
			for id, s in pairs(type(r.h) == "table" and r.h or {}) do dest.h[id] = juntarHistoria(dest.h[id], s) end
			local ea, eb = r.escaneo, dest.escaneo
			if type(ea) == "table" and (type(eb) ~= "table" or (tonumber(ea[1]) or 0) > (tonumber(eb[1]) or 0)) then dest.escaneo = ea end
			if type(r.pedido) == "number" and r.pedido > (tonumber(dest.pedido) or 0) then dest.pedido = r.pedido end
			d.reinos[clave] = nil
		end
	end
	-- Recetas y Encantamiento: solo «TuNombre-?» pasa a «TuNombre-Reino»
	-- (las de tus otros personajes esperan a que ellos entren).
	-- 1.5.6 (B2): con el reino supuesto también (N.Reino solo lo supone si en la
	-- cuenta hay un único reino con tu nombre), si tus recetas no están ya en otro
	-- reino: antes «TuNombre-?» quedaba para siempre junto al bueno («-?» en Comercio).
	local yo = M.NombrePersonaje()
	local otroReino = false
	if not seguro then
		for _, campo in ipairs({ "recetas", "encantar" }) do
			for k in pairs(type(d[campo]) == "table" and d[campo] or {}) do
				local n, r
				if type(k) == "string" then n, r = k:match("^(.-)%-(.*)$") end
				if n == yo and r ~= "?" and r ~= real then otroReino = true end
			end
		end
	end
	if yo ~= "?" and (seguro or not otroReino) then
		local clave, nueva = yo .. "-?", yo .. "-" .. real
		for _, campo in ipairs({ "recetas", "encantar" }) do
			local t = type(d[campo]) == "table" and d[campo] or nil
			local f = t and t[clave]
			if type(f) == "table" then
				if type(f.rk) == "string" then f.rk = f.rk:gsub("^%?%-", real .. "-") end
				t[nueva] = juntarFicha(f, t[nueva])
				t[clave] = nil
				n = n + 1
			end
		end
	end
	return n
end

-- 1.4.3 (plan 12): ¿quedó algo guardado con el reino vacío? (barato: solo mira las claves)
function M.HaySinReino()
	local d = M.Datos()
	for clave in pairs(d.reinos) do
		if type(clave) == "string" and clave:sub(1, 2) == "?-" then return true end
	end
	local yo = M.NombrePersonaje()
	for _, campo in ipairs({ "recetas", "encantar" }) do
		local t = d[campo]
		if type(t) == "table" and t[yo .. "-?"] then return true end
	end
	return false
end

-- Si el juego ya dio tu reino (llega tarde: N.Reino lo vuelve a leer), lo de
-- «?» se junta. -> cuántas cosas se mudaron
function M.JuntarSiHace()
	if not M.HaySinReino() then return 0 end
	if (nombreReino()) == "?" then return 0 end
	local ok, n = pcall(M.JuntarReinoSinNombre)
	if ok and (n or 0) > 0 then M.Cambio() end
	return ok and n or 0
end

-- 1.4.3 (plan 18): lo pesado de Comercio (podar miles de precios y sus
-- historiales) ya no corre al entrar: va por partes la primera vez que abres
-- la subasta o un comerciante en la sesión, o a los 10 minutos fuera de combate.
local podado = false
function M.PodarLuego()
	if podado then return false end
	podado = true
	M.Tarea("podar", function() M.Podar(nil, true) end)
	return true
end
function M.Podado() return podado end
function M.ReiniciarPodado() podado = false end -- para las pruebas

N.AlConectar(function()
	N.Intentar("comercio.juntar", M.JuntarSiHace)
	if N.Una then
		N.Una("comercio.podar", 600, function() M.PodarLuego() end, { fueraDeCombate = true })
		-- El reino puede llegar después de entrar (GetRealmName vacío al principio).
		N.Una("comercio.juntarReino", 20, function() pcall(M.JuntarSiHace) end)
		-- 1.4.9 (O48): los nombres de antes del recetario se van (fuera de combate).
		N.Una("comercio.compactar", 45, function() if M.CompactarCatalogo then N.Intentar("comercio.compactar", M.CompactarCatalogo) end end, { fueraDeCombate = true })
	end
	-- 1.4.9 (R63): «Aligerar» de Revisar Alfa (Bienvenida/Diagnostico.lua).
	if N.Podador then
		N.Podador(M.ID, function()
			local n = M.Podar()
			if M.CompactarCatalogo then n = n + M.CompactarCatalogo() end
			return n
		end)
	end
end)
for _, ev in ipairs({ "AUCTION_HOUSE_SHOW", "MERCHANT_SHOW", "MAIL_SHOW" }) do
	N.Evento(ev, function()
		N.Intentar("comercio.juntar", M.JuntarSiHace)
		if ev ~= "MAIL_SHOW" then M.PodarLuego() end
	end)
end

---------------------------------------------------------------------------
-- Lectura de precios
---------------------------------------------------------------------------

-- Precio de subasta por unidad (bruto), fecha, cantidad vista y fuente
-- ("alfa": el escaneo completo; "busqueda": lo que buscaste). nil si no hay.
function M.PrecioSubasta(id)
	if type(id) ~= "number" then return nil end
	local precio, fecha, cantidad, fuente = M.LeerPrecio(M.Reino().p[id])
	if precio then
		return precio, fecha, cantidad, fuente == 1 and "alfa" or "busqueda"
	end
	return nil
end

-- Lo que te queda al vender en la subasta, por unidad (menos la comisión).
function M.Comision()
	local c = tonumber(M.Ajuste("comision")) or 5
	if c < 0 then c = 0 elseif c > 50 then c = 50 end
	return c / 100
end

function M.NetoSubasta(bruto)
	if type(bruto) ~= "number" then return nil end
	return floor(bruto * (1 - M.Comision()))
end

-- Lo que cuesta conseguir un objeto: el menor entre la subasta (bruto) y el
-- comerciante. nil si no se sabe.
function M.CostoCompra(id)
	local sub = M.PrecioSubasta(id)
	local com = M.Datos().comprar[id]
	if type(com) ~= "number" then com = nil end
	if sub and com then return math.min(sub, com) end
	return sub or com
end

-- Estado del último escaneo completo de este reino.
function M.Escaneo()
	local r = M.Reino()
	local e = r.escaneo
	if type(e) ~= "table" then return nil end
	return e[1], e[2], e[3]
end

function M.CuantosPrecios()
	local n = 0
	for _ in pairs(M.Reino().p) do n = n + 1 end
	return n
end

function M.Viejo(fecha)
	if type(fecha) ~= "number" then return true end
	local dias = tonumber(M.Ajuste("diasViejo")) or 3
	return M.Ahora() - fecha > dias * DIA
end

function M.Olvidar()
	local d = M.Datos()
	local k = M.ClaveReino()
	local v = d.reinos[k]
	-- La espera del escaneo completo (pedido, Subasta.lua) es del servidor: se
	-- queda, o el botón se encendería y la subasta no respondería.
	d.reinos[k] = (type(v) == "table" and type(v.pedido) == "number") and { pedido = v.pedido } or nil
	M.Cambio()
end

---------------------------------------------------------------------------
-- Lo que el jugador busca a mano en la subasta
---------------------------------------------------------------------------

local function aprende() return M.Ajuste("busquedas") and not M.Ocupado("escaneo") end

-- 1.4.3: lo que la subasta mostró como «commodity» (precio por unidad) o como
-- objeto suelto, de esta sesión (Subastas.lua lo usa sin GetItemKeyInfo).
local tipoVisto = {}
function M.EsCommodityVisto(id) return tipoVisto[id] end

local function deCommodity(_, itemID)
	if type(itemID) == "number" then tipoVisto[itemID] = true end
	if not aprende() or type(itemID) ~= "number" then return end
	local AH = C_AuctionHouse
	if not (AH and AH.GetNumCommoditySearchResults and AH.GetCommoditySearchResultInfo) then return end
	local n = AH.GetNumCommoditySearchResults(itemID)
	if type(n) ~= "number" or n <= 0 then return end
	local minimo
	local escalera = {} -- 1.4.9 (C58)
	for i = 1, math.min(n, 10) do
		local r = AH.GetCommoditySearchResultInfo(itemID, i)
		local u = type(r) == "table" and r.unitPrice
		if type(u) == "number" and u > 0 and (not minimo or u < minimo) then minimo = u end
		local q = type(r) == "table" and N.LeerNumero(r.quantity)
		if type(u) == "number" and u > 0 and q and q > 0 then escalera[#escalera + 1] = { u, q } end
	end
	if not minimo then return end
	local total = AH.GetCommoditySearchResultsQuantity and AH.GetCommoditySearchResultsQuantity(itemID)
	M.Anotar(itemID, minimo, total, 2)
	M.AnotarEscalera(itemID, escalera)
	M.Cambio()
end

local function deObjeto(_, itemKey)
	if not aprende() or type(itemKey) ~= "table" then return end
	local id = itemKey.itemID
	if type(id) == "number" then tipoVisto[id] = false end
	local AH = C_AuctionHouse
	if type(id) ~= "number" or not (AH and AH.GetNumItemSearchResults and AH.GetItemSearchResultInfo) then return end
	local n = AH.GetNumItemSearchResults(itemKey)
	if type(n) ~= "number" or n <= 0 then return end
	local minimo, total = nil, 0
	local escalera = {} -- 1.4.9 (C58)
	for i = 1, math.min(n, 50) do
		local r = AH.GetItemSearchResultInfo(itemKey, i)
		if type(r) == "table" then
			local b, q = r.buyoutAmount, r.quantity
			if type(q) ~= "number" or q < 1 then q = 1 end
			total = total + q
			if type(b) == "number" and b > 0 then
				local u = b / q
				if not minimo or u < minimo then minimo = u end
				escalera[#escalera + 1] = { u, q }
			end
		end
	end
	if not minimo then return end
	M.Anotar(id, minimo, total, 2)
	M.AnotarEscalera(id, escalera)
	M.Cambio()
end

local function deLista(lista)
	if type(lista) ~= "table" then return end
	local minimo, total = {}, {}
	for i = 1, #lista do
		local r = lista[i]
		local key = type(r) == "table" and r.itemKey
		local id = type(key) == "table" and key.itemID
		local p = type(r) == "table" and r.minPrice
		if type(id) == "number" and type(p) == "number" and p > 0 then
			if not minimo[id] or p < minimo[id] then minimo[id] = p end
			total[id] = (total[id] or 0) + (type(r.totalQuantity) == "number" and r.totalQuantity or 0)
		end
	end
	local r = M.Reino()
	local ahora = M.Ahora()
	local alguno = false
	for id, p in pairs(minimo) do
		M.Anotar(id, p, total[id], 2, ahora, r)
		alguno = true
	end
	if alguno then M.Cambio() end
end

local function deNavegar(_, agregados)
	if not aprende() then return end
	if type(agregados) == "table" then return deLista(agregados) end
	local AH = C_AuctionHouse
	if AH and AH.GetBrowseResults then deLista(AH.GetBrowseResults()) end
end

N.Evento("COMMODITY_SEARCH_RESULTS_UPDATED", deCommodity)
N.Evento("COMMODITY_SEARCH_RESULTS_ADDED", deCommodity)
N.Evento("ITEM_SEARCH_RESULTS_UPDATED", deObjeto)
N.Evento("ITEM_SEARCH_RESULTS_ADDED", deObjeto)
N.Evento("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() deNavegar() end)
N.Evento("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", deNavegar)

---------------------------------------------------------------------------
-- Precios de compra con el comerciante
---------------------------------------------------------------------------

local function leerComerciante()
	if not (GetMerchantNumItems and GetMerchantItemID) then return end
	local n = GetMerchantNumItems()
	if type(n) ~= "number" then return end
	local comprar = M.Datos().comprar
	-- 1.4.3: quién te lo vendió y dónde (para AlfaComercio.Vendedor): un texto
	-- por comerciante, y cada objeto apunta a él.
	local d = M.Datos()
	d.comerciantes = type(d.comerciantes) == "table" and d.comerciantes or {}
	d.comprarDe = type(d.comprarDe) == "table" and d.comprarDe or {}
	d.comprarT = type(d.comprarT) == "table" and d.comprarT or {}
	d.comerciantesPos = type(d.comerciantesPos) == "table" and d.comerciantesPos or {}
	local hoy = M.DiaDe(M.Ahora())
	local quien = N.Leer(UnitName and UnitName("npc"))
	local zona = N.Leer(GetRealZoneText and GetRealZoneText())
	local donde
	if type(quien) == "string" and quien ~= "" then
		donde = (type(zona) == "string" and zona ~= "") and (quien .. " (" .. zona .. ")") or quien
	end
	local idx
	if donde then
		for i, t in ipairs(d.comerciantes) do if t == donde then idx = i break end end
		if not idx and #d.comerciantes < 300 then
			d.comerciantes[#d.comerciantes + 1] = donde
			idx = #d.comerciantes
		end
	end
	local MF = C_MerchantFrame
	for i = 1, n do
		local id = GetMerchantItemID(i)
		local precio, pila, extra
		if MF and MF.GetItemInfo then
			local info = MF.GetItemInfo(i)
			if type(info) == "table" then precio, pila, extra = info.price, info.stackCount, info.hasExtendedCost end
		elseif GetMerchantItemInfo then
			local _, _, p, s, _, _, _, e = GetMerchantItemInfo(i)
			precio, pila, extra = p, s, e
		end
		if not (issecretvalue and (issecretvalue(id) or issecretvalue(precio)))
			and type(id) == "number" and type(precio) == "number" and precio > 0 and not extra then
			if type(pila) ~= "number" or pila < 1 then pila = 1 end
			comprar[id] = floor(precio / pila + 0.5)
			if idx then d.comprarDe[id] = idx end
			d.comprarT[id] = hoy
		end
	end
	-- 1.4.5: dónde estaba ese comerciante (para «Llévame» de los planes).
	if idx then
		local m, x, y = M.MiLugar()
		if m then d.comerciantesPos[idx] = { m, x, y } end
	end
	M.PodarComprar()
end

-- 1.4.5 (plan 11): el lugar del jugador en el mapa de su zona, del juego
-- (C_Map), en 0-100 como la flecha. -> mapa, x, y | nil (en instancias, nil)
function M.MiLugar()
	if IsInInstance then
		local ok, dentro = pcall(IsInInstance)
		if ok and dentro == true then return nil end
	end
	local CM = rawget(_G, "C_Map")
	if not (type(CM) == "table" and CM.GetBestMapForUnit and CM.GetPlayerMapPosition) then return nil end
	local ok, m = pcall(CM.GetBestMapForUnit, "player")
	m = ok and N.Leer(m) or nil
	if type(m) ~= "number" then return nil end
	local ok2, pos = pcall(CM.GetPlayerMapPosition, m, "player")
	if not (ok2 and type(pos) == "table") then return nil end
	local x, y
	if pos.GetXY then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	x, y = N.Leer(x), N.Leer(y)
	if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return nil end
	return m, floor(x * 1000 + 0.5) / 10, floor(y * 1000 + 0.5) / 10
end

-- 1.4.5 (plan 11): los precios del comerciante tienen tope. Sin fecha (de
-- antes de la 1.4.5) cuentan como de hoy; lo que pase de TOPE_COMPRAR se va,
-- lo más viejo primero.
M.TOPE_COMPRAR = 2500
function M.PodarComprar()
	local d = M.Datos()
	local n = 0
	for _ in pairs(d.comprar) do n = n + 1 end
	if n <= M.TOPE_COMPRAR then return 0 end
	local lista = {}
	local hoy = M.DiaDe(M.Ahora())
	for id in pairs(d.comprar) do
		if not d.comprarT[id] then d.comprarT[id] = hoy end
		lista[#lista + 1] = id
	end
	table.sort(lista, function(a, b)
		if d.comprarT[a] ~= d.comprarT[b] then return d.comprarT[a] < d.comprarT[b] end
		return a < b
	end)
	local quitar = n - M.TOPE_COMPRAR
	for i = 1, quitar do
		local id = lista[i]
		d.comprar[id], d.comprarT[id], d.comprarDe[id] = nil, nil, nil
	end
	return quitar
end

local conComerciante = false
N.Evento("MERCHANT_SHOW", function()
	conComerciante = true
	if N.Una then N.Una("comercio.comerciante", 0.3, leerComerciante) else leerComerciante() end
end)
N.Evento("MERCHANT_CLOSED", function() conComerciante = false end)
-- 1.4.8 (C57): lo que el juego no tenía listo al abrir (objetos sin datos
-- todavía, otra página, la lista que cambia tras comprar) llega con
-- MERCHANT_UPDATE: se vuelve a leer, una sola vez por ráfaga.
N.Evento("MERCHANT_UPDATE", function()
	if conComerciante then N.UnaSiNo("comercio.comerciante", 0.3, leerComerciante) end
end)
