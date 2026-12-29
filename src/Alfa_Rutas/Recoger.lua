-- Alfa - Rutas: dos guías al momento. toxic3000 / La Jauría. GPL-3.0.
--
--   Recoger: las mejores misiones que ya puedes tomar cerca de ti (las de tu
--     nivel, de tu facción y clase, con sus previas hechas, sin pasarte del
--     espacio de tu registro), en el orden más corto y juntas por PNJ. Solo
--     se toman; después "Terminar mis misiones" las termina y las entrega.
--   Desbloquear: una misión que aún no puedes tomar, con lo que pide antes:
--     sus previas en orden, misiones de XP hasta el nivel que pide y el paso
--     que espera ese nivel (la regla de la ruta: nunca mandarte a una misión
--     que todavía no se puede tomar).
--
--   Recoger.Ahora()            arma, instala y abre la guía
--   Recoger.Armar(fn(def | nil, motivo, n))
--   Recoger.Desbloquear(qid)   ídem para una misión -> false si no se puede (ya lo dijo) | true (la está armando)

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, P, D = M.Indice, M.Tareas, M.Plan, M.Disp
local R = {}
M.Recoger = R

local type, ipairs, pairs, tonumber = type, ipairs, pairs, tonumber
local floor, max, min, format = math.floor, math.max, math.min, string.format

local CERCA = 420 -- segundos (línea recta): lo que se recoge queda a menos de 7 minutos
local MAXIMO = 10

local function CX() return M.BD end

local function armar(idx, ceder)
	local C = CX()
	local p = I.Jugador()
	local desde = M.Aqui()
	if not desde then return nil, "lugar" end
	local cupo = min(MAXIMO, M.Cupo())
	if cupo <= 0 then return nil, "lleno" end
	local AD = rawget(_G, "AlfaDatos")
	local gris = AD and AD.NivelGris and AD.NivelGris(p.level) or (p.level - 6)
	local nivel = I.NivelDecimal(p)
	local usadas = {}
	local elegidas = {}
	for i, e in ipairs(idx.lista) do
		local vale = e.lvl > gris and e.lvl <= p.level + 2
		if vale and not I.EnRegistro(e.id) and I.Disponible(e, usadas, p.level) then
			local q = C.Mision(e.id)
			local dador = q and I.FinDe(q.start, desde, p)
			if dador then
				local t = I.Viaje(desde, dador)
				if t <= CERCA then
					local _, grupo, dentro, sinCargar = I.Objetivo(e, dador, ceder)
					if not dentro and not sinCargar then
						local v = I.XPPara(e, nivel) / (t + 60)
						if grupo then v = v * 0.2 end
						elegidas[#elegidas + 1] = { e = e, q = q, dador = dador, v = v }
					end
				end
			end
		end
		-- (1.7.0: después de cada una que se estudia; de 40 en 40 llegaba a juntar 26 ms seguidos)
		if vale or i % 40 == 0 then ceder() end
	end
	table.sort(elegidas, function(a, b) return a.v > b.v end)
	local paradas = {}
	for k = 1, min(cupo, #elegidas) do
		local c = elegidas[k]
		local pm = I.PasosMision(c.q, desde, ceder)
		if pm and pm.aceptar then
			paradas[#paradas + 1] = { inP = c.dador, outP = c.dador, deps = {}, meta = pm.aceptar }
		end
		ceder()
	end
	if #paradas == 0 then return nil, "nada" end
	local orden = P.Ordenar(paradas, desde, M.Cerrar.MedirParadas(paradas, desde, ceder), { ceder = ceder })
	local pasos, ultimo = {}, nil
	for _, i in ipairs(orden) do
		local meta = M.Copia(paradas[i].meta)
		local k = meta.npc and ("n" .. meta.npc) or (meta.object and ("o" .. meta.object)) or nil
		if ultimo and k and ultimo.k == k then
			ultimo.paso.goals[#ultimo.paso.goals + 1] = meta
		else
			local paso = { title = meta.npcName or meta.objName or meta.title, goals = { meta } }
			pasos[#pasos + 1] = paso
			ultimo = k and { k = k, paso = paso } or nil
		end
	end
	-- U50: cada paso dice por qué va ahí.
	for k, paso in ipairs(pasos) do
		local n = #paso.goals
		paso.por = n > 1 and M.Plural(n, L["Junto por PNJ: tomas %d aquí."], L["Junto por PNJ: tomas %d aquí."])
			or (k == 1 and L["Por aquí empieza el camino más corto."]) or L["Sigue en el orden más corto desde la anterior."]
	end
	P.Anotar(pasos[1], M.Plural(#paradas, L["%d misión para tomar cerca de ti. Después, termínala con «Terminar mis misiones»."], L["%d misiones para tomar cerca de ti. Después, termínalas con «Terminar mis misiones»."]))
	return pasos, nil, #paradas
end

function R.Armar(alTerminar)
	local ok, motivo = I.CodexListo()
	if not ok then return alTerminar(nil, motivo) end
	I.Pedir(function(idx, m)
		if not idx then return alTerminar(nil, m) end
		T.Lanzar("recoger", function(ceder)
			local pasos, por, n = armar(idx, ceder)
			return { pasos = pasos, por = por, n = n }
		end, function(res, err)
			if not (res and res.pasos) then return alTerminar(nil, err and "error" or (res and res.por) or "nada") end
			local def = M.Guias.Def(M.Guias.IdEspecial("recoger"), L["Misiones cerca"], res.pasos, {
				zone = (M.Aqui() or {}).map,
				pitch = L["Las mejores misiones que ya puedes tomar cerca de ti, en el orden más corto."],
			})
			alTerminar(def, nil, res.n)
		end)
	end)
end

-- 1.9.1 (19): guardarla, abrirla, la flecha y mostrar el recuadro, cada cosa en su cuadro (T.Luego): juntas eran 12,3 ms en
-- el juego, «desbloquear» al terminar. alFin(bien): cuando ya está.
local function instalarYAbrir(def, exito, texto, alFin)
	alFin = alFin or function() end
	if not M.Guias.Instalar(def) then
		M.Aviso(L["No armé la guía"], L["No pude abrir la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."], { icono = "ic-aviso", tono = "aviso" })
		return alFin(false)
	end
	T.Luego(function()
		local Gp = M.GuiaP
		local habia = Gp.EnPestana(def.id) ~= nil
		Gp.flechaLuego = true
		local ok, i, por = pcall(M.Guias.Abrir, def.id, { solo = true })
		Gp.flechaLuego = nil
		if not ok then N.Error(i) i = nil end
		if not i then
			if por == "tabs" then M.EnCurso.AvisoLleno() end
			return alFin(false)
		end
		T.Luego(function()
			if Gp.Flecha then Gp.Flecha() end
			T.Luego(function()
				if not habia then M.Empezar() end -- (como Guias.Abrir: si ya era la de tu pestaña, tu ventana se queda)
				M.Confirma(exito, texto or L["Sigue la flecha."], { lobo = "aullando" })
				alFin(true)
			end)
		end)
	end)
end

function R.Ahora()
	M.Aviso(L["Buscando misiones cerca…"], nil, { icono = "ic-misiones" })
	R.Armar(function(def, motivo, n)
		if not def then
			local texto = (motivo == "lleno" and L["Tu registro está lleno: cierra algunas misiones primero."])
				or (motivo == "nada" and L["No hay misiones para ti cerca de aquí. Prueba en el pueblo más cercano o sigue tu ruta."])
				or (motivo == "lugar" and L["No pude leer dónde estás."])
				or I.TextoMotivo(motivo)
			M.Aviso(L["Nada que recoger"], texto, { icono = "ic-info", tono = "neutro" })
			return
		end
		instalarYAbrir(def, M.Plural(n or 0, L["%d misión para recoger"], L["%d misiones para recoger"]))
		M.Avisar("SEGUIR", "recoger")
	end)
end

---------------------------------------------------------------------------
-- Desbloquear una misión
---------------------------------------------------------------------------

-- dice (1.7.1, Previas.lua): { titulo, texto } de su aviso, en lugar de «Guía para desbloquearla en marcha»
function R.Desbloquear(qid, alTerminar, dice)
	qid = tonumber(qid)
	alTerminar = alTerminar or function() end
	if not qid then alTerminar(false) return false end
	local ok, motivo = I.CodexListo()
	if not ok then
		M.Aviso(L["No armé la guía"], I.TextoMotivo(motivo), { icono = "ic-aviso", tono = "aviso" })
		alTerminar(false)
		return false
	end
	local des = D.Desbloquear(qid)
	if des.motivo then
		M.Aviso(format(L["%s no se puede tomar"], M.Citar(M.TituloMision(qid))), D.Texto(des.motivo, des.info), { icono = "ic-aviso", tono = "aviso" })
		alTerminar(false)
		return false
	end
	I.Pedir(function(idx)
		T.Lanzar("desbloquear", function(ceder)
			local desde = M.Aqui()
			local notas, pasos = {}, {}
			local real = I.Jugador().level
			-- Lo que ya se puede tomar va primero; si la cadena pide más nivel,
			-- misiones de XP y el paso que lo espera.
			local ya, luego = {}, {}
			local usadas = {}
			for _, q in ipairs(des.cadena) do
				local bien = D.Estado(q, { usadas = usadas, nivel = real })
				if bien and #luego == 0 then ya[#ya + 1] = q else luego[#luego + 1] = q end
				usadas[q] = true
			end
			local s1 = P.PasosMisiones(ya, desde, ceder, notas)
			for _, s in ipairs(s1) do pasos[#pasos + 1] = s end
			if #luego > 0 then
				if des.nivel and des.nivel > real and idx then
					local ctx = { p = I.Jugador(), nivel = I.NivelDecimal(), real = real, pos = desde, ancla = desde,
						usadas = usadas, puntos = {}, xp = 0, oro = 0 }
					local pt = { quests = {}, notas = notas }
					P.SubirHasta(ctx, des.nivel, pt, idx, ceder)
					local xp = P.PasosMisiones(pt.antes or {}, desde, ceder, notas)
					for _, s in ipairs(xp) do pasos[#pasos + 1] = s end
				end
				if des.nivel and des.nivel > real then pasos[#pasos + 1] = P.PasoNivel(des.nivel) end
				local s2 = P.PasosMisiones(luego, desde, ceder, notas)
				for _, s in ipairs(s2) do pasos[#pasos + 1] = s end
			end
			-- La misión dice lo que se agregó antes (el rastreador: "Antes: ...").
			P.MarcarAntes(pasos, { [qid] = des.antes })
			if des.linea then
				P.Anotar(pasos[1], format(L["Necesitas %s para esta cadena: apréndela con un instructor."], D.NombreProfesion(des.linea)))
			end
			return pasos
		end, function(pasos)
			if not (pasos and #pasos > 0) then
				M.Aviso(L["No armé la guía"], L["No encontré cómo llegar a esa misión."], { icono = "ic-aviso", tono = "aviso" })
				return alTerminar(false)
			end
			local titulo = format(L["Desbloquear %s"], M.TituloMision(qid))
			P.Anotar(pasos[1], format(L["Lo que pide %s antes, en orden."], M.Citar(M.TituloMision(qid))))
			local def = M.Guias.Def(M.Guias.IdEspecial("desbloquear"), titulo, pasos, {
				pitch = L["Las misiones previas y el nivel que pide, para poder tomarla."],
			})
			-- 1.2.6: de qué guía venías, para regresarte a ella al terminar
			-- (Rastreador.lua: antes te quedabas en «no tiene un paso para ti»).
			M.Guias.RecordarVuelta()
			M.Personaje().desbloqueando = qid -- (1.7.1: de cuál es esta guía)
			T.Luego(function()
				instalarYAbrir(def, dice and dice.titulo or L["Guía para desbloquearla en marcha"], dice and dice.texto, alTerminar)
			end)
		end)
	end)
	return true
end
