-- Alfa - Builds: el módulo (toxic3000 / La Jauría). GPL-3.0.
--
-- La página Talentos de Alfa: qué talento poner ahora y por qué, con
-- Aplicar en un clic fuera de combate; tu objetivo y tu estilo en dos clics;
-- el árbol y el plan por nivel. También el equipo y las estadísticas de tu
-- build y compartirlo con la manada.
--
--   M.Eleccion() -> { objetivo, estilo, build }
--   M.ElegirBuild(objetivo, estilo, spec?)  ;  M.UsarBuild(id)
--   M.BuildElegido() -> build | nil
--   M.SpecActual() -> clave de rama con más puntos | nil
--   M.Estado() -> { build, vivo, foto, res, st, plan }   (lo que leen la página y los avisos)
--   M.PorQue(build, pick) -> texto, propio (true: lo dice el build; false: lo que hace según el juego)
--   M.Siguiente() -> el siguiente talento, con todo lo que hace falta para mostrarlo
--   M.PedirAplicar()   vista previa en un diálogo del Kit y, si aceptas, aplica
--
-- Contrato con otras áreas (docs/PLAN-1.0.md):
--   AlfaBuilds.SiguienteTalento() -> { nombre, icono, porque, ... } | nil
--   AlfaBuilds.Abrir(vista?)  ;  AlfaBuilds.Aplicar()
-- Al cambiar tus talentos, tu build o tus puntos se avisa ALFA_TALENTOS.

-- 1.3.6: en lo que lees dice «plan de talentos» en vez de «build» (las claves de datos y los comandos siguen igual).
local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit
local T = M.Arbol

local format, max, floor = string.format, math.max, math.floor

local function datos() return N.DatosPersonaje(M.ID) end
local function nivel() return N.Cliente.Legible(UnitLevel("player")) or 1 end
-- 1.7.9 (3): ¿ya en el nivel máximo del juego? (sin dato del juego, no)
local function enNivelMaximo()
	local f = rawget(_G, "GetMaxPlayerLevel")
	local mx = type(f) == "function" and N.Cliente.Legible(f()) or nil
	return type(mx) == "number" and nivel() >= mx
end

---------------------------------------------------------------------------
-- Elección del build
---------------------------------------------------------------------------

function M.SpecActual()
	local vivo = T.Actual()
	local dc = M.DatosClase()
	if not (vivo and dc) then return nil end
	local mejor, puntos = nil, 0
	for i, s in ipairs(vivo.specs) do
		if (s.gastado or 0) > puntos then mejor, puntos = i, s.gastado end
	end
	if not mejor then return nil end
	for clave, sp in pairs(dc.especialidades or {}) do
		if sp.indice == mejor then return clave end
	end
	return nil
end

function M.Eleccion()
	local d = datos()
	d.eleccion = type(d.eleccion) == "table" and d.eleccion or {}
	local e = d.eleccion
	e.objetivo = M.Objetivo(e.objetivo) and e.objetivo or "solo"
	e.estilo = M.Estilo(e.estilo) and e.estilo or "equilibrado"
	return e
end

function M.EleccionExacta()
	local e = M.Eleccion()
	local b = M.BuildElegido()
	return b == nil or b.importado or (b.objetivo == e.objetivo and b.estilo == e.estilo)
end

function M.BuildElegido()
	local e = M.Eleccion()
	local b = e.build and M.Build(e.build)
	if b then return b end
	-- Sin elección guardada: Subir solo / Equilibrado en tu rama (o la recomendada).
	local spec = M.SpecActual()
	return (M.Elegir(e.objetivo, e.estilo, spec))
end

local function avisarCambio()
	if N.Emitir then N.Emitir("ALFA_TALENTOS") end
end

local function alCambiarBuild(b, anterior)
	if not b or (anterior and anterior == b.id) then return end
	if N.Get(M.ID, "escalaAuto") then
		local ok, msg = M.Pesos.Activar(b)
		if not ok then N.Imprimir(msg) end
	end
	avisarCambio()
end

function M.ElegirBuild(objetivo, estilo, spec)
	local e = M.Eleccion()
	local anterior = e.build
	e.objetivo = M.Objetivo(objetivo) and objetivo or e.objetivo
	e.estilo = M.Estilo(estilo) and estilo or e.estilo
	-- Si no se pidió rama, se queda la del build actual cuando sirve para
	-- el nuevo objetivo; si no, la de tus puntos; si no, la recomendada.
	if not spec then
		local actual = anterior and M.Build(anterior)
		if actual and M.Hay(e.objetivo) then
			for _, b in ipairs(M.Builds()) do
				if b.objetivo == e.objetivo and b.spec == actual.spec then spec = actual.spec break end
			end
		end
		spec = spec or M.SpecActual()
	end
	local b = M.Elegir(e.objetivo, e.estilo, spec)
	e.build = b and b.id or nil
	alCambiarBuild(b, anterior)
	return b
end

function M.UsarBuild(id)
	local b = M.Build(id)
	if not b then return end
	local e = M.Eleccion()
	local anterior = e.build
	e.build, e.objetivo, e.estilo = b.id, b.objetivo or e.objetivo, b.estilo or e.estilo
	alCambiarBuild(b, anterior)
end

---------------------------------------------------------------------------
-- El estado de tus talentos frente a tu build
---------------------------------------------------------------------------

function M.Estado()
	local b = M.BuildElegido()
	local vivo, razon = T.Actual()
	local foto = false
	if not vivo then
		vivo = T.VivoDeFoto()
		foto = vivo ~= nil
	end
	local res = b and vivo and T.Resolver(b, vivo) or nil
	local st = res and T.Estado(b, vivo, res) or nil
	local plan = (res and not foto) and T.PlanCompra(b, vivo, res) or nil
	return { build = b, vivo = vivo, razon = razon, foto = foto, res = res, st = st, plan = plan }
end

-- Por qué tomar un talento: lo que dice el build (los del guerrero lo traen),
-- si no, lo que hace según el juego, y si no, su lugar en el build.
local function limpiar(s)
	s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[\r\n]+", " "):gsub("%s+", " ")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	if #s > 220 then
		-- 1.3.7: el corte de respaldo no parte una letra de varios bytes.
		local corte = s:sub(1, 220):match("^(.*)[%s,;]") or M.Cortar(s, 200)
		s = corte .. "…"
	end
	return s
end

function T.Descripcion(spell)
	if not (spell and C_Spell and C_Spell.GetSpellDescription) then return nil end
	local ok, d = pcall(C_Spell.GetSpellDescription, spell)
	d = ok and N.Cliente.Legible(d) or nil
	if type(d) ~= "string" or d == "" then return nil end
	return limpiar(d)
end

function M.PorQue(b, p)
	if not (b and p) then return nil end
	local t = b.talentos and b.talentos[p.entrada]
	local por = p.por or (t and t[4])
	if not por then
		-- Una entrada que sube un talento ya empezado: el porqué de la primera.
		for _, x in ipairs(b.talentos or {}) do
			if x[1] == p.spell and x[4] then por = x[4] break end
		end
	end
	if por then return por, true end
	local desc = T.Descripcion(p.spell)
	if desc then return format(L["Qué hace: %s"], desc), false end
	return format(L["Es el punto %d de %d de tu plan de talentos."], p.i, b.total or p.i), false
end

-- El siguiente talento del plan, listo para mostrarlo.
-- -> { pick, nombre, icono, porque, rango, max, spell, nivel, libres, ahora,
--      compras, build } | nil (sin build, árbol sin cargar o plan completo)
function M.Siguiente(e)
	e = e or M.Estado()
	local b, st = e.build, e.st
	if e.foto or not (b and st and st.siguiente) then return nil end
	local p = st.siguiente
	local id = e.res.nodo[p.spell]
	local n = id and e.vivo.nodos[id]
	local libres = e.vivo.libres or 0
	local compras = e.plan and #e.plan.compras or 0
	local nv = nivel()
	return {
		pick = p, spell = p.spell, rango = p.rank, max = n and n.max or p.rank,
		nombre = (n and n.nombre) or T.Nombre(p.spell) or p.nombre or "?",
		icono = (n and n.icono) or T.Icono(p.spell),
		porque = M.PorQue(b, p),
		libres = libres, compras = compras, ahora = libres > 0 and compras > 0,
		nivel = libres > 0 and nv or max(10, nv + 1),
		build = b.titulo,
	}
end

---------------------------------------------------------------------------
-- Aplicar con un clic (fuera de combate, con confirmación)
---------------------------------------------------------------------------

local function aviso(titulo, texto_)
	K.Dialogo({ titulo = titulo, texto = texto_, icono = "ic-info", aceptar = L["Entendido"], cancelar = false })
end

local function rangoTxt(n, desde, hasta, max_)
	if desde == 0 then return format("%s %d/%d", n, hasta, max_) end
	return format("%s %d/%d \226\134\146 %d/%d", n, desde, max_, hasta, max_)
end

-- Las compras juntas por talento: "Golpe heroico mejorado 0 -> 3/3".
local function resumenCompras(plan, vivo)
	local orden, por = {}, {}
	for _, c in ipairs(plan.compras) do
		local g = por[c.nodo]
		if not g then
			local n = vivo.nodos[c.nodo]
			g = { nombre = c.nombre or "?", desde = n and n.activo or 0, hasta = c.rank, max = n and n.max or c.rank }
			por[c.nodo] = g
			orden[#orden + 1] = g
		end
		g.hasta = max(g.hasta, c.rank)
	end
	local lineas = {}
	for i, g in ipairs(orden) do
		if i > 8 then
			lineas[#lineas + 1] = format(L["… y %d talentos más"], #orden - 8)
			break
		end
		lineas[#lineas + 1] = "\226\128\162 " .. rangoTxt(g.nombre, g.desde, g.hasta, g.max)
	end
	return table.concat(lineas, "\n")
end

local function textoFallos(resumen)
	if not (resumen and resumen.fallos and #resumen.fallos > 0) then return nil end
	local vistos, out = {}, {}
	for _, f in ipairs(resumen.fallos) do
		local n = f.compra.nombre or "?"
		if not vistos[n] then
			vistos[n] = true
			out[#out + 1] = format("%s (%s)", n, T.RAZONES[f.razon] or f.razon)
		end
	end
	return format(L["No se pudo comprar: %s"], table.concat(out, "; "))
end

-- 1.5.0 (o3f): la línea de lo que Alfa dejó libre porque tu árbol no lo tiene.
local function lineaReservados(nombres)
	if not (nombres and #nombres > 0) then return nil end
	if #nombres == 1 then
		return format(L["Este talento no existe en Forever; lo dejé para que lo elijas tú: %s"], nombres[1])
	end
	return format(L["Estos talentos no existen en Forever; los dejé para que los elijas tú: %s"], table.concat(nombres, ", "))
end
M.LineaReservados = lineaReservados

local function juntar(...)
	local out = {}
	for i = 1, select("#", ...) do
		local s = select(i, ...)
		if s and s ~= "" then out[#out + 1] = s end
	end
	return #out > 0 and table.concat(out, "\n\n") or nil
end

local function refrescar()
	T.Invalidar()
	if M.Pagina then M.Pagina.Rehacer() end
	avisarCambio()
end
M.Refrescar = refrescar

-- 1.4.8 (R61): ¿quedó el plan a medias? Lo que todavía se puede comprar
-- ahora mismo con los puntos libres (tras la confirmación, el árbol se
-- vuelve a leer). -> número de rangos | 0
function M.FaltaPorAplicar()
	local b = M.BuildElegido()
	if not b then return 0 end
	local vivo = T.Leer()
	if not vivo or vivo.foto or vivo.clasico or (vivo.libres or 0) <= 0 then return 0 end
	local plan = T.PlanCompra(b, vivo, T.Resolver(b, vivo))
	return #plan.compras
end

-- 1.7.7 (21): los golpes de los talentos que se compraron (el árbol vivo dice su hechizo).
local function golpesNuevos(resumen)
	local vivo = T.Actual()
	local ids = {}
	for _, nodo in ipairs(resumen and resumen.nodos or {}) do
		local n = vivo and vivo.nodos[nodo]
		if n and n.spell then ids[#ids + 1] = n.spell end
	end
	if #ids > 0 and M.Hechizos and M.Hechizos.Aprendidos then M.Hechizos.Aprendidos(ids) end
end

-- 1.7.9 (2): razon = la de T.RAZONES cuando no se aplicaron (de fábrica, «confirmar»: el juego los rechazó;
-- «noconfirmo»: el juego no dijo nada y tu árbol sigue igual).
local function alTerminar(bien, resumen, razon)
	T.Invalidar()
	if bien then
		local n = resumen and resumen.compradas or 0
		golpesNuevos(resumen)
		local faltan = M.FaltaPorAplicar()
		if faltan > 0 then
			-- Se aplicó una parte: un clic para seguir con lo que quedó.
			K.Aviso({ lobo = "atento", tono = "aviso", duracion = 12, icono = "ic-talentos",
				titulo = faltan == 1 and L["Te falta 1 punto del plan"] or format(L["Te faltan %d puntos del plan"], faltan),
				texto = juntar(format(L["Aprendiste %d rangos; el juego dejó el resto para otro paso. Sigue y los pongo."], n),
					lineaReservados(resumen and resumen.reservados)),
				accion = { texto = L["Seguir [continuar]"], icono = "ic-seguir", alClic = function() M.PedirAplicar() end } })
		else
			K.Aviso({ lobo = "aullando", tono = "exito", duracion = 6,
				titulo = n == 1 and L["Listo: aprendiste 1 rango de talento"] or format(L["Listo: aprendiste %d rangos de talento"], n),
				texto = juntar(textoFallos(resumen), lineaReservados(resumen and resumen.reservados)) })
		end
		if N.Sonido and SOUNDKIT then pcall(N.Sonido, SOUNDKIT.UI_TALENT_COMMIT or SOUNDKIT.IG_QUEST_LIST_COMPLETE or 878, "SFX") end
	else
		aviso(L["No se aplicaron los talentos"], T.RAZONES[razon] or T.RAZONES.confirmar)
	end
	refrescar()
end
M.AlTerminarAplicar = alTerminar

function M.PedirAplicar()
	local b = M.BuildElegido()
	if not b then return end
	if InCombatLockdown() then
		-- 1.4.8 (U26): la ventanita de confirmar sale al terminar la pelea.
		N.FueraDeCombate("builds.aplicar", M.PedirAplicar)
		N.Imprimir(L["Lo abro en cuanto termine la pelea."])
		return
	end
	T.Invalidar()
	local vivo, razon = T.Leer()
	if not vivo then
		aviso(L["Ahora no se puede"], T.RAZONES[razon] or T.RAZONES.sinconfig)
		return
	end
	local puede, r, textoJuego = T.PuedeEditar(vivo.config)
	if not puede then
		aviso(L["Ahora no se puede"], (T.RAZONES[r] or r) .. (textoJuego and textoJuego ~= "" and (": " .. textoJuego) or "."))
		return
	end
	local res = T.Resolver(b, vivo)
	local st = T.Estado(b, vivo, res)
	local plan = T.PlanCompra(b, vivo, res)
	local reservados = T.NombresReservados(plan)
	if #plan.compras == 0 then
		local msg
		if #reservados > 0 then
			msg = lineaReservados(reservados)
		elseif not st.siguiente then
			msg = L["Ya tienes todos los talentos de este plan. ¡Bien hecho!"]
		elseif (vivo.libres or 0) == 0 and #st.fuera > 0 then
			msg = L["Ya gastaste todos tus puntos, y parte de ellos fuera de este plan. Para cambiarte, reinicia tus talentos con tu entrenador de clase; después Alfa los pone con un clic."]
		elseif (vivo.libres or 0) == 0 and enNivelMaximo() then
			-- 1.7.9 (3): en el nivel máximo no hay «siguiente nivel»: el plan pide más puntos de los que hay.
			msg = format(L["Ya usaste todos tus puntos y estás en el nivel máximo: este plan pide más puntos de los que hay, así que %s ya no cabe."], T.Nombre(st.siguiente.spell) or st.siguiente.nombre or "?")
		elseif (vivo.libres or 0) == 0 then
			msg = format(L["No tienes puntos libres. El siguiente talento del plan (%s) te toca en el nivel %d."], T.Nombre(st.siguiente.spell) or st.siguiente.nombre or "?", max(10, nivel() + 1))
		else
			msg = L["Los talentos que siguen en el plan no están en tu árbol o no se pueden tomar todavía. Ponlos a mano en la ventana de talentos del juego o elige otro plan de talentos."]
		end
		aviso(L["Nada que aplicar"], msg)
		return
	end
	local partes = {}
	-- 1.7.9 (3): el texto según tus puntos libres de verdad (con 3 libres decía «Con tu punto libre…»).
	local libres = vivo.libres or 0
	if #plan.compras == 1 and libres <= 1 then
		partes[#partes + 1] = format(L["Con tu punto libre se compra 1 rango de %s:"], b.titulo or "")
	elseif #plan.compras == 1 then
		partes[#partes + 1] = format(L["Con 1 de tus %d puntos libres se compra 1 rango de %s:"], libres, b.titulo or "")
	elseif #plan.compras < libres then
		partes[#partes + 1] = format(L["Con %d de tus %d puntos libres se compran estos rangos de %s:"], #plan.compras, libres, b.titulo or "")
	else
		partes[#partes + 1] = format(L["Con tus %d puntos libres se compran %d rangos de %s:"], libres, #plan.compras, b.titulo or "")
	end
	partes[#partes + 1] = resumenCompras(plan, vivo)
	if plan.pendientes > 0 then
		partes[#partes + 1] = N.Plural(plan.pendientes, L["El otro punto del plan llega con tu próximo nivel."], L["Los otros %d puntos del plan llegan con tus próximos niveles."])
	end
	if #reservados > 0 then
		partes[#partes + 1] = lineaReservados(reservados)
	elseif #res.faltan > 0 then
		partes[#partes + 1] = format(L["Se saltan (no están en tu árbol): %s."], table.concat(res.faltan, ", "))
	end
	if #plan.bloqueados > 0 then
		local nb, vistos = {}, {}
		for _, p in ipairs(plan.bloqueados) do
			local n = T.Nombre(p.spell) or plan.nombreDe[p.spell] or tostring(p.spell)
			if not vistos[n] then vistos[n] = true nb[#nb + 1] = n end
		end
		partes[#partes + 1] = format(L["Todavía no se pueden tomar (su fila no se abre o les falta el de la flecha): %s."], table.concat(nb, ", "))
	end
	if #st.fuera > 0 then
		partes[#partes + 1] = L["Tienes puntos fuera del plan: Alfa no los quita, solo agrega."]
	end
	if vivo.cambiosPendientes then
		partes[#partes + 1] = L["Tienes cambios sin confirmar en la ventana de talentos: se descartan antes de aplicar."]
	end
	partes[#partes + 1] = L["Los talentos confirmados no se quitan gratis: revisa la lista antes de aceptar."]
	K.Dialogo({
		titulo = L["¿Aplicar estos talentos?"], icono = "ic-talentos", texto = table.concat(partes, "\n\n"),
		aceptar = L["Aplicar"], cancelar = L["Cancelar"], ancho = 460,
		alAceptar = function()
			-- Se vuelve a leer: entre la vista previa y el clic pudo cambiar algo.
			if InCombatLockdown() then aviso(L["Ahora no se puede"], T.RAZONES.combate) return end
			T.Invalidar()
			local v2 = T.Leer()
			if not v2 then aviso(L["Ahora no se puede"], T.RAZONES.sinconfig) return end
			local plan2 = T.PlanCompra(b, v2, T.Resolver(b, v2))
			local ok, razon2, tj, resumen = T.Aplicar(plan2, alTerminar)
			if not ok then
				local msg = (T.RAZONES[razon2] or tostring(razon2)) .. (tj and tj ~= "" and (": " .. tj) or "")
				local f = textoFallos(resumen)
				aviso(L["No se aplicaron los talentos"], f and (msg .. "\n\n" .. f) or msg)
			end
		end,
	})
end

---------------------------------------------------------------------------
-- El aviso del talento que toca (al subir de nivel y, una vez, al entrar)
---------------------------------------------------------------------------

-- El ícono del juego en un aviso del Kit (que tiñe los suyos).
function M.IconoEnAviso(a, tex)
	if not (a and a.Icono and tex) then return end
	a.Icono:SetTexture(tex)
	a.Icono:SetVertexColor(1, 1, 1, 1)
end

local avisadoAlEntrar = false

local function avisarTalento(alEntrar)
	if not N.Get(M.ID, "aviso") then return end
	local s = M.Siguiente()
	if not (s and s.ahora) then return end
	local titulo
	if s.libres == 1 then
		titulo = format(L["Tienes un punto de talento: %s"], s.nombre)
	else
		titulo = format(L["Tienes %d puntos de talento: empieza por %s"], s.libres, s.nombre)
	end
	local o = {
		titulo = titulo, texto = s.porque, icono = "ic-talentos", tono = "acento", duracion = alEntrar and 10 or 14, lya = false,
		accion = { texto = s.compras > 1 and format(L["Aplicar %d puntos"], s.compras) or L["Aplicar"], alClic = function() M.PedirAplicar() end },
	}
	if K.PorLya(o) then return end
	local a = K.Aviso(o)
	M.IconoEnAviso(a, s.icono)
end
M.AvisarTalento = avisarTalento

---------------------------------------------------------------------------
-- 1.7.7 (25 y 26): tu arma y tu plan, de acuerdo. Un solo dato (b.armas del
-- plan contra lo que llevas en las manos), dos lugares: la tarjeta de Talentos
-- (y un aviso tranquilo al cambiar de arma, uno al día por combinación) y la
-- línea de una oferta de equipo («no es la de tu plan»). Nada con objetivo
-- «Tanque», nada con la caña de pescar en la mano, nunca en pelea.
--   M.LlevasArmas() -> "2h" | "dual" | "escudo" | "una" | nil
--   M.ArmaPlan(b?) -> { plan, llevas, texto } | nil     (nil: van de acuerdo o no se sabe)
--   AlfaBuilds.LineaArma(arma) -> texto | nil           (la línea de una oferta: plan y habilidad, 26 y 27)
---------------------------------------------------------------------------
local LLEVAS = { ["2h"] = L["un arma de dos manos"], dual = L["dos armas"], escudo = L["arma y escudo"], una = L["un arma de una mano"] }
local PLAN_ARMAS = { ["2h"] = L["Arma de dos manos"], dual = L["Dos armas"], escudo = L["Arma y escudo"] }
local UNA_MANO = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true }

-- -> equipLoc, clase, subclase (de un enlace o un id)
local function forma(x)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
	if type(f) ~= "function" or x == nil then return nil end
	local ok, _, _, _, loc, _, clase, sub = pcall(f, x)
	if not ok then return nil end
	return N.Leer(loc), N.LeerNumero(clase), N.LeerNumero(sub)
end
M.FormaArma = forma

local function enRanura(r)
	local f = rawget(_G, "GetInventoryItemID")
	if type(f) ~= "function" then return nil end
	local ok, id = pcall(f, "player", r)
	return ok and N.LeerNumero(id) or nil
end

function M.LlevasArmas()
	local id = enRanura(16)
	if not id then return nil end
	local loc, clase, sub = forma(id)
	if clase == 2 and sub == 20 then return nil end -- (la caña: estás pescando)
	if loc == "INVTYPE_2HWEAPON" then return "2h" end
	local otra = enRanura(17)
	local loc2 = otra and forma(otra)
	if loc2 == "INVTYPE_SHIELD" then return "escudo" end
	if UNA_MANO[loc2] then return "dual" end
	return "una"
end

-- Lo que el plan pide ahora: Furia usa una de dos manos hasta que puedes llevar dos.
local function planAhora(b)
	if not (b and b.armas and PLAN_ARMAS[b.armas]) or b.objetivo == "tanque" then return nil end
	if b.armas == "dual" and M.Equipo and M.Equipo.PuedeDosArmas and not M.Equipo.PuedeDosArmas() then return nil end
	return b.armas
end

function M.ArmaPlan(b)
	b = b or M.BuildElegido()
	local plan = planAhora(b)
	local llevas = plan and M.LlevasArmas()
	if not llevas or llevas == plan then return nil end
	return { plan = plan, llevas = llevas,
		texto = format(L["%s pide %s y llevas %s: sus talentos de arma no rinden así."], b.titulo or "", LLEVAS[plan] or plan, LLEVAS[llevas] or llevas) }
end

-- 26: ¿esta arma va contra tu plan? (una de una mano con plan de dos manos, o al revés)
local function fueraDelPlan(x)
	local plan = planAhora(M.BuildElegido())
	if not plan then return nil end
	local loc = forma(x)
	local contra
	if loc == "INVTYPE_2HWEAPON" then contra = plan ~= "2h"
	elseif loc == "INVTYPE_SHIELD" then contra = plan ~= "escudo"
	elseif UNA_MANO[loc] or loc == "INVTYPE_HOLDABLE" then contra = plan == "2h" end
	return contra and plan or nil
end
M.ArmaFueraDelPlan = fueraDelPlan

AlfaBuilds = AlfaBuilds or {}
function AlfaBuilds.LineaArma(x)
	if x == nil then return nil end
	local partes = {}
	local plan = fueraDelPlan(x)
	if plan then partes[#partes + 1] = format(L["no es la de tu plan (%s)"], PLAN_ARMAS[plan]) end
	local Ar = rawget(_G, "AlfaArmas")
	local a = type(Ar) == "table" and type(Ar.OfertaBaja) == "function" and Ar.OfertaBaja(x) or nil
	if a then partes[#partes + 1] = format(L["fallarás más hasta subirla (%s %d/%d)"], a.nombre, a.r, a.m) end
	return #partes > 0 and table.concat(partes, "; ") or nil
end

-- El aviso tranquilo al cambiar de arma (uno al día por combinación; con Alfa sencillo, no).
M.ARMA_CADA = 86400
local function revisarArma()
	if InCombatLockdown() then return end
	local a = M.ArmaPlan()
	if not a then return end
	local d = datos()
	d.armaPlan = type(d.armaPlan) == "table" and d.armaPlan or {}
	local clave = a.plan .. ">" .. a.llevas
	local ahora = time and time() or 0
	if ahora - (tonumber(d.armaPlan[clave]) or 0) < M.ARMA_CADA then return end
	d.armaPlan[clave] = ahora
	K.Aviso({ titulo = L["Tu arma y tu plan no van juntos"], texto = a.texto, icono = "ic-talentos", tono = "aviso", detalle = true,
		prioridad = "util", sirve = "builds.armaPlan", accion = { texto = L["Buscar mi arma"], alClic = function() AlfaBuilds.Abrir("equipo") end } })
end
M.RevisarArma = revisarArma
-- (en «Lo que me perdí» sirve mientras sigan sin ir juntos)
if N.SirveSi then N.SirveSi("builds.armaPlan", function() return M.ArmaPlan() ~= nil end) end

local armasAntes
N.Evento("PLAYER_EQUIPMENT_CHANGED", function(_, ranura)
	ranura = tonumber(ranura)
	if ranura and ranura ~= 16 and ranura ~= 17 then return end
	N.Una("builds.armaPlan", 2, function()
		local ahora = M.LlevasArmas()
		local cambio = ahora ~= armasAntes
		armasAntes = ahora
		if cambio then N.FueraDeCombate("builds.armaPlan", revisarArma) end
	end)
end)
N.AlConectar(function() armasAntes = M.LlevasArmas() end)

---------------------------------------------------------------------------
-- La página y el contrato
---------------------------------------------------------------------------

N.Modulo({
	id = M.ID, nombre = L["Talentos"], icono = "ic-talentos", orden = 14,
	-- 1.3.6: subtítulo corto (la ventana esconde los de más de 60 letras).
	subtitulo = L["Qué talento poner ahora, tu plan de talentos y tu equipo."],
	ajustes = { aviso = true, escalaAuto = true, inspeccion = true }, -- 1.3.7: Inspeccion.lua
	construir = function(view) M.Pagina.Construir(view) end,
})

AlfaBuilds = AlfaBuilds or {}
-- -> { nombre, icono, porque, rango, max, spell, nivel, libres, ahora, build } | nil
function AlfaBuilds.SiguienteTalento()
	local ok, s = pcall(M.Siguiente)
	if not (ok and s) then return nil end
	return { nombre = s.nombre, icono = s.icono, porque = s.porque, rango = s.rango, max = s.max, spell = s.spell,
		nivel = s.nivel, libres = s.libres, ahora = s.ahora, build = s.build }
end
-- vista: nil (Talentos), "equipo", "compartir"
function AlfaBuilds.Abrir(vista) M.Pagina.Ir(vista or "talentos") N.Abrir(M.ID) end
function AlfaBuilds.Aplicar() M.PedirAplicar() end
-- 1.7.7 (34): tu instructor de clase más cerca en tu continente -> { npc, map, x, y, nombre } | nil (fuera de combate)
function AlfaBuilds.InstructorCerca() return M.InstructorCerca and M.InstructorCerca() or nil end

N.Comando("builds", function(resto)
	local sub = type(resto) == "string" and resto:match("^%s*(%a+)") or nil
	sub = sub and sub:lower()
	if sub == "mover" and AlfaCombate and AlfaCombate.Mover then
		-- Las ayudas de combate son del área de combate: se le pasa.
		AlfaCombate.Mover()
	elseif sub == "aplicar" then
		N.Abrir(M.ID)
		M.PedirAplicar()
	elseif sub == "equipo" or sub == "compartir" then
		AlfaBuilds.Abrir(sub)
	else
		AlfaBuilds.Abrir()
	end
end, L["Talentos: qué poner ahora y tu plan de talentos (/alfa builds aplicar | equipo | compartir)"])
N.Comando("talentos", function() AlfaBuilds.Abrir() end, L["abre Talentos"])

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

N.Evento("TRAIT_CONFIG_UPDATED", function(ev, id) T.OnConfigActualizada(ev, id); refrescar() end)
N.Evento("CONFIG_COMMIT_FAILED", function(ev, id) T.OnConfirmacionFallida(ev, id); refrescar() end)
for _, ev in ipairs({ "TRAIT_NODE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_LIST_UPDATED" }) do
	N.Evento(ev, refrescar)
end
-- 1.3.7: tras la animación de nivel del juego (N.TrasNivel); el punto de
-- talento va en el resumen de nivel (Momentos.lua), no en un aviso aparte.
N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, f) return f end)("builds", function()
	T.Invalidar()
	M.Pesos.Renovar()
	local lv = N.Cliente.Legible(UnitLevel("player")) or 0
	if not ((N.ResumenNivelCubre and N.ResumenNivelCubre("talento")) or (N.YaDicho and N.YaDicho("talento:" .. lv))) then
		avisarTalento(false)
	end
	refrescar()
end))
-- 1.3.3: al entrar ya no se avisa de tus puntos sin gastar (la entrada es en
-- silencio): quedan en Hoy y en Talentos, y el aviso sale al subir de nivel.
N.Evento("PLAYER_ENTERING_WORLD", function()
	if avisadoAlEntrar then return end
	avisadoAlEntrar = true
	N.Despues(8, function() T.Invalidar() end)
end)
-- 1.5.0 (o3f): si todavía no hay lectura guardada de tu árbol, se lee la primera
-- vez que abres la ventana de talentos del juego (fuera de combate; en combate,
-- al terminar la pelea). Así Alfa conoce los talentos propios de Forever, sus
-- filas y flechas, aunque nunca hayas abierto la página de Talentos de Alfa.
local VENTANAS_TALENTOS = { "PlayerSpellsFrame", "ClassTalentFrame", "PlayerTalentFrame" }
local enganchadas = {}

function M.AprenderArbol()
	if T.Foto() then return false end
	if InCombatLockdown() then
		N.FueraDeCombate("builds.aprenderArbol", M.AprenderArbol)
		return false
	end
	T.Invalidar()
	local vivo = T.Actual()
	return vivo ~= nil and T.Foto() ~= nil
end

function M.EngancharVentanasTalentos()
	for _, nombre in ipairs(VENTANAS_TALENTOS) do
		local f = rawget(_G, nombre)
		if type(f) == "table" and not enganchadas[nombre] and K.Enganchar(f, "OnShow", function()
			if not T.Foto() then M.AprenderArbol() end
		end) then
			enganchadas[nombre] = true
		end
	end
end

N.Evento("ADDON_LOADED", function() M.EngancharVentanasTalentos() end)
M.EngancharVentanasTalentos()

-- Aplicar se puede o no según el combate: la página lo dice.
N.Evento("PLAYER_REGEN_DISABLED", function() if M.Pagina then M.Pagina.Rehacer() end end)
N.Evento("PLAYER_REGEN_ENABLED", function() if M.Pagina then M.Pagina.Rehacer() end end)
N.Evento("PLAYER_EQUIPMENT_CHANGED", function() if M.Pagina then M.Pagina.Rehacer() end end)
-- Las descripciones de los talentos llegan después la primera vez.
N.Evento("SPELL_TEXT_UPDATE", function() if M.Pagina then M.Pagina.Rehacer() end end)

N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) == "string" and path:find("^gear%.") and M.Pagina then M.Pagina.Rehacer() end
end)

N.AlConectar(function()
	-- 1.4.8: los pesos del build activo vuelven a N.Equipo al entrar.
	M.Pesos.Renovar()
	-- Alfa avisa el talento que toca con su propio aviso: el recordatorio del
	-- motor en el chat decía lo mismo otra vez (a veces de otro plan). Se apaga
	-- una sola vez; quien lo quiera lo vuelve a encender en Ajustes.
	local d = N.Datos(M.ID)
	if not d.recordatorioMotor then
		d.recordatorioMotor = true
		if N.Ajuste("talents.reminder") then N.PonerAjuste("talents.reminder", false) end
	end
end)
