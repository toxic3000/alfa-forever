-- Alfa - Rutas: «¡Lista para entregar!», tu misión terminada con la flecha a un clic (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Cuando terminas lo que pide una misión que tu guía no va a entregar (la
-- tomaste por tu cuenta, te la compartieron, la guía ya pasó por ahí), Alfa
-- te avisa una vez: «Pieles de jabalí: se entrega con Gornek», con
-- «Llévame a entregarla» (la flecha a quien la recibe, IrMision.lua) y, con
-- 2 o más listas, «Vuelta a entregar». Las que tu guía sí entrega no se
-- avisan: la guía ya te lleva (AlfaRuta.EsDeMiRuta).
--
-- Solo lo que acaba de pasar: al entrar al juego, en un /reload o tras una
-- pantalla de carga, las primeras lecturas solo aprenden tu registro (el
-- juego llena sus cuentas tarde). En combate espera a que salgas. Aquí no se
-- lee el Codex: el nombre de quien la recibe sale de lo que ya se sabe.
--
-- 1.7.7 (mejora 6, una sola voz): en «Tranquilo» no hay aviso (te lo dice la línea de tu chat, PartyChat.lua);
-- fuera, el aviso lleva yaEnChat si su línea ya salió en tu chat (para no repetirlo en la campanita).
--
--   La.Revisar()   lee tu registro y avisa lo nuevo
--   La.Listas() -> { [qid] = true }   las listas que conoce
-- 1.8.5: con el recuadro a la vista, en vez de un aviso es su línea (Lineas.lua, La.Linea).
-- Ajuste: rutas.avisoLista (de fábrica, sí).

local ADDON, M = ...
local L, N = M.L, M.N
local La = {}
M.ListaAviso = La

N.Fabrica(M.ID, { avisoLista = true })

local type, ipairs, pairs, tonumber = type, ipairs, pairs, tonumber
local format, concat = string.format, table.concat

local ASENTAR = 5 -- segundos tras entrar en los que solo se aprende

local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function ahora() return GetTime and GetTime() or 0 end

local listas = {}
local aprendiendoHasta = 0
local conocido = false

function La.Listas() return listas end

local function deMiRuta(qid)
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.EsDeMiRuta) == "function" then
		local ok, si = pcall(R.EsDeMiRuta, qid, "turnin")
		return ok and si and true or false
	end
	return false
end

local function cuantasListas()
	local n = 0
	for _ in pairs(listas) do n = n + 1 end
	return n
end

-- 1.8.5: ¿sigue alguna de esas listas sin entregar? (lo usan el aviso y la línea del recuadro)
local function siguenListas(ids)
	local Cp = CP()
	for _, qid in ipairs(ids) do if Cp.EnMision(qid) and Cp.ListaParaEntregar(qid) then return true end end
	return false
end

function La.ALaVista() return M.Lineas ~= nil and M.Lineas.ALaVista() end

-- 1.8.5: la línea del recuadro: «<misión> está lista» con «Llévame a entregarla», o «N misiones listas» con
-- «Entregar lo listo». Se va sola cuando ya no queda ninguna por entregar.
function La.Linea(quedan)
	local Ln, Ir = M.Lineas, M.IrMision
	if not Ln then return false end
	local d
	if #quedan == 1 then
		local qid = quedan[1]
		d = { tono = "exito", icono = "ic-misiones", clave = "lista:" .. tostring(qid),
			titulo = format(L["%s está lista"], M.Citar(M.TituloMision(qid))) }
		if Ir then d.uno = { L["Llévame a entregarla"], function() Ir.Ir(qid) end, L["Entregar"] } end
	else
		d = { tono = "exito", icono = "ic-misiones", clave = "lista:" .. tostring(quedan[1]),
			titulo = format(L["%d misiones listas para entregar"], #quedan),
			uno = { L["Entregar lo listo"], function() M.EntregarListas() end, L["Entregar"] } }
	end
	return Ln.Poner("lista", d, function() return siguenListas(quedan) end)
end

local function avisar(nuevas)
	local Cp = CP()
	local quedan = {}
	for _, qid in ipairs(nuevas) do
		if Cp.ListaParaEntregar(qid) and not deMiRuta(qid) then quedan[#quedan + 1] = qid end
	end
	if #quedan == 0 then return end
	-- 1.7.3: alguien nuevo la ve una vez (el mismo apunte que el renglón de tu chat: PartyChat.lua)
	local Cg = AlfaBase.ChatGrupo
	-- 1.7.7 (mejora 6): ¿su línea ya salió (o viene en camino: la línea espera 3 s y este aviso 0,8 s) en tu chat?
	local yaEnChat = true
	for _, qid in ipairs(quedan) do
		if not (Cg and Cg.DichaEnChat and Cg.DichaEnChat(qid)) then yaEnChat = false break end
	end
	-- Una sola voz: en «Tranquilo» te lo dice solo la línea de tu chat (antes el aviso iba además a la campanita).
	-- Va ANTES de ListaDeMas: esa anota «ya la vio» y la línea de tu chat se callaría (el novato no sabría nada).
	-- Si la línea no sale (en banda no se escucha el registro), el aviso sí.
	if yaEnChat and N.Tranquilo and N.Tranquilo() then return end
	if Cg and Cg.ListaDeMas and Cg.ListaDeMas(true) then return end
	-- 1.8.5: con el recuadro a la vista, la misión lista es UNA línea suya (se queda hasta que la entregas; con la X se
	-- va). Antes era un aviso que 3 de 4 veces se fue solo sin que lo tocaras. Con 2 o más, si ya lo dice «Tienes N
	-- misiones listas» (Vuelta.lua), no se dice dos veces.
	if La.ALaVista() then
		if #quedan >= 2 and M.Vuelta and M.Vuelta.Aviso and M.Vuelta.Aviso() then return end
		La.Linea(quedan)
		return
	end
	-- Fuera de Tranquilo se queda el aviso (trae «Llévame a entregarla») con yaEnChat: al irse solo no pasa a la
	-- campanita (Momentos.lua).
	local Ir = M.IrMision
	local acciones = {}
	local titulo, texto
	if #quedan == 1 then
		local qid = quedan[1]
		local cita = M.Citar(M.TituloMision(qid))
		local p = Ir and Ir.Punto(qid, nil, true)
		titulo = L["¡Lista para entregar!"]
		texto = p and p.nombre and format(L["%s: se entrega con %s."], cita, p.nombre)
			or format(L["%s ya tiene todo lo que pide."], cita)
		if Ir then acciones[1] = { texto = L["Llévame a entregarla"], alClic = function() Ir.Ir(qid) end } end
	else
		local nombres = {}
		for i, qid in ipairs(quedan) do
			if i > 3 then break end
			nombres[#nombres + 1] = M.Citar(M.TituloMision(qid))
		end
		titulo = format(L["%d misiones listas para entregar"], #quedan)
		texto = concat(nombres, ", ") .. (#quedan > 3 and "…" or "")
	end
	local total = cuantasListas()
	if total >= 2 and N.Ajuste(M.ID .. ".vueltaEntregar") ~= false then
		acciones[#acciones + 1] = { texto = format(L["Entregar lo listo (%d)"], total), alClic = function() M.EntregarListas() end }
	end
	M.Aviso(titulo, texto, { icono = "ic-misiones", tono = "exito", acciones = acciones, prioridad = 3, caduca = 120,
		yaEnChat = yaEnChat or nil, -- 1.7.7 (6): ya lo leíste en tu chat
		sirve = "rutas.listas", dato = quedan, -- 1.7.2 (36): mientras alguna siga sin entregar
		suceso = "rutas.lista." .. tostring(quedan[1]) })
end

N.SirveSi("rutas.listas", siguenListas)

function La.Revisar()
	local Cp = CP()
	if not (Cp and Cp.MisionesDelDiario and Cp.ListaParaEntregar) then return end
	local ya = {}
	for _, qid in ipairs(Cp.MisionesDelDiario() or {}) do
		if Cp.ListaParaEntregar(qid) then ya[qid] = true end
	end
	local nuevas = {}
	local aprender = not conocido or ahora() < aprendiendoHasta
	if not aprender then
		for qid in pairs(ya) do
			if not listas[qid] then nuevas[#nuevas + 1] = qid end
		end
	end
	listas = ya
	conocido = true
	if #nuevas == 0 or N.Ajuste(M.ID .. ".avisoLista") == false then return end
	table.sort(nuevas)
	if enCombate() and N.FueraDeCombate then
		N.FueraDeCombate("rutas.listaAviso", function() avisar(nuevas) end)
	else
		avisar(nuevas)
	end
end

local function pronto() if N.Una then N.Una("rutas.listaAviso", 0.8, La.Revisar) else La.Revisar() end end

-- 1.4.9 (O29): el registro de misiones, una vez por ráfaga y solo si cambió.
M.AlDiario("listaAviso", pronto)

N.Evento("PLAYER_ENTERING_WORLD", function()
	aprendiendoHasta = ahora() + ASENTAR
	pronto()
end)
