-- Alfa - Base: la carga de Alfa y la entrada al juego (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.AlCargar(fn)     fn() cuando el juego cargó lo guardado de Alfa (ADDON_LOADED)
--   N.AlConectar(fn)   fn() al entrar al juego (PLAYER_LOGIN)
--   N.Conectado() -> true desde que se entró
--   N.CuentaNueva() / N.PersonajeNuevo()   (ver Ajustes.lua)
--   N.CargarPaquete(nombre) -> cargado, motivo   1.8.2 (1): todo LoadAddOn de Alfa pasa por aquí (medido; ver abajo)
--
-- Lo que llega tarde (un addon que carga después) corre al momento. No es
-- N.AlEntrar (Alfa_Nucleo/Entrada.lua): ese guarda avisos mientras se entra.
-- B.AntesDeCargar(fn): fn() justo antes de lo de N.AlCargar (el puente lee ahí
-- el estado oculto del motor, que antes se leía primero).

local ADDON = ...
local B = AlfaBase
local llamar = B.LlamarProtegido
local type = type

local alCargar, alConectar, antesDeCargar = {}, {}, {}
local cargado, conectado = false, false
local leidas = false
local cuentaNueva, personajeNuevo = false, false

function B.AlCargar(fn)
	if cargado then llamar(fn) else alCargar[#alCargar + 1] = fn end
end

function B.AlConectar(fn)
	if conectado then llamar(fn) else alConectar[#alConectar + 1] = fn end
end

function B.Conectado() return conectado end
function B.Cargado() return cargado end
function B.CuentaNueva() return cuentaNueva end
function B.PersonajeNuevo() return personajeNuevo end

function B.AntesDeCargar(fn)
	if type(fn) == "function" then antesDeCargar[#antesDeCargar + 1] = fn end
end

-- Lo guardado, tal como llegó (una sola vez, antes de que nadie lo toque: el
-- puente la llama también cuando el motor está por leerlo).
function B.LeerGuardadas()
	if leidas then return end
	leidas = true
	cuentaNueva = type(AlfaDB) ~= "table" or B.EsLaHecha(AlfaDB)
	B.BaseAjustes()
	personajeNuevo = type(AlfaCharDB) ~= "table"
end

local function cargar()
	B.LeerGuardadas()
	for i = 1, #antesDeCargar do llamar(antesDeCargar[i]) end
	cargado = true
	local lista = alCargar
	alCargar = nil
	for i = 1, #lista do llamar(lista[i]) end
end

local function conectar()
	if conectado then return end
	conectado = true
	local t0 = debugprofilestop and debugprofilestop()
	local lista = alConectar
	alConectar = nil
	for i = 1, #lista do llamar(lista[i]) end
	if t0 then B.medidas.login = debugprofilestop() - t0 end
end

-- 1.7.9 (26): lo que tardó en cargar cada addon de Alfa antes de entrar. La carga de Alfa varió de 542 a 10 099 ms y solo
-- se guardaba el total. Cada ADDON_LOADED (de cualquier addon: los de otros que cargan en medio no se cuentan a Alfa)
-- cierra el tramo del que acaba de cargar. El primero, Alfa, desde su primer archivo (Base.lua, B.medidas.start);
-- Alfa_Idioma carga antes que Alfa y se mide solo (AlfaIdiomaMs, src/Alfa_Idioma/Idioma.lua).
--   B.medidas.cargas = { { nombre, ms }, ... } en el orden en que cargaron (Alfa_Nucleo/Medidas.lua lo guarda)
local cargas = {}
B.medidas.cargas = cargas
local previo = B.medidas.start
-- 1.8.2 (1): un paquete a pedido se mide alrededor de su propia carga, y aparte lo que se esperó antes de pedirlo. Antes
-- se medía desde el ADDON_LOADED anterior: «Guias_Alianza_2» (un archivo de 60 KB) salió con 6 906 ms porque la guía se
-- pidió antes de entrar, cuando el juego aún tardaba en dejarte pasar, y el reloj contaba esa espera como suya. Y lo que se
-- cargaba ya jugando (las guías) no se medía.
--   B.CargarPaquete(nombre) -> cargado, motivo   el LoadAddOn de Alfa (nunca truena: un error da false, "ERROR"); si ya
--                            estaba cargado, true sin medir nada
--   B.medidas.cargas = { { nombre, ms propios, ms esperados antes de pedirlo | nil }, ... }   (antes de entrar)
--   B.medidas.espera = los ms esperados antes de entrar: no son de Alfa (Medidas.lua los resta de la carga)
--   B.AlMedirPaquete(nombre, t0)   ya jugando, quien guarda lo medido (Alfa_Nucleo/Reloj.lua: N.Tarea.Carga)
B.medidas.espera = 0
local esperaDe = {} -- (el paquete pedido antes de entrar -> lo que se esperó antes de pedirlo)
local function alCargarAddon(_, nombre)
	if type(nombre) ~= "string" then return end
	if nombre == ADDON and not cargado then cargar() end
	-- El último addon de Alfa que cargó antes de entrar (/alfa rendimiento).
	if not conectado and debugprofilestop then
		local t = debugprofilestop()
		if nombre:sub(1, 4) == "Alfa" then
			B.medidas.last = t
			if previo and t >= previo then
				cargas[#cargas + 1] = { nombre, t - previo, esperaDe[nombre] }
				esperaDe[nombre] = nil
			end
		end
		previo = t
	end
end

-- 1.8.4 (6): quién pidió cada paquete que se cargó jugando, B.medidas.pidio[nombre] = "Alfa_Rutas/Oro.lua:267 < …": el
-- primer lugar de Alfa que no sea esta carga (hasta tres, de quien lo pidió hacia atrás). Así /alfa rendimiento puede decir
-- «Alfa_Datos_Botin lo pidió Rutas/Oro.lua» y se ve cuáles se cargan sin que abras nada. Una vez por paquete (~60 como mucho).
B.medidas.pidio = {}
local SALTAR_PIDIO = { ["Alfa/Base/Ciclo.lua"] = true, ["Alfa_Nucleo/Reloj.lua"] = true, ["Alfa/Base/Base.lua"] = true,
	["Alfa/Base/Tiempos.lua"] = true, ["Alfa_Nucleo/DatosBotin.lua"] = true, ["Alfa_Nucleo/DatosObjetos.lua"] = true,
	["Alfa_Nucleo/DatosPropios.lua"] = true, ["Alfa_Nucleo/Nucleo.lua"] = true }
local function anotarPedido(nombre)
	local pidio = B.medidas.pidio
	if pidio[nombre] then return end
	local ds = rawget(_G, "debugstack")
	if type(ds) ~= "function" then return end
	local ok, pila = pcall(ds, 2, 12, 0)
	if not ok or type(pila) ~= "string" then return end
	local partes, vistos = {}, {}
	for ruta, n in pila:gmatch("(Alfa[%w_]*[/\\][^:\"%]\n]-%.lua)[\"%]]*:(%d+)") do
		ruta = ruta:gsub("\\", "/")
		if not SALTAR_PIDIO[ruta] and not vistos[ruta] then
			vistos[ruta] = true
			partes[#partes + 1] = ruta .. ":" .. n
			if #partes >= 3 then break end
		end
	end
	pidio[nombre] = #partes > 0 and table.concat(partes, " < ") or "?"
end

function B.CargarPaquete(nombre)
	if type(nombre) ~= "string" or nombre == "" then return false, "MISSING" end
	local CA = rawget(_G, "C_AddOns")
	local ya = type(CA) == "table" and CA.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
	if type(ya) == "function" then
		local okYa, esta = pcall(ya, nombre)
		if okYa and esta then ya = true else ya = false end
	else
		ya = false
	end
	local f = (type(CA) == "table" and CA.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false, "MISSING" end
	-- (ya cargado: el LoadAddOn de siempre, que no cuesta nada, sin medir ni partir el cuadro: quien lo sustituye, que
	-- sigue siendo uno, lo sigue oyendo)
	if ya then
		local ok, hecho, motivo = pcall(f, nombre)
		if not ok then B.Error(hecho) return false, "ERROR" end
		return hecho and true or false, motivo
	end
	-- 1.8.2 (4): un paquete no se puede partir. Dentro de un trabajo por partes (una página que se arma: «Para ti», la
	-- Enciclopedia), va solo en su cuadro: lo de antes y lo de después siguen en otros. En el juego, abrir por primera
	-- vez «Para ti» o la Enciclopedia daba un cuadro de 27 a 44 ms: los 24 del catálogo de objetos y la página encima.
	if conectado then anotarPedido(nombre) end
	local enTrabajo = conectado and type(B.EnTrabajo) == "function" and B.EnTrabajo()
	if enTrabajo then B.OtroCuadro() end
	local reloj = debugprofilestop
	local t0 = type(reloj) == "function" and reloj() or nil
	-- (antes de entrar: lo que pasó desde el addon anterior hasta ahora es espera, no carga de este paquete)
	if t0 and not conectado and previo and t0 >= previo then
		esperaDe[nombre] = t0 - previo
		B.medidas.espera = B.medidas.espera + (t0 - previo)
		previo = t0
	end
	local ok, hecho, motivo = pcall(f, nombre)
	esperaDe[nombre] = nil
	if not ok then
		B.Error(hecho) -- (se anota y se avisa, como cualquier error de Alfa)
		return false, "ERROR"
	end
	if hecho and t0 and conectado and type(B.AlMedirPaquete) == "function" then llamar(B.AlMedirPaquete, nombre, t0) end
	if enTrabajo and hecho then B.OtroCuadro() end
	return hecho and true or false, motivo
end
-- (Alfa_Idioma, que cargó antes que nadie de Alfa)
do
	local ms = rawget(_G, "AlfaIdiomaMs")
	if type(ms) == "number" and ms >= 0 then cargas[1] = { "Alfa_Idioma", ms } end
end

local function alEntrar()
	B.QuitarEvento("PLAYER_LOGIN", alEntrar)
	conectar()
end

B.Evento("ADDON_LOADED", alCargarAddon)
B.Evento("PLAYER_LOGIN", alEntrar)

B.Publicar("AlCargar", "AlConectar", "Conectado", "CuentaNueva", "PersonajeNuevo", "CargarPaquete")
