-- Alfa - Rutas: «¿De dónde sale?» de lo que una misión te pide juntar
-- (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.9 (R21)
--
-- En el clic derecho de una meta de juntar, las opciones para conseguirlo, como
-- las de Recolección (AlfaRecoleccion.Opciones: un nodo cerca de ti y el lugar
-- recomendado), más los tres que más lo sueltan (con su %) y el comerciante que
-- lo vende. Todo de los datos propios (AlfaDatos: AD.Fuentes, AD.Lugares,
-- AD.Info) y de lo que Alfa aprendió de tus botines; nada de webs.
--
--   DeDonde.Opciones(item) -> { { clave, icono, titulo, texto, ir = fn }, ... }
--   DeDonde.Menu(dueno, item) -> bool    el menú colgado de `dueno` (una sola opción: directo)
-- 1.7.0 (E12): la línea del rastreador bajo una meta de juntar, «Lo suelta X · aprox. 82 %»:
--   DeDonde.ObjetoDeMeta(g) -> item | nil   lo que pide juntar esa meta (juntar, o el objeto de una «hacer»)
--   DeDonde.Linea(item) -> texto | nil       quién lo suelta (tu continente primero, luego el %) y su %:
--                                            «aprox.» (de las bases) o «en lo que viste» (tus cuerpos, con
--                                            AD.BOTIN_SEGURO o más). Se guarda CADA_LINEA s; en combate no se
--                                            calcula nada nuevo (sale lo de antes)
--   DeDonde.LineaMeta(g) -> texto | nil

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local Dd = {}
M.DeDonde = Dd

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local floor, format, sort = math.floor, string.format, table.sort

Dd.PNJ = 3 -- cuántos de los que lo sueltan

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function distanciaTexto(yd)
	local V = N.Viaje
	if V and V.Distancia then
		local ok, s = pcall(V.Distancia, yd)
		if ok and type(s) == "string" then return s end
	end
	return floor(yd + 0.5) .. " yd"
end

-- El lugar de `ref` más cercano a ti: lugar, yardas (nil: otro continente) | nil
local function cercano(AD, ref, aqui)
	local mejor, md, lejos
	for _, l in ipairs(AD.Lugares(ref) or {}) do
		-- (1.5.5: las yardas de verdad; antes los segundos de M.LineaRecta × 7)
		local d = aqui and M.Yardas(aqui, l) or nil
		if d then
			if not md or d < md then mejor, md = l, d end
		elseif not mejor and not lejos then
			lejos = l
		end
	end
	if mejor then return mejor, md end
	return lejos, nil
end

local function llevar(l, nombre, etiqueta)
	local V = N.Viaje
	if not (l and l.map and V and type(V.Destino) == "function") then return false end
	local ok, t = pcall(V.Destino, l.map, l.x, l.y, nombre)
	if not (ok and t) then return false end
	if type(V.Empezar) == "function" then pcall(V.Empezar, t, nombre, etiqueta) end
	M.Empezar()
	return true
end

local function lineaLugar(l, yd)
	local partes = {}
	local z = l and M.Zona(l.map)
	if z then partes[#partes + 1] = z end
	partes[#partes + 1] = yd and distanciaTexto(yd) or L["otro continente"]
	return table.concat(partes, " · ")
end

-- Quién lo suelta: { ref, pct, lugar, yd, lo, hi, objeto } ordenados (tu continente primero, luego el %).
local function soltadores(AD, item, aqui)
	local f = AD.Fuentes and AD.Fuentes(item)
	if not f then return {} end
	local out = {}
	for _, p in ipairs(f.pnj or {}) do
		local l, yd = cercano(AD, p.id, aqui)
		if l then
			local info = AD.Info and AD.Info(p.id)
			out[#out + 1] = { ref = p.id, pct = tonumber(p.pct) or 0, lugar = l, yd = yd,
				lo = info and info.nivelMin, hi = info and info.nivelMax }
		end
	end
	for _, o in ipairs(f.obj or {}) do
		local l, yd = cercano(AD, -o.id, aqui)
		if l then out[#out + 1] = { ref = -o.id, pct = tonumber(o.pct) or 0, lugar = l, yd = yd, objeto = true } end
	end
	sort(out, function(a, b)
		local ca, cb = a.yd and 0 or 1, b.yd and 0 or 1
		if ca ~= cb then return ca < cb end
		if a.pct ~= b.pct then return a.pct > b.pct end
		if a.yd and b.yd and a.yd ~= b.yd then return a.yd < b.yd end
		return a.ref < b.ref
	end)
	return out
end

local function pctTexto(p)
	if p >= 99.5 then return L["siempre"] end
	if p < 1 then return L["menos del 1 %"] end
	return format(L["%d %% de las veces"], floor(p + 0.5))
end

function Dd.Opciones(item)
	item = tonumber(item)
	if not item then return {} end
	local out = {}
	local nombre = M.NombreObjeto(item)
	-- 1. Recolección (minas y hierbas): sus mismas opciones.
	local R = rawget(_G, "AlfaRecoleccion")
	if type(R) == "table" and type(R.GruposDe) == "function" and type(R.Opciones) == "function" then
		local okG, g = pcall(R.GruposDe, item)
		if okG and type(g) == "table" and #g > 0 then
			local okO, ops = pcall(R.Opciones, item)
			for i, o in ipairs(okO and type(ops) == "table" and ops or {}) do
				if i > 2 then break end
				out[#out + 1] = { clave = "nodo-" .. i, icono = o.icono or "ic-recoleccion", titulo = o.titulo, texto = o.texto,
					ir = function() if type(R.Llevar) == "function" then return R.Llevar(item, { zona = o.zona }) end end }
			end
		end
	end
	local AD = M.Datos()
	local aqui = M.Aqui()
	-- 2. Los que más lo sueltan.
	if AD then
		local n = 0
		for _, s in ipairs(soltadores(AD, item, aqui)) do
			if n >= Dd.PNJ then break end
			n = n + 1
			local quien = AD.Nombre and AD.Nombre(s.objeto and "objeto_mundo" or "pnj", s.ref < 0 and -s.ref or s.ref)
			local titulo
			if s.objeto then
				titulo = quien and format(L["Sale de %s"], quien) or L["Sale de un objeto del mundo"]
			elseif quien then
				titulo = format(L["Lo suelta %s"], quien)
			elseif s.lo and s.lo > 0 then
				local rango = (s.hi and s.hi > s.lo) and (s.lo .. "–" .. s.hi) or tostring(s.lo)
				titulo = format(L["Lo suelta un enemigo de nivel %s"], rango)
			else
				titulo = L["Lo suelta un enemigo"]
			end
			local etiqueta = quien or nombre
			out[#out + 1] = { clave = "suelta-" .. n, icono = s.objeto and "ic-bolsas" or "ic-raros", titulo = titulo,
				texto = pctTexto(s.pct) .. " · " .. lineaLugar(s.lugar, s.yd),
				ir = function() return llevar(s.lugar, etiqueta, L["¿De dónde sale?"]) end }
		end
	end
	-- 3. El comerciante que lo vende (lo que Comercio vio o los datos propios).
	local Cs = M.Conseguir
	if Cs and Cs.PrecioComerciante then
		local okP, c, quien, pos = pcall(Cs.PrecioComerciante, item)
		if okP and type(c) == "number" then
			local texto = format(L["≈ %s c/u"], N.DineroTexto and N.DineroTexto(c, true) or tostring(c))
			out[#out + 1] = { clave = "vende", icono = "ic-oro", titulo = quien and format(L["Lo vende %s"], quien) or L["Lo venden los comerciantes"],
				texto = texto, ir = function()
					if pos and pos.mapa then return llevar({ map = pos.mapa, x = pos.x, y = pos.y }, quien or nombre, L["¿De dónde sale?"]) end
					-- (sin saber cuál: el vendedor más cercano, con Buscar cerca)
					return M.Cerca and M.Cerca.Ir and M.Cerca.Ir("vendor") or false
				end }

		end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.7.0 (E12): el % en el rastreador
---------------------------------------------------------------------------
Dd.CADA_LINEA = 30
Dd.CANDIDATOS = 8 -- de los que más lo sueltan, cuántos se miden (sus lugares) para la línea
local lineas = {} -- item -> { t, texto | false }

local OBJETO = 2 -- (AD.Mision: objetivos de 3 en 3: tipo, id, cuántos; 2 = juntar)
-- Lo que pide juntar una meta (lo que aún te falta) -> objeto, cuál de las cosas que pide la misión es | nil
function Dd.ObjetoDeMeta(g)
	if type(g) ~= "table" then return nil end
	local item = tonumber(g.item)
	if item and (g.t == "collect" or g.t == "loot") then return item end
	if g.t ~= "complete" or not tonumber(g.quest) then return nil end
	local m = M.MisionPropia(g.quest)
	local o = m and m.objetivos
	if type(o) ~= "table" then return nil end
	-- (el orden de los objetivos de los datos es el del juego: matar/usar primero, luego juntar)
	local partes = type(g.partes) == "table" and g.partes or (tonumber(g.parte) and { tonumber(g.parte) }) or nil
	local quiere
	if partes then
		quiere = {}
		for _, k in ipairs(partes) do quiere[tonumber(k) or 0] = true end
	end
	local k = 0
	local lleva = type(g.lineas) == "table" and g.lineas or {}
	for j = 1, #o - 2, 3 do
		k = k + 1
		if o[j] == OBJETO and (not quiere or quiere[k]) and not (lleva[k] and lleva[k].hecho) then return tonumber(o[j + 1]), k end
	end
	return nil
end

local function pctLinea(p, visto, hermandad)
	if p >= 99.5 then return L["siempre"] end
	if p < 1 then return L["menos del 1 %"] end
	if visto then return format(hermandad and L["%d %% en lo que vio tu hermandad"] or L["%d %% en lo que viste"], floor(p + 0.5)) end
	return format(L["aprox. %d %%"], floor(p + 0.5))
end

-- El % de `item` en `npc` con lo que viste (solo si el paquete del botín ya está cargado: aquí no se carga).
local function pctVisto(AD, npc, item)
	if not (AD.BotinListo and AD.BotinListo() and AD.SueltaConLoVisto and AD.PctBotin) then return nil end
	local ok, r = pcall(AD.SueltaConLoVisto, npc)
	if not (ok and type(r) == "table") then return nil end
	for _, o in ipairs(r.objetos or {}) do
		if o.id == item then
			local v = o.visto
			if v and (v.k or 0) >= (AD.BOTIN_SEGURO or 10) then return AD.PctBotin(o), (v.lobos or 0) > 0 end
			return nil
		end
	end
	return nil
end

local function calcularLinea(item)
	local AD = M.Datos()
	if not (AD and AD.Fuentes) then return nil end
	local f = AD.Fuentes(item)
	if not f then return nil end
	-- Los que más lo sueltan (los CANDIDATOS de más %), y de ellos el de tu continente primero.
	local cand = {}
	for _, x in ipairs(f.pnj or {}) do cand[#cand + 1] = { ref = x.id, pct = tonumber(x.pct) or 0 } end
	for _, x in ipairs(f.obj or {}) do cand[#cand + 1] = { ref = -x.id, pct = tonumber(x.pct) or 0, objeto = true } end
	if #cand == 0 then return nil end
	sort(cand, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end return a.ref < b.ref end)
	local aqui = M.Aqui()
	local mejor
	for i = 1, math.min(#cand, Dd.CANDIDATOS) do
		local c = cand[i]
		local l, yd = cercano(AD, c.ref, aqui)
		if l and yd then mejor = c break end
		if l and not mejor then mejor = c end
	end
	mejor = mejor or cand[1]
	local id = mejor.ref < 0 and -mejor.ref or mejor.ref
	local quien = AD.Nombre and AD.Nombre(mejor.objeto and "objeto_mundo" or "pnj", id)
	if N.Secreto and N.Secreto(quien) then quien = nil end
	local titulo
	if mejor.objeto then
		titulo = quien and format(L["Sale de %s"], quien) or L["Sale de un objeto del mundo"]
	elseif quien then
		titulo = format(L["Lo suelta %s"], quien)
	else
		local info = AD.Info and AD.Info(id)
		local lo, hi = info and info.nivelMin, info and info.nivelMax
		if lo and lo > 0 then
			titulo = format(L["Lo suelta un enemigo de nivel %s"], (hi and hi > lo) and (lo .. "–" .. hi) or tostring(lo))
		else
			titulo = L["Lo suelta un enemigo"]
		end
	end
	local visto, hermandad
	if not mejor.objeto then visto, hermandad = pctVisto(AD, id, item) end
	return titulo .. " · " .. pctLinea(visto or mejor.pct, visto ~= nil, hermandad)
end

function Dd.Linea(item)
	item = tonumber(item)
	if not item then return nil end
	local ahora = GetTime and GetTime() or 0
	local c = lineas[item]
	if c and ahora - c.t < Dd.CADA_LINEA then return c.texto or nil end
	-- En combate no se calcula nada nuevo (ni se cargan datos): sale lo de antes.
	if enCombate() then return c and c.texto or nil end
	local ok, texto = pcall(calcularLinea, item)
	texto = ok and texto or nil
	lineas[item] = { t = ahora, texto = texto or false }
	return texto
end

-- -> texto | nil, bajo cuál de las cosas que pide va
function Dd.LineaMeta(g)
	local item, k = Dd.ObjetoDeMeta(g)
	return item and Dd.Linea(item) or nil, k
end

-- (para el banco)
function Dd.Olvidar() lineas = {} end

function Dd.Menu(dueno, item)
	if enCombate() then
		M.TrasPelea(L["¿De dónde sale?"], "deDonde", function() Dd.Menu(nil, item) end)
		return false
	end
	local ops = Dd.Opciones(item)
	if #ops == 0 then
		M.Aviso(L["¿De dónde sale?"], L["Aún no sé de dónde sale: en cuanto lo veas caer o en una tienda, lo aprendo."], { icono = "ic-info" })
		return false
	end
	if #ops == 1 and ops[1].ir then return ops[1].ir() and true or false end
	local items = {}
	for i, o in ipairs(ops) do
		items[#items + 1] = { valor = i, icono = o.icono, texto = o.titulo .. ": " .. o.texto }
	end
	if not (K and K.Menu and dueno) then
		-- Sin dónde colgarlo: la primera opción que lleva a algún lado.
		for _, o in ipairs(ops) do if o.ir then return o.ir() and true or false end end
		return false
	end
	K.Menu(dueno, items, nil, function(i)
		local o = ops[i]
		if o and o.ir then o.ir() end
	end, 420)
	return true
end
