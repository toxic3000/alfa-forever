-- Alfa - Rutas: «Caíste 2 veces en este paso» (1.8.5, frente «recuadro»). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 13/12: 24 muertes en un día, casi todas en los mismos pasos de una guía: lo que pide la misión era más de lo
-- que podía solo. Alfa ya cuenta dónde caes (Alfa_Mundo/Rastro.lua, «Aquí caíste 3 veces»: el lugar); aquí se cuenta
-- EN QUÉ PASO. Cuando caes 2 veces en el mismo paso de tu guía, la línea de sugerencia del recuadro (Lineas.lua) te
-- deja dos salidas con un clic, y nada se hace solo:
--   «Pedir grupo»   deja escrito el mensaje en tu caja del chat (AlfaRuta.PedirGrupo → N.PedirGrupo, tú das Intro);
--   «Saltarla»      omite la misión de ese paso, con su «Deshacer» (Rs.OmitirMision), o el paso si no pide misión.
-- Ya en grupo no ofrece pedir uno. Dentro de una mazmorra no cuenta (ahí manda su propio plan, Mazmorras/Intentos.lua).
--
--   Mu.Cuenta(guia, paso) -> cuántas veces caíste en ese paso (los últimos Mu.DIAS días)
--   Mu.Anotar() -> n | nil      lo llama PLAYER_DEAD (y el banco)
--   Mu.Olvidar()                (el banco)
-- Lo guardado, chico y por personaje: M.Personaje().muertesPaso = { ["guia:paso"] = { n, t } } (hasta Mu.TOPE_CLAVES).

local ADDON, M = ...
local L, N = M.L, M.N

local Mu = {}
M.Muertes = Mu

local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall
local format = string.format

Mu.VECES = 2          -- caídas en el mismo paso para ofrecer salida
Mu.DIAS = 3           -- cuánto dura la cuenta de un paso
Mu.TOPE_CLAVES = 24   -- pasos que se recuerdan, como mucho
Mu.ESPERA = 10        -- segundos entre una caída y otra para que cuenten dos (un solo PLAYER_DEAD, a veces dos)

local ultima = -1e9
local function reloj() return time and time() or 0 end
local function Gu() return M.Guia end

local function datos()
	local p = M.Personaje()
	if type(p.muertesPaso) ~= "table" then p.muertesPaso = {} end
	return p.muertesPaso
end

local function podar(t)
	local hoy, vivas, cuantas = reloj(), {}, 0
	for k, v in pairs(t) do
		if type(v) == "table" and hoy - (tonumber(v.t) or 0) <= Mu.DIAS * 86400 then vivas[#vivas + 1] = k else t[k] = nil end
	end
	if #vivas > Mu.TOPE_CLAVES then
		table.sort(vivas, function(a, b) return (t[a].t or 0) < (t[b].t or 0) end)
		for i = 1, #vivas - Mu.TOPE_CLAVES do t[vivas[i]] = nil end
	end
end

function Mu.Cuenta(guia, paso)
	local v = datos()[tostring(guia) .. ":" .. tostring(paso)]
	if type(v) ~= "table" or reloj() - (tonumber(v.t) or 0) > Mu.DIAS * 86400 then return 0 end
	return tonumber(v.n) or 0
end

local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and N.Leer(si) == true
end

local function enGrupo()
	local f = rawget(_G, "IsInGroup")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and N.Leer(si) == true
end

-- La misión de ese paso que sigue abierta (la que se pide grupo o se salta). -> qid, título | nil
local function misionDe(v)
	for _, o in ipairs(type(v) == "table" and v.objetivos or {}) do
		if type(o) == "table" and tonumber(o.mision) and (o.estado == "abierta" or o.estado == "pendiente") then
			local q = tonumber(o.mision)
			return q, M.TituloMision(q)
		end
	end
	return nil
end

local function linea(g, i, n)
	local _, v = Gu().PasoVivo()
	local q, titulo = misionDe(v)
	local Rs = M.Rastreador
	local d = { alta = true, tono = "aviso", icono = "ic-aviso", clave = format("muertes:%s:%d", tostring(g.id), i),
		titulo = M.Plural(n, L["Caíste %d vez en este paso"], L["Caíste %d veces en este paso"]) }
	if q and not enGrupo() and AlfaRuta and AlfaRuta.PedirGrupo then
		d.uno = { L["Pedir grupo"], function() AlfaRuta.PedirGrupo(q) end }
	end
	local salto = { q and L["Saltarla"] or L["Saltar el paso"], function()
		if q and Rs and Rs.OmitirMision then Rs.OmitirMision(q, titulo)
		else
			local paso = Gu().Omitir(i)
			if type(paso) == "number" and Rs and Rs.OfrecerDeshacer then Rs.OfrecerDeshacer(g.id, paso) end
		end
		if M.Lineas then M.Lineas.Quitar(d.clave) end
	end }
	if d.uno then d.dos = salto else d.uno = salto end
	return d
end

function Mu.Anotar()
	local G = Gu()
	if not (G and G.Actual and G.PasoVivo) or enInstancia() then return nil end
	local g = G.Actual()
	local i = G.PasoVivo()
	if not (type(g) == "table" and g.id and type(i) == "number") then return nil end
	local ahora = GetTime and GetTime() or 0
	if ahora - ultima < Mu.ESPERA then return nil end
	ultima = ahora
	local t = datos()
	podar(t)
	local clave = tostring(g.id) .. ":" .. i
	local x = t[clave]
	if type(x) ~= "table" or reloj() - (tonumber(x.t) or 0) > Mu.DIAS * 86400 then x = { n = 0 } end
	x.n, x.t = (tonumber(x.n) or 0) + 1, reloj()
	t[clave] = x
	if x.n >= Mu.VECES and M.Lineas then
		M.Lineas.Poner("muertes", linea(g, i, x.n), function()
			local g2 = G.Actual()
			return type(g2) == "table" and g2.id == g.id and G.PasoVivo() == i
		end)
	end
	return x.n
end

function Mu.Olvidar()
	ultima = -1e9
	local p = M.Personaje()
	p.muertesPaso = nil
	if M.Lineas then M.Lineas.Quitar("muertes") end
end

N.Evento("PLAYER_DEAD", function()
	-- (se espera un poco: el paso vivo es el de antes de caer, y nada pesado en el mismo cuadro de la caída)
	N.Despues(1, function() N.Intentar("rutas.muertes", Mu.Anotar) end)
end)
