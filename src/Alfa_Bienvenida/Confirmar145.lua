-- Alfa - Bienvenida: lo de la ventana y los menús que solo se confirma en el
-- juego (1.4.5, área ux). toxic3000 / La Jauría. GPL-3.0.
--
-- El banco no tiene teclado de verdad ni portapapeles: estos puntos salen en
-- /alfa confirmar (N.Confirmar, Núcleo/Confirmar.lua) con cómo probarlos.

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L

if not N.Confirmar then return end

N.Confirmar("bienvenida", {
	{ id = "menuTeclado", area = L["Ventana de Alfa"], titulo = L["Los menús con el teclado"],
		texto = L["1. Abre un menú de Alfa (un desplegable en Ajustes, o el clic derecho de Lya).\n2. Muévete con las flechas y elige con Enter; prueba también Esc.\n3. Con el menú abierto, camina con W y usa una tecla de tu barra.\nFunciona si: las flechas y Enter manejan el menú, Esc lo cierra y las demás teclas siguen siendo del juego. Al cerrarlo, las flechas vuelven a mover la cámara."],
		abrir = function() N.Abrir("bienvenida") end },
	{ id = "copiado", area = L["Ventana de Alfa"], titulo = L["«¡Copiado!» con Ctrl+C"],
		texto = L["1. Abre «Reportar a Toxic» y escribe algo, o «Compartir» de tu temporada.\n2. En un cuadro para copiar, pulsa Ctrl+C.\n3. Pégalo en el chat del juego con Ctrl+V.\nFunciona si: sale «¡Copiado!» un momento arriba del cuadro y lo pegado es el texto completo."] },
	{ id = "escBuscador", area = L["Ventana de Alfa"], titulo = L["Esc en el buscador"],
		texto = L["1. Abre Alfa y escribe algo en «Buscar en Alfa».\n2. Pulsa Esc una vez y luego otra.\nFunciona si: el primer Esc borra la búsqueda (vuelve la página) y el segundo sale del campo; la ventana se cierra solo con un tercer Esc."] },
	{ id = "pestanas", area = L["Ventana de Alfa"], titulo = L["Pestañas en ruso y alemán"],
		texto = L["1. Elige el ruso o el alemán en Ajustes > Idioma y recarga.\n2. Abre Talentos, Enciclopedia, Ruta, Pesca, Paisaje y «Reportar a Toxic».\nFunciona si: ninguna pestaña sale cortada con «…» ni se encima con la de al lado, también la primera vez que abres cada página."] },
})
