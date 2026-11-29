-- Alfa - lo nuevo de cada versión (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (paquete 2): la ventana de novedades del motor ya no existe. Lo nuevo
-- de cada versión lo cuenta Alfa: la portada de la bienvenida (src/Alfa_Bienvenida
-- toma SHOW_WHATSNEW: /alfa whatsnew y «Novedades» de Acerca de la abren) y
-- Lya con «¿Qué hay de nuevo?» (src/Alfa_Lya). Al entrar no sale nada aparte.
-- Solo queda la marca de la cuenta, AlfaDB.whatsNewSeen (la versión de Alfa
-- cuyas novedades ya se vieron), puesta como siempre: una cuenta nueva las da
-- por vistas.
-- 1.5.0 (oleada 3): archivo propio de Alfa (antes UI/WhatsNew.lua).

local B = AlfaBase

B.AlCargar(function()
	local db = B.BaseAjustes()
	if db.whatsNewSeen == nil and B.CuentaNueva() then db.whatsNewSeen = B.version end
end)
