-- Alfa - Núcleo: sondas de solo lectura de la 1.7.7 (las barras de acción y dos dudas del juego). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic (13/12): «a veces se bugean las barras de acción y no funcionan igual». En el código de Alfa no hay nada que
-- mueva, pagine o ligue las barras del juego (Comodidades/Barras.lua solo viste su arte, fuera de combate; las teclas
-- que Alfa toma prestadas son las de pescar, el mapa en una mazmorra, la del paso y el mando, y todas se sueltan antes
-- de una pelea), y su juego no guardó ningún bloqueo de Alfa desde la 1.6.1. Lo que el banco no puede ver (la
-- contaminación) se mira aquí, en su juego, sin tocar nada:
--
--   * La página de la barra principal. El juego la cambia solo (ActionBarController: actitud o forma, vehículo, página
--     a mano) poniendo el atributo «actionpage» de MainActionBar; si algo de un addon contamina ese camino, en pelea el
--     juego no deja ponerlo y la barra se queda en la página de antes: las teclas lanzan lo que no esperas. Un momento
--     después de cada cambio, Alfa compara la página que el juego quería (las mismas preguntas que él se hace) con la
--     que muestra la barra; si no coincide dos veces seguidas, lo anota.
--   * Tus teclas de las barras (ACTIONBUTTON1-12 y las de las barras extra): si al empezar una pelea alguna hace otra
--     cosa (una tecla prestada que no se soltó), lo anota, con lo que hacía.
-- Cada vez anota también lo que podría tener que ver: si era en pelea, la actitud, si el seguimiento del juego estaba
-- escondido (qol.hideQuestTracker lo esconde también en pelea), si las barras llevan el estilo de Alfa y si los avisos
-- rojos del combate están callados (qol.hideErrors: sin «no tienes ira» la tecla parece no hacer nada).
-- Lo anotado sale en /alfa confirmar («Tus barras de acción», callado: solo cuando ya vio algo), en /alfa errores (una
-- línea por sesión) y en tools/leer_juego.py.
--
-- Además, una duda de la 1.7.7 que solo el juego contesta (Frente T del plan; T3, las teclas de los botones del paso,
-- la mira Comodidades/Botones.lua con «recuadro.teclas»):
--   T9  nucleo.obsoletas    ¿el juego trae prendidas las funciones viejas (loadDeprecationFallbacks)?  (sola)
--
-- Revisión (1.7.7): lo que cuenta es la página del botón (ActionButton1.action: lo que lanza tu tecla); el atributo
-- solo se mira si el botón no dice nada. Las teclas se miran medio segundo después de empezar la pelea (Pesca suelta
-- las suyas en ese mismo PLAYER_REGEN_DISABLED, después de esta sonda) y nunca con una barra prestada del juego
-- (vehículo, control o la barra de reemplazo, que toman las teclas 1-12 a propósito).
--
--   N.SondaBarras.Revisar() -> "bien" | "desfase" | nil      (lo que hace un momento después de cada cambio)
--   N.SondaBarras.Teclas() -> { { tecla, accion, de }, ... }  las teclas de las barras que hoy hacen otra cosa
--   N.SondaBarras.Estado() -> lo guardado (N.Datos("sondas").barras)
-- Nada de esto escribe en el juego: solo lee (GetAttribute, .action, GetBindingKey/GetBindingAction, C_ActionBar).

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, ipairs, pairs, pcall, rawget, tostring, tonumber, format, ceil = type, ipairs, pairs, pcall, rawget, tostring, tonumber, string.format, math.ceil

local Sb = {}
N.SondaBarras = Sb

Sb.ESPERA = 0.5     -- s tras un cambio de barra: el juego ya puso la página
Sb.CONFIRMA = 1.5   -- s después, se mira otra vez: lo que sigue igual de mal se anota
Sb.BIEN = 20        -- cambios de barra sin ningún problema para decir «sí»
Sb.POR_PAGINA = 12

local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end
local function version() return tostring(N.version or "dev"):match("^(%d+%.%d+%.%d+)") or tostring(N.version or "dev") end
local function leer(v) if N.Leer then return N.Leer(v) end return v end
local function numero(v) if N.LeerNumero then return N.LeerNumero(v) end return tonumber(v) end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok then return nil end
	return leer(a), leer(b)
end

function Sb.Estado()
	local d = N.Datos("sondas")
	local b = type(d.barras) == "table" and d.barras or nil
	if not b or b.v ~= version() then
		b = { v = version(), n = 0, d = 0, teclas = 0 }
		d.barras = b
	end
	return b
end

---------------------------------------------------------------------------
-- La página: la que el juego quiere y la que se ve
---------------------------------------------------------------------------
local function barra() return rawget(_G, "MainActionBar") or rawget(_G, "MainMenuBar") end

-- Lo mismo que se pregunta ActionBarController_UpdateAll. -> página | nil (la barra del vehículo u otra: no se mira)
function Sb.Esperada()
	local CA = rawget(_G, "C_ActionBar")
	if type(CA) ~= "table" or type(CA.GetActionBarPage) ~= "function" then return nil end
	local function si(f) return llamar(CA[f]) == true end
	local OAB = rawget(_G, "OverrideActionBar")
	if type(OAB) == "table" and OAB.IsShown and OAB:IsShown() then return nil end
	local pagina = numero(llamar(CA.GetActionBarPage))
	if si("HasVehicleActionBar") then return numero(llamar(CA.GetVehicleBarIndex)) end
	if si("HasOverrideActionBar") then return numero(llamar(CA.GetOverrideBarIndex)) end
	if si("HasTempShapeshiftActionBar") then return numero(llamar(CA.GetTempShapeshiftBarIndex)) end
	if si("HasBonusActionBar") and pagina == 1 then return numero(llamar(CA.GetBonusBarIndex)) end
	return pagina
end

-- -> la página del atributo, la del primer botón (o nil)
function Sb.Vista()
	local b = barra()
	local attr = type(b) == "table" and b.GetAttribute and numero(llamar(b.GetAttribute, b, "actionpage")) or nil
	local boton = rawget(_G, "ActionButton1")
	local accion = type(boton) == "table" and numero(rawget(boton, "action")) or nil
	return attr, accion and ceil(accion / Sb.POR_PAGINA) or nil
end

local function contexto()
	local CA = rawget(_G, "C_ActionBar")
	local forma = numero(llamar(type(CA) == "table" and CA.GetBonusBarOffset or rawget(_G, "GetBonusBarOffset")))
	local seg = rawget(_G, "ObjectiveTrackerFrame")
	local oculto = type(seg) == "table" and seg.IsShown and not seg:IsShown() or nil
	local estilo = N.Ajuste and N.Ajuste("comodidades.barras") and true or nil
	-- (qol.hideErrors calla «no tienes ira», «fuera de alcance» y «aún no está lista»: la tecla parece no hacer nada)
	local callados = N.Ajuste and N.Ajuste("qol.hideErrors") and true or nil
	return { pelea = enPelea() or nil, forma = forma, seguimientoOculto = oculto and true or nil, estilo = estilo, errores = callados,
		t = time and time() or 0, cuando = date and date("%d/%m %H:%M") or "" }
end

local anotadoSesion = false
local primera = nil -- (lo de cuando se vio por primera vez: la pelea pudo terminar en el segundo y medio)
local sigue = nil   -- la página esperada del desfase que ya se anotó y no se ha arreglado (no se cuenta dos veces)
local function anotar(esperada, attr, boton)
	if sigue == esperada then return end
	sigue = esperada
	local b = Sb.Estado()
	b.d = (b.d or 0) + 1
	local c = contexto()
	if primera and primera.pelea then c.pelea = true end
	c.esperada, c.attr, c.boton = esperada, attr, boton
	b.ultima = c
	if not anotadoSesion and N.AnotarError then
		anotadoSesion = true
		N.AnotarError(format("Interface/AddOns/Alfa_Nucleo/SondasJuego.lua: la barra principal quedó en la página %s en vez de la %s (%s, actitud %s%s%s%s)",
			tostring(boton or attr), tostring(esperada), c.pelea and "en pelea" or "fuera de pelea", tostring(c.forma or 0),
			c.seguimientoOculto and ", seguimiento del juego escondido" or "", c.estilo and ", barras con el estilo de Alfa" or "",
			c.errores and ", avisos rojos callados" or ""), nil)
	end
	if N.Emitir then N.Emitir("ALFA_SONDA_BARRAS", "desfase") end
end

local function desfasada()
	local esperada = Sb.Esperada()
	if not esperada then return nil end
	local attr, boton = Sb.Vista()
	local vista = boton or attr -- (lo que lanza tu tecla es la casilla del botón)
	if vista == nil then return nil end
	if vista ~= esperada then return esperada, attr, boton end
	return false
end

function Sb.Revisar()
	local e = desfasada()
	if e == nil then return nil end
	local b = Sb.Estado()
	if e == false then
		b.n = (b.n or 0) + 1
		sigue = nil
		return "bien"
	end
	-- Dos veces seguidas: una transición del juego (la barra del vehículo que entra) no cuenta.
	primera = primera or contexto()
	if enPelea() then primera.pelea = true end
	N.Una("sondas.barras2", Sb.CONFIRMA, function()
		local e2, a2, b2 = desfasada()
		if e2 then
			Sb.Estado().n = (Sb.Estado().n or 0) + 1
			anotar(e2, a2, b2)
		elseif e2 == false then
			Sb.Estado().n = (Sb.Estado().n or 0) + 1
			sigue = nil
		end
		primera = nil
	end)
	return "desfase"
end

---------------------------------------------------------------------------
-- Las teclas de tus barras
---------------------------------------------------------------------------
local ACCIONES = {}
do
	local function de(prefijo, n) for i = 1, n do ACCIONES[#ACCIONES + 1] = prefijo .. i end end
	de("ACTIONBUTTON", 12)
	for barraN = 1, 7 do de("MULTIACTIONBAR" .. barraN .. "BUTTON", 12) end
end
Sb.ACCIONES = ACCIONES

-- El juego presta tus teclas 1-12 a otra barra (vehículo, control de una criatura, la barra de reemplazo): no se mira.
function Sb.BarraPrestada()
	local CA = rawget(_G, "C_ActionBar")
	if type(CA) == "table" then
		for _, f in ipairs({ "HasVehicleActionBar", "HasOverrideActionBar", "IsPossessBarVisible" }) do
			if llamar(CA[f]) == true then return true end
		end
	end
	local OAB = rawget(_G, "OverrideActionBar")
	if type(OAB) == "table" and OAB.IsShown and OAB:IsShown() then return true end
	local PB = rawget(_G, "C_PetBattles")
	if type(PB) == "table" and llamar(PB.IsInBattle) == true then return true end
	return false
end

function Sb.Teclas()
	local out = {}
	if Sb.BarraPrestada() then return out end
	local clave, accion = rawget(_G, "GetBindingKey"), rawget(_G, "GetBindingAction")
	if type(clave) ~= "function" or type(accion) ~= "function" then return out end
	for _, cmd in ipairs(ACCIONES) do
		local ok, k1, k2 = pcall(clave, cmd)
		if ok then
			for i = 1, 2 do -- (1.9.1: una por una: con la primera secreta, ipairs se cortaba y la segunda no se miraba)
				local k = leer(i == 1 and k1 or k2)
				if type(k) == "string" and k ~= "" then
					local okA, a = pcall(accion, k, true)
					a = okA and leer(a) or nil
					if type(a) == "string" and a ~= "" and a ~= cmd then out[#out + 1] = { tecla = k, accion = a:sub(1, 60), de = cmd } end
				end
			end
		end
	end
	return out
end

local function revisarTeclas()
	local l = Sb.Teclas()
	if #l == 0 then return 0 end
	local b = Sb.Estado()
	b.teclas = (b.teclas or 0) + 1
	local c = contexto()
	c.tecla, c.accion, c.de, c.cuantas = l[1].tecla, l[1].accion, l[1].de, #l
	b.ultimaTecla = c
	return #l
end
Sb.RevisarTeclas = revisarTeclas

---------------------------------------------------------------------------
-- Cuándo se mira (solo leer: también en pelea, que es cuando importa)
---------------------------------------------------------------------------
if N.Evento and N.Una then
	local function pronto() N.Una("sondas.barras", Sb.ESPERA, Sb.Revisar) end
	for _, ev in ipairs({ "UPDATE_BONUS_ACTIONBAR", "ACTIONBAR_PAGE_CHANGED", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR",
		"PLAYER_REGEN_ENABLED" }) do
		N.Evento(ev, pronto)
	end
	-- Al empezar una pelea: ¿tus teclas de las barras hacen lo suyo? (y la página, un momento después)
	-- (medio segundo después: lo que se suelta al empezar la pelea, como las teclas de Pesca, ya se soltó)
	N.Evento("PLAYER_REGEN_DISABLED", function() N.Una("sondas.teclas", Sb.ESPERA, revisarTeclas) pronto() end)
end

---------------------------------------------------------------------------
-- /alfa confirmar
---------------------------------------------------------------------------
if N.PorProbar then
	N.PorProbar({ id = "nucleo.barras", modulo = "nucleo", orden = 60, callado = true, titulo = L["Tus barras de acción"],
		paso = L["Juega como siempre, también cambiando de actitud o de forma en una pelea."],
		hecho = function()
			local b = Sb.Estado()
			if (b.d or 0) > 0 then
				local u = b.ultima or {}
				if b.d == 1 then return "no", format(L["Una vez la barra se quedó en otra página (%s)."], tostring(u.cuando or "")) end
				return "no", format(L["%d veces la barra se quedó en otra página (la última, %s)."], b.d, tostring(u.cuando or ""))
			end
			if (b.teclas or 0) > 0 then
				local u = b.ultimaTecla or {}
				return "no", format(L["Al empezar una pelea, tu tecla %s hacía otra cosa (%s)."], tostring(u.tecla or "?"), tostring(u.accion or "?"))
			end
			if (b.n or 0) >= Sb.BIEN then return "si", format(L["%d cambios de barra, todos bien."], b.n) end
			return nil
		end })
	N.PorProbar({ id = "nucleo.obsoletas", modulo = "nucleo", orden = 80, solo = true, titulo = L["Funciones viejas del juego"],
		paso = L["Nada que hacer: Alfa solo lo lee."],
		hecho = function()
			local CV = rawget(_G, "C_CVar")
			local f = (type(CV) == "table" and CV.GetCVar) or rawget(_G, "GetCVar")
			local v = llamar(f, "loadDeprecationFallbacks")
			if v == nil then return nil end
			return "si", (v == "1" or v == 1 or v == true) and L["El juego las trae prendidas."] or L["El juego las trae apagadas."]
		end })
end
