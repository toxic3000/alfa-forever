-- Alfa - «Confirma en el juego» (toxic3000 / La Jauría). GPL-3.0. 1.4.0 (7)
--
-- Lo que el banco de pruebas no puede ver: unas 30 cosas de la 1.3.9 y la
-- 1.4.0 que solo se confirman en el juego de verdad (barcos, mazmorras, el
-- instalador, otros idiomas...). /alfa confirmar abre una ventana que las
-- recorre una por una: qué hacer, en pasos cortos, y cómo se ve cuando
-- funciona. Tres botones: «Funciona», «No funciona» y «Saltar» (y «Abrirlo»
-- cuando Alfa te puede llevar ahí). «Ver la lista» las enseña todas con su
-- marca, para saltar a cualquiera.
--
-- Lo que eliges se guarda en la cuenta (AlfaNucleoDB.confirmar) y va solo en
-- tu reporte al desarrollador (/alfa reportar: Alfa_Bienvenida/Reporte.lua lo
-- agrega con AlfaConfirmar.Resumen()), sin nada privado: solo qué cosas
-- funcionan y cuáles no.
--   AlfaNucleoDB.confirmar = { r = { [id] = { e = "si" | "no" | "salto", t, v } }, i = n }
--
-- 1.7.1 (P1): la ÚNICA lista de pruebas en el juego. /alfa confirmar abre
-- primero «lo de esta versión» (N.PorProbar, Alfa_Nucleo/Confirmar.lua): cinco
-- cosas como mucho, cada una con un paso, que se marcan solas cuando Alfa ya
-- vio lo que necesitaba; las que solo dice tu ojo llevan «Sí» y «No». Abajo, lo
-- que ya vio (con su dato) y lo que este personaje no puede probar. El catálogo
-- de siempre queda a un clic («Todo lo demás»). En una pelea no abre nada:
-- espera a que termine.
--
-- AlfaConfirmar (global):
--   AlfaConfirmar.Abrir(id)          la ventana (en esa cosa; sin id, lo de esta versión)
--   AlfaConfirmar.Lista() -> { { id, area, titulo, texto, estado }, ... }
--   AlfaConfirmar.Marcar(id, e) -> ok     e = "si" | "no" | "salto" | nil (borrar)
--   AlfaConfirmar.Cuenta() -> si, no, salto, total
--   AlfaConfirmar.Resumen() -> «Confirmado en el juego: …» | nil (nada respondido)
-- Comando: /alfa confirmar

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local ESP = K.ESP
local Cf = {}
M.Confirmar = Cf

local type, ipairs, pairs, pcall, tostring, rawget = type, ipairs, pairs, pcall, tostring, rawget
local format, concat, max, min = string.format, table.concat, math.max, math.min

local ANCHO, ALTO = 620, 560

local function global(nombre, fn, ...)
	local G = rawget(_G, nombre)
	if type(G) == "table" and type(G[fn]) == "function" then return pcall(G[fn], ...) end
	return false
end
local function pagina(id) return function() N.Abrir(id) end end

-- Las cosas por confirmar: { id, area, titulo, texto, abrir }. Los textos
-- son claves de L (se traducen al pintar).
local LISTA = {
	-- Misiones
	{ id = "cerrar.hoy", area = "Misiones", titulo = "«Terminar mis misiones»",
		texto = "1. Con varias misiones en tu registro, abre Misiones y toca «Terminar mis misiones».\nFunciona si: al momento sale su avance, luego el resumen, y «Empezar» pone la flecha en la primera parada.",
		abrir = function() global("AlfaRuta", "CerrarTodo", "confirmar") end },
	{ id = "cerrar.mapa", area = "Misiones", titulo = "Tu ruta en los mapas",
		texto = "1. Empieza «Terminar mis misiones».\n2. Abre el mapa del juego (M) y el mapa de Alfa.\nFunciona si: ves las paradas numeradas, unidas con puntitos." },
	{ id = "cerrar.sigue", area = "Misiones", titulo = "«¡Lista! Sigue: …»",
		texto = "1. Con la ruta de «Terminar mis misiones» en marcha, entrega una misión.\nFunciona si: sale «¡Lista! Sigue: …», la flecha pasa a la siguiente parada y, al cerrar la última, Lya festeja." },
	{ id = "cerrar.combate", area = "Misiones", titulo = "Pedirla en combate",
		texto = "1. En plena pelea, pide «Terminar mis misiones».\nFunciona si: dice que espera a que salgas de combate y sigue sola al terminar, sin errores." },
	{ id = "cerrar.ciudad", area = "Misiones", titulo = "La vuelta a la ciudad",
		texto = "1. En el resumen de «Terminar mis misiones», prende «Al final, a la ciudad: entrenar y vender».\n2. Cierra tu ruta.\nFunciona si: empieza una ruta con lo que tengas pendiente (buzón, banco, subasta, comerciante e instructores) y nada más." },
	{ id = "guia.restablecer", area = "Misiones", titulo = "Restablecer una guía",
		texto = "1. En el menú (+) del rastreador elige «Restablecer esta guía».\nFunciona si: te deja en el paso que te toca por tu nivel, tus misiones o tu oficio, y «Deshacer» lo regresa." },
	{ id = "guia.nivel", area = "Misiones", titulo = "«Saltar a mi nivel»",
		texto = "1. Sigue una guía que vaya atrás de tu nivel (por ejemplo, una zona que ya pasaste).\nFunciona si: el rastreador te ofrece «Saltar a mi nivel» y te deja en la parte que te toca." },
	{ id = "guia.recompensa", area = "Misiones", titulo = "Qué recompensa elegir",
		texto = "1. Llega a un paso de entregar una misión que te deja elegir recompensa.\nFunciona si: el rastreador dice «Elige: …» con una pieza que te sirve, la misma que marca la ventana de la misión." },
	{ id = "guia.minimapa", area = "Misiones", titulo = "Quien recibe la misión, en el minimapa",
		texto = "1. Camina hacia el PNJ de una entrega de tu guía.\nFunciona si: al acercarte, el minimapa lo marca con el signo de entrega y su nombre al pasar el ratón." },
	{ id = "diario.lleno", area = "Misiones", titulo = "Registro casi lleno",
		texto = "1. Toma misiones hasta tener 18 de 20 en tu registro.\nFunciona si: sale un aviso con «Ver cuáles» que sugiere grises o lejanas para soltar (nunca una lista para entregar)." },
	-- Oficios y recolección
	{ id = "oficio.guia", area = "Oficios", titulo = "Guía de profesión por tramos",
		texto = "1. En Misiones, toca «Elegir otra guía» > Profesiones y elige Minería o Herrería.\nFunciona si: ves la mejor zona, qué receta hacer y cuántas, y tus materiales con lo de tus otros personajes descontado.",
		abrir = function() global("AlfaRuta", "Biblioteca") end },
	{ id = "oficio.comprar", area = "Oficios", titulo = "«Comprar lo que falta»",
		texto = "1. En una guía de profesión que fabrica, llega al paso de tus materiales.\n2. Toca «Comprar lo que falta».\nFunciona si: tu lista de Comercio tiene lo que te falta, y en la subasta te dice qué buscar." },
	{ id = "recoleccion.llevame", area = "Oficios", titulo = "«Llévame» a un mineral o una hierba",
		texto = "1. Escribe /alfa recoleccion llevame plata.\nFunciona si: te manda a la zona más probable para tu nivel y tu bando, y te dice por qué." },
	{ id = "recoleccion.ruta", area = "Oficios", titulo = "La ruta por todos los puntos",
		texto = "1. Sigue una ruta de recolección y llega a un punto vacío.\nFunciona si: dice «Aquí no hay ahora; voy al siguiente» y la flecha pasa sola al que sigue." },
	{ id = "flecha.clic", area = "Oficios", titulo = "Clic en la flecha",
		texto = "1. Con la flecha a la vista, dale un clic.\nFunciona si: te lleva al siguiente lugar (otro punto de la meta o de tu ruta de recolección)." },
	-- Viaje
	{ id = "viaje.barco", area = "Viaje", titulo = "La tarjeta del barco",
		texto = "1. Ve a un muelle o a una torre de zepelín y espera el transporte.\nFunciona si: sale la tarjeta de Alfa con la cuenta de la salida, la ruta y su momento (muelle, a bordo, llegando)." },
	{ id = "viaje.zona", area = "Viaje", titulo = "El anuncio de zona",
		texto = "1. Entra a una zona nueva.\nFunciona si: el anuncio dice el rango de niveles correcto y no tapa los textos del juego." },
	{ id = "viaje.secreto", area = "Viaje", titulo = "La flecha en combate y en mazmorras",
		texto = "1. Sigue la flecha dentro de una mazmorra y durante una pelea.\nFunciona si: no sale ningún error de Alfa y la flecha sigue diciendo la distancia." },
	-- 1.4.3 (1): lo de Rutas de la 1.4.2 (y de la 1.4.3) que el banco no puede ver.
	{ id = "142.llevame", area = "Misiones", titulo = "«Alfa: llévame» en tu registro",
		texto = "1. Abre tu registro de misiones (L) y haz clic derecho en una misión a medias.\n2. Elige «Alfa: llévame».\nFunciona si: la flecha va a lo que te falta (no a lo que ya hiciste); con una lista, a quien la recibe.",
		abrir = function() global("AlfaRuta", "MisionMasCerca") end },
	{ id = "142.flecha", area = "Viaje", titulo = "El clic derecho en la flecha",
		texto = "1. Con la flecha a la vista, dale clic derecho.\nFunciona si: sale su menú (la misión más cerca, Llévame a…, el circuito, a pie o en montura) y la cámara sigue girando con el botón derecho fuera de la flecha." },
	{ id = "142.lista", area = "Misiones", titulo = "«¡Lista para entregar!»",
		texto = "1. Termina una misión que tu guía no entrega.\nFunciona si: sale el aviso con quien la recibe y «Llévame a entregarla» pone la flecha ahí." },
	{ id = "142.recarga", area = "Viaje", titulo = "El viaje sigue tras /reload",
		texto = "1. Pide «Llévame a…» un lugar lejano.\n2. Escribe /reload a medio camino.\nFunciona si: la flecha sigue al mismo lugar; al llegar se olvida." },
	{ id = "143.escolta", area = "Misiones", titulo = "Misión de escolta o con tiempo",
		texto = "1. Habla con quien da una misión de escolta o con reloj (por ejemplo, una de acompañar a alguien).\nFunciona si: antes de aceptarla sale el aviso «Misión de escolta» o «Misión con tiempo» con cuánto tienes." },
	{ id = "143.banco", area = "Misiones", titulo = "«Eso ya lo tienes guardado»",
		texto = "1. Guarda en el banco algo que pide una misión.\n2. Toma esa misión y luego abre el banco.\nFunciona si: al tomarla te dice que ya tienes N en tu banco, y en el banquero, «Saca del banco: …»." },
	{ id = "143.salir", area = "Misiones", titulo = "Antes de irte de la zona",
		texto = "1. Con una misión lista para entregar en esta zona, habla con el maestro de vuelo o usa tu piedra de hogar.\nFunciona si: sale «Antes de irte…» con «Entregarlas primero»; al moverte, la piedra se cancela sin perder su recarga." },
	{ id = "143.ciudad", area = "Viaje", titulo = "«Llévame a…» por ciudad",
		texto = "1. Escribe /alfa llevame ciudad y elige una capital.\nFunciona si: salen su banco, la subasta, el maestro de tu clase, tus maestros de oficio, el buzón y la posada; un clic y la flecha te lleva al que es.",
		abrir = function() global("AlfaRuta", "LlevamePorCiudad") end },
	{ id = "143.montura", area = "Viaje", titulo = "A pie o en montura",
		texto = "1. Montado, pide «Llévame a…» un pueblo al que se llega volando o a caballo.\n2. Cambia en el menú de la flecha «Camino: …».\nFunciona si: en montura prefiere cabalgar cuando el vuelo apenas ahorra, y el camino se rehace al cambiarlo." },
	{ id = "143.eta", area = "Viaje", titulo = "Cuánto falta para el muelle",
		texto = "1. Pide un viaje con barco o zepelín y camina (o cabalga) al muelle.\nFunciona si: la tarjeta dice la distancia y «~45 s» a tu paso, y montado el tiempo baja." },
	-- La Jauría
	{ id = "jauria.lobos", area = "La Jauría", titulo = "Lobos con Alfa",
		texto = "1. Escribe /alfa lobos.\nFunciona si: ves quién de tu hermandad usa Alfa, con su versión y quién debe actualizar." },
	{ id = "jauria.marcador", area = "La Jauría", titulo = "El marcador por bando",
		texto = "1. Abre la página La Jauría.\nFunciona si: el marcador de Horda y Alianza tiene números y no sale vacío.",
		abrir = pagina("manada") },
	{ id = "jauria.tema", area = "La Jauría", titulo = "La temática por bando",
		texto = "1. Prende la temática por bando en Ajustes > Estilo y sonido.\nFunciona si: Alfa se viste de tu bando y todos los textos se leen bien." },
	-- Reportar
	{ id = "reporte.enviar", area = "Reportar", titulo = "Reportar y «Enviar»",
		texto = "1. Escribe /alfa reportar, escribe algo y toca «Enviar».\n2. Abre el instalador de Alfa (Instalar-Alfa.exe).\nFunciona si: el instalador dice que mandó tu reporte.",
		abrir = function() global("AlfaReporte", "Abrir", "comentario") end },
	{ id = "reporte.navegador", area = "Reportar", titulo = "«Enviar ya por el navegador»",
		texto = "1. En la ventana de reportes toca «Enviar ya por el navegador».\n2. Copia el enlace y pégalo en tu navegador.\nFunciona si: el formulario abre con todo ya escrito." },
	-- Mazmorras
	{ id = "mazmorra.mapa", area = "Mazmorras", titulo = "El mapa por dentro de la mazmorra",
		texto = "1. Entra a una mazmorra y abre su página en Alfa.\nFunciona si: ves el plano por dentro, con sus pisos y tu avance por jefes.",
		abrir = pagina("mazmorras") },
	{ id = "mazmorra.antes", area = "Mazmorras", titulo = "«Antes de entrar»",
		texto = "1. Párate en la entrada de una mazmorra con tu grupo.\nFunciona si: la lista «Antes de entrar» se marca sola (grupo, reparar, comida)." },
	{ id = "mazmorra.fuera", area = "Mazmorras", titulo = "Al salir de la mazmorra",
		texto = "1. Sal de la mazmorra y camina por una zona normal.\nFunciona si: Alfa ya no dice que sigues en una mazmorra (ni el rastreador ni Inicio)." },
	{ id = "mazmorra.jefes", area = "Mazmorras", titulo = "Los avisos de jefes del juego",
		texto = "1. Pelea con un jefe de mazmorra.\nFunciona si: salen los avisos de jefes del juego. Forever podría no traerlos: si no salen, elige «No funciona»." },
	-- Hoy y avisos
	{ id = "hoy.primero", area = "Inicio y avisos", titulo = "Inicio: «¿Qué quieres hacer?»",
		texto = "1. Abre Alfa, marca «Entregar lo listo» y toca «Empezar».\nFunciona si: dice cuánto tardas y la flecha te lleva con quien recibe tus misiones listas.",
		abrir = pagina("inicio") },
	{ id = "avisos.repetidos", area = "Inicio y avisos", titulo = "Avisos que no se repiten",
		texto = "1. Haz algo que dé el mismo aviso varias veces (por ejemplo, entregar misiones seguidas).\nFunciona si: los avisos iguales se callan solos y los distintos sí salen." },
	{ id = "avisos.idiomas", area = "Inicio y avisos", titulo = "Avisos en coreano o chino",
		texto = "1. Pon Alfa en coreano o en chino y espera unos avisos.\nFunciona si: ningún aviso sale cortado ni se sale de su caja." },
	-- Bolsas, pesca, curación y combate
	{ id = "bolsas.recarga", area = "Bolsas y más", titulo = "La recarga en su casilla",
		texto = "1. Usa tu piedra de hogar y abre las bolsas.\nFunciona si: el tiempo de recarga cabe en la casilla, sin cortarse ni encimarse.",
		abrir = pagina("bolsas") },
	{ id = "bolsas.candado", area = "Bolsas y más", titulo = "El candado automático",
		texto = "1. Abre las bolsas con un pico de minero o una montura.\nFunciona si: llevan su candado y «Vender grises» no las toca." },
	{ id = "pesca.records", area = "Bolsas y más", titulo = "Tus récords de pesca",
		texto = "1. Pesca unos peces y abre la página Pesca.\nFunciona si: tus récords dicen la fecha y el lugar.",
		abrir = pagina("pesca") },
	{ id = "curacion.mapa", area = "Bolsas y más", titulo = "El mapa de clics de Curación",
		texto = "1. Abre la página Grupo y curación y elige tu especialización.\nFunciona si: el dibujo del ratón dice qué hace cada clic.",
		abrir = pagina("curacion") },
	{ id = "combate.peleas", area = "Bolsas y más", titulo = "Tus últimas peleas",
		texto = "1. Pelea un par de veces y abre la página Combate.\nFunciona si: ves tus últimas peleas con su resumen.",
		abrir = pagina("combate") },
}
Cf.LISTA = LISTA
local POR_ID = {}
for i, x in ipairs(LISTA) do POR_ID[x.id] = i end

-- 1.4.3: otro módulo agrega lo suyo (AlfaConfirmar.Agregar): { id, area,
-- titulo, texto, abrir? } con textos que son claves de L (las traduce su
-- módulo con el mismo texto). Un id repetido se ignora. -> true si entró.
function Cf.Agregar(x)
	if type(x) ~= "table" or type(x.id) ~= "string" or POR_ID[x.id] then return false end
	if type(x.titulo) ~= "string" or type(x.texto) ~= "string" then return false end
	LISTA[#LISTA + 1] = { id = x.id, area = type(x.area) == "string" and x.area or "Otros", titulo = x.titulo, texto = x.texto,
		abrir = type(x.abrir) == "function" and x.abrir or nil, traducido = x.traducido and true or nil }
	POR_ID[x.id] = #LISTA
	return true
end

-- 1.4.3: lo que registran los demás módulos (ya traducido por ellos): el
-- Núcleo (N.Confirmar / N.PuntosConfirmar) y Combate (AlfaCombate.Confirmar).
-- Se junta al pedir la lista; un id ya puesto se ignora.
function Cf.Juntar()
	if type(N.PuntosConfirmar) == "function" then
		local ok, lista = pcall(N.PuntosConfirmar)
		if ok and type(lista) == "table" then
			for _, p in ipairs(lista) do
				if type(p) == "table" then
					Cf.Agregar({ id = p.id, area = p.area or "Bolsas y más", titulo = p.titulo, texto = p.texto, abrir = p.abrir, traducido = true })
				end
			end
		end
	end
	local C = rawget(_G, "AlfaCombate")
	if type(C) == "table" and type(C.Confirmar) == "function" then
		local ok, lista = pcall(C.Confirmar)
		if ok and type(lista) == "table" then
			for _, p in ipairs(lista) do
				if type(p) == "table" then
					local texto = p.texto
					if type(p.comoProbar) == "string" and p.comoProbar ~= "" then texto = (texto and texto ~= "" and texto .. "\n" or "") .. p.comoProbar end
					Cf.Agregar({ id = p.id, area = p.area or "Bolsas y más", titulo = p.titulo, texto = texto or "", abrir = p.abrir, traducido = true })
				end
			end
		end
	end
end

local ESTADOS = { si = true, no = true, salto = true }

local function datos()
	local d = N.Datos("confirmar")
	if type(d.r) ~= "table" then d.r = {} end
	return d
end

local function version() return tostring(N.version or "dev") end

function Cf.Estado(id)
	local r = datos().r[id]
	return type(r) == "table" and ESTADOS[r.e] and r.e or nil
end

function Cf.Marcar(id, e)
	if not POR_ID[id] then return false end
	if e ~= nil and not ESTADOS[e] then return false end
	datos().r[id] = e and { e = e, t = time and time() or 0, v = version() } or nil
	return true
end

function Cf.Lista()
	Cf.Juntar()
	local out = {}
	for i, x in ipairs(LISTA) do
		local tr = x.traducido and function(s) return s end or function(s) return L[s] end
		out[i] = { id = x.id, area = L[x.area], titulo = tr(x.titulo), texto = tr(x.texto), estado = Cf.Estado(x.id) }
	end
	return out
end

function Cf.Cuenta()
	Cf.Juntar()
	local si, no, salto = 0, 0, 0
	for _, x in ipairs(LISTA) do
		local e = Cf.Estado(x.id)
		if e == "si" then si = si + 1 elseif e == "no" then no = no + 1 elseif e == "salto" then salto = salto + 1 end
	end
	return si, no, salto, #LISTA
end

-- 1.7.1 (P1): lo de esta versión, en montones: lo que toca (cinco como mucho),
-- lo que sigue después, lo que se marca solo jugando, lo ya visto y lo que este
-- personaje no puede. -> { toca, luego, solas, vistas, noPuede, minutos }
function Cf.DeVersion()
	local g = { toca = {}, luego = {}, solas = {}, vistas = {}, noPuede = {}, minutos = 0 }
	for _, p in ipairs(N.PuntosPorProbar and N.PuntosPorProbar() or {}) do
		if p.estado then g.vistas[#g.vistas + 1] = p
		elseif not p.aplica then g.noPuede[#g.noPuede + 1] = p
		elseif p.solo then g.solas[#g.solas + 1] = p
		elseif #g.toca < (N.POR_PROBAR_TOPE or 5) then
			g.toca[#g.toca + 1] = p
			g.minutos = g.minutos + (p.minutos or 2)
		else g.luego[#g.luego + 1] = p end
	end
	return g
end

-- «tranvia: sí (…); plano: no (…)» para el reporte | nil
local function resumenVersion()
	local partes = {}
	for _, p in ipairs(Cf.DeVersion().vistas) do
		partes[#partes + 1] = p.id .. ": " .. (p.estado == "si" and "sí" or "no") .. (p.detalle and " (" .. p.detalle .. ")" or "")
	end
	return #partes > 0 and "De esta versión: " .. concat(partes, "; ") or nil
end

-- Para el reporte: en español (todas las filas del formulario dicen lo
-- mismo), con los ids de lo que no funciona.
function Cf.Resumen()
	local si, no, salto, total = Cf.Cuenta()
	local deVersion = resumenVersion()
	if si + no + salto == 0 then return deVersion end
	local malos = {}
	for _, x in ipairs(LISTA) do if Cf.Estado(x.id) == "no" then malos[#malos + 1] = x.id end end
	local s = format("Confirmado en el juego (%s): %d funcionan · %d no", version(), si, no)
	if #malos > 0 then s = s .. " (" .. concat(malos, ", ") .. ")" end
	if salto > 0 then s = s .. format(" · %d saltadas", salto) end
	local sin = total - si - no - salto
	if sin > 0 then s = s .. format(" · %d sin probar", sin) end
	return deVersion and s .. ". " .. deVersion or s
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v
local ui = { vista = "version", filas = {}, bloques = {} }

local ICONO = { si = "ic-exito", no = "ic-cerrar", salto = "ic-flecha" }
local TONO = { si = "exito", no = "aviso", salto = "textoTenue" }
local NOMBRE = { si = "Funciona", no = "No funciona", salto = "Saltada" }

local function actual()
	local d = datos()
	local i = tonumber(d.i) or 1
	if i < 1 or i > #LISTA then i = 1 end
	d.i = i
	return i
end

-- La siguiente sin responder (después de i; si no hay, la primera sin responder).
local function siguienteLibre(i)
	for k = i + 1, #LISTA do if not Cf.Estado(LISTA[k].id) then return k end end
	for k = 1, i do if not Cf.Estado(LISTA[k].id) then return k end end
	return nil
end

local function texto(fs, t, x, y, ancho, lineas)
	if not t or t == "" then fs:Hide() return y end
	K.Escribir(fs, t)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	fs:Show()
	return y + K.Parrafo(fs, ancho, lineas or 8)
end

local function fila(i)
	local f = ui.filas[i]
	if f then return f end
	f = CreateFrame("Button", nil, v.Cuerpo)
	f:SetHeight(26)
	f.Icono = K.Icono(f, "ic-ruta", 12, "textoTenue")
	f.Icono:SetPoint("LEFT", f, "LEFT", 4, 0)
	f.Texto = K.Texto(f, "cuerpo", "texto")
	f.Texto:SetPoint("LEFT", f, "LEFT", 24, 0)
	f.Texto:SetPoint("RIGHT", f, "RIGHT", -4, 0)
	f.Texto:SetJustifyH("LEFT")
	f.Texto:SetWordWrap(false)
	f.velo = K.Velo(f, K.CORTE.control, 0.06)
	f.velo:Hide()
	f:SetScript("OnEnter", function(self) self.velo:Show() end)
	f:SetScript("OnLeave", function(self) self.velo:Hide() end)
	f:SetScript("OnClick", function(self)
		datos().i = self.alfaI
		ui.vista = "uno"
		Cf.Pintar()
	end)
	ui.filas[i] = f
	return f
end

-- 1.7.1 (P1): una cosa de esta versión: su número (o su marca), el título, el
-- paso, lo que Alfa ya vio y sus botones.
local function bloque(i)
	local f = ui.bloques[i]
	if f then return f end
	f = CreateFrame("Frame", nil, v.Cuerpo)
	f.Numero = K.Texto(f, "numero", "acento")
	f.Numero:SetPoint("TOPLEFT", f, "TOPLEFT", 2, 0)
	f.Icono = K.Icono(f, "ic-exito", 14, "exito")
	f.Icono:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -1)
	f.Titulo = K.Texto(f, "encabezado", "texto")
	f.Titulo:SetJustifyH("LEFT")
	f.Paso = K.Texto(f, "texto", "textoSuave")
	f.Paso:SetJustifyH("LEFT")
	f.Detalle = K.Texto(f, "nota", "textoTenue")
	f.Detalle:SetJustifyH("LEFT")
	f.Si = K.Boton(f, "", function()
		local p = f.alfaPunto
		if not p then return end
		if p.ojo then
			N.Probado(p.id, not p.estado and "si" or nil, p.detalle, true)
		elseif p.abrir then
			K.Llamar(p.abrir)
		end
		Cf.Pintar()
	end, { tipo = "secundario", tam = "chico" })
	f.No = K.Boton(f, "", function()
		local p = f.alfaPunto
		if p and p.ojo then N.Probado(p.id, "no", p.detalle, true) end
		Cf.Pintar()
	end, { tipo = "fantasma", tam = "chico" })
	f.Abrir = K.Boton(f, "", function()
		if f.alfaPunto and f.alfaPunto.abrir then K.Llamar(f.alfaPunto.abrir) end
	end, { tipo = "fantasma", tam = "chico", icono = "ic-flecha" })
	ui.bloques[i] = f
	return f
end

-- Pinta la cosa `p` en el bloque i. numero = su lugar en lo que toca (nil: una
-- ya vista o una que no se puede). -> y de abajo
local SANGRIA = 22
local function pintarBloque(i, p, x, y, ancho, numero)
	local f = bloque(i)
	f.alfaPunto = p
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	f:SetWidth(ancho)
	local toca = numero ~= nil
	f.Numero:SetShown(toca)
	f.Icono:SetShown(not toca)
	if toca then K.Escribir(f.Numero, tostring(numero))
	else
		K.SetIcono(f.Icono, ICONO[p.estado] or (p.solo and "ic-reloj") or "ic-candado")
		K.ColorTexto(f.Icono, TONO[p.estado] or "textoTenue")
	end
	local w, h = ancho - SANGRIA, 0
	local function linea(fs, t, lineas, hueco)
		if not t or t == "" then fs:Hide() return end
		K.Escribir(fs, t)
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", f, "TOPLEFT", SANGRIA, -h)
		fs:Show()
		h = h + K.Parrafo(fs, w, lineas) + (hueco or ESP.xs)
	end
	local titulo = p.titulo
	if toca and p.minutos then titulo = format(L["%s  ·  ~%d min"], titulo, p.minutos) end
	K.ColorTexto(f.Titulo, toca and "texto" or "textoSuave")
	linea(f.Titulo, titulo, 2)
	linea(f.Paso, (toca or (p.solo and not p.estado)) and p.paso or nil, 5)
	local d = p.detalle
	if not p.estado then
		if not p.aplica then d = p.porque elseif d then d = format(L["Hasta ahora: %s"], d) end
	end
	linea(f.Detalle, toca and p.ojo and p.ojo.pregunta and (d and d .. "\n" or "") .. p.ojo.pregunta or d, 4)
	-- Sus botones: del ojo, «Sí» y «No» (ya contestada, «Cambiar mi respuesta»); si no, «Llévame» o «Abrirlo».
	local ojo, abrir = p.ojo and p.aplica, toca and p.abrir
	f.Si:SetShown(ojo and true or false)
	f.No:SetShown(ojo and not p.estado or false)
	f.Abrir:SetShown(abrir and true or false)
	if ojo or abrir then
		h = h + ESP.xs
		local antes
		local function boton(b, t)
			b:SetTexto(t)
			b:ClearAllPoints()
			if antes then b:SetPoint("LEFT", antes, "RIGHT", ESP.s, 0) else b:SetPoint("TOPLEFT", f, "TOPLEFT", SANGRIA, -h) end
			antes = b
		end
		if ojo then
			boton(f.Si, p.estado and L["Cambiar mi respuesta"] or p.ojo.si or L["Sí, se ve bien"])
			if not p.estado then boton(f.No, p.ojo.no or L["No"]) end
		end
		if abrir then boton(f.Abrir, p.abrirTexto or L["Abrirlo"]) end
		h = h + K.ALTO.botonChico + ESP.xs
	end
	f:SetHeight(max(1, h))
	f:Show()
	return y + h
end

local function pintarVersion(x, y, ancho)
	local g = Cf.DeVersion()
	local hechas, total = #g.vistas, #g.vistas + #g.toca + #g.luego + #g.solas
	if #g.toca > 0 then
		y = texto(v.Linea, format(L["Por probar: %d (~%d min). Se marcan solas cuando Alfa las ve en el juego."], #g.toca, g.minutos), x, y, ancho, 2) + ESP.s
	else
		y = texto(v.Linea, total > 0 and L["¡Listo! No queda nada que probar de esta versión."] or L["Esta versión no pide probar nada."], x, y, ancho, 2) + ESP.s
	end
	v.Barra:SetShown(total > 0)
	if total > 0 then
		v.Barra:ClearAllPoints()
		v.Barra:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
		v.Barra:Acomodar(ancho)
		v.Barra:Set(hechas, total)
		y = y + 6 + ESP.l
	end
	local k, t = 0, 0
	local function seccion(titulo)
		t = t + 1
		v.Secciones[t] = v.Secciones[t] or K.Texto(v.Cuerpo, "mayus", "textoTenue")
		y = texto(v.Secciones[t], K.Mayus(titulo), x, y + ESP.s, ancho, 1) + ESP.s
	end
	for i, p in ipairs(g.toca) do
		k = k + 1
		y = pintarBloque(k, p, x, y, ancho, i) + ESP.m
	end
	if #g.luego > 0 then
		local nombres = {}
		for i, p in ipairs(g.luego) do nombres[i] = p.titulo end
		y = texto(v.Luego, format(L["Después de estas: %s"], concat(nombres, " · ")), x, y, ancho, 3) + ESP.m
	end
	for _, m in ipairs({ { g.solas, L["Se marcan jugando, sin hacer nada"] }, { g.vistas, L["Ya visto en el juego"] }, { g.noPuede, L["Este personaje no puede probarlas"] } }) do
		if #m[1] > 0 then
			seccion(m[2])
			for _, p in ipairs(m[1]) do
				k = k + 1
				y = pintarBloque(k, p, x, y, ancho) + ESP.s
			end
		end
	end
	return y
end

local function pie()
	local uno = ui.vista == "uno"
	for _, b in ipairs({ v.Si, v.No, v.Saltar, v.Antes }) do b:SetShown(uno) end
	v.VerLista:SetTexto(uno and L["Ver la lista"] or ui.vista == "version" and L["Todo lo demás"] or L["Volver"])
	if uno then
		v:SetPie({ v.Saltar, v.No, v.Si }, { v.VerLista, v.Antes })
	else
		v:SetPie({}, { v.VerLista })
	end
end

local pintando = false
local pintarYa
function Cf.Pintar()
	if not (v and v:IsShown()) or pintando then return end
	pintando = true
	local ok, e = pcall(pintarYa)
	pintando = false
	if not ok then N.Error(e) end
end

pintarYa = function()
	local m = v.margen or ESP.l
	local ancho = v:AnchoCuerpo() - 8
	local x, y = m, ESP.m
	local si, no, salto, total = Cf.Cuenta()
	for _, w in ipairs({ v.Area, v.Titulo, v.Texto, v.Ya, v.BotonAbrir, v.Reportar, v.Luego }) do w:Hide() end
	for _, l in ipairs({ ui.filas, ui.bloques, v.Secciones }) do for _, f in ipairs(l) do f:Hide() end end
	if ui.vista == "version" then
		v:SetAltoContenido(pintarVersion(x, y, ancho) + ESP.m)
		pie()
		return
	end
	v.Barra:Show()
	-- Arriba: lo que llevas.
	y = texto(v.Linea, format(L["Llevas %d de %d  ·  %d funcionan  ·  %d no"], si + no + salto, total, si, no), x, y, ancho, 2) + ESP.s
	v.Barra:ClearAllPoints()
	v.Barra:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	v.Barra:Acomodar(ancho)
	v.Barra:Set(si + no + salto, total)
	y = y + 6 + ESP.l
	if ui.vista == "uno" then
		local i = actual()
		local it = LISTA[i]
		y = texto(v.Area, K.Mayus(format(L["%d de %d  ·  %s"], i, total, L[it.area])), x, y, ancho, 1) + ESP.xs
		y = texto(v.Titulo, L[it.titulo], x, y, ancho, 3) + ESP.m
		y = texto(v.Texto, L[it.texto], x, y, ancho, 10) + ESP.m
		local e = Cf.Estado(it.id)
		if e then
			K.ColorTexto(v.Ya, TONO[e])
			y = texto(v.Ya, format(L["Ya dijiste: %s"], L[NOMBRE[e]]), x, y, ancho, 2) + ESP.m
		end
		if it.abrir then
			v.BotonAbrir:ClearAllPoints()
			v.BotonAbrir:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
			v.BotonAbrir:Show()
			v.alfaAbrir = it.abrir
		end
		if e == "no" and rawget(_G, "AlfaReporte") then
			v.Reportar:ClearAllPoints()
			if it.abrir then v.Reportar:SetPoint("LEFT", v.BotonAbrir, "RIGHT", ESP.s, 0) else v.Reportar:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y) end
			v.Reportar:Show()
		end
		if it.abrir or (e == "no" and rawget(_G, "AlfaReporte")) then y = y + K.ALTO.botonChico + ESP.m end
		v.Antes:SetActivo(i > 1)
	else
		local area
		local k = 0
		for i, it in ipairs(LISTA) do
			if it.area ~= area then
				area = it.area
				k = k + 1
				local f = fila(k)
				f.alfaI = nil
				f:EnableMouse(false)
				f.Icono:Hide()
				K.Escribir(f.Texto, K.Mayus(L[it.area]))
				K.Fuente(f.Texto, "mayus")
				K.ColorTexto(f.Texto, "textoTenue")
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x - 4, -y)
				f:SetWidth(ancho + 8)
				f:Show()
				y = y + 24
			end
			k = k + 1
			local f = fila(k)
			f.alfaI = i
			f:EnableMouse(true)
			local e = Cf.Estado(it.id)
			f.Icono:SetShown(true)
			K.SetIcono(f.Icono, ICONO[e] or "ic-ruta")
			K.ColorTexto(f.Icono, TONO[e] or "textoTenue")
			K.Fuente(f.Texto, "cuerpo")
			K.Escribir(f.Texto, L[it.titulo])
			K.ColorTexto(f.Texto, e and "textoSuave" or "texto")
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x - 4, -y)
			f:SetWidth(ancho + 8)
			f:Show()
			y = y + 26
		end
	end
	v:SetAltoContenido(y + ESP.m)
	pie()
end

local function responder(e)
	local i = actual()
	Cf.Marcar(LISTA[i].id, e)
	if N.Sonar then N.Sonar(e == "no" and "aviso" or "exito", 3) end
	-- «No funciona» se queda para ofrecer el reporte; lo demás pasa a la siguiente.
	if e ~= "no" then
		local sig = siguienteLibre(i)
		if sig then
			datos().i = sig
		else
			ui.vista = "lista"
			M.Aviso(L["¡Gracias por probar Alfa!"], L["Ya respondiste todo. Va en tu reporte (/alfa reportar)."], { icono = "ic-exito", lobo = "aullando" })
		end
	end
	Cf.Pintar()
end

local function armar()
	-- 1.8.3 (47): quien abre esta lista una vez quiere que Alfa le diga, callada, dónde ver lo que falta (N.PorVer)
	datos().abierto = true
	v = K.Ventana({ nombre = "AlfaConfirmarVentana", titulo = L["Confirma en el juego"], icono = "ic-exito",
		subtitulo = L["Lo que solo se confirma jugando: una por una"], ancho = ANCHO, alto = ALTO, desplazar = true })
	local c = v.Cuerpo
	v.Linea = K.Texto(c, "nota", "textoSuave")
	v.Linea:SetWordWrap(true)
	v.Barra = K.Progreso(c, { alto = 6, tono = "exito" })
	v.Secciones = {}
	v.Luego = K.Texto(c, "nota", "textoTenue")
	v.Luego:SetJustifyH("LEFT")
	v.Area = K.Texto(c, "mayus", "acento")
	v.Titulo = K.Texto(c, "titulo", "texto")
	v.Titulo:SetWordWrap(true)
	v.Texto = K.Texto(c, "cuerpo", "textoSuave")
	v.Texto:SetWordWrap(true)
	v.Texto:SetJustifyH("LEFT")
	v.Ya = K.Texto(c, "nota", "exito")
	v.Ya:SetWordWrap(true)
	v.BotonAbrir = K.Boton(c, L["Abrirlo"], function() if v.alfaAbrir then K.Llamar(v.alfaAbrir) end end, { tipo = "secundario", tam = "chico", icono = "ic-flecha" })
	v.Reportar = K.Boton(c, L["Reportarlo"], function() global("AlfaReporte", "Abrir", "error") end, { tipo = "fantasma", tam = "chico" })
	v.Si = K.Boton(v, L["Funciona"], function() responder("si") end, { tipo = "primario", icono = "ic-exito" })
	v.No = K.Boton(v, L["No funciona"], function() responder("no") end, { tipo = "secundario", icono = "ic-cerrar" })
	v.Saltar = K.Boton(v, L["Saltar"], function() responder("salto") end, { tipo = "fantasma" })
	v.Antes = K.Boton(v, L["‹ Anterior"], function()
		local d = datos()
		d.i = max(1, actual() - 1)
		Cf.Pintar()
	end, { tipo = "fantasma" })
	-- De esta versión, a todo lo demás; de una cosa, a la lista; de la lista, a lo de esta versión.
	v.VerLista = K.Boton(v, L["Ver la lista"], function()
		ui.vista = ui.vista == "lista" and "version" or "lista"
		if v.Desplazable and v.Desplazable.IrArriba then v.Desplazable:IrArriba() end
		Cf.Pintar()
	end, { tipo = "fantasma" })
	v.alAcomodar = function() Cf.Pintar() end
end

function Cf.Abrir(id)
	-- 1.7.1 (P1): en una pelea no se abre nada: sale al terminar.
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("confirmar.abrir", function() Cf.Abrir(id) end)
		N.Imprimir(L["Te abro la lista al terminar la pelea."])
		return nil
	end
	if not v then armar() end
	if N.RevisarPorProbar then N.RevisarPorProbar() end
	Cf.Juntar()
	if id and POR_ID[id] then datos().i = POR_ID[id] ui.vista = "uno" else ui.vista = "version" end
	if not v:IsShown() then v:Abrir() end
	if v.Desplazable and v.Desplazable.IrArriba then v.Desplazable:IrArriba() end
	Cf.Pintar()
	return v
end
function Cf.Ventana() return v, ui end
-- Algo se marcó solo con la ventana abierta: se ve al momento.
if N.Escuchar then N.Escuchar("ALFA_PROBADO", function() if v and v:IsShown() then N.Una("confirmar.pintar", 0.2, Cf.Pintar) end end) end

N.Comando("confirmar", function(resto)
	local id = type(resto) == "string" and resto:match("^%s*(%S+)") or nil
	Cf.Abrir(id)
end, L["lo que falta probar de esta versión: cinco cosas como mucho"])

AlfaConfirmar = type(AlfaConfirmar) == "table" and AlfaConfirmar or {}
AlfaConfirmar.Abrir = Cf.Abrir
AlfaConfirmar.Lista = Cf.Lista
AlfaConfirmar.Marcar = Cf.Marcar
AlfaConfirmar.Cuenta = Cf.Cuenta
AlfaConfirmar.Resumen = Cf.Resumen

-- 1.7.1 (P2): el tranvía de Forjaz (1.7.0: esperar en el andén no es ir a bordo). Lo dice la sonda de
-- motor/Alfa/Viaje/Seguir.lua, una vez por viaje, con el andén de verdad. 1.7.2 (42): y sin la flecha, cualquier viaje en
-- él: la duda es si el andén y el túnel del juego están donde Alfa cree, y eso se ve igual (cada segundo, solo ahí dentro
-- y solo mientras no se sepa).
if N.PorProbar then
	N.PorProbar({ id = "rutas.tranvia", modulo = M.ID, orden = 10, solo = true, sonda = true, titulo = L["El tranvía de Forjaz"],
		paso = L["Se marca solo al tomar el tranvía entre Forjaz y Ventormenta, con la flecha o sin ella."],
		aplica = function()
			local f = N.Leer(UnitFactionGroup and UnitFactionGroup("player"))
			return f ~= "Horde", L["El tranvía es de la Alianza."]
		end })
	N.Escuchar("ALFA_TRANVIA", function(bien, espera)
		espera = tonumber(espera) or 0
		if bien then N.Probado("rutas.tranvia", "si", format(L["Esperaste %d s en el andén y Alfa no te dio por subido hasta que salió."], espera))
		else N.Probado("rutas.tranvia", "no", L["Parado en el andén, Alfa ya te daba por subido."]) end
	end)
	local ESPERA, CORRE = 10, 18 -- s parado en el andén; yd/s: más rápido que cualquier montura
	local t
	local function enElTunel()
		local T = N.Viaje and N.Viaje.TUNEL
		local c, _, wy = N.MiPosicionMundo()
		if not T or c ~= T.mapa or not wy or not N.FaltaProbar("rutas.tranvia") then
			t = nil
			N.Quitar("confirmar.tranvia")
			return
		end
		local ahora = GetTime()
		if not t then
			local de = math.abs(wy - T.ventormenta) < math.abs(wy - T.forjaz) and T.ventormenta or T.forjaz
			t = { en = ahora, wy = wy, de = de, lejos = math.abs(wy - de) > T.anden }
		end
		local espera, pasos = ahora - t.en, math.abs(wy - (t.antes or wy)) / max(0.5, ahora - (t.antesEn or ahora))
		t.antes, t.antesEn = wy, ahora
		if t.lejos then
			-- (recién entraste, parado, y Alfa ya te ve en el túnel: el andén no está donde cree)
			if espera >= ESPERA and math.abs(wy - t.wy) <= 5 then N.Probado("rutas.tranvia", "no", L["Parado en el andén, Alfa ya te daba por subido."]) end
		elseif math.abs(wy - t.de) > T.anden then
			if espera >= ESPERA and pasos >= CORRE then
				N.Probado("rutas.tranvia", "si", format(L["Esperaste %d s en el andén y el tranvía salió de donde Alfa creía."], math.floor(espera + 0.5)))
			else t.de = wy end -- (a pie por el túnel: no dice nada)
		end
	end
	N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		if inicial or recarga or not N.FaltaProbar("rutas.tranvia") then return end
		N.Una("confirmar.tunel", 2, function()
			local T = N.Viaje and N.Viaje.TUNEL
			if T and N.MiPosicionMundo() == T.mapa then N.Cada("confirmar.tranvia", 1, enElTunel) end
		end)
	end)

	-- Lo del equipo del ruido (U2 y U3): el cuadro de dos líneas. 1.7.2 (42): ya no lo dice el ojo: era contar líneas, y
	-- Alfa las cuenta mejor. Mientras no se sepa, por cada cuadro donde puso algo (motor/Alfa/Base/Ganchos.lua) mira, un
	-- cuadro de imagen después, lo que quedó a la vista: cuántas suyas hay (más de dos sin Mayús, o repetidas porque el
	-- juego lo armó dos veces, está mal) y, con Mayús, si están todas. Nunca en combate ni con textos secretos.
	local CUADROS, DE_CADA = 20, 4
	local function mirados()
		local d = N.Datos("confirmar")
		if type(d.cuadro) ~= "table" then d.cuadro = { n = 0, objeto = 0, unidad = 0, mayus = 0, mal = 0 } end
		return d.cuadro
	end
	local function renglon(globo, i)
		local nombre = globo.GetName and globo:GetName()
		local fs = nombre and rawget(_G, nombre .. "TextLeft" .. i)
		local s = fs and fs.GetText and N.Leer(fs:GetText())
		return type(s) == "string" and s:find("%S") and s or nil
	end
	N.PorProbar({ id = "ruido.cuadro", modulo = M.ID, orden = 5, solo = true, titulo = L["El cuadro de un objeto y de una criatura"],
		paso = L["Se marca solo al pasar el ratón por objetos y criaturas, y una vez con Mayús."],
		hecho = function()
			local c = N.Datos("confirmar").cuadro
			if type(c) ~= "table" or (c.n or 0) == 0 then return nil end
			if c.mal >= 2 then return "no", format(L["En %d de %d cuadros no salieron las líneas de Alfa que tocan."], c.mal, c.n) end
			if c.n >= CUADROS and c.objeto >= DE_CADA and c.unidad >= DE_CADA and c.mayus > 0 then
				return "si", format(L["En %d cuadros, dos líneas de Alfa como mucho; con Mayús, todas."], c.n)
			end
			return nil, format(L["%d de %d cuadros"], min(c.n, CUADROS), CUADROS) .. (c.mayus == 0 and " " .. L["(falta uno con Mayús)"] or "")
		end })
	local B = rawget(_G, "AlfaBase")
	local mirando = false
	local function alPintar(tipo, globo, antes, despues, habia, fijas, todas)
		if mirando or (InCombatLockdown and InCombatLockdown()) or tipo ~= "objeto" and tipo ~= "unidad" then return end
		if not N.FaltaProbar("ruido.cuadro") then B.AlPintarGlobo, N.Datos("confirmar").cuadro = nil, nil return end
		local puso, suyas, primera = despues - antes, {}, nil
		for i = antes + 1, despues do
			local s = renglon(globo, i)
			if s then suyas[s], primera = true, primera or { i, s } end
		end
		if not primera then return end
		mirando = true
		N.Despues(0, function()
			mirando = false
			-- (otro cuadro, o el juego lo rehízo mientras: no dice nada)
			if not globo:IsShown() or renglon(globo, primera[1]) ~= primera[2] then return end
			local vistas = 0
			for i = 1, M.num(N.Leer(globo:NumLines()), 0) do
				local s = renglon(globo, i)
				if s and suyas[s] then vistas = vistas + 1 end
			end
			local c = mirados()
			c.n, c[tipo] = c.n + 1, c[tipo] + 1
			if todas and IsShiftKeyDown() then c.mayus = c.mayus + 1 end
			if vistas > puso or (todas and puso < habia) or (not todas and puso - fijas > (B.TOPE_GLOBO or 2)) then c.mal = c.mal + 1 end
			if c.mal >= 2 or c.n >= CUADROS then N.UnaSiNo("confirmar.cuadro", 2, N.RevisarPorProbar, { fueraDeCombate = true }) end
		end)
	end
	function Cf.MirarCuadros() if B and N.FaltaProbar("ruido.cuadro") then B.AlPintarGlobo = alPintar end end
	Cf.MirarCuadros()
	-- La vuelta de oro, la que hagas cuando quieras.
	N.PorProbar({ id = "ruido.vueltaOro", modulo = M.ID, orden = 45, solo = true, titulo = L["La vuelta de oro contra lo que calculó Alfa"],
		paso = L["Se marca cuando terminas una vuelta de oro y vendes lo que juntaste."],
		hecho = function()
			local Vo = type(AlfaRuta) == "table" and AlfaRuta.VueltaOro
			-- 1.7.2 (43): las tres más nuevas, y un «no» pide dos: de la primera Alfa aprende, y la que sigue dice si ya acierta.
			local r = type(Vo) == "table" and Vo.Resumen and Vo.Resumen(3) or nil
			if type(r) ~= "table" or (tonumber(r.n) or 0) < 1 then return nil end
			local razon = tonumber(r.razon) or 0
			local bien = math.abs(razon - 1) <= 0.3
			return bien and "si" or r.n >= 2 and "no" or "falta",
				format(r.n == 1 and L["Ganaste el %d %% de lo calculado en %d vuelta."] or L["Ganaste el %d %% de lo calculado en %d vueltas."], math.floor(razon * 100 + 0.5), r.n)
		end })
end

-- Lya sabe de esto (Pregúntale a Lya).
N.Evento("PLAYER_LOGIN", function()
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Ensenar) == "function") then return end
	pcall(Lya.Ensenar, { id = "alfa.confirmar", icono = "ic-exito", modulo = M.ID,
		pregunta = L["¿Cómo ayudo a probar Alfa?"],
		respuesta = L["Escribe /alfa confirmar: te enseño lo que falta probar de esta versión, cinco cosas como mucho. Casi todas se marcan solas mientras juegas, y va en tu reporte."] })
end)
AlfaConfirmar.Agregar = Cf.Agregar -- 1.4.3
