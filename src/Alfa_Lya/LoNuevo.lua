-- Alfa - Lya: lo nuevo para ti (1.4.3, 21). toxic3000 / La Jauría. GPL-3.0.
--
--   De lo nuevo de una versión, lo que de verdad te sirve a ti: según tu
--   clase, tu papel (sanador o no), tus oficios y tu nivel, y nunca algo de un
--   módulo que no tienes. No es la lista completa (esa la da la bienvenida).
--   Cada punto puede llevar sus etiquetas:
--     clases = { "PRIEST", ... }   oficios = { 182, 186, ... } (línea de habilidad)
--     sanador = true               nivelMin / nivelMax        modulo = "pesca"
--     peso (más alto: más arriba)  ver = fn (su botón «Ver»)
--   Un punto con clase u oficio tuyo sube arriba; uno con etiquetas que no son
--   tuyas no sale. Sin etiquetas, sale para todos.
--   La bienvenida (Alfa_Bienvenida, del Núcleo) puede pasar los suyos:
--     AlfaLya.LoNuevoParaTi(puntos [, n]) -> los n más tuyos (de fábrica, 4)
--   Sin puntos, los de esta versión que conoce Lya (Lo de Lya y de Hoy).
--   Hoy los enseña en «Para ti ahora» los primeros 7 días de una versión
--   nueva (Inicio/ParaTi.lua), hasta que le das «Entendido».
--
--   Ln.Para(puntos, n) -> { punto, ... }   Ln.Perfil() -> { clase, nivel, oficios = { [linea] = rango }, sanador }
--   Ln.PUNTOS (los de Lya y Hoy; cada uno con su version)
--
--   1.4.5 (24): con TODO lo de la versión, no solo lo de Lya. Cada módulo
--   (la Bienvenida con sus notas y los ajustes nuevos del Núcleo) le pasa sus
--   puntos con etiquetas, ya traducidos:
--     AlfaLya.LoNuevoAgregar(id, fn)   fn(version) -> { punto, ... } (se pide
--                                      cada vez: lo que cambie, sale al día)
--     Ln.Todos(version) -> los puntos de esa versión: los de Lya + los de cada fuente,
--                          sin repetir el mismo texto.
--   Ln.Para(nil, n) usa Ln.Todos(versión de ahora); un punto de otra versión ya no sale.

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L

local type, tonumber, ipairs, pairs, pcall, rawget, sort = type, tonumber, ipairs, pairs, pcall, rawget, table.sort

local Ln = {}
M.LoNuevo = Ln

local SANADORES = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true }
local RECOLECCION = { 182, 186, 393, 356 } -- herboristería, minería, desuello, pesca

local function leer(v) if issecretvalue and issecretvalue(v) then return nil end return v end

local function rango(linea)
	local C = N.Cliente
	if C and type(C.RangoOficio) == "function" then
		local ok, r = pcall(C.RangoOficio, linea)
		if ok and type(leer(r)) == "number" then return r end
	end
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, linea)
		if ok and type(info) == "table" then return tonumber(leer(info.rank)) end
	end
	return nil
end

function Ln.Perfil()
	local clase = nil
	if UnitClass then clase = select(2, UnitClass("player")) end
	clase = leer(clase)
	local nivel = tonumber(leer(UnitLevel and UnitLevel("player")))
	local oficios = {}
	for _, l in ipairs({ 164, 165, 171, 182, 186, 197, 202, 333, 393, 185, 129, 356 }) do
		local r = rango(l)
		if r and r > 0 then oficios[l] = r end
	end
	return { clase = type(clase) == "string" and clase or nil, nivel = nivel or 1, oficios = oficios, sanador = SANADORES[clase] == true }
end

local function abrir(fn) return function() if N.FueraDeCombate then N.FueraDeCombate("lya.lonuevo", fn) else fn() end end end
local function hoy() N.Abrir("inicio") end

-- Lo de esta versión que Lya conoce (lo suyo y lo de Hoy).
Ln.PUNTOS = {
	{ icono = "ic-exito", texto = "Tus logros de Alfa: lo que vas juntando con Lya, con su página (/alfa logros).", peso = 3,
		ver = abrir(function() if M.Logros then M.Logros.Abrir() end end) },
	{ icono = "ic-hoy", texto = "«Tu plan de 30 minutos» en Hoy: lo que más te conviene hacer ahora, a un clic.", nivelMax = 59, peso = 5, ver = abrir(hoy) },
	{ icono = "ic-huella", texto = "Tu montura en Hoy: cuánto te falta de nivel y de oro, y cuánto cuesta.", nivelMin = 25, peso = 6, montura = true, ver = abrir(hoy) },
	{ icono = "ic-oro", texto = "Tu oro por hora de la sesión, en Hoy en números.", peso = 2, ver = abrir(hoy) },
	{ icono = "ic-oro", texto = "Tu oro por hora también cuenta lo que juntas recolectando y pescando.", oficios = RECOLECCION, peso = 4, ver = abrir(hoy) },
	{ icono = "ic-reloj", texto = "Lya te avisa de tu descanso y te lleva a la posada más cercana.", nivelMax = 59, peso = 3 },
	{ icono = "ic-ajustes", texto = "Al llegar a 10, 20, 40 y 60, Lya te prepara Alfa para lo que viene, con un clic.", nivelMax = 59, peso = 4 },
	{ icono = "ic-mazmorra", texto = "En las mazmorras, Lya te da un consejo para el siguiente jefe, nunca en combate.", nivelMin = 13, peso = 4 },
	{ icono = "ic-curacion", texto = "Sanando en mazmorras, Lya te cuenta qué cuidar de cada jefe.", sanador = true, nivelMin = 13, peso = 5 },
	{ icono = "ic-lobo", texto = "Lya tiene días: se le nota contenta, cansada o preocupada.", peso = 1 },
	{ icono = "ic-lista", texto = "Lya ya no te repite un dato en la misma semana, y ahora eliges cuánto habla con tres niveles claros.", peso = 2,
		ver = abrir(function() N.Abrir("lya") end) },
	{ icono = "ic-comunidad", texto = "Copia tu historia para presumirla en Discord, sin tu nombre ni tu reino.", peso = 1,
		ver = abrir(function() N.Abrir("lya") end) },
	-- 1.4.5 (área ux): lo de la ventana y los menús.
	{ version = "1.4.5", icono = "ic-buscar", texto = "En la ventana de Alfa, Esc borra lo que buscabas; otro Esc sale del buscador.", peso = 2 },
	{ version = "1.4.5", icono = "ic-lista", texto = "Los menús de Alfa se manejan con las flechas y Enter (fuera de combate; tus teclas del juego siguen igual).", peso = 2 },
	{ version = "1.4.5", icono = "ic-oficios", modulo = "manada", texto = "Mayús+clic en un objeto lo pega en «Encargos de oficio» de La Jauría, como en el chat.", peso = 4,
		ver = abrir(function() N.Abrir("manada") end) },
	{ version = "1.4.5", icono = "ic-ruta", modulo = "rutas", nivelMin = 10, texto = "Al pasar el ratón por una misión gris de tu registro, Alfa te dice que puedes soltarla.", peso = 3 },
	-- 1.4.6: datos propios (fase 2 sin Polestar).
	{ version = "1.4.6", icono = "ic-lista", texto = "Alfa empezó a armar sus propios datos de misiones, PNJ y objetos, sin depender de otro addon.", peso = 2 },
	{ version = "1.4.6", icono = "ic-ruta", texto = "Escribe /alfa mapas y Alfa mide los mapas del juego para poner cada cosa en su lugar.", peso = 1 },
	-- 1.4.7 (U40): lo grande de la 1.4.6, cada uno con su «Ver».
	{ version = "1.4.6", icono = "ic-nivel", texto = "Cada nivel es una fiesta: sale «¡Nivel N!» con lo que ganaste y lo nuevo en tu instructor.", nivelMax = 59, peso = 5,
		ver = abrir(function() N.CorrerComando("nivel") end) },
	{ version = "1.4.6", icono = "ic-mazmorra", modulo = "mazmorras", texto = "Al terminar una mazmorra con tu grupo, el podio de la manada: cada lobo con su premio, en 3D.", nivelMin = 13, peso = 4,
		ver = abrir(function() N.CorrerComando("podio") end) },
	{ version = "1.4.6", icono = "ic-mazmorra", modulo = "mazmorras", texto = "En Mazmorras, un clic en un jefe te enseña lo que suelta y al jefe en 3D.", nivelMin = 13, peso = 3,
		ver = abrir(function() N.Abrir("mazmorras") end) },
	-- 1.4.7: la base propia, lo que Alfa aprende de Forever y lo de esta versión.
	{ version = "1.4.7", icono = "ic-lobo", texto = "Alfa ya camina sobre su propia base: entra más rápido y se tropieza menos.", peso = 4 },
	{ version = "1.4.7", icono = "ic-lista", texto = "Alfa aprende las misiones, los PNJ y los lugares propios de Forever mientras juegas, y los comparte con tu hermandad.", peso = 5 },
	{ version = "1.4.7", icono = "ic-recoleccion", texto = "Las minas, hierbas y tesoros del mapa ahora salen de los puntos propios de Alfa.", oficios = RECOLECCION, peso = 4 },
	{ version = "1.4.7", icono = "ic-lobo", texto = "Lo que te dije ya no se pierde al recargar: pregúntame «¿Qué me dijiste hace rato?».", peso = 2,
		ver = abrir(function() if M.Guia and M.Guia.Abrir then M.Guia.Abrir(nil, nil, true) end end) },
	{ version = "1.4.7", icono = "ic-mando", texto = "En tus atajos de Alfa, «Con el ratón» te cuenta los gestos escondidos, como Mayús + arrastrar.", peso = 2,
		ver = abrir(function() local B = rawget(_G, "AlfaBienvenida") if B and B.Teclas then B.Teclas() end end) },
	{ version = "1.4.7", icono = "ic-hoy", modulo = "inicio", texto = "Tu experiencia por hora en Hoy ya no cuenta el rato ausente, en la subasta o volando.", nivelMax = 59, peso = 3,
		ver = abrir(hoy) },
	-- 1.4.8
	{ version = "1.4.8", icono = "ic-ajustes", texto = "La ventana de Alfa y sus ajustes ya son del todo de Alfa: abren más rápido y se ven parejos.", peso = 5,
		ver = abrir(hoy) },
	{ version = "1.4.8", icono = "ic-bolsas", texto = "Al mirar un objeto, Alfa compara sus cifras con lo que llevas puesto y te dice si te conviene.", nivelMax = 59, peso = 4 },
	{ version = "1.4.8", icono = "ic-comodidades", modulo = "comodidades", texto = "Vender lo gris, reparar y contestar invitaciones y duelos lo hace Alfa con su propio código y tus mismos ajustes.", peso = 3,
		ver = abrir(function() N.Abrir("comodidades") end) },
	{ version = "1.4.8", icono = "ic-misiones", modulo = "comodidades", texto = "Con las bolsas llenas, Alfa ya no toma sola una misión que te da un objeto, y te dice cuánto tiempo tienes en las que llevan reloj.", nivelMax = 59, peso = 3 },
	{ version = "1.4.8", icono = "ic-curacion", modulo = "curacion", texto = "Si un clic de Curación se queda sin hechizo, Alfa te avisa con «Elegir otro».", peso = 2 },
	{ version = "1.4.8", icono = "ic-lobo", texto = "Pregúntale a Lya por lo nuevo: tu plan para conseguir oro, el mapa por dentro, el podio, las dos pantallas y más.", peso = 2,
		ver = abrir(function() local Ly = rawget(_G, "AlfaLya") if type(Ly) == "table" and Ly.Guia then Ly.Guia() end end) },
	-- 1.4.9: los caminos propios de Alfa y lo que la manada aprende al viajar.
	{ version = "1.4.9", icono = "ic-flecha", texto = "La flecha arma tu camino ella sola: vuelos, barcos, zepelines, portales y tu piedra de hogar, y elige el que llega antes.", peso = 6 },
	{ version = "1.4.9", icono = "ic-manada", modulo = "manada", texto = "Lo que tardan tus vuelos y la hora en que zarpan los barcos lo aprendo al viajar y se lo paso a tu hermandad: cuando dos lobos dicen lo mismo, toda la manada llega antes.", peso = 5,
		ver = abrir(function() N.Abrir("manada") end) },
	{ version = "1.4.9", icono = "ic-huella", modulo = "manada", texto = "Después de recargar, la manada sigue en tu mapa (tenue hasta que cada lobo vuelve a dar su rastro), y La Jauría te enseña primero lo esencial.", peso = 3,
		ver = abrir(function() N.Abrir("manada") end) },
	{ version = "1.4.9", icono = "ic-ajustes", texto = "¿Cuánto ruido quieres? Elige Tranquilo, Normal o Todo en Estilo y sonido, y deshazlo si no te gusta. Y la intro del lobo ahora te recibe una vez al día.", peso = 3,
		ver = abrir(function() N.Abrir("bienvenida") end) },
	{ version = "1.4.9", icono = "ic-comercio", modulo = "comercio", texto = "«Siempre a la mano» te dice qué comerciante cercano vende lo que te falta, y después de vender los grises puedes ver lo que vendiste y recomprarlo.", peso = 3,
		ver = abrir(function() N.Abrir("comercio") end) },
	{ version = "1.4.9", icono = "ic-nivel", modulo = "inicio", texto = "Si subes dos niveles de golpe, te digo todo lo nuevo de tu instructor; y en Hoy, cuántas misiones te quedan aquí que todavía dan experiencia.", nivelMax = 59, peso = 2,
		ver = abrir(hoy) },
	-- 1.5.0: Alfa sola, y Lya a tu ritmo.
	{ version = "1.5.0", icono = "ic-lobo", texto = "Alfa ya camina sola: sus guías, su mapa, su flecha y sus ventanas son de Alfa, sin depender de otro addon.", peso = 6 },
	{ version = "1.5.0", icono = "ic-lobo", texto = "Tú eliges cuánto te platico: «Acompáñame», «Lo importante» o «Cuando la llame». De fábrica te digo solo lo importante.", peso = 5,
		ver = abrir(function() N.Abrir("lya") end) },
	-- 1.5.1: el mapa, la flecha y tus misiones, más finos.
	{ version = "1.5.1", icono = "ic-ruta", texto = "La flecha te sigue aunque la escondas, ya no se regresa sola cuando pides el siguiente lugar y busca su camino sin tropezarse.", peso = 6 },
	{ version = "1.5.1", icono = "ic-flecha", texto = "El mapa trae los servicios de tu zona, los pasos que siguen con su número y el botón «Seguirme» para ir tras de ti.", peso = 5 },
	{ version = "1.5.1", icono = "ic-misiones", texto = "Si una misión falla te aviso y te llevo a tomarla otra vez; y en el rastreador ya marcas una meta con un clic.", peso = 4 },
	{ version = "1.5.1", icono = "ic-oficios", modulo = "comercio", texto = "En la ventana de tu oficio, «Siguiente de mi guía» te señala la receta que te toca.", peso = 3 },
	-- 1.5.2: caminos completos.
	{ version = "1.5.2", icono = "ic-recoleccion", modulo = "recoleccion", texto = "Nuevo: «Subir Desuello». Te digo en qué zona hay más bestias que todavía te dan puntos y te llevo a donde hay más juntas.", peso = 6 },
	{ version = "1.5.2", icono = "ic-ruta", texto = "Si a un lugar no se llega a pie desde donde estás, la flecha lo sabe al instante y te lleva por otro lado.", peso = 5 },
	{ version = "1.5.2", icono = "ic-flecha", texto = "La Isla Zephras ya tiene su mapa a pie: la flecha rodea cerros y agua también ahí.", peso = 4 },
	-- 1.5.3: la caza completa.
	{ version = "1.5.3", icono = "ic-recoleccion", modulo = "recoleccion", texto = "«Subir Desuello» ahora hace una vuelta de caza: al desollar unas cuantas en un lugar, te llevo al siguiente.", peso = 6 },
	{ version = "1.5.3", icono = "ic-lobo", modulo = "recoleccion", texto = "Aprendo en el juego qué bestias propias de Forever se desuellan y las sumo a tu caza.", peso = 5 },
	{ version = "1.5.3", icono = "ic-ruta", texto = "«Llévame» ya llega a la Isla Zephras: te llevo a la nave de Mulgore o a la del Bosque de Argénteos.", peso = 4 },
	-- 1.5.4: la manada viaja.
	{ version = "1.5.4", icono = "ic-ruta", texto = "«Llévame» ya usa los barcos nuevos de Forever: Ventormenta a Auberdine, Tanaris al puerto nuevo y Menethil > Costasur > Auberdine.", peso = 6 },
	{ version = "1.5.4", icono = "ic-recoleccion", modulo = "recoleccion", texto = "Tu vuelta de caza ya sale en el mapa, con cada coto numerado; un clic en uno y te llevo ahí.", peso = 5 },
	-- 1.5.5: la manada precisa.
	{ version = "1.5.5", icono = "ic-ruta", texto = "La flecha, el mapa y el rastreador dicen la misma distancia y te llevan a lo más cercano de verdad: al salir de una ciudad ya no rodea.", peso = 7 },
	{ version = "1.5.5", icono = "ic-oficios", modulo = "comercio", texto = "Nueva guía «Pesca 1-300»: dónde pescar con tu habilidad, la caña, los cebos y cómo subir de rango.", peso = 6 },
	{ version = "1.5.5", icono = "ic-lista", texto = "Las guías de oficio piden los materiales receta por receta, saben dónde se consigue cada cosa y ya no dan por aprendido un rango que no tienes.", peso = 5 },
	-- 1.5.6: se nota al entrar.
	{ version = "1.5.6", icono = "ic-exito", texto = "Sin congelones de primera vez: la primera misión, el primer comerciante y la Enciclopedia ya no traban el juego.", peso = 7 },
	{ version = "1.5.6", icono = "ic-ruta", modulo = "rutas", texto = "Tu guía de nivel ya no te manda a lo imposible y te dice dónde cazar; si la abres a medio camino, «Ponerte al día» la acomoda.", peso = 6 },
	{ version = "1.5.6", icono = "ic-mazmorra", modulo = "mazmorras", texto = "Las mazmorras de Forever ya no salen vacías: aprendo sus jefes y su botín mientras las juegas.", peso = 5 },
	-- 1.5.6: se nota al entrar (lo del equipo «ruido»; el coordinador suma lo demás).
	{ version = "1.5.6", icono = "ic-huella", modulo = "lya", texto = "Ahora te hablo menos y mejor: ya no te repito el objetivo de cada misión, mi aullido respeta tus sonidos y cada rincón te lo anuncio una vez cada media hora.", peso = 6 },
	-- 1.5.7: mazmorras a fondo.
	{ version = "1.5.7", icono = "ic-mazmorra", modulo = "mazmorras", texto = "Ahora te dibujo el plano de cada mazmorra, con sus jefes numerados y el camino, y llevo la cuenta de tu vuelta: jefes, tiempo y récord.", peso = 7 },
	{ version = "1.5.7", icono = "ic-ruta", modulo = "rutas", texto = "Tu guía de nivel ya va por caminos de verdad: toma barcos, zepelines y el tranvía, y el tiempo que te digo ya cuadra.", peso = 6 },
	{ version = "1.5.7", icono = "ic-manada", modulo = "manada", texto = "Te cuento las historias de Forever, la fiesta de hoy y la meta de la manada de esta semana.", peso = 5 },
	-- 1.5.8: la navegación, de raíz.
	{ version = "1.5.8", icono = "ic-flecha", texto = "Ahora mi flecha encuentra el camino en un par de segundos y no lo suelta aunque te muevas; si te sales, te regreso hacia adelante.", peso = 7 },
	{ version = "1.5.8", icono = "ic-mapa", modulo = "mundo", texto = "La línea del mapa ya dice lo mismo que mi flecha, y en las ciudades te llevo por las calles al piso correcto.", peso = 6 },
	{ version = "1.5.8", icono = "ic-ruta", modulo = "rutas", texto = "Ya anoto tus vuelos de verdad y conozco los vuelos nuevos de Forever: tu viaje cuenta lo que de verdad caminas.", peso = 5 },
	-- 1.5.9: menos es más.
	{ version = "1.5.9", icono = "ic-hoy", modulo = "inicio", texto = "En Inicio me dices qué quieres hacer, una cosa o varias, y te armo una sola ruta desde donde estás.", peso = 7 },
	{ version = "1.5.9", icono = "ic-lobo", texto = "Vuelvo a recibirte aullando cada vez que entras, y ahora te hablo menos: lo que no urge te espera.", peso = 6 },
	{ version = "1.5.9", icono = "ic-alerta", modulo = "rutas", texto = "Si el lugar al que vas no es de tu nivel, te lo digo antes de que salgas corriendo.", peso = 5 },
	-- 1.7.0: oro, botín y manada (y la ruta más corta).
	{ version = "1.7.0", icono = "ic-ruta", modulo = "rutas", texto = "Ahora te ordeno las misiones para que tardes lo menos posible: tomar, hacer y entregar, mezclado. Y si algo queda lejos, te digo cuánto suma.", peso = 8 },
	{ version = "1.7.0", icono = "ic-guia", modulo = "rutas", texto = "Tu recuadro quedó más sencillo: lo que haces ahora, cómo llegar y qué sigue, con sus botones adentro. Si algo no cuadra, dale a «Leer mi avance».", peso = 7 },
	{ version = "1.7.0", icono = "ic-oro", modulo = "comercio", texto = "¿Dónde hago oro? En Mis oficios te digo qué vender, qué comprar y a dónde ir, con los precios de tu reino.", peso = 6,
		ver = abrir(function() N.Abrir("oficios") end) },
	{ version = "1.7.0", icono = "ic-enciclopedia", modulo = "enciclopedia", texto = "Elige una criatura y escribe /alfa botin: te digo todo lo que suelta, con su porcentaje.", peso = 5 },
	-- 1.7.9: sin tirones (y 80 mejoras).
	{ version = "1.7.9", icono = "ic-mazmorra", modulo = "mazmorras", texto = "Si vas solo a una mazmorra, te doy consejos para uno, y si un jefe te gana, te digo su nivel y el tuyo para que vuelvas a tiempo.", peso = 7 },
	{ version = "1.7.9", icono = "ic-flecha", modulo = "rutas", texto = "Aunque cierres el recuadro, te sigo contando en la flecha lo que te falta, y en el mapa marco dónde caíste hoy.", peso = 6 },
	-- 1.8.0: tus tiradas y Lya nueva.
	{ version = "1.8.0", icono = "ic-mazmorra", modulo = "mazmorras", texto = "En grupo, junto a cada tirada te digo quién pidió dado, moneda o pasó, y con qué número. Lo guardo en Mazmorras > Tiradas.", peso = 8 },
	{ version = "1.8.0", icono = "ic-lobo", texto = "¿Me ves distinta? Me dibujaron de nuevo, y ahora mi globo te dice que la que habla soy yo.", peso = 7 },
	-- 1.8.1: encontrar qué hacer.
	{ version = "1.8.1", icono = "ic-misiones", modulo = "rutas", texto = "¿No sabes qué hacer? En Misiones > Para ti te junto lo que más te conviene, con su zona y su premio. Dale a «Ir» y te llevo.", peso = 8,
		ver = abrir(function() N.Abrir("parati") end) },
	{ version = "1.8.1", icono = "ic-lobo", texto = "Cuando te quedas quieto un rato, a veces bostezo; y de vez en cuando me rasco detrás de la oreja.", peso = 6 },
	-- 1.8.2: lo nuevo para ti.
	{ version = "1.8.2", icono = "ic-reloj", texto = "«Su hora» te dice qué actividad te rinde más experiencia y oro por hora. Y te aviso de las zonas peligrosas antes de entrar.", peso = 7 },
	-- 1.8.3: lo nuevo para ti.
	{ version = "1.8.3", icono = "ic-lobo", texto = "Al entrar te cuento un dato de tu hora, una vez al día; y en Talentos te dejo macros listas para tu clase.", peso = 7 },
	-- 1.8.4: lo nuevo para ti.
	{ version = "1.8.4", icono = "ic-reloj", texto = "Ahora entro sin tirones y las bolsas se sienten más ligeras; si algo se traba, dímelo con «/alfa rendimiento».", peso = 7 },
	-- 1.8.5: lo nuevo para ti.
	{ version = "1.8.5", icono = "ic-lobo", texto = "Ahora, si caes dos veces en el mismo paso te lo cuento en el recuadro; yo te ayudo a buscar compañía o a saltarlo.", peso = 7 },
	-- 1.8.6: lo nuevo para ti.
	{ version = "1.8.6", icono = "ic-flecha", texto = "Si la flecha rodea un tramo, en el mapa te enseño por qué; y si te atoras otra vez en el mismo lugar, te cuento qué hacer.", peso = 7 },
	-- 1.8.8: lo nuevo para ti.
	{ version = "1.8.8", icono = "ic-mazmorra", texto = "Te digo qué papel le falta a tu grupo y te doy el consejo de cada jefe en el plano de la mazmorra.", peso = 7 },
	-- 1.8.9: lo nuevo para ti.
	{ version = "1.8.9", icono = "ic-lobo", texto = "Ahora hablo menos cuando vas en grupo, y si me paso te pregunto una vez: «¿Te hablo mucho?».", peso = 7 },
	-- 1.9.0: lo nuevo para ti.
	{ version = "1.9.0", icono = "ic-lobo", texto = "Si te pierdes varias versiones, te cuento solo lo más importante de una vez, y tus bolsas abren sin dar tirón.", peso = 7 },
	-- 1.8.7: lo nuevo para ti.
	{ version = "1.8.7", icono = "ic-oro", texto = "Ahora te digo cuánto vale lo que sacas pescando y lo que traen tus cartas, y qué soltar primero cuando se llenan las bolsas.", peso = 7 },
	-- 1.9.1: caer menos, llegar antes y menos ruido.
	{ version = "1.9.1", icono = "ic-alerta", modulo = "rutas", texto = "Si una zona se puso peligrosa, «Llévame por otro lado» hace que la flecha la rodee, y ya evita los lugares donde caíste dos veces.", peso = 6 },
	{ version = "1.9.1", icono = "ic-misiones", modulo = "rutas", texto = "La misión que entregas se quita sola de Planes, y al quitar una ya puedes decir «Ya lo hice».", peso = 5,
		ver = abrir(function() N.Abrir("planes") end) },
	{ version = "1.9.1", icono = "ic-bolsas", modulo = "bolsas", texto = "Lo que puedes abrir y las recetas que te faltan llevan una marca en tus bolsas.", peso = 4 },
	{ version = "1.9.1", icono = "ic-oro", modulo = "inicio", texto = "Juntas para tu montura: te digo cuánto oro toca hoy.", nivelMin = 36, nivelMax = 39, peso = 6, ver = abrir(hoy) },
	{ version = "1.9.1", icono = "ic-hoy", modulo = "inicio", texto = "En Inicio ves tu experiencia por hora, lo que falta para tu nivel y tu oro de hoy.", nivelMax = 59, peso = 3, ver = abrir(hoy) },
	{ version = "1.9.1", icono = "ic-lobo", texto = "Los avisos que nunca tocas se quedan en la campanita. El peligro te lo digo siempre.", peso = 2 },
	-- 1.9.3: misiones a tu ritmo.
	{ version = "1.9.3", icono = "ic-guia", modulo = "rutas", texto = "Tus guías van en tramos de 2 o 3 niveles, y en «Para ti» eliges cuánto peligro quieres y te armo una tanda de misiones.", nivelMax = 59, peso = 7,
		ver = abrir(function() local R = rawget(_G, "AlfaRuta") if R and R.AbrirSubirNivel then R.AbrirSubirNivel() end end) },
	-- 1.9.4: rumbo al 40.
	{ version = "1.9.4", icono = "ic-lobo", modulo = "rutas", clases = { "WARRIOR", "ROGUE", "PRIEST", "MAGE", "DRUID", "HUNTER", "SHAMAN" }, texto = "Vas por tu montura: desde el 39 te armo un solo viaje con todo lo que te toca, y tus ventas de la subasta ya cuentan.", nivelMin = 36, nivelMax = 40, montura = true, peso = 8, ver = abrir(function() N.Abrir("planes") end) },
	{ version = "1.9.4", icono = "ic-misiones", modulo = "rutas", texto = "En Mis misiones te tengo lista una tanda: cuánta experiencia da de verdad y cuánto toma.", nivelMax = 59, peso = 7,
		ver = abrir(function() N.Abrir("questing") end) },
	{ version = "1.9.4", icono = "ic-bolsas", modulo = "bolsas", texto = "Reviso tu banco y te digo cuánto vale lo que no te hace falta.", peso = 5 },
	-- 2.0.0: redonda.
	{ version = "2.0.0", icono = "ic-hoy", modulo = "inicio", texto = "Si vuelves tras unos días, en Inicio te digo dónde te quedaste y lo retomas de un clic.", peso = 7, ver = abrir(hoy) },
	{ version = "2.0.0", icono = "ic-nivel", modulo = "inicio", nivelMin = 55, texto = "Al llegar al 60 te digo qué sigue: tus accesos, tu equipo y el oro de tu montura épica.", peso = 6, ver = abrir(hoy) },
	{ version = "2.0.0", icono = "ic-flecha", texto = "Si te atoras en el mismo lugar dos días distintos, la flecha lo rodea desde el principio.", peso = 5 },
	-- 1.9.9: tu equipo y tus metas.
	{ version = "1.9.9", icono = "ic-comercio", modulo = "comercio", texto = "En la subasta te digo qué te mejora y te alcanza, sin tocar el oro de tu primera montura.", peso = 7 },
	{ version = "1.9.9", icono = "ic-personaje", modulo = "rutas", texto = "En Planes te armo cómo mejorar tu equipo: tus piezas más flojas, tu mejor arma y de dónde sale cada una.", peso = 6,
		ver = abrir(function() N.Abrir("planes") end) },
	{ version = "1.9.9", icono = "ic-mazmorra", modulo = "mazmorras", texto = "¿Quieres una pieza de una mazmorra? Haz clic en ella en su botín y cuento tus intentos.", nivelMin = 13, peso = 5,
		ver = abrir(function() N.Abrir("mazmorras") end) },
	-- 1.9.8: oro en cada parada.
	{ version = "1.9.8", icono = "ic-comercio", modulo = "comercio", texto = "En la subasta te digo qué publicar, a cuánto y qué sigue. Lo que publicas se tacha solo.", peso = 7 },
	{ version = "1.9.8", icono = "ic-ruta", modulo = "rutas", texto = "Al entrar a tu ciudad con dos pendientes o más, te los junto en un solo viaje.", peso = 6 },
	{ version = "1.9.8", icono = "ic-oficios", modulo = "comercio", texto = "Si un oficio llegó a su tope, te llevo directo a quien te enseña el siguiente rango.", peso = 5,
		ver = abrir(function() N.Abrir("oficios") end) },
	-- 1.9.7: caer menos, pegar mejor.
	{ version = "1.9.7", icono = "ic-nivel", modulo = "combate", texto = "Si te pegan varios a la vez, en la rotación te enseño primero con qué aguantar.", peso = 7,
		ver = abrir(function() N.Abrir("combate") end) },
	{ version = "1.9.7", icono = "ic-alerta", modulo = "combate", texto = "Te aviso en rojo del enemigo que es demasiado para ti, y del que ya te tumbó.", peso = 6 },
	{ version = "1.9.7", icono = "ic-reloj", modulo = "inicio", texto = "En Inicio te digo en qué se te va tu hora de juego, con un solo consejo.", peso = 5, ver = abrir(hoy) },
	-- 1.9.6: mazmorras que convienen.
	{ version = "1.9.6", icono = "ic-mazmorra", modulo = "mazmorras", texto = "En Mis misiones te digo qué mazmorra te conviene ahora y por qué.", nivelMin = 13, peso = 7,
		ver = abrir(function() N.Abrir("questing") end) },
	{ version = "1.9.6", icono = "ic-reloj", modulo = "mazmorras", texto = "Mido lo que te deja cada vuelta: experiencia, dinero y tiempo.", nivelMin = 13, peso = 6,
		ver = abrir(function() N.Abrir("mazmorras") end) },
	{ version = "1.9.6", icono = "ic-mapa", modulo = "mazmorras", texto = "El Monasterio Escarlata ya sale en sus cuatro partes, cada una con su nivel y sus jefes.", nivelMin = 13, peso = 5 },
	-- 1.9.5: ningún viaje en balde.
	{ version = "1.9.5", icono = "ic-reloj", modulo = "rutas", texto = "Dime cuánto tiempo tienes y te armo una tanda que cabe en ese rato, con el viaje y todo.", nivelMax = 59, peso = 7,
		ver = abrir(function() N.Abrir("questing") end) },
	{ version = "1.9.5", icono = "ic-misiones", modulo = "rutas", texto = "En Mis misiones te marco la que más te rinde, contando lo que tardas en llegar.", nivelMax = 59, peso = 6,
		ver = abrir(function() N.Abrir("questing") end) },
	{ version = "1.9.5", icono = "ic-ruta", modulo = "rutas", texto = "En los viajes largos te digo qué misiones te quedan de camino.", nivelMax = 59, peso = 5 },
}
for _, p in ipairs(Ln.PUNTOS) do p.version = p.version or "1.4.3" p.propio = true end

-- Las fuentes de los demás módulos (1.4.5, 24).
local FUENTES, ORDEN = {}, {}
function Ln.Agregar(id, fn)
	if type(id) ~= "string" or type(fn) ~= "function" then return false end
	if not FUENTES[id] then ORDEN[#ORDEN + 1] = id end
	FUENTES[id] = fn
	return true
end

local function versionDeAhora()
	local v = tostring(N.version or "")
	return v:match("^(%d+%.%d+%.%d+)") or v
end
Ln.VersionDeAhora = versionDeAhora

-- 1.9.0 (1): `version` también puede ser una lista de versiones ({ "1.8.9", "1.9.0" }): quien viene de varias
-- atrás recibe lo de todas juntas (sin repetir un mismo texto) y de ahí Lya dice UNA cosa, no una por versión.
function Ln.Todos(version)
	if type(version) == "table" then
		local out, vistos = {}, {}
		for _, v in ipairs(version) do
			for _, p in ipairs(Ln.Todos(v)) do
				local clave = p.propio and L[p.texto] or p.texto
				if not vistos[clave] then vistos[clave] = true out[#out + 1] = p end
			end
		end
		return out
	end
	version = version or versionDeAhora()
	local out, vistos = {}, {}
	local function poner(p, propio)
		if type(p) ~= "table" or type(p.texto) ~= "string" or p.texto == "" then return end
		local clave = propio and L[p.texto] or p.texto
		if vistos[clave] then return end
		vistos[clave] = true
		out[#out + 1] = p
	end
	for _, p in ipairs(Ln.PUNTOS) do if p.version == version then poner(p, true) end end
	for _, id in ipairs(ORDEN) do
		local ok, lista = pcall(FUENTES[id], version)
		if ok and type(lista) == "table" then
			for _, p in ipairs(lista) do
				if type(p) == "table" then p.fuente = p.fuente or id poner(p, false) end
			end
		end
	end
	return out
end

local function contiene(lista, x)
	for _, y in ipairs(lista) do if y == x then return true end end
	return false
end

local function tieneMontura()
	local I = rawget(_G, "AlfaInicio")
	if type(I) == "table" and type(I.Montura) == "function" then
		local ok, e = pcall(I.Montura)
		if ok and type(e) == "table" then return e.tiene == true end
	end
	return false
end

-- -> nil (no es para ti) o lo cerca que está de ti (más alto, más arriba).
local function cuanto(p, yo)
	if type(p) ~= "table" or type(p.texto) ~= "string" then return nil end
	local extra = 0
	if p.modulo and not N.ModuloPorId(p.modulo) then return nil end
	if p.nivelMin and yo.nivel < p.nivelMin then return nil end
	if p.nivelMax and yo.nivel > p.nivelMax then return nil end
	if p.clases then
		if not (yo.clase and contiene(p.clases, yo.clase)) then return nil end
		extra = extra + 10
	end
	if p.sanador then
		if not yo.sanador then return nil end
		extra = extra + 8
	end
	if p.oficios then
		local mio = false
		for _, l in ipairs(p.oficios) do if yo.oficios[l] then mio = true end end
		if not mio then return nil end
		extra = extra + 6
	end
	if p.montura and tieneMontura() then return nil end
	return (tonumber(p.peso) or 1) + extra
end

function Ln.Para(puntos, n, versiones)
	puntos = type(puntos) == "table" and puntos or Ln.Todos(versiones)
	local yo = Ln.Perfil()
	local l = {}
	for i, p in ipairs(puntos) do
		local c = cuanto(p, yo)
		if c then l[#l + 1] = { p = p, c = c, i = i } end
	end
	sort(l, function(a, b) if a.c ~= b.c then return a.c > b.c end return a.i < b.i end)
	local out = {}
	for i = 1, math.min(n or 4, #l) do
		local p = l[i].p
		-- Los de Lya se traducen aquí; los de otra fuente ya vienen traducidos.
		local tr = (p.propio or not (p.fuente or p.traducido)) and function(t) return L[t] end or function(t) return t end
		out[i] = { icono = p.icono or "ic-info", titulo = p.titulo and tr(p.titulo) or nil, texto = tr(p.texto), ver = p.ver, original = p }
	end
	return out
end
