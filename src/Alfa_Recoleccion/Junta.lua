-- Alfa - Recolección: los pasos de guía que piden juntar un mineral o una
-- hierba (toxic3000 / La Jauría, GPL-3.0). 1.4.0, plan 73 (Toxic: «buscando
-- Mena de estaño a nivel 33 en Los Humedales la flecha me mandaba a casi
-- 2,000 yardas»).
--
-- Un paso «Junta 20 de Mena de estaño» (de una guía de oficio de Alfa, de una
-- misión o de cualquier guía del motor) usaba el punto del motor: el lugar
-- que traía la guía, aunque hubiera vetas junto a ti. Ahora, cuando la
-- flecha va a juntar algo que sale de un nodo (Llevar.GruposDe), Alfa arma su
-- ruta: la zona más cercana a ti que sea de tu nivel y tenga ese nodo
-- (Llevar.Zonas, con la distancia) y un circuito corto por las paradas más
-- cercanas (Ruta.Crear con `cerca`), empezando por la más cercana. Al cambiar
-- de paso la flecha vuelve a la guía sola (el motor suelta lo puesto) y la
-- ruta se suelta sin decir nada (deGuia).
-- Una vez por paso; nunca en combate (espera a que termine); ajuste
-- recoleccion.juntaRuta (de fábrica, sí).
-- 1.5.0: sin el motor. La meta sale de la guía de Alfa (AlfaGuia, si está:
-- su destino y la vista del paso) o del destino de la flecha (N.Viaje): un
-- punto de guía de «juntar» trae kind = "collect" y su objeto (item, o la meta
-- del paso por stepIndex/goalIndex).
--   Ju.Revisar() ; Ju.MetaDeAhora() -> goal, stepIndex, goalIndex, guía | nil

local _, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local ID = M.R.ID

local type, format = type, string.format

local Ju = {}
M.Junta = Ju

local hecha -- clave del paso que ya armó su ruta

local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a = pcall(f, ...)
	return ok and a or nil
end

-- El punto de guía de ahora y la guía: los de AlfaGuia si está; si no, el
-- destino de la flecha (lo que la guía le puso).
local function puntoDeGuia()
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and type(G.Destino) == "function" then
		return llamar(G.Destino), llamar(G.Actual), G
	end
	local V = N.Viaje
	return V and llamar(V.DestinoActual) or nil, nil, nil
end

-- La meta «juntar» a la que va la flecha ahora (de un nodo).
function Ju.MetaDeAhora()
	local wp, g, G = puntoDeGuia()
	if not (type(wp) == "table" and wp.kind == "collect") then return nil end
	local goal
	if type(wp.item) == "number" then
		goal = { item = wp.item, count = wp.count or wp.cuantos }
	elseif wp.stepIndex and wp.goalIndex then
		-- la meta en el paso: la vista de AlfaGuia o los pasos de la guía
		local paso = G and llamar(G.Vista, wp.stepIndex) or (type(g) == "table" and g.steps and g.steps[wp.stepIndex])
		local metas = type(paso) == "table" and (paso.goals or paso.metas)
		goal = type(metas) == "table" and metas[wp.goalIndex] or nil
	end
	if not (type(goal) == "table" and type(goal.item) == "number") then return nil end
	if #M.Llevar.GruposDe(goal.item) == 0 then return nil end
	return goal, wp.stepIndex, wp.goalIndex, type(g) == "table" and g.id or nil
end

local function clave(id, s, gi, item) return tostring(id) .. ":" .. tostring(s) .. ":" .. tostring(gi) .. ":" .. tostring(item) end

local function armar()
	if N.Get(ID, "juntaRuta") == false then return end
	local goal, s, gi, gid = Ju.MetaDeAhora()
	if not goal then return end
	local k = clave(gid, s, gi, goal.item)
	if hecha == k then return end
	-- Ya hay una ruta de Alfa guiando a ese mismo recurso: se deja.
	local r = M.Ruta.Actual()
	if r and r.guiando then return end
	hecha = k
	local cuenta = tonumber(goal.count) or nil
	local ok = M.Llevar.Llevar(goal.item, { cuenta = cuenta, silencio = true, deGuia = true, alListo = function(rt, z)
		Ju.ultima = { paso = k, mapa = z.mapa, n = rt.n, distancia = z.distancia }
		local K = N.Kit
		if K and K.Aviso then
			K.Aviso({ id = "recoleccion.junta", icono = "ic-flecha", tono = "acento", detalle = true, duracion = 6,
				titulo = format(L["Ruta corta en %s"], M.Llevar.NombreZona(z.mapa)),
				texto = format(L["%d paradas cerca de ti, empezando por la más cercana. Al terminar el paso, la flecha vuelve a tu guía."], rt.n) })
		end
	end })
	if not ok then Ju.ultima = { paso = k, fallo = true } end
end

-- Un momento después: al cambiar de paso, el motor suelta antes lo puesto (Nav).
function Ju.Revisar()
	if N.Una then N.Una("recoleccion.junta", 0.5, armar, { fueraDeCombate = true }) else armar() end
end
function Ju.Olvidar() hecha = nil end -- (para el banco)

if N.Escuchar then
	N.Escuchar("WAYPOINT_CHANGED", function() Ju.Revisar() end)
	N.Escuchar("ALFA_GUIA_PASO", function() hecha = nil Ju.Revisar() end)
end
