-- Alfa - Comodidades (toxic3000 / La Jauría). GPL-3.0.
--
-- Las comodidades de calidad de vida, hechas con código propio. Desde la
-- 1.4.8 también las del motor que no van con la guía (vender lo gris,
-- reparar, las marcas, las peticiones de otros, el texto instantáneo, el botín
-- rápido...): Calidad.lua, Mercader.lua, Marcas.lua, Peticiones.lua y
-- Juego.lua, con los mismos ajustes «qol.*» y solo cuando el puente se las
-- cede al motor (nunca se hacen dos veces). Ver LEEME.md.
--
-- Sus ajustes viven en su propia página de la ventana de Alfa, hecha con el
-- Kit (Pagina.lua, en Ajustes > Comodidades). Este archivo guarda lo que
-- comparten las demás partes.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

M.N, M.L = N, L

-- 1.5.0: la pestaña «Misiones» de Ajustes > Misiones con el mismo nombre que
-- le da la ventana (sus textos), sin pasar por el motor.
function M.PestanaMisiones()
	local B = rawget(_G, "AlfaBase")
	local t = type(B) == "table" and type(B.Traducir) == "function" and B.Traducir("Quests") or nil
	return (type(t) == "string" and t ~= "") and t or L["Misiones"]
end
local ID = "comodidades"
M.ID = ID

---------------------------------------------------------------------------
-- Ajustes. Las opciones de dentro vienen encendidas: al encender un grupo
-- queda listo para usar. Desde la 1.2.0 vienen encendidas de fábrica las
-- recomendadas, el minimapa mejorado y las barras con el estilo de Alfa
-- (decisión de Toxic); quien ya tenía Alfa conserva lo suyo (la migración de
-- abajo deja anotados los valores de antes).
---------------------------------------------------------------------------
M.AJUSTES = {
	-- Misiones: aceptar y entregar todas (normales, diarias, semanales y completadas)
	misiones = false, misionesNormales = true, misionesDiarias = true, misionesSemanales = true, misionesEntregar = true,
	-- Vuelo: la siguiente parada bajo el temporizador del motor
	vueloParada = true,
	-- Minimapa: cuadrado, sin botones de addons a la vista y sin su menú
	minimapa = true, minimapaCuadrado = true, minimapaBotones = true, minimapaMenu = true,
	-- Colores de clase: tu marco y el del objetivo
	colores = true, coloresJugador = true, coloresObjetivo = true,
	-- Cuadro de información: a quién apunta, rango de hermandad, ocultarlo en combate y verlo con Mayús
	cuadro = true, cuadroObjetivo = true, cuadroRango = true, cuadroCombate = false, cuadroShift = true,
	-- Probador: botones de objetos y control de la animación
	probador = true, probadorBotones = true, probadorAnimacion = true,
	-- Sueltos: la cámara y los sonidos (las voces de error, calladas de fábrica)
	camara = false,
	silenciarErrores = true, silenciarDialogos = false, silenciarMascotas = false, silenciarGestos = false, silenciarLista = false,
	-- Estilo del chat (Chat.lua): "igual" sigue al estilo de Alfa (alfa, clasico, cristal)
	chat = true, chatEstilo = "igual", chatOpacidad = 0.7, chatPestanas = true, chatEscribir = true,
	chatLetra = true, chatBotones = false,
	-- Estilo del minimapa (MinimapaEstilo.lua)
	minimapaEstilo = true, minimapaEstiloTema = "igual", minimapaCabecera = true,
	-- Estilo de las barras (Barras.lua). Los grifos (o dragones) de la barra
	-- principal: "como" | "color" (con el estilo de las barras) | "ocultar"
	-- (con o sin el estilo; desde la 1.2.0 es el único ajuste de los grifos).
	barras = true, barrasEstilo = "igual", barrasBotones = true, barrasGrifos = "como",
	barrasExperiencia = true, barrasMenu = true,
	-- La barra de una forma vacía (Formas.lua): avisar una vez y ofrecer llenarla
	barraForma = true,
	-- 1.3.7. La barra de información (Info.lua): apagada, la página la ofrece.
	info = false,
	-- Números en las recargas de tus barras (Recargas.lua)
	recargas = false, recargasColor = true, recargasDestello = true,
	-- 1.9.2: el círculo del cursor (Cursor.lua): cursorCuando = "siempre" | "pelea" | "mazmorra"
	cursor = false, cursorCuando = "siempre", cursorTam = 1, cursorOpacidad = 0.8, cursorGlobal = true, cursorLanzar = true,
	-- Tu chat (Charla.lua): la hora, colores de clase, copiar, susurros y spam
	chatHora = false, chatClase = false, chatCopiar = true,
	susurros = false, susurrosSonido = true,
	spam = false, spamRepetidos = true,
	-- El ID en el cuadro (Ids.lua): con Mayús, o siempre (avanzado)
	cuadroID = true, cuadroIDSiempre = false,
	-- 1.7.1 (U2): todas las líneas de Alfa en el cuadro, sin presionar Mayús (lo lee Base/Ganchos.lua;
	-- de fábrica, las dos más útiles y con Mayús todas)
	cuadroTodo = false,
	-- 1.4.2 (Tu gente): quién se conecta y dónde anda (Conexiones.lua), invitar a
	-- quien te lo pide por susurro (Pedido.lua), lo que te escribieron mientras
	-- peleabas (Pendientes.lua), las flechas en el chat (Flechas.lua), «Copiar el
	-- nombre» (CopiarNombre.lua) y «Tu amigo» en el cuadro (Cuadro.lua).
	conexiones = true, conexionesInvitar = true,
	invitarSusurro = false, invitarSusurroTodos = false,
	susurrosPendientes = true, chatFlechas = false, copiarNombre = true, cuadroAmigo = true,
}

-- Los valores por omisión, desde el principio (las partes los leen al
-- cargar); la página se registra al final (Pagina.lua).
N.Fabrica(ID, M.AJUSTES)

-- 1.2.0, la mudanza de los ajustes (corre una sola vez por cuenta, N.Migracion):
--   * Quien ya tenía Alfa conserva lo que tenía: lo que hasta la 1.1.9 venía
--     apagado y ahora viene encendido queda anotado como apagado. Una
--     instalación nueva recibe lo nuevo.
--   * "Ocultar los grifos" (grifos) y "Grifos" del estilo de las barras eran
--     dos ajustes para lo mismo: queda uno, barrasGrifos.
M.ANTES_APAGADAS = { "minimapa", "colores", "cuadro", "probador", "silenciarErrores", "barras" }
N.Migracion(1, function(db)
	local s = type(db.settings) == "table" and db.settings or nil
	if not s then return end
	local mio = type(s[ID]) == "table" and s[ID] or {}
	if not (N.CuentaNueva and N.CuentaNueva()) then
		for _, k in ipairs(M.ANTES_APAGADAS) do
			if mio[k] == nil then mio[k] = false end
		end
	end
	if mio.grifos == true and mio.barrasGrifos == nil then mio.barrasGrifos = "ocultar" end
	mio.grifos = nil
	if next(mio) ~= nil then s[ID] = mio end
end)

-- Un ajuste del módulo como verdadero o falso.
function M.Get(clave)
	return N.Get(ID, clave) and true or false
end

-- Una opción de dentro de un grupo: su interruptor principal y ella.
function M.On(principal, opcion)
	if not M.Get(principal) then return false end
	return opcion == nil or M.Get(opcion)
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------

-- fn en su propio pcall: un error se informa y no corta lo demás.
function M.Seguro(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then N.Error(err) end
	return ok
end

-- Valores secretos (combate, mazmorras): se leen como desconocidos.
function M.Legible(v)
	local C = N.Cliente
	if C and C.Legible then return C.Legible(v) end
	if type(v) ~= "nil" and issecretvalue and issecretvalue(v) then return nil end
	return v
end

function M.Shift()
	local C = N.Cliente
	if C and C.Mayus then return C.Mayus() and true or false end
	return IsShiftKeyDown and IsShiftKeyDown() and true or false
end

-- 1.4.9: un borde recto de `grosor` píxeles (1 de fábrica) alrededor de
-- `marco`, que crece hacia afuera desde su orilla (como el borde del tema).
-- color: un token del Kit ("textMuted") o { r, g, b }; alfa encima. Se pinta
-- otra vez con cada cambio de estilo. -> las 4 texturas
function M.BordeFino(marco, color, alfa, capa, grosor)
	local K = N.Kit
	local e = rawget(marco, "alfaBordeFino")
	if not e then
		e = {}
		for i = 1, 4 do e[i] = marco:CreateTexture(nil, capa or "BORDER", nil, 7) e[i]:SetColorTexture(1, 1, 1, 1) end
		marco.alfaBordeFino = e
	end
	e.color, e.alfa = color, alfa
	local px = K.Pixel(marco)
	local n = (type(grosor) == "number" and grosor > 1) and math.floor(grosor + 0.5) or 1
	local w, o = px * n, px * (n - 1)
	local arriba, abajo, izq, der = e[1], e[2], e[3], e[4]
	arriba:ClearAllPoints() arriba:SetPoint("TOPLEFT", marco, "TOPLEFT", -o, o) arriba:SetPoint("TOPRIGHT", marco, "TOPRIGHT", o, o) arriba:SetHeight(w)
	abajo:ClearAllPoints() abajo:SetPoint("BOTTOMLEFT", marco, "BOTTOMLEFT", -o, -o) abajo:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", o, -o) abajo:SetHeight(w)
	izq:ClearAllPoints() izq:SetPoint("TOPLEFT", arriba, "BOTTOMLEFT", 0, 0) izq:SetPoint("BOTTOMLEFT", abajo, "TOPLEFT", 0, 0) izq:SetWidth(w)
	der:ClearAllPoints() der:SetPoint("TOPRIGHT", arriba, "BOTTOMRIGHT", 0, 0) der:SetPoint("BOTTOMRIGHT", abajo, "TOPRIGHT", 0, 0) der:SetWidth(w)
	if not e.pintor then
		e.pintor = function(x)
			local r, g, b = K.Color(x.color or "texto")
			for i = 1, 4 do x[i]:SetVertexColor(r, g, b, x.alfa or 1) end
		end
		K.Pintar(e, e.pintor)
	else
		e.pintor(e)
	end
	return e
end

-- Variables de la consola (CVar): nil si este cliente no la tiene.
function M.LeerCVar(nombre)
	if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(nombre) end
	return GetCVar and GetCVar(nombre) or nil
end

function M.PonerCVar(nombre, valor)
	if C_CVar and C_CVar.SetCVar then return pcall(C_CVar.SetCVar, nombre, valor) end
	if SetCVar then return pcall(SetCVar, nombre, valor) end
	return false
end

-- Pone una CVar en `valor` mientras `activo`, guardando el valor que tenía
-- quien juega para devolverlo al apagar la opción (como hace el motor con
-- el texto instantáneo). `alterno`: otro valor por si el cliente no acepta
-- el primero. Fuera de combate. -> false si la CVar no existe.
-- Dos valores de CVar iguales ("2.6" y "2.600000" lo son).
local function igual(a, b)
	if a == nil or b == nil then return a == b end
	local na, nb = tonumber(a), tonumber(b)
	if na and nb then return math.abs(na - nb) < 1e-4 end
	return tostring(a) == tostring(b)
end

function M.ForzarCVar(nombre, valor, activo, alterno)
	if M.LeerCVar(nombre) == nil then return false end
	N.FueraDeCombate(function()
		local actual = M.LeerCVar(nombre)
		if actual == nil then return end
		local d = N.Datos(ID)
		d.previos = type(d.previos) == "table" and d.previos or {}
		if activo then
			if not igual(actual, valor) and not (alterno and igual(actual, alterno)) then
				if d.previos[nombre] == nil then d.previos[nombre] = tostring(actual) end
				M.PonerCVar(nombre, valor)
				if alterno and not igual(M.LeerCVar(nombre), valor) then M.PonerCVar(nombre, alterno) end
			end
		elseif d.previos[nombre] ~= nil then
			M.PonerCVar(nombre, d.previos[nombre])
			d.previos[nombre] = nil
		end
	end)
	return true
end

function M.ExisteCVar(nombre)
	return M.LeerCVar(nombre) ~= nil
end

---------------------------------------------------------------------------
-- Aplicar los ajustes: cada parte se registra con sus claves; su función
-- corre al entrar al juego y cada vez que cambia una de ellas (o se
-- restablece la página).
---------------------------------------------------------------------------
local partes = {}

function M.AlCambiar(claves, fn)
	local set = {}
	for _, k in ipairs(claves) do set[ID .. "." .. k] = true end
	partes[#partes + 1] = { set = set, fn = fn }
	if N.Conectado and N.Conectado() then M.Seguro(fn) end
end

N.Escuchar("SETTING_CHANGED", function(path)
	if not (N.Conectado and N.Conectado()) then return end
	for i = 1, #partes do
		local p = partes[i]
		if path == "" or path == ID or p.set[path] then M.Seguro(p.fn) end
	end
end)

-- 1.8.4 (momentos, 5): las ~40 partes (chat, mapa, bolsas, barras...) ya no se arman todas en el mismo cuadro de PLAYER_LOGIN
-- (77 ms en una PC lenta, la mitad de todo lo que Alfa hace al entrar): unas 6 ms por cuadro, en el mismo orden. Con
-- BANCO_COMODIDADES_JUNTAS (el banco) o sin N.PorPedazos, de un jalón como antes.
N.AlConectar(function()
	M.conectadas = true -- (1.7.2: hasta aquí el cambio de aspecto no las toca: Estilo.lua)
	if not N.PorPedazos or rawget(_G, "BANCO_COMODIDADES_JUNTAS") then
		for i = 1, #partes do M.Seguro(partes[i].fn) end
		return
	end
	local i = 0
	N.PorPedazos(function()
		local t0 = debugprofilestop and debugprofilestop() or 0
		while i < #partes do
			i = i + 1
			M.Seguro(partes[i].fn)
			if debugprofilestop and debugprofilestop() - t0 >= 6 then return true end
		end
	end)
end)

---------------------------------------------------------------------------
-- Abrir su página: /alfa comodidades, o N.Abrir("comodidades") desde otro
-- módulo.
---------------------------------------------------------------------------
function M.AbrirAjustes() N.Abrir(ID) end

N.Comando("comodidades", function() M.AbrirAjustes() end, L["Abrir las comodidades (minimapa, cuadro de información, probador…)"])
