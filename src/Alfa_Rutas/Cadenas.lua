-- Alfa - Rutas: las cadenas de misiones (toxic3000 / La Jauría). GPL-3.0.
-- 1.2.7
--
--   Cadenas.Siguientes(qid) -> { qid, ... }   las misiones que abre hacerla
--       (las que la piden antes), para tu personaje y que aún no haces
--   Cadenas.Siguiente(qid) -> qid, título | nil
--   Cadenas.Abre(qid) -> «Esta misión abre “X”» | «Esta misión abre N misiones» | nil
--       (1.5.0, R24: en la entrega del rastreador y en lo que dice cada paso)
--   M.GrisValiosa(qid) -> motivo | nil   una misión gris que vale la pena:
--       da un objeto raro o mejor, o abre una misión de la cadena que aún no
--       es gris («Vale la pena: …»). El rastreador lo dice bajo su meta.
--
-- Y avisa al abandonar una misión que abre otras: al elegirla para abandonar
-- (C_QuestLog.SetAbandonQuest, la ventana de confirmar del juego), «Si la
-- abandonas, pierdes la cadena…». Solo cuando de verdad hay una que sigue.
-- Lo que abandona Alfa misma (Plan.Abandonar, ya confirmado) no avisa.
--
-- 1.5.0 (R24): los datos son los de Alfa: lo que pide cada misión antes
-- (AlfaDatos.Mision.antes / antesUna) y su índice al revés (AlfaDatos.Siguientes);
-- si es para ti, con las reglas de Disponible.lua (raza, clase, facción,
-- excluyentes). Nunca se cargan aquí, y en combate no se busca nada. Lo que da
-- de premio una misión solo se sabe de las de tu registro (el juego lo dice).

local ADDON, M = ...
local L, N = M.L, M.N
local Ch = {}
M.Cadenas = Ch

N.Fabrica(M.ID, { avisoCadena = true }) -- 1.4.0 (27)

local type, ipairs, tonumber, pairs = type, ipairs, tonumber, pairs
local format = string.format

local function CP() return N.Cliente end
local function AD()
	local d = rawget(_G, "AlfaDatos")
	return (type(d) == "table" and d.Listo and d.Listo()) and d or nil
end

local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end

local function hecha(q)
	local C = CP()
	return C and C.MisionHecha and C.MisionHecha(q) or false
end

local function datosListos() return AD() ~= nil end

---------------------------------------------------------------------------
-- Lo que sigue en la cadena
---------------------------------------------------------------------------

-- ¿Es para ti? (otra facción, raza o clase, una excluyente ya hecha: no; el
-- nivel y las previas no cierran una cadena: se llega). Sin Disponible, sí.
local CIERRA = { faccion = true, raza = true, clase = true, excluida = true, fiesta = true }
local function paraMi(f)
	local Dp = M.Disp
	if not (Dp and Dp.Estado) then return true end
	local ok, si, motivo = pcall(Dp.Estado, f, { nivel = 999 })
	if not ok then return true end
	return si or not CIERRA[motivo]
end

function Ch.Siguientes(qid)
	qid = tonumber(qid)
	local out = {}
	if not qid or enCombate() then return out end
	local d = AD()
	if not (d and d.Siguientes) then return out end
	local ok, lista = pcall(d.Siguientes, qid)
	for _, f in ipairs(ok and type(lista) == "table" and lista or {}) do
		if f ~= qid and not hecha(f) and paraMi(f) then out[#out + 1] = f end
	end
	table.sort(out)
	return out
end

-- 1.5.0 (R24): «Esta misión abre “X”» (o «abre N misiones»). -> texto | nil
function Ch.Abre(qid)
	local sig = Ch.Siguientes(qid)
	if #sig == 0 then return nil end
	if #sig == 1 then return format(L["Esta misión abre “%s”"], M.TituloMision(sig[1])) end
	return M.Plural(#sig, L["Esta misión abre %d misión"], L["Esta misión abre %d misiones"])
end

function Ch.Siguiente(qid)
	local f = Ch.Siguientes(qid)[1]
	if not f then return nil end
	return f, M.TituloMision(f)
end

---------------------------------------------------------------------------
-- Misiones grises que valen la pena
---------------------------------------------------------------------------

local CALIDAD_RARA = 3

-- El nivel de una misión: el del registro o el de los datos de Alfa.
local function nivelDe(qid)
	local Cp = CP()
	local n = Cp and Cp.NivelMision and Cp.NivelMision(qid)
	if type(n) == "number" and n > 0 then return n end
	local d = AD()
	local m = d and d.Mision(qid)
	local v = m and tonumber(m.nivel)
	if v and v > 0 then return v end
	return nil
end

local function gris(nivelMision, nivel)
	local Cp = CP()
	if not (nivelMision and Cp and Cp.Trivial) then return false end
	return Cp.Trivial(nivelMision, nivel) and true or false
end

local function jugadorNivel()
	local I = M.Indice
	local p = I and I.Jugador and I.Jugador()
	return p and M.num(p.level, 1) or 1
end

-- Lo que da de premio una misión de tu registro (el juego lo dice): { itemID, ... }.
local function premios(qid)
	local out = {}
	local Cp = CP()
	if not (Cp and Cp.EnMision and Cp.EnMision(qid)) then return out end
	for _, par in ipairs({ { "GetNumQuestLogRewards", "GetQuestLogRewardInfo" }, { "GetNumQuestLogChoices", "GetQuestLogChoiceInfo" } }) do
		local cuantos, info = rawget(_G, par[1]), rawget(_G, par[2])
		if type(cuantos) == "function" and type(info) == "function" then
			local ok, n = pcall(cuantos, qid)
			n = ok and N.LeerNumero(n, 0) or 0
			for i = 1, n do
				local ok2, _, _, _, _, _, id = pcall(info, i, qid)
				id = ok2 and N.LeerNumero(id, nil) or nil
				if id then out[#out + 1] = id end
			end
		end
	end
	return out
end

-- El mejor objeto raro (o mejor) de una lista: itemID | nil.
local function mejorDe(lista)
	local Cp = CP()
	local mejor, calidad
	for _, id in ipairs(lista or {}) do
		local cal = Cp and Cp.CalidadObjeto and tonumber(Cp.CalidadObjeto(id))
		if cal and cal >= CALIDAD_RARA and (not calidad or cal > calidad) then mejor, calidad = id, cal end
	end
	return mejor
end

local function premio(qid) return mejorDe(premios(qid)) end

-- 1.3.0: ¿es gris para ti? (Grises.lua) y su nivel.
function Ch.EsGris(qid)
	qid = tonumber(qid)
	if not qid then return false end
	local n = nivelDe(qid)
	return gris(n, jugadorNivel()), n
end
Ch.Nivel = nivelDe

local cacheGris = {} -- qid -> { nivel, motivo | false }

local function calcularGris(qid, nivel)
	if not gris(nivelDe(qid), nivel) then return nil end
	local item = premio(qid)
	if item then return format(L["Vale la pena: da %s"], M.NombreObjeto(item)) end
	for _, f in ipairs(Ch.Siguientes(qid)) do
		local nf = nivelDe(f)
		if nf and not gris(nf, nivel) then
			return format(L["Vale la pena: abre “%s”"], M.TituloMision(f))
		end
	end
	return nil
end

function M.GrisValiosa(qid)
	qid = tonumber(qid)
	if not qid or secreto(qid) then return nil end
	local nivel = jugadorNivel()
	local c = cacheGris[qid]
	if c and c.nivel == nivel then return c.motivo or nil end
	-- En combate no se busca (lo de antes sí se dice).
	if enCombate() then return nil end
	-- Sin datos todavía: no se guarda, se vuelve a preguntar.
	if not datosListos() then return nil end
	local ok, motivo = pcall(calcularGris, qid, nivel)
	motivo = ok and motivo or nil
	cacheGris[qid] = { nivel = nivel, motivo = motivo or false }
	return motivo
end

-- (lo de antes de cargar los datos no se guardó: se vuelve a mirar solo)
function Ch.Olvidar() cacheGris = {} end

---------------------------------------------------------------------------
-- Al abandonar una misión
---------------------------------------------------------------------------

local dicho = { qid = nil, t = 0 }

local function alAbandonar()
	if M.abandonando then return end -- Plan.Abandonar: ya lo confirmaste
	local QL = C_QuestLog
	if not (QL and QL.GetAbandonQuest) then return end
	local ok, qid = pcall(QL.GetAbandonQuest)
	if not ok or secreto(qid) then return end
	qid = tonumber(qid)
	if not qid or qid <= 0 then return end
	local ahora = GetTime()
	if dicho.qid == qid and ahora - dicho.t < 5 then return end -- (el juego puede llamarla dos veces)
	if N.Ajuste(M.ID .. ".avisoCadena") == false then return end
	local f, titulo = Ch.Siguiente(qid)
	if not f then return end
	dicho.qid, dicho.t = qid, ahora
	-- 1.4.0 (27): cuánto vale lo que pierdes (Ch.Valor): cuántas siguen, la
	-- experiencia y el premio del final, con «Ver la cadena».
	local val = Ch.Valor(qid)
	local texto = format(L["Si la abandonas, pierdes la cadena: después sigue “%s”."], titulo or "")
	local valiosa = val and val.valiosa
	-- 1.8.5: una cadena de poco valor (una misión más, sin premio) no se avisa: el juego ya pregunta si la abandonas y
	-- este aviso se iba solo (1 de 1). Las valiosas sí, 14 s y sin que otros avisos lo tapen.
	if not valiosa then return end
	if val and val.texto then texto = texto .. " " .. val.texto end
	local Ca = M.Cadena
	M.Aviso(valiosa and L["Antes de abandonarla: abre una cadena valiosa"] or L["Antes de abandonarla"], texto,
		{ icono = "ic-aviso", tono = "aviso", duracion = 14, importante = "siempre", sirve = 14, -- (lo pide el jugador al abandonar)
			accion = Ca and Ca.Abrir and N.Ajuste(M.ID .. ".cadenaCompleta") ~= false
				and { texto = L["Ver la cadena"], alClic = function() Ca.Abrir(qid) end } or nil })
end
Ch.AlAbandonar = alAbandonar

-- 1.4.0 (27): lo que vale la cadena que abre una misión. -> { siguen, xp,
-- premio = itemID | nil, valiosa = bool, texto } | nil (sin datos o sin cadena)
-- Valiosa: 2 o más misiones después, o un premio raro (o mejor) al final.
function Ch.Valor(qid)
	qid = tonumber(qid)
	local Ca = M.Cadena
	if not qid or enCombate() or not (Ca and Ca.De) then return nil end
	local ok, d = pcall(Ca.De, qid)
	if not ok or type(d) ~= "table" then return nil end
	local siguen, xp, vistaEsta = 0, 0, false
	for _, x in ipairs(d.lista or {}) do
		if x.estado == "esta" then
			vistaEsta = true
		elseif vistaEsta and x.estado ~= "hecha" then
			siguen = siguen + 1
			xp = xp + (M.XPMision(x.qid) or 0)
		end
	end
	if siguen == 0 then return nil end
	local mejor = mejorDe(d.premio)
	local partes = { M.Plural(siguen, L["Abre %d misión más"], L["Abre %d misiones más"]) }
	if xp > 0 then partes[#partes + 1] = format(L["+%s XP"], M.Miles(xp)) end
	if mejor then partes[#partes + 1] = format(L["al final da %s"], M.NombreObjeto(mejor)) end
	return { siguen = siguen, xp = xp, premio = mejor, valiosa = siguen >= 2 or mejor ~= nil,
		texto = table.concat(partes, "  \194\183  ") .. "." }
end

N.AlConectar(function()
	local QL = C_QuestLog
	local deQL = QL and type(QL.SetAbandonQuest) == "function" and QL.SetAbandonQuest or nil
	if deQL then hooksecurefunc(QL, "SetAbandonQuest", alAbandonar) end
	local global = rawget(_G, "SetAbandonQuest")
	if type(global) == "function" and global ~= deQL then hooksecurefunc("SetAbandonQuest", alAbandonar) end
end)
