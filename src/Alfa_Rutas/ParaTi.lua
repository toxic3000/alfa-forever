-- Alfa - Rutas: «Para ti», una sola cuenta (1.8.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 17/12: una pestaña que te dice qué hacer ahora (subir de nivel, un objeto que te sirve, una cadena que
-- lleva a algo, una mazmorra o oro), con todo lo que hace falta para decidir en el mismo renglón, y «Ir». Y la regla
-- de la 1.8.1: «que no se repita data ni se duplique información en varias pestañas». Por eso esto es la ÚNICA
-- cuenta de «lo que puedes hacer ahora»: la pestaña «Para ti» (VistaParaTi.lua) y «Misiones para ti» de Llévame a…
-- (CercaMisiones.lua) la leen; ninguna calcula la suya.
--
-- Cómo se calcula (una vez, en el fondo, con Tareas.lua: cede por misión, nunca en pelea ni dentro de un pcall):
--   1. el índice de Rutas (Indice.lua, I.Pedir) da tus misiones posibles (facción, raza, clase);
--   2. de cada una que no hiciste ni llevas en tu registro: si la puedes tomar ya o qué le falta (Disponible.lua,
--      D.Faltan, la misma cuenta de «Llegar a X»), de quién la da más cerca (I.Puntos; si le faltan previas, quien da
--      la primera), los minutos en línea recta (I.Viaje), la experiencia (I.XPPara), el dinero (I.Oro) y su premio
--      juzgado para ti (N.Equipo con el catálogo de Alfa: «≈» mientras el juego no trae el objeto; una bolsa cuenta si
--      es más grande que tu bolsa más chica);
--   3. los filtros: «Subir de nivel» (las que puedes tomar o con pocas previas, por experiencia por minuto),
--      «Objetos para ti» (lo que te sirve hasta tu nivel + Pt.ALCANCE, cadenas incluidas: AlfaRuta.CadenaDeObjeto) y
--      «Cadenas» (las que acaban en un premio, Cadena.De). De lo que se va a ver: el peligro (I.Objetivo, I.Mazmorra,
--      AlfaRuta.Riesgo) y los minutos por el camino de verdad de las primeras Pt.AFINAR (N.Viaje.Estimar).
--   «Mazmorras y oro» no se calcula aquí: se leen la mazmorra de tu nivel (AlfaMazmorras) y la vuelta de oro que ya
--   piensa «¿Qué quieres hacer?» (AlfaRuta.Hacer.Oro), al pintar.
--
-- Cuándo: solo si alguien la mira (la pestaña a la vista o «Misiones para ti» abierta: Pt.Pedir) y lo calculado
-- vale hasta que subes de nivel, tomas, entregas o quitas una misión, o cambias de zona. Mientras se vuelve a
-- calcular se enseña lo de antes; lo que ya llevas en tu registro nunca sale (se quita al leer, no al calcular).
--
--   Pt.Pedir()                         la calcula si hace falta (sin pelea; con pelea, al terminar si la seguían viendo)
--   Pt.Estado() -> "listo" | "armando" | "combate" | "datos" | "lugar" | "nada"
--   Pt.Lista(filtro) -> filas, estado   filtro: "nivel" | "objetos" | "cadenas" | "oro"
--   Pt.Cuentas() -> { nivel, objetos, cadenas, oro }
--   Pt.Candidatos() -> { cand, ... } | nil, estado      todas las que puedes hacer (lo lee CercaMisiones)
--       cand = { qid, nivel, min, que = "ya" | "faltan" | "nivel", previas, gris, punto = { map, x, y, f, id, name },
--                seg, xp, oro, premio }
--   fila = { clave, tipo = "mision" | "cadena" | "mazmorra" | "oro", qid, irA, key, minutos, n (de la cadena), titulo?,
--            mapa, lo, hi, bando = "A" | "H" | "disputada" | "santuario" | nil, seg, xp, oro, cifra, recoger,
--            premio = { id, pct, vacia, casillas, aprox }, peligro = { elite, grupo, alto } }
--   Pt.Ir(fila) -> bool                 cambia lo que sigues: una misión o una cadena, su plan «Llegar a X»
--       (AlfaRuta.Desbloquear); la mazmorra, «Prepárame» (AlfaMazmorras.Preparar); el oro, la vuelta de 30 min
--       (AlfaRuta.Hacer.Rato). El recuadro y la flecha cambian juntos; al acabar vuelves a lo de antes.
--   1.8.2 (7): «Su hora» (N.SuHora, Alfa_Nucleo/SuHora.lua) es lo que de verdad te funciona. Cada renglón de una
--       actividad que ya mediste lleva fila.suHora = { act, xpHora, oroHora } (misión y cadena: «misiones»; mazmorra;
--       oro: «caza»). Si en mazmorras haces Pt.VECES veces o más la experiencia de tus misiones, la mazmorra de tu
--       nivel va arriba de «Subir de nivel» con fila.veces (y sale de «Mazmorras y oro»: nada repetido); «Mazmorras y
--       oro» se ordena por el oro por hora que mediste. Sin nada medido todo sigue igual que en la 1.8.1.
--   1.8.2 (8): lo que dijiste que no al quitar un plan (M.Rechazos.Ofrece) no sale: misión y cadena son «mision»,
--       la mazmorra «mazmorra» y el oro «hacer».
--   1.8.2 (10): Pt.PideGrupo(fila) -> bool (de élite o de grupo) y Pt.PedirGrupo(fila): «Busco grupo para [misión] en
--       [zona]» en tu caja del chat (AlfaRuta.PedirGrupo / N.PedirGrupo; nunca se manda solo).
--   1.9.3: cuánto peligro quieres (por personaje): Pt.Modo() -> "tranquilo" | "equilibrado" | "arriesgado";
--       Pt.PonerModo(m). Cambia «Subir de nivel» y la tanda (Tanda.lua). Equilibrado: como siempre. Tranquilo: hasta tu
--       nivel + 1, sin élites ni grupo, nada en tierra del otro bando, y lo de zona disputada al final (desde el 25-30
--       casi todas lo son: sin ellas la lista se quedaba vacía). Arriesgado: primero lo de más nivel que el tuyo, y lo
--       de élite o de grupo en su lugar, no al final.
--   1.9.4 (2): la experiencia de una candidata es la completa (M.Rinde.Completa: entregarla y lo que matas para hacerla;
--       cand.entregar y cand.enemigos, por separado). En grupo cambia, así que entrar o salir de uno la vuelve a calcular.
--   1.9.4 (6): fila.caidas = "mision" | "lugar": ya caíste seguido haciéndola, o donde se hace (Muertes.lua, Mu.Evitar):
--       va al final hasta que subas de nivel o vayas en grupo.
--   Pt.Medidas() -> { calculos, pedidos, lecturas }     Pt.Olvidar() (el banco)
--   aviso interno M.Avisar("PARATI"): hay algo nuevo que pintar.

local ADDON, M = ...
local L, N = M.L, M.N
local Pt = {}
M.ParaTi = Pt

local type, ipairs, pairs, tonumber, pcall, rawget, select = type, ipairs, pairs, tonumber, pcall, rawget, select
local floor, max, min, sort, format = math.floor, math.max, math.min, table.sort, string.format

Pt.ALCANCE = 3          -- niveles arriba del tuyo que aún están a tu alcance (objetos y cadenas)
Pt.PREVIAS_NIVEL = 2    -- previas que se aceptan en «Subir de nivel»
Pt.PREVIAS_CADENA = 10  -- y en lo demás (una cadena larga que acaba en algo bueno)
Pt.TOPE = 8             -- renglones por filtro
Pt.MIRAR = 16           -- las mejores de cada filtro a las que se les mira el peligro (de ahí salen las Pt.TOPE)
Pt.AFINAR = 5           -- las primeras de cada filtro miden el camino de verdad
Pt.CADENAS = 30         -- misiones que abren otras a las que se les mira la cadena completa
Pt.ALTO = 3             -- «nivel alto (+N)» desde tantos niveles arriba del tuyo
Pt.ROJA = 4             -- una misión más alta que tu nivel + esto no sale (en rojo: casi imposible a solas)
Pt.FINAL = 6            -- ni una cadena que acaba más arriba que tu nivel + esto (subes mientras la haces, no tanto)
Pt.RECTA = 240          -- segundos: más cerca que esto, la línea recta basta
Pt.VECES = 2            -- 1.8.2 (7): la mazmorra sube a «Subir de nivel» si ahí haces tantas veces la experiencia

Pt.MODOS = { "tranquilo", "equilibrado", "arriesgado" } -- 1.9.3: cuánto peligro
Pt.TECHO = { tranquilo = 1, equilibrado = Pt.ROJA, arriesgado = Pt.ROJA } -- niveles arriba del tuyo de una misión
Pt.DISPUTADA = 0.5      -- tranquilo: una de zona disputada vale la mitad al ordenar
Pt.RETO = 1.5           -- arriesgado: una de más nivel que el tuyo + 1 vale esto al ordenar

local I, T = M.Indice, M.Tareas
local NADA = {}

local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function ahora() return GetTime and GetTime() or 0 end
local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end

---------------------------------------------------------------------------
-- Memoria: lo calculado vale hasta que cambie lo que cambia la respuesta
---------------------------------------------------------------------------
local gen = 0         -- sube con cada cosa que cambia la respuesta
local res = nil       -- { gen, cands, porId, filtros = { nivel, objetos, cadenas }, nivel, faccion }
local estado = "nada" -- lo que pasa ahora (sin res, o mientras se rehace)
local pidiendo = false
local vistoEn = -1e9  -- la última vez que alguien la pidió (para seguir tras la pelea)
local medidas = { calculos = 0, pedidos = 0, lecturas = 0 }

function Pt.Medidas() return { calculos = medidas.calculos, pedidos = medidas.pedidos, lecturas = medidas.lecturas } end

local function avisar() M.Avisar("PARATI") end

local function caduco() return not res or res.gen ~= gen end

local function cambio()
	gen = gen + 1
	if estado == "listo" then estado = "nada" end -- (lo de antes se sigue enseñando, pero ya no está al día)
	-- (si alguien la está mirando, se rehace sola; si no, cuando la vuelva a ver)
	if ahora() - vistoEn < 2 then N.Despues(0.5, function() Pt.Pedir(true) end) end
	avisar()
end
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }) do
	N.Evento(ev, cambio)
end
N.Escuchar("ALFA_DATOS_LISTOS", cambio)
do -- 1.9.4 (2)
	local en
	N.Evento("GROUP_ROSTER_UPDATE", function()
		local Ri = M.Rinde
		local si = Ri and Ri.EnGrupo() or false
		if en == nil then en = res and res.grupo or false end
		if si ~= en then en = si cambio() end
	end)
end

-- 1.9.3: cuánto peligro quieres (de fábrica, equilibrado: no se guarda)
function Pt.Modo()
	local m = M.Personaje().paratiPeligro
	return Pt.TECHO[m] and m or "equilibrado"
end
function Pt.PonerModo(m)
	if not Pt.TECHO[m] or m == Pt.Modo() then return false end
	M.Personaje().paratiPeligro = m ~= "equilibrado" and m or nil
	cambio()
	M.AlDia.AlCambiarPeligro() -- (1.9.9, 8: tu guía también)
	return true
end
-- 1.9.9 (8): en Tranquilo no había nada: lo que se enseña es lo menos peligroso.
function Pt.MenosMalo() return res and res.menosMalo and Pt.Modo() == "tranquilo" or false end
-- De qué cuenta es lo que se lee ahora (Tanda.lua: la suya vale mientras no cambie).
function Pt.Cuenta() return res and res.gen or nil end

function Pt.Olvidar()
	gen, res, estado, pidiendo, vistoEn = gen + 1, nil, "nada", false, -1e9
	medidas = { calculos = 0, pedidos = 0, lecturas = 0 }
	if T.Cancelar then T.Cancelar("parati") end
end

function Pt.Estado()
	if res and not caduco() then return "listo" end
	return estado
end

---------------------------------------------------------------------------
-- El premio que te sirve
---------------------------------------------------------------------------

-- Tu bolsa más chica (las especiales no cuentan: no se cambian por otra) | nil. Una ranura sin bolsa es 0.
local function bolsaMasChica()
	local C = rawget(_G, "C_Container")
	if not (type(C) == "table" and C.GetContainerNumSlots) then return nil end
	local chica
	for b = 1, 4 do
		local ok, n = pcall(C.GetContainerNumSlots, b)
		n = ok and N.LeerNumero(n, 0) or 0
		local especial = false
		if n > 0 and C.GetContainerNumFreeSlots then
			local ok2, _, familia = pcall(C.GetContainerNumFreeSlots, b)
			especial = ok2 and (N.LeerNumero(familia, 0) or 0) ~= 0
		end
		if not especial and (not chica or n < chica) then chica = n end
	end
	return chica
end
Pt.BolsaMasChica = bolsaMasChica

local function equipo()
	local E = N.Equipo
	if type(E) ~= "table" or type(E.Comparar) ~= "function" then return nil end
	if E.Activo and not E.Activo() then return nil end
	return E
end

local SOLO_CATALOGO = { catalogo = "solo" }

-- Un objeto juzgado con el catálogo de Alfa (sin pedirle nada al servidor): { id, pct, vacia, casillas, aprox, delta } | nil
local function juzgar(id, chica, E)
	local D = AD()
	if not D then return nil end
	local bo = D.Bolsa and D.Bolsa(id)
	if bo then
		local cas = tonumber(bo.casillas) or 0
		if cas > 0 and chica and cas > chica then return { id = id, casillas = cas, delta = cas - chica } end
		return nil
	end
	if not (E and D.Objeto and D.ObjetosListos and D.ObjetosListos()) then return nil end
	-- 1.9.9: la única cuenta (N.Equipo.QueMejora); antes «Para ti» comparaba un arma de dos manos solo con la de una mano.
	-- nil: no se equipa, es de otra clase o armadura, no la sabe usar, ya la lleva o no es mejor.
	local ok, r = N.Intentar("rutas.parati.juzgar", E.QueMejora, id, SOLO_CATALOGO)
	if not (ok and r and r.gana) or (r.puntos or 0) <= 0 then return nil end
	return { id = id, aprox = true, inv = r.inv, delta = r.delta, vacia = not r.pct or nil, pct = r.pct }
end

-- 1.9.8 (7): ¿te serviría? -> true | false | nil (no se puede juzgar: no es equipo ni bolsa, o falta el catálogo)
function Pt.Sirve(id)
	id = tonumber(id)
	local D = AD()
	if not (id and D) then return nil end
	local chica, E = bolsaMasChica(), equipo()
	if D.Bolsa and D.Bolsa(id) then
		if not chica then return nil end
		return juzgar(id, chica, E) ~= nil
	end
	if not (E and E.DeCatalogo and E.DeCatalogo(id)) then return nil end
	return juzgar(id, chica, E) ~= nil
end

-- El mejor premio que te sirve de una misión (fijo o a elegir) | nil. gris: solo bolsas (lo demás ya te queda chico).
local function premioDe(e, chica, E, gris)
	if not (e.rew or e.cho) then return nil end
	local mejor
	for k = 1, 2 do
		local l = k == 1 and e.rew or e.cho -- (sin tablas de paso: esto corre por cada misión)
		for _, id in ipairs(l or NADA) do
			id = tonumber(id)
			local j = id and juzgar(id, chica, not gris and E or nil)
			if j and (not mejor or (j.delta or 0) > (mejor.delta or 0)) then mejor = j end
		end
	end
	return mejor
end

-- Lo que dice el juego cuando ya trae el objeto (N.Equipo.Comparar, exacto): quita el «≈» o el premio que no sirve.
-- -> premio (exacto o el de antes) | false (el juego dice que no sirve)
local function exacto(pr, E)
	if not (pr and pr.id and not pr.casillas and E) then return pr end
	local ok, r = N.Intentar("rutas.parati.comparar", E.QueMejora, pr.id)
	if not (ok and type(r) == "table") or r.incompleto then return pr end -- (el juego aún no lo trae: queda «≈»; ya se pidió)
	if not r.gana then return false end
	return { id = pr.id, inv = pr.inv, delta = r.delta, pct = r.pct, vacia = r.vacia or nil }
end

---------------------------------------------------------------------------
-- Dónde, cuánto y qué tan peligroso
---------------------------------------------------------------------------

-- Quién da la misión (o la primera previa que te falta), el más cercano: punto | nil
local function inicioDe(e, que, d, desde, p)
	local m = e
	if que == "faltan" and d and d.previas and d.previas[1] then m = { id = d.previas[1] } end
	local ok, dador = N.Intentar("rutas.parati.puntos", I.Puntos, m, desde, p)
	return ok and dador or nil
end

-- Los minutos por el camino de verdad (como Hacer.lua: lo cercano en recta).
local function medir(a, b, ceder)
	local s = I.Viaje(a, b)
	if s > Pt.RECTA and s < I.LEJOS then
		local V = N.Viaje
		if V and type(V.Estimar) == "function" then
			local ok, t = N.Intentar("rutas.parati.estimar", V.Estimar, a, b)
			if ok and type(t) == "number" and t > 0 then s = t end
			ceder()
		end
	end
	return s
end

-- De quién es la zona: "A" | "H" | "disputada" | "santuario" | nil (sin saberlo).
-- AlfaDatos.DuenoZona (1.8.1, del juego instalado: AreaTable); sin eso, AlfaDatos.BandoZona, las de Alfa (Zonas.lua)
-- y, en una zona de afuera con niveles que ningún bando tiene, disputada (como en el clásico).
function Pt.Bando(mapa)
	mapa = tonumber(mapa)
	if not mapa then return nil end
	local D = AD()
	local b = D and D.DuenoZona and D.DuenoZona(mapa) or nil
	if b == nil and D and D.BandoZona then b = D.BandoZona(mapa) end
	if type(b) == "string" then
		local s = b:lower()
		if s == "a" or s == "alliance" or s == "alianza" then return "A" end
		if s == "h" or s == "horde" or s == "horda" then return "H" end
		if s == "s" or s == "sanctuary" or s:find("^santuario") then return "santuario" end
		if s == "c" or s == "d" or s == "contested" or s:find("^disputad") then return "disputada" end
	end
	local Z = N.Zonas
	local dueno = Z and Z.DUENO_ALFA and Z.DUENO_ALFA[mapa]
	if dueno == "sanctuary" then return "santuario" end
	if dueno == "contested" then return "disputada" end
	if b == nil and N.NivelesZona and N.NivelesZona(mapa) then return "disputada" end
	return nil
end

-- El peligro de una misión: { elite, grupo, alto = N } | nil, el lugar donde se hace (si se sabe)
local function peligroDe(e, punto, desde, nivel, ceder)
	local pe, donde = {}, nil
	if I.Mazmorra(e.id) then pe.grupo = true
	else
		local lugar, grupo, dentro = I.Objetivo(e, desde, ceder)
		donde = type(lugar) == "table" and lugar.map and lugar or nil -- (1.9.4: el punto, no solo su mapa)
		if grupo then pe.elite = true end
		-- (lo que pide está dentro de una instancia que no es mazmorra: un campo de batalla, con otros)
		if dentro then pe.grupo = true end
	end
	local lo = punto and N.NivelesZona and N.NivelesZona(punto.map) or nil
	local alto = max((e.lvl or 0) - nivel, 0)
	local R = rawget(_G, "AlfaRuta")
	if punto and type(R) == "table" and type(R.Riesgo) == "function" then
		local ok, r = N.Intentar("rutas.parati.riesgo", R.Riesgo, { { mapa = punto.map, x = punto.x, y = punto.y, npc = punto.kind == "npc" and punto.id or nil } }, { nivel = nivel })
		if ok and type(r) == "table" and r.razon == "nivel" and lo then alto = max(alto, lo - nivel) end
	end
	if alto >= Pt.ALTO then pe.alto = alto end
	if not (pe.elite or pe.grupo or pe.alto) then return nil, donde end
	return pe, donde
end

---------------------------------------------------------------------------
-- La cuenta (en el fondo)
---------------------------------------------------------------------------

local function porXP(c) return (c.xp or 0) / ((c.seg + (c.esf or 60) * (1 + (c.previas or 0))) / 60) end

-- 1.9.3: ¿esa zona es del otro bando? (faccion: la del juego, "Alliance" | "Horde")
local function ajena(bando, faccion)
	return bando == "A" and faccion == "Horde" or bando == "H" and faccion == "Alliance"
end
-- ¿Entra con el peligro que elegiste? Lo que se sabe sin abrir la misión: su nivel y la tierra de quien la da.
function Pt.Cabe(c, nivel, modo, faccion)
	if (c.nivel or 0) > nivel + Pt.TECHO[modo] then return false end
	return modo ~= "tranquilo" or not ajena(Pt.Bando(c.punto and c.punto.map), faccion)
end
-- 1.9.9 (7): lo que esa zona te rinde a ti contra tu promedio (N.SuHora.Rinde: con 45 min en dos días; de 0.75 a 1.25; 1 sin eso).
-- Solo pesa entre lo que hay por hacer: una zona ya hecha no tiene candidatas, y no se propone por haber rendido.
function Pt.PorZona(mapa)
	local r = mapa and N.SuHora.Rinde(mapa)
	return r and r.factor or 1
end
-- -> «En Marjal haces unos 18,000…; en Arathi, unos 7,000», ¿más que tu promedio? | nil (sin muestra, o si es como las demás)
function Pt.TextoZona(mapa)
	local r = mapa and N.SuHora.Rinde(mapa)
	local a, b = r and M.Zona(mapa), r and r.otra.mapa and M.Zona(r.otra.mapa)
	if not (a and b) or (r.factor > 0.9 and r.factor < 1.1) then return nil end
	local function unos(n) return M.Miles(floor(n / 100 + 0.5) * 100) end
	return format(L["En %s haces unos %s XP por hora; en %s, unos %s (sin contar el descanso)."], a, unos(r.porHora), b, unos(r.otra.porHora)), r.factor > 1
end
-- Lo que vale al ordenar: la experiencia por minuto, según el peligro que elegiste y lo que te rinde esa zona.
function Pt.Peso(c, nivel, modo)
	local x = porXP(c) * Pt.PorZona(c.punto and c.punto.map)
	if modo == "tranquilo" and Pt.Bando(c.punto and c.punto.map) == "disputada" then return x * Pt.DISPUTADA end
	if modo == "arriesgado" and (c.nivel or 0) > nivel + 1 then return x * Pt.RETO end
	return x
end
Pt.Ajena = ajena

local function fila(c, tipo, extra)
	local f = { clave = (tipo == "cadena" and "c:" or "m:") .. c.qid, tipo = tipo, qid = c.qid, irA = c.qid,
		n = (c.previas or 0) + 1, mapa = c.punto.map, seg = c.seg, xp = c.xp, oro = c.oro, premio = c.premio,
		cand = c }
	for k, v in pairs(extra or {}) do f[k] = v end
	if f.mapa and N.NivelesZona then f.lo, f.hi = N.NivelesZona(f.mapa) end
	f.bando = Pt.Bando(f.mapa)
	return f
end

-- Lo que va arriba en cada filtro: el peligro, el camino de verdad de las primeras y el corte en Pt.TOPE.
-- 1.9.1 (30): lo que dijiste que no ni se mira: su lugar es de otra (antes se quedaba el hueco y la lista se vaciaba).
local ofrece
-- 1.9.3: en tranquilo cuentan también las previas que te faltan (son las primeras que harías): ni una sola complicada.
local function previasEnCalma(c, desde, nivel, faccion, ceder)
	for _, id in ipairs(c.lista or NADA) do
		local q = M.BD.Mision(id)
		if not q or M.num(q.level, 0) > nivel + Pt.TECHO.tranquilo then return false end
		local pe, donde = peligroDe({ id = id, lvl = q.level }, nil, desde, nivel, ceder)
		ceder()
		if pe or donde and ajena(Pt.Bando(donde.map), faccion) then return false end
	end
	return true
end
local function rematar(lista, desde, nivel, ceder, ordenar, modo, faccion) -- (modo: solo «Subir de nivel»)
	local out = {}
	for _, f in ipairs(lista) do
		if #out >= Pt.MIRAR then break end
		if ofrece(f) then
			local c = f.cand
			local donde
			f.peligro, f.lugar = peligroDe({ id = f.qid, lvl = f.nivelMision or c.nivel }, c.punto, desde, nivel, ceder)
			ceder()
			-- (1.9.3: tranquilo: ni élite, ni grupo, ni nivel alto, ni ir a hacerla a tierra ajena; su lugar es de otra)
			donde = f.lugar and f.lugar.map
			f.donde = donde
			if modo ~= "tranquilo" or not (f.peligro or donde and ajena(Pt.Bando(donde), faccion)) and previasEnCalma(c, desde, nivel, faccion, ceder) then out[#out + 1] = f end
		end
	end
	-- (lo de grupo o élite, después: casi nunca es lo primero que conviene a solas)
	local solas, juntos = {}, {}
	for _, f in ipairs(out) do
		local pe = f.peligro
		if modo ~= "arriesgado" and pe and (pe.grupo or pe.elite) then juntos[#juntos + 1] = f else solas[#solas + 1] = f end
	end
	out = {}
	for _, l in ipairs({ solas, juntos }) do
		for _, f in ipairs(l) do if #out < Pt.TOPE then out[#out + 1] = f end end
	end
	for i, f in ipairs(out) do
		if i > Pt.AFINAR then break end
		f.seg = medir(desde, f.cand.punto, ceder)
		if f.tipo == "mision" and f.cand.xp then f.cand.seg = f.seg end
	end
	if ordenar then ordenar(out) end
	return out
end

local function armar(idx, ceder)
	local desde = M.Aqui()
	if not desde then return { motivo = "lugar" } end
	local p = I.Jugador()
	local nivel = p.level
	local D, Dp = M.Disp, AD()
	if not (D and D.Faltan and Dp) then return { motivo = "datos" } end
	local gris = Dp.NivelGris and Dp.NivelGris(nivel) or 0
	local E = equipo()
	if E and Dp.CargarObjetos and not Dp.ObjetosListos() then
		-- (el catálogo, para juzgar premios sin pedirle cada objeto al servidor; es un paquete: no se parte)
		ceder(true)
		Dp.CargarObjetos()
		ceder(true)
	end
	local chica = bolsaMasChica()
	local cands, porId = {}, {}
	local tope = nivel + Pt.ALCANCE
	for _, e in ipairs(idx.lista) do
		local q = e.id
		if (e.min or 1) <= tope and (e.lvl or 0) <= nivel + Pt.ROJA and not I.Hecha(q) and not I.EnRegistro(q) then
			local esGris = (e.lvl or 0) > 0 and e.lvl <= gris
			-- (una gris solo si da algo que te sirve: una bolsa más grande que la tuya)
			local premio = premioDe(e, chica, E, esGris)
			if not esGris or premio then
				local que, d = D.Faltan(q)
				local previas = que == "faltan" and #(d.previas or {}) or 0
				local falta = d and tonumber(d.nivel) or nil
				local vale = que == "ya" or (que == "faltan" and previas <= Pt.PREVIAS_CADENA and not (falta and falta > tope))
					or (que == "nivel" and falta and falta <= tope)
				if vale then
					local punto = inicioDe(e, que, d, desde, p)
					if punto and punto.map then
						local x = M.Rinde.Completa(q, nil, { nivel = nivel, entregar = I.XPPara(e, nivel) }) -- (1.9.4)
						local c = { qid = q, nivel = e.lvl, min = e.min, que = que, previas = previas, falta = falta,
							gris = esGris, punto = punto, seg = I.Viaje(desde, punto), xp = x.total, entregar = x.entregar, enemigos = x.enemigos,
							oro = I.Oro(e, false), esf = x.seg, premio = premio, e = e,
							lista = previas > 0 and previas <= Pt.PREVIAS_NIVEL and { d.previas[1], d.previas[2] } or nil }
						cands[#cands + 1] = c
						porId[q] = c
					end
				end
			end
		end
		ceder()
	end
	-- Subir de nivel: las que puedes tomar ya (o con pocas previas), por experiencia por minuto.
	local modo = Pt.Modo()
	local nivelL, filasNivel, menosMalo = {}, {}, false
	-- 1.9.9 (8): en función del peligro: si en Tranquilo no queda nada, lo menos peligroso (y se dice)
	local function porNivel()
		nivelL, filasNivel = {}, {}
		for _, c in ipairs(cands) do
			if not c.gris and c.seg < I.LEJOS and c.xp > 0 and (c.que == "ya" or (c.que == "faltan" and c.previas <= Pt.PREVIAS_NIVEL and not (c.falta and c.falta > nivel))) and Pt.Cabe(c, nivel, modo, p.faction) then
				c.xpMin = Pt.Peso(c, nivel, modo)
				nivelL[#nivelL + 1] = c
			end
		end
		sort(nivelL, function(a, b) if a.xpMin ~= b.xpMin then return a.xpMin > b.xpMin end return a.qid < b.qid end)
		for i, c in ipairs(nivelL) do
			if i > (modo == "tranquilo" and 2 * Pt.MIRAR or Pt.MIRAR) then break end -- (tranquilo quita más: mira más)
			filasNivel[i] = fila(c, c.previas > 0 and "cadena" or "mision", { filtro = "nivel" })
		end
		ceder()
		filasNivel = rematar(filasNivel, desde, nivel, ceder, function(l)
			sort(l, function(a, b)
				local pa, pb = 0, 0
				if modo ~= "arriesgado" then pa, pb = (a.peligro and (a.peligro.grupo or a.peligro.elite)) and 1 or 0, (b.peligro and (b.peligro.grupo or b.peligro.elite)) and 1 or 0 end
				if pa ~= pb then return pa < pb end
				local xa, xb = Pt.Peso(a.cand, nivel, modo), Pt.Peso(b.cand, nivel, modo)
				if xa ~= xb then return xa > xb end
				return a.qid < b.qid
			end)
		end, modo, p.faction)
	end
	porNivel()
	if modo == "tranquilo" and #filasNivel == 0 then
		modo = "equilibrado"
		porNivel()
		menosMalo, modo = #filasNivel > 0, "tranquilo"
	end
	-- (regla «nada repetido»: una misión a la que vas, o un premio, sale en un solo filtro: el primero que la trae)
	local usados = {}
	local function usar(l)
		for _, f in ipairs(l) do
			usados[f.irA or f.qid] = true
			if f.premio and f.premio.id then usados["o" .. f.premio.id] = true end
		end
	end
	local function usado(irA, item) return usados[irA] or (item and usados["o" .. item]) or false end
	usar(filasNivel)
	-- Objetos para ti: un renglón por objeto (el de la misión que te lo da más fácil), lo que más gana primero.
	local porObjeto = {}
	for _, c in ipairs(cands) do
		local pr = c.premio
		if pr then
			local o = porObjeto[pr.id]
			local mejor = not o or (c.que == "ya" and o.que ~= "ya") or (c.que == o.que and (c.previas < o.previas or (c.previas == o.previas and c.seg < o.seg)))
			if mejor then porObjeto[pr.id] = c end
		end
	end
	local objL = {}
	for _, c in pairs(porObjeto) do objL[#objL + 1] = c end
	sort(objL, function(a, b)
		local da, db = a.premio.delta or 0, b.premio.delta or 0
		if (a.premio.casillas ~= nil) ~= (b.premio.casillas ~= nil) then return a.premio.casillas ~= nil end
		if da ~= db then return da > db end
		if a.seg ~= b.seg then return a.seg < b.seg end
		return a.qid < b.qid
	end)
	local filasObj = {}
	local R = rawget(_G, "AlfaRuta")
	for _, c in ipairs(objL) do
		if #filasObj >= Pt.MIRAR then break end
		local pr = exacto(c.premio, E)
		if pr then
			local cc, n = c, (c.previas or 0) + 1
			-- (la cadena de un objeto es la de CadenaObjeto.lua: la misma que enseña la Enciclopedia)
			if R and type(R.CadenaDeObjeto) == "function" then
				local ok, r = N.Intentar("rutas.parati.cadena", R.CadenaDeObjeto, pr.id)
				local m = ok and type(r) == "table" and r.estado == "listo" and r.mejor or nil
				if m and m.puede and m.mision then
					cc = porId[m.mision] or c
					n = tonumber(m.faltan) or n
				end
			end
			if not usado(cc.qid, pr.id) then
				filasObj[#filasObj + 1] = fila(cc, n > 1 and "cadena" or "mision", { premio = pr, n = n, clave = "o:" .. pr.id })
			end
		end
		ceder()
	end
	filasObj = rematar(filasObj, desde, nivel, ceder)
	usar(filasObj)
	-- Cadenas: las que puedes empezar ya y acaban en un premio.
	local inicios = {}
	for _, c in ipairs(cands) do
		if c.que == "ya" and not c.gris and c.seg < I.LEJOS then inicios[#inicios + 1] = c end
	end
	sort(inicios, function(a, b) if a.seg ~= b.seg then return a.seg < b.seg end return a.qid < b.qid end)
	local filasCad, finales, miradas = {}, {}, 0
	local Ca, Cs = M.Cadena, M.Cadenas
	for _, c in ipairs(inicios) do
		if miradas >= Pt.CADENAS then break end
		local sig = Cs and Cs.Siguientes(c.qid) or {}
		if #sig > 0 then
			miradas = miradas + 1
			local d = Ca and Ca.De(c.qid)
			ceder()
			local rf = d and d.final and M.BD.Mision(d.final)
			local nf = rf and tonumber(rf.level) or c.nivel or nivel
			if d and d.final and not finales[d.final] and #(d.premio or {}) > 0 and nf <= nivel + Pt.FINAL then
				local faltan = 0
				for _, x in ipairs(d.lista or {}) do if x.estado ~= "hecha" then faltan = faltan + 1 end end
				if faltan >= 2 then
					finales[d.final] = true
					-- (el premio que te sirve; si ninguno, el de mejor calidad)
					local mejor, sirve, calidad
					for _, it in ipairs(d.premio) do
						local j = juzgar(it, chica, E)
						if j and (not sirve or (j.delta or 0) > (mejor.delta or 0)) then mejor, sirve = j, true end
						if not sirve then
							local cal = M.BD.Calidad and tonumber(M.BD.Calidad(it)) or 0
							if not mejor or cal > (calidad or 0) then mejor, calidad = { id = it }, cal end
						end
					end
					if sirve then
						local ex = exacto(mejor, E)
						if ex == false then mejor, sirve = { id = mejor.id }, false else mejor = ex end
					end
					if not usado(d.final, mejor.id) then filasCad[#filasCad + 1] = fila(c, "cadena", { clave = "c:" .. d.final, irA = d.final, n = faltan,
						premio = mejor, sirve = sirve, nivelMision = nf,
						xp = (d.xp and d.xp > 0) and d.xp or nil, calidad = M.BD.Calidad and M.BD.Calidad(mejor.id) or nil }) end
				end
			end
		end
	end
	sort(filasCad, function(a, b)
		if (a.sirve and 1 or 0) ~= (b.sirve and 1 or 0) then return a.sirve == true end
		local qa, qb = a.calidad or 0, b.calidad or 0
		if qa ~= qb then return qa > qb end
		if a.seg ~= b.seg then return a.seg < b.seg end
		return a.qid < b.qid
	end)
	filasCad = rematar(filasCad, desde, nivel, ceder)
	return { cands = cands, porId = porId, nivel = nivel, grupo = M.Rinde.EnGrupo(), desde = desde, faccion = p.faction, modo = modo, menosMalo = menosMalo,
		filtros = { nivel = filasNivel, objetos = filasObj, cadenas = filasCad } }
end

-- Lo calcula si hace falta (y si no hay pelea). desdeCambio: lo pidió un cambio con la pestaña a la vista.
function Pt.Pedir(desdeCambio)
	if not desdeCambio then vistoEn = ahora() end
	if not caduco() or pidiendo or T.Corriendo("parati") then return end
	if enCombate() then
		estado = "combate"
		N.FueraDeCombate("rutas.parati", function() if ahora() - vistoEn < 120 then Pt.Pedir(true) end end)
		return
	end
	local mi = gen
	pidiendo = true
	estado = "armando"
	medidas.pedidos = medidas.pedidos + 1
	I.Pedir(function(idx, motivo)
		pidiendo = false
		if not idx then
			estado = motivo == "combat" and "combate" or "datos"
			return avisar()
		end
		T.Lanzar("parati", function(ceder) return armar(idx, ceder) end, function(r)
			if not r then estado = "datos" return avisar() end
			if r.motivo then estado = r.motivo return avisar() end
			r.gen = mi
			res = r
			medidas.calculos = medidas.calculos + 1
			estado = "listo"
			avisar()
			-- (si algo cambió mientras pensaba y la siguen viendo, otra vez)
			if mi ~= gen and ahora() - vistoEn < 2 then N.Despues(0.5, function() Pt.Pedir(true) end) end
		end)
	end)
end

---------------------------------------------------------------------------
-- Leer (lo que ya llevas en tu registro o hiciste nunca sale)
---------------------------------------------------------------------------

local function sigue(f) return not (f.qid and (I.EnRegistro(f.qid) or I.Hecha(f.qid) or (f.irA and f.irA ~= f.qid and I.Hecha(f.irA)))) end

-- 1.8.2 (8): lo que dijiste que no (Rechazos.lua: lejos, difícil, ya no me interesa) no se vuelve a ofrecer.
local FAMILIA = { mision = "mision", cadena = "mision", mazmorra = "mazmorra", oro = "hacer" }
ofrece = function(f)
	local Rz = M.Rechazos
	if not (Rz and Rz.Ofrece) then return true end
	return Rz.Ofrece({ familia = FAMILIA[f.tipo], clave = f.key or f.irA or f.qid, qid = f.qid, seg = f.seg, peligro = f.peligro })
end
-- 1.9.3: ¿una candidata sigue libre? (ni la llevas, ni la hiciste, ni dijiste que no)
function Pt.Libre(c)
	return ofrece({ tipo = "mision", qid = c.qid, irA = c.qid, seg = c.seg }) and not I.EnRegistro(c.qid) and not I.Hecha(c.qid)
end
local function visible(f) return sigue(f) and ofrece(f) end
-- 1.9.1 (30): quitaste un plan (Rechazos.lua): la lista se vuelve a llenar la próxima vez que alguien la mire.
function Pt.AlRechazar() cambio() end

-- 1.9.1 (24): lo primero que se pide de Mazmorras carga sus datos (23 ms y 20 ms en una PC lenta): si es una página que se
-- arma por partes, puede soltar el cuadro entre paquete y paquete (dentro de N.Intentar, un pcall, no podía).
local function intentar(clave, fn, ...)
	if not (N.EnTrabajo and N.EnTrabajo()) then return N.Intentar(clave, fn, ...) end
	local ok, r = N.LlamarCediendo(fn, ...)
	if not ok then N.Error(r) end
	return ok, r
end

-- «Mazmorras y oro»: lo que ya saben Mazmorras y «¿Qué quieres hacer?» (nada se vuelve a calcular aquí).
local MAZMORRAS = 3
local function mazmorrasYOro()
	local out = {}
	local desde = M.Aqui()
	local nivel = I.Jugador().level
	local AM = rawget(_G, "AlfaMazmorras")
	local vistas = {}
	local function agregar(key, nombre, lo, hi, recoger)
		if not key or vistas[key] then return end
		vistas[key] = true
		local en = M.BD.EntradaMazmorra and M.BD.EntradaMazmorra(key) or nil
		local f = { clave = "d:" .. key, tipo = "mazmorra", key = key, titulo = nombre, lo = tonumber(lo), hi = tonumber(hi),
			recoger = recoger, peligro = { grupo = true } }
		if en and en.map then
			f.mapa = en.map
			f.seg = desde and I.Viaje(desde, en) or nil
			f.bando = Pt.Bando(en.map)
		end
		if f.lo and nivel < f.lo - 1 then f.peligro.alto = f.lo - nivel end
		-- 1.8.8 (4, mazmorras): con lo que tardas tú dentro (AlfaMazmorras.Duracion: tus vueltas, nunca inventado)
		if type(AM) == "table" and type(AM.Duracion) == "function" then
			local okD, seg, de = N.Intentar("rutas.parati.duracion", AM.Duracion, key)
			if okD and tonumber(seg) then f.duracion, f.duracionDe = tonumber(seg), de end
		end
		out[#out + 1] = f
	end
	if type(AM) == "table" then
		local ok, r = intentar("rutas.parati.mazmorra", AM.Recomendada or function() end)
		if ok and type(r) == "table" and r.key then agregar(r.key, r.nombre, r.min, r.max, r.recoger) end
		local okL, lista = intentar("rutas.parati.mazmorras", AM.Lista or function() return {} end)
		local otras = {}
		for _, d in ipairs(okL and type(lista) == "table" and lista or {}) do
			local lo, hi = tonumber(d.min), tonumber(d.max)
			if d.tipo ~= "raid" and lo and hi and lo <= nivel + 1 and hi >= nivel then otras[#otras + 1] = d end
		end
		sort(otras, function(a, b) if a.min ~= b.min then return a.min > b.min end return tostring(a.key) < tostring(b.key) end)
		for _, d in ipairs(otras) do
			if #out >= MAZMORRAS then break end
			agregar(d.key, d.nombre, d.min, d.max)
		end
	end
	local H = M.Hacer
	local okO, o = N.Intentar("rutas.parati.oro", H and H.Oro or function() end)
	if okO and type(o) == "table" and o.lugar then
		local l = o.lugar
		local f = { clave = "o:rato", tipo = "oro", minutos = 30, titulo = o.titulo, mapa = l.map, seg = l.segundos,
			cifra = o.cifra, porHora = o.porHora }
		if f.mapa and N.NivelesZona then f.lo, f.hi = N.NivelesZona(f.mapa) end
		f.bando = Pt.Bando(f.mapa)
		out[#out + 1] = f
	end
	return out
end

---------------------------------------------------------------------------
-- 1.8.2 (7): «Su hora», lo que de verdad te funciona (se lee al pintar; no se guarda nada aquí)
---------------------------------------------------------------------------
local ACTIVIDAD = { mision = "misiones", cadena = "misiones", mazmorra = "mazmorra", oro = "caza" }

local function conSuHora(f)
	local Sh = N.SuHora
	local act = ACTIVIDAD[f.tipo]
	f.suHora = nil
	if not (type(Sh) == "table" and Sh.Ritmo and act) then return f end
	local r = Sh.Ritmo(act)
	if r and r.medido then f.suHora = { act = act, xpHora = r.xpHora, oroHora = r.oroHora } end
	-- 1.9.8 (5): y su oro con lo que recoges, estimado (con media hora medida)
	local o = f.suHora and Sh.OroEstimado and Sh.OroEstimado(act)
	if o and o.medido then f.suHora.oroEst = o.porHora end
	return f
end

-- -> cuántas veces más experiencia por hora haces en mazmorras que en misiones, si son Pt.VECES o más | nil
local function vecesMazmorra()
	if Pt.Modo() == "tranquilo" then return nil end -- (1.9.3: es de grupo)
	local Sh = N.SuHora
	local v = type(Sh) == "table" and Sh.Veces and Sh.Veces("mazmorra", "misiones") or nil
	if v and v >= Pt.VECES then return v end
	return nil
end

-- «Mazmorras y oro» con lo que mediste: lo que más oro por hora te da, primero (lo no medido conserva su lugar).
local function porOroMedido(l)
	-- (1.9.8: con el botín, si se sabe de todas las medidas; nunca una con botín contra otra de monedas solas)
	local campo = "oroEst"
	for i, f in ipairs(l) do
		f.alfaOrden = i
		if f.suHora and not f.suHora.oroEst then campo = "oroHora" end
	end
	sort(l, function(a, b)
		local oa = a.suHora and a.suHora[campo] or -1
		local ob = b.suHora and b.suHora[campo] or -1
		if oa ~= ob and oa >= 0 and ob >= 0 then return oa > ob end
		return a.alfaOrden < b.alfaOrden
	end)
	for _, f in ipairs(l) do f.alfaOrden = nil end
	return l
end

-- 1.8.5 (encontrar 6): lo de la zona donde estás, arriba (en su mismo orden; lo demás sigue como estaba). Solo el mapa
-- de la zona: nada se vuelve a calcular. Sin saber dónde estás, la lista queda tal cual.
local function zonaPrimero(l)
	local aqui = M.Aqui and M.Aqui()
	local m = aqui and aqui.map
	if not m then return l end
	local de, resto = {}, {}
	for _, f in ipairs(l) do
		if f.mapa == m then de[#de + 1] = f else resto[#resto + 1] = f end
	end
	if #de == 0 or #resto == 0 then return l end
	for _, f in ipairs(resto) do de[#de + 1] = f end
	return de
end

-- 1.9.3: en tranquilo, lo de zona disputada va al final (lo demás conserva su orden).
local function calmaPrimero(l)
	local calma, resto = {}, {}
	for _, f in ipairs(l) do
		if f.bando == "disputada" or f.donde and Pt.Bando(f.donde) == "disputada" then resto[#resto + 1] = f else calma[#calma + 1] = f end
	end
	for _, f in ipairs(resto) do calma[#calma + 1] = f end
	return calma
end

-- 1.9.4 (6): donde ya caíste seguido, al final (lo demás conserva su orden).
local function caidasAlFinal(l)
	local Mu = M.Muertes
	if not (Mu and Mu.Evitar) then return l end
	local bien, mal = {}, {}
	for _, f in ipairs(l) do
		f.caidas = Mu.Evitar(f.qid, f.lugar and { f.lugar } or nil)
		if f.caidas then mal[#mal + 1] = f else bien[#bien + 1] = f end
	end
	if #mal == 0 then return l end
	for _, f in ipairs(mal) do bien[#bien + 1] = f end
	return bien
end

-- 1.9.3: acabas de elegir Tranquilo y la lista aún es la de antes (en pelea o en una mazmorra no se rehace): lo que ya
-- se sabe que no es tranquilo no se enseña mientras tanto.
local function delModo(filtro, f)
	if filtro ~= "nivel" or Pt.Modo() ~= "tranquilo" or res.modo == "tranquilo" then return true end
	return not f.peligro and not f.cand.lista and (f.cand.nivel or 0) <= res.nivel + Pt.TECHO.tranquilo
		and not ajena(f.bando, res.faccion) and not (f.donde and ajena(Pt.Bando(f.donde), res.faccion))
end

function Pt.Lista(filtro)
	medidas.lecturas = medidas.lecturas + 1
	local veces = (filtro == "oro" or filtro == "nivel") and vecesMazmorra() or nil
	if filtro == "oro" then
		local l = mazmorrasYOro()
		local out = {}
		local subio = false
		for _, f in ipairs(l) do
			-- (la que subió a «Subir de nivel» ya no se repite aquí)
			if veces and not subio and f.tipo == "mazmorra" and ofrece(f) then subio = true
			elseif ofrece(f) then out[#out + 1] = conSuHora(f) end
		end
		return porOroMedido(out), Pt.Estado()
	end
	local l = res and res.filtros and res.filtros[filtro]
	if not l then return nil, Pt.Estado() end
	local out = {}
	if veces then
		for _, f in ipairs(mazmorrasYOro()) do
			if f.tipo == "mazmorra" and ofrece(f) then
				f.veces = veces
				out[1] = conSuHora(f)
				break
			end
		end
	end
	local resto = {}
	for _, f in ipairs(l) do
		if visible(f) and delModo(filtro, f) then resto[#resto + 1] = f end
	end
	resto = zonaPrimero(resto)
	if filtro == "nivel" and Pt.Modo() == "tranquilo" then resto = calmaPrimero(resto) end
	for _, f in ipairs(caidasAlFinal(resto)) do out[#out + 1] = conSuHora(f) end
	return out, Pt.Estado()
end

function Pt.Cuentas()
	local out = {}
	for _, k in ipairs({ "nivel", "objetos", "cadenas" }) do
		local l = res and res.filtros and res.filtros[k]
		if l then
			local n = 0
			for _, f in ipairs(l) do if visible(f) and delModo(k, f) then n = n + 1 end end
			out[k] = n
		end
	end
	-- 1.8.2 (7): la mazmorra que subió a «Subir de nivel» cuenta ahí (la misma que pone Pt.Lista)
	if out.nivel and vecesMazmorra() then
		for _, f in ipairs(mazmorrasYOro()) do
			if f.tipo == "mazmorra" and ofrece(f) then out.nivel = out.nivel + 1 break end
		end
	end
	return out
end

function Pt.Candidatos()
	if not res then return nil, Pt.Estado() end
	return res.cands, Pt.Estado()
end

---------------------------------------------------------------------------
-- Ir: lo que eliges es lo que sigues
---------------------------------------------------------------------------
function Pt.Ir(f)
	if type(f) ~= "table" then return false end
	if f.tipo == "mazmorra" then
		local AM = rawget(_G, "AlfaMazmorras")
		if type(AM) ~= "table" or type(AM.Preparar) ~= "function" then return false end
		return AM.Preparar(f.key) and true or false
	elseif f.tipo == "oro" then
		local H = M.Hacer
		return H and H.Rato and H.Rato(f.minutos or 30) and true or false
	end
	local q = tonumber(f.irA or f.qid)
	local R = rawget(_G, "AlfaRuta")
	if not (q and type(R) == "table" and type(R.Desbloquear) == "function") then return false end
	R.Desbloquear(q)
	return true
end

---------------------------------------------------------------------------
-- 1.8.2 (6): «Para ti» donde ya miras. La misma lista, leída por el recuadro (una línea) y por Mis misiones (tres
-- renglones): nada se cuenta otra vez aquí.
---------------------------------------------------------------------------
-- El título de un renglón (lo que ven la pestaña, el recuadro y Mis misiones).
function Pt.Titulo(f)
	if type(f) ~= "table" then return "" end
	if f.tipo == "oro" then return f.titulo or L["Hacer oro un rato"] end
	if f.tipo == "mazmorra" then return f.titulo or L["Una mazmorra"] end
	return M.TituloMision(f.irA or f.qid)
end

-- Las n mejores de todas: la primera de cada filtro, en el orden de la pestaña (subir de nivel, objetos, cadenas,
-- mazmorras y oro), y luego la segunda de cada uno. -> { fila, ... }, estado
function Pt.Mejores(n)
	n = tonumber(n) or 3
	local out, vistas = {}, {}
	local listas = {}
	for i, k in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do listas[i] = Pt.Lista(k) or {} end
	for ronda = 1, 2 do
		for _, l in ipairs(listas) do
			local f = l[ronda]
			if f and not vistas[f.clave] and #out < n then
				vistas[f.clave] = true
				out[#out + 1] = f
			end
		end
	end
	return out, Pt.Estado()
end

-- Una línea corta para el recuadro: «Monasterio Escarlata · 32-42 · 18 min».
function Pt.Resumen(f)
	if type(f) ~= "table" then return "" end
	local partes = { Pt.Titulo(f) }
	if f.lo and f.hi then partes[#partes + 1] = f.lo == f.hi and tostring(f.lo) or (f.lo .. "-" .. f.hi) end
	if f.seg and f.seg < M.LEJOS then partes[#partes + 1] = M.Minutos(f.seg) end
	return table.concat(partes, " \194\183 ")
end

-- «Ir» desde el recuadro o desde Mis misiones: el mismo que el de la pestaña (cambia lo que sigues).
function Pt.IrDe(f, donde)
	local Us = N.Uso
	if Us and Us.Anotar then Us.Anotar("parati", "ir." .. tostring(donde or "otro")) end
	return Pt.Ir(f)
end

---------------------------------------------------------------------------
-- 1.8.2 (10): «Pedir grupo» en un renglón de élite o de grupo (una misión, una cadena o la mazmorra)
---------------------------------------------------------------------------
function Pt.PideGrupo(f)
	if type(f) ~= "table" or f.tipo == "oro" then return false end
	local p = f.peligro
	return type(p) == "table" and (p.grupo or p.elite) and true or false
end

function Pt.PedirGrupo(f)
	if not Pt.PideGrupo(f) then return false end
	local zona = f.mapa and M.Zona(f.mapa) or nil
	if f.tipo == "mazmorra" then
		local Pg = N.PedirGrupo
		return Pg and Pg.Escribir and Pg.Escribir({ mazmorra = f.titulo, zona = zona }) or false
	end
	local R = rawget(_G, "AlfaRuta")
	local q = tonumber(f.qid)
	if not (q and type(R) == "table" and type(R.PedirGrupo) == "function") then return false end
	return R.PedirGrupo(q, zona)
end

Pt._ = { juzgar = juzgar, exacto = exacto } -- (el banco)

---------------------------------------------------------------------------
-- 1.9.1 (34): te llegó una pieza que no te sirve: dónde está la que sí, de esa misma ranura. La lee el globo (Comodidades,
-- Mejoras.lua): solo lo que «Para ti» ya armó; al pasar el ratón nunca se piensa nada.
--   Pt.MejoraDe(inv) -> { id, mision (la que sigues), titulo, seg, zona, pct } | nil     inv: la clase de ranura (E.Info(l).inv)
---------------------------------------------------------------------------
local MISMA = { [20] = 5, [13] = 21, [17] = 21, [22] = 23, [14] = 23, [15] = 26, [25] = 26, [28] = 26 } -- (toga = peto, una mano = mano principal...)
function Pt.MejoraDe(inv)
	inv = tonumber(inv)
	if not (inv and res) then return nil end
	inv = MISMA[inv] or inv
	local mejor
	local function mirarFila(irA, qid, pr, seg, mapa)
		if not (pr and pr.inv and (MISMA[pr.inv] or pr.inv) == inv) then return end
		if not visible({ tipo = "mision", qid = qid, irA = irA, seg = seg }) then return end
		if not mejor or (pr.delta or 0) > mejor.delta then
			mejor = { id = pr.id, mision = irA, titulo = M.TituloMision(irA), seg = seg, zona = mapa and M.Zona(mapa) or nil, pct = pr.pct, delta = pr.delta or 0 }
		end
	end
	for _, f in ipairs(res.filtros and res.filtros.objetos or NADA) do mirarFila(f.irA, f.qid, f.premio, f.seg, f.mapa) end
	if not mejor then for _, c in ipairs(res.cands or NADA) do mirarFila(c.qid, c.qid, c.premio, c.seg, c.punto and c.punto.map) end end
	return mejor
end
-- (llegó una pieza que no sirve: la lista se arma en el fondo para cuando la mires; una vez cada 10 min)
local pedidaEn = -1e9
function Pt.PedirMejoras()
	if enCombate() or not caduco() or ahora() - pedidaEn < 600 then return false end
	pedidaEn = ahora()
	Pt.Pedir()
	return true
end
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.MejoraDe = Pt.MejoraDe
AlfaRuta.PedirMejoras = Pt.PedirMejoras

---------------------------------------------------------------------------
-- 1.9.1 (28): 20 min activos muy por debajo de lo tuyo: una propuesta mejor, en la línea del recuadro (con el recuadro
-- cerrado, un aviso al día como mucho, junto con la vuelta de oro: Pt.UnaAlDia). La cuenta es de N.SuHora.
---------------------------------------------------------------------------
Pt.BAJO = 0.6            -- por debajo de esto de tu promedio
Pt.BAJO_BASE = 7200      -- segundos medidos para tener un promedio
Pt.BAJO_CADA = 7200      -- una vez dicho, no otra vez en esto
Pt.BAJO_MEJOR = 1.3      -- una actividad tuya vale la pena desde esto de tu promedio
local dichoRitmo = -1e9

-- -> reciente, promedio (experiencia por hora) si vas bajo | nil
function Pt.RitmoBajo()
	local Sh = N.SuHora
	if not (Sh and Sh.Reciente) or enCombate() then return nil end
	local nivel, top = N.LeerNumero(UnitLevel and UnitLevel("player")), N.LeerNumero(GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
	if not nivel or nivel >= top then return nil end
	if N.SiJuego(rawget(_G, "IsInInstance")) then return nil end
	local r, base = Sh.Reciente(), Sh.RitmoTotal()
	if not (r and base and base.seg >= Pt.BAJO_BASE and base.xpHora > 0) then return nil end
	if r.xpHora >= base.xpHora * Pt.BAJO then return nil end
	return r.xpHora, base.xpHora
end

-- Lo que te conviene en su lugar: la mazmorra si ahí te rinde más de verdad; si no, lo primero de «Subir de nivel».
-- 1.9.5 (8): entre las dos va la tanda completa (Pt.RevisarRitmo). soloMedido: nada más la mazmorra.
function Pt.MejorQue(base, soloMedido)
	local act, r = N.SuHora.Mejor("xp", true)
	if act == "mazmorra" and Pt.Modo() ~= "tranquilo" and r.xpHora >= base * Pt.BAJO_MEJOR then
		for _, f in ipairs(Pt.Lista("oro") or NADA) do if f.tipo == "mazmorra" then return f end end
	end
	if soloMedido then return nil end
	local sigo = M.Seguida and M.Seguida.Actual and M.Seguida.Actual()
	for _, f in ipairs(Pt.Lista("nivel") or NADA) do
		if (f.irA or f.qid) ~= sigo then return f end
	end
	return nil
end

-- Lo que se propone sin que lo pidas y no cabe en el recuadro: un aviso al día entre todo.
function Pt.UnaAlDia(titulo, texto, id, boton)
	local d = M.Personaje()
	local hoy = date and date("%Y%m%d") or "?"
	if d.propuestaDia == hoy then return false end
	d.propuestaDia = hoy
	M.Aviso(titulo, texto, { id = id, icono = "ic-descubrir", prioridad = 3, caduca = 300, accion = boton })
	return true
end

-- La propuesta: en la línea del recuadro si está a la vista; si no, el aviso único del día.
local function proponer(titulo, texto, boton, fn, vale, clave)
	dichoRitmo = ahora()
	if M.Lineas and M.Lineas.ALaVista("ritmo") then
		M.Lineas.Poner("ritmo", { tono = "acento", icono = "ic-descubrir", titulo = titulo, texto = texto, clave = clave,
			uno = { boton, function() M.Lineas.Quitar("ritmo") fn() end } }, vale, 900)
		return true
	end
	return Pt.UnaAlDia(titulo, texto, "rutas.ritmo", { texto = boton, alClic = fn })
end

-- 1.9.5 (8): la tanda en marcha va a menos de la mitad de lo que se calculó. Se dice lo medido, no que otra dará más.
local function tandaLenta()
	local va = not enCombate() and not N.SiJuego(rawget(_G, "IsInInstance")) and M.Tanda.Lenta()
	if not va then return false end
	local id = va.id
	local function vale()
		local x = M.Prometido.Va()
		return x ~= nil and x.id == id and M.Tanda.Lenta() ~= nil
	end
	return proponer(format(L["Llevas %s y tu tanda va en lo que calculé para %s"], M.Minutos(va.s), M.Minutos(va.hecho)),
		(va.porque and va.porque .. " " or "") .. L["Si quieres, te armo otra en otra zona."], L["Otra tanda"], M.Tanda.Otra, vale, "ritmo:" .. tostring(id))
end

function Pt.RevisarRitmo()
	if ahora() - dichoRitmo < Pt.BAJO_CADA then return false end
	if M.Hacer and M.Hacer._.ruta() then return tandaLenta() end
	local va, base = Pt.RitmoBajo()
	if not va then return false end
	if Pt.Estado() ~= "listo" then Pt.Pedir() return false end -- (en el siguiente rato ya está)
	local f = Pt.MejorQue(base, true)
	local tanda = not f and M.Tanda.Puede()
	local e = tanda and M.Tanda.Estado()
	if e and e.estado == "pensando" then M.Tanda.Pedir() return false end -- (se arma en el fondo: en el siguiente rato ya está)
	if not (e and e.estado == "lista") then
		tanda, f = false, f or Pt.MejorQue(base)
		if not f then return false end
	end
	local function redondo(n) return N.Numero(floor(n / 50 + 0.5) * 50) end
	local titulo = format(L["Vas a %s XP/h; lo tuyo son %s"], redondo(va), redondo(base))
	local function sinRuta() return not M.Hacer._.ruta() end
	if tanda then
		return proponer(titulo, format(L["Prueba una tanda: %s en %s, unos %s."], M.Plural(e.res.n, L["%d misión"], L["%d misiones"]),
			M.Zona(e.res.mapa) or L["tu zona"], M.Minutos(e.res.seg)), L["Empezar"], M.Tanda.Empezar, sinRuta)
	end
	return proponer(titulo, format(L["Te rinde más: %s"], Pt.Resumen(f)), L["Ir"], function() Pt.IrDe(f, "ritmo") end,
		function() return sinRuta() and visible(f) end)
end
function Pt.OlvidarRitmo() dichoRitmo = -1e9 end -- (el banco)
N.Escuchar("ALFA_SU_HORA", function() N.Intentar("rutas.ritmo", Pt.RevisarRitmo) end)

-- El juego trajo un objeto: lo que se juzgó con «≈» se vuelve a mirar (solo lo que se ve; nada de pensar de nuevo).
local repaso = false
N.Escuchar("ALFA_EQUIPO", function()
	if repaso or not res then return end
	repaso = true
	N.Despues(1, function()
		repaso = false
		if not res or enCombate() then return end
		local E = equipo()
		local hubo = false
		for _, k in ipairs({ "objetos", "cadenas" }) do
			local l = res.filtros[k] or {}
			for i = #l, 1, -1 do
				local f = l[i]
				if f.premio and f.premio.aprox and (k == "objetos" or f.sirve) then
					local pr = exacto(f.premio, E)
					if pr == false then
						if k == "objetos" then table.remove(l, i) else f.sirve, f.premio = false, { id = f.premio.id } end
						hubo = true
					elseif pr ~= f.premio then f.premio, hubo = pr, true end
				end
			end
		end
		if hubo then avisar() end
	end)
end)
