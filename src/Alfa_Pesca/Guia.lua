-- Alfa - Pesca: la guía de pesca (toxic3000 / La Jauría). GPL-3.0.
--
-- La pestaña Guía, de arriba abajo:
--   * Tu siguiente paso: aprender Pesca, conseguir una caña, aprender el
--     siguiente rango (instructor, el pescador de Bahía del Botín o la misión
--     de Nat Pagle) o en qué aguas seguir subiendo, con su botón.
--   * De 1 a 300: los pasos de la guía «Pesca 1-300» de Rutas (1.5.6, L3: una
--     sola guía de pesca; antes eran cuatro tramos fijos con zonas de las dos
--     facciones, M.TRAMOS); el tuyo marcado y «Guíame paso a paso».
--   * Cerca de ti: los bancos de peces de tu zona (los datos de Alfa: dónde
--     salen y lo que dan, el más cercano con "Llévame") y lo que tú sacas aquí.
--   * Instructores y vendedores: Buscar cerca (Alfa_Rutas) y Guíame; y sus
--     marcadores en el mapa (capas "pesca.instructores" y "pesca.vendedores"
--     de Alfa_Mundo, con N.Pines).
--   * Equipo y cebos: lo que suma Pesca en Forever y cómo se consigue.
--   * Misiones de pesca y el concurso de Tuercespina con su próxima fecha en tu hora.
-- 1.5.0: todo de los datos de Alfa (AlfaDatos), sin el Codex del motor: los
-- instructores son los que enseñan y venden la caña básica; los vendedores, los
-- que venden cañas o cebos (AlfaDatos.Fuentes(...).vende); su lado, AlfaDatos.Info.
-- Los datos se cargan al abrir esta pestaña o al encender una capa, nunca al entrar.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local V = M.V
local Eq = M.Eq
local ID = M.ID

local floor, max, min, format, type, pairs, ipairs, tonumber, tostring = math.floor, math.max, math.min, string.format, type, pairs, ipairs, tonumber, tostring
local ESP = K.ESP
local DOT = " \194\183 "

local function faccion()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f == "Horde" then return "H" end
	if f == "Alliance" then return "A" end
	return nil
end

local function paraMi(fac)
	if not fac or fac == "" or fac == "AH" then return true end
	local mia = faccion()
	return not mia or fac:find(mia, 1, true) ~= nil
end

-- Un PNJ de los datos de Alfa, con la forma de siempre: { id, name, faction, spawns }.
local pnjs = {}
local function pnj(C, id)
	local hit = pnjs[id]
	if hit ~= nil then return hit or nil end
	local okL, lugares = pcall(C.Lugares, id)
	if not okL or type(lugares) ~= "table" or #lugares == 0 then pnjs[id] = false return nil end
	local info = C.Info and select(2, pcall(C.Info, id)) or nil
	local nombre = C.Nombre and select(2, pcall(C.Nombre, "pnj", id)) or nil
	local x = { id = id, name = type(nombre) == "string" and nombre or nil, faction = type(info) == "table" and info.lado or nil,
		spawns = lugares, entrena = type(info) == "table" and info.es and info.es.entrena or false }
	pnjs[id] = x
	return x
end

local function vendenDe(C, item)
	local ok, f = pcall(C.Fuentes, item)
	return ok and type(f) == "table" and f.vende or {}
end

local function hecha(q) return N.Cliente.MisionHecha(q) end -- (1.7.0: y lo que acabas de entregar)

---------------------------------------------------------------------------
-- Datos del Codex: instructores, vendedores, fuentes
---------------------------------------------------------------------------
-- Los instructores de pesca: los que enseñan y venden la caña básica.
local function instructores(C)
	local out = {}
	if not (C and C.Fuentes and C.Lugares) then return out end
	for _, id in ipairs(vendenDe(C, M.CANA_BASICA)) do
		local npc = pnj(C, id)
		if npc and npc.entrena and paraMi(npc.faction) then out[#out + 1] = npc end
	end
	return out
end

-- Los PNJ que venden cañas o cebos.
local function vendedores(C)
	local out, visto = {}, {}
	if not (C and C.Fuentes and C.Lugares) then return out end
	for _, item in ipairs({ M.CANA_BASICA, 6530, 6532, 6533 }) do
		for _, id in ipairs(vendenDe(C, item)) do
			if not visto[id] then
				visto[id] = true
				local npc = pnj(C, id)
				if npc and not npc.entrena and paraMi(npc.faction) then out[#out + 1] = npc end
			end
		end
	end
	return out
end

-- -> "Pide Pesca 100 · lo venden" (los datos de Alfa; con el catálogo de
-- objetos ya cargado, también lo que pide y si lo da una misión)
local function comoConseguir(C, id)
	if not (C and C.Fuentes) then return nil end
	local ok, f = pcall(C.Fuentes, id)
	f = ok and type(f) == "table" and f or nil
	local listo = C.ObjetosListos and C.ObjetosListos()
	local rec = listo and C.Objeto and select(2, pcall(C.Objeto, id)) or nil
	local mas = listo and C.FuentesDe and select(2, pcall(C.FuentesDe, id)) or nil
	if type(rec) ~= "table" then rec = nil end
	if type(mas) ~= "table" then mas = nil end
	if not f and not mas and not rec then return nil end
	local partes = {}
	if rec and rec.oficio == M.SKILL and (rec.rango or 0) > 1 then partes[#partes + 1] = format(L["pide Pesca %d"], rec.rango) end
	if (f and #f.vende > 0) or (mas and #mas.vende > 0) then partes[#partes + 1] = L["lo venden"] end
	if (f and #f.pnj > 0) or (mas and #mas.pnj > 0) then partes[#partes + 1] = L["botín de criaturas"] end
	if (f and #f.obj > 0) or (mas and #mas.obj > 0) then partes[#partes + 1] = L["sale en el mundo"] end
	if mas and (#(mas.mision or {}) > 0 or #(mas.elegir or {}) > 0) then partes[#partes + 1] = L["recompensa de misión"] end
	if mas and #(mas.fabrica or {}) > 0 then partes[#partes + 1] = L["se fabrica"] end
	while #partes > 3 do partes[#partes] = nil end
	if #partes == 0 then partes[1] = L["no se sabe de dónde sale"] end
	return table.concat(partes, DOT)
end

local function bono(id)
	local c = M.CEBOS[id]
	if c then return c.bono end
	local e = Eq.InfoEnlace("item:" .. id)
	return e and e.bono or 0
end

---------------------------------------------------------------------------
-- Distancias (para el banco más cercano)
---------------------------------------------------------------------------
local function dondeEstoy()
	local ok, c, x, y = pcall(N.Cliente.PosicionJugador)
	if ok and c and x then return c, x, y end
	return nil
end

local function distancia(s, c, x, y)
	local Cm = N.Cliente
	if not (Cm and Cm.MapaAMundo and c) then return nil end
	local ok, sc, sx, sy = pcall(Cm.MapaAMundo, s.map, s.x, s.y, s.f)
	if not ok or sc ~= c or not sx then return nil end
	return math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
end

---------------------------------------------------------------------------
-- Las capas del mapa (Alfa_Mundo)
---------------------------------------------------------------------------
local CAPAS = { instructores = "pesca.instructores", vendedores = "pesca.vendedores" }
local registradas = false
local pedidas = {} -- capa -> ya se llamó una vez (la primera llamada es la del registro)

local function mundo()
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) == "table" and type(Mu.RegistrarCapa) == "function" then return Mu end
	return nil
end

local function capaActiva(id)
	local Mu = mundo()
	if registradas and Mu and type(Mu.CapaActiva) == "function" then
		local ok, si = pcall(Mu.CapaActiva, id)
		return ok and si == true
	end
	return N.Get(ID, "mapaGuia") and true or false
end

local function tooltipNPC(npc, que)
	return function(tip)
		tip:SetText(npc.name or "?", K.Color("texto"))
		if npc.subName then tip:AddLine(npc.subName, K.Color("textoSuave")) end
		tip:AddLine(que, K.Color("acento"))
		tip:AddLine(L["Clic: Guíame"], K.Color("textoTenue"))
	end
end

local function pinesDe(lista, icono, que)
	local pins = {}
	for _, npc in ipairs(lista) do
		for _, s in ipairs(npc.spawns or {}) do
			if s.map and s.x and s.y then
				local id = npc.id
				pins[#pins + 1] = { map = s.map, x = s.x, y = s.y, f = s.f, icon = icono, size = 15, minimapSize = 12, priority = 2,
					color = { K.Color("acento") }, tooltip = tooltipNPC(npc, que),
					onClick = function(boton) if boton == "LeftButton" then V.Guiar("npc", id) end end }
			end
		end
	end
	return pins
end

local function pintarCapas()
	local P = N.Pines
	if not (P and P.Capa and P.Limpiar) then return end
	local C = V.CodexListo()
	for clave, capa in pairs(CAPAS) do
		if capaActiva(capa) and C then
			local lista = clave == "instructores" and instructores(C) or vendedores(C)
			local icono = clave == "instructores" and "map:trainer-profession" or "map:vendor"
			local que = clave == "instructores" and L["Instructor de pesca"] or L["Vende cañas y cebos"]
			pcall(P.Capa, capa, pinesDe(lista, icono, que), { mundo = true, minimapa = true })
		else
			pcall(P.Limpiar, capa)
		end
	end
end

-- Encender una capa (tu clic): carga el Codex si hace falta.
local function alCambiarCapa(capa)
	return function(activa)
		local primera = not pedidas[capa]
		pedidas[capa] = true
		if activa and not primera then V.Codex() end
		pintarCapas()
	end
end

local function registrar()
	if registradas then return end
	local Mu = mundo()
	if not Mu then return end
	local ok1 = pcall(Mu.RegistrarCapa, { id = CAPAS.instructores, grupo = L["Pesca"], nombre = L["Instructores de pesca"],
		icono = "Interface\\AddOns\\Alfa\\Media\\Map\\icon-trainer-profession", color = "accent",
		ayuda = L["Dónde aprender Pesca y sus rangos. Se llenan al abrir la guía de pesca."], activa = false,
		alCambiar = alCambiarCapa(CAPAS.instructores) })
	local ok2 = pcall(Mu.RegistrarCapa, { id = CAPAS.vendedores, grupo = L["Pesca"], nombre = L["Cañas y cebos"],
		icono = "Interface\\AddOns\\Alfa\\Media\\Map\\icon-vendor", color = "accent",
		ayuda = L["Quién vende cañas y cebos. Se llenan al abrir la guía de pesca."], activa = false,
		alCambiar = alCambiarCapa(CAPAS.vendedores) })
	registradas = ok1 or ok2
end

local function ponerCapas(on)
	local Mu = mundo()
	if on then V.Codex() end
	if registradas and Mu and type(Mu.ActivarCapa) == "function" then
		for _, capa in pairs(CAPAS) do pcall(Mu.ActivarCapa, capa, on) end
	else
		N.Set(ID, "mapaGuia", on and true or false)
	end
	pintarCapas()
end

N.AlConectar(function() registrar() end)
N.Escuchar("CODEX_LOADED", function() pintarCapas() end)
N.Escuchar("ALFA_DATOS_LISTOS", function() pnjs = {} pintarCapas() end)

-- Los bancos de peces en el mapa: la capa de Recolección, si está.
local function verBancos()
	local Mu = mundo()
	if not Mu then return false end
	if type(Mu.ActivarCapa) == "function" then pcall(Mu.ActivarCapa, "recoleccion.pesca", true) end
	if type(Mu.Abrir) == "function" then pcall(Mu.Abrir, M.MapaJugador()) end
	return true
end

---------------------------------------------------------------------------
-- Las secciones
---------------------------------------------------------------------------
local function tieneCana()
	if Eq.CanaPuesta() then return true end
	return #Eq.Inventario().canas > 0
end

-- 1.5.6 (L3): la guía de Rutas «Pesca 1-300» (Alfa_Rutas/OficiosPesca.lua): la única.
local function rutas()
	local AR = rawget(_G, "AlfaRuta")
	if type(AR) == "table" and type(AR.GuiaOficio) == "function" and type(AR.TieneGuiaOficio) == "function" and AR.TieneGuiaOficio(M.SKILL) then
		return AR
	end
	return nil
end
local function abrirGuia()
	local AR = rutas()
	if AR then AR.GuiaOficio(M.SKILL) end
end
-- 1.7.2 (1): la guía se arma en el fondo; cuando llega, la pestaña a la vista se rehace.
local function guiaLista()
	if V.Visible() and V.Actual() == "guia" and V.Acomodar then V.Acomodar() end
end
-- Las primeras líneas de la nota de un paso (lo demás está en la guía).
local function corta(nota, n)
	if type(nota) ~= "string" then return nil end
	local out = {}
	for l in nota:gmatch("[^\n]+") do
		out[#out + 1] = l
		if #out >= (n or 2) then break end
	end
	return table.concat(out, " ")
end

local function llevarInstructor()
	if V.Llevar("trainer", M.SKILL) then return end
	local C = V.Codex()
	local lista = instructores(C)
	if lista[1] then V.Guiar("npc", lista[1].id) end
end

local function siguientePaso()
	local r, mx = M.Habilidad()
	local d = { icono = "ic-pesca", tono = "acento", sobre = L["Tu siguiente paso"] }
	if not r then
		d.titulo = L["Aprende Pesca"]
		d.texto = L["Cualquier instructor de pesca te la enseña. Luego compra una caña y unas lombrices: con eso empiezas."]
		d.accion = { texto = L["Llévame al instructor"], icono = "ic-flecha", alClic = llevarInstructor }
		return d
	end
	if not tieneCana() then
		d.titulo, d.tono = L["Consigue una caña de pescar"], "aviso"
		d.texto = L["La básica la venden los instructores y los vendedores de suministros de pesca."]
		d.accion = { texto = L["Guíame a una caña"], icono = "ic-flecha", alClic = function() V.Guiar("item", M.CANA_BASICA) end }
		d.progreso = { actual = r, total = max(1, mx), texto = format(L["%d de %d"], r, mx) }
		return d
	end
	local _, rango = M.NombreRango(mx)
	if mx < 300 and rango and rango.siguiente and r >= rango.siguiente then
		local idx
		for i, x in ipairs(M.RANGOS) do if x == rango then idx = i end end
		local proximo = M.RANGOS[(idx or 1) + 1]
		d.titulo = format(L["Ya puedes aprender el rango %s"], proximo and proximo.nombre or "")
		if mx <= 75 then
			d.texto = L["Te lo enseña cualquier instructor de pesca. Hasta que lo aprendas, tu habilidad no pasa del tope."]
			d.accion = { texto = L["Llévame al instructor"], icono = "ic-flecha", alClic = llevarInstructor }
		elseif mx <= 150 then
			d.texto = L["El rango Experto viene en un libro que vende el pescador de Bahía del Botín, en Tuercespina."]
			d.accion = { texto = L["Guíame al pescador"], icono = "ic-flecha", alClic = function() V.Guiar("npc", M.HEMING) end }
		else
			d.texto = L["Nat Pagle, en el Marjal Revolcafango, te pide cuatro peces raros: con su misión aprendes el rango Artesano."]
			d.accion = { texto = L["Guíame a la misión"], icono = "ic-flecha", alClic = function() V.Guiar("quest", 6607) end }
		end
		d.progreso = { actual = r, total = max(1, mx), texto = format(L["%d de %d"], r, mx) }
		return d
	end
	if mx >= 300 and r >= mx then
		d.titulo, d.tono = L["Tu pesca está al máximo"], "exito"
		d.texto = L["Ahora toca la colección: completa tu diario, los logros y prueba el concurso de los domingos."]
		d.accion = { texto = L["Ver mi diario"], icono = "ic-seguir", alClic = function() V.Mostrar("diario") end }
		return d
	end
	d.titulo = format(L["Sigue subiendo: %d de %d"], r, mx)
	d.progreso = { actual = r, total = max(1, mx), texto = format(L["%d de %d"], r, mx) }
	-- 1.5.6 (L3): lo que dice la guía «Pesca 1-300» de Rutas (el agua para tu Pesca y tu
	-- facción, con flecha y tiempo); antes, una lista fija de zonas de las dos facciones.
	local AR = rutas()
	if AR then
		local titulo, nota = nil, nil
		if type(AR.SiguientePasoOficio) == "function" then titulo, nota = AR.SiguientePasoOficio(M.SKILL, guiaLista) end
		if titulo then d.titulo = titulo end
		d.texto = corta(nota, 3) or L["La guía «Pesca 1-300» te dice qué agua conviene para tu Pesca, con la flecha y lo que tardas."]
		d.lineas = 5
		d.accion = { texto = L["Guíame paso a paso"], icono = "ic-seguir", alClic = abrirGuia }
		return d
	end
	d.texto = L["Pesca donde estés: con tu diario sabes qué pica en cada zona."]
	local c = Eq.MejorCebo()
	if c then d.texto = d.texto .. " " .. format(L["Usa %s: tu tecla lo pone."], Eq.Nombre(c.id, c.enlace) or "?") end
	return d
end

-- 1.5.6 (L3): los pasos de «Pesca 1-300» (los que dicen hasta dónde: las aguas y los rangos).
local MAX_PASOS = 14
local function tarjetasTramos()
	local AR = rutas()
	local pasos = AR and type(AR.PasosOficio) == "function" and AR.PasosOficio(M.SKILL, guiaLista) or nil
	local out = {}
	if type(pasos) ~= "table" then return out end
	local actual
	for i, p in ipairs(pasos) do if p.hasta and not p.hecho then actual = i break end end
	local desde = 1
	for i, p in ipairs(pasos) do
		if p.hasta then
			out[#out + 1] = {
				icono = "ic-nivel", tono = p.hecho and "exito" or "acento", elegida = i == actual,
				sobre = format(L["%d a %d"], desde, p.hasta), titulo = p.titulo, texto = corta(p.nota, 2), lineas = 3,
				estado = p.hecho and { texto = L["Hecho"], tono = "exito" } or nil,
				alClic = abrirGuia, ayuda = L["Clic: abrir la guía «Pesca 1-300»."],
			}
			desde = p.hasta
			if #out >= MAX_PASOS then break end
		end
	end
	return out
end

-- Los bancos de tu zona: { { banco, nombre, da = "…", dist } }
local function bancosAqui(C)
	local mapa = M.MapaJugador()
	local out = {}
	if not mapa then return out, mapa end
	local c, x, y = dondeEstoy()
	for banco, b in pairs(M.BANCOS) do
		local aqui = false
		for _, m in ipairs(b.mapas) do if m == mapa then aqui = true end end
		if aqui then
			local nombre
			local mejor
			if C and C.Lugares then
				local ok, lugares = pcall(C.Lugares, -banco)
				local n = C.Nombre and select(2, pcall(C.Nombre, "objeto_mundo", banco)) or nil
				if type(n) == "string" and n ~= "" then nombre = n end
				for _, s in ipairs(ok and type(lugares) == "table" and lugares or {}) do
					if s.map == mapa then
						local dd = (c and s.c == c and s.wx) and math.sqrt((s.wx - x) ^ 2 + (s.wy - y) ^ 2) or distancia(s, c, x, y)
						if dd and (not mejor or dd < mejor) then mejor = dd end
					end
				end
			end
			local da = {}
			for _, id in ipairs(b.da) do da[#da + 1] = V.NombreObjeto(id) end
			out[#out + 1] = { banco = banco, nombre = nombre or L["Banco de peces"], da = table.concat(da, ", "), dist = mejor }
		end
	end
	table.sort(out, function(a, b)
		if a.dist and b.dist then return a.dist < b.dist end
		if a.dist or b.dist then return a.dist ~= nil end
		return tostring(a.nombre) < tostring(b.nombre)
	end)
	return out, mapa
end

local function tarjetasCerca(C)
	local out = {}
	local lista = bancosAqui(C)
	for i, b in ipairs(lista) do
		if i > 6 then break end
		out[#out + 1] = {
			variante = "compacta", icono = M.ICONO.cebo, titulo = b.nombre, texto = b.da,
			valor = b.dist and format(L["%d m"], floor(b.dist * 0.9144 + 0.5)) or nil,
			alClic = function() V.Guiar("object", b.banco) end,
			ayuda = L["Clic: Guíame al banco."],
		}
	end
	return out
end

-- Lo que tú sacas en esta zona (de tu diario).
local function textoMisCapturas()
	local zona = M.Lugar()
	local t = {}
	for id, e in pairs(M.Diario()) do
		local n = type(e) == "table" and type(e.zonas) == "table" and tonumber(e.zonas[zona]) or 0
		if n > 0 then t[#t + 1] = { id, n } end
	end
	table.sort(t, function(a, b) return a[2] > b[2] end)
	if #t == 0 then return format(L["Todavía no pescas en %s. Lo que saques aquí se anota por zona."], zona) end
	local partes = {}
	for i = 1, min(6, #t) do
		local id = t[i][1]
		partes[#partes + 1] = format(L["%s ×%d"], type(id) == "number" and V.NombreObjeto(id) or tostring(id), t[i][2])
	end
	return format(L["Lo que sacas en %s: %s."], zona, table.concat(partes, DOT))
end

local function tarjetasServicios(C)
	local out = {}
	local Ce = rawget(_G, "AlfaCerca")
	local cerca = type(Ce) == "table" and type(Ce.Texto) == "function" and Ce.Texto("trainer", M.SKILL) or nil
	out[#out + 1] = { icono = "ic-guia", titulo = L["Instructor de pesca"],
		texto = cerca or L["Te enseña Pesca y sus rangos. También vende la caña básica."],
		accion = { texto = L["Llévame"], icono = "ic-flecha", alClic = llevarInstructor } }
	out[#out + 1] = { icono = M.ICONO.cebo, titulo = L["Cañas y cebos"],
		texto = L["Los vendedores de suministros de pesca tienen cañas, lombrices y baratijas."],
		accion = { texto = L["Guíame"], icono = "ic-flecha", alClic = function() V.Guiar("item", 6530) end } }
	local activas = capaActiva(CAPAS.instructores) or capaActiva(CAPAS.vendedores)
	out[#out + 1] = { icono = "ic-mapa", titulo = L["En el mapa"],
		texto = activas and L["Los instructores y vendedores de pesca se ven en el mapa y el minimapa."] or L["Marca en el mapa a los instructores y vendedores de pesca de tu facción."],
		accion = { texto = activas and L["Quitar del mapa"] or L["Mostrar en el mapa"], icono = "ic-mapa", alClic = function() ponerCapas(not activas) V.Acomodar() end } }
	if C then
		local n = #instructores(C)
		out[1].insignias = { { format(L["%d en el mundo"], n), "neutro" } }
	end
	return out
end

local function tarjetasEquipo(C)
	local out = {}
	local ids = {}
	for _, id in ipairs(M.EQUIPO_GUIA) do ids[#ids + 1] = id end
	local cebos = {}
	for id in pairs(M.CEBOS) do cebos[#cebos + 1] = id end
	table.sort(cebos, function(a, b) return M.CEBOS[a].bono < M.CEBOS[b].bono end)
	for _, id in ipairs(cebos) do ids[#ids + 1] = id end
	for _, id in ipairs(ids) do
		local b = bono(id)
		local como = comoConseguir(C, id)
		local tienes = Eq.Cuenta(id) > 0
		out[#out + 1] = {
			variante = "compacta", icono = Eq.Icono(id) or "ic-pesca", tenir = false,
			titulo = V.NombreObjeto(id), texto = como or (M.CEBOS[id] and format(L["Cebo de %d minutos"], M.CEBOS[id].min) or ""),
			valor = tienes and L["lo tienes"] or (b > 0 and format(L["+%d"], b) or nil),
			alClic = function() V.Guiar("item", id) end, ayuda = L["Clic: Guíame a conseguirlo."],
		}
	end
	return out
end

local function tarjetasMisiones(C)
	local out = {}
	if not C then return out end
	for _, q in ipairs(M.MISIONES) do
		local ok, rec = pcall(C.Mision, q)
		local lado = ok and rec and C.Lado and select(2, pcall(C.Lado, q)) or nil
		if ok and rec and paraMi(type(lado) == "string" and lado or nil) then
			local h = hecha(q)
			local Cl = N.Cliente
			local titulo = (Cl and Cl.TituloMision and Cl.TituloMision(q)) or (C.Nombre and select(2, pcall(C.Nombre, "mision", q))) or nil
			out[#out + 1] = {
				variante = "compacta", icono = "ic-misiones", tono = h and "exito" or "acento",
				titulo = type(titulo) == "string" and titulo or (N.TituloMision and N.TituloMision(q)) or format(L["Misión %d"], q), -- (1.5.0: nunca su número)
				texto = rec.min and rec.min > 0 and format(L["Desde nivel %d"], rec.min) or nil,
				valor = h and L["hecha"] or nil,
				alClic = not h and function() V.Guiar("quest", q) end or nil,
				ayuda = not h and L["Clic: Guíame a la misión."] or nil,
			}
		end
	end
	table.sort(out, function(a, b) return (a.valor and 1 or 0) < (b.valor and 1 or 0) end)
	return out
end

local function tarjetaConcurso()
	local enCurso, inicio, fin = M.Concurso()
	local d = { icono = "ic-raros", tono = enCurso and "exito" or "acento", sobre = L["Concurso de pesca de Tuercespina"] }
	local t = date("*t", inicio)
	local cuando = format(L["%s %d/%d de %s a %s (tu hora)"], M.DIAS[t.wday] or "", t.day, t.month, date("%H:%M", inicio), date("%H:%M", fin))
	if enCurso then
		d.titulo = format(L["¡Es ahora! Hasta las %s"], date("%H:%M", fin))
		d.estado = { texto = L["En curso"], tono = "exito" }
	else
		d.titulo = format(L["El próximo: %s"], cuando)
	end
	d.texto = L["Cada domingo en Tuercespina: el primero en llevar 40 pescados sabrosos de los bancos especiales gana. También salen peces raros que se cambian por premios."]
	d.accion = { texto = L["Guíame a Bahía del Botín"], icono = "ic-flecha", alClic = function() V.Guiar("npc", M.CONCURSO_PNJ[1]) end }
	return d
end

---------------------------------------------------------------------------
-- La pestaña
---------------------------------------------------------------------------
local function construir(padre)
	registrar()
	local C = V.Codex()
	local p = V.Pagina(padre)
	local pila = p.pila
	local ui = {}
	ui.paso = pila:Agregar(K.Tarjeta(pila, { variante = "accion" }))
	ui.secTramos = pila:Agregar(K.Seccion(pila, L["De 1 a 300"], { enlace = { texto = L["Abrir la guía «Pesca 1-300»"], alClic = abrirGuia } }))
	ui.tramos = pila:Agregar(K.Rejilla(pila, { min = 380, gap = ESP.m }), { espacio = ESP.m })
	ui.secCerca = pila:Agregar(K.Seccion(pila, L["Cerca de ti"]))
	ui.cerca = pila:Agregar(K.Rejilla(pila, { min = 300, gap = ESP.s }), { espacio = ESP.m })
	ui.misCapturas = pila:Agregar(V.Parrafo(pila, "nota", "textoSuave"), { espacio = ESP.s })
	ui.secServ = pila:Agregar(K.Seccion(pila, L["Instructores y vendedores"]))
	ui.serv = pila:Agregar(K.Rejilla(pila, { min = 260, gap = ESP.m }), { espacio = ESP.m })
	ui.secEquipo = pila:Agregar(K.Seccion(pila, L["Equipo y cebos"]))
	ui.equipo = pila:Agregar(K.Rejilla(pila, { min = 300, gap = ESP.s }), { espacio = ESP.m })
	ui.secMis = pila:Agregar(K.Seccion(pila, L["Misiones de pesca"]))
	ui.mis = pila:Agregar(K.Rejilla(pila, { min = 300, gap = ESP.s }), { espacio = ESP.m })
	ui.concurso = pila:Agregar(K.Tarjeta(pila, { variante = "estado" }))
	-- 1.4.3 (plan 59): los peces de horario que aprendió de tus capturas (Temporada.lua).
	ui.horario = pila:Agregar(K.Tarjeta(pila, { variante = "estado" }), { espacio = ESP.m })
	ui.sinCodex = pila:Agregar(V.Parrafo(pila, "nota", "aviso"))
	p.antes = function()
		C = C or V.CodexListo()
		ui.paso:Set(siguientePaso())
		local tramos = tarjetasTramos()
		ui.tramos:Llenar(tramos)
		K.Mostrar(ui.secTramos, #tramos > 0)
		K.Mostrar(ui.tramos, #tramos > 0)
		local zona = M.Lugar()
		local cerca = tarjetasCerca(C)
		ui.secCerca:Set(format(L["Cerca de ti: %s"], zona), { enlace = mundo() and { texto = L["Ver bancos en el mapa"], alClic = verBancos } or nil })
		ui.cerca:Llenar(cerca)
		K.Mostrar(ui.cerca, #cerca > 0)
		local mis = textoMisCapturas()
		if #cerca == 0 then mis = L["No hay bancos de peces conocidos en esta zona: aquí se pesca en aguas abiertas."] .. " " .. mis end
		ui.misCapturas:Set(mis)
		ui.serv:Llenar(tarjetasServicios(C))
		ui.equipo:Llenar(tarjetasEquipo(C))
		local misiones = tarjetasMisiones(C)
		ui.mis:Llenar(misiones)
		K.Mostrar(ui.secMis, #misiones > 0)
		K.Mostrar(ui.mis, #misiones > 0)
		ui.concurso:Set(tarjetaConcurso())
		local hor = M.Temporada and M.Temporada.Tarjeta()
		if hor then ui.horario:Set(hor) end
		K.Mostrar(ui.horario, hor ~= nil)
		ui.sinCodex:Set(not C and L["Los datos del mundo no están disponibles: faltan los bancos, las misiones y de dónde sale cada cosa."] or nil)
	end
	return p
end

V.Registrar("guia", { nombre = L["Guía"], icono = "ic-guia", orden = 3, cambia = { habilidad = true, equipo = true }, construir = construir })
-- 1.5.0: llegó el título de una misión que salía como «Una misión»: la pestaña a la vista se rehace.
N.Escuchar("ALFA_TITULO_MISION", function() if V.Visible() and V.Actual() == "guia" and V.Acomodar then V.Acomodar() end end)
