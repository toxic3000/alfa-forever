-- Alfa - Builds: «Lo que tu mascota puede aprender» (1.5.7, equipo oficios, C1).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- En el Clásico el cazador sube las habilidades de su mascota domando bestias que
-- ya las saben (la tiene un rato contigo y aprendes ese rango), y nada en el juego
-- dice cuál. Con los datos de Alfa (equipo de datos: AlfaDatos.Bestia,
-- BestiasQueEnsenan, HabilidadMascota, HabilidadesMascota; de las bases clásicas,
-- solo números) y lo que ya sabe tu mascota (C_SpellBook.IsSpellKnown del libro de
-- la mascota, anotado por personaje), cada habilidad con el rango más alto que ya
-- puedes domar (bestias de tu nivel o menos), la bestia más cercana que lo sabe, su
-- zona y su nivel, con «Llévame».
-- Sale en Hoy (la tarjeta del cazador, Inicio/Clase.lua) y en Talentos (un bloque).
-- Solo para cazadores; nunca carga los datos en Hoy (solo si ya están) ni en combate.
--
--   Dm.Sugerencias(n, cargar) -> { { hechizo, grupo, rango, nombre, npc, bestia, nivelMin, nivelMax, mapa, x, y, zona }, ... }
--   Dm.Sabe(hechizo) -> bool         Dm.Anotar()  (lo que sabe tu mascota ahora)
--   Dm.Ir(s) -> ok                   la flecha a esa bestia
--   Dm.LoQueEnsena(npc) -> { { hechizo, nombre, rango }, ... }   (para una ficha de la bestia)
--   AlfaBuilds.DomarSugerencias(n), AlfaBuilds.DomarIr(s), AlfaBuilds.LoQueEnsena(npc)

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pairs, tonumber, pcall, rawget, format, min, max = type, ipairs, pairs, tonumber, pcall, rawget, string.format, math.min, math.max

local Dm = {}
M.Domar = Dm

Dm.CACHE = 60 -- segundos que vale lo calculado (Hoy repinta cada segundo)
Dm.MAX = 4

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function esCazador()
	local _, c = llamar(UnitClass, "player")
	return N.Leer(c) == "HUNTER"
end
local function nivel() return N.LeerNumero(UnitLevel and UnitLevel("player")) or 1 end

local function datos(cargar)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.HabilidadesMascota) ~= "function" or type(AD.BestiasQueEnsenan) ~= "function" then return nil end
	if AD.Listo and AD.Listo() then return AD end
	if cargar and not enCombate() and AD.Cargar and llamar(AD.Cargar) then return AD end
	return nil
end
Dm.Datos = datos

---------------------------------------------------------------------------
-- Lo que ya sabes
---------------------------------------------------------------------------
local function sabidas()
	local d = N.DatosPersonaje(M.ID)
	if type(d.domar) ~= "table" then d.domar = {} end
	return d.domar
end

local function mascotaSabe(h)
	local SB = rawget(_G, "C_SpellBook")
	if type(SB) == "table" and type(SB.IsSpellKnown) == "function" then
		local ok, v = pcall(SB.IsSpellKnown, h, 1) -- (1 = el libro de la mascota, Enum.SpellBookSpellBank.Pet)
		if ok and N.Leer(v) == true then return true end
	end
	local f = rawget(_G, "IsSpellKnown")
	if type(f) == "function" then
		local ok, v = pcall(f, h, true)
		if ok and N.Leer(v) == true then return true end
	end
	return false
end

function Dm.Sabe(h)
	h = tonumber(h)
	if not h then return false end
	if sabidas()[h] then return true end
	return false
end

-- Lo que sabe tu mascota ahora queda anotado (lo aprendiste tú también al domarla o
-- se lo enseñaste). Fuera de combate y con una mascota.
function Dm.Anotar()
	if enCombate() or not esCazador() then return 0 end
	if not (UnitExists and N.Leer(UnitExists("pet")) == true) then return 0 end
	local AD = datos(false)
	if not AD then return 0 end
	local s, n = sabidas(), 0
	for _, h in ipairs(llamar(AD.HabilidadesMascota) or {}) do
		if not s[h] and mascotaSabe(h) then s[h] = true n = n + 1 end
	end
	if n > 0 then Dm.Olvidar() end
	return n
end

---------------------------------------------------------------------------
-- Lo que puedes aprender
---------------------------------------------------------------------------
local cache = { t = -1e9 }
function Dm.Olvidar() cache = { t = -1e9 } end

local function nombreHechizo(AD, h)
	local n = type(AD.Nombre) == "function" and llamar(AD.Nombre, "hechizo", h) or nil
	if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	return format(L["Habilidad %d"], h)
end
local function nombrePnj(AD, npc)
	local n = type(AD.Nombre) == "function" and llamar(AD.Nombre, "pnj", npc) or nil
	if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	if type(AD.PedirNombre) == "function" then llamar(AD.PedirNombre, "pnj", npc) end
	return nil
end
local function nombreMapa(map)
	local C = rawget(_G, "C_Map")
	local d = map and C and C.GetMapInfo and llamar(C.GetMapInfo, map) or nil
	return type(d) == "table" and type(d.name) == "string" and d.name or nil
end

-- De las bestias que saben un rango, las que puedes domar (su nivel más bajo ≤ el tuyo).
local function domables(AD, h, nv)
	local out = {}
	for _, npc in ipairs(llamar(AD.BestiasQueEnsenan, h) or {}) do
		local info = type(AD.Info) == "function" and llamar(AD.Info, npc) or nil
		local lmin = type(info) == "table" and tonumber(info.nivelMin) or nil
		if lmin and lmin > 0 and lmin <= nv then out[#out + 1] = npc end
	end
	return out
end

function Dm.Sugerencias(n, cargar)
	n = n or Dm.MAX
	if not esCazador() then return {} end
	local t = GetTime and GetTime() or 0
	if cache.lista and t - cache.t < Dm.CACHE and (cache.n or 0) >= n then
		local out = {}
		for i = 1, min(n, #cache.lista) do out[i] = cache.lista[i] end
		return out
	end
	local AD = datos(cargar)
	if not AD or enCombate() then return {} end
	local nv = nivel()
	local s = sabidas()
	-- Las habilidades por grupo (los rangos de una misma), con el rango más alto que sabes.
	local grupos, orden = {}, {}
	for _, h in ipairs(llamar(AD.HabilidadesMascota) or {}) do
		local x = type(AD.HabilidadMascota) == "function" and llamar(AD.HabilidadMascota, h) or nil
		if type(x) == "table" and tonumber(x.grupo) then
			local g = grupos[x.grupo]
			if not g then g = { rangos = {}, sabe = 0 } grupos[x.grupo] = g orden[#orden + 1] = x.grupo end
			g.rangos[#g.rangos + 1] = { hechizo = h, rango = tonumber(x.rango) or 1 }
			if s[h] then g.sabe = max(g.sabe, tonumber(x.rango) or 1) end
		end
	end
	local lista = {}
	for _, gid in ipairs(orden) do
		local g = grupos[gid]
		table.sort(g.rangos, function(a, b) return a.rango > b.rango end)
		for _, r in ipairs(g.rangos) do
			if r.rango <= g.sabe then break end
			local bestias = domables(AD, r.hechizo, nv)
			if #bestias > 0 then
				local c = type(AD.MasCercano) == "function" and select(2, pcall(AD.MasCercano, bestias, { viaje = false })) or nil
				local npc = type(c) == "table" and c.ref or bestias[1]
				local info = llamar(AD.Info, npc) or {}
				local x = { hechizo = r.hechizo, grupo = gid, rango = r.rango, nombre = nombreHechizo(AD, gid),
					npc = npc, nivelMin = info.nivelMin, nivelMax = info.nivelMax, yardas = type(c) == "table" and c.yardas or nil }
				if type(c) == "table" and c.map then
					x.mapa, x.x, x.y = c.map, c.x, c.y
				elseif type(AD.Lugares) == "function" then
					local l = llamar(AD.Lugares, npc)
					local p = type(l) == "table" and l[1]
					if p then x.mapa, x.x, x.y = p.map, p.x, p.y end
				end
				x.zona = nombreMapa(x.mapa)
				x.bestia = nombrePnj(AD, npc)
				lista[#lista + 1] = x
				break
			end
		end
	end
	-- Primero lo de tu nivel (las bestias más altas: los rangos nuevos), luego lo más cerca.
	table.sort(lista, function(a, b)
		local la, lb = a.nivelMin or 0, b.nivelMin or 0
		if la ~= lb then return la > lb end
		local ya, yb = a.yardas or 1e9, b.yardas or 1e9
		if ya ~= yb then return ya < yb end
		return a.hechizo < b.hechizo
	end)
	cache = { t = t, lista = lista, n = n }
	local out = {}
	for i = 1, min(n, #lista) do out[i] = lista[i] end
	return out
end

-- «Mordisco 3 · Lobo de Bosque del Ocaso (nivel 22-23) en Bosque del Ocaso»
function Dm.Texto(s)
	local quien = s.bestia or L["una bestia"]
	local niveles = s.nivelMin and (s.nivelMax and s.nivelMax > s.nivelMin and format("%d-%d", s.nivelMin, s.nivelMax) or tostring(s.nivelMin)) or nil
	if s.zona and niveles then return format(L["La sabe %s (nivel %s) en %s: dómala y aprendes ese rango."], quien, niveles, s.zona) end
	if niveles then return format(L["La sabe %s (nivel %s): dómala y aprendes ese rango."], quien, niveles) end
	return format(L["La sabe %s: dómala y aprendes ese rango."], quien)
end
function Dm.Titulo(s) return format(L["%s (rango %d)"], s.nombre, s.rango) end

function Dm.Ir(s)
	if type(s) ~= "table" or not (s.mapa and s.x and s.y) then return false end
	local V = N.Viaje
	if not (type(V) == "table" and type(V.Destino) == "function") then return false end
	local dest = llamar(V.Destino, s.mapa, s.x, s.y, s.bestia or Dm.Titulo(s))
	if not dest then return false end
	if type(V.Empezar) == "function" then llamar(V.Empezar, dest, s.bestia or Dm.Titulo(s), L["Tu mascota"]) end
	return true
end

-- Lo que enseña una bestia al domarla (para su ficha). -> { { hechizo, nombre, rango }, ... }
function Dm.LoQueEnsena(npc)
	local AD = rawget(_G, "AlfaDatos")
	local b = type(AD) == "table" and type(AD.Bestia) == "function" and llamar(AD.Bestia, npc) or nil
	if type(b) ~= "table" then return {} end
	local out = {}
	for _, h in ipairs(b.habilidades or {}) do
		local x = type(AD.HabilidadMascota) == "function" and llamar(AD.HabilidadMascota, h) or nil
		out[#out + 1] = { hechizo = h, nombre = nombreHechizo(AD, type(x) == "table" and x.grupo or h), rango = type(x) == "table" and x.rango or nil }
	end
	return out
end

-- Al cambiar de mascota o al aprender algo, se anota (una vez, tras la ráfaga).
local function pronto() if esCazador() and N.Una then N.Una("builds.domar", 2, Dm.Anotar) end end
N.Evento("UNIT_PET", function(u) if u == "player" then pronto() end end)
N.Evento("PET_BAR_UPDATE", pronto)
N.Evento("PLAYER_LEVEL_UP", Dm.Olvidar)

if N.Confirmar then
	N.Confirmar("builds", {
		{ id = "domar", area = L["Talentos"], titulo = L["Lo que tu mascota puede aprender"],
			texto = L["1. Con tu cazador y tu mascota a la vista, abre Talentos.\n2. Mira «Lo que tu mascota puede aprender» y toca «Llévame» en una.\nFunciona si: no te ofrece lo que tu mascota ya sabe y la flecha te lleva a esa bestia."] },
	})
end

AlfaBuilds = type(rawget(_G, "AlfaBuilds")) == "table" and rawget(_G, "AlfaBuilds") or {}
AlfaBuilds.DomarSugerencias = function(n, cargar) return Dm.Sugerencias(n, cargar) end
AlfaBuilds.DomarIr = function(s) return Dm.Ir(s) end
AlfaBuilds.DomarTexto = function(s) return Dm.Texto(s), Dm.Titulo(s) end
AlfaBuilds.LoQueEnsena = function(npc) return Dm.LoQueEnsena(npc) end
