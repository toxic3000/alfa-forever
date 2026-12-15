-- Alfa - La Jauría: compartir con tu hermandad, con una sola pregunta (1.5.7, P4).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Antes eran cuatro interruptores repartidos en dos secciones de los ajustes,
-- apagados de fábrica, y cada uno pedía que los DOS lobos lo prendieran: la
-- semana de la manada, el botín, «¿Quién tiene…?» y los logros salían vacíos o
-- decían «Tú no contestas». Ahora es una sola pregunta:
--   «¿Compartes con tu hermandad tu clase, nivel, semana y logros?»
--   «Solo mi versión de Alfa» (lo de antes) o «Sí, con mi hermandad».
-- Un clic prende (o apaga) los cuatro con «Deshacer» (N.ConDeshacer) y cuenta
-- como una sola decisión en «Lo más usado» (ALFA_CAMBIO_MASIVO). Nunca la
-- ubicación (manada.compartir sigue con su propia pregunta), nunca los
-- oficiales del clan (Clan.lua) y nada nuevo sale: solo se prende de un clic
-- lo que ya existía. Todo va como siempre por mensajes ocultos a la hermandad.
--
-- Dónde sale la pregunta (ninguna ventana sale sola):
--   * en el paso de La Jauría del asistente (Alfa_Bienvenida/Asistente.lua);
--   * para quien ya configuró, como tarjeta arriba en la página de La Jauría,
--     hasta que conteste (N.Datos("manada").hermandadPreguntado);
--   * y en los ajustes de La Jauría, «Compartir con mi hermandad» con «Cambiar».
-- Los cuatro interruptores siguen sueltos en los ajustes para quien quiera afinar.
--
-- El censo (Censo.lua) lleva un 5.º campo con lo que comparte cada lobo (b botín,
-- s semana, l logros, t «¿Quién tiene…?»): así cada sección dice «2 de 5 lobos
-- con Alfa 1.5.7 comparten la suya» o se pliega a una línea. Un lobo con un Alfa
-- de antes no lo dice: no cuenta.
--
--   Hm.CLAVES, Hm.LETRAS
--   Hm.Estado() -> "todo" | "parte" | "nada"      Hm.Marcas() -> "bslt" (lo tuyo)
--   Hm.Compartir(si, opts) -> cuántos ajustes cambió (opts.aviso = false: sin «Deshacer»)
--   Hm.Preguntado() -> bool        Hm.Preguntar(alTerminar)   (el diálogo)
--   Hm.Comparten(letra) -> n, m    (de los lobos que lo dicen, cuántos lo comparten)
--   Hm.TextoCuantos(letra) -> «2 de 5 lobos con Alfa 1.5.7 comparten su semana» | nil
--   Hm.Plegar(letra) -> true si nadie lo comparte y tú tampoco
-- Contrato: AlfaManada.CompartirHermandad(si, opts), AlfaManada.CompartesHermandad(),
--   AlfaManada.PreguntaHermandad() -> { titulo, texto, opciones, leer, guardar } (el asistente).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L, ID = M.U, M.L, M.ID

local type, ipairs, pairs, pcall, format = type, ipairs, pairs, pcall, string.format

local Hm = {}
M.Hermandad = Hm

Hm.CLAVES = { "botinCompartir", "semanaCompartir", "logrosCompartir", "quienTiene" }
Hm.LETRAS = { botinCompartir = "b", semanaCompartir = "s", logrosCompartir = "l", quienTiene = "t" }
local CLAVE_DE = { b = "botinCompartir", s = "semanaCompartir", l = "logrosCompartir", t = "quienTiene" }
Hm.CLAVE_DE = CLAVE_DE

local function on(clave) return N.Get(ID, clave) and true or false end

function Hm.Estado()
	local n = 0
	for _, c in ipairs(Hm.CLAVES) do if on(c) then n = n + 1 end end
	if n == #Hm.CLAVES then return "todo" end
	return n == 0 and "nada" or "parte"
end

-- Las letras de lo que compartes, en un orden fijo («bslt»).
function Hm.Marcas()
	local s = ""
	for _, c in ipairs(Hm.CLAVES) do if on(c) then s = s .. Hm.LETRAS[c] end end
	return s
end

function Hm.Preguntado() return N.Datos(ID).hermandadPreguntado == true end

-- El censo sabe lo nuevo un momento después (una sola vez aunque cambie varias veces).
local function avisarCenso()
	if M.Avisar then M.Avisar() end
	local Ce = M.Censo
	-- (la misma clave que el censo: un envío pendiente del censo y este son uno solo)
	-- (1.7.9, 11: por Ce.Programar, que no deja que un envío normal pise a uno forzado)
	if Ce and Ce.Programar then Ce.Programar(5, true)
	elseif Ce and Ce.Enviar and N.Una then N.Una("manada.censo.envio", 5, function() Ce.Enviar(true) end) end -- claves: ok
end

function Hm.Compartir(si, opts)
	opts = type(opts) == "table" and opts or {}
	si = si and true or false
	local function hecho()
		N.Datos(ID).hermandadPreguntado = true
		if N.Emitir then pcall(N.Emitir, "ALFA_CAMBIO_MASIVO", true, ID .. "." .. Hm.CLAVES[1]) end
		for _, c in ipairs(Hm.CLAVES) do N.PonerAjuste(ID .. "." .. c, si) end
		if N.Emitir then pcall(N.Emitir, "ALFA_CAMBIO_MASIVO", false) end
	end
	local n = 0
	if N.ConDeshacer then
		local _, c = N.ConDeshacer({ aviso = opts.aviso, icono = "ic-manada",
			titulo = si and L["Compartes con tu hermandad"] or L["Ya no compartes con tu hermandad"],
			texto = si and L["Tu hermandad ve tu clase, tu nivel, tu semana y tus logros, y te pueden preguntar «¿Quién tiene…?». Nunca dónde estás."]
				or L["Tu hermandad solo ve tu versión de Alfa."] }, hecho)
		n = c or 0
	else
		hecho()
		n = #Hm.CLAVES
	end
	avisarCenso()
	if N.Emitir then N.Emitir("ALFA_MANADA_COMPARTE") end
	return n
end

---------------------------------------------------------------------------
-- La pregunta
---------------------------------------------------------------------------
-- (Las mismas palabras en el asistente, la tarjeta de la página y el diálogo.)
function Hm.Pregunta()
	return {
		titulo = L["¿Compartes con tu hermandad tu clase, nivel, semana y logros?"],
		texto = L["Así la manada sabe a quién regalarle algo, suma tu semana, festeja tus logros y te pregunta si llevas un objeto. Solo a tu hermandad, por mensajes ocultos; nunca dónde estás."],
		opciones = {
			-- (ya traducidas: el asistente las pinta tal cual, con `tal = true`)
			{ valor = false, icono = "ic-cerrar", titulo = L["Solo mi versión de Alfa"],
				texto = L["Tu hermandad sabe que usas Alfa y cuál versión. Nada más."] },
			{ valor = true, icono = "ic-manada", titulo = L["Sí, con mi hermandad"],
				texto = L["Tu clase y nivel, tu semana y tus logros, y contestas «¿Quién tiene…?» con cuántos llevas. Nunca dónde estás."] },
		},
		leer = function() return Hm.Estado() == "todo" end,
		guardar = function(x, opts) Hm.Compartir(x, opts) end,
	}
end

-- Lo que la fila de los ajustes dice de ti.
function Hm.TextoEstado()
	local e = Hm.Estado()
	if e == "todo" then return L["Compartes con tu hermandad tu clase y nivel, tu semana y tus logros, y contestas «¿Quién tiene…?». Nunca dónde estás."] end
	if e == "nada" then return L["Tu hermandad solo sabe tu versión de Alfa. Con un clic compartes tu clase y nivel, tu semana y tus logros (nunca dónde estás)."] end
	local partes = {}
	local QUE = { botinCompartir = L["tu clase y nivel"], semanaCompartir = L["tu semana"], logrosCompartir = L["tus logros"], quienTiene = L["«¿Quién tiene…?»"] }
	for _, c in ipairs(Hm.CLAVES) do if on(c) then partes[#partes + 1] = QUE[c] end end
	return format(L["Compartes una parte con tu hermandad: %s. Lo demás lo afinas abajo."], table.concat(partes, ", "))
end

function Hm.Preguntar(alTerminar)
	local p = Hm.Pregunta()
	local function fin(si)
		Hm.Compartir(si)
		if alTerminar then K.Llamar(alTerminar, si) end
	end
	N.FueraDeCombate("manada.hermandad", function()
		K.Dialogo({
			lobo = "atento", ancho = 480,
			titulo = p.titulo, texto = p.texto,
			aceptar = p.opciones[2].titulo, cancelar = p.opciones[1].titulo,
			alAceptar = function() fin(true) end,
			alCancelar = function() fin(false) end,
		})
	end)
	return true
end

---------------------------------------------------------------------------
-- Cuántos lobos comparten (del censo)
---------------------------------------------------------------------------
local cuenta = { version = -1 }

local function contar()
	local Ce = M.Censo
	local v = Ce and Ce.version or 0
	if cuenta.version == v and cuenta.t and U.Ahora() - cuenta.t < 60 then return cuenta end
	cuenta = { version = v, t = U.Ahora(), m = 0, b = 0, s = 0, l = 0, t2 = 0 }
	-- (lo guardado del censo tal cual, sin armar su lista ordenada: con 300 lobos
	-- Ce.Lista() tardaba 2,6 ms; los de hace más de Ce.OLVIDA ya no cuentan)
	local censo = N.Datos(ID).censo
	if type(censo) ~= "table" then return cuenta end
	local yo = UnitName and U.Clave(N.Leer(UnitName("player")) or "") or nil
	local ahora, olvida = time and time() or 0, Ce and Ce.OLVIDA or 30 * 86400
	for clave, x in pairs(censo) do
		local c = type(x) == "table" and x.comparte
		if type(c) == "string" and clave ~= yo and ahora - (tonumber(x.t) or 0) <= olvida then
			cuenta.m = cuenta.m + 1
			if c ~= "" then
				for letra in pairs(CLAVE_DE) do
					if c:find(letra, 1, true) then
						local k = letra == "t" and "t2" or letra
						cuenta[k] = cuenta[k] + 1
					end
				end
			end
		end
	end
	return cuenta
end
function Hm.Olvidar() cuenta = { version = -1 } end

-- -> n (lo comparten), m (los lobos que dicen lo que comparten: Alfa 1.5.7 o más nuevo)
function Hm.Comparten(letra)
	local c = contar()
	local k = letra == "t" and "t2" or letra
	return c[k] or 0, c.m or 0
end

local FRASE = {
	b = { "%d de %d lobo con Alfa 1.5.7 comparte su clase y nivel", "%d de %d lobos con Alfa 1.5.7 comparten su clase y nivel" },
	s = { "%d de %d lobo con Alfa 1.5.7 comparte su semana", "%d de %d lobos con Alfa 1.5.7 comparten su semana" },
	l = { "%d de %d lobo con Alfa 1.5.7 comparte sus logros", "%d de %d lobos con Alfa 1.5.7 comparten sus logros" },
	t = { "%d de %d lobo con Alfa 1.5.7 contesta «¿Quién tiene…?»", "%d de %d lobos con Alfa 1.5.7 contestan «¿Quién tiene…?»" },
}
-- «2 de 5 lobos con Alfa 1.5.7 comparten su semana» | nil (nadie lo dice todavía)
function Hm.TextoCuantos(letra)
	local f = FRASE[letra]
	if not f then return nil end
	local n, m = Hm.Comparten(letra)
	if m == 0 then return nil end
	return format(L[m == 1 and f[1] or f[2]], n, m)
end

-- Nadie de tu hermandad lo comparte y tú tampoco: la sección cabe en una línea.
function Hm.Plegar(letra)
	local c = CLAVE_DE[letra]
	if c and on(c) then return false end
	return (Hm.Comparten(letra)) == 0
end

-- Lo que la página mira para saber si se rehace.
function Hm.Firma()
	local c = contar()
	return Hm.Estado() .. (Hm.Preguntado() and "p" or "-") .. c.m .. ":" .. c.b .. c.s .. c.l .. c.t2
end

-- La acción que pliega una sección: un clic y compartes (con «Deshacer»).
function Hm.AccionCompartir()
	return { texto = L["Compartir con mi hermandad"], alClic = function() Hm.Compartir(true) end }
end

---------------------------------------------------------------------------
-- Contrato
---------------------------------------------------------------------------
AlfaManada = type(AlfaManada) == "table" and AlfaManada or {}
AlfaManada.CompartirHermandad = function(si, opts) return Hm.Compartir(si, opts) end
AlfaManada.CompartesHermandad = function() return Hm.Estado() end
AlfaManada.PreguntaHermandad = function() return Hm.Pregunta() end
AlfaManada.PreguntarHermandad = function(alTerminar) return Hm.Preguntar(alTerminar) end

if N.Escuchar then
	N.Escuchar("ALFA_MANADA_CENSO", function() Hm.Olvidar() end)
	-- Uno de los cuatro cambió en los ajustes (a mano): tu hermandad lo sabe al
	-- rato (el censo sale una sola vez aunque cambies varios seguidos).
	local SUYOS = {}
	for _, c in ipairs(Hm.CLAVES) do SUYOS[ID .. "." .. c] = true end
	N.Escuchar("SETTING_CHANGED", function(path)
		if type(path) == "string" and SUYOS[path] then avisarCenso() end
	end)
end
