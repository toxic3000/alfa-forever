-- Alfa - el botón «Alfa» del menú Esc (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo para Alfa (paquete 2), igual al usarlo:
--   * clic: cierra el menú Esc y abre la ventana de Alfa (la última página
--     vista), trayendo de vuelta un Alfa oculto; sirve también en combate;
--   * clic derecho: el menú de Alfa, a su derecha (el Esc sigue abierto hasta
--     que eliges una fila);
--   * al pasar el ratón, el mismo cuadro que el lobo del minimapa.
-- Ajuste ui.gameMenuButton (de fábrica prendido; Apariencia > Ventanas > Menús).
--
-- Dónde: en la sección de addons de arriba, tras «Tienda» (u «Opciones» sin
-- tienda). El menú de Forever arma sus botones en InitButtons y los apila por
-- layoutIndex; el nuestro es hijo suyo con un layoutIndex entre el de la
-- tienda y el siguiente, abriendo su propia sección. Si EllesmereUI puso los
-- suyos bajo la tienda, el nuestro va justo debajo de su último botón y un
-- separador nuestro guarda su lugar en el apilado.
-- Aspecto: con la plantilla de botón del propio menú (se ve como sus
-- vecinos); si una piel restyla los botones del menú, cada vez que se abre el
-- nuestro copia, solo leyendo, lo que se ve del botón al que sigue (qué
-- texturas esconde, la letra y su color) y, si esos van planos, le pone un
-- fondo plano propio con borde (con EllesmereUI, su propio borde).
-- Nada de Blizzard se escribe ni se mueve: los marcos son nuestros, el gancho
-- tras InitButtons solo lee. Un menú viejo (sin InitButtons) lo lleva bajo su
-- orilla de abajo. Con la interfaz de mando no hay botón.
--
--   AlfaBase.BotonEsc = Be
--   Be.Abrir(), Be.Menu(boton), Be.Espejo(boton, vecino), Be.Refrescar(), Be.Boton(), Be.Separador()

local B = AlfaBase

B.Fabrica("ui", { gameMenuButton = true })

local type, ipairs, pcall = type, ipairs, pcall

local Be = {}
B.BotonEsc = Be

local SECCION = 20 -- el espacio con que el menú abre una sección
local BAJO_EUI = 4 -- bajo el último botón de EllesmereUI

local boton, separador, vecino -- vecino: el botón del menú que sigue el nuestro
local plano -- { marco, fondo, orillas, brillo }: el fondo plano para un menú con piel

local function quiere() return B.Ajuste("ui.gameMenuButton") and not B.MandoActivo() end

-- 1.5.0 (la mancha del juego): el menú Esc lo cierra el juego, nunca Alfa. Antes
-- era HideUIPanel(GameMenuFrame) desde Alfa: el administrador de ventanas del juego
-- quedaba con la mancha de Alfa (y en combate, bloqueado). Ahora, con el ratón
-- encima, el botón seguro del Kit (K.Seguro) cubre al nuestro y el clic es del botón
-- «Volver al juego» del propio menú (su OnClick corre como si lo hubieras tocado tú);
-- luego sigue lo nuestro (alfaTrasClic). Sin él (en combate, con teclado), el menú
-- se queda abierto: Esc lo cierra.
local function cerrarDelJuego()
	local m = rawget(_G, "GameMenuFrame")
	if not (m and m:IsShown()) or B.MandoActivo() then return nil end
	local c = rawget(m, "closeButton") or rawget(_G, "GameMenuButtonContinue")
	if not (type(c) == "table" and c.Click and c:IsShown()) then return nil end
	return { type = "click", clickbutton = c, derecho = true }
end
Be.CerrarDelJuego = cerrarDelJuego

local function globo(self)
	local Mm = B.Minimapa
	if Mm and Mm.Globo then Mm.Globo(self, nil, true) end
end
local function sinGlobo(self)
	local Nu = rawget(_G, "AlfaNucleo")
	local P = type(Nu) == "table" and Nu.Kit and Nu.Kit.Piezas
	if P and P.OcultarGlobo then P.OcultarGlobo(self)
	elseif GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end

function Be.Abrir()
	local V = B.Ventana -- 1.7.9 (39): por dónde abres Alfa (N.Uso)
	if V and V.Puerta then V.Puerta("esc") end
	B.Ocultar(false)
	B.Emitir("SHOW_OPTIONS", nil, true)
end

function Be.Menu(b)
	local V = B.Ventana
	if not (V and V.MenuAlfa) then return Be.Abrir() end
	sinGlobo(b)
	return V.MenuAlfa(b, { point = "TOPLEFT", relPoint = "TOPRIGHT", x = 6, y = 0 })
end

local function crear(menu, plantilla)
	if boton then return boton end
	-- Creado bajo UIParent y luego puesto en el menú: nada del menú se toca al crearlo.
	local b = CreateFrame("Button", "AlfaGameMenuButton", UIParent, plantilla)
	b:SetParent(menu)
	b:SetSize(144, 21)
	b:SetText("Alfa")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, cual)
		if SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION then B.Sonido(SOUNDKIT.IG_MAINMENU_OPTION) end
		if cual == "RightButton" then Be.Menu(self) else Be.Abrir() end
	end)
	b:HookScript("OnEnter", globo)
	b:HookScript("OnLeave", sinGlobo)
	-- 1.5.0: con el ratón encima, el clic lo hace el botón «Volver al juego» del menú
	-- (el juego cierra su menú) y después lo nuestro: el clic derecho, el menú de Alfa
	-- en el centro (donde estaba el Esc, que ya se cerró).
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and Nu.Kit
	if K and K.Seguro then
		K.Seguro(b, cerrarDelJuego)
		b.alfaTrasClic = function(_, cual)
			if cual == "RightButton" then
				local V = B.Ventana
				if V and V.MenuAlfa then return V.MenuAlfa(UIParent, { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }) end
			end
			return Be.Abrir()
		end
	end
	b:Hide()
	boton = b
	return b
end

-- El botón del menú que seguimos (Tienda; si no, Opciones), su layoutIndex y
-- el siguiente índice que ya usa el menú (o uno más).
local function tras(menu)
	local pool = menu.buttonPool
	if not (pool and pool.EnumerateActive) then return nil end
	local tienda, opciones, usados = nil, nil, {}
	for b in pool:EnumerateActive() do
		local t = b.GetText and b:GetText()
		if t ~= nil and t == rawget(_G, "BLIZZARD_STORE") then tienda = b end
		if t ~= nil and t == rawget(_G, "GAMEMENU_OPTIONS") then opciones = b end
		if type(b.layoutIndex) == "number" then usados[#usados + 1] = b.layoutIndex end
	end
	local ref = tienda or opciones
	if not (ref and type(ref.layoutIndex) == "number") then return nil end
	local desde, hasta = ref.layoutIndex, ref.layoutIndex + 1
	for _, i in ipairs(usados) do
		if i > desde and i < hasta then hasta = i end
	end
	return ref, desde, hasta
end

-- El último botón que EllesmereUI muestra esta vez bajo la tienda, o nil
-- (sus ajustes, solo leídos; en combate no los muestra).
local function ultimoDeEUI()
	local principal, desbloquear = rawget(_G, "EllesmereUI_GameMenuButton"), rawget(_G, "EllesmereUI_UnlockMenuButton")
	if not principal or (InCombatLockdown and InCombatLockdown()) then return nil end
	local db = rawget(_G, "EllesmereUIDB")
	local conDb = type(db) == "table"
	if desbloquear and conDb and db.hideUnlockMenuButton == false then return desbloquear end
	if not (conDb and db.hideGameMenuButton) then return principal end
	return nil
end

-- Un botón del menú con piel: tiene sus tres partes y las tres escondidas.
local function conPiel(r)
	local partes = 0
	for _, k in ipairs({ "Left", "Middle", "Right" }) do
		local t = r[k]
		if type(t) == "table" and t.GetAlpha then
			if (t:GetAlpha() or 1) > 0 then return false end
			partes = partes + 1
		end
	end
	return partes > 0
end

local function texturasDe(f)
	local lista = {}
	for _, r in ipairs({ f:GetRegions() }) do
		if r.IsObjectType and r:IsObjectType("Texture") then lista[#lista + 1] = r end
	end
	return lista
end

-- El fondo plano: 2 px adentro del botón (como el del vecino con piel), una
-- orilla de 1 px y un brillo suave al pasar el ratón.
local function fondoPlano(b)
	if plano then return plano end
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetParent(b)
	f:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	f:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	f:SetFrameLevel(b:GetFrameLevel())
	local fondo = f:CreateTexture(nil, "BACKGROUND", nil, -6)
	fondo:SetAllPoints(f)
	local orillas = {}
	local LADOS = {
		{ "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
		{ "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false },
	}
	for i, l in ipairs(LADOS) do
		local e = f:CreateTexture(nil, "OVERLAY", nil, 7)
		e:SetPoint(l[1], f, l[1], 0, 0)
		e:SetPoint(l[2], f, l[2], 0, 0)
		if l[3] then e:SetHeight(1) else e:SetWidth(1) end
		orillas[i] = e
	end
	local brillo = b:CreateTexture(nil, "HIGHLIGHT")
	brillo:SetAllPoints(f)
	brillo:SetColorTexture(1, 1, 1, 0.1)
	plano = { marco = f, fondo = fondo, orillas = orillas, brillo = brillo }
	return plano
end

-- El nuestro toma lo que se ve del botón del menú `r` (solo leyendo).
function Be.Espejo(b, r)
	b, r = b or boton, r or vecino
	if not (b and r) then return end
	local piel = conPiel(r)
	local suyas, i = texturasDe(r), 0
	for _, t in ipairs(texturasDe(b)) do
		if not (plano and t == plano.brillo) then
			i = i + 1
			local otra = suyas[i]
			t:SetAlpha((piel and otra) and (otra:GetAlpha() or 1) or 1)
		end
	end
	local mio, suyo = b:GetFontString(), r.GetFontString and r:GetFontString()
	if mio and suyo then
		local archivo, tam, banderas = suyo:GetFont()
		if archivo then mio:SetFont(archivo, tam, banderas or "") end
		local cr, cg, cb, ca = suyo:GetTextColor()
		if cr then mio:SetTextColor(cr, cg, cb, ca or 1) end
	end
	if not piel then
		if plano then plano.marco:Hide() plano.brillo:Hide() end
		return
	end
	local p = fondoPlano(b)
	local db, eui = rawget(_G, "EllesmereUIDB"), rawget(_G, "EllesmereUI")
	local c = type(db) == "table" and type(db.popupMenuButtonBackgroundColor) == "table" and db.popupMenuButtonBackgroundColor or nil
	p.fondo:SetColorTexture(c and c.r or 0.1, c and c.g or 0.1, c and c.b or 0.1, c and c.a or 0.8)
	local suBorde = type(eui) == "table" and type(eui._applyBlizzardConfiguredBorder) == "function"
		and pcall(eui._applyBlizzardConfiguredBorder, p.marco, "popupMenuButton", 1)
	for _, e in ipairs(p.orillas) do
		if suBorde then e:Hide() else e:SetColorTexture(1, 1, 1, 0.08) e:Show() end
	end
	p.marco:Show()
	p.brillo:Show()
end

local function esconder()
	if boton then boton:Hide() end
	if separador then separador:Hide() end
end

-- Tras InitButtons del menú (antes de que lo apile): el nuestro en su lugar.
local function alArmarMenu(menu)
	if not quiere() then return esconder() end
	local ref, desde, hasta = tras(menu)
	if not ref then return esconder() end
	local b = crear(menu, type(menu.buttonTemplate) == "string" and menu.buttonTemplate or "MainMenuFrameButtonTemplate")
	vecino = ref
	local w, h = ref:GetWidth(), ref:GetHeight()
	if w and w > 0 and h and h > 0 then b:SetSize(w, h) end
	local entre = desde + (hasta - desde) / 2
	local eui = ultimoDeEUI()
	b:ClearAllPoints()
	if eui then
		if not separador then
			separador = CreateFrame("Frame", nil, UIParent)
			separador:SetParent(menu)
		end
		separador:SetSize(1, b:GetHeight() + BAJO_EUI)
		separador.layoutIndex, separador.topPadding = entre, nil
		separador:Show()
		b.layoutIndex, b.topPadding = nil, nil
		b:SetPoint("TOP", eui, "BOTTOM", 0, -BAJO_EUI)
	else
		if separador then separador:Hide() end
		b.layoutIndex, b.topPadding = entre, SECCION
	end
	Be.Espejo(b, ref)
	b:Show()
end

-- El menú viejo (botones fijos, sin InitButtons): bajo su orilla.
function Be.Refrescar()
	local menu = rawget(_G, "GameMenuFrame")
	if not menu or Be.conInit then return end
	if not quiere() then
		if boton then boton:Hide() end
		return
	end
	crear(menu, "UIPanelButtonTemplate")
	local cont = rawget(_G, "GameMenuButtonContinue")
	local w, h = cont and cont:GetWidth() or 0, cont and cont:GetHeight() or 0
	boton:SetSize(w > 0 and w or 144, h > 0 and h or 21)
	boton:ClearAllPoints()
	boton:SetPoint("TOP", menu, "BOTTOM", 0, -4)
	boton:Show()
end

function Be.Boton() return boton end
function Be.Separador() return separador end

local function engancharMenu()
	local menu = rawget(_G, "GameMenuFrame")
	if not menu or Be.enganchado then return end
	Be.enganchado = true
	if type(rawget(menu, "InitButtons")) == "function" then
		Be.conInit = true
		hooksecurefunc(menu, "InitButtons", alArmarMenu)
		menu:HookScript("OnShow", function() if boton and boton:IsShown() then Be.Espejo() end end)
	else
		menu:HookScript("OnShow", Be.Refrescar)
	end
end

-- Apagado con el menú abierto: se va ya (el menú cierra el hueco la próxima
-- vez); prendido, sale la próxima vez que se abre.
B.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta ~= "ui.gameMenuButton" and ruta ~= "ui" and ruta ~= "" then return end
	if not Be.conInit then return Be.Refrescar() end
	if not quiere() then esconder() end
end)

B.AlConectar(engancharMenu)
