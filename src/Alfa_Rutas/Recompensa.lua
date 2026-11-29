-- Alfa - Rutas: qué recompensa elegir en cada misión de tu guía (toxic3000 /
-- La Jauría). GPL-3.0. 1.4.0 (28)
--
-- Bajo una entrega del rastreador: «Elige: Garrote de raíz (+12 %)», la
-- recompensa que le sirve a tu clase y tu especialización. La decide el
-- consejo de equipo del motor (Alfa.Gear: la mejora más grande, o si
-- ninguna mejora, la que mejor puntúa para ti), con la lista de recompensas
-- de cada misión de su base de objetos (Gear.QuestPick). En una misión por
-- tomar solo sale si es una mejora («Al entregarla: …»).
--
-- Se mira poco: una vez por misión (se olvida cuando cambia tu equipo, tu
-- nivel o tu especialización: GEAR_UPDATED) y nunca en combate (en combate
-- se dice lo que ya se sabía). Ajuste rutas.recompensaGuia (de fábrica, sí);
-- también lo apaga el consejo de equipo del motor (gear.rewards).
--
--   Recompensa.De(qid, tipo) -> { id, nombre, mejora, ganancia } | nil
--   Recompensa.Texto(meta) -> «Elige: …» | nil

local ADDON, M = ...
local A, L, N = M.A, M.L, M.N
local Rc = {}
M.Recompensa = Rc

local type, tonumber, pcall, format, floor = type, tonumber, pcall, string.format, math.floor

local cache = {} -- qid -> resultado | false

local function encendido() return N.Ajuste(M.ID .. ".recompensaGuia") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function nombre(id)
	local D = A.ItemDB
	local n = D and D.ItemName and select(2, pcall(D.ItemName, id))
	if type(n) ~= "string" or n == "" then n = M.NombreObjeto(id) end
	return n
end

local function color(id)
	local D = A.ItemDB
	local ok, r = pcall(function() return D and D.Get and D.Get(id) end)
	local q = ok and type(r) == "table" and tonumber(r.quality) or nil
	local CI = rawget(_G, "C_Item")
	if q and type(CI) == "table" and CI.GetItemQualityColor then
		local ok2, cr, cg, cb = pcall(CI.GetItemQualityColor, q)
		if ok2 and type(cr) == "number" then
			return format("ff%02x%02x%02x", floor(cr * 255 + 0.5), floor(cg * 255 + 0.5), floor(cb * 255 + 0.5))
		end
	end
	return nil
end

local function ganancia(e)
	local G = A.Gear
	if not (e and e.upgrade) then return nil end
	if G and G.GainText and e.pct then
		local ok, s = pcall(G.GainText, e.pct)
		if ok and type(s) == "string" and s ~= "" then return s end
	end
	return nil
end

-- La elección del motor para la misión (con sus ajustes de equipo).
local function elegir(qid, tipo)
	local u = A.UI
	local GP = u and u.GearPick
	if GP and GP.PickFor then
		local ok, p = pcall(GP.PickFor, { t = tipo or "turnin", quest = qid, status = "active" })
		if ok then return p end
		return nil
	end
	local G = A.Gear
	if not (G and G.QuestPick and G.IsEnabled and G.IsEnabled()) then return nil end
	local ok, p = pcall(G.QuestPick, qid)
	p = ok and p or nil
	if tipo == "accept" and not (p and p.upgrade) then return nil end
	return p
end

function Rc.De(qid, tipo)
	qid = tonumber(qid)
	if not qid or N.Secreto(qid) or not encendido() then return nil end
	tipo = tipo == "accept" and "accept" or "turnin"
	local k = tipo .. qid
	local c = cache[k]
	if c ~= nil then return c or nil end
	if enCombate() then return nil end
	local p = elegir(qid, tipo)
	local e = type(p) == "table" and p.entry or nil
	local id = e and tonumber(e.id)
	local r = false
	if id then r = { id = id, nombre = nombre(id), mejora = e.upgrade and true or false, ganancia = ganancia(e) } end
	cache[k] = r
	return r or nil
end

function Rc.Texto(g)
	if type(g) ~= "table" then return nil end
	local r = Rc.De(g.quest, g.t)
	if not r then return nil end
	local hex = color(r.id)
	local cosa = hex and ("|c" .. hex .. r.nombre .. "|r") or r.nombre
	if r.ganancia then cosa = cosa .. " (" .. r.ganancia .. ")" end
	if g.t == "accept" then return format(L["Al entregarla, elige: %s"], cosa) end
	return format(L["Elige: %s"], cosa)
end

---------------------------------------------------------------------------
-- 1.4.3 (35): comparar todas antes de llegar. En el menú de una misión del
-- registro («Alfa: ¿qué recompensa me conviene?»): la mejor para tu clase
-- comparada con lo que traes puesto (el consejo de equipo del motor: Gear
-- .QuestPick, su % sobre lo puesto) y la que más vale al venderla (el precio
-- del comerciante del juego, C_Item.GetItemInfo). Solo se dice; elegir es tuyo.
--   Rc.Opciones(qid) -> { itemID, ... }      Rc.TieneOpciones(qid) -> bool
--   Rc.Comparar(qid) -> { opciones = { { id, nombre, mejora, ganancia, usable, venta } },
--                         mejor = i | nil, valiosa = i | nil } | nil
--   Rc.Decir(qid) -> el aviso (true si hubo qué decir)
---------------------------------------------------------------------------

function Rc.Opciones(qid)
	qid = tonumber(qid)
	if not qid or N.Secreto(qid) then return {} end
	local D = A.ItemDB
	if D and type(D.Quest) == "function" then
		local ok, q = pcall(D.Quest, qid)
		if ok and type(q) == "table" and type(q.choices) == "table" and #q.choices > 0 then return q.choices end
	end
	local C = M.Motor("Codex")
	if C and C.IsLoaded and C.IsLoaded() and C.Quest then
		local ok, q = pcall(C.Quest, qid)
		if ok and type(q) == "table" and type(q.choices) == "table" then return q.choices end
	end
	return {}
end

function Rc.TieneOpciones(qid)
	if not encendido() or enCombate() then return false end
	return #Rc.Opciones(qid) >= 2
end

local function venta(id)
	local CI = rawget(_G, "C_Item")
	local info = (type(CI) == "table" and CI.GetItemInfo) or rawget(_G, "GetItemInfo")
	if type(info) ~= "function" then return nil end
	local ok, p = pcall(function() return select(11, info(id)) end)
	p = ok and N.LeerNumero(p) or nil
	if p == nil and type(CI) == "table" and CI.RequestLoadItemDataByID then pcall(CI.RequestLoadItemDataByID, id) end
	return p
end

function Rc.Comparar(qid)
	qid = tonumber(qid)
	if not qid or enCombate() then return nil end
	local ids = Rc.Opciones(qid)
	if #ids < 2 then return nil end
	local G = A.Gear
	local lista
	if G and G.QuestPick and (not G.IsEnabled or G.IsEnabled()) then
		local ok, p = pcall(G.QuestPick, qid)
		lista = ok and type(p) == "table" and p.choices or nil
	end
	local porId = {}
	for _, e in ipairs(lista or {}) do if e.id then porId[tonumber(e.id)] = e end end
	local r = { opciones = {} }
	local mejorScore
	for i, id in ipairs(ids) do
		id = tonumber(id)
		local e = porId[id] or {}
		local o = { id = id, nombre = nombre(id), usable = e.usable and true or false, mejora = e.upgrade and true or false,
			ganancia = ganancia(e), venta = venta(id) }
		r.opciones[i] = o
		local sc = tonumber(e.score)
		if o.usable and sc then
			local m = r.mejor and r.opciones[r.mejor]
			if not m or (o.mejora and not m.mejora) or (o.mejora == m.mejora and sc > mejorScore) then
				r.mejor, mejorScore = i, sc
			end
		end
		if o.venta and o.venta > 0 and (not r.valiosa or o.venta > r.opciones[r.valiosa].venta) then r.valiosa = i end
	end
	return r
end

local function conColor(o)
	local hex = color(o.id)
	return hex and ("|c" .. hex .. o.nombre .. "|r") or o.nombre
end

function Rc.Decir(qid)
	local r = Rc.Comparar(qid)
	if not r then return false end
	local l = {}
	local b = r.mejor and r.opciones[r.mejor]
	if b and b.mejora then
		l[#l + 1] = format(L["Para tu clase: %s, mejor que lo que traes puesto%s."], conColor(b), b.ganancia and (" (" .. b.ganancia .. ")") or "")
	elseif b then
		l[#l + 1] = format(L["Para tu clase: %s (no mejora lo que traes puesto)."], conColor(b))
	else
		l[#l + 1] = L["Ninguna le sirve a tu clase."]
	end
	local v = r.valiosa and r.opciones[r.valiosa]
	if v and v ~= b then
		l[#l + 1] = format(L["La que más vale al venderla: %s (%s)."], conColor(v), N.Dinero and N.Dinero(v.venta, true) or tostring(v.venta))
	elseif v then
		l[#l + 1] = format(L["Y es también la que más vale al venderla (%s)."], N.Dinero and N.Dinero(v.venta, true) or tostring(v.venta))
	end
	M.Aviso(L["Qué recompensa te conviene"], M.Citar(M.TituloMision(qid)) .. "\n" .. table.concat(l, "\n"), { icono = "ic-bolsas", duracion = 15 })
	return true
end

function Rc.Olvidar() cache = {} end
N.Escuchar("GEAR_UPDATED", Rc.Olvidar)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".recompensaGuia" or ruta == "gear.rewards" or ruta == "" then Rc.Olvidar() end
end)
