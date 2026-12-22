-- Alfa - Núcleo: los momentos (1.3.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Una sola cola para todo lo que Alfa muestra o recalcula cuando pasa algo
-- grande, para no encimarse con el juego ni consigo misma. Lo que no es
-- urgente espera a que termine lo del juego (subir de nivel, una pantalla de
-- carga, una cinemática, hablar con un PNJ, una pelea) y sale una cosa a la
-- vez, por prioridad.
--
--   N.Ocupado(tipo, prioridad) -> bool, motivo
--       tipo: "aviso" (de fábrica), "anuncio", "lya", "pesado" (recálculos)
--       motivo: "cinematica", "nivel", "carga", "combate", "estandarte",
--               "calma", "pnj", "lleno"
--   N.AlLibre(clave, fn, prioridad, o) -> true (ya corrió) | "espera"
--       corre fn en cuanto no esté ocupado; una por clave (la nueva reemplaza
--       a la que esperaba); o = { tipo = "aviso", caduca = s, alCaducar = fn }
--   N.PRIORIDAD = { urgente = 1, importante = 2, util = 3, detalle = 4 }
--   N.Prioridad(p) -> 1..4 (número o nombre; de fábrica 3)
--   N.TrasNivel(clave, fn) -> manejador de PLAYER_LEVEL_UP que espera a la
--       animación del juego y se escalona con los demás («pesado»)
--   N.ResumenNivelCubre(que) -> bool  el resumen de nivel ya dice eso
--       ("talento", "hechizos"): quien lo diría aparte se calla
--   1.4.6: N.FestejoNivel(nivel, partes) (lo pone Alfa_Inicio/Nivel.lua): el
--       festejo de nivel toma las partes del resumen y lo dice una sola vez
--   N.EnCalma() -> bool, motivo   N.Calma(modo) («30», «60», «sesion», «no»)
--   N.Perdido(o)   N.Perdidos() -> lista   N.PerdidosSinVer() -> n
--   N.OlvidarPerdido(e)   N.VerPerdidos()   N.MenuPerdidos() -> item del menú
--   1.3.7, la campanita: N.Avisos()  N.AvisosSinVer()  N.VerAvisos()  N.MenuAvisos()
--       N.AvisoReciente(o, por)  N.MarcarAvisosVistos()  (más abajo, «Avisos»)
--   N.Sonar(tipo, prioridad)   N.SonidoPermitido(prioridad) -> bool
--   N.YaDicho(voz) -> bool   N.Anotar(voz)   (AlfaNucleo.dichosSesion)
--   N.AnunciosGrandes() -> bool   el ajuste que manda sobre los anuncios grandes
--   N.MomentosActivos() -> bool   falso en el banco de pruebas salvo
--       BANCO_MOMENTOS = true (sus escenas viejas prueban todo al instante)
--   N.Cargando() -> bool   1.4.5: una pantalla de carga y sus 3 s de calma
--       (también al entrar al juego): lo que se repinta a cada rato espera
--
-- Ajustes (nucleo.*): sonidos = "todos" | "importantes" | "ninguno",
-- respetarDnd = true, resumenNivel = true, callarRepetidos = true (1.3.9),
-- avisos.<firma> = false (1.3.9: un tipo apagado en el Centro de avisos).
--
-- 1.3.9 (67, 68 y 70):
--   N.AvisoApagado(o) -> bool   su tipo (la firma de su módulo) está apagado
--   N.Repeticion(o) -> "sale" | "ultima" | "callado", clave
--       la cuarta vez que un aviso igual sale en la sesión es la última (con
--       «Ya te lo dije 3 veces»); las siguientes se callan
--   N.AvisoCallado(o, clave) -> o   el aviso de la última vez
--   N.Reactivar(clave)   N.ReactivarTodos()   N.Callados() -> n
--   N.GrupoCentroAvisos(padre) -> grupo de ajustes   N.ProbarAviso(firma)

local _, N = ...
local K = N.Kit
local L = K and K.L or N.Textos(N.EN)

local type, pairs, ipairs, pcall, tonumber, tostring, select = type, pairs, ipairs, pcall, tonumber, tostring, select
local min, max, floor, huge, format, unpack = math.min, math.max, math.floor, math.huge, string.format, unpack
local tinsert, tremove, tsort, concat = table.insert, table.remove, table.sort, table.concat

local function ahora() return GetTime and GetTime() or 0 end
local function reloj()
	-- (1.4.7: solo un número; en tools/humo.py GetServerTime no da uno)
	local t = GetServerTime and GetServerTime()
	if type(t) ~= "number" then t = time and time() end
	return type(t) == "number" and t or 0
end
local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function num(v) if secreto(v) then return nil end return tonumber(v) end
-- 1.7.8 (pelea): «en pelea» es más que el candado del juego: también tu combate, un duelo y,
-- dentro de una instancia, tu grupo peleando (N.EnPelea, abajo).
local function enCombate()
	local f = rawget(N, "EnPelea")
	if type(f) == "function" then return (f()) and true or false end
	return InCombatLockdown and InCombatLockdown() and true or false
end
local function datos() return N.DatosPersonaje("momentos") end

-- El banco de pruebas (el único con FIRE_EVENT) no espera al juego: sus
-- escenas viejas prueban los avisos al instante. Las de los momentos lo piden.
local function banco() return rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_MOMENTOS") ~= true end
function N.MomentosActivos() return not banco() end

if N.Fabrica then
	-- 1.3.9: callarRepetidos (68) y avisos.<firma> = false para apagar un tipo (67).
	local avisos = {}
	for c in pairs(K and K.FIRMAS or {}) do avisos[c] = true end
	-- 1.5.9: tope = minutos entre dos avisos que no son urgentes («Tranquilo», N.Tope; 0: sin tope).
	N.Fabrica("nucleo", { sonidos = "todos", respetarDnd = true, resumenNivel = true, callarRepetidos = true,
		avisos = avisos, tope = 10, calmaMazmorra = true })
end

N.PRIORIDAD = { urgente = 1, importante = 2, util = 3, detalle = 4 }
function N.Prioridad(p)
	if type(p) == "string" then p = N.PRIORIDAD[p] end
	p = tonumber(p)
	if not p then return 3 end
	return max(1, min(4, floor(p)))
end
local prioridad = N.Prioridad

---------------------------------------------------------------------------
-- Una sola voz (1.3.3 y 1.3.7): lo que ya se dijo en la sesión no lo repite
-- otro módulo. Las voces de un nivel llevan el nivel ("entrenador:12").
---------------------------------------------------------------------------
N.dichosSesion = type(rawget(N, "dichosSesion")) == "table" and N.dichosSesion or {}
function N.YaDicho(voz) return voz ~= nil and N.dichosSesion[voz] ~= nil end
function N.Anotar(voz) if voz ~= nil then N.dichosSesion[voz] = ahora() end end
-- -> true la primera vez (y la anota); false si ya se dijo.
function N.UnaVez(voz)
	if N.YaDicho(voz) then return false end
	N.Anotar(voz)
	return true
end

---------------------------------------------------------------------------
-- 1.3.8: un mensaje por suceso (pedido de Toxic: «los mensajes al llegar en
-- barco se repiten o se empalman; quiero que se sientan únicos»).
--   N.Suceso(clave, ventana) -> true la primera vez en `ventana` s (y la
--       anota); false si otro canal ya lo dijo. Quien avisa de lo mismo
--       (la zona peligrosa: el anuncio de zona y el aviso de Rutas) usa la
--       misma clave: el primero lo dice, el segundo se calla.
--   N.Visto(texto, canal)   anota lo que salió (avisos, anuncios, Lya, chat)
--   N.YaSeVio(texto, ventana, canal) -> bool, canal   ¿ya salió por OTRO canal?
--   N.Normalizar(texto) -> el texto sin colores, íconos, signos ni mayúsculas
--   N.Salidas() -> los últimos mensajes { canal, texto, t } (banco, /alfa rendimiento)
---------------------------------------------------------------------------
local SUCESO_VENTANA = 60
local VISTO_VENTANA = 45
local MAX_SALIDAS = 40
local sucesos = {}  -- clave -> GetTime()
local vistosTexto = {} -- texto normalizado -> { t, canal }
local salidas = {}
N.SUCESO_VENTANA, N.VISTO_VENTANA = SUCESO_VENTANA, VISTO_VENTANA

function N.Normalizar(t)
	if type(t) ~= "string" or secreto(t) then return nil end
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
	t = t:lower():gsub("[%p]", " "):gsub("\194[\161\171\183\187\191]", " "):gsub("\226\128[\147\148\166]", " ")
	t = t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if t == "" then return nil end
	return t
end

local function podar(tabla, ventana)
	local t0 = ahora()
	for k, v in pairs(tabla) do
		local cuando = type(v) == "table" and v.t or v
		if t0 - (tonumber(cuando) or 0) > ventana then tabla[k] = nil end
	end
end

function N.Suceso(clave, ventana)
	if clave == nil then return true end
	clave = tostring(clave)
	local t = sucesos[clave]
	if t and ahora() - t < (tonumber(ventana) or SUCESO_VENTANA) then return false end
	podar(sucesos, 3600)
	sucesos[clave] = ahora()
	return true
end
-- (1.3.8 revisión) Lo que se anotó y al final no se dijo.
function N.OlvidarSuceso(clave)
	if clave ~= nil then sucesos[tostring(clave)] = nil end
end
function N.SucesoDicho(clave, ventana)
	local t = clave ~= nil and sucesos[tostring(clave)]
	return t ~= nil and t ~= false and ahora() - t < (tonumber(ventana) or SUCESO_VENTANA)
end

function N.Visto(texto, canal)
	local n = N.Normalizar(texto)
	if not n then return end
	podar(vistosTexto, 300)
	vistosTexto[n] = { t = ahora(), canal = canal or "?" }
	salidas[#salidas + 1] = { canal = canal or "?", texto = texto, t = ahora() }
	while #salidas > MAX_SALIDAS do tremove(salidas, 1) end
end

function N.YaSeVio(texto, ventana, canal)
	local n = N.Normalizar(texto)
	local v = n and vistosTexto[n]
	if not v or ahora() - v.t >= (tonumber(ventana) or VISTO_VENTANA) then return false end
	if canal and v.canal == canal then return false end
	return true, v.canal
end

function N.Salidas() return salidas end
function N.OlvidarSucesos() sucesos, vistosTexto, salidas = {}, {}, {} end -- (para el banco)

---------------------------------------------------------------------------
-- Lo que hace el juego
---------------------------------------------------------------------------
local CALMA_CARGA = 3      -- s de calma después de una pantalla de carga
local PNJ_SUYO = 2         -- s después de abrir un PNJ en que lo que sale es "de ese PNJ"
local PNJ_MAX = 600        -- s: un PNJ que nunca avisó que cerró se da por cerrado
local NIVEL_SIN_MARCO = 4  -- s de espera al subir de nivel si el juego no trae su estandarte
local NIVEL_TRAS = 1       -- s después de que se va el estandarte del juego
local NIVEL_MAX = 12       -- s como mucho

local cargaHasta = -huge
local enCarga = false
local cine = false
local pnj = { abierto = false, desde = -huge }
local nivel = { desde = nil, visto = nil, n = nil }

local function visible(nombre)
	local g = rawget(_G, nombre)
	if type(g) ~= "table" or type(g.IsShown) ~= "function" then return false, false end
	local ok, si = pcall(g.IsShown, g)
	if not (ok and si) then return false, true end
	local a = g.GetAlpha and g:GetAlpha()
	if type(a) == "number" and a <= 0.05 then return false, true end
	return true, true
end

local NIVEL_JUEGO = { "LevelUpDisplay", "EventToastManagerFrame" }
local function marcoNivel()
	local existe = false
	for _, n in ipairs(NIVEL_JUEGO) do
		local v, e = visible(n)
		if v then return true, true end
		existe = existe or e
	end
	return false, existe
end

-- Los estandartes del juego arriba del centro (jefes, logros, nivel).
local ESTANDARTES = { "BossBanner", "EventToastManagerFrame", "LevelUpDisplay" }
function N.JuegoEnPantalla()
	for _, n in ipairs(ESTANDARTES) do if visible(n) then return true end end
	return false
end

local function nivelOcupado(t)
	if not nivel.desde then return false end
	local dt = t - nivel.desde
	if dt > NIVEL_MAX or dt < 0 then nivel.desde = nil return false end
	local ve, existe = marcoNivel()
	if ve then nivel.visto = t return true end
	if existe then
		if nivel.visto then return t < nivel.visto + NIVEL_TRAS end
		return dt < NIVEL_SIN_MARCO -- el marco existe pero no salió: lo normal de un nivel sin estandarte
	end
	return dt < NIVEL_SIN_MARCO
end
function N.SubiendoNivel() return nivelOcupado(ahora()) end
-- 1.4.5 (15): solo la carga (sin cinemáticas ni nivel), para quien repinta.
function N.Cargando()
	if banco() then return false end
	return enCarga or ahora() < cargaHasta
end

local cineDesde = -huge
local function cinematica()
	local vc, ec = visible("CinematicFrame")
	local vm, em = visible("MovieFrame")
	if vc or vm then return true end
	-- 1.3.7: una película que acaba sola, se corta con Esc o no arranca pasa
	-- por FinishMovie() sin STOP_MOVIE: si ya no se ve nada, se acabó.
	if cine and (ec or em) and ahora() - cineDesde > 1 then cine = false end
	return cine
end
N.EnCinematica = cinematica -- (para el banco)

local MARCOS_PNJ = { "GossipFrame", "MerchantFrame", "QuestFrame", "ClassTrainerFrame", "TaxiFrame" }
local function pnjAbierto(t)
	if not pnj.abierto then return false end
	if t - pnj.desde > PNJ_MAX then pnj.abierto = false return false end
	-- Si el juego trae esas ventanas y ninguna se ve, ya se cerró (se perdió el evento).
	local alguno, existe = false, false
	for _, n in ipairs(MARCOS_PNJ) do
		local v, e = visible(n)
		alguno = alguno or v
		existe = existe or e
	end
	if existe and not alguno and t - pnj.desde > 1 then pnj.abierto = false return false end
	return true
end
local function pnjOcupado(t) return pnjAbierto(t) and t - pnj.desde > PNJ_SUYO end
function N.HablandoConPnj() return pnjAbierto(ahora()) end

---------------------------------------------------------------------------
-- No molestar (/alfa calma)
---------------------------------------------------------------------------
local calmaSesion = false
local calmaAvisada -- el motivo con que empezó (para avisar al terminar)

local function dnd()
	if N.Ajuste and N.Ajuste("nucleo.respetarDnd") == false then return false end
	if not UnitIsDND then return false end
	local ok, v = pcall(UnitIsDND, "player")
	return ok and not secreto(v) and (v == true or v == 1)
end

function N.EnCalma()
	if calmaSesion then return true, "sesion" end
	local h = tonumber(datos().calmaHasta) or 0
	if h > reloj() then return true, "tiempo" end
	if dnd() then return true, "dnd" end
	return false
end
function N.CalmaHasta()
	if calmaSesion then return huge end
	return tonumber(datos().calmaHasta) or 0
end
-- 1.4.0 (113): cómo va la calma, para decirlo donde la ves (Avisos, la
-- campanita, el globito). -> texto, modo ("sesion" | "tiempo" | "dnd") | nil
function N.TextoCalma()
	local en, modo = N.EnCalma()
	if not en then return nil end
	if modo == "sesion" then return L["Tienes la calma hasta que salgas del juego."], modo end
	if modo == "tiempo" then
		local falta = max(60, (tonumber(datos().calmaHasta) or 0) - reloj())
		return format(L["Tienes la calma: faltan %s."], N.Duracion and N.Duracion(falta, true) or format(L["%d min"], floor(falta / 60))), modo
	end
	return L["Tienes puesto el /dnd del juego: Alfa guarda lo que no es urgente."], modo
end

---------------------------------------------------------------------------
-- N.Ocupado
---------------------------------------------------------------------------
local avisosLlenos -- (Kit/Ventanas.lua lo pone: K.AvisosLlenos)

-- 1.7.8 (14): en una mazmorra, entre pelea y pelea, nada que no sea urgente. Hay 3 a 8 s sin
-- pelea entre un grupo y el siguiente, y cada aviso útil salía justo ahí (Toxic, matando y
-- saqueando). Lo útil (prioridad 3 o más) espera N.CALMA_MAZMORRA segundos sin pelea; vencer a
-- un jefe o salir lo suelta. Lo urgente y lo que pides no esperan. Ajuste nucleo.calmaMazmorra.
N.CALMA_MAZMORRA = 15
local finPelea = -huge -- (dentro de una instancia) cuándo acabó la última pelea
local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and not secreto(si) and si == true
end
N.EnInstancia = enInstancia

-- 1.7.8 (pelea, Toxic en una mazmorra: «lo mejor es que te deje cerrar cualquier cosa mientras
-- peleas; buscamos no obstruir la visibilidad en los momentos más importantes, que es en duelos y
-- batallas»). N.EnPelea() -> bool, motivo ("combate" | "duelo" | "grupo")
--   el candado del juego (InCombatLockdown), tu combate (UnitAffectingCombat), un duelo (de
--   DUEL_REQUESTED/DUEL_INBOUNDS a DUEL_FINISHED, cinco minutos como mucho) y, dentro de una
--   instancia, alguien de tu grupo peleando (el tanque ya jaló y tú sigues saqueando).
--   Nada nuevo sale en pelea (N.Ocupado); lo que lee el juego nunca es un valor secreto.
N.DUELO_MAX = 300
local dueloHasta = -huge
-- PLAYER_REGEN_DISABLED llega justo antes del candado: desde ahí ya es pelea.
local regen = false
local function combateDe(u)
	local uac = rawget(_G, "UnitAffectingCombat")
	if type(uac) ~= "function" then return false end
	local ok, si = pcall(uac, u)
	return ok and not secreto(si) and si == true
end
-- (sinRegen = true: quien ya lleva su propia cuenta de PLAYER_REGEN_* no depende del orden en que
-- el juego reparte el evento entre los oyentes)
function N.EnPelea(sinRegen)
	if (regen and not sinRegen) or (InCombatLockdown and InCombatLockdown()) then return true, "combate" end
	if combateDe("player") then return true, "combate" end
	if ahora() < dueloHasta then return true, "duelo" end
	if enInstancia() then
		for i = 1, 4 do if combateDe("party" .. i) then return true, "grupo" end end
	end
	return false
end
function N.EnDuelo() return ahora() < dueloHasta end
if N.Evento then
	for _, ev in ipairs({ "DUEL_REQUESTED", "DUEL_INBOUNDS", "DUEL_OUTOFBOUNDS" }) do
		N.Evento(ev, function() dueloHasta = ahora() + N.DUELO_MAX end)
	end
	N.Evento("PLAYER_REGEN_DISABLED", function() regen = true end)
	N.Evento("PLAYER_REGEN_ENABLED", function() regen = false end)
	N.Evento("DUEL_FINISHED", function()
		dueloHasta = -huge
		if N.BombearMomentos and N.EnEspera and N.EnEspera() > 0 and N.Una then N.Una("nucleo.trasDuelo", 0.5, function() N.Intentar("nucleo.trasDuelo", N.BombearMomentos) end) end
	end)
end
local function calmaMazmorra(t)
	if t - finPelea >= N.CALMA_MAZMORRA then return false end
	if N.Ajuste and N.Ajuste("nucleo.calmaMazmorra") == false then return false end
	return enInstancia()
end

function N.Ocupado(tipo, p)
	tipo = type(tipo) == "string" and tipo or "aviso"
	p = prioridad(p)
	local t = ahora()
	local sim = not banco()
	if sim and cinematica() then return true, "cinematica" end
	if sim and nivelOcupado(t) then return true, "nivel" end
	if tipo == "pesado" then
		if sim and (enCarga or t < cargaHasta) then return true, "carga" end
		return false
	end
	-- 1.7.8 (pelea): en pelea no sale nada que se vea, tampoco lo urgente: quien de verdad tiene
	-- que salir en plena pelea lo dice (K.Aviso: o.enPelea o lo que pidió el jugador con un clic).
	if p < 2 and enCombate() then return true, "combate" end
	if p >= 2 then
		if sim and (enCarga or t < cargaHasta) then return true, "carga" end
		if enCombate() then return true, "combate" end
		if sim and N.JuegoEnPantalla() then return true, "estandarte" end
		if tipo ~= "aviso" and N.EnCalma() then return true, "calma" end
	end
	if p >= 3 and sim and calmaMazmorra(t) then return true, "mazmorra" end
	if p >= 3 and sim and pnjOcupado(t) then return true, "pnj" end
	-- 40: un aviso útil no sale encima de un anuncio grande de Alfa (Kit/Anuncio.lua).
	if p >= 3 and sim and tipo == "aviso" and visible("AlfaAnuncio") then return true, "anuncio" end
	if tipo == "aviso" then
		local f = K and K.AvisosLlenos
		if type(f) == "function" and f() then return true, "lleno" end
	end
	return false
end

---------------------------------------------------------------------------
-- La cola: un carril por tipo, una cosa a la vez, por prioridad.
---------------------------------------------------------------------------
local ESPACIO = { aviso = 1, lya = 1.5, anuncio = 2, pesado = 0.2 }
local carriles = {}
local porClave = {}
local seq = 0
local function carril(tipo)
	local c = carriles[tipo]
	if not c then c = { lista = {}, proxima = -huge } carriles[tipo] = c end
	return c
end
for tipo in pairs(ESPACIO) do carril(tipo) end

-- 1.3.7: lo que corre ahora, por clave. Quien se vuelve a pedir a sí mismo
-- mientras corre (Lya esperando dentro de una mazmorra) va a la fila y no se
-- llama otra vez en el acto: así no da vueltas sin fin («C stack overflow»).
local enCurso = {}
local function correr(fn, clave)
	if clave then enCurso[clave] = (enCurso[clave] or 0) + 1 end
	local ok, err = pcall(fn)
	if clave then
		local n = (enCurso[clave] or 1) - 1
		enCurso[clave] = n > 0 and n or nil
	end
	if not ok then N.Error(err) end
end

local bombear
local function despertar()
	if N.HayTarea and N.HayTarea("nucleo.momentos") then return end
	if N.Cada then N.Cada("nucleo.momentos", 0.25, function() bombear() end) end
end

local function quitarClave(e) if e.clave and porClave[e.clave] == e then porClave[e.clave] = nil end end
local function antes(a, b)
	if a.prio ~= b.prio then return a.prio < b.prio end
	return a.seq < b.seq
end

-- Lo que se ve (avisos, Lya, anuncios, Hoy) sale de uno en uno entre todos
-- los carriles, por prioridad; los recálculos («pesado») van aparte.
local visibleProxima = -huge
local POR_VUELTA = 3 -- recálculos por vuelta de la cola (cada 0.25 s)
local function sacar(c, e)
	for i, x in ipairs(c.lista) do if x == e then tremove(c.lista, i) break end end
	quitarClave(e)
end

-- ¿Todo lo que espera, solo por la calma? (lo pesado nunca espera por ella)
local function soloCalma()
	if #carriles.pesado.lista > 0 then return false end
	local alguno = false
	for tipo, c in pairs(carriles) do
		if tipo ~= "pesado" then
			for _, e in ipairs(c.lista) do
				local oc, por = N.Ocupado(e.tipo, e.prio)
				if not (oc and por == "calma") then return false end
				alguno = true
			end
		end
	end
	return alguno
end

-- 1.4.5 (16): la cola se asoma cuatro veces por segundo mientras algo espera
-- (una pelea larga): las mismas dos listas en cada vuelta, no dos nuevas. Si
-- una vuelta llama a otra (quien sale pide algo), esa usa listas suyas.
local tiposVuelta, todosVuelta, enVuelta = {}, {}, false
local function vaciar(l) for i = #l, 1, -1 do l[i] = nil end return l end
local vuelta
bombear = function()
	if enVuelta then
		local antesT, antesL = tiposVuelta, todosVuelta
		tiposVuelta, todosVuelta = {}, {}
		local ok, err = pcall(vuelta)
		tiposVuelta, todosVuelta = antesT, antesL
		if not ok then error(err, 0) end
		return
	end
	enVuelta = true
	local ok, err = pcall(vuelta)
	enVuelta = false
	vaciar(todosVuelta) -- (no se queda con lo que ya salió)
	if not ok then error(err, 0) end
end
vuelta = function()
	local t = ahora()
	local tipos = vaciar(tiposVuelta)
	for tipo in pairs(carriles) do tipos[#tipos + 1] = tipo end
	-- Lo vencido se va (y quien lo pidió se entera).
	for _, tipo in ipairs(tipos) do
		local c = carriles[tipo]
		for i = #c.lista, 1, -1 do
			local e = c.lista[i]
			if e.hasta and t > e.hasta then
				tremove(c.lista, i)
				quitarClave(e)
				if e.alCaducar then correr(e.alCaducar) end
			end
		end
	end
	-- Unos pocos recálculos por vuelta (escalonados: nunca todos en el mismo cuadro).
	local p = carriles.pesado
	if p and #p.lista > 0 and t >= p.proxima then
		tsort(p.lista, antes)
		for _ = 1, POR_VUELTA do
			local e = p.lista[1]
			if not e or N.Ocupado("pesado", e.prio) then break end
			sacar(p, e)
			p.proxima = t + ESPACIO.pesado
			correr(e.fn, e.clave)
		end
	end
	-- Lo que se ve: el primero que ya puede, de todos los carriles.
	if t >= visibleProxima then
		local todos = vaciar(todosVuelta)
		for _, tipo in ipairs(tipos) do
			if tipo ~= "pesado" then
				for _, e in ipairs(carriles[tipo].lista) do todos[#todos + 1] = e end
			end
		end
		tsort(todos, antes)
		for _, e in ipairs(todos) do
			if not N.Ocupado(e.tipo, e.prio) then
				sacar(carriles[e.tipo], e)
				visibleProxima = t + (ESPACIO[e.tipo] or 1)
				correr(e.fn, e.clave)
				break
			end
		end
	end
	if N.EnEspera() == 0 then
		if N.Quitar then N.Quitar("nucleo.momentos") end
	elseif soloCalma() and N.Quitar then
		-- 1.3.7: lo que queda solo espera a que acabe la calma: la cola duerme
		-- (la despierta el fin de la calma) y solo se asoma cuando algo caduca.
		N.Quitar("nucleo.momentos")
		local h = huge
		for tipo, c in pairs(carriles) do
			if tipo ~= "pesado" then for _, e in ipairs(c.lista) do if e.hasta and e.hasta < h then h = e.hasta end end end
		end
		if h < huge and N.Una then N.Una("nucleo.momentosVence", max(0.25, h - t + 0.05), despertar) end
	end
end
N.BombearMomentos = bombear -- (para el banco)
function N.EstadoMomentos() -- (para el banco y /alfa rendimiento)
	local out = { ahora = ahora(), visibleProxima = visibleProxima }
	for tipo, c in pairs(carriles) do
		local claves = {}
		for i, e in ipairs(c.lista) do claves[i] = tostring(e.clave) .. "/" .. tostring(e.prio) end
		out[tipo] = { n = #c.lista, proxima = c.proxima, claves = concat(claves, ", ") }
	end
	return out
end

function N.AlLibre(clave, fn, p, o)
	if type(fn) ~= "function" then return false end
	o = type(o) == "table" and o or {}
	local tipo = type(o.tipo) == "string" and o.tipo or "aviso"
	p = prioridad(p)
	clave = clave ~= nil and tostring(clave) or nil
	local c = carril(tipo)
	local ya = clave and porClave[clave]
	if ya then
		ya.fn = fn
		if p < ya.prio then ya.prio = p end
		if o.caduca then ya.hasta = ahora() + o.caduca end
		return "espera"
	end
	-- Sale ya si nada espera antes que él (lo urgente no hace fila) y no está ocupado.
	local fila = false
	if tipo == "pesado" then
		fila = #c.lista > 0
	elseif p > 1 then
		fila = ahora() < visibleProxima
		for t2, c2 in pairs(carriles) do if t2 ~= "pesado" and #c2.lista > 0 then fila = true end end
	end
	if clave and enCurso[clave] then fila = true end
	if not fila and not N.Ocupado(tipo, p) then
		correr(fn, clave)
		return true
	end
	seq = seq + 1
	local e = { clave = clave, fn = fn, prio = p, tipo = tipo, desde = ahora(), seq = seq,
		hasta = tonumber(o.caduca) and ahora() + tonumber(o.caduca) or nil, alCaducar = o.alCaducar,
		aviso = type(o.aviso) == "table" and o.aviso or nil } -- (1.7.8: el aviso que espera, para juntarlos al salir)
	c.lista[#c.lista + 1] = e
	if clave then porClave[clave] = e end
	despertar()
	return "espera"
end

-- Cuántas cosas esperan (de un tipo, o todas).
-- 1.7.8 (15): al salir de una mazmorra, si N.JUNTAR_AL_SALIR o más avisos útiles (prioridad 3 o
-- más) esperaban su momento, no salen de uno en uno (una ráfaga al terminar): van a «Lo que me
-- perdí» (la campanita, cada uno con su botón) y sale UNA tarjeta que los cuenta.
-- -> cuántos juntó (0 si no hizo falta)
N.JUNTAR_AL_SALIR = 3
function N.JuntarAlSalir()
	local c = carriles.aviso
	local junta = {}
	for _, e in ipairs(c and c.lista or {}) do
		if e.aviso and e.prio >= 3 then junta[#junta + 1] = e end
	end
	if #junta < N.JUNTAR_AL_SALIR then return 0 end
	tsort(junta, antes)
	local titulos = {}
	for _, e in ipairs(junta) do
		sacar(c, e)
		local o = e.aviso
		local ac = type(o.accion) == "table" and o.accion or (type(o.acciones) == "table" and o.acciones[1]) or nil
		if type(ac) == "table" and ac.fn and not ac.alClic then ac = { texto = ac.texto, alClic = ac.fn } end
		pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono or (o.lobo and "ic-lobo") or nil,
			accion = ac, origen = o.origen or "aviso", pagina = o.pagina }, o))
		local t = type(o.titulo) == "string" and not secreto(o.titulo) and o.titulo ~= "" and o.titulo
			or type(o.texto) == "string" and not secreto(o.texto) and o.texto or nil
		if t and #titulos < 3 then titulos[#titulos + 1] = "• " .. t end
	end
	if #junta > #titulos then titulos[#titulos + 1] = N.Plural(#junta - #titulos, L["y %d más"], L["y %d más [plural]"]) end
	if K and K.Aviso then
		K.Aviso({ id = "nucleo.alSalirMazmorra", suceso = "nucleo.alSalirMazmorra", ventana = 5, prioridad = 2, icono = "ic-aviso",
			titulo = L["Mientras cazabas adentro"], texto = concat(titulos, "\n"),
			acciones = { { texto = L["Ver"], alClic = function() if N.VerAvisos then N.VerAvisos() end end } } })
	end
	return #junta
end

function N.EnEspera(tipo)
	local n = 0
	for t, c in pairs(carriles) do if not tipo or t == tipo then n = n + #c.lista end end
	return n
end
function N.Esperando(clave) return clave ~= nil and porClave[tostring(clave)] ~= nil end

-- Un manejador de PLAYER_LEVEL_UP que espera la animación del juego y se escalona.
function N.TrasNivel(clave, fn)
	if type(fn) ~= "function" then return fn end
	return function(...)
		local n, args = select("#", ...), { ... }
		N.AlLibre("nivel." .. tostring(clave), function() fn(unpack(args, 1, n)) end, 3, { tipo = "pesado" })
	end
end

---------------------------------------------------------------------------
-- Sonidos (69-71)
---------------------------------------------------------------------------
local SONIDOS = {
	aviso = "IG_QUEST_LIST_OPEN", importante = "UI_BNET_TOAST", exito = "IG_QUEST_LIST_COMPLETE",
	nivel = "IG_QUEST_LIST_COMPLETE", peligro = "ALARM_CLOCK_WARNING_2", lya = "IG_MAINMENU_OPTION_CHECKBOX_ON",
}
local SONIDO_ID = { IG_QUEST_LIST_OPEN = 875, UI_BNET_TOAST = 18019, IG_QUEST_LIST_COMPLETE = 878,
	ALARM_CLOCK_WARNING_2 = 12867, IG_MAINMENU_OPTION_CHECKBOX_ON = 856 }

function N.SonidoPermitido(p)
	local m = N.Ajuste and N.Ajuste("nucleo.sonidos")
	if m == "ninguno" then return false end
	if m == "importantes" then return prioridad(p) <= 2 end
	return true
end

N.ultimoSonido = nil -- (para el banco: el último que sonó)
local sonadoEn = -huge
function N.Sonar(tipo, p)
	if not N.SonidoPermitido(p) then return false end
	local t = ahora()
	if t - sonadoEn < 0.5 then return false end -- dos cosas juntas: un solo sonido
	local nombre = SONIDOS[tipo or "aviso"] or SONIDOS.aviso
	local id = (SOUNDKIT and SOUNDKIT[nombre]) or SONIDO_ID[nombre]
	if not id then return false end
	sonadoEn = t
	N.ultimoSonido = tipo or "aviso"
	if N.Sonido then pcall(N.Sonido, id, "SFX")
	elseif PlaySound then pcall(PlaySound, id, "SFX") end
	return true
end

-- 1.3.8: un sonido por su nombre del juego (o su id de respaldo): la firma de
-- cada módulo (Kit/Firmas.lua). Las mismas reglas que N.Sonar.
function N.SonarId(nombre, respaldo, etiqueta, p)
	if not N.SonidoPermitido(p) then return false end
	local t = ahora()
	if t - sonadoEn < 0.5 then return false end
	local id = type(SOUNDKIT) == "table" and type(nombre) == "string" and rawget(SOUNDKIT, nombre) or nil
	if type(id) ~= "number" then id = respaldo end
	if type(id) ~= "number" then return false end
	sonadoEn = t
	N.ultimoSonido = etiqueta or nombre
	if N.Sonido then pcall(N.Sonido, id, "SFX")
	elseif PlaySound then pcall(PlaySound, id, "SFX") end
	return true
end

-- 61: un solo ajuste manda sobre los anuncios grandes (bienvenida.anuncios),
-- y con No molestar tampoco salen.
function N.AnunciosGrandes()
	if N.Ajuste and N.Ajuste("bienvenida.anuncios") == false then return false end
	-- (el modo ligero solo quita el fundido: Kit/Anuncio.lua)
	if N.EnCalma() then return false end
	return true
end

---------------------------------------------------------------------------
-- «Te perdiste esto» (51-53): lo que se fue sin que lo vieras, guardado por
-- personaje (los últimos 30, con su hora). Los botones solo viven en la sesión.
--
-- 1.3.7 (la campanita): «Avisos» junta en una sola lista lo que te perdiste
-- y los últimos avisos que sí viste (N.AvisoReciente, desde K.Aviso). Una
-- sola cuenta para todo: N.AvisosSinVer() (lo perdido que no has visto) es
-- la de la campanita de la ventana de Alfa y la del globito del minimapa.
--   N.Avisos() -> lista (lo más nuevo primero)   N.AvisosSinVer() -> n
--   N.MarcarVisto(e)   N.MarcarAvisosVistos()   N.OlvidarAviso(e)   N.OlvidarAvisos()
--   N.IrDeAviso(e) -> { texto, alClic } | nil    N.VerAvisos()   N.MenuAvisos()
-- Evento ALFA_AVISOS: la lista cambió (ALFA_PERDIDOS: además cambió lo perdido).
---------------------------------------------------------------------------
local MAX_PERDIDOS = 30
local MAX_RECIENTES = 20
local acciones = setmetatable({}, { __mode = "k" }) -- entrada -> { texto, alClic }

local function lista()
	local d = datos()
	if type(d.perdidos) ~= "table" then d.perdidos = {} end
	-- 1.3.7: lo visto va en cada aviso (e.visto); la hora de «visto hasta» de
	-- antes se pasa una vez a sus avisos.
	local hasta = tonumber(d.perdidosVisto)
	if hasta then
		for _, e in ipairs(d.perdidos) do
			if type(e) == "table" and (tonumber(e.t) or 0) <= hasta then e.visto = true end
		end
		d.perdidosVisto = nil
	end
	return d.perdidos
end
local function recientes()
	local d = datos()
	if type(d.recientes) ~= "table" then d.recientes = {} end
	return d.recientes
end
local pintarContador -- abajo
local refrescarVentana -- abajo

local function avisarCambio(soloLista)
	if not soloLista and N.Emitir then pcall(N.Emitir, "ALFA_PERDIDOS") end
	if N.Emitir then pcall(N.Emitir, "ALFA_AVISOS") end
	if pintarContador then pcall(pintarContador) end
	if refrescarVentana then pcall(refrescarVentana) end
end

-- El título y el texto de un aviso, si se pueden guardar (nunca un valor secreto).
local function textosDe(o)
	if secreto(o.titulo) or secreto(o.texto) then return nil end
	local titulo = type(o.titulo) == "string" and o.titulo or ""
	local texto = type(o.texto) == "string" and o.texto or ""
	if titulo == "" and texto == "" then return nil end
	return titulo, texto
end
local function quitarIgual(l, titulo, texto)
	for i = #l, 1, -1 do
		local x = l[i]
		if type(x) ~= "table" or (x.titulo == titulo and x.texto == texto) then tremove(l, i) end
	end
end

-- 1.7.2 (36): hasta cuándo sirve un aviso que se fue sin verse (o.sirve). De las
-- listas de verdad que se revisaron, 5 de cada 6 ya no servían al abrirlas.
--   false      solo servía en su momento («Estás descansando»): no se guarda
--   número     tantos segundos
--   "clave"    mientras lo diga N.SirveSi(clave, fn(dato) -> ¿sigue?), también otro
--              día (o.dato: la misión, el objeto…). Dos con la misma clave y dato son el mismo
--   (nada)     una hora
-- o.primero: va arriba de todo mientras sirva (el dinero que te espera en el buzón).
-- N.YaNoSirve(clave): ya se hizo, se quita.
local UNA_HORA = 3600
local siguen, repasoEn = {}, -huge
function N.SirveSi(clave, fn) siguen[clave] = fn end
-- Pasa a un aviso rearmado lo que dice el original sobre esto. -> el aviso
-- (1.7.7, mejora 6: yaEnChat = su línea ya salió en tu chat; no pasa a la campanita)
function N.ConVida(e, o) e.sirve, e.dato, e.primero, e.yaEnChat = o.sirve, o.dato, o.primero, o.yaEnChat return e end
local function mismoDato(a, b)
	if type(a) == "table" and type(b) == "table" then return concat(a, ",") == concat(b, ",") end
	return a == b
end
local function sirve(e)
	local s = e.sirve
	if type(s) ~= "string" then return reloj() - (tonumber(e.t) or 0) < (tonumber(s) or UNA_HORA) end
	local fn = siguen[s]
	if not fn then return true end
	local ok, si = pcall(fn, e.dato)
	return not ok or si ~= false
end
-- 1.7.8 (pelea): ¿un aviso que esperó (el fin de la pelea) todavía sirve? -> bool
--   sirve = false: solo servía en su momento; "clave": lo que diga N.SirveSi; un número: tantos
--   segundos desde que se pidió (desde = cuándo, del reloj del juego); nada: sí.
function N.SigueSirviendo(o, desde)
	if type(o) ~= "table" then return true end
	local s = o.sirve
	if s == false then return false end
	if type(s) == "string" then
		local fn = siguen[s]
		if not fn then return true end
		local ok, si = pcall(fn, o.dato)
		return not ok or si ~= false
	end
	if tonumber(s) and tonumber(desde) then return ahora() - tonumber(desde) < tonumber(s) end
	return true
end
-- -> true si quitó algo. Cada 5 s como mucho (la cuenta de la campanita la pide mucho).
local function repasar(ya)
	if not ya and ahora() - repasoEn < 5 then return false end
	repasoEn = ahora()
	local l, quito = lista(), false
	for i = #l, 1, -1 do
		if type(l[i]) ~= "table" or not sirve(l[i]) then tremove(l, i) quito = true end
	end
	for _, e in ipairs(recientes()) do if e.primero and not sirve(e) then e.primero = nil end end
	return quito
end
function N.YaNoSirve(clave)
	local l, quito = lista(), false
	for i = #l, 1, -1 do if type(l[i]) == "table" and l[i].sirve == clave then tremove(l, i) quito = true end end
	for _, e in ipairs(recientes()) do if e.sirve == clave then e.primero = nil end end
	if quito then avisarCambio() end
end
if N.Cada then N.Cada("momentos.sirve", 60, function() if #lista() > 0 and repasar(true) then avisarCambio() end end) end

local function guardarAccion(e, ac)
	if type(ac) == "table" and type(ac.alClic or ac.fn) == "function" and not ac.seguro and type(ac.texto) == "string" then
		acciones[e] = { texto = ac.texto, alClic = ac.alClic or ac.fn }
	end
end

function N.Perdido(o)
	if type(o) ~= "table" or o.sirve == false then return nil end
	-- 1.7.7 (mejora 6): lo que ya leíste en tu chat no se repite en la campanita al caducar.
	if o.yaEnChat then return nil end
	local titulo, texto = textosDe(o)
	if not titulo then return nil end
	repasar(true)
	local l = lista()
	quitarIgual(l, titulo, texto)
	if type(o.sirve) == "string" then
		for i = #l, 1, -1 do if l[i].sirve == o.sirve and mismoDato(l[i].dato, o.dato) then tremove(l, i) end end
	end
	-- 1.4.3: lo mismo con otros datos («Sigue la cadena: te faltan 4 de 5»,
	-- luego «3 de 4») es el mismo aviso puesto al día: queda solo el último.
	-- Antes cada vuelta sumaba uno nuevo (prueba_137c_bugs.lua: datos que crecen).
	-- 1.4.4: solo con origen (sin él, todos los «Listo» de distintos lados se
	-- juntaban en uno y se perdía lo que decían).
	if titulo ~= "" and texto ~= "" and type(o.origen) == "string" then
		for i = #l, 1, -1 do
			local x = l[i]
			if type(x) == "table" and x.titulo == titulo and x.origen == o.origen then tremove(l, i) end
		end
	end
	quitarIgual(recientes(), titulo, texto) -- (el que viste y se fue sin tocarlo queda como perdido)
	local e = { titulo = titulo, texto = texto, icono = type(o.icono) == "string" and o.icono or nil,
		origen = type(o.origen) == "string" and o.origen or nil, t = reloj(),
		hora = date and date("%H:%M") or "", pagina = type(o.pagina) == "string" and o.pagina or nil }
	N.ConVida(e, o)
	guardarAccion(e, o.accion)
	tinsert(l, 1, e)
	while #l > MAX_PERDIDOS do tremove(l) end
	avisarCambio()
	return e
end

-- 1.3.7: un aviso que salió en pantalla (o que dijo Lya): queda en «Avisos»
-- como visto. Lo que pediste también (es lo que Alfa te contestó).
function N.AvisoReciente(o, por)
	if type(o) ~= "table" or o.historial == false then return nil end
	local titulo, texto = textosDe(o)
	if not titulo then return nil end
	local l = recientes()
	quitarIgual(l, titulo, texto)
	-- 1.7.2 (36): el mismo aviso puesto al día («Tus bolsas están llenas» cinco veces) es uno.
	if titulo ~= "" then
		for i = #l, 1, -1 do if l[i].titulo == titulo and l[i].icono == (o.icono or (o.lobo and "ic-lobo") or nil) then tremove(l, i) end end
	end
	local e = { titulo = titulo, texto = texto, icono = type(o.icono) == "string" and o.icono or (o.lobo and "ic-lobo") or nil,
		origen = type(por) == "string" and por or "aviso", t = reloj(), hora = date and date("%H:%M") or "",
		visto = true, reciente = true, pagina = type(o.pagina) == "string" and o.pagina or nil }
	if o.primero then N.ConVida(e, o) end
	local ac = type(o.accion) == "table" and o.accion or (type(o.acciones) == "table" and o.acciones[1]) or nil
	guardarAccion(e, ac)
	tinsert(l, 1, e)
	while #l > MAX_RECIENTES do tremove(l) end
	avisarCambio(true)
	return e
end

function N.Perdidos() repasar() return lista() end
function N.AccionPerdido(e) return e and acciones[e] or nil end
function N.OlvidarPerdido(e)
	local l = lista()
	for i = #l, 1, -1 do if l[i] == e then tremove(l, i) end end
	avisarCambio()
end
function N.OlvidarPerdidos()
	datos().perdidos = {}
	avisarCambio()
end
function N.PerdidosSinVer()
	repasar()
	local n = 0
	for _, e in ipairs(lista()) do if type(e) == "table" and not e.visto then n = n + 1 end end
	return n
end
N.AvisosSinVer = N.PerdidosSinVer -- (la misma cuenta: campanita y minimapa)
function N.MarcarPerdidosVistos()
	for _, e in ipairs(lista()) do if type(e) == "table" then e.visto = true end end
	avisarCambio()
end
N.MarcarAvisosVistos = N.MarcarPerdidosVistos
function N.MarcarVisto(e)
	if type(e) ~= "table" or e.visto then return end
	e.visto = true
	avisarCambio()
end

-- Todo junto, lo más nuevo primero (lo perdido gana si son del mismo segundo).
function N.Avisos()
	repasar(true)
	local a, b, out, arriba = lista(), recientes(), {}, {}
	local i, j = 1, 1
	while a[i] or b[j] do
		local x, y = a[i], b[j]
		if x and (not y or (tonumber(x.t) or 0) >= (tonumber(y.t) or 0)) then
			out[#out + 1] = x
			i = i + 1
		else
			out[#out + 1] = y
			j = j + 1
		end
	end
	-- 1.7.2 (37): tu dinero del buzón, antes que nada.
	for k = #out, 1, -1 do if out[k].primero then tinsert(arriba, 1, tremove(out, k)) end end
	for k = #arriba, 1, -1 do tinsert(out, 1, arriba[k]) end
	return out
end
function N.OlvidarAviso(e)
	if type(e) ~= "table" then return end
	local l = e.reciente and recientes() or lista()
	for i = #l, 1, -1 do if l[i] == e then tremove(l, i) end end
	avisarCambio(e.reciente)
end
function N.OlvidarAvisos()
	local d = datos()
	d.perdidos, d.recientes = {}, {}
	avisarCambio()
end

-- Su botón: el que traía el aviso (en esta sesión) o, si no, la página de
-- Alfa de donde salió (por su ícono o su o.pagina).
-- (1.5.9: la página de tus misiones lleva ic-misiones y tus oficios la suya, ic-oficios)
local MISMO_ICONO = { ["ic-huella"] = "ic-misiones", ["ic-guia"] = "ic-misiones", ["ic-ruta"] = "ic-misiones", ["ic-seguir"] = "ic-misiones",
	["ic-flecha"] = "ic-misiones", ["ic-oro"] = "ic-comercio", ["ic-raros"] = "ic-mundo",
	["ic-mapa"] = "ic-mundo", ["ic-nivel"] = "ic-hoy", ["ic-reloj"] = "ic-hoy" }
-- 1.3.7: el módulo de Alfa de un aviso (su página, o el dueño de su ícono), o nil.
function N.ModuloDeAviso(e)
	if type(e) ~= "table" then return nil end
	local spec = e.pagina and N.ModuloPorId and N.ModuloPorId(e.pagina)
	if not spec and e.icono then
		local ic = MISMO_ICONO[e.icono] or e.icono
		for _, m in ipairs(N.modulos or {}) do
			if m.icono == ic and m.construir then spec = m break end
		end
	end
	return (spec and spec.id) and spec or nil
end

function N.IrDeAviso(e)
	if type(e) ~= "table" then return nil end
	local ac = acciones[e]
	if ac then return ac end
	local spec = N.ModuloDeAviso(e)
	if not (spec and spec.id) then return nil end
	local nombre = type(spec.nombre) == "string" and spec.nombre or spec.id
	return { texto = format(L["Ver en %s"], nombre), alClic = function() N.Abrir(spec.id) end }
end

-- El contador en el botón de Alfa del minimapa (52).
pintarContador = function()
	local b = rawget(_G, "AlfaMinimapButton")
	if type(b) ~= "table" or not b.CreateTexture or not K then return end
	local n = N.AvisosSinVer()
	if not b.alfaContador then
		if n == 0 then return end
		-- 1.3.7: el globito dice qué es al pasar el ratón y su clic abre «Avisos».
		local c = CreateFrame("Button", nil, b)
		c:SetSize(16, 16)
		c:SetPoint("TOPRIGHT", b, "TOPRIGHT", 4, 4)
		c:SetFrameLevel((b.GetFrameLevel and b:GetFrameLevel() or 1) + 5)
		c.Fondo = K.Plano(c, "peligro", "ARTWORK", 0)
		c.Fondo:SetAllPoints(c)
		c.Texto = K.Texto(c, "pequeno", "texto", "OVERLAY")
		c.Texto:SetPoint("CENTER", c, "CENTER", 0, 0)
		-- Solo su clic izquierdo es suyo: el derecho (el menú de Alfa) y el
		-- arrastre (mover el botón) pasan al botón de Alfa, como si no estuviera.
		-- (SetPassThroughButtons es protegida: se reenvía a mano.)
		if c.RegisterForClicks then c:RegisterForClicks("LeftButtonUp") end
		if c.RegisterForDrag then c:RegisterForDrag("LeftButton") end
		local function alPadre(script, ...)
			local fn = b.GetScript and b:GetScript(script)
			if fn then K.Llamar(fn, b, ...) end
		end
		N.Clic(c, function(self)
			K.OcultarInfo(self)
			N.VerAvisos()
		end)
		c:SetScript("OnMouseUp", function(self, boton)
			if boton ~= "RightButton" then return end
			K.OcultarInfo(self)
			if self.IsMouseOver and not self:IsMouseOver() then return end
			alPadre("OnClick", "RightButton")
		end)
		c:SetScript("OnDragStart", function(self) K.OcultarInfo(self) alPadre("OnDragStart") end)
		c:SetScript("OnDragStop", function() alPadre("OnDragStop") end)
		c:SetScript("OnEnter", function(self)
			-- 1.4.0 (117): lo último que no viste, y la calma si está puesta.
			local lineas = N.LineasSinVer(3)
			K.MostrarInfo(self, N.TextoSinVer(), lineas and (lineas .. "\n" .. L["Clic: ver tus avisos"]) or L["Clic: ver tus avisos"])
		end)
		c:SetScript("OnLeave", function(self) K.OcultarInfo(self) end)
		b.alfaContador = c
	end
	local c = b.alfaContador
	if n > 0 then
		K.Escribir(c.Texto, n > 9 and "9+" or tostring(n))
		c:SetWidth(n > 9 and 22 or 16)
		c:Show()
	else
		c:Hide()
	end
end
N.PintarContadorPerdidos = pintarContador

-- «3 avisos sin ver» (el globito, la campanita y el botón del minimapa).
function N.TextoSinVer(n)
	n = n or N.AvisosSinVer()
	if n <= 0 then return L["No tienes avisos sin ver"] end
	return N.Plural(n, L["%d aviso sin ver"], L["%d avisos sin ver"])
end

-- 1.4.0 (117): para los globos de la campanita y del globito del minimapa: lo
-- último que no viste (hasta `cuantos` títulos, cortados a 48 letras) y cómo
-- va la calma. -> texto con renglones | nil
local function corto(s, tope)
	local n, fin = 0, nil
	for i in s:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
		n = n + 1
		if n > tope then fin = i break end
	end
	if not fin then return s end
	return (s:sub(1, fin - 1):gsub("%s+$", "")) .. "\226\128\166"
end
function N.LineasSinVer(cuantos)
	cuantos = tonumber(cuantos) or 3
	local renglones, n = {}, 0
	for _, e in ipairs(N.Avisos()) do -- (1.7.2: en el orden de la ventana)
		if not e.visto then
			n = n + 1
			if n <= cuantos then
				local t = (e.titulo ~= "" and e.titulo) or e.texto or ""
				if t ~= "" then
					local hora = (e.hora or "") ~= "" and (e.hora .. "  ") or ""
					renglones[#renglones + 1] = hora .. corto(t, 48)
				end
			end
		end
	end
	if n > cuantos and #renglones > 0 then
		renglones[#renglones + 1] = N.Plural(n - cuantos, L["y %d más"], L["y %d más [plural]"])
	end
	local calma = N.TextoCalma and N.TextoCalma()
	if calma then renglones[#renglones + 1] = (K and K.Tenir and K.Tenir("aviso", calma)) or calma end
	if #renglones == 0 then return nil end
	return concat(renglones, "\n")
end

-- La ventana «Avisos» (1.3.7: antes «Lo que me perdí»; la abre la campanita
-- de la ventana de Alfa, el globito del minimapa, el menú y /alfa avisos).
-- Abrirla no marca nada como visto: eso es «Marcar todo como visto» o el
-- botón de cada aviso.
local ventana, ui = nil, {}
local DE_DONDE = { calma = "Mientras tenías la calma", entrada = "Mientras entrabas", lya = "Te lo dijo Lya",
	apagado = "Apagado en el Centro de avisos", callado = "Callado: se repetía mucho", -- (1.3.9)
	tranquilo = "Callado: Alfa está en Tranquilo" } -- (1.5.9)
-- 1.3.7: los filtros de arriba: «Todos», «Sin ver» y uno por módulo con avisos
-- (los 4 con más), más «Otros» para los que no son de ninguno.
local filtro = "todos"
local FILTROS_MODULO = 4
-- 1.5.0 (U30): las pestañas por origen (las mismas claves de DE_DONDE).
local PESTANAS_ORIGEN = {
	{ valor = "deentrada", origen = "entrada", texto = "Al entrar" },
	{ valor = "decalma", origen = "calma", texto = "Con la calma" },
	{ valor = "delya", origen = "lya", texto = "De Lya" },
}
local ORIGEN_DE = {}
for _, o in ipairs(PESTANAS_ORIGEN) do ORIGEN_DE[o.valor] = o.origen end
local function claveFiltro(e)
	local spec = N.ModuloDeAviso(e)
	return spec and spec.id or "otros"
end
function N.FiltroAvisos(v)
	if v ~= nil then filtro = v end
	return filtro
end
local function opcionesFiltro(todos)
	local sinVer, por, orden = 0, {}, {}
	for _, e in ipairs(todos) do
		if not e.visto then sinVer = sinVer + 1 end
		local k = claveFiltro(e)
		if not por[k] then por[k] = 0 orden[#orden + 1] = k end
		por[k] = por[k] + 1
	end
	local opciones = { { valor = "todos", texto = L["Todos"], cuenta = #todos } }
	-- (1.4.0: si todos están sin ver, «Sin ver» es lo mismo que «Todos»: no va,
	-- y así los filtros caben sin cortarse.)
	if sinVer > 0 and sinVer < #todos then opciones[#opciones + 1] = { valor = "sinver", texto = L["Sin ver"], cuenta = sinVer } end
	-- 1.5.0 (U30): una sola ventana de «lo que te perdiste»: también por de
	-- dónde vino (al entrar, con la calma, de Lya), si separa algo.
	for _, o in ipairs(PESTANAS_ORIGEN) do
		local n = 0
		for _, e in ipairs(todos) do if e.origen == o.origen then n = n + 1 end end
		if n > 0 and n < #todos then opciones[#opciones + 1] = { valor = o.valor, texto = L[o.texto], cuenta = n } end
	end
	local mods = {}
	for _, k in ipairs(orden) do if k ~= "otros" then mods[#mods + 1] = k end end
	table.sort(mods, function(a, b) if por[a] ~= por[b] then return por[a] > por[b] end return a < b end)
	local hayOtros = por.otros ~= nil
	for i, k in ipairs(mods) do
		if i > FILTROS_MODULO then hayOtros = true break end
		local spec = N.ModuloPorId and N.ModuloPorId(k)
		opciones[#opciones + 1] = { valor = k, texto = spec and spec.nombre or k, icono = spec and spec.icono or nil, cuenta = por[k] }
	end
	-- «Otros» solo si separa algo (con un solo tipo de aviso no hace falta).
	if hayOtros and #mods > 0 then
		local n = 0
		for _, e in ipairs(todos) do
			local k = claveFiltro(e)
			local listado = false
			for i = 1, math.min(#mods, FILTROS_MODULO) do if mods[i] == k then listado = true end end
			if not listado then n = n + 1 end
		end
		opciones[#opciones + 1] = { valor = "otros", texto = L["Otros"], cuenta = n }
	end
	return opciones, mods
end
local function pasaFiltro(e, mods)
	if filtro == "todos" then return true end
	if filtro == "sinver" then return not e.visto end
	if ORIGEN_DE[filtro] then return e.origen == ORIGEN_DE[filtro] end
	local k = claveFiltro(e)
	if filtro == "otros" then
		for i = 1, math.min(#mods, FILTROS_MODULO) do if mods[i] == k then return false end end
		return true
	end
	return k == filtro
end
-- 1.4.0 (63): la lista va por día (Hoy, Ayer, la fecha) y, dentro de cada
-- día, por módulo (Bolsas · 2, Ruta · 3...). El día sale de la hora del
-- aviso (e.t, la del servidor); uno sin hora va a «Antes».
local function diaDe(e)
	local t = tonumber(e and e.t)
	if not (t and t > 0 and date) then return "?" end
	return date("%Y-%m-%d", t)
end
local DIAS_SEMANA = { "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado" }
function N.NombreDiaAviso(dia, t)
	if dia == "?" then return L["Antes"] end
	local ahora = reloj()
	if date and dia == date("%Y-%m-%d", ahora) then return L["Hoy"] end
	if date and dia == date("%Y-%m-%d", ahora - 86400) then return L["Ayer"] end
	t = tonumber(t)
	if t and date then
		local d = date("*t", t)
		if d and DIAS_SEMANA[d.wday] then
			return format(L["El %s %d/%d"], L[DIAS_SEMANA[d.wday]], d.day, d.month)
		end
	end
	return dia
end
-- -> { { dia, nombre, n, modulos = { { clave, nombre, icono, lista } } } }
function N.AgruparAvisos(lista)
	local dias, porDia = {}, {}
	for _, e in ipairs(lista) do
		local d = diaDe(e)
		local g = porDia[d]
		if not g then
			g = { dia = d, nombre = N.NombreDiaAviso(d, e.t), n = 0, modulos = {}, porMod = {} }
			porDia[d] = g
			dias[#dias + 1] = g
		end
		g.n = g.n + 1
		local k = claveFiltro(e)
		local m = g.porMod[k]
		if not m then
			local spec = k ~= "otros" and N.ModuloPorId and N.ModuloPorId(k) or nil
			m = { clave = k, nombre = spec and spec.nombre or L["Otros"], icono = spec and spec.icono or "ic-aviso", lista = {} }
			g.porMod[k] = m
			g.modulos[#g.modulos + 1] = m
		end
		m.lista[#m.lista + 1] = e
	end
	for _, g in ipairs(dias) do g.porMod = nil end
	return dias
end

-- Los bloques de la lista agrupada (se reusan): títulos de día, renglones de
-- módulo y una rejilla por grupo.
local function nuevaLista(padre)
	local b = CreateFrame("Frame", nil, padre)
	b.dias, b.mods, b.rejs = {}, {}, {}
	b.grupos = {}
	function b:Llenar(grupos) self.grupos = grupos or {} end
	function b:Acomodar(ancho)
		local y, nd, nm = 0, 0, 0
		for gi, g in ipairs(self.grupos) do
			nd = nd + 1
			local s = self.dias[nd]
			if not s then s = K.Seccion(self, "") self.dias[nd] = s end
			s:Set(g.nombre, { cuenta = g.n })
			s:ClearAllPoints()
			s:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			s:SetWidth(ancho)
			s:Show()
			y = y + s:Acomodar(ancho) + K.ESP.s
			for _, m in ipairs(g.modulos) do
				nm = nm + 1
				local h = self.mods[nm]
				if not h then
					h = CreateFrame("Frame", nil, self)
					h.Icono = K.Icono(h, "ic-aviso", 14, "textoSuave")
					h.Icono:SetPoint("LEFT", h, "LEFT", 2, 0)
					h.Texto = K.Texto(h, "pequeno", "textoSuave")
					h.Texto:SetPoint("LEFT", h.Icono, "RIGHT", 6, 0)
					self.mods[nm] = h
				end
				K.SetIcono(h.Icono, m.icono or "ic-aviso", "textoSuave")
				K.Escribir(h.Texto, format("%s  \194\183  %d", m.nombre, #m.items))
				h:ClearAllPoints()
				h:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
				h:SetSize(ancho, 18)
				h:Show()
				y = y + 18 + 4
				local r = self.rejs[nm]
				if not r then r = K.Rejilla(self, { min = 440, gap = K.ESP.s, variante = "normal" }) self.rejs[nm] = r end
				r:Llenar(m.items)
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
				r:Show()
				y = y + r:Acomodar(ancho) + K.ESP.m
			end
			if gi < #self.grupos then y = y + K.ESP.s end
		end
		for i = nd + 1, #self.dias do self.dias[i]:Hide() end
		for i = nm + 1, #self.mods do self.mods[i]:Hide() end
		for i = nm + 1, #self.rejs do self.rejs[i]:Llenar({}) self.rejs[i]:Hide() end
		self:SetSize(ancho, math.max(1, y))
		return y
	end
	return b
end

local function llenarVentana()
	if not ventana then return end
	local items = {}
	local todos = N.Avisos()
	local opciones, mods = opcionesFiltro(todos)
	local existe = false
	for _, o in ipairs(opciones) do if o.valor == filtro then existe = true end end
	if not existe then filtro = "todos" end
	if ui.filtros then
		ui.filtros:SetOpciones(opciones)
		ui.filtros:SetValor(filtro)
		K.Mostrar(ui.filtros, #opciones > 2 or (#opciones == 2 and opciones[2].valor == "sinver"))
	end
	local lista = {}
	for _, e in ipairs(todos) do if pasaFiltro(e, mods) then lista[#lista + 1] = e end end
	local tarjetaDe = {}
	for _, e in ipairs(lista) do
		local ir = N.IrDeAviso(e)
		local nuevo = not e.visto
		local partes = {}
		if (e.hora or "") ~= "" then partes[#partes + 1] = e.hora end
		if nuevo then partes[#partes + 1] = L["no lo viste"] end
		if e.origen and DE_DONDE[e.origen] then partes[#partes + 1] = L[DE_DONDE[e.origen]] end
		local linea = concat(partes, "  \194\183  ")
		local cuerpo = (e.titulo ~= "" and e.texto ~= "") and e.texto or ""
		if cuerpo ~= "" then linea = linea ~= "" and (linea .. "\n" .. cuerpo) or cuerpo end
		items[#items + 1] = {
			alfaAviso = e,
			icono = e.icono or "ic-aviso",
			titulo = e.titulo ~= "" and e.titulo or e.texto,
			texto = linea,
			tono = nuevo and "aviso" or "neutro",
			elegida = nuevo or nil,
			accion = ir and { texto = ir.texto, alClic = function()
				N.MarcarVisto(e)
				K.Llamar(ir.alClic)
			end } or (nuevo and { texto = L["Visto"], alClic = function() N.MarcarVisto(e) end }) or nil,
			secundaria = { texto = L["Quitar"], alClic = function() N.OlvidarAviso(e) end },
		}
	end
	-- 1.4.0 (63): por día y por módulo.
	for _, it in ipairs(items) do tarjetaDe[it.alfaAviso] = it end
	local grupos = N.AgruparAvisos(lista)
	for _, g in ipairs(grupos) do
		for _, m in ipairs(g.modulos) do
			m.items = {}
			for _, e in ipairs(m.lista) do m.items[#m.items + 1] = tarjetaDe[e] end
		end
	end
	ui.rejilla:Llenar(grupos)
	local n = N.AvisosSinVer()
	K.Escribir(ui.resumen.Texto, #todos == 0 and ""
		or (n > 0 and (N.TextoSinVer(n) .. ". " .. L["Lo más nuevo va arriba."]) or L["Ya viste todo. Lo más nuevo va arriba."]))
	K.Mostrar(ui.resumen, #todos > 0)
	if ui.vacio.Set then
		ui.vacio:Set({ lobo = "dormido", titulo = L["Todo tranquilo"],
			texto = L["No hay avisos. Aquí quedan los últimos que te dio Alfa y los que se fueron sin que los vieras."], sinSalida = true })
	end
	K.Mostrar(ui.vacio, #todos == 0)
	K.Mostrar(ui.rejilla, #todos > 0)
	-- 1.4.0 (113)
	local calma, modo = N.TextoCalma()
	if ui.calma then
		if calma then ui.calma:Set(modo == "dnd" and (calma .. " " .. L["Escribe /dnd otra vez en el chat para quitarlo."]) or calma, modo ~= "dnd") end
		K.Mostrar(ui.calma, calma ~= nil)
	end
	-- 1.4.0 (112): apagados, con su porqué.
	if ui.marcar then ui.marcar:SetActivo(n > 0, #todos > 0 and L["Ya viste todo."] or L["No hay avisos todavía."]) end
	if ui.borrar then ui.borrar:SetActivo(#todos > 0, L["No hay avisos todavía."]) end
	local ancho = ventana:AnchoCuerpo()
	local h = ui.pila:Acomodar(ancho)
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", ventana.Cuerpo, "TOPLEFT", ventana.margen, -ventana.margen)
	ventana:SetAltoContenido(h + 2 * ventana.margen)
end
refrescarVentana = function() if ventana and ventana:IsShown() then llenarVentana() end end

local function parrafo(p, color)
	local f = CreateFrame("Frame", nil, p)
	f.Texto = K.Texto(f, "nota", color or "textoTenue")
	f.Texto:SetPoint("TOPLEFT")
	function f:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho) self:SetHeight(h) return h end
	return f
end

-- 1.4.0 (113): la franja de la calma: el reloj, cuánto falta y su botón a la derecha.
local function franjaCalma(p)
	local f = CreateFrame("Frame", nil, p)
	f.caja = K.Caja(f, { fondo = "elevado", borde = "linea", corte = K.CORTE.control })
	f.Icono = K.Icono(f, "ic-reloj", 16, "aviso")
	f.Texto = K.Texto(f, "cuerpo", "texto")
	f.Boton = K.Boton(f, L["Quitar la calma"], function() N.Calma("no") refrescarVentana() end, { tipo = "secundario" })
	function f:Set(texto, conBoton)
		K.Escribir(self.Texto, texto or "")
		self.Boton:SetShown(conBoton and true or false)
	end
	function f:Acomodar(ancho)
		local pad = K.ESP.m
		local bw = self.Boton:IsShown() and (K.num(self.Boton:AnchoNatural(), 120) + K.ESP.m) or 0
		local tw = max(80, ancho - pad * 2 - 16 - K.ESP.s - bw)
		local th = K.Parrafo(self.Texto, tw)
		local alto = max(K.ALTO.boton, th) + 2 * K.ESP.s
		self.Icono:ClearAllPoints()
		self.Icono:SetPoint("LEFT", self, "LEFT", pad, 0)
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("LEFT", self.Icono, "RIGHT", K.ESP.s, 0)
		self.Boton:ClearAllPoints()
		self.Boton:SetPoint("RIGHT", self, "RIGHT", -K.ESP.s, 0)
		self:SetSize(ancho, alto)
		return alto
	end
	return f
end

local function armarVentana()
	ventana = K.Ventana({ nombre = "AlfaPerdidos", titulo = L["Avisos"], icono = "ic-aviso", ancho = 540, alto = 500, desplazar = true })
	ventana:SetTitulo(L["Avisos"], L["Lo que Alfa te dijo, por día y por módulo"], "ic-aviso")
	ventana.alAcomodar = llenarVentana
	local p = K.Pila(ventana.Cuerpo, { espacio = K.ESP.base })
	ui.pila = p
	ui.resumen = p:Agregar(parrafo(p, "textoSuave"))
	-- 1.4.0 (113): con la calma puesta, arriba, cuánto le falta y «Quitar la calma».
	ui.calma = p:Agregar(franjaCalma(p))
	-- 1.3.7: filtros por tipo y un estado vacío con el lobo dormido.
	ui.filtros = p:Agregar(K.Segmentos(p, { alCambiar = function(v) filtro = v llenarVentana() end }))
	ui.vacio = p:Agregar(K.Vacio(p, {}), { espacio = K.ESP.l })
	ui.rejilla = p:Agregar(nuevaLista(p)) -- 1.4.0 (63): por día y por módulo
	ui.marcar = K.Boton(ventana, L["Marcar todo como visto"], function() N.MarcarAvisosVistos() end, { tipo = "secundario" })
	ui.borrar = K.Boton(ventana, L["Borrar"], function()
		K.Dialogo({ titulo = L["¿Borrar todos los avisos?"], texto = L["La lista queda vacía. Lo que Alfa te diga después vuelve a aparecer aquí."],
			aceptar = L["Borrar"], peligro = true, alAceptar = function() N.OlvidarAvisos() end })
	end, { tipo = "fantasma" })
	ventana:SetPie({ K.Boton(ventana, L["Cerrar"], function() ventana:Cerrar() end, { tipo = "primario" }) }, { ui.borrar, ui.marcar })
end

-- pestana (1.5.0, U30): "todos" | "sinver" | "deentrada" | "decalma" | "delya"
-- | la clave de un módulo; sin ella, la última que miraste.
function N.VerAvisos(pestana)
	if not K then return end
	if type(pestana) == "string" and pestana ~= "" then filtro = pestana end
	if not ventana then armarVentana() end
	ventana:Abrir()
	llenarVentana()
	-- 1.3.7: el juego mide mal un texto antes de su primer dibujo (las
	-- pastillas de los filtros salían «Mun…»): se acomoda otra vez al siguiente cuadro.
	if N.Una then N.Una("momentos.avisosOtraVez", 0, function() if refrescarVentana then refrescarVentana() end end) end
	return ventana
end
N.VerPerdidos = N.VerAvisos -- (/alfa perdi y quien lo llamaba así)

-- El renglón del menú de Alfa (motor/Alfa/UI/Options.lua, O.MenuItems).
function N.MenuAvisos()
	local n = N.AvisosSinVer()
	local t = L["Avisos"]
	if n > 0 then t = t .. "  (" .. n .. ")" end
	return { text = t, icon = "ic-aviso", onClick = function() N.VerAvisos() end }
end
N.MenuPerdidos = N.MenuAvisos

-- Lo que sale en pantalla queda en la lista (Kit/Ventanas.lua dispara ALFA_AVISO).
if N.Escuchar then
	N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" then pcall(N.AvisoReciente, o, o.origen) end end)
end
-- Al entrar, el globito del minimapa con lo que quedó sin ver (el botón se arma al entrar).
if N.AlConectar then
	N.AlConectar(function()
		if N.Una then N.Una("nucleo.contadorAvisos", 2, function() pcall(pintarContador) end) else pcall(pintarContador) end
	end)
end

---------------------------------------------------------------------------
-- /alfa calma
---------------------------------------------------------------------------
local function aviso(o)
	if K and K.Aviso then return K.Aviso(o) end
end

local function terminarCalma()
	despertar() -- lo que esperaba la calma sale ya
	local estaba = calmaAvisada
	calmaAvisada = nil
	if not estaba then return end
	local n = N.PerdidosSinVer()
	aviso({ titulo = L["Se acabó la calma"], pedido = true, lya = false, icono = "ic-aviso",
		texto = n > 0 and N.Plural(n, L["Te guardé %d cosa mientras tanto."], L["Te guardé %d cosas mientras tanto."])
			or L["No pasó nada importante mientras tanto."],
		accion = n > 0 and { texto = L["Ver mis avisos"], alClic = N.VerPerdidos } or nil })
end

-- modo: "30" | "60" | "sesion" | "no" -> true
function N.Calma(modo)
	modo = tostring(modo or ""):lower()
	local d = datos()
	if modo == "no" or modo == "off" or modo == "nada" or modo == "fin" then
		calmaSesion = false
		d.calmaHasta = nil
		if N.Quitar then N.Quitar("nucleo.calmaFin") end
		terminarCalma()
		return false
	end
	local seg
	if modo == "sesion" or modo == "sesión" or modo == "session" then
		calmaSesion = true
		d.calmaHasta = nil
	else
		local m = tonumber(modo:match("(%d+)")) or 30
		if modo:find("h") then m = m * 60 end
		m = max(5, min(240, m))
		seg = m * 60
		calmaSesion = false
		d.calmaHasta = reloj() + seg
		if N.Una then N.Una("nucleo.calmaFin", seg + 1, function() if not N.EnCalma() then terminarCalma() end end) end
	end
	calmaAvisada = "si"
	aviso({ titulo = L["No molestar"], pedido = true, lya = false, icono = "ic-aviso", importante = "siempre",
		texto = seg and format(L["Durante %s Alfa no te avisa nada que no sea urgente. Lo que llegue queda en tus avisos (la campanita)."],
				seg < 3600 and format(L["%d min"], floor(seg / 60)) or N.Plural(floor(seg / 3600), L["%d hora"], L["%d horas"]))
			or L["Hasta que salgas del juego Alfa no te avisa nada que no sea urgente. Lo que llegue queda en tus avisos (la campanita)."],
		accion = { texto = L["Quitar la calma"], alClic = function() N.Calma("no") end } })
	if N.Emitir then pcall(N.Emitir, "ALFA_CALMA", true) end
	return true
end

if N.Comando then
	N.Comando("calma", function(resto)
		local r = type(resto) == "string" and resto:match("^%s*(%S*)") or ""
		if r == "" then
			if N.EnCalma() and not dnd() then N.Calma("no") else N.Calma("30") end
		else
			N.Calma(r)
		end
	end, L["no molestar: /alfa calma 30 | 60 | sesion | no"])
	N.Comando("perdi", function() N.VerAvisos() end, L["abre tus avisos"])
	N.Comando("avisos", function() N.VerAvisos() end, L["abre tus avisos (la campanita)"])
end

---------------------------------------------------------------------------
-- El resumen de nivel (17, 18, 34): uno solo, después de la animación del juego.
---------------------------------------------------------------------------
local resumen -- { nivel, desde, mostrado }

function N.ResumenNivelCubre(_que)
	if not resumen then return false end
	if resumen.mostrado then return ahora() - resumen.mostrado < 60 end
	return ahora() - resumen.desde < 60
end

local function irA(tipo)
	local Cerca = rawget(_G, "AlfaCerca")
	if type(Cerca) == "table" and type(Cerca.Ir) == "function" then
		local ok, puesto = pcall(Cerca.Ir, tipo)
		if ok and puesto and N.EmpezarRuta then N.EmpezarRuta() end
		return
	end
end

-- 1.5.0: lo que tu instructor ya te enseña, de lo que Alfa leyó en él (Hoy, Nivel.lua).
local function porAprender(lv)
	local f = rawget(N, "PorAprender")
	if type(f) ~= "function" or not lv then return 0 end
	local ok, n = pcall(f, lv)
	return ok and tonumber(n) or 0
end

local mostrarResumen
mostrarResumen = function()
	local r = resumen
	if not r or r.mostrado then return end
	-- Los recálculos del nivel primero (las cuentas de abajo los necesitan).
	if N.EnEspera("pesado") > 0 and ahora() - r.desde < 15 then
		-- (sin ocupar el turno de lo que se ve mientras tanto)
		if N.Una then N.Una("nucleo.resumenEspera", 0.5, function() N.AlLibre("nucleo.resumenNivel", mostrarResumen, 2) end) end
		return
	end
	r.mostrado = ahora()
	local lv = r.nivel or num(UnitLevel and UnitLevel("player"))
	if not lv then return end
	-- 1.4.6: cada parte con su clave y su botón (el festejo de nivel las usa).
	local items = {}
	local B = rawget(_G, "AlfaBuilds")
	if type(B) == "table" and type(B.SiguienteTalento) == "function" and not (N.Ajuste and N.Ajuste("builds.aviso") == false) then
		local ok, s = pcall(B.SiguienteTalento)
		if ok and type(s) == "table" and s.ahora and (tonumber(s.libres) or 0) > 0 then
			-- 1.8.3 (45): dice qué talento sigue en tu plan y, con «Aplicar», lo pones sin abrir Talentos
			-- (el mismo diálogo de Talentos: vista previa, fuera de combate). Sin «Aplicar» disponible, «Ver talentos».
			local cual = type(s.nombre) == "string" and not secreto(s.nombre) and s.nombre ~= "" and s.nombre or nil
			local texto = N.Plural(s.libres, L["%d punto de talento"], L["%d puntos de talento"])
			if cual then texto = texto .. " (" .. format(L["sigue %s"], cual) .. ")" end
			local aplicar = type(B.Aplicar) == "function"
			items[#items + 1] = { clave = "talento", texto = texto,
				boton = aplicar and { texto = L["Aplicar"], alClic = function() B.Aplicar() end }
					or { texto = L["Ver talentos"], alClic = function() if B.Abrir then B.Abrir() end end } }
			N.Anotar("talento:" .. lv)
		end
	end
	local n = porAprender(lv)
	if n > 0 then
		items[#items + 1] = { clave = "hechizos", texto = N.Plural(n, L["%d habilidad por aprender"], L["%d habilidades por aprender"]),
			boton = { texto = L["Llévame a entrenar"], alClic = function() irA("class") end } }
		N.Anotar("entrenador:" .. lv)
	end
	local Mz = rawget(_G, "AlfaMazmorras")
	-- 1.3.7: solo con los datos ya cargados (cargarlos aquí pesa en tu primer
	-- nivel). 1.5.0: los datos propios de Alfa (AlfaDatos), no el Codex del motor.
	local AD = rawget(_G, "AlfaDatos")
	local okX, codex = false, false
	if type(AD) == "table" and type(AD.Listo) == "function" then okX, codex = pcall(AD.Listo) end
	if okX and codex and type(Mz) == "table" and type(Mz.Recomendada) == "function" then
		local ok, d = pcall(Mz.Recomendada)
		if ok and type(d) == "table" and tonumber(d.min) == lv and not d.hecha and type(d.nombre) == "string" then
			items[#items + 1] = { clave = "mazmorra", texto = format(L["ya puedes ir a %s"], d.nombre),
				boton = { texto = L["Ver la mazmorra"], alClic = function() if Mz.Abrir then Mz.Abrir(d.key) end end } }
		end
	end
	-- 1.4.6: el festejo de nivel (Alfa_Inicio/Nivel.lua) lo dice en su anuncio y
	-- en su ventana: una sola voz. Sin anuncio grande, agrega lo que ganaste aquí.
	local Fe = rawget(N, "FestejoNivel")
	if type(Fe) == "function" then
		local okF, tomado = pcall(Fe, lv, items)
		if okF and tomado then
			local t = {}
			for i, it in ipairs(items) do t[i] = it.texto end
			N.UltimoResumenNivel = { nivel = lv, partes = t, festejo = true }
			return
		end
	end
	local partes, botones = {}, {}
	for _, it in ipairs(items) do
		partes[#partes + 1] = it.texto
		if it.boton then botones[#botones + 1] = it.boton end
	end
	if #partes == 0 then return end
	while #botones > 2 do tremove(botones) end
	N.UltimoResumenNivel = { nivel = lv, partes = partes }
	aviso({ id = "nivel", titulo = format(L["¡Nivel %d!"], lv), texto = concat(partes, "  \194\183  "), icono = "ic-nivel",
		tono = "exito", prioridad = 2, sonido = "nivel", acciones = botones, duracion = 14, lya = false, alfaTurno = true })
end

if N.Evento then
	N.Evento("PLAYER_LEVEL_UP", function(_, lv)
		nivel.desde, nivel.visto, nivel.n = ahora(), nil, num(lv)
		if banco() or (N.Ajuste and N.Ajuste("nucleo.resumenNivel") == false) then resumen = nil return end
		resumen = { nivel = nivel.n, desde = ahora() }
		N.AlLibre("nucleo.resumenNivel", mostrarResumen, 2)
	end)
	-- Pantallas de carga
	N.Evento("LOADING_SCREEN_ENABLED", function() enCarga = true end)
	N.Evento("LOADING_SCREEN_DISABLED", function()
		enCarga = false
		cargaHasta = ahora() + CALMA_CARGA
		despertar()
	end)
	N.Evento("PLAYER_ENTERING_WORLD", function()
		enCarga = false
		cargaHasta = max(cargaHasta, ahora() + CALMA_CARGA)
		pnj.abierto = false
		despertar()
	end)
	-- Cinemáticas
	N.Evento("CINEMATIC_START", function() cine, cineDesde = true, ahora() end)
	N.Evento("CINEMATIC_STOP", function() cine = false despertar() end)
	N.Evento("PLAY_MOVIE", function() cine, cineDesde = true, ahora() end)
	N.Evento("STOP_MOVIE", function() cine = false despertar() end)
	for _, n in ipairs({ "MovieFrame", "CinematicFrame" }) do
		local f = rawget(_G, n)
		if type(f) == "table" and type(f.HookScript) == "function" then
			pcall(f.HookScript, f, "OnHide", function() cine = false despertar() end)
		end
	end
	-- Hablando con un PNJ
	local function abre() if not pnj.abierto then pnj.abierto, pnj.desde = true, ahora() end end
	local function cierra() pnj.abierto = false despertar() end
	for _, ev in ipairs({ "GOSSIP_SHOW", "MERCHANT_SHOW", "QUEST_DETAIL", "QUEST_GREETING", "QUEST_PROGRESS",
		"QUEST_COMPLETE", "TRAINER_SHOW", "TAXIMAP_OPENED" }) do N.Evento(ev, abre) end
	for _, ev in ipairs({ "GOSSIP_CLOSED", "MERCHANT_CLOSED", "QUEST_FINISHED", "TRAINER_CLOSED", "TAXIMAP_CLOSED" }) do
		N.Evento(ev, cierra)
	end
	N.Evento("PLAYER_REGEN_ENABLED", function()
		if enInstancia() then finPelea = ahora() end -- (1.7.8, 14)
		despertar()
	end)
	-- 1.7.8 (14): vencer a un jefe suelta la calma de la mazmorra (ya puedes leer con calma).
	N.Evento("ENCOUNTER_END", function(_, _, _, _, _, exito)
		if num(exito) == 1 then finPelea = -huge despertar() end
	end)
	-- 1.7.8 (15): al salir de una instancia, lo que esperó adentro sale junto en una tarjeta.
	local estabaDentro = enInstancia()
	local function alCambiar()
		local dentro = enInstancia()
		if estabaDentro and not dentro then
			finPelea = -huge
			N.JuntarAlSalir()
		end
		estabaDentro = dentro
	end
	N.Evento("PLAYER_ENTERING_WORLD", alCambiar)
	N.Evento("ZONE_CHANGED_NEW_AREA", alCambiar)
	-- /dnd: al quitarlo, lo que se guardó.
	local estabaDnd = false
	N.Evento("PLAYER_FLAGS_CHANGED", function()
		local d = dnd()
		if d and not estabaDnd then calmaAvisada = calmaAvisada or "dnd" end
		if estabaDnd and not d and not N.EnCalma() then terminarCalma() despertar() end
		estabaDnd = d
	end)
end
if N.AlConectar then
	N.AlConectar(function()
		pcall(pintarContador)
		-- La calma por tiempo sigue después de un /reload.
		local h = tonumber(datos().calmaHasta) or 0
		if h > reloj() and N.Una then
			calmaAvisada = "si"
			N.Una("nucleo.calmaFin", h - reloj() + 1, function() if not N.EnCalma() then terminarCalma() end end)
		elseif h > 0 then
			datos().calmaHasta = nil
		end
	end)
end

---------------------------------------------------------------------------
-- 1.3.9 (67): el Centro de avisos. Cada tipo de aviso es la firma de su
-- módulo (Kit/Firmas.lua) con su interruptor (nucleo.avisos.<firma>) y un
-- botón «Probar». Apagado, el aviso no sale (queda en la campanita); lo
-- urgente, lo importante «siempre» y lo que pides tú salen igual.
---------------------------------------------------------------------------
local refrescarCentro -- abajo
local function prioridadAviso(o)
	if o.prioridad ~= nil then return prioridad(o.prioridad) end
	if o.importante == "siempre" then return 1 end
	if o.importante then return 2 end
	if o.detalle then return 4 end
	return 3
end

function N.AvisoApagado(o)
	if type(o) ~= "table" or o.pedido == true or o.importante == "siempre" then return false end
	local f = o.alfaFirma
	if type(f) ~= "string" or not (N.Ajuste) then return false end
	if N.Ajuste("nucleo.avisos." .. f) ~= false then return false end
	return prioridadAviso(o) > 1
end

---------------------------------------------------------------------------
-- 1.5.9: «Tranquilo», como viene Alfa. Toxic: «hay muchos mensajes». Salta lo
-- urgente, lo que pediste y lo que es ahora o nunca; de lo demás, uno cada
-- nucleo.tope minutos (10) y lo que sobre, a la campanita. Nada se borra.
--   N.Tope() -> segundos (0: sin tope)    N.Tranquilo() -> bool
--   N.TopeCalla(o, p) -> true si este aviso se calla (ya quedó en la campanita)
--   N.TopeAnotar(o, p)   salió uno de los que cuentan
-- Un aviso puede traer: menor = true (en Tranquilo nunca salta: ya está en Hoy,
-- en el rastreador o en el chat) o tope = false (siempre salta).
-- No cuentan: lo importante (prioridad 1 y 2), lo que pediste (un clic en Alfa
-- o un /alfa hace menos de 10 s), el peligro, lo que contesta Rutas (casi todo
-- lo suyo responde a un clic o a una tecla) y lo que te piden tus amigos.
---------------------------------------------------------------------------
local TOCO = 10
local RESPONDEN = { alfa = true, errores = true, enciclopedia = true }
local SIEMPRE = { bolsasLlenas = true }
local topeEn = -huge

function N.Tope()
	if banco() then return 0 end
	return max(0, num(N.Ajuste and N.Ajuste("nucleo.tope")) or 0) * 60
end
function N.Tranquilo() return N.Tope() > 0 end

local function cuentaTope(o, p)
	if p <= 2 or o.importante or o.pedido == true or o.alfaPedido or o.tope == false then return false end
	if o.tono == "peligro" or (o.id ~= nil and SIEMPRE[o.id]) then return false end
	if o.menor then return true end
	local f = o.alfaFirma
	if type(f) ~= "string" or RESPONDEN[f] then return false end
	if f == "ruta" then return p >= 4 end
	if f == "manada" and p < 4 and not o.detalle and (o.accion or o.acciones) then return false end
	return true
end

function N.TopeCalla(o, p)
	local tope = N.Tope()
	if tope <= 0 or type(o) ~= "table" then return false end
	p = prioridad(p)
	if not cuentaTope(o, p) then return false end
	if (N.PidioJugador and N.PidioJugador()) or (N.TocoAlfa and N.TocoAlfa(TOCO)) then return false end
	local detalle = p >= 4 or o.detalle == true
	if not (o.menor or detalle) and ahora() - topeEn >= tope then return false end
	if detalle and not o.menor then
		pcall(N.AvisoReciente, o, "tranquilo")
	else
		pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono or (o.lobo and "ic-lobo") or nil, origen = "tranquilo",
			accion = type(o.accion) == "table" and o.accion or (type(o.acciones) == "table" and o.acciones[1]) or nil,
			pagina = o.pagina }, o))
	end
	return true
end

function N.TopeAnotar(o, p)
	if type(o) == "table" and cuentaTope(o, prioridad(p)) then topeEn = ahora() end
end
function N.TopeOlvidar() topeEn = -huge end -- (para el banco)

-- La migración 14: quien ya tenía Alfa también queda en Tranquilo. Lo que tenía
-- (lo que guardó o lo que venía de fábrica en la 1.5.8) queda en
-- AlfaDB.alfaRuido.antes, y UN aviso se lo dice con «Déjalo como estaba», que lo
-- regresa exacto. «Cuando la llame» no se toca: ya es más callado.
--   N.RuidoAntes() -> { antes = { [ruta] = valor } } | nil   N.DejarComoEstaba() -> bool
local ANTES_159 = {
	{ "nucleo", "tope", 0 }, { "anuncios", "subzona", true }, { "anuncios", "zonaSoloNueva", false },
	{ "manada", "rezagados", true }, { "lya", "frecuencia", "importantes" },
}
function N.Migracion159(db, o)
	local s = type(db) == "table" and type(db.settings) == "table" and db.settings or nil
	if not s or type(db.alfaRuido) == "table" then return end
	if (type(o) == "table" and o.vieja) or (N.CuentaNueva and N.CuentaNueva()) then return end
	local antes = {}
	for _, x in ipairs(ANTES_159) do
		local sec = type(s[x[1]]) == "table" and s[x[1]] or nil
		local v
		if sec then v = sec[x[2]] end
		local queda = x[2] == "frecuencia" and v == "llamada"
		if not queda then
			if v == nil then v = x[3] end
			antes[x[1] .. "." .. x[2]] = v
			if sec then sec[x[2]] = nil end
		end
	end
	db.alfaRuido = { antes = antes }
end
if N.Migracion then N.Migracion(14, N.Migracion159) end

function N.RuidoAntes()
	local db = N.BaseAjustes and N.BaseAjustes()
	local r = type(db) == "table" and db.alfaRuido
	return type(r) == "table" and type(r.antes) == "table" and r or nil
end
function N.DejarComoEstaba()
	local r = N.RuidoAntes()
	if not r then return false end
	for ruta, v in pairs(r.antes) do N.PonerAjuste(ruta, v) end
	N.BaseAjustes().alfaRuido = { visto = true }
	if K and K.Aviso then
		K.Aviso({ titulo = L["Listo: Alfa habla como antes"], icono = "ic-exito", tono = "exito", pedido = true, lya = false,
			texto = L["Si cambias de idea: Ajustes, Estilo y sonido, «¿Cuánto ruido?»."] })
	end
	return true
end

-- Ya eligió él cuánto ruido: el aviso único y «Déjalo como estaba» sobran.
function N.RuidoElegido()
	if N.RuidoAntes() then N.BaseAjustes().alfaRuido = { visto = true } end
end

local function hablaMenos()
	local r = N.RuidoAntes()
	if not r or r.visto or not (K and K.Aviso) then return end
	-- pasada la entrada y sin nada en medio; si no, en un rato
	if not ((N.Entrando and N.Entrando()) or enCombate() or N.EnCalma() or N.Ocupado("aviso", 2)) then
		local a = K.Aviso({ id = "nucleo.hablaMenos", titulo = L["Alfa ahora habla menos"], icono = "ic-aviso", pedido = true, lya = false,
			queEs = false, sonido = false, duracion = 30,
			texto = L["Te avisa lo urgente, lo que pides y lo que es ahora o nunca. Lo demás te espera en Inicio y en la campanita."],
			accion = { texto = L["Déjalo como estaba"], alClic = N.DejarComoEstaba } })
		if type(a) == "table" then
			r.visto = true
			return
		end
	end
	N.Una("nucleo.hablaMenos", 15, hablaMenos)
end
if N.AlConectar and N.Una then
	N.AlConectar(function() if not banco() then N.Una("nucleo.hablaMenos", 20, hablaMenos) end end)
end

-- El orden del Centro: los módulos, y al final Alfa y sus errores.
local ORDEN_CENTRO = { "ruta", "hoy", "lya", "manada", "mundo", "mazmorras", "combate", "curacion", "bolsas",
	"comercio", "oficios", "pesca", "recoleccion", "talentos", "enciclopedia", "comodidades", "alfa", "errores" }
function N.TiposDeAviso()
	local out, ya = {}, {}
	local F = K and K.FIRMAS or {}
	for _, c in ipairs(ORDEN_CENTRO) do
		if F[c] then out[#out + 1] = c ya[c] = true end
	end
	local resto = {}
	for c in pairs(F) do if not ya[c] then resto[#resto + 1] = c end end
	tsort(resto)
	for _, c in ipairs(resto) do out[#out + 1] = c end
	return out
end

local function nombreFirma(c)
	local f = K and K.FIRMAS and K.FIRMAS[c]
	return f and L[f.nombre] or c
end

-- «Probar»: un aviso de muestra de ese tipo (sale aunque esté apagado).
function N.ProbarAviso(c)
	if not (K and K.Aviso) then return nil end
	local f = K.FIRMAS and K.FIRMAS[c]
	if not f then return nil end
	local apagado = N.Ajuste and N.Ajuste("nucleo.avisos." .. c) == false
	local a = K.Aviso({ pedido = true, firma = c, historial = false, agrupar = false, sonido = false, lya = false,
		textura = f.textura, titulo = format(L["Así se ve un aviso de %s"], nombreFirma(c)),
		texto = apagado and L["Ahora está apagado: no te saldrá hasta que lo prendas."]
			or L["Con su color, su ícono y su sonido, para saber de dónde viene sin leerlo."] })
	if K.SonarFirma then K.SonarFirma(c, 2) end
	return a
end

---------------------------------------------------------------------------
-- 1.3.9 (68): lo que se repite mucho en una sesión se calla solo
---------------------------------------------------------------------------
local REPETIR_MAX = 3
N.REPETIR_MAX = REPETIR_MAX
local repetidos = {} -- clave -> { n, callado, titulo }

-- La clave de «lo mismo»: su id o su título (sin números: «Bolsas llenas (3)»
-- y «(4)» son el mismo aviso).
local function claveRepetido(o)
	-- El título y el texto: «Misión lista: El lobo hambriento» y «…: Correo
	-- para Gamon» son avisos distintos; solo los números no cuentan.
	local titulo = type(o.titulo) == "string" and not secreto(o.titulo) and o.titulo or ""
	local texto = type(o.texto) == "string" and not secreto(o.texto) and o.texto or ""
	local t = N.Normalizar(titulo .. " " .. texto)
	t = t and (t:gsub("%d+", "#")) or nil
	-- Con id o clave, también cuenta el texto: «¡Lista! Sigue: X» y «…: Y»
	-- comparten clave pero dicen otra cosa (1.3.9, revisión 1).
	local id = o.id
	if id == nil then id = o.clave end
	if id ~= nil then return "id:" .. tostring(id) .. "|" .. (t or "") end
	if not t then return nil end
	return "t:" .. t
end

function N.Repeticion(o)
	if type(o) ~= "table" or o.repetir == true then return "sale" end
	if N.Ajuste and N.Ajuste("nucleo.callarRepetidos") == false then return "sale" end
	local c = claveRepetido(o)
	if not c then return "sale" end
	local r = repetidos[c]
	if not r then
		r = { n = 0 }
		repetidos[c] = r
	end
	r.n = r.n + 1
	if r.callado then return "callado", c end
	if not secreto(o.titulo) and type(o.titulo) == "string" then r.titulo = o.titulo end
	if r.n > REPETIR_MAX then
		r.callado = true
		if refrescarCentro then pcall(refrescarCentro) end
		return "ultima", c
	end
	return "sale", c
end

-- La última vez: el mismo aviso con «Ya te lo dije» y «Seguir avisando».
function N.AvisoCallado(o, c)
	local nuevo = {}
	for k, v in pairs(o) do nuevo[k] = v end
	local nota = format(L["Ya te lo dije %d veces: no lo repito en esta sesión."], REPETIR_MAX)
	local texto = type(o.texto) == "string" and not secreto(o.texto) and o.texto or ""
	nuevo.texto = texto ~= "" and (texto .. "\n" .. nota) or nota
	local botones = {}
	local primero = type(o.accion) == "table" and o.accion or (type(o.acciones) == "table" and o.acciones[1]) or nil
	if primero then botones[1] = primero end
	botones[#botones + 1] = { texto = L["Seguir avisando"], alClic = function() N.Reactivar(c) end }
	nuevo.accion, nuevo.acciones = nil, botones
	nuevo.duracion = nil
	nuevo.alfaCallado = c
	return nuevo
end

-- 1.8.3 (21): avisos que aprenden. Un TIPO de aviso (su id, o su título sin números)
-- que se va solo o con la X tres veces seguidas deja de salir: queda en «Lo que me
-- perdí». Una sola vez se dice que pasó y cómo volverlo; tocarlo (un botón, un clic)
-- vuelve a contar desde cero. Nunca se callan el peligro, lo urgente, lo importante,
-- lo que pediste ni lo que lleva un botón seguro. Se guarda en tu cuenta (kit.aprendidos).
-- 1.9.1 (36 y 37): lo que dice Lya también aprende. Toxic, del 12 al 20/12: 40 de 66 avisos los dijo ella, y ninguno
-- contaba como ignorado (su globo no se cierra como una tarjeta): «Tus bolsas están llenas» y «Qué vender» salieron 7 y
-- 8 veces sin un solo clic. Ahora, si al volver a decirlo no tocaste el de antes, cuenta; a las N.IGNORADOS_LYA veces se
-- queda en «Lo que me perdí» sin más aviso, y a los N.LYA_VUELVE_DIAS días te lo dice una vez más.
N.IGNORADOS_PARA_CALLAR = 3
N.IGNORADOS_LYA = 2
N.LYA_VUELVE_DIAS = 7
N.LYA_APARTE = 120
-- (no se callan por aquí: lo que te tumbó, y lo que cuenta algo nuevo cada vez, o.suceso: «¡Lista para entregar!»)
N.LYA_NO_CALLA = { ["id:combate.caida"] = true }
local function tipoAviso(o)
	local id = o.id
	if id == nil then id = o.clave end
	if id ~= nil then return "id:" .. tostring(id) end
	local t = type(o.titulo) == "string" and not secreto(o.titulo) and o.titulo or ""
	t = N.Normalizar and N.Normalizar(t) or t
	t = t and (t:gsub("%d+", "#")) or ""
	-- 1.8.3: esta clave se GUARDA en tu cuenta: solo letras sin acento (N.Normalizar puede dejar a medias una «é»; un texto
	-- con UTF-8 roto no se puede volcar ni respaldar). Los acentos se van igual siempre, así que la clave sigue siendo la misma.
	t = t:gsub("[\128-\255]", "")
	return t ~= "" and ("t:" .. t) or nil
end
local function sinAprender(o, prio)
	if o.aprende == false or o.pedido == true or o.alfaPedido or o.importante or o.tono == "peligro" then return true end
	if o.tope == false or (prio or 3) <= 2 or o.alfaCallado or o.alfaPreguntaCallar then return true end
	if type(o.accion) == "table" and o.accion.seguro then return true end
	if type(o.acciones) == "table" then
		for _, b in ipairs(o.acciones) do if type(b) == "table" and b.seguro then return true end end
	end
	return false
end
local function aprendidos()
	local d = N.Datos and N.Datos("kit")
	if not d then return nil end
	if type(d.aprendidos) ~= "table" then d.aprendidos = {} end
	return d.aprendidos
end
-- -> "callado" (no sale; ya quedó en «Lo que me perdí») o "sale", clave
function N.AvisoAprende(o)
	if type(o) ~= "table" then return "sale" end
	local prio = prioridadAviso(o)
	if sinAprender(o, prio) then return "sale" end
	local c = tipoAviso(o)
	local t = c and aprendidos()
	if not t then return "sale" end
	local r = t[c]
	-- (1.9.1: el de Lya de la otra vez se quedó sin tu clic; uno seguido de otro es el mismo rato y no cuenta)
	if r and r.lya and reloj() - (tonumber(r.lya) or 0) >= N.LYA_APARTE then
		r.lya = nil
		N.AvisoAprendeFin(c, "lya", o.titulo)
	end
	if r and r.callado and tonumber(r.hasta) and reloj() >= r.hasta then r.callado, r.hasta = nil, nil end
	if r and r.callado then
		r.seguidos = (r.seguidos or 0)
		pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono or (o.lobo and "ic-lobo") or nil,
			origen = "aprendido", accion = type(o.accion) == "table" and o.accion or (type(o.acciones) == "table" and o.acciones[1]) or nil,
			pagina = o.pagina }, o))
		return "callado", c
	end
	return "sale", c
end
-- Cómo terminó un aviso que salió: "toco" (lo usaste) reinicia; "solo" o "x" suman.
-- "lya": lo dijo ella y no lo tocaste; se calla sin otro aviso (queda en la campanita, con «Volver a avisar»).
function N.AvisoLoDijoLya(c, titulo, o)
	local t = c and aprendidos()
	if not t or N.LYA_NO_CALLA[c] or (type(o) == "table" and o.suceso ~= nil) then return end
	-- (sin botón no hay qué tocar: que no lo toques no dice nada)
	if type(o) == "table" and type(o.accion) ~= "table" and not (type(o.acciones) == "table" and o.acciones[1]) then return end
	local r = t[c] or {}
	t[c] = r
	r.lya = r.lya or reloj()
	if not secreto(titulo) and type(titulo) == "string" then r.titulo = titulo end
end
function N.AvisoAprendeFin(c, como, titulo)
	local t = c and aprendidos()
	if not t then return end
	local r = t[c]
	if como == "toco" then
		if r and not r.callado then t[c] = nil end
		return
	end
	if como ~= "solo" and como ~= "x" and como ~= "lya" then return end
	if r and r.callado then return end
	r = r or {}
	t[c] = r
	r.seguidos = (r.seguidos or 0) + 1
	if not secreto(titulo) and type(titulo) == "string" then r.titulo = titulo end
	if r.seguidos < (como == "lya" and N.IGNORADOS_LYA or N.IGNORADOS_PARA_CALLAR) then return end
	r.callado = true
	local nombre = r.titulo or L["este aviso"]
	if como == "lya" then
		r.hasta = reloj() + N.LYA_VUELVE_DIAS * 86400
		pcall(N.Perdido, { titulo = L["Dejo de avisarte de esto"], icono = "ic-aviso", origen = "aprendido",
			texto = format(L["No tocaste «%s» %d veces seguidas. Queda en «Lo que me perdí»; en una semana te lo digo otra vez."], nombre, r.seguidos),
			accion = { texto = L["Volver a avisar"], alClic = function() N.Reactivar(c) end } })
		return
	end
	if K and K.Aviso then
		K.Aviso({ titulo = L["Dejo de avisarte de esto"], icono = "ic-aviso", pedido = true, lya = false, aprende = false, duracion = 15,
			texto = format(L["No tocaste «%s» tres veces seguidas. Ya no sale; queda en «Lo que me perdí»."], nombre),
			acciones = { { texto = L["Volver a avisar"], alClic = function() N.Reactivar(c) end } } })
	end
end
function N.AvisosAprendidos()
	local t, n = aprendidos(), 0
	for _, r in pairs(t or {}) do if r.callado then n = n + 1 end end
	return n
end

function N.Reactivar(c)
	if c ~= nil then
		repetidos[c] = nil
		local t = aprendidos() -- 1.8.3 (21)
		if t then t[c] = nil end
	end
	if refrescarCentro then pcall(refrescarCentro) end
end
function N.ReactivarTodos()
	repetidos = {}
	local t = aprendidos() -- 1.8.3 (21)
	if t then for c in pairs(t) do t[c] = nil end end
	if refrescarCentro then pcall(refrescarCentro) end
end
function N.Callados()
	local n = 0
	for _, r in pairs(repetidos) do if r.callado then n = n + 1 end end
	return n + (N.AvisosAprendidos and N.AvisosAprendidos() or 0)
end

---------------------------------------------------------------------------
-- El Centro de avisos en la página «Estilo y sonido»: un grupo de ajustes
---------------------------------------------------------------------------
local centroBoton
refrescarCentro = function()
	if centroBoton and centroBoton.SetActivo then centroBoton:SetActivo(N.Callados() > 0, L["No hay avisos callados en esta sesión."]) end
end

function N.GrupoCentroAvisos(padre)
	if not (K and K.GrupoAjustes) then return nil end
	local g = K.GrupoAjustes(padre, { titulo = L["Centro de avisos"] })
	g:Fila({ titulo = L["Callar lo que se repite"],
		texto = format(L["Un aviso que ya salió %d veces en la sesión se calla solo (queda en la campanita). «Seguir avisando» lo vuelve a prender."], REPETIR_MAX),
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.callarRepetidos" }) end })
	g:Fila({ titulo = L["Avisos callados"],
		texto = L["Los que se callaron en esta sesión por repetirse."],
		control = function(fila)
			-- 1.5.7 (oficios, P5): sin nada callado, el botón va apagado con su porqué
			-- (antes salía clicable y el clic no hacía nada que se viera); si aun así
			-- llega un clic sin callados, lo dice.
			centroBoton = K.Boton(fila, L["Reactivar todos"], function()
				local n = N.Callados()
				N.ReactivarTodos()
				if n == 0 then
					N.Imprimir(L["Ya estaba todo activo: no hay avisos callados."])
				else
					N.Imprimir(N.Plural(n, L["Listo: %d aviso vuelve a sonar."], L["Listo: %d avisos vuelven a sonar."]))
				end
			end, { tipo = "secundario" })
			centroBoton:SetActivo(N.Callados() > 0, L["No hay avisos callados en esta sesión."])
			return centroBoton
		end })
	for _, c in ipairs(N.TiposDeAviso()) do
		local f = K.FIRMAS[c]
		g:Fila({ titulo = nombreFirma(c), texto = f.ayuda and L[f.ayuda] or nil,
			control = function(fila)
				local caja = CreateFrame("Frame", nil, fila)
				local sw = K.Interruptor(caja, { clave = "nucleo.avisos." .. c })
				local pb = K.Boton(caja, L["Probar"], function() N.ProbarAviso(c) end, { tipo = "fantasma" })
				sw:ClearAllPoints()
				sw:SetPoint("RIGHT", caja, "RIGHT", 0, 0)
				pb:ClearAllPoints()
				pb:SetPoint("RIGHT", sw, "LEFT", -K.ESP.s, 0)
				caja:SetSize(K.num(pb:GetWidth(), 60) + K.ESP.s + K.num(sw:GetWidth(), 40),
					max(K.num(pb:GetHeight(), 24), K.num(sw:GetHeight(), 24)))
				caja.Interruptor, caja.Probar = sw, pb
				function caja:Leer() sw:Leer() end
				return caja
			end })
	end
	pcall(refrescarCentro)
	return g
end

---------------------------------------------------------------------------
-- Ajustes para la página «Estilo y sonido» (Alfa_Bienvenida): la fila y su búsqueda.
---------------------------------------------------------------------------
local function opcionesSonido()
	return { { valor = "todos", texto = L["Todos"] }, { valor = "importantes", texto = L["Solo los importantes"] },
		{ valor = "ninguno", texto = L["Ninguno [sonidos]"] } }
end

function N.FilaSonidos(grupo)
	grupo:Fila({ titulo = L["Sonidos de Alfa"],
		texto = L["Cada aviso suena suave según su tipo. Con «Solo los importantes», lo demás sale callado."],
		control = function(fila) return K.Desplegable(fila, { opciones = opcionesSonido(), clave = "nucleo.sonidos", ancho = 180 }) end })
end

function N.FilasMomentos(grupo, sinSonidos)
	if not (grupo and grupo.Fila and K) then return end
	if not sinSonidos then N.FilaSonidos(grupo) end
	grupo:Fila({ titulo = L["No molestar"],
		texto = L["Con /alfa calma, Alfa no te avisa nada que no sea urgente por 30 min, 1 h o la sesión. También respeta el /dnd del juego. Lo callado queda en tus avisos (la campanita)."],
		control = function(fila) return K.Boton(fila, L["30 min de calma"], function() N.Calma("30") end, { tipo = "secundario", icono = "ic-aviso" }) end })
end

function N.ControlesMomentos()
	return {
		{ kind = "dropdown", key = "nucleo.sonidos", label = L["Sonidos de Alfa"],
			help = L["Cada aviso suena suave según su tipo. Con «Solo los importantes», lo demás sale callado."],
			choices = function()
				local out = {}
				for i, o in ipairs(opcionesSonido()) do out[i] = { value = o.valor, label = o.texto } end
				return out
			end, search = "sounds, sound, mute, quiet, notifications, sonidos, silencio, alertas" },
		{ kind = "toggle", key = "nucleo.respetarDnd", label = L["Respetar el /dnd del juego"],
			help = L["Con /dnd (no molestar del juego), Alfa también se calla y guarda lo que te diría."],
			search = "dnd, do not disturb, busy, no molestar, calma" },
		-- 1.7.8 (14)
		{ kind = "toggle", key = "nucleo.calmaMazmorra", label = L["Calma entre peleas en mazmorras"],
			help = L["Dentro de una mazmorra, lo que no es urgente espera unos segundos sin pelea (o a que caiga un jefe) y no te sale entre un grupo y otro."],
			search = "dungeon, instance, between pulls, combat, quiet, mazmorra, peleas, calma" },
		{ kind = "button", label = L["No molestar"], button = L["30 min de calma"], icon = "info",
			help = L["Con /alfa calma, Alfa no te avisa nada que no sea urgente por 30 min, 1 h o la sesión. También respeta el /dnd del juego. Lo callado queda en tus avisos (la campanita)."],
			onClick = function() N.Calma("30") end, search = "do not disturb, quiet, calm, silence, no molestar, calma" },
		{ kind = "button", label = L["Avisos"], button = L["Ver"], icon = "info",
			help = L["Lo que Alfa te dijo, con su hora, y lo que se fue sin que lo vieras. También con la campanita de la ventana de Alfa o /alfa avisos."],
			onClick = function() N.VerAvisos() end, search = "missed, history, notifications, perdidos, historial, avisos" },
		-- 1.3.9 (67 y 68): el Centro de avisos, para la búsqueda.
		{ kind = "toggle", key = "nucleo.callarRepetidos", label = L["Callar lo que se repite"],
			help = format(L["Un aviso que ya salió %d veces en la sesión se calla solo (queda en la campanita). «Seguir avisando» lo vuelve a prender."], REPETIR_MAX),
			search = "repeated, spam, notification center, centro de avisos, repetidos, callar" },
		{ kind = "toggle", key = "nucleo.avisos.errores", label = L["Errores de Alfa"],
			help = L["Cuando Alfa atrapa un error suyo, un aviso chico te ofrece reportarlo. Nunca en combate."],
			search = "lua errors, bug report, bugs, errores, reportar, lobo malo, notification center, centro de avisos" },
	}
end
