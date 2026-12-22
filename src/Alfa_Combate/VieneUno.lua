-- Alfa - Combate: «Viene uno más» (1.8.2, mejora 12). toxic3000 / La Jauría. GPL-3.0.
--
-- Muchas caídas yendo solo son jalar a uno y que lleguen tres. En pelea, si un
-- enemigo NUEVO entra a tu lista de amenaza después del jalón (ya va por ti), un
-- pulso discreto en el borde de la pantalla y un sonido corto. Una vez por enemigo.
-- Cómo se sabe (sin adivinar): el juego avisa UNIT_THREAT_LIST_UPDATE y
-- NAME_PLATE_UNIT_ADDED por cada placa de nombre; UnitThreatSituation("player", placa)
-- deja de ser nil cuando ese enemigo te tiene en su lista. Lo que llega en los
-- primeros Vu.GRACIA s es tu jalón; tu objetivo (lo que buscaste tú) no cuenta.
-- Reglas:
--   * Si el juego da la amenaza en secreto (SecretWhenUnitThreatStateRestricted), no
--     se adivina: no suena, y se cuenta en la sonda (N.DatosPersonaje("combate").vieneUno =
--     { legible, secreto, avisos }), que dice en /alfa confirmar y en tools/leer_juego.py
--     si el juego deja hacerlo en el mundo.
--   * Solo en el mundo: dentro de cualquier instancia va apagado (en una mazmorra
--     siempre llegan más y para eso está el tanque).
--   * Sin placas de nombre de enemigos el juego no da unidad para el que llega: no hay aviso.
--   * El borde se arma al cargar (fuera de pelea), no toma el ratón (K.SinRaton) y solo
--     dibuja: nada seguro, nada pesado. Como mucho un aviso cada Vu.ENTRE s y Vu.TOPE por pelea.
--   * Ajuste combate.vieneUno (sí).
--
--   Vu.Mirar(unidad)   Vu.Pulso()   Vu.Marco() -> el borde   Vu.Empieza()   Vu.Termina()

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Vu = {}
M.VieneUno = Vu

local type, rawget, pcall, ipairs, min, max = type, rawget, pcall, ipairs, math.min, math.max

M.AJUSTES.vieneUno = true

Vu.GRACIA = 2.5   -- s desde que empieza la pelea: lo que entra en ese rato es tu jalón
Vu.ENTRE = 3      -- s entre un aviso y otro, como mucho
Vu.TOPE = 5       -- avisos por pelea, como mucho
Vu.PLACAS = 40    -- placas que se miran al cerrar el jalón
Vu.GROSOR = 18    -- px del borde
-- 1.9.1 (5): uno, dos, tres o más que llegaron en esta pelea: el borde crece y se nota más (el sonido, uno solo).
Vu.NIVELES = { { 18, 0.45 }, { 32, 0.65 }, { 48, 0.85 } }

local function ahora() return GetTime and GetTime() or 0 end

local function sonda()
	local d = N.DatosPersonaje(M.ID)
	if type(d.vieneUno) ~= "table" then d.vieneUno = { legible = 0, secreto = 0, avisos = 0 } end
	return d.vieneUno
end

-- ¿Dentro de una instancia (mazmorra, banda, campo de batalla)? Ahí va apagado.
local function enInstancia()
	local f = rawget(_G, "IsInInstance")
	if type(f) ~= "function" then return false end
	local si, tipo = M.Llamar(f)
	si, tipo = M.Legible(si), M.Legible(tipo)
	return si == true and tipo ~= "none"
end

local PROPIAS = { target = true, focus = true, mouseover = true, softenemy = true }
local function deEnemigo(u)
	if type(u) ~= "string" or M.Secreto(u) then return false end
	return u:find("^nameplate%d") ~= nil or PROPIAS[u] == true
end

-- ¿Ese enemigo va por ti (te tiene en su lista)? -> true | false | "secreto"
local function vaPorTi(u)
	if M.Legible(M.Llamar(UnitExists, u)) ~= true then return false end
	local ataca = M.Llamar(UnitCanAttack, "player", u)
	if M.Secreto(ataca) then return "secreto" end
	if ataca ~= true then return false end
	if M.Legible(M.Llamar(UnitIsDead, u)) == true then return false end
	local f = rawget(_G, "UnitThreatSituation")
	if type(f) ~= "function" then return false end
	local s = M.Llamar(f, "player", u)
	if M.Secreto(s) then return "secreto" end
	return s ~= nil
end

local function guid(u) return M.Legible(M.Llamar(UnitGUID, u)) end

---------------------------------------------------------------------------
-- El borde
---------------------------------------------------------------------------
local marco, ag
local lados = {}
local function armar()
	if marco then return marco end
	marco = CreateFrame("Frame", "AlfaCombateVieneUno", UIParent)
	marco:SetAllPoints(UIParent)
	marco:SetFrameStrata("BACKGROUND")
	if marco.EnableMouse then marco:EnableMouse(false) end
	if K.SinRaton then K.SinRaton(marco, "AlfaCombateVieneUno") end
	local r, g, b = 0.9, 0.25, 0.2
	if K.Color then
		local ok, cr, cg, cb = pcall(K.Color, "peligro")
		if ok and cr then r, g, b = cr, cg, cb end
	end
	local function borde(p1, p2, ancho, alto)
		local t = marco:CreateTexture(nil, "BACKGROUND")
		t:SetColorTexture(r, g, b, 0.45)
		t:SetPoint(p1)
		t:SetPoint(p2)
		if ancho then t:SetWidth(ancho) end
		if alto then t:SetHeight(alto) end
		lados[#lados + 1] = { t = t, ancho = ancho ~= nil, c = { r, g, b } }
		return t
	end
	borde("TOPLEFT", "TOPRIGHT", nil, Vu.GROSOR)
	borde("BOTTOMLEFT", "BOTTOMRIGHT", nil, Vu.GROSOR)
	borde("TOPLEFT", "BOTTOMLEFT", Vu.GROSOR, nil)
	borde("TOPRIGHT", "BOTTOMRIGHT", Vu.GROSOR, nil)
	marco:SetAlpha(0)
	marco:Hide()
	ag = marco:CreateAnimationGroup()
	local sube = ag:CreateAnimation("Alpha")
	sube:SetFromAlpha(0) sube:SetToAlpha(1) sube:SetDuration(0.15) sube:SetOrder(1)
	local baja = ag:CreateAnimation("Alpha")
	baja:SetFromAlpha(1) baja:SetToAlpha(0) baja:SetDuration(0.9) baja:SetOrder(2)
	ag:SetScript("OnFinished", function() marco:SetAlpha(0) marco:Hide() end)
	return marco
end
function Vu.Marco() return armar() end

function Vu.Pulso(cuantos, callado)
	local f = armar()
	local nv = Vu.NIVELES[min(max(cuantos or 1, 1), #Vu.NIVELES)]
	for _, l in ipairs(lados) do
		if l.ancho then l.t:SetWidth(nv[1]) else l.t:SetHeight(nv[1]) end
		l.t:SetColorTexture(l.c[1], l.c[2], l.c[3], nv[2])
	end
	f:Show()
	if ag and ag:IsPlaying() then ag:Stop() end
	if not (ag and K.Latir and K.Latir(ag, true)) then
		-- (con «menos movimiento»: el borde quieto un momento)
		f:SetAlpha(0.7)
		N.Despues(0.8, function() f:SetAlpha(0) f:Hide() end)
	end
	if M.Sonar and not callado then M.Sonar("RAID_WARNING", 8959) end
end

---------------------------------------------------------------------------
-- La pelea
---------------------------------------------------------------------------
local pelea -- { inicio, vistos = { id = true }, avisos, ultimo }

local function conocer(u)
	if not pelea then return end
	local id = guid(u) or u
	pelea.vistos[id] = true
end

function Vu.Empieza()
	pelea = nil
	if not M.Opt("vieneUno") or enInstancia() then return end
	pelea = { inicio = ahora(), vistos = {}, avisos = 0 }
	conocer("target")
	-- Al cerrar el jalón: lo que ya va por ti en las placas también es parte de él.
	N.Una("combate.vieneUno", Vu.GRACIA - 0.2, function()
		if not pelea then return end
		for i = 1, Vu.PLACAS do
			local u = "nameplate" .. i
			if vaPorTi(u) == true then conocer(u) end
		end
	end)
end

function Vu.Termina() pelea = nil end

function Vu.Mirar(u)
	if not pelea or not deEnemigo(u) then return end
	if not M.Opt("vieneUno") or enInstancia() then return end
	local va = vaPorTi(u)
	local s = sonda()
	if va == "secreto" then s.secreto = (s.secreto or 0) + 1 return end
	if va ~= true then return end
	s.legible = (s.legible or 0) + 1
	local id = guid(u) or u
	if pelea.vistos[id] then return end
	pelea.vistos[id] = true
	local t = ahora()
	if t - pelea.inicio < Vu.GRACIA then return end
	-- (el que buscaste tú no es sorpresa)
	if u == "target" or (guid("target") ~= nil and guid("target") == id) then return end
	-- (dos juntos: el segundo no espera los Vu.ENTRE s si sube de nivel, que es lo que decide si te vas)
	pelea.llegaron = (pelea.llegaron or 0) + 1
	local nivel = min(pelea.llegaron, #Vu.NIVELES)
	if pelea.avisos >= Vu.TOPE or (t - (pelea.ultimo or -100) < Vu.ENTRE and nivel <= (pelea.nivel or 0)) then return end
	pelea.nivel = nivel
	-- (si sube antes de los Vu.ENTRE s, solo crece el borde: el sonido no se repite)
	local callado = t - (pelea.sono or -100) < Vu.ENTRE
	if not callado then pelea.sono = t end
	pelea.avisos, pelea.ultimo = pelea.avisos + 1, t
	s.avisos = (s.avisos or 0) + 1
	Vu.Pulso(nivel, callado)
end

N.Evento("PLAYER_REGEN_DISABLED", function() K.Llamar(Vu.Empieza) end)
N.Evento("PLAYER_REGEN_ENABLED", function() Vu.Termina() end)
N.Evento("PLAYER_TARGET_CHANGED", function() if pelea then conocer("target") end end)
for _, ev in ipairs({ "UNIT_THREAT_LIST_UPDATE", "NAME_PLATE_UNIT_ADDED" }) do
	N.Evento(ev, function(_, u) if pelea then K.Llamar(Vu.Mirar, u) end end)
end

-- El borde se arma al entrar (fuera de pelea).
N.AlConectar(function() armar() end)

-- /alfa confirmar: ¿el juego deja ver en el mundo, en pelea, a los que llegan? (callada: sale cuando la sonda ya lo vio)
N.AlConectar(function()
	if not N.PorProbar then return end
	N.PorProbar({ id = "combate.vieneUno", modulo = M.ID, orden = 72, callado = true,
		titulo = L["¿Alfa ve a los enemigos que llegan a la pelea?"],
		paso = L["Yendo solo en el mundo, con las placas de nombre de enemigos prendidas, pelea con uno y deja que llegue otro."],
		hecho = function()
			local s = N.DatosPersonaje(M.ID).vieneUno
			if type(s) ~= "table" then return nil end
			if (s.avisos or 0) > 0 then return "si", L["Avisó cuando llegó uno más."] end
			if (s.secreto or 0) >= 10 and (s.legible or 0) == 0 then return "no", L["El juego da la amenaza en secreto: no se puede saber quién llega."] end
			return nil
		end })
end)
