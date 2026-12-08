-- Alfa - Rutas: entregar lo listo (toxic3000 / La Jauría). GPL-3.0.
-- 1.2.8; 1.5.9: la ruta es la de «¿Qué quieres hacer?» (Hacer.lua) con solo lo listo.
--
--   Vuelta.Listas(sinCargar) -> { { qid, titulo, p }, ... } | nil, motivo
--       tus misiones listas para entregar, con el lugar donde se entregan
--       ({ map, x, y, f, z, kind, id, name }, coordenadas 0-100; nil si no se sabe).
--       sinCargar: si los datos no están cargados, no los carga (1.3.2, Ligero.lua).
--       1.5.9: las de Forever que Alfa no conoce, donde las marca el juego (Lg.DelJuego).
--   Vuelta.Paradas(lista) -> { { clave, p, nombre, misiones = { qid... } } }
--       las mismas, juntas por PNJ (dos misiones del mismo PNJ: una parada)
--   Vuelta.Ordenar(desde, paradas) -> paradas en orden (el vecino más cercano)
--   Vuelta.Empezar() -> ok, por qué   arma la ruta con solo lo listo (Hacer.Entregar)
--   Vuelta.Cancelar()                la deja (la flecha vuelve a tu guía)
--   Vuelta.Estado() -> { i, total, titulo } | nil   la ruta en marcha (Hacer.Ruta)
--   Vuelta.Aviso() -> la tarjeta del rastreador (en marcha, u ofrecerla con 2 o más listas) | nil
--
-- 1.5.9 (pedido de Toxic): solo las listas, siempre; con una basta; y nunca se esconde. Nada se
-- suma a medio camino: antes, la vuelta metía sola la que terminabas.

local ADDON, M = ...
local L, N = M.L, M.N
local I = M.Indice
local Vt = {}
M.Vuelta = Vt

N.Fabrica(M.ID, { vueltaEntregar = true })

local type, ipairs, pcall, tostring = type, ipairs, pcall, tostring
local sqrt, format = math.sqrt, string.format

local OTRO = 1e6 -- yardas: otro continente (o sin medida) va después de todo lo de aquí
-- Desde cuántas la ofrece Alfa por su cuenta en el rastreador (si la pides tú, con una basta).
Vt.MIN = 2

local function CX() return M.BD end
local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end

local despues = 0 -- «Después»: no se ofrece otra vez hasta tener más listas que estas

local function encendida() return N.Ajuste(M.ID .. ".vueltaEntregar") ~= false end

---------------------------------------------------------------------------
-- Las listas y sus paradas
---------------------------------------------------------------------------

function Vt.Listas(sinCargar)
	if enCombate() then return nil, "combat" end
	local C, Cp = CX(), CP()
	if not (C and Cp and Cp.MisionesDelDiario) then return nil, "missing" end
	if sinCargar then
		-- 1.3.2: sin el Codex, la base de misiones dice a quién se entrega
		-- (Ligero.lua); sin ninguna de las dos, no se sabe.
		if not (C.Listo and C.Listo()) then
			local Lg = M.Ligero
			if not (Lg and Lg.Listo()) then return nil, "missing" end
			local desde = M.Aqui()
			local out = {}
			for _, qid in ipairs(Cp.MisionesDelDiario() or {}) do
				if Cp.ListaParaEntregar(qid) then
					out[#out + 1] = { qid = qid, titulo = M.TituloMision(qid), p = Lg.Entrega(qid, desde) }
				end
			end
			return out
		end
	else
		local ok, motivo = I.CodexListo()
		if not ok then return nil, motivo end
	end
	local desde = M.Aqui()
	local p = I.Jugador()
	local out = {}
	for _, qid in ipairs(Cp.MisionesDelDiario() or {}) do
		if Cp.ListaParaEntregar(qid) then
			local q = C.Mision and C.Mision(qid)
			local ok, fin = false, nil
			if q and I.FinDe then ok, fin = pcall(I.FinDe, q["end"], desde, p) end
			local punto = ok and fin or nil
			-- 1.5.9: sin ficha (las de Forever), donde la marca el juego
			if not punto and M.Ligero then punto = M.Ligero.DelJuego(qid, not sinCargar) end
			out[#out + 1] = { qid = qid, titulo = M.TituloMision(qid), p = punto }
		end
	end
	return out
end

local function claveDe(p)
	if p.id then return tostring(p.kind or "npc") .. ":" .. tostring(p.id) end
	return format("%s:%.1f:%.1f", tostring(p.map), M.num(p.x, 0), M.num(p.y, 0))
end

function Vt.Paradas(lista)
	local out, de = {}, {}
	for _, it in ipairs(lista or {}) do
		local p = it.p
		if p and p.map and p.x and p.y then
			local k = claveDe(p)
			local pa = de[k]
			if not pa then
				pa = { clave = k, p = p, nombre = p.name, misiones = {}, titulos = {} }
				de[k] = pa
				out[#out + 1] = pa
			end
			pa.misiones[#pa.misiones + 1] = it.qid
			pa.titulos[#pa.titulos + 1] = it.titulo or M.TituloMision(it.qid)
		end
	end
	return out
end

local function mundo(p)
	local Cp = CP()
	if not (p and p.map and p.x and p.y and Cp and Cp.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cp.MapaAMundo, p.map, p.x, p.y, p.f)
	if ok and c and type(wx) == "number" and type(wy) == "number" then return c, wx, wy end
	return nil
end

local function distancia(a, b)
	if a.c ~= nil and a.c == b.c then
		local dx, dy = a.wx - b.wx, a.wy - b.wy
		return sqrt(dx * dx + dy * dy)
	end
	return OTRO + I.Viaje(a.p, b.p)
end

function Vt.Ordenar(desde, paradas)
	local quedan = {}
	for _, pa in ipairs(paradas or {}) do
		pa.c, pa.wx, pa.wy = mundo(pa.p)
		quedan[#quedan + 1] = pa
	end
	local aqui
	if desde then
		local c, wx, wy = mundo(desde)
		aqui = { p = desde, c = c, wx = wx, wy = wy }
	end
	local out = {}
	while #quedan > 0 do
		local mejor, md = 1, nil
		if aqui then
			for k, pa in ipairs(quedan) do
				local d = distancia(aqui, pa)
				if not md or d < md then mejor, md = k, d end
			end
		end
		local pa = table.remove(quedan, mejor)
		out[#out + 1] = pa
		aqui = pa
	end
	return out
end

---------------------------------------------------------------------------
-- La ruta (Hacer.lua)
---------------------------------------------------------------------------

function Vt.Empezar() return M.Hacer.Entregar() end
function Vt.Cancelar(callado) return M.Hacer.Terminar(callado) end
function Vt.Estado() return M.Hacer and M.Hacer.Ruta() or nil end

-- La manera de entregar de todos los botones: solo lo listo, por el camino más corto.
function M.EntregarListas()
	local ok, por = M.Hacer.Entregar()
	if not ok and por then M.Aviso(L["Entregar lo listo"], por, { icono = "ic-info", tono = "info" }) end
	return ok, por
end

-- (la vuelta de antes de la 1.5.9 que quedó a medias; ahí mismo guarda Guias.lua un texto)
N.AlConectar(function()
	local d = M.Personaje()
	if type(d.vuelta) == "table" then d.vuelta = nil end
end)

---------------------------------------------------------------------------
-- En el rastreador
---------------------------------------------------------------------------

local function repintar()
	M.Avisar("VUELTA")
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
end
Vt.Repintar = repintar

function Vt.Aviso()
	local r = Vt.Estado()
	if r then
		return { tono = "exito", icono = "ic-ruta", titulo = format(L["Parada %d de %d"], r.i, r.total),
			uno = { L["Saltar"], function() M.Hacer.Saltar() end },
			dos = { L["Terminar"], function() M.Hacer.Terminar() end } }
	end
	if not encendida() then return nil end
	local n = M.Cerrar and M.Cerrar.ListasAhora() or 0
	if n < Vt.MIN then
		despues = 0
		return nil
	end
	if n <= despues then return nil end
	return { tono = "info", icono = "ic-misiones",
		titulo = format(L["Tienes %d misiones listas"], n),
		texto = L["Te llevo a entregarlas por el camino más corto."],
		uno = { L["Entregar lo listo"], function() M.EntregarListas() end },
		dos = { L["Ahora no"], function() despues = n repintar() end } }
end

-- Para el banco.
function Vt.Reiniciar()
	despues = 0
	if M.Hacer then M.Hacer.Terminar(true) end
end
