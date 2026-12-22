-- Alfa - Rutas: «Llévame a…», de donde estés a donde quieras (toxic3000 /
-- La Jauría). GPL-3.0.
-- 1.3.0
--
-- Una ventana con todos los lugares a los que se viaja: los pueblos con
-- maestro de vuelo, las posadas, los muelles de barcos y zepelines, las
-- estaciones del tranvía y los portales (de la red de viaje de Alfa,
-- N.Viaje.LugaresDeViaje y N.Viaje.Portales, solo los de tu facción o neutrales). 1.3.1: el tranvía
-- salía como «Muelle de Forjaz» y los portales no salían. Eliges uno y la flecha te lleva: N.Viaje arma el
-- camino más rápido con vuelos, barcos, zepelines, portales, tu piedra de
-- hogar y a pie y Alfa te enseña la lista de tramos
-- («1. Vuela a Ventormenta · 3 min»). Ajuste rutas.llevame. Tecla
-- ALFA_RUTAS_LLEVAME y /alfa llevame [lugar].
--
--   Viaje.Destinos() -> { { nombre, zona, map, x, y, f, tipo, clave } }
--   Viaje.Buscar(texto) -> los que coinciden
--   Viaje.Ir(destino) -> ok, motivo   la flecha y el viaje
--   Viaje.Pasos() -> { { texto, segundos, tipo } } | nil   los tramos del viaje en curso
--   Viaje.Abrir()

local ADDON, M = ...
local L, K, N = M.L, M.K, M.N
local Vj = {}
M.Viaje = Vj

N.Fabrica(M.ID, { llevame = true })

local type, ipairs, pairs, tostring = type, ipairs, pairs, tostring
local format, floor = string.format, math.floor

local function encendido() return N.Ajuste(M.ID .. ".llevame") ~= false end

local function faccion()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f == "Alliance" then return 1 elseif f == "Horde" then return 2 end
	return 3
end

-- Un punto de la red en su mapa del juego (copia) | nil (M.BD.EnMapa, Datos.lua).
local function enMapa(p) return M.BD.EnMapa(p) end

-- El nombre de un lugar: el que sabe el viaje (lo del juego) o su zona.
local function nombreDe(p)
	local V = N.Viaje
	local n = V and type(V.NombreLugar) == "function" and V.NombreLugar(p)
	if n then return n end
	return p and p.map and M.Zona(p.map) or "?"
end

local ICONO = { vuelo = "ic-ruta", posada = "house", muelle = "ic-huella", tranvia = "ic-ruta", portal = "ic-cerca" }

local cache
function Vj.Destinos()
	if cache and cache.f == faccion() then return cache.lista end
	local V = N.Viaje
	local d = V and type(V.LugaresDeViaje) == "function" and V.LugaresDeViaje() or nil
	local lista, visto = {}, {}
	local function agregar(p, nombre, tipo)
		if not (p and p.map and p.x and p.y and type(nombre) == "string" and nombre ~= "") then return end
		local clave = tipo .. ":" .. nombre
		if visto[clave] then return end
		visto[clave] = true
		local zona = M.Zona(p.map)
		lista[#lista + 1] = { nombre = nombre, zona = zona, map = p.map, x = p.x, y = p.y, f = p.f, tipo = tipo, clave = clave,
			plegado = M.Plegar(nombre .. " " .. (zona or "")) }
	end
	if type(d) == "table" then
		for _, n in ipairs(d.vuelos or {}) do
			local nodo = V.Nodo and V.Nodo(n.id)
			local p = enMapa(n)
			if p then
				local nombre = p.name or (nodo and (nodo.nombre or nodo.name))
				agregar(p, type(nombre) == "string" and nombre ~= "" and nombre or nombreDe(p), "vuelo")
			end
		end
		for _, inn in ipairs(d.posadas or {}) do
			local p = enMapa(inn)
			if p then agregar(p, format(L["Posada de %s"], tostring(nombreDe(p))), "posada") end
		end
		for _, t in ipairs(d.transportes or {}) do
			for _, e in ipairs({ t.a, t.b }) do
				local p = enMapa(e)
				if p then
					local lugar = nombreDe(p)
					-- 1.3.1: el tranvía (Ventormenta-Forjaz) no es un muelle.
					if t.tipo == "tranvia" then
						agregar(p, format(L["Tranvía de %s"], tostring(lugar)), "tranvia")
					else
						agregar(p, format(t.tipo == "zepelin" and L["Torre de zepelines de %s"] or L["Muelle de %s"], tostring(lugar)), "muelle")
					end
				end
			end
		end
		-- 1.3.1: los portales (Darnassus-Rut'theran y los de Forever): la
		-- entrada de cada uno, con el lugar al que lleva.
		for _, t in ipairs(type(V.Portales) == "function" and V.Portales() or {}) do
			local a, b2 = enMapa(t.a), enMapa(t.b)
			if a and b2 then agregar(a, format(L["Portal a %s"], tostring(nombreDe(b2))), "portal") end
		end
	end
	table.sort(lista, function(a, b) return a.plegado < b.plegado end)
	-- (sin la red de viaje todavía, no se guarda: la próxima vez se vuelve a mirar)
	if #lista > 0 then cache = { f = faccion(), lista = lista } end
	return lista
end

-- 1.3.3: lo más cerca primero. La distancia es en línea recta
-- (M.LineaRecta, barata: nunca el buscador de rutas), con «≈ 4 min» o
-- «otro continente» en la fila; lo de otro continente va al final.
local function medir(lista)
	local desde = M.Aqui()
	local lejos = M.LEJOS
	for _, d in ipairs(lista) do
		local s = desde and M.LineaRecta(desde, d) or nil

		d.segundos = s and s < lejos and s or nil
		d.otroContinente = s ~= nil and s >= lejos or nil
	end
	table.sort(lista, function(a, b)
		local ca = a.segundos and 0 or (a.otroContinente and 1 or 2)
		local cb = b.segundos and 0 or (b.otroContinente and 1 or 2)
		if ca ~= cb then return ca < cb end
		if a.segundos and b.segundos and a.segundos ~= b.segundos then return a.segundos < b.segundos end
		return a.plegado < b.plegado
	end)
	return lista
end
Vj.Medir = medir

-- Para el banco: los lugares se vuelven a leer.
function Vj.Olvidar() cache = nil end

-- 1.4.2: tus destinos recientes (los últimos RECIENTES, por personaje), arriba
-- de la lista sin buscar, marcados «Reciente».
local RECIENTES = 3
local function recientes()
	local d = M.Personaje()
	if type(d.llevameRecientes) ~= "table" then d.llevameRecientes = {} end
	return d.llevameRecientes
end
function Vj.Recientes() return recientes() end
local function anotarReciente(d)
	if type(d) ~= "table" or type(d.clave) ~= "string" then return end
	local l = recientes()
	for i = #l, 1, -1 do if l[i] == d.clave then table.remove(l, i) end end
	table.insert(l, 1, d.clave)
	while #l > RECIENTES do l[#l] = nil end
end

function Vj.Buscar(texto)
	local q = M.Plegar(texto or "")
	local out = {}
	for _, d in ipairs(Vj.Destinos()) do
		if q == "" or d.plegado:find(q, 1, true) then out[#out + 1] = d end
	end
	out = medir(out)
	if q ~= "" then
		for _, d in ipairs(out) do d.reciente = nil end
		return out
	end
	local orden = {}
	for i, clave in ipairs(recientes()) do orden[clave] = i end
	local arriba, resto = {}, {}
	for _, d in ipairs(out) do
		d.reciente = orden[d.clave] and true or nil
		if d.reciente then arriba[#arriba + 1] = d else resto[#resto + 1] = d end
	end
	table.sort(arriba, function(a, b) return orden[a.clave] < orden[b.clave] end)
	for _, d in ipairs(resto) do arriba[#arriba + 1] = d end
	return arriba
end

-- «≈ 4 min» / «otro continente» / la zona, si no se sabe.
function Vj.Distancia(d)
	if d.segundos then return "\226\137\136 " .. M.Minutos(d.segundos) end
	if d.otroContinente then return L["otro continente"] end
	return d.zona or ""
end

local viaje -- { destino, objetivo }

function Vj.Ir(d)
	if not encendido() then return false, "apagado" end
	local Nav = N.Viaje
	if not (type(d) == "table" and d.map and d.x and d.y and Nav and type(Nav.Destino) == "function") then return false, "dato" end
	local nombre = d.nombre or L["Tu destino"]
	local ok, t = pcall(Nav.Destino, d.map, d.x, d.y, nombre, d.f)
	if not (ok and t) then return false, "flecha" end
	if type(Nav.Empezar) == "function" then pcall(Nav.Empezar, t, nombre, L["Llévame a…"]) end
	viaje = { destino = d, objetivo = t }
	anotarReciente(d)
	-- 1.4.2: el viaje sigue después de /reload (IrMision.lua).
	if M.IrMision then M.IrMision.Recordar(t, { map = d.map, x = d.x, y = d.y, f = d.f, nombre = nombre, etiqueta = L["Llévame a…"] }) end
	M.Empezar()
	M.Confirma(L["Llévame a…"], format(L["Vamos a %s: sigue la flecha."], nombre), { icono = "ic-huella" })
	return true
end

-- El viaje sigue mientras la flecha apunte a su destino.
local function vivo()
	if not viaje then return false end
	local Nav = N.Viaje
	local ok, t = pcall(function() return Nav and Nav.DestinoActual and Nav.DestinoActual() end)
	if ok and t == viaje.objetivo then return true end
	viaje = nil
	return false
end

local TIPO = { walk = "pie", fly = "vuelo", taxi = "vuelo", boat = "barco", zeppelin = "zepelin", tram = "tranvia",
	portal = "portal", hearth = "hogar", teleport = "hechizo", lift = "elevador" }

-- 1.4.9: el texto de un tramo: el que trae (los del motor) o uno propio (los
-- de N.Viaje.Ruta no traen texto: «Vuela a Ventormenta», «Toma el barco»...).
local TEXTO_TIPO = { boat = "Toma el barco", zeppelin = "Toma el zepelín", tram = "Toma el tranvía",
	portal = "Cruza el portal", hearth = "Usa tu piedra de hogar", teleport = "Usa tu hechizo de viaje" }
function Vj.TextoTramo(leg)
	if type(leg) ~= "table" then return L["Camina"] end
	local texto = leg.label
	if type(texto) == "string" and not (issecretvalue and issecretvalue(texto)) and texto ~= "" then return texto end
	if leg.kind == "fly" or leg.kind == "taxi" then
		local V, nodos = N.Viaje, leg.nodos
		local ultimo = type(nodos) == "table" and nodos[#nodos]
		local n = type(ultimo) == "number" and V and V.Nodo and V.Nodo(ultimo) or nil
		local nombre = type(n) == "table" and (n.nombre or n.name) or nil
		if type(nombre) == "string" and not (issecretvalue and issecretvalue(nombre)) and nombre ~= "" then
			return format(L["Vuela a %s"], nombre:match("^([^,]+),") or nombre)
		end
		return L["Vuela"]
	end
	local clave = TEXTO_TIPO[leg.kind]
	return clave and L[clave] or L["Camina"]
end

function Vj.Pasos()
	if not vivo() then return nil end
	local Nav = N.Viaje
	local ok, legs, ci = pcall(function() return Nav.Tramos() end)
	if not ok or type(legs) ~= "table" then return {} end
	local out = {}
	for i = ci or 1, #legs do
		local leg = legs[i]
		local texto = Vj.TextoTramo(leg)

		out[#out + 1] = { texto = texto, segundos = M.num(leg.seconds, 0), tipo = TIPO[leg.kind] or "pie", actual = i == ci }
	end
	return out
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------

local ventana
local buscado = ""

-- 1.4.3 (40): «Por ciudad» (Ciudades.lua): las ciudades y, en una, sus servicios.
local ciudad -- { map, nombre } la que miras (modo "ciudad")
local llenar
local function llenarCiudades()
	local Cu = M.Ciudades
	ventana.modo = "ciudades"
	ventana:Boton(L["‹ Volver a los lugares"])
	local lista = Cu.Lista()
	ventana:Llenar(lista, L["Llévame a…"], L["Por ciudad"], L["Elige una ciudad: te digo dónde está su banco, la subasta, tus maestros, el buzón y la posada."])
end
local function llenarCiudad()
	local Cu = M.Ciudades
	local c = ciudad
	ventana.modo = "ciudad"
	ventana:Boton(L["‹ Volver a las ciudades"])
	ventana:Llenar({}, L["Llévame a…"], c.nombre, L["Buscando lo que hay en la ciudad…"])
	Cu.Servicios(c.map, function(lista, motivo)
		if not (ventana and ventana:IsShown() and ventana.modo == "ciudad" and ciudad == c) then return end
		if not lista then
			ventana:Llenar({}, L["Llévame a…"], c.nombre, M.Indice.TextoMotivo(motivo))
			return
		end
		ventana:Llenar(lista, L["Llévame a…"], c.nombre,
			#lista > 0 and L["Elige a dónde ir dentro de la ciudad: la flecha te lleva desde donde estés."] or L["No sé de servicios en esta ciudad."])
	end)
end
function Vj.PorCiudad(map)
	if not encendido() then return false end
	if not ventana then Vj.Abrir() end
	if not ventana:IsShown() then ventana:Abrir() end
	if map then
		for _, c in ipairs(M.Ciudades.Lista()) do if c.map == map then ciudad = c end end
		if not ciudad or ciudad.map ~= map then ciudad = { map = map, nombre = M.Zona(map) or "?" } end
		llenarCiudad()
	else
		llenarCiudades()
	end
	return true
end
local function botonArriba()
	if not ventana then return end
	if ventana.modo == "ciudad" then llenarCiudades()
	elseif ventana.modo == "ciudades" then ventana.modo = "destinos" ciudad = nil llenar()
	else llenarCiudades() end
end

-- El vacío de la lista (VentanaSimple lo copia en cada Llenar).
local VACIO = { lobo = "atento", titulo = L["No encontré ese lugar"], texto = L["Prueba con el nombre del pueblo o de la zona."] }

function llenar()
	if not (ventana and ventana:IsShown()) then return end
	if ventana.modo == "ciudades" or ventana.modo == "ciudad" then return end
	if M.Ciudades then ventana:Boton(L["Por ciudad: banco, subasta, maestros…"]) end
	local pasos = buscado == "" and Vj.Pasos() or nil
	if pasos and #pasos > 0 then
		local total = 0
		for _, p in ipairs(pasos) do total = total + p.segundos end
		ventana.modo = "pasos"
		ventana:Llenar(pasos, L["Llévame a…"], viaje.destino.nombre,
			format(L["Tu camino: %s, %s. Escribe arriba para ir a otro lugar."], M.Plural(#pasos, L["%d tramo"], L["%d tramos"]), M.Minutos(total)))
		return
	end
	ventana.modo = "destinos"
	local lista = Vj.Buscar(buscado)
	-- 1.5.0: sin buscar nada y sin lugares (la red de viaje aún no cargó: en combate, o
	-- recién entraste), el vacío lo dice y trae «Probar otra vez» (antes no tenía salida).
	if buscado == "" and #lista == 0 then
		VACIO.titulo, VACIO.texto = L["Aún no tengo los lugares de viaje"], L["Se cargan fuera de combate. Prueba otra vez en un momento."]
		VACIO.accion = { texto = L["Probar otra vez"], icono = "ic-ruta", alClic = function() llenar() end }
	else
		VACIO.titulo, VACIO.texto, VACIO.accion = L["No encontré ese lugar"], L["Prueba con el nombre del pueblo o de la zona."], nil
	end
	ventana:Llenar(lista, L["Llévame a…"], M.Plural(#lista, L["%d lugar"], L["%d lugares"]),
		L["Elige a dónde ir: Alfa arma el camino con vuelos, barcos, zepelines, portales y a pie."])
end
Vj.Refrescar = llenar

local function armar()
	ventana = M.VentanaSimple({
		nombre = "AlfaRutasLlevame", titulo = L["Llévame a…"], icono = "ic-huella", ancho = 440, alto = 520,
		boton = M.Ciudades and { texto = "", alClic = function() botonArriba() end } or nil, -- 1.4.3 (40)
		-- 1.4.2: Enter te lleva al primero de la lista.
		buscador = { ayuda = L["Buscar un lugar…"], alCambiar = function(t) buscado = t or "" llenar() end,
			alEnter = function(t) Vj.IrAlPrimero(t) end },
		vacio = VACIO,
		crear = function(fila)
			fila.Icono = K.Icono(fila, "ic-ruta", 14, "acento")
			fila.Icono:SetPoint("LEFT", fila, "LEFT", 10, 0)
			fila.Texto = K.Texto(fila, "cuerpo", "texto")
			fila.Texto:SetPoint("LEFT", fila, "LEFT", 32, 0)
			fila.Extra = K.Texto(fila, "pequeno", "textoTenue")
			fila.Extra:SetPoint("RIGHT", fila, "RIGHT", -10, 0)
			fila.Extra:SetJustifyH("RIGHT")
			fila.Texto:SetPoint("RIGHT", fila.Extra, "LEFT", -8, 0)
		end,
		pintar = function(fila, d, i)
			if ventana.modo == "pasos" then
				K.SetIcono(fila.Icono, d.actual and "ic-seguir" or "ic-huella", d.actual and "acento" or "textoTenue")
				K.Escribir(fila.Texto, format(L["%d. %s"], i, d.texto))
				K.Escribir(fila.Extra, d.segundos > 0 and M.Minutos(d.segundos) or "")
				K.ColorTexto(fila.Texto, d.actual and "acento" or "texto")
			elseif ventana.modo == "ciudades" then
				K.SetIcono(fila.Icono, "ic-mundo", d.aqui and "acento" or "textoTenue")
				K.Escribir(fila.Texto, d.nombre)
				K.Escribir(fila.Extra, d.aqui and L["Estás aquí"] or "")
				K.ColorTexto(fila.Texto, "texto")
			elseif ventana.modo == "ciudad" then
				K.SetIcono(fila.Icono, d.icono or "ic-huella", d.mio and "acento" or "textoTenue")
				K.Escribir(fila.Texto, d.nombre)
				K.Escribir(fila.Extra, d.quien or "")
				K.ColorTexto(fila.Texto, "texto")
			else
				K.SetIcono(fila.Icono, ICONO[d.tipo] or "ic-ruta", "acento")
				K.Escribir(fila.Texto, d.nombre)
				-- 1.3.3: cuánto queda; 1.4.2: «Reciente» en tus últimos destinos.
				K.Escribir(fila.Extra, d.reciente and (L["Reciente"] .. " \194\183 " .. Vj.Distancia(d)) or Vj.Distancia(d))
				K.ColorTexto(fila.Texto, "texto")
			end
		end,
		alClic = function(d)
			if ventana.modo == "ciudades" then ciudad = d llenarCiudad() return end
			if ventana.modo == "ciudad" then if M.Ciudades.Ir(d) then ventana:Cerrar() end return end
			if ventana.modo ~= "destinos" then return end
			if Vj.Ir(d) then
				buscado = ""
				if ventana.Buscador and ventana.Buscador.SetTexto then ventana.Buscador:SetTexto("") end
				N.Despues(0.5, llenar)
			end
		end,
	})
end

-- 1.4.2: Enter en el buscador: al primero de lo que encontró.
function Vj.IrAlPrimero(texto)
	if not ventana or ventana.modo ~= "destinos" then return false end
	local t = type(texto) == "string" and texto or buscado
	if M.Plegar(t or "") == "" then return false end
	local d = Vj.Buscar(t)[1]
	if not d then return false end
	if Vj.Ir(d) then
		buscado = ""
		if ventana.Buscador and ventana.Buscador.SetTexto then ventana.Buscador:SetTexto("") end
		N.Despues(0.5, llenar)
		return true
	end
	return false
end

function Vj.Abrir()
	if not encendido() then return false end
	if not ventana then armar() end
	ventana:Abrir()
	if ventana.modo == "ciudades" or ventana.modo == "ciudad" then ventana.modo = "destinos" ciudad = nil end
	llenar()
	return true
end

N.Escuchar("ALFA_VIAJE_RUTA", function() if ventana and ventana:IsShown() and ventana.modo ~= "destinos" then N.Despues(0.1, llenar) end end)

BINDING_NAME_ALFA_RUTAS_LLEVAME = L["Llévame a… (el camino a cualquier lugar)"]

N.Comando("llevame", function(resto)
	local texto = type(resto) == "string" and resto:match("^%s*(.-)%s*$") or ""
	-- 1.4.3 (40): /alfa llevame ciudad
	local pl = M.Plegar(texto)
	if M.Ciudades and (pl == "ciudad" or pl == "ciudades" or pl == "city") then return Vj.PorCiudad() end
	if texto ~= "" then
		local l = Vj.Buscar(texto)
		if #l == 1 then return Vj.Ir(l[1]) end
		buscado = texto
	end
	Vj.Abrir()
	if texto ~= "" and ventana and ventana.Buscador and ventana.Buscador.SetTexto then ventana.Buscador:SetTexto(texto) end
end)
