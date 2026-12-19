-- Alfa - Builds: macros listas para tu clase (1.8.3, mejora 30). toxic3000 / La Jauría. GPL-3.0.
--
-- Alfa no creaba macros. Aquí van unas 5 por clase, de las que todos acaban escribiendo a mano (cargar o
-- interceptar según tu postura, ejecutar, curar a quien señales con el ratón, contrahechizo, aspecto o forma con
-- Mayús…). Reglas (las del proyecto):
--   * NUNCA se crea nada solo: solo con el clic del jugador en «Crear», y fuera de combate. Nada se manda al chat.
--   * CreateMacro/EditMacro no están en la documentación de funciones restringidas del juego (referencia/: en
--     UIMacrosDocumentation.lua solo RunMacroText y SetMacroExecuteLineCallback tienen HasRestrictions); aun así no
--     se asume: se llama con pcall y, si el juego la bloquea o falla, se ofrece el texto para copiar (K.Copiar).
--   * Se dice cuántos espacios de macros quedan antes de crear; una macro que ya tienes (mismo nombre) no se pisa.
--   * Los nombres de los hechizos salen del juego por su número (en tu idioma): las macros funcionan en cualquier
--     idioma del cliente. Si el juego no conoce un hechizo, esa macro no se ofrece (nunca una macro rota).
--
--   Mc.Clase() -> "WARRIOR" | ...        Mc.Lista([clase]) -> { { clave, nombre, porque, texto, existe }, ... }
--   Mc.Cupo() -> usadas, tope            Mc.Crear(clave) -> ok, motivo ("combate"|"cupo"|"existe"|"fallo"|"sin")
--   Mc.Copiar(clave)                     Mc.Hay() -> bool (hay macros para esta clase)
--   Mc.Construir(view, P, encabezado)    la vista «Macros para tu clase» de la página de Talentos

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit
local ESP = K.ESP
local format = string.format
local max, min = math.max, math.min

local Mc = {}
M.Macros = Mc


Mc.TOPE_NOMBRE = 16   -- letras del nombre de una macro
Mc.TOPE_TEXTO = 255   -- letras del texto de una macro
Mc.ICONO = 134400     -- el signo de pregunta: con #showtooltip el juego pone el ícono del hechizo

---------------------------------------------------------------------------
-- Las macros de cada clase. Tipos:
--   ayuda { id }      sobre quien señale tu ratón, tu objetivo (si es amigo) o tú
--   dano  { id }      sobre el enemigo que señale tu ratón o tu objetivo
--   shift { a, b }    `a`; con Mayús apretada, `b`
--   libre             nombre, porque y lineas propias ({id} se cambia por el nombre del hechizo en tu idioma)
-- (los números son los hechizos de siempre de cada clase, rango 1; el juego da el nombre y usa el rango más alto)
---------------------------------------------------------------------------
local function ayuda(id) return { tipo = "ayuda", ids = { id } } end
local function dano(id) return { tipo = "dano", ids = { id } } end
local function shift(a, b) return { tipo = "shift", ids = { a, b } } end

Mc.CLASES = {
	WARRIOR = {
		{ tipo = "libre", clave = "w-cargar", nombre = "Alfa Cargar", ids = { 100, 20252, 2457 },
			porque = "Cargas, o interceptas si estás en la postura rabiosa; en otra, pasa a la de combate.",
			lineas = { "#showtooltip", "/cast [stance:1] {100}; [stance:3] {20252}; {2457}" } },
		{ tipo = "libre", clave = "w-ejecutar", nombre = "Alfa Ejecutar", ids = { 5308, 2457 },
			porque = "Ejecutas desde la postura de combate o la rabiosa; en otra, pasa a la de combate.",
			lineas = { "#showtooltip {5308}", "/cast [stance:1/3] {5308}; {2457}" } },
		{ tipo = "libre", clave = "w-interrumpir", nombre = "Alfa Interrumpir", ids = { 6552, 72 },
			porque = "Interrumpes con el golpe que tu postura permite.",
			lineas = { "#showtooltip", "/cast [stance:3] {6552}; {72}" } },
		{ tipo = "libre", clave = "w-provocar", nombre = "Alfa Provocar", ids = { 355, 694, 71 },
			porque = "Provocas en postura defensiva, te burlas en la de combate; en otra, pasa a la defensiva.",
			lineas = { "#showtooltip", "/cast [stance:2] {355}; [stance:1] {694}; {71}" } },
		{ tipo = "libre", clave = "w-rabia", nombre = "Alfa Rabia", ids = { 2687, 78 },
			porque = "Rabia de sangre y, enseguida, golpe heroico.",
			lineas = { "#showtooltip {78}", "/cast {2687}", "/cast {78}" } },
	},
	PALADIN = { ayuda(635), ayuda(19750), ayuda(19740), ayuda(1152), ayuda(1044) },
	HUNTER = {
		shift(13165, 5118),
		dano(1130),
		{ tipo = "libre", clave = "h-mascota", nombre = "Alfa Mascota", ids = { 982, 883, 136 },
			porque = "Revives a tu mascota si murió, la llamas si no está y, si ya está, la curas.",
			lineas = { "#showtooltip", "/cast [@pet,dead] {982}; [nopet] {883}; {136}" } },
		{ tipo = "libre", clave = "h-fingir", nombre = "Alfa Fingir", ids = { 5384 },
			porque = "Tu mascota se te pega y tú finges la muerte.",
			lineas = { "#showtooltip {5384}", "/petfollow", "/cast {5384}" } },
		shift(5116, 781),
	},
	ROGUE = {
		{ tipo = "libre", clave = "r-sigilo", nombre = "Alfa Sigilo", ids = { 1784, 1833 },
			porque = "Entras en sigilo y, ya en sigilo, abres con el golpe bajo.",
			lineas = { "#showtooltip", "/cast [nostealth] {1784}; {1833}" } },
		dano(1766),
		shift(2983, 5277),
		shift(2098, 5171),
		shift(1776, 408),
	},
	PRIEST = { ayuda(17), ayuda(2054), ayuda(139), shift(589, 8092), ayuda(527) },
	MAGE = { dano(2139), dano(118), shift(122, 1953), shift(5504, 587), ayuda(1459) },
	WARLOCK = {
		{ tipo = "libre", clave = "k-mascota", nombre = "Alfa Demonio", ids = { 688, 755 },
			porque = "Invocas a tu diablillo si no lo tienes y, si ya está, le pasas vida.",
			lineas = { "#showtooltip", "/cast [nopet] {688}; [@pet] {755}" } },
		dano(980),
		dano(5782),
		shift(689, 6789),
		ayuda(693),
	},
	SHAMAN = { ayuda(331), shift(8042, 8050), dano(370), shift(8017, 8024), ayuda(526) },
	DRUID = {
		ayuda(774),
		shift(768, 5487),
		{ tipo = "libre", clave = "d-viaje", nombre = "Alfa Viaje", ids = { 1066, 783, 768 },
			porque = "Nadas en forma acuática, viajas en forma de viaje al aire libre y, si no, en forma de gato.",
			lineas = { "#showtooltip", "/cast [swimming] {1066}; [outdoors] {783}; {768}" } },
		shift(8921, 339),
		ayuda(1126),
	},
}

---------------------------------------------------------------------------
-- El juego
---------------------------------------------------------------------------
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- El nombre de un hechizo en el idioma del juego (nil si no lo conoce). Se reemplaza en el banco.
function Mc.NombreHechizo(id)
	local C = rawget(_G, "C_Spell")
	if type(C) == "table" then
		if type(C.GetSpellName) == "function" then
			local ok, n = pcall(C.GetSpellName, id)
			if ok and not N.Secreto(n) and type(n) == "string" and n ~= "" then return n end
		end
		if type(C.GetSpellInfo) == "function" then
			local ok, i = pcall(C.GetSpellInfo, id)
			if ok and type(i) == "table" and not N.Secreto(i.name) and type(i.name) == "string" and i.name ~= "" then return i.name end
		end
	end
	local g = rawget(_G, "GetSpellInfo")
	if type(g) == "function" then
		local ok, n = pcall(g, id)
		if ok and not N.Secreto(n) and type(n) == "string" and n ~= "" then return n end
	end
	return nil
end

function Mc.Clase()
	local f = rawget(_G, "UnitClass")
	if type(f) ~= "function" then return nil end
	local ok, _, token = pcall(f, "player")
	if ok and type(token) == "string" and not N.Secreto(token) then return token end
	return nil
end

-- Cortar por letras (no por bytes), sin dejar un carácter a medias.
local function cortar(s, n)
	local i, letras = 1, 0
	while i <= #s do
		local b = s:byte(i)
		local largo = b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1
		letras = letras + 1
		if letras > n then return s:sub(1, i - 1) end
		i = i + largo
	end
	return s
end

-- Una macro lista: { clave, nombre, porque, texto } | nil (si el juego no conoce un hechizo o no cabe)
local function armar(spec)
	local nombres = {}
	for i, id in ipairs(spec.ids or {}) do
		nombres[i] = Mc.NombreHechizo(id)
		if not nombres[i] then return nil end
	end
	local lineas, nombre, porque, clave
	if spec.tipo == "ayuda" then
		local n1 = nombres[1]
		clave = "ayuda-" .. spec.ids[1]
		nombre = "Alfa " .. n1
		porque = format(L["Sobre quien señale tu ratón, tu objetivo o tú: %s."], n1)
		lineas = { "#showtooltip", "/cast [@mouseover,help,nodead][help,nodead][@player] " .. n1 }
	elseif spec.tipo == "dano" then
		local n1 = nombres[1]
		clave = "dano-" .. spec.ids[1]
		nombre = "Alfa " .. n1
		porque = format(L["Sobre el enemigo que señale tu ratón o tu objetivo: %s."], n1)
		lineas = { "#showtooltip", "/cast [@mouseover,harm,nodead][harm,nodead] " .. n1 }
	elseif spec.tipo == "shift" then
		clave = "shift-" .. spec.ids[1] .. "-" .. spec.ids[2]
		nombre = "Alfa " .. nombres[1] .. "/" .. nombres[2]
		porque = format(L["%s; con Mayús apretada, %s."], nombres[1], nombres[2])
		lineas = { "#showtooltip", "/cast [mod:shift] " .. nombres[2] .. "; " .. nombres[1] }
	else
		clave = spec.clave
		nombre = spec.nombre
		porque = L[spec.porque]
		lineas = {}
		for i, l in ipairs(spec.lineas) do
			lineas[i] = (l:gsub("{(%d+)}", function(id)
				for k, x in ipairs(spec.ids) do if tostring(x) == id then return nombres[k] end end
				return "?"
			end))
		end
	end
	local texto = table.concat(lineas, "\n")
	if #texto > Mc.TOPE_TEXTO then return nil end
	return { clave = clave, nombre = cortar(nombre, Mc.TOPE_NOMBRE), porque = porque, texto = texto }
end

function Mc.Lista(clase)
	clase = clase or Mc.Clase()
	local out = {}
	for _, spec in ipairs(Mc.CLASES[clase or ""] or {}) do
		local m = armar(spec)
		if m then
			m.existe = Mc.Existe(m.nombre)
			out[#out + 1] = m
		end
	end
	return out
end

function Mc.Hay() return #Mc.Lista() > 0 end

-- Una macro tuya con ese nombre (no se pisa).
function Mc.Existe(nombre)
	local f = rawget(_G, "GetMacroIndexByName")
	if type(f) ~= "function" then return false end
	local ok, i = pcall(f, nombre)
	return ok and type(i) == "number" and i > 0 or false
end

-- Cuántos espacios de macros de este personaje llevas y cuántos caben.
function Mc.Cupo()
	local tope = tonumber(rawget(_G, "MAX_CHARACTER_MACROS")) or 30
	local f = rawget(_G, "GetNumMacros")
	if type(f) ~= "function" then return 0, tope end
	local ok, _, personaje = pcall(f)
	return ok and tonumber(personaje) or 0, tope
end

local function buscar(clave)
	for _, m in ipairs(Mc.Lista()) do if m.clave == clave then return m end end
	return nil
end

-- Crea la macro de este personaje. Solo con el clic del jugador y fuera de combate (el botón lo pide).
-- -> true | false, motivo
function Mc.Crear(clave)
	local m = buscar(clave)
	if not m then return false, "sin" end
	if enCombate() then return false, "combate" end
	if m.existe then return false, "existe" end
	local usadas, tope = Mc.Cupo()
	if usadas >= tope then return false, "cupo" end
	local f = rawget(_G, "CreateMacro")
	local ok, id = false, nil
	if type(f) == "function" then ok, id = pcall(f, m.nombre, Mc.ICONO, m.texto, true) end
	-- lo que dijo el juego, para /alfa confirmar (builds.macros): se anota cada vez, sin molestar
	local s = N.DatosPersonaje(M.ID)
	s.macroSonda = type(s.macroSonda) == "table" and s.macroSonda or { si = 0, no = 0 }
	if not ok or type(id) ~= "number" or id <= 0 then
		s.macroSonda.no = (s.macroSonda.no or 0) + 1
		return false, "fallo"
	end
	s.macroSonda.si = (s.macroSonda.si or 0) + 1
	Mc.version = (Mc.version or 0) + 1
	return true
end

function Mc.Copiar(clave)
	local m = buscar(clave)
	if not m then return false end
	K.Copiar(m.nombre, m.texto)
	return true
end

Mc.MOTIVOS = {
	combate = "Fuera de combate: ahora el juego no deja crear macros.",
	cupo = "Ya tienes todos tus espacios de macros: borra una en /macro.",
	existe = "Ya tienes una macro con este nombre.",
	fallo = "El juego no dejó crearla: copia el texto y pégalo en /macro.",
	sin = "Esa macro ya no está.",
}

---------------------------------------------------------------------------
-- La vista (dentro de la página de Talentos, como Equipo y Compartir)
---------------------------------------------------------------------------
local function bloqueMacros(padre, ui)
	local b = CreateFrame("Frame", nil, padre)
	b.caja = K.Caja(b, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	b.Cupo = K.Texto(b, "nota", "textoSuave")
	b.Msg = K.Texto(b, "nota", "exito")
	b.filas = {}

	local function fila(i)
		local f = b.filas[i]
		if f then return f end
		f = {
			Nombre = K.Texto(b, "cuerpo", "texto"),
			Porque = K.Texto(b, "nota", "textoSuave"),
			Crear = K.Boton(b, L["Crear"], function(x)
				local ok, por = Mc.Crear(x.alfaClave)
				if ok then
					ui.msg = format(L["Creada: %s. Ábrela en /macro (Este personaje) y arrástrala a tu barra."], x.alfaNombre or "")
					ui.tono = "exito"
				else
					ui.msg = L[Mc.MOTIVOS[por] or Mc.MOTIVOS.fallo]
					ui.tono = "aviso"
					-- el juego no la dejó crear: el texto para copiar (la salida de siempre)
					if por == "fallo" then Mc.Copiar(x.alfaClave) end
				end
				if ui.rehacer then ui.rehacer() end
			end, { tipo = "primario", tam = "chico", icono = "ic-mas" }),
			Copiar = K.Boton(b, L["Copiar"], function(x) Mc.Copiar(x.alfaClave) end, { tipo = "secundario", tam = "chico" }),
		}
		b.filas[i] = f
		return f
	end

	function b:Llenar()
		self.lista = Mc.Lista()
		local usadas, tope = Mc.Cupo()
		K.Escribir(self.Cupo, format(L["Tienes %d de %d espacios de macros en este personaje."], usadas, tope))
		K.Escribir(self.Msg, ui.msg or "")
		K.ColorTexto(self.Msg, ui.tono or "exito")
		local combate = enCombate()
		for i, m in ipairs(self.lista) do
			local f = fila(i)
			K.Escribir(f.Nombre, m.nombre)
			K.Escribir(f.Porque, m.porque)
			f.Crear.alfaClave, f.Copiar.alfaClave, f.Crear.alfaNombre = m.clave, m.clave, m.nombre
			local porque = m.existe and L[Mc.MOTIVOS.existe] or (combate and L[Mc.MOTIVOS.combate]) or (usadas >= tope and L[Mc.MOTIVOS.cupo]) or nil
			f.Crear:SetTexto(m.existe and L["La tienes"] or L["Crear"])
			f.Crear:SetActivo(porque == nil, porque)
		end
		self.alfaN = #self.lista
		for i, f in ipairs(self.filas) do
			local v = i <= self.alfaN
			K.Mostrar(f.Nombre, v) K.Mostrar(f.Porque, v) K.Mostrar(f.Crear, v) K.Mostrar(f.Copiar, v)
		end
	end

	local function en(x, px, py)
		x:ClearAllPoints()
		x:SetPoint("TOPLEFT", b, "TOPLEFT", px, -py)
	end

	function b:Acomodar(ancho)
		self:SetWidth(ancho)
		local pad = ESP.l
		local w = ancho - 2 * pad
		local y = pad
		en(self.Cupo, pad, y)
		y = y + K.Parrafo(self.Cupo, w) + ESP.s
		if (self.Msg:GetText() or "") ~= "" then
			en(self.Msg, pad, y)
			y = y + K.Parrafo(self.Msg, w) + ESP.s
		end
		y = y + ESP.s
		for i = 1, self.alfaN or 0 do
			local f = self.filas[i]
			local cw = K.num(f.Crear:AnchoNatural(), 90)
			local kw = K.num(f.Copiar:AnchoNatural(), 80)
			local bh = K.num(f.Crear:GetHeight(), K.ALTO.botonChico)
			f.Crear:SetAncho(cw) f.Copiar:SetAncho(kw)
			f.Copiar:ClearAllPoints()
			f.Copiar:SetPoint("TOPRIGHT", self, "TOPRIGHT", -pad, -y)
			f.Crear:ClearAllPoints()
			f.Crear:SetPoint("TOPRIGHT", self, "TOPRIGHT", -pad - kw - ESP.s, -y)
			local tw = max(80, w - cw - kw - 2 * ESP.m)
			en(f.Nombre, pad, y)
			K.Ajustar(f.Nombre, tw)
			local hy = K.AltoTexto(f.Nombre)
			en(f.Porque, pad, y + hy + 2)
			local hp = K.Parrafo(f.Porque, tw, 3)
			y = y + max(bh, hy + 2 + hp) + ESP.m
		end
		y = y + pad - ESP.m
		self:SetHeight(y)
		return y
	end
	return b
end

-- La vista de Macros: la llama Pagina.lua con su `view`, su P y su encabezado (el botón «Volver a Talentos»).
function Mc.Construir(view, P, encabezado)
	local ui = {}
	Mc.ui = ui
	ui.rehacer = function() P.Rehacer() end
	local t = K.Tablero(view, { margen = N.MargenPagina(), accion = "accion",
		encabezado = { icono = "ic-mas", sobre = L["Talentos"], titulo = L["Macros para tu clase"],
			subtitulo = L["Crea la que quieras con un clic y arrástrala de /macro a tu barra. Alfa nunca crea nada sola."] } })
	encabezado(t)
	ui.bloque = t:AgregarBloque(bloqueMacros(t.Extra, ui), { espacio = ESP.base })
	local function llenar()
		ui.bloque:Llenar()
		K.Mostrar(ui.bloque, #ui.bloque.lista > 0)
	end
	return t, llenar
end

-- 1.8.3 (47): /alfa confirmar. «Crear una macro» solo se ve en el juego (¿deja CreateMacro a un addon?): se anota solo
-- cuando creas una, y no sale como pendiente hasta que la creas (callado).
N.AlConectar(function()
	if not N.PorProbar then return end
	N.PorProbar({ id = "builds.macros", modulo = M.ID, orden = 72, callado = true,
		titulo = L["¿El juego deja a Alfa crear una macro?"],
		paso = L["En Talentos, «Macros para tu clase»: toca «Crear» en una y mira /macro."],
		hecho = function()
			local s = N.DatosPersonaje(M.ID).macroSonda
			if type(s) ~= "table" or (s.si or 0) + (s.no or 0) == 0 then return nil end
			if (s.si or 0) > 0 then return "si", format(L["El juego la creó %d de %d veces."], s.si or 0, (s.si or 0) + (s.no or 0)) end
			return "no", format(L["El juego no la dejó crear %d veces."], s.no or 0)
		end })
end)
