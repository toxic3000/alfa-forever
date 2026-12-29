-- Alfa - Rutas: las misiones que te faltan para llegar a otra (1.7.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Alguien de tu grupo te comparte una misión y el juego dice que no, porque antes pide otras. Cuáles, no lo dice. Alfa
-- sí: las saca de sus datos (Disponible.lua), en orden y con sus propias previas, y las hace un plan («Llegar a X»,
-- Planes.lua) que lleva la cuenta misión por misión, con su guía paso a paso en el recuadro (Recoger.lua). El plan y su
-- guía son una sola cosa: el recuadro dice el nombre del plan y su cuenta, y cada misión sale una vez. Al quedar solo
-- ella, Alfa dice que ya la puedes tomar y, si alguien de tu grupo la lleva, se la pides de un clic.
--
-- Sale en cuatro lugares: el aviso, cuando el juego no te deja tomarla; la sugerencia del recuadro, si alguien de tu
-- grupo lleva una que aún no puedes tomar; «Lo que lleva tu grupo», en Mis misiones; y «Lo que pide antes», en su ficha.
--
--   Pv.Plan(qid) -> plan | false, sinDecir, guia (2.0.0: sin plan, pero sí armó la guía de siempre)
--                                    arma (o retoma) el plan para llegar a ella, lo sigues y abre su guía
--   Pv.DeLaGuia(id) -> plan | nil       el plan que sigues, si la guía `id` es la suya
--   Pv.Que(qid) -> "ya" | "faltan" | "nivel" | "no" | "nose", { previas = { qid... }, nivel, texto }
--   Pv.DelGrupo() -> { { qid, titulo, que, previas, quien, completo } }   lo que lleva tu grupo y tú no (Pagina.lua)
--   Pv.Aviso() -> el aviso del recuadro | nil
--   Pv.AlPlan(pl, m) -> título, texto, opciones | nil      (Planes.lua: solo queda ella)
--   Pv.AlTerminar(pl)                   (Planes.lua) de vuelta al plan que seguías antes
--   Pv.NoPudo(titulo, quien)            el juego no te dejó tomar la que te compartieron
--   Pv.ConQuien(qid) -> texto | nil     (1.7.7, 5) «También la lleva Ana»: quién de tu grupo la lleva, use o no Alfa
--
-- 1.7.7 (5 y 12): lo que lleva tu grupo ya no sale solo de otro Alfa: de quien no lo usa, lo dice el juego
-- (RutaGrupo.QuienLleva, con su pregunta de control), y «Pedírsela» le llega por el chat del grupo con tu clic.

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local Pv = {}
M.Previas = Pv

local type, ipairs, pairs, pcall, tonumber = type, ipairs, pairs, pcall, tonumber
local format, concat = string.format, table.concat

local MAX_PREVIAS = 12 -- una cadena más larga no se ofrece sola (pedida por ti, sí)
local MAX_FILAS = 8
local CITADAS = 3

local function CP() return N.Cliente end
local function RG() return M.RutaGrupo end
local function enRegistro(q) local C = CP() return C and C.EnMision and C.EnMision(q) or false end
local function enCombate() return M.Grupo and M.Grupo.EnPelea and M.Grupo.EnPelea() or false end

function Pv.Que(qid) return M.Disp.Faltan(qid) end

-- «A», «B», «C» y 2 más
local function citar(ids)
	local t = {}
	for i, q in ipairs(ids) do
		if i > CITADAS and #ids > CITADAS + 1 then
			t[#t + 1] = format(L["y %d más"], #ids - CITADAS)
			break
		end
		t[#t + 1] = M.Citar(M.TituloMision(q))
	end
	return concat(t, ", ")
end

---------------------------------------------------------------------------
-- El plan
---------------------------------------------------------------------------

-- Cada previa, en orden; el nivel que falte, justo antes de la que lo pide; y al final, ella.
local function metas(qid, des)
	local C = CP()
	local alcanzado = M.num(UnitLevel and UnitLevel("player"), 1)
	local out, usadas = {}, {}
	for _, q in ipairs(des.cadena) do
		local ok, motivo, info = M.Disp.Estado(q, { usadas = usadas, nivel = alcanzado })
		local pide = not ok and motivo == "nivel" and tonumber(info.nivel)
		if pide and pide > alcanzado then
			out[#out + 1] = { tipo = "nivel", nivel = pide }
			alcanzado = pide
		end
		local t = C and C.TituloMision and C.TituloMision(q)
		out[#out + 1] = { tipo = "mision", quest = q, verbo = "hacer", titulo = type(t) == "string" and t ~= "" and t or nil }
		usadas[q] = true
	end
	return out
end

local function planDe(qid)
	for _, pl in ipairs(M.Planes.Lista()) do if pl.mision == qid then return pl end end
	return nil
end

-- El plan que ya tenías para ella: lo cumplido se queda, y lo que falta se pone como está ahora.
local function alDia(pl, nuevas)
	local Pl = M.Planes
	local quedan, estan = {}, {}
	for _, m in ipairs(pl.metas) do
		if Pl.EstaHecha(pl, m) or Pl.Estado(m) then
			quedan[#quedan + 1] = m
			if m.quest then estan[m.quest] = true end
		end
	end
	for _, m in ipairs(nuevas) do
		if not (m.quest and estan[m.quest]) then quedan[#quedan + 1] = Pl.NuevaMeta(m) end
	end
	pl.metas = quedan
end

function Pv.Plan(qid)
	qid = tonumber(qid)
	if not qid then return false, true end
	local D, Pl = M.Disp, M.Planes
	if not D.Cargar() then
		-- 1.7.8 (sin ciclo): solo espera si es por la pelea; sin datos fuera de pelea (el paquete
		-- falta o no cargó) se volvía a pedir al momento sin fin, con un aviso por vuelta.
		if not (InCombatLockdown and InCombatLockdown()) then return false, true end
		M.Aviso(L["Espera al final del combate"], L["Alfa busca lo que te falta cuando termines de pelear."], { icono = "ic-info", tono = "neutro" })
		N.FueraDeCombate("rutas.previas", function() Pv.Plan(qid) end)
		return false
	end
	local que = D.Faltan(qid)
	-- (sin nada antes, o sin saberlo, o imposible: la guía de siempre, que lo dice)
	if que ~= "faltan" and que ~= "nivel" then
		return false, false, M.Recoger.Desbloquear(qid)
	end
	local des = D.Desbloquear(qid)
	local lista = metas(qid, des)
	local pl = planDe(qid)
	if pl then
		alDia(pl, lista)
	else
		pl = Pl.Nuevo(nil, lista)
		pl.mision = qid
	end
	Pl.NombrePlan(pl)
	-- El plan que seguías vuelve al terminar este.
	local antes = Pl.Activo()
	if antes and antes.id ~= pl.id and not antes.mision and Pl.Actual(antes, true) then M.Personaje().planVuelta = antes.id end
	Pl.Seguir(pl.id, true)
	local previas = {}
	for i = 1, #des.cadena - 1 do previas[i] = des.cadena[i] end
	M.Recoger.Desbloquear(qid, nil, {
		titulo = format(L["Plan en marcha: %s"], Pl.NombrePlan(pl)),
		texto = #previas > 0 and format(L["Antes: %s"], citar(previas)) or D.Texto("nivel", { nivel = des.nivel }),
	})
	return pl
end

-- La guía «desbloquear» abierta y el plan que sigues son lo mismo: su misión.
function Pv.DeLaGuia(id)
	if not (type(id) == "string" and M.Guias.Especial(id) == "desbloquear") then return nil end
	local pl = M.Planes and M.Planes.Activo()
	local q = pl and pl.mision
	return q and M.Personaje().desbloqueando == q and pl or nil
end

---------------------------------------------------------------------------
-- Lo que lleva tu grupo y tú no
---------------------------------------------------------------------------

function Pv.DelGrupo()
	local out, vistas = {}, {}
	local G = RG()
	local function sumar(lista, que)
		for _, c in ipairs(lista) do
			for _, q in ipairs(c.ids) do
				if not vistas[q] and #out < MAX_FILAS then
					vistas[q] = true
					local _, d = Pv.Que(q)
					out[#out + 1] = { qid = q, titulo = M.TituloMision(q), que = que, previas = d.previas or {}, quien = c.nombre, completo = c.completo }
				end
			end
		end
	end
	if G then
		sumar(G.QueLleva(true), "ya") -- (1.7.7, 12: también lo que el juego dice de quien no usa Alfa)
		sumar(G.LeFaltan(), "faltan")
	end
	return out
end

-- Quién de tu grupo lleva esa misión: { nombre, completo } | nil
-- 1.7.7 (5): si nadie con Alfa la lleva, lo que diga el juego.
function Pv.QuienLleva(qid)
	local G = RG()
	for _, c in ipairs(G and G.QueLleva(true) or {}) do
		for _, q in ipairs(c.ids) do if q == qid then return c end end
	end
	local l = G and G.Llevan and G.Llevan(qid)
	return l and l[1] or nil
end

-- 1.7.7 (5): «También la lleva Ana» | «También la llevan Ana y Leo» | nil (nadie, o no se sabe)
local MAX_NOMBRES = 3
function Pv.ConQuien(qid)
	local G = RG()
	local l = G and G.Llevan and G.Llevan(qid) or {}
	if #l == 0 then return nil end
	if #l == 1 then return format(L["También la lleva %s"], l[1].nombre) end
	local nombres = {}
	for i = 1, math.min(#l, MAX_NOMBRES) do nombres[i] = l[i].nombre end
	if #l > MAX_NOMBRES then return format(L["También la llevan %s y %d más"], concat(nombres, ", "), #l - MAX_NOMBRES) end
	local ultimo = table.remove(nombres)
	return format(L["También la llevan %s y %s"], concat(nombres, ", "), ultimo)
end

local dichas = {} -- qid -> true: ya se dijo en esta sesión (con el aviso, o la cerraste)
function Pv.Olvidar() dichas = {} end -- (para el banco)

local function menuFaltan(dueno, c)
	local op = {}
	for i, q in ipairs(c.ids) do
		if i > MAX_FILAS then break end
		local _, d = Pv.Que(q)
		op[i] = { valor = q, icono = "ic-misiones",
			texto = M.TituloMision(q) .. "  \194\183  " .. M.Plural(#d.previas, L["falta %d antes"], L["faltan %d antes"]) }
	end
	K.Menu(dueno, op, nil, function(q) Pv.Plan(q) end, 280)
end

function Pv.Aviso()
	local G = RG()
	if not G or enCombate() then return nil end
	for _, c in ipairs(G.LeFaltan()) do
		local ids = {}
		for _, q in ipairs(c.ids) do
			local _, d = Pv.Que(q)
			if not dichas[q] and #d.previas <= MAX_PREVIAS then ids[#ids + 1] = q end
		end
		if #ids > 0 then
			local function ya() for _, q in ipairs(ids) do dichas[q] = true end end
			local d = { tono = "acento", icono = "ic-manada", cerrar = ya,
				menu = { { valor = function() N.PonerAjuste(M.ID .. ".sugerirRutaGrupo", false) end,
					texto = L["No sugerir rutas de mi grupo"], icono = "ic-cerrar" } } }
			if #ids == 1 then
				local _, f = Pv.Que(ids[1])
				d.titulo = format(L["%s lleva %s y aún no la puedes tomar"], c.nombre, M.Citar(M.TituloMision(ids[1])))
				d.texto = format(L["Antes: %s"], citar(f.previas))
				d.uno = { L["Hacer lo que falta"], function() ya() Pv.Plan(ids[1]) end }
			else
				d.titulo = format(L["%s lleva %d misiones que aún no puedes tomar"], c.nombre, #ids)
				d.texto = L["Elige una y Alfa te arma el plan con las que pide antes."]
				d.uno = { L["Ver qué me falta"], function(b) menuFaltan(b, { ids = ids }) end }
			end
			return d
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- El plan avanza (Planes.lua)
---------------------------------------------------------------------------

-- Solo queda ella: ya la puedes tomar.
function Pv.AlPlan(pl, m)
	local q = pl and pl.mision
	if not (q and m and m.quest == q) or enRegistro(q) then return nil end
	local c = Pv.QuienLleva(q)
	local texto = c and format(L["%s la lleva: pídesela y háganla juntos."], c.nombre) or L["Hiciste todo lo que pedía antes. La flecha te lleva con quien la da."]
	return format(L["Ya puedes tomar %s"], M.Citar(M.TituloMision(q))), texto,
		{ lobo = "aullando", accion = c and { texto = L["Pedírsela"], alClic = function() RG().Pedir(c.completo, { q }) end } or nil }
end

function Pv.AlTerminar(pl)
	local P = M.Personaje()
	local id = P.planVuelta
	if not (pl and pl.mision) then return end
	P.planVuelta = nil
	N.Despues(2, function()
		local Pl = M.Planes
		local a = Pl.Activo()
		if not (a and a.id == pl.id) then return end
		if id and Pl.De(id) then Pl.Seguir(id, true)
		-- 1.9.1: sin otro al cual volver, este se suelta solo (antes se quedaba en «Ahora sigues», ya terminado)
		elseif Pl.Terminado(a) then Pl.Dejar() end
	end)
end

---------------------------------------------------------------------------
-- El juego no te dejó tomar la que te compartieron
---------------------------------------------------------------------------

-- De varias con el mismo nombre (una cadena entera se llama igual), la que menos te pide.
local function elegir(ids, titulo)
	local mejor, cuantas
	for _, q in ipairs(ids) do
		if M.TituloMision(q) == titulo then
			local que, d = Pv.Que(q)
			if que == "faltan" and (not mejor or #d.previas < cuantas) then mejor, cuantas = q, #d.previas end
		end
	end
	return mejor
end

-- 1. Lo que lleva tu grupo (quien usa Alfa).
local function porGrupo(titulo)
	local ids = {}
	for _, c in ipairs(RG().LeFaltan()) do for _, q in ipairs(c.ids) do ids[#ids + 1] = q end end
	return elegir(ids, titulo)
end

-- 2. Lo que el juego sabe de esa persona (en una tarea: son miles de misiones).
-- 1.7.7 (5): con la misma pregunta de todos (RutaGrupo.QuienLleva: su guarda y su pregunta de control).
local function porElJuego(quien, ceder)
	local G = RG()
	local fn = G and G.QuienLleva
	local AD = rawget(_G, "AlfaDatos")
	if type(fn) ~= "function" or not (AD and AD.Cada) then return {} end
	local u
	for _, m in ipairs(RG().Miembros()) do if m.corto == quien or m.completo == quien then u = m.u end end
	if not u then return {} end
	local todas, ids = {}, {}
	AD.Cada("misiones", function(q) todas[#todas + 1] = q end)
	ceder()
	for i, q in ipairs(todas) do
		if fn(u, q, true) == true then ids[#ids + 1] = q end
		if #ids > 60 then return {} end -- (dice que sí a todo: no sabe)
		if i % 100 == 0 then ceder() end
	end
	return ids
end

-- 3. El buscador de la Enciclopedia, con los nombres del juego.
local function porNombre(titulo)
	local E = rawget(_G, "AlfaEnciclopedia")
	if not (type(E) == "table" and type(E.Resultados) == "function") then return nil end
	local ok, lista = pcall(E.Resultados, "mision", titulo, 12)
	if not (ok and type(lista) == "table") then return nil end
	local ids = {}
	for _, r in ipairs(lista) do if r.title == titulo then ids[#ids + 1] = r.id end end
	return elegir(ids, titulo)
end

local function decir(qid, quien)
	if dichas["aviso:" .. qid] then return end
	dichas["aviso:" .. qid], dichas[qid] = true, true
	local _, d = Pv.Que(qid)
	local n, nombre = #d.previas, M.Citar(M.TituloMision(qid))
	M.Aviso(n == 1 and format(L["Te falta 1 misión para %s"], nombre) or format(L["Te faltan %d misiones para %s"], n, nombre),
		format(L["Antes: %s"], citar(d.previas)), { icono = "ic-misiones", duracion = 20,
			accion = { texto = L["Hacer lo que falta"], alClic = function() Pv.Plan(qid) end } })
	if M.Rastreador then M.Rastreador.Luego() end
end

function Pv.NoPudo(titulo, quien)
	if type(titulo) ~= "string" or titulo == "" or N.Ajuste(M.ID .. ".rutaGrupo") == false then return end
	N.FueraDeCombate("rutas.previas.noPudo", function()
		if not M.Disp.Cargar() then return end
		local q = porGrupo(titulo)
		if q then return decir(q, quien) end
		local function intento(n)
			M.Tareas.Lanzar("previas", function(ceder) return porElJuego(quien, ceder) end, function(ids)
				local m = elegir(ids or {}, titulo) or porNombre(titulo)
				if m then decir(m, quien) elseif n < 3 then N.Despues(2, function() intento(n + 1) end) end
			end)
		end
		intento(1)
	end)
end

-- Lo dice el chat del sistema o la línea de errores, según el cliente: el mismo texto del juego, en tu idioma.
local TEXTOS = { "ERR_QUEST_PUSH_PREREQUISITE_TO_RECIPIENT_S", "ERR_QUEST_PUSH_INVALID_TO_RECIPIENT_S" }
local function oir(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	for _, g in ipairs(TEXTOS) do
		local molde = type(rawget(_G, g)) == "string" and N.MoldeSistema(g, "Alfa_Rutas/Previas.lua")
		if molde then
			local quien, titulo = msg:match(molde)
			if titulo then return Pv.NoPudo(titulo, quien) end
		end
	end
end
Pv.Oir = oir -- (para el banco)
N.AlSistema("rutas.previas", oir)
local function linea(_, _, msg) if IsInGroup and IsInGroup() then oir(msg) end end
N.Evento("UI_ERROR_MESSAGE", linea)
N.Evento("UI_INFO_MESSAGE", linea)
