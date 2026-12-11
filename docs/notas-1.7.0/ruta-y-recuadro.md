# Frente R — La ruta más corta y un solo recuadro

Pedido de Toxic (10/12/2026, tras jugar la 1.7.0 de las 17:09 a las 18:00, con una captura). Va en la misma 1.7.0.
**H** = hecho que otro puede verificar; **I** = interpretación. Las medidas salen de `tools/banco/analisis170_*.lua`
(se corren con `python -I tools/escena.py <archivo>`).

## 1. La petición, más concreta

| Lo que pidió | Lo que significa en el addon | Cómo se sabe que quedó |
|---|---|---|
| «Que las recoja y luego las entregue, o una y una, o 3 y 2 y otras 3… la ruta más óptima» | Una sola ruta que mezcle aceptar, hacer y entregar en el orden que tarda menos, medido por el camino real | La ruta de Alfa tarda cerca de 2 % más que la mejor posible |
| «Aparece un recuadro arriba y te confunde… si se acepta, que se ponga en todo el recuadro» | Ninguna tarjeta encima de tus misiones: una sugerencia es una línea abajo; al aceptarla, el recuadro entero es esa ruta | Tarjetas encima de la misión: 0 |
| «Si entrego una misión, ya no me aparezca» | La entrega cuenta al momento, aunque el juego tarde en marcarla | Desaparece en menos de 1 s |
| «Si no la detecta, que la pueda restablecer o hacer una lectura de la ruta hasta donde tengo» | Un botón a la vista, «Leer mi avance», que vuelve a leer tu diario y lo que ya hiciste | Un clic, desde el mismo recuadro |
| «Si un personaje ya tiene ciertas misiones, que no aparezcan en ninguna ruta» | Nada hecho sale en una ruta de subir, entregar, recoger o un plan | Pasos con una misión ya hecha: 0 en todas |
| «Integrar los iconos en el mismo recuadro, que no esté flotando todo» | El botón del objetivo y el del objeto viven dentro del recuadro | Botones sueltos: 0 |
| «Que ayude sobre todo en objetivos a largo plazo como objetos, oro, montura» | Tu plan vive en el mismo recuadro: qué toca, cuánto llevas, cuánto te falta y su botón, sin otra tarjeta | Cuánto llevas se lee sin abrir ninguna ventana |
| «Más simple, que se entienda, que ayude más» | Una cosa a la vez, en el mismo lugar siempre | Se lee de un vistazo: qué hago, dónde, cuánto falta |

## 2. Lo que enseña la captura (H)

Guerrero de nivel 36 en el Refugio de la Zaga. Recuadro «Tu ruta · 0 % · ≈ 4 min más»; encima, la tarjeta
«Parada 1 de 1 · Saltar · Terminar»; debajo, «Entrega “Brazo bendito” a Grimand Elmore · +725 XP» en blanco sobre una
banda clara; abajo, «Vuelo a Forjaz · 8 min». Arriba del recuadro flotan dos botones: «Nota incinerada» y «Grimand
Elmore».

1. **La banda clara es un error, no un diseño.** Es el destello de «avanzó la cuenta», que debía estar invisible. En el
   juego, la opacidad de una textura y la de su color son una sola: al repintar con el color de tu clase, el destello
   quedó sólido. El banco las guardaba aparte y por eso nunca lo vio. Reproducido igual que en la captura.
2. **Dos tiempos que se contradicen.** «≈ 4 min más» sale de contar pasos (1 paso × tu promedio de 255 s); «8 min», del
   viaje. El de arriba no cuenta el viaje.
3. **Una ruta de una parada que cuesta 8 minutos por 725 de experiencia.** Alfa no lo dijo al proponerla.
4. **El botón del objetivo no servía ahí:** Grimand Elmore está en Ventormenta, en otro continente de vuelo.
5. **Cuatro cosas compiten:** título, tarjeta, meta y dos botones sueltos. La meta, lo único que importa, es la tercera.

## 3. Lo medido

| Medida | Antes (H) | Meta | Hoy (H, banco) |
|---|---|---|---|
| Lo que tarda de más la ruta contra la mejor posible (48 registros simulados, 12 pueblos de la Alianza, caminando por el mapa a pie y con vuelos) | **+12,2 %** | ≤ 2 % | **+2,2 %** (la mitad de los casos, menos de 1,6 %; el peor, +11,9 %) |
| El buscador solo, si los tiempos fueran exactos | — | ≤ 1 % | **+0,16 %** (peor caso, +5,8 %) |
| Tramos a pie medidos por el camino al armar la ruta (tu caso de Arathi) | **0** | ≥ 95 % | **13 de 13** |
| Tarjetas encima de la misión en una ruta | **1** | 0 | **0** |
| Botones flotando fuera del recuadro | **1 a 4** | 0 | **0** |
| Tiempos distintos a la vez en el recuadro | **2** | 1 | **1** |
| Veces que sale la misma misión (la de matar 8 de unas y 6 de otras) | **2** | 1 | **1** |
| Qué matar, leído sin pasar el ratón (la misma misión) | **0 de 2** | 2 de 2 | **2 de 2** |
| Una entrega que el juego tarda en marcar vuelve a salir en la guía de subir | **Hasta la siguiente entrega o pantalla de carga** | < 1 s | **< 1 s** |
| Clics para volver a leer tu avance | **2, dentro del menú «+»** | 1, a la vista | **1** |
| Guías de oficio que te dejaban mal ubicado al leer tu avance (12 oficios, 14 habilidades cada uno) | **129 de 168** | 0 | **0** |
| Lo que crece el recuadro por seguir un plan junto a tu guía | **102 px** (otra tarjeta, con dos botones) | ≤ 75 | **61 px** (un renglón; 76 si dice «≈ a tu ritmo») |
| Tu plan, si es lo único que sigues: ¿dice cuál es, cuánto llevas y qué sigue? | **No** (cabecera «Alfa») | Sí | **Sí** |
| Renglones del plan cortados (1 472 vistas: cada meta, en 8 idiomas y dos anchos) | — | 0 | **0** |
| 5 entregas listas en otras zonas, desde Arathi: las que quedan cerca de tu camino y entran solas | **0 de 1** (las cinco, juntas: «+35 min», todo o nada) | 1 de 1 | **1 de 1**; las otras cuatro, cada una con su zona y sus minutos (+9, +11, +14 y +15) |
| Textos cortados en el recuadro (31 772: cada paso de cada guía, en las dos vistas, en el ancho más angosto) | **249** | 0 | **0** |
| Renglones iguales en un paso («Ve a Filón de plata», uno por lugar; vista amplia) | **12** | 1 | **1** |
| Cosas mal en 80 partidas al azar (4 181 jugadas: tomar, terminar, entregar, saltar, cambiar de guía, en pelea…) | — | 0 | **0** |
| Lo mismo, ya con planes (40 partidas, 2 094 jugadas, 1 102 con un plan a la vista) | **7** (una misión dejada regresaba al tocar «Sumar») | 0 | **0** |
| Acciones de Alfa que el juego bloquea en una pelea (un diálogo o el plano abiertos por primera vez) | **34** | 0 | **0** |
| Lo más que se lee sin soltar el cuadro al armar «Misiones cerca» / un plan | **2 222 / 1 736 lecturas** | ≤ 300 | **103 / 109** |

La meta de 2 % se quedó a dos décimas. Lo que falta no es del orden: Alfa estima cada tramo con su medidor, y ese
medidor se equivoca un poco (**I**: sobre todo donde hay que rodear un cerro y en tramos de más de 4 000 yardas).

**Corrección de mi primera medida:** dije +23,3 % y que 13,8 % venía de medir en línea recta. La vara exageraba: medía
cada tramo por su lado, así que a veces «directo» salía más largo que pasando por otra parada, y no contaba los vuelos.
Con la vara corregida, lo de antes era +12,2 %.

Límites de la medida: los registros son simulados, solo humano guerrero de la Alianza; falta verlo en tu juego.

## 4. Sesgos que encontré (para no arreglar lo que no es)

| Sesgo | Dónde aparece | Qué hice con él |
|---|---|---|
| **Lo que está a la vista** | La captura parece un problema de orden («que las recoja y luego las entregue»), pero esa ruta tenía **una** parada: el orden no podía fallar ahí. Fallaron **qué entró** y **que no dijo lo que costaba** | Se arreglan las dos cosas: el orden (que sí falla en rutas de varias) y lo que entra, con su precio a la vista |
| **Confundir el mapa con el camino** | Yo medía «óptimo» en línea recta, y mi primera vara también fallaba (sección 3) | Se mide por el mapa a pie y los vuelos, y la vara se revisó contra todas las combinaciones en casos chicos (63 de 63 iguales) |
| **Solución antes que problema** | «Integrar todo en el recuadro» puede hacerlo más cargado | Entran los iconos, sale la tarjeta: al final hay menos cosas que antes |
| **Un solo caso** | Es un jugador de nivel 36 que conoce Alfa. Uno nuevo no sabe qué es «Parada 1 de 1» | Los textos dicen qué hacer, no cómo se llama la función |
| **Menos tiempo = mejor** | La ruta más corta no siempre es la que más te sube: 8 minutos por 725 XP es corta de pasos y mala de rendimiento | La ruta minimiza el tiempo de lo que entró; lo que no conviene se avisa y tú decides |
| **Lo mío es lo cierto** | Mi idea de que «la entrega no se borra» por el registro de completadas era una hipótesis | Se probó primero: en «Tu ruta» no pasa; en la guía de subir, sí |

## 5. El problema, en la fórmula

**Problema.** Proceso: aceptas, haces y entregas misiones siguiendo el recuadro. Síntoma (**H**): la ruta va a lo más
cercano en línea recta, entra lo que está listo sin decir cuánto cuesta, y el recuadro enseña cuatro cosas a la vez.
Evidencia: secciones 2 y 3. Impacto (**I**): de cada hora de ruta, unos 6 minutos se iban en camino de más; y el
recuadro se deja de leer. Solución actual y límite: `P.Ordenar` ordena por zonas, al más cercano, y lo mejora con
intercambios solo hasta 25 paradas. Hipótesis de causa: el orden y la medida nacieron para listas de una zona (1.3.9), y
el recuadro fue sumando avisos, uno por versión, en el mismo lugar (**I**, muy probable: hay 14 avisos en fila).

## 6. Los cinco modelos

- **Mapa ≠ Territorio:** el tiempo de Alfa es un mapa. Por eso se mide por el camino (puertas, rampas, grifos) y no en
  línea recta, y la cifra que ves arriba es la misma que la del viaje.
- **Primeros principios:** H: una misión solo tiene tres momentos (tomarla, hacerla, entregarla) y un orden obligado
  entre ellos. Todo lo demás es en qué orden pasas por los lugares. Con 12 lugares eso se puede resolver casi exacto; no
  hace falta adivinar.
- **Segundo orden:** si la ruta se rearma a cada rato, mareas. Solo cambia si ahorra más de 45 s, y te dice por
  qué. Si todo entra al recuadro, el recuadro crece: por eso las sugerencias son una línea y se van con ×.
- **Inversión (¿cómo podría fallar?):** un botón que se mueve en plena pelea (el juego lo bloquea); una ruta que nunca
  termina de armarse; una misión hecha que regresa; una ruta que te manda 8 minutos por nada; un recuadro que brinca de
  tamaño. Cada una tiene su prueba.
- **Círculo de competencia:** sabemos dónde está cada quien y cuánto se camina. No sabemos cuánto tardas en hacer una
  misión: se estima por lo que pide y se corrige con tu ritmo. Lo que el juego no deja (mover botones en combate), no se
  intenta.

## 7. Las mejoras

| # | Mejora | KPI (antes → meta → quedó) | Prueba |
|---|---|---|---|
| R1 | **Un solo buscador del mejor orden** (`Alfa_Rutas/Optimo.lua`): aceptar, hacer y entregar mezclados, respetando lo que va antes de qué y el espacio de tu diario. Lo usan todas las rutas de Alfa | +12,2 % → ≤ 2 % → **+2,2 %** sobre la mejor posible | `prueba_170_optimo` |
| R2 | **Medir por el camino**: caminatas del mapa a pie y vuelos, a tu velocidad | 0 → ≥ 95 % → **13 de 13** tramos a pie | `prueba_170_optimo` |
| R3 | **Qué entra y cuánto cuesta**: la ruta junta lo listo, lo de tu diario y lo nuevo que queda de paso; una entrega de otra zona que suma más de 5 min se ofrece aparte, con su precio («Brazo bendito, en Ventormenta: +9 min») | Rutas que esconden su costo: sí → no → **no** | `prueba_170_ruta_mixta` |
| R4 | **Se ajusta sola** al aceptar, terminar, entregar o saltar, sin marear | Cambios que ahorran menos de 45 s: 0 → **0** | `prueba_170_ruta_mixta` |
| R5 | **Un solo recuadro**: arriba «Tu ruta · Parada 2 de 5 · ≈ 12 min más»; luego qué hago ahora, cómo llego y lo que sigue; las sugerencias, una línea abajo con su ×. Al aceptarla, el recuadro entero es eso | Tarjetas encima: 1 → 0 → **0** | `prueba_170_recuadro` |
| R6 | **Los botones, dentro**: objetivo, objeto, piedra y raro, en la fila de «AHORA». El del objetivo solo sale donde sirve. En combate no se mueven | Sueltos: 1 a 4 → 0 → **0**; bloqueos: **0** | `prueba_170_acciones` |
| R7 | **Un solo tiempo**, con el viaje | 2 → 1 → **1** | `prueba_170_recuadro` |
| R8 | **La entrega cuenta al momento** | Hasta la siguiente entrega → < 1 s → **< 1 s** | `prueba_170_avance` |
| R9 | **«Leer mi avance»** a la vista: vuelve a leer tu diario y lo hecho, acomoda la guía o la ruta y dice qué encontró | 2 clics → 1 → **1** | `prueba_170_avance` |
| R10 | **Nada ya hecho en ninguna ruta** | Pasos con misiones hechas → 0 → **0** (4 tipos de ruta en 2 zonas y la guía de subir) | `prueba_170_avance` |
| R11 | **Nada tapado por un repintado**: lo tenue y lo escondido se quedan así en todo Alfa | Lugares que lo perdían: 4 → 0 → **0** | `prueba_170_opacidad` |
| R12 | **Nada bloqueado en una pelea** (salió al revisar los botones): el primer diálogo y el plano de la mazmorra abiertos peleando | 34 → 0 → **0** | `prueba_170_en_pelea` |
| R13 | **La ruta se piensa en pedacitos**: nunca traba el juego | 2 222 lecturas seguidas → ≤ 300 → **109** | `prueba_170_tareas` |
| R14 | **Qué matar o juntar, con su cuenta**: una misión es un renglón y debajo va lo que pide; lo ya juntado se quita, de quién sale va bajo lo suyo, y «Luego» y «Mientras estás aquí» ya no repiten la misión en la que vas | Misma misión: 2 veces → 1 → **1**; objetivos a la vista: 0 de 2 → todos → **todos** | `prueba_170_recuadro` |
| R15 | **En una guía de oficio, dónde vas lo dice tu habilidad**: el nivel que pide un rango contaba como avance; con nivel 36 y Minería 122, «Restablecer» (y luego «Leer mi avance») te mandaba al mitril | 129 de 168 mal → 0 → **0** | `prueba_170_avance` |
| R16 | **El recuadro cumple en todas partes**, no solo en la vista compacta: en la amplia lo ya hecho se va, lo mismo se dice una vez, una nota larga termina en su punto y lo que falta para entregar no se dice dos veces (salió de jugar al azar) | 249 cortes → 0 → **0**; 12 renglones iguales → 1 → **1** | `prueba_170_recuadro`, `prueba_170_azar` |
| R17 | **Tus metas largas, en el mismo recuadro**: el plan que sigues es un renglón (nombre, qué toca, «18/100», «≈ 1 h 30 min a tu ritmo» y su botón); si es lo único que sigues, es todo el recuadro. Cumplido o dejado, se va, y la flecha que puso también | 102 px de más → ≤ 75 → **61 px**; metas que se cuentan sin decir cuánto llevas → 0 → **0** | `prueba_170_plan`, `prueba_170_azar` |
| R18 | **Lo lejano, zona por zona**: la que queda cerca de tu camino entra; las demás se ofrecen de la que menos suma a la que más, con su zona y sus minutos, que se vuelven a sacar si sumas, entregas, dejas algo o cambias de zona. La que ahora te queda de paso entra sola y te lo dice; en pleno vuelo nada se mueve hasta que bajas. Si dices «Ahora no», no te pregunta por las más lejanas (salió de jugar al azar: una que dejaste regresaba al tocar «Sumar», y la línea decía la zona de otra) | Entregas a 5 min o menos que se quedaban fuera por otra lejísimos: 1 → 0 → **0** | `prueba_170_ruta_mixta`, `prueba_170_azar` |
| R19 | **La ventana que abres mientras Alfa piensa tu ruta no se cierra**: al empezar solo se cierran las que ya tapaban cuando tocaste el botón (salió en la batería con la computadora cargada) | Un día de juego con 16 a la vez: fallaba 31 de 32 → **0 de 32** | `prueba_170_ventana_abierta`, `prueba_170_dia` |

Cada prueba falla con el código de antes (`tools/falla_antes.py`).

## 8. Lo que decidí por ti (se cambia fácil)

1. La ruta busca **el menor tiempo** para todo lo que entró; no quita misiones sin decirte.
2. Los botones van **dentro del recuadro** de fábrica; quien los quiera sueltos lo elige en Ajustes > Misiones.
3. El tiempo de arriba cuenta **el viaje y lo que tardas** en hacer cada cosa.
4. Si tomas una misión en el camino, entra sola **solo** si elegiste «Misiones cerca» y suma menos de 5 min; si no, te
   lo ofrece en una línea con los minutos que suma.
5. Con **«Entregar lo listo»** solo, va todo aunque quede lejos (es lo que pediste); lo lejano se aparta nada más
   cuando va mezclado con «Misiones cerca».
6. Lo que no se usa a cada rato (ver detalle, saltar, leer mi avance, omitir) sale **al pasar el ratón**: en reposo, el
   recuadro solo dice qué haces, cómo llegas y qué sigue.
7. Tu plan es **un renglón** debajo de tu guía, y todo el recuadro si no sigues otra cosa. «Ya la hice», «Ver mi plan» y
   «Dejar de seguirlo» están en su clic derecho.
8. Si dices «Ahora no» a una entrega lejana, **no te pregunta por las que quedan más lejos**; al acabar la ruta te las
   recuerda.

## Tras la segunda prueba de Toxic (11/12): el tranvía y los carteles

**La bienvenida falsa.** Esperando el tranvía en Forjaz salió la llegada a Ventormenta. El andén es otro mapa del juego (369, con InstanceType 0 en Map.db2: `IsInInstance` dice que no). Alfa contaba «zarpó» en cuanto estabas lejos del muelle, y otro mapa es lejos: al cruzar la puerta empezaba la cuenta y al minuto anunciaba la llegada.

- El tranvía cuenta por dónde vas del túnel (de 10 a 2490 en el mapa 369); las primeras 150 yd son andén (`enElMuelle` en `motor/Alfa/Viaje/Seguir.lua`).
- Un barco o un zepelín zarpó si te alejas más rápido de lo que caminas tres segundos seguidos, o si pasó la pantalla de carga hacia el otro continente. Irte con tus pies, tu montura o la piedra suelta el muelle y el viaje se planea otra vez.
- En el andén no se planea nada: desde el 369 no hay ruta y la flecha soltaba el viaje.
- Del tranvía ya no se aprende ni se usa una salida medida: lo que se medía era la puerta.
- Prueba: `tools/banco/prueba_170_tranvia_espera.lua` (10 errores con el código de antes, 0 ahora).

**Los carteles.** La primera cara (título con serifa arriba a la izquierda, captura y globo dorado) se parecía a la de otro addon. La de ahora: medallón del lobo y una huella por tarjeta arriba, la ventana entre escuadras verdes, y abajo la placa de esquinas cortadas con el título en Fira Sans y el lobo aullando (`tools/cartel.py`). Se quedan el dorado del título y los 7 fondos que Toxic aprobó.
