-- Alfa - cuándo sale la bienvenida (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (paquete 2): la ventana de bienvenida del motor ya no existe. La
-- bienvenida es la de Alfa (src/Alfa_Bienvenida, el asistente y su portada:
-- toma SHOW_WELCOME, Core/Reemplazos.lua). Aquí queda solo CUÁNDO le toca a
-- un personaje, como siempre:
--   * por personaje, AlfaCharDB.welcomeSeen (la versión de la bienvenida,
--     VISTA): uno nuevo recibe 0 y le toca; uno que Alfa ya conocía, VISTA
--     sin verla (nadie que ya juega la recibe sin pedirla);
--   * al entrar, un momento después, nunca en combate ni en una cinemática
--     ni sobre la elección de ruta: espera a que terminen;
--   * al salir, la marca del personaje y la de la cuenta (AlfaDB.welcomeSeen)
--     quedan puestas y se avisa WELCOME_CLOSED (Lya y otros lo esperan).
-- Si Alfa_Bienvenida está apagado no hay nada que mostrar: se marca vista y
-- se avisa igual. /alfa welcome y «Mostrar la bienvenida otra vez» mandan
-- SHOW_WELCOME, que va directo a la de Alfa.
-- (Este archivo puede salir del orden de carga cuando el motor salga del
-- build: hoy tapa la ventana de Polestar de igual nombre.)

local B = AlfaBase

local VISTA = 2
local ESPERA = 2 -- segundos tras entrar, para que el mundo y las demás ventanas se acomoden

local pendiente -- nil | "login" | "asked"

local function personaje()
	if type(AlfaCharDB) ~= "table" then AlfaCharDB = {} end
	return AlfaCharDB
end

local function vista() return (tonumber(personaje().welcomeSeen) or 0) >= VISTA end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function enCine()
	return (InCinematic and InCinematic()) or (IsInCinematicScene and IsInCinematicScene()) or false
end
local function eleccionDeRuta()
	local Rz = B.Reemplazos
	return Rz and Rz.Visible and Rz.Visible("ROUTE_CHOICE") == true or false
end

local function cerrada()
	personaje().welcomeSeen = VISTA
	B.BaseAjustes().welcomeSeen = VISTA
	B.Emitir("WELCOME_CLOSED")
end

local function intentar()
	if not pendiente or (pendiente == "login" and vista()) then return end
	if enCombate() or enCine() or eleccionDeRuta() then return end -- vuelve a intentar al terminar
	local motivo = pendiente
	pendiente = nil
	if motivo == "login" then personaje().welcomeSeen = VISTA end -- un /reload desde aquí no la repite
	local Rz = B.Reemplazos
	local atendida = Rz and Rz.Llamar and Rz.Llamar("SHOW_WELCOME", { motivo = motivo, solo = true, Listo = cerrada })
	if not atendida then cerrada() end
end

-- La marca del personaje, al cargar: 0 si es nuevo, VISTA si Alfa ya lo conocía.
B.AlCargar(function()
	local s = personaje()
	if s.welcomeSeen == nil then s.welcomeSeen = B.PersonajeNuevo() and 0 or VISTA end
end)

B.AlConectar(function()
	B.BaseAjustes().betaNoticeSeen = nil -- la marca del aviso viejo de la beta
	if vista() then return end
	pendiente = "login"
	B.Despues(ESPERA, intentar)
end)

B.Evento("PLAYER_REGEN_ENABLED", intentar)
B.Evento("CINEMATIC_STOP", function() B.Despues(1, intentar) end)
B.Escuchar("ROUTE_CHOICE_HIDDEN", intentar)
-- Sin la bienvenida de Alfa (nadie tomó SHOW_WELCOME): nada que mostrar.
B.Escuchar("SHOW_WELCOME", function()
	local Rz = B.Reemplazos
	if not (Rz and Rz.Reemplazo and Rz.Reemplazo("SHOW_WELCOME")) then cerrada() end
end)
