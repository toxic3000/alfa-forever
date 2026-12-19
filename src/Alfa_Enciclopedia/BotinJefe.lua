-- Alfa - Enciclopedia: el botín de una banda o mazmorra, jefe por jefe (1.7.9). toxic3000 / La Jauría. GPL-3.0.
--
-- El filtro «Jefe» de los objetos (sale al elegir una banda o mazmorra en «Zona»). Junta, sin repetir:
--   1. lo que suelta su PNJ (AlfaDatos.SueltaConLoVisto: las bases y lo que viste)   2. su cofre, si lo suyo
--   sale de uno   3. lo que cayó en tus bandas (AlfaMazmorras.BotinJefeVisto: sin %, «visto en 2 de 3 veces»)
-- Nada se carga al entrar al juego: se arma al elegir el jefe, con lo que la ventana ya cargó.
--
-- Un jefe es su número de encuentro; "p<npc>" si los datos no traen su encuentro; -mapa: lo que cayó ahí sin
-- saber de qué jefe.
--   Jb.Opciones(ref) -> las del desplegable ({} si no es una instancia)
--   Jb.Objetos(ref, jefe) -> { [id] = { id, pct, npc, enc, de, mision, visto = { n, k } | nil, orden } }
--   Jb.Extra(ref) -> lo mismo, solo lo que no sale de un PNJ (cofres y lo visto), de toda la banda
--   Jb.Linea(o) -> «Lo suelta X · visto en 2 de 3 veces»      Jb.Olvidar()      Jb.Ultima() -> "m409"

local _, M = ...
local N, L = M.N, M.L
local Jb = {}
M.BotinJefe = Jb

local type, tonumber, ipairs, pairs, rawget, format = type, tonumber, ipairs, pairs, rawget, string.format

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
local function Mz(nombre, ...)
	local Maz = rawget(_G, "AlfaMazmorras")
	local f = type(Maz) == "table" and Maz[nombre]
	if type(f) ~= "function" then return nil end
	local ok, a, b = N.Intentar("enciclopedia.jefes", f, ...)
	if ok then return a, b end
end

-- Los jefes que no dejan cuerpo: encuentro -> su cofre (la lista, en Alfa_Mazmorras/BotinJefe.lua).
local function cofres()
	local Maz = rawget(_G, "AlfaMazmorras")
	return type(Maz) == "table" and Maz.COFRE_JEFE or {}
end

-- La banda de un cofre de esos -> mapa | nil
function Jb.DeCofre(obj)
	for enc, o in pairs(cofres()) do
		local D = AD()
		if o == obj and D and D.MazmorraDeEncuentro then return (D.MazmorraDeEncuentro(enc)) end
	end
end

local function mapaDe(ref) return type(ref) == "string" and tonumber(ref:match("^m(%d+)$")) or nil end
Jb.Mapa = mapaDe
-- Su nombre: el que da el juego; mientras llega, «Jefe 3».
local function nombreDe(npc, respaldo)
	local s = npc and (M.NombreSiSe("npc", npc) or (M.Nombre("npc", npc) and M.NombreSiSe("npc", npc)))
	return s or respaldo
end
local function claveDe(j) return j.encuentro or (j.npc and "p" .. j.npc) or nil end

function Jb.Opciones(ref)
	local mapa = mapaDe(ref)
	if not mapa then return {} end
	local out = { { valor = false, texto = L["Todos los jefes"] } }
	local jefes, sinSaber = Mz("Jefes", mapa)
	for _, j in ipairs(jefes or {}) do
		local v = claveDe(j)
		if v then out[#out + 1] = { valor = v, texto = nombreDe(j.npc, j.nombre) } end
	end
	if sinSaber then out[#out + 1] = { valor = -mapa, texto = L["Sin saber de qué jefe"] } end
	return out
end

local function poner(t, o)
	local x = t[o.id]
	if not x then t[o.id] = o return end
	-- (con % gana a lo visto; entre dos con %, el más alto)
	if o.pct > x.pct then
		x.pct, x.npc, x.enc, x.mision, x.cuantos = o.pct, o.npc, o.enc, o.mision, o.cuantos
		x.visto, x.orden = nil, nil
	end
end

local function delCofre(t, j)
	local D = AD()
	local cofre = j.encuentro and cofres()[j.encuentro]
	local l = cofre and D and D.LoQueDa and D.ObjetosListos and D.ObjetosListos() and D.LoQueDa(cofre) or {}
	for i = 1, #l, 2 do
		if tonumber(l[i + 1]) and l[i + 1] > 0 then
			poner(t, { id = l[i], pct = l[i + 1], enc = j.encuentro, npc = j.npc, jefe = j.nombre, n = 1, de = 1, conviene = l[i + 1] })
		end
	end
end
local function deLoVisto(t, mapa, enc, nombre, npc)
	local v = enc and Mz("BotinJefeVisto", mapa, enc)
	for _, o in ipairs(v and v.objetos or {}) do
		local k = math.max(v.k, o.n)
		poner(t, { id = o.id, pct = 0, enc = enc, jefe = nombre, n = 1, de = 1, conviene = 0,
			npc = npc, visto = { n = o.n, k = k, u = o.u }, orden = k > 0 and o.n / k / 100 or 0 })
	end
end

local hechos = {} -- "m409:672" -> objetos
function Jb.Olvidar() hechos = {} end

function Jb.Objetos(ref, jefe)
	local mapa = mapaDe(ref)
	if not (mapa and jefe) then return {} end
	local clave = ref .. ":" .. jefe
	if hechos[clave] then return hechos[clave] end
	local t, D = {}, AD()
	if jefe == -mapa then
		deLoVisto(t, mapa, jefe)
	else
		for _, j in ipairs(Mz("Jefes", mapa) or {}) do
			if claveDe(j) == jefe then
				local s = j.npc and D and D.SueltaConLoVisto and D.SueltaConLoVisto(j.npc)
				for _, o in ipairs(s and s.objetos or {}) do
					local pct = D.PctBotin(o)
					if pct > 0 then
						poner(t, { id = o.id, pct = pct, npc = j.npc, enc = j.encuentro, jefe = j.nombre, n = 1, de = 1, mision = o.mision,
							conviene = pct, cuantos = ((tonumber(o.min) or 1) + (tonumber(o.max) or 1)) / 2 })
					end
				end
				delCofre(t, j)
				deLoVisto(t, mapa, j.encuentro, j.nombre, j.npc)
			end
		end
	end
	if D and D.BotinListo and D.BotinListo() and D.ObjetosListos and D.ObjetosListos() then hechos[clave] = t end
	return t
end

function Jb.Extra(ref)
	local mapa, t = mapaDe(ref), {}
	if not mapa then return t end
	local jefes, sinSaber = Mz("Jefes", mapa)
	for _, j in ipairs(jefes or {}) do
		delCofre(t, j)
		deLoVisto(t, mapa, j.encuentro, j.nombre, j.npc)
	end
	if sinSaber then deLoVisto(t, mapa, -mapa) end
	return t
end

function Jb.Linea(o)
	local quien = nombreDe(o.npc, o.jefe)
	local s = quien and format(L["Lo suelta %s"], quien) or L["Sin saber de qué jefe"]
	local v = o.visto
	if v and v.n > 0 then
		s = s .. M.SEP .. format(L["visto en %d de %d veces"], v.n, v.k)
		-- 1.8.8 (grupo, BJ1): y cuándo fue la última, si ya pasó un día o más (el mismo día no dice nada)
		local C = N.Cliente
		local ahora = C and C.Ahora and C.Ahora()
		local dias = (v.u and v.u > 0 and ahora) and math.floor((ahora - v.u) / 86400) or 0
		if dias >= 1 then s = s .. M.SEP .. format(dias == 1 and L["hace %d día"] or L["hace %d días"], dias) end
	end
	return s
end

-- La última banda o mazmorra que miraste (la primera vez, Núcleo de Magma).
function Jb.Ultima()
	local u = N.Datos(M.ID).ultimaBanda
	return mapaDe(u) and u or "m409"
end
function Jb.Recordar(ref) if mapaDe(ref) then N.Datos(M.ID).ultimaBanda = ref end end
-- La banda donde estás o la última que miraste.
function Jb.Ref()
	local f = rawget(_G, "IsInInstance")
	local ok, dentro, clase = N.Intentar("enciclopedia.jefes", f or function() end)
	if ok and not N.Secreto(dentro) and dentro and not N.Secreto(clase) and clase == "raid" then
		local r = M.BotinZona.Aqui()
		if mapaDe(r) then return r end
	end
	return Jb.Ultima()
end
