-- Alfa - Bienvenida: lo nuevo de Alfa 1.0 (toxic3000 / La Jauría). GPL-3.0.
--
-- Las novedades que muestra la portada de la bienvenida. Deben decir lo mismo
-- que la sección 1.0.0 de CHANGELOG.md (docs/VERSIONES.md): una línea por
-- novedad, en el mismo orden. Al publicar otra versión, se cambia VERSION y
-- esta lista (y, si debe salir otra vez a todos, M.VERSION en Bienvenida.lua).

local ADDON, M = ...

M.VERSION_ALFA = "1.0.0"

-- { icono (ic-* de Alfa), título, una línea }
M.NOVEDADES = {
	{ "ic-hoy", "Hoy te guía", "Una acción recomendada en grande y tu camino en un par de clics." },
	{ "ic-ruta", "Tu ruta, paso a paso", "Rastreador propio y misiones que se liberan o se recogen en un clic." },
	{ "ic-enciclopedia", "Enciclopedia", "Todo objeto, PNJ, misión, zona y raro, con dónde conseguirlo y «Guíame»." },
	{ "ic-talentos", "Talentos y combate", "Qué talento poner y por qué, ayuda de rotación y el daño del grupo." },
	{ "ic-mazmorra", "Mazmorras claras", "Por nivel: jefes, botín, misiones, la entrada y consejos." },
	{ "ic-manada", "La Jauría", "Solo tu grupo y quienes usan Alfa y aceptaron compartir." },
	{ "ic-bolsas", "Bolsas y banco", "General, por categorías o por bolsa, y depósito rápido al banco." },
	{ "ic-mapa", "Mapa y marcadores", "Marcadores propios para compartir y seguir con la flecha." },
	{ "ic-apariencia", "Tres estilos y el lobo", "Alfa, Clásico WoW o Cristal, la flecha del lobo y el aullido." },
}

---------------------------------------------------------------------------
-- Las notas de cada versión: lo que sale al entrar al juego con una versión
-- nueva (Notas.lua), después de la intro del lobo. Salen de CHANGELOG.md,
-- contadas corto y en confianza: de 4 a 7 puntos, la más nueva primero.
-- Al publicar otra versión se agrega su entrada arriba (con su inglés en
-- Textos.lua); sin entrada, esa versión no muestra ventana.
--   { version, titulo, puntos = { { icono (ic-*), texto } } }
-- 1.5.6 (EXP-H1): de la 1.4.1 a la 1.5.5 nadie las escribió y «Lo nuevo en
-- Alfa 1.5.5 › Ver» abría las de la 1.4.0. Ahora hay una por versión y un
-- guardián: `python -I tools/notas_version.py --revisar` (y la escena
-- prueba_156_ruido.lua) fallan si la versión de tools/alfa.json no trae la suya.
---------------------------------------------------------------------------
M.NOTAS = {
	{ version = "2.0.0", titulo = "Redonda", puntos = {
		{ "ic-hoy", "¿Vuelves tras unos días? Inicio te dice en qué zona estabas y qué hacías, y lo retomas de un clic.", top = 3 },
		{ "ic-nivel", "Al llegar al 60, tu camino sigue: tus accesos, tu pieza más floja con dónde mejorarla y el oro de tu montura épica.", top = 2 },
		{ "ic-flecha", "Si tus caminatas varían, la flecha te da un rango, como «5 a 8 min». Y si te atoras en el mismo lugar dos días distintos, ya lo rodea desde el principio.", top = 2 },
		{ "ic-reloj", "Modo ligero automático: si tu juego va lento unos minutos, Alfa trabaja menos, y vuelve a lo normal cuando se recupera. Tú puedes elegir Siempre o Nunca.", top = 2 },
		{ "ic-personaje", "¿Personaje nuevo? Elige el perfil recomendado para tu clase. El de tu otro personaje queda guardado y lo puedes deshacer." },
		{ "ic-lobo", "¿Apenas empiezas a jugar? Tu primera entrega, entrenador, posada, vuelo y caída te explican qué son, en el mismo mensaje de siempre." },
		{ "ic-exito", "Detalles: Inicio ya no esconde tu XP por hora, tu nivel y tu oro, el buscador abre el grupo del ajuste y una compra de la subasta ya no se cuenta dos veces." },
	} },
	{ version = "1.9.9", titulo = "Tu equipo y tus metas", puntos = {
		{ "ic-comercio", "En la subasta te digo hasta cinco piezas que te mejoran y te alcanzan, sin tocar el oro de tu primera montura ni el de tu plan. Compras tú.", top = 3 },
		{ "ic-personaje", "«Mejorar mi equipo», en Planes: tus piezas más flojas y tu mejor arma a tu alcance, de dónde sale cada una y «Llévame».", top = 3 },
		{ "ic-reloj", "Planes te dice en cuántos días de juego llegas a tu nivel y a tu oro, y qué te falta para hoy, cuando ya medí tu ritmo.", top = 3 },
		{ "ic-mazmorra", "En el botín de una mazmorra, haz clic en una pieza que te mejore: va a tus Planes y cuento tus intentos." },
		{ "ic-lobo", "¿Ya montas? Te propongo un escalón corto del 40 en adelante, y tu montura épica desde el 50. Tú decides si los sigues." },
		{ "ic-alerta", "El peligro que eliges ya manda también en tu guía de nivel y en Mis rutas: en Tranquilo, lo peligroso queda para el final." },
		{ "ic-mapa", "Aprendo en qué zonas rindes más y las subo en tu lista. Y si dejar tu piedra en un pueblo te ahorra 5 minutos o más, te lo digo." },
	} },
	{ version = "1.9.8", titulo = "Oro en cada parada", puntos = {
		{ "ic-comercio", "Abre la subasta y verás una lista: qué publicar, a cuánto y cuánto te queda. Lo que publicas se tacha solo y el siguiente se resalta en tus bolsas.", top = 3 },
		{ "ic-ruta", "Una sola parada en la ciudad: buzón, banco, subasta, comerciante e instructores, en ese orden y solo lo que tienes pendiente.", top = 3 },
		{ "ic-oro", "Tu oro por hora ya cuenta lo que recoges, por actividad y como estimado. El plan de tu montura te dice qué te deja más, cuando ya lo medí.", top = 3 },
		{ "ic-oficios", "En Mis oficios, los que llegaron a su tope van arriba. Te digo qué les falta y «Llévame» va directo a quien te enseña el siguiente rango." },
		{ "ic-exito", "Lo que en la subasta te dejaría unos cobres va al comerciante, o te digo cuántos juntar para que valga la pena." },
		{ "ic-misiones", "Tu tanda dice cuánto pagan sus misiones. Si juntas para tu montura, entre misiones parecidas escojo las que más pagan." },
		{ "ic-bolsas", "Con la subasta o un comerciante de bolsas abierto te digo tu siguiente bolsa y lo que cuesta cada casilla. Y si algo que compras siempre está barato, te aviso." },
	} },
	{ version = "1.9.7", titulo = "Caer menos, pegar mejor", puntos = {
		{ "ic-huella", "Si caes, la tarjeta te dice quién te tumbó, de qué nivel era y cuántos iban por ti, si el juego lo deja ver.", top = 3 },
		{ "ic-alerta", "«¿Puedo con esto?» ya se pone en rojo con enemigos de 3 niveles más, élites de tu nivel y calaveras. Y si uno ya te tumbó, te digo cómo pelear con él.", top = 3 },
		{ "ic-nivel", "La rotación también te defiende: si te pegan varios a la vez, primero sale con qué aguantar. Si eres guerrero, también cuándo cambiar de actitud.", top = 3 },
		{ "ic-curacion", "Con la vida baja en una pelea, junto a la rotación ves qué tienes listo para salvarte: tu poción, tu piedra de salud o una defensa." },
		{ "ic-ruta", "Si caes dos veces seguidas en el mismo lugar, la flecha te lleva a revivir a un punto cercano que suele estar libre." },
		{ "ic-reloj", "En Inicio, «Tu hora» te dice en qué se te va el tiempo de juego y te da un solo consejo." },
		{ "ic-bolsas", "La comida, la piedra de afilar, el aceite o el veneno que llevas y no traes puesto salen en un botón de tu recuadro, fuera de pelea." },
	} },
	{ version = "1.9.6", titulo = "Mazmorras que convienen", puntos = {
		{ "ic-mazmorra", "Mis misiones te dice qué mazmorra te conviene ahora y por qué: lo que te mejora, sus misiones y qué tan lejos queda. Un clic la abre.", top = 3 },
		{ "ic-mapa", "El Monasterio Escarlata sale en sus cuatro partes, y La Masacre en sus tres alas. Cada una con su nivel, sus jefes, su botín y su puerta.", top = 3 },
		{ "ic-reloj", "Cada vuelta guarda lo que te dejó: experiencia, dinero y tiempo. La página de la mazmorra te dice cuánto te rinde por hora.", top = 3 },
		{ "ic-misiones", "«Prepárame» recoge las misiones que puedes tomar hoy. Las que piden otras antes te dicen cuántos pasos faltan." },
		{ "ic-personaje", "Guerrero, paladín o druida: elige de qué vas. Cambia tu mensaje para pedir grupo, y de tanque te digo qué te falta." },
		{ "ic-descubrir", "Consejos para los 24 jefes de Zul'Farrak, Maraudon y el Templo Sumergido, según vayas de tanque, cura o daño." },
	} },
	{ version = "1.9.5", titulo = "Ningún viaje en balde", puntos = {
		{ "ic-misiones", "Mis misiones te dice cuánta experiencia deja cada una y unos cuántos minutos toma, con el viaje incluido. La mejor lleva «La que más rinde».", top = 2 },
		{ "ic-reloj", "¿Cuánto tiempo tienes? Elige 30 min, 1 h o 2 h, y tu tanda cabe en ese rato y acaba entregando. El plan de Inicio usa la misma.", top = 3 },
		{ "ic-ruta", "En un viaje de 5 minutos o más, el recuadro te ofrece las misiones que quedan de camino y te dice cuánto suman. Entran a tu ruta de un clic.", top = 3 },
		{ "ic-comercio", "Vender, reparar y entrenar entran a tu ruta cuando hacen falta y quedan de paso. Los quitas de un clic." },
		{ "ic-aviso", "Si un paso se alarga porque casi no cae lo que buscas, te ofrezco otro lugar u otra misión. La tuya se queda en tu registro." },
		{ "ic-descubrir", "El recuadro te sugiere una sola cosa a la vez. Lo que cierras con la X no vuelve en 3 horas." },
	} },
	{ version = "1.9.4", titulo = "Rumbo al 40", puntos = {
		{ "ic-lobo", "Desde el nivel 39, «Hacerlo en un viaje» arma la ruta de tu montura: buzón, banco, subasta, equitación y montura, solo con lo que te toca.", top = 3 },
		{ "ic-oro", "Lo que cobras en la subasta ya cuenta en tu oro de hoy y en la meta de tu montura, ya sin la comisión. El depósito de publicar no cuenta.", top = 3 },
		{ "ic-bolsas", "Te digo cuánto valen los materiales de tu banco que no te hacen falta. Con el banco abierto llevan una marca y salen de un clic." },
		{ "ic-misiones", "Tu tanda ya está en Mis misiones, y su experiencia cuenta también los enemigos que vas a matar. Al acabar te digo lo que prometí y lo que fue.", top = 3 },
		{ "ic-alerta", "Una misión que te tumbó dos veces en la semana baja al final hasta que subas de nivel o vayas en grupo." },
	} },
	{ version = "1.9.3", titulo = "Misiones a tu ritmo", puntos = {
		{ "ic-guia", "Las guías de nivel van en tramos cortos, de 2 o 3 niveles. Abre el detalle de una guía y mira las misiones, la experiencia, el tiempo y el peligro de cada tramo.", top = 2 },
		{ "ic-descubrir", "En «Para ti» eliges cuánto peligro quieres: Tranquilo, Equilibrado o Arriesgado. Cada uno te dice qué ganas y a qué te arriesgas.", top = 3 },
		{ "ic-ruta", "Nueva: la tanda. Un puñado de misiones cercanas, ya en orden, para subir dos niveles. Al acabarla te digo cuánto te falta y te ofrezco la siguiente.", top = 2 },
	} },
	{ version = "1.9.2", titulo = "Vuelo y cursor", puntos = {
		{ "ic-ruta", "La barra de vuelo dice de dónde sales, a dónde vas, cuánto falta y cuánto dura todo el vuelo.", top = 2 },
		{ "ic-mapa", "En un vuelo con escalas, cada una va marcada en la línea y tú avanzas sobre ella. Pasa el ratón para ver el recorrido." },
		{ "ic-ajustes", "¿Pierdes el cursor en plena pelea? Prende su círculo en Ayudas automáticas › Cursor. Viene apagado y no estorba tus clics.", top = 2 },
		{ "ic-talentos", "El círculo puede llevar dos aros: por dentro, la recarga global; por fuera, lo que lanzas o canalizas." },
	} },
	{ version = "1.9.1", titulo = "Lo que se usa, a la vista", puntos = {
		{ "ic-alerta", "Si caes, te digo qué te tumbó aunque el juego no lo diga claro. A la tercera caída seguida en una zona te ofrezco otra, y la flecha rodea los lugares donde ya caíste.", top = 3 },
		{ "ic-flecha", "La flecha encuentra tu camino más rápido, puede llevarte por otro lado si hay una zona peligrosa enfrente y ajusta el tiempo a lo que tardas de verdad.", top = 2 },
		{ "ic-aviso", "Menos avisos: lo que nunca tocas se queda en la campanita, y los importantes traen su botón. El peligro siempre se avisa.", top = 2 },
		{ "ic-ventana", "Páginas más cortas: lo que nunca abres va en «Más», «Cómo voy» y «Estilo y sonido» muestran solo lo que se usa, y el mapa queda con tres botones hasta que acercas el ratón.", top = 3 },
		{ "ic-hoy", "Inicio te dice tu XP por hora, cuánto falta para tu siguiente nivel y tu oro de hoy; si vas a menos de la mitad de tu ritmo, te propongo algo que te rinda más." },
		{ "ic-bolsas", "Lo que puedes abrir y las recetas que te faltan llevan una marca en tus bolsas, sin aviso." },
		{ "ic-exito", "«Ya no lo quiero» trae siempre su «Deshacer», y lo que quitaste no se vuelve a ofrecer." },
	} },
	{ version = "1.9.0", titulo = "Pulido y la batería completa", puntos = {
		{ "ic-ventana", "Los textos de Alfa caben en los diez idiomas, también con letra grande o enorme: la barra lateral, las tarjetas y los avisos crecen con la letra.", top = 3 },
		{ "ic-ajustes", "El modo para daltónicos ahora también cambia los tramos cerrados del mapa y el borde del aire, y el inglés ya no deja textos en español." },
		{ "ic-exito", "Si llevas varias versiones sin entrar, ves un solo resumen de lo más importante, no una ventana por versión.", top = 2 },
		{ "ic-bolsas", "Abrir tus bolsas por primera vez y hablar con el banquero ya no dan tirón.", top = 2 },
		{ "ic-lobo", "El manual está al día en los diez idiomas, con todo lo que cambió desde la 1.8.1." },
		{ "ic-alerta", "«/alfa update» te explica cómo actualizar sin palabras técnicas." },
	} },
	{ version = "1.8.9", titulo = "Lya, manada y ventana", puntos = {
		{ "ic-ajustes", "Si abres Alfa seguido desde el minimapa, te ofrezco una tecla libre para abrirla; te lo pregunto una sola vez." },
		{ "ic-lobo", "Lya habla menos cuando vas en grupo y, si habla de más, te pregunta una vez «¿Te hablo mucho?» para dejarla solo con lo importante.", top = 2 },
		{ "ic-manada", "«La manada te saluda» ya no se repite cada vez que recargas la interfaz." },
		{ "ic-alerta", "Si algo no se puede guardar, el aviso trae un botón para ver qué pasó, y ya no tienes que escribir nada en el chat.", top = 2 },
		{ "ic-ventana", "Talentos, Inicio, Combate y la Enciclopedia muestran menos botones de golpe; lo demás sigue ahí, plegado, y el buscador lo encuentra." },
		{ "ic-ajustes", "Arreglé ajustes que no se guardaban: los horarios de barcos y las misiones del grupo en el mapa, y «Restablecer todos»." },
	} },
	{ version = "1.8.8", titulo = "Mazmorras y grupo", puntos = {
		{ "ic-mazmorra", "El plano de la mazmorra ya no te pone una flecha falsa en el borde cuando el juego no sabe dónde estás, y te dice por qué no te ve." },
		{ "ic-mazmorra", "Mazmorras y «Para ti» te cuentan cuánto tardas en cada una, y a qué ritmo ganas experiencia allí frente a las misiones." },
		{ "ic-mazmorra", "La ficha de cada jefe en el plano trae su consejo, y si sales a mitad de una vuelta te digo cuántos jefes llevas antes de reiniciarla." },
		{ "ic-manada", "Si a tu grupo le falta un tanque o un sanador, «Pedir grupo» deja el mensaje con ese papel en tu chat; y te digo quién del grupo no usa Alfa.", top = 2 },
		{ "ic-bolsas", "Las tiradas de una banda grande se resumen en una fila por grupo y tu nombre siempre se ve; el botín de cada jefe dice cuándo lo viste por última vez." },
	} },
	{ version = "1.8.7", titulo = "Bolsas, oficios y oro", puntos = {
		{ "ic-bolsas", "Si tus bolsas se llenan, te digo qué soltar primero y cuánto te dan por ello; y el botón «Vender» te cuenta cuánto recibes antes de que lo pulses.", top = 3 },
		{ "ic-bolsas", "Con un comerciante y al saquear, una flecha verde marca las piezas que te sirven, para decidir de un vistazo." },
		{ "ic-comercio", "Junto a la subasta te digo cuánto te queda tras la comisión, y te aviso si el comerciante te paga más." },
		{ "ic-pesca", "Lo que sacas pescando y lo que da un nodo en el mapa ahora dicen cuánto valen." },
		{ "ic-alerta", "Las cartas que vencen dicen lo que valen y las de hoy van primero; si a alguno de tus personajes le vence una, te lo cuento una vez al día al entrar." },
		{ "ic-oro", "La subasta aguanta hasta 200 puestas y lo que Alfa guarda de precios pesa menos." },
	} },
	{ version = "1.8.6", titulo = "El mapa y la flecha", puntos = {
		{ "ic-mapa", "El mapa te enseña por qué la flecha rodea un tramo: un punto donde te atoraste, con cuánto falta para que lo use otra vez, y un clic para decirle «ya puedo pasar».", top = 2 },
		{ "ic-mapa", "Si tu meta está lejos, el mapa de Alfa se abre con tu lugar y la meta a la vista; y tus días de antes se ven muy tenues debajo del de hoy, junto con los lugares donde caíste en la semana." },
		{ "ic-flecha", "«Por aquí no» te contesta cuando lo pulsas, y si vuelves a pasar por donde te atoraste te lo enseño una sola vez." },
		{ "ic-reloj", "El tiempo que te digo que falta ya no salta por un sprint o una montura lenta unos segundos: usa tu paso de siempre." },
		{ "ic-alerta", "El mapa del juego tiene un botón menos de Alfa (las capas siguen en la lupa), y revisé la flecha en las ciudades y con 500 destinos al azar por continente para que siempre llegue." },
	} },
	{ version = "1.8.5", titulo = "Misiones más finas", puntos = {
		{ "ic-flecha", "«La misión más cerca» y el menú de la flecha ya ofrecen también las de otras zonas, y la que está por vencer va primero.", top = 2 },
		{ "ic-alerta", "Una misión lista para entregar, tu registro lleno y las misiones nuevas de tu nivel salen como una línea en tu recuadro, no como un aviso que se va solo." },
		{ "ic-manada", "Si caes dos veces en el mismo paso, el recuadro te ofrece pedir grupo o saltarlo, y el globo de una misión te cuenta cuántas le faltan a su cadena." },
		{ "ic-bolsas", "Mis misiones te dice cuánto tiempo te queda, «Para ti» pone primero lo de tu zona y las bolsas te ofrecen lo que sobró de misiones ya entregadas." },
	} },
	{ version = "1.8.4", titulo = "Sin tirones", puntos = {
		{ "ic-reloj", "Alfa entra y se mueve sin tirones, incluso en una PC lenta: la limpieza de memoria y Comodidades se hacen poco a poco.", top = 3 },
		{ "ic-bolsas", "Tus bolsas se leen una sola vez por cambio, y el comerciante, el banco y la Enciclopedia ya no congelan la pantalla." },
		{ "ic-flecha", "La flecha, el minimapa y el viaje le preguntan menos al juego: tu bando, tu velocidad y los mapas se leen una vez." },
		{ "ic-ventana", "«/alfa rendimiento» te dice cuánta memoria usa cada parte de Alfa y quién pidió cada paquete." },
	} },
	{ version = "1.8.3", titulo = "Menos ruido, más oro", puntos = {
		{ "ic-oro", "Tu oro, explicado: de dónde vino y a dónde se fue, qué juntar de paso en tu camino y el plan para llegar listo al 40.", "comercio", top = 3 },
		{ "ic-alerta", "Los avisos que ignoras tres veces dejan de salir y quedan en «Lo que me perdí». Lo importante nunca se calla.", top = 2 },
		{ "ic-flecha", "La flecha, el mapa y los ajustes con menos botones a la vista: lo demás está en «Más». El buscador también encuentra lugares." },
		{ "ic-lobo", "Lya te cuenta al entrar un dato de tu hora, y en Talentos tienes macros listas para tu clase, que creas con un clic.", "lya" },
		{ "ic-manada", "Lo que aprende un lobo en Forever llega a todos, y en Mi manada ya no hay botones que no hacen nada sin lobos.", "manada" },
		{ "ic-exito", "Al subir de nivel, entrenar va primero, y Moonglade y Zephras dicen de quién son según el juego." },
	} },
	{ version = "1.8.2", titulo = "Sin tropiezos y al momento", puntos = {
		{ "ic-flecha", "La flecha ya no se pierde cuando eliges una misión de Forever de otra zona, y busca tu camino menos veces de más.", "rutas" },
		{ "ic-reloj", "Alfa entra más ligero: carga más rápido y sin tirones en los primeros segundos." },
		{ "ic-misiones", "«Para ti» y «Cómo voy» están donde ya miras, y una tecla te muestra el siguiente paso. Tus planes ya no se tiran solos.", "rutas" },
		{ "ic-alerta", "¿Puedo con esto? y «Viene uno más» te avisan del peligro antes de pelear, y un botón te cura con un clic.", "combate", top = 2 },
		{ "ic-mazmorra", "Una sola tarjeta al caer, y las zonas peligrosas se avisan antes de entrar.", "mazmorras" },
		{ "ic-lobo", "«Su hora» te dice qué actividad te rinde más experiencia y oro, y «Pedir grupo» sale en un clic.", top = 3 },
	} },
	{ version = "1.8.1", titulo = "Encontrar qué hacer", puntos = {
		{ "ic-misiones", "Para ti, en Misiones: qué hacer ahora, con su zona, niveles, de quién es la zona, a cuántos minutos, lo que ganas y el peligro. «Ir» cambia tu seguimiento.", "rutas" },
		{ "ic-enciclopedia", "En la Enciclopedia, un objeto te dice cómo conseguirlo: las misiones en orden desde la primera que te falta, y «Seguir esta cadena».", "enciclopedia" },
		{ "ic-manada", "Alfa aprende lo que dan las misiones de Forever al abrirlas y lo comparte con tu manada: así llegan al buscador cosas como el saco de dormir.", "enciclopedia" },
		{ "ic-mapa", "La ruta del mapa, un solo camino: el barco ya no se dibuja tierra adentro ni la ruta dos veces, y nada tapa tu flecha ni la meta." },
		{ "ic-flecha", "Al entrar al juego con una ruta, la flecha encuentra tu camino en unos 3 segundos (antes, 8).", "rutas" },
		{ "ic-lobo", "Lya bosteza si te quedas quieto un rato, y de vez en cuando se rasca detrás de la oreja." },
	} },
	{ version = "1.8.0", titulo = "Lya nueva y tus tiradas", puntos = {
		{ "ic-mazmorra", "Tiradas a la vista: junto a la ventana de tirada ves quién pidió dado, moneda o pasó, con su número y quién va ganando. Quedan en Mazmorras > Tiradas.", "mazmorras" },
		{ "ic-lobo", "Lya nueva: dibujada con más detalle, con poses nuevas (feliz, triste, comiendo y olfateando), y su globo apunta a ella." },
		{ "ic-lobo", "Lya habla con su voz: los avisos de Alfa los dice ella en dos renglones, no repite frases en la semana y lo largo sigue con «¿Y luego?»." },
		{ "ic-flecha", "La flecha, ahora un dardo con la huella de Lya. Si te atoras o mueres siguiéndola, busca otro camino; con clic derecho, «Por aquí no».", "rutas" },
		{ "ic-mapa", "A una mina o una cueva, la flecha te lleva a la entrada y no a la cima del cerro, y te avisa antes de entrar o de subir una cuesta." },
		{ "ic-reloj", "Más ligero al avanzar tus misiones, y un personaje nuevo ya no recibe la pregunta de la fiesta en sus primeros 10 minutos." },
	} },
	{ version = "1.7.9", titulo = "Sin tirones", puntos = {
		{ "ic-reloj", "Al terminar una pelea, al abrir Alfa, el banco o una mazmorra, el trabajo se reparte en varios momentos: el juego ya no se traba." },
		{ "ic-manada", "Tu banda, ordenada por rol: tanques, sanadores y daño, cada quien con su ícono. Se elige en «Acomodo en banda» y sirve aunque no cures.", "curacion" },
		{ "ic-flecha", "Con el recuadro cerrado, la flecha dice lo que falta de tu misión y su clic derecho trae «Tus misiones ›». Elegir una ya no te reabre el recuadro.", "rutas" },
		{ "ic-misiones", "Mis misiones: cada una con su nivel en color, «Ir» en cada zona y las grises al final. Dentro de una mazmorra, lo de ahí y «Lo que cae aquí».", "rutas" },
		{ "ic-mapa", "En el mapa, una sola capa para quien te da misiones, dónde caíste hoy y la lupa entiende coordenadas como «45 60». Tras abrirlo, los élites rojos también en el minimapa." },
		{ "ic-enciclopedia", "Botín por jefe en la Enciclopedia: elige la banda y el jefe, o busca. En las bandas nuevas se llena solo con lo que cae en la tuya.", "enciclopedia" },
		{ "ic-lobo", "Lya: en el nivel 40 te ofrece el plan de tu primera montura y, si vas solo a una mazmorra, te da consejos para uno y el nivel del jefe que te ganó." },
	} },
	{ version = "1.7.8", titulo = "Sin tropiezos", puntos = {
		{ "ic-mazmorra", "Se acabó el error rojo dentro de las mazmorras de Forever: Alfa ya no lee lo que el juego esconde ahí, y lo vuelve a intentar al salir.", "mazmorras" },
		{ "ic-mapa", "Dentro de una mazmorra, la M abre su plano: cada jefe brilla en su lugar y tu huella azul dice dónde estás. Se arrastra y se acerca con la rueda; Alt+M, el del juego." },
		{ "ic-bolsas", "«Tienes algo por abrir» sale una vez por tanda de botín y nunca en plena pelea. Y los cuadros de aviso ya no tienen la sombra negra." },
		{ "ic-misiones", "Mis misiones va por zona, la tuya primero, con las de mazmorra juntas. También por continente o todas juntas, y cada grupo se pliega.", "rutas" },
		{ "ic-reloj", "En una mazmorra, entre pelea y pelea solo sale lo urgente; al salir, una tarjeta con lo que esperó." },
		{ "ic-alerta", "En plena pelea no sale nada nuevo en medio de la pantalla, y lo que ya estaba se atenúa: lo cierras con su × o con Esc, también en un duelo." },
		{ "ic-mazmorra", "La tarjeta al terminar una mazmorra ya no encima sus cifras: el tiempo, el daño y los objetos caben cada uno en su columna.", "mazmorras" },
	} },
	{ version = "1.7.7", titulo = "Cada cosa en su lugar", puntos = {
		{ "ic-guia", "Los botones del paso van con tu recuadro: si lo cierras, se van con él y su tecla sigue sirviendo. Al entregar, el recuadro te dice cómo sigue la historia.", "rutas" },
		{ "ic-manada", "La primera vez que entras a un grupo, Alfa te ofrece una pestaña «Grupo» en el chat. Clic derecho en una pestaña para hacer otras a tu manera." },
		{ "ic-curacion", "En los cuadritos del grupo, cada quien lleva su propio tono de su clase: dos guerreros ya no se ven iguales." },
		{ "ic-lista", "Al grupo solo va lo que le sirve, y «Pedírsela» funciona con quien no usa Alfa: escribe en el grupo con tu clic." },
		{ "ic-talentos", "Tu personaje, mejor armado: la habilidad nueva a tu barra, lo que llega en tus próximos niveles y «Ponte esto» que sabe de tu arma y de tu plan." },
		{ "ic-reloj", "El seguimiento del juego ya no se esconde en plena pelea, para que tus barras de acción no se muevan." },
	} },
	{ version = "1.7.6", titulo = "Sin ir y venir", puntos = {
		{ "ic-guia", "Si la guía te lleva a terminar algo en una zona por la que ya pasaste, luego sigue por donde ibas: ya no te regresa al otro lado del mar por lo que quedó atrás.", "rutas" },
		{ "ic-ruta", "Antes de cruzar el mar, la guía recoge lo que quedó de tu nivel de este lado. Al acabar la ruta, lo de este lado va primero: cruzas una sola vez." },
		{ "ic-nivel", "Los celestes de la Alianza cruzan el mar dos veces menos, hacen más misiones y cazan menos." },
	} },
	{ version = "1.7.5", titulo = "Menos mar", puntos = {
		{ "ic-guia", "Antes de mandarte al otro lado del mar, la guía te pone a cazar aquí si una misión de este lado solo espera tu nivel: ya no cruzas para volver al rato.", "rutas" },
		{ "ic-nivel", "El tauren cruza el mar dos veces menos entre el nivel 39 y el 41, y camina menos." },
		{ "ic-ruta", "Cada raza sigue su ruta: se probaron otras que cruzaban menos el mar, pero tardaban más en llegar al 60." },
	} },
	{ version = "1.7.4", titulo = "Guías al día", puntos = {
		{ "ic-guia", "Las guías de 1 a 60 cuentan cada caminata por el camino de verdad, con el mapa a pie de hoy.", "rutas" },
		{ "ic-nivel", "Elfo, gnomo y tauren estrenan ruta: llegan antes al 60 o cambian menos de zona." },
		{ "ic-seguir", "Si vas a media guía, sigues donde ibas: lo hecho sigue hecho y lo que omitiste sigue omitido." },
		{ "ic-enciclopedia", "Alfa conoce tres personajes, un objeto y el botín de 14 criaturas más de Forever." },
	} },
	{ version = "1.7.3", titulo = "Sin tropiezos", puntos = {
		{ "ic-pesca", "Ponerte la caña de pescar ya no detiene el juego, y empezar una pelea tampoco da un jalón." },
		{ "ic-buscar", "Buscar en Alfa responde mientras escribes, sin tirones y con los mismos resultados." },
		{ "ic-ruta", "«Tu ruta» cuenta cada tramo por el camino de verdad, con sus cerros. Lo que parecía de paso y no lo es, te lo ofrece con los minutos que suma.", "inicio" },
		{ "ic-misiones", "Antes del nivel 5, «Lista para entregar» sale una sola vez en tu chat: lo demás ya lo dice el recuadro." },
		{ "ic-flecha", "La flecha ya no te manda a través de 99 objetos del mundo que su mapa no tenía." },
	} },
	{ version = "1.7.2", titulo = "Al momento", puntos = {
		{ "ic-reloj", "Cada página de Alfa abre sin tirones desde la primera vez: se arma por partes mientras el juego sigue. Cambiar de estilo tampoco lo congela." },
		{ "ic-ruta", "«¿Qué quieres hacer?» te da tu ruta en cerca de medio segundo. Si al terminar de medir los caminos hay un orden mejor, se acomoda sola.", "inicio" },
		{ "ic-misiones", "Cada misión dice qué hacer: su lugar en el mapa, cómo se consigue lo que pide o a quién preguntarle. «Tu ruta» dice cuánta experiencia da, y lo que da poco te lo ofrece aparte.", "rutas" },
		{ "ic-flecha", "La flecha llega al piso correcto en 152 lugares más: puentes, torres, repisas y lagos. Y ya conoce el tranvía de Forjaz a Ventormenta, con su horario." },
		{ "ic-manada", "El botín de cada criatura suma lo que abre tu hermandad con Alfa: los porcentajes son confiables mucho antes. Nunca va tu nombre, y se apaga en La Jauría.", "enciclopedia" },
		{ "ic-mapa", "El mapa enseña todas las zonas, también las nuevas de Forever. Y en el plano de la mazmorra se leen los nombres de todos los jefes sin acercarte.", "mundo" },
		{ "ic-aviso", "Menos ruido: «Lo que me perdí» guarda solo lo que todavía te sirve, con tu dinero por cobrar primero, y cada página vacía trae un botón para empezar.", "avisos" },
	} },
	{ version = "1.7.1", titulo = "Qué cae en tu zona", puntos = {
		{ "ic-enciclopedia", "La Enciclopedia volvió al menú, en Misiones. Elige una zona, una mazmorra o «Donde estoy» y verás todo lo que sueltan sus enemigos, con su porcentaje y a quién te conviene cazar.", "enciclopedia" },
		{ "ic-buscar", "Guarda tus búsquedas: combina zona, calidad, nivel y qué tan seguido cae, y con un clic queda en «Mis búsquedas». Ya vienen cuatro hechas.", "enciclopedia" },
		{ "ic-misiones", "La misión que eliges es la que sigues: el recuadro cambia a ella, te manda a entregarla y luego vuelves a lo que llevabas.", "rutas" },
		{ "ic-flecha", "Clic en la flecha: va al enemigo u objeto más cercano que te falta y, fuera de combate, lo selecciona si se puede." },
		{ "ic-manada", "¿Te comparten una misión y no la puedes tomar? Alfa te dice cuáles te faltan antes y arma el plan para llegar a ella, con su cuenta.", "rutas" },
		{ "ic-mapa", "El mapa y las bolsas, bien en plena pelea: abren completos, dejan pasar tus teclas y lo que saqueas aparece al momento." },
		{ "ic-info", "Menos letras: al pasar el ratón por un objeto o una criatura salen las dos líneas de Alfa que más te sirven. Con Mayús, todas." },
	} },
	{ version = "1.7.0", titulo = "Oro, botín y manada", puntos = {
		{ "ic-ruta", "Tus misiones, por la ruta más corta: Alfa mezcla aceptar, hacer y entregar para que tardes menos. Si algo queda lejos, te dice cuánto suma antes de meterlo.", "rutas" },
		{ "ic-guia", "Un solo recuadro: qué hacer, cómo llegar y qué sigue, con sus botones adentro. Tu plan (tu montura, un oficio, oro) va ahí mismo, con cuánto llevas. Lo que entregas desaparece al momento, y «Leer mi avance» lo pone al día.", "rutas" },
		{ "ic-oro", "Hacer oro, más claro: Mis oficios empieza con tres preguntas (qué vendo, qué compro y dónde hago oro), y con un comerciante una tarjeta te dice qué venderle. Nada se vende sin tu clic.", "oficios" },
		{ "ic-enciclopedia", "Qué suelta cada uno, con su porcentaje: selecciona una criatura y escribe /alfa botin, o dale clic a un jefe en el plano de su mazmorra, que ahora se acerca el doble.", "enciclopedia" },
		{ "ic-manada", "La huella junto a tu misión busca quién más la está haciendo: ves su nivel, su avance y qué tan cerca anda, y lo invitas con un clic.", "manada" },
		{ "ic-flecha", "Si lo tuyo está en una cueva o una mina, la flecha te lo dice y te lleva a la entrada, no al cerro de encima." },
		{ "ic-reloj", "Más ligera: abrir el mapa, las bolsas o la subasta va primero, y si algo se atora al salir de una pelea, Alfa se destraba solo." },
	} },
	{ version = "1.6.1", titulo = "Más ligera y con memoria", puntos = {
		{ "ic-hoy", "Abrir Inicio por primera vez ya no da un jalón: armar la lista de instructores tarda una tercera parte." },
		{ "ic-reloj", "Alfa anota qué la hizo ir lenta: escribe /alfa rendimiento y te dice cuándo se trabó, por qué y cuánta memoria usó en tu sesión." },
		{ "ic-lista", "Planes cuenta qué botones usas, solo en tu PC, para quitar lo que sobra en la próxima versión; también lo dice /alfa rendimiento.", "planes" },
	} },
	{ version = "1.6.0", titulo = "El camino, más claro", puntos = {
		{ "ic-flecha", "La flecha ya sabe bajar: si lo tuyo está justo debajo, te lleva a donde se puede saltar y te lo dice, en vez de mandarte a dar toda la vuelta." },
		{ "ic-cerca", "Cada cosa en su piso: no confunde el puente con el agua de abajo, y en torres y ciudades va al piso donde está lo que buscas." },
		{ "ic-mapa", "En un viaje te dice a cuál ir: el nombre del muelle, la torre o el maestro de vuelo." },
		{ "ic-lista", "Planes, más claro: lo que sigues va arriba y en grande, con un solo botón principal; lo demás espera en filas cortas con «Seguir» y «…».", "planes" },
		{ "ic-guia", "Todo es un plan: los de Alfa y los tuyos, hasta 5 a la vez; y «Elegir otra guía», desde donde sea, te lleva a Planes.", "planes" },
		{ "ic-mas", "Ideas de un clic debajo del buscador: preparar la mazmorra, tu primera montura, subir tus profesiones o un plan en blanco.", "planes" },
		{ "ic-misiones", "Abandonar una misión y restablecer tu guía se mudaron a Mis misiones, en «Más para tus misiones».", "rutas" },
	} },
	{ version = "1.5.9", titulo = "Menos es más", puntos = {
		{ "ic-hoy", "Alfa, más sencillo: siete nombres en el menú, y en Inicio marcas lo que quieres hacer (entregar lo listo, misiones cerca, hacer oro o mandados) y sale una sola ruta.", "inicio" },
		{ "ic-misiones", "Tu guía va contigo: empieza por tu nivel y por donde estás, termina una zona antes de ir a otra y vuelve a tomar y entregar sus misiones sola (con Mayús lo haces tú).", "rutas" },
		{ "ic-flecha", "La flecha te lleva por el camino sin estrellarte en las esquinas, no se pierde en plena pelea y dice mejor cuánto falta." },
		{ "ic-ruta", "Planes, con datos precisos: de dónde sale de verdad cada cosa, cuánto tardas y quién te queda más cerca.", "planes" },
		{ "ic-lobo", "El lobo te recibe cada vez que entras, con su aullido. Y Alfa habla menos: lo que no urge te espera sin saltar." },
		{ "ic-alerta", "Primero lo de tu nivel: los materiales ya no te mandan con enemigos que no puedes, y si el lugar o el camino es peligroso, te avisa antes de salir.", "rutas" },
		{ "ic-candado", "El candado de tus objetos se quita y se pone con Alt + clic derecho, y «Hacer lugar» vuelve a responder.", "bolsas" },
	} },
	{ version = "1.5.8", titulo = "La navegación, de raíz", puntos = {
		{ "ic-flecha", "La flecha encuentra el camino en uno o dos segundos y ya no lo pierde al moverte: nada de vueltas por media Kalimdor tras un /reload o al bajar del barco." },
		{ "ic-mapa", "La línea del mapa y la del minimapa dicen siempre lo mismo que la flecha, y la flecha ya no apunta hacia atrás: si te sales, te devuelve hacia adelante.", "mundo" },
		{ "ic-cerca", "En Ventormenta, Forjaz y Entrañas la flecha te lleva por las calles al piso correcto, sin meterte por debajo de la ciudad ni a las ruinas.", "mundo" },
		{ "ic-ruta", "El viaje cuenta lo que de verdad caminas, con los vuelos nuevos de Forever y los tuyos anotados de verdad: el plan, la flecha y el rastreador dicen el mismo tiempo.", "rutas" },
		{ "ic-misiones", "Destinos correctos: instructores de tu bando, lo que pide una misión entre criaturas de tu nivel, y Gadgetzan ya no es «pueblo enemigo».", "rutas" },
		{ "ic-capas", "La costa del mapa de Alfa, limpia: la tierra llega al agua con una orilla suave, sin cuadros negros en escalones.", "mundo" },
	} },
	{ version = "1.5.7", titulo = "Mazmorras a fondo", puntos = {
		{ "ic-mazmorra", "Cada mazmorra con su plano: Forever no trae mapas por dentro, así que Alfa dibuja el suyo con los jefes numerados, el camino, los pisos y lo que suelta cada jefe.", "mazmorras" },
		{ "ic-jefe", "La brújula lleva tu vuelta de verdad: los jefes de esta vuelta, tu tiempo, tu récord y tus misiones; y cada vuelta queda en «Tus vueltas», aunque salgas a la mitad.", "mazmorras" },
		{ "ic-ruta", "Guías de nivel por caminos de verdad: usan barcos, zepelines y el tranvía, rodean mucho menos y el tiempo que dicen ya cuadra (unas 6 horas menos del 1 al 60).", "rutas" },
		{ "ic-reloj", "Más ligera: el mapa a pie ya no da un tirón al cargarse, y el mapa y la Enciclopedia sueltan su memoria cuando los cierras." },
		{ "ic-bolsas", "Bolsas llenas con una sola voz y una sola experiencia por hora en todo Alfa; y nuevo: tu siguiente bolsa y tus armas, con quién te enseña la que te falta.", "bolsas" },
		{ "ic-manada", "Nuevo: las historias de Forever, la fiesta de hoy, los retos del Legado, la meta de la manada y una sola pregunta para compartir con tu hermandad (nunca dónde estás).", "manada" },
		{ "ic-oficios", "Para tus oficios y tu clase: especializaciones en tu guía, «¿Qué oficio elijo?», metas de reputación en Mis planes y lo que tu mascota puede aprender.", "comercio" },
	} },
	{ version = "1.5.6", titulo = "Se nota al entrar", puntos = {
		{ "ic-lobo", "Al actualizar ya sabes qué cambió: la intro te dice qué versión llegó y Hoy trae una franja con lo nuevo, a un clic.", "inicio" },
		{ "ic-reloj", "Sin congelones de primera vez: entregar tu primera misión, hablar con el primer comerciante, abrir la Enciclopedia o el mapa ya no traban el juego." },
		{ "ic-mapa", "Tu minimapa vuelve a enseñar hierbas y minas aunque uses «Limpiar mapa», y el mapa reparte sus íconos: ves hierbas y minerales a la vez.", "mundo" },
		{ "ic-ruta", "Guías de nivel sin pasos imposibles ni viajes de más al empezar, con «Ponerte al día», dónde cazar y un tiempo que de verdad cuadra.", "rutas" },
		{ "ic-mazmorra", "Las mazmorras de Forever ya no salen vacías: Alfa aprende sus jefes y su botín mientras las juegas, y el consejo de cada jefe vuelve a salir.", "mazmorras" },
		{ "ic-alerta", "Menos ruido: cada rincón se anuncia a lo más cada 30 minutos, Lya habla menos y mejor, y en la pelea solo suena lo que sirve.", "anuncios" },
		{ "ic-comodidades", "Alfa más limpia: una sola venta de grises con «Recomprar», un solo «Reponer», una sola guía por oficio y Comodidades en una pantalla.", "comodidades" },
	} },
	{ version = "1.5.5", titulo = "La manada precisa", puntos = {
		{ "ic-flecha", "La flecha ya no te hace rodear al salir de Ventormenta ni de otras ciudades: encuentra el paso a pie también ahí." },
		{ "ic-comercio", "«Compra…» y «Guíame» te llevan al comerciante más cercano de verdad.", "comercio" },
		{ "ic-mapa", "La flecha, el mapa, el rastreador y Hoy dicen la misma distancia y el mismo tiempo.", "mundo" },
		{ "ic-pesca", "Nueva guía «Pesca 1-300»: en qué agua pescar con tu habilidad, qué cebo llevar y cómo subir de rango.", "pesca" },
		{ "ic-oficios", "Las guías de oficio piden los materiales receta por receta, descuentan lo que ya tienes y dicen un tiempo creíble." },
	} },
	{ version = "1.5.4", titulo = "La manada viaja", puntos = {
		{ "ic-mapa", "«Llévame» ya conoce los barcos nuevos de Forever: Ventormenta–Auberdine, Tanaris al puerto del este y la ruta Menethil > Costasur > Auberdine." },
		{ "ic-flecha", "En un barco que para en varios muelles, la flecha te avisa dónde para antes, para que no bajes antes de tiempo." },
		{ "ic-recoleccion", "La vuelta de caza de «Subir Desuello» sale en el mapa con sus cotos numerados; un clic en uno lleva la flecha ahí.", "recoleccion" },
		{ "ic-exito", "Los textos nuevos de la 1.5.1 a la 1.5.3 ya salen traducidos en todos los idiomas." },
	} },
	{ version = "1.5.3", titulo = "La caza completa", puntos = {
		{ "ic-recoleccion", "«Subir Desuello» arma una vuelta por los mejores cotos de la zona: al desollar unas cuantas criaturas, la flecha te lleva al siguiente.", "recoleccion" },
		{ "ic-raros", "Alfa aprende qué bestias propias de Forever se desuellan y lo comparte con tu manada." },
		{ "ic-mapa", "«Llévame» ya sabe llegar a la Isla Zephras, en nave, y de vuelta." },
		{ "ic-alerta", "Cuando tu zona de caza ya casi no te da puntos, o hay una mejor, un aviso corto con «Llévame»." },
	} },
	{ version = "1.5.2", titulo = "Caminos completos", puntos = {
		{ "ic-recoleccion", "Nuevo: «Subir Desuello». Alfa busca la zona con más criaturas que todavía te dan puntos y la flecha te lleva a donde hay más juntas.", "recoleccion" },
		{ "ic-flecha", "La flecha sabe al instante cuándo un lugar no tiene paso a pie desde donde estás y te guía por otro lado." },
		{ "ic-mapa", "La Isla Zephras ya tiene su mapa a pie: la flecha rodea cerros y agua también ahí." },
	} },
	{ version = "1.5.1", titulo = "La manada afinada", puntos = {
		{ "ic-flecha", "La flecha encuentra antes el camino en caminatas largas, no se salta las curvas y, si te sales, apunta al punto más cercano." },
		{ "ic-mapa", "En el mapa: los servicios de tu zona, los pasos que siguen con su número, tu cuerpo, la ruta de tu grupo y el botón «Seguirme».", "mundo" },
		{ "ic-misiones", "Si una misión falla, la guía te lo dice y te lleva a tomarla otra vez; en el rastreador marcas una meta con un clic.", "rutas" },
		{ "ic-oficios", "En la ventana de tu oficio, «Siguiente de mi guía» marca la receta que te toca (Alfa nunca fabrica por ti).", "comercio" },
		{ "ic-apariencia", "«Menos movimiento» calma todo Alfa y el modo para daltonismo llega a más rincones." },
	} },
	{ version = "1.5.0", titulo = "El nuevo motor de Alfa", puntos = {
		{ "ic-flecha", "La flecha camina por Senderos, el mapa a pie propio de Alfa hecho con el terreno del juego: rodea montañas, cruza puentes y entra por las puertas." },
		{ "ic-ruta", "Guías propias del 1 al 60 para cada raza, con menos cruces de continente, y un motor de guías nuevo con «‹» para el paso anterior.", "rutas" },
		{ "ic-huella", "Lya en tres niveles: «Acompáñame», «Lo importante» o «Cuando la llame».", "lya" },
		{ "ic-enciclopedia", "La Enciclopedia abre al instante, y en la ficha de un enemigo o PNJ ves qué da, qué vende y qué suelta.", "enciclopedia" },
		{ "ic-exito", "Tus ajustes, tus misiones omitidas, tu historial de raros y tus tiempos de vuelo se conservan." },
	} },
	{ version = "1.4.9", titulo = "Navegación propia", puntos = {
		{ "ic-flecha", "La flecha sigue los caminos de Alfa: vuelos, barcos, zepelines, portales y la piedra de hogar cuando de verdad conviene, con tu velocidad real." },
		{ "ic-cerca", "«Misiones para ti» en Buscar cerca: las que puedes tomar ya, de la más cercana, a un clic." },
		{ "ic-alerta", "«¿Cuánto ruido?»: Tranquilo, Normal o Todo, con Deshacer; y la intro del lobo, una vez al día.", "avisos" },
		{ "ic-exito", "Deshacer al quitar una meta o restablecer marcos, y tus respaldos en su propio archivo." },
	} },
	{ version = "1.4.8", titulo = "Interfaz propia", puntos = {
		{ "ic-comodidades", "Vender grises, reparar, aceptar invocaciones y el texto instantáneo de las misiones ahora son de Alfa, con tus mismos ajustes; nunca vende lo que tiene candado.", "comodidades" },
		{ "ic-ruta", "Tus planes siempre dicen el nombre de lo que buscas y te llevan a la entrega más cercana." },
		{ "ic-nivel", "Tu ritmo de subida se mide de verdad, y lo que espera al fin de una pelea se hace solo al terminarla." },
		{ "ic-buscar", "La búsqueda de la ventana encuentra también las filas de cada página y las preguntas de Lya.", "buscar" },
	} },
	{ version = "1.4.7", titulo = "Cimientos propios", puntos = {
		{ "ic-lobo", "Alfa corre sobre su propia base: más firme y más ligera, con tus ajustes de siempre." },
		{ "ic-manada", "Alfa aprende Forever mientras juegas: quién da cada misión, dónde están los PNJ y qué sueltan, y lo comparte con tu hermandad.", "manada" },
		{ "ic-recoleccion", "Puntos de recolección propios de Alfa en el mapa.", "recoleccion" },
		{ "ic-alerta", "/alfa errores abre tus errores con «Copiar», «Borrar» y «Volver a encender»; y Lya responde con botones." },
	} },
	{ version = "1.4.6", titulo = "Datos propios", puntos = {
		{ "ic-enciclopedia", "Alfa arma sus propios datos de misiones, PNJ y objetos desde bases libres, sin textos copiados: los nombres los da el juego." },
		{ "ic-manada", "El podio de la manada: al terminar una mazmorra, tu grupo sube a pedestales de lobo con un premio para cada quien.", "mazmorras" },
		{ "ic-nivel", "Al subir de nivel, una tarjeta «¡Nivel N!» con lo que ganaste y lo nuevo en tu instructor." },
		{ "ic-mazmorra", "Un clic en un jefe del mapa de la mazmorra: su botín con porcentajes y el jefe en 3D.", "mazmorras" },
		{ "ic-pesca", "Pesca: la espada de la barra ya te pone tus armas.", "pesca" },
	} },
	{ version = "1.4.5", titulo = "Sin ataduras", puntos = {
		{ "ic-mazmorra", "El mapa de la mazmorra con brújula de verdad: la entrada con su reja y el consejo de cada jefe para tu papel.", "mazmorras" },
		{ "ic-oro", "Alfa aprende el precio de cada comerciante que visitas y tu plan compara comerciante, subasta y juntarlo.", "comercio" },
		{ "ic-comercio", "Forjas y yunques: «A la forja» te lleva a la más cercana." },
		{ "ic-ventana", "Los menús de Alfa se manejan con el teclado y Esc borra el buscador." },
	} },
	{ version = "1.4.4", titulo = "La manada sin errores", puntos = {
		{ "ic-exito", "Una revisión a fondo de la 1.4.3: 23 errores encontrados y arreglados antes de que te tocaran." },
		{ "ic-mazmorra", "El mapa de la mazmorra reconoce bien a cada jefe y aprende la sala en la que peleas.", "mazmorras" },
		{ "ic-bolsas", "La subasta ya no da error mientras Alfa limpia precios viejos, y las bolsas se apartan del banco del juego." },
		{ "ic-ajustes", "/alfa seguro sí apaga todo lo nuevo de la 1.4.3, y «Solo lo básico» espera a que termine la pelea." },
	} },
	{ version = "1.4.3", titulo = "Tu plan para conseguirlo", puntos = {
		{ "ic-ruta", "«Un plan para conseguir…»: escribe «40 lingotes de cobre» o «100 de oro» y Alfa arma los pasos: dónde, cuántos y cómo.", "rutas" },
		{ "ic-mazmorra", "El mapa de la mazmorra como un mapa de aventura: los jefes en su lugar, numerados, y la sala en la que estás.", "mazmorras" },
		{ "ic-bolsas", "Comprar casillas del banco otra vez sin problemas: nada de Alfa le tapa sus pestañas al banco del juego.", "bolsas" },
		{ "ic-huella", "Lya no repite el mismo dato en la semana, te avisa del descanso y te lleva a la posada; y 24 logros propios de Alfa.", "lya" },
		{ "ic-ajustes", "/alfa seguro apaga de un clic lo nuevo de esta versión, y «Deshacer» durante 10 s tras cambiar un ajuste." },
	} },
	{ version = "1.4.2", titulo = "Tu ficha de cazador", puntos = {
		{ "ic-personaje", "Tu ficha: tu personaje en 3D con tus cifras, tus oficios y lo que sigue, lista para presumir. Clic en el lobo de Hoy o /alfa ficha.", "ficha" },
		{ "ic-personajes", "Tus personajes: cada uno de tu cuenta con su nivel, su oro y sus oficios; arriba, el oro de todos juntos.", "ficha" },
		{ "ic-misiones", "Clic derecho en una misión de tu registro: «Alfa: llévame» pone la flecha en lo que te falta.", "rutas" },
		{ "ic-alerta", "«¿Qué me tumbó?»: al caer, el golpe final y cuánto se podía evitar.", "combate" },
		{ "ic-comercio", "«Siempre a la mano»: agua, flechas o hilo que el comerciante te repone con un clic, y tus subastas en todos tus personajes.", "comercio" },
	} },
	{ version = "1.4.1", titulo = "El ratón es tuyo", puntos = {
		{ "ic-ventana", "Ya puedes clicar enemigos a lo lejos, girar la cámara, usar las pestañas de profesiones y mover el volumen: Alfa ya no se queda con tus clics." },
		{ "ic-seguir", "Mayús + arrastrar sigue moviendo lo de Alfa, y los avisos y anuncios se arrastran con el ratón.", "acomodar" },
		{ "ic-misiones", "«Cerrar mis misiones»: las de «para después» vienen marcadas y un clic arma la ruta con ellas.", "rutas" },
		{ "ic-recoleccion", "«Guíame» a un mineral o una hierba te deja elegir: cerca de ti, el lugar recomendado u otras zonas.", "enciclopedia" },
		{ "ic-alerta", "Lo que contesta un botón de Alfa sale en un aviso junto a la ventana, y /alfa raton dice qué hay bajo tu ratón." },
	} },
	-- 1.4.0 (65): con «Enséñamelo» (Notas.lua, M.RecorridoNotas): Alfa te
	-- lleva a cada punto que tiene su «Ver», uno por uno.
	-- 1.4.0 (84): la bienvenida de la 1.4: tarjetas con su título y «Pruébalo»
	-- (bienvenida = true, Notas.lua); «Enséñamelo» las recorre una por una.
	{ version = "1.4.0", titulo = "La manada firme", recorrido = true, bienvenida = true, puntos = {
		{ "ic-lobo", "Cada pueblo, zona, nivel, barco o raro se anuncia en el centro de tu pantalla, con una presentación nueva.", "anuncios140", titulo = "Anuncios nuevos" },
		{ "ic-ventana", "Arrastra la flecha, sus placas, el rastreador, Lya, los avisos y más a donde quieras con «Acomodar», o con Mayús y arrastrar.", "acomodar", titulo = "Mueve todo" },
		{ "ic-apariencia", "Alfa se viste de tu bando: rojo sangre y madera para la Horda, azul real y piedra para la Alianza, con su saludo en Hoy.", "bando", titulo = "Tu bando" },
		{ "ic-huella", "Tu aventura desde que usas Alfa: niveles, mazmorras, peces, oro y récords, lista para compartir.", "temporada", titulo = "Tu temporada" },
		{ "ic-mapa", "Dos pantallas, rehecho: tableros grandes y claros, y al volver a una pantalla todo queda como estaba.", "pantallas", titulo = "Dos pantallas" },
		{ "ic-hoy", "La ventana de Alfa, nueva: barra lateral, la portada de Hoy con tu día y cambios de página suaves.", "ventana", titulo = "Alfa se ve nuevo" },
	} },
	{ version = "1.3.8", titulo = "La manada en dos pantallas", puntos = {
		{ "ic-ventana", "Alfa en tu segundo monitor: tu guía, la flecha, el mapa y tu grupo en la otra pantalla, en un clic.", "pantallas" },
		{ "ic-aviso", "Avisos que se sienten únicos: el barco se dice claro en la flecha y cada suceso da un solo mensaje." },
		{ "ic-pesca", "Pesca con tamaños y récords, tu nivel de pescador del 1 al 60 y un cuadro para elegir caña y cebo.", "pesca" },
		{ "ic-manada", "La Horda y la Alianza, cada una por su lado: lo que comparte La Jauría se queda en tu facción.", "manada" },
		{ "ic-enciclopedia", "La Enciclopedia dice cómo se consigue cada objeto, de qué facción es y qué tan probable es que caiga.", "enciclopedia" },
		{ "ic-candado", "Candado para tus objetos (Alt+clic derecho), y en Curación los marcos van por clase, de un color o según la vida.", "curacion" },
	} },
	{ version = "1.3.7", titulo = "La manada a tu ritmo", puntos = {
		{ "ic-oro", "Tu oro, una sola vez: un clic en las monedas y ves cuánto tiene cada personaje.", "oro" },
		{ "ic-mapa", "Cada zona se anuncia al llegar, con su propia animación para barcos, raros, mazmorras y más.", "anuncios" },
		{ "ic-nivel", "Al subir de nivel, Alfa espera a la animación del juego y te da un solo resumen." },
		{ "ic-manada", "El medidor de daño sale solo en grupo, compacto y sin tapar tus barras.", "combate" },
		{ "ic-pesca", "Pescando, la espada te devuelve tus armas en un clic, incluso en plena pelea.", "pesca" },
		{ "ic-alerta", "Los avisos hacen fila y no se enciman; lo que no viste queda en la campanita, con filtros por tipo.", "avisos" },
		{ "ic-ventana", "La ventana de Alfa se estira hacia abajo, recuerda dónde la dejaste y tiene atajos: Ctrl y un número, Ctrl+F y «‹» para volver.", "ventana" },
	} },
	{ version = "1.3.3", titulo = "La manada en calma", puntos = {
		{ "ic-lobo", "Al entrar solo sale la animación; lo demás te espera en Hoy y con Lya." },
		{ "ic-manada", "Sigue la ruta de tu grupo y pide las misiones que lleva tu compañero." },
		{ "ic-flecha", "La piedra de hogar, clara: a dónde vuelves, qué entregas y un botón para usarla." },
		{ "ic-alerta", "Una sola voz: Hoy, las bolsas y Lya ya no repiten lo mismo." },
	} },
	{ version = "1.3.2", titulo = "La manada en orden", puntos = {
		{ "ic-ventana", "Un solo menú de Alfa: el ícono del minimapa, la lista de addons y el botón Alfa del menú Esc abren lo mismo." },
		{ "ic-alerta", "Menos estorbo: Combate se calla yendo solo y los avisos de grupo esperan a que acabe la pelea." },
		{ "ic-lobo", "Lya te entiende sin acentos, te cuenta datos aunque esté oculta y su menú dice lo que hará." },
		{ "ic-manada", "Citas y notas sin compartir tu ubicación, el oro del buzón aparte y Alfa más ligero." },
	} },
	{ version = "1.3.1", titulo = "La manada afinada", puntos = {
		{ "ic-ventana", "Acomoda con el ratón a Lya, tu guía, la flecha y tus marcos: Ajustes > Estilo y sonido o /alfa acomodar." },
		{ "ic-alerta", "Más de 40 arreglos: combate y curación en mazmorras, el buzón cuenta bien tu dinero y la placa de llegada se va sola." },
		{ "ic-lobo", "Los anuncios esperan a que el juego termine de escribir la zona, y el botón de Alfa queda siempre a la vista en el minimapa." },
		{ "ic-manada", "La Jauría más cuidadosa y Alfa más ligero: el mapa del grupo, los barcos y tus bolsas trabajan menos." },
	} },
	{ version = "1.3.0", titulo = "La manada sana", puntos = {
		{ "ic-curacion", "Cura con un clic y ese compañero queda seleccionado; limpia maldiciones y venenos con otro clic." },
		{ "ic-flecha", "La llegada de la flecha, nueva; circuito de la zona y «Llévame a…» con vuelos y barcos." },
		{ "ic-bolsas", "Bolsas sin errores, conjuntos de equipo, comparar y buscar en todos tus personajes." },
		{ "ic-manada", "Cortar hechizos, amenaza, el tablón de la manada, mentor y dos estilos nuevos." },
	} },
	{ version = "1.2.9", titulo = "La gran cacería", puntos = {
		{ "ic-flecha", "La flecha con el estilo de La Jauría, y «¿Cuánto tiempo tienes?» arma tu plan paso a paso." },
		{ "ic-manada", "Cambia de plano cuando está lleno, «¿Quién tiene...?» y los festejos de la manada." },
		{ "ic-bolsas", "«Ponte esto», lista de compras, oficios del 1 al 300 y subastar fácil." },
		{ "ic-huella", "Lya te enseña tu clase y te ayuda al morir; respaldos, diagnóstico y Alfa más ligero." },
	} },
	{ version = "1.2.8", titulo = "La manada se organiza y tu historia", puntos = {
		{ "ic-manada", "Citas de la manada, «¿Quién va?», raros con reloj y notas en tu mapa." },
		{ "ic-ruta", "Vuelta a entregar por el camino más corto, la piedra de hogar a tiempo y la mejor recompensa marcada." },
		{ "ic-huella", "Lya lleva tu historia, aprende qué consejos ya no quieres y te avisa de tus oficios." },
		{ "ic-bolsas", "«Tomar todo» en el buzón, tu oro por hora y aviso de bolsas casi llenas." },
	} },
	{ version = "1.2.7", titulo = "Anuncios animados y la manada a la vista", puntos = {
		{ "ic-lobo", "Al llegar en barco o al encontrar un raro, un anuncio grande con animación, como la intro." },
		{ "ic-manada", "La manada en el mapa, cazar juntos, el saludo al entrar y la calavera para el raro con un clic." },
		{ "ic-huella", "Lya en las mazmorras, con ánimo, su salchicha y su despedida; y te enseña Alfa en 5 pasos." },
		{ "ic-ruta", "Una hora de caza, aviso de cadena, «Deshacer» al omitir y cuánto te falta de tu guía." },
	} },
	{ version = "1.2.6", titulo = "Lya te lo dice todo", puntos = {
		{ "ic-manada", "Llama a la manada cuando necesites ayuda; los lobos de tu zona llegan con «¡Voy!». Y «Seguir» ya no se suelta al alcanzar a alguien." },
		{ "ic-nivel", "Lya recuerda lo que te dijo, tiene una tecla para su botón y te cuenta tu semana de caza y tu mejor día." },
		{ "ic-lobo", "Todos los avisos de Alfa los dice Lya, también los de al entrar y el de hechizos nuevos, con letra más grande que cambias con su clic derecho." },
		{ "ic-ruta", "Tu guía y Hoy dicen lo mismo: al terminar «Desbloquear» vuelves solo a tu guía, y el final de una guía con pasos sin hacer ya no dice «terminaste»." },
	} },
	{ version = "1.2.5", titulo = "La manada caza junta", puntos = {
		{ "ic-raros", "Raros de la manada: cuando un lobo encuentra un raro en tu zona, te avisa en qué guarida está, con «Ir de caza» o «Pedir entrar»." },
		{ "ic-huella", "Tu día de caza: Lya cuenta tus misiones, niveles, oro y raros del día. Pídeselo con /alfa lya dia." },
		{ "ic-lobo", "Un «?» en cada página de Alfa para que Lya te la explique, y su propia tecla." },
		{ "ic-misiones", "Al completar una misión vuelve a salir en tu chat: «[Misión] está lista para entregar» y «¡Misión completada!». Si lo prendes, también tu grupo lo ve." },
	} },
	{ version = "1.2.4", titulo = "Lya te guía, un asistente más sencillo y las guaridas", puntos = {
		{ "ic-lobo", "Pregúntale a Lya: clic derecho en ella y «¿En qué te ayudo?». Te explica cada parte de Alfa y te lleva con un clic." },
		{ "ic-ajustes", "La configuración es más visual: tres tarjetas para decidir cuánto te ayuda Alfa y tus extras en un mosaico." },
		{ "ic-manada", "Nuevo: las guaridas. Alfa te dice en qué capa de la zona estás y en cuáles anda la manada; con «Pedir entrar» te pasas a la de un lobo con la puerta abierta." },
		{ "ic-huella", "Los avisos de viaje hablan como la manada: «La manada viaja», el lobo en el aro y una huellita que camina mientras llega tu barco." },
		{ "ic-lobo", "Lya es quien olfatea los raros y los tesoros: su tarjeta trae «Ir de caza», «Su ficha» y «Seleccionarlo»." },
		{ "ic-manada", "Si Toxic, el fundador de La Jauría, anda cerca, Alfa te avisa para que lo saludes." },
	} },
	{ version = "1.2.3", titulo = "Invitar a una comunidad sin bloqueos", puntos = {
		{ "ic-manada", "Al invitar a una comunidad ya no sale el aviso de bloqueo: Alfa te deja el nombre listo para copiar y te abre la ventana. A tu hermandad, un clic como antes." },
		{ "ic-ruta", "El rastreador te avisa si tu plan se quedó sin paso y lo rearma con un clic." },
	} },
	{ version = "1.2.2", titulo = "Invita a tu clan con un clic, y arreglos", puntos = {
		{ "ic-manada", "Clic derecho en un jugador y «Invitar al clan»: eliges tu hermandad o tu comunidad y la invitación le llega sin escribir su nombre." },
		{ "ic-exito", "Solo salen los clanes donde puedes invitar, y Alfa te confirma en el chat a quién invitaste. Lo apagas en La Jauría > Invitar." },
		{ "ic-lobo", "Tu insignia de La Jauría en el borde de tu retrato, y en el de tu objetivo si la lleva." },
		{ "ic-ruta", "Arreglos: «Cerrar mis misiones» vuelve a armar tu ruta, la ayuda de rotación vuelve a decirte qué usar y el mapa ya no muestra rectángulos pegados al acercar." },
	} },
	{ version = "1.2.1", titulo = "Tu camino en el mapa y un aullido nuevo", puntos = {
		{ "ic-mapa", "Un mapa de una pieza: al acercar ya no se ven pedazos pegados, y el terreno se une sin rayas ni cuadros." },
		{ "ic-ruta", "Tu ruta dibujada en el mapa de Alfa hasta tu destino, que late para que lo encuentres; arriba ves a qué distancia está y cuánto falta, y un clic te muestra todo el camino." },
		{ "ic-flecha", "En grifo, la línea de tu vuelo en el mapa: por dónde vas, dónde aterrizas y el tiempo que falta." },
		{ "ic-huella", "Tu lugar resalta más: tu flecha lleva un aro y un pulso suave, y se ve bien hasta en la nieve." },
		{ "ic-lobo", "El lobo de la intro aúlla de pie sobre la peña, con un aullido largo que otro lobo contesta; y al entrar, Lya llega corriendo a decirte que te extrañó." },
	} },
	{ version = "1.2.0", titulo = "Alfa estable: en orden y en manada", puntos = {
		{ "ic-ajustes", "Ajustes en orden: Comodidades y Calidad de vida son una sola página con pestañas, y todo lo de misiones vive en Ajustes > Misiones. Tu configuración se mudó sola, sin perder nada." },
		{ "ic-lobo", "El lobo te recibe cada vez que entras al juego, redibujado: cabeza, orejas y hocico de lobo de verdad." },
		{ "ic-manada", "Insignias de La Jauría: los Alfas y los miembros llevan su lobo en el cuadro, en La Jauría y en el mapa; y quienes comparten se ven con una huella." },
		{ "ic-comodidades", "Quien instala Alfa ya tiene encendidos los colores de clase, el cuadro de información, el probador, el minimapa y las barras con el estilo de Alfa." },
		{ "ic-exito", "Una revisión completa para la versión estable: más de 20 arreglos en mazmorras con grupo, combate, el mapa, Pesca, Talentos y más." },
	} },
	{ version = "1.1.9", titulo = "Todo a la mano", puntos = {
		{ "ic-buscar", "El buscador de Ajustes ya encuentra todo: también Pesca, Comercio, Ruta, Bolsas, Combate, Curación, Lya y Estilo y sonido." },
		{ "ic-bolsas", "Bolsas encuentra tus objetos en ruso y en otros alfabetos aunque escribas con mayúscula." },
		{ "ic-hoy", "Cuando tus bolsas se llenan, Hoy te dice qué puedes vender y cuánto te dan." },
		{ "ic-exito", "Tus ajustes pasan una prueba de guardar y recargar en cada versión, para que nunca se pierdan." },
	} },
	{ version = "1.1.8", titulo = "Íconos limpios y tus recursos en el mapa", puntos = {
		{ "ic-ventana", "Íconos sin bordes negros: el mapa y las ventanas de Alfa se ven limpios al hacer zoom o al teñirse de color." },
		{ "ic-recoleccion", "Minería, hierbas, pesca y tesoros también en el mapa grande de Alfa: al acercarte a una zona salen agrupados, con su cantidad." },
		{ "ic-mapa", "Al acercar o cargar el mapa, cada parte aparece completa de una vez, sin cuadritos sueltos." },
		{ "ic-exito", "El minimapa de Recolección descansa cuando no tiene nada que mostrar." },
	} },
	{ version = "1.1.7", titulo = "Un mapa impecable", puntos = {
		{ "ic-mapa", "El mapa se ve más limpio: sin líneas finas entre sus pedazos ni halos oscuros en las orillas de las zonas." },
		{ "ic-flecha", "Los íconos, los nombres y tu flecha se mueven pegados al mapa al hacer zoom o arrastrar: ya no brincan un píxel." },
		{ "ic-mundo", "Las fronteras entre zonas ya no parpadean al mover el mapa." },
		{ "ic-exito", "Cada ícono del mapa con su tamaño exacto en tu pantalla, nítido de orilla a orilla." },
	} },
	{ version = "1.1.6", titulo = "Más firme y en tu idioma", puntos = {
		{ "ic-seguir", "«Seguir» en La Jauría ya no se suelta cuando tu guía cambia de paso ni cuando vas por tu cuerpo: al terminar, la flecha vuelve con quien sigues." },
		{ "ic-misiones", "Aceptar todas las misiones ya no pierde una diaria porque la ventana se cerraba antes de tiempo." },
		{ "ic-reloj", "La barra de tu vuelo con sus paradas sale siempre al despegar." },
		{ "ic-mazmorra", "Mazmorras: los avisos de jefes que tu juego sí trae ya no salen apagados." },
		{ "ic-exito", "Ajustes de Alfa en todos los idiomas: las fechas en el orden de cada uno y los nombres de cada especialización bien puestos." },
	} },
	{ version = "1.1.5", titulo = "Sin bloqueos y más claro", puntos = {
		{ "ic-talentos", "Se acabó el aviso «Alfa_Builds se ha bloqueado…»: la ventana de talentos, el clic para lanzar y el Legado ahora los abre el juego, y tus hechizos se lanzan sin problema desde el libro." },
		{ "ic-ruta", "Tu guía ya no te manda a entregar misiones sin terminar: primero te lleva a lo que falta, y «Cerrar mis misiones» se pone al día sola." },
		{ "ic-flecha", "«Ver el siguiente» te deja mirar el paso que viene y lo dice claro; y un solo contador de pasos hechos." },
		{ "ic-personaje", "Druidas, guerreros y pícaros: si tu barra de forma o de actitud está vacía, Alfa te avisa y la llena con un clic." },
		{ "ic-hoy", "Hoy te pone tu siguiente paso primero, y en combate ninguna ventana de Alfa te deja atrapado." },
		{ "ic-exito", "Una revisión completa de todos los módulos: más de 60 arreglos." },
	} },
	{ version = "1.1.4", titulo = "Lya tiene mucho que contar", puntos = {
		{ "ic-lobo", "Lya platica mucho más: lore de Warcraft, datos de cada zona, de tu raza, tu clase y tus profesiones, y consejos de eventos y de farmeo. ¡Y le encantan las salchichas!" },
		{ "ic-cerca", "Junto a tu guía hay un botón para buscar lo que tienes cerca: vuelo, banco, subasta, reparar, comerciantes y entrenadores." },
		{ "ic-mapa", "Los puntos de vuelo y de viaje ya se ven en el mapa." },
		{ "ic-info", "Cada versión nueva te recibe con la intro del lobo y sus notas, como estas." },
		{ "ic-ventana", "Textos y cajas mejor alineados en las ventanas de Alfa." },
	} },
	{ version = "1.1.3", titulo = "Mapa estable y 46 arreglos", puntos = {
		{ "ic-mapa", "El mapa abre sin errores con M y se arrastra suave, aunque empieces encima de un ícono." },
		{ "ic-flecha", "Tu destino y tus marcadores ya no desaparecen cuando hay muchos pines." },
		{ "ic-ruta", "La ruta ya no se salta para siempre una misión que todavía no puede revisar." },
		{ "ic-talentos", "El medidor de daño aguanta en combate y la ayuda de rotación ya no te pide interrumpir lo que no se puede." },
		{ "ic-pesca", "Pesca: si te atacan mientras vuelve tu equipo normal, ya no pierdes piezas." },
		{ "ic-exito", "Y una prueba nueva que juega Alfa de punta a punta antes de cada versión, para que estos errores no regresen." },
	} },
	{ version = "1.1.2", titulo = "Lya de cuerpo completo", puntos = {
		{ "ic-lobo", "Lya ahora es una loba negra de cuerpo completo, con 39 cuadros de animación: se sienta, corre, se busca la cola, bosteza y duerme enroscada." },
		{ "ic-apariencia", "Ya no está sobre un cuadro negro: la acompañan una sombra suave y una elipse del color de tu estilo." },
		{ "ic-manada", "Te saluda según la hora, comenta la zona y a veces se sienta a pedirte algo con su huesito." },
		{ "ic-personaje", "La línea de tu personaje ya no se corta: si no cabe, quita partes y nunca tu nombre ni tu nivel." },
		{ "ic-exito", "Se acabaron los textos cortados con «…» en Hoy, La Jauría, Buscar cerca y la Enciclopedia." },
	} },
	{ version = "1.1.1", titulo = "Bienvenida a pantalla completa", puntos = {
		{ "ic-exito", "Cada paso de la bienvenida deja bajar hasta el final, sin cerrar y volver a abrir." },
		{ "ic-ruta", "El mismo arreglo llegó a los asistentes de Ruta y de Curación." },
		{ "ic-ventana", "La bienvenida ocupa toda la pantalla, con el juego oscurecido detrás." },
		{ "ic-apariencia", "El contenido va en una columna centrada y se acomoda solo si cambias la resolución o la escala." },
	} },
	{ version = "1.1.0", titulo = "La manada crece", puntos = {
		{ "ic-lobo", "Una bienvenida nueva en 9 pasos con la intro del lobo: eliges el idioma de Alfa (hay 10) y cada cosa que hace sola por ti." },
		{ "ic-mapa", "El mapa de Alfa muestra el terreno real, con puntos de vuelo, mazmorras, barcos, zepelines y portales." },
		{ "ic-cerca", "«Buscar cerca» te lleva con flecha a lo que necesitas, y «Mis planes» arma tus propias metas, que se marcan solas." },
		{ "ic-pesca", "La pesca se rehízo: una sola tecla para equiparte, lanzar y recoger, con diario, logros y una guía de 1 a 300." },
		{ "ic-manada", "Llega Lya, una loba compañera que guarda la historia de cada misión y te cuenta datos de cada zona." },
		{ "ic-talentos", "Ayuda de rotación para las 27 especializaciones y la ventana /alfa paisaje con 68 ajustes gráficos explicados." },
	} },
}

-- "1.1.4" -> { 1, 1, 4 } ; lo que no es una versión ("dev") -> nil
function M.PartesVersion(v)
	if type(v) ~= "string" then return nil end
	local a, b, c = v:match("^%s*(%d+)%.(%d+)%.?(%d*)")
	if not a then return nil end
	return { tonumber(a), tonumber(b), tonumber(c) or 0 }
end

-- -1 si a es más vieja que b, 0 si son iguales, 1 si es más nueva.
function M.CompararVersion(a, b)
	local x, y = M.PartesVersion(a), M.PartesVersion(b)
	if not x or not y then return 0 end
	for i = 1, 3 do
		if x[i] ~= y[i] then return x[i] < y[i] and -1 or 1 end
	end
	return 0
end

-- La versión instalada de Alfa (la del .toc), o nil fuera de un paquete ("dev").
function M.VersionAlfa()
	local N = AlfaNucleo
	local v = N and N.version
	return M.PartesVersion(v) and v or nil
end

-- Las notas de una versión (o nil).
function M.NotaDe(version)
	for _, n in ipairs(M.NOTAS) do
		if M.CompararVersion(n.version, version) == 0 then return n end
	end
	return nil
end

M.VERSION_ALFA = M.VersionAlfa() or M.NOTAS[1].version
