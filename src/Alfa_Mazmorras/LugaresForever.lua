-- Alfa - Mazmorras: dónde están los jefes de las mazmorras de Forever (1.7.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic, sobre el plano real del Salón de Señores Feudales: «que al ver el mapa me diga dónde
-- estoy y que también diga dónde están los jefes con una marca, como lo que yo hice con el color amarillo».
-- Las bases libres no traen las mazmorras de Forever y dentro de ellas el juego no da ninguna posición
-- (UnitPosition: nada, lo midió Contraste.lua en su partida). Estos lugares salen de las marcas que Toxic
-- dibujó sobre el plano real (su captura del 14/12, calibrada contra las piezas del minimapa del juego:
-- la sala redonda de arriba y la sala en cruz de abajo). Son aproximados: el plano lo dice en el globo
-- de cada jefe, y cualquiera los mueve con Mayús + arrastrar (MapaDentro.lua, «tu lugar» del jefe).
--   M.LUGARES_FOREVER[instancia] = { entrada = { wx, wy }, jefes = { [encuentro] = { wx, wy } } }
-- (yardas de la instancia, como UnitPosition dentro: en el plano, x = -wy y y = -wx)

local ADDON, M = ...

M.LUGARES_FOREVER = {
	-- El Salón de Señores Feudales (the-hall-of-thanes): se entra por el pasillo de abajo, la sala en
	-- cruz, la antesala, la cueva rojiza de la derecha y el trono redondo de arriba.
	[3065] = {
		entrada = { -99, 2.3 },
		jefes = {
			[3493] = { 46, 4.3 },      -- Faldrim Yunquemar: la sala en cruz
			[3495] = { 187, -178.7 },  -- Infurnus: la cueva rojiza de la derecha
			[3494] = { 138, -3.7 },    -- Saqueador: la antesala, antes del puente
			[3496] = { 358, -0.7 },    -- Durgen Martillo de Endecha: el trono redondo de arriba
		},
	},
}

-- 1.7.9 (mejora 44): los jefes que tú pones en el plano (Mayús + arrastrar: AlfaNucleoDB.mazmorras.jefesPuestos)
-- llegan aquí con `tools/aprende.py --marcas` (solo enseña lo que cambiaría) y `--marcas --aplicar` (escribe
-- entre las dos líneas de abajo; se revisa a mano antes de subir). Una marca de aquí manda sobre la de arriba.
local function marca(inst, enc, wx, wy)
	local t = M.LUGARES_FOREVER[inst]
	if not t then
		t = { jefes = {} }
		M.LUGARES_FOREVER[inst] = t
	end
	if enc == "entrada" then
		t.entrada = { wx, wy }
	else
		t.jefes = t.jefes or {}
		t.jefes[enc] = { wx, wy }
	end
end
M.MarcaForever = marca
-- MARCAS (tools/aprende.py --marcas --aplicar)
-- FIN MARCAS
