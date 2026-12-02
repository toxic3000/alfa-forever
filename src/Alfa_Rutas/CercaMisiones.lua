-- Alfa - Rutas: «Misiones para ti» en Buscar cerca (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.9 (R20)
--
-- Las misiones que puedes tomar ya, de quien las da más cerca de ti. Sale de
-- los datos propios de Alfa (AlfaDatos: quién da cada misión y dónde está; el
-- nivel, la raza, la clase, las previas, las excluyentes y las que solo se
-- toman con otra en tu registro: AD.Elegible) y de lo que dice el juego (tu
-- nivel, las que ya hiciste y las que llevas). Nada de webs.
--
-- Lo pesado se arma una vez y en pedazos (nunca en combate): el índice al revés
-- de los datos (AD.PrepararIndices, en lotes) y un mapa propio de dónde está
-- cada uno que da misiones, por continente (DE_UNA por cuadro). Cada consulta
-- mira solo a los de tu continente a menos de RADIO yardas (los más cercanos
-- primero) y se guarda un rato o hasta que te mueves.
--
--   CercaMisiones.Lista() -> { { qid, titulo, nivel, ref, lugar = { map, x, y }, segundos, zona, quien } } | nil, motivo
--       motivo: "combate" | "datos" | "armando" | "lugar"
--   CercaMisiones.Ir(e) -> bool           la flecha a quien la da
--   CercaMisiones.Filas() -> las filas de la página de Buscar cerca
--   CercaMisiones.Nota() -> la línea de la portada («3 cerca de ti»)
--   CercaMisiones.Olvidar()               (el banco)

local ADDON, M = ...
local L, N = M.L, M.N

local CM = {}
M.CercaMisiones = CM

local type, ipairs, pairs, tonumber, pcall = type, ipairs, pairs, tonumber, pcall
local floor, sqrt, sort, format = math.floor, math.sqrt, table.sort, string.format

CM.RADIO = 2500    -- yardas: más lejos que esto ya no es «cerca»
CM.TOPE = 8        -- filas como mucho
CM.DE_UNA = 150    -- dadores por cuadro al armar el mapa
CM.VIGENTE = 30    -- segundos que vale una lista
CM.MOVIDO = 60     -- o hasta que te mueves estas yardas
CM.CANDIDATOS = 40 -- dadores (los más cercanos) que se miran por consulta

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function ahora() return GetTime and GetTime() or 0 end
local function secreto(v) return N.Secreto and N.Secreto(v) or false end

-- El mapa propio: porContinente[c] = { { ref, wx, wy }, ... } (todos los puntos de cada dador).
local mapa, armando, oyentes = nil, nil, {}
local lista, listaEn, listaDe = nil, -1e9, nil

function CM.Olvidar()
	mapa, armando, oyentes = nil, nil, {}
	lista, listaEn, listaDe = nil, -1e9, nil
end

local function avisar()
	local l = oyentes
	oyentes = {}
	for _, fn in ipairs(l) do pcall(fn) end
end

local function armarMapa(AD, fn)
	if mapa then return true end
	if type(fn) == "function" then oyentes[#oyentes + 1] = fn end
	if armando then return false end
	local refs = AD.ConRol("da")
	armando = { i = 0, refs = refs, por = {} }
	local function paso()
		local t = armando
		if not t then return end
		if enCombate() then N.Despues(1, paso) return end
		local hasta = math.min(#t.refs, t.i + CM.DE_UNA)
		for k = t.i + 1, hasta do
			local ref = t.refs[k]
			for _, p in ipairs(AD.Mundo(ref) or {}) do
				local c = p.c
				if c then
					local l = t.por[c]
					if not l then l = {} t.por[c] = l end
					l[#l + 1] = { ref, p.wx, p.wy }
				end
			end
		end
		t.i = hasta
		if hasta >= #t.refs then
			mapa, armando = t.por, nil
			avisar()
		else
			N.Despues(0, paso)
		end
	end
	N.Despues(0, paso)
	return false
end
CM.ArmarMapa = armarMapa

-- Tu lugar en el mundo: c, wx, wy | nil
local function dondeEstoy()
	local Cl = N.Cliente
	local c, x, y
	if Cl and Cl.PosicionJugador then
		local ok
		ok, c, x, y = pcall(Cl.PosicionJugador)
		if not ok then return nil end
	end
	if c and type(x) == "number" and type(y) == "number" then return c, x, y end
	return nil
end

local function enRegistro(qid)
	local Cl = N.Cliente
	return Cl and Cl.EnMision and Cl.EnMision(qid) and true or false
end

local function titulo(AD, qid)
	local t = AD.Nombre and AD.Nombre("mision", qid)
	if type(t) == "string" and t ~= "" and not secreto(t) then return t end
	return M.TituloMision(qid)
end

-- El punto de quien la da más cerca de ti en un mapa: { map, x, y } | nil
local function lugarDe(AD, ref, c, x, y)
	local mejor, dm
	for _, l in ipairs(AD.Lugares(ref) or {}) do
		if l.c == c and l.map then
			local d = (l.wx - x) ^ 2 + (l.wy - y) ^ 2
			if not dm or d < dm then mejor, dm = l, d end
		end
	end
	return mejor
end

local function pedirRepintar()
	if M.Cerca and M.Cerca.Repintar then M.Cerca.Repintar() end
end

-- -> lista | nil, motivo
function CM.Lista()
	local c, x, y = dondeEstoy()
	if not c then return nil, "lugar" end
	if lista and ahora() - listaEn < CM.VIGENTE and listaDe and listaDe.c == c
		and (listaDe.x - x) ^ 2 + (listaDe.y - y) ^ 2 <= CM.MOVIDO * CM.MOVIDO then
		return lista
	end
	if enCombate() then return lista, lista and nil or "combate" end
	local AD = M.Datos()
	if not (AD and AD.PrepararIndices and AD.ConRol and AD.DaMisiones and AD.Elegible and AD.Mundo) then return nil, "datos" end
	-- El índice al revés (quién da qué) y el mapa propio, en lotes; al terminar, se repinta.
	-- (sin pasar el aviso si ya está listo: PrepararIndices lo llamaría al momento)
	if not (AD.IndicesListos and AD.IndicesListos()) then
		AD.PrepararIndices(pedirRepintar)
		if not (AD.IndicesListos and AD.IndicesListos()) then return nil, "armando" end
	end
	if not armarMapa(AD, pedirRepintar) then return nil, "armando" end
	-- Los dadores de tu continente, los más cercanos primero.
	local cerca = {}
	for _, p in ipairs(mapa[c] or {}) do
		local d = sqrt((p[2] - x) ^ 2 + (p[3] - y) ^ 2)
		if d <= CM.RADIO then cerca[#cerca + 1] = { ref = p[1], d = d } end
	end
	sort(cerca, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.ref < b.ref end)
	local nivel = UnitLevel and N.LeerNumero and N.LeerNumero(UnitLevel("player")) or nil
	local gris = nivel and AD.NivelGris and AD.NivelGris(nivel) or 0
	local out, vistas, vistosRef = {}, {}, {}
	for i = 1, #cerca do
		if #out >= CM.TOPE or i > CM.CANDIDATOS * 3 then break end
		local e = cerca[i]
		if not vistosRef[e.ref] then
			vistosRef[e.ref] = true
			for _, qid in ipairs(AD.DaMisiones(e.ref) or {}) do
				if not vistas[qid] and #out < CM.TOPE then
					vistas[qid] = true
					local m = AD.Mision(qid)
					local ok = m and not enRegistro(qid) and AD.Elegible(qid)
					-- Ni grises (dan poco) ni las de otra facción (Elegible mira la raza).
					if ok and not (m.nivel and m.nivel > 0 and m.nivel <= gris) then
						local l = lugarDe(AD, e.ref, c, x, y)
						if l then
							out[#out + 1] = { qid = qid, titulo = titulo(AD, qid), nivel = m.nivel, ref = e.ref,
								lugar = { map = l.map, x = l.x, y = l.y }, segundos = floor(M.SegundosRecta(e.d) + 0.5), -- (1.5.5, NAV11: la cuenta de N.Viaje)
								zona = M.Zona(l.map), quien = e.ref > 0 and AD.Nombre and AD.Nombre("pnj", e.ref) or nil }
						end
					end
				end
			end
		end
	end
	lista, listaEn, listaDe = out, ahora(), { c = c, x = x, y = y }
	return out
end

function CM.Ir(e)
	if type(e) ~= "table" or not e.lugar then return false end
	local V = N.Viaje
	if not (V and type(V.Destino) == "function") then return false end
	local nombre = e.quien or e.titulo
	local ok, t = pcall(V.Destino, e.lugar.map, e.lugar.x, e.lugar.y, nombre)
	if not (ok and t) then return false end
	if type(V.Empezar) == "function" then pcall(V.Empezar, t, nombre, L["Misiones para ti"]) end
	M.Empezar()
	M.Aviso(L["Misiones para ti"], format(L["Vamos por «%s»: sigue la flecha."], e.titulo), { icono = "ic-misiones" })
	return true
end

local MOTIVO = {
	combate = "Después del combate",
	datos = "Faltan los datos del mundo",
	armando = "Buscando…",
	lugar = "En una instancia: al salir te digo",
}

function CM.Nota()
	local l = lista
	if l and ahora() - listaEn < CM.VIGENTE then
		if #l == 0 then return L["Ninguna cerca por ahora"] end
		return format(L["%d cerca de ti"], #l)

	end
	return L["Las que puedes tomar ya"]
end

function CM.Filas()
	local l, motivo = CM.Lista()
	local out = {}
	if not l then
		out[#out + 1] = { nombre = L[MOTIVO[motivo] or "Buscando…"], icono = "ic-misiones", corta = true }
		return out
	end
	if #l == 0 then
		out[#out + 1] = { nombre = L["Ninguna cerca por ahora"], icono = "ic-misiones",
			nota = L["Sube de nivel o prueba en otra zona: te digo las que puedes tomar ya."] }
		return out
	end
	for _, e in ipairs(l) do
		local partes = {}
		if e.nivel and e.nivel > 0 then partes[#partes + 1] = format(L["Nivel %d"], e.nivel) end
		if e.quien then partes[#partes + 1] = e.quien end
		if e.zona then partes[#partes + 1] = e.zona end
		partes[#partes + 1] = e.segundos < 60 and L["a menos de un minuto"] or format(L["a unos %s"], M.Minutos(e.segundos))
		out[#out + 1] = { nombre = e.titulo, icono = "ic-misiones", nota = table.concat(partes, "  \194\183  "),
			accion = function() CM.Ir(e) end }
	end
	return out
end
