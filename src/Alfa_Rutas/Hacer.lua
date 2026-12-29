-- Alfa - Rutas: «¿Qué quieres hacer?», el motor (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Marcas una o varias casillas (entregar lo listo, misiones cerca, hacer oro, mandados) y Alfa arma
-- UNA ruta con todo, en el mejor orden desde donde estás (vuelos y barcos incluidos: Cr.Medidor).
-- La ruta es una guía especial («hacer», Guias.lua): la flecha, el rastreador y /reload son los de
-- siempre. El rastreador dice «Parada 2 de 4», con Saltar y Terminar; al acabar, un solo mensaje y
-- la flecha vuelve a la guía que seguías. Lo que no marcaste no entra.
-- 1.7.0: el orden es el que menos tarda (Cr.EnOrden) y se acomoda solo en el camino (Ajustar.lua). Si pides
-- «Misiones cerca», una entrega de otra zona que te sacaría de aquí no entra sola: se ofrece con los minutos que suma.
--
-- El contrato con las páginas (docs/notas-1.5.9/CONTRATO.md), AlfaRuta.Hacer:
--   H.Opciones() -> { { clave = "entregar"|"cerca"|"oro"|"mandados", titulo, texto, icono, tono, puede, porque }, ... }
--   H.Elegida(clave) -> bool ; H.Elegir(clave, si)   (por personaje)
--   H.Resumen() -> nil | { estado = "pensando"|"lista"|"nada", titulo, texto, peligro }
--   H.Empezar() -> true | false, por qué
--   H.Oro() -> nil | { titulo, texto, minutos, porHora, ir }
--   H.Entregar(alListo) -> true | false, por qué ; H.Listas() -> n, zonas, minutos | nil
--       (1.7.9, 8: alListo(ok, por) cuando la ruta ya quedó puesta (ok) o no se pudo (por); con un aviso de peligro
--       en el camino llega alListo(false, nil, true) —«espera»: aún no hay ruta, falta tu respuesta— y luego
--       alListo(true) si dices «Ir de todos modos», si el aviso se cierra solo o si «Buscar otra» la arma)
--   H.Misiones() -> { listas = { { qid, titulo, texto, minutos, ir, nivel, grupo } }, faltan = { ... } }
--       (1.7.9, 61: nivel = el del registro del juego, o nil si no lo trae; grupo = de élite o de grupo, sin terminar)
--   mensaje ALFA_HACER: cambió algo (quien lo pinta, repinta)
-- y para el rastreador (Vuelta.lua):
--   H.Ruta() -> { i, total, titulo, oro } | nil ; H.Saltar() ; H.Terminar(callado)
-- 1.7.0 (E11), «Hacer oro un rato» (sin pedirte una cifra):
--   H.Rato(minutos) -> true | false, por qué      30 o 60 min: de 2 a 4 paradas (caza; los nodos si
--       recolectas, ordenados por lo que valen; otra caza si alcanza) y se cierra con el comerciante o
--       la subasta. Antes de salir, el aviso de peligro (AlfaRuta.AvisarRiesgo). Es la misma ruta de
--       siempre: el rastreador dice «Parada 2 de 4» (Vuelta.lua). Al acabar el rato, un aviso para ir a cerrar.
--   H.ArmarRato(minutos, ceder) -> res (para el banco) ; H.RATOS = { 30, 60 }
--   H.VueltasOro() -> { { i (inicio), f (fin), m (minutos), p (paradas), hecha, oro (cobre), calculo, medido }, ... }
--       el registro de cada vuelta (las últimas 20): su principio y su fin. 1.7.1 (U3): y lo que llena
--       VueltaOro.lua (seg, ganado, gastado, guardado, estimado, compara), que dice cómo salió en una tarjeta
--
-- Todo lo que se llama al pintar es barato: lo que mide caminos corre aparte (Tareas.lua), solo si
-- alguien lo está mirando, nunca en combate, y avisa con ALFA_HACER.

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, P, D, Cr, Vt = M.Indice, M.Tareas, M.Plan, M.Disp, M.Cerrar, M.Vuelta
local H = {}
M.Hacer = H

local type, ipairs, pairs, next, pcall, rawget, tostring = type, ipairs, pairs, next, pcall, rawget, tostring
local floor, max, min, format, concat, sort = math.floor, math.max, math.min, string.format, table.concat, table.sort

local ID = M.Guias.IdEspecial("hacer")
local CLAVES = { "entregar", "cerca", "oro", "mandados" }

local DURA_MIRADA, DURA_PLAN = 90, 120 -- segundos que vale lo que se miró y la ruta que se armó
local MAX_CERCA, MAX_NUEVAS = 10, 6 -- misiones de «cerca» en una ruta; de ellas, por tomar
local CERCA_SEG = 480 -- una de tu registro en otra zona, pero así de cerca, también es «cerca»
local RECTA = 240 -- segundos: lo que está así de cerca se mide en línea recta
local MANDADO_SEG = 60
local INSTRUCTOR_SEG = 600 -- más lejos que esto, ir con tu instructor no es un mandado
local REVISAR_LUEGO = 30 -- segundos: lo que tarda en poderse medir el camino al llegar a una zona (Buscador.lua)

local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function ahora() return GetTime and GetTime() or 0 end
local function emitir() N.Emitir("ALFA_HACER") end

local function datos()
	local p = M.Personaje()
	if type(p.hacer) ~= "table" then p.hacer = {} end
	if type(p.hacer.elegidas) ~= "table" then p.hacer.elegidas = {} end
	return p.hacer
end

-- La ruta en marcha: { antes = la guía que seguías, misiones = { [qid] = ya la llevabas } } | nil
-- 1.7.0: y claves (lo que marcaste), habia = { [qid] = 1 | 2 (lista) } (tu registro al salir), aparte = { { misiones =
-- { qid... }, mapa, seg } } (lo que se ofrece con su precio) y no = { [qid] = true } (a lo que dijiste que no)
-- 1.7.2: y poco = { qid, mapa, seg, xp } (la de por aquí que da poco por lo que tarda: se ofrece, no entra sola)
local function ruta()
	local r = datos().ruta
	return type(r) == "table" and type(r.misiones) == "table" and r or nil
end

---------------------------------------------------------------------------
-- Lo que hay (se mira aparte, y solo si alguien lo pinta)
---------------------------------------------------------------------------

local mirada -- { firma, t, de = { [qid] = { lista, zona, seg, despues, xp, total, porHora } }, zonas, segListas, mias, nuevas, oro, entrenar }
local intento = -1e9

local function misDelDiario()
	local Cp = CP()
	return Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}
end
-- -> { [qid] = 1 | 2 (lista) }
local function loQueTraes()
	local out = {}
	for _, q in ipairs(misDelDiario()) do out[q] = CP().ListaParaEntregar(q) and 2 or 1 end
	return out
end

-- (1.7.0: con las entregas: una que tomas y entregas en un minuto deja tu registro igual, y la ruta ya pensada la traía)
local entregas = 0
N.Evento("QUEST_TURNED_IN", function() entregas = entregas + 1 end)
local function firma()
	local aqui = M.Aqui()
	local f = { tostring(aqui and aqui.map), tostring(I.Jugador().level), entregas, tostring(M.Rinde.EnGrupo()) }
	local Cp = CP()
	for _, q in ipairs(misDelDiario()) do f[#f + 1] = q .. (Cp.ListaParaEntregar(q) and "!" or "") end
	return concat(f, " ")
end

-- Lo que se tarda de un punto a otro (como la flecha) | nil si no se sabe.
local function medir(a, b, ceder)
	local s = I.Viaje(a, b)
	if s > RECTA then
		local V = N.Viaje
		if V and type(V.Estimar) == "function" then
			local ok, t = pcall(V.Estimar, a, b)
			if ok and type(t) == "number" then s = s < I.LEJOS and min(s, t) or t end
			ceder()
		end
	end
	return s < I.LEJOS and s or nil
end

-- Tu instructor, si te toca aprender algo y te queda a la mano: { map, x, y, pnj } | nil
local function instructor(desde, ceder)
	local e = M.Guia.Entrenar(ceder)
	if not (e and e.mapa and e.x) then return nil end
	local p = { map = e.mapa, x = e.x, y = e.y, pnj = e.pnj }
	return (medir(desde, p, ceder) or I.LEJOS) <= INSTRUCTOR_SEG and p or nil
end

local function esCerca(desde, p) return not p.map or p.map == desde.map or I.Viaje(desde, p) <= CERCA_SEG end

-- Las que puedes tomar de un mapa, de tu nivel y sin grupo, si quien la da, lo que pide y su entrega quedan donde
-- queda(punto) diga. -> { { qid, pm, seg } }
local function porTomar(desde, mapa, ceder, queda)
	local out = {}
	local AD = rawget(_G, "AlfaDatos")
	local nivel = I.Jugador().level
	local gris = AD.NivelGris(nivel)
	local deZona = AD.MisionesDeZona(mapa)
	ceder() -- (1.7.3: reunirlas, la primera vez, en su pedazo)
	for _, qid in ipairs(deZona or {}) do
		local m = AD.Mision(qid)
		if m and m.nivel and m.nivel > gris and m.nivel <= nivel + 2 and not m.repetible and m.xp ~= 0 then
			local ok, motivo = D.Estado(qid)
			if ok and not motivo then
				local q = M.BD.Mision(qid)
				local pm = q and I.PasosMision(q, desde, ceder)
				local va = pm and pm.aceptar and pm.dador and not (pm.dentro or pm.grupo or pm.sinCargar) and not I.EtiquetaMazmorra(qid)
					and queda(pm.fin)
					and (#pm.objetivos > 0 or pm.fin.id ~= pm.dador.id) -- (sin saber qué pide, y se entrega ahí mismo)
				for _, g in ipairs(va and pm.objetivos or {}) do va = va and queda(g) end
				if va then
					pm.q = q
					out[#out + 1] = { qid = qid, pm = pm, seg = I.Viaje(desde, pm.dador) }
				end
			end
		end
		ceder() -- (1.7.3: también tras las que no son de tu nivel: leer cien fichas seguidas era un pedazo largo)
	end
	return out
end

-- Las misiones de por aquí: las tuyas sin terminar y las que puedes tomar, de tu nivel y sin grupo.
-- -> mías, nuevas ({ { qid, pm, seg } }, la más cercana primero), tu registro revisado
local function deCerca(desde, ceder)
	local revisadas = Cr.RevisarAhora(ceder)
	local marcas = M.Personaje().marcas
	local mias = {}
	for _, it in ipairs(revisadas) do
		local seg = M.num(it.viaje, I.LEJOS)
		if it.enLog and it.pm and not it.listo and not it.fallida and not it.despues and not marcas[it.id]
			and (not it.otraZona or seg <= CERCA_SEG) then
			mias[#mias + 1] = { qid = it.id, pm = it.pm, seg = seg }
		end
	end
	local nuevas = porTomar(desde, desde.map, ceder, function(p) return esCerca(desde, p) end)
	local function porCerca(a, b)
		if a.seg ~= b.seg then return a.seg < b.seg end
		return a.qid < b.qid
	end
	sort(mias, porCerca)
	sort(nuevas, porCerca)
	return mias, nuevas, revisadas
end

local function mirar(ceder)
	local out = { de = {}, zonas = 0, mias = {}, nuevas = {}, firma = firma(), t = ahora() }
	local desde = M.Aqui()
	-- 1.7.3: un paquete no se parte: la primera vez va en su propio cuadro, y lo demás empieza en el que sigue
	local AD = rawget(_G, "AlfaDatos")
	local falta = AD and AD.Listo and not AD.Listo()
	if falta then ceder(true) end
	local listo = I.CodexListo()
	if falta then ceder(true) end
	if not (desde and listo) then return out end
	M.BD.PrepararMazmorras(ceder)
	out.desde = desde
	-- Lo listo: dónde, a cuánto está cada una y lo que toma entregarlas todas.
	local listas = Vt.Listas() or {}
	local zonas = {}
	for _, it in ipairs(listas) do
		local p = it.p
		if p and p.map then
			out.de[it.qid] = { lista = true, zona = M.Zona(p.map), seg = medir(desde, p, ceder) }
			if not zonas[p.map] then zonas[p.map] = true out.zonas = out.zonas + 1 end
		end
	end
	local antes, seg = desde, 0
	for _, pa in ipairs(Vt.Ordenar(desde, Vt.Paradas(listas))) do
		local s = seg and medir(antes, pa.p, ceder)
		seg, antes = s and seg + s or nil, pa.p
		out.segListas = seg
	end
	-- Lo de cerca y lo que te falta de tu registro.
	local revisadas
	out.mias, out.nuevas, revisadas = deCerca(desde, ceder)
	-- (1.9.5: y lo que da cada una y lo que tarda completa: M.Rinde.DeUna)
	for _, it in ipairs(revisadas) do
		if it.enLog then
			local s = M.num(it.viaje, I.LEJOS)
			-- (con la regla de H.Misiones: una de solo entregar puede estar lista para Alfa y no para el juego)
			local d = out.de[it.id] or not CP().ListaParaEntregar(it.id) and { lista = false, despues = it.despues, seg = s < I.LEJOS and s or nil } or nil
			local x = d and M.Rinde.DeUna(it, desde)
			if x then d.xp, d.total, d.porHora = x.xp, x.seg, x.porHora end
			if d then out.de[it.id] = d end
			ceder()
		end
	end
	ceder()
	out.oro = M.Oro.Mejor(desde, ceder)
	ceder() -- (la lista de instructores, la primera vez, va en su propio pedazo)
	out.entrenar = instructor(desde, ceder)
	return out
end

local function pedirMirada()
	if enCombate() or T.Corriendo("hacer:mirar") then return end
	local t = ahora()
	if t - intento < 2 then return end
	if mirada and t - mirada.t < DURA_MIRADA and mirada.firma == firma() then return end
	intento = t
	T.Lanzar("hacer:mirar", mirar, function(res)
		if not res then return end
		mirada = res
		emitir()
	end)
end

---------------------------------------------------------------------------
-- Las casillas
---------------------------------------------------------------------------

local function cuantasCerca() return mirada and (#mirada.mias + #mirada.nuevas) or nil end

local function enMinutos(seg) return N.Duracion(max(1, floor(seg / 60 + 0.5)) * 60, true) end

function H.Listas()
	pedirMirada()
	local n = Cr.ListasAhora()
	if n == 0 or not mirada then return n, 0, nil end
	return n, mirada.zonas, mirada.segListas and max(1, floor(mirada.segListas / 60 + 0.5)) or nil
end

local function textoOro(o)
	local nombre = M.Oro.Conocidos(o, 1) or M.Zona(o.map)
	if o.segundos < 60 then return format(L["%s, aquí cerca"], nombre) end
	return format(L["%s, a %s"], nombre, enMinutos(o.segundos))
end

function H.Opciones()
	local n, zonas = H.Listas()
	local entregar = M.Plural(n, L["%d misión"], L["%d misiones"])
	if zonas > 0 then entregar = entregar .. ", " .. M.Plural(zonas, L["%d zona"], L["%d zonas"]) end
	local c = cuantasCerca()
	local o = mirada and mirada.oro
	return {
		{ clave = "entregar", titulo = L["Entregar lo listo"], texto = entregar, icono = "ic-exito", tono = "exito",
			puede = n > 0, porque = L["Ninguna está lista todavía."] },
		{ clave = "cerca", titulo = L["Misiones cerca"], icono = "ic-misiones", tono = "neutro",
			texto = c and M.Plural(c, L["%d de tu nivel aquí"], L["%d de tu nivel aquí"]) or L["Buscando…"],
			puede = c == nil or c > 0, porque = L["Aquí no hay de tu nivel."] },
		{ clave = "oro", titulo = L["Hacer oro"], icono = "ic-oro", tono = "oro", texto = o and textoOro(o) or L["Buscando…"],
			puede = mirada == nil or o ~= nil, porque = L["Desde aquí no sé dónde."] },
		{ clave = "mandados", titulo = L["Mandados"], icono = "ic-comercio", tono = "neutro",
			texto = mirada and mirada.entrenar and L["Vender, reparar e instructor"] or L["Vender y reparar"], puede = true },
	}
end

-- (1.7.0: si nunca has elegido, lo de siempre viene marcado: entregar lo listo y lo de cerca)
local DE_FABRICA = { entregar = true, cerca = true }
function H.Elegida(clave)
	local d = datos()
	if not d.tocadas and next(d.elegidas) == nil then return DE_FABRICA[clave] == true end
	return d.elegidas[clave] == true
end

function H.Elegir(clave, si)
	for _, k in ipairs(CLAVES) do
		if k == clave then
			local d = datos()
			if not d.tocadas and next(d.elegidas) == nil then for c in pairs(DE_FABRICA) do d.elegidas[c] = true end end
			d.tocadas, d.elegidas[k] = true, si and true or nil
			emitir()
			return
		end
	end
end

-- Lo marcado que hoy sí se puede.
local function marcadas()
	local out = {}
	for _, o in ipairs(H.Opciones()) do
		if o.puede and H.Elegida(o.clave) then out[o.clave] = true end
	end
	return next(out) and out or nil
end

---------------------------------------------------------------------------
-- Armar la ruta
---------------------------------------------------------------------------

-- Una misión lista: una sola parada, donde se entrega.
local function parteEntrega(it)
	local p = it.p
	local g = { t = "turnin", quest = it.qid, title = it.titulo }
	if p.kind == "object" then g.object, g.objName = p.id, p.name elseif p.id then g.npc, g.npcName = p.id, p.name end
	-- (de una parada del camino del juego, sin ser su lugar, la flecha lo pregunta cada vez: MotorPasos.lua)
	if p.id or p.fijo then g.map, g.x, g.y, g.f, g.z = p.map, p.x, p.y, p.f, p.z end
	return { q = { id = it.qid, title = it.titulo }, objetivos = {}, listo = true, entregar = g, fin = p }
end

-- Un mandado: un lugar a donde ir y su paso, que entra al orden como una parada más.
local function parteMandado(id, p, paso)
	return { q = { id = id }, objetivos = {}, listo = true, fin = p, paso = paso, segundos = MANDADO_SEG }
end

-- Una parada que se queda abierta hasta que la pases: un lugar y qué hacer ahí. seg: lo que tarda; hace: sin el camino.
local function pasoNota(titulo, texto, p, nota, mandado, seg, hace)
	return { titulo = titulo, nota = nota, seg = seg, hace = hace,
		objetivos = { { tipo = "nota", texto = texto, mapa = p.map, x = p.x, y = p.y, marco = p.f, mandado = mandado } } }
end

local function destinosDe(pasos)
	local out = {}
	for _, s in ipairs(pasos) do
		for _, g in ipairs(s.goals or s.objetivos or {}) do
			local mapa = g.map or g.mapa
			if mapa and g.x and g.y then
				out[#out + 1] = { mapa = mapa, x = g.x, y = g.y, npc = g.npc }
				break
			end
		end
	end
	return out
end

-- El peligro de ir (Peligro.lua): una zona que no es de tu nivel, o del otro bando.
local function riesgo(destinos)
	local f = AlfaRuta.Riesgo
	if type(f) ~= "function" or #destinos == 0 then return nil end
	local ok, r = pcall(f, destinos)
	return ok and type(r) == "table" and type(r.texto) == "string" and r or nil
end

-- 1.7.0 (R3): una entrega de otra zona que suma más de esto (por misión) no entra sola: 8 minutos de camino por una
-- entrega no se meten callados. Se queda aparte, y el recuadro la ofrece con lo que suma (H.Oferta, Ajustar.lua).
-- Si juntas valen el viaje, van todas. Si no, zona por zona: la que queda cerca de tu camino no se pierde porque otra
-- esté lejísimos, y cada oferta dice su zona y sus minutos.
local APARTE = 300
local function laQueMenosSuma(a, b)
	local x, y = a.seg / #a.misiones, b.seg / #b.misiones
	if x ~= y then return x < y end
	return (a.mapa or 0) < (b.mapa or 0)
end
-- Qué entra y qué se ofrece (al armar la ruta y en el camino, la misma cuenta): entra la que suma poco, la que menos
-- primero, y con ella en la ruta las demás se miden otra vez, que pueden quedar de paso.
-- zonas = { { misiones, mapa } }, medir(z) -> segundos que suma a lo que ya va, entra(z)
-- -> las que se ofrecen, con su seg, de la que menos suma a la que más
local function repartir(zonas, medir, entra)
	local quedan = {}
	for i, z in ipairs(zonas) do quedan[i] = z end
	while #quedan > 0 do
		for _, z in ipairs(quedan) do z.seg = medir(z) end
		sort(quedan, laQueMenosSuma)
		if quedan[1].seg > APARTE * #quedan[1].misiones then break end
		entra(table.remove(quedan, 1))
	end
	return quedan
end

-- todo: no pediste misiones de aquí (o no hay): entregar es a lo que vas, y va todo.
-- 1.7.2 (13): puede(qid) y hay (Rinde.lua): las que Alfa iba a meter sola y dan poco por lo que tardan salen de partes
-- (pobres), y la mejor de ellas se ofrece.
-- -> pasos, punto final, segundos, aparte = { { misiones, mapa, seg } } (la que menos suma, primero), sinMedir, lo que suman todas, pobres
local function conPrecio(partes, desde, ceder, todo, puede, hay)
	local op = { cupo = M.Cupo() }
	local pasos, fin, calc, costo, deshacer = Cr.EnOrden(partes, desde, ceder, op)
	local sinMedir, conTodas = calc.sinMedir, calc.segundos
	-- 1.7.3: con prisa (tocaste Empezar y esperas), lo que ya se acomodó de paso se queda así: acomodarlo en cada vuelta
	-- tardaba 0,1 s más. La revisión de después lo afina con todo medido.
	local function pensar()
		op.quieto = Cr.Apurado()
		if op.quieto then
			pasos, fin, calc, costo = Cr.EnOrden(partes, desde, ceder, op)
		else
			deshacer()
			pasos, fin, calc, costo, deshacer = Cr.EnOrden(partes, desde, ceder, op)
		end
	end
	local pedidas = {} -- (las que piden otra antes: esa se hace y se entrega sí o sí)
	for _, pm in ipairs(partes) do
		for _, q in ipairs(pm.q.pre or {}) do pedidas[q] = true end
		for _, q in ipairs(pm.q.preAny or {}) do pedidas[q] = true end
	end
	local pobres = hay > 1 and M.Rinde.Pobres(M.Rinde.Cuentas(calc, desde, costo), function(q) return puede(q) and not pedidas[q] end, hay) or {}
	if #pobres > 0 then
		local sobra = {}
		for _, c in ipairs(pobres) do sobra[c.qid] = c end
		for i = #partes, 1, -1 do
			local c = sobra[partes[i].q.id]
			if c then c.mapa = partes[i].dador and partes[i].dador.map table.remove(partes, i) end
		end
		op.costo = costo
		pensar()
		conTodas = calc.segundos
	end
	local de, zonas, n = {}, {}, 0
	for _, pm in ipairs(partes) do
		local mapa = not todo and not pm.paso and not pedidas[pm.q.id] and pm.fin.map
		if mapa and mapa ~= desde.map then
			local z = de[mapa]
			if not z then
				z = { mapa = mapa, misiones = {}, partes = {} }
				de[mapa], zonas[#zonas + 1] = z, z
			end
			n = n + 1
			z.misiones[#z.misiones + 1], z.partes[#z.partes + 1] = pm.q.id, pm
		end
	end
	if n == 0 then return pasos, fin, calc.segundos, {}, sinMedir, nil, pobres end
	op.costo = costo
	local function entregar(z, si) for _, pm in ipairs(z.partes) do pm.sinEntregar = not si or nil end end
	for _, z in ipairs(zonas) do entregar(z, false) end
	pensar()
	if #pasos == 0 or conTodas - calc.segundos <= APARTE * n then
		for _, z in ipairs(zonas) do entregar(z, true) end
		pensar()
		return pasos, fin, calc.segundos, {}, sinMedir, nil, pobres
	end
	local va = calc.segundos -- (lo que tarda con lo que ya entró)
	local quedan = repartir(zonas, function(z)
		if #zonas == 1 then return conTodas - va end
		entregar(z, true)
		op.quieto = Cr.Apurado()
		local _, _, c, _, volver = Cr.EnOrden(partes, desde, ceder, op)
		volver()
		entregar(z, false)
		return c.segundos - va
	end, function(z)
		entregar(z, true)
		va = va + z.seg
	end)
	if #quedan < #zonas then pensar() end
	local aparte = {}
	for i, z in ipairs(quedan) do aparte[i] = { misiones = z.misiones, mapa = z.mapa, seg = z.seg } end
	return pasos, fin, calc.segundos, aparte, sinMedir, conTodas - calc.segundos, pobres
end

-- seguras: sin las entregas que están en una zona peligrosa.
-- -> { pasos, misiones, fuera, aparte, claves, titulo, texto, riesgo, destinos, sinMedir } | { porque }
local function armar(claves, ceder, seguras)
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local ok, motivo = I.CodexListo()
	if not ok then return { porque = I.TextoMotivo(motivo) } end
	local partes, misiones, fuera, que = {}, {}, {}, {}
	local n, c = 0, 0 -- entregas, misiones de cerca
	if claves.entregar then
		for _, it in ipairs(Vt.Listas() or {}) do
			local p = it.p
			if not (p and p.map and p.x) then
				fuera[#fuera + 1] = M.Citar(it.titulo)
			elseif not (seguras and riesgo({ { mapa = p.map, x = p.x, y = p.y } })) then
				partes[#partes + 1] = parteEntrega(it)
				misiones[it.qid] = true
				n = n + 1
			end
			ceder()
		end
	end
	if claves.cerca then
		local mias, nuevas
		if mirada and mirada.desde and mirada.firma == firma() then mias, nuevas = mirada.mias, mirada.nuevas
		else mias, nuevas = deCerca(desde, ceder) end
		local function meter(l, tope, llevas)
			for i = 1, min(#l, tope) do
				if c < MAX_CERCA then
					c = c + 1
					partes[#partes + 1] = l[i].pm
					misiones[l[i].qid] = llevas
				end
			end
		end
		meter(mias, MAX_CERCA, true)
		meter(nuevas, MAX_NUEVAS, false)
		if c > 0 then que[#que + 1] = "cerca" end -- (cuántas: ya con las que sí van, abajo)
	end
	if claves.mandados then
		local p = M.CercaBuscar.Find("repair", nil, nil, ceder) -- (1.7.1, L1: con respiros; sin ellos, 0,15 s la primera vez)
		ceder()
		if p then
			partes[#partes + 1] = parteMandado(-1, p, pasoNota(L["Vende y repara"],
				p.name and format(L["Vende y repara con %s"], p.name) or L["Vende y repara aquí"], p, nil, "vender"))
			que[#que + 1] = L["vender y reparar"]
		end
		local e = instructor(desde, ceder)
		if e then
			partes[#partes + 1] = parteMandado(-2, e, { title = L["Tu instructor"], goals = { { t = "train", npc = e.pnj, map = e.map, x = e.x, y = e.y } } })
			que[#que + 1] = L["tu instructor"]
		end
	end
	local pasos, fin, segundos, aparte, sinMedir, suman, pobres = {}, desde, 0, {}, nil, nil, {}
	local poco, md
	if #partes > 0 then
		pasos, fin, segundos, aparte, sinMedir, suman, pobres = conPrecio(partes, desde, ceder, c == 0, function(q) return misiones[q] == false end, c)
		for _, p in ipairs(pobres) do
			misiones[p.qid] = nil
			c = c - 1
			poco = { qid = p.qid, mapa = p.mapa, seg = p.seg, xp = p.xp } -- (la última: la que más rinde)
		end
		for i, t in ipairs(que) do if t == "cerca" then que[i] = M.Plural(c, L["%d misión cerca"], L["%d misiones cerca"]) end end
		if #aparte > 0 then
			que[#que + 1] = format(L["aparte, %s: +%s"], #aparte > 1 and L["lo de otras zonas"] or M.Zona(aparte[1].mapa) or L["lo lejano"], enMinutos(suman))
		end
		for _, pm in ipairs(partes) do
			if pm.sinEntregar and pm.listo then
				misiones[pm.q.id] = nil
				n = n - 1
			end
		end
	end
	-- 1.9.5 (7): vender, reparar y entrenar, solo si hacen falta y quedan de paso (Mandados.lua)
	if n + c > 0 and not claves.mandados then
		local con = M.Mandados.Meter(partes, desde, ceder)
		if con then
			pasos, fin, segundos, md = con.pasos, con.fin, con.segundos, con.md
			que[#que + 1] = con.texto
		end
	end
	if n > 0 then table.insert(que, 1, M.Plural(n, L["%d entrega"], L["%d entregas"])) end
	local xp, _, cazando = M.Rinde.XP(partes) -- (1.9.4: con la de lo que matas para hacerlas; esa es un cálculo: «unos»)
	if xp then table.insert(que, 1, format((cazando or 0) > 0 and L["unos %s de experiencia"] or L["%s de experiencia"], M.Miles(xp))) end
	if claves.oro then
		local o = M.Oro.Mejor(fin, ceder)
		if o then
			local nota = format(L["Cálculo: %s. Cuando acabes, toca Terminar."], M.Oro.Cifra(o.porHora))
			local top = M.Oro.TextoTop(o)
			pasos[#pasos + 1] = pasoNota(L["Hacer oro"], format(L["Caza aquí: %s"], M.Oro.Nombre(o)), o, top and (top .. " " .. nota) or nota,
				nil, o.segundos, 0)
			que[#que + 1] = L["hacer oro"]
			segundos = segundos + o.segundos
		end
	end
	if #pasos == 0 then
		return { porque = #fuera > 0 and format(L["No sé dónde se entregan: %s."], concat(fuera, ", ")) or L["No encontré nada de eso por aquí."] }
	end
	local destinos = destinosDe(pasos)
	return { pasos = pasos, misiones = misiones, fuera = fuera, aparte = aparte, claves = claves, destinos = destinos, riesgo = riesgo(destinos),
		sinMedir = sinMedir, xp = xp, poco = poco, seg = segundos, md = md,
		titulo = M.Plural(#pasos, L["%d parada"], L["%d paradas"]) .. ", " .. format(L["unos %s"], enMinutos(segundos)),
		texto = concat(que, " \194\183 ") }
end
H.Armar = armar -- (para el banco)

---------------------------------------------------------------------------
-- La ruta en marcha
---------------------------------------------------------------------------

local function pestana()
	for i, t in ipairs((M.Guia.Pestanas())) do if t.id == ID then return i end end
	return nil
end

-- La guía de ahora, si es la ruta.
local function laMia()
	local a = M.Guia.Actual()
	return a and a.id == ID and ruta() and a or nil
end

-- La flecha es de la ruta: lo que pusiste antes a mano (o un «Llévame») se suelta.
local function soltarDestino()
	local V = N.Viaje
	if not (V and V.DestinoActual and V.Soltar) then return end
	local t = V.DestinoActual()
	if not t or M.Guia.EsMiDestino(t) or (V.DestinoPropio and not V.DestinoPropio()) then return end
	local viaje = V.ViajeActual and V.ViajeActual()
	V.Soltar()
	if viaje then N.Emitir("NAV_TRIP", nil) end
end
H.SoltarDestino = soltarDestino -- (1.7.1: Seguida.lua)

local instalando = false

-- 1.7.2 (3): la ruta salió sin tener medidos todos los caminos: al acabar de medirse, se revisa (y solo cambia si ahorra,
-- como siempre). Recién llegado a una zona no se mide nada todavía: al ratito. tope: las veces que mira.
local function revisarAlMedir(tope)
	if not ruta() then return end
	if Cr.Midiendo() == 0 then return N.Despues(tope == 8 and REVISAR_LUEGO or 0.1, H.Ajustar) end
	if tope > 0 then N.Despues(1, function() revisarAlMedir(tope - 1) end) else H.Ajustar() end
end

-- Pedida con un clic: empieza limpia, sin lo que saltaste en otra (y lo omitido de sus misiones, vuelve).
-- -> la guía que seguías
local cerrarOro -- (1.7.1, abajo)
local function limpiarAntes(res)
	local Gu = M.Guia
	local r, a = ruta(), Gu.Actual()
	cerrarOro("otra")
	M.Prometido.Acabar(r, false)
	local id = M.Seguida.Antes(a and a.id) -- (1.7.1: de una misión elegida, la guía de abajo)
	local antes = (id ~= ID and id) or (r and r.antes) or nil
	M.Guias.Olvidar(ID)
	for q in pairs(res.misiones) do
		if Gu.MisionOmitida(q) then Gu.OmitirMision(q, false) end
	end
	return antes
end

local function abrirRuta(res, antes)
	instalando = true
	local def = M.Guias.Def(ID, res.nombre or L["Tu ruta"], res.pasos, { zone = res.destinos[1] and res.destinos[1].mapa or nil })
	local ok = M.Guias.Instalar(def)
	local i, por
	if ok then
		datos().ruta = { antes = antes, misiones = M.Copia(res.misiones), oro = res.oro and M.Copia(res.oro) or nil,
			claves = res.claves and M.Copia(res.claves) or nil, aparte = res.aparte and M.Copia(res.aparte) or nil, habia = loQueTraes(), no = {},
			poco = res.poco and M.Copia(res.poco) or nil, tanda = res.tanda and M.Copia(res.tanda) or nil, dia40 = res.dia40,
			md = res.md and M.Copia(res.md) or nil } -- (1.9.5: las paradas de Mandados.lua)
		M.Prometido.Empezar(datos().ruta, res) -- (1.9.4, 7)
		i, por = M.Guias.Abrir(ID)
	end
	instalando = false
	if not i then
		datos().ruta = nil
		if por == "tabs" then
			M.EnCurso.AvisoLleno(L["Es el máximo a la vez. Quita una que ya no uses y vuelve a tocar Empezar."])
			return false
		end
		return false, L["No pude abrir tu ruta. Prueba en un momento."]
	end
	soltarDestino()
	if M.GuiaP.Flecha then M.GuiaP.Flecha() end
	M.Empezar()
	-- (recién llegado, la flecha aún no puede medir los caminos: al ratito se revisa, y se acomoda si ahorra)
	if res.sinMedir and H.Ajustar then revisarAlMedir(8) end
	if #res.fuera > 0 then
		M.Aviso(L["Tu ruta"], format(L["No sé dónde se entregan: %s."], concat(res.fuera, ", ")), { icono = "ic-info", tono = "aviso" })
	end
	Vt.Repintar()
	emitir()
	return true
end

local function instalar(res) return abrirRuta(res, limpiarAntes(res)) end
-- 1.7.1 (L1): al terminar de pensarla (el alTerminar de una tarea), en dos cuadros: limpiar y, en el que sigue, abrirla
-- (abrir una guía de una vez eran ~8 ms seguidos en el banco, más en el juego). Desde un clic (Tareas.Luego fuera de un
-- alTerminar), de una vez, como siempre. alFin(ok, por)
local function instalarLuego(res, alFin)
	local antes = limpiarAntes(res)
	T.Luego(function() alFin(abrirRuta(res, antes)) end)
end

function H.Ruta()
	if not laMia() then return nil end
	local i, v = M.Guia.PasoVivo()
	if not i then return nil end
	local hechas, total = M.Guia.Avance()
	return { i = min(hechas + 1, total), total = total, titulo = v and v.texto or nil, paso = i, oro = ruta().oro ~= nil or nil }
end

-- Saltar la parada de ahora. Lo que dependía de ella (entregar una misión que saltaste) se salta también.
function H.Saltar()
	local a = laMia()
	local Gu = M.Guia
	local k = a and Gu.PasoVivo()
	if not k then return false end
	local Cp = CP()
	local saltadas = {}
	for _, o in ipairs(a.pasos[k].objetivos) do
		local q = o.mision
		if q and not I.Hecha(q) and not Cp.ListaParaEntregar(q) and (o.tipo ~= "aceptar" or not Cp.EnMision(q)) then saltadas[q] = true end
	end
	for i = k + 1, #a.pasos do
		local objs, suyas = a.pasos[i].objetivos, 0
		for _, o in ipairs(objs) do if o.mision and saltadas[o.mision] then suyas = suyas + 1 end end
		if suyas > 0 and suyas == #objs then
			Gu.Omitir(i)
		elseif suyas > 0 then
			for j, o in ipairs(objs) do if o.mision and saltadas[o.mision] then Gu.OmitirMeta(i, j) end end
		end
	end
	Gu.Omitir(k)
	M.Prometido.Salto()
	return true
end

-- hecha: se acabó sola (o la cerraste en la última parada). Un solo mensaje, y la flecha vuelve a tu guía.
function H.Terminar(callado, hecha)
	local r, va = ruta(), H.Ruta()
	if not r then return false end
	hecha = hecha or (va and va.i == va.total)
	local Gu = M.Guia
	local activa = laMia() ~= nil
	local vuelta = r.oro and H.AnotarFin(r.oro, hecha, va and va.total) or nil
	if hecha then -- (las entregas lejanas que no sumaste ni rechazaste: Vuelta.lua las ofrece después)
		local quedan, Cp = {}, CP()
		for _, o in ipairs(r.aparte or {}) do
			for _, q in ipairs(o.misiones) do if Cp.ListaParaEntregar(q) then quedan[q] = o.mapa or 0 end end
		end
		Vt.Quedan(quedan)
	end
	local _, fue = M.Prometido.Acabar(r, hecha) -- (1.9.4, 7: lo prometido contra lo que fue)
	datos().ruta = nil
	local i = pestana()
	if i then Gu.CerrarPestana(i, true) end
	if activa and r.antes then
		for k, t in ipairs((Gu.Pestanas())) do
			if t.id == r.antes then Gu.ElegirPestana(k) break end
		end
	end
	Vt.Repintar()
	emitir()
	if not callado then
		if vuelta then
			M.VueltaOro.Tarjeta(vuelta, hecha) -- (1.7.1, U3: lo que ganaste, en cuánto tiempo y lo calculado)
		elseif r.tanda and hecha and M.Tanda then
			M.Tanda.AlAcabar(fue) -- (1.9.3: cuánto falta para tu meta, y la que sigue)
		else
			M.Aviso(hecha and L["¡Listo! Acabaste tu ruta"] or L["Dejaste tu ruta"],
				hecha and fue or Gu.Actual() and L["La flecha vuelve a tu guía."] or nil, -- (lo de la flecha se ve solo; lo prometido, no)
				hecha and { lobo = "aullando", tono = "exito" } or { icono = "ic-ruta" })
		end
	end
	return true
end

local function acabarSiToca()
	if laMia() and M.Guia.Terminada(ID) then H.Terminar(false, true) end
end
N.Escuchar("ALFA_GUIA_FIN", function(id)
	if id == ID and ruta() then N.Despues(0.5, acabarSiToca) end -- (el motor aún está contando)
end)

-- 1.7.1 (U3): una vuelta de oro que dejaste sin «Terminar» (la X de su pestaña, u otra ruta encima) también
-- se anota y dice cómo salió.
cerrarOro = function(corte) -- (1.7.2, 43: "otra" ruta encima, o la X de su "pestana")
	local r = ruta()
	if not (r and r.oro and r.oro.inicio) then return end
	M.VueltaOro.Tarjeta(H.AnotarFin(r.oro, false, r.oro.paradas, corte), false)
end

-- La cerraste tú (la X de su pestaña): ya no hay ruta.
local function revisarPestana()
	if ruta() and not instalando and N.Conectado() and not pestana() then
		cerrarOro("pestana")
		M.Prometido.Acabar(ruta(), false)
		datos().ruta = nil
		Vt.Repintar()
		emitir()
	end
end
N.Escuchar("ALFA_GUIA_PESTANAS", revisarPestana)

-- Una misión que dejaste (o una que se entrega y no queda como hecha): sus paradas salen de la ruta.
local function sinMisiones(quitar)
	local g = type(M.Personaje().especiales) == "table" and M.Personaje().especiales.hacer
	if type(g) ~= "table" or type(g.steps) ~= "table" then return end
	local pasos = {}
	for _, s in ipairs(g.steps) do
		if type(s.goals) == "table" then
			local metas, tenia = {}, false
			for _, m in ipairs(s.goals) do
				if m.quest and quitar[m.quest] then tenia = true else metas[#metas + 1] = m end
			end
			if tenia then -- (lo demás del paso —su nombre, lo que tarda, lo que saltaste— sigue)
				local queda = #metas > 0 and {} or nil
				for k, v in pairs(queda and s or {}) do queda[k] = v end
				if queda then queda.goals = metas end
				s = queda
			end
		end
		if s then pasos[#pasos + 1] = s end
	end
	local gg = M.GuiaP.DeGuia(ID)
	for q in pairs(quitar) do
		ruta().misiones[q] = nil
		if gg and type(gg.tomadas) == "table" then gg.tomadas[q] = nil end
	end
	if #pasos == 0 then return H.Terminar(false, true) end
	M.Guias.Instalar(M.Guias.Def(ID, H._.nombre(), pasos, { zone = g.zone }))
	Vt.Repintar()
end

function H.Revisar()
	local r = ruta()
	if not r then return end
	local Cp = CP()
	local quitar
	for q, llevabas in pairs(r.misiones) do
		if Cp.EnMision(q) then
			r.misiones[q] = true
		elseif llevabas and not I.Hecha(q) then
			quitar = quitar or {}
			quitar[q] = true
		end
	end
	if quitar then sinMisiones(quitar) end
	acabarSiToca()
end
local function revisarLuego() if ruta() then N.Una("rutas.hacerRevisar", 1, H.Revisar) end end
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do N.Evento(ev, revisarLuego) end
N.AlConectar(function()
	N.Despues(5, function()
		revisarPestana()
		H.Revisar()
	end)
end)

-- El mandado queda hecho al cerrar la ventana de alguien que repara.
local repara = false
N.Evento("MERCHANT_SHOW", function()
	repara = type(CanMerchantRepair) ~= "function" or N.Si(CanMerchantRepair()) or false
end)
-- (1.7.0, E11: «cerrar» la vuelta de oro: cualquier comerciante o la subasta)
local function marcar(a, que)
	for i, s in ipairs(a.pasos) do
		for j, o in ipairs(s.objetivos) do
			if que[o.mandado or ""] and not M.Guia.MetaMarcada(i, j) then M.Guia.MarcarMeta(i, j, true) end
		end
	end
end
N.Evento("MERCHANT_CLOSED", function()
	local a = laMia()
	local que = { cerrar = true, vender = repara or nil }
	repara = false
	if a then marcar(a, que) end
end)
N.Evento("AUCTION_HOUSE_CLOSED", function()
	local a = laMia()
	if a then marcar(a, { cerrar = true }) end
end)

---------------------------------------------------------------------------
-- Pensar y empezar
---------------------------------------------------------------------------

local plan -- { firma, t, res }
local armando -- la firma de la que se está armando
local empezar = false -- tocaste Empezar antes de que estuviera lista

-- 1.7.2 (3): ya tocaste Empezar: sale en menos de medio segundo con lo que alcance a medir (antes, 1,8-2,3 s la primera vez).
local PRISA = 0.1

local function firmaPlan(claves)
	local l = {}
	for _, k in ipairs(CLAVES) do if claves[k] then l[#l + 1] = k end end
	return concat(l, ",") .. "|" .. firma()
end

local function alFallar(por)
	if por then M.Aviso(L["Tu ruta"], por, { icono = "ic-info", tono = "info" }) end
end

-- La ruta de lo marcado, si ya está; si no, se arma aparte.
local function pedirPlan(claves)
	local f = firmaPlan(claves)
	local mia = plan and plan.firma == f and plan or nil
	if mia and ahora() - mia.t < DURA_PLAN then return mia end
	if not enCombate() and not (armando == f and T.Corriendo("hacer:armar")) then
		armando = f
		T.Lanzar("hacer:armar", function(ceder) return armar(claves, ceder) end, function(res)
			armando = nil
			plan = { firma = f, t = ahora(), res = res or { porque = L["No pude armar tu ruta. Prueba otra vez."] } }
			Cr.Prisa(nil)
			if empezar then
				empezar = false
				if plan.res.sinMedir then plan.t = plan.t - DURA_PLAN end -- (salió con prisa: otra vez se piensa con todo medido)
				if plan.res.pasos then
					instalarLuego(plan.res, function(ok, por) if not ok then alFallar(por) end end)
				else
					alFallar(plan.res.porque)
				end
			end
			emitir()
		end)
	end
	return mia
end

function H.Resumen()
	local claves = marcadas()
	if not claves then return nil end
	local pl = pedirPlan(claves)
	if not pl then
		return { estado = "pensando", titulo = enCombate() and L["Armo tu ruta al terminar la pelea."] or L["Armando tu ruta…"],
			texto = not enCombate() and L["Mido los caminos desde donde estás."] or nil }
	end
	local r = pl.res
	if not r.pasos then return { estado = "nada", titulo = r.porque } end
	return { estado = "lista", titulo = r.titulo, texto = r.texto, peligro = r.riesgo and format(L["Ojo: %s"], r.riesgo.texto) or nil }
end

function H.Empezar()
	local claves = marcadas()
	if not claves then return false, L["Marca primero qué quieres hacer."] end
	if enCombate() then
		M.TrasPelea(L["Tu ruta"], "hacer", function()
			local ok, por = H.Empezar()
			if not ok then alFallar(por) end
		end, "hago")
		return false
	end
	local pl = pedirPlan(claves)
	if not pl then
		empezar = true
		Cr.Prisa(PRISA)
		return true
	end
	if not pl.res.pasos then return false, pl.res.porque end
	return instalar(pl.res)
end

-- Solo lo listo, con un clic.
-- 1.7.9 (8): alListo(ok, por) dice cuándo la ruta ya quedó puesta: «Entregar lo listo» cerraba la ventana en cuanto la
-- tarea empezaba, y si la ruta no se armaba la explicación llegaba sola después.
function H.Entregar(alListo)
	if Cr.ListasAhora() == 0 then return false, L["Ninguna misión está lista para entregar."] end
	if enCombate() then
		M.TrasPelea(L["Entregar lo listo"], "hacer", function() M.EntregarListas() end, "hago")
		return false
	end
	local function listo(ok, por)
		if type(alListo) == "function" then N.Intentar("rutas.entregar.listo", alListo, ok, por) end
	end
	local function arma(seguras)
		T.Lanzar("hacer:entregar", function(ceder) return armar({ entregar = true }, ceder, seguras) end, function(res)
			if not (res and res.pasos) then
				local por = res and res.porque or L["No pude armar tu ruta. Prueba otra vez."]
				listo(false, por)
				return alFallar(por)
			end
			local function salir()
				instalarLuego(res, function(ok, por)
					listo(ok and true or false, por)
					if not ok then alFallar(por) end
				end)
			end
			-- Con peligro en el camino, primero lo dice (Peligro.lua); «Buscar otra» es la ruta sin esas.
			local r = not seguras and res.riesgo
			if r and type(AlfaRuta.AvisarRiesgo) == "function" then
				local ok, aviso = pcall(AlfaRuta.AvisarRiesgo, r, { clave = "hacer:" .. tostring(r.zona), seguir = salir, otra = function() arma(true) end })
				if ok and aviso then listo(false, nil, true) return end -- (espera tu respuesta: luego llega el final)
			end
			salir()
		end)
	end
	arma()
	return true
end

---------------------------------------------------------------------------
-- Para las páginas Misiones y Oficios y oro
---------------------------------------------------------------------------

-- ¿Lo mirado es de aquí y de ahora? (H.Oro contesta lo último que miró, aunque sea de otra zona, y pide otra mirada)
function H.MiradaAlDia() return mirada ~= nil and ahora() - mirada.t < DURA_MIRADA and mirada.firma == firma() end

function H.Oro()
	pedirMirada()
	local o = mirada and mirada.oro
	if not o then return nil end
	local cifra = M.Oro.Cifra(o.porHora)
	local nombre = M.Oro.Nombre(o, 2)
	-- (1.7.0, E10: con los precios de tu reino y lo que más deja)
	return { titulo = nombre, minutos = max(1, floor(o.segundos / 60 + 0.5)), porHora = o.porHora, cifra = cifra,
		top = M.Oro.TextoTop(o), conPrecios = o.conPrecios, lugar = o,
		texto = o.segundos < 60 and format(L["Aquí cerca, de tu nivel. Cálculo: %s."], cifra)
			or format(L["A %s de aquí, de tu nivel. Cálculo: %s."], enMinutos(o.segundos), cifra),
		ir = function() AlfaRuta.Llevame({ map = o.map, x = o.x, y = o.y, nombre = nombre }) end }
end

-- Lo primero que falta, como lo dice el juego («Pantera joven: 7/10»).
local function loQueFalta(qid)
	local Cp = CP()
	local ok, objs = pcall(Cp.ObjetivosMision, qid)
	for _, o in ipairs(ok and type(objs) == "table" and objs or {}) do
		local t = N.Leer(o.text)
		if not N.Si(o.finished) and type(t) == "string" and t ~= "" then return t end
	end
	return nil
end

-- 1.7.9 (61): de élite o de grupo, según el juego (la misma regla del rastreador, Rs.DeGrupo).
local function deGrupo(qid)
	local Rs = M.Rastreador
	if not (Rs and type(Rs.DeGrupo) == "function") then return false end
	local ok, si = pcall(Rs.DeGrupo, { quest = qid })
	return ok and si == true
end
H.DeGrupo = deGrupo

function H.Misiones()
	pedirMirada()
	local Cp = CP()
	local out = { listas = {}, faltan = {} }
	for _, qid in ipairs(misDelDiario()) do
		local lista = Cp.ListaParaEntregar(qid) and true or false
		local m = mirada and mirada.de[qid]
		if m and m.lista ~= lista then m = nil end
		local l = lista and out.listas or out.faltan
		l[#l + 1] = { qid = qid, titulo = M.TituloMision(qid), seg = m and m.seg or I.LEJOS,
			minutos = m and m.seg and max(1, floor(m.seg / 60 + 0.5)) or nil,
			xp = m and m.xp, total = m and m.total, porHora = m and m.porHora, visto = m ~= nil, -- (1.9.5: completa, M.Rinde.DeUna)
			texto = lista and (m and m.zona and format(L["Se entrega en %s"], m.zona) or L["Lista para entregar"])
				or (not lista and (m and m.despues or loQueFalta(qid) or L["Por terminar"])) or nil,
			ir = function() AlfaRuta.LlevameMision(qid) end,
			nivel = Cp.NivelMision and Cp.NivelMision(qid) or nil, -- (1.7.9, 61)
			-- (con «Para después» su porqué ya lo dice: «De élite: mejor en grupo», «Pide grupo», «Dentro de…»)
			grupo = not lista and not (m and m.despues) and deGrupo(qid) or nil }
	end
	for _, l in pairs(out) do
		sort(l, function(a, b)
			if a.seg ~= b.seg then return a.seg < b.seg end
			return a.qid < b.qid
		end)
	end
	return out
end

-- Tu registro cambió, o el juego ya dijo cómo se llaman los enemigos: quien lo pinta, repinta.
local function luego() N.UnaSiNo("rutas.hacer", 1, emitir) end
M.AlDiario("hacer", luego)
do
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.AlNombre) == "function" then
		AD.AlNombre(function(tipo, id)
			local o = tipo == "pnj" and mirada and mirada.oro
			for _, x in ipairs(o and o.pnj or {}) do if x == id then luego() end end
		end)
	end
end

---------------------------------------------------------------------------
-- 1.7.0 (E11): «Hacer oro un rato»
---------------------------------------------------------------------------

H.RATOS = { 30, 60 }
local CIERRE_SEG = 300      -- lo menos que se aparta para ir a cerrar y vender
local VENDER_SEG = 60       -- vender, ya ahí
local SUBASTA_PARTE = 0.25  -- la subasta, solo si llegar no se come más de esta parte del rato
local NODOS_PARTE = 0.3     -- del rato de caza, lo que va a los nodos
local CAZA_MIN = 300        -- menos de esto de caza no vale la pena (s)
local OTRA_CAZA_MIN = 1200  -- con 60 min, otra caza si cada una tiene al menos esto (s)
local SEPARA = 250          -- yardas: dos cazas tan juntas son la misma
local MAX_VUELTAS = 20

function H.VueltasOro()
	local d = datos()
	if type(d.vueltasOro) ~= "table" then d.vueltasOro = {} end
	return d.vueltasOro
end

local function ahoraReal() return type(time) == "function" and time() or 0 end
local function dinero() return N.Oro and N.Oro.Dinero and N.Oro.Dinero() or nil end

-- El principio de una vuelta: se anota al instalarla.
local function anotarInicio(o)
	local l = H.VueltasOro()
	l[#l + 1] = { i = o.inicio, m = o.minutos, p = o.paradas, calculo = o.calculo }
	while #l > MAX_VUELTAS do table.remove(l, 1) end
	N.Intentar("rutas.oroInicio", N.Imprimir, format(L["Empezó tu vuelta de oro: %s, %s."], enMinutos(o.minutos * 60),
		M.Plural(o.paradas, L["%d parada"], L["%d paradas"])))
end

-- Su fin: lo que ganaste (el oro de ahora menos el del principio) y lo que mide el oro por hora.
function H.AnotarFin(o, hecha, paradas, corte)
	local l = H.VueltasOro()
	local v
	for k = #l, 1, -1 do if l[k].i == o.inicio then v = l[k] break end end
	if not v then
		v = { i = o.inicio, m = o.minutos, p = paradas, calculo = o.calculo }
		l[#l + 1] = v
	end
	v.f, v.hecha = ahoraReal(), hecha and true or false
	v.corte = hecha and "hecha" or corte or "dejada"
	local ya = dinero()
	if ya and o.dinero then v.oro = ya - o.dinero end
	local C = rawget(_G, "AlfaComercio")
	local ok, m = false, nil
	if C and type(C.OroPorHora) == "function" then ok, m = pcall(C.OroPorHora) end
	if ok and type(m) == "table" and m.porHora then v.medido = m.porHora end
	return M.VueltaOro.Cerrar(o, v)
end

-- La caza: el lugar, cuánto rato y qué decir.
local function pasoCaza(o, seg, cual)
	local top = M.Oro.TextoTop(o)
	local nota = format(L["Unos %s de caza. Cálculo: %s. Luego toca Saltar para seguir."], enMinutos(seg), M.Oro.Cifra(o.porHora))
	return pasoNota(cual or L["Cazar"], format(L["Caza aquí: %s"], M.Oro.Nombre(o)), o, top and (top .. " " .. nota) or nota)
end

-- ¿Se vende mejor en la subasta? (la cuenta única: AlfaComercio.Valor)
function H.EnSubasta(item)
	local C = rawget(_G, "AlfaComercio")
	if not (C and type(C.Valor) == "function") then return false end
	local ok, v = pcall(C.Valor, item)
	return ok and type(v) == "table" and v.donde == "subasta" or false
end
function H.MejorEnSubasta(top)
	for _, t in ipairs(top or {}) do if t.donde == "subasta" then return true end end
	return false
end
-- Dónde cerrar, desde `punto`: la casa de subastas si ahí se vende mejor y llegar no se come más de la
-- cuarta parte del rato; si no, el comerciante más cercano. -> lugar (con subasta = true|false), segundos | nil
function H.Cierre(punto, quiereSubasta, total, ceder)
	if quiereSubasta then
		local p, seg = M.CercaBuscar.Find("auction", nil, punto, ceder)
		if p and (seg or 0) <= total * SUBASTA_PARTE then p.subasta = true return p, seg end
	end
	local p, seg = M.CercaBuscar.Find("vendor", nil, punto, ceder)
	if not p then p, seg = M.CercaBuscar.Find("repair", nil, punto, ceder) end
	if p then p.subasta = false end
	return p, seg
end

-- -> { pasos, misiones = {}, fuera = {}, destinos, riesgo, titulo, texto, nombre, oro } | { porque }
function H.ArmarRato(minutos, ceder)
	ceder = ceder or function() end
	minutos = (minutos == 60) and 60 or 30
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local total = minutos * 60
	local o = M.Oro.Mejor(desde, ceder)
	if not o then return { porque = L["No encontré dónde cazar a tu nivel por aquí."] } end
	-- El cierre se busca primero (desde la caza): su viaje sale de tu rato, y la subasta solo si queda a mano.
	local cierre, viajeCierre = H.Cierre({ map = o.map, x = o.x, y = o.y }, H.MejorEnSubasta(o.top), total, ceder)
	ceder()
	local caza = total - o.segundos - max(CIERRE_SEG, min(viajeCierre or 0, total * SUBASTA_PARTE) + VENDER_SEG)
	if caza < CAZA_MIN then
		return { porque = format(L["No alcanza: el lugar más cercano para cazar está a %s."], enMinutos(o.segundos)) }
	end
	local pasos, que, partes = {}, {}, {}
	-- Los nodos, si recolectas: los que más valen, cerca de la caza.
	local nodos
	local AR = rawget(_G, "AlfaRecoleccion")
	if AR and type(AR.ParaOro) == "function" and caza >= 2 * CAZA_MIN then
		-- (sin pcall: en el juego, una tarea no puede ceder desde dentro de uno; si falla, lo dice la tarea)
		local n = AR.ParaOro({ c = o.c, wx = o.wx, wy = o.wy, mapa = o.map, nivel = I.Jugador().level }, ceder)
		if type(n) == "table" then nodos = n end
		ceder()
	end
	local productivo = caza
	local segNodos = nodos and floor(caza * NODOS_PARTE) or 0
	caza = caza - segNodos
	-- Con 60 min, otra caza (otro lugar bueno, no el mismo) si alcanza para las dos.
	local otra
	if minutos == 60 and caza >= 2 * OTRA_CAZA_MIN then
		for _, x in ipairs(o.lista or {}) do
			if x ~= o and ((x.wx - o.wx) ^ 2 + (x.wy - o.wy) ^ 2) ^ 0.5 > SEPARA and x.c == o.c then otra = x break end
		end
	end
	local segCaza = otra and floor(caza / 2) or caza
	partes[#partes + 1] = pasoCaza(o, segCaza)
	que[#que + 1] = format(L["cazar %s"], enMinutos(segCaza))
	if nodos then
		partes[#partes + 1] = pasoNota(L["Recolectar"], format(L["Recolecta: %s, en %s"], nodos.nombre or "?", nodos.zona or ""),
			{ map = nodos.mapa, x = nodos.x, y = nodos.y },
			format(L["Unos %s. Es lo que más vale de lo que puedes recolectar aquí. Luego toca Saltar para seguir."], enMinutos(segNodos)))
		que[#que + 1] = format(L["recolectar %s"], enMinutos(segNodos))
	end
	if otra then
		partes[#partes + 1] = pasoCaza(otra, segCaza, L["Cazar en otro lugar"])
		que[#que + 1] = L["otra caza"]
	end
	-- Cerrar: la subasta si lo que sueltan se vende mejor ahí; si no, el comerciante (desde la última parada).
	local ultimo = partes[#partes].objetivos[1]
	local fin = { map = ultimo.mapa, x = ultimo.x, y = ultimo.y }
	local quiere = H.MejorEnSubasta(o.top) or (nodos and nodos.valor > 0 and H.EnSubasta(nodos.item)) or false
	local p, subasta = cierre, cierre and cierre.subasta or false
	if #partes > 1 or quiere ~= subasta then
		local q = H.Cierre(fin, quiere, total, ceder)
		if q then p, subasta = q, q.subasta end
	end
	ceder()
	if p then
		local donde = p.name or (subasta and L["la casa de subastas"] or L["un comerciante"])
		local nota = L["Al cerrar su ventana, tu vuelta queda lista."]
		if subasta then nota = L["Pon a la venta lo que vale más ahí; lo demás, al comerciante."]
		elseif quiere then nota = L["La subasta queda lejos: lo que vale más ahí, guárdalo para cuando pases por una."] end
		partes[#partes + 1] = pasoNota(L["Cerrar la vuelta"], subasta and format(L["Vende en la subasta: %s"], donde) or format(L["Vende lo que juntaste: %s"], donde),
			p, nota, "cerrar")
		que[#que + 1] = subasta and L["cerrar en la subasta"] or L["cerrar con el comerciante"]
	end
	-- (el rastreador ya dice «Parada 2 de 4», en su cabecera)
	for i, s in ipairs(partes) do pasos[i] = s end
	local destinos = destinosDe(pasos)
	-- 1.7.1 (U3), para decir al final cómo salió (VueltaOro.lua): el oro por hora de los lugares de caza, lo que se va
	-- en la ida y en cerrar, y lo que se vende mejor en la subasta (eso no llega como oro al cerrar).
	local guardar, ya = {}, {}
	local function anotarSubasta(id) if id and not ya[id] then ya[id] = true guardar[#guardar + 1] = id end end
	for _, l in ipairs({ o, otra }) do
		for _, t in ipairs(l.top or {}) do if t.donde == "subasta" then anotarSubasta(t.id) end end
	end
	if nodos and H.EnSubasta(nodos.item) then anotarSubasta(nodos.item) end
	return { pasos = pasos, misiones = {}, fuera = {}, destinos = destinos, riesgo = riesgo(destinos),
		nombre = L["Tu vuelta de oro"],
		titulo = format(L["%s de oro, %s"], enMinutos(total), M.Plural(#pasos, L["%d parada"], L["%d paradas"])),
		texto = concat(que, " \194\183 "),
		oro = { minutos = minutos, paradas = #pasos, calculo = o.porHora, guardar = guardar,
			ritmo = otra and (o.porHora + otra.porHora) / 2 or o.porHora, crudo = otra and (o.crudo + otra.crudo) / 2 or o.crudo, ida = o.segundos, cierre = total - o.segundos - productivo } }
end

-- Al acabarse el rato: un aviso para ir a cerrar (si sigues a media vuelta).
local function alAcabarRato()
	local r = ruta()
	local va = H.Ruta()
	if not (r and r.oro and va and va.i < va.total) then return end
	M.Aviso(L["Se acabó tu rato de oro"], L["Ve a cerrar: vende lo que juntaste."], {
		icono = "ic-oro", tono = "info", acciones = { { texto = L["Ir a cerrar"], alClic = function()
			local a = laMia()
			if not a then return end
			for k = (M.Guia.PasoVivo() or 1), #a.pasos - 1 do M.Guia.Omitir(k) end
		end } } })
end
-- Lo que queda del rato de una vuelta de oro, en segundos | nil (no vas en una, o ya se acabó). 1.7.0: el reloj del
-- recuadro (Hora.Estimado).
function H.FaltaRato()
	local r = laMia() and ruta()
	if not (r and r.oro and r.oro.inicio) then return nil end
	local falta = r.oro.inicio + r.oro.minutos * 60 - ahoraReal()
	return falta > 0 and falta or nil
end
local function relojRato()
	local r = ruta()
	if not (r and r.oro and r.oro.inicio) then return end
	local falta = r.oro.inicio + r.oro.minutos * 60 - ahoraReal()
	if falta > 0 then N.Una("rutas.oroRato", falta, alAcabarRato) else alAcabarRato() end
end
N.AlConectar(function() N.Despues(6, relojRato) end)

function H.Rato(minutos)
	minutos = (minutos == 60) and 60 or 30
	if enCombate() then
		M.TrasPelea(L["Tu vuelta de oro"], "hacerRato", function()
			local ok, por = H.Rato(minutos)
			if not ok and por then alFallar(por) end
		end, "hago")
		return false
	end
	T.Lanzar("hacer:rato", function(ceder) return H.ArmarRato(minutos, ceder) end, function(res)
		if not (res and res.pasos) then return alFallar(res and res.porque or L["No pude armar tu ruta. Prueba otra vez."]) end
		local function salir()
			res.oro.inicio, res.oro.dinero = ahoraReal(), dinero()
			M.VueltaOro.Empezar(res.oro)
			instalarLuego(res, function(ok, por)
				if not ok then return alFallar(por) end
				anotarInicio(res.oro)
				M.VueltaOro.Vigilar()
				relojRato()
			end)
		end
		-- Con peligro en el camino, primero lo dice (Peligro.lua).
		local r = res.riesgo
		if r and type(AlfaRuta.AvisarRiesgo) == "function" then
			local ok, aviso = pcall(AlfaRuta.AvisarRiesgo, r, { clave = "hacerRato:" .. tostring(r.zona), seguir = salir,
				otra = function() alFallar(L["A tu nivel no tengo otra vuelta por aquí: prueba desde otra zona."]) end })
			if ok and aviso then return end
		end
		salir()
	end)
	return true
end

-- Para el banco.
function H.Olvidar() mirada, plan, armando, empezar, intento = nil, nil, nil, false, -1e9 end
function H.Mirada() return mirada end

-- Para Ajustar.lua (la ruta en marcha).
-- 1.9.3: el nombre de la que va (la tanda conserva el suyo cuando se acomoda).
local function nombreRuta()
	local r = ruta()
	return r and (r.tanda and L["Tu tanda"] or r.dia40 and (r.dia40 == "completo" and L["Tu día del 40"] or L["Junta para tu montura"])) or L["Tu ruta"]
end
H._ = { ID = ID, nombre = nombreRuta, ruta = ruta, laMia = laMia, parteEntrega = parteEntrega, misDelDiario = misDelDiario, loQueTraes = loQueTraes, enMinutos = enMinutos, repartir = repartir,
	instalarLuego = instalarLuego, destinosDe = destinosDe, alFallar = alFallar, -- (1.9.3: Tanda.lua)
	parteMandado = parteMandado, pasoNota = pasoNota, marcar = marcar, -- (1.9.4: Dia40.lua)
	porTomar = porTomar, -- (1.9.5: DeCamino.lua)
	CERCA_SEG = CERCA_SEG, MANDADO_SEG = MANDADO_SEG, emitir = emitir }

AlfaRuta.Hacer = H
