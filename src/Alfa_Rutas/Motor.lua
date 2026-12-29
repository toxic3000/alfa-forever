-- Alfa - Rutas: el motor de guías propio de Alfa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Escrito de cero para Alfa (docs/notas-1.5.0/formato-guias.md, guias.md). Lleva
-- las guías (las generadas por tools/guias.py, «Mis rutas», «Cerrar mis
-- misiones», los oficios), sus pestañas y el paso de ahora; cada paso se
-- completa con lo que dice el juego (el registro de misiones por N.AlDiario,
-- tu nivel, tus bolsas, tus oficios, dónde estás) y la flecha va por N.Viaje.
-- Los nombres los da el juego: el motor no trae ningún texto de Blizzard.
--
-- La API (global AlfaGuia = M.Guia):
--   Catalogo(esquema, filas)        las guías que hay (sin sus pasos: van a pedido)
--   Registrar(def) -> ok, motivo    una guía con sus pasos (texto o tabla)
--   Lista(filtro) -> { ficha, ... } ficha = { id, titulo, faccion, razas, clases, desde, hasta, zona,
--                                   categoria, paquete, siguiente = { id, ... }, cargada }
--   Ficha(id), Titulo(id), Hay(id)
--   Abrir(id) -> pestaña | nil, motivo ("nada" | "pestanas" | "combate")
--   Actual() -> { id, titulo, total } | nil       (la guía de la pestaña activa)
--   PasoVivo() -> i, paso | nil                   (el paso por hacer; paso = Vista(i))
--   Vista(i) -> paso | nil                        (formato-guias.md, «La forma final de un paso»)
--   Avance() -> hechos, total
--   Indice() -> i                                 (el paso que se mira: el vivo, salvo que mires otro)
--   Total() -> número de pasos
--   Ir(i), Siguiente(), Anterior()                (mirar otro paso; no cambia nada)
--   Omitir(i) -> i, Desomitir(i) -> bool, SaltarHasta(i) -> n, Reiniciar(id)
--   OmitirMision(q, si), MisionOmitida(q), Fijar(q, si), Fijada(q)
--   MarcarMeta(i, j, si), MetaMarcada(i, j), OmitirMeta(i, j), MetaHecha(i, j), ApuntarMeta(i, j) -> ok, texto
--   ParaTi(id) -> bool, Quitar(id), Omitido(i), Fijadas(), MoverPestana(desde, hasta),
--   Misiones(id) -> { q, ... } (si ya están sus pasos), Progreso(id) -> hechos, total | nil
--   HacerLugar = fn(id) -> true   (lo pone EnCurso.lua: con las pestañas llenas, hace lugar)
--   Mantener(clave, si), Mantenido() -> bool   (no cerrar la ventana de misión/charla mientras otro la usa)
--   Pestanas() -> { { id, titulo, hechos, total }, ... }, activa
--   AbrirPestana(id, activar), CerrarPestana(i), ElegirPestana(i), ReabrirCerrada(id, en), Cerradas()
--   QuiereMision(q, verbo) -> bool                ("aceptar" | "entregar" | nil = cualquiera; de aquí en adelante)
--   Destino() -> mapa, x, y, etiqueta, objetivo   (a dónde va la flecha ahora)
--   Sugerencias(n) -> { ficha, ... }              (las que te sirven ahora, la mejor primero)
--   Entrenar() -> { nivel, pnj, mapa, x, y } | nil (hechizos nuevos de tu clase por entrenar)
--   Siguientes(id) -> { id, ... }, Terminada(id) -> bool, Perdida() -> q, titulo, ResponderPerdida(q, "volver"|"sacar")
--   Cerca() -> { { paso, meta, texto, mapa, x, y, yardas }, ... }   (lo de más adelante que te queda cerca; con una misión elegida, lo de tus otras misiones ahí mismo: AlLado.lua)
--   HayOtroLugar() -> yardas | nil ; OtroLugar() -> bool   (otro campamento de lo que falta, no el bicho de junto: Alarga.lua)
--   EsMiDestino(t) -> bool                        (la flecha la puso la guía, no tú)
-- Mensajes (N.Emitir): ALFA_GUIA (id: cambió la guía activa), ALFA_GUIA_PASO (vivo, antes),
--   ALFA_GUIA_AVANCE (algo de un paso cambió), ALFA_GUIA_VISTA (i), ALFA_GUIA_PESTANAS,
--   ALFA_GUIA_OMITIDO (i), ALFA_GUIA_FIN (id), ALFA_GUIAS (se registraron guías).
-- Estado del personaje: AlfaCharDB.guia (formato-guias.md §6). Migración 6: lo
-- omitido y fijado del motor viejo (AlfaCharDB.skippedQuests / pinnedQuests).
--
-- Archivos: Motor.lua (esto: registro, estado, pestañas, la API), MotorPasos.lua
-- (leer pasos, decidir qué está hecho, la vista) y MotorFlecha.lua (la flecha,
-- los lugares a los que llegas y los eventos del juego).

local ADDON, M = ...
local N, L = M.N, M.L

local G, P = {}, {}
M.Guia, M.GuiaP = G, P
G._p = P -- (el banco)
AlfaGuia = G

local type, pairs, ipairs, tonumber, tostring, next = type, pairs, ipairs, tonumber, tostring, next
local format, concat, sort, wipe = string.format, table.concat, table.sort, wipe or function(t) for k in pairs(t) do t[k] = nil end end

G.ESQUEMA = 1
G.MAX_PESTANAS = 5 -- (1.6.0: eran 12 desde la 1.3.7; uno arriba y cuatro en espera. EnCurso.lua guarda las de sobra)
G.MAX_CERRADAS = 5

N.Fabrica(M.ID, { guiaFlecha = true })

---------------------------------------------------------------------------
-- Catálogo y guías registradas
---------------------------------------------------------------------------
local catalogo = {}   -- id -> ficha
local guias = {}      -- id -> { def, pasos (armados, a pedido), version }
P.catalogo, P.guias = catalogo, guias

local function lista(v)
	if type(v) == "table" then return v end
	if type(v) ~= "string" or v == "" then return nil end
	local out = {}
	for s in v:gmatch("[^,|]+") do out[#out + 1] = s end
	return #out > 0 and out or nil
end

local function conjunto(v)
	local l = lista(v)
	if not l then return nil end
	local out = {}
	for _, s in ipairs(l) do out[s] = true end
	return out
end

local FACCION = { A = "A", H = "H", Alliance = "A", Horde = "H", Alianza = "A", Horda = "H" }

local function ficha(id, campos)
	local f = catalogo[id]
	if not f then
		f = { id = id }
		catalogo[id] = f
	end
	for k, v in pairs(campos) do
		if v ~= nil then f[k] = v end
	end
	return f
end

-- Las guías que hay, sin sus pasos (el paquete Alfa_Guias, siempre cargado).
-- filas: { id, paquete, faccion, razas, clases, desde, hasta, zona, categoria, siguiente,
--          minutos, minutosCaza } (1.5.6, G4: lo que planea el generador para toda la guía)
function G.Catalogo(esquema, filas)
	if (tonumber(esquema) or 0) > G.ESQUEMA or type(filas) ~= "table" then return false end
	for _, r in ipairs(filas) do
		local id = type(r) == "table" and r[1]
		if type(id) == "string" and id ~= "" then
			ficha(id, { paquete = r[2], faccion = FACCION[r[3] or ""], razas = conjunto(r[4]), clases = conjunto(r[5]),
				desde = tonumber(r[6]), hasta = tonumber(r[7]), zona = tonumber(r[8]), categoria = r[9] or "nivel",
				siguiente = lista(r[10]), minutos = tonumber(r[11]), minutosCaza = tonumber(r[12]) })
		end
	end
	P.AvisarRegistro()
	return true
end

-- Una guía con sus pasos. def = { id, esquema, titulo?, faccion, razas, clases,
-- niveles = { desde, hasta }, zona, categoria, siguiente, pasos = texto | { paso, ... } }
function G.Registrar(def)
	if type(def) ~= "table" or type(def.id) ~= "string" or def.id == "" then return false, "id" end
	if (tonumber(def.esquema) or 1) > G.ESQUEMA then return false, "esquema" end
	if type(def.pasos) ~= "string" and type(def.pasos) ~= "table" then return false, "pasos" end
	local id = def.id
	local niveles = type(def.niveles) == "table" and def.niveles or {}
	ficha(id, { titulo = type(def.titulo) == "string" and def.titulo ~= "" and def.titulo or nil,
		faccion = FACCION[def.faccion or ""], razas = conjunto(def.razas), clases = conjunto(def.clases),
		desde = tonumber(niveles[1]), hasta = tonumber(niveles[2]), zona = tonumber(def.zona),
		categoria = def.categoria or "nivel", siguiente = lista(def.siguiente), cargada = true,
		nota = type(def.nota) == "string" and def.nota or nil, autor = def.autor, oculta = def.oculta and true or nil,
		minutos = tonumber(def.minutos), minutosCaza = tonumber(def.caza) })
	local antes = guias[id]
	guias[id] = { def = def, version = (antes and antes.version or 0) + 1 }
	-- Una pestaña abierta con esta guía toma la nueva: lo hecho va por misión y lo
	-- omitido por lo que hace cada paso (P.Clave), así que no se pierde.
	if P.EnPestana(id) then
		P.Olvidar(id)
		P.Pedir()
	end
	P.AvisarRegistro()
	return true
end

-- Una guía que ya no existe (una ruta borrada): se cierra su pestaña.
function G.Quitar(id)
	if type(id) ~= "string" then return end
	local i = P.EnPestana(id)
	if i then G.CerrarPestana(i, true) end
	guias[id], catalogo[id] = nil, nil
	P.AvisarRegistro()
end

function P.AvisarRegistro()
	if N.UnaSiNo then
		N.UnaSiNo("rutas.guia.registro", 0.2, function() N.Emitir("ALFA_GUIAS") end)
	else
		N.Emitir("ALFA_GUIAS")
	end
end

function G.Hay(id) return type(id) == "string" and catalogo[id] ~= nil end

-- 1.5.6 (G4): los segundos que el generador (tools/guias.py) planeó para cada paso de una
-- guía ya cargada, en el orden de sus pasos (viaje y caza incluidos); nil si la guía no los
-- trae (Mis rutas, oficios, el banco). Se arman la primera vez que se piden.
function G.Segundos(id)
	local g = guias[id]
	local def = g and g.def
	if not (def and type(def.segundos) == "string" and def.segundos ~= "") then return nil end
	if g.seg then return g.seg end
	local out = {}
	for n in def.segundos:gmatch("[^,]+") do out[#out + 1] = tonumber(n) or 0 end
	g.seg = out
	return out
end
function G.Ficha(id) return catalogo[id] end

-- El nombre de la guía: el suyo (texto de Alfa) o su zona y sus niveles, del juego.
-- 1.8.4 (momentos, 2): el título se arma una vez por guía. G.Actual lo pedía en CADA llamada (y G.Omitido, G.Estado... llaman a
-- G.Actual por paso: abrir tus bolsas llenas recorría 400 pasos y le preguntaba su nombre al mapa del juego 400 veces).
-- Solo se guarda si el juego dio el nombre de la zona (si no, «Tu ruta» y se vuelve a preguntar).
local titulos = {}
function G.Titulo(id)
	local f = catalogo[id]
	if not f then return nil end
	if f.titulo then return f.titulo end
	local t = titulos[id]
	if t and t.f == f then return t.texto end
	local Cl = N.Cliente
	local zona = f.zona and Cl and Cl.NombreMapa and Cl.NombreMapa(f.zona) or nil
	local sabida = type(zona) == "string" and zona ~= ""
	if not sabida then zona = L["Tu ruta"] end
	local texto = zona
	if f.desde and f.hasta then texto = format("%s · %d-%d", zona, f.desde, f.hasta) end
	if sabida or not f.zona then titulos[id] = { f = f, texto = texto } end
	return texto
end

-- ¿Le sirve esta guía a tu personaje (facción, raza, clase)?
local function jugador()
	local Cl = N.Cliente
	local j = Cl and Cl.Jugador and Cl.Jugador() or {}
	return { nivel = tonumber(j.level) or 1, raza = j.race, clase = j.class, faccion = FACCION[j.faction or ""] }
end
P.Jugador = jugador

local function teSirve(f, j)
	if f.oculta then return false end
	if f.faccion and j.faccion and f.faccion ~= j.faccion then return false end
	if f.razas and j.raza and not f.razas[j.raza] then return false end
	if f.clases and j.clase and not f.clases[j.clase] then return false end
	return true
end

-- ¿Le sirve a tu personaje (facción, raza y clase)?
function G.ParaTi(id)
	local f = catalogo[id]
	return f ~= nil and teSirve(f, jugador())
end

local function copiaFicha(f)
	local out = {}
	for k, v in pairs(f) do out[k] = v end
	out.titulo = G.Titulo(f.id)
	out.cargada = guias[f.id] ~= nil
	return out
end

-- filtro = { categoria = "nivel", paraMi = true, nivel = n }
function G.Lista(filtro)
	filtro = type(filtro) == "table" and filtro or {}
	local j = filtro.paraMi and jugador() or nil
	local out = {}
	for _, f in pairs(catalogo) do
		if (not filtro.categoria or f.categoria == filtro.categoria) and (not j or teSirve(f, j)) and (filtro.ocultas or not f.oculta) then
			out[#out + 1] = copiaFicha(f)
		end
	end
	sort(out, function(a, b)
		if (a.desde or 0) ~= (b.desde or 0) then return (a.desde or 0) < (b.desde or 0) end
		return a.id < b.id
	end)
	return out
end

-- Las que te sirven ahora: tu facción, raza y clase, y tu nivel dentro (o cerca).
function G.Sugerencias(n)
	local j = jugador()
	local out = {}
	for _, f in pairs(catalogo) do
		if f.categoria == "nivel" and teSirve(f, j) and f.desde and f.hasta then
			local lejos = 0
			if j.nivel < f.desde then lejos = f.desde - j.nivel elseif j.nivel >= f.hasta then lejos = j.nivel - f.hasta + 1 end
			if lejos <= 2 then
				local c = copiaFicha(f)
				c.lejos = lejos
				-- las de tu raza primero (las del pueblo donde empezaste)
				c.propia = f.razas and j.raza and f.razas[j.raza] or false
				out[#out + 1] = c
			end
		end
	end
	sort(out, function(a, b)
		if a.lejos ~= b.lejos then return a.lejos < b.lejos end
		if a.propia ~= b.propia then return a.propia end
		if (a.desde or 0) ~= (b.desde or 0) then return (a.desde or 0) > (b.desde or 0) end
		return a.id < b.id
	end)
	n = tonumber(n)
	if n then for i = #out, n + 1, -1 do out[i] = nil end end
	return out
end

function G.Siguientes(id)
	local f = catalogo[id]
	local out = {}
	for _, s in ipairs(f and f.siguiente or {}) do
		if catalogo[s] then out[#out + 1] = s end
	end
	return out
end

---------------------------------------------------------------------------
-- Paquetes a pedido (nunca en combate)
---------------------------------------------------------------------------
local cargando = {}
local function enCombate()
	local f = rawget(_G, "InCombatLockdown")
	return type(f) == "function" and f() and true or false
end
P.EnCombate = enCombate

-- -> true si la guía ya tiene sus pasos (o los tendrá al salir de combate: false, "combate")
function P.Cargar(id)
	if guias[id] then return true end
	local f = catalogo[id]
	local paq = f and f.paquete
	if type(paq) ~= "string" then return false, "nada" end
	if cargando[paq] == "falla" then return false, "paquete" end
	if enCombate() then
		N.FueraDeCombate("rutas.guia.paquete", function() P.Cargar(id) P.Pedir() end)
		return false, "combate"
	end
	-- 1.8.2 (1): por N.CargarPaquete, que lo mide (antes de entrar, sin la espera): las guías no se medían
	if type(N.CargarPaquete) ~= "function" then return false, "paquete" end
	if not N.CargarPaquete(paq) then cargando[paq] = "falla" return false, "paquete" end
	return guias[id] ~= nil, guias[id] == nil and "nada" or nil
end

---------------------------------------------------------------------------
-- Estado del personaje (AlfaCharDB.guia)
---------------------------------------------------------------------------
local function tabla(t, k)
	if type(t[k]) ~= "table" then t[k] = {} end
	return t[k]
end

function P.Estado()
	local db = rawget(_G, "AlfaCharDB")
	if type(db) ~= "table" then
		db = {}
		AlfaCharDB = db
	end
	local e = tabla(db, "guia")
	e.v = e.v or 1
	tabla(e, "pestanas")
	tabla(e, "cerradas")
	tabla(e, "guias")
	tabla(e, "omitidas")
	tabla(e, "fijadas")
	if type(e.activa) ~= "number" then e.activa = #e.pestanas > 0 and 1 or nil end
	if e.activa and not e.pestanas[e.activa] then e.activa = #e.pestanas > 0 and #e.pestanas or nil end
	return e
end

-- Lo de una guía: { vista, omitidos, marcas, tomadas, fin, cuenta }
function P.DeGuia(id, crear)
	local e = P.Estado()
	local g = e.guias[id]
	if not g and crear then
		g = {}
		e.guias[id] = g
	end
	if g then
		if type(g.omitidos) ~= "table" then g.omitidos = {} end
		if type(g.marcas) ~= "table" then g.marcas = {} end
	end
	return g
end

-- Migración 6 (y cada personaje la primera vez que entra): lo omitido y lo
-- fijado del motor viejo (AlfaCharDB.skippedQuests / pinnedQuests, las mismas
-- misiones en todas las guías) pasa a AlfaCharDB.guia. Se copia, no se borra.
function P.Heredar()
	local db = rawget(_G, "AlfaCharDB")
	if type(db) ~= "table" then return 0 end
	local e = P.Estado()
	if e.heredado == 1 then return 0 end
	local n = 0
	for campo, a in pairs({ skippedQuests = "omitidas", pinnedQuests = "fijadas" }) do
		local viejo = db[campo]
		if type(viejo) == "table" then
			for q, si in pairs(viejo) do
				q = tonumber(q)
				if q and si and not e[a][q] then e[a][q] = true n = n + 1 end
			end
		end
	end
	e.heredado = 1
	return n
end
if N.Migracion then N.Migracion(6, function() P.Heredar() end) end

---------------------------------------------------------------------------
-- Pestañas
---------------------------------------------------------------------------
function P.EnPestana(id)
	for i, t in ipairs(P.Estado().pestanas) do
		if t == id then return i end
	end
	return nil
end

-- 1.7.1: las pestañas que cuentan para el tope: la misión que elegiste (Seguida.lua) está de paso y no ocupa lugar.
G.SIN_CUPO = {}
function P.Ocupadas()
	local n = 0
	for _, id in ipairs(P.Estado().pestanas) do if not G.SIN_CUPO[id] then n = n + 1 end end
	return n
end

function G.Actual()
	local e = P.Estado()
	local id = e.activa and e.pestanas[e.activa]
	if not id then return nil end
	local pasos = P.Pasos(id)
	if not pasos then return nil end
	local t = P.actual
	if not (t and t.id == id and t.pasos == pasos) then
		-- (title y steps: espejo del motor viejo para lo que aún lo lee; se va en la 1.5.2)
		t = { id = id, pasos = pasos, total = #pasos, steps = pasos }
		P.actual = t
	end
	t.titulo = G.Titulo(id)
	t.title = t.titulo
	return t
end

local function cambio(id)
	P.Olvidar()
	N.Emitir("ALFA_GUIA", id)
	N.Emitir("ALFA_GUIA_PESTANAS")
	-- 1.9.1 (15): casi siempre quien oye «ALFA_GUIA» ya la hizo evaluar (P.Olvidar la dejó sin nada): otra evaluación
	-- entera, recién hecha, daba lo mismo. Solo si nadie la miró o algo cambió desde entonces.
	P.Evaluar()
end

function G.Pestanas()
	local e = P.Estado()
	local out = {}
	for i, id in ipairs(e.pestanas) do
		local g = e.guias[id]
		local h, t
		if i == e.activa then h, t = G.Avance() elseif type(g) == "table" and type(g.cuenta) == "table" then h, t = g.cuenta[1], g.cuenta[2] end
		out[i] = { id = id, titulo = G.Titulo(id) or id, hechos = h or 0, total = t or 0, activa = i == e.activa,
			guideId = id, title = G.Titulo(id) or id } -- (guideId/title: espejo)
	end
	return out, e.activa
end

-- en = el lugar donde va (de fábrica, al final; ReabrirCerrada: donde estaba)
function G.AbrirPestana(id, activar, en)
	if type(id) ~= "string" or not catalogo[id] then return nil, "nada" end
	local e = P.Estado()
	local i = P.EnPestana(id)
	if not i then
		if not G.SIN_CUPO[id] and P.Ocupadas() >= G.MAX_PESTANAS then
			-- quien lleva las pestañas (EnCurso.lua) puede hacer lugar (la más vieja sin usar)
			if not (type(G.HacerLugar) == "function" and G.HacerLugar(id) == true and P.Ocupadas() < G.MAX_PESTANAS) then
				return nil, "pestanas"
			end
		end
		if not P.guias[id] and enCombate() then
			-- su paquete se carga al terminar la pelea, y entonces se abre
			-- 1.7.9 (10): una clave por guía (con una sola, la segunda pedida en pelea borraba a la primera) y con su lugar.
			N.FueraDeCombate("rutas.guia.abrir:" .. id, function() G.AbrirPestana(id, activar, en) end)
			return nil, "combate"
		end
		local ok, motivo = P.Cargar(id)
		if not ok then return nil, motivo end
		en = tonumber(en)
		if en and en >= 1 and en <= #e.pestanas then
			table.insert(e.pestanas, en, id)
			if e.activa and e.activa >= en then e.activa = e.activa + 1 end
			i = en
		else
			e.pestanas[#e.pestanas + 1] = id
			i = #e.pestanas
		end
		for k = #e.cerradas, 1, -1 do if e.cerradas[k] == id then table.remove(e.cerradas, k) end end
		P.DeGuia(id, true).va = nil -- 1.5.9b: al abrirla, escoge otra vez por dónde te toca (AlDia.lua)
		if not e.activa then activar = true end
	end
	if activar and e.activa ~= i then
		e.activa = i
		local g = P.DeGuia(id, true)
		g.vista = nil
		g.t = time and time() or nil
		cambio(id)
	else
		N.Emitir("ALFA_GUIA_PESTANAS")
	end
	return i
end

function G.Abrir(id)
	-- los datos de Alfa (lugares, quién da cada misión) se cargan ahora, fuera de combate
	-- (1.9.1, 15: antes de abrirla: así se evalúa una vez, ya con ellos)
	local AD = rawget(_G, "AlfaDatos")
	if AD and AD.Cargar and not enCombate() then pcall(AD.Cargar) end
	local evaluada = P.ev and P.ev.gen
	local i, motivo = G.AbrirPestana(id, true)
	if i then
		local g = P.DeGuia(id, true)
		g.vista = nil
		if P.ev and P.ev.gen ~= evaluada then P.Evaluar() else P.Pedir(true) end
	elseif motivo == "combate" then
		-- 1.5.0 (serie de pruebas, escenario 4): lo que espera a la pelea es abrirla entera
		-- (con los datos de Alfa y la flecha), no solo su pestaña (la misma clave la reemplaza).
		-- (1.7.9, 10: con la clave de esta guía: otra pedida en la misma pelea también se abre)
		N.FueraDeCombate("rutas.guia.abrir:" .. id, function() G.Abrir(id) end)
	end
	return i, motivo
end

function G.ElegirPestana(i)
	local e = P.Estado()
	i = tonumber(i)
	if not (i and e.pestanas[i]) or e.activa == i then return false end
	e.activa = i
	cambio(e.pestanas[i])
	return true
end

function G.CerrarPestana(i, callado)
	local e = P.Estado()
	i = tonumber(i) or e.activa
	local id = i and e.pestanas[i]
	if not id then return false end
	local h, t = nil, nil
	if i == e.activa then h, t = G.Avance() end
	local g = e.guias[id]
	if g and h then g.cuenta = { h, t } end
	table.remove(e.pestanas, i)
	if not callado then
		table.insert(e.cerradas, 1, id)
		e.lugarCerrada = type(e.lugarCerrada) == "table" and e.lugarCerrada or {}
		e.lugarCerrada[id] = i
		for k = #e.cerradas, G.MAX_CERRADAS + 1, -1 do e.cerradas[k] = nil end
	end
	local antes = e.activa
	if #e.pestanas == 0 then e.activa = nil
	elseif e.activa and (e.activa > i or e.activa > #e.pestanas) then e.activa = e.activa - 1 end
	if antes == i or e.activa ~= antes then
		cambio(e.activa and e.pestanas[e.activa] or nil)
	else
		N.Emitir("ALFA_GUIA_PESTANAS")
	end
	return true
end

-- Mover una pestaña de lugar (la activa sigue siendo la misma guía).
function G.MoverPestana(desde, hasta)
	local e = P.Estado()
	desde, hasta = tonumber(desde), tonumber(hasta)
	local n = #e.pestanas
	if not (desde and hasta and e.pestanas[desde]) or desde == hasta then return false end
	hasta = math.max(1, math.min(n, hasta))
	local activa = e.activa and e.pestanas[e.activa]
	local id = table.remove(e.pestanas, desde)
	table.insert(e.pestanas, hasta, id)
	if activa then e.activa = P.EnPestana(activa) end
	N.Emitir("ALFA_GUIA_PESTANAS")
	return true
end

-- Las misiones que toca una guía (solo si sus pasos ya están cargados; no carga nada).
function G.Misiones(id)
	local g = P.guias[id]
	if not g then return {} end
	local pasos = P.Pasos(id) or {}
	local out, visto = {}, {}
	for _, paso in ipairs(pasos) do
		for _, o in ipairs(paso.objetivos) do
			local q = o.mision
			if q and not visto[q] then visto[q] = true out[#out + 1] = q end
		end
	end
	return out
end

-- hechos, total de una guía aunque no esté abierta (lo último que se contó; nil si nunca se abrió)
function G.Progreso(id)
	local a = G.Actual()
	if a and a.id == id then return G.Avance() end
	local g = P.Estado().guias[id]
	if type(g) == "table" and type(g.cuenta) == "table" then return g.cuenta[1], g.cuenta[2] end
	return nil
end

function G.Cerradas()
	local out = {}
	for _, id in ipairs(P.Estado().cerradas) do if catalogo[id] then out[#out + 1] = id end end
	return out
end

-- 1.7.9 (9): en = el lugar donde va, si quien la cerró lo sabe mejor (EnCurso.lua: varias cerradas juntas)
function G.ReabrirCerrada(id, en)
	local e = P.Estado()
	id = id or G.Cerradas()[1]
	if type(id) ~= "string" then return nil end
	local lugar = tonumber(en) or (type(e.lugarCerrada) == "table" and e.lugarCerrada[id] or nil)
	local i, motivo = G.AbrirPestana(id, true, lugar)
	if i and type(e.lugarCerrada) == "table" then e.lugarCerrada[id] = nil end
	return i, motivo
end

---------------------------------------------------------------------------
-- Moverse por los pasos
---------------------------------------------------------------------------
function G.Indice()
	local a = G.Actual()
	if not a then return nil end
	local g = P.DeGuia(a.id)
	local total = tonumber(a.total) or 0
	local v = g and tonumber(g.vista)
	if v and v >= 1 and v <= total then return v end
	return (P.Vivo()) -- (sin paso vivo ni otro que mirar: nil, como «sin paso»)
end

function G.Total()
	local a = G.Actual()
	return a and tonumber(a.total) or 0
end

-- Mirar el paso i (sin cambiar nada; al cambiar el paso vivo, la vista vuelve a él).
function G.Ir(i)
	local a = G.Actual()
	i = tonumber(i)
	if not (a and i and i >= 1 and i <= a.total) then return false end
	local g = P.DeGuia(a.id, true)
	local vivo = P.Vivo()
	g.vista = (i ~= vivo) and i or nil
	N.Emitir("ALFA_GUIA_VISTA", i)
	return true
end

local function mover(d)
	local a = G.Actual()
	local i = G.Indice()
	if not (a and i) then return false end
	local k = i + d
	while k >= 1 and k <= a.total do
		if P.Estado_(k) ~= "na" then return G.Ir(k) end
		k = k + d
	end
	return false
end
function G.Siguiente() return mover(1) end
function G.Anterior() return mover(-1) end

local function guiaYPaso(i)
	local a = G.Actual()
	if not a then return nil end
	i = tonumber(i) or P.Vivo()
	if not (i and a.pasos[i]) then return nil end
	return a, i, a.pasos[i]
end

-- Omitir un paso (de fábrica, el vivo). -> el paso omitido
function G.Omitir(i)
	local a, k, paso = guiaYPaso(i)
	if not a then return nil end
	P.DeGuia(a.id, true).omitidos[paso.clave] = true
	P.Olvidar()
	N.Emitir("ALFA_GUIA_OMITIDO", k)
	P.Pedir(true)
	return k
end

function G.Desomitir(i)
	local a, k, paso = guiaYPaso(i)
	if not a then return false end
	local g = P.DeGuia(a.id, true)
	local habia = g.omitidos[paso.clave] ~= nil
	g.omitidos[paso.clave] = nil
	-- y sus metas omitidas
	for j = 1, #paso.objetivos do g.omitidos[paso.clave .. "#" .. j] = nil end
	P.Olvidar()
	P.Pedir(true)
	return habia
end

function G.Omitido(i)
	local a, _, paso = guiaYPaso(i)
	if not a then return false end
	local g = P.DeGuia(a.id)
	return g ~= nil and g.omitidos[paso.clave] == true
end

-- Todo lo que falta antes del paso i queda omitido. -> cuántos
function G.SaltarHasta(i)
	local a = G.Actual()
	i = tonumber(i)
	if not (a and i) then return 0 end
	P.Evaluar()
	local g = P.DeGuia(a.id, true)
	local n = 0
	for k = 1, math.min(i - 1, a.total) do
		if P.Estado_(k) == "pendiente" or P.Estado_(k) == "vivo" then
			g.omitidos[a.pasos[k].clave] = true
			n = n + 1
		end
	end
	if n > 0 then
		P.Olvidar()
		N.Emitir("ALFA_GUIA_OMITIDO", i)
		P.Pedir(true)
	end
	return n
end

-- Empezar la guía de cero (lo hecho en el juego sigue hecho: se olvida lo omitido y lo marcado).
function G.Reiniciar(id)
	local a = G.Actual()
	id = id or (a and a.id)
	if type(id) ~= "string" then return false end
	P.Estado().guias[id] = nil
	P.Olvidar(id)
	P.Pedir(true)
	return true
end

function G.OmitirMision(q, si)
	q = tonumber(q)
	if not q then return false end
	local e = P.Estado()
	local antes = e.omitidas[q] == true
	e.omitidas[q] = (si ~= false) or nil
	if antes ~= (e.omitidas[q] == true) then
		P.Olvidar()
		N.Emitir("ALFA_GUIA_OMITIDO", nil, q)
		P.Pedir(true)
	end
	return true
end
function G.MisionOmitida(q) return P.Estado().omitidas[tonumber(q) or 0] == true end

function G.Fijar(q, si)
	q = tonumber(q)
	if not q then return false end
	P.Estado().fijadas[q] = (si ~= false) or nil
	N.Emitir("ALFA_GUIA_AVANCE")
	return true
end
function G.Fijada(q) return P.Estado().fijadas[tonumber(q) or 0] == true end
function G.Fijadas()
	local out = {}
	for q in pairs(P.Estado().fijadas) do out[#out + 1] = q end
	sort(out)
	return out
end

local function meta(i, j)
	local a, k, paso = guiaYPaso(i)
	j = tonumber(j)
	if not (a and j and paso.objetivos[j]) then return nil end
	return a, k, paso, j
end

-- Marcar (o desmarcar) una meta a mano.
function G.MarcarMeta(i, j, si)
	local a, _, paso, jj = meta(i, j)
	if not a then return false end
	local g = P.DeGuia(a.id, true)
	local clave = paso.clave .. "#" .. jj
	if si == nil then si = not g.marcas[clave] end
	g.marcas[clave] = si and true or nil
	P.Olvidar()
	P.Pedir(true)
	return true
end
function G.MetaMarcada(i, j)
	local a, _, paso, jj = meta(i, j)
	local g = a and P.DeGuia(a.id)
	return g ~= nil and g.marcas[paso.clave .. "#" .. jj] == true
end

function G.MetaHecha(i, j)
	local v = G.Vista(i)
	local m = v and v.objetivos[tonumber(j) or 0]
	return m ~= nil and m.hecho == true
end

function G.OmitirMeta(i, j)
	local a, _, paso, jj = meta(i, j)
	if not a then return false end
	P.DeGuia(a.id, true).omitidos[paso.clave .. "#" .. jj] = true
	P.Olvidar()
	P.Pedir(true)
	return true
end

-- Lo de adentro anota una meta como lograda (llegaste, volaste, entrenaste).
function P.Lograr(id, paso, j)
	local g = P.DeGuia(id, true)
	local clave = paso.clave .. "#" .. j
	if g.marcas[clave] then return false end
	g.marcas[clave] = true
	P.Olvidar()
	P.Pedir()
	return true
end

-- ¿Ya terminó esta guía? (todo hecho u omitido)
function G.Terminada(id)
	local a = G.Actual()
	if a and (id == nil or id == a.id) then
		local h, t = G.Avance()
		return t > 0 and P.Vivo() == nil
	end
	local g = P.DeGuia(id)
	return g ~= nil and g.fin == true
end

-- ¿La toma o la entrega tu guía de aquí en adelante (o la fijaste)?
function G.QuiereMision(q, verbo)
	q = tonumber(q)
	if not q or G.MisionOmitida(q) then return false end
	if verbo == nil and G.Fijada(q) then return true end
	local a = G.Actual()
	if not a then return false end
	local idx = P.IndiceMisiones(a)
	local desde = P.Vivo() or (a.total + 1)
	-- 1.5.9b: una guía de nivel sigue al jugador (AlDia.lua): su orden no es el de la lista
	if M.AlDia and M.AlDia.DeNivel(a.id) and M.AlDia.Sigue(P.DeGuia(a.id)) then desde = 1 end
	for _, r in ipairs(idx[q] or {}) do
		local i, tipo = r[1], r[2]
		if i >= desde and (verbo == nil or verbo == tipo) then
			local est = P.Estado_(i)
			if est ~= "hecho" and est ~= "omitido" and est ~= "na" then return true end
		end
	end
	return false
end

-- Mantener abierta la ventana de misión o de charla mientras otro módulo la usa
-- (Comodidades: aceptar, entregar, elegir el diálogo). El motor propio no cierra
-- ventanas del juego; quien sí lo haga pregunta G.Mantenido() antes.
local mantener = {}
function G.Mantener(clave, si)
	if type(clave) ~= "string" then return end
	mantener[clave] = (si ~= false) or nil
end
function G.Mantenido() return next(mantener) ~= nil end

---------------------------------------------------------------------------
-- Al entrar
---------------------------------------------------------------------------
-- Al entrar (lo decidió el coordinador: es el precio de tener la guía lista, como la 1.4.6):
-- el paquete de la guía a los 3 s de entrar y los datos de Alfa a los 5 s, fuera de combate.
G.ENTRAR_S = 1 -- s después de conectar: alEntrar
G.ELEGIR_S = 2 -- s después de alEntrar: la guía elegida (su paquete), a los 3 s de entrar
-- Abre la guía que te sirve ahora si no tienes ninguna (behavior.autoSelectGuide).
-- -> id | nil, motivo ("apagado", "abierta", "ninguna", o el de G.Abrir)
G.DATOS_S = 2 -- s después de abrir la guía al entrar: los datos de Alfa, a los 5 s de entrar
G.DATOS_ESPERA, G.DATOS_INTENTOS = 3, 20 -- 1.5.6 (R4): con algo animándose, otra vez en 3 s (hasta 60 s; 1.9.1: eran 2)
-- enEntrada: al entrar, primero solo el paquete de la guía; los datos de Alfa, G.DATOS_S
-- segundos después y fuera de combate (con ALFA_DATOS_LISTOS la flecha va a su paso).
function G.ElegirPorTi(enEntrada)
	if N.Ajuste and N.Ajuste("behavior.autoSelectGuide") == false then return nil, "apagado" end
	if #P.Estado().pestanas > 0 or G.Actual() then return nil, "abierta" end
	local s = G.Sugerencias(1)[1]
	if not s then return nil, "ninguna" end
	if enEntrada then
		-- 1.5.6 (integración): quien escucha ALFA_GUIA sabe que esta guía la abrió Alfa al
		-- entrar, no el jugador (AlDia.lua no rompe el silencio de la entrada).
		P.porEntrada = true
		local ok, i, motivo = pcall(G.AbrirPestana, s.id, true)
		P.porEntrada = nil
		if not ok then error(i, 0) end
		if not i and motivo ~= "combate" then return nil, motivo end
		P.Pedir(true)
		-- 1.5.6 (R4, integración): cargar los datos de Alfa es un saltito (~20 ms en un cuadro);
		-- encima de la intro del lobo o de un anuncio se nota mucho más: espera a que no se
		-- anime nada (cada G.DATOS_ESPERA s, hasta G.DATOS_INTENTOS veces; luego carga igual).
		local intentos = 0
		local function datos()
			N.FueraDeCombate("rutas.guia.datos", function()
				local AD = rawget(_G, "AlfaDatos")
				if not (type(AD) == "table" and AD.Cargar and not (AD.Listo and AD.Listo())) then return end
				if N.HayAnimacion and N.HayAnimacion() and intentos < G.DATOS_INTENTOS then
					intentos = intentos + 1
					N.Despues(G.DATOS_ESPERA, datos)
					return
				end
				pcall(AD.Cargar, true)
			end)
		end
		N.Despues(G.DATOS_S, datos)
		return s.id, motivo
	end
	local i, motivo = G.Abrir(s.id)
	if not i and motivo ~= "combate" then return nil, motivo end
	return s.id, motivo
end

local function alEntrar()
	P.Heredar()
	local e = P.Estado()
	-- pestañas de guías que ya no existen (una ruta borrada, un paquete que ya no viene)
	for i = #e.pestanas, 1, -1 do
		local id = e.pestanas[i]
		if type(id) ~= "string" or not catalogo[id] then table.remove(e.pestanas, i) end
	end
	if e.activa and not e.pestanas[e.activa] then e.activa = #e.pestanas > 0 and 1 or nil end
	-- 1.5.0 (paridad con la 1.4.6: un orco de nivel 23 entraba sin guía ni flecha y Hoy
	-- decía «Tu guía —»): sin ninguna abierta, la que te sugiere Alfa para tu facción,
	-- raza y nivel (G.Sugerencias), salvo «Elegir una guía por mí» apagado. La flecha va
	-- a su primer paso con la ruta desde donde estás (el camino hasta donde empieza).
	-- Nada pesado al entrar: la guía (su paquete y los datos de Alfa, G.Abrir) se abre un
	-- momento después (ELEGIR_S), siempre fuera de combate; nunca en el cuadro de la entrada.
	-- (El banco hace lo mismo que el juego; una escena que necesita entrar sin guía lo
	-- dice arriba con BANCO_ELEGIR_GUIA = false y por qué.)
	local sinGuia = rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_ELEGIR_GUIA") == false
	if #e.pestanas == 0 and not G.Actual() and not sinGuia then
		N.Despues(G.ELEGIR_S, function()
			N.FueraDeCombate("rutas.guia.elegir", function()
				if #P.Estado().pestanas == 0 and not G.Actual() then G.ElegirPorTi(true) end
			end)
		end)
	end
	local a = G.Actual()
	if a then
		-- 1.5.6 (integración): la guía que vuelve al entrar (P.porEntrada, ver ElegirPorTi).
		P.porEntrada = true
		N.Emitir("ALFA_GUIA", a.id)
		P.porEntrada = nil
	end
	N.Emitir("ALFA_GUIA_PESTANAS")
	P.Pedir(true)
end
P.AlEntrar = alEntrar
if N.AlConectar then N.AlConectar(function() N.Despues(G.ENTRAR_S, alEntrar) end) end
