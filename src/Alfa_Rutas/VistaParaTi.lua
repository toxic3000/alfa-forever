-- Alfa - Rutas: la pestaña «Para ti» de Misiones (1.8.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Decidido con Toxic (17/12): una pestaña entre «Mis misiones» y «Mazmorras» que funciona como lanzador. Arriba,
-- cuatro filtros (Subir de nivel, Objetos para ti, Cadenas, Mazmorras y oro); debajo, un renglón de dos líneas por
-- idea, con su ícono, y «Ir» a la derecha:
--   1.ª línea: el nombre y, tenue, «· misión» / «· cadena de N» / «· mazmorra» / «· vuelta de oro»;
--   2.ª línea, tenue: la zona; sus niveles en el color de tu nivel; de quién es (Disputada, De la Horda, Santuario;
--      nada si es tuya); a cuántos minutos; lo que ganas (experiencia, oro o el premio en el color de su calidad, con
--      «mejora +N %»); y el peligro (Élite, De grupo, nivel alto).
-- Abajo, una línea: lo que ya llevas está en Mis misiones (aquí no se repite).
--
-- No calcula nada: lee ParaTi.lua (la única cuenta) y le pide que se ponga al día solo mientras la pestaña está a la
-- vista. «Ir» cambia lo que sigues (Pt.Ir): el recuadro y la flecha a la vez.

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local Pt = M.ParaTi
local ESP = K.ESP

local type, ipairs, pairs, tonumber, format, max, min, floor, concat = type, ipairs, pairs, tonumber, string.format, math.max, math.min, math.floor, table.concat

local ID = "parati"
local vista, t, ui = nil, nil, {}
local SEP = "  \194\183  "
local CASI = "\226\137\136 " -- «≈ »

local FILTROS = {
	{ valor = "nivel", texto = L["Subir de nivel"], ayuda = L["Las misiones que más experiencia te dan por minuto, de las que puedes tomar ya."] },
	{ valor = "objetos", texto = L["Objetos para ti"], ayuda = L["Misiones a tu alcance que te dan algo que te sirve: una pieza que mejora la tuya o una bolsa más grande."] },
	{ valor = "cadenas", texto = L["Cadenas"], ayuda = L["Cadenas de misiones que puedes empezar ya y acaban en un premio."] },
	{ valor = "oro", texto = L["Mazmorras y oro"], ayuda = L["La mazmorra de tu nivel y una vuelta para hacer oro."] },
}
-- 1.9.3: cuánto peligro quieres (Pt.Modo): qué ganas y a qué te arriesgas, dicho en una línea al elegirlo.
local PELIGRO = {
	{ valor = "tranquilo", texto = L["Tranquilo [peligro]"], ayuda = L["Misiones fáciles, sin élites ni grupo y, si se puede, fuera de zonas disputadas. Cada una da menos: van más."] },
	{ valor = "equilibrado", texto = L["Equilibrado [peligro]"], ayuda = L["Lo que más experiencia te da por minuto a solas. Puede haber misiones de más nivel y zonas disputadas."] },
	{ valor = "arriesgado", texto = L["Arriesgado [peligro]"], ayuda = L["Misiones de más nivel, de élite y de grupo: cada una da más, pero puedes caer y pueden atacarte en zonas disputadas."] },
}
local AYUDA_PELIGRO = {}
for _, p in ipairs(PELIGRO) do AYUDA_PELIGRO[p.valor] = p.ayuda end

local VALIDO = {}
for _, f in ipairs(FILTROS) do VALIDO[f.valor] = true end

local ICONO = { mision = "ic-misiones", cadena = "ic-ruta", mazmorra = "ic-mazmorra", oro = "ic-oro" }
local TONO = { mision = "acento", cadena = "acento", mazmorra = "mazmorra", oro = "oro" }

local function filtroGuardado()
	local f = M.Personaje().paratiFiltro
	return VALIDO[f] and f or "nivel"
end

local function color(token, texto) return "|c" .. K.Hex(token) .. texto .. "|r" end

---------------------------------------------------------------------------
-- Lo que dice cada renglón
---------------------------------------------------------------------------

local function miBando()
	local ok, f = pcall(UnitFactionGroup, "player")
	f = ok and N.Leer(f) or nil
	return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

local function nivelJugador() return N.LeerNumero(UnitLevel and UnitLevel("player"), 1) or 1 end

local function titulo(d) return Pt.Titulo(d) end -- (1.8.2, 6: el mismo para el recuadro y Mis misiones)

local function deTipo(d)
	if d.tipo == "cadena" then return format(L["cadena de %d"], d.n or 2) end
	if d.tipo == "mazmorra" then return L["mazmorra"] end
	if d.tipo == "oro" then return format(L["vuelta de %d min"], d.minutos or 30) end
	return L["misión"]
end

local function nombrePremio(id)
	local nombre = M.NombreConocido(id)
	if not nombre then return nil end
	local q = M.BD.Calidad and tonumber(M.BD.Calidad(id))
	local r, g, b
	if q and K.ColorDeCalidad then r, g, b = K.ColorDeCalidad(q) end
	if r then return format("|cff%02x%02x%02x%s|r", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5), nombre) end
	return nombre
end

local function ganancia(d)
	local partes = {}
	local pr = d.premio
	-- (en «Subir de nivel» lo que cuenta es la experiencia; si además te da algo que te sirve, se dice corto)
	if d.filtro == "nivel" and (d.xp or 0) > 0 then
		local s = color("acento", format(L["%s XP"], M.Miles(d.xp)))
		if pr and pr.id then s = s .. " " .. color("exito", "+ " .. L["mejora"]) end
		return s
	end
	if pr and pr.id and (d.tipo ~= "cadena" or d.sirve ~= false) then
		-- (sin el nombre todavía: «un objeto»; el nombre llega para la próxima vez que se pinte)
		local nombre = nombrePremio(pr.id) or L["un objeto"]
		do
			local s = format(L["premio: %s"], nombre)
			if pr.casillas then
				s = s .. " " .. color("exito", format(L["(%d casillas)"], pr.casillas))
			elseif pr.pct and pr.pct > 0 then
				s = s .. " " .. color("exito", (pr.aprox and CASI or "") .. format(L["mejora +%d %%"], max(1, floor(pr.pct + 0.5))))
			elseif pr.vacia or (pr.delta and pr.delta > 0) then
				s = s .. " " .. color("exito", (pr.aprox and CASI or "") .. L["mejora"])
			end
			partes[#partes + 1] = s
		end
	end
	if d.tipo == "oro" and d.cifra then partes[#partes + 1] = color("oro", d.cifra) end
	-- 1.8.2 (7): la mazmorra que subió a «Subir de nivel» dice por qué, con tus números (N.SuHora)
	if d.tipo == "mazmorra" and d.veces then
		partes[#partes + 1] = color("exito", format(L["en mazmorras haces %d veces más"], floor(d.veces + 0.5)))
	end
	if d.tipo == "mazmorra" and (d.recoger or 0) > 0 then
		partes[#partes + 1] = color("acento", M.Plural(d.recoger, L["%d misión para recoger"], L["%d misiones para recoger"]))
	end
	if #partes == 0 and (d.xp or 0) > 0 then partes[#partes + 1] = color("acento", format(L["%s XP"], M.Miles(d.xp))) end
	if #partes == 0 and (d.oro or 0) >= 100 and N.DineroTexto then partes[#partes + 1] = N.DineroTexto(d.oro, true) end
	return #partes > 0 and concat(partes, SEP) or nil
end

local function textoBando(b)
	local mio = miBando()
	if b == "disputada" then return color("aviso", L["Disputada"]) end
	if b == "santuario" then return L["Santuario"] end
	if (b == "A" or b == "H") and mio and b ~= mio then
		return color("peligro", b == "A" and L["De la Alianza"] or L["De la Horda"])
	end
	return nil
end

local function textoPeligro(pe)
	if not pe then return nil end
	local partes = {}
	if pe.grupo then partes[#partes + 1] = color("aviso", L["De grupo"])
	elseif pe.elite then partes[#partes + 1] = color("aviso", L["Élite"]) end
	if pe.alto then partes[#partes + 1] = color("peligro", format(L["nivel alto (+%d)"], pe.alto)) end
	return #partes > 0 and concat(partes, SEP) or nil
end

-- La 2.ª línea: { zona, niveles, bando, minutos, ganancia, peligro } (lo que haya). -> texto, cuántos datos
function M.LineaParaTi(d)
	local partes = {}
	local zona = d.mapa and M.Zona(d.mapa)
	if zona then partes[#partes + 1] = zona end
	local Z = N.Zonas
	if d.lo and d.hi and Z and Z.TextoNiveles then
		local txt = Z.TextoNiveles(d.lo, d.hi)
		local tok = N.ColorNiveles and N.ColorNiveles(d.lo, d.hi, nivelJugador())
		if type(tok) == "string" and tok ~= "textDim" then txt = color(tok, txt) end
		partes[#partes + 1] = txt
	end
	local b = textoBando(d.bando)
	if b then partes[#partes + 1] = b end
	if d.seg then
		if d.seg >= M.LEJOS then partes[#partes + 1] = L["en otro continente"]
		else partes[#partes + 1] = format(L["a %s"], M.Minutos(d.seg)) end
	end
	-- 1.8.8 (4, mazmorras): lo que tardas tú dentro (tus vueltas; solo si ya la hiciste completa)
	if d.tipo == "mazmorra" and d.duracion then
		partes[#partes + 1] = format(d.duracionDe == "mejor" and L["tu mejor: %s dentro"] or L["unos %s dentro"], M.Minutos(d.duracion))
	end
	local g = ganancia(d)
	if g then partes[#partes + 1] = g end
	if d.filtro == "nivel" and d.mapa then -- 1.9.9 (7): por qué va arriba o abajo (las cifras, en el globo de «Ir»)
		local si, mas = Pt.TextoZona(d.mapa)
		if si then partes[#partes + 1] = mas and color("exito", L["aquí rindes más"]) or L["aquí rindes menos"] end
	end
	local pe = textoPeligro(d.peligro)
	if pe then partes[#partes + 1] = pe end
	if d.caidas then partes[#partes + 1] = color("aviso", L["ya caíste ahí"]) end -- 1.9.4 (6)
	return concat(partes, SEP), #partes
end

-- 1.8.2 (7): tu ritmo medido en esa actividad (N.SuHora), para el globo de «Ir».
local function tuRitmo(d)
	local r = d.suHora
	if not r then return nil end
	local donde = (r.act == "mazmorra" and L["en mazmorras"]) or (r.act == "caza" and L["cazando"]) or L["en misiones"]
	-- 1.9.8 (5): con lo que recoges, si ya se midió
	local oro = (r.oroEst or 0) >= 100 and (d.tipo == "oro" or d.tipo == "mazmorra") and N.DineroTexto
		and format(L["Tú, %s: unos %s por hora, contando lo que recoges (estimado)."], donde, M.VueltaOro.Unos(floor(r.oroEst))) or nil
	if oro and d.tipo == "mazmorra" and (r.xpHora or 0) > 0 then
		return format(L["Tú, %s: %s XP por hora."], donde, M.Miles(r.xpHora)) .. " " .. oro
	end
	if oro then return oro end
	if d.tipo == "oro" and (r.oroHora or 0) >= 100 and N.DineroTexto then
		return format(L["Tú, %s: %s por hora."], donde, N.DineroTexto(floor(r.oroHora), true))
	end
	if (r.xpHora or 0) > 0 then return format(L["Tú, %s: %s XP por hora."], donde, M.Miles(r.xpHora)) end
	return nil
end

-- Qué hace «Ir» con ese renglón (en su globo).
local function queHaceIr(d)
	local que
	if d.tipo == "mazmorra" then que = L["Recojo sus misiones y te llevo a la entrada. Lo sigues en tu recuadro y con la flecha."]
	elseif d.tipo == "oro" then que = L["Armo una vuelta de oro de 30 minutos. Al terminar vuelves a lo que seguías."]
	elseif d.tipo == "cadena" then que = L["Armo el plan con lo que va antes, en orden. Lo sigues en tu recuadro y con la flecha; al terminar vuelves a lo de antes."]
	else que = L["Te llevo a tomarla, a hacerla y a entregarla. Lo sigues en tu recuadro y con la flecha; al terminar vuelves a lo de antes."] end
	-- 1.9.4 (2): de dónde sale esa experiencia
	local c = d.filtro == "nivel" and d.tipo == "mision" and d.cand
	local x = c and M.Rinde.Texto(c.xp, c.entregar, c.enemigos, true)
	if x then que = que .. "\n\n" .. x end
	local z = d.filtro == "nivel" and d.mapa and Pt.TextoZona(d.mapa)
	if z then que = que .. "\n\n" .. z end
	local r = tuRitmo(d)
	return r and (que .. "\n\n" .. r) or que
end

---------------------------------------------------------------------------
-- El renglón y la lista
---------------------------------------------------------------------------
local function filaParaTi(p)
	local f = CreateFrame("Frame", nil, p)
	f.Icono = K.Icono(f, "ic-misiones", 16, "acento")
	f.Titulo = K.Texto(f, "cuerpo", "texto")
	f.Sub = K.Texto(f, "pequeno", "textoTenue")
	f.Ir = K.Boton(f, L["Ir"], function(b)
		local d = b:GetParent().alfaDatos
		if d then Pt.Ir(d) end
	end, { tipo = "secundario", tam = "chico" })
	-- 1.8.2 (10): de élite o de grupo, «Pedir grupo» deja el mensaje en tu caja del chat (tú das Intro)
	f.Pedir = K.Boton(f, L["Pedir grupo"], function(b)
		local d = b:GetParent().alfaDatos
		if d then Pt.PedirGrupo(d) end
	end, { tipo = "fantasma", tam = "chico" })
	f.Pedir.alfaUso = "pedirGrupo"
	K.ConInfo(f.Pedir, L["Pedir grupo"], L["Te dejo escrito en tu chat «Busco grupo para…» con el enlace. Tú eliges el canal y lo mandas con Intro."])
	f.Linea = K.Plano(f, "linea", "BORDER")
	f.Linea:SetHeight(1)
	f.Linea:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", ESP.m, 0)
	f.Linea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ESP.m, 0)
	function f:Set(d)
		self.alfaDatos = d
		K.SetIcono(self.Icono, ICONO[d.tipo] or "ic-misiones", TONO[d.tipo] or "acento")
		K.Escribir(self.Titulo, titulo(d) .. " " .. color("textoTenue", "\194\183 " .. deTipo(d)))
		local linea, n = M.LineaParaTi(d)
		self.alfaDatosLinea = n
		K.Escribir(self.Sub, linea)
		self.Ir.alfaUso = "ir." .. tostring(d.tipo) -- (N.Uso: un «Ir» por tipo, no uno por renglón)
		K.ConInfo(self.Ir, L["Ir"], queHaceIr(d))
		K.Mostrar(self.Pedir, Pt.PideGrupo(d))
		K.Mostrar(self.Linea, not d.ultima)
	end
	function f:Acomodar(ancho)
		local pad = ESP.m
		local x = pad + 16 + ESP.m
		self.Ir:SetAncho(nil)
		local wi = self.Ir:AnchoNatural()
		local conPedir = self.Pedir:IsShown()
		if conPedir then
			self.Pedir:SetAncho(nil)
			wi = wi + ESP.s + self.Pedir:AnchoNatural()
		end
		local tw = max(80, ancho - x - pad - wi - ESP.m)
		local th = K.Parrafo(self.Titulo, tw, 2)
		local sh = (self.Sub:GetText() or "") ~= "" and K.Parrafo(self.Sub, tw, 3) or 0
		local bloque = th + (sh > 0 and (2 + sh) or 0)
		local alto = max(K.ALTO.compacta or 44, bloque + 2 * ESP.s, K.num(self.Ir:GetHeight(), 24) + 2 * ESP.s)
		local y0 = floor((alto - bloque) / 2)
		self.Icono:ClearAllPoints()
		self.Icono:SetPoint("LEFT", self, "LEFT", pad, 0)
		self.Titulo:ClearAllPoints()
		self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y0)
		self.Sub:ClearAllPoints()
		self.Sub:SetPoint("TOPLEFT", self.Titulo, "BOTTOMLEFT", 0, -2)
		self.Ir:ClearAllPoints()
		self.Ir:SetPoint("RIGHT", self, "RIGHT", -pad, 0)
		if conPedir then
			self.Pedir:ClearAllPoints()
			self.Pedir:SetPoint("RIGHT", self.Ir, "LEFT", -ESP.s, 0)
		end
		self:SetSize(ancho, alto)
		return alto
	end
	return f
end

local function listaParaTi(p)
	local l = CreateFrame("Frame", nil, p)
	l.caja = K.Caja(l, { corte = K.CORTE.tarjeta, rol = "panel" })
	l.caja:Estilo({ fondo = "panel", borde = "linea" })
	l.filas = {}
	function l:Llenar(datos)
		self.datos = datos
		for i, d in ipairs(datos) do
			N.Respiro() -- (1.9.1: antes de mirar si ya existe; el que había no para mientras se llena, y salían todos de un jalón)
			local f = self.filas[i]
			if not f then
				f = filaParaTi(self)
				self.filas[i] = f
			end
			d.ultima = i == #datos
			f:Set(d)
			f:Show()
		end
		for i = #datos + 1, #self.filas do self.filas[i]:Hide() end
	end
	function l:Acomodar(ancho)
		local y = 2
		for i = 1, #(self.datos or {}) do
			local f = self.filas[i]
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			y = y + f:Acomodar(ancho)
		end
		local h = y + 2
		self:SetSize(ancho, h)
		return h
	end
	return l
end

-- Una línea tenue, que se envuelve.
local function nota(p, texto)
	local f = CreateFrame("Frame", nil, p)
	f.Texto = K.Texto(f, "pequeno", "textoTenue")
	f.Texto:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	K.Escribir(f.Texto, texto)
	function f:Acomodar(ancho)
		local h = K.Parrafo(self.Texto, ancho)
		self:SetSize(ancho, h)
		return h
	end
	return f
end

---------------------------------------------------------------------------
-- Sin nada que enseñar
---------------------------------------------------------------------------
local VACIO = {
	armando = { lobo = "atento", titulo = L["Buscando lo mejor para ti…"], texto = L["Miro las misiones a tu alcance, quién las da y cuánto tardas en llegar."], sinSalida = true },
	combate = { lobo = "atento", titulo = L["Después de la pelea"], texto = L["En plena pelea no busco nada: en cuanto termines, te digo."], sinSalida = true },
	datos = { lobo = "dormido", titulo = L["Faltan los datos del mundo"], texto = L["Alfa_Datos no está cargado. Revisa que esté prendido en la lista de addons."], sinSalida = true },
	lugar = { lobo = "dormido", titulo = L["En una instancia"], texto = L["Aquí dentro no sé dónde estás en el mapa: al salir te digo qué hacer."], sinSalida = true },
	nivel = { lobo = "dormido", titulo = L["Nada a tu nivel por aquí"], texto = L["Ya hiciste o llevas lo que hay cerca. Mira tus misiones o prueba en otra zona."] },
	objetos = { lobo = "dormido", titulo = L["Por ahora, ningún premio te mejora"], texto = L["Lo que dan las misiones a tu alcance no supera lo que llevas puesto ni tus bolsas."], sinSalida = true },
	cadenas = { lobo = "dormido", titulo = L["Sin cadenas con premio a la vista"], texto = L["Cuando una misión que puedas tomar abra una cadena con premio, sale aquí."], sinSalida = true },
	oro = { lobo = "atento", titulo = L["Pensando en tu oro…"], texto = L["Busco la mazmorra de tu nivel y dónde hacer oro: en un momento sale aquí."], sinSalida = true },
}
VACIO.tranquilo = { lobo = "dormido", titulo = L["Nada tranquilo de tu nivel"], texto = L["Lo que hay pide más nivel o grupo. Prueba Equilibrado o cambia de zona."], sinSalida = true }
VACIO.nivel.accion = { texto = L["Ver Mis misiones"], icono = "ic-misiones", alClic = function() N.Abrir(M.ID) end }
local function vacioDe(filtro, estado)
	if estado == "listo" and filtro == "nivel" and Pt.Modo() == "tranquilo" then return VACIO.tranquilo end
	if estado == "listo" then return VACIO[filtro] or VACIO.armando end
	return VACIO[estado] or VACIO.armando
end

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------
local filtro

-- 1.9.3: el peligro y la tanda, solo en «Subir de nivel» (lo demás no cambia con ellos).
local TONO_TANDA = { lista = "acento", marcha = "exito", nada = "neutro", pensando = "neutro" }
local function llenarTanda()
	local Td = M.Tanda
	local va = filtro == "nivel" and Td.Estado() or nil
	-- (en el nivel más alto no hay tanda, pero la lista sigue haciendo caso al peligro: se puede cambiar)
	K.Mostrar(ui.peligro, filtro == "nivel")
	K.Mostrar(ui.notaPeligro, filtro == "nivel")
	K.Mostrar(ui.tanda, va ~= nil)
	if filtro ~= "nivel" then return end
	local modo = Pt.Modo()
	ui.peligro:SetOpciones(PELIGRO)
	ui.peligro:SetValor(modo)
	local nota, suGuia = AYUDA_PELIGRO[modo], M.AlDia.NotaPeligro() -- (1.9.9, 8: y lo que cambia en tu guía)
	if Pt.MenosMalo() then nota = L["Ahora no hay nada tranquilo de tu nivel: esto es lo menos peligroso."] end
	K.Escribir(ui.notaPeligro.Texto, suGuia and nota .. " " .. suGuia or nota)
	if not va then return end
	Td.Pedir()
	ui.tanda:Set({ icono = "ic-ruta", tono = TONO_TANDA[va.estado], titulo = va.titulo,
		-- (caben tres renglones: el riesgo antes que el oro, y de este solo lo que pagan; lo demás, en Mis misiones)
		texto = (va.texto or "") .. (va.riesgo and " " .. va.riesgo or "") .. (va.tuZona and " " .. va.tuZona or "") .. (va.oroCorto and " " .. va.oroCorto or ""),
		accion = va.estado == "lista" and { texto = L["Empezar la tanda"], icono = "ic-seguir", alClic = Td.Empezar } or nil })
end

local function llenar()
	-- (solo con la pestaña a la vista: lo calcula si hace falta, una sola vez para todo Alfa)
	Pt.Pedir()
	filtro = filtro or filtroGuardado()
	local cuentas = Pt.Cuentas()
	local op = {}
	for i, f in ipairs(FILTROS) do op[i] = { valor = f.valor, texto = f.texto, ayuda = f.ayuda, cuenta = cuentas[f.valor] } end
	ui.filtros:SetOpciones(op)
	ui.filtros:SetValor(filtro)
	llenarTanda()
	local filas, estado = Pt.Lista(filtro)
	filas = filas or {}
	ui.lista:Llenar(filas)
	K.Mostrar(ui.lista, #filas > 0)
	if #filas == 0 then ui.vacio:Set(vacioDe(filtro, filtro == "oro" and "listo" or estado)) end
	K.Mostrar(ui.vacio, #filas == 0)
end

-- «Subir de nivel» a la vista, aunque la dejaste en otro filtro (ahí están el peligro y la tanda).
function Pt.AbrirNivel()
	filtro = "nivel"
	M.Personaje().paratiFiltro = "nivel"
	N.Abrir(ID)
	if vista and vista:IsVisible() then N.RehacerPagina(vista) end
end
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.AbrirSubirNivel = Pt.AbrirNivel -- (Lya: «Lo nuevo para ti»)

local pendiente = false
local function luego()
	if pendiente or not (vista and vista:IsVisible()) then return end
	pendiente = true
	N.Despues(0.3, function()
		pendiente = false
		if vista and vista:IsVisible() then N.RehacerPagina(vista) end
	end)
end

local function construir(view)
	filtro = filtroGuardado()
	t = K.Tablero(view, { margen = N.MargenPagina(), arriba = K.ESP.m })
	t:SetAccion(nil)
	ui.filtros = t:AgregarBloque(K.Segmentos(t.Extra, { estilo = "pildoras", opciones = {}, valor = filtro, alCambiar = function(v)
		if not VALIDO[v] then return end
		filtro = v
		M.Personaje().paratiFiltro = v
		if N.Uso and N.Uso.Anotar then N.Uso.Anotar(ID, "filtro." .. v) end
		if vista then N.RehacerPagina(vista) end
	end }))
	ui.peligro = t:AgregarBloque(K.Segmentos(t.Extra, { estilo = "pildoras", opciones = PELIGRO, valor = Pt.Modo(), alCambiar = function(v)
		if not Pt.PonerModo(v) then return end
		if N.Uso and N.Uso.Anotar then N.Uso.Anotar(ID, "peligro." .. v) end
		if vista then N.RehacerPagina(vista) end
	end }), { espacio = ESP.m })
	ui.notaPeligro = t:AgregarBloque(nota(t.Extra, AYUDA_PELIGRO[Pt.Modo()]), { espacio = ESP.s })
	ui.tanda = t:AgregarBloque(K.Barra(t.Extra), { espacio = ESP.m })
	ui.lista = t:AgregarBloque(listaParaTi(t.Extra), { espacio = ESP.m })
	ui.vacio = t:AgregarBloque(K.Vacio(t.Extra, VACIO.armando), { espacio = ESP.m })
	ui.nota = t:AgregarBloque(nota(t.Extra, L["Lo que ya llevas en tu registro está en Mis misiones: aquí no se repite."]), { espacio = ESP.l })
	M.Escuchar("PARATI", luego) -- (subir de nivel, tomar, entregar o cambiar de zona llegan por aquí)
	N.Escuchar("ALFA_HACER", function() if filtro == "oro" or filtro == "nivel" then luego() end end)
	N.Escuchar("ALFA_TITULO_MISION", luego)
	ui.vista = view
	M.ParaTiUI = ui -- (para el banco)
	K.EnPagina(view, t, llenar)
	vista = view
end

-- N.Uso: cómo se leen sus claves en /alfa uso.
if N.Uso and N.Uso.Nombrar then
	local NOMBRES = { mision = L["misión"], cadena = L["Cadenas"], mazmorra = L["mazmorra"], oro = L["Hacer oro un rato"] }
	N.Uso.Nombrar(ID, function(clave)
		local f = clave:match("^filtro%.(.+)$")
		if f then
			for _, x in ipairs(FILTROS) do if x.valor == f then return x.texto end end
		end
		local pe = clave:match("^peligro%.(.+)$")
		if pe then
			for _, x in ipairs(PELIGRO) do if x.valor == pe then return x.texto end end
		end
		local tipo = clave:match("^ir%.(.+)$")
		if tipo and NOMBRES[tipo] then return L["Ir"] .. " \194\183 " .. NOMBRES[tipo] end
		return clave
	end)
end

N.Modulo({
	id = ID, nombre = L["Para ti"], icono = "ic-descubrir", orden = 13, seccion = "aventura",
	subtitulo = L["Qué hacer ahora: subir, un premio, una cadena o oro."],
	construir = construir,
})
