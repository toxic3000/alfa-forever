-- Alfa - Núcleo: los primeros niveles, de la mano (2.0.0). toxic3000 / La Jauría. GPL-3.0.
--
-- A quien empieza, Lya le ofrecía cuatro globos seguidos antes de que nada de eso le hiciera falta. Ahora cada cosa se explica
-- en el momento en que pasa y en el mensaje que YA salía: ese mensaje, la primera vez, cambia su texto por uno que dice qué es y
-- qué hacer. Nada nuevo en pantalla. Son cinco:
--   "entregar"     tu primera misión lista (tu chat: motor/Alfa/Quests/PartyChat.lua)
--   "entrenador"   habilidades nuevas (Alfa_Inicio/Recordatorios.lua)
--   "posada"       la primera vez que descansas: tu piedra de hogar (Alfa_Inicio/Recordatorios.lua)
--   "vuelo"        el primer maestro de vuelo cerca (Alfa_Mundo/VueloCerca.lua)
--   "caida"        tu primera caída (Alfa_Combate/Caida.lua)
-- Una vez cada una en toda la cuenta. Con un personaje de nivel SABE o más en la cuenta, ninguna: ya sabes jugar.
--
--   N.Leccion(clave) -> true si toca ahora (y queda dada: pregúntalo solo cuando el mensaje va a salir)

local _, N = ...
local type, pairs, tonumber = type, pairs, tonumber

local SABE = 20

-- ¿Hay en la cuenta alguien que ya sabe? (los personajes que anota tu ficha: Alfa_Inicio/Ficha.lua)
local function yaSabe()
	if N.LeerNumero(UnitLevel and UnitLevel("player"), SABE) >= SABE then return true end
	local f = N.Datos("inicio").ficha
	for _, p in pairs(type(f) == "table" and f or {}) do
		if type(p) == "table" and (tonumber(p.nivel) or 0) >= SABE then return true end
	end
	return false
end

function N.Leccion(clave)
	local d = N.Datos("lecciones")
	if d[clave] or yaSabe() then return false end
	d[clave] = true
	return true
end
