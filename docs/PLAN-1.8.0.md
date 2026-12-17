# Alfa 1.8.0: plan propuesto

Las dudas se aclararon el 16/12 (al final). Lo visual de Lya y de la flecha se te enseña antes de tocar el addon.

Cada mejora trae lo mismo que en la 1.7.9:

- **H (hecho):** lo que se midió o se vio en tu juego o en el código.
- **Solución:** qué se haría.
- **KPI:** cómo sabemos que quedó (de dónde a dónde).
- **Modelos:** los cinco modelos mentales.
  - MT: Mapa ≠ Territorio
  - PP: Primeros principios
  - 2O: Segundo orden
  - Inv: Inversión
  - CC: Círculo de competencia
- **Tamaño:** chico o mediano.

Menos es más: son 18 mejoras en seis frentes. Cada una lleva una prueba que primero falla con el código de hoy.

## Lo que pediste (16/12)

1. Saber quién le dio a los dados (Necesidad), quién a la moneda (Codicia) y quién pasó, con el número que le salió a cada uno.
2. Más fluidez y una experiencia de uso más clara.
3. Lya: cómo habla y cómo se ve, algo más nuevo. Entendí «la IA» como **Lya**.
4. La flecha que te lleva a los lugares.

## Antes de empezar: Mapa ≠ Territorio

- **H:** La 1.7.9 está instalada, pero tu juego no la ha corrido. Lo último guardado es del 14/12, con la 1.7.8.
- **I:** Sus arreglos de tirones y memoria (era «Sin tirones») solo están medidos en el banco.
- **Qué se hace:**
  - Juegas la 1.7.9 una hora, con una mazmorra si puedes, y al final corres `/alfa rendimiento`.
  - `tools/leer_juego.py` saca de eso la línea base de los KPI del frente 5. Sin ella, cualquier meta de fluidez sería un supuesto.
  - Mientras tanto avanzo con las tiradas y Lya, que no dependen de esa medida.

---

## Frente 1. Las tiradas del botín (nuevo)

### 1. Leer cada tirada del juego  ·  mediano

- **H:**
  - El juego trae `C_LootHistory.GetSortedInfoForDrop`. Por cada objeto da a cada jugador con su clase, lo que eligió y su número, y dice quién ganó. Lo que puede haber elegido: Necesidad, Necesidad secundaria, Codicia, Transfiguración, Pasar o aún nada.
  - La documentación del cliente 1.60.1 no lo marca como secreto.
  - El juego trae su propia ventana de historial, pero en Forever no se abre sola.
  - Alfa hoy solo lee el chat (`Alfa_Mazmorras/BotinGrupo.lua`), guarda al ganador y descarta a los demás. Tampoco lee «X eligió Necesidad», «X pasó» ni «Todos pasaron».
- **Solución:** `Alfa_Mazmorras/Tiradas.lua` lleva una sola cuenta por objeto, con dos fuentes:
  - primero, el historial del juego;
  - de respaldo, el chat de botín, que ahora también lee «eligió», «pasó» y «todos pasaron».
  - Lo que llegue secreto se pinta tal cual, sin compararlo.
- **KPI:** jugadores con su elección y su número por objeto: 1 (solo el ganador) → todos los del grupo.
- **Modelos:**
  - MT: nada prueba que el servidor de Forever llene ese historial con el botín de grupo clásico. Por eso hay dos fuentes y una sonda en `/alfa confirmar` que dice por cuál se enteró.
  - PP: los campos existen en este cliente; lo que haga el servidor es supuesto.
  - 2O: lo aprendido también alimenta el botín por jefe de la Enciclopedia.
  - Inv: dentro de una mazmorra el chat podría llegar secreto. Se pinta sin leerlo y la prueba lo imita con `MAZMORRA_SECRETA`.
  - CC: alto en la API; bajo en lo que hace el servidor, hasta verlo en tu juego.

### 2. La tarjeta de la tirada  ·  mediano

- **H:** La ventana de tirada del juego solo enseña tu propio número. El aviso de «ganaste» solo sale si ganas tú.
- **Solución:** mientras se tira, Alfa pone una tarjeta compacta pegada a la ventana del juego.
  - Arriba, el objeto. Debajo, un renglón por jugador: 🎲 87 · 🪙 41 · ✕ pasó · … todavía no elige. Los íconos de dado y moneda son los del propio juego.
  - El ganador va arriba, con el color de su clase y una palomita.
  - Al terminar, la tarjeta se queda 20 s y se va. No atrapa clics y en pelea no se mueve.
- **KPI:** para saber quién ganó y con qué: buscar en el chat → verlo de un vistazo, con 0 clics.
- **Modelos:**
  - MT: el banco no tiene la ventana de tirada del juego. Se simula `GroupLootContainer` y tú lo ves en una mazmorra de grupo.
  - PP: lo que pediste es ver el número; lo demás sobra.
  - 2O: con cuatro objetos a la vez son cuatro tarjetas, así que se apilan junto a las del juego, nunca encima.
  - Inv: que tape la ventana del juego o los botones de tirar. Se prueba con 4 objetos.
  - CC: medio.

### 3. «Tiradas» en Mazmorras  ·  chico

- **H:** «Botín de tu grupo» (Mazmorras > Tu progreso) guarda 100 objetos por personaje, pero solo con el ganador.
- **Solución:**
  - La sección se llama **Tiradas**. Cada objeto lleva a todos los que tiraron y lo que eligieron, del más reciente al más viejo.
  - Un clic abre el detalle.
  - `/alfa tiradas` la abre directo.
- **KPI:** jugadores guardados por objeto: 1 → todos; clics desde fuera de Alfa: 3 → 1.
- **Modelos:**
  - MT: lo guardado crece. Se cuenta en «Lo que pesa lo guardado» con un tope.
  - PP: es la misma cuenta del punto 1, guardada.
  - 2O: los nombres de otros jugadores se quedan solo en tu PC. Nada sale a la red.
  - Inv: que un `/reload` a media tirada duplique un objeto. Se prueba.
  - CC: alto.

---

## Frente 2. Lya: cómo habla

**H general:**

- De fábrica está en «Lo importante», así que no platica sola. Casi todo lo que sale en su globo son avisos de Alfa dichos tal cual.
- En 4 días medidos no abriste su página.
- Tiene 189 frases propias, más ~490 datos de zonas y de historia, y ~200 de razas, clases y oficios.

### 4. Los avisos, con su voz  ·  mediano

- **H:** `K.AvisoPorLya` pone el título y el texto del aviso en su globo sin cambiarlos. Suena a sistema, no a ella.
- **Solución:**
  - Cada tipo de aviso lleva una entrada corta en su voz y, debajo, el dato más corto. Por ejemplo, «¡Ey! Tus bolsas ya casi no aguantan.» y debajo «2 casillas libres».
  - El tope es de 2 líneas.
  - Los tipos de aviso salen de `Kit/Firmas.lua`.
- **KPI:** de los 10 avisos que más salen, con su voz: 0 → 10. El largo medio queda igual o menor.
- **Modelos:**
  - MT: cuáles salen más no es supuesto, sale de lo medido en tu juego (desde la 1.7.9 se cuentan).
  - PP: un aviso necesita el dato; la voz solo lo presenta.
  - 2O: más carácter sin más mensajes.
  - Inv: que la voz tape el dato. El dato va siempre debajo, con su número.
  - CC: alto.

### 5. Menos frases repetidas  ·  mediano

- **H:**
  - De sus 42 categorías, 20 de las que se repiten tienen 3 frases o menos: saludos y llegadas por hora del día, despedidas, volver, reparar, bolsas, entrenar y entregar. Los hitos de nivel y la presentación salen una vez por personaje: se quedan como están.
  - El recuerdo de 7 días no cubre hambre, salchichas ni zona.
  - Una frase cuenta como dicha aunque no haya salido.
- **Solución:**
  - Cada categoría con al menos 6 frases.
  - El recuerdo de 7 días cubre todo.
  - Solo cuenta lo que de verdad salió.
  - Las frases nuevas van al final de cada lista, para no mover lo que cada personaje ya oyó.
- **KPI:** categorías que se repiten con menos de 6 frases: 20 → 0. Frases repetidas en una semana del banco: medir → 0.
- **Modelos:**
  - MT: en el banco habla 3 veces por hora en «Acompáñame». Lo de tu juego se mide.
  - PP: repetir cansa más que callar.
  - 2O: más frases son más textos que traducir a 9 idiomas, y eso pesa en la versión.
  - Inv: frases nuevas que suenen a otra loba. Se escriben con el tono de las de hoy.
  - CC: alto.

### 6. Lo que hace, con su cuerpo  ·  chico

- **H:**
  - 45 frases empiezan con una acción escrita entre asteriscos, como «*mueve la cola* Aquí sigo». En el globo sale así, con los asteriscos.
  - El ánimo (`cara = "feliz"`) no cambia nada; solo «atenta» cambia su pose.
- **Solución:**
  - Lo que va entre asteriscos se vuelve pose (cola, sentarse, estirarse, saltar) y se quita del texto.
  - Feliz, triste y atenta, cada una con su pose.
- **KPI:** frases con asteriscos en el globo: 45 → 0.
- **Modelos:**
  - MT: hay poses que hoy no existen (triste). Dependen del frente 3.
  - PP: mostrar es mejor que contar.
  - 2O: se lee menos texto.
  - Inv: que la pose se pierda con «menos movimiento». En ese caso el texto vuelve a decirlo.
  - CC: alto.

### 7. Más corta y más clara  ·  chico

- **H:** los datos de zona y de historia llegan a 170-180 letras, en hasta 6 líneas.
- **Solución:** tope de 120 letras por globo. Lo largo va en dos partes, con «¿Y luego?».
- **KPI:** frases de más de 120 letras: medir → 0.
- **Modelos:**
  - MT: en inglés y en alemán es más largo; se mide en los 10 idiomas.
  - PP: un globo se lee en 3 segundos.
  - 2O: dos partes suman un clic.
  - Inv: que la primera parte no se entienda sola. Cada una cierra su idea.
  - CC: alto.

### 8. Cuánto platica de fábrica  ·  chico  ·  decidido: (a)

- **Solución:** una de dos.
  - (a) Se queda como hoy (solo lo importante), pero con su voz.
  - (b) Además, una charla suya cada ~15 min, fuera de pelea y nunca en mazmorras.
- **KPI:** globos por hora en una sesión normal: medir → (a) igual o (b) +4 como mucho.
- **Modelos:**
  - MT: «mucho mensaje» fue tu queja del 07/12.
  - 2O: lo que suba aquí cuenta en el tope de avisos por minuto.
  - Inv: que vuelva a ser ruido. Se respeta el «Tranquilo».

---

## Frente 3. Lya: cómo se ve (te lo enseño antes de tocar el addon)

### 9. Hoja de comparación  ·  chico

- **H:**
  - Lya es un dibujo de pixeles de 60×54 por cuadro (`tools/lya_cuerpo.py`), con su bufanda verde y 39 cuadros de pose.
  - Su globo no tiene colita que apunte a ella.
  - En 12 de los 13 tamaños del deslizador los pixeles salen disparejos, porque la escala no es entera: 48 es 0,75× y 96 es 1,5×.
- **Solución:** una hoja con 2 o 3 propuestas lado a lado, sobre una captura de tu juego, según lo que elijas en la pregunta 2. Tú eliges y solo entonces se toca el addon.
- **KPI:** tu visto bueno sobre una de las propuestas.
- **Modelos:**
  - MT: una imagen suelta no es el juego. Por eso va sobre una captura y en su tamaño real.
  - PP: es la loba de tu perrita: se conserva quién es y se cambia el acabado.
  - 2O: el lobo de la flecha y el del recuadro deben verse de la misma familia.
  - Inv: perder lo que la hace ella (negra, bufanda verde, ojos ámbar).
  - CC: medio.

### 10. La elegida, en el juego  ·  mediano

- **Solución:**
  - Texturas nuevas con las poses del punto 6.
  - Globo con colita hacia ella.
  - El tamaño en pasos que dejan los pixeles parejos.
- **KPI:** tamaños con pixeles disparejos: 12 de 13 → 0. Poses: 10 → las que pida el punto 6.
- **Modelos:**
  - MT: el filtro de texturas del juego no es el de la imagen, así que se revisa en tu juego.
  - 2O: más cuadros de animación pesan más en memoria. Se mide con `/alfa rendimiento`.
  - Inv: que se vea borrosa al moverla.

---

## Frente 4. La flecha

**H general:**

- Se rehízo en la 1.5.8, después de que dijiste que «no sirve».
- En el banco va contra una pared el 9-10 % del tiempo y llega en 65 de 76 caminatas.
- Nunca se ha medido en tu juego: eso se empezó a contar en la 1.7.9.
- Lo que el mapa a pie no ve: postes, cercas y puertas de menos de 8 yardas, y destinos sin altura que quedan arriba de un cerro.

### 11. Medirla en tu juego  ·  chico

- **Solución:** además de los usos que ya cuenta la 1.7.9, se miden:
  - cuántas veces vuelve a buscar camino;
  - cuántas veces te quedas atorado (10 s sin avanzar con la flecha puesta);
  - cuánto tarda en encontrar el camino.
  - Todo sale en `leer_juego.py`.
- **KPI:** sesiones de tu juego con la flecha medida: 0 → 1 o más.
- **Modelos:**
  - MT: es el punto entero.
  - PP: sin esto, «mejor flecha» no se puede comprobar.
  - Inv: que medir cueste en cada cuadro. Se cuenta solo al cambiar de estado.
  - CC: alto.

### 12. Atorado: otro camino  ·  mediano

- **H:** «Morir siguiendo la flecha: ofrecer otro camino» quedó apartado en la 1.7.9.
- **Solución:**
  - Si caminas hacia la flecha 8 s sin avanzar, o mueres siguiéndola, ese tramo se marca cerrado para ti y la flecha busca otro.
  - En su menú se agrega «Por aquí no».
- **KPI:** caminatas del banco que llegan: 65/76 → 72/76. Veces atorado más de 20 s en tu juego: medir → 0.
- **Modelos:**
  - MT: los postes y cercas solo existen en tu juego. Esto aprende de ellos.
  - 2O: lo cerrado se olvida a los 30 min, para no cerrar un camino bueno para siempre.
  - Inv: que cuente como «atorado» un rato en que solo estás peleando o hablando. Solo cuenta si caminas.
  - CC: medio.

### 13. Cerros, cuevas y forma nueva  ·  mediano  ·  decidido el 16/12

Según la pregunta 4:

- **Por dónde te lleva:** cerros y cuevas con aviso antes de subir, y la meta a la altura correcta.
- **Cómo se ve:** forma nueva en la misma hoja de comparación de Lya, para que sean de la misma familia.
- **Lo que dice:** distancia, tiempo y meta en dos renglones, sin cortar.

---

## Frente 5. Fluidez

### 14. Línea base con la 1.7.9  ·  chico (lo juegas tú)

- **H:** con la 1.7.8 tu juego anotó:
  - tirón de 624 ms al salir de pelea;
  - trabajo de fondo de 621 ms;
  - memoria de 55 a 76 MB en 1 h 23 min;
  - 60 ms al abrir Alfa.
  - La 1.7.9 atacó todo eso, pero solo en el banco.
- **Solución:** tu hora de juego más `leer_juego.py`, comparado contra esas cifras.
- **KPI:** tirones de más de 100 ms jugando: 16 → medir; meta: 0.

### 15. Lo que salga más pesado  ·  mediano

- **Solución:** se ataca lo que la medida del punto 14 diga que pesa más, y nada más.
- **KPI:** la cifra que salga → la mitad o menos.
- **Modelos:**
  - MT: no adivinar.
  - Inv: arreglar lo que el banco dice y no lo que dice tu juego, como pasó en la 1.5.x.

### 16. «Cerrar mis misiones» lee el registro 14 veces por ráfaga  ·  chico (apuntado)  ·  **hecho**

- **Solución:** una lectura por ráfaga.
- **KPI:** lecturas por ráfaga: 14 → 1.
- **Hecho (16/12, corregido el 17/12):** `Alfa_Rutas/Cerrar.lua` lee el registro una vez y lo guarda hasta el siguiente aviso del juego (`N.DiarioMarca()` en el Diario del núcleo, 1 s como mucho). La primera idea (usar `N.DiarioMisiones`) quedaba atrasada hasta 0,2 s tras tomar una misión y rompía 4 escenas. Lecturas de Cerrar.lua: 2-3 por consulta → 1 por aviso. Prueba `prueba_180_cerrar_registro.lua` (falla con la 1.7.9 por leer de más y con la primera idea por quedar atrasada).

### 17. El minimapa sin esperar al mapa  ·  mediano (apuntado)  ·  **espera tu prueba de la 1.7.9**

- **H:** los peligros rojos del minimapa no salen hasta abrir el mapa una vez, y las misiones de varios dadores pierden a alguno.
- **Solución:** los datos traen cada misión en todas las zonas de sus PNJ, y los PNJ por zona.
- **KPI:** peligros en el minimapa antes de abrir el mapa: 0 → todos los de la zona.
- **MT (16/12):** la 1.7.9 (#3 de su revisión de mapa) ya pide el índice del minimapa en cuanto cargan los datos, sin abrir el mapa. Es su punto 7 de prueba: si en tu juego los élites rojos ya salen solos, aquí solo queda lo de las misiones de varios dadores.

---

## Frente 6. Experiencia

**H:** lo que más abres es Mis misiones (76), Planes (34) e Inicio (23). Ocho páginas del menú no las has abierto. La 1.7.9 ya trae «Tu menú, a tu medida» para esconderlas con un clic.

### 18. En una fiesta, el 4.º aviso  ·  chico (apuntado)  ·  **hecho**

- **H:** en los primeros 10 minutos de un personaje nuevo, el tope es de 3 mensajes, pero el aviso de que llegó una fiesta suma un 4.º.
- **Solución:** que espere su turno como los demás.
- **KPI:** mensajes en los primeros 10 minutos: 4 → 3.
- **Hecho (16/12):** con un personaje de nivel 5 o menos, la pregunta del adorno de temporada espera 11 min (`K.EsperaTemporada`, `Kit/Estilos.lua`); con más nivel, 20 s como antes. Hoy empezó la Fiesta de Invierno: le pasaba a todo personaje nuevo. Pruebas `prueba_180_fiesta.lua` y `prueba_180_fiesta_primeros.lua` (la escena de los primeros 10 minutos con la fiesta encendida; las dos fallan con HEAD). **17/12:** la batería con la fecha de hoy (`BANCO_FECHA=real`) la vio salir al entrar al juego dentro de una mazmorra con tu grupo: ahora `kit.temporada` es de afuera (`DE_AFUERA` en `Reloj.lua`), duerme adentro y pregunta al salir (paso 4 de `prueba_180_fiesta.lua`, falla sin la regla).

Lo demás de este frente sale de lo que me digas que te estorba en Mis misiones, Planes o el recuadro. No se inventa sin un hecho.

---

## Lo que no entra (y por qué)

- Funciones nuevas fuera de las tiradas: menos es más.
- Más páginas en el menú: las tiradas van dentro de Mazmorras.
- Compartir las tiradas en el chat del grupo: nada sale solo al chat de otros (regla 3 de REGLAS-BLIZZARD).

## Decidido contigo (16/12)

1. **Tiradas:** tarjeta pegada a la ventana del juego mientras se tira, y la lista en Mazmorras > Tiradas.
2. **Lya, cómo se ve:** la misma loba (negra, bufanda verde, ojos ámbar) con el doble de detalle, más poses y globo con colita. Primero la hoja de opciones; el addon se toca con tu visto bueno.
3. **Lya, cuánto platica:** igual que hoy (solo lo importante), pero con su voz. El punto 8 queda en (a).
4. **La flecha:** por dónde te lleva (puntos 11 y 12, más cerros y cuevas con aviso y la meta a su altura) y cómo se ve (forma nueva en la misma hoja que Lya). «Lo que dice» no entra.
5. **Hoja de opciones (16/12):** elegiste **B · Ilustración lisa** para Lya y el **dardo con huella** para la flecha (hojas en `docs/notas-1.8.0/opciones/`, notas en `opciones.md`). Ojo de segundo orden: las texturas de Lya pasan de 2 a 8 MiB; si pesan en tu juego, se comprimen a BLP (2 MiB).
