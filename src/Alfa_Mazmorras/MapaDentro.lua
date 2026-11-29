-- Alfa - Mazmorras: el mapa por dentro (1.3.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: un mapa para hacer zoom dentro de la mazmorra y saber
-- dónde estás, con el mismo manejo que el mapa de Alfa (la rueda acerca,
-- arrastrar mueve, botones de pisos, centrar).
--
-- Lo que el juego da (documentación en referencia/, MapDocumentation.lua):
--   * C_Map.GetBestMapForUnit("player"): dentro de una instancia, el mapa de
--     la mazmorra si el juego tiene uno para ella (tipo Dungeon, 4); si no,
--     otro mapa (la zona de afuera) o nada. Alfa solo usa uno de tipo mazmorra.
--   * C_Map.GetMapGroupID / GetMapGroupMembersInfo: los pisos (cada uno es su
--     propio mapa, con su nombre y su altura).
--   * C_Map.GetMapArtLayers / GetMapArtLayerTextures: el arte del plano en
--     piezas (las mismas que pinta el mapa del juego).
--   * C_Map.GetPlayerMapPosition(mapa, "player"): «solo para el jugador y su
--     grupo»; dentro de las instancias el juego suele no darla (nil). Alfa no
--     inventa una posición: sin ella lo dice claro y marca tu avance por jefes.
-- Los datos de Alfa no traen dónde está cada jefe dentro de la mazmorra: los
-- jefes van como camino (el de Piezas.lua), no sobre el plano.
-- Ligero: el plano se arma al abrir la ventana o al cambiar de piso; la
-- flecha se mueve con un reloj chico (N.Cada) solo mientras la ventana está a
-- la vista y el juego da tu posición. En combate el plano no toma clics.
-- Se abre desde Mazmorras (dentro), desde el mapa del juego (un botón, solo
-- dentro de una instancia), con su tecla y como panel del Escritorio.
--   Md.Leer() -> s ; Md.Abrir() ; Md.Alternar() ; Md.Visible() ; Md.TextoAvance(key)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local ESP = K.ESP

local Md = {}
M.MapaDentro = Md

-- Enum.UIMapType.Dungeon = 4 (UIMapType en MapConstantsDocumentation.lua).
local DUNGEON = 4
do
	local E = Enum and Enum.UIMapType
	local d = type(E) == "table" and tonumber(rawget(E, "Dungeon")) or nil
	if d and d > 0 then DUNGEON = d end
end
local ZOOM_MAX = 4

local function leer(v) return D.Legible(v) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function cmap(fn, ...)
	local C = C_Map
	if not (C and type(C[fn]) == "function") then return nil end
	local ok, a = pcall(C[fn], ...)
	if not ok then return nil end
	if N.Secreto and N.Secreto(a) then return nil end
	return a
end

local function enInstancia()
	if not IsInInstance then return false end
	local ok, si, tipo = pcall(IsInInstance)
	if not ok or (N.Secreto and N.Secreto(si)) then return false end
	return si == true, leer(tipo)
end

---------------------------------------------------------------------------
-- Lo que el juego dice
---------------------------------------------------------------------------
local function infoMapa(id)
	local info = id and cmap("GetMapInfo", id)
	return type(info) == "table" and info or nil
end

-- Los pisos de un mapa: { { mapa, nombre, altura } } (uno solo si no tiene pisos).
function Md.Pisos(mapa)
	local out = {}
	local grupo = mapa and cmap("GetMapGroupID", mapa)
	local miembros = type(grupo) == "number" and cmap("GetMapGroupMembersInfo", grupo)
	if type(miembros) == "table" then
		for _, x in ipairs(miembros) do
			if type(x) == "table" and type(x.mapID) == "number" then
				out[#out + 1] = { mapa = x.mapID, nombre = leer(x.name), altura = tonumber(x.relativeHeightIndex) or #out }
			end
		end
		table.sort(out, function(a, b) return a.altura < b.altura end)
	end
	if #out == 0 and mapa then
		local info = infoMapa(mapa)
		out[1] = { mapa = mapa, nombre = info and leer(info.name), altura = 0 }
	end
	for i, p in ipairs(out) do
		if type(p.nombre) ~= "string" or p.nombre == "" then p.nombre = format(L["Piso %d"], i) end
	end
	return out
end

-- El arte del plano -> { ancho, alto, tw, th, texturas } | nil
function Md.Arte(mapa)
	local capas = mapa and cmap("GetMapArtLayers", mapa)
	local c = type(capas) == "table" and capas[1]
	if type(c) ~= "table" then return nil end
	local w, h, tw, th = tonumber(c.layerWidth), tonumber(c.layerHeight), tonumber(c.tileWidth), tonumber(c.tileHeight)
	if not (w and h and tw and th and w > 0 and h > 0 and tw > 0 and th > 0) then return nil end
	local tex = cmap("GetMapArtLayerTextures", mapa, 1)
	if type(tex) ~= "table" or #tex == 0 then return nil end
	return { ancho = w, alto = h, tw = tw, th = th, texturas = tex }
end

-- Tu posición en ese mapa (0-1) o nil si el juego no la da.
function Md.Posicion(mapa)
	local p = mapa and cmap("GetPlayerMapPosition", mapa, "player")
	if p == nil then return nil end
	local x, y
	if type(p) == "table" and type(p.GetXY) == "function" then
		local ok, a, b = pcall(p.GetXY, p)
		if ok then x, y = a, b end
	elseif type(p) == "table" then
		x, y = p.x, p.y
	end
	if (N.Secreto and (N.Secreto(x) or N.Secreto(y))) then return nil end
	x, y = tonumber(x), tonumber(y)
	if not (x and y) or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
	return x, y
end

---------------------------------------------------------------------------
-- 1.4.0 (44): los jefes en el plano, donde Alfa los conoce. Los datos de
-- Alfa no traen dónde está cada jefe por dentro, así que se aprende: al
-- empezar un encuentro (ENCOUNTER_START) con el plano de la mazmorra y tu
-- posición a la mano, ese lugar queda guardado para la cuenta
-- (AlfaNucleoDB.mazmorras.jefesPlano[mapa][jefe] = { x, y }). La siguiente
-- vez, el plano marca a cada jefe que ya conoce con su calavera y su nombre
-- (palomita si ya lo vencieron esta vez). Sin posición del juego, nada se
-- inventa. Nada se lee en combate más que el evento y tu posición (sin
-- secretos: N.Secreto).
--   Md.Jefes(mapa) -> { { nombre, x, y }, ... }   Md.Aprender(mapa, nombre, x, y)
---------------------------------------------------------------------------
local function guardados()
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.jefesPlano) ~= "table" then d.jefesPlano = {} end
	return d.jefesPlano
end

function Md.Aprender(mapa, nombre, x, y)
	if type(mapa) ~= "number" or type(nombre) ~= "string" or nombre == "" or (N.Secreto and N.Secreto(nombre)) then return false end
	if type(x) ~= "number" or type(y) ~= "number" then return false end
	local g = guardados()
	g[mapa] = type(g[mapa]) == "table" and g[mapa] or {}
	g[mapa][nombre] = { x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000 }
	return true
end

function Md.Jefes(mapa)
	local out = {}
	local g = mapa and guardados()[mapa]
	if type(g) ~= "table" then return out end
	for nombre, p in pairs(g) do
		if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then out[#out + 1] = { nombre = nombre, x = tonumber(p.x), y = tonumber(p.y) } end
	end
	table.sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

local function rumbo()
	if not GetPlayerFacing then return nil end
	local ok, f = pcall(GetPlayerFacing)
	if not ok or (N.Secreto and N.Secreto(f)) then return nil end
	return tonumber(f)
end

-- «Vas entre el jefe 3 y el 4» (o lo que toque).
function Md.TextoAvance(key)
	if type(key) ~= "string" then return nil end
	local V = M.V
	local j, i
	if V and V.SiguienteJefe then j, i = V.SiguienteJefe(key) end
	local v, total = D.Cuenta(key)
	if total == 0 then return nil end
	if not j then return L["Ya vencieron a todos sus jefes."] end
	if v == 0 or (i or 1) <= 1 then return L["Vas camino al primer jefe."] end
	return format(L["Vas entre el jefe %d y el %d (%d de %d vencidos)."], i - 1, i, v, total)
end

-- 1.4.5 (6): lo que dice un pin al pasar el ratón: si ya cayó o es el
-- siguiente, y su consejo para tu papel (AntesDelJefe.lua, Aj.ConsejoJefe).
local PAPEL = { tanque = "Tanque", cura = "Cura", dano = "Daño" }
function Md.InfoPin(plano, pin)
	if type(pin) ~= "table" then return nil end
	local titulo = pin.nombre or "?"
	if pin.final then titulo = format(L["%s (jefe final)"], titulo) end
	local partes = {}
	if pin.vencido then partes[#partes + 1] = K.Tenir("exito", L["Ya cayó."])
	elseif pin.siguiente then partes[#partes + 1] = K.Tenir("acento", L["Es el siguiente."]) end
	if pin.aprendido then partes[#partes + 1] = L["Alfa aprendió su lugar al pelear con él."] end
	local Aj = M.AntesDelJefe
	local c, papel
	if pin.jefe and Aj and Aj.ConsejoJefe then c, papel = Aj.ConsejoJefe(plano and plano.key, pin.jefe) end
	if c then
		partes[#partes + 1] = K.Tenir("acento", papel and format(L["Para ti (%s):"], L[PAPEL[papel]]) or L["Para todos:"]) .. "\n" .. c
	elseif pin.jefe then
		partes[#partes + 1] = L["Alfa aún no tiene consejos para este jefe."]
	end
	if pin.jefe or pin.dungeon then partes[#partes + 1] = K.Tenir("textoTenue", L["Clic: lo que suelta y el jefe en 3D."]) end
	return titulo, table.concat(partes, "\n")
end

-- Todo junto -> { dentro, key, nombre, mapa (de la mazmorra) | nil, pisos, piso, arte, x, y }
function Md.Leer(verMapa)
	local s = { dentro = false }
	local dentro = enInstancia()
	s.key = dentro and D.MazmorraActual() or nil
	s.dentro = dentro and s.key ~= nil
	if s.key then s.nombre = D.Nombre(s.key) end
	local mapa = cmap("GetBestMapForUnit", "player")
	local info = type(mapa) == "number" and infoMapa(mapa)
	if info and tonumber(leer(info.mapType)) == DUNGEON then s.mapa = mapa end
	if s.mapa then
		s.pisos = Md.Pisos(s.mapa)
		for i, p in ipairs(s.pisos) do if p.mapa == s.mapa then s.piso = i end end
	else
		s.pisos = {}
	end
	s.ver = verMapa or s.mapa
	s.arte = s.ver and Md.Arte(s.ver) or nil
	if s.mapa and s.ver == s.mapa then s.x, s.y = Md.Posicion(s.mapa) end
	return s
end

---------------------------------------------------------------------------
-- El plano: zoom con la rueda, arrastrar, centrar
---------------------------------------------------------------------------
-- Todos los planos (el de la ventana y los del Escritorio): en combate
-- ninguno toma el ratón (1.3.9, revisión 11).
local planos = setmetatable({}, { __mode = "k" })
local function ratonPlano(c, si)
	if not si then c.arrastre = nil if c.SetScript then c:SetScript("OnUpdate", nil) end end
	c:EnableMouse(si)
	if c.EnableMouseWheel then c:EnableMouseWheel(si) end
	-- 1.4.5 (6): los pines de los jefes (su consejo al pasar el ratón) tampoco en combate.
	for _, m in ipairs(c.jefes or {}) do m:EnableMouse(si) end
end

local function crearPlano(padre)
	local c = CreateFrame("Frame", nil, padre)
	planos[c] = true
	c.caja = K.Caja(c, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	if c.SetClipsChildren then c:SetClipsChildren(true) end
	c.Lienzo = CreateFrame("Frame", nil, c)
	c.Lienzo:SetSize(10, 10)
	c.piezas = {}
	c.zoom, c.ox, c.oy = 1, 0, 0
	c.Flecha = K.Icono(c.Lienzo, "ic-flecha", 22, "acento", "OVERLAY")
	c.Flecha:Hide()
	c.Vacio = K.Vacio(c, { lobo = "atento", titulo = "", texto = "" })
	c.Vacio:Hide()
	function c:Medidas()
		local w, h = K.num(self:GetWidth(), 1), K.num(self:GetHeight(), 1)
		local a = self.arte
		if not a then return w, h, 0, 0 end
		local s0 = min(w / a.ancho, h / a.alto)
		return w, h, a.ancho * s0 * self.zoom, a.alto * s0 * self.zoom
	end
	function c:Limitar()
		local w, h, lw, lh = self:Medidas()
		local mx, my = max(0, (lw - w) / 2), max(0, (lh - h) / 2)
		self.ox = max(-mx, min(mx, self.ox))
		self.oy = max(-my, min(my, self.oy))
	end
	function c:Colocar()
		local a = self.arte
		if not a then self.Lienzo:Hide() return end
		self:Limitar()
		local _, _, lw, lh = self:Medidas()
		self.Lienzo:ClearAllPoints()
		self.Lienzo:SetPoint("CENTER", self, "CENTER", self.ox, self.oy)
		self.Lienzo:SetSize(max(1, lw), max(1, lh))
		local s = lw / a.ancho
		local cols = ceil(a.ancho / a.tw)
		for i, t in ipairs(self.piezas) do
			if t:IsShown() then
				local col, fila = (i - 1) % cols, floor((i - 1) / cols)
				-- La última columna y la última fila se recortan al borde del plano.
				local fw = min(1, (a.ancho - col * a.tw) / a.tw)
				local fh = min(1, (a.alto - fila * a.th) / a.th)
				t:ClearAllPoints()
				if fw <= 0 or fh <= 0 then
					t:SetAlpha(0)
				else
					t:SetAlpha(1)
					t:SetPoint("TOPLEFT", self.Lienzo, "TOPLEFT", col * a.tw * s, -fila * a.th * s)
					t:SetSize(a.tw * s * fw, a.th * s * fh)
					t:SetTexCoord(0, fw, 0, fh)
				end
			end
		end
		self.Lienzo:Show()
		self:PonerFlecha()
		self:PonerJefes()
	end
	-- 1.4.0 (44): las calaveras de los jefes que Alfa ya conoce en este plano.
	c.jefes = {}
	-- 1.4.3: los jefes que el juego marca en el plano (Brujula.lua, Bj.Pines),
	-- numerados en su orden: el siguiente resalta, los que cayeron se apagan
	-- con su palomita y el jefe final va más grande. Entre ellos, el camino
	-- punteado; y «Estás por aquí» donde Alfa cree que vas (Bj.Donde).
	c.puntos = {}
	function c:PonerJefes()
		local Bj = M.Brujula
		local lista = (self.arte and self.mapaArte and Bj and Bj.Pines(self.mapaArte, self.key)) or (self.arte and self.mapaArte and Md.Jefes(self.mapaArte)) or {}
		self.pines = lista
		local _, _, lw, lh = self:Medidas()
		for i, j in ipairs(lista) do
			local m = self.jefes[i]
			if not m then
				m = CreateFrame("Frame", nil, self.Lienzo)
				m:SetSize(18, 18)
				m.Icono = K.Icono(m, "ic-raros", 16, "peligro", "OVERLAY")
				m.Icono:SetPoint("CENTER")
				m.Numero = K.Texto(self.Lienzo, "pequeno", "texto")
				m.Numero:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 6, -4)
				m.Listo = K.Icono(m, "ic-exito", 12, "exito", "OVERLAY")
				m.Listo:SetPoint("TOPRIGHT", m, "TOPRIGHT", 6, 4)
				m.Nombre = K.Texto(self.Lienzo, "pequeno", "texto")
				m.Nombre:SetPoint("TOP", m, "BOTTOM", 0, -1)
				m.Nombre:SetWordWrap(false)
				m:SetScript("OnShow", function(me) me.Nombre:Show() if me.alfaNum then me.Numero:Show() end end)
				m:SetScript("OnHide", function(me) me.Nombre:Hide() me.Numero:Hide() end)
				-- 1.4.5 (6): al pasar el ratón, su consejo para tu papel.
				if K.ConInfo then K.ConInfo(m, function(me) return Md.InfoPin(me.plano, me.pin) end) end
				-- 1.4.6 (mapa): un clic (no un arrastre del plano) abre lo que suelta y
				-- el jefe en 3D (PinJefe.lua). Los scripts antes de EnableMouse (1.4.1).
				m:SetScript("OnMouseDown", function(me, boton)
					local pl = me.plano
					me.alfaClic = (boton == "LeftButton" and pl) and { ox = pl.ox or 0, oy = pl.oy or 0 } or nil
				end)
				m:SetScript("OnMouseUp", function(me, boton)
					local c = me.alfaClic
					me.alfaClic = nil
					if not c or boton ~= "LeftButton" or enCombate() then return end
					local pl = me.plano
					if pl and (math.abs((pl.ox or 0) - c.ox) > 4 or math.abs((pl.oy or 0) - c.oy) > 4) then return end
					local Pj = M.PinJefe
					if Pj and Pj.Alternar then Pj.Alternar(pl, me.pin) end
				end)
				if m.SetPropagateMouseClicks then pcall(m.SetPropagateMouseClicks, m, true) end
				m:EnableMouse(not enCombate())
				m.plano = self
				self.jefes[i] = m
			end
			m.pin = j
			local tam = j.final and 26 or (j.siguiente and 22 or 18)
			m:SetSize(tam, tam)
			m.Icono:SetSize(tam - 2, tam - 2)
			K.SetIcono(m.Icono, "ic-raros", j.vencido and "textoTenue" or (j.siguiente and "acento" or (j.final and "oro" or "peligro")))
			m:SetAlpha(j.vencido and 0.6 or 1)
			m.Listo:SetShown(j.vencido and true or false)
			local num = (j.orden and j.orden < 50) and tostring(j.orden) or ""
			K.Escribir(m.Numero, num)
			m.alfaNum = num ~= "" or nil
			m.Numero:SetShown(num ~= "")
			m:ClearAllPoints()
			m:SetPoint("CENTER", self.Lienzo, "TOPLEFT", j.x * lw, -j.y * lh)
			local nombre = j.nombre
			if j.final then nombre = format(L["%s (jefe final)"], nombre) end
			K.Escribir(m.Nombre, nombre)
			K.ColorTexto(m.Nombre, j.siguiente and "acento" or (j.vencido and "textoTenue" or "texto"))
			K.Ajustar(m.Nombre, 160)
			m:Show()
		end
		for i = #lista + 1, #self.jefes do self.jefes[i]:Hide() end
		-- 1.4.5 (7): la entrada, y el camino empieza en ella.
		local ruta = lista
		local Bj = M.Brujula
		local ex, ey, de
		if Bj and Bj.Entrada and self.arte and self.mapaArte then ex, ey, de = Bj.Entrada(self.mapaArte) end
		self.entrada = ex and { x = ex, y = ey, fuente = de } or nil
		self:PonerEntrada(lw, lh)
		if ex and #lista > 0 then
			ruta = { { x = ex, y = ey } }
			for _, p in ipairs(lista) do ruta[#ruta + 1] = p end
		end
		self:PonerCamino(ruta, lw, lh)
		self:PonerAqui(lista, lw, lh)
	end
	-- La marca de la entrada (la reja de la mazmorra con «Entrada»).
	function c:PonerEntrada(lw, lh)
		local e = self.entrada
		if not e then
			if self.Entrada then self.Entrada:Hide() self.Entrada.Texto:Hide() end
			return
		end
		if not self.Entrada then
			self.Entrada = CreateFrame("Frame", nil, self.Lienzo)
			self.Entrada:SetSize(22, 22)
			self.Entrada.Icono = K.Icono(self.Entrada, "ic-mazmorra", 20, "exito", "OVERLAY")
			self.Entrada.Icono:SetPoint("CENTER")
			self.Entrada.Texto = K.Texto(self.Lienzo, "pequeno", "exito")
			self.Entrada.Texto:SetPoint("TOP", self.Entrada, "BOTTOM", 0, -1)
			self.Entrada.Texto:SetWordWrap(false)
		end
		self.Entrada:ClearAllPoints()
		self.Entrada:SetPoint("CENTER", self.Lienzo, "TOPLEFT", e.x * lw, -e.y * lh)
		K.Escribir(self.Entrada.Texto, L["Entrada"])
		K.Ajustar(self.Entrada.Texto, 120)
		self.Entrada:Show()
		self.Entrada.Texto:Show()
	end
	-- El camino punteado de un jefe al siguiente (en este piso).
	function c:PonerCamino(lista, lw, lh)
		local n = 0
		local PASO = 12
		for i = 2, #lista do
			local a, b = lista[i - 1], lista[i]
			do
				local ax, ay, bx, by = a.x * lw, a.y * lh, b.x * lw, b.y * lh
				local dx, dy = bx - ax, by - ay
				local largo = math.sqrt(dx * dx + dy * dy)
				local pasos = floor(largo / PASO)
				for k = 1, pasos - 1 do
					if n >= 400 then break end
					n = n + 1
					local t = self.puntos[n] or self.Lienzo:CreateTexture(nil, "ARTWORK", nil, 6)
					self.puntos[n] = t
					t:SetTexture("Interface\\Buttons\\WHITE8X8")
					local r, g, bb = K.Color(b.vencido and "textoTenue" or ((b.siguiente) and "acento" or "texto"))
					t:SetVertexColor(r or 1, g or 1, bb or 1, b.vencido and 0.45 or 0.9)
					t:SetSize(4, 4)
					t:ClearAllPoints()
					t:SetPoint("CENTER", self.Lienzo, "TOPLEFT", ax + dx * k / pasos, -(ay + dy * k / pasos))
					t:Show()
				end
			end
		end
		for k = n + 1, #self.puntos do self.puntos[k]:Hide() end
	end
	-- «Estás aquí» (con la flecha si el juego da tu posición) o «Por aquí vas».
	function c:PonerAqui(lista, lw, lh)
		local Bj = M.Brujula
		if not self.Aqui then
			self.Aqui = CreateFrame("Frame", nil, self.Lienzo)
			self.Aqui:SetSize(30, 30)
			self.Aqui.Aro = K.Icono(self.Aqui, "ic-huella", 24, "aviso", "OVERLAY")
			self.Aqui.Aro:SetPoint("CENTER")
			self.Aqui.Texto = K.Texto(self.Lienzo, "pequeno", "aviso")
			self.Aqui.Texto:SetPoint("TOP", self.Aqui, "BOTTOM", 0, -1)
			self.Aqui.Texto:SetWordWrap(false)
		end
		local d = Bj and self.arte and Bj.Donde({ ver = self.mapaArte, mapa = self.mapaJugador, x = self.px, y = self.py }, lista) or nil
		self.donde = d
		-- (1.4.5: en la entrada ya va su propia marca)
		if not d or d.fuente == "tu" or d.fuente == "entrada" then self.Aqui:Hide() self.Aqui.Texto:Hide() return end
		self.Aqui:ClearAllPoints()
		self.Aqui:SetPoint("CENTER", self.Lienzo, "TOPLEFT", d.x * lw, -d.y * lh)
		K.Escribir(self.Aqui.Texto, d.fuente == "sala" and (d.manada and L["Estás por aquí (según la manada)"] or L["Estás por aquí"]) or L["Vas por aquí (aprox.)"])
		K.Ajustar(self.Aqui.Texto, 160)
		self.Aqui.Texto:Show()
		self.Aqui:Show()
	end
	function c:PonerFlecha()
		local x, y = self.px, self.py
		if not (self.arte and x and y) then self.Flecha:Hide() return end
		local _, _, lw, lh = self:Medidas()
		self.Flecha:ClearAllPoints()
		self.Flecha:SetPoint("CENTER", self.Lienzo, "TOPLEFT", x * lw, -y * lh)
		local r = rumbo()
		if r and self.Flecha.SetRotation then self.Flecha:SetRotation(r) end
		self.Flecha:Show()
	end
	function c:SetArte(a)
		self.arte = a
		local n = a and #a.texturas or 0
		for i = 1, n do
			local t = self.piezas[i] or self.Lienzo:CreateTexture(nil, "ARTWORK")
			self.piezas[i] = t
			t:SetTexture(a.texturas[i])
			t:Show()
		end
		for i = n + 1, #self.piezas do self.piezas[i]:Hide() end
	end
	function c:Zoom(z, cx, cy)
		if not self.arte then return end
		local antes = self.zoom
		z = max(1, min(ZOOM_MAX, z))
		if z == antes then return end
		-- Que el punto bajo el ratón se quede bajo el ratón.
		cx, cy = cx or 0, cy or 0
		local f = z / antes
		self.ox = cx - (cx - self.ox) * f
		self.oy = cy - (cy - self.oy) * f
		self.zoom = z
		self:Colocar()
	end
	function c:Centrar()
		local _, _, lw, lh = self:Medidas()
		if self.px and self.py then
			if self.zoom < 2 then self.zoom = 2 _, _, lw, lh = self:Medidas() end
			self.ox, self.oy = (0.5 - self.px) * lw, (self.py - 0.5) * lh
		else
			self.zoom, self.ox, self.oy = 1, 0, 0
		end
		self:Colocar()
	end
	local function cursor(self)
		local x, y = GetCursorPosition()
		local e = self:GetEffectiveScale() or 1
		local l, b = self:GetLeft() or 0, self:GetBottom() or 0
		local w, h = K.num(self:GetWidth(), 1), K.num(self:GetHeight(), 1)
		return x / e - l - w / 2, y / e - b - h / 2
	end
	c:SetScript("OnMouseWheel", function(self, delta)
		if enCombate() then return end
		local x, y = cursor(self)
		self:Zoom(self.zoom * (delta > 0 and 1.25 or 0.8), x, y)
	end)
	c:SetScript("OnMouseDown", function(self, boton)
		if boton ~= "LeftButton" or not self.arte or enCombate() then return end
		local x, y = cursor(self)
		self.arrastre = { x = x, y = y, ox = self.ox, oy = self.oy }
		self:SetScript("OnUpdate", function(me)
			local a = me.arrastre
			if not a then me:SetScript("OnUpdate", nil) return end
			local nx, ny = cursor(me)
			me.ox, me.oy = a.ox + (nx - a.x), a.oy + (ny - a.y)
			me:Colocar()
		end)
	end)
	c:SetScript("OnMouseUp", function(self)
		self.arrastre = nil
		self:SetScript("OnUpdate", nil)
	end)
	c:SetScript("OnHide", function(self) self.arrastre = nil self:SetScript("OnUpdate", nil) end)
	-- 1.4.1: después de los scripts (ponerlos le prende ratón y rueda en el
	-- juego): armado en combate, no se queda con la rueda de la cámara.
	ratonPlano(c, not enCombate())
	return c
end
Md.CrearPlano = crearPlano

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v, ui = nil, {}
local estado = { ver = nil }

-- 1.4.8 (U54): los botones del mapa vacío -> accion, accion2 (para K.Vacio) | nil.
--   Fuera: «Ver la que te toca» (la mazmorra para tu nivel) y «Llévame a la entrada».
--   Dentro sin plano: «Ver su camino» (sus jefes, con lo que ya vencieron).
-- En combate no se busca nada (la lista de mazmorras no se carga en una pelea).
function Md.AccionesVacio(s)
	if type(s) ~= "table" or s.arte then return nil end
	local V, P = M.V, M.P
	if s.dentro then
		local key = s.key
		if not (key and V and V.AbrirMazmorra) then return nil end
		return { texto = L["Ver su camino"], icono = "ic-seguir", alClic = function() V.AbrirMazmorra(key, "jefes") end }
	end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, rec = pcall(function() return V and V.Recomendada and V.Recomendada() end)
	local key = ok and type(rec) == "table" and rec.key or nil
	if not key then return nil end
	local a = { texto = L["Ver la que te toca"], icono = "ic-mazmorra", alClic = function() V.AbrirMazmorra(key) end }
	local b = P and P.Entrada and { texto = L["Llévame a la entrada"], icono = "ic-seguir", alClic = function() P.Entrada(key) end } or nil
	return a, b
end

local function pintar()
	if not (v and v:IsShown()) then return end
	local s = Md.Leer(estado.ver)
	ui.s = s
	estado.ver = s.ver
	v:SetTitulo(s.nombre or L["Mapa de la mazmorra"], s.dentro and L["El plano por dentro, con tu avance"] or L["Entra a una mazmorra para verla por dentro"], "ic-mazmorra")
	-- Los pisos.
	local ops = {}
	for _, p in ipairs(s.pisos) do ops[#ops + 1] = { valor = p.mapa, texto = p.nombre } end
	ui.pisos:SetOpciones(ops)
	ui.pisos:SetValor(s.ver)
	ui.pisos:SetShown(#ops > 1)
	ui.centrar:SetShown(s.arte ~= nil)
	ui.mas:SetShown(s.arte ~= nil)
	ui.menos:SetShown(s.arte ~= nil)
	-- El plano.
	local p = ui.plano
	p.key, p.mapaJugador = s.key, s.mapa
	if p.mapaArte ~= s.ver then
		if p.mapaArte and M.PinJefe and M.PinJefe.Cerrar then M.PinJefe.Cerrar() end
		p.mapaArte = s.ver
		p.zoom, p.ox, p.oy = 1, 0, 0
		p:SetArte(s.arte)
	end
	p.px, p.py = s.x, s.y
	if s.arte then
		p.Vacio:Hide()
		p:Colocar()
	else
		p:SetArte(nil)
		p.Lienzo:Hide()
		p.Flecha:Hide()
		local titulo, texto
		-- 1.4.8 (U54): el mapa vacío no se queda sin salida: la mazmorra que te
		-- toca y su entrada, o (dentro, sin plano) su camino de jefes.
		local accion, accion2 = Md.AccionesVacio(s)
		if not s.dentro then
			titulo, texto = L["No estás en una mazmorra"], L["Al entrar a una, aquí ves su plano (si el juego lo tiene) y por dónde vas."]
		else
			titulo, texto = L["El juego no trae el plano de esta mazmorra"], L["Abajo va su camino de jefes, marcado con lo que ya vencieron."]
		end
		p.Vacio:Set({ lobo = s.dentro and "atento" or "dormido", titulo = titulo, texto = texto, accion = accion, accion2 = accion2 })
		p.Vacio:Show()
	end
	-- Lo que se sabe de dónde vas.
	local partes = {}
	local porque -- 1.4.9 (U55): el porqué largo va en el globo de «¿Por qué aproximado?»
	if s.dentro then
		local Bj = M.Brujula
		local sala = Bj and Bj.Sala()
		if sala then partes[#partes + 1] = format(L["Estás en: %s."], sala) end
		if s.arte and not s.x then
			local d = p.donde
			if d and d.fuente == "sala" then porque = L["Dentro de las mazmorras el juego no comparte tu posición: la huella marca la sala en la que estás."]
			elseif d and d.fuente == "entrada" then porque = L["Dentro de las mazmorras el juego no comparte tu posición: el camino empieza en la entrada."]
			elseif d then porque = L["Dentro de las mazmorras el juego no comparte tu posición: la huella marca el tramo entre el último jefe y el siguiente."]
			else porque = L["Dentro de las mazmorras el juego no comparte tu posición."] end
			partes[#partes + 1] = d and L["Tu lugar en el plano es aproximado."] or L["El juego no dice dónde estás aquí dentro."]
		end
		if s.piso and #s.pisos > 1 then partes[#partes + 1] = format(L["Piso: %s."], s.pisos[s.piso].nombre) end
		-- 1.4.5 (3): si el juego no trae a sus jefes en el plano, que se sepa.
		if Bj and Bj.RevisarJefesDelJuego then pcall(Bj.RevisarJefesDelJuego, s) end
		if Bj and Bj.SinJefesDelJuego and Bj.SinJefesDelJuego(s.mapa) then
			local n, total = 0, 0
			for _, pz in ipairs(s.pisos) do n = n + #Md.Jefes(pz.mapa) end
			local _, t = D.Cuenta(s.key)
			total = t or 0
			partes[#partes + 1] = format(L["El juego no marca a los jefes de esta mazmorra: Alfa los aprende al pelear con ellos (%d de %d ya en el plano)."], n, total)
		end
		local r = Bj and Bj.Leer(s)
		if r and r.texto then partes[#partes + 1] = r.texto end
		local av = Md.TextoAvance(s.key)
		if av then partes[#partes + 1] = av end
	end
	K.Escribir(ui.estado, table.concat(partes, "  "))
	ui.porqueTexto = porque
	ui.porque:SetShown(porque ~= nil)
	-- 1.4.9 (U55): qué es cada marca y cómo se maneja, en una línea corta.
	ui.pista:SetShown(s.arte ~= nil)
	ui.jefes:Set(s.key and M.V and M.V.DatosMapa and M.V.DatosMapa(s.key) or {})
	-- La flecha se mueve sola solo si hay posición que mover.
	if s.x then N.Cada("mazmorras.mapaDentro", 0.25, Md.Latido) else N.Quitar("mazmorras.mapaDentro") end
	Md.Acomodar()
end
Md.Pintar = pintar

function Md.Latido()
	if not (v and v:IsShown() and ui.s and ui.s.mapa and ui.s.ver == ui.s.mapa) then N.Quitar("mazmorras.mapaDentro") return end
	local x, y = Md.Posicion(ui.s.mapa)
	ui.plano.px, ui.plano.py = x, y
	ui.plano:PonerFlecha()
end

function Md.Acomodar()
	if not (v and v:IsShown()) then return end
	local ancho, alto = v:AnchoCuerpo(), v:AltoCuerpo()
	local m = v.margen or ESP.base
	local y = ESP.base
	-- La barra: pisos a la izquierda, zoom y centrar a la derecha.
	ui.centrar:ClearAllPoints()
	ui.centrar:SetPoint("TOPRIGHT", v.Cuerpo, "TOPRIGHT", -m, -y)
	ui.mas:ClearAllPoints()
	ui.mas:SetPoint("RIGHT", ui.centrar, "LEFT", -ESP.s, 0)
	ui.menos:ClearAllPoints()
	ui.menos:SetPoint("RIGHT", ui.mas, "LEFT", -ESP.xs, 0)
	local derecha = (ui.centrar:IsShown() and (K.num(ui.centrar:GetWidth(), 0) + K.num(ui.mas:GetWidth(), 0) + K.num(ui.menos:GetWidth(), 0) + 3 * ESP.s)) or 0
	if ui.pisos:IsShown() then
		ui.pisos:Acomodar(ancho - derecha - ESP.base)
		ui.pisos:ClearAllPoints()
		ui.pisos:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	end
	local barra = (ui.pisos:IsShown() or ui.centrar:IsShown()) and max(K.ALTO.control, K.num(ui.pisos:GetHeight(), 0)) or 0
	if barra > 0 then y = y + barra + ESP.s end
	-- Abajo: tu avance y el camino de jefes.
	local hJ = ui.jefes:Acomodar(ancho)
	local hE = K.Parrafo(ui.estado, ancho, 3)
	-- 1.4.9 (U55): «¿Por qué aproximado?» y la leyenda, en una fila.
	local wP = ui.porque:IsShown() and K.num(ui.porque:GetWidth(), 120) or 0
	local hL = ui.pista:IsShown() and K.Parrafo(ui.pista, ancho - (wP > 0 and (wP + ESP.s) or 0), 2) or 0
	local hF = max(wP > 0 and K.num(ui.porque:GetHeight(), 22) or 0, hL)
	local abajo = hJ + (hE > 0 and (hE + ESP.s) or 0) + (hF > 0 and (hF + ESP.s) or 0) + ESP.base
	local hp = max(140, alto - y - abajo - ESP.base)
	ui.plano:ClearAllPoints()
	ui.plano:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	ui.plano:SetSize(ancho, hp)
	y = y + hp + ESP.s
	ui.estado:ClearAllPoints()
	ui.estado:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	if hE > 0 then y = y + hE + ESP.s end
	if hF > 0 then
		ui.porque:ClearAllPoints()
		ui.porque:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
		ui.pista:ClearAllPoints()
		ui.pista:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m + (wP > 0 and (wP + ESP.s) or 0), -(y + max(0, floor((hF - hL) / 2))))
		y = y + hF + ESP.s
	end
	ui.jefes:ClearAllPoints()
	ui.jefes:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
	local vh = ui.plano.Vacio:IsShown() and ui.plano.Vacio:Acomodar(ancho - 2 * ESP.l) or 0
	ui.plano.Vacio:ClearAllPoints()
	ui.plano.Vacio:SetPoint("TOP", ui.plano, "TOP", 0, -max(ESP.base, floor((hp - vh) / 2)))
	if ui.s and ui.s.arte then ui.plano:Colocar() end
end

local function armar()
	v = K.Ventana({ nombre = "AlfaMazmorraMapa", titulo = L["Mapa de la mazmorra"], icono = "ic-mazmorra", ancho = 720, alto = 600, capa = "MEDIUM" })
	v.alAcomodar = Md.Acomodar
	ui.pisos = K.Segmentos(v.Cuerpo, { estilo = "pildoras", opciones = {}, alCambiar = function(mapa)
		estado.ver = mapa
		pintar()
	end })
	-- 1.4.7 (U51): «Centrar en mí» igual que en el mapa del mundo (Alfa_Mundo/Ventana.lua):
	-- el mismo ícono (la mira), el mismo nombre y el mismo globo.
	ui.centrar = K.Boton(v.Cuerpo, L["Centrar en mí"], function() ui.plano:Centrar() end,
		{ tipo = "secundario", tam = "chico", icono = "ic-raros" })
	K.ConInfo(ui.centrar, L["Centrar en mí"])
	ui.mas = K.Boton(v.Cuerpo, "+", function() ui.plano:Zoom(ui.plano.zoom * 1.25) end, { tipo = "secundario", tam = "chico", ayuda = L["Acercar (también con la rueda del ratón)"] })
	ui.menos = K.Boton(v.Cuerpo, "-", function() ui.plano:Zoom(ui.plano.zoom * 0.8) end, { tipo = "secundario", tam = "chico", ayuda = L["Alejar"] })
	ui.plano = crearPlano(v.Cuerpo)
	ui.estado = K.Texto(v.Cuerpo, "nota", "textoSuave")
	-- 1.4.9 (U55): el porqué en su globo, y la leyenda con los controles.
	ui.porque = K.Boton(v.Cuerpo, L["¿Por qué aproximado?"], nil, { tipo = "fantasma", tam = "chico", icono = "ic-info" })
	K.ConInfo(ui.porque, function() return L["¿Por qué aproximado?"], ui.porqueTexto end)
	ui.porque:Hide()
	ui.pista = K.Texto(v.Cuerpo, "pequeno", "textoTenue")
	ui.pista:SetJustifyH("LEFT")
	K.Escribir(ui.pista, L["Flecha o huella: tú · Calavera: un jefe (con palomita, vencido) · Rueda: acercar · Arrastra: mover · Clic en una calavera: lo que suelta"])
	ui.jefes = M.Pz.MapaJefes(v.Cuerpo)
	v:HookScript("OnHide", function() N.Quitar("mazmorras.mapaDentro") end)
end

-- verMapa (1.4.5, 9): abrir en ese piso (la brújula: «Ver ese piso»).
function Md.Abrir(verMapa)
	if N.Permitido and not N.Permitido() then return false end
	if not v then armar() end
	estado.ver = type(verMapa) == "number" and verMapa or nil
	v:Abrir()
	pintar()
	return true
end
function Md.VerPiso(mapa) return Md.Abrir(mapa) end
function Md.Alternar() if v and v:IsShown() then v:Cerrar() else Md.Abrir() end end
function Md.Visible() return v ~= nil and v:IsShown() end
function Md.Ventana() return v end
function Md.Plano() return ui.plano end

-- Cambios: de piso o de zona, un jefe vencido.
local function cambio()
	if not Md.Visible() then return end
	N.Una("mazmorras.mapaDentroCambio", 0.5, function() estado.ver = nil pintar() end)
end
for _, ev in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "BOSS_KILL" }) do
	pcall(N.Evento, ev, cambio)
end
-- En combate el plano no toma clics (ni la rueda ni arrastrar).
N.Evento("PLAYER_REGEN_DISABLED", function() for c in pairs(planos) do ratonPlano(c, false) end end)
N.Evento("PLAYER_REGEN_ENABLED", function() for c in pairs(planos) do ratonPlano(c, true) end end)
Md.Planos = planos -- (para el banco)

---------------------------------------------------------------------------
-- El botón en el mapa del juego (solo dentro de una mazmorra que Alfa conoce)
---------------------------------------------------------------------------
local boton
function Md.BotonMapaJuego()
	local W = rawget(_G, "WorldMapFrame")
	if not (W and W.HookScript) then return nil end
	if not boton then
		local host = W.ScrollContainer or W
		boton = K.Boton(W, L["Mapa de Alfa de esta mazmorra"], function() Md.Abrir() end,
			{ tipo = "acento", tam = "chico", icono = "ic-mazmorra", ayuda = L["Su plano con zoom, sus pisos y por dónde vas con tus jefes."] })
		boton:SetPoint("TOP", host, "TOP", 0, -8)
		boton:SetFrameLevel((host:GetFrameLevel() or 1) + 30)
		boton:Hide()
	end
	return boton
end

function Md.RevisarBotonMapa()
	local b = Md.BotonMapaJuego()
	if not b then return end
	local on = N.Get(D.ID, "mapaDentro") ~= false and enInstancia() and D.MazmorraActual() ~= nil
	b:SetShown(on and true or false)
end

N.AlConectar(function()
	local W = rawget(_G, "WorldMapFrame")
	if W and W.HookScript then W:HookScript("OnShow", function() Md.RevisarBotonMapa() end) end
end)

_G.BINDING_NAME_ALFA_MAZMORRA_MAPA = L["Mapa de la mazmorra (por dentro)"]
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.MapaDentro = function() return Md.Alternar() end
AlfaMazmorras.LeerMapaDentro = function() return Md.Leer() end
AlfaMazmorras.AvanceDentro = function(key) return Md.TextoAvance(key or D.MazmorraActual()) end
AlfaMazmorras.CrearPlano = function(padre) return crearPlano(padre) end

-- 1.4.0 (44): al empezar un encuentro, su lugar en el plano (si el juego da tu posición).
N.Evento("ENCOUNTER_START", function(_, _, nombre)
	if N.Secreto and N.Secreto(nombre) then return end
	if not enInstancia() then return end
	local mapa = cmap("GetBestMapForUnit", "player")
	local info = type(mapa) == "number" and infoMapa(mapa)
	if not (info and tonumber(leer(info.mapType)) == DUNGEON) then return end
	local x, y = Md.Posicion(mapa)
	if x and Md.Aprender(mapa, nombre, x, y) and v and v:IsShown() then N.FueraDeCombate("mazmorras.mapaJefes", pintar) end
end)

-- 1.4.9 (U57): la primera vez que entras a una mazmorra (en esta cuenta), Lya
-- ofrece su mapa por dentro, una sola vez (K.Aviso: con Lya a la vista lo dice
-- ella). Solo si el juego trae su plano; nunca en combate; con calma (N.AlLibre).
--   Md.OfrecerPrimeraVez() -> true si lo ofreció
function Md.OfrecerPrimeraVez()
	if enCombate() or N.Get(D.ID, "mapaDentro") == false or not enInstancia() then return false end
	local key = D.MazmorraActual and D.MazmorraActual()
	if not key then return false end
	local d = N.Datos(D.ID)
	if type(d.mapaOfrecido) ~= "table" then d.mapaOfrecido = {} end
	if d.mapaOfrecido[key] then return false end
	local s = Md.Leer()
	if not (s and s.dentro and s.arte) then return false end
	d.mapaOfrecido[key] = true
	K.Aviso({ id = "mazmorras.mapaPrimeraVez", titulo = format(L["Primera vez en %s"], D.Nombre(key) or key),
		texto = L["¿Te enseño su mapa por dentro? Ahí ves sus pisos, sus jefes y por dónde vas."],
		icono = "ic-mazmorra", tono = "mazmorra", modulo = "mazmorras", duracion = 14, prioridad = 3,
		accion = { texto = L["Ver el mapa"], alClic = function() Md.Abrir() end } })
	return true
end
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.Despues(7, function()
		N.FueraDeCombate("mazmorras.mapaPrimeraVez", function()
			local libre = N.AlLibre or function(_, f) f() end
			libre("mazmorras.mapaPrimeraVez", function() Md.OfrecerPrimeraVez() end, 3)
		end)
	end)
end)
