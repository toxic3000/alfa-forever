-- Alfa - Pesca (toxic3000 / La Jauría). GPL-3.0.
--
-- Addons de terceros con los que evitamos chocar. Son datos técnicos: el
-- nombre de su carpeta, el de sus ajustes guardados y el de su acción de
-- tecla. Si uno está cargado, la pesca de Alfa queda en pausa; sus ajustes
-- solo se leen, una vez, como punto de partida, y su tecla se recuerda para
-- tomarla cuando lo desactives. Ningún texto visible los nombra.

local ADDON, M = ...

M.OTROS = {
	pesca = {
		{
			carpeta = "BetterFishing",
			guardado = "BetterFishingDB",
			accion = "BETTERFISHINGKEY",
			-- sus opciones (verdadero o falso) -> las de Alfa
			opciones = {
				{ "autoLoot", "autobotin" }, { "hideNamePlates", "ocultarNombres" }, { "enhanceSounds", "sonido" },
				{ "doubleClickEnabled", "dobleClic" }, { "doubleClickForce", "montado" }, { "recastOnDoubleClick", "relanzar" },
			},
			volumen = "enhanceSoundsScale",  -- número de 0 a 1
			velocidad = "doubleClickSpeed",  -- segundos entre los dos clics
			sinIcono = "objectIconDisabled", -- verdadero: sin ícono sobre el corcho
		},
	},
}

-- 1.4.3 (plan 19): sin Pesca, la pesca duerme del todo. Los eventos que
-- llegan seguido (cada clic, cada paso, cada botín, cada cambio de bolsas)
-- se anotan con M.Pesado y se sueltan mientras el personaje no sabe pescar;
-- al aprenderla (SKILL_LINES_CHANGED) despiertan solos. Pesca.lua decide.
--   M.Pesado(evento, fn)   como N.Evento, pero se duerme
--   M.Dormir(si) ; M.Dormido() -> bool
M.pesados = {}
M.dormido = false
function M.Pesado(evento, fn)
	M.pesados[#M.pesados + 1] = { evento, fn }
	if not M.dormido then AlfaNucleo.Evento(evento, fn) end
end
function M.Dormir(si)
	si = si and true or false
	if M.dormido == si then return false end
	local N = AlfaNucleo
	M.dormido = si
	for _, x in ipairs(M.pesados) do
		if si then N.QuitarEvento(x[1], x[2]) else N.Evento(x[1], x[2]) end
	end
	return true
end
function M.Dormido() return M.dormido end
