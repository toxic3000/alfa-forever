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
-- (Este archivo puede salir del orden de carga cuando el motor salga del
-- build: hoy tapa la ventana de Polestar de igual nombre.)

local _, ns = ...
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

-- Una guía en su pestaña: la del motor de guías de Alfa si la tiene; si no,
-- la del motor viejo (bloque de abajo, mientras exista).
function Bu.AbrirGuia(id)
	if not id then return nil end
	local G = rawget(_G, "AlfaGuia")
	if type(G) == "table" and G.Hay and G.Abrir and G.Hay(id) then return G.Abrir(id) end
	if Bu.AbrirGuiaDelMotor then return Bu.AbrirGuiaDelMotor(id) end
	return nil
end

---------------------------------------------------------------------------
-- COMPATIBILIDAD CON EL MOTOR (1.5.0): la ventana de guía (su botón «Buscar»),
-- el selector de guías (las filas del Codex bajo sus guías: ya no hay), la
-- ventana de raros del motor y Alfa_Enciclopedia/Pagina.lua (abrirGuia) piden
-- estos nombres. Se va con el motor.
---------------------------------------------------------------------------
local UI = ns.UI
if type(UI) == "table" then
	UI.ShowLookup = Bu.Abrir
	UI.ToggleLookup = Bu.Alternar
	UI.LookupRows = function(_, y) return y end
	UI.HideLookupRows = function() end
	UI.LookupCount = function() return 0 end
	UI.LookupTotal = function() return 0 end
	UI.Lookup = { OpenGuide = Bu.AbrirGuia }
	Bu.AbrirGuiaDelMotor = function(id)
		local P = UI.Picker
		if P and P.Load and ns.Engine and ns.Engine.OpenTab then return P.Load(id, true) end
		if P and P.Select then P.Select(id) end
	end
end
