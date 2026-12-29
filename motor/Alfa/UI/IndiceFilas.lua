-- Alfa - Interfaz: los ajustes de las páginas propias, para el buscador (1.7.2). toxic3000. GPL-3.0.
--
-- Lo escribe tools/indice_ajustes.py (no se edita a mano): una línea por ajuste, «página<TAB>clave<TAB>título<TAB>
-- descripción». Sin esto, buscar armaba todas las páginas a escondidas (UI/Options.lua, filasDeIndice).

local B = AlfaBase
B.IndiceFilas = [==[
dia	inicio.horaMin	Tu tiempo de juego	De 15 minutos a 4 horas.
dia		Tu semana y todo lo demás	Tu clase, tus avisos, tu diario y tus números.
manada		Tu grupo	No estás en grupo.
manada	manada.lobosCerca	Avisarme cuando ande cerca alguien con Alfa	Un anuncio corto, para que lo saludes.
manada		Ver la página completa	Tu clan, tu guarida, lo que compartes y los demás ajustes.
manada	manada.compartir	Que la manada vea a mi personaje en el mapa	
manada		Lo que compartes con la manada	
manada		Compartir con mi hermandad	
manada	manada.capaGrupo	Tu grupo en el mapa	Tu grupo o banda en el mapa y el minimapa, con el color de su clase.
manada	manada.capaJauria	La Jauría en el mapa	Los lobos que se dejan ver en el mapa. Un clic en su marca y la flecha te lleva.
manada	manada.minimapa	También en el minimapa	Las marcas de la manada también en el minimapa, no solo en el mapa del mundo.
manada	manada.invitarMenu	«Invitar al clan» en el clic derecho	Clic derecho en un jugador y elige tu hermandad: la invitación le llega sin escribir su nombre. Para una comunidad, Alfa te deja el nombre listo para pegar en la ventana del juego.
manada	manada.insigniaRetrato	Tu insignia en los retratos	Quien lleva la insignia de La Jauría la luce en el borde de su retrato: en el tuyo, el de tu objetivo y el de tu foco.
manada	manada.rarosManada	Raros de la manada	Cuando un lobo encuentra un raro o un tesoro en tu zona, te avisa en qué guarida está. Si es la tuya, «Ir de caza»; si es otra, «Pedir entrar».
manada	manada.llamados	Llamados de la manada	Cuando un lobo de tu zona pide ayuda, te avisa dónde está con «¡Voy!»: la flecha te lleva y le dice que vas.
manada	manada.guaridaVisible	Tu guarida a la vista	Tu guarida en el rastreador y en el cuadro de los lobos, y Lya te avisa si el juego te cambia de capa.
manada	manada.marcarRaro	Marcar el raro para todos	En grupo, al seleccionar un raro sin marca, Alfa te ofrece ponerle la calavera con un clic: todo tu grupo la ve. En banda, si eres líder o ayudante.
manada	manada.cazarJuntos	Cazar juntos	La manada sabe qué misiones llevas (solo cuáles son) y tú las suyas. El rastreador te dice cuántos lobos llevan cada una y, con tu clic, quién la hace, cómo va y dónde anda.
manada	manada.saludo	El saludo de la manada	Al entrar al juego, Lya te dice quién de tu hermandad anda conectado y dónde.
manada	manada.lobosCerca	Un lobo de La Jauría anda cerca	Cuando ves a alguien que también usa Alfa (y comparte con la manada), un anuncio corto te lo dice para que lo saludes.
manada	manada.citas	Citas de la manada	Propón una salida con día y hora y recibe las de tu hermandad con «Voy». Lya te la recuerda 15 minutos antes.
manada	manada.quienVa	¿Quién va?	Al llegar a una zona con una mazmorra para tu nivel, Lya te dice quién de la manada anda cerca y va a tu nivel, con «Invitar».
manada	manada.rarosReloj	Raros con reloj	Alfa recuerda cuándo cayó cada raro: su cuadro dice hace cuánto lo cazaron y si pudo volver ya.
manada	manada.notas	Notas del lobo	Tus notas en el mapa, donde las dejas. Un clic en la marca y la flecha te lleva.
manada	manada.notasCompartir	Compartir con la manada	Tus notas nuevas también salen en el mapa de los lobos de tu hermandad, y ves las suyas.
manada	manada.planoAviso	Cambiar de plano si está lleno	Si tu plano se llena de cazadores, Lya te propone pasarte al de un lobo de la manada con su guarida abierta. Una vez cada 15 minutos.
manada	manada.quienTiene	Contestar «¿Quién tiene…?»	Si un lobo de tu hermandad busca un objeto que llevas, Alfa le dice cuántos tienes. Solo eso y solo cuando pregunta.
manada	manada.logros	Festejos de la manada	Lya festeja cuando un lobo de tu hermandad llega al nivel 60, consigue su primera montura o caza un raro.
manada	manada.logrosCompartir	Compartir mis logros	Tu hermandad se entera cuando llegas al nivel 60, consigues tu primera montura o cazas un raro.
manada	manada.semanaCompartir	Compartir mi semana	Tus misiones, raros, mazmorras y niveles de la semana suman en «La semana de la manada» de tu hermandad.
manada	manada.aprendeCompartir	Compartir lo que Alfa aprende	Quién da cada misión, dónde están los PNJ nuevos, qué suelta cada criatura y cuánto tardan los viajes: lo tuyo ayuda a tu hermandad y lo suyo a ti. Nunca tu nombre. También /alfa aprende.
manada	manada.censo	Lobos con Alfa	Tu versión de Alfa a tu hermandad, para saber quién usa Alfa y quién debe actualizar. Tu nivel y tu zona solo si los compartes.
manada	manada.bienvenida	Bienvenida a la manada	Una tarjeta al entrar a una hermandad, y otra cuando llega un lobo con Alfa a la tuya, con «Darle la bienvenida».
manada	manada.semanaLogros	Logros de la semana	Lya festeja cuando tu semana llega a una meta: misiones, peces o lobos ayudados.
manada		Lobos silenciados	
manada	manada.vigilar	«Avisarme cuando se conecte»	Clic derecho en un amigo o alguien de tu hermandad y «Avisarme cuando se conecte»: cuando entre, te lo digo con «Susurrar» e «Invitar». También /alfa avisame <nombre>.
manada	manada.companeros	Recordar con quién cazaste	Alfa recuerda a la gente de tus grupos para volver a invitarla, y te dice quién es cuando te invita alguien con quien ya cazaste.
manada	manada.encargos	Encargos de oficio	Pregunta quién te fabrica algo y contesta cuando alguien pide lo que sabes hacer (solo lo que coincide, nunca tu lista entera).
manada	manada.hazanas	Hazañas de la manada	Tu primer jefe con tu hermandad, cien misiones en grupo, diez compañeros de caza… Lya lo festeja una vez. Solo las ves tú.
manada	manada.rezagados	Nadie se queda atrás	En un grupo de 5, un aviso suave si alguien cae lejos o se queda muy atrás, con «Llévame». Nunca en combate ni en mazmorras.
manada	manada.ignoradosCompartir	Compartir mis ignorados	Solo los nombres de tu lista de ignorados, y solo a quien de tu hermandad abre «Ignorados de la manada» y la pide. Nadie ignora a nadie solo.
manada		Con quién cazaste	Tus compañeros de los últimos grupos, con «Invitar» y «Susurrar». También /alfa companeros.
manada	manada.spots	Lugares para juntar	Tus lugares para juntar en el mapa, dorados y en su propia capa.
manada	manada.spotsCompartir	Compartir mis lugares	Tus lugares nuevos también salen en el mapa de los lobos de tu hermandad, y ves los suyos.
manada	manada.tablon	El tablón de la manada	Ve quién de tu hermandad busca grupo y pon tu anuncio. Se quita solo en una hora.
manada	manada.papel	Lo que haces en un grupo	Con esto, la tarjeta «busca grupo» solo te sale si buscan lo que haces, y quien puso el anuncio sabe qué llevas.
manada	manada.tablonAviso	Tarjeta cuando alguien busca grupo	Cuando un lobo de tu hermandad pone un anuncio, te sale una tarjeta con «Me apunto»: él te ve y te invita con su clic.
manada	manada.ficha	Compartir mi ficha	Tu hermandad y tu grupo ven en tu ficha tu nivel, tus oficios y lo que puedes fabricarles, cuando la abren.
manada	manada.recibirRutas	Recibir planes y guías	Un lobo de tu hermandad o tu grupo te puede compartir su plan o su guía: te llega con «Aceptar».
manada	manada.mentor	Mentor	Adopta a un lobo nuevo o deja que uno con más nivel te adopte. Lo que comparten queda entre los dos.
manada	manada.mentorAyudo	Quiero ser mentor	Cuando un lobo nuevo de tu hermandad pulse «Busco mentor» y le lleves 10 niveles, te aviso con «Adoptar».
manada	manada.botin	Botín para la manada	Si levantas algo que se puede regalar y le sirve a un lobo conectado, Alfa te lo dice con «Regalárselo».
manada	manada.botinCompartir	Compartir mi clase y nivel	Tu hermandad sabe tu clase y tu nivel, para que te avisen si les sale algo que te sirve.
manada	manada.guaridasMapa	Guaridas en el mapa	En el mapa del mundo, cada zona con lobos dice cuántos hay en cada guarida.
manada	manada.guaridasMinimapa	Guaridas en el minimapa	La misma marca de las guaridas también en el minimapa, cuando la zona queda a la vista.
manada	manada.calendario	El calendario de la manada	Las citas de los próximos siete días, acomodadas por día.
builds		Avisos de talentos y entrenador	Qué talento poner, qué hechizos entrenar y los rangos viejos de tus barras.
builds	builds.aviso	Avisarme del talento que toca	Al subir de nivel (y al entrar, si te quedan puntos), un aviso dice qué talento poner, con el botón para aplicarlo.
builds	builds.escalaAuto	Comparar equipo con mi plan de talentos	Al elegir un plan de talentos, las flechas de mejora de tus bolsas valoran lo que ese plan necesita.
builds	qol.levelUpSpells	Avisar los hechizos nuevos para entrenar	Al subir de nivel, un aviso dice qué aprender, cuánto cuesta y con qué entrenador, con el botón Llévame.
builds	qol.oldRanks	Avisar rangos viejos en tus barras	Cuando aprendes un rango nuevo, un aviso ofrece cambiarlo en tus barras.
combate	combate.rotacion	Mostrar la ayuda de rotación	Un ícono con la habilidad que conviene ahora. Solo muestra: nunca aprieta nada por ti.
combate		Cuántas habilidades después	Las que vienen después, más pequeñas a la derecha.
combate	combate.rama	Tu especialización	Con qué prioridad sugiere Alfa. Automática: la de tus talentos o, mientras subes, la de tu clase.
combate	combate.resaltar	Resaltar el botón en tu barra	Marca el botón de tu barra que tiene la habilidad sugerida.
combate		Más opciones del ícono	Fuera de combate, tamaño, tecla, nombre, explicaciones, barrido y de dónde sale la sugerencia.
combate	combate.fuera	También fuera de combate	Con un enemigo elegido, antes de empezar la pelea, y transparente para que no estorbe.
combate	combate.alfaFuera	Opacidad fuera de combate	Qué tanto se ve el ícono mientras no peleas.
combate	combate.tam	Tamaño del ícono	
combate	combate.tamDespues	Tamaño de las que siguen	Qué tan grandes salen las que vienen después, comparadas con el ícono principal.
combate	combate.tecla	Mostrar la tecla	La tecla del botón de tu barra con esa habilidad, sobre el ícono.
combate	combate.teclaGrande	Tecla grande	Abajo y al centro del ícono, con letra que crece con él. Apagada, chiquita en la esquina.
combate	combate.nombre	Nombre de la habilidad	Debajo del ícono: útil mientras aprendes.
combate	combate.porque	Explicar por qué, unas pocas veces	Una línea corta debajo del ícono, como «Golpe mortal: recarga lista». Cada una sale hasta 4 veces y luego se calla; su × la calla antes.
combate	combate.barrido	Barrido de recarga	Un barrido oscuro y suave sobre los íconos mientras su recarga corre.
combate	combate.prioridadAlfa	Usar siempre la prioridad de Alfa	Sugiere con la prioridad de Alfa para tu clase. Apagado, usa la ayuda de Blizzard cuando el juego da una sugerencia que Alfa puede leer; en combate Forever la oculta, así que ahí sigue la de Alfa.
combate		Volver a su lugar	Tus marcos de combate vuelven a su lugar de siempre.
combate	combate.avisos	Avisos de reacción	Un aviso corto cuando se activa una habilidad que depende de lo que pasó, como Abrumar después de que el enemigo esquive.
combate	combate.avisosSonido	Con sonido	
combate	combate.avisosPorque	Explicar por qué	Una línea debajo del aviso con lo que pasó.
combate	combate.avisosOtros	También cuando el juego hace brillar otra habilidad	Cualquier habilidad tuya que el juego resalte por un efecto.
combate		Explicaciones	
combate	combate.golpe	Barra de golpe	Cuánto falta para tu siguiente golpe automático, con cada mano. Ayuda a meter Embate o Golpe heroico sin perder golpes.
combate	combate.golpeNumero	Segundos junto a la barra	El número que cuenta hacia atrás. Apagado, solo la barra.
combate	combate.barraRecurso	Tu recurso en una barra	Tu maná, ira o energía cerca del centro, con tus puntos de combo si los usas. Se mueve con «Mover marcos». La del juego sigue en su lugar.
combate	combate.barraLanzar	Tu lanzamiento en una barra	Lo que lanzas o canalizas, lo que falta, si te lo retrasan o te lo cortan, y tu latencia en la orilla. Se mueve con «Mover marcos». La del juego sigue en su lugar.
combate	combate.panel	Panel de estadísticas	Un cuadro pequeño y movible con tu vida y las estadísticas que más pesan para tu clase. En combate el juego oculta algunos números: se queda el último que se pudo leer.
combate	combate.corte	Aviso para cortar	Cuando tu objetivo lanza algo que se puede cortar: tu habilidad para cortar, su tecla y si está lista.
combate	combate.corteFoco	También tu foco	
combate	combate.corteSonido	Con sonido	En grupo o en una instancia.
combate	combate.corteSonidoSolo	También yendo solo	Que suene también cuando vas solo por el mundo.
combate	combate.corteSonidoOculto	Más suave si el juego oculta el hechizo	En mazmorras y bandas el juego a veces no dice qué lanza el enemigo: suena más suave, y a veces también con lo que no se puede cortar.
combate	combate.amenaza	Barra de amenaza	En grupo o con tu mascota: tu amenaza sobre tu objetivo. Te avisa antes de quitárselo al tanque, o si eres tanque, antes de perderlo.
combate	combate.amenazaPapel	Tu papel	Automático: el que marcaste en tu grupo, o tu actitud o forma.
combate	combate.amenazaAviso	Avisar desde	Si no eres tanque: con cuánta amenaza se pone amarilla.
combate	combate.amenazaSonido	Con sonido	
combate	combate.resumen	Resumen al terminar cada pelea	Una tarjeta al terminar: cuánto duró, tu daño y tu curación por segundo y lo que más te pegó. Apagado, tu última pelea se guarda igual y la ves aquí arriba o en el menú del medidor.
combate	combate.resumenMin	Solo peleas de al menos	En grupo o en una instancia.
combate	combate.resumenMinSolo	Yendo solo, peleas de al menos	Cuando vas solo por el mundo, así no sale tras cada enemigo.
combate	combate.recargas	Recargas largas	Tus habilidades que tardan en volver, en una barra discreta con lo que les falta.
combate		Desde cuántos segundos	
combate	combate.caida	Al caer, lo que te tumbó	Si mueres en una pelea, un aviso con el golpe final, lo que más te pegó y cuánto se podía evitar. Apagado, se guarda igual y lo ves aquí arriba.
combate	combate.vieneUno	Aviso si viene uno más	En pelea, yendo solo por el mundo, un pulso en el borde y un sonido corto si un enemigo nuevo va por ti. Necesita las placas de nombre de enemigos.
combate	combate.puedoCon	¿Puedo con esto?	Al apuntar a un enemigo fuera de pelea, en su cuadro: cuántos hay cerca de él en pantalla, y en rojo si son más de los que aguantas. Necesita las placas de nombre de enemigos.
combate	combate.marcaMision	Marcar a quien te falta para una misión	Un ícono de misión en la placa de nombre de los enemigos y personajes que todavía necesitas para una misión de tu registro. En mazmorras el juego oculta esos datos y no se marcan.
combate	combate.marcaMisionBrillo	Con un brillo suave	Además del ícono, un brillo dorado que late alrededor de su barra.
combate		Cuándo sale la gráfica	Automático: en grupo, en banda y en mazmorras, siempre; si juegas solo, al pelear, y se esconde unos 20 segundos después. También con /alfa dps.
combate	combate.filasBanda	Filas en banda	En grupo salen las 5 de tu grupo. Tu fila siempre se ve.
combate	combate.opacidad	Opacidad de la ventana	10 segundos después de la pelea se atenúa más; al pasar el ratón vuelve.
combate	combate.filas	Cuántos en el top	En la ventana y aquí. Si no estás entre ellos, tu fila sale al final.
combate		Cuántos se anuncian	Anunciar escribe 3 líneas cortas en el chat de tu grupo o banda, solo cuando tú le das clic.
combate	combate.salDeAhi	«¡Sal de ahí!»	En instancias, si pisas fuego, veneno o algo que deja el jefe en el suelo: un aviso rojo breve. Si el juego oculta esos datos, se apaga solo.
combate	combate.salDeAhiSonido	Con sonido	
combate	combate.cuidarCura	¡Va por tu curandero!	Si tanqueas en grupo y un enemigo suelto ataca a quien cura, un aviso rojo breve en el centro para que lo jales de vuelta.
combate	combate.cuenta	La cuenta para jalar en grande	Cuando alguien lanza la cuenta del juego, un anuncio con quién la lanzó y cuánto falta.
combate	combate.jefes	Tiempos del jefe	Alfa aprende pelea a pelea cada cuánto lanza el jefe sus ataques y te dice «Próximo Aliento en ~15 s». La primera vez no dice nada.
combate	combate.efectos	Tus efectos a la vista	Tus venenos, maldiciones, escudos y curas que duran, con lo que les queda, en una fila chica.
combate	combate.efectosAviso	Avisar cuando uno se acaba	
combate	combate.paginaCompleta	Más ajustes	Avisos de reacción, la barra de golpe, jefes y mazmorras, misiones y el detalle de cada herramienta.
curacion		Curar y seleccionar	Cada clic que cura también selecciona a ese compañero, para seguir con otro poder, un buff o quitarle una maldición o un veneno.
curacion		+clic izquierdo	
curacion		+clic derecho	
curacion		+clic central	
curacion		+Mayús|clic izquierdo	
curacion		+Mayús|clic derecho	
curacion		+Ctrl|clic izquierdo	
curacion		+Ctrl|clic derecho	
curacion	curacion.mapaPorRama	Cambiar de mapa con tus talentos	Si guardaste un mapa de clics con otros talentos, al cambiarlos Alfa pone ese mapa solo (fuera de combate).
curacion		Usar también en los marcos de Blizzard	Abre la ventana de clic para lanzar de Blizzard para que armes ahí los mismos clics y cures igual en sus marcos de grupo (el juego no deja que un addon los copie).
curacion		El clic izquierdo solo selecciona	Para quien prefiere seleccionar con el izquierdo: la cura de ese clic pasa al botón central. Se vuelve a aplicar tu preajuste.
curacion	curacion.activo	Usar los marcos de Alfa	Tu grupo y tu banda con su vida, para curar con un clic. Se cambia fuera de combate.
curacion	curacion.solo	Verte a ti estando solo	Tu propio marco aparece aunque no estés en grupo, para curarte con un clic.
curacion	curacion.ocultarBlizzard	Ocultar los marcos de grupo de Blizzard	Para no ver dos veces a tu grupo. Se cambia fuera de combate.
curacion	curacion.ancho	Ancho	
curacion	curacion.alto	Alto	
curacion	curacion.porColumna	Compañeros por columna	Cuántos van en cada columna (o fila) antes de empezar otra. 5 es un grupo por columna.
curacion	curacion.crecer	Crecen hacia	
curacion	curacion.porTamano	Medidas según tu grupo	
curacion		Acomodo en banda	Cómo se ordena tu banda. Solo cambia la banda: solo y en grupo siguen igual.
curacion	curacion.orden	Orden	
curacion	curacion.porGrupos	En banda, un grupo por columna	Cada grupo de la banda en su propia columna (o fila), como en la ventana de banda. Con el orden por grupo.
curacion		Volver a su lugar	Pone los marcos donde estaban al instalar Alfa.
curacion		Color de la barra	Por clase: el color de la clase de cada uno, y dos de la misma clase con tonos distintos. Un solo color: el que tú elijas. Según la vida: verde, amarillo y rojo según lo que le queda.
curacion		Tu color	El color de todas las barras con «Un solo color», con el selector de colores del juego.
curacion	curacion.colorIntensidad	Intensidad	Qué tan vivo se ve el color de las barras.
curacion		Así se ven	Dos guerreros y un mago: llena, a media y baja (con el borde de «En peligro»).
curacion	curacion.recurso	Maná, furia o energía	Una barra delgada bajo la vida con el maná, la furia o la energía de cada uno, en su color.
curacion	curacion.entrantes	Curas que van llegando	Una franja verde clara muestra las curas que ya vienen en camino.
curacion	curacion.amenaza	Amenaza	Una línea roja arriba avisa cuando un enemigo va por ese compañero; si no es el tanque, su marco brilla en naranja por fuera.
curacion	curacion.disipar	Perjuicios que puedes quitar	El borde toma el color del perjuicio (magia, maldición, enfermedad o veneno) cuando tú lo puedes quitar.
curacion	curacion.tipoPerjuicio	Ícono del tipo de perjuicio	Arriba a la derecha, el ícono de magia, maldición, veneno o enfermedad. Al pasar el ratón te dice qué clic lo quita.
curacion	curacion.buffs	Le falta tu hechizo de apoyo	Un punto azul abajo a la derecha si a ese compañero le falta tu hechizo de apoyo (el que le das antes de pelear). Se revisa fuera de combate.
curacion	curacion.buffIcono	Ícono de quién no lo tiene	A la izquierda de tus marcos, tu hechizo de apoyo con cuántos no lo tienen; al pasar el ratón, quiénes. Fuera de combate.
curacion	curacion.tanque	Tanque en apuros	El marco del tanque late en rojo cuando le queda menos del 40 % de vida.
curacion	curacion.peligro	En peligro	Un borde rojo suave respira alrededor de quien baja del 35 % de vida, para verlo a la primera.
curacion	curacion.mana	Maná de los curanderos	Arriba de tus marcos, el maná de quienes curan en tu grupo. Se destaca al terminar cada pelea.
curacion	curacion.porcentaje	Porcentaje de vida	Muestra la vida en número, debajo del nombre.
curacion	curacion.alcance	Atenuar a quien está lejos	Si está fuera de tu alcance, su marco se ve más tenue.
curacion	curacion.descripcion	Detalle al pasar el ratón	El cuadro del jugador al pasar el ratón. En combate no sale, para no estorbar.
curacion	curacion.descripcionCombate	Cuadro corto en combate	En combate, solo lo que dice Alfa: con qué clic quitas el perjuicio de ese compañero. Sin el detalle del juego, para no estorbar.
curacion	curacion.listos	Lo que falta en «¿Listos?»	Cuando alguien pregunta «¿Listos?»: tu comida, munición, equipo y espacio, y a quién le falta un hechizo de apoyo, con un botón para dar el tuyo. También con /alfa curacion listos.
curacion	curacion.revivir	Faltan por revivir	Si sabes revivir, al terminar una pelea en grupo: quién quedó caído, con un botón para revivir a cada uno. El clic es tuyo.
curacion	curacion.manaAviso	Avisar si un curandero queda sin maná	Al terminar una pelea en grupo, si quien cura quedó bajo el 30 % de maná, un aviso para esperarlo antes de seguir.
curacion	curacion.recordarApoyo	Recordar tu hechizo de apoyo	Antes de pelear, si a alguien del grupo le falta tu hechizo de apoyo, un aviso con un botón para dárselo. Nunca en combate.
enciclopedia	lookup.altClick	Alt+clic en un objeto abre su ficha	En tus bolsas, el botín, el chat o cualquier enlace: Alt+clic abre la guía para conseguirlo o, si no hay, su ficha en la enciclopedia.
enciclopedia	enciclopedia.cuadro	Cuadro del objeto al pasar el ratón	Cuánto esperar con el ratón quieto antes de enseñarlo. Con Mayús lo ves al momento y comparado con tu equipo; con clic derecho, comparar y más.
mundo	mundo.estiloMapa	Estilo del mapa	Terreno: al acercarte se ve el suelo real del minimapa, con sus montañas, ríos y tonos. Clásico: solo el mapa pintado del juego.
mundo	mundo.teclaM	Abrir el mapa de Alfa con la tecla del mapa	La tecla del mapa (M) abre el de Alfa; en él, un botón te lleva al del juego. Apágalo y vuelve a abrir el del juego. También puedes darle su tecla en Opciones > Teclado > Alfa.
mundo	mundo.recordarVista	Al reabrir el mapa pronto, volver a donde lo dejé	Si lo cierras y lo vuelves a abrir antes de tres minutos, el mapa queda donde lo estabas mirando. Si no, se abre sobre ti.
mundo	mundo.botonMapa	Botones de Alfa en el mapa del juego	Junto a la lupa del mapa del juego: las capas, el modo limpio y «Mapa de Alfa» para cambiar al de Alfa.
mundo	mundo.marcarEnMapaJuego	Marcadores con Mayús+clic derecho en el mapa del juego	El clic derecho solo sigue alejando el mapa del juego, como siempre.
mundo	mundo.recibirMarcadores	Recibir marcadores de tu grupo	Lo que comparte alguien de tu grupo con Alfa llega a tus marcadores, con su nombre, y te avisa para seguirlo.
mundo	mundo.menuMapa	Capas en la lupa del mapa del juego	El menú de la lupa del mapa del juego tiene también todas las capas de Alfa.
mundo	maps.reveal	Cómo se ven las zonas sin descubrir	Ocultas como en el juego, reveladas, o reveladas con un tono más frío para saber dónde no has estado.
mundo	mundo.explorador	Modo explorador	En esta página, cuánto llevas descubierto de cada zona de tu continente y lo que te falta.
mundo	mundo.detalle	Más detalle al acercar el mapa	Dibuja el arte completo de cada zona recortado a su forma, cuando esta versión de Alfa trae esa forma. Sin ella el mapa sigue completo, solo más suave entre zona y zona.
mundo		Tu grupo	
mundo		Siguiente paso de la guía	
mundo		En los mapas	
mundo		En el minimapa	
mundo		Línea de la ruta	
mundo		Tu vuelo en el mapa	
mundo		Tu camino de hoy	Por dónde pasaste hoy en puntitos (tenues los de la mañana) y una huella donde empezaste. Ayer, apenas marcado, y los tramos que la flecha rodea porque te atoraste.
mundo		Dónde caíste hoy	Una calavera tenue donde caíste, con la hora y qué te tumbó. Las de otros días de la semana salen más chicas.
mundo		La distancia en el cuadro de los pines	
mundo		Pasos que siguen, numerados	Un pin pequeño con su número donde te llevan los próximos pasos.
mundo		La guía en el minimapa	
mundo		Ruta en el minimapa	
mundo		Misiones que puedes aceptar	Quien te da misiones que ya puedes tomar, del color de lo difícil que son: verde fácil, amarillo buena, naranja difícil y rojo peligrosa.
mundo		Dónde entregar	Un signo de interrogación sobre quien recibe una misión ya lista.
mundo		Objetivos de tus misiones	Zonas de enemigos, objetos y lugares de las misiones de tu registro.
mundo		Misiones en el minimapa	Los mismos marcadores de misiones en el minimapa.
mundo		Tesoros en el mapa	Cada cofre o tesoro conocido.
mundo		Raros en el minimapa	Los raros también en el minimapa.
mundo		Tesoros en el minimapa	Los tesoros también en el minimapa.
mundo		Peligros	Los élites y los raros de tu zona que te pueden ganar: en rojo los que te pasan por mucho. Se arman al abrir el mapa de Alfa.
mundo		Raros de tu zona	Los raros de tu zona: cada cuánto suelen volver, el que viste hace poco brilla y, si viste caer a uno, cuánto le falta.
mundo		Peligros rojos en el minimapa	Los élites que te pasan por 3 niveles o más, también en el minimapa: los 5 más cercanos, tenues.
mundo		Entradas de mazmorras	Cada entrada de mazmorra y banda con su rango de niveles. Clic: su página; Mayús+clic: la flecha te lleva.
mundo		Salidas de zona	Por dónde se pasa a otra zona (caminos, pasos, túneles y puertas), con una flecha hacia ella y su rango de niveles. Se ven al acercarte a una zona.
mundo		Barcos, zepelines y tranvía	Muelles y torres de zepelín, con a dónde van.
mundo		Portales	Los portales a pie que puedes usar, con a dónde llevan.
mundo		Puntos de vuelo	Los maestros de vuelo de tu facción y los neutrales: verdes si ya los conoces, ámbar con «?» si te falta descubrirlos. Clic: seguirlo con la flecha.
mundo		Vuelos que te faltan	Los maestros de vuelo de tu zona que todavía no conoces, resaltados. Clic: la flecha te lleva.
mundo		Posadas	Posaderos; se marca el de tu piedra de hogar.
mundo		Servicios	Los buzones, el banco, la casa de subastas y los establos de tu zona. Clic: la flecha te lleva.
mundo		Tus entrenadores	El entrenador de tu clase y los de tus oficios en tu zona. Clic: la flecha te lleva.
mundo		Comida, agua y reparación	Quien te vende comida y agua y quien te repara el equipo en tu zona. Clic: la flecha te lleva.
mundo		Iconos de viaje en el minimapa	Vuelos, barcos y posadas también en el minimapa.
mundo		Servicios en el minimapa	Los servicios también en el minimapa.
mundo		Zonas sin descubrir	
mundo		Por descubrir	Los rincones de tu zona que todavía no pisas, con la experiencia que da descubrirlos.
mundo		Niveles de zona	El rango de niveles de cada zona, con color según tu nivel.
mundo		Nombres de zona	El nombre de cada zona sobre el mapa de Alfa.
mundo		Coordenadas en el mapa	
mundo		Coordenadas en el minimapa	
mundo		Minería	
mundo		Hierbas	
mundo		Bancos de peces	
mundo		Tesoros	
mundo		Tu ruta de «Terminar mis misiones»	
mundo		Barcos y zepelines	Cada muelle con cuánto falta para que llegue.
mundo		Misiones de tu grupo	Dónde está lo que pide cada misión de tu grupo y quién la lleva.
mundo		La Jauría	
mundo		Entradas en el minimapa	La entrada de cada mazmorra en el minimapa, en verde las que ya hiciste. En los mapas, con «Entradas de mazmorras».
mundo		Instructores de pesca	Dónde aprender Pesca y sus rangos. Se llenan al abrir la guía de pesca.
mundo		Cañas y cebos	Quién vende cañas y cebos. Se llenan al abrir la guía de pesca.
recoleccion		Tipo	El tipo de nodos que une la ruta.
recoleccion	recoleccion.rutaRecurso	Recurso	Todos los de ese tipo, o solo uno (por ejemplo, solo cobre). Entre paréntesis, cuántos hay en tu zona.
recoleccion		Desuello	La zona con más criaturas que todavía te dan puntos, de tu facción y tu nivel. La flecha te lleva a donde hay más juntas.
recoleccion	recoleccion.mapa	En el mapa del mundo	Los nodos de la zona que miras, con su nombre, nivel y cuántas veces los recolectaste al pasar el ratón. Clic en uno: la flecha te lleva.
recoleccion	recoleccion.tamanoMapa	Tamaño en el mapa	
recoleccion	recoleccion.minimapa	En el minimapa	Los nodos que tienes cerca. El punto del rastreo del juego dice si ahora hay algo ahí.
recoleccion	recoleccion.tamanoMinimapa	Tamaño en el minimapa	
recoleccion	recoleccion.mineria	Minería	Filones y depósitos de mineral.
recoleccion	recoleccion.hierbas	Hierbas	Las plantas de herboristería.
recoleccion	recoleccion.pesca	Bancos de peces	Bancos y restos flotantes donde pescar.
recoleccion	recoleccion.tesoros	Tesoros	Cofres, baúles y almejas que se abren.
recoleccion	recoleccion.soloProfesiones	Ocultar lo de profesiones que no tienes	Sin Minería no ves filones; sin Herboristería, hierbas; sin Pesca, bancos. Los tesoros siempre se ven.
recoleccion	recoleccion.soloHabilidad	Solo lo que ya puedes recolectar	Esconde lo que pide más habilidad de la que tienes. Sin esto se ve gris y tenue.
recoleccion	recoleccion.avisoNuevo	Avisar al poder recolectar algo nuevo	Al subir Minería o Herboristería al nivel de otro recurso, o Desuello cuando tu zona de caza ya casi no da puntos, un aviso con «Llévame» a la zona que te conviene.
recoleccion	recoleccion.avisoHerramienta	Avisar si te falta el pico o el cuchillo	Si el juego no te deja minar o desollar por la herramienta, Alfa te dice qué falta y dónde se compra.
recoleccion	recoleccion.agrupar	Juntar nodos cercanos al alejar	Los nodos que se pisarían en pantalla van en un solo pin con su cantidad. Al acercar el mapa se separan.
recoleccion	recoleccion.base	Usar la base de datos incluida	Los nodos que trae Alfa. Sin esto solo ves los que tú descubriste.
recoleccion	recoleccion.recientes	Atenuar lo que recolectaste hace poco	Un nodo que recolectaste en los últimos minutos se ve tenue en el mapa y el minimapa (aún no vuelve), y su cuadro dice hace cuánto.
recoleccion	recoleccion.juntaRuta	Guiar los pasos de juntar con una ruta corta	Cuando tu guía pide juntar un mineral o una hierba, la flecha te lleva por las vetas más cercanas de una zona de tu nivel, empezando por la más cercana.
recoleccion		Lo que conoce Alfa	
recoleccion		Tu historial	Las sesiones, las zonas y los objetos de este personaje.
vista	vista.vineta	Viñeta	Las orillas de la pantalla un poco más oscuras.
vista	vista.grano	Grano de película	Un grano fino de cine sobre el mundo.
vista	vista.barras	Barras de cine	Para capturas y paseos. No da más FPS.
vista	vista.tinte	Tinte de color	La fuerza se cambia en la ventana, en Filtros.
vista		Quitar la niebla del horizonte	El paisaje lejano deja de perderse en la niebla espesa.
vista		Placas de mascotas enemigas	Fuera de combate; necesita las placas de enemigos encendidas.
vista		Placas de tótems enemigos	Fuera de combate; necesita las placas de enemigos encendidas.
vista	vista.reaplicar	Volver a poner mis valores al entrar	Alfa revisa lo que elegiste cuando el juego termina de cargar. Si los cambias en el menú del juego, se queda con lo nuevo.
bolsas		Dinero de toda la cuenta	La suma de lo que guardó Alfa de cada personaje (el tuyo, al día).
bolsas		Vista	Todo junto muestra cada casilla en su lugar; por categorías agrupa equipo, consumibles, misiones y materiales; por bolsa pone cada bolsa en su bloque.
bolsas	bolsas.tamIcono	Tamaño de las casillas	Qué tan grande se ve cada casilla.
bolsas	bolsas.columnas	Columnas	Cuántas casillas caben en cada fila.
bolsas	bolsas.barra	Barra de tus bolsas	Arriba de la ventana, cada bolsa equipada con su espacio: pasa el ratón para resaltar lo que lleva y arrastra otra bolsa para cambiarla.
bolsas	bolsas.llavero	Mostrar el llavero	Tus llaves junto a tus bolsas.
bolsas	bolsas.reemplazar	Usar las bolsas de Alfa	La B, Mayús+B, la tecla de cada bolsa y los comerciantes abren la ventana de Alfa. Apágalo para volver a las del juego.
bolsas	bolsas.banco	Usar el banco de Alfa	Al hablar con un banquero se abre el banco de Alfa, con depositar rápido. La primera visita de cada personaje muestra el del juego: así recibe su primera pestaña.
bolsas	bolsas.ordenar	Botón Ordenar	Junta los montones y acomoda tus objetos con un clic.
bolsas	bolsas.ordenarInverso	Ordenar de derecha a izquierda	Los objetos se juntan al final de tus bolsas en lugar de al principio.
bolsas		Cómo ordenar	Como el juego, o el orden de Alfa: por tipo (equipo, consumibles, materiales… y la chatarra al final), por calidad o por nombre.
bolsas	bolsas.ordenarCandado	No mover lo que tiene candado	Al ordenar, lo que tiene candado se queda en su casilla y lo demás se acomoda alrededor.
bolsas	bolsas.avisoLleno	Avisarme cuando se llenen	Al quedar pocas casillas, un aviso con lo primero que puedes soltar y una franja en tus bolsas con qué vender, qué conservar y a qué comerciante ir.
bolsas	bolsas.avisoLibres	Avisar cuando queden	Cuántas casillas libres quedan cuando Alfa te avisa (y sale el botón para hacer lugar).
bolsas	qol.bagSpace	Con el botón para hacer lugar	Junto al aviso, un botón con lo mismo que nombra el aviso para tirarlo con dos clics. Puedes ponerle tecla.
bolsas	qol.wearOffer	«Ponte esto» con el equipo mejor	Cuando te llega equipo mejor que lo que llevas puesto, un aviso con un botón para ponértelo (solo con tu clic y fuera de combate).
bolsas	bolsas.queGuardar	Sugerir qué guardar	En esta página, lo que te sirve más en el banco o con otro personaje: materiales de sus recetas, lo que piden sus misiones y equipo que tu clase no usa.
bolsas	bolsas.conjuntos	Conjuntos de equipo	Guarda lo que llevas puesto con un nombre (curar, daño, pesca…) y póntelo con un clic, fuera de combate.
bolsas	bolsas.barraConjuntos	Botones de tus conjuntos	Junto a la ventana de tu personaje, un botón por conjunto. En combate te cambia las armas al momento y lo demás al terminar. Clic derecho: ponértelo al salir de cada combate.
bolsas	bolsas.nivelPersonaje	Nivel y durabilidad en tu personaje	En la ventana de tu personaje y al inspeccionar a alguien: el nivel de objeto de cada pieza y, si se está gastando, cuánto le queda.
bolsas	bolsas.comparar	Comparar con lo que llevas	En el cuadro de cada pieza de equipo: lo que ganas y lo que pierdes contra lo que llevas puesto, con números.
bolsas	bolsas.buscarTodos	Buscar en todos tus personajes	En esta página, un buscador por las bolsas, bancos y equipo de todos tus personajes, con filtros de tipo, calidad y personaje.
bolsas	bolsas.acomodar	Botón «Acomodar»	En tus bolsas: con un comerciante vende tu chatarra; con un banquero guarda tus materiales. Con tu clic.
bolsas	bolsas.candado	Candado de objetos	Alt+clic derecho sobre un objeto de tus bolsas le pone o le quita el candado. Con candado no se borra, no se vende y nada de Alfa lo toca.
bolsas	bolsas.candadoAuto	Candado automático	Sin que hagas nada: lo épico y legendario, lo de misiones, tu piedra de hogar, lo de tus conjuntos de equipo, tus herramientas de oficio (caña, pico, martillo, cuchillo) y lo que te lleva de viaje.
bolsas	bolsas.candadoCuenta	Candados para toda la cuenta	Los candados que pongas valen también para tus otros personajes. Apagado, cada personaje tiene los suyos.
bolsas	bolsas.separarEpicos	«Separar»: lo épico con candado a la subasta	Con «Separar», lo épico que tiene candado también sale con el martillo si vale más en la subasta. El candado sigue: no se vende ni se borra.
bolsas	bolsas.sobra	Botón «Lo que me sobra»	En tus bolsas: lo que te sobra para venderlo de un clic con un comerciante o mandárselo a otro de tus personajes desde el buzón. Nunca toca lo que tiene candado.
bolsas	bolsas.marcaNivel	Nivel de objeto	El número abajo a la izquierda de cada pieza de equipo.
bolsas	bolsas.marcaCalidad	Borde de calidad	Un borde del color de la calidad: verde, azul, morado…
bolsas	bolsas.marcaChatarra	Chatarra	Una moneda sobre lo gris y lo que marcaste como chatarra.
bolsas	bolsas.marcaNuevos	Objetos nuevos	Brillan los objetos que acabas de conseguir, hasta que cierras las bolsas.
bolsas	bolsas.marcaMejora	Flecha de mejora	Una flecha verde en el equipo que es mejor que lo que llevas puesto, según tu clase y nivel.
bolsas	bolsas.atajos	Atajos a lo nuevo y a tus mejoras	En la búsqueda de tus bolsas, «3 nuevos» y «1 mejora»: un clic resalta solo eso.
bolsas		Objetos de misión	Brillo: un borde dorado que late y una insignia «!» (llena si el objeto empieza una misión). Marco fijo: el marco dorado del juego. Nada: sin marca.
bolsas	bolsas.cuadroConteo	Cuántos tienes, en el cuadro de cada objeto	Al pasar el ratón por un objeto: «Tienes 12 (Lobato: 7 en bolsas, Alt: 5 en banco)», con todos tus personajes.
comercio	comercio.tooltip	Consejo en el cuadro de los objetos	Al pasar el ratón sobre un objeto: su precio en la subasta, lo que paga el comerciante y qué te conviene.
comercio	comercio.tooltipDetalle	Con todo el detalle	Dos líneas: el precio en la subasta, lo que paga el comerciante y lo que conviene. Apagado, una sola línea; con Mayús ves el detalle.
comercio	comercio.boton	Barra de Alfa en la casa de subastas	El botón «Escanear con Alfa» bajo la ventana de la subasta.
comercio	comercio.busquedas	Aprender de tus búsquedas	Cuando buscas algo en la subasta, Alfa guarda el precio más bajo que ves.
comercio	comercio.gangas	Gangas en la subasta	Te señala lo que cuesta menos de lo que suele valer o lo que deja ganancia al desencantarlo. La compra siempre es tuya.
comercio	comercio.buscadosAviso	Avisar si lo de tu lista sale barato	Con la subasta abierta, un aviso cuando un material que te falta de tu lista cuesta por lo menos un 15 % menos de lo que suele valer.
comercio	comercio.buzonVence	Avisar de cartas que vencen	Al abrir el buzón, un aviso si una carta con objetos vence en menos de 3 días.
comercio	comercio.recompra	Avisar si vendes algo valioso	Si le vendes al comerciante algo azul o mejor, un aviso con «Recomprar» por si fue sin querer.
comercio	comercio.pila	Alt+clic compra una pila	En el comerciante, Alt+clic sobre algo compra una pila entera (lo que te alcance y lo que tenga).
comercio	comercio.reponer	Reponer lo de siempre en el comerciante	Al hablar con un comerciante que vende lo que tienes «siempre a la mano», un aviso con lo que falta y «Comprar». La compra es tu clic.
comercio	comercio.reponerLista	También lo que falta de tu lista de compras	Si ese comerciante vende un material que te falta de tu lista (el hilo, el fundente), también te lo ofrece.
comercio	comercio.reponerTope	Gastar como mucho por visita	«Comprar» nunca pasa de esto en cada visita a un comerciante. En 0, sin tope.
comercio	comercio.grises	Vender los grises y reparar con un clic	Si Alfa no lo hace solo al abrir (Calidad de vida > Mercaderes), un aviso con lo que hay y un botón: vende los grises, repara y te dice cuánto te quedó.
comercio	comercio.recetasAviso	Avisar de las recetas que buscas	Cuando una receta que anotaste sale en la subasta o con un comerciante. Anótala con /alfa comercio receta <enlace o nombre>.
comercio	comercio.reventa	Avisar si el comerciante vende barato	Si un comerciante vende algo que en la subasta vale mucho más (ya con la comisión), un aviso lo dice. La compra siempre es tuya.
comercio	comercio.subastas	Recordar tus subastas	Lo que tienes a la venta, lo vendido y cuándo vence, en esta página y en el cuadro de cada objeto. Se lee al abrir la casa de subastas.
comercio	comercio.buzonAlt	Mandar a tu alt desde el buzón	En la pestaña de enviar, un botón por cada lista: pone el nombre y adjunta lo de esa lista. El clic en «Enviar» es tuyo. Las listas: /alfa comercio alt.
comercio	comercio.buzonSugerir	Sugerir qué mandar a tus personajes	Sin armar listas: a cada personaje tuyo, lo que usan sus recetas (si tus recetas no lo usan).
comercio	comercio.vender	Ayuda al subastar	Al poner algo a la venta en la subasta: su precio sugerido, su historial de 14 días y un aviso si lo das muy barato.
comercio	comercio.precioBajo	Avisar si lo das más barato de	Cuánto por debajo de lo que vale tiene que estar tu precio para avisarte.
comercio	comercio.listaAviso	Avisar al juntar lo de tu lista	Un aviso cuando juntas todo lo de un material o la lista entera.
comercio	comercio.listaCuenta	Contar lo de tus otros personajes	Lo que ya tienen en sus bolsas y su banco no sale como «falta», y cada material dice quién lo tiene.
comercio	comercio.avisoVerde	Avisar cuando una receta pasa a verde	Mientras subes un oficio, un aviso cuando la receta que haces ya solo da puntos a veces, y cuál sigue.
comercio	comercio.semana	Tu semana en la subasta	Lo que vendiste y compraste estos 7 días, en esta página. Se anota al tomar las cartas de la subasta del buzón. También: /alfa comercio semana.
comercio	comercio.fabricar	Qué fabricar con lo que tienes	En tus recetas que dejan ganancia, primero las que ya puedes hacer con lo que llevas, y cuánto ganarías haciéndolas todas.
comercio	comercio.comision	Comisión de la subasta	Lo que se queda la subasta de cada venta. Suele ser 5 % en la de tu facción y 15 % en la neutral. Es un estimado.
comercio	comercio.desencantar	Considerar desencantar	«Siempre» sirve si un amigo encantador te ayuda. Las tablas de desencantar son estimadas.
comercio	comercio.diasViejo	Avisar cuando los precios tengan más de	Los precios cambian: después de estos días Alfa te recuerda escanear otra vez.
comercio		Borrar los precios de este reino	Se borran los precios guardados de la subasta de este reino y facción. Tus recetas se quedan.
lya	lya.mostrar	Mostrar a Lya	Tu loba compañera: te da consejos y ánimo. También con /alfa lya.
lya	lya.tamano	Tamaño	Qué tan grande se ve Lya.
lya	lya.bloqueado	Bloquear su lugar	Para no moverla sin querer. Sin bloquear, arrástrala a donde quieras.
lya	lya.frecuencia	Cuánto habla Lya	Lo importante: al caer, al subir de nivel, tus logros y lo que tú le pidas.
lya	lya.minutos	Minutos entre consejos	Lo menos que espera Lya entre un consejo y otro. Lo importante no espera.
lya	lya.calmaNuevos	Más tranquila con personajes nuevos	Hasta el nivel 10, en tu primera hora de juego Lya habla mucho menos: hay mucho que aprender y no quiere abrumarte. Lo importante te lo dice igual.
lya	lya.sonido	Sonido suave	Un clic bajito cuando Lya te dice algo.
lya	lya.letra	Tamaño de su letra	Qué tan grande escribe Lya en su globo. También con clic derecho sobre ella.
lya	lya.compacto	Globo compacto	El globo de Lya en una sola línea, con sus botones. Pasa el ratón encima para leerlo completo.
lya	lya.mazmorras	Lya en las mazmorras	Al entrar a una mazmorra, Lya te da un consejo corto y un botón para verla. Nunca en combate.
lya	lya.avisos	Lya te dice los avisos	Los avisos pequeños de Alfa los dice Lya en su globo, con su botón, en vez de salir arriba. Si está oculta o en combate, salen como siempre.
lya	lya.aullidoMision	Aullar al completar una misión	Un aullido corto cada vez que entregas una misión. Viene apagado.
lya	lya.aullarGrupo	Aullar con tu grupo	Cuando alguien de tu grupo sube de nivel, Lya aúlla, lo felicita y te deja felicitarlo en el chat con un clic.
lya	lya.brincoLlegar	Brincar al llegar	Cuando llegas a donde apunta la flecha, Lya da un brinco de gusto. Sin palabras ni sonido.
lya		Consejos vistos	Cada frase sale tres veces como mucho. Con esto vuelven a salir desde el principio.
lya	lya.historias	Lya cuenta historias	Siempre: la historia de cada misión y un dato de cada zona nueva. A veces: solo de las que tomas sin leer. Solo si le pido: clic derecho, «Cuéntame algo de aquí». Las historias se guardan igual.
lya	lya.minutosHistoria	Minutos entre historias	Lo menos que espera Lya entre una historia y otra. Nunca en combate ni en mazmorras.
lya	lya.epilogo	El final de cada misión	Al entregar una misión, Lya te ofrece contarte cómo terminó.
lya		Tus historias	Todas las misiones que Lya te guardó, por zona, con su historia completa. También con /alfa historias.
lya	lya.historia	Tu historia	Lya apunta tus pasos grandes (tu primera mazmorra, tus niveles, tu primera montura…) y festeja cada página nueva.
lya	lya.finMazmorra	Al salir de una mazmorra	Lya te cuenta cuánto tardaron, cuántas veces caíste y lo mejor que sacaste.
lya	lya.oficios	Tus oficios	Cuando un oficio llega al tope de su rango, Lya te dice que ya puedes aprender el siguiente y dónde está tu instructor.
lya	lya.aprende	Lya aprende	Si cierras tres veces el mismo tipo de consejo, Lya te pregunta si ya no quieres que te lo diga.
lya	lya.muerte	Cuando caes	Como espíritu, Lya te dice a cuánto está tu cuerpo, lo que cuesta el ángel a tu nivel y qué conviene. La flecha te lleva.
lya	lya.momento	La hora, la fiesta y el lugar	Lya platica según la hora del día, las fiestas de Azeroth y la zona donde andas.
lya	lya.clase	Lya te enseña tu clase	Cuando aprendes un hechizo importante de tu clase, Lya te dice para qué sirve y cuándo usarlo.
lya	lya.animo	Su ánimo	Lya tiene días: contenta al subir de nivel, cansada de noche, preocupada si caes seguido. Se le nota en cómo se mueve.
lya	lya.descanso	Tu descanso	Lya te dice cuando traes descanso para aprovecharlo, y cuando se acaba, la posada más cercana.
lya	lya.jefes	Un consejo por jefe	En una mazmorra, antes de cada jefe, Lya te dice cuál sigue y qué cuidar en tu papel. Nunca en combate.
lya	lya.logros	Tus logros de Alfa	Logros propios de Alfa, no los del juego: misiones, días de caza, mazmorras, salchichas y más. Lya festeja cada uno.
lya	lya.foco	Modo foco	En mazmorras y en combate Lya se hace chiquita, se calla y no estorba tus clics. Al terminar vuelve.
lya	lya.manada	Las Lyas de tu grupo	Si alguien de tu grupo también trae Alfa, sus Lyas se saludan y a veces platican. Poquito y nunca en combate.
lya	lya.misionVoz	Tus misiones en su voz	Al tomar una misión, de vez en cuando Lya te da un consejito suyo. Lo que hay que hacer ya lo dice tu guía.
lya	lya.mascota	Lya y tu mascota	Lya saluda a tu mascota y, si eres cazador, te avisa cuando tiene hambre o está triste.
lya	lya.retos	Retos de la semana	Cada lunes, tres retos chiquitos con su salchicha de premio. Tu avance sale arriba, en esta página.
lya	lya.cumple	Cumpleaños	Cada año, el día que empezaron a cazar juntos, Lya lo festeja. Y también el cumpleaños de Alfa.
lya		Todos los que callaste	Lya vuelve a decirte todos esos consejos.
pesca	pesca.activo	Usar la pesca de Alfa	Apágalo si no quieres que Alfa toque tus teclas, tu equipo ni tus ajustes al pescar.
pesca	tecla	Tecla del modo pesca	Con el modo pesca abierto, esta tecla lo hace todo: equipo, cebo, lanzar y recoger. Al cerrarlo vuelve a ser la de siempre.
pesca	pesca.saltoMayus	Mayús+Espacio sigue saltando	Con la tecla en Espacio, Mayús+Espacio salta mientras el modo está abierto.
pesca	pesca.saltarAlMoverse	Al moverte, la tecla vuelve a la normal	Mientras caminas o corres, tu tecla hace lo de siempre (con Espacio, saltar).
pesca	teclaRelanzar	Tecla para volver a lanzar	Suelta el lanzamiento de ahora y lanza otra vez, sin poner equipo ni cebo.
pesca	pesca.abrirConCana	Abrir el modo al ponerte una caña	
pesca	pesca.cerrarAlMontar	Cerrar el modo al montar	
pesca		Tecla fija para pescar	Funciona también fuera del modo pesca. Está en el menú de atajos del juego, en Alfa.
pesca		Tecla para abrir o cerrar el modo	
pesca	pesca.prepararEquipo	Ponerme el equipo de pesca	Tu tecla primero te pone la mejor caña y lo que tengas con bonificación de pesca (sombrero, guantes, botas, abalorios).
pesca	pesca.prepararCebo	Poner el cebo	Si tu caña no tiene cebo, tu tecla pone el mejor que tengas (o el que prefieras) antes de lanzar.
pesca	pesca.ceboPreferido	Cebo preferido	
pesca	pesca.restaurarEquipo	Volver a mi equipo al cerrar el modo	Alfa recuerda lo que llevabas antes de ponerte lo de pesca y te lo vuelve a poner.
pesca		Tecla para volver a tus armas	Como la espada de la barra: en combate te pone tus armas; fuera de combate, todo tu equipo, y cierra el modo pesca.
pesca	pesca.avisoPelear	Avisar si te atacan con la caña	Al entrar en combate con la caña puesta, un aviso breve con cómo volver a tus armas.
pesca		Avanzado	Las ranuras que tu tecla nunca cambia: cabeza, manos, pies, abalorios y las demás.
pesca	pesca.previa	Preguntar antes de pescar	Al abrir el modo pesca, un cuadro para elegir tu caña, tu cebo y cómo quieres la barra. Si tienes una sola caña y ningún cebo, no sale.
pesca		Antes de pescar	Ábrelo ahora, aunque le hayas dicho que no vuelva a preguntar.
pesca	pesca.avisoNivel	Avisar al subir de nivel de pescador	Tu nivel de pescador de Alfa sube con cada captura; más con lo raro, lo nuevo, tus récords y los bancos de peces.
pesca	pesca.pestanasTodas	Todas las pestañas a la vista	En la ventana de pesca. Apagado se ven Diario, Pescador, Guía y Cocina, y lo demás en «Más».
pesca	pesca.avisoSemana	Avisar del pez de la semana en su zona	Al llegar a una zona donde sale el pez de la semana, un aviso breve con cuánto llevas. Una vez por zona y por semana.
pesca	pesca.jauria	Compartir en la tabla de La Jauría	Tu nivel de pescador y tus récords, solo con tu hermandad (y solo los de tu facción los ven). Nada va a canales públicos.
pesca	pesca.barra	Mostrar la barra en el modo pesca	
pesca	pesca.barraVertical	Barra vertical	
pesca	pesca.barraEscala	Tamaño de la barra	
pesca	pesca.barraPlegar	Plegarla sola	Sin el ratón encima, la barra guarda sus botones y deja solo lo que pasa.
pesca	pesca.vistaMinima	Vista mínima al lanzar	Mientras el corcho está en el agua, una línea fina con el tiempo, tu habilidad y lo último que sacaste.
pesca	pesca.resumen	Aviso con lo que sacas	
pesca	pesca.resumenCerrar	Resumen al cerrar el modo	Al cerrar el modo pesca, cuánto sacaste mientras estuvo abierto.
pesca	pesca.consejos	Consejos mientras pescas	Cuando se acaba tu cebo y no te queda otro, o cuando llegas al tope de tu rango de Pesca.
pesca	pesca.ceboRecordar	Recordar el cebo al acabarse	Si te queda otro cebo, un aviso con el botón para ponerlo. Tu tecla de pesca también lo pone.
pesca	pesca.avisoEventos	Avisar del concurso y los peces de horario	15 minutos antes del concurso de pesca, y cuando llegas a donde pica un pez a su hora (según lo que has pescado).
pesca	pesca.metaDia	Meta de pesca del día	Cada día una meta chiquita (peces nuevos, capturas o bancos) en tu ventana de metas. Lya festeja cuando la cumples.
pesca	pesca.metasVentana	Ventana de metas	Con el modo pesca abierto y alguna meta, la ventanita de metas se ve sola.
pesca	pesca.ocultarUI	Ocultar la interfaz al pescar	Mientras pescas se ve solo el mundo y la barra de pesca. Nunca en combate: al empezar uno, todo vuelve.
pesca	pesca.uiMinimapa	Dejar el minimapa	
pesca	pesca.uiChat	Dejar el chat	
pesca	pesca.sonido	Subir el sonido al pescar	Sube los efectos y baja la música y el ambiente para que oigas el chapoteo. Al terminar, todo vuelve a como estaba.
pesca	pesca.volumen	Volumen de los efectos	
pesca	pesca.musica	Música mientras pescas	
pesca	pesca.ambiente	Ambiente mientras pescas	
pesca	pesca.sonidoFondo	Sonido con el juego en segundo plano	Mientras pescas, el juego se sigue oyendo aunque estés en otra ventana.
pesca	pesca.alertas	Avisos con sonido	Sonidos suaves del juego: nada de voces ni sonidos repetidos.
pesca	pesca.alertaSonido	Sonido de los avisos	
pesca	pesca.alertaCaptura	Al sacar algo	
pesca	pesca.alertaEscape	Cuando se escapa	
pesca	pesca.alertaInactivo	Si te quedas sin lanzar	Con el modo pesca abierto, un aviso suave para volver a lanzar.
pesca	pesca.inactivoSeg	Después de	
pesca	pesca.autobotin	Recoger todo lo que pesques	Toma el botín de la pesca enseguida, aunque tengas apagado el botín automático del juego.
pesca	pesca.ocultarNombres	Ocultar nombres al pescar	Esconde las placas y los nombres de los PNJ mientras pescas (los enemigos hostiles conservan su nombre), para ver y tocar mejor el corcho.
pesca	pesca.iconoCorcho	Ícono sobre el corcho	Muestra un ícono encima del corcho: así sabes que tu tecla lo va a recoger.
pesca	pesca.dobleClic	Doble clic derecho para lanzar	Haz doble clic derecho en el mundo para lanzar la caña, sin usar la tecla. Nunca en combate ni en vuelo.
pesca	pesca.velocidad	Rapidez del doble clic	Tiempo máximo entre los dos clics. Súbelo si tus dobles clics no lanzan.
pesca	pesca.montado	También en montura	
pesca	pesca.relanzar	Doble clic mientras pescas vuelve a lanzar	Encendido: el doble clic mientras pescas lanza de nuevo y, con Mayús, Ctrl o Alt, recoge. Apagado: al revés.
pesca		Empezar otra sesión	La de ahora pasa a tus sesiones anteriores.
pesca		Borrar todo el registro	Sesiones, diario, logros y metas de este personaje. No se puede deshacer.
comodidades	comodidades.minimapa	Mejorar el minimapa	Enciende los cambios de abajo; cada uno se puede apagar por separado. Algunos addons acomodan sus botones al cuadrado la próxima vez que entres al juego.
comodidades	comodidades.minimapaCuadrado	Minimapa cuadrado	El minimapa pasa de redondo a cuadrado, con un borde fino. No se recomienda junto con girar el minimapa.
comodidades	comodidades.minimapaBotones	Ocultar los botones de addons	Los botones de otros addons alrededor del minimapa solo aparecen al pasar el ratón por encima. El de Alfa siempre queda a la vista.
comodidades	comodidades.minimapaMenu	Ocultar el menú de addons	El botón con el número de addons en la esquina del minimapa solo aparece al pasar el ratón por encima, como los demás botones.
comodidades	comodidades.minimapaEstilo	Dar al minimapa el estilo de Alfa	El borde del minimapa, redondo o cuadrado («Minimapa cuadrado», arriba), y la barra con la zona y la hora toman el estilo que elijas, como la ventana del mapa. Al apagarlo vuelve el de siempre.
comodidades	comodidades.minimapaEstiloTema	Estilo	«Igual que Alfa» sigue el estilo de Ajustes > Apariencia y cambia con él.
comodidades	comodidades.minimapaCabecera	Barra de la zona con el estilo	La barra con el nombre de la zona y la hora toma los colores y la letra del estilo. Los botones de rastreo, calendario y correo quedan como siempre.
comodidades	comodidades.chatHora	La hora en cada línea	Cada mensaje de tu chat empieza con la hora a la que llegó. Solo lo ves tú.
comodidades	comodidades.chatClase	Nombres con el color de su clase	En tu chat, el nombre de cada jugador sale del color de su clase. Al apagarlo vuelve como lo tenías.
comodidades	comodidades.chatCopiar	Copiar del chat	Las direcciones (http, www, discord.gg) se vuelven un enlace: un clic abre un cuadro para copiarla. Otro botón copia las últimas líneas del chat (/alfa copiar). Nada se envía.
comodidades		Susurros a la vista	Guarda tus susurros por persona para leerlos después (/alfa susurros). Solo en tu computadora; Alfa nunca responde por ti.
comodidades		Sonido al llegarte uno	Un sonido de Alfa, distinto al del juego, cuando alguien te susurra (una vez cada pocos segundos por persona).
comodidades		Filtro de spam	La venta de oro no sale en tu chat. Nunca se filtra a tus amigos, tu hermandad ni tu grupo. Lo escondido se puede ver (/alfa filtrado).
comodidades	comodidades.spamRepetidos	También los mensajes repetidos	En los canales, la misma persona con el mismo mensaje en menos de un minuto sale una sola vez.
comodidades	comodidades.chatFlechas	Lo que escribiste antes, con las flechas	Mientras escribes en el chat, la flecha hacia arriba trae lo último que escribiste (sin Alt), y las de los lados mueven el cursor en vez de girar a tu personaje.
comodidades	comodidades.copiarNombre	«Copiar el nombre» en el clic derecho	Clic derecho en un jugador (su retrato, su nombre en el chat, tu grupo o tu hermandad) y «Copiar el nombre»: te lo deja listo para pegar, con todo y acentos.
comodidades		Una pestaña solo para tu grupo	La primera vez que entras a un grupo, Alfa te ofrece una pestaña del chat solo con lo que dice tu grupo. General sigue igual. El botón abre otras: hermandad, susurros, botín o a tu manera.
comodidades	comodidades.pestanaSinLeer	Un número en la pestaña que no ves	Si tu grupo o tu hermandad escribe en una pestaña que no estás viendo, sale sobre ella cuántos mensajes llegaron. Se borra al abrirla.
comodidades	comodidades.conexiones	Quién se conecta y dónde anda	Cuando un amigo o alguien de tu hermandad se conecta, la línea de tu chat dice también su clase, su nivel, su zona y la nota que le pusiste.
comodidades	comodidades.conexionesInvitar	Con «Invitar» a un clic	Al final de esa línea, «[Invitar]»: un clic y le llega la invitación a tu grupo.
comodidades	comodidades.invitarSusurro	Invitar a quien te pide «inv»	Si un amigo o alguien de tu hermandad te susurra solo «inv» (o «invítame», «invite»…), Alfa lo invita a tu grupo. No le contesta nada; en tu chat te dice lo que hizo.
comodidades	comodidades.invitarSusurroTodos	También a quien no conoces	Invita a cualquiera que te pida «inv», no solo a tus amigos y tu hermandad. Útil cuando armas grupo en el canal.
comodidades	comodidades.susurrosPendientes	Lo que te escribieron mientras peleabas	Si te susurran en plena pelea o mientras estás ausente, al terminar un aviso te dice quién y qué, con «Responder» a un clic (lo envías tú).
comodidades		Mostrar la barra de información	Una franja chica con tus cuadros por segundo, latencia, oro de la sesión, durabilidad, bolsas, experiencia por hora y la hora. Un clic en cada dato abre su página. Arrástrala a donde quieras.
comodidades	comodidades.cuadro	Mejorar el cuadro de información	Enciende los cambios de abajo en el cuadro que sale al pasar el ratón por un personaje o criatura.
comodidades	comodidades.cuadroObjetivo	Mostrar a quién apunta	Agrega una línea con el objetivo de esa unidad; si te tiene a ti, lo dice.
comodidades	comodidades.cuadroAmigo	Mostrar si es tu amigo	Para tus amigos, «Tu amigo» y la nota que le pusiste; también para tus amigos de Battle.net.
comodidades	comodidades.cuadroRango	Mostrar el rango de tu hermandad	Para alguien de tu hermandad, agrega su rango.
comodidades	comodidades.cuadroCombate	Ocultarlo en combate	En combate no aparece el cuadro de los personajes y criaturas del mundo (el de los marcos sí).
comodidades	comodidades.cuadroShift	Mostrarlo con Mayús	Con el cuadro oculto en combate, mantén presionado Mayús para verlo.
comodidades	comodidades.cuadroID	Ver el ID con Mayús	Con Mayús presionada, el cuadro de un objeto, hechizo, PNJ o misión dice su número (ID), útil para reportar un error.
comodidades	comodidades.cuadroIDSiempre	Verlo siempre	El ID sale siempre, sin presionar Mayús.
comodidades	comodidades.cuadroTodo	Ver siempre todas las líneas de Alfa	Alfa pone en el cuadro de un objeto o una criatura sus dos líneas más útiles y, con Mayús presionada, todas. Enciéndelo para verlas siempre todas.
comodidades	comodidades.colores	Colores de clase en los marcos	Pinta del color de la clase el fondo del nombre en tu marco y en el del objetivo cuando es un jugador.
comodidades	comodidades.coloresJugador	En tu marco	Un fondo del color de tu clase bajo tu nombre.
comodidades	comodidades.coloresObjetivo	En el marco del objetivo	Si tu objetivo es un jugador, su fondo toma el color de su clase en lugar del de su reacción.
comodidades	comodidades.barrasGrifos	Grifos	Los grifos (o dragones) a los lados de la barra principal. «Del color del estilo» necesita el estilo de las barras; «Ocultos» funciona siempre.
comodidades	comodidades.barraForma	Avisar si la barra de una forma está vacía	Al cambiar de forma o de actitud, el juego usa otra barra. Si está vacía, Alfa te avisa una vez y puede llenarla con sus habilidades, fuera de combate y sin tocar lo que ya tienes.
comodidades	comodidades.recargas	Números en las recargas	Sobre cada botón de tus barras que espera su recarga, cuánto le falta en grande. Usa los números del juego con la letra de Alfa, así siguen en mazmorras.
comodidades	comodidades.recargasColor	Color según lo que falta	Amarillo los últimos 10 segundos y rojo los últimos 3.
comodidades	comodidades.recargasDestello	Destello al quedar lista	El botón brilla un momento cuando la habilidad vuelve a estar lista (no con la recarga global).
comodidades	comodidades.cursor	Un círculo en el cursor	Un aro alrededor del cursor para no perderlo de vista. No estorba tus clics.
comodidades	comodidades.cursorCuando	Cuándo se ve	Todo el tiempo, solo mientras peleas o solo dentro de mazmorras y bandas.
comodidades	comodidades.cursorTam	Tamaño del círculo	Agranda o achica el círculo y sus aros.
comodidades	comodidades.cursorOpacidad	Opacidad del círculo	Qué tanto se ve sobre el juego.
comodidades	comodidades.cursorGlobal	Aro de la recarga global	Un aro por dentro que se vacía: al terminar puedes usar la siguiente habilidad.
comodidades	comodidades.cursorLanzar	Aro de lo que lanzas	Un aro por fuera que se llena mientras lanzas un hechizo y se vacía mientras lo canalizas.
comodidades	comodidades.chat	Dar al chat el estilo de Alfa	Las ventanas de chat, sus pestañas y la caja para escribir toman el estilo que elijas abajo y cambian con él. Al apagarlo vuelve el chat de siempre, al momento.
comodidades	comodidades.chatEstilo	Estilo	«Igual que Alfa» sigue el estilo de Ajustes > Apariencia y cambia con él.
comodidades	comodidades.chatOpacidad	Opacidad del fondo	Cuánto se ve el fondo de las ventanas de chat; en cero solo queda el borde.
comodidades	comodidades.chatPestanas	Pestañas con el estilo	Las pestañas toman la letra y los colores del estilo; la elegida lleva la línea de acento. En Clásico WoW quedan las del juego.
comodidades	comodidades.chatEscribir	Caja para escribir con el estilo	La caja donde escribes toma el estilo, con el borde de acento mientras escribes. En Clásico WoW queda la del juego.
comodidades	comodidades.chatLetra	Letra del estilo	El chat usa la letra de Alfa (la de Ajustes > Apariencia). El tamaño se sigue cambiando en el menú de la pestaña.
comodidades	comodidades.chatBotones	Ocultar los botones del chat	Quita la columna de botones junto al chat (menú, canales y voz). Los comandos como /s, /g o /canal siguen igual.
comodidades	comodidades.barras	Dar a las barras el estilo de Alfa	La barra de acción, las barras extra, la de experiencia, el menú y las bolsas toman el estilo que elijas. Solo cambia su aspecto, fuera de combate; al apagarlo vuelven las del juego.
comodidades	comodidades.barrasEstilo	Estilo	«Igual que Alfa» sigue el estilo de Ajustes > Apariencia y cambia con él.
comodidades	comodidades.barrasBotones	Botones con el estilo	Cada botón de acción con el borde y el fondo del estilo, el ícono cuadrado y la letra de Alfa en la tecla y la cuenta.
comodidades	comodidades.barrasExperiencia	Experiencia y reputación	El marco de las barras de experiencia y reputación; el relleno conserva sus colores.
comodidades	comodidades.barrasMenu	Menú y bolsas	El marco del menú del juego y de las bolsas, abajo a la derecha.
comodidades	comodidades.silenciarErrores	Voces de error	Tu personaje deja de decir "No tengo suficiente maná", "Eso todavía no está listo" y parecidas. El texto rojo sigue.
comodidades	comodidades.silenciarDialogos	Saludos y diálogos de los PNJ	Los PNJ dejan de hablar al saludarte o al darte misiones. También calla las voces de error.
comodidades	comodidades.silenciarMascotas	Sonidos de mascotas	Calla los ruidos de las mascotas, como el bostezo de los gatos de cazador.
comodidades	comodidades.silenciarGestos	Sonidos de gestos	Calla las voces de /bailar, /reír, /aplaudir y otros gestos.
comodidades		Tu lista de sonidos	Para quien sabe el número de un sonido del juego: /alfa silenciar <número> lo calla y /alfa silenciar quitar <número> lo devuelve.
comodidades	comodidades.camara	Alejar más la cámara	Lleva al máximo la distancia de la cámara (la de Opciones > Controles). Al apagarlo vuelve la que tenías.
comodidades	comodidades.probador	Mejorar el probador	Enciende los cambios de abajo en el probador (Ctrl + clic en un objeto).
comodidades	comodidades.probadorBotones	Botones de objetos	A los lados del modelo, un botón por ranura: un clic oculta esa pieza y otro la vuelve a poner.
comodidades	comodidades.probadorAnimacion	Control de animación	Abajo del modelo, elige lo que hace tu personaje (caminar, bailar, saludar…) y páusalo.
comodidades	comodidades.vueloParada	Mostrar la siguiente parada	En un vuelo con escalas, el temporizador marca cada una en su línea y debajo dice cuál sigue y cuánto falta para llegar. Necesita el temporizador de vuelo encendido.
bienvenida		Estilo de Alfa	Alfa
bienvenida	nucleo.letraGrande	Letra más grande	Todo el texto de Alfa, un poco más grande.
bienvenida	bienvenida.modo	Cómo ves Alfa	Sencillo: todo el menú, con menos ajustes y menos avisos. Completo: todo a la vista.
bienvenida	nucleo.sonidos	Sonidos de Alfa	Cada aviso suena suave según su tipo. Con «Solo los importantes», lo demás sale callado.
bienvenida	lya.mostrar	Que Lya te acompañe	Apagada, descansa hasta que la llames.
bienvenida	bienvenida.anuncios	Anuncios animados	Zonas, barcos, raros y mazmorras, en grande.
bienvenida		Reportar un error, una mejora o un comentario	Le llega directo al desarrollador de Alfa.
bienvenida		Más ajustes	Los avisos, la letra, la pantalla, tus atajos, tus copias y la ayuda, por tema.
bienvenida		¿Cuánto ruido?	Tranquilo (como viene): solo lo urgente, lo que pides y lo que es ahora o nunca. Normal: también los avisos de cada día. Todo: además los avisos al entrar y la plática de Lya. Lo puedes deshacer.
bienvenida		Alfa ahora habla menos	¿Lo quieres como lo tenías antes de actualizar?
bienvenida		Cosa por cosa	El aullido, el lobo que te recibe, los anuncios de las zonas y qué partes de Alfa te avisan.
bienvenida	bienvenida.aullido	Aullido al abrir Alfa	Un aullido de lobo, del propio juego, la primera vez que abres Alfa en cada sesión.
bienvenida	bienvenida.introSiempre	El lobo te recibe al entrar	La intro del lobo y la luna te da la bienvenida al entrar al juego. Un clic o Esc la saltan.
bienvenida	bienvenida.introCada	Cuándo te recibe	
bienvenida	nucleo.ligero	Modo ligero	Lo que Alfa revisa en segundo plano va a la mitad de velocidad, Lya se anima más despacio y los anuncios salen como tarjeta. En «Automático» entra solo si tu juego va lento varios minutos (menos de unos 25 cuadros por segundo) y sale solo al recuperarse; un límite de cuadros que tú pusiste no cuenta.
bienvenida		Escuchar el aullido	Suena ahora, aunque el aullido esté apagado.
bienvenida		No molestar	Con /alfa calma, Alfa no te avisa nada que no sea urgente por 30 min, 1 h o la sesión. También respeta el /dnd del juego. Lo callado queda en tus avisos (la campanita).
bienvenida	nucleo.callarRepetidos	Callar lo que se repite	
bienvenida		Avisos callados	Los que se callaron en esta sesión por repetirse.
bienvenida		Ruta	
bienvenida		Inicio	
bienvenida		Lya	
bienvenida		La Jauría	
bienvenida		Mundo	
bienvenida		Mazmorras	
bienvenida		Combate	
bienvenida		Curación	
bienvenida		Bolsas	
bienvenida		Comercio	
bienvenida		Oficios	
bienvenida		Pesca	
bienvenida		Recolección	
bienvenida		Talentos	
bienvenida		Enciclopedia	
bienvenida		Ayudas automáticas	
bienvenida		Alfa	
bienvenida		Errores de Alfa	Cuando Alfa atrapa un error suyo, un aviso chico te ofrece reportarlo. Nunca en combate.
bienvenida	nucleo.altoContraste	Alto contraste	Texto blanco, fondos opacos y bordes marcados en todas las ventanas de Alfa, en cualquier estilo. Se suma a la letra grande y a los colores para daltonismo.
bienvenida	nucleo.daltonico	Colores para daltonismo	Lo bueno en azul, los avisos en amarillo y el peligro en naranja, y los perjuicios con colores que se distinguen sin el rojo y el verde.
bienvenida	nucleo.ayudaTecla	«¿Qué es esto?»	Deja esta tecla abajo y pasa el ratón por cualquier cosa de Alfa: te digo para qué sirve.
bienvenida	nucleo.escalaVentanas	Tamaño de las ventanas de Alfa	Agranda o achica las ventanas de Alfa enteras, aparte de la escala del juego. La ventana principal de Alfa tiene la suya en Apariencia.
bienvenida		El tamaño de cada ventana	Con Ctrl apretado, mueve la rueda del ratón sobre la barra de arriba de una ventana de Alfa: solo esa crece o se achica, y lo recuerda. Ctrl + clic derecho la regresa.
bienvenida	nucleo.voz	Leer en voz alta lo importante	Los avisos importantes de Alfa (bolsas llenas, equipo roto, te atacan) los lee la voz del juego. La voz y su idioma se eligen en las opciones de accesibilidad del juego.
bienvenida		Probar la voz	Escucha cómo suena, aunque esté apagada.
bienvenida	nucleo.temporada	Adornos de temporada	En Noche de Brujas, Fiesta de Invierno, Amor en el aire y el Fuego del Solsticio, un detalle chiquito de la fiesta en cada ventana de Alfa.
bienvenida	nucleo.bando	Temática de tu bando	
bienvenida		Así se ven los dos bandos	La Horda en rojo sangre, bronce, hierro y madera; la Alianza en azul real, oro, plata y piedra.
bienvenida	bienvenida.primeraVez	Para qué sirve cada página	La primera vez que abres una página, una línea abajo te dice para qué sirve, con «Enséñame» para un recorrido de 3 pasos.
bienvenida	bienvenida.aprendiz	Modo aprendiz	La primera vez que sale cada aviso, Lya te cuenta de dónde viene y dónde se apaga.
bienvenida		Modo ayuda	Sin tener una tecla abajo: lo prendes o lo apagas con su atajo, o aquí.
bienvenida		Mueve lo de Alfa con el ratón	La flecha y sus placas, tu guía, los avisos, los anuncios, Lya, la pesca, Combate, Curación y más: los arrastras a donde quieras, con imán a la rejilla. También con /alfa acomodar.
bienvenida	acomodar.conMayus	Mayús + arrastrar	Fuera de combate, con Mayús apretada arrastras cualquier cosa de Alfa sin entrar a «Acomodar la pantalla».
bienvenida	acomodar.porPersonaje	Cada personaje con su acomodo	Lo que acomodes se guarda solo para este personaje. La flecha ya recuerda su lugar en cada uno.
bienvenida		Las placas van con la flecha	«Llegaste», «Usa tu piedra de hogar» y los viajes salen donde está la flecha. Apágalo para ponerlas en otro lugar.
bienvenida		Tu tecla de pantalla limpia	Con una tecla escondes lo del juego que no necesitas y quedan Alfa, tu rastreador y Lya. Otra pulsación lo devuelve todo.
bienvenida		Probar la pantalla limpia	También con /alfa limpia.
bienvenida		Modo Zen	Una tecla esconde todo Alfa menos la flecha, para explorar o tomar capturas. Otra pulsación lo devuelve. También con /alfa zen.
bienvenida		Probar el modo Zen	Para volver: otra vez tu tecla, /alfa zen o el lobo del minimapa.
bienvenida	nucleo.limpiaChat	El chat	
bienvenida	nucleo.limpiaMinimapa	El minimapa	
bienvenida	nucleo.limpiaAuras	Tus beneficios y perjuicios	
bienvenida	nucleo.limpiaMenu	El menú y las bolsas del juego	
bienvenida	nucleo.limpiaMisiones	Las misiones del juego	
bienvenida	nucleo.limpiaBarras	Las barras de acción	Si estás en combate, espera a que termine.
bienvenida	nucleo.limpiaRetratos	Tu retrato y el de tu objetivo	Si estás en combate, espera a que termine.
bienvenida	bienvenida.atajosVentana	Atajos de teclado en la ventana	Con la ventana abierta: Ctrl y un número cambian de sección, Ctrl+← y Ctrl+→ de página, Ctrl+F busca y Alt+← vuelve a donde estabas.
bienvenida	bienvenida.recordarVentana	Recordar su alto y su lugar	La esquina de abajo a la derecha la hace más alta. Alfa la abre donde la dejaste y del alto que la dejaste.
bienvenida		La ventana como venía	Vuelve a su alto de siempre, en el centro de la pantalla.
bienvenida		Tus atajos de Alfa	Todas las teclas de Alfa en un lugar, para cambiarlas ahí mismo. También con /alfa teclas.
bienvenida		Solo lo básico	¿Te abruma? Deja la flecha, tus misiones y tus bolsas, y Alfa se calla lo demás. Nada se borra: lo prendes cuando quieras. También con /alfa basico.
bienvenida		Modo seguro	
bienvenida		Tu configuración de Alfa	El idioma, el estilo, lo que Alfa hace sola por ti y La Jauría, con «Cambiar» en cada cosa. También con /alfa bienvenida.
bienvenida		El recorrido por Alfa	Lya te enseña la ventana de Alfa paso a paso. También con /alfa recorrido.
bienvenida		Revisar Alfa	Busca addons que chocan con Alfa, partes apagadas y ajustes raros, con el arreglo a un clic. También con /alfa diagnostico.
bienvenida		Guardar mi configuración	Guarda cómo tienes Alfa ahora con el nombre de tu personaje, para volver a ella con un clic. Útil si juegas con varios personajes.
bienvenida		Usar un perfil	Pone los ajustes de un perfil que guardaste. Algunas cosas se ven completas al recargar.
bienvenida		Borrar un perfil	Quita un perfil que ya no usas. Tus ajustes de ahora no cambian.
bienvenida		Exportar mis ajustes	Tu configuración como texto: guárdalo de respaldo o pásaselo a la manada.
bienvenida		Importar ajustes	Pega el texto de «Exportar» para traer esa configuración. Lo de ahora queda guardado como perfil por si acaso.
bienvenida		Perfiles de La Jauría	Un código corto que comparte La Jauría en Discord, como JAURIA-BANDA. Elígelo aquí, pégalo en «Importar» o escribe /alfa perfil.
bienvenida		Memoria de Alfa	Cuánta memoria usa cada parte de Alfa ahora, y suelta la que ya no ocupa. También con /alfa rendimiento.
bienvenida		Respaldo de tus ajustes	Alfa guarda una copia de tus ajustes y perfiles cada semana y antes de cada actualización. Quedan las últimas 3.
bienvenida		Errores de Alfa	
bienvenida		Borrar la lista	Empieza de cero, por ejemplo después de mandar tu reporte.
bienvenida		Copias, perfiles y errores	
bienvenida		Alfa anuncia las zonas	Al llegar a una zona, su nombre en grande con el color de quién es y sus niveles, y el del juego se esconde para que no salgan dos. Nunca en grifo ni en combate.
bienvenida	anuncios.zonaSoloNueva	Solo la primera vez	El anuncio grande sale la primera vez que pisas una zona; después, el nombre que pone el juego. Las peligrosas, siempre.
bienvenida		Los rincones de cada zona	Al pasar a un pueblo, una mina o un lago, su nombre. Cada uno una vez cada 10 minutos.
bienvenida	anuncios.subzonaChica	Rincones en chico	Que el de los rincones salga pequeño y sin el lobo.
bienvenida		Lugares que descubres	La primera vez que pisas un lugar: un destello dorado, la experiencia que ganaste y algo que Lya sabe de esa zona.
bienvenida		Ciudades y posadas	Al llegar a donde descansas, un anuncio azul y tranquilo.
bienvenida		Mazmorras y bandas	Al entrar, su nombre con sus niveles y sus jefes: morado en las mazmorras y ámbar con corona en las bandas. Una vez cada 30 minutos.
bienvenida		Zonas peligrosas	Si la zona es de más nivel que tú, un aviso en rojo para que vayas con cuidado.
bienvenida		Barcos	Cuando tu barco está por llegar al muelle.
bienvenida		Zepelines	Cuando tu zepelín está por llegar.
bienvenida		Tranvía	Cuando el tranvía subterráneo está por llegar.
bienvenida		Raros	Cuando Lya olfatea un raro. En plena pelea, un ícono chico y el anuncio después.
bienvenida		Tesoros	Cuando Lya encuentra un tesoro.
bienvenida		La manada	Cuando el alfa de La Jauría anda cerca.
bienvenida		Fondo de los anuncios	Cómo se ve detrás del nombre: una placa de esquinas cortadas, una cinta de pendón, ornamentos finos a los lados, una sombra suave o nada más el texto con contorno.
bienvenida	anuncios.sonido	Sonido de los anuncios	Cada tipo con el suyo: el mapa al llegar, el destello al descubrir, el aviso de peligro.
pantallas		Acomodar mis pantallas	El asistente con el dibujo de tus monitores: qué proporción tiene el principal y de qué lado está el otro, y probar antes de guardar.
pantallas	pantallas.auto	Cambiar el escritorio solo	En una mazmorra, pescando o en la subasta, Alfa pone los paneles que te sirven ahí.
pantallas		Tamaño de los paneles	Más grande se lee mejor desde lejos; más chico cabe más.
pantallas	pantallas.fondo	Fondo del escritorio	Una noche de Alfa detrás de los paneles: cielo, estrellas, la luna y el lobo. Apágalo si quieres ver lo que haya detrás.
pantallas	pantallas.mapaDentro	El mapa dentro de su panel	El mapa de Alfa se pone solo dentro del panel «Mapa». Apagado, el panel dice dónde estás y lo abres con un clic.
pantallas	pantallas.ofrecer	Avisarme si mi ventana es de dos monitores	Una vez: si tu ventana es mucho más ancha que un monitor, Alfa te ofrece el escritorio.
pantallas		Reparar mi pantalla	Si después de usar Dos pantallas la ventana o la interfaz del juego quedaron de otro tamaño, las dejo como estaban.
pantallas		En una mazmorra o banda	
pantallas		Pescando	
pantallas		En la subasta, el buzón o el banco	
pantallas		En grupo	
pantallas		Lo demás	
pantallas	pantallas.moverMundo	Poner el mundo en el monitor principal	El mundo se dibuja solo en tu monitor principal y no detrás de Alfa.
pantallas	pantallas.moverInterfaz	Poner la interfaz del juego en el principal	Tus barras, tu retrato, el minimapa, el chat y las misiones se quedan contigo.
pantallas		Tus escritorios guardados	Los que guardaste con «Guardar como…» en el editor. Bórralos desde su menú en la barra del escritorio.
]==]
