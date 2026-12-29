-- Alfa - Rutas: destrabar un oficio que llegó a su tope (1.9.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Con la Minería en 150 de 150 cada veta que sacas ya no da puntos, y el mitril pide 175: hasta aprender el rango que
-- sigue no hay nada que hacer. «Mis oficios» lo decía a medias («Llegaste al tope») y su botón abría la guía. Ahora dice
-- qué falta y «Llévame» va directo: al instructor que sí enseña ese rango, a quien vende su libro o a quien da su misión.
--
-- Quién lo enseña sale de la guía del oficio (Oficios.lua, ctx.trenes), que se arma en una tarea repartida: mientras tanto
-- se ve lo que ya se sabe y al terminar avisa (ALFA_OFICIO_TOPE) para pintar otra vez. Al abrir la página no calcula nada.
-- Lo que cobra el instructor por el rango no está en los datos: no se dice.
--
--   Ds.Estado(linea, rank, tope) -> { linea, texto, puede (tienes el nivel), ir (fn | nil) } | nil (no está en su tope)
--       con los datos sin leer, los pide y da lo que hay: texto = nil
--   AlfaRuta.Destrabar -> Ds.Estado

local ADDON, M = ...
local L, N = M.L, M.N
local ipairs, pairs, next, format = ipairs, pairs, next, string.format

local Ds = {}
M.Destrabar = Ds

local MINERIA, MITRIL = 186, 175 -- (el mitril: Alfa_Recoleccion/BaseIndice.lua)
local RANGO = 75 -- lo que sube el tope con cada rango

local sabidos = {}  -- "linea:tope" -> { t, tren, qid, da, fin } | false (no se pudo saber)
local pedidos = {}  -- lo que falta averiguar: "linea:tope" -> { linea, rank, tope }

-- El rango que sigue, con quién: en una tarea (Of.Ctx arma la guía del oficio).
local function averiguar(p, ceder)
	local Of = M.OficiosGuia
	local ctx = Of.Ctx(p.linea, ceder)
	if not ctx or not ctx.datosOk then return nil end
	ceder(true)
	local t = M.Asistente.TopeOficio(p.linea, p.rank, p.tope, ctx)
	if not t then return nil end
	local s = { t = t, tren = ctx.trenes[t.rango] }
	if t.como == "mision" then
		local tren = s.tren
		local q = tren and tren.mision and { id = tren.quest, inicio = { tren.npc }, fin = { tren.fin } }
			or Of.MisionRango(ctx.Dt, p.linea, p.tope, ctx)
		if q then s.qid, s.da, s.fin = q.id, q.inicio and q.inicio[1], q.fin and q.fin[1] end
	end
	return s
end

local function pensar()
	local T = M.Tareas
	if T.Corriendo("destrabar") or not next(pedidos) then return end
	if InCombatLockdown and InCombatLockdown() then N.FueraDeCombate("rutas.destrabar", pensar) return end
	local hechos, van = {}, {}
	for clave, p in pairs(pedidos) do van[#van + 1] = { clave, p } end
	T.Lanzar("destrabar", function(ceder)
		for _, x in ipairs(van) do
			hechos[x[1]] = averiguar(x[2], ceder) or false
			ceder(true)
		end
		return true
	end, function(_, err)
		if err then N.Error(err) end
		for _, x in ipairs(van) do sabidos[x[1]], pedidos[x[1]] = hechos[x[1]] or false, nil end
		N.Emitir("ALFA_OFICIO_TOPE")
	end)
end

-- Los PNJ a los que ir, según cómo se aprende.
local function quienes(s)
	local t = s.t
	if t.como == "mision" then
		if not s.qid then return nil end
		if N.Cliente.EnMision(s.qid) then return N.Cliente.ListaParaEntregar(s.qid) and s.fin and { s.fin } or nil end
		return s.da and { s.da } or nil
	end
	if t.como == "libro" then
		local l = {}
		for _, c in ipairs(s.tren and s.tren.candidates or {}) do l[#l + 1] = c.npc end
		return l[1] and l or nil
	end
	return nil
end

local function llevar(s)
	local t = s.t
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(t.nombre, "destrabar", function() llevar(s) end, "llevo")
		return false
	end
	local dentro = t.como == "mazmorra" and s.tren and s.tren.dentro
	if dentro then return M.Viaje.Ir({ map = dentro.map, x = dentro.x, y = dentro.y, nombre = M.Zona(dentro.map) }) end
	local lista = quienes(s)
	local p
	M.Tareas.Lanzar("destrabar:ir", function(ceder)
		if lista then p = M.CercaBuscar.Find(lista, nil, nil, ceder)
		else p = M.CercaBuscar.Find("trainer", t.linea, nil, ceder, t.rango) end
		return true
	end, function(_, err)
		if err then N.Error(err) end
		if p then return M.CercaBuscar.IrA(p, format(L["Rango %s"], t.nombre)) end
		M.Aviso(L["Llévame a…"], L["No sé dónde está quien te lo enseña. Abre la guía del oficio."], { icono = "ic-aviso", tono = "aviso" })
	end)
	return true
end

local function texto(s, linea)
	local t = s.t
	local partes = { M.Asistente.TextoTope(t) }
	-- (los nombres, cada vez: el juego los trae cuando puede; mientras falte uno, no se dice)
	local pide = s.qid and M.OficiosGuia.LoQuePide({ Dt = rawget(_G, "AlfaDatos"), names = {} }, s.qid)
	if pide and not pide:find("#%d") then partes[2] = format(L["Pide: %s."], pide) end
	-- (de 75 a 150 todavía no alcanza)
	if linea == MINERIA and t.tope < MITRIL and t.tope + RANGO >= MITRIL then partes[#partes + 1] = format(L["Te abre el mitril, que pide %d."], MITRIL) end
	return table.concat(partes, " ")
end

function Ds.Estado(linea, rank, tope)
	if not (rank and tope) or rank < tope or tope >= 300 then return nil end
	local t = M.Asistente.TopeSinDatos(linea, rank, tope)
	if not t then return nil end
	-- (te falta nivel: con eso basta, no hay a quién ir todavía)
	if t.como == "nivel" then return { linea = linea, texto = texto({ t = t }, linea), puede = false } end
	local clave = linea .. ":" .. tope
	local s = sabidos[clave]
	if s == nil then
		pedidos[clave] = { linea = linea, rank = rank, tope = tope }
		N.Una("rutas.destrabar", 0.1, pensar)
	end
	if not s then return { linea = linea, puede = true } end
	local hayQuien = s.t.como == "instructor" and s.tren or s.t.como == "mazmorra" or quienes(s)
	return { linea = linea, texto = texto(s, linea), puede = true, ir = hayQuien and function() return llevar(s) end or nil }
end

-- (para el banco)
function Ds.Olvidar() sabidos, pedidos = {}, {} end

AlfaRuta = AlfaRuta or {}
AlfaRuta.Destrabar = Ds.Estado
