-- Alfa - Viaje: /alfa viaje (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dice la ruta propia de Alfa hasta el destino de la flecha, tramo por tramo, y
-- cuánto costó calcularla (para revisar en el juego que dice lo mismo que la
-- flecha y que no pesa).

local V, B = AlfaViaje, AlfaBase
local P = V._p
local T = function(s) return P.T(s) end

local format, floor, ipairs = string.format, math.floor, ipairs

local function duracion(s)
	local N = rawget(_G, "AlfaNucleo")
	if type(N) == "table" and type(N.Duracion) == "function" then return N.Duracion(s) end
	s = floor((s or 0) + 0.5)
	if s < 60 then return s .. " s" end
	return format("%d min %d s", floor(s / 60), s % 60)
end

local MOTIVOS = {
	sinDatos = "faltan los datos de viaje de Alfa", combate = "en combate", punto = "no sé dónde estás",
	sinRuta = "no hay forma de llegar",
}

local QUE = {
	barco = "En barco", zepelin = "En zepelín", tranvia = "En tranvía", portal = "Por el portal",
	piedra = "Con la piedra de hogar", hechizo = "Con tu hechizo de viaje", aprendido = "Por donde ya viajaste",
}

function P.Describir(t)
	if t.tipo == "pie" then return format(T("A pie, %s"), V.Distancia(t.yardas or 0)) end
	if t.tipo == "vuelo" then return format(T("En vuelo, %d escalas"), t.nodos and (#t.nodos - 1) or 1) end
	return T(QUE[t.tipo] or "En barco")
end

B.Comando("viaje", function()
	if not V.DestinoActual() then
		B.Escribir(T("No hay destino en la flecha."))
		return
	end
	local tramos, motivo = V.Ruta()
	if not tramos then
		B.Escribir(format(T("Sin ruta: %s."), T(MOTIVOS[motivo] or tostring(motivo))))
		return
	end
	B.Escribir(format(T("Ruta de Alfa: %s en total (calculada en %.1f ms)."), duracion(P.Total(tramos)), P.medidas.ruta or 0))
	for i, t in ipairs(tramos) do
		B.Escribir(format("  %d. %s (%s)", i, P.Describir(t), duracion(t.segundos)))
	end
end, T("La ruta de Alfa hasta el destino de la flecha y lo que costó calcularla"))
