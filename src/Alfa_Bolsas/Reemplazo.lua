-- Alfa - Bolsas: la ventana de Alfa en lugar de las bolsas y el banco de
-- Blizzard. GPL-3.0.
--
-- Sin reemplazar funciones de Blizzard (eso contamina): todo es
-- hooksecurefunc, que corre después de la función original sin tocarla.
--
--   * Las teclas y botones de las bolsas (B, Mayús+B, la tecla de cada bolsa,
--     los botones de la barra) llaman ToggleAllBags / ToggleBackpack /
--     ToggleBag; los comerciantes, el correo y las ventanas que abren las
--     bolsas, OpenAllBags(marco) / CloseAllBags(marco); las alertas de
--     botín, OpenBag. Cada una se sigue después de que corre: una pulsación
--     puede llamar varias anidadas (ToggleAllBags llama OpenBackpack, que llama
--     ToggleBackpack...), y la de afuera es la última en llegar, así que dentro
--     de un mismo cuadro manda la última, aplicada al estado del principio, y
--     la ventana cambia una sola vez, al cuadro siguiente.
--   * CloseAllBags(marco) solo cierra si ese marco las abrió (como Blizzard).
--   * Las bolsas de Blizzard siguen abriéndose y cerrándose por dentro, pero
--     dentro de un marco oculto (SetParent): no se ven ni se
--     tocan. Se vuelven a ocultar si Blizzard las cambia de padre
--     (ContainerFrame_SetFullScreenFrame).
--   * El banco: BankFrame va al mismo marco oculto antes de abrirlo (si se
--     ocultara abierto, su OnHide cerraría la visita). La primera vez que un
--     personaje visita el banco con Alfa se muestra el de Blizzard (así compra
--     la primera pestaña, que es gratis); desde la siguiente, el de Alfa. Al
--     abrir el banco se abren también tus bolsas.
--   * No se reemplaza nada con la interfaz para mando (sus menús se
--     contaminan) ni si hay otro addon de bolsas activo (Compat.lua).

local ADDON, M = ...
local N, L = M.N, M.L
local D, V = M.Datos, M.Ventana

local type, pairs, ipairs, format = type, pairs, ipairs, string.format

local R = {}
M.Reemplazo = R

local OTROS = M.OTROS and M.OTROS.bolsas or {}

local conflicto -- carpeta del otro addon de bolsas, o false
function R.Conflicto()
	if conflicto == nil then
		conflicto = false
		local C = N.Cliente
		if C and C.HayAddon then
			for _, n in ipairs(OTROS) do
				local ok, si = pcall(C.HayAddon, n)
				if ok and si == true then
					conflicto = n
					break
				end
			end
		end
	end
	return conflicto or nil
end

function R.Mando()
	return N.MandoActivo and N.MandoActivo() == true or false
end

function R.Activo()
	return M.Get("reemplazar") and not R.Mando() and not R.Conflicto() and true or false
end

function R.BancoActivo()
	return R.Activo() and M.Get("banco") and true or false
end

---------------------------------------------------------------------------
-- Las bolsas de Blizzard, dentro de un marco oculto
---------------------------------------------------------------------------

local oculto = CreateFrame("Frame")
oculto:Hide()
local antes = setmetatable({}, { __mode = "k" }) -- marco -> { padre, estrato, nivel }

local function marcosBolsas()
	local t = {}
	local n = tonumber(NUM_CONTAINER_FRAMES) or 13
	for i = 1, math.max(n, 13) do
		local f = _G["ContainerFrame" .. i]
		if type(f) == "table" and f.SetParent then t[#t + 1] = f end
	end
	local c = _G.ContainerFrameCombinedBags
	if type(c) == "table" and c.SetParent then t[#t + 1] = c end
	return t
end

---------------------------------------------------------------------------
-- 1.4.5 (plan 1): el diario de la visita al banco. Cada toque de Alfa a
-- BankFrame (esconderlo, devolverlo, su estrato, su nivel, Raise) se anota
-- con la hora; si el juego bloquea C_Bank.PurchaseBankTab, el diagnóstico
-- (R.Diagnostico) dice qué estaba tocado y va a /alfa errores. Solo se anota:
-- nada de esto toca el marco.
---------------------------------------------------------------------------
local TOPE_TOQUES = 12
local diario = { toques = {} }  -- la visita de ahora (o la última)
local antesDeVisita = {}        -- toques desde que cerró la visita anterior
local ultimoDiag                -- el último diagnóstico (texto) | nil

local function esBanco(f) return f ~= nil and f == rawget(_G, "BankFrame") end

local function tocar(que)
	local l = D.BancoAbierto() and diario.toques or antesDeVisita
	if #l >= TOPE_TOQUES then table.remove(l, 1) end
	l[#l + 1] = que
end
R.Tocar = tocar

local function esconder(f)
	if not (f and f.GetParent) or f:GetParent() == oculto then return end
	antes[f] = antes[f] or { f:GetParent(), f:GetFrameStrata(), f:GetFrameLevel() }
	f:SetParent(oculto)
	if esBanco(f) then tocar("SetParent(oculto)") end
end

-- 1.4.3: su estrato y su nivel, solo si cambiaron (cada toque de Alfa a un
-- marco del juego es uno menos).
local function restaurar(f, a)
	if a and a[2] and f.GetFrameStrata and f:GetFrameStrata() ~= a[2] then
		f:SetFrameStrata(a[2])
		if esBanco(f) then tocar("SetFrameStrata") end
	end
	if a and a[3] and f.GetFrameLevel and f:GetFrameLevel() ~= a[3] then
		f:SetFrameLevel(a[3])
		if esBanco(f) then tocar("SetFrameLevel") end
	end
end

local function devolver(f)
	local a = antes[f]
	if not (a and f.GetParent) or f:GetParent() ~= oculto then return end
	-- Un marco que Blizzard cree abierto se cierra antes, con su padre oculto,
	-- para que al volver no se muestre de golpe.
	if f:IsShown() then f:Hide() end
	f:SetParent(a[1] or UIParent)
	if esBanco(f) then tocar("SetParent(suyo)") end
	restaurar(f, a)
end

local function algunaVisible(lista)
	for _, f in ipairs(lista) do
		if f:IsVisible() and f:GetParent() ~= oculto then return true end
	end
	return false
end

local pendiente = false
local bancoTomado = false

-- El banco se toma si ya lo visitó con Alfa (o el juego dice que tiene
-- pestañas compradas) y no está abierto ahora.
local function bancoListo()
	local r = D.Actual()
	if r and r.bancoVisto then return true end
	local B = C_Bank
	local tipo = Enum and Enum.BankType and Enum.BankType.Character
	if B and B.FetchNumPurchasedBankTabs and tipo then
		local n = M.Num(M.Llamar(B.FetchNumPurchasedBankTabs, tipo))
		if n and n > 0 then return true end
	end
	return false
end

function R.Aplicar()
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate(R.Aplicar)
		return
	end
	local lista = marcosBolsas()
	if R.Activo() then
		-- Las de Blizzard abiertas a la vista: se espera a que se cierren.
		if algunaVisible(lista) then
			if not pendiente then
				pendiente = true
				M.Luego(1, function()
					pendiente = false
					R.Aplicar()
				end)
			end
		else
			for _, f in ipairs(lista) do esconder(f) end
		end
	else
		for _, f in ipairs(lista) do devolver(f) end
	end
	local bank = _G.BankFrame
	if type(bank) == "table" and bank.SetParent and not D.BancoAbierto() then
		-- 1.4.3: con «el banco del juego» pedido, la siguiente visita es la del
		-- juego sin ningún toque: BankFrame vuelve a su padre y no se esconde.
		if R.BancoActivo() and bancoListo() and not R.JuegoPedido() then
			if not bank:IsVisible() then
				esconder(bank)
				bancoTomado = true
			end
		elseif bancoTomado then
			devolver(bank)
			bancoTomado = false
		end
	end
end

function R.BancoTomado() return bancoTomado end

---------------------------------------------------------------------------
-- 1.7.1: en pelea abren las bolsas de Alfa, como siempre. Lo de abajo (1.5.0) queda solo
-- por si el juego protegiera las casillas en vivo (Botones.lua, B.Protegidas): entonces no
-- dejaría mostrar ni ocultar la ventana que las lleva dentro en pelea. Si está cerrada al empezar, las bolsas del juego
-- vuelven a su lugar (PLAYER_REGEN_DISABLED: justo antes del candado) y la tecla B
-- abre las del juego, con sus objetos a un clic; al terminar, si quedaron abiertas,
-- se cambian por la ventana de Alfa. Solo si ninguna del juego se cree abierta (así
-- Alfa no tiene que cerrar ninguna: nada de Alfa corre dentro de su OnHide).
---------------------------------------------------------------------------
local delJuegoEnPelea = false
function R.DelJuegoEnPelea() return delJuegoEnPelea end

local function algunaAbierta(lista)
	for _, f in ipairs(lista) do
		if f.IsShown and f:IsShown() then return true end
	end
	return false
end

N.Evento("PLAYER_REGEN_DISABLED", function()
	if delJuegoEnPelea or not R.Activo() or V.BolsasVisibles() or not M.Botones.Protegidas() then return end
	local lista = marcosBolsas()
	if algunaAbierta(lista) then return end
	for _, f in ipairs(lista) do devolver(f) end
	delJuegoEnPelea = true
end)

-- Al terminar: si las del juego quedaron abiertas, las cierra el jugador (Alfa nunca
-- las oculta: su OnHide correría con la mancha de Alfa); mientras, la tecla B sigue
-- siendo suya. Ya cerradas, vuelven al marco oculto (sin estar a la vista, nada de
-- ellas corre).
local function soltarLasDelJuego()
	if not delJuegoEnPelea or (InCombatLockdown and InCombatLockdown()) then return end
	local lista = marcosBolsas()
	if algunaVisible(lista) then
		M.Luego(1, soltarLasDelJuego)
		return
	end
	delJuegoEnPelea = false
	if R.Activo() then R.Aplicar() end
end
N.Evento("PLAYER_REGEN_ENABLED", soltarLasDelJuego)
-- 1.6.2 (bug de Toxic: las bolsas «dejan de funcionar» hasta recargar): si el fin de la pelea no llegó (una
-- pantalla de carga en plena pelea), la tecla B se quedaba con las bolsas del juego para siempre.
if N.Destrabar then
	N.Destrabar("bolsas.pelea", function()
		return delJuegoEnPelea and not (InCombatLockdown and InCombatLockdown()) and not algunaVisible(marcosBolsas())
	end, soltarLasDelJuego)
end

-- Para comprar otra casilla (C_Bank.PurchaseBankTab es restringida y solo la
-- llama el juego): el banco de Blizzard abierto vuelve a la vista sin cerrar
-- la visita (no se oculta: su OnHide la cerraría) y el jugador usa su botón.
-- Al cerrar el banco, R.Aplicar lo vuelve a tomar. -> true si queda a la vista.
-- 1.4.3 (bug de Toxic: «se solapan las pestañas y no puedes comprarla»): la
-- ventana de banco de Alfa se quedaba encima del banco del juego, en el mismo
-- lugar. Ahora se esconde sin cerrar la visita, las bolsas de Alfa se apartan
-- si le caen encima y Alfa no lo vuelve a tomar en esta visita.
local visitaJuego = false -- esta visita es con el banco del juego a la vista
local visitaLimpia = false -- ... y empezó sin ningún toque de Alfa (gasta el pedido)
function R.VisitaJuego() return visitaJuego and D.BancoAbierto() and true or false end

local function bancoJuego()
	local bank = rawget(_G, "BankFrame")
	return type(bank) == "table" and bank.GetParent and bank or nil
end

-- Las ventanas de Alfa, fuera del rectángulo del banco del juego.
local function apartar()
	local bank = bancoJuego()
	if bank and bank:IsVisible() and V.ApartarDe then V.ApartarDe(bank) end
end
R.Apartar = apartar

function R.SoltarBanco()
	if InCombatLockdown and InCombatLockdown() then return false end
	local bank = bancoJuego()
	if not bank then return false end
	-- 1.5.0 (bug del juego real, «Alfa_Bolsas se ha bloqueado de una acción...»): el
	-- banco del juego abierto dentro del marco oculto nunca vuelve a la vista desde
	-- Alfa. Al cambiarlo de padre aparecía y su OnShow (elige la pestaña:
	-- BankPanel.bankType) corría con la mancha de Alfa_Bolsas; el clic derecho en
	-- cualquier objeto lee BankFrame:GetActiveBankType() antes de
	-- C_Container.UseContainerItem, así que usar una poción quedaba prohibido hasta
	-- /reload (y la compra de la casilla, bloqueada). Se pide la visita del juego.
	if bank:GetParent() == oculto and bank:IsShown() then return false end
	if bank:GetParent() == oculto then
		local a = antes[bank]
		bank:SetParent(a and a[1] or UIParent)
		tocar("SetParent(suyo)")
		restaurar(bank, a)
		bancoTomado = false
	end
	if D.BancoAbierto() then
		visitaJuego = true
		diario.soltado = true
	end
	-- La ventana de banco de Alfa, fuera (sin cerrar la visita).
	if V.OcultarBanco then V.OcultarBanco() end
	apartar()
	if bank.Raise and bank:IsVisible() then
		pcall(bank.Raise, bank)
		tocar("Raise")
	end
	return bank:IsVisible() and true or false
end

---------------------------------------------------------------------------
-- 1.4.3: «Usar el banco del juego». C_Bank.PurchaseBankTab es restringida: si
-- el juego la bloquea (ADDON_ACTION_BLOCKED) por algo de Alfa, la visita
-- siguiente sale el banco del juego sin ningún toque de Alfa (R.Aplicar lo
-- devuelve a su padre con el banco cerrado). Se pide por personaje y se gasta
-- con esa visita (o al comprar): luego todo vuelve a la normalidad.
--   R.JuegoPedido() -> bool ;  R.UsarJuego(si, porque) ;  R.PedirJuego() (el botón)
---------------------------------------------------------------------------

function R.JuegoPedido()
	local r = D.Actual()
	return r and r.bancoJuego and true or false
end

function R.UsarJuego(si, porque)
	local r = D.Actual()
	if not r then return false end
	r.bancoJuego = si and (porque or "pedido") or nil
	if not D.BancoAbierto() then R.Aplicar() end
	M.Avisar("COMPRA")
	return true
end

local function decir(titulo, texto, o)
	local K = N.Kit
	if K and K.Aviso then
		local a = { id = "bolsas.bancoJuego", pedido = true, importante = true, icono = "ic-oro", tono = (o and o.tono) or "acento",
			duracion = (o and o.duracion) or 12, titulo = titulo, texto = texto, lya = false }
		K.Aviso(a)
	else
		N.Imprimir(titulo .. " " .. texto)
	end
end
R.Decir = decir

local VOLVER = L["Cierra el banco y vuelve a hablar con el banquero: esta vez sale el banco del juego, sin Alfa de por medio."]

-- El botón «Banco del juego» y /alfa banco juego.
function R.PedirJuego()
	if D.BancoAbierto() then
		R.UsarJuego(true, "pedido")
		if visitaJuego then
			decir(L["Ya tienes el banco del juego a la vista"], VOLVER)
		elseif R.SoltarBanco() then
			decir(L["Aquí está el banco del juego"], L["Si el juego no te deja comprar la casilla, no pasa nada:"] .. " " .. VOLVER)
		else
			-- 1.5.0: el banco de Alfa está abierto: el del juego sale en la visita siguiente
			-- (Alfa no lo hace aparecer: R.SoltarBanco).
			decir(L["El banco del juego te espera"], VOLVER)
		end
		return true
	end
	if R.JuegoPedido() then
		decir(L["El banco del juego te espera"], L["La próxima vez que hables con un banquero sale el banco del juego, sin Alfa de por medio. Después vuelve el de Alfa."])
		return true
	end
	R.UsarJuego(true, "pedido")
	decir(L["El banco del juego te espera"], L["La próxima vez que hables con un banquero sale el banco del juego, sin Alfa de por medio. Después vuelve el de Alfa."])
	return true
end

-- 1.4.5 (plan 1): qué estaba tocado cuando el juego bloqueó la compra.
-- -> texto de una línea (sin nombres de personaje ni reino)
function R.Diagnostico(addon, evento)
	local bank = bancoJuego()
	local partes = {}
	partes[#partes + 1] = "culpa=" .. (type(addon) == "string" and addon ~= "" and addon or "?")
	if evento then partes[#partes + 1] = tostring(evento) end
	partes[#partes + 1] = "visita=" .. (diario.juego and "juego" or "alfa") .. (diario.limpia and "/limpia" or "")
	partes[#partes + 1] = "alAbrir=" .. (diario.padreOculto and "oculto" or "suyo")
	partes[#partes + 1] = "pedido=" .. tostring(diario.pedido or "no")
	if diario.soltado then partes[#partes + 1] = "soltado" end
	if bank then
		partes[#partes + 1] = "ahora=" .. (bank:GetParent() == oculto and "oculto" or "suyo")
		local a = antes[bank]
		if a and a[2] and bank.GetFrameStrata and bank:GetFrameStrata() ~= a[2] then partes[#partes + 1] = "estrato=" .. tostring(bank:GetFrameStrata()) end
	end
	local function lista(l) return #l > 0 and table.concat(l, ",") or "ninguno" end
	partes[#partes + 1] = "toques=" .. lista(diario.toques)
	if #(diario.previos or {}) > 0 then partes[#partes + 1] = "antes=" .. lista(diario.previos) end
	local n = 0
	for _, f in ipairs(marcosBolsas()) do if f:GetParent() == oculto then n = n + 1 end end
	partes[#partes + 1] = "bolsasOcultas=" .. n
	if InCombatLockdown and InCombatLockdown() then partes[#partes + 1] = "combate" end
	if R.Mando() then partes[#partes + 1] = "mando" end
	local ventana = rawget(_G, "AlfaBolsasBanco")
	if type(ventana) == "table" and ventana.IsShown and ventana:IsShown() then partes[#partes + 1] = "ventanaAlfa" end
	return table.concat(partes, " ")
end
function R.UltimoDiagnostico() return ultimoDiag end

-- El juego bloqueó la compra de una casilla.
local function bloqueado(evento, addon, funcion)
	if issecretvalue and (issecretvalue(addon) or issecretvalue(funcion)) then return end
	if type(funcion) ~= "string" or not funcion:find("PurchaseBankTab", 1, true) then return end
	-- 1.4.5: a /alfa errores, con lo que estaba tocado (una vez por visita).
	if not diario.anotado then
		diario.anotado = true
		local ok, texto = pcall(R.Diagnostico, addon, type(evento) == "string" and evento or nil)
		if ok and texto then
			ultimoDiag = texto
			if N.AnotarError then
				pcall(N.AnotarError, "Interface/AddOns/Alfa_Bolsas/Reemplazo.lua: el juego bloqueó PurchaseBankTab · " .. texto, nil)
			end
		end
	end
	R.UsarJuego(true, "bloqueo")
	decir(L["El juego no dejó comprar la casilla"], VOLVER, { tono = "aviso", duracion = 20 })
end
N.Evento("ADDON_ACTION_BLOCKED", bloqueado)
N.Evento("ADDON_ACTION_FORBIDDEN", bloqueado)

-- Casillas compradas al abrir: para saber si BANK_TABS_CHANGED fue una compra.
local compradasAlAbrir

local function compradasAhora()
	local c = D.Compra and D.Compra()
	return c and c.compradas or nil, c
end

N.Evento("BANK_TABS_CHANGED", function()
	M.Luego(0.1, function()
		local n, c = compradasAhora()
		if not (n and compradasAlAbrir and n > compradasAlAbrir) then return end
		compradasAlAbrir = n
		-- Comprada: la siguiente visita vuelve a la normalidad.
		local r = D.Actual()
		if r then r.bancoJuego = nil end
		local texto = format(L["Tu banco ya tiene %d de %d casillas de bolsa. Pon una bolsa en la nueva y listo."], n, c.maximo or n)
		decir(L["¡Casilla comprada!"], texto, { tono = "exito" })
	end)
end)

---------------------------------------------------------------------------
-- Seguir a las funciones de las bolsas
---------------------------------------------------------------------------

local QUE = {
	ToggleAllBags = "alternar", ToggleBackpack = "alternar", ToggleBag = "alternar",
	OpenAllBags = "abrir", OpenAllBagsMatchingContext = "abrir", OpenBackpack = "abrir", OpenBag = "abrir",
	CloseAllBags = "cerrar", CloseBackpack = "cerrar",
}

local rafaga, inicio, deseado, programado
local abiertaPor -- nombre del marco que abrió las bolsas (OpenAllBags(marco)), o nil

local function aplicarDeseado()
	programado = false
	rafaga = nil -- lo que llegue después es otra pulsación
	if deseado == nil then return end
	local si = deseado
	deseado = nil
	if si ~= V.BolsasVisibles() then V.MostrarBolsas(si) end
end

local function nombreDe(marco)
	if type(marco) == "table" and marco.GetName then
		local ok, n = pcall(marco.GetName, marco)
		if ok and type(n) == "string" then return n end
	end
	return nil
end

local function seguir(que, cual, marco)
	if not R.Activo() then return end
	-- 1.5.0: en pelea manda el juego con sus bolsas (ver «bolsas en pelea» arriba).
	if delJuegoEnPelea then return end
	local ahora = GetTime and GetTime() or 0
	if rafaga ~= ahora then
		rafaga = ahora
		inicio = V.BolsasVisibles()
		if deseado ~= nil then inicio = deseado end
	end
	if que == "alternar" then
		deseado = not inicio
		abiertaPor = nil
	elseif que == "abrir" then
		if (cual == "OpenAllBags" or cual == "OpenAllBagsMatchingContext") and not inicio then abiertaPor = nombreDe(marco) end
		deseado = true
	else
		if cual == "CloseAllBags" and marco ~= nil then
			local n = nombreDe(marco)
			if n ~= abiertaPor then return end
		end
		abiertaPor = nil
		deseado = false
	end
	if not programado then
		programado = true
		M.Luego(0, aplicarDeseado)
	end
end

for cual, que in pairs(QUE) do
	if type(_G[cual]) == "function" and hooksecurefunc then
		hooksecurefunc(cual, function(marco) seguir(que, cual, marco) end)
	end
end

-- Blizzard las devuelve a la pantalla completa: otra vez al marco oculto.
for _, cual in ipairs({ "ContainerFrame_SetFullScreenFrame", "ContainerFrame_ClearFullScreenFrame" }) do
	if type(_G[cual]) == "function" and hooksecurefunc then
		hooksecurefunc(cual, function()
			if R.Activo() then M.Luego(0, R.Aplicar) end
		end)
	end
end

-- La ventana se cerró por su cuenta (X, Escape): nadie la tiene abierta.
M.Escuchar("VENTANA_CERRADA", function(tipo)
	if tipo == "bolsas" then abiertaPor = nil end
end)

---------------------------------------------------------------------------
-- El banco
---------------------------------------------------------------------------

local ABIERTA_POR_BANCO = "AlfaBolsasBanco"

N.Evento("BANKFRAME_OPENED", function()
	compradasAlAbrir = compradasAhora()
	local bank = bancoJuego()
	-- 1.4.5 (plan 1): el diario de esta visita (lo de antes de abrir, aparte).
	diario = { toques = {}, previos = antesDeVisita, padreOculto = bank and bank:GetParent() == oculto or false,
		pedido = (D.Actual() or {}).bancoJuego }
	antesDeVisita = {}
	if not (bancoTomado and bank and bank:GetParent() == oculto) then
		-- 1.4.3: la visita es la del juego (la primera, el ajuste apagado o
		-- «el banco del juego» pedido): Alfa no lo toca; solo aparta sus ventanas.
		if bank and bank:IsShown() then
			visitaJuego, visitaLimpia = true, true
			diario.juego, diario.limpia = true, true
			M.Luego(0, apartar)
			M.Luego(0.3, apartar)
			if R.JuegoPedido() and R.Activo() then
				decir(L["Hoy es el banco del juego"], L["Compra tu casilla con su botón, sin Alfa de por medio. La próxima vez vuelve el banco de Alfa."])
			end
		end
		return
	end
	if not R.BancoActivo() then return end
	V.MostrarBanco(nil)
	if not V.BolsasVisibles() then
		abiertaPor = ABIERTA_POR_BANCO
		-- 1.9.0 (4): las bolsas se arman en el cuadro que sigue: armar las dos ventanas en el mismo evento eran 45 ms
		-- (BANKFRAME_OPENED); ahora son dos de la mitad. Si el banco se cerró entre tanto, no se abren.
		M.Luego(0, function()
			if abiertaPor ~= ABIERTA_POR_BANCO or V.BolsasVisibles() then return end
			V.Ventana("bolsas") -- (armar la ventana, en un cuadro; mostrarla, en el siguiente)
			M.Luego(0.02, function()
				if abiertaPor ~= ABIERTA_POR_BANCO or V.BolsasVisibles() then return end
				V.MostrarBolsas(true)
			end)
		end)
	end
end)

N.Evento("BANKFRAME_CLOSED", function()
	if abiertaPor == ABIERTA_POR_BANCO then
		abiertaPor = nil
		V.MostrarBolsas(false)
	end
	-- 1.4.3: la visita del juego terminó: el pedido se gasta y las ventanas de
	-- Alfa vuelven a su lugar.
	if visitaJuego then
		local r = D.Actual()
		if r and r.bancoJuego and visitaLimpia then r.bancoJuego = nil end
		visitaJuego, visitaLimpia = false, false
		if V.Recolocar then V.Recolocar() end
	end
	-- Después de la primera visita, el banco de Alfa toma el lugar del de Blizzard.
	M.Luego(0.5, R.Aplicar)
end)

N.AlConectar(function() M.Luego(0, R.Aplicar) end)

-- 1.4.5 (plan 1): lo que se confirma en el juego (/alfa confirmar).
if N.Confirmar then
	N.Confirmar("bolsas", {
		{ id = "casilla", area = L["Bolsas"], titulo = L["Comprar una casilla del banco"],
			texto = L["En el banco de Alfa toca «Comprar»; si el juego no te deja, cierra y vuelve a hablar con el banquero.\nFunciona si: la casilla se compra. Si no, copia lo que dice /alfa errores."] },
	})
end

---------------------------------------------------------------------------
-- Para otros módulos (Lya, Inicio...): abrir las bolsas sin tocar las de
-- Blizzard. Abrir las del juego desde código de Alfa (OpenAllBags,
-- ToggleAllBags) las deja contaminadas y el juego bloquea usar objetos desde
-- ellas; esas las abre el juego con un clic seguro (K.AbrirJuego("bolsas")).
--   AlfaBolsas.Activas() -> true si Alfa reemplaza las bolsas del juego
--   AlfaBolsas.Abrir()   -> true si abrió (o ya estaba abierta) la ventana de
--                           Alfa; false si las bolsas de Alfa están apagadas
--                           (con mando, otro addon de bolsas o el ajuste)
---------------------------------------------------------------------------
AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.Activas = function() return R.Activo() end
-- 1.4.5: el último diagnóstico de una compra de casilla bloqueada (texto) | nil.
AlfaBolsas.DiagnosticoBanco = function() return R.UltimoDiagnostico() end
-- Lo que se puede vender y cuánto vale, con el consejo de Comercio si está
-- (Sugerencias.lua): para el aviso de bolsas llenas de Inicio. 1.1.9.
--   -> cuántos, valor en cobre, "Lino ×12, Garra rota ×3 y 2 más"
AlfaBolsas.Venta = function()
	local S = M.Sugerencias
	if not (S and S.Estado) then return nil end
	local e = S.Estado()
	local lista = e.vender or {}
	return #lista, e.valorVenta or 0, S.Nombres and S.Nombres(lista, 3) or nil
end
AlfaBolsas.Abrir = function()
	if not R.Activo() then return false end
	V.MostrarBolsas(true)
	return true
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".reemplazar" or ruta == M.ID .. ".banco" or ruta == M.ID or ruta == "" then
		if not R.Activo() then V.MostrarBolsas(false) end
		R.Aplicar()
	end
end)
