-- Alfa - Recolección: los nodos en el minimapa (toxic3000 / La Jauría, GPL-3.0).
--
-- La geometría es la de Alfa (1.4.9: N.Pines.VistaMinimapa y N.Pines.Proyectar,
-- Alfa_Mundo/Pines.lua: radio a la vista, giro con el jugador, minimapa redondo
-- o cuadrado; sin Alfa_Mundo, no hay puntos en el minimapa). Lo
-- que cuesta se hace poco:
--   * la búsqueda de nodos cercanos (R.Cercanos, por cuadrícula) solo
--     cuando te alejas un cuarto del alcance, cambia el zoom o cambian los
--     nodos o los filtros;
--   * mientras te mueves o giras se reubican los pines 30 veces por segundo
--     como mucho, y tras 0.4 s quieto el motor se duerme; moverte, girar,
--     el zoom o un cambio de zona lo despiertan (y un vigía cada 0.5 s).

local _, M = ...
local N = AlfaNucleo
local Pn = N.Pines -- (Alfa_Mundo/Pines.lua; nil sin Alfa_Mundo)
local R, P = M.R, M.P
local L = N.Textos(M.EN)

local abs, floor = math.abs, math.floor
local ID = R.ID

local Mini = {}
M.Mini = Mini

local TAM = 13
local FLECHA = 9          -- px: el disco de la flecha del jugador en el centro
local INTERVALO = 1 / 30
local DORMIR = 0.4

local pool = {}
local usados = 0
local cand = { n = 0, idx = {}, i = {}, wx = {}, wy = {} }
local consulta = { version = -1, busqueda = 0 }
local ultimo = {}
local motor, vigia
local quieto, acumulado = 0, 0

local function activo()
	if not N.Pines then return false end
	if N.Get(ID, "minimapa") == false or N.Oculto() or R.dormido then return false end
	-- 1.5.6 (B1): lo que elegiste para el minimapa (el modo limpio es de los mapas)
	if R.AlgunoVisible and not R.AlgunoVisible(true) then return false end
	if not Minimap or not Minimap:IsVisible() then return false end
	return not R.EnInstancia()
end

-- 1.5.7 (H7a): un tesoro que «Tesoros vistos» (N.Pines, rares.treasure) ya marca a menos de
-- 30 yd no sale otra vez aquí (era el mismo cofre dos veces). La respuesta se guarda por
-- candidato mientras no cambie la búsqueda ni esa capa (su versión y si se ve).
local TESOROS = "recoleccion.tesoros"
local cubre = { clave = nil }
local function tesoroCubierto(j, c)
	local idx, i = cand.idx[j], cand.i[j]
	local gr = M.GRUPOS[idx.g[i]]
	if not (gr and gr.tipo == "tesoros" and Pn and Pn.Cubre) then return false end
	local otra = Pn.CUBRE and Pn.CUBRE[TESOROS]
	local clave = otra and ((Pn.Version(otra) or 0) * 2 + (Pn.EsVisible(otra) and 1 or 0)) or -1
	if cubre.clave ~= clave or cubre.cand ~= consulta.busqueda then
		for k in pairs(cubre) do cubre[k] = nil end
		cubre.clave, cubre.cand = clave, consulta.busqueda
	end
	local v = cubre[j]
	if v == nil then
		v = Pn.Cubre(TESOROS, c, cand.wx[j], cand.wy[j], "minimapa") and true or false
		cubre[j] = v
	end
	return v
end
Mini.TesoroCubierto = tesoroCubierto -- (para las pruebas)

local function alEntrar(self)
	if not self.psIdx then return end
	P.Info(self, self.psIdx, self.psI, L["Lugar conocido: el punto del rastreo del juego dice si ahora hay algo."], "ANCHOR_LEFT")
end

local function alSalir(self)
	if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end

local function pin(k)
	local f = pool[k]
	if f then return f end
	f = N.MarcoBajo("Frame", nil, Minimap)
	P.Construir(f)
	f:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 4)
	-- 1.3.7: en combate los puntos no toman el ratón (atrapaban los clics del minimapa).
	f:SetScript("OnEnter", alEntrar)
	f:SetScript("OnLeave", alSalir)
	-- 1.4.1: después de los scripts (ponerlos le prende el ratón en el juego).
	f:EnableMouse(not (InCombatLockdown and InCombatLockdown()))
	pool[k] = f
	return f
end

local function raton(si)
	for _, f in pairs(pool) do
		f:EnableMouse(si)
		if not si and GameTooltip and GameTooltip:GetOwner() == f then GameTooltip:Hide() end
	end
end
N.Evento("PLAYER_REGEN_DISABLED", function() raton(false) end)
N.Evento("PLAYER_REGEN_ENABLED", function() raton(true) end)
M.MinimapaPines = function() return pool end -- para las pruebas

local function ocultarDesde(k)
	for j = k, usados do
		local f = pool[j]
		if f then
			f:Hide()
			f.psIdx, f.psI = nil, nil
		end
	end
	if k <= usados then usados = k - 1 end
end

local function ocultarTodo()
	ocultarDesde(1)
	ultimo.c = nil
end

-- Reubica los pines si algo cambió. -> true si dibujó
local function dibujar(forzar)
	if not activo() then
		if usados > 0 then ocultarTodo() end
		return false
	end
	local C = N.Cliente
	-- 1.5.6 (R8): una sola pregunta por cuadro para todo Alfa (N.MiPosicionMundo)
	local c, px, py = (N.MiPosicionMundo or C.PosicionJugador)()
	if not c then
		if usados > 0 then ocultarTodo() end
		return false
	end
	local radio, giro, cuadrado = Pn.VistaMinimapa()
	local mitad = Minimap:GetWidth() / 2
	local tam = TAM * (tonumber(N.Get(ID, "tamanoMinimapa")) or 1)
	local u = ultimo
	-- 1.5.1: lo recolectado hace poco deja de verse tenue a su hora aunque estés quieto
	-- (antes seguía tenue hasta que te movías): se revisa cada 30 s.
	local ahora = time and time() or 0
	local tramo = floor(ahora / 30)
	if not forzar and u.tramo == tramo and u.c == c and u.x == px and u.y == py and u.giro == giro and u.radio == radio
		and u.mitad == mitad and u.cuadrado == cuadrado and u.tam == tam and u.version == consulta.version
		and consulta.version == R.versionNodos then
		return false
	end
	-- ¿Hace falta buscar otra vez?
	local alcance = radio * (cuadrado and 1.42 or 1) + 20
	local q = consulta
	if q.version ~= R.versionNodos or q.c ~= c or abs(px - q.x) + abs(py - q.y) > alcance * 0.25
		or alcance > q.alcance or alcance < q.alcance * 0.6 then
		q.alcance = alcance
		q.c, q.x, q.y, q.version = c, px, py, R.versionNodos
		q.busqueda = q.busqueda + 1
		R.Cercanos(c, px, py, alcance * 1.3, cand)
	end
	u.c, u.x, u.y, u.giro, u.radio, u.mitad, u.cuadrado, u.tam, u.version = c, px, py, giro, radio, mitad, cuadrado, tam, q.version
	u.tramo = tramo
	-- 1.5.7 (H7b): sin nada cerca (la última búsqueda no trajo nada) no hay qué reubicar:
	-- el motor se duerme y el vigía (cada 0,5 s) busca otra vez al alejarte un cuarto del alcance.
	if cand.n == 0 and usados == 0 then return false end
	local limite = mitad - tam * 0.45
	local limite2 = limite * limite
	local Project = Pn.Proyectar
	-- 1.5.0 (O63): cada pin se mueve solo si cambió de píxel (y se viste solo si
	-- cambió lo que es): quieto o caminando despacio, casi nada que tocar.
	local K = N.Kit
	local pixel = K and K.Pixel and K.Pixel(Minimap) or 1
	if not (pixel and pixel > 0) then pixel = 1 end
	local k = 0
	for j = 1, cand.n do
		local x, y = Project(cand.wx[j] - px, cand.wy[j] - py, giro, radio, mitad, giro ~= nil, cuadrado, nil)
		local dentro
		if cuadrado then dentro = abs(x) <= limite and abs(y) <= limite else dentro = x * x + y * y <= limite2 end
		if dentro and not tesoroCubierto(j, c) then
			k = k + 1
			local f = pin(k)
			local idx, i = cand.idx[j], cand.i[j]
			local g = idx.g[i]
			local tenue = not R.Puede(g)
			-- 1.4.2: lo que recolectaste hace poco, tenue (aún no vuelve).
			local reciente = P.Reciente(idx.d[i], ahora) ~= nil
			if f.psIdx ~= idx or f.psI ~= i or f.psTam ~= tam or f.psTenue ~= tenue or f.psReciente ~= reciente
				or f.psVersion ~= R.version then
				P.Aplicar(f, g, tam, tenue, nil, reciente)
				f.psTam, f.psTenue, f.psReciente, f.psVersion = tam, tenue, reciente, R.version
				f.psPx = nil
			end
			f.psIdx, f.psI = idx, i
			local qx, qy = floor(x / pixel + 0.5), floor(y / pixel + 0.5)
			if f.psPx ~= qx or f.psPy ~= qy then
				f.psPx, f.psPy = qx, qy
				-- El juego dibuja tu flecha bajo todo lo del minimapa: lo que la tapa se aclara.
				local r = FLECHA + tam * 0.5
				f:SetAlpha(P.Alfa(tenue, reciente) * ((x * x + y * y < r * r) and 0.35 or 1))
				f:ClearAllPoints()
				f:SetPoint("CENTER", Minimap, "CENTER", qx * pixel, qy * pixel)
				Mini.movidas = (Mini.movidas or 0) + 1
			end
			if not f:IsShown() then f:Show() end
		end
	end
	if k > usados then usados = k end
	ocultarDesde(k + 1)
	return true
end

local function despertar()
	if R.dormido then return end -- 1.4.3 (plan 19): sin oficio de recolección, duerme
	-- 1.5.7 (H7b): apagado (o sin minimapa a la vista) nada lo despierta; sin nada cerca en la
	-- última búsqueda, tampoco moverse: el vigía mira cada 0,5 s si ya hay algo (y entonces sí).
	if not activo() then return end
	if cand.n == 0 and usados == 0 and consulta.version == R.versionNodos then return end
	if motor and not motor:IsShown() then
		quieto, acumulado = 0, 0
		motor:Show()
	end
end
Mini.Despertar = despertar
Mini.Motor = function() return motor end -- (1.5.7: para las pruebas)
Mini.Dibujar = function(forzar) return dibujar(forzar) end -- (para las pruebas)

function Mini.Instalar()
	if motor or not Minimap then return end
	R.versionNodos = R.versionNodos or 0
	-- El motor cuelga de la capa de Alfa: si Alfa se oculta, se detiene solo.
	motor = CreateFrame("Frame", nil, N.Capa)
	motor:Hide()
	motor:SetScript("OnUpdate", N.Protegido(function(self, elapsed)
		acumulado = acumulado + elapsed
		if acumulado < INTERVALO then return end
		local paso = acumulado
		acumulado = 0
		if dibujar(false) then
			quieto = 0
		else
			quieto = quieto + paso
			if quieto >= DORMIR then self:Hide() end
		end
	end))
	Mini.Vigia()
	for _, evento in ipairs({
		"PLAYER_STARTED_MOVING", "PLAYER_STARTED_TURNING", "MINIMAP_UPDATE_ZOOM", "CVAR_UPDATE",
		"ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD",
	}) do
		N.Evento(evento, despertar)
	end
	dibujar(true)
end

-- El vigía (cada medio segundo mira si hay que despertar) solo corre con el
-- minimapa de Recolección encendido: apagado, no gasta nada. 1.1.8.
-- 1.3.2: y solo con el minimapa a la vista (y Alfa sin ocultar): sin él,
-- se quita (N.Quitar) y vuelve al mostrarse.
local enganchado = false
local function minimapaALaVista()
	local m = rawget(_G, "Minimap")
	if type(m) == "table" and m.IsVisible and not m:IsVisible() then return false end
	return not (N.Oculto and N.Oculto())
end
function Mini.Vigia()
	local m = rawget(_G, "Minimap")
	if not enganchado and type(m) == "table" and m.HookScript then
		enganchado = true
		m:HookScript("OnShow", function() Mini.Vigia() end)
		m:HookScript("OnHide", function() Mini.Vigia() end)
	end
	local on = N.Get(ID, "minimapa") ~= false and minimapaALaVista() and not R.dormido
	if on and not vigia then
		vigia = N.Ticker("recoleccion.minimapa", 0.5, function()
			if dibujar(false) then despertar() end
		end)
	elseif not on and vigia then
		vigia:Cancel()
		vigia = nil
	end
end

function Mini.Refrescar()
	R.versionNodos = (R.versionNodos or 0) + 1
	if motor then
		dibujar(true)
		despertar()
	end
end

R.AlCambiar(function(que)
	if que == "nodos" or que == "filtros" then Mini.Refrescar() end
	-- 1.4.3 (plan 19): al dormir, nada en el minimapa; al despertar, vuelve.
	if que == "sueno" and motor then
		Mini.Vigia()
		if R.dormido then
			motor:Hide()
			ocultarTodo()
		else
			Mini.Refrescar()
		end
	end
end)

local PROPIOS = { ["recoleccion.minimapa"] = true, ["recoleccion.tamanoMinimapa"] = true }
N.Escuchar("SETTING_CHANGED", function(path)
	if PROPIOS[path] or path == "" or path == ID then
		if motor then Mini.Vigia() end
		Mini.Refrescar()
	end
end)

N.Escuchar("ALFA_HIDDEN", function(oculto)
	if motor then Mini.Vigia() end
	if oculto then ocultarTodo() else Mini.Refrescar() end
end)
