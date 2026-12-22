-- Alfa - Rutas: «Llévame» a cualquier misión de tu registro y «La misión más cerca» (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta ahora la flecha solo iba a lo que pedía tu guía. Con una misión que
-- la guía no lleva (la tomaste por tu cuenta, te la compartieron) había que
-- buscar en el mapa dónde se hacía. Ahora:
--   * En el registro de misiones del juego y en su seguimiento, el clic
--     derecho en una misión trae «Alfa: llévame» (Contrato.lua): la flecha va
--     al objetivo sin terminar más cercano o, si ya está lista, a quien la
--     recibe.
--   * «La misión más cerca» (tecla, /alfa mision, el menú del rastreador y
--     el de la flecha): de todo tu registro, lo más cerca de ti por hacer o
--     por entregar, de un clic.
--   * El viaje sigue después de /reload o de reconectarte: si la flecha iba
--     a una misión o a un lugar de «Llévame a…», vuelve ahí sola (mientras la
--     misión siga en tu registro).
-- El Codex se lee solo con tu clic y nunca en combate; sin él, lo que sabe la
-- base de misiones (Ligero.lua) sirve para entregar y para los enemigos.
--
--   Ir.Punto(qid, desde, sinCargar, todo) -> punto { map, x, y, f, z, nombre }, que ("objetivo" | "entrega") | nil, motivo
--       (1.8.2, todo: lo que pide un clic: una de Forever también se busca en los mapas de las demás zonas)
--       (1.7.2: que "pregunta": no se sabe dónde se hace; el punto es quien la recibe, para preguntarle)
--   Ir.Ir(qid) -> ok, motivo         a esa misión. 1.7.1: pasa a ser la que sigues (Seguida.lua): el recuadro es ella, la
--                                    flecha va a lo más cerca de lo que falta y, al terminarla, con quien la recibe
--   Ir.MasCerca(lista) -> ok, qid    la más cerca de tu registro (o de `lista`), igual
--   Ir.Viajar(p, nombre, etiqueta, qid) -> objetivo de la flecha | nil
--   Ir.Recordar(t, datos)  Ir.Olvidar()  Ir.Retomar() -> bool   el viaje tras /reload
-- Ajuste: rutas.llevameMision (de fábrica, sí). Comando: /alfa mision [nombre].
-- Tecla: ALFA_RUTAS_MAS_CERCA (Bindings.xml).

local ADDON, M = ...
local L, N = M.L, M.N
local Ir = {}
M.IrMision = Ir

N.Fabrica(M.ID, { llevameMision = true })

local type, ipairs, pairs, tonumber, tostring, pcall = type, ipairs, pairs, tonumber, tostring, pcall
local format = string.format

local function CX() return M.BD end
local function CP() return N.Cliente end
local function I() return M.Indice end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end

function Ir.Encendido() return N.Ajuste(M.ID .. ".llevameMision") ~= false end

local function codexCargado()
	local C = CX()
	return C and C.Listo and C.Listo() and true or false
end

local function desdeAqui() return M.Aqui() end

local function nombreBueno(s)
	return type(s) == "string" and not secreto(s) and s ~= ""
end

-- Los objetivos que el juego ya da por hechos (por su orden en la misión).
local function hechos(qid)
	local out = {}
	local QL = C_QuestLog
	if not (QL and QL.GetQuestObjectives) then return out, 0 end
	local ok, objs = pcall(QL.GetQuestObjectives, qid)
	if not (ok and type(objs) == "table") then return out, 0 end
	for i, o in ipairs(objs) do
		if type(o) == "table" and N.Leer(o.finished) == true then out[i] = true end
	end
	return out, #objs
end

local function costo(desde, p)
	local Ix = I()
	if not (desde and Ix and Ix.Viaje) then return 0 end
	return Ix.Viaje(desde, p)
end

local function punto(s, nombre)
	if not (type(s) == "table" and s.map and s.x and s.y) then return nil end
	return { map = s.map, x = s.x, y = s.y, f = s.f, z = s.z, nombre = nombreBueno(nombre) and nombre or nil }
end

-- A quién se entrega: el Codex si ya está leído; si no, la base de misiones;
-- si tampoco, el Codex con tu clic (sinCargar = false).
local function entrega(qid, desde, sinCargar)
	local Ix = I()
	if codexCargado() and Ix and Ix.FinDe then
		local q = CX().Mision(qid)
		local ok, fin = pcall(Ix.FinDe, q and q["end"], desde, Ix.Jugador())
		if ok and fin then return punto(fin, fin.name) end
	end
	local Lg = M.Ligero
	if Lg and Lg.Listo() then
		local ok, p = pcall(Lg.Entrega, qid, desde)
		if ok and p then return punto(p, p.name) end
	end
	if sinCargar or codexCargado() then return nil, "sinLugar" end
	if enCombate() then return nil, "combat" end
	local listo, motivo = Ix.CodexListo()
	if not listo then return nil, motivo end
	return entrega(qid, desde, true)
end

-- Lo más cerca por hacer: los objetivos que te faltan, con su lugar.
local function objetivo(qid, desde, sinCargar)
	local Ix = I()
	if not codexCargado() then
		-- Sin el Codex: los enemigos que pide (la base de misiones).
		local Lg = M.Ligero
		if sinCargar or enCombate() then
			if Lg and Lg.Listo() then
				local mejor, mc
				for _, e in ipairs(Lg.Enemigos(qid) or {}) do
					for _, s in ipairs(e.spawns or {}) do
						local c = costo(desde, s)
						if not mc or c < mc then mejor, mc = punto(s, e.nombre), c end
					end
				end
				if mejor then return mejor end
			end
			return nil, enCombate() and "combat" or "sinLugar"
		end
		local listo, motivo = Ix.CodexListo()
		if not listo then return nil, motivo end
	end
	local q = CX().Mision(qid)
	if not q then return nil, "sinLugar" end
	local ok, partes = pcall(Ix.PasosMision, q, desde)
	if not (ok and type(partes) == "table") then return nil, "sinLugar" end
	local ya, total = hechos(qid)
	-- Solo se filtra si el juego y el Codex cuentan los mismos objetivos.
	local filtrar = total > 0 and total == #(q.objectives or {})
	local mejor, mc
	for _, g in ipairs(partes.objetivos or {}) do
		if g.map and not (filtrar and g.oi and ya[g.oi]) then
			local c = costo(desde, g)
			if not mc or c < mc then
				mejor, mc = punto(g, g.target or g.itemName or g.objName or g.npcName or g.dentroDe), c
			end
		end
	end
	if mejor then return mejor end
	if partes.objetivo then return punto(partes.objetivo) end
	return nil, partes.dentro and "dentro" or "sinLugar"
end

-- 1.5.1: lo que dice el juego, para las misiones que los datos de Alfa no traen
-- (las propias de Forever, id 30000 o más). 1.5.5: vive en Ligero.lua (Lg.DelJuego,
-- con su caché por misión) para que la flecha de la guía lo use también.
local function delJuego(qid, todo)
	local Lg = M.Ligero
	if not (Lg and Lg.DelJuego) then return nil end
	local ok, p = pcall(Lg.DelJuego, qid, todo)
	return ok and p or nil
end
Ir.DelJuego = delJuego

function Ir.Punto(qid, desde, sinCargar, todo)
	qid = tonumber(qid)
	local Cp = CP()
	if not (qid and Cp and Cp.EnMision and Cp.EnMision(qid)) then return nil, "noEsta" end
	desde = desde or desdeAqui()
	if Cp.ListaParaEntregar(qid) then
		local p, motivo = entrega(qid, desde, sinCargar)
		if not p and motivo ~= "combat" then p = delJuego(qid, todo) end
		if not p then return nil, motivo end
		p.sinNombre = not p.nombre
		p.nombre = p.nombre or L["Quien recibe la misión"]
		return p, "entrega"
	end
	local p, motivo = objetivo(qid, desde, sinCargar)
	if not p and motivo ~= "combat" and motivo ~= "dentro" then p = delJuego(qid, todo) end
	-- 1.7.2 (15): no se sabe dónde: si se sabe cómo se consigue, se dice; si no, te llevo a preguntarle a quien la recibe.
	if not p and motivo == "sinLugar" and not sinCargar then
		local q = codexCargado() and CX().Mision(qid)
		local ok, pm = N.Intentar("mision.pasos", I().PasosMision, q, desde)
		local que, _, seSabe = M.SinLugar.Que(qid, ok and pm or nil)
		if seSabe then return nil, "sinLugar", que end
		p = entrega(qid, desde, sinCargar)
		if p then
			p.sinNombre = not p.nombre
			p.nombre = p.nombre or L["Quien recibe la misión"]
			return p, "pregunta"
		end
		return nil, motivo, que
	end
	if not p then return nil, motivo end
	p.nombre = p.nombre or M.TituloMision(qid)
	return p, "objetivo"
end

-- (que, 1.7.2: lo que sí se sabe de una sin lugar: SinLugar.lua)
local function textoMotivo(m, que)
	if que then return que .. "." end
	if m == "combat" then return L["Espera a salir de combate."] end
	if m == "noEsta" then return L["Esa misión ya no está en tu registro."] end
	if m == "dentro" then return L["Se hace dentro de una mazmorra: busca su entrada en el mapa."] end
	if m == "sinLugar" then return L["No sé dónde se hace esa misión: el juego no lo dice."] end
	local Ix = I()
	return Ix and Ix.TextoMotivo and Ix.TextoMotivo(m) or L["No se pudieron leer los datos del juego."]
end
Ir.TextoMotivo = textoMotivo

---------------------------------------------------------------------------
-- La flecha, y el viaje que sigue tras /reload
---------------------------------------------------------------------------

local vivo -- { t = objetivo de la flecha }

local function guardado() return M.Personaje() end

function Ir.Recordar(t, datos)
	if not (t and type(datos) == "table" and datos.map and datos.x and datos.y) then return end
	vivo = { t = t }
	guardado().viajeVivo = { map = datos.map, x = datos.x, y = datos.y, f = datos.f, z = datos.z,
		nombre = datos.nombre, etiqueta = datos.etiqueta, qid = tonumber(datos.qid) }
end

function Ir.Olvidar()
	vivo = nil
	guardado().viajeVivo = nil
end

function Ir.Viajar(p, nombre, etiqueta, qid)
	local Nav = N.Viaje
	if not (p and Nav and type(Nav.Destino) == "function") then return nil end
	nombre = nombreBueno(nombre) and nombre or L["Tu destino"]
	local ok, t = pcall(Nav.Destino, p.map, p.x, p.y, nombre, p.f, nil, p.z)
	if not (ok and t) then return nil end
	if type(Nav.Empezar) == "function" then pcall(Nav.Empezar, t, nombre, etiqueta) end
	Ir.Recordar(t, { map = p.map, x = p.x, y = p.y, f = p.f, z = p.z, nombre = nombre, etiqueta = etiqueta, qid = qid })
	return t
end

-- ¿La flecha sigue en el viaje que se recuerda?
local function sigueVivo()
	if not vivo then return false end
	local Nav = N.Viaje
	local ok, t = pcall(function() return Nav and Nav.DestinoActual and Nav.DestinoActual() end)
	return ok and t ~= nil and t == vivo.t
end
Ir.SigueVivo = sigueVivo

function Ir.Retomar()
	local g = guardado().viajeVivo
	if type(g) ~= "table" or not (g.map and g.x and g.y) then return false end
	if enCombate() then return false end
	local Cp = CP()
	if g.qid and not (Cp and Cp.EnMision and Cp.EnMision(g.qid)) then Ir.Olvidar() return false end
	local Nav = N.Viaje
	-- Otra cosa ya apunta la flecha a mano (la vuelta a entregar, un raro): manda esa.
	if Nav and Nav.DestinoPropio and Nav.DestinoPropio() then return false end
	local t = Ir.Viajar(g, g.nombre, g.etiqueta, g.qid)
	return t ~= nil
end

N.AlConectar(function() N.Despues(4, function() pcall(Ir.Retomar) end) end)

-- Al salir (y en /reload): si la flecha ya no iba ahí (llegaste, otra cosa
-- tomó la flecha), se olvida.
N.Evento("PLAYER_LOGOUT", function() if not sigueVivo() then Ir.Olvidar() end end)
N.Escuchar("NAV_TRIP", function(trip) if trip == nil and not sigueVivo() then Ir.Olvidar() end end)
N.Evento("QUEST_TURNED_IN", function(_, qid)
	local g = guardado().viajeVivo
	if type(g) == "table" and g.qid and tonumber(qid) == g.qid then Ir.Olvidar() end
end)
N.Evento("QUEST_REMOVED", function(_, qid)
	local g = guardado().viajeVivo
	if type(g) == "table" and g.qid and tonumber(qid) == g.qid then Ir.Olvidar() end
end)

---------------------------------------------------------------------------
-- «Llévame» y «La misión más cerca»
---------------------------------------------------------------------------

local function avisoIr(qid, p, que)
	local titulo = M.Citar(M.TituloMision(qid))
	-- 1.7.2: sin saber su nombre, dicho a media frase («…con Quien recibe la misión» salía con mayúscula)
	local quien = p.sinNombre and L["quien la recibe"] or p.nombre
	if que == "entrega" then
		M.Confirma(L["Llévame"], format(L["Vamos a entregar %s con %s: sigue la flecha."], titulo, quien), { icono = "ic-flecha" })
	elseif que == "pregunta" then
		M.Aviso(L["Llévame"], format(L["No sé dónde se hace %s. Te llevo a preguntarle a %s."], titulo, quien), { icono = "ic-flecha" })
	else
		M.Confirma(L["Llévame"], format(L["Vamos a %s: %s. Sigue la flecha."], titulo, p.nombre), { icono = "ic-flecha" })
	end
end

-- 1.7.1: la misión que eliges es la que sigues: el recuadro ya lo dice, sin aviso. Si no se puede (sin motor, en plena
-- pelea con los datos sin leer) o apagaste la flecha de la guía, la flecha sola, como antes.
local function seguir(qid, p)
	return M.Seguida.Seguir(qid, p) and N.Ajuste(M.ID .. ".guiaFlecha") ~= false
end

function Ir.Ir(qid)
	qid = tonumber(qid)
	-- 1.8.2 (la flecha perdida, Toxic 19/12): es un clic, así que una de Forever se busca también en los mapas de las
	-- demás zonas (Lg.DelJuego con todo). Antes solo en el tuyo: una lista para entregar en otro continente decía
	-- «No sé dónde se hace» y aun así pasaba a ser la que sigues, sin lugar: la flecha se iba al momento.
	local p, que, porque = Ir.Punto(qid, nil, nil, true)
	-- 1.7.9 (seguimiento de la 30): lo que «La más cercana» y «Tus misiones ›» ofrecen con los datos de Alfa
	-- (Ir.Cercanas) también se sigue: antes el clic decía «No sé dónde se hace esa misión».
	if not p and Ir.ConRespaldo(que) then
		local pr, qr = Ir.Respaldo(qid)
		if pr then p, que = pr, qr end
	end
	if que ~= "noEsta" and seguir(qid, p) and p then
		Ir.Olvidar()
		if que == "pregunta" then avisoIr(qid, p, que) end
		return true
	end
	if not p then
		M.Aviso(L["Llévame"], textoMotivo(que, porque), { icono = "ic-aviso", tono = "aviso" })
		return false, que
	end
	local t = Ir.Viajar(p, p.nombre, que == "entrega" and L["Entregar"] or L["Tu misión"], qid)
	if not t then return false, "flecha" end
	M.Empezar({ mision = true }) -- (1.7.9, 27: con el recuadro cerrado por ti, solo la flecha)
	avisoIr(qid, p, que)
	return true
end

-- 1.8.5 (encontrar 4): la misión con tiempo a la que le quedan menos de PRISA segundos (el reloj es el de
-- Comodidades/MisionesTiempo.lua; sin él, nada). -> qid | nil
Ir.PRISA = 600
function Ir.QuePrisa(qids)
	local C = rawget(_G, "AlfaComodidades")
	if type(C) ~= "table" or type(C.MisionConPrisa) ~= "function" or type(C.TiempoMision) ~= "function" then return nil end
	local ok, q = pcall(C.MisionConPrisa)
	q = ok and tonumber(q) or nil
	if not q then return nil end
	local okT, seg = pcall(C.TiempoMision, q)
	seg = okT and tonumber(seg) or nil
	if not (seg and seg > 0 and seg <= Ir.PRISA) then return nil end
	for _, x in ipairs(qids) do if x == q then return q end end
	return nil
end

function Ir.MasCerca(lista)
	local Cp = CP()
	if enCombate() then
		M.TrasPelea(L["La misión más cerca"], "masCerca", function() Ir.MasCerca(lista) end, "llevo")
		return false, "combat"
	end
	local qids = type(lista) == "table" and lista or (Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario()) or {}
	if #qids == 0 then
		M.Aviso(L["La misión más cerca"], L["Tu registro de misiones está vacío. ¿Buscamos misiones cerca de ti?"], {
			icono = "ic-misiones", accion = { texto = L["Misiones cerca"], alClic = function() if M.Recoger then M.Recoger.Ahora() end end } })
		return false, "vacio"
	end
	local desde = desdeAqui()
	local mejor, mq, mque, mc, motivo
	local conPrisa = Ir.QuePrisa(qids)
	local sinLugar = 0
	for _, qid in ipairs(qids) do
		if not (Cp.MisionFallida and Cp.MisionFallida(qid)) then
			-- 1.8.5 (encontrar 1): es un clic, así que una de Forever que está lejos también se busca en los mapas de las
			-- demás zonas (como Ir.Ir desde la 1.8.2). Antes solo en el tuyo: «La misión más cerca» nunca la ofrecía.
			local p, que = Ir.Punto(qid, desde, nil, true)
			if p and que ~= "pregunta" then
				local c = costo(desde, p)
				-- 1.8.5 (encontrar 4): la que corre contra el reloj va primero, por lejos que quede.
				if qid == conPrisa then c = -1 end
				if not mc or c < mc then mejor, mq, mque, mc = p, qid, que, c end
			elseif que == "combat" or que == "missing" or que == "disabled" then
				motivo = que
				break
			else
				sinLugar = sinLugar + 1
			end
		end
	end
	Ir.UltimaSinLugar = sinLugar
	if not mejor then
		-- 1.8.5 (encontrar 11): dice cuántas son, no solo «tus misiones» en general
		local sin = sinLugar > 1 and format(L["No sé dónde se hacen %d de tus misiones: el juego no lo dice."], sinLugar) or nil
		M.Aviso(L["La misión más cerca"], motivo and textoMotivo(motivo) or sin or L["No sé dónde se hacen tus misiones: el juego no lo dice."], {
			icono = "ic-aviso", tono = "aviso" })
		return false, motivo or "sinLugar"
	end
	if seguir(mq, mejor) then Ir.Olvidar() return true, mq end
	local t = Ir.Viajar(mejor, mejor.nombre, mque == "entrega" and L["Entregar"] or L["Tu misión"], mq)
	if not t then return false, "flecha" end
	M.Empezar({ mision = true }) -- (1.7.9, 27: con el recuadro cerrado por ti, solo la flecha)
	avisoIr(mq, mejor, mque)
	return true, mq
end

-- 1.7.9 (30, 31): las de tu registro más cerca de ti, sin poner nada (ni la flecha ni el recuadro).
--   op.sin = qid que no cuenta; op.mismoContinente = solo las de este lado; op.tope = cuántas (de fábrica 5);
--   op.porDistancia = solo por lo cerca (sin las listas primero)
--   -> { { qid, p, que, seg, lista }, ... } las listas para entregar primero y, en cada grupo, la más cerca primero
-- Nunca en la pelea (Ir.Punto no sabe ahí); op.sinCargar = sin leer los datos de misiones que falten.
-- (sin lugar por Ir.Punto: lo más cerca de quien la recibe, si está lista, o de los PNJ que pide, con los datos de
-- Alfa) -> { c, wx, wy }, yardas | nil
local function puntoDatos(qid, desde)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Mision and AD.Mundo) then return nil end
	local ok, m = pcall(AD.Mision, qid)
	if not (ok and type(m) == "table") then return nil end
	local refs = {}
	if CP().ListaParaEntregar(qid) then
		for _, r in ipairs(type(m.fin) == "table" and m.fin or {}) do refs[#refs + 1] = r end
	else
		local lst = type(m.objetivos) == "table" and m.objetivos or {}
		for i = 1, #lst - 1, 3 do if lst[i] == 1 then refs[#refs + 1] = lst[i + 1] end end
	end
	local mejor, md, otro
	for _, r in ipairs(refs) do
		local okM, pts = pcall(AD.Mundo, r)
		for _, p in ipairs(okM and type(pts) == "table" and pts or {}) do
			local yd, lejos = M.Yardas(desde, p)
			if yd and (not md or yd < md) then mejor, md = p, yd end
			if lejos then otro = true end
		end
	end
	if mejor then return { c = mejor.c, wx = mejor.wx, wy = mejor.wy, z = mejor.z, zona = mejor.zona }, md end
	return nil, otro
end

-- 1.7.9 (seguimiento de la 30): el mismo lugar de respaldo, ya en su mapa, para la flecha y para seguirla.
--   Ir.ConRespaldo(motivo) -> ¿vale el respaldo? (no si ya no está, en la pelea ni dentro de una mazmorra)
--   Ir.Respaldo(qid[, desde]) -> punto { map, x, y, z, c, wx, wy, nombre }, que ("entrega" | "objetivo"), yardas | nil
function Ir.ConRespaldo(motivo)
	return motivo ~= "noEsta" and motivo ~= "combat" and motivo ~= "dentro" and not enCombate()
end
function Ir.Respaldo(qid, desde)
	qid = tonumber(qid)
	desde = desde or desdeAqui()
	if not (qid and desde) then return nil end
	local pd, yd = puntoDatos(qid, desde)
	if not pd then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.EnMapa) then return nil end
	local ok, ui, x, y = pcall(AD.EnMapa, pd.c, pd.wx, pd.wy, nil, pd.zona)
	if not (ok and ui and x and y) then return nil end
	local lista = CP().ListaParaEntregar(qid) and true or false
	local p = { map = ui, x = x, y = y, z = pd.z, c = pd.c, wx = pd.wx, wy = pd.wy }
	if lista then
		p.sinNombre, p.nombre = true, L["Quien recibe la misión"]
	else
		p.nombre = M.TituloMision(qid)
	end
	return p, lista and "entrega" or "objetivo", yd
end

function Ir.Cercanas(op)
	op = type(op) == "table" and op or {}
	local Cp = CP()
	local desde = desdeAqui()
	if not (desde and Cp and Cp.MisionesDelDiario) or enCombate() then return {} end
	local out = {}
	for _, qid in ipairs(Cp.MisionesDelDiario() or {}) do
		if qid ~= op.sin and not (Cp.MisionFallida and Cp.MisionFallida(qid)) then
			-- 1.8.5 (encontrar 10): el menú «Tus misiones ›» (un clic) ofrece también las de Forever que están en otras zonas;
		-- lo que se pide a cada rato y solo de este lado (mismoContinente: Seguida, Peligro) no las busca allá.
		local ok, p, que = pcall(Ir.Punto, qid, desde, op.sinCargar, not op.mismoContinente)
			local lista = Cp.ListaParaEntregar and Cp.ListaParaEntregar(qid) and true or false
			if ok and p and que ~= "pregunta" then
				local _, otro = M.Yardas(desde, p)
				if not (op.mismoContinente and otro) then
					out[#out + 1] = { qid = qid, p = p, que = que, seg = costo(desde, p), lista = lista }
				end
			elseif ok and Ir.ConRespaldo(que) then
				-- (el mismo punto que seguirá Ir.Ir: si no se puede pasar a su mapa, no se ofrece)
				local pd, qd, yd = Ir.Respaldo(qid, desde)
				if pd then out[#out + 1] = { qid = qid, p = pd, que = qd, seg = M.SegundosRecta(yd), lista = lista } end
			end
		end
	end
	table.sort(out, function(a, b)
		if not op.porDistancia and a.lista ~= b.lista then return a.lista end
		if a.seg ~= b.seg then return a.seg < b.seg end
		return a.qid < b.qid
	end)
	local tope = tonumber(op.tope) or 5
	for i = #out, tope + 1, -1 do out[i] = nil end
	return out
end

-- Una misión de tu registro por su nombre (o parte de él).
function Ir.Buscar(texto)
	local Cp = CP()
	local q = M.Plegar(texto or "")
	if q == "" or not (Cp and Cp.MisionesDelDiario) then return nil end
	for _, qid in ipairs(Cp.MisionesDelDiario()) do
		local t = M.TituloMision(qid)
		if type(t) == "string" and M.Plegar(t):find(q, 1, true) then return qid end
	end
	return nil
end

N.Comando("mision", function(resto)
	local texto = type(resto) == "string" and resto:match("^%s*(.-)%s*$") or ""
	if texto == "" or texto == "cerca" or texto == "cercana" then return Ir.MasCerca() end
	local qid = Ir.Buscar(texto)
	if not qid then
		M.Aviso(L["Llévame"], format(L["No tienes en tu registro una misión que se llame %s."], M.Citar(texto)), { icono = "ic-aviso", tono = "aviso" })
		return
	end
	Ir.Ir(qid)
end, L["La flecha a tu misión más cerca, o a la que nombres (/alfa mision Pieles de jabalí)."])

BINDING_NAME_ALFA_RUTAS_MAS_CERCA = L["La misión más cerca (la flecha a lo más cerca de tu registro)"]
BINDING_NAME_ALFA_RUTAS_ENTREGAR = L["Entregar lo listo (tus misiones terminadas)"]
BINDING_NAME_ALFA_RUTAS_CERRAR = L["Terminar mis misiones"]

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.LlevameMision = function(qid) return Ir.Ir(qid) end
AlfaRuta.MisionMasCerca = function(lista) return Ir.MasCerca(lista) end
