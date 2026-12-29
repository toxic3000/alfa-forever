-- Alfa - Enciclopedia: lo que sueltan los enemigos de una zona (1.7.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «drop de ítems de los enemigos por zonas». Antes había que abrir criatura por criatura.
-- Junta el botín de todos los enemigos de una zona o mazmorra (AlfaDatos.EnemigosDeZona y SueltaConLoVisto:
-- las bases y lo que viste tú) al revés: por objeto, con la criatura que más te conviene cazar. Se arma por
-- pedazos en la cola de la Enciclopedia (M.Tarea), al pedirla, y se guardan las últimas.
--
-- Una zona es un uiMapID; una mazmorra o banda, "m<número de mapa>"; "aqui", donde estás (se resuelve al usarla).
--
--   Z.Ref(ref) -> uiMapID | "m36" | nil     Z.Aqui() -> ref | nil
--   Z.Nombre(ref) -> «Los Baldíos»          Z.Opciones() -> las del filtro «Zona»
--   Z.Listo(ref) -> registro | nil          Z.Preparar(ref, fn)
--     registro = { ref, enemigos = { { id, n, visto, deja }, ... }, total,
--                  objetos = { [id] = { id, pct, npc, n, de, mision } } }
--       npc = la que conviene: su % por cuántas hay (hasta CERCA), y menos si es muy fuerte para ti;
--       pct = el de esa criatura; n = en cuántos puntos está; de = cuántas criaturas distintas lo sueltan
--   Z.Deja(o) -> cobre que deja en promedio cada muerte (% × lo que vale)
--   Z.Rinde(o) -> lo mismo, pesado por cuántas hay y si la puedes cazar: con eso se ordena
--   Z.Ordenados(registro, tope) -> { o, ... } de lo que más deja a lo que menos

local _, M = ...
local N, L = M.N, M.L
local Z = {}
M.BotinZona = Z

local type, tonumber, ipairs, pairs, pcall, rawget, format = type, tonumber, ipairs, pairs, pcall, rawget, string.format
local min, sort = math.min, table.sort

Z.CERCA = 5    -- con cinco puntos o más ya hay de sobra para cazar
Z.DURA = 600   -- segundos que vale lo armado (lo que vas viendo lo cambia poco a poco)
local GUARDA = 3

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function reloj() return GetTime and GetTime() or 0 end

---------------------------------------------------------------------------
-- Dónde
---------------------------------------------------------------------------
local function hay(ref)
	local D = AD()
	return D and D.EnemigosDeZona and D.EnemigosDeZona(ref) ~= nil
end

function Z.Aqui()
	local f = rawget(_G, "IsInInstance")
	local okI, dentro, clase = pcall(f or function() end)
	if okI and not N.Secreto(dentro) and dentro then
		if clase ~= "party" and clase ~= "raid" then return nil end
		local okG, mapa = pcall(function() return (select(8, GetInstanceInfo())) end)
		if okG and not N.Secreto(mapa) and type(mapa) == "number" then return "m" .. mapa end
		return nil
	end
	local p = M.Aqui()
	local mapa = p and p.map
	local D = AD()
	if not (D and D.BotinListo and D.BotinListo()) then return mapa end -- (aún no se sabe: Z.Preparar vuelve a preguntar)
	-- (una cueva o una ciudad con su mapa propio: la zona que la contiene)
	local C = rawget(_G, "C_Map")
	for _ = 1, 4 do
		if not mapa or hay(mapa) then break end
		local ok, info = pcall(C and C.GetMapInfo or function() end, mapa)
		local padre = ok and type(info) == "table" and tonumber(info.parentMapID) or nil
		if not padre or padre == 0 or padre == mapa then break end
		if not M.NivelesZona(padre) and not hay(padre) then break end
		mapa = padre
	end
	return mapa
end

function Z.Ref(ref)
	if ref == "aqui" then return Z.Aqui() end
	return (type(ref) == "number" or (type(ref) == "string" and ref:match("^m%d+$"))) and ref or nil
end

function Z.Nombre(ref)
	if type(ref) == "number" then return M.Zona(ref) end
	local m = type(ref) == "string" and tonumber(ref:match("^m(%d+)$")) or nil
	return m and M.Nombre("instance", m) or nil
end

local function niveles(lo, hi)
	if not lo then return nil end
	return (hi and hi ~= lo) and format("%d-%d", lo, hi) or tostring(lo)
end

-- Las zonas y las mazmorras que tienen enemigos, por nivel. Carga el paquete del botín (nunca en combate).
function Z.Opciones()
	local out = { { valor = false, texto = L["Toda zona"] }, { valor = "aqui", texto = L["Donde estoy"] } }
	local D = AD()
	if not (D and D.CargarBotin and D.ZonasConEnemigos) then return out end
	pcall(D.CargarBotin)
	local zs, ms = D.ZonasConEnemigos()
	local mio = M.MiNivel() or 0
	local C = M.DatosListos()
	local function sumar(lista, refDe, nivelDe)
		local t = {}
		for _, id in ipairs(lista) do
			local ref = refDe(id)
			local nombre = Z.Nombre(ref)
			if nombre then
				local lo, hi = nivelDe(id)
				local nv = niveles(lo, hi)
				t[#t + 1] = { valor = ref, texto = nv and (nombre .. "  " .. nv) or nombre, lo = lo or 99, nombre = nombre,
					tuya = lo ~= nil and lo <= mio and mio <= (hi or lo) }
			end
		end
		sort(t, function(a, b)
			if a.lo ~= b.lo then return a.lo < b.lo end
			return a.nombre < b.nombre
		end)
		-- Primero las de tu nivel: son setenta y casi siempre buscas una de esas.
		for _, deTuyas in ipairs({ true, false }) do
			local primera = true
			for _, o in ipairs(t) do
				if o.tuya == deTuyas then
					if primera then out[#out + 1] = { separador = true } primera = false end
					out[#out + 1] = o
				end
			end
		end
	end
	sumar(zs, function(id) return id end, M.NivelesZona)
	-- 1.7.9: las bandas primero; las de Forever salen aunque Alfa aún no haya visto qué sueltan.
	local bandas, resto, ya = {}, {}, {}
	local function repartir(id)
		if ya[id] then return end
		ya[id] = true
		local i = C and C.Instance and C.Instance(id)
		local l = i and i.kind == "raid" and bandas or resto
		l[#l + 1] = id
	end
	for _, id in ipairs(ms) do repartir(id) end
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) == "table" and Mz.Bandas and Mz.DeForever then
		for _, id in ipairs({ 2981, 3052 }) do if Mz.DeForever(id) then repartir(id) end end
		for id in pairs(Mz.Bandas()) do repartir(id) end
	end
	local function nivelDe(id)
		local i = C and C.Instance and C.Instance(id)
		local lv = i and i.levels
		if lv then return lv[1], lv[#lv] end
	end
	local function refDe(id) return "m" .. id end
	sumar(bandas, refDe, nivelDe)
	sumar(resto, refDe, nivelDe)
	return out
end

---------------------------------------------------------------------------
-- El botín de la zona
---------------------------------------------------------------------------
local armadas, orden = {}, {} -- ref -> registro; las últimas GUARDA

function Z.Olvidar()
	armadas, orden = {}, {}
	if M.BotinJefe then M.BotinJefe.Olvidar() end
end
-- 1.7.9: en una banda o mazmorra, también los cofres de sus jefes y lo que cayó en tus bandas (BotinJefe.lua).
local function sumarJefes(r)
	for id, o in pairs(M.BotinJefe.Extra(r.ref)) do
		local x = r.objetos[id]
		if not x then r.total = r.total + 1 end
		if not x or (x.visto and o.pct >= x.pct) then r.objetos[id] = o end
	end
end
-- Algo nuevo cayó ahí: la lista armada lo suma sin volver a armarse.
function Z.SumarVisto(ref) if armadas[ref] then sumarJefes(armadas[ref]) end end
-- Lo de hace rato se vuelve a juntar al abrir la ventana, no con la lista a la vista (sus filas se quedarían mudas).
function Z.Vencer()
	for _, r in pairs(armadas) do if reloj() - r.t > Z.DURA then return Z.Olvidar() end end
end

function Z.Listo(ref)
	ref = Z.Ref(ref)
	return ref and armadas[ref] or nil
end

local function guardar(ref, r)
	if not armadas[ref] then
		orden[#orden + 1] = ref
		if #orden > GUARDA then armadas[table.remove(orden, 1)] = nil end
	end
	armadas[ref] = r
end

-- Una criatura más: sus objetos, cada uno con la que más conviene.
local function sumar(r, e, D)
	local suelta = D.SueltaConLoVisto(e.id)
	if not suelta then return end
	local pm = D.PorMuerte and D.PorMuerte(e.id)
	e.deja = pm and pm.total or 0
	local facil = not (D.Alto and D.Alto(e.id)) and 1 or 0.25
	local cerca = min(e.n, Z.CERCA) / Z.CERCA * facil
	for _, o in ipairs(suelta.objetos) do
		local pct = D.PctBotin(o)
		if pct > 0 then
			local x = r.objetos[o.id]
			local conviene = pct * cerca
			if not x then
				x = { id = o.id, de = 0, conviene = -1 }
				r.objetos[o.id] = x
				r.total = r.total + 1
			end
			x.de = x.de + 1
			if conviene > x.conviene then
				x.conviene, x.pct, x.npc, x.n, x.mision = conviene, pct, e.id, e.n, o.mision
				x.cuantos = ((tonumber(o.min) or 1) + (tonumber(o.max) or 1)) / 2
			end
		end
	end
end

local function armar(ref, fn)
	local D = AD()
	local enemigos = D and D.EnemigosDeZona(ref) or {}
	local r = { ref = ref, enemigos = enemigos, objetos = {}, total = 0, t = reloj() }
	local i = 0
	M.Tarea("botinZona:" .. tostring(ref), function()
		local desde = i
		while i < #enemigos do
			if i > desde and not M.Sigue() then return false end
			i = i + 1
			sumar(r, enemigos[i], D)
		end
		sumarJefes(r)
		-- 1.8.4 (8): lo que vale cada objeto (AlfaComercio.Valor, ~1 ms cada uno en el banco) se cuenta aquí, por pedazos, y no
		-- de golpe al ordenar la ficha de la zona o la lista «Lo que más deja»: eran 17-18 ms en un cuadro con 300 objetos.
		if not r.valores then
			r.valores = {}
			for _, o in pairs(r.objetos) do r.valores[#r.valores + 1] = o end
			r.vi = 0
		end
		while r.vi < #r.valores do
			if r.vi > 0 and not M.Sigue() then return false end
			r.vi = r.vi + 1
			Z.Deja(r.valores[r.vi])
		end
		r.valores = nil
		guardar(ref, r)
		if r.total > 0 and N.Probado then
			N.Probado("enciclopedia.zona", "si", format(L["%s: %d objetos de %d criaturas"], Z.Nombre(ref) or tostring(ref), r.total, #enemigos))
		end
		return true
	end, function(ok)
		if M.alIndice then M.K.Llamar(M.alIndice, "botin") end
		if fn then M.Luego(function() M.K.Llamar(fn, ok) end) end
	end, true)
end

-- fn(ok) con la zona armada: ya, en unos cuadros, o al salir de la pelea si falta cargar el paquete.
function Z.Preparar(pedida, fn)
	local D = AD()
	if not (Z.Ref(pedida) and D and D.ConBotin) then if fn then M.K.Llamar(fn, false) end return end
	if Z.Listo(pedida) then if fn then M.K.Llamar(fn, true) end return end
	local function ya()
		local ref = Z.Ref(pedida)
		if ref then return armar(ref, fn) end
		if fn then M.K.Llamar(fn, false) end
	end
	if D.BotinListo() then return ya() end
	D.ConBotin("enciclopedia.zona", ya)
	-- (apagado o incompleto: que no se quede esperando)
	local m = not D.BotinListo() and D.MotivoBotin and D.MotivoBotin()
	if m and m ~= "COMBATE" and fn then M.K.Llamar(fn, false) end
end
function Z.Preparando(ref)
	ref = Z.Ref(ref)
	return ref ~= nil and M.Corriendo("botinZona:" .. tostring(ref))
end

-- Lo que deja en promedio cada muerte: su % por lo que vale (AlfaComercio.Valor, la única cuenta).
-- (1.8.4 (8): lo que vale se guarda en el objeto de la zona (`o.dejaV`): se arma con la zona, por pedazos)
function Z.Deja(o)
	if o.dejaV and o.dejaPct == o.pct then return o.dejaV end
	local C = rawget(_G, "AlfaComercio")
	if o.mision or not (type(C) == "table" and type(C.Valor) == "function") then return 0 end
	local ok, v = pcall(C.Valor, o.id)
	if not (ok and type(v) == "table") then return 0 end
	local d = (o.pct or 0) / 100 * (o.cuantos or 1) * (tonumber(v.neto) or 0)
	o.dejaV, o.dejaPct = d, o.pct
	return d
end

-- Para ordenar por dinero: lo que deja, menos si casi no hay de esas en la zona o si es muy fuerte para ti (algo
-- caro que suelta una criatura que sale una vez no es hacer oro).
function Z.Rinde(o)
	return (o.pct or 0) > 0 and Z.Deja(o) * (o.conviene or 0) / o.pct or 0
end

function Z.Ordenados(r, tope)
	local t = {}
	for _, o in pairs(r.objetos) do
		o.deja = Z.Rinde(o)
		t[#t + 1] = o
	end
	sort(t, function(a, b)
		if a.deja ~= b.deja then return a.deja > b.deja end
		if a.pct ~= b.pct then return a.pct > b.pct end
		return a.id < b.id
	end)
	for k = #t, (tope or #t) + 1, -1 do t[k] = nil end
	return t
end

-- Lo que hay que ver en el juego (/alfa confirmar): se marca solo la primera vez que una zona trae su botín.
-- 1.7.2 (42): o sin abrir nada, jugando: de las criaturas que abres, ¿cuántas están en la lista de la zona donde andas? Es
-- la misma duda (que la zona del juego sea la de los datos) y la contesta mejor. No carga nada a propósito, y lo que
-- las bases no traen (lo de Forever) no cuenta ni a favor ni en contra.
Z.MIRA, Z.SALEN = 8, 0.7 -- criaturas distintas; la parte que debe salir en su zona
if N.PorProbar then
	N.PorProbar({ id = "enciclopedia.zona", modulo = M.ID, orden = 25, solo = true, sonda = true,
		titulo = L["Lo que sueltan los enemigos de tu zona"],
		paso = L["Se marca solo al abrir el botín de los enemigos, o en la Enciclopedia con «Lo que cae donde estoy»."] })

	local abiertas
	local function comparar()
		local l, D = abiertas, AD()
		abiertas = nil
		if not (l and D and D.BotinListo and D.BotinListo()) then return end
		local d = N.Datos(M.ID)
		local t = type(d.zonaVista) == "table" and d.zonaVista or {}
		local ref, lista = nil, nil
		for npc in pairs(l) do
			if t[npc] == nil and not (N.Aprende and N.Aprende.EnLasBases and not N.Aprende.EnLasBases(npc)) then
				if not lista then
					ref = Z.Aqui()
					lista = ref and D.EnemigosDeZona(ref) or nil
					if not lista then return end
				end
				t[npc] = false
				for _, e in ipairs(lista) do if e.id == npc then t[npc] = true break end end
			end
		end
		local n, si = 0, 0
		for _, sale in pairs(t) do n, si = n + 1, si + (sale and 1 or 0) end
		d.zonaVista = t
		if n < Z.MIRA then return end
		d.zonaVista = nil
		N.Probado("enciclopedia.zona", si / n >= Z.SALEN and "si" or "no", format(L["%d de %d criaturas que venciste salen en la lista de su zona."], si, n))
	end
	N.Evento("LOOT_OPENED", function()
		local de = rawget(_G, "GetLootSourceInfo")
		if type(de) ~= "function" or not N.FaltaProbar("enciclopedia.zona") then return end
		local ok, guid = pcall(de, 1)
		guid = ok and N.Leer(guid) or nil
		local npc = type(guid) == "string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
		if not npc then return end
		abiertas = abiertas or {}
		abiertas[npc] = true
		N.UnaSiNo("enciclopedia.zonaVista", 2, comparar, { fueraDeCombate = true })
	end)
end

-- «Fauce de cieno · 12 en la zona», para la fila de un objeto.
-- (corto: sin las demás criaturas que también lo sueltan, para que quepa cuánto deja)
function Z.DeQuien(o, corto)
	local s = M.Nombre("npc", o.npc)
	local D = AD()
	local info = D and D.Info and D.Info(o.npc)
	if info and (info.rango == 2 or info.rango == 4) then s = s .. M.SEP .. L["raro"] end
	if (o.n or 0) > 1 then s = s .. M.SEP .. format(L["%d en la zona"], o.n) end
	if (o.de or 0) > 1 and not corto then s = s .. M.SEP .. N.Plural(o.de - 1, L["y %d criatura más"], L["y %d criaturas más"]) end
	return s
end
