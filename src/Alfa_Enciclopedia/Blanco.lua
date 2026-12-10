-- Alfa - Enciclopedia: la ficha corta del PNJ en el globo (1.5.0, R60). toxic3000 / La Jauría. GPL-3.0.
--
-- Al pasar el ratón por un PNJ (o tenerlo en el blanco), su globo suma una o dos
-- líneas tenues con lo que la Enciclopedia sabe de él: las misiones que tiene para
-- ti, lo que vende y lo que suelta. Así sabes si vale la pena hablarle o
-- cazarlo sin abrir nada. Ligero a propósito: nunca en combate ni con un valor secreto,
-- y cada PNJ se calcula una vez (se olvida al subir de nivel o tomar/entregar una
-- misión). Ajuste: enciclopedia.fichaBlanco (de fábrica, sí).
--
-- 1.7.0 (M8, C7): hasta tres objetos con su % y lo que deja matarla («Suelta: Colmillo 76 %,
-- Carne 18 % · ~45 p por muerte»), en dos líneas como mucho. Antes era un solo objeto, y la línea
-- solo salía si la Enciclopedia ya había cargado los datos: ahora el primer globo los pide en
-- segundo plano (un segundo después, fuera de combate, nunca en el globo mismo), como
-- GloboOrigen.lua con los objetos. Primero, lo que te pide una misión que llevas.
--
--   Bl.Lineas(npc) -> { texto, ... } | nil     (para el globo y el banco)
--   Bl.PedirDatos() -> bool                    (pide en segundo plano los datos y el botín)
--   Bl.Suelta(npc, tope) -> { { id, pct, mision, nombre }, ... }, falta  (falta: un nombre por llegar)

local ADDON, M = ...
local N, L = M.N, M.L
local Bl = {}
M.Blanco = Bl

local type, tonumber, ipairs, pcall, rawget, format = type, tonumber, ipairs, pcall, rawget, string.format
local min, concat = math.min, table.concat
local strlenutf8 = rawget(_G, "strlenutf8")

local cache = {}  -- npc -> { texto, ... } | false
local function olvidar() cache = {} end
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do N.Evento(ev, olvidar) end

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, r = pcall(fn, ...)
	return ok and r or nil
end

-- El id del PNJ de una unidad (nada si es un jugador, una mascota o un secreto).
function Bl.IdDe(unidad)
	local g = UnitGUID and UnitGUID(unidad)
	if type(g) ~= "string" or N.Secreto(g) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" then return nil end
	return tonumber(id)
end

-- Los datos (y el botín), en segundo plano: el primer globo los pide; los siguientes ya lo dicen.
local pidiendo = false
local function listo()
	local D = AD()
	return D and D.Listo and D.Listo() and true or false
end
local function botinListo()
	local D = AD()
	return D and D.BotinListo and D.BotinListo() and true or false
end
function Bl.PedirDatos()
	if pidiendo or N.Ajuste(M.ID .. ".fichaBlanco") == false then return false end
	local D = AD()
	if not (D and D.Cargar and D.CargarBotin) or (listo() and botinListo()) then return false end
	-- (si ya no cargó por otra razón que una pelea, no se insiste en cada globo)
	local m = D.MotivoBotin and D.MotivoBotin()
	if m and m ~= "COMBATE" then return false end
	pidiendo = true
	local function botin()
		N.FueraDeCombate("enciclopedia.blancoBotin", function()
			pidiendo = false
			if pcall(D.CargarBotin) and botinListo() then olvidar() end
		end)
	end
	N.Despues(1, function()
		N.FueraDeCombate("enciclopedia.blancoDatos", function()
			if not listo() then pcall(D.Cargar) end
			N.Despues(0.5, botin) -- (en otro cuadro)
		end)
	end)
	return true
end

-- ¿Te lo pide una misión que llevas? (con los índices ya armados)
local function pedido(D, id)
	if not (D.IndicesListos and D.IndicesListos() and D.PideObjeto and N.Cliente.EnMision) then return nil end
	for _, q in ipairs(llamar(D.PideObjeto, id) or {}) do if N.Cliente.EnMision(q) then return true end end
	return false
end

function Bl.Suelta(npc, tope)
	local D = AD()
	if not D then return {}, false end
	local lista = {}
	local r = botinListo() and llamar(D.SueltaConLoVisto, npc) or nil
	if r and #r.objetos > 0 then
		for _, o in ipairs(r.objetos) do lista[#lista + 1] = { id = o.id, pct = D.PctBotin and D.PctBotin(o) or o.pct, mision = o.mision } end
	else
		-- (sin el paquete: su botín de jefe, o lo que la Enciclopedia ya juntó)
		for _, o in ipairs(llamar(D.Botin, npc) or {}) do lista[#lista + 1] = { id = o.id, pct = o.pct, mision = o.mision } end
		local I = M.Indices
		if #lista == 0 and I and I.Listo and I.Listo("objetos") then
			for _, v in ipairs(I.Suelta(npc)) do
				local oid, p = M.Desempacar(v)
				lista[#lista + 1] = { id = oid, pct = p or 0 }
			end
		end
	end
	-- Lo de misión solo si llevas esa misión (y entonces, primero).
	local buenos, falta = {}, false
	for k, o in ipairs(lista) do
		o.k = k
		if o.mision then o.pedido = pedido(D, o.id) else o.pedido = false end
		if o.pedido == nil then falta = true end -- (los índices se arman un segundo después de cargar)
		if not o.mision or o.pedido then buenos[#buenos + 1] = o end
	end
	table.sort(buenos, function(a, b)
		if a.pedido ~= b.pedido then return a.pedido and true or false end
		if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end
		return a.k < b.k
	end)
	local out = {}
	for _, o in ipairs(buenos) do
		if #out >= (tope or 3) then break end
		local nombre = M.NombreSiSe("item", o.id)
		if nombre then
			o.nombre = nombre
			out[#out + 1] = o
		else
			falta = true
			if M.Nombre then pcall(M.Nombre, "item", o.id) end -- (lo pide: el siguiente globo ya lo trae)
		end
	end
	return out, falta
end

local LARGO = 58 -- letras por línea: un cuadro más ancho tapa el juego
local function largo(s) return strlenutf8 and strlenutf8(s) or #s end

function Bl.Lineas(npc)
	npc = tonumber(npc)
	local D = AD()
	if not (npc and D and D.Listo and D.Listo()) then Bl.PedirDatos() return nil end
	local c = cache[npc]
	if c ~= nil then return c or nil end
	if not botinListo() then Bl.PedirDatos() end
	local out = {}
	local partes = {}
	-- Las misiones que tiene para ti (con los índices de los datos ya armados).
	if D.IndicesListos and D.IndicesListos() and D.DaMisiones then
		local tuyas = 0
		for _, q in ipairs(llamar(D.DaMisiones, npc) or {}) do
			if llamar(D.Elegible, q) == true and not (N.Cliente.EnMision and N.Cliente.EnMision(q)) then tuyas = tuyas + 1 end
		end
		if tuyas > 0 then partes[#partes + 1] = N.Plural(tuyas, L["Tiene %d misión para ti"], L["Tiene %d misiones para ti"]) end
	end
	local vende = llamar(D.Vende, npc)
	if vende and #vende > 0 then partes[#partes + 1] = N.Plural(#vende, L["vende %d cosa"], L["vende %d cosas"]) end
	if #partes > 0 then
		local s = concat(partes, M.SEP)
		out[1] = s:sub(1, 1):upper() .. s:sub(2)
	end
	-- Lo que suelta: hasta tres, los que quepan en una línea; y lo que deja matarla.
	local suelta, falta = Bl.Suelta(npc, 3)
	local trozos, sinFin = {}, falta
	for _, o in ipairs(suelta) do
		local x = format("%s %s", o.nombre, M.Porcentaje(o.pct or 0) or "")
		local s = concat(trozos, ", ")
		if #trozos > 0 and largo(s) + largo(x) + 2 > LARGO then break end
		trozos[#trozos + 1] = x
	end
	local oro
	local pm = botinListo() and llamar(D.PorMuerte, npc) or nil
	if pm and pm.total >= 1 then
		oro = format(L["~%s por muerte"], N.Dinero(pm.total, true))
		if pm.faltan > 0 then sinFin = true end
	end
	if #trozos > 0 then
		local s = format(L["Suelta: %s"], concat(trozos, ", "))
		if oro and (out[1] or largo(s) + 16 <= LARGO) then s, oro = s .. M.SEP .. oro, nil end
		out[#out + 1] = s
	end
	if oro and #out < 2 then out[#out + 1] = oro end
	-- (sin nada que decir, o con algo por llegar —un nombre, un precio, el botín—, no se guarda)
	if sinFin or not botinListo() then return #out > 0 and out or nil end
	if #out == 0 then cache[npc] = false return nil end
	cache[npc] = out
	return out
end

local function alGlobo(globo, unidad)
	if enCombate() or N.Ajuste(M.ID .. ".fichaBlanco") == false then return end
	if not unidad or N.SiJuego(rawget(_G, "UnitIsPlayer"), unidad) then return end
	local id = Bl.IdDe(unidad)
	local lineas = id and Bl.Lineas(id)
	if not lineas then return end
	for k = 1, min(2, #lineas) do N.AgregarLinea(globo, lineas[k], nil, 0.62, 0.78, 0.62) end
end
Bl.AlGlobo = alGlobo

if N.LineasUnidad then
	N.LineasUnidad(ADDON .. ":blanco", function(globo, unidad)
		local ok, err = pcall(alGlobo, globo, unidad)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end)
end
