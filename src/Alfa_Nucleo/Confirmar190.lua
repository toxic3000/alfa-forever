-- Alfa - Núcleo: lo de la 1.8.2 a la 1.8.9 que solo se ve en el juego, para /alfa confirmar (1.9.0, batería, mejora 4).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Las notas de cada versión (docs/notas-1.8.x) dejaron una lista de cosas «que solo se ven en el juego». Aquí van las
-- CINCO más importantes, con su pregunta de ojo («¿se vio bien?», «Sí» / «No»), y el resto como puntos que se marcan
-- jugando (`solo`, no cuentan entre las cinco). Nada de esto corre solo ni manda nada al chat: es la lista de
-- /alfa confirmar. La lista completa y cómo probarla en 30 minutos: docs/notas-1.9.0/pruebas-juego.md.
--
--   las cinco:   la flecha al bajar de un barco (1.8.2/1.8.6) · Lya en un grupo de verdad (1.8.9) · abrir el banco y las
--                bolsas llenas (1.8.7) · el consejo largo de un jefe (1.8.8) · las páginas nuevas de la 1.8.9
--   por jugar:   registro de misiones lleno (1.8.5) · una carta que vence (1.8.7) · la tecla que Alfa te ofrece (1.8.9)

local _, N = ...
if not N.PorProbar then return end

local function L() return (N.Kit and N.Kit.L) or (N.Textos and N.Textos(N.EN)) or {} end
local T = L()

local M = {}
N.Confirmar190 = M

-- (id, módulo, orden, textos): las cinco a la vista.
M.CINCO = {
	{ id = "nucleo.flechaBarco", modulo = "nucleo", orden = 10,
		titulo = T["La flecha al bajar de un barco"],
		paso = T["Con una meta puesta, baja de un barco o de un zepelín y mira la flecha."],
		pregunta = T["¿La flecha te llevó sola, sin esperar al mapa a pie?"] },
	{ id = "nucleo.lyaGrupo", modulo = "lya", orden = 11,
		titulo = T["Lya en un grupo de verdad"],
		paso = T["Juega unos minutos en un grupo de dos o más personas."],
		pregunta = T["¿Lya habló poco y sin estorbar?"] },
	{ id = "nucleo.bancoLleno", modulo = "bolsas", orden = 12,
		titulo = T["Abrir el banco con las bolsas llenas"],
		paso = T["Habla con el banquero con las bolsas llenas y mira cuánto tarda en abrir."],
		pregunta = T["¿Se abrió al momento, sin tirón?"] },
	{ id = "nucleo.consejoLargo", modulo = "mazmorras", orden = 13,
		titulo = T["El consejo largo de un jefe"],
		paso = T["En una mazmorra, abre el mapa de Alfa y toca un jefe que tenga mucho consejo."],
		pregunta = T["¿El consejo se leyó entero, dentro de su caja?"] },
	{ id = "nucleo.paginasNuevas", modulo = "nucleo", orden = 14,
		titulo = T["Las páginas nuevas de la 1.8.9"],
		paso = T["Abre Talentos, Inicio, Cómo voy, Combate y la Enciclopedia, con tu tamaño de letra."],
		pregunta = T["¿Se ven completas, sin textos cortados?"] },
}

-- Lo que se marca jugando: no ocupa ninguno de los cinco.
M.POR_JUGAR = {
	{ id = "nucleo.registroLleno", modulo = "rutas", orden = 70,
		titulo = T["El aviso de registro de misiones lleno"],
		paso = T["Se marca solo al llenarse tu registro de misiones."] },
	{ id = "nucleo.cartaVence", modulo = "comercio", orden = 71,
		titulo = T["El aviso de una carta que vence pronto"],
		paso = T["Se marca solo cuando tengas una carta por vencer en el buzón."] },
	{ id = "nucleo.teclaLibre", modulo = "bienvenida", orden = 72,
		titulo = T["La tecla libre que Alfa te ofrece"],
		paso = T["Se marca sola cuando aceptes o rechaces la tecla que Alfa te ofrece."] },
}

for _, p in ipairs(M.CINCO) do
	N.PorProbar({ id = p.id, modulo = p.modulo, orden = p.orden, minutos = 2, titulo = p.titulo, paso = p.paso,
		ojo = { pregunta = p.pregunta, si = T["Sí, se ve bien"], no = T["No"] } })
end
for _, p in ipairs(M.POR_JUGAR) do
	N.PorProbar({ id = p.id, modulo = p.modulo, orden = p.orden, solo = true, sonda = true, titulo = p.titulo, paso = p.paso })
end
