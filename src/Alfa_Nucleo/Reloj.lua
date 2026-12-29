-- Alfa - Núcleo: un solo reloj para las tareas de Alfa (1.2.9). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- En lugar de que cada módulo tenga su propio OnUpdate o su ticker, las
-- tareas que se repiten se anotan aquí y las mueve UN marco. Ese marco
-- duerme (oculto, sin OnUpdate) mientras falta para la siguiente tarea; un
-- temporizador del juego lo despierta poco antes. Sin tareas, no corre nada.
--
--   N.Cada(clave, seg, fn, o)   fn(dt) cada seg segundos (dt: desde su última vez).
--                               o.ya = true: la primera vez en el siguiente cuadro;
--                               o.fueraDeCombate = true: en combate espera a que termine
--                               (1.3.5: las de fondo, N.DeFondo(clave), también).
--                               Otra tarea con la misma clave la reemplaza.
--   N.Una(clave, seg, fn, o)    lo mismo, una sola vez.
--   N.Quitar(clave)             la tarea ya no corre.
--   N.HayTarea(clave) -> bool
--   N.Ticker(clave, seg, fn, o) -> h   como N.Cada, con h:Cancel() / h:IsCancelled()
--                               (el reemplazo de A.NewTicker / C_Timer.NewTicker)
--   N.Tareas() -> { { clave, cada, veces, ms, fallos }, ... }  lo que más tarda primero
--                               (ms: tiempo total medido con debugprofilestop)
-- Un error en una tarea se avisa (geterrorhandler) y la tarea sigue; tras 5
-- errores seguidos se quita, para no llenar la pantalla de errores.

local _, N = ...

local pairs, pcall, type, tonumber, max, huge = pairs, pcall, type, tonumber, math.max, math.huge

local tareas = {}            -- clave -> tarea
local marco = CreateFrame("Frame")
marco:Hide()
local siguiente = huge       -- cuándo toca la próxima tarea (GetTime)
local alarma = -huge         -- 1.3.1: cuándo suena el último despertador puesto
local tocan = {}             -- 1.3.1: las claves que tocan en un tic (la misma tabla siempre)
local enTic = false
local DESPIERTO = 0.1        -- con menos de esto para la próxima, el marco no duerme
local ANTES = 0.05           -- el despertador suena esto antes (unos 3 cuadros)
local MAX_FALLOS = 5
local seq = 0                -- orden en que se anotaron (Adelantar las corre así)

N.Reloj = { marco = marco, lista = tareas } -- (lista: para /alfa rendimiento y las pruebas)

local function ahora() return GetTime and GetTime() or 0 end
local function medir()
	if not debugprofilestop then return nil end
	local ok, t = pcall(debugprofilestop)
	return ok and tonumber(t) or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- 1.3.5: el modo combate de Alfa. Lo que de veras no sirve en una pelea espera
-- a que termine, como las tareas marcadas con fueraDeCombate: lo que Lya
-- piensa y comenta, y las páginas de Hoy, La Jauría y la Enciclopedia
-- abiertas. Es una lista cerrada a propósito: la ruta de recolección (llegar
-- a un nodo peleando), los pines del minimapa, «Ir a un lugar», el pulso de
-- La Jauría (tu lugar para los demás), la sesión y la mazmorra (sus tiempos)
-- tienen que seguir aunque estés peleando.
local DE_FONDO = {
	["lya.latido"] = true, ["lya.momentos"] = true, ["lya.retos"] = true,
	["inicio.pagina"] = true, ["manada.pagina"] = true, ["enciclopedia.avance"] = true,
}
function N.DeFondo(clave) return DE_FONDO[clave] == true end

-- Lo que el modo ligero (más abajo) puede hacer más despacio sin que se
-- pierda nada: la mitad de veces, pero sigue.
local LIGERABLES = { "manada.", "lya.", "inicio.", "recoleccion.", "rutas.planes", "rutas.rutaGrupo", "enciclopedia." }
local NUNCA_LENTAS = { ["manada.seguir"] = true, ["lya.minutos"] = true }
local ligerableCache = {}
function N.Ligerable(clave)
	local v = ligerableCache[clave]
	if v == nil then
		v = false
		if type(clave) == "string" and not NUNCA_LENTAS[clave] then
			for _, p in ipairs(LIGERABLES) do
				if clave:sub(1, #p) == p then v = true break end
			end
		end
		ligerableCache[clave] = v
	end
	return v
end

-- 1.3.5: el modo mazmorra. Dentro de una instancia (mazmorra, banda, campo de
-- batalla) lo que solo sirve afuera duerme: buscar nodos de recolección.
-- 1.7.9 (35): también la guía de afuera (sus revisiones de «llegaste» y «te moviste», cada 1-2 s): dentro de una
-- mazmorra el juego no da tu lugar y no sirven. Quien tenga una excepción (la meta es de esa mazmorra) la dice con
-- N.DeAfueraSalvo(clave, fn) (fn() -> true: corre aun adentro). Al salir, lo dormido se revisa en el primer cuadro.
-- 1.8.0 (18): la pregunta del adorno de la fiesta (Kit/Estilos.lua) tampoco se hace dentro: espera a que salgas.
local DE_AFUERA = { "recoleccion.", "rutas.guia.llegar", "rutas.guia.moverse", "kit.temporada" }
local afueraCache = {}
function N.DeAfuera(clave)
	local v = afueraCache[clave]
	if v == nil then
		v = false
		if type(clave) == "string" then
			for _, p in ipairs(DE_AFUERA) do
				if clave:sub(1, #p) == p then v = true break end
			end
		end
		afueraCache[clave] = v
	end
	return v
end
local salvos = {} -- clave -> fn() -> true: corre aun dentro de una instancia (1.7.9, 35)
function N.DeAfueraSalvo(clave, fn) salvos[clave] = type(fn) == "function" and fn or nil end
-- ¿Duerme ahora, dentro de una instancia? (de afuera y sin su excepción)
local function duermeAdentro(clave)
	if not N.DeAfuera(clave) then return false end
	local fn = salvos[clave]
	if fn then
		local ok, si = pcall(fn)
		if ok and si == true then return false end
	end
	return true
end
N.DuermeAdentro = duermeAdentro

-- 1.3.5: el modo ligero (ajuste nucleo.ligero, para equipos modestos): lo de
-- fondo y la animación de Lya corren a la mitad de velocidad.
-- 1.4.7 (O5): se lee una vez y se guarda; SETTING_CHANGED (de esa ruta, de su
-- sección o un «Restablecer») lo vuelve a leer. Antes se leía en cada tic.
local ligero = nil
function N.Ligero()
	-- (2.0.0: o en automático, si el juego lleva varios minutos lento: Cuadros.lua)
	if ligero == nil then ligero = N.Ajuste and N.Ajuste("nucleo.ligero") and true or (N.CuadrosLentos and N.CuadrosLentos()) or false end
	return ligero
end
function N.OlvidarLigero() ligero = nil end
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == nil or ruta == "" or ruta == "nucleo" or ruta == "nucleo.ligero" then ligero = nil end
	end)
end
function N.Ritmo(clave, ligero)
	if ligero and N.Ligerable(clave) then return 2 end
	return 1
end

local adentro = false
function N.EnInstancia() return adentro end
local vigiaInstancia = CreateFrame("Frame")
vigiaInstancia:RegisterEvent("PLAYER_ENTERING_WORLD")
vigiaInstancia:RegisterEvent("ZONE_CHANGED_NEW_AREA")
vigiaInstancia:SetScript("OnEvent", function()
	local ok, dentro = pcall(function() return IsInInstance and IsInInstance() end)
	-- 1.3.7b: un secreto no se compara (== true): primero issecretvalue.
	local antes = adentro
	adentro = ok and not (issecretvalue and type(dentro) ~= "nil" and issecretvalue(dentro)) and dentro == true or false
	-- 1.7.9 (35): al salir, lo que dormía adentro se revisa en el primer cuadro (no hasta 5 s después).
	if antes and not adentro and N.Reloj.AlSalir then N.Reloj.AlSalir() end
end)
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

-- 1.3.1: un solo despertador para todos los planes (antes, una función nueva
-- por plan). Uno que suena de un plan viejo no hace daño: solo despierta al
-- marco si la próxima tarea ya casi toca.
local function despertar()
	if siguiente ~= huge and siguiente - ahora() <= ANTES + DESPIERTO then marco:Show() end
end

local function planificar()
	local now = ahora()
	siguiente = huge
	for _, t in pairs(tareas) do
		if t.proxima < siguiente then siguiente = t.proxima end
	end
	if siguiente == huge then
		marco:Hide()
		return
	end
	local falta = siguiente - now
	if falta <= DESPIERTO or not (C_Timer and C_Timer.After) then
		marco:Show()
		return
	end
	-- Duerme y se despierta un poco antes (el OnUpdate afina el momento). Si
	-- el despertador que ya está puesto suena a tiempo (no después ni mucho
	-- antes), no hace falta otro.
	marco:Hide()
	local cuando = now + max(0, falta - ANTES)
	if alarma > now and alarma <= cuando and cuando - alarma < DESPIERTO then return end
	alarma = cuando
	C_Timer.After(max(0, falta - ANTES), despertar)
end

-- 1.4.7 (R5): las tareas que se apagaron tras 5 fallos seguidos. Se anotan en
-- /alfa errores y se pueden volver a encender (N.ReencenderTarea; la ventana
-- de errores y Diagnóstico lo ofrecen).
local apagadas = {}          -- clave -> { clave, cada, una, fn, fueraDeCombate, err, cuando }

local function apagar(t, err)
	t.muerta = true
	local linea = tostring(err or ""):match("^[^\n]*") or ""
	apagadas[t.clave] = { clave = t.clave, cada = t.cada, una = t.una, fn = t.fn, fueraDeCombate = t.fueraDeCombate,
		err = linea, cuando = ahora() }
	if type(N.AnotarError) == "function" then
		pcall(N.AnotarError, ("Interface/AddOns/Alfa_Nucleo/Reloj.lua: Alfa apagó la tarea «%s» tras %d fallos seguidos: %s"):format(t.clave, MAX_FALLOS, linea), nil)
	end
	if N.Emitir then pcall(N.Emitir, "ALFA_TAREA_APAGADA", t.clave) end
end

-- 1.4.7 (R2): xpcall para que el error lleve su pila (N.Correr, Nucleo.lua).
-- 1.4.8 (R3): la tarea que corre ahora (la anota /alfa errores con el error).
local actual = nil
function N.TareaActual() return actual end
local function correr(t, now)
	local t0 = medir()
	local antes = actual
	actual = t.clave
	-- (1.7.9, 18: la memoria que aparta la tarea; solo con alguien sumando)
	local apartar = N.Base and N.Base.AlApartar
	local m0 = apartar and collectgarbage("count") or nil
	local ok, err = N.Correr(t.fn, now - (t.ultima or now))
	if m0 then
		local m1 = collectgarbage("count")
		if m1 > m0 then apartar("tarea", t.clave, nil, m1 - m0) end
	end
	actual = antes
	local t1 = medir()
	if t0 and t1 and t1 >= t0 then
		t.ms = t.ms + (t1 - t0)
		-- 1.5.9 (memoria): una tarea del reloj que tarda, por si ese cuadro fue un tirón (Medidas.lua)
		if t1 - t0 >= 6 and N.Medidas and N.Medidas.Causa then N.Medidas.Causa("tarea " .. t.clave, t1 - t0) end
	end
	t.veces = t.veces + 1
	t.ultima = now
	if ok then
		t.fallos = 0
	else
		t.fallos = t.fallos + 1
		if t.fallos >= MAX_FALLOS then apagar(t, err) end
	end
end

local function tic()
	local now = ahora()
	if now < siguiente then return end
	-- Primero las que tocan (una tarea puede anotar o quitar otras al correr).
	-- La misma tabla en cada tic (1.3.1); una nueva solo si una tarea mueve el reloj.
	local lista = enTic and {} or wipe(tocan)
	local antes = enTic
	enTic = true
	for clave, t in pairs(tareas) do
		if t.proxima <= now then lista[#lista + 1] = clave end
	end
	local combate = enCombate()
	local instancia = N.EnInstancia()
	local ligero = N.Ligero()
	for _, clave in ipairs(lista) do
		local t = tareas[clave]
		if t and t.proxima <= now then
			if instancia and duermeAdentro(clave) then
				t.proxima = now + 5 -- 1.3.5: en una mazmorra no sirve: se vuelve a mirar en 5 s
			elseif combate and (t.fueraDeCombate or N.DeFondo(clave)) then
				t.proxima = now + 1 -- se vuelve a mirar en un segundo
			else
				correr(t, now)
				if tareas[clave] == t then
					if t.una or t.muerta then tareas[clave] = nil
					else t.proxima = now + t.cada * N.Ritmo(clave, ligero) end
				end
			end
		end
	end
	enTic = antes
	planificar()
end
marco:SetScript("OnUpdate", tic)
N.Reloj.Tic = tic
-- 1.7.9 (35): saliste de la instancia: lo de afuera que dormía toca ya.
function N.Reloj.AlSalir()
	local now = ahora()
	for clave, t in pairs(tareas) do
		if N.DeAfuera(clave) and t.proxima > now then t.proxima = now end
	end
	planificar()
end

local function anotar(clave, seg, fn, o, una)
	assert(type(clave) == "string" and clave ~= "", "Reloj: falta la clave")
	assert(type(fn) == "function", "Reloj: falta la función")
	seg = max(0, tonumber(seg) or 0)
	o = type(o) == "table" and o or {}
	local now = ahora()
	seq = seq + 1
	apagadas[clave] = nil -- 1.4.7 (R5): anotada otra vez, ya no está apagada
	tareas[clave] = {
		clave = clave, seq = seq, fn = fn, cada = una and 0 or max(0.05, seg), una = una,
		proxima = (o.ya and now or now + seg), ultima = now,
		fueraDeCombate = o.fueraDeCombate and true or false,
		veces = 0, ms = 0, fallos = 0,
	}
	planificar()
	return clave
end

function N.Cada(clave, seg, fn, o) return anotar(clave, seg, fn, o, false) end
function N.Una(clave, seg, fn, o) return anotar(clave, seg, fn, o, true) end

-- 1.4.7 (mejoras O6 y O9): una sola vez, pero si ya hay una tarea pendiente con
-- esa clave no se arma otra ni se reinicia el plazo (en una ráfaga de eventos
-- N.Una lo reiniciaba sin fin y nunca corría); solo se queda con la función más
-- nueva. Es el antirrebote de Alfa: reemplaza los «pendiente + A.After(seg, ...)».
function N.UnaSiNo(clave, seg, fn, o)
	local t = tareas[clave]
	if t and t.una and not t.muerta then
		t.fn = fn
		return clave
	end
	return anotar(clave, seg, fn, o, true)
end
N.Antirrebote = N.UnaSiNo

function N.Quitar(clave)
	if tareas[clave] == nil then return false end
	tareas[clave] = nil
	planificar()
	return true
end

function N.HayTarea(clave) return tareas[clave] ~= nil end

-- 1.4.7 (R5): las apagadas por fallar, y volver a encenderlas.
--   N.TareasApagadas() -> { { clave, err, cuando }, ... }  (la más nueva primero)
--   N.ReencenderTarea(clave) -> bool   (nil: todas)
function N.TareasApagadas()
	local out = {}
	for clave, a in pairs(apagadas) do out[#out + 1] = { clave = clave, err = a.err, cuando = a.cuando } end
	table.sort(out, function(a, b) if a.cuando ~= b.cuando then return a.cuando > b.cuando end return a.clave < b.clave end)
	return out
end
function N.ReencenderTarea(clave)
	if clave == nil then
		local alguna = false
		for c in pairs(apagadas) do alguna = N.ReencenderTarea(c) or alguna end
		return alguna
	end
	local a = apagadas[clave]
	if not a then return false end
	apagadas[clave] = nil
	if tareas[clave] then return true end -- (otra con su clave ya corre)
	anotar(clave, a.una and 0 or a.cada, a.fn, { fueraDeCombate = a.fueraDeCombate }, a.una)
	return true
end

-- Un temporizador que se repite y se cancela igual que los de C_Timer
-- (h:Cancel(), h:IsCancelled()), pero movido por este reloj: así los módulos
-- cambian `A.NewTicker(seg, fn)` por `N.Ticker(clave, seg, fn)` sin tocar el
-- resto. Cancelar un temporizador viejo no quita a otro nuevo con su clave.
function N.Ticker(clave, seg, fn, o)
	anotar(clave, seg, fn, o, false)
	local h = { clave = clave, tarea = tareas[clave] }
	function h:Cancel()
		self.cancelado = true
		if tareas[self.clave] == self.tarea then N.Quitar(self.clave) end
	end
	function h:IsCancelled() return self.cancelado or tareas[self.clave] ~= self.tarea end
	return h
end

-- Para el banco de pruebas (tools/banco): corre cada tarea una vez, sin
-- esperar su hora, como el banco hace con los temporizadores del juego.
-- -> true si quedan tareas.
function N.Reloj.Adelantar()
	local now = ahora()
	local claves = {}
	for clave in pairs(tareas) do claves[#claves + 1] = clave end
	table.sort(claves, function(a, b) return tareas[a].seq < tareas[b].seq end)
	local combate = enCombate()
	-- 1.3.5: con las mismas reglas que el reloj del juego (combate y mazmorra).
	local instancia = N.EnInstancia()
	for _, clave in ipairs(claves) do
		local t = tareas[clave]
		if t and not ((t.fueraDeCombate or N.DeFondo(clave)) and combate) and not (instancia and duermeAdentro(clave)) then
			correr(t, now)
			if tareas[clave] == t then
				if t.una or t.muerta then tareas[clave] = nil
				else t.proxima = now + t.cada end
			end
		end
	end
	planificar()
	return next(tareas) ~= nil
end

function N.Tareas()
	local out = {}
	for clave, t in pairs(tareas) do
		out[#out + 1] = { clave = clave, cada = t.cada, veces = t.veces, ms = t.ms, fallos = t.fallos, una = t.una }
	end
	table.sort(out, function(a, b)
		if a.ms ~= b.ms then return a.ms > b.ms end
		return a.clave < b.clave
	end)
	return out
end

---------------------------------------------------------------------------
-- 1.4.9 (O12): un solo presupuesto por cuadro para el trabajo por lotes
---------------------------------------------------------------------------
-- Los planificadores por lotes (los índices de AlfaDatos, lo que espera al
-- fin de la pelea, /alfa mapas, las tareas de Rutas y de Comercio...) tenían
-- cada uno sus milisegundos por cuadro: si coincidían en el mismo cuadro, se
-- sumaban (8 + 4 + 6...). Ahora comparten uno solo.
--   local t0 = N.Tarea.Abrir()      al empezar un pedazo de trabajo
--   N.Tarea.Sigue(t0) -> bool       ¿queda tiempo en este cuadro? (entre todos)
--   N.Tarea.Cerrar(t0, nombre?)     al terminar el pedazo (anota lo gastado). 1.7.1: nombre = quién lo corrió, para
--                                   las medidas (si no, el archivo de la pila)
--   N.Tarea.Queda() -> ms           lo que queda del cuadro (antes de abrir)
--   N.Tarea.Dentro() -> bool        1.7.1: ¿corre ahora un pedazo (entre Abrir y Cerrar)?
--   N.Tarea.Limite(propio, minimo) -> ms   1.5.7 (H3): los ms de un pedazo que corre de una vez
--                                   (una corrutina que mira su propio reloj): lo que queda del
--                                   cuadro, hasta `propio`, y nunca menos de `minimo` (para que
--                                   nadie se quede sin avanzar)
--   N.Tarea.TOPE = 8                ms por cuadro entre todos (la mitad en modo ligero). 1.6.1: se queda en 8;
--                                   los cuadros largos del juego real son pedazos sueltos de 41-113 ms, no el
--                                   tope: primero se mide quién los corre (peor/quien) y luego se arregla ese.
-- (1.6.1: lo de «1.5.9» de abajo es el parche aparcado de la 1.5.9, docs/notas-1.5.9/memoria.md, que entró aquí)
-- 1.5.7 (H3): todo el trabajo de fondo de Alfa pasa por aquí (antes seis repartidores con su propio
-- presupuesto se sumaban: hasta 25 ms en un cuadro): Rutas (Tareas.lua), la flecha (Senderos.lua),
-- Comercio (Precios.lua), las entradas del mapa (Entradas.lua), la red a pie (Viaje/Datos.lua) y la
-- ruta de recolección (Recoleccion/Ruta.lua), además de los de antes.
--   N.Tarea.Medidas() -> { cuadros, ms, max, pedazos, peor, quien, cargas }   (para el banco y /alfa rendimiento)
--                                   1.5.9: peor/quien = el pedazo más largo y el archivo que lo corrió; cargas =
--                                   los paquetes a pedido y sus ms ({ { nombre, ms }, ... })
--   N.Tarea.Urgente(clave)          1.7.0: una ventana que el jugador abrió se está armando y él la espera (vale
--                                   N.Tarea.URGENTE_CUADROS cuadros; quien sigue armando lo vuelve a decir en cada
--                                   pedazo). En cuadros y no en segundos: no depende de los cuadros por segundo
--   N.Tarea.Cede() -> bool, clave   1.7.0: ¿hay algo urgente? Lo que se arma en un rato libre (los índices del
--                                   mapa con el mapa cerrado) lo pregunta y espera: antes se llevaba ~2 ms de
--                                   cada cuadro mientras la Enciclopedia armaba su lista (analisis170_tarea.lua)
--   N.Tarea.Carga(nombre, t0)       1.5.9 (memoria): un paquete a pedido acabó de cargar (t0 = debugprofilestop()
--                                   antes de LoadAddOn). Gasta el cuadro (los demás ceden), pero no cuenta
--                                   como trabajo que se pasó: un LoadAddOn no se puede partir.
-- Para que nadie se quede sin avanzar, cada pedazo hace siempre al menos UNA
-- cosa aunque el cuadro ya esté gastado (Sigue se pregunta después de hacerla).
-- Un cuadro es lo que dura un GetTime(): el juego lo cambia una vez por cuadro.
do
	local T = { TOPE = 8 }
	N.Tarea = T
	local LARGO = 8 -- ms: de un pedazo así se anota quién lo corrió (1.7.1: 12 → 8, la meta del trabajo de fondo)
	local MAX_CARGAS = 24 -- (1.8.2 (1): 12 → 24; ahora cuentan también las guías y lo demás que se carga jugando)
	local cuadro, gastado, pedazos = nil, 0, 0
	local nCuadros = 0 -- (1.7.0: cuántos cuadros distintos vio este reloj, para lo urgente)
	local trabajo = 0 -- (lo gastado en este cuadro sin los paquetes cargados: lo que se mide)
	local medidas = { cuadros = 0, ms = 0, max = 0, pedazos = 0, peor = 0, quien = nil }
	local cargas, cargado = {}, 0 -- (los paquetes a pedido; sus ms desde que entraste)
	local abiertos, alAbrir = 0, {} -- (pedazos abiertos, uno dentro de otro; lo cargado al abrir cada uno)
	local function tope() return N.Ligero() and T.TOPE / 2 or T.TOPE end
	local function alDia()
		local c = ahora()
		if c ~= cuadro then
			nCuadros = nCuadros + 1
			if cuadro ~= nil and gastado > 0 then
				medidas.cuadros = medidas.cuadros + 1
				if trabajo > medidas.max then medidas.max = trabajo end
			end
			cuadro, gastado, trabajo, abiertos = c, 0, 0, 0
		end
	end
	-- El archivo de Alfa que llamó a T.Cerrar (solo tras un pedazo largo: pocas veces por sesión)
	local function quienLlama()
		local f = rawget(_G, "debugstack")
		if type(f) ~= "function" then return nil end
		local ok, s = pcall(f, 1, 10, 0)
		if not (ok and type(s) == "string") then return nil end
		for mod, archivo, linea in s:gmatch("(Alfa[%w_]*)[/\\]([^%]:\"\n]+%.lua)[%]\"]*:(%d+)") do
			if not (mod == "Alfa_Nucleo" and archivo == "Reloj.lua") then
				return mod .. "/" .. (archivo:gsub("\\", "/")) .. ":" .. linea
			end
		end
		return nil
	end
	function T.Abrir()
		alDia()
		pedazos = pedazos + 1
		medidas.pedazos = medidas.pedazos + 1
		abiertos = abiertos + 1
		alAbrir[abiertos] = cargado
		return medir() or 0
	end
	function T.Carga(nombre, t0)
		local t1 = medir()
		if not (t1 and t0) or t1 < t0 then return end
		alDia()
		cargado = cargado + (t1 - t0)
		-- (dentro de un pedazo abierto, ese pedazo ya lo gasta al cerrarse)
		if abiertos == 0 then gastado = gastado + (t1 - t0) end
		if #cargas < MAX_CARGAS then cargas[#cargas + 1] = { tostring(nombre), t1 - t0 } end
		local Me = N.Medidas
		if Me and Me.Causa then Me.Causa("paquete " .. tostring(nombre), t1 - t0) end
	end
	function T.Sigue(t0)
		local t1 = medir()
		if not t1 then return false end -- (sin reloj fino: un pedazo por vez)
		return gastado + (t1 - (t0 or t1)) < tope()
	end
	-- 1.7.1 (L1): `nombre` (opcional) = quién corrió el pedazo, dicho por él («Alfa_Rutas/Tareas.lua «hacer:armar»»): el
	-- archivo y la línea de la pila decían solo «Tareas.lua:96», la misma para todas las tareas de Rutas. Un texto ya
	-- armado (nada nuevo por cuadro); sin él, la pila como antes.
	function T.Cerrar(t0, nombre)
		local t1 = medir()
		if not (t1 and t0) or t1 < t0 then return end
		local estaba = abiertos
		alDia()
		local d = t1 - t0
		gastado = gastado + d
		medidas.ms = medidas.ms + d
		-- 1.5.9: lo medido, sin los paquetes cargados adentro
		if estaba > 0 and abiertos == estaba then
			d = math.max(0, d - (cargado - (alAbrir[estaba] or cargado)))
			abiertos = estaba - 1
		end
		trabajo = trabajo + d
		if d > LARGO then
			local quien = type(nombre) == "string" and nombre or quienLlama()
			if d > medidas.peor then medidas.peor, medidas.quien = d, quien or medidas.quien end
			-- (1.7.1, L2: todos los que se pasan, no solo el récord de la sesión)
			local Me = N.Medidas
			if Me and Me.Causa then Me.Causa("fondo " .. tostring(quien or "?"), d) end
		end
	end
	function T.Queda()
		alDia()
		return math.max(0, tope() - gastado)
	end
	-- 1.7.9 (16): lo que no se puede partir (contar la memoria: 22-30 ms) busca un cuadro donde Alfa no haya hecho nada
	-- (T.Libre) y luego lo gasta entero (T.Gastar): lo de fondo que venga después en ese cuadro cede, y una franja del
	-- mapa a pie espera (Buscador.lua cargarEspera). Antes, a los 30 s caían juntos la memoria, la flecha y un paquete.
	--   T.Libre() -> bool              ¿nada de Alfa gastó este cuadro todavía?
	--   T.Gastar(t0, nombre?)          lo de desde t0 gasta el cuadro (no cuenta como trabajo de fondo que se pasó;
	--                                  con nombre, si tardó, es la causa de ese cuadro)
	function T.Libre()
		alDia()
		return gastado <= 0
	end
	function T.Gastar(t0, nombre)
		local t1 = medir()
		if not (t1 and t0) or t1 < t0 then return end
		alDia()
		if abiertos == 0 then gastado = gastado + math.max(t1 - t0, tope()) else gastado = gastado + (t1 - t0) end
		local Me = N.Medidas
		if nombre and Me and Me.Causa and t1 - t0 >= 6 then Me.Causa(tostring(nombre), t1 - t0) end
	end
	-- 1.7.1 (L1): ¿corre ahora un pedazo de fondo (entre Abrir y Cerrar)? Lo urgente que se pide desde ahí (el
	-- primer tramo del camino de la flecha, 3 ms) espera a su propio cuadro en vez de sumarse a este.
	function T.Dentro()
		alDia()
		return abiertos > 0
	end
	local urgenteEn, urgenteQuien = nil, nil
	T.URGENTE_CUADROS = 2
	function T.Urgente(clave)
		alDia()
		urgenteEn, urgenteQuien = nCuadros, clave
	end
	function T.Cede()
		alDia()
		if urgenteEn and nCuadros - urgenteEn <= T.URGENTE_CUADROS then return true, urgenteQuien end
		return false
	end
	function T.Limite(propio, minimo)
		local q = T.Queda()
		if propio and q > propio then q = propio end
		if minimo and q < minimo then q = minimo end
		return q
	end
	function T.Medidas()
		return { cuadros = medidas.cuadros, ms = medidas.ms, max = math.max(medidas.max, trabajo), pedazos = medidas.pedazos,
			peor = medidas.peor, quien = medidas.quien, cargas = cargas }
	end
	function T.Reiniciar()
		cuadro, gastado, pedazos, trabajo, abiertos, cargado = nil, 0, 0, 0, 0, 0
		urgenteEn, urgenteQuien = nil, nil
		cargas = {}
		medidas = { cuadros = 0, ms = 0, max = 0, pedazos = 0, peor = 0, quien = nil }
	end
	-- 1.8.2 (1): ya jugando, lo que carga N.CargarPaquete (motor/Alfa/Base/Ciclo.lua) se guarda aquí; antes de entrar
	-- lo guarda la base (B.medidas.cargas), con lo que se esperó aparte.
	if type(N.Base) == "table" then N.Base.AlMedirPaquete = T.Carga end
end

---------------------------------------------------------------------------
-- 1.3.9 (19): una sola lectura de la guía por segundo para todos
---------------------------------------------------------------------------
-- Engine.GetStepView(i) arma una tabla nueva en cada llamada (unos 5 KB de
-- basura y 0,1 ms en el banco). Hoy, el rastreador y los paneles del
-- Escritorio leían los mismos pasos varias veces por segundo cada uno; ahora
-- la primera lectura se comparte con los demás durante un segundo.
--   N.VistaPaso(i) -> la vista del paso i (de solo lectura: no se cambia)
--   N.Compartido(clave, seg, fn, ...) -> lo que dio fn(...), guardado seg
--                               segundos para quien pida la misma clave
--   N.Olvidar([clave])          olvida una (o todas) ya
-- Todo se olvida solo cuando la guía cambia (de guía, de paso, una meta, un
-- omitido) o cambia el diario o las bolsas, antes de que nadie más se entere.
-- La vista guardada vale además solo con la misma guía, el mismo paso vivo y
-- la misma función del motor (así una prueba que la cambia no lee la vieja).
local compartidos = {}
local vistas = {}

function N.Olvidar(clave)
	if clave == nil then
		wipe(compartidos)
		wipe(vistas)
	else
		compartidos[clave] = nil
	end
end

function N.Compartido(clave, seg, fn, ...)
	local c = compartidos[clave]
	local now = ahora()
	if c and now - c.t < (seg or 1) and now >= c.t then return unpack(c, 1, c.n) end
	local function guardar(...) return { n = select("#", ...), t = now, ... } end
	local r = guardar(fn(...))
	compartidos[clave] = r
	return unpack(r, 1, r.n)
end

-- 1.5.0: del motor de guías propio (N.Guia, Guia.lua), con la misma memoria de 1 s.
function N.VistaPaso(i)
	local G = N.Guia
	if not (G and G.Motor and G.Motor()) or type(i) ~= "number" then return nil end
	local guia = G.Actual()
	guia = guia and guia.id or nil
	local vivo = G.PasoVivo()
	local now = ahora()
	local c = vistas[i]
	if c and c.guia == guia and c.vivo == vivo and now - c.t < 1 and now >= c.t then return c.v end
	local v = G.Vista(i)
	if type(v) == "table" then
		vistas[i] = { v = v, t = now, guia = guia, vivo = vivo }
	else
		vistas[i] = nil
	end
	return v
end

-- 1.4.9 (O7): QUEST_LOG_UPDATE llega en ráfagas (cada botín, cada objetivo)
-- y casi nunca cambia algo del diario: ahora lo que se olvida por el diario
-- pasa por N.AlDiario (Diario.lua: una lectura por ráfaga y solo si cambió su
-- firma). Lo que de seguro cambia algo (aceptar, entregar, subir de nivel,
-- las bolsas) sigue olvidando al momento.
do
	local olvidosDiario = 0
	local function olvidar() wipe(compartidos) wipe(vistas) end
	N.Reloj.OlvidarCompartidos = olvidar
	-- (Diario.lua la anota la primera: así olvida antes de que nadie más se entere)
	function N.Reloj.AlDiario() olvidosDiario = olvidosDiario + 1 olvidar() end
	function N.Reloj.OlvidosPorDiario() return olvidosDiario end
	if N.Escuchar then
		for _, m in ipairs({ "WAYPOINT_CHANGED",
			-- 1.5.0: los del motor de guías propio (AlfaGuia, Alfa_Rutas/Motor.lua)
			"ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE", "ALFA_GUIA_VISTA", "ALFA_GUIA_PESTANAS", "ALFA_GUIA_OMITIDO",
			"ALFA_GUIA_FIN", "ALFA_GUIAS" }) do
			N.Escuchar(m, olvidar)
		end
	end
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP" }) do
		pcall(f.RegisterEvent, f, ev)
	end
	f:SetScript("OnEvent", olvidar)
end
