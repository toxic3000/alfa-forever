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
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then bot.motivo = "SIN_API" return false end
	local reloj = rawget(_G, "debugprofilestop")
	local t0 = type(reloj) == "function" and reloj() or nil
	local ok, cargo, razon = pcall(f, AD.ADDON_BOTIN)
	if N.Tarea and N.Tarea.Carga then N.Tarea.Carga(AD.ADDON_BOTIN, t0) end -- (/alfa rendimiento)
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
	f:SetScript("OnEvent", function(_, _, nombre)
		if AD.BotinListo() then return end
		if nombre == AD.ADDON_BOTIN then
			bot.motivo = AD.HayTipo("suelta") and "ESQUEMA" or "INCOMPLETO"
		elseif bot.motivo and REINTENTAR[bot.motivo] then
			bot.intentado = false
		end
	end)
end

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
	local d = Ap and Ap.Datos and Ap.Datos()
	local b = d and type(d.b) == "table" and d.b[npc] or nil
	local k = type(b) == "table" and tonumber(b.k) or 0
	if k <= 0 then return base end
	local out = base and copia(base) or { objetos = {}, mundo = {}, desuello = {}, robo = {}, fuente = "aprendido" }
	out.vistos = k
	out.objetos = {}
	local ya = {}
	for i, o in ipairs(base and base.objetos or {}) do
		local c = copia(o)
		local n = tonumber(b[o.id]) or 0
		c.visto = { n = n, k = k }
		out.objetos[i] = c
		ya[o.id] = true
	end
	for item, n in pairs(b) do
		if type(item) == "number" and not ya[item] and type(n) == "number" and n > 0 then
			out.objetos[#out.objetos + 1] = { id = item, pct = floor(n * 1000 / k + 0.5) / 10, fuente = "aprendido",
				visto = { n = n, k = k }, min = 1, max = 1 }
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
