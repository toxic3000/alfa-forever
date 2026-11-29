-- Alfa - el buscador lleva a la Enciclopedia (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (paquete 2): el buscador del motor (la sección «Lookup» de su centro)
-- ya no existe. Buscar cualquier cosa (objetos, monturas, mascotas, PNJ,
-- misiones, zonas, raros) es la Enciclopedia de Alfa (src/Alfa_Enciclopedia,
-- que toma SHOW_LOOKUP y SHOW_RARES: Core/Reemplazos.lua).
--
--   AlfaBase.Buscador = Bu
--   Bu.Abrir({ query, kind, id })   la Enciclopedia con esa búsqueda (o en esa ficha)
--   Bu.Alternar()                   la abre o la cierra
--   Bu.AbrirGuia(id)                abre una guía en su pestaña
--
-- 1.5.0 (oleada 3): archivo propio de Alfa (antes UI/Lookup.lua).

local B = AlfaBase

local Bu = {}
B.Buscador = Bu

local function enciclopedia()
	local E = rawget(_G, "AlfaEnciclopedia")
	return type(E) == "table" and E or nil
end

function Bu.Abrir(op)
	op = type(op) == "table" and op or {}
	local Rz = B.Reemplazos
	if Rz and Rz.Llamar("SHOW_LOOKUP", { buscar = op.query, tipo = op.kind, id = op.id }) then return true end
	local E = enciclopedia()
	if not E then return false end
	if op.query and op.query ~= "" and E.Buscar then E.Buscar(op.query) return true end
	if E.Abrir then E.Abrir() return true end
	return false
end

function Bu.Alternar()
	local Rz = B.Reemplazos
	if Rz and Rz.Llamar("SHOW_LOOKUP", { alternar = true }) then return true end
	local E = enciclopedia()
	if not E then return false end
	if E.Visible and E.Visible() and E.Cerrar then E.Cerrar() return true end
	return Bu.Abrir()
end

-- Una guía en su pestaña (el motor de guías de Alfa).
function Bu.AbrirGuia(id)
	if not id then return nil end
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and G.Hay and G.Abrir and G.Hay(id) then return G.Abrir(id) end
	return nil
end
