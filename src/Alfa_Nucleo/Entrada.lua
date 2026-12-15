-- Alfa - Núcleo: la entrada en silencio (1.3.3). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- Al entrar al juego solo se ve la animación de Alfa (la intro del lobo) y a
-- Lya llegando a su lugar. Lo demás que antes salía solo (avisos, tu sesión
-- anterior, lo nuevo, consejos) no se muestra: se guarda y te espera en Hoy
-- («Mientras entrabas») y con Lya («¿Qué hay de nuevo?").
--
--   N.Entrando() -> bool       verdadero desde que carga Alfa hasta 60 s después
--                              de que termina la intro (sin intro, o en un
--                              /reload, 60 s después de PLAYER_ENTERING_WORLD).
--                              Con bienvenida.alEntrar = "avisos", siempre falso.
--                              Lo que haces a propósito no se calla: un comando
--                              de /alfa o la ventana de Alfa (o una del Kit) abierta.
--   N.GuardarAlEntrar(o)       o = { id, titulo, texto, icono, accion = { texto, alClic }, origen }
--                              (un id repetido reemplaza al anterior) -> el recuerdo
--   N.AlEntrar() -> lista      lo guardado, en orden (el más viejo primero)
--   N.OlvidarAlEntrar(id)      borra uno (sin id: todos)
--   N.AlEntrarAAvisos() -> n   (1.7.9) lo guardado, también en tus avisos (pestaña «Al entrar»)
--   A.Fire("ALFA_ALENTRAR")    cuando cambia la lista, y al terminar la entrada
--   N.EntradaTermina() -> GetTime en que termina (math.huge: esperando la intro)
--   N.PantallaDeCarga() -> bool   (1.5.9) la pantalla de carga sigue puesta
--   N.TrasPantalla(fn, espera)    fn() cuando lleve `espera` s quitada (ya pasaron: ahora)
--
-- K.Aviso (Kit/Ventanas.lua) y N.Imprimir (Nucleo.lua) lo respetan.

local _, N = ...

local type, ipairs, pcall, tostring = type, ipairs, pcall, tostring
local huge = math.huge

local ESPERA = 60      -- s de silencio después de la intro (o de entrar)
local SIN_FIN = 45     -- s que se espera el fin de la intro antes de contar sin él
local MAX = 30         -- recuerdos guardados como mucho

local limite = huge    -- GetTime hasta el que dura la entrada (huge: aún no termina la intro)
local lista, porId = {}, {}
local pidiendo = 0     -- > 0 mientras corre un comando de /alfa

local function ahora() return GetTime and GetTime() or 0 end

local function modo()
	local v = N.Ajuste and N.Ajuste("bienvenida.alEntrar")
	return v == "avisos" and "avisos" or "silencio"
end
N.ModoEntrada = modo

-- La ventana de Alfa o una ventana del Kit abierta (no las piezas de la capa
-- MEDIUM, que acompañan al jugar): el jugador está haciendo algo a propósito.
local function algoAbierto()
	local O = N.Ventana
	local f = O and O.frame
	if f and f.IsShown and f:IsShown() then return true end
	local K = N.Kit
	for _, v in ipairs(K and K.VENTANAS or {}) do
		if v:IsShown() then
			local ok, capa = pcall(v.GetFrameStrata, v)
			if not (ok and capa == "MEDIUM") then return true end
		end
	end
	return false
end

-- El banco de pruebas (tools/banco: el único con FIRE_EVENT) entra sin
-- silencio, porque sus escenas prueban los avisos recién entradas; la escena
-- de la entrada lo pide con BANCO_ENTRADA = true.
local function banco() return rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_ENTRADA") ~= true end

-- Solo el tiempo y el ajuste (sin lo que hace el jugador): para las pruebas.
function N.EntrandoPorTiempo()
	return modo() ~= "avisos" and not banco() and ahora() < limite
end

function N.Entrando()
	if not N.EntrandoPorTiempo() then return false end
	if pidiendo > 0 or algoAbierto() then return false end
	return true
end

function N.EntradaTermina() return limite end

-- 1.3.7: ¿esto lo pidió el jugador? Un comando de /alfa corriendo, o un
-- clic que acaba de dar en una ventana de Alfa abierta. Lo
-- que pides sale aunque Alfa esté esperando (Momentos.lua).
local function bajoRaton(f)
	if not (f and f.IsShown and f:IsShown() and f.IsMouseOver) then return false end
	local ok, si = pcall(f.IsMouseOver, f)
	return ok and si == true
end
local function enVentanaAlfa()
	local O = N.Ventana
	if bajoRaton(O and O.frame) then return true end
	local K = N.Kit
	for _, v in ipairs(K and K.VENTANAS or {}) do if bajoRaton(v) then return true end end
	return false
end
-- 1.3.7: tener el ratón encima no basta: cuenta lo que llega hasta 0,5 s
-- después de un clic en una ventana de Alfa.
local CLIC_VALE = 0.5
local clicAlfa = -math.huge
function N.ClicEnAlfa() clicAlfa = ahora() end -- (también para el banco)
-- 1.5.9: ¿tocaste algo de Alfa en los últimos `seg` s? Un clic en cualquier
-- cosa suya (la flecha, el rastreador, un botón en una ventana del juego, el
-- mapa) o un /alfa: lo que conteste un momento después no se calla (N.TopeCalla).
local tocoEn = -math.huge
function N.TocoAlfa(seg) return pidiendo > 0 or ahora() - tocoEn <= (tonumber(seg) or 10) end
function N.Toque() tocoEn = ahora() end -- (también para el banco)
local function deAlfa(f)
	for _ = 1, 14 do
		if type(f) ~= "table" then return false end
		if type(f.IsForbidden) == "function" and f:IsForbidden() then return false end
		local nombre = type(f.GetName) == "function" and f:GetName()
		if type(nombre) == "string" and (nombre:sub(1, 4) == "Alfa" or nombre == "WorldMapFrame") then return true end
		f = type(f.GetParent) == "function" and f:GetParent() or nil
	end
	return false
end
local function bajoElRaton()
	if GetMouseFoci then
		for _, f in ipairs(GetMouseFoci() or {}) do if deAlfa(f) then return true end end
		return false
	end
	return GetMouseFocus ~= nil and deAlfa(GetMouseFocus())
end
if N.Evento then
	local function alClic()
		if enVentanaAlfa() then
			clicAlfa = ahora()
			tocoEn = clicAlfa
			return
		end
		local ok, si = pcall(bajoElRaton)
		if ok and si == true then tocoEn = ahora() end
	end
	N.Evento("GLOBAL_MOUSE_DOWN", alClic)
	N.Evento("GLOBAL_MOUSE_UP", alClic)
end
function N.PidioJugador()
	if pidiendo > 0 then return true end
	return ahora() - clicAlfa <= CLIC_VALE and enVentanaAlfa()
end
-- 1.4.1: ¿es la respuesta a un clic en una ventana de Alfa (no a un /alfa)?
-- Entonces se contesta con un aviso junto a la ventana, no abajo en el chat.
function N.RespuestaDeClic()
	if pidiendo > 0 then return false end
	return ahora() - clicAlfa <= CLIC_VALE and enVentanaAlfa()
end

local function avisar() if N.Emitir then N.Emitir("ALFA_ALENTRAR") end end

function N.GuardarAlEntrar(o)
	if type(o) ~= "table" then return nil end
	local id = o.id or o.titulo or o.texto
	if type(id) ~= "string" or id == "" then return nil end
	local e = { id = id, titulo = o.titulo, texto = o.texto, icono = o.icono, accion = o.accion,
		origen = o.origen, t = ahora() }
	if porId[id] then
		for i, x in ipairs(lista) do if x.id == id then table.remove(lista, i) break end end
	end
	lista[#lista + 1] = e
	porId[id] = e
	while #lista > MAX do
		local viejo = table.remove(lista, 1)
		porId[viejo.id] = nil
	end
	avisar()
	return e
end

function N.AlEntrar() return lista end

function N.OlvidarAlEntrar(id)
	if id == nil then
		if #lista == 0 then return end
		lista, porId = {}, {}
		avisar()
		return
	end
	if not porId[id] then return end
	porId[id] = nil
	for i, x in ipairs(lista) do if x.id == id then table.remove(lista, i) break end end
	avisar()
end

-- 1.7.9 (63): lo guardado al entrar, también en tus avisos («Lo que me perdí», pestaña «Al entrar», origen
-- "entrada"), con su acción: la portada lo pide con «Ver todo». Lo repetido no se duplica (N.Perdido lo quita).
-- -> cuántos pasaron
function N.AlEntrarAAvisos()
	if type(N.Perdido) ~= "function" then return 0 end
	local n = 0
	for _, e in ipairs(lista) do
		local ok, x = pcall(N.Perdido, { titulo = e.titulo, texto = e.texto, icono = e.icono, accion = e.accion, origen = "entrada" })
		if ok and x then n = n + 1 end
	end
	return n
end

-- La entrada termina ESPERA s después de ahora (al terminar la intro, o sin ella).
local function empezarCuenta()
	limite = ahora() + ESPERA
	if N.Una then N.Una("nucleo.entradaFin", ESPERA + 0.5, avisar) end
end
N.EmpezarCuentaEntrada = empezarCuenta

local entro = false

-- Para el banco: como si se volviera a entrar (otra sesión o un /reload).
function N.ReiniciarEntrada()
	entro = false
	limite = huge
end
local function hayIntro(esLogin, esRecarga)
	if esLogin ~= true or esRecarga == true then return false end
	local B = rawget(_G, "AlfaBienvenida")
	if not (type(B) == "table" and type(B.Pendiente) == "function") then return false end
	local ok, pendiente = pcall(B.Pendiente)
	if ok and pendiente == true then return true end
	return not (N.Ajuste and N.Ajuste("bienvenida.introSiempre") == false)
end

---------------------------------------------------------------------------
-- 1.5.9: la pantalla de carga de verdad. El juego ya corre detrás de ella
-- (PLAYER_ENTERING_WORLD llega antes de que se quite): lo que es para verse (el
-- lobo de la entrada, Lya que llega corriendo) espera a LOADING_SCREEN_DISABLED.
-- Si ese aviso no llega, a los SIN_PANTALLA s de entrar se da por quitada.
---------------------------------------------------------------------------
local SIN_PANTALLA = 25
-- al cargar Alfa la pantalla está puesta (el banco no tiene: la pone la escena)
local pantalla = rawget(_G, "FIRE_EVENT") == nil
local quitada = -huge
local trasPantalla = {}

function N.PantallaDeCarga() return pantalla end

local function correrTras()
	if pantalla or not trasPantalla[1] then return end
	local t, quedan = ahora(), {}
	local listas = trasPantalla
	trasPantalla = quedan
	local prox
	for _, x in ipairs(listas) do
		local falta = quitada + x.espera - t
		if falta <= 0.01 then
			N.Intentar("entrada.pantalla", x.fn)
		else
			quedan[#quedan + 1] = x
			if not prox or falta < prox then prox = falta end
		end
	end
	if prox and N.Una then N.Una("nucleo.trasPantalla", prox, correrTras) end
end

function N.TrasPantalla(fn, espera)
	if type(fn) ~= "function" then return end
	trasPantalla[#trasPantalla + 1] = { fn = fn, espera = tonumber(espera) or 0 }
	correrTras()
end

local function quitarPantalla()
	if not pantalla then return end
	pantalla, quitada = false, ahora()
	correrTras()
end

if N.Evento then
	N.Evento("LOADING_SCREEN_ENABLED", function() pantalla = true end)
	N.Evento("LOADING_SCREEN_DISABLED", quitarPantalla)
	N.Evento("PLAYER_ENTERING_WORLD", function()
		if pantalla and N.Una then N.Una("nucleo.sinPantalla", SIN_PANTALLA, quitarPantalla) end
	end)
end

if N.Evento then
	N.Evento("PLAYER_ENTERING_WORLD", function(_, esLogin, esRecarga)
		if entro then return end
		entro = true
		if hayIntro(esLogin, esRecarga) then
			-- Hasta que termine la intro (ALFA_INTRO_FIN); si no llega, se cuenta igual.
			limite = huge
			if N.Una then N.Una("nucleo.entrada", SIN_FIN, function() if limite == huge then empezarCuenta() end end) end
		else
			empezarCuenta()
		end
	end)
end
if N.Escuchar then
	N.Escuchar("ALFA_INTRO_FIN", function()
		-- Solo la intro de la entrada (otra intro después no alarga nada).
		if limite == huge or limite > ahora() + ESPERA then empezarCuenta() end
	end)
end

-- Un comando de /alfa es algo que pediste: lo que escriba o avise sale.
-- 1.4.7: un gancho de la base (AlfaBase.AntesDeComando): lo que devuelve corre
-- cuando el comando termina (aunque falle).
N.Base.AntesDeComando(function()
	pidiendo = pidiendo + 1
	return function()
		pidiendo = pidiendo - 1
		N.Toque()
	end
end)
