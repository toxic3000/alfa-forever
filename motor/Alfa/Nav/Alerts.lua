-- Alfa - los avisos de transporte (1.5.0, escrito de cero). toxic3000 / La Jauría. GPL-3.0.
--
-- Para quien espera el barco lejos del teclado: Alfa avisa antes de que
-- llegue. Dos momentos:
--   * esperando en el muelle (a ESPERA_RADIO yardas del lado de donde sale el
--     tramo de ahora), EN_MUELLE segundos antes de que llegue, si la salida
--     está medida (Viaje/Seguir.lua: lo que Alfa midió o te pasó la manada);
--   * a bordo, A_BORDO segundos antes de bajar (la zona a la que llegas lo
--     dice también: Alfa_Nucleo/Zonas.lua).
-- Cada visita avisa una sola vez (REPITE). Nunca para elevadores (pasan a
-- cada rato) ni en combate. Lo que suena es lo del propio juego para cada
-- uno (la campana del barco, la bocina del zepelín, el tranvía), por el canal
-- Maestro, para oírlo con el juego en segundo plano.
--
-- Cómo sale: el anuncio animado del Kit (K.Anuncio, el estilo de cada
-- transporte) y, con los anuncios grandes apagados, una tarjeta chica arriba
-- con la cuenta y una línea que se vacía hasta la llegada (un clic la cierra).
-- Ajustes de siempre: nav.alerts (todo), nav.alertBanner, nav.alertSound,
-- nav.alertFlash (el ícono de la barra de tareas).
--
--   V.Avisos = Av:
--   Av.Toca(seg, antes) -> bool        Av.Cuenta(seg) -> "1:05"
--   Av.Revisar() -> bool (avisó)       Av.Muestra(kind, lugar)    (el «Probar» de Ajustes)
--   Av.Anuncio(titulo, formato, seg, kind, sonido) -> true | "nada" | false
--   Av.Tarjeta(titulo, formato, seg, kind) / Av.Nota(titulo, linea, seg) / Av.QuitarNota()
--   (con los nombres de antes, para quien ya los usaba: Due, Countdown, Check,
--    ShowSample, ShowBanner, ShowNotice, HideNotice, AT_DOCK, ON_BOARD, RADIUS...)

local ADDON = ...
local B, V = AlfaBase, AlfaViaje
local Tx = V._p.T

local type, floor, format, sqrt, pcall, rawget, tostring, min, max = type, math.floor, string.format, math.sqrt, pcall, rawget, tostring, math.min, math.max

local Av = {}

V.Avisos = Av

B.Fabrica("nav", { alerts = true, alertBanner = true, alertSound = true, alertFlash = true })

local EN_MUELLE = 30     -- s antes de que llegue, esperando en el muelle
local A_BORDO = 20       -- s antes de bajar, a bordo
local VENTANA = 5        -- un aviso toca durante estos segundos tras su momento
local ESPERA_RADIO = 120 -- yardas del muelle que cuentan como esperar ahí
local REPITE = 120       -- s antes de que la misma visita pueda volver a avisar
local QUEDA = 6          -- s que la tarjeta se queda tras la llegada

-- Lo que dice cada uno, con la voz de La Jauría.
local VIENE = {
	boat = "El barco a %s ya viene",
	zeppelin = "El zepelín a %s ya viene",
	tram = "El tranvía a %s ya viene",
}
local SOBRE = "La manada viaja"
local ABORDO = {
	boat = "¡Tierra a la vista! Llegas en %s",
	zeppelin = "¡Ya se ve la torre! Bajas en %s",
	tram = "Ya casi llegamos: %s",
}
local LLEGO = "¡Ya llegó! Vamos, manada"
-- Los sonidos del juego (FileDataID): la campana del muelle, la bocina, la parada del tranvía.
local SONIDO = { boat = 566652, zeppelin = 566719, tram = 566056 }
local ESTILO = { boat = "barco", zeppelin = "zepelin", tram = "tranvia" }

Av.EN_MUELLE, Av.A_BORDO, Av.ESPERA_RADIO = EN_MUELLE, A_BORDO, ESPERA_RADIO
Av.ABORDO, Av.SONIDO, Av.ESTILO = ABORDO, SONIDO, ESTILO
Av.AT_DOCK, Av.ON_BOARD, Av.RADIUS, Av.SOUND = EN_MUELLE, A_BORDO, ESPERA_RADIO, SONIDO

local function kit()
	local N = rawget(_G, "AlfaNucleo")
	local K = type(N) == "table" and N.Kit or nil
	return type(K) == "table" and K or nil, N
end

-- ¿Ya toca? (faltan `seg` y se avisa `antes` segundos antes)
function Av.Toca(seg, antes)
	return type(seg) == "number" and seg <= antes and seg > antes - VENTANA
end

function Av.Cuenta(seg)
	seg = floor((seg or 0) + 0.5)
	if seg < 0 then seg = 0 end
	return format("%d:%02d", floor(seg / 60), seg % 60)
end

---------------------------------------------------------------------------
-- La tarjeta (con los anuncios grandes apagados): el panel del Kit arriba
-- al centro, el lobo en su aro con el transporte en una insignia, el
-- sobretítulo, lo que llega y la cuenta, y una línea de acento que se vacía
-- con una huella caminando hasta la llegada. Un clic la cierra. Sirve también
-- para una nota fija de Alfa (Av.Nota: el emblema, un título y una línea).
---------------------------------------------------------------------------
local ANCHO, ALTO, MARGEN = 336, 68, 16
local ARO, LOBO, INSIGNIA = 40, 30, 16
local SUBE = 7 -- lo que sube el texto para dejar lugar al sobretítulo
local LINEAS_NOTA = 3
local ANCHO_TEXTO = ANCHO - MARGEN - ARO - 12 - MARGEN
local tarjeta

local function acomodar(f)
	local nota = f.alfaNota and true or false
	f.Cuando:SetWordWrap(nota)
	f.Cuando:SetMaxLines(nota and LINEAS_NOTA or 1)
	local extra = nota and max(0, f.Cuando:GetStringHeight() - (f.Cuando:GetLineHeight() or 0)) or 0
	local sube = nota and 0 or SUBE
	f.Sobre:SetShown(not nota)
	f:SetHeight((nota and ALTO - 12 or ALTO) + extra)
	f.Titulo:ClearAllPoints()
	f.Titulo:SetPoint("BOTTOMLEFT", f.Aro, "RIGHT", 12, 1 + extra / 2 - sube)
	f.Cuando:ClearAllPoints()
	f.Cuando:SetPoint("TOPLEFT", f.Aro, "RIGHT", 12, -3 + extra / 2 - sube)
	local K = kit()
	f.Lobo:SetTexture(nota and (K and K.Medio("logo") or "") or (K and K.Lobo("normal") or ""))
	local t = nota and 20 or LOBO
	f.Lobo:SetSize(t, t)
	f.Insignia:SetShown(not nota)
	f.FondoInsignia:SetShown(not nota)
end

local function armar(K)
	local f = CreateFrame("Frame", "AlfaAlert", K.Raiz and K.Raiz() or UIParent)
	f:SetSize(ANCHO, ALTO)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetPoint("TOP", UIParent, "TOP", 0, -72)
	f.caja = K.Caja(f, { corte = K.CORTE.tarjeta, rol = "panel", alfaFondo = (K.OPACIDAD and K.OPACIDAD.tarjeta) or 0.92 }) -- (1.5.1: el token del Kit)
	f.Aro = f:CreateTexture(nil, "ARTWORK")
	f.Aro:SetTexture(K.Medio("qol-ring"))
	f.Aro:SetSize(ARO, ARO)
	f.Aro:SetPoint("LEFT", f, "LEFT", MARGEN, 0)
	K.Colorear(f.Aro, "acento")
	f.Lobo = f:CreateTexture(nil, "OVERLAY")
	f.Lobo:SetPoint("CENTER", f.Aro, "CENTER", 0, 0)
	f.FondoInsignia = f:CreateTexture(nil, "OVERLAY", nil, 1)
	f.FondoInsignia:SetTexture(K.Medio("circle"))
	f.FondoInsignia:SetSize(INSIGNIA + 4, INSIGNIA + 4)
	f.FondoInsignia:SetPoint("CENTER", f.Aro, "BOTTOMRIGHT", -5, 5)
	K.Colorear(f.FondoInsignia, "fondo")
	f.Insignia = f:CreateTexture(nil, "OVERLAY", nil, 2)
	f.Insignia:SetTexture(K.Medio("icon-boat"))
	f.Insignia:SetSize(INSIGNIA - 4, INSIGNIA - 4)
	f.Insignia:SetPoint("CENTER", f.FondoInsignia, "CENTER", 0, 0)
	K.Colorear(f.Insignia, "lugar")
	f.Titulo = K.Texto(f, "subtitulo", "titulo")
	f.Titulo:SetWidth(ANCHO_TEXTO)
	f.Sobre = K.Texto(f, "mayus", "acento")
	f.Sobre:SetPoint("BOTTOMLEFT", f.Titulo, "TOPLEFT", 0, 2)
	f.Sobre:SetWidth(ANCHO_TEXTO)
	f.Cuando = K.Texto(f, "nota", "textoSuave")
	f.Cuando:SetWidth(ANCHO_TEXTO)
	-- La línea que se vacía y la huella que la recorre.
	f.Pista = f:CreateTexture(nil, "ARTWORK")
	f.Pista:SetHeight(2)
	f.Pista:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Pista:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	K.Colorear(f.Pista, "linea")
	f.Linea = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Linea:SetHeight(2)
	f.Linea:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	K.Colorear(f.Linea, "acento")
	f.Huella = f:CreateTexture(nil, "OVERLAY")
	f.Huella:SetTexture(K.Medio("ic-huella"))
	f.Huella:SetSize(10, 10)
	K.Colorear(f.Huella, "acento")
	-- (los scripts de ratón antes de decidir si toma el ratón: Kit/Raton.lua)
	f:SetScript("OnMouseUp", function(self) self:Hide() end)
	f:EnableMouse(true)
	f:SetScript("OnUpdate", B.Protegido(function(self)
		local queda = self.alfaHasta - GetTime()
		if queda <= -self.alfaQueda then self:Hide() return end
		if self.alfaFormato then
			local s = queda > 0 and floor(queda + 0.5) or 0
			if s ~= self.alfaVisto then
				self.alfaVisto = s
				self.Cuando:SetText(queda > 0 and format(self.alfaFormato, Av.Cuenta(queda)) or Tx(LLEGO))
			end
		end
		local parte = queda > 0 and queda / self.alfaTotal or 0
		-- (la línea y la huella solo se mueven cuando cambia el píxel)
		local px = floor(parte * (ANCHO - 2) + 0.5)
		if px ~= self.alfaPixel then
			self.alfaPixel = px
			self.Linea:SetWidth(max(0.01, px))
			self.Linea:SetShown(px > 0)
			self.Huella:ClearAllPoints()
			self.Huella:SetPoint("BOTTOM", self, "BOTTOMLEFT", 6 + (ANCHO - 12) * parte, 4)
		end
	end))
	-- (los nombres de antes, para quien ya los leía)
	f.Title, f.Kicker, f.When, f.Badge, f.Paw, f.Ring, f.Glyph = f.Titulo, f.Sobre, f.Cuando, f.Insignia, f.Huella, f.Aro, f.Lobo
	f:Hide()
	tarjeta = f
	Av.banner = f
	return f
end

-- Nada se ve con Alfa escondido (y nada espera a que vuelva).
local function mostrarTarjeta(f, seg)
	if B.Oculto() then return end
	acomodar(f)
	f.alfaTotal = seg > 0 and seg or 1
	f.alfaHasta = GetTime() + seg
	f.alfaVisto, f.alfaPixel = nil, nil
	local estaba = f:IsShown()
	f:Show()
	local K = kit()
	if not estaba and K and K.Animar then K.Animar(f, "alpha", 0, 1, K.ANIM and K.ANIM.rapido or 0.12) end
end

function Av.Tarjeta(titulo, formato, seg, kind)
	local K = kit()
	if not (K and K.Caja and K.Texto) then return false end
	local f = tarjeta or armar(K)
	f.alfaNota, f.alfaKind = false, kind
	f.Sobre:SetText(Tx(SOBRE))

	f.Titulo:SetText(titulo)
	f.alfaFormato, f.alfaQueda = formato, QUEDA
	f.Cuando:SetText(format(formato, Av.Cuenta(seg)))
	mostrarTarjeta(f, seg)
	return true
end

-- Una nota de Alfa en la misma tarjeta: el emblema, un título y una línea fija.
function Av.Nota(titulo, linea, seg)
	local K = kit()
	if not (K and K.Caja and K.Texto) then return end
	local f = tarjeta or armar(K)
	f.alfaNota = true
	f.Titulo:SetText(titulo)
	f.alfaFormato, f.alfaQueda = nil, 0
	f.Cuando:SetText(linea)
	mostrarTarjeta(f, seg or 6)
end

function Av.QuitarNota()
	if tarjeta and tarjeta.alfaNota and tarjeta:IsShown() then tarjeta:Hide() end
end

B.Escuchar("ALFA_HIDDEN", function(oculto)
	if oculto and tarjeta and tarjeta:IsShown() then tarjeta:Hide() end
end)

---------------------------------------------------------------------------
-- El anuncio grande (Kit/Anuncio.lua): el estilo de cada transporte, su
-- sonido cuando de verdad sale, caduca al pasar la llegada y, con menos de
-- 10 s, sale enseguida y chico. -> true (salió) | "nada" (ese anuncio está
-- apagado, o estás en calma: ni tarjeta ni sonido) | false (que salga la tarjeta)
---------------------------------------------------------------------------
function Av.Anuncio(titulo, formato, seg, kind, sonido)
	local K, N = kit()
	if not (K and K.Anuncio) then return false end
	local estilo = ESTILO[kind] or "barco"
	if B.Ajuste("bienvenida.anuncios") == false then return false end
	if B.Ajuste("anuncios." .. estilo) == false then return "nada" end
	if N and N.EnCalma and N.EnCalma() then return "nada" end
	if K.AnuncioPrendido and not K.AnuncioPrendido(estilo) then return false end
	seg = seg or 6
	local hasta = GetTime() + seg
	local pronto = seg < 10
	return K.Anuncio({ sobre = Tx(SOBRE), titulo = titulo, estilo = estilo, prioridad = 1, clave = "viaje",
		segundos = min(8, max(4, seg)), chico = pronto or nil, ya = pronto or nil,
		caduca = hasta, sonido = sonido or false,
		cuenta = { hasta = hasta, formato = formato, final = Tx(LLEGO) } }) and true or false
end

-- El anuncio o, si no sale, la tarjeta. -> true si salió el anuncio (él toca el sonido)
local function mostrar(titulo, formato, seg, kind, sonido)
	local a = Av.Anuncio(titulo, formato, seg, kind, sonido)
	if a == true then return true end
	if a == "nada" then return "nada" end
	Av.Tarjeta(titulo, formato, seg, kind)
	return false
end

---------------------------------------------------------------------------
-- Revisar (una vez por segundo mientras hay destino, V.AlRepaso, y con cada
-- horario nuevo que llega)
---------------------------------------------------------------------------
local avisado = {} -- [visita] = GetTime() de su aviso

local function sonar(kind)
	if not B.Ajuste("nav.alertSound") then return nil end
	return function() B.Sonido(SONIDO[kind], "Master") end
end

local function avisar(visita, kind, titulo, formato, seg)
	local ahora = GetTime()
	local antes = avisado[visita]
	if antes and ahora - antes < REPITE then return false end
	avisado[visita] = ahora
	local sonido = sonar(kind)
	local salio = B.Ajuste("nav.alertBanner") and mostrar(titulo, formato, seg, kind, sonido) or false
	if sonido and salio == false then sonido() end
	if B.Ajuste("nav.alertFlash") and FlashClientIcon then FlashClientIcon() end
	B.Emitir("NAV_TRANSIT_ALERT", kind, titulo, seg)
	return true
end

local function yardas(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 or not (x1 and y1 and x2 and y2) then return math.huge end
	local dx, dy = x1 - x2, y1 - y2
	return sqrt(dx * dx + dy * dy)
end

-- El tramo de ahora, si es un barco, un zepelín o el tranvía.
local function tramoDeViaje()
	if not V.Tramos then return nil end
	local tramos, i = V.Tramos()
	local t = type(tramos) == "table" and i and tramos[i]
	if t and VIENE[t.kind] then return t end
	return nil
end

function Av.Revisar()
	if not B.Ajuste("nav.alerts") or not B.GuiaVisible() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	local X = V.Horarios and V.Horarios()
	if type(X) ~= "table" then return false end
	local ahora = X.Now()

	-- A bordo: antes de bajar.
	local va = X.Riding and X.Riding(ahora)
	if type(va) == "table" then
		if VIENE[va.kind] and va.dock and Av.Toca(va.arriveIn, A_BORDO) then
			local _, N = kit()
			local Z = N and N.Zonas
			if Z and Z.Llegando then B.Intentar("barcos.zonasLlegando", Z.Llegando, va.kind, va.dock, va.arriveIn) end
			return avisar(tostring(va.route) .. ":" .. va.dock, va.kind, va.dock, Tx(ABORDO[va.kind] or ABORDO.boat), va.arriveIn)
		end
		return false
	end

	-- Esperando en el muelle: antes de que llegue (solo con la salida medida).
	local t = tramoDeViaje()
	if not (t and t.from) then return false end
	local Cl = B.Cliente
	local pc, px, py
	if Cl and Cl.PosicionJugador then pc, px, py = Cl.PosicionJugador() end
	if not pc or yardas(pc, px, py, t.from.c, t.from.wx, t.from.wy) > ESPERA_RADIO then return false end
	local id = type(t.transport) == "table" and t.transport.id or t.transport
	if not id then return false end
	local llega, _, medido = X.NextArrival(t.kind, id, ahora, t.side)
	if not medido or not llega or llega <= 0 or not Av.Toca(llega, EN_MUELLE) then return false end
	local a = t.to and V.NombreLugar(t.to) or ""
	return avisar(tostring(id) .. ":" .. tostring(t.side or "?"), t.kind, format(Tx(VIENE[t.kind]), a),
		Tx("Prepárate: llega en %s"), llega)
end

if V.AlRepaso then V.AlRepaso(function() Av.Revisar() end) end
B.Escuchar("NAV_TRANSIT", function() Av.Revisar() end)

-- Una muestra (Ajustes: «Probar»): cualquiera de los tres.
function Av.Muestra(kind, lugar)
	kind = VIENE[kind] and kind or "boat"
	local sonido = sonar(kind)
	local salio = mostrar(format(Tx(VIENE[kind]), lugar or Tx("Puerto de Menethil")), Tx("Prepárate: llega en %s"), EN_MUELLE, kind, sonido)
	if sonido and salio == false then sonido() end
end

-- Los nombres de antes.
Av.Due, Av.Countdown, Av.Check, Av.ShowSample = Av.Toca, Av.Cuenta, Av.Revisar, Av.Muestra
Av.ShowNotice, Av.HideNotice, Av.Anuncio = Av.Nota, Av.QuitarNota, Av.Anuncio
Av.ShowBanner = function(titulo, formato, seg, kind, sonido) return mostrar(titulo, formato, seg, kind, sonido) == true end

---------------------------------------------------------------------------
-- Ajustes: Guía > Flecha y rutas > Por el camino, y el interruptor también
-- en Comodidades > Viaje > Por el camino (un mismo ajuste; cada página con su
-- control). Las páginas, pestañas y secciones con los nombres que usa la
-- ventana de ajustes (B.Traducir); los controles, con los textos de Alfa.
---------------------------------------------------------------------------
if B.Pagina then
	local function nombre(k) return (B.Traducir and B.Traducir(k)) or k end
	local function apagado() return not B.Ajuste("nav.alerts") end
	local function interruptor()
		return { kind = "toggle", key = "nav.alerts", label = Tx("Avisos de transporte"),
			search = "barco, zepelín, tranvía, transporte, salida, llegada, aviso, boat, ship, zeppelin, tram",
			help = Tx("Antes de que llegue tu barco, zepelín o tranvía: 30 segundos antes en el muelle y 20 antes de bajar. Nunca para elevadores ni en combate.") }
	end
	local ok, err = B.Pagina({
		page = nombre("Guide"), tab = nombre("Arrow & routes"), section = nombre("Along the route"),
		controls = {
			interruptor(),
			{ kind = "toggle", key = "nav.alertBanner", label = Tx("Enseñar el aviso en pantalla"), disabled = apagado,
				help = Tx("Un anuncio arriba con la cuenta hasta que llega. Un clic lo cierra.") },
			{ kind = "toggle", key = "nav.alertSound", label = Tx("Tocar el sonido del transporte"), disabled = apagado,
				help = Tx("La campana del barco, la bocina del zepelín o el tranvía, por el canal Maestro: lo oyes con el juego en segundo plano.") },
			{ kind = "toggle", key = "nav.alertFlash", label = Tx("Hacer parpadear el ícono del juego"), disabled = apagado,
				help = Tx("El ícono del juego parpadea en la barra de tareas mientras juegas en segundo plano.") },
			{ kind = "button", button = Tx("Probar"), label = Tx("Ver un aviso de muestra"), disabled = apagado,
				help = Tx("Ves el aviso y oyes la campana del barco."),
				onClick = function() Av.Muestra() end },
		},
	})
	if not ok and geterrorhandler then geterrorhandler()(err) end
	ok, err = B.Pagina({ page = nombre("Quality of Life"), tab = nombre("Travel"), section = nombre("Along the route"), controls = { interruptor() } })
	if not ok and geterrorhandler then geterrorhandler()(err) end
end
