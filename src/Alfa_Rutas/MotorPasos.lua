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
local ISLA = 2991 -- 1.5.6 (F3): la Isla Zephras, donde empieza el Skyborne (un mapa propio de Forever)
P.ISLA = ISLA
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
-- 1.5.5 (PL7): «aprender» una receta (hechizo; receta = el objeto que la enseña, linea =
-- su oficio): hecha cuando la sabes. Antes era una nota que nunca se cerraba.
DE_TIPO.aprender = "R"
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
		elseif c == "v" then
			-- 1.5.6 (G5): «S47v44,48=0,x,y,r»: caza ahí, criaturas de nivel 44 a 48
			a, b, x, y = resto:find("^v(%d+),(%d+)", i)
			if a then o.criaturas = { tonumber(x), tonumber(y) } end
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
		local id = o.mision or o.nodo or o.transporte or (o.tipo == "aprender" and o.hechizo) or o.objeto or o.nivel or o.oficio or o.hechizo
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
	local nivel -- 1.5.9b: el nivel al que el plan llega a esa zona («Z1440 20»)
	for linea in texto:gmatch("[^\r\n]+") do
		linea = linea:match("^%s*(.-)%s*$")
		if linea ~= "" and linea:sub(1, 2) ~= "--" then
			local z, n = linea:match("^Z(%d+)%s*(%d*)")
			if z then
				seccion, nivel = tonumber(z), tonumber(n)
			else
				local paso = { objetivos = {}, seccion = seccion, nivelPlan = nivel }
				for tok in linea:gmatch("%S+") do
					local o = P.LeerObjetivo(tok)
					if o then
						if o.raro then raros = raros + 1 end
						if o.lugar then o.lugar.zona = seccion end -- (dos mapas se enciman en su orilla: manda la zona de la guía)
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

-- 1.7.4: una guía rehecha (las guías 1-60 se piensan de nuevo) no pierde lo que omitiste. Lo omitido va por la clave de
-- cada paso (lo que hace); si un paso omitido ya no existe así, lo que hacía con misiones (aceptar, hacer, entregar)
-- pasa a los pasos de ahora que lo hagan: entero si todo lo suyo estaba omitido, y si no, meta por meta. Ir, volar o la
-- piedra se repiten en una ruta: esos solo con su misma clave. Lo de los pasos que ya no existen se borra.
-- Solo las guías de nivel («a/humano/3»): las que Alfa arma al momento (tu ruta, «Cerrar mis misiones»...) cambian de
-- pasos a propósito y lo suyo se queda como está.
local function heredarOmitidos(id, pasos)
	if type(id) ~= "string" or not id:match("^[ah]/%l+/%d+$") then return end
	local db = rawget(_G, "AlfaCharDB")
	local e = type(db) == "table" and type(db.guia) == "table" and db.guia
	local g = e and type(e.guias) == "table" and e.guias[id]
	local om = type(g) == "table" and type(g.omitidos) == "table" and g.omitidos
	if not (om and next(om)) then return end
	local hay = {}
	for _, s in ipairs(pasos) do hay[s.clave] = true end
	local entero, meta, viejas = {}, {}, nil
	for k, v in pairs(om) do
		local base, j = nil, nil
		if v == true and type(k) == "string" then base, j = k:match("^(.-)#(%d+)$") base = base or k end
		if base and not hay[base] then
			viejas = viejas or {}
			viejas[#viejas + 1] = k
			j = tonumber(j)
			local i = 0
			for t in (base:gsub("~%d+$", "")):gmatch("[^%.]+") do
				i = i + 1
				if DE_MISION[LETRA[t:sub(1, 1)] or ""] and t:match("^%u%d+$") then
					if not j then entero[t] = true elseif j == i then meta[t] = true end
				end
			end
		end
	end
	if not viejas then return end
	for _, s in ipairs(pasos) do
		if not om[s.clave] then
			local ts, todas = {}, true
			for t in (s.clave:gsub("~%d+$", "")):gmatch("[^%.]+") do
				ts[#ts + 1] = t
				if not entero[t] then todas = false end
			end
			if todas and #ts > 0 then
				om[s.clave] = true
			else
				for j, t in ipairs(ts) do if entero[t] or meta[t] then om[s.clave .. "#" .. j] = true end end
			end
		end
	end
	for _, k in ipairs(viejas) do om[k] = nil end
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
	heredarOmitidos(id, pasos)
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
	juego.entregadas = C and C.Entregadas or nil -- (1.7.0: lo recién entregado, aunque el juego aún no lo marque)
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
	if cs then
		local e = juego.entregadas
		return cs[q] == true or (e ~= nil and e[q] ~= nil)
	end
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

-- 1.5.5 (PL12): cuántos tienes, en bolsas Y en el banco (lo mismo que cuenta la nota del
-- paso, Oficios.Aqui: AlfaBolsas recuerda el banco aunque no esté abierto). Antes solo las
-- bolsas: con 41 Serviolas en el banco, «Junta 41» seguía en 0/41.
-- -> total, en bolsas, en el banco
local function cuantos(item)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Cuantos) == "function" then
		local ok, total, bolsas, banco = pcall(B.Cuantos, item)
		if ok and type(total) == "number" then
			return total, tonumber(bolsas) or total, tonumber(banco) or 0
		end
	end
	local C = juego.C
	if not (C and C.CuantosObjetos) then return 0, 0, 0 end
	local b = N.LeerNumero(C.CuantosObjetos(item), 0) or 0
	local t = N.LeerNumero(C.CuantosObjetos(item, true), b) or b
	if t < b then t = b end
	return t, b, t - b
end
P.Cuantos = cuantos

-- 1.5.5 (PL7): ¿ya sabes esta receta? Del juego (N.Cliente.ConoceHechizo: el libro de
-- hechizos o la ventana del oficio) y, si no, de lo que Comercio leyó de tu ventana de
-- oficio (AlfaComercio.CatalogoRecetas, «sabe»; una vez cada 10 s por oficio). Lo sabido
-- se guarda en la sesión (se olvida si cambian tus oficios).
local sabidas, catalogos = {}, {}
local function sabeReceta(hechizo, linea)
	hechizo = tonumber(hechizo)
	if not hechizo then return false end
	if sabidas[hechizo] then return true end
	local C = Cl()
	if C and C.ConoceHechizo then
		local ok, si = pcall(C.ConoceHechizo, hechizo)
		if ok and si then sabidas[hechizo] = true return true end
	end
	linea = tonumber(linea)
	local Co = rawget(_G, "AlfaComercio")
	if linea and type(Co) == "table" and type(Co.CatalogoRecetas) == "function" then
		local ahora = GetTime and GetTime() or 0
		local c = catalogos[linea]
		if not c or ahora - c.t > 10 then
			c = { t = ahora, set = {} }
			local ok, lista = pcall(Co.CatalogoRecetas, linea)
			for _, r in ipairs(ok and type(lista) == "table" and lista or {}) do
				if type(r) == "table" and r.sabe and tonumber(r.spell) then c.set[tonumber(r.spell)] = true end
			end
			catalogos[linea] = c
		end
		if c.set[hechizo] then sabidas[hechizo] = true return true end
	end
	return false
end
P.SabeReceta = sabeReceta
-- (todo: el banco; solo lo sabido: al cambiar tus oficios, por si olvidaste uno)
function P.OlvidarRecetas(todo)
	sabidas = {}
	if todo then catalogos = {} end
end
local function rango(linea)
	local C = juego.C
	if not (C and C.RangoOficio) then return nil end
	local r = C.RangoOficio(linea)
	return N.LeerNumero(r, nil)
end
-- 1.5.5: la habilidad y el TOPE (el 2.º valor: 75, 150, 225, 300) de un oficio.
local function rangoYTope(linea)
	local C = juego.C
	if not (C and C.RangoOficio) then return nil end
	local r, t = C.RangoOficio(linea)
	return N.LeerNumero(r, nil), N.LeerNumero(t, nil)
end
-- El tope de cada rango de oficio (1 Aprendiz ... 4 Artesano; OficiosDatos.lua D.RANGOS).
local TOPE_RANGO = { 75, 150, 225, 300 }
P.TOPE_RANGO = TOPE_RANGO
local RANGOS = { "Aprendiz", "Oficial", "Experto", "Artesano" } -- (sus nombres, L[...])
-- ¿Ya aprendiste el rango n de ese oficio? (n = 1..4; un número mayor es un tope)
local function rangoAprendido(linea, n)
	local r, t = rangoYTope(linea)
	if not r then return false end -- (aún no tienes el oficio)
	if n <= 1 then return true end
	local falta = TOPE_RANGO[n] or n
	return (t or 0) >= falta
end
P.RangoAprendido = rangoAprendido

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

-- 1.5.9: misiones que piden algo que solo fabrica un oficio (nadie lo vende ni lo suelta). Sin
-- ese oficio, y sin traerlo ya, no son para ti: ni esa ni las que siguen de ella. Antes la guía
-- 30–40 de los humanos empezaba por una capa de peletería. Son todas las de las guías de nivel
-- (lo vigila prueba_159_bugs_fabrica.lua).
-- [misión] = { objeto, cuántos, oficio, habilidad } | la misión de la que depende
local SOLO_FABRICA = {
	[565] = { 3719, 1, 165, 150 }, -- una capa (Peletería 150)
	[515] = { 3388, 1, 171, 125 }, -- una poción (Alquimia 125)
	[517] = 515, [524] = 515,
}
P.SOLO_FABRICA = SOLO_FABRICA
local function laPuedeFabricar(q)
	local s = SOLO_FABRICA[q]
	if type(s) == "number" then q, s = s, SOLO_FABRICA[s] end
	if hecha(q) or lista(q) or cuantos(s[1]) >= s[2] then return true end
	local r = rango(s[3])
	return r ~= nil and r >= s[4]
end

-- 1.5.9: «Saltar las misiones grises» (behavior.skipGrey, apagado de fábrica) no hacía nada. De tu
-- guía de nivel, las que ya no dan experiencia quedan fuera, menos las de tu clase, las que ya
-- llevas o hiciste (aplica) y las que otra que no es gris pide antes.
local grises -- { [misión] = true } | nil (P.Evaluar lo pone al día)
local grisesDe = {}
local function ponerGrises(a, d)
	grises = nil
	if not d or not d.NivelGris or N.Ajuste("behavior.skipGrey") ~= true or P.OficioDe(a.id)
		or (M.Guias and M.Guias.Especial and M.Guias.Especial(a.id)) then return end
	if grisesDe.pasos == a.pasos and grisesDe.nivel == juego.nivel then grises = grisesDe.t return end
	local tope, t, piden = d.NivelGris(juego.nivel), {}, {}
	for q in pairs(P.IndiceMisiones(a)) do
		local m = mision(d, q)
		local nv = m and tonumber(m.nivel)
		if nv and nv > 0 and nv <= tope and not (m.clases and m.clases > 0) then t[q] = true else piden[#piden + 1] = q end
	end
	-- (lo que piden las que se quedan, y lo que piden esas)
	local i = 1
	while piden[i] do
		local m = mision(d, piden[i])
		local function pide(q)
			if t[q] then t[q] = nil piden[#piden + 1] = q end
		end
		for _, q in ipairs(m and m.antes or {}) do pide(q < 0 and -q or q) end
		for _, q in ipairs(m and m.activaAntes or {}) do pide(q) end
		for _, l in ipairs(m and m.antesUna or {}) do for _, q in ipairs(l) do pide(q) end end
		i = i + 1
	end
	grisesDe.pasos, grisesDe.nivel, grisesDe.t = a.pasos, juego.nivel, t
	grises = t
end

-- 1.5.9b: una guía de nivel sigue al jugador (AlDia.lua). Lo que ya no puedes o no te conviene hacer queda fuera
-- solo, sin preguntar: una misión gris (o casi) que no llevas, y la que depende de otra que no hiciste y que esta
-- guía no toma. Si la tomas por tu cuenta, vuelve. Se mira misión por misión y se guarda lo que dura una evaluación.
local camino = { memo = {} } -- { idx, pasos, omitidos, omitidas, gris, d } mientras la guía activa te sigue
local function alcanzable(q)
	local v = camino.memo[q]
	if v ~= nil then return v end
	if hecha(q) then return true end
	local memo, d = camino.memo, camino.d
	local m = mision(d, q)
	local nv = m and tonumber(m.nivel)
	if not (nv and nv > 0) or (m.clases and m.clases > 0) then nv = nil end -- (las de tu clase, siempre)
	if enMision(q) then
		v = (nv and nv <= camino.gris and not lista(q)) and "gris" or true
		memo[q] = v
		return v
	end
	memo[q] = "previas" -- (mientras se mira: una cadena en círculo no da vueltas)
	v = "previas"
	if not camino.omitidas[q] and misionParaTi(q, d) == true and (not SOLO_FABRICA[q] or laPuedeFabricar(q)) then
		for _, r in ipairs(camino.idx[q] or {}) do
			local clave = r[2] == "aceptar" and camino.pasos[r[1]].clave
			if clave and not (camino.omitidos and (camino.omitidos[clave] or camino.omitidos[clave .. "#" .. r[3]])) then
				v = true
				break
			end
		end
	end
	if v == true and nv and nv <= camino.gris + (juego.nivel >= 10 and 1 or 0) then v = "gris" end -- (al empezar, nada sobra: cada cadena abre la que sigue)
	if v == true and m then
		for _, a in ipairs(m.antes or {}) do
			if alcanzable(a < 0 and -a or a) ~= true then v = "previas" break end
		end
		for _, l in ipairs(v == true and m.antesUna or {}) do
			local una = false
			for _, a in ipairs(l) do if alcanzable(a) == true then una = true break end end
			if not una then v = "previas" break end
		end
	end
	memo[q] = v
	return v
end
P.Alcanzable = function(q) return not camino.idx or alcanzable(q) == true end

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
		if SOLO_FABRICA[q] and not hecha(q) and not laPuedeFabricar(q) then return false, "oficio" end
		if grises and grises[q] and not hecha(q) and not enMision(q) then return false, "gris" end
		-- (2.0.0: lo que en esta vuelta ya se vio que sí se puede, no se vuelve a preguntar)
		if camino.idx and camino.memo[q] ~= true and not hecha(q) and not camino.omitidas[q] then
			local a = alcanzable(q)
			if a ~= true then return false, a end
		end
	end
	return true
end

-- 1.5.6 (G7): «Habla con el maestro de vuelo» (un «ir» con un PNJ de vuelos) ya está hecho si
-- conoces un vuelo a menos de VUELO_YD de ahí (N.Viaje sabe tus vuelos: AlfaCharDB.alfaViaje).
-- Antes se cumplía solo al llegar, aunque ya lo tuvieras: 30 pasos de más por ruta.
local VUELO_YD = 120
local vuelos = { gen = nil, puntos = {} }
local function vueloConocido(o)
	local p = o.lugar
	if not (p and p.c and p.wx and o.pnj) then return false end
	local d = AD()
	local i = d and d.Info and d.Info(o.pnj)
	if not (i and i.es and i.es.vuelos) then return false end
	if vuelos.gen ~= juego.gen then
		vuelos.gen, vuelos.puntos = juego.gen, {}
		local V = N.Viaje
		local con = V and V.NodosConocidos and V.NodosConocidos()
		for id in pairs(con or {}) do
			local nd = V.Nodo and V.Nodo(id)
			if nd and nd.c and nd.wx and nd.wy then vuelos.puntos[#vuelos.puntos + 1] = nd end
		end
	end
	for _, nd in ipairs(vuelos.puntos) do
		if nd.c == p.c and (nd.wx - p.wx) ^ 2 + (nd.wy - p.wy) ^ 2 <= VUELO_YD * VUELO_YD then return true end
	end
	return false
end
P.VueloConocido = vueloConocido

-- estado de un objetivo: "hecha" | "abierta" | "pendiente" | "omitida" | "fallida" | "na", cur, max
-- ("fallida", 1.5.1: una misión de tu registro que falló; detiene el paso como una abierta)
-- (g = lo guardado de la guía, paso, j = su número; cx, el de P.Evaluar o nil)
local function estadoObjetivo(o, g, paso, j, cx)
	local ok, motivo = aplica(o, cx)
	if not ok then return "na", nil, nil, motivo end
	local conMarcas
	if cx then conMarcas = cx.marcas
	else conMarcas = g and (next(g.marcas) or next(g.omitidos) or (type(g.juntado) == "table" and next(g.juntado))) end
	if conMarcas then
		local ks = paso.ks
		if not ks then ks = {} paso.ks = ks end
		local k = ks[j]
		if not k then k = paso.clave .. "#" .. j ks[j] = k end
		if g.marcas[k] then return "hecha" end
		if g.omitidos[k] then return "omitida" end
		-- 1.5.5 (PL1): un material que ya juntaste cuando su paso quedó hecho sigue hecho
		-- mientras sigas avanzando (gastarlo al fabricar no regresa la guía a ese paso)
		local jt = type(g.juntado) == "table" and g.juntado[k]
		if jt and (juego.avance or 0) >= jt then
			local n = tonumber(o.cuantos) or 1
			return "hecha", n, n
		end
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
		-- 1.5.5 (PL7): comprar la receta que ya sabes: hecha (el libro se gasta al usarlo)
		if o.ensena and sabeReceta(o.ensena, o.linea) then return "hecha", n, n end
		local tengo = o.objeto and cuantos(o.objeto) or 0
		if tengo >= n then return "hecha", min(tengo, n), n end
		return "abierta", tengo, n
	elseif tipo == "aprender" then
		-- 1.5.5 (PL7): aprender una receta: hecha cuando la sabes
		if sabeReceta(o.hechizo, o.linea or juego.oficioGuia) then return "hecha" end
		return "abierta"
	elseif tipo == "entrenar" and o.oficio then
		-- 1.5.5: o.rango es el NÚMERO de rango (1..4), no una habilidad. Antes se comparaba
		-- tu habilidad (225) con él (4) y «Rango Artesano» salía hecho con tu tope en 225:
		-- la guía seguía sin decirte a dónde ir a aprenderlo. Hecho = tu tope ya es el suyo.
		local n = tonumber(o.rango) or 1
		if rangoAprendido(o.oficio, n) then return "hecha" end
		return "abierta"
	elseif tipo == "oficio" then
		local r = rango(o.oficio)
		local n = tonumber(o.rango) or 1
		if r and r >= n then return "hecha" end
		return "abierta", r, n
	end
	if tipo == "ir" and o.pnj and vueloConocido(o) then return "hecha" end
	-- ir, volar, barco, piedra, entrenar tu clase, fabricar sin objeto, nota: se logran
	-- (MotorFlecha.lua) o se marcan a mano
	return "abierta"
end
P.EstadoObjetivo = estadoObjetivo

local HECHA = { hecha = true, omitida = true }

-- 1.5.5 (PL1): las metas de material (lo que se compra, se junta o se fabrica para luego).
local function esMaterial(o)
	return o.objeto ~= nil and (o.tipo == "comprar" or o.tipo == "juntar" or (o.tipo == "fabricar" and not o.hastaRango))
end
P.EsMaterial = esMaterial

-- 1.5.9b: el viaje no es una meta. Volar, tomar el barco o usar la piedra es cómo llegas a lo que sigue, y eso ya lo
-- planea N.Viaje desde donde estás: no detiene la guía ni es el paso de ahora (antes un «Vuela a Forjaz» seguía ahí
-- aunque lo de Forjaz ya estuviera hecho). En una guía de nivel tampoco detiene el maestro de vuelo ni la posada: si
-- te quedan de paso, se ofrecen (AlDia.lua, G.Cerca).
local VIAJE = { volar = true, barco = true, piedra = true }
local function deViaje(o, deNivel)
	if o.tipo == "ir" then return deNivel end
	if not VIAJE[o.tipo] then return false end
	return deNivel or not o.fijar
end
P.DeViaje = deViaje
local function soloViaje(paso)
	local v = paso.soloViaje
	if v == nil then
		v = true
		for _, o in ipairs(paso.objetivos) do if not deViaje(o, true) then v = false break end end
		paso.soloViaje = v
	end
	return v
end
P.SoloViaje = soloViaje

-- 1.5.9b: qué tan a la mano está una meta que falta en una guía que te sigue (AlDia.lua escoge con esto):
--   5 se puede ya y es de tu nivel; 4 igual, pero sus criaturas te quedan altas; 3 se puede, pero ya casi no da;
--   2.5 (1.9.9) se puede, pero es más peligroso de lo que elegiste (Tranquilo): lo último; 2 subir de nivel cazando; 1 espera a que subas, o a que termines su misión; 0 espera a otra cosa
P.DIF_BAJA, P.DIF_ALTA, P.DIF_TOPE = 7, 2, 4 -- niveles
local function aLaMano(o, e, motivo, d, paso)
	local t, q = o.tipo, o.mision
	if t == "subir" then return 2 end
	if not (q and DE_MISION[t]) then return 5 end
	if e == "pendiente" then
		return (motivo == "nivel" or (t == "entregar" and enMision(q))) and 1 or 0
	end
	local m = mision(d or nil, q)
	local nv = m and tonumber(m.nivel)
	if not (nv and nv > 0) then return 5 end
	local dif = juego.nivel - nv
	if dif > P.DIF_BAJA and not (m.clases and m.clases > 0) then return 3 end
	if t == "entregar" then return 5 end
	if dif < -P.DIF_TOPE then return 1 end
	-- 1.9.9 (8): el peligro que elegiste también manda aquí (Pt.Modo)
	if juego.peligro == "tranquilo" and M.AlDia.Arriesga(paso, q, nv, juego.nivel) then return M.AlDia.CALMA end
	if juego.peligro == "arriesgado" then return 5 end
	return (t == "hacer" and dif < -P.DIF_ALTA) and 4 or 5
end

-- -> estado del paso ("hecho" | "omitido" | "na" | "pendiente"), firme, porMetas, cuántas metas hechas, qué tan a la mano
-- (porMetas, 1.5.5: hecho porque sus metas se cumplieron, no por tu habilidad ni el rango)
-- (los pasos ya revisados una vez: tabla con su lista de metas; no se vuelve a mirar el tipo)
-- (sig: el paso que sigue, para la nota que abre un tramo: PL1)
local BIEN_ARMADO = setmetatable({}, { __mode = "k" })
local function estadoPaso(paso, g, cx, sig)
	if not BIEN_ARMADO[paso] then
		if type(paso) ~= "table" or type(paso.objetivos) ~= "table" then return "na", false end
		BIEN_ARMADO[paso] = true
	end
	local objs = paso.objetivos
	-- 1.5.5: un paso de rango de oficio: con el rango aprendido, hecho (subir de nivel,
	-- comprar el libro o tomar su misión eran el camino; un libro ya leído no está en
	-- tus bolsas y el paso no debe volver a abrirse por eso)
	local rm = paso.rangoMeta
	if rm == nil then
		rm = false
		for _, o in ipairs(objs) do
			if o.tipo == "entrenar" and o.oficio and tonumber(o.rango) then rm = o break end
		end
		paso.rangoMeta = rm
	end
	if rm then
		if rangoAprendido(rm.oficio, tonumber(rm.rango)) then return "hecho", false end
		-- 1.5.5 (PL5): sin el rango, la meta del rango manda: el «hasta N» que el paso heredó
		-- del tramo de antes (Minería 150/150) ya no lo da por hecho.
	else
		-- un paso de oficio «hasta rango N»: con tu oficio ahí, hecho (aunque falte lo demás)
		local h = paso.hastaOficio
		if h and type(h) == "table" and h[1] and h[2] then
			local r = rango(h[1])
			if r and r >= h[2] then return "hecho", false end
		end
	end
	if cx then
		if cx.omitidos and cx.omitidos[paso.clave] then return "omitido" end
	elseif g and g.omitidos[paso.clave] then return "omitido" end
	local aplican, abiertas, omitidas, requeridas, hechas, firme = 0, 0, 0, 0, 0, true
	local mano, deNivel = 0, cx ~= nil and cx.deNivel
	local hayNoNota = paso.hayNoNota
	if hayNoNota == nil then
		hayNoNota = false
		for _, o in ipairs(objs) do if o.tipo ~= "nota" then hayNoNota = true break end end
		paso.hayNoNota = hayNoNota
	end
	-- 1.5.5 (PL1): en una guía de oficio, un paso que solo trae una nota y abre un tramo
	-- (se salta con una habilidad más alta que la del paso que sigue: «Tus materiales para
	-- 225–300 · Nada que comprar ni juntar: sigue al siguiente paso.» antes de «Haz Serviola
	-- hasta 266») no detiene la guía: antes se quedaba ahí hasta 300. Cualquier otra nota
	-- sola se marca con su casilla (G.Vista: tickable).
	local h = paso.hastaOficio
	local hs = type(sig) == "table" and sig.hastaOficio
	if not hayNoNota and cx and cx.oficio and type(h) == "table" and type(hs) == "table" and h[1] == hs[1]
		and (tonumber(h[2]) or 0) > (tonumber(hs[2]) or 0) then
		return "hecho", false
	end
	for j = 1, #objs do
		local o = objs[j]
		local e, _, _, motivo = estadoObjetivo(o, g, paso, j, cx)
		if e ~= "na" then
			aplican = aplican + 1
			if e == "omitida" then omitidas = omitidas + 1 elseif e == "hecha" then hechas = hechas + 1 end
			-- una nota junto a otras metas no detiene el paso
			local requerida = not o.opcional and not (o.tipo == "nota" and hayNoNota) and (o.mision or not ((sig or deNivel) and deViaje(o, deNivel)))
			if requerida then requeridas = requeridas + 1 end
			if not HECHA[e] and requerida then
				abiertas = abiertas + 1
				if deNivel and mano < 5 then
					local k = aLaMano(o, e, motivo, cx.d, paso)
					if k > mano then mano = k end
				end
			end
		end
		if firme and not (o.mision and DE_MISION[o.tipo] and hecha(o.mision)) then firme = false end
	end
	if aplican == 0 then return "na", false end
	-- (1.5.5: cuántas metas ya están hechas: si cambia en el paso vivo, la flecha se mira)
	if abiertas > 0 then return "pendiente", false, nil, hechas + omitidas, mano end
	-- solo metas opcionales y ninguna hecha: no detiene ni cuenta
	if requeridas == 0 and hechas == 0 and omitidas < aplican then return "opcional", false end
	if omitidas == aplican then return "omitido", false end
	return "hecho", firme, true
end

-- 1.5.5 (PL1): el paso de materiales quedó hecho con todo en tus bolsas (o tu banco): sus
-- metas de material quedan hechas mientras sigas avanzando (tu habilidad del oficio de la
-- guía, o tu nivel), aunque gastes lo juntado al fabricar. Se guarda por meta (P.DeGuia().juntado).
local function guardarJuntado(a, paso, g)
	local con = paso.conMaterial
	if con == nil then
		con = false
		for _, o in ipairs(paso.objetivos) do if esMaterial(o) then con = true break end end
		paso.conMaterial = con
	end
	if not con then return end
	local gg = g or P.DeGuia(a.id, true)
	if type(gg.juntado) ~= "table" then gg.juntado = {} end
	for j, o in ipairs(paso.objetivos) do
		if esMaterial(o) then
			local k = paso.clave .. "#" .. j
			if not gg.juntado[k] and cuantos(o.objeto) >= (tonumber(o.cuantos) or 1) then
				gg.juntado[k] = juego.avance or 0
			end
		end
	end
end

---------------------------------------------------------------------------
-- Evaluar la guía activa
---------------------------------------------------------------------------
local ev = { id = nil, version = nil, estados = {}, firmes = {}, mano = {}, vivo = nil, hechos = 0, total = 0, gen = 0 }
P.ev = ev

-- 1.5.5: la línea del oficio de una guía de oficio (Oficios.lua le pone `oficio`), o nil.
function P.OficioDe(id)
	local g = id and P.guias and P.guias[id]
	local def = type(g) == "table" and g.def or nil
	return type(def) == "table" and tonumber(def.oficio) or nil
end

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
		-- (1.7.0: siempre a cero: al cerrar la última guía, P.Olvidar ya le quitó el id y su «4 de 142 pasos» se quedaba)
		ev.id, ev.pasos, ev.vivo, ev.hechos, ev.total = nil, nil, nil, 0, 0
		if next(ev.estados) then ev.estados, ev.firmes = {}, {} end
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
	-- 1.5.5: el oficio de la guía (las guías de oficio, Oficios.lua) y cuánto has avanzado
	-- (tu habilidad en él, o tu nivel): lo que vale para los materiales ya juntados (PL1).
	local oficio = P.OficioDe(a.id)
	juego.oficioGuia = oficio
	juego.avance = (oficio and (rango(oficio) or 0)) or juego.nivel
	local g = P.DeGuia(a.id)
	local antes, antesH = ev.vivo, ev.hechos
	local primera = not mismo -- (la primera vez que se mira esta guía: lo que mirabas se queda)
	local vivo, hechos, total = nil, 0, 0
	local vivoMetas -- (1.5.5: cuántas metas del paso vivo están hechas)
	local cambio = false
	local eraAntes -- (1.5.9b: el estado del que era el paso de ahora, por si deja de serlo)
	local cx = CX
	cx.d = AD() or false
	ponerGrises(a, cx.d)
	cx.marcas = (g and (next(g.marcas) or next(g.omitidos) or (type(g.juntado) == "table" and next(g.juntado)))) and true or false
	cx.omitidos = (g and next(g.omitidos)) and g.omitidos or false
	cx.omitidas = P.estado.omitidas
	cx.oficio = oficio or false
	-- 1.5.9b: una guía de nivel sigue al jugador: el paso de ahora no es el primero que falta, sino el que te toca por
	-- dónde estás, tu nivel y lo que llevas (P.ElegirPaso, AlDia.lua). Las demás (un plan, una ruta), en su orden.
	local Ad = M.AlDia
	cx.deNivel = Ad ~= nil and Ad.DeNivel(a.id)
	local sigue = cx.deNivel and Ad.Sigue(g)
	juego.peligro = sigue and M.ParaTi and M.ParaTi.Modo() or nil
	vaciar(camino.memo)
	if sigue and cx.d and cx.d.NivelGris then
		camino.idx, camino.pasos, camino.d = P.IndiceMisiones(a), a.pasos, cx.d
		camino.omitidos, camino.omitidas = cx.omitidos, cx.omitidas
		camino.gris = cx.d.NivelGris(juego.nivel) or 0
	else
		camino.idx = nil
	end
	local firmes, estados, mano = ev.firmes, ev.estados, ev.mano
	for i, paso in ipairs(a.pasos) do
		local e, m
		if firmes[i] then
			e = "hecho"
		else
			local firme, porMetas, nHechas
			e, firme, porMetas, nHechas, m = estadoPaso(paso, g, cx, a.pasos[i + 1])
			if firme then firmes[i] = true end
			-- (un paso que ya pasaste en orden: lo juntado para él queda juntado)
			if porMetas and (sigue or not vivo) then guardarJuntado(a, paso, g) end
			if e == "pendiente" and not vivo and (not sigue or i == antes) then vivoMetas = nHechas end
		end
		mano[i] = e == "pendiente" and m or nil
		-- (1.5.9b: el viaje no cuenta, ni lo que una guía que te sigue dejó atrás por tu nivel: si lo haces, suma)
		local cuenta = e ~= "na" and e ~= "opcional" and not (cx.deNivel and soloViaje(paso))
		if cuenta and e == "pendiente" and sigue and Ad.Atras(paso) then cuenta = false end
		if cuenta then
			total = total + 1
			if e == "hecho" or e == "omitido" then hechos = hechos + 1 end
		end
		if sigue then
			if i == antes and (e == "pendiente" or e == "opcional") then eraAntes, e = e, "vivo" end
		elseif e == "pendiente" and not vivo then
			vivo = i e = "vivo"
		end
		if estados[i] ~= e then cambio = true end
		estados[i] = e
	end
	if sigue then
		vivo = Ad.ElegirPaso(a, antes)
		if vivo ~= antes then
			if eraAntes then estados[antes] = eraAntes end
			if vivo then estados[vivo] = "vivo" end
			cambio = true
		end
	end
	cx.d, cx.omitidos, cx.omitidas, cx.oficio, cx.deNivel = false, false, false, false, false
	for i = #a.pasos + 1, #ev.estados do ev.estados[i], mano[i] = nil, nil end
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
			-- 1.5.9: ¿la hiciste, o solo la pasaste de nivel? (lo gris queda fuera solo: sin esto, abrir una guía vieja
			-- la daba por «terminada de principio a fin»)
			local suyos, si, no = 0, 0, 0
			for i, paso in ipairs(a.pasos) do
				if not soloViaje(paso) then
					suyos = suyos + 1
					if estados[i] == "hecho" then si = si + 1 elseif estados[i] == "omitido" then no = no + 1 end
				end
			end
			gg.completa = no == 0 and si > 0 and (not sigue or si >= suyos / 2)
			N.Emitir("ALFA_GUIA_FIN", a.id)
		end
	elseif vivo then
		local gg = P.DeGuia(a.id)
		if gg and gg.fin then gg.fin = nil end
	end
	-- la flecha, solo si algo pudo moverla: otro paso, otro estado, el registro cambió
	-- (un objetivo terminado cambia a dónde ir) o el destino ya no es el de la guía.
	-- 1.5.5 (PL7): o una meta del paso vivo se cumplió sin que cambie ningún paso (compraste,
	-- aprendiste la receta, juntaste lo de una meta): antes la flecha seguía en el vendedor.
	local gd = N.Diario and N.Diario() or nil
	local metasVivo = vivo ~= nil and vivo == antes and vivoMetas ~= ev.vivoMetas
	ev.vivoMetas = vivoMetas
	if P.Flecha and (vivo ~= antes or primera or cambio or metasVivo or gd ~= ev.diario or P.flechaSucia) then
		ev.diario = gd
		-- 1.9.1 (15): quien cambia de guía sin que nadie espere (Seguida.lua) la pide para el cuadro que sigue
		if P.flechaLuego then P.flechaSucia = true return end
		P.flechaSucia = nil
		P.Flecha()
	end
end

-- Qué pasos tocan cada misión (para QuiereMision): { [q] = { { i, tipo, meta }, ... } }
function P.IndiceMisiones(a)
	local idx = P.idxMisiones
	if idx and idx.pasos == a.pasos then return idx.t end
	local t = {}
	for i, paso in ipairs(a.pasos) do
		for j, o in ipairs(paso.objetivos or {}) do
			if o.mision then
				local l = t[o.mision]
				if not l then l = {} t[o.mision] = l end
				l[#l + 1] = { i, o.tipo, j }
			end
		end
	end
	P.idxMisiones = { pasos = a.pasos, t = t }
	return t
end

-- 1.5.9: ¿Alfa toma esta misión por ti, hablando con quien la da? (behavior.autoAccept, en
-- Alfa_Comodidades/Misiones.lua) La del paso de ahora y las que tu guía toma en los
-- P.ADELANTE pasos que siguen (el resto del pueblo). Una de más adelante no: llenaría tu
-- bitácora; y tampoco, antes de su paso, una con tiempo, de élite o con tu bitácora casi llena.
P.ADELANTE, P.LIBRES = 25, 4
local function bitacoraJusta()
	local C = Cl()
	if not (C and C.MisionesDelDiario and C.TopeDiario) then return false end
	local l, tope = C.MisionesDelDiario(), tonumber(C.TopeDiario())
	return type(l) == "table" and tope ~= nil and tope - #l < P.LIBRES
end
P.BitacoraJusta = bitacoraJusta

-- ¿El paso i ya quedó atrás? (1.5.9b: una guía de nivel sigue al jugador y no va en orden: ahí, lo que no está hecho
-- sigue adelante)
local function atras(a, i, vivo)
	return i < vivo and not (M.AlDia and M.AlDia.DeNivel(a.id) and M.AlDia.Sigue(P.DeGuia(a.id)))
end

-- ¿Tu guía te lleva a tomar esa misión más adelante? (1.5.9: no hace falta avisarla)
function G.TraeMision(q)
	q = tonumber(q)
	local a = q and G.Actual()
	local vivo = a and P.Vivo()
	if not vivo or G.MisionOmitida(q) then return false end
	for _, r in ipairs(P.IndiceMisiones(a)[q] or {}) do
		if r[2] == "aceptar" and not atras(a, r[1], vivo) and P.Estado_(r[1]) ~= "na" then return true end
	end
	return false
end

function G.TomaMision(q)
	q = tonumber(q)
	local a = q and G.Actual()
	if not a or G.MisionOmitida(q) then return false end
	local vivo = P.Vivo()
	if not vivo then return false end
	for _, r in ipairs(P.IndiceMisiones(a)[q] or {}) do
		local i, j = r[1], r[3]
		local est = r[2] == "aceptar" and not atras(a, i, vivo) and P.Estado_(i)
		if est then
			local e = estadoObjetivo(a.pasos[i].objetivos[j], P.DeGuia(a.id), a.pasos[i], j)
			if e == "omitida" or e == "na" or e == "hecha" then est = false end -- (saltada o marcada a mano)
		end
		if i == vivo and est then
			return not (N.Ajuste("behavior.groupQuests") == "skip" and P.Grupo(q))
		elseif est and ((i > vivo and i <= vivo + P.ADELANTE) or (i < vivo and M.AlDia.MismaEstancia(i, vivo)))
			and (est == "pendiente" or est == "opcional") then
			local d = AD()
			local m = d and mision(d, q)
			return not ((m and (m.limite or 0) > 0) or P.Grupo(q) or bitacoraJusta()) and true or false
		end
	end
	return false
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

-- 1.6.2 (Valle de Pruebas): lo que cuesta subir o bajar a un lugar de otro piso, en yardas. Las Manzanas
-- de cactus y los escórpidos más cercanos a Galgar están sobre la meseta de la guarida (36 yd más arriba):
-- 56 yd en recta y ~400 por la rampa, con otros en el suelo a 70. Sin buscar caminos (esto se mira muchas
-- veces): la diferencia con tu altura (N.Viaje.MiAltura, la de tu último piso conocido) por SUBIDA, solo si
-- se saben las dos (el lugar la trae si no está sobre el terreno: AlfaDatos alt). Un piso a PISO_IGUAL yd o
-- menos no cobra (una tarima, una escalera corta).
-- La referencia, de lo más seguro a lo menos: la altura del lugar de una meta (los datos) junto al que estás
-- (a ALLI yd o menos: acabas de llegar a él), la de la última así a RECUERDA yd o menos (al caminar por el
-- llano la elección no cambia a medio camino) y, sin ninguna, la del mapa a pie (V.MiAltura: sigue tu piso
-- por continuidad y puede quedar en una roca o un techo; en el banco, que camina en recta, la meta iba y
-- volvía entre los jabalíes del llano y los de la meseta). Se recuerdan los VISTOS últimos lugares.
local SUBIDA, PISO_IGUAL = 6, 8
local ALLI, VISTOS, RECUERDA = 25, 8, 300
P.SUBIDA = SUBIDA
local vistos = {}
local ultima -- { z, c, x, y }: el último lugar de una meta junto al que estuviste
local function verLugar(p)
	if not (type(p) == "table" and p.c and p.wx and tonumber(p.alt)) then return end
	for i = #vistos, 1, -1 do if vistos[i] == p then table.remove(vistos, i) end end
	vistos[#vistos + 1] = p
	if #vistos > VISTOS then table.remove(vistos, 1) end
end
local function miAltura()
	local c, x, y = aqui()
	if c and x and y then
		local mejor, dm
		for _, p in ipairs(vistos) do
			if p.c == c then
				local d = sqrt((p.wx - x) ^ 2 + (p.wy - y) ^ 2)
				if d <= ALLI and (not dm or d < dm) then mejor, dm = p, d end
			end
		end
		if mejor then
			ultima = { z = tonumber(mejor.alt), c = c, x = x, y = y }
			return ultima.z
		end
		local u = ultima
		if u and c == u.c and sqrt((x - u.x) ^ 2 + (y - u.y) ^ 2) <= RECUERDA then return u.z end
	end
	local V = N.Viaje
	if V and V.MiAltura then
		local ok, v = pcall(V.MiAltura)
		return ok and tonumber(v) or nil
	end
	return nil
end
P.MiAltura = miAltura
local function subida(p, zyo)
	local z = zyo and p and tonumber(p.alt)
	if not z then return 0 end
	local dz = z - zyo
	if dz < 0 then dz = -dz end
	return dz > PISO_IGUAL and (dz - PISO_IGUAL) * SUBIDA or 0
end
P.Subida = subida

-- El más cercano a ti de una lista de puntos del mundo { c, wx, wy, r } (1.6.2: con la subida).
local function cercano(puntos, c, x, y)
	local mejor, dm, zyo
	local varios = puntos and #puntos > 1
	if varios then zyo = miAltura() end
	for _, p in ipairs(puntos or {}) do
		local d = dist(c, x, y, p)
		if d and varios then d = d + subida(p, zyo) end
		if d and (not dm or d < dm) then mejor, dm = p, d end
	end
	return mejor or (puntos and puntos[1]) or nil, dm
end

local function deRef(d, ref, c, x, y)
	if not (d and ref) then return nil end
	return (cercano(d.Mundo(ref), c, x, y))
end

---------------------------------------------------------------------------
-- 1.5.5: elegir el lugar de una meta entre muchos (quien vende algo, los instructores,
-- quien suelta un objeto). Antes: el vendedor se elegía una vez al armar la guía (y de
-- una lista recortada), «comprar» buscaba primero en el botín, «juntar» solo miraba los
-- objetos de misión (AlfaDatos.Fuentes) y todo en recta, a través de las murallas.
-- Ahora: el costo en segundos de cada punto (la recta a pie más lo que tarda en caer:
-- 100 / % intentos de POR_INTENTO s, como la Enciclopedia) y, de los REFINAR mejores, el
-- camino de N.Viaje.Estimar (fuera de combate). Se guarda por meta y por celda de CELDA yd
-- unos VIGENCIA s: la vista se rehace con cada evento y al moverte (P.AlMoverte) sin
-- volver a buscar; lo elegido se queda si el nuevo no es claramente mejor (no salta).
---------------------------------------------------------------------------
local A_PIE, POR_INTENTO = 7, 20
local CELDA, VIGENCIA, REFINAR = 60, 30, 4
P.CELDA_LUGAR = CELDA
local eleccion = setmetatable({}, { __mode = "k" }) -- meta -> { puntos, celda, t, p }
function P.OlvidarLugares() eleccion = setmetatable({}, { __mode = "k" }) end

local function miLado()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

-- 100 / % intentos (matar o abrir) de POR_INTENTO segundos; lo seguro (100 %), nada.
local function espera(pct)
	pct = tonumber(pct) or 100
	if pct >= 100 then return 0 end
	if pct <= 0 then return 3600 end
	return (100 / pct) * POR_INTENTO
end

-- 1.5.8 (destinos): lo que cuesta ir de un punto a otro en otro continente (un barco o un
-- portal y lo que se camina): para comparar fuentes de dos continentes con un ancla.
local CRUCE = 900
P.CRUCE = CRUCE
-- Segundos en recta de p a la ancla ({ c, wx, wy }); de otro continente, CRUCE. Sin ancla, 0.
local function hastaAncla(p, ancla)
	if not (ancla and ancla.c) then return 0 end
	local d = dist(ancla.c, ancla.wx, ancla.wy, p)
	return d and d / A_PIE or CRUCE
end

-- -> el mejor punto de la lista para ti | nil. clave: lo que guarda la elección (la meta).
-- (enRecta: sin preguntar el camino; para lo que se mira muchas veces, como las misiones
-- de «Mientras estás aquí»)
-- 1.5.8 (destinos, «Completa» de Toxic): ancla = a dónde vas después ({ c, wx, wy }: quien
-- recibe la misión). Cada punto cuenta también lo que queda de él a la ancla, y los de otro
-- continente entran (con CRUCE): para la Sorpresa de almejate, el Huevo gigante de los rocs de
-- Tanaris junto a Gadgetzan, no el de las Tierras del Interior porque estás en Ventormenta.
-- 1.7.3: ceder (opcional), desde una tarea de fondo: cada camino que se pregunta, en su pedazo.
local function elegir(clave, puntos, c, x, y, enRecta, ancla, ceder)
	if type(puntos) ~= "table" or #puntos == 0 then return nil end
	local ahora = GetTime and GetTime() or 0
	local celda = c and (c .. ":" .. floor(x / CELDA) .. ":" .. floor(y / CELDA)) or "?"
	local e = clave and eleccion[clave]
	if e and e.puntos == puntos and e.celda == celda and ahora - e.t < VIGENCIA then return e.p end
	local lista = {}
	-- (sin tu altura, la de a dónde lo llevas: lo juntas cerca de quien lo recibe)
	local zyo = #puntos > 1 and (miAltura() or (ancla and tonumber(ancla.alt))) or nil
	for _, p in ipairs(puntos) do
		local d = dist(c, x, y, p)
		local resto = hastaAncla(p, ancla)
		if d then
			-- (1.6.2: la subida a otro piso cuenta también cuando se mira el camino: N.Viaje.Estimar no sabe de pisos)
			local sube = subida(p, zyo) / A_PIE
			lista[#lista + 1] = { p = p, s = d / A_PIE + sube + (p.espera or 0) + resto, resto = resto, sube = sube }
		elseif ancla and ancla.c then
			lista[#lista + 1] = { p = p, s = CRUCE + (p.espera or 0) + resto, resto = resto }
		end
	end
	if #lista == 0 then
		-- (nada en tu continente: la fuente que menos tarda, la primera; la flecha planea el viaje)
		local mejor
		for _, p in ipairs(puntos) do if not mejor or (p.espera or 0) < (mejor.espera or 0) then mejor = p end end
		return mejor
	end
	table.sort(lista, function(a, b) return a.s < b.s end)
	-- de los mejores, por el camino (las murallas de una ciudad, un río): N.Viaje.Estimar
	local V = N.Viaje
	local todos = true
	local k = min(REFINAR, #lista)
	if enRecta then
		todos = true -- (en recta ya es lo que se quería)
	elseif k > 1 and V and type(V.Estimar) == "function" and not P.EnCombate() then
		for i = 1, k do
			local q = lista[i]
			local ok, s = pcall(V.Estimar, nil, q.p)
			if ok and type(s) == "number" then q.s = s + (q.sube or 0) + (q.p.espera or 0) + (q.resto or 0) else todos = false end
			if ceder then ceder() end
		end
		local mejores = {}
		for i = 1, k do mejores[i] = lista[i] end
		table.sort(mejores, function(a, b) return a.s < b.s end)
		for i = 1, k do lista[i] = mejores[i] end
	elseif k > 1 then
		todos = false
	end
	local mejor = lista[1]
	-- lo elegido antes se queda si casi es igual de bueno (no salta entre dos casi iguales)
	if e and e.puntos == puntos and e.p and e.p ~= mejor.p then
		for i = 1, k do
			local q = lista[i]
			if q.p == e.p then
				if q.s <= mejor.s * 1.15 + 15 then mejor = q end
				break
			end
		end
	end
	-- (sin el camino de todos, la elección vale poco: se vuelve a mirar pronto)
	if clave then eleccion[clave] = { puntos = puntos, celda = celda, t = todos and ahora or (ahora - VIGENCIA + 3), p = mejor.p } end
	return mejor.p
end
P.Elegir = elegir

-- Los puntos de unos PNJ (de los datos de Alfa), con su id y lo que tarda cada uno.
-- (1.5.8, destinos: alt = en un continente, la altura de un lugar que no está sobre el terreno
-- (un piso de Ventormenta, Entrañas o Forjaz: AlfaDatos alt); la flecha se la da al buscador)
local function sumarPuntos(d, out, ref, extra)
	for _, p in ipairs(d.Mundo(ref) or {}) do
		local q = { c = p.c, wx = p.wx, wy = p.wy, r = p.r, z = p.z, alt = p.alt }
		for k2, v in pairs(extra) do q[k2] = v end
		out[#out + 1] = q
	end
end

-- ¿Lo vende sin límite? (un vendedor con existencias contadas no sirve para juntar 20;
-- para una receta, uno basta)
local function sinLimite(d, npc, item)
	if not d.Vende then return true end
	local ok, l = pcall(d.Vende, npc)
	if not (ok and type(l) == "table") then return true end
	for _, v in ipairs(l) do if v.id == item then return (v.maximo or 0) == 0 end end
	return true
end

-- Los puntos de quienes venden un objeto (de tu lado o neutrales), de todas las listas de
-- los datos: la de los objetos de misión (entera) y la del catálogo. Se guardan por objeto.
local vendedores = {}
local function catalogo(d) return d.ObjetosListos and d.ObjetosListos() and ":c" or ":-" end
-- (ceder, 1.7.2: el de una tarea que los prepara antes: P.Preparar)
local function puntosVende(d, item, uno, ceder)
	-- (con el catálogo de objetos cargado después, la lista se vuelve a armar: otra clave)
	local clave = item .. (uno and ":1" or ":n") .. catalogo(d)
	local l = vendedores[clave]
	if l then return l end
	l = {}
	local lado, vistos = miLado(), {}
	local function mirar(lista)
		for _, npc in ipairs(lista or {}) do
			if not vistos[npc] then
				vistos[npc] = true
				local i = d.Info and d.Info(npc)
				if not (i and i.lado and lado and i.lado ~= lado) and (uno or sinLimite(d, npc, item)) then
					sumarPuntos(d, l, npc, { pnj = npc, espera = 0, vende = true })
				end
				if ceder then ceder() end
			end
		end
	end
	-- 1.5.5: todos los comerciantes (AlfaDatos.VendedoresDe, equipo E: misión + catálogo, ya sin
	-- recortar). Solo con el catálogo ya cargado: una evaluación nunca lo carga (al entrar al
	-- juego pesaría); sin él, la lista entera de los objetos de misión.
	local f = d.Fuentes and d.Fuentes(item)
	mirar(f and f.vende)
	if d.ObjetosListos and d.ObjetosListos() then
		local ok, lv = false, nil
		if type(d.VendedoresDe) == "function" then ok, lv = pcall(d.VendedoresDe, item) end
		if ok and type(lv) == "table" then
			mirar(lv)
		else
			local fd = d.FuentesDe and d.FuentesDe(item)
			mirar(fd and fd.vende)
		end
	end
	vendedores[clave] = l
	return l
end

-- Los puntos de donde sale un objeto: quien lo suelta y los objetos del mundo que lo traen
-- (con su %), y quien lo vende. Sin lo que casi nunca cae si hay algo mejor (< 2 %); un pez (se
-- pesca) solo de una fuente buena (25 %+): el agua donde se pesca va aparte (puntosPesca).
-- 1.5.9: de criaturas de hasta 2 niveles arriba del tuyo, sin élites (antes hasta 8, y sin
-- ninguna así, cualquiera); si no hay, se compra; y si nadie lo vende, la más baja que haya.
-- Se guardan por objeto.
local fuentesPuntos = {}
local NIVEL_ARRIBA, UMBRAL, UMBRAL_PEZ = 2, 2, 25
-- 1.5.8 (destinos): cada nivel de la criatura sobre el tuyo más SOBRE_NIVEL_LIBRE cuenta POR_NIVEL s
-- más: entre dos fuentes parecidas gana la de tu nivel; si todas son de más arriba, la menos alta.
local SOBRE_NIVEL_LIBRE, POR_NIVEL = 2, 30
-- (deMision: un objeto que pide una misión: sin la exigencia de los peces; 1.5.8: nunca un PNJ de
-- tu bando, y quien lo vende cuenta siempre)
local function puntosFuentes(d, item, deMision, ceder)
	-- (1.5.8: sin una evaluación antes, tu nivel del juego; antes «1» y todo quedaba fuera de tu nivel)
	local nivel = juego.nivel or N.LeerNumero(UnitLevel and UnitLevel("player"), nil) or 1
	local lado = miLado()
	local clave = item .. ":" .. (deMision and "m" or "") .. nivel .. ":" .. (lado or "-") .. catalogo(d)
	local l = fuentesPuntos[clave]
	if l then return l end
	l = {}
	-- 1.5.5: todas las fuentes (AlfaDatos.FuentesTodas, equipo E: misión + catálogo + lo
	-- aprendido, con el mayor %); solo con el catálogo ya cargado (nunca se carga aquí).
	local listos = d.ObjetosListos and d.ObjetosListos()
	local ft
	if listos and type(d.FuentesTodas) == "function" then
		local ok, r = pcall(d.FuentesTodas, item)
		ft = ok and type(r) == "table" and r or nil
	end
	local f = d.Fuentes and d.Fuentes(item)
	local fd = not ft and listos and d.FuentesDe and d.FuentesDe(item) or nil
	-- (la lista de los objetos de misión viene entera; la del catálogo, con los mejores)
	local pnj = (ft and ft.pnj) or (f and f.pnj and #f.pnj > 0 and f.pnj) or (fd and fd.pnj) or {}
	local obj = (ft and ft.obj) or (f and f.obj and #f.obj > 0 and f.obj) or (fd and fd.obj) or {}
	local pesca = (ft and ft.pesca) or (fd and fd.pesca)
	local pez = type(pesca) == "table" and #pesca > 0
	local function info(s) return d.Info and d.Info(s.id) end
	-- 1.5.8 (destinos): a los PNJ de tu bando no se les puede matar: nunca son «de dónde sale»
	-- (el queso de Alterac lo «soltaba» un general de Ventormenta)
	local function deTuBando(i) return i ~= nil and lado ~= nil and i.lado == lado end
	local function apto(s)
		local i = info(s)
		if not i then return true end
		if deTuBando(i) or (i.rango or 0) ~= 0 then return false end
		return (i.nivelMin or 0) <= nivel + NIVEL_ARRIBA
	end
	-- 1.5.9: sin nadie apto, los más bajos (los élites y los raros, al final)
	local function orden(i) return ((i.rango or 0) ~= 0 and 100 or 0) + (i.nivelMin or 0) end
	local function losMasBajos(umbral)
		local tope
		for _, s in ipairs(pnj) do
			local i = info(s)
			if i and (s.pct or 0) >= umbral and not deTuBando(i) and (not tope or orden(i) < tope) and #d.Mundo(s.id) > 0 then tope = orden(i) end
		end
		return function(s)
			local i = info(s)
			return not i or (not deTuBando(i) and tope ~= nil and orden(i) <= tope)
		end
	end
	local function sobreNivel(s)
		local i = info(s)
		local m = (i and i.nivelMin or 0) - nivel - SOBRE_NIVEL_LIBRE
		return m > 0 and m * POR_NIVEL or 0
	end
	local function juntar(umbral, filtro)
		for _, s in ipairs(pnj) do
			if (s.pct or 0) >= umbral and filtro(s) then
				sumarPuntos(d, l, s.id, { pnj = s.id, espera = espera(s.pct) + sobreNivel(s), pct = s.pct })
			end
			if ceder then ceder() end
		end
		for _, s in ipairs(obj) do
			if (s.pct or 0) >= umbral then
				sumarPuntos(d, l, -s.id, { objeto = s.id, espera = espera(s.pct), pct = s.pct })
			end
			if ceder then ceder() end
		end
	end
	-- 1.5.8: quien lo vende cuenta siempre (comprarlo es lo más rápido: el queso de Alterac)
	local vende = puntosVende(d, item, false, ceder)
	if pez and not deMision then
		juntar(UMBRAL_PEZ, apto)
	else
		juntar(UMBRAL, apto)
		if #l == 0 and #vende == 0 then juntar(UMBRAL, losMasBajos(UMBRAL)) end
		if #l == 0 and #vende == 0 then juntar(0, losMasBajos(0)) end
	end
	for _, p in ipairs(vende) do l[#l + 1] = p end
	fuentesPuntos[clave] = l
	return l
end
function P.OlvidarFuentes() vendedores, fuentesPuntos = {}, {} end
P.PuntosFuentes, P.PuntosVende = puntosFuentes, puntosVende

-- 1.7.2 (1): los lugares de los materiales de unos pasos, buscados antes de que haga falta pintarlos y por pedazos (la tela
-- de Sastrería sale de cientos de enemigos: 28 ms en un cuadro). Quedan guardados por objeto, como siempre.
function P.Preparar(pasos, desde, hasta, ceder)
	local d = AD()
	if not d then return end
	for i = desde, min(hasta, #pasos) do
		for _, o in ipairs(pasos[i].objetivos or {}) do
			if o.objeto and not o.pnj and (o.tipo == "comprar" or o.tipo == "juntar") then
				if o.tipo == "comprar" then puntosVende(d, o.objeto, (tonumber(o.cuantos) or 1) <= 1, ceder) end
				puntosFuentes(d, o.objeto, false, ceder)
				ceder()
			end
		end
	end
end

-- 1.5.5: dónde pescarlo (AlfaDatos.DondePescar, equipo E: el agua más cercana de cada zona
-- donde sale, con la Pesca que pide): los PESCA_LUGARES mejores que tu Pesca alcanza, con lo
-- que tarda en picar (100 / % lances de AD.POR_LANCE s). Depende de dónde estás: se guarda
-- por objeto y celda VIGENCIA s; nunca en combate ni sin el catálogo ya cargado.
local PESCA_LUGARES = 3
local pescaCache = {}
local function puntosPesca(d, item, c, x, y)
	if type(d.DondePescar) ~= "function" or not (d.ObjetosListos and d.ObjetosListos()) or P.EnCombate() then return nil end
	local ahora = GetTime and GetTime() or 0
	local celda = c and (c .. ":" .. floor(x / CELDA) .. ":" .. floor(y / CELDA)) or "?"
	local e = pescaCache[item]
	if e and e.celda == celda and ahora - e.t < VIGENCIA then return e.lista end
	local l = {}
	local ok, lista = pcall(d.DondePescar, item)
	local porLance = tonumber(d.POR_LANCE) or 15
	for _, w in ipairs(ok and type(lista) == "table" and lista or {}) do
		local lu = type(w) == "table" and w.lugar
		if w.puedes and type(lu) == "table" and lu.c and lu.wx and lu.wy then
			local pct = tonumber(w.pct) or 0
			l[#l + 1] = { c = lu.c, wx = lu.wx, wy = lu.wy, r = 25, pesca = true, area = w.area, banco = w.banco, pct = pct,
				pide = w.pide, espera = pct > 0 and (100 / pct) * porLance or 3600 }
			if #l >= PESCA_LUGARES then break end
		end
	end
	pescaCache[item] = { celda = celda, t = ahora, lista = l }
	return l
end

local juntos = setmetatable({}, { __mode = "k" }) -- (lo de siempre + el agua: la misma lista mientras no cambie)
-- (ancla, 1.5.8: a dónde vas después; ver elegir)
local function deObjeto(d, item, c, x, y, clave, deMision, ancla)
	local base = puntosFuentes(d, item, deMision)
	local puntos = base
	if not deMision then
		local pez = puntosPesca(d, item, c, x, y)
		if pez and #pez > 0 then
			local j = juntos[base]
			if not (j and j.pez == pez) then
				local t = {}
				for _, q in ipairs(base) do t[#t + 1] = q end
				for _, q in ipairs(pez) do t[#t + 1] = q end
				j = { pez = pez, todos = t }
				juntos[base] = j
			end
			puntos = j.todos
		end
	end
	return elegir(clave or item, puntos, c, x, y, deMision, ancla)
end

-- Los puntos de los candidatos de una meta (instructores, vendedores de una guía de
-- oficio: Rutas los trae con su PNJ y su lugar en el mapa; NAV7, 1.5.5): todos los lugares
-- de esos PNJ; sin los datos, los puntos del mapa que trajo Rutas.
-- 1.5.8 (destinos): solo los de tu bando o neutrales (los del otro, si no hay ninguno).
local candidatosPuntos = setmetatable({}, { __mode = "k" })
local function puntosCandidatos(d, o)
	local l = candidatosPuntos[o]
	if l then return l end
	l = {}
	local vistos, otros = {}, {}
	local lado = miLado()
	for _, k in ipairs(o.candidatos) do
		local npc = type(k) == "table" and tonumber(k.npc)
		if npc and d and not vistos[npc] then
			vistos[npc] = true
			local i = lado and d.Info and d.Info(npc)
			sumarPuntos(d, (i and i.lado and i.lado ~= lado) and otros or l, npc, { pnj = npc, espera = 0 })
		end
	end
	if #l == 0 then l = otros end
	if #l == 0 then
		local C = Cl()
		for _, k in ipairs(o.candidatos) do
			if type(k) == "table" and k.map and k.x and k.y and C and C.MapaAMundo then
				local cc, wx, wy = C.MapaAMundo(k.map, k.x, k.y, k.f)
				if cc then l[#l + 1] = { c = cc, wx = wx, wy = wy, pnj = tonumber(k.npc), espera = 0 } end
			end
		end
	end
	candidatosPuntos[o] = l
	return l
end

-- El entrenador de tu clase más cercano (de los datos de Alfa).
-- 1.5.8 (destinos, C1 de analisis-coordenadas.md): de tu bando. Antes no lo miraba: un guerrero
-- de la Alianza iba con uno de la Horda desde 5 de 9 maestros de vuelo de la Alianza (Villa del
-- Lago -> Rocal, Costasur -> Entrañas, Astranaar -> Cima del Trueno). Los del otro bando, solo si
-- no hay ninguno del tuyo. La lista sale del índice de instructores (AD.Instructores), no de
-- recorrer todos los PNJ.
local entrenadores
-- -> sus puntos, de los datos (1.7.2: aparte, para saber si te queda de paso: AlDia.lua) | nil
local function puntosEntrenador(d)
	local clase
	if UnitClass then clase = N.LeerNumero((select(3, UnitClass("player"))), nil) end
	if not clase then return nil end
	local lado = miLado()
	if not entrenadores or entrenadores.clase ~= clase or entrenadores.lado ~= lado then
		entrenadores = { clase = clase, lado = lado, puntos = {} }
		local otros = {}
		local function sumar(id)
			local i = d.Info and d.Info(id)
			local e = i and i.entrenador
			if not (e and e.clase == clase and (e.tipo or 0) == 0) then return end
			local dest = (lado and i.lado and i.lado ~= lado) and otros or entrenadores.puntos
			for _, p in ipairs(d.Mundo(id)) do
				dest[#dest + 1] = { c = p.c, wx = p.wx, wy = p.wy, r = p.r, alt = p.alt, pnj = id }
			end
		end
		if type(d.Instructores) == "function" then
			for _, id in ipairs(d.Instructores(0, clase) or {}) do sumar(id) end
		elseif d.Cada and d.Info then
			d.Cada("pnj", function(id) sumar(id) end)
		end
		if #entrenadores.puntos == 0 then entrenadores.puntos = otros end
	end
	return entrenadores.puntos
end
P.PuntosEntrenador = puntosEntrenador
local function deEntrenador(d, c, x, y, ceder)
	local puntos = puntosEntrenador(d)
	if ceder then ceder() end -- (1.7.3: leer los de tu clase, la primera vez, aparte de medir sus caminos)
	-- 1.5.5 (NAV10): el más cercano por el camino, no en recta (Villanorte por encima de la muralla)
	return puntos and elegir(entrenadores, puntos, c, x, y, nil, nil, ceder)
end
P.OlvidarEntrenadores = function() entrenadores = nil end

-- 1.5.8 (destinos): quien da o recibe una misión, el más cercano de tu bando o neutral (uno
-- del otro bando solo si no hay otro). refs: PNJ > 0, objeto del mundo < 0.
local function deRefs(d, refs, c, x, y)
	local lado = miLado()
	local mejor, dm, otro, dOtro
	for _, r in ipairs(refs or {}) do
		local p = deRef(d, r, c, x, y)
		if p then
			local dd = dist(c, x, y, p)
			local i = lado and r > 0 and d.Info and d.Info(r)
			if i and i.lado and i.lado ~= lado then
				if not otro or (dd and (not dOtro or dd < dOtro)) then otro, dOtro = p, dd end
			elseif not mejor or (dd and (not dm or dd < dm)) then
				mejor, dm = p, dd
			end
		end
	end
	return mejor or otro
end

-- 1.7.2 (14): nadie del mapa lo da, pero el juego marca dónde se hace (AlfaDatos.MetaMundo: solo lo de los continentes).
local function puntosMeta(d, q, k)
	local l = {}
	for _, p in ipairs(d.MetaMundo and d.MetaMundo(q, k) or {}) do
		if d.CONTINENTE[p.c] then l[#l + 1] = { c = p.c, wx = p.wx, wy = p.wy, r = p.r, alt = p.alt } end
	end
	return l
end
local function deMeta(d, q, k, c, x, y)
	local mejor, dm
	for _, p in ipairs(puntosMeta(d, q, k)) do
		local dd = dist(c, x, y, p)
		if not mejor or (dd and (not dm or dd < dm)) then mejor, dm = p, dd end
	end
	return mejor
end

-- -> { c, wx, wy, r, pnj? } del objetivo, o nil (sin datos: sin flecha, el paso sigue)
local function lugarDatos(o, c, x, y, ceder)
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
	-- 1.5.5 (NAV9): comprar va a quien lo vende (el más cercano de todos los que lo venden),
	-- no a una criatura o una caja que a veces lo trae
	if tipo == "comprar" and o.objeto and not o.pnj then
		local p = elegir(o, puntosVende(d, o.objeto, (tonumber(o.cuantos) or 1) <= 1), c, x, y)
		if p then return p end
	end
	-- 1.5.5 (NAV7): varios PNJ posibles (los instructores o vendedores de una guía de
	-- oficio): el más cercano a ti cada vez que se mira, no el que lo era al armarla
	if type(o.candidatos) == "table" and not o.pnj then
		local p = elegir(o, puntosCandidatos(d, o), c, x, y)
		if p then return p end
	end
	local ref = o.pnj or (o.objetoMundo and -o.objetoMundo) or nil
	if ref then return deRef(d, ref, c, x, y) end
	local q = o.mision
	if q and DE_MISION[tipo] then
		local m = mision(d, q)
		if not m then return nil end
		if tipo == "aceptar" then
			local mejor = deRefs(d, m.inicio, c, x, y)
			if mejor then return mejor end
			-- la da un objeto: dónde sale ese objeto
			if m.conObjeto and m.conObjeto[1] then return deObjeto(d, m.conObjeto[1], c, x, y, o, true) end
			return nil
		elseif tipo == "entregar" then
			return deRefs(d, m.fin, c, x, y)
		else
			-- hacer: el primer objetivo sin terminar (matar: el PNJ; juntar: de dónde sale; usar: el objeto)
			local objs = objetivos(q)
			local lst = m.objetivos or {}
			local k = 0
			local partes = o.partes and {} or nil
			for _, n in ipairs(o.partes or {}) do partes[n] = true end
			-- 1.5.8 (destinos): lo que juntas se elige pensando en a dónde lo llevas (quien la recibe)
			local ancla
			-- 1.7.1 (Seguida.lua, o.cerca): la misión que elegiste: de todo lo que le falta, lo más cerca de ti (en los datos va
			-- en el orden del juego, y la flecha te cruzaba la zona con lo otro al lado)
			local mejor, mc, mobj
			local zyo = o.cerca and miAltura() or nil
			for i = 1, #lst - 1, 3 do
				k = k + 1
				local t, id = lst[i], lst[i + 1]
				local terminado = objs and objs[k] and objs[k].finished
				if not terminado and (not partes or partes[k]) then
					local p
					if t == 1 then p = deRef(d, id, c, x, y)
					elseif t == 2 then
						if ancla == nil then ancla = deRefs(d, m.fin, c, x, y) or false end
						p = deObjeto(d, id, c, x, y, o, true, ancla or nil)
					elseif t == 3 then
						p = deRef(d, -id, c, x, y)
						if p and not o.cerca then return p, id end -- (un objeto del mundo que hay que usar: Senalar.lua)
					end
					p = p or deMeta(d, q, k, c, x, y)
					if p and not o.cerca then return p end
					if p then
						local dd = dist(c, x, y, p)
						local s = dd and (dd + subida(p, zyo)) / A_PIE + (p.espera or 0) or CRUCE * 10
						if not mc or s < mc then mejor, mc, mobj = p, s, t == 3 and id or nil end
					end
				end
			end
			-- (un suceso, ir a un lugar, sin punto en la base: donde se entrega)
			return mejor, mobj
		end
	end
	-- 1.5.5 (PL2): juntar: de quien lo suelta, los objetos del mundo que lo traen y quien
	-- lo vende (AlfaDatos.FuentesDe, el catálogo entero; antes solo AlfaDatos.Fuentes, que
	-- trae únicamente los objetos de misión: 56 de 106 materiales de oficio sin flecha)
	if tipo == "comprar" or tipo == "juntar" then
		return o.objeto and deObjeto(d, o.objeto, c, x, y, o) or nil
	end
	if tipo == "entrenar" and not o.oficio and not P.EnCombate() then return deEntrenador(d, c, x, y, ceder) end
	return nil
end

-- 1.7.1 (el clic en la flecha, MotorFlecha.lua): TODOS los lugares de lo que le falta a una meta de matar, juntar o
-- usar, cada uno con su `pnj` u `objeto` -> lista | nil. Se guarda mientras no cambie lo que falta: el registro lo rehace.
local abiertosDe = setmetatable({}, { __mode = "k" }) -- objetivo -> { firma, lista }
function P.PuntosAbiertos(o)
	local d = AD()
	if not (d and type(o) == "table") or o.mapa then return nil end
	local tipo = o.tipo
	local piezas = {} -- { t, id }: lo que falta
	if tipo == "hacer" and o.mision then
		local m = mision(d, o.mision)
		local objs, lst, k = objetivos(o.mision), m and m.objetivos or {}, 0
		for i = 1, #lst - 1, 3 do
			k = k + 1
			local si = not o.partes
			for _, n in ipairs(o.partes or {}) do if n == k then si = true end end
			if si and not (objs and objs[k] and objs[k].finished) then piezas[#piezas + 1] = { lst[i], lst[i + 1], k } end
		end
	elseif (tipo == "juntar" or tipo == "comprar") and o.objeto then
		piezas[1] = { 2, o.objeto }
	end
	if #piezas == 0 then return nil end
	local firma = catalogo(d)
	for _, z in ipairs(piezas) do firma = firma .. z[1] .. ":" .. z[2] .. ";" end
	local e = abiertosDe[o]
	if e and e.firma == firma then return e.lista end
	local l = {}
	for _, z in ipairs(piezas) do
		local antes = #l
		if z[1] == 1 then sumarPuntos(d, l, z[2], { pnj = z[2] })
		elseif z[1] == 2 then for _, p in ipairs(puntosFuentes(d, z[2], tipo == "hacer")) do l[#l + 1] = p end
		elseif z[1] == 3 then sumarPuntos(d, l, -z[2], { objeto = z[2] }) end
		if #l == antes and z[3] then for _, p in ipairs(puntosMeta(d, o.mision, z[3])) do l[#l + 1] = p end end -- (1.7.2)
	end
	abiertosDe[o] = { firma = firma, lista = l }
	return l
end

-- 1.5.5: una misión de tu registro que los datos de Alfa no traen (las propias de
-- Forever) o de la que no saben el lugar: el punto que da el juego (Ligero.lua,
-- Lg.DelJuego: su siguiente punto o su marca en el mapa, guardado por misión).
-- Solo «hacer» mientras la llevas y «entregar» ya lista: el juego no sabe dónde
-- se toma una misión ni dónde se entrega una que aún no terminas.
local RADIO_JUEGO = 30 -- yd: la marca del juego es el centro de una zona
local function delJuego(o)
	local q, tipo = o.mision, o.tipo
	if not q or (tipo ~= "hacer" and tipo ~= "entregar") or not enMision(q) then return nil end
	if tipo == "entregar" and not lista(q) then return nil end
	if tipo == "hacer" and lista(q) then return nil end
	local Lg = M.Ligero
	if not (Lg and Lg.DelJuego) then return nil end
	-- 1.8.2 (la flecha perdida, Toxic 19/12): la misión que elegiste (Seguida.lua) se busca también en los mapas de las
	-- demás zonas (con todo, como un clic). Antes solo en el tuyo: lo hallado por «Tu ruta» se guardaba 30 s y, al
	-- vencer, al cambiar de zona o con un aviso de marcas del juego, no salía nada, la flecha se soltaba y ya no
	-- volvía (desde aquí esa marca no se ve).
	local Se = M.Seguida
	local todo = Se and Se.Actual and Se.Actual() == q or nil
	local ok, j = pcall(Lg.DelJuego, q, todo)
	if not (ok and type(j) == "table" and j.map and j.x and j.y) then return nil end
	local C = Cl()
	local cc, wx, wy
	if C and C.MapaAMundo then cc, wx, wy = C.MapaAMundo(j.map, j.x, j.y) end
	if cc then return { c = cc, wx = wx, wy = wy, r = RADIO_JUEGO, mapa = j.map, x = j.x, y = j.y, juego = true } end
	return { mapa = j.map, x = j.x, y = j.y, r = RADIO_JUEGO, juego = true }
end
P.DelJuego = delJuego

-- (1.7.3: ceder, opcional: desde una tarea de fondo)
function P.Lugar(o, c, x, y, ceder)
	local p, objeto = lugarDatos(o, c, x, y, ceder)
	if p then verLugar(p) return p, objeto end
	if o.mision then return delJuego(o) end
	return nil
end

-- Un punto del mundo en su mapa (lo decide el juego).
function P.EnMapa(p)
	if not p then return nil end
	if p.mapa and p.x and p.y then return p.mapa, p.x, p.y end
	local d = rawget(_G, "AlfaDatos")
	if d and d.EnMapa then
		local m, x, y = d.EnMapa(p.c, p.wx, p.wy, nil, p.zona)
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
		if not (type(n) == "string" and n ~= "") then n = nombreZona(mapa or (nd and nd.map)) end
		return n and format(L["Vuela a %s"], n) or L["Toma el grifo"]
	elseif tipo == "barco" then
		local z = nombreZona(mapa)
		return z and format(L["Toma el barco a %s"], z) or L["Toma el barco"]
	elseif tipo == "piedra" then
		return o.fijar and L["Haz de esta posada tu hogar"] or L["Usa tu piedra de hogar"]
	elseif tipo == "entrenar" then
		if o.oficio then
			local C = Cl()
			local n = C and C.NombreOficio and C.NombreOficio(o.oficio) or L["tu oficio"]
			-- 1.5.5 (PL15): el rango es un número de rango (1 Aprendiz … 4 Artesano), no una
			-- habilidad: antes decía «Sube Cocina a 4».
			local r = tonumber(o.rango)
			local nombre = r and RANGOS[r]
			if nombre and r > 1 then return format(L["Aprende el rango %s de %s"], L[nombre], n) end
			return format(L["Aprende %s"], n)
		end
		return L["Entrena con el instructor de tu clase"]
	elseif tipo == "aprender" then
		return L["Aprende la receta"]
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
		-- 1.5.6 (G5): con lugar (lo escribe el generador), la flecha te lleva a cazar ahí
		if o.lugar then return format(L["Caza aquí hasta nivel %d"], tonumber(o.nivel) or 1) end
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
	-- 1.5.6 (G5): dónde cazar: el nivel de las criaturas y lo que tarda
	if o.tipo == "subir" and o.lugar then
		local n = P.NotaCaza(o, paso)
		if n then return n end
	end
	local k = o.tipo == "piedra" and o.fijar and "fijar" or o.tipo
	return POR[k] and L[POR[k]] or nil
end
P.PorQue = porQue

-- 1.5.6 (G5): la línea de un paso de caza con lugar: «Criaturas de nivel 45 a 48 · unos 1 h 20 min»
-- (el tiempo: lo que planeó el generador por tu factor). -> texto | nil
function P.NotaCaza(o, paso)
	local cr = type(o.criaturas) == "table" and o.criaturas
	if not cr then return nil end
	local min_ = paso and P.MinutosPaso and P.MinutosPaso(paso.indice)
	local dur = min_ and N.Duracion and N.Duracion(min_ * 60, true)
	local t = format(L["Criaturas de nivel %d a %d"], cr[1], cr[2])
	if dur then t = t .. "  \194\183  " .. format(L["unos %s"], dur) end
	return t
end

-- 1.5.6 (G4/G5): los minutos planeados de un paso de la guía activa (por tu factor), o nil.
function P.MinutosPaso(i)
	local a = G.Actual()
	local seg = a and i and G.Segundos and G.Segundos(a.id)
	local s = seg and seg[i]
	if not s or s <= 0 then return nil end
	local H = M.Hora
	local f = H and H.Factor and H.Factor() or 1
	return math.max(1, math.floor(s * f / 60 + 0.5))
end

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
	oficio = "skill", nota = "note", aprender = "learn" }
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
				-- 1.5.5 (NAV7): quien vende o enseña es el del lugar elegido (antes el nombre
				-- y el lugar podían ser de dos PNJ distintos)
				if p.pnj and (o.tipo == "comprar" or o.tipo == "entrenar") then m.pnj, m.nombre = p.pnj, nil end
			end
		end
		-- 1.5.5 (PL12): lo que tienes en el banco cuenta; la meta dice que está ahí
		local notaBanco
		if esMaterial(o) and e ~= "na" and e ~= "omitida" then
			local _, enBolsas, enBanco = cuantos(o.objeto)
			local n = tonumber(o.cuantos) or 1
			if (enBanco or 0) > 0 and (enBolsas or 0) < n then
				m.enBanco = enBanco
				notaBanco = format(L["Tienes %d en el banco: sácalos antes de usarlos."], enBanco)
			end
		end
		-- 1.5.5: la flecha te lleva a pescarlo (AlfaDatos.DondePescar): la meta lo dice
		if m.mundo and m.mundo.pesca then
			m.pesca = true
			local pide = tonumber(m.mundo.pide)
			local np = pide and pide > 1 and format(L["Se pesca: la flecha te lleva a un agua donde sale (pide Pesca %d)."], pide)
				or L["Se pesca: la flecha te lleva a un agua donde sale."]
			notaBanco = notaBanco and (np .. "\n" .. notaBanco) or np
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
				for _, ob in ipairs(objs) do
					m.lineas[#m.lineas + 1] = { texto = ob.text, hecho = ob.finished, cur = ob.numFulfilled or 0, max = ob.numRequired or 1 }
				end
			end
		end
		-- (una fallida va primero: hasta tomarla de nuevo no se puede seguir con ella)
		if e == "fallida" and not fallidaEn then fallidaEn = j end
		if e == "abierta" and not actual then actual = j end
		m.plegada = e == "na" or nil
		-- espejo
		m.index, m.t, m.status, m.text, m.quest, m.npc, m.item = j, T_VIEJO[o.tipo], E_VIEJO[e], m.texto, o.mision, o.pnj, o.objeto
		m.map, m.optional, m.note = m.mapa, o.opcional and true or false, o.nota
		if notaBanco then m.note = (type(m.note) == "string" and m.note ~= "") and (m.note .. "\n" .. notaBanco) or notaBanco end
		if o.tipo == "comprar" or o.tipo == "entrenar" then m.npc = m.pnj end
		m.progress = m.avance and { cur = m.avance.cur, max = m.avance.max, kind = "count" } or nil
		-- 1.5.0 (oleada 3): para la placa de llegada de la flecha, el nivel de una meta
		-- «subir» y la experiencia que falta (M.XP, la tabla de niveles de Alfa).
		if o.tipo == "subir" then
			m.level = o.nivel
			m.xpLeft = P.XPFalta(o.nivel)
			-- 1.5.6 (G5): bajo «Caza aquí hasta nivel N», el nivel de las criaturas y lo que te toma
			if o.lugar and e ~= "hecha" then
				local nc = P.NotaCaza(o, paso)
				if nc then m.note = (type(m.note) == "string" and m.note ~= "") and (m.note .. "\n" .. nc) or nc end
			end
		end
		-- (1.5.5, PL1: un paso que solo trae notas se marca con su casilla: antes solo se podía omitir)
		m.tickable = (o.tipo ~= "nota" or paso.hayNoNota == false) and e ~= "na"
		-- (los otros lugares de un objetivo de área, como los puso Rutas: { x, y, r } en su mapa)
		m.spots = type(o.spots) == "table" and o.spots or nil
		m.ticked = g and g.marcas[paso.clave .. "#" .. j] or nil
		m.unavailableText = (e == "na" and motivo == "raza" and L["No es para tu raza"]) or (e == "na" and motivo == "clase" and L["No es para tu clase"])
			or (e == "na" and motivo == "gris" and L["Ya no da experiencia"]) or nil
		metas[j] = m
	end
	if fallidaEn then actual = fallidaEn end
	if not actual then
		for j, m in ipairs(metas) do if m.estado == "pendiente" then actual = j break end end
	end
	-- 1.5.5 (PL11/NAV5): la meta de ahora es a la que va la flecha. Si la primera que falta
	-- no tiene lugar y otra abierta del mismo paso sí (de los datos antes que la marca del
	-- juego), esa es la de ahora: el rastreador, Hoy y la flecha dicen la misma meta y la
	-- distancia va con ella. (Antes la flecha iba al agua y el rastreador decía «Junta 41 de
	-- Serviola» con la distancia del agua debajo.)
	local primera = actual
	local ma = actual and metas[actual]
	if ma and not ma.mapa then
		local otra, delJuego
		for j, m in ipairs(metas) do
			if j ~= actual and m.mapa and m.estado == "abierta" then
				if not (m.mundo and m.mundo.juego) then otra = j break end
				delJuego = delJuego or j
			end
		end
		actual = otra or delJuego or actual
	end
	local cab = metas[actual or 1]
	-- 1.5.6 (F3): en la Isla Zephras (2991, donde empieza el Skyborne) la guía de nivel no te
	-- saca de ahí: si lo de ahora queda en otro continente, el paso espera y dice por qué; la
	-- flecha va a tus misiones de la isla (MotorFlecha.lua, G.Destino)
	local isla = c == ISLA and cab and cab.mundo and cab.mundo.c and cab.mundo.c ~= ISLA and est == "vivo" or false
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
		actual = actual, seccion = paso.seccion, nota = paso.nota,
		por = isla and L["Estás en la Isla Zephras: termina aquí tus misiones. La guía sigue cuando salgas de la isla."]
			or porQue(paso, cab and paso.objetivos[cab.indice]), isla = isla or nil,
		mapa = cab and cab.mapa, x = cab and cab.x, y = cab and cab.y, clave = paso.clave, extra = paso.extra,
		dialogo = paso.dialogo or (cab and paso.objetivos[cab.indice] and paso.objetivos[cab.indice].dialogo) or nil,
		omitido = est == "omitido",
		-- 1.5.5: la meta de la flecha (= actual) y la primera que falta en el orden del paso;
		-- y dónde estabas al armar la vista (P.AlMoverte la rehace al moverte)
		flecha = actual, primera = primera, desde = c and { c = c, x = x, y = y } or nil,
		-- espejo
		index = i, title = titulo, note = paso.nota, status = P_VIEJO[est], goals = metas,
		current = (est == "vivo") and actual or nil, skipped = est == "omitido", live = ev.vivo,
		-- (1.5.6, F3: en la isla, el rastreador dice por qué el paso espera)
		why = isla and L["Estás en la Isla Zephras: termina aquí tus misiones. La guía sigue cuando salgas de la isla."] or nil,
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
	if respuesta == "sacar" then
		G.OmitirMision(q, true)
	else
		-- 1.5.9: «La tomo otra vez»: Alfa vuelve a tomarla sola (la abandonaste y la había soltado)
		local Co = rawget(_G, "AlfaComodidades")
		if type(Co) == "table" and Co.OlvidarRechazo then Co.OlvidarRechazo(q) end
	end
	P.Pedir(true)
	return true
end
