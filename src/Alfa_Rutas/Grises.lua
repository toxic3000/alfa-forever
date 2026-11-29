-- Alfa - Rutas: misiones grises que puedes soltar (toxic3000 / La Jauría).
-- GPL-3.0.
-- 1.3.0
--
-- Las misiones de tu registro que ya son grises para ti y no valen la pena:
-- ni dan un objeto raro o mejor ni abren una misión de la cadena que aún no
-- es gris (la misma regla de M.GrisValiosa, Cadenas.lua). Una ventana las
-- lista, cada una con «Abandonar»: el jugador hace clic y lo confirma (nada
-- se abandona solo). Ajuste rutas.grises (la tarjeta de la página Ruta y el
-- aviso de cuántas hay).
--
-- 1.3.1: sin el Codex no se juzga. Lo que da cada misión (un objeto raro)
-- solo está en el Codex: sin él, una gris que da un objeto azul salía como
-- «no vale la pena». Ahora, sin el Codex, la lista no sale (nil, "sinDatos")
-- y la tarjeta tampoco; «Misiones grises» lo carga con tu clic (fuera de
-- combate) antes de armar la lista.
--
--   Grises.Lista() -> { { qid, titulo, nivel }, ... } | nil, motivo ("combat" | "missing" | "sinDatos")
--   Grises.Abrir()                la ventana (carga el Codex si hace falta)
--   Grises.Abandonar(qid, sinPreguntar) -> pregunta (o abandona con sinPreguntar)

local ADDON, M = ...
local A, L, K = M.A, M.L, M.K
local Gr = {}
M.Grises = Gr

A.RegisterDefaults(M.ID, { grises = true })

local type, ipairs, tonumber = type, ipairs, tonumber
local format = string.format

local function CP() return M.Motor("Compat") end
local function CX() return M.Motor("Codex") end
local function encendido() return A.Get(M.ID .. ".grises") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end

-- ¿Ya se puede juzgar? El premio de cada misión sale del Codex.
local function codexListo()
	local C = CX()
	return C and C.IsLoaded and C.IsLoaded() and true or false
end

function Gr.Lista()
	if enCombate() then return nil, "combat" end
	local Cp, Ch = CP(), M.Cadenas
	if not (Cp and Cp.GetLogQuests and Ch and Ch.EsGris) then return nil, "missing" end
	if not codexListo() then return nil, "sinDatos" end
	local out = {}
	for _, qid in ipairs(Cp.GetLogQuests() or {}) do
		qid = tonumber(qid)
		local esGris, nivel = false, nil
		if qid then esGris, nivel = Ch.EsGris(qid) end
		if esGris and not (Cp.IsQuestReadyForTurnIn and Cp.IsQuestReadyForTurnIn(qid)) and not M.GrisValiosa(qid) then
			out[#out + 1] = { qid = qid, titulo = M.TituloMision(qid), nivel = nivel }
		end
	end
	table.sort(out, function(a, b) return (a.nivel or 0) < (b.nivel or 0) end)
	return out
end

local ventana

local function refrescar()
	if not (ventana and ventana:IsShown()) then return end
	local lista = Gr.Lista() or {}
	ventana:Boton(#lista >= 2 and format(L["Soltar las %d"], #lista) or nil)
	ventana:Llenar(lista, nil, nil, #lista > 0 and L["Ya no te dan casi experiencia y no abren nada que valga la pena. Abandónalas para tener espacio en tu registro."] or "")
end

function Gr.Abandonar(qid, sinPreguntar)
	qid = tonumber(qid)
	if not qid then return false end
	local function hacer()
		local n = M.Plan.Abandonar({ qid })
		if n > 0 then
			M.Aviso(L["Misión abandonada"], M.TituloMision(qid), { icono = "ic-exito" })
		end
		A.After(0.3, refrescar)
		return n > 0
	end
	if sinPreguntar then return hacer() end
	K.Dialogo({
		titulo = L["¿Abandonar esta misión?"],
		texto = M.Citar(M.TituloMision(qid)) .. "\n\n" .. L["Sale de tu registro. Para hacerla otra vez tendrías que volver a pedirla."],
		aceptar = L["Abandonar"], peligro = true, alAceptar = hacer,
	})
	return true
end

-- 1.3.3: soltar todas de una vez, con una sola confirmación que dice cuáles.
local MAX_NOMBRES = 8
function Gr.SoltarTodas(sinPreguntar)
	local lista = Gr.Lista()
	if not (lista and #lista > 0) then return false end
	local ids, nombres = {}, {}
	for i, d in ipairs(lista) do
		ids[i] = d.qid
		if i <= MAX_NOMBRES then nombres[#nombres + 1] = "- " .. d.titulo end
	end
	if #lista > MAX_NOMBRES then nombres[#nombres + 1] = format(L["y %d más"], #lista - MAX_NOMBRES) end
	local function hacer()
		local n = M.Plan.Abandonar(ids)
		if n > 0 then
			M.Aviso(L["Misiones grises"], format(n == 1 and L["Soltaste 1 misión gris."] or L["Soltaste %d misiones grises."], n), { icono = "ic-exito" })
		end
		A.After(0.3, function() if Gr.Refrescar then Gr.Refrescar() end end)
		return n > 0
	end
	if sinPreguntar then return hacer() end
	K.Dialogo({
		titulo = format(L["¿Soltar estas %d misiones?"], #ids),
		texto = table.concat(nombres, "\n") .. "\n\n" .. L["Salen de tu registro. Para hacerlas otra vez tendrías que volver a pedirlas."],
		aceptar = format(L["Soltar las %d"], #ids), peligro = true, alAceptar = hacer,
	})
	return true
end

local function armar()
	ventana = M.VentanaSimple({
		boton = { texto = "", peligro = true, alClic = function() Gr.SoltarTodas() end },
		nombre = "AlfaRutasGrises", titulo = L["Misiones grises"], icono = "ic-misiones", ancho = 440, alto = 460,
		vacio = { lobo = "aullando", titulo = L["Nada que soltar"], texto = L["Tus misiones grises valen la pena o no tienes ninguna."] },
		crear = function(fila)
			fila.Texto = K.Texto(fila, "cuerpo", "texto")
			fila.Texto:SetPoint("LEFT", fila, "LEFT", 10, 0)
			fila.Boton = K.Boton(fila, L["Abandonar"], function(b)
				local d = b:GetParent().alfaDato
				if d then Gr.Abandonar(d.qid) end
			end, { tipo = "secundario", tam = "chico" })
			fila.Boton:SetPoint("RIGHT", fila, "RIGHT", -8, 0)
			fila.Texto:SetPoint("RIGHT", fila.Boton, "LEFT", -8, 0)
		end,
		pintar = function(fila, d)
			fila.alfaDato = d
			K.Escribir(fila.Texto, d.nivel and format(L["[%d] %s"], d.nivel, d.titulo) or d.titulo)
			K.ColorTexto(fila.Texto, "textoTenue")
		end,
	})
end

function Gr.Abrir()
	if enCombate() then
		M.Aviso(L["Misiones grises"], L["Se puede al salir de combate."], { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	-- 1.3.1: el Codex dice qué da cada una; se carga con este clic.
	local I = M.Indice
	local ok, motivo = I.CodexListo()
	local lista
	if ok then lista, motivo = Gr.Lista() end
	if not lista then
		M.Aviso(L["Misiones grises"], I.TextoMotivo(motivo), { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	if not ventana then armar() end
	ventana:Boton(#lista >= 2 and format(L["Soltar las %d"], #lista) or nil) -- 1.3.3
	ventana:Llenar(lista, L["Misiones grises"], format(L["%d que no valen la pena"], #lista),
		#lista > 0 and L["Ya no te dan casi experiencia y no abren nada que valga la pena. Abandónalas para tener espacio en tu registro."] or "")
	return true
end

Gr.Refrescar = function() refrescar() end

-- 1.4.3 (33): ¿se ofrece soltarla en el menú del registro? Gris para ti, aún
-- no lista para entregar y (con el Codex) que no valga la pena. Sin el Codex
-- también se ofrece: la confirmación lo dice y la cadena avisa (Cadenas.lua).
function Gr.EsSoltable(qid)
	qid = tonumber(qid)
	if not qid or not encendido() or enCombate() then return false end
	local Cp, Ch = CP(), M.Cadenas
	if not (Cp and Ch and Ch.EsGris) then return false end
	local ok, esGris = pcall(Ch.EsGris, qid)
	if not (ok and esGris) then return false end
	if Cp.IsQuestReadyForTurnIn and Cp.IsQuestReadyForTurnIn(qid) then return false end
	if codexListo() and M.GrisValiosa and M.GrisValiosa(qid) then return false end
	return true
end

-- Cuántas hay, para la tarjeta de la página (0 con el ajuste apagado y,
-- 1.3.1, sin el Codex: la página no lo carga).
function Gr.Cuantas()
	if not encendido() then return 0 end
	local l = Gr.Lista()
	return l and #l or 0
end

-- 1.3.2: sin el Codex no se juzga, pero sí se sabe si tienes grises (por su
-- nivel, del registro): la tarjeta sale sin número y su clic carga el Codex.
-- -> cuántas grises hay sin juzgar (0 con el Codex cargado, en combate o apagado)
function Gr.SinJuzgar()
	if not encendido() or enCombate() or codexListo() then return 0 end
	local Cp, Ch = CP(), M.Cadenas
	if not (Cp and Cp.GetLogQuests and Ch and Ch.EsGris) then return 0 end
	local n = 0
	for _, qid in ipairs(Cp.GetLogQuests() or {}) do
		qid = tonumber(qid)
		if qid and Ch.EsGris(qid) and not (Cp.IsQuestReadyForTurnIn and Cp.IsQuestReadyForTurnIn(qid)) then n = n + 1 end
	end
	return n
end

A.RegisterEvent("QUEST_REMOVED", function() if ventana and ventana:IsShown() then A.After(0.3, refrescar) end end)

---------------------------------------------------------------------------
-- 1.4.5 (22): la marca en el registro. Pintar sobre las filas del registro
-- del juego (sus botones de título) no es seguro; en su cuadro de ayuda sí:
-- al pasar el ratón por una misión gris que puedes soltar, una línea lo dice
-- (y que el clic derecho la suelta). Fuera de combate, solo en el registro.
---------------------------------------------------------------------------

-- ¿El dueño del cuadro es una fila del registro de misiones? (su cadena de padres)
local REGISTRO = { QuestScrollFrame = true, QuestMapFrame = true, QuestLogFrame = true, QuestLogListScrollFrame = true }
local function delRegistro(f)
	for _ = 1, 10 do
		if type(f) ~= "table" then return false end
		if f.IsForbidden and f:IsForbidden() then return false end
		local nombre = f.GetName and f:GetName()
		if type(nombre) == "string" and not (issecretvalue and issecretvalue(nombre)) and REGISTRO[nombre] then return true end
		f = f.GetParent and f:GetParent()
	end
	return false
end

-- (en una tabla de Alfa: nada se escribe en el cuadro del juego)
local marcada = setmetatable({}, { __mode = "k" })
local listo = false

-- -> true si agregó la línea. tip: el GameTooltip (u otro cuadro igual).
function Gr.AlCuadro(tip)
	if type(tip) ~= "table" or enCombate() or not encendido() then return false end
	local owner = tip.GetOwner and tip:GetOwner()
	if type(owner) ~= "table" or (owner.IsForbidden and owner:IsForbidden()) then return false end
	local qid = rawget(owner, "questID")
	if issecretvalue and issecretvalue(qid) then return false end
	qid = tonumber(qid)
	if not qid or qid <= 0 or marcada[tip] == qid then return false end
	if not delRegistro(owner) or not Gr.EsSoltable(qid) then return false end
	marcada[tip] = qid
	local r, g, b = 0.62, 0.62, 0.62
	if K and K.Color then r, g, b = K.Color("textoSuave") end
	tip:AddLine(L["Misión gris: ya casi no te da experiencia"], r, g, b, true)
	tip:AddLine(L["Clic derecho para soltarla con Alfa."], r, g, b, true)
	tip:Show()
	return true
end

A.OnLogin(function()
	local tip = rawget(_G, "GameTooltip")
	if type(tip) ~= "table" or not hooksecurefunc or listo then return end
	listo = true
	hooksecurefunc(tip, "Show", function(self) if marcada[self] == nil then Gr.AlCuadro(self) end end)
	local function soltar(self) marcada[self] = nil end
	if K and K.Enganchar then
		K.Enganchar(tip, "OnHide", soltar)
		K.Enganchar(tip, "OnTooltipCleared", soltar)
	end
end)

if AlfaNucleo and AlfaNucleo.Confirmar then
	AlfaNucleo.Confirmar("rutas", {
		{ id = "grisCuadro", titulo = L["Misión gris en el registro"],
			texto = L["1. Ten en tu registro una misión gris (de nivel muy bajo para ti).\n2. Abre el registro de misiones (L) y pasa el ratón por ella.\nFunciona si: su cuadro dice «Misión gris: ya casi no te da experiencia» y que el clic derecho la suelta; en una misión normal no sale nada."] },
	})
end
