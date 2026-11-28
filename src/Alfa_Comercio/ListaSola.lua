-- Alfa - Comercio: la lista de un oficio que se arma sola, tramo a tramo (1.4.3, plan 54). toxic3000 / La Jauría. GPL-3.0.
--
-- «Lo que falta para subir Sastrería» de golpe hasta 300 es una lista enorme
-- que asusta. Con «Solo el siguiente tramo», la lista lleva lo que pide el
-- tramo de la guía en el que vas (de 50 a 75 con la receta de ese tramo, por
-- ejemplo) y, cuando lo terminas, se rearma sola con el siguiente y te avisa:
-- «¡Tramo listo! Tu lista de Sastrería ya va hasta 110».
-- Usa la guía de oficios (OficiosDatos.lua, Oficios.lua: Of.PasoActual,
-- Of.Faltan) y la lista de compras (Lista.lua: Li.AgregarOficio con meta).
-- La meta lleva sola = true; se revisa al cambiar tus habilidades
-- (SKILL_LINES_CHANGED), fuera de combate.
--
--   Ls.Armar(linea) -> true | false, hasta     Ls.Revisar() -> cuántas se rearmaron

local _, M = ...
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local L = M.L

local type, ipairs, tonumber, format = type, ipairs, tonumber, string.format

local Ls = {}
M.ListaSola = Ls

local function metaDe(linea)
	for i, m in ipairs(M.Lista.Metas()) do
		if m.oficio == linea then return m, i end
	end
	return nil
end

-- El final del tramo en el que vas (o 300).
function Ls.Hasta(linea, rank)
	local Of = M.Oficios
	local p = Of and Of.PasoActual and Of.PasoActual(linea, rank)
	if not p then return nil end
	return tonumber(p[2]) or 300
end

function Ls.Armar(linea)
	linea = tonumber(linea)
	local G = M.OFICIOS_GUIA
	if not (linea and G[linea] and G[linea].tipo == "crear") then return false end
	local rank = M.Oficios.Habilidad(linea) or 0
	local hasta = Ls.Hasta(linea, rank)
	if not hasta then return false end
	if not M.Lista.AgregarOficio(linea, hasta < 300 and hasta or nil) then return false end
	local m = metaDe(linea)
	if m then m.sola, m.hasta = true, hasta end
	M.Cambio()
	return true, hasta
end

-- ¿Terminaste el tramo de alguna lista «sola»? Se rearma con el siguiente.
function Ls.Revisar()
	local n = 0
	local Li = M.Lista
	if not (Li and Li.Metas) then return 0 end
	local cambiar = {}
	for _, m in ipairs(Li.Metas()) do
		if m.sola and m.oficio then
			local rank = M.Oficios.Habilidad(m.oficio)
			if rank and rank >= (tonumber(m.hasta) or 300) then cambiar[#cambiar + 1] = m.oficio end
		end
	end
	for _, linea in ipairs(cambiar) do
		local rank = M.Oficios.Habilidad(linea) or 0
		local nombre = M.Oficios.Nombre(linea)
		local ok, hasta = false, nil
		if rank < 300 then ok, hasta = Ls.Armar(linea) end
		if not ok then
			local _, i = metaDe(linea)
			if i then Li.Quitar(i) end
		end
		n = n + 1
		if K and K.Aviso then
			K.Aviso({ id = "comercio.listaSola", icono = "ic-lista", tono = "exito", duracion = 10, prioridad = "util",
				titulo = L["¡Tramo listo!"],
				texto = ok and format(L["Tu lista de %s ya va hasta %d: lo que pide el siguiente tramo."], nombre, hasta)
					or format(L["Terminaste lo que pedía la guía de %s: quité su lista."], nombre),
				donde = L["Comercio > Tu lista de compras"] })
		end
	end
	return n
end

A.RegisterEvent("SKILL_LINES_CHANGED", function()
	N.Una("comercio.listaSola", 1, function() pcall(Ls.Revisar) end, { fueraDeCombate = true })
end)

if type(AlfaComercio) == "table" and type(AlfaComercio.Lista) == "table" then
	AlfaComercio.Lista.ArmarSola = function(linea) return Ls.Armar(linea) end
end
