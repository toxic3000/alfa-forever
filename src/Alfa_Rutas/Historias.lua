-- Alfa - Rutas: las historias de Forever (1.5.7, C7). toxic3000 / La Jauría. GPL-3.0.
--
-- Forever trae sus propias líneas de historia (misiones con id 90000 o más) que
-- las bases de los servidores no conocen. Alfa ya las tenía en su paquete de
-- datos (Alfa_Datos/Historia.lua: 3 líneas y 22 misiones, leídas del juego
-- instalado), pero solo servían para armar las guías: nadie se las enseñaba al
-- jugador. Ahora:
--   * en Hoy, «Para ti ahora», una tarjeta con la historia que llevas (o la que
--     te espera a tu nivel): su nombre (del juego), «5 de 11» y la siguiente
--     misión con «Llévame»;
--   * /alfa forever abre las tres, cada una con su avance y su «Llévame» (1.9.1: /alfa historias es de Lya, que
--     carga después y se quedaba con él);
--   * al terminar una, Lya lo festeja (una página de tu historia).
-- Solo números en los datos: el nombre de cada línea y de cada misión lo da el
-- juego (C_QuestLine.GetQuestLineInfo, C_QuestLog). Una línea que el juego no
-- nombra y de la que no llevas nada no sale (puede ser de la otra facción).
-- Nada en combate; lo que se arma se guarda 30 s (Hoy repinta cada segundo).
--
--   Hs.Lineas() -> { { id, nombre, misiones, hechas, total, completa, enCurso,
--       siguiente = { qid, titulo, enRegistro } | nil, zona = uiMapID | nil, nivel = { lo, hi } | nil } }
--   Hs.Tarjeta() -> tarjeta de Hoy | nil      Hs.Ir(linea) -> ok, motivo
--   Hs.Abrir()   (la ventana)                  Hs.AlEntregar(qid) -> festejó
-- Contrato: AlfaRuta.Historias(), AlfaRuta.HistoriaTarjeta(), AlfaRuta.HistoriaIr(id), AlfaRuta.AbrirHistorias().

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local type, ipairs, pairs, tonumber, tostring, pcall, rawget, format = type, ipairs, pairs, tonumber, tostring, pcall, rawget, string.format
local min, max = math.min, math.max

local Hs = {}
M.Historias = Hs

Hs.CACHE = 30      -- s que vale lo armado (Hoy repinta cada segundo)
Hs.DESDE = 90000   -- las misiones de las historias de Forever tienen este número o más
Hs.ARRIBA = 3      -- una historia sin empezar se ofrece si su zona no te queda más de 3 niveles arriba

local function AD()
	local D = rawget(_G, "AlfaDatos")
	return type(D) == "table" and D or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function texto(v) if secreto(v) or type(v) ~= "string" or v == "" then return nil end return v end
local function nivel() return N.LeerNumero and N.LeerNumero(UnitLevel and UnitLevel("player")) or 1 end

local function hecha(q)
	local C = N.Cliente
	return C and C.MisionHecha and C.MisionHecha(q) or false
end
local function enRegistro(q)
	local C = N.Cliente
	return C and C.EnMision and C.EnMision(q) or false
end

-- El nombre de la línea, del juego: C_QuestLine.GetQuestLineInfo(misión, mapa).
local function nombreLinea(l, mapa)
	local QL = rawget(_G, "C_QuestLine")
	local fn = type(QL) == "table" and QL.GetQuestLineInfo
	if type(fn) ~= "function" then return nil end
	for _, q in ipairs(l.misiones) do
		local ok, info = pcall(fn, q, mapa)
		if ok and type(info) == "table" and not secreto(info) then
			local n = texto(info.questLineName)
			if n then return n end
		end
		if q ~= l.misiones[1] then break end -- (la primera y la que sigue bastan)
	end
	return nil
end

-- Dónde empieza una misión (el punto de «inicio» que el juego guarda para ella).
local function inicio(qid)
	local D = AD()
	if not (D and D.ZonasMision) then return nil end
	local ok, zs = pcall(D.ZonasMision, qid)
	if not (ok and type(zs) == "table") then return nil end
	for _, z in ipairs(zs) do
		if type(z) == "table" and z.objetivo == "inicio" then return z end
	end
	return zs[1]
end

local function nivelesZona(mapa)
	local Mu = rawget(_G, "AlfaMundo")
	if not (mapa and type(Mu) == "table" and type(Mu.NivelesZona) == "function") then return nil end
	local ok, lo, hi = pcall(Mu.NivelesZona, mapa)
	if ok and type(lo) == "number" then return { lo = lo, hi = type(hi) == "number" and hi or lo } end
	return nil
end

---------------------------------------------------------------------------
-- Las líneas
---------------------------------------------------------------------------
local cache = { t = -1e9 }
function Hs.Olvidar() cache = { t = -1e9 } end

local function armar(sinCargar)
	local D = AD()
	if not (D and D.LineasHistoria) then return {} end
	-- (quien solo mira de pasada, como Lya, no carga los datos de Alfa por esto)
	if sinCargar and D.Listo and not D.Listo() then return nil end
	local ok, lineas = pcall(D.LineasHistoria)
	if not (ok and type(lineas) == "table") then return {} end
	local out = {}
	for _, l in ipairs(lineas) do
		if type(l) == "table" and type(l.misiones) == "table" and #l.misiones > 0 then
			local e = { id = l.id, misiones = l.misiones, total = #l.misiones, hechas = 0 }
			for _, q in ipairs(l.misiones) do
				if hecha(q) then e.hechas = e.hechas + 1
				elseif not e.siguiente then e.siguiente = { qid = q, enRegistro = enRegistro(q) } end
				if enRegistro(q) then e.enCurso = true end
			end
			e.completa = e.hechas >= e.total
			local z = inicio(e.siguiente and e.siguiente.qid or l.misiones[1])
			e.zona = z and z.mapa or nil
			e.nombre = nombreLinea(l, e.zona)
			e.nivel = nivelesZona(e.zona)
			-- Una línea que el juego no nombra y de la que no llevas nada no sale.
			if e.nombre or e.hechas > 0 or e.enCurso then
				e.nombre = e.nombre or format(L["Una historia de Forever (%d misiones)"], e.total)
				if e.siguiente then e.siguiente.titulo = M.TituloMision(e.siguiente.qid) end
				out[#out + 1] = e
			end
		end
	end
	return out
end

function Hs.Lineas(sinCargar)
	local t = GetTime and GetTime() or 0
	if cache.lista and t - cache.t < Hs.CACHE then return cache.lista end
	if enCombate() and cache.lista then return cache.lista end
	local l = armar(sinCargar)
	if not l then return cache.lista or {} end
	cache.t, cache.lista = t, l
	return cache.lista
end

-- ¿El juego dice que esa historia está a tu alcance en su mapa? (las que el juego
-- ofrece a tu facción y a tu nivel: C_QuestLine.GetAvailableQuestLines). Sin esa
-- función, basta con que el juego la nombre. La primera vez por mapa se le pide
-- al juego (RequestQuestLinesForMap) y vale la próxima vez que se mire.
local pedidos = {}
local function alAlcance(e)
	local QL = rawget(_G, "C_QuestLine")
	local fn = type(QL) == "table" and QL.GetAvailableQuestLines
	if type(fn) ~= "function" or not e.zona then return true end
	local ok, lista = pcall(fn, e.zona)
	if ok and type(lista) == "table" and not secreto(lista) then
		for _, x in ipairs(lista) do
			if type(x) == "table" and tonumber(x.questLineID) == e.id then return true end
		end
	end
	if not pedidos[e.zona] and type(QL.RequestQuestLinesForMap) == "function" then
		pedidos[e.zona] = true
		pcall(QL.RequestQuestLinesForMap, e.zona)
	end
	return false
end
Hs.AlAlcance = alAlcance

-- La que mejor te queda ahora: la que llevas (la más avanzada) o, sin ninguna
-- empezada, la que te espera a tu nivel (y que el juego te ofrece).
function Hs.Mejor()
	local mejor
	for _, e in ipairs(Hs.Lineas()) do
		if not e.completa and (e.hechas > 0 or e.enCurso) then
			if not mejor or e.hechas / e.total > mejor.hechas / mejor.total then mejor = e end
		end
	end
	if mejor then return mejor, "llevas" end
	local nv = nivel()
	for _, e in ipairs(Hs.Lineas()) do
		if not e.completa and e.nivel and nv + Hs.ARRIBA >= e.nivel.lo and nv <= e.nivel.hi + 5 and alAlcance(e) then return e, "espera" end
	end
	return nil
end

---------------------------------------------------------------------------
-- Llévame
---------------------------------------------------------------------------
-- -> ok, motivo
function Hs.Ir(linea)
	local e = type(linea) == "table" and linea or nil
	if not e then
		for _, x in ipairs(Hs.Lineas()) do if x.id == tonumber(linea) then e = x end end
	end
	if not (e and e.siguiente) then return false, "completa" end
	if enCombate() then
		M.TrasPelea(L["Historias de Forever"], "historia", function() Hs.Ir(e) end, "llevo")
		return false, "combat"
	end
	local q = e.siguiente.qid
	if enRegistro(q) and AlfaRuta and AlfaRuta.LlevameMision then return AlfaRuta.LlevameMision(q) end
	-- Sin tomarla todavía: a donde empieza.
	local z, D = inicio(q), AD()
	local mapa, x, y
	if z and D and D.EnMapa then
		local ok, a, b, c = pcall(D.EnMapa, z.c, z.wx, z.wy, z.mapa)
		if ok then mapa, x, y = a, b, c end
	end
	if not (mapa and x and y) then
		M.Aviso(L["Historias de Forever"], L["Todavía no sé dónde empieza: el juego te la marca en el mapa cuando está a tu alcance."], { icono = "ic-aviso", tono = "aviso" })
		return false, "sinLugar"
	end
	local Ir = M.IrMision
	local titulo = e.siguiente.titulo or L["Una misión"]
	local t = Ir and Ir.Viajar and Ir.Viajar({ map = mapa, x = x, y = y }, titulo, L["Historia de Forever"])
	if not t then return false, "flecha" end
	M.Empezar()
	M.Aviso(L["Historias de Forever"], format(L["Vamos por %s, de %s. Sigue la flecha."], M.Citar(titulo), e.nombre), { icono = "ic-flecha" })
	return true
end

---------------------------------------------------------------------------
-- Los datos de Alfa para una tarjeta de Hoy (también Legado.lua y Fiesta.lua).
-- Abrir Alfa en Hoy nunca carga Alfa_Datos en ese mismo cuadro (prueba
-- 150_rendimiento_paginas: eran 50-100 ms y 10 MB): se piden un segundo después,
-- fuera de combate y con la ventana aún abierta, y Hoy se rehace al llegar
-- (ALFA_DATOS_LISTOS, Inicio.lua). -> true si ya están
---------------------------------------------------------------------------
local pidio = false
function M.DatosParaHoy()
	local D = AD()
	if not D then return false end
	if type(D.Listo) ~= "function" or D.Listo() then return true end
	if not pidio and not enCombate() and N.Despues then
		pidio = true
		N.Despues(1, function()
			pidio = false
			local O = N.Ventana
			local f = O and O.Marco and O.Marco()
			if not (f and f.IsShown and f:IsShown()) then return end
			if not enCombate() and type(D.Cargar) == "function" then pcall(D.Cargar) end
		end)
	end
	return false
end

---------------------------------------------------------------------------
-- La tarjeta de Hoy («Para ti ahora»)
---------------------------------------------------------------------------
function Hs.Tarjeta()
	if enCombate() or not M.DatosParaHoy() then return nil end
	local e, como = Hs.Mejor()
	if not e then return nil end
	local sig = e.siguiente
	local partes = {}
	partes[#partes + 1] = format(L["%d de %d"], e.hechas, e.total)
	if sig then partes[#partes + 1] = format(sig.enRegistro and L["Ahora: %s"] or L["Sigue: %s"], M.Citar(sig.titulo or L["Una misión"])) end
	local t = {
		clave = "historia", icono = "ic-guia", tono = "acento", sobre = L["Historias de Forever"],
		titulo = como == "espera" and format(L["Te espera una historia: %s"], e.nombre) or e.nombre,
		texto = table.concat(partes, "  \194\183  "),
		ayuda = L["Las misiones propias de Forever, en orden. «Llévame» pone la flecha en la que sigue."],
		descartarClave = "hoy.historia." .. tostring(e.id),
	}
	if sig then t.accion = { texto = L["Llévame"], icono = "ic-seguir", alClic = function() Hs.Ir(e) end } end
	t.secundaria = { texto = L["Ver las historias"], alClic = function() Hs.Abrir() end }
	return t
end

---------------------------------------------------------------------------
-- La ventana: las historias, cada una con su avance
---------------------------------------------------------------------------
local v, ui = nil, {}

local function llenar()
	if not (v and v:IsShown()) then return end
	Hs.Olvidar()
	local lista = {}
	for _, e in ipairs(Hs.Lineas()) do
		local partes = { format(L["%d de %d"], e.hechas, e.total) }
		if e.completa then partes[#partes + 1] = L["¡Terminada!"]
		elseif e.siguiente then partes[#partes + 1] = format(L["Sigue: %s"], M.Citar(e.siguiente.titulo or L["Una misión"])) end
		if e.nivel then partes[#partes + 1] = format(L["Niveles %d–%d"], e.nivel.lo, e.nivel.hi) end
		lista[#lista + 1] = { variante = "compacta", icono = e.completa and "ic-exito" or "ic-guia", tono = e.completa and "exito" or "acento",
			titulo = e.nombre, texto = table.concat(partes, "  \194\183  "),
			accion = (not e.completa and e.siguiente) and { texto = L["Llévame"], alClic = function() Hs.Ir(e) end } or nil }
	end
	ui.lista:Llenar(lista)
	K.Mostrar(ui.lista, #lista > 0)
	K.Mostrar(ui.vacio, #lista == 0)
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

function Hs.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if enCombate() then M.TrasPelea(L["Historias de Forever"], "historias", Hs.Abrir) return false end
	if not v then
		v = K.Ventana({ nombre = "AlfaHistoriasForever", titulo = L["Historias de Forever"],
			subtitulo = L["Las misiones propias de Forever, cada historia con su avance"], icono = "ic-guia", ancho = 560, alto = 420, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "vacio", titulo = L["Ninguna historia a la vista todavía"],
			texto = L["Las historias de Forever salen aquí cuando el juego te las enseña o empiezas una."] }))
		ui.lista = p:Agregar(K.Rejilla(p, { min = 420, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	return true
end

---------------------------------------------------------------------------
-- Al terminar una historia, Lya lo festeja (una vez)
---------------------------------------------------------------------------
local function festejadas()
	local d = M.Personaje()
	d.historiasFestejadas = type(d.historiasFestejadas) == "table" and d.historiasFestejadas or {}
	return d.historiasFestejadas
end

function Hs.AlEntregar(qid)
	qid = tonumber(qid)
	local D = AD()
	-- (solo una misión de Forever puede ser de una historia: las demás no cargan nada)
	if not (qid and qid >= Hs.DESDE and D and D.LineaDeMision) then return false end
	if enCombate() then
		N.FueraDeCombate("rutas.historia." .. qid, function() Hs.AlEntregar(qid) end)
		return false
	end
	local ok, linea = pcall(D.LineaDeMision, qid)
	if not (ok and linea) then return false end
	Hs.Olvidar()
	local e
	for _, x in ipairs(Hs.Lineas()) do if x.id == linea then e = x end end
	-- (la que acabas de entregar ya cuenta aunque el juego tarde en marcarla)
	if not e then return false end
	local hechas = e.hechas
	if not hecha(qid) then hechas = hechas + 1 end
	if hechas < e.total then return false end
	local f = festejadas()
	if f[linea] then return false end
	f[linea] = true
	local Ly = rawget(_G, "AlfaLya")
	if type(Ly) == "table" and type(Ly.FestejarHistoria) == "function" then
		local bien, si = pcall(Ly.FestejarHistoria, linea, e.nombre)
		if bien and si then return true end
	end
	M.Aviso(L["¡Terminaste una historia de Forever!"], format(L["%s: %d misiones. ¡Auuu!"], e.nombre, e.total), { icono = "ic-exito", tono = "exito", lobo = "aullando" })
	return true
end

if N.Confirmar then
	N.Confirmar("rutas", {
		{ id = "historias", area = L["Historias de Forever"], titulo = L["Las historias de Forever en «Cómo voy»"],
			texto = L["1. Escribe /alfa forever.\n2. Mira las historias y su avance.\nFunciona si: cada historia sale con su nombre del juego (no «Una historia de Forever»), «5 de 11» cuadra con lo que hiciste y «Llévame» pone la flecha donde empieza la siguiente. Al terminar una, Lya lo festeja."],
			abrir = function() Hs.Abrir() end },
	})
end

N.Evento("QUEST_TURNED_IN", function(_, qid) N.Intentar("rutas.historias", Hs.AlEntregar, qid) end)
N.Evento("QUEST_ACCEPTED", function() Hs.Olvidar() end)
N.Escuchar("ALFA_DATOS_LISTOS", function() Hs.Olvidar() end)

N.Comando("forever", function() Hs.Abrir() end, L["las historias propias de Forever, con su avance y «Llévame»"])

-- Lya sabe contar lo nuevo de Forever (Pregúntale a Lya).
N.AlConectar(function()
	local Ly = rawget(_G, "AlfaLya")
	if not (type(Ly) == "table" and type(Ly.Ensenar) == "function") then return end
	for _, p in ipairs({
		{ id = "rutas.historias", icono = "ic-guia", pregunta = L["¿Qué son las historias de Forever?"],
			respuesta = L["Son las misiones propias de Forever, en cadena. En «Cómo voy» te digo cuál llevas y cuántas te faltan, con «Llévame»; todas están en /alfa forever."] },
		{ id = "rutas.legado", icono = "ic-nivel", pregunta = L["¿Qué reto del Legado me queda de camino?"],
			respuesta = L["En «Cómo voy», «Reto del Legado» te dice el reto que tienes más a la mano y lo que te falta, con «Guíame» al más cercano. Y cuando lo avanzas, te lo digo."] },
		{ id = "rutas.fiesta", icono = "ic-raros", pregunta = L["¿Qué hay en la fiesta de hoy?"],
			respuesta = L["Cuando el calendario del juego dice que hay fiesta, en «Cómo voy» sale «La fiesta de hoy»: sus misiones a tu nivel y sus comerciantes cerca, con «Guíame»."] },
	}) do
		p.modulo = M.ID
		pcall(Ly.Ensenar, p)
	end
end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.Historias = function(sinCargar) return Hs.Lineas(sinCargar) end
AlfaRuta.HistoriaTarjeta = function() return Hs.Tarjeta() end
AlfaRuta.HistoriaIr = function(linea) return Hs.Ir(linea) end
AlfaRuta.AbrirHistorias = function() return Hs.Abrir() end
