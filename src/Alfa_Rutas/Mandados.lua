-- Alfa - Rutas: vender, reparar y entrenar, cuando de verdad hace falta (1.9.5, punto 7). toxic3000 / La Jauría. GPL-3.0.
--
-- «Tu ruta» y la tanda solo pasaban por un comerciante si marcabas «Mandados»: a media ruta se te llenaban las bolsas y
-- había que salir a vender y volver. Ahora, al armarlas, se mira lo que falta y la parada entra sola si queda de paso:
--   * vender: al acabar la ruta te quedarían menos lugares que los de tu aviso de bolsas (los libres menos las cosas
--     distintas que hay que juntar) y traes algo que se puede vender. Va antes de la parada donde se llenarían;
--   * reparar: tu pieza más gastada ya está en el porcentaje de tu aviso (si ya es urgente, antes de pelear);
--   * entrenar: tu instructor ya te enseña algo nuevo y te alcanza para aprenderlo (solo si Alfa ya lo vio una vez).
-- De los que hay se elige el que menos te desvía, medido con los caminos y el orden de siempre (Cr.EnOrden, con la parada
-- y sin ella), y solo entra si suma Md.MAX segundos de camino o menos. No lleva otra cuenta de bolsas ni de desgaste: las
-- de Inicio (AlfaInicio.Bolsas y Desgaste) y las ventas de Bolsas.
--
-- Siempre se dice cuánto suma. Al empezar, la línea del recuadro lo dice con «Quitar»; si la necesidad nace en el camino,
-- se ofrece ahí mismo con «Sumar» (clase «vender», Lineas.lua): nada se mete solo a una ruta que ya va. Lo que quitas o
-- cierras no vuelve en esa ruta. Al vender, reparar o entrenar, con ese u otro, la parada se marca sola; y mientras va en
-- la ruta, los avisos de bolsas, de desgaste y de instructor se callan (N.Anotar): una sola voz.
--
--   Md.Falta(partes, no) -> { vender, reparar, urgente, entrenar, caben } | nil    lo que hace falta para esa ruta
--   Md.Meter(partes, desde, ceder, no, tope) -> nil | { pasos, fin, segundos, calc, md, texto }   la ruta con sus paradas
--       (partes ya las trae); tope: los segundos que tienes (la tanda con un rato): si no cabe, no entra
--       md = { { id, k, vender, reparar, entrenar, nivel, seg, atar = { [qid] = true } } } (va en datos().ruta.md)
--   Md.Atar(paradas)              lo que se junta, después de vender (Ajustar.lua, al acomodar)
--   Md.EnMarcha(partes, ...)      lo que se ofrecería ahora (Ajustar.lua, en su tarea) ; Md.Poner(oferta) ; Md.PorSumar()
--   Md.Quitar(k)                  fuera de la ruta, y ya no se ofrece en ella
--   Md.Revisar()                  marca lo que ya se hizo (al cerrar al comerciante o al instructor, y al cambiar las bolsas)

local ADDON, M = ...
local L, N = M.L, M.N
local I, P, Cr, H = M.Indice, M.Plan, M.Cerrar, M.Hacer
local ruta, laMia, enMinutos = H._.ruta, H._.laMia, H._.enMinutos

local type, ipairs, pairs, next, rawget, format, concat, sort, max, min = type, ipairs, pairs, next, rawget, string.format, table.concat, table.sort, math.max, math.min

local Md = {}
M.Mandados = Md

Md.MAX = 240      -- segundos de camino de más: el que menos desvía queda a esto o menos, o no entra
Md.MIRAR = 2      -- lugares que se miden de verdad (los que menos desvían en línea recta)
Md.DICE = 60      -- segundos que la línea del recuadro dice que entró, con «Quitar»
Md.CALLA = 300    -- segundos: cada cuánto se renueva el «ya se dijo» de los otros avisos
Md.PRIMERO = -501 -- sus números de parada (los de Hacer.lua son -1 y -2; los de Dia40.lua, -401 en adelante)

local function ahora() return GetTime and GetTime() or 0 end
local function oro() return N.LeerNumero(GetMoney and GetMoney()) or 0 end
local function deInicio(cual, ...)
	local f = (rawget(_G, "AlfaInicio") or {})[cual]
	if type(f) == "function" then return f(...) end
end

---------------------------------------------------------------------------
-- Qué hace falta
---------------------------------------------------------------------------

-- Las cosas distintas que hay que juntar y aún no ocupan lugar -> { [objeto] = true } de esa misión
local function porJuntar(pm, vistas)
	local n = 0
	if pm.listo then return 0 end
	local Cp = N.Cliente
	local lleva = I.EnRegistro(pm.q.id) and Cp.ObjetivosMision and Cp.ObjetivosMision(pm.q.id) or nil
	for _, g in ipairs(pm.objetivos or {}) do
		local o = lleva and lleva[g.oi or 0]
		if g.t == "collect" and g.item and not vistas[g.item] and not (o and M.num(o.numFulfilled, 0) > 0) and M.Rinde.Faltan(g, lleva) > 0 then
			vistas[g.item] = true
			n = n + 1
		end
	end
	return n
end

local function hayQueVender()
	local B = rawget(_G, "AlfaBolsas")
	if type(B) ~= "table" or type(B.Venta) ~= "function" then return true end -- (sin Bolsas no se sabe: basta con que falte lugar)
	return M.num((B.Venta()), 0) > 0
end

local function nivelNuevo()
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if type(N.PorAprender) ~= "function" or not nivel then return nil end
	local n, costo, conocido = N.PorAprender(nivel)
	return conocido and M.num(n, 0) > 0 and oro() >= M.num(costo, 0) and nivel or nil
end

function Md.Falta(partes, no)
	no = no or {}
	local f = {}
	local libres, aviso = deInicio("Bolsas")
	if libres and not no.vender then
		local vistas, cosas = {}, 0
		for _, pm in ipairs(partes) do cosas = cosas + porJuntar(pm, vistas) end
		if libres - cosas <= aviso and hayQueVender() then f.vender, f.caben = true, max(0, libres - aviso) end
	end
	local peor, primer, urgente = deInicio("Desgaste")
	if peor and not no.reparar and peor <= primer then f.reparar, f.urgente = true, peor <= urgente end
	f.entrenar = not no.entrenar and nivelNuevo() or nil
	return (f.vender or f.reparar or f.entrenar) and f or nil
end

---------------------------------------------------------------------------
-- El que menos desvía
---------------------------------------------------------------------------

local function nombreDe(e)
	if e.entrenar then return L["Tu instructor"] end
	return e.vender and e.reparar and L["Vender y reparar"] or e.vender and L["Vender"] or L["Reparar"]
end

-- Las misiones que esperan a esta parada: con pelea urgente, todas; con las bolsas justas, desde donde se llenarían.
local function esperan(f, calc)
	local out, vistas, cosas = {}, {}, 0
	for _, i in ipairs(calc.orden) do
		local s = calc.paradas[i]
		if s.tipo == "O" and s.pm.q.id > 0 then
			for _, g in ipairs(s.metas or {}) do
				if g.t == "collect" and g.item and not vistas[g.item] then vistas[g.item], cosas = true, cosas + 1 end
			end
			if f.urgente or f.vender and (f.caben <= 0 or cosas > f.caben) then out[s.pm.q.id] = true end
		end
	end
	return out
end

local function atar(paradas, id, quienes)
	if not next(quienes) then return end
	local k
	for i, s in ipairs(paradas) do if s.pm.q.id == id then k = i end end
	for _, s in ipairs(k and paradas or {}) do
		if s.tipo == "O" and not s.fija and quienes[s.pm.q.id] then s.deps[#s.deps + 1] = k end
	end
end

-- Los Md.MIRAR lugares que menos alargan el camino, en línea recta: entre dos paradas, y antes de lo que los espera.
local function cercanos(tipo, calc, desde, espera, ceder)
	local puntos, tope = { desde }, nil
	for _, i in ipairs(calc.orden) do
		local s = calc.paradas[i]
		if not tope and s.tipo == "O" and espera[s.pm.q.id] then tope = #puntos end
		puntos[#puntos + 1] = s.inP
	end
	tope = tope or #puntos
	local out = {}
	for n, p in ipairs(M.CercaBuscar.Lugares(tipo, nil, desde, ceder) or {}) do
		local mejor
		for k = 1, tope do
			local a, b = puntos[k], puntos[k + 1]
			local x = I.Viaje(a, p) + (b and I.Viaje(p, b) - I.Viaje(a, b) or 0)
			if not mejor or x < mejor then mejor = x end
		end
		if mejor <= Md.MAX then out[#out + 1] = { p = p, x = mejor, n = n } end
		if n % 15 == 0 then ceder() end
	end
	sort(out, function(a, b)
		if a.x ~= b.x then return a.x < b.x end
		return a.n < b.n
	end)
	for k = #out, Md.MIRAR + 1, -1 do out[k] = nil end
	return out
end

local function parteDe(e, p)
	local quien = M.CercaBuscar.Nombre(p)
	local titulo, con, aqui
	if e.entrenar then titulo, con, aqui = L["Tu instructor"], L["Aprende lo nuevo con %s"], L["Aprende lo nuevo aquí"]
	elseif e.reparar then titulo, con, aqui = L["Vende y repara"], L["Vende y repara con %s"], L["Vende y repara aquí"]
	else titulo, con, aqui = L["Vende"], L["Vende con %s"], L["Vende aquí"] end
	local paso = H._.pasoNota(titulo, quien and format(con, quien) or aqui, p, nil, e.k)
	paso.mid = e.id
	paso.objetivos[1].pnj = p.id
	return H._.parteMandado(e.id, p, paso)
end

function Md.Meter(partes, desde, ceder, no, tope)
	local f = #partes > 0 and desde and Md.Falta(partes, no)
	if not f then return nil end
	local r = ruta()
	local n = 0
	for _, e in ipairs(laMia() and r.md or {}) do n = max(n, Md.PRIMERO - e.id + 1) end
	local function orden(op)
		local paradas = P.Paradas(partes, Cr.FINAS)
		for _, e in ipairs(op.md) do atar(paradas, e.id, e.atar) end
		local pasos, fin, calc = Cr.EnOrden(partes, desde, ceder, { paradas = paradas, costo = op.costo, cupo = M.Cupo(), quieto = true })
		return { pasos = pasos, fin = fin, calc = calc, completa = #calc.orden == #paradas }
	end
	-- Primero, lo de siempre sin ellas; los caminos se miden una sola vez, ya con los lugares que se van a comparar.
	local costo = Cr.MedirParadas(P.Paradas(partes, Cr.FINAS), desde, ceder)
	local md = {}
	local base = orden({ costo = costo, md = md })
	local pide, todas = {}, {}
	for _, pm in ipairs(partes) do todas[#todas + 1] = pm end
	for _, x in ipairs({ (f.vender or f.reparar) and { vender = f.vender, reparar = f.reparar } or false, f.entrenar and { entrenar = true, nivel = f.entrenar } or false }) do
		if x then
			x.id, x.k = Md.PRIMERO - n, "md" .. n
			n = n + 1
			x.atar = x.entrenar and {} or esperan(f, base.calc)
			x.partes = {}
			for _, c in ipairs(cercanos(x.entrenar and "class" or x.reparar and "repair" or "vendor", base.calc, desde, x.atar, ceder)) do
				local pm = parteDe(x, c.p)
				x.partes[#x.partes + 1], todas[#todas + 1] = pm, pm
			end
			if #x.partes > 0 then pide[#pide + 1] = x end
		end
	end
	if #pide == 0 then return nil end
	local medido
	costo, medido = Cr.MedirParadas(P.Paradas(todas, Cr.FINAS), desde, ceder)
	base = orden({ costo = costo, md = md })
	for _, x in ipairs(pide) do
		local mejor
		md[#md + 1] = x
		local suelta = x.atar
		-- (antes de lo que la espera; si así desvía de más, donde quede de paso)
		for vuelta = 1, next(suelta) and 2 or 1 do
			if vuelta == 2 then x.atar = {} end
			for _, pm in ipairs(x.partes) do
				partes[#partes + 1] = pm
				local con = orden({ costo = costo, md = md })
				partes[#partes] = nil
				local va = con.calc.camino - base.calc.camino
				if con.completa and va <= Md.MAX and (not tope or con.calc.segundos <= tope) and (not mejor or va < mejor.va) then mejor = { va = va, con = con, pm = pm } end
				ceder()
			end
			if mejor then break end
		end
		x.partes = nil
		if mejor then
			partes[#partes + 1] = mejor.pm
			x.seg = max(0, mejor.con.calc.segundos - base.calc.segundos)
			base = mejor.con
		else
			md[#md] = nil
		end
	end
	if #md == 0 then return nil end
	local dice = {}
	for i, e in ipairs(md) do dice[i] = format(L["%s: +%s"], nombreDe(e), enMinutos(e.seg)) end
	base.calc.sinMedir = not medido or nil
	return { pasos = base.pasos, fin = base.fin, calc = base.calc, segundos = base.calc.segundos, md = md, texto = concat(dice, " \194\183 ") }
end

---------------------------------------------------------------------------
-- En la ruta que ya va
---------------------------------------------------------------------------

local oferta   -- { md, partes }: lo que se ofrece ahora
local sumando  -- lo mismo, ya con tu clic: la mete la vuelta que sigue de Ajustar.lua
local pedida   -- por qué se pidió pensarla (no se pide dos veces por lo mismo)
local vistaEn = {} -- [k] = cuándo se empezó a decir que entró
local de       -- la ruta de la que habla todo lo de arriba

-- Otra ruta (o ninguna): lo de la que acabó no pasa a la que sigue. Cada una numera sus paradas desde «md0».
local function alDia()
	local r = ruta()
	if r ~= de then de, oferta, sumando, pedida, vistaEn = r, nil, nil, nil, {} end
	return r
end

-- Las que siguen por hacer.
local function pendientes()
	local a, r = laMia(), ruta()
	local out = {}
	for _, e in ipairs(a and r.md or {}) do
		for i, s in ipairs(a.pasos) do
			local est = s.objetivos[1].mandado == e.k and M.Guia.EstadoPaso(i)
			if est == "vivo" or est == "pendiente" then out[#out + 1] = e break end
		end
	end
	return out
end
Md.Pendientes = pendientes

-- 1.9.8: lo que ya va en la parada de la ciudad (Ciudad.lua), sin terminar -> { "vender", "reparar", "entrenar" }
local DE_CIUDAD = { vender = { "vender", "reparar" }, ["cd:clase"] = { "entrenar" } }
local function deCiudad()
	local a, out = laMia(), {}
	for i, s in ipairs(a and a.pasos or {}) do
		local est = M.Guia.EstadoPaso(i)
		for _, k in ipairs((est == "vivo" or est == "pendiente") and DE_CIUDAD[s.objetivos[1].mandado or ""] or {}) do out[#out + 1] = k end
	end
	return out
end

-- Lo que ya no se busca: lo que quitaste y lo que ya va.
local function yaNo()
	local r = ruta()
	local no = {}
	for k in pairs(r and r.mdNo or {}) do no[k] = true end
	for _, e in ipairs(pendientes()) do for _, k in ipairs({ "vender", "reparar", "entrenar" }) do if e[k] then no[k] = true end end end
	for _, e in ipairs(deCiudad()) do no[e] = true end
	return no
end

function Md.Atar(paradas)
	local r = alDia()
	for _, l in ipairs({ r and r.md or {}, sumando and sumando.md or {} }) do
		for _, e in ipairs(l) do atar(paradas, e.id, e.atar or {}) end
	end
end

function Md.PorSumar() alDia() return sumando and sumando.partes or {} end

local function vale() local r = alDia() r = laMia() and r return r and not r.oro and not r.dia40 and r or nil end

function Md.EnMarcha(partes, desde, ceder)
	if not vale() or sumando then return nil end
	local antes = {}
	for i, pm in ipairs(partes) do antes[i] = pm end
	local con = Md.Meter(antes, desde, ceder, yaNo())
	if not con then return nil end
	local suyas = {}
	for i = #partes + 1, #antes do suyas[#suyas + 1] = antes[i] end
	return { md = con.md, partes = suyas }
end

-- Lo que pensó Ajustar.lua -> true si cambió lo que se ofrece
function Md.Poner(o)
	local r = alDia()
	if sumando and r then
		r.md = r.md or {}
		for _, e in ipairs(sumando.md) do r.md[#r.md + 1], vistaEn[e.k], e.visto = e, nil, true end
		sumando = nil
	end
	local habia = oferta
	oferta = o
	return (habia or o) ~= nil
end

local function sumar(o)
	oferta, sumando = nil, o
	H.Sumar({ misiones = {} })
end

local function noDeEsta(e)
	local r = ruta()
	if not r then return end
	r.mdNo = r.mdNo or {}
	for _, k in ipairs({ "vender", "reparar", "entrenar" }) do if e[k] then r.mdNo[k] = true end end
end

function Md.Quitar(k)
	local r = ruta()
	local g = laMia() and M.Personaje().especiales.hacer
	if not g then return false end
	local pasos, quedan = {}, {}
	for _, s in ipairs(g.steps) do
		if not (s.objetivos and s.objetivos[1].mandado == k) then pasos[#pasos + 1] = s end
	end
	for _, e in ipairs(r.md or {}) do if e.k == k then noDeEsta(e) else quedan[#quedan + 1] = e end end
	r.md = quedan
	if #pasos == 0 then return H.Terminar(false, true) end
	M.Guias.Instalar(M.Guias.Def(H._.ID, H._.nombre(), pasos, { zone = g.zone }))
	M.Vuelta.Repintar()
	H._.emitir()
	return true
end

-- Los otros avisos de lo mismo: ya lo dice la ruta.
local VOZ = { vender = "bolsasLlenas", reparar = "reparar" }
local function callar(l)
	for _, e in ipairs(l) do
		for k, voz in pairs(VOZ) do if e[k] then N.Anotar(voz) end end
		if e.entrenar then N.Anotar("entrenador:" .. tostring(e.nivel)) end
	end
end

-- que: { comercio = true, repara = bool } o { instructor = true }: con quién acabas de estar; sin él, lo que ya no hace falta.
function Md.Revisar(que)
	local r = vale()
	if not r then oferta, sumando, pedida = nil, nil, nil return end
	que = que or {}
	local van = pendientes()
	callar(van)
	for _, k in ipairs(deCiudad()) do callar({ { [k] = true, nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil) } }) end
	local f = Md.Falta({}, r.mdNo) or {}
	local hechas
	for _, e in ipairs(van) do
		local si
		if e.entrenar then si = que.instructor or not f.entrenar
		else
			local vendi = not e.vender or que.comercio or not hayQueVender()
			local repare = not e.reparar or que.repara or not f.reparar
			si = vendi and repare
		end
		if si then hechas = hechas or {} hechas[e.k] = true end
	end
	if hechas then
		H._.marcar(laMia(), hechas)
		M.Personaje().mandadosHechos = true
	end
	-- ¿Hace falta algo que no va? Lo piensa Ajustar.lua en el fondo, una vez por cada cosa que cambia.
	local no = yaNo()
	f = Md.Falta({}, no)
	local firma = f and concat({ f.vender and "v" or "", f.reparar and "r" or "", f.urgente and "u" or "", tostring(f.entrenar) }, ",") or nil
	if firma and firma ~= pedida then H.Ajustar() end
	if que.comercio or que.instructor then oferta = nil end
	pedida = firma
end
local function pronto() if ruta() then N.UnaSiNo("rutas.mandados", 1, function() Md.Revisar() end, { fueraDeCombate = true }) end end

local repara, instructor = false, false
N.Evento("MERCHANT_SHOW", function() repara = N.SiJuego(rawget(_G, "CanMerchantRepair")) and true or false end)
N.Evento("MERCHANT_CLOSED", function()
	local que = { comercio = true, repara = repara }
	repara = false
	Md.Revisar(que)
end)
-- 1.9.9: el de montar y el de armas abren la misma ventana y no te enseñan lo de tu clase: con ellos la parada sigue
-- pendiente. Sin saber con quién hablaste, cuenta. (La misma lista que la parada de la ciudad: Ciudad.lua)
local function esDeTuClase(id)
	if not id then return true end
	for _, x in ipairs(M.CercaBuscar.DeTuClase()) do if x == id then return true end end
	return false
end
N.Evento("TRAINER_SHOW", function() instructor = not N.SiJuego(rawget(_G, "IsTradeskillTrainer")) and esDeTuClase(M.Dia40.ConQuien()) end)
N.Evento("TRAINER_CLOSED", function()
	if instructor then Md.Revisar({ instructor = true }) end
	instructor = false
end)
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "UPDATE_INVENTORY_DURABILITY", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }) do N.Evento(ev, pronto) end
N.Cada("rutas.mandados.callar", Md.CALLA, function() if vale() then callar(pendientes()) end end)

-- La línea del recuadro.
M.Lineas.Fuente("vender", function()
	local r = vale()
	if not r then return nil end
	for _, e in ipairs(r.md or {}) do
		if not e.visto then
			vistaEn[e.k] = vistaEn[e.k] or ahora()
			local sigue = false
			for _, x in ipairs(pendientes()) do sigue = sigue or x == e end
			if not sigue or ahora() - vistaEn[e.k] > Md.DICE then e.visto = true
			else
				return { tono = "exito", icono = "ic-comercio", clave = "vender:va:" .. e.k .. ":" .. tostring(r.prometido and r.prometido.t),
					titulo = format(L["%s va en tu ruta: +%s"], nombreDe(e), enMinutos(e.seg)),
					uno = { L["Quitar"], function() Md.Quitar(e.k) end },
					alfaRegla = true, -- (cerrarla es «ya lo vi»: no calla las que sigan)
					cerrar = function() e.visto = true M.Vuelta.Repintar() end }
			end
		end
	end
	local o = oferta
	if not o then return nil end
	local seg, son = 0, {}
	for i, e in ipairs(o.md) do seg, son[i] = seg + e.seg, nombreDe(e) end
	return { tono = "aviso", icono = "ic-comercio", clave = "vender:" .. o.md[1].k, titulo = format(L["%s de paso: +%s"], concat(son, ", "), enMinutos(seg)),
		alVerse = function() callar(o.md) end, -- (si no llega a salir, los otros avisos sí lo dicen)
		uno = { L["Sumar"], function() sumar(o) end },
		cerrar = function() for _, e in ipairs(o.md) do noDeEsta(e) end oferta = nil M.Vuelta.Repintar() end }
end)

if N.PorProbar then
	N.PorProbar({ id = "rutas.mandados", modulo = "rutas", orden = 14, solo = true, version = "1.9.5", titulo = L["Vender o reparar de paso"],
		paso = L["Empieza una ruta con las bolsas casi llenas: la parada para vender entra sola y se marca al terminar."],
		hecho = function() if M.Personaje().mandadosHechos then return "si", L["La parada se marcó sola."] end end })
end

-- (para el banco)
function Md.Olvidar() de, oferta, sumando, pedida, vistaEn = nil, nil, nil, nil, {} end
function Md.Oferta() alDia() return oferta end
