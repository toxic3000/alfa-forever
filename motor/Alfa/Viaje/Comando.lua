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

---------------------------------------------------------------------------
-- 1.5.0: /alfa way y /alfa arrow, propios (los del motor se iban con él).
--   /alfa way 45.5 30.2 [nombre]   la flecha a ese punto de tu mapa (sin nada, la quita)
--   /alfa arrow [show|hide|reset]  la flecha: mostrar, ocultar o a su lugar (sin nada, alterna)
-- Las dos coordenadas con punto («45.5 30.2») o las dos con coma decimal
-- («45,5 30,2»); si no, la coma separa x de y («45,30»). Una sola con coma
-- decimal no se adivina (podría ser «45,30 50»): se pide de nuevo.
---------------------------------------------------------------------------
local function leerPunto(s)
	local x, y, resto = s:match("^%s*(%d+[,%.]?%d*)%s+(%d+[,%.]?%d*)(.*)$")
	if x and (resto == "" or resto:match("^%s")) then
		if (x:find("%d,%d") ~= nil) ~= (y:find("%d,%d") ~= nil) then return nil end
		x, y = x:gsub(",", "."), y:gsub(",", ".")
	else
		x, y, resto = s:match("^%s*([%d%.]+)[%s,]+([%d%.]+)(.*)$")
	end
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or x > 100 or y > 100 then return nil end
	return x, y, resto and resto:match("^%s*(.-)%s*$") or ""
end
P.LeerPunto2 = leerPunto

B.Comando("way", function(texto)
	texto = texto or ""
	if texto:match("^%s*$") then V.Borrar() return end
	local x, y, nombre = leerPunto(texto)
	if not x then B.Escribir(T("Uso: /alfa way <x> <y> [nombre]")) return end
	local Cl = P.Cl()
	local mapa = Cl and Cl.PosicionEnMapa and Cl.PosicionEnMapa()
	if not mapa then B.Escribir(T("Aquí el juego no da tu posición (en mazmorras y en algunos mapas).")) return end
	V.Destino(mapa, x, y, nombre ~= "" and nombre or nil)
end, T("Pon la flecha en x y de tu mapa (sin nada, la quita)"), true)

B.Comando("arrow", function(texto)
	local que = (texto or ""):lower():match("^%s*(%S*)") or ""
	if que == "reset" then
		if V.RestablecerFlecha then V.RestablecerFlecha() end
	elseif que == "show" or que == "hide" then
		B.PonerAjuste("nav.arrow", que == "show")
	else
		B.PonerAjuste("nav.arrow", not B.Ajuste("nav.arrow"))
	end
end, T("La flecha: mostrar, ocultar o devolverla a su lugar"), true)
