-- Alfa - Mazmorras: «¿Qué cae aquí para mí?» (1.4.0, mejora 43).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- El botín de cada jefe ya marca lo que es mejora (Vista.lua, pestaña
-- Botín). Aquí, todo junto y de un vistazo: lo que te sirve de esta mazmorra,
-- jefe por jefe, solo lo que todavía no tienes y es mejora para ti ahora (o
-- lo será en unos niveles):
--   * Al entrar a una mazmorra (fuera de combate, una vez por sesión y
--     mazmorra) un aviso chico: «Para ti en Las Minas de la Muerte: 3 mejoras
--     (de Rhahk'Zor y VanCleef)» con «Ver» (la pestaña Botín con «Lo mío»).
--   * La tarjeta en vivo de un jefe (EnVivo.lua) dice qué te sirve de él.
--   * /alfa mazmorras parami (dentro o fuera: la última que viste).
-- En modo historia no adelanta jefes por descubrir. Ajuste
-- mazmorras.paraMi (de fábrica, sí).
--   Pm.Lista(key) -> { { jefe, nombre, objetos = { { id, nombre, mejora, nivel } } } }
--   Pm.Resumen(key) -> texto | nil    Pm.DeJefe(key, nombreOId) -> { nombre, ... }
--   Pm.Avisar(key) -> true si avisó    Pm.Ver(key)
-- 1.7.7 (35): la mazmorra recomendada (Vista.lua) pesa lo que cae para ti. Las mejoras de cada mazmorra se cuentan aquí,
-- cuando los datos ya están, fuera de combate y en pedazos (N.Tarea), y se guardan con la firma de tu equipo (nivel, rama
-- y lo que llevas): Hoy solo lee lo guardado y nunca carga datos al pintarse.
--   Pm.CuentaGuardada(key) -> mejoras | nil (sin cuenta o de otro equipo)   Pm.Anotar(key, n)   Pm.Firma()
--   Pm.PrepararCuentas({ key, ... })   cuenta las que falten, con calma; al terminar avisa «ALFA_MAZMORRAS_CUENTAS»
-- 1.9.6 (5): las recompensas de sus misiones entran en la misma cuenta. Son seguras (la misión te la da); lo del jefe es
-- por suerte (con su %). De las que se eligen cuenta una sola, la mejor para ti: la que más mejora (N.Equipo, el mismo
-- juicio de «Qué recompensa elegir» y de «Para ti»). Solo de misiones que puedes hacer (P.Cuentan, Plan.lua).
--   Pm.PremiosDe(q) -> { { id, nombre, calidad, mejora, pct, nivel, elegir }, ... }   de una misión
--   Pm.Premios(key) -> { premio con .q y .pasos, ... }                               de toda la mazmorra
--   Pm.Contar(key) -> mejoras, para luego, seguras, incompleta      cada objeto una vez, aunque salga por los dos lados
--   Pm.CuentaGuardada(key) -> mejoras, seguras, { qid, ... } (las misiones que dan las seguras)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, format, min, tostring, select = type, ipairs, pairs, pcall, string.format, math.min, tostring, select

local Pm = {}
M.ParaMi = Pm

local ID = D.ID
local avisadas = {} -- key -> true (esta sesión)

local function activo() return N.Get(ID, "paraMi") ~= false end

-- 1.7.7 (35): ¿el juego ya conoce el objeto? (sin eso, D.Mejora dice que no aunque sea mejora)
local function conocido(id)
	local CI = rawget(_G, "C_Item")
	local fn = type(CI) == "table" and CI.GetItemInfo or rawget(_G, "GetItemInfo")
	if type(fn) ~= "function" then return true end
	local ok, nombre = pcall(fn, id)
	return ok and nombre ~= nil
end

-- Pm.Lista(key).incompleta = true: algún objeto aún no llega del juego (1.7.7: la cuenta no se guarda).
-- conOcultos (1.5.7, P9): también los jefes que aún no descubres en modo historia (sin su nombre:
-- oculto = true), para contar lo que hay para ti sin adelantar quién lo suelta.
function Pm.Lista(key, conOcultos)
	local out = {}
	if type(key) ~= "string" then return out end
	local ok, jefes = pcall(D.Jefes, key)
	if not ok or type(jefes) ~= "table" then return out end
	for _, jf in ipairs(jefes) do
		local desc = D.Descubierto(key, jf)
		if desc or conOcultos then
			local bien, principal = pcall(D.BotinDe, key, jf)
			local objetos = {}
			for _, e in ipairs(bien and principal or {}) do
				if type(e) == "table" and e.id and not D.Obtenido(e, key) then
					local mejora, _, nivel = D.Mejora(e.id)
					-- 1.7.7 (35): un objeto que el juego aún no conoce no se puede juzgar: esa cuenta no se guarda
					if not (mejora or nivel) and not conocido(e.id) then out.incompleta = true end
					if mejora or nivel then
						local o = D.Objeto(e)
						objetos[#objetos + 1] = { id = e.id, nombre = o and o.nombre or ("#" .. tostring(e.id)), calidad = o and o.calidad,
							mejora = mejora and true or false, nivel = nivel, chance = e.chance }
					end
				end
			end
			if #objetos > 0 then
				table.sort(objetos, function(a, b) if a.mejora ~= b.mejora then return a.mejora end return (a.chance or 0) > (b.chance or 0) end)
				-- (1.5.0: el nombre llega del globo del juego; mientras, «Jefe N», nunca «?»)
				local nombre = type(jf.nombre) == "string" and jf.nombre or format(L["Jefe %d"], tonumber(jf.orden) or (#out + 1))
				out[#out + 1] = { jefe = jf, nombre = (desc and nombre) or nil, oculto = not desc or nil, objetos = objetos }
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.9.6 (5): lo seguro, las recompensas de misión
---------------------------------------------------------------------------
function Pm.PremiosDe(q)
	local out, incompleta = {}, false
	local r = type(q) == "table" and q.rewards or nil
	if type(r) ~= "table" then return out, false end
	local function juzgar(it)
		local id = tonumber(type(it) == "table" and it.id or it)
		if not id or D.Tengo(id) then return nil end
		local mejora, pct, nivel = D.Mejora(id)
		if not (mejora or nivel) then
			if not conocido(id) then incompleta = true end
			return nil
		end
		local o = D.Objeto({ id = id })
		return { id = id, nombre = o.nombre, calidad = o.calidad, mejora = mejora and true or false, pct = tonumber(pct), nivel = nivel }
	end
	for _, it in ipairs(r.items or {}) do out[#out + 1] = juzgar(it) end
	local mejor
	for _, it in ipairs(r.choice or {}) do
		local p = juzgar(it)
		if p and (not mejor or (p.mejora and not mejor.mejora) or (p.mejora == mejor.mejora and (p.pct or 0) > (mejor.pct or 0))) then mejor = p end
	end
	if mejor then
		mejor.elegir = true
		out[#out + 1] = mejor
	end
	return out, incompleta
end

function Pm.Premios(key)
	local out = {}
	local P = M.P
	for _, f in ipairs(P and P.Cuentan(key) or {}) do
		local l, incompleta = Pm.PremiosDe(f.q)
		if incompleta then out.incompleta = true end
		for _, p in ipairs(l) do
			p.q, p.pasos = f.q, f.pasos
			out[#out + 1] = p
		end
	end
	table.sort(out, function(a, b)
		if a.mejora ~= b.mejora then return a.mejora end
		if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end
		return a.q.id < b.q.id
	end)
	return out
end

-- 1.7.7 (35): lo contado, por mazmorra y firma de tu equipo (N.DatosPersonaje("mazmorras").paraMiCuenta).
local TOPE_CUENTAS = 60
function Pm.Firma()
	local E = N.Equipo
	local rama = E and E.Rama and select(2, pcall(E.Rama)) or nil
	local f = { tostring(D.Nivel() or 0), tostring(type(rama) == "string" and rama or "") }
	for r = 1, 18 do
		local id = GetInventoryItemID and N.LeerNumero(D.Llamar(GetInventoryItemID, "player", r)) or nil
		f[#f + 1] = tostring(id or 0)
	end
	return table.concat(f, ",")
end
local function cuentas()
	local d = N.DatosPersonaje(ID)
	if type(d.paraMiCuenta) ~= "table" then d.paraMiCuenta = {} end
	return d.paraMiCuenta
end
-- (1.9.6: s = las seguras; q = las misiones que las dan: al entregar una, la cuenta se rehace. Una cuenta de antes de la
-- 1.9.6, sin v, no las traía: tampoco vale.)
function Pm.Anotar(key, n, seguras, misiones)
	if type(key) ~= "string" or type(n) ~= "number" then return end
	local c = cuentas()
	local cuantas = 0
	for _ in pairs(c) do cuantas = cuantas + 1 end
	if cuantas >= TOPE_CUENTAS and not c[key] then for k in pairs(c) do c[k] = nil end end
	c[key] = { f = Pm.Firma(), n = n, s = seguras or 0, q = misiones and misiones[1] and misiones or nil, v = 2 }
end
function Pm.CuentaGuardada(key)
	local e = type(key) == "string" and cuentas()[key]
	if type(e) ~= "table" or type(e.n) ~= "number" or e.v ~= 2 or e.f ~= Pm.Firma() then return nil end
	local C = N.Cliente
	for _, q in ipairs(type(e.q) == "table" and e.q or {}) do
		if C and D.Llamar(C.MisionHecha, q) == true then return nil end
	end
	return e.n, tonumber(e.s) or 0, type(e.q) == "table" and e.q or {}
end

-- Lo de los jefes, cada objeto una vez aunque lo suelten varios (1.9.6). menos: { [id] = true } los que ya se contaron.
local function cuenta(lista, menos)
	local ya, luego, es = 0, 0, {}
	for _, j in ipairs(lista) do
		for _, o in ipairs(j.objetos) do
			if not (menos and menos[o.id]) then es[o.id] = es[o.id] or o.mejora and true or false end
		end
	end
	for _, mejora in pairs(es) do if mejora then ya = ya + 1 else luego = luego + 1 end end
	return ya, luego
end
Pm.Cuenta = cuenta

-- 1.9.6 (5): la única cuenta de «qué me mejora aquí»: jefes y misiones, cada objeto una vez.
local function sumar(lista, premios)
	local vistos, ya, luego, seguras, misiones = {}, 0, 0, 0, {}
	for _, p in ipairs(premios) do
		if not vistos[p.id] then
			vistos[p.id] = true
			if p.mejora then
				ya, seguras = ya + 1, seguras + 1
				misiones[#misiones + 1] = p.q.id
			else luego = luego + 1 end
		end
	end
	local deJefes, despues = cuenta(lista, vistos)
	return ya + deJefes, luego + despues, seguras, misiones
end
function Pm.Contar(key)
	local lista, premios = Pm.Lista(key, true), Pm.Premios(key)
	local ya, luego, seguras, misiones = sumar(lista, premios)
	local incompleta = lista.incompleta or premios.incompleta
	if not incompleta then Pm.Anotar(key, ya, seguras, misiones) end
	return ya, luego, seguras, incompleta
end

-- «Segura por sus misiones: Casco de X.» | nil
local function fraseSeguras(premios)
	local t, n, vistos = {}, 0, {}
	for _, p in ipairs(premios) do
		if p.mejora and not vistos[p.id] then
			vistos[p.id], n = true, n + 1
			if n <= 2 then t[n] = p.nombre end
		end
	end
	if n == 0 then return nil end
	local s = table.concat(t, ", ")
	if n > 2 then s = s .. " " .. format(L["y %d más"], n - 2) end
	return format(n == 1 and L["Segura por misión: %s."] or L["Seguras por misión: %s."], s)
end

-- 1.5.7 (P9): en modo historia también cuentan los jefes por descubrir, sin su nombre:
-- «2 mejoras para ti de jefes por descubrir» (antes, la primera vez, cuando más sirve, nada).
function Pm.Resumen(key)
	local lista, premios = Pm.Lista(key, true), Pm.Premios(key)
	local todas, _, seg, misiones = sumar(lista, premios)
	if not (lista.incompleta or premios.incompleta) then Pm.Anotar(key, todas, seg, misiones) end
	local seguras = fraseSeguras(premios)
	local ya, luego = cuenta(lista)
	if ya + luego == 0 then return seguras end
	local mas = seguras and (" " .. seguras) or ""
	local nombres, ocultos = {}, false
	local conNombre = 0
	for _, j in ipairs(lista) do
		if j.oculto then ocultos = true
		else
			conNombre = conNombre + 1
			if #nombres < 3 then nombres[#nombres + 1] = j.nombre end
		end
	end
	local cuantas = ya > 0 and N.Plural(ya, L["%d mejora"], L["%d mejoras"]) or N.Plural(luego, L["%d mejora"], L["%d mejoras"])
	if #nombres == 0 then
		return format(ya > 0 and L["%s para ti de jefes por descubrir."] or L["%s para dentro de unos niveles, de jefes por descubrir."], cuantas) .. mas
	end
	local de = table.concat(nombres, ", ")
	if conNombre > 3 then de = de .. " " .. format(L["y %d más"], conNombre - 3) end
	if ocultos then de = format(L["%s y de jefes por descubrir"], de) end
	if ya > 0 then
		return format(L["%s para ti, de %s."], cuantas, de) .. mas
	end
	return format(L["%s para dentro de unos niveles, de %s."], cuantas, de) .. mas
end

-- 1.7.7 (35): contar las que falten, una mazmorra por pedazo, fuera de combate y solo con los datos ya cargados (nunca
-- los carga: si no están, espera a otra vez).
local preparando = false
function Pm.PrepararCuentas(keys)
	if preparando or type(keys) ~= "table" or #keys == 0 then return false end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Listo and AD.Listo()) then return false end
	preparando = true
	local i, hizo = 0, false
	local function pedazo()
		if InCombatLockdown and InCombatLockdown() then preparando = false return nil end
		i = i + 1
		local key = keys[i]
		if not key then
			preparando = false
			if hizo then N.Emitir("ALFA_MAZMORRAS_CUENTAS") end
			return nil
		end
		if Pm.CuentaGuardada(key) == nil then
			local Tr = N.Tarea
			local t0 = Tr and Tr.Abrir and Tr.Abrir() or nil
			local ok, _, _, _, incompleta = pcall(Pm.Contar, key) -- (1.9.6: anota ella)
			if t0 then Tr.Cerrar(t0, "Alfa_Mazmorras/ParaMi.lua") end
			-- (con objetos que aún no llegan, otra vez será: la cuenta se pide de nuevo al pintar)
			if ok and not incompleta then hizo = true end
		end
		return true
	end
	if N.PorPedazos then N.PorPedazos(pedazo) else while pedazo() do end end
	return true
end

-- Lo que te sirve de un jefe (por su nombre o su id de PNJ).
function Pm.DeJefe(key, jefe)
	local out = {}
	for _, j in ipairs(Pm.Lista(key)) do
		local jf = j.jefe
		if jf == jefe or jf.nombre == jefe or j.nombre == jefe or (jefe ~= nil and jf.npc == jefe) or (type(jefe) == "table" and jefe.nombre == jf.nombre) then
			for _, o in ipairs(j.objetos) do if o.mejora then out[#out + 1] = o.nombre end end
		end
	end
	return out
end

-- 1.5.6 (N7): la línea de esto para la tarjeta de entrada (Vista.lua, M.Anunciar): al
-- entrar sale una sola tarjeta y este aviso ya no sale aparte. -> texto | nil
function Pm.ParaLaEntrada(key)
	if not (key and activo()) or avisadas[key] then return nil end
	local texto = Pm.Resumen(key)
	if texto then avisadas[key] = true end
	return texto
end

function Pm.Ver(key)
	N.Set(ID, "meSirve", true)
	local V = M.V
	if V and V.AbrirMazmorra and key then V.AbrirMazmorra(key, "botin") end
end

function Pm.Avisar(key, pedido)
	if not (key and (activo() or pedido)) then return false end
	if avisadas[key] and not pedido then return false end
	local texto = Pm.Resumen(key)
	if not texto then
		if pedido then N.Imprimir(format(L["En %s no veo nada que sea mejora para ti."], D.Nombre(key) or key)) end
		return false
	end
	avisadas[key] = true
	K.Aviso({ titulo = format(L["Para ti en %s"], D.Nombre(key) or key), texto = texto, icono = "ic-mazmorra", tono = "mazmorra",
		modulo = "mazmorras", duracion = 12, prioridad = 3,
		accion = { texto = L["Ver"], alClic = function() Pm.Ver(key) end } })
	return true
end

---------------------------------------------------------------------------
-- 1.4.9 (R29): «Este jefe suelta X para una misión que no tienes». De los
-- datos de Alfa: lo que suelta (AlfaDatos.Botin; % negativo = objeto de
-- misión) y qué misiones lo piden (AlfaDatos.PideObjeto). Solo las que no
-- llevas ni hiciste: si no la tienes, lo que suelta no te sirve todavía. Al
-- apuntar al jefe (EnVivo.lua), una vez por jefe y por entrada, fuera de
-- combate; con «Ver la misión» (la Enciclopedia).
--   Pm.DeMision(npc) -> { { id, misiones = { qid, ... } }, ... }
--   Pm.AlJefe(key, jefe) -> true si avisó
---------------------------------------------------------------------------
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local dichosMision = {} -- key:npc -> true (en esta entrada)

local function datos()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" or not AD.Cargar() then return nil end
	return AD
end

function Pm.DeMision(npc)
	local out = {}
	npc = tonumber(npc)
	if not npc or enCombate() then return out end
	local AD = datos()
	local C = N.Cliente
	if not (AD and AD.Botin and AD.PideObjeto and C) then return out end
	-- Los índices al revés se arman en lotes; mientras tanto no se adivina.
	if AD.IndicesListos and not AD.IndicesListos() then
		if AD.PrepararIndices then AD.PrepararIndices() end
		return out
	end
	for _, o in ipairs(AD.Botin(npc) or {}) do
		if o.mision then
			local libres, llevas = {}, false
			for _, q in ipairs(AD.PideObjeto(o.id) or {}) do
				if C.EnMision(q) then llevas = true break end
				if not C.MisionHecha(q) then libres[#libres + 1] = q end
			end
			if not llevas and #libres > 0 then out[#out + 1] = { id = o.id, misiones = libres } end
		end
	end
	return out
end

local function nombreObjeto(id)
	local CI = rawget(_G, "C_Item")
	if CI and CI.GetItemNameByID then
		local ok, n = pcall(CI.GetItemNameByID, id)
		if ok and not N.Secreto(n) and type(n) == "string" and n ~= "" then return n end
		if CI.RequestLoadItemDataByID then pcall(CI.RequestLoadItemDataByID, id) end
	end
	return nil
end

function Pm.AlJefe(key, jefe)
	if not (activo() and type(key) == "string" and type(jefe) == "table") or enCombate() then return false end
	local npc = tonumber(jefe.npc)
	if not npc then return false end
	local llave = key .. ":" .. npc
	if dichosMision[llave] then return false end
	local lista = Pm.DeMision(npc)
	if #lista == 0 then return false end
	dichosMision[llave] = true
	local nombre = nombreObjeto(lista[1].id) or L["un objeto de misión"]
	local texto = #lista == 1 and format(L["Suelta %s para una misión que no tienes."], nombre)
		or format(L["Suelta %s y %d más para misiones que no tienes."], nombre, #lista - 1)
	local qid = lista[1].misiones[1]
	local E = rawget(_G, "AlfaEnciclopedia")
	K.Aviso({ id = "mazmorras.botinMision", titulo = type(jefe.nombre) == "string" and jefe.nombre or L["Este jefe"],
		texto = texto, icono = "ic-misiones", tono = "aviso", modulo = "mazmorras", duracion = 10, prioridad = 3,
		accion = type(E) == "table" and type(E.Abrir) == "function" and { texto = L["Ver la misión"], alClic = function() pcall(E.Abrir, "mision", qid) end } or nil })
	return true
end

-- Al entrar a una mazmorra: una vez, con calma y fuera de combate.
local function alEntrar()
	dichosMision = {}
	if not activo() then return end
	local key = D.MazmorraActual and D.MazmorraActual()
	-- (R29) los índices de los datos, listos antes de apuntar al primer jefe.
	if key and not enCombate() then
		local AD = datos()
		if AD and AD.PrepararIndices then AD.PrepararIndices() end
	end
	if not key or avisadas[key] then return end
	local libre = N.AlLibre or function(_, f) f() end
	N.FueraDeCombate("mazmorras.paraMi", function() libre("mazmorras.paraMi", function() Pm.Avisar(key) end, 3) end)
end
N.Evento("PLAYER_ENTERING_WORLD", function() N.Despues(6, alEntrar) end)

N.AlConectar(function()
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
		pcall(Lya.Ensenar, { id = "mazmorras.paraMi", icono = "ic-mazmorra", modulo = "mazmorras",
			pregunta = L["¿Qué cae aquí para mí?"],
			respuesta = L["Al entrar a una mazmorra te digo cuántas mejoras hay para ti y de qué jefes; «Ver» abre su botín con solo lo tuyo. También con /alfa mazmorras parami."] })
	end
end)
