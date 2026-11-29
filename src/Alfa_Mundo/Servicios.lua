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
--   Sv.Indexar(listo)  Sv.Listo()  Sv.Refrescar()
--   Sv.Entrenadores(zona) -> { { id, nombre, que, puntos = { { map, x, y } } } }
--   Sv.Provisiones(zona)  -> lo mismo, con que = { comida, reparar }
--   Sv.Datos(id) -> facción (1 A, 2 H, 3 las dos, 0 ninguna), oficio | nil

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, tostring, format, abs = type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.abs
local sort, find, sub = table.sort, string.find, string.sub

local Sv = {}
M.Servicios = Sv

local CAPA_E, CAPA_P = "mundo.entrenadores", "mundo.provisiones"
Sv.CAPA_E, Sv.CAPA_P = CAPA_E, CAPA_P
local PRESUPUESTO_MS = 3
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

-- ¿Te atiende? (sin dato: sí, como antes con lo neutral)
local function teAtiende(id)
	local f = Sv.Datos(id)
	if not f then return true end
	local mia = info().faction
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
		local o = D.ObjetoInfo and D.ObjetoInfo(e.id)
		if o and (o.tipo == "comida" or o.tipo == "agua") then v = true break end
	end
	vendeComida[id] = v
	return v
end

-- Lo que hace un PNJ para ti: e | nil
local function leer(D, id, clase)
	local i = D.Info(id)
	if not (i and i.es) then return nil end
	local e = { id = id }
	local algo = false
	if i.es.entrena and i.entrenador then
		if i.entrenador.tipo == 0 and clase and i.entrenador.clase == clase then e.clase, algo = true, true end
		if i.entrenador.tipo == 2 then
			local _, oficio = Sv.Datos(id)
			if oficio then e.oficio, algo = oficio, true end
		end
	end
	if i.es.repara then e.reparar, algo = true, true end
	if i.es.vende and comida(D, id) and not (e.clase or e.oficio) then e.comida, algo = true, true end
	if not algo or not teAtiende(id) then return nil end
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
				r = { id = e.id, clase = e.clase, oficio = e.oficio, comida = e.comida, reparar = e.reparar, puntos = {} }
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

local function paso()
	local b = leyendo
	if not b then return end
	local D = datos()
	if not D then leyendo = nil return end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mundo.servicios", function() N.Despues(0, paso) end)
		return
	end
	local t0 = reloj()
	while b.i <= #b.ids do
		local id = b.ids[b.i]
		local ok, e = pcall(leer, D, id, b.clase)
		if ok and e then pcall(anotar, b.porZona, D, e) end
		b.i = b.i + 1
		if reloj() - t0 >= PRESUPUESTO_MS then break end
	end
	if b.i <= #b.ids then N.Despues(0, paso) return end
	indice = b.porZona
	leyendo = nil
	local fin = b.listo
	Sv.Refrescar()
	if fin then pcall(fin) end
end

-- Lee los datos (una vez por sesión); `listo` al terminar. -> true si ya estaban.
function Sv.Indexar(listo)
	if indice then if listo then listo() end return true end
	if leyendo then return false end
	local D = datos()
	if not D or not (prendida(CAPA_E) or prendida(CAPA_P)) then return false end
	-- Solo los que tienen algo que ofrecer (ServiciosDatos los trae a todos): pocos.
	local ids = {}
	for id in (M.SERVICIOS or ""):gmatch("\n(%d+)\t") do ids[#ids + 1] = tonumber(id) end
	leyendo = { ids = ids, i = 1, porZona = {}, listo = listo, clase = CLASE[info().class or ""] }
	N.Despues(0, paso)
	return false
end

function Sv.Listo() return indice ~= nil end
function Sv.Olvidar() indice, leyendo = nil, nil end

---------------------------------------------------------------------------
-- Lo de una zona
---------------------------------------------------------------------------
local function nombreDe(e)
	local D = rawget(_G, "AlfaDatos")
	local n = D and D.Nombre and D.Nombre("pnj", e.id)
	if type(n) == "string" and n ~= "" and not secreto(n) then return n end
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

local function poner(Pins, capa, lista)
	if lista and #lista > 0 then
		Pins.Capa(capa, lista, { mundo = true, minimapa = false })
	else
		Pins.Limpiar(capa)
	end
end

function Sv.Refrescar()
	local Pins = N.Pines
	if not (login and Pins) then return end
	local zona = M.Descubrir and M.Descubrir.Zona()
	local e, p = prendida(CAPA_E), prendida(CAPA_P)
	if not ((e or p) and zona) then Pins.Limpiar(CAPA_E) Pins.Limpiar(CAPA_P) return end
	if not Sv.Indexar() and not indice then
		Pins.Limpiar(CAPA_E)
		Pins.Limpiar(CAPA_P)
		return
	end
	poner(Pins, CAPA_E, e and pines(Sv.Entrenadores(zona), iconoEntrenador, "npc", 2) or nil)
	poner(Pins, CAPA_P, p and pines(Sv.Provisiones(zona), iconoProvision, "place", 1) or nil)
end

local pendiente = false
local function pronto(espera)
	if pendiente then return end
	pendiente = true
	N.Despues(espera or 1, function()
		pendiente = false
		local ok, err = pcall(Sv.Refrescar)
		if not ok and geterrorhandler then geterrorhandler()(err) end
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
	if nombre == "Alfa_Datos" and login and (prendida(CAPA_E) or prendida(CAPA_P)) then pronto(2) end
end)
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(path)
		if path == "" or path == "mundo" or path == CAPA_E or path == CAPA_P then pronto(0) end
	end)
end
