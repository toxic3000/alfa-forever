-- Alfa - la tarjeta de un raro (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrita de nuevo para Alfa (paquete 2), con el mismo aspecto.
--
-- Cuando el motor ve un raro, un tesoro o al fundador (RARE_SPOTTED), sale el
-- anuncio grande de Alfa (K.Anuncio). Con los anuncios grandes apagados
-- (bienvenida.anuncios), esta tarjeta:
--   arriba, la banda de noche (el cielo, la bruma y la banda del estilo): Lya
--     atenta con el ícono de lo que es en un disco, quién lo encontró («Lya
--     olfateó un raro»), su nombre y una línea de lo que es (nivel, tipo, zona);
--   abajo, a cuánto está (o «A la vista», o dónde suele salir) y qué hacer, a
--     la derecha: «Seleccionarlo» (no en tesoros), «Su ficha» y «Ir de caza»
--     (la principal: la flecha al raro, a donde se vio o a donde suele salir).
-- Baja desde arriba con un fundido, una línea se vacía mientras espera (con
-- una huella que camina), se queda mientras el ratón está encima y se va sola
-- tras rares.toastSeconds. Se arrastra (rares.toastPoint). Una a la vez.
--
-- Seleccionar es una acción protegida: un botón seguro propio
-- (AlfaRareCardTarget, bajo UIParent) va encima de «Seleccionarlo» con la
-- macro /targetexact del raro, su /ping para el grupo y su marca (con «Marcar
-- lo que seleccionan»). Se arma solo fuera de combate; PLAYER_REGEN_DISABLED
-- (antes del bloqueo) lo suelta para que la tarjeta pueda moverse y cerrarse
-- en la pelea, y el botón se ve apagado, con un globo que manda al botón de
-- raros y su tecla. Al terminar la pelea se arma otra vez.
-- El fundador: su escudo solo (sin disco), «¡El fundador de Alfa anda cerca!»
-- y «Saludar» (lo selecciona y lo saluda).
--
--   AlfaBase.Tarjeta = Tr
--   Tr.Mostrar(aviso), Tr.Ocultar(), Tr.Actual()
--   Tr.Datos(aviso)      «Nivel 11 Raro  ·  Bosque de Elwynn»
--   Tr.Distancia(aviso)  «85 yd» | «A la vista» | «Donde suele salir: 120 yd» | lo del fundador | nil
--   Tr.Macro(aviso)      la macro de «Seleccionarlo» (nil: sin botón)
--   Tr.marco, Tr.seguro  (una vez armada)

local B = AlfaBase
local T = B.T

local floor, max, min, format, concat = math.floor, math.max, math.min, string.format, table.concat
local type, ipairs, pcall, tonumber = type, ipairs, pcall, tonumber

local Tr = {}
B.Tarjeta = Tr

-- Medidas: ANCHO al menos; hasta ANCHO_MAX si el nombre, los datos o los
-- botones lo piden (una traducción, una zona de nombre largo).
local ANCHO, ANCHO_MAX, BANDA, FILA = 380, 520, 68, 48
local BAJAR = 7 -- el nombre y los datos bajan esto bajo la línea de quién lo encontró
local LOBA, DISCO = 40, 18
local MARGEN = 16
local ARO = 32
local ESCUDO = 40
local TEXTO_X = MARGEN + ARO + 12
local PUNTO = "  \194\183  "
local LUGAR = { "TOP", 0, -132 }

local f, actual

local function Kit()
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and rawget(Nu, "Kit")
	return type(K) == "table" and K or nil
end

local function ajuste(clave) return B.Ajuste("rares." .. clave) end
local function bloqueo() return InCombatLockdown and InCombatLockdown() and true or false end
local function legible(v) return type(v) == "string" and v ~= "" and not (issecretvalue and issecretvalue(v)) end

-- El color de cada tipo en la paleta: raro, tesoro (el de los objetos), el fundador (el oro de las misiones).
local function colorDe(tipo)
	if tipo == "founder" then return "quest" end
	return tipo == "treasure" and "object" or "rare"
end

local function nivelTexto(desde, hasta)
	if desde == -1 then return "??" end
	if not desde then return nil end
	if hasta and hasta ~= desde then return desde .. "\226\128\147" .. hasta end
	return tostring(desde)
end

local function tipoTexto(tipo, elite)
	if tipo == "treasure" then return T("Tesoro") end
	return elite and T("Raro de élite") or T("Raro")
end

local function yardas(yd)
	if not yd then return nil end
	local V = B.Viaje
	if V and V.Distancia then return V.Distancia(yd, { round = 5, compact = true }) end
	return format("%d yd", floor(yd / 5 + 0.5) * 5)
end

---------------------------------------------------------------------------
-- Lo que dice
---------------------------------------------------------------------------
function Tr.Datos(a)
	if a.kind == "founder" then return a.zone and (a.name .. PUNTO .. a.zone) or a.name end
	local nivel = nivelTexto(a.level, a.levelMax)
	local tipo = tipoTexto(a.kind, a.elite)
	local partes = { nivel and (format(T("Nivel %s"), nivel) .. " " .. tipo) or tipo }
	if a.zone then partes[2] = a.zone end
	return concat(partes, PUNTO)
end

function Tr.Distancia(a)
	if a.kind == "founder" then
		if a.enemy then return T("Otra facción: saluda desde una distancia segura") end
		return a.button and T("Saluda con el botón de raro") or T("Ve a saludar")
	end
	if a.yards then return yardas(a.yards) end
	if a.inSight then return T("A la vista") end
	if a.spawnYards then return format(T("Aparición conocida %s"), yardas(a.spawnYards)) end
	return nil
end

---------------------------------------------------------------------------
-- La macro de «Seleccionarlo» (y «Saludar»)
---------------------------------------------------------------------------
local TOPE_MACRO = 255
local MARCA_DE_FABRICA = { mob = 8, npc = 1 }
local marcasCiclo = 0

local function nombreSeguro(n) return legible(n) and not n:find("%c") end

local function bandera(fn, ...)
	if type(fn) ~= "function" then return false end
	local bien, v = pcall(fn, ...)
	if not bien or (issecretvalue and issecretvalue(v)) then return nil end
	return v and true or false
end

-- Si puedes poner íconos: solo, líder o ayudante de banda: «set»; en un grupo
-- sin mando, «free» (solo a quien no tiene uno); en una banda sin mando, nil.
local function puedeMarcar()
	local banda = bandera(IsInRaid)
	local grupo = banda or bandera(IsInGroup)
	if banda == false and grupo == false then return "set" end
	if bandera(UnitIsGroupLeader, "player") then return "set" end
	if banda == false then return "free" end
	return bandera(UnitIsGroupAssistant, "player") and "set" or nil
end

local function marcaElegida(tipo)
	local v = B.Ajuste(tipo == "npc" and "qol.markNpc" or "qol.markMob")
	if v == "cycle" then return v end
	v = tonumber(v)
	if v and v >= 1 and v <= 8 and v == floor(v) then return v end
	return MARCA_DE_FABRICA[tipo]
end

local function lineaMarca()
	if not B.Ajuste("qol.markTarget") then return nil end
	local puede = puedeMarcar()
	if not puede then return nil end
	local icono = marcaElegida("mob")
	local quien = "/tm [@target,harm,nodead]"
	if icono ~= "cycle" then return quien .. (puede == "set" and " !" or " ~") .. icono end
	local otra, libres = marcaElegida("npc"), {}
	for i = 1, 8 do if i ~= otra then libres[#libres + 1] = i end end
	return quien .. " ~" .. libres[marcasCiclo % #libres + 1]
end

local function lineaPing()
	local c = rawget(_G, "SLASH_PING1")
	if type(c) ~= "string" or not c:find("^/[^%s%c]+$") then return nil end
	return c .. " [@target]"
end

function Tr.Macro(a)
	if type(a) ~= "table" or a.kind == "treasure" or (a.source == "sample" and not a.id) then return nil end
	local nombre = a.name
	if not nombreSeguro(nombre) then return nil end
	if a.kind == "founder" then
		-- Fuera de combate desde nada; su nombre completo, y si no, el primero; y saludar.
		local l = { "/cleartarget [nocombat]", "/targetexact " .. nombre }
		local primero = nombre:match("^(%S+)%s")
		if primero then l[#l + 1] = "/targetexact [noexists] " .. primero end
		l[#l + 1] = "/wave"
		return concat(l, "\n")
	end
	local l = { "/cleartarget [nocombat]", "/targetexact " .. nombre, "/cleartarget [dead]" }
	l[#l + 1] = lineaPing()
	l[#l + 1] = lineaMarca()
	local texto = concat(l, "\n")
	if #texto > TOPE_MACRO then return nil end
	return texto
end

local function teclaTexto(k)
	if not legible(k) then return nil end
	local t = GetBindingText and GetBindingText(k)
	return legible(t) and t or k
end

---------------------------------------------------------------------------
-- Las acciones
---------------------------------------------------------------------------
-- Donde está ahora la viñeta del minimapa (más fresca que el aviso): en tu
-- mapa, o en el primero de sus padres que la tenga.
local function dondeVineta(vguid)
	local V, M = C_VignetteInfo, C_Map
	if not (vguid and V and V.GetVignettePosition and M and M.GetBestMapForUnit) then return nil end
	local mapa = M.GetBestMapForUnit("player")
	for _ = 1, 4 do
		if not mapa or mapa == 0 then return nil end
		local bien, p = pcall(V.GetVignettePosition, vguid, mapa)
		if bien and p then
			local x, y
			if p.GetXY then x, y = p:GetXY() else x, y = p.x, p.y end
			if x and y and not (x == 0 and y == 0) then return mapa, x * 100, y * 100 end
		end
		local info = M.GetMapInfo and M.GetMapInfo(mapa)
		mapa = info and info.parentMapID
	end
	return nil
end

local function irDeCaza()
	local a = actual
	if not a then return end
	local mapa, x, y, marco = a.map, a.x, a.y, a.f
	local vm, vx, vy = dondeVineta(a.vignette)
	if vm then mapa, x, y, marco = vm, vx, vy, nil end
	if not (mapa and x and y) then return end
	local V = B.Viaje
	if V and V.Destino then V.Destino(mapa, x, y, a.name, marco) end
	Tr.Ocultar()
end

local function suFicha()
	local a = actual
	if not a then return end
	B.Emitir("SHOW_RARES", a.kind, a.id)
	Tr.Ocultar()
end

-- Suelta el botón seguro: oculto y sin ancla. Solo fuera de combate.
local function soltar()
	local s = Tr.seguro
	if not s or bloqueo() then return end
	s:Hide()
	s:ClearAllPoints()
end

-- «Seleccionarlo»: a la vista si hay macro; prendido cuando el seguro ya la
-- tiene encima; si no, apagado y con un globo que manda al botón de raros.
local function pintarSeleccionar(visible, armado)
	local b = f.Target
	b:SetShown(visible)
	b:SetEnabled(armado)
	b:SetAlpha(armado and 1 or 0.5)
	if armado or not visible then
		b.psTip, b.psTipLines = nil, nil
		return
	end
	local K = Kit()
	local tecla = teclaTexto(GetBindingKey and GetBindingKey("CLICK AlfaRareButton:LeftButton"))
	local r, g, bl = K.Color("textDim")
	-- 1.7.7 (R6): con el recuadro cerrado el botón de raro está guardado con él: no se manda a un botón que no ves.
	local boton = rawget(_G, "AlfaRareButton")
	local seVe = boton and boton.IsVisible and boton:IsVisible()
	local texto
	if seVe then
		texto = tecla and format(T("La tarjeta no puede seleccionar durante un combate. Usa el botón de raro o su tecla (%s)."), tecla)
			or T("La tarjeta no puede seleccionar durante un combate. Usa el botón de raro.")
	else
		texto = tecla and format(T("La tarjeta no puede seleccionar durante un combate. Usa la tecla del botón de raro (%s)."), tecla)
			or T("La tarjeta no puede seleccionar durante un combate. Al terminar, clic aquí.")
	end
	b.psTip = b.Label:GetText()
	b.psTipLines = { { texto, r, g, bl } }
end

local function armar()
	local texto = actual and Tr.Macro(actual)
	if not texto then
		soltar()
		pintarSeleccionar(false, false)
		return
	end
	if bloqueo() then
		pintarSeleccionar(true, false)
		return
	end
	local s = Tr.seguro
	s:SetAttribute("useOnKeyDown", false)
	s:SetAttribute("type", "macro")
	s:SetAttribute("macrotext", texto)
	s:ClearAllPoints()
	s:SetAllPoints(f.Target)
	s:SetFrameStrata(f:GetFrameStrata())
	s:SetFrameLevel(f.Target:GetFrameLevel() + 2)
	s:Show()
	pintarSeleccionar(true, true)
	if marcaElegida("mob") == "cycle" then marcasCiclo = marcasCiclo + 1 end
end

-- El botón seguro que selecciona va encima del botón «Seleccionar» de la
-- tarjeta, sin dibujo propio: lo que se ve es el de la tarjeta, así que el
-- ratón que entra o sale del seguro se le pasa a él (con su brillo).
local function pasarRaton(script, brillar)
	return function()
		local visible = f.Target
		if brillar then visible:LockHighlight() else visible:UnlockHighlight() end
		local fn = visible:GetScript(script)
		if fn then fn(visible) end
	end
end

local function crearSeguro()
	local boton = CreateFrame("Button", "AlfaRareCardTarget", UIParent, "SecureActionButtonTemplate")
	-- Los clics que el juego le pasa a un botón de addon no dicen si bajan o
	-- suben: se aceptan los dos y, con useOnKeyDown apagado al armarlo, el
	-- botón actúa una sola vez, al soltar.
	boton:RegisterForClicks("AnyDown", "AnyUp")
	boton:SetScript("OnEnter", pasarRaton("OnEnter", true))
	boton:SetScript("OnLeave", pasarRaton("OnLeave", false))
	Tr.seguro = boton
	if bloqueo() then return end
	boton:Hide()
end

---------------------------------------------------------------------------
-- La tarjeta
---------------------------------------------------------------------------
local function anclar(dy)
	local p = f.alfaAncla
	f:ClearAllPoints()
	f:SetPoint(p[1], p[2], p[3], p[4], p[5] + (dy or 0))
end

local function ponerEnSuLugar()
	local p = ajuste("toastPoint")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = LUGAR end
	f.alfaAncla = { p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0 }
	anclar(0)
end

-- La banda de arriba se oscurece hacia abajo: del color `alto` (arriba) al
-- `bajo` (abajo), cada uno { r, g, b }. Un cliente sin degradados la pinta del
-- color de abajo.
local function degradado(t, alto, bajo)
	if not (t.SetGradient and CreateColor) then
		t:SetVertexColor(bajo[1], bajo[2], bajo[3], 1)
		return
	end
	t:SetVertexColor(1, 1, 1, 1)
	-- (el juego pide primero el color de abajo y luego el de arriba)
	t:SetGradient("VERTICAL", CreateColor(bajo[1], bajo[2], bajo[3], 1), CreateColor(alto[1], alto[2], alto[3], 1))
end

local function crear()
	local K = Kit()
	local P, Pi = K.Piezas, K.Piel
	f = CreateFrame("Frame", "AlfaRareToast", B.Capa)
	f:SetSize(ANCHO, BANDA + FILA)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f.psLight = true -- en el estilo del juego, el marco claro de la ventana de guía
	Pi.Pintar(f, "window")

	-- La banda de noche: qué es.
	local arriba = CreateFrame("Frame", nil, f)
	arriba:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	arriba:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
	arriba:SetHeight(BANDA)
	f.Head = arriba
	f.Night = arriba:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.Night:SetTexture(K.Medio("white"))
	f.Night:SetAllPoints(arriba)
	K.Pintar(f.Night, function(t)
		t:SetShown(not K.Clasico())
		degradado(t, { K.Color("scrim") }, { K.Color("bg") })
	end)
	f.Haze = P.Bruma(arriba, { height = BANDA, sub = -6 })
	f.Band = Pi.Banda(arriba, "BACKGROUND", -5)
	if f.Band then
		f.Band:SetAllPoints(arriba)
		f.Band:SetTexCoord(Pi.CoordsBanda(ANCHO - 2, BANDA))
	end
	f.BandRule = P.Divisor(f)
	f.BandRule:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -(BANDA + 1))
	f.BandRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -(BANDA + 1))

	-- Lya atenta sobre el aro (que queda invisible: es el ancla del texto) y,
	-- abajo a la derecha, en un disco, lo que es.
	f.Ring = K.TexturaAspecto(arriba, "ARTWORK", "qol-ring", "rare")
	f.Ring:SetSize(ARO, ARO)
	f.Ring:SetPoint("LEFT", arriba, "LEFT", MARGEN - 1, 0)
	f.Ring:SetAlpha(0)
	f.Glyph = K.TexturaAspecto(arriba, "OVERLAY", "lobo-atento")
	f.Glyph:SetSize(LOBA, LOBA)
	f.Glyph:SetPoint("CENTER", f.Ring, "CENTER", 0, 0)
	f.BadgeBack = K.TexturaAspecto(arriba, "OVERLAY", "circle", "bg", 1)
	f.BadgeBack:SetSize(DISCO + 4, DISCO + 4)
	f.BadgeBack:SetPoint("CENTER", f.Ring, "BOTTOMRIGHT", -2, 3)
	f.Badge = K.TexturaAspecto(arriba, "OVERLAY", "qol-target", "rare", 2)
	f.Badge:SetSize(DISCO - 6, DISCO - 6)
	f.Badge:SetPoint("CENTER", f.BadgeBack, "CENTER", 0, 0)

	f.Name = K.TextoAspecto(arriba, "title", "title")
	f.Name:SetPoint("BOTTOMLEFT", f.Ring, "RIGHT", 12, 1 - BAJAR)
	f.Name:SetPoint("RIGHT", arriba, "RIGHT", -40, 0)
	f.Name:SetJustifyH("LEFT")
	f.Name:SetWordWrap(false)
	f.Facts = K.TextoAspecto(arriba, "small", "textDim")
	f.Facts:SetPoint("TOPLEFT", f.Ring, "RIGHT", 12, -3 - BAJAR)
	f.Facts:SetPoint("RIGHT", arriba, "RIGHT", -MARGEN, 0)
	f.Facts:SetJustifyH("LEFT")
	f.Facts:SetWordWrap(false)
	f.Kicker = K.TextoAspecto(arriba, "caption", "accent")
	f.Kicker:SetPoint("BOTTOMLEFT", f.Name, "TOPLEFT", 0, 2)
	f.Kicker:SetPoint("RIGHT", arriba, "RIGHT", -40, 0)
	f.Kicker:SetJustifyH("LEFT")
	for _, fs in ipairs({ f.Kicker, f.Name, f.Facts }) do
		K.Pintar(fs, function(t)
			local r, g, b = K.Color("shade")
			t:SetShadowOffset(0, -1)
			t:SetShadowColor(r, g, b, 0.85)
		end)
	end

	f.Close = P.BotonIcono(arriba, "close", 22, T("Dejarlo ir"), function() Tr.Ocultar() end, 12)
	f.Close:SetPoint("TOPRIGHT", arriba, "TOPRIGHT", -8, -8)

	-- La fila: a cuánto está y qué hacer (la principal, a la derecha).
	local yFila = BANDA + 1 + FILA / 2
	f.Dart = K.TexturaAspecto(f, "ARTWORK", "ic-huella", "rare")
	f.Dart:SetSize(14, 14)
	f.Dart:SetPoint("LEFT", f, "TOPLEFT", MARGEN, -yFila)
	f.Distance = K.TextoAspecto(f, "heading", "text")
	f.Distance:SetPoint("LEFT", f.Dart, "RIGHT", 8, 0)
	f.Distance:SetWordWrap(false)

	f.Waypoint = P.Boton(f, T("Ir de caza"), irDeCaza, { primary = true, height = 28, icon = "ic-huella" })
	f.Waypoint:SetPoint("RIGHT", f, "TOPRIGHT", -MARGEN, -yFila)
	f.Open = P.Boton(f, T("Su ficha"), suFicha, { height = 28, icon = "search" })
	-- El que se ve; el clic lo hace el seguro de encima. Si le llega un clic
	-- (el seguro aún no estaba encima), se pone encima ya y se dice.
	f.Target = P.Boton(f, T("Seleccionarlo"), function()
		if bloqueo() then return end
		armar()
		B.Escribir(T("Toca «Seleccionarlo» otra vez, o usa el botón de raros."))
	end, { height = 28, icon = "qol-target" })
	crearSeguro()

	f.Timer = P.Avance(f, 2)
	f.Timer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Timer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Paw = K.TexturaAspecto(f, "OVERLAY", "ic-huella", "accent")
	f.Paw:SetSize(10, 10)
	f.Paw:SetPoint("BOTTOM", f, "BOTTOMLEFT", 6, 4)

	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local p, _, _, x, y = self:GetPoint(1)
		if p then B.PonerAjuste("rares.toastPoint", { p, floor(x + 0.5), floor(y + 0.5) }) end
	end)
	f:SetScript("OnUpdate", B.Protegido(function(self, dt)
		if self:IsMouseOver() then return end
		self.alfaQueda = (self.alfaQueda or 0) - dt
		local parte = max(0, self.alfaQueda) / (self.alfaTotal or 1)
		-- La línea y la huella se mueven solo cuando cambia el píxel (o el ancho).
		local ancho = self:GetWidth()
		local px = floor(parte * (ancho - 2) + 0.5)
		if px ~= self.alfaPx or ancho ~= self.alfaAncho then
			self.alfaPx, self.alfaAncho = px, ancho
			P.PonerAvance(self.Timer, parte, ancho - 2)
			self.Paw:SetPoint("BOTTOM", self, "BOTTOMLEFT", 6 + (ancho - 12) * parte, 4)
		end
		if self.alfaQueda <= 0 then Tr.Ocultar() end
	end))
	-- La luz del aro, dentro de la banda.
	P.Aro(f, { height = BANDA })
	f:Hide()
	Tr.marco = f
end

---------------------------------------------------------------------------
-- El anuncio grande (lo de siempre desde la 1.2.7) o la tarjeta
---------------------------------------------------------------------------
local sonidoPendiente = false
local function sonar()
	if not ajuste("sound") then return end
	local kit = ({ raid = "RAID_WARNING", ready = "READY_CHECK", whisper = "UI_RAID_BOSS_WHISPER_WARNING" })[ajuste("soundKit")]
	local id = ({ raid = 8959, ready = 8960, whisper = 37666 })[ajuste("soundKit")]
	id = (kit and SOUNDKIT and SOUNDKIT[kit]) or id
	if id then B.Intentar("raros.sonido", B.Sonido, id, "Master") end
end
Tr.Sonar = sonar
-- 1.5.0 (oleada 3): el olfato de Alfa (Alfa_Nucleo/Raros.lua) pide el sonido
-- antes de avisar; suena cuando el aviso de verdad sale.
function Tr.PedirSonido() sonidoPendiente = true end

-- ¿Sigue cerca? Recién visto, sí; luego, si su viñeta o su placa siguen ahí.
local function sigueCerca(a)
	local desde = GetTime()
	return function()
		if GetTime() - desde < 5 or not legible(a.name) then return true end
		local V = C_VignetteInfo
		if V and V.GetVignettes and V.GetVignetteInfo then
			local bien, lista = pcall(V.GetVignettes)
			for _, g in ipairs(bien and type(lista) == "table" and lista or {}) do
				local ok, info = pcall(V.GetVignetteInfo, g)
				if ok and type(info) == "table" and legible(info.name) and info.name == a.name then return true end
			end
		end
		for _, u in ipairs({ "target", "mouseover" }) do
			local n = UnitName and UnitName(u)
			if legible(n) and n == a.name then return true end
		end
		for i = 1, 40 do
			local u = "nameplate" .. i
			if UnitExists and UnitExists(u) then
				local n = UnitName(u)
				if legible(n) and n == a.name then return true end
			end
		end
		return false
	end
end

local function enInstancia()
	local C = B.Cliente
	return C and C.EnInstancia and C.EnInstancia() and true or false
end

local function anuncio(a, conSonido)
	local Nu = rawget(_G, "AlfaNucleo")
	local K = Kit()
	if not (K and K.Anuncio) then return false end
	local estilo = a.kind == "founder" and "manada" or a.kind == "treasure" and "tesoro" or "raro"
	-- Este tipo apagado o «No molestar»: nada (ni tarjeta ni sonido); solo
	-- con los anuncios grandes apagados sale la tarjeta.
	if B.Ajuste("bienvenida.anuncios") == false then return false end
	if B.Ajuste("anuncios." .. estilo) == false then return "nada" end
	if Nu.EnCalma and Nu.EnCalma() then return "nada" end
	if K.AnuncioPrendido and not K.AnuncioPrendido(estilo) then return false end
	local snd = conSonido and sonar or false
	if a.kind == "founder" then
		actual = a
		return K.Anuncio({ sobre = T("El alfa de La Jauría anda cerca"), titulo = a.name or "", estilo = estilo,
			clave = "raro", texto = Tr.Distancia(a) or "", lobo = "aullando", segundos = 8, sonido = snd, caduca = GetTime() + 60 })
	end
	local dist = Tr.Distancia(a)
	local texto = Tr.Datos(a)
	-- La zona donde ya estás no se repite.
	local aqui = GetRealZoneText and GetRealZoneText()
	if a.zone and legible(aqui) and aqui == a.zone then
		texto = texto:gsub(PUNTO:gsub("%p", "%%%0") .. a.zone:gsub("%p", "%%%0") .. "$", "")
	end
	texto = texto .. (dist and (PUNTO .. dist) or "")
	local puede = a.map ~= nil and a.x ~= nil
	local o = { sobre = a.kind == "treasure" and T("Lya encontró un tesoro") or T("Lya olfateó un raro"),
		titulo = a.name or "", texto = texto, lobo = "atento", segundos = 7, estilo = estilo, clave = "raro",
		caduca = GetTime() + 60, vigente = sigueCerca(a), sonido = snd,
		alClic = puede and function() actual = a irDeCaza() end or nil, pista = puede and T("Clic: ir de caza") or nil }
	-- En plena pelea o en una mazmorra: un ícono chico ya; el grande después,
	-- si el raro sigue ahí (en una mazmorra, solo el chico).
	if bloqueo() or enInstancia() then
		if K.AnuncioChico then
			K.AnuncioChico({ titulo = a.name or "", lobo = "atento", color = estilo == "tesoro" and "oro" or "raro", segundos = 6 })
		end
		if snd then sonar() end
		o.sonido = false
		if enInstancia() then actual = a return true end
	end
	actual = a
	return K.Anuncio(o)
end

function Tr.Mostrar(a)
	if type(a) ~= "table" then return end
	local conSonido = sonidoPendiente
	sonidoPendiente = false
	if anuncio(a, conSonido) then return end
	if conSonido then sonar() end
	if not f then crear() end
	local K = Kit()
	local P, Pi = K.Piezas, K.Piel
	actual = a
	local fundador = a.kind == "founder"
	if fundador then
		f.Glyph:SetTexture(K.Medio("founder-emblem"))
		f.Glyph:SetSize(ESCUDO, ESCUDO)
	else
		f.Glyph:SetTexture(K.Medio("lobo-atento"))
		f.Glyph:SetSize(LOBA, LOBA)
		f.Badge:SetTexture(K.Medio(a.kind == "treasure" and "icon-treasure" or "qol-target"))
		K.Colorear(f.Badge, colorDe(a.kind))
	end
	K.Colorear(f.Glyph, nil)
	f.Glyph:SetVertexColor(1, 1, 1, 1)
	f.Badge:SetShown(not fundador)
	f.BadgeBack:SetShown(not fundador)
	f.Kicker:SetText(fundador and T("El alfa de La Jauría anda cerca") or a.kind == "treasure" and T("Lya encontró un tesoro")
		or T("Lya olfateó un raro"))
	f.Name:SetText(fundador and T("¡El fundador de Alfa está cerca!") or a.name or "")
	f.Facts:SetText(Tr.Datos(a))
	local dist = Tr.Distancia(a)
	f.Distance:SetText(dist or "")
	f.Distance:SetShown(dist ~= nil)
	f.Dart:SetShown(dist ~= nil)
	f.Waypoint:SetShown(a.map ~= nil and a.x ~= nil)
	P.TextoBoton(f.Open, T("Su ficha"))
	P.TextoBoton(f.Waypoint, a.kind == "treasure" and T("Ir por él") or T("Ir de caza"))
	f.Open:SetShown(a.id ~= nil)
	f.Target:SetShown(Tr.Macro(a) ~= nil)
	P.TextoBoton(f.Target, fundador and T("Saludar") or T("Seleccionarlo"))
	-- Los botones que se ven, de derecha a izquierda, a 8 px.
	local botones, previo = 0, nil
	for _, b in ipairs({ f.Waypoint, f.Open, f.Target }) do
		if b:IsShown() then
			b:ClearAllPoints()
			if previo then
				b:SetPoint("RIGHT", previo, "LEFT", -8, 0)
				botones = botones + 8
			else
				b:SetPoint("RIGHT", f, "TOPRIGHT", -MARGEN, -(BANDA + 1 + FILA / 2))
			end
			botones = botones + b:GetWidth()
			previo = b
		end
	end
	local anchoDist = dist and (14 + 8 + K.AnchoTexto(f.Distance) + 16) or 0
	local ancho = min(ANCHO_MAX, max(ANCHO,
		TEXTO_X + K.AnchoTexto(f.Name) + 40,
		TEXTO_X + K.AnchoTexto(f.Kicker) + 40,
		TEXTO_X + K.AnchoTexto(f.Facts) + MARGEN,
		MARGEN + anchoDist + botones + MARGEN))
	f:SetWidth(ancho)
	P.AcomodarAro(f)
	f.Distance:SetWidth(max(1, ancho - MARGEN * 2 - 22 - botones - 16))
	if f.Band then f.Band:SetTexCoord(Pi.CoordsBanda(ancho - 2, BANDA)) end
	local seg = tonumber(ajuste("toastSeconds")) or 20
	f.alfaTotal, f.alfaQueda = seg, seg
	f.alfaPx, f.alfaAncho = nil, nil
	P.PonerAvance(f.Timer, 1, ancho - 2)
	local yaEstaba = f:IsShown()
	ponerEnSuLugar()
	f:Show()
	armar()
	if not yaEstaba then
		-- Baja desde arriba mientras aparece.
		f.alfaAlValor = function(_, dy) anclar(dy) end
		K.Animar(f, "alpha", 0, 1, K.ANIM.lento, "out")
		K.Animar(f, "valor", 18, 0, K.ANIM.lento * 1.5, "out")
	end
end

function Tr.Ocultar()
	actual = nil
	soltar()
	if f then f:Hide() end
end

function Tr.Actual() return actual end

-- Empieza una pelea: antes del bloqueo se suelta el seguro (la tarjeta puede
-- moverse y cerrarse); al terminar, se arma otra vez si sigue a la vista.
B.Evento("PLAYER_REGEN_DISABLED", function()
	if not (f and actual) then return end
	soltar()
	pintarSeleccionar(Tr.Macro(actual) ~= nil, false)
end)
B.Evento("PLAYER_REGEN_ENABLED", function()
	if f and actual and f:IsShown() then armar() else soltar() end
end)

-- Con Alfa oculto no sale (un raro es noticia, no algo para después), y
-- ocultar Alfa la quita.
B.Escuchar("RARE_SPOTTED", function(a)
	if not B.Oculto() then Tr.Mostrar(a) end
end)
B.Escuchar("ALFA_HIDDEN", function(oculto)
	if oculto and f and f:IsShown() then Tr.Ocultar() end
end)
