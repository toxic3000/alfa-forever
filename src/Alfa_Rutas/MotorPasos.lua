-- Alfa - Rutas: el motor de guías, los pasos (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Leer los pasos (texto o tabla, docs/notas-1.5.0/formato-guias.md), decidir
-- qué está hecho con lo que dice el juego, cuál es el paso de ahora y armar la
-- vista de cada paso (AlfaGuia.Vista). Ver Motor.lua para la API.
--
-- Costo: se evalúa una vez por cambio (registro de misiones por N.AlDiario,
-- nivel, bolsas, oficios, lo que llegas a un lugar), nunca por cuadro. Un paso
-- hecho por misiones entregadas queda «firme» y no se vuelve a mirar; la vista
-- de un paso se arma al pedirla y se guarda hasta el siguiente cambio.

local ADDON, M = ...
local N, L = M.N, M.L
local G, P = M.Guia, M.GuiaP

local type, pairs, ipairs, tonumber, tostring, next = type, pairs, ipairs, tonumber, tostring, next
local format, concat, floor, sqrt, min = string.format, table.concat, math.floor, math.sqrt, math.min

local function Cl() return N.Cliente end
local function AD()
	local d = rawget(_G, "AlfaDatos")
	return (type(d) == "table" and d.Listo and d.Listo()) and d or nil
end
P.AD = AD

-- Lo de cada misión en los datos de Alfa, guardado aquí (se mira en cada
-- evaluación: así no se arma su clave de búsqueda cada vez). Los datos no
-- cambian en la sesión; lo que aún no estaba (sin datos cargados) no se guarda.
local misiones = {}
local function mision(d, q)
	local m = misiones[q]
	if m ~= nil then return m or nil end
	m = d and d.Mision(q)
	if d then misiones[q] = m or false end
	return m
end
P.Mision = function(q) return mision(AD(), q) end

local function band(a, b)
	local bt = rawget(_G, "bit")
	-- (el de verdad, si de verdad suma bits: un «bit» de otro addon o de una prueba puede no hacerlo)
	if bt and bt.band and bt.band(5, 3) == 1 then return bt.band(a, b) end
	local r, v = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + v end
		a, b, v = floor(a / 2), floor(b / 2), v * 2
	end
	return r
end
P.band = band

---------------------------------------------------------------------------
-- Leer un paso
---------------------------------------------------------------------------
local LETRA = { A = "aceptar", H = "hacer", E = "entregar", I = "ir", V = "volar", B = "barco", P = "piedra",
	T = "entrenar", C = "comprar", S = "subir" }
local DE_TIPO = {}
for k, v in pairs(LETRA) do DE_TIPO[v] = k end
DE_TIPO.juntar, DE_TIPO.fabricar, DE_TIPO.oficio, DE_TIPO.nota = "J", "F", "O", "N"
P.LETRA, P.DE_TIPO = LETRA, DE_TIPO
local DE_MISION = { aceptar = true, hacer = true, entregar = true }
P.DE_MISION = DE_MISION

local function numeros(s)
	local out = {}
	for n in s:gmatch("[^,]+") do out[#out + 1] = tonumber(n) end
	return out
end

-- Un objetivo en texto («A783@823», «I=0,-8913,-136,20», «C159x10@1213?»).
function P.LeerObjetivo(tok)
	local letra, num, resto = tok:match("^(%u)(%-?%d*)(.*)$")
	local tipo = letra and LETRA[letra]
	if not tipo then return nil end
	local o = { tipo = tipo }
	local n = tonumber(num)
	if DE_MISION[tipo] then o.mision = n
	elseif tipo == "volar" then o.nodo = n
	elseif tipo == "barco" then o.transporte = n
	elseif tipo == "piedra" then o.fijar = n == 1 or nil
	elseif tipo == "entrenar" then o.oficio = (n and n > 0) and n or nil
	elseif tipo == "comprar" then o.objeto = n
	elseif tipo == "subir" then o.nivel = n end
	local i = 1
	while i <= #resto do
		local c = resto:sub(i, i)
		local a, b, x, y, z, w
		if c == "@" then
			a, b, x = resto:find("^@(%-?%d+)", i)
			x = tonumber(x)
			if x and x > 0 then o.pnj = x elseif x then o.objetoMundo = -x end
		elseif c == "=" then
			a, b, x, y, z, w = resto:find("^=(%-?%d+),(%-?[%d%.]+),(%-?[%d%.]+),?(%d*)", i)
			if a then o.lugar = { c = tonumber(x), wx = tonumber(y), wy = tonumber(z), r = tonumber(w) } end
		elseif c == "." then
			a, b, x = resto:find("^%.([%d,]+)", i)
			if a then o.partes = numeros(x) end
		elseif c == "x" then a, b, x = resto:find("^x(%d+)", i) o.cuantos = tonumber(x)
		elseif c == ":" then a, b, x = resto:find("^:(%d+)", i) o.rango = tonumber(x)
		elseif c == "r" then a, b, x = resto:find("^r(%d+)", i) o.razas = tonumber(x)
		elseif c == "k" then a, b, x = resto:find("^k(%d+)", i) o.clases = tonumber(x)
		elseif c == "f" then
			a, b, x, y = resto:find("^f(%d+):?(%d*)", i)
			if a then o.conOficio = { tonumber(x), tonumber(y) } end
		elseif c == "q" then a, b, x = resto:find("^q(%d+)", i) o.tras = tonumber(x)
		elseif c == "n" then a, b, x = resto:find("^n(%d+)", i) o.sinHacer = tonumber(x)
		elseif c == "?" then a, b = i, i o.opcional = true
		elseif c == "g" then a, b, x = resto:find("^g(%d+)", i) o.dialogo = tonumber(x)
		end
		if not b then o.raro = true break end
		i = b + 1
	end
	if o.tipo == "piedra" then o.usar = not o.fijar or nil end
	return o
end

-- Lo que hace un paso, para reconocerlo aunque la guía se regenere.
local function clave(paso)
	local partes = {}
	for i, o in ipairs(paso.objetivos) do
		local l = DE_TIPO[o.tipo] or "?"
		local id = o.mision or o.nodo or o.transporte or o.objeto or o.nivel or o.oficio or o.hechizo
		if id then
			partes[i] = l .. id
		elseif o.lugar then
			partes[i] = l .. floor(o.lugar.c or 0) .. ":" .. floor(o.lugar.wx or 0) .. ":" .. floor(o.lugar.wy or 0)
		elseif o.mapa then
			partes[i] = l .. o.mapa .. ":" .. floor((o.x or 0) * 10) .. ":" .. floor((o.y or 0) * 10)
		else
			partes[i] = l .. (o.fijar and "1" or (type(o.texto) == "string" and #o.texto or "0"))
		end
	end
	return concat(partes, ".")
end
P.Clave = clave

-- Un paso armado (tabla) de Alfa: se copia lo que vale y se le pone su clave.
local function normalizar(p, seccion)
	if type(p) ~= "table" or type(p.objetivos) ~= "table" then return nil end
	local out = { objetivos = {}, seccion = tonumber(p.seccion) or seccion, titulo = p.titulo, nota = p.nota, por = p.por,
		icono = p.icono, extra = p.extra, dialogo = p.dialogo, hastaOficio = p.hastaOficio }
	for _, o in ipairs(p.objetivos) do
		if type(o) == "table" and type(o.tipo) == "string" and DE_TIPO[o.tipo] then
			local c = {}
			for k, v in pairs(o) do c[k] = v end
			if c.tipo == "piedra" then c.usar = not c.fijar or nil end
			out.objetivos[#out.objetivos + 1] = c
		end
	end
	if #out.objetivos == 0 then return nil end
	out.clave = type(p.clave) == "string" and p.clave or clave(out)
	return out
end

-- Los pasos de un texto de guía: una línea por paso.
function P.LeerTexto(texto)
	local pasos, seccion, raros = {}, nil, 0
	for linea in texto:gmatch("[^\r\n]+") do
		linea = linea:match("^%s*(.-)%s*$")
		if linea ~= "" and linea:sub(1, 2) ~= "--" then
			local z = linea:match("^Z(%d+)")
			if z then
				seccion = tonumber(z)
			else
				local paso = { objetivos = {}, seccion = seccion }
				for tok in linea:gmatch("%S+") do
					local o = P.LeerObjetivo(tok)
					if o then
						if o.raro then raros = raros + 1 end
						paso.objetivos[#paso.objetivos + 1] = o
					else
						raros = raros + 1
					end
				end
				if #paso.objetivos > 0 then
					paso.clave = clave(paso)
					pasos[#pasos + 1] = paso
				end
			end
		end
	end
	return pasos, raros
end

-- Los pasos de una guía (armados la primera vez que se piden).
function P.Pasos(id)
	local g = P.guias[id]
	if not g then
		if not P.Cargar(id) then return nil end
		g = P.guias[id]
		if not g then return nil end
	end
	if g.pasos then return g.pasos end
	local def = g.def
	local pasos
	if type(def.pasos) == "string" then
		local raros
		pasos, raros = P.LeerTexto(def.pasos)
		g.raros = raros
	else
		pasos = {}
		local seccion
		for _, p in ipairs(def.pasos) do
			local s = normalizar(p, seccion)
			if s then
				seccion = s.seccion
				pasos[#pasos + 1] = s
			end
		end
	end
	-- dos pasos que hacen lo mismo no comparten lo omitido: el segundo lleva su número
	local vistas = {}
	for i, s in ipairs(pasos) do
		s.indice = i
		if vistas[s.clave] then s.clave = s.clave .. "~" .. i end
		vistas[s.clave] = true
	end
	g.pasos = pasos
	return pasos
end

---------------------------------------------------------------------------
-- Lo que dice el juego (una lectura por evaluación)
---------------------------------------------------------------------------
local juego = { gen = 0 }
P.juego = juego

local function vaciar(t) for k in pairs(t) do t[k] = nil end return t end
juego.hecha, juego.en, juego.lista, juego.obj, juego.falla = {}, {}, {}, {}, {}

-- Las misiones entregadas, de una vez (C_QuestLog.GetAllCompletedQuestIDs): solo
-- cambian al entregar una, así que se vuelven a pedir entonces (QUEST_TURNED_IN).
local completas, completasSucias = nil, true
function P.OlvidarCompletas() completasSucias = true end
local function leerCompletas()
	if not completasSucias then return completas end
	completasSucias = false
	local Q = rawget(_G, "C_QuestLog")
	local f = Q and Q.GetAllCompletedQuestIDs
	if type(f) ~= "function" then completas = nil return nil end
	local ok, l = pcall(f)
	if not ok or type(l) ~= "table" then completas = nil return nil end
	local t = completas and vaciar(completas) or {}
	for i = 1, #l do
		local q = N.LeerNumero(l[i], nil)
		if q then t[q] = true end
	end
	completas = t
	return t
end

local function leerJuego()
	local C = Cl()
	juego.gen = juego.gen + 1
	vaciar(juego.hecha) vaciar(juego.en) vaciar(juego.lista) vaciar(juego.obj) vaciar(juego.falla)
	juego.completas = leerCompletas()
	local Q = rawget(_G, "C_QuestLog")
	juego.estaEn = Q and type(Q.IsOnQuest) == "function" and Q.IsOnQuest or nil
	-- (tu registro se pregunta misión por misión, IsOnQuest: el diario con una zona
	-- plegada no enseña sus misiones en GetInfo)
	local nivel = UnitLevel and N.LeerNumero(UnitLevel("player"), nil)
	juego.nivel = nivel or juego.nivel or 1
	local raza, clase
	if UnitRace then raza = select(3, UnitRace("player")) end
	if UnitClass then clase = select(3, UnitClass("player")) end
	raza, clase = N.LeerNumero(raza, nil), N.LeerNumero(clase, nil)
	juego.razaBit = raza and 2 ^ (raza - 1) or nil
	juego.claseBit = clase and 2 ^ (clase - 1) or nil
	-- una raza que no es de las 8 clásicas (Skyborne): las bases no la conocen; una
	-- máscara que trae a toda tu facción también es para ella (razaParaTi)
	juego.faccionMascara = nil
	if raza and raza > 8 and UnitFactionGroup then
		local f = UnitFactionGroup("player")
		juego.faccionMascara = (f == "Alliance" and 77) or (f == "Horde" and 178) or nil
	end
	juego.C = C
end

-- ¿Te deja esta máscara de razas? (las de toda tu facción valen para una raza nueva)
local function razaParaTi(mascara)
	if not (mascara and mascara > 0 and juego.razaBit) then return true end
	if band(mascara, juego.razaBit) ~= 0 then return true end
	local f = juego.faccionMascara
	return f ~= nil and band(mascara, f) == f
end
P.RazaParaTi = razaParaTi

local function hecha(q)
	local cs = juego.completas
	if cs then return cs[q] == true end
	local v = juego.hecha[q]
	if v == nil then
		local C = juego.C
		v = (C and C.MisionHecha and C.MisionHecha(q)) and true or false
		juego.hecha[q] = v
	end
	return v
end
local function enMision(q)
	local v = juego.en[q]
	if v == nil then
		-- (directo al juego: se pregunta por cada misión de la guía en cada evaluación)
		local f = juego.estaEn
		if f then
			v = f(q) == true -- (un número siempre: nunca falla)
		else
			local C = juego.C
			v = (C and C.EnMision and C.EnMision(q)) and true or false
		end
		juego.en[q] = v
	end
	return v
end
local function lista(q)
	local v = juego.lista[q]
	if v == nil then
		local C = juego.C
		v = (enMision(q) and C and C.ListaParaEntregar and C.ListaParaEntregar(q)) and true or false
		juego.lista[q] = v
	end
	return v
end
local function objetivos(q)
	local v = juego.obj[q]
	if v == nil then
		local C = juego.C
		v = (enMision(q) and C and C.ObjetivosMision and C.ObjetivosMision(q)) or false
		juego.obj[q] = v
	end
	return v or nil
end
-- 1.5.1: fallida (escolta perdida, tiempo acabado): ni hecha ni abierta; hay que
-- abandonarla y volver a tomarla (Cliente.MisionFallida ya mira que esté en tu registro).
local function fallida(q)
	local v = juego.falla[q]
	if v == nil then
		local C = juego.C
		v = (enMision(q) and C and C.MisionFallida and C.MisionFallida(q)) and true or false
		juego.falla[q] = v
	end
	return v
end
P.Hecha, P.EnMision, P.Lista, P.Objetivos, P.Fallida = hecha, enMision, lista, objetivos, fallida

local function cuantos(item)
	local C = juego.C
	return (C and C.CuantosObjetos and N.LeerNumero(C.CuantosObjetos(item), 0)) or 0
end
local function rango(linea)
	local C = juego.C
	if not (C and C.RangoOficio) then return nil end
	local r = C.RangoOficio(linea)
	return N.LeerNumero(r, nil)
end

-- ¿Es esta misión para ti? Solo lo que no cambia jugando (raza y clase de la
-- base); el orden y el nivel los lleva la guía. Se guarda por sesión.
local paraTi = {}
-- (d: los datos ya pedidos en esta evaluación; sin él se piden aquí)
local function misionParaTi(q, d)
	local v = paraTi[q]
	if v ~= nil then return v end
	if d == nil then d = AD() end
	if not d then return true end -- (sin datos aún: no se decide, se vuelve a preguntar)
	local m = mision(d, q)
	v = true
	if m and not razaParaTi(m.razas) then v = "raza" end
	if v == true and m and juego.claseBit and m.clases and m.clases > 0 and band(m.clases, juego.claseBit) == 0 then v = "clase" end
	paraTi[q] = v
	return v
end
P.OlvidarParaTi = function() paraTi = {} end

-- ¿Qué le falta a una misión para tomarla? "previas" | "nivel" | nil (de los
-- datos de Alfa; sin ellos, nada: se deja abierta).
function P.FaltaParaTomar(q, d)
	if d == nil then d = AD() end
	local m = mision(d, q)
	if not m then return nil end
	for _, a in ipairs(m.antes or {}) do
		if a > 0 and not hecha(a) then return "previas" end
		if a < 0 and not enMision(-a) and not hecha(-a) then return "previas" end
	end
	for _, grupo in ipairs(m.antesUna or {}) do
		local una = false
		for _, a in ipairs(grupo) do if hecha(a) then una = true break end end
		if not una then return "previas" end
	end
	if m.min and juego.nivel < m.min then return "nivel" end
	return nil
end

---------------------------------------------------------------------------
-- ¿Hecho? (por objetivo y por paso)
---------------------------------------------------------------------------
-- 1.5.0: lo que no cambia en toda una evaluación se mira una vez antes de
-- recorrer los pasos (P.Evaluar): los datos, si la guía tiene marcas u omitidos
-- y tus misiones omitidas. Fuera de una evaluación (la flecha, la vista) cx es
-- nil y se mira en el momento, como antes.
local CX = { d = false, marcas = false, omitidos = false, omitidas = false }

-- -> true | false, motivo
local function aplica(o, cx)
	if o.razas and not razaParaTi(o.razas) then return false, "raza" end
	if o.clases and juego.claseBit and band(o.clases, juego.claseBit) == 0 then return false, "clase" end
	if o.tras and not hecha(o.tras) then return false, "tras" end
	if o.sinHacer and hecha(o.sinHacer) then return false, "camino" end
	local co = o.conOficio
	if co and type(co) == "table" then
		local r = rango(co[1])
		if not r or (co[2] and r < co[2]) then return false, "oficio" end
	end
	local q = o.mision
	if q and DE_MISION[o.tipo] then
		-- (si es para ti ya se sabe casi siempre: entonces no hace falta mirar tu registro)
		local v = paraTi[q]
		if v ~= true and not hecha(q) and not enMision(q) then
			if v == nil then v = misionParaTi(q, cx and cx.d) end
			if v ~= true then return false, v end
		end
	end
	return true
end

-- estado de un objetivo: "hecha" | "abierta" | "pendiente" | "omitida" | "fallida" | "na", cur, max
-- ("fallida", 1.5.1: una misión de tu registro que falló; detiene el paso como una abierta)
-- (g = lo guardado de la guía, paso, j = su número; cx, el de P.Evaluar o nil)
local function estadoObjetivo(o, g, paso, j, cx)
	local ok, motivo = aplica(o, cx)
	if not ok then return "na", nil, nil, motivo end
	local conMarcas
	if cx then conMarcas = cx.marcas
	else conMarcas = g and (next(g.marcas) or next(g.omitidos)) end
	if conMarcas then
		local ks = paso.ks
		if not ks then ks = {} paso.ks = ks end
		local k = ks[j]
		if not k then k = paso.clave .. "#" .. j ks[j] = k end
		if g.marcas[k] then return "hecha" end
		if g.omitidos[k] then return "omitida" end
	end
	local q = o.mision
	local tipo = o.tipo
	if q and DE_MISION[tipo] then
		local om = cx and cx.omitidas or P.estado.omitidas
		if om[q] and not hecha(q) then return "omitida", nil, nil, "omitida" end
		if tipo == "aceptar" then
			if hecha(q) or enMision(q) then return "hecha" end
			-- aún no se puede tomar (falta entregar la de antes, o nivel): espera
			local falta = P.FaltaParaTomar(q, cx and cx.d)
			if falta then return "pendiente", nil, nil, falta end
			return "abierta"
		elseif tipo == "entregar" then
			if hecha(q) then return "hecha" end
			if lista(q) then return "abierta" end
			-- 1.5.1: fallida: no se entrega; hay que tomarla de nuevo
			if fallida(q) then return "fallida", nil, nil, "fallida" end
			return "pendiente"
		else -- hacer
			if hecha(q) or lista(q) then return "hecha" end
			if not enMision(q) then return "pendiente" end
			-- 1.5.1: fallida (escolta perdida, tiempo acabado): no cuenta como hecha
			if fallida(q) then return "fallida", nil, nil, "fallida" end
			local objs = objetivos(q)
			if not objs then return "abierta" end
			local cur, max, todas = 0, 0, true
			local partes = o.partes or (o.parte and { o.parte }) or nil
			if partes then
				for _, n in ipairs(partes) do
					local ob = objs[n]
					if ob then
						cur, max = cur + (ob.numFulfilled or 0), max + (ob.numRequired or 1)
						if not ob.finished then todas = false end
					end
				end
				if max > 0 and todas then return "hecha", cur, max end
			else
				for _, ob in ipairs(objs) do cur, max = cur + (ob.numFulfilled or 0), max + (ob.numRequired or 1) end
			end
			return "abierta", max > 0 and cur or nil, max > 0 and max or nil
		end
	end
	if tipo == "subir" then
		local n = tonumber(o.nivel) or 1
		if juego.nivel >= n then return "hecha" end
		return "abierta", juego.nivel, n
	elseif tipo == "fabricar" and o.hastaRango and o.oficio then
		-- «fabrica hasta que tu oficio llegue a N»
		local r = rango(o.oficio)
		if r and r >= o.hastaRango then return "hecha" end
		return "abierta", r, o.hastaRango
	elseif tipo == "comprar" or tipo == "juntar" or (tipo == "fabricar" and o.objeto) then
		local n = tonumber(o.cuantos) or 1
		local tengo = o.objeto and cuantos(o.objeto) or 0
		if tengo >= n then return "hecha", min(tengo, n), n end
		return "abierta", tengo, n
	elseif tipo == "oficio" or (tipo == "entrenar" and o.oficio) then
		local r = rango(o.oficio)
		local n = tonumber(o.rango) or 1
		if r and r >= n then return "hecha" end
		return "abierta", r, (tipo == "oficio" and n or nil)
	end
	-- ir, volar, barco, piedra, entrenar tu clase, fabricar sin objeto, nota: se logran
	-- (MotorFlecha.lua) o se marcan a mano
	return "abierta"
end
P.EstadoObjetivo = estadoObjetivo

local HECHA = { hecha = true, omitida = true }

-- -> estado del paso ("hecho" | "omitido" | "na" | "pendiente"), firme
-- (los pasos ya revisados una vez: tabla con su lista de metas; no se vuelve a mirar el tipo)
local BIEN_ARMADO = setmetatable({}, { __mode = "k" })
local function estadoPaso(paso, g, cx)
	if not BIEN_ARMADO[paso] then
		if type(paso) ~= "table" or type(paso.objetivos) ~= "table" then return "na", false end
		BIEN_ARMADO[paso] = true
	end
	local objs = paso.objetivos
	-- un paso de oficio «hasta rango N»: con tu oficio ahí, hecho (aunque falte lo demás)
	local h = paso.hastaOficio
	if h and type(h) == "table" and h[1] and h[2] then
		local r = rango(h[1])
		if r and r >= h[2] then return "hecho", false end
	end
	if cx then
		if cx.omitidos and cx.omitidos[paso.clave] then return "omitido" end
	elseif g and g.omitidos[paso.clave] then return "omitido" end
	local aplican, abiertas, omitidas, requeridas, hechas, firme = 0, 0, 0, 0, 0, true
	local hayNoNota = paso.hayNoNota
	if hayNoNota == nil then
		hayNoNota = false
		for _, o in ipairs(objs) do if o.tipo ~= "nota" then hayNoNota = true break end end
		paso.hayNoNota = hayNoNota
	end
	for j = 1, #objs do
		local o = objs[j]
		local e = estadoObjetivo(o, g, paso, j, cx)
		if e ~= "na" then
			aplican = aplican + 1
			if e == "omitida" then omitidas = omitidas + 1 elseif e == "hecha" then hechas = hechas + 1 end
			-- una nota junto a otras metas no detiene el paso
			local requerida = not o.opcional and not (o.tipo == "nota" and hayNoNota)
			if requerida then requeridas = requeridas + 1 end
			if not HECHA[e] and requerida then abiertas = abiertas + 1 end
		end
		if firme and not (o.mision and DE_MISION[o.tipo] and hecha(o.mision)) then firme = false end
	end
	if aplican == 0 then return "na", false end
	if abiertas > 0 then return "pendiente", false end
	-- solo metas opcionales y ninguna hecha: no detiene ni cuenta
	if requeridas == 0 and hechas == 0 and omitidas < aplican then return "opcional", false end
	if omitidas == aplican then return "omitido", false end
	return "hecho", firme
end

---------------------------------------------------------------------------
-- Evaluar la guía activa
---------------------------------------------------------------------------
local ev = { id = nil, version = nil, estados = {}, firmes = {}, vivo = nil, hechos = 0, total = 0, gen = 0 }
P.ev = ev

-- Olvidar lo evaluado (de una guía o de la activa): se vuelve a mirar todo.
function P.Olvidar(id)
	if id == nil or id == ev.id then
		ev.id = nil
		ev.firmes = {}
	end
	P.vistas = {}
	P.idxMisiones = nil
end
P.vistas = {}

function P.Vivo()
	P.Evaluar()
	return ev.vivo
end

function P.Estado_(i)
	P.Evaluar()
	return ev.estados[i]
end

function G.Avance()
	P.Evaluar()
	return ev.hechos, ev.total
end

-- 1.5.1: el estado de un paso ya evaluado ("vivo" | "hecho" | "omitido" | "pendiente" |
-- "opcional" | "na"), sin armar su vista (para listas largas: «Todos los pasos»).
function G.EstadoPaso(i)
	P.Evaluar()
	return ev.estados[tonumber(i) or 0]
end

local sucio = true
-- Pedir una evaluación (ya, o en la siguiente vuelta del reloj, juntando una ráfaga).
function P.Pedir(ya)
	sucio = true
	if ya then
		P.Evaluar()
	elseif N.UnaSiNo then
		N.UnaSiNo("rutas.guia.evaluar", 0.1, function() P.Evaluar() end)
	end
end

local medida = { n = 0, ms = 0 }
P.medida = medida
local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	local os_ = rawget(_G, "os") -- (el banco)
	return os_ and os_.clock and os_.clock() * 1000 or nil
end

function P.Evaluar()
	P.estado = P.Estado()
	local a = G.Actual()
	if not (a and type(a.pasos) == "table") then
		if ev.id then ev.id, ev.vivo, ev.hechos, ev.total = nil, nil, 0, 0 end
		sucio = false
		-- 1.5.0: sin guía (cerraste la última), su flecha se va (antes se quedaba hasta otro destino)
		if P.SinGuia then P.SinGuia() end
		return
	end
	local mismo = ev.id == a.id and ev.pasos == a.pasos
	if mismo and not sucio then return end
	local t0 = reloj()
	if not mismo then
		ev.id, ev.pasos, ev.firmes, ev.estados = a.id, a.pasos, {}, {}
		ev.vivo = nil
	end
	sucio = false
	leerJuego()
	local g = P.DeGuia(a.id)
	local antes, antesH = ev.vivo, ev.hechos
	local primera = not mismo -- (la primera vez que se mira esta guía: lo que mirabas se queda)
	local vivo, hechos, total = nil, 0, 0
	local cambio = false
	local cx = CX
	cx.d = AD() or false
	cx.marcas = (g and (next(g.marcas) or next(g.omitidos))) and true or false
	cx.omitidos = (g and next(g.omitidos)) and g.omitidos or false
	cx.omitidas = P.estado.omitidas
	local firmes, estados = ev.firmes, ev.estados
	for i, paso in ipairs(a.pasos) do
		local e
		if firmes[i] then
			e = "hecho"
		else
			local firme
			e, firme = estadoPaso(paso, g, cx)
			if firme then firmes[i] = true end
		end
		if e ~= "na" and e ~= "opcional" then
			total = total + 1
			if e == "hecho" or e == "omitido" then hechos = hechos + 1 end
		end
		if e == "pendiente" and not vivo then vivo = i e = "vivo" end
		if estados[i] ~= e then cambio = true end
		estados[i] = e
	end
	cx.d, cx.omitidos, cx.omitidas = false, false, false
	for i = #a.pasos + 1, #ev.estados do ev.estados[i] = nil end
	ev.vivo, ev.hechos, ev.total = vivo, hechos, total
	ev.gen = ev.gen + 1
	P.vistas = {}
	if t0 then medida.n, medida.ms = medida.n + 1, medida.ms + (reloj() - t0) end
	local e = P.estado.guias[a.id]
	if e then e.cuenta = { hechos, total } end
	if vivo ~= antes or primera then
		local gg = P.DeGuia(a.id, true)
		if not primera then gg.vista = nil end
		-- lo que tomaste siguiendo la guía (para notar si sale de tu registro sin entregarla)
		if antes and a.pasos[antes] then
			for _, o in ipairs(a.pasos[antes].objetivos) do
				if o.tipo == "aceptar" and o.mision and enMision(o.mision) then
					gg.tomadas = type(gg.tomadas) == "table" and gg.tomadas or {}
					gg.tomadas[o.mision] = true
				end
			end
		end
		N.Emitir("ALFA_GUIA_PASO", vivo, antes)
	elseif cambio or hechos ~= antesH then
		N.Emitir("ALFA_GUIA_AVANCE")
	end
	if not vivo and total > 0 then
		local gg = P.DeGuia(a.id, true)
		if not gg.fin then
			gg.fin = true
			N.Emitir("ALFA_GUIA_FIN", a.id)
		end
	elseif vivo then
		local gg = P.DeGuia(a.id)
		if gg and gg.fin then gg.fin = nil end
	end
	-- la flecha, solo si algo pudo moverla: otro paso, otro estado, el registro cambió
	-- (un objetivo terminado cambia a dónde ir) o el destino ya no es el de la guía
	local gd = N.Diario and N.Diario() or nil
	if P.Flecha and (vivo ~= antes or primera or cambio or gd ~= ev.diario or P.flechaSucia) then
		ev.diario, P.flechaSucia = gd, nil
		P.Flecha()
	end
end

-- Qué pasos tocan cada misión (para QuiereMision): { [q] = { { i, tipo }, ... } }
function P.IndiceMisiones(a)
	local idx = P.idxMisiones
	if idx and idx.pasos == a.pasos then return idx.t end
	local t = {}
	for i, paso in ipairs(a.pasos) do
		for _, o in ipairs(paso.objetivos) do
			if o.mision then
				local l = t[o.mision]
				if not l then l = {} t[o.mision] = l end
				l[#l + 1] = { i, o.tipo }
			end
		end
	end
	P.idxMisiones = { pasos = a.pasos, t = t }
	return t
end

---------------------------------------------------------------------------
-- Dónde (el punto de cada objetivo)
---------------------------------------------------------------------------
local function aqui()
	local C = Cl()
	if not (C and C.PosicionJugador) then return nil end
	return C.PosicionJugador()
end
P.Aqui = aqui

local function dist(c, x, y, p)
	if not (c and p and p.c == c) then return nil end
	local dx, dy = p.wx - x, p.wy - y
	return sqrt(dx * dx + dy * dy)
end
P.Dist = dist

-- El más cercano a ti de una lista de puntos del mundo { c, wx, wy, r }.
local function cercano(puntos, c, x, y)
	local mejor, dm
	for _, p in ipairs(puntos or {}) do
		local d = dist(c, x, y, p)
		if d and (not dm or d < dm) then mejor, dm = p, d end
	end
	return mejor or (puntos and puntos[1]) or nil, dm
end

local function deRef(d, ref, c, x, y)
	if not (d and ref) then return nil end
	return (cercano(d.Mundo(ref), c, x, y))
end

local function deObjeto(d, item, c, x, y)
	local f = d.Fuentes and d.Fuentes(item)
	if not f then return nil end
	local puntos = {}
	for _, s in ipairs(f.pnj or {}) do for _, p in ipairs(d.Mundo(s.id)) do puntos[#puntos + 1] = p end end
	for _, s in ipairs(f.obj or {}) do for _, p in ipairs(d.Mundo(-s.id)) do puntos[#puntos + 1] = p end end
	if #puntos == 0 then for _, v in ipairs(f.vende or {}) do for _, p in ipairs(d.Mundo(v)) do puntos[#puntos + 1] = p end end end
	return (cercano(puntos, c, x, y))
end

-- El entrenador de tu clase más cercano (de los datos de Alfa).
local entrenadores
local function deEntrenador(d, c, x, y)
	local clase
	if UnitClass then clase = N.LeerNumero((select(3, UnitClass("player"))), nil) end
	if not clase then return nil end
	if not entrenadores or entrenadores.clase ~= clase then
		entrenadores = { clase = clase, puntos = {} }
		if d.Cada and d.Info then
			d.Cada("pnj", function(id)
				local i = d.Info(id)
				local e = i and i.entrenador
				if e and e.clase == clase and (e.tipo or 0) == 0 then
					for _, p in ipairs(d.Mundo(id)) do
						entrenadores.puntos[#entrenadores.puntos + 1] = { c = p.c, wx = p.wx, wy = p.wy, r = p.r, pnj = id }
					end
				end
			end)
		end
	end
	return (cercano(entrenadores.puntos, c, x, y))
end
P.OlvidarEntrenadores = function() entrenadores = nil end

-- -> { c, wx, wy, r, pnj? } del objetivo, o nil (sin datos: sin flecha, el paso sigue)
function P.Lugar(o, c, x, y)
	if o.lugar and o.lugar.c then return o.lugar end
	if o.mapa and o.x and o.y then
		-- un punto de un mapa (lo arma Alfa en el juego); marco "e" = coordenadas de la época clásica
		local C = Cl()
		local cc, wx, wy
		if C and C.MapaAMundo then cc, wx, wy = C.MapaAMundo(o.mapa, o.x, o.y, o.marco) end
		if cc and o.marco == "e" then return { c = cc, wx = wx, wy = wy, r = o.r } end
		if cc then return { c = cc, wx = wx, wy = wy, r = o.r, mapa = o.mapa, x = o.x, y = o.y } end
		-- sin el mundo: el mapa tal cual (la flecha va; llegar se mide en el mapa)
		return { mapa = o.mapa, x = o.x, y = o.y, r = o.r }
	end
	local tipo = o.tipo
	if tipo == "volar" then
		local V = N.Viaje
		local nd = o.nodo and V and V.Nodo and V.Nodo(o.nodo)
		if nd and nd.c then return { c = nd.c, wx = nd.wx, wy = nd.wy, r = 150 } end
		return nil
	end
	local d = AD()
	if not d then return nil end
	local ref = o.pnj or (o.objetoMundo and -o.objetoMundo) or nil
	if ref then return deRef(d, ref, c, x, y) end
	local q = o.mision
	if q and DE_MISION[tipo] then
		local m = mision(d, q)
		if not m then return nil end
		if tipo == "aceptar" then
			local mejor, dm
			for _, r in ipairs(m.inicio or {}) do
				local p = deRef(d, r, c, x, y)
				local dd = p and dist(c, x, y, p)
				if p and (not mejor or (dd and (not dm or dd < dm))) then mejor, dm = p, dd end
			end
			if mejor then return mejor end
			-- la da un objeto: dónde sale ese objeto
			if m.conObjeto and m.conObjeto[1] then return deObjeto(d, m.conObjeto[1], c, x, y) end
			return nil
		elseif tipo == "entregar" then
			local mejor, dm
			for _, r in ipairs(m.fin or {}) do
				local p = deRef(d, r, c, x, y)
				local dd = p and dist(c, x, y, p)
				if p and (not mejor or (dd and (not dm or dd < dm))) then mejor, dm = p, dd end
			end
			return mejor
		else
			-- hacer: el primer objetivo sin terminar (matar: el PNJ; juntar: de dónde sale; usar: el objeto)
			local objs = objetivos(q)
			local lst = m.objetivos or {}
			local k = 0
			local partes = o.partes and {} or nil
			for _, n in ipairs(o.partes or {}) do partes[n] = true end
			for i = 1, #lst - 1, 3 do
				k = k + 1
				local t, id = lst[i], lst[i + 1]
				local terminado = objs and objs[k] and objs[k].finished
				if not terminado and (not partes or partes[k]) then
					local p
					if t == 1 then p = deRef(d, id, c, x, y)
					elseif t == 2 then p = deObjeto(d, id, c, x, y)
					elseif t == 3 then
						p = deRef(d, -id, c, x, y)
						if p then return p, id end -- (un objeto del mundo que hay que usar: Senalar.lua)
					end
					if p then return p end
				end
			end
			-- un suceso (ir a un lugar) sin punto en la base: donde se entrega
			return nil
		end
	end
	if tipo == "comprar" or tipo == "juntar" then
		return o.objeto and deObjeto(d, o.objeto, c, x, y) or nil
	end
	if tipo == "entrenar" and not o.oficio and not P.EnCombate() then return deEntrenador(d, c, x, y) end
	return nil
end

-- Un punto del mundo en su mapa (lo decide el juego).
function P.EnMapa(p)
	if not p then return nil end
	if p.mapa and p.x and p.y then return p.mapa, p.x, p.y end
	local d = rawget(_G, "AlfaDatos")
	if d and d.EnMapa then
		local m, x, y = d.EnMapa(p.c, p.wx, p.wy)
		if m then return m, x, y end
	end
	return nil
end

-- { kind = "elite", rank } si la misión pide matar algo de élite (rango 1-3 de AlfaDatos.Info), o nil.
local grupos = {}
function P.Grupo(q)
	local v = grupos[q]
	if v ~= nil then return v or nil end
	local d = AD()
	if not (d and d.Info) then return nil end
	local m = mision(d, q)
	v = false
	local lst = m and m.objetivos or {}
	for i = 1, #lst - 1, 3 do
		if lst[i] == 1 then
			local info = d.Info(lst[i + 1])
			local r = info and info.rango or 0
			if r == 1 or r == 2 or r == 3 then v = { kind = "elite", rank = r } break end
		end
	end
	grupos[q] = v
	return v or nil
end

---------------------------------------------------------------------------
-- La vista de un paso
---------------------------------------------------------------------------
local function comillas(s) return N.Comillas and N.Comillas(s) or s end

-- El título de una misión, del juego (o de lo aprendido) | nil. 1.5.0 (Toxic vio «Acepta "la
-- misión 884"»): sin título no se enseña su número; se le pide al juego una vez y, cuando
-- llega (QUEST_DATA_LOAD_RESULT, MotorFlecha.lua), la vista y la flecha se rehacen.
-- (el mismo ayudante de todo Alfa: N.TituloMision, Alfa_Nucleo/Diario.lua)
local function nombreMision(q)
	if N.TituloMision then
		local t, sabido = N.TituloMision(q, false)
		return sabido and t or nil
	end
	local C = Cl()
	local t = C and C.TituloMision and C.TituloMision(q)
	if type(t) == "string" and t ~= "" then return t end
	return nil
end
P.NombreMision = nombreMision

local function nombrePnj(id)
	local d = rawget(_G, "AlfaDatos")
	local t = id and d and d.Nombre and d.Nombre("pnj", id)
	return type(t) == "string" and t ~= "" and t or nil
end
P.pedidos = P.pedidos or {}
local function nombreObjeto(id)
	local C = Cl()
	local t = id and C and C.NombreObjeto and C.NombreObjeto(id)
	if type(t) == "string" and t ~= "" then return t end
	-- (una vez por objeto: si el juego contesta al momento, repintar no vuelve a pedirlo
	-- y no se encadena sin fin: vista -> nombre -> pedido -> aviso -> vista)
	if id and C and C.PedirObjeto and not P.pedidos[id] then
		P.pedidos[id] = true
		C.PedirObjeto(id, function() P.vistas = {} N.Emitir("ALFA_GUIA_AVANCE") end)
	end
	return nil
end
local function nombreZona(mapa)
	local C = Cl()
	local t = mapa and C and C.NombreMapa and C.NombreMapa(mapa)
	return type(t) == "string" and t ~= "" and t or nil
end

-- Un «ir» con su texto: si ya empieza con lo que hay que hacer («Ve al…», «Habla
-- con…», «Go to…») va tal cual; si es solo el nombre de un lugar, «Ve a <lugar>»
-- (nunca «Ve a Ve al lugar»).
local VERBOS = {}
for v in ("ve vé vuelve habla toma entra sal sube baja cruza busca mata usa sigue espera nada corre camina lleva "
	.. "entrega acepta recoge junta llega vuela go talk return take enter exit leave climb cross find kill use follow "
	.. "wait swim run walk head speak turn accept collect gather fly reach"):gmatch("%S+") do VERBOS[v] = true end
-- (y en los otros idiomas de Alfa: lo que traduce «Ve a %s» y los verbos de ir)
for v in ("va vas aller allez rends-toi rendez-vous parle prends geh gehe sprich nimm ir vai fale pegue "
	.. "иди идите идти поговорите возьмите"):gmatch("%S+") do VERBOS[v] = true end
local PREFIJOS = { "ve a", "go to", "geh zu", "aller à", "ir até", "идти к", "이동", "前往" }

-- 1.5.0 (oleada 3): ¿el texto ya empieza con lo que hay que hacer? (lo que hacía el
-- EmpiezaConVerbo del motor, escrito de cero): el «Ve a» de tu idioma (L["Ve a %s"]),
-- los de los otros idiomas de Alfa, o un verbo de la lista como primera palabra.
-- «Vea» no es «Ve a». -> bool
local function empiezaConVerbo(t)
	if type(t) ~= "string" or t == "" then return false end
	local s = t:gsub("^%s+", "")
	local bajo = s:lower()
	local propio = L["Ve a %s"]
	local p = type(propio) == "string" and propio:match("^(.-)%s*%%s") or nil
	if p and p ~= "" and bajo:sub(1, #p) == p:lower() then return true end
	for _, x in ipairs(PREFIJOS) do
		if bajo:sub(1, #x) == x then return true end
	end
	local w = s:match("^([^%s,.:;]+)")
	return w ~= nil and (VERBOS[w:lower()] or VERBOS[w]) == true
end
G.EmpiezaConVerbo = empiezaConVerbo

local function conVerbo(t)
	if empiezaConVerbo(t) then return t end
	return format(L["Ve a %s"], t)
end

-- Quien la da (`inicio`) o la recibe (`fin`) según los datos de Alfa, si el juego ya sabe su nombre.
local function quienDe(q, cual)
	local d = AD()
	local m = q and d and mision(d, q)
	for _, r in ipairs(m and m[cual] or {}) do
		if r > 0 then
			local n = nombrePnj(r)
			if n then return n end
		end
	end
	return nil
end

local function texto(o, mapa)
	local tipo = o.tipo
	if type(o.texto) == "string" and o.texto ~= "" then
		if tipo == "ir" then return conVerbo(o.texto) end
		return o.texto
	end
	if tipo == "aceptar" then
		local n = nombrePnj(o.pnj) or o.nombre or quienDe(o.mision, "inicio")
		local t = nombreMision(o.mision)
		-- (sin el título todavía: con quién hablar, o «Acepta una misión aquí»; nunca su número)
		if not t then return n and format(L["Habla con %s"], n) or L["Acepta una misión aquí"] end
		local q = comillas(t)
		return n and format(L["Acepta %s de %s"], q, n) or format(L["Acepta %s"], q)
	elseif tipo == "hacer" then
		local t = nombreMision(o.mision)
		if not t then return L["Completa una misión aquí"] end
		return format(L["Completa %s"], comillas(t))
	elseif tipo == "entregar" then
		local n = nombrePnj(o.pnj) or o.nombre or quienDe(o.mision, "fin")
		local t = nombreMision(o.mision)
		if not t then return n and format(L["Habla con %s"], n) or L["Entrega una misión aquí"] end
		local q = comillas(t)
		return n and format(L["Entrega %s a %s"], q, n) or format(L["Entrega %s"], q)
	elseif tipo == "ir" then
		-- (las guías generadas: «I=…@pnj» = ir a hablar con alguien, como el maestro de vuelo)
		local n = nombrePnj(o.pnj)
		if n then return format(L["Habla con %s"], n) end
		local z = nombreZona(mapa)
		return z and format(L["Ve a %s"], z) or L["Ve al punto marcado"]
	elseif tipo == "volar" then
		local V = N.Viaje
		local nd = o.nodo and V and V.Nodo and V.Nodo(o.nodo)
		local n = nd and (nd.nombre or nd.name)
		return (type(n) == "string" and n ~= "") and format(L["Vuela a %s"], n) or L["Vuela al punto marcado"]
	elseif tipo == "barco" then
		local z = nombreZona(mapa)
		return z and format(L["Toma el barco a %s"], z) or L["Toma el barco"]
	elseif tipo == "piedra" then
		return o.fijar and L["Haz de esta posada tu hogar"] or L["Usa tu piedra de hogar"]
	elseif tipo == "entrenar" then
		if o.oficio then
			local C = Cl()
			local n = C and C.NombreOficio and C.NombreOficio(o.oficio) or L["tu oficio"]
			return o.rango and format(L["Sube %s a %d"], n, o.rango) or format(L["Aprende %s"], n)
		end
		return L["Entrena con el instructor de tu clase"]
	elseif tipo == "comprar" or tipo == "juntar" then
		local n = nombreObjeto(o.objeto) or L["lo que pide la ruta"]
		local c = tonumber(o.cuantos) or 1
		if tipo == "juntar" then return format(L["Junta %d de %s"], c, n) end
		return c > 1 and format(L["Compra %d de %s"], c, n) or format(L["Compra %s"], n)
	elseif tipo == "fabricar" then
		local n = nombreObjeto(o.objeto) or L["lo que pide la ruta"]
		return format(L["Fabrica %s"], n)
	elseif tipo == "oficio" then
		local C = Cl()
		local n = C and C.NombreOficio and C.NombreOficio(o.oficio) or L["tu oficio"]
		return format(L["Sube %s a %d"], n, tonumber(o.rango) or 1)
	elseif tipo == "subir" then
		return format(L["Llega a nivel %d"], tonumber(o.nivel) or 1)
	end
	return L["Sigue la ruta"]
end
P.Texto = texto

-- U50: por qué va así este paso (una línea).
local POR = {
	aceptar = "La tomas ahora que pasas por aquí: así no vuelves por ella.",
	hacer = "Sus objetivos quedan en el camino de la ruta.",
	entregar = "Aquí la entregas: ganas su experiencia y se abren las que siguen.",
	ir = "Para llegar a lo que sigue de la ruta.",
	volar = "Volar es más rápido que ir a pie hasta allá.",
	barco = "Es el camino más corto a lo que sigue.",
	piedra = "Tu piedra te regresa en segundos.",
	fijar = "Así tu piedra te trae aquí, cerca de lo que sigue.",
	entrenar = "Tienes hechizos nuevos que aprender.",
	comprar = "Lo vas a necesitar más adelante.",
	subir = "Lo que sigue pide más nivel: estas misiones te lo dan.",
}
local function porQue(paso, o)
	if type(paso.por) == "string" and paso.por ~= "" then return paso.por end
	if not o then return nil end
	if o.tipo == "entregar" and o.mision then
		local d = AD()
		-- (1.5.0, carga contra la 1.4.6: AD.Siguientes arma de una vez el índice al revés de
		-- todas las misiones, ~32 MB, y la vista del paso que sigue lo pedía al entrar. Solo si
		-- ya está armado; si no, el «por qué» de siempre.)
		local listo = d and (not d.IndicesListos or d.IndicesListos())
		local sig = listo and d.Siguientes and d.Siguientes(o.mision)
		if type(sig) == "table" and #sig > 0 then
			return M.Plural(#sig, L["Aquí la entregas y abre %d misión más."], L["Aquí la entregas y abre %d misiones más."])
		end
	end
	local k = o.tipo == "piedra" and o.fijar and "fijar" or o.tipo
	return POR[k] and L[POR[k]] or nil
end
P.PorQue = porQue

-- espejo del motor viejo (puente 1.5.0; se va en la 1.5.2)
-- 1.5.0 (oleada 3): la experiencia que falta para llegar al nivel `meta` | nil
-- (lo de tu barra y, si está más arriba, cada nivel de en medio de M.XP).
function P.XPFalta(meta)
	meta = tonumber(meta)
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"))
	local xp = N.LeerNumero(UnitXP and UnitXP("player"))
	local xpMax = N.LeerNumero(UnitXPMax and UnitXPMax("player"))
	if not (meta and nivel and xp and xpMax) or xpMax <= 0 or meta <= nivel then return nil end
	local falta = math.max(0, xpMax - xp)
	for l = nivel + 1, meta - 1 do
		local n = M.XP and M.XP.Nivel(l)
		if not n then return nil end
		falta = falta + n
	end
	return falta
end

local T_VIEJO = { aceptar = "accept", hacer = "complete", entregar = "turnin", ir = "goto", volar = "fly", barco = "boat",
	piedra = "hearth", entrenar = "train", comprar = "buy", subir = "level", juntar = "collect", fabricar = "craft",
	oficio = "skill", nota = "note" }
local E_VIEJO = { hecha = "done", abierta = "active", pendiente = "pending", omitida = "skipped", na = "na", fallida = "failed" }
local P_VIEJO = { vivo = "current", hecho = "done", pendiente = "upcoming", omitido = "skipped", na = "na", opcional = "upcoming" }
P.T_VIEJO = T_VIEJO

function G.Vista(i)
	local a = G.Actual()
	i = tonumber(i)
	if not (a and i and a.pasos[i]) then return nil end
	P.Evaluar()
	local v = P.vistas[i]
	if v then return v end
	local paso = a.pasos[i]
	local g = P.DeGuia(a.id)
	local c, x, y = aqui()
	local est = ev.estados[i] or "pendiente"
	local metas = {}
	local actual, fallidaEn
	for j, o in ipairs(paso.objetivos) do
		local e, cur, max, motivo = estadoObjetivo(o, g, paso, j)
		local m = {}
		for k, val in pairs(o) do m[k] = val end
		m.indice, m.estado, m.hecho, m.motivo = j, e, e == "hecha", motivo
		if cur and max then m.avance = { cur = cur, max = max } end
		if e == "fallida" then
			-- 1.5.1: la flecha a quien la da (abandonarla y tomarla de nuevo)
			local p = P.Lugar({ tipo = "aceptar", mision = o.mision }, c, x, y)
			if p then
				m.mundo = p
				m.mapa, m.x, m.y = P.EnMapa(p)
			end
			m.fallida = true
		elseif e ~= "na" and e ~= "hecha" and e ~= "omitida" then
			local p, objeto = P.Lugar(o, c, x, y)
			if p then
				m.mundo = p
				m.mapa, m.x, m.y = P.EnMapa(p)
				if objeto and not m.objetoMundo then m.objetoMundo = objeto end
			end
		end
		-- de élite: si lo que hay que matar es de élite (los datos de Alfa), mejor en grupo
		if o.tipo == "hacer" and o.mision and e ~= "na" and e ~= "hecha" and not m.grupo then
			m.grupo = P.Grupo(o.mision)
		end
		if o.tipo == "aceptar" and o.mision then
			local d = AD()
			local mi = mision(d, o.mision)
			m.nivel = mi and mi.min or nil
		end
		m.texto = texto(o, m.mapa)
		if e == "fallida" then
			m.textoMision = m.texto
			m.texto = L["Fallaste: abandónala y tómala de nuevo"]
			local t = nombreMision(o.mision)
			if t then m.detail = format(L["%s falló. Abandónala desde tu registro y vuelve a tomarla con quien te la dio."], comillas(t)) end
		end
		-- a quién hay que matar o con quién hablar (ids de los datos de Alfa y su nombre, si se sabe)
		if o.tipo == "hacer" and o.mision and not m.pnjs then
			local d = AD()
			local mi = mision(d, o.mision)
			local lst = mi and mi.objetivos or {}
			local k, pnjs = 0, nil
			for ii = 1, #lst - 1, 3 do
				k = k + 1
				if lst[ii] == 1 and (not o.partes or o.partes[1] == k or o.parte == k) then
					pnjs = pnjs or {}
					pnjs[#pnjs + 1] = lst[ii + 1]
				end
			end
			m.pnjs = pnjs
			if pnjs and not m.pnj then m.pnj = pnjs[1] end
		end
		if m.pnj and not m.nombre then m.nombre = nombrePnj(m.pnj) end
		if o.tipo == "hacer" and e ~= "na" then
			local objs = objetivos(o.mision)
			if objs then
				m.lineas = {}
				for _, ob in ipairs(objs) do m.lineas[#m.lineas + 1] = { texto = ob.text, hecho = ob.finished } end
			end
		end
		-- (una fallida va primero: hasta tomarla de nuevo no se puede seguir con ella)
		if e == "fallida" and not fallidaEn then fallidaEn = j end
		if e == "abierta" and not actual then actual = j end
		m.plegada = e == "na" or nil
		-- espejo
		m.index, m.t, m.status, m.text, m.quest, m.npc, m.item = j, T_VIEJO[o.tipo], E_VIEJO[e], m.texto, o.mision, o.pnj, o.objeto
		m.map, m.optional, m.note = m.mapa, o.opcional and true or false, o.nota
		m.progress = m.avance and { cur = m.avance.cur, max = m.avance.max, kind = "count" } or nil
		-- 1.5.0 (oleada 3): para la placa de llegada de la flecha, el nivel de una meta
		-- «subir» y la experiencia que falta (M.XP, la tabla de niveles de Alfa).
		if o.tipo == "subir" then
			m.level = o.nivel
			m.xpLeft = P.XPFalta(o.nivel)
		end
		m.tickable = o.tipo ~= "nota" and e ~= "na"
		-- (los otros lugares de un objetivo de área, como los puso Rutas: { x, y, r } en su mapa)
		m.spots = type(o.spots) == "table" and o.spots or nil
		m.ticked = g and g.marcas[paso.clave .. "#" .. j] or nil
		m.unavailableText = (e == "na" and motivo == "raza" and L["No es para tu raza"]) or (e == "na" and motivo == "clase" and L["No es para tu clase"]) or nil
		metas[j] = m
	end
	if fallidaEn then actual = fallidaEn end
	if not actual then
		for j, m in ipairs(metas) do if m.estado == "pendiente" then actual = j break end end
	end
	local cab = metas[actual or 1]
	-- el título: quien está en todas (si se sabe su nombre) o lo de ahora
	local titulo = paso.titulo
	if not titulo then
		local pnj
		for _, o in ipairs(paso.objetivos) do
			if o.pnj and (pnj == nil or pnj == o.pnj) then pnj = o.pnj else pnj = false break end
		end
		titulo = (pnj and nombrePnj(pnj)) or (cab and cab.texto) or L["Sigue la ruta"]
	end
	v = {
		indice = i, texto = titulo, tipo = cab and cab.tipo or nil, estado = est, objetivos = metas, metas = metas,
		actual = actual, seccion = paso.seccion, nota = paso.nota, por = porQue(paso, cab and paso.objetivos[cab.indice]),
		mapa = cab and cab.mapa, x = cab and cab.x, y = cab and cab.y, clave = paso.clave, extra = paso.extra,
		dialogo = paso.dialogo or (cab and paso.objetivos[cab.indice] and paso.objetivos[cab.indice].dialogo) or nil,
		omitido = est == "omitido",
		-- espejo
		index = i, title = titulo, note = paso.nota, status = P_VIEJO[est], goals = metas,
		current = (est == "vivo") and actual or nil, skipped = est == "omitido", live = ev.vivo, why = nil,
	}
	P.vistas[i] = v
	return v
end

function G.PasoVivo()
	local i = P.Vivo()
	if not i then return nil end
	return i, G.Vista(i)
end

---------------------------------------------------------------------------
-- Una misión que tomaste siguiendo la guía y salió de tu registro sin entregarla
---------------------------------------------------------------------------
function G.Perdida()
	local a = G.Actual()
	if not a then return nil end
	local g = P.DeGuia(a.id)
	if not (g and type(g.tomadas) == "table") then return nil end
	P.Evaluar()
	for q in pairs(g.tomadas) do
		if not hecha(q) and not enMision(q) and not P.estado.omitidas[q] then
			return q, nombreMision(q)
		end
	end
	return nil
end

function G.ResponderPerdida(q, respuesta)
	q = tonumber(q)
	local a = G.Actual()
	local g = a and P.DeGuia(a.id)
	if not (q and g and type(g.tomadas) == "table") then return false end
	g.tomadas[q] = nil
	if respuesta == "sacar" then G.OmitirMision(q, true) end
	P.Pedir(true)
	return true
end
