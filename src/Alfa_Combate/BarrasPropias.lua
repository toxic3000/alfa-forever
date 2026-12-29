-- Alfa - Combate: tu recurso y tu lanzamiento, en barras propias (1.9.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos barras chicas para el centro de la pantalla, cada una con su ajuste. Apagadas de fábrica: el juego ya trae las
-- suyas y Alfa no las quita. Se mueven con «Mover marcos» y con «Acomodar la pantalla», como todo lo de Combate.
--   * Tu recurso (combate.barraRecurso): maná, ira o energía con su número; para el pícaro, y el druida en forma de gato,
--     cinco casillas con los puntos de combo. Se ve al pelear y, más clara, con un enemigo elegido.
--   * Tu lanzamiento (combate.barraLanzar): el hechizo y lo que falta. Lo canalizado se vacía. Si un golpe lo retrasa,
--     cuánto («+0.5»); si lo cortan, se pone roja y lo dice. La orilla clara es tu latencia: ahí ya puedes pedir el
--     siguiente.
-- Valores secretos: en pelea el juego puede esconder el recurso, los puntos o los tiempos. Lo escondido se pasa tal cual a
-- la barra y al texto, que lo aceptan (StatusBar:SetValue y SetMinMaxValues, FontString:SetText); aquí nunca se compara ni
-- se resta. Cada casilla de combo es una barra que va de i-1 a i: se llena sola con el valor escondido.
-- Los puntos van en tu objetivo, como en el juego: GetComboPoints("player", "target") y COMBO_TARGET_CHANGED.
-- Nada recibe el ratón y nada corre por cuadro si no estás lanzando.

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local B = {}
M.BarrasPropias = B

local type, pairs, ipairs, rawget, max, min, floor, format, abs = type, pairs, ipairs, rawget, math.max, math.min, math.floor, string.format, math.abs

M.AJUSTES.barraRecurso = false
M.AJUSTES.barraLanzar = false

local ANCHO, GAP, COMBO, PUNTOS = 200, 3, 6, 5
local CORTADO = 0.8      -- s que se queda «Interrumpido»
local LATENCIA_MAX = 0.4 -- s: más que eso la orilla ya no ayuda
-- (los mismos tonos de los marcos de grupo: Alfa_Curacion/Marcos.lua)
local COLOR = { MANA = { 0.25, 0.5, 0.95 }, RAGE = { 0.85, 0.24, 0.2 }, ENERGY = { 0.93, 0.8, 0.27 }, FOCUS = { 0.92, 0.55, 0.26 } }
local COLOR_NUM = { [0] = "MANA", [1] = "RAGE", [2] = "FOCUS", [3] = "ENERGY" }

local function numero(v) v = M.Legible(v) return type(v) == "number" and v or nil end
local function hay(v) return M.Secreto(v) or v ~= nil end -- (un secreto es «algo»; nunca se compara)
local function alto() return max(14, K.Tamano("pequeno") + 4) end -- (con la letra grande, la barra crece)

local function barra(padre)
	local b = CreateFrame("StatusBar", nil, padre)
	b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	b:SetMinMaxValues(0, 1)
	b:SetValue(0)
	b.Pista = K.Plano(b, "hundido", "BACKGROUND", 0)
	b.Pista:SetAllPoints(b)
	return b
end
-- Lo que está sobre el relleno: blanco con sombra (se lee sobre cualquier color).
local function letra(b, lado)
	local t = K.Texto(b, "pequeno", "texto")
	t:SetPoint(lado, b, lado, lado == "LEFT" and 6 or lado == "RIGHT" and -6 or 0, 0)
	t:SetTextColor(1, 1, 1, 1)
	t:SetShadowColor(0, 0, 0, 0.9)
	t:SetShadowOffset(1, -1)
	return t
end

---------------------------------------------------------------------------
-- Tu recurso y tus puntos de combo
---------------------------------------------------------------------------
local r

local function crearRecurso()
	if r then return r end
	r = M.Marco("Recurso", L["Tu recurso"], ANCHO, 14 + GAP + COMBO, { "CENTER", "CENTER", 0, -46 })
	r.Barra = barra(r)
	r.Barra:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Barra:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
	r.Texto = letra(r.Barra, "CENTER")
	r.Puntos = {}
	local w = (ANCHO - GAP * (PUNTOS - 1)) / PUNTOS
	for i = 1, PUNTOS do
		local p = barra(r)
		p:SetSize(w, COMBO)
		p:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", (i - 1) * (w + GAP), 0)
		p:SetMinMaxValues(i - 1, i)
		r.Puntos[i] = p
	end
	r:Hide()
	return r
end

-- -> tipo del cliente (número, tal cual), su clave legible | nil
local function tipoRecurso()
	local n, clave = M.Llamar(rawget(_G, "UnitPowerType"), "player")
	clave = M.Legible(clave)
	return n, type(clave) == "string" and clave or COLOR_NUM[numero(n) or -1]
end

-- Tus puntos, tal cual los da el juego (quizá escondidos) | nil
local function puntos()
	local v = M.Llamar(rawget(_G, "GetComboPoints"), "player", "target")
	if hay(v) then return v end
	return (M.Llamar(rawget(_G, "UnitPower"), "player", 4))
end

function B.PintarRecurso()
	if not (r and r:IsShown()) then return end
	local tipo, clave = tipoRecurso()
	local v, tope
	if hay(tipo) then
		v, tope = M.Llamar(rawget(_G, "UnitPower"), "player", tipo), M.Llamar(rawget(_G, "UnitPowerMax"), "player", tipo)
	end
	local prueba = M.Desbloqueado() and not hay(v)
	if prueba then v, tope = 60, 100 end
	if hay(v) and hay(tope) then
		r.Barra:SetMinMaxValues(0, tope)
		r.Barra:SetValue(v)
		K.Escribir(r.Texto, v)
	end
	if clave ~= r.alfaTipo or not r.alfaPinto then
		r.alfaTipo, r.alfaPinto = clave, true
		local c = COLOR[clave or ""] or COLOR.MANA
		r.Barra:SetStatusBarColor(c[1], c[2], c[3], 1)
	end
	local clase = M.Clase()
	local combo = clase == "ROGUE" or (clase == "DRUID" and clave == "ENERGY")
	local n = combo and puntos() or nil
	if combo and M.Desbloqueado() then n = 3 end
	combo = combo and hay(n)
	if combo ~= r.alfaCombo then
		r.alfaCombo = combo
		for _, p in ipairs(r.Puntos) do p:SetShown(combo) end
	end
	if not combo then return end
	local lleno = numero(n) == PUNTOS -- (escondido: sin el color de «ya son cinco», pero se llenan igual)
	for _, p in ipairs(r.Puntos) do
		p:SetValue(n)
		if p.alfaLleno ~= lleno then
			p.alfaLleno = lleno
			p:SetStatusBarColor(K.Color(lleno and "peligro" or "aviso"))
		end
	end
end

local function verRecurso()
	local peleando = M.enPelea or M.EnCombate()
	local si = M.Opt("barraRecurso") and (M.Desbloqueado() or peleando or M.HayEnemigo())
	if not si then
		if r then r:Hide() end
		return
	end
	crearRecurso()
	local h = alto()
	r:SetHeight(h + GAP + COMBO)
	r.Barra:SetHeight(h)
	r:SetAlpha((peleando or M.Desbloqueado()) and 1 or max(0.15, min(1, numero(M.Opt("alfaFuera")) or 0.45)))
	r:Show()
	B.PintarRecurso()
end
B.VerRecurso = verRecurso

---------------------------------------------------------------------------
-- Tu lanzamiento
---------------------------------------------------------------------------
local c
local e = {} -- lo que corre: { que = "lanza" | "canal" | "cortado", ini, fin (ms, tal cual), dura, fin1 (el primero), hasta }
local ultimo -- { nombre, icono, en }: lo último que lanzaste (el aviso de corte puede llegar después del fin)

local function crearLanzar()
	if c then return c end
	c = M.Marco("Lanzar", L["Tu lanzamiento"], ANCHO, 16, { "CENTER", "CENTER", 0, -22 })
	c.Icono = c:CreateTexture(nil, "ARTWORK")
	c.Icono:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	c.Barra = barra(c)
	c.Barra:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
	c.Orilla = K.Plano(c.Barra, "texto", "ARTWORK", 3) -- tu latencia
	c.Orilla:SetAlpha(0.35)
	c.Orilla:Hide()
	c.Falta = letra(c.Barra, "RIGHT")
	c.Nombre = letra(c.Barra, "LEFT")
	c.Nombre:SetJustifyH("LEFT")
	c.Nombre:SetWordWrap(false)
	c.Nombre:SetPoint("RIGHT", c.Falta, "LEFT", -4, 0)
	c:Hide()
	return c
end

local function tono(que)
	if que == c.alfaTono then return end
	c.alfaTono = que
	c.Barra:SetStatusBarColor(K.Color(que == "cortado" and "peligro" or que == "canal" and "exito" or "acento"))
end

local function latencia()
	local _, _, casa, mundo = M.Llamar(rawget(_G, "GetNetStats"))
	local v = numero(mundo)
	if not v or v <= 0 then v = numero(casa) end
	return v and min(LATENCIA_MAX, v / 1000) or 0
end

local function orilla()
	local seg = e.dura and latencia() or 0
	local ancho = seg > 0 and floor(c.Barra:GetWidth() * min(1, seg / e.dura) + 0.5) or 0
	c.Orilla:SetShown(ancho >= 1)
	if ancho < 1 then return end
	-- (lo que se lanza acaba a la derecha; lo que se canaliza se vacía hacia la izquierda)
	local lado = e.que == "canal" and "LEFT" or "RIGHT"
	c.Orilla:ClearAllPoints()
	c.Orilla:SetPoint("TOP" .. lado, c.Barra, "TOP" .. lado, 0, 0)
	c.Orilla:SetPoint("BOTTOM" .. lado, c.Barra, "BOTTOM" .. lado, 0, 0)
	c.Orilla:SetWidth(ancho)
end

local alCorrer, correrMedido

local function esconder()
	e = {}
	if not c then return end
	c:SetScript("OnUpdate", nil)
	c:Hide()
end

local function vestir(nombre, icono)
	local h = alto() + 2
	c:SetHeight(h)
	c.Icono:SetSize(h, h)
	c.Barra:SetSize(ANCHO - h - 2, h)
	K.Escribir(c.Nombre, nombre)
	c.Icono:SetTexture(icono)
end

-- Lo que lanzas o canalizas ahora mismo: pone la barra o, si no hay nada, false.
-- sigue: es lo mismo que ya corría (un retraso): se compara con cuándo iba a acabar.
function B.Leer(sigue)
	local que, nombre, icono, ini, fin = "lanza", nil, nil, nil, nil
	local n, _, t, a, z, _, guid = M.Llamar(rawget(_G, "UnitCastingInfo"), "player")
	if not hay(n) then
		que, guid = "canal", nil
		n, _, t, a, z = M.Llamar(rawget(_G, "UnitChannelInfo"), "player")
	end
	nombre, icono, ini, fin = n, t, a, z
	if not (hay(nombre) and hay(ini) and hay(fin)) then return false end
	crearLanzar()
	local a1, z1 = numero(ini), numero(fin)
	local antes = sigue and e.que == que and e.fin1 or nil
	e = { que = que, ini = ini, fin = fin, dura = a1 and z1 and z1 > a1 and (z1 - a1) / 1000 or nil, fin1 = antes or z1, leido = GetTime(), guid = M.Legible(guid) }
	ultimo = { nombre = nombre, icono = icono }
	vestir(nombre, icono)
	tono(que)
	if que == "canal" and e.dura then c.Barra:SetMinMaxValues(0, z1 - a1) else c.Barra:SetMinMaxValues(ini, fin) end
	-- «+0.5»: cuánto te lo retrasaron (o «-1.0», lo que se comió de lo canalizado)
	local mas = z1 and e.fin1 and (z1 - e.fin1) / 1000 or 0
	e.extra = abs(mas) >= 0.05 and format("%+.1f  ", mas) or ""
	e.decimas = nil
	c.Falta:SetText("")
	orilla()
	c:SetAlpha(1)
	c:Show()
	c:SetScript("OnUpdate", correrMedido)
	alCorrer(c)
	return true
end

alCorrer = function(self)
	local ahora = GetTime()
	if e.que == "cortado" then
		if ahora >= e.hasta then esconder() end
		return
	end
	if e.dura then
		local resta = e.fin / 1000 - ahora
		self.Barra:SetValue(e.que == "canal" and max(0, resta * 1000) or ahora * 1000)
		local d = floor(max(0, resta) * 10 + 0.5)
		if d ~= e.decimas then
			e.decimas = d
			self.Falta:SetText(e.extra .. format("%.1f", d / 10))
		end
		-- (ya acabó y el juego no lo dijo: se vuelve a preguntar)
		if resta < -0.4 and ahora - e.leido > 0.3 and not B.Leer() then esconder() end
	else
		-- Tiempos escondidos: la barra avanza sola y no hay número.
		self.Barra:SetValue(ahora * 1000)
		if ahora - e.leido > 0.5 and not B.Leer(true) then esconder() end
	end
end
correrMedido = N.Medir(alCorrer, "OnUpdate Combate: tu lanzamiento")

local function cortado()
	if not ultimo then return end
	crearLanzar()
	e = { que = "cortado", hasta = GetTime() + CORTADO }
	vestir(ultimo.nombre, ultimo.icono)
	K.Escribir(c.Nombre, L["Interrumpido"])
	tono("cortado")
	c.Barra:SetMinMaxValues(0, 1)
	c.Barra:SetValue(1)
	c.Falta:SetText("")
	c.Orilla:Hide()
	c:Show()
	c:SetScript("OnUpdate", correrMedido)
	ultimo = nil
end

-- Terminó (o se cortó) algo: si ya vas en otra cosa, esa; si no, fuera (el rojo se queda su rato).
local function acabo()
	if B.Leer() then return end
	if e.que ~= "cortado" then
		if ultimo then ultimo.en = GetTime() end
		esconder()
	end
end

local AL = {
	UNIT_SPELLCAST_START = function() B.Leer() end,
	UNIT_SPELLCAST_CHANNEL_START = function() B.Leer() end,
	UNIT_SPELLCAST_DELAYED = function() B.Leer(true) end,
	UNIT_SPELLCAST_CHANNEL_UPDATE = function() B.Leer(true) end,
	UNIT_SPELLCAST_STOP = acabo,
	UNIT_SPELLCAST_FAILED = function() if e.que and e.que ~= "cortado" then acabo() end end, -- (otra tecla no la quita: se pregunta)
	-- (el juego puede avisar del corte antes o después del fin, y con el hechizo aún puesto: se reconoce por su número)
	UNIT_SPELLCAST_INTERRUPTED = function(_, guid)
		guid = M.Legible(guid)
		if e.que == "lanza" and guid ~= nil and guid == e.guid then return cortado() end
		if B.Leer(true) then return end
		if e.que == "cortado" or (ultimo and ultimo.en and GetTime() - ultimo.en > 0.5) then return end
		cortado()
	end,
	-- Lo canalizado: solo es corte si el juego dice quién lo cortó (soltarlo antes, o pescar, no lo es).
	UNIT_SPELLCAST_CHANNEL_STOP = function(_, _, _, quien)
		quien = M.Legible(quien)
		if type(quien) == "string" and quien ~= "" and not B.Leer(true) then return cortado() end
		acabo()
	end,
}

local function verLanzar()
	if not M.Opt("barraLanzar") then return esconder() end
	if B.Leer(true) then return end
	if e.que == "cortado" then return end
	if not M.Desbloqueado() then return esconder() end
	crearLanzar()
	c:SetScript("OnUpdate", nil)
	e = { que = "lanza", dura = 2.5 }
	vestir(L["Tu lanzamiento"], K.Lobo("normal"))
	tono("lanza")
	c.Barra:SetMinMaxValues(0, 1)
	c.Barra:SetValue(0.6)
	c.Falta:SetText("1.0")
	orilla()
	c:Show()
end
B.VerLanzar = verLanzar

---------------------------------------------------------------------------
-- Lo que se escucha: solo con su ajuste prendido
---------------------------------------------------------------------------
local oyeR, oyeL

local function escuchar(marco, si, unidad, sueltos, fn)
	if si == (marco ~= nil and marco.alfaOye == true) then return marco end
	if not marco then
		marco = CreateFrame("Frame")
		marco:SetScript("OnEvent", N.Medir(function(_, ev, ...) K.Llamar(fn, ev, ...) end, "eventos Combate: barras propias"))
	end
	marco.alfaOye = si
	if si then
		for _, ev in ipairs(unidad) do M.Llamar(marco.RegisterUnitEvent, marco, ev, "player") end
		for _, ev in ipairs(sueltos) do M.Llamar(marco.RegisterEvent, marco, ev) end
	else
		marco:UnregisterAllEvents()
	end
	return marco
end

local DE_LANZAR = {}
for ev in pairs(AL) do DE_LANZAR[#DE_LANZAR + 1] = ev end

function B.Ver()
	oyeR = escuchar(oyeR, M.Opt("barraRecurso") == true, { "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" },
		{ "PLAYER_TARGET_CHANGED", "COMBO_TARGET_CHANGED" }, function(ev)
			if ev == "PLAYER_TARGET_CHANGED" then verRecurso() else B.PintarRecurso() end
		end)
	oyeL = escuchar(oyeL, M.Opt("barraLanzar") == true, DE_LANZAR, {}, function(ev, ...) AL[ev](...) end)
	verRecurso()
	verLanzar()
end

N.AlConectar(function()
	M.Ensenar({ id = "combate.barrasPropias", icono = "ic-reloj",
		pregunta = L["¿Puedo ver mi energía o mi lanzamiento cerca del centro?"],
		respuesta = L["Sí. En Combate, «Más ajustes», prende «Tu recurso en una barra» o «Tu lanzamiento en una barra». Muévelas con «Mover marcos». Las del juego se quedan como están."] })
end)
