-- Alfa - Núcleo: Alfa con mando (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Las ventanas de Alfa se llevan con el mando, sin el motor. Una ventana que
-- se registra (N.Mando.Registrar) toma la cruceta, A, B, X, Y, LB, RB y Start
-- mientras es la más nueva abierta, fuera de combate, con un mando en uso y
-- «Llevar las ventanas de Alfa con el mando» prendido (gamepad.navigate). Con
-- la interfaz de mando del juego (N.MandoActivo) los botones los lee un marco
-- propio (AlfaPadInput) y lo que no es de la ventana sigue al juego; con
-- teclado y ratón (gamepad.withMouse) van por atajos temporales hacia los
-- botones AlfaPad<BOTÓN>, puestos fuera de combate y quitados al cerrar la
-- ventana o al empezar una pelea. Sin ventana de Alfa abierta, nada se toma.
--
--   Cruceta   el control más cercano en esa dirección (sin acomodo: en orden)
--   A         lo pulsa (spec.activate(w) primero)       B, Start  spec.back() o cierra
--   Y         spec.reset(w), o el clic derecho de una fila de ajuste (su valor de fábrica)
--   X         spec.x(w)                                 LB / RB   spec.prevTab() / spec.nextTab()
--   Izquierda/derecha sobre un control con w.alfaAjustar(delta) lo ajusta.
-- spec también: initial(filas) -> i, key(tecla, w, repite) -> true, rows() -> { w },
-- actionLabel(w), xLabel(w), backLabel, tabsLabel, resetLabel(w), onFocus(w),
-- unasked() -> true (una ventana que salió sola espera a que la pidas: N.Mando.TomarEspera).
-- El foco es el aro del teclado del Kit (K.Enfocar); abajo, la barra de botones
-- (AlfaPadHints, gamepad.hints).
--
-- Ajustes de siempre: gamepad.glyphs (auto | xbox | playstation), gamepad.navigate,
-- gamepad.hints, gamepad.withMouse. Mientras el motor traiga su Gamepad
-- (AlfaBase.MotorTiene("Gamepad")), él manda: esto no toma nada.
--
--   N.Mando.Activo() ; N.Mando.Estilo() ; N.Mando.NombreBoton(tecla) ; N.Mando.EsDelMando(tecla)
--   N.Mando.Registrar(marco, spec) ; Abrir(marco, spec, pedida) ; Cerrar(marco) ; TomarEspera()
--   N.Mando.Dentro(w, ancestro) ; Juntar(raiz) -> { w } ; Enfocado(marco) ; Enfocar(marco, w)
--   N.Mando.Pulsar(tecla, abajo)   (lo que hace un botón: para el banco)
-- Y los nombres del motor, para quien todavía los llama: Register, Within,
-- Collect, Focused, SetFocus, IsActive, Style, ButtonName, Open, Close, TakeWaiting.

local _, N = ...

local type, pairs, ipairs, pcall, next, select = type, pairs, ipairs, pcall, next, select
local max, min, floor = math.max, math.min, math.floor
local tremove = table.remove

local Mn = {}
N.Mando = Mn

if N.AjusteDeFabrica and N.AjusteDeFabrica("gamepad.navigate") == nil then
	N.Fabrica("gamepad", { glyphs = "auto", navigate = true, hints = true, withMouse = false })
end

local L = N.Kit and N.Kit.L or N.Textos(N.EN)
local function ajuste(k) return N.Ajuste("gamepad." .. k) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local peleando = false

local function delMotor()
	local B = rawget(_G, "AlfaBase")
	local f = B and B.MotorTiene
	return f and f("Gamepad") and true or false
end
Mn.Motor = delMotor

-- Lo que guarda la cuenta (fuera de los ajustes: «Restablecer» no lo borra).
function Mn.Guardado()
	local db = N.BaseAjustes and N.BaseAjustes() or rawget(_G, "AlfaDB")
	if type(db) ~= "table" then return { chords = {} } end
	if type(db.gamepad) ~= "table" then db.gamepad = {} end
	if type(db.gamepad.chords) ~= "table" then db.gamepad.chords = {} end
	return db.gamepad
end

---------------------------------------------------------------------------
-- ¿Hay un mando en uso?
---------------------------------------------------------------------------
local function variable(nombre)
	local f = (C_CVar and C_CVar.GetCVar) or GetCVar
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, nombre)
	if ok and type(v) == "string" and v ~= "" and v:upper() ~= "NONE" then return v end
	return nil
end

function Mn.Activo()
	if N.MandoActivo and N.MandoActivo() then return true end
	if not ajuste("withMouse") then return false end
	local P = C_GamePad
	local prendido = false
	if P and P.IsEnabled then
		local ok, v = pcall(P.IsEnabled)
		prendido = ok and v == true
	end
	if not prendido and variable("GamePadEnable") ~= "1" then return false end
	if P and P.GetAllDeviceIDs then
		local ok, ids = pcall(P.GetAllDeviceIDs)
		if ok and type(ids) == "table" and #ids == 0 then return false end
	end
	return true
end

function Mn.Estilo()
	local s = ajuste("glyphs")
	if s == "xbox" or s == "playstation" then return s end
	local P = C_GamePad
	if P and P.GetActiveDeviceID and P.GetDeviceMappedState then
		local ok, e = pcall(function() return P.GetDeviceMappedState(P.GetActiveDeviceID()) end)
		if ok and type(e) == "table" and e.labelStyle == "Shapes" then return "playstation" end
	end
	return "xbox"
end

local NOMBRES = {
	xbox = { PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y", PADLSHOULDER = "LB", PADRSHOULDER = "RB",
		PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADLSTICK = "LS", PADRSTICK = "RS", PADFORWARD = "Start", PADBACK = "Back" },
	playstation = { PAD1 = "Equis", PAD2 = "Círculo", PAD3 = "Cuadrado", PAD4 = "Triángulo", PADLSHOULDER = "L1",
		PADRSHOULDER = "R1", PADLTRIGGER = "L2", PADRTRIGGER = "R2", PADLSTICK = "L3", PADRSTICK = "R3",
		PADFORWARD = "Options", PADBACK = "Share" },
}
local CRUCETA = { PADDUP = "Cruceta arriba", PADDDOWN = "Cruceta abajo", PADDLEFT = "Cruceta izquierda", PADDRIGHT = "Cruceta derecha" }
local TRADUCIR = { ["Equis"] = true, ["Círculo"] = true, ["Cuadrado"] = true, ["Triángulo"] = true }

function Mn.EsDelMando(tecla) return type(tecla) == "string" and tecla:match("^PAD") ~= nil end

function Mn.NombreBoton(tecla)
	if type(tecla) ~= "string" then return "" end
	if CRUCETA[tecla] then return L[CRUCETA[tecla]] end
	local n = NOMBRES[Mn.Estilo()][tecla]
	if n then return TRADUCIR[n] and L[n] or n end
	return tecla
end

---------------------------------------------------------------------------
-- Los botones: atajos temporales (teclado y ratón) o el marco que lee el mando
---------------------------------------------------------------------------
local TECLAS = { "PAD1", "PAD2", "PAD3", "PAD4", "PADLSHOULDER", "PADRSHOULDER", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT", "PADFORWARD" }
Mn.TECLAS = TECLAS
local ES_TECLA = {}
for _, t in ipairs(TECLAS) do ES_TECLA[t] = true end
local REPITE = { PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true }
local PRIMERA, CADA, TOPE_SOSTENIDA = 0.4, 0.12, 10

local dueno, alPulsar
local botones, lector = {}, nil
local sostenida -- { tecla, espera, edad }
local reloj

local function boton(t)
	local b = botones[t]
	if b then return b end
	b = CreateFrame("Button", "AlfaPad" .. t, UIParent)
	b:RegisterForClicks("AnyDown", "AnyUp")
	b:SetScript("OnClick", function(_, _, abajo) Mn.Pulsar(t, abajo) end)
	botones[t] = b
	return b
end

local function conAtajos() return not (N.MandoActivo and N.MandoActivo()) end

local function pasar(si)
	if lector and lector.SetPropagateKeyboardInput and not enCombate() then pcall(lector.SetPropagateKeyboardInput, lector, si) end
end

local function prenderLector(si)
	if enCombate() then return end
	if not lector then
		if not si then return end
		lector = CreateFrame("Frame", "AlfaPadInput", UIParent)
		lector:SetAllPoints(UIParent)
		lector:SetFrameStrata("FULLSCREEN_DIALOG")
		lector:EnableMouse(false)
		if N.Kit and N.Kit.SinRaton then N.Kit.SinRaton(lector, "el mando") end
		lector.comidos = {}
		pcall(lector.SetScript, lector, "OnGamePadButtonDown", function(_, t)
			if not (dueno and ES_TECLA[t]) then pasar(true) return end
			lector.comidos[t] = true
			pasar(false)
			Mn.Pulsar(t, true)
		end)
		pcall(lector.SetScript, lector, "OnGamePadButtonUp", function(_, t)
			if not lector.comidos[t] then pasar(true) return end
			lector.comidos[t] = nil
			pasar(false)
			Mn.Pulsar(t, false)
		end)
	end
	lector.comidos = {}
	pasar(true)
	lector:SetShown(si)
	if lector.EnableGamePadButton then pcall(lector.EnableGamePadButton, lector, si) end
end

local function ponerAtajos(m)
	if not conAtajos() or enCombate() or type(SetOverrideBindingClick) ~= "function" then return end
	for _, t in ipairs(TECLAS) do
		boton(t)
		pcall(SetOverrideBindingClick, m, true, t, "AlfaPad" .. t)
	end
end
local function quitarAtajos(m)
	if m and conAtajos() and type(ClearOverrideBindings) == "function" and not enCombate() then pcall(ClearOverrideBindings, m) end
end

local function andar()
	if not (sostenida and dueno) then
		if reloj then reloj:SetScript("OnUpdate", nil) end
		return
	end
	reloj = reloj or CreateFrame("Frame")
	reloj:SetScript("OnUpdate", function(_, dt)
		local s = sostenida
		if not (s and dueno) then return andar() end
		s.edad = s.edad + dt
		s.espera = s.espera - dt
		if s.edad > TOPE_SOSTENIDA then sostenida = nil return andar() end
		if s.espera <= 0 then
			s.espera = CADA
			if alPulsar then N.Correr(alPulsar, s.tecla, true) end
		end
	end)
end

function Mn.Pulsar(t, abajo)
	if abajo == false then
		if sostenida and sostenida.tecla == t then sostenida = nil andar() end
		return
	end
	if alPulsar then N.Correr(alPulsar, t, false) end
	if abajo == true and REPITE[t] and dueno then
		sostenida = { tecla = t, espera = PRIMERA, edad = 0 }
		andar()
	end
end

local function tomar(m, fn)
	if peleando or enCombate() then return false end
	if dueno and dueno ~= m then quitarAtajos(dueno) end
	dueno, alPulsar, sostenida = m, fn, nil
	ponerAtajos(m)
	prenderLector(true)
	return true
end

local function soltar(m)
	quitarAtajos(m)
	if dueno == m then
		dueno, alPulsar, sostenida = nil, nil, nil
		prenderLector(false)
	end
	andar()
end

---------------------------------------------------------------------------
-- Los controles de una ventana
---------------------------------------------------------------------------
local function pulsable(f)
	local k = f.GetObjectType and f:GetObjectType()
	return (k == "Button" or k == "CheckButton") and f:GetScript("OnClick") ~= nil
end

local function bajar(out, ...)
	for i = 1, select("#", ...) do
		local h = select(i, ...)
		if h:IsShown() and not rawget(h, "psPadSkip") and not rawget(h, "alfaSinMando") then
			if pulsable(h) then
				if h:IsEnabled() and (h:GetAlpha() or 1) > 0.05 then out[#out + 1] = h end
			else
				bajar(out, h:GetChildren())
			end
		end
	end
end

function Mn.Juntar(raiz, out)
	out = out or {}
	if raiz and raiz.GetChildren then bajar(out, raiz:GetChildren()) end
	return out
end

function Mn.Dentro(w, ancestro)
	local f = w
	while f do
		if f == ancestro then return true end
		f = f:GetParent()
	end
	return false
end

local function sirve(w) return w and w:IsVisible() and (not w.IsEnabled or w:IsEnabled()) end

local function filasDe(e)
	local fn = e.spec.rows or function() return Mn.Juntar(e.marco) end
	local ok, l = pcall(fn)
	local out = {}
	if ok and type(l) == "table" then
		for _, w in ipairs(l) do if sirve(w) then out[#out + 1] = w end end
	end
	return out
end

local function caja(w)
	local l, b, an, al = w:GetLeft(), w:GetBottom(), w:GetWidth(), w:GetHeight()
	if not (l and b and an and al) then return nil end
	return l, b, an, al
end

-- ¿Tienen lugar en pantalla? (en el banco, sin acomodo, se recorren en orden)
local function acomodados(l)
	local uno
	for _, w in ipairs(l) do
		local x, y = caja(w)
		if x then
			local p = x .. ":" .. y
			if uno and p ~= uno then return true end
			uno = uno or p
		end
	end
	return false
end

local function posDe(l, w)
	for i, x in ipairs(l) do if x == w then return i end end
	return nil
end

-- El más cercano en esa dirección: lo que avanza hacia allá más el doble de
-- lo que se sale de la línea.
local function cercano(l, w, dx, dy)
	local x, y, an, al = caja(w)
	if not x then return nil end
	local cx, cy = x + an / 2, y + al / 2
	local mejor, puntos
	for _, o in ipairs(l) do
		if o ~= w then
			local ox, oy, oan, oal = caja(o)
			if ox then
				local ocx, ocy = ox + oan / 2, oy + oal / 2
				local avance, fuera
				if dy ~= 0 then
					avance = dy > 0 and (ocy - cy) or (cy - ocy)
					fuera = max(0, max(x, ox) - min(x + an, ox + oan))
				else
					avance = dx > 0 and (ocx - cx) or (cx - ocx)
					fuera = max(0, max(y, oy) - min(y + al, oy + oal))
				end
				if avance > 1 then
					local p = avance + fuera * 2
					if not puntos or p < puntos then mejor, puntos = o, p end
				end
			end
		end
	end
	return mejor
end

-- El marco con barra de desplazamiento que lleva dentro a `w` (el más cercano), o nil.
local function desplazableDe(w)
	local padre = w and w:GetParent()
	if not padre then return nil end
	local tipo = padre.GetObjectType and padre:GetObjectType()
	if tipo == "ScrollFrame" then return padre end
	return desplazableDe(padre)
end

local function irA(sf, y)
	local tope = sf.GetVerticalScrollRange and sf:GetVerticalScrollRange() or 0
	sf:SetVerticalScroll(max(0, min(tope, y)))
end

local function aLaVista(w)
	local sf = desplazableDe(w)
	if not (sf and sf.GetScrollChild) then return end
	local hijo = sf:GetScrollChild()
	local arriba, wa, wb = hijo and hijo:GetTop(), w:GetTop(), w:GetBottom()
	if not (arriba and wa and wb) then return end
	local alto, ya = sf:GetHeight(), sf:GetVerticalScroll()
	local a, z = arriba - wa, arriba - wb
	if a < ya then irA(sf, a - 8) elseif z > ya + alto then irA(sf, z - alto + 8) end
end

---------------------------------------------------------------------------
-- La barra de botones
---------------------------------------------------------------------------
local barra
local function laBarra()
	if barra then return barra end
	local K = N.Kit
	barra = CreateFrame("Frame", "AlfaPadHints", UIParent)
	barra:SetClampedToScreen(true)
	barra:EnableMouse(false)
	if K and K.SinRaton then K.SinRaton(barra, "la barra del mando") end
	if K and K.Caja then barra.caja = K.Caja(barra, { corte = K.CORTE.panel }) end
	barra.Texto = K and K.Texto and K.Texto(barra, "pequeno", "textoSuave") or barra:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	barra.Texto:SetPoint("LEFT", barra, "LEFT", 12, 0)
	barra:Hide()
	return barra
end

local function chip(teclas)
	if type(teclas) ~= "table" then teclas = { teclas } end
	local t = {}
	for i, k in ipairs(teclas) do t[i] = Mn.NombreBoton(k) end
	local K = N.Kit
	local hex = K and K.Hex and K.Hex("acento") or "|cffffffff"
	return hex .. table.concat(t, "/") .. "|r"
end

local function etiquetaAccion(e, w)
	if e.spec.actionLabel then return e.spec.actionLabel(w) end
	return L["Elegir"]
end

local function botonCerrar(e)
	local c = e.spec.close
	if type(c) == "function" then c = c() end
	if c == nil then c = rawget(e.marco, "Close") or rawget(e.marco, "X") end
	if type(c) == "table" and c.IsVisible and c:IsVisible() then return c end
	return nil
end

-- Una fila de ajuste (del Kit: alfaClave; de la ventana del motor: psPath): Y la devuelve a su valor de fábrica.
local function esAjuste(w) return rawget(w, "alfaClave") ~= nil or rawget(w, "psPath") ~= nil end

function Mn.Pistas(e, w)
	local l = { chip({ "PADDUP", "PADDDOWN" }) .. " " .. L["Moverte"] }
	if w and rawget(w, "alfaAjustar") then l[#l + 1] = chip({ "PADDLEFT", "PADDRIGHT" }) .. " " .. L["Ajustar"] end
	local a = w and etiquetaAccion(e, w)
	if a then l[#l + 1] = chip("PAD1") .. " " .. a end
	local x = w and e.spec.xLabel and e.spec.xLabel(w)
	if x then l[#l + 1] = chip("PAD3") .. " " .. x end
	local y = w and e.spec.resetLabel and e.spec.resetLabel(w)
	if not y and w and esAjuste(w) then y = L["De fábrica"] end
	if y then l[#l + 1] = chip("PAD4") .. " " .. y end
	if e.spec.prevTab or e.spec.nextTab then l[#l + 1] = chip({ "PADLSHOULDER", "PADRSHOULDER" }) .. " " .. (e.spec.tabsLabel or L["Pestañas"]) end
	l[#l + 1] = chip("PAD2") .. " " .. (e.spec.backLabel or L["Cerrar"])
	return l
end

local en -- la ventana que tiene el mando: { marco, spec, foco, i, fijo }

local function borrarPintura()
	if barra then barra:Hide() end
	local K = N.Kit
	if en and K and K.Enfocar then K.Enfocar(en.marco, nil) end
end

local function pintar(e)
	local K = N.Kit
	if K and K.Enfocar then K.Enfocar(e.marco, e.foco) end
	local b = laBarra()
	if not ajuste("hints") then b:Hide() return end
	b.Texto:SetText(table.concat(Mn.Pistas(e, e.foco), "    "))
	local ancho = max(300, e.marco:GetWidth() or 0)
	b:SetSize(min(ancho, (b.Texto:GetStringWidth() or 200) + 24), 26)
	b:SetParent(e.marco)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", e.marco, "BOTTOMLEFT", 0, -8)
	b:Show()
end

local function enfocar(e, w)
	local antes = e.foco
	e.foco = w
	if antes and antes ~= w and GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == antes then GameTooltip:Hide() end
	if w then aLaVista(w) end
	if e.spec.onFocus then N.Correr(e.spec.onFocus, w) end
	if en == e then pintar(e) end
end

local function revisar(e)
	local l = filasDe(e)
	local sigue = e.foco and posDe(l, e.foco)
	if sigue and (e.fijo or not e.spec.initial) then return l end
	local i = not e.fijo and e.spec.initial and e.spec.initial(l)
	if i then
		if l[i] ~= e.foco then enfocar(e, l[i]) end
		return l
	end
	if sigue then return l end
	enfocar(e, (e.foco and e.i and l[min(#l, e.i)]) or l[1])
	return l
end

local function mover(e, dx, dy)
	local l = revisar(e)
	local w = e.foco
	if not w then return end
	local a
	if acomodados(l) then
		a = cercano(l, w, dx, dy)
		if not a and dy ~= 0 then
			local sf = desplazableDe(w)
			if sf then
				local antes = sf:GetVerticalScroll()
				irA(sf, antes - dy * sf:GetHeight() * 0.8)
				if sf:GetVerticalScroll() ~= antes then
					l = filasDe(e)
					a = cercano(l, w, dx, dy)
				end
			end
		end
	else
		local i = posDe(l, w) or 1
		a = l[i + ((dx > 0 or dy < 0) and 1 or -1)]
	end
	if a then
		e.i, e.fijo = posDe(l, a), true
		enfocar(e, a)
	end
end

local function pulsar(e, w)
	if not w then return end
	if e.spec.activate and e.spec.activate(w) then return end
	if w:GetObjectType() == "EditBox" then w:SetFocus() elseif w.Click then w:Click("LeftButton") end
end

local function deFabrica(e, w)
	if e.spec.reset and e.spec.reset(w) then return end
	if w and esAjuste(w) and w.Click then w:Click("RightButton") end
end

local function tecla(t, repite)
	local e = en
	if not e then return end
	revisar(e)
	if t ~= "PADLSHOULDER" and t ~= "PADRSHOULDER" then e.fijo = true end
	local w = e.foco
	if e.spec.key and e.spec.key(t, w, repite) then
		if en == e then revisar(e) pintar(e) end
		return
	end
	if t == "PADDUP" then mover(e, 0, 1)
	elseif t == "PADDDOWN" then mover(e, 0, -1)
	elseif t == "PADDLEFT" or t == "PADDRIGHT" then
		local d = t == "PADDLEFT" and -1 or 1
		local aj = w and rawget(w, "alfaAjustar")
		if type(aj) == "function" then N.Correr(aj, d) else mover(e, d, 0) end
	elseif repite then return
	elseif t == "PAD1" then pulsar(e, w)
	elseif t == "PAD2" or t == "PADFORWARD" then
		if e.spec.back then e.spec.back() else e.marco:Hide() end
	elseif t == "PAD4" then deFabrica(e, w)
	elseif t == "PAD3" then if e.spec.x then e.spec.x(w) end
	elseif t == "PADLSHOULDER" or t == "PADRSHOULDER" then
		local fn = t == "PADLSHOULDER" and e.spec.prevTab or e.spec.nextTab
		if fn then
			fn()
			e.foco, e.i, e.fijo = nil, nil, false
		end
	end
	if en == e then
		local antes = e.foco
		revisar(e)
		if antes == e.foco then pintar(e) end
	end
end

---------------------------------------------------------------------------
-- La pila de ventanas
---------------------------------------------------------------------------
local specs = setmetatable({}, { __mode = "k" })
local pila = {}

local function entradaDe(m)
	for i, e in ipairs(pila) do if e.marco == m then return e, i end end
	return nil
end

local function puede(e)
	if delMotor() or peleando or enCombate() or e.espera or not Mn.Activo() then return false end
	return e.pedida or ajuste("navigate")
end

local function arriba()
	for i = #pila, 1, -1 do
		local e = pila[i]
		if e.marco:IsShown() then return e end
	end
	return nil
end

function Mn.Repasar()
	local t = arriba()
	if t and not puede(t) then t = nil end
	if en and en ~= t then
		borrarPintura()
		soltar(en.marco)
		en = nil
	end
	if t and en ~= t and tomar(t.marco, tecla) then
		en = t
		revisar(t)
		pintar(t)
	end
end

function Mn.Abrir(m, spec, pedida)
	local e, i = entradaDe(m)
	if e then tremove(pila, i) end
	local nueva = e == nil
	e = e or { marco = m }
	e.spec = spec or specs[m] or e.spec or {}
	e.pedida = pedida or e.pedida
	if pedida then e.espera = nil
	elseif nueva then e.espera = (en == nil and e.spec.unasked and e.spec.unasked()) and true or nil end
	pila[#pila + 1] = e
	Mn.Repasar()
	return e
end

function Mn.TomarEspera()
	local e = arriba()
	if not (e and e.espera) or peleando or enCombate() or not Mn.Activo() then return false end
	e.espera, e.pedida = nil, true
	Mn.Repasar()
	return true
end

function Mn.Cerrar(m)
	local e, i = entradaDe(m)
	if not e then return end
	tremove(pila, i)
	if en == e then borrarPintura() end
	e.foco, e.i, e.fijo = nil, nil, false
	Mn.Repasar()
end

function Mn.Registrar(m, spec)
	if type(m) ~= "table" or not m.HookScript or specs[m] then return end
	specs[m] = spec or {}
	m:HookScript("OnShow", function() Mn.Abrir(m) end)
	m:HookScript("OnHide", function() Mn.Cerrar(m) end)
	N.Despues(0, function() if m:IsShown() and not entradaDe(m) then Mn.Abrir(m) end end)
end

function Mn.Enfocado(m)
	local e = m and entradaDe(m) or en
	return e and e.foco or nil
end

function Mn.Enfocar(m, w)
	local e = entradaDe(m)
	if not e then return end
	e.fijo = true
	enfocar(e, w)
end

function Mn.Dueno() return en and en.marco or nil end

N.Evento("PLAYER_REGEN_DISABLED", function()
	peleando = true
	if en then
		borrarPintura()
		soltar(en.marco)
		en = nil
	end
end)
N.Evento("PLAYER_REGEN_ENABLED", function() peleando = false Mn.Repasar() end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "gamepad" or (type(ruta) == "string" and ruta:sub(1, 8) == "gamepad.") then Mn.Repasar() end
end)
for _, ev in ipairs({ "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_ACTIVE_CHANGED" }) do
	pcall(N.Evento, ev, function() Mn.Repasar() end)
end

-- Los nombres del motor (mismas firmas).
Mn.Register, Mn.Within, Mn.Collect, Mn.Focused, Mn.SetFocus = Mn.Registrar, Mn.Dentro, Mn.Juntar, Mn.Enfocado, Mn.Enfocar
Mn.IsActive, Mn.Style, Mn.ButtonName, Mn.Open, Mn.Close, Mn.TakeWaiting = Mn.Activo, Mn.Estilo, Mn.NombreBoton, Mn.Abrir, Mn.Cerrar, Mn.TomarEspera
Mn.IsPadKey, Mn.Store = Mn.EsDelMando, Mn.Guardado

---------------------------------------------------------------------------
-- La página «Mando» (solo sin el motor: mientras esté, la suya)
---------------------------------------------------------------------------
N.AlConectar(function()
	if delMotor() or not N.Pagina then return end
	N.Pagina({
		page = L["Mando"], key = "gamepad", icon = "gamepad", order = 75,
		subtitle = L["Juega Alfa con mando: sus ventanas y sus botones."],
		tab = L["Navegación"], section = L["Tu mando"],
		controls = {
			{ kind = "dropdown", key = "gamepad.glyphs", label = L["Nombres de los botones"],
				help = L["Los nombres que Alfa da a los botones de tu mando. «Automático» los lee del mando."],
				choices = {
					{ value = "auto", label = L["Automático"] },
					{ value = "xbox", label = L["Xbox (A, B, X, Y)"] },
					{ value = "playstation", label = L["PlayStation (figuras)"] },
				} },
			{ kind = "toggle", key = "gamepad.navigate", label = L["Llevar las ventanas de Alfa con el mando"],
				search = "mando, control, gamepad, steam deck, consola",
				help = L["Con una ventana de Alfa abierta, la cruceta se mueve por ella, A elige, B cierra, LB y RB cambian de pestaña e Y devuelve un ajuste a su valor de fábrica. Fuera de combate; al cerrar la ventana, el juego recupera todos los botones."] },
			{ kind = "toggle", key = "gamepad.hints", label = L["Ayuda de los botones"],
				help = L["Una barra bajo la ventana dice qué hace cada botón."] },
			{ kind = "toggle", key = "gamepad.withMouse", label = L["Usarlo también con teclado y ratón"],
				help = L["Apagado, Alfa usa el mando solo con la interfaz de mando del juego. Prendido, también con teclado y ratón, mientras el mando esté prendido en las opciones del juego y conectado."] },
		},
	})
end)
