-- Alfa - Rutas: qué recompensa elegir en cada misión de tu guía (toxic3000 /
-- La Jauría). GPL-3.0. 1.4.0 (28)
--
-- Bajo una entrega del rastreador: «Elige: Garrote de raíz (+12 %)», la
-- recompensa que le sirve a tu clase y tu especialización. 1.5.0: la decide el
-- juicio de equipo de Alfa (N.Equipo, Alfa_Builds/Puntaje.lua: la mejora más
-- grande o, si ninguna mejora, la que mejor puntúa para ti), con las
-- recompensas a elegir de cada misión de los datos de Alfa (M.BD.Mision). En
-- una misión por tomar solo sale si es una mejora («Al entregarla: …»).
--
-- Se mira poco: una vez por misión (se olvida cuando cambia tu equipo, tu
-- nivel o tu especialización: GEAR_UPDATED y ALFA_EQUIPO) y nunca en combate (en
-- combate se dice lo que ya se sabía). Ajuste rutas.recompensaGuia (de fábrica,
-- sí); también lo apagan gear.enabled y gear.rewards.
--
-- 1.9.9: la marca de Mis misiones: si lo que da una misión (fijo o a elegir) te mejora, su renglón lo dice. La misma cuenta,
-- hecha aparte por partes (nunca al abrir la página) y sin mover la lista de lugar.
--   Recompensa.Marca(qid) -> { id, ganancia | nil (ranura vacía), mucho, elegir = bool } | nil     lo ya sabido; si falta, se cuenta
--       en el fondo y avisa con M.Escuchar("MARCAS")
--   Recompensa.TextoMarca(qid) -> «Te mejora: +12 %» | nil
--   Recompensa.De(qid, tipo) -> { id, nombre, mejora, ganancia } | nil
--   Recompensa.Texto(meta) -> «Elige: …» | nil

local ADDON, M = ...
local L, N = M.L, M.N
local Rc = {}
M.Recompensa = Rc

local type, tonumber, pcall, format, floor, next, pairs, ipairs = type, tonumber, pcall, string.format, math.floor, next, pairs, ipairs

local cache = {} -- qid -> resultado | false

local function encendido() return N.Ajuste(M.ID .. ".recompensaGuia") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function nombre(id) return M.NombreObjeto(id) end

local function color(id)
	local q = M.BD.Calidad(id)
	local CI = rawget(_G, "C_Item")
	if q and type(CI) == "table" and CI.GetItemQualityColor then
		local ok2, cr, cg, cb = pcall(CI.GetItemQualityColor, q)
		if ok2 and type(cr) == "number" then
			return format("ff%02x%02x%02x", floor(cr * 255 + 0.5), floor(cg * 255 + 0.5), floor(cb * 255 + 0.5))
		end
	end
	return nil
end

local function equipo()
	local E = N.Equipo
	if type(E) ~= "table" or type(E.QueMejora) ~= "function" then return nil end
	if E.Activo and not E.Activo() then return nil end
	if N.Ajuste("gear.rewards") == false then return nil end
	return E
end

local function ganancia(e)
	local E = N.Equipo
	if not (e and e.upgrade and e.pct and E and E.TextoGanancia) then return nil end
	local ok, s = pcall(E.TextoGanancia, e.pct)
	if ok and type(s) == "string" and s ~= "" then return s end
	return nil
end

-- Cada recompensa a elegir juzgada por N.Equipo: { id, usable, upgrade, pct, delta, score }.
local function juzgar(qid)
	local E = equipo()
	if not E then return nil end
	local out = {}
	for _, id in ipairs(Rc.Opciones(qid)) do
		id = tonumber(id)
		if id then
			-- (1.9.9: la única cuenta, N.Equipo.QueMejora)
			local ok, r = N.Intentar("rutas.recompensa", E.QueMejora, id)
			r = ok and r or nil
			local usable = r and r.usable and true or false
			out[#out + 1] = { id = id, usable = usable, upgrade = r and r.mejora or false, delta = r and r.delta or nil,
				pct = r and r.pct or nil, score = usable and r.puntos or nil }
		end
	end
	return out
end

-- La mejor para ti: la mejora más grande; sin mejoras, la que más puntúa de las que puedes usar.
-- -> { entry = la elegida, choices = todas } | nil
local function elegir(qid, tipo)
	local lista = juzgar(qid)
	if not lista or #lista == 0 then return nil end
	local mejor
	-- (sin mejoras: la que más puntúa; a la par o sin puntos, la que menos pierde contra lo puesto)
	local function leGana(e, m)
		if not m then return true end
		local se, sm = e.score, m.score
		if se and sm and se ~= sm then return se > sm end
		if se and not sm then return true end
		if sm and not se then return false end
		return (e.delta or -1e9) > (m.delta or -1e9)
	end
	for _, e in ipairs(lista) do
		if e.upgrade and (not mejor or not mejor.upgrade or (e.delta or 0) > (mejor.delta or 0)) then mejor = e
		elseif not (mejor and mejor.upgrade) and e.usable and (e.score or e.delta) and leGana(e, mejor) then mejor = e end
	end
	if tipo == "accept" and not (mejor and mejor.upgrade) then return nil end
	return { entry = mejor, choices = lista }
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
-- comparada con lo que traes puesto (N.Equipo: su % sobre lo puesto) y la que
-- más vale al venderla (el precio
-- del comerciante del juego, C_Item.GetItemInfo). Solo se dice; elegir es tuyo.
--   Rc.Opciones(qid) -> { itemID, ... }      Rc.TieneOpciones(qid) -> bool
--   Rc.Comparar(qid) -> { opciones = { { id, nombre, mejora, ganancia, usable, venta } },
--                         mejor = i | nil, valiosa = i | nil } | nil
--   Rc.Decir(qid) -> el aviso (true si hubo qué decir)
---------------------------------------------------------------------------

function Rc.Opciones(qid)
	qid = tonumber(qid)
	if not qid or N.Secreto(qid) then return {} end
	-- (los datos de Alfa; una de Forever que no traen, lo que dice tu registro del juego)
	local q = M.BD.Mision(qid)
	if q and type(q.choices) == "table" and #q.choices > 0 then return q.choices end
	local QL = rawget(_G, "C_QuestLog")
	local n = QL and QL.IsOnQuest and N.Si(select(2, pcall(QL.IsOnQuest, qid)))
	local idx = n and QL.GetLogIndexForQuestID and N.LeerNumero(select(2, pcall(QL.GetLogIndexForQuestID, qid)))
	local cuantas, info = rawget(_G, "GetNumQuestLogChoices"), rawget(_G, "GetQuestLogChoiceInfo")
	if not (idx and type(cuantas) == "function" and type(info) == "function") then return {} end
	local out = {}
	local okN, total = pcall(cuantas, qid)
	for i = 1, okN and N.LeerNumero(total) or 0 do
		local ok, _, _, _, _, _, id = pcall(info, i)
		id = ok and N.LeerNumero(id) or nil
		if id then out[#out + 1] = id end
	end
	return out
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
	local lista = juzgar(qid)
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
	M.Aviso(L["Qué recompensa te conviene"], M.Citar(M.TituloMision(qid)) .. "\n" .. table.concat(l, "\n"), { icono = "ic-bolsas", duracion = 15,
		-- (1.9.1, 38: y qué hacer con eso)
		accion = N.Cliente and N.Cliente.EnMision and N.Cliente.EnMision(qid) and { texto = L["Seguirla"], alClic = function() M.Seguida.Seguir(qid) end } or nil, donde = true })
	return true
end

Rc.Juzgar = juzgar -- (el banco)
Rc.Elegir = elegir

---------------------------------------------------------------------------
-- 1.9.9: la marca de Mis misiones
---------------------------------------------------------------------------
local marcas = {}   -- qid -> { id, ganancia, elegir } | false
local viejas = {}   -- qid -> true: cambió tu equipo; se dice lo de antes hasta contarla otra vez
local pedidas = {}  -- qid -> true
local CON_CATALOGO = { catalogo = true }

local function contarMarca(qid, ceder)
	local E = equipo()
	if not E then return false end
	local q = M.BD.Mision(qid)
	local mejor
	local function mirar(ids, elegir)
		for _, id in ipairs(ids or {}) do
			local ok, r = N.Intentar("rutas.recompensa.marca", E.QueMejora, tonumber(id), CON_CATALOGO)
			if ok and r and r.mejora and (not mejor or r.delta > mejor.delta) then
				mejor = { id = r.id, delta = r.delta, elegir = elegir, mucho = (r.pct or 0) >= 100, ganancia = ganancia({ upgrade = true, pct = r.pct }) }
			end
			ceder()
		end
	end
	mirar(q and q.rewards, false)
	mirar(Rc.Opciones(qid), true)
	return mejor or false
end

local function contar()
	if not next(pedidas) or M.Tareas.Corriendo("marcas") then return end
	M.Tareas.Lanzar("marcas", function(ceder)
		local cambio = false
		while true do
			local qid = next(pedidas)
			if not qid then return cambio end
			pedidas[qid], viejas[qid] = nil, nil
			local a, b = marcas[qid], contarMarca(qid, ceder)
			marcas[qid] = b
			if (a and a.id) ~= (b and b.id) or (a and a.ganancia) ~= (b and b.ganancia) then cambio = true end
		end
	end, function(cambio) if cambio then M.Avisar("MARCAS") end end)
end

function Rc.Marca(qid)
	qid = tonumber(qid)
	if not qid or N.Secreto(qid) or not encendido() or not equipo() then return nil end
	local m = marcas[qid]
	if (m == nil or viejas[qid]) and not pedidas[qid] then
		pedidas[qid] = true
		N.UnaSiNo("rutas.marcas", 0.5, contar, { fueraDeCombate = true })
	end
	return m or nil
end

function Rc.TextoMarca(qid)
	local m = Rc.Marca(qid)
	if not m then return nil end
	if not m.ganancia then return L["Te da algo para una ranura vacía"] end
	if m.mucho then return L["Te mejora mucho"] end
	return format(L["Te mejora: %s"], m.ganancia)
end

function Rc.Olvidar()
	cache = {}
	for q in pairs(marcas) do viejas[q] = true end
end
N.Escuchar("ALFA_EQUIPO", Rc.Olvidar)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".recompensaGuia" or ruta == "gear.rewards" or ruta == "" then Rc.Olvidar() end
end)
