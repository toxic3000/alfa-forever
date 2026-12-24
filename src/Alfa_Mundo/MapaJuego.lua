-- Alfa - Mundo: el control de capas en el mapa del juego y la tecla del
-- mapa (toxic3000 / La Jauría). GPL-3.0.
--
-- En el mapa de Blizzard (WorldMapFrame) Alfa solo agrega, nunca reemplaza:
--   * en su menú de rastreo (la lupa), "Alfa: capas del mapa", por el punto
--     de extensión oficial Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING"), como
--     hace el motor con los servicios (Maps/Services.lua);
--   * junto a esa lupa (mundo.botonMapa): las capas, el modo limpio y
--     "Mapa de Alfa" para cambiar al de Alfa en la misma zona. Son marcos de
--     Alfa hijos del mapa, fuera de su lienzo, que solo leen el mapa
--     (GetMapID, la posición de la lupa);
--   * Mayús+clic derecho en el mapa pone un marcador ahí (el clic derecho
--     solo sigue alejando el mapa, como siempre). Es un manejador de clics
--     del lienzo (AddCanvasClickHandler), igual que el que ya pone el motor
--     para Mayús+clic (Nav/Journey.lua): solo toma ese clic y devuelve
--     false para todos los demás.
-- Con la interfaz de mando (gamepad) no se agrega nada al mapa del juego:
-- el motor explica por qué en Core/Init.lua (A.GamepadUI) y
-- Nav/MapCanvas.lua.
--
-- La tecla del mapa (mundo.teclaM): sus teclas abren el mapa de Alfa con
-- SetOverrideBinding, fuera de combate; apagarlo las devuelve al juego.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local K = N.Kit
local T = N.Kit
local Capas, Panel, V, Mc = M.Capas, M.Panel, M.Ventana, M.Marcas

local type, ipairs, pcall, tostring, format = type, ipairs, pcall, tostring, string.format

local MJ = {}
M.MapaJuego = MJ

local function mando() return type(N.MandoActivo) == "function" and N.MandoActivo() end
local function oculto() return type(N.Oculto) == "function" and N.Oculto() end

local function mapaDelJuego()
	local mapa = WorldMapFrame
	if mapa and type(mapa.GetMapID) == "function" then
		local ok, id = pcall(mapa.GetMapID, mapa)
		if ok and type(id) == "number" then return id end
	end
	return nil
end

---------------------------------------------------------------------------
-- El menú de rastreo del mapa del juego
---------------------------------------------------------------------------

local function refrescar() return MenuResponse and MenuResponse.Refresh end

local function menu(_, raiz)
	if oculto() or mando() or N.Ajuste("mundo.menuMapa") == false then return end
	if type(raiz) ~= "table" or type(raiz.CreateButton) ~= "function" then return end
	local sub = raiz:CreateButton(L["Capas de Alfa"])
	sub:CreateButton(L["Mapa de Alfa"], function() V.Abrir(mapaDelJuego()) end)
	sub:CreateCheckbox(L["Modo limpio"], Capas.Limpio, function()
		Capas.AlternarLimpio()
		return refrescar()
	end)
	for _, g in ipairs(Capas.Grupos()) do
		sub:CreateDivider()
		if type(sub.CreateTitle) == "function" then sub:CreateTitle(g.nombre) end
		for _, e in ipairs(g.capas) do
			local cb = sub:CreateCheckbox(e.nombre, function() return Capas.Valor(e) end, function()
				Capas.Alternar(e)
				return refrescar()
			end)
			local libre = Capas.Disponible(e)
			if cb and type(cb.SetEnabled) == "function" then cb:SetEnabled(libre) end
		end
	end
end
MJ.Menu = menu -- (1.3.2: para el banco)

---------------------------------------------------------------------------
-- Los botones junto a la lupa del mapa del juego
---------------------------------------------------------------------------

local barra

local function colocarBarra()
	local mapa = WorldMapFrame
	if not (barra and mapa) then return end
	barra:ClearAllPoints()
	local lupa = mapa.WorldMapTrackingOptionsButton
	local host = mapa.ScrollContainer or mapa
	-- Lupa arriba a la derecha del mapa (diseño principal): los botones, a su izquierda. En Forever la lupa va junto a la
	-- barra de navegación y a su derecha no hay lugar: con el registro abierto los botones tapaban su buscador (1.9.1,
	-- visto por Toxic). Ahí van dentro del mapa, en su esquina de arriba a la derecha, que está libre.
	local punto = lupa and lupa.GetPoint and lupa:GetPoint(1)
	if punto == "TOPRIGHT" or punto == "RIGHT" then
		barra:SetPoint("RIGHT", lupa, "LEFT", -2, 0)
		barra:SetFrameLevel((lupa:GetFrameLevel() or 1) + 2)
	else
		barra:SetPoint("TOPRIGHT", host, "TOPRIGHT", -8, -8)
		barra:SetFrameLevel((host:GetFrameLevel() or 1) + 30)
	end
end

-- 1.4.2 (Toxic: «algunos íconos del mapa pueden ser molestos; quitarlos con
-- un solo clic, en el mapa de la M»): el modo limpio ya existía, pero era un
-- ícono sin texto junto a la lupa. Ahora es un botón que dice lo que hace:
-- «Limpiar mapa» esconde los íconos de Alfa que no son esenciales (quedan tú,
-- tu grupo, tus marcadores y la guía) y «Ver todo» los devuelve como estaban.
local function pintarLimpio()
	if not (barra and barra.Limpio) then return end
	local on = Capas.Limpio()
	barra.Limpio:SetTexto(on and L["Ver todo"] or L["Limpiar mapa"])
	barra.Limpio:SetIcono(on and "ic-mapa" or "ic-filtro")
	local n = Capas.CuantasOcultas()
	K.ConInfo(barra.Limpio, on and L["Ver todo"] or L["Limpiar mapa"], on
		and format(L["Escondí %d tipos de íconos de Alfa. Un clic y vuelven como estaban."], n)
		or L["Esconde los íconos de Alfa que no son esenciales: quedan tú, tu grupo, tus marcadores y la guía. Un clic más y vuelven."])
	barra:SetSize(2 + barra.Limpio:AnchoNatural() + 4 + barra.Abrir:GetWidth() + 3, 30)
end
MJ.PintarLimpio = pintarLimpio

local function mostrarBarra()
	if not barra then return end
	local on = N.Ajuste("mundo.botonMapa") ~= false and not oculto() and not mando()
	barra:SetShown(on)
	if on then pintarLimpio() end
end

local function crearBarra()
	if barra or mando() or not WorldMapFrame then return end
	local crear = N.MarcoBajo or function(k, n, p) return CreateFrame(k, n, p) end
	barra = crear("Frame", "AlfaMundoBotonesMapa", WorldMapFrame)
	barra.caja = K.Caja(barra, { fondo = "fondo", borde = "linea", corte = K.CORTE.chico })
	-- 1.8.6 (M6): sin el ícono de capas (0 usos en las sesiones de Toxic): repetía el menú de la lupa («Capas de Alfa»,
	-- con las mismas capas) y el mapa de Alfa tiene su propio panel. Quedan «Limpiar mapa» y «Mapa de Alfa».
	barra.Limpio = K.Boton(barra, L["Limpiar mapa"], function()
		Capas.AlternarLimpio()
		pintarLimpio()
	end, { tipo = "secundario", tam = "chico", icono = "ic-filtro" })
	barra.Limpio:SetPoint("LEFT", barra, "LEFT", 2, 0)
	barra.Abrir = K.Boton(barra, L["Mapa de Alfa"], function() V.Abrir(mapaDelJuego()) end,
		{ tipo = "acento", tam = "chico", icono = "ic-mundo",
		  ayuda = L["Cambia al mapa de Alfa en esta zona: todo el mundo en un solo mapa, con zoom y tus marcadores."] })
	barra.Abrir:SetPoint("LEFT", barra.Limpio, "RIGHT", 4, 0)
	-- 1.7.9 (39): lo que usas aquí cuenta en N.Uso con el mapa de Alfa (Ventana.lua, V.USO_CLAVES).
	barra.alfaPagina = V.USO or "mapa"
	barra.Limpio.alfaUso, barra.Abrir.alfaUso = "juego · limpio", "juego · alfa"
	colocarBarra()
	mostrarBarra()
	if Capas.AlCambiar then Capas.AlCambiar(pintarLimpio) end
	-- La lupa se recoloca al abrir el mapa o cambiar su tamaño: los botones la
	-- siguen. La vista propia del mapa del juego (1.4.9: N.Pines.Vista, Pines.lua) lo avisa solo leyendo.
	local Pn = N.Pines
	if Pn and type(Pn.Vista) == "function" then
		Pn.Vista(WorldMapFrame, function(_, que)
			if que == "show" or que == "size" then
				colocarBarra()
				mostrarBarra()
				-- 1.7.9 (39): cuántas veces abres el mapa del juego (la M)
				if que == "show" and N.Uso and N.Uso.Anotar then N.Uso.Anotar(V.USO or "mapa", "juego · abierto") end
			elseif que == "hide" then
				-- La ficha de un marcador abierta desde este mapa se va con él.
				local E = M.Editor
				if E and E.Visible() and not V.Visible() then E.Cerrar() end
				if Panel.Visible() and not V.Visible() then Panel.Ocultar() end
			end
		end)
	end
end
MJ.CrearBarra, MJ.ColocarBarra = crearBarra, colocarBarra

---------------------------------------------------------------------------
-- Mayús+clic derecho en el mapa del juego: un marcador ahí
---------------------------------------------------------------------------

local enganchado = false

local function chatAbierto()
	local activo = (ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or ChatEdit_GetActiveWindow
	return activo ~= nil and activo() ~= nil
end

local function alClicLienzo(lienzo, boton)
	if boton ~= "RightButton" or not (IsShiftKeyDown and IsShiftKeyDown()) then return false end
	if (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown()) or chatAbierto() then return false end
	if oculto() or N.Ajuste("mundo.marcarEnMapaJuego") == false then return false end
	local ok, mapa = pcall(lienzo.GetMapID, lienzo)
	local ok2, x, y = pcall(lienzo.GetNormalizedCursorPosition, lienzo)
	if not (ok and ok2 and type(mapa) == "number" and type(x) == "number" and type(y) == "number") then return false end
	local E = M.Editor
	if not (E and E.Abrir) then return false end
	E.Abrir({ nuevo = { mapa = mapa, x = x * 100, y = y * 100 } })
	return true
end

local function engancharLienzo()
	local mapa = WorldMapFrame
	if enganchado or mando() or not (mapa and mapa.AddCanvasClickHandler and mapa.GetNormalizedCursorPosition) then return end
	mapa:AddCanvasClickHandler(alClicLienzo)
	enganchado = true
end

---------------------------------------------------------------------------
-- La tecla del mapa
---------------------------------------------------------------------------

local dueno
local aplicadas = ""

-- Dentro de una mazmorra, banda o campo de batalla la tecla abre el mapa del
-- juego (el de Alfa no tiene los interiores): 1.2.0.
local function enInstancia()
	local C = N.Cliente
	local ok, si = pcall(function() return C and C.EnInstancia and C.EnInstancia() end)
	return ok and si and true or false
end

local function aplicarTecla()
	if not (SetOverrideBinding and ClearOverrideBindings and GetBindingKey) then return end
	dueno = dueno or CreateFrame("Frame", "AlfaMundoTeclas", UIParent)
	local quiero = N.Ajuste("mundo.teclaM") == true and not oculto() and not mando() and not enInstancia()
	local teclas = {}
	if quiero then
		for _, k in ipairs({ GetBindingKey("TOGGLEWORLDMAP") }) do
			if type(k) == "string" and k ~= "" then teclas[#teclas + 1] = k end
		end
	end
	local firma = table.concat(teclas, ",")
	if firma == aplicadas then return end
	N.FueraDeCombate("mundo.teclaM", function()
		ClearOverrideBindings(dueno)
		for _, k in ipairs(teclas) do
			if type(k) == "string" and k ~= "" then SetOverrideBinding(dueno, true, k, "ALFA_MUNDO_MAPA") end
		end
		aplicadas = firma
	end)
end
MJ.AplicarTecla = aplicarTecla

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

local function alEntrar()
	if not mando() and Menu and type(Menu.ModifyMenu) == "function" then
		Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING", menu)
	end
	aplicarTecla()
	N.Despues(0, function() -- (1.9.1, 20: armar la barra, en otro cuadro que el de entrar)
		crearBarra()
		engancharLienzo()
	end)
end

if type(N.AlConectar) == "function" then N.AlConectar(alEntrar) end

N.Evento("ADDON_LOADED", function(_, nombre)
	if nombre == "Blizzard_WorldMap" and type(N.Conectado) == "function" and N.Conectado() then
		crearBarra()
		engancharLienzo()
	end
end)

N.Evento("UPDATE_BINDINGS", function() aplicarTecla() end)
-- Al entrar o salir de una instancia (en la pantalla de carga se puede).
N.Evento("PLAYER_ENTERING_WORLD", function() aplicarTecla() end)

N.Evento("MAP_EXPLORATION_UPDATED", function() V.RehacerArte() end)
N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, f) return f end)("mundo.mapa", function() Mc.Reestilar() end)) -- 1.3.7: tras la animación del juego

N.Escuchar("ALFA_HIDDEN", function()
	mostrarBarra()
	aplicarTecla()
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	if path == "" or path == "mundo" or path == "maps" or path == "maps.reveal" then V.RehacerArte() end
	if path == "" or path == "mundo" or path == "mundo.detalle" then V.Detalle() end
	if path == "" or path == "mundo" or path == "mundo.estiloMapa" then V.Estilo() end
	if path == "" or path == "mundo" or path == "mundo.teclaM" then aplicarTecla() end
	if path == "" or path == "nav" or path == "nav.mapIcons" or path == "maps.zoneLevels" or path == "mundo.nombres" then Mc.Reestilar() end
	mostrarBarra()
end)

if T and type(T.AlCambiarEstilo) == "function" then T.AlCambiarEstilo(function() Mc.Reestilar() end) end
