-- Alfa - La Jauría: la lista de ignorados de la manada (1.4.3). toxic3000 / La
-- Jauría. GPL-3.0.
--
-- Alguien molesta en el chat y otros lobos de tu hermandad ya lo ignoraron.
-- Quien quiere (manada.ignoradosCompartir, apagado de fábrica) comparte los
-- NOMBRES de su lista de ignorados del juego con su hermandad, nada más: ni por
-- qué, ni cuándo. No se difunde sola: solo cuando alguien abre «Ignorados de la
-- manada» y pulsa «Pedir la lista», y solo por susurro oculto a quien la pidió.
-- En esa ventana ves cada nombre y cuántos lobos lo ignoran, y tú decides uno
-- por uno con «Ignorar» (la lista de ignorados del juego, C_FriendList.AddIgnore,
-- sin restricciones en su documentación). Nunca se ignora a nadie solo.
--
-- Mensajes (Red.lua; 1z es nuevo en la 1.4.3):
--   1z|?                       por la hermandad: ¿me pasan sus ignorados?
--   1z|l|<nombre,nombre,...>   por susurro, a quien pidió (hasta POR_MENSAJE por mensaje)
--
--   Ig.Mios() -> { nombre } ; Ig.Pedir() -> ok, por qué ; Ig.Lista() -> { { nombre, veces, de, ignorado } }
--   Ig.Ignorar(nombre) -> ok ; Ig.Abrir() ; Ig.Visible()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L, ID = M.U, M.L, M.ID

local Ig = {}
M.Ignorados = Ig

local type, pairs, ipairs, tostring, format, sort, concat, pcall = type, pairs, ipairs, tostring, string.format, table.sort, table.concat, pcall

local V = "1"
local TIPO = "z"
local MAX_MIOS = 30      -- nombres que compartes, como mucho
local POR_MENSAJE = 6
local VIGENCIA = 180     -- las respuestas valen 3 minutos tras pedir
local CADA_PEDIR = 30
local CADA_RESPUESTA = 60
local TOPE = 100         -- nombres distintos que se juntan

N.Fabrica(ID, { ignoradosCompartir = false })
local function comparto() return N.Get(ID, "ignoradosCompartir") == true end

Ig.version = 0
local function cambio()
	Ig.version = Ig.version + 1
	if Ig.Visible and Ig.Visible() then Ig.Llenar() end
	if M.Avisar then M.Avisar() end
end

Ig.MOTIVOS = {
	hermandad = "Necesitas una hermandad: la lista se le pide a los lobos de la tuya.",
	espera = "Ya la pediste. Espera unos segundos.",
	red = "Ahora no se puede hablar con la manada. Prueba en un rato.",
}

-- Un nombre de personaje: letras (con acentos o de otro alfabeto) y, si
-- acaso, «-Reino». Nada de comas, barras ni enlaces.
local function nombreValido(s)
	if type(s) ~= "string" or U.Secreto(s) then return nil end
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" or #s > 48 or s:find("[|,:;%c%d]") or s:find("%s%s") then return nil end
	return s
end
Ig.NombreValido = nombreValido

local function F() local x = rawget(_G, "C_FriendList") return type(x) == "table" and x or nil end

function Ig.Mios()
	local out = {}
	local FL = F()
	if not (FL and type(FL.GetNumIgnores) == "function" and type(FL.GetIgnoreName) == "function") then return out end
	local ok, n = pcall(FL.GetNumIgnores)
	n = ok and N.LeerNumero(n, 0) or 0
	for i = 1, math.min(n, 100) do
		local bien, nombre = pcall(FL.GetIgnoreName, i)
		nombre = bien and nombreValido(U.Leer(nombre)) or nil
		if nombre then out[#out + 1] = nombre end
		if #out >= MAX_MIOS then break end
	end
	return out
end

function Ig.YaLoIgnoras(nombre)
	local FL = F()
	if FL and type(FL.IsIgnored) == "function" then
		local ok, si = pcall(FL.IsIgnored, nombre)
		if ok and U.Leer(si) ~= nil then return U.Leer(si) and true or false end
	end
	local c = U.Clave(nombre)
	for _, n in ipairs(Ig.Mios()) do if U.Clave(n) == c then return true end end
	return false
end

---------------------------------------------------------------------------
-- Pedir la lista y juntar lo que llega
---------------------------------------------------------------------------

local pedidaEn = -math.huge
local juntos, nJuntos = {}, 0 -- clave del nombre -> { nombre, de = { [clave] = nombre } }

function Ig.Pedir()
	if not U.EnHermandad() then return false, "hermandad" end
	local ahora = U.Ahora()
	if ahora - pedidaEn < CADA_PEDIR then return false, "espera" end
	if not M.Red.EnviarHermandad("z?", V .. TIPO .. "|?") then return false, "red" end
	pedidaEn = ahora
	wipe(juntos) nJuntos = 0
	cambio()
	return true
end

function Ig.PedirYDecir()
	local ok, por = Ig.Pedir()
	if ok then U.Decir(L["Le pedí a tu hermandad su lista de ignorados. Llega en unos segundos."])
	elseif Ig.MOTIVOS[por] then U.Decir(L[Ig.MOTIVOS[por]]) end
	return ok
end

function Ig.Pidiendo() return U.Ahora() - pedidaEn <= VIGENCIA end

function Ig.Lista()
	local out = {}
	for _, x in pairs(juntos) do
		local de = {}
		for _, n in pairs(x.de) do de[#de + 1] = n end
		sort(de)
		out[#out + 1] = { nombre = x.nombre, veces = #de, de = de, ignorado = Ig.YaLoIgnoras(x.nombre) }
	end
	sort(out, function(a, b) if a.veces ~= b.veces then return a.veces > b.veces end return U.Plegar(a.nombre) < U.Plegar(b.nombre) end)
	return out
end

-- Solo con tu clic: lo agrega a tu lista de ignorados del juego.
function Ig.Ignorar(nombre)
	nombre = nombreValido(nombre)
	local FL = F()
	if not (nombre and FL and type(FL.AddIgnore) == "function") then return false end
	local ok = pcall(FL.AddIgnore, nombre)
	if ok then U.Decir(format(L["Listo: ignoras a %s. Lo quitas en la lista de ignorados del juego."], nombre)) end
	cambio()
	return ok
end

local respondidoA = {}
M.Red.Oyentes[TIPO] = function(clave, remitente, _, f, canal)
	if f[1] == "?" then
		if canal ~= "GUILD" or not comparto() then return end
		local ahora = U.Ahora()
		if respondidoA[clave] and ahora - respondidoA[clave] < CADA_RESPUESTA then return end
		local mios = Ig.Mios()
		if #mios == 0 then return end
		U.Podar(respondidoA, CADA_RESPUESTA, ahora)
		respondidoA[clave] = ahora
		local destino = U.Destino(remitente)
		N.Despues(1 + math.random() * 5, function()
			for i = 1, #mios, POR_MENSAJE do
				local trozo = {}
				for j = i, math.min(#mios, i + POR_MENSAJE - 1) do trozo[#trozo + 1] = mios[j] end
				M.Red.EnviarLibre("z:" .. clave .. ":" .. i, V .. TIPO .. "|l|" .. concat(trozo, ","), destino)
			end
		end)
		return
	end
	if f[1] ~= "l" or canal ~= "WHISPER" or not Ig.Pidiendo() then return end
	if type(f[2]) ~= "string" or U.Secreto(f[2]) then return end
	local quien = U.Mostrar(remitente)
	local hubo = false
	for n in f[2]:gmatch("[^,]+") do
		n = nombreValido(n)
		local c = n and U.Clave(n)
		if c and c ~= U.MiClave() then
			local x = juntos[c]
			if not x and nJuntos < TOPE then x = { nombre = n, de = {} } juntos[c] = x nJuntos = nJuntos + 1 end
			if x then x.de[clave] = quien hubo = true end
		end
	end
	if hubo then cambio() end
end
M.Red.Libres[TIPO] = true

---------------------------------------------------------------------------
-- La ventana «Ignorados de la manada» (/alfa ignorados)
---------------------------------------------------------------------------
local v, ui = nil, {}

local function tarjetas()
	local out = {}
	for _, x in ipairs(Ig.Lista()) do
		local nombre = x.nombre
		out[#out + 1] = { variante = "compacta", icono = "ic-alerta", tono = x.ignorado and "neutro" or "aviso",
			titulo = nombre,
			texto = format(x.veces == 1 and L["Lo ignora %d lobo: %s"] or L["Lo ignoran %d lobos: %s"], x.veces, concat(x.de, ", ")),
			valor = x.ignorado and L["Ya lo ignoras"] or nil,
			accion = not x.ignorado and { texto = L["Ignorar"], alClic = function() Ig.Ignorar(nombre) end } or nil }
	end
	return out
end
Ig.Tarjetas = tarjetas

local function llenar()
	if not (v and v:IsShown()) then return end
	local lista = tarjetas()
	local hay = #lista > 0
	local pedir = Ig.Pidiendo() and L["Pedir otra vez"] or L["Pedir la lista"]
	ui.pedir:SetTexto(pedir)
	-- 1.5.6 (A3): sin nombres, el botón va dentro de lo vacío (una sola salida, no dos).
	ui.vacio:Set({ lobo = "dormido",
		titulo = Ig.Pidiendo() and L["Nadie de tu hermandad comparte su lista"] or L["Pide la lista a tu hermandad"],
		texto = L["Solo llegan los nombres de quien lo quiso compartir. Tú decides a quién ignorar, uno por uno: Alfa nunca ignora a nadie solo."],
		accion = { texto = pedir, icono = "ic-manada", alClic = function() Ig.PedirYDecir() end } })
	K.Mostrar(ui.vacio, not hay)
	K.Mostrar(ui.pedir, hay)
	ui.sec:Set(L["A quién ignora la manada"], { cuenta = hay and N.Plural(#lista, L["%d nombre"], L["%d nombres"]) or nil })
	K.Mostrar(ui.sec, hay)
	ui.lista:Llenar(lista)
	K.Mostrar(ui.lista, hay)
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end
Ig.Llenar = llenar

function Ig.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	if not v then
		v = K.Ventana({ nombre = "AlfaManadaIgnorados", titulo = L["Ignorados de la manada"],
			subtitulo = L["Los nombres que tu hermandad ignora, si quiso compartirlos"],
			icono = "ic-manada", ancho = 560, alto = 480, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		ui.pedir = p:Agregar(K.Boton(p, L["Pedir la lista"], function() Ig.PedirYDecir() end, { tipo = "primario", icono = "ic-manada" }))
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "dormido", titulo = "" }))
		ui.sec = p:Agregar(K.Seccion(p, ""))
		ui.lista = p:Agregar(K.Rejilla(p, { min = 420, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	return true
end
function Ig.Visible() return v ~= nil and v:IsShown() end
function Ig.Ventana() return v end

N.Comando("ignorados", function() Ig.Abrir() end, L["los nombres que ignora tu hermandad, para que tú decidas"])
