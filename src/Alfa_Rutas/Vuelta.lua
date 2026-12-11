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
--   Vuelta.Ordenar(desde, paradas) -> paradas en el orden que menos camina (Optimo.lua)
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

local type, ipairs, pairs, next, pcall, tostring, tonumber = type, ipairs, pairs, next, pcall, tostring, tonumber
local format = string.format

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

-- 1.7.0: el orden que menos camina (Optimo.lua); antes, siempre a la más cercana.
function Vt.Ordenar(desde, paradas)
	local l, out = {}, {}
	for i, pa in ipairs(paradas or {}) do l[i] = { tipo = "T", inP = pa.p, outP = pa.p, deps = {} } end
	for k, i in ipairs(M.Optimo.Ordenar(l, desde, I.Viaje)) do out[k] = paradas[i] end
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

-- 1.7.0 (R3): las entregas que una ruta dejó aparte por lejanas. Al acabarla (Hacer.lua) se recuerdan, y se ofrecen
-- aunque sea una sola: antes decía «¡Listo!» y esa se quedaba en tu registro sin que nadie la nombrara.
local function quedan() return M.Personaje().quedan end
function Vt.Quedan(lista) -- { [misión] = mapa } | nil
	M.Personaje().quedan = lista and next(lista) and lista or nil
end
local function laQueQueda()
	local l = quedan()
	if type(l) ~= "table" then return nil end
	local Cp = CP()
	for q, mapa in pairs(l) do
		if Cp and Cp.ListaParaEntregar(q) then return q, tonumber(mapa) end
		if Cp and not Cp.EnMision(q) then l[q] = nil end -- (ya la entregaste, o la dejaste)
	end
	if not next(l) then Vt.Quedan(nil) end
	return nil
end

-- La oferta de entregar lo listo (Rastreador.lua la pone abajo, en una línea). Con la ruta en marcha no hay tarjeta
-- (1.7.0): su parada va en la cabecera del recuadro, y Saltar y Terminar en su pie.
function Vt.Aviso()
	if Vt.Estado() or not encendida() then return nil end
	local n = M.Cerrar and M.Cerrar.ListasAhora() or 0
	local una, mapa
	if n < Vt.MIN then
		if n > 0 then una, mapa = laQueQueda() end
		if not una then
			if n == 0 then Vt.Quedan(nil) end
			despues = 0
			return nil
		end
	end
	if n <= despues then return nil end
	local titulo = format(L["Tienes %d misiones listas"], n)
	if una then
		local zona = M.Zona(mapa)
		titulo = format(L["%s está lista"], M.Citar(M.TituloMision(una))) .. (zona and format(L[", en %s"], zona) or "")
	end
	return { tono = "info", icono = "ic-misiones", titulo = titulo,
		texto = L["Te llevo a entregarlas por el camino más corto."],
		uno = { L["Entregar lo listo"], function() M.EntregarListas() end, L["Entregar"] },
		dos = { L["Ahora no"], function()
			despues = n
			if una then Vt.Quedan(nil) end
			repintar()
		end } }
end

-- Para el banco.
function Vt.Reiniciar()
	despues = 0
	if M.Hacer then M.Hacer.Terminar(true) end
end
