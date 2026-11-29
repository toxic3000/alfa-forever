-- Alfa - Inicio: los avisos del motor, con el Kit (toxic3000 / La Jauría). GPL-3.0.
--
-- Cuatro avisos del motor se muestran con piezas de Alfa (AlfaNucleo.Reemplazar,
-- tabla en docs/KIT.md). El motor sigue decidiendo cuándo; aquí solo se
-- dibujan, cortos, sin estorbar y con su acción. Las frases son de Alfa: del
-- motor solo se toman los datos.
--   WHILE_HERE   "Mientras estás aquí": un K.Aviso con "Llévame". Si el
--                rastreador de la ruta (AlfaRuta.RastreadorVisible) ya lo
--                muestra, no sale.
--   CLASS_TOAST  tu misión de clase: la tarjeta de aviso (M.Aviso) con "Abrir
--                su guía" o "Llévame", y "Ahora no".
--   UPDATE_CARD  hay una versión nueva: la tarjeta de aviso con "Entendido".
--   LEVEL_TIP    lo que una ruta te da en niveles, al pasar el ratón por su
--                ficha: un panel del Kit con la barra por niveles.
-- La tarjeta del motor espera su turno: al irse la de Alfa se llama a su
-- Cerrar(), y el motor deja pasar la siguiente.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local Aviso = M.Aviso
local miles = M.miles

local floor, max, min, format, ipairs, type, pcall = math.floor, math.max, math.min, string.format, ipairs, type, pcall
local DOT = "  \194\183  "

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return a end
	return nil
end

local function ruta() return rawget(_G, "AlfaRuta") end

---------------------------------------------------------------------------
-- Mientras estás aquí
---------------------------------------------------------------------------
local aqui = { aviso = nil, turno = nil }

local function avisoVivo()
	local a = aqui.aviso
	return a and a.alfaVivo and a.alfaTurno == aqui.turno and a or nil
end

local function cerrarAqui()
	local a, t = avisoVivo(), aqui.turno
	aqui.aviso, aqui.turno = nil, nil
	if a and type(a.Cerrar) == "function" then a:Cerrar(t) end
end

local function rastreadorLoMuestra()
	local R = ruta()
	return type(R) == "table" and llamar(R.RastreadorVisible) == true
end

N.Reemplazar("WHILE_HERE", function(p)
	if p.accion == "ocultar" then
		cerrarAqui()
		return
	end
	if p.accion == "actualizar" then
		local a = avisoVivo()
		if a and type(p.texto) == "string" then K.Escribir(a.Texto, p.texto) end
		return
	end
	if rastreadorLoMuestra() or (N.Oculto and N.Oculto()) then return end
	local guiar = p.Guiar
	local o = {
		titulo = L["Mientras estás aquí"], texto = p.texto, icono = "ic-huella", tono = "acento", duracion = 8, lya = false,
		accion = { texto = L["Llévame"], alClic = function() llamar(guiar) end },
	}
	if K.PorLya(o) then return end
	local a = K.Aviso(o)
	aqui.aviso, aqui.turno = a, a and a.alfaTurno
end, function() return avisoVivo() ~= nil end)

---------------------------------------------------------------------------
-- La misión de clase y la versión nueva
---------------------------------------------------------------------------

-- El nombre de la recompensa: hechizo u objeto, como lo dice el cliente;
-- varios a elegir, unidos con "o".
local function legible(s)
	if type(s) ~= "string" or s == "" then return nil end
	if issecretvalue and issecretvalue(s) then return nil end
	return s
end

-- 1.4.8: los nombres, del cliente (sin la tarjeta del motor).
local function nombreHechizo(id, respaldo)
	local n = C_Spell and C_Spell.GetSpellName and llamar(C_Spell.GetSpellName, id)
	if not legible(n) and GetSpellInfo then n = llamar(GetSpellInfo, id) end
	return legible(n) or legible(respaldo)
end

local function nombreObjeto(id, respaldo)
	local n = N.Cliente and N.Cliente.NombreObjeto and llamar(N.Cliente.NombreObjeto, id)
	if not legible(n) and C_Item and C_Item.GetItemNameByID then n = llamar(C_Item.GetItemNameByID, id) end
	return legible(n) or legible(respaldo)
end

local function nombreRecompensa(r)
	if type(r) ~= "table" then return nil end
	-- Un hechizo que se aprende (o que el motor dice enseñar) va primero.
	if r.spell and (r.show == "spell" or r.kind == "ability") and r.show ~= "item" then
		return nombreHechizo(r.spell, r.spellName)
	end
	if type(r.items) == "table" and #r.items > 0 then
		local nombres = {}
		for i, id in ipairs(r.items) do
			local n = nombreObjeto(id, r.itemNames and r.itemNames[i])
			if n then nombres[#nombres + 1] = n end
		end
		if r.choice and #nombres > 1 then
			local ultimo = table.remove(nombres)
			return format(L["%s o %s"], table.concat(nombres, ", "), ultimo)
		end
		return nombres[1]
	end
	if r.spell then return nombreHechizo(r.spell, r.spellName) end
	return nil
end

local function nombreClase(archivo)
	if type(archivo) ~= "string" then return nil end
	local t = LOCALIZED_CLASS_NAMES_MALE
	return type(t) == "table" and legible(t[archivo]) or nil
end

local function misionDeClase(p, m)
	local recompensa = nombreRecompensa(m.reward)
	local clase = nombreClase(m.class)
	local partes = {}
	if type(m.level) == "number" then partes[#partes + 1] = format(L["Nivel %d"], m.level) end
	if type(clase) == "string" and clase ~= "" then partes[#partes + 1] = clase end
	local donde = m.map and N.Cliente and N.Cliente.NombreMapa and llamar(N.Cliente.NombreMapa, m.map)
	local texto
	if type(m.who) == "string" and m.who ~= "" then
		texto = type(donde) == "string" and format(L["Te la da %s, en %s."], m.who, donde) or format(L["Te la da %s."], m.who)
	end
	if m.step then texto = (texto and (texto .. " ") or "") .. L["Tu ruta pasa por ahí."] end
	local botones = {}
	if m.guideId then
		botones[1] = { texto = L["Abrir su guía"], fn = p.Abrir }
	elseif m.map and m.x and m.y then
		botones[1] = { texto = L["Llévame"], fn = p.Mostrarme }
	end
	botones[#botones + 1] = { texto = L["Ahora no"], fn = p.Despues }
	return {
		tipo = "info", textura = m.icon, icono = "ic-misiones",
		titulo = recompensa and format(L["Misión de clase: %s"], recompensa) or L["Tienes una misión de clase"],
		linea = #partes > 0 and table.concat(partes, DOT) or nil,
		texto = texto, botones = botones, segundos = 20,
	}
end

local function actualizacion(p, m)
	-- 1.5.0: lo que sabe la manada (AlfaManada.VersionNueva, Censo.lua), sin el aviso del motor.
	local n
	local Ma = rawget(_G, "AlfaManada")
	local nueva = type(Ma) == "table" and llamar(Ma.VersionNueva)
	if type(nueva) == "string" then n = { latest = nueva, mine = N.version } end
	local s = { tipo = "info", lobo = "atento", segundos = 16,
		texto = L["Actualízala con la app de CurseForge o con el zip más reciente, y luego cierra y vuelve a abrir el juego."],
		botones = { { texto = L["Entendido"], fn = p.Despues } } }
	if type(n) == "table" and n.kind == "old" then
		s.titulo = L["Busca una versión nueva de Alfa"]
		s.linea = type(n.weeks) == "number" and format(L["La tuya tiene %d semanas: salen seguido."], n.weeks) or nil
	else
		local nueva = type(n) == "table" and n.latest or (m.update ~= "old" and m.update) or nil
		s.titulo = nueva and format(L["Ya salió Alfa %s"], tostring(nueva)) or L["Ya salió una versión nueva de Alfa"]
		if type(n) == "table" and n.mine then
			s.linea = (tonumber(n.behind) or 0) >= 2 and format(L["Tienes la %s, %d versiones atrás."], tostring(n.mine), n.behind)
				or format(L["Tienes la %s."], tostring(n.mine))
		end
	end
	return s
end

local function tarjetaDelMotor(p)
	local clave = "motor:" .. tostring(p.tipo)
	if p.accion == "ocultar" then
		Aviso.Quitar(clave)
		return
	end
	local m = type(p.modelo) == "table" and p.modelo or {}
	local spec = p.tipo == "UPDATE_CARD" and actualizacion(p, m) or misionDeClase(p, m)
	spec.clave = clave
	spec.alCerrar = p.Cerrar
	Aviso.Mostrar(spec)
end

local function tarjetaVisible(tipo)
	return function() return Aviso.Visible() == "motor:" .. tipo end
end

N.Reemplazar("CLASS_TOAST", tarjetaDelMotor, tarjetaVisible("CLASS_TOAST"))
N.Reemplazar("UPDATE_CARD", tarjetaDelMotor, tarjetaVisible("UPDATE_CARD"))

---------------------------------------------------------------------------
-- Lo que una ruta te da en niveles (la ficha de niveles)
---------------------------------------------------------------------------
local ANCHO_TIP, PAD_TIP, CELDAS = 300, 14, 6
local tip

local function armarTip()
	local t = CreateFrame("Frame", nil, K.Raiz())
	t:SetFrameStrata("TOOLTIP")
	t:SetClampedToScreen(true)
	t:SetWidth(ANCHO_TIP)
	t.caja = K.Caja(t, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.control })
	t.Marca = K.Marca(t, K.CORTE.control, "acento")
	t.Sobre = K.Texto(t, "mayus", "acento")
	t.Necesita = K.Texto(t, "nota", "aviso")
	t.Niveles = K.Texto(t, "cifra", "acento")
	t.XP = K.Texto(t, "numero", "textoSuave")
	t.XP:SetJustifyH("RIGHT")
	t.Barra = CreateFrame("Frame", nil, t)
	t.Barra:SetHeight(10)
	t.Celdas, t.Marcas = {}, {}
	for i = 1, CELDAS do
		local c = CreateFrame("Frame", nil, t.Barra)
		c:SetHeight(10)
		c.Pista = K.Plano(c, "hundido", "BACKGROUND", 0)
		c.Pista:SetAllPoints(c)
		c.Hecho = K.Plano(c, "textoTenue", "ARTWORK", 0)
		c.Hecho:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
		c.Hecho:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
		c.Gana = K.Plano(c, "acento", "ARTWORK", 1)
		t.Celdas[i] = c
	end
	for i = 1, CELDAS + 1 do t.Marcas[i] = K.Texto(t, "pequeno", "textoTenue") end
	t.Ahora = K.Texto(t, "pequeno", "textoSuave")
	t.Despues = K.Texto(t, "pequeno", "texto")
	t.Linea = K.Linea(t, "linea")
	t.Notas = K.Texto(t, "nota", "textoTenue")
	t:Hide()
	return t
end

local function pct(x) return x.need and x.need > 0 and floor((x.xp or 0) / x.need * 100) or 0 end

local function textoNiveles(n)
	n = tonumber(n) or 0
	if n >= 0.995 then
		local s = format("%.1f", n)
		if N.espanol then s = s:gsub("%.", ",") end
		return format(L["+%s niveles"], s)
	end
	return format(L["+%d %% de un nivel"], max(1, floor(n * 100 + 0.5)))
end

local function notas(s)
	local t = { (s.quests or 0) == 1 and L["1 misión que aún no haces."] or format(L["%d misiones que aún no haces."], s.quests or 0) }
	if (s.kills or 0) > 0 then
		t[#t + 1] = format(L["%s XP de misiones y unos %s de %d enemigos que pide la guía."], miles(s.questXP or 0), miles(s.killXP or 0), s.kills)
	end
	if (s.killsUnknown or 0) > 0 then
		t[#t + 1] = s.killsUnknown == 1 and L["1 meta de caza o botín sin calcular."] or format(L["%d metas de caza o botín sin calcular."], s.killsUnknown)
	end
	if (s.reduced or 0) > 0 then
		t[#t + 1] = s.reduced == 1 and L["1 da menos XP: para entonces le sacas 6 niveles o más."] or format(L["%d dan menos XP: para entonces les sacas 6 niveles o más."], s.reduced)
	end
	if (s.unknown or 0) > 0 then
		t[#t + 1] = s.unknown == 1 and L["1 más sin XP conocida: no cuenta."] or format(L["%d más sin XP conocida: no cuentan."], s.unknown)
	end
	if (s.done or 0) > 0 then t[#t + 1] = L["Las que ya hiciste no cuentan."] end
	return table.concat(t, "\n")
end

local function pintarCeldas(t, s, ancho)
	local MAXN = N.NivelMaximo and N.NivelMaximo() or 60
	local desde = s.from.level
	local hasta = min(s.to.level, MAXN - 1, desde + CELDAS - 1)
	local n = max(1, hasta - desde + 1)
	local gap = 3
	local cw = (ancho - gap * (n - 1)) / n
	for i, c in ipairs(t.Celdas) do
		if i > n then
			c:Hide()
		else
			local nivel = desde + i - 1
			local a = i == 1 and (s.from.need > 0 and s.from.xp / s.from.need or 0) or 0
			local b = 1
			if nivel == s.to.level then b = s.to.need > 0 and s.to.xp / s.to.need or 0 end
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", t.Barra, "TOPLEFT", (i - 1) * (cw + gap), 0)
			c:SetWidth(cw)
			c.Hecho:SetWidth(max(0.01, cw * a))
			c.Hecho:SetShown(a > 0)
			c.Gana:ClearAllPoints()
			c.Gana:SetPoint("TOPLEFT", c, "TOPLEFT", cw * a, 0)
			c.Gana:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", cw * a, 0)
			c.Gana:SetWidth(max(0.01, cw * (b - a)))
			c.Gana:SetShown(b > a)
			c:Show()
		end
	end
	for i, m in ipairs(t.Marcas) do
		if i > n + 1 then
			m:Hide()
		else
			m:SetText(tostring(desde + i - 1))
			m:ClearAllPoints()
			if i == n + 1 then
				m:SetPoint("TOPRIGHT", t.Barra, "BOTTOMRIGHT", 0, -4)
			else
				m:SetPoint("TOPLEFT", t.Barra, "BOTTOMLEFT", (i - 1) * (cw + gap), -4)
			end
			m:Show()
		end
	end
	return K.AltoTexto(t.Marcas[1])
end

local function acomodarTip(t, s)
	local MAXN = N.NivelMaximo and N.NivelMaximo() or 60
	local ancho = ANCHO_TIP
	local dentro = ancho - 2 * PAD_TIP
	t:SetWidth(ancho)
	local y = PAD_TIP
	K.Escribir(t.Sobre, L["Si la terminas"]:upper())
	t.Sobre:ClearAllPoints()
	t.Sobre:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	y = y + K.AltoTexto(t.Sobre) + 6
	t.Necesita:SetShown(s.below ~= nil)
	if s.below then
		K.Escribir(t.Necesita, format(L["Eres nivel %d y se recomienda el %d: desde ahí cuenta así."], (s.now and s.now.level) or 0, s.below))
		t.Necesita:ClearAllPoints()
		t.Necesita:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
		y = y + K.Parrafo(t.Necesita, dentro, 3) + 8
	end
	K.Escribir(t.Niveles, textoNiveles(s.levels))
	K.Escribir(t.XP, format(L["%s XP"], miles(s.xp or 0)))
	t.Niveles:ClearAllPoints()
	t.Niveles:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	-- Una sola ancla: la cifra a la derecha de la ficha, a la altura de la
	-- base del número grande (dos anclas la descuadraban).
	local hn = K.AltoTexto(t.Niveles)
	t.XP:ClearAllPoints()
	t.XP:SetPoint("BOTTOMRIGHT", t, "TOPRIGHT", -PAD_TIP, -(y + hn))
	y = y + hn + 10
	t.Barra:ClearAllPoints()
	t.Barra:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	t.Barra:SetWidth(dentro)
	local hm = pintarCeldas(t, s, dentro)
	y = y + 10 + 4 + hm + 10
	K.Escribir(t.Ahora, s.below and format(L["Empiezas: nivel %d"], s.below) or format(L["Ahora: %d %% del nivel %d"], pct(s.from), s.from.level))
	K.Escribir(t.Despues, s.to.level >= MAXN and format(L["Después: nivel %d"], s.to.level) or format(L["Después: %d %% del nivel %d"], pct(s.to), s.to.level))
	t.Ahora:ClearAllPoints()
	t.Ahora:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	y = y + K.AltoTexto(t.Ahora) + 2
	t.Despues:ClearAllPoints()
	t.Despues:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	y = y + K.AltoTexto(t.Despues) + 10
	t.Linea:ClearAllPoints()
	t.Linea:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	t.Linea:SetPoint("TOPRIGHT", t, "TOPRIGHT", -PAD_TIP, -y)
	y = y + 10
	K.Escribir(t.Notas, notas(s))
	t.Notas:ClearAllPoints()
	t.Notas:SetPoint("TOPLEFT", t, "TOPLEFT", PAD_TIP, -y)
	y = y + K.Parrafo(t.Notas, dentro, 8) + PAD_TIP
	t:SetHeight(floor(y + 0.5))
end

N.Reemplazar("LEVEL_TIP", function(p)
	if p.accion == "ocultar" then
		if tip then tip:Hide() end
		return
	end
	local chip, s = p.chip, p.resumen
	if not (chip and type(s) == "table" and type(s.from) == "table" and type(s.to) == "table") then return end
	tip = tip or armarTip()
	tip:SetParent(chip.psHost or K.Raiz())
	tip:SetFrameStrata("TOOLTIP")
	acomodarTip(tip, s)
	tip:ClearAllPoints()
	tip:SetPoint("TOPLEFT", chip, "BOTTOMLEFT", chip.psTipX or 0, -8)
	tip:Show()
end, function() return tip ~= nil and tip:IsShown() end)
