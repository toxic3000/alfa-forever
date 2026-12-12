-- Alfa - Comodidades: aceptar y entregar misiones. GPL-3.0.
--
-- Una sola mano (1.5.9) toma y entrega, por dos razones:
--   * «guia»: la misión es de tu guía (behavior.autoAccept, behavior.autoTurnin;
--     cuáles, AlfaGuia.TomaMision y AlfaGuia.QuiereMision).
--   * «todas»: «Aceptar y entregar todas las misiones» (comodidades.misiones),
--     con normales, diarias y semanales, cada una con su opción.
-- De la 1.5.0 a la 1.5.8 esto se apartaba de las de la guía creyendo que las
-- hacía otro: nadie las tomaba.
--
-- Reglas:
--   * Mantener Mayús deja todo en tus manos.
--   * Lo que rechazas o abandonas no se vuelve a tomar solo en esa sesión,
--     hasta que lo tomes tú (o digas «La tomo otra vez» en el rastreador).
--   * No toca las misiones que se repiten (gastan lo que traes).
--   * No acepta misiones grises (triviales; las de la guía sí), ni las que
--     piden confirmar JcJ,
--     ni las que cierran otra misión para siempre (1.5.0, R58: las de un grupo
--     excluyente de los datos de Alfa, AlfaDatos.Mision(q).exclusiva, cuando
--     aún puedes tomar otra del grupo; lo dice una vez).
--   * No entrega misiones que piden oro, monedas o materiales de oficio
--     (tela, minerales, hierbas...): eso lo decides tú, y lo dice en el chat.
--   * Con varias recompensas para elegir no entrega: eliges tú (o «Tomar la
--     mejor recompensa», Recompensas.lua, si la tienes encendida).
--   * Lo que dejó de lado una vez no lo vuelve a abrir en esa sesión, para
--     no repetirse si vuelves atrás en la ventana del PNJ.
--   * Con "solo las misiones de mi ruta" encendido (ruta.soloRuta, el ajuste
--     de la ruta de Alfa) «todas» no acepta nada que no sea de tu ruta. Entregar lo
--     que ya llevas sigue igual: no toma nada nuevo.
--
-- Cliente (Forever, verificado en Mainline QuestFrame.lua / QuestInfo.lua y
-- en el motor): GetQuestID, AcceptQuest, QuestGetAutoAccept,
-- AcknowledgeAutoAcceptQuest, QuestFlagsPVP, IsQuestCompletable,
-- CompleteQuest, GetNumQuestItems, GetQuestItemLink, GetNumQuestCurrencies,
-- GetQuestMoneyToGet, GetNumQuestChoices, GetQuestReward,
-- GetNumActiveQuests, GetActiveTitle, GetActiveQuestID, SelectActiveQuest,
-- GetNumAvailableQuests, GetAvailableQuestInfo, SelectAvailableQuest,
-- GetTitleText; C_GossipInfo.GetActiveQuests / GetAvailableQuests /
-- SelectActiveQuest / SelectAvailableQuest (GossipInfoDocumentation);
-- C_QuestLog.IsQuestTrivial (QuestLogDocumentation); C_Item.GetItemInfoInstant
-- (ItemDocumentation). QuestIsDaily y QuestIsWeekly no están en la
-- documentación; otros addons los usan en Forever y aquí van protegidos.

local ADDON, M = ...
local N, L = M.N, M.L

local legible = M.Legible

-- Un número que da el cliente (0 si no lo hay o es secreto).
local function num(v) return tonumber(legible(v)) or 0 end

local function opcion(clave) return M.On("misiones", clave) end

-- Lo que esta sesión ya dejó de lado (no se insiste): questID -> true. Lo dejó
-- Alfa (gris, JcJ, pide oro...) o tú (la rechazaste o la abandonaste).
local dejadas = {}

---------------------------------------------------------------------------
-- Lo que hace la guía con sus misiones (1.5.0: la guía de Alfa, AlfaGuia;
-- sin ella, nada es de la guía)
---------------------------------------------------------------------------

local function guia() local G = rawget(_G, "AlfaGuia") return type(G) == "table" and G or nil end

-- AlfaGuia.QuiereMision(q, verbo): verbo «aceptar» | «entregar»
local function quiere(verbo, q)
	local G = guia()
	if not (G and type(G.QuiereMision) == "function") then return false end
	local ok, si = pcall(G.QuiereMision, q, verbo)
	return ok and si and true or false
end

-- ¿La toma tu guía ahora? (la de este paso y las que siguen cerca, no una de
-- cien pasos adelante: MotorPasos.lua)
local function guiaToma(q)
	if not N.Ajuste("behavior.autoAccept") then return false end
	local G = guia()
	if G and type(G.TomaMision) == "function" then
		local ok, si = pcall(G.TomaMision, q)
		return ok and si and true or false
	end
	return quiere("aceptar", q)
end

local function guiaEntrega(q)
	return N.Ajuste("behavior.autoTurnin") and quiere("entregar", q) or false
end

---------------------------------------------------------------------------
-- Solo las de tu ruta
---------------------------------------------------------------------------

local function soloRuta() return N.Ajuste("ruta.soloRuta") == true end

-- Si la misión es de tu ruta: lo dice la ruta de Alfa (AlfaRuta.EnRuta, si
-- la publica) y, si no, la guía que sigues (AlfaGuia.QuiereMision).
local function enRuta(q)
	q = legible(q)
	if not (q and q ~= 0) then return false end
	local Ru = AlfaRuta
	if type(Ru) == "table" and type(Ru.EnRuta) == "function" then
		local ok, si = pcall(Ru.EnRuta, q)
		if ok then return si and true or false end
	end
	return quiere("aceptar", q)
end

local function puedeAceptar(q) return not soloRuta() or enRuta(q) end

---------------------------------------------------------------------------
-- Qué misiones toma
---------------------------------------------------------------------------

local DIARIA, SEMANAL, PROGRAMADA = 1, 2, 3 -- Enum.QuestFrequency: Daily, Weekly, ResetByScheduler

local function quiereFrecuencia(f)
	f = legible(f)
	if f == SEMANAL then return opcion("misionesSemanales") end
	if f == DIARIA or f == PROGRAMADA then return opcion("misionesDiarias") end
	return opcion("misionesNormales")
end

-- La frecuencia de la misión que muestra la ventana de detalles.
local function frecuenciaDetalle()
	if QuestIsWeekly then
		local ok, si = pcall(QuestIsWeekly)
		if ok and legible(si) then return SEMANAL end
	end
	if QuestIsDaily then
		local ok, si = pcall(QuestIsDaily)
		if ok and legible(si) then return DIARIA end
	end
	return 0
end

local function trivial(q)
	local Q = C_QuestLog
	if not (q and Q and Q.IsQuestTrivial) then return false end
	local ok, si = pcall(Q.IsQuestTrivial, q)
	return ok and legible(si) and true or false
end

local function idActual()
	local q = GetQuestID and legible(GetQuestID())
	return (q and q ~= 0) and q or nil
end

-- 1.5.9: una que se repite (donaciones de tela, reputación): entregarla gasta
-- lo que traes, así que siempre la haces tú. Las diarias y semanales, no: esas
-- tienen su opción.
local function repetible(q, frecuencia, delJuego)
	local f = legible(frecuencia)
	if f == DIARIA or f == SEMANAL or f == PROGRAMADA then return false end
	if legible(delJuego) == true then return true end
	local Q = C_QuestLog
	if not (q and Q and Q.IsRepeatableQuest) then return false end
	local ok, si = pcall(Q.IsRepeatableQuest, q)
	return ok and legible(si) == true
end

-- ¿Por quién se toma esta misión? "guia" | "todas" | nil (la tomas tú)
local function quienToma(q, frecuencia, esTrivial, esRepetible)
	q = legible(q)
	if q == 0 then q = nil end
	if M.Shift() or (q and dejadas[q]) or repetible(q, frecuencia, esRepetible) then return nil end
	if q and guiaToma(q) then return "guia" end
	if M.Get("misiones") and not legible(esTrivial) and quiereFrecuencia(frecuencia) and puedeAceptar(q) then return "todas" end
	return nil
end

-- ¿Por quién se entrega? "guia" | "todas" | nil
local function quienEntrega(q, frecuencia, esRepetible)
	q = legible(q)
	if q == 0 then q = nil end
	if M.Shift() or (q and dejadas[q]) or repetible(q, frecuencia, esRepetible) then return nil end
	if q and guiaEntrega(q) then return "guia" end
	return opcion("misionesEntregar") and "todas" or nil
end

local function titulo()
	local t = GetTitleText and legible(GetTitleText())
	return type(t) == "string" and t ~= "" and t or L["esta misión"]
end

-- Una vez por misión y sesión, por qué no la entregó.
local avisadas = {}
local function avisar(q, texto)
	local clave = q or titulo()
	if avisadas[clave] then return end
	avisadas[clave] = true
	N.Imprimir(texto)
end

---------------------------------------------------------------------------
-- 1.3.7: la bitácora llena. Aceptar una misión así daba el error rojo del
-- juego (y lo repetía en cada PNJ). Ahora Alfa no la pide y avisa una vez,
-- hasta que vuelva a haber espacio. Vale también para las de la guía. Las que
-- el juego acepta solo (QuestGetAutoAccept) ya están en tu bitácora: siguen igual.
-- Entregar sigue igual (deja espacio). Ajuste comodidades.bitacoraLlena.
---------------------------------------------------------------------------
N.Fabrica(M.ID, { bitacoraLlena = true })

local function bitacoraLlena()
	local C = N.Cliente
	if not (C and C.MisionesDelDiario and C.TopeDiario) then return false end
	local ok, lista = pcall(C.MisionesDelDiario)
	local okT, tope = pcall(C.TopeDiario)
	tope = okT and tonumber(tope) or nil
	if not (ok and type(lista) == "table" and tope and tope > 0) then return false end
	return #lista >= tope
end

local avisoLlena = false
local function avisarLlena()
	if avisoLlena then return end
	avisoLlena = true
	N.Imprimir(L["Tu bitácora de misiones está llena: no tomé misiones nuevas. Entrega o abandona alguna y tómalas tú."])
end

-- -> true si hay que dejar la misión (la bitácora está llena; ya avisó)
local function llenaYAvisa()
	if not M.Get("bitacoraLlena") or not bitacoraLlena() then return false end
	avisarLlena()
	return true
end

-- Para la guía (antes el motor, Automation.onDetail): true = no la aceptes.
-- 1.5.0: AlfaComodidades.BitacoraLlena() (la guía la pregunta antes de aceptar).
local function noAceptar()
	if QuestGetAutoAccept and legible(QuestGetAutoAccept()) then return false end
	return llenaYAvisa()
end
AlfaComodidades.BitacoraLlena = noAceptar

-- Con espacio otra vez, el aviso puede volver a salir la próxima vez.
N.Evento("QUEST_LOG_UPDATE", function()
	if avisoLlena and not bitacoraLlena() then avisoLlena = false end
end)

---------------------------------------------------------------------------
-- Lo que piden para entregarla
---------------------------------------------------------------------------

local TRADEGOODS = Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods or 7

local function pideMateriales()
	if not (GetNumQuestItems and GetQuestItemLink) then return false end
	local GI = C_Item and C_Item.GetItemInfoInstant
	if not GI then return false end
	for i = 1, num(GetNumQuestItems()) do
		local link = legible(GetQuestItemLink("required", i))
		if link then
			local ok, _, _, _, _, _, clase = pcall(GI, link)
			if ok and legible(clase) == TRADEGOODS then return true end
		end
	end
	return false
end

local function pideOro()
	return GetQuestMoneyToGet and num(GetQuestMoneyToGet()) > 0 or false
end

local function pideMonedas()
	return GetNumQuestCurrencies and num(GetNumQuestCurrencies()) > 0 or false
end

---------------------------------------------------------------------------
-- 1.4.8 (R57): las bolsas llenas y el tiempo de una misión. Una misión que te
-- da un objeto al tomarla (los datos de Alfa: AlfaDatos.Mision(q).entregaObj)
-- no se toma sola con las bolsas llenas. Y si la que Alfa tomó lleva tiempo
-- (C_QuestLog.GetTimeAllowed, o los datos), lo dice en cuanto entra a tu bitácora.
---------------------------------------------------------------------------
local tomadas = {} -- questID -> título: las que Alfa acaba de tomar

local function bolsasLlenas()
	local Ca = M.Calidad
	if not (Ca and Ca.Libres) then return false end
	local libres, total = Ca.Libres()
	return libres ~= nil and (total or 0) > 0 and libres <= 0
end

local function datosMision(q, cargar)
	local AD = rawget(_G, "AlfaDatos")
	if not (q and type(AD) == "table" and type(AD.Mision) == "function") then return nil end
	if not cargar and not (AD.Listo and AD.Listo()) then return nil end
	local ok, m = pcall(AD.Mision, q)
	return ok and type(m) == "table" and m or nil
end

-- Solo se pregunta con las bolsas llenas (es cuando importa): ahí sí se
-- cargan los datos si hace falta (fuera de combate, en la ventana del PNJ).
local function teDaObjeto(q)
	local m = datosMision(q, true)
	local da = m and m.entregaObj
	return type(da) == "table" and #da > 0
end

local function tiempoDe(q)
	local Q = C_QuestLog
	if Q and Q.GetTimeAllowed then
		local ok, total = pcall(Q.GetTimeAllowed, q)
		total = ok and N.LeerNumero(total) or nil
		if total and total > 0 then return total end
	end
	local m = datosMision(q, false)
	local lim = m and tonumber(m.limite)
	return lim and lim > 0 and lim or nil
end

---------------------------------------------------------------------------
-- 1.5.9: lo que tú rechazas o abandonas, Alfa no lo vuelve a tomar solo (ni lo
-- entrega) en esta sesión: con «Rechazar», cerrando con Mayús una que Alfa te
-- dejó a ti, o abandonándola. En cuanto la tomas tú, todo como siempre.
---------------------------------------------------------------------------
local abierta   -- la misión de la ventana que se puede rechazar
local conMayus  -- la que se abrió con Mayús (la dejó en tus manos)
local entregadas = {} -- questID -> true: las de esta sesión

local function enMision(q)
	local C = N.Cliente
	return q ~= nil and C and C.EnMision and C.EnMision(q) and true or false
end

local function alAbrir(q, aceptar)
	abierta = q
	conMayus = aceptar and q and M.Shift() and q or nil
end

-- (QUEST_FINISHED puede llegar antes que esto: `abierta` la cambia la ventana que sigue)
local function rechazar()
	if abierta then dejadas[abierta] = true end
	abierta = nil
end
N.AlConectar(function()
	if hooksecurefunc and type(rawget(_G, "DeclineQuest")) == "function" then
		hooksecurefunc("DeclineQuest", function() M.Seguro(rechazar) end)
	end
end)

N.Evento("QUEST_FINISHED", function()
	local q = conMayus
	conMayus = nil
	if not q then return end
	N.Despues(1, function() if not enMision(q) then dejadas[q] = true end end)
end)

N.Evento("QUEST_TURNED_IN", function(_, q)
	q = legible(q)
	if q then entregadas[q] = true end
end)

N.Evento("QUEST_REMOVED", function(_, q)
	q = legible(q)
	if not q then return end
	N.Despues(1, function()
		if entregadas[q] then entregadas[q] = nil return end
		local C = N.Cliente
		if enMision(q) or (C and C.MisionHecha and C.MisionHecha(q)) then return end
		dejadas[q] = true
	end)
end)

-- «La tomo otra vez» (el rastreador): vuelve a tomarse sola.
function AlfaComodidades.OlvidarRechazo(q) q = tonumber(q) if q then dejadas[q] = nil end end

N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local tomada = legible(b) or legible(a)
	if tomada then
		dejadas[tomada] = nil
		if abierta == tomada then abierta = nil end
	end
	if next(tomadas) == nil then return end
	local q = (legible(b) and tomadas[legible(b)] and legible(b)) or (legible(a) and tomadas[legible(a)] and legible(a)) or nil
	if not q then return end
	local nombre = tomadas[q]
	tomadas[q] = nil
	local seg = tiempoDe(q)
	if seg then N.Imprimir(string.format(L["«%s» lleva tiempo: tienes %s para terminarla."], nombre, N.Duracion(seg, true))) end
end)

---------------------------------------------------------------------------
-- 1.5.0 (R58): una misión de un grupo excluyente (ExclusiveGroup > 0 de las
-- bases: solo una del grupo se puede hacer). Tomarla cierra para siempre las
-- otras del grupo que todavía puedes tomar (AlfaDatos.Elegible). Los grupos se
-- arman una vez, a pedido, fuera de combate (solo si la misión es de uno).
-- -> los nombres de las que cierra («Fulana», «Mengana») | nil
---------------------------------------------------------------------------
local grupos -- exclusiva -> { qid, ... }

local function armarGrupos(AD)
	grupos = {}
	if not AD.Cada then return grupos end
	-- (1.7.1, L2: solo las que son de un grupo, unas 430 de las ~4 400: leerlas todas era un jalón de 0,15 s al abrir
	-- la primera misión excluyente de la sesión)
	AD.Cada("misiones", function(q)
		local ok, m = pcall(AD.Mision, q)
		local g = ok and type(m) == "table" and tonumber(m.exclusiva) or nil
		if g and g > 0 then
			local l = grupos[g]
			if not l then l = {} grupos[g] = l end
			l[#l + 1] = q
		end
	end, 10)
	return grupos
end

local function nombreMision(q)
	local C = N.Cliente
	local t = C and C.TituloMision and C.TituloMision(q)
	if type(t) ~= "string" or t == "" then
		local AD = rawget(_G, "AlfaDatos")
		t = type(AD) == "table" and AD.Nombre and AD.Nombre("mision", q) or nil
	end
	return (type(t) == "string" and t ~= "") and (N.Comillas and N.Comillas(t) or t) or ("#" .. q)
end

local function cierraOtras(q)
	q = legible(q)
	if not q or (InCombatLockdown and InCombatLockdown()) then return nil end
	local m = datosMision(q, true)
	local g = m and tonumber(m.exclusiva)
	if not (g and g > 0) then return nil end
	local AD = rawget(_G, "AlfaDatos")
	local l = (grupos or armarGrupos(AD))[g] or {}
	local C = N.Cliente
	local nombres = {}
	for _, otra in ipairs(l) do
		if otra ~= q and not (C and ((C.EnMision and C.EnMision(otra)) or (C.MisionHecha and C.MisionHecha(otra)))) then
			local ok, si = pcall(AD.Elegible, otra)
			if ok and si then nombres[#nombres + 1] = nombreMision(otra) end
		end
	end
	if #nombres == 0 then return nil end
	return table.concat(nombres, ", ")
end
M.CierraOtras = function(q) return cierraOtras(q) end

---------------------------------------------------------------------------
-- Ventanas de misión
---------------------------------------------------------------------------

local function alDetalle()
	local q = idActual()
	alAbrir(q, true)
	-- (sin marcarla si no toca: puedes cambiar de ruta o encender ese tipo luego)
	local quien = quienToma(q, frecuenciaDetalle())
	if not quien then return end
	local function dejar() if q then dejadas[q] = true end end
	if quien == "todas" and trivial(q) then return dejar() end
	if QuestFlagsPVP and legible(QuestFlagsPVP()) then return dejar() end
	local cierra = cierraOtras(q)
	if cierra then
		dejar()
		return avisar(q, string.format(L["No tomé %s: tomarla cierra para siempre %s. Tómala tú si es la que quieres."], titulo(), cierra))
	end
	if QuestGetAutoAccept and legible(QuestGetAutoAccept()) then
		if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
	elseif AcceptQuest then
		if llenaYAvisa() then return end -- 1.3.7: sin marcarla; con espacio, vale
		-- 1.4.8 (R57): con las bolsas llenas, una que te da un objeto la tomas tú
		-- (el juego no te lo daría). Sin marcarla: con espacio, vale.
		if bolsasLlenas() and teDaObjeto(q) then
			return avisar(q, string.format(L["No tomé %s: te da un objeto y tus bolsas están llenas. Haz espacio y tómala tú."], titulo()))
		end
		if q then tomadas[q] = titulo() end
		AcceptQuest()
	end
end

local function alProgreso()
	local q = idActual()
	local completa = IsQuestCompletable and legible(IsQuestCompletable())
	alAbrir(completa and q or nil)
	if not (completa and quienEntrega(q, frecuenciaDetalle())) then return end
	if pideOro() or pideMonedas() then
		if q then dejadas[q] = true end
		return avisar(q, string.format(L["No entregué %s: pide oro o monedas. Entrégala tú si quieres."], titulo()))
	end
	if pideMateriales() then
		if q then dejadas[q] = true end
		return avisar(q, string.format(L["No entregué %s: pide materiales de oficio. Entrégala tú si quieres."], titulo()))
	end
	if CompleteQuest then CompleteQuest() end
end

local function alCompletar()
	local q = idActual()
	alAbrir(q)
	if not quienEntrega(q, frecuenciaDetalle()) then return end
	local opciones = GetNumQuestChoices and num(GetNumQuestChoices()) or 0
	if opciones > 1 then return end -- la recompensa la eliges tú
	if pideOro() then return end
	if GetQuestReward then GetQuestReward(opciones == 1 and 1 or 0) end
end

-- Varias misiones de un mismo PNJ (ventana de saludo): primero las entregas.
local function alSaludo()
	alAbrir(nil)
	if not (GetActiveTitle and GetAvailableQuestInfo) then return end
	local activas = GetNumActiveQuests and num(GetNumActiveQuests()) or 0
	local disponibles = GetNumAvailableQuests and num(GetNumAvailableQuests()) or 0
	if SelectActiveQuest then
		for i = 1, activas do
			local _, completa = GetActiveTitle(i)
			if legible(completa) and quienEntrega(GetActiveQuestID and GetActiveQuestID(i)) then
				SelectActiveQuest(i)
				return
			end
		end
	end
	if not SelectAvailableQuest then return end
	for i = 1, disponibles do
		local esTrivial, frecuencia, esRepetible, _, q = GetAvailableQuestInfo(i)
		if quienToma(q, frecuencia, esTrivial, esRepetible) then
			if llenaYAvisa() then return end -- 1.3.7
			SelectAvailableQuest(i)
			return
		end
	end
end

local function alDialogo()
	local G = C_GossipInfo
	if not (G and G.GetActiveQuests and G.GetAvailableQuests) then return end
	if G.SelectActiveQuest then
		for _, info in ipairs(G.GetActiveQuests() or {}) do
			local q = legible(info.questID)
			if q and legible(info.isComplete) and quienEntrega(q, info.frequency, info.repeatable) then
				G.SelectActiveQuest(q)
				return
			end
		end
	end
	if not G.SelectAvailableQuest then return end
	for _, info in ipairs(G.GetAvailableQuests() or {}) do
		local q = legible(info.questID)
		if q and not legible(info.isIgnored) and quienToma(q, info.frequency, info.isTrivial, info.repeatable) then
			if llenaYAvisa() then return end -- 1.3.7
			G.SelectAvailableQuest(q)
			return
		end
	end
end

---------------------------------------------------------------------------
-- 1.2.8: Elegir la recompensa
---------------------------------------------------------------------------
-- Con varias recompensas para elegir (QUEST_COMPLETE), Alfa marca la mejor
-- para ti: la mayor mejora que tu clase puede usar comparada con lo que
-- llevas puesto (Alfa.Gear, por el orden del motor: QoL.Rewards.Rank) y, sin
-- mejoras, la que más vale al venderla. Una huella sobre su botón y, bajo la
-- ventana, «Alfa te recomienda: X». Solo se ve: nunca elige por ti (eso es
-- «Tomar la mejor recompensa» del motor, si la enciendes). Los botones de
-- recompensa no son seguros; nada se toca en ellos más que su marca.
-- Ajuste comodidades.recompensa (de fábrica, encendido).

N.Fabrica(M.ID, { recompensa = true })

local K = N.Kit
local REINTENTOS, ESPERA = 4, 0.4
local ANCHO_LINEA = 300
local rec = { marca = nil, linea = nil, turno = 0 }

local function recompensaEncendida()
	return N.Ajuste(M.ID .. ".recompensa") ~= false and not (N.Oculto and N.Oculto())
end

local function panelRecompensas()
	local f = (QuestInfoFrame and QuestInfoFrame.rewardsFrame) or rawget(_G, "QuestInfoRewardsFrame")
	if not (f and type(f.RewardButtons) == "table") then return nil end
	if f.IsShown and not f:IsShown() then return nil end
	return f
end

local function botonDe(i)
	local f = panelRecompensas()
	if not f then return nil end
	for _, b in pairs(f.RewardButtons) do
		if b and b.type == "choice" and (b.objectType == nil or b.objectType == "item") and b.IsShown and b:IsShown()
			and b.GetID and b:GetID() == i then
			return b
		end
	end
	return nil
end

-- Sin el motor: cada opción por su precio de venta (sin saber de mejoras).
local function opcionesPropias()
	local n = GetNumQuestChoices and num(GetNumQuestChoices()) or 0
	local lista, completa = {}, true
	local info = (C_Item and C_Item.GetItemInfo) or rawget(_G, "GetItemInfo")
	for i = 1, n do
		local link = GetQuestItemLink and legible(GetQuestItemLink("choice", i))
		local cuenta = GetQuestItemInfo and select(3, GetQuestItemInfo("choice", i))
		local precio
		if link and type(info) == "function" then
			local ok, r = pcall(function() return select(11, info(link)) end)
			precio = ok and tonumber(legible(r)) or nil
		end
		if not (link and precio) then completa = false end
		local pila = num(cuenta) > 0 and num(cuenta) or 1
		lista[i] = { index = i, link = link, count = pila, value = (precio or 0) * pila }
	end
	return lista, completa
end

local function ordenPropio(lista)
	local orden = {}
	for i = 1, #lista do orden[i] = lista[i] end
	table.sort(orden, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		return a.index < b.index
	end)
	local out = {}
	for i = 1, #orden do out[i] = orden[i].index end
	return out, "value"
end

-- -> índice de la mejor, "upgrade" | "value"; nil, "esperar" (faltan datos)
-- 1.5.0: con Recompensas.lua (el juicio de equipo de Alfa, N.Equipo).
local function laMejor()
	local R = M.Recompensas
	local lista, completa, orden, por
	if R and type(R.Leer) == "function" and type(R.Ordenar) == "function" then
		local ok, l, c = pcall(R.Leer, false)
		if ok and type(l) == "table" then
			lista, completa = l, c
			if completa and #lista >= 2 then
				local okR, o, r = pcall(R.Ordenar, lista)
				if okR and type(o) == "table" then orden, por = o, r end
			end
		end
	end
	if not lista then
		lista, completa = opcionesPropias()
		if completa and #lista >= 2 then orden, por = ordenPropio(lista) end
	end
	if #lista < 2 then return nil end
	if not completa then return nil, "esperar" end
	if not (orden and orden[1]) then return nil end
	-- Sin mejoras ni precios (todo vale 0): nada que recomendar.
	if por ~= "upgrade" then
		local alguno = false
		for _, c in ipairs(lista) do if (c.value or 0) > 0 then alguno = true end end
		if not alguno then return nil end
	end
	return orden[1], por
end

local function ocultarRecompensa()
	rec.turno = rec.turno + 1
	rec.mejor, rec.por = nil, nil
	if rec.marca then rec.marca:Hide() end
	if rec.linea then rec.linea:Hide() end
end

local function marcaEn(b)
	local m = rec.marca
	if not m then
		m = CreateFrame("Frame", nil, b)
		m:SetSize(18, 18)
		m.Fondo = K.Plano(m, "fondo", "BACKGROUND")
		m.Fondo:SetAllPoints()
		m.Fondo:SetAlpha(0.85)
		m.Icono = K.Icono(m, "ic-huella", 12, "acento")
		m.Icono:SetPoint("CENTER", m, "CENTER", 0, 0)
		rec.marca = m
	end
	m:SetParent(b)
	m:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
	m:ClearAllPoints()
	m:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	m:Show()
	return m
end

local function lineaBajo(nombre, por)
	local f = rec.linea
	if not f then
		f = CreateFrame("Frame", nil, K.Raiz())
		f:SetFrameStrata("MEDIUM")
		f:SetSize(ANCHO_LINEA, 44)
		f.caja = K.Caja(f, { fondo = "panel", borde = "acento", corte = K.CORTE.control })
		f.caja:Estilo({ alfaBorde = 0.6, alfaFondo = K.OPACIDAD.tarjeta })
		f.Icono = K.Icono(f, "ic-huella", 16, "acento")
		f.Icono:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -9)
		f.Titulo = K.Texto(f, "etiqueta", "texto")
		f.Titulo:SetWordWrap(true)
		f.Titulo:SetPoint("TOPLEFT", f, "TOPLEFT", 34, -9)
		f.Texto = K.Texto(f, "pequeno", "textoSuave")
		f.Texto:SetWordWrap(true)
		rec.linea = f
	end
	local tw = ANCHO_LINEA - 34 - 10
	K.Escribir(f.Titulo, string.format(L["Alfa te recomienda: %s"], nombre))
	K.Escribir(f.Texto, por == "upgrade" and L["Es una mejora para ti."] or L["Es la que más vale al venderla."])
	local y = 9 + K.Parrafo(f.Titulo, tw, 2)
	f.Texto:ClearAllPoints()
	f.Texto:SetPoint("TOPLEFT", f, "TOPLEFT", 34, -(y + 2))
	y = y + 2 + K.Parrafo(f.Texto, tw, 2)
	f:SetHeight(y + 9)
	f:ClearAllPoints()
	local q = rawget(_G, "QuestFrame")
	if q and q.IsShown and q:IsShown() then
		f:SetPoint("TOP", q, "BOTTOM", 0, -4)
	else
		-- 1.4.1: sin la ventana de la misión, con los avisos (antes caía sobre la flecha).
		local an = K.AnclaAvisos and K.AnclaAvisos()
		if an then f:SetPoint("TOP", an, "BOTTOM", 0, -4) else f:SetPoint("TOP", UIParent, "TOP", 0, -140) end
	end
	f:Show()
	return f
end

local function nombreOpcion(i)
	local nombre = GetQuestItemInfo and legible((GetQuestItemInfo("choice", i)))
	if type(nombre) == "string" and nombre ~= "" then return nombre end
	return string.format(L["la opción %d"], i)
end

-- -> índice marcado | nil
local function marcarRecompensa(intento, turno)
	if turno ~= rec.turno then return nil end
	if not recompensaEncendida() then ocultarRecompensa() return nil end
	local mejor, por = laMejor()
	if not mejor then
		if por == "esperar" and intento < REINTENTOS then
			N.Despues(ESPERA, function() M.Seguro(marcarRecompensa, intento + 1, turno) end)
		end
		return nil
	end
	local b = botonDe(mejor)
	if b then marcaEn(b) elseif rec.marca then rec.marca:Hide() end
	lineaBajo(nombreOpcion(mejor), por)
	rec.mejor, rec.por = mejor, por
	return mejor
end

local function alCompletarRecompensa()
	ocultarRecompensa()
	if not recompensaEncendida() then return end
	local n = GetNumQuestChoices and num(GetNumQuestChoices()) or 0
	if n < 2 then return end
	local turno = rec.turno
	-- La ventana del juego pinta sus botones al abrirse: un momento después.
	N.Despues(0.05, function() M.Seguro(marcarRecompensa, 0, turno) end)
end

N.Evento("QUEST_FINISHED", function() ocultarRecompensa() end)
N.Evento("QUEST_DETAIL", function() ocultarRecompensa() end)
N.Evento("QUEST_PROGRESS", function() ocultarRecompensa() end)
N.AlConectar(function()
	local q = rawget(_G, "QuestFrame")
	if q and q.HookScript then q:HookScript("OnHide", function() ocultarRecompensa() end) end
end)

-- Ajustes > Misiones: junto a lo demás de las misiones.
do
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = M.PestanaMisiones(),
		section = L["Recompensas"], controls = {
			{ kind = "toggle", key = M.ID .. ".recompensa", label = L["Marcar la mejor recompensa para ti"],
				help = L["Una huella sobre la mejor para tu clase (o la que más vale al venderla) y «Alfa te recomienda». Nunca elige por ti."],
				search = "quest reward, best reward, upgrade, choose reward" },
		} })
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function evento(fn)
	return function() M.Seguro(fn) end
end

N.Evento("QUEST_DETAIL", evento(alDetalle))
N.Evento("QUEST_PROGRESS", evento(alProgreso))
N.Evento("QUEST_COMPLETE", evento(alCompletar))
N.Evento("QUEST_COMPLETE", evento(alCompletarRecompensa))
N.Evento("QUEST_GREETING", evento(alSaludo))
N.Evento("GOSSIP_SHOW", evento(alDialogo))

-- Para pruebas.
M.Misiones = { Detalle = alDetalle, Progreso = alProgreso, Completar = alCompletar, Saludo = alSaludo, Dialogo = alDialogo, Dejadas = dejadas,
	SoloRuta = soloRuta, EnRuta = enRuta, QuienToma = quienToma, QuienEntrega = quienEntrega,
	-- 1.2.8: la recompensa recomendada
	Recompensa = alCompletarRecompensa, LaMejor = laMejor, Rec = rec, CierraOtras = cierraOtras,
	MarcarRecompensa = function() ocultarRecompensa() return marcarRecompensa(0, rec.turno) end }
