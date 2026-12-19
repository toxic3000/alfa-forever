-- Alfa - Mundo: tus entrenadores y tus provisiones en el mapa (1.4.0, mejoras
-- 35 y 36). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos capas propias de N.Pines, solo de la zona donde estás:
--   mundo.entrenadores  el entrenador de tu clase y los de TUS oficios (si
--                       aún no tienes ninguno, los de todos, para elegir);
--   mundo.provisiones   quien vende comida y agua y quien repara.
-- Son las que pide el jugador al llegar a un pueblo («¿dónde entreno?»,
-- «¿dónde compro agua?»).
--
-- 1.5.0 (R53): los datos son los de Alfa: lo que hace cada PNJ, de sus banderas
-- (AlfaDatos.Info: entrena, vende, repara; de un entrenador, si es de clase y de
-- cuál), lo que vende (AlfaDatos.Vende + ObjetoInfo: comida o agua) y, de
-- ServiciosDatos.lua (tools/servicios.py), a qué facción atiende y qué oficio
-- enseña. Solo los que te atienden y fuera de mazmorras. Se leen una vez por
-- sesión, poco a poco (unos ms por cuadro, fuera de combate) y solo con los
-- datos ya cargados (los carga el mapa de Alfa al abrirse, Marcas.lua). Nada se
-- arma con las capas apagadas. Ya nada del Codex del motor.
--
-- 1.5.1: la capa «Servicios» (maps.services, ajustes maps.servicePins y maps.serviceMinimap,
-- apagada de fábrica) por fin tiene quién la publique: los buzones (objetos del mundo de clase
-- «buzon»), el banco, la casa de subastas y los establos de tu zona, con los mismos datos.
--
--   Sv.Indexar(listo)  Sv.Listo()  Sv.Refrescar()
--   Sv.Entrenadores(zona) -> { { id, nombre, que, puntos = { { map, x, y } } } }
--   Sv.Provisiones(zona)  -> lo mismo, con que = { comida, reparar }
--   Sv.Servicios(zona)    -> lo mismo, con que = { buzon, banco, subasta, establos }
--   Sv.Datos(id) -> facción (1 A, 2 H, 3 las dos, 0 ninguna), oficio | nil

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, tostring, format, abs = type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.abs
local sort, find, sub = table.sort, string.find, string.sub

local Sv = {}
M.Servicios = Sv

local CAPA_E, CAPA_P, CAPA_S = "mundo.entrenadores", "mundo.provisiones", "maps.services"
Sv.CAPA_E, Sv.CAPA_P, Sv.CAPA_S = CAPA_E, CAPA_P, CAPA_S
local BUZON = 6 -- (obj_info, 2.º campo: la clase «buzon» de AlfaDatos.ObjetoMundoInfo)
local PRESUPUESTO_MS = 1 -- (1.5.0: los tres índices del mapa, 3 ms entre todos: el mapa se mueve suave mientras se arman)
local CERCA = 3   -- % del mapa: dos apariciones del mismo PNJ así de juntas son una
local RIDING = 762
-- La clase del juego (UnitClass) -> su número en las bases (trainer_class).
local CLASE = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

local login = false
local indice  -- zona -> { e, ... }  (e = { id, nombre, puntos, clase, oficio, comida, reparar })
local leyendo -- { ids, i, porZona, listo }

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end

local function rgb(nombre)
	local T = N.Kit
	if T and type(T.Color) == "function" then
		local ok, r, g, b = pcall(T.Color, nombre)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 1, 1, 1
end
local function color(nombre) local r, g, b = rgb(nombre) return { r, g, b, 1 } end

local function prendida(capa) return N.Ajuste(capa) ~= false end
-- «Servicios» viene apagada de fábrica (maps.servicePins = false).
local function servicios() return N.Ajuste("maps.servicePins") and true or false end
local function quiere() return prendida(CAPA_E) or prendida(CAPA_P) or servicios() end

local function info()
	local C = N.Cliente
	local ok, i = pcall(function() return C and C.Jugador and C.Jugador() end)
	return ok and type(i) == "table" and i or {}
end

local function reloj()
	local f = rawget(_G, "debugprofilestop")
	if type(f) == "function" then return f() end
	return (os and os.clock and os.clock() or 0) * 1000
end

-- Tus oficios: las líneas que ya aprendiste (sin la equitación).
function Sv.MisOficios()
	local C = N.Cliente
	local out = {}
	if not (C and type(C.OFICIOS) == "table" and type(C.RangoOficio) == "function") then return out end
	for _, linea in pairs(C.OFICIOS) do
		if linea ~= RIDING then
			local ok, r = pcall(C.RangoOficio, linea)
			if ok and tonumber(r) then out[#out + 1] = linea end
		end
	end
	sort(out)
	return out
end

-- 1.4.9: el nombre del oficio lo da el juego (N.Cliente.NombreOficio).
local function nombreOficio(linea)
	local C = N.Cliente
	if C and type(C.NombreOficio) == "function" then
		local ok, n = pcall(C.NombreOficio, linea)
		if ok and type(n) == "string" and n ~= "" then return n end
	end
	return L["tu oficio"]
end

---------------------------------------------------------------------------
-- ServiciosDatos.lua: «id<TAB>facción[;oficio]» por línea, en orden de id
---------------------------------------------------------------------------
local cacheDatos = {}
function Sv.Datos(id)
	id = tonumber(id)
	local texto = M.SERVICIOS
	if not (id and type(texto) == "string") then return nil end
	local c = cacheDatos[id]
	if c == nil then
		c = false
		local _, fin = find(texto, "\n" .. id .. "\t", 1, true)
		if fin then
			local resto = sub(texto, fin + 1, (find(texto, "\n", fin + 1, true) or #texto + 1) - 1)
			local f, o = resto:match("^(%d+);?(%d*)$")
			if f then c = { tonumber(f), tonumber(o) } end
		end
		cacheDatos[id] = c
	end
	if not c then return nil end
	return c[1], c[2]
end

-- 1.8.4 (extra 2): tu bando se pregunta una vez por cuadro. Antes cada vendedor le pedía al juego todo tu personaje
-- (nombre, reino, raza, clase, nivel, experiencia...) solo para saber si eras de la Alianza o la Horda: 942 veces en una sesión corta.
local bandoT, bando
local function tuBando()
	local t = GetTime and GetTime() or 0
	if bandoT ~= t or bando == nil then
		bandoT = t
		local C = N.Cliente
		local ok, f = pcall(function() return C and C.Faccion and C.Faccion() end)
		bando = ok and f or false
	end
	return bando or nil
end

-- ¿Te atiende? (sin dato: sí, como antes con lo neutral)
local function teAtiende(id)
	local f = Sv.Datos(id)
	if not f then return true end
	local mia = tuBando()
	if mia == "Alliance" then return f % 2 == 1 end
	if mia == "Horde" then return f >= 2 end
	return f == 3
end
Sv.TeAtiende = teAtiende

---------------------------------------------------------------------------
-- La lectura (una vez, poco a poco)
---------------------------------------------------------------------------
local function datos()
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Listo and D.Listo() and D.Cada and D.Info and D.Lugares) then return nil end
	return D
end

local vendeComida = {}
local function comida(D, id)
	local v = vendeComida[id]
	if v ~= nil then return v end
	v = false
	local lista = D.Vende and D.Vende(id)
	for _, e in ipairs(lista or {}) do
		-- 1.5.0 (basura): el tipo del objeto en crudo (3.º campo: 3 comida, 4 agua), sin su ficha
		if D.Campos then
			local t = D.Campos("objetos_info", e.id, 3)
			if t == 3 or t == 4 then v = true break end
		else
			local o = D.ObjetoInfo and D.ObjetoInfo(e.id)
			if o and (o.tipo == "comida" or o.tipo == "agua") then v = true break end
		end
	end
	vendeComida[id] = v
	return v
end

-- Lo que hace un PNJ para ti: e | nil
local function leer(D, id, clase)
	-- 1.5.1: un objeto del mundo (id < 0): solo si es un buzón. Se mira aquí, dentro del
	-- presupuesto por cuadro de paso(), no al armar la lista (era un tirón al abrir el mapa).
	if id < 0 then
		if D.Campos and D.Campos("obj_info", -id, 2) == BUZON then return { id = id, buzon = true } end
		return nil
	end
	-- 1.5.0 (paridad con la 1.4.6, basura): sin banderas (no entrena, no repara, no vende) no hay
	-- nada que leer: se mira en crudo antes de que D.Info guarde una tabla por cada PNJ.
	-- 1.5.0 (basura): las banderas y el instructor en crudo (AD.Campos: banderas 4,
	-- tipo y clase del instructor 5 y 6), sin armar la ficha del PNJ (AD.Info).
	local entrena, repara, vende, tipoE, claseE, banco, subasta, establos
	local B = D.BANDERAS
	if D.Campos and B then
		local banderas
		banderas, tipoE, claseE = D.Campos("pnj_info", id, 4, 5, 6)
		banderas = banderas or 0
		if banderas == 0 then return nil end
		local function con(x) return x and math.floor(banderas / x) % 2 == 1 end
		entrena, repara, vende = con(B.entrena), con(B.repara), con(B.vende)
		banco, subasta, establos = con(B.banco), con(B.subasta), con(B.establos)
		tipoE = tipoE or 0
	else
		local i = D.Info(id)
		if not (i and i.es) then return nil end
		entrena, repara, vende = i.es.entrena, i.es.repara, i.es.vende
		banco, subasta, establos = i.es.banco, i.es.subasta, i.es.establos
		tipoE, claseE = i.entrenador and i.entrenador.tipo, i.entrenador and i.entrenador.clase
	end
	local e
	if banco then e = e or { id = id } e.banco = true end
	if subasta then e = e or { id = id } e.subasta = true end
	if establos then e = e or { id = id } e.establos = true end
	if entrena and tipoE then
		if tipoE == 0 and clase and claseE == clase then e = e or { id = id } e.clase = true end
		if tipoE == 2 then
			local _, oficio = Sv.Datos(id)
			if oficio then e = e or { id = id } e.oficio = oficio end
		end
	end
	if repara then e = e or { id = id } e.reparar = true end
	if vende and not (e and (e.clase or e.oficio)) and comida(D, id) then e = e or { id = id } e.comida = true end
	if not e or not teAtiende(id) then return nil end
	return e
end

local function anotar(porZona, D, e)
	local Nv = M.Niveles
	for _, s in ipairs(D.Lugares(e.id) or {}) do
		local map, x, y = tonumber(s.map), tonumber(s.x), tonumber(s.y)
		local zona = map and Nv and Nv.ZonaDe and Nv.ZonaDe(map) or map
		if zona and zona ~= map then
			local C = N.Cliente
			if C and C.MundoAMapa and s.c then
				local ok, a, b = pcall(C.MundoAMapa, s.c, s.wx, s.wy, zona)
				x, y = ok and N.LeerNumero(a) or nil, ok and N.LeerNumero(b) or nil
			end
		end
		if zona and x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
			local lista = porZona[zona]
			if not lista then lista = {} porZona[zona] = lista end
			local r
			for _, o in ipairs(lista) do if o.id == e.id then r = o break end end
			if not r then
				r = { id = e.id, clase = e.clase, oficio = e.oficio, comida = e.comida, reparar = e.reparar, puntos = {},
					buzon = e.buzon, banco = e.banco, subasta = e.subasta, establos = e.establos }
				lista[#lista + 1] = r
			end
			local junto = false
			for _, p in ipairs(r.puntos) do
				if abs(p.x - x) < CERCA and abs(p.y - y) < CERCA then junto = true break end
			end
			if not junto then r.puntos[#r.puntos + 1] = { map = zona, x = x, y = y } end
		end
	end
end

local function paso() -- (true: otro pedazo en el cuadro siguiente; un número: en esos segundos. N.PorPedazos)
	local b = leyendo
	if not b then return end
	local D = datos()
	if not D then leyendo = nil return end
	-- 1.5.0 (rendimiento): solo pinta en un mapa; con los dos cerrados se pausa
	-- y sigue al abrir uno (Indexar). Antes seguía detrás de lo que abrías después.
	-- 1.5.6 (R5): salvo el que se arma en un rato libre (b.libre: Marcas.lua, Mc.PrepararEnLibre).
	if not b.libre and M.MapaAbierto and not M.MapaAbierto() then b.pausado = true return end
	-- 1.7.0: lo que se arma en un rato libre, con el mapa cerrado, espera a la ventana que el jugador abrió y
	-- se está armando (N.Tarea.Cede: la Enciclopedia)
	if b.libre and not (M.MapaAbierto and M.MapaAbierto()) and N.Tarea and N.Tarea.Cede and N.Tarea.Cede() then
		return 0.25
	end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.servicios", function() N.PorPedazos(paso) end)
		return
	end
	-- 1.5.0 (rendimiento): el cuadro es de todos (N.Tarea, Reloj.lua): antes cada índice
	-- del mapa tomaba sus 3 ms aparte (tres a la vez: 9 ms más lo demás).
	local Tr = N.Tarea
	local t0 = Tr and Tr.Abrir and Tr.Abrir() or reloj()
	-- 1.5.6 (R5): los ids de los objetos del mundo, por partes (AD.PrepararIds), en el primer paso.
	if b.conObjetos then
		local sigue = function() return (not (Tr and Tr.Sigue) or Tr.Sigue(t0)) and reloj() - t0 < PRESUPUESTO_MS end
		if D.PrepararIds and not D.PrepararIds("obj_info", sigue) then
			if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
			return true
		end
		b.conObjetos = nil
		local ids = b.ids
		pcall(D.Cada, "obj_info", function(id) ids[#ids + 1] = -id end)
	end
	while b.i <= #b.ids do
		local id = b.ids[b.i]
		local ok, e = pcall(leer, D, id, b.clase)
		if ok and e then pcall(anotar, b.porZona, D, e) end
		b.i = b.i + 1
		-- (y nunca más de PRESUPUESTO_MS propios: es un índice de fondo, sin prisa)
		if Tr and Tr.Sigue and not Tr.Sigue(t0) then break end
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if Tr and Tr.Cerrar then Tr.Cerrar(t0) end
	if b.i <= #b.ids then return true end
	indice = b.porZona
	leyendo = nil
	local fin = b.listo
	Sv.Refrescar()
	if fin then pcall(fin) end
end

-- Lee los datos (una vez por sesión); `listo` al terminar. -> true si ya estaban.
-- libre (1.5.6, R5): en un rato libre, con los mapas cerrados (no se pausa).
function Sv.Indexar(listo, libre)
	if indice then if listo then listo() end return true end
	if leyendo then
		if libre then leyendo.libre = true end
		if leyendo.pausado then leyendo.pausado = nil N.PorPedazos(paso) end
		return false
	end
	local D = datos()
	if not D or not quiere() then return false end
	-- Solo los que tienen algo que ofrecer (ServiciosDatos los trae a todos): pocos.
	local ids = {}
	for id in (M.SERVICIOS or ""):gmatch("\n(%d+)\t") do ids[#ids + 1] = tonumber(id) end
	-- 1.5.1: y los objetos del mundo (id < 0 como en AlfaDatos; ~1000, solo sus ids: si cada
	-- uno es un buzón lo mira leer() poco a poco, con el presupuesto de paso()).
	-- 1.5.6 (R5): sus ids se juntan en el primer paso, por partes (conObjetos).
	leyendo = { ids = ids, i = 1, porZona = {}, listo = listo, clase = CLASE[info().class or ""],
		conObjetos = D.Campos and true or nil, libre = libre and true or nil }
	N.PorPedazos(paso)
	return false
end

function Sv.Listo() return indice ~= nil end
function Sv.Olvidar() indice, leyendo = nil, nil end

---------------------------------------------------------------------------
-- Lo de una zona
---------------------------------------------------------------------------
local function nombreDe(e)
	if e.id < 0 then return nil end -- (un buzón: su nombre es lo que es)
	local D = rawget(_G, "AlfaDatos")
	local n = D and D.Nombre and D.Nombre("pnj", e.id)
	if type(n) == "string" and not secreto(n) and n ~= "" then return n end
	return nil
end

local function copia(e, que)
	return { id = e.id, nombre = nombreDe(e), puntos = e.puntos, que = que }
end

local function ordenar(out)
	sort(out, function(a, b)
		local na, nb = a.nombre or "", b.nombre or ""
		if na ~= nb then return na < nb end
		return a.id < b.id
	end)
	return out
end

function Sv.Entrenadores(zona)
	local out = {}
	if not (indice and zona) then return out end
	local mios = {}
	for _, l in ipairs(Sv.MisOficios()) do mios[l] = true end
	local todos = next(mios) == nil -- sin oficios todavía: todos, para que elijas
	for _, e in ipairs(indice[zona] or {}) do
		local que = {}
		if e.clase then que.clase = true end
		if e.oficio and (todos or mios[e.oficio]) then que[e.oficio] = true end
		if next(que) then out[#out + 1] = copia(e, que) end
	end
	return ordenar(out)
end

function Sv.Servicios(zona)
	local out = {}
	if not (indice and zona) then return out end
	for _, e in ipairs(indice[zona] or {}) do
		if e.buzon or e.banco or e.subasta or e.establos then
			out[#out + 1] = copia(e, { buzon = e.buzon or nil, banco = e.banco or nil, subasta = e.subasta or nil, establos = e.establos or nil })
		end
	end
	return ordenar(out)
end

function Sv.Provisiones(zona)
	local out = {}
	if not (indice and zona) then return out end
	for _, e in ipairs(indice[zona] or {}) do
		if e.comida or e.reparar then out[#out + 1] = copia(e, { comida = e.comida or nil, reparar = e.reparar or nil }) end
	end
	return ordenar(out)
end

---------------------------------------------------------------------------
-- Las capas
---------------------------------------------------------------------------
local function llevar(e, s)
	local Nav = N.Viaje
	if not (Nav and type(Nav.Destino) == "function") then return end
	pcall(Nav.Destino, s.map, s.x, s.y, e.nombre or L["Tu destino"], nil, "npc")
end

local function queHace(e)
	local partes = {}
	if e.que.clase then partes[#partes + 1] = L["Entrenador de tu clase"] end
	local lineas = {}
	for k in pairs(e.que) do if type(k) == "number" then lineas[#lineas + 1] = k end end
	sort(lineas)
	for _, l in ipairs(lineas) do partes[#partes + 1] = format(L["Entrenador de %s"], nombreOficio(l)) end
	if e.que.comida then partes[#partes + 1] = L["Vende comida y agua"] end
	if e.que.reparar then partes[#partes + 1] = L["Repara tu equipo"] end
	if e.que.buzon then partes[#partes + 1] = L["Buzón"] end
	if e.que.banco then partes[#partes + 1] = L["Banco"] end
	if e.que.subasta then partes[#partes + 1] = L["Casa de subastas"] end
	if e.que.establos then partes[#partes + 1] = L["Establos"] end
	return table.concat(partes, " \194\183 ")
end
Sv.QueHace = queHace

local function pines(lista, icono, tono, prioridad)
	local out = {}
	local col = color(tono)
	for _, e in ipairs(lista) do
		local que = queHace(e)
		local nombre = e.nombre or que
		for _, s in ipairs(e.puntos) do
			out[#out + 1] = {
				map = s.map, x = s.x, y = s.y, icon = type(icono) == "function" and icono(e) or icono, size = 15,
				color = col, priority = prioridad, label = nombre,
				tooltip = function(tip)
					tip:SetText(nombre, rgb("text"))
					if e.nombre then tip:AddLine(que, rgb(tono)) end
					tip:AddLine(L["Clic: la flecha te lleva."], rgb("textDim"))
				end,
				onClick = function(boton) if boton == "LeftButton" then llevar(e, s) end end,
			}
		end
	end
	return out
end

local function iconoEntrenador(e) return e.que.clase and "map:trainer-class" or "map:trainer-profession" end
local function iconoProvision(e) return e.que.reparar and not e.que.comida and "map:repair" or "map:vendor" end

local function iconoServicio(e)
	local q = e.que
	return (q.buzon and "map:mailbox") or (q.banco and "map:bank") or (q.subasta and "map:auction") or "map:stable"
end

local function poner(Pins, capa, lista, mini)
	if lista and #lista > 0 then
		Pins.Capa(capa, lista, { mundo = true, minimapa = mini and true or false })
	else
		Pins.Limpiar(capa)
	end
end

function Sv.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	local zona = M.Descubrir and M.Descubrir.Zona()
	local e, p, s = prendida(CAPA_E), prendida(CAPA_P), servicios()
	local function nada() Pins.Limpiar(CAPA_E) Pins.Limpiar(CAPA_P) Pins.Limpiar(CAPA_S) end
	if not ((e or p or s) and zona) then nada() return end
	-- (1.5.0, carga contra la 1.4.6: sus pines son del mapa; el índice se arma con un mapa
	-- abierto, no porque la guía cargó los datos al entrar)
	if not indice and M.MapaAbierto and not M.MapaAbierto() then nada() return end
	if not Sv.Indexar() and not indice then nada() return end
	poner(Pins, CAPA_E, e and pines(Sv.Entrenadores(zona), iconoEntrenador, "npc", 2) or nil)
	poner(Pins, CAPA_P, p and pines(Sv.Provisiones(zona), iconoProvision, "place", 1) or nil)
	poner(Pins, CAPA_S, s and pines(Sv.Servicios(zona), iconoServicio, "npc", 1) or nil, N.Ajuste("maps.serviceMinimap"))
end

local pendiente = false
local function pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, err = pcall(Sv.Refrescar)
		if not ok then N.Error(err) end
	end)
end
Sv.Pronto = pronto

if type(N.AlConectar) == "function" then
	N.AlConectar(function()
		login = true
		N.Despues(9, Sv.Refrescar)
		local Lya = rawget(_G, "AlfaLya")
		if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
			pcall(Lya.Ensenar, { id = "mundo.servicios", icono = "ic-mundo", modulo = "mundo",
				pregunta = L["¿Dónde entreno y dónde compro agua?"],
				respuesta = L["En el mapa de Alfa, «Tus entrenadores» marca al de tu clase y a los de tus oficios en tu zona, y «Comida, agua y reparación» a quien te vende provisiones y te repara. Clic en uno y la flecha te lleva."] })
		end
	end)
end

for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "SKILL_LINES_CHANGED" }) do
	N.Evento(ev, function() if login then pronto(2) end end)
end
N.Evento("ADDON_LOADED", function(_, nombre)
	if nombre == "Alfa_Datos" and login and quiere() then pronto(2) end
end)
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(path)
		if path == "" or path == "mundo" or path == "maps" or path == CAPA_E or path == CAPA_P
			or path == "maps.servicePins" or path == "maps.serviceMinimap" then
			pronto(0)
		end
	end)
end
