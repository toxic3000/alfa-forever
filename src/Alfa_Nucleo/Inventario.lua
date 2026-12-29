-- Alfa - Núcleo: de qué está hecha su memoria (2.0.0). toxic3000. GPL-3.0.
--
-- En las sesiones largas el Núcleo pasó de 8,4 a 21,5 MB, y el juego solo da el total de cada parte. Medido en el banco
-- (tools/banco/analisis172_memoria.lua), lo que crece es, en este orden: las piezas de las ventanas que vas abriendo (el
-- juego nunca borra un marco: abrirlas otra vez no suma) y el texto de los paquetes de datos que se cargan al usarlos (el
-- juego tampoco los descarga). Lo demás tiene tope. Nada de eso se puede soltar y rearmar, así que aquí solo se dice.
--   N.Medidas.Inventario() -> { { que, kb }, ... }, total KB del Núcleo | nil      (a ojo; solo al pedirlo)

local _, N = ...
local M = N.Medidas
local B = N.Base
local type, format = type, string.format
local function T(s) return type(B) == "table" and type(B.T) == "function" and B.T(s) or s end

function M.Inventario()
	local AD = rawget(_G, "AlfaDatos")
	local out = {}
	if type(AD) == "table" and type(AD.Pesos) == "function" then
		local p = AD.Pesos()
		out[1] = { que = T("el texto de los datos del juego"), kb = p.texto }
		out[2] = { que = T("las fichas ya leídas"), kb = p.registros }
		out[3] = { que = T("los índices para encontrarlas"), kb = p.indices }
	end
	-- (lo que contó el juego la última vez: /alfa rendimiento lo acaba de pedir)
	local ok, total = N.Intentar("nucleo.inventario", rawget(_G, "GetAddOnMemoryUsage"), "Alfa_Nucleo")
	total = ok and N.LeerNumero(total) or nil
	return out, total and total > 0 and total or nil
end

M.AgregarLineas(function()
	local l, total = M.Inventario()
	if #l == 0 then return nil end
	local partes, suma = {}, 0
	for i, x in ipairs(l) do
		partes[i] = format("%s %.1f MB", x.que, x.kb / 1024)
		suma = suma + x.kb
	end
	if total and total - suma >= 102.4 then
		partes[#partes + 1] = format(T("las ventanas que has abierto y lo demás %.1f MB"), (total - suma) / 1024)
	end
	return { format(T("De qué está hecho el Núcleo (estimado): %s."), table.concat(partes, " · ")) }
end)
