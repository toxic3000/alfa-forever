-- Alfa - Rutas: la página «Mis misiones» de la ventana de Alfa (toxic3000 / La Jauría).
-- GPL-3.0.
--
-- 1.5.9 (menos es más): lo que llevas y qué ya puedes entregar, en un Tablero del Kit:
--   1. «N misiones listas para entregar», con Entregar lo listo (AlfaRuta.Hacer; sin él, la vuelta de siempre);
--      sin ninguna lista, tu tanda (1.9.4: M.Tanda; ya pensada, con «Empezar la tanda»; si no, «Armar mi tanda») o, si no hay
--      tanda, «Misiones cerca» (1.7.9, 68: en una línea delgada, no en la tarjeta grande). Una sola oferta;
--   2. Listas y Por terminar: un renglón por misión; un clic y la flecha te lleva (1.7.8: «Por terminar» por zona,
--      por continente o todas juntas, cada grupo plegable: MisMisionesZonas.lua). 1.7.9 (61): cada renglón empieza
--      con su nivel «[38]» en el color de dificultad del juego (o la paleta de daltonismo) y «De grupo» si lo es;
--      (68) la que sigues va primero en su lista;
--   3. Lo que lleva tu grupo y tú no (1.7.1), si estás en grupo;
--   4. «Más para tus misiones», plegado (M.VerMas): las otras opciones en tarjetas, tu plan de misiones
--      (VistaMisiones.lua), tus rutas propias (VistaArbol.lua) y los ajustes. (Tus planes: PaginaPlanes.lua.)

-- 1.3.6: «Evitar misiones de grupo» explica qué es un élite (más fuerte, para ir en grupo).
local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local Cr = M.Cerrar
local Zm = M.MisionesZonas -- (1.7.8: «Por terminar» por zona)

local format, concat, ipairs, type, pcall = string.format, table.concat, ipairs, type, pcall

local vista
local function rehacer() if vista then N.RehacerPagina(vista) end end
local firmaBolsas, firmaPintada -- (1.7.9, 57: abajo)

-- 1.7.7 (mejora 1): «Mostrar más en el seguimiento» dice lo que de verdad ves (con «Modo compacto» prendido no se veía
-- más aunque estuviera prendido) y, al prenderlo, manda (Rastreador.lua: Rs.MostrarMas apaga el compacto).
local function mostrarMas() return N.Ajuste(M.ID .. ".seguimientoCompleto") == true and N.Ajuste("ui.compact") ~= true end
local function ponerMostrarMas(v)
	if M.Rastreador and M.Rastreador.MostrarMas then M.Rastreador.MostrarMas(v) else N.PonerAjuste(M.ID .. ".seguimientoCompleto", v and true or false) end
end
M.Rehacer = rehacer

local function guiaActual()
	local Gu = M.Guia
	local g = Gu and Gu.Actual and Gu.Actual()
	if not g then return nil end
	local done, total = Gu.Avance()
	return g, done or 0, total or 0
end

-- El motor de «¿Qué quieres hacer?» (Hacer.lua), si está.
local function hacer(nombre, ...)
	local H = AlfaRuta and AlfaRuta.Hacer
	local fn = type(H) == "table" and H[nombre]
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	N.Error(a)
	return nil
end

local function cerca()
	if M.Circuito and N.Ajuste(M.ID .. ".circuito") ~= false then M.Circuito.Ahora() else M.Recoger.Ahora() end
end

-- 1.7.9 (8): la ventana se cierra (M.Empezar) cuando la ruta ya quedó puesta, no cuando empieza a armarse; mientras,
-- el botón dice «Armando tu ruta…» y otro clic no hace nada. Si no se arma, la ventana sigue abierta con su porqué.
-- (con tope de ENTREGAR_TOPE s, por si la tarea nunca contesta)
local ENTREGAR_TOPE = 60
local pedido, armandoDesde -- el clic que está armando y cuándo fue | nil
local function ahoraT() return GetTime and GetTime() or 0 end
local function armandoEntrega() return armandoDesde ~= nil and ahoraT() - armandoDesde < ENTREGAR_TOPE end
M.EntregaArmando = armandoEntrega
local function entregar()
	if armandoEntrega() then
		if N.Uso and N.Uso.Anotar then N.Uso.Anotar("rutas", "entregarOtraVez") end
		return
	end
	if AlfaRuta and type(AlfaRuta.Hacer) == "table" and type(AlfaRuta.Hacer.Entregar) == "function" then
		local mio = {}
		pedido, armandoDesde = mio, ahoraT()
		local ok, porque = hacer("Entregar", function(listo, _, espera)
			if pedido ~= mio then return end
			-- 1.7.9 (8, revisión): con «Ojo antes de salir» llega primero un «espera» (sin ruta aún): el botón vuelve,
			-- pero el pedido sigue siendo este, para que «Ir de todos modos», el aviso que se cierra solo o «Buscar
			-- otra» cierren la ventana cuando la ruta quede puesta. Si tocas el botón otra vez, manda el nuevo.
			if espera then
				armandoDesde = nil
				rehacer()
				return
			end
			pedido, armandoDesde = nil, nil
			rehacer()
			if listo then M.Empezar() end
		end)
		if not ok then
			if pedido == mio then pedido, armandoDesde = nil, nil end
			if type(porque) == "string" and porque ~= "" then N.Imprimir(porque) end
			return
		end
		if pedido == mio then rehacer() end -- (el botón dice «Armando tu ruta…»)
		return
	end
	M.EntregarListas()
end

-- 1.9.4 (1): tu tanda, donde estaba «Misiones cerca». Aquí solo se lee: se piensa en el fondo (y solo si «Para ti» ya está
-- al día) o con tu clic. -> lo de la línea | nil (nivel más alto, en una instancia, o no hay tanda: va «Misiones cerca»), por qué no hubo
local function pensarTanda()
	if vista and vista:IsVisible() and M.Tanda and M.ParaTi.Estado() == "listo" then M.Tanda.Pedir() end
end
local function tanda()
	local Td = M.Tanda
	local e = Td and Td.Estado()
	if not e then return nil end
	local out = { icono = "ic-ruta", tono = "acento", alto = 60, delgada = true, rato = e.estado ~= "marcha" and not Td.Esperando(),
		titulo = Cr.ListasAhora() > 0 and e.titulo or L["Ninguna misión lista para entregar"] }
	if e.estado == "marcha" then
		out.titulo = e.texto or e.titulo
	elseif e.estado == "lista" then
		out.titulo = e.corto
		out.texto = e.texto .. (e.oro and " " .. e.oro or "") .. (e.tuZona and " " .. e.tuZona or "") .. (e.posada and " " .. e.posada or "") .. "\n\n" .. e.riesgo
		out.accion = { texto = L["Empezar la tanda"], icono = "ic-seguir", alClic = function() Td.Empezar() end }
	elseif Td.Esperando() then
		out.titulo = L["Armando tu tanda…"]
	elseif e.estado == "nada" then
		return nil, Td.Hecha() and e.texto or nil, Td.Rato() ~= nil
	else
		out.texto = L["Escojo un puñado de misiones de tu nivel por aquí, en orden, y te llevo."]
		out.accion = { texto = L["Armar mi tanda"], icono = "ic-seguir", alClic = function() Td.Empezar() end }
	end
	return out
end

-- 1.9.5: con algo listo, primero va entregarlo; la tanda y su rato siguen en su línea, debajo de esa tarjeta. En marcha no
-- (ya la dice el recuadro). -> lo de la línea | nil
local function tandaDebajo()
	local t, porque, conRato = tanda()
	if t then return (t.rato or M.Tanda.Esperando()) and t or nil end
	return conRato and { delgada = true, rato = true, titulo = porque } or nil
end

-- 1. Entregar lo listo.
local function accion()
	local n, zonas, min = hacer("Listas")
	if type(n) ~= "number" then n, zonas, min = Cr.ListasAhora(), nil, nil end
	if n > 0 then
		local partes = {}
		if zonas and zonas > 0 then partes[#partes + 1] = M.Plural(zonas, L["%d zona"], L["%d zonas"]) end
		if min and min > 0 then partes[#partes + 1] = format(L["unos %s"], N.Duracion(min * 60, true)) end
		local xp = M.Rinde.Subes() and M.XPListas().xp or 0 -- (1.7.2: y cuánto dan)
		if xp > 0 then partes[#partes + 1] = format(L["%s de experiencia"], M.Miles(xp)) end
		local texto = #partes > 0 and (concat(partes, ", ") .. ". " .. L["Solo las listas, ninguna más."]) or L["Solo las listas, ninguna más."]
		return { icono = "ic-exito", tono = "exito", elegida = true, alto = 60, titulo = M.Plural(n, L["%d misión lista para entregar"], L["%d misiones listas para entregar"]),
			texto = texto, accion = { texto = armandoEntrega() and L["Armando tu ruta…"] or L["Entregar lo listo"], icono = "ic-seguir", alClic = entregar } }
	end
	local t, porque, conRato = tanda()
	if t then return t end
	-- 1.7.9 (68): sin nada listo ya no es una tarjeta de 60 px que empuja tu lista: una línea delgada (delgada = true)
	return { icono = "ic-misiones", tono = "neutro", alto = 60, delgada = true, cerca = true, rato = conRato, titulo = porque or L["Ninguna misión lista para entregar"],
		texto = L["Te llevo por las de tu nivel que hay cerca."],
		accion = { texto = L["Misiones cerca"], icono = "ic-seguir", alClic = cerca } }
end

-- 1.7.9 (68): la línea delgada de arriba (sin nada listo): el texto a la izquierda y «Misiones cerca» a la derecha.
local ALTO_LINEA = 24
local function lineaDelgada(padre)
	local f = CreateFrame("Frame", nil, padre)
	f:SetHeight(ALTO_LINEA)
	f.Texto = K.Texto(f, "pequeno", "textoTenue")
	f.Texto:SetPoint("LEFT", f, "LEFT", 0, 0)
	f.Texto:SetWordWrap(false)
	f.Boton = K.Boton(f, "", nil, { tipo = "fantasma", tam = "chico", conIcono = true })
	-- 1.9.5 (5): «¿Cuánto tiempo tienes?»: el rato de la tanda, junto a ella
	f.Rato = K.Boton(f, "", function(self)
		local op = { { valor = 0, texto = L["Sin límite de tiempo"] } }
		for _, r in ipairs(M.Tanda.RATOS) do op[#op + 1] = { valor = r, texto = N.Duracion(r * 60, true) } end
		K.Menu(self, op, M.Tanda.Rato() or 0, function(v) M.Tanda.PonerRato(v > 0 and v or nil) rehacer() end, 200)
	end, { tipo = "fantasma", tam = "chico", icono = "ic-reloj" })
	K.ConInfo(f.Rato, L["¿Cuánto tiempo tienes?"], L["La tanda cabe en ese rato, con el viaje y todo, y acaba entregando. Es un estimado."])
	function f:Set(d)
		d = d or {}
		local r = d.rato and M.Tanda.Rato()
		self.Rato:SetTexto(r and N.Duracion(r * 60, true) or L["Mi tiempo"])
		self.Rato:SetShown(d.rato and true or false)
		K.Escribir(self.Texto, d.titulo or "")
		local a = d.accion
		if a then
			self.Boton:SetTexto(a.texto)
			self.Boton:SetIcono(a.icono)
			self.Boton.alClic = a.alClic
			K.ConInfo(self.Boton, a.texto, d.texto)
		end
		self.Boton:SetShown(a ~= nil)
	end
	function f:Acomodar(ancho)
		local derecha = 0
		if self.Boton:IsShown() then
			self.Boton:SetAncho(nil)
			self.Boton:ClearAllPoints()
			self.Boton:SetPoint("RIGHT", self, "RIGHT", 0, 0)
			derecha = self.Boton:AnchoNatural() + K.ESP.m
		end
		if self.Rato:IsShown() then
			self.Rato:SetAncho(nil)
			self.Rato:ClearAllPoints()
			self.Rato:SetPoint("RIGHT", self, "RIGHT", derecha > 0 and -derecha + K.ESP.m - K.ESP.s or 0, 0)
			derecha = derecha + self.Rato:AnchoNatural() + K.ESP.s
		end
		K.Ajustar(self.Texto, math.max(40, ancho - derecha))
		self:SetWidth(ancho)
		self:SetHeight(ALTO_LINEA)
		return ALTO_LINEA
	end
	return f
end

-- Tus misiones: { listas, faltan }, cada una { qid, titulo, texto, minutos, ir }.
local function misMisiones()
	local d = hacer("Misiones")
	if type(d) == "table" and type(d.listas) == "table" and type(d.faltan) == "table" then return d.listas, d.faltan end
	local Cp = N.Cliente
	local listas, faltan = {}, {}
	for _, q in ipairs(Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}) do
		local t = Cp.ListaParaEntregar(q) and listas or faltan
		t[#t + 1] = { qid = q, titulo = M.TituloMision(q), texto = t == listas and L["Lista para entregar"] or L["Por terminar"],
			nivel = Cp.NivelMision and Cp.NivelMision(q) or nil } -- (1.7.9, 61)
	end
	return listas, faltan
end

-- 1.7.9 (mejora 47): clic derecho en el renglón = la misión en el mapa de Alfa, encuadrada y pintada sola
-- (sin tocar tus capas; AlfaMundo.VerMision). Solo si se sabe dónde se hace (las de Forever sin lugar
-- aprendido, no). En pelea, en cuanto termine.
local function verEnMapa(qid)
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.VerMision) ~= "function" then return false end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("rutas.verMision", function() N.Intentar("rutas.verMision", Mu.VerMision, qid) end)
		N.Imprimir(L["Lo abro en cuanto termine la pelea."])
		return true
	end
	local ok, si = N.Intentar("rutas.verMision", Mu.VerMision, qid)
	if not (ok and si) then N.Imprimir(L["Todavía no sé dónde se hace esta misión."]) end
	return ok and si or false
end
M.VerMisionEnMapa = verEnMapa
local function conLugar(qid)
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.MisionConLugar) ~= "function" then return false end
	local ok, si = N.Intentar("rutas.conLugar", Mu.MisionConLugar, qid)
	return ok and si or false
end

-- 1.7.9 (56): las grises (Grises.lua: ya grises para ti y sin nada que valga la pena) se marcan en su lista. Sin los
-- datos cargados (o en pelea) Grises.Lista no juzga: nada se marca. Nada se abandona solo.
local function grisesAhora()
	local Gr = M.Grises
	if not (Gr and Gr.Lista) or N.Ajuste(M.ID .. ".grises") == false then return nil end
	local ok, lista = N.Intentar("rutas.grises", Gr.Lista)
	if not (ok and type(lista) == "table") then return nil end
	local set
	for _, d in ipairs(lista) do
		if d.qid then set = set or {} set[d.qid] = true end
	end
	return set
end
-- (las grises al final de su grupo, en su orden)
local function grisesAlFinal(lista, grises)
	if not grises then return lista end
	local out, atras = {}, {}
	for _, m in ipairs(lista) do
		local l = grises[m.qid] and atras or out
		l[#l + 1] = m
	end
	for _, m in ipairs(atras) do out[#out + 1] = m end
	return out
end

-- 1.7.9 (61): el nivel de cada misión en el color de dificultad del juego (QuestDifficultyColors: verde fácil,
-- amarillo buena, naranja difícil, rojo peligrosa, gris si ya no da), o con «Daltonismo» (nucleo.daltonico) la
-- paleta Okabe-Ito: azul, amarillo, naranja y bermellón. El nivel va antes del texto, aparte del título (no lo corta).
local DIFICULTAD = { facil = "40bf40", buena = "ffd100", dificil = "ff8040", peligrosa = "ff1a1a", gris = "9d9d9d" }
local DIFICULTAD_DALTONICO = { facil = "56b4e9", buena = "f0e442", dificil = "e69f00", peligrosa = "d55e00", gris = "9d9d9d" }
local function miNivel()
	local Cp = N.Cliente
	local j = Cp and Cp.Jugador and Cp.Jugador()
	return type(j) == "table" and tonumber(j.level) or nil
end
-- -> "facil" | "buena" | "dificil" | "peligrosa" | "gris" | nil
local function dificultad(nm, yo)
	nm, yo = tonumber(nm), tonumber(yo)
	if not (nm and yo and nm > 0) then return nil end
	local Cp = N.Cliente
	if Cp and Cp.Trivial and Cp.Trivial(nm, yo) then return "gris" end
	local d = nm - yo
	if d >= 5 then return "peligrosa" end
	if d >= 3 then return "dificil" end
	if d >= -2 then return "buena" end
	return "facil"
end
M.DificultadMision = dificultad -- (para el banco)
local function nivelColor(nm, yo)
	local c = dificultad(nm, yo)
	if not c then return nil end
	local daltonico = (K.Daltonico and K.Daltonico()) or N.Ajuste("nucleo.daltonico") == true
	return "|cff" .. (daltonico and DIFICULTAD_DALTONICO or DIFICULTAD)[c] .. "[" .. math.floor(nm) .. "]|r", c
end
M.NivelColorMision = nivelColor -- (para el banco)
local function deGrupoColor()
	local h = K.Hex and K.Hex("aviso")
	return h and ("|c" .. h .. L["De grupo"] .. "|r") or L["De grupo"]
end
-- (68: la que sigues, primero en su lista; las demás en su orden)
local function seguidaPrimero(lista)
	local Se = M.Seguida
	local q = Se and Se.Actual and Se.Actual()
	if not q then return lista end
	for i, m in ipairs(lista) do
		if m.qid == q then
			if i == 1 then return lista end
			local out = { m }
			for j, x in ipairs(lista) do if j ~= i then out[#out + 1] = x end end
			return out
		end
	end
	return lista
end

-- 1.8.5 (encontrar 3): una misión con tiempo dice cuánto le queda, ahí mismo en su renglón (el reloj es el de
-- Comodidades/MisionesTiempo.lua; la página se vuelve a pintar cada 15 s mientras corre alguno).
local function tiempoDe(qid)
	local C = rawget(_G, "AlfaComodidades")
	if type(C) ~= "table" or type(C.TiempoMision) ~= "function" then return nil end
	local ok, seg = pcall(C.TiempoMision, qid)
	seg = ok and tonumber(seg) or nil
	if not (seg and seg > 0) then return nil end
	return format(L["Quedan %s"], N.Duracion(seg, true))
end
M.TiempoDeMision = tiempoDe -- (para el banco)

-- 1.9.5 (1): cuál rinde más de las que te faltan, y su orden en «Lo que más rinde». Se decide una vez, con todo medido, y se
-- queda así mientras la página está a la vista: al avanzar en una, los renglones no brincan. Las que tomas después van al
-- final. Al cerrar la página, cambiar de zona o elegir otra forma de verlas, se decide otra vez.
local fijo -- { pos = { [qid] = lugar }, n, mejor }
local function soltarOrden() fijo = nil end
local function fijar(fa)
	if not fijo then
		if hacer("MiradaAlDia") ~= true then return end
		local l, compiten = {}, 0
		for i, m in ipairs(fa) do
			if not m.visto then return end
			l[i] = m
			if m.porHora then compiten = compiten + 1 end
		end
		table.sort(l, function(a, b)
			local x, y = a.porHora or 0, b.porHora or 0
			if x ~= y then return x > y end
			if a.seg ~= b.seg then return a.seg < b.seg end
			return a.qid < b.qid
		end)
		fijo = { pos = {}, n = #l, mejor = compiten > 1 and l[1].qid or nil }
		for i, m in ipairs(l) do fijo.pos[m.qid] = i end
	end
	for _, m in ipairs(fa) do
		if not fijo.pos[m.qid] then fijo.n = fijo.n + 1 fijo.pos[m.qid] = fijo.n end
	end
end
local function porRinde(fa)
	if not fijo then return fa end
	local l = {}
	for i, m in ipairs(fa) do l[i] = m end
	table.sort(l, function(a, b) return fijo.pos[a.qid] < fijo.pos[b.qid] end)
	return l
end

local function renglones(lista, icono, tono, grises, enOrden)
	local out = {}
	local Pv = M.Previas
	local yo = miNivel()
	if not enOrden then lista = seguidaPrimero(lista) end
	for i, m in ipairs(lista) do
		local qid, ir = m.qid, m.ir
		-- 1.7.7 (5): quién de tu grupo también la lleva, use Alfa o no («También la lleva Ana»)
		local con
		if IsInGroup and IsInGroup() and Pv and Pv.ConQuien then
			local ok, r = N.Intentar("rutas.conQuien", Pv.ConQuien, qid)
			con = ok and r or nil
		end
		local texto = m.texto
		if type(con) == "string" then texto = (type(texto) == "string" and texto ~= "") and (texto .. " · " .. con) or con end
		-- 1.7.9 (61): «[38] De grupo · lo que falta»
		if m.grupo then texto = (type(texto) == "string" and texto ~= "") and (deGrupoColor() .. " \194\183 " .. texto) or deGrupoColor() end
		-- 1.8.2 (10): de grupo o de élite (lo que dice «De grupo», o el juego aunque la razón de «Para después» lo diga)
		local deGrupo = m.grupo or (qid and M.Rastreador and M.Rastreador.DeGrupo and M.Rastreador.DeGrupo({ quest = qid })) or false
		local reloj = qid and tiempoDe(qid)
		if reloj then texto = (type(texto) == "string" and texto ~= "") and (reloj .. " \194\183 " .. texto) or reloj end
		-- 1.9.5 (1): lo que da completa, y la que más rinde
		if m.xp then
			local da = format(L["unos %s XP"], M.Miles(m.xp))
			texto = (type(texto) == "string" and texto ~= "") and (da .. " \194\183 " .. texto) or da
		end
		-- 1.9.9: lo que da te mejora (Recompensa.lua: la misma cuenta que las flechas de tus bolsas; no cambia el orden)
		local marca = qid and M.Recompensa and M.Recompensa.TextoMarca(qid)
		if marca then
			marca = K.Tenir("exito", marca)
			texto = (type(texto) == "string" and texto ~= "") and (marca .. " \194\183 " .. texto) or marca
		end
		local mejor = fijo and qid and fijo.mejor == qid or nil
		if mejor then
			local h = K.Hex and K.Hex("exito")
			texto = (h and ("|c" .. h .. L["La que más rinde"] .. "|r") or L["La que más rinde"]) .. " \194\183 " .. tostring(texto or "")
		end
		local nv = m.nivel and nivelColor(m.nivel, yo)
		if nv then texto = (type(texto) == "string" and texto ~= "") and (nv .. " " .. texto) or nv end
		out[i] = { variante = "compacta", icono = icono, tono = tono, titulo = m.titulo or "", texto = texto,
			uso = L["Tus misiones"], -- (1.7.2, 47: N.Uso cuenta un solo botón, no uno por misión)
			valor = m.total and format(L["unos %s"], M.Minutos(m.total)) or m.minutos and N.Duracion(m.minutos * 60, true) or nil,
			mejor = mejor, qid = qid, -- (para el banco)
			alClic = function()
				-- 1.8.2 (10): Mayús+clic en una de grupo (como un enlace del juego): «Busco grupo para [misión] en
				-- [zona]» en tu caja del chat; tú das Intro
				if deGrupo and qid and IsShiftKeyDown and IsShiftKeyDown() and AlfaRuta.PedirGrupo then
					AlfaRuta.PedirGrupo(qid)
					return
				end
				if type(ir) == "function" then K.Llamar(ir) else AlfaRuta.LlevameMision(qid) end
			end,
			elegida = M.Seguida.Actual() == qid or nil, -- (1.7.1: la que sigues ahora)
			nivel = m.nivel, grupo = m.grupo or nil, -- (1.7.9, 61: para el banco)
			ayuda = M.Seguida.Actual() == qid and L["La sigues ahora."] or L["Clic: la sigues en el recuadro y la flecha te lleva."] }
		if m.total then
			local r = out[i]
			r.ayuda = r.ayuda .. "\n" .. (tono == "exito" and L["El tiempo es un estimado: ir a entregarla."] or L["El tiempo es un estimado: ir, hacer lo que falta y entregarla."])
		elseif m.minutos then -- (de mazmorra, o no se sabe dónde se hace algo de lo que pide)
			out[i].ayuda = out[i].ayuda .. "\n" .. L["El tiempo es solo el de llegar."]
		end
		if qid and conLugar(qid) then
			local r = out[i]
			r.alClicDerecho = function() verEnMapa(qid) end
			r.ayuda = r.ayuda .. "\n" .. L["Clic derecho: dónde se hace, en el mapa."]
		end
		if qid and deGrupo then
			local r = out[i]
			r.pideGrupo = true -- (para el banco)
			r.ayuda = r.ayuda .. "\n" .. L["Mayús+clic: pide grupo en tu chat (tú lo mandas con Intro)."]
		end
		if qid and grises and grises[qid] then
			local r = out[i]
			r.gris = true
			r.texto = (type(r.texto) == "string" and r.texto ~= "") and (r.texto .. " \194\183 " .. L["gris: ya no vale la pena"]) or L["Gris: ya no vale la pena"]
		end
	end
	return out
end
-- (el título de una gris, apagado; el de las demás, como siempre: las tarjetas se reusan)
local function apagarGrises(rej)
	for _, e in ipairs(rej.elementos or {}) do
		local d = e.alfaDatos
		if e.Titulo then K.ColorTexto(e.Titulo, d and d.gris and "textoTenue" or "texto") end
	end
end

-- 1.7.1: lo que lleva tu grupo y tú no: la que ya puedes tomar se pide de un clic; la que no, dice qué le falta y el
-- clic arma el plan para llegar a ella (Previas.lua).
local function delGrupo()
	local out = {}
	for i, m in ipairs(M.Previas.DelGrupo()) do
		local ya = m.que == "ya"
		out[i] = { variante = "compacta", icono = ya and "ic-manada" or "ic-ruta", tono = ya and "acento" or "neutro", titulo = m.titulo, uso = L["Misiones de tu grupo"],
			texto = ya and format(L["%s la lleva. Ya la puedes tomar."], m.quien)
				or format(#m.previas == 1 and L["%s la lleva. Te falta 1 misión antes."] or L["%s la lleva. Te faltan %d misiones antes."], m.quien, #m.previas),
			ayuda = ya and L["Clic: se la pides."] or L["Clic: Alfa arma el plan con las que pide antes y lleva la cuenta."],
			alClic = function() if ya then M.RutaGrupo.Pedir(m.completo, { m.qid }) else M.Previas.Plan(m.qid) end end }
	end
	return out
end

-- 1.5.9: tu mazmorra (estaba en Hoy; del área Mundo, AlfaMazmorras). Dentro de una va arriba, con su
-- siguiente jefe y tus misiones de ahí; fuera, la que te toca va en «Más para tus misiones».
local function mazmorra(dentroDe)
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) ~= "table" or (InCombatLockdown and InCombatLockdown()) then return nil end
	-- (1.7.9: N.Intentar da ok y luego el valor; antes se tomaba el ok, así que la tarjeta de tu mazmorra nunca salía)
	local dentro
	if type(Mz.Dentro) == "function" then
		local ok, d = N.Intentar("rutas.mazmorra", Mz.Dentro)
		dentro = ok and type(d) == "table" and d or nil
	end
	if dentroDe then
		if not dentro then return nil end
		local partes = {}
		if type(dentro.jefe) == "table" and dentro.jefe.nombre then
			partes[#partes + 1] = format(L["Siguiente jefe: %s (%d de %d)"], dentro.jefe.nombre, dentro.jefe.n or ((dentro.jefe.vencidos or 0) + 1), dentro.jefe.total or 0)
		elseif dentro.aprendiendo then
			partes[#partes + 1] = (dentro.vencidos or 0) > 0 and format(L["Alfa aprende sus jefes: llevas %d"], dentro.vencidos)
				or L["Alfa aprende sus jefes al pelear con ellos"]
		end
		if (dentro.faltan or 0) > 0 then partes[#partes + 1] = M.Plural(dentro.faltan, L["Te falta %d misión aquí"], L["Te faltan %d misiones aquí"]) end
		return { variante = "compacta", icono = "ic-mazmorra", tono = "acento", titulo = dentro.nombre or L["Tu mazmorra"], uso = L["Tu mazmorra"],
			texto = #partes > 0 and concat(partes, ", ") or L["Ya venciste a todos sus jefes"],
			alClic = type(dentro.abrir) == "function" and function() K.Llamar(dentro.abrir) end or nil }
	end
	local t
	if not dentro and type(Mz.Tarjeta) == "function" then
		local ok, x = N.Intentar("rutas.mazmorra", Mz.Tarjeta)
		t = ok and x or nil
	end
	if type(t) ~= "table" or not t.titulo then return nil end
	local acc = type(t.accion) == "table" and t.accion or nil
	return { icono = "ic-mazmorra", titulo = t.titulo, texto = t.texto, uso = L["Tu mazmorra"], ayuda = acc and acc.texto or nil,
		alClic = (acc and type(acc.alClic) == "function" and function() K.Llamar(acc.alClic) end)
			or (type(t.abrir) == "function" and function() K.Llamar(t.abrir) end) or nil }
end

-- 1.9.6 (3): afuera, tu vuelta a medias mientras siga abierta y solo si vale volver (AlfaMazmorras.Pendiente).
local function vueltaPendiente()
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) ~= "table" or type(Mz.Pendiente) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return nil end
	local ok, p = N.Intentar("rutas.vueltaPendiente", Mz.Pendiente)
	if not (ok and p) then return nil end
	return { variante = "compacta", icono = "ic-mazmorra", tono = "acento", titulo = format(L["Tu vuelta a medias: %s"], p.nombre), uso = L["Tu vuelta a medias"],
		texto = p.texto, ayuda = L["Clic: la flecha a su entrada."], alClic = function() K.Llamar(p.ir) end }
end

-- 1.9.6 (1, 6): ¿mazmorra o misiones? La que de verdad te conviene ahora y por qué (AlfaMazmorras.Conviene, que solo lee lo
-- ya contado). Va debajo de tu tanda, en el lugar de «Tu mazmorra»: con ese renglón, esa mazmorra no se repite ni en «Para
-- ti» ni en «Más para tus misiones». En «Tranquilo» no sale: es de grupo.
local convieneKey
local function conviene()
	convieneKey = nil
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) ~= "table" or type(Mz.Conviene) ~= "function" then return nil end
	if M.ParaTi and M.ParaTi.Modo and M.ParaTi.Modo() == "tranquilo" then return nil end
	-- (como en ParaTi.lua: puede soltar el cuadro entre paquete y paquete de datos)
	local ok, r
	if N.EnTrabajo and N.EnTrabajo() then
		ok, r = N.LlamarCediendo(Mz.Conviene)
		if not ok then N.Error(r) end
	else
		ok, r = N.Intentar("rutas.conviene", Mz.Conviene)
	end
	if not (ok and type(r) == "table") then return nil end
	convieneKey = r.key
	return { variante = "compacta", icono = "ic-mazmorra", tono = "mazmorra", titulo = r.titulo, texto = r.texto, ayuda = r.ayuda,
		uso = L["La mazmorra que te conviene"], key = r.key, alClic = function() Mz.Abrir(r.key) end }
end

-- 1.7.9 (54): dentro de tu mazmorra, «Lo que cae aquí» de un clic (la Enciclopedia: lo que sueltan sus enemigos,
-- AlfaEnciclopedia.BotinZona; usa los datos, no los globos secretos de adentro). Fuera de pelea: en pelea no sale.
local function botinAqui()
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) ~= "table" or type(E.BotinZona) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return nil end
	return { variante = "compacta", icono = "ic-raros", tono = "acento", titulo = L["Lo que cae aquí"], uso = L["Lo que cae aquí"],
		texto = L["Lo que sueltan sus enemigos y jefes, de lo más probable a lo menos."],
		ayuda = L["Clic: lo abro en la Enciclopedia."],
		alClic = function()
			if InCombatLockdown and InCombatLockdown() then
				N.FueraDeCombate("rutas.botinAqui", function() N.Intentar("rutas.botinAqui", E.BotinZona, "aqui") end)
				N.Imprimir(L["Lo abro en cuanto termine la pelea."])
				return
			end
			N.Intentar("rutas.botinAqui", E.BotinZona, "aqui")
		end }
end
M.BotinAqui = botinAqui -- (para el banco)

-- «Abandonar una misión…»: tus misiones en un menú; la elegida, con confirmación (EnCurso.lua).
function M.MenuAbandonar(dueno)
	local Cp = N.Cliente
	local op = {}
	for _, q in ipairs(Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}) do
		op[#op + 1] = { valor = q, texto = M.TituloMision(q), icono = "ic-misiones" }
	end
	if #op == 0 or not dueno then return false end
	K.Menu(dueno, op, nil, function(q) M.EnCurso.AbandonarMision(q) end, 280)
	return true
end

-- 2. Las otras opciones.
local function opciones()
	local Cp = N.Cliente
	local enLog = #(Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {})
	local listas = Cr.ListasAhora()
	local out = {}
	-- 1.5.9: con un paso en marcha, su camino en el mapa de Alfa, ya encuadrado (estaba en Hoy).
	if guiaActual() then
		out[#out + 1] = { icono = "ic-mapa", titulo = L["Ver el camino en el mapa"], texto = L["El mapa de Alfa, en el lugar de tu flecha"],
			alClic = function() M.Rastreador.VerEnMapa() end }
	end
	out[#out + 1] = { icono = "ic-lobo", titulo = L["Elegir mi camino"], texto = L["Subir de nivel, profesiones, oro o mazmorras."],
		alClic = function() M.Asistente.Abrir() end }
	if enLog > 0 then
		out[#out + 1] = { icono = "ic-misiones", tono = "exito", titulo = L["Terminar mis misiones"],
			texto = listas == 1 and format(L["%d en tu registro, 1 lista: termínalas y entrégalas en el orden más corto."], enLog)
				or listas > 0 and format(L["%d en tu registro, %d listas: termínalas y entrégalas en el orden más corto."], enLog, listas)
				or format(L["%d en tu registro: termínalas y entrégalas en el orden más corto."], enLog),
			alClic = function() Cr.Ahora() end }
	end
	-- 1.5.9: una sola «Misiones cerca» (antes «Recoger misiones» y «Circuito de la zona», casi lo mismo).
	-- 1.8.5 (encontrar 8): sin nada listo ya está arriba, en la línea delgada de la página (accion): no se repite aquí.
	-- 1.9.4: ni cuando arriba va tu tanda.
	if not accion().cerca then
		out[#out + 1] = { icono = "ic-misiones", titulo = L["Misiones cerca"], texto = L["Todas las misiones de aquí en el mejor orden, con la flecha."], alClic = cerca }
	end
	if M.Viaje and N.Ajuste(M.ID .. ".llevame") ~= false then
		out[#out + 1] = { icono = "ic-huella", titulo = L["Llévame a…"], texto = L["A cualquier lugar: vuelos, barcos, zepelines, portales y a pie."],
			alClic = function() M.Viaje.Abrir() end }
	end
	if not convieneKey then out[#out + 1] = mazmorra(false) end -- (1.9.6: ya va arriba, en su renglón)
	-- 1.2.7: «Una hora de caza»: Alfa elige lo que más rinde cerca de ti (estaba en Hoy).
	-- 1.9.5: arriba, la tanda ya deja elegir el rato; esto queda para donde no se puede armar una.
	if M.Hora and not (M.Tanda and M.Tanda.Puede()) then
		out[#out + 1] = { icono = "ic-reloj", titulo = L["Una hora de caza"], texto = L["Lo que más rinde cerca de ti"],
			alClic = function() M.Hora.UnaHora() end }
	end
	local grises = M.Grises and M.Grises.Cuantas() or 0
	if grises > 0 then
		out[#out + 1] = { icono = "ic-misiones", tono = "aviso", titulo = L["Misiones grises"],
			texto = format(grises == 1 and L["%d no vale la pena: suéltala para hacer espacio."] or L["%d no valen la pena: suéltalas para hacer espacio."], grises),
			alClic = function() M.Grises.Abrir() end }
	elseif M.Grises and M.Grises.SinJuzgar and M.Grises.SinJuzgar() > 0 then
		-- 1.3.2: sin el Codex no se sabe cuáles valen la pena: sin número; el clic lo carga.
		out[#out + 1] = { icono = "ic-misiones", tono = "aviso", titulo = L["Misiones grises"],
			texto = L["Tienes misiones grises: mira cuáles ya no valen la pena y suéltalas para hacer espacio."],
			alClic = function() M.Grises.Abrir() end }
	end
	-- 1.5.11: abandonar una misión y restablecer tu guía (estaban en Planes: no son planes).
	if enLog > 0 and M.EnCurso then
		out[#out + 1] = { icono = "ic-cerrar", titulo = L["Abandonar una misión…"],
			texto = L["Elige cuál: te pregunto antes, y se puede volver a pedir."],
			alClic = function(c) M.MenuAbandonar(c) end }
	end
	if guiaActual() and M.Restablecer then
		out[#out + 1] = { icono = "ic-ruta", titulo = L["Restablecer la guía que sigues…"],
			texto = L["Te ubica en el paso que te toca, con Deshacer."],
			alClic = function() M.Restablecer.Restablecer() end }
	end
	-- 1.4.0 (32): tus guías terminadas, con fecha y tiempo.
	local hechas = M.Historial and #M.Historial.Lista() or 0
	if hechas > 0 then
		out[#out + 1] = { icono = "ic-exito", titulo = L["Guías terminadas"],
			texto = M.Plural(hechas, L["%d guía terminada, con su fecha y su tiempo."], L["%d guías terminadas, con su fecha y su tiempo."]),
			alClic = function() M.Historial.Abrir() end }
	end
	local r = M.RutaActiva() or M.RutaEditada()
	if r and #r.tramos > 0 then
		out[#out + 1] = { icono = "ic-ruta", titulo = r.nombre, texto = M.Plural(#r.tramos, L["Tu ruta de %d tramo."], L["Tu ruta de %d tramos."]),
			alClic = function() M.Seguir(r) end }
	end
	return out
end
M.OpcionesPagina = opciones -- (1.3.2: para el banco)
M.AccionPagina = accion -- (1.3.7: para el banco)

-- 5. Los ajustes.
local function ajustes(padre)
	local g = K.GrupoAjustes(padre, { titulo = L["Cómo trabaja tu ruta"] })
	-- Aceptar y entregar (las de la guía, todas o solo las de tu ruta): en
	-- Ajustes > Misiones, con las demás misiones (1.2.0).
	g:Fila({ titulo = L["Aceptar y entregar misiones"],
		texto = L["Las de tu ruta, las de la guía o todas: se eligen en Ajustes > Misiones, con lo demás de las misiones."],
		control = function(f) return K.Boton(f, L["Abrir Misiones"], function() N.Abrir("questing") end, { tipo = "secundario" }) end })
	g:Fila({ titulo = L["Evitar misiones de grupo"],
		texto = L["Al armar tus rutas, Alfa deja fuera las que tienen enemigos élite, más fuertes, para ir en grupo."],
		control = function(f) return K.Interruptor(f, { clave = M.ID .. ".evitarGrupo" }) end })
	g:Fila({ titulo = L["Niveles arriba del tuyo"],
		texto = L["Qué tan difíciles pueden ser las misiones que Alfa elige (siempre de las que ya puedes tomar)."],
		control = function(f)
			local d = K.Deslizador(f, { min = 1, max = 4, paso = 1, clave = M.ID .. ".margen", formato = function(v) return format(L["+%d"], v) end })
			d.alfaAnchoFila = 200
			return d
		end })
	-- El rastreador es de la ruta (no de buscar cerca).
	g:Fila({ titulo = L["Mostrar más en el seguimiento"],
		texto = L["De fábrica el seguimiento muestra solo lo que estás haciendo; encendido, muestra el paso completo con sus notas."],
		-- (1.7.7, mejora 1: dice lo que ves y manda: prenderlo apaga «Modo compacto», Rastreador.lua Rs.MostrarMas)
		control = function(f) return K.Interruptor(f, { clave = M.ID .. ".seguimientoCompleto", get = mostrarMas, set = ponerMostrarMas }) end })
	return g
end

-- Los de buscar cerca (Cerca.lua).
local function ajustesCerca(padre)
	local g = K.GrupoAjustes(padre, { titulo = L["Llévame a…"] })
	g:Fila({ titulo = L["Botón «Llévame a…» en el rastreador"],
		texto = L["La lupa de la cabecera del rastreador abre el menú. También: /alfa cerca o tu tecla."],
		control = function(f) return K.Interruptor(f, { clave = M.ID .. ".cercaBoton" }) end })
	g:Fila({ titulo = L["«Llévame a…» en Inicio"],
		texto = L["Los lugares de siempre, a un clic: vender, reparar, tu instructor, el banco…"],
		control = function(f) return K.Interruptor(f, { clave = M.ID .. ".cercaHoy" }) end })
	g:Fila({ titulo = L["Aviso al poner la flecha"],
		texto = L["Un aviso corto con el lugar, su zona y el tiempo de camino."],
		control = function(f) return K.Interruptor(f, { clave = M.ID .. ".cercaAviso" }) end })
	return g
end

-- 3. «Más para tus misiones»: plegado al entrar al juego; quien viene por sus rutas lo abre (M.VerPagina).
local verMas = false
function M.VerMas(si)
	if si ~= nil then verMas = si and true or false rehacer() end
	return verMas
end
function M.VerPagina()
	verMas = true
	N.Abrir(M.ID)
end

-- 1.7.9 (55): «Ir» de un grupo de «Por terminar»: la flecha a la más cercana (la de menos tiempo medido, mejor si no es
-- gris; sin medida, la primera); a un grupo de mazmorra donde no estás, a su entrada.
function M.IrGrupo(g, grises)
	if type(g) ~= "table" then return false end
	if g.mazmorra and not g.aqui and g.mz then
		local Mz = rawget(_G, "AlfaMazmorras")
		if type(Mz) == "table" and type(Mz.Clave) == "function" and type(Mz.Entrada) == "function" then
			local ok, key = N.Intentar("rutas.irGrupo", Mz.Clave, g.mz)
			if ok and key then
				local ok2, si = N.Intentar("rutas.irGrupo", Mz.Entrada, key)
				if ok2 and si then return true end
			end
		end
	end
	local lejos = M.Indice and tonumber(M.Indice.LEJOS) or math.huge
	local mejor, mejorS, mejorGris
	for _, m in ipairs(g.misiones or {}) do
		local s = tonumber(m.seg)
		local gris = grises and grises[m.qid] or false
		if s and s < lejos then
			if not mejor or (mejorGris and not gris) or (gris == mejorGris and s < mejorS) then mejor, mejorS, mejorGris = m, s, gris end
		end
	end
	mejor = mejor or (g.misiones or {})[1]
	if not mejor then return false end
	if type(mejor.ir) == "function" then K.Llamar(mejor.ir) else AlfaRuta.LlevameMision(mejor.qid) end
	return true
end

-- 1.7.9 (57): con la página abierta, un cambio en tus bolsas solo la rehace si cambió algo que ella muestra: qué
-- misiones están listas y lo que llevas de los objetos que piden (la cuenta llega también por el Diario). Vender
-- diez cosas al comerciante eran hasta diez repintados de la página entera.
firmaBolsas = function()
	local Cp = N.Cliente
	local Q = rawget(_G, "C_QuestLog")
	local t = {}
	for _, q in ipairs(Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}) do
		t[#t + 1] = q .. (Cp.ListaParaEntregar(q) and "!" or "")
		local ok, objs = false, nil
		if type(Q) == "table" and Q.GetQuestObjectives then ok, objs = pcall(Q.GetQuestObjectives, q) end
		for _, o in ipairs(ok and type(objs) == "table" and objs or {}) do
			local tipo = type(o) == "table" and N.Leer(o.type) or nil
			if tipo == "item" then t[#t + 1] = tostring(N.LeerNumero(o.numFulfilled) or "?") end
		end
	end
	return table.concat(t, ",")
end

local function construir(view)
	vista = view
	view:HookScript("OnHide", soltarOrden)
	local t = K.Tablero(view, { margen = N.MargenPagina(), arriba = K.ESP.m })
	local x = t.Extra
	local barra = t:AgregarBloque(K.Barra(x))
	local linea = t:AgregarBloque(lineaDelgada(x)) -- (1.7.9, 68)
	local dentro = t:AgregarBloque(K.Rejilla(x, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s })
	-- 1.8.2 (6): las tres primeras de «Para ti» (ParaTi.lua: la misma lista de la pestaña), arriba de lo demás
	local secParaTi = t:AgregarBloque(K.Seccion(x, L["Para ti"]), { espacio = K.ESP.m })
	local paraTi = t:AgregarBloque(K.Rejilla(x, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s })
	local secListas = t:AgregarBloque(K.Seccion(x, L["Listas"]), { espacio = K.ESP.m })
	local listas = t:AgregarBloque(K.Rejilla(x, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s })
	local secFaltan = t:AgregarBloque(K.Seccion(x, L["Por terminar"]), { espacio = K.ESP.m })
	-- 1.7.8: «Por zona / Por continente / Todas juntas» y un grupo plegable por cada una (MisMisionesZonas.lua)
	local modo = t:AgregarBloque(K.Segmentos(x, { alCambiar = function(v) soltarOrden() Zm.PonerModo(v) rehacer() end }), { espacio = K.ESP.s })
	modo:SetOpciones({ { valor = "zona", texto = L["Por zona"] }, { valor = "continente", texto = L["Por continente"] },
		{ valor = "todas", texto = L["Todas juntas"] }, { valor = "rinde", texto = L["Lo que más rinde"] } })
	local gruposPila = t:AgregarBloque(K.Pila(x, { espacio = K.ESP.s }), { espacio = K.ESP.s })
	-- 1.7.9 (59): dentro de una mazmorra, «y N misiones de otras zonas» en una sola línea
	local otrasZonas = t:AgregarBloque(K.Rejilla(x, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s })
	local pool = {} -- { sec, rej, nombre } por grupo (se reutilizan; un grupo nuevo se agrega al final de la pila)
	local function grupoUI(i)
		local p = pool[i]
		if not p then
			p = { sec = gruposPila:Agregar(K.Seccion(gruposPila, ""), { espacio = K.ESP.m }),
				rej = gruposPila:Agregar(K.Rejilla(gruposPila, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s }) }
			-- 1.7.9 (55): plegar es un clic en el nombre del grupo (el enlace de la derecha ahora es «Ir»)
			local b = CreateFrame("Button", nil, p.sec)
			b:SetPoint("TOPLEFT", p.sec.Titulo, "TOPLEFT", -12, 4)
			b:SetPoint("BOTTOMRIGHT", p.sec.Cuenta, "BOTTOMRIGHT", 4, -4)
			b:RegisterForClicks("LeftButtonUp")
			N.Clic(b, function(self)
				local clave = self.alfaClave
				if not clave then return end
				Zm.Plegar(clave, not Zm.Plegado(clave))
				rehacer()
			end)
			p.nombre = b
			pool[i] = p
		end
		return p
	end
	local todasFaltan = {} -- (para el banco: todas las tarjetas de «Por terminar», de todos los grupos)
	local faltan = { elementos = todasFaltan }
	local secGrupo = t:AgregarBloque(K.Seccion(x, L["Lo que lleva tu grupo"]), { espacio = K.ESP.m })
	local grupo = t:AgregarBloque(K.Rejilla(x, { min = 600, gap = 6, variante = "compacta" }), { espacio = K.ESP.s })
	local secMas = t:AgregarBloque(K.Seccion(x, L["Más para tus misiones"]), { espacio = K.ESP.l })
	local otras = t:AgregarBloque(K.Rejilla(x, { min = 200 }), { espacio = K.ESP.m })
	-- (lo plegado no se arma hasta que se pide)
	local bloques
	M.PaginaUI = { paraTi = paraTi, secParaTi = secParaTi, barra = barra, linea = linea, dentro = dentro, listas = listas, faltan = faltan, grupo = grupo, mas = secMas, otras = otras,
		modo = modo, grupos = {}, otrasZonas = otrasZonas, vista = view } -- (para el banco)
	-- 1.7.8: «Por terminar» por grupos: { clave, nombre, n, aqui, mazmorra, plegado, sec, rej } en el orden de la página.
	local function pintarFaltan(fa)
		local ui = M.PaginaUI
		local hay = #fa > 0
		K.Mostrar(modo, hay and #fa > 1)
		modo:SetValor(Zm.Modo())
		if hay then fijar(fa) end
		local enOrden = Zm.Modo() == "rinde"
		if enOrden then fa = porRinde(fa) end
		local grupos = hay and Zm.Agrupar(fa) or {}
		-- (se vacía después de agrupar: Agrupar respira entre misión y misión)
		for i = #todasFaltan, 1, -1 do todasFaltan[i] = nil end
		local grises = hay and grisesAhora() or nil
		local info = {}
		local fuera = 0 -- (59: las de otras zonas, escondidas dentro de la mazmorra)
		for i, g in ipairs(grupos) do
			local p = grupoUI(i)
			local plegado = not g.todas and Zm.Plegado(g.clave)
			local n = #g.misiones
			local misiones = enOrden and g.misiones or grisesAlFinal(g.misiones, grises)
			if g.fuera then
				fuera = fuera + n
				K.Mostrar(p.sec, false)
			elseif g.todas then
				K.Mostrar(p.sec, false)
			else
				local titulo = g.aqui and format(L["%s · aquí estás"], g.nombre) or g.nombre
				-- 1.7.9 (55): «Ir» = la flecha a la más cercana del grupo (o a la entrada de la mazmorra)
				p.sec:Set(titulo, { cuenta = n, enlace = { texto = L["Ir"], alClic = function() M.IrGrupo(g, grises) end } })
				if p.sec.Enlace then
					K.ConInfo(p.sec.Enlace, L["Ir"], (g.mazmorra and not g.aqui) and L["La flecha a la entrada de la mazmorra."]
						or L["La flecha a la misión más cercana de este grupo."])
				end
				p.nombre.alfaClave = g.clave
				K.ConInfo(p.nombre, g.nombre, plegado and L["Clic: ver sus misiones."] or L["Clic: ocultar sus misiones."])
				K.Mostrar(p.sec, true)
			end
			local escondido = plegado or g.fuera
			p.rej:Llenar(escondido and {} or renglones(misiones, g.mazmorra and "ic-mazmorra" or "ic-misiones", "neutro", grises, enOrden))
			if not escondido then apagarGrises(p.rej) end
			K.Mostrar(p.rej, not escondido)
			for _, e in ipairs(p.rej.elementos) do todasFaltan[#todasFaltan + 1] = e end
			info[i] = { clave = g.clave, nombre = g.nombre, n = n, aqui = g.aqui, mazmorra = g.mazmorra, otras = g.otras, plegado = plegado,
				fuera = g.fuera, sec = p.sec, rej = p.rej, nombreBoton = p.nombre }
		end
		for i = #grupos + 1, #pool do
			K.Mostrar(pool[i].sec, false)
			K.Mostrar(pool[i].rej, false)
		end
		K.Mostrar(gruposPila, hay)
		otrasZonas:Llenar(fuera > 0 and { { variante = "compacta", icono = "ic-misiones", tono = "neutro",
			titulo = M.Plural(fuera, L["y %d misión de otra zona"], L["y %d misiones de otras zonas"]),
			uso = L["Misiones de otras zonas"], ayuda = L["Clic: verlas también (hasta que salgas de la mazmorra)."],
			alClic = function() Zm.VerOtras() rehacer() end } } or {})
		K.Mostrar(otrasZonas, fuera > 0)
		ui.grupos = info
	end
	K.EnPagina(view, t, function()
		local a = accion()
		-- 1.7.9 (68): con misiones listas, la tarjeta de siempre; sin ninguna, la línea delgada.
		-- 1.9.5: y debajo de esa tarjeta, la tanda con «¿Cuánto tiempo tienes?».
		local delgada = a
		if not a.delgada then
			barra:Set(a)
			delgada = tandaDebajo()
		end
		if delgada then linea:Set(delgada) end
		K.Mostrar(barra, not a.delgada)
		K.Mostrar(linea, delgada ~= nil)
		local mz = mazmorra(true)
		local botin = mz and botinAqui() or nil -- (1.7.9, 54)
		mz = mz or vueltaPendiente()
		if mz or not convieneKey then -- (1.9.6: la que te conviene, ya puesta, no parpadea mientras se vuelve a mirar)
			dentro:Llenar(botin and { mz, botin } or { mz })
			K.Mostrar(dentro, mz ~= nil)
		end
		-- 1.8.2 (6): tres renglones de «Para ti» (el mismo «Ir» de la pestaña: cambia lo que sigues)
		N.OtroCuadro() -- (1.9.1, 24: lo de mazmorras son 20 ms o más la primera vez, en una PC lenta: en su propio cuadro)
		-- 1.9.6 (1): una sola línea de mazmorra: la de adentro, tu vuelta a medias o la que te conviene
		-- (en combate se queda como estaba: no se piensa nada)
		if mz then convieneKey = nil
		elseif not (InCombatLockdown and InCombatLockdown()) then
			local cv = conviene()
			dentro:Llenar({ cv })
			K.Mostrar(dentro, cv ~= nil)
			N.Respiro()
		end
		local Pt = M.ParaTi
		local tres = {}
		if Pt and Pt.Mejores then
			-- (1.9.4: abrir la página no carga los datos del mundo de un jalón: los lee H.Listas en el fondo y avisa)
			if M.BD.Listo() then Pt.Pedir() end
			if Pt.Estado() == "listo" then N.Una("rutas.pagina.tanda", 0.5, pensarTanda) end
			for _, f in ipairs((Pt.Mejores(convieneKey and 4 or 3))) do
				if #tres < 3 and not (convieneKey and f.key == convieneKey) then
					tres[#tres + 1] = { variante = "compacta", icono = "ic-descubrir", tono = "acento", titulo = Pt.Titulo(f),
					texto = M.LineaParaTi and (M.LineaParaTi(f)) or nil, uso = format(L["Para ti: %s"], L["Ir"] .. " " .. (#tres + 1)), -- (un nombre por renglón: nunca dos iguales en la página)
					valor = L["Ir"], ayuda = L["Clic: lo sigues (cambia lo que sigues ahora)."],
					alClic = function() Pt.IrDe(f, "misiones") end }
				end
			end
		end
		N.Respiro()
		secParaTi:Set(L["Para ti"], { cuenta = #tres > 0 and #tres or nil,
			enlace = { texto = L["Ver todo"], alClic = function() N.Abrir("parati") end } })
		paraTi:Llenar(tres)
		K.Mostrar(secParaTi, #tres > 0)
		K.Mostrar(paraTi, #tres > 0)
		N.Respiro()
		local li, fa = misMisiones()
		N.Respiro()
		firmaPintada = firmaBolsas() -- (1.7.9, 57)
		listas:Llenar(renglones(li, "ic-exito", "exito"))
		K.Mostrar(secListas, #li > 0)
		K.Mostrar(listas, #li > 0)
		secFaltan:Set(L["Por terminar"], { cuenta = #fa > 0 and #fa or nil })
		K.Mostrar(secFaltan, #fa > 0)
		pintarFaltan(fa)
		N.Respiro()
		local gr = delGrupo()
		grupo:Llenar(gr)
		K.Mostrar(secGrupo, #gr > 0)
		K.Mostrar(grupo, #gr > 0)
		secMas:Set(L["Más para tus misiones"], { enlace = { texto = verMas and L["Ocultar"] or L["Ver"], alClic = function() M.VerMas(not verMas) end } })
		K.Mostrar(otras, verMas)
		if verMas then
			otras:Llenar(opciones())
			if not bloques then
				bloques = { t:AgregarBloque(M.BloqueMisiones(x, rehacer)), t:AgregarBloque(M.BloqueRutas(x, rehacer), { espacio = K.ESP.xl }),
					t:AgregarBloque(ajustes(x), { espacio = K.ESP.xl }) }
				if M.Cerca then bloques[#bloques + 1] = t:AgregarBloque(ajustesCerca(x), { espacio = K.ESP.l }) end
			end
		end
		for _, b in ipairs(bloques or {}) do
			K.Mostrar(b, verMas)
			if verMas then
				if b.Llenar then b:Llenar() else b:Refrescar() end
			end
		end
	end)
end

-- Lo que cambia en el juego se ve en la página abierta.
local pendiente = false
local function luego()
	if pendiente or not (vista and vista:IsVisible()) then return end
	pendiente = true
	N.Despues(0.4, function() pendiente = false rehacer() end)
end
-- 1.8.5 (encontrar 3): con una misión con tiempo corriendo, lo que queda se repinta cada 15 s (no cada segundo).
local ultimoReloj = 0
N.Escuchar("QUEST_TIMER", function()
	local t = GetTime and GetTime() or 0
	if t - ultimoReloj < 15 or not (vista and vista:IsVisible()) then return end
	ultimoReloj = t
	luego()
end)
N.Evento("QUEST_TURNED_IN", luego)
N.Evento("QUEST_ACCEPTED", luego)
N.Evento("QUEST_REMOVED", luego)
N.Evento("ZONE_CHANGED_NEW_AREA", function() soltarOrden() luego() end) -- 1.7.8: «Por terminar» pone primero la zona donde estás
M.AlDiario("pagina", luego) -- 1.5.9: una misión que queda lista pasa a «Listas» con la página abierta
M.Escuchar("MARCAS", luego) -- 1.9.9: ya se sabe qué recompensas te mejoran
M.Escuchar("PARATI", luego) -- 1.8.2 (6): lo de «Para ti» llegó o cambió
-- 1.7.9 (57): solo si cambió lo que la página muestra (firmaBolsas)
N.Evento("BAG_UPDATE_DELAYED", function()
	if pendiente or not (vista and vista:IsVisible()) then return end
	local ok, f = N.Intentar("rutas.firmaBolsas", firmaBolsas)
	if ok and f == firmaPintada then return end
	luego()
end)
N.Escuchar("ALFA_GUIA", luego)
N.Escuchar("ALFA_GUIA_PASO", luego)
N.Escuchar("ALFA_HACER", luego)
N.Escuchar("ALFA_MAZMORRAS_CUENTAS", luego) -- (1.9.6: ya se sabe cuántas mejoras hay para ti en cada mazmorra)
N.Escuchar("ALFA_MAZMORRA_VUELTA", luego) -- (1.9.6: tu vuelta a medias aparece o se cierra)
N.Escuchar("PARTY_PROGRESS", luego) -- (1.7.1: lo que lleva tu grupo)
N.Evento("GROUP_ROSTER_UPDATE", luego)
M.Escuchar("NIVEL", luego)
M.Escuchar("SEGUIR", luego)
M.Escuchar("CERRAR", luego)

-- ruta.soloRuta: el ajuste que lee Comodidades (y el primer arranque).
N.Fabrica("ruta", { soloRuta = true })

-- Para la búsqueda de ajustes de la ventana de Alfa (la página es propia):
-- los mismos ajustes de arriba; los de buscar cerca, si está.
local function hayCerca() return M.Cerca ~= nil end
local CONTROLES = {
	-- behavior.autoAccept y behavior.autoTurnin no van aquí: son del motor (la
	-- búsqueda los encuentra en Misiones) y «Restablecer la página» de Ruta no
	-- debe tocarlos.
	{ kind = "toggle", key = M.ID .. ".evitarGrupo", label = L["Evitar misiones de grupo"],
		help = L["Al armar tus rutas, Alfa deja fuera las que tienen enemigos élite, más fuertes, para ir en grupo."], search = "group quests, elite quests, skip" },
	{ kind = "slider", key = M.ID .. ".margen", label = L["Niveles arriba del tuyo"], min = 1, max = 4, step = 1,
		format = function(v) return format(L["+%d"], v) end,
		help = L["Qué tan difíciles pueden ser las misiones que Alfa elige (siempre de las que ya puedes tomar)."],
		search = "levels above, quest level, difficulty" },
	{ kind = "toggle", key = M.ID .. ".seguimientoCompleto", label = L["Mostrar más en el seguimiento"], get = mostrarMas, set = ponerMostrarMas,
		help = L["De fábrica el seguimiento muestra solo lo que estás haciendo; encendido, muestra el paso completo con sus notas."],
		search = "tracker, full step, notes" },
	-- 1.7.8: cómo se agrupa «Por terminar» (el selector de la página hace lo mismo)
	{ kind = "dropdown", key = M.ID .. ".agrupar", label = L["Agrupar tus misiones por terminar"],
		help = L["Por zona (la tuya primero), por continente, todas juntas o primero las que más rinden. Cada grupo se pliega con un clic."],
		choices = function()
			return { { value = "zona", label = L["Por zona"] }, { value = "continente", label = L["Por continente"] }, { value = "todas", label = L["Todas juntas"] }, { value = "rinde", label = L["Lo que más rinde"] } }
		end, search = "group quests, zone, continent, dungeon, agrupar, zona, continente, mazmorra" },
	{ kind = "toggle", key = M.ID .. ".cercaBoton", label = L["Botón «Llévame a…» en el rastreador"], needs = hayCerca,
		help = L["La lupa de la cabecera del rastreador abre el menú. También: /alfa cerca o tu tecla."], search = "nearby, search nearby, tracker button" },
	{ kind = "toggle", key = M.ID .. ".cercaHoy", label = L["«Llévame a…» en Inicio"], needs = hayCerca,
		help = L["Los lugares de siempre, a un clic: vender, reparar, tu instructor, el banco…"], search = "nearby, today page" },
	{ kind = "toggle", key = M.ID .. ".cercaAviso", label = L["Aviso al poner la flecha"], needs = hayCerca,
		help = L["Un aviso corto con el lugar, su zona y el tiempo de camino."], search = "nearby, arrow toast" },
}

-- "Solo las misiones de mi ruta", en Ajustes > Misiones > Misiones (1.2.0).
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = "Faster questing", controls = {
			{ kind = "toggle", key = "ruta.soloRuta", label = L["Aceptar y entregar solo las misiones de mi ruta"],
				help = L["Alfa no toma misiones que no sirven a tu ruta, ni las entrega solas. Lo respeta también «todas las misiones»."],
				search = "only route quests, quest automation" },
		} })
	if not ok then N.Error(err) end
end

-- 1.2.8: lo que Alfa te dice en el camino, en Ajustes > Misiones > Misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["En el camino"], controls = {
			{ kind = "toggle", key = M.ID .. ".vueltaEntregar", label = L["Ofrecer «Entregar lo listo»"],
				help = L["Con 2 o más misiones listas, el rastreador ofrece llevarte a entregarlas por el camino más corto."],
				search = "turn in route, hand in, ready quests" },
			{ kind = "toggle", key = M.ID .. ".piedraHogar", label = L["Sugerir la piedra de hogar"],
				help = L["Si casi todo lo que vas a entregar está en el pueblo de tu piedra y estás lejos, Lya te lo dice."],
				search = "hearthstone, bind location, turn in" },
			{ kind = "toggle", key = M.ID .. ".zonaPeligrosa", label = L["Avisar de zonas peligrosas"],
				help = L["Al entrar a una zona con enemigos muy arriba de tu nivel, un aviso corto (una vez por zona)."],
				search = "dangerous zone, zone level, high level" },
		} })
	if not ok then N.Error(err) end
end

-- 1.2.9: tu guía, más lista (Nivel, Grupo, Siguiente y Vuelo.lua), en Ajustes > Misiones > Misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["Tu guía, más lista"], controls = {
			{ kind = "toggle", key = M.ID .. ".nivelClaro", label = L["Pasos de nivel claros"],
				help = L["En un paso de «Sube al nivel», cuánta experiencia te falta y dónde rinde más: enemigos de tu nivel que cuentan para tus misiones."],
				search = "level step, xp, experience, grind, where to level" },
			{ kind = "toggle", key = M.ID .. ".avisoElite", label = L["Avisar de misiones de élite"],
				help = L["Antes de una misión de élite o de grupo, un aviso con «Llamar a la manada»."],
				search = "elite quest, group quest, call the pack" },
			{ kind = "toggle", key = M.ID .. ".compartirMisiones", label = L["Ofrecer compartir misiones"],
				help = L["En grupo, si alguien no tiene una misión tuya, un botón para compartírsela."],
				search = "share quest, party, group" },
			{ kind = "toggle", key = M.ID .. ".siguienteGuia", label = L["Proponer la siguiente guía"],
				help = L["Al terminar una guía, la que sigue para tu nivel a un clic."],
				search = "next guide, guide finished, continue" },
			-- 1.3.8: la tarjeta de «¡Terminaste esta guía!» del rastreador (Rastreador.lua).
			{ kind = "toggle", key = M.ID .. ".tarjetaFin", label = L["Enseñar la tarjeta al terminar una guía"],
				help = L["Al terminar una guía, el rastreador te festeja y te enseña la que sigue. Con su X la cierras."],
				search = "guide finished, completed, next guide card, tarjeta, terminada" },
			{ kind = "toggle", key = M.ID .. ".vueloListo", label = L["Marcar el mejor vuelo"],
				help = L["Con el mapa de vuelos abierto, marca el destino más cerca de tu paso de ahora."],
				search = "flight master, taxi, flight map, fly" },
			-- 1.3.8
			{ kind = "toggle", key = M.ID .. ".tomaGrifo", label = L["Proponer tomar el grifo"],
				help = L["Si vas a caminar lejos y un vuelo te ahorra tiempo, el rastreador te dice desde dónde volar y cuánto ahorras."],
				search = "flight, gryphon, wyvern, save time, fly, grifo, vuelo" },
			{ kind = "toggle", key = M.ID .. ".peligroCamino", label = L["Avisar si tu camino pasa por una zona peligrosa"],
				help = L["Antes de llegar, el rastreador te dice si tu camino o tu destino están en una zona con enemigos muy arriba de tu nivel."],
				search = "dangerous zone, path, route, high level, peligro, camino" },
			{ kind = "toggle", key = M.ID .. ".sugerirRutaGrupo", label = L["Sugerir rutas de mi grupo"],
				help = L["En grupo, si un compañero lleva misiones que tú no, el rastreador te propone pedírselas y seguir su ruta."],
				search = "group route, party quests, follow route, ruta de grupo" },
			-- 1.5.5: la ruta del compañero que sigues, también en el minimapa (RutaGrupo.lua)
			{ kind = "toggle", key = M.ID .. ".rutaGrupoMinimapa", label = L["La ruta de tu compañero en el minimapa"],
				help = L["Cuando sigues la ruta de alguien de tu grupo, su destino sale también en el minimapa, no solo en los mapas."],
				search = "group route, minimap, follow, ruta de grupo, minimapa" },
			-- 1.4.0 (diario, 90)
			{ kind = "toggle", key = M.ID .. ".aprenderTodo", label = L["«Aprender todo» en el entrenador"],
				help = L["Con la ventana del entrenador abierta, un botón aprende de un clic todo lo que te alcanza, empezando por lo más barato."],
				search = "trainer, train all, learn all, entrenador, aprender todo, hechizos" },
		} })
	if not ok then N.Error(err) end
end

-- 1.3.0: tus misiones y tus viajes, en Ajustes > Misiones > Misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["Tus misiones y tus viajes"], controls = {
			{ kind = "toggle", key = M.ID .. ".circuito", label = L["Misiones cerca"],
				help = L["Todas las misiones de tu zona (las que llevas y las que puedes tomar) en el mejor orden, como una guía."],
				search = "zone route, optimal order, all quests, circuit" },
			{ kind = "toggle", key = M.ID .. ".grises", label = L["Avisar de misiones grises"],
				help = L["Una lista de las grises que ya no valen la pena, con «Abandonar» en cada una (tú lo confirmas)."],
				search = "grey quests, gray, abandon, trivial" },
			{ kind = "toggle", key = M.ID .. ".objetoBoton", label = L["Botón del objeto de misión más claro"],
				help = L["Junto al botón, el nombre del objeto y cuánto llevas; una huella late cuando ya lo puedes usar."],
				search = "quest item button, use item, keybind" },
			-- 1.4.2 (Senalar.lua)
			{ kind = "toggle", key = M.ID .. ".senalarObjetos", label = L["Señalar los objetos de tus misiones"],
				help = L["Mientras una misión te pide tocar algo, el juego marca con su ícono el objeto de enfrente y tu tecla de interactuar lo toma. Al terminar, tu configuración vuelve como estaba."],
				search = "quest objects, glow, highlight, sparkle, interact, soft target" },
			-- 1.4.2 (IrMision.lua, ListaAviso.lua, AlSubir.lua, Pendientes.lua)
			{ kind = "toggle", key = M.ID .. ".llevameMision", label = L["«Alfa: llévame» en tu registro de misiones"],
				help = L["Clic derecho en una misión de tu registro o de su seguimiento: la flecha va a lo que te falta, o a quien la recibe si ya está lista."],
				search = "quest log, arrow, waypoint, go to quest, llevame, mision" },
			{ kind = "toggle", key = M.ID .. ".avisoLista", label = L["Avisar cuando una misión queda lista"],
				help = L["Si terminas una misión que tu guía no va a entregar, un aviso dice con quién se entrega y te lleva de un clic."],
				search = "quest complete, ready to turn in, hand in, lista, entregar" },
			{ kind = "toggle", key = M.ID .. ".nuevasNivel", label = L["Misiones nuevas al subir de nivel"],
				help = L["Si no vas siguiendo una guía, al subir de nivel Alfa te dice qué misiones se abren cerca de ti."],
				search = "level up, new quests, available quests, nivel, nuevas" },
			{ kind = "toggle", key = M.ID .. ".pendientesZona", label = L["Recordar tus misiones al volver a una zona"],
				help = L["Al llegar a una zona donde dejaste 2 o más misiones a medias (que tu guía no lleva), un aviso con «Llévame a la más cercana»."],
				search = "zone, unfinished quests, reminder, pendientes, zona" },
			{ kind = "toggle", key = M.ID .. ".cadenaCompleta", label = L["Ver la cadena completa"],
				help = L["En el menú de una misión: toda su cadena, lo que ya hiciste y el premio del final."],
				search = "quest chain, follow up, final reward" },
			{ kind = "toggle", key = M.ID .. ".xpEntrega", label = L["La experiencia de cada entrega"],
				help = L["En el seguimiento: «+1,250 XP» junto a cada misión por entregar, y si con ella subes de nivel."],
				search = "xp, experiencia, entregar, turn in, level up" },
			{ kind = "toggle", key = M.ID .. ".mapaGrupo", label = L["Misiones de tu grupo en el mapa"],
				help = L["En grupo, dónde está lo que pide cada misión y quién la lleva."],
				search = "party quests, group map, members objectives" },
			{ kind = "toggle", key = M.ID .. ".llevame", label = L["Llévame a…"],
				help = L["De donde estés a cualquier lugar, con vuelos, barcos, zepelines, portales y a pie, y la lista de tramos."],
				search = "travel, take me to, route, boat, zeppelin, portal" },
			{ kind = "toggle", key = M.ID .. ".horarios", label = L["Horarios de barcos y zepelines en el mapa"],
				help = L["Cada muelle con cuánto falta para que llegue su barco o zepelín."],
				search = "boat schedule, zeppelin timer, countdown, transport" },
		} })
	if not ok then N.Error(err) end
end

-- 1.4.0: tu guía, más clara (25-31), en Ajustes > Misiones > Misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["Tu guía, más clara"], controls = {
			{ kind = "toggle", key = M.ID .. ".avanceTiempo", label = L["El avance y el tiempo que falta"],
				help = L["En la cabecera del seguimiento: los pasos, el % y cuánto te falta por tu ritmo."],
				search = "progress, percent, time left, eta, avance, tiempo" },
			{ kind = "toggle", key = M.ID .. ".saltarNivel", label = L["Ofrecer «Saltar a mi nivel»"],
				help = L["Si tu guía va atrás de tu nivel, el rastreador te ofrece ir a la parte que te toca."],
				search = "skip to my level, behind, outleveled, saltar, nivel" },
			{ kind = "toggle", key = M.ID .. ".avisoCadena", label = L["Avisar antes de abandonar una cadena"],
				help = L["Al abandonar una misión que abre otras: cuántas siguen, su experiencia y el premio del final."],
				search = "abandon quest, chain, follow up, cadena, abandonar" },
			{ kind = "toggle", key = M.ID .. ".recompensaGuia", label = L["Qué recompensa elegir"],
				help = L["En cada entrega, la recompensa que le sirve a tu clase (la mejora más grande)."],
				search = "quest reward, choose reward, upgrade, recompensa" },
			{ kind = "toggle", key = M.ID .. ".entregaMinimapa", label = L["Marcar en el minimapa a quien recibe la misión"],
				help = L["Al acercarte a entregar una misión de tu guía, el minimapa marca al PNJ con su nombre."],
				search = "turn in npc, minimap, quest giver, entregar, minimapa" },
			{ kind = "toggle", key = M.ID .. ".cerrarCiudad", label = L["Al final, a la ciudad: entrenar y vender"],
				help = L["Al acabar tu ruta de «Terminar mis misiones», Alfa arma una sola vuelta con lo que tengas pendiente en la ciudad: buzón, banco, subasta, comerciante e instructores."],
				search = "trainer, vendor, repair, city, ciudad, entrenar, vender" },
			{ kind = "toggle", key = M.ID .. ".comprarFalta", label = L["«Comprar lo que falta» en las guías de oficio"],
				help = L["En el paso de tus materiales, un botón que pasa lo que te falta a tu lista de compras."],
				search = "profession, materials, shopping list, auction, comprar, materiales" },
		} })
	if not ok then N.Error(err) end
end

-- 1.2.9: Lya sabe contar lo nuevo de la ruta (Pregúntale a Lya).
N.Evento("PLAYER_LOGIN", function()
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Ensenar) == "function") then return end
	for _, p in ipairs({
		{ id = "rutas.nivel", icono = "ic-nivel", pregunta = L["¿Cuánto me falta para el nivel de mi guía?"],
			respuesta = L["Cuando tu guía dice «Sube al nivel», el rastreador te dice cuánta experiencia te falta y dónde rinde más: enemigos de tu nivel que también cuentan para tus misiones. «Llévame» y la flecha te lleva."] },
		{ id = "rutas.compartir", icono = "ic-manada", pregunta = L["¿Cómo comparto una misión con mi grupo?"],
			respuesta = L["En grupo, si alguien no tiene una misión que tú llevas, el rastreador te lo dice con «Compartir». Un clic y se la ofreces."] },
		{ id = "rutas.siguiente", icono = "ic-ruta", pregunta = L["¿Qué hago al terminar una guía?"],
			respuesta = L["Al terminarla, te propongo la siguiente para tu nivel. Un clic en «Seguir con…» y seguimos de caza."] },
		{ id = "rutas.vuelo", icono = "ic-huella", pregunta = L["¿A dónde vuelo?"],
			respuesta = L["Con el mapa de vuelos abierto, marco con una huella el destino más cerca de tu paso de ahora."] },
		-- 1.3.0
		{ id = "rutas.circuito", icono = "ic-ruta", pregunta = L["¿En qué orden hago las misiones de mi zona?"],
			respuesta = L["Toca «Misiones cerca» (en Misiones o en el menú del rastreador): junto las que llevas y las que puedes tomar aquí y te llevo por el camino más corto."] },
		{ id = "rutas.grises", icono = "ic-misiones", pregunta = L["¿Qué misiones grises puedo abandonar?"],
			respuesta = L["Las que ya no te dan casi nada y no abren otra que valga la pena. En Misiones, «Misiones grises»: cada una con su «Abandonar»."] },
		{ id = "rutas.cadena", icono = "ic-ruta", pregunta = L["¿Cómo veo toda la cadena de una misión?"],
			respuesta = L["Clic derecho en la misión, en tu registro o en el rastreador: «Ver la cadena completa». Te digo cuáles hiciste y el premio del final."] },
		{ id = "rutas.llevame", icono = "ic-huella", pregunta = L["¿Cómo llego a otro lugar?"],
			respuesta = L["«Llévame a…» (en Inicio, tu tecla o /alfa llevame): eliges el lugar y te llevo con vuelos, barcos, zepelines y portales, tramo por tramo."] },
		{ id = "rutas.barcos", icono = "ic-reloj", pregunta = L["¿Cuándo sale el barco?"],
			respuesta = L["Abre el mapa: cada muelle dice cuánto falta para que llegue su barco o zepelín."] },
	}) do
		p.modulo = M.ID
		pcall(Lya.Ensenar, p)
	end
end)

N.Modulo({
	id = M.ID, nombre = L["Mis misiones"], icono = "ic-misiones", orden = 12,
	subtitulo = L["Lo que llevas y qué ya puedes entregar."],
	ajustes = { margen = 2, evitarGrupo = true, agrupar = "zona" },
	controles = CONTROLES,
	construir = construir,
})

-- 1.4.3: antes de tomarla, antes de irte y por el camino (Escolta, EnBanco,
-- SalirZona, Cadena, Montura), en Ajustes > Misiones > Misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["Antes de tomarla y antes de irte"], controls = {
			{ kind = "toggle", key = M.ID .. ".avisoEscolta", label = L["Avisar de misiones de escolta o con tiempo"],
				help = L["Al abrir una misión para aceptarla: si hay que acompañar a alguien o tiene reloj, te lo digo antes de que la tomes."],
				search = "escort, timed quest, timer, escolta, tiempo, reloj" },
			{ kind = "toggle", key = M.ID .. ".avisoBanco", label = L["Avisar si ya tienes lo que pide"],
				help = L["Si una misión pide algo que ya guardaste en tu banco o tiene otro de tus personajes, te lo digo; y al abrir el banco, qué sacar."],
				search = "bank, quest item, alt, banco, objeto, otro personaje" },
			{ kind = "toggle", key = M.ID .. ".avisoSalir", label = L["Avisar antes de irte con misiones por entregar"],
				help = L["Al volar, usar tu piedra o tomar un barco, si dejas aquí misiones listas para entregar."],
				search = "leave zone, turn in, ready quests, hearthstone, flight, salir, entregar" },
			{ kind = "toggle", key = M.ID .. ".cadenaFalta", label = L["Decir cuánto falta de cada cadena"],
				help = L["Al entregar una misión de una cadena: cuántas te faltan para terminarla y qué da al final."],
				search = "quest chain, remaining, final reward, cadena, faltan" },
			{ kind = "dropdown", key = M.ID .. ".montura", label = L["El camino de la flecha"],
				help = L["En montura, la flecha prefiere cabalgar a esperar un barco o un vuelo que apenas ahorra. Los tiempos que ves son los de verdad."],
				choices = function()
					return { { value = "auto", label = L["Según vaya (a pie o montado)"] }, { value = "pie", label = L["Siempre a pie"] },
						{ value = "montura", label = L["Siempre en montura"] } }
				end, search = "mount, on foot, route, path, montura, a pie, camino" },
		} })
	if not ok then N.Error(err) end
end

-- 1.5.9: lo de misiones y lugares, primero en el buscador de Alfa («entregar», «vender», «instructor»...).
N.AlConectar(function()
	local V = N.Ventana
	if not (V and V.Accion) then return end
	local function poner(clave, texto, icono, palabras, fn, si)
		V.Accion({ clave = "rutas." .. clave, texto = texto, icono = icono, boton = L["Ir"], palabras = palabras, hacer = fn, si = si })
	end
	poner("entregar", L["Entregar lo listo"], "ic-exito", "entregar entrega misiones mision lista listas cobrar completas turn in hand in quests", entregar)
	poner("cerca", L["Misiones cerca"], "ic-misiones", "misiones mision cerca zona recoger tomar aceptar circuito pickup nearby quests", cerca)
	poner("terminar", L["Terminar mis misiones"], "ic-misiones", "terminar cerrar misiones mision registro acabar finish quests log", function() AlfaRuta.CerrarTodo("buscador") end)
	poner("llevame", L["Llévame a…"], "ic-seguir", "llevame ir viajar viaje lugar ciudad travel go take me", function() M.Viaje.Abrir() end,
		function() return M.Viaje ~= nil and N.Ajuste(M.ID .. ".llevame") ~= false end)
	poner("guia", L["Seguir mi guía"], "ic-guia", "guia guide seguir subir nivel leveling", function() M.Empezar() end, function() return guiaActual() ~= nil end)
	poner("otraguia", L["Elegir otra guía"], "ic-guia", "guia guias guide elegir cambiar otra biblioteca leveling", function() N.Emitir("SHOW_PICKER") end)
	poner("conseguir", L["Conseguir un objeto"], "ic-bolsas", "conseguir objeto item juntar farmear farm plan planes meta metas", function() M.VistaConseguir.Abrir() end,
		function() return M.VistaConseguir ~= nil end)
	if not M.Cerca then return end
	for _, d in ipairs({ { "vendor", "vender vendedor comerciante basura grises sell" }, { "repair", "reparar reparacion equipo armadura repair" },
		{ "class", "instructor entrenador maestro clase habilidades aprender trainer" }, { "auction", "subasta subastas vender auction house" },
		{ "bank", "banco bank" }, { "innkeeper", "posada posadero hogar piedra descansar inn" }, { "mailbox", "buzon correo cartas mail" },
		{ "flight", "vuelo vuelos grifo volar flight" } }) do
		local tipo = d[1]
		poner("lugar." .. tipo, function() return format(L["Llévame: %s"], M.Cerca.Nombre(tipo)) end, "ic-seguir", d[2], function() M.Cerca.Ir(tipo) end)
	end
end)
