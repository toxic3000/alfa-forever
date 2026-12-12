# Plan de la 1.7.2 — 50 puntos (12/12/2026)

**Propuesta: nada de esto está programado todavía.** Espera el visto bueno de Toxic.

Sale de tres lugares: lo que guardó su juego con la 1.7.1 (dos sesiones, 1 h 51 min), lo medido en el banco de pruebas
y lo que quedó abierto en las notas. **H** = hecho medido; **I** = interpretación mía, por comprobar.

Los puntos marcados con ★ son los cuatro que él ya aprobó. Casi todo es afinar, corregir o quitar: solo los puntos 17,
22 y 34 agregan algo que hoy no hace Alfa, y los tres dentro de algo que ya existe. Nada nuevo en el menú.

## Lo que dijeron los datos

| | Hecho | Interpretación |
|---|---|---|
| H1 | Ningún error nuevo en las dos sesiones. El tirón más largo después de entrar fue de 55 ms, al abrir la ventana (antes, 297–308) | Ya no se rompe: lo que queda es que responda al momento |
| H2 | El trabajo de fondo llegó a 18 ms; la meta era menos de 8. Siempre es «¿Qué quieres hacer?» mirando tus opciones | La 1.7.1 **no cumplió** esa meta |
| H3 | La memoria del Núcleo subió de 9,2 a 17,5 MB en 98 min | Causa desconocida: primero hallarla |
| H4 | Unas 520 misiones clásicas tienen algún objetivo sin lugar («Sin datos») | Es lo que más estorba a quien elige una misión |
| H5 | Experiencia por hora: 9 600 y 10 500 los días 9 y 10; 4 260 el 11 | Ese día jugó con alguien de nivel 29 y hubo ratos quieto: puede ser eso y no la ruta |
| H6 | Solo usó botones de «Mis misiones» (12 visitas, 8 clics). Oficios, Planes, Manada y Enciclopedia: visitas y ningún clic | Son muy pocos días: no alcanza para quitar nada |
| H7 | De 6 cosas guardadas en «Lo que me perdí», una servía (11 subastas vendidas) | El resto tapa lo útil |

## Tanda 1 — Que responda al momento (11)

| # | Mejora | Base → meta | Modelo que la define | Riesgo |
|---|---|---|---|---|
| 1 ★ | Las guías de Cocina, Encantamiento, Herboristería y Pesca abren sin tirón | 85–119 ms de un jalón → ningún pedazo > 10 ms | Primeros principios: no es lenta la guía, es que se arma entera aunque veas un renglón | Medio |
| 2 ★ | Cambiar de estilo no congela el juego | 426–688 ms → ningún cuadro > 33 ms | Primeros principios: pintar lo que se ve y lo demás después | Medio |
| 3 ★ | Las misiones cercanas a tu ruta salen rápido desde la primera vez | 1,8–2,3 s → < 0,5 s | Segundo orden: enseñar las primeras y seguir sumando, sin que la lista te brinque | Medio |
| 4 | Cada página abre sin tirón la primera vez | 12 de 21 páginas en 25 ms o más; 55 ms en el juego → ninguna > 25 ms | Mapa ≠ territorio: se da por buena con tu juego, no con el banco | Bajo |
| 5 | «¿Qué quieres hacer?» mira tus opciones en pedazos | 18 ms en el juego → < 8 ms | Mapa ≠ territorio: el banco dijo que cumplía y tu juego dijo que no | Bajo |
| 6 | Los datos de las misiones cargan mientras se ve la pantalla de carga, no a los 5 s de entrar | Un cuadro de 56 ms ya jugando → 0 cuadros > 25 ms en el primer minuto | Inversión: el peor momento para un tirón es recién entrado, a veces en pelea | Medio: no debe alargar la entrada |
| 7 | Hallar por qué crece la memoria del Núcleo y corregirlo | +8,3 MB en 98 min → ≤ +4 MB | Círculo de competencia: hoy no sabemos la causa; primero medir | Bajo |
| 8 | El mapa deja de poner tantos relojes al entrar | 182 de 201 relojes en 35 s son de Peligros y Servicios → ≤ 20 | Primeros principios: un reloj que recorre la lista hace lo mismo que 182 | Bajo |
| 9 | El archivo guardado del Núcleo pesa menos | 850 KB → ≤ 600 KB (precios 198, historias 141) | Segundo orden: lo que se guarda se lee y se escribe completo en cada entrada y salida | Medio: con respaldo y sin perder precios tuyos |
| 10 | La entrada al juego, más corta | 152 ms el cuadro más largo → ≤ 120 ms | Mapa ≠ territorio: se mide en dos entradas tuyas | Bajo |
| 11 | Una prueba que falla si una página vuelve a pasar de su tope | Hoy nadie lo vigila → 21 de 21 páginas vigiladas | Inversión: así volvieron los tirones antes, sin que nadie lo notara | Bajo |

## Tanda 2 — Misiones y rutas (12)

| # | Mejora | Base → meta | Modelo que la define | Riesgo |
|---|---|---|---|---|
| 12 | «Tu ruta» dice cuánta experiencia da y a qué ritmo | No lo dice → en todas («unos 4 200 de experiencia, 35 min») | Primeros principios: lo que quieres saber es si vale tu tiempo | Bajo |
| 13 | Lo que da poco por el tiempo que pide no entra solo: se ofrece | Hoy solo cuenta el desvío → cuenta también lo que da | Segundo orden: una misión cercana y mala alarga toda la ruta | Medio: tus misiones elegidas no se tocan |
| 14 | Menos misiones «Sin datos» | ~520 → ≤ 250 | Círculo de competencia: se llenan con las bases libres y lo que ve tu juego; nada de páginas web | Medio |
| 15 | La que siga sin lugar te dice qué falta y a dónde ir a preguntar | «Sin datos» a secas → 100 % con una salida | Mapa ≠ territorio: mejor «no lo sabemos» que mandarte mal | Bajo |
| 16 | Alfa no cuenta como disponibles misiones que nadie da | 113 → 0 | Primeros principios: sin quien la dé, no está disponible | Bajo |
| 17 | La guía te recuerda entrenar también después del 20 | 34 avisos del 1 al 20 y 3 del 20 al 60, entre todas las guías → uno cada dos niveles si pasas cerca | Inversión: pelear diez niveles sin tus hechizos nuevos es de lo que más tiempo quita | Medio: sin desviarte |
| 18 | La flecha escoge el piso por el camino a pie, no por la altura | 97 destinos con el piso mal elegido → ≤ 30 | Primeros principios: lo que cuenta es cómo se llega | Medio |
| 19 | Lugares donde el mapa a pie no tiene suelo (el puente de MacKreel primero) | 80 → ≤ 40 | Inversión: ahí la flecha te manda al agua | Medio |
| 20 | Lugares que quedaron sueltos, sin camino que llegue | 138 → ≤ 60 | Círculo de competencia: los que no se puedan unir se dicen, no se inventan | Medio |
| 21 | Medir los viajes largos de la Horda | 0 medidos → 40, como la Alianza (38 de 40 con la mejor opción) | Círculo de competencia: hoy suponemos que salen igual de bien | Bajo |
| 22 | En grupo, «Tu ruta» pone primero lo que les sirve a los dos | No mira a tu compañero → las misiones en común, primero | Segundo orden: ir juntos por rutas distintas les cuesta a los dos (**I**, por H5) | Alto: se hace solo si lo quieres |
| 23 | El tranvía, comprobado en el juego | Sin ver → visto y corregido si hace falta | Mapa ≠ territorio | Bajo |

## Tanda 3 — Datos, Enciclopedia y mapa (12)

| # | Mejora | Base → meta | Modelo que la define | Riesgo |
|---|---|---|---|---|
| 24 ★ | El botín de cada zona suma lo que ven todos los que usan Alfa en tu hermandad | Solo lo tuyo: 13 de 66 enemigos con muestra suficiente → ≥ 40 | Segundo orden: más datos, pero hay que cuidar cuánto se manda | Medio: con tope y apagable |
| 25 | Lo que tu juego ya aprendió de Forever entra al paquete para todos | 0 → 102 personajes, 40 misiones y 11 objetos | Primeros principios: ya está visto, solo falta pasarlo. Solo números, ningún nombre de jugador | Bajo |
| 26 | Las misiones de Forever que ya conocemos salen en el mapa y en «Tu ruta» | 0 en la lista → todas las aprendidas | Círculo de competencia: solo las vistas en el juego | Medio |
| 27 | El botín por zona incluye a las criaturas propias de Forever | Solo las clásicas → también las aprendidas | Mapa ≠ territorio: el mundo que juegas no es el clásico | Bajo |
| 28 | La Enciclopedia sin objetos de prueba | ~1 700 de 17 718 → 0 | Inversión: algunos suenan a prueba y son reales («High Test Eternium Fishing Line»): la lista se revisa a mano | Bajo |
| 29 | Lo que no sabemos de dónde sale lo dice claro, y un filtro deja solo lo que se consigue | 2 663 objetos reales sin decir nada → 0 | Mapa ≠ territorio: un dato que falta también es un dato | Bajo |
| 30 | Buscar por nombre encuentra todo mucho antes | Hasta 20 min en conocer los 17 718 nombres → ≤ 5 min | Segundo orden: pedir más rápido solo mientras buscas, para no cargar al juego | Medio |
| 31 | «Zonas sin descubrir: Reveladas» revela de verdad | Solo lo que pisaron tus personajes → todas las zonas | Primeros principios: el ajuste promete algo que hoy no cumple. Se lee de tu juego instalado | Medio |
| 32 | Revisar qué cambió en el juego desde que medimos los mapas | Medidos en la 71139; hoy es la 71346 → 0 diferencias sin revisar | Mapa ≠ territorio | Bajo |
| 33 | Los nombres del plano de mazmorra caben todos | 125 casos que no caben → 0 | Inversión: un nombre cortado es lo que más se nota | Bajo |
| 34 | Tu ficha dice cuál es tu pieza más floja y de dónde sale la siguiente | Solo lo dice de otros jugadores → también de ti, en un renglón de «Lo que sigue» | Primeros principios: los datos ya están (equipo, botín, niveles); falta juntarlos | Medio: nunca algo que no puedas conseguir |
| 35 | El plano y tu lugar en la mazmorra, comprobados en el juego | 2 dudas abiertas → 0 | Círculo de competencia: hasta que entres a una no sabemos si coincide | Bajo |

## Tanda 4 — Menos ruido, oro y limpieza (15)

| # | Mejora | Base → meta | Modelo que la define | Riesgo |
|---|---|---|---|---|
| 36 | «Lo que me perdí» guarda solo lo que todavía sirve | 1 de 6 útil → ≥ 4 de 5 | Inversión: una lista con basura deja de leerse | Bajo |
| 37 | Lo que vendiste mientras no estabas sale primero | Quedó entre lo demás → primer renglón, con el total | Primeros principios: es dinero tuyo que te espera en el correo | Bajo |
| 38 | Toda página vacía te dice qué hacer para llenarla | 15 sin salida → 0 | Inversión: quien empieza ve primero lo vacío | Bajo |
| 39 | Todo botón dice qué hace al pasar el ratón | 3 sin nombre → 0 | Primeros principios | Bajo |
| 40 | Textos más cortos | 72 de más de 200 letras → ≤ 15 | Segundo orden: en alemán y ruso crecen más todavía | Bajo: 8 idiomas que volver a traducir |
| 41 | Ajustes: los de todos los días a la vista y el resto tras «Más» | 252 ajustes → ≤ 60 a la vista; los demás, en «Más» y en el buscador | Segundo orden: alguien puede no hallar el suyo. **Necesita tu sí** | Alto |
| 42 | `/alfa confirmar` se llena solo mientras juegas | 10 dudas pendientes → ≤ 3 | Círculo de competencia: cada duda cerrada quita una suposición | Bajo |
| 43 | Saber si las vueltas de oro dan lo que prometen | Sin medir → 3 vueltas tuyas a ±30 % | Mapa ≠ territorio: la cifra es un estimado mío | Bajo |
| 44 | Quitar lo que quedó oyendo avisos que ya nadie manda | 19 → 0 | Primeros principios: si nadie lo manda, sobra | Bajo |
| 45 | Cada ajuste con su valor de fábrica y sin relojes repetidos | 8 ajustes y 1 reloj → 0 | Inversión: sin valor de fábrica, «Restablecer» no hace nada | Bajo |
| 46 | El escaneo de la subasta no puede tronar a la mitad | 1 punto de riesgo conocido (`Subasta.lua:141`) → 0 | Inversión: si cambia la lista mientras se recorre, se pierde el escaneo | Bajo |
| 47 | Una semana de uso medido antes de quitar nada | 1 día → 7, con la lista de lo que nadie toca | Círculo de competencia: con un día no se decide | Bajo: solo en tu PC |
| 48 | Leer lo que guardó tu juego con un solo comando | Cerca de una hora a mano → un minuto | Segundo orden: cada versión empezaría con hechos | Bajo: solo lectura |
| 49 | Las pruebas, más rápidas y sin fallar porque la PC está ocupada | 675 s y topes que fallan a ratos con juegos abiertos → ≤ 450 s y 0 fallas falsas | Inversión: una prueba que falla sin razón deja de creerse | Medio |
| 50 | Medir los primeros 10 minutos de alguien nuevo | Sin medir → ≤ 3 mensajes y 1 ventana | Mapa ≠ territorio: lo probamos con tu personaje de nivel 36, no con uno de nivel 1 | Bajo |

## Los cinco modelos, para la versión entera

- **Mapa ≠ territorio (Korzybski):** el punto 5 existe porque el banco dijo «cumple» y el juego dijo «no». Cada tanda se
  cierra con las medidas del juego de Toxic.
- **Primeros principios (Feynman):** de cada punto se pregunta qué quiere hacer el jugador. Por eso «Tu ruta» habla de
  experiencia y tiempo, y no de número de paradas.
- **Segundo orden (Marks):** pasar lo aprendido al paquete (25) mejora las misiones (14, 26) y el botín (27): va antes.
  Guardar menos (9) y conocer más nombres (30) chocan entre sí: los nombres no se guardan en tu archivo.
- **Inversión (Munger): ¿cómo se arruina esta versión?** Haciendo los 50 de golpe. Las 1.5.x juntaron decenas de cambios,
  pasaron el banco y en el juego salieron con fallas. Por eso van en cuatro tandas y **cada una se juega antes de
  empezar la siguiente**.
- **Círculo de competencia (Buffett):** no sabemos por qué crece la memoria (7), ni si las vueltas de oro aciertan (43),
  ni por qué bajó la experiencia por hora (H5). Ahí primero se mide.

## Orden recomendado

1. **Tanda 1**, que trae tres de los cuatro aprobados y se nota al abrir Alfa.
2. **Puntos 25 y 32** y luego el resto de la **tanda 3**: son los datos que necesita la tanda 2.
3. **Tanda 2.**
4. **Tanda 4**; el 47 empieza desde el primer día, porque solo necesita tiempo.

Si se quiere una versión más corta, las tandas 1 y 3 hacen la 1.7.2 y las otras dos, la 1.7.3.

## Lo que no haría todavía

- **Quitar botones o páginas:** un día de datos no alcanza (47).
- **Guías con menos cacería:** hoy es el 39–40 % del tiempo. Rehacerlas le cambia la ruta a todos; conviene esperar a
  tener más misiones de Forever (26).
- **Las paredes del plano de mazmorra:** esperan a que se compruebe el plano (35).
- **El buscador de grupos del juego:** en las 5 misiones que revisó Alfa, el juego no dejó crear grupo.

## Reglas

- El menú sigue en siete nombres y la franja del lobo de Inicio no se toca.
- Cada arreglo con su prueba que falla primero (`tools/banco/prueba_172_*.lua`, `tools/falla_antes.py`).
- Todo con código y datos propios o de bases libres con su crédito (`docs/LEGAL.md`).
- Lo de 22 y 41 no se toca sin el sí de Toxic.
- Toxic la juega antes de publicar; su lista de prueba son cinco puntos como mucho, en `/alfa confirmar`.
