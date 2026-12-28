-- Alfa - Rutas: «Caíste 2 veces en este paso» (1.8.5, frente «recuadro»). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 13/12: 24 muertes en un día, casi todas en los mismos pasos de una guía: lo que pide la misión era más de lo
-- que podía solo. Alfa ya cuenta dónde caes (Alfa_Mundo/Rastro.lua, «Aquí caíste 3 veces»: el lugar); aquí se cuenta
-- EN QUÉ PASO. Cuando caes 2 veces en el mismo paso de tu guía, la línea de sugerencia del recuadro (Lineas.lua) te
-- deja dos salidas con un clic, y nada se hace solo:
--   «Pedir grupo»   deja escrito el mensaje en tu caja del chat (AlfaRuta.PedirGrupo → N.PedirGrupo, tú das Intro);
--   «Saltarla»      omite la misión de ese paso, con su «Deshacer» (Rs.OmitirMision), o el paso si no pide misión.
-- Ya en grupo no ofrece pedir uno. Dentro de una mazmorra no cuenta (ahí manda su propio plan, Mazmorras/Intentos.lua).
--
-- 1.9.4 (6): las misiones sueltas, las tandas y «Tu ruta» se vuelven a armar y su «paso 3» ya es de otra misión. Si el paso
-- tiene una misión abierta, la caída se cuenta a ESA misión, vaya en la guía que vaya («Caíste 2 veces en esta misión»); solo
-- sin misión se cuenta al paso. Una misión con Mu.VECES caídas en la semana, o que se hace junto a un lugar donde caes
-- (AlfaMundo.LugaresPeligro), va al final de la tanda y de «Para ti» (no se quita) hasta que subes de nivel o vas en grupo.
-- Si te tumbó otro jugador (lo dice Combate, Caida.lua) no fue culpa de la misión: esa caída se quita de la cuenta.
--
--   Mu.Cuenta(guia, paso) -> cuántas veces caíste en ese paso, o en su misión (los últimos Mu.DIAS / Mu.DIAS_MISION días)
--   Mu.DeMision(qid) -> n       Mu.NoFue() -> bool   la última no cuenta: fue otro jugador
--   Mu.Evitar(qid, lugares) -> "mision" | "lugar" | nil     lugares: { {map, x, y, f}, ... } donde se hace
--   Mu.Revision() -> n          cambia cuando puede cambiar lo que dice Mu.Evitar
--   Mu.Anotar() -> n | nil      lo llama PLAYER_DEAD (y el banco)
--   Mu.Olvidar()                (el banco)
-- Lo guardado, chico y por personaje: M.Personaje().muertesPaso = { ["guia:paso"] = { n, t }, ["m:misión"] = { n, t, nv } }
-- (hasta Mu.TOPE_CLAVES; nv: tu nivel al caer) y M.Personaje().subisteEn, cuándo subiste de nivel la última vez.

local ADDON, M = ...
local L, N = M.L, M.N

local Mu = {}
M.Muertes = Mu

local type, pairs, ipairs, tonumber, tostring, pcall, rawget = type, pairs, ipairs, tonumber, tostring, pcall, rawget
local format = string.format

Mu.VECES = 2          -- caídas en el mismo paso para ofrecer salida
Mu.DIAS = 3           -- cuánto dura la cuenta de un paso
Mu.DIAS_MISION = 7    -- y la de una misión
Mu.JUNTO = 80         -- yardas: hacerla a esto o menos de un lugar donde caes es hacerla ahí
Mu.TOPE_CLAVES = 24   -- pasos y misiones que se recuerdan, como mucho
Mu.ESPERA = 10        -- segundos entre una caída y otra para que cuenten dos (un solo PLAYER_DEAD, a veces dos)

local ultima = -1e9
local cual          -- { clave, t }: la última anotada (por si resulta que fue otro jugador)
local rev = 0
local function reloj() return time and time() or 0 end
local function Gu() return M.Guia end

local function datos()
	local p = M.Personaje()
	if type(p.muertesPaso) ~= "table" then p.muertesPaso = {} end
	return p.muertesPaso
end

local function vale(k, v)
	local dias = tostring(k):find("^m:") and Mu.DIAS_MISION or Mu.DIAS
	return type(v) == "table" and reloj() - (tonumber(v.t) or 0) <= dias * 86400
end

local function podar(t)
	local vivas = {}
	for k, v in pairs(t) do
		if vale(k, v) then vivas[#vivas + 1] = k else t[k] = nil end
	end
	if #vivas > Mu.TOPE_CLAVES then
		table.sort(vivas, function(a, b) return (t[a].t or 0) < (t[b].t or 0) end)
		for i = 1, #vivas - Mu.TOPE_CLAVES do t[vivas[i]] = nil end
	end
end

local function cuantas(k)
	local v = datos()[k]
	return vale(k, v) and tonumber(v.n) or 0
end
function Mu.DeMision(qid) return cuantas("m:" .. tostring(tonumber(qid))) end
function Mu.Revision() return rev end

local function nivel() return M.Indice.Jugador().level end

local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and N.Leer(si) == true
end

local function enGrupo()
	local f = rawget(_G, "IsInGroup")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and N.Leer(si) == true
end

-- La misión de ese paso que sigue abierta (la que se pide grupo o se salta). -> qid, título | nil
local function misionDe(v)
	for _, o in ipairs(type(v) == "table" and v.objetivos or {}) do
		if type(o) == "table" and tonumber(o.mision) and (o.estado == "abierta" or o.estado == "pendiente") then
			local q = tonumber(o.mision)
			return q, M.TituloMision(q)
		end
	end
	return nil
end

function Mu.Cuenta(guia, paso)
	local G = Gu()
	local g, i, v = G.Actual and G.Actual(), G.PasoVivo()
	local q = type(g) == "table" and g.id == guia and i == paso and misionDe(v) or nil
	return cuantas(q and "m:" .. q or tostring(guia) .. ":" .. tostring(paso))
end

-- ¿Conviene dejarla para después? Solo a solas y mientras sigas en el nivel en que caíste.
local function lugaresMalos()
	local AM = rawget(_G, "AlfaMundo")
	if type(AM) ~= "table" or type(AM.LugaresPeligro) ~= "function" then return nil end
	local ok, l = N.Intentar("rutas.lugaresPeligro", AM.LugaresPeligro, tonumber(M.Personaje().subisteEn) or 0)
	return ok and type(l) == "table" and l[1] and l or nil
end
function Mu.Evitar(qid, lugares)
	if enGrupo() then return nil end
	local k = "m:" .. tostring(tonumber(qid))
	local v = datos()[k]
	if vale(k, v) and (tonumber(v.n) or 0) >= Mu.VECES and (tonumber(v.nv) or 0) >= nivel() then return "mision" end
	local malos = lugares and lugares[1] and lugaresMalos()
	local aMundo = malos and N.Cliente and N.Cliente.MapaAMundo
	if type(aMundo) ~= "function" then return nil end
	for _, p in ipairs(lugares) do
		local c, x, y
		if p.map and p.x then c, x, y = aMundo(p.map, p.x, p.y, p.f) end
		for _, l in ipairs(c and malos or {}) do
			if l.c == c and (l.x - x) ^ 2 + (l.y - y) ^ 2 <= Mu.JUNTO ^ 2 then return "lugar" end
		end
	end
	return nil
end

local function linea(g, i, n)
	local _, v = Gu().PasoVivo()
	local q, titulo = misionDe(v)
	local Rs = M.Rastreador
	local d = { alta = true, tono = "aviso", icono = "ic-aviso", clave = format("muertes:%s:%d", tostring(g.id), i),
		titulo = q and M.Plural(n, L["Caíste %d vez en esta misión"], L["Caíste %d veces en esta misión"])
			or M.Plural(n, L["Caíste %d vez en este paso"], L["Caíste %d veces en este paso"]) }
	if q and not enGrupo() and AlfaRuta and AlfaRuta.PedirGrupo then
		d.uno = { L["Pedir grupo"], function() AlfaRuta.PedirGrupo(q) end }
	end
	local salto = { q and L["Saltarla"] or L["Saltar el paso"], function()
		if q and Rs and Rs.OmitirMision then Rs.OmitirMision(q, titulo)
		else
			local paso = Gu().Omitir(i)
			if type(paso) == "number" and Rs and Rs.OfrecerDeshacer then Rs.OfrecerDeshacer(g.id, paso) end
		end
		if M.Lineas then M.Lineas.Quitar(d.clave) end
	end }
	if d.uno then d.dos = salto else d.uno = salto end
	return d
end

function Mu.Anotar()
	local G = Gu()
	if not (G and G.Actual and G.PasoVivo) or enInstancia() then return nil end
	local g = G.Actual()
	local i, v = G.PasoVivo()
	if not (type(g) == "table" and g.id and type(i) == "number") then return nil end
	local ahora = GetTime and GetTime() or 0
	if ahora - ultima < Mu.ESPERA then return nil end
	ultima = ahora
	local t = datos()
	podar(t)
	local q = misionDe(v)
	local clave = q and "m:" .. q or tostring(g.id) .. ":" .. i
	local x, nv = t[clave], q and nivel() or nil
	-- (con un nivel más es otra pelea: la cuenta de la misión empieza de nuevo)
	if not vale(clave, x) or x.nv ~= nv then x = { n = 0 } end
	x.n, x.t, x.nv = (tonumber(x.n) or 0) + 1, reloj(), nv
	t[clave] = x
	cual, rev = { clave = clave, t = reloj() }, rev + 1
	M.Avisar("PARATI")
	if x.n >= Mu.VECES and M.Lineas then
		M.Lineas.Poner("muertes", linea(g, i, x.n), function()
			local g2 = G.Actual()
			return type(g2) == "table" and g2.id == g.id and G.PasoVivo() == i
		end)
	end
	return x.n
end

-- Fue otro jugador: la misión no tuvo la culpa (AlfaRuta.CaidaDeJugador, lo llama Combate).
Mu.ATRAS = 180 -- segundos que se espera esa noticia
function Mu.NoFue()
	local c = cual
	cual, rev = nil, rev + 1 -- (y su lugar tampoco cuenta)
	M.Avisar("PARATI")
	if not c or reloj() - c.t > Mu.ATRAS then return false end
	local t = datos()
	local x = t[c.clave]
	if type(x) ~= "table" then return false end
	x.n = (tonumber(x.n) or 1) - 1
	if x.n <= 0 then t[c.clave] = nil end
	if x.n < Mu.VECES and M.Lineas then M.Lineas.Quitar("muertes") end
	return true
end
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.CaidaDeJugador = function() return Mu.NoFue() end

function Mu.Olvidar()
	ultima, cual, rev = -1e9, nil, rev + 1
	local p = M.Personaje()
	p.muertesPaso, p.subisteEn = nil, nil
	if M.Lineas then M.Lineas.Quitar("muertes") end
end

N.Evento("PLAYER_LEVEL_UP", function()
	M.Personaje().subisteEn = reloj()
	rev = rev + 1
end)
N.Evento("PLAYER_DEAD", function()
	rev = rev + 1 -- (aunque no sigas nada: el lugar donde caíste también cuenta)
	-- (esta es otra caída: si fue de un jugador, no perdona a la de antes)
	if (GetTime and GetTime() or 0) - ultima >= Mu.ESPERA then cual = nil end
	-- (se espera un poco: el paso vivo es el de antes de caer, y nada pesado en el mismo cuadro de la caída)
	N.Despues(1, function() N.Intentar("rutas.muertes", Mu.Anotar) end)
end)
