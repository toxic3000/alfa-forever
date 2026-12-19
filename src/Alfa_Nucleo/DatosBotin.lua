-- Alfa - Núcleo: el botín de cada criatura (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.7.0 (D1, D3, D4; docs/PLAN-1.7.0.md): lo que suelta CADA criatura, no solo los jefes.
-- Antes Alfa tenía la tabla completa de 253 jefes (AD.Botin) y, para las demás, una lista al
-- revés hecha desde «quién suelta cada objeto», con tope (AD.LoQueSuelta: el cuadro de un jabalí
-- decía un solo objeto). Ahora viaja el paquete Alfa_Datos_Botin (tools/botin.py, ~650 KB,
-- 4 600 criaturas): cada una con todo lo que suelta y su %, cuántos deja, lo que cae de todo el
-- mundo sumado por calidad, su oro, su piel y lo que se le roba.
--
-- Reglas: el paquete es a pedido; nunca se carga en combate ni al entrar (lo pide quien enseña
-- algo: la ficha de una criatura, su cuadro, «Hacer oro»). Los % son de las bases (servidores de
-- la comunidad, no de Blizzard): quien los enseña dice «aprox.» y, al lado, lo que viste tú
-- (Alfa_Nucleo/Aprende.lua, AD.SueltaConLoVisto). Los nombres los da el juego.
--
-- API (AlfaDatos):
--   AD.ADDON_BOTIN, AD.ESQUEMA_BOTIN
--   AD.BotinListo() -> bool
--   AD.CargarBotin() -> bool         una vez (como AD.CargarObjetos); en combate: false, sin gastar el
--                                    intento (motivo "COMBATE")
--   AD.ConBotin(clave, fn)           fn() con el paquete cargado: ya, o al salir de combate (una por clave)
--   AD.MotivoBotin() -> código | nil (los de AD.Motivo; las palabras las pone quien lo usa)
--   AD.ActivarBotin() -> bool        prenderlo en la lista de addons y cargarlo
--   AD.SueltaDe(npc) -> registro | nil  (nil: sin paquete o sin dato; solo para leer: se guarda en un anillo)
--     { objetos  = { { id, pct, mision, min, max }, ... }  de más probable a menos (pct siempre > 0)
--       mundo    = { { calidad, pct, nivelMin, nivelMax }, ... }  lo «de todo el mundo», por calidad
--                  (pct = cuántos por cada 100 muertes)
--       oro      = { min, max } | nil (cobre)
--       desuello = { { id, pct }, ... }   robo = { { id, pct }, ... }
--       fuente   = "bases" }
--   AD.SueltaConLoVisto(npc) -> registro | nil: el de arriba (o uno nuevo, fuente = "aprendido", para
--     una criatura que las bases no traen: las de Forever) con lo que viste tú: vistos = cuerpos que
--     abriste; cada objeto con visto = { n, k }; lo que viste y las bases no traen, con fuente = "aprendido".
--     1.7.2 (24): n y k suman a tu hermandad (Ap.BotinJunto): visto.lobos y out.lobos = de cuántas personas más;
--     out.juntos = los cuerpos entre todos.
--   AD.PctBotin(objeto) -> el % que manda: el tuyo con AD.BOTIN_SEGURO cuerpos o más (como
--     Aprende.lua, juntarBotin), si no el de las bases.

local _, N = ...
local AD = rawget(_G, "AlfaDatos")
if type(AD) ~= "table" then return end

local type, tonumber, tostring, pairs, ipairs, pcall, rawget = type, tonumber, tostring, pairs, ipairs, pcall, rawget
local find, sub, gmatch, floor = string.find, string.sub, string.gmatch, math.floor
local sort = table.sort

AD.ADDON_BOTIN = "Alfa_Datos_Botin"
AD.ESQUEMA_BOTIN = 1 -- (el de tools/botin.py, ESQUEMA_BOTIN)
AD.BOTIN_SEGURO = 10 -- cuerpos tuyos para que tu % mande (el mismo que Ap.BOTIN_SEGURO)

local bot = { intentado = false, motivo = nil }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function AD.BotinListo()
	return AD.EsquemaDe("esquema_botin") == AD.ESQUEMA_BOTIN and AD.HayTipo("suelta")
end

function AD.CargarBotin()
	if AD.BotinListo() then return true end
	if enCombate() then
		bot.motivo = bot.motivo or "COMBATE"
		return false
	end
	if bot.intentado then return false end
	bot.intentado = true
	if type(N.CargarPaquete) ~= "function" then bot.motivo = "SIN_API" return false end
	local cargo, razon = N.CargarPaquete(AD.ADDON_BOTIN) -- (1.8.2 (1): medido ahí, para /alfa rendimiento)
	local ok = razon ~= "ERROR"
	if AD.BotinListo() then
		bot.motivo = nil
	elseif not ok then
		bot.motivo = "ERROR"
	elseif cargo then
		if AD.HayTipo("suelta") then bot.motivo = "ESQUEMA" else bot.motivo = "INCOMPLETO" end
	else
		bot.motivo = type(razon) == "string" and razon ~= "" and razon or "SIN_RESPUESTA"
	end
	return AD.BotinListo()
end
AD.PAQUETE_DE.suelta = AD.CargarBotin

function AD.MotivoBotin()
	if AD.BotinListo() or not bot.motivo then return nil end
	return bot.motivo
end

function AD.ActivarBotin()
	local C = rawget(_G, "C_AddOns")
	local en = (C and C.EnableAddOn) or rawget(_G, "EnableAddOn")
	if type(en) ~= "function" then return false end
	local yo = UnitName and UnitName("player")
	if not (type(yo) == "string" and pcall(en, AD.ADDON_BOTIN, yo)) then pcall(en, AD.ADDON_BOTIN) end
	bot.intentado = false
	return AD.CargarBotin()
end

-- fn() con el paquete: ya, o en cuanto acabe la pelea (N.FueraDeCombate, una por clave).
function AD.ConBotin(clave, fn)
	if type(fn) ~= "function" then return end
	if AD.CargarBotin() then return fn() end
	if enCombate() and N.FueraDeCombate then
		N.FueraDeCombate("datos.botin:" .. tostring(clave or ""), function()
			if AD.CargarBotin() then fn() end
		end)
	end
end

-- Cuando el paquete llega por otro lado (otro addon lo cargó) o el motivo se arregla solo.
do
	local REINTENTAR = { DISABLED = true, DEP_DISABLED = true, DEP_MISSING = true, DEP_NOT_DEMAND_LOADED = true,
		DEP_LOADABLE = true, NOT_DEMAND_LOADED = true, ERROR = true, SIN_RESPUESTA = true }
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	N.Script(f, "OnEvent", function(_, _, nombre)
		if AD.BotinListo() then return end
		if nombre == AD.ADDON_BOTIN then
			bot.motivo = AD.HayTipo("suelta") and "ESQUEMA" or "INCOMPLETO"
		elseif bot.motivo and REINTENTAR[bot.motivo] then
			bot.intentado = false
		end
	end)
end

-- 1.7.9 (23): dentro de una mazmorra, el paquete se carga mientras sigue la pantalla de carga. En las tres sesiones de
-- mazmorra del 14/12 se cargó después, ya con la pantalla quitada (30-36 ms de tirón): lo pedía el plano con sus
-- enemigos, el jefe o tu blanco. Solo con el plano con enemigos prendido (mazmorras.planoEnemigos) y nunca en pelea
-- (entonces se carga después, como antes). Afuera nada cambia: lo pide quien lo necesita, al momento.
function AD.BotinAlEntrar()
	if AD.BotinListo() or bot.intentado or enCombate() then return false end
	if not (N.PantallaDeCarga and N.PantallaDeCarga()) then return false end
	local dentro, tipo
	if IsInInstance then dentro, tipo = IsInInstance() end
	if not (dentro == true and (tipo == "party" or tipo == "raid")) then return false end
	if N.Get and N.Get("mazmorras", "planoEnemigos") == false then return false end
	return AD.CargarBotin()
end
if N.Evento then N.Evento("PLAYER_ENTERING_WORLD", function() AD.BotinAlEntrar() end) end

---------------------------------------------------------------------------
-- Leer una línea
---------------------------------------------------------------------------
local function nums(s)
	local t = {}
	if s and s ~= "" then
		for x in gmatch(s, "[^,]+") do t[#t + 1] = tonumber(x) end
	end
	return t
end
local function campos(s)
	local c, k, p = {}, 1, 1
	while true do
		local e = find(s, ";", p, true)
		if not e then c[k] = sub(s, p) break end
		c[k] = sub(s, p, e - 1)
		k, p = k + 1, e + 1
	end
	return c
end
local function pares(s)
	local a, out = nums(s), {}
	for i = 1, #a - 1, 2 do out[#out + 1] = { id = a[i], pct = a[i + 1] } end
	return out
end

-- Un anillo chico de lo último leído (un registro pesa poco; el paquete se lee al pedirlo).
local TOPE = 64
local cache, anillo, ultimo = {}, {}, 0
local function guardar(npc, r)
	ultimo = ultimo % TOPE + 1
	local viejo = anillo[ultimo]
	if viejo ~= nil then cache[viejo] = nil end
	anillo[ultimo] = npc
	cache[npc] = r
end

function AD.SueltaDe(npc)
	npc = tonumber(npc)
	if not npc or npc <= 0 or not AD.BotinListo() then return nil end
	local r = cache[npc]
	if r ~= nil then return r or nil end
	local s = AD.Linea("suelta", npc)
	if not s then
		guardar(npc, false)
		return nil
	end
	local c = campos(s)
	r = { objetos = {}, mundo = {}, desuello = pares(c[5]), robo = pares(c[6]), fuente = "bases" }
	local desde, hasta, q = {}, {}, nums(c[2])
	for i = 1, #q - 2, 3 do desde[q[i]], hasta[q[i]] = q[i + 1], q[i + 2] end
	local o = nums(c[1])
	for i = 1, #o - 1, 2 do
		local id, p = o[i], o[i + 1]
		r.objetos[#r.objetos + 1] = { id = id, pct = p < 0 and -p or p, mision = p < 0 or nil,
			min = desde[id] or 1, max = hasta[id] or 1 }
	end
	local m = nums(c[3])
	for i = 1, #m - 3, 4 do
		r.mundo[#r.mundo + 1] = { calidad = m[i], pct = m[i + 1], nivelMin = m[i + 2], nivelMax = m[i + 3] }
	end
	local g = nums(c[4])
	if #g >= 2 then r.oro = { min = g[1], max = g[2] } end
	guardar(npc, r)
	return r
end

-- (para el banco y tras recargar el paquete)
function AD.OlvidarBotin()
	cache, anillo, ultimo = {}, {}, 0
	bot.intentado, bot.motivo = false, nil
end
do
	local olvidar = AD.Olvidar
	AD.Olvidar = function(...)
		AD.OlvidarBotin()
		return olvidar(...)
	end
end

---------------------------------------------------------------------------
-- Con lo que viste tú (D3)
---------------------------------------------------------------------------
local function copia(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

function AD.SueltaConLoVisto(npc)
	npc = tonumber(npc)
	if not npc then return nil end
	local base = AD.SueltaDe(npc)
	local Ap = N.Aprende
	local b = Ap and Ap.BotinJunto and Ap.BotinJunto(npc) or nil
	local k = b and b.k or 0
	if k <= 0 then return base end
	local out = base and copia(base) or { objetos = {}, mundo = {}, desuello = {}, robo = {}, fuente = "aprendido" }
	out.vistos, out.juntos, out.lobos = b.propio, k, b.lobos
	out.objetos = {}
	local ya = {}
	for i, o in ipairs(base and base.objetos or {}) do
		local c = copia(o)
		c.visto = { n = b.n[o.id] or 0, k = k, lobos = b.lobos }
		out.objetos[i] = c
		ya[o.id] = true
	end
	for item, n in pairs(b.n) do
		if not ya[item] and n > 0 and not (b.solo and b.solo[item]) then
			out.objetos[#out.objetos + 1] = { id = item, pct = floor(n * 1000 / k + 0.5) / 10, fuente = "aprendido",
				visto = { n = n, k = k, lobos = b.lobos }, min = 1, max = 1 }
		end
	end
	sort(out.objetos, function(a, c)
		local pa, pc = AD.PctBotin(a), AD.PctBotin(c)
		if pa ~= pc then return pa > pc end
		return a.id < c.id
	end)
	return out
end

function AD.PctBotin(o)
	if type(o) ~= "table" then return 0 end
	local v = o.visto
	if v and (v.k or 0) >= AD.BOTIN_SEGURO then return floor((v.n or 0) * 1000 / v.k + 0.5) / 10 end
	return o.pct or 0
end

-- 1.7.0 (M7, M8): lo que deja matarla, en promedio -> { oro, objetos, total (cobre), sabidos, faltan } | nil
--   oro = el promedio de sus monedas; objetos = lo que sueltas vende en promedio (AlfaComercio.Valor, la
--   única cuenta: la subasta si conviene, si no el comerciante); faltan = objetos de 5 % o más que el juego
--   aún no conoce (el total, entonces, se queda corto). Lo de misión no se vende.
function AD.PorMuerte(npc)
	local r = AD.SueltaConLoVisto(npc)
	if not r then return nil end
	local C = rawget(_G, "AlfaComercio")
	local valor = type(C) == "table" and type(C.Valor) == "function" and C.Valor or nil
	local oro = r.oro and ((r.oro.min or 0) + (r.oro.max or 0)) / 2 or 0
	local obj, sabidos, faltan = 0, 0, 0
	for _, o in ipairs(r.objetos) do
		local pct = AD.PctBotin(o)
		if not o.mision and pct > 0 and valor then
			local ok, v = pcall(valor, o.id)
			local neto
			if ok and type(v) == "table" and v.conocido ~= false then
				neto = tonumber(v.neto) or 0
			elseif AD.ObjetosListos and AD.ObjetosListos() and AD.Objeto then
				-- 1.8.3 (20): un objeto que el juego aún no trae: lo que paga el comerciante, del catálogo de Alfa (lo mismo que
				-- hace «Hacer oro», Rutas/Oro.lua): así todo enemigo con botín y precio tiene su valor
				local okO, ob = pcall(AD.Objeto, o.id)
				if okO and type(ob) == "table" and tonumber(ob.venta) then neto = tonumber(ob.venta) end
			end
			if neto then
				sabidos = sabidos + 1
				obj = obj + pct / 100 * ((tonumber(o.min) or 1) + (tonumber(o.max) or 1)) / 2 * neto
			elseif pct >= 5 then
				faltan = faltan + 1
			end
		end
	end
	return { oro = oro, objetos = obj, total = oro + obj, sabidos = sabidos, faltan = faltan }
end

---------------------------------------------------------------------------
-- 1.7.0 (M4): los grupos de enemigos de cada mazmorra (Grupos.lua del mismo paquete)
---------------------------------------------------------------------------
-- AD.GruposMazmorra(mapa) -> { { wx, wy, z, enemigos = { { id, n }, ... }, total }, ... } | nil
--   (nil: sin paquete o sin plano). Las yardas son las de la instancia (como los jefes de «planos»
--   y UnitPosition dentro). Sin los jefes, las alimañas ni los PNJ que no se pelean.
local grupos = {}
function AD.GruposMazmorra(mapa)
	mapa = tonumber(mapa)
	if not mapa or not (AD.BotinListo() and AD.HayTipo("grupos")) then return nil end
	local c = grupos[mapa]
	if c ~= nil then return c or nil end
	local s = AD.Linea("grupos", mapa)
	if not s then grupos[mapa] = false return nil end
	local out = {}
	for g in gmatch(s, "[^|]+") do
		local x = nums(g)
		if #x >= 5 then
			local r = { wx = x[1], wy = x[2], z = x[3], enemigos = {}, total = 0 }
			for i = 4, #x - 1, 2 do
				r.enemigos[#r.enemigos + 1] = { id = x[i], n = x[i + 1] }
				r.total = r.total + x[i + 1]
			end
			out[#out + 1] = r
		end
	end
	grupos[mapa] = out
	return out
end

---------------------------------------------------------------------------
-- 1.7.0 (M9): quién suelta cada objeto, completo (Quien.lua del mismo paquete)
---------------------------------------------------------------------------
-- Alfa_Datos guarda las 15 criaturas de más % de cada objeto («fuentes»); este paquete trae, de los
-- objetos que sueltan más de 15, hasta 100 (tools/botin.py, TOPE_QUIEN). AD.Fuentes las junta solo.
-- AD.QuienSuelta(objeto) -> { { id, pct }, ... } | nil (nil: sin paquete o el objeto no pasa de 15)
local quien = {}
function AD.QuienSuelta(item)
	item = tonumber(item)
	if not item or not (AD.BotinListo() and AD.HayTipo("quien")) then return nil end
	local c = quien[item]
	if c ~= nil then return c or nil end
	local s = AD.Linea("quien", item)
	if not s then quien[item] = false return nil end
	local r = pares(s)
	quien[item] = r
	return r
end

do
	local olvidar = AD.OlvidarBotin
	AD.OlvidarBotin = function(...)
		grupos, quien = {}, {}
		return olvidar(...)
	end
end
AD.PAQUETE_DE.grupos = AD.CargarBotin
AD.PAQUETE_DE.quien = AD.CargarBotin

---------------------------------------------------------------------------
-- 1.7.1 (E2): los enemigos de cada zona y de cada mazmorra (Zonas.lua del mismo paquete)
---------------------------------------------------------------------------
-- AD.EnemigosDeZona(ref) -> { { id, n, visto }, ... } de los que más hay a los que menos | nil
--   ref: el uiMapID de una zona, o "m<número de mapa>" de una mazmorra o banda ("m36").
--   n = en cuántos puntos aparece ahí. visto = true: no está en las bases, lo viste tú (Forever).
--   1.7.2 (27): también las que no has abierto pero se pueden pelear (r.ho) y las que abrió tu hermandad.
--   nil: sin el paquete o sin enemigos que Alfa conozca ahí.
-- AD.ZonasConEnemigos() -> { uiMapID, ... }, { número de mapa, ... }   (vacías sin el paquete)
local function deRef(ref)
	if type(ref) == "number" then return "zona_pnj", ref end
	local m = type(ref) == "string" and tonumber(ref:match("^m(%d+)$")) or nil
	if m then return "mazmorra_pnj", m end
	return nil
end
function AD.EnemigosDeZona(ref)
	local tipo, id = deRef(ref)
	if not tipo or not AD.BotinListo() then return nil end
	local out, ya = {}, {}
	for _, p in ipairs(AD.HayTipo(tipo) and pares(AD.Linea(tipo, id)) or {}) do
		out[#out + 1] = { id = p.id, n = p.pct }
		ya[p.id] = true
	end
	-- Lo de Forever que las bases no traen: las criaturas que abriste tú y viste en esta zona.
	local Ap = tipo == "zona_pnj" and N.Aprende or nil
	local refs = Ap and Ap.RefsBotin and Ap.RefsBotin() or {}
	for npc, r in pairs(Ap and Ap.Datos and Ap.Datos().p or {}) do
		if type(r) == "table" and r.ho == 1 then refs[#refs + 1] = npc end
	end
	for _, npc in ipairs(refs) do
		if npc > 0 and not ya[npc] and not (Ap.EnLasBases and Ap.EnLasBases(npc)) then
			ya[npc] = true
			local n = 0
			for _, l in ipairs(AD.Lugares(npc)) do if l.map == id then n = n + 1 end end
			if n > 0 then out[#out + 1] = { id = npc, n = n, visto = true } end
		end
	end
	-- 1.7.9 (60): en una mazmorra, también las criaturas que abriste ahí dentro (las bases no traen a todas las de
	-- Forever). n = cuántas veces la abriste ahí; visto = true.
	local ApM = tipo == "mazmorra_pnj" and N.Aprende or nil
	for _, e in ipairs(ApM and ApM.RefsMazmorra and ApM.RefsMazmorra(id) or {}) do
		if not ya[e.id] then
			ya[e.id] = true
			out[#out + 1] = { id = e.id, n = e.n, visto = true }
		end
	end
	return #out > 0 and out or nil
end
function AD.ZonasConEnemigos()
	local z, m = {}, {}
	if AD.BotinListo() and AD.Ids then
		for _, id in ipairs(AD.HayTipo("zona_pnj") and AD.Ids("zona_pnj") or {}) do z[#z + 1] = id end
		for _, id in ipairs(AD.HayTipo("mazmorra_pnj") and AD.Ids("mazmorra_pnj") or {}) do m[#m + 1] = id end
		-- 1.7.9 (60): y las mazmorras de Forever que las bases no traen, si abriste algo ahí.
		local Ap = N.Aprende
		local ya = {}
		for _, id in ipairs(m) do ya[id] = true end
		for _, id in ipairs(Ap and Ap.MapasMazmorra and Ap.MapasMazmorra() or {}) do
			if not ya[id] then m[#m + 1] = id end
		end
	end
	return z, m
end
AD.PAQUETE_DE.zona_pnj = AD.CargarBotin
AD.PAQUETE_DE.mazmorra_pnj = AD.CargarBotin
