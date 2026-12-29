-- Alfa - Mazmorras: la tarjeta de la tirada, junto a la ventana de tirada del juego (1.8.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Mientras se tira un objeto, al lado de cada ventana de tirada del juego (GroupLootFrame1..4, en
-- GroupLootContainer) sale una tarjeta chica con lo que ya eligió cada uno: dado (necesidad), moneda
-- (codicia), desencantar o ✕ (pasó), su número y su nombre en el color de su clase; quien gana va arriba
-- con una palomita y abajo, quiénes todavía no eligen. Al terminar se queda QUEDA segundos y se va (con
-- «Menos movimiento», sin desvanecerse).
--
-- Dónde: a la derecha de su ventana (a la izquierda si no cabe), dentro del hueco que el juego le da a esa
-- ventana (GroupLootContainer.reservedSize): nunca encima de sus botones, de otra ventana ni de
-- AlfaLootNeeds (que va debajo del contenedor). Cuando eliges, el juego quita su ventana pero la tirada
-- sigue para los demás: la tarjeta se queda donde estaba; si otra ventana toma ese lugar, sube.
-- Sin ventana (no te tocaba tirar, o la interfaz de mando), las tarjetas van en esa misma columna.
--
-- No toma el ratón (EnableMouse(false), ningún script de ratón: reglas de la 1.4.1) y no es un marco
-- seguro: se puede mostrar y mover en pelea. Ajuste: mazmorras.tarjetaTiradas (prendido de fábrica).
--   Tt.Tarjetas() -> { marco, ... } las de ahora (para las pruebas) ; Tt.Refrescar()

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local K = N.Kit
local Ti = M.Tiradas

local type, ipairs, pairs, tostring, rawget, pcall = type, ipairs, pairs, tostring, rawget, pcall
local floor, max, min = math.floor, math.max, math.min
local concat, format = table.concat, string.format

local Tt = {}
M.TarjetaTirada = Tt

local ID = D.ID
local ANCHO = 216
local PAD = 5
local CABEZA = 16
local HUECO = 3
local FILA = 13
local ICONO = 12
local NUM = 24
local SEP = 8
local SLOT = 100   -- el hueco de cada ventana de tirada (GroupLootContainer.reservedSize)
local MARCOS = 4   -- NUM_GROUP_LOOT_FRAMES
local TOPE = 6     -- tarjetas a la vez

local DADO = "Interface\\Buttons\\UI-GroupLoot-Dice-Up"
local MONEDA = "Interface\\Buttons\\UI-GroupLoot-Coin-Up"
local PASO = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local DESENCANTAR = "Interface\\Buttons\\UI-GroupLoot-DE-Up"
local ICONO_DE = { n = DADO, s = DADO, t = MONEDA, c = MONEDA, d = DESENCANTAR, p = PASO }
local GRIS = { s = true, t = true } -- (la secundaria y la transfiguración: el mismo dibujo, apagado)

local function activa() return N.Get(ID, "tarjetaTiradas") ~= false end
local function reloj() return (GetTime and GetTime()) or 0 end

local function num(v) return N.LeerNumero(v) end
local function llamar(o, m, ...)
	if type(o) ~= "table" or type(o[m]) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(o[m], o, ...)
	if not ok then return nil end
	return a, b, c, d
end

---------------------------------------------------------------------------
-- Las ventanas del juego
---------------------------------------------------------------------------
local function slot()
	local c = rawget(_G, "GroupLootContainer")
	local s = type(c) == "table" and num(rawget(c, "reservedSize"))
	return (s and s > 40) and s or SLOT
end

-- La ventana de tirada del juego que enseña ese rollID | nil
local function ventanaDe(r)
	if not r then return nil end
	for i = 1, MARCOS do
		local f = rawget(_G, "GroupLootFrame" .. i)
		if type(f) == "table" and N.Si(llamar(f, "IsShown")) and num(rawget(f, "rollID")) == r then return f end
	end
	return nil
end

-- Las ventanas de tirada a la vista: { { l, b, r, t }, ... } en coordenadas de pantalla (unidades de UIParent)
local function rect(f)
	local l, b, w, h = llamar(f, "GetRect")
	l, b, w, h = num(l), num(b), num(w), num(h)
	if not (l and b and w and h) then return nil end
	local e = num(llamar(f, "GetEffectiveScale")) or 1
	local u = num(llamar(UIParent, "GetEffectiveScale")) or 1
	local k = e / u
	return { l * k, b * k, (l + w) * k, (b + h) * k }
end
local function cruzan(a, b) return a and b and a[1] < b[3] - 0.5 and b[1] < a[3] - 0.5 and a[2] < b[4] - 0.5 and b[2] < a[4] - 0.5 end

local function ventanasVisibles()
	local out = {}
	for i = 1, MARCOS do
		local f = rawget(_G, "GroupLootFrame" .. i)
		if type(f) == "table" and N.Si(llamar(f, "IsShown")) then out[#out + 1] = rect(f) end
	end
	local nec = rawget(_G, "AlfaLootNeeds")
	if type(nec) == "table" and N.Si(llamar(nec, "IsShown")) then out[#out + 1] = rect(nec) end
	return out
end

---------------------------------------------------------------------------
-- Una tarjeta
---------------------------------------------------------------------------
local tarjetas = {}  -- marco -> true (el montón)
local de = {}        -- e -> marco
local lineas         -- líneas que caben (con la letra de ahora)

local function crearFila(c)
	local f = {}
	f.icono = c:CreateTexture(nil, "ARTWORK")
	f.icono:SetSize(ICONO, ICONO)
	f.num = K.Texto(c, "pequeno", "texto")
	f.num:SetJustifyH("RIGHT")
	f.num:SetWidth(NUM)
	f.nombre = K.Texto(c, "pequeno", "texto")
	f.palomita = K.Icono(c, "ic-exito", ICONO, "exito")
	return f
end

local function crear(i)
	local c = CreateFrame("Frame", "AlfaTirada" .. i, N.Capa or UIParent)
	c:SetFrameStrata("HIGH")
	c:SetClampedToScreen(true)
	c:SetWidth(ANCHO)
	c:EnableMouse(false)
	if K.SinRaton then K.SinRaton(c, "la tarjeta de la tirada") end
	c.caja = K.Caja(c, { corte = K.CORTE.panel })
	c.icono = c:CreateTexture(nil, "ARTWORK")
	c.icono:SetSize(CABEZA, CABEZA)
	c.icono:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, -PAD)
	c.titulo = K.Texto(c, "etiqueta", "texto")
	c.titulo:SetPoint("LEFT", c.icono, "RIGHT", 4, 0)
	c.filas = {}
	c.lineas = {}
	c:Hide()
	tarjetas[c] = true
	return c
end

local function libre()
	local n = 0
	for c in pairs(tarjetas) do
		n = n + 1
		if not c.alfaE then return c end
	end
	if n >= TOPE then return nil end
	return crear(n + 1)
end

local function soltar(c)
	if c.alfaE then de[c.alfaE] = nil end
	c.alfaE, c.alfaVentana, c.alfaFija, c.alfaYendo = nil, nil, nil, nil
	if K.PararAnimacion then K.PararAnimacion(c, "alpha") end
	c:SetAlpha(1)
	c:Hide()
end

local function cuantasLineas()
	-- (con «Letra más grande» la fila crece y caben menos)
	local alto = max(FILA, (K.Tamano and K.Tamano("pequeno") or 11) + 2)
	return max(2, floor((slot() - 4 - PAD * 2 - CABEZA - HUECO) / alto)), alto
end

local function nombres(lista, tope)
	local t = {}
	for i = 1, min(#lista, tope) do t[i] = lista[i] end
	local s = concat(t, ", ")
	if #lista > tope then s = s .. " " .. format(L["y %d más"], #lista - tope) end
	return s
end

-- Una línea con nombres que cabe en `ancho`: con 3 nombres, 2, 1 y si no, la cuenta.
-- l = { texto } | { lista, uno, varios, cuenta, cuentaUno }
local function escribirLinea(fs, l, ancho)
	if l.texto then
		K.Escribir(fs, l.texto)
		K.Encajar(fs, ancho, { "pequeno" })
		return
	end
	local lista = l.lista
	fs:SetWidth(0)
	for n = min(3, #lista), 1, -1 do
		K.Escribir(fs, format(#lista == 1 and l.uno or l.varios, nombres(lista, n)))
		if K.AnchoTexto(fs) <= ancho then
			K.Encajar(fs, ancho, { "pequeno" })
			return
		end
	end
	K.Escribir(fs, format(#lista == 1 and l.cuentaUno or l.cuenta, #lista))
	K.Encajar(fs, ancho, { "pequeno" })
end

-- Lo que dice la tarjeta: filas { el, x, n, c, g } y líneas de texto al final.
local function contenido(e, cupo)
	local js = Ti.Jugadores(e)
	local eligen, pasan, esperan = {}, {}, {}
	for _, p in ipairs(js) do
		if p.el == "p" then pasan[#pasan + 1] = p
		elseif p.el then eligen[#eligen + 1] = p
		else esperan[#esperan + 1] = p.n end
	end
	local v = Ti.Vivo(e)
	local ocultos = v and v.ocultos or 0
	local extra = {}
	-- 1.9.9 (6): la que persigues en Planes (Perseguir.lua)
	if e.id and M.Perseguir and M.Perseguir.Busco(e.id) then extra[1] = { texto = L["¡Es la que buscas!"], color = "acento" } end
	if e.tp then extra[#extra + 1] = { texto = L["Todos pasaron"] } end
	if e.emp then extra[#extra + 1] = { texto = L["Empate: el juego volvió a tirar"] } end
	local espera
	if not e.fin and (#esperan > 0 or ocultos > 0) then
		if ocultos > 0 then
			local n = #esperan + ocultos
			espera = { texto = format(n == 1 and L["%d todavía no elige"] or L["%d todavía no eligen"], n) }
		else
			espera = { lista = esperan, uno = L["Todavía no elige: %s"], varios = L["Todavía no eligen: %s"],
				cuenta = L["%d todavía no eligen"], cuentaUno = L["%d todavía no elige"] }
		end
	end
	-- 1.8.8 (grupo, M2): en una banda de 40 tu fila no se queda en «y N más»: va justo después de quien gana.
	for i, p in ipairs(eligen) do
		if p.yo and i > 1 and not p.g then
			table.remove(eligen, i)
			table.insert(eligen, (eligen[1] and eligen[1].g) and 2 or 1, p)
			break
		end
	end
	local filas = {}
	-- Lo que cabe: las elecciones primero; si todos los que pasaron no caben, van en una línea.
	local libres = cupo - #extra - (espera and 1 or 0)
	local pasoEnLinea = #pasan > 0 and (libres - #eligen) < #pasan
	if pasoEnLinea then libres = libres - 1 end
	for i = 1, min(#eligen, max(0, libres)) do filas[#filas + 1] = eligen[i] end
	local sobran = #eligen - #filas
	if not pasoEnLinea then
		for _, p in ipairs(pasan) do filas[#filas + 1] = p end
	end
	local textos = {}
	for _, t in ipairs(extra) do textos[#textos + 1] = t end
	if sobran > 0 then
		-- (la última fila deja su lugar a «y N más»)
		if #filas > 0 then filas[#filas] = nil sobran = sobran + 1 end
		textos[#textos + 1] = { texto = format(L["y %d más"], sobran) }
	end
	if pasoEnLinea then
		local n = {}
		for _, p in ipairs(pasan) do n[#n + 1] = p.n end
		textos[#textos + 1] = { lista = n, uno = L["Pasó: %s"], varios = L["Pasaron: %s"], cuenta = L["%d pasaron"], cuentaUno = L["%d pasó"] }
	end
	if espera then textos[#textos + 1] = espera end
	return filas, textos
end

local function colorClase(clase)
	-- (sin clase, el color de siempre: K.ColorClase(nil) daría la tuya)
	if type(clase) ~= "string" or clase == "" then return "texto" end
	local r, g, b = K.ColorClase(clase)
	if not r then return "texto" end
	r, g, b = K.Legible(r, g, b)
	return { r, g, b, 1 }
end

local function pintar(c, e)
	local cupo, alto = cuantasLineas()
	local filas, textos = contenido(e, cupo)
	-- Cabecera: el objeto con su ícono y el color de su calidad
	local icono = e.id and N.Cliente and N.Cliente.IconoObjeto and D.Llamar(N.Cliente.IconoObjeto, e.id)
	c.icono:SetTexture(icono or "Interface\\Icons\\INV_Misc_QuestionMark")
	local nombre = e.link and e.link:match("|h%[(.-)%]|h") or L["Objeto"]
	K.Escribir(c.titulo, nombre)
	local q = e.q or (M.Historial and M.Historial.Calidad(e.link))
	local r, g, b
	if q and K.ColorDeCalidad then r, g, b = K.ColorDeCalidad(q) end
	if type(r) == "number" then
		r, g, b = K.Legible(r, g, b)
		K.ColorTexto(c.titulo, { r, g, b, 1 })
	else
		K.ColorTexto(c.titulo, "texto")
	end
	K.Encajar(c.titulo, ANCHO - PAD * 2 - CABEZA - 4, { "etiqueta", "pequeno" })
	-- Las filas
	local y = -(PAD + CABEZA + HUECO)
	for i, p in ipairs(filas) do
		local f = c.filas[i] or crearFila(c)
		c.filas[i] = f
		f.icono:ClearAllPoints()
		f.icono:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, y - floor((alto - ICONO) / 2))
		f.icono:SetTexture(ICONO_DE[p.el] or PASO)
		f.icono:SetDesaturated(GRIS[p.el] or false)
		f.num:ClearAllPoints()
		f.num:SetPoint("LEFT", f.icono, "RIGHT", 2, 0)
		K.Escribir(f.num, p.x and tostring(p.x) or (p.el == "p" and "" or "\226\128\148"))
		f.nombre:ClearAllPoints()
		f.nombre:SetPoint("LEFT", f.num, "RIGHT", 6, 0)
		K.Escribir(f.nombre, p.n)
		K.ColorTexto(f.nombre, colorClase(p.c))
		local anchoNombre = ANCHO - PAD * 2 - ICONO - 2 - NUM - 6 - (p.g and (ICONO + 4) or 0)
		K.Encajar(f.nombre, anchoNombre, { "pequeno" })
		f.palomita:ClearAllPoints()
		f.palomita:SetPoint("TOPRIGHT", c, "TOPRIGHT", -PAD, y - floor((alto - ICONO) / 2))
		f.icono:Show() f.num:Show() f.nombre:Show()
		if p.g then f.palomita:Show() else f.palomita:Hide() end
		y = y - alto
	end
	for i = #filas + 1, #c.filas do
		local f = c.filas[i]
		f.icono:Hide() f.num:Hide() f.nombre:Hide() f.palomita:Hide()
	end
	c.lineas = c.lineas or {}
	for i, l in ipairs(textos) do
		local fs = c.lineas[i] or K.Texto(c, "pequeno", "textoSuave")
		c.lineas[i] = fs
		K.ColorTexto(fs, l.color or "textoSuave")
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, y - floor((alto - 11) / 2))
		escribirLinea(fs, l, ANCHO - PAD * 2)
		fs:Show()
		y = y - alto
	end
	for i = #textos + 1, #c.lineas do c.lineas[i]:Hide() end
	c:SetHeight(min(slot() - 4, floor(-y + PAD + 0.5)))
end

---------------------------------------------------------------------------
-- Dónde va cada una
---------------------------------------------------------------------------
local function rectTarjeta(c) return rect(c) end

-- Fija la tarjeta donde está ahora (para cuando su ventana se va).
local function fijar(c)
	local r = rect(c)
	if not r then return false end
	local u = num(llamar(UIParent, "GetEffectiveScale")) or 1
	local e = num(llamar(c, "GetEffectiveScale")) or u
	local k = u / e
	c:ClearAllPoints()
	c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", r[1] * k, r[2] * k)
	c.alfaFija = { r[1], r[2] }
	return true
end

-- La columna de las que no tienen ventana: al lado del contenedor del juego, o abajo al centro.
local function columna()
	local cont = rawget(_G, "GroupLootContainer")
	local r = type(cont) == "table" and rect(cont)
	local ancho = num(llamar(UIParent, "GetWidth")) or 1024
	if r and r[3] > r[1] then
		local centro = (r[1] + r[3]) / 2
		return centro + 277 / 2 + SEP, r[2] + 2
	end
	return ancho / 2 + 277 / 2 + SEP, 190
end

local function moverA(c, x, y)
	local u = num(llamar(UIParent, "GetEffectiveScale")) or 1
	local e = num(llamar(c, "GetEffectiveScale")) or u
	local k = u / e
	c:ClearAllPoints()
	c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x * k, y * k)
	c.alfaFija = { x, y }
end

local function anclar(c, f)
	local fh = num(llamar(f, "GetHeight")) or 67
	local dy = -(slot() - fh) / 2 + 2
	local fr = rect(f)
	local anchoUI = num(llamar(UIParent, "GetWidth")) or 1024
	c:ClearAllPoints()
	if fr and fr[3] + SEP + ANCHO > anchoUI then
		c:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", -SEP, dy)
	else
		c:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", SEP, dy)
	end
	c.alfaVentana, c.alfaFija = f, nil
end

local function acomodar()
	local ocupado = ventanasVisibles()
	-- 1) las que tienen su ventana a la vista, pegadas a ella
	local sueltas = {}
	for c in pairs(tarjetas) do
		if c.alfaE and c:IsShown() then
			local v = Ti.Vivo(c.alfaE)
			local f = v and not c.alfaE.fin and ventanaDe(v.r)
			if f then
				anclar(c, f)
				ocupado[#ocupado + 1] = rect(c)
			else
				sueltas[#sueltas + 1] = c
			end
		end
	end
	-- 2) las demás: donde estaban (si su ventana se fue) o en la columna; si chocan, suben
	table.sort(sueltas, function(a, b) return (a.alfaE.t or 0) < (b.alfaE.t or 0) end)
	local alto = num(llamar(UIParent, "GetHeight")) or 768
	for _, c in ipairs(sueltas) do
		if c.alfaVentana and not c.alfaFija then fijar(c) end
		c.alfaVentana = nil
		if not c.alfaFija then
			local x, y = columna()
			moverA(c, x, y)
		end
		local x, y = c.alfaFija[1], c.alfaFija[2]
		local h = num(llamar(c, "GetHeight")) or 60
		local vueltas = 0
		local function choca()
			local r = { x, y, x + ANCHO, y + h }
			for _, o in ipairs(ocupado) do if cruzan(r, o) then return o end end
			return nil
		end
		local o = choca()
		while o and vueltas < 12 do
			y = o[4] + 4
			vueltas = vueltas + 1
			o = choca()
		end
		if y + h > alto then
			c:Hide()
		else
			if y ~= c.alfaFija[2] then moverA(c, x, y) end
			ocupado[#ocupado + 1] = { x, y, x + ANCHO, y + h }
		end
	end
end

---------------------------------------------------------------------------
-- Refrescar
---------------------------------------------------------------------------
local function irse(c)
	if c.alfaYendo then return end
	c.alfaYendo = true
	if K.MenosMovimiento() or not K.Animar then
		soltar(c)
		return
	end
	K.Animar(c, "alpha", c:GetAlpha(), 0, K.ANIM and K.ANIM.lento or 0.2, "out", function() soltar(c) end)
end

function Tt.Refrescar()
	if not activa() then
		for c in pairs(tarjetas) do if c.alfaE then soltar(c) end end
		N.Quitar("mazmorras.tarjetaTiradas")
		return
	end
	local vivas = Ti.Vivas()
	local siguen = {}
	for _, e in ipairs(vivas) do siguen[e] = true end
	-- Las que ya no van
	for c in pairs(tarjetas) do
		if c.alfaE and not siguen[c.alfaE] then irse(c) end
	end
	for _, e in ipairs(vivas) do
		local c = de[e]
		if not c then
			c = libre()
			if c then
				c.alfaE, de[e] = e, c
				c:SetAlpha(1)
			end
		end
		if c and not c.alfaYendo then
			pintar(c, e)
			c:Show()
		end
	end
	acomodar()
	if #vivas > 0 then
		if not N.HayTarea("mazmorras.tarjetaTiradas") then N.Cada("mazmorras.tarjetaTiradas", 1, Tt.Refrescar) end
	else
		N.Quitar("mazmorras.tarjetaTiradas")
	end
end

local function pronto() N.Despues(0, function() N.Intentar("mazmorras.tarjetaTiradas", Tt.Refrescar) end) end
Ti.AlCambiar(function() pronto() end)
-- (el juego pone y quita sus ventanas en estos mismos eventos: un cuadro después ya están)
for _, ev in ipairs({ "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "LOOT_ROLLS_COMPLETE" }) do
	N.Evento(ev, pronto)
end

function Tt.Tarjetas()
	local out = {}
	for c in pairs(tarjetas) do
		if c.alfaE and c:IsShown() then out[#out + 1] = c end
	end
	table.sort(out, function(a, b) return (a.alfaE.t or 0) < (b.alfaE.t or 0) end)
	return out
end
function Tt.De(e) return de[e] end
Tt.Rect = rectTarjeta
