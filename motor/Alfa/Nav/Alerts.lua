-- Transport alerts: a heads-up before your boat, zeppelin or tram comes in,
-- for anyone waiting away from the keyboard.
--
-- Adapted from Shortest Path Forever by Cillian Berragan (GPL-3.0-or-later,
-- used with permission), UI/Alert.lua: the two moments (waiting at the dock,
-- AT_DOCK seconds before a timed arrival; riding, ON_BOARD seconds before the
-- next dock), the once-per-visit rule, no alerts for lifts or in combat, and
-- the sound each transport makes in the game itself, on the Master channel so
-- it is heard with the game in the background. Polestar shows its own banner
-- in place of the raid-warning text.
-- Portions Copyright (C) 2026 Cillian Berragan (Shortest Path Forever, GPL-3.0-or-later); adapted for Polestar, 2026-10-15.
--
-- Timings come from ns.Transit (Nav/Transit.lua):
--   ns.Transit.Now()                                  server seconds
--   ns.Transit.NextArrival(kind, id, now, side)       -> arriveIn, departIn, timed
--   ns.Transit.Riding(now)                            -> { kind, route, dock, arriveIn } | nil
-- Waiting means the route's current leg is a ride (leg.transport, leg.side)
-- and you stand within RADIUS yards of its dock (leg.from).
--
-- Each part has its own switch: nav.alerts (all), nav.alertBanner,
-- nav.alertSound, nav.alertFlash (the taskbar icon, FlashClientIcon).
-- Checked on Nav's once-a-second tick; nothing runs per frame except the
-- banner's countdown while it is shown.

local ADDON, ns = ...
local B = AlfaBase
local Nav = ns.Nav
local L = ns.L

local type, floor, format, sqrt = type, math.floor, string.format, math.sqrt

local Alerts = {}
Nav.alerts = Alerts

B.Fabrica("nav", { alerts = true, alertBanner = true, alertSound = true, alertFlash = true })

local AT_DOCK = 30    -- seconds before a timed arrival, waiting at the dock
local ON_BOARD = 20   -- seconds before the next dock, riding
local WINDOW = 5      -- an alert is due for this long after its lead time
local RADIUS = 120    -- yards from the dock that count as waiting there
local REPEAT = 120    -- seconds before the same visit may alert again
local LINGER = 6      -- the banner stays this long after the arrival
Alerts.AT_DOCK, Alerts.ON_BOARD, Alerts.RADIUS = AT_DOCK, ON_BOARD, RADIUS

-- Lifts come round every few seconds, so they never alert.
-- In La Jauría's voice (1.2.4): the pack travels together.
local ARRIVES = {
	boat = "El barco a %s ya viene",
	zeppelin = "El zepelín a %s ya viene",
	tram = "El tranvía a %s ya viene",
}
local KICKER = "La manada viaja" -- (ns.T at use: the core's dictionary loads later)
-- Alfa 1.3.8: on board, each its own line (the zone you reach says the rest).
local ABORDO = {
	boat = "¡Tierra a la vista! Llegas en %s",
	zeppelin = "¡Ya se ve la torre! Bajas en %s",
	tram = "Ya casi llegamos: %s",
}
Alerts.ABORDO = ABORDO
-- What the game plays for each (FileDataIDs, sound/doodad/): the bell a ship
-- rings as it docks (boatdockedwarning.ogg), the zeppelin's horn
-- (zeppelinhorn.ogg), the tram pulling in (subwaystop.ogg).
local SOUND = { boat = 566652, zeppelin = 566719, tram = 566056 }
Alerts.SOUND = SOUND

-- [route .. ":" .. dock] = GetTime() of its alert.
local alerted = {}

function Alerts.Due(seconds, lead)
	return type(seconds) == "number" and seconds <= lead and seconds > lead - WINDOW
end

function Alerts.Countdown(seconds)
	seconds = floor((seconds or 0) + 0.5)
	if seconds < 0 then seconds = 0 end
	return format("%d:%02d", floor(seconds / 60), seconds % 60)
end

---------------------------------------------------------------------------
-- The banner: a small window in the rare alert's chrome, centred near the
-- top: the gold rim (W.Rim) over a compact night band (the band, and in the
-- house style a scrim-to-ground gradient and the haze), the transport's glyph
-- in a ring, what is coming in Title and a live countdown in Small textDim,
-- a 2px accent line draining to the arrival. A click dismisses it.
--
-- Alerts.ShowNotice puts one of Polestar's own heads-ups in the same banner
-- (UI/GuideFrame.lua: the window hiding in an instance): the emblem in an
-- accent ring, a title, a fixed line in Small textDim that wraps to three
-- lines (the banner grows with it), the line draining over its time.
---------------------------------------------------------------------------

local WIDTH, HEIGHT, PAD = 336, 68, 16
local RING = 40
local KICK = 7 -- the text block moves up this much for the kicker line
local WOLF, BADGE = 30, 16
local TEXT_WIDTH = WIDTH - PAD - RING - 12 - PAD
local NOTICE_LINES = 3
local DEFAULT_Y = -72
local banner

-- The ring's glyph and colour: a transport's (icon-boat, place), or the
-- emblem in the accent, which wears its own colours.
local function paintRing(f)
	local Theme, W = ns.Theme, ns.Widgets
	local skin = Theme.SkinKey()
	local color = "accent"
	-- A ride: the pack's wolf in the ring, the transport on a small badge.
	f.Glyph:SetTexture(Theme.Media(f.psNotice and "logo" or "lobo-normal"))
	f.Glyph:SetSize(f.psNotice and 20 or WOLF, f.psNotice and 20 or WOLF)
	f.Badge:SetShown(not f.psNotice)
	f.BadgeBack:SetShown(not f.psNotice)
	f.Badge:SetTexture(Theme.Media("icon-boat"))
	if skin == "alfa" then
		f.Ring:SetTexture(Theme.Media("qol-ring"))
		f.Ring:SetSize(RING, RING)
		W.Color(f.Ring, color)
	else
		local size = skin == "halo" and 30 or RING
		f.Ring:SetTexture(Theme.Media("skin-ring"))
		f.Ring:SetSize(size * 60 / 48, size * 60 / 48)
		if skin == "halo" then W.Color(f.Ring, "accent") else W.Uncolor(f.Ring); f.Ring:SetVertexColor(0.78, 0.612, 0.243, 1) end
	end
	-- The emblem and the wolf in their own colours: W.Uncolor only stops the theme following them.
	W.Uncolor(f.Glyph)
	f.Glyph:SetVertexColor(1, 1, 1, 1)
end

-- One line (a countdown) or a notice's wrapping line; the banner grows by
-- the extra lines and the text block stays centred on the ring.
local function layout(f)
	local wrap = f.psNotice and true or false
	f.When:SetWordWrap(wrap)
	f.When:SetMaxLines(wrap and NOTICE_LINES or 1)
	local extra = wrap and math.max(0, f.When:GetStringHeight() - f.When:GetLineHeight()) or 0
	local kick = wrap and 0 or KICK
	f.Kicker:SetShown(not wrap)
	local height = (wrap and HEIGHT - 12 or HEIGHT) + extra
	f:SetHeight(height)
	f.Title:SetPoint("BOTTOMLEFT", f.Ring, "RIGHT", 12, 1 + extra / 2 - kick)
	f.When:SetPoint("TOPLEFT", f.Ring, "RIGHT", 12, -3 + extra / 2 - kick)
	f.Band:SetTexCoord(ns.Theme.BandCoords(WIDTH - 2, height - 2))
end

local function build()
	local Theme, W, Anim = ns.Theme, ns.Widgets, ns.Anim
	local f = CreateFrame("Frame", "AlfaAlert", ns.UIParent)
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetPoint("TOP", UIParent, "TOP", 0, DEFAULT_Y)
	-- A toast: the game's looks give it the guide window's light frame.
	f.psLight = true
	Theme.Skin(f, "window")

	-- The night band under everything the banner says.
	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	head:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Head = head
	f.Night = head:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.Night:SetTexture(Theme.Media("white"))
	f.Night:SetAllPoints(head)
	W.Painter(f.Night, function(t)
		t:SetShown(Theme.SkinKey() == "alfa")
		local tr, tg, tb = Theme.Color("scrim")
		local br, bg, bb = Theme.Color("bg")
		if t.SetGradient and CreateColor then
			t:SetVertexColor(1, 1, 1, 1)
			t:SetGradient("VERTICAL", CreateColor(br, bg, bb, 1), CreateColor(tr, tg, tb, 1))
		else
			t:SetVertexColor(br, bg, bb, 1)
		end
	end)
	if W.Haze then f.Haze = W.Haze(head, { height = HEIGHT, sub = -6 }) end
	f.Band = Theme.Band(head, "BACKGROUND", -5)
	f.Band:SetAllPoints(head)
	f.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, HEIGHT - 2))

	f.Ring = W.Tex(head, "ARTWORK", "qol-ring", "place")
	f.Ring:SetSize(RING, RING)
	f.Ring:SetPoint("LEFT", f, "LEFT", PAD, 0)
	f.Glyph = W.Tex(head, "OVERLAY", "lobo-normal")
	f.Glyph:SetSize(WOLF, WOLF)
	f.Glyph:SetPoint("CENTER", f.Ring, "CENTER", 0, 0)
	-- The transport on a small dark disc at the ring's lower right.
	f.BadgeBack = W.Tex(head, "OVERLAY", "white", "bg", 1)
	f.BadgeBack:SetTexture(Theme.Media("circle"))
	f.BadgeBack:SetSize(BADGE + 4, BADGE + 4)
	f.BadgeBack:SetPoint("CENTER", f.Ring, "BOTTOMRIGHT", -5, 5)
	f.Badge = W.Tex(head, "OVERLAY", "icon-boat", "place", 2)
	f.Badge:SetSize(BADGE - 4, BADGE - 4)
	f.Badge:SetPoint("CENTER", f.BadgeBack, "CENTER", 0, 0)

	-- In the skins (DIRECTION_B_HALO.md §3, DIRECTION_A_BLIZZARD.md §5): Halo's
	-- 30-unit ring in the accent; Hearth's and the game's looks' 32-unit ring
	-- edged #C79C3E, their title in gold.
	W.Painter(f.Ring, function() paintRing(f) end)
	f.Title = W.Text(head, "title", "title")
	f.Title:SetPoint("BOTTOMLEFT", f.Ring, "RIGHT", 12, 1)
	f.Title:SetWidth(TEXT_WIDTH)
	f.Title:SetJustifyH("LEFT")
	f.Title:SetWordWrap(false)
	f.Kicker = W.Text(head, "caption", "accent")
	f.Kicker:SetPoint("BOTTOMLEFT", f.Title, "TOPLEFT", 0, 2)
	f.Kicker:SetWidth(TEXT_WIDTH)
	f.Kicker:SetText(ns.T(KICKER))
	f.When = W.Text(head, "small", "textDim")
	f.When:SetPoint("TOPLEFT", f.Ring, "RIGHT", 12, -3)
	f.When:SetWidth(TEXT_WIDTH)
	f.When:SetJustifyH("LEFT")
	f.When:SetWordWrap(false)
	-- Text on the band: the deeper shade under it, as on the rare alert.
	for _, fs in ipairs({ f.Kicker, f.Title, f.When }) do
		W.Painter(fs, function(t)
			local r, g, b = Theme.Color("shade")
			t:SetShadowOffset(0, -1)
			t:SetShadowColor(r, g, b, 0.85)
		end)
	end

	f.Timer = W.ProgressLine(head, 2)
	f.Timer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Timer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	-- A paw print walks along the line as it drains (La Jauría's trail).
	f.Paw = W.Tex(head, "OVERLAY", "ic-huella", "accent")
	f.Paw:SetSize(10, 10)
	f.Paw:SetPoint("BOTTOM", f, "BOTTOMLEFT", 6, 4)
	-- The rim's light kept inside the banner.
	if W.Rim then W.Rim(f, { height = HEIGHT }) end

	f:SetScript("OnMouseUp", function(self) self:Hide() end)
	f:SetScript("OnUpdate", B.Protegido(function(self)
		local left = self.arriveAt - GetTime()
		if left <= -self.linger then
			self:Hide()
			return
		end
		if self.whenFormat then
			local shown = left > 0 and floor(left + 0.5) or 0
			if shown ~= self.lastShown then
				self.lastShown = shown
				self.When:SetText(left > 0 and format(self.whenFormat, Alerts.Countdown(left)) or ns.T("¡Ya llegó! Vamos, manada"))
			end
		end
		local frac = left > 0 and left / self.total or 0
		-- 1.4.7 (O24): la línea y la huella solo se mueven cuando cambia el
		-- píxel (antes, cada cuadro, aunque se vieran igual).
		local pixel = floor(frac * (WIDTH - 2) + 0.5)
		if pixel ~= self.lastPixel then
			self.lastPixel = pixel
			W.SetProgress(self.Timer, frac, WIDTH - 2)
			self.Paw:SetPoint("BOTTOM", self, "BOTTOMLEFT", 6 + (WIDTH - 12) * frac, 4)
		end
	end))
	f:Hide()
	f.Anim = Anim
	banner = f
	Alerts.banner = f
end

-- Nothing shows while Polestar is hidden, and nothing waits for it to come back.
local function present(notice, seconds)
	if B.Oculto() then return end
	banner.psNotice = notice
	paintRing(banner)
	layout(banner)
	banner.total = seconds > 0 and seconds or 1
	banner.arriveAt = GetTime() + seconds
	banner.lastShown = nil
	banner.lastPixel = nil
	local wasShown = banner:IsShown()
	banner:Show()
	if not wasShown then banner.Anim.To(banner, "alpha", 0, 1, banner.Anim.FAST, "out") end
end

-- title: what is coming; whenFormat: "Arrives in %s" or the like.
-- Alfa 1.2.7: the animated announcement (AlfaNucleo.Kit.Anuncio, like the
-- intro) in place of the card, unless turned off (bienvenida.anuncios).
-- Alfa 1.3.7: each transport its own style (the boat glides and sways, the
-- zeppelin floats down, the tram slides in and brakes), its sound when it
-- really shows (`sound`), gone stale once the ride has come and gone, and
-- with under 10 s left it shows at once, compact.
local ESTILO = { boat = "barco", zeppelin = "zepelin", tram = "tranvia" }
Alerts.ESTILO = ESTILO
local function anuncio(title, whenFormat, seconds, kind, sound)
	local N = rawget(_G, "AlfaNucleo")
	local K = N and N.Kit
	local estilo = ESTILO[kind] or "barco"
	if not (K and K.Anuncio) then return false end
	-- 1.3.7: este tipo apagado o No molestar: nada (ni tarjeta ni sonido);
	-- solo con los anuncios grandes apagados sale la tarjeta de antes.
	local get = B.Ajuste
	if get and get("bienvenida.anuncios") == false then return false end
	if get and get("anuncios." .. estilo) == false then return "nada" end
	if N.EnCalma and N.EnCalma() then return "nada" end
	if K.AnuncioPrendido then
		if not K.AnuncioPrendido(estilo) then return false end
	elseif N.Get and N.Get("bienvenida", "anuncios") == false then
		return false
	end
	local hasta = GetTime() + (seconds or 0)
	local pronto = (seconds or 0) < 10
	return K.Anuncio({ sobre = ns.T(KICKER), titulo = title, estilo = estilo, prioridad = 1, clave = "viaje",
		segundos = math.min(8, math.max(4, seconds or 6)), chico = pronto or nil, ya = pronto or nil,
		caduca = hasta, sonido = sound or false,
		cuenta = { hasta = hasta, formato = whenFormat, final = ns.T("¡Ya llegó! Vamos, manada") } })
end
Alerts.Anuncio = anuncio

-- -> true when it went out as Alfa's announcement (which then plays `sound`).
local function showBanner(title, whenFormat, seconds, kind, sound)
	if anuncio(title, whenFormat, seconds, kind, sound) then return true end
	if not (ns.Theme and ns.Widgets and ns.Anim) then return false end
	if not banner then build() end
	banner.psKind = kind
	banner.Title:SetText(title)
	banner.whenFormat = whenFormat
	banner.linger = LINGER
	banner.When:SetText(format(whenFormat, Alerts.Countdown(seconds)))
	present(false, seconds)
	return false
end
Alerts.ShowBanner = showBanner

-- One of Polestar's own heads-ups: title, a fixed line (wrapping), gone
-- after `seconds` or a click.
function Alerts.ShowNotice(title, line, seconds)
	if not (ns.Theme and ns.Widgets and ns.Anim) then return end
	if not banner then build() end
	banner.Title:SetText(title)
	banner.whenFormat = nil
	banner.linger = 0
	banner.When:SetText(line)
	present(true, seconds)
end

-- Takes a notice down (the window it pointed to is back); a transport's
-- countdown stays.
function Alerts.HideNotice()
	if banner and banner.psNotice and banner:IsShown() then banner:Hide() end
end

-- Hiding Polestar takes the banner down, countdown or notice: news while
-- hidden is not kept for after (Alerts.Check stays quiet until it is back).
B.Escuchar("ALFA_HIDDEN", function(hidden)
	if hidden and banner and banner:IsShown() then banner:Hide() end
end)

---------------------------------------------------------------------------
-- Checking
---------------------------------------------------------------------------

local function alert(key, kind, title, whenFormat, seconds)
	local now = GetTime()
	local last = alerted[key]
	if last and now - last < REPEAT then return false end
	alerted[key] = now
	-- 1.3.7: the sound plays when the announcement really shows.
	local sound = B.Ajuste("nav.alertSound") and function() B.Sonido(SOUND[kind], "Master") end or nil
	local shown = B.Ajuste("nav.alertBanner") and showBanner(title, whenFormat, seconds, kind, sound)
	if sound and not shown then sound() end
	if B.Ajuste("nav.alertFlash") and FlashClientIcon then FlashClientIcon() end
	B.Emitir("NAV_TRANSIT_ALERT", kind, title, seconds)
	return true
end

local function yards(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 then return math.huge end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

-- 1.4.9 (E): la ruta que sigue la flecha (N.Viaje: la de Alfa, o la del motor
-- donde Alfa todavía no tiene respuesta), con sus horarios (V.Horarios).
local V = AlfaViaje
local function rideLeg()
	if not (V and V.Tramos) then return nil end
	local legs, ci = V.Tramos()
	local leg = type(legs) == "table" and ci and legs[ci]
	if leg and ARRIVES[leg.kind] then return leg end
	return nil
end

-- One check; returns true when it alerted. Shortest Path Forever announces
-- its own rides while the target is handed to it (Nav/Handoff.lua).
function Alerts.Check()
	if not B.Ajuste("nav.alerts") or not B.GuiaVisible() or Nav.HandedOff() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	local X = V and V.Horarios and V.Horarios()
	if type(X) ~= "table" then return false end
	local now = X.Now and X.Now() or (GetServerTime and GetServerTime()) or 0

	local ride = X.Riding and X.Riding(now)
	if type(ride) == "table" then
		if ARRIVES[ride.kind] and ride.dock and Alerts.Due(ride.arriveIn, ON_BOARD) then
			-- Alfa 1.3.8: la zona a la que llegas dirá cómo llegaste (Zonas.lua)
			-- y no repite el muelle; aquí, solo cuánto falta.
			local N = rawget(_G, "AlfaNucleo")
			local Z = N and N.Zonas
			if Z and Z.Llegando then pcall(Z.Llegando, ride.kind, ride.dock, ride.arriveIn) end
			return alert(tostring(ride.route) .. ":" .. ride.dock, ride.kind,
				ride.dock, ns.T(ABORDO[ride.kind] or ABORDO.boat), ride.arriveIn)
		end
		return false
	end

	local leg = rideLeg()
	if not (leg and leg.from and X.NextArrival) then return false end
	local Cl = B.Cliente
	local pc, px, py
	if Cl and Cl.PosicionJugador then pc, px, py = Cl.PosicionJugador() end
	local from = leg.from
	if not pc or yards(pc, px, py, from.c, from.wx, from.wy) > RADIUS then return false end
	local id = type(leg.transport) == "table" and leg.transport.id or leg.transport
	if not id then return false end
	local arriveIn, _, timed = X.NextArrival(leg.kind, id, now, leg.side)
	if timed == false or not arriveIn or arriveIn <= 0 or not Alerts.Due(arriveIn, AT_DOCK) then return false end
	local T = V.Seguimiento and V.Seguimiento()
	local to = leg.to and ((T and T.PlaceName and T.PlaceName(leg.to)) or leg.to.name) or ""
	return alert(tostring(id) .. ":" .. tostring(leg.side or from.name or "?"), leg.kind,
		format(ns.T(ARRIVES[leg.kind]), to), ns.T("Prepárate: llega en %s"), arriveIn)
end

-- Nav's once-a-second tick.
function Alerts:Refresh() Alerts.Check() end
Nav.RegisterModule(Alerts)
B.Escuchar("NAV_TRANSIT", function() Alerts.Check() end)

-- A sample, from the options page.
-- Alfa 1.3.7: any of the three (Settings > the announcements' «Probar»).
function Alerts.ShowSample(kind, place)
	kind = ARRIVES[kind] and kind or "boat"
	local sound = B.Ajuste("nav.alertSound") and function() B.Sonido(SOUND[kind], "Master") end or nil
	local shown = showBanner(format(ns.T(ARRIVES[kind]), place or L["Menethil Harbor"]), ns.T("Prepárate: llega en %s"), AT_DOCK, kind, sound)
	if sound and not shown then sound() end
end

---------------------------------------------------------------------------
-- Options: Guide > Arrow & routes > Along the route; the alerts' switch also
-- on Quality of Life > Travel > Along the route (one setting, a fresh control
-- per page: the registry keeps per-control state).
---------------------------------------------------------------------------

if B.Pagina then
	local function off() return not B.Ajuste("nav.alerts") end
	local H = Nav.HandoffOption
	local function alerts()
		return H({ kind = "toggle", key = "nav.alerts", label = L["Transport alerts"],
			search = "boat, ship, zeppelin, tram, transport, departure, arrival, warning",
			help = L["Before your boat, zeppelin or tram comes in: 30 seconds ahead at the dock, 20 before the next stop on board. Never for lifts or in combat."] })
	end
	local ok, err = B.Pagina({
		page = L["Guide"], tab = L["Arrow & routes"], section = L["Along the route"],
		controls = {
			alerts(),
			H({ kind = "toggle", key = "nav.alertBanner", label = L["Show a banner"], disabled = off,
				help = L["A small card near the top of the screen with a countdown. Click it to dismiss."] }),
			H({ kind = "toggle", key = "nav.alertSound", label = L["Play the transport's sound"], disabled = off,
				help = L["The ship's bell, the zeppelin's horn or the tram, on the Master channel so you hear it with the game in the background."] }),
			H({ kind = "toggle", key = "nav.alertFlash", label = L["Flash the taskbar icon"], disabled = off,
				help = L["The game's icon flashes while the game is in the background."] }),
			{ kind = "button", button = L["Show"], label = L["Show a sample alert"], disabled = off,
				help = L["See the banner and hear the boat's bell."],
				onClick = function() Alerts.ShowSample() end },
		},
	})
	if not ok and geterrorhandler then geterrorhandler()(err) end
	ok, err = B.Pagina({ page = L["Quality of Life"], tab = L["Travel"], section = L["Along the route"], controls = { alerts() } })
	if not ok and geterrorhandler then geterrorhandler()(err) end
end
