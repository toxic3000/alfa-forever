-- Alfa - Rutas: el circuito de la zona (toxic3000 / La Jauría). GPL-3.0.
-- 1.3.0
--
-- Todas las misiones de la zona donde estás, en el mejor orden: las que
-- llevas (lo que falta y su entrega) y las que puedes tomar aquí (tomarla,
-- hacerla y entregarla). El orden es el de todas las rutas de Alfa, el que menos
-- tarda (1.7.0: Cerrar.lua, Cr.EnOrden; antes, uno propio en línea recta). Se
-- instala como guía del motor («Circuito de <zona>», Guias.IdEspecial("circuito")):
-- el rastreador la muestra y la flecha la lleva, paso por paso. Ajuste rutas.circuito.
--
--   Circuito.Armar(alTerminar(def | nil, motivo, n))
--   Circuito.Ahora()                arma, instala y abre la guía

local ADDON, M = ...
local L, N = M.L, M.N
local I = M.Indice
local Ci = {}
M.Circuito = Ci

N.Fabrica(M.ID, { circuito = true })

local type, ipairs, pairs, tonumber = type, ipairs, pairs, tonumber
local format = string.format

local MAX_TOMAR = 12   -- misiones nuevas que entran como mucho

local function CP() return N.Cliente end
local function CX() return M.BD end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function encendido() return N.Ajuste(M.ID .. ".circuito") ~= false end

---------------------------------------------------------------------------
-- Las misiones de la zona
---------------------------------------------------------------------------

local function enMapa(p, map) return p and p.map == map end

local function partes(idx, desde, ceder)
	local Cp, C = CP(), CX()
	local map = desde.map
	local out, usadas = {}, {}
	-- Las que llevas: lo que falta o su entrega, aquí.
	for _, qid in ipairs(Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}) do
		local q = C.Mision(qid)
		local pm = q and I.PasosMision(q, desde, ceder)
		if pm and not pm.dentro and not pm.sinCargar then
			pm.q = q
			pm.listo = Cp.ListaParaEntregar and Cp.ListaParaEntregar(qid) or false
			local aqui = enMapa(pm.fin, map) or (not pm.listo and enMapa(pm.objetivo, map))
			if aqui then
				out[#out + 1] = pm
				usadas[qid] = true
			end
		end
		ceder()
	end
	-- Las que puedes tomar aquí: las más cerca primero.
	if idx then
		local p = I.Jugador()
		local nivel = p.level
		local techo = nivel + M.num(N.Ajuste(M.ID .. ".margen"), 2)
		local evitar = N.Ajuste(M.ID .. ".evitarGrupo") ~= false
		local nuevas = {}
		for k, e in ipairs(idx.lista) do
			if not usadas[e.id] and e.lvl <= techo and e.lvl >= nivel - 5 and I.Disponible(e, {}, nivel) and not I.EnRegistro(e.id) then
				local dador = I.Puntos(e, desde, p)
				if enMapa(dador, map) then nuevas[#nuevas + 1] = { e = e, d = I.Viaje(desde, dador) } end
			end
			if k % 25 == 0 then ceder() end
		end
		table.sort(nuevas, function(a, b) return a.d < b.d end)
		local n = 0
		for _, c in ipairs(nuevas) do
			if n >= MAX_TOMAR then break end
			local q = C.Mision(c.e.id)
			local pm = q and I.PasosMision(q, desde, ceder)
			if pm and not pm.dentro and not pm.sinCargar and not (evitar and pm.grupo) and pm.aceptar and enMapa(pm.fin, map) then
				pm.q = q
				out[#out + 1] = pm
				n = n + 1
			end
			ceder()
		end
	end
	return out
end
Ci.Partes = partes

function Ci.Armar(alTerminar)
	if not encendido() then return alTerminar(nil, "apagado") end
	if enCombate() then return alTerminar(nil, "combat") end
	local desde = M.Aqui()
	if not (desde and desde.map) then return alTerminar(nil, "lugar") end
	local ok, motivo = I.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	I.Pedir(function(idx)
		M.Tareas.Lanzar("circuito:armar", function(ceder)
			local lista = partes(idx, desde, ceder)
			if #lista == 0 then return { n = 0 } end
			return { pasos = (M.Cerrar.EnOrden(lista, desde, ceder, { cupo = M.Cupo() })), n = #lista }
		end, function(res)
			if not (res and res.pasos and #res.pasos > 0) then return alTerminar(nil, "vacio", 0) end
			local zona = M.Zona(desde.map) or L["tu zona"]
			M.Plan.Anotar(res.pasos[1], format(res.n == 1 and L["%d misión de %s en el mejor orden: tomarla, hacerla y entregarla."]
				or L["%d misiones de %s en el mejor orden: tomarlas, hacerlas y entregarlas."], res.n, zona))
			local def = M.Guias.Def(M.Guias.IdEspecial("circuito"), format(L["Circuito de %s"], zona), res.pasos, {
				zone = desde.map, pitch = L["Todas las misiones de la zona en el mejor orden."],
			})
			alTerminar(def, nil, res.n)
		end)
	end)
end

function Ci.Ahora()
	if enCombate() then
		M.TrasPelea(L["Misiones cerca"], "circuito", function() Ci.Ahora() end, "hago")
		return false
	end
	M.Aviso(L["Armando el circuito de la zona…"], L["Alfa junta tus misiones y las de aquí y busca el camino más corto."], { icono = "ic-ruta" })
	Ci.Armar(function(def, motivo, n)
		if not def then
			local texto = (motivo == "vacio") and L["No hay misiones para ti en esta zona."]
				or (motivo == "lugar" and L["No sé en qué zona estás."]) or I.TextoMotivo(motivo)
			M.Aviso(L["No armé el circuito"], texto, { icono = "ic-aviso", tono = "aviso" })
			return
		end
		M.Guias.Olvidar(def.id)
		if not M.Guias.Instalar(def) then
			M.Aviso(L["No armé el circuito"], L["No pude abrir la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."], { icono = "ic-aviso", tono = "aviso" })
			return
		end
		local i, por = M.Guias.Abrir(def.id)
		if i then
			M.Aviso(def.title, format(n == 1 and L["%d misión: sigue la flecha."] or L["%d misiones: sigue la flecha."], n), { lobo = "aullando" })
		elseif por == "tabs" then
			M.EnCurso.AvisoLleno(L["Es el máximo a la vez. Quita una que ya no uses y vuelve a armar tu plan."])
		end
		M.Avisar("SEGUIR", "circuito")
	end)
	return true
end

-- 1.4.3 (31): a un clic desde donde estés: una tecla (Atajos > Alfa), el
-- menú de la flecha (Flecha.lua) y /alfa rutas circuito.
BINDING_NAME_ALFA_RUTAS_CIRCUITO = L["Misiones cerca (todas las de la zona, en el mejor orden)"]
