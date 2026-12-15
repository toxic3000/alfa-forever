-- Alfa - Mazmorras: el podio de la manada (1.4.6). toxic3000 / La Jauría.
-- GPL-3.0.
--
-- Al terminar una mazmorra (o una banda) o un campo de batalla con tu grupo,
-- un aviso chico ofrece «Ver el podio»: tu manada en 3D sobre sus pedestales,
-- cada lobo con su premio. Idea propia de Alfa, inspirada solo en la idea de
-- otro addon (nada de su código, arte, textos ni nombres de premios).
--
-- Reglas:
--   * Los números salen del medidor del juego (C_DamageMeter, la sesión de
--     todo; el registro de combate es restringido en Forever). Al empezar la
--     vuelta se anota lo que llevaba cada quien (fuera de combate) y al final
--     se resta, como el resumen (Resumen.lua).
--   * Lo secreto no se lee: issecretvalue (N.Leer / N.LeerNumero) antes de
--     todo; lo que llega secreto no sale en el podio.
--   * Nunca en combate: el aviso espera su momento (K.Aviso / N.AlLibre), la
--     ventana no se abre en combate y se cierra si empieza una pelea. Nunca se
--     abre sola: siempre es tu clic (el aviso, /alfa podio).
--   * «Compartir en el grupo» manda UNA línea corta al chat del grupo, solo con
--     tu clic (regla 3 de docs/REGLAS-BLIZZARD.md).
--   * Ajuste mazmorras.podio (sí). Apagado: no se ofrece (/alfa podio sigue).
--
--   Po.Calcular(inicio, lugar, tipo) -> resultado   Po.Ofrecer(r)   Po.Abrir(r)
--   Po.Prueba()   Po.Linea(r) -> texto   Po.Compartir() -> ok, motivo
--   Po.Foto() -> { [premio] = { [nombre] = valor } }   Po.AnotarInicio()
--   Po.Ventana()   Po.Ultimo()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, format, tostring = type, ipairs, pairs, pcall, string.format, tostring
local max, min, floor = math.max, math.min, math.floor

local Po = {}
M.Podio = Po

local ID = D.ID
N.Fabrica(ID, { podio = true })

Po.MAX = 5          -- lobos en el escenario
Po.LINEA_MAX = 240  -- letras de la línea del chat (el juego corta en 255)

local function activo() return N.Get(ID, "podio") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return N.Secreto(v) end

---------------------------------------------------------------------------
-- Los premios (de La Jauría). El orden es el de entrega.
---------------------------------------------------------------------------
-- clave, tipo del medidor, nombre del premio, cómo se dice su número.
Po.PREMIOS = {
	{ clave = "dano", tipo = "DamageDone", titulo = "Colmillo de la manada", de = "%s de daño", icono = "ic-lobo" },
	{ clave = "curacion", tipo = "HealingDone", titulo = "Aliento de la manada", de = "%s de curación", icono = "ic-curacion" },
	{ clave = "recibido", tipo = "DamageTaken", titulo = "Lomo de hierro", de = "Aguantó %s de daño", icono = "ic-manada" },
	{ clave = "cortes", tipo = "Interrupts", titulo = "Aullido que calla", cuenta = true,
		uno = "%d hechizo cortado", varios = "%d hechizos cortados", icono = "ic-huella" },
	{ clave = "limpiezas", tipo = "Dispels", titulo = "Hocico limpio", cuenta = true,
		uno = "%d mal quitado", varios = "%d males quitados", icono = "ic-exito" },
	-- La broma de la manada: quien más veces quedó panza arriba.
	{ clave = "muertes", tipo = "Deaths", titulo = "Panza arriba", cuenta = true, broma = true,
		uno = "Se echó %d vez a descansar", varios = "Se echó %d veces a descansar", icono = "ic-reloj" },
}
-- Quien no se llevó ninguno: estuvo con la manada de principio a fin.
Po.FIEL = { clave = "fiel", titulo = "Huella fiel", texto = "Siempre con la manada", icono = "ic-huella" }
local porClave = {}
for _, p in ipairs(Po.PREMIOS) do porClave[p.clave] = p end
porClave.fiel = Po.FIEL

-- Los números de Enum.DamageMeterType (por si el cliente no trae el Enum).
local NUM = { DamageDone = 0, HealingDone = 2, Interrupts = 5, Dispels = 6, DamageTaken = 7, Deaths = 9 }
local function enumTipo(nombre)
	local E = Enum and Enum.DamageMeterType
	if E and type(E[nombre]) == "number" then return E[nombre] end
	return NUM[nombre]
end
local function sesionTodo()
	local E = Enum and Enum.DamageMeterSessionType
	return E and type(E.Overall) == "number" and E.Overall or 0
end

local function limpio(nombre)
	if type(nombre) ~= "string" then return nil end
	nombre = nombre:gsub("%-.*$", "")
	if nombre == "" then return nil end
	return nombre
end

---------------------------------------------------------------------------
-- El medidor del juego (la sesión de todo)
---------------------------------------------------------------------------
-- 1.7.9 (su juego, 14/12: 598 filas con el nombre en secreto, fuera de pelea, en tres sesiones): dentro de una
-- mazmorra el medidor da los nombres en secreto aun fuera de pelea. Si todos los demás llegan así, las lecturas hasta
-- la siguiente pantalla de carga solo miran tu fila (que se guarda con tu nombre); antes se leían todas las filas
-- unas 14 veces por vuelta y se tiraban todas, también la tuya.
local medidorSecreto = false
function Po.MedidorSecreto() return medidorSecreto end
local function miNombre()
	local n = UnitName and N.Leer(UnitName("player"))
	return type(n) == "string" and n ~= "" and n or nil
end
-- -> { [nombre] = { valor, clase, yo } }, oculto (algo llegó secreto)
function Po.LeerTipo(tipo)
	local CD = rawget(_G, "C_DamageMeter")
	if type(CD) ~= "table" or type(CD.GetCombatSessionFromType) ~= "function" then return {}, false end
	local ok, s = pcall(CD.GetCombatSessionFromType, sesionTodo(), enumTipo(tipo))
	if not ok then return {}, false end
	if secreto(s) then return {}, true end
	if type(s) ~= "table" then return {}, false end
	local fuentes = s.combatSources
	if secreto(fuentes) then return {}, true end
	if type(fuentes) ~= "table" then return {}, false end
	local out, oculto = {}, false
	local ajenosSecretos, ajenosLegibles = 0, 0
	for i = 1, #fuentes do
		local f = fuentes[i]
		if secreto(f) then
			oculto = true
		elseif type(f) == "table" then
			local yo = not secreto(f.isLocalPlayer) and N.Si(f.isLocalPlayer) or false
			local nombre, valor
			if medidorSecreto and not yo then
				-- (ya se sabe que aquí los nombres llegan en secreto: de las demás filas no se pregunta nada)
				oculto = true
			else
				if medidorSecreto then
					nombre = miNombre() -- (tu fila: su nombre ya se sabe)
				elseif secreto(f.name) then
					oculto = true
					if yo then nombre = miNombre() else ajenosSecretos = ajenosSecretos + 1 end -- (tu fila, aunque llegue en secreto)
				else
					nombre = limpio(N.Leer(f.name))
					if not yo then ajenosLegibles = ajenosLegibles + 1 end
				end
				if secreto(f.totalAmount) then oculto = true else valor = N.LeerNumero(f.totalAmount) end
			end
			if nombre and valor and not out[nombre] then
				local clase = N.Leer(f.classFilename)
				out[nombre] = { valor = valor, clase = type(clase) == "string" and clase or nil, yo = N.Si(f.isLocalPlayer), orden = i }
			end
		end
	end
	-- (todos los demás llegaron en secreto: así es dentro de esta mazmorra hasta la siguiente pantalla de carga)
	if ajenosSecretos > 0 and ajenosLegibles == 0 then medidorSecreto = true end
	return out, oculto
end

-- Lo que lleva cada quien ahora (para restarlo al final).
function Po.Foto()
	local foto = {}
	if enCombate() then return foto end
	for _, p in ipairs(Po.PREMIOS) do
		local datos = Po.LeerTipo(p.tipo)
		local t = {}
		for nombre, x in pairs(datos) do t[nombre] = x.valor end
		foto[p.clave] = t
	end
	return foto
end

local function vuelta()
	local v = N.DatosPersonaje(ID).vuelta
	return type(v) == "table" and v or nil
end

-- Al empezar la vuelta (una vez; sobrevive al /reload con la vuelta).
function Po.AnotarInicio()
	local v = vuelta()
	if not v or v.podio0 ~= nil or enCombate() then return false end
	v.podio0 = Po.Foto()
	return true
end

---------------------------------------------------------------------------
-- Tu grupo: nombre -> unidad (para el modelo 3D)
---------------------------------------------------------------------------
local function unidades()
	local out, n = {}, 0
	local function poner(u)
		if not N.SiJuego(rawget(_G, "UnitExists"), u) then return end
		local ok, nombre = pcall(UnitName, u)
		nombre = ok and limpio(N.Leer(nombre)) or nil
		if nombre and not out[nombre] then
			local okC, _, clase = pcall(UnitClass, u)
			clase = okC and N.Leer(clase) or nil
			out[nombre] = { unidad = u, clase = type(clase) == "string" and clase or nil, yo = u == "player" }
			n = n + 1
		end
	end
	poner("player")
	if N.SiJuego(rawget(_G, "IsInRaid")) then
		for i = 1, 40 do poner("raid" .. i) end
	elseif N.SiJuego(rawget(_G, "IsInGroup")) then
		for i = 1, 4 do poner("party" .. i) end
	end
	return out, n
end
Po.Unidades = unidades

---------------------------------------------------------------------------
-- El cálculo
---------------------------------------------------------------------------
local function numero(v)
	if type(v) ~= "number" then return "?" end
	-- 1.7.8: el mismo número corto que la tarjeta de la vuelta («106 mil», con espacio; Resumen.lua).
	local Rs = M.ResumenVuelta
	if Rs and Rs.Numero then return Rs.Numero(v) end
	local ab = rawget(_G, "AbbreviateLargeNumbers")
	if type(ab) == "function" then
		local ok, s = pcall(ab, floor(v + 0.5))
		if ok and type(s) == "string" and not secreto(s) then return s end
	end
	if v >= 1e6 then return format("%.1f M", v / 1e6) end
	if v >= 1e4 then return format("%.1f k", v / 1e3) end
	return tostring(floor(v + 0.5))
end

-- El número de un premio, dicho en corto («12,4 k de daño», «3 hechizos cortados»).
function Po.Cifra(clave, valor)
	local p = porClave[clave]
	if not p or clave == "fiel" then return L[Po.FIEL.texto] end
	if p.cuenta then
		local n = floor((tonumber(valor) or 0) + 0.5)
		return N.Plural(n, L[p.uno], L[p.varios])
	end
	return format(L[p.de], numero(valor))
end

-- inicio = Po.Foto() del principio (o nil); lugar = nombre; tipo = "mazmorra" | "campo" | "prueba".
-- -> { lugar, tipo, t, gente = { { nombre, clase, yo, premios = { { clave, valor } }, dano } }, oculto }
function Po.Calcular(inicio, lugar, tipo)
	inicio = type(inicio) == "table" and inicio or {}
	local grupo, enGrupo = unidades()
	local gente, lista = {}, {}
	local oculto = false
	local function persona(nombre, x)
		local g = gente[nombre]
		if not g then
			local u = grupo[nombre]
			-- Con grupo, solo los del grupo (el medidor trae también las mascotas).
			if enGrupo > 0 and not u then return nil end
			g = { nombre = nombre, clase = (u and u.clase) or (x and x.clase), yo = (u and u.yo) or (x and x.yo) or false,
				premios = {}, valores = {}, orden = #lista + 1 }
			gente[nombre] = g
			lista[#lista + 1] = g
		end
		return g
	end
	-- Los del grupo, aunque no traigan números (salen con «Huella fiel»).
	local nombres = {}
	for nombre in pairs(grupo) do nombres[#nombres + 1] = nombre end
	table.sort(nombres, function(a, b)
		local ya, yb = grupo[a].yo, grupo[b].yo
		if ya ~= yb then return ya end
		return a < b
	end)
	for _, nombre in ipairs(nombres) do persona(nombre) end
	for _, p in ipairs(Po.PREMIOS) do
		local datos, sec = Po.LeerTipo(p.tipo)
		if sec then oculto = true end
		local antes = type(inicio[p.clave]) == "table" and inicio[p.clave] or {}
		-- En el orden del medidor (de mayor a menor), para que un empate sea siempre igual.
		local orden = {}
		for nombre, x in pairs(datos) do orden[#orden + 1] = { nombre = nombre, x = x } end
		table.sort(orden, function(a, b) return a.x.orden < b.x.orden end)
		for _, e in ipairs(orden) do
			local g = persona(e.nombre, e.x)
			if g then
				local a = tonumber(antes[e.nombre])
				local v = e.x.valor
				if a and v >= a then v = v - a end
				g.valores[p.clave] = v
				if not g.clase and e.x.clase then g.clase = e.x.clase end
			end
		end
	end
	-- Cada premio, a quien más hizo de eso (más de cero).
	for _, p in ipairs(Po.PREMIOS) do
		local mejor, mv = nil, 0
		for _, g in ipairs(lista) do
			local v = g.valores[p.clave]
			if type(v) == "number" and v > mv then mejor, mv = g, v end
		end
		if mejor then mejor.premios[#mejor.premios + 1] = { clave = p.clave, valor = mv } end
	end
	for _, g in ipairs(lista) do
		if #g.premios == 0 then g.premios[1] = { clave = "fiel" } end
		g.dano = g.valores.dano or 0
	end
	-- Al centro, quien más premios se llevó (sin contar la broma), luego el daño.
	local function serios(g)
		local n = 0
		for _, x in ipairs(g.premios) do
			local p = porClave[x.clave]
			if x.clave ~= "fiel" and not (p and p.broma) then n = n + 1 end
		end
		return n
	end
	table.sort(lista, function(a, b)
		local sa, sb = serios(a), serios(b)
		if sa ~= sb then return sa > sb end
		if a.dano ~= b.dano then return a.dano > b.dano end
		return a.orden < b.orden
	end)
	local out = {}
	for i = 1, min(Po.MAX, #lista) do
		local g = lista[i]
		out[i] = { nombre = g.nombre, clase = g.clase, yo = g.yo, premios = g.premios, dano = g.dano }
	end
	return { lugar = lugar, tipo = tipo or "mazmorra", t = D.Ahora(), gente = out, oculto = oculto } -- 1.5.0 (C48)
end

-- Cuántos premios de verdad hay (sin contar «Huella fiel»).
function Po.Premiados(r)
	local n = 0
	for _, g in ipairs(type(r) == "table" and type(r.gente) == "table" and r.gente or {}) do
		for _, x in ipairs(type(g.premios) == "table" and g.premios or {}) do
			if x.clave ~= "fiel" and porClave[x.clave] then n = n + 1 end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- El último podio (por personaje, para /alfa podio tras un /reload)
---------------------------------------------------------------------------
local ultimo
function Po.Ultimo()
	if ultimo then return ultimo end
	local g = N.DatosPersonaje(ID).podio
	return type(g) == "table" and type(g.gente) == "table" and g or nil
end
local function guardar(r)
	ultimo = r
	if r and r.tipo ~= "prueba" then N.DatosPersonaje(ID).podio = r end
end
Po.Guardar = guardar

---------------------------------------------------------------------------
-- El chat del grupo (solo con tu clic)
---------------------------------------------------------------------------
local function canal()
	local instancia = rawget(_G, "LE_PARTY_CATEGORY_INSTANCE")
	local casa = rawget(_G, "LE_PARTY_CATEGORY_HOME")
	local enBanda, enGrupo = rawget(_G, "IsInRaid"), rawget(_G, "IsInGroup")
	if N.SiJuego(enBanda) then
		if instancia and N.SiJuego(enBanda, instancia) and not (casa and N.SiJuego(enBanda, casa)) then return "INSTANCE_CHAT" end
		return "RAID"
	end
	if N.SiJuego(enGrupo) then
		if instancia and N.SiJuego(enGrupo, instancia) and not (casa and N.SiJuego(enGrupo, casa)) then return "INSTANCE_CHAT" end
		return "PARTY"
	end
	return nil
end
Po.Canal = canal

-- Una sola línea: «Alfa · El podio de la manada (Minas): Colmillo de la manada: Lobato · ...».
function Po.Linea(r)
	r = type(r) == "table" and r or Po.Ultimo()
	if not r or type(r.gente) ~= "table" then return nil end
	local cabeza = r.lugar and format(L["Alfa · El podio de la manada (%s):"], r.lugar) or L["Alfa · El podio de la manada:"]
	local partes = {}
	local largo = #cabeza
	for _, g in ipairs(r.gente) do
		for _, x in ipairs(g.premios or {}) do
			local p = porClave[x.clave]
			if p and x.clave ~= "fiel" then
				local pieza = format(L["%s: %s"], L[p.titulo], g.nombre)
				if largo + #pieza + 3 > Po.LINEA_MAX then break end
				partes[#partes + 1] = { pieza = pieza, i = p.orden or 9 }
				largo = largo + #pieza + 3
			end
		end
	end
	if #partes == 0 then return nil end
	table.sort(partes, function(a, b) return a.i < b.i end)
	local t = {}
	for i, x in ipairs(partes) do t[i] = x.pieza end
	return cabeza .. " " .. table.concat(t, " \194\183 ")
end
for i, p in ipairs(Po.PREMIOS) do p.orden = i end

-- -> true | false, por qué
function Po.PuedeCompartir()
	if enCombate() then return false, L["Se puede compartir al salir de combate."] end
	if not canal() then return false, L["Únete a un grupo para compartir el podio."] end
	if not Po.Linea() then return false, L["Todavía no hay premios que compartir."] end
	return true
end

local enviado -- (un doble clic no manda dos veces)
function Po.Compartir()
	local ok, porque = Po.PuedeCompartir()
	if not ok then N.Imprimir(porque) return false, porque end
	local ahora = GetTime and GetTime() or 0
	if enviado and ahora - enviado < 10 then return false, "repetido" end
	enviado = ahora
	local linea = Po.Linea()
	local CI = rawget(_G, "C_ChatInfo")
	local enviar = (type(CI) == "table" and type(CI.SendChatMessage) == "function" and CI.SendChatMessage) or rawget(_G, "SendChatMessage")
	if type(enviar) ~= "function" then return false end
	local bien = pcall(enviar, linea, canal())
	return bien and true or false
end

---------------------------------------------------------------------------
-- La ventana: el escenario y los pedestales
---------------------------------------------------------------------------
local COL_W, ENTRE, MODELO_H = 150, 12, 190
-- Lo alto de cada pedestal por lugar (1 = el del centro).
local PEDESTAL = { 118, 98, 98, 82, 82 }
local v, ui = nil, { cols = {} }

-- Los lugares en el escenario, de izquierda a derecha: el 1 al centro.
local function asientos(n)
	local fila = {}
	for i = 1, n do
		if i == 1 then fila[1] = 1
		elseif i % 2 == 0 then table.insert(fila, 1, i)
		else fila[#fila + 1] = i end
	end
	return fila
end
Po.Asientos = asientos

local function colorClase(clase)
	local CC = rawget(_G, "C_ClassColor")
	if type(clase) == "string" and type(CC) == "table" and type(CC.GetClassColor) == "function" then
		local ok, c = pcall(CC.GetClassColor, clase)
		if ok and type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
	end
	local R = rawget(_G, "RAID_CLASS_COLORS")
	local c = type(clase) == "string" and type(R) == "table" and R[clase]
	if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
	return K.Color("texto")
end

local function iconoClase(t, clase)
	local co = rawget(_G, "CLASS_ICON_TCOORDS")
	local c = type(clase) == "string" and type(co) == "table" and co[clase]
	if type(c) == "table" and type(c[1]) == "number" then
		t:SetTexture("Interface\\WorldStateFrame\\Icons-Classes")
		t:SetTexCoord(c[1], c[2], c[3], c[4])
		t:SetVertexColor(1, 1, 1, 1)
		return true
	end
	t:SetTexture(K.Lobo("normal"))
	t:SetTexCoord(0, 1, 0, 1)
	t:SetVertexColor(K.Color("acento"))
	return false
end

local function nuevaCol(padre)
	local c = CreateFrame("Frame", nil, padre)
	c:SetSize(COL_W, MODELO_H + PEDESTAL[1])
	-- Una línea de luz bajo las patas de cada lobo.
	c.Luz = K.Plano(c, "acento", "ARTWORK", 1)
	c.Luz:SetAlpha(0.35)
	-- El modelo 3D (sin ratón: no gira ni atrapa nada).
	local okM, m = pcall(CreateFrame, "PlayerModel", nil, c)
	if okM and m then
		c.Modelo = m
		if m.EnableMouse then m:EnableMouse(false) end
		m:Hide()
	end
	-- Sin modelo: el ícono de su clase (o la huella de Lya).
	c.Escudo = CreateFrame("Frame", nil, c)
	c.Escudo:SetSize(84, 84)
	c.Escudo.caja = K.Caja(c.Escudo, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	c.Icono = c.Escudo:CreateTexture(nil, "ARTWORK")
	c.Icono:SetPoint("TOPLEFT", c.Escudo, "TOPLEFT", 8, -8)
	c.Icono:SetPoint("BOTTOMRIGHT", c.Escudo, "BOTTOMRIGHT", -8, 8)
	c.Escudo:Hide()
	-- El pedestal.
	c.Pedestal = CreateFrame("Frame", nil, c)
	c.Pedestal.caja = K.Caja(c.Pedestal, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	c.Lugar = K.Texto(c.Pedestal, "mayus", "textoTenue")
	c.Premio = K.Texto(c.Pedestal, "encabezado", "acento")
	c.Nombre = K.Texto(c.Pedestal, "cuerpo", "texto")
	c.Cifra = K.Texto(c.Pedestal, "pequeno", "textoSuave")
	c.Tambien = K.Texto(c.Pedestal, "pequeno", "textoTenue")
	for _, fs in ipairs({ c.Lugar, c.Premio, c.Nombre, c.Cifra, c.Tambien }) do fs:SetJustifyH("CENTER") end
	return c
end

local function armar()
	v = K.Ventana({ nombre = "AlfaMazmorrasPodio", titulo = L["El podio de la manada"], icono = "ic-manada",
		ancho = 2 * 24 + Po.MAX * COL_W + (Po.MAX - 1) * ENTRE + 16, alto = 560 })
	local c = v.Cuerpo
	ui.lobo = c:CreateTexture(nil, "ARTWORK")
	ui.lobo:SetSize(36, 36)
	ui.lobo:SetTexture(K.Lobo("aullando"))
	ui.lobo:SetVertexColor(K.Color("acento"))
	ui.intro = K.Texto(c, "texto", "textoSuave")
	ui.escena = CreateFrame("Frame", nil, c)
	ui.escena.caja = K.Caja(ui.escena, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	ui.cielo = CreateFrame("Frame", nil, ui.escena)
	ui.cielo:SetPoint("TOPLEFT", ui.escena, "TOPLEFT", 1, -1)
	ui.cielo:SetPoint("BOTTOMRIGHT", ui.escena, "BOTTOMRIGHT", -1, 1)
	if ui.cielo.SetClipsChildren then ui.cielo:SetClipsChildren(true) end
	local Es = rawget(_G, "AlfaEscritorio")
	if type(Es) == "table" and type(Es.Cielo) == "function" then pcall(Es.Cielo, ui.cielo) end
	ui.nada = K.Texto(c, "texto", "textoTenue")
	ui.compartir = K.Boton(v, L["Compartir en el grupo"], function() Po.Compartir() Po.PintarPie() end, { tipo = "primario", icono = "ic-manada" })
	K.ConInfo(ui.compartir, L["Compartir en el grupo"], L["Manda una sola línea con los premios al chat de tu grupo. Solo cuando tú le das clic."])
	v:SetPie({ ui.compartir }, { K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" }) })
	v.alAcomodar = function() if v:IsShown() and ui.r then Po.Pintar(ui.r) end end
	v:HookScript("OnHide", function()
		for _, col in ipairs(ui.cols) do
			if col.Modelo then pcall(col.Modelo.ClearModel, col.Modelo) col.Modelo:Hide() end
		end
	end)
end
function Po.Ventana() return v end
-- (para el banco)
function Po.BotonCompartir() return ui.compartir end
function Po.Figuras() return ui.figuras or {} end
function Po.Columnas() return ui.cols end

function Po.PintarPie()
	if not (v and ui.compartir) then return end
	local ok, porque = Po.PuedeCompartir()
	ui.compartir:SetActivo(ok, porque)
end

-- El modelo si su unidad está a la vista; si no, el ícono de su clase. -> "modelo" | "icono"
local function ponerFigura(col, g, unidad, giro)
	local m = col.Modelo
	if m and unidad and N.SiJuego(rawget(_G, "UnitIsVisible"), unidad) then
		local ok = pcall(m.SetUnit, m, unidad)
		if ok then
			if m.SetFacing then pcall(m.SetFacing, m, giro or 0) end
			m:Show()
			col.Escudo:Hide()
			return "modelo"
		end
	end
	if m then pcall(m.ClearModel, m) m:Hide() end
	iconoClase(col.Icono, g.clase)
	col.Escudo:Show()
	return "icono"
end

local function escribir(fs, texto, y, ancho, lineas, padre)
	K.Escribir(fs, texto or "")
	fs:ClearAllPoints()
	fs:SetPoint("TOP", padre, "TOP", 0, -y)
	fs:Show()
	return y + K.Parrafo(fs, ancho, lineas or 2)
end

function Po.Pintar(r)
	if not v then armar() end
	ui.r = r
	local c = v.Cuerpo
	local ancho = v:AnchoCuerpo()
	local sub = r.lugar or ""
	if r.tipo == "prueba" then sub = L["Prueba con una manada de mentira"] end
	v:SetTitulo(L["El podio de la manada"], sub, "ic-manada")
	ui.lobo:ClearAllPoints()
	ui.lobo:SetPoint("TOPLEFT", c, "TOPLEFT", 24, -16)
	K.Escribir(ui.intro, r.tipo == "campo" and L["Así peleó tu manada en el campo de batalla. Cada lobo, su premio."]
		or L["Así cazó tu manada en esta vuelta. Cada lobo, su premio."])
	ui.intro:ClearAllPoints()
	ui.intro:SetPoint("LEFT", ui.lobo, "RIGHT", 10, 0)
	K.Parrafo(ui.intro, ancho - 46, 2)
	local y = 16 + 36 + 12
	local gente = type(r.gente) == "table" and r.gente or {}
	local n = min(Po.MAX, #gente)
	-- Sin premios que dar (el juego ocultó los números): lo dice.
	if n == 0 or Po.Premiados(r) == 0 then
		n = 0
		ui.escena:Hide()
		for _, col in ipairs(ui.cols) do col:Hide() end
		K.Escribir(ui.nada, r.oculto and L["El juego todavía oculta los números de la pelea. Abre el podio de nuevo al salir de la mazmorra."]
			or L["Esta vez el medidor del juego no trae a nadie. Revisa que esté encendido en las opciones del juego."])
		ui.nada:ClearAllPoints()
		ui.nada:SetPoint("TOPLEFT", c, "TOPLEFT", 24, -y)
		ui.nada:Show()
		y = y + K.Parrafo(ui.nada, ancho, 3) + 24
		v:SetHeight(y + 56 + 56)
		Po.PintarPie()
		return "vacio"
	end
	ui.nada:Hide()
	-- Lo alto de cada pedestal: el de su lugar, o más si su texto lo pide.
	local fila = asientos(n)
	local altos, alto = {}, 0
	local anchoTexto = COL_W - 16
	for lugar = 1, n do
		local col = ui.cols[lugar] or nuevaCol(ui.escena)
		ui.cols[lugar] = col
		local g = gente[lugar]
		local primero = g.premios and g.premios[1] or { clave = "fiel" }
		local p = porClave[primero.clave] or Po.FIEL
		col.Premio:SetTextColor(K.Color(lugar == 1 and "oro" or (p.broma and "textoSuave" or "acento")))
		local h = 10
		h = escribir(col.Lugar, lugar == 1 and L["Al centro"] or format(L["Lugar %d"], lugar), h, anchoTexto, 1, col.Pedestal) + 4
		h = escribir(col.Premio, L[p.titulo], h, anchoTexto, 2, col.Pedestal) + 2
		h = escribir(col.Nombre, g.yo and format(L["%s (tú)"], g.nombre) or g.nombre, h, anchoTexto, 1, col.Pedestal) + 2
		col.Nombre:SetTextColor(colorClase(g.clase))
		h = escribir(col.Cifra, Po.Cifra(primero.clave, primero.valor), h, anchoTexto, 2, col.Pedestal)
		local otros = {}
		for i = 2, #(g.premios or {}) do
			local q = porClave[g.premios[i].clave]
			if q then otros[#otros + 1] = L[q.titulo] end
		end
		if #otros > 0 then
			h = escribir(col.Tambien, format(L["También: %s"], table.concat(otros, ", ")), h + 2, anchoTexto, 2, col.Pedestal)
		else
			col.Tambien:Hide()
		end
		altos[lugar] = max(PEDESTAL[lugar] or 82, h + 10)
		alto = max(alto, altos[lugar])
	end
	-- Un poco más alto el del centro, siempre.
	if n > 1 then altos[1] = max(altos[1], alto + 12) alto = altos[1] end
	local escenaH = MODELO_H + alto + 16
	local escenaW = n * COL_W + (n - 1) * ENTRE + 32
	ui.escena:ClearAllPoints()
	ui.escena:SetPoint("TOP", c, "TOP", 0, -y)
	ui.escena:SetSize(min(ancho, max(escenaW, 320)), escenaH)
	ui.escena:Show()
	local x0 = -(n * COL_W + (n - 1) * ENTRE) / 2
	local figuras = {}
	local grupo = unidades()
	for i, lugar in ipairs(fila) do
		local col = ui.cols[lugar]
		local g = gente[lugar]
		col:ClearAllPoints()
		col:SetPoint("BOTTOMLEFT", ui.escena, "BOTTOM", x0 + (i - 1) * (COL_W + ENTRE), 8)
		col:SetSize(COL_W, MODELO_H + altos[lugar])
		col.Pedestal:ClearAllPoints()
		col.Pedestal:SetPoint("BOTTOMLEFT", col, "BOTTOMLEFT", 0, 0)
		col.Pedestal:SetSize(COL_W, altos[lugar])
		col.Luz:ClearAllPoints()
		col.Luz:SetPoint("BOTTOMLEFT", col.Pedestal, "TOPLEFT", 24, 0)
		col.Luz:SetPoint("BOTTOMRIGHT", col.Pedestal, "TOPRIGHT", -24, 0)
		col.Luz:SetHeight(2)
		if col.Modelo then
			col.Modelo:ClearAllPoints()
			col.Modelo:SetPoint("BOTTOMLEFT", col.Pedestal, "TOPLEFT", 0, 0)
			col.Modelo:SetSize(COL_W, MODELO_H)
		end
		col.Escudo:ClearAllPoints()
		col.Escudo:SetPoint("BOTTOM", col.Pedestal, "TOP", 0, 24)
		-- Los de los lados miran un poco hacia el centro.
		local giro = (i < (#fila + 1) / 2) and 0.35 or ((i > (#fila + 1) / 2) and -0.35 or 0)
		-- (en la prueba, la manada es de mentira: solo tú tienes modelo)
		local u = r.tipo ~= "prueba" and grupo[g.nombre] or nil
		figuras[lugar] = ponerFigura(col, g, u and u.unidad or (g.yo and "player" or nil), giro)
		col:Show()
	end
	for i = n + 1, #ui.cols do ui.cols[i]:Hide() end
	ui.figuras = figuras
	y = y + escenaH + 20
	v:SetHeight(y + 56 + 56)
	Po.PintarPie()
	return "podio"
end

function Po.Abrir(r)
	if enCombate() then
		-- 1.4.8 (U26): se abre solo al terminar la pelea.
		if N.FueraDeCombate then
			N.FueraDeCombate("mazmorras.podio", function() Po.Abrir(r) end)
			N.Imprimir(L["Lo abro en cuanto termine la pelea."])
		else
			N.Imprimir(L["El podio se abre al salir de combate."])
		end
		return false
	end
	r = type(r) == "table" and r or Po.Ultimo()
	if not r then
		N.Imprimir(L["Todavía no hay podio: termina una mazmorra o un campo de batalla con tu grupo."])
		return false
	end
	if r ~= ultimo then ultimo = r end
	if not v then armar() end
	v:Abrir()
	local ok, err = pcall(Po.Pintar, r)
	if not ok then N.Error(err) end
	return true
end

function Po.Cerrar() if v then v:Cerrar() end end

-- Una pelea: el podio se va (nada que tape ni atrape clics en combate).
N.Evento("PLAYER_REGEN_DISABLED", function() if v and v:IsShown() then v:Cerrar() end end)

---------------------------------------------------------------------------
-- La prueba: una manada de mentira (tú y cuatro lobos)
---------------------------------------------------------------------------
function Po.Prueba()
	local okN, n = pcall(UnitName, "player")
	local yo = okN and limpio(N.Leer(n)) or L["Tú"]
	local okC, _, clase = pcall(UnitClass, "player")
	clase = okC and N.Leer(clase) or nil
	local r = { lugar = L["Una vuelta de prueba"], tipo = "prueba", t = (time and time()) or 0, gente = {
		{ nombre = yo, clase = type(clase) == "string" and clase or "WARRIOR", yo = true,
			premios = { { clave = "dano", valor = 48200 }, { clave = "cortes", valor = 7 } } },
		{ nombre = "Colmillo", clase = "PRIEST", premios = { { clave = "curacion", valor = 39100 } } },
		{ nombre = "Roca", clase = "WARRIOR", premios = { { clave = "recibido", valor = 61800 } } },
		{ nombre = "Sombra", clase = "MAGE", premios = { { clave = "muertes", valor = 3 } } },
		{ nombre = "Brisa", clase = "DRUID", premios = { { clave = "limpiezas", valor = 5 } } },
	} }
	ultimo = r
	return Po.Abrir(r)
end

---------------------------------------------------------------------------
-- El aviso (nunca la ventana sola)
---------------------------------------------------------------------------
function Po.Ofrecer(r, key)
	if not activo() or type(r) ~= "table" or type(r.gente) ~= "table" or #r.gente < 2 or Po.Premiados(r) == 0 then return false end
	guardar(r)
	-- 1.5.6 (N7): el final se cuenta una vez: si la tarjeta de la vuelta (Resumen.lua) está a
	-- la vista o por salir, el podio va en ella («Ver el podio») y no en otro aviso.
	local Rs = M.ResumenVuelta
	if key and Rs and Rs.ConPodio and Rs.ConPodio(r, key) then return true end
	if not (K and K.Aviso) then return false end
	K.Aviso({
		id = "mazmorras.podio", titulo = L["La manada sube al podio"],
		texto = r.lugar and format(L["%s: un premio para cada lobo de tu grupo."], r.lugar) or L["Un premio para cada lobo de tu grupo."],
		icono = "ic-manada", tono = "acento", prioridad = "util", duracion = 20, caduca = 600,
		acciones = { { texto = L["Ver el podio"], alClic = function() Po.Abrir(r) end } },
	})
	return true
end

-- Calcula y ofrece fuera de combate; si el juego oculta todo, se intenta al salir.
local pendiente
local function alTerminar(inicio, lugar, tipo, key)
	if not activo() then return end
	N.FueraDeCombate("mazmorras.podio", function()
		local ok, r = pcall(Po.Calcular, inicio, lugar, tipo)
		if not ok then
			N.Error(r)
			return
		end
		if r.oculto and Po.Premiados(r) == 0 then
			pendiente = { inicio = inicio, lugar = lugar, tipo = tipo }
			return
		end
		pendiente = nil
		Po.Ofrecer(r, key)
	end)
end
Po.AlTerminar = alTerminar

-- El fin de una mazmorra (o banda): el cronómetro cierra la vuelta (Datos.lua).
local Cr = M.Crono
if Cr and Cr.Fin then
	local fin = Cr.Fin
	Cr.Fin = function(key, ...)
		local v0 = vuelta()
		local inicio = v0 and v0.key == key and v0.podio0 or nil
		local r = fin(key, ...)
		if type(r) == "table" then
			local lugar = D.Nombre and D.Nombre(key) or nil
			-- Un momento después: primero el resumen de la vuelta (Resumen.lua).
			local f = function() alTerminar(inicio, lugar, "mazmorra", key) end
			if N.Una then N.Una("mazmorras.podioFin", 3, f) else f() end
		end
		return r
	end
end

-- La vuelta empieza al entrar (Cronometro.lua, a los 3 s): lo que llevaba el medidor.
local campo -- { inicio, lugar } en un campo de batalla
local function instancia()
	if not IsInInstance then return false end
	local ok, dentro, tipo = pcall(IsInInstance)
	dentro, tipo = ok and N.Leer(dentro), ok and N.Leer(tipo)
	return dentro == true, tipo
end
N.Evento("PLAYER_ENTERING_WORLD", function()
	medidorSecreto = false -- (1.7.9: en otro lugar se vuelve a mirar)
	local f = function()
		N.FueraDeCombate("mazmorras.podioInicio", function()
			local dentro, tipo = instancia()
			if dentro and tipo == "pvp" then
				local nombre
				if GetInstanceInfo then
					local ok, x = pcall(GetInstanceInfo)
					nombre = ok and N.Leer(x) or nil
				end
				campo = { inicio = Po.Foto(), lugar = type(nombre) == "string" and nombre or nil, hecho = false }
				return
			end
			campo = nil
			if dentro then Po.AnotarInicio() return end
			-- Afuera: el podio que el juego ocultaba adentro.
			if pendiente then
				local p = pendiente
				pendiente = nil
				local ok, r = pcall(Po.Calcular, p.inicio, p.lugar, p.tipo)
				if ok and type(r) == "table" then Po.Ofrecer(r) end
			end
		end)
	end
	if N.Una then N.Una("mazmorras.podioInicio", 6, f) else f() end
end)

-- El fin de un campo de batalla.
N.Evento("PVP_MATCH_COMPLETE", function()
	if not campo or campo.hecho then return end
	campo.hecho = true
	alTerminar(campo.inicio, campo.lugar, "campo")
end)

---------------------------------------------------------------------------
-- /alfa podio
---------------------------------------------------------------------------
N.Comando("podio", function(resto)
	resto = type(resto) == "string" and resto:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
	if resto == "prueba" or resto == "test" then return Po.Prueba() end
	return Po.Abrir()
end, L["el podio de la manada de tu última mazmorra o campo de batalla (también: prueba)"])
