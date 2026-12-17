-- Alfa - Lya: su voz y su cuerpo (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.8.0 (frente 2 del plan): Lya habla tan poco como antes, pero con su voz.
--
--   1. Los avisos de Alfa que pasan por su globo (K.AvisoPorLya, Cerebro.lua):
--      primero una entrada suya, corta (Vz.AVISOS), y luego el dato (el número,
--      el nombre) con los botones de siempre. Dos renglones como mucho con la
--      letra de fábrica; si el dato no cabe con su voz, va el dato solo (el dato
--      nunca se pierde; el aviso completo queda en su historial).
--         Vz.Aviso(o) -> texto, cara, anotar  (o nil: ese aviso sale como siempre)
--   2. Lo que hace con el cuerpo (*mueve la cola*) ya no se escribe: es su pose
--      (Vz.Cuerpo, al empezar Ce.Decir). Con «Menos movimiento» no hay pose y el
--      texto lo vuelve a decir, entre paréntesis (UI.Hablar, Lya.lua).
--   3. Un globo dice 120 letras como mucho (Vz.TOPE; una letra china o coreana
--      cuenta doble): lo más largo se parte y sigue con «¿Y luego?» (Vz.Partir,
--      Vz.EnPartes). Se corta al final de una frase; si no se puede, en una pausa
--      (dos puntos, punto y coma o coma) con «…».
--
-- Reglas: las entradas nuevas de su voz van al FINAL de su lista (cuál dijo se
-- guarda por personaje en d.voces, «tipo» .. número); nunca se reordenan ni se
-- borran. Para cambiar una: tools/renombrar_texto.py.

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local type, tonumber, ipairs, pairs, format = type, tonumber, ipairs, pairs, string.format
local concat, sort = table.concat, table.sort

local Vz = {}
M.Voz = Vz

Vz.TOPE = 120   -- letras por globo
Vz.LINEA = 44   -- letras de un renglón del globo de un aviso (letra de fábrica; el banco mide de más)
Vz.DOS = 80     -- letras de dos renglones, sin «Lya:»

local function secreto(v) return N.Secreto and N.Secreto(v) end
local function reloj() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

---------------------------------------------------------------------------
-- Cuántas letras se ven (sin colores, íconos ni enlaces).
---------------------------------------------------------------------------
function Vz.Letras(s)
	if type(s) ~= "string" or secreto(s) then return 0 end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", "")
	local n = 0
	for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		local b = ch:byte()
		-- (chino, japonés y coreano: U+3000-U+DFFF, el doble de ancho)
		n = n + ((b >= 0xE3 and b <= 0xED) and 2 or 1)
	end
	return n
end
local letras = Vz.Letras

local function limpiar(t)
	return (t:gsub("^%s+", ""):gsub("%s+$", ""))
end

---------------------------------------------------------------------------
-- 2. El cuerpo: *acción* -> pose
---------------------------------------------------------------------------
-- La acción entre asteriscos de cada frase de Frases.lua (en español) y la
-- pose que la hace. Entre paréntesis, la pose nueva que la haría mejor y aún
-- no está dibujada (docs/notas-1.8.0/lya-voz.md y aspecto.md); feliz, comer y
-- olfatear llegaron con el dibujo nuevo de la 1.8.0, y bostezo y rascarse con
-- la 1.8.1 (docs/notas-1.8.1/lya.md: una vez cada 10 min; con su freno puesto,
-- Lya.lua hace la de antes, estirarse o sentada).
Vz.POSE_ACCION = {
	["mueve la cola"] = "feliz",
	["mueve la cola despacito"] = "sentada",         -- (colita sentada)
	["mueve la cola a toda velocidad"] = "feliz",
	["se estira y bosteza"] = "estirarse",
	["bosteza"] = "bostezo",
	["olfatea el aire"] = "atenta",                  -- (olfatear con la nariz arriba)
	["olfatea el suelo"] = "olfatear",
	["persigue su cola un ratito"] = "cola",
	["se rasca la oreja"] = "rascarse",
	["se echa un ratito"] = "dormir",
	["se sienta y te mira con ojitos tiernos"] = "pedir",
	["levanta la manita"] = "pedir",
	["la devora en un segundo"] = "comer",
}

-- Sin asteriscos (lo que se guarda en la memoria de la semana).
function Vz.Limpio(t)
	if type(t) ~= "string" or secreto(t) or not t:find("*", 1, true) then return t end
	local s = t:gsub("%s*%*[^%*]+%*%s*", " ")
	s = limpiar(s:gsub("%s%s+", " "))
	return s ~= "" and s or t
end

-- c.texto sin la acción; c.accion = la acción (en tu idioma), c.poseAccion = su pose.
function Vz.Cuerpo(c)
	if type(c) ~= "table" or type(c.texto) ~= "string" or secreto(c.texto) or not c.texto:find("*", 1, true) then return end
	local accion
	local s = c.texto:gsub("%s*%*([^%*]+)%*%s*", function(a)
		accion = accion or limpiar(a)
		return " "
	end)
	if not accion or accion == "" then return end
	s = limpiar(s:gsub("%s%s+", " "))
	-- (solo la acción, sin nada más que decir: la dice como texto)
	if s == "" then s = accion end
	c.texto, c.accion = s, accion
	-- La pose, por la frase en español (c.id = categoría y número de Frases.lua).
	local cat, i
	if type(c.id) == "string" then cat, i = c.id:match("^(%a+)(%d+)$") end
	local lista = cat and type(M.FRASES) == "table" and M.FRASES[cat]
	local es = type(lista) == "table" and lista[tonumber(i)]
	local a = type(es) == "string" and es:match("%*([^%*]+)%*")
	c.poseAccion = a and Vz.POSE_ACCION[a] or "atenta"
end

-- La cara de cada categoría de Frases.lua (si quien habla no pone otra).
Vz.CARA_FRASES = { consuelo = "triste", gracias = "feliz", graciasTotal = "feliz", misionesHoy = "feliz" }
function Vz.CaraDe(cat) return Vz.CARA_FRASES[cat] end

---------------------------------------------------------------------------
-- 3. Partir lo largo (120 letras por globo)
---------------------------------------------------------------------------
-- Dónde se puede cortar, de lo mejor a lo menos bueno. Las del final de una
-- frase cierran su idea; las otras llevan «…» en las dos partes.
local FINES = { "[%.!%?]%s+", "[%.!%?]»%s+", "[%.!%?]%)%s+", "[%.!%?]\"%s+", "…%s+", "。", "！", "？" }
local PAUSAS = { "[:;]%s+", "：", "；" }
local COMAS = { ",%s+", "，", "、", "%s+—%s+", "%s+–%s+" }

-- ¿Cortar aquí deja un color o un enlace a medias?
local function aMedias(t)
	local _, c = t:gsub("|c%x%x%x%x%x%x%x%x", "")
	local _, r = t:gsub("|r", "")
	local _, h = t:gsub("|H", "")
	local _, hh = t:gsub("|h", "")
	return c > r or (h > 0 and hh < 2 * h)
end

-- Los cortes posibles de t con esos patrones: { { a, b, inicio } } (a sin el
-- separador si es una pausa; con su punto si es un final).
local function cortes(t, patrones, final)
	local out = {}
	for _, p in ipairs(patrones) do
		for i, j in t:gmatch("()" .. p .. "()") do
			local a, b
			if final then
				a = limpiar(t:sub(1, j - 1))
			else
				a = limpiar(t:sub(1, i - 1))
			end
			b = limpiar(t:sub(j))
			if a ~= "" and b ~= "" and not aMedias(a) then out[#out + 1] = { a, b } end
		end
	end
	return out
end

local function puntos(a, b, final)
	if final then return a, b end
	return a .. "…", "…" .. b
end

-- -> { parte1, parte2, ... } (cada una de tope letras como mucho, si se puede).
function Vz.Partir(t, tope)
	tope = tope or Vz.TOPE
	if type(t) ~= "string" or secreto(t) then return { t } end
	if letras(t) <= tope then return { t } end
	-- Dos partes parejas: el corte que deja la parte más larga lo más corta posible.
	local grupos = { { FINES, true }, { PAUSAS, false }, { COMAS, false } }
	if letras(t) <= 2 * tope then
		for _, gr in ipairs(grupos) do
			local mejor, peor
			for _, c in ipairs(cortes(t, gr[1], gr[2])) do
				local a, b = puntos(c[1], c[2], gr[2])
				local la, lb = letras(a), letras(b)
				if la <= tope and lb <= tope then
					local m = la > lb and la or lb
					if not peor or m < peor then mejor, peor = { a, b }, m end
				end
			end
			if mejor then return mejor end
		end
	end
	-- Muy largo (o sin un corte parejo): la primera parte lo más larga que quepa, y lo demás otra vez.
	for _, gr in ipairs(grupos) do
		local mejor, largo
		for _, c in ipairs(cortes(t, gr[1], gr[2])) do
			local a, b = puntos(c[1], c[2], gr[2])
			local la = letras(a)
			if la <= tope and letras(b) < letras(t) and (not largo or la > largo) then mejor, largo = { a, b }, la end
		end
		if mejor then
			local out = { mejor[1] }
			for _, p in ipairs(Vz.Partir(mejor[2], tope)) do out[#out + 1] = p end
			return out
		end
	end
	-- Ni una pausa: en el último espacio que quepa.
	local a, b
	for i in t:gmatch("()%s+") do
		local x = limpiar(t:sub(1, i - 1)) .. "…"
		if letras(x) <= tope and not aMedias(x) then a, b = x, "…" .. limpiar(t:sub(i)) end
	end
	if a and letras(b) < letras(t) then
		local out = { a }
		for _, p in ipairs(Vz.Partir(b, tope)) do out[#out + 1] = p end
		return out
	end
	return { t }
end

-- El globo de cada parte: la primera con «¿Y luego?», la última con los
-- botones de c. -> el globo de la primera parte.
function Vz.EnPartes(c, partes, hablar)
	local globos = {}
	for k = #partes, 1, -1 do
		local g = setmetatable({ texto = partes[k], alfaParte = k, alfaPartes = #partes }, { __index = c })
		if k < #partes then
			local sigue = globos[k + 1]
			g.acciones = { { texto = L["¿Y luego?"], fn = function() hablar(sigue) end } }
		end
		if k > 1 then
			-- (lo que sigue es lo que pediste: sin aullar ni brincar otra vez)
			g.aullar, g.salto, g.pedido = false, false, true
		end
		globos[k] = g
	end
	return globos[1]
end

---------------------------------------------------------------------------
-- 1. Los avisos de Alfa con su voz
---------------------------------------------------------------------------
-- Sus entradas, por tipo de aviso (las nuevas, al final de cada lista).
Vz.AVISOS = {
	lista = { "¡Ya la tienes! A cobrarla.", "¡Lista! Vamos por tu premio.", "¡Eso era todo, bien hecho!", "Huelo una recompensa…" },
	bolsas = { "¡Uf, ya no cabe nada!", "Tus bolsas piden auxilio.", "Hora de vender lo gris." },
	reparar = { "Ojo, tu equipo se gasta.", "Escucho rechinar tu armadura.", "Un herrero no te caería mal." },
	entrenar = { "¡Tu entrenador te espera!", "¡Hay algo nuevo que aprender!", "Más fuerza para la manada." },
	descanso = { "Qué rico descansar aquí.", "Descansando se gana más.", "Me echo un ratito contigo." },
	descansoBajo = { "Se acabó lo bueno…", "Ojo con tu XP descansada.", "Una posada te vendría bien." },
	bolsaNueva = { "¡Una bolsa nueva!", "¡Más espacio para el botín!", "Esa bolsa te queda perfecta." },
	mazmorra = { "Aquí huele a aventura.", "Quédate cerca, yo te cuido.", "Entramos con cuidado, ¿va?" },
	jefe = { "¡Uno más para la lista!", "¡Ese no se nos escapa!", "Lo anoto en mi libreta." },
	alSalir = { "Te guardé esto mientras peleabas.", "Mientras cazabas, llegó esto.", "Ya afuera, te cuento." },
	oficio = { "¡Subiste de oficio!", "¡Ya sabes más que ayer!", "¡Auuu, nuevo nivel de oficio!" },
}
-- Las que hablan de una sola cosa (no salen cuando son varias misiones).
Vz.SOLO_UNA = { lista = { [1] = true, [2] = true } }
-- Su cara con cada uno (sin cara: atenta si trae botones, como siempre).
Vz.CARA_AVISOS = { lista = "feliz", jefe = "feliz", oficio = "feliz", bolsaNueva = "feliz", descansoBajo = "triste" }

-- Qué aviso es: por su id (los de Hoy pasan «lyaVoz», Inicio/Avisos.lua).
Vz.POR_ID = {
	bolsasLlenas = "bolsas", ["bolsas.bolsaNueva"] = "bolsaNueva", ["mazmorras.entrada"] = "mazmorra",
	["nucleo.alSalirMazmorra"] = "alSalir", ["inicio.entrenar"] = "entrenar",
	["hoy.durabilidad"] = "reparar", ["hoy.bolsas"] = "bolsas", ["hoy.entrenar"] = "entrenar",
	["hoy.descanso"] = "descanso", ["hoy.descansoBajo"] = "descansoBajo",
}
Vz.POR_PREFIJO = { ["recoleccion.nuevo."] = "oficio", ["recoleccion.desuello."] = "oficio" }
-- Sin id: por su título, en tu idioma (la clave en español).
Vz.POR_TITULO = {
	{ "¡Lista para entregar!", "lista" },
	{ "%d misiones listas para entregar", "lista", varias = true },
	{ "Descubriste a %s", "jefe" },
}

local patrones = {}
-- El patrón de Lua de un texto con %s/%d (en tu idioma).
local function patron(clave)
	local t = L[clave]
	if type(t) ~= "string" then return nil end
	local p = patrones[t]
	if p then return p end
	p = t:gsub("%%", "%%%%"):gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
	p = "^" .. p .. "$"
	patrones[t] = p
	return p
end

local function texto(v) return type(v) == "string" and not secreto(v) and v or nil end

-- -> tipo, varias (cuántas misiones, si son más de una)
function Vz.TipoDe(o)
	if type(o) ~= "table" then return nil end
	local id = texto(o.lyaVoz) or texto(o.id)
	if id then
		if Vz.POR_ID[id] then return Vz.POR_ID[id] end
		for pre, tipo in pairs(Vz.POR_PREFIJO) do
			if id:sub(1, #pre) == pre then return tipo end
		end
	end
	local titulo = texto(o.titulo)
	if titulo then
		for _, x in ipairs(Vz.POR_TITULO) do
			local p = patron(x[1])
			local cap = p and titulo:match(p)
			if cap then return x[2], x.varias and tonumber(cap) or nil end
		end
	end
	return nil
end

-- Las frases de un texto, en orden (cada una con su punto).
local function frasesDe(t)
	local out = {}
	local resto = t
	while resto and resto ~= "" do
		local mejor, fin
		for _, p in ipairs(FINES) do
			local i, j = resto:find(p)
			if i and (not mejor or i < mejor) then mejor, fin = i, j end
		end
		if not mejor then out[#out + 1] = limpiar(resto) break end
		out[#out + 1] = limpiar(resto:sub(1, fin))
		resto = resto:sub(fin + 1)
	end
	return out
end

-- Las frases del principio que caben en tope letras (al menos la primera).
local function primeras(t, tope)
	t = texto(t)
	if not t then return nil end
	t = limpiar((t:gsub("\n", " ")))
	if t == "" then return nil end
	local fr = frasesDe(t)
	local out = fr[1]
	for k = 2, #fr do
		local x = out .. " " .. fr[k]
		if letras(x) > tope then break end
		out = x
	end
	return out
end

local function juntar(a, b)
	if not a then return b end
	if not b then return a end
	if a:find("[%.!%?:…»]$") or a:find("[。！？]$") then return a .. " " .. b end
	return a .. ": " .. b
end

-- El dato de cada tipo: lo que no se puede perder (número, nombre), del más
-- completo al más corto (Vz.Aviso usa el más completo que quepa con su voz).
local function primera(t)
	t = texto(t)
	local fr = t and frasesDe(limpiar((t:gsub("\n", " "))))
	return fr and fr[1]
end
local DATO = {
	lista = function(o, varias)
		if varias then
			local nombres = primeras(o.texto, Vz.DOS)
			return { juntar(texto(o.titulo), nombres), nombres and format(L["%d listas: %s"], varias, nombres), texto(o.titulo) }
		end
		return { primeras(o.texto, Vz.DOS) or texto(o.titulo) }
	end,
	mazmorra = function(o)
		local t = texto(o.titulo)
		return { juntar(t, texto(o.texto) and o.texto:match("^([^\n]+)")), t }
	end,
	jefe = function(o) return { texto(o.titulo) } end,
	alSalir = function(o)
		local t = texto(o.texto)
		if not t then return {} end
		local l = {}
		for linea in t:gmatch("[^\n]+") do
			linea = limpiar((linea:gsub("^•%s*", "")))
			if linea ~= "" then l[#l + 1] = linea end
		end
		if #l == 0 then return {} end
		local out = { concat(l, ", ") }
		for n = #l - 1, 1, -1 do out[#out + 1] = concat(l, ", ", 1, n) .. "…" end
		return out
	end,
	oficio = function(o)
		local t = texto(o.titulo)
		return { juntar(t, primeras(o.texto, Vz.DOS)), juntar(t, primera(o.texto)), t }
	end,
}
-- Los de Hoy traen su renglón con el dato; los demás, sus primeras frases.
local function datosDe(tipo, o, varias)
	local f = DATO[tipo]
	local l = f and f(o, varias) or { texto(o.lyaDato) or primeras(o.texto, Vz.DOS), not texto(o.lyaDato) and primera(o.texto) or nil, texto(o.titulo) }
	local out, ya = {}, {}
	for k = 1, 5 do
		local x = l[k]
		if type(x) == "string" and x ~= "" and not ya[x] then out[#out + 1] = x ya[x] = true end
	end
	return out
end

local function voces()
	local d = N.DatosPersonaje(ID)
	d.voces = type(d.voces) == "table" and d.voces or {}
	return d.voces
end

-- Su voz y el dato, en dos renglones: arriba ella, abajo el dato; si el dato
-- es largo, seguido. -> texto o nil (no cabe en dos renglones).
local function componer(v, dato)
	local lv, ld = letras(v), letras(dato)
	if lv <= Vz.LINEA - 5 and ld <= Vz.LINEA then return v .. "\n" .. dato end
	if lv + 1 + ld <= Vz.DOS then return v .. " " .. dato end
	return nil
end

-- -> texto, cara, anotar (fn: guarda la entrada que dijo; Ce.Decir la llama
-- cuando de verdad sale), o nil.
function Vz.Aviso(o)
	if type(o) ~= "table" or o.lyaVozNo then return nil end
	if secreto(o.titulo) or secreto(o.texto) or secreto(o.lyaDato) then return nil end
	local tipo, varias = Vz.TipoDe(o)
	local lista = tipo and Vz.AVISOS[tipo]
	if not lista then return nil end
	local datos = datosDe(tipo, o, varias)
	if #datos == 0 then return nil end
	-- La entrada que hace más que no dice (entre las que caben con el dato).
	local d = voces()
	local orden = {}
	local una = varias and Vz.SOLO_UNA[tipo]
	for i = 1, #lista do if not (una and una[i]) then orden[#orden + 1] = i end end
	sort(orden, function(a, b)
		local ta, tb = tonumber(d[tipo .. a]) or 0, tonumber(d[tipo .. b]) or 0
		if ta ~= tb then return ta < tb end
		return a < b
	end)
	for _, dato in ipairs(datos) do
		for _, i in ipairs(orden) do
			local t = componer(L[lista[i]], dato)
			if t then
				local clave = tipo .. i
				return t, Vz.CARA_AVISOS[tipo], function() voces()[clave] = reloj() end, tipo
			end
		end
	end
	-- No cabe con su voz: el dato solo (nunca se pierde).
	return datos[1], Vz.CARA_AVISOS[tipo], nil, tipo
end
