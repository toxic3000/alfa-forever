-- Alfa - Base: la carga de Alfa y la entrada al juego (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.AlCargar(fn)     fn() cuando el juego cargó lo guardado de Alfa (ADDON_LOADED)
--   N.AlConectar(fn)   fn() al entrar al juego (PLAYER_LOGIN)
--   N.Conectado() -> true desde que se entró
--   N.CuentaNueva() / N.PersonajeNuevo()   (ver Ajustes.lua)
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
local function alCargarAddon(_, nombre)
	if type(nombre) ~= "string" then return end
	if nombre == ADDON and not cargado then cargar() end
	-- El último addon de Alfa que cargó antes de entrar (/alfa rendimiento).
	if not conectado and debugprofilestop then
		local t = debugprofilestop()
		if nombre:sub(1, 4) == "Alfa" then
			B.medidas.last = t
			if previo and t >= previo then cargas[#cargas + 1] = { nombre, t - previo } end
		end
		previo = t
	end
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

B.Publicar("AlCargar", "AlConectar", "Conectado", "CuentaNueva", "PersonajeNuevo")
