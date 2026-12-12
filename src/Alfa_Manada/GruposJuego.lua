-- Alfa - La Jauría: ¿el buscador de grupos de Forever lista grupos por misión? (1.7.0, frente G:
-- G7 y la prueba de territorio T4). toxic3000 / La Jauría. GPL-3.0.
--
-- Una sonda de SOLO LECTURA, para /alfa confirmar. No busca nada ni abre nada: C_LFGList.Search,
-- CreateListing y las demás que escriben son restringidas (LFGListInfoDocumentation: HasRestrictions)
-- y Alfa no las llama. Solo mira lo que el juego ya trae:
--   * si existe C_LFGList y si el buscador de grupos está prendido (IsPremadeGroupFinderEnabled);
--   * si el juego deja armar un grupo para tus misiones (CanCreateQuestGroup). 1.7.2 (42): las de todo tu registro, y se
--     juntan de una sesión a otra (antes, cinco, y cada vez se borraban las de antes): si ninguna de TOPE_NINGUNA deja,
--     no hay grupos por misión que enseñar y la duda queda contestada sin que busques nada;
--   * cuando TÚ buscas en la ventana del juego (LFG_LIST_SEARCH_RESULTS_RECEIVED): cuántos grupos
--     salieron (GetSearchResults) y cuántos dicen su misión (questID de GetSearchResultInfo).
-- Lo anota en AlfaNucleoDB (N.Datos("manada").gruposJuego) para el reporte. La parte visible de
-- G7 («Grupos del juego para esta misión») solo entra si esto confirma que Forever lista grupos
-- por misión (docs/notas-1.7.0/grupos.md); hasta entonces, nada más.
--
--   Gj.Medir() -> datos       Gj.Datos() -> datos     Gj.Texto() -> { línea, ... }
--   Gj.Confirmado() -> bool   (vio al menos un grupo del juego con su misión)

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local Gj = {}
M.GruposJuego = Gj

local type, pairs, ipairs, tonumber, tostring, pcall, format = type, pairs, ipairs, tonumber, tostring, pcall, string.format
local min = math.min

Gj.TOPE_MISIONES = 40   -- cuántas respuestas se guardan (CanCreateQuestGroup)
Gj.TOPE_NINGUNA = 15    -- si ninguna de estas deja armar grupo, ya se sabe
Gj.TOPE_RESULTADOS = 50 -- de una búsqueda, cuántos grupos se leen

local function API() local C = rawget(_G, "C_LFGList") return type(C) == "table" and C or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function Gj.Datos()
	local d = N.Datos(ID)
	if type(d.gruposJuego) ~= "table" then d.gruposJuego = { busquedas = 0, resultados = 0, conMision = 0, misiones = {} } end
	local g = d.gruposJuego
	g.misiones = type(g.misiones) == "table" and g.misiones or {}
	return g
end

local function leer(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if not ok then return nil end
	return U.Leer(v)
end

-- -> a cuántas misiones se les preguntó, cuántas sí dejan armar grupo
function Gj.Preguntadas(g)
	local n, si = 0, 0
	for _, v in pairs(type(g.puedeCrear) == "table" and g.puedeCrear or {}) do
		n = n + 1
		if v then si = si + 1 end
	end
	return n, si
end

function Gj.Medir()
	local g = Gj.Datos()
	local C = API()
	g.api = C ~= nil
	g.version = N.version or g.version
	if not C then return g end
	g.activo = leer(C.IsPremadeGroupFinderEnabled)
	local p = type(g.puedeCrear) == "table" and g.puedeCrear or {}
	g.puedeCrear = p
	if type(C.CanCreateQuestGroup) == "function" then
		local n = Gj.Preguntadas(g)
		for q in pairs(M.Juntos and M.Juntos.Mias and M.Juntos.Mias() or {}) do -- (las de tu diario)
			local si = leer(C.CanCreateQuestGroup, q)
			q = tostring(q)
			if si ~= nil and (p[q] ~= nil or n < Gj.TOPE_MISIONES) then
				if p[q] == nil then n = n + 1 end
				p[q] = si and true or false
			end
		end
	end
	g.medido = U.Reloj()
	return g
end

-- Lo que trajo una búsqueda que hiciste tú en la ventana del juego.
function Gj.AlResultados()
	local C = API()
	if not (C and type(C.GetSearchResults) == "function") or enCombate() then return end
	local ok, total, lista = pcall(C.GetSearchResults)
	if not ok then return end
	total = U.Numero(total) or 0
	local g = Gj.Datos()
	g.busquedas = (g.busquedas or 0) + 1
	g.resultados = total
	local con = 0
	if type(lista) == "table" and type(C.GetSearchResultInfo) == "function" then
		for i = 1, min(#lista, Gj.TOPE_RESULTADOS) do
			local id = U.Numero(lista[i])
			local okI, info = false, nil
			if id then okI, info = pcall(C.GetSearchResultInfo, id) end
			if okI and type(info) == "table" and not U.Secreto(info) then
				local q = U.Numero(info.questID)
				if q and q > 0 then
					con = con + 1
					g.misiones[tostring(q)] = true
				end
			end
		end
	end
	g.conMision = (g.conMision or 0) + con
	g.ultima = U.Reloj()
	Gj.Medir()
end

function Gj.Confirmado()
	local g = Gj.Datos()
	return (tonumber(g.conMision) or 0) > 0
end

function Gj.Texto()
	local g = Gj.Medir()
	local out = {}
	if not g.api then
		out[1] = L["El buscador de grupos del juego no está en Forever (no hay C_LFGList)."]
		return out
	end
	out[#out + 1] = g.activo and L["El buscador de grupos del juego está prendido."] or L["El buscador de grupos del juego existe, pero está apagado."]
	local n, si = Gj.Preguntadas(g)
	if n > 0 then out[#out + 1] = format(L["Deja armar un grupo para %d de %d misiones de tu registro."], si, n) end
	if (g.busquedas or 0) == 0 then
		out[#out + 1] = L["Aún no buscas grupos en la ventana del juego: busca una vez y vuelve a escribir esto."]
	else
		out[#out + 1] = format(L["Viste %d búsquedas: la última trajo %d grupos; %d grupos decían su misión."], g.busquedas, g.resultados or 0, g.conMision or 0)
	end
	return out
end

function Gj.Imprimir()
	for _, l in ipairs(Gj.Texto()) do U.Decir(l) end
end

-- El evento solo si el juego lo trae (registrar uno que no existe da error).
if API() then
	local f = CreateFrame("Frame")
	if pcall(f.RegisterEvent, f, "LFG_LIST_SEARCH_RESULTS_RECEIVED") then
		f:SetScript("OnEvent", function() N.Intentar("manada.gruposJuego", Gj.AlResultados) end)
	end
	Gj.marco = f
end

if N.Confirmar then
	N.Confirmar("manada", {
		{ id = "gruposJuego", area = L["La Jauría"], titulo = L["El buscador de grupos de Forever"],
			texto = L["Busca grupos de misiones en el buscador de grupos del juego y pulsa este punto en /alfa confirmar.\nFunciona si: dice cuántos grupos viste y cuántos decían su misión."],
			abrir = function() Gj.Imprimir() end },
	})
end

-- 1.7.1 (P2, T4): en lo que falta probar de esta versión. Decide si G7 entra.
if N.PorProbar then
	N.PorProbar({ id = "manada.gruposJuego", modulo = "manada", orden = 30, minutos = 1, titulo = L["El buscador de grupos del juego"],
		paso = L["Abre el buscador de grupos del juego y busca grupos de misiones una vez."],
		hecho = function()
			local g = Gj.Medir()
			if not g.api then return "no", L["Forever no trae buscador de grupos."] end
			if (g.conMision or 0) > 0 then return "si", format(L["Viste %d grupos que decían su misión."], g.conMision) end
			if (g.busquedas or 0) > 0 and (g.resultados or 0) > 0 then
				return "no", format(L["Salieron %d grupos y ninguno decía su misión."], g.resultados)
			end
			if g.activo == false then return "no", L["El juego lo trae apagado."] end
			local n, si = Gj.Preguntadas(g)
			if si == 0 and n >= Gj.TOPE_NINGUNA then return "no", format(L["El juego no deja armar grupo para ninguna de %d misiones tuyas."], n) end
			return "falta", (g.busquedas or 0) > 0 and L["buscaste y no salió ningún grupo; prueba otra categoría"]
				or (si == 0 and n > 0 and format(L["%d de %d misiones tuyas, y ninguna deja armar grupo"], n, Gj.TOPE_NINGUNA)) or nil
		end })
end
