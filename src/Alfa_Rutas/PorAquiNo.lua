-- Alfa - Rutas: «Por aquí no», enseñado una vez, cuando hace falta (1.8.6, flecha 1). toxic3000 / La Jauría. GPL-3.0.
--
-- El menú de la flecha trae «Por aquí no» desde la 1.8.0 (cierra el tramo de adelante 30 min y busca otro camino), pero
-- en tu juego nadie lo había tocado (0 de 19 acciones de la flecha). Enseñarlo en una pantalla de ayuda no sirve: se ve
-- cuando no hace falta. Aquí sale UNA vez, justo cuando hace falta: pasas otra vez, minutos después, por donde la flecha
-- te dejó atorado (motor/Alfa/Viaje/Atorado.lua dice ALFA_VIAJE_ATORO_REPETIDO, una vez por sesión).
--
--   M.PorAquiNo.Ensenar() -> true si lo dijo ahora | false (ya se dijo en esta cuenta, ya lo usaste o no se puede ahora)
--   La cuenta recuerda que ya se dijo (M.Cuenta().porAquiNoDicho): nunca dos veces.

local ADDON, M = ...
local L, N = M.L, M.N

local type = type

local Pa = {}
M.PorAquiNo = Pa

-- ¿Ya usaste «Por aquí no»? (N.Uso, «flecha»: lo cuenta Flecha.lua)
local function yaLoUsaste()
	local U = N.Uso
	local p = U and type(U.Pagina) == "function" and U.Pagina("flecha")
	local b = type(p) == "table" and type(p.b) == "table" and p.b.porAquiNo
	return type(b) == "table" and (tonumber(b.n) or 0) > 0
end

function Pa.Ensenar()
	local d = M.Cuenta()
	if d.porAquiNoDicho then return false end
	if yaLoUsaste() then
		d.porAquiNoDicho = true
		return false
	end
	d.porAquiNoDicho = true
	M.Aviso(L["Otra vez por aquí"], L["Aquí te atoraste hace un rato. Si te pasa de nuevo, clic derecho en la flecha y «Por aquí no»: busco otro camino."], {
		icono = "ic-flecha", lya = false, prioridad = 3, caduca = 120, sirve = 60, menor = true,
		acciones = { { texto = L["Por aquí no"], alClic = function()
			local V = N.Viaje
			if V and type(V.PuedePorAquiNo) == "function" and V.PuedePorAquiNo() and M.Flecha then
				if M.Flecha.Uso then M.Flecha.Uso("porAquiNo") end
				M.Flecha.PorAquiNo()
			end
		end } } })
	return true
end

N.Escuchar("ALFA_VIAJE_ATORO_REPETIDO", function() Pa.Ensenar() end)
