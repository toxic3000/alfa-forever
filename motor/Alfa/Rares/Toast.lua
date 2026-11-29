-- The rare alert (PolestarRareToast): a small card in Polestar's world with
-- the welcome's chrome, read in three steps. On top, under the gold rim
-- (W.Rim), a compact night band (the band, and in the house style a
-- scrim-to-ground gradient and the haze) carrying what it is: the rare's
-- glyph in a ring in its kind's colour, its name in Title and one line of
-- what it is (level and kind, zone). Under a hairline, how far: the
-- distance in Heading after the dart ("85 yd", "In sight" or "Known spawn
-- 120 yd"), then what to do, on the right: "Target" (a rare, not a
-- treasure: see below), "Show rare" or "Show treasure" (the Rares section at
-- it: its drop, places and history) and "Set waypoint" (primary; Nav to the
-- vignette's live position, else where it was seen, else its nearest known
-- spawn). It slides in from above, drains a hairline while it waits, holds
-- while the cursor is on it, and closes itself after rares.toastSeconds.
-- Drag to move (saved in rares.toastPoint). One alert at a time: a newer one
-- replaces it.
--
-- Target: the card's own buttons cannot target (a protected action), so a
-- secure button (PolestarRareCardTarget, parented to UIParent) lies over the
-- card's Target button and runs QoL.Buttons.RareCardMacro: /targetexact the
-- rare, /ping it for the group, and its mark while "Mark what they target"
-- is on. Its macro is set, and it is anchored to the card, only out of
-- combat, when the card appears: a protected frame anchored to the card
-- would stop the card moving or closing in a fight, so PLAYER_REGEN_DISABLED
-- (before the lockdown starts) lets go of it. In a fight, or when the card
-- appeared in one, the Target button is disabled, its tooltip pointing at
-- the rare button and its key; the fight's end arms it again.
--
-- The founder's alert (alert.kind "founder", Rares.FounderSighting) has the
-- same card: his crest alone (founder-emblem, 40 px, untinted, no ring, where
-- the others have their tinted glyph in the ring), "The Polestar founder is nearby!", his name and the
-- zone, and in the row a nudge to wave; its Target button targets him and
-- waves (QoL.Buttons.FounderMacro, as the rare button does).
--
--   Rares.Toast.Show(alert)   alert as Rares.AlertOf builds it
--   Rares.Toast.Hide()
--   Rares.Toast.Facts(alert)  "Level 11 Rare  ·  Elwynn Forest"
--   Rares.Toast.Distance(alert) "85 yd" | "In sight" | "Known spawn 120 yd" | the founder's nudge | nil
--   Rares.Toast.TargetMacro(alert) the Target button's macro, nil: no button
--   Rares.Toast.frame         the frame, once shown
--   Rares.Toast.secure        PolestarRareCardTarget, once shown

local ADDON, ns = ...
local Rares, Theme, W = ns.Rares, ns.Theme, ns.Widgets
-- 1.4.8: el Kit de Alfa (carga después del motor; la tarjeta se arma al
-- primer raro, ya con el Kit): colores, letra, texturas y animaciones.
local K = setmetatable({}, { __index = function(_, k)
	local Nu = rawget(_G, "AlfaNucleo")
	local Kit = type(Nu) == "table" and rawget(Nu, "Kit")
	return type(Kit) == "table" and Kit[k] or nil
end })
local L = ns.L

local floor, max, min, ceil, format, concat = math.floor, math.max, math.min, math.ceil, string.format, table.concat

local T = {}
Rares.Toast = T

-- WIDTH at least; wider, up to MAX_W, when a longer name, facts line or the
-- distance and buttons need it (a translation, a long zone name).
local WIDTH, MAX_W, BAND_H, ROW_H = 380, 520, 68, 48
local KICK = 7 -- the name and facts move down this much under the kicker line
local WOLF, BADGE = 40, 18
local PAD = 16
local RING = 32
local GLYPH, FOUNDER_CREST = 16, 40
local TEXT_X = PAD + RING + 12
local DOT = "  \194\183  "
local DEFAULT = { "TOP", 0, -132 }

local f, current

local function house()
	return not K.Clasico()
end

-- Su lugar (f.psAnchor: punto, marco, punto, x, y): la entrada baja hasta él.
local function anclar(dy)
	local p = f.psAnchor
	f:ClearAllPoints()
	f:SetPoint(p[1], p[2], p[3], p[4], p[5] + (dy or 0))
end

local function place()
	local p = Rares.Get("toastPoint")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = DEFAULT end
	f.psAnchor = { p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0 }
	anclar(0)
end

local function waypoint()
	local a = current
	if not a then return end
	-- A vignette still on the minimap has a fresher place than the alert's.
	local live = a.vignette and Rares.Detect and Rares.Detect.VignetteWhere and Rares.Detect.VignetteWhere(a.vignette)
	local map, x, y, fr = a.map, a.x, a.y, a.f
	if live then map, x, y, fr = live.map, live.x, live.y, nil end
	if not (map and x and y) then return end
	local N = ns.Nav
	if N and N.SetTarget then N.SetTarget(map, x, y, a.name, fr) end
	T.Hide()
end

local function showRare()
	local a = current
	if not a then return end
	Rares.Show(a.kind, a.id)
	T.Hide()
end

local function lockdown()
	return InCombatLockdown and InCombatLockdown() and true or false
end

-- The Target button's macro for alert a: the founder's wave
-- (Buttons.FounderMacro), else a rare's (not a treasure, nor the options'
-- placeholder sample), by its name; nil without QoL's buttons or for a name
-- that cannot be a macro line.
function T.TargetMacro(a)
	local B = ns.QoL and ns.QoL.Buttons
	if type(a) ~= "table" or a.kind == "treasure" or (a.source == "sample" and not a.id) then return nil end
	if a.kind == "founder" then return B and B.FounderMacro and B.FounderMacro(a.name) or nil end
	if not (B and B.RareCardMacro) then return nil end
	return B.RareCardMacro(a.name)
end

-- Let go of the secure button: hidden and anchored nowhere. Out of combat
-- only (PLAYER_REGEN_DISABLED runs before the lockdown).
local function disarm()
	local s = T.secure
	if not s or lockdown() then return end
	s:Hide()
	s:ClearAllPoints()
end

-- The card's Target button: shown for an alert with a macro; enabled once
-- the secure button over it has that macro, else disabled, with a tooltip
-- naming the rare button and its key.
local function paintTarget(shown, armed)
	local b = f.Target
	b:SetShown(shown)
	b:SetEnabled(armed)
	b:SetAlpha(armed and 1 or 0.5)
	if armed or not shown then
		b.psTip, b.psTipLines = nil, nil
		return
	end
	local B = ns.QoL and ns.QoL.Buttons
	local key = GetBindingKey and GetBindingKey("CLICK AlfaRareButton:LeftButton")
	key = key and (B and B.KeyText and B.KeyText(key) or key)
	local r, g, bl = K.Color("textDim")
	b.psTip = b.Label:GetText()
	b.psTipLines = { { key and format(L["The card can't target during a fight. Use the rare button or its key (%s)."], key)
		or L["The card can't target during a fight. Use the rare button."], r, g, bl } }
end

-- Give the secure button the current alert's macro and lay it over the
-- card's Target button, out of combat; in combat the button shows disabled.
local function arm()
	local text = current and T.TargetMacro(current)
	if not text then
		disarm()
		paintTarget(false, false)
		return
	end
	if lockdown() then
		paintTarget(true, false)
		return
	end
	local s = T.secure
	s:SetAttribute("useOnKeyDown", false)
	s:SetAttribute("type", "macro")
	s:SetAttribute("macrotext", text)
	s:ClearAllPoints()
	s:SetAllPoints(f.Target)
	s:SetFrameStrata(f:GetFrameStrata())
	s:SetFrameLevel(f.Target:GetFrameLevel() + 2)
	s:Show()
	paintTarget(true, true)
end

local function buildSecure()
	local s = CreateFrame("Button", "AlfaRareCardTarget", UIParent, "SecureActionButtonTemplate")
	-- The client hands an addon's secure button its clicks without saying
	-- they are the mouse's (SecureTemplates.xml), so SecureActionButton_OnClick
	-- acts on the press when useOnKeyDown (nil: the ActionButtonUseKeyDown
	-- CVar, on by default) says so, else on the release. Registered for
	-- the release only, a press-acting button did nothing (0.3.6: Target on
	-- the card never targeted). Both are registered, and arm() sets
	-- useOnKeyDown false: one action, on the release, whatever the CVar.
	s:RegisterForClicks("AnyUp", "AnyDown")
	-- The card's button draws it: hover reaches it from here.
	s:SetScript("OnEnter", function()
		f.Target:LockHighlight()
		local h = f.Target:GetScript("OnEnter")
		if h then h(f.Target) end
	end)
	s:SetScript("OnLeave", function()
		f.Target:UnlockHighlight()
		local h = f.Target:GetScript("OnLeave")
		if h then h(f.Target) end
	end)
	T.secure = s
	-- Made in a fight (a /reload): shown but anchored nowhere until it ends.
	if not lockdown() then s:Hide() end
end

-- What it is: "Level 11 Rare  ·  Elwynn Forest".
function T.Facts(a)
	if a.kind == "founder" then
		return a.zone and (a.name .. DOT .. a.zone) or a.name
	end
	local parts = {}
	local lv = Rares.LevelText(a.level, a.levelMax)
	local kind = Rares.KindText(a.kind, a.elite)
	parts[1] = lv and (format(L["Level %s"], lv) .. " " .. kind) or kind
	if a.zone then parts[#parts + 1] = a.zone end
	return concat(parts, DOT)
end

-- How far: its distance, in sight, or (not its own position: the waypoint
-- is a spawn) the known spawn's; nil when unknown.
local function capital(s)
	return (s:gsub("^%l", string.upper))
end

function T.Distance(a)
	if a.kind == "founder" then
		if a.enemy then return L["Other faction: wave from a safe distance"] end
		return a.button and L["Say hi with the rare button"] or L["Go say hi"]
	end
	if a.yards then return Rares.YardsText(a.yards) end
	if a.inSight then return capital(L["in sight"]) end
	if a.spawnYards then return capital(format(L["known spawn %s"], Rares.YardsText(a.spawnYards))) end
	return nil
end

-- A texture's vertical gradient, top colour then bottom colour.
local function vgrad(t, r1, g1, b1, a1, r2, g2, b2, a2)
	if t.SetGradient and CreateColor then
		t:SetVertexColor(1, 1, 1, 1)
		t:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a2), CreateColor(r1, g1, b1, a1))
	else
		t:SetVertexColor(r2, g2, b2, (a1 + a2) / 2)
	end
end

local function build()
	f = CreateFrame("Frame", "AlfaRareToast", AlfaBase.Capa)
	f:SetSize(WIDTH, BAND_H + ROW_H)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	-- A toast: the game's looks give it the guide window's light frame.
	f.psLight = true
	Theme.Skin(f, "window")

	-- The night band: what it is.
	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
	head:SetHeight(BAND_H)
	f.Head = head
	f.Night = head:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.Night:SetTexture(K.Medio("white"))
	f.Night:SetAllPoints(head)
	K.Pintar(f.Night, function(t)
		t:SetShown(house())
		local tr, tg, tb = K.Color("scrim")
		local br, bg, bb = K.Color("bg")
		vgrad(t, tr, tg, tb, 1, br, bg, bb, 1)
	end)
	if W.Haze then f.Haze = W.Haze(head, { height = BAND_H, sub = -6 }) end
	f.Band = Theme.Band(head, "BACKGROUND", -5)
	f.Band:SetAllPoints(head)
	f.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, BAND_H))
	f.BandRule = W.Divider(f)
	f.BandRule:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -(BAND_H + 1))
	f.BandRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -(BAND_H + 1))

	-- The glyph in a ring, in its kind's colour (Theme "rare", "object").
	-- La Jauría (1.2.4): Lya, alert, is the one who sniffed it out; what it
	-- is (a rare's mark, a chest) rides on a small disc at her lower right.
	-- The ring stays as the hidden anchor, so the text doesn't move.
	f.Ring = K.TexturaAspecto(head, "ARTWORK", "qol-ring", "rare")
	f.Ring:SetSize(RING, RING)
	f.Ring:SetPoint("LEFT", head, "LEFT", PAD - 1, 0)
	f.Ring:SetAlpha(0)
	f.Glyph = K.TexturaAspecto(head, "OVERLAY", "lobo-atento")
	f.Glyph:SetSize(WOLF, WOLF)
	f.Glyph:SetPoint("CENTER", f.Ring, "CENTER", 0, 0)
	f.BadgeBack = K.TexturaAspecto(head, "OVERLAY", "circle", "bg", 1)
	f.BadgeBack:SetSize(BADGE + 4, BADGE + 4)
	f.BadgeBack:SetPoint("CENTER", f.Ring, "BOTTOMRIGHT", -2, 3)
	f.Badge = K.TexturaAspecto(head, "OVERLAY", "qol-target", "rare", 2)
	f.Badge:SetSize(BADGE - 6, BADGE - 6)
	f.Badge:SetPoint("CENTER", f.BadgeBack, "CENTER", 0, 0)

	f.Name = K.TextoAspecto(head, "title", "title") -- the transport banner's title colour too (gold in the game's looks)
	f.Name:SetPoint("BOTTOMLEFT", f.Ring, "RIGHT", 12, 1 - KICK)
	f.Name:SetPoint("RIGHT", head, "RIGHT", -40, 0)
	f.Name:SetJustifyH("LEFT")
	f.Name:SetWordWrap(false)
	f.Facts = K.TextoAspecto(head, "small", "textDim")
	f.Facts:SetPoint("TOPLEFT", f.Ring, "RIGHT", 12, -3 - KICK)
	f.Facts:SetPoint("RIGHT", head, "RIGHT", -PAD, 0)
	f.Facts:SetJustifyH("LEFT")
	f.Facts:SetWordWrap(false)
	-- Who found it, over the name: "Lya sniffed out a rare".
	f.Kicker = K.TextoAspecto(head, "caption", "accent")
	f.Kicker:SetPoint("BOTTOMLEFT", f.Name, "TOPLEFT", 0, 2)
	f.Kicker:SetPoint("RIGHT", head, "RIGHT", -40, 0)
	f.Kicker:SetJustifyH("LEFT")
	for _, fs in ipairs({ f.Kicker, f.Name, f.Facts }) do
		K.Pintar(fs, function(t)
			local r, g, b = K.Color("shade")
			t:SetShadowOffset(0, -1)
			t:SetShadowColor(r, g, b, 0.85)
		end)
	end

	f.Close = W.IconButton(head, "close", 22, ns.T("Dejarlo ir"), function() T.Hide() end, 12)
	f.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -8, -8)

	-- The row: how far, then what to do (the primary action rightmost).
	local rowY = BAND_H + 1 + ROW_H / 2
	f.Dart = K.TexturaAspecto(f, "ARTWORK", "ic-huella", "rare")
	f.Dart:SetSize(14, 14)
	f.Dart:SetPoint("LEFT", f, "TOPLEFT", PAD, -rowY)
	f.Distance = K.TextoAspecto(f, "heading", "text")
	f.Distance:SetPoint("LEFT", f.Dart, "RIGHT", 8, 0)
	f.Distance:SetWordWrap(false)

	f.Waypoint = W.Button(f, ns.T("Ir de caza"), waypoint, { primary = true, height = 28, icon = "ic-huella" })
	f.Waypoint:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, -rowY)
	f.Open = W.Button(f, ns.T("Su ficha"), showRare, { height = 28, icon = "search" })
	-- Drawn here; the secure button over it does the click (see arm).
	-- The plain button only gets a click the secure one missed (not laid
	-- over it yet): lay it over now, and say so.
	f.Target = W.Button(f, ns.T("Seleccionarlo"), function()
		if lockdown() then return end
		arm()
		AlfaBase.Escribir(ns.T("Toca «Seleccionarlo» otra vez, o usa el botón de raros."))
	end, { height = 28, icon = "qol-target" })
	buildSecure()

	f.Timer = W.ProgressLine(f, 2)
	f.Timer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Timer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	-- A paw print walks along the line as it drains.
	f.Paw = K.TexturaAspecto(f, "OVERLAY", "ic-huella", "accent")
	f.Paw:SetSize(10, 10)
	f.Paw:SetPoint("BOTTOM", f, "BOTTOMLEFT", 6, 4)

	f:SetScript("OnDragStart", function(self) self:StartMoving() end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint(1)
		if point then AlfaBase.PonerAjuste("rares.toastPoint", { point, floor(x + 0.5), floor(y + 0.5) }) end
	end)
	f:SetScript("OnUpdate", AlfaBase.Protegido(function(self, elapsed)
		if self:IsMouseOver() then return end
		self.psLeft = (self.psLeft or 0) - elapsed
		local total = self.psTotal or 1
		local frac = max(0, self.psLeft) / total
		-- 1.4.7 (O24): la línea y la huella solo se mueven cuando cambia el
		-- píxel (o el ancho de la tarjeta), no en cada cuadro.
		local ancho = self:GetWidth()
		local pixel = floor(frac * (ancho - 2) + 0.5)
		if pixel ~= self.psPixel or ancho ~= self.psAncho then
			self.psPixel, self.psAncho = pixel, ancho
			W.SetProgress(self.Timer, frac, ancho - 2)
			self.Paw:SetPoint("BOTTOM", self, "BOTTOMLEFT", 6 + (ancho - 12) * frac, 4)
		end
		if self.psLeft <= 0 then T.Hide() end
	end))
	-- The rim's light kept inside the band.
	if W.Rim then W.Rim(f, { height = BAND_H }) end
	f:Hide()
	T.frame = f
end

-- Alfa 1.2.7: the animated announcement (AlfaNucleo.Kit.Anuncio) in place
-- of the card, unless turned off (bienvenida.anuncios). A click hunts it
-- (the waypoint); targeting stays on the rare button and its key.
-- Alfa 1.3.7: a rare jumps in with a bounce, a treasure's glow turns, the
-- founder comes with the pack's paw prints; the sighting's sound plays when
-- the announcement really shows (Rares.PlaySound waits for it, below). In a
-- fight or a dungeon: a small icon now, and the big one after the fight if
-- the rare is still around (Rares.Nearby). A stale one is never shown late.
local sonar = Rares.PlaySound
local sonidoPendiente = false
if type(sonar) == "function" then
	Rares.PlaySound = function() sonidoPendiente = true end
end
local function sonido()
	if type(sonar) == "function" then pcall(sonar) end
end

local function sigueCerca(a)
	local desde = GetTime()
	return function()
		-- Recién visto cuenta como cerca (la lista se llena un poco después).
		if GetTime() - desde < 5 or not (Rares.Nearby and a.name) then return true end
		local ok, lista = pcall(Rares.Nearby)
		if not ok or type(lista) ~= "table" then return true end
		for _, n in ipairs(lista) do if n == a.name then return true end end
		return false
	end
end

local function enInstancia()
	local C = AlfaBase.Cliente
	return C and C.EnInstancia and C.EnInstancia() and true or false
end

local function anuncio(a, conSonido)
	local N = rawget(_G, "AlfaNucleo")
	local K = N and N.Kit
	if not (K and K.Anuncio) then return false end
	local estilo = a.kind == "founder" and "manada" or a.kind == "treasure" and "tesoro" or "raro"
	-- 1.3.7: este tipo apagado o No molestar: nada (ni tarjeta ni sonido);
	-- solo con los anuncios grandes apagados sale la tarjeta de antes.
	local get = AlfaBase.Ajuste
	if get and get("bienvenida.anuncios") == false then return false end
	if get and get("anuncios." .. estilo) == false then return "nada" end
	if N.EnCalma and N.EnCalma() then return "nada" end
	if K.AnuncioPrendido then
		if not K.AnuncioPrendido(estilo) then return false end
	elseif N.Get and N.Get("bienvenida", "anuncios") == false then
		return false
	end
	local snd = conSonido and sonido or false
	-- 1.3.2 (Toxic): el fundador también sale con el anuncio de Alfa, y corto.
	if a.kind == "founder" then
		current = a
		return K.Anuncio({ sobre = ns.T("El alfa de La Jauría anda cerca"), titulo = a.name or "", estilo = estilo,
			clave = "raro", texto = T.Distance(a) or "", lobo = "aullando", segundos = 8, sonido = snd, caduca = GetTime() + 60 })
	end
	local dist = T.Distance(a)
	local texto = T.Facts(a)
	-- 1.4.0 (77): la zona donde ya estás no se repite en el anuncio.
	local aqui = GetRealZoneText and GetRealZoneText()
	if a.zone and type(aqui) == "string" and not (issecretvalue and issecretvalue(aqui)) and aqui == a.zone then
		texto = texto:gsub(DOT:gsub("%p", "%%%0") .. a.zone:gsub("%p", "%%%0") .. "$", "")
	end
	texto = texto .. (dist and (DOT .. dist) or "")
	local puede = a.map ~= nil and a.x ~= nil
	local o = { sobre = a.kind == "treasure" and ns.T("Lya encontró un tesoro") or ns.T("Lya olfateó un raro"),
		titulo = a.name or "", texto = texto, lobo = "atento", segundos = 7, estilo = estilo, clave = "raro",
		caduca = GetTime() + 60, vigente = sigueCerca(a), sonido = snd,
		alClic = puede and function() current = a waypoint() end or nil, pista = puede and ns.T("Clic: ir de caza") or nil }
	-- 1.3.7: en plena pelea o en una mazmorra, un ícono chico ya; el grande
	-- después (al terminar la pelea), si el raro sigue ahí.
	if lockdown() or enInstancia() then
		if K.AnuncioChico then
			K.AnuncioChico({ titulo = a.name or "", lobo = "atento", color = estilo == "tesoro" and "oro" or "raro", segundos = 6 })
		end
		if snd then sonido() end
		o.sonido = false
		if enInstancia() then current = a return true end
	end
	current = a
	return K.Anuncio(o)
end

function T.Show(a)
	if type(a) ~= "table" then return end
	local conSonido = sonidoPendiente
	sonidoPendiente = false
	if anuncio(a, conSonido) then return end
	if conSonido then sonido() end
	if not f then build() end
	current = a
	local founder = a.kind == "founder"
	-- The founder: his crest alone, untinted, a little over the ring's size
	-- (the ring stays the hidden anchor, so the text doesn't move).
	if founder then
		f.Glyph:SetTexture(K.Medio("founder-emblem"))
		f.Glyph:SetSize(FOUNDER_CREST, FOUNDER_CREST)
		K.Colorear(f.Glyph, nil)
		f.Glyph:SetVertexColor(1, 1, 1, 1)
	else
		f.Glyph:SetTexture(K.Medio("lobo-atento"))
		f.Glyph:SetSize(WOLF, WOLF)
		K.Colorear(f.Glyph, nil)
		f.Glyph:SetVertexColor(1, 1, 1, 1)
		f.Badge:SetTexture(K.Medio(a.kind == "treasure" and "icon-treasure" or "qol-target"))
		K.Colorear(f.Badge, Rares.ColorName(a.kind))
	end
	f.Badge:SetShown(not founder)
	f.BadgeBack:SetShown(not founder)
	f.Kicker:SetText(founder and ns.T("El alfa de La Jauría anda cerca") or a.kind == "treasure" and ns.T("Lya encontró un tesoro")
		or ns.T("Lya olfateó un raro"))
	f.Name:SetText(founder and L["The Alfa founder is nearby!"] or a.name or "")
	f.Facts:SetText(T.Facts(a))
	local dist = T.Distance(a)
	f.Distance:SetText(dist or "")
	f.Distance:SetShown(dist ~= nil)
	f.Dart:SetShown(dist ~= nil)
	f.Waypoint:SetShown(a.map ~= nil and a.x ~= nil)
	-- The button names what it opens; its width follows the label.
	W.SetButtonText(f.Open, ns.T("Su ficha"))
	W.SetButtonText(f.Waypoint, a.kind == "treasure" and ns.T("Ir por él") or ns.T("Ir de caza"))
	f.Open:SetShown(a.id ~= nil)
	f.Target:SetShown(T.TargetMacro(a) ~= nil)
	W.SetButtonText(f.Target, founder and L["Wave"] or ns.T("Seleccionarlo"))
	-- The shown buttons right to left, the primary rightmost, 8px apart.
	local buttons, last = 0, nil
	for _, b in ipairs({ f.Waypoint, f.Open, f.Target }) do
		if b:IsShown() then
			b:ClearAllPoints()
			if last then
				b:SetPoint("RIGHT", last, "LEFT", -8, 0)
				buttons = buttons + 8
			else
				b:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, -(BAND_H + 1 + ROW_H / 2))
			end
			buttons = buttons + b:GetWidth()
			last = b
		end
	end
	local distW = dist and (14 + 8 + (K.AnchoTexto(f.Distance)) + 16) or 0
	local need = max(WIDTH,
		TEXT_X + (K.AnchoTexto(f.Name)) + 40,
		TEXT_X + (K.AnchoTexto(f.Kicker)) + 40,
		TEXT_X + (K.AnchoTexto(f.Facts)) + PAD,
		PAD + distW + buttons + PAD)
	local width = min(MAX_W, need)
	f:SetWidth(width)
	if W.LayoutRim then W.LayoutRim(f) end
	f.Distance:SetWidth(max(1, width - PAD * 2 - 22 - buttons - 16))
	f.Band:SetTexCoord(Theme.BandCoords(width - 2, BAND_H))
	local secs = tonumber(Rares.Get("toastSeconds")) or 20
	f.psTotal, f.psLeft = secs, secs
	f.psPixel, f.psAncho = nil, nil
	W.SetProgress(f.Timer, 1, width - 2)
	local wasShown = f:IsShown()
	place()
	f:Show()
	arm()
	if not wasShown then
		-- One authored moment: it settles in from above while it fades up.
		f.alfaAlValor = function(_, dy) anclar(dy) end
		K.Animar(f, "alpha", 0, 1, K.ANIM.lento, "out")
		K.Animar(f, "valor", 18, 0, K.ANIM.lento * 1.5, "out")
	end
end

function T.Hide()
	current = nil
	disarm()
	if f then f:Hide() end
end

-- A fight starts: before the lockdown, let go of the secure button so the
-- card may still move and close; the Target button shows disabled. The
-- fight's end arms it again for the card still showing.
AlfaBase.Evento("PLAYER_REGEN_DISABLED", function()
	if not (f and current) then return end
	disarm()
	paintTarget(T.TargetMacro(current) ~= nil, false)
end)

AlfaBase.Evento("PLAYER_REGEN_ENABLED", function()
	if f and current and f:IsShown() then arm() else disarm() end
end)

function T.Current() return current end

-- Not while Polestar is hidden (Rares.lua sends none then either): a
-- sighting is news, not something to show after.
AlfaBase.Escuchar("RARE_SPOTTED", function(a)
	if not AlfaBase.Oculto() then T.Show(a) end
end)

-- Hiding Polestar ends the alert (and lets go of the secure button, out of
-- combat; in a fight it was let go of as it began).
AlfaBase.Escuchar("ALFA_HIDDEN", function(hidden)
	if hidden and f and f:IsShown() then T.Hide() end
end)
